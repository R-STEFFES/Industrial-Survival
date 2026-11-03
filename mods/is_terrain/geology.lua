-- is_terrain/geology.lua
-- Geological rock strata
--
-- STRATA MODEL (from top to bottom):
--
--   y > 0      Unconsolidated sediments: peat, loam, gravel, sand, silt, clay
--   y 0..-30   Transition unconsolidated rock → bedrock, loam lenses
--   y -20..-80 Upper limestone bed (sedimentary rock)
--   y -80..-200 Lower limestone bed + initial basalt intrusions
--   y -80..-400 Granite bodies begin (plutonic rock)
--   y -200..-600 Basalt dominates (oceanic/volcanic crust)
--   y < -400   Granite batholiths (deepest continental rock)
--
-- ORDER: Stratum first, then blob.
-- Blob registrations locally override stratum fills.

-------------------------------------------------------------------------------
-- STRATUM: LIMESTONE BEDS (horizontal sedimentary layers)
-------------------------------------------------------------------------------

-- Upper limestone bed: y -20 to -80, varies per noise
minetest.register_ore({
    ore_type          = "stratum",
    ore               = "is_core:limestone",
    wherein           = {"is_core:stone"},
    clust_scarcity    = 1,
    y_max             = -20,
    y_min             = -80,
    noise_params      = {
        offset  = -50,
        scale   = 25,
        spread  = {x = 256, y = 256, z = 256},
        seed    = 11100,
        octaves = 2,
    },
    stratum_thickness = 14,
})

-- Middle limestone bed: y -100 to -200
minetest.register_ore({
    ore_type          = "stratum",
    ore               = "is_core:limestone",
    wherein           = {"is_core:stone"},
    clust_scarcity    = 1,
    y_max             = -100,
    y_min             = -200,
    noise_params      = {
        offset  = -150,
        scale   = 40,
        spread  = {x = 256, y = 256, z = 256},
        seed    = 11200,
        octaves = 2,
    },
    stratum_thickness = 20,
})

-- Deep limestone lens: y -250 to -350 (karstified deep zone)
minetest.register_ore({
    ore_type          = "stratum",
    ore               = "is_core:limestone",
    wherein           = {"is_core:stone"},
    clust_scarcity    = 1,
    y_max             = -250,
    y_min             = -350,
    noise_params      = {
        offset  = -300,
        scale   = 45,
        spread  = {x = 300, y = 300, z = 300},
        seed    = 11300,
        octaves = 2,
    },
    stratum_thickness = 10,
})

-------------------------------------------------------------------------------
-- BLOB: UNCONSOLIDATED SEDIMENTS (near surface, y +30 to -80)
-------------------------------------------------------------------------------

-- Peat: Wetlands / forests, very near surface
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:peat",
    wherein         = {"is_core:stone"},
    clust_scarcity  = 14 * 14 * 14,
    clust_size      = 6,
    y_max           = 5,
    y_min           = -10,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.3, spread={x=8,y=8,z=8},
                       seed=9821, octaves=1, persist=0.0},
    biomes = {"st_swamp","st_deciduous_forest","st_taiga","st_rainforest"},
})

-- Gravel (coarse): River valley / scree fields
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:gravel_coarse",
    wherein         = {"is_core:stone","is_core:limestone"},
    clust_scarcity  = 12 * 12 * 12,
    clust_size      = 7,
    y_max           = 20,
    y_min           = -40,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.25, spread={x=9,y=9,z=9},
                       seed=3345, octaves=1, persist=0.0},
})

-- Gravel (fine): common in sediments
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:gravel",
    wherein         = {"is_core:stone","is_core:limestone"},
    clust_scarcity  = 10 * 10 * 10,
    clust_size      = 6,
    y_max           = 30,
    y_min           = -60,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.2, spread={x=7,y=7,z=7},
                       seed=766, octaves=1, persist=0.0},
})

-- Sand lenses (aquifer analogues)
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:sand",
    wherein         = {"is_core:stone","is_core:limestone"},
    clust_scarcity  = 13 * 13 * 13,
    clust_size      = 5,
    y_max           = 10,
    y_min           = -30,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.2, spread={x=6,y=6,z=6},
                       seed=2316, octaves=1, persist=0.0},
})

-- Silt: fine-grained river deposits
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:silt",
    wherein         = {"is_core:stone","is_core:limestone"},
    clust_scarcity  = 15 * 15 * 15,
    clust_size      = 5,
    y_max           = 5,
    y_min           = -20,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.2, spread={x=5,y=5,z=5},
                       seed=4421, octaves=1, persist=0.0},
})

-- Loamy sand mixture: transitional soils
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:loamy_sand",
    wherein         = {"is_core:stone"},
    clust_scarcity  = 14 * 14 * 14,
    clust_size      = 6,
    y_max           = 15,
    y_min           = -25,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.2, spread={x=7,y=7,z=7},
                       seed=17676, octaves=1, persist=0.0},
})

-- Clay: pure clay fraction, wet and fine
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:clay",
    wherein         = {"is_core:stone","is_core:limestone"},
    clust_scarcity  = 15 * 15 * 15,
    clust_size      = 6,
    y_max           = 0,
    y_min           = -30,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.2, spread={x=5,y=5,z=5},
                       seed=-316, octaves=1, persist=0.0},
})

-------------------------------------------------------------------------------
-- BLOB: LOAM VARIANTS (by iron oxide content and climate, y -5 to -80)
-------------------------------------------------------------------------------

-- Brown loam: iron-rich loam, generally common
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:loam_brown",
    wherein         = {"is_core:stone","is_core:limestone"},
    clust_scarcity  = 11 * 11 * 11,
    clust_size      = 8,
    y_max           = 0,
    y_min           = -80,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.25, spread={x=10,y=10,z=10},
                       seed=8855, octaves=1, persist=0.0},
})

-- Yellow loam: calcareous, loess (wind-deposited)
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:loam_yellow",
    wherein         = {"is_core:stone","is_core:limestone"},
    clust_scarcity  = 13 * 13 * 13,
    clust_size      = 6,
    y_max           = -5,
    y_min           = -60,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.2, spread={x=8,y=8,z=8},
                       seed=7742, octaves=1, persist=0.0},
})

-- Red loam: heavily iron-oxidized (laterite), warm/tropical climates
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:loam_red",
    wherein         = {"is_core:stone"},
    clust_scarcity  = 14 * 14 * 14,
    clust_size      = 6,
    y_max           = 10,
    y_min           = -50,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.2, spread={x=8,y=8,z=8},
                       seed=6631, octaves=1, persist=0.0},
    biomes = {"st_savanna","st_desert","st_rainforest"},
})

-- Grey loam: reduced, clayey, cold (gley soils)
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:loam_grey",
    wherein         = {"is_core:stone","is_core:limestone"},
    clust_scarcity  = 13 * 13 * 13,
    clust_size      = 7,
    y_max           = -10,
    y_min           = -80,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.2, spread={x=8,y=8,z=8},
                       seed=5520, octaves=1, persist=0.0},
})

-------------------------------------------------------------------------------
-- BLOB: BASALT INTRUSIONS (magmatic dikes and plutons)
-------------------------------------------------------------------------------

-- Shallow basalt dikes (dykes/sills near volcanic surface)
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:basalt",
    wherein         = {"is_core:stone","is_core:granite"},
    clust_scarcity  = 20 * 20 * 20,
    clust_size      = 9,
    y_max           = 60,
    y_min           = -150,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.3, spread={x=12,y=12,z=12},
                       seed=9901, octaves=1, persist=0.0},
})

-- Medium basalt bodies
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:basalt",
    wherein         = {"is_core:stone","is_core:granite"},
    clust_scarcity  = 15 * 15 * 15,
    clust_size      = 14,
    y_max           = -150,
    y_min           = -500,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.35, spread={x=16,y=16,z=16},
                       seed=9912, octaves=1, persist=0.0},
})

-- Deep basalt masses (oceanic crust, very large)
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:basalt",
    wherein         = {"is_core:stone","is_core:granite"},
    clust_scarcity  = 11 * 11 * 11,
    clust_size      = 20,
    y_max           = -500,
    y_min           = -31000,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.4, spread={x=20,y=20,z=20},
                       seed=9923, octaves=1, persist=0.0},
})

-------------------------------------------------------------------------------
-- BLOB: GRANITE BODIES (plutonic deep rock)
-------------------------------------------------------------------------------

-- Medium granite bodies (stocks, smaller plutons)
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:granite",
    wherein         = {"is_core:stone"},
    clust_scarcity  = 16 * 16 * 16,
    clust_size      = 13,
    y_max           = -80,
    y_min           = -400,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.35, spread={x=20,y=20,z=20},
                       seed=3301, octaves=1, persist=0.0},
})

-- Deep granite batholiths (dominant continental deep rock)
minetest.register_ore({
    ore_type        = "blob",
    ore             = "is_core:granite",
    wherein         = {"is_core:stone"},
    clust_scarcity  = 10 * 10 * 10,
    clust_size      = 22,
    y_max           = -400,
    y_min           = -31000,
    noise_threshold = 0.0,
    noise_params    = {offset=0.5, scale=0.45, spread={x=28,y=28,z=28},
                       seed=3302, octaves=1, persist=0.0},
})

minetest.log("action", "[is_terrain] Geological strata registered.")
