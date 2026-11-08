-- is_drinks/init.lua
-- Trinken und Durstwert fuer Industrial Survival.
--
-- Der Durstwert liegt im Spieler-Meta als "survival_thirst" (0..20) und passt damit
-- zum Hunger ("survival_hunger") und zur Temperatur ("survival_temp") von is_gui.
-- Das Hinweissystem is_hints liest genau dieses Feld und meldet von allein
-- "Thirsty! ...", sobald der Wert faellt.

local S = minetest.get_translator("is_drinks")

is_drinks = {}

local MAX = 20                    -- Durst 0..20 wie beim Hunger
local START = 20                  -- Startwert beim ersten Beitritt
local DRAIN_SECONDS = tonumber(minetest.settings:get("is_drinks_drain_seconds")) or 90
local DAMAGE_SECONDS = tonumber(minetest.settings:get("is_drinks_damage_seconds")) or 5
local DRINK_BOTTLE = 6            -- Punkte pro Flasche
local DRINK_DIRECT = 3            -- Punkte beim Trinken direkt aus dem Wasser

local letzter_schaden = {}

local function meta_von(player)
    local meta = player:get_meta()
    if not meta:contains("survival_thirst") then
        meta:set_int("survival_thirst", START)
    end
    return meta
end

function is_drinks.get_thirst(player)
    return meta_von(player):get_int("survival_thirst")
end

function is_drinks.set_thirst(player, wert)
    wert = math.max(0, math.min(MAX, math.floor(wert)))
    meta_von(player):set_int("survival_thirst", wert)
    return wert
end

-- Trinken: gibt den neuen Wert zurueck.
function is_drinks.drink(player, menge)
    local neu = is_drinks.set_thirst(player, is_drinks.get_thirst(player) + menge)
    local name = player:get_player_name()
    minetest.sound_play("is_drinks_drink", {to_player = name, gain = 0.6}, true)
    return neu
end

-- Flasche fuellen und trinken: Wasserflasche -> leere Flasche zurueck
minetest.register_craftitem("is_drinks:water_bottle", {
    description = S("Water Bottle"),
    inventory_image = "is_drinks_water_bottle.png",
    groups = {drink = 1},
    stack_max = 1,
    on_use = function(itemstack, user)
        if not user or not user:is_player() then return itemstack end
        local wert = is_drinks.get_thirst(user)
        if wert >= MAX then
            minetest.chat_send_player(user:get_player_name(), S("You are not thirsty."))
            return itemstack
        end
        is_drinks.drink(user, DRINK_BOTTLE)
        minetest.chat_send_player(user:get_player_name(),
            S("You drank. Thirst: @1/20", is_drinks.get_thirst(user)))
        itemstack:take_item()
        return itemstack
    end,
})

-- Rechtsklick auf Wasser: Flasche fuellen oder direkt trinken (mit Sneak).
local function wasser_aktion(player, wasser)
    local name = player:get_player_name()
    local wield = player:get_wielded_item()
    local control = player:get_player_control()

    if wield:get_name() == "vessels:glass_bottle" then
        wield:take_item()
        player:set_wielded_item(wield)
        local inv = player:get_inventory()
        local rest = ItemStack("is_drinks:water_bottle")
        if inv:room_for_item("main", rest) then
            inv:add_item("main", rest)
        else
            minetest.add_item(player:get_pos(), rest)
        end
        minetest.chat_send_player(name, S("You filled the bottle with water."))
        return true
    end

    if wield:is_empty() and control.sneak then
        if is_drinks.get_thirst(player) >= MAX then
            minetest.chat_send_player(name, S("You are not thirsty."))
            return true
        end
        is_drinks.drink(player, DRINK_DIRECT)
        minetest.chat_send_player(name,
            S("You drank from the water. Thirst: @1/20", is_drinks.get_thirst(player)))
        return true
    end
    return false
end

for _, knoten in ipairs({"default:water_source", "default:river_water_source"}) do
    if minetest.registered_nodes[knoten] then
        minetest.override_item(knoten, {
            on_rightclick = function(pos, node, clicker)
                if not clicker or not clicker:is_player() then return end
                wasser_aktion(clicker, node)
            end,
        })
    end
end

-- Durst sinkt langsam; bei 0 kostet es Leben.
-- Die Laufzeit wird pro Sitzung in einer Tabelle gezaehlt, der Wert selbst liegt im Meta.
is_drinks._laufzeit = {}
minetest.register_globalstep(function(dtime)
    for _, player in ipairs(minetest.get_connected_players()) do
        local name = player:get_player_name()
        is_drinks._laufzeit[name] = (is_drinks._laufzeit[name] or 0) + dtime
        if is_drinks._laufzeit[name] >= DRAIN_SECONDS then
            is_drinks._laufzeit[name] = is_drinks._laufzeit[name] - DRAIN_SECONDS
            local wert = is_drinks.get_thirst(player)
            if wert > 0 then
                is_drinks.set_thirst(player, wert - 1)
            end
        end

        -- Schaden bei leerem Durst
        if is_drinks.get_thirst(player) <= 0 then
            letzter_schaden[name] = (letzter_schaden[name] or 0) + dtime
            if letzter_schaden[name] >= DAMAGE_SECONDS then
                letzter_schaden[name] = 0
                local hp = player:get_hp()
                if hp > 0 then
                    player:set_hp(math.max(0, hp - 1))
                end
            end
        else
            letzter_schaden[name] = 0
        end
    end
end)

minetest.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    if is_drinks._laufzeit then is_drinks._laufzeit[name] = nil end
    letzter_schaden[name] = nil
end)

minetest.log("action", "[is_drinks] Thirst system loaded (water bottles, drinking from water, survival_thirst).")
