-- is_carts/custom_carts.lua
local S = minetest.get_translator("is_carts")

-- Get base cart as clone template
local base_cart = minetest.registered_entities["carts:cart"]
if not base_cart then return end

local motor_cart = table.copy(base_cart)
motor_cart.initial_properties.textures = {"is_carts_motor_cart.png"}

-- ===================================================================
-- 1. STORAGE LOGIC (So fuel doesn't disappear on server restart)
-- ===================================================================
function motor_cart:get_staticdata()
	-- Pack original cart data and our fuel data into a table
	local data = {
		velocity = self.velocity,
		old_dir = self.old_dir,
		old_pos = self.old_pos,
		old_switch = self.old_switch,
		railtype = self.railtype,
		fuel_time = self.fuel_time or 0,
		fuel_max_time = self.fuel_max_time or 1,
		fuel_item = self.fuel_item or ""
	}
	return minetest.serialize(data)
end

function motor_cart:on_activate(staticdata, dtime_s)
	-- Run original activation first
	base_cart.on_activate(self, staticdata, dtime_s)

	-- Initialize custom values with defaults
	self.fuel_time = 0
	self.fuel_max_time = 1
	self.fuel_item = ""

	if staticdata and staticdata ~= "" then
		local data = minetest.deserialize(staticdata)
		if data and type(data) == "table" then
			self.fuel_time = data.fuel_time or 0
			self.fuel_max_time = data.fuel_max_time or 1
			self.fuel_item = data.fuel_item or ""
		end
	end
end
-- ===================================================================
-- 2. GUI / RIGHT-CLICK LOGIC (Corrected & Secure Version)
-- ===================================================================
function motor_cart:on_rightclick(clicker)
	if not clicker or not clicker:is_player() then return end
	local player_name = clicker:get_player_name()

	-- If player is SNEAKING -> Open GUI for coal
	if clicker:get_player_control().sneak then
		local inv_name = "is_carts_motor_" .. player_name

		-- Create a temporary, player-specific inventory for the GUI
		local inv = minetest.create_detached_inventory(inv_name, {
			allow_put = function(inv, listname, index, stack)
				-- Only allow items that can be burned
				local fuel_res = minetest.get_craft_result({method="fuel", width=1, items={stack}})
				if fuel_res.time > 0 then
					return stack:get_count()
				end
				return 0
			end,
			on_put = function(inv, listname, index, stack)
				self.fuel_item = inv:get_stack(listname, index):to_string()
			end,
			on_take = function(inv, listname, index, stack)
				self.fuel_item = inv:get_stack(listname, index):to_string()
			end,
			allow_move = function() return 0 end
		})

		inv:set_size("fuel", 1)
		if self.fuel_item and self.fuel_item ~= "" then
			inv:set_stack("fuel", 1, ItemStack(self.fuel_item))
		end

		-- SAFETY: If values are nil, set defaults (prevents crashes)
		local fuel_time = self.fuel_time or 0
		local fuel_max_time = self.fuel_max_time or 1
		if fuel_max_time <= 0 then fuel_max_time = 1 end

		-- Calculate percentage and clamp between 0 and 100
		local percent = math.floor((fuel_time / fuel_max_time) * 100)
		percent = math.max(0, math.min(100, percent))

		-- The formspec (text display instead of faulty image logic)
		local formspec = "size[8,6.5]" ..
			"label[1.8,0.3;" .. S("Motor-Cart Fuel (Coal, Wood, etc.)") .. "]" ..
			"list[detached:" .. inv_name .. ";fuel;3.5,0.8;1,1]" ..
			"label[3.3,2.0;" .. S("Energy: ") .. percent .. "%]" .. -- Text display: Safe and independent of images!
			"list[current_player;main;0,2.5;8,4]" ..
			"listring[detached:" .. inv_name .. ";fuel]" ..
			"listring[current_player;main]"

		minetest.show_formspec(player_name, "is_carts:motor_fuel", formspec)
	else
		-- Normal click -> Enter / Exit
		base_cart.on_rightclick(self, clicker)
	end
end
-- ===================================================================
-- 3. CALCULATE INTERNAL MOTOR & W/S CONTROLS
-- ===================================================================
function motor_cart:on_step(dtime)
	local driver_name = self.driver

	if driver_name then
		local player = minetest.get_player_by_name(driver_name)
		if player then
			local ctrl = player:get_player_control()

			-- FUEL CONSUMPTION
			if self.fuel_time and self.fuel_time > 0 then
				-- When accelerating actively (W), consume full fuel, idling consumes only 20%
				local usage = ctrl.up and dtime or (dtime * 0.2)
				self.fuel_time = self.fuel_time - usage
			else
				-- Furnace is empty -> Try to burn the next item from the slot
				if self.fuel_item and self.fuel_item ~= "" then
					local stack = ItemStack(self.fuel_item)
					local fuel_res = minetest.get_craft_result({method="fuel", width=1, items={stack}})

					if fuel_res.time > 0 then
						self.fuel_time = fuel_res.time
						self.fuel_max_time = fuel_res.time
						stack:take_item(1)
						self.fuel_item = stack:to_string()

						-- Update detached inventory in case the player has the GUI open
						local inv = minetest.get_inventory({type="detached", name="is_carts_motor_" .. driver_name})
						if inv then
							inv:set_stack("fuel", 1, stack)
						end
					end
				end
			end
		end
	end

	-- Let original physics run first (so rail curves and switches apply)
	base_cart.on_step(self, dtime)

	-- NOW TAKE OVER MANUAL CONTROL (After base physics have been calculated)
	if driver_name then
		local player = minetest.get_player_by_name(driver_name)
		if player then
			local ctrl = player:get_player_control()
			local vel = self.object:get_velocity()

			-- W KEY: Accelerate (Only if fuel is available!)
			if ctrl.up and self.fuel_time and self.fuel_time > 0 then
				local dir = carts:velocity_to_dir(vel)

				-- If the cart is completely stopped, we use the player's look direction
				if vector.equals(dir, {x=0, y=0, z=0}) then
					local yaw = player:get_look_horizontal()
					local x = -math.sin(yaw)
					local z = math.cos(yaw)
					if math.abs(x) > math.abs(z) then
						dir = {x = (x > 0 and 1 or -1), y = 0, z = 0}
					else
						dir = {x = 0, y = 0, z = (z > 0 and 1 or -1)}
					end
				end

				local speed = vector.length(vel)
				local max_s = carts.speed_max or 7 -- Automatically uses the hyperspeed rail limit!

				if speed < max_s then
					local speed_gain = 6.0 * dtime -- Motor acceleration power
					local new_vel = vector.add(vel, vector.multiply(dir, speed_gain))

					if vector.length(new_vel) > max_s then
						new_vel = vector.multiply(vector.normalize(new_vel), max_s)
					end
					self.object:set_velocity(new_vel)
				end

			-- S KEY: Brake
			elseif ctrl.down then
				if vector.length(vel) > 0.1 then
					-- Drastically reduces speed per frame (counter-steering/braking)
					local brake_factor = math.max(0, 1 - (10.0 * dtime))
					self.object:set_velocity(vector.multiply(vel, brake_factor))
				else
					self.object:set_velocity({x=0, y=0, z=0})
				end
			end
		end
	end
end

-- Register the entity under our mod name
minetest.register_entity("is_carts:motor_cart", motor_cart)

-- The portable item for placement
minetest.register_craftitem("is_carts:motor_cart", {
	description = S("Motor-Cart (Industrial Survival Edition)"),
	inventory_image = "is_carts_motor_cart_item.png",
	on_place = function(itemstack, placer, pointed_thing)
		if pointed_thing.type ~= "node" then return end
		if carts:is_rail(pointed_thing.under) then
			minetest.add_entity(pointed_thing.under, "is_carts:motor_cart")
			itemstack:take_item()
		elseif carts:is_rail(pointed_thing.above) then
			minetest.add_entity(pointed_thing.above, "is_carts:motor_cart")
			itemstack:take_item()
		end
		return itemstack
	end,
})
