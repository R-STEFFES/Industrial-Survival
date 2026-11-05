-- is_carts/init.lua

local S = minetest.get_translator("is_carts")
local default_speed_max = carts.speed_max or 7

local base_cart = minetest.registered_entities["carts:cart"]

if base_cart then
	-- 1. PERSISTENCE (Save IDs)
	local original_get_staticdata = base_cart.get_staticdata
	function base_cart:get_staticdata()
		local data = minetest.deserialize(original_get_staticdata(self)) or {}
		data.is_cart_id = self.cart_id
		data.is_leader_id = self.leader_id
		return minetest.serialize(data)
	end

	local original_on_activate = base_cart.on_activate
	function base_cart:on_activate(staticdata, dtime_s)
		original_on_activate(self, staticdata, dtime_s)
		if staticdata and staticdata ~= "" then
			local data = minetest.deserialize(staticdata)
			if data and type(data) == "table" then
				self.cart_id = data.is_cart_id
				self.leader_id = data.is_leader_id
			end
		end
		self.cart_id = self.cart_id or tostring(math.random(100000, 999999))
	end

	-- 2. RUBBER-BAND PHYSICS (Prevents glitching into each other)
	local original_on_step = base_cart.on_step
	function base_cart:on_step(dtime)
		self.cart_id = self.cart_id or tostring(math.random(100000, 999999))

		-- Find leader ahead
		local leader_obj = nil
		if self.leader_id then
			for _, obj in ipairs(minetest.get_objects_inside_radius(self.object:get_pos(), 15)) do
				local ent = obj:get_luaentity()
				if ent and ent.cart_id == self.leader_id then
					leader_obj = obj
					break
				end
			end
			-- Timeout if leader was deleted
			if not leader_obj then
				self.lost_ticks = (self.lost_ticks or 0) + 1
				if self.lost_ticks > 10 then self.leader_id = nil end
			else
				self.lost_ticks = 0
			end
		end

		-- Run own rail physics (keeps the cart on track!)
		original_on_step(self, dtime)

		-- SPEED CONTROL (Only for attached wagons)
		if leader_obj then
			local pos = self.object:get_pos()
			local leader_pos = leader_obj:get_pos()
			local dist = vector.distance(pos, leader_pos)

			-- ANTI-GLITCH EMERGENCY BRAKE: If they almost collide, stop immediately
			if dist < 0.7 then
				self.object:set_velocity({x=0, y=0, z=0})
				return
			end

			local leader_vel = leader_obj:get_velocity()
			local leader_speed = vector.length(leader_vel)

			local my_vel = self.object:get_velocity()
			local my_dir = carts:velocity_to_dir(my_vel)

			-- If stopped, snap look direction to leader on rail axis
			if vector.equals(my_dir, {x=0, y=0, z=0}) then
				local dir_to_leader = vector.direction(pos, leader_pos)
				if math.abs(dir_to_leader.x) > math.abs(dir_to_leader.z) then
					my_dir = {x = (dir_to_leader.x > 0 and 1 or -1), y = 0, z = 0}
				else
					my_dir = {x = 0, y = 0, z = (dir_to_leader.z > 0 and 1 or -1)}
				end
			end

			-- P-CONTROLLER: Calculates required speed based on distance
			local target_dist = 1.5 -- Perfect distance between minescarts
			local error_dist = dist - target_dist

			-- Multiplier determines how aggressively the wagon accelerates to catch up
			local correction = error_dist * 4.0
			local target_speed = leader_speed + correction

			-- Forbid reversing due to overshooting
			if target_speed < 0 then target_speed = 0 end

			-- Respect speed limit
			local max_s = carts.speed_max or 7
			if target_speed > max_s then target_speed = max_s end

			-- Apply new speed strictly on own rail axis
			self.object:set_velocity(vector.multiply(my_dir, target_speed))
		end
	end
end

-- ===================================================================
-- 3. THE FOOLPROOF COUPLING TOOL
-- ===================================================================

-- Temporary storage for click sequences
local coupling_memory = {}

minetest.register_craftitem("is_carts:coupling_chain", {
	description = S("Coupling Chain\nClick the locomotive first, then wagon 1, then wagon 2..."),
	inventory_image = "is_carts_coupling_chain.png",
	stack_max = 1,
	on_use = function(itemstack, user, pointed_thing)
		if not user or pointed_thing.type ~= "object" then return end

		local obj = pointed_thing.ref
		local ent = obj:get_luaentity()
		if not ent or not ent.name:find("cart") then return end

		local pname = user:get_player_name()
		ent.cart_id = ent.cart_id or tostring(math.random(100000, 999999))

		local prev_obj = coupling_memory[pname]

		if prev_obj and prev_obj:get_pos() then
			local prev_ent = prev_obj:get_luaentity()

			if prev_obj == obj then
				-- Clicking the SAME cart cancels chain formation
				coupling_memory[pname] = nil
				ent.leader_id = nil
				minetest.chat_send_player(pname, S("[Coupling] Released! This cart is now free again."))
				return
			end

			-- Attach clicked cart to the previous one
			ent.leader_id = prev_ent.cart_id

			-- IMPORTANT: The current cart is now stored as the new "previous".
			-- This allows you to directly click the next cart to build a long train!
			coupling_memory[pname] = obj

			minetest.chat_send_player(pname, S("[Coupling] Connected! Now click the NEXT wagon behind it (or click this wagon again to stop)."))
		else
			-- Start of chain formation
			coupling_memory[pname] = obj
			minetest.chat_send_player(pname, S("[Coupling] Locomotive marked! Now click the wagon directly behind it."))
		end

		return itemstack
	end,
})

minetest.register_craft({
	output = "is_carts:coupling_chain",
	recipe = {
		{"default:steel_ingot", "", ""},
		{"", "default:steel_ingot", ""},
		{"", "", "default:steel_ingot"},
	}
})

-- ===================================================================
-- 4. HYPERSPEED RAIL & CUSTOM CARTS
-- ===================================================================
carts:register_rail("is_carts:hyperspeed_rail", {
	description = S("Hyperspeed Rail (No Boost)"),
	tiles = {
		"is_carts_rail_hyper.png", "is_carts_rail_hyper_curved.png",
		"is_carts_rail_hyper_t.png", "is_carts_rail_hyper_crossing.png"
	},
	groups = carts:get_rail_groups(),
}, {
	acceleration = 0,
	speed_max = 25
})

local modpath = minetest.get_modpath("is_carts")
dofile(modpath .. "/custom_carts.lua")
dofile(modpath .. "/recipes.lua")
