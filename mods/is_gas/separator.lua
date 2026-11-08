-- =========================================================================
-- is_gas/separator.lua  --  task 5: gas separator + craftable module cards
-- =========================================================================
-- ONE machine. For each gas there is a module card the player must craft.
-- Principle: 1 input, 2 outputs. The input is the surrounding room atmosphere
-- (the "air mixture" piped in). The machine extracts the gas selected by the
-- installed module card into an internal buffer (output 1); the remaining
-- mixture is left in / released back to the atmosphere (output 2). Multiple
-- separators in a row can be chained, each pulling out its own gas.
-- The machine needs electric power from the is_machines/is_mylogistics grid.
-- =========================================================================

local S = minetest.get_translator("is_gas")

local EXTRACT_PER_CYCLE = 1.0     -- amount of selected gas removed per second
local ENERGY_USAGE       = 50     -- EU per second
local MAX_ENERGY         = 8000

-- ---- module card items --------------------------------------------------
minetest.register_craftitem("is_gas:module_base", {
	description = S("Empty Module Card"),
	inventory_image = "is_gas_module_base.png",
})

local MODULE_PREFIX = "is_gas:module_"

for _, gas in ipairs(is_gas.gas_order) do
	local g = is_gas.gases[gas]
	minetest.register_craftitem(MODULE_PREFIX .. gas, {
		description = g.description .. " " .. S("Module Card"),
		inventory_image = "is_gas_module_" .. gas .. ".png",
	})
end

-- returns the gas name of a module item name, or nil
local function gas_of_module(itemname)
	if type(itemname) ~= "string" then return nil end
	if itemname:sub(1, #MODULE_PREFIX) ~= MODULE_PREFIX then return nil end
	local gas = itemname:sub(#MODULE_PREFIX + 1)
	if is_gas.gases[gas] then return gas end
	return nil
end

-- ---- formspec -----------------------------------------------------------
local function update_formspec(pos)
	local meta = minetest.get_meta(pos)
	local energy = meta:get_int("energy")
	local buffer = meta:get_float("buffer")
	local gas = meta:get_string("module")
	local gasname = (gas ~= "" and is_gas.gases[gas]) and is_gas.gases[gas].description or S("none")

	local fs = "size[8,6]" ..
		"label[0.5,0.3;" .. S("GAS SEPARATOR") .. "]" ..
		default.gui_bg .. default.gui_bg_img .. default.gui_slots ..
		"list[current_name;module;0,1;1,1;]" ..
		"label[1.3,1.1;" .. S("Module: ") .. gasname .. "]" ..
		"label[1.3,1.7;" .. S("Buffer: ") .. string.format("%.2f", buffer) .. "]" ..
		"label[1.3,2.3;" .. S("Energy: ") .. energy .. " / " .. MAX_ENERGY .. " EU]" ..
		"button[0.5,3.0;3.5,0.8;store_tank;" .. S("Store buffer to tank") .. "]" ..
		"button[0.5,3.9;3.5,0.8;release;" .. S("Release buffer to atmosphere") .. "]" ..
		"list[current_player;main;0,4.7;8,1;]"
	meta:set_string("formspec", fs)
end

local function read_module(pos)
	local meta = minetest.get_meta(pos)
	local inv = meta:get_inventory()
	local gas = gas_of_module(inv:get_stack("module", 1):get_name())
	meta:set_string("module", gas or "")
	return gas
end

-- ---- node ---------------------------------------------------------------
local def = {
	description = S("Gas Separator") .. "\n" .. S("Extracts one gas from the room atmosphere. Needs power and a module card."),
	tiles = {"is_gas_separator_top.png", "is_gas_separator_top.png",
		"is_gas_separator_side.png", "is_gas_separator_side.png",
		"is_gas_separator_side.png", "is_gas_separator_front.png"},
	groups = {cracky = 2, technic_machine = 1, machine_power = 1},
	is_energy_consumer = true,
	sounds = default.node_sound_metal_defaults(),
	on_construct = function(pos)
		local meta = minetest.get_meta(pos)
		meta:set_int("energy", 0)
		meta:set_int("max_energy", MAX_ENERGY)
		meta:set_int("energy_usage", ENERGY_USAGE)
		meta:set_float("buffer", 0)
		meta:set_string("module", "")
		meta:set_string("infotext", S("Gas Separator: idle"))
		local inv = meta:get_inventory()
		inv:set_size("module", 1)
		update_formspec(pos)
		minetest.get_node_timer(pos):start(1.0)
	end,
	on_metadata_inventory_put = function(pos) read_module(pos); update_formspec(pos) end,
	on_metadata_inventory_take = function(pos) read_module(pos); update_formspec(pos) end,
	on_metadata_inventory_move = function(pos) read_module(pos); update_formspec(pos) end,
	allow_metadata_inventory_put = function(pos, listname, index, stack, player)
		if listname == "module" then
			if stack:get_name() == "is_gas:module_base" or gas_of_module(stack:get_name()) then
				return stack:get_count()
			end
			return 0
		end
		return 0
	end,
	on_rightclick = function(pos, node, player)
		update_formspec(pos)
	end,
	on_receive_fields = function(pos, formname, fields, player)
		local meta = minetest.get_meta(pos)
		if fields.store_tank then
			local buffer = meta:get_float("buffer")
			local gas = meta:get_string("module")
			if buffer > 0 and gas ~= "" and is_gas.tank_add_adjacent then
				local stored = is_gas.tank_add_adjacent(pos, gas, buffer)
				if stored and stored > 0 then
					meta:set_float("buffer", buffer - stored)
					minetest.chat_send_player(player:get_player_name(),
						S("Stored gas in tank."))
				else
					minetest.chat_send_player(player:get_player_name(),
						S("No tank found or tank full."))
				end
			end
			update_formspec(pos)
		elseif fields.release then
			local buffer = meta:get_float("buffer")
			local gas = meta:get_string("module")
			local key = is_gas.room_adjacent_to(pos)
			if buffer > 0 and gas ~= "" and key then
				is_gas.add_gas(key, gas, buffer)
				meta:set_float("buffer", 0)
			end
			update_formspec(pos)
		end
	end,
	on_timer = function(pos, elapsed)
		local meta = minetest.get_meta(pos)
		local gas = meta:get_string("module")
		if gas == "" then read_module(pos); gas = meta:get_string("module") end

		local energy = meta:get_int("energy")
		local key = gas ~= "" and is_gas.room_adjacent_to(pos) or nil
		local node = minetest.get_node(pos)

		if gas ~= "" and key and energy >= ENERGY_USAGE then
			local r = is_gas.rooms[key]
			local available = (r and r.gases[gas]) or 0
			local amount = math.min(EXTRACT_PER_CYCLE, available)
			if amount > 0 then
				local taken = is_gas.remove_gas(key, gas, amount)
				if taken > 0 then
					meta:set_float("buffer", meta:get_float("buffer") + taken)
					energy = energy - ENERGY_USAGE
					meta:set_int("energy", energy)
					meta:set_string("infotext", S("Gas Separator: extracting ") ..
						is_gas.gases[gas].description)
					if node.name ~= "is_gas:separator_active" then
						minetest.set_node(pos, {name = "is_gas:separator_active"})
					end
					update_formspec(pos)
					minetest.get_node_timer(pos):start(1.0)
					return
				end
			end
		end

		if node.name ~= "is_gas:separator" then
			minetest.set_node(pos, {name = "is_gas:separator"})
		end
		meta:set_string("infotext", S("Gas Separator: idle"))
		update_formspec(pos)
		minetest.get_node_timer(pos):start(1.0)
	end,
}

minetest.register_node("is_gas:separator", def)

local active = table.copy(def)
active.tiles = {"is_gas_separator_top.png", "is_gas_separator_top.png",
	"is_gas_separator_side.png", "is_gas_separator_side.png",
	"is_gas_separator_side.png", "is_gas_separator_front_active.png"}
active.groups = table.copy(def.groups)
active.groups.not_in_creative_inventory = 1
active.light_source = 5
minetest.register_node("is_gas:separator_active", active)

-- keep running when the machine is powered from outside (cables set "energy")
minetest.register_lbm({
	label = "restart gas separator timers",
	name = "is_gas:separator_rekindle",
	nodenames = {"is_gas:separator", "is_gas:separator_active"},
	run_at_every_load = true,
	action = function(pos, node)
		if not minetest.get_node_timer(pos):is_started() then
			minetest.get_node_timer(pos):start(1.0)
		end
	end,
})

-- Charge helper so the is_machines/is_mylogistics grid can top the machine up
-- (same interface as the other consumer machines).
function is_gas.separator_charge(pos, amount)
	local meta = minetest.get_meta(pos)
	local energy = meta:get_int("energy")
	local maxe = meta:get_int("max_energy")
	if maxe <= 0 then maxe = MAX_ENERGY end
	local add = math.min(amount, maxe - energy)
	if add > 0 then
		meta:set_int("energy", energy + add)
		return add
	end
	return 0
end
