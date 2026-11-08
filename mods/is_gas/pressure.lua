-- =========================================================================
-- is_gas/pressure.lua  --  task 3: pressure survival rules
-- =========================================================================
-- Rules (per design brief):
--   * above 1.2 bar: a player dies, unless carrying a pressure regulator
--   * at or below 0.7 bar (and above 0): slow damage sets in
--   * at 0 bar: the player dies after 5 seconds
-- A hull breach (wall removed / airlock opened) vents the room immediately and
-- kills NPCs, plants and unprotected players -> handled in atmosphere.lua.
-- The player also has a personal oxygen value stored in meta as
-- "survival_oxygen" (0..20) for the HUD/hints of other mods.
-- =========================================================================

local S = minetest.get_translator("is_gas")

local OXY_RATE_REGEN  = 2      -- survival_oxygen per second when breathable
local OXY_RATE_DRAIN  = 1      -- survival_oxygen per second when not breathable

local tick = 0

minetest.register_globalstep(function(dtime)
	tick = tick + dtime
	if tick < 1.0 then return end
	local steps = math.floor(tick)          -- usually 1
	tick = tick - steps

	for _, player in ipairs(minetest.get_connected_players()) do
		local name = player:get_player_name()
		local meta = player:get_meta()
		local pos = player:get_pos()
		if pos then

		local key = is_gas.get_room_at(pos)
		local P, breathable
		if key then
			local r = is_gas.rooms[key]
			P = is_gas.room_pressure(r)
			breathable = is_gas.breathable(pos)
		else
			P = 1.0               -- outdoor ambient
			breathable = true
		end

		-- ---- personal oxygen -------------------------------------------
		local oxygen = meta:get_int("survival_oxygen")
		if not meta:contains("survival_oxygen") then oxygen = is_gas.OXYGEN_MAX end
		if breathable then
			oxygen = math.min(is_gas.OXYGEN_MAX, oxygen + OXY_RATE_REGEN * steps)
		else
			oxygen = math.max(0, oxygen - OXY_RATE_DRAIN * steps)
		end
		meta:set_int("survival_oxygen", oxygen)
		-- mirror into the engine breath value so the is_gui oxygen bar reacts
		player:set_breath(math.min(10, math.max(0, math.floor(oxygen / 2))))

		if oxygen <= 0 and player:get_hp() > 0 then
			player:set_hp(player:get_hp() - 2 * steps)
		end

		-- ---- pressure rules --------------------------------------------
		local hp = player:get_hp()
		if key then
			-- overpressure
			if P > is_gas.HIGH_PRESSURE_KILL and not is_gas.has_regulator(player) then
				if steps >= 1 then
					player:set_hp(0)
					minetest.chat_send_player(name,
						S("[is_gas] Overpressure! You needed a pressure regulator."))
				end
			-- vacuum
			elseif P <= 0.01 then
				local vt = meta:get_int("is_gas_vacuum_time") + steps
				meta:set_int("is_gas_vacuum_time", vt)
				if vt >= is_gas.VACUUM_DEATH_TIME and hp > 0 then
					player:set_hp(0)
					minetest.chat_send_player(name, S("[is_gas] Vacuum! You suffocated."))
				end
			-- slow low-pressure damage
			elseif P <= is_gas.LOW_PRESSURE_DAMAGE then
				meta:set_int("is_gas_vacuum_time", 0)
				if hp > 0 then player:set_hp(hp - 2 * steps) end
			else
				meta:set_int("is_gas_vacuum_time", 0)
			end
		else
			meta:set_int("is_gas_vacuum_time", 0)
		end

		-- ---- expose pressure to other mods' HUDs -----------------------
		meta:set_int("survival_pressure", math.floor(P * 100))

		end
	end
end)
