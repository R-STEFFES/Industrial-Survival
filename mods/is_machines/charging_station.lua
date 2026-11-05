-- =======================================================================
-- Industrial Survival MACHINES - CHARGING STATION (POWER -> CHARGE ITEMS)
-- =======================================================================

local S = minetest.get_translator("is_machines")

local function update_charging_formspec(pos)
    local meta = minetest.get_meta(pos)
    local energy = meta:get_int("energy")
    local energy_max = meta:get_int("max_energy")
    local status = meta:get_string("status_msg") or S("Ready")

    local formspec = "size[8,9]" ..
        "label[0.5,0.5;" .. S("--- CHARGING STATION ---") .. "]" ..
        "label[0.5,1.0;" .. S("Status: ") .. status .. "]" ..

        -- Energy display
        "label[0.5,1.8;" .. S("Storage: ") .. energy .. " / " .. energy_max .. " EU]" ..
        "box[0.5,2.2;7,0.3;#333333]" ..
        (energy > 0 and "box[0.5,2.2;" .. (energy / energy_max * 7) .. ",0.3;#ffff00]" or "") ..

        -- Charging slot
        "label[3.5,3.0;" .. S("Item to charge:") .. "]" ..
        "list[context;src;3.5,3.5;1,1;]" ..

        -- Player Inventory
        "list[current_player;main;0,5;8,4;]" ..
        "listring[current_player;main]" ..
        "listring[context;src]"
    meta:set_string("formspec", formspec)
end

minetest.register_node("is_machines:charging_station", {
    description = S("Charging Station"),
    tiles = {
        "is_machines_machine_top.png", "is_machines_machine_bottom.png",
        "is_machines_machine_side.png", "is_machines_machine_side.png",
        "is_machines_machine_side.png", "is_machines_charge_front.png"
    },
    paramtype2 = "facedir", -- Allows rotation[cite: 3]
    groups = {cracky = 2, technic_machine = 1, machine_item = 1}, -- Flags for network detection[cite: 3]
    is_energy_consumer = true, -- Flag for energy consumption[cite: 3]

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("src", 1)
        meta:set_int("energy", 0)
        meta:set_int("max_energy", 10000)
        meta:set_string("status_msg", S("Ready."))
        update_charging_formspec(pos)
    end,

    on_metadata_inventory_put = function(pos)
        minetest.get_node_timer(pos):start(1.0)
    end,

    on_timer = function(pos, elapsed)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        local energy = meta:get_int("energy")
        local stack = inv:get_stack("src", 1)

        -- 1. Check status
        if stack:is_empty() then
            meta:set_string("status_msg", S("Waiting for item..."))
        elseif stack:get_wear() == 0 then
            meta:set_string("status_msg", S("Fully charged!"))
        else
            -- 2. Charging process
            if energy >= 100 then
                local charge_step = 1000
                local new_wear = math.max(0, stack:get_wear() - charge_step)
                stack:set_wear(new_wear)
                inv:set_stack("src", 1, stack)
                meta:set_int("energy", energy - 100)
                meta:set_string("status_msg", S("Charging..."))
            else
                meta:set_string("status_msg", S("Lack of energy!"))
            end
        end

        update_charging_formspec(pos)
        -- Timer keeps running as long as an item is present or energy is in storage
        return (not stack:is_empty() or energy > 0)
    end,
})
