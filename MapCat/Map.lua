-- MapCat / WoW Forever. Geometry is always in overlay units, from the top left.
-- One renderer per session: the built-in Atlas or the separately enabled OpenMap.
local _, M = ...
local T = M.T
local min, max = math.min, math.max
local function number(n)
    return not (issecretvalue and issecretvalue(n)) and type(n) == 'number' and n == n and math.abs(n) < math.huge
end
local function inside(x, y)
    return number(x) and number(y) and x >= 0 and x <= 1 and y >= 0 and y <= 1
end
local function idOK(id) return number(id) and id > 0 end
M.idOK = idOK

-- The last map of a stitched hit can be a continent or Azeroth at sea or in
-- a gap between zones. Such coordinates are not usable zone coordinates.
local lastLocal
function M.IsLocalMap(id)
    if not idOK(id) or id==947 or id==1414 or id==1415 then return false end
    if id == lastLocal then return true end
    local info = C_Map.GetMapInfo(id)
    if (issecretvalue and issecretvalue(info)) or not info or (issecretvalue and issecretvalue(info.name))
            or not info.name or info.name == '' then return false end
    local t = info.mapType
    local types = Enum and Enum.UIMapType
    if (issecretvalue and issecretvalue(t)) or not t or not types or not (t==types.Zone or t==types.Micro or t==types.Dungeon) then return false end
    lastLocal = id
    return true
end

-- The player belongs to their current zone, not the zone under the cursor
-- or the map currently previewed for a quest.
function M.PlayerCoords()
    local provider=M.atlas or _G.OpenMap
    local safe=provider and provider.Safe
    if not (safe and safe.PlayerPos) then return end
    local id,x,y=safe.PlayerPos()
    if not inside(x,y) or (x==0 and y==0) or not M.IsLocalMap(id) then return end
    return T('玩家：%.1f, %.1f','Player: %.1f, %.1f'):format(x*100,y*100)
end

-- Keep integration with the addon's private module confined to this file.
local function worldModule()
    local om = M.atlas or _G.OpenMap
    if type(om) == 'table' and type(om.GetModule) == 'function' then return om:GetModule('worldmap') end
end
function M.MapMode()
    local api, mod = M.atlasAPI or _G.OpenMapAPI, worldModule()
    local kind = api and api.Showing and api.Showing()
    if not kind and mod and mod.PadViewShown and mod.PadViewShown() then kind = 'pad' end
    if not kind and api and api.IsStitched and api.IsStitched() then kind = 'stitched' end
    return kind or 'native', api, mod
end

local function rect(frame, root)
    if not frame then return end
    local l, b, w, h = frame:GetRect()
    local left, top = root:GetLeft(), root:GetTop()
    if not (number(l) and number(b) and number(w) and number(h) and number(left) and number(top)) or w <= 0 or h <= 0 then return end
    local k = frame:GetEffectiveScale() / root:GetEffectiveScale()
    return l*k-left, top-(b+h)*k, w*k, h*k
end

-- Don't use OpenMapAPI.PadCursorPosition(): in API v7 that reads the MOUSE.
-- Project the actual SoftCursor through the visible canvas, not the hidden
-- Blizzard map underneath it. Re-read the transform even when the stick is idle.
local view = {}
function M.ReadView()
    local kind, api, mod = M.MapMode()
    if mod and ((mod.DungeonViewShown and mod.DungeonViewShown()) or
                (mod.MenuShown and mod.MenuShown())) then return end
    local chooser = _G.MapCatDungeonChooser or _G.OpenMapDungeonChooser
    if chooser and chooser:IsVisible() then return end
    local w, h = M.hud:GetSize()
    if w < 1 or h < 1 then return end
    local canvas, id, z
    if kind == 'native' then
        if M.NativeBattleground() then return end -- no world-map HUD, recenter or quest glide
        canvas, id = M.map.ScrollContainer.Child, M.map:GetMapID()
    elseif kind == 'pad' then
        if api and api.GetPadMap then
            local cv, world, _, _, zoom = api.GetPadMap()
            canvas, id, z = cv, world, zoom
        end
    end
    local l, t, cw, ch = rect(canvas, M.hud)
    -- Original stitched mode & older PadView: use half extents in world units.
    if not l and kind ~= 'native' and mod and mod.ViewNow and mod.ViewHalfExtents then
        local u, v, zoom = mod.ViewNow()
        if not (number(zoom) and zoom > 0 and number(u) and number(v)) then return end
        local du, dv = mod.ViewHalfExtents(zoom)
        if not (number(du) and du > 0 and number(dv) and dv > 0) then return end
        cw, ch = w/(2*du), h/(2*dv)
        l, t, z = w/2-u*cw, h/2-v*ch, zoom
    end
    if not l or cw <= 0 or ch <= 0 then return end
    if kind ~= 'native' and not (api and api.MapAt and api.MapFromWorld) then return end
    view.kind, view.api, view.mod, view.id, view.zoom = kind, api, mod, id, z
    view.l, view.t, view.w, view.h = l, t, cw, ch
    return view
end

function M.CursorPoint(v)
    local soft = _G.SoftCursor
    if not (soft and soft:IsShown()) then return end
    local l, t, w, h = rect(soft, M.hud)
    if not l then return end
    local px, py = l + w/2, t + h/2
    local worldX, worldY = (px-v.l)/v.w, (py-v.t)/v.h
    if not inside(worldX, worldY) then return end
    local id, x, y = v.id, worldX, worldY
    if v.kind ~= 'native' then
        id = v.api.MapAt(worldX, worldY)
        if not M.IsLocalMap(id) then return end
        x, y = v.api.MapFromWorld(id, worldX, worldY)
    end
    if M.IsLocalMap(id) and inside(x, y) then return id, x, y, px, py end
end

-- Reuse the pin OpenMap has already hit-tested for the controller. Never scan
-- all icons every frame, read tooltip text, or dispatch a click of our own.
local transport = { boat=T('船只', 'Boat'), zeppelin=T('飞艇', 'Zeppelin'), airship=T('飞船', 'Airship') }
local function hoveredLabel(v, px, py)
    local tip, om = _G.GameTooltip, M.atlas or _G.OpenMap
    if not (om and tip and tip.GetOwner) or (tip.IsForbidden and tip:IsForbidden()) or not tip:IsShown() then return end
    local pin = tip:GetOwner()
    if not pin or (pin.IsForbidden and pin:IsForbidden()) or not pin:IsVisible() or not pin.look or not inside(pin.u,pin.v) then return end
    local dx, dy = px-v.l-pin.u*v.w, py-v.t-pin.v*v.h
    if (dx*dx+dy*dy) * M.hud:GetEffectiveScale()^2 > 14^2 then return end
    local node = pin.node and om.MapFlights and om.MapFlights.nodes[pin.node]
    if node and node[1] then
        local label = T('飞行点  ·  ', 'Flight point  ·  ')..node[1]
        if not M.atlas then return label end
        return label..'  ·  '..(pin.mapCatKnown and T('已学习', 'Learned') or T('未学习', 'Not learned'))
    end
    if pin.instances and pin.instances[1] then
        local inst = pin.instances[1]
        local name = om.MapStitch.InstanceName(inst) or inst[2]
        local kind = inst[3] and T('团队副本', 'Raid') or T('副本', 'Dungeon')
        if #pin.instances > 1 then return (T('副本入口  ·  %s 等 %d 个', 'Entrance  ·  %s (%d instances)')):format(name,#pin.instances) end
        local range = ''
        if inst[4] and v.mod and v.mod.db and v.mod.db.dungeonLevels then
            range = '  '..inst[4]..((inst[5] and inst[4]~=inst[5]) and ('–'..inst[5]) or '')
        end
        return kind..'  ·  '..name..range
    end
    local kind = transport[pin.kind]
    if kind then
        local dest = pin.away or (pin.to and v.api.MapAt(pin.to[1], pin.to[2]))
        local info = idOK(dest) and C_Map.GetMapInfo(dest)
        return info and info.name and (kind..'  →  '..info.name) or kind
    end
end
function M.CursorHUD(v)
    local id, x, y, px, py = M.CursorPoint(v)
    local hint
    if id and v.kind ~= 'native' then
        local ok, label = pcall(hoveredLabel, v, px, py)
        if ok and not (issecretvalue and issecretvalue(label)) then hint = label end
    end
    M.DrawCursor(id, x, y, px, py, hint)
end

local function nativePOI(quest, id)
    if not (idOK(id) and C_QuestLog and C_QuestLog.GetQuestsOnMap) then return end
    for _, p in ipairs(C_QuestLog.GetQuestsOnMap(id) or {}) do
        if idOK(p.questID) and p.questID == quest and not p.isMapIndicatorQuest and inside(p.x, p.y) then return p.x, p.y end
    end
end

-- Only preview real quest POIs. A zone centre is not a quest coordinate.
-- No selection, tracking, waypoints or SetMapID calls are needed for a preview.
function M.FindQuest(v, quest)
    local api, mod = v.api, v.mod
    local id = GetQuestUiMapID and GetQuestUiMapID(quest)
    if not idOK(id) then id = nil end
    local worldX, worldY, zone
    if mod and mod.QuestWorld then worldX, worldY, zone = mod.QuestWorld(quest, id) end
    if inside(worldX, worldY) then
        id = M.IsLocalMap(zone) and zone or api.MapAt(worldX, worldY)
    elseif id and api.WorldFromMap then
        local x, y = nativePOI(quest, id)
        if x then worldX, worldY = api.WorldFromMap(id, x, y) end
    end
    if idOK(id) and inside(worldX, worldY) then return { id=id, u=worldX, v=worldY } end
end

function M.GlideToQuest(v, p)
    if not M.CanPan(v.kind) then return end
    local mod = v.mod
    local z = v.zoom
    if mod and mod.FitZoom then
        local ok, fit = pcall(mod.FitZoom, p.id)
        if ok and number(fit) and fit > 0 then z = min(32, max(3, fit)) end
    end
    if v.kind == 'pad' and mod and mod.Glide then
        mod.Glide(p.u, p.v, z)
    elseif v.kind == 'stitched' and v.api.ShowWorld then
        v.api.ShowWorld(p.u, p.v, z)
    end
end

-- Levels belong to the native area heading and the dungeon icon, not the coordinate strip.
function M.ZoneName(id)
    local info = C_Map.GetMapInfo(id)
    if issecretvalue and (issecretvalue(info) or (info and issecretvalue(info.name))) then return '' end
    return info and info.name or ''
end
