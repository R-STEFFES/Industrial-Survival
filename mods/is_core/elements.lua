-- is_core/elements.lua

elements = {
    ---------------------------------------------------------------------------
    -- 1. YOUR ORIGINAL 18 ELEMENTS
    ---------------------------------------------------------------------------
    {
        name = "gold",
        desc = "Gold",
        color = "#ffd700",
        uses = 15,         -- Soft, breaks quickly
        speed = 4.0,       -- Mines extremely fast
        damage = 4
    },
    {
        name = "silver",
        desc = "Silver",
        color = "#e5e5e5",
        uses = 22,
        speed = 2.5,
        damage = 5
    },
    {
        name = "platinum",
        desc = "Platinum",
        color = "#e5e4e2",
        uses = 40,
        speed = 3.0,
        damage = 6
    },
    {
        name = "iron",
        desc = "Iron",
        color = "#8b4513",
        uses = 30,
        speed = 2.0,
        damage = 6
    },
    {
        name = "copper",
        desc = "Copper",
        color = "#d2691e",
        uses = 20,
        speed = 1.8,
        damage = 5
    },
    {
        name = "aluminum",
        desc = "Aluminum",
        color = "#b2beb5",
        uses = 25,
        speed = 2.2,
        damage = 5
    },
    {
        name = "titanium",
        desc = "Titanium",
        color = "#708090",
        uses = 65,          -- Very high durability
        speed = 3.2,
        damage = 8          -- High damage
    },
    {
        name = "nickel",
        desc = "Nickel",
        color = "#aca79e",
        uses = 28,
        speed = 2.0,
        damage = 5
    },
    {
        name = "zinc",
        desc = "Zinc",
        color = "#bac4c8",
        uses = 18,
        speed = 1.8,
        damage = 4
    },
    {
        name = "lead",
        desc = "Lead",
        color = "#4f5d65",
        uses = 35,
        speed = 1.2,        -- Heavy and sluggish
        damage = 5
    },
    {
        name = "tin",
        desc = "Tin",
        color = "#ebebeb",
        uses = 15,
        speed = 1.6,
        damage = 4
    },
    {
        name = "lithium",
        desc = "Lithium",
        color = "#e0e0e0",
        uses = 12,          -- Extremely reactive/soft
        speed = 1.5,
        damage = 3
    },
    {
        name = "tungsten",
        desc = "Tungsten",
        color = "#3d4246",
        uses = 80,          -- Highest durability (very robust)
        speed = 2.5,
        damage = 7
    },
    {
        name = "sulfur",
        desc = "Sulfur",
        color = "#e6e6fa",
        uses = 10,          -- Brittle
        speed = 1.2,
        damage = 3
    },
    {
        name = "silicon",
        desc = "Silicon",
        color = "#555555",
        uses = 15,
        speed = 2.0,
        damage = 4
    },
    {
        name = "carbon",
        desc = "Carbon",
        color = "#222222",
        uses = 50,          -- Intended toward diamond/carbon fiber
        speed = 3.5,
        damage = 7
    },
    {
        name = "uranium",
        desc = "Uranium",
        color = "#39ff14",
        uses = 45,
        speed = 2.8,
        damage = 9          -- High damage due to radioactivity
    },
    {
        name = "thorium",
        desc = "Thorium",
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
        desc = "Magnesium",
        color = "#e3e4e5",
        uses = 22,          -- Very lightweight metal
        speed = 2.4,
        damage = 4
    },
    {
        name = "manganese",
        desc = "Manganese",
        color = "#b5a6a5",
        uses = 45,          -- Important for tough alloys
        speed = 2.2,
        damage = 6
    },
    {
        name = "chromium",
        desc = "Chromium",
        color = "#dedffc",
        uses = 55,          -- Very hard
        speed = 2.8,
        damage = 7
    },
    {
        name = "cobalt",
        desc = "Cobalt",
        color = "#2b5182",
        uses = 42,
        speed = 2.4,
        damage = 6
    },
    {
        name = "calcium",
        desc = "Calcium",
        color = "#ebe1d2",
        uses = 15,
        speed = 1.5,
        damage = 3
    },
    {
        name = "barium",
        desc = "Barium",
        color = "#d1ffd1",
        uses = 25,
        speed = 1.8,
        damage = 4
    },
    {
        name = "strontium",
        desc = "Strontium",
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
        desc = "Sodium",
        color = "#dadbdc",
        uses = 8,           -- Extremely soft
        speed = 1.2,
        damage = 2
    },
    {
        name = "potassium",
        desc = "Potassium",
        color = "#b0c4de",
        uses = 7,
        speed = 1.1,
        damage = 2
    },
    {
        name = "phosphorus",
        desc = "Phosphorus",
        color = "#e6cd91",
        uses = 10,
        speed = 1.0,
        damage = 3
    },
    {
        name = "oxygen",
        desc = "Oxygen",
        color = "#b0e0e6",   -- Light blue (visualized as liquefied element)
        uses = 18,
        speed = 2.5,
        damage = 3
    },
    {
        name = "hydrogen",
        desc = "Hydrogen",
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
        desc = "Vanadium",
        color = "#93a3a3",
        uses = 50,          -- Robust
        speed = 2.5,
        damage = 7
    },
    {
        name = "zirconium",
        desc = "Zirconium",
        color = "#ccd7d7",
        uses = 58,
        speed = 2.7,
        damage = 6
    },
    {
        name = "molybdenum",
        desc = "Molybdenum",
        color = "#a2b5cd",
        uses = 60,          -- Highly heat- and wear-resistant
        speed = 2.6,
        damage = 7
    },
    {
        name = "mercury",
        desc = "Mercury",
        color = "#9c9c9c",   -- Liquid silver-gray
        uses = 10,          -- Poor durability (since it is actually liquid)
        speed = 1.0,
        damage = 5          -- Poison aspect
    },
    {
        name = "cadmium",
        desc = "Cadmium",
        color = "#dfdfdf",
        uses = 20,
        speed = 1.7,
        damage = 4
    },
    {
        name = "antimony",
        desc = "Antimony",
        color = "#cd7f32",
        uses = 22,
        speed = 1.9,
        damage = 5
    },
    {
        name = "bismuth",
        desc = "Bismuth",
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
        desc = "Fluorine",
        color = "#99ffcc",
        uses = 5,           -- Extremely reactive, wears out instantly
        speed = 1.0,
        damage = 2
    },
    {
        name = "chlorine",
        desc = "Chlorine",
        color = "#ccff99",
        uses = 5,
        speed = 1.0,
        damage = 2
    },
    {
        name = "bromine",
        desc = "Bromine",
        color = "#a52a2a",   -- Red-brown
        uses = 8,
        speed = 1.2,
        damage = 3
    },
    {
        name = "iodine",
        desc = "Iodine",
        color = "#4b0082",   -- Deep violet
        uses = 12,
        speed = 1.4,
        damage = 4
    },
    {
        name = "arsenic",
        desc = "Arsenic",
        color = "#5f9ea0",
        uses = 14,
        speed = 1.6,
        damage = 6          -- High "poison" damage
    },
    {
        name = "germanium",
        desc = "Germanium",
        color = "#9fb6cd",
        uses = 25,
        speed = 2.1,
        damage = 4
    }
}
