--------------------------------------------------------------------------------
-- Questie's icons from the Questie that draws them all on one shared layer (its PRs 8769, 8770, 8772 and
-- 8791, #773), positioned through Questie.API.
--
-- Until then each icon was a pin of its own on Blizzard's map, placed by a HandlePin Extras.lua wraps. Now
-- OpenMap asks Questie for what the stitched map needs: where each zone lies on the map underneath, how far
-- round it icons show, and the levels they're drawn at. The icons themselves, their list and the module that
-- keeps them are Questie's own: its makers asked that other addons leave them alone (a frame taken by OpenMap
-- could be one Questie was using again elsewhere). Nothing here reads, moves or hooks those buttons.
-- PadView hosts just the shared canvas pin while Blizzard's map is transparent.
--------------------------------------------------------------------------------

local _, ns = ...
ns = ns.atlas
if not ns then return end  -- MapCat: an external OpenMap is already loaded.
local S = ns.MapStitch
local mod = ns:GetModule("worldmap")

local NEAR = 0.5                -- how far round the map underneath (its widths) icons show (Extras.lua's)
local VIEW_NEAR = 1.5           -- ... and round the view, out to this many times its half-size (Extras.lua's)
local ICONS_ABOVE = 5           -- OpenMap's icon sets' levels over S.iconLevel, at the most (Extras.lua's)
local QUEST_OVER = 4            -- Questie's quest icons start this many levels over the base, its townsfolk on it
local MOST_LEVEL = 8992         -- the highest base Questie takes

local map                       -- Blizzard's map, once set up
local zones                     -- every map under the world's: { [0] = WORLD, mapID ... }
local placed = {}               -- the maps the zones have been placed on: mapID -> true
local host, box                 -- the map the box is set on, and the box: { x0, y0, x1, y1 }
local level, lowLevel           -- the base levels asked for (quest icons', townsfolk's), or nil
local failed                    -- Questie.API raised an error: left alone till the next reload

local CALLS = { "SetWorldMapZoneTransform", "SetWorldMapViewport", "ClearWorldMapViewport", "SetWorldMapIconBaseFrameLevel" }
local found                     -- Questie.API, once it has them all
local function Api()
	if found then return found end
	local api = type(_G.Questie) == "table" and _G.Questie.API
	if type(api) ~= "table" then return end
	for _, name in ipairs(CALLS) do
		if type(api[name]) ~= "function" then return end
	end
	found = api
	return api
end

-- Questie.API, if it's the Questie with the shared layer: it came with these calls
mod.QuestieApi = Api

local function Ask(fn, ...)
	local ok, done = pcall(fn, ...)
	if not ok then failed = tostring(done) end
	return ok and done
end

local function Zones()
	if zones then return zones end
	local list = C_Map.GetMapChildrenInfo(S.WORLD, nil, true)
	if type(list) ~= "table" or #list == 0 then return {} end
	zones = { [0] = S.WORLD } -- PadView also projects icons registered directly on Azeroth.
	for _, info in ipairs(list) do zones[#zones + 1] = info.mapID end
	return zones
end

-- Azeroth's rectangle in destination coordinates. The pad view also needs to undo its overrides.
local function ProjectZones(api, id, x, y, width, height, owned)
	local list = Zones()
	if #list == 0 then return end
	for i = owned and 0 or 1, #list do
		local zone = list[i]
		local zl, zr, zt, zb = S.Rect(zone)
		if zl and zr > zl and zb > zt then
			local ok = Ask(api.SetWorldMapZoneTransform, zone, id, x + zl * width, y + zt * height, (zr - zl) * width, (zb - zt) * height)
			if failed then return end
			if ok and owned then owned[zone] = true end
		end
	end
	return true
end

-- where each zone lies on map `id`, from the client's own map rectangles: asked once for each map
local function PlaceZones(api, id)
	if placed[id] then return end
	local l, r, t, b = S.Rect(id)
	if not l or r <= l or b <= t then return end
	placed[id] = ProjectZones(api, id, -l / (r - l), -t / (b - t), 1 / (r - l), 1 / (b - t))
end

-- Quest icons over the other icons, townsfolk just above the art.
local function Lift(api)
	local want = math.min(MOST_LEVEL, math.max((S.artTop or 0) + 1, S.iconLevel + ICONS_ABOVE + 1 - QUEST_OVER))
	local low = math.min(want, (S.artTop or S.iconLevel) + 1)
	if (want ~= level or low ~= lowLevel) and Ask(api.SetWorldMapIconBaseFrameLevel, want, low) then level, lowLevel = want, low end
end

-- the view on map `id`, `k` times its half-size each way
local function ViewBox(id, k)
	local u, v, hu, hv = mod.PinView()
	if not u then return end
	local x0, y0 = mod.FromWorld(id, u - hu * k, v - hv * k)
	local x1, y1 = mod.FromWorld(id, u + hu * k, v + hv * k)
	if ns.Safe.Finite(x0, y0, x1, y1) then return x0, y0, x1, y1 end
end

local function ClearBox(api)
	if host then Ask(api.ClearWorldMapViewport, host) end
	host, box = nil, nil
end

-- Questie told what the map shows now. Each new box has Questie look at every icon it has, so one is asked for
-- only as the map underneath changes or the view leaves the last one, which has room round it
local function Sync()
	if failed or not map then return end
	local api = Api()
	if not api or api.isReady == false then return end
	if (mod.OwnViewOn and mod.OwnViewOn()) or (mod.PadViewOn and mod.PadViewOn()) then return end
	if not (mod.IsStitched() and S.iconLevel) then
		if host then ClearBox(api) end
		if level then level = nil Ask(api.SetWorldMapIconBaseFrameLevel, nil) end
		return
	end
	Lift(api)
	local id = map:GetMapID()
	if not id then return end
	if id == S.WORLD then                                    -- (the whole world: Questie's own places are right)
		if host then ClearBox(api) end
		return
	end
	PlaceZones(api, id)
	if failed then return end
	local x0, y0, x1, y1 = ViewBox(id, 1)
	if host == id and box and (not x0 or (x0 >= box[1] and y0 >= box[2] and x1 <= box[3] and y1 <= box[4])) then return end
	if host and host ~= id then ClearBox(api) end
	x0, y0, x1, y1 = ViewBox(id, VIEW_NEAR)
	local b = { math.min(-NEAR, x0 or 0), math.min(-NEAR, y0 or 0), math.max(1 + NEAR, x1 or 1), math.max(1 + NEAR, y1 or 1) }
	if Ask(api.SetWorldMapViewport, id, b[1], b[2], b[3], b[4]) then host, box = id, b end
end
mod.SyncQuestieLayer = Sync

-- Extras.lua's, as it looks for the copies of the pins library
function mod.SetUpQuestieLayer(worldMap)
	local api = Api()
	if not api then return end
	if not map then
		map = worldMap
		map:HookScript("OnShow", function() Sync() C_Timer.After(0, Sync) C_Timer.After(0.5, Sync) end)
		hooksecurefunc(map, "OnMapChanged", Sync)
		tinsert(S.viewHooks, Sync)
		if type(api.RegisterOnReady) == "function" then pcall(api.RegisterOnReady, function() Sync() end) end
	end
	Sync()
end

--------------------------------------------------------------------------------
-- PadView and the native scroll frame clip their children separately. Raising an icon's frame
-- level can't move it between the two. Host just Questie's canvas-sized pin on a MapCat frame;
-- Questie still owns all its buttons, filtering, sizing, pooling and gamepad hit testing.
--------------------------------------------------------------------------------

local PAD_TEMPLATE = "Questie-WorldMapLayer"
local holder, pad

local function Detach()
	local pin = pad.layer
	if pin and pin:GetParent() == holder then
		pin:ClearAllPoints()
		pin:SetParent(pad.native)
		if pin:GetMap() then pin:SetAllPoints(pad.native) end -- released pins have no anchors
	end
	pad.layer = nil
end

-- Questie anchors its one pin to the native canvas on acquisition. It may not exist until
-- the first icon is projected, or may have been released and acquired again on a map change.
local function Attach(worldMap, native)
	if pad.layer and pad.layer:GetMap() ~= worldMap then Detach() end
	local pin = pad.layer
	if not pin then
		for active in worldMap:EnumeratePinsByTemplate(PAD_TEMPLATE) do pin = active break end
	end
	if not pin then return end
	local parent = pin:GetParent()
	if parent ~= native and parent ~= holder then return end
	if parent == holder and select(2, pin:GetPoint()) == holder then return end
	pad.layer, pad.native = pin, native
	pin:ClearAllPoints()
	pin:SetParent(holder)
	pin:SetAllPoints(holder)
end

function mod.ClearPadQuestie()
	if not pad then return end
	holder:Hide()
	local ok, err = pcall(Detach)
	if not ok then failed = tostring(err) end
	for zone in pairs(pad.owned) do Ask(found.ClearWorldMapZoneTransform, zone, pad.id) end
	if pad.box then Ask(found.ClearWorldMapViewport, pad.id) end
	if level then Ask(found.SetWorldMapIconBaseFrameLevel, nil) end
	level, lowLevel, pad = nil, nil, nil
end

-- Questie multiplies normalized positions by the *native* canvas size. Cancel that size in
-- the zone transforms. The holder scales the coordinates back into pad canvas units so that
-- icons move with the art even between samples, without a full Questie scan on every frame.
local function ProjectPad(worldMap, canvas, show, u, v)
	local id = worldMap:GetMapID()
	if not ns.Safe.Finite(id) or id <= 0 then id = nil end
	if pad and pad.id ~= id then mod.ClearPadQuestie() end
	if not id or failed or not (worldMap.pinPools and worldMap.pinPools[PAD_TEMPLATE]) then return end
	if not holder then
		holder = CreateFrame("Frame", nil, canvas)
		holder:SetAllPoints(canvas)
		holder:Hide()
	end
	if not pad then pad = { id = id, owned = {} } end
	local native = worldMap:GetCanvas()
	Attach(worldMap, native)
	pad.show = show and not pad.unsupported
	if not pad.show then holder:Hide() return end
	local w, h = native:GetSize()
	local px, nativePx = canvas:GetEffectiveScale(), native:GetEffectiveScale()
	local hu, hv = mod.ViewHalfExtents()
	if not ns.Safe.Finite(w, h, px, nativePx, u, v, hu, hv)
		or w <= 0 or h <= 0 or px <= 0 or nativePx <= 0 or hu <= 0 or hv <= 0 then
		pad.show = false
		holder:Hide()
		return
	end

	-- Keep icon sizes close during a zoom and restore the exact scale once it settles.
	local scale = px / nativePx
	local resize = not pad.scale or w ~= pad.w or h ~= pad.h or scale < pad.scale * 0.8 or scale > pad.scale * 1.25
		or (scale == pad.last and scale ~= pad.scale)
	pad.last = scale
	if resize then
		local W, H = S.Size()
		local sx, sy = W * scale / w, H * scale / h
		if not ProjectZones(found, id, 0, 0, sx, sy, pad.owned) then return end
		if not next(pad.owned) then pad.unsupported = true return end
		Lift(found)
		pad.scale, pad.w, pad.h, pad.sx, pad.sy = scale, w, h, sx, sy
	end
	local b = pad.box
	if resize or not b or u - hu < b[1] or v - hv < b[2] or u + hu > b[3] or v + hv > b[4] then
		hu, hv = hu * VIEW_NEAR, hv * VIEW_NEAR
		if not Ask(found.SetWorldMapViewport, id, (u - hu) * pad.sx, (v - hv) * pad.sy,
			(u + hu) * pad.sx, (v + hv) * pad.sy) then
			holder:Hide()
			pad.unsupported = true
			return
		end
		pad.box = { u - hu, v - hv, u + hu, v + hv }
	end
	if resize then
		-- Questie applies the batch next frame. Change scale with it, not a frame ahead.
		local current = pad
		C_Timer.After(0, function()
			if pad ~= current or pad.scale ~= scale then return end
			holder:SetScale(1 / scale)
			if pad.show then holder:Show() end
		end)
	else
		holder:Show()
	end
end

function mod.SyncPadQuestie(worldMap, canvas, show, u, v)
	if failed then return end
	local api = Api()
	if not api or not api.isReady or type(api.ClearWorldMapZoneTransform) ~= "function" then return end
	local ok, err = pcall(ProjectPad, worldMap, canvas, show, u, v)
	if not ok then failed = tostring(err) end
	if failed then mod.ClearPadQuestie() end
end

function mod.PadQuestieDiag()
	if not Api() then return end
	if failed then return ns.T("共享图层接入失败：", "Shared layer failed: ") .. failed end
	local profile = Questie.db and Questie.db.profile
	if profile and (profile.enabled == false or profile.enableMapIcons == false) then
		return ns.T("Questie 设置中已关闭世界地图任务图标", "World map quest icons disabled in Questie")
	end
	if not pad then return ns.T("共享图层未启动", "Shared layer inactive") end
	if pad.unsupported then return ns.T("不支持当前地图", "Unsupported map") end
	if not holder:IsShown() then return ns.T("共享图层已隐藏，请放大世界地图", "Shared layer hidden; zoom in on the world map") end
	if not pad.layer then return ns.T("等待共享图层", "Waiting for shared layer") end
	return ns.T("共享图层已接入", "Shared layer active")
end
