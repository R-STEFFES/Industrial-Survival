-- is_vehicles/fertilizer_cart.lua
-- FERTILIZER WAGON + TANK RAIL (placeholder for the is_plants integration).
-- The wagon carries fertilizer and spreads it evenly along the track.
-- Without is_plants installed it only drains its tank (no world effect);
-- see README for the is_plants TODO.

local S = is_vehicles.S
local base_cart = is_vehicles.base_cart

local TANK_MAX = 100

local fert = is_vehicles.new_cart_clone("is_vehicles_fertilizer_cart.png")

fert.fertilizer = 0
fert.tank_max = TANK_MAX
fert.spreading = true
fert.spread_timer = 0

function fert:get_staticdata()
	return is_vehicles.save_state(self, {
		fertilizer = self.fertilizer, spreading = self.spreading,
	})
end

function fert:on_activate(staticdata, dtime_s)
	base_cart.on_activate(self, staticdata, dtime_s)
	is_vehicles.load_state(self, staticdata, {
		fertilizer = 0, spreading = true, tank_max = TANK_MAX, spread_timer = 0,
	})
	self.fertilizer = math.max(0, math.min(TANK_MAX, self.fertilizer or 0))
end

-- Try to fertilize soil nodes around pos. Real effect only with is_plants.
local function spread_at(pos)
	if not minetest.global_exists("is_plants") then
		return 0 -- placeholder: no world effect without is_plants
	end
	-- TODO(is_plants): call the real fertilize API once it ships.
	if type(is_plants.fertilize) ~= "function" then
		return 0
	end
	local count = 0
	for dx = -2, 2 do
		for dz = -2, 2 do
			local p = {x = pos.x + dx, y = pos.y, z = pos.z + dz}
			local n = minetest.get_node(p).name
			local g = minetest.get_item_group(n, "soil") + minetest.get_item_group(n, "farming_soil")
			if g > 0 then
				if is_plants.fertilize(p) then count = count + 1 end
			end
		end
	end
	return count
end

function fert:on_step(dtime)
	base_cart.on_step(self, dtime)

	local speed = vector.length(self.object:get_velocity())
	if not self.spreading then return end
	if self.fertilizer <= 0 or speed < 0.4 then return end

	self.spread_timer = (self.spread_timer or 0) + dtime
	if self.spread_timer >= 1.0 then
		self.spread_timer = self.spread_timer - 1.0
		self.fertilizer = math.max(0, self.fertilizer - 1)
		spread_at(vector.round(self.object:get_pos()))
	end
end

local open = {}

local function show_formspec(self, player_name)
	open[player_name] = self
	local fs = "size[7,4.5]" ..
		"label[0.4,0.3;" .. S("Fertilizer Wagon") .. "]" ..
		"label[0.4,0.9;" .. S("Fertilizer: ") .. math.floor(self.fertilizer or 0) .. " / " .. self.tank_max .. "]" ..
		"label[0.4,1.4;" .. S("Spreading: ") .. (self.spreading and S("on") or S("off")) .. "]" ..
		"button[0.4,2.0;3.5,0.8;toggle;" .. S("Toggle spreading") .. "]" ..
		"label[0.4,3.2;" .. S("Drive a tank rail to refill. Spreads fertilizer along the track.") .. "]"
	minetest.show_formspec(player_name, "is_vehicles:fert", fs)
end

function fert:on_rightclick(clicker)
	if not clicker or not clicker:is_player() then return end
	if clicker:get_player_control().sneak then
		show_formspec(self, clicker:get_player_name())
	else
		base_cart.on_rightclick(self, clicker)
	end
end

minetest.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= "is_vehicles:fert" then return end
	local self = open[player:get_player_name()]
	if fields.toggle and self and self.object and self.object:get_pos() then
		self.spreading = not self.spreading
		show_formspec(self, player:get_player_name())
		return true
	end
end)

minetest.register_entity("is_vehicles:fertilizer_cart", fert)

is_vehicles.register_cart_item(
	"is_vehicles:fertilizer_cart",
	S("Fertilizer Wagon") .. "\n" .. S("(refills on the tank rail, spreads fertilizer along the track)"),
	"is_vehicles_fertilizer_cart_item.png",
	"is_vehicles:fertilizer_cart"
)

-------------------------------------------------------------------------------
-- TANK RAIL (placeholder supply rail)
-------------------------------------------------------------------------------

carts:register_rail("is_vehicles:tank_rail", {
	description = S("Tank Rail") .. "\n" .. S("(refills fertilizer and fuel wagons that pass over it)"),
	tiles = {
		"is_vehicles_tank_rail_straight.png",
		"is_vehicles_tank_rail_curved.png",
		"is_vehicles_tank_rail_t.png",
		"is_vehicles_tank_rail_crossing.png",
	},
	inventory_image = "is_vehicles_tank_rail_straight.png",
	wield_image = "is_vehicles_tank_rail_straight.png",
	groups = carts:get_rail_groups(),
}, {
	acceleration = 0,
	on_step = function(obj, dtime)
		if not obj then return end
		-- Fertilizer wagon: infinite placeholder supply.
		if obj.fertilizer ~= nil and obj.tank_max then
			obj.fertilizer = math.min(obj.tank_max, (obj.fertilizer or 0) + 25 * dtime)
		end
		-- Multi-fuel wagon: top up its fuel item buffer is handled elsewhere;
		-- here we top up a raw fuel reserve if present.
		if obj.fuel_reserve and obj.fuel_reserve_max then
			obj.fuel_reserve = math.min(obj.fuel_reserve_max, (obj.fuel_reserve or 0) + 10 * dtime)
		end
	end,
})
