-- The native double-shoulder shortcut bar already resolves LB/RB, L1/R1 and
-- the controller's target modifiers. Its left face slot normally draws swords
-- and sheathes the weapon. Override only this layer, not the action button's
-- OnClick, the keyboard M binding, or the gamepad's permanent binding set.
local _, M = ...
local T = M.T
local face = GAMEPAD_FACE_LEFT or 'PAD3'
local watcher = CreateFrame('Frame')
local unit, bar, owner, marker, bound, failed, busy, watchingMap
local function prompt(on)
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
local function want()
    if not (M.db and M.db.enabled and M.db.shortcut and InputUtil and InputUtil.IsGamepadUIEnabled()
            and bar and bar:IsVisible() and not M.Locked()) then return false end
    if WorldMapFrame and WorldMapFrame:IsShown() then return false end
    if unit.GetActiveBar and unit:GetActiveBar() ~= bar then return false end
    if GamepadMode and GamepadMode.IsHUDBindingModifierDown and not GamepadMode.IsHUDBindingModifierDown() then return false end
    local stack = GamepadSharedUtility and GamepadSharedUtility.InputBindingManager
    if stack and stack.IsOnlyCoreBindingSetActive and not stack:IsOnlyCoreBindingSetActive() then return false end
    return true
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
    -- Some clients also report a shoulder as a keyboard modifier. Only bind
    -- actual shoulder modifiers; triggers must keep their own action pages.
    local get = C_CVar and C_CVar.GetCVar or GetCVar
    if get then
        local prefix = ''
        for _,name in ipairs({'Alt','Ctrl','Shift'}) do
            local value = get('GamePadEmulate'..name)
            if value=='PADLSHOULDER' or value=='PADRSHOULDER' then
                prefix = prefix..name:upper()..'-'
            end
        end
        if prefix~='' then bind(prefix..face) end
    end
end
local function sync()
    local on = want()
    if on==bound or M.Locked() then return end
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
function M.RefreshShortcut()
    if not bar then return end
    local watch = M.db and M.db.enabled and M.db.shortcut and bar:IsVisible()
    watcher:SetScript('OnUpdate',watch and M.SyncShortcut or nil)
    M.SyncShortcut()
end
local function hide()
    watcher:SetScript('OnUpdate',nil)
    M.SyncShortcut()
end
local function show()
    -- Only poll while the shortcut layer itself is up. Menus can take over
    -- the controls without hiding the HUD, for example when opening a radial.
    M.RefreshShortcut()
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
    -- also releases X immediately if a trigger switches to a different bar.
    if unit.SetActiveActionBar then hooksecurefunc(unit,'SetActiveActionBar',M.SyncShortcut) end
    if bar:IsVisible() then show() end
end
function M.ShortcutStatus()
    if not M.db.shortcut then return T('已关闭（保留原按键）', 'Off (native binding)') end
    if failed then return T('未生效：', 'Binding error: ')..failed end
    if not bar then return T('等待手柄快捷栏', 'Waiting for the gamepad shortcut bar') end
    if not M.db.enabled or M.Locked() then return T('已暂停', 'Paused') end
    return bound and T('地图（生效中）', 'Map (active)') or T('地图（就绪）', 'Map (ready)')
end
for _,event in ipairs({'PLAYER_LOGIN','PLAYER_ENTERING_WORLD','PLAYER_REGEN_DISABLED','PLAYER_REGEN_ENABLED',
    'ADDON_LOADED','INPUT_DEVICE_INTERFACE_TRANSITION'}) do watcher:RegisterEvent(event) end
watcher:SetScript('OnEvent',function(_,event,name)
    if event=='ADDON_LOADED' and name~='Blizzard_GamepadActionBars' and name~='Blizzard_WorldMap' then return end
    if event=='PLAYER_REGEN_DISABLED' then
        if bound then bound=false; prompt(false) end
        return
    end
    if event=='PLAYER_REGEN_ENABLED' and owner and not M.Locked() then
        ClearOverrideBindings(owner); bound=false
    end
    failed=nil
    if event=='INPUT_DEVICE_INTERFACE_TRANSITION' then C_Timer.After(0,attach) else attach() end
end)
