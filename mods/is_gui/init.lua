-- =========================================================================
-- Custom HUD Mod for Luanti (Survival Pack) - All in One (v9 - Real Fly & Celsius)
-- =========================================================================

local S = minetest.get_translator("is_gui")

survival_hud_data = {}   -- Global table for all HUD IDs
local player_states = {} -- Table for sprint and consumption logic

-- =========================================================================
-- CONFIGURATION
-- =========================================================================
-- Seconds required to drain 1 point of HUNGER:
local SECONDS_PER_HUNGER_STAND  = 90.0
local SECONDS_PER_HUNGER_WALK   = 50.0
local SECONDS_PER_HUNGER_SPRINT = 15.0

-- Seconds required to drain 1 point of THIRST:
local SECONDS_PER_THIRST_STAND  = 70.0
local SECONDS_PER_THIRST_WALK   = 40.0
local SECONDS_PER_THIRST_SPRINT = 10.0

if minetest.settings then
    minetest.settings:set_bool("armor_hud", false)
end

-- =========================================================================
-- 1. REGISTER & BUILD HUD
-- =========================================================================

-- HUD-Geometrie der Hotbar, aus der Engine abgeleitet (src/hud_element.h:
-- HOTBAR_IMAGE_SIZE = 48; src/client/hud.cpp: padding = imagesize/12, Breite =
-- 8 * (imagesize + 2*padding)). Datei-Local, weil auch der Globalstep sie braucht.
local hud_scaling  = tonumber(minetest.settings:get("hud_scaling")) or 1.0
-- Die Breite der Blockauswahl haengt zusaetzlich von der Bild-Dichte des Clients
-- ab (dpi/96 * display_density_factor, siehe RenderingEngine::getDisplayDensity).
-- Der Server kann sie nicht abfragen; 1.07 ist auf Raphaels Bildschirm gemessen
-- und laesst sich per Setting nachziehen.
local hotbar_density = tonumber(minetest.settings:get("is_gui_hotbar_density")) or 1.0
local hotbar_img   = 48 * hud_scaling * hotbar_density
local HOTBAR_WIDTH = 8 * (hotbar_img + 2 * (hotbar_img / 12))
local HALF_HOTBAR  = math.floor(HOTBAR_WIDTH / 2)
-- Symbolgroesse: linke und rechte Reihe treffen sich in der Mitte mit ~24 px
-- Abstand und schliessen aussen mit der Blockauswahl ab (Vorgabe Raphael,
-- 08.11.2026). Dafuer werden beide Reihen an der Bildschirmmitte verankert -
-- das ist unabhaengig von der Bild-Dichte des Clients exakt.
local MITTE_ABSTAND = 12
local HOTBAR_SLOT  = math.floor((HOTBAR_WIDTH / 2 - MITTE_ABSTAND) / 10)
local HOTBAR_HEIGHT = math.floor(56 * hud_scaling * hotbar_density)  -- Zelle + 2*padding
-- Reihen ueber der Blockauswahl aufbauen (Vorgabe Raphael: Lebens- und
-- Hungerleiste duerfen die Itembar nicht ueberlappen)
-- `alignment` 1 laesst ein Element vom Anker nach unten wachsen, deshalb wird
-- die Unterkante der ersten Symbolreihe gesetzt: Hotbarhoehe + Abstand + Symbol.
local ROW_SYM1 = -(HOTBAR_HEIGHT + 18 + HOTBAR_SLOT)   -- Herzen / Hunger
local ROW_SYM2 = ROW_SYM1 - (HOTBAR_SLOT + 6)          -- Ruestung / Durst
local ROW_BARS = ROW_SYM2 - (HOTBAR_SLOT + 10)         -- Sauerstoffleiste
local ROW_TEXT = ROW_BARS - 16                         -- Biom, Temperatur, Druck (naeher an die Symbole)
-- Segmentgroesse der Sauerstoffleiste: number * size = Gesamtbreite
local SEG_OXYGEN  = math.floor(HOTBAR_WIDTH / 20)

local function add_hud_element(player, name, def)
    local name_str = player:get_player_name()
    if not survival_hud_data[name_str] then survival_hud_data[name_str] = {} end

    if survival_hud_data[name_str][name] then
        player:hud_remove(survival_hud_data[name_str][name])
    end

    survival_hud_data[name_str][name] = player:hud_add(def)
end

minetest.register_on_joinplayer(function(player)
    local name = player:get_player_name()

    player:hud_set_flags({
        healthbar = false,
        breathbar = false,
    })

    -- Symbole schliessen mit der Blockauswahl ab und sind in Slotgroesse
    -- (Vorgabe Raphael, 08.11.2026). Geometrie siehe HALF_HOTBAR oben.
    local half_hotbar = HALF_HOTBAR
    local slot = HOTBAR_SLOT

    -- LEFT: Health & Armor
    add_hud_element(player, "health", {
        hud_elem_type = "statbar", position = {x = 0.5, y = 1},
        text = "heart_full.png", background = "heart_empty.png",
        number = player:get_hp(), max = 20,
        offset = {x = -half_hotbar, y = ROW_SYM1}, size = {x = slot, y = slot}, alignment = {x = 1, y = 1},
    })

    add_hud_element(player, "armor", {
        hud_elem_type = "statbar", position = {x = 0.5, y = 1},
        text = "armor_full.png", background = "armor_empty.png",
        number = 0, max = 20,
        offset = {x = -half_hotbar, y = ROW_SYM2}, size = {x = slot, y = slot}, alignment = {x = 1, y = 1},
    })

    -- RIGHT: Hunger & Thirst
    add_hud_element(player, "hunger", {
        hud_elem_type = "statbar", position = {x = 0.5, y = 1},
        text = "hunger_full.png", background = "hunger_empty.png",
        number = 20, max = 20,
        offset = {x = half_hotbar, y = ROW_SYM1}, size = {x = slot, y = slot}, direction = 1, alignment = {x = -1, y = 1},
    })

    add_hud_element(player, "thirst", {
        hud_elem_type = "statbar", position = {x = 0.5, y = 1},
        text = "thirst_full.png", background = "thirst_empty.png",
        number = 20, max = 20,
        offset = {x = half_hotbar, y = ROW_SYM2}, size = {x = slot, y = slot}, direction = 1, alignment = {x = -1, y = 1},
    })

    -- TOP: Temperature, Stamina, Oxygen
    add_hud_element(player, "oxygen_bar", {
        hud_elem_type = "statbar", position = {x = 0.5, y = 1},
        text = "bar_oxygen.png", background = "bar_background.png",
        number = 10, max = 10,
        offset = {x = -half_hotbar, y = ROW_BARS}, size = {x = SEG_OXYGEN, y = 14}, alignment = {x = 1, y = 0},
    })

    -- Biome & Temperature Text Display
    add_hud_element(player, "biome_text", {
        hud_elem_type = "text", position = {x = 0.5, y = 1},
        offset = {x = -half_hotbar, y = ROW_TEXT},
        text = S("Biome: Loading... | 0°C"),
        number = 0xFFFFFF,
        alignment = {x = 1, y = 0},
        scale = {x = 200, y = 20},
    })

    -- Load initial values
    local meta = player:get_meta()

    local current_hunger = meta:get_int("survival_hunger")
    if current_hunger == 0 and not meta:contains("survival_hunger") then current_hunger = 20 end

    local current_thirst = meta:get_int("survival_thirst")
    if current_thirst == 0 and not meta:contains("survival_thirst") then current_thirst = 20 end

    local current_temp = meta:get_float("survival_temp")
    if current_temp == 0 and not meta:contains("survival_temp") then current_temp = 10 end
    meta:set_float("survival_temp", current_temp)

    player_states[name] = {
        last_w_press_time = 0,
        was_w_pressed = false,
        is_sprinting = false,
        hunger = current_hunger,
        thirst = current_thirst,
        last_creative_state = nil,
        is_flying = false,
        last_jump_press_time = 0,
        was_jump_pressed = false
    }
end)

minetest.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    survival_hud_data[name] = nil
    player_states[name] = nil
end)


-- =========================================================================
-- 2. EAT & DRINK EVENTS
-- =========================================================================
minetest.register_on_item_eat(function(hp_change, replace_with_item, itemstack, user, pointed_thing)
    if user and user:is_player() then
        local name = user:get_player_name()
        if minetest.is_creative_enabled(name) then return nil end

        local state = player_states[name]
        if state then
            local hunger_restore = hp_change * 2
            if hunger_restore <= 0 then hunger_restore = 2 end

            state.hunger = state.hunger + hunger_restore
            if state.hunger > 20 then state.hunger = 20 end

            user:get_meta():set_int("survival_hunger", math.floor(state.hunger))
            if survival_hud_data[name] and survival_hud_data[name]["hunger"] then
                user:hud_change(survival_hud_data[name]["hunger"], "number", math.floor(state.hunger))
            end
        end
    end
    return nil
end)


-- =========================================================================
-- 3. HEALTH EVENT LISTENER
-- =========================================================================
minetest.register_on_player_hpchange(function(player, hp_change, reason)
    local name = player:get_player_name()
    minetest.after(0, function()
        local p = minetest.get_player_by_name(name)
        if p and survival_hud_data[name] and survival_hud_data[name]["health"] then
            p:hud_change(survival_hud_data[name]["health"], "number", p:get_hp())
        end
    end)
    return hp_change
end)


-- =========================================================================
-- 4. GLOBAL UPDATES (DTIME CONTROL)
-- =========================================================================
-- =========================================================================
-- RESPAWN: Hunger, Durst und Ausdauer zuruecksetzen (Vorgabe Raphael, 08.11.)
-- Vorher liefen die alten Werte nach dem Tod weiter, sodass man direkt nach
-- dem Respawn wieder am Verhungern war.
-- =========================================================================
local function reset_survival(name, player)
    local state = player_states[name]
    if state then
        state.hunger  = 20
        state.thirst  = 20
        state.is_sprinting = false
    end
    local meta = player:get_meta()
    meta:set_int("survival_hunger", 20)
    meta:set_int("survival_thirst", 20)
    meta:set_int("is_gas_vacuum_time", 0)
end

minetest.register_on_respawnplayer(function(player)
    if not player or not player:is_player() then return end
    reset_survival(player:get_player_name(), player)
end)

-- Beim Tod gleich mit zuruecksetzen, damit auch ein spaeterer Join sauber startet.
minetest.register_on_dieplayer(function(player)
    if not player or not player:is_player() then return end
    reset_survival(player:get_player_name(), player)
end)

local timer_fast = 0
local timer_slow = 0
local timer_temp = 0

minetest.register_globalstep(function(dtime)
    timer_fast = timer_fast + dtime
    timer_slow = timer_slow + dtime
    timer_temp = timer_temp + dtime

    -- ==========================================
    -- EVERY FRAME: flight mechanics & sprinting
    -- ==========================================
    for _, player in ipairs(minetest.get_connected_players()) do
        local name = player:get_player_name()
        local controls = player:get_player_control()
        local state = player_states[name]

        if state then
            local is_creative = minetest.is_creative_enabled(name)

            -- DETECTION: DOUBLE SPACE FOR FLIGHT MODE
            if is_creative then
                local current_time = minetest.get_us_time() / 1000000
                if controls.jump and not state.was_jump_pressed then
                    if (current_time - state.last_jump_press_time) <= 0.35 then
                        state.is_flying = not state.is_flying

                        if state.is_flying then
                            -- Remove gravity and increase friction for perfect hovering
                            player:set_physics_override({gravity = 0, speed = 1.0})
                        else
                            -- Restore normal physics
                            player:set_physics_override({gravity = 1.0, speed = 1.0})
                            player:set_velocity({x=0, y=-2, z=0}) -- Gently move downwards
                        end
                    end
                    state.last_jump_press_time = current_time
                end
                state.was_jump_pressed = controls.jump

                -- FLIGHT CONTROL (altitude control)
                if state.is_flying then
                    local vel = player:get_velocity() or {x=0, y=0, z=0}
                    local fly_speed = 6.0

                    if controls.jump then
                        player:set_velocity({x = vel.x, y = fly_speed, z = vel.z})
                    elseif controls.sneak then
                        player:set_velocity({x = vel.x, y = -fly_speed, z = vel.z})
                    else
                        -- Absolutely fixed hover on the Y-axis when nothing is pressed
                        player:set_velocity({x = vel.x, y = 0, z = vel.z})
                    end
                end
            else
                -- Safety reset for survival mode
                if state.is_flying or state.last_creative_state ~= false then
                    state.is_flying = false
                    player:set_physics_override({gravity = 1.0, fly = false, speed = 1.0})
                end
            end

            -- MODE SWITCH CLEAN-DOWN
            if state.last_creative_state ~= is_creative then
                local privs = minetest.get_player_privs(name)
                if is_creative then
                    privs.fly = true
                else
                    privs.fly = nil
                    state.is_flying = false
                    player:set_physics_override({gravity = 1.0, fly = false, speed = 1.0})
                end
                minetest.set_player_privs(name, privs)
                state.last_creative_state = is_creative
            end

            -- STAMINA & SPRINT LOGIC
            local current_time = minetest.get_us_time() / 1000000
            if controls.up and not state.was_w_pressed then
                if (current_time - state.last_w_press_time) <= 0.3 then
                    -- Sprinten ist immer moeglich; der Preis ist zusaetzlicher
                    -- Hunger- und Durstverbrauch (Vorgabe Raphael, 08.11.2026)
                    state.is_sprinting = true
                    player:set_physics_override({speed = 1.8})
                end
                state.last_w_press_time = current_time
            end
            state.was_w_pressed = controls.up

            if not controls.up then
                if state.is_sprinting then
                    state.is_sprinting = false
                    player:set_physics_override({speed = 1.0})
                end
            end

            -- HUNGER & THIRST CONSUMPTION
            if not is_creative then
                local hunger_loss_per_second = 1.0 / SECONDS_PER_HUNGER_STAND
                local thirst_loss_per_second = 1.0 / SECONDS_PER_THIRST_STAND

                if state.is_sprinting then
                    hunger_loss_per_second = 1.0 / SECONDS_PER_HUNGER_SPRINT
                    thirst_loss_per_second = 1.0 / SECONDS_PER_THIRST_SPRINT
                elseif controls.up or controls.down or controls.left or controls.right or controls.jump then
                    hunger_loss_per_second = 1.0 / SECONDS_PER_HUNGER_WALK
                    thirst_loss_per_second = 1.0 / SECONDS_PER_THIRST_WALK
                end

                state.hunger = state.hunger - (dtime * hunger_loss_per_second)
                state.thirst = state.thirst - (dtime * thirst_loss_per_second)

                if state.hunger < 0 then state.hunger = 0 end
                if state.thirst < 0 then state.thirst = 0 end
            end
        end
    end

    -- ==========================================
    -- FAST UPDATES (Every 0.5s - HUD Sync & Biome/Celsius)
    -- ==========================================
    if timer_fast >= 0.5 then
        timer_fast = 0
        for _, player in ipairs(minetest.get_connected_players()) do
            local name = player:get_player_name()
            local controls = player:get_player_control()
            local pos = player:get_pos()
            local state = player_states[name]

            if survival_hud_data[name] and state then
                local is_creative = minetest.is_creative_enabled(name)
                local meta = player:get_meta()

                if is_creative then
                    -- "max" laesst sich nicht per hud_change aendern (die Engine
                    -- meldet "Unknown HUD stat type: max"), deshalb nur number.
                    player:hud_change(survival_hud_data[name]["hunger"], "number", 0)
                    player:hud_change(survival_hud_data[name]["thirst"], "number", 0)
                else
                    local display_hunger = math.floor(state.hunger)
                    local display_thirst = math.floor(state.thirst)

                    meta:set_int("survival_hunger", display_hunger)
                    meta:set_int("survival_thirst", display_thirst)

                    player:hud_change(survival_hud_data[name]["hunger"], "number", display_hunger)
                    player:hud_change(survival_hud_data[name]["thirst"], "number", display_thirst)
                end

                -- DYNAMIC OXYGEN
                -- "background" laesst sich nicht per hud_change aendern (die
                -- Engine meldet "Unknown HUD stat type: background"), also wird
                -- das Element beim Wechsel einmal neu angelegt.
                local breath = player:get_breath()
                local want_oxygen = breath < 10
                if want_oxygen ~= survival_hud_data[name].oxygen_visible then
                    survival_hud_data[name].oxygen_visible = want_oxygen
                    add_hud_element(player, "oxygen_bar", {
                        hud_elem_type = "statbar", position = {x = 0.5, y = 1},
                        text = want_oxygen and "bar_oxygen.png" or "",
                        background = want_oxygen and "bar_background.png" or "",
                        number = want_oxygen and math.min(breath, 10) or 0, max = 10,
                        offset = {x = -HALF_HOTBAR, y = ROW_BARS},
                        size = {x = SEG_OXYGEN, y = 14}, alignment = {x = 1, y = 0},
                    })
                elseif want_oxygen then
                    local display_breath = math.min(breath, 10)
                    if display_breath < 0 then display_breath = 0 end
                    player:hud_change(survival_hud_data[name]["oxygen_bar"], "number", display_breath)
                end

                -- BIOME DISPLAY & CELSIUS CONVERSION
                local temp_val = meta:get_float("survival_temp")
                -- Conversion: Scale 0 to 20 is mapped to -15°C to +45°C
                local celsius = math.floor((temp_val * 3) - 15)

                local biome_data = minetest.get_biome_data(pos)
                local display_biome_name = S("Unknown")
                if biome_data and biome_data.biome then
                    local raw_name = minetest.get_biome_name(biome_data.biome) or S("Unknown")
                    local clean_name = raw_name:match(":(.+)") or raw_name
                    display_biome_name = clean_name:sub(1,1):upper() .. clean_name:sub(2):gsub("_", " ")
                end

                -- Umgebungsdruck aus dem Meta (is_gas schreibt bar*100); fehlt
                -- is_gas, bleibt die Zeile wie vorher (Vorgabe Raphael, 08.11.)
                local pressure_text = ""
                if meta:contains("survival_pressure") then
                    local bar = meta:get_int("survival_pressure") / 100
                    pressure_text = " | " .. string.format("%.2f", bar) .. " bar"
                end
                player:hud_change(survival_hud_data[name]["biome_text"], "text",
                    S("Biome: ") .. display_biome_name .. " | " .. celsius .. "°C" .. pressure_text)

                -- ARMOR
                if armor and armor.def and armor.def[name] then
                    local armor_level = armor.def[name].level or 0
                    local armor_hud_val = math.floor(armor_level / 5)
                    if armor_hud_val > 20 then armor_hud_val = 20 end
                    player:hud_change(survival_hud_data[name]["armor"], "number", armor_hud_val)
                else
                    player:hud_change(survival_hud_data[name]["armor"], "number", 0)
                end

                -- DRINKING
                if not is_creative then
                    local node_feet = minetest.get_node({x = pos.x, y = pos.y + 0.1, z = pos.z}).name
                    local node_head = minetest.get_node({x = pos.x, y = pos.y + 1.5, z = pos.z}).name
                    local in_water = string.find(node_feet, "water") or string.find(node_head, "water")

                    if in_water and controls.sneak then
                        if state.thirst < 20 then
                            state.thirst = state.thirst + 2
                            if state.thirst > 20 then state.thirst = 20 end
                            meta:set_int("survival_thirst", math.floor(state.thirst))
                            player:hud_change(survival_hud_data[name]["thirst"], "number", math.floor(state.thirst))
                            minetest.sound_play("default_water_footstep", { to_player = name, gain = 0.5 }, true)
                        end
                    end
                end
            end
        end
    end

    -- ==========================================
    -- MEDIUM UPDATES (Every 2s - Temperature Script)
    -- ==========================================
    if timer_temp >= 2.0 then
        timer_temp = 0
        for _, player in ipairs(minetest.get_connected_players()) do
            local name = player:get_player_name()
            local meta = player:get_meta()
            local pos = player:get_pos()

            if survival_hud_data[name] then
                local temp = meta:get_float("survival_temp")
                local biome_data = minetest.get_biome_data(pos)
                local b_heat = 50
                if biome_data and biome_data.heat then b_heat = biome_data.heat end

                if pos.y > 30 then
                    b_heat = b_heat - (pos.y - 30) * 0.25
                end

                local heat_nodes = minetest.find_nodes_in_area(
                    {x = pos.x - 3, y = pos.y - 3, z = pos.z - 3},
                    {x = pos.x + 3, y = pos.y + 3, z = pos.z + 3},
                    {"default:lava_source", "default:lava_flowing", "fire:basic_flame"}
                )
                if #heat_nodes > 0 then b_heat = 100 end

                local target_temp = math.floor(b_heat / 5)
                if target_temp > 20 then target_temp = 20 end
                if target_temp < 0 then target_temp = 0 end

                if temp < target_temp then
                    temp = temp + 1
                elseif temp > target_temp then
                    temp = temp - 1
                end

                meta:set_float("survival_temp", temp)
                -- Die Temperatur steht als Zahl in der Textzeile; die Leiste
                -- gibt es nicht mehr (Vorgabe Raphael, 08.11.2026).

                -- Extreme temperature protection in creative mode applies absolutely!
                if (temp >= 20 or temp <= 0) and not minetest.is_creative_enabled(name) then
                    player:set_hp(player:get_hp() - 1)
                end
            end
        end
    end

    -- ==========================================
    -- SLOW UPDATES (Every 10s - Damage)
    -- ==========================================
    if timer_slow >= 10.0 then
        timer_slow = 0
        for _, player in ipairs(minetest.get_connected_players()) do
            local name = player:get_player_name()
            local state = player_states[name]

            if state and not minetest.is_creative_enabled(name) then
                if state.hunger <= 0 or state.thirst <= 0 then
                    player:set_hp(player:get_hp() - 1)
                end
            end
        end
    end
end)
