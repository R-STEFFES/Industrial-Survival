-- =========================================================================
-- is_space/init.lua
-- Industrial Survival Space (STI)
--
-- Shared namespace, configuration, destination list and player helpers.
-- The actual content lives in:
--   nodes.lua    -- launch pad, rocket, console, docking ring, station parts
--   station.lua  -- placeholder station generation + teleport targets
--   travel.lua   -- countdown, launch, return flight, gravity, HUD
--   recipes.lua  -- crafting recipes
--
-- Engine limit (documented in README.md): a mod cannot create real separate
-- planet worlds. Luanti has one world per save; each planet world would need
-- its own map, which is engine/menu level, not mod level.
-- =========================================================================

is_space = {}

local S = minetest.get_translator("is_space")
is_space.S = S
is_space.modpath = minetest.get_modpath("is_space")

is_space.VERSION = "0.1.0"

-- The single placeholder station. It floats high above the normal world and is
-- reached only by teleport (rocket launch / return ferry).
is_space.STATION_POS = {x = 6000, y = 1500, z = 6000}
is_space.STATION_BUILD_VERSION = 1

-- Flight tuning ------------------------------------------------------------
is_space.COUNTDOWN = 5
is_space.LAUNCH_ENERGY = 4000      -- EU drawn from the rocket at ignition
is_space.ROCKET_MAX_ENERGY = 8000  -- rocket internal buffer (fed by cables)

-- Destination list ---------------------------------------------------------
-- gravity = relative surface gravity, used for the physics placeholder.
is_space.destinations = {
	{id = "mercury", name = S("Mercury"),      gravity = 0.38},
	{id = "venus",   name = S("Venus"),        gravity = 0.90},
	{id = "mars",    name = S("Mars"),         gravity = 0.38},
	{id = "jupiter", name = S("Jupiter"),      gravity = 2.53},
	{id = "saturn",  name = S("Saturn"),       gravity = 1.07},
	{id = "moon",    name = S("Earth's Moon"), gravity = 0.17},
}
is_space.default_destination = "moon"

function is_space.destination_by_id(id)
	for _, d in ipairs(is_space.destinations) do
		if d.id == id then return d end
	end
	return nil
end

function is_space.destination_name(id)
	local d = is_space.destination_by_id(id)
	return d and d.name or S("unknown")
end

function is_space.destination_gravity(id)
	local d = is_space.destination_by_id(id)
	return d and d.gravity or 0.3
end

-- Fuel ---------------------------------------------------------------------
-- Every entry is a full canister. is_industry canisters are accepted directly
-- so the rocket connects to the refinery chain without an extra step.
is_space.fuel_values = {
	["is_space:fuel_canister"] = 1,
}
if minetest.registered_items["is_industry:kerosene_canister"] then
	is_space.fuel_values["is_industry:kerosene_canister"] = 1
end
if minetest.registered_items["is_industry:diesel_canister"] then
	is_space.fuel_values["is_industry:diesel_canister"] = 1
end

-- Guidance chip. Only required when is_industry is present.
is_space.chip_item = minetest.registered_items["is_industry:chip"]
	and "is_industry:chip" or nil

-- Optional mod detection ---------------------------------------------------
function is_space.has_mod(name)
	return minetest.get_modpath(name) ~= nil
end

function is_space.gas()
	return is_space.has_mod("is_gas") and is_gas or nil
end

-- Suit protection ----------------------------------------------------------
-- is_suit reports protection only while its oxygen tank still has gas;
-- is_gas:spacesuit is the simpler fallback item.
function is_space.suit_available()
	return (type(is_suit) == "table" and is_suit.is_protected)
		or (type(is_gas) == "table" and is_gas.has_suit)
end

function is_space.suit_protects(player)
	if type(is_suit) == "table" and is_suit.is_protected then
		local ok, value = pcall(is_suit.is_protected, player)
		if ok and value then return true end
	end
	if type(is_gas) == "table" and is_gas.has_suit then
		local ok, value = pcall(is_gas.has_suit, player)
		if ok and value then return true end
	end
	return false
end

-- Physics ------------------------------------------------------------------
function is_space.set_space_physics(player, gravity)
	local g = tonumber(gravity) or 0.3
	if g < 0.05 then g = 0.05 end
	player:set_physics_override({gravity = g, jump = 1, speed = 1})
end

function is_space.restore_physics(player)
	player:set_physics_override({gravity = 1, jump = 1, speed = 1})
end

-- HUD ----------------------------------------------------------------------
is_space.hud_ids = {}

function is_space.remove_hud(player)
	local name = player:get_player_name()
	if is_space.hud_ids[name] then
		player:hud_remove(is_space.hud_ids[name])
		is_space.hud_ids[name] = nil
	end
end

function is_space.hud_text(player)
	local meta = player:get_meta()
	local dest_id = meta:get_string("is_space:destination")
	local dest = is_space.destination_by_id(dest_id)
	local gravity = dest and dest.gravity or 0.3

	-- Pressure is reported from is_gas when a sealed room is detected. The open
	-- station deck is not a room, so the simulated vacuum is shown instead.
	local pressure_text = S("open vacuum (simulated)")
	local G = is_space.gas()
	if G and G.get_pressure and G.get_room_at then
		local pos = player:get_pos()
		local ok, key = pcall(G.get_room_at, pos)
		if ok and key then
			local ok2, p = pcall(G.get_pressure, pos)
			if ok2 and type(p) == "number" then
				pressure_text = string.format("%.2f bar", p)
			end
		end
	end

	return string.format(
		"%s | %s: %s | %s: %.2f g | %s: %s | %s",
		S("ORBITAL STATION (prototype)"),
		S("Destination"), dest and dest.name or S("unknown"),
		S("Gravity"), gravity,
		S("Pressure"), pressure_text,
		S("WARNING: vacuum - wear a full space suit")
	)
end

function is_space.update_hud(player)
	local name = player:get_player_name()
	local text = is_space.hud_text(player)
	if is_space.hud_ids[name] then
		player:hud_change(is_space.hud_ids[name], "text", text)
	else
		is_space.hud_ids[name] = player:hud_add({
			type = "text",
			position = {x = 0.5, y = 0.02},
			alignment = {x = 0, y = 1},
			offset = {x = 0, y = 0},
			number = 0xFFD24A,
			text = text,
		})
	end
end

-- Load content -------------------------------------------------------------
dofile(is_space.modpath .. "/nodes.lua")
dofile(is_space.modpath .. "/station.lua")
dofile(is_space.modpath .. "/travel.lua")
dofile(is_space.modpath .. "/recipes.lua")

minetest.log("action", "[is_space] Mod loaded (version " .. is_space.VERSION .. ")")
