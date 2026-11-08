-- is_plants/plants.lua
-- Field crops: wheat, maize, onion, carrot, potato.
--
-- Growth model
-- ------------
-- Every plant node carries its genes (from its seed) in node metadata and
-- runs on a node timer. Each tick a growth factor between 0 and 1 is
-- computed from the soil fertility (0..20), the temperature (°C) and the
-- light level. That factor is accumulated into "progress"; when enough
-- progress is collected the plant advances one stage and consumes
-- nutrients from the soil below (how much depends on the seed's genes).
--
-- A plant dies early when the soil is totally over-fertilised (level 20).
-- Sown too early, a seedling that freezes at night turns into a
-- "Death Bush" (see the frost ABM below).

local S = minetest.get_translator("is_plants")

is_plants.tick = 5 -- seconds between growth evaluations

-------------------------------------------------------------------------------
-- Crop definitions
-------------------------------------------------------------------------------

-- Each crop: display name, produce item, seed item, number of growth
-- stages, ideal seconds per stage, maximum yield, preferred temperature,
-- nutrient hunger range and the soils it accepts.
is_plants.crops = {
    wheat = {
        name = "wheat",
        desc = S("Wheat"),
        seed_desc = S("Wheat Seeds"),
        produce = "is_plants:wheat",
        seed_item = "is_plants:wheat_seed",
        seed_color = "#d8b24a",
        stages = 5,
        cycle_time = 150,
        yield_max = 5,
        optimal_temp = 15,
        hunger_min = 2,
        hunger_max = 6,
        allowed_soils = {loam = true},
    },
    corn = {
        name = "corn",
        desc = S("Maize"),
        seed_desc = S("Maize Seeds"),
        produce = "is_plants:corn",
        seed_item = "is_plants:corn_seed",
        seed_color = "#e8c84a",
        stages = 5,
        cycle_time = 200,
        yield_max = 6,
        optimal_temp = 22,
        hunger_min = 2,
        hunger_max = 8,
        allowed_soils = {loam = true},
    },
    onion = {
        name = "onion",
        desc = S("Onion"),
        seed_desc = S("Onion Seeds"),
        produce = "is_plants:onion",
        seed_item = "is_plants:onion_seed",
        seed_color = "#c8a060",
        stages = 4,
        cycle_time = 120,
        yield_max = 4,
        optimal_temp = 15,
        hunger_min = 1,
        hunger_max = 4,
        allowed_soils = {clay = true}, -- special soil: clay only
    },
    carrot = {
        name = "carrot",
        desc = S("Carrot"),
        seed_desc = S("Carrot Seeds"),
        produce = "is_plants:carrot",
        seed_item = "is_plants:carrot_seed",
        seed_color = "#e08030",
        stages = 4,
        cycle_time = 130,
        yield_max = 4,
        optimal_temp = 14,
        hunger_min = 1,
        hunger_max = 4,
        allowed_soils = {loam = true, sand = true},
    },
    potato = {
        name = "potato",
        desc = S("Potato"),
        seed_desc = S("Seed Potatoes"),
        produce = "is_plants:potato",
        seed_item = "is_plants:potato_seed",
        seed_color = "#c8b090",
        stages = 4,
        cycle_time = 140,
        yield_max = 5,
        optimal_temp = 13,
        hunger_min = 2,
        hunger_max = 5,
        allowed_soils = {loam = true},
    },
}

-- Look up a crop by its plant node name (is_plants:<crop>_<stage>).
function is_plants.crop_of_node(name)
    local cname = name:match("^is_plants:(%a+)_%d+$")
    if cname then
        return is_plants.crops[cname]
    end
    return nil
end

-------------------------------------------------------------------------------
-- Helpers
-------------------------------------------------------------------------------

-- Give an ItemStack to a player, dropping the remainder at pos.
function is_plants.give(player, stack, pos)
    if stack:is_empty() then return end
    if player and player:get_inventory() then
        local leftover = player:get_inventory():add_item("main", stack)
        if not leftover:is_empty() and pos then
            minetest.add_item(pos, leftover)
        end
    elseif pos then
        minetest.add_item(pos, stack)
    end
end

-- Build a seed ItemStack that carries the given genes.
function is_plants.make_seed(crop, g, count)
    local stack = ItemStack(crop.seed_item .. " " .. (count or 1))
    is_plants.genetics.apply_to_itemstack(stack, crop, g)
    return stack
end

-------------------------------------------------------------------------------
-- Growth logic
-------------------------------------------------------------------------------

-- Combined growth factor from soil score, temperature and light.
function is_plants.growth_factor(g, level, temp, light)
    -- Soil fertility.
    local sf
    local smin, smax = g.score_min, g.score_max
    if level <= 1 then
        sf = 0 -- barren ground: nothing grows
    elseif level < smin or level > smax then
        sf = 0.08 -- outside the plant's window: very slow
    else
        local mid = (smin + smax) / 2
        local half = (smax - smin) / 2
        local peak = (half <= 0) and 1 or (1 - math.abs(level - mid) / half)
        sf = 0.25 + 0.75 * peak
    end

    -- Temperature (must be above 0 °C to grow at all).
    local tf
    if temp <= 0 then
        tf = 0
    else
        local tmin, tmax = g.temp_min, g.temp_max
        if temp < tmin then
            tf = 0.3
        elseif temp > tmax then
            tf = math.max(0.1, 1 - (temp - tmax) / 30)
        else
            local mid = (tmin + tmax) / 2
            local half = math.max(0.5, (tmax - tmin) / 2)
            tf = 0.4 + 0.6 * (1 - math.abs(temp - mid) / half)
        end
    end

    -- Light.
    local lf
    local lmin, lmax = g.light_min, g.light_max
    if light < lmin then
        lf = 0.2
    elseif light > lmax then
        lf = 0.9
    else
        local mid = (lmin + lmax) / 2
        local half = math.max(1, (lmax - lmin) / 2)
        lf = 0.5 + 0.5 * (1 - math.abs(light - mid) / half)
    end

    return sf * tf * lf
end

-- Replace a failing plant with a dead bush.
function is_plants.kill(pos)
    minetest.set_node(pos, {name = "is_plants:death_bush"})
end

-- One growth evaluation for a plant at pos.
function is_plants.grow_tick(pos, crop)
    local node = minetest.get_node(pos)
    if minetest.get_item_group(node.name, "is_plants_crop") == 0 then
        return
    end
    local meta = minetest.get_meta(pos)
    local g = is_plants.genetics.deserialize(meta:get_string("genes"))
    if not g then
        g = is_plants.genetics.new_wild(crop)
        meta:set_string("genes", is_plants.genetics.serialize(g))
    end

    local stage = meta:get_int("stage")
    if stage <= 0 then
        stage = 1
        meta:set_int("stage", stage)
    end
    if stage >= crop.stages then
        return -- already mature, stop growing
    end

    local spos = {x = pos.x, y = pos.y - 1, z = pos.z}
    local stype, level = is_plants.get_soil(spos)

    -- No valid soil below: the plant cannot grow, keep ticking slowly.
    if not level then
        minetest.get_node_timer(pos):start(is_plants.tick * 2)
        return
    end

    -- Totally over-fertilised soil kills the plant before it finishes.
    if level >= is_plants.soil_max_level then
        is_plants.kill(pos)
        return
    end

    local temp = is_plants.get_temperature(pos)
    local light = minetest.get_node_light(pos, 0.5) or 0
    local f = is_plants.growth_factor(g, level, temp, light)
    if f <= 0 then
        minetest.get_node_timer(pos):start(is_plants.tick)
        return
    end

    local needed = (crop.cycle_time or 120) / (g.speed or 1)
    local prog = meta:get_float("progress") + f * is_plants.tick
    if prog < needed then
        meta:set_float("progress", prog)
        minetest.get_node_timer(pos):start(is_plants.tick)
        return
    end

    -- Advance one stage and consume nutrients from the soil.
    meta:set_float("progress", 0)
    local cost = math.max(1, math.floor((g.hunger or 2) + 0.5))
    is_plants.consume_soil(spos, cost)

    stage = stage + 1
    meta:set_int("stage", stage)
    local newname = "is_plants:" .. crop.name .. "_" .. math.min(stage, crop.stages)
    minetest.swap_node(pos, {name = newname, param2 = 0})
    if stage < crop.stages then
        minetest.get_node_timer(pos):start(is_plants.tick)
    end
end

-------------------------------------------------------------------------------
-- Harvesting & breeding
-------------------------------------------------------------------------------

-- Find a neighbouring mature plant of the same crop (crossing partner).
function is_plants.find_partner(pos, crop)
    local dirs = {
        {x = 1, y = 0, z = 0}, {x = -1, y = 0, z = 0},
        {x = 0, y = 0, z = 1}, {x = 0, y = 0, z = -1},
    }
    for _, d in ipairs(dirs) do
        local np = {x = pos.x + d.x, y = pos.y + d.y, z = pos.z + d.z}
        local nm = minetest.get_node(np).name
        if nm:sub(1, #("is_plants:" .. crop.name) + 1) == "is_plants:" .. crop.name .. "_" then
            local m = minetest.get_meta(np)
            if m:get_int("stage") >= crop.stages then
                local pg = is_plants.genetics.deserialize(m:get_string("genes"))
                if pg then return pg end
            end
        end
    end
    return nil
end

-- Compute and hand out the harvest for a mature plant.
function is_plants.do_harvest(pos, crop, player, mature, node_meta)
    local g = is_plants.genetics.deserialize(node_meta and node_meta:get_string("genes") or "")
    if not g then
        g = is_plants.genetics.new_wild(crop)
    end

    if not mature then
        -- Immature plant: give back the seed (with its genes).
        is_plants.give(player, is_plants.make_seed(crop, g, 1), pos)
        return
    end

    local partner = is_plants.find_partner(pos, crop)
    local seed_g, seed_count
    if partner then
        seed_g = is_plants.genetics.cross(crop, g, partner)
        seed_count = 2
    else
        seed_g = is_plants.genetics.selfed(crop, g)
        seed_count = 1
    end

    local count = math.max(1, math.floor((crop.yield_max or 3) * (g.yield or 0.15) + 0.5))
    is_plants.give(player, ItemStack(crop.produce .. " " .. count), pos)
    is_plants.give(player, is_plants.make_seed(crop, seed_g, seed_count), pos)
end

-------------------------------------------------------------------------------
-- Register crops
-------------------------------------------------------------------------------

for _, crop in pairs(is_plants.crops) do
    -- Seed item.
    minetest.register_craftitem(crop.seed_item, {
        description = crop.seed_desc,
        inventory_image = "is_plants_seed.png^[multiply:" .. crop.seed_color,
        on_place = function(itemstack, placer, pointed_thing)
            if pointed_thing.type ~= "node" then return itemstack end
            local soil_pos = pointed_thing.under
            local above = pointed_thing.above
            if minetest.get_node(above).name ~= "air" then return itemstack end
            local stype, level = is_plants.get_soil(soil_pos)
            if not level then return itemstack end
            if not crop.allowed_soils[stype] then
                if placer then
                    minetest.chat_send_player(placer:get_player_name(),
                        S("This plant does not grow on that soil."))
                end
                return itemstack
            end
            local pname = placer and placer:get_player_name() or ""
            if minetest.is_protected(above, pname) then
                minetest.record_protection_violation(above, pname)
                return itemstack
            end

            local g = is_plants.genetics.from_itemstack(itemstack, crop)
            minetest.set_node(above, {name = "is_plants:" .. crop.name .. "_1"})
            local meta = minetest.get_meta(above)
            meta:set_int("stage", 1)
            meta:set_float("progress", 0)
            meta:set_string("genes", is_plants.genetics.serialize(g))
            meta:set_string("crop", crop.name)
            minetest.get_node_timer(above):start(is_plants.tick)

            if not minetest.is_creative_enabled(pname) then
                itemstack:take_item(1)
            end
            return itemstack
        end,
    })

    -- Plant nodes (one per growth stage).
    for stage = 1, crop.stages do
        local groups = {
            snappy = 3,
            is_plants_crop = 1,
            not_in_creative_inventory = 1,
            flammable = 3,
        }
        if stage == 1 then groups.is_plants_seedling = 1 end

        minetest.register_node("is_plants:" .. crop.name .. "_" .. stage, {
            description = crop.desc .. " (" .. stage .. "/" .. crop.stages .. ")",
            drawtype = "plantlike",
            paramtype = "light",
            sunlight_propagates = true,
            walkable = false,
            tiles = {"is_plants_" .. crop.name .. "_" .. stage .. ".png"},
            inventory_image = "is_plants_" .. crop.name .. "_" .. stage .. ".png",
            groups = groups,
            drop = "", -- drops are handled in after_dig_node (genes!)
            selection_box = {type = "fixed", fixed = {-0.4, -0.5, -0.4, 0.4, 0.5, 0.4}},
            sounds = default.node_sound_leaves_defaults(),
            on_construct = function(pos)
                if not minetest.get_node_timer(pos):is_started() then
                    minetest.get_node_timer(pos):start(is_plants.tick)
                end
            end,
            on_timer = function(pos)
                is_plants.grow_tick(pos, crop)
            end,
            on_rightclick = function(pos, node, clicker, itemstack)
                local meta = minetest.get_meta(pos)
                if meta:get_int("stage") >= crop.stages then
                    is_plants.do_harvest(pos, crop, clicker, true, meta)
                    minetest.remove_node(pos)
                end
                return itemstack
            end,
            after_dig_node = function(pos, oldnode, oldmetadata, digger)
                local fields = oldmetadata and oldmetadata.fields or {}
                local stage = tonumber(fields.stage) or 1
                local g = is_plants.genetics.deserialize(fields.genes)
                local mature = stage >= crop.stages
                -- Rebuild a fake meta-like accessor for do_harvest.
                local fake = {
                    get_string = function(_, k)
                        if k == "genes" then return fields.genes or "" end
                        return ""
                    end,
                }
                if g then
                    is_plants.do_harvest(pos, crop, digger, mature, fake)
                end
            end,
        })
    end
end

-------------------------------------------------------------------------------
-- Frost: sown too early, seedlings freeze at night -> Death Bush
-------------------------------------------------------------------------------

minetest.register_abm({
    label = "is_plants frost kill seedlings",
    nodenames = {"group:is_plants_seedling"},
    interval = 10,
    chance = 3,
    action = function(pos, node)
        local temp = is_plants.get_temperature(pos)
        if temp <= 0 and is_plants.is_night() then
            is_plants.kill(pos)
            minetest.sound_play("default_grass_footstep", {pos = pos, gain = 0.3}, true)
        end
    end,
})

-- Death bush (dead, withered plant; drops nothing useful).
minetest.register_node("is_plants:death_bush", {
    description = S("Death Bush (withered plant)"),
    drawtype = "plantlike",
    paramtype = "light",
    sunlight_propagates = true,
    walkable = false,
    tiles = {"is_plants_death_bush.png"},
    inventory_image = "is_plants_death_bush.png",
    groups = {snappy = 3, flammable = 3, not_in_creative_inventory = 1},
    drop = "",
    selection_box = {type = "fixed", fixed = {-0.4, -0.5, -0.4, 0.4, 0.5, 0.4}},
    sounds = default.node_sound_leaves_defaults(),
})
