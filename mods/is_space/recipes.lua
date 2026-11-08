-- =========================================================================
-- is_space/recipes.lua
-- All recipes are registered defensively: optional is_industry / is_core
-- items are only referenced when they actually exist.
-- =========================================================================

local function item(name)
	return minetest.registered_items[name] ~= nil
end

local STEEL = item("default:steel_ingot") and "default:steel_ingot" or "default:stone"
local TITAN = item("is_core:ingot_titanium") and "is_core:ingot_titanium" or STEEL
local TITAN_BLOCK = item("is_core:block_titanium") and "is_core:block_titanium" or TITAN
local CHIP = is_space.chip_item or "default:mese_crystal"
local GLASS = item("default:glass") and "default:glass" or STEEL

-- Launch pad ---------------------------------------------------------------
minetest.register_craft({
	output = "is_space:launch_pad",
	recipe = {
		{STEEL, STEEL, STEEL},
		{STEEL, TITAN_BLOCK, STEEL},
		{STEEL, STEEL, STEEL},
	},
})

-- Rocket -------------------------------------------------------------------
minetest.register_craft({
	output = "is_space:rocket",
	recipe = {
		{TITAN, TITAN, TITAN},
		{STEEL, CHIP, STEEL},
		{TITAN, STEEL, TITAN},
	},
})

-- Flight control console ---------------------------------------------------
minetest.register_craft({
	output = "is_space:control_console",
	recipe = {
		{STEEL, GLASS, STEEL},
		{STEEL, CHIP, STEEL},
		{STEEL, STEEL, STEEL},
	},
})

-- Docking ring -------------------------------------------------------------
minetest.register_craft({
	output = "is_space:docking_ring",
	recipe = {
		{STEEL, TITAN, STEEL},
		{TITAN, "", TITAN},
		{STEEL, TITAN, STEEL},
	},
})

-- Station structure --------------------------------------------------------
minetest.register_craft({
	output = "is_space:station_hull 2",
	recipe = {
		{STEEL, TITAN_BLOCK},
	},
})

minetest.register_craft({
	output = "is_space:station_deck 2",
	recipe = {
		{STEEL, STEEL},
		{STEEL, TITAN},
	},
})

minetest.register_craft({
	output = "is_space:station_window 2",
	recipe = {
		{"is_space:station_hull", GLASS},
	},
})

minetest.register_craft({
	output = "is_space:airlock",
	recipe = {
		{STEEL, GLASS, STEEL},
		{STEEL, "is_space:station_hull", STEEL},
		{STEEL, GLASS, STEEL},
	},
})

minetest.register_craft({
	output = "is_space:station_lamp 2",
	recipe = {
		{"is_space:station_hull", "default:mese_crystal"},
	},
})

minetest.register_craft({
	output = "is_space:beacon",
	recipe = {
		{GLASS, "default:mese_crystal", GLASS},
		{STEEL, "is_space:station_hull", STEEL},
		{STEEL, STEEL, STEEL},
	},
})

-- Rocket fuel --------------------------------------------------------------
-- Refinery products are accepted directly by the rocket, so this recipe is a
-- convenience (two canisters from one standard canister).
if item("is_industry:kerosene_canister") then
	minetest.register_craft({
		output = "is_space:fuel_canister 2",
		recipe = {
			{"is_industry:kerosene_canister", TITAN},
		},
	})
	minetest.register_craft({
		output = "is_space:fuel_canister 2",
		recipe = {
			{"is_industry:diesel_canister", TITAN},
		},
	})
else
	minetest.register_craft({
		output = "is_space:fuel_canister",
		recipe = {
			{"default:coal_lump", "default:coal_lump", "default:coal_lump"},
			{"default:coal_lump", TITAN, "default:coal_lump"},
			{"default:coal_lump", "default:coal_lump", "default:coal_lump"},
		},
	})
end
