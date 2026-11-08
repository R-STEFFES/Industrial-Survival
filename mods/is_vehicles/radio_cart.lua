-- is_vehicles/radio_cart.lua
-- RADIO WAGON: like a car radio. Plays one of several self-made music
-- "stations" to everyone nearby. Station / volume / off via (sneak) right-click.
-- Normal right-click still enters the wagon.

local S = is_vehicles.S
local base_cart = is_vehicles.base_cart

local STATIONS = {
	[1] = {name = "is_vehicles_radio_station1.ogg", label = S("Station 1 - Arpeggio")},
	[2] = {name = "is_vehicles_radio_station2.ogg", label = S("Station 2 - Minor")},
	[3] = {name = "is_vehicles_radio_station3.ogg", label = S("Station 3 - Blues")},
}

local radio = is_vehicles.new_cart_clone("is_carts_radio_cart.png")

radio.station = 0      -- 0 = off
radio.volume = 0.7

function radio:get_staticdata()
	return is_vehicles.save_state(self, {station = self.station, volume = self.volume})
end

function radio:start_sound()
	if self.sound_handle then
		minetest.sound_stop(self.sound_handle)
		self.sound_handle = nil
	end
	local st = STATIONS[self.station or 0]
	if not st or not self.object then return end
	self.sound_handle = minetest.sound_play(st.name, {
		object = self.object,
		gain = self.volume or 0.7,
		loop = true,
	})
end

function radio:on_activate(staticdata, dtime_s)
	base_cart.on_activate(self, staticdata, dtime_s)
	is_vehicles.load_state(self, staticdata, {station = 0, volume = 0.7})
	minetest.after(0.5, function()
		if self.object and self.object:get_pos() then
			self:start_sound()
		end
	end)
end

function radio:on_step(dtime)
	base_cart.on_step(self, dtime)
end

local open = {}

local function show_formspec(self, player_name)
	open[player_name] = self
	local fs = "size[7,5]" ..
		"label[0.4,0.3;" .. S("Radio Wagon") .. "]" ..
		"label[0.4,0.9;" .. S("Now playing: ") ..
			(self.station ~= 0 and STATIONS[self.station].label or S("off")) .. "]" ..
		"label[0.4,1.4;" .. S("Volume: ") .. math.floor((self.volume or 0.7) * 100) .. "%]" ..
		"button[0.4,2.0;3,0.8;st1;" .. STATIONS[1].label .. "]" ..
		"button[3.6,2.0;3,0.8;st2;" .. STATIONS[2].label .. "]" ..
		"button[0.4,3.0;3,0.8;st3;" .. STATIONS[3].label .. "]" ..
		"button[3.6,3.0;3,0.8;off;" .. S("Turn off") .. "]" ..
		"button[0.4,4.0;3,0.8;volup;" .. S("Volume +") .. "]" ..
		"button[3.6,4.0;3,0.8;voldown;" .. S("Volume -") .. "]"
	minetest.show_formspec(player_name, "is_vehicles:radio", fs)
end

function radio:on_rightclick(clicker)
	if not clicker or not clicker:is_player() then return end
	if clicker:get_player_control().sneak then
		show_formspec(self, clicker:get_player_name())
	else
		base_cart.on_rightclick(self, clicker)
	end
end

minetest.register_on_player_receive_fields(function(player, formname, fields)
	if formname ~= "is_vehicles:radio" then return end
	local self = open[player:get_player_name()]
	if not (self and self.object and self.object:get_pos()) then return end

	local changed = false
	if fields.st1 then self.station = 1; changed = true end
	if fields.st2 then self.station = 2; changed = true end
	if fields.st3 then self.station = 3; changed = true end
	if fields.off then self.station = 0; changed = true end
	if fields.volup then self.volume = math.min(1.0, (self.volume or 0.7) + 0.1); changed = true end
	if fields.voldown then self.volume = math.max(0.0, (self.volume or 0.7) - 0.1); changed = true end

	if changed then
		self:start_sound()
		show_formspec(self, player:get_player_name())
		return true
	end
end)

minetest.register_entity("is_vehicles:radio_cart", radio)

is_vehicles.register_cart_item(
	"is_vehicles:radio_cart",
	S("Radio Wagon") .. "\n" .. S("(sneak+click to pick a station / adjust the volume)"),
	"is_carts_radio_cart_item.png",
	"is_vehicles:radio_cart"
)
