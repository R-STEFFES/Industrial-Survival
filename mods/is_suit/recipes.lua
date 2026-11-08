-- is_suit/recipes.lua
-- Crafting recipes. Every suit piece comes in all 16 is_core cave-crystal
-- colours, keyed off is_core:crystal_<colour> (the crystal node, which drops
-- is_core:crystal_shard_<colour> when mined).

local S = is_suit.S

for _, color in ipairs(is_suit.colors) do
    local c = "is_core:crystal_" .. color.name

    minetest.register_craft({
        output = "is_suit:helmet_" .. color.name,
        recipe = {{c, c, c}, {c, "", c}},
    })

    minetest.register_craft({
        output = "is_suit:chestplate_" .. color.name,
        recipe = {{c, "", c}, {c, c, c}, {c, c, c}},
    })

    minetest.register_craft({
        output = "is_suit:leggings_" .. color.name,
        recipe = {{c, c, c}, {c, "", c}, {c, "", c}},
    })

    minetest.register_craft({
        output = "is_suit:boots_" .. color.name,
        recipe = {{c, "", c}, {c, "", c}},
    })
end

-- Portable tank: glass body reinforced with aluminium.
minetest.register_craft({
    output = "is_suit:tank",
    recipe = {
        {"", "default:glass", ""},
        {"is_core:ingot_aluminum", "", "is_core:ingot_aluminum"},
        {"is_core:ingot_aluminum", "is_core:ingot_aluminum", "is_core:ingot_aluminum"},
    },
})

-- Filling station: iron frame, copper wiring, glass window.
minetest.register_craft({
    output = "is_suit:filling_station",
    recipe = {
        {"is_core:ingot_iron", "default:glass", "is_core:ingot_iron"},
        {"is_core:ingot_copper", "is_core:ingot_iron", "is_core:ingot_copper"},
        {"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
    },
})
