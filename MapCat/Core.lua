local addon, M = ...
local T = M.T
local driver = CreateFrame('Frame')
local interval, spent = 1/40, 0
local live, warned, waitingSince
local function say(message) print('|cffffcd73MapCat|r  '..message) end
local function padUI()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end
-- Only yield our own canvas. A separately installed OpenMap owns its rendering.
-- Check the player's instance, not the zone currently selected on the map.
function M.NativeBattleground()
    if not (M.atlas and IsInInstance) then return false end
    local _, kind = IsInInstance()
    return M.atlas.Safe.Value(kind) == 'pvp'
end
function M.Locked()
    if InCombatLockdown() then return true end
    local group = Enum and Enum.AddOnRestrictionType
    return group and group.Combat and C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
        and C_RestrictedActions.IsAddOnRestrictionActive(group.Combat) or false
end
-- Only the private pad canvas can be moved without touching the native map.
-- Combat is not an on/off switch for rendering or reading the controller.
function M.CanPan(kind)
    if kind=='pad' and M.atlas then return true end
    return (kind=='pad' or kind=='stitched') and not M.Locked()
end
function M.CanArrange(frame)
    return frame and not (frame.IsForbidden and frame:IsForbidden())
        and not (M.Locked() and frame.IsProtected and frame:IsProtected())
end
-- Keep the native title's text for measuring the coordinate anchor, even
-- when the heading is hidden in either map mode.
local playerLabel, playerOffset, nextTitle
local function showPlayer(label,coords)
    if not coords then
        if playerLabel then playerLabel:Hide() end
        return
    end
    if not playerLabel then
        local parent=label:GetParent()
        if not M.CanArrange(parent) then return end
        playerLabel=parent:CreateFontString(nil,'OVERLAY','GameFontNormal')
        playerLabel:SetWordWrap(false)
    end
    local offset=-math.ceil(label:GetUnboundedStringWidth()/2)-12
    if offset~=playerOffset then
        playerLabel:SetPoint('RIGHT',label,'CENTER',offset,0)
        playerOffset=offset
    end
    if playerLabel:GetText()~=coords then playerLabel:SetText(coords) end
    playerLabel:Show()
end

-- Questie writes cursor and player coordinates in place of the title.
-- Keep the original for handoff when MapCat is no longer active.
local fullTitle, centerTitle, hidHeading
local function syncTitle(written)
    if not live and not fullTitle and not hidHeading then return showPlayer() end
    local border = M.map and M.map.BorderFrame
    local label = border and border.GetTitleText and border:GetTitleText()
    if not (label and label.GetText and M.CanArrange(label)) then return showPlayer() end
    local text = label:GetText()
    if (issecretvalue and issecretvalue(text)) or type(text)~='string' then return showPlayer() end
    -- An explicit SetTitle supersedes the previous source, even if Questie
    -- reset it to exactly the heading we were displaying.
    local original = not written and text==centerTitle and fullTitle or text
    local display,coords = original
    if live then
        coords = original:match('^Cursor:.-|+%s*(Player:%s*.+)$')
        if coords then
            display = M.map:IsMaximized() and WORLD_MAP or MAP_AND_QUEST_LOG
        elseif original==MAP_AND_QUEST_LOG or original==WORLD_MAP or original=='' then
            local ok,position=pcall(M.PlayerCoords)
            if ok then coords=position end
        end
    end
    if display~=original then fullTitle,centerTitle=original,display
    else fullTitle,centerTitle=nil,nil end
    if text~=display then label:SetText(display) end
    -- Hide only the stock heading, not the container shared with playerLabel.
    if live and (display==MAP_AND_QUEST_LOG or display==WORLD_MAP) then
        if label:IsShown() then label:Hide(); hidHeading=true end
    elseif hidHeading then
        label:Show(); hidHeading=nil
    end
    showPlayer(label,coords)
end
local function dirty() M.dirty = true end
local function stop()
    driver:SetScript('OnUpdate', nil)
    live = false
    syncTitle()
    if M.hud then M.hud:Hide(); M.ClearHUD() end
    M.ResetCenter()
    M.ReleaseColumns()
end

function M.HasCanvasFocus()
    local map=M.map
    return map.IsCanvasGamepadFocus and map:IsCanvasGamepadFocus()
        and map.ScrollContainer.gamepadCursorLinesActive~=false
end

local function tick(now)
    if not warned and waitingSince and now-waitingSince > .65 then
        waitingSince = nil
        local kind = M.MapMode()
        if kind == 'native' and not M.NativeBattleground() then
            warned = true
            say(T('未接上全局地图，当前为原生分区图。输入 /mapcat diag 可查看原因。', 'Using the native zone map instead of the seamless map. Type /mapcat diag for details.'))
        end
    end
    M.UpdateColumns(now)
    if now>=nextTitle then nextTitle=now+.2; syncTitle() end
    local v = M.HasCanvasFocus() and M.ReadView() or nil
    M.CenterTick(v,now)
    if M.db.coords and v then M.CursorHUD(v); return end
    M.ClearHUD()
end

local function update(_, dt)
    spent = spent + dt
    if spent < interval then return end
    spent = spent % interval
    local now = GetTime()
    local ok, err = pcall(tick, now)
    if not ok then
        M.lastError = tostring(err)
        stop()
        say(T('本次地图增强已暂停。/mapcat status 可查看原因：', 'Map enhancements paused. Type /mapcat status for details: ')..M.lastError)
    end
end

local function refresh()
    if not (M.db and M.db.enabled and M.map and M.map:IsVisible() and padUI()) then
        if live then stop() end
        return
    end
    live, M.dirty, spent = true, true, interval
    syncTitle()
    waitingSince = GetTime()
    nextTitle = waitingSince+.2
    M.hud:Show()
    driver:SetScript('OnUpdate', update)
end
local function refreshKeys()
    M.RefreshCenterKey()
    local ok,err=pcall(M.RefreshJournalKeys)
    if not ok then M.lastError='Journal keys: '..tostring(err) end
end
local function attach()
    local map = _G.WorldMapFrame
    if M.map or not (M.db and map and map.ScrollContainer) then return end
    M.map = map
    M.MakeHUD(map)
    refreshKeys()
    local border = map.BorderFrame
    if border and border.SetTitle and border.GetTitleText then
        hooksecurefunc(border, 'SetTitle', function() syncTitle(true) end)
    end
    map:HookScript('OnShow', refresh)
    map:HookScript('OnHide', stop)
    map.ScrollContainer:HookScript('OnSizeChanged', dirty)
    refresh()
end

local shortcutSetting, fadeSetting, loggedIn
local shortcutLabel = T('使用 LB + RB + X 打开地图', 'Open the map with LB + RB + X')
local fadeLabel = T('移动时地图透明度', 'Map transparency while moving')
local FADE_DEFAULT, FADE_MAX, FADE_STEP = 50, 90, 5
local function applyFade(value)
    value = tonumber(value)
    if not (value and value >= 0 and value <= FADE_MAX) then value = FADE_DEFAULT end
    M.db.moveFadePercent = math.floor(value / FADE_STEP + .5) * FADE_STEP
    -- The slider measures transparency; the renderer needs the remaining opacity.
    M.atlas.padMoveAlpha = 1 - M.db.moveFadePercent / 100
end
local function applyShortcut(value)
    M.db.shortcut = value == true
    M.RefreshShortcut()
    if M.Locked() then say(T('快捷键更改将在脱战后生效。','Shortcut changes apply after combat.')) end
    if OpenMapAPI and OpenMapAPI.RefreshMenuToggles then OpenMapAPI.RefreshMenuToggles() end
end
local function registerSettings()
    if shortcutSetting or not M.db or not (Settings and Settings.RegisterVerticalLayoutCategory
        and Settings.RegisterProxySetting and Settings.VarType and Settings.CreateCheckbox
        and Settings.RegisterAddOnCategory) then return end
    local category = Settings.RegisterVerticalLayoutCategory(addon)
    shortcutSetting = Settings.RegisterProxySetting(category, 'MAPCAT_MAP_SHORTCUT',
        Settings.VarType.Boolean, shortcutLabel, true, function() return M.db.shortcut end, applyShortcut)
    Settings.CreateCheckbox(category, shortcutSetting, T(
        '双肩键 + 左侧面键打开地图（PS：L1 + R1 + □，任天堂：L + R + Y）。支持战斗中开图。取消勾选保留原按键，战斗中更改将在脱战后生效。',
        'Both bumpers + left face button (PS: L1 + R1 + Square; Nintendo: L + R + Y). Works in combat. Uncheck to keep the native binding. Changes made in combat apply after combat.'))
    if M.atlas and Settings.VarType.Number and Settings.CreateSliderOptions and Settings.CreateSlider then
        fadeSetting = Settings.RegisterProxySetting(category, 'MAPCAT_MOVE_FADE', Settings.VarType.Number,
            fadeLabel, FADE_DEFAULT, function() return M.db.moveFadePercent end, applyFade)
        local options = Settings.CreateSliderOptions(0, FADE_MAX, FADE_STEP)
        if options.SetLabelFormatter and MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label then
            options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(v) return ('%.0f%%'):format(v) end)
        end
        Settings.CreateSlider(category, fadeSetting, options, T(
            '数值越高，移动时越容易看清地图后方的路。设为 0% 可关闭淡化。停步或乘坐飞行路线时，地图始终不透明。',
            'Higher values reveal more of the world behind the map. Set to 0% to disable fading. The map stays opaque while stopped or on a flight path.'))
    end
    Settings.RegisterAddOnCategory(category)
end
local function set(key, value)
    if key == 'shortcut' then
        if shortcutSetting then shortcutSetting:SetValue(value, true) else applyShortcut(value) end
        return
    end
    M.db[key] = value and true or false
    if key == 'enabled' then M.ActivateAtlas(); M.RefreshShortcut(); refreshKeys() end
    M.HoldPreview(); refresh()
end
local function registerMenu()
    local api = _G.OpenMapAPI
    if not (api and api.RegisterMenuToggle) then return end
    local function toggle(key, label)
        api.RegisterMenuToggle(addon, {
            id=key, label=label, section=T('MapCat · 手柄', 'MapCat · Gamepad'), tab='show',
            icon='Interface\\AddOns\\MapCat\\MapCat.tga',
            get=function() return M.db[key] end, set=function(v) set(key,v) end,
        })
    end
    toggle('enabled', T('启用 MapCat', 'Enable MapCat'))
    toggle('shortcut', shortcutLabel)
    toggle('coords', T('光标旁显示区域和坐标', 'Show zone and coordinates at cursor'))
    toggle('stick', T('任务列表用右摇杆逐行选择', 'Browse quests with the right stick'))
    toggle('preview', T('选中任务时预览地图位置', 'Preview selected quest on the map'))
end
local function flag(on) return on and T('|cff88deac开|r', '|cff88deacOn|r') or T('|cffbbbbbb关|r', '|cffbbbbbbOff|r') end
local function status()
    local kind, _, mod = M.MapMode()
    local view = ({native=T('原生分区', 'Native zone'), pad=M.atlas and T('MapCat 内置全局', 'MapCat built-in world map') or T('OpenMap 手柄', 'OpenMap gamepad'), stitched=T('OpenMap 拼接', 'OpenMap stitched')})[kind]
    local battleground = kind == 'native' and M.NativeBattleground()
    if battleground then view = T('原生战场', 'Native battleground') end
    local preview = battleground and M.db.preview and T('暂停', 'Paused') or flag(M.db.preview)
    if not M.map or not M.map:IsVisible() then view = T('未打开', 'Closed') end
    say('0.5.3  '..flag(M.db.enabled)..T('   手柄界面 ', '   Gamepad UI: ')..flag(padUI())..T('   地图：', '   Map: ')..(view or kind)..
        T('   任务行 ', '   Rows: ')..(M.rowCount or 0)..T(' 项   摇杆逐行 ', '   Stick navigation: ')..flag(M.db.stick)..T('   预览 ', '   Preview: ')..preview..T('   坐标 ', '   Coordinates: ')..flag(M.db.coords))
    if M.columnStatus then say(T('地图布局：','Map layout: ')..M.columnStatus) end
    if not battleground then
        for _, line in ipairs(M.AtlasStatus(kind, mod)) do say(line) end
    end
    say(T('双肩键 + 左侧面键：', 'Bumpers + left face button: ')..M.ShortcutStatus())
    if M.lastError then say(T('上次异常：', 'Last error: ')..M.lastError) end
end
SLASH_MAPCAT1, SLASH_MAPCAT2 = '/mapcat', '/mcat'
SlashCmdList.MAPCAT = function(text)
    local cmd, arg = (text or ''):lower():match('^%s*(%S*)%s*(.-)%s*$')
    if cmd == 'on' or cmd == 'off' then set('enabled', cmd=='on')
    elseif cmd == 'shortcut' then
        if arg == '' then set('shortcut', not M.db.shortcut)
        elseif arg == 'on' or arg == 'off' then set('shortcut', arg == 'on')
        else say('/mapcat shortcut [on|off]'); return end
        say(shortcutLabel..': '..flag(M.db.shortcut))
        return
    elseif cmd == 'fade' then
        if not M.atlas then say(T('移动透明度仅适用于 MapCat 内置地图。', 'This setting only applies to the built-in MapCat map.')); return end
        if arg ~= '' then
            local value = tonumber(arg)
            if not value or value < 0 or value > FADE_MAX or value % FADE_STEP ~= 0 then
                say(T('/mapcat fade 0–90（每档 5）', '/mapcat fade 0–90 (steps of 5)')); return
            end
            if fadeSetting then fadeSetting:SetValue(value, true) else applyFade(value) end
        end
        say(fadeLabel..': '..M.db.moveFadePercent..'%')
        return
    elseif cmd == 'preview' or cmd == 'coords' or cmd == 'stick' then set(cmd, not M.db[cmd])
    elseif cmd == 'center' then
        if not (live and M.map:IsCanvasGamepadFocus() and M.CenterPlayer(M.ReadView())) then
            say(T('请进入地图导航，并确认当前位置可用。', 'Focus the map and check that your position is available.'))
        end
        return
    elseif cmd == 'world' then
        local mode, engine, module = M.MapMode()
        if mode == 'pad' and module and module.Glide and M.CanPan(mode) then
            M.HoldPreview(); module.Glide(.5, .5, 1)
        elseif mode == 'stitched' and engine and engine.ShowWorld and M.CanPan(mode) then
            M.HoldPreview(); engine.ShowWorld(.5, .5, 1)
        else say(T('请先打开手柄世界地图。', 'Open the gamepad world map first.')) end
        return
    elseif cmd == 'diag' then
        status()
        local _, _, module = M.MapMode()
        if module and module.PadViewDiag then module.PadViewDiag() end
        return
    elseif cmd ~= 'status' then
        say(T('/mapcat shortcut on 或 off · 开关地图快捷键', '/mapcat shortcut on or off: toggle the map shortcut'))
        if M.atlas then say('/mapcat fade 0–90 · '..fadeLabel..': '..M.db.moveFadePercent..'%') end
        if M.db.shortcut then say(T('LB + RB + X / L1 + R1 + □ 打开地图（含战斗）', 'LB + RB + X / L1 + R1 + Square: open map (including combat)')) end
        say(T('右摇杆或 ↑↓ 选择任务   ← 地图   → 任务栏   左摇杆移动   地图上右摇杆缩放   R3 定位自己', 'Right stick or Up/Down: quests   Left: map   Right: quests   Left stick: pan   Right stick: zoom   R3: recenter'))
        if M.Locked() then
            say(T('战斗中：A 查看详情   ↑↓ 查看奖励   右摇杆滚动正文   B 返回列表或关闭地图', 'In combat: A: details   Up/Down: rewards   Right stick: scroll   B: back to list or close map'))
        else
            say(T('列表 Y：等级排序追踪、取消所有追踪、追踪所有   详情 Y：当前任务选项', 'Y in list: sort tracker by level, untrack all, track all   Y in details: current quest options'))
            say(T('→ / A 进入详情   ↑↓ 查看奖励   → 试穿   右摇杆滚动正文   ← 返回列表   B 关闭地图', 'Right / A: details   Up/Down: rewards   Right: try on   Right stick: scroll   Left: list   B: close map'))
        end
        say(T('/mapcat stick 切换摇杆逐行导航 · world 退到全球视图 · diag 查看图层诊断', '/mapcat stick: toggle row navigation · world: zoom out · diag: layer details'))
        say(T('/mapcat on 或 off · preview 切换任务预览 · coords 切换坐标 · status 诊断', '/mapcat on or off · preview: quest previews · coords: coordinates · status: diagnostics'))
        return
    end
    if cmd ~= 'status' and OpenMapAPI and OpenMapAPI.RefreshMenuToggles then OpenMapAPI.RefreshMenuToggles() end
    status()
end

for _, event in ipairs({'ADDON_LOADED','PLAYER_LOGIN','PLAYER_ENTERING_WORLD','ZONE_CHANGED_NEW_AREA','INPUT_DEVICE_INTERFACE_TRANSITION',
    'PLAYER_REGEN_ENABLED','PLAYER_REGEN_DISABLED','QUEST_WATCH_LIST_CHANGED','SUPER_TRACKING_CHANGED',
    'QUEST_LOG_UPDATE','QUEST_TURNED_IN','UI_SCALE_CHANGED'}) do
    driver:RegisterEvent(event)
end
driver:SetScript('OnEvent', function(_, event, name)
    if event == 'ADDON_LOADED' then
        if name == addon then
            if type(MapCatDB) ~= 'table' then MapCatDB = {} end
            M.db = MapCatDB
            M.db.threeColumns = nil -- obsolete test1 preference
            -- The per-character saved table is also available with external OpenMap.
            if type(MapCatAtlasCharDB)~='table' then MapCatAtlasCharDB={} end
            if type(MapCatAtlasCharDB.foldedZones)~='table' then MapCatAtlasCharDB.foldedZones={} end
            M.foldedZones=MapCatAtlasCharDB.foldedZones
            if M.atlas then applyFade(M.db.moveFadePercent) end
            for _, key in ipairs({'enabled','preview','coords','stick','shortcut'}) do
                if M.db[key] == nil then M.db[key] = true end
            end
        elseif loggedIn and name and name:match('^Blizzard_Settings') then registerSettings()
        elseif name == 'Blizzard_WorldMap' and M.db then M.ActivateAtlas(); attach() end
    elseif event == 'PLAYER_LOGIN' then
        loggedIn = true
        M.ActivateAtlas(); attach(); registerMenu(); registerSettings()
    elseif event == 'PLAYER_ENTERING_WORLD' or event == 'ZONE_CHANGED_NEW_AREA' then
        -- The map may stay open across a transfer. Switch canvases without
        -- stopping the journal or changing the saved map/preview settings.
        if M.atlas and M.map and M.map:IsShown() then M.ActivateAtlas() end
        refreshKeys()
    elseif event == 'INPUT_DEVICE_INTERFACE_TRANSITION' then
        C_Timer.After(0, function() M.ActivateAtlas(); refreshKeys(); refresh() end)
    elseif event == 'PLAYER_REGEN_DISABLED' then
        if live then M.SuspendJournalInput() end
    elseif event == 'PLAYER_REGEN_ENABLED' then
        C_Timer.After(0, refreshKeys)
        if not live then M.ReleaseColumns() end
        dirty()
    elseif event == 'QUEST_TURNED_IN' then
        if live then M.HoldPreview(); dirty() end
    elseif live then dirty() end
end)
