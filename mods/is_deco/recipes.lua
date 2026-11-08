-- =========================================================================
-- is_deco/recipes.lua
-- =========================================================================

-------------------------------------------------------------------------------
-- LAMPS
-------------------------------------------------------------------------------
minetest.register_craft({
    output = "is_deco:crystal_lamp",
    recipe = {
        {"",                "group:crystal",   ""},
        {"group:crystal",   "default:glass",   "group:crystal"},
        {"",                "group:crystal",   ""},
    },
})

minetest.register_craft({
    output = "is_deco:torch_lamp",
    recipe = {
        {"default:torch", "default:torch",       "default:torch"},
        {"default:torch", "is_core:ingot_iron",  "default:torch"},
        {"default:torch", "default:torch",       "default:torch"},
    },
})

minetest.register_craft({
    output = "is_deco:glowstone_lamp",
    recipe = {
        {"",                   "is_core:ingot_gold", ""},
        {"is_core:ingot_gold", "default:glass",      "is_core:ingot_gold"},
        {"",                   "is_core:ingot_gold", ""},
    },
})

minetest.register_craft({
    output = "is_deco:mese_lamp_off",
    recipe = {
        {"group:crystal",       "is_core:ingot_iron", "group:crystal"},
        {"is_core:ingot_iron",  "mesecons:mesecon",   "is_core:ingot_iron"},
        {"group:crystal",       "is_core:ingot_iron", "group:crystal"},
    },
})

-------------------------------------------------------------------------------
-- POSTERS
-------------------------------------------------------------------------------
minetest.register_craft({
    output = "is_deco:poster_nacht",
    recipe = {
        {"default:paper", "default:paper"},
        {"dye:black",     "group:wood"},
    },
})

minetest.register_craft({
    output = "is_deco:poster_sonnenaufgang",
    recipe = {
        {"default:paper", "default:paper"},
        {"dye:orange",    "group:wood"},
    },
})

minetest.register_craft({
    output = "is_deco:poster_sti",
    recipe = {
        {"default:paper", "default:paper"},
        {"dye:cyan",      "group:wood"},
    },
})

-------------------------------------------------------------------------------
-- FURNITURE
-------------------------------------------------------------------------------
minetest.register_craft({
    output = "is_deco:chair",
    recipe = {
        {"group:wood", ""},
        {"group:wood", "group:wood"},
    },
})

minetest.register_craft({
    output = "is_deco:table",
    recipe = {
        {"group:wood", "group:wood", "group:wood"},
        {"",           "group:wood", ""},
    },
})

minetest.register_craft({
    output = "is_deco:toilet",
    recipe = {
        {"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
        {"is_core:ingot_iron", "default:glass",      "is_core:ingot_iron"},
        {"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
    },
})

-------------------------------------------------------------------------------
-- FERTILIZER (only when is_plants is not providing one)
-------------------------------------------------------------------------------
if is_deco.bio_fertilizer == "is_deco:bio_fertilizer" then
    minetest.register_craft({
        output = "is_deco:bio_fertilizer",
        recipe = {
            {"is_core:peat_piece", "default:dirt",       "is_core:peat_piece"},
            {"default:dirt",       "is_core:peat_piece", "default:dirt"},
            {"is_core:peat_piece", "default:dirt",       "is_core:peat_piece"},
        },
    })
end
