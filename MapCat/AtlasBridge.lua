-- Controller-only entry to the embedded MIT OpenMap renderer. No launcher,
-- Ace configuration, optional sharing, key binding or desktop-map takeover.
local _, M = ...
local T = M.T
local atlas = M.atlas
local mod, S, started
if atlas then
    mod, S = atlas:GetModule('worldmap'), atlas.MapStitch
    M.atlasAPI = {
        version = 'built-in',
        Showing = function() return mod.PadViewShown() and 'pad' or false end,
        GetPadMap = function() return mod.PadMap() end,
        MapAt = function(u,v)
            if not S.IsBuilt() then return end
            local path = S.ChainAt(u,v)
            return path[#path]
        end,
        MapFromWorld = function(id,u,v) if S.Rect(id) then return mod.FromWorld(id,u,v) end end,
        WorldFromMap = function(id,x,y) if S.Rect(id) then return mod.ToWorld(id,x,y) end end,
    }
end

local function activate()
    if not mod.db then
        atlas:InitDB()
        local db = mod.db
        db.enabled, db.padMap = true, false
        db.flight, db.boats, db.zeppelins, db.icons = true, true, true, true
        db.zoneLevels, db.dungeonLevels, db.dungeonMaps, db.allQuests = true, true, true, true
        -- Auto (0) restores the individual OpenMap layer thresholds, including on 0.2.x saves.
        db.iconsFrom, db.pinsHidden, db.foundOnly = 0, false, false
        db.maxZoom = 48
        db.reopenView = 'player' -- ordinary map opens start on the current character
        mod.enabled, mod.padWaits = false, true
        -- Collect taxi visits even before the player opens the world map.
        if mod.SetupFlightTracking then mod:SetupFlightTracking() end
    end
    mod.db.padView = M.db.enabled == true
    if not started then
        if not (mod.db.padView and InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()) then return end
        if not _G.WorldMapFrame then return end -- retry at Blizzard_WorldMap's ADDON_LOADED
        mod.StartPadView()
        started = true
    else
        mod.MapCatRefreshView()
    end
end
function M.ActivateAtlas()
    if not (atlas and M.db) then return end
    local ok, err = pcall(activate)
    if not ok then
        atlas.buildError = tostring(err)
        print(T('|cffffcd73MapCat|r 全局地图启动失败：', '|cffffcd73MapCat|r Could not start the world map: ')..atlas.buildError)
    end
end

local function layer(stitch, db, key, option)
    local set = stitch and stitch.GetPinSet and stitch.GetPinSet(key)
    if set and set.pins then
        if set.on == false then return T('关', 'Off') end
        return tostring(#set.pins)
    end
    return db[option] and T('开', 'On') or T('关', 'Off')
end
function M.AtlasStatus(kind, owner)
    local out = {}
    local renderer = atlas or _G.OpenMap
    local db = owner and owner.db
    local stitch = renderer and renderer.MapStitch
    if not db then return {T('地图引擎未就绪，请检查插件目录及 Lua 报错。', 'Map not ready. Check the add-on folder and Lua errors.')} end
    local msg = atlas and T('内置拼接', 'Built-in map') or T('外部 OpenMap', 'External OpenMap')
    if owner.PadViewShown and owner.PadViewShown() and owner.ViewNow then
        local _, _, zoom = owner.ViewNow()
        if zoom then msg = msg..('  %.2f×'):format(zoom) end
    elseif not atlas and not (db.padMap or db.padView) then
        msg = msg..T('：外部手柄图层已关，可停用 OpenMap 后重载，改用内置地图。', ': Gamepad view is disabled in OpenMap. Disable OpenMap and reload to use the built-in map.')
    end
    out[#out+1] = msg..T('   区域等级 ', '   Zone levels: ')..(db.zoneLevels and T('开', 'On') or T('关', 'Off'))..T('   副本等级 ', '   Dungeon levels: ')..(db.dungeonLevels and T('开', 'On') or T('关', 'Off'))
    out[#out+1] = (T('飞行点 %s   副本入口 %s   港口 %s   飞艇 %s', 'Flight points: %s   Entrances: %s   Ports: %s   Zeppelins: %s')):format(
        layer(stitch,db,'flight','flight'), layer(stitch,db,'dungeons','icons'),
        layer(stitch,db,'boats','boats'), layer(stitch,db,'zeppelins','zeppelins'))
    -- Report the exact states drawn by the flight module, not a second scan.
    local flight = atlas and stitch and stitch.GetPinSet and stitch.GetPinSet('flight')
    if flight and flight.pins and #flight.pins>0 then
        local learned = 0
        for _,pin in ipairs(flight.pins) do
            if pin.mapCatKnown then learned=learned+1 end
        end
        out[#out+1] = (T('本角色飞行点：已学 %d   未学 %d', 'Flight points on this character: %d learned, %d not learned')):format(learned,#flight.pins-learned)
    end
    if atlas and atlas.buildError then out[#out+1] = T('地图：', 'Map: ')..atlas.buildError end
    if atlas and atlas.flightError then out[#out+1] = T('飞行点：', 'Flight points: ')..atlas.flightError end
    return out
end
