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
local displayed=false
local function prompt(on)
    if displayed==on then return end
    displayed=on
    if marker then marker:SetShown(on) end
    local legend = _G.GamepadPersistentInputLegend
    if legend and legend.SetEntryPromptText and legend.groups and legend.groups.MODIFIER then
        local text = on and (WORLD_MAP or T('世界地图', 'World Map')) or BINDING_NAME_TOGGLESHEATH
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
    self:SetBinding(true,key,'TOGGLEWORLDMAP')
    if variant then self:SetBinding(true,variant,'TOGGLEWORLDMAP') end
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
    combatKey:SetAttribute('mc-enabled',true)
    RegisterStateDriver(combatKey,'visibility',rule)
    combatReady=true
end
local function configure()
    if M.Locked() or not bar then return end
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
end
local function combatActive()
    return combatReady and combatKey and combatKey:GetAttribute('mc-bound')==true or false
end

local function install()
    -- A state driver releases the override if combat begins mid-chord. The
    -- binding calls the native TOGGLEWORLDMAP action in Blizzard's context.
    if not owner then
        local o = CreateFrame('Frame',nil,UIParent,'SecureHandlerStateTemplate')
        o:SetAttribute('_onstate-combat', [[ if newstate == 'combat' then self:ClearBindings() end ]])
        RegisterStateDriver(o,'combat','[combat] combat; safe')
        owner = o
    end
    local function bind(key)
        if SetOverrideBinding(owner,true,key,'TOGGLEWORLDMAP') == false then error('binding rejected: '..key) end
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
    if on==bound then prompt(on); return end
    if on then
        if failed then return end
        local ok,err = pcall(install)
        if not ok then
            if owner then pcall(ClearOverrideBindings,owner) end
            failed=tostring(err); return
        end
        if not marker then pcall(makeMarker) end
    elseif owner then
        ClearOverrideBindings(owner)
    end
    bound=on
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
    -- Slot references can be initialized later than the page itself.
    if not combatReady and enabled() and not M.Locked() then configure() end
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
    if M.Locked() then
        if combatActive() then return T('战斗快捷键：已绑定','Combat shortcut: bound') end
        return combatReady and T('战斗快捷键：就绪','Combat shortcut: ready') or T('等待脱战初始化','Waiting for combat to end')
    end
    if combatReady then
        return bound and T('地图（生效中，含战斗）','Map (active, combat enabled)')
            or T('地图（就绪，含战斗）','Map (ready, combat enabled)')
    end
    return bound and T('地图（生效中）', 'Map (active)') or T('地图（就绪）', 'Map (ready)')
end
for _,event in ipairs({'PLAYER_LOGIN','PLAYER_ENTERING_WORLD','PLAYER_REGEN_DISABLED','PLAYER_REGEN_ENABLED',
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
