-- ==========================================================================
-- Industrial Survival Elevator (is_elevator)
-- --------------------------------------------------------------------------
-- An electric elevator built on top of the is_machines energy grid.
--
--   * is_elevator:shaft    - transparent shaft wall (build the enclosure)
--   * is_elevator:rack     - steel guide rack inside the shaft (decor)
--   * is_elevator:motor    - energy consumer, drives the cabin (grid port)
--   * is_elevator:cabin    - the moving cabin / platform (stand on top)
--   * is_elevator:button   - per-floor call button
--
-- Energy convention (identical to is_machines / is_industry):
--   node definition carries  is_energy_consumer = true
--   metadata fields          energy / max_energy   (unit EU)
--   the motor is charged by cables (is_mylogistics:cable) or directly by a
--   coal generator / accumulator next to it.
--
-- The cabin only moves while the motor holds energy. Each block of travel
-- costs ENERGY_PER_STEP EU. Without power the elevator stays where it is.
-- ==========================================================================

is_elevator = {}

local S = minetest.get_translator("is_elevator")

-- --------------------------------------------------------------------------
-- CONFIGURATION
-- --------------------------------------------------------------------------
local MAX_SHAFT        = 64      -- maximum travel of one shaft (blocks up/down)
local ENERGY_PER_STEP  = 10      -- EU consumed per block travelled
local STEP_TIME        = 0.40    -- seconds per block (speed limit, ~2.5 b/s)
local MOTOR_MAX_ENERGY = 5000    -- internal buffer of the motor (EU)

-- Runtime state --------------------------------------------------------------
is_elevator.rides = {}           -- keyed by "x,z", one active ride per shaft

-- --------------------------------------------------------------------------
-- SMALL HELPERS
-- --------------------------------------------------------------------------
local function col_key(x, z)
    return tostring(x) .. "," .. tostring(z)
end
is_elevator.col_key = col_key

-- A node the cabin may occupy (air-like / buildable, not solid).
local function is_free(name)
    if name == "air" then return true end
    local def = minetest.registered_nodes[name]
    if not def then return false end
    return (not def.walkable) and def.buildable_to
end
is_elevator.is_free = is_free

-- Find the first node of `nodename` in the vertical column (x,z) around y_ref.
local function find_in_column(x, z, y_ref, nodename)
    for d = 0, MAX_SHAFT do
        local a = {x = x, y = y_ref + d, z = z}
        if minetest.get_node(a).name == nodename then return a end
        local b = {x = x, y = y_ref - d, z = z}
        if minetest.get_node(b).name == nodename then return b end
    end
    return nil
end
is_elevator.find_in_column = find_in_column

-- Motor has two visual variants (idle / active) — both are valid drives.
local function is_motor_name(name)
    return name == "is_elevator:motor" or name == "is_elevator:motor_active"
end

local function find_motor(x, z, y_ref)
    for d = 0, MAX_SHAFT do
        local a = {x = x, y = y_ref + d, z = z}
        if is_motor_name(minetest.get_node(a).name) then return a end
        local b = {x = x, y = y_ref - d, z = z}
        if is_motor_name(minetest.get_node(b).name) then return b end
    end
    return nil
end
is_elevator.find_motor = find_motor

local HORIZ = {
    {x = 1, y = 0, z = 0}, {x = -1, y = 0, z = 0},
    {x = 0, y = 0, z = 1}, {x = 0, y = 0, z = -1},
}

-- Collect the floors of a shaft column: a floor is an is_elevator:button
-- placed on the shaft wall right next to the column at that height.
local function get_floors(x, z, y_ref)
    local seen = {}
    local floors = {}
    for d = -MAX_SHAFT, MAX_SHAFT do
        local y = y_ref + d
        for _, dir in ipairs(HORIZ) do
            local p = {x = x + dir.x, y = y, z = z + dir.z}
            if minetest.get_node(p).name == "is_elevator:button" and not seen[y] then
                seen[y] = true
                table.insert(floors, y)
            end
        end
    end
    table.sort(floors)
    return floors
end
is_elevator.get_floors = get_floors

-- Light up / dim all call buttons of a column on a given height.
local function set_buttons_state(x, z, y, active)
    local want = active and "is_elevator:button_active" or "is_elevator:button"
    for _, dir in ipairs(HORIZ) do
        local p = {x = x + dir.x, y = y, z = z + dir.z}
        local n = minetest.get_node(p)
        if n.name == "is_elevator:button" or n.name == "is_elevator:button_active" then
            if n.name ~= want then
                minetest.swap_node(p, {name = want, param2 = n.param2})
            end
        end
    end
end
is_elevator.set_buttons_state = set_buttons_state

-- Move every player standing in the cabin column by `dy` blocks.
local function move_riders(x, z, cabin_y, dy)
    for _, player in ipairs(minetest.get_connected_players()) do
        local pp = player:get_pos()
        if math.floor(pp.x) == x and math.floor(pp.z) == z
                and pp.y > cabin_y - 0.6 and pp.y < cabin_y + 2.6 then
            local newp = {x = pp.x, y = pp.y + dy, z = pp.z}
            player:set_pos(newp)
        end
    end
end
is_elevator.move_riders = move_riders

local function notify(name, msg)
    if name and minetest.get_player_by_name(name) then
        minetest.chat_send_player(name, minetest.colorize("#ffcc44", "[Elevator] ") .. msg)
    end
end
is_elevator.notify = notify

-- --------------------------------------------------------------------------
-- RIDE ENGINE
-- --------------------------------------------------------------------------
-- Start (or retarget) a ride for the shaft column (x,z) toward target_y.
-- Returns true on success, false + reason otherwise.
function is_elevator.start_ride(x, z, target_y, caller)
    local cabin = find_in_column(x, z, target_y, "is_elevator:cabin")
    if not cabin then
        notify(caller, S("No cabin found in this shaft."))
        return false
    end

    local motor = find_motor(x, z, cabin.y)
    if not motor then
        notify(caller, S("No elevator motor found in this shaft."))
        return false
    end

    local mmeta = minetest.get_meta(motor)
    if mmeta:get_int("energy") < ENERGY_PER_STEP then
        notify(caller, S("Elevator has no power - connect the motor to the energy grid."))
        return false
    end

    if target_y == cabin.y then
        notify(caller, S("Cabin is already on this floor."))
        return false
    end

    local key = col_key(x, z)
    local ride = is_elevator.rides[key]
    if not ride then
        ride = {x = x, z = z, acc = 0}
        is_elevator.rides[key] = ride
    end
    ride.target_y = target_y
    ride.motor = motor
    ride.moving = true
    ride.riders = caller
    return true
end

local function stop_ride(ride, key, reason, color)
    ride.moving = false
    if ride.target_y then
        set_buttons_state(ride.x, ride.z, ride.target_y, false)
    end
    if reason then
        local riders = ride.riders
        if riders then
            minetest.chat_send_player(riders,
                minetest.colorize(color or "#ffcc44", "[Elevator] ") .. reason)
        end
        -- also warn anyone else riding in the column
        local cabin = find_in_column(ride.x, ride.z, ride.target_y or 0, "is_elevator:cabin")
        if cabin then
            for _, player in ipairs(minetest.get_connected_players()) do
                local pp = player:get_pos()
                if math.floor(pp.x) == ride.x and math.floor(pp.z) == ride.z
                        and pp.y > cabin.y - 0.6 and pp.y < cabin.y + 2.6 then
                    if player:get_player_name() ~= riders then
                        minetest.chat_send_player(player:get_player_name(),
                            minetest.colorize(color or "#ffcc44", "[Elevator] ") .. reason)
                    end
                end
            end
        end
    end
    if not find_in_column(ride.x, ride.z, ride.target_y or 0, "is_elevator:cabin") then
        is_elevator.rides[key] = nil
    end
end

-- One movement step for a single ride.
local function step_ride(ride, key)
    local cabin = find_in_column(ride.x, ride.z, ride.target_y, "is_elevator:cabin")
    if not cabin then
        is_elevator.rides[key] = nil
        return
    end

    if cabin.y == ride.target_y then
        set_buttons_state(ride.x, ride.z, ride.target_y, false)
        notify(ride.riders, S("Cabin arrived at floor Y=") .. cabin.y .. ".")
        ride.moving = false
        return
    end

    -- Motor / power check every step: no power -> stay put.
    local motor = ride.motor
    if not motor or not is_motor_name(minetest.get_node(motor).name) then
        motor = find_motor(ride.x, ride.z, cabin.y)
        ride.motor = motor
    end
    if not motor then
        stop_ride(ride, key, S("Elevator motor missing - ride stopped."), "#ff6666")
        return
    end
    local mmeta = minetest.get_meta(motor)
    if mmeta:get_int("energy") < ENERGY_PER_STEP then
        stop_ride(ride, key, S("Out of power - the elevator stopped."), "#ff6666")
        return
    end

    local dir = (ride.target_y > cabin.y) and 1 or -1
    local nxt = {x = cabin.x, y = cabin.y + dir, z = cabin.z}
    local nname = minetest.get_node(nxt).name
    if not is_free(nname) then
        stop_ride(ride, key, S("Shaft is blocked - cannot move further."), "#ff6666")
        return
    end

    -- Consume energy, move the cabin node, carry the riders along.
    mmeta:set_int("energy", mmeta:get_int("energy") - ENERGY_PER_STEP)
    minetest.set_node(nxt, {name = "is_elevator:cabin"})
    minetest.set_node(cabin, {name = "air"})
    move_riders(ride.x, ride.z, cabin.y, dir)

    -- update the call button lights
    set_buttons_state(ride.x, ride.z, ride.target_y, true)
end

minetest.register_globalstep(function(dtime)
    for key, ride in pairs(is_elevator.rides) do
        if ride.moving then
            ride.acc = ride.acc + dtime
            while ride.acc >= STEP_TIME and ride.moving do
                ride.acc = ride.acc - STEP_TIME
                step_ride(ride, key)
            end
        end
    end
end)

-- --------------------------------------------------------------------------
-- NODE: SHAFT WALL (transparent, solid)
-- --------------------------------------------------------------------------
minetest.register_node("is_elevator:shaft", {
    description = S("Elevator Shaft (glass wall)"),
    drawtype = "glasslike",
    tiles = {"is_elevator_shaft.png"},
    use_texture_alpha = "blend",
    paramtype = "light",
    sunlight_propagates = true,
    groups = {cracky = 2, glass = 1, choppy = 3},
    sounds = default.node_sound_glass_defaults(),
    is_ground_content = false,
})

-- --------------------------------------------------------------------------
-- NODE: RACK / GUIDE RAIL
-- --------------------------------------------------------------------------
minetest.register_node("is_elevator:rack", {
    description = S("Elevator Guide Rack"),
    tiles = {"is_elevator_rack.png"},
    groups = {cracky = 2, metal = 1, choppy = 2},
    sounds = default.node_sound_metal_defaults(),
    is_ground_content = false,
})

-- --------------------------------------------------------------------------
-- NODE: MOTOR (energy consumer / grid port)
-- --------------------------------------------------------------------------
local motor_def = {
    description = S("Elevator Motor"),
    paramtype2 = "facedir",
    groups = {cracky = 2, technic_machine = 1, machine_power = 1},
    is_energy_consumer = true,

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        meta:set_int("energy", 0)
        meta:set_int("max_energy", MOTOR_MAX_ENERGY)
        meta:set_string("infotext", S("Elevator Motor: no power (0 EU)"))
        minetest.get_node_timer(pos):start(1.0)
    end,

    on_timer = function(pos, elapsed)
        local meta = minetest.get_meta(pos)
        local e = meta:get_int("energy")
        local node = minetest.get_node(pos)
        local active = e > 0
        local want = active and "is_elevator:motor_active" or "is_elevator:motor"
        if node.name ~= want then
            minetest.swap_node(pos, {name = want, param2 = node.param2})
        end
        meta:set_string("infotext", S("Elevator Motor: ") .. e .. " / "
            .. MOTOR_MAX_ENERGY .. " EU")
        -- keep ticking while it holds energy so it drops back to idle at 0
        return e > 0
    end,
}

local motor_off = table.copy(motor_def)
motor_off.tiles = {
    "is_elevator_motor_top.png", "is_elevator_motor_top.png",
    "is_elevator_motor_side.png", "is_elevator_motor_side.png",
    "is_elevator_motor_side.png", "is_elevator_motor_front.png",
}
minetest.register_node("is_elevator:motor", motor_off)

local motor_on = table.copy(motor_def)
motor_on.tiles = {
    "is_elevator_motor_top.png", "is_elevator_motor_top.png",
    "is_elevator_motor_side.png", "is_elevator_motor_side.png",
    "is_elevator_motor_side.png", "is_elevator_motor_front_active.png",
}
motor_on.groups = {cracky = 2, technic_machine = 1, machine_power = 1,
    not_in_creative_inventory = 1}
motor_on.light_source = 7
minetest.register_node("is_elevator:motor_active", motor_on)

-- --------------------------------------------------------------------------
-- NODE: CABIN (the moving platform)
-- --------------------------------------------------------------------------
local function cabin_formspec(pos)
    local meta = minetest.get_meta(pos)
    local floors = get_floors(pos.x, pos.z, pos.y)
    local motor = find_motor(pos.x, pos.z, pos.y)
    local e, m = 0, MOTOR_MAX_ENERGY
    if motor then
        local mm = minetest.get_meta(motor)
        e = mm:get_int("energy")
        m = mm:get_int("max_energy")
    end

    local fs = "size[8,9]" ..
        "label[0.4,0.3;" .. S("--- ELEVATOR CABIN ---") .. "]" ..
        "label[0.4,0.8;" .. S("Motor power: ") .. e .. " / " .. m .. " EU]" ..
        "label[0.4,1.3;" .. S("Current floor Y=") .. pos.y .. "]" ..
        "label[0.4,1.9;" .. S("Choose a floor:") .. "]"

    if #floors == 0 then
        fs = fs .. "label[0.4,2.6;" .. S("No call buttons found along the shaft.") .. "]"
    else
        local idx = 0
        for i, y in ipairs(floors) do
            if i <= 14 then
                local col = (idx % 2)
                local row = math.floor(idx / 2)
                local bx = 0.4 + col * 3.8
                local by = 2.5 + row * 0.75
                local label = S("Floor ") .. i .. " (Y " .. y .. ")"
                fs = fs .. "button[" .. bx .. "," .. by .. ";3.6,0.65;go_to_" .. y .. ";" .. label .. "]"
                idx = idx + 1
            end
        end
    end

    fs = fs .. "button_exit[0.4,8.2;3,0.7;close;" .. S("Close") .. "]"
    meta:set_string("formspec", fs)
end

minetest.register_node("is_elevator:cabin", {
    description = S("Elevator Cabin (place a motor below in the same column)"),
    tiles = {
        "is_elevator_cabin_top.png", "is_elevator_cabin_bottom.png",
        "is_elevator_cabin_side.png", "is_elevator_cabin_side.png",
        "is_elevator_cabin_side.png", "is_elevator_cabin_side.png",
    },
    groups = {cracky = 2},
    sounds = default.node_sound_metal_defaults(),
    is_ground_content = false,

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        meta:set_string("infotext", S("Elevator Cabin - right-click to choose a floor"))
        meta:set_string("formspec", "")
        cabin_formspec(pos)
    end,

    after_place_node = function(pos, placer, itemstack)
        -- "one cabin per shaft": remove a second cabin in the same column
        for d = -MAX_SHAFT, MAX_SHAFT do
            local p = {x = pos.x, y = pos.y + d, z = pos.z}
            if p.y ~= pos.y and minetest.get_node(p).name == "is_elevator:cabin" then
                minetest.remove_node(pos)
                if placer then
                    itemstack:take_item()
                    local inv = placer:get_inventory()
                    inv:add_item("main", "is_elevator:cabin 1")
                    minetest.chat_send_player(placer:get_player_name(),
                        minetest.colorize("#ffcc44", "[Elevator] ")
                        .. S("This shaft already has a cabin."))
                end
                return
            end
        end
    end,

    on_rightclick = function(pos, node, clicker, itemstack, pointed_thing)
        cabin_formspec(pos)
        return itemstack
    end,

    on_receive_fields = function(pos, formname, fields, sender)
        local name = sender:get_player_name()
        for key in pairs(fields) do
            local y = key:match("^go_to_(%-?%d+)$")
            if y then
                is_elevator.start_ride(pos.x, pos.z, tonumber(y), name)
            end
        end
    end,
})

-- --------------------------------------------------------------------------
-- NODE: CALL BUTTON
-- --------------------------------------------------------------------------
local function button_call(pos, caller)
    -- Find the shaft column: a free horizontal neighbour that contains a cabin.
    local col
    for _, dir in ipairs(HORIZ) do
        local np = {x = pos.x + dir.x, y = pos.y, z = pos.z + dir.z}
        if is_free(minetest.get_node(np).name) then
            if not col then col = np end
            if find_in_column(np.x, np.z, np.y, "is_elevator:cabin") then
                col = np
                break
            end
        end
    end

    if not col then
        notify(caller, S("No shaft column next to this call button."))
        return
    end
    if not find_in_column(col.x, col.z, col.y, "is_elevator:cabin") then
        notify(caller, S("No cabin found in this shaft."))
        return
    end
    is_elevator.start_ride(col.x, col.z, pos.y, caller)
end

local button_def = {
    description = S("Elevator Call Button"),
    paramtype2 = "facedir",
    groups = {cracky = 3, choppy = 2},
    sounds = default.node_sound_metal_defaults(),
    is_ground_content = false,
    on_rightclick = function(pos, node, clicker, itemstack, pointed_thing)
        button_call(pos, clicker:get_player_name())
        return itemstack
    end,
}

local button_off = table.copy(button_def)
button_off.tiles = {"is_elevator_button.png"}
minetest.register_node("is_elevator:button", button_off)

local button_on = table.copy(button_def)
button_on.tiles = {"is_elevator_button_active.png"}
button_on.groups = {cracky = 3, choppy = 2, not_in_creative_inventory = 1}
button_on.light_source = 6
minetest.register_node("is_elevator:button_active", button_on)

-- --------------------------------------------------------------------------
-- LBM: keep motors ticking after a reload
-- --------------------------------------------------------------------------
minetest.register_lbm({
    name = "is_elevator:rekindle_motors",
    nodenames = {"is_elevator:motor", "is_elevator:motor_active"},
    run_at_every_load = true,
    action = function(pos, node)
        local t = minetest.get_node_timer(pos)
        if not t:is_started() then t:start(1.0) end
    end,
})

-- --------------------------------------------------------------------------
-- RECIPES
-- --------------------------------------------------------------------------
dofile(minetest.get_modpath("is_elevator") .. "/recipes.lua")

minetest.log("action", "[is_elevator] Elevator system loaded (shaft, cabin, motor, call buttons).")
