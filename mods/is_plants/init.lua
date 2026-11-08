-- =======================================================================
-- is_plants / init.lua
-- Industrial Survival Plants
--
-- Agriculture for Industrial Survival:
--   * soil fertility score 0..20 (visible dung stages)
--   * fertiliser items (bio + mineral)
--   * plant breeding with genes carried in seeds
--   * fruit stages, seasons and frost / death bushes
-- =======================================================================

is_plants = {}
is_plants.S = minetest.get_translator("is_plants")

local modpath = minetest.get_modpath("is_plants")

-- Order matters: later files use what earlier files define.
dofile(modpath .. "/seasons.lua")
dofile(modpath .. "/genetics.lua")
dofile(modpath .. "/soil.lua")
dofile(modpath .. "/fertilizer.lua")
dofile(modpath .. "/plants.lua")
dofile(modpath .. "/trees.lua")
dofile(modpath .. "/recipes.lua")

minetest.log("action", "[is_plants] Agriculture system loaded (soil, fertiliser, breeding, seasons).")
