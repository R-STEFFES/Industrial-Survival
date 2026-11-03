-- is_terrain/aliases.lua
-- Mapgen Node Aliases
-- Links internal mapgen names to is_core and default nodes.

-------------------------------------------------------------------------------
-- MANDATORY: Base rock of the mapgen
-- The mapgen fills the world with this. is_core:stone replaces default:stone.
-------------------------------------------------------------------------------
minetest.register_alias("mapgen_stone", "is_core:stone")

-------------------------------------------------------------------------------
-- WATER AND LAVA
-- If default is present, its nodes are used.
-- Otherwise, you would need to create custom water nodes in is_core.
-------------------------------------------------------------------------------
if minetest.registered_nodes["default:water_source"] then
    minetest.register_alias("mapgen_water_source",       "default:water_source")
    minetest.register_alias("mapgen_river_water_source", "default:river_water_source")
    minetest.register_alias("mapgen_lava_source",        "default:lava_source")
else
    minetest.log("warning", "[is_terrain] default:water_source not found! " ..
        "Please set mapgen_water_source manually in aliases.lua.")
end

-------------------------------------------------------------------------------
-- SURFACE MATERIALS FOR THE MAPGEN
-- These aliases are used by biomes and decorations.
-------------------------------------------------------------------------------

-- Standard surface → brown loam (general soil)
minetest.register_alias("mapgen_dirt",            "is_core:loam_brown")

-- Grass soil → in is_terrain we use loam_brown as a base;
-- biomes override the surface with their own nodes.
-- If default:dirt_with_grass exists, it remains for biome compatibility.
if minetest.registered_nodes["default:dirt_with_grass"] then
    minetest.register_alias("mapgen_dirt_with_grass", "default:dirt_with_grass")
end

-- Sand
minetest.register_alias("mapgen_sand", "is_core:sand")

-- Gravel
minetest.register_alias("mapgen_gravel", "is_core:gravel")

-- Snow / Ice (if default is present)
if minetest.registered_nodes["default:snowblock"] then
    minetest.register_alias("mapgen_dirt_with_snow", "default:dirt_with_snow")
    minetest.register_alias("mapgen_snowblock",      "default:snowblock")
    minetest.register_alias("mapgen_snow",           "default:snow")
    minetest.register_alias("mapgen_ice",            "default:ice")
end

minetest.log("action", "[is_terrain] Aliases set.")
