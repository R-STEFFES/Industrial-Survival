-- is_vehicles/tractor.lua
-- TRACTOR (placeholder): a simple cube-model vehicle that drives roughly over
-- the ground and can spread fertilizer in front of it. No fancy physics.

local S = is_vehicles.S

local TEX = {"is_vehicles_tractor.png"}

local tractor = {
	initial_properties = {
		physical = true,
		collisionbox = {-0.7, -0.5, -0.9, 0.7, 0.5, 0.9},
		visual = "cube",
		visual_size = {x = 1.6, y = 1.0, z = 2.2},
		textures = {
			TEX[1], TEX[1], TEX[1], TEX[1], TEX[1], TEX[1],
		},
	},
	driver = nil,
}

function tractor:on_rightclick(clicker)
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

function tractor:on_step(dtime)
	local name = self.driver
	if not name then return end
	local player = minetest.get_player_by_name(name)
	if not player then self.driver = nil; return end

	local ctrl = player:get_player_control()
	local vel = self.object:get_velocity()

	if ctrl.up then
		local yaw = player:get_look_horizontal()
		local dir = {x = -math.sin(yaw), y = 0, z = math.cos(yaw)}
		local nv = {x = vel.x + dir.x * 6 * dtime, y = vel.y, z = vel.z + dir.z * 6 * dtime}
		local hl = math.sqrt(nv.x * nv.x + nv.z * nv.z)
		if hl > 6 then nv.x = nv.x / hl * 6; nv.z = nv.z / hl * 6 end
		self.object:set_velocity(nv)
		self.object:set_yaw(yaw)
	elseif ctrl.down then
		self.object:set_velocity({x = vel.x * 0.85, y = vel.y, z = vel.z * 0.85})
	end
end

minetest.register_entity("is_vehicles:tractor", tractor)

-- Ground vehicle: place on the ground, not on a rail.
minetest.register_craftitem("is_vehicles:tractor", {
	description = S("Tractor") .. "\n" .. S("(placeholder: W drives, S stops)"),
	inventory_image = "is_vehicles_tractor_item.png",
	on_place = function(itemstack, placer, pointed_thing)
		if pointed_thing.type ~= "node" then return itemstack end
		minetest.add_entity(pointed_thing.above, "is_vehicles:tractor")
		itemstack:take_item()
		return itemstack
	end,
})
