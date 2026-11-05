-- is_core/tools_armor.lua

local S = minetest.get_translator("is_core")

-- Loop through all elements from your init.lua
for _, elem in ipairs(elements) do

    ---------------------------------------------------------------------------
    -- 1. REGISTER TOOLS
    ---------------------------------------------------------------------------
    local tools = {
        {"pick",   S("Pickaxe")},
        {"axe",    S("Axe")},
        {"shovel", S("Shovel")},
        {"sword",  S("Sword")}
    }

    for _, t in ipairs(tools) do
        -- Dynamic handle: Builds the handle filename matching the tool type (t[1])
        local tool_texture = "is_core_tool_head_" .. t[1] .. ".png^[multiply:" .. elem.color .. "^is_core_" .. t[1] .. "_handle.png"

        minetest.register_tool("is_core:" .. t[1] .. "_" .. elem.name, {
            description = elem.desc .. " " .. t[2],
            inventory_image = tool_texture,
            wield_image = tool_texture,

            tool_capabilities = {
                full_punch_interval = 1.0,
                max_drop_level = 1,
                groupcaps = {
                    cracky = {times={[1]=3.0, [2]=2.0, [3]=1.0}, uses=20, maxlevel=1},
                    crumbly = {times={[1]=3.0, [2]=2.0, [3]=1.0}, uses=20, maxlevel=1},
                    choppy = {times={[1]=3.0, [2]=2.0, [3]=1.0}, uses=20, maxlevel=1},
                },
                damage_groups = {fleshy=(t[1] == "sword" and 6 or 2)},
            }
        })
    end

    ---------------------------------------------------------------------------
    -- 2. REGISTER ARMOR (The clean Luanti texture hack)
    ---------------------------------------------------------------------------
    local armor_types = {
        {suffix = "helmet",     desc = S("Helmet"),      element = "armor_head",  armor_val = 10},
        {suffix = "chestplate", desc = S("Chestplate"),  element = "armor_torso", armor_val = 20},
        {suffix = "leggings",   desc = S("Leggings"),    element = "armor_legs",  armor_val = 15},
        {suffix = "boots",      desc = S("Boots"),       element = "armor_feet",  armor_val = 5}
    }

    for _, arm in ipairs(armor_types) do
        local armor_name = "is_core:" .. arm.suffix .. "_" .. elem.name

        -- The inventory icon
        local inv_image = "is_core_inv_" .. arm.suffix .. ".png^[multiply:" .. elem.color

        -- The 3d_armor console error fix
        local dynamic_texture = "is_core_armor_" .. arm.suffix .. ".png^[multiply:" .. elem.color .. "^[combine:1x1:0,0=blank"
        local dynamic_preview = "is_core_preview_" .. arm.suffix .. ".png^[multiply:" .. elem.color .. "^[combine:1x1:0,0=blank"

        armor:register_armor(armor_name, {
            description = elem.desc .. " " .. arm.desc,
            inventory_image = inv_image,

            texture = dynamic_texture,
            preview = dynamic_preview,

            groups = {
                armor = 1,
                [arm.element] = 1,
                armor_heal = 0,
                armor_use = 500,
            },
            armor_groups = {fleshy = arm.armor_val},
            damage_groups = {cracky=3, snappy=3, choppy=3, crumbly=3, level=1},
        })
    end

    ---------------------------------------------------------------------------
    -- 3. CRAFTING RECIPES
    ---------------------------------------------------------------------------
    local ingot = "is_core:ingot_" .. elem.name
    local stick = "default:stick"

    -- Tools
    minetest.register_craft({
        output = "is_core:pick_" .. elem.name,
        recipe = {
            {ingot, ingot, ingot},
            {"",    stick, ""},
            {"",    stick, ""}
        }
    })

    minetest.register_craft({
        output = "is_core:axe_" .. elem.name,
        recipe = {
            {ingot, ingot, ""},
            {ingot, stick, ""},
            {"",    stick, ""}
        }
    })

    minetest.register_craft({
        output = "is_core:shovel_" .. elem.name,
        recipe = {
            {ingot, "", ""},
            {stick, "", ""},
            {stick, "", ""}
        }
    })

    minetest.register_craft({
        output = "is_core:sword_" .. elem.name,
        recipe = {
            {ingot, "", ""},
            {ingot, "", ""},
            {stick, "", ""}
        }
    })

    -- Armor
    minetest.register_craft({
        output = "is_core:helmet_" .. elem.name,
        recipe = {
            {ingot, ingot, ingot},
            {ingot, "",    ingot},
            {"",    "",    ""}
        }
    })

    minetest.register_craft({
        output = "is_core:chestplate_" .. elem.name,
        recipe = {
            {ingot, "",    ingot},
            {ingot, ingot, ingot},
            {ingot, ingot, ingot}
        }
    })

    minetest.register_craft({
        output = "is_core:leggings_" .. elem.name,
        recipe = {
            {ingot, ingot, ingot},
            {ingot, "",    ingot},
            {ingot, "",    ingot}
        }
    })

    minetest.register_craft({
        output = "is_core:boots_" .. elem.name,
        recipe = {
            {ingot, "",    ingot},
            {ingot, "",    ingot},
            {"",    "",    ""}
        }
    })
end
