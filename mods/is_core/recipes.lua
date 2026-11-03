-- is_core/recipes.lua

for _, elem in ipairs(elements) do
    -- NEW: Craft 9 nuggets directly into an ingot
    minetest.register_craft({
        output = "is_core:ingot_" .. elem.name,
        recipe = {
            {"is_core:nugget_" .. elem.name, "is_core:nugget_" .. elem.name, "is_core:nugget_" .. elem.name},
            {"is_core:nugget_" .. elem.name, "is_core:nugget_" .. elem.name, "is_core:nugget_" .. elem.name},
            {"is_core:nugget_" .. elem.name, "is_core:nugget_" .. elem.name, "is_core:nugget_" .. elem.name}
        }
    })

    minetest.register_craft({
        output = "is_core:block_" .. elem.name,
        recipe = {
            {"is_core:ingot_" .. elem.name, "is_core:ingot_" .. elem.name, "is_core:ingot_" .. elem.name},
            {"is_core:ingot_" .. elem.name, "is_core:ingot_" .. elem.name, "is_core:ingot_" .. elem.name},
            {"is_core:ingot_" .. elem.name, "is_core:ingot_" .. elem.name, "is_core:ingot_" .. elem.name}
        }
    })

    -- Smelting: Lump -> Ingot (Kept as a fallback in case there is no pulverizer)
    minetest.register_craft({
        type = "cooking",
        output = "is_core:ingot_" .. elem.name,
        recipe = "is_core:lump_" .. elem.name,
        cooktime = 7 -- Slightly slower, since pulverizing should be more efficient
    })

    -- Smelting: Powder -> Ingot
    minetest.register_craft({
        type = "cooking",
        output = "is_core:ingot_" .. elem.name,
        recipe = "is_core:powder_" .. elem.name,
        cooktime = 4
    })
end
-------------------------------------------------------------------------------
-- CLAY AND BRICK RECIPES (NEW)
-------------------------------------------------------------------------------

local clay_colors = { "brown", "yellow", "red", "grey" }

for _, color in ipairs(clay_colors) do
    -- 1. Furnace: Any color Raw Clay -> Default Clay Brick (your fallback/standard)
    minetest.register_craft({
        type = "cooking",
        output = "default:clay_brick",
        recipe = "is_core:clay_raw_" .. color,
        cooktime = 3,
    })

    -- 2. Crafting: Clean raw clay (e.g., with a sieve or simply 1:1, used here as a 1:1 placeholder)
    -- Tip: If you build a pulverizer/sifter, you can move this there later.
    minetest.register_craft({
        output = "is_core:clay_clean_" .. color,
        recipe = {
            {"is_core:clay_raw_" .. color},
        }
    })

    -- 3. Furnace: Clean Clay -> Colored Clean Clay Bricks (Items)
    minetest.register_craft({
        type = "cooking",
        output = "is_core:brick_clean_" .. color,
        recipe = "is_core:clay_clean_" .. color,
        cooktime = 4,
    })

    -- 4. Crafting: 4x Colored Bricks (2x2) -> Colored Brick Block
    minetest.register_craft({
        output = "is_core:brick_block_" .. color,
        recipe = {
            {"is_core:brick_clean_" .. color, "is_core:brick_clean_" .. color},
            {"is_core:brick_clean_" .. color, "is_core:brick_clean_" .. color},
        }
    })
end
