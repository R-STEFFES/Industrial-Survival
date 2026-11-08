-- =========================================================================
-- is_space/nodes.lua
-- Blocks and items: launch pad, rocket, control console, docking ring and
-- the station structure parts.
-- =========================================================================

local S = is_space.S

-- -------------------------------------------------------------------------
-- 1. LAUNCH PAD
-- -------------------------------------------------------------------------
minetest.register_node("is_space:launch_pad", {
	description = S("Launch Pad"),
	tiles = {
		"is_space_pad_top.png",
		"is_space_hull.png",
		"is_space_pad_side.png",
		"is_space_pad_side.png",
		"is_space_pad_side.png",
		"is_space_pad_side.png",
	},
	groups = {cracky = 2, stone = 1},
	sounds = default.node_sound_stone_defaults(),
	is_ground_content = false,
})

-- -------------------------------------------------------------------------
-- 2. ROCKET
-- -------------------------------------------------------------------------
function is_space.rocket_status(pos)
	local meta = minetest.get_meta(pos)
	local inv = meta:get_inventory()
	local energy = meta:get_int("energy")
	local fuel = inv:get_stack("fuel", 1)
	local guide = inv:get_stack("guidance", 1)
	local fuel_ok = is_space.fuel_values[fuel:get_name()] ~= nil and fuel:get_count() > 0
	local guide_ok = (not is_space.chip_item) or guide:get_name() == is_space.chip_item
	return {
		energy = energy,
		energy_ok = energy >= is_space.LAUNCH_ENERGY,
		fuel_ok = fuel_ok,
		fuel_name = fuel_ok and fuel:get_name() or "",
		guidance_ok = guide_ok,
		ready = energy >= is_space.LAUNCH_ENERGY and fuel_ok and guide_ok,
	}
end

function is_space.rocket_infotext(pos)
	local st = is_space.rocket_status(pos)
	local state = st.ready and S("ready for launch") or S("not ready")
	return S("Launch vehicle") .. "\n" .. S("Status") .. ": " .. state
		.. "\n" .. S("Energy") .. ": " .. st.energy .. " / " .. is_space.ROCKET_MAX_ENERGY .. " EU"
end

function is_space.rocket_formspec(pos)
	local meta = minetest.get_meta(pos)
	local st = is_space.rocket_status(pos)
	local fs = "formspec_version[4]size[8,7.5]"
	fs = fs .. "label[0.4,0.5;" .. S("LAUNCH VEHICLE") .. "]"
	fs = fs .. "label[0.4,1.1;" .. S("Fuel (canister)") .. "]"
	fs = fs .. "list[context;fuel;0.4,1.4;1,1;]"
	fs = fs .. "label[2.4,1.1;" .. S("Guidance chip") .. "]"
	fs = fs .. "list[context;guidance;2.4,1.4;1,1;]"
	fs = fs .. "label[0.4,2.9;" .. S("Energy") .. ": " .. st.energy
		.. " / " .. is_space.ROCKET_MAX_ENERGY .. " EU]"
	fs = fs .. "box[0.4,3.2;4,0.35;#333333]"
	local w = 4 * math.min(1, st.energy / is_space.ROCKET_MAX_ENERGY)
	fs = fs .. "box[0.4,3.2;" .. string.format("%.2f", w) .. ",0.35;#59c3a0]"
	fs = fs .. "label[0.4,4.0;" .. S("Fuel") .. ": "
		.. (st.fuel_ok and S("OK") or S("missing")) .. "]"
	fs = fs .. "label[0.4,4.5;" .. S("Guidance") .. ": "
		.. (st.guidance_ok and S("OK") or S("missing")) .. "]"
	fs = fs .. "label[0.4,5.0;" .. S("Power") .. ": "
		.. (st.energy_ok and S("OK") or (S("needs ") .. is_space.LAUNCH_ENERGY .. " EU")) .. "]"
	fs = fs .. "label[0.4,5.8;" .. S("Use the control console to select a destination.") .. "]"
	fs = fs .. "button_exit[5.6,4.4;2.0,0.7;aussteigen;" .. S("Get out") .. "]"
	fs = fs .. "list[current_player;main;0,6.0;8,1;]"
	fs = fs .. "listring[context;fuel]"
	fs = fs .. "listring[current_player;main]"
	meta:set_string("formspec", fs)
	return fs
end

-- ---------------------------------------------------------------------------
-- 2b. EINSTEIGEN IN DIE RAKETE (Vorgabe Raphael, 08.11.2026)
-- ---------------------------------------------------------------------------
-- Luanti kennt keine Sitzpose; wie im Mobiliar-Modul wird ein unsichtbarer
-- Anker gesetzt und der Spieler daran gehängt. Rechtsklick setzt hinein und
-- oeffnet das Cockpit, Schleichen + Rechtsklick steigt wieder aus.
is_space.rocket_seats = {}

local ROCKET_SEAT = "is_space:rocket_seat"

minetest.register_entity(ROCKET_SEAT, {
	initial_properties = {
		visual = "sprite",
		textures = {"blank.png"},
		visual_size = {x = 0.0, y = 0.0},
		physical = false,
		collide_with_objects = false,
		pointable = false,
		collisionbox = {0, 0, 0, 0, 0, 0},
		static_save = false,
		automatic_rotate = 0,
		hp_max = 1,
	},
	on_rightclick = function(self, clicker)
		if clicker and clicker:is_player() then is_space.aufstehen(clicker) end
	end,
	on_punch = function(self, puncher)
		if puncher and puncher:is_player() then is_space.aufstehen(puncher) end
	end,
})

function is_space.sitzt(player)
	return is_space.rocket_seats[player:get_player_name()] ~= nil
end

function is_space.hinsetzen(player, pos)
	local name = player:get_player_name()
	if is_space.rocket_seats[name] then return end
	local seat = minetest.add_entity(
		{x = pos.x + 0.5, y = pos.y + 0.5, z = pos.z + 0.5}, ROCKET_SEAT)
	if seat then
		player:set_attach(seat, "", {x = 0, y = 6, z = 0}, {x = 0, y = 0, z = 0})
		is_space.rocket_seats[name] = seat
		minetest.chat_send_player(name, S("You climb into the launch vehicle. Sneak + right-click to get out."))
	end
end

function is_space.aufstehen(player)
	local name = player:get_player_name()
	local seat = is_space.rocket_seats[name]
	if not seat then return end
	if seat then seat:remove() end
	is_space.rocket_seats[name] = nil
	player:set_detach()
end

minetest.register_node("is_space:rocket", {
	description = S("Launch Vehicle (Rocket)"),
	drawtype = "nodebox",
	node_box = {
		type = "fixed",
		fixed = {{-0.35, -0.5, -0.35, 0.35, 0.5, 0.35}},
	},
	collisionbox = {-0.35, -0.5, -0.35, 0.35, 0.5, 0.35},
	selectionbox = {-0.35, -0.5, -0.35, 0.35, 0.5, 0.35},
	tiles = {
		"is_space_rocket_top.png",
		"is_space_rocket_bottom.png",
		"is_space_rocket_side.png",
		"is_space_rocket_side.png",
		"is_space_rocket_side.png",
		"is_space_rocket_side.png",
	},
	groups = {cracky = 2, technic_machine = 1, machine_item = 1},
	sounds = default.node_sound_metal_defaults(),
	is_ground_content = false,
	is_energy_consumer = true,

	on_construct = function(pos)
		local meta = minetest.get_meta(pos)
		local inv = meta:get_inventory()
		inv:set_size("fuel", 1)
		inv:set_size("guidance", 1)
		meta:set_int("energy", 0)
		meta:set_int("max_energy", is_space.ROCKET_MAX_ENERGY)
		meta:set_int("energy_usage", 0)
		meta:set_string("infotext", is_space.rocket_infotext(pos))
		is_space.rocket_formspec(pos)
	end,

	on_right_click = function(pos, node, clicker)
		if not clicker or not clicker:is_player() then return end
		local name = clicker:get_player_name()
		local control = clicker:get_player_control()
		-- Schleichen + Rechtsklick steigt aus, sonst einsteigen und Cockpit
		if is_space.sitzt(clicker) and control and control.sneak then
			is_space.aufstehen(clicker)
			return
		end
		if not is_space.sitzt(clicker) then
			is_space.hinsetzen(clicker, pos)
		end
		minetest.show_formspec(name, "is_space:rocket", is_space.rocket_formspec(pos))
	end,

	allow_metadata_inventory_put = function(pos, listname, index, stack, player)
		if listname == "fuel" then
			if is_space.fuel_values[stack:get_name()] then return stack:get_count() end
			return 0
		elseif listname == "guidance" then
			if is_space.chip_item and stack:get_name() == is_space.chip_item then
				return stack:get_count()
			end
			return 0
		end
		return 0
	end,

	allow_metadata_inventory_take = function(pos, listname, index, stack, player)
		return stack:get_count()
	end,

	on_metadata_inventory_put = function(pos)
		local meta = minetest.get_meta(pos)
		meta:set_string("infotext", is_space.rocket_infotext(pos))
	end,

	on_metadata_inventory_take = function(pos)
		local meta = minetest.get_meta(pos)
		meta:set_string("infotext", is_space.rocket_infotext(pos))
	end,

	on_timer = function(pos)
		local meta = minetest.get_meta(pos)
		meta:set_string("infotext", is_space.rocket_infotext(pos))
		return false
	end,
})

-- -------------------------------------------------------------------------
-- 3. CONTROL CONSOLE
-- -------------------------------------------------------------------------
function is_space.console_formspec(pos)
	local at_station = pos.y > is_space.STATION_POS.y - 200
	-- The node position travels with the formspec so the submit handler can
	-- find the right console. It must come after the version header.
	local fs = "formspec_version[4]"
		.. "field[0,0;0.1,0.1;pos;;" .. minetest.pos_to_string(pos) .. "]"
		.. "size[9,8.2]"

	if at_station then
		fs = fs .. "label[0.4,0.5;" .. S("STATION FLIGHT CONTROL") .. "]"
		fs = fs .. "label[0.4,1.2;" .. S("Docked at the orbital station prototype.") .. "]"
		fs = fs .. "label[0.4,1.7;" .. S("Return flight to the launch site on Earth.") .. "]"
		fs = fs .. "button_exit[0.4,2.6;6,1;return_home;" .. S("Return to Earth") .. "]"
		fs = fs .. "label[0.4,4.2;" .. S("Note: all targets share this one station.") .. "]"
		fs = fs .. "label[0.4,4.7;" .. S("Separate worlds per body are engine-level.") .. "]"
		return fs
	end

	local rocket = minetest.find_node_near(pos, 8, {"is_space:rocket"}, true)
	fs = fs .. "label[0.4,0.5;" .. S("LAUNCH CONTROL") .. "]"

	if not rocket then
		fs = fs .. "label[0.4,1.2;" .. S("No rocket detected within 8 nodes.") .. "]"
		fs = fs .. "label[0.4,1.7;" .. S("Place a rocket on a launch pad next to this console.") .. "]"
		fs = fs .. "button_exit[0.4,3.0;3,1;close;" .. S("Close") .. "]"
		return fs
	end

	-- Destination dropdown
	local current = minetest.get_meta(pos):get_string("destination")
	if current == "" then current = is_space.default_destination end
	local names = {}
	local sel = 1
	for i, d in ipairs(is_space.destinations) do
		names[#names + 1] = d.name
		if d.id == current then sel = i end
	end

	fs = fs .. "label[0.4,1.2;" .. S("Destination") .. "]"
	fs = fs .. "dropdown[0.4,1.5;5.5,0.8;target;" .. sel .. ";" ..
		table.concat(names, ",") .. "]"

	-- Rocket status
	local st = is_space.rocket_status(rocket)
	fs = fs .. "label[0.4,2.7;" .. S("Rocket status") .. "]"
	fs = fs .. "label[0.4,3.2;" .. S("Fuel") .. ": "
		.. (st.fuel_ok and S("OK") or S("missing")) .. "]"
	fs = fs .. "label[0.4,3.7;" .. S("Guidance") .. ": "
		.. (st.guidance_ok and S("OK") or S("missing")) .. "]"
	fs = fs .. "label[0.4,4.2;" .. S("Energy") .. ": " .. st.energy
		.. " / " .. is_space.LAUNCH_ENERGY .. " EU]"

	fs = fs .. "button[0.4,5.0;5.5,1.1;launch;" .. S("START COUNTDOWN") .. "]"
	fs = fs .. "label[0.4,6.5;" .. S("Fuel: 1 canister. Guidance: 1 chip. Power: 4000 EU.") .. "]"
	fs = fs .. "label[0.4,7.0;" .. S("All targets currently arrive at the same station.") .. "]"
	fs = fs .. "button_exit[6.4,5.0;2,1.1;close;" .. S("Close") .. "]"
	return fs
end

minetest.register_node("is_space:control_console", {
	description = S("Flight Control Console"),
	tiles = {
		"is_space_console_top.png",
		"is_space_hull.png",
		"is_space_console_front.png",
		"is_space_console_front.png",
		"is_space_console_front.png",
		"is_space_console_front.png",
	},
	groups = {cracky = 2, technic_machine = 1, machine_item = 1},
	sounds = default.node_sound_metal_defaults(),
	is_ground_content = false,

	on_construct = function(pos)
		local meta = minetest.get_meta(pos)
		meta:set_string("infotext", S("Flight control console"))
		meta:set_string("destination", is_space.default_destination)
	end,

	on_right_click = function(pos, node, clicker)
		if not clicker or not clicker:is_player() then return end
		local name = clicker:get_player_name()
		local fs = is_space.console_formspec(pos)
		minetest.show_formspec(name, "is_space:console", fs)
	end,
})

-- -------------------------------------------------------------------------
-- 4. DOCKING RING
-- -------------------------------------------------------------------------
minetest.register_node("is_space:docking_ring", {
	description = S("Docking Ring"),
	drawtype = "nodebox",
	node_box = {
		type = "fixed",
		fixed = {
			{-0.5, -0.5, -0.5, 0.5, -0.4, 0.5},
			{-0.5, -0.5, -0.5, -0.35, 0.1, 0.5},
			{0.35, -0.5, -0.5, 0.5, 0.1, 0.5},
			{-0.5, -0.5, -0.5, 0.5, 0.1, -0.35},
			{-0.5, -0.5, 0.35, 0.5, 0.1, 0.5},
		},
	},
	collisionbox = {-0.5, -0.5, -0.5, 0.5, -0.1, 0.5},
	selectionbox = {-0.5, -0.5, -0.5, 0.5, 0.1, 0.5},
	tiles = {"is_space_docking_ring.png"},
	groups = {cracky = 2, technic_machine = 1},
	sounds = default.node_sound_metal_defaults(),
	is_ground_content = false,
	light_source = 6,

	on_construct = function(pos)
		minetest.get_meta(pos):set_string("infotext", S("Docking ring - return ferry"))
	end,

	on_right_click = function(pos, node, clicker)
		if not clicker or not clicker:is_player() then return end
		local name = clicker:get_player_name()
		local meta = minetest.get_meta(pos)
		local dest = meta:get_string("destination")
		local fs = "formspec_version[4]size[8,5.5]"
		fs = fs .. "label[0.4,0.5;" .. S("DOCKING RING") .. "]"
		fs = fs .. "label[0.4,1.2;" .. S("Return ferry to the launch site on Earth.") .. "]"
		if dest ~= "" then
			fs = fs .. "label[0.4,1.7;" .. S("Station destination") .. ": "
				.. is_space.destination_name(dest) .. "]"
		end
		fs = fs .. "button_exit[0.4,2.6;5,1;return_home;" .. S("Board return ferry") .. "]"
		fs = fs .. "button_exit[0.4,3.8;5,1;close;" .. S("Stay on station") .. "]"
		minetest.show_formspec(name, "is_space:dock", fs)
	end,
})

-- -------------------------------------------------------------------------
-- 5. STATION STRUCTURE
-- -------------------------------------------------------------------------
minetest.register_node("is_space:station_hull", {
	description = S("Station Hull"),
	tiles = {"is_space_hull.png"},
	groups = {cracky = 2, stone = 1},
	sounds = default.node_sound_metal_defaults(),
	is_ground_content = false,
})

minetest.register_node("is_space:station_deck", {
	description = S("Station Deck"),
	tiles = {
		"is_space_hull_deck.png",
		"is_space_hull.png",
		"is_space_hull.png",
		"is_space_hull.png",
		"is_space_hull.png",
		"is_space_hull.png",
	},
	groups = {cracky = 2, stone = 1},
	sounds = default.node_sound_metal_defaults(),
	is_ground_content = false,
})

minetest.register_node("is_space:station_window", {
	description = S("Station Window"),
	drawtype = "glasslike",
	tiles = {"is_space_window.png"},
	paramtype = "light",
	sunlight_propagates = true,
	walkable = true,
	pointable = true,
	is_ground_content = false,
	groups = {cracky = 2, glass = 1, oddly_breakable_by_hand = 1},
	sounds = default.node_sound_glass_defaults(),
})

local airlock_def = {
	description = S("Airlock Door"),
	tiles = {"is_space_airlock.png"},
	groups = {cracky = 2},
	sounds = default.node_sound_metal_defaults(),
	is_ground_content = false,
	on_right_click = function(pos, node, clicker)
		if not clicker or not clicker:is_player() then return end
		local name = clicker:get_player_name()
		local is_open = node.name == "is_space:airlock_open"
		minetest.set_node(pos, {name = is_open and "is_space:airlock" or "is_space:airlock_open"})
		minetest.chat_send_player(name, is_open
			and S("[is_space] Airlock closed.")
			or S("[is_space] Airlock open."))
		minetest.sound_play("default_chest_close", {to_player = name, gain = 0.5})
	end,
}

local closed = table.copy(airlock_def)
closed.description = S("Airlock Door (closed)")
minetest.register_node("is_space:airlock", closed)

local opened = table.copy(airlock_def)
opened.description = S("Airlock Door (open)")
opened.walkable = false
opened.drawtype = "nodebox"
opened.node_box = {
	type = "fixed",
	fixed = {
		{-0.5, -0.5, -0.5, -0.4, 0.5, 0.5},
		{0.4, -0.5, -0.5, 0.5, 0.5, 0.5},
	},
}
opened.selectionbox = opened.node_box
opened.collisionbox = {-0.5, -0.5, -0.5, 0.5, 0.5, 0.5}
opened.groups = {cracky = 2, not_in_creative_inventory = 1}
minetest.register_node("is_space:airlock_open", opened)

minetest.register_node("is_space:station_lamp", {
	description = S("Station Lamp"),
	tiles = {"is_space_lamp.png"},
	groups = {cracky = 2, stone = 1},
	sounds = default.node_sound_glass_defaults(),
	is_ground_content = false,
	light_source = 14,
})

minetest.register_node("is_space:beacon", {
	description = S("Station Beacon"),
	tiles = {"is_space_beacon.png"},
	groups = {cracky = 2, stone = 1},
	sounds = default.node_sound_metal_defaults(),
	is_ground_content = false,
	light_source = 11,
})

-- -------------------------------------------------------------------------
-- 6. ITEMS
-- -------------------------------------------------------------------------
minetest.register_craftitem("is_space:fuel_canister", {
	description = S("Rocket Fuel Canister"),
	inventory_image = "is_space_fuel_canister.png",
	stack_max = 8,
})
