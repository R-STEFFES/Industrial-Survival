-- =======================================================================
-- Industrial Survival MACHINES - FLUID FILLER - FIXED
-- =======================================================================

local S = minetest.get_translator("is_machines")

local sides = {"top", "bottom", "front", "back", "left", "right"}

-- Extended color definitions (synchronized with the Gold Washer)
local function get_side_color(mode)
    if mode == 1 then return "#3366ff" end -- Blue (Item Input)
    if mode == 2 then return "#ffaa00" end -- Orange (Item Output)
    if mode == 3 then return "#00cc44" end -- Green (Fluid Input)
    if mode == 4 then return "#b300b3" end -- Purple (Fluid Output)
    if mode == 5 then return "#ff3333" end -- Red (I/O / ME-Interface)
    return "#555555" -- Gray (Off)
end

local function update_filler_formspec(pos)
    local meta = minetest.get_meta(pos)
    local tank_amount = meta:get_int("tank_amount")
    local tank_max = 8000
    local energy = meta:get_int("energy")
    local energy_max = 4000
    local status = meta:get_string("status_msg") or S("Ready")

    local m_top    = meta:get_int("side_top")
    local m_bottom = meta:get_int("side_bottom")
    local m_front  = meta:get_int("side_front")
    local m_back   = meta:get_int("side_back")
    local m_left   = meta:get_int("side_left")
    local m_right  = meta:get_int("side_right")

    local formspec = "size[9,9.5]" ..
        "label[0.5,0.3;" .. S("--- FLUID FILLER ---") .. "]" ..
        "label[0.5,0.8;" .. S("Status: ") .. status .. "]" ..

        -- Tank gauge
        "label[0.5,1.3;" .. S("Internal Tank: ") .. tank_amount .. " / " .. tank_max .. " mb]" ..
        "box[0.5,1.7;3.5,0.2;#333333]" ..
        (tank_amount > 0 and "box[0.5,1.7;" .. (tank_amount / tank_max * 3.5) .. ",0.2;#00d4ff]" or "") ..

        -- Energy display
        "label[4.5,1.3;" .. S("Energy: ") .. energy .. " / " .. energy_max .. " EU]" ..
        "box[4.5,1.7;3.5,0.2;#333333]" ..
        (energy > 0 and "box[4.5,1.7;" .. (energy / energy_max * 3.5) .. ",0.2;#ffff00]" or "") ..

        -- Slots
        "label[0.5,2.3;" .. S("Empty Vessel:") .. "]" ..
        "list[context;src;0.5,2.7;1,1;]" ..
        "image[2.0,2.7;1,1;gui_furnace_arrow_bg.png^[transformR270]" ..
        "label[3.5,2.3;" .. S("Filled:") .. "]" ..
        "list[context;dst;3.5,2.7;1,1;]" ..

        -- Side Configuration (Compact D-Pad retained, colors now cycle through all 6 modes)
        "label[5.5,2.3;" .. S("Side Configuration:") .. "]" ..
        "style[btn_top;bgcolor=" .. get_side_color(m_top) .. "]" ..
        "button[6.5,2.8;1.0,0.6;btn_top;" .. S("Top") .. "]" ..
        "style[btn_bottom;bgcolor=" .. get_side_color(m_bottom) .. "]" ..
        "button[6.5,4.0;1.0,0.6;btn_bottom;" .. S("Bottom") .. "]" ..
        "style[btn_left;bgcolor=" .. get_side_color(m_left) .. "]" ..
        "button[5.3,3.4;1.0,0.6;btn_left;" .. S("Left") .. "]" ..
        "style[btn_front;bgcolor=" .. get_side_color(m_front) .. "]" ..
        "button[6.5,3.4;1.0,0.6;btn_front;" .. S("Front") .. "]" ..
        "style[btn_right;bgcolor=" .. get_side_color(m_right) .. "]" ..
        "button[7.7,3.4;1.0,0.6;btn_right;" .. S("Right") .. "]" ..

        "list[current_player;main;0.5,5.3;8,4;]" ..
        "listring[current_player;main]" ..
        "listring[context;src]" ..
        "listring[context;dst]"

    meta:set_string("formspec", formspec)
end

minetest.register_node("is_machines:fluid_filler", {
    description = S("Fluid Filler"),
    tiles = {
        "is_machines_machine_top.png", "is_machines_machine_bottom.png",
        "is_machines_machine_side.png", "is_machines_machine_side.png",
        "is_machines_machine_side.png", "is_machines_filler_front.png"
    },
    paramtype2 = "facedir",

    -- FIX: Groups expanded to allow cables to dock
    groups = {
        cracky = 2,
        machine_fluid = 1,
        machine_item = 1,
        machine_power = 1,      -- Important for energyduct.lua optical connection
        technic_machine = 1     -- As a safeguard for other power lines
    },
    is_energy_consumer = true,

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("src", 1)
        inv:set_size("dst", 1)
        meta:set_int("tank_amount", 0)
        meta:set_int("energy", 0)
        meta:set_int("max_energy", 4000)

        -- FIX: Set sensible default automation for a filler
        meta:set_int("side_top", 3)    -- Top default FLUID INPUT (Green) -> Let the water flow!
        meta:set_int("side_left", 1)   -- Left default ITEM INPUT (Blue) -> Empty buckets in
        meta:set_int("side_right", 2)  -- Right default ITEM OUTPUT (Orange) -> Full buckets out
        meta:set_int("side_bottom", 0)
        meta:set_int("side_front", 0)
        meta:set_int("side_back", 0)

        update_filler_formspec(pos)
    end,

    on_receive_fields = function(pos, formname, fields, sender)
        local meta = minetest.get_meta(pos)
        for _, side in ipairs(sides) do
            if fields["btn_" .. side] then
                local mode = meta:get_int("side_" .. side)
                -- FIX: Mode switching expanded to all 6 states (0 to 5)
                meta:set_int("side_" .. side, (mode + 1) % 6)
                update_filler_formspec(pos)
            end
        end
    end,

    -- Logic for item pipelines (analogous to the washer for clean pipeline support)
    allow_metadata_inventory_put = function(pos, listname, index, stack, player)
        if listname == "src" then return stack:get_count() end
        return 0
    end,

    allow_metadata_inventory_take = function(pos, listname, index, stack, player)
        if listname == "dst" then return stack:get_count() end
        return 0
    end,

    on_timer = function(pos, elapsed)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        local tank = meta:get_int("tank_amount")
        local energy = meta:get_int("energy")
        local src_stack = inv:get_stack("src", 1)

        if src_stack:is_empty() then
            meta:set_string("status_msg", S("Waiting for empty vessels..."))
            update_filler_formspec(pos)
            return true
        end

        -- Filling (Example for standard buckets)
        if src_stack:get_name() == "bucket:bucket_empty" then
            if tank >= 1000 and energy >= 20 then
                if inv:room_for_item("dst", "bucket:bucket_water") then
                    meta:set_int("tank_amount", tank - 1000)
                    meta:set_int("energy", energy - 20)
                    src_stack:take_item(1)
                    inv:set_stack("src", 1, src_stack)
                    inv:add_item("dst", "bucket:bucket_water")
                    meta:set_string("status_msg", S("Filling bucket..."))
                else
                    meta:set_string("status_msg", S("Output full!"))
                end
            else
                meta:set_string("status_msg", S("Not enough water/energy!"))
            end
        else
            meta:set_string("status_msg", S("Invalid vessel!"))
        end

        update_filler_formspec(pos)
        return true
    end,

    on_metadata_inventory_put = function(pos)
        minetest.get_node_timer(pos):start(1.0)
    end,
})
