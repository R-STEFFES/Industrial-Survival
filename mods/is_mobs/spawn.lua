-- is_mobs/spawn.lua
-- Natural spawning of wild animals on grass blocks (own ABM logic).

local function make_spawner(spec)
	local sp = spec.spawn
	if not sp then return end

	minetest.register_abm({
		label = "is_mobs: spawn " .. spec.name,
		nodenames = sp.nodes,
		neighbors = {"air"},
		interval = sp.interval or 60,
		chance = sp.chance or 8000,
		min_y = sp.min_y or -31000,
		max_y = sp.max_y or 31000,
		action = function(pos, node)
			-- only spawn where a player can see it happen
			local players = minetest.get_connected_players()
			if #players == 0 then return end

			local above = {x = pos.x, y = pos.y + 1, z = pos.z}
			if minetest.get_node(above).name ~= "air" then return end

			-- keep a safe distance from every player
			for _, pl in ipairs(players) do
				local pp = pl:get_pos()
				if pp and vector.distance(pp, above) < 12 then return end
			end

			is_mobs.spawn(spec, {x = above.x, y = above.y + 0.5, z = above.z}, {
				age = is_mobs.days(spec.growth_days) * 2, -- wild adults
			})
		end,
	})
end

for _, name in ipairs(is_mobs.implemented) do
	make_spawner(is_mobs.species[name])
end
