-- is_terrain/aliases.lua
-- Mapgen Node Aliases
-- Links the internal mapgen names to is_core and default nodes.
--
-- IMPORTANT: Minetest Game ("default") already registers most of the mapgen_*
-- aliases in default/mapgen.lua. "default" is a hard dependency of is_core and
-- therefore always loads before is_terrain, and minetest.register_alias()
-- refuses to overwrite an alias that is already defined (it only writes a
-- "Not registering alias" warning to the log).
--
-- The helper below makes that explicit: an alias is only registered when the
-- name is still free. Everything default has already set up is left untouched
-- and reported once in the log, instead of spamming the log with warnings on
-- every start. If a different base rock than default:stone is wanted for the
-- mapgen, default's alias has to be replaced deliberately (see the note in the
-- Industrial Survival README).

local applied, skipped = 0, 0

local function set_alias(name, target)
    if minetest.registered_items[name] ~= nil or minetest.registered_aliases[name] ~= nil then
        skipped = skipped + 1
        return false
    end
    if not minetest.registered_items[target] then
        minetest.log("warning", "[is_terrain] Alias target missing: " .. target ..
            " (for " .. name .. ")")
        skipped = skipped + 1
        return false
    end
    minetest.register_alias(name, target)
    applied = applied + 1
    return true
end

-------------------------------------------------------------------------------
-- BASE ROCK OF THE MAPGEN
-- The mapgen fills the world with this node.
-------------------------------------------------------------------------------
set_alias("mapgen_stone", "is_core:stone")

-------------------------------------------------------------------------------
-- WATER AND LAVA
-- The nodes of "default" are used when that mod is present.
-------------------------------------------------------------------------------
if minetest.registered_nodes["default:water_source"] then
    set_alias("mapgen_water_source",       "default:water_source")
    set_alias("mapgen_river_water_source", "default:river_water_source")
    set_alias("mapgen_lava_source",        "default:lava_source")
else
    minetest.log("warning", "[is_terrain] default:water_source not found! " ..
        "Please set mapgen_water_source manually in aliases.lua.")
end

-------------------------------------------------------------------------------
-- SURFACE MATERIALS FOR THE MAPGEN
-- These aliases are used by biomes and decorations.
-------------------------------------------------------------------------------

-- Standard surface -> brown loam (general soil)
set_alias("mapgen_dirt", "is_core:loam_brown")

-- Grass soil: biomes override the surface with their own nodes anyway.
if minetest.registered_nodes["default:dirt_with_grass"] then
    set_alias("mapgen_dirt_with_grass", "default:dirt_with_grass")
end

-- Sand
set_alias("mapgen_sand", "is_core:sand")

-- Gravel
set_alias("mapgen_gravel", "is_core:gravel")

-- Snow / Ice
if minetest.registered_nodes["default:snowblock"] then
    set_alias("mapgen_dirt_with_snow", "default:dirt_with_snow")
    set_alias("mapgen_snowblock",      "default:snowblock")
    set_alias("mapgen_snow",           "default:snow")
    set_alias("mapgen_ice",            "default:ice")
end

minetest.log("action", "[is_terrain] Aliases: " .. applied .. " registered, " ..
    skipped .. " already defined by another mod.")
