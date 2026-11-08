-- =======================================================================
-- is_industry - OIL REFINERY
--
-- Fractional distillation of crude oil into six fractions. One canister of
-- crude oil is split into a fixed batch (see README for the yields, which
-- are a gameplay abstraction of real fractionation):
--   2x methane, 3x naphtha/gasoline, 3x diesel, 2x kerosene, 2x motor oil, 4x tar
-- Needs electricity.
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
    name = "refinery",
    title = S("Oil Refinery"),
    tiles = tiles("is_industry_refinery_front.png"),
    active_tiles = tiles("is_industry_refinery_front_active.png"),
    in_size = 1,
    out_size = 8,
    energy_usage = 150,
    max_energy = 8000,
    recipes = {
        { inputs = { "is_industry:crude_oil_canister" },
          out = {
              "is_industry:methane_canister 2",
              "is_industry:gasoline_canister 3",
              "is_industry:diesel_canister 3",
              "is_industry:kerosene_canister 2",
              "is_industry:motor_oil_canister 2",
              "is_industry:tar_canister 4",
          }, time = 15 },
    },
})
