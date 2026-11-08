-- is_plants/recipes.lua
-- Harvest items, food, the garden hoe and the mineral fertiliser recipe.

local S = minetest.get_translator("is_plants")

-------------------------------------------------------------------------------
-- Harvest items
-------------------------------------------------------------------------------

minetest.register_craftitem("is_plants:wheat", {
    description = S("Wheat"),
    inventory_image = "is_plants_wheat.png",
    groups = {food_grain = 1, flammable = 1},
})

minetest.register_craftitem("is_plants:corn", {
    description = S("Maize"),
    inventory_image = "is_plants_corn.png",
    on_use = minetest.item_eat(3),
    groups = {food = 1, food_corn = 1, flammable = 1},
})

minetest.register_craftitem("is_plants:onion", {
    description = S("Onion"),
    inventory_image = "is_plants_onion.png",
    on_use = minetest.item_eat(2),
    groups = {food = 1, food_onion = 1, flammable = 1},
})

minetest.register_craftitem("is_plants:carrot", {
    description = S("Carrot"),
    inventory_image = "is_plants_carrot.png",
    on_use = minetest.item_eat(3),
    groups = {food = 1, food_carrot = 1, flammable = 1},
})

minetest.register_craftitem("is_plants:potato", {
    description = S("Potato"),
    inventory_image = "is_plants_potato.png",
    on_use = minetest.item_eat(2),
    groups = {food = 1, food_potato = 1, flammable = 1},
})

minetest.register_craftitem("is_plants:apple", {
    description = S("Apple"),
    inventory_image = "is_plants_apple.png",
    on_use = minetest.item_eat(3),
    groups = {food = 1, food_apple = 1, flammable = 1},
})

minetest.register_craftitem("is_plants:berries", {
    description = S("Berries"),
    inventory_image = "is_plants_berries.png",
    on_use = minetest.item_eat(1),
    groups = {food = 1, food_berry = 1, flammable = 1},
})

-------------------------------------------------------------------------------
-- Garden hoe: right click on ground to create farmland
-------------------------------------------------------------------------------

minetest.register_tool("is_plants:hoe", {
    description = S("Garden Hoe (tills soil)"),
    inventory_image = "is_plants_hoe.png",
    groups = {tool = 1},
    sound = {breaks = "default_tool_breaks"},
    on_use = function(itemstack, user, pointed_thing)
        if not pointed_thing or pointed_thing.type ~= "node" then
            return itemstack
        end
        local pos = pointed_thing.under
        local pname = user and user:get_player_name() or ""
        if minetest.is_protected(pos, pname) then
            minetest.record_protection_violation(pos, pname)
            return itemstack
        end
        if is_plants.till(pos) then
            minetest.sound_play("default_dig_crumbly", {pos = pos, gain = 0.4}, true)
            if not minetest.is_creative_enabled(pname) then
                itemstack:add_wear_by_uses(40)
            end
        end
        return itemstack
    end,
})

minetest.register_craft({
    output = "is_plants:hoe",
    recipe = {
        {"is_core:ingot_iron", "is_core:ingot_iron"},
        {"", "group:stick"},
        {"", "group:stick"},
    },
})

-------------------------------------------------------------------------------
-- Mineral fertiliser: crafted from a cave crystal and sand
-------------------------------------------------------------------------------

minetest.register_craft({
    type = "shapeless",
    output = "is_plants:mineral_fertilizer 2",
    recipe = {"group:crystal", "default:sand", "default:sand", "default:sand"},
})

-- The bio fertiliser (is_plants:bio_fertilizer) is made by the is_deco mod
-- (from the toilet visit). It has no recipe here on purpose; is_deco uses it
-- optionally. See README.md.

-------------------------------------------------------------------------------
-- Simple uses for the produce
-------------------------------------------------------------------------------

-- Wheat can be turned into seeds to start a new field (1 wheat -> 1 seed).
minetest.register_craft({
    type = "shapeless",
    output = "is_plants:wheat_seed",
    recipe = {"is_plants:wheat"},
})
