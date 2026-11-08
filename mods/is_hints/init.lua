-- =========================================================================
-- Industrial Survival Hints (is_hints)
-- -------------------------------------------------------------------------
-- 1) Top-center "look-at" display: block name, block texture, derived
--    mining level and (optional) soil / fertilizer score.
-- 2) Top-right hint system: stacked notifications that stay for 20 seconds
--    and explain WHY the player is about to die and WHAT to do about it.
--
-- Reads the survival values that is_gui stores in the player meta:
--   survival_hunger (int  0..20)
--   survival_thirst (int  0..20)
--   survival_temp   (float 0..20, 10 = optimal)
-- plus player:get_hp() (0..20) and player:get_breath() (0..~11).
-- The mod never modifies is_gui or any other mod.
-- =========================================================================

is_hints = {}

local S = minetest.get_translator("is_hints")

-- =========================================================================
-- CONFIGURATION
-- =========================================================================
local HINT_DURATION = 20.0     -- seconds a hint stays on screen
local HINT_SLOTS    = 5        -- maximum number of stacked hints
local HINT_ROW_H    = 20       -- vertical spacing between stacked hints (px)
local LOOKAT_PERIOD = 0.20     -- refresh interval of the look-at display
local HINTS_PERIOD  = 1.00     -- interval to re-evaluate the hint conditions

local HINT_SOUND    = "is_hints_ping"
local FALLBACK_ICON = "is_hints_info.png"

-- HUD layout ------------------------------------------------------------
-- `scale` of an image element is a FACTOR of the texture size ({x=1,y=1} =
-- original 16 px), NOT a pixel size - asking for 32 makes a 512 px picture.
-- Text elements ignore `scale` completely; their size is set with `size`.
local ICON_SCALE   = {x = 2.5, y = 2.5}   -- look-at block texture: 40 px
local ROW_ICON     = {x = 1.25, y = 1.25} -- hint icons: 20 px
local BG_SCALE     = {x = 30, y = 1.5}    -- hint row background: 480 x 24 px
local INFO_BG      = {x = 22, y = 1.5}    -- look-at background: 352 x 96 px
                                          -- (texture is 16x64 so the edge lines stay thin)
local TEXT_SIZE    = {x = 1.1, y = 1.1}   -- readable without being huge (y needed too)
local INFO_BG_TEX  = "is_hints_info_bg.png"
local SLOT_BG_TEX  = "is_hints_slot_bg.png"

-- Trigger thresholds (read from is_gui meta, see the top comment)
local TEMP_HOT       = 18      -- survival_temp at/above -> "too hot"
local TEMP_COLD      = 2       -- survival_temp at/below -> "too cold"
local THIRST_LOW     = 2       -- survival_thirst at/below -> "thirsty"
local HUNGER_LOW     = 2       -- survival_hunger at/below -> "hungry"
local BREATH_LOW     = 4       -- get_breath() at/below -> "out of air"
local HEALTH_LOW     = 6       -- get_hp() at/below -> "low health"

-- =========================================================================
-- DATA TABLES
-- =========================================================================
local hud = {}   -- hud[name] = { look_img=, look_txt=, hint_img={}, hint_txt={} }
local hint_state = {} -- hint_state[name] = { list = { {id, color, icon, text, expires}, ... } }

-- =========================================================================
-- BLOCK INTROSPECTION HELPERS
-- =========================================================================

-- Resolve a displayable texture string for a node name.
local function node_texture(name)
    local def = minetest.registered_nodes[name]
    if not def then return nil end
    local tiles = def.tiles
    if type(tiles) == "table" and #tiles > 0 then
        local t = tiles[1]
        if type(t) == "string" then return t end
        if type(t) == "table" then
            return t.name or t[1]
        end
    end
    if type(tiles) == "string" then return tiles end
    return def.inventory_image or nil
end

-- Derive a "mining level" from the *tool family* of the block.
-- The game has no explicit `level` group on terrain blocks, and the tool-group
-- values do not compare across families: `crumbly = 3` on dirt means "digs
-- easily with the hand", not "hard". So the family decides:
--   dig_immediate        -> 0  Instant  (flowers, leaves, glass)
--   crumbly / snappy     -> 1  Soft     (dirt, sand, gravel, clay, wool)
--   choppy               -> 2  Medium   (wood)
--   cracky               -> its value   (1 soft rock .. 3 stone/ore)
--   level                -> its value   (explicit, when a mod sets one)
local function mining_level(name)
    local def = minetest.registered_nodes[name]
    if not def then return nil end
    local g = def.groups or {}
    local level = tonumber(g.level) or 0
    if level > 0 then return level end
    if (tonumber(g.dig_immediate) or 0) > 0 then return 0 end
    if (tonumber(g.crumbly) or 0) > 0 or (tonumber(g.snappy) or 0) > 0 then return 1 end
    if (tonumber(g.choppy) or 0) > 0 then return 2 end
    local cracky = tonumber(g.cracky) or 0
    if cracky > 0 then return cracky end
    return 1   -- unknown: treat as soft
end

-- Text width is estimated (measured: ~7.3 px per character at size 1.0).
-- The background plates follow the text so long hints stay readable.
local function plate_width(text, size)
    local longest = 0
    for line in tostring(text or ""):gmatch("[^\n]+") do
        if #line > longest then longest = #line end
    end
    return math.max(160, math.min(944, longest * 7.3 * (size or 1) + 48))
end

local function mining_label(level)
    if level <= 0 then return S("Instant")
    elseif level == 1 then return S("Soft")
    elseif level == 2 then return S("Medium")
    elseif level == 3 then return S("Hard")
    else return S("Extreme") end
end

-- Optional soil score from is_plants (0..20). Uses the is_plants API when the
-- mod is present, then falls back to node meta keys so it also works if a
-- future version stores the value there. Returns the level or nil.
local function soil_score(pos)
    if not pos then return nil end
    -- is_plants stores the fertility level in the node name, exposed via API.
    if is_plants and is_plants.get_soil then
        local stype, level = is_plants.get_soil(pos)
        if stype and level then return level end
    end
    -- Fallback: node meta keys.
    local meta = minetest.get_meta(pos)
    for _, key in ipairs({
        "is_plants:soil_score", "soil_score",
        "is_plants:fertilizer", "fertilizer",
        "is_plants:fertility",  "fertility",
    }) do
        if meta:contains(key) then
            return meta:get_int(key)
        end
    end
    return nil
end

-- =========================================================================
-- LOOK-AT TARGET (own node walk)
-- =========================================================================
-- The engine keeps the client's "what am I pointing at" to itself: there is no
-- ObjectRef method for it (`player:get_pointed_thing()` does not exist and used
-- to crash the server on the first globalstep with "attempt to call method
-- 'get_pointed_thing' (a nil value)").
--
-- The documented server-side way is minetest.raycast(), but that proved
-- unusable here: in the self test a 4-node ray fired straight at a stone wall
-- 2.5 nodes away returned nothing (only rays starting on integer coordinates -
-- i.e. exactly on the half-node boundary the engine's box test expects - hit
-- anything), so the display would stay empty or name the wrong block. Instead
-- the nodes along the ray are walked directly: deterministic, no engine
-- raycast, and verified by the load-time self test.
--
-- A node is "pointed through" like the engine does it: air-like nodes, unknown
-- nodes (unloaded map), liquids (the engine default is liquids_pointable =
-- false) and nodes with pointable = false. The ray length matches the client's
-- pointing range: 4 nodes by default (getToolRange() in src/tool.cpp),
-- extended when the wielded item has a positive `range` - so the display names
-- the block that carries the selection box and nothing beyond it.
local DEFAULT_REACH = 4.0

local function player_reach(player)
    local reach = DEFAULT_REACH
    if player.get_wielded_item then
        local stack = player:get_wielded_item()
        local def = stack and minetest.registered_items[stack:get_name()]
        if def and def.range and def.range > 0 then
            reach = def.range
        end
    end
    return reach
end

-- True when the display should look straight through this node: only air-like
-- and unknown nodes (unloaded map) plus liquids are skipped (the engine default
-- is liquids_pointable = false). Everything else is reported - including
-- bushes, flowers and leaves, which are not pointable in the engine but are
-- exactly what a player wants to identify.
local function point_through(def, name)
    if not def then return true end                 -- unknown (unloaded)
    if name == "air" or name == "ignore" then return true end
    if def.drawtype == "airlike" then return true end
    if def.liquidtype and def.liquidtype ~= "none" then return true end
    return false
end

-- Amanatides & Woo: walk the nodes the ray passes through and return the first
-- one that cannot be pointed through, plus the face normal of the entry
-- (voxel coordinates, so integer positions are the node itself).
local function walk_nodes(eye_pos, dir, range)
    local node = {x = math.floor(eye_pos.x), y = math.floor(eye_pos.y), z = math.floor(eye_pos.z)}
    local step, t_max, t_delta = {}, {}, {}
    for _, axis in ipairs({"x", "y", "z"}) do
        local d = dir[axis] or 0
        if d > 0 then
            step[axis]    = 1
            t_max[axis]   = (math.floor(eye_pos[axis]) + 1 - eye_pos[axis]) / d
            t_delta[axis] = 1 / d
        elseif d < 0 then
            step[axis]    = -1
            t_max[axis]   = (math.floor(eye_pos[axis]) - eye_pos[axis]) / d
            t_delta[axis] = -1 / d
        else
            step[axis]    = 0
            t_max[axis]   = math.huge
            t_delta[axis] = math.huge
        end
    end

    local t, normal = 0, {x = 0, y = 0, z = 0}
    while t <= range do
        local name = minetest.get_node(node).name
        local def = minetest.registered_nodes[name]
        if not point_through(def, name) then
            return {x = node.x, y = node.y, z = node.z}, name, normal
        end
        -- Step into the next node (the axis with the nearest boundary).
        local axis = "x"
        if t_max.y < t_max.x then axis = "y" end
        if t_max.z < t_max[axis] then axis = "z" end
        if t_max[axis] == math.huge then break end       -- ray stays in a plane
        t = t_max[axis]
        t_max[axis] = t_max[axis] + t_delta[axis]
        node[axis] = node[axis] + step[axis]
        normal = {x = 0, y = 0, z = 0}
        normal[axis] = -step[axis]
    end
    return nil
end

-- Public: the node a player is looking at, as a pointed-thing table
-- ({type = "node", under = <node pos>, above = <pos in front of the face>}),
-- or nil. Works with any object that offers get_pos / get_look_dir (and
-- optionally get_properties / get_wielded_item), so it is testable without a
-- connected client.
function is_hints.pointed_node(player)
    local pos = player:get_pos()
    if not pos then return nil end
    local dir = player:get_look_dir()
    if not dir then return nil end
    local props = {}
    if player.get_properties then
        props = player:get_properties() or {}
    end
    local eye_pos = {
        x = pos.x,
        y = pos.y + (props.eye_height or 1.625),
        z = pos.z,
    }
    local node, _, normal = walk_nodes(eye_pos, dir, player_reach(player))
    if not node then return nil end
    return {
        type  = "node",
        under = node,
        above = {x = node.x + normal.x, y = node.y + normal.y, z = node.z + normal.z},
    }
end

-- =========================================================================
-- HUD CREATION (per player)
-- =========================================================================
function is_hints.create_hud(player)
    local name = player:get_player_name()
    local d = { hint_img = {}, hint_txt = {}, hint_bg = {} }

    -- --- Look-at display (top centre) ------------------------------------
    -- Alignment: with the anchor on the top edge, `y = 1` means "inside"
    -- (below the anchor), `x = 0` means centred. `x/y = -1` would push the
    -- element out of the screen.
    d.look_bg = player:hud_add({
        hud_elem_type = "image",
        position  = {x = 0.5, y = 0},
        alignment = {x = 0, y = 1},
        offset    = {x = 0, y = 4},
        text      = "",
        scale     = INFO_BG,
    })
    d.look_img = player:hud_add({
        hud_elem_type = "image",
        position  = {x = 0.5, y = 0},
        alignment = {x = 0, y = 1},
        offset    = {x = 0, y = 8},
        text      = "",
        scale     = ICON_SCALE,
    })
    d.look_txt = player:hud_add({
        hud_elem_type = "text",
        position  = {x = 0.5, y = 0},
        alignment = {x = 0, y = 1},
        offset    = {x = 0, y = 54},
        text      = "",
        number    = 0xFFFFFF,
        size      = TEXT_SIZE,
    })

    -- --- Hint stack (bottom left, readable) -------------------------------
    for i = 1, HINT_SLOTS do
        -- Row 1 is the newest hint and sits on top of the stack, older rows
        -- below it. Alignment `1` means "inside" (to the right of / below the
        -- anchor), so the offsets are measured up from the bottom left corner.
        local y = -(6 + (HINT_SLOTS - i + 1) * HINT_ROW_H)
        d.hint_bg[i] = player:hud_add({
            hud_elem_type = "image",
            position  = {x = 0, y = 1},
            alignment = {x = 1, y = 1},
            offset    = {x = 8, y = y},
            text      = "",
            scale     = BG_SCALE,
        })
        d.hint_img[i] = player:hud_add({
            hud_elem_type = "image",
            position  = {x = 0, y = 1},
            alignment = {x = 1, y = 1},
            offset    = {x = 16, y = y + 2},
            text      = "",
            scale     = ROW_ICON,
        })
        d.hint_txt[i] = player:hud_add({
            hud_elem_type = "text",
            position  = {x = 0, y = 1},
            alignment = {x = 1, y = 1},
            offset    = {x = 42, y = y + 5},
            text      = "",
            number    = 0xFFFFFF,
            size      = TEXT_SIZE,
        })
    end

    hud[name] = d
end

-- Public: set up the HUD and the hint state for a player (called on join).
-- Separate from the hook so the load-time self test can use it with a stand-in
-- player object instead of running every other mod's join callback too.
function is_hints.register_player(player)
    is_hints.create_hud(player)
    hint_state[player:get_player_name()] = { list = {} }
end

minetest.register_on_joinplayer(function(player)
    is_hints.register_player(player)
end)

minetest.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    hud[name] = nil
    hint_state[name] = nil
end)

-- =========================================================================
-- HINT STACK RENDERING
-- =========================================================================
local function render_hints(name)
    local d = hud[name]
    local st = hint_state[name]
    if not d or not st then return end
    local player = minetest.get_player_by_name(name)
    if not player then return end

    for i = 1, HINT_SLOTS do
        local h = st.list[i]
        if h then
            player:hud_change(d.hint_bg[i], "text", SLOT_BG_TEX)
            player:hud_change(d.hint_bg[i], "scale",
                {x = plate_width(h.text, TEXT_SIZE.x) / 16, y = BG_SCALE.y})
            player:hud_change(d.hint_txt[i], "text", h.text)
            player:hud_change(d.hint_txt[i], "number", h.color)
            player:hud_change(d.hint_img[i], "text", h.icon or FALLBACK_ICON)
        else
            player:hud_change(d.hint_bg[i], "text", "")
            player:hud_change(d.hint_txt[i], "text", "")
            player:hud_change(d.hint_img[i], "text", "")
        end
    end
end

-- Add (or ignore a duplicate of) a hint. Newest hints appear at the top.
local function add_hint(name, id, color, icon, text)
    local st = hint_state[name]
    if not st then return end
    for _, h in ipairs(st.list) do
        if h.id == id then return end -- already shown, do not spam
    end
    table.insert(st.list, 1, {
        id      = id,
        color   = color,
        icon    = icon,
        text    = text,
        expires = minetest.get_us_time() / 1000000 + HINT_DURATION,
    })
    -- Never exceed the number of slots.
    while #st.list > HINT_SLOTS do
        table.remove(st.list)
    end
    minetest.sound_play(HINT_SOUND, {to_player = name, gain = 0.5}, true)
    render_hints(name)
end

-- =========================================================================
-- LOOK-AT DISPLAY UPDATE
-- =========================================================================
-- Public: refresh the look-at display for one player (called by the main loop).
function is_hints.update_lookat(player)
    local name = player:get_player_name()
    local d = hud[name]
    if not d then return end

    local pointed = is_hints.pointed_node(player)
    if not pointed or pointed.type ~= "node" or not pointed.under then
        -- Hintergrundplatte mit ausblenden: sonst bleibt ein leerer Rahmen
        -- stehen, wenn man in den Himmel oder auf Luft schaut.
        player:hud_change(d.look_img, "text", "")
        player:hud_change(d.look_txt, "text", "")
        player:hud_change(d.look_bg, "text", "")
        return
    end

    local node_pos = pointed.under
    local node_name = minetest.get_node(node_pos).name
    local def = minetest.registered_nodes[node_name]
    if not def or def.drawtype == "airlike" or node_name == "air"
            or node_name == "ignore" then
        player:hud_change(d.look_img, "text", "")
        player:hud_change(d.look_txt, "text", "")
        player:hud_change(d.look_bg, "text", "")
        return
    end

    -- Name
    local display_name = def.description
    if not display_name or display_name == "" then
        display_name = node_name
    end

    -- Texture
    local tex = node_texture(node_name) or ""
    player:hud_change(d.look_img, "text", tex)

    -- Mining level (derived, see mining_level())
    local level = mining_level(node_name) or 0
    local info = S("Mining level: ") .. mining_label(level) ..
                 " (" .. level .. ")"

    -- Optional soil score (is_plants). Silently omitted when absent.
    local soil = soil_score(node_pos)
    if soil then
        info = info .. "  |  " .. S("Soil: ") .. soil .. "/20"
    end

    player:hud_change(d.look_txt, "text", display_name .. "\n" .. info)
    player:hud_change(d.look_bg, "text", INFO_BG_TEX)
    player:hud_change(d.look_bg, "scale",
        {x = plate_width(display_name .. "\n" .. info, TEXT_SIZE.x) / 16, y = INFO_BG.y})
end

-- =========================================================================
-- HINT CONDITION EVALUATION
-- =========================================================================
local function evaluate_hints(player)
    local name = player:get_player_name()
    local meta = player:get_meta()

    -- Temperature (is_gui: survival_temp, 0..20, 10 = optimal) -------------
    local temp = meta:get_float("survival_temp")
    if meta:contains("survival_temp") then
        if temp >= TEMP_HOT then
            add_hint(name, "too_hot", 0xFF5500, "fire_basic_flame.png",
                S("Too hot! Jump into water, look for shade, move to a colder biome, or craft cooling armor."))
        elseif temp <= TEMP_COLD then
            add_hint(name, "too_cold", 0x55CCFF, "default_torch_on_floor_animated.png",
                S("Too cold! Get out of the water, light a torch or fire, stand near a furnace, or move to a warmer biome."))
        end
    end

    -- Thirst (is_gui: survival_thirst) -----------------------------------
    if meta:contains("survival_thirst") and meta:get_int("survival_thirst") <= THIRST_LOW then
        add_hint(name, "thirst", 0x3399FF, "vessels_drinking_glass.png",
            S("Thirsty! Drink from a water bottle, or sneak while standing in water to drink directly."))
    end

    -- Hunger (is_gui: survival_hunger) ----------------------------------
    if meta:contains("survival_hunger") and meta:get_int("survival_hunger") <= HUNGER_LOW then
        add_hint(name, "hunger", 0xFFCC00, "default_apple.png",
            S("Hungry! Eat food such as apples, bread, or cooked meat."))
    end

    -- Oxygen / breath ----------------------------------------------------
    if player:get_breath() <= BREATH_LOW then
        add_hint(name, "oxygen", 0x66FFFF, "default_water.png",
            S("Out of air! Surface now to breathe."))
    end

    -- Health -------------------------------------------------------------
    if player:get_hp() > 0 and player:get_hp() <= HEALTH_LOW then
        add_hint(name, "low_health", 0xFF3333, "heart_full.png",
            S("Low health! Eat food to heal, avoid hazards and retreat to safety."))
    end

    -- Pressure: the thresholds come from is_gas itself, so the display can
    -- never disagree with the game rule (1.2 bar kills without a regulator,
    -- 0.7 bar and below does damage). "survival_pressure" is bar * 100.
    -- The old fixed 80 (= 0.8 bar) warned at normal sea-level air - wrong.
    if meta:contains("survival_pressure") then
        local bar = meta:get_int("survival_pressure") / 100
        local high = tonumber(is_gas and is_gas.HIGH_PRESSURE_KILL) or 1.2
        local low  = tonumber(is_gas and is_gas.LOW_PRESSURE_DAMAGE) or 0.7
        local regulated = is_gas and is_gas.has_regulator and is_gas.has_regulator(player)
        if bar > high and not regulated then
            add_hint(name, "pressure_high", 0xCC66FF, FALLBACK_ICON,
                S("Pressure too high! Use a pressure regulator or leave the sealed room."))
        elseif bar <= low then
            add_hint(name, "pressure_low", 0x66CCFF, FALLBACK_ICON,
                S("Pressure too low! Put on a spacesuit or leave the area."))
        end
    end
    if meta:contains("survival_radiation") and meta:get_int("survival_radiation") >= 50 then
        add_hint(name, "radiation", 0x99FF33, FALLBACK_ICON,
            S("Radiation detected! Leave the area or equip proper shielding."))
    end
end

-- =========================================================================
-- MAIN LOOP
-- =========================================================================
local lookat_timer = 0
local hints_timer  = 0

-- Public: one update tick for a single player. Deliberately separate from the
-- globalstep so the load-time self test can run this path without a connected
-- client - a stale call in here (a local that was renamed to a public function)
-- is exactly what aborted the server twice.
function is_hints.step_player(player, do_lookat, do_hints)
    local name = player:get_player_name()

    if do_lookat then
        is_hints.update_lookat(player)
    end

    if do_hints then
        evaluate_hints(player)

        -- Expire old hints, then redraw the stack.
        local st = hint_state[name]
        if st then
            local now = minetest.get_us_time() / 1000000
            local changed = false
            for i = #st.list, 1, -1 do
                if st.list[i].expires <= now then
                    table.remove(st.list, i)
                    changed = true
                end
            end
            if changed then render_hints(name) end
        end
    end
end

minetest.register_globalstep(function(dtime)
    lookat_timer = lookat_timer + dtime
    hints_timer  = hints_timer + dtime

    local do_lookat = lookat_timer >= LOOKAT_PERIOD
    local do_hints  = hints_timer >= HINTS_PERIOD
    if not do_lookat and not do_hints then return end
    if do_lookat then lookat_timer = 0 end
    if do_hints  then hints_timer = 0 end

    for _, player in ipairs(minetest.get_connected_players()) do
        is_hints.step_player(player, do_lookat, do_hints)
    end
end)

minetest.log("action", "[is_hints] Loaded: look-at display (top centre) + hint system (top right).")
