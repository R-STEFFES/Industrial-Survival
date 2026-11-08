-- is_core/init.lua
is_core = {}

local S = minetest.get_translator("is_core")

-------------------------------------------------------------------------------
-- 1. LOAD EXTERNAL DATA AND MATERIALS (Must be at the very top!)
-------------------------------------------------------------------------------
local modpath = minetest.get_modpath("is_core")

dofile(modpath .. "/materials.lua")
dofile(modpath .. "/elements.lua") -- Loads the global "elements" table

local densities = {
    [1] = {suffix = "sparse", desc = S("Low density"),    yield = 1, texture = "is_core_ore_sparse.png"},
    [2] = {suffix = "medium", desc = S("Medium density"), yield = 3, texture = "is_core_ore_medium.png"},
    [3] = {suffix = "dense",  desc = S("High density"),   yield = 5, texture = "is_core_ore_dense.png"},
}

-------------------------------------------------------------------------------
-- 2. PROCESSING ITEMS (ORES)
-------------------------------------------------------------------------------
-- Display name of every processing item type
local item_descs = {
    nugget = S("Nugget"),
    powder = S("Powder"),
    lump   = S("Lump"),
    ingot  = S("Ingot"),
}

for _, elem in ipairs(elements) do
    local items = {"nugget", "powder", "lump", "ingot"}
    for _, item in ipairs(items) do
        minetest.register_craftitem("is_core:" .. item .. "_" .. elem.name, {
            description = elem.desc .. " " .. item_descs[item],
            inventory_image = "is_core_" .. item .. ".png^[multiply:" .. elem.color,
        })
    end

    minetest.register_node("is_core:block_" .. elem.name, {
        description = elem.desc .. " " .. S("Block"),
        tiles = {"is_core_block.png^[multiply:" .. elem.color},
        groups = {cracky = 2, stone = 1},
        sounds = default.node_sound_stone_defaults(),
    })
end

-- Load recipes (ores, metals, and the new clay recipes)
dofile(modpath .. "/recipes.lua")

-- Plates and gears for every metal (own file, registers its own recipes)
dofile(modpath .. "/parts.lua")

-------------------------------------------------------------------------------
-- 3. GENERATE BASE BLOCKS & ORE MATRIX
-------------------------------------------------------------------------------
for _, mat in ipairs(is_core.base_materials) do
    local mat_sounds = (mat.type == "dirt") and default.node_sound_dirt_defaults() or default.node_sound_stone_defaults()

    -- Register base node
    minetest.register_node("is_core:" .. mat.name, {
        description = mat.desc,
        tiles = {mat.texture},
        groups = mat.group,
        sounds = mat_sounds,
    })

    -- Ore variants (overlay technique)
    for _, elem in ipairs(elements) do
        for _, d_data in ipairs(densities) do

            minetest.register_node("is_core:" .. mat.name .. "_with_" .. elem.name .. "_" .. d_data.suffix, {
                description = mat.desc .. " " .. S("with") .. " " .. elem.desc .. " (" .. d_data.desc .. ")",
                tiles = {mat.texture},
                overlay_tiles = {d_data.texture .. "^[multiply:" .. elem.color},
                groups = mat.group,
                sounds = mat_sounds,
                drop = {
                    max_items = d_data.yield,
                    items = {{items = {"is_core:lump_" .. elem.name .. " " .. d_data.yield}}}
                }
            })
        end
    end
end

-- NEW: Load external crystal registration
dofile(modpath .. "/crystals.lua")

-------------------------------------------------------------------------------
-- 4. DROP OVERRIDES & FUELS (CLAY & PEAT)
-------------------------------------------------------------------------------
minetest.override_item("is_core:loam_brown",  { drop = "is_core:clay_raw_brown 4" })
minetest.override_item("is_core:loam_yellow", { drop = "is_core:clay_raw_yellow 4" })
minetest.override_item("is_core:loam_red",    { drop = "is_core:clay_raw_red 4" })
minetest.override_item("is_core:loam_grey",   { drop = "is_core:clay_raw_grey 4" })

-- Peat blocks its own drop and yields 4 peat pieces instead
minetest.override_item("is_core:peat",        { drop = "is_core:peat_piece 4" })

-- Define peat piece as fuel
minetest.register_craft({
    type = "fuel",
    recipe = "is_core:peat_piece",
    burntime = 15,
})

-------------------------------------------------------------------------------
-- 5. TOOLS & ARMOR
-------------------------------------------------------------------------------
dofile(modpath .. "/tools_armor.lua")

print("[is_core] Ore matrix, material system, and crystal system successfully loaded!")
