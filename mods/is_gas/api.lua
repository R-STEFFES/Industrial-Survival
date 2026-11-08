-- =========================================================================
-- is_gas/api.lua  --  public API surface
-- =========================================================================
-- Exact public names required by the design brief:
--   is_gas.get_pressure(pos)          -> number (bar, 0 if no room)
--   is_gas.get_oxygen_fraction(pos)   -> number 0..1
--   is_gas.get_room_at(pos)           -> room key or nil   (in atmosphere.lua)
--   is_gas.add_gas(room, gas, amount)
--   is_gas.remove_gas(room, gas, amount)
--   is_gas.register_gas(name, def)    -> (in init.lua)
--   is_gas.breathable(pos)            -> true/false
--   is_gas.damage_per_second(pos)     -> number
-- =========================================================================

local AIR_O2_FRACTION = 0.21   -- outdoor ambient air

function is_gas.get_pressure(pos)
	local key = is_gas.get_room_at(pos)
	if not key then return 0 end
	return is_gas.room_pressure(is_gas.rooms[key])
end

function is_gas.get_oxygen_fraction(pos)
	local key = is_gas.get_room_at(pos)
	if not key then return AIR_O2_FRACTION end
	local r = is_gas.rooms[key]
	local total = is_gas.room_total(r)
	if total <= 0 then return 0 end
	return (r.gases.oxygen or 0) / total
end

-- Add `amount` of gas to a room (room = key string). Returns true on success.
function is_gas.add_gas(room, gas, amount)
	local r = is_gas.rooms[room]
	if not r then return false end
	if type(gas) ~= "string" or not is_gas.gases[gas] then return false end
	amount = tonumber(amount)
	if not amount or amount <= 0 then return false end
	r.gases[gas] = (r.gases[gas] or 0) + amount
	is_gas.dirty = true
	return true
end

-- Remove up to `amount` of gas from a room. Returns the amount actually removed.
function is_gas.remove_gas(room, gas, amount)
	local r = is_gas.rooms[room]
	if not r then return 0 end
	if type(gas) ~= "string" then return 0 end
	amount = tonumber(amount)
	if not amount or amount <= 0 then return 0 end
	local have = r.gases[gas] or 0
	local take = math.min(have, amount)
	if take <= 0 then return 0 end
	local left = have - take
	if left <= 1e-6 then
		r.gases[gas] = nil
	else
		r.gases[gas] = left
	end
	is_gas.dirty = true
	return take
end

-- Convenience: add/remove gas directly at a position's room.
function is_gas.add_gas_at(pos, gas, amount)
	local key = is_gas.get_room_at(pos)
	if not key then return false end
	return is_gas.add_gas(key, gas, amount)
end

function is_gas.remove_gas_at(pos, gas, amount)
	local key = is_gas.get_room_at(pos)
	if not key then return 0 end
	return is_gas.remove_gas(key, gas, amount)
end

-- Breathable = outdoor (no room) always true; inside a room needs enough
-- oxygen fraction and enough total pressure.
function is_gas.breathable(pos)
	local key = is_gas.get_room_at(pos)
	if not key then return true end
	local r = is_gas.rooms[key]
	if is_gas.room_pressure(r) < is_gas.BREATHABLE_PRESSURE then return false end
	return is_gas.get_oxygen_fraction(pos) >= is_gas.BREATHABLE_O2
end

-- Position-based hazard (does not account for a player's equipment).
function is_gas.damage_per_second(pos)
	local key = is_gas.get_room_at(pos)
	if not key then return 0 end
	local p = is_gas.room_pressure(is_gas.rooms[key])
	if p <= 0.01 then return 20 end        -- vacuum: effectively lethal
	if p <= is_gas.LOW_PRESSURE_DAMAGE then return 2 end   -- slow damage
	if p > is_gas.HIGH_PRESSURE_KILL then return 20 end    -- overpressure
	return 0
end

-- =========================================================================
-- Equipment helpers (used by pressure.lua; exported for other mods)
-- =========================================================================
local function player_has_item(player, itemname)
	if not player or not player.get_inventory then return false end
	local inv = player:get_inventory()
	if not inv then return false end
	for i = 1, inv:get_size("main") do
		if inv:get_stack("main", i):get_name() == itemname then return true end
	end
	-- worn armor (3d_armor) inventory, if present
	local ok, asize = pcall(function() return inv:get_size("armor") end)
	if ok and asize and asize > 0 then
		for i = 1, asize do
			if inv:get_stack("armor", i):get_name() == itemname then return true end
		end
	end
	return false
end
is_gas.player_has_item = player_has_item

-- A pressure-regulator (Druckminderer-Anschluss) protects against overpressure.
function is_gas.has_regulator(player)
	return player_has_item(player, "is_gas:pressure_regulator")
end

-- A full spacesuit protects against an explosive hull breach.
-- Der eigentliche Anzug liegt in der Mod is_suit (16 Farben, alle vier Teile noetig).
-- Ist sie vorhanden, wird zuerst sie gefragt; ein mitgefuehrtes is_gas:spacesuit-Item
-- wirkt weiterhin als einfacher Schutz.
function is_gas.has_suit(player)
	if type(is_suit) == "table" and type(is_suit.is_protected) == "function" then
		local ok, geschuetzt = pcall(is_suit.is_protected, player)
		if ok and geschuetzt then return true end
	end
	return player_has_item(player, "is_gas:spacesuit")
end
