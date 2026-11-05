-- is_core/materials.lua

local S = minetest.get_translator("is_core")

-------------------------------------------------------------------------------
-- 1. DEFINE BASE MATERIALS
-------------------------------------------------------------------------------
is_core.base_materials = {
    {name = "stone",           desc = S("Stone"),               type = "stone", group = {cracky = 3, stone = 1}, texture = "default_stone.png"},
    {name = "limestone",       desc = S("Limestone"),           type = "stone", group = {cracky = 3, stone = 1}, texture = "is_core_limestone.png"},
    {name = "basalt",          desc = S("Basalt"),              type = "stone", group = {cracky = 2, stone = 1}, texture = "is_core_basalt.png"},
    {name = "granite",         desc = S("Granite"),             type = "stone", group = {cracky = 2, stone = 1}, texture = "is_core_granite.png"},
    {name = "peat",            desc = S("Peat"),                type = "dirt",  group = {crumbly = 3},             texture = "is_core_peat.png"},
    {name = "gravel_coarse",   desc = S("Coarse gravel"),       type = "dirt",  group = {crumbly = 2},             texture = "is_core_gravel_coarse.png"},
    {name = "gravel",          desc = S("Gravel"),              type = "dirt",  group = {crumbly = 2},             texture = "default_gravel.png"},
    {name = "sand",            desc = S("Sand"),                type = "dirt",  group = {crumbly = 3, sand = 1}, texture = "default_sand.png"},
    {name = "loamy_sand",      desc = S("Loamy sand mixture"),  type = "dirt",  group = {crumbly = 3},             texture = "is_core_loamy_sand.png"},
    {name = "silt",            desc = S("Silt"),                type = "dirt",  group = {crumbly = 3},             texture = "is_core_silt.png"},
    {name = "clay",            desc = S("Clay"),                type = "dirt",  group = {crumbly = 3},             texture = "default_clay.png"},
    {name = "loam_brown",      desc = S("Brown clay"),          type = "dirt",  group = {crumbly = 3},             texture = "is_core_loam.png^[multiply:#8b5a2b"},
    {name = "loam_yellow",     desc = S("Yellow clay"),         type = "dirt",  group = {crumbly = 3},             texture = "is_core_loam.png^[multiply:#cd9b1d"},
    {name = "loam_red",        desc = S("Red clay"),            type = "dirt",  group = {crumbly = 3},             texture = "is_core_loam.png^[multiply:#a0522d"},
    {name = "loam_grey",       desc = S("Grey clay"),           type = "dirt",  group = {crumbly = 3},             texture = "is_core_loam.png^[multiply:#708090"},
}

-------------------------------------------------------------------------------
-- 2. EXTENDED CLAY AND LOAM ADJUSTMENTS (ITEMS & BLOCKS)
-------------------------------------------------------------------------------
local clay_colors = {
    {name = "brown",  desc = S("Brown"),  color = "#8b5a2b"},
    {name = "yellow", desc = S("Yellow"), color = "#cd9b1d"},
    {name = "red",    desc = S("Red"),    color = "#a0522d"},
    {name = "grey",   desc = S("Grey"),   color = "#708090"},
}

for _, c in ipairs(clay_colors) do
    -- Raw clay (drop when mined)
    minetest.register_craftitem("is_core:clay_raw_" .. c.name, {
        description = c.desc .. " " .. S("Raw Clay"),
        inventory_image = "is_core_clay_raw.png^[multiply:" .. c.color,
    })

    -- Cleaned clay
    minetest.register_craftitem("is_core:clay_clean_" .. c.name, {
        description = c.desc .. " " .. S("Cleaned Clay"),
        inventory_image = "is_core_clay_clean.png^[multiply:" .. c.color,
    })

    -- Single brick (item)
    minetest.register_craftitem("is_core:brick_clean_" .. c.name, {
        description = c.desc .. " " .. S("Clay Brick"),
        inventory_image = "is_core_brick.png^[multiply:" .. c.color,
    })

    -- Brick block (node)
    minetest.register_node("is_core:brick_block_" .. c.name, {
        description = c.desc .. " " .. S("Brick Block"),
        tiles = {"is_core_brick_block.png^[multiply:" .. c.color},
        groups = {cracky = 3, stone = 1},
        sounds = default.node_sound_stone_defaults(),
    })
end

-- Raw peat piece (drop when mined & fuel)
minetest.register_craftitem("is_core:peat_piece", {
    description = S("Peat Piece"),
    inventory_image = "is_core_peat_lump.png",
})
