-- is_plants/fertilizer.lua
-- Fertiliser items. A right click with fertiliser raises the fertility
-- of an is_plants soil block by exactly one level (0 -> 20).

local S = minetest.get_translator("is_plants")

-- Shared right-click behaviour.
local function fertilize_on_use(itemstack, user, pointed_thing)
    if not pointed_thing or pointed_thing.type ~= "node" then
        return itemstack
    end
    local pos = pointed_thing.under
    local pname = user and user:get_player_name() or ""
    if minetest.is_protected(pos, pname) then
        minetest.record_protection_violation(pos, pname)
        return itemstack
    end
    if not is_plants.fertilize(pos) then
        -- Not soil, or already fully fertilised.
        return itemstack
    end
    minetest.sound_play("default_dig_crumbly", {pos = pos, gain = 0.4}, true)
    if not minetest.is_creative_enabled(pname) then
        itemstack:take_item(1)
    end
    -- When we took the last item, fall back to the previous stack.
    return itemstack
end

minetest.register_craftitem("is_plants:bio_fertilizer", {
    description = S("Bio fertiliser"),
    inventory_image = "is_plants_bio_fertilizer.png",
    on_use = fertilize_on_use,
    groups = {fertilizer = 1},
})

minetest.register_craftitem("is_plants:mineral_fertilizer", {
    description = S("Mineral fertiliser"),
    inventory_image = "is_plants_mineral_fertilizer.png",
    on_use = fertilize_on_use,
    groups = {fertilizer = 1},
})

-- Little helper used by the crops: consume `cost` fertility points from
-- the soil below a plant, returning the new level (or nil if not soil).
function is_plants.consume_soil(pos, cost)
    local stype, level = is_plants.get_soil(pos)
    if not stype then return nil end
    local nl = math.max(0, level - cost)
    if nl ~= level then
        is_plants.set_soil_level(pos, stype, nl)
    end
    return nl
end
