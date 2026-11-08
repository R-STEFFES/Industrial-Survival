-- is_vehicles/recipes.lua
-- All recipes use game-internal materials (is_core / default).

local function rec(output, recipe)
	minetest.register_craft({output = output, recipe = recipe})
end

-- Battery Wagon: an iron frame with a battery block in the middle.
rec("is_vehicles:battery_cart", {
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "is_core:ingot_copper", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
})

-- Electric Motor Cart: motor cart parts + copper windings + gold contacts.
rec("is_vehicles:electric_cart", {
	{"is_core:ingot_iron", "is_core:ingot_copper", "is_core:ingot_iron"},
	{"is_core:ingot_copper", "is_core:ingot_gold", "is_core:ingot_copper"},
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
})

-- Diesel Locomotive: heavy iron + a furnace as the engine.
rec("is_vehicles:diesel_loco", {
	{"is_core:ingot_iron", "", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "default:furnace", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
})

-- Multi-Fuel Motor Wagon.
rec("is_vehicles:fuel_cart", {
	{"is_core:ingot_iron", "", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "default:steel_ingot", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
})

-- Radio Wagon: iron frame + mese crystal as the receiver.
rec("is_vehicles:radio_cart", {
	{"is_core:ingot_iron", "default:mese_crystal", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
})

-- Fertilizer Wagon (tank module).
rec("is_vehicles:fertilizer_cart", {
	{"is_core:ingot_iron", "", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "bucket:bucket_empty", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
})

-- Refuel Station block.
rec("is_vehicles:refuel_station", {
	{"is_core:ingot_iron", "is_core:ingot_copper", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "bucket:bucket_empty", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
})

-- Tank Rail (18, like the other rails).
rec("is_vehicles:tank_rail 18", {
	{"default:steel_ingot", "group:wood", "default:steel_ingot"},
	{"default:steel_ingot", "bucket:bucket_empty", "default:steel_ingot"},
	{"default:steel_ingot", "group:wood", "default:steel_ingot"},
})

-- Tractor and Plane (placeholders).
rec("is_vehicles:tractor", {
	{"", "is_core:ingot_iron", ""},
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
	{"default:steel_ingot", "", "default:steel_ingot"},
})
rec("is_vehicles:plane", {
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
	{"default:steel_ingot", "", "default:steel_ingot"},
	{"", "is_core:ingot_iron", ""},
})

-- Fuel containers.
rec("is_vehicles:canister_empty", {
	{"default:steel_ingot", "", ""},
	{"", "default:steel_ingot", ""},
	{"", "", "default:steel_ingot"},
})

-- PLACEHOLDER recipes. In the final game crude oil comes from the is_industry
-- refinery and these will be produced there instead (see README).
rec("is_vehicles:crude_oil_canister", {
	{"is_vehicles:canister_empty", "", ""},
	{"", "default:coal_lump", ""},
	{"", "", ""},
})
rec("is_vehicles:diesel_canister", {
	{"is_vehicles:canister_empty", "", ""},
	{"", "is_core:powder_sulfur", ""},
	{"", "", ""},
})
rec("is_vehicles:gasoline_canister", {
	{"is_vehicles:canister_empty", "", ""},
	{"", "is_core:lump_sulfur", ""},
	{"", "", ""},
})
rec("is_vehicles:portable_tank", {
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "bucket:bucket_empty", "is_core:ingot_iron"},
	{"is_core:ingot_iron", "is_core:ingot_iron", "is_core:ingot_iron"},
})
