-- =========================================================================
-- is_gas/recipes.lua  --  crafting
-- =========================================================================

local S = minetest.get_translator("is_gas")

-- ---- building blocks ----------------------------------------------------
minetest.register_craft({
	output = "is_gas:spaceframe 4",
	recipe = {
		{"default:steel_ingot", "default:steel_ingot", "default:steel_ingot"},
		{"is_core:ingot_aluminum", "is_core:ingot_aluminum", "is_core:ingot_aluminum"},
		{"", "default:glass", ""},
	},
})

minetest.register_craft({
	output = "is_gas:spaceframe_window 2",
	recipe = {
		{"default:glass", "default:glass"},
		{"is_gas:spaceframe", ""},
	},
})

minetest.register_craft({
	output = "is_gas:airlock",
	recipe = {
		{"is_gas:spaceframe", "is_gas:spaceframe"},
		{"default:steel_ingot", "default:steel_ingot"},
		{"default:mese_crystal", ""},
	},
})

minetest.register_craft({
	output = "is_gas:pressure_reducer",
	recipe = {
		{"is_gas:spaceframe", "default:steel_ingot"},
		{"default:steel_ingot", "default:glass"},
	},
})

minetest.register_craft({
	output = "is_gas:inlet",
	recipe = {
		{"is_gas:spaceframe", "default:steel_ingot"},
		{"default:glass", ""},
	},
})

minetest.register_craft({
	output = "is_gas:outlet",
	recipe = {
		{"is_gas:spaceframe", "default:steel_ingot"},
		{"is_core:ingot_copper", ""},
	},
})

-- ---- machines -----------------------------------------------------------
minetest.register_craft({
	output = "is_gas:separator",
	recipe = {
		{"default:steel_ingot", "default:glass", "default:steel_ingot"},
		{"default:mese_crystal", "is_core:ingot_iron", "default:mese_crystal"},
		{"default:steel_ingot", "default:glass", "default:steel_ingot"},
	},
})

minetest.register_craft({
	output = "is_gas:gas_furnace",
	recipe = {
		{"default:steel_ingot", "is_gas:spaceframe"},
		{"default:furnace", "is_gas:spaceframe"},
	},
})

-- ---- equipment ----------------------------------------------------------
minetest.register_craft({
	output = "is_gas:pressure_regulator",
	recipe = {
		{"default:steel_ingot", "default:steel_ingot"},
		{"is_core:ingot_copper", "default:glass"},
	},
})

minetest.register_craft({
	output = "is_gas:spacesuit",
	recipe = {
		{"is_core:ingot_aluminum", "default:glass", "is_core:ingot_aluminum"},
		{"wool:white", "default:steel_ingot", "wool:white"},
	},
})

-- ---- module cards -------------------------------------------------------
minetest.register_craft({
	output = "is_gas:module_base 2",
	recipe = {
		{"default:steel_ingot"},
		{"default:glass"},
	},
})

-- One craftable module card per gas. Each needs a distinct ingredient so the
-- recipes do not collide.
local MODULE_INGREDIENT = {
	oxygen   = "is_core:ingot_oxygen",
	nitrogen = "is_core:ingot_sodium",
	co2      = "is_core:ingot_carbon",
	argon    = "is_core:ingot_barium",
	helium   = "is_core:ingot_calcium",
	neon     = "is_core:ingot_strontium",
	krypton  = "is_core:ingot_potassium",
	xenon    = "is_core:ingot_iodine",
	hydrogen = "is_core:ingot_hydrogen",
	methane  = "is_core:ingot_magnesium",
}

for gas, ingredient in pairs(MODULE_INGREDIENT) do
	if is_gas.gases[gas] then
		minetest.register_craft({
			output = "is_gas:module_" .. gas,
			recipe = {
				{"is_gas:module_base"},
				{ingredient},
			},
		})
	end
end
