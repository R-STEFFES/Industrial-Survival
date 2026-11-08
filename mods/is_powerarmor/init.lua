-- =========================================================================
-- is_powerarmor/init.lua
-- Industrial Survival - Power Armor
--
-- A full metal suit (helmet, chestplate, leggings, boots) with its own
-- energy store in the chestplate.  Energy is filled at the Power Dock,
-- which itself is fed by the is_machines energy grid (cables, generator,
-- accumulator).  Modules (oxygen, light, protection, speed) are installed
-- into the chestplate and drain that store while they run.
--
-- Energy convention (is_machines):
--   * blocks: meta "energy" / "max_energy", def flag is_energy_consumer
--   * here  : the same two fields, but on the *item* meta of the
--             chestplate (so the suit carries its power with it).
-- HUD convention (is_gui / is_hints):
--   player meta "survival_power"       int 0..100 (percent)
--   player meta "survival_power_eu"    int (absolute EU)
--   player meta "survival_power_max"   int (capacity, EU)
-- =========================================================================

local modpath = minetest.get_modpath(minetest.get_current_modname())

is_powerarmor = {}

local S = minetest.get_translator("is_powerarmor")
is_powerarmor.S = S
is_powerarmor.modpath = modpath

-- Suit configuration -------------------------------------------------------
is_powerarmor.CAPACITY   = 250000   -- EU in the chestplate (5x the battery block)
is_powerarmor.DOCK_MAX   = 60000    -- EU buffer in the power dock
is_powerarmor.DOCK_RATE  = 500      -- EU/s the dock pushes into an item

-- Module definitions: EU per second and display order (priority when the
-- store runs low: the oxygen supply is served first).
is_powerarmor.module_order = { "oxygen", "light", "protection", "speed" }
is_powerarmor.module_defs = {
    oxygen     = { cost = 12 },
    light      = { cost = 6 },
    protection = { cost = 10 },
    speed      = { cost = 15 },
}

-- piece item name -> 3d_armor element
is_powerarmor.pieces = {
    { suffix = "helmet",     element = "head",  group = "armor_head",  armor_val = 14,
      desc = S("Power Armor Helmet") },
    { suffix = "chestplate", element = "torso", group = "armor_torso", armor_val = 28,
      desc = S("Power Armor Chestplate") },
    { suffix = "leggings",   element = "legs",  group = "armor_legs",  armor_val = 20,
      desc = S("Power Armor Leggings") },
    { suffix = "boots",      element = "feet",  group = "armor_feet",  armor_val = 8,
      desc = S("Power Armor Boots") },
}

is_powerarmor.piece_element = {}

-- Optional interfaces ------------------------------------------------------
is_powerarmor.has_armor = (minetest.get_modpath("3d_armor") ~= nil)
    and (type(rawget(_G, "armor")) == "table")
    and (type(rawget(_G, "armor").register_armor) == "function")

function is_powerarmor.armor_mod()
    return rawget(_G, "armor")
end

-- Runtime state ------------------------------------------------------------
-- [player name] = { oxygen=bool, light=bool, protection=bool, speed=bool }
local active = {}

function is_powerarmor.is_active(name, module)
    local a = active[name]
    return a ~= nil and a[module] == true
end

function is_powerarmor.set_active(name, module, value)
    if not active[name] then active[name] = {} end
    active[name][module] = value and true or false
end

-------------------------------------------------------------------------------
-- 1. FIND THE WORN CHESTPLATE
-------------------------------------------------------------------------------

--- Returns ItemStack, list name and index of the worn chestplate, or nil.
--  With 3d_armor only a really equipped torso piece counts; without it any
--  chestplate carried in the inventory counts (documented fallback).
function is_powerarmor.worn_chestplate(player)
    if not player or not player.get_inventory then return nil end
    local inv = player:get_inventory()
    if not inv then return nil end

    local worn_name
    if is_powerarmor.has_armor then
        local A = is_powerarmor.armor_mod()
        if A and type(A.get_weared_armor_elements) == "function" then
            local ok, w = pcall(function() return A:get_weared_armor_elements(player) end)
            if ok and type(w) == "table" then worn_name = w.torso end
        end
    end

    -- armour list first so an equipped piece wins over a spare in the bag
    local lists = { "armor" }
    for listname in pairs(inv:get_lists() or {}) do
        if listname ~= "armor" then lists[#lists + 1] = listname end
    end

    for _, listname in ipairs(lists) do
        local size = inv:get_size(listname)
        for i = 1, size do
            local stack = inv:get_stack(listname, i)
            local name = stack:get_name()
            if name ~= "" and is_powerarmor.piece_element[name] == "torso" then
                if worn_name then
                    if name == worn_name and listname == "armor" then
                        return stack, listname, i, inv
                    end
                else
                    return stack, listname, i, inv
                end
            end
        end
    end
    return nil
end

--- Any suit piece (for the "full set" bonus / status display).
function is_powerarmor.worn_pieces(player)
    local found = {}
    local inv = player and player:get_inventory()
    if not inv then return found end

    local worn
    if is_powerarmor.has_armor then
        local A = is_powerarmor.armor_mod()
        if A and type(A.get_weared_armor_elements) == "function" then
            local ok, w = pcall(function() return A:get_weared_armor_elements(player) end)
            if ok and type(w) == "table" then worn = w end
        end
    end

    local lists = { "armor" }
    for listname in pairs(inv:get_lists() or {}) do
        if listname ~= "armor" then lists[#lists + 1] = listname end
    end

    for _, listname in ipairs(lists) do
        for i = 1, inv:get_size(listname) do
            local stack = inv:get_stack(listname, i)
            local name = stack:get_name()
            local element = is_powerarmor.piece_element[name]
            if element and not found[element] then
                if not worn or (listname == "armor" and worn[element] == name) then
                    found[element] = name
                end
            end
        end
    end
    return found
end

-------------------------------------------------------------------------------
-- 2. ENERGY ON THE ITEM
-------------------------------------------------------------------------------

--- Read energy/max from an item stack. Missing fields are initialised in a
--  way that survives the caller writing the stack back to the inventory.
function is_powerarmor.get_energy(stack)
    local meta = stack:get_meta()
    local max = meta:get_int("max_energy")
    if max <= 0 then
        max = is_powerarmor.CAPACITY
        meta:set_int("max_energy", max)
    end
    local energy = meta:get_int("energy")
    if energy < 0 then energy = 0 end
    if energy > max then
        energy = max
        meta:set_int("energy", energy)
    end
    return energy, max
end

function is_powerarmor.set_energy(stack, energy)
    local _, max = is_powerarmor.get_energy(stack)
    if energy < 0 then energy = 0 end
    if energy > max then energy = max end
    stack:get_meta():set_int("energy", math.floor(energy + 0.5))
    return energy
end

--- Charge an item stack, returns the amount actually stored.
function is_powerarmor.charge_stack(stack, amount)
    if not stack or stack:is_empty() then return 0 end
    local energy, max = is_powerarmor.get_energy(stack)
    local accepted = math.min(max - energy, math.max(0, amount))
    if accepted <= 0 then return 0 end
    is_powerarmor.set_energy(stack, energy + accepted)
    return accepted
end

--- Installed module names of a chestplate: a set and an ordered list.
function is_powerarmor.get_modules(stack)
    local raw = stack:get_meta():get_string("modules")
    local set, order = {}, {}
    for name in string.gmatch(raw or "", "[^,]+") do
        name = name:match("^%s*(.-)%s*$")
        if is_powerarmor.module_defs[name] and not set[name] then
            set[name] = true
            order[#order + 1] = name
        end
    end
    return set, order
end

function is_powerarmor.set_modules(stack, set)
    local list = {}
    for _, name in ipairs(is_powerarmor.module_order) do
        if set[name] then list[#list + 1] = name end
    end
    stack:get_meta():set_string("modules", table.concat(list, ","))
end

--- Writes a stack back after metadata changes.
function is_powerarmor.commit(inv, listname, index, stack)
    if inv and listname and index then
        inv:set_stack(listname, index, stack)
    end
end

-------------------------------------------------------------------------------
-- 3. LOAD THE MODULES
-------------------------------------------------------------------------------

dofile(modpath .. "/armor.lua")
dofile(modpath .. "/modules.lua")
dofile(modpath .. "/dock.lua")
dofile(modpath .. "/hud.lua")
dofile(modpath .. "/recipes.lua")

minetest.log("action", "[is_powerarmor] Power Armor loaded (3d_armor: " ..
    tostring(is_powerarmor.has_armor) .. ")")
