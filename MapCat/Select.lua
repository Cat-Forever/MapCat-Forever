-- The optional dependency resolves load order. Only one owner may draw over
-- the map, re-parent Questie pins, or respond to the zoom stick.
local _, M = ...
if not (_G.OpenMap and _G.OpenMapAPI) then M.atlas = {} end

-- One text locale for MapCat's controls and the atlas' fallback names.
local locale = GetLocale and GetLocale() or 'enUS'
M.chinese = locale == 'zhCN' or locale == 'zhTW'
function M.T(zh, en) return M.chinese and zh or en end
