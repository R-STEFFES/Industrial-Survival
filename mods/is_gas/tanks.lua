-- =========================================================================
-- is_gas/tanks.lua  --  task 6: store gases in is_mytank tanks
-- =========================================================================
-- Bridge to is_mytank WITHOUT modifying it: gases are stored in extra meta
-- keys on the is_mytank controller ("is_gas_gas_<name>"). Pressures run from
-- 5 bar to 200 bar; gases may be mixed and the mixture is capped at 200 bar.
-- The tank's own "capacity" (mb) is reused as the volume unit, so a bigger
-- tank holds more gas at the same pressure.
-- =========================================================================

local S = minetest.get_translator("is_gas")

local PREFIX = "is_gas_gas_"

local function tank_volume(meta)
	local vol = meta:get_int("capacity")
	if vol <= 0 then vol = 8000 end       -- fallback if the tank is not formed yet
	return vol
end

local function total_amount(meta)
	local total = 0
	for _, gas in ipairs(is_gas.gas_order) do
		total = total + meta:get_float(PREFIX .. gas)
	end
	return total
end

-- -> table of {gas = amount}, and the current total pressure in bar
function is_gas.tank_get(controller_pos)
	local meta = minetest.get_meta(controller_pos)
	local vol = tank_volume(meta)
	local gases = {}
	for _, gas in ipairs(is_gas.gas_order) do
		local a = meta:get_float(PREFIX .. gas)
		if a > 0 then gases[gas] = a end
	end
	return gases, total_amount(meta) / vol
end

-- Add gas to a tank; returns the amount actually stored (0 if full).
function is_gas.tank_add(controller_pos, gas, amount)
	if not is_gas.gases[gas] then return 0 end
	amount = tonumber(amount)
	if not amount or amount <= 0 then return 0 end
	local meta = minetest.get_meta(controller_pos)
	local vol = tank_volume(meta)
	local max_amount = is_gas.TANK_MAX_PRESSURE * vol
	local left = max_amount - total_amount(meta)
	if left <= 0 then return 0 end
	local add = math.min(amount, left)
	meta:set_float(PREFIX .. gas, meta:get_float(PREFIX .. gas) + add)
	return add
end

-- Remove gas from a tank; returns the amount actually removed.
function is_gas.tank_remove(controller_pos, gas, amount)
	local meta = minetest.get_meta(controller_pos)
	local have = meta:get_float(PREFIX .. gas)
	if have <= 0 then return 0 end
	amount = tonumber(amount) or have
	local take = math.min(have, amount)
	meta:set_float(PREFIX .. gas, have - take)
	return take
end

-- Find an adjacent is_mytank controller and store gas there.
function is_gas.tank_add_adjacent(pos, gas, amount)
	for _, d in ipairs(is_gas.DIRS) do
		local np = {x = pos.x + d.x, y = pos.y + d.y, z = pos.z + d.z}
		local nm = minetest.get_node(np).name
		if nm == "is_mytank:controller" or nm == "is_mytank:controller_active" then
			local stored = is_gas.tank_add(np, gas, amount)
			if stored > 0 then return stored end
		end
	end
	return 0
end
