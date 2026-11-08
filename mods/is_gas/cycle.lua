-- =========================================================================
-- is_gas/cycle.lua  --  task 4: gas cycle + own gas furnace
-- =========================================================================
-- Players and mobs breathe: they consume oxygen and produce carbon dioxide.
-- Plants (is_plants crop nodes) do the reverse. A coal-fired furnace consumes
-- a lot of oxygen and produces even more CO2.
--
-- Numbers (per second, in partial-pressure*volume units) are chosen so that
-- the brief's example holds: a 3x3x3 (27 block) room with one furnace, filled
-- with 0.5 bar of pure oxygen, ends up with the oxygen gone and 0.75 bar of
-- CO2 (1 O2 -> 1.5 CO2).
-- =========================================================================

local S = minetest.get_translator("is_gas")

local RATE_PLAYER   = 0.5     -- O2 in, CO2 out
local RATE_MOB      = 0.25
local RATE_PLANT    = 0.25    -- CO2 in, O2 out
local RATE_FURNACE  = 2.0     -- O2 in
local FURNACE_CO2   = 1.5     -- CO2 out per O2 in

local CYCLE_INTERVAL = 2.0
local acc = 0

-- Return the room key adjacent to a solid node (used by machines that sit
-- inside a room's wall/floor). Returns nil if there is no neighbouring air.
function is_gas.room_adjacent_to(pos)
	for _, d in ipairs(is_gas.DIRS) do
		local np = {x = pos.x + d.x, y = pos.y + d.y, z = pos.z + d.z}
		local nd = minetest.registered_nodes[minetest.get_node(np).name]
		if nd and is_gas.is_permeable_name(nd.name) then
			local key = is_gas.get_room_at(np)
			if key then return key end
		end
	end
	return nil
end

-- ---- the breathing cycle ------------------------------------------------
minetest.register_globalstep(function(dtime)
	acc = acc + dtime
	if acc < CYCLE_INTERVAL then return end
	local dt = acc
	acc = 0

	-- count players per room
	local counts = {}
	for _, player in ipairs(minetest.get_connected_players()) do
		local p = player:get_pos()
		if p then
			local key = is_gas.get_room_at(p)
			if key then
				counts[key] = counts[key] or {players = 0, mobs = 0}
				counts[key].players = counts[key].players + 1
			end
		end
	end

	-- count mobs / NPCs per room
	for _, ent in pairs(minetest.luaentities) do
		local nm = ent.name or ""
		if nm:sub(1, 8) == "is_mobs:" and ent.object then
			local p = ent.object:get_pos()
			if p then
				local key = is_gas.get_room_at(p)
				if key then
					counts[key] = counts[key] or {players = 0, mobs = 0}
					counts[key].mobs = counts[key].mobs + 1
				end
			end
		end
	end

	-- apply the cycle for every room that has breathing life
	for key, c in pairs(counts) do
		local r = is_gas.rooms[key]
		if r then
			-- players + mobs: O2 -> CO2 (1:1)
			local demand = (RATE_PLAYER * c.players + RATE_MOB * c.mobs) * dt
			local taken = is_gas.remove_gas(key, "oxygen", demand)
			if taken > 0 then is_gas.add_gas(key, "co2", taken) end

			-- plants: CO2 -> O2 (1:1)
			if r.plants and r.plants > 0 then
				local pdemand = RATE_PLANT * r.plants * dt
				local ptaken = is_gas.remove_gas(key, "co2", pdemand)
				if ptaken > 0 then is_gas.add_gas(key, "oxygen", ptaken) end
			end
		end
	end
end)

-- ---- coal-fired default furnace (ABM, no other mod is modified) ---------
-- NOTE / placeholder: with default:furnace we can only consume atmosphere; the
-- vanilla furnace keeps burning even when the room runs out of oxygen. The
-- dedicated is_gas:gas_furnace below stops without oxygen.
minetest.register_abm({
	label = "is_gas furnace breathes",
	nodenames = {"default:furnace_active"},
	interval = 1.0,
	chance = 1,
	action = function(pos)
		local key = is_gas.room_adjacent_to(pos)
		if not key then return end          -- outdoors: ambient air, ignore
		local taken = is_gas.remove_gas(key, "oxygen", RATE_FURNACE)
		if taken > 0 then
			is_gas.add_gas(key, "co2", taken * FURNACE_CO2)
		end
	end,
})

-- =========================================================================
-- Own gas furnace: burns fuel and smelts, but only while oxygen is present.
-- =========================================================================
local GASFURNACE_O2_PER_TICK = 2.0
local GASFURNACE_COOK_TIME   = 1.0

local function gasfurnace_formspec(pos)
	local meta = minetest.get_meta(pos)
	local fuel = meta:get_int("fuel_time")
	local infotext = meta:get_string("infotext")
	return "size[8,6]" ..
		"label[0.5,0.3;" .. S("Gas Furnace") .. "]" ..
		default.gui_bg .. default.gui_bg_img .. default.gui_slots ..
		"list[current_name;fuel;2,1;1,1;]" ..
		"list[current_name;src;0,2;1,1;]" ..
		"list[current_name;dst;4,2;1,1;]" ..
		"list[current_player;main;0,3;8,4;]" ..
		"label[3,1;" .. S("Fuel: ") .. fuel .. "]" ..
		"label[0.5,5.5;" .. infotext .. "]"
end

local function gasfurnace_update(pos, node)
	local meta = minetest.get_meta(pos)
	local burning = meta:get_int("fuel_time") > 0
	local want = burning and "is_gas:gas_furnace_active" or "is_gas:gas_furnace"
	if node.name ~= want then
		minetest.set_node(pos, {name = want})
	end
	meta:set_string("formspec", gasfurnace_formspec(pos))
end

local function gasfurnace_allow_metadata_inventory_put(pos, listname, index, stack, player)
	if listname == "fuel" then
		local fuel = minetest.get_craft_result({method = "fuel", width = 1, items = {stack}})
		if fuel and fuel.time and fuel.time > 0 then return stack:get_count() end
		return 0
	end
	if listname == "src" then return stack:get_count() end
	return 0
end

local function gasfurnace_allow_metadata_inventory_move(pos, from_list, from_index, to_list, to_index, count, player)
	if to_list == "fuel" then
		local meta = minetest.get_meta(pos)
		local stack = meta:get_inventory():get_stack(from_list, from_index)
		local fuel = minetest.get_craft_result({method = "fuel", width = 1, items = {stack}})
		if fuel and fuel.time and fuel.time > 0 then return count end
		return 0
	end
	return count
end

local function gasfurnace_allow_take(pos, listname, index, stack, player)
	return stack:get_count()
end

local function gasfurnace_on_timer(pos, elapsed)
	local meta = minetest.get_meta(pos)
	local inv = meta:get_inventory()
	local node = minetest.get_node(pos)

	local fuel_time = meta:get_int("fuel_time")
	local src = inv:get_stack("src", 1)
	local cooked = minetest.get_craft_result({method = "cooking", width = 1, items = {src}})

	-- refuel when needed
	if fuel_time <= 0 then
		local fuelstack = inv:get_stack("fuel", 1)
		if not fuelstack:is_empty() then
			local fuel = minetest.get_craft_result({method = "fuel", width = 1, items = {fuelstack}})
			if fuel and fuel.time and fuel.time > 0 then
				fuel_time = fuel.time
				inv:remove_item("fuel", ItemStack(fuelstack:get_name() .. " 1"))
			end
		end
	end

	local can_cook = (not cooked.item:is_empty()) and
		(inv:get_stack("dst", 1):is_empty() or
		 (inv:get_stack("dst", 1):get_name() == cooked.item:get_name() and
		  inv:get_stack("dst", 1):get_count() + cooked.item:get_count() <= inv:get_stack("dst", 1):get_stack_max()))

	if fuel_time > 0 and can_cook then
		-- oxygen requirement
		local key = is_gas.room_adjacent_to(pos)
		local ok_oxygen = true
		if key then
			local taken = is_gas.remove_gas(key, "oxygen", GASFURNACE_O2_PER_TICK * elapsed)
			ok_oxygen = taken > 0
			if taken > 0 then is_gas.add_gas(key, "co2", taken * FURNACE_CO2) end
		end

		if ok_oxygen then
			inv:remove_item("src", src)
			local dst = inv:get_stack("dst", 1)
			if dst:is_empty() then
				inv:set_stack("dst", 1, cooked.item)
			else
				dst:set_count(dst:get_count() + cooked.item:get_count())
				inv:set_stack("dst", 1, dst)
			end
			fuel_time = fuel_time - elapsed
			meta:set_string("infotext", S("Gas Furnace: burning (" ) .. string.format("%.0f", fuel_time) .. S("s fuel)"))
		else
			meta:set_string("infotext", S("Gas Furnace: out of oxygen"))
		end
	elseif fuel_time > 0 then
		fuel_time = fuel_time - elapsed
		meta:set_string("infotext", S("Gas Furnace: burning, no item to smelt"))
	else
		meta:set_string("infotext", S("Gas Furnace: idle (no fuel)"))
	end

	if fuel_time < 0 then fuel_time = 0 end
	meta:set_int("fuel_time", fuel_time)
	gasfurnace_update(pos, node)
	minetest.get_node_timer(pos):start(1.0)
	return false
end

local gasfurnace_def = {
	description = S("Gas Furnace") .. "\n" .. S("Burns fuel only while oxygen is available."),
	tiles = {"is_gas_gasfurnace_top.png", "is_gas_gasfurnace_top.png",
		"is_gas_gasfurnace_side.png", "is_gas_gasfurnace_side.png",
		"is_gas_gasfurnace_side.png", "is_gas_gasfurnace_front.png"},
	groups = {cracky = 2, technic_machine = 1, machine_power = 1},
	sounds = default.node_sound_metal_defaults(),
	on_construct = function(pos)
		local meta = minetest.get_meta(pos)
		meta:set_int("fuel_time", 0)
		meta:set_string("infotext", S("Gas Furnace: idle"))
		local inv = meta:get_inventory()
		inv:set_size("fuel", 1)
		inv:set_size("src", 1)
		inv:set_size("dst", 1)
		meta:set_string("formspec", gasfurnace_formspec(pos))
		minetest.get_node_timer(pos):start(1.0)
	end,
	on_timer = gasfurnace_on_timer,
	can_dig = function(pos) return true end,
	allow_metadata_inventory_put = gasfurnace_allow_metadata_inventory_put,
	allow_metadata_inventory_move = gasfurnace_allow_metadata_inventory_move,
	allow_metadata_inventory_take = gasfurnace_allow_take,
}

minetest.register_node("is_gas:gas_furnace", gasfurnace_def)

local gasfurnace_active_def = table.copy(gasfurnace_def)
gasfurnace_active_def.tiles = {"is_gas_gasfurnace_top.png", "is_gas_gasfurnace_top.png",
	"is_gas_gasfurnace_side.png", "is_gas_gasfurnace_side.png",
	"is_gas_gasfurnace_side.png", "is_gas_gasfurnace_front_active.png"}
gasfurnace_active_def.groups = table.copy(gasfurnace_def.groups)
gasfurnace_active_def.groups.not_in_creative_inventory = 1
gasfurnace_active_def.light_source = 8
minetest.register_node("is_gas:gas_furnace_active", gasfurnace_active_def)

minetest.register_lbm({
	label = "restart gas furnace timers",
	name = "is_gas:gas_furnace_rekindle",
	nodenames = {"is_gas:gas_furnace", "is_gas:gas_furnace_active"},
	run_at_every_load = true,
	action = function(pos, node)
		if not minetest.get_node_timer(pos):is_started() then
			minetest.get_node_timer(pos):start(1.0)
		end
	end,
})
