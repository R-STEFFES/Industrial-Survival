-- =========================================================================
-- is_space/station.lua
-- Placeholder orbital station.
--
-- ENGINE LIMIT: Luanti has exactly one world per save. A mod cannot create
-- additional planet worlds, so every destination has to arrive somewhere in
-- the current world. The station is therefore a floating platform at
-- y = 1500 that is only reachable by teleport. See README.md.
-- =========================================================================

local S = is_space.S
local B = is_space.STATION_POS
local storage = minetest.get_mod_storage()

is_space.station_building = false
is_space.station_waiting = {}

local function P(dx, dy, dz)
	return {x = B.x + dx, y = B.y + dy, z = B.z + dz}
end

function is_space.station_arrival()
	return P(0, 2, 2)
end

-- Load (and generate, if needed) every mapblock of the station area.
local function forceload_area(on)
	local minp = {x = B.x - 10, y = B.y - 2, z = B.z - 10}
	local maxp = {x = B.x + 10, y = B.y + 7, z = B.z + 10}
	for x = minp.x, maxp.x, 16 do
		for y = minp.y, maxp.y, 16 do
			for z = minp.z, maxp.z, 16 do
				local bp = {x = x, y = y, z = z}
				if on then
					minetest.forceload_block(bp, true)
				else
					minetest.forceload_free_block(bp, true)
				end
			end
		end
	end
end

local function build_station()
	local buckets = {}
	local function add(pos, name)
		buckets[name] = buckets[name] or {}
		table.insert(buckets[name], pos)
	end

	-- Main deck 17 x 17
	for dx = -8, 8 do
		for dz = -8, 8 do
			add(P(dx, 0, dz), "is_space:station_deck")
		end
	end

	-- Habitat: four corner pillars, a low parapet and a roof. The sides stay
	-- open above the parapet on purpose: a fully sealed habitat would become a
	-- real is_gas vacuum room, and is_gas kills everyone in hard vacuum after
	-- five seconds - even a suited player (its vacuum rule has no suit
	-- exemption). Vacuum is therefore simulated by is_space and gated on the
	-- space suit; the sealed chamber below demonstrates the real is_gas room.
	for _, sx in ipairs({-4, 4}) do
		for _, sz in ipairs({-4, 4}) do
			for dy = 1, 3 do
				add(P(sx, dy, sz), "is_space:station_hull")
			end
		end
	end

	for dx = -4, 4 do
		for dz = -4, 4 do
			add(P(dx, 4, dz), "is_space:station_hull")  -- roof
			if dx == -4 or dx == 4 or dz == -4 or dz == 4 then
				-- parapet, with a gap at the entrance (south, +z)
				if not (dz == 4 and dx >= -1 and dx <= 1) then
					add(P(dx, 1, dz), "is_space:station_hull")
				end
			end
		end
	end

	add(P(0, 1, 4), "is_space:airlock")
	add(P(-3, 1, -3), "is_space:control_console")
	add(P(0, 1, 0), "is_space:docking_ring")
	add(P(0, 3, 0), "is_space:station_lamp")
	add(P(3, 3, -3), "is_space:station_lamp")
	add(P(0, 5, 0), "is_space:beacon")

	-- Sealed 3 x 3 x 3 demonstration chamber (hull shell, one window, one
	-- interior air node). is_gas detects it as a room with 0 bar.
	for dx = 5, 7 do
		for dy = 1, 3 do
			for dz = -1, 1 do
				local name = "is_space:station_hull"
				if dx == 6 and dy == 2 and dz == 0 then
					name = "air"                      -- interior
				elseif dx == 5 and dy == 2 and dz == 0 then
					name = "is_space:station_window"  -- view port
				end
				add(P(dx, dy, dz), name)
			end
		end
	end

	forceload_area(true)

	if minetest.bulk_set_node then
		for name, positions in pairs(buckets) do
			minetest.bulk_set_node(positions, {name = name})
		end
	else
		for name, positions in pairs(buckets) do
			for _, p in ipairs(positions) do
				minetest.set_node(p, {name = name})
			end
		end
	end

	-- Let is_gas re-detect the new geometry and register the sealed chamber.
	local G = is_space.gas()
	if G and G.clear_cache then
		G.clear_cache()
		local key = G.get_room_at and G.get_room_at(P(6, 2, 0)) or nil
		storage:set_string("chamber_room", key or "")
		minetest.log("action", "[is_space] station built; sealed chamber room = "
			.. tostring(key))
	end

	storage:set_int("station_build_version", is_space.STATION_BUILD_VERSION)
	storage:set_string("station_pos", minetest.pos_to_string(B))
	minetest.log("action", "[is_space] placeholder station generated at "
		.. minetest.pos_to_string(B))
end

function is_space.ensure_station(on_done)
	if storage:get_int("station_build_version") >= is_space.STATION_BUILD_VERSION then
		if on_done then on_done() end
		return
	end

	if on_done then table.insert(is_space.station_waiting, on_done) end
	if is_space.station_building then return end
	is_space.station_building = true

	-- Mapblocks must exist before nodes can be written into them, so the
	-- area is emerged first and the build runs from the emerge callback.
	local minp = {x = B.x - 10, y = B.y - 2, z = B.z - 10}
	local maxp = {x = B.x + 10, y = B.y + 7, z = B.z + 10}
	forceload_area(true)

	local function finish()
		build_station()
		is_space.station_building = false
		local waiting = is_space.station_waiting
		is_space.station_waiting = {}
		for _, fn in ipairs(waiting) do
			fn()
		end
	end

	if minetest.emerge_area then
		minetest.emerge_area(minp, maxp, function(blockpos, action, calls_remaining)
			if calls_remaining == 0 then finish() end
		end)
	else
		finish()
	end
end

-- Teleport to the station ------------------------------------------------
function is_space.travel_to_station(player, dest_id)
	local name = player:get_player_name()
	local meta = player:get_meta()

	-- Remember where the player left so the return flight is exact.
	if meta:get_string("is_space:in_space") ~= "1" then
		meta:set_string("is_space:return_pos", minetest.pos_to_string(player:get_pos()))
	end
	meta:set_string("is_space:in_space", "1")
	meta:set_string("is_space:destination", dest_id or is_space.default_destination)

	-- Build the station if needed, then teleport in the emerge callback.
	is_space.ensure_station(function()
		if not minetest.get_player_by_name(name) then return end

		-- Docking ring / console show the destination of the last arrival.
		local destination = dest_id or is_space.default_destination
		local ring = minetest.get_meta(P(0, 1, 0))
		ring:set_string("destination", destination)
		ring:set_string("infotext", S("Docking ring - return ferry") .. "\n"
			.. S("Destination") .. ": " .. is_space.destination_name(destination))
		local console = minetest.get_meta(P(-3, 1, -3))
		console:set_string("destination", destination)

		local p = minetest.get_player_by_name(name)
		p:set_pos(is_space.station_arrival())
		is_space.set_space_physics(p, is_space.destination_gravity(dest_id))
		is_space.update_hud(p)

		minetest.chat_send_player(name, S("[is_space] Docking complete."))
		minetest.chat_send_player(name, S("[is_space] WARNING: vacuum. A full, fuelled space suit is required outside a pressurised room."))
		minetest.chat_send_player(name, S("[is_space] Use the docking ring or the flight console to return to Earth."))
	end)
end

-- Return flight -----------------------------------------------------------
function is_space.return_to_earth(player)
	local name = player:get_player_name()
	local meta = player:get_meta()
	local target = minetest.string_to_pos(meta:get_string("is_space:return_pos"))

	if not target then
		target = minetest.setting_get_pos("static_spawnpoint") or {x = 0, y = 20, z = 0}
		local ground = minetest.get_spawn_level and minetest.get_spawn_level(target.x, target.z)
		if ground then target.y = ground + 1 end
	end

	player:set_pos(target)
	is_space.restore_physics(player)
	is_space.remove_hud(player)
	meta:set_string("is_space:in_space", "")
	meta:set_string("is_space:destination", "")

	minetest.chat_send_player(name, S("[is_space] Return flight complete. Welcome back on Earth."))
	minetest.sound_play("default_chest_close", {to_player = name, gain = 0.4})
end
