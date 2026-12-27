-- Which client this toc is for: its data is in Data\Forever and its textures in
-- Media\Textures\Forever (Core.lua's ns.Media.tex). Each client's toc loads its own Client.lua first.
-- Written by hand (not generated).

local _, ns = ...
ns = ns.atlas
if not ns then return end  -- MapCat: an external OpenMap is already loaded.
ns.Client = "Forever"
