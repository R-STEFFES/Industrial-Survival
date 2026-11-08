-- is_vehicles/fuel_cart.lua
-- MULTI-FUEL MOTOR WAGON: burns any sort of fuel from the shared fuel table
-- (coal, peat, diesel, gasoline and - directly - crude oil). It is slower than
-- the coal motor cart from is_carts on purpose.

local S = is_vehicles.S
local base_cart = is_vehicles.base_cart

-- Deliberately lower than the coal motor cart (which uses 6.0) -> slower pull.
local SPEED_GAIN = 4.0

local fuelcart = is_vehicles.new_cart_clone("is_vehicles_fuel_cart.png")

fuelcart.fuel_time = 0
fuelcart.fuel_max_time = 1
fuelcart.fuel_item = ""
fuelcart.fuel_label = ""

function fuelcart:get_staticdata()
	return is_vehicles.save_state(self, {
		fuel_time = self.fuel_time,
		fuel_max_time = self.fuel_max_time,
		fuel_item = self.fuel_item,
		fuel_label = self.fuel_label,
	})
end

function fuelcart:on_activate(staticdata, dtime_s)
	base_cart.on_activate(self, staticdata, dtime_s)
	is_vehicles.load_state(self, staticdata, {
		fuel_time = 0, fuel_max_time = 1, fuel_item = "", fuel_label = "",
	})
end

function fuelcart:on_step(dtime)
	base_cart.on_step(self, dtime)

	local driver = self.driver
	local player = driver and minetest.get_player_by_name(driver)
	local ctrl = player and player:get_player_control() or nil

	-- Burn fuel while a driver is aboard.
	if driver and self.fuel_time > 0 then
		local usage = (ctrl and ctrl.up) and dtime or (dtime * 0.2)
		self.fuel_time = self.fuel_time - usage
	elseif driver and self.fuel_item ~= "" then
		local stack = ItemStack(self.fuel_item)
		local f = is_vehicles.fuel_by_item[stack:get_name()]
		if f then
			self.fuel_time = f.drive
			self.fuel_max_time = f.drive
			self.fuel_label = f.label
			stack:take_item(1)
			self.fuel_item = stack:to_string()
			local inv = minetest.get_inventory({type = "detached", name = "is_vehicles_fuel_" .. driver})
			if inv then inv:set_stack("fuel", 1, stack) end
		end
	end

	-- Drive.
	if driver and self.fuel_time and self.fuel_time > 0 then
		local cap = carts.speed_max or 7
		is_vehicles.driver_physics(self, dtime, SPEED_GAIN, cap)
	elseif ctrl and ctrl.down then
		local vel = self.object:get_velocity()
		self.object:set_velocity(vector.multiply(vel, math.max(0, 1 - 10.0 * dtime)))
	end
end

local function show_formspec(self, player_name)
	local inv_name = "is_vehicles_fuel_" .. player_name
	local inv = minetest.get_inventory({type = "detached", name = inv_name})
	if not inv then
		inv = minetest.create_detached_inventory(inv_name, {
			allow_put = function(inv2, listname, index, stack)
				return is_vehicles.fuel_by_item[stack:get_name()] and stack:get_count() or 0
			end,
			on_put = function(inv2, listname, index, stack)
				self.fuel_item = inv2:get_stack(listname, index):to_string()
			end,
			on_take = function(inv2, listname, index, stack)
				self.fuel_item = inv2:get_stack(listname, index):to_string()
			end,
			allow_move = function() return 0 end,
		})
		inv:set_size("fuel", 1)
	end
	if self.fuel_item and self.fuel_item ~= "" then
		inv:set_stack("fuel", 1, ItemStack(self.fuel_item))
	end

	local max_t = self.fuel_max_time or 1
	if max_t <= 0 then max_t = 1 end
	local percent = math.max(0, math.min(100, math.floor(((self.fuel_time or 0) / max_t) * 100)))

	local fs = "size[8,6.5]" ..
		"label[1.2,0.3;" .. S("Multi-Fuel Motor Wagon") .. "]" ..
		"list[detached:" .. inv_name .. ";fuel;3.5,0.8;1,1]" ..
		"label[3.1,2.0;" .. S("Energy: ") .. percent .. "%]" ..
		"label[0.4,2.6;" .. S("Fuel: ") .. (self.fuel_label ~= "" and self.fuel_label or S("none")) .. "]" ..
		"list[current_player;main;0,2.8;8,4]" ..
		"listring[detached:" .. inv_name .. ";fuel]" ..
		"listring[current_player;main]"
	minetest.show_formspec(player_name, "is_vehicles:fuel_cart", fs)
end

function fuelcart:on_rightclick(clicker)
	if not clicker or not clicker:is_player() then return end
	if clicker:get_player_control().sneak then
		show_formspec(self, clicker:get_player_name())
	else
		base_cart.on_rightclick(self, clicker)
	end
end

minetest.register_entity("is_vehicles:fuel_cart", fuelcart)

is_vehicles.register_cart_item(
	"is_vehicles:fuel_cart",
	S("Multi-Fuel Motor Wagon") .. "\n" .. S("(coal, peat, diesel, gasoline or crude oil; sneak+click to load fuel)"),
	"is_vehicles_fuel_cart_item.png",
	"is_vehicles:fuel_cart"
)
