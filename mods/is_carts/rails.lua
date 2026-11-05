local S = minetest.get_translator("is_carts")

carts:register_rail("is_carts:hyperspeed_rail", {
	description = S("Hyperspeed Rail (No Boost)"),
	tiles = {
		-- Replace these textures with your own PNGs in the /textures folder
		"is_carts_rail_hyper.png", "is_carts_rail_hyper_curved.png",
		"is_carts_rail_hyper_t.png", "is_carts_rail_hyper_crossing.png"
	},
	groups = carts:get_rail_groups(),
}, {
	acceleration = 0, -- 0 means: Absolutely no internal push/boost!
	speed_max = 25    -- The new speed limit on this rail (e.g., 25 m/s instead of 7 m/s)
})

-- Crafting recipe for your new rail (Example: Using gold)
minetest.register_craft({
	output = "is_carts:hyperspeed_rail 1",
	recipe = {
		{"default:steel_ingot", "default:wood", "default:steel_ingot"},
		{"default:steel_ingot", "default:wood", "default:steel_ingot"},
		{"default:steel_ingot", "default:wood", "default:steel_ingot"},
	}
})
