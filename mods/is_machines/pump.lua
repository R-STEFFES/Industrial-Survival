-- =======================================================================
-- Industrial Survival MACHINES - STEAM PUMP (WITH INTERNAL TANK & STATUS MONITOR)
-- =======================================================================

local S = minetest.get_translator("is_machines")

local function get_fuel_time(itemstack)
    local fuel = minetest.get_craft_result({method = "fuel", width = 1, items = {itemstack}})
    if fuel and fuel.time and fuel.time > 0 then return fuel.time end
    return 0
end

local function get_side_color(mode)
    if mode == 1 then return "#3366ff" end -- Blue (Input)
    if mode == 2 then return "#ffaa00" end -- Orange (Output)
    return "#555555" -- Gray
end

local sides = {"top", "bottom", "front", "back", "left", "right"}

-- GUI UPDATE (With dynamic status message and tank gauge)
function is_machines.update_pump_formspec(pos)
    local meta = minetest.get_meta(pos)
    local burn_time = meta:get_int("burn_time")
    local max_burn_time = meta:get_int("max_burn_time")

    -- Read tank values
    local tank_amount = meta:get_int("tank_amount")
    local tank_max = 8000
    local status_text = meta:get_string("status_msg") or S("Ready")
    -- Language independent status code, used for the colour of the marker below.
    -- The status message itself is translated, so it must not be matched by text.
    local status_code = meta:get_string("status_code")

    -- Colored marker for status in GUI
    local status_color = "#ffffff"
    if status_code == "active" then
        status_color = "#00ff00" -- Green for operation
    elseif status_code == "warn" then
        status_color = "#ffaa00" -- Orange for warning/stop
    elseif status_code == "" then
        -- Fallback for machines that were placed before status_code existed
        if status_text:find("Active") or status_text:find("Pumping") then
            status_color = "#00ff00"
        elseif status_text:find("No coal") or status_text:find("full") then
            status_color = "#ffaa00"
        end
    end

    local m_top    = meta:get_int("side_top")
    local m_bottom = meta:get_int("side_bottom")
    local m_front  = meta:get_int("side_front")
    local m_back   = meta:get_int("side_back")
    local m_left   = meta:get_int("side_left")
    local m_right  = meta:get_int("side_right")

    local formspec = "size[9,9.5]" ..
        "label[0.5,0.3;" .. S("--- STEAM PUMP CONTROL ---") .. "]" ..

        -- STATUS AND TANK GAUGE
        "label[0.5,0.9;" .. S("Status:") .. "]" ..
        "label[1.5,0.9;" .. status_text .. "]" ..
        "label[0.5,1.4;" .. S("Internal Tank: ") .. tank_amount .. " / " .. tank_max .. " mb]" ..
        "box[0.5,1.8;3.5,0.2;#333333]"

    -- Progress bar for the internal water tank (Light blue)
    if tank_amount > 0 then
        local tank_bar = (tank_amount / tank_max) * 3.5
        formspec = formspec .. "box[0.5,1.8;" .. tank_bar .. ",0.2;#00d4ff]"
    end

    -- FUEL GAUGE
    formspec = formspec ..
        "label[0.5,2.3;" .. S("Fuel Slot:") .. "]" ..
        "list[context;fuel;0.5,2.7;1,1;]" ..
        "box[0.5,4.0;1.5,0.2;#333333]"

    if burn_time > 0 and max_burn_time > 0 then
        local fuel_bar = (burn_time / max_burn_time) * 1.5
        formspec = formspec .. "box[0.5,4.0;" .. fuel_bar .. ",0.2;#ffaa00]"
    end

    -- SIDE CONFIGURATION MATRIX
    formspec = formspec ..
        "label[4.5,1.0;" .. S("Side Configuration (Click):") .. "]" ..
        "label[4.5,1.3;" .. S("Blue = Input | Orange = Output | Gray = Off") .. "]" ..

        "style[btn_top;bgcolor=" .. get_side_color(m_top) .. ";textcolor=#ffffff]" ..
        "button[5.5,1.8;1.2,0.8;btn_top;" .. S("Top") .. "]" ..

        "style[btn_left;bgcolor=" .. get_side_color(m_left) .. ";textcolor=#ffffff]" ..
        "button[4.2,2.7;1.2,0.8;btn_left;" .. S("Left") .. "]" ..

        "style[btn_front;bgcolor=" .. get_side_color(m_front) .. ";textcolor=#ffffff]" ..
        "button[5.5,2.7;1.2,0.8;btn_front;" .. S("Front") .. "]" ..

        "style[btn_right;bgcolor=" .. get_side_color(m_right) .. ";textcolor=#ffffff]" ..
        "button[6.8,2.7;1.2,0.8;btn_right;" .. S("Right") .. "]" ..

        "style[btn_back;bgcolor=" .. get_side_color(m_back) .. ";textcolor=#ffffff]" ..
        "button[8.1,2.7;1.2,0.8;btn_back;" .. S("Back") .. "]" ..

        "style[btn_bottom;bgcolor=" .. get_side_color(m_bottom) .. ";textcolor=#ffffff]" ..
        "button[5.5,3.6;1.2,0.8;btn_bottom;" .. S("Bottom") .. "]"

    -- Player Inventory
    formspec = formspec ..
        "list[current_player;main;0.5,5.3;8,4;]" ..
        "listring[current_player;main]" ..
        "listring[context;fuel]"

    meta:set_string("formspec", formspec)
end

-- PUMP REGISTRATION
minetest.register_node("is_machines:steam_pump", {
    description = S("Steam-powered Water Pump (With 8000mb tank)"),
    tiles = {"is_machines_pump_top.png", "is_machines_pump_bottom.png",
             "is_machines_pump_side.png", "is_machines_pump_side.png",
             "is_machines_pump_side.png", "is_machines_pump_side.png"},
    paramtype2 = "facedir",
    groups = {cracky = 2, machine_fluid = 1, machine_item = 1},

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("fuel", 1)

        -- Set default states
        meta:set_int("side_front", 2) -- Front = Output
        meta:set_int("burn_time", 0)
        meta:set_int("max_burn_time", 0)

        -- Initialize tank
        meta:set_int("tank_amount", 0)
        meta:set_string("status_msg", S("Ready. Waiting for coal."))
        meta:set_string("status_code", "idle")

        is_machines.update_pump_formspec(pos)
    end,

    on_rightclick = function(pos, node, clicker)
        is_machines.update_pump_formspec(pos)
    end,

    on_receive_fields = function(pos, formname, fields, sender)
        local meta = minetest.get_meta(pos)
        local changed = false
        for _, side in ipairs(sides) do
            if fields["btn_" .. side] then
                local mode = meta:get_int("side_" .. side)
                meta:set_int("side_" .. side, (mode + 1) % 3)
                changed = true
            end
        end
        if changed then is_machines.update_pump_formspec(pos) end
    end,

    allow_metadata_inventory_put = function(pos, listname, index, stack, player)
        if listname == "fuel" and get_fuel_time(stack) > 0 then return stack:get_count() end
        return 0
    end,

    on_metadata_inventory_put = function(pos)
        minetest.get_node_timer(pos):start(1.0)
    end,

    on_timer = function(pos, elapsed)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        local burn_time = meta:get_int("burn_time")
        local max_burn_time = meta:get_int("max_burn_time")
        local tank_amount = meta:get_int("tank_amount")
        local tank_max = 8000

        -- 1. CHECK: If the internal tank is full to the brim, the pump pauses to save fuel
        if tank_amount >= tank_max then
            meta:set_string("status_msg", S("Paused: Internal tank full."))
            meta:set_string("status_code", "warn")
            meta:set_string("infotext", S("Pump: Tank full (8000mb)"))
            is_machines.update_pump_formspec(pos)
            return true -- Timer stays active to wait for drainage
        end

        local active = false

        -- 2. FUEL PROCESSING
        if burn_time <= 0 then
            local fuel_stack = inv:get_stack("fuel", 1)
            local fuel_duration = get_fuel_time(fuel_stack)
            if fuel_duration > 0 then
                fuel_stack:take_item(1)
                inv:set_stack("fuel", 1, fuel_stack)
                burn_time = fuel_duration
                max_burn_time = fuel_duration
                meta:set_int("max_burn_time", max_burn_time)
                active = true
            end
        else
            burn_time = burn_time - 1
            active = true
        end

        meta:set_int("burn_time", burn_time)

        -- 3. PUMP LOGIC (Fills the internal tank)
        if active then
            -- We generate 400mb of water per second from the ground/air
            local new_amount = math.min(tank_max, tank_amount + 400)
            meta:set_int("tank_amount", new_amount)

            meta:set_string("status_msg", S("Active: Pumping water... (+400mb/s)"))
            meta:set_string("status_code", "active")
            meta:set_string("infotext", S("Pump: Active - Tank: ") .. new_amount .. " mb")

            -- Calculate absolute directions for visual particle feedback at the outputs
            local node = minetest.get_node(pos)
            local p2 = node.param2
            local relative_dirs = {
                top    = {x=0,  y=1,  z=0}, bottom = {x=0,  y=-1, z=0},
                front  = minetest.facedir_to_dir(p2),
                back   = vector.multiply(minetest.facedir_to_dir(p2), -1),
                left   = {x = minetest.facedir_to_dir(p2).z,  y=0, z = -minetest.facedir_to_dir(p2).x},
                right  = {x = -minetest.facedir_to_dir(p2).z, y=0, z = minetest.facedir_to_dir(p2).x}
            }

            for _, side in ipairs(sides) do
                if meta:get_int("side_" .. side) == 2 then
                    local target_pos = vector.add(pos, relative_dirs[side])
                    local target_node = minetest.get_node(target_pos)
                    if target_node.name:sub(1, 12) == "mylogistics:" then
                        minetest.add_particle({
                            pos = vector.add(target_pos, {x=0, y=0.1, z=0}),
                            velocity = {x=0, y=0.3, z=0},
                            expirationtime = 0.5,
                            size = 2,
                            texture = "bubble.png",
                        })
                    end
                end
            end

            is_machines.update_pump_formspec(pos)
            return true
        else
            meta:set_string("status_msg", S("Waiting: No coal present."))
            meta:set_string("status_code", "warn")
            meta:set_string("infotext", S("Pump: Missing fuel."))
            is_machines.update_pump_formspec(pos)
            return false -- Turns off the timer until new coal is inserted
        end
    end
})
