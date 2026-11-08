-- =========================================================================
-- is_space/travel.lua
-- Launch sequence, form handling, destination bookkeeping, gravity and the
-- (simulated) vacuum hazard on the placeholder station.
-- =========================================================================

local S = is_space.S

local function msg(player, text)
	minetest.chat_send_player(player:get_player_name(), S("[is_space] ") .. text)
end

local function destination_id_from_label(label)
	for _, d in ipairs(is_space.destinations) do
		if d.name == label or d.id == label then return d.id end
	end
	return nil
end

function is_space.find_rocket(console_pos)
	return minetest.find_node_near(console_pos, 8, {"is_space:rocket"}, true)
end

-- Validation ---------------------------------------------------------------
-- Returns ok, error message.
function is_space.check_launch(rocket_pos)
	local below = minetest.get_node({x = rocket_pos.x, y = rocket_pos.y - 1, z = rocket_pos.z})
	if below.name ~= "is_space:launch_pad" then
		return false, S("The rocket must stand on a launch pad.")
	end

	local meta = minetest.get_meta(rocket_pos)
	if meta:get_int("launching") == 1 then
		return false, S("This rocket is already launching.")
	end

	local st = is_space.rocket_status(rocket_pos)
	if not st.fuel_ok then
		return false, S("No fuel. Insert a fuel canister (kerosene or diesel works too).")
	end
	if not st.guidance_ok then
		return false, S("Guidance chip missing in the rocket.")
	end
	if not st.energy_ok then
		return false, S("Not enough power. Connect the rocket to the power grid (") ..
			is_space.LAUNCH_ENERGY .. " EU)."
	end
	return true
end

-- Consume fuel, chip and power. Must only be called after check_launch().
local function consume_resources(rocket_pos)
	local meta = minetest.get_meta(rocket_pos)
	local inv = meta:get_inventory()

	local fuel = inv:get_stack("fuel", 1)
	fuel:take_item(1)
	inv:set_stack("fuel", 1, fuel)

	if is_space.chip_item then
		local guide = inv:get_stack("guidance", 1)
		guide:take_item(1)
		inv:set_stack("guidance", 1, guide)
	end

	meta:set_int("energy", math.max(0, meta:get_int("energy") - is_space.LAUNCH_ENERGY))
	meta:set_string("infotext", S("Launch vehicle") .. "\n" .. S("Status") .. ": "
		.. S("countdown"))
	is_space.rocket_formspec(rocket_pos)
end

-- Launch -------------------------------------------------------------------
function is_space.launch(player, rocket_pos, dest_id)
	local ok, err = is_space.check_launch(rocket_pos)
	if not ok then
		msg(player, err)
		return false
	end

	local name = player:get_player_name()
	local meta = minetest.get_meta(rocket_pos)
	consume_resources(rocket_pos)
	meta:set_int("launching", 1)

	local remaining = is_space.COUNTDOWN
	local function step()
		local p = minetest.get_player_by_name(name)
		if not p then
			meta:set_int("launching", 0)
			return
		end
		if remaining > 0 then
			msg(p, string.format(S("T-minus %d"), remaining))
			minetest.sound_play("default_dig_metal", {to_player = name, gain = 0.35})
			remaining = remaining - 1
			minetest.after(1.0, step)
			return
		end
		minetest.sound_play("default_break_glass", {to_player = name, gain = 0.3})
		meta:set_int("launching", 0)
		meta:set_string("infotext", is_space.rocket_infotext(rocket_pos))
		is_space.travel_to_station(p, dest_id)
	end

	msg(player, S("Ignition sequence started. Destination: ")
		.. is_space.destination_name(dest_id))
	step()
	return true
end

-- Forms --------------------------------------------------------------------
minetest.register_on_player_receive_fields(function(player, formname, fields)
	if formname == "is_space:rocket" then
		if fields.aussteigen then is_space.aufstehen(player) end
		return
	end

	if formname == "is_space:dock" then
		if fields.return_home then
			is_space.return_to_earth(player)
		end
		return
	end

	if formname ~= "is_space:console" then return end

	if fields.return_home then
		is_space.return_to_earth(player)
		return
	end

	local pos = minetest.string_to_pos(fields.pos or "")
	if not pos then return end
	local meta = minetest.get_meta(pos)

	if fields.target then
		local id = destination_id_from_label(fields.target)
		if id then meta:set_string("destination", id) end
		-- Selecting a dropdown entry closes the form; reopen it with the new
		-- selection and refreshed status.
		minetest.show_formspec(player:get_player_name(), "is_space:console",
			is_space.console_formspec(pos))
		return
	end

	if fields.launch then
		local rocket = is_space.find_rocket(pos)
		if not rocket then
			msg(player, S("No rocket detected within 8 nodes."))
			return
		end
		local dest = meta:get_string("destination")
		if dest == "" then dest = is_space.default_destination end
		is_space.launch(player, rocket, dest)
		minetest.close_formspec(player:get_player_name(), "is_space:console")
	end
end)

-- Survival on the station --------------------------------------------------
-- Vacuum is simulated here because is_gas treats open air as breathable and
-- kills everyone in a sealed 0 bar room regardless of equipment. A suited
-- player is safe; without a suit the player loses 1 HP per second.
local hazard_timer = 0
local warn_timer = {}

minetest.register_globalstep(function(dtime)
	hazard_timer = hazard_timer + dtime
	if hazard_timer < 1.0 then return end
	hazard_timer = 0

	local G = is_space.gas()
	for _, player in ipairs(minetest.get_connected_players()) do
		local meta = player:get_meta()
		local name = player:get_player_name()

		if meta:get_string("is_space:in_space") == "1" then
			local pos = player:get_pos()
			if not pos or pos.y < is_space.STATION_POS.y - 200 then
				-- Player left the station area without using the ferry.
				meta:set_string("is_space:in_space", "")
				is_space.restore_physics(player)
				is_space.remove_hud(player)
			else
				local dest = meta:get_string("is_space:destination")
				is_space.set_space_physics(player, is_space.destination_gravity(dest))
				if not is_space.hud_ids[name] then is_space.update_hud(player) end

				if not is_space.suit_protects(player) then
					if is_space.suit_available() then
						local hp = player:get_hp()
						if hp > 0 then
							player:set_hp(hp - 1)
						end
					end
					warn_timer[name] = (warn_timer[name] or 0) + 1
					if warn_timer[name] >= 15 then
						warn_timer[name] = 0
						msg(player, S("Vacuum: put on a complete space suit with a filled oxygen tank."))
					end
				else
					warn_timer[name] = 0
				end

				if G and G.get_pressure then
					local ok, p = pcall(G.get_pressure, pos)
					if ok and type(p) == "number" and p > 0.01 then
						msg(player, S("Warning: a pressurised room was detected here. Vacuum simulation paused."))
					end
				end
			end
		else
			warn_timer[name] = nil
		end
	end
end)

-- Restore state after login / respawn --------------------------------------
minetest.register_on_joinplayer(function(player)
	local meta = player:get_meta()
	if meta:get_string("is_space:in_space") == "1" then
		local dest = meta:get_string("is_space:destination")
		is_space.set_space_physics(player, is_space.destination_gravity(dest))
		is_space.update_hud(player)
		msg(player, S("Still docked at the orbital station."))
	end
end)

minetest.register_on_dieplayer(function(player)
	is_space.remove_hud(player)
	player:get_meta():set_string("is_space:in_space", "")
	is_space.restore_physics(player)
end)
