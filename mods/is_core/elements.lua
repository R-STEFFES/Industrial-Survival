-- is_core/elements.lua

local S = minetest.get_translator("is_core")

elements = {
    ---------------------------------------------------------------------------
    -- 1. YOUR ORIGINAL 18 ELEMENTS
    ---------------------------------------------------------------------------
    {
        name = "gold",
        desc = S("Gold"),
        color = "#ffd700",
        uses = 15,         -- Soft, breaks quickly
        speed = 4.0,       -- Mines extremely fast
        damage = 4
    },
    {
        name = "silver",
        desc = S("Silver"),
        color = "#e5e5e5",
        uses = 22,
        speed = 2.5,
        damage = 5
    },
    {
        name = "platinum",
        desc = S("Platinum"),
        color = "#e5e4e2",
        uses = 40,
        speed = 3.0,
        damage = 6
    },
    {
        name = "iron",
        desc = S("Iron"),
        color = "#8b4513",
        uses = 30,
        speed = 2.0,
        damage = 6
    },
    {
        name = "copper",
        desc = S("Copper"),
        color = "#d2691e",
        uses = 20,
        speed = 1.8,
        damage = 5
    },
    {
        name = "aluminum",
        desc = S("Aluminum"),
        color = "#b2beb5",
        uses = 25,
        speed = 2.2,
        damage = 5
    },
    {
        name = "titanium",
        desc = S("Titanium"),
        color = "#708090",
        uses = 65,          -- Very high durability
        speed = 3.2,
        damage = 8          -- High damage
    },
    {
        name = "nickel",
        desc = S("Nickel"),
        color = "#aca79e",
        uses = 28,
        speed = 2.0,
        damage = 5
    },
    {
        name = "zinc",
        desc = S("Zinc"),
        color = "#bac4c8",
        uses = 18,
        speed = 1.8,
        damage = 4
    },
    {
        name = "lead",
        desc = S("Lead"),
        color = "#4f5d65",
        uses = 35,
        speed = 1.2,        -- Heavy and sluggish
        damage = 5
    },
    {
        name = "tin",
        desc = S("Tin"),
        color = "#ebebeb",
        uses = 15,
        speed = 1.6,
        damage = 4
    },
    {
        name = "lithium",
        desc = S("Lithium"),
        color = "#e0e0e0",
        uses = 12,          -- Extremely reactive/soft
        speed = 1.5,
        damage = 3
    },
    {
        name = "tungsten",
        desc = S("Tungsten"),
        color = "#3d4246",
        uses = 80,          -- Highest durability (very robust)
        speed = 2.5,
        damage = 7
    },
    {
        name = "sulfur",
        desc = S("Sulfur"),
        color = "#e6e6fa",
        uses = 10,          -- Brittle
        speed = 1.2,
        damage = 3
    },
    {
        name = "silicon",
        desc = S("Silicon"),
        color = "#555555",
        uses = 15,
        speed = 2.0,
        damage = 4
    },
    {
        name = "carbon",
        desc = S("Carbon"),
        color = "#222222",
        uses = 50,          -- Intended toward diamond/carbon fiber
        speed = 3.5,
        damage = 7
    },
    {
        name = "uranium",
        desc = S("Uranium"),
        color = "#39ff14",
        uses = 45,
        speed = 2.8,
        damage = 9          -- High damage due to radioactivity
    },
    {
        name = "thorium",
        desc = S("Thorium"),
        color = "#4a5d4e",
        uses = 50,
        speed = 2.6,
        damage = 8
    },

    ---------------------------------------------------------------------------
    -- 2. ADDITION: COMMON METALS & ALKALINE EARTH METALS
    ---------------------------------------------------------------------------
    {
        name = "magnesium",
        desc = S("Magnesium"),
        color = "#e3e4e5",
        uses = 22,          -- Very lightweight metal
        speed = 2.4,
        damage = 4
    },
    {
        name = "manganese",
        desc = S("Manganese"),
        color = "#b5a6a5",
        uses = 45,          -- Important for tough alloys
        speed = 2.2,
        damage = 6
    },
    {
        name = "chromium",
        desc = S("Chromium"),
        color = "#dedffc",
        uses = 55,          -- Very hard
        speed = 2.8,
        damage = 7
    },
    {
        name = "cobalt",
        desc = S("Cobalt"),
        color = "#2b5182",
        uses = 42,
        speed = 2.4,
        damage = 6
    },
    {
        name = "calcium",
        desc = S("Calcium"),
        color = "#ebe1d2",
        uses = 15,
        speed = 1.5,
        damage = 3
    },
    {
        name = "barium",
        desc = S("Barium"),
        color = "#d1ffd1",
        uses = 25,
        speed = 1.8,
        damage = 4
    },
    {
        name = "strontium",
        desc = S("Strontium"),
        color = "#e0eed0",
        uses = 20,
        speed = 1.6,
        damage = 4
    },

    ---------------------------------------------------------------------------
    -- 3. ADDITION: REACTIVE ALKALI METALS & NON-METALS
    ---------------------------------------------------------------------------
    {
        name = "sodium",
        desc = S("Sodium"),
        color = "#dadbdc",
        uses = 8,           -- Extremely soft
        speed = 1.2,
        damage = 2
    },
    {
        name = "potassium",
        desc = S("Potassium"),
        color = "#b0c4de",
        uses = 7,
        speed = 1.1,
        damage = 2
    },
    {
        name = "phosphorus",
        desc = S("Phosphorus"),
        color = "#e6cd91",
        uses = 10,
        speed = 1.0,
        damage = 3
    },
    {
        name = "oxygen",
        desc = S("Oxygen"),
        color = "#b0e0e6",   -- Light blue (visualized as liquefied element)
        uses = 18,
        speed = 2.5,
        damage = 3
    },
    {
        name = "hydrogen",
        desc = S("Hydrogen"),
        color = "#db7093",
        uses = 12,
        speed = 1.8,
        damage = 2
    },

    ---------------------------------------------------------------------------
    -- 4. ADDITION: MORE RARE & SPECIAL TRANSITION METALS
    ---------------------------------------------------------------------------
    {
        name = "vanadium",
        desc = S("Vanadium"),
        color = "#93a3a3",
        uses = 50,          -- Robust
        speed = 2.5,
        damage = 7
    },
    {
        name = "zirconium",
        desc = S("Zirconium"),
        color = "#ccd7d7",
        uses = 58,
        speed = 2.7,
        damage = 6
    },
    {
        name = "molybdenum",
        desc = S("Molybdenum"),
        color = "#a2b5cd",
        uses = 60,          -- Highly heat- and wear-resistant
        speed = 2.6,
        damage = 7
    },
    {
        name = "mercury",
        desc = S("Mercury"),
        color = "#9c9c9c",   -- Liquid silver-gray
        uses = 10,          -- Poor durability (since it is actually liquid)
        speed = 1.0,
        damage = 5          -- Poison aspect
    },
    {
        name = "cadmium",
        desc = S("Cadmium"),
        color = "#dfdfdf",
        uses = 20,
        speed = 1.7,
        damage = 4
    },
    {
        name = "antimony",
        desc = S("Antimony"),
        color = "#cd7f32",
        uses = 22,
        speed = 1.9,
        damage = 5
    },
    {
        name = "bismuth",
        desc = S("Bismuth"),
        color = "#e5c5e5",   -- Shimmering pink/violet tone
        uses = 24,
        speed = 1.5,
        damage = 5
    },

    ---------------------------------------------------------------------------
    -- 5. ADDITION: REACTIVE HALOGENS & METALLOIDS
    ---------------------------------------------------------------------------
    {
        name = "fluorine",
        desc = S("Fluorine"),
        color = "#99ffcc",
        uses = 5,           -- Extremely reactive, wears out instantly
        speed = 1.0,
        damage = 2
    },
    {
        name = "chlorine",
        desc = S("Chlorine"),
        color = "#ccff99",
        uses = 5,
        speed = 1.0,
        damage = 2
    },
    {
        name = "bromine",
        desc = S("Bromine"),
        color = "#a52a2a",   -- Red-brown
        uses = 8,
        speed = 1.2,
        damage = 3
    },
    {
        name = "iodine",
        desc = S("Iodine"),
        color = "#4b0082",   -- Deep violet
        uses = 12,
        speed = 1.4,
        damage = 4
    },
    {
        name = "arsenic",
        desc = S("Arsenic"),
        color = "#5f9ea0",
        uses = 14,
        speed = 1.6,
        damage = 6          -- High "poison" damage
    },
    {
        name = "germanium",
        desc = S("Germanium"),
        color = "#9fb6cd",
        uses = 25,
        speed = 2.1,
        damage = 4
    },
    {
        -- Indium kam als Beimischung von Zink/Zinn/Silber ins Spiel und ist
        -- jetzt ein vollwertiges is_core-Element: Erz, Nugget, Powder, Lump,
        -- Ingot, Block, Platte und Zahnrad entstehen automatisch mit (Vorgabe
        -- Raphael, 08.11.2026).
        name = "indium",
        desc = S("Indium"),
        color = "#c6d2da",
        uses = 20,
        speed = 2.0,
        damage = 4
    }
}
