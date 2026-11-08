-- is_plants/genetics.lua
-- The plant breeding system.
--
-- Every seed item carries its genes in the ItemStack metadata (a small
-- "key=value;" string). A better seed means a better plant: the genes
-- decide yield, growth speed, nutrient hunger, and the soil / temperature
-- / light ranges the plant needs.
--
-- Yields: wild plants only carry 10-30 % of a crop's maximum yield.
-- Crossing two plants produces seeds of at least 30 %, later generations
-- go up towards 100 %.

local S = minetest.get_translator("is_plants")

is_plants.genetics = {}

-- Gene keys, with their absolute clamps.
local LIMITS = {
    yield      = {0.05, 1.00}, -- fraction of the crop's maximum yield
    speed      = {0.50, 2.00}, -- growth speed multiplier
    score_min  = {2,    18},   -- soil fertility range (0..20)
    score_max  = {2,    18},
    temp_min   = {-20,  45},   -- temperature range (°C)
    temp_max   = {-20,  45},
    light_min  = {0,    15},   -- light range (0..15)
    light_max  = {0,    15},
}

local function clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

local function rnd(a, b)
    return a + math.random() * (b - a)
end

local function round(v, d)
    local m = 10 ^ (d or 2)
    return math.floor(v * m + 0.5) / m
end

-- Build a fresh set of wild genes for a crop.
function is_plants.genetics.new_wild(crop)
    local g = {}
    g.gen = 1
    g.yield = round(clamp(rnd(0.10, 0.30), 0.10, 0.30), 3)
    g.speed = round(rnd(0.8, 1.2), 3)

    -- Nutrient hunger (points consumed per growth cycle).
    local hmin = crop.hunger_min or 2
    local hmax = crop.hunger_max or 6
    g.hunger = round(rnd(hmin, hmin + (hmax - hmin) * 0.25), 1)

    -- Soil fertility window (2..18), width at least 4.
    local smin = math.random(3, 7)
    local smax = smin + math.random(5, 9)
    g.score_min = clamp(smin, 2, 18)
    g.score_max = clamp(smax, 2, 18)

    -- Temperature window around the crop's preferred temperature.
    local tc = crop.optimal_temp or 15
    local spread = rnd(4, 8)
    g.temp_min = round(tc - spread, 1)
    g.temp_max = round(tc + spread, 1)

    -- Light window.
    local lmin = math.random(6, 10)
    g.light_min = lmin
    g.light_max = 15

    return g
end

-- Serialise genes into a compact string for ItemStack metadata.
function is_plants.genetics.serialize(g)
    if type(g) ~= "table" then return "" end
    return string.format(
        "gen=%d;yield=%.3f;speed=%.3f;hunger=%.1f;" ..
        "smin=%d;smax=%d;tmin=%.1f;tmax=%.1f;lmin=%d;lmax=%d",
        g.gen or 1, g.yield or 0.1, g.speed or 1, g.hunger or 2,
        g.score_min or 4, g.score_max or 16,
        g.temp_min or 0, g.temp_max or 30,
        g.light_min or 8, g.light_max or 15)
end

-- Read genes back from metadata. Returns nil when no genes are stored.
function is_plants.genetics.deserialize(str)
    if not str or str == "" then return nil end
    local g = {}
    for k, v in str:gmatch("(%a+)=([%-%d%.]+)") do
        if k == "gen" or k == "smin" or k == "smax" or k == "lmin" or k == "lmax" then
            g[k] = tonumber(v)
        else
            g[k] = tonumber(v)
        end
    end
    if not g.yield then return nil end
    return g
end

-- Clone a gene table.
function is_plants.genetics.copy(g)
    local c = {}
    for k, v in pairs(g) do c[k] = v end
    return c
end

-- Best growth happens in the middle of each range.
function is_plants.genetics.midpoint(a, b)
    return (a + b) / 2
end

-- Cross two plants and return the genes for their offspring.
-- Crossing always yields at least 30 % yield, and improves over
-- generations (later crosses push the yield further up).
function is_plants.genetics.cross(crop, a, b)
    local lo, hi = 2, 18

    local ny = (a.yield + b.yield) / 2 + rnd(0.03, 0.09)
    ny = clamp(ny, 0.30, 1.00) -- a cross is never worse than 30 %

    local g = {
        gen = math.max(a.gen or 1, b.gen or 1) + 1,
        yield = round(ny, 3),
        speed = round(clamp((a.speed + b.speed) / 2 + rnd(-0.15, 0.15), 0.5, 2.0), 3),
        hunger = round(clamp((a.hunger + b.hunger) / 2 + rnd(-0.5, 0.5),
            crop.hunger_min or 2, crop.hunger_max or 8), 1),
        score_min = clamp(math.floor((a.score_min + b.score_min) / 2 + rnd(-1.5, 1.5)), lo, hi),
        score_max = clamp(math.floor((a.score_max + b.score_max) / 2 + rnd(-1.5, 1.5)), lo, hi),
        temp_min = round((a.temp_min + b.temp_min) / 2 + rnd(-1.5, 1.5), 1),
        temp_max = round((a.temp_max + b.temp_max) / 2 + rnd(-1.5, 1.5), 1),
        light_min = clamp(math.floor((a.light_min + b.light_min) / 2 + rnd(-1, 1)), 0, 15),
        light_max = clamp(math.floor((a.light_max + b.light_max) / 2 + rnd(-1, 1)), 0, 15),
    }
    if g.score_max - g.score_min < 4 then
        g.score_max = clamp(g.score_min + 4, lo, hi)
    end
    return g
end

-- A self-pollinated seed: almost the same genes, with small mutation.
function is_plants.genetics.selfed(crop, a)
    return is_plants.genetics.cross(crop, a, a)
end

-- Human readable gene summary (used as item tooltip).
function is_plants.genetics.summary(crop, g)
    if not g then return S("Wild seed") end
    return S("Yield: @1 %  |  Generation: @2",
        math.floor(g.yield * 100 + 0.5), g.gen or 1) ..
        "\n" .. S("Growth speed: @1", round(g.speed, 2)) ..
        "\n" .. S("Nutrient use: @1 / cycle", g.hunger) ..
        "\n" .. S("Soil score: @1-@2", g.score_min, g.score_max) ..
        "\n" .. S("Temperature: @1 to @2 °C", g.temp_min, g.temp_max) ..
        "\n" .. S("Light: @1-@2", g.light_min, g.light_max)
end

-- Attach gene metadata (including tooltip) to a seed ItemStack.
function is_plants.genetics.apply_to_itemstack(stack, crop, g)
    local meta = stack:get_meta()
    meta:set_string("is_plants_genes", is_plants.genetics.serialize(g))
    meta:set_string("is_plants_crop", crop.name)
    meta:set_string("description", crop.seed_desc .. "\n" .. is_plants.genetics.summary(crop, g))
    return stack
end

-- Read genes from a seed ItemStack, falling back to wild genes.
function is_plants.genetics.from_itemstack(stack, crop)
    local str = stack:get_meta():get_string("is_plants_genes")
    local g = is_plants.genetics.deserialize(str)
    if not g then
        g = is_plants.genetics.new_wild(crop)
    end
    return g
end
