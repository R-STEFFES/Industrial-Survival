-- is_vehicles/init.lua
-- Industrial Survival Vehicles
-- Owns its own rail-cart entities (cloned from the public carts:cart entity API)
-- and standalone cube vehicles. Does not modify is_carts or carts.

local S = minetest.get_translator("is_vehicles")

is_vehicles = {}
is_vehicles.S = S
is_vehicles.modpath = minetest.get_modpath("is_vehicles")

-- The public base entity from the game's own carts mod.
-- is_carts monkey-patches this same table at load time (rubber-band physics +
-- save ids). Because "carts" is a hard dependency and "is_carts" an optional
-- one, whatever those mods changed is already in place before we copy it here;
-- calling base_cart.on_step(...) from our clones therefore keeps their rail
-- physics and coupling behaviour without touching their files.
local base_cart = minetest.registered_entities["carts:cart"]
is_vehicles.base_cart = base_cart

local NEIGHBORS = {
	{x = 1, y = 0, z = 0}, {x = -1, y = 0, z = 0},
	{x = 0, y = 1, z = 0}, {x = 0, y = -1, z = 0},
	{x = 0, y = 0, z = 1}, {x = 0, y = 0, z = -1},
}
is_vehicles.NEIGHBORS = NEIGHBORS

-- Name of the rail node right under a rail cart.
function is_vehicles.rail_node_name(pos)
	local p = vector.round(pos)
	-- carts keep the entity centred on the rail node; try that node, then below.
	local n = minetest.get_node(p)
	if minetest.get_item_group(n.name, "rail") ~= 0 then
		return n.name
	end
	return minetest.get_node({x = p.x, y = p.y - 1, z = p.z}).name
end

-- Deep-ish clone of the base cart with our own mesh texture.
function is_vehicles.new_cart_clone(texture)
	local def = table.copy(base_cart)
	if base_cart.initial_properties then
		def.initial_properties = table.copy(base_cart.initial_properties)
		def.initial_properties.textures = {texture}
	end
	return def
end

-- Shared: read a serialized table from the base entity on activation and merge
-- in the given extra fields. Returns the base table so the caller reads its own.
function is_vehicles.load_state(self, staticdata, defaults)
	for k, v in pairs(defaults) do
		self[k] = v
	end
	if staticdata and staticdata ~= "" then
		local data = minetest.deserialize(staticdata)
		if type(data) == "table" then
			for k in pairs(defaults) do
				if data[k] ~= nil then
					self[k] = data[k]
				end
			end
		end
	end
end

function is_vehicles.save_state(self, extra)
	local data = minetest.deserialize(base_cart.get_staticdata(self)) or {}
	if type(data) ~= "table" then data = {} end
	for k, v in pairs(extra or {}) do
		data[k] = v
	end
	return minetest.serialize(data)
end

-- Turn a player's look direction into a single rail axis.
function is_vehicles.look_dir_to_axis(player)
	local yaw = player:get_look_horizontal()
	local x = -math.sin(yaw)
	local z = math.cos(yaw)
	if math.abs(x) > math.abs(z) then
		return {x = (x > 0 and 1 or -1), y = 0, z = 0}
	end
	return {x = 0, y = 0, z = (z > 0 and 1 or -1)}
end

-- Shared driver controls for motorised rail vehicles. Returns
-- (accelerating, has_driver). speed_gain/max_s tune the character of each vehicle.
function is_vehicles.driver_physics(self, dtime, speed_gain, max_s)
	local name = self.driver
	if not name then return false, false end
	local player = minetest.get_player_by_name(name)
	if not player then return false, false end
	local ctrl = player:get_player_control()
	local vel = self.object:get_velocity()
	local accelerating = false
	max_s = max_s or carts.speed_max or 7

	if ctrl.up then
		accelerating = true
		local dir = carts:velocity_to_dir(vel)
		if vector.equals(dir, {x = 0, y = 0, z = 0}) then
			dir = is_vehicles.look_dir_to_axis(player)
		end
		if vector.length(vel) < max_s then
			local new_vel = vector.add(vel, vector.multiply(dir, (speed_gain or 6.0) * dtime))
			if vector.length(new_vel) > max_s then
				new_vel = vector.multiply(vector.normalize(new_vel), max_s)
			end
			self.object:set_velocity(new_vel)
		end
	elseif ctrl.down then
		if vector.length(vel) > 0.1 then
			self.object:set_velocity(vector.multiply(vel, math.max(0, 1 - 10.0 * dtime)))
		else
			self.object:set_velocity({x = 0, y = 0, z = 0})
		end
	end
	return accelerating, true
end

-- Push energy into an is_machines battery block adjacent to pos. Optional dep.
function is_vehicles.charge_adjacent_battery(pos, want)
	if not (minetest.global_exists("is_machines") and is_machines.charge_battery) then
		return 0
	end
	local base = vector.round(pos)
	for _, d in ipairs(NEIGHBORS) do
		local bp = vector.add(base, d)
		if minetest.get_node(bp).name == "is_machines:battery" then
			local got = is_machines.charge_battery(bp, want)
			if got and got > 0 then return got end
		end
	end
	-- also try the block under the rail
	local bp = {x = base.x, y = base.y - 1, z = base.z}
	if minetest.get_node(bp).name == "is_machines:battery" then
		local got = is_machines.charge_battery(bp, want)
		if got and got > 0 then return got end
	end
	return 0
end

-- Draw energy from an is_machines battery block adjacent to pos. Optional dep.
function is_vehicles.draw_adjacent_battery(pos, want)
	if not (minetest.global_exists("is_machines") and is_machines.draw_energy_from_node) then
		return 0
	end
	local base = vector.round(pos)
	local cands = {}
	for _, d in ipairs(NEIGHBORS) do cands[#cands + 1] = vector.add(base, d) end
	cands[#cands + 1] = {x = base.x, y = base.y - 1, z = base.z}
	for _, bp in ipairs(cands) do
		if minetest.get_node(bp).name == "is_machines:battery" then
			local got = is_machines.draw_energy_from_node(bp, want)
			if got and got > 0 then return got end
		end
	end
	return 0
end

-- Standard placement for a rail cart item.
function is_vehicles.register_cart_item(name, desc, image, entity)
	minetest.register_craftitem(name, {
		description = desc,
		inventory_image = image,
		on_place = function(itemstack, placer, pointed_thing)
			if pointed_thing.type ~= "node" or not placer then return itemstack end
			local target
			if carts:is_rail(pointed_thing.under) then
				target = pointed_thing.under
			elseif carts:is_rail(pointed_thing.above) then
				target = pointed_thing.above
			end
			if target then
				minetest.add_entity(target, entity)
				itemstack:take_item()
			end
			return itemstack
		end,
	})
end

dofile(is_vehicles.modpath .. "/fuel.lua")
dofile(is_vehicles.modpath .. "/battery_cart.lua")
dofile(is_vehicles.modpath .. "/electric_cart.lua")
dofile(is_vehicles.modpath .. "/diesel_loco.lua")
dofile(is_vehicles.modpath .. "/fuel_cart.lua")
dofile(is_vehicles.modpath .. "/radio_cart.lua")
dofile(is_vehicles.modpath .. "/fertilizer_cart.lua")
dofile(is_vehicles.modpath .. "/tractor.lua")
dofile(is_vehicles.modpath .. "/plane.lua")
dofile(is_vehicles.modpath .. "/recipes.lua")

minetest.log("action", "[is_vehicles] Loaded vehicles: battery wagon, electric motor cart, " ..
	"diesel locomotive + refuel station, multi-fuel wagon, radio wagon, " ..
	"fertilizer wagon + tank rail, tractor, crop plane.")
