-- =======================================================================
-- ALLOY SMELTER (2 Items + Power -> Alloy)
-- =======================================================================

local S = minetest.get_translator("is_machines")

minetest.register_node("is_machines:alloy_smelter", {
    description = S("Alloy Smelter"),
    tiles = {"is_machines_alloy_top.png", "is_machines_machine_bottom.png", "is_machines_machine_side.png",
             "is_machines_machine_side.png", "is_machines_machine_side.png", "is_machines_alloy_front.png"},
    groups = {cracky=2, technic_machine=1, machine_item=1},
    is_energy_consumer = true, -- Required: so that push_energy_network can find it

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        meta:get_inventory():set_size("src", 2)
        meta:get_inventory():set_size("dst", 1)
        meta:set_int("energy", 0)
        meta:set_int("max_energy", 8000)
        meta:set_string("infotext", S("Alloy Smelter: Ready."))
    end,

    on_metadata_inventory_put = function(pos)
        minetest.get_node_timer(pos):start(1.0)
    end,
    on_timer = function(pos, elapsed)
        local inv = minetest.get_meta(pos):get_inventory()
        local s1 = inv:get_stack("src", 1):get_name()
        local s2 = inv:get_stack("src", 2):get_name()

        -- Example recipe: Copper + Tin = Bronze
        if (s1 == "is_core:ingot_copper" and s2 == "is_core:ingot_tin") or
           (s1 == "is_core:ingot_tin" and s2 == "is_core:ingot_copper") then
            -- Smelting process logic here, analogous to the electric furnace
        end
        return true
    end,
})
