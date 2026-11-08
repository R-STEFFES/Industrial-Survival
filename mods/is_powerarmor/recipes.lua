-- =========================================================================
-- is_powerarmor/recipes.lua
-- Crafting.  Materials come from is_core (iron/titanium/aluminium) and
-- is_industry (chip); if the optional mod is missing a substitute is used.
-- =========================================================================

local CHIP = minetest.registered_items["is_industry:chip"] and "is_industry:chip"
    or "default:mese_crystal"

local IRON = minetest.registered_items["is_core:ingot_iron"] and "is_core:ingot_iron"
    or "default:steel_ingot"
local TITANIUM = minetest.registered_items["is_core:ingot_titanium"] and "is_core:ingot_titanium"
    or "default:steel_ingot"
local ALUMINIUM = minetest.registered_items["is_core:ingot_aluminum"] and "is_core:ingot_aluminum"
    or "default:tin_ingot"
local BATTERY = minetest.registered_items["is_machines:battery"] and "is_machines:battery"
    or "default:steelblock"

-------------------------------------------------------------------------------
-- SUIT PIECES
-------------------------------------------------------------------------------

minetest.register_craft({
    output = "is_powerarmor:helmet_titan",
    recipe = {
        { TITANIUM, TITANIUM, TITANIUM },
        { IRON,     CHIP,     IRON },
    },
})

minetest.register_craft({
    output = "is_powerarmor:chestplate_titan",
    recipe = {
        { TITANIUM, "",       TITANIUM },
        { TITANIUM, CHIP,     TITANIUM },
        { IRON,     IRON,     IRON },
    },
})

minetest.register_craft({
    output = "is_powerarmor:leggings_titan",
    recipe = {
        { TITANIUM, TITANIUM, TITANIUM },
        { IRON,     "",       IRON },
        { IRON,     "",       IRON },
    },
})

minetest.register_craft({
    output = "is_powerarmor:boots_titan",
    recipe = {
        { IRON, "", IRON },
        { IRON, "", IRON },
    },
})

-------------------------------------------------------------------------------
-- MODULES (shapeless)
-------------------------------------------------------------------------------

minetest.register_craft({
    type = "shapeless",
    output = "is_powerarmor:module_oxygen",
    recipe = { CHIP, "default:steel_ingot", "default:glass" },
})

minetest.register_craft({
    type = "shapeless",
    output = "is_powerarmor:module_light",
    recipe = { CHIP, "default:torch", "default:glass" },
})

minetest.register_craft({
    type = "shapeless",
    output = "is_powerarmor:module_protection",
    recipe = { CHIP, TITANIUM, "default:steel_ingot" },
})

minetest.register_craft({
    type = "shapeless",
    output = "is_powerarmor:module_speed",
    recipe = { CHIP, ALUMINIUM, "default:steel_ingot" },
})

-------------------------------------------------------------------------------
-- POWER DOCK
-------------------------------------------------------------------------------

minetest.register_craft({
    output = "is_powerarmor:power_dock",
    recipe = {
        { IRON,    CHIP,      IRON },
        { IRON,    BATTERY,   IRON },
        { IRON,    IRON,      IRON },
    },
})
