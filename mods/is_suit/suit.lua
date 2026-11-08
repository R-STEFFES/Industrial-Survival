-- is_suit/suit.lua
-- Registers the 16 x 4 suit pieces and provides the "full suit worn" check.
--
-- With 3d_armor present the pieces are registered as real 3d_armor armour and
-- the worn check uses armor:get_weared_armor_elements(). Without 3d_armor the
-- pieces are plain tools and a player counts as "wearing" a piece when it sits
-- in their inventory ("own inventory check" fallback).

local S = is_suit.S

-- item name -> element ("head"/"torso"/"legs"/"feet"); used for the worn check
is_suit.armor_items = is_suit.armor_items or {}

local function register_piece(color, part)
    local name = "is_suit:" .. part.suffix .. "_" .. color.name
    is_suit.armor_items[name] = part.element

    local inv_img   = "is_suit_inv_" .. part.suffix .. ".png^[multiply:" .. color.hex
    local worn_tex  = "is_suit_armor_" .. part.suffix .. ".png^[multiply:" .. color.hex
    local prev_tex  = "is_suit_preview_" .. part.suffix .. ".png^[multiply:" .. color.hex

    local groups = {
        armor        = 1,
        armor_use    = 1800,
        is_suit_part = 1,
    }
    groups[part.group] = 1

    local def = {
        description    = color.desc .. " " .. S("Suit") .. " " .. part.desc,
        inventory_image = inv_img,
        wield_image    = inv_img,
        texture        = worn_tex,
        preview        = prev_tex,
        groups         = groups,
        armor_groups   = {fleshy = part.armor_val},
        damage_groups  = {cracky = 3, snappy = 2, choppy = 3, crumbly = 2, level = 2},
    }

    if is_suit.has_armor then
        is_suit.armor_mod():register_armor(name, def)
    else
        minetest.register_tool(name, def)
    end
end

for _, color in ipairs(is_suit.colors) do
    for _, part in ipairs(is_suit.parts) do
        register_piece(color, part)
    end
end

-------------------------------------------------------------------------------
-- WORN-SUIT DETECTION
-------------------------------------------------------------------------------

--- Returns a table element -> item name for the suit pieces the player wears.
function is_suit.get_worn(player)
    local worn = {}

    local A = is_suit.armor_mod()
    if is_suit.has_armor and A and A.get_weared_armor_elements then
        local ok, w = pcall(function() return A:get_weared_armor_elements(player) end)
        if ok and type(w) == "table" then
            for element, item_name in pairs(w) do
                local our_element = is_suit.armor_items[item_name]
                if our_element then
                    worn[our_element] = item_name
                end
            end
        end
        return worn
    end

    -- Fallback (no 3d_armor): scan the player's inventory lists for suit pieces.
    local inv = player and player:get_inventory()
    if not inv then return worn end
    for listname in pairs(inv:get_lists()) do
        if listname ~= "armor" then
            for i = 1, inv:get_size(listname) do
                local item_name = inv:get_stack(listname, i):get_name()
                local our_element = is_suit.armor_items[item_name]
                if our_element and not worn[our_element] then
                    worn[our_element] = item_name
                end
            end
        end
    end
    return worn
end

--- True only when ALL FOUR elements (head, torso, legs, feet) are worn,
--- regardless of colour. Mixing colours is allowed.
--  @return boolean full, table worn
function is_suit.has_full_suit(player)
    local worn = is_suit.get_worn(player)
    for _, element in ipairs(is_suit.element_order) do
        if not worn[element] then
            return false, worn
        end
    end
    return true, worn
end
