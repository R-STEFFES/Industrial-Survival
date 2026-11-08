-- =========================================================================
-- is_gas/atmosphere.lua  --  closed-room detection, room state, venting
-- =========================================================================
-- A "room" is a maximal set of connected gas-permeable nodes (air, our
-- permeable nodes and plants). If that flood-fill is bounded by non-permeable
-- walls before reaching MAX_ROOM_SIZE cells, the region is a sealed room and
-- is registered in is_gas.rooms under the key "x,y,z" of its lowest corner.
-- If the flood-fill leaks (more than MAX_ROOM_SIZE cells) it is open sky and
-- not a room.
-- =========================================================================

local S = minetest.get_translator("is_gas")

-- Non-permeable = a wall. Everything that is not air / permeable seals a room,
-- so ordinary stone/dirt walls count as walls too.
function is_gas.is_permeable_name(name)
	if name == "air" or name == "ignore" then return name == "air" end
	local def = minetest.registered_nodes[name]
	if not def then return false end
	if minetest.get_item_group(name, "is_gas_permeable") > 0 then return true end
	if minetest.get_item_group(name, "is_plants_crop") > 0 then return true end
	return false
end

function is_gas.key_of(p)
	return p.x .. "," .. p.y .. "," .. p.z
end

local DIRS = {
	{x=1,y=0,z=0}, {x=-1,y=0,z=0},
	{x=0,y=1,z=0}, {x=0,y=-1,z=0},
	{x=0,y=0,z=1}, {x=0,y=0,z=-1},
}
is_gas.DIRS = DIRS

local function copy_pos(p)
	return {x = p.x, y = p.y, z = p.z}
end

-- Detect the room containing `start` (must be a permeable node).
-- use_cache=true returns a cached result when available.
-- Returns the room key, or nil if the region is open / too large.
function is_gas.detect_room(start, use_cache)
	use_cache = use_cache ~= false
	local start_node = minetest.get_node(start)
	if not is_gas.is_permeable_name(start_node.name) then return nil end

	local h = minetest.hash_node_position(start)
	if use_cache and is_gas.cache[h] ~= nil then
		local c = is_gas.cache[h]
		if c == false then return nil end
		return c
	end

	local visited = {[h] = true}
	local queue = {copy_pos(start)}
	local head = 1
	local count = 0
	local volume = 0
	local plants = 0
	local minp = copy_pos(start)
	local maxp = copy_pos(start)

	while head <= #queue do
		local p = queue[head]; head = head + 1
		count = count + 1
		if count > is_gas.MAX_ROOM_SIZE then
			if use_cache then is_gas.cache[h] = false end
			return nil
		end

		local nm = minetest.get_node(p).name
		if nm == "air" then volume = volume + 1 end
		if minetest.get_item_group(nm, "is_plants_crop") > 0 then plants = plants + 1 end

		if p.x < minp.x then minp.x = p.x end
		if p.y < minp.y then minp.y = p.y end
		if p.z < minp.z then minp.z = p.z end
		if p.x > maxp.x then maxp.x = p.x end
		if p.y > maxp.y then maxp.y = p.y end
		if p.z > maxp.z then maxp.z = p.z end

		for _, d in ipairs(DIRS) do
			local np = {x = p.x + d.x, y = p.y + d.y, z = p.z + d.z}
			local nh = minetest.hash_node_position(np)
			if not visited[nh] then
				visited[nh] = true
				if is_gas.is_permeable_name(minetest.get_node(np).name) then
					queue[#queue + 1] = np
				end
			end
		end
	end

	local key = is_gas.key_of(minp)
	local r = is_gas.rooms[key]
	if not r then
		is_gas.rooms[key] = {
			volume = volume,
			gases = {},
			plants = plants,
			min = minp,
			max = maxp,
			sample = copy_pos(start),
		}
		is_gas.dirty = true
	else
		r.volume = volume
		r.plants = plants
		r.min = minp
		r.max = maxp
		if not r.sample or not is_gas.is_permeable_name(minetest.get_node(r.sample).name) then
			r.sample = copy_pos(start)
		end
	end

	if use_cache then is_gas.cache[h] = key end
	return key
end

function is_gas.get_room_at(pos)
	local p = {x = math.floor(pos.x), y = math.floor(pos.y), z = math.floor(pos.z)}
	if not is_gas.is_permeable_name(minetest.get_node(p).name) then return nil end
	return is_gas.detect_room(p, true)
end

function is_gas.get_room(key)
	return is_gas.rooms[key]
end

-- =========================================================================
-- Venting: a breached room loses all pressure immediately.
-- =========================================================================
local function inside_bounds(r, pos, pad)
	pad = pad or 0
	return pos.x >= r.min.x - pad and pos.x <= r.max.x + pad
		and pos.y >= r.min.y - pad and pos.y <= r.max.y + pad
		and pos.z >= r.min.z - pad and pos.z <= r.max.z + pad
end
is_gas.inside_bounds = inside_bounds

-- Kill plants, mobs/NPCs and unprotected players inside a room region.
function is_gas.kill_contents(r)
	if not r or not r.min or not r.max then return end
	local minp, maxp = r.min, r.max

	-- Plants (is_plants crop nodes) die.
	if minetest.get_modpath("is_plants") then
		local death = "air"
		if minetest.registered_nodes["is_plants:death_bush"] then death = "is_plants:death_bush" end
		for x = minp.x, maxp.x do
			for y = minp.y, maxp.y do
				for z = minp.z, maxp.z do
					local p = {x = x, y = y, z = z}
					if minetest.get_item_group(minetest.get_node(p).name, "is_plants_crop") > 0 then
						minetest.set_node(p, {name = death})
					end
				end
			end
		end
	end

	-- Mobs / NPCs (is_mobs entities) die.
	local cx = (minp.x + maxp.x) / 2
	local cy = (minp.y + maxp.y) / 2
	local cz = (minp.z + maxp.z) / 2
	local rad = math.max(maxp.x - minp.x, maxp.y - minp.y, maxp.z - minp.z) / 2 + 2
	for _, obj in ipairs(minetest.get_objects_inside_radius({x = cx, y = cy, z = cz}, rad)) do
		local lua = obj:get_luaentity()
		if lua and lua.name and lua.name:sub(1, 7) == "is_mobs" then
			local op = obj:get_pos()
			if op and inside_bounds(r, {x = math.floor(op.x), y = math.floor(op.y), z = math.floor(op.z)}, 0) then
				obj:remove()
			end
		end
	end

	-- Players without a full suit die.
	for _, player in ipairs(minetest.get_connected_players()) do
		local pp = player:get_pos()
		local p = {x = math.floor(pp.x), y = math.floor(pp.y), z = math.floor(pp.z)}
		if inside_bounds(r, p, 0) and not is_gas.has_suit(player) then
			player:set_hp(0)
			minetest.chat_send_player(player:get_player_name(),
				S("[is_gas] Hull breach! You were not wearing a full suit."))
		end
	end
end

function is_gas.vent_room(key)
	local r = is_gas.rooms[key]
	if not r then return end
	r.gases = {}
	is_gas.dirty = true
	is_gas.kill_contents(r)
end

-- =========================================================================
-- Boundary change hook: called when a sealing block is removed or an airlock
-- is opened. Any previously-sealed room whose sample cell no longer resolves
-- to the same key has been breached (or merged) and loses its pressure.
-- =========================================================================
function is_gas.notify_boundary_change(pos)
	local candidates = {}
	for key, r in pairs(is_gas.rooms) do
		if r.min and r.max and inside_bounds(r, pos, 1) then
			candidates[#candidates + 1] = key
		end
	end
	if #candidates == 0 then return end

	is_gas.clear_cache()
	for _, key in ipairs(candidates) do
		local r = is_gas.rooms[key]
		if r and r.sample and is_gas.is_permeable_name(minetest.get_node(r.sample).name) then
			local nk = is_gas.detect_room(r.sample, false)
			if nk ~= key then
				is_gas.vent_room(key)
			end
		elseif r then
			-- sample cell is gone -> treat as breached
			is_gas.vent_room(key)
		end
	end
end

-- A removed node can breach a room. Hooked for every dig of a non-permeable
-- node (walls, frames, windows, closed airlocks, ordinary stone, ...).
minetest.register_on_dignode(function(pos, oldnode)
	if not oldnode or not oldnode.name then return end
	if is_gas.is_permeable_name(oldnode.name) then return end
	is_gas.notify_boundary_change(pos)
end)
