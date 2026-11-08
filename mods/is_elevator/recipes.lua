-- is_elevator/recipes.lua
-- Crafting recipes for the elevator system (is_core materials).

-- Transparent shaft wall (glass + steel frame)
minetest.register_craft({
    output = "is_elevator:shaft 4",
    recipe = {
        {"is_core:ingot_iron", "default:glass", "is_core:ingot_iron"},
        {"default:glass",      "default:glass", "default:glass"},
        {"is_core:ingot_iron", "default:glass", "is_core:ingot_iron"},
    }
})

-- Guide rack
minetest.register_craft({
    output = "is_elevator:rack 4",
    recipe = {
        {"is_core:ingot_iron", "", "is_core:ingot_iron"},
        {"is_core:ingot_iron", "", "is_core:ingot_iron"},
        {"is_core:ingot_iron", "is_core:ingot_copper", "is_core:ingot_iron"},
    }
})

-- Elevator motor (the energy grid port)
minetest.register_craft({
    output = "is_elevator:motor",
    recipe = {
        {"is_core:ingot_iron",   "is_core:ingot_copper", "is_core:ingot_iron"},
        {"is_core:ingot_gold",   "is_machines:battery",  "is_core:ingot_gold"},
        {"is_core:ingot_iron",   "is_core:ingot_copper", "is_core:ingot_iron"},
    }
})

-- Cabin
minetest.register_craft({
    output = "is_elevator:cabin",
    recipe = {
        {"is_core:ingot_iron", "is_core:ingot_iron",   "is_core:ingot_iron"},
        {"default:glass",      "is_core:ingot_iron",   "default:glass"},
        {"is_core:ingot_iron", "is_core:ingot_copper", "is_core:ingot_iron"},
    }
})

-- Call button (yields a pair)
minetest.register_craft({
    output = "is_elevator:button 2",
    recipe = {
        {"is_core:ingot_copper"},
        {"is_core:ingot_iron"},
        {"is_core:ingot_iron"},
    }
})
