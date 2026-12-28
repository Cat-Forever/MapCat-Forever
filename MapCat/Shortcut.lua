-- The native double-shoulder shortcut bar already resolves LB/RB, L1/R1 and
-- the controller's target modifiers. Its left face slot normally draws swords
-- and sheathes the weapon. Override only this layer, not the action button's
-- OnClick, the keyboard M binding, or the gamepad's permanent binding set.
local addon, M = ...
local T = M.T
local face = GAMEPAD_FACE_LEFT or 'PAD3'
local watcher = CreateFrame('Frame')
local unit, bar, owner, marker, bound, failed, busy, watchingMap
local combatKey, combatReady, combatError
local WORLD_ACTION = 'TOGGLEWORLDMAP'
local mapAction, clickTarget, clickButton = WORLD_ACTION

-- A map add-on can temporarily redirect M to a button (e.g. DungeonNav).
-- Never copy a spell, macro, or unrelated permanent binding to the controller.
local function mapBinding()
    if not GetBindingAction then return WORLD_ACTION end
    local ok, action = pcall(GetBindingAction, 'M', true)
    if not ok or (issecretvalue and issecretvalue(action)) or type(action) ~= 'string' then return WORLD_ACTION end
    local target, button = action:match('^CLICK ([^:%s]+):([^:%s]+)$')
    if not target or not _G[target] then return WORLD_ACTION end
    local valid, base = pcall(GetBindingAction, 'M', false)
    if valid and not (issecretvalue and issecretvalue(base)) and base == WORLD_ACTION then
        return action, target, button
    end
    return WORLD_ACTION
end

local displayed=false
local function prompt(on)
    local action = on and mapAction
    if displayed==action then return end
    displayed=action
    if marker then marker:SetShown(on) end
    local legend = _G.GamepadPersistentInputLegend
    if legend and legend.SetEntryPromptText and legend.groups and legend.groups.MODIFIER then
        local label = clickTarget and T('地图', 'Map') or WORLD_MAP or T('世界地图', 'World Map')
        local text = on and label or BINDING_NAME_TOGGLESHEATH
        if text then pcall(legend.SetEntryPromptText,legend,'MODIFIER',face,text) end
    end
end
local function makeMarker()
    local b = bar.faceLeftButton or (bar.Right and bar.Right.ActionButton1)
    local src = b and b.SpecialActionIcon
    if not src then return end
    local tex = b:CreateTexture(nil,'BACKGROUND',nil,2)
    tex:Hide(); tex:SetAllPoints(src)
    tex:SetTexture('Interface\\Icons\\INV_Misc_Map_01')
    for i=1,src:GetNumMaskTextures() do tex:AddMaskTexture(src:GetMaskTexture(i)) end
    marker = tex
end
local function enabled()
    return M.db and M.db.enabled and M.db.shortcut and true or false
end
local function want()
    if not (InputUtil and InputUtil.IsGamepadUIEnabled()
            and bar and bar:IsVisible()) then return false end
    if WorldMapFrame and WorldMapFrame:IsShown() then return false end
    if unit.GetActiveBar and unit:GetActiveBar() ~= bar then return false end
    if GamepadMode and GamepadMode.IsHUDBindingModifierDown and not GamepadMode.IsHUDBindingModifierDown() then return false end
    local stack = GamepadSharedUtility and GamepadSharedUtility.InputBindingManager
    if stack and stack.IsOnlyCoreBindingSetActive and not stack:IsOnlyCoreBindingSetActive() then return false end
    return true
end
-- Resolve the same physical button for the normal and combat paths. Only
-- emulator modifiers belonging to bumpers are included; triggers are not.
local function buttonConfig()
    local get = C_CVar and C_CVar.GetCVar or GetCVar
    local prefix, skip = '', ''
    if get then
        for _,name in ipairs({'Alt','Ctrl','Shift'}) do
            local value = get('GamePadEmulate'..name)
            if value=='PADLSHOULDER' or value=='PADRSHOULDER' then
                prefix=prefix..name:upper()..'-'
            elseif value=='PADLTRIGGER' or value=='PADRTRIGGER' then
                skip=skip..'[mod:'..name:lower()..'] hide; '
            end
        end
    end
    return prefix~='' and (prefix..face) or nil, skip..'[combat] show; hide'
end

-- This invisible child inherits visibility from the existing *shortcut slot*,
-- not from UIParent. Only the client runs these two secure handlers. They
-- neither change the native button's script nor call a panel API from Lua.
local activate = [[
    self:ClearBindings()
    self:SetAttribute('mc-bound',nil)
    if not self:GetAttribute('mc-enabled') or not SecureCmdOptionParse('[combat] yes') then return end
    local map = self:GetFrameRef('world')
    if map and map:IsProtected() and map:IsVisible() then return end
    local key = self:GetAttribute('mc-face')
    local variant = self:GetAttribute('mc-variant')
    local target = self:GetAttribute('mc-target')
    if target then
        local button = self:GetAttribute('mc-button')
        self:SetBindingClick(true,key,target,button)
        if variant then self:SetBindingClick(true,variant,target,button) end
    else
        self:SetBinding(true,key,'TOGGLEWORLDMAP')
        if variant then self:SetBinding(true,variant,'TOGGLEWORLDMAP') end
    end
    self:SetAttribute('mc-bound',true)
]]
local release = [[
    self:ClearBindings()
    self:SetAttribute('mc-bound',nil)
]]
local function prepareCombat()
    if M.Locked() or not bar then return end
    if not enabled() then
        if combatKey and combatReady then
            combatKey:SetAttribute('mc-enabled',nil)
            UnregisterStateDriver(combatKey,'visibility')
            combatKey:Hide()
            ClearOverrideBindings(combatKey)
        end
        combatReady=false
        return
    end
    local slot = bar.faceLeftButton or (bar.Right and bar.Right.ActionButton1)
    -- Don't make a third-party replacement button protected by parenting to it.
    if not (slot and slot.IsProtected and slot:IsProtected() and not (slot.IsForbidden and slot:IsForbidden())) then
        combatError=T('未找到原生安全快捷键按钮','Native secure shortcut slot unavailable')
        return
    end
    if not marker then pcall(makeMarker) end
    if not combatKey then
        local key=CreateFrame('Frame',nil,slot,'SecureHandlerShowHideTemplate')
        key:Hide()
        key:SetAttribute('_onhide',release)
        key:SetAttribute('_onshow',activate)
        key:SetAttribute('mc-face',face)
        combatKey=key
    end
    local map=_G.WorldMapFrame
    if map and map.IsProtected and map:IsProtected() and not (map.IsForbidden and map:IsForbidden()) then
        combatKey:SetFrameRef('world',map)
    end
    local variant,rule=buttonConfig()
    combatKey:SetAttribute('mc-variant',variant)
    combatKey:SetAttribute('mc-target',clickTarget)
    combatKey:SetAttribute('mc-button',clickButton)
    combatKey:SetAttribute('mc-enabled',true)
    RegisterStateDriver(combatKey,'visibility',rule)
    combatReady=true
end
local function configure(onlyIfChanged)
    if M.Locked() or not bar then return end
    local action, target, button = mapBinding()
    if onlyIfChanged and action == mapAction then return end
    if action ~= mapAction then failed=nil end
    mapAction, clickTarget, clickButton = action, target, button
    combatError=nil
    local ok,err=pcall(prepareCombat)
    if not ok then
        combatError=tostring(err)
        combatReady=false
        if combatKey then
            pcall(combatKey.SetAttribute,combatKey,'mc-enabled',nil)
            pcall(UnregisterStateDriver,combatKey,'visibility')
            pcall(combatKey.Hide,combatKey)
            pcall(ClearOverrideBindings,combatKey)
        end
    end
    return true
end
local function combatActive()
    return combatReady and combatKey and combatKey:GetAttribute('mc-bound')==true or false
end

local function install()
    -- A state driver releases the override if combat begins mid-chord.
    if not owner then
        local o = CreateFrame('Frame',nil,UIParent,'SecureHandlerStateTemplate')
        o:SetAttribute('_onstate-combat', [[ if newstate == 'combat' then self:ClearBindings() end ]])
        RegisterStateDriver(o,'combat','[combat] combat; safe')
        owner = o
    end
    local function bind(key)
        local result
        if clickTarget then
            result = SetOverrideBindingClick(owner,true,key,clickTarget,clickButton)
        else
            result = SetOverrideBinding(owner,true,key,WORLD_ACTION)
        end
        if result == false then error('binding rejected: '..key) end
    end
    bind(face)
    local variant=buttonConfig()
    if variant then bind(variant) end
end
local function sync()
    if M.Locked() then
        -- Read-only feedback. All combat binding changes belong to the client.
        prompt(combatActive() and want())
        return
    end
    local on = enabled() and want()
    local desired = on and mapAction
    if desired==bound then prompt(on); return end
    if on then
        if failed then return end
        local ok,err = pcall(install)
        if not ok then
            if owner then pcall(ClearOverrideBindings,owner) end
            bound=false; prompt(false)
            failed=tostring(err); return
        end
        if not marker then pcall(makeMarker) end
    elseif owner then
        ClearOverrideBindings(owner)
    end
    bound=desired
    prompt(on)
end
function M.SyncShortcut()
    if not bar or busy then return end
    busy=true
    local ok,err=pcall(sync)
    if not ok then failed=tostring(err) end
    busy=false
end
local function refreshWatcher()
    local watch = (enabled() or combatReady) and bar:IsVisible()
    watcher:SetScript('OnUpdate',watch and M.SyncShortcut or nil)
    M.SyncShortcut()
end
function M.RefreshShortcut()
    if not bar then return end
    configure()
    refreshWatcher()
end
local function hide()
    watcher:SetScript('OnUpdate',nil)
    M.SyncShortcut()
end
local function show()
    -- Recheck M on each chord, even for overrides that don't fire UPDATE_BINDINGS.
    if enabled() then configure(combatReady) end
    refreshWatcher()
end
local function attach()
    if M.Locked() then return end
    if not watchingMap and WorldMapFrame then
        WorldMapFrame:HookScript('OnShow',M.SyncShortcut)
        watchingMap=true
    end
    if bar then M.RefreshShortcut(); return end
    unit=GamepadMainActionBarFrame and GamepadMainActionBarFrame.PageUnit
    bar=unit and (unit.ShortcutsActionBar or (unit.actionBars and unit.actionBars.shortcutsBar))
    if not bar then return end
    bound=false
    bar:HookScript('OnShow',show)
    bar:HookScript('OnHide',hide)
    -- OnShow runs just before the page selects its active bar. This hook
    -- releases the regular override if a trigger switches to a different bar.
    if unit.SetActiveActionBar then hooksecurefunc(unit,'SetActiveActionBar',M.SyncShortcut) end
    M.RefreshShortcut()
end
function M.ShortcutStatus()
    if bar and M.Locked() and enabled()~=(combatReady or false) and not combatError then
        return T('设置待脱战生效','Setting pending until combat ends')
    end
    if not M.db.shortcut then return T('已关闭（保留原按键）', 'Off (native binding)') end
    if failed then return T('未生效：', 'Binding error: ')..failed end
    if not bar then return T('等待手柄快捷栏', 'Waiting for the gamepad shortcut bar') end
    if not M.db.enabled then return T('已暂停', 'Paused') end
    if combatError then return T('战斗快捷键不可用：','Combat shortcut unavailable: ')..combatError end
    local state
    if M.Locked() then
        if not combatReady then return T('等待脱战初始化','Waiting for combat to end') end
        state = combatActive() and T('战斗快捷键：已绑定','Combat shortcut: bound') or T('战斗快捷键：就绪','Combat shortcut: ready')
    elseif combatReady then
        state = bound and T('地图（生效中，含战斗）','Map (active, combat enabled)')
            or T('地图（就绪，含战斗）','Map (ready, combat enabled)')
    else
        state = bound and T('地图（生效中）', 'Map (active)') or T('地图（就绪）', 'Map (ready)')
    end
    return state..' → '..mapAction
end

-- Let all add-ons finish their zone/binding handlers before sampling M. Our
-- own override changes may also fire UPDATE_BINDINGS, so skip unchanged actions.
local pending
local function refreshBinding()
    pending=false
    if enabled() and configure(true) then refreshWatcher() end
end
for _,event in ipairs({'PLAYER_LOGIN','PLAYER_ENTERING_WORLD','PLAYER_REGEN_DISABLED','PLAYER_REGEN_ENABLED',
    'ZONE_CHANGED_NEW_AREA','UPDATE_BINDINGS',
    'ADDON_LOADED','INPUT_DEVICE_INTERFACE_TRANSITION','CVAR_UPDATE',
    'ADDON_ACTION_BLOCKED','ADDON_ACTION_FORBIDDEN','ADDON_RESTRICTION_STATE_CHANGED'}) do watcher:RegisterEvent(event) end
watcher:SetScript('OnEvent',function(_,event,name,action)
    if event=='ADDON_ACTION_BLOCKED' or event=='ADDON_ACTION_FORBIDDEN' then
        if not (issecretvalue and (issecretvalue(name) or issecretvalue(action))) and name==addon then
            M.lastError=event..': '..tostring(action)
        end
        return
    end
    if event=='ADDON_RESTRICTION_STATE_CHANGED' then
        if name~=Enum.AddOnRestrictionType.Combat or action~=Enum.AddOnRestrictionState.Inactive then return end
        -- PLAYER_REGEN_ENABLED can arrive while the add-on restriction is still active.
        event='PLAYER_REGEN_ENABLED'
    end
    if event=='CVAR_UPDATE' and not (type(name)=='string' and name:lower():match('^gamepademulate')) then return end
    if event=='ADDON_LOADED' and name~='Blizzard_GamepadActionBars' and name~='Blizzard_WorldMap' then return end
    local bindingEvent = event=='ZONE_CHANGED_NEW_AREA' or event=='UPDATE_BINDINGS'
    if bindingEvent or event=='PLAYER_ENTERING_WORLD' or event=='PLAYER_REGEN_ENABLED' then
        if not pending and not M.Locked() then
            pending=true
            C_Timer.After(0,refreshBinding)
        end
        if bindingEvent then return end
    end
    if event=='PLAYER_REGEN_DISABLED' then
        bound=false
        M.SyncShortcut()
        return
    end
    if (event=='PLAYER_REGEN_ENABLED' or event=='CVAR_UPDATE') and not M.Locked() then
        if owner then ClearOverrideBindings(owner) end
        if combatKey then combatKey:Hide(); ClearOverrideBindings(combatKey) end
        bound=false
    end
    failed=nil
    if event=='INPUT_DEVICE_INTERFACE_TRANSITION' then C_Timer.After(0,attach) else attach() end
end)
