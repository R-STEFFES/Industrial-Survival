-- =========================================================================
-- is_gas/init.lua  --  core, gas registry, room state, storage
-- =========================================================================
-- Industrial Survival Gas (STI)
--
-- Physical model (simplified, documented in README):
--   * A gas quantity ("amount") is stored in partial-pressure * volume units
--     (bar * node). The partial pressure of a gas is amount / volume, and the
--     total room pressure is the sum of all partial pressures.
--   * A sealed room starts as vacuum (0 bar). Atmosphere has to be built up.
--   * Air/molar masses only affect information displays, not the maths.
-- =========================================================================

is_gas = {}

local S = minetest.get_translator("is_gas")

is_gas.modpath = minetest.get_modpath("is_gas")

-- ---- tunables -----------------------------------------------------------
is_gas.MAX_ROOM_SIZE        = 4096    -- max air cells a "room" may have (flood-fill cap)
is_gas.TANK_MAX_PRESSURE    = 200     -- bar, hard cap for tank gas storage
is_gas.TANK_MIN_PRESSURE    = 5       -- bar, documented pressure level range
is_gas.HIGH_PRESSURE_KILL   = 1.2     -- bar: above this a player dies without a regulator
is_gas.LOW_PRESSURE_DAMAGE  = 0.7     -- bar: at or below this, slow damage sets in
is_gas.VACUUM_DEATH_TIME    = 5       -- seconds at 0 bar before death
is_gas.BREATHABLE_O2        = 0.16    -- minimum oxygen fraction to be breathable
is_gas.BREATHABLE_PRESSURE  = 0.5     -- minimum total pressure to be breathable
is_gas.OXYGEN_MAX           = 20      -- survival_oxygen meta range 0..20

-- ---- runtime state ------------------------------------------------------
is_gas.rooms = {}        -- [key] = {volume=, gases={name=amount}, plants=, min=, max=, sample=}
is_gas.gases = {}        -- [name] = {description=, molar_mass=, color=}
is_gas.gas_order = {}    -- ordered list of registered gas names
is_gas.cache = {}        -- [hash(pos)] = roomkey | false   (geometry cache)
is_gas.dirty = false

-- ---- storage ------------------------------------------------------------
is_gas.storage = minetest.get_mod_storage()

function is_gas.save()
	is_gas.storage:set_string("rooms", minetest.serialize(is_gas.rooms))
	is_gas.dirty = false
end

local function load()
	local raw = is_gas.storage:get_string("rooms")
	if raw and raw ~= "" then
		local t = minetest.deserialize(raw)
		if type(t) == "table" then
			is_gas.rooms = t
		end
	end
end
load()

minetest.register_on_shutdown(function()
	is_gas.save()
end)

-- =========================================================================
-- Gas registry (public: is_gas.register_gas)
-- =========================================================================
function is_gas.register_gas(name, def)
	if type(name) ~= "string" or name == "" then return false end
	if type(def) ~= "table" then def = {} end
	local exists = is_gas.gases[name] ~= nil
	is_gas.gases[name] = {
		description = def.description or name,
		molar_mass  = tonumber(def.molar_mass) or 28,
		color       = def.color or "#cccccc",
	}
	if not exists then
		is_gas.gas_order[#is_gas.gas_order + 1] = name
	end
	return true
end

-- Default gases (the composition set required by the design brief).
is_gas.register_gas("oxygen",   {description = S("Oxygen"),   molar_mass = 32,  color = "#66d9ff"})
is_gas.register_gas("nitrogen", {description = S("Nitrogen"), molar_mass = 28,  color = "#aabeff"})
is_gas.register_gas("co2",      {description = S("Carbon Dioxide"), molar_mass = 44, color = "#969696"})
is_gas.register_gas("argon",    {description = S("Argon"),    molar_mass = 40,  color = "#b0b0d2"})
is_gas.register_gas("helium",   {description = S("Helium"),   molar_mass = 4,   color = "#ffbee b"})
is_gas.register_gas("neon",     {description = S("Neon"),     molar_mass = 20,  color = "#ff5a5a"})
is_gas.register_gas("krypton",  {description = S("Krypton"),  molar_mass = 84,  color = "#78ffc8"})
is_gas.register_gas("xenon",    {description = S("Xenon"),    molar_mass = 131, color = "#c896ff"})
is_gas.register_gas("hydrogen", {description = S("Hydrogen"), molar_mass = 2,   color = "#f0f0a0"})
is_gas.register_gas("methane",  {description = S("Methane"),  molar_mass = 16,  color = "#96ff96"})
-- fix helium color typo defensively
is_gas.gases.helium.color = "#ffbeeb"

-- ---- small helpers ------------------------------------------------------
function is_gas.clear_cache()
	is_gas.cache = {}
end

function is_gas.room_pressure(r)
	if not r or not r.volume or r.volume <= 0 then return 0 end
	local total = 0
	for _, a in pairs(r.gases or {}) do total = total + a end
	return total / r.volume
end

function is_gas.room_total(r)
	local total = 0
	for _, a in pairs(r.gases or {}) do total = total + a end
	return total
end

-- =========================================================================
-- Load the sub-modules (one file per task)
-- =========================================================================
dofile(is_gas.modpath .. "/atmosphere.lua")   -- task 2: closed-room detection + pressure
dofile(is_gas.modpath .. "/api.lua")          -- task 7: public API surface
dofile(is_gas.modpath .. "/nodes.lua")        -- task 1: space-frame parts
dofile(is_gas.modpath .. "/pressure.lua")     -- task 3: pressure survival rules + breaches
dofile(is_gas.modpath .. "/cycle.lua")        -- task 4: gas cycle + gas furnace
dofile(is_gas.modpath .. "/separator.lua")    -- task 5: gas separator + module cards
dofile(is_gas.modpath .. "/tanks.lua")        -- task 6: is_mytank gas storage bridge
dofile(is_gas.modpath .. "/recipes.lua")      -- crafting

-- =========================================================================
-- Persistence + periodic maintenance
-- =========================================================================
local save_timer = 0
local cache_timer = 0
minetest.register_globalstep(function(dtime)
	save_timer = save_timer + dtime
	if is_gas.dirty and save_timer >= 15 then
		save_timer = 0
		is_gas.save()
	end
	-- Re-detect rooms periodically so plant counts / bounds stay fresh.
	cache_timer = cache_timer + dtime
	if cache_timer >= 30 then
		cache_timer = 0
		is_gas.clear_cache()
	end
end)

print("[is_gas] Industrial Survival Gas loaded.")
