-- Non-interactive decoration only. Keep the game's diamond, crosshair and buttons.
local _, M = ...
local floor, min, max = math.floor, math.min, math.max
local plate, name, coords, detail
local function ink(parent, r, g, b, a, layer)
    local tex = parent:CreateTexture(nil, layer or 'ARTWORK')
    tex:SetColorTexture(r, g, b, a)
    return tex
end
local function rule(parent, side, r, g, b, a, thickness)
    local line = ink(parent, r, g, b, a)
    if side == 'LEFT' or side == 'RIGHT' then
        line:SetWidth(thickness or 1)
        line:SetPoint('TOP'..side); line:SetPoint('BOTTOM'..side)
    else
        line:SetHeight(thickness or 1)
        line:SetPoint(side..'LEFT'); line:SetPoint(side..'RIGHT')
    end
    return line
end

function M.MakeHUD(map)
    local hud = CreateFrame('Frame', nil, map)
    M.hud = hud
    hud:SetAllPoints(map.ScrollContainer)
    hud:SetFrameLevel(9995)
    hud:EnableMouse(false)
    hud:Hide()
    -- A fixed-width number field prevents the plate jumping as digits change.
    plate = CreateFrame('Frame', nil, hud)
    plate:SetSize(208, 32)
    -- The controller's native bronze frame, without a colored sidebar.
    local bg = plate:CreateTexture(nil,'BACKGROUND')
    bg:SetAllPoints()
    if bg.SetAtlas and pcall(bg.SetAtlas,bg,'gamepad-footer-slot-bg') then
        local border = plate:CreateTexture(nil,'BORDER')
        border:SetAllPoints()
        pcall(border.SetAtlas,border,'gamepad-footer-slot-frameneutral')
    else
        bg:SetColorTexture(.06,.045,.035,.9)
    end
    name = plate:CreateFontString(nil, 'OVERLAY', 'GameFontNormal')
    name:SetPoint('TOPLEFT', 13, -9)
    name:SetTextColor(1, .82, 0)
    name:SetJustifyH('LEFT')
    name:SetWordWrap(false)
    coords = plate:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    coords:SetPoint('TOPRIGHT', -13, -9)
    coords:SetJustifyH('RIGHT')
    coords:SetTextColor(1, .98, .91)
    coords:SetText('100.0, 100.0')
    plate.numberWidth = max(83, math.ceil(coords:GetStringWidth()) + 4)
    coords:SetWidth(plate.numberWidth)
    detail = plate:CreateFontString(nil, 'OVERLAY', 'GameFontHighlight')
    detail:SetPoint('TOPLEFT', 13, -28)
    detail:SetJustifyH('LEFT'); detail:SetWordWrap(false)
    detail:Hide()
    plate:Hide()
end

local function movePlate(x, y)
    x, y = floor(x + .5), floor(y + .5)
    if plate.lastX ~= x or plate.lastY ~= y then
        plate:ClearAllPoints(); plate:SetPoint('TOPLEFT', M.hud, 'TOPLEFT', x, -y)
        plate.lastX, plate.lastY = x, y
    end
    plate:Show()
end

function M.ClearHUD()
    if not plate then return end
    if plate:IsShown() then plate:Hide() end
    M.readout = nil
end

function M.DrawCursor(id, x, y, px, py, hint)
    local w, h = M.hud:GetSize()
    local margin = -1
    if not id or px < margin or py < margin or px > w-margin or py > h-margin then
        M.ClearHUD(); return
    end
    if not M.db.coords or not M.IsLocalMap(id) or w < 165 or h < 65 then plate:Hide(); M.readout = nil; return end
    if plate.zone ~= id or plate.mapWidth ~= w or plate.hint ~= hint then
        plate.zone, plate.mapWidth = id, w
        local title = M.ZoneName(id)
        name:SetText(title)
        local nw = min(math.ceil(name:GetStringWidth()) + 3, w-plate.numberWidth-50, 195)
        name:SetWidth(nw)
        local pw = nw + plate.numberWidth + 38
        plate.hint = hint
        if hint then
            detail:SetText(hint)
            pw = max(pw, min(w-12, 316, math.ceil(detail:GetStringWidth())+28))
            detail:SetWidth(pw-26); detail:Show()
        else detail:Hide() end
        plate:SetHeight(hint and 51 or 32)
        plate:SetWidth(pw)
    end
    local text = ('%.1f, %.1f'):format(100*x, 100*y)
    if text ~= M.readout then coords:SetText(text); M.readout = text end
    -- Stay on the map and clear of the pointer. Above the bottom edge, flip up.
    local pw = plate:GetWidth()
    local left = min(w-pw-6, max(6, px-pw/2))
    local top = py+26
    if top+plate:GetHeight()+6 > h then top = py-26-plate:GetHeight() end
    -- Icons use ANCHOR_RIGHT tooltips. Favour the free side of the cursor.
    if hint and px > pw+26 then left = px-pw-18 end
    movePlate(left, max(4, top))
end

local highlight
-- Allocate the rail when the map attaches, before the first combat opening.
function M.PrepareHighlight(scroll)
    if not highlight and scroll and scroll.Contents then
        -- This is part of the scroll child, so the rail clips and scrolls with it.
        highlight = CreateFrame('Frame', nil, scroll.Contents)
        highlight:EnableMouse(false)
        highlight:SetFrameLevel(scroll.Contents:GetFrameLevel()+12)
        ink(highlight, 1, .72, .18, .095, 'BACKGROUND'):SetAllPoints()
        rule(highlight, 'LEFT', 1, .80, .34, 1, 3)
        rule(highlight, 'TOP', .98, .78, .38, .62)
        rule(highlight, 'BOTTOM', .98, .78, .38, .62)
        highlight:Hide()
    end
end
function M.Highlight(scroll, row)
    if not row or row == scroll.SearchBox then
        if highlight then highlight:Hide() end
        return
    end
    if not highlight then M.PrepareHighlight(scroll) end
    if not M.CanArrange(highlight) then return end
    highlight:ClearAllPoints()
    local left = (scroll.Contents:GetLeft() or 0) - (row:GetLeft() or 0) + 2
    highlight:SetPoint('TOPLEFT', row, 'TOPLEFT', left, 0)
    highlight:SetPoint('BOTTOMRIGHT', row, 'BOTTOMRIGHT', 0, 0)
    highlight:Show()
end
