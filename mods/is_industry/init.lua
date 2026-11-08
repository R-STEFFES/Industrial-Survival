-- =======================================================================
-- is_industry - INITIALIZATION & SHARED MACHINE ENGINE
--
-- Every machine in this mod is an electric consumer that follows the same
-- energy convention as is_machines: the node definition carries
-- is_energy_consumer = true and stores an "energy" / "max_energy" value in
-- its metadata. Cables (is_mylogistics) and batteries (is_machines) push
-- energy into those fields and wake the machine's node timer.
--
-- Not a single file of is_core / is_machines is modified by this mod.
-- =======================================================================

is_industry = {}
is_industry.machine_nodes = {}

local S = minetest.get_translator("is_industry")
local modpath = minetest.get_modpath("is_industry")

-- -----------------------------------------------------------------------
-- 1. HELPERS SHARED BY ALL MACHINES
-- -----------------------------------------------------------------------

-- Expand the contents of an inventory list into a sorted flat list of names.
-- Multi-count stacks are expanded so recipe matching is order independent.
function is_industry.list_items(inv, listname)
    local out = {}
    local size = inv:get_size(listname)
    for i = 1, size do
        local st = inv:get_stack(listname, i)
        local n = st:get_count()
        local name = st:get_name()
        for _ = 1, n do
            table.insert(out, name)
        end
    end
    table.sort(out)
    return out
end

-- Is there at least one item in the list?
function is_industry.list_has_items(inv, listname)
    local size = inv:get_size(listname)
    for i = 1, size do
        if not inv:get_stack(listname, i):is_empty() then
            return true
        end
    end
    return false
end

-- Count the items in a list per item name (name -> amount).
function is_industry.item_counts(inv, listname)
    local counts = {}
    local size = inv:get_size(listname)
    for i = 1, size do
        local st = inv:get_stack(listname, i)
        if not st:is_empty() then
            local name = st:get_name()
            counts[name] = (counts[name] or 0) + st:get_count()
        end
    end
    return counts
end

-- Normalize a recipe output into a list of item strings.
local function outputs_of(rec)
    if type(rec.out) == "table" then
        return rec.out
    end
    return { rec.out }
end

-- Find the first recipe of a spec whose inputs the machine can satisfy:
-- every required item type must be present in at least the required amount
-- (extra counts of the same items are allowed, so whole stacks work) and no
-- foreign item type may sit in the input list.
function is_industry.find_recipe(spec, inv)
    local listname = spec.input_list or "src"
    local have = is_industry.item_counts(inv, listname)

    if next(have) == nil then return nil end

    for _, rec in ipairs(spec.recipes) do
        local want = {}
        for _, name in ipairs(rec["inputs"]) do
            want[name] = (want[name] or 0) + 1
        end

        local match = true
        -- All required types present in sufficient amount?
        for name, cnt in pairs(want) do
            if (have[name] or 0) < cnt then
                match = false
                break
            end
        end
        -- No foreign item type allowed?
        if match then
            for name in pairs(have) do
                if not want[name] then
                    match = false
                    break
                end
            end
        end

        if match then return rec end
    end
    return nil
end

-- Remove exactly the items required by a recipe from the input list.
function is_industry.consume_recipe(inv, rec, listname)
    local need = {}
    for _, name in ipairs(rec["inputs"]) do
        need[name] = (need[name] or 0) + 1
    end

    local size = inv:get_size(listname)
    for i = 1, size do
        local st = inv:get_stack(listname, i)
        local name = st:get_name()
        if need[name] and need[name] > 0 then
            local take = math.min(need[name], st:get_count())
            st:take_item(take)
            need[name] = need[name] - take
            inv:set_stack(listname, i, st)
        end
    end
end

-- -----------------------------------------------------------------------
-- 2. GENERIC FORMSPEC
-- -----------------------------------------------------------------------

function is_industry.update_formspec(pos, spec)
    local meta = minetest.get_meta(pos)
    local energy = meta:get_int("energy")
    local max_energy = meta:get_int("max_energy")
    local progress = meta:get_float("progress")
    local max_time = meta:get_float("max_time")
    local in_list = spec.input_list or "src"
    local in_size = spec.in_size or 1
    local out_size = spec.out_size or 2

    local fs = "size[8,9]" ..
        "label[0.5,0.5;" .. spec.title .. "]" ..
        "label[0.8,1.0;" .. S("Input") .. "]" ..
        "list[context;" .. in_list .. ";0.6,1.4;" .. in_size .. ",1;]" ..
        "label[5.0,1.0;" .. S("Output") .. "]" ..
        "list[context;dst;5.0,1.4;" .. out_size .. ",2;]" ..
        "label[0.8,3.0;" .. S("Energy: ") .. energy .. " / " .. max_energy .. " EU]" ..
        "box[0.8,3.5;5,0.3;#333333]"

    if max_energy > 0 and energy > 0 then
        fs = fs .. "box[0.8,3.5;" .. (energy / max_energy * 5) .. ",0.3;#00ff00]"
    end

    fs = fs .. "box[0.8,4.0;5,0.3;#333333]"
    if max_time > 0 and progress > 0 then
        fs = fs .. "box[0.8,4.0;" .. (math.min(progress / max_time, 1) * 5) .. ",0.3;#ffaa00]"
    end

    fs = fs ..
        "list[current_player;main;0,4.8;8,4;]" ..
        "listring[current_player;main]" ..
        "listring[context;" .. in_list .. "]" ..
        "listring[context;dst]"

    meta:set_string("formspec", fs)
end

-- -----------------------------------------------------------------------
-- 3. GENERIC MACHINE TIMER
-- -----------------------------------------------------------------------

function is_industry.machine_timer(pos, spec)
    local meta = minetest.get_meta(pos)
    local inv = meta:get_inventory()
    local listname = spec.input_list or "src"

    local energy = meta:get_int("energy")
    local usage = spec.energy_usage
    local progress = meta:get_float("progress")
    local node = minetest.get_node(pos)
    local active = false

    local have = is_industry.list_has_items(inv, listname)
    local has_input = have

    local rec = is_industry.find_recipe(spec, inv)

    if rec then
        meta:set_float("max_time", rec.time)

        -- Enough room for every output?
        local room = true
        for _, out in ipairs(outputs_of(rec)) do
            if not inv:room_for_item("dst", out) then
                room = false
                break
            end
        end

        if not room then
            progress = 0
            meta:set_string("infotext", spec.title .. ": " .. S("Output full!"))
        elseif energy < usage then
            meta:set_string("infotext", spec.title .. ": " .. S("Not enough energy! (") .. energy .. " EU)")
        else
            energy = energy - usage
            progress = progress + 1
            active = true
            meta:set_string("infotext", spec.title .. ": " .. S("Working... (") .. energy .. " EU)")

            if progress >= rec.time then
                is_industry.consume_recipe(inv, rec, listname)
                for _, out in ipairs(outputs_of(rec)) do
                    inv:add_item("dst", out)
                end
                progress = 0
            end
        end
    else
        progress = 0
        meta:set_float("max_time", 0)
        if has_input then
            meta:set_string("infotext", spec.title .. ": " .. S("No recipe."))
        else
            meta:set_string("infotext", spec.title .. ": " .. S("Ready."))
        end
    end

    meta:set_int("energy", energy)
    meta:set_float("progress", progress)

    -- Swap between idle and active node variant
    if spec.active_name then
        local target = active and spec.active_name or spec.node_name
        if node.name ~= target then
            minetest.swap_node(pos, { name = target, param2 = node.param2 })
        end
    end

    is_industry.update_formspec(pos, spec)

    -- Keep ticking while there is something to process; stop when idle
    -- (inserting an item or grid energy starts the timer again).
    return has_input
end

-- -----------------------------------------------------------------------
-- 4. MACHINE REGISTRATION HELPER
-- -----------------------------------------------------------------------

-- spec fields:
--   name          node suffix (required)
--   title         translated GUI/infotext title (required)
--   description   item description (falls back to title)
--   tiles         node tiles (required)
--   active_tiles  optional tiles for the "running" variant
--   in_size       number of input slots (default 1)
--   out_size      number of output slots (default 2)
--   input_list    inventory list name for inputs (default "src")
--   energy_usage  EU consumed per working second (required)
--   max_energy    internal buffer (default energy_usage * 30)
--   recipes       list of { inputs = {...}, out = "item count" | {...}, time = seconds }
function is_industry.register_machine(spec)
    spec.in_size = spec.in_size or 1
    spec.out_size = spec.out_size or 2
    spec.energy_usage = spec.energy_usage or 50
    spec.max_energy = spec.max_energy or (spec.energy_usage * 30)
    if not spec.description then spec.description = spec.title end

    local base_name = "is_industry:" .. spec.name
    spec.node_name = base_name

    local def = {
        description = spec.description,
        paramtype2 = "facedir",
        tiles = spec.tiles,
        groups = spec.groups or { cracky = 2, technic_machine = 1, machine_power = 1, machine_item = 1 },
        is_energy_consumer = true,

        on_construct = function(pos)
            local meta = minetest.get_meta(pos)
            local inv = meta:get_inventory()
            inv:set_size(spec.input_list or "src", spec.in_size)
            inv:set_size("dst", spec.out_size)
            meta:set_int("energy", 0)
            meta:set_int("max_energy", spec.max_energy)
            meta:set_int("energy_usage", spec.energy_usage)
            meta:set_float("progress", 0)
            meta:set_float("max_time", 0)
            meta:set_string("infotext", spec.title .. ": " .. S("Ready."))
            is_industry.update_formspec(pos, spec)
        end,

        on_metadata_inventory_put = function(pos)
            minetest.get_node_timer(pos):start(1.0)
        end,

        on_timer = function(pos, elapsed)
            return is_industry.machine_timer(pos, spec)
        end,
    }

    minetest.register_node(base_name, def)
    table.insert(is_industry.machine_nodes, base_name)

    if spec.active_tiles then
        local adef = table.copy(def)
        adef.tiles = spec.active_tiles
        adef.groups = table.copy(def.groups)
        adef.groups.not_in_creative_inventory = 1
        adef.light_source = 8
        spec.active_name = base_name .. "_active"
        minetest.register_node(spec.active_name, adef)
        table.insert(is_industry.machine_nodes, spec.active_name)
    end

    return spec
end

-- -----------------------------------------------------------------------
-- 5. LOAD CONTENT FILES
-- -----------------------------------------------------------------------

dofile(modpath .. "/items.lua")
dofile(modpath .. "/growlight.lua")
dofile(modpath .. "/hp_workbench.lua")
dofile(modpath .. "/refinery.lua")
dofile(modpath .. "/semiconductor.lua")
dofile(modpath .. "/electrolyzer.lua")
dofile(modpath .. "/recipes.lua")

-- -----------------------------------------------------------------------
-- 6. LBM: make sure every machine timer is running after a world reload
-- -----------------------------------------------------------------------
if #is_industry.machine_nodes > 0 then
    minetest.register_lbm({
        name = "is_industry:rekindle_machines",
        nodenames = is_industry.machine_nodes,
        run_at_every_load = true,
        action = function(pos, node)
            local timer = minetest.get_node_timer(pos)
            if not timer:is_started() then
                timer:start(1.0)
            end
        end,
    })
end

minetest.log("action", "[is_industry] Mod loaded: grow lights, high-pressure synthesis, refinery and semiconductor chain.")
