-- is_suit/init.lua
-- Industrial Survival Suit
-- A full-body space suit (16 colours), portable gas tanks and a filling station.
-- Depends on: default, is_core.  Optional: 3d_armor, is_gas, is_plants.
--
-- Everything that talks to is_gas is guarded with
--   if is_gas and type(is_gas.<fn>) == "function" then ...
-- so the mod also loads and works when is_gas is absent.

local modpath = minetest.get_modpath(minetest.get_current_modname())

is_suit = {}
local S = minetest.get_translator("is_suit")
is_suit.S = S
is_suit.modpath = modpath

-------------------------------------------------------------------------------
-- 1. CONFIGURATION
-------------------------------------------------------------------------------

is_suit.lang = minetest.settings:get("language")
is_suit.TANK_CAPACITY = tonumber(minetest.settings:get("is_suit_tank_capacity")) or 300000
is_suit.TANK_DRAIN    = tonumber(minetest.settings:get("is_suit_tank_drain")) or 1000
-- units of gas per millibucket (mB) of an external tank source (e.g. is_mytank)
is_suit.GAS_SCALE     = tonumber(minetest.settings:get("is_suit_gas_scale")) or 100

is_suit.gas_names = {
    oxygen = S("Oxygen"),
    air    = S("Air mixture"),
}

-------------------------------------------------------------------------------
-- 2. THE 16 COLOURS  (mirrors is_core cave crystals)
-------------------------------------------------------------------------------

is_suit.colors = {
    {name = "white",   desc = S("White"),    hex = "#ffffff"},
    {name = "grey",    desc = S("Grey"),     hex = "#858585"},
    {name = "black",   desc = S("Black"),    hex = "#242424"},
    {name = "red",     desc = S("Red"),      hex = "#ff2424"},
    {name = "orange",  desc = S("Orange"),   hex = "#ff8800"},
    {name = "yellow",  desc = S("Yellow"),   hex = "#ffee00"},
    {name = "green",   desc = S("Green"),    hex = "#12d312"},
    {name = "lime",    desc = S("Lime"),     hex = "#00ff88"},
    {name = "cyan",    desc = S("Cyan"),     hex = "#00e5ff"},
    {name = "skyblue", desc = S("Sky Blue"), hex = "#0088ff"},
    {name = "blue",    desc = S("Blue"),     hex = "#2424ff"},
    {name = "violet",  desc = S("Violet"),   hex = "#7700ff"},
    {name = "magenta", desc = S("Magenta"),  hex = "#ff00dd"},
    {name = "purple",  desc = S("Purple"),   hex = "#a000a0"},
    {name = "pink",    desc = S("Pink"),     hex = "#ff99aa"},
    {name = "brown",   desc = S("Brown"),    hex = "#8b5a2b"},
}

-- The four suit elements. "element" is the 3d_armor element name.
is_suit.element_order = {"head", "torso", "legs", "feet"}

is_suit.parts = {
    {suffix = "helmet",     element = "head",  desc = S("Helmet"),     group = "armor_head",  armor_val = 12, is_helmet = true},
    {suffix = "chestplate", element = "torso", desc = S("Chestplate"), group = "armor_torso", armor_val = 24},
    {suffix = "leggings",   element = "legs",  desc = S("Leggings"),   group = "armor_legs",  armor_val = 18},
    {suffix = "boots",      element = "feet",  desc = S("Boots"),      group = "armor_feet",  armor_val = 6},
}

-------------------------------------------------------------------------------
-- 3. INTERFACE DETECTION
-------------------------------------------------------------------------------

is_suit.has_armor = (minetest.get_modpath("3d_armor") ~= nil)
    and (type(rawget(_G, "armor")) == "table")
    and (type(rawget(_G, "armor").register_armor) == "function")

is_suit.has_gas = (minetest.get_modpath("is_gas") ~= nil)

--- Access the is_gas global without triggering an "undeclared global" warning.
function is_suit.gas_mod()
    return rawget(_G, "is_gas")
end

--- Access the armor global (3d_armor) without an "undeclared global" warning.
function is_suit.armor_mod()
    return rawget(_G, "armor")
end

-- item name -> element, filled in by suit.lua
is_suit.armor_items = {}

-------------------------------------------------------------------------------
-- 4. SUIT, TANK AND STATION
-------------------------------------------------------------------------------

dofile(modpath .. "/suit.lua")
dofile(modpath .. "/tank.lua")
dofile(modpath .. "/filling_station.lua")
dofile(modpath .. "/recipes.lua")

-------------------------------------------------------------------------------
-- 5. ENVIRONMENT INTERFACE  (is_gas, fully guarded)
-------------------------------------------------------------------------------

-- Simulated deadly environment for testing without is_gas (see /suit_sim).
is_suit.sim = {}
-- Players currently kept safe by a charged suit (is_gas should consult
-- is_suit.is_protected() before applying suffocation damage).
is_suit.protected_players = {}

--- Atmospheric pressure in bar at pos. Falls back to 1.0 without is_gas.
function is_suit.get_pressure(pos)
    local G = is_suit.gas_mod()
    if G and type(G.get_pressure) == "function" then
        local ok, v = pcall(G.get_pressure, pos)
        if ok and type(v) == "number" then return v end
    end
    return 1.0
end

--- Breathable oxygen fraction (0..1) at pos. Falls back to 0.21 without is_gas.
function is_suit.get_oxygen_fraction(pos)
    local G = is_suit.gas_mod()
    if G and type(G.get_oxygen_fraction) == "function" then
        local ok, v = pcall(G.get_oxygen_fraction, pos)
        if ok and type(v) == "number" then return v end
    end
    return 0.21
end

--- True when the atmosphere at pos is breathable. Without is_gas: always true.
function is_suit.breathable(pos)
    local G = is_suit.gas_mod()
    if G and type(G.breathable) == "function" then
        local ok, v = pcall(G.breathable, pos)
        if ok and v ~= nil then return v end
    end
    return true
end

--- Public query for is_gas: is this player protected right now (full suit + gas)?
--  Accepts an ObjectRef or a player name.
function is_suit.is_protected(player)
    local name = type(player) == "string" and player
        or (type(player) == "table" and player.get_player_name and player:get_player_name())
    if not name then return false end
    return is_suit.protected_players[name] == true
end

-------------------------------------------------------------------------------
-- 6. PER-SECOND SURVIVAL TICK
-------------------------------------------------------------------------------

function is_suit.tick_player(player)
    local name = player:get_player_name()
    local pos = player:get_pos()

    local deadly = is_suit.sim[name] == true
    if not deadly then
        deadly = not is_suit.breathable(pos)
    end

    if not deadly then
        is_suit.protected_players[name] = nil
        return
    end

    local full_suit = is_suit.has_full_suit(player)
    local listname, index, stack = is_suit.find_tank(player)

    if full_suit and stack and is_suit.get_oxygen(stack) > 0 then
        -- Protected: draw from the tank and keep breathing.
        is_suit.protected_players[name] = true

        local left = is_suit.get_oxygen(stack) - is_suit.TANK_DRAIN
        if left < 0 then left = 0 end
        is_suit.set_oxygen(stack, left)
        is_suit.update_tank_meta(stack)
        player:get_inventory():set_stack(listname, index, stack)

        -- Keep the breath bar full so breath-based suffocation never lands.
        local props = player:get_properties()
        player:set_breath(props.breath_max or 10)
        return
    end

    -- Not protected. is_gas applies the real damage; in /suit_sim test mode
    -- (no is_gas present) we apply a simple suffocation damage instead so the
    -- mechanic is observable.
    is_suit.protected_players[name] = nil
    if is_suit.sim[name] and not is_suit.gas_mod() then
        player:set_hp(math.max(0, player:get_hp() - 1))
    end
end

minetest.register_globalstep(function(dtime)
    is_suit._t = (is_suit._t or 0) + dtime
    if is_suit._t < 1 then return end
    is_suit._t = 0
    for _, player in ipairs(minetest.get_connected_players()) do
        is_suit.tick_player(player)
    end
end)

minetest.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    is_suit.sim[name] = nil
    is_suit.protected_players[name] = nil
end)

-------------------------------------------------------------------------------
-- 7. CHAT COMMANDS (status + test without is_gas)
-------------------------------------------------------------------------------

minetest.register_chatcommand("suit_status", {
    description = S("Show your suit, tank and environment status"),
    func = function(name)
        local player = minetest.get_player_by_name(name)
        if not player then return false, S("Player not found.") end
        local pos = player:get_pos()
        local worn = is_suit.get_worn(player)
        local lines = {}
        for _, el in ipairs(is_suit.element_order) do
            lines[#lines + 1] = el .. ": " .. (worn[el] or "-")
        end
        local listname, index, stack = is_suit.find_tank(player)
        local tank = S("none")
        if stack then
            tank = is_suit.get_gas(stack) .. " " .. is_suit.get_oxygen(stack) .. "/" .. is_suit.TANK_CAPACITY
        end
        return true, S("[Suit] Full suit: @1", tostring(is_suit.has_full_suit(player)))
            .. " | " .. table.concat(lines, ", ")
            .. " | " .. S("Tank: @1", tank)
            .. " | " .. S("Breathable here: @1", tostring(is_suit.breathable(pos)))
            .. " | " .. S("Pressure: @1 bar", is_suit.get_pressure(pos))
            .. " | " .. S("O2 fraction: @1", is_suit.get_oxygen_fraction(pos))
    end,
})

minetest.register_chatcommand("suit_sim", {
    description = S("Toggle a simulated airless environment for yourself (testing)"),
    func = function(name)
        is_suit.sim[name] = not (is_suit.sim[name] == true)
        if is_suit.sim[name] then
            return true, S("[Suit] Simulated deadly environment ON.")
        end
        return true, S("[Suit] Simulated deadly environment OFF.")
    end,
})
