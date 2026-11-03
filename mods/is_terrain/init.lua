-- is_terrain/init.lua
-- Entry point of the world generator mod
-- Loads all submodules in the correct order

is_terrain = {}

local modpath = minetest.get_modpath("is_terrain")
local mg_name = minetest.get_mapgen_setting("mg_name")

minetest.log("action", "[is_terrain] Loading realistic world generator (Mapgen: " .. mg_name .. ")")

-------------------------------------------------------------------------------
-- MAPGEN ALIASES
-------------------------------------------------------------------------------
dofile(modpath .. "/aliases.lua")

-------------------------------------------------------------------------------
-- IMPORTANT: ALWAYS LOAD BIOMES!
-- Biomes must be registered before everything else so that
-- geology, ores, decorations, and the custom mapgen can access them.
-------------------------------------------------------------------------------
dofile(modpath .. "/biomes.lua")

-------------------------------------------------------------------------------
-- BRANCH: Singlenode vs. normal mapgen
-------------------------------------------------------------------------------

if mg_name == "singlenode" then
    ----------------------------------------------------------------------------
    -- SINGLENODE PATH
    ----------------------------------------------------------------------------
    minetest.log("action", "[is_terrain] Singlenode mode: Custom Terrain Generator Pipeline active.")

    -- Geological strata
    dofile(modpath .. "/geology.lua")

    -- Ore distribution
    dofile(modpath .. "/ores.lua")

    -- Decorations
    dofile(modpath .. "/decorations.lua")

    -- Custom Terrain Generator (on_generated callback)
    dofile(modpath .. "/mapgen_custom.lua")

else
    ----------------------------------------------------------------------------
    -- NORMAL MAPGEN PATH (v7, v5, flat, carpathian, etc.)
    ----------------------------------------------------------------------------
    minetest.log("action", "[is_terrain] Normal mapgen mode (" .. mg_name .. "): Standard pipeline active.")

    -- Geological strata
    dofile(modpath .. "/geology.lua")

    -- Ore distribution
    dofile(modpath .. "/ores.lua")

    -- Decorations
    dofile(modpath .. "/decorations.lua")

end

minetest.log("action", "[is_terrain] World generator fully loaded.")
