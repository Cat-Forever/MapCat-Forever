-- Poll R3 for recentering. Polling alone doesn't consume the native ping binding.
local _, M = ...
local T = M.T
local r3 = GAMEPAD_STICK_RIGHT_PRESS or 'PADRSTICK'
local more = GAMEPAD_FACE_TOP or 'PAD4'

-- The map footer hides when focus goes to the journal, including in combat.
-- Its passive children consume the native ping and area dropdown clicks only;
-- neither the journal's Y menus nor the native binding stack are modified.
local centerKey, areaKey, areaBindings
local function prepareKey(parent,name,button)
    local key = CreateFrame('Button', name, parent,
        'SecureHandlerShowHideTemplate,SecureHandlerStateTemplate')
    key:Hide()
    key:EnableMouse(false)
    key:RegisterForClicks('AnyDown','AnyUp')
    key:SetAttribute('mc-key',button)
    key:SetAttribute('_onshow', [[
        self:SetBindingClick(true,self:GetAttribute('mc-key'),self:GetName(),'LeftButton')
    ]])
    key:SetAttribute('_onhide', [[ self:ClearBindings() ]])
    -- An inactive parent keeps the key unbound until the canvas opens.
    key:SetAttribute('_onstate-combat', [[
        if newstate == 'combat' and self:GetAttribute('mc-combat') then
            self:Show()
        else
            self:Hide()
        end
    ]])
    RegisterStateDriver(key,'combat','[combat] combat; safe')
    return key
end

local function setupKey(key,parent,name,button,enabled)
    if key==nil and enabled and M.CanArrange(parent) then
        local ok,result=pcall(prepareKey,parent,name,button)
        if not ok then M.lastError=button..': '..tostring(result); return false end
        key=result
    end
    if key then
        key:SetAttribute('mc-combat',M.atlas~=nil and enabled)
        if not enabled then key:Hide() end
    end
    return key
end

function M.RefreshCenterKey()
    if not M.map or M.Locked() then return end
    -- Do not let the combat state driver reclaim Blizzard's battleground keys.
    local enabled=M.db.enabled and not M.NativeBattleground()
    local footer=M.map.worldMapFooter
    local legend=footer and footer.inputLegend
    centerKey=setupKey(centerKey,legend or M.map.ScrollContainer.gamepadOverlayFrame,'MapCatRecenterKey',r3,enabled)
    areaKey=setupKey(areaKey,legend,'MapCatAreaKey',more,enabled)
end

local function takeMapKeys(footer,down)
    if M.Locked() then return end
    if (down==false and centerKey==nil) or (footer and footer.inputLegend and areaKey==nil) then M.RefreshCenterKey() end
    -- Don't take over an R3 press begun outside the map. A missing stick
    -- releases only R3; the seamless map still doesn't use the area dropdown.
    if centerKey and not down then
        local available=down~=nil
        if centerKey:IsShown()~=available then centerKey:SetShown(available) end
    end
    if areaKey then
        -- Blizzard rebuilds the footer bindings on map changes. Reapply our
        -- click after that handoff, not on every pan or zoom tick.
        local bindings=footer and footer.bindings
        if areaKey:IsShown() and (not footer or areaBindings~=bindings) then areaKey:Hide() end
        if footer and not areaKey:IsShown() then areaKey:Show() end
        areaBindings=bindings
    end
end

local index, previous
local function readButton()
    if not C_GamePad or not C_GamePad.GetDeviceMappedState or not C_GamePad.ButtonBindingToIndex then return end
    if not index then
        local ok, i = pcall(C_GamePad.ButtonBindingToIndex, r3)
        if not ok or (issecretvalue and issecretvalue(i)) or type(i) ~= 'number' or i < 0 then return end
        index = i+1 -- binding API is zero based; mapped button table is one based
    end
    local ok, state = pcall(C_GamePad.GetDeviceMappedState)
    if not ok or (issecretvalue and issecretvalue(state)) or type(state) ~= 'table' then return end
    local buttons = state.buttons
    if (issecretvalue and issecretvalue(buttons)) or type(buttons) ~= 'table' then return end
    local down = buttons[index]
    if (issecretvalue and issecretvalue(down)) or down == nil then return end
    return down == true or down == 1
end

-- Use the same prompt template and layout as the world-map legend. Only the
-- display order is extended, on a private copy: the secure binding list, its
-- callback stack and the original prompt tables are never written to.
local function makeHint(id,padKey,label,afterKey)
    local current, prompt, active, hiddenArea
    local function position(legend, enabled)
        if not M.CanArrange(legend) or not M.CanArrange(legend.promptContainerFrame) then return end
        local arrange = InputPromptLegends.InputPromptLegendMixin.ApplyDefaultPromptPositioning
        if not enabled then return arrange(legend) end
        local order, frames = {}, {}
        local beforeBack, afterIndex
        for _, key in ipairs(legend.promptFramesAddOrder) do
            local entry = legend.promptFrames[key]
            if entry then
                order[#order+1], frames[key] = key, entry
                local icon = entry.InputIcon1
                local pad = icon and icon.mappedButtonKey
                if pad==more and areaKey and areaKey:IsShown() and M.CanArrange(entry) and entry:IsShown() then
                    hiddenArea=entry
                    entry:Hide() -- native positioning skips hidden prompts, leaving no gap
                end
                if pad == afterKey then afterIndex = #order+1 end
                if pad == (GAMEPAD_FACE_RIGHT or 'PAD2') then beforeBack = #order end
            end
        end
        table.insert(order, afterIndex or beforeBack or (#order+1), id)
        frames[id] = prompt
        local view = {
            promptFramesAddOrder=order, promptFrames=frames,
            promptContainerFrame=legend.promptContainerFrame, modifierFrame=legend.modifierFrame,
            wrapAroundRowWidth=legend.wrapAroundRowWidth,
            GetWidth=function() return legend:GetWidth() end,
            SetWidth=function(_,w) legend:SetWidth(w) end,
            SetHeight=function(_,h) legend:SetHeight(h) end,
        }
        arrange(view)
        -- Small displays: use the built-in wrap layout, not a detached floating label.
        local room = UIParent:GetWidth()*UIParent:GetEffectiveScale()/legend:GetEffectiveScale()-16
        if not view.wrapAroundRowWidth and room>100 and legend:GetWidth()>room then
            view.wrapAroundRowWidth=true
            legend:SetWidth(room)
            arrange(view)
        end
    end
    local function removeHint()
        if not active then return end
        active = false
        prompt:Hide()
        if hiddenArea and M.CanArrange(hiddenArea) then hiddenArea:Show() end
        hiddenArea=nil
        pcall(position,current,false)
    end
    local function refreshHint(legend)
        if active and current==legend then
            local ok = pcall(position,legend,true)
            if not ok then removeHint() end
        end
    end
    local function showHint(footer,showCenter)
        local legend = footer and footer.inputLegend
        local mix = InputPromptLegends and InputPromptLegends.InputPromptLegendMixin
        if not (legend and legend:IsVisible() and legend.promptContainerFrame
                and legend.promptFrames and legend.promptFramesAddOrder and legend.ApplyDefaultPromptPositioning
                and mix and mix.ApplyDefaultPromptPositioning) then removeHint(); return end
        if not M.CanArrange(legend) or not M.CanArrange(legend.promptContainerFrame) then return end
        if current ~= legend then
            removeHint()
            local f = CreateFrame('Frame',nil,nil,'InputPromptOneIconWithTextTemplate')
            f:Hide(); f:SetParent(legend.promptContainerFrame)
            f:SetPromptInputIconKey(1,padKey)
            f:SetPromptText(label)
            f:SetIsHoldAction(false)
            f:EnablePrompt()
            hooksecurefunc(legend,'ApplyDefaultPromptPositioning',refreshHint)
            current,prompt = legend,f
        end
        if not active or prompt:IsShown()~=showCenter then
            active=true
            prompt:SetShown(showCenter)
            refreshHint(legend)
        end
    end
    return showHint,removeHint
end
local showHint,removeHint = makeHint('MapCatCenter',r3,T('定位自己', 'Recenter'),GAMEPAD_STICK_LEFT_PRESS or 'PADLSTICK')

function M.ResetCenter()
    takeMapKeys(nil,nil)
    removeHint()
    previous, index = nil, nil
    if M.atlas then M.atlas.r3Held = false end
end

function M.CenterPlayer(v)
    if not v or not M.CanPan(v.kind) then return false end
    local provider = M.atlas or _G.OpenMap
    local safe = provider and provider.Safe
    if not (safe and safe.PlayerPos and safe.Finite and v.api and v.api.WorldFromMap) then return false end
    local id, x, y = safe.PlayerPos()
    if not (M.idOK(id) and safe.Finite(x,y) and x>=0 and x<=1 and y>=0 and y<=1 and (x~=0 or y~=0)) then return false end
    local playerU, playerV = v.api.WorldFromMap(id,x,y)
    if not (safe.Finite(playerU,playerV) and playerU>=0 and playerU<=1 and playerV>=0 and playerV<=1) then return false end
    local zoom = v.zoom
    if not zoom and v.mod and v.mod.ViewNow then zoom = select(3,v.mod.ViewNow()) end
    if not (safe.Finite(zoom) and zoom>0) then return false end
    if v.kind == 'pad' and v.mod and v.mod.Glide then
        if M.atlas then M.atlas.centerUntil = GetTime()+.43 end
        v.mod.Glide(playerU,playerV,zoom)
    elseif v.kind == 'stitched' and v.api.ShowWorld then
        if not v.api.ShowWorld(playerU,playerV,zoom) then return false end
    else return false end
    -- The soft cursor has its own viewport bounds; leave the hardware mouse alone.
    local cursor = _G.SoftCursor
    -- Moving the atlas does not require changing the native cursor in combat.
    if not M.Locked() and cursor and cursor.ResetPosition and cursor:IsShown() and M.CanArrange(cursor) then
        pcall(cursor.ResetPosition,cursor)
    end
    M.HoldPreview()
    return true
end

function M.CenterTick(v,now)
    local map = M.map
    local footer = map.worldMapFooter
    if not v or not M.CanPan(v.kind) or (footer and footer.isShown==false) then
        M.ResetCenter(); return
    end
    local down = readButton()
    takeMapKeys(footer,down)
    if down==nil then index=nil end
    local pressed = down and previous==false
    previous = down
    if M.atlas then
        M.atlas.r3Held = down
        if down then M.atlas.r3ClickUntil = now+.18 end
    end
    if pressed then
        local ok,err = pcall(M.CenterPlayer,v)
        if not ok then M.lastError=tostring(err) end
    end
    -- A layout change in the legend must not disable map input.
    if not pcall(showHint,footer,down~=nil) then removeHint() end
end
