-- is_terrain/ores.lua
-- Geologically exact and complete ore distribution for Industrial Survival
-- Synchronized with all 43 elements from is_core/elements.lua
--
-- PRINCIPLE:
--   Each ore has geologically fitting host rocks or unconsolidated sediments (clays/loams).
--   Three densities (sparse/medium/dense) represent natural variance.
--
-- DEPTH ZONES (Quick reference):
--   Surface / Sediments    : y 200..-15   (clays, loams, silt, peat, sand, gravel)
--   Sedimentary rock       : y 0..-250    (limestone, sedimentary stone)
--   Transition zone        : y -80..-400  (stone + initial granites)
--   Deep rock              : y -200..-1000 (granite, basalt dominating)
--   Deepest crust          : y < -1000    (dense batholiths, ultrabasic magmatites)

-------------------------------------------------------------------------------
-- HELPER FUNCTION
-- Registers an ore in all three densities on a host rock.
-------------------------------------------------------------------------------
local function reg3(mat, elem, y_max, y_min, scarcity, biomes)
    local wherein
    if type(mat) == "string" then
        wherein = {mat}
    else
        wherein = mat
    end

    -- Extract host name for the node name (part after "is_core:")
    local mat_key = wherein[1]:match("is_core:(.+)")
    if not mat_key then return end

    local sc_sparse = scarcity
    local sc_medium = math.max(4, math.floor(scarcity * 0.65))
    local sc_dense  = math.floor(scarcity * 1.6)

    -- SPARSE: widely distributed, small clusters
    minetest.register_ore({
        ore_type       = "scatter",
        ore            = "is_core:" .. mat_key .. "_with_" .. elem .. "_sparse",
        wherein        = wherein,
        clust_scarcity = sc_sparse ^ 3,
        clust_num_ores = 3,
        clust_size     = 3,
        y_max          = y_max,
        y_min          = y_min,
        biomes         = biomes,
    })

    -- MEDIUM: typical deposit
    minetest.register_ore({
        ore_type       = "scatter",
        ore            = "is_core:" .. mat_key .. "_with_" .. elem .. "_medium",
        wherein        = wherein,
        clust_scarcity = sc_medium ^ 3,
        clust_num_ores = 6,
        clust_size     = 4,
        y_max          = y_max,
        y_min          = y_min,
        biomes         = biomes,
    })

    -- DENSE: rich, rare mineralization
    minetest.register_ore({
        ore_type       = "scatter",
        ore            = "is_core:" .. mat_key .. "_with_" .. elem .. "_dense",
        wherein        = wherein,
        clust_scarcity = sc_dense ^ 3,
        clust_num_ores = 10,
        clust_size     = 5,
        y_max          = y_max,
        y_min          = y_min,
        biomes         = biomes,
    })
end

-------------------------------------------------------------------------------
-- GROUP 1: PRECIOUS & ORNAMENTAL METALS
-------------------------------------------------------------------------------

-- GOLD (Au): Primarily deep in granite. Secondarily as placer gold
-- extremely realistic in alluvial river sediments, clays, and sands!
reg3("is_core:granite",     "gold",  -80,  -600, 16)
reg3("is_core:granite",     "gold", -600, -31000, 13)
reg3("is_core:stone",       "gold",    0,   -100, 19)
reg3("is_core:clay",        "gold",  200,    -15, 18) -- Gold in clay lenses
reg3("is_core:sand",        "gold",  200,    -15, 14) -- River placers
reg3("is_core:gravel",      "gold",  200,    -15, 15)
reg3("is_core:silt",        "gold",  200,    -15, 17)

-- SILVER (Ag): In hydrothermal veins and as secondary cementation zone in loams.
reg3("is_core:granite",     "silver", -100,  -600, 13)
reg3("is_core:stone",       "silver",    0,  -200, 16)
-- Silver enrichment in grey/reduced clay layers
reg3("is_core:loam_grey",   "silver", 200,    -15, 18)
reg3("is_core:limestone",   "silver",  -20,  -200, 17)

-- PLATINUM (Pt): Almost exclusively in deep mafic/ultramafic basalts.
reg3("is_core:basalt",      "platinum", -400, -31000, 22)


-------------------------------------------------------------------------------
-- GROUP 2: INDUSTRIAL MAJOR METALS
-------------------------------------------------------------------------------

-- IRON (Fe): Found everywhere. Important: "Bog Iron" in peat and loam!
reg3("is_core:stone",       "iron",  200,   -150,  8)
reg3("is_core:stone",       "iron", -150, -31000,  7)
reg3("is_core:basalt",      "iron",   50, -31000,  8)
reg3("is_core:limestone",   "iron",  -20,   -200, 10)
reg3("is_core:peat",        "iron",  200,    -10, 10) -- Biogenic bog iron in fens
reg3("is_core:loam_grey",   "iron",  200,    -15, 11) -- Iron hydroxides in loam
reg3("is_core:clay",        "iron",  200,    -15, 12)

-- COPPER (Cu): Primarily in basalt, secondarily in the famous "Kupferschiefer" sediment analog (loam).
reg3("is_core:basalt",      "copper",  50,  -400,  9)
reg3("is_core:basalt",      "copper", -400, -31000, 10)
reg3("is_core:stone",       "copper",  50,  -120, 12)
reg3("is_core:loam_grey",   "copper", 200,    -15, 14) -- Sedimentary copper

-- ALUMINUM (Al): In bauxite form through tropical weathering (red/brown loam and clay).
reg3("is_core:loam_red",    "aluminum", 200,    -5,  9, {"st_savanna", "st_rainforest"})
reg3("is_core:loam_brown",  "aluminum", 200,   -10, 11)
reg3("is_core:clay",        "aluminum", 200,   -15, 12)
reg3("is_core:stone",       "aluminum",  30,   -60, 14)

-- TITANIUM (Ti): As ilmenite/rutile in basalt and accumulated in heavy coastal mineral sands.
reg3("is_core:basalt",      "titanium", -150, -800, 14)
reg3("is_core:sand",        "titanium",  200,   -5, 15) -- Titanium-bearing sand
reg3("is_core:silt",        "titanium",  200,   -5, 16)

-- NICKEL (Ni): Magmatic segregation in basalt.
reg3("is_core:basalt",      "nickel", -100,  -600, 13)
reg3("is_core:stone",       "nickel", -150,  -500, 16)

-- ZINC (Zn): Together with lead in limestones (MVT deposits).
reg3("is_core:limestone",   "zinc",    -10,  -300, 11)
reg3("is_core:stone",       "zinc",    -30,  -350, 13)

-- LEAD (Pb): Galena in carbonates and hydrothermal systems.
reg3("is_core:limestone",   "lead",    -10,  -300, 12)
reg3("is_core:stone",       "lead",    -50,  -400, 14)

-- TIN (Sn): In granite greisens and as extremely weathering-resistant tin sand (cassiterite) in river gravel.
reg3("is_core:granite",     "tin",     -80,  -400, 13)
reg3("is_core:gravel",      "tin",     200,   -15, 15) -- Tin placers in riverbeds
reg3("is_core:sand",        "tin",     200,   -15, 16)


-------------------------------------------------------------------------------
-- GROUP 3: REACTIVE ALKALI & ALKALINE EARTH METALS
-------------------------------------------------------------------------------

-- LITHIUM (Li): Deep in granite (pegmatites) or in dried lake salt clays (evaporites).
reg3("is_core:granite",     "lithium", -150,  -600, 15)
reg3("is_core:clay",        "lithium",  200,   -15, 16) -- Salar clay deposit
reg3("is_core:loam_yellow", "lithium",  200,   -15, 17)

-- MAGNESIUM (Mg): In basalt and marine carbonate sediments.
reg3("is_core:basalt",      "magnesium",  50, -1000, 10)
reg3("is_core:limestone",   "magnesium", -10,  -250, 12)

-- CALCIUM (Ca): Main component of limestone, occurs abundantly.
reg3("is_core:limestone",   "calcium",    20,  -250,  6)
reg3("is_core:loam_brown",  "calcium",   200,   -10, 14)

-- BARIUM (Ba): As barite (heavy spar) in hydrothermal veins and sedimentary rock.
reg3("is_core:stone",       "barium",    -20,  -400, 13)
reg3("is_core:limestone",   "barium",    -10,  -200, 14)

-- STRONTIUM (Sr): Often occurs accessorily in limestones.
reg3("is_core:limestone",   "strontium", -20,  -250, 15)

-- SODIUM (Na): In rock salt evaporites and salty clays.
reg3("is_core:clay",        "sodium",    200,   -15, 13) -- Salt clays
reg3("is_core:limestone",   "sodium",    -10,  -150, 14)

-- POTASSIUM (K): In feldspar (granite) and strongly bound in weathered illite clays.
reg3("is_core:granite",     "potassium", -50, -31000, 11)
reg3("is_core:clay",        "potassium", 200,   -15, 12) -- Clay minerals
reg3("is_core:loam_brown",  "potassium", 200,   -10, 13)


-------------------------------------------------------------------------------
-- GROUP 4: TECHNOLOGY & REFRACTORY METALS
-------------------------------------------------------------------------------

-- TUNGSTEN (W): High-temperature skarn contacts (limestone/granite).
reg3("is_core:granite",     "tungsten", -300, -31000, 17)
reg3("is_core:limestone",   "tungsten", -200,  -450, 19)

-- MANGANESE (Mn): In limestone or as "manganese nodules" in deep/reduced clay layers.
-- Perfect for steel production!
reg3("is_core:limestone",   "manganese", -10,  -200, 12)
reg3("is_core:loam_grey",   "manganese", 200,   -15, 14) -- Manganese nodule analog
reg3("is_core:clay",        "manganese", 200,   -15, 15)

-- CHROMIUM (Cr): As chromite strictly bound to ultrabasic deep basalt layers.
reg3("is_core:basalt",      "chromium", -200, -31000, 14)

-- COBALT (Co): Geochemically closely related to nickel and iron.
reg3("is_core:basalt",      "cobalt",   -100,  -800, 15)
reg3("is_core:stone",       "cobalt",   -100,  -400, 17)

-- VANADIUM (V): Accessorily in titanomagnetite (basalt) and organic black shales.
reg3("is_core:basalt",      "vanadium", -100,  -600, 15)
reg3("is_core:loam_grey",   "vanadium",  200,   -15, 16) -- Organic black sludge

-- ZIRCONIUM (Zr): Extremely stable as zircon; in granites and heavy shore sands.
-- Withstands extreme temperatures.
reg3("is_core:granite",     "zirconium", -50,  -800, 15)
reg3("is_core:sand",        "zirconium", 200,    -5, 16)

-- MOLYBDENUM (Mo): Porphyry ores in granite and contact zones.
reg3("is_core:granite",     "molybdenum",-150, -2000, 16)

-- MERCURY (Hg): As cinnabar in cool hydrothermal fissures in stone.
reg3("is_core:stone",       "mercury",    20,  -200, 16)

-- CADMIUM (Cd): As a loyal companion, always follows zinc in sphalerites.
reg3("is_core:limestone",   "cadmium",   -10,  -300, 16)

-- ANTIMONY (Sb): In hydrothermal quartz veins (stibnite).
reg3("is_core:stone",       "antimony",  -50,  -500, 16)

-- BISMUTH (Bi): Late magmatic in granite pegmatites.
reg3("is_core:granite",     "bismuth",   -80,  -600, 16)

-- GERMANIUM (Ge): Extremely rare. Deposits organically in hard coal seams (carbon)!
reg3("is_core:stone",       "germanium",  50,  -200, 18) -- Bound in coal layers


-------------------------------------------------------------------------------
-- GROUP 5: NUCLEAR FUELS (RADIOACTIVE)
-------------------------------------------------------------------------------

-- URANIUM (U): Highly realistic. Deposits crystalline in deep granite,
-- OR deposits via reduction in organic sediments like peat and grey clays!
reg3("is_core:granite",     "uranium",  -400, -31000, 19)
reg3("is_core:peat",        "uranium",   200,   -10, 20) -- Roll-front/biogenic fixation
reg3("is_core:loam_grey",   "uranium",   200,   -15, 21)

-- THORIUM (Th): Accompanies uranium, concentrated in monazite sands and deep plutons.
reg3("is_core:granite",     "thorium",  -500, -31000, 22)


-------------------------------------------------------------------------------
-- GROUP 6: NON-METALS, HALOGENS & REACTIVE ELEMENTS
-------------------------------------------------------------------------------

-- SULFUR (S): Volcanic degassing (basalt) or biogenic sulfides in fens/clays (pyrite).
reg3("is_core:basalt",      "sulfur",     50,  -200, 12)
reg3("is_core:peat",        "sulfur",    200,   -10, 13) -- Organic sulfur in the fen
reg3("is_core:loam_grey",   "sulfur",    200,   -15, 14)
reg3("is_core:limestone",   "sulfur",    -20,  -100, 15)

-- SILICON (Si): Makes up a huge part of the Earth's crust (quartz). Massively abundant everywhere!
reg3("is_core:stone",       "silicon",   200, -31000,  6)
reg3("is_core:granite",     "silicon",   -80, -31000,  5)
reg3("is_core:sand",        "silicon",   200,    -5,  5) -- Pure quartz sand
reg3("is_core:gravel",      "silicon",   200,    -5,  6)

-- CARBON (C): Coal seams, deep graphite, and incompletely decomposed peat at the surface.
reg3("is_core:stone",       "carbon",     50,  -200,  8) -- Coal seam
reg3("is_core:limestone",   "carbon",    -20,  -250, 10)
reg3("is_core:granite",     "carbon",   -300, -31000, 13) -- Graphite
reg3("is_core:peat",        "carbon",    200,   -10,  7) -- Precursor to coalification

-- PHOSPHORUS (P): In biological deposits (apatite/guano/bone beds) in fens and clays.
reg3("is_core:peat",        "phosphorus", 200,   -10, 14)
reg3("is_core:clay",        "phosphorus", 200,   -15, 15)
reg3("is_core:limestone",   "phosphorus", -10,  -150, 15)

-- OXYGEN (O): Bound in oxides almost everywhere, especially in surface loams.
reg3("is_core:loam_brown",  "oxygen",    200,   -10, 10)
reg3("is_core:stone",       "oxygen",    100,  -500, 11)

-- HYDROGEN (H): Biologically and chemically bound in water of hydration (kaolinite clays) and peat!
reg3("is_core:clay",        "hydrogen",  200,   -15, 11) -- In water-bearing clay minerals
reg3("is_core:peat",        "hydrogen",  200,   -10, 10) -- In hydrocarbons

-- FLUORINE (F): Fluorite in limestone and magmatic residual solutions.
reg3("is_core:limestone",   "fluorine",  -10,  -250, 14)
reg3("is_core:granite",     "fluorine",  -80,  -800, 15)

-- CHLORINE (Cl): In marine evaporite layers (limestone/clay interfaces).
reg3("is_core:clay",        "chlorine",  200,   -15, 13)
reg3("is_core:limestone",   "chlorine",  -10,  -150, 14)

-- BROMINE (Br): Concentrates in primeval salt gas dumps and marine clays.
reg3("is_core:clay",        "bromine",   200,   -15, 16)

-- IODINE (I): Strongly biogenically enriched, therefore perfect in peat (old sea arms/swamps) and silt.
reg3("is_core:peat",        "iodine",    200,   -10, 15)
reg3("is_core:silt",        "iodine",    200,    -5, 16)

-- ARSENIC (As): Closely coupled as arsenopyrite to gold veins and toxic hydrothermal ores.
reg3("is_core:granite",     "arsenic",   -80,  -600, 16)
reg3("is_core:stone",       "arsenic",     0,  -300, 17)

-- GERMANIUM (Ge): (Already logically sorted into coal layers under tech metals above).

minetest.log("action", "[is_terrain] Geologically realistic ore distribution (43 elements) successfully registered.")
