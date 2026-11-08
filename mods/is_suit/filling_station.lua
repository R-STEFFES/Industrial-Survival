-- is_suit/filling_station.lua
-- The powered filling station.
--
-- It fills portable tanks with oxygen or an air mixture. It needs electricity
-- (it declares itself an energy consumer the same way is_machines machines do:
--   groups.technic_machine / machine_item, is_energy_consumer = true and the
--   node metadata keys "energy" / "max_energy"), so the is_machines cable
--   network (is_machines.push_energy_network) tops it up automatically.
--
-- Gas is taken either from an adjacent gas source or, when none is connected,
-- synthesised from the atmosphere ("concentrator" mode, electricity only).
--
-- Documented gas-source interface (checked on the six neighbours):
--   * any node whose metadata "fluid" is "oxygen"/"air" with "amount" > 0
--     (this is exactly what an is_mytank controller exposes; 1 mB = GAS_SCALE
--     units), or
--   * if is_gas is present and provides is_gas.get_gas(pos) returning
--     (gas, units_available).

local S = is_suit.S

local FILL_RATE      = 2000                       -- units filled per second
local EU_PER_1000    = 20                         -- pumping cost
local CONCENTRATOR_MUL = 2                        -- atmosphere mode costs more

local dirs = {
    {x = 1, y = 0, z = 0}, {x = -1, y = 0, z = 0},
    {x = 0, y = 1, z = 0}, {x = 0, y = -1, z = 0},
    {x = 0, y = 0, z = 1}, {x = 0, y = 0, z = -1},
}

--- Look for a connected gas source around pos.
--  @return gas ("oxygen"/"air"), units_available, source_pos, source_meta | nil
function is_suit.find_gas_source(pos)
    -- 1. is_gas network (guarded)
    local G = is_suit.gas_mod()
    if G and type(G.get_gas) == "function" then
        local ok, gas, units = pcall(G.get_gas, pos)
        if ok and (gas == "oxygen" or gas == "air") and tonumber(units) and units > 0 then
            return gas, tonumber(units), pos, nil
        end
    end

    -- 2. neighbouring tank meta (is_mytank compatible)
    for _, d in ipairs(dirs) do
        local npos = vector.add(pos, d)
        local meta = minetest.get_meta(npos)
        local fluid = meta:get_string("fluid")
        local amount = meta:get_int("amount")
        if (fluid == "oxygen" or fluid == "air") and amount > 0 then
            return fluid, amount * is_suit.GAS_SCALE, npos, meta
        end
    end
    return nil
end

-- Draw from a source once a given number of units has been taken.
local function draw_from_source(source_meta, units)
    if not source_meta then return end
    local mB = math.ceil(units / is_suit.GAS_SCALE)
    local left = math.max(0, source_meta:get_int("amount") - mB)
    source_meta:set_int("amount", left)
    if left == 0 then
        source_meta:set_string("fluid", "")
    end
end

local function build_formspec(pos)
    local meta = minetest.get_meta(pos)
    local inv = meta:get_inventory()
    if inv:get_size("tank") == 0 then inv:set_size("tank", 1) end

    local energy = meta:get_int("energy")
    local emax = meta:get_int("max_energy")
    local status = meta:get_string("status")
    local gas = meta:get_string("out_gas")
    if gas ~= "oxygen" and gas ~= "air" then gas = "oxygen" end

    local has_src = is_suit.find_gas_source(pos) ~= nil
    local src_txt = has_src and S("Gas source connected") or S("No gas source (concentrator mode)")

    local fs = "size[8,9]" ..
        "label[0.5,0.3;--- " .. S("SUIT FILLING STATION") .. " ---]" ..
        "label[0.5,0.8;" .. S("Status: ") .. status .. "]" ..
        "label[0.5,1.2;" .. S("Energy: ") .. energy .. " / " .. emax .. " EU]" ..
        "box[0.5,1.6;3.5,0.25;#333333]" ..
        (emax > 0 and energy > 0
            and "box[0.5,1.6;" .. (energy / emax * 3.5) .. ",0.25;#ffff00]" or "") ..
        "label[0.5,2.0;" .. src_txt .. "]" ..
        "label[0.5,2.6;" .. S("Portable tank:") .. "]" ..
        "list[context;tank;0.5,3.0;1,1;]" ..
        "label[2.0,2.6;" .. S("Output gas:") .. "]" ..
        "style[gas_oxygen;bgcolor=" .. (gas == "oxygen" and "#00a0c0" or "#555555") .. "]" ..
        "button[2.0,3.0;1.6,0.5;gas_oxygen;" .. S("Oxygen") .. "]" ..
        "style[gas_air;bgcolor=" .. (gas == "air" and "#00a0c0" or "#555555") .. "]" ..
        "button[3.8,3.0;1.6,0.5;gas_air;" .. S("Air") .. "]" ..
        "button[5.6,3.0;2.0,0.5;fill;" .. S("Fill now") .. "]" ..
        "list[current_player;main;0,4.8;8,1;]" ..
        "list[current_player;main;0,6.0;8,3;8]" ..
        "listring[current_player;main]" ..
        "listring[context;tank]"

    return fs
end

-- Formname carries the node position so the global receive-fields handler can
-- find the station (same pattern used by is_mytank).
local function formname_for(pos)
    return "is_suit:fs_" .. pos.x .. "_" .. pos.y .. "_" .. pos.z
end

local function show_formspec(pos, player_name)
    minetest.show_formspec(player_name, formname_for(pos), build_formspec(pos))
end

local function process(pos)
    local meta = minetest.get_meta(pos)
    local inv = meta:get_inventory()
    local tank = inv:get_stack("tank", 1)

    if tank:is_empty() or tank:get_name() ~= is_suit.TANK_ITEM then
        meta:set_string("status", S("Insert a portable tank."))
        return
    end

    local cur = is_suit.get_oxygen(tank)
    if cur >= is_suit.TANK_CAPACITY then
        meta:set_string("status", S("Tank is full."))
        return
    end

    local step = math.min(FILL_RATE, is_suit.TANK_CAPACITY - cur)
    local cost = math.ceil(step / 1000 * EU_PER_1000)

    local src_gas, src_units, _, src_meta = is_suit.find_gas_source(pos)
    local gas
    if cur > 0 then
        gas = is_suit.get_gas(tank)          -- don't mix gases in one tank
    elseif src_gas then
        gas = src_gas
    else
        gas = meta:get_string("out_gas")
        if gas ~= "oxygen" and gas ~= "air" then gas = "oxygen" end
        cost = cost * CONCENTRATOR_MUL       -- atmosphere mode costs more energy
    end

    local energy = meta:get_int("energy")
    if energy < cost then
        meta:set_string("status", S("Not enough energy."))
        return
    end

    local amount = step
    if src_gas and cur == 0 then
        amount = math.min(step, src_units)
        if amount <= 0 then
            meta:set_string("status", S("Gas source is empty."))
            return
        end
    end

    is_suit.set_gas(tank, gas)
    is_suit.set_oxygen(tank, cur + amount)
    is_suit.update_tank_meta(tank)
    inv:set_stack("tank", 1, tank)
    meta:set_int("energy", energy - cost)
    if src_gas then draw_from_source(src_meta, amount) end
    meta:set_string("status", S("Filled @1 units.", amount))
end

minetest.register_node("is_suit:filling_station", {
    description = S("Suit Filling Station"),
    tiles = {"is_suit_filling_station.png"},
    groups = {cracky = 2, technic_machine = 1, machine_item = 1},
    is_energy_consumer = true,
    light_source = 6,

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("tank", 1)
        meta:set_int("energy", 0)
        meta:set_int("max_energy", 6000)
        meta:set_string("out_gas", "oxygen")
        meta:set_string("status", S("Ready."))
        minetest.get_node_timer(pos):start(1.0)
    end,

    on_rightclick = function(pos, node, clicker)
        if clicker and clicker:is_player() then
            local timer = minetest.get_node_timer(pos)
            if not timer:is_started() then timer:start(1.0) end
            show_formspec(pos, clicker:get_player_name())
        end
    end,

    on_timer = function(pos)
        process(pos)
        return true
    end,

    can_dig = function(pos)
        local inv = minetest.get_meta(pos):get_inventory()
        return inv:is_empty("tank")
    end,

    allow_metadata_inventory_put = function(pos, listname, index, stack)
        if listname == "tank" and stack:get_name() ~= is_suit.TANK_ITEM then
            return 0
        end
        return stack:get_count()
    end,

    allow_metadata_inventory_take = function(pos, listname, index, stack)
        return stack:get_count()
    end,

    on_metadata_inventory_put = function(pos)
        process(pos)
    end,
})

minetest.register_on_player_receive_fields(function(player, formname, fields)
    local x, y, z = formname:match("^is_suit:fs_([%-%d]+)_([%-%d]+)_([%-%d]+)$")
    if not x then return end

    local pos = {x = tonumber(x), y = tonumber(y), z = tonumber(z)}
    local meta = minetest.get_meta(pos)
    if meta:get_string("out_gas") == "" and meta:get_int("max_energy") == 0 then
        return -- no station here any more
    end

    if fields.gas_oxygen then
        meta:set_string("out_gas", "oxygen")
    elseif fields.gas_air then
        meta:set_string("out_gas", "air")
    elseif fields.fill then
        process(pos)
    end

    show_formspec(pos, player:get_player_name())
    return true
end)
