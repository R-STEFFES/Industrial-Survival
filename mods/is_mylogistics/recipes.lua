-- mylogistics/recipes.lua
-- This file defines crafting recipes for My Logistics using is_core materials.

-------------------------------------------------------------------------------
-- 1. FLUIDUCTS (Fluid Pipes)
-------------------------------------------------------------------------------

-- Standard Fluiduct (Iron)
minetest.register_craft({
    output = "is_mylogistics:fluiduct 6",
    recipe = {
        {"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
        {"", "", ""},
        {"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
    }
})

-- Fluiduct with Glass (Iron + Glass)
minetest.register_craft({
    output = "is_mylogistics:fluiduct_glass 6",
    recipe = {
        {"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
        {"default:glass", "default:glass", "default:glass"},
        {"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
    }
})

-------------------------------------------------------------------------------
-- 2. ITEMDUCTS (Item Transport)
-------------------------------------------------------------------------------

-- Standard Itemduct (Tin - falls back to iron if unavailable)
minetest.register_craft({
    output = "is_mylogistics:itemduct 6",
    recipe = {
        {"is_core:ingot_tin", "is_core:ingot_tin", "is_core:ingot_tin"},
        {"", "", ""},
        {"is_core:ingot_tin", "is_core:ingot_tin", "is_core:ingot_tin"},
    }
})

-- Transparent Itemduct (Tin + Glass)
minetest.register_craft({
    output = "is_mylogistics:itemduct_transparent 6",
    recipe = {
        {"is_core:ingot_tin", "is_core:ingot_tin", "is_core:ingot_tin"},
        {"default:glass", "default:glass", "default:glass"},
        {"is_core:ingot_tin", "is_core:ingot_tin", "is_core:ingot_tin"},
    }
})

-------------------------------------------------------------------------------
-- 3. ENERGY CABLES
-------------------------------------------------------------------------------

-- Power Cable (Copper)
minetest.register_craft({
    output = "is_mylogistics:cable 6",
    recipe = {
        {"", "", ""},
        {"is_core:ingot_copper", "is_core:ingot_copper", "is_core:ingot_copper"},
        {"", "", ""},
    }
})

-------------------------------------------------------------------------------
-- 4. UPGRADES (Servos & Filters)
-------------------------------------------------------------------------------

-- Servo (Extraction) - Uses copper nuggets for mechanics
minetest.register_craft({
    output = "is_mylogistics:servo",
    recipe = {
        {"", "is_core:nugget_copper", ""},
        {"is_core:nugget_copper", "is_core:ingot_iron", "is_core:nugget_copper"},
        {"", "is_core:nugget_copper", ""},
    }
})

-- Filter - Uses gold nuggets for precision
minetest.register_craft({
    output = "is_mylogistics:filter",
    recipe = {
        {"", "is_core:nugget_gold", ""},
        {"is_core:nugget_gold", "is_core:ingot_iron", "is_core:nugget_gold"},
        {"", "is_core:nugget_gold", ""},
    }
})
