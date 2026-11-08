-- =========================================================================
-- is_powerarmor/modules.lua
-- Installable modules (oxygen, light, protection, speed) and the effects
-- they have while the chestplate has energy.
--
-- Everything optional (is_gas, 3d_armor) is guarded; without those mods the
-- module still installs and drains power, it simply has no extra effect.
-- =========================================================================

local S = is_powerarmor.S

-- The light node has to exist before the module can place it ----------------
is_powerarmor.LIGHT_NODE = "is_powerarmor:light"

minetest.register_node(is_powerarmor.LIGHT_NODE, {
    description = S("Power Armor Lamp"),
    drawtype = "airlike",
    paramtype = "light",
    sunlight_propagates = true,
    walkable = false,
    pointable = false,
    diggable = false,
    buildable_to = true,
    floodable = false,
    light_source = 14,
    groups = { not_in_creative_inventory = 1, is_powerarmor_light = 1 },
    drop = "",
    on_blast = function() end,
})

-------------------------------------------------------------------------------
-- 1. MODULE ITEMS
-------------------------------------------------------------------------------

local module_info = {
    oxygen     = { desc = S("Oxygen Module") },
    light      = { desc = S("Light Module") },
    protection = { desc = S("Protection Module") },
    speed      = { desc = S("Speed Module") },
}

--- Install a module into the worn chestplate. Consumes one item on success.
function is_powerarmor.install_module(player, modname, itemstack)
    if not player or not player:is_player() then return itemstack end
    local stack, listname, index, inv = is_powerarmor.worn_chestplate(player)
    if not stack then
        minetest.chat_send_player(player:get_player_name(),
            S("[Power Armor] Wear the chestplate first."))
        return itemstack
    end

    local set, order = is_powerarmor.get_modules(stack)
    if set[modname] then
        minetest.chat_send_player(player:get_player_name(),
            S("[Power Armor] This module is already installed."))
        return itemstack
    end
    if #order >= 4 then
        minetest.chat_send_player(player:get_player_name(),
            S("[Power Armor] No free module slot."))
        return itemstack
    end

    set[modname] = true
    is_powerarmor.set_modules(stack, set)
    is_powerarmor.commit(inv, listname, index, stack)

    itemstack:take_item(1)
    minetest.chat_send_player(player:get_player_name(),
        S("[Power Armor] Module installed: ") .. module_info[modname].desc)
    return itemstack
end

--- Remove a module from the worn chestplate and hand the item back.
function is_powerarmor.detach_module(player, modname)
    if not is_powerarmor.module_defs[modname] then
        return false, S("Unknown module.")
    end
    local stack, listname, index, inv = is_powerarmor.worn_chestplate(player)
    if not stack then
        return false, S("No chestplate worn.")
    end

    local set = is_powerarmor.get_modules(stack)
    if not set[modname] then
        return false, S("Module not installed.")
    end

    set[modname] = nil
    is_powerarmor.set_modules(stack, set)
    is_powerarmor.commit(inv, listname, index, stack)

    local item = "is_powerarmor:module_" .. modname
    if inv:room_for_item("main", item) then
        inv:add_item("main", item)
    else
        minetest.add_item(player:get_pos(), item)
    end
    return true
end

for modname in pairs(module_info) do
    local def = is_powerarmor.module_defs[modname]
    minetest.register_craftitem("is_powerarmor:module_" .. modname, {
        description = module_info[modname].desc .. "\n" ..
            S("Consumes ") .. def.cost .. S(" EU/s while the suit is worn.") .. "\n" ..
            S("Right-click to install it into the worn chestplate."),
        inventory_image = "is_powerarmor_module_" .. modname .. ".png",
        wield_image = "is_powerarmor_module_" .. modname .. ".png",
        stack_max = 8,
        groups = { power_armor_module = 1 },

        on_use = function(itemstack, user, pointed_thing)
            if not user or not user:is_player() then return itemstack end
            return is_powerarmor.install_module(user, modname, itemstack)
        end,
    })
end

-------------------------------------------------------------------------------
-- 2. LIGHT MODULE - lamps around the carrier
-------------------------------------------------------------------------------

local light_owner = {}   -- [player name] = { [poshash] = pos }

local function clear_lights(name)
    local owned = light_owner[name]
    if not owned then return end
    for _, pos in pairs(owned) do
        local node = minetest.get_node(pos)
        if node and node.name == is_powerarmor.LIGHT_NODE then
            minetest.remove_node(pos)
        end
    end
    light_owner[name] = nil
end
is_powerarmor.clear_lights = clear_lights

local function update_lights(player, name)
    local pos = player:get_pos()
    if not pos then
        clear_lights(name)
        return
    end

    local center = { x = math.floor(pos.x + 0.5), y = math.floor(pos.y + 0.5), z = math.floor(pos.z + 0.5) }
    local wanted = {}

    for dx = -2, 2 do
        for dy = 0, 2 do
            for dz = -2, 2 do
                if dx * dx + dz * dz <= 5 then
                    local p = { x = center.x + dx, y = center.y + dy, z = center.z + dz }
                    local node = minetest.get_node(p)
                    if node and (node.name == "air" or node.name == is_powerarmor.LIGHT_NODE) then
                        wanted[minetest.hash_node_position(p)] = p
                    end
                end
            end
        end
    end

    local owned = light_owner[name] or {}
    -- remove lamps that are no longer wanted
    for hash, p in pairs(owned) do
        if not wanted[hash] then
            local node = minetest.get_node(p)
            if node and node.name == is_powerarmor.LIGHT_NODE then
                minetest.remove_node(p)
            end
        end
    end
    -- and switch on the new ones
    for hash, p in pairs(wanted) do
        if not owned[hash] then
            local node = minetest.get_node(p)
            if node and node.name == "air" then
                minetest.set_node(p, { name = is_powerarmor.LIGHT_NODE })
            end
        end
    end
    light_owner[name] = wanted
end

-------------------------------------------------------------------------------
-- 3. PROTECTION MODULE - damage reduction on top of the armour value
-------------------------------------------------------------------------------

local PROTECTION_FACTOR = 0.7   -- 30 % less damage while powered

if minetest.register_on_player_hpchange then
    minetest.register_on_player_hpchange(function(player, hp_change, reason)
        if hp_change < 0 and is_powerarmor.is_active(player:get_player_name(), "protection") then
            return hp_change * PROTECTION_FACTOR
        end
        return hp_change
    end, true)
end

-------------------------------------------------------------------------------
-- 4. SPEED MODULE - movement physics
-------------------------------------------------------------------------------

local SPEED_MOD = { speed = 1.35, jump = 1.15 }

local function apply_physics(player, on)
    if not player or not player.set_physics_override then return end
    if on then
        player:set_physics_override({ speed = SPEED_MOD.speed, jump = SPEED_MOD.jump })
    else
        player:set_physics_override({ speed = 1.0, jump = 1.0 })
    end
end
is_powerarmor.reset_physics = function(player)
    apply_physics(player, false)
end

-------------------------------------------------------------------------------
-- 5. EFFECT TICK (1 s)
-------------------------------------------------------------------------------

local tick = 0.0

minetest.register_globalstep(function(dtime)
    tick = tick + dtime
    if tick < 1.0 then return end
    tick = tick - 1.0

    for _, player in ipairs(minetest.get_connected_players()) do
        local name = player:get_player_name()
        local stack, listname, index, inv = is_powerarmor.worn_chestplate(player)
        local running = {}

        local energy = 0
        if stack then
            energy = is_powerarmor.get_energy(stack)
            local installed = is_powerarmor.get_modules(stack)

            for _, modname in ipairs(is_powerarmor.module_order) do
                if installed[modname] then
                    local cost = is_powerarmor.module_defs[modname].cost
                    if energy >= cost then
                        energy = energy - cost
                        running[modname] = true
                    end
                end
            end

            is_powerarmor.set_energy(stack, energy)
            is_powerarmor.commit(inv, listname, index, stack)
        end

        -- OXYGEN ------------------------------------------------------------
        if running.oxygen then
            player:set_breath(10)
            local pmeta = player:get_meta()
            local oxy_max = 20
            local gas = rawget(_G, "is_gas")
            if gas and tonumber(gas.OXYGEN_MAX) then oxy_max = gas.OXYGEN_MAX end
            pmeta:set_int("survival_oxygen", oxy_max)
            if gas then
                -- the suit keeps its own vacuum exposure counter clean
                pmeta:set_int("is_gas_vacuum_time", 0)
            end
        end

        -- LIGHT ------------------------------------------------------------
        if running.light then
            update_lights(player, name)
        else
            clear_lights(name)
        end

        -- PROTECTION / SPEED ------------------------------------------------
        is_powerarmor.set_active(name, "oxygen", running.oxygen)
        is_powerarmor.set_active(name, "light", running.light)
        is_powerarmor.set_active(name, "protection", running.protection)

        local speed_was = is_powerarmor.is_active(name, "speed")
        is_powerarmor.set_active(name, "speed", running.speed)
        if running.speed ~= speed_was then
            apply_physics(player, running.speed)
        end
    end
end)

minetest.register_on_leaveplayer(function(player)
    local name = player:get_player_name()
    clear_lights(name)
    is_powerarmor.reset_physics(player)
    for module in pairs(is_powerarmor.module_defs) do
        is_powerarmor.set_active(name, module, false)
    end
end)

minetest.register_on_shutdown(function()
    for name in pairs(light_owner) do
        clear_lights(name)
    end
end)
