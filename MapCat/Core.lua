local addon, M = ...
local driver = CreateFrame('Frame')
local interval, spent, refreshAt = 1/40, 0, 0
local wasList, hooked, live, warned, waitingSince
local function say(message) print('|cffffcd73MapCat|r  '..message) end
local function padUI()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end
function M.Locked()
    if InCombatLockdown() then return true end
    local group = Enum and Enum.AddOnRestrictionType
    return group and group.Combat and C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
        and C_RestrictedActions.IsAddOnRestrictionActive(group.Combat) or false
end
-- Questie writes mouse and player coordinates together via BorderFrame:SetTitle.
-- Filter that single string synchronously, leaving normal titles, the minimap and
-- the live MapCat controller readout alone. Do not mutate Questie's settings.
local fullTitle, playerTitle
local function filterTitle(border, text)
    if not live or (issecretvalue and issecretvalue(text)) or type(text) ~= 'string' then return end
    local player = text:match('^Cursor:.-|+%s*(Player:%s*.+)$')
    if not player then return end
    local label = border:GetTitleText()
    if not label then return end
    fullTitle, playerTitle = text, player
    label:SetText(player)
end
local function syncTitle()
    local border = M.map and M.map.BorderFrame
    local label = border and border.GetTitleText and border:GetTitleText()
    if not (label and label.GetText) then return end
    local text = label:GetText()
    if issecretvalue and issecretvalue(text) then return end
    if live then filterTitle(border, text)
    elseif fullTitle then
        if text == playerTitle then label:SetText(fullTitle) end
        fullTitle, playerTitle = nil, nil
    end
end
local function dirty() M.dirty = true end
local function stop()
    driver:SetScript('OnUpdate', nil)
    live, wasList = false, false
    syncTitle()
    if M.hud then M.hud:Hide(); M.ClearHUD() end
    M.ResetCenter()
    M.ReleaseRows()
    M.ReleaseRewards()
end

local function tick(now)
    if not warned and waitingSince and now-waitingSince > .65 then
        waitingSince = nil
        local kind = M.MapMode()
        if kind == 'native' then
            warned = true
            say('未接上全局地图，当前为原生分区图。输入 /mapcat diag 可查看原因。')
        end
    end
    M.UpdateRewards()
    local map, scroll = M.map, _G.QuestScrollFrame
    local list = scroll and scroll.Contents and scroll:IsVisible() and map.IsQuestFocused and map:IsQuestFocused()
    if list then
        M.ResetCenter()
        if not wasList or now >= refreshAt then M.dirty = true; refreshAt = now+1 end
        wasList = true
        local nav = _G.SmartNavigation
        local active = nav and nav.GetActiveFrame and nav:GetActiveFrame()
        if active and active ~= map then M.returnQuest=nil; M.ClearHUD(); M.ClearSelection(); return end
        M.UpdateRows(scroll, now)
        return
    end
    if wasList then M.ClearSelection(); wasList = false end
    -- FocusMap / FocusQuestLogFromMap, A, X, B, zoom, pan and L3 remain native.
    local onMap = map.IsCanvasGamepadFocus and map:IsCanvasGamepadFocus()
          and map.ScrollContainer.gamepadCursorLinesActive ~= false
    if M.returnQuest and (onMap or now>=M.returnQuest.expires) then M.returnQuest=nil end
    local v = onMap and M.ReadView() or nil
    M.CenterTick(v,now)
    if M.db.coords and v then M.CursorHUD(v); return end
    M.ClearHUD()
end

local function update(_, dt)
    spent = spent + dt
    if spent < interval and not (M.returnQuest and M.dirty) then return end
    spent = spent % interval
    local ok, err = pcall(tick, GetTime())
    if not ok then
        M.lastError = tostring(err)
        stop()
        say('本次地图增强已暂停。/mapcat status 可查看原因：'..M.lastError)
    end
end
local function refresh()
    if not (M.db and M.db.enabled and M.map and M.map:IsVisible() and padUI()) then
        if live then stop() end
        return
    end
    if not hooked and type(QuestLogQuests_Update) == 'function' then
        hooksecurefunc('QuestLogQuests_Update', dirty)
        if type(QuestInfo_Display)=='function' then
            hooksecurefunc('QuestInfo_Display', function(template,parent,acceptButton,material,mapView)
                if live and mapView and template==QUEST_TEMPLATE_MAP_REWARDS and MapQuestInfoRewardsFrame
                        and parent==MapQuestInfoRewardsFrame:GetParent() then M.UpdateRewards(true) end
            end)
        end
        hooked = true
    end
    live, M.dirty, spent, refreshAt = true, true, interval, 0
    M.WatchQuestDetails()
    syncTitle()
    waitingSince = GetTime()
    M.hud:Show()
    driver:SetScript('OnUpdate', update)
end
local function attach()
    local map = _G.WorldMapFrame
    if M.map or not (M.db and map and map.ScrollContainer) then return end
    M.map = map
    M.MakeHUD(map)
    local border = map.BorderFrame
    if border and border.SetTitle and border.GetTitleText then
        hooksecurefunc(border, 'SetTitle', filterTitle)
    end
    map:HookScript('OnShow', refresh)
    map:HookScript('OnHide', stop)
    map.ScrollContainer:HookScript('OnSizeChanged', dirty)
    refresh()
end

local function set(key, value)
    M.db[key] = value and true or false
    if key == 'enabled' then M.ActivateAtlas(); M.SyncShortcut() end
    M.ClearSelection(); M.ClearHUD(); refresh()
    if live and key=='preview' and value then M.RequestQuestPreview() end
end
local function registerMenu()
    local api = _G.OpenMapAPI
    if not (api and api.RegisterMenuToggle) then return end
    local function toggle(key, label)
        api.RegisterMenuToggle(addon, {
            id=key, label=label, section='MapCat · 手柄', tab='show',
            icon='Interface\\AddOns\\MapCat\\MapCat.tga',
            get=function() return M.db[key] end, set=function(v) set(key,v) end,
        })
    end
    toggle('enabled', '启用 MapCat')
    toggle('coords', '光标旁显示区域和坐标')
    toggle('stick', '任务列表用右摇杆逐行选择')
    toggle('preview', '选中任务时预览地图位置')
end
local function flag(on) return on and '|cff88deac开|r' or '|cffbbbbbb关|r' end
local function status()
    local kind, _, mod = M.MapMode()
    local view = ({native='原生分区', pad=M.atlas and 'MapCat 内置全局' or 'OpenMap 手柄', stitched='OpenMap 拼接'})[kind]
    if not M.map or not M.map:IsVisible() then view = '未打开' end
    say('0.3.10  '..flag(M.db.enabled)..'   手柄界面 '..flag(padUI())..'   地图：'..(view or kind)..
        '   单列 '..(M.rowCount or 0)..' 项   摇杆逐行 '..flag(M.db.stick)..'   预览 '..flag(M.db.preview)..'   坐标 '..flag(M.db.coords))
    for _, line in ipairs(M.AtlasStatus(kind, mod)) do say(line) end
    say('双肩键 + 左侧面键：'..M.ShortcutStatus())
    if M.lastError then say('上次异常：'..M.lastError) end
end
SLASH_MAPCAT1, SLASH_MAPCAT2 = '/mapcat', '/mcat'
SlashCmdList.MAPCAT = function(text)
    local cmd = (text or ''):lower():match('^%s*(%S*)')
    if cmd == 'on' or cmd == 'off' then set('enabled', cmd=='on')
    elseif cmd == 'preview' or cmd == 'coords' or cmd == 'stick' then set(cmd, not M.db[cmd])
    elseif cmd == 'center' then
        if not (live and M.map:IsCanvasGamepadFocus() and M.CenterPlayer(M.ReadView())) then
            say('请在非战斗状态进入地图导航，确认当前位置可用。')
        end
        return
    elseif cmd == 'world' then
        local mode, engine, module = M.MapMode()
        if mode == 'pad' and module and module.Glide and not M.Locked() then
            M.HoldPreview(); module.Glide(.5, .5, 1)
        elseif mode == 'stitched' and engine and engine.ShowWorld and not M.Locked() then
            M.HoldPreview(); engine.ShowWorld(.5, .5, 1)
        else say('请在非战斗状态打开手柄世界地图后使用。') end
        return
    elseif cmd == 'diag' then
        status()
        local _, _, module = M.MapMode()
        if module and module.PadViewDiag then module.PadViewDiag() end
        return
    elseif cmd ~= 'status' then
        say('LB + RB + X / L1 + R1 + □ 打开地图（非战斗）')
        say('右摇杆或 ↑↓ 选择任务   ← 地图   → 任务栏   左摇杆移动   地图上右摇杆缩放   R3 定位自己')
        say('任务详情：↑↓ 查看奖励   → 试穿装备   右摇杆滚动正文   B 返回原任务')
        say('/mapcat stick 切换摇杆逐行导航 · world 退到全球视图 · diag 查看图层诊断')
        say('/mapcat on 或 off · preview 切换任务预览 · coords 切换坐标 · status 诊断')
        return
    end
    if cmd ~= 'status' and OpenMapAPI and OpenMapAPI.RefreshMenuToggles then OpenMapAPI.RefreshMenuToggles() end
    status()
end

for _, event in ipairs({'ADDON_LOADED','PLAYER_LOGIN','INPUT_DEVICE_INTERFACE_TRANSITION',
    'PLAYER_REGEN_ENABLED','QUEST_LOG_UPDATE','QUEST_TURNED_IN','UI_SCALE_CHANGED'}) do
    driver:RegisterEvent(event)
end
driver:SetScript('OnEvent', function(_, event, name)
    if event == 'ADDON_LOADED' then
        if name == addon then
            if type(MapCatDB) ~= 'table' then MapCatDB = {} end
            M.db = MapCatDB
            for _, key in ipairs({'enabled','preview','coords','stick'}) do
                if M.db[key] == nil then M.db[key] = true end
            end
        elseif name == 'Blizzard_WorldMap' and M.db then M.ActivateAtlas(); attach() end
    elseif event == 'PLAYER_LOGIN' then
        M.ActivateAtlas(); attach(); registerMenu()
    elseif event == 'INPUT_DEVICE_INTERFACE_TRANSITION' then
        C_Timer.After(0, function() M.ActivateAtlas(); refresh() end)
    elseif event == 'PLAYER_REGEN_ENABLED' then
        if not wasList then M.ReleaseRows() end
        if not live then M.ReleaseRewards() end
        dirty()
    elseif event == 'QUEST_TURNED_IN' then
        if live then M.ClearSelection(); M.ClearHUD(); dirty() end
    elseif live then dirty() end
end)
