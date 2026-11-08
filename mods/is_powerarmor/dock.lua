-- =========================================================================
-- is_powerarmor/dock.lua
-- Power Dock: an is_machines energy consumer that fills suit pieces.
--
-- Feed it from the grid (cable from the generator, or the accumulator in
-- output mode next to it) and it stores up to DOCK_MAX EU.  Insert a suit
-- piece into the charging slot or press "Charge worn suit" to push energy
-- into the chestplate of the player using the dock.
-- =========================================================================

local S = is_powerarmor.S

local FORMNAME = "is_powerarmor:dock"

local module_labels = {
    oxygen     = S("Oxygen Module"),
    light      = S("Light Module"),
    protection = S("Protection Module"),
    speed      = S("Speed Module"),
}

local function energy_bar(x, y, w, h, value, maximum)
    local fs = "box[" .. x .. "," .. y .. ";" .. w .. "," .. h .. ";#333333]"
    if maximum > 0 and value > 0 then
        local width = (value / maximum) * w
        if width > w then width = w end
        if width < 0.02 then width = 0.02 end
        fs = fs .. "box[" .. x .. "," .. y .. ";" .. width .. "," .. h .. ";#ff8a1a]"
    end
    return fs
end

local function build_formspec(pos, player)
    local meta = minetest.get_meta(pos)
    local energy = meta:get_int("energy")
    local max_energy = meta:get_int("max_energy")

    local suit_energy, suit_max, module_order = 0, is_powerarmor.CAPACITY, {}
    local suit_stack = is_powerarmor.worn_chestplate(player)
    if suit_stack then
        suit_energy, suit_max = is_powerarmor.get_energy(suit_stack)
        local _, order = is_powerarmor.get_modules(suit_stack)
        module_order = order
    end

    local fs = "size[8,7.6]" ..
        "label[0.4,0.3;" .. S("--- POWER DOCK ---") .. "]" ..
        "label[0.4,0.75;" .. S("Dock storage: ") .. energy .. " / " .. max_energy .. " EU]" ..
        energy_bar(0.4, 1.1, 7.2, 0.3, energy, max_energy) ..
        "label[0.4,1.6;" .. S("Suit storage: ") .. suit_energy .. " / " .. suit_max .. " EU]" ..
        energy_bar(0.4, 1.95, 7.2, 0.3, suit_energy, suit_max) ..
        "label[0.4,2.6;" .. S("Suit piece to charge:") .. "]" ..
        "list[context;src;3.6,2.95;1,1;]" ..
        "button[0.4,4.1;3.4,0.7;charge_suit;" .. S("Charge worn suit") .. "]"

    local y = 4.95
    if #module_order == 0 then
        fs = fs .. "label[0.4," .. y .. ";" .. S("No modules installed.") .. "]"
    else
        fs = fs .. "label[0.4," .. y .. ";" .. S("Installed modules:") .. "]"
        for i, modname in ipairs(module_order) do
            fs = fs .. "button[0.4," .. (y + i * 0.55) .. ";4.0,0.5;detach_" .. modname ..
                ";" .. S("Remove ") .. (module_labels[modname] or modname) .. "]"
        end
    end

    fs = fs ..
        "list[current_player;main;0,6.1;8,1;]" ..
        "listring[current_player;main]" ..
        "listring[context;src]"
    return fs
end

local function refresh(pos, player)
    minetest.show_formspec(player:get_player_name(), FORMNAME, build_formspec(pos, player))
end

minetest.register_node("is_powerarmor:power_dock", {
    description = S("Power Dock") .. "\n" .. S("Fills the Power Armor energy store from the grid."),
    tiles = {
        "is_powerarmor_dock_top.png", "is_powerarmor_dock_top.png",
        "is_powerarmor_dock_side.png", "is_powerarmor_dock_side.png",
        "is_powerarmor_dock_side.png", "is_powerarmor_dock_front.png",
    },
    paramtype2 = "facedir",
    groups = { cracky = 2, technic_machine = 1, machine_power = 1 },
    is_energy_consumer = true,

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        meta:get_inventory():set_size("src", 1)
        meta:set_int("energy", 0)
        meta:set_int("max_energy", is_powerarmor.DOCK_MAX)
        meta:set_string("infotext", S("Power Dock: idle"))
        minetest.get_node_timer(pos):start(1.0)
    end,

    allow_metadata_inventory_put = function(pos, listname, index, stack, player)
        if listname == "src" and minetest.get_item_group(stack:get_name(), "power_armor") > 0 then
            return stack:get_count()
        end
        return 0
    end,

    on_metadata_inventory_put = function(pos)
        minetest.get_node_timer(pos):start(1.0)
    end,

    on_timer = function(pos, elapsed)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        local energy = meta:get_int("energy")
        local max_energy = meta:get_int("max_energy")
        if max_energy <= 0 then
            max_energy = is_powerarmor.DOCK_MAX
            meta:set_int("max_energy", max_energy)
        end

        local stack = inv:get_stack("src", 1)
        local status = S("idle")

        if not stack:is_empty() then
            if energy > 0 then
                local stored = is_powerarmor.charge_stack(stack, is_powerarmor.DOCK_RATE)
                if stored > 0 then
                    energy = energy - stored
                    inv:set_stack("src", 1, stack)
                    status = S("charging")
                else
                    status = S("piece full")
                end
            else
                status = S("no power")
            end
        end

        meta:set_int("energy", energy)
        meta:set_string("infotext", S("Power Dock: ") .. energy .. " / " .. max_energy ..
            " EU (" .. status .. ")")
        return energy > 0 or not stack:is_empty()
    end,

    on_rightclick = function(pos, node, clicker, itemstack, pointed_thing)
        if clicker and clicker:is_player() then
            refresh(pos, clicker)
        end
    end,

    on_receive_fields = function(pos, formname, fields, player)
        if not player or not player:is_player() then return end
        local meta = minetest.get_meta(pos)
        local name = player:get_player_name()

        if fields.charge_suit then
            local energy = meta:get_int("energy")
            local stack, listname, index, inv = is_powerarmor.worn_chestplate(player)
            if not stack then
                minetest.chat_send_player(name, S("[Power Armor] Wear the chestplate first."))
            elseif energy <= 0 then
                minetest.chat_send_player(name, S("[Power Armor] The dock has no energy."))
            else
                local stored = is_powerarmor.charge_stack(stack, math.min(5000, energy))
                is_powerarmor.commit(inv, listname, index, stack)
                meta:set_int("energy", energy - stored)
                if stored <= 0 then
                    minetest.chat_send_player(name, S("[Power Armor] The suit is already full."))
                end
            end
            refresh(pos, player)
            return
        end

        for modname in pairs(is_powerarmor.module_defs) do
            if fields["detach_" .. modname] then
                local ok, err = is_powerarmor.detach_module(player, modname)
                if not ok and err then
                    minetest.chat_send_player(name, "[Power Armor] " .. err)
                end
                refresh(pos, player)
                return
            end
        end
    end,
})

-- Node timers stop when the block unloads; restart them on load.
minetest.register_lbm({
    name = "is_powerarmor:rekindle_dock",
    nodenames = { "is_powerarmor:power_dock" },
    run_at_every_load = true,
    action = function(pos, node)
        local timer = minetest.get_node_timer(pos)
        if not timer:is_started() then
            timer:start(1.0)
        end
    end,
})
