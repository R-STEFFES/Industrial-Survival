-- =======================================================
-- 1. FURNACE GENERATOR (Coal -> Power) with Active State (Network Push)
-- =======================================================

local S = minetest.get_translator("is_machines")

local function get_fuel_time(itemstack)
    local fuel, _ = minetest.get_craft_result({method = "fuel", width = 1, items = {itemstack}})
    if fuel and fuel.time and fuel.time > 0 then
        return fuel.time
    end
    return 0
end

function is_machines.update_generator_formspec(pos)
    local meta = minetest.get_meta(pos)
    local burn_time = meta:get_int("burn_time")
    local max_burn_time = meta:get_int("max_burn_time")
    local energy = meta:get_int("energy")
    local max_energy = meta:get_int("max_energy")

    local formspec = "size[8,9]" ..
        "label[0.5,0.5;" .. S("--- COAL GENERATOR ---") .. "]" ..
        "label[3.5,1.2;" .. S("Fuel") .. "]" ..
        "list[context;fuel;3.5,1.7;1,1;]" ..
        "label[0.5,1.7;" .. S("Storage: ") .. energy .. " / " .. max_energy .. " EU]" ..
        "box[0.5,3.0;7,0.3;#333333]"

    if burn_time > 0 and max_burn_time > 0 then
        local burn_width = (burn_time / max_burn_time) * 7
        formspec = formspec .. "box[0.5,3.0;" .. burn_width .. ",0.3;#ffaa00]"
    end

    formspec = formspec .. "box[0.5,3.5;7,0.3;#333333]"
    if energy > 0 and max_energy > 0 then
        local energy_width = (energy / max_energy) * 7
        formspec = formspec .. "box[0.5,3.5;" .. energy_width .. ",0.3;#00ff00]"
    end

    formspec = formspec ..
        "list[current_player;main;0,4.8;8,4;]" ..
        "listring[current_player;main]" ..
        "listring[context;fuel]"

    meta:set_string("formspec", formspec)
end

local generator_def = {
    description = S("Coal Generator"),
    paramtype2 = "facedir",
    groups = {cracky = 2, technic_machine = 1, machine_power = 1},
    is_energy_source = true,

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("fuel", 1)

        meta:set_int("burn_time", 0)
        meta:set_int("max_burn_time", 0)
        meta:set_int("energy", 0)
        meta:set_int("max_energy", 10000)
        meta:set_int("production_rate", 50)
        meta:set_string("infotext", S("Generator: Ready."))

        is_machines.update_generator_formspec(pos)
    end,

    allow_metadata_inventory_put = function(pos, listname, index, stack, player)
        if listname == "fuel" and get_fuel_time(stack) > 0 then
            return stack:get_count()
        end
        return 0
    end,

    on_metadata_inventory_put = function(pos, listname, index, stack, player)
        minetest.get_node_timer(pos):start(1.0)
    end,

    on_timer = function(pos, elapsed)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        local burn_time = meta:get_int("burn_time")
        local max_burn_time = meta:get_int("max_burn_time")
        local energy = meta:get_int("energy")
        local max_energy = meta:get_int("max_energy")
        local production = meta:get_int("production_rate")

        local burning = false
        local node = minetest.get_node(pos)

        -- Generate energy from coal
        if energy < max_energy then
            if burn_time <= 0 then
                local fuel_stack = inv:get_stack("fuel", 1)
                local fuel_duration = get_fuel_time(fuel_stack)

                if fuel_duration > 0 then
                    fuel_stack:take_item(1)
                    inv:set_stack("fuel", 1, fuel_stack)
                    burn_time = fuel_duration
                    max_burn_time = fuel_duration
                    meta:set_int("max_burn_time", max_burn_time)
                    burning = true
                end
            else
                burn_time = burn_time - 1
                burning = true
            end
        end

        if burning or burn_time > 0 then
            energy = math.min(energy + production, max_energy)
            meta:set_string("infotext", S("Generator: Active (") .. production .. S(" EU/s)\nEnergy: ") .. energy .. " EU")
            if node.name ~= "is_machines:generator_active" then
                minetest.swap_node(pos, {name = "is_machines:generator_active", param2 = node.param2})
            end
        else
            meta:set_string("infotext", S("Generator: Inactive\nEnergy: ") .. energy .. " EU")
            if node.name ~= "is_machines:generator" then
                minetest.swap_node(pos, {name = "is_machines:generator", param2 = node.param2})
            end
        end

        meta:set_int("burn_time", burn_time)
        meta:set_int("energy", energy)
        is_machines.update_generator_formspec(pos)

        -- Push energy through the cable network
        if energy > 0 then
            if is_machines.push_energy_network then
                local drawn = is_machines.push_energy_network(pos, energy)
                if drawn > 0 then
                    energy = energy - drawn
                    meta:set_int("energy", energy)
                end
            else
                minetest.log("error", "[is_machines] push_energy_network is missing in init.lua!")
            end
        end

        -- FIX 1: The timer ALSO stays active if there is still coal left in the inventory!
        local has_fuel = get_fuel_time(inv:get_stack("fuel", 1)) > 0
        return (burn_time > 0 or energy > 0 or has_fuel)
    end
}

-- Register inactive generator
local def_inactive = table.copy(generator_def)
def_inactive.tiles = {
    "is_machines_generator_top.png", "is_machines_generator_bottom.png",
    "is_machines_generator_side.png", "is_machines_generator_side.png",
    "is_machines_generator_side.png", "is_machines_generator_front.png"
}
minetest.register_node("is_machines:generator", def_inactive)

-- Register active generator
local def_active = table.copy(generator_def)
def_active.tiles = {
    "is_machines_generator_top.png", "is_machines_generator_bottom.png",
    "is_machines_generator_side.png", "is_machines_generator_side.png",
    "is_machines_generator_side.png", "is_machines_generator_front_active.png"
}
def_active.groups = {cracky = 2, technic_machine = 1, machine_power = 1, not_in_creative_inventory = 1}
def_active.light_source = 9
minetest.register_node("is_machines:generator_active", def_active)

function is_machines.draw_energy_from_node(pos, amount)
    local meta = minetest.get_meta(pos)
    if not meta then return 0 end

    local energy = meta:get_int("energy")
    if energy <= 0 then return 0 end

    local to_draw = math.min(energy, amount)
    meta:set_int("energy", energy - to_draw)

    local timer = minetest.get_node_timer(pos)
    if not timer:is_started() then timer:start(1.0) end

    return to_draw
end

-- =======================================================
-- FIX 2: LBM (Loading Block Modifier)
-- Restarts the timer as soon as the world/chunk is loaded
-- =======================================================
minetest.register_lbm({
    name = "is_machines:rekindle_generators",
    nodenames = {"is_machines:generator", "is_machines:generator_active"},
    run_at_every_load = true,
    action = function(pos, node)
        local timer = minetest.get_node_timer(pos)
        if not timer:is_started() then
            timer:start(1.0)
        end
    end,
})
