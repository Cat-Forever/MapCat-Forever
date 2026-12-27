-- The optional dependency resolves load order. Only one owner may draw over
-- the map, re-parent Questie pins, or respond to the zoom stick.
local _, M = ...
if not (_G.OpenMap and _G.OpenMapAPI) then M.atlas = {} end
