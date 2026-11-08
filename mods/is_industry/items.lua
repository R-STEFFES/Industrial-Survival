-- =======================================================================
-- is_industry - ITEMS & INTERMEDIATE PRODUCTS
-- =======================================================================

local S = minetest.get_translator("is_industry")

-----------------------------------------------------------------------------
-- 1. INDIUM (jetzt Element von is_core) -------------------------------------
-- Indium ist am 08.11.2026 nach is_core gewandert und wird dort wie jedes
-- andere Metall erzeugt (Erz, Nugget, Powder, Lump, Ingot, Block, Platte,
-- Zahnrad). Die alten is_industry-Namen bleiben als Aliase bestehen, damit
-- vorhandene Welten, Rezepte und Maschinen weiter funktionieren.
-----------------------------------------------------------------------------
minetest.register_alias("is_industry:indium_ingot",  "is_core:ingot_indium")
minetest.register_alias("is_industry:indium_nugget", "is_core:nugget_indium")
minetest.register_alias("is_industry:indium_powder", "is_core:powder_indium")
minetest.register_alias("is_industry:indium_lump",   "is_core:lump_indium")

-----------------------------------------------------------------------------
-- 2. HYDROGEN  -------------------------------------------------------------
-- Placeholder: Industrial Survival has no gas system yet, so hydrogen is
-- represented by a solid "cell" item. Produced by the Electrolyzer from
-- water; consumed by the High-Pressure Workbench.
-----------------------------------------------------------------------------

minetest.register_craftitem("is_industry:hydrogen_cell", {
    description = S("Hydrogen Cell"),
    inventory_image = "is_industry_hydrogen_cell.png",
})

-----------------------------------------------------------------------------
-- 3. SEMICONDUCTOR PRODUCTS -------------------------------------------------
-----------------------------------------------------------------------------

minetest.register_craftitem("is_industry:silicon_bar", {
    description = S("Silicon Bar (Polysilicon)"),
    inventory_image = "is_industry_silicon_bar.png",
})

minetest.register_craftitem("is_industry:silicon_wafer", {
    description = S("Silicon Wafer (Undoped)"),
    inventory_image = "is_industry_silicon_wafer.png",
})

minetest.register_craftitem("is_industry:wafer_p", {
    description = S("p-Doped Wafer (Aluminum)"),
    inventory_image = "is_industry_wafer_p.png",
})

minetest.register_craftitem("is_industry:wafer_n", {
    description = S("n-Doped Wafer (Phosphorus)"),
    inventory_image = "is_industry_wafer_n.png",
})

minetest.register_craftitem("is_industry:chip", {
    description = S("Integrated Circuit (Chip)"),
    inventory_image = "is_industry_chip.png",
})

-----------------------------------------------------------------------------
-- 4. OIL / GAS PRODUCTS (CANISTERS) ----------------------------------------
-- All fluids are represented by sealed canister items. The canister texture
-- is generated once and tinted per product with ^[multiply.
-----------------------------------------------------------------------------

local function canister(name, desc, color)
    minetest.register_craftitem("is_industry:" .. name, {
        description = desc,
        inventory_image = "is_industry_canister.png^[multiply:" .. color,
    })
end

canister("crude_oil_canister",   S("Canister of Crude Oil"),        "#3a2f22")
canister("methane_canister",     S("Canister of Methane"),          "#9fd2ff")
canister("gasoline_canister",    S("Canister of Naphtha / Gasoline"), "#e8d38a")
canister("kerosene_canister",    S("Canister of Kerosene"),         "#7fb2d9")
canister("diesel_canister",      S("Canister of Diesel"),           "#c9a24a")
canister("motor_oil_canister",   S("Canister of Motor Oil"),        "#6b4a1e")
canister("tar_canister",         S("Canister of Tar"),              "#1a1a1a")
