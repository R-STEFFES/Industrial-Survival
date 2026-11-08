-- =======================================================================
-- is_industry - GROW LIGHT (5 TIERS)
--
-- An electric lamp that accelerates plant growth in a radius around it,
-- up to 250% of normal sunlight speed at tier 5. It follows the standard
-- energy convention (is_energy_consumer, meta "energy"/"max_energy").
--
-- Integration with the (optional) is_plants mod:
--   is_plants.boost_growth(pos, factor)  -> speed up the plant at <pos>
-- The call is guarded: without is_plants the light runs and shows status
-- but has no growth effect (see README).
-- =======================================================================

local S = minetest.get_translator("is_industry")

-- tier: radius (blocks), factor (growth multiplier), usage (EU/s), light level
local tiers = {
    { radius = 4,  factor = 1.30, usage = 5,   light = 12 },
    { radius = 6,  factor = 1.60, usage = 12,  light = 13 },
    { radius = 8,  factor = 1.90, usage = 25,  light = 14 },
    { radius = 10, factor = 2.20, usage = 50,  light = 14 },
    { radius = 12, factor = 2.50, usage = 100, light = 14 },
}

-- Nodes that count as plants for the boost. is_plants marks its crop nodes
-- with the "is_plants_crop" group; "plant"/"sapling" cover other plant mods.
local PLANT_GROUPS = { "group:is_plants_crop", "group:plant", "group:sapling" }

local function find_plants(pos, radius)
    local minp = { x = pos.x - radius, y = pos.y - radius, z = pos.z - radius }
    local maxp = { x = pos.x + radius, y = pos.y + radius, z = pos.z + radius }
    return minetest.find_nodes_in_area(minp, maxp, PLANT_GROUPS)
end

-- Accelerate the plants around pos.
--  * Preferred: a dedicated is_plants.boost_growth(pos, factor) hook.
--  * Fallback for the current is_plants: it already reacts to the real light
--    level the lamp emits, and we additionally trigger its own growth tick at
--    a controlled rate so the total speed really reaches <factor>.
--  * Without is_plants: no-op (the lamp still lights the area).
local function boost_area(pos, radius, factor, meta)
    if not is_plants then
        return 0
    end

    local positions = find_plants(pos, radius)
    if #positions == 0 then
        return 0
    end

    if is_plants.boost_growth then
        for _, p in ipairs(positions) do
            is_plants.boost_growth(p, factor)
        end
        return #positions
    end

    if is_plants.grow_tick and is_plants.crop_of_node then
        -- One grow_tick advances a full is_plants.tick second of growth, so we
        -- need (factor-1)/tick extra ticks per second. Accumulate the fraction.
        local tick = is_plants.tick or 5
        local acc = meta:get_float("acc") + (factor - 1) / tick
        local calls = 0
        while acc >= 1 do
            acc = acc - 1
            calls = calls + 1
        end
        meta:set_float("acc", acc)

        for _ = 1, calls do
            for _, p in ipairs(positions) do
                local node = minetest.get_node(p)
                local crop = is_plants.crop_of_node(node.name)
                if crop then
                    is_plants.grow_tick(p, crop)
                end
            end
        end
        return #positions
    end

    return 0
end

local function update_formspec(pos, tier)
    local meta = minetest.get_meta(pos)
    local energy = meta:get_int("energy")
    local max_energy = meta:get_int("max_energy")
    local boost = meta:get_int("boosted_plants")

    local fs = "size[8,6]" ..
        "label[0.5,0.5;" .. S("--- GROW LIGHT ---") .. "]" ..
        "label[0.5,1.1;" .. S("Tier: ") .. tier .. "]" ..
        "label[0.5,1.6;" .. S("Growth boost: ") .. math.floor(tiers[tier].factor * 100 + 0.5) .. " %]" ..
        "label[0.5,2.1;" .. S("Radius: ") .. tiers[tier].radius .. " " .. S("blocks") .. "]" ..
        "label[0.5,2.6;" .. S("Energy: ") .. energy .. " / " .. max_energy .. " EU]" ..
        "label[0.5,3.1;" .. S("Plants supplied: ") .. boost .. "]" ..
        "box[0.5,3.6;7,0.3;#333333]"

    if max_energy > 0 and energy > 0 then
        fs = fs .. "box[0.5,3.6;" .. (energy / max_energy * 7) .. ",0.3;#ffff00]"
    end

    fs = fs ..
        "list[current_player;main;0,4.2;8,2;]" ..
        "listring[current_player;main]"

    meta:set_string("formspec", fs)
end

local function register_grow_light(tier)
    local data = tiers[tier]
    local base_name = "is_industry:grow_light_" .. tier
    local active_name = base_name .. "_active"

    local def = {
        description = S("Grow Light") .. " (Tier " .. tier .. ")",
        tiles = { "is_industry_grow_light_" .. tier .. ".png" },
        groups = { cracky = 2, technic_machine = 1, machine_power = 1, grow_light = tier },
        is_energy_consumer = true,
        light_source = 6, -- dim while idle

        on_construct = function(pos)
            local meta = minetest.get_meta(pos)
            meta:set_int("energy", 0)
            meta:set_int("max_energy", data.usage * 30)
            meta:set_int("tier", tier)
            meta:set_int("boosted_plants", 0)
            meta:set_string("infotext", S("Grow Light") .. " " .. tier .. ": " .. S("Ready."))
            update_formspec(pos, tier)
        end,

        on_timer = function(pos, elapsed)
            local meta = minetest.get_meta(pos)
            local energy = meta:get_int("energy")
            local node = minetest.get_node(pos)

            if energy >= data.usage then
                energy = energy - data.usage
                local boosted = boost_area(pos, data.radius, data.factor, meta)
                meta:set_int("boosted_plants", boosted)
                meta:set_string("infotext", S("Grow Light") .. " " .. tier .. ": " ..
                    S("Active") .. " (" .. math.floor(data.factor * 100 + 0.5) .. " %, " .. boosted .. " " .. S("plants") .. ")")
                if node.name ~= active_name then
                    minetest.swap_node(pos, { name = active_name })
                end
            else
                meta:set_int("boosted_plants", 0)
                meta:set_string("infotext", S("Grow Light") .. " " .. tier .. ": " ..
                    S("No power! (") .. energy .. " EU)")
                if node.name ~= base_name then
                    minetest.swap_node(pos, { name = base_name })
                end
            end

            meta:set_int("energy", energy)
            update_formspec(pos, tier)
            return energy > 0
        end,
    }

    minetest.register_node(base_name, def)
    table.insert(is_industry.machine_nodes, base_name)

    local adef = table.copy(def)
    adef.groups = table.copy(def.groups)
    adef.groups.not_in_creative_inventory = 1
    adef.light_source = data.light
    minetest.register_node(active_name, adef)
    table.insert(is_industry.machine_nodes, active_name)
end

for tier = 1, 5 do
    register_grow_light(tier)
end
