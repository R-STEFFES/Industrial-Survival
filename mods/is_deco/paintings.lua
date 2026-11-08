-- =========================================================================
-- is_deco / paintings.lua
-- Gemaelde wie in Minecraft (Vorgabe Raphael, 08.11.2026): flaechig an der
-- Wand, mit Holzrahmen in der Textur - nicht mehr der halbhohe "Schild"-Look
-- der ersten Fassung. Es gibt jedes Motiv als 1x1 und als 1x2 (zwei Bloecke
-- uebereinander, der obere wird beim Setzen mitgesetzt).
-- =========================================================================

local S = minetest.get_translator("is_deco")

-- 1/16 Block dick, sonst volle Blockflaeche (die Engine dreht die Box je nach
-- Wandrichtung selbst).
local gemaelde_box = {
    type = "wallmounted",
    wall_side   = {-0.5, -0.5,    -0.5,    -0.4375, 0.5,  0.5},
    wall_top    = {-0.5,  0.4375, -0.5,     0.5,    0.5,  0.5},
    wall_bottom = {-0.5, -0.5,    -0.5,     0.5,   -0.4375, 0.5},
}

local motive = {
    {name = "nacht",         desc = S("Painting: Night")},
    {name = "sonnenaufgang", desc = S("Painting: Sunrise")},
    {name = "sti",           desc = S("Painting: STI")},
}

-------------------------------------------------------------------------------
-- 1. 1x1-Gemaelde (ersetzen die alten Poster: gleiche Node-Namen, neuer Look)
-------------------------------------------------------------------------------
for _, m in ipairs(motive) do
    minetest.register_node("is_deco:poster_" .. m.name, {
        description = m.desc,
        drawtype = "nodebox",
        tiles = {"is_deco_painting_" .. m.name .. ".png"},
        inventory_image = "is_deco_painting_" .. m.name .. ".png",
        wield_image = "is_deco_painting_" .. m.name .. ".png",
        paramtype = "light",
        paramtype2 = "wallmounted",
        node_box = gemaelde_box,
        selection_box = gemaelde_box,
        sunlight_propagates = true,
        is_ground_content = false,
        groups = {choppy = 2, dig_immediate = 2, attached_node = 1, deco_poster = 1},
        sounds = default.node_sound_defaults(),
    })
end

-------------------------------------------------------------------------------
-- 2. 1x2-Gemaelde: unterer Block traegt das Item, oberer gehoert dazu
-------------------------------------------------------------------------------
-- Der untere Block raeumt den oberen mit weg (und umgekehrt), damit nie eine
-- halbe Bildhaelfte in der Wand haengen bleibt.
local function ist_oberes_teil(name)
    return name:find("_top", 1, true) ~= nil
end

local function gehoert_zusammen(a, b)
    return a ~= nil and b ~= nil
        and a:find("painting_", 1, true) and b:find("painting_", 1, true)
        and a:gsub("_top$", "") == b:gsub("_bottom$", "")
end

for _, m in ipairs(motive) do
    local unten = "is_deco:painting_" .. m.name .. "_bottom"
    local oben  = "is_deco:painting_" .. m.name .. "_top"

    local function register_haelfte(nodename, textur, untere_haelfte)
        minetest.register_node(nodename, {
            description = m.desc .. (untere_haelfte and " " .. S("(1x2, lower half)")
                                                   or " " .. S("(1x2, upper half)")),
            drawtype = "nodebox",
            tiles = {textur},
            paramtype = "light",
            paramtype2 = "wallmounted",
            node_box = gemaelde_box,
            selection_box = gemaelde_box,
            sunlight_propagates = true,
            is_ground_content = false,
            groups = {choppy = 2, dig_immediate = 2, attached_node = 1, deco_poster = 1,
                      not_in_creative_inventory = 1},
            sounds = default.node_sound_defaults(),
            -- Wird das Gegenstueck weggebaut (oder weggegraeben), faellt die
            -- andere Haelfte mit.
            -- on_destruct bekommt nur die Position; welcher Knoten dort stand,
            -- kennt die Registration selbst (nodename).
            on_destruct = function(pos)
                local andere = ist_oberes_teil(nodename)
                    and {x = pos.x, y = pos.y - 1, z = pos.z}
                    or  {x = pos.x, y = pos.y + 1, z = pos.z}
                local n = minetest.get_node(andere)
                if gehoert_zusammen(nodename, n.name) then
                    minetest.remove_node(andere)
                end
            end,
            -- Nur die untere Haelfte gibt das Gemaelde zurueck.
            drop = untere_haelfte and "is_deco:painting_" .. m.name .. "_1x2" or "",
        })
    end

    register_haelfte(unten, "is_deco_painting_" .. m.name .. "_bottom.png", true)
    register_haelfte(oben,  "is_deco_painting_" .. m.name .. "_top.png",    false)

    -- Das Item: ein Gemaelde, das beim Setzen beide Bloecke belegt.
    minetest.register_craftitem("is_deco:painting_" .. m.name .. "_1x2", {
        description = m.desc .. " " .. S("(1x2)"),
        inventory_image = "is_deco_painting_" .. m.name .. "_bottom.png^[combine:32x32:0,0=" ..
            "is_deco_painting_" .. m.name .. "_top.png:0,-32=is_deco_painting_" .. m.name .. "_bottom.png",
        wield_image = "is_deco_painting_" .. m.name .. "_bottom.png",
        on_place = function(itemstack, placer, pointed_thing)
            if pointed_thing.type ~= "node" then return itemstack end
            local unter = pointed_thing.above
            local ueber  = {x = unter.x, y = unter.y + 1, z = unter.z}
            local ziel   = minetest.get_node(unter).name
            if ziel ~= "air" and ziel ~= "ignore" then return itemstack end
            if minetest.get_node(ueber).name ~= "air" then
                if placer and placer:is_player() then
                    minetest.chat_send_player(placer:get_player_name(),
                        S("A 1x2 painting needs two free blocks above each other."))
                end
                return itemstack
            end
            local wand = minetest.get_node(pointed_thing.under)
            if minetest.registered_nodes[wand.name]
                    and minetest.registered_nodes[wand.name].buildable_to then
                return itemstack
            end
            -- Ausrichtung von der getroffenen Wand uebernehmen
            minetest.set_node(unter, {name = unten, param2 = 0})
            minetest.set_node(ueber,  {name = oben,  param2 = 0})
            -- param2 aus der Wandrichtung berechnen, in die platziert wird
            local d = {x = unter.x - pointed_thing.under.x, y = 0, z = unter.z - pointed_thing.under.z}
            local p2 = 1
            if d.x == 1 then p2 = 3 elseif d.x == -1 then p2 = 1
            elseif d.z == 1 then p2 = 0 elseif d.z == -1 then p2 = 2 end
            minetest.set_node(unter, {name = unten, param2 = p2})
            minetest.set_node(ueber,  {name = oben,  param2 = p2})
            if not (placer and placer:is_player() and placer:get_player_control().sneak) then
                itemstack:take_item()
            end
            return itemstack
        end,
    })

    -- Rezept: zwei 1x1-Gemaelde uebereinander ergeben das grosse Bild
    minetest.register_craft({
        output = "is_deco:painting_" .. m.name .. "_1x2",
        recipe = {
            {"is_deco:poster_" .. m.name},
            {"is_deco:poster_" .. m.name},
        },
    })
end

minetest.log("action", "[is_deco] Gemaelde geladen (3 Motive als 1x1 und 1x2)")
