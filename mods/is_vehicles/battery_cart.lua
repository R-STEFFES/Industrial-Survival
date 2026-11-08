-- is_vehicles/battery_cart.lua
-- BATTERY WAGON: a storage wagon that is CHARGED and DISCHARGED through the
-- existing powered rail (carts:powerrail). It has no engine of its own -
-- that is the electric motor cart (electric_cart.lua).

local S = is_vehicles.S
local base_cart = is_vehicles.base_cart

local CAP = 1200          -- stored energy (EU)
local CHARGE_RATE = 90    -- EU/s drawn from an electrified rail
local DISCHARGE_RATE = 70 -- EU/s pushed into an adjacent battery block

local battery = is_vehicles.new_cart_clone("is_carts_battery_cart.png")

battery.capacity = CAP
battery.charge = 0
battery.mode = "charge"   -- "charge" | "discharge"

function battery:get_staticdata()
	return is_vehicles.save_state(self, {charge = self.charge, mode = self.mode})
end

function battery:on_activate(staticdata, dtime_s)
	base_cart.on_activate(self, staticdata, dtime_s)
	is_vehicles.load_state(self, staticdata, {charge = 0, mode = "charge", capacity = CAP})
	self.charge = math.max(0, math.min(CAP, self.charge or 0))
end

function battery:on_step(dtime)
	base_cart.on_step(self, dtime)

	local pos = self.object:get_pos()
	if is_vehicles.rail_node_name(pos) ~= "carts:powerrail" then
		return
	end

	if self.mode == "discharge" then
		if self.charge and self.charge > 0 then
			local want = math.min(self.charge, DISCHARGE_RATE * dtime)
			local got = is_vehicles.charge_adjacent_battery(pos, want)
			if got > 0 then
				self.charge = math.max(0, self.charge - got)
			end
		end
	else
		self.charge = math.min(CAP, (self.charge or 0) + CHARGE_RATE * dtime)
	end
end

local open = {}

local function show_formspec(self, player_name)
	open[player_name] = self
	local pct = math.floor(((self.charge or 0) / CAP) * 100)
	local fs = "size[8,5]" ..
		"label[0.5,0.3;" .. S("Battery Wagon") .. "]" ..
		"label[0.5,1.0;" .. S("Stored energy: ") .. math.floor(self.charge or 0) .. " / " .. CAP .. " EU]" ..
		"label[0.5,1.4;" .. S("Charge level: ") .. pct .. "%]" ..
		"label[0.5,2.0;" .. S("Mode: ") .. (self.mode == "discharge" and S("DISCHARGE to rail") or S("CHARGE from rail")) .. "]" ..
		"button[0.5,2.5;4,0.9;toggle;" ..
			(self.mode == "discharge" and S("Switch to charging") or S("Switch to discharging")) .. "]" ..
		"label[0.5,3.8;" .. S("Place near the powered rail. In discharge mode the wagon") .. "]" ..
		"label[0.5,4.1;" .. S("feeds an adjacent Industrial Survival battery block.") .. "]"
	minetest.show_formspec(player_name, "is_vehicles:battery", fs)
end

function battery:on_rightclick(clicker)
	if not clicker or not clicker:is_player() then return end
	if clicker:get_player_control().sneak then
		show_formspec(self, clicker:get_player_name())
	else
		base_cart.on_rightclick(self, clicker)
	end
end

minetest.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= "is_vehicles:battery" then return end
	local self = open[player:get_player_name()]
	if fields.toggle and self and self.object and self.object:get_pos() then
		self.mode = (self.mode == "discharge") and "charge" or "discharge"
		show_formspec(self, player:get_player_name())
		return true
	end
end)

minetest.register_entity("is_vehicles:battery_cart", battery)

is_vehicles.register_cart_item(
	"is_vehicles:battery_cart",
	S("Battery Wagon") .. "\n" .. S("(charges over the powered rail, sneak+click to switch mode)"),
	"is_carts_battery_cart_item.png",
	"is_vehicles:battery_cart"
)
