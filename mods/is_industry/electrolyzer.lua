-- =======================================================================
-- is_industry - ELECTROLYZER (bonus machine)
--
-- Splits water into hydrogen. One bucket of water + electricity yields
-- 2 hydrogen cells and returns the empty bucket. This is the sensible
-- source for the is_industry:hydrogen_cell placeholder.
-- =======================================================================

local S = minetest.get_translator("is_industry")

local function tiles(front)
    return {
        "is_industry_machine_top.png", "is_industry_machine_bottom.png",
        "is_industry_machine_side.png", "is_industry_machine_side.png",
        "is_industry_machine_side.png", front,
    }
end

is_industry.register_machine({
    name = "electrolyzer",
    title = S("Electrolyzer"),
    tiles = tiles("is_industry_electrolyzer_front.png"),
    active_tiles = tiles("is_industry_electrolyzer_front_active.png"),
    in_size = 1,
    out_size = 2,
    energy_usage = 60,
    max_energy = 3000,
    recipes = {
        { inputs = { "bucket:bucket_water" },
          out = { "is_industry:hydrogen_cell 2", "bucket:bucket_empty 1" }, time = 6 },
    },
})
