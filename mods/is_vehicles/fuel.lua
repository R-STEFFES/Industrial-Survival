-- is_vehicles/fuel.lua
-- Fuel sort table (shared by the fuel motor cart and the diesel locomotive)
-- plus the fuel container items.

local S = is_vehicles.S

-- Table of fuel sorts. "drive" = seconds of engine time per unit, "speed" =
-- relative power (used as the cart's own speed cap on flat track).
is_vehicles.fuel_types = {
	{
		item = "default:coal_lump",
		label = S("Coal"),
		drive = 20,
		speed = 7,
	},
	{
		item = "is_core:peat_piece",
		label = S("Peat"),
		drive = 14,
		speed = 5,
	},
	{
		item = "is_vehicles:crude_oil_canister",
		label = S("Crude Oil"),
		drive = 80,
		speed = 6,
	},
	{
		item = "is_vehicles:diesel_canister",
		label = S("Diesel"),
		drive = 220,
		speed = 9,
	},
	{
		item = "is_vehicles:gasoline_canister",
		label = S("Gasoline"),
		drive = 280,
		speed = 11,
	},
}

-- Fast lookup by item name.
is_vehicles.fuel_by_item = {}
for _, f in ipairs(is_vehicles.fuel_types) do
	is_vehicles.fuel_by_item[f.item] = f
end

-------------------------------------------------------------------------------
-- Fuel container items
-------------------------------------------------------------------------------

minetest.register_craftitem("is_vehicles:crude_oil_canister", {
	description = S("Canister of crude oil"),
	inventory_image = "is_vehicles_crude_oil_canister.png",
})

minetest.register_craftitem("is_vehicles:diesel_canister", {
	description = S("Canister of diesel"),
	inventory_image = "is_vehicles_diesel_canister.png",
})

minetest.register_craftitem("is_vehicles:gasoline_canister", {
	description = S("Canister of gasoline"),
	inventory_image = "is_vehicles_gasoline_canister.png",
})

-- Portable tank: documented as coming from is_mytank later (TODO in README).
minetest.register_craftitem("is_vehicles:portable_tank", {
	description = S("Portable fuel tank") .. "\n" .. S("(holds diesel for the locomotive)"),
	inventory_image = "is_vehicles_portable_tank.png",
})

-- A simple empty canister is returned when a full one is emptied.
minetest.register_craftitem("is_vehicles:canister_empty", {
	description = S("Empty canister"),
	inventory_image = "is_vehicles_portable_tank.png^[colorize:#888888:180",
})
