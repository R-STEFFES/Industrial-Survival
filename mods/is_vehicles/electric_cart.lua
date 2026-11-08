-- is_vehicles/electric_cart.lua
-- ELECTRIC MOTOR CART: a self-propelled vehicle that runs on electricity,
-- either drawn from an electrified rail (carts:powerrail) or from its own
-- on-board accumulator. This is deliberately a different vehicle from the
-- battery wagon (which only stores/transfers energy and cannot drive itself).

local S = is_vehicles.S
local base_cart = is_vehicles.base_cart

local CAP = 2500            -- on-board accumulator (EU)
local RAIL_RECHARGE = 300   -- EU/s while sitting on a powered rail
local CONSUME = 80          -- EU/s while accelerating
local IDLE_CONSUME = 15     -- EU/s while driver is aboard but not accelerating

local electric = is_vehicles.new_cart_clone("is_vehicles_electric_cart.png")

electric.capacity = CAP
electric.charge = 0

function electric:get_staticdata()
	return is_vehicles.save_state(self, {charge = self.charge})
end

function electric:on_activate(staticdata, dtime_s)
	base_cart.on_activate(self, staticdata, dtime_s)
	is_vehicles.load_state(self, staticdata, {charge = 0, capacity = CAP})
	self.charge = math.max(0, math.min(CAP, self.charge or 0))
end

function electric:on_step(dtime)
	base_cart.on_step(self, dtime)

	local pos = self.object:get_pos()
	local on_power = (is_vehicles.rail_node_name(pos) == "carts:powerrail")

	self.charge = self.charge or 0

	-- Recharge from the electrified rail, and top up from an adjacent battery
	-- block if one is wired next to the track.
	if on_power then
		self.charge = math.min(CAP, self.charge + RAIL_RECHARGE * dtime)
		if self.charge < CAP then
			local got = is_vehicles.draw_adjacent_battery(pos, math.min(CAP - self.charge, 200 * dtime))
			if got > 0 then self.charge = math.min(CAP, self.charge + got) end
		end
	end

	-- Consume energy and drive.
	local has_energy = on_power or (self.charge > 0)
	if not has_energy then return end

	local accelerating, driven = is_vehicles.driver_physics(self, dtime, 7.0, carts.speed_max or 7)
	if driven then
		local use = accelerating and CONSUME or IDLE_CONSUME
		if not on_power then
			self.charge = math.max(0, self.charge - use * dtime)
		end
	end
end

local open = {}

local function show_formspec(self, player_name)
	open[player_name] = self
	local pct = math.floor(((self.charge or 0) / CAP) * 100)
	local fs = "size[8,4]" ..
		"label[0.5,0.3;" .. S("Electric Motor Cart") .. "]" ..
		"label[0.5,1.0;" .. S("Accumulator: ") .. math.floor(self.charge or 0) .. " / " .. CAP .. " EU (" .. pct .. "%)]" ..
		"label[0.5,1.6;" .. S("W = drive forward, S = brake.") .. "]" ..
		"label[0.5,2.2;" .. S("On a powered rail the cart recharges automatically.") .. "]"
	minetest.show_formspec(player_name, "is_vehicles:electric", fs)
end

function electric:on_rightclick(clicker)
	if not clicker or not clicker:is_player() then return end
	if clicker:get_player_control().sneak then
		show_formspec(self, clicker:get_player_name())
	else
		base_cart.on_rightclick(self, clicker)
	end
end

minetest.register_entity("is_vehicles:electric_cart", electric)

is_vehicles.register_cart_item(
	"is_vehicles:electric_cart",
	S("Electric Motor Cart") .. "\n" .. S("(runs on electricity from the powered rail or its accumulator)"),
	"is_vehicles_electric_cart_item.png",
	"is_vehicles:electric_cart"
)
