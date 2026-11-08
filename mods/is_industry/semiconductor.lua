-- =======================================================================
-- is_industry - SEMICONDUCTOR CHAIN
--
--   2x quartz sand --(Silicon Refiner)--> Silicon Bar (polysilicon)
--   1x Silicon Bar --(Wafer Saw)--------> 3x Silicon Wafer (undoped)
--   1x Wafer + Aluminum  --(Doping)-----> p-doped Wafer   (p-type)
--   1x Wafer + Phosphorus --(Doping)----> n-doped Wafer   (n-type)
--   1x p-Wafer + 1x n-Wafer --(Litho)---> Integrated Circuit (Chip)
--
-- All four machines are electric consumers.
-- =======================================================================

local S = minetest.get_translator("is_industry")

local function tiles(front)
    return {
        "is_industry_machine_top.png", "is_industry_machine_bottom.png",
        "is_industry_machine_side.png", "is_industry_machine_side.png",
        "is_industry_machine_side.png", front,
    }
end

-----------------------------------------------------------------------------
-- 1. SILICON REFINER: quartz sand -> polysilicon bar
-----------------------------------------------------------------------------
is_industry.register_machine({
    name = "si_refiner",
    title = S("Silicon Refiner"),
    tiles = tiles("is_industry_si_refiner_front.png"),
    active_tiles = tiles("is_industry_si_refiner_front_active.png"),
    in_size = 2,
    out_size = 1,
    energy_usage = 100,
    max_energy = 5000,
    recipes = {
        { inputs = { "is_core:sand", "is_core:sand" },           out = "is_industry:silicon_bar 1", time = 10 },
        { inputs = { "default:sand", "default:sand" },           out = "is_industry:silicon_bar 1", time = 10 },
    },
})

-----------------------------------------------------------------------------
-- 2. WAFER SAW: polysilicon bar -> thin wafers
-----------------------------------------------------------------------------
is_industry.register_machine({
    name = "wafer_saw",
    title = S("Wafer Saw"),
    tiles = tiles("is_industry_wafer_saw_front.png"),
    active_tiles = tiles("is_industry_wafer_saw_front_active.png"),
    in_size = 1,
    out_size = 2,
    energy_usage = 80,
    max_energy = 4000,
    recipes = {
        { inputs = { "is_industry:silicon_bar" }, out = "is_industry:silicon_wafer 3", time = 8 },
    },
})

-----------------------------------------------------------------------------
-- 3. DOPING CHAMBER: wafer + dopant -> doped wafer
--    Aluminum = p-type (hole doping), Phosphorus = n-type (electron doping)
-----------------------------------------------------------------------------
is_industry.register_machine({
    name = "doping_chamber",
    title = S("Doping Chamber"),
    tiles = tiles("is_industry_doping_chamber_front.png"),
    active_tiles = tiles("is_industry_doping_chamber_front_active.png"),
    in_size = 2,
    out_size = 2,
    energy_usage = 120,
    max_energy = 5000,
    recipes = {
        { inputs = { "is_industry:silicon_wafer", "is_core:powder_aluminum" },
          out = "is_industry:wafer_p 1", time = 10 },
        { inputs = { "is_industry:silicon_wafer", "is_core:powder_phosphorus" },
          out = "is_industry:wafer_n 1", time = 10 },
    },
})

-----------------------------------------------------------------------------
-- 4. LITHOGRAPHY STEPPER: p-wafer + n-wafer -> integrated circuit
-----------------------------------------------------------------------------
is_industry.register_machine({
    name = "litho",
    title = S("Lithography Stepper"),
    tiles = tiles("is_industry_litho_front.png"),
    active_tiles = tiles("is_industry_litho_front_active.png"),
    in_size = 2,
    out_size = 2,
    energy_usage = 300,
    max_energy = 10000,
    recipes = {
        { inputs = { "is_industry:wafer_p", "is_industry:wafer_n" },
          out = "is_industry:chip 1", time = 20 },
    },
})
