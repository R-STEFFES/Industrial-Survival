-- is_mobs/recipes.lua
-- Crafting and cooking recipes.

-- Cook raw meat into cooked meat (any furnace).
minetest.register_craft({
	type = "cooking",
	output = "is_mobs:meat_cooked",
	recipe = "is_mobs:meat_raw",
	cooktime = 8,
})

-- Animal feed: made from wheat seeds when farming is present, otherwise
-- from apples (both always available in the Industrial Survival game).
if minetest.registered_items["farming:seed_wheat"] then
	minetest.register_craft({
		output = "is_mobs:animal_feed 2",
		recipe = {
			{"farming:seed_wheat", "farming:seed_wheat"},
			{"farming:seed_wheat", "farming:seed_wheat"},
		},
	})
elseif minetest.registered_items["default:apple"] then
	minetest.register_craft({
		output = "is_mobs:animal_feed 2",
		recipe = {
			{"default:apple"},
			{"default:apple"},
		},
	})
end
