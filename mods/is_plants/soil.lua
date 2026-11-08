-- is_plants/soil.lua
-- The soil / fertility system.
--
-- Soil is represented by one node family per soil type:
--     is_plants:soil_<type>_<level>   type = loam | clay | sand
--     level = 0 .. 20   (0 = barren, 20 = totally over-fertilised)
--
-- The fertility level is encoded in the node name AND shown visually by
-- combining the base soil texture with one of the 20 ready-made "Dünge"
-- overlay textures (is_plants_duenge_01 .. _20). The higher the level,
-- the more fertiliser is visible on the ground.
--
-- "Düngen": a right click with fertiliser raises the level by exactly 1
-- (see fertilizer.lua).

local S = minetest.get_translator("is_plants")

is_plants.soil_base_texture = {
    loam = "is_plants_soil_loam.png",
    clay = "is_plants_soil_clay.png",
    sand = "is_plants_soil_sand.png",
}

is_plants.soil_types = {"loam", "clay", "sand"}
is_plants.soil_max_level = 20

local soil_type_desc = {
    loam = S("Farmland"),
    clay = S("Clay farmland"),
    sand = S("Sandy farmland"),
}

-- Build the tile list for a given soil type + level.
local function soil_tiles(stype, level)
    local base = is_plants.soil_base_texture[stype] or "default_dirt.png"
    if level >= 1 then
        return {base .. "^is_plants_duenge_" .. string.format("%02d", level) .. ".png"}
    end
    return {base}
end

for _, stype in ipairs(is_plants.soil_types) do
    for level = 0, is_plants.soil_max_level do
        minetest.register_node("is_plants:soil_" .. stype .. "_" .. level, {
            description = soil_type_desc[stype] .. " (" .. level .. ")",
            tiles = soil_tiles(stype, level),
            groups = {
                crumbly = 3,
                soil = 1,
                is_plants_soil = 1,
                -- Keep the inventory tidy: only level 0 in the creative menu.
                not_in_creative_inventory = (level == 0) and 0 or 1,
            },
            sounds = default.node_sound_dirt_defaults(),
        })
    end
end

-- Parse a node name into soil type + level.
function is_plants.parse_soil(name)
    if not name then return nil end
    local stype, level = name:match("^is_plants:soil_(%a+)_(%d+)$")
    if stype then
        return stype, tonumber(level)
    end
    return nil
end

-- Read the soil type + fertility level at a position. Returns nil when
-- the node is not is_plants soil.
function is_plants.get_soil(pos)
    local name = minetest.get_node(pos).name
    return is_plants.parse_soil(name)
end

-- Set the fertility level of a soil node (clamped to 0..20).
-- `stype` is the bare soil name ("loam"), not the full node name.
function is_plants.set_soil_level(pos, stype, level)
    if not stype or type(stype) ~= "string" or stype == "" or not pos then return false end
    level = math.max(0, math.min(is_plants.soil_max_level, math.floor(tonumber(level) or 0)))
    local name = "is_plants:soil_" .. stype .. "_" .. level
    if not minetest.registered_nodes[name] then
        minetest.log("warning", "[is_plants] set_soil_level: unknown soil type '" .. stype .. "'")
        return false
    end
    if minetest.get_node(pos).name ~= name then
        minetest.swap_node(pos, {name = name})
    end
    return true
end

-- Raise the fertility level by exactly one step.
function is_plants.fertilize(pos)
    local stype, level = is_plants.get_soil(pos)
    if not stype then return false end
    if level >= is_plants.soil_max_level then return false end
    is_plants.set_soil_level(pos, stype, level + 1)
    return true
end

-- Map a ground node to an is_plants soil type, or nil if not tillable.
function is_plants.ground_to_soil_type(name)
    if not name then return nil end
    if name == "is_core:clay" then return "clay" end
    if minetest.get_item_group(name, "sand") > 0 then return "sand" end
    if name:find("clay") then return "clay" end
    if minetest.get_item_group(name, "soil") > 0 then return "loam" end
    if minetest.get_item_group(name, "crumbly") > 0 then return "loam" end
    return nil
end

-- Turn a ground node into virgin farmland (level 0). Used by the hoe.
function is_plants.till(pos)
    local name = minetest.get_node(pos).name
    local stype = is_plants.ground_to_soil_type(name)
    if not stype then return false end
    -- Only till the surface (air above).
    local above = minetest.get_node({x = pos.x, y = pos.y + 1, z = pos.z}).name
    if above ~= "air" then return false end
    is_plants.set_soil_level(pos, stype, 0)
    return true
end
