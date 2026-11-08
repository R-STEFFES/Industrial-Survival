-- is_plants/seasons.lua
-- A very simple, self-contained day/year clock and temperature model.
--
-- The game repo has no full season system, so is_plants brings its own
-- simplified clock:
--   * one in-game "day" lasts is_plants.day_length seconds (setting,
--     default 1200 s = the Luanti default day length)
--   * one in-game "year" is 365 days
--   * the year is split into four equal-ish seasons
-- The API is exposed as is_plants.get_day(), is_plants.get_season() and
-- is_plants.get_temperature(pos).

local S = minetest.get_translator("is_plants")

-- Seconds per in-game day (a "Spieltag").
is_plants.day_length = tonumber(minetest.settings:get("is_plants_day_length")) or 1200
if is_plants.day_length < 30 then
    is_plants.day_length = 30
end

is_plants.year_days = 365

-- Number of the current day since world start (0-based).
function is_plants.get_day()
    return math.floor(minetest.get_gametime() / is_plants.day_length)
end

-- Day within the current year (0 .. 364).
function is_plants.get_day_of_year()
    return is_plants.get_day() % is_plants.year_days
end

-- Season name from a day-of-year value (0 .. 364).
function is_plants.get_season_from_doy(doy)
    if doy < 91 then
        return "spring"
    elseif doy < 182 then
        return "summer"
    elseif doy < 274 then
        return "autumn"
    else
        return "winter"
    end
end

-- Current season: "spring", "summer", "autumn" or "winter".
function is_plants.get_season()
    return is_plants.get_season_from_doy(is_plants.get_day_of_year())
end

-- Localised season name for UI/HUD use.
function is_plants.get_season_string()
    local s = is_plants.get_season()
    if s == "spring" then return S("Spring") end
    if s == "summer" then return S("Summer") end
    if s == "autumn" then return S("Autumn") end
    return S("Winter")
end

-- Base temperature per season (degrees Celsius).
local season_base_temp = {
    spring = 15,
    summer = 26,
    autumn = 12,
    winter = -6,
}

-- Approximate temperature (°C) at a world position.
-- Combines the season, the time of day (diurnal swing), the biome heat
-- and a small altitude correction. This is an approximation, not a
-- physically exact model.
function is_plants.get_temperature(pos)
    local doy = is_plants.get_day_of_year()
    local season = is_plants.get_season_from_doy(doy)
    local base = season_base_temp[season] or 15

    -- Diurnal swing: warmest around noon, coldest around midnight.
    local tod = minetest.get_timeofday() -- 0..1, 0.5 = noon
    local swing = 8 * math.sin((tod - 0.25) * 2 * math.pi)

    -- Biome heat contribution (-5 .. +5 °C).
    local biome = 0
    if pos and minetest.get_biome_data then
        local bd = minetest.get_biome_data(pos)
        if bd and bd.heat then
            biome = (bd.heat - 50) * 0.1
        end
    end

    -- Cooler at higher altitude.
    local altitude = 0
    if pos then
        altitude = -math.max(0, pos.y) * 0.006
    end

    return base + swing + biome + altitude
end

-- True when it is currently night (used for frost checks).
function is_plants.is_night()
    local tod = minetest.get_timeofday()
    return tod < 0.23 or tod > 0.77
end
