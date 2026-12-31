-- MapCat owns the journal model. Keys are stable quest IDs, never recycled
-- Blizzard widgets. Every text/reward query has an explicit log index or ID.
local _, M = ...
local T = M.T
local retryAt, attempts
function M.TickQuestPreview(quest,moved,now)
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
    retryAt = nil
    M.ClearHUD()
end

local shortSlot = GetLocale and GetLocale()=='zhCN' and {
    INVTYPE_2HWEAPON='双手', INVTYPE_WEAPON='单手', INVTYPE_WEAPONMAINHAND='主手',
    INVTYPE_WEAPONOFFHAND='副手', INVTYPE_RANGED='远程', INVTYPE_RANGEDRIGHT='远程',
    INVTYPE_HEAD='头部', INVTYPE_SHOULDER='肩部', INVTYPE_CHEST='胸部', INVTYPE_ROBE='长袍',
    INVTYPE_WRIST='护腕', INVTYPE_HAND='手套', INVTYPE_WAIST='腰带', INVTYPE_LEGS='腿部',
    INVTYPE_FEET='靴子', INVTYPE_CLOAK='披风', INVTYPE_SHIELD='盾牌', INVTYPE_NECK='项链',
    INVTYPE_FINGER='戒指', INVTYPE_TRINKET='饰品', INVTYPE_HOLDABLE='副手',
}

function M.EquipmentType(link)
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

local function public(v)
    if not (issecretvalue and issecretvalue(v)) then return v end
end
local function read(fn,...)
    if not fn then return end
    local ok,a,b,c,d = pcall(fn,...)
    if ok then return public(a),public(b),public(c),public(d) end
end
local function text(v)
    if type(v)=='string' and v~='' then return v end
end

-- Camelot checks elite status separately from the quest tag. A dungeon or
-- raid quest can still have the same '+' suffix as an outdoor elite quest.
local questInfo = Constants and Constants.QuestConsts or {}
local questTag = Enum and Enum.QuestTag or {}
local function questMarkers(q,id)
    local tag = read(q.GetQuestTagInfo,id)
    local kind = tag and public(tag.tagID)
    local elite = read(q.IsEliteQuest,id) or (tag and public(tag.isElite))
    if not kind then return elite end
    if kind==questInfo.QUEST_INFO_ELITE_ID then return true end
    if kind==questInfo.QUEST_INFO_DUNGEON_ID or kind==questTag.Dungeon then return elite,'dungeon' end
    if kind==questInfo.QUEST_INFO_RAID_ID or kind==questTag.Raid or kind==questTag.Raid10 or kind==questTag.Raid25 then
        return elite,'raid'
    end
    return elite
end

-- A tracker jump may need to reveal a single folded zone. Look up the
-- header at the current log index, but only persist the stable name key.
local function headerKey(name) return 'h:'..name end
function M.JournalHeaderKey(id)
    local q=C_QuestLog
    local index=read(q.GetLogIndexForQuestID,id)
    if not M.idOK(index) then return end
    for i=index-1,1,-1 do
        local info=read(q.GetInfo,i)
        if info and public(info.isHeader) then
            local name=text(public(info.title))
            return name and headerKey(name)
        end
    end
end

-- Collapse and search are local presentation choices. They never touch the
-- client's quest headers, watch order, or selection. Keep its original order.
function M.JournalRows(query,folded,revealed)
    local q, rows, group, count = C_QuestLog, {}, nil, 0
    -- The gold POI is the single X focus. Watch checkmarks are independent.
    local focus = C_SuperTrack and read(C_SuperTrack.GetSuperTrackedQuestID)
    query = query:lower()
    for i=1,read(q.GetNumQuestLogEntries) or 0 do
        local info = read(q.GetInfo,i)
        local name = info and text(public(info.title))
        if info and public(info.isHeader) then
            group = name and {key=headerKey(name),title=name,header=true,index=i} or nil
        elseif name and not public(info.isHidden) and not public(info.isTask) then
            local id = public(info.questID)
            if M.idOK(id) and (query=='' or name:lower():find(query,1,true)
                    or (group and group.title:lower():find(query,1,true))) then
                local done = read(q.IsComplete,id)
                if not public(info.isBounty) or done then
                    count = count+1
                    if group and not group.listed then
                        group.listed = true
                        group.closed = query=='' and group.key~=revealed and folded[group.key]==true
                        rows[#rows+1] = group
                    end
                    if not group or not group.closed then
                        local level = read(q.GetQuestDifficultyLevel,id)
                        if not M.idOK(level) then level=public(info.difficultyLevel) end
                        local elite,instance = questMarkers(q,id)
                        local diff = C_PlayerInfo and read(C_PlayerInfo.GetContentDifficultyQuestForPlayer,id)
                        rows[#rows+1] = {key=id, id=id, index=i, title=name, done=done, focused=id==focus,
                            elite=elite, instance=instance, headerKey=group and group.key,
                            level=M.idOK(level) and level or nil, color=diff and read(GetDifficultyColor,diff),
                            watched=read(q.GetQuestWatchType,id)~=nil, failed=read(q.IsFailed,id)}
                    end
                end
            end
        end
    end
    return rows,count
end

-- Always resolve the index again: a quest turn-in can move every following row.
function M.JournalPage(id)
    local q = C_QuestLog
    local index = M.idOK(id) and read(q.GetLogIndexForQuestID,id)
    local info = M.idOK(index) and read(q.GetInfo,index)
    if not info or public(info.questID)~=id then return end
    local page = {id=id,items={},progress={}}
    local theme = read(q.GetQuestDetailsTheme,id)
    if theme then
        page.background = text(public(theme.background))
        page.seal = text(public(theme.seal))
        page.signature = text(public(theme.signature))
    end
    local desc, goal = read(GetQuestLogQuestText,index)
    page.desc, page.goal = text(desc), text(goal)
    if read(q.IsComplete,id) then
        page.goal = text(read(GetQuestLogCompletionText,index)) or QUEST_WATCH_QUEST_READY or T('任务完成','Complete')
    else
        for i=1,read(GetNumQuestLeaderBoards,index) or 0 do
            local value,_,done = read(GetQuestLogLeaderBoard,i,index)
            if text(value) then
                page.progress[#page.progress+1] = done and (value..' ('..(COMPLETE or T('完成','Complete'))..')') or value
            end
        end
        local cost = read(q.GetRequiredMoney,id)
        if cost and cost>0 then
            local have = math.min(read(GetMoney) or 0,cost)
            page.progress[#page.progress+1] = (read(GetCoinTextureString,have) or have)..' / '..(read(GetCoinTextureString,cost) or cost)
        end
    end
    local function items(kind,num,fn)
        for i=1,num or 0 do
            local name,icon,amount,quality = read(fn,i,id)
            local link = text(read(GetQuestLogItemLink,kind,i,id))
            page.items[#page.items+1] = {kind=kind,index=i,name=text(name) or T('读取中…','Loading…'),
                icon=icon or 134400,amount=amount or 1,quality=quality,link=link,
                slot=link and read(M.EquipmentType,link),
                dress=link and C_Item and read(C_Item.IsDressableItemByID,link)}
            if not name or not link then page.pending=true end
        end
    end
    items('choice',read(GetNumQuestLogChoices,id,true),GetQuestLogChoiceInfo)
    page.choices = #page.items
    items('reward',read(GetNumQuestLogRewards,id),GetQuestLogRewardInfo)
    local xp, money = read(GetQuestLogRewardXP,id),read(GetQuestLogRewardMoney,id)
    if xp and xp>0 then page.xp=read(BreakUpLargeNumbers,xp) or tostring(xp) end
    if money and money>0 then
        page.money=read(GetMoneyString,money,false,true) or read(GetCoinTextureString,money) or tostring(money)
    end
    return page
end

function M.TryJournalItem(page,item)
    if M.Locked() or not item or not item.dress or not DressUpItemLink then return end
    local link = read(GetQuestLogItemLink,item.kind,item.index,page.id)
    if link and link==item.link then
        local ok,err = pcall(DressUpItemLink,link)
        if not ok then M.lastError=tostring(err) end
    end
end

-- The game's quest menu constructors expect Blizzard's own quest buttons.
-- Build actions from the journal model instead. Never capture a pooled widget.
local function canUnwatch()
    return not (QuestUtil and QuestUtil.CanRemoveQuestWatch) or QuestUtil.CanRemoveQuestWatch()
end

-- Watch changes can synchronously rebuild both the log and tracker. Resolve
-- all IDs before the first write, independently of MapCat's search and folds.
local unavailable=T('追踪数据暂不可用，未作调整。','Watch data unavailable; tracking unchanged.')
local tooFew=T('追踪任务不足两项。','Fewer than two watched quests.')
local restricted=T('当前不能调整任务追踪。','Cannot change quest watches right now.')
local function watchedIDs()
    local q,ids,seen=C_QuestLog,{},{}
    if not (q.GetNumQuestWatches and q.GetQuestIDForQuestWatchIndex) then return end
    for i=1,q.GetNumQuestWatches() do
        local id=q.GetQuestIDForQuestWatchIndex(i)
        if not M.idOK(id) or seen[id] then return end
        ids[i],seen[id]=id,true
    end
    return ids
end

local function logIDs(group)
    local q,ids=C_QuestLog,{}
    if group then
        local header=q.GetInfo(group.index)
        if not (header and header.isHeader and header.title==group.title) then return end
    end
    for i=(group and group.index+1 or 1),q.GetNumQuestLogEntries() do
        local info=q.GetInfo(i)
        if group and (not info or info.isHeader) then break end
        if info and not info.isHeader and not info.isHidden and not info.isTask then
            local id=info.questID
            if M.idOK(id) and (not info.isBounty or q.IsComplete(id))
                    and not (q.IsQuestDisabledForSession and q.IsQuestDisabledForSession(id)) then
                ids[#ids+1]=id
            end
        end
    end
    return ids
end

local function setWatches(group,on)
    if M.Locked() or (not on and not canUnwatch()) then return restricted end
    local ids
    if group or on then ids=logIDs(group) else ids=watchedIDs() end
    if not ids then return unavailable end
    local q=C_QuestLog
    local limit=Constants and Constants.QuestWatchConsts and Constants.QuestWatchConsts.MAX_QUEST_WATCHES
    local update=q[on and "AddQuestWatch" or "RemoveQuestWatch"]
    if not update then return unavailable end
    local changed,failed=0,0
    local status=''
    for _,id in ipairs(ids) do
        if M.Locked() or (not on and not canUnwatch()) then
            status=T('（操作已中断）',' (interrupted)');break
        end
        local watched=q.GetQuestWatchType(id)~=nil
        if watched~=on then
            if on and limit and q.GetNumQuestWatches()>=limit then
                status=T('（已达追踪上限）',' (watch limit reached)');break
            end
            local ok,err=pcall(update,id)
            if not ok then M.lastError=tostring(err) end
            if (q.GetQuestWatchType(id)~=nil)==on then changed=changed+1 else failed=failed+1 end
        end
    end
    local result=on and T('新增追踪：','Newly tracked: ') or T('取消追踪：','Untracked: ')
    if failed>0 then status=status..T('，未成功：',', failed: ')..failed end
    return result..changed..status
end

-- Sort the native tracker, not the map's category list. Camelot displays
-- difficultyLevel in the quest title. Equal levels keep their watch order.
local function sortWatches()
    local q, super = C_QuestLog, C_SuperTrack
    if M.Locked() or not canUnwatch() then return restricted end
    if not (q.AddQuestWatch and q.RemoveQuestWatch and q.GetQuestDifficultyLevel) then return unavailable end
    local ids=watchedIDs()
    if not ids then return unavailable end
    local count=#ids
    if count<2 then return tooFew end
    local order = {}
    for i,id in ipairs(ids) do
        local level = q.GetQuestDifficultyLevel(id)
        if not M.idOK(level) or (q.IsQuestDisabledForSession and q.IsQuestDisabledForSession(id)) then
            return unavailable
        end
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
    local focus = super and read(super.GetSuperTrackedQuestID)
    local pending
    local function move(i)
        local id = order[i].id
        if M.Locked() or not canUnwatch() or q.GetNumQuestWatches()~=count or q.GetQuestWatchType(id)==nil then return false end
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

local function questActions(row,add)
    local q,id=C_QuestLog,row.id
    local watched=q.GetQuestWatchType(id)~=nil
    if not watched or canUnwatch() then
        add(watched and (UNTRACK_QUEST or T('取消追踪','Untrack')) or (TRACK_QUEST or T('追踪任务','Track')),function()
            if (q.GetQuestWatchType(id)~=nil)==watched then QuestMapQuestOptions_TrackQuest(id) end
        end)
    end
    if C_SuperTrack and C_SuperTrack.GetSuperTrackedQuestID then
        local active=C_SuperTrack.GetSuperTrackedQuestID()==id
        add(active and T('取消聚焦','Unfocus') or T('聚焦','Focus'),function()
            if not active then C_SuperTrack.SetSuperTrackedQuestID(id)
            elseif C_SuperTrack.GetSuperTrackedQuestID()==id then C_SuperTrack.ClearAllSuperTracked() end
        end)
    end
    if read(IsInGroup) and read(q.IsPushableQuest,id) and QuestMapQuestOptions_ShareQuest then
        add(SHARE_QUEST,function() QuestMapQuestOptions_ShareQuest(id) end)
    end
    if ChatFrameUtil and GetQuestLink then
        add(SHARE_IN_CHAT or T('分享到聊天','Share in chat'),function()
            local link=GetQuestLink(id)
            if link and not ChatFrameUtil.InsertLink(link) then ChatFrameUtil.OpenChat(link) end
        end)
    end
    if read(q.CanAbandonQuest,id) and QuestMapQuestOptions_AbandonQuest then
        -- Open the client's confirmation (including its list of lost items).
        add(ABANDON_QUEST,function()
            if q.CanAbandonQuest(id) then QuestMapQuestOptions_AbandonQuest(id) end
        end)
    end
end

function M.JournalActions(row,detail)
    local actions={}
    local function add(title,run) actions[#actions+1]={title=title,run=run} end
    if row.header then
        add(T('追踪本区任务','Track this zone'),function() return setWatches(row,true) end)
        if canUnwatch() then
            add(T('取消本区追踪','Untrack this zone'),function() return setWatches(row,false) end)
        end
    else
        questActions(row,add)
    end
    if not detail then
        actions.trackerStart=#actions+1
        add(T('等级排序追踪','Sort tracker by level'),sortWatches)
        add(T('取消所有追踪','Untrack all'),function() return setWatches(nil,false) end)
        add(T('追踪所有','Track all'),function() return setWatches(nil,true) end)
    end
    return actions
end
