-- is_plants/trees.lua
-- Apple trees and berry bushes with visible fruit stages.
--
-- Fruit stages: blossom -> small/unripe -> ripe (red). Only ripe fruit
-- can be harvested. Fruit that is not harvested despawns in winter.
-- Harvested produce never spoils.

local S = minetest.get_translator("is_plants")

is_plants.fruit_tick = 20 -- seconds between fruit/bush growth checks

-------------------------------------------------------------------------------
-- Apple tree
-------------------------------------------------------------------------------

minetest.register_node("is_plants:apple_sapling", {
    description = S("Apple Sapling"),
    drawtype = "plantlike",
    paramtype = "light",
    sunlight_propagates = true,
    walkable = false,
    tiles = {"is_plants_apple_sapling.png"},
    inventory_image = "is_plants_apple_sapling.png",
    groups = {snappy = 3, is_plants_sapling = 1, flammable = 2},
    selection_box = {type = "fixed", fixed = {-0.3, -0.5, -0.3, 0.3, 0.4, 0.3}},
    sounds = default.node_sound_leaves_defaults(),
    on_construct = function(pos)
        minetest.get_node_timer(pos):start(30)
    end,
    on_timer = function(pos)
        local season = is_plants.get_season()
        local temp = is_plants.get_temperature(pos)
        if temp > 0 and (season == "spring" or season == "summer") then
            local base = {x = pos.x, y = pos.y, z = pos.z}
            -- Require room above.
            local top = minetest.get_node({x = base.x, y = base.y + 1, z = base.z}).name
            if top == "air" or top == "default:grass_1" then
                local ok = true
                -- Build a short trunk.
                for i = 1, 4 do
                    local p = {x = base.x, y = base.y + i, z = base.z}
                    local n = minetest.get_node(p).name
                    if n ~= "air" and n ~= "default:grass_1" then ok = false break end
                end
                if ok then
                    if minetest.get_node(base).name == "is_plants:apple_sapling" then
                        minetest.set_node(base, {name = "is_plants:apple_trunk"})
                    end
                    for i = 1, 4 do
                        minetest.set_node({x = base.x, y = base.y + i, z = base.z},
                            {name = "is_plants:apple_trunk"})
                    end
                    -- Build a small canopy of leaves.
                    for dx = -2, 2 do
                        for dz = -2, 2 do
                            for dy = 2, 4 do
                                local p = {x = base.x + dx, y = base.y + dy + 1, z = base.z + dz}
                                local d = math.abs(dx) + math.abs(dz) + math.abs(dy - 3)
                                if d <= 3 and minetest.get_node(p).name == "air" then
                                    minetest.set_node(p, {name = "is_plants:apple_leaves"})
                                end
                            end
                        end
                    end
                    return
                end
            end
        end
        minetest.get_node_timer(pos):start(60)
    end,
})

minetest.register_node("is_plants:apple_trunk", {
    description = S("Apple Trunk"),
    tiles = {"is_plants_apple_trunk_top.png", "is_plants_apple_trunk_top.png",
             "is_plants_apple_trunk_side.png"},
    groups = {choppy = 2, tree = 1, wood = 1, flammable = 2},
    drop = "",
    sounds = default.node_sound_wood_defaults(),
})

minetest.register_node("is_plants:apple_leaves", {
    description = S("Apple Leaves"),
    drawtype = "allfaces_optional",
    waving = 1,
    paramtype = "light",
    tiles = {"is_plants_apple_leaves.png"},
    inventory_image = "is_plants_apple_leaves.png",
    groups = {snappy = 3, leaves = 1, flammable = 2},
    drop = "",
    sounds = default.node_sound_leaves_defaults(),
})

-- Fruit stages, all attached above a leaf block.
local function register_fruit(name, desc, tex, next_name, delay)
    minetest.register_node("is_plants:" .. name, {
        description = desc,
        drawtype = "plantlike",
        paramtype = "light",
        sunlight_propagates = true,
        walkable = false,
        tiles = {tex},
        inventory_image = tex,
        groups = {snappy = 3, is_plants_fruit = 1, not_in_creative_inventory = 1},
        drop = "",
        selection_box = {type = "fixed", fixed = {-0.25, -0.5, -0.25, 0.25, 0.2, 0.25}},
        sounds = default.node_sound_leaves_defaults(),
        on_construct = function(pos)
            minetest.get_node_timer(pos):start(delay)
        end,
        on_timer = function(pos)
            if not next_name then return end
            local temp = is_plants.get_temperature(pos)
            if temp <= 0 then
                minetest.get_node_timer(pos):start(delay)
                return
            end
            minetest.set_node(pos, {name = next_name})
        end,
    })
end

register_fruit("apple_blossom", S("Apple Blossom"),
    "is_plants_apple_blossom.png", "is_plants:apple_small", 40)
register_fruit("apple_small", S("Unripe Apple"),
    "is_plants_apple_small.png", "is_plants:apple_ripe", 40)
register_fruit("apple_ripe", S("Ripe Apple"),
    "is_plants_apple_ripe.png", nil, 0)

-- Harvest a ripe apple.
minetest.override_item("is_plants:apple_ripe", {
    on_rightclick = function(pos, node, clicker, itemstack)
        is_plants.give(clicker, ItemStack("is_plants:apple " .. math.random(1, 2)), pos)
        if math.random() < 0.3 then
            is_plants.give(clicker, ItemStack("is_plants:apple_sapling 1"), pos)
        end
        minetest.remove_node(pos)
        return itemstack
    end,
})

-- Leaves occasionally grow a blossom in the warm seasons.
minetest.register_abm({
    label = "is_plants apple blossoms",
    nodenames = {"is_plants:apple_leaves"},
    interval = 45,
    chance = 10,
    action = function(pos, node)
        local season = is_plants.get_season()
        if season ~= "spring" and season ~= "summer" then return end
        if is_plants.get_temperature(pos) <= 0 then return end
        local above = {x = pos.x, y = pos.y + 1, z = pos.z}
        if minetest.get_node(above).name == "air" and math.random() < 0.5 then
            minetest.set_node(pos, {name = "is_plants:apple_leaves"}) -- keep
            minetest.set_node(above, {name = "is_plants:apple_blossom"})
        end
    end,
})

-------------------------------------------------------------------------------
-- Berry bush (perennial, three visible stages)
-------------------------------------------------------------------------------

is_plants.berry_bush_desc = {
    S("Berry Bush (flowering)"),
    S("Berry Bush (unripe berries)"),
    S("Berry Bush (ripe berries)"),
}

local function bush_tick(pos, stage)
    local temp = is_plants.get_temperature(pos)
    if temp <= 0 then
        minetest.get_node_timer(pos):start(is_plants.fruit_tick * 2)
        return
    end
    local season = is_plants.get_season()
    -- Ripe berries only ripen in summer/autumn.
    if stage == 2 and (season ~= "summer" and season ~= "autumn") then
        minetest.get_node_timer(pos):start(is_plants.fruit_tick)
        return
    end
    minetest.set_node(pos, {name = "is_plants:berry_bush_" .. (stage + 1)})
end

for stage = 1, 3 do
    local this = stage
    minetest.register_node("is_plants:berry_bush_" .. stage, {
        description = is_plants.berry_bush_desc[stage],
        drawtype = "plantlike",
        paramtype = "light",
        sunlight_propagates = true,
        walkable = false,
        tiles = {"is_plants_berry_bush_" .. stage .. ".png"},
        inventory_image = "is_plants_berry_bush_" .. stage .. ".png",
        groups = {
            snappy = 3, is_plants_bush = 1, flammable = 3,
            not_in_creative_inventory = (stage == 1) and 0 or 1,
        },
        drop = (stage == 1) and "is_plants:berry_bush_1" or "",
        selection_box = {type = "fixed", fixed = {-0.4, -0.5, -0.4, 0.4, 0.4, 0.4}},
        sounds = default.node_sound_leaves_defaults(),
        on_construct = function(pos)
            minetest.get_node_timer(pos):start(is_plants.fruit_tick)
        end,
        on_timer = function(pos)
            bush_tick(pos, this)
        end,
        on_rightclick = function(pos, node, clicker, itemstack)
            if this == 3 then
                is_plants.give(clicker, ItemStack("is_plants:berries " .. math.random(2, 3)), pos)
                if math.random() < 0.4 then
                    is_plants.give(clicker, ItemStack("is_plants:berry_bush_1 1"), pos)
                end
                minetest.set_node(pos, {name = "is_plants:berry_bush_1"})
            end
            return itemstack
        end,
    })
end

-------------------------------------------------------------------------------
-- Winter: unharvested fruit despawns
-------------------------------------------------------------------------------

minetest.register_abm({
    label = "is_plants winter fruit despawn",
    nodenames = {
        "is_plants:apple_blossom", "is_plants:apple_small", "is_plants:apple_ripe",
        "is_plants:berry_bush_3",
    },
    interval = 60,
    chance = 1,
    action = function(pos, node)
        if is_plants.get_season() ~= "winter" then return end
        if node.name == "is_plants:berry_bush_3" then
            minetest.set_node(pos, {name = "is_plants:berry_bush_1"})
        else
            minetest.remove_node(pos)
        end
    end,
})
