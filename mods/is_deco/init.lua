-- =========================================================================
-- is_deco/init.lua
-- Industrial Survival Decoration
-- Lamps, wall posters, furniture and the daily "toilet break" mechanic.
-- =========================================================================

local S = minetest.get_translator("is_deco")

is_deco = {}

-- is_plants is only an *optional* dependency. We never assume it is loaded.
is_deco.have_plants = (minetest.get_modpath("is_plants") ~= nil)

-------------------------------------------------------------------------------
-- 1. LAMPS
-------------------------------------------------------------------------------
-- 1a. Cave crystal lamp: a solid block that glows like a cave crystal.
minetest.register_node("is_deco:crystal_lamp", {
    description = S("Cave Crystal Lamp"),
    tiles = {"is_deco_crystal_lamp.png"},
    paramtype = "light",
    groups = {cracky = 2, decorative_lamp = 1},
    light_source = 12,
    sounds = default.node_sound_glass_defaults(),
})

-- 1b. Torch lamp: looks like a solid block, but glows like a torch.
minetest.register_node("is_deco:torch_lamp", {
    description = S("Torch Lamp"),
    tiles = {"is_deco_torch_lamp.png"},
    paramtype = "light",
    groups = {cracky = 2, decorative_lamp = 1},
    light_source = 13,   -- same light level as a torch
    sounds = default.node_sound_stone_defaults(),
})

-- 1c. Glowstone lamp: a very bright block.
minetest.register_node("is_deco:glowstone_lamp", {
    description = S("Glowstone Lamp"),
    tiles = {"is_deco_glowstone_lamp.png"},
    paramtype = "light",
    groups = {cracky = 2, decorative_lamp = 1},
    light_source = minetest.LIGHT_MAX,   -- 14, maximum brightness
    sounds = default.node_sound_glass_defaults(),
})

-- 1d. Mesecon lamp: a crystal lamp with a mesecon in its centre which can be
--     switched on and off with the mesecons API (effector).
mesecon.register_node("is_deco:mese_lamp", {
    description = S("Mesecon Crystal Lamp"),
    paramtype = "light",
    sounds = default.node_sound_glass_defaults(),
    on_blast = mesecon.on_blastnode,
}, {
    -- OFF state
    tiles = {"is_deco_mese_lamp_off.png"},
    inventory_image = "is_deco_mese_lamp_off.png",
    wield_image = "is_deco_mese_lamp_off.png",
    groups = {cracky = 2, mesecon_effector_off = 1},
    light_source = 0,
    mesecons = {effector = {
        action_on = function(pos, node)
            minetest.swap_node(pos, {name = "is_deco:mese_lamp_on", param2 = node.param2})
        end,
        rules = mesecon.rules.alldirs,
    }},
}, {
    -- ON state
    tiles = {"is_deco_mese_lamp_on.png"},
    groups = {cracky = 2, not_in_creative_inventory = 1, mesecon_effector_on = 1},
    light_source = minetest.LIGHT_MAX,   -- 14
    drop = "is_deco:mese_lamp_off",
    mesecons = {effector = {
        action_off = function(pos, node)
            minetest.swap_node(pos, {name = "is_deco:mese_lamp_off", param2 = node.param2})
        end,
        rules = mesecon.rules.alldirs,
    }},
})

-------------------------------------------------------------------------------
-- 2. WALL POSTERS (64x32 pixel pictures, hung on walls)
-------------------------------------------------------------------------------
-- Die Poster/Gemaelde liegen in paintings.lua (1x1 und 1x2, mit Rahmen).

-------------------------------------------------------------------------------
-- 3. FURNITURE (chair and table are plain cube placeholders, as requested)
-------------------------------------------------------------------------------
minetest.register_node("is_deco:chair", {
    description = S("Decorative Chair"),
    tiles = {"is_deco_chair.png"},
    paramtype = "light",
    groups = {choppy = 2, deco_furniture = 1},
    sounds = default.node_sound_wood_defaults(),
})

minetest.register_node("is_deco:table", {
    description = S("Decorative Table"),
    tiles = {"is_deco_table.png"},
    paramtype = "light",
    groups = {choppy = 2, deco_furniture = 1},
    sounds = default.node_sound_wood_defaults(),
})

-- 3c. Toilet: a decorative node that fills a container with liquid fertilizer.
--     There is no free fluid node, so liquid fertilizer is an item variant.
is_deco.containers = {
    ["bucket:bucket_empty"]  = true,
    ["vessels:glass_bottle"] = true,
}

minetest.register_node("is_deco:toilet", {
    description = S("Toilet"),
    tiles = {"is_deco_toilet.png"},
    paramtype = "light",
    groups = {choppy = 2, deco_furniture = 1},
    sounds = default.node_sound_stone_defaults(),
    -- Rechtsklick: mit einem Behaelter Fluessigduenger abfuellen, sonst setzt
    -- sich der Spieler drauf (Vorgabe Raphael, 08.11.: keine eigene Taste, die
    -- Taste K ist der Flugmodus).
    on_rightclick = function(pos, node, clicker, itemstack, pointed_thing)
        if not clicker or not clicker:is_player() then return itemstack end
        local name = clicker:get_player_name()
        local wield = clicker:get_wielded_item()
        if is_deco.containers[wield:get_name()] then
            is_deco.behaelter_fuellen(clicker)
        elseif is_deco.sitzt(clicker) then
            is_deco.aufstehen(clicker)
        else
            is_deco.hinsetzen(clicker, pos, node)
        end
        return itemstack
    end,
    on_use = function(itemstack, user, pointed_thing)
        if not user or not user:is_player() then return itemstack end
        local wield = user:get_wielded_item()
        if is_deco.containers[wield:get_name()] then
            is_deco.behaelter_fuellen(user)
        else
            minetest.chat_send_player(user:get_player_name(),
                S("Right-click the toilet to sit down, or hold a bucket or glass bottle to collect liquid fertilizer."))
        end
        return itemstack
    end,
})

-------------------------------------------------------------------------------
-- 4. FERTILIZER ITEMS
-------------------------------------------------------------------------------
-- 4a. Solid bio fertilizer. Prefer is_plants:bio_fertilizer when available.
if minetest.registered_items["is_plants:bio_fertilizer"] then
    is_deco.bio_fertilizer = "is_plants:bio_fertilizer"
else
    is_deco.bio_fertilizer = "is_deco:bio_fertilizer"
    minetest.register_craftitem("is_deco:bio_fertilizer", {
        description = S("Bio Fertilizer"),
        inventory_image = "is_deco_bio_fertilizer.png",
        on_use = function(itemstack, user, pointed_thing)
            -- Grow a plant on the pointed node if is_plants is not handling it.
            if pointed_thing and pointed_thing.type == "node" then
                local p = pointed_thing.under
                local n = minetest.get_node(p)
                if n and n.name == "default:dirt_with_grass" then
                    minetest.set_node(p, {name = "default:dirt_with_grass"})
                end
            end
            itemstack:take_item(1)
            return itemstack
        end,
    })
end

-- 4b. Liquid fertilizer (item variant, since there is no free fluid node).
minetest.register_craftitem("is_deco:liquid_fertilizer", {
    description = S("Canister of Liquid Fertilizer"),
    inventory_image = "is_deco_liquid_fertilizer.png",
})

-------------------------------------------------------------------------------
-- 5. TOILET-BREAK MECHANIC
-------------------------------------------------------------------------------
-- Rules implemented:
--   * Once per in-game day (24 in-game hours), a message appears in chat:
--     "Toilet break needed - sit down on a toilet" (the exact wording is the
--     German translation of this source string).
--   * It only triggers if the player ate something during that in-game day
--     (detected with minetest.register_on_item_eat).
--   * Only online time counts - a full in-game day of *connected* playtime.
--   * Reagiert niemand, meldet sich der Chat: "Toilet break needed - sit down
--     on a toilet". Kein Tastenkürzel mehr: die Taste K ist der Flugmodus
--     (Vorgabe Raphael, 08.11.2026). Der Spieler setzt sich per Rechtsklick
--     auf eine Toilette.
--   * Sitzt er dort, wird der Gang nach zwei Sekunden erledigt: an seiner
--     Stelle entsteht ein Dünger-Item.
--   * Aufstehen: Sneak oder Rechtsklick.

-- One real day lasts 24*3600/time_speed seconds (see engine settingtypes:
-- time_speed 72 => 20 min per day, 1 => 24 h per day).
local time_speed = tonumber(minetest.settings:get("time_speed")) or 72
if time_speed <= 0 then time_speed = 72 end
local DAY_SECONDS = 24 * 3600 / time_speed
local GRACE_SECONDS = 300   -- 5 minutes to react
local SITZ_DAUER = 2        -- seconds on the toilet before it happens

is_deco.toilet_state = {}

local function get_state(name)
    local st = is_deco.toilet_state[name]
    if not st then
        st = {
            accum = 0,        -- accumulated online seconds in the current day
            ate = false,      -- did the player eat during the current day?
            pending = false,  -- is a toilet break currently requested?
            deadline = 0,     -- gametime at which the request auto-fires
            sitzen = false,   -- is the player sitting on a toilet?
            sitz_seit = 0,    -- gametime when he sat down
            seat = nil,       -- the invisible seat entity while sitting
        }
        is_deco.toilet_state[name] = st
    end
    return st
end

local function deliver(name, player)
    local pos = player:get_pos()
    if pos then
        -- "an seiner Stelle entsteht ein Duenger-Item"
        minetest.add_item(pos, is_deco.bio_fertilizer)
    end
    minetest.chat_send_player(name,
        S("You used the toilet. It produced fertilizer."))
end

-------------------------------------------------------------------------------
-- SITZEN
-------------------------------------------------------------------------------
-- Luanti kennt keine Sitzpose. Wie Möbel-Mods es machen, wird der Spieler auf
-- die Sitzfläche gestellt und an einen unsichtbaren Anker gehängt; so rutscht
-- er nicht weg und steht per Sneak wieder auf.
local SITZ_ENTITY = "is_deco:toilet_seat"

minetest.register_entity(SITZ_ENTITY, {
    initial_properties = {
        visual = "sprite",
        textures = {"blank.png"},
        visual_size = {x = 0.0, y = 0.0},
        physical = false,
        collide_with_objects = false,
        pointable = false,
        collisionbox = {0, 0, 0, 0, 0, 0},
        static_save = false,
        automatic_rotate = 0,
        hp_max = 1,
    },
    on_rightclick = function(self, clicker)
        if clicker and clicker:is_player() then is_deco.aufstehen(clicker) end
    end,
    on_punch = function(self, puncher)
        if puncher and puncher:is_player() then is_deco.aufstehen(puncher) end
    end,
})

function is_deco.sitzt(player)
    local st = is_deco.toilet_state[player:get_player_name()]
    return st ~= nil and st.sitzen == true
end

function is_deco.hinsetzen(player, pos)
    local name = player:get_player_name()
    local st = get_state(name)
    if st.sitzen then return end

    -- Anker in der Mitte der Toilette, Spieler 0.4 darüber (Sitzfläche)
    local seat = minetest.add_entity({x = pos.x + 0.5, y = pos.y + 0.5, z = pos.z + 0.5}, SITZ_ENTITY)
    if seat then
        player:set_attach(seat, "", {x = 0, y = 4, z = 0}, {x = 0, y = 0, z = 0})
        st.seat = seat
    end
    st.sitzen = true
    st.sitz_seit = minetest.get_gametime()

    if st.pending then
        minetest.chat_send_player(name, S("You sit down on the toilet..."))
    else
        minetest.chat_send_player(name, S("You sit down on the toilet. Nothing is due right now."))
    end
end

function is_deco.aufstehen(player)
    local name = player:get_player_name()
    local st = is_deco.toilet_state[name]
    if not st or not st.sitzen then return end
    if st.seat then
        st.seat:remove()
        st.seat = nil
    end
    st.sitzen = false
    player:set_detach()
end

function is_deco.behaelter_fuellen(player)
    local name = player:get_player_name()
    local wield = player:get_wielded_item()
    if not is_deco.containers[wield:get_name()] then return end
    wield:take_item(1)
    player:set_wielded_item(wield)
    local leftover = player:get_inventory():add_item("main",
        ItemStack("is_deco:liquid_fertilizer"))
    if not leftover:is_empty() then
        minetest.add_item(player:get_pos(), leftover)
    end
    minetest.chat_send_player(name,
        S("The toilet filled your container with liquid fertilizer."))
end

-- Detect that the player ate something.
minetest.register_on_item_eat(function(hp_change, replace_with_item, itemstack, user, pointed_thing)
    if user and user:is_player() then
        get_state(user:get_player_name()).ate = true
    end
    -- return nothing => normal eating behaviour is kept
end)

-- Main loop: accumulate online time, fire the prompt once per day, watch the
-- toilet. No key is bound - sitting down is the trigger.
minetest.register_globalstep(function(dtime)
    local gt = minetest.get_gametime()
    for _, player in ipairs(minetest.get_connected_players()) do
        local name = player:get_player_name()
        local st = get_state(name)

        -- Aufstehen per Sneak (Taste K bleibt frei: das ist der Flugmodus)
        if st.sitzen and player:get_player_control().sneak then
            is_deco.aufstehen(player)
        end

        if st.pending and st.sitzen and gt >= st.sitz_seit + SITZ_DAUER then
            st.pending = false
            is_deco.aufstehen(player)
            deliver(name, player)
        elseif st.pending and not st.sitzen and gt >= st.deadline then
            -- 5 minutes are over: it happens automatically
            st.pending = false
            deliver(name, player)
        elseif not st.pending then
            st.accum = st.accum + dtime
            if st.accum >= DAY_SECONDS then
                st.accum = st.accum - DAY_SECONDS
                if st.ate then
                    st.ate = false
                    st.pending = true
                    st.deadline = gt + GRACE_SECONDS
                    minetest.chat_send_player(name,
                        S("Toilet break needed - sit down on a toilet."))
                end
            end
        end
    end
end)

-- Reset transient state when a player leaves (offline time must not count).
minetest.register_on_leaveplayer(function(player)
    is_deco.toilet_state[player:get_player_name()] = nil
end)

-- Chat-command fallback (always available, e.g. when no toilet is at hand).
minetest.register_chatcommand("toilet", {
    description = S("Use the toilet (alternative to sitting down)"),
    func = function(name)
        local st = get_state(name)
        local player = minetest.get_player_by_name(name)
        if st.pending and player then
            st.pending = false
            if st.sitzen then is_deco.aufstehen(player) end
            deliver(name, player)
            return true, S("You used the toilet.")
        end
        return false, S("No toilet break is pending right now.")
    end,
})

-------------------------------------------------------------------------------
-- 6. RECIPES
-------------------------------------------------------------------------------
dofile(minetest.get_modpath("is_deco") .. "/paintings.lua")
dofile(minetest.get_modpath("is_deco") .. "/recipes.lua")

print("[is_deco] Lamps, posters, furniture and toilet system loaded "
    .. "(is_plants " .. (is_deco.have_plants and "found" or "not found") .. ").")
