-- ==========================================================================
-- Mod: is_mobile - Initialization
-- ==========================================================================

local S = minetest.get_translator("is_mobile")

is_mobile = {
    open_planes = {} -- Stores which player currently has which airplane GUI open
}

local modpath = minetest.get_modpath(minetest.get_current_modname())

-- Load airplane logic (entity)
dofile(modpath .. "/airplane_logic.lua")

-- Load recipes
dofile(modpath .. "/recipes.lua")

-- Spawn helper item (The item held in hand)
minetest.register_craftitem("is_mobile:airplane_item", {
    description = S("Airplane"),
    inventory_image = "is_mobile_airplane_item.png",
    wield_image = "is_mobile_airplane_item.png",
    stack_max = 1,

    on_place = function(itemstack, placer, pointed_thing)
        if pointed_thing.type ~= "node" then return itemstack end
        local pos = pointed_thing.above
        pos.y = pos.y + 0.5

        -- Spawn entity
        local ent = minetest.add_entity(pos, "is_mobile:airplane")
        if ent and not minetest.settings:get_bool("creative_mode") then
            itemstack:take_item()
        end
        return itemstack
    end,
})
