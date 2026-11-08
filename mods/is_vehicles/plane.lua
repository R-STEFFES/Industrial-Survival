-- is_vehicles/plane.lua
-- CROP PLANE (placeholder): a simple cube-model flyer. W = forward, jump = up,
-- sneak = down. No fancy physics.

local S = is_vehicles.S

local TEX = "is_vehicles_plane.png"

local plane = {
	initial_properties = {
		physical = false,
		collisionbox = {-0.9, -0.3, -0.9, 0.9, 0.3, 0.9},
		visual = "cube",
		visual_size = {x = 2.0, y = 0.8, z = 2.4},
		textures = {TEX, TEX, TEX, TEX, TEX, TEX},
	},
	driver = nil,
}

function plane:on_rightclick(clicker)
	if not clicker or not clicker:is_player() then return end
	local name = clicker:get_player_name()
	if self.driver and name == self.driver then
		carts:manage_attachment(clicker, nil)
		self.driver = nil
	elseif not self.driver then
		carts:manage_attachment(clicker, self.object)
		self.driver = name
	end
end

function plane:on_step(dtime)
	local name = self.driver
	if not name then return end
	local player = minetest.get_player_by_name(name)
	if not player then self.driver = nil; return end

	local ctrl = player:get_player_control()
	local vel = self.object:get_velocity()
	local nv = {x = vel.x, y = vel.y, z = vel.z}

	if ctrl.up then
		local yaw = player:get_look_horizontal()
		nv.x = nv.x + (-math.sin(yaw)) * 8 * dtime
		nv.z = nv.z + (math.cos(yaw)) * 8 * dtime
		self.object:set_yaw(yaw)
	end
	if ctrl.jump then nv.y = 4.0 end
	if ctrl.sneak then nv.y = -4.0 end
	if ctrl.down then nv.x = nv.x * 0.9; nv.z = nv.z * 0.9 end

	local hl = math.sqrt(nv.x * nv.x + nv.z * nv.z)
	if hl > 10 then nv.x = nv.x / hl * 10; nv.z = nv.z / hl * 10 end
	self.object:set_velocity(nv)
end

minetest.register_entity("is_vehicles:plane", plane)

minetest.register_craftitem("is_vehicles:plane", {
	description = S("Crop Plane") .. "\n" .. S("(placeholder: W forward, jump/sneak to climb or dive)"),
	inventory_image = "is_vehicles_plane_item.png",
	on_place = function(itemstack, placer, pointed_thing)
		if pointed_thing.type ~= "node" then return itemstack end
		minetest.add_entity(pointed_thing.above, "is_vehicles:plane")
		itemstack:take_item()
		return itemstack
	end,
})
