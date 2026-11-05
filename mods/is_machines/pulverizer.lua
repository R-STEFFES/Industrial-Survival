-- =======================================================================
-- PULVERIZER (Power -> Doubling ores to dust)
-- =======================================================================

local S = minetest.get_translator("is_machines")

local function update_formspec(pos)
    local meta = minetest.get_meta(pos)
    local energy = meta:get_int("energy")
    local max_energy = meta:get_int("max_energy")
    local progress = meta:get_float("progress")

    local formspec = "size[8,9]" ..
        "label[0.5,0.5;" .. S("--- PULVERIZER ---") .. "]" ..
        "label[1.5,1.2;" .. S("Input") .. "]" ..
        "list[context;src;1.5,1.7;1,1;]" ..
        "label[5.5,1.2;" .. S("Output") .. "]" ..
        "list[context;dst;5.5,1.7;2,2;]" ..

        -- Energy display (Numbers and bar)
        "label[1.5,3.0;" .. S("Energy: ") .. energy .. " / " .. max_energy .. " EU]" ..
        "box[3.0,2.0;2,0.3;#333333]"

    -- Progress bar (Orange)
    if progress > 0 then
        local bar_width = progress * 2
        formspec = formspec .. "box[3.0,2.0;" .. bar_width .. ",0.3;#ffaa00]"
    end

    formspec = formspec ..
        "list[current_player;main;0,4.8;8,4;]" ..
        "listring[current_player;main]" ..
        "listring[context;src]" ..
        "listring[context;dst]"

    meta:set_string("formspec", formspec)
end

minetest.register_node("is_machines:pulverizer", {
    description = S("Pulverizer"),
    tiles = {
        "is_machines_pulver_top.png", "is_machines_machine_bottom.png",
        "is_machines_machine_side.png", "is_machines_machine_side.png",
        "is_machines_machine_side.png", "is_machines_pulver_front.png"
    },
    groups = {cracky = 2, technic_machine = 1, machine_item = 1},
    is_energy_consumer = true, -- Ensures that the cable network supplies the power

    on_construct = function(pos)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        inv:set_size("src", 1)
        inv:set_size("dst", 4)

        meta:set_int("energy", 0)
        meta:set_int("max_energy", 5000)
        meta:set_float("progress", 0.0)
        meta:set_string("infotext", S("Pulverizer: Ready."))

        update_formspec(pos)
    end,

    -- IMPORTANT: Starts the timer as soon as the player manually inserts an ore
    on_metadata_inventory_put = function(pos, listname, index, stack, player)
        minetest.get_node_timer(pos):start(1.0)
    end,

    on_timer = function(pos, elapsed)
        local meta = minetest.get_meta(pos)
        local inv = meta:get_inventory()
        local energy = meta:get_int("energy")
        local src = inv:get_stack("src", 1)

        local progress = meta:get_float("progress")
        local is_active = false

        -- Check if material is available for processing
        if not src:is_empty() then
            local name = src:get_name()
            local output = string.gsub(name, "lump", "powder")

            -- Check if there is enough power
            if energy >= 50 then
                -- Check if the end product fits into the output
                if inv:room_for_item("dst", output .. " 2") then
                    progress = progress + 0.2
                    energy = energy - 50
                    is_active = true
                    meta:set_string("infotext", S("Pulverizer: Pulverizing... (") .. energy .. " EU)")

                    -- When processing is complete (1.0 = 100%)
                    if progress >= 1.0 then
                        src:take_item(1)
                        inv:set_stack("src", 1, src)
                        inv:add_item("dst", output .. " 2")
                        progress = 0.0
                    end
                else
                    meta:set_string("infotext", S("Pulverizer: Output full!"))
                    progress = 0.0
                end
            else
                meta:set_string("infotext", S("Pulverizer: Not enough energy! (") .. energy .. " EU)")
            end
        else
            -- If no item is present, reset progress and show readiness
            progress = 0.0
            meta:set_string("infotext", S("Pulverizer: Ready.\nEnergy: ") .. energy .. " EU")
        end

        -- Save updated values
        meta:set_int("energy", energy)
        meta:set_float("progress", progress)

        -- IMPORTANT: ALWAYS update GUI so the energy level visually rises
        update_formspec(pos)

        -- Timer continues running as long as power is in the system OR an item is in the input
        return (not src:is_empty() or energy > 0)
    end,
})
