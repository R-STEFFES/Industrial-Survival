-- is_core/crystals.lua
-- Registers 16 color variants for cave crystals including items, tools & armor.

local S = minetest.get_translator("is_core")

is_core.crystals = {}

local crystal_colors = {
    {name = "white",    desc = S("White"),    color = "#ffffff"},
    {name = "grey",     desc = S("Grey"),     color = "#858585"},
    {name = "black",    desc = S("Black"),    color = "#242424"},
    {name = "red",      desc = S("Red"),      color = "#ff2424"},
    {name = "orange",   desc = S("Orange"),   color = "#ff8800"},
    {name = "yellow",   desc = S("Yellow"),   color = "#ffee00"},
    {name = "green",    desc = S("Green"),    color = "#12d312"},
    {name = "lime",     desc = S("Lime"),     color = "#00ff88"},
    {name = "cyan",     desc = S("Cyan"),     color = "#00e5ff"},
    {name = "skyblue",  desc = S("Sky Blue"), color = "#0088ff"},
    {name = "blue",     desc = S("Blue"),     color = "#2424ff"},
    {name = "violet",   desc = S("Violet"),   color = "#7700ff"},
    {name = "magenta",  desc = S("Magenta"),  color = "#ff00dd"},
    {name = "purple",   desc = S("Purple"),   color = "#a000a0"},
    {name = "pink",     desc = S("Pink"),     color = "#ff99aa"},
    {name = "brown",    desc = S("Brown"),    color = "#8b5a2b"}
}

for _, c in ipairs(crystal_colors) do
    local nodename = "is_core:crystal_" .. c.name
    local itemname = "is_core:crystal_shard_" .. c.name

    -- Export for mapgen
    table.insert(is_core.crystals, nodename)

    ---------------------------------------------------------------------------
    -- A. THE CRYSTAL NODE (Coloring the grayscale plant texture)
    ---------------------------------------------------------------------------
    minetest.register_node(nodename, {
        description = c.desc .. " " .. S("Cave Crystal"),
        drawtype = "plantlike",
        visual_scale = 0.8,
        tiles = {"is_core_crystal.png^[multiply:" .. c.color},
        inventory_image = "is_core_crystal.png^[multiply:" .. c.color,
        paramtype = "light",
        light_source = 12, -- All crystals glow in the dark!
        walkable = false,
        climbable = false,
        sunlight_propagates = true,
        selection_box = {
            type = "fixed",
            fixed = {-0.2, -0.5, -0.2, 0.2, 0.3, 0.2}
        },
        groups = {snappy = 3, attached_node = 1, crystal = 1},
        sounds = {footstep = {name = "default_glass_footstep", gain = 0.5}},
        drop = itemname, -- Drops the shard
    })

    ---------------------------------------------------------------------------
    -- B. THE SHARD ITEM (The raw material)
    ---------------------------------------------------------------------------
    minetest.register_craftitem(itemname, {
        description = c.desc .. " " .. S("Crystal Shard"),
        inventory_image = "is_core_crystal_shard.png^[multiply:" .. c.color,
    })

    ---------------------------------------------------------------------------
    -- C. TOOLS (Balance: Similar to titanium, but magical/fast)
    ---------------------------------------------------------------------------
    local tools = {
        {"pick",   S("Pickaxe")},
        {"axe",    S("Axe")},
        {"shovel", S("Shovel")},
        {"sword",  S("Sword")}
    }

    for _, t in ipairs(tools) do
        local tool_texture = "is_core_tool_head_" .. t[1] .. ".png^[multiply:" .. c.color .. "^is_core_" .. t[1] .. "_handle.png"

        minetest.register_tool("is_core:" .. t[1] .. "_crystal_" .. c.name, {
            description = c.desc .. " " .. S("Crystal") .. " " .. t[2],
            inventory_image = tool_texture,
            wield_image = tool_texture,
            tool_capabilities = {
                full_punch_interval = 0.9,
                max_drop_level = 2,
                groupcaps = {
                    cracky = {times={[1]=2.5, [2]=1.5, [3]=0.8}, uses=45, maxlevel=2},
                    crumbly = {times={[1]=2.5, [2]=1.5, [3]=0.8}, uses=45, maxlevel=2},
                    choppy = {times={[1]=2.5, [2]=1.5, [3]=0.8}, uses=45, maxlevel=2},
                },
                damage_groups = {fleshy=(t[1] == "sword" and 7 or 3)},
            }
        })
    end

    ---------------------------------------------------------------------------
    -- D. ARMOR (Uses the existing 3d_armor system)
    ---------------------------------------------------------------------------
    local armor_types = {
        {suffix = "helmet",     desc = S("Helmet"),      element = "armor_head",  armor_val = 12},
        {suffix = "chestplate", desc = S("Chestplate"),  element = "armor_torso", armor_val = 24},
        {suffix = "leggings",   desc = S("Leggings"),    element = "armor_legs",  armor_val = 18},
        {suffix = "boots",      desc = S("Boots"),       element = "armor_feet",  armor_val = 6}
    }

    for _, arm in ipairs(armor_types) do
        armor:register_armor("is_core:" .. arm.suffix .. "_crystal_" .. c.name, {
            description = c.desc .. " " .. S("Crystal") .. " " .. arm.desc,
            inventory_image = "is_core_inv_" .. arm.suffix .. ".png^[multiply:" .. c.color,
            texture = "is_core_armor_" .. arm.suffix .. ".png^[multiply:" .. c.color .. "^[combine:1x1:0,0=blank",
            preview = "is_core_preview_" .. arm.suffix .. ".png^[multiply:" .. c.color .. "^[combine:1x1:0,0=blank",
            groups = {
                armor = 1,
                [arm.element] = 1,
                armor_heal = 5, -- Crystals give a small healing bonus
                armor_use = 400,
            },
            armor_groups = {fleshy = arm.armor_val},
            damage_groups = {cracky=3, snappy=3, choppy=3, crumbly=3, level=2},
        })
    end

    ---------------------------------------------------------------------------
    -- E. CRAFTING RECIPES (From shards)
    ---------------------------------------------------------------------------
    local stick = "default:stick"

    -- Tools
    minetest.register_craft({ output = "is_core:pick_crystal_" .. c.name, recipe = {{itemname, itemname, itemname}, {"", stick, ""}, {"", stick, ""}} })
    minetest.register_craft({ output = "is_core:axe_crystal_" .. c.name, recipe = {{itemname, itemname, ""}, {itemname, stick, ""}, {"", stick, ""}} })
    minetest.register_craft({ output = "is_core:shovel_crystal_" .. c.name, recipe = {{itemname, "", ""}, {stick, "", ""}, {stick, "", ""}} })
    minetest.register_craft({ output = "is_core:sword_crystal_" .. c.name, recipe = {{itemname, "", ""}, {itemname, "", ""}, {stick, "", ""}} })

    -- Armor
    minetest.register_craft({ output = "is_core:helmet_crystal_" .. c.name, recipe = {{itemname, itemname, itemname}, {itemname, "", itemname}} })
    minetest.register_craft({ output = "is_core:chestplate_crystal_" .. c.name, recipe = {{itemname, "", itemname}, {itemname, itemname, itemname}, {itemname, itemname, itemname}} })
    minetest.register_craft({ output = "is_core:leggings_crystal_" .. c.name, recipe = {{itemname, itemname, itemname}, {itemname, "", itemname}, {itemname, "", itemname}} })
    minetest.register_craft({ output = "is_core:boots_crystal_" .. c.name, recipe = {{itemname, "", itemname}, {itemname, "", itemname}} })
end
