-- is_mobs/items.lua
-- Drops, food and spawn eggs.  All textures are self-drawn (see tools/).

local S = minetest.get_translator("is_mobs")

---------------------------------------------------------------------------
-- Animal products
---------------------------------------------------------------------------

minetest.register_craftitem("is_mobs:meat_raw", {
	description = S("Raw Meat"),
	inventory_image = "is_mobs_meat_raw.png",
	on_use = minetest.item_eat(2),
	groups = {food_meat = 1, eatable = 2},
})

minetest.register_craftitem("is_mobs:meat_cooked", {
	description = S("Cooked Meat"),
	inventory_image = "is_mobs_meat_cooked.png",
	on_use = minetest.item_eat(6),
	groups = {food_meat = 1, eatable = 6},
})

minetest.register_craftitem("is_mobs:leather", {
	description = S("Leather"),
	inventory_image = "is_mobs_leather.png",
	groups = {leather = 1},
})

---------------------------------------------------------------------------
-- Fertilizer (fallback when is_plants is not installed)
---------------------------------------------------------------------------

-- Used only if is_plants is absent; otherwise the plant mod's own
-- "is_plants:bio_fertilizer" is dropped instead (see is_mobs.fertilizer_item).
minetest.register_craftitem("is_mobs:bio_fertilizer", {
	description = S("Bio Fertilizer"),
	inventory_image = "is_mobs_bio_fertilizer.png",
	groups = {fertilizer = 1},
})

---------------------------------------------------------------------------
-- Animal feed (makes hand-feeding easy without relying on other mods)
---------------------------------------------------------------------------

minetest.register_craftitem("is_mobs:animal_feed", {
	description = S("Animal Feed"),
	inventory_image = "is_mobs_animal_feed.png",
	groups = {is_mobs_feed = 1},
})

---------------------------------------------------------------------------
-- Spawn eggs (one per implemented species)
---------------------------------------------------------------------------

local function do_spawn(spec, pos, placer)
	local e = is_mobs.spawn(spec, pos, {
		age = is_mobs.days(spec.growth_days) * 2, -- spawn as an adult
		hunger = 10,
	})
	if e and placer then
		e.owner = placer:get_player_name()
	end
	return e
end

for _, name in ipairs(is_mobs.implemented) do
	local spec = is_mobs.species[name]

	minetest.register_craftitem("is_mobs:" .. name .. "_spawn_egg", {
		description = S("Spawn @1", spec.title),
		inventory_image = "is_mobs_" .. name .. "_egg.png",
		groups = {is_mobs_spawn_egg = 1},
		stack_max = 16,

		on_place = function(itemstack, placer, pointed_thing)
			if pointed_thing.type ~= "node"
				or not pointed_thing.above then
				return itemstack
			end
			local p = pointed_thing.above
			do_spawn(spec, {x = p.x, y = p.y + 0.5, z = p.z}, placer)
			if not minetest.is_creative_enabled(placer:get_player_name()) then
				itemstack:take_item()
			end
			return itemstack
		end,

		on_use = function(itemstack, user, pointed_thing)
			if not user or not user:is_player() then return itemstack end
			local p = user:get_pos()
			if not p then return itemstack end
			do_spawn(spec, {x = p.x, y = p.y + 1, z = p.z}, user)
			if not minetest.is_creative_enabled(user:get_player_name()) then
				itemstack:take_item()
			end
			return itemstack
		end,
	})
end
