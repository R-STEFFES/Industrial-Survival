-- =======================================================================
-- Industrial Survival MACHINES - GOLD WASHER (INTELLIGENT SIDE CONTROL)
-- =======================================================================

local S = minetest.get_translator("is_machines")

local sides = {"top", "bottom", "front", "back", "left", "right"}

-- Extended color definitions for side modes
local function get_side_color(mode)
    if mode == 1 then return "#3366ff" end -- Blue (Item Input)
    if mode == 2 then return "#ffaa00" end -- Orange (Item Output)
    if mode == 3 then return "#00cc44" end -- Green (Fluid Input)
    if mode == 4 then return "#b300b3" end -- Purple (Fluid Output)
    if mode == 5 then return "#ff3333" end -- Red (Input/Output / ME-Interface)
    return "#555555" -- Gray (Disabled)
end

local function get_side_text(mode)
    if mode == 1 then return S("Item In") end
    if mode == 2 then return S("Item Out") end
    if mode == 3 then return S("Fluid In") end
    if mode == 4 then return S("Fluid Out") end
    if mode == 5 then return S("I/O (ME)") end
    return S("Off")
end

local function update_washer_formspec(pos)
    local meta = minetest.get_meta(pos)
    local tank_amount = meta:get_int("tank_amount")
    local energy = meta:get_int("energy")
    local status = meta:get_string("status_msg") or S("Ready")

    local m_top    = meta:get_int("side_top")
    local m_bottom = meta:get_int("side_bottom")
    local m_front  = meta:get_int("side_front")
    local m_back   = meta:get_int("side_back")
    local m_left   = meta:get_int("side_left")
    local m_right  = meta:get_int("side_right")

    local formspec = "size[11,9.5]" ..
        "label[0.5,0.3;" .. S("--- GOLD WASHER ---") .. "]" ..
        "label[0.5,0.8;" .. S("Status: ") .. status .. "]" ..

        -- Tank & Energy Display
        "label[0.5,1.3;" .. S("Water: ") .. tank_amount .. " / 8000 mb]" ..
        "box[0.5,1.7;3.5,0.2;#333333]" ..
        (tank_amount > 0 and "box[0.5,1.7;" .. (tank_amount / 8000 * 3.5) .. ",0.2;#00d4ff]" or "") ..

        "label[4.5,1.3;" .. S("Energy: ") .. energy .. " / 4000 EU]" ..
        "box[4.5,1.7;3.5,0.2;#333333]" ..
        (energy > 0 and "box[4.5,1.7;" .. (energy / 4000 * 3.5) .. ",0.2;#ffff00]" or "") ..

        -- Inventory Slots
        "label[0.5,2.2;" .. S("Input (Dirt/Sand):") .. "]" ..
        "list[context;src;0.5,2.6;1,1;]" ..
        "label[2.5,2.2;" .. S("Output (Nuggets/Clay):") .. "]" ..
        "list[context;dst;2.5,2.6;4,2;]" ..

        -- Side Configuration (Expanded GUI layout)
        "label[7.5,2.2;" .. S("Side Configuration:") .. "]" ..

        "style[btn_top;bgcolor=" .. get_side_color(m_top) .. "]" ..
        "button[7.5,2.6;3.0,0.6;btn_top;" .. S("Top: ") .. get_side_text(m_top) .. "]" ..

        "style[btn_bottom;bgcolor=" .. get_side_color(m_bottom) .. "]" ..
        "button[7.5,3.3;3.0,0.6;btn_bottom;" .. S("Bottom: ") .. get_side_text(m_bottom) .. "]" ..

        "style[btn_front;bgcolor=" .. get_side_color(m_front) .. "]" ..
        "button[7.5,4.0;3.0,0.6;btn_front;" .. S("Front: ") .. get_side_text(m_front) .. "]" ..

        "style[btn_back;bgcolor=" .. get_side_color(m_back) .. "]" ..
        "button[7.5,4.7;3.0,0.6;btn_back;" .. S("Back: ") .. get_side_text(m_back) .. "]" ..

        "style[btn_left;bgcolor=" .. get_side_color(m_left) .. "]" ..
        "button[7.5,5.4;3.0,0.6;btn_left;" .. S("Left: ") .. get_side_text(m_left) .. "]" ..

        "style[btn_right;bgcolor=" .. get_side_color(m_right) .. "]" ..
        "button[7.5,6.1;3.0,0.6;btn_right;" .. S("Right: ") .. get_side_text(m_right) .. "]" ..

        "list[current_player;main;0.5,7.0;8,4;]" ..
        "listring[current_player;main]" ..
        "listring[context;src]" ..
        "listring[context;dst]"

    meta:set_string("formspec", formspec)
end

minetest.register_node("is_machines:gold_washer", {
    description = S("Gold Washer"),
    tiles = {
        "is_machines_washer_top.png", "is_machines_machine_bottom.png",
        "is_machines_machine_side.png", "is_machines_machine_side.png",
        "is_machines_machine_side.png", "is_machines_washer_front.png"
    },
    paramtype2 = "facedir",

    -- FIX: Groups added so cables and itemducts can dock!
    groups = {
        cracky = 2,
        machine_fluid = 1,
        machine_item = 1,
        machine_power = 1,      -- Important for energyduct.lua (cable connection)
        technic_machine = 1     -- As a safeguard for other power lines
    },
    is_energy_consumer = true,

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("src", 1)
        inv:set_size("dst", 8)
        meta:set_int("tank_amount", 0)
        meta:set_int("energy", 0)
        meta:set_int("max_energy", 4000)

        -- Default side modes (0 = Off, 1 = Item In, 2 = Item Out, 3 = Fluid In, 4 = Fluid Out, 5 = I/O)
        meta:set_int("side_top", 3)    -- Top default Fluid Input (Water)
        meta:set_int("side_bottom", 0)
        meta:set_int("side_front", 0)
        meta:set_int("side_back", 0)
        meta:set_int("side_left", 1)   -- Left default Item Input
        meta:set_int("side_right", 2)  -- Right default Item Output

        update_washer_formspec(pos)
    end,

    on_receive_fields = function(pos, formname, fields, sender)
        local meta = minetest.get_meta(pos)
        for _, side in ipairs(sides) do
            if fields["btn_" .. side] then
                local mode = meta:get_int("side_" .. side)
                -- Mode switching from 0 to 5 (6 states)
                meta:set_int("side_" .. side, (mode + 1) % 6)
                update_washer_formspec(pos)
            end
        end
    end,

    -- Logic for item pipelines (itemduct.lua requires these callbacks on direct connection)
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

        -- 1. Check for input
        if src_stack:is_empty() then
            meta:set_string("status_msg", S("Waiting for material..."))
            update_washer_formspec(pos)
            return true
        end

        -- 2. Recipe lookup from external table
        local input_name = src_stack:get_name()
        local recipe = is_machines.washer_recipes[input_name]

        if not recipe then
            meta:set_string("status_msg", S("Recipe not supported!"))
            update_washer_formspec(pos)
            return true
        end

        -- 3. Resource check (Cost per wash cycle: 100mb water + 50 EU)
        if tank < 100 or energy < 50 then
            meta:set_string("status_msg", S("Lack of water/power!"))
            update_washer_formspec(pos)
            return true
        end

        -- 4. Space check in output for the guaranteed main product
        if not inv:room_for_item("dst", recipe.output) then
            meta:set_string("status_msg", S("Output full!"))
            update_washer_formspec(pos)
            return true
        end

        -- If all conditions are met, the washing process starts
        meta:set_string("status_msg", S("Washing..."))

        -- Deduct resources
        meta:set_int("tank_amount", tank - 100)
        meta:set_int("energy", energy - 50)

        -- Consume input item
        src_stack:take_item(1)
        inv:set_stack("src", 1, src_stack)

        -- Add main product to output inventory
        inv:add_item("dst", recipe.output)

        -- Roll for extra drops based on their individual probabilities
        for _, drop in ipairs(recipe.drops) do
            if math.random() <= drop.chance then
                -- Only add if the dst inventory still has room for the rare drop
                if inv:room_for_item("dst", drop.item) then
                    inv:add_item("dst", drop.item)
                end
            end
        end

        update_washer_formspec(pos)
        return true
    end,

    on_metadata_inventory_put = function(pos)
        local timer = minetest.get_node_timer(pos)
        if not timer:is_started() then timer:start(1.0) end
    end,
})
