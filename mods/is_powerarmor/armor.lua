-- =========================================================================
-- is_powerarmor/armor.lua
-- The four metal suit pieces.  With 3d_armor they become real armour
-- (armor:register_armor, the mod itself is not touched); without it they
-- are plain tools and the "worn" check falls back to the inventory.
-- =========================================================================

local function register_piece(part)
    -- 3d_armor expects a "_material" suffix on the item name
    local name = "is_powerarmor:" .. part.suffix .. "_titan"
    is_powerarmor.piece_element[name] = part.element

    local groups = {
        armor        = 1,
        armor_use    = 2500,
        power_armor  = 1,
    }
    groups[part.group] = 1

    local def = {
        description    = part.desc,
        inventory_image = "is_powerarmor_inv_" .. part.suffix .. ".png",
        wield_image    = "is_powerarmor_inv_" .. part.suffix .. ".png",
        texture        = "is_powerarmor_armor_" .. part.suffix .. ".png",
        preview        = "is_powerarmor_preview_" .. part.suffix .. ".png",
        groups         = groups,
        armor_groups   = { fleshy = part.armor_val },
        damage_groups  = { cracky = 2, snappy = 1, choppy = 2, crumbly = 1, level = 3 },
        stack_max      = 1,
    }

    if is_powerarmor.has_armor then
        is_powerarmor.armor_mod():register_armor(name, def)
    else
        minetest.register_tool(name, def)
    end
end

for _, part in ipairs(is_powerarmor.pieces) do
    register_piece(part)
end

-------------------------------------------------------------------------------
-- Charging helper for "wear style" chargers (is_machines charging station
-- uses wear, not meta) - documented as not used for the suit energy.
-------------------------------------------------------------------------------

--- Fills a suit piece stack by `amount` EU. Returns EU stored.
function is_powerarmor.charge_item(stack, amount)
    if not stack or stack:is_empty() then return 0 end
    if not is_powerarmor.piece_element[stack:get_name()] then return 0 end
    return is_powerarmor.charge_stack(stack, amount)
end
