-- The native log is already a vertical layout. Its category, quest and objective
-- frames come from separate pools; pool iteration order IS NOT display order.
-- Give the controller one lane, in layoutIndex order, using only real buttons.
local _, M = ...
local rows, index, links = {}, {}, {}
local selected, selectedKey, selectedIndex, retryAt, attempts
local pools = { 'headerFramePool', 'campaignHeaderFramePool', 'campaignHeaderMinimalFramePool',
                'covenantCallingsHeaderFramePool', 'titleFramePool' }
local function usable(b)
    if not b or (b.IsForbidden and b:IsForbidden()) or not b:IsShown() then return false end
    if b.IsEnabled and not b:IsEnabled() then return false end
    return not (SmartNavigation_IsFrameIgnored and SmartNavigation_IsFrameIgnored(b))
end
local function collect(scroll)
    wipe(rows); wipe(index)
    for _, field in ipairs(pools) do
        local pool = scroll[field]
        if pool and pool.EnumerateActive then
            for b in pool:EnumerateActive() do
                if usable(b) and b.layoutIndex and not index[b] and
                       (b:IsObjectType('Button') or (SmartNavigation_CanFocusFrame and SmartNavigation_CanFocusFrame(b))) then
                    rows[#rows+1] = b; index[b] = true
                end
            end
        end
    end
    table.sort(rows, function(a,b) return a.layoutIndex < b.layoutIndex end)
    if usable(scroll.SearchBox) then table.insert(rows, 1, scroll.SearchBox) end
    for i, b in ipairs(rows) do index[b] = i end
    M.rowCount = #rows
end

-- Install only unclaimed jumps. Store the exact target for ownership checks:
-- don't remove an override subsequently installed by Blizzard or another addon.
local function jump(b, slot, dir, dest, own)
    local current = b['smartNavigationOverride-'..dir.dirKey]
    if current ~= nil and current ~= own[slot] then own[slot] = nil; return end
    if current == dest then return end
    if dest then SmartNavigation_AddJumpNavigationOverride(b, dir, dest)
    else SmartNavigation_ClearJumpNavigationOverridesInDirection(b, dir) end
    own[slot] = dest
end

local function align(scroll, button, own)
    if not (SmartNavigation_SetCustomCursorAnchorPointForFrame and CreateAnchor) then return end
    local point = button['smartNavigationCustomCursorAnchor-point']
    if point and not (own.offset and point == 'RIGHT' and
            button['smartNavigationCustomCursorAnchor-relativeTo'] == button and
            button['smartNavigationCustomCursorAnchor-relativePoint'] == 'CENTER' and
            button['smartNavigationCustomCursorAnchor-x'] == own.offset and
            button['smartNavigationCustomCursorAnchor-y'] == 0) then own.offset = nil; return end
    if not scroll or button == scroll.SearchBox then
        if point then SmartNavigation_SetCustomCursorAnchorPointForFrame(button, nil) end
        own.offset = nil; return
    end
    -- Match the left edge of the gold rail even for indented headers. CENTER
    -- keeps Blizzard's direction and right-stick scroll calculations centred.
    local center, left = button:GetCenter(), scroll.Contents:GetLeft()
    if not (center and left) then return end
    local x = left + 12 - center
    if point and own.offset and math.abs(own.offset - x) < .1 then return end
    SmartNavigation_SetCustomCursorAnchorPointForFrame(button, CreateAnchor('RIGHT', button, 'CENTER', x, 0))
    own.offset = x
end

-- Blizzard selects or restores a row when the log opens, gains focus, or
-- rebuilds its frame pools. Selection alone must never move the map. The
-- outgoing-navigation callback fires only after a successful directional jump.
local requestedQuest
function M.RequestQuestPreview()
    M.returnQuest = nil -- any deliberate list movement supersedes a pending Back
    if not (M.db and M.db.enabled and M.db.preview and M.map and M.map:IsVisible()
            and M.map.IsQuestFocused and M.map:IsQuestFocused()) then return end
    local nav = _G.SmartNavigation
    local b = nav and nav.GetCurrentButton and nav:GetCurrentButton()
    requestedQuest = index[b] and M.idOK(b.questID) and b.questID or nil
end
local function watchJump(b,dir)
    if not SmartNavigation_RegisterOutgoingDirNavCallback then return end
    -- Pooled buttons can be reused or have their native nav data reset. Add
    -- the shared callback at most once; never replace other add-ons' callbacks.
    local list = b['smartNavigationOutgoingCallbacks-'..dir.dirKey]
    if list then
        for _,fn in ipairs(list) do if fn==M.RequestQuestPreview then return end end
    end
    SmartNavigation_RegisterOutgoingDirNavCallback(b,dir,M.RequestQuestPreview)
end

-- Sort the native tracker, not the map's category list. Camelot displays
-- difficultyLevel in the quest title. Equal levels keep their watch order.
local function sortWatches()
    local q, super = C_QuestLog, C_SuperTrack
    local T = M.T
    local count = q.GetNumQuestWatches()
    if count<2 then return T('追踪任务不足两项。','Fewer than two watched quests.') end
    if QuestUtil and QuestUtil.CanRemoveQuestWatch and not QuestUtil.CanRemoveQuestWatch() then
        return T('当前不能调整任务追踪。','Cannot change quest watches right now.')
    end
    local seen, order = {}, {}
    for i=1,count do
        local id = q.GetQuestIDForQuestWatchIndex(i)
        local level = M.idOK(id) and q.GetQuestDifficultyLevel(id)
        if not M.idOK(level) or seen[id] or (q.IsQuestDisabledForSession and q.IsQuestDisabledForSession(id)) then
            return T('有任务暂不可用，未调整追踪。','Quest data unavailable; tracking unchanged.')
        end
        seen[id] = true
        order[i] = {id=id,level=level,index=i}
    end
    table.sort(order,function(a,b)
        if a.level==b.level then return a.index<b.index end
        return a.level<b.level
    end)

    -- Keep the longest prefix already in relative order. Moving each of the
    -- remaining watches to the tail requires only one remove/add pair per ID.
    local first=2
    while first<=count and order[first-1].index<order[first].index do first=first+1 end
    if first>count then return T('追踪任务已按等级排列。','Already sorted by level.') end
    local focus = super.GetSuperTrackedQuestID()
    local pending
    local function move(i)
        local id = order[i].id
        if M.Locked() or q.GetNumQuestWatches()~=count or q.GetQuestWatchType(id)==nil then return false end
        pending=id
        if not q.RemoveQuestWatch(id) or M.Locked() or not q.AddQuestWatch(id) then return false end
        if q.GetNumQuestWatches()~=count or q.GetQuestWatchType(id)==nil then return false end
        pending=nil
        return true
    end
    local function apply()
        if not move(first) then return false end
        -- Some clients insert at the head. Detect that on the first move and
        -- build the order backwards instead of cancelling the entire list.
        if q.GetQuestIDForQuestWatchIndex(count)==order[first].id then
            for i=first+1,count do
                if not move(i) or q.GetQuestIDForQuestWatchIndex(count)~=order[i].id then return false end
            end
        elseif q.GetQuestIDForQuestWatchIndex(1)==order[first].id then
            for i=count,1,-1 do
                if q.GetQuestIDForQuestWatchIndex(1)~=order[i].id then
                    if not move(i) or q.GetQuestIDForQuestWatchIndex(1)~=order[i].id then return false end
                end
            end
        end
        for i,item in ipairs(order) do
            if q.GetQuestIDForQuestWatchIndex(i)~=item.id then return false end
        end
        return true
    end
    local ok,sorted = pcall(apply)
    if not ok then M.lastError=tostring(sorted) end
    -- Watch changes can synchronously rebuild the log. Never retain a quest
    -- button or touch a different watch to make room for a failed addition.
    if pending and not M.Locked() and q.GetQuestWatchType(pending)==nil then pcall(q.AddQuestWatch,pending) end
    M.dirty=true
    if M.idOK(focus) and not M.Locked() and super.GetSuperTrackedQuestID()~=focus then
        pcall(super.SetSuperTrackedQuestID,focus)
    end
    if pending and q.GetQuestWatchType(pending)==nil then
        return T('未能恢复追踪，请手动追踪任务 ID：','Please re-track quest ID: ')..pending
    end
    if M.idOK(focus) and super.GetSuperTrackedQuestID()~=focus then
        return T('请检查追踪栏，未能恢复任务焦点。','Check the tracker; quest focus could not be restored.')
    end
    if not ok or not sorted then return T('未能按等级排序，请检查追踪栏。','Could not sort; check the quest tracker.') end
    return T('已按等级从低到高排列追踪任务：','Watched quests sorted by level: ')..count
end

local hookedNav, onDirection, sortArmed
local function cancelSort()
    sortArmed=nil
    if M.HideSortHint then M.HideSortHint() end
end
local function watchDirections(nav)
    if not (nav and nav.HandleNavigationInput and hooksecurefunc) then return false end
    if hookedNav~=nav then
        if not pcall(hooksecurefunc,nav,'HandleNavigationInput',onDirection) then return false end
        hookedNav=nav
    end
    return true
end
local function canSort(nav, b)
    local map, scroll = M.map, _G.QuestScrollFrame
    if not (b and index[b] and links[b] and links[b].right and M.db.enabled and M.hud:IsShown()
        and not M.Locked() and not M.returnQuest and map:IsVisible() and map:IsQuestFocused()
        and scroll and scroll:IsVisible() and not nav.isCursorSuspended
        and nav.activeInfo and nav.activeInfo.frame==map and usable(b) and b:IsVisible()
        and b['smartNavigationOverride-'..SMART_NAV_INPUT_DIRECTION.RIGHT.dirKey]==true) then return false end
    if (map.questLogFooter and map.questLogFooter.isShown==false)
        or (scroll.SearchBox and scroll.SearchBox.HasFocus and scroll.SearchBox:HasFocus())
        or (GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()) then return false end
    local manager = Menu and Menu.GetManager and Menu.GetManager()
    return not (manager and manager.IsAnyMenuOpen and manager:IsAnyMenuOpen())
end

local function sync(scroll)
    local dir = SMART_NAV_INPUT_DIRECTION
    if not (dir and dir.UP and dir.DOWN) then return end
    -- Forever explicitly permits outgoing callbacks in combat. These observe
    -- completed moves; they never set a focus, direction or scroll target.
    for _,b in ipairs(rows) do
        watchJump(b,dir.UP); watchJump(b,dir.DOWN)
    end
    if M.Locked() or not (SmartNavigation_AddJumpNavigationOverride
          and SmartNavigation_ClearJumpNavigationOverridesInDirection) then return end
    local q, super = C_QuestLog, C_SuperTrack
    local sortRight = scroll and dir.RIGHT and q and q.GetNumQuestWatches and q.GetQuestIDForQuestWatchIndex
        and q.GetQuestDifficultyLevel and q.GetQuestWatchType and q.AddQuestWatch and q.RemoveQuestWatch
        and super and super.GetSuperTrackedQuestID and super.SetSuperTrackedQuestID and watchDirections(_G.SmartNavigation)
    for b, own in pairs(links) do
        if not index[b] then
            jump(b, 'up', dir.UP, nil, own)
            jump(b, 'down', dir.DOWN, nil, own)
            if own.right then jump(b, 'right', dir.RIGHT, nil, own) end
            align(nil, b, own)
            links[b] = nil
        end
    end
    for i, b in ipairs(rows) do
        local own = links[b] or {}
        links[b] = own
        -- true is the native ignore-input sentinel at either end. No wrap into
        -- a clear button, checkbox, scrollbar, POI, or the next quest's text.
        jump(b, 'up', dir.UP, rows[i-1] or true, own)
        jump(b, 'down', dir.DOWN, rows[i+1] or true, own)
        if sortRight or own.right then jump(b, 'right', dir.RIGHT, sortRight, own) end
        align(scroll, b, own)
    end
end

-- In Forever the stock stick scrolls in pixels and picks the row closest to
-- the viewport centre. It cannot reach either end, or move at all when the
-- whole list fits. Keep the native axis binding (and its focus/dead zone), but
-- give it an empty, zero-range scroll target while we navigate actual rows.
-- This leaves SmartNavigation's other panels and the real scrollbar alone.
local stick = { dir=0, nextAt=0 }
local PRESS, RELEASE = .46, .24
local FIRST_DELAY, REPEAT_DELAY = .36, .145

local function releaseStick()
    stick.dir, stick.nextAt, stick.blocked = 0, 0, false
    if not stick.owner or M.Locked() then return end
    local nav, owner, original = stick.nav, stick.owner, stick.original
    stick.nav, stick.owner, stick.original = nil, nil, nil
    -- The details panel may already have installed its own scroll frame.
    -- And FocusMap disables scrolling before switching to the zoom axis:
    -- restoring a non-nil frame there would activate the scroll binding again.
    if owner.currentScrollFrame ~= stick.sink or nav:GetPanelInfo(M.map,true) ~= owner then return end
    if nav.activeInfo==owner and not nav.rightStickScrolling then original=nil end
    nav:SetScrollFrameForFrame(M.map,original)
end

local function acquireStick(nav,scroll)
    local info = nav.activeInfo
    if not (info and info.frame==M.map and nav.rightStickScrolling and not nav.isCursorSuspended
            and nav.SetScrollFrameForFrame and nav.SetTargetButtonForFrame and nav.GetPanelInfo
            and type(nav.maxScrollSpeed)=='number' and nav.maxScrollSpeed>0) then return false end
    if info.currentScrollFrame==scroll then
        if not stick.sink then
            local sink = CreateFrame('ScrollFrame',nil,UIParent)
            sink:Hide(); sink:SetSize(1,1)
            local child = CreateFrame('Frame',nil,sink)
            child:SetSize(1,1); sink:SetScrollChild(child)
            stick.sink = sink
        end
        stick.nav, stick.owner, stick.original = nav, info, scroll
        nav:SetScrollFrameForFrame(M.map,stick.sink)
    end
    return info==stick.owner and info.currentScrollFrame==stick.sink
end

local function selectRow(nav,target)
    -- Use the exposed selection API, never the protected SelectButton/Navigate.
    -- Remove our one-shot target so a pooled quest button cannot be reselected
    -- as the default when the map or the details panel opens again.
    local owner = nav.activeInfo
    if nav:GetCurrentButton()==target then return target end
    nav:SetTargetButtonForFrame(M.map,target)
    if owner.targetButton==target then nav:SetTargetButtonForFrame(M.map,nil) end
    return nav:GetCurrentButton()
end

local function stickButton(nav,scroll,b,now)
    if not M.db.stick or M.Locked() or (scroll.SearchBox and scroll.SearchBox.HasFocus and scroll.SearchBox:HasFocus())
        or not acquireStick(nav,scroll) then
        releaseStick(); return b
    end
    -- The native axis callback supplies Y * maxScrollSpeed, even with no scroll
    -- range. Positive Y is up. Separate thresholds avoid repeats from drift.
    local y = (nav.scrollSpeed or 0) / nav.maxScrollSpeed
    local amount = math.abs(y)
    if amount<=RELEASE then
        stick.dir, stick.blocked = 0, false
        return b
    end
    if (nav.currentDirections and #nav.currentDirections>0) or (stick.dir~=0 and selected and selected~=b) then
        stick.blocked = true -- D-pad or another selection takes precedence until neutral
    end
    if stick.blocked then return b end
    local dir = y>0 and -1 or 1
    if dir~=stick.dir then
        if amount<PRESS then return b end
        stick.dir, stick.nextAt = dir, now+FIRST_DELAY
    elseif now>=stick.nextAt then
        stick.nextAt = now+REPEAT_DELAY
    else return b end
    local target = rows[index[b]+dir]
    if not target or not usable(target) then return b end
    return selectRow(nav,target)
end

-- A direct SmartNavigation jump skips the game's normal HandleScroll. Reveal
-- just enough of the new row instead of snapping the list centre on each key.
local function reveal(scroll, b)
    if M.Locked() then return end
    if b == scroll.SearchBox then
        if scroll:GetVerticalScroll() > .5 and not (b.HasFocus and b:HasFocus()) then scroll:SetVerticalScroll(0) end
        return
    end
    local top, bottom, start, finish = scroll:GetTop(), scroll:GetBottom(), b:GetTop(), b:GetBottom()
    if not (top and bottom and start and finish) then return end
    local value, limit = scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange()
    local first = rows[1]==scroll.SearchBox and 2 or 1
    if index[b]==first and start-value>=bottom and start-value<=top+.5 then
        if value>.5 then scroll:SetVerticalScroll(0) end
        return
    end
    if index[b]==#rows and start+limit-value<=top+.5 and finish+limit-value>=bottom-.5 then
        if limit-value>.5 then scroll:SetVerticalScroll(limit) end
        return
    end
    local delta
    if start > top-5 or start-finish > top-bottom-10 then delta = top-5-start
    elseif finish < bottom+5 then delta = bottom+5-finish end
    if not delta then return end
    local new = math.max(0, math.min(limit, value+delta))
    if math.abs(new-value) > .5 then scroll:SetVerticalScroll(new) end
end

-- Remember only a quest ID and a scroll offset. The log releases/reuses its
-- button frames while showing details, so neither a row index nor a button
-- is a reliable way to find the same quest when Back is pressed.
local watchedDetails, openedID, openedOffset
function M.WatchQuestDetails()
    local details = QuestMapFrame and QuestMapFrame.DetailsFrame
    if not details or watchedDetails==details then return end
    watchedDetails = details
    details:HookScript('OnShow', function(d)
        M.returnQuest, openedID, openedOffset = nil, nil, nil
        if not (M.hud and M.hud:IsShown()) then return end
        M.HoldPreview()
        openedID = d.questID
        local list = _G.QuestScrollFrame
        if list and selected and selectedKey==openedID then openedOffset=list:GetVerticalScroll() end
    end)
    details:HookScript('OnHide', function(d)
        M.ReleaseRewards()
        -- Blizzard clears d.questID immediately after Hide(), then runs the
        -- list layout and SelectFirstButton twice. Restore on the next UI tick.
        local id = M.idOK(d.questID) and d.questID or openedID
        local offset = id==openedID and openedOffset or nil
        openedID, openedOffset = nil, nil
        if not (M.db and M.db.enabled and M.hud:IsShown() and M.map:IsVisible()
                and not d:IsShown() and M.idOK(id)) or M.Locked() then return end
        requestedQuest, retryAt = nil, nil
        M.returnQuest = { id=id, offset=offset, expires=GetTime()+.4 }
        M.dirty = true
    end)
end

local function restoreQuest(nav,scroll,now)
    local back = M.returnQuest
    if not back then return end
    if now>=back.expires or M.Locked() or not nav or not nav.SetTargetButtonForFrame
        or (scroll.SearchBox and scroll.SearchBox.HasFocus and scroll.SearchBox:HasFocus()) then
        M.returnQuest=nil; return
    end
    if not (nav.activeInfo and nav.activeInfo.frame==M.map) or nav.isCursorSuspended then return end
    for _,row in ipairs(rows) do
        if row.questID==back.id and row:IsVisible() then
            if back.offset then
                local y = math.max(0,math.min(scroll:GetVerticalScrollRange(),back.offset))
                if math.abs(scroll:GetVerticalScroll()-y)>.5 then scroll:SetVerticalScroll(y) end
            end
            reveal(scroll,row)
            if selectRow(nav,row)==row then
                M.returnQuest=nil
                -- This is neither a new preview nor a continuation of a stick
                -- gesture that was scrolling the details text.
                requestedQuest, retryAt, selected = nil, nil, nil
                stick.blocked = true
            end
            return
        end
    end
    -- Missing, filtered or removed quest: never redirect to a different ID.
    -- A deferred log rebuild can still fill the pool before the deadline.
end

function M.ClearSelection()
    cancelSort()
    releaseStick()
    requestedQuest = nil
    selected, selectedKey, selectedIndex, retryAt = nil, nil, nil, nil
    M.Highlight(nil, nil)
end

function M.ReleaseRows()
    M.returnQuest, openedID, openedOffset = nil, nil, nil
    M.ClearSelection()
    wipe(index); wipe(rows)
    M.rowCount, M.dirty = 0, true
    sync(nil) -- protected changes are deferred until PLAYER_REGEN_ENABLED
end

-- Core already checks quest-list focus. IsCursorHidden reads GetAlpha on
-- SmartNavigation, which can be forbidden even with a valid selected row.
local function hasRowFocus(nav, b)
    return nav and not nav.isCursorSuspended and index[b]
        and not (b.IsForbidden and b:IsForbidden()) and b:IsVisible()
end

function M.UpdateRows(scroll, now)
    M.ClearHUD() -- only the free map cursor has a coordinate readout
    if M.dirty or M.returnQuest then
        collect(scroll); sync(scroll)
        M.dirty = false
    end
    local nav = _G.SmartNavigation
    restoreQuest(nav,scroll,now)
    if M.returnQuest then cancelSort(); return end
    local b = nav and nav.GetCurrentButton and nav:GetCurrentButton()
    if not hasRowFocus(nav, b) then M.ClearSelection(); return end
    local beforeStick = b
    b = stickButton(nav,scroll,b,now)
    if not hasRowFocus(nav, b) then M.ClearSelection(); return end
    if canSort(nav,b) then M.ShowSortHint(M.map.questLogFooter) else cancelSort() end
    local quest = b.questID
    local key = M.idOK(quest) and quest or b.questLogIndex
    -- Consume the request for this specific quest, not the frame (a recycled
    -- button may already contain a different quest by the next HUD tick).
    local moved = b~=beforeStick or (requestedQuest and M.idOK(quest) and requestedQuest==quest)
    requestedQuest = nil
    if (not M.db.stick or M.Locked()) and selected and selected~=b and nav.activeInfo
        and nav.activeInfo.currentScrollFrame==scroll and nav.rightStickScrolling
        and not (issecretvalue and issecretvalue(nav.scrollSpeed)) and (nav.scrollSpeed or 0)~=0 then moved=true end
    if selected ~= b or selectedKey ~= key or selectedIndex ~= index[b] then
        selected, selectedKey, selectedIndex = b, key, index[b]
        retryAt = nil
        M.Highlight(scroll, b); reveal(scroll, b)
    end
    if not (M.db.preview and M.idOK(quest)) then retryAt=nil; return end
    if moved then attempts, retryAt = 0, now+.21 end
    if not retryAt or now<retryAt then return end
    -- Glide once and leave the actual quest pin alone. No extra glow, marker
    -- or coordinate tooltip, and no projection work for idle selected rows.
    retryAt = nil
    local v = M.ReadView()
    if not v or v.kind=='native' then return end
    attempts = attempts+1
    local ok, p = pcall(M.FindQuest, v, quest)
    if ok and p then
        local glided, reason = pcall(M.GlideToQuest, v, p)
        if not glided then M.lastError = tostring(reason) end
    elseif not ok then M.lastError = tostring(p)
    elseif attempts < 4 then retryAt = now+.45 end -- OpenMap builds POIs asynchronously
end

function M.HoldPreview()
    requestedQuest, retryAt = nil, nil
    M.ClearHUD()
end

-- Details: reuse the actual map reward buttons (including the two non-item
-- buttons). Never replace RewardButtons, which Blizzard also uses as a pool.
local rewards, rewardClip, pendingNav
function M.PrepareRewardClip()
    local d = QuestMapFrame and QuestMapFrame.DetailsFrame
    local panel = d and d.RewardsFrameContainer and d.RewardsFrameContainer.RewardsFrame
    if panel and not rewardClip and M.CanArrange(panel) then
        rewardClip = CreateFrame('Frame',nil,panel)
        rewardClip:SetClipsChildren(true)
    end
end
local REWARD_CHROME = 62 -- QuestMapFrame_ShowQuestDetails: 52 above, 10 below

-- Do not modify the game's binding stack. While an actual item has focus,
-- reserve the right edge of that one button and observe native input pairs.
local function focusedItem(s)
    local nav,map = s.nav,M.map
    if not (nav and nav.activeInfo and nav.activeInfo.frame==map and not nav.isCursorSuspended
            and map:IsQuestDetailsFocused() and map.rewardCursorActive and map:IsVisible()
            and M.hud and M.hud:IsShown() and s.frame:IsVisible() and M.db.enabled
            and s.elements==s.frame.activeRewardElements and QuestInfoFrame.rewardsFrame==s.frame
            and not (map.questDetailsFooter and map.questDetailsFooter.isShown==false)) then return end
    local b = nav:GetCurrentButton()
    if b and s.links[b] and b.objectType=='item' and (b.type=='choice' or b.type=='reward')
            and b.questID and b.questID==s.details.questID and b:IsVisible() and usable(b) then return b end
end

local function rewardItemLink(b)
    -- IDs are local to the choice/fixed pool, not indices in the visual list.
    local link = GetQuestLogItemLink(b.type,b:GetID(),b.questID)
    if (issecretvalue and issecretvalue(link)) or type(link)~='string' or link=='' then return end
    return link
end

local function dressLink(b)
    local link = rewardItemLink(b)
    if link and C_Item.IsDressableItemByID(link) then return link end
end

onDirection = function(nav,down,dir)
    -- A press that only returned from the map (or entered reward mode)
    -- must not also sort. Native navigation repeats, but releases only once.
    local armed = sortArmed
    sortArmed=nil
    if nav==hookedNav and (down or armed) and dir==SMART_NAV_INPUT_DIRECTION.RIGHT
            and M.hud and M.hud:IsShown() and M.map:IsQuestFocused() and not M.Locked() then
        local b = nav:GetCurrentButton()
        if canSort(nav,b) then
            if down then sortArmed=b
            elseif armed==b then
                local ok,result=pcall(sortWatches)
                if not ok then
                    M.lastError=tostring(result)
                    result=M.T('追踪排序失败，请检查追踪栏。','Sort failed; check the quest tracker.')
                end
                print('|cffffcd73MapCat|r  '..result)
            end
            return
        end
    end
    local s = rewards
    if not s or not s.tryButton or nav~=s.nav then return end
    if dir~=SMART_NAV_INPUT_DIRECTION.RIGHT then
        if down then s.armed=nil end
        return
    end
    local armed,b = s.armed,s.tryButton
    s.armed = nil
    if M.Locked() or focusedItem(s)~=b or not s.links[b].right
            or b['smartNavigationOverride-'..dir.dirKey]~=true then return end
    if down then s.armed=s.tryLink; return end
    -- Ignore the release of the press which merely entered reward mode.
    -- Holding right generates navigation repeats, but only one release.
    if not armed or armed~=s.tryLink then return end
    local ok,link = pcall(dressLink,b)
    if not ok or link~=armed then return end
    local opened,result = pcall(DressUpItemLink,link)
    if not opened then M.lastError=tostring(result) end
end

local function dropTryOn(s)
    s.armed,s.tryLink = nil,nil
    M.HideTryHint()
    if s.tryButton and not M.Locked() then
        jump(s.tryButton,'right',SMART_NAV_INPUT_DIRECTION.RIGHT,nil,s.links[s.tryButton])
        s.tryButton = nil
    end
end

local function updateTryOn(s)
    local b = focusedItem(s)
    if s.tryButton and (b~=s.tryButton or not s.tryLink) then
        dropTryOn(s)
        s.checked=nil
    end
    if not b or not (C_Item and C_Item.IsDressableItemByID and GetQuestLogItemLink and DressUpItemLink
            and SMART_NAV_INPUT_DIRECTION.RIGHT and s.nav.HandleNavigationInput) then return end
    local now = GetTime()
    if s.checked~=b or now>=s.recheck then
        s.checked,s.recheck = b,now+.3
        local ok,link = pcall(dressLink,b)
        if not ok or not link then dropTryOn(s); return end
        if s.tryLink~=link then s.armed=nil end
        if not watchDirections(s.nav) then return end
        local own = s.links[b]
        jump(b,'right',SMART_NAV_INPUT_DIRECTION.RIGHT,true,own)
        if not own.right then dropTryOn(s); return end
        s.tryButton,s.tryLink = b,link
    end
    if s.tryButton==b then M.ShowTryHint(M.map.questDetailsFooter) end
end

local function moveRewardBody(s, offset)
    if offset == s.offset then return end
    s.offset = offset
    s.frame:ClearAllPoints()
    s.frame:SetPoint('TOPLEFT', rewardClip, 'TOPLEFT', 0, offset)
end

local function revealReward(s,b)
    if not s.offset then return end
    local row = s.byButton[b]
    if not row then
        if not b then moveRewardBody(s,0) end
        return
    end
    -- The real description scroll frame is owned by the right stick. Do
    -- not scroll it here: OnVerticalScroll would suspend native navigation.
    local y = math.min(s.offset,row.top)
    if b==s.first then y=0 else y=math.max(y,row.bottom-s.visible) end
    moveRewardBody(s,y)
end

local function rewardFocus()
    local s, map, nav = rewards, M.map, _G.SmartNavigation
    if not (s and s.elements==s.frame.activeRewardElements and s.frame:IsVisible()
            and map:IsQuestDetailsFocused() and nav and nav.activeInfo and nav.activeInfo.frame==map
            and not nav.isCursorSuspended) or M.Locked() then return end
    local b = nav:GetCurrentButton()
    -- The native activation binding requests RewardButtons[1] even if the
    -- page only has totals and that pooled item button is hidden.
    if b and (b==s.frame.XPFrame or b==s.frame.MoneyFrame or (not s.first and b:GetParent()==s.frame)) then
        if nav.HideCursor then nav:HideCursor() end
        return
    end
    if not s.first then return end
    -- A spell or another inspectable reward may precede the first item.
    if b and b==s.frame.RewardButtons[1] and b~=s.first and nav.SetTargetButtonForFrame
            and (not s.byButton[b] or not map.rewardCursorActive) and not s.redirecting then
        s.redirecting = true
        b = selectRow(nav,s.first)
        s.redirecting = nil
    end
    revealReward(s,b)
end

local function widen(s,region,extra)
    local width = region:GetWidth()
    s.widths[region] = {width,width+extra}
    region:SetWidth(width+extra)
end

-- Right-hand annotations are plain text, never new SmartNavigation targets.
-- Match the tooltip language but use short Chinese equipment/hand labels.
local typeLabels = {}
local shortSlot = GetLocale and GetLocale()=='zhCN' and {
    INVTYPE_2HWEAPON='双手', INVTYPE_WEAPON='单手', INVTYPE_WEAPONMAINHAND='主手',
    INVTYPE_WEAPONOFFHAND='副手', INVTYPE_RANGED='远程', INVTYPE_RANGEDRIGHT='远程',
    INVTYPE_HEAD='头部', INVTYPE_SHOULDER='肩部', INVTYPE_CHEST='胸部', INVTYPE_ROBE='长袍',
    INVTYPE_WRIST='护腕', INVTYPE_HAND='手套', INVTYPE_WAIST='腰带', INVTYPE_LEGS='腿部',
    INVTYPE_FEET='靴子', INVTYPE_CLOAK='披风', INVTYPE_SHIELD='盾牌', INVTYPE_NECK='项链',
    INVTYPE_FINGER='戒指', INVTYPE_TRINKET='饰品', INVTYPE_HOLDABLE='副手',
}

local function equipmentType(b)
    local link = rewardItemLink(b)
    if not link then return nil end -- data is not cached yet
    local id,_,kind,slot,_,class,subclass = C_Item.GetItemInfoInstant(link)
    if not id then return nil end
    if not slot or slot=='' or slot=='INVTYPE_NON_EQUIP' then return false end
    local position = (shortSlot and shortSlot[slot]) or _G[slot]
    if class==Enum.ItemClass.Weapon then
        if shortSlot and kind then kind=kind:gsub('^单手%s*',''):gsub('^双手%s*','')
        elseif position and kind then kind=kind:gsub('^One%-Handed%s+',''):gsub('^Two%-Handed%s+','') end
    elseif class==Enum.ItemClass.Armor then
        -- Only real armor slots need a material. Don't label cloaks as
        -- cloth armor or print a generic subclass next to a ring or trinket.
        if slot=='INVTYPE_CLOAK' or slot=='INVTYPE_BODY' or slot=='INVTYPE_TABARD'
                or subclass<Enum.ItemArmorSubclass.Cloth or subclass>Enum.ItemArmorSubclass.Plate then
            return position or false
        end
    else return false end
    if not position or position=='' then return kind or false end
    if not kind or kind=='' or kind==position then return position end
    return position..' '..kind
end

local function showType(s,b)
    if not (b.objectType=='item' and (b.type=='choice' or b.type=='reward') and M.idOK(b.questID)
            and M.idOK(s.details.questID) and b.questID==s.details.questID
            and b:IsShown() and C_Item and C_Item.GetItemInfoInstant and GetQuestLogItemLink) then return end
    local ok,text = pcall(equipmentType,b)
    if not ok or (issecretvalue and issecretvalue(text)) or text==false then return end
    if not text then return true end -- retry only this button, and only on this page
    local name,plate = b.Name,b.NameFrame
    local tag = typeLabels[b]
    if not tag then
        tag = b:CreateFontString(nil,'OVERLAY','GameFontWhiteTiny')
        tag:SetPoint('RIGHT',plate,'RIGHT',-8,0)
        tag:SetJustifyH('RIGHT')
        tag:SetWordWrap(false)
        tag:SetTextColor(.90,.79,.66)
        typeLabels[b] = tag
    end
    tag:Hide()
    tag:SetText(text)
    local widths = s.widths[name]
    local available = widths[2]-math.ceil(tag:GetStringWidth())-14
    -- Prefer the original item name if the extra detail would force a wrap.
    if available<100 or (name.GetUnboundedStringWidth and name:GetUnboundedStringWidth()>available) then return end
    widths[2]=available
    name:SetWidth(available)
    tag:Show()
    s.labels[tag]=true
end

local function retryTypes(s)
    if not s.nextTypeCheck or GetTime()<s.nextTypeCheck then return end
    for b in pairs(s.pending) do
        if M.CanArrange(b) and not showType(s,b) then s.pending[b]=nil end
    end
    s.nextTypeCheck=next(s.pending) and GetTime()+.5 or nil
end

-- Navigation ownership and visual ownership have different lifetimes. Only
-- the page that was active before combat can have installed protected jumps.
local function clearRewardNav(s)
    if not s then return end
    if M.Locked() then pendingNav=s; return end
    pendingNav=nil
    dropTryOn(s)
    if s.nav then s.nav:UnregisterCallback('SelectedButtonUpdated',s) end
    local dir = SMART_NAV_INPUT_DIRECTION
    for b, own in pairs(s.links) do
        jump(b,'up',dir.UP,nil,own)
        jump(b,'down',dir.DOWN,nil,own)
    end
    for b in pairs(s.ignored) do
        if b.smartNavigationIgnoredDontPropagate and not b.smartNavigationIgnored then
            SmartNavigation_ClearIgnoreStatus(b)
        end
    end
end

local function canLayout(d,r,panel,elements)
    if not M.Locked() then return true end
    if not (M.CanArrange(r) and M.CanArrange(panel) and M.CanArrange(d.RewardsFrameContainer)
            and M.CanArrange(d.ScrollFrame) and (not rewardClip or M.CanArrange(rewardClip))) then return false end
    for _,element in ipairs(elements) do
        if not M.CanArrange(element) then return false end
    end
    return true
end

function M.ReleaseRewards()
    if pendingNav and not M.Locked() then clearRewardNav(pendingNav) end
    local s = rewards
    if not s then return end
    dropTryOn(s)
    for label in pairs(s.labels) do label:Hide() end
    if not canLayout(s.details,s.frame,s.panel,s.elements) then s.retired=true; return end
    rewards = nil
    if s.navReady then clearRewardNav(s) end
    for plate,old in pairs(s.sliced) do
        if old[1] then plate:SetTextureSliceMargins(unpack(old)) else plate:ClearTextureSlice() end
    end
    for region, widths in pairs(s.widths) do
        if math.abs(region:GetWidth()-widths[2]) < .1 then region:SetWidth(widths[1]) end
    end
    local frame = s.frame
    if s.offset and frame:GetParent()==rewardClip then
        frame:ClearAllPoints()
        frame:SetParent(s.panel)
        frame:SetPoint(unpack(s.anchor))
    end
    -- A fresh ShowRewards replaced the table and has already anchored the
    -- new pool. Only restore anchors for the exact layout we took over.
    if frame.activeRewardElements~=s.elements then return end
    for element, point in pairs(s.points) do
        element:ClearAllPoints()
        if point[1] then element:SetPoint(unpack(point)) end
    end
    frame:SetHeight(s.height)
    if frame:IsVisible() and QuestInfoFrame.rewardsFrame==frame then
        s.details:SetRewardsHeight(s.height+REWARD_CHROME)
    end
end

local function layoutRewards(s)
    local r, buttons = s.frame, {}
    local top, afterHeader = r.Header:GetHeight(), true
    -- Use the same left and right edges as the stock two-cell XP/money row.
    local column = math.min(r:GetWidth(), r.XPFrame:GetWidth()+8+r.MoneyFrame:GetWidth())
    local inset = math.floor((r:GetWidth()-column)/2)
    local headingTop
    local function anchor(element,x)
        s.points[element] = {element:GetPoint(1)}
        element:ClearAllPoints()
        element:SetPoint('TOPLEFT',r,'TOPLEFT',x or inset,-top)
    end
    local function place(element)
        local button = element:IsObjectType('Button')
        top = top + (afterHeader and 6 or (button and 5 or 10))
        afterHeader = not button
        local height = element:GetHeight()
        if not button then
            headingTop = top
            anchor(element)
        else
            if element.smallItemButton and element.NameFrame and element.Name then
                local extra = column-element:GetWidth()
                if extra>0 then
                    local plate = element.NameFrame
                    -- Stock QuestItemBorder: nine-slice before resizing. Preserve
                    -- both end caps (including their shadows) at native size;
                    -- only the flat centre extends. An unsliced atlas may
                    -- report four zeros instead of returning no margins.
                    if plate.GetTextureSliceMargins and plate.ClearTextureSlice and plate.SetTextureSliceMargins then
                        local l,t,rgt,btm = plate:GetTextureSliceMargins()
                        s.sliced[plate] = {l,t,rgt,btm}
                        plate:SetTextureSliceMargins(math.max(12,l or 0),math.max(8,t or 0),
                            math.max(12,rgt or 0),math.max(8,btm or 0))
                    end
                    widen(s,plate,extra)
                    -- Retain the stock name anchor and its four-unit inset.
                    widen(s,element.Name,extra)
                    if showType(s,element) then
                        s.pending[element]=true
                        s.nextTypeCheck=GetTime()+.25
                    end
                    widen(s,element,extra)
                end
            end
            anchor(element)
            if usable(element) then
                buttons[#buttons+1] = element
                s.byButton[element] = {top=headingTop or top,bottom=top+height}
                headingTop = nil
            end
        end
        top = top+height
    end
    -- XP and money are a read-only summary, not two stops in the item lane.
    -- Mark them ignored as well as omitting jumps, so spatial search and
    -- SelectFirstButton cannot land on either of the native Button widgets.
    local xp, money
    local function summaryCell(b,x)
        anchor(b,x)
        s.summary[#s.summary+1] = b
    end
    local function flush()
        if not xp and not money then return end
        local x = inset
        top = top + (afterHeader and 6 or 9)
        if xp then summaryCell(xp,x) end
        if money then summaryCell(money,x+(xp and (column-money:GetWidth()) or 0)) end
        top = top + math.max(xp and xp:GetHeight() or 0, money and money:GetHeight() or 0)
        -- Long lists must show the summary with the last selectable item.
        local last = s.byButton[buttons[#buttons]]
        if last then last.bottom=top end
        xp, money, afterHeader, headingTop = nil, nil, false, nil
    end
    for _,element in ipairs(s.elements) do
        if element:IsShown() then
            if element==r.XPFrame then xp=element
            elseif element==r.MoneyFrame then money=element
            else
                if not element:IsObjectType('Button') then flush() end
                place(element)
            end
        end
    end
    flush()
    -- Keep the native title and background stationary for exceptionally long
    -- reward lists. Only the inner body moves inside this clipped viewport.
    s.visible = math.min(top, math.max(100,s.details.ScrollFrame:GetHeight()-REWARD_CHROME))
    if top>s.visible then
        if not rewardClip then M.PrepareRewardClip() end
        s.anchor = {r:GetPoint(1)}
        rewardClip:ClearAllPoints()
        rewardClip:SetPoint(unpack(s.anchor))
        rewardClip:SetSize(r:GetWidth(),s.visible)
        r:SetParent(rewardClip)
        moveRewardBody(s,0)
    end
    r:SetHeight(s.visible)
    s.first, s.buttons = buttons[1], buttons
end

local function bindRewardNav(s)
    s.navReady = true
    for _,b in ipairs(s.summary) do
        if SmartNavigation_MarkFrameIgnored and SmartNavigation_ClearIgnoreStatus and
                SmartNavigation_IsFrameIgnored and not SmartNavigation_IsFrameIgnored(b) then
            SmartNavigation_MarkFrameIgnored(b,true)
            s.ignored[b] = true
        end
    end
    local buttons = s.buttons
    local dir = SMART_NAV_INPUT_DIRECTION
    if dir and dir.UP and dir.DOWN and SmartNavigation_AddJumpNavigationOverride
            and SmartNavigation_ClearJumpNavigationOverridesInDirection then
        for i,b in ipairs(buttons) do
            local own = {}
            s.links[b] = own
            jump(b,'up',dir.UP,buttons[i-1] or true,own)
            jump(b,'down',dir.DOWN,buttons[i+1] or true,own)
        end
    end
    local nav = _G.SmartNavigation
    if nav and nav.RegisterCallback and nav.UnregisterCallback then
        s.nav = nav
        nav:RegisterCallback('SelectedButtonUpdated',rewardFocus,s)
    end
end

function M.UpdateRewards(drawing)
    local locked = M.Locked()
    if pendingNav and not locked then clearRewardNav(pendingNav) end
    local d = QuestMapFrame and QuestMapFrame.DetailsFrame
    local r = _G.MapQuestInfoRewardsFrame
    local panel = d and d.RewardsFrameContainer and d.RewardsFrameContainer.RewardsFrame
    if not (panel and r and r:IsShown() and (drawing or r:IsVisible()) and QuestInfoFrame
            and QuestInfoFrame.rewardsFrame==r and r.activeRewardElements and r.RewardButtons
            and (r:GetParent()==panel or (rewardClip and r:GetParent()==rewardClip))) then
        M.ReleaseRewards(); return
    end
    -- Blizzard creates a new activeRewardElements table on every rebuild,
    -- even for the same quest ID. Idle ticks only check that identity.
    if not rewards or rewards.retired or rewards.elements~=r.activeRewardElements then
        M.ReleaseRewards()
        if rewards or not canLayout(d,r,panel,r.activeRewardElements) then return end
        rewards = {details=d,frame=r,panel=panel,elements=r.activeRewardElements,summary={},
            height=r:GetHeight(),links={},byButton={},points={},widths={},
            labels={},pending={},sliced={},ignored={}}
        layoutRewards(rewards)
        -- During QuestInfo_Display the caller will set the height itself.
        if not drawing then d:SetRewardsHeight(r:GetHeight()+REWARD_CHROME) end
    end
    if locked then
        dropTryOn(rewards)
        if not drawing and M.CanArrange(r) then
            retryTypes(rewards)
            -- Follow the native highlight inside our own long-list viewport.
            local nav = _G.SmartNavigation
            if rewards.offset and nav and nav.activeInfo and nav.activeInfo.frame==M.map and M.map:IsQuestDetailsFocused() then
                revealReward(rewards,nav:GetCurrentButton())
            end
        end
        return
    end
    if not rewards.navReady then bindRewardNav(rewards) end
    if not drawing then
        if not rewards.nav or not rewards.first then rewardFocus() end
        retryTypes(rewards)
        updateTryOn(rewards)
        local s, nav, map = rewards, rewards.nav, M.map
        if not (nav and nav.activeInfo and nav.activeInfo.frame==map and map:IsQuestDetailsFocused()
                and not nav.isCursorSuspended and d.ScrollFrame:GetVerticalScroll()==0) then return end
        local b = nav:GetCurrentButton()
        if not map.rewardCursorActive and s.byButton[b] and nav.HideCursor then
            -- FocusDetails can preselect the first reward, then reset scroll
            -- to the story. Selecting it again would not reveal the list.
            nav:HideCursor()
        elseif not s.entered and not b and map.rewardCursorActive and s.first
                and nav.SetTargetButtonForFrame and d.ScrollFrame:GetVerticalScrollRange()>0 then
            -- A short previous page may not have fired OnVerticalScroll to
            -- deactivate rewards. If no default was selected on this page,
            -- let native selection finish that reset before the first input.
            selectRow(nav,s.first)
            if not map.rewardCursorActive then d.ScrollFrame:SetVerticalScroll(0) end
        end
        s.entered = true
    end
end
