-- =======================================================================
-- Industrial Survival MACHINES - RECIPES FOR GOLD WASHER (REVISED)
-- =======================================================================

is_machines = is_machines or {}
is_machines.washer_recipes = {}

-- Helper function to easily add recipes
local function register_washer_recipe(input_item, guaranteed_output, extra_drops)
    is_machines.washer_recipes[input_item] = {
        output = guaranteed_output or "",
        drops = extra_drops or {}
    }
end

-- =======================================================================
-- 1. RECIPES FOR ALL RAW CLAY TYPES
-- =======================================================================
-- Processes all raw clay types from is_core into cleaned clay + rare ores
local clay_types = {
    {
        name = "brown",
        drops = {
            { item = "is_core:nugget_iron", chance = 0.05 },
            { item = "is_core:nugget_copper", chance = 0.02 }
        }
    },
    {
        name = "yellow",
        drops = {
            { item = "is_core:nugget_gold", chance = 0.001 } -- 0.1% Gold
        }
    },
    {
        name = "red",
        drops = {
            { item = "is_core:nugget_iron",     chance = 0.08 }, -- 8% Iron
            { item = "is_core:nugget_aluminum", chance = 0.02 }  -- 2% Aluminum
        }
    },
    {
        name = "grey",
        drops = {
            { item = "is_core:nugget_silver", chance = 0.03 },
            { item = "is_core:nugget_tin",    chance = 0.02 }
        }
    },
}

for _, c in ipairs(clay_types) do
    register_washer_recipe("is_core:clay_raw_" .. c.name, "is_core:clay_clean_" .. c.name, c.drops)
end

-- =======================================================================
-- 2. RECIPES FOR GRAVEL
-- =======================================================================
-- Outputs Flint by default and drops nuggets rarely
local gravel_drops = {
    { item = "is_core:nugget_iron",   chance = 0.06 },  -- 6%
    { item = "is_core:nugget_copper", chance = 0.04 },  -- 4%
    { item = "is_core:nugget_gold",   chance = 0.002 }, -- 0.2%
    { item = "is_core:nugget_silver", chance = 0.01 },  -- 1%
}

-- Registration for is_core gravel and Minetest default gravel
register_washer_recipe("is_core:gravel", "default:flint", gravel_drops)
register_washer_recipe("default:gravel", "default:flint", gravel_drops)

-- =======================================================================
-- 3. RECIPES FOR SAND
-- =======================================================================
-- Sand gets washed away (guaranteed = ""), but drops nuggets & yellow clay
local sand_drops = {
    { item = "is_core:clay_clean_yellow", chance = 0.15 }, -- 15% chance for clean yellow clay
    { item = "is_core:nugget_gold",       chance = 0.005 }, -- 0.5% Gold
    { item = "is_core:nugget_copper",     chance = 0.03 },  -- 3% Copper
    { item = "is_core:nugget_iron",       chance = 0.05 },  -- 5% Iron
}

-- Registration for is_core sand and Minetest default sand
register_washer_recipe("is_core:sand", "", sand_drops)
register_washer_recipe("default:sand", "", sand_drops)

-- =======================================================================
-- 4. ADDITIONAL DEFAULT RECIPES (COMPAT)
-- =======================================================================
register_washer_recipe("default:dirt", "default:clay_lump", {
    { item = "default:sand",            chance = 0.40 },
    { item = "default:gravel",          chance = 0.20 },
    { item = "is_core:nugget_iron",    chance = 0.02 },
    { item = "is_core:nugget_silver",  chance = 0.005 }
})
