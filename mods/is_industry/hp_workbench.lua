-- =======================================================================
-- is_industry - HIGH-PRESSURE WORKBENCH
--
-- Synthesises crude oil from coal and hydrogen (Fischer-Tropsch style).
-- Needs electricity. Hydrogen is supplied as the placeholder item
-- is_industry:hydrogen_cell (see README).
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
    name = "hp_workbench",
    title = S("High-Pressure Workbench"),
    tiles = tiles("is_industry_hp_workbench_front.png"),
    active_tiles = tiles("is_industry_hp_workbench_front_active.png"),
    in_size = 2,
    out_size = 1,
    energy_usage = 120,
    max_energy = 6000,
    recipes = {
        -- 1 coal + 1 hydrogen cell -> 1 canister of crude oil
        { inputs = { "default:coal_lump", "is_industry:hydrogen_cell" },
          out = "is_industry:crude_oil_canister 1", time = 12 },
    },
})
