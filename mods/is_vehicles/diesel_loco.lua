-- is_vehicles/diesel_loco.lua
-- DIESEL LOCOMOTIVE + REFUEL STATION block.
-- The locomotive burns diesel only. It can be fuelled two ways:
--   1. automatically while standing on a rail next to an
--      is_vehicles:refuel_station block, or
--   2. through its own inventory GUI with a canister / portable tank.

local S = is_vehicles.S
local base_cart = is_vehicles.base_cart

local TANK = 6000          -- locomotive diesel tank (mb)
local BURN = 12            -- mb/s while accelerating
local IDLE_BURN = 4        -- mb/s while idling with a driver aboard

-- Items that put diesel into the locomotive / station, and what they become.
local REFUEL_ITEMS = {
	["is_vehicles:diesel_canister"] = {mb = 4000, empty = "is_vehicles:canister_empty"},
	["is_vehicles:portable_tank"] = {mb = 8000, empty = ""},
}

-------------------------------------------------------------------------------
-- 1. REFUEL STATION BLOCK
-------------------------------------------------------------------------------

local STATION_TANK = 20000

minetest.register_node("is_vehicles:refuel_station", {
	description = S("Diesel Refuel Station") .. "\n" .. S("(place next to the rail, fill with a canister)"),
	tiles = {
		"is_vehicles_refuel_top.png",
		"is_vehicles_refuel_bottom.png",
		"is_vehicles_refuel_side.png",
	},
	groups = {cracky = 2, oddly_breakable_by_hand = 2},
	sounds = default.node_sound_metal_defaults and default.node_sound_metal_defaults() or nil,

	on_construct = function(pos)
		local meta = minetest.get_meta(pos)
		meta:set_int("fuel", 0)
		meta:set_int("capacity", STATION_TANK)
		meta:set_string("infotext", S("Diesel Refuel Station") .. "\n" .. S("Fuel: ") .. "0 / " .. STATION_TANK .. " mb")
	end,

	on_rightclick = function(pos, node, clicker, itemstack)
		if not clicker or not clicker:is_player() then return itemstack end
		local meta = minetest.get_meta(pos)
		local name = itemstack and itemstack:get_name() or ""

		local cont = REFUEL_ITEMS[name]
		if cont then
			local fuel = meta:get_int("fuel")
			if fuel >= STATION_TANK then
				minetest.chat_send_player(clicker:get_player_name(), S("[Refuel] The station tank is full."))
				return itemstack
			end
			local added = math.min(cont.mb, STATION_TANK - fuel)
			meta:set_int("fuel", fuel + added)
			meta:set_string("infotext", S("Diesel Refuel Station") .. "\n" .. S("Fuel: ") .. (fuel + added) .. " / " .. STATION_TANK .. " mb")
			itemstack:take_item(1)
			if cont.empty ~= "" then
				local left = itemstack:add_item(ItemStack(cont.empty))
				if not left:is_empty() and clicker then
					clicker:get_inventory():add_item("main", left)
				end
			end
			minetest.chat_send_player(clicker:get_player_name(),
				S("[Refuel] Filled the station with ") .. added .. " mb.")
			return itemstack
		end

		local fuel = meta:get_int("fuel")
		local fs = "size[6,3]" ..
			"label[0.4,0.3;" .. S("Diesel Refuel Station") .. "]" ..
			"label[0.4,0.9;" .. S("Fuel: ") .. fuel .. " / " .. STATION_TANK .. " mb]" ..
			"label[0.4,1.6;" .. S("Right-click with a diesel canister or portable tank to fill.") .. "]"
		minetest.show_formspec(clicker:get_player_name(), "is_vehicles:refuel_station", fs)
		return itemstack
	end,
})

-- Public helper so other mods (e.g. is_mytank, later) can feed the station.
function is_vehicles.add_station_fuel(pos, mb)
	local meta = minetest.get_meta(pos)
	if not meta then return 0 end
	local fuel = meta:get_int("fuel")
	local cap = meta:get_int("capacity")
	if cap <= 0 then cap = STATION_TANK end
	local added = math.max(0, math.min(mb, cap - fuel))
	meta:set_int("fuel", fuel + added)
	return added
end

-- The refuel station sitting next to pos (the cart's rail node), if any.
local function find_station(pos)
	local base = vector.round(pos)
	local cands = {}
	for _, d in ipairs(is_vehicles.NEIGHBORS) do cands[#cands + 1] = vector.add(base, d) end
	cands[#cands + 1] = {x = base.x, y = base.y - 1, z = base.z}
	cands[#cands + 1] = {x = base.x, y = base.y + 1, z = base.z}
	for _, bp in ipairs(cands) do
		if minetest.get_node(bp).name == "is_vehicles:refuel_station" then
			return bp
		end
	end
	return nil
end

-------------------------------------------------------------------------------
-- 2. LOCOMOTIVE ENTITY
-------------------------------------------------------------------------------

local loco = is_vehicles.new_cart_clone("is_carts_diesel_cart.png")

loco.tank_capacity = TANK
loco.fuel_mb = 0
loco.fuel_item = "" -- leftover empty containers shown in the GUI slot

function loco:get_staticdata()
	return is_vehicles.save_state(self, {fuel_mb = self.fuel_mb, fuel_item = self.fuel_item})
end

function loco:on_activate(staticdata, dtime_s)
	base_cart.on_activate(self, staticdata, dtime_s)
	is_vehicles.load_state(self, staticdata, {fuel_mb = 0, fuel_item = "", tank_capacity = TANK})
	self.fuel_mb = math.max(0, math.min(TANK, self.fuel_mb or 0))
end

function loco:on_step(dtime)
	base_cart.on_step(self, dtime)

	local pos = self.object:get_pos()

	-- Auto-refuel from an adjacent station block.
	if self.fuel_mb < TANK then
		local sp = find_station(pos)
		if sp then
			local smeta = minetest.get_meta(sp)
			local sfuel = smeta:get_int("fuel")
			if sfuel > 0 then
				local xfer = math.min(sfuel, TANK - self.fuel_mb)
				self.fuel_mb = self.fuel_mb + xfer
				smeta:set_int("fuel", sfuel - xfer)
			end
		end
	end

	-- Burn diesel and drive.
	local accelerating, driven = is_vehicles.driver_physics(self, dtime, 6.0, carts.speed_max or 7)
	if driven then
		if not accelerating and self.fuel_mb <= 0 and self.driver then
			-- no fuel: force stop
			self.object:set_velocity({x = 0, y = 0, z = 0})
		end
		if accelerating and self.fuel_mb > 0 then
			self.fuel_mb = math.max(0, self.fuel_mb - BURN * dtime)
		elseif self.driver and self.fuel_mb > 0 then
			self.fuel_mb = math.max(0, self.fuel_mb - IDLE_BURN * dtime)
		end
	end
end

local open = {}

local function show_formspec(self, player_name)
	local inv_name = "is_vehicles_loco_" .. player_name
	local inv = minetest.get_inventory({type = "detached", name = inv_name})
	if not inv then
		inv = minetest.create_detached_inventory(inv_name, {
			allow_put = function(inv2, listname, index, stack)
				return REFUEL_ITEMS[stack:get_name()] and stack:get_count() or 0
			end,
			on_put = function(inv2, listname, index, stack)
				local cont = REFUEL_ITEMS[stack:get_name()]
				if cont then
					local added = math.min(cont.mb * stack:get_count(), TANK - (self.fuel_mb or 0))
					self.fuel_mb = math.min(TANK, (self.fuel_mb or 0) + added)
					inv2:set_stack(listname, index, ItemStack(cont.empty ~= "" and cont.empty or ""))
				end
			end,
			allow_move = function() return 0 end,
			allow_take = function() return 0 end,
		})
		inv:set_size("fuel", 1)
	end
	open[player_name] = self

	local pct = math.floor(((self.fuel_mb or 0) / TANK) * 100)
	local fs = "size[8,6]" ..
		"label[0.5,0.3;" .. S("Diesel Locomotive") .. "]" ..
		"label[3.3,1.0;" .. S("Diesel: ") .. math.floor(self.fuel_mb or 0) .. " / " .. TANK .. " mb (" .. pct .. "%)]" ..
		"list[detached:" .. inv_name .. ";fuel;2.2,1.6;1,1;]" ..
		"label[0.5,3.4;" .. S("Put a diesel canister or portable tank in the slot.") .. "]" ..
		"list[current_player;main;0,3.8;8,4;]" ..
		"listring[detached:" .. inv_name .. ";fuel]" ..
		"listring[current_player;main]"
	minetest.show_formspec(player_name, "is_vehicles:loco", fs)
end

function loco:on_rightclick(clicker)
	if not clicker or not clicker:is_player() then return end
	if clicker:get_player_control().sneak then
		show_formspec(self, clicker:get_player_name())
	else
		base_cart.on_rightclick(self, clicker)
	end
end

minetest.register_entity("is_vehicles:diesel_loco", loco)

is_vehicles.register_cart_item(
	"is_vehicles:diesel_loco",
	S("Diesel Locomotive") .. "\n" .. S("(burns diesel; refuel at a station or via its inventory)"),
	"is_carts_diesel_cart_item.png",
	"is_vehicles:diesel_loco"
)
