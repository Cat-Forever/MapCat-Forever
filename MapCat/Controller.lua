-- Poll R3 for recentering. Polling alone doesn't consume the native ping binding.
local _, M = ...
local T = M.T
local r3 = GAMEPAD_STICK_RIGHT_PRESS or 'PADRSTICK'

-- Only take the R3 click, never the stick axes or other gamepad buttons. The
-- native map footer follows canvas focus, unlike the world map window which
-- stays up in the quest log too. Its child releases R3 even on a combat close.
local centerKey, keyFailed
local function prepareCenterKey(parent)
    local key = CreateFrame('Button', 'MapCatRecenterKey', parent,
        'SecureHandlerShowHideTemplate,SecureHandlerStateTemplate')
    key:Hide()
    key:EnableMouse(false)
    key:RegisterForClicks('AnyDown','AnyUp')
    key:SetAttribute('mc-key',r3)
    key:SetAttribute('_onshow', [[
        self:SetBindingClick(true,self:GetAttribute('mc-key'),self:GetName(),'LeftButton')
    ]])
    key:SetAttribute('_onhide', [[ self:ClearBindings() ]])
    -- The built-in map also supports recentering in combat. An inactive parent
    -- keeps this button invisible (and unbound) until the canvas actually opens.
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

function M.RefreshCenterKey()
    if not M.map or keyFailed or M.Locked() then return end
    if not centerKey then
        if not M.db.enabled then return end
        local footer = M.map.worldMapFooter
        local parent = (footer and footer.inputLegend) or M.map.ScrollContainer.gamepadOverlayFrame
        if not parent or (parent.IsForbidden and parent:IsForbidden()) then return end
        local ok, key = pcall(prepareCenterKey,parent)
        if not ok then
            keyFailed, M.lastError = true, 'R3: '..tostring(key)
            return
        end
        centerKey = key
    end
    centerKey:SetAttribute('mc-combat', M.atlas ~= nil and M.db.enabled)
    if not M.db.enabled then centerKey:Hide() end
end

local function takeCenterKey(on)
    if M.Locked() then return end
    if on and not centerKey then M.RefreshCenterKey() end
    if centerKey and centerKey:IsShown() ~= on then centerKey:SetShown(on) end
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
    local current, prompt, active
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
        pcall(position,current,false)
    end
    local function refreshHint(legend)
        if active and current==legend then
            local ok = pcall(position,legend,true)
            if not ok then removeHint() end
        end
    end
    local function showHint(footer)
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
        if not active then
            active=true
            prompt:Show()
            refreshHint(legend)
        end
    end
    return showHint,removeHint
end
local showHint,removeHint = makeHint('MapCatCenter',r3,T('定位自己', 'Recenter'),GAMEPAD_STICK_LEFT_PRESS or 'PADLSTICK')
local showTry,hideTry = makeHint('MapCatTryOn', GAMEPAD_DPAD_RIGHT or 'PADDRIGHT', T('试穿', 'Try On'), GAMEPAD_DPAD_LEFT or 'PADDLEFT')
function M.ShowTryHint(footer)
    if not pcall(showTry,footer) then hideTry() end
end
M.HideTryHint = hideTry
local showSort,hideSort = makeHint('MapCatSort', GAMEPAD_DPAD_RIGHT or 'PADDRIGHT', T('按等级排序', 'Sort by Level'), GAMEPAD_DPAD_LEFT or 'PADDLEFT')
function M.ShowSortHint(footer)
    if not pcall(showSort,footer) then hideSort() end
end
M.HideSortHint = hideSort

function M.ResetCenter()
    takeCenterKey(false)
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
    if down == nil then M.ResetCenter(); return end
    -- Let an R3 press begun outside the map finish on its original binding.
    if not down then takeCenterKey(true) end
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
    if not pcall(showHint,footer) then removeHint() end
end
