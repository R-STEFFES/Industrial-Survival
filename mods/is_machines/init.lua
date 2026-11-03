-- =======================================================================
-- Industrial Survival MACHINES - INITIALIZATION & CORE LOGIC
-- =======================================================================

-- 1. Define global mod table
is_machines = {}

-- Helper function: Checks if an item counts as fuel (e.g., coal)
local function get_fuel_time(itemstack)
    local fuel, tipped = minetest.get_craft_result({method = "fuel", width = 1, items = {itemstack}})
    if fuel and fuel.time and fuel.time > 0 then
        return fuel.time
    end
    return 0
end

-- Insert into init.lua
function is_machines.push_energy_network(start_pos, energy_available)
    local visited = {}
    local consumers = {}
    local queue = {start_pos}
    local hash = minetest.hash_node_position

    visited[hash(start_pos)] = true

    -- 1. Search network (BFS)
    while #queue > 0 do
        local pos = table.remove(queue, 1)
        local dirs = {
            {x=1,y=0,z=0}, {x=-1,y=0,z=0},
            {x=0,y=1,z=0}, {x=0,y=-1,z=0},
            {x=0,y=0,z=1}, {x=0,y=0,z=-1}
        }

        for _, dir in ipairs(dirs) do
            local npos = vector.add(pos, dir)
            local nhash = hash(npos)

            if not visited[nhash] then
                visited[nhash] = true
                local node = minetest.get_node(npos)
                local def = minetest.registered_nodes[node.name]

                if def then
                    -- If it is a cable, search further in this direction
                    if minetest.get_item_group(node.name, "cable") > 0 then
                        table.insert(queue, npos)

                    -- If it is a consumer, add to the list
                    -- Do NOT count battery in output mode as a consumer
                    elseif def.is_energy_consumer then
                        local meta = minetest.get_meta(npos)
                        if meta then
                            -- Skip battery in output mode (it supplies, not consumes)
                            local mode = meta:get_string("mode")
                            if mode == "output" then
                                -- ignore
                            else
                                local e_current = meta:get_int("energy")
                                local e_max = meta:get_int("max_energy")
                                if e_current < e_max then
                                    table.insert(consumers, {pos=npos, meta=meta, current=e_current, max=e_max})
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- 2. Distribute energy evenly
    if #consumers > 0 and energy_available > 0 then
        local max_transfer = math.min(energy_available, 200) -- Maximum transfer per tick
        local per_consumer = math.floor(max_transfer / #consumers)
        local actually_drawn = 0

        if per_consumer > 0 then
            for _, consumer in ipairs(consumers) do
                local needed = consumer.max - consumer.current
                local to_give = math.min(per_consumer, needed)

                if to_give > 0 then
                    consumer.meta:set_int("energy", consumer.current + to_give)
                    actually_drawn = actually_drawn + to_give

                    -- Wake up consumer if it is sleeping
                    local t = minetest.get_node_timer(consumer.pos)
                    if not t:is_started() then t:start(1.0) end
                end
            end
        end
        return actually_drawn -- Returns how much power actually flowed into the network
    end

    return 0
end

-- =======================================================================
-- 2. LOAD EXTERNAL MACHINE FILES
-- =======================================================================

local modpath = minetest.get_modpath("is_machines")

-- Loads the coal generator, battery, and electric furnace
dofile(modpath .. "/pump.lua")
dofile(modpath .. "/generator.lua")
dofile(modpath .. "/battery.lua")
dofile(modpath .. "/electric_furnace.lua")
dofile(modpath .. "/pulverizer.lua")
dofile(modpath .. "/alloy_smelter.lua")
dofile(modpath .. "/charging_station.lua")
dofile(modpath .. "/fluid_filler.lua")
dofile(modpath .. "/autocrafter.lua")
dofile(modpath .. "/gold_washer.lua")
dofile(modpath .. "/liquid_workbench.lua")
dofile(modpath .. "/recipes.lua")
dofile(modpath .. "/recipes_washer.lua")
dofile(modpath .. "/quarry.lua")

minetest.log("action", "[is_machines] Mod successfully loaded! (Pump, Generator, Battery, E-Furnace)")
