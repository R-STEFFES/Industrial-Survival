-- =======================================================================
-- is_industry - CRAFTING RECIPES
-- =======================================================================

-----------------------------------------------------------------------------
-- 1. INDIUM (placeholder element, see README / TODO)
-----------------------------------------------------------------------------
-- Indium is a by-product of zinc/tin/silver refining.
minetest.register_craft({
    type = "shapeless",
    output = "is_core:ingot_indium",
    recipe = { "is_core:ingot_zinc", "is_core:ingot_tin", "is_core:ingot_silver" },
})

minetest.register_craft({
    output = "is_core:nugget_indium 9",
    recipe = { { "is_core:ingot_indium" } },
})

minetest.register_craft({
    output = "is_core:ingot_indium",
    recipe = {
        { "is_core:nugget_indium", "is_core:nugget_indium", "is_core:nugget_indium" },
        { "is_core:nugget_indium", "is_core:nugget_indium", "is_core:nugget_indium" },
        { "is_core:nugget_indium", "is_core:nugget_indium", "is_core:nugget_indium" },
    },
})

minetest.register_craft({
    output = "is_core:lump_indium",
    recipe = {
        { "is_core:nugget_indium", "is_core:nugget_indium" },
        { "is_core:nugget_indium", "is_core:nugget_indium" },
    },
})

-- Smelting indium raw material back into a clean ingot
minetest.register_craft({ type = "cooking", recipe = "is_core:lump_indium",   output = "is_core:ingot_indium", cooktime = 6 })
minetest.register_craft({ type = "cooking", recipe = "is_core:powder_indium", output = "is_core:ingot_indium", cooktime = 4 })

-----------------------------------------------------------------------------
-- 2. HYDROGEN CELL (placeholder) - simple fallback, the electrolyzer is
--    the intended source.
-----------------------------------------------------------------------------
minetest.register_craft({
    type = "shapeless",
    output = "is_industry:hydrogen_cell",
    recipe = { "is_core:ingot_hydrogen", "is_core:ingot_iron" },
})

-----------------------------------------------------------------------------
-- 3. MACHINES
-----------------------------------------------------------------------------

-- High-Pressure Workbench
minetest.register_craft({
    output = "is_industry:hp_workbench",
    recipe = {
        { "is_core:ingot_iron",     "is_core:ingot_iron",       "is_core:ingot_iron" },
        { "is_core:ingot_titanium", "default:furnace",          "is_core:ingot_titanium" },
        { "is_core:ingot_iron",     "bucket:bucket_empty",      "is_core:ingot_iron" },
    },
})

-- Oil Refinery
minetest.register_craft({
    output = "is_industry:refinery",
    recipe = {
        { "is_core:ingot_copper",   "is_core:ingot_iron",  "is_core:ingot_copper" },
        { "is_core:ingot_iron",     "is_machines:fluid_filler", "is_core:ingot_iron" },
        { "is_core:ingot_titanium", "is_core:ingot_titanium", "is_core:ingot_titanium" },
    },
})

-- Electrolyzer (hydrogen source)
minetest.register_craft({
    output = "is_industry:electrolyzer",
    recipe = {
        { "is_core:ingot_iron",   "is_core:ingot_copper", "is_core:ingot_iron" },
        { "is_core:ingot_copper", "bucket:bucket_empty",  "is_core:ingot_copper" },
        { "is_core:ingot_iron",   "default:glass",        "is_core:ingot_iron" },
    },
})

-- Silicon Refiner
minetest.register_craft({
    output = "is_industry:si_refiner",
    recipe = {
        { "is_core:ingot_iron",   "default:glass",               "is_core:ingot_iron" },
        { "is_core:ingot_copper", "is_machines:electric_furnace", "is_core:ingot_copper" },
        { "is_core:ingot_iron",   "is_core:ingot_titanium",      "is_core:ingot_iron" },
    },
})

-- Wafer Saw
minetest.register_craft({
    output = "is_industry:wafer_saw",
    recipe = {
        { "is_core:ingot_iron",  "is_core:pick_tungsten",   "is_core:ingot_iron" },
        { "is_core:ingot_copper", "is_machines:pulverizer", "is_core:ingot_copper" },
        { "is_core:ingot_iron",  "is_core:ingot_gold",      "is_core:ingot_iron" },
    },
})

-- Doping Chamber
minetest.register_craft({
    output = "is_industry:doping_chamber",
    recipe = {
        { "is_core:ingot_gold",       "default:glass",         "is_core:ingot_gold" },
        { "is_core:powder_aluminum",  "is_core:block_copper",  "is_core:powder_phosphorus" },
        { "is_core:ingot_iron",       "is_core:ingot_titanium","is_core:ingot_iron" },
    },
})

-- Lithography Stepper (endgame)
minetest.register_craft({
    output = "is_industry:litho",
    recipe = {
        { "is_core:ingot_indium",   "is_core:block_gold",              "is_core:ingot_indium" },
        { "is_core:crystal_shard_cyan", "is_machines:electric_furnace",    "is_core:crystal_shard_cyan" },
        { "is_core:block_titanium",     "is_core:block_aluminum",          "is_core:block_titanium" },
    },
})

-----------------------------------------------------------------------------
-- 4. GROW LIGHTS (progressive tiers, chips required for the upper tiers)
-----------------------------------------------------------------------------

-- Tier 1 (early game)
minetest.register_craft({
    output = "is_industry:grow_light_1",
    recipe = {
        { "is_core:ingot_iron",   "default:glass",      "is_core:ingot_iron" },
        { "is_core:ingot_copper", "is_core:ingot_tin",  "is_core:ingot_copper" },
        { "is_core:ingot_iron",   "is_core:ingot_iron", "is_core:ingot_iron" },
    },
})

-- Tier 2 (upgrade of tier 1)
minetest.register_craft({
    output = "is_industry:grow_light_2",
    recipe = {
        { "is_core:ingot_silver", "is_industry:grow_light_1", "is_core:ingot_silver" },
        { "is_core:ingot_gold",   "is_core:block_copper",     "is_core:ingot_gold" },
        { "is_core:ingot_iron",   "is_core:ingot_iron",       "is_core:ingot_iron" },
    },
})

-- Tier 3 (silicon electronics)
minetest.register_craft({
    output = "is_industry:grow_light_3",
    recipe = {
        { "is_core:ingot_gold",   "is_industry:grow_light_2", "is_core:ingot_gold" },
        { "is_core:ingot_silver", "is_industry:silicon_bar",  "is_core:ingot_silver" },
        { "is_core:block_copper", "is_core:block_copper",     "is_core:block_copper" },
    },
})

-- Tier 4 (needs integrated circuits)
minetest.register_craft({
    output = "is_industry:grow_light_4",
    recipe = {
        { "is_industry:chip",     "is_industry:grow_light_3", "is_industry:chip" },
        { "is_core:ingot_gold",   "is_core:block_aluminum",   "is_core:ingot_gold" },
        { "is_core:block_titanium","is_core:block_copper",    "is_core:block_titanium" },
    },
})

-- Tier 5 (endgame: indium, chips and a cave crystal core)
minetest.register_craft({
    output = "is_industry:grow_light_5",
    recipe = {
        { "is_industry:chip",            "is_core:ingot_indium",  "is_industry:chip" },
        { "is_core:crystal_shard_white", "is_industry:grow_light_4",  "is_core:crystal_shard_white" },
        { "is_core:block_titanium",      "is_industry:chip",          "is_core:block_titanium" },
    },
})
