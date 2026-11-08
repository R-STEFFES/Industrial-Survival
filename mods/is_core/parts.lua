-- =========================================================================
-- is_core / parts.lua
-- Platten und Zahnraeder aus jedem Metall (Vorgabe Raphael, 08.11.2026).
--
-- Ein Zahnrad oder eine Platte gibt es fuer jedes echte Metall in elements.lua.
-- Gase und Nichtmetalle (Sauerstoff, Wasserstoff, Kohlenstoff, Schwefel,
-- Phosphor, die Halogene) bekommen keine mechanischen Teile - aus Kohlenstoff
-- walzt man kein Blech. Halbmetalle (Silizium, Germanium, Arsen) sind bewusst
-- nicht dabei; die Halbleiterkette von is_industry deckt Silizium schon ab.
--
-- Texturen sind neutral gezeichnet (is_core_plate.png / is_core_gear.png) und
-- werden wie Ingot/Lump/Nugget mit der Elementfarbe multipliziert, damit alle
-- 31 Metalle ohne eigene Bilddatei auskommen.
-- =========================================================================

local S = minetest.get_translator("is_core")

is_core.metals = {
    "gold", "silver", "platinum", "iron", "copper", "aluminum", "titanium",
    "nickel", "zinc", "lead", "tin", "lithium", "tungsten", "uranium", "thorium",
    "magnesium", "manganese", "chromium", "cobalt", "calcium", "barium",
    "strontium", "sodium", "potassium", "vanadium", "zirconium", "molybdenum",
    "mercury", "cadmium", "antimony", "bismuth", "indium",
}

local element_by_name = {}
for _, e in ipairs(elements) do
    element_by_name[e.name] = e
end

is_core.parts_registered = 0

for _, metal in ipairs(is_core.metals) do
    local e = element_by_name[metal]
    if not e then
        minetest.log("warning", "[is_core] parts: unbekanntes Metall '" .. metal .. "' in der Liste")
    else
        minetest.register_craftitem("is_core:plate_" .. metal, {
            description = e.desc .. " " .. S("Plate"),
            inventory_image = "is_core_plate.png^[multiply:" .. e.color,
        })
        minetest.register_craftitem("is_core:gear_" .. metal, {
            description = e.desc .. " " .. S("Gear"),
            inventory_image = "is_core_gear.png^[multiply:" .. e.color,
        })

        -- Ingot auswalzen zu einer Platte, vier Platten ergeben ein Zahnrad.
        minetest.register_craft({
            output = "is_core:plate_" .. metal,
            recipe = {{"is_core:ingot_" .. metal}},
        })
        minetest.register_craft({
            output = "is_core:gear_" .. metal,
            recipe = {
                {"is_core:plate_" .. metal, "is_core:plate_" .. metal},
                {"is_core:plate_" .. metal, "is_core:plate_" .. metal},
            },
        })

        is_core.parts_registered = is_core.parts_registered + 2
    end
end

minetest.log("action", string.format("[is_core] %d Metallteile registriert (%d Metalle x Platte/Zahnrad)",
    is_core.parts_registered, #is_core.metals))
