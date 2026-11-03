-- temperature.lua
local TEMP_MAX = 20
local TEMP_OPTIMAL = 10 -- Middle of the bar is optimal temperature
local temp_timer = 0

minetest.register_globalstep(function(dtime)
    temp_timer = temp_timer + dtime
    if temp_timer < 2.0 then return end -- Check only every 2 seconds
    temp_timer = 0

    for _, player in ipairs(minetest.get_connected_players()) do
        local meta = player:get_meta()
        -- Set initial temperature to optimal if not already present
        local body_temp = meta:get_float("survival_temp")
        if body_temp == 0 and not meta:contains("survival_temp") then
            body_temp = TEMP_OPTIMAL
        end

        local pos = player:get_pos()
        local env_temp_modifier = 0

        -- Simple check: Is lava or fire nearby? (Radius of 3 blocks)
        local heat_nodes = minetest.find_nodes_in_area(
            {x = pos.x - 3, y = pos.y - 3, z = pos.z - 3},
            {x = pos.x + 3, y = pos.y + 3, z = pos.z + 3},
            {"default:lava_source", "default:lava_flowing", "fire:basic_flame"}
        )

        -- If high in the air or deep in the snow, it gets cold (example)
        if pos.y > 50 then
            env_temp_modifier = -1
        elseif #heat_nodes > 0 then
            env_temp_modifier = 2 -- Very warm
        else
            -- Tendency back towards optimal temperature when no extremes are present
            if body_temp < TEMP_OPTIMAL then env_temp_modifier = 0.5 end
            if body_temp > TEMP_OPTIMAL then env_temp_modifier = -0.5 end
        end

        -- Adjust temperature
        body_temp = body_temp + env_temp_modifier

        -- Set boundaries
        if body_temp > TEMP_MAX then body_temp = TEMP_MAX end
        if body_temp < 0 then body_temp = 0 end

        meta:set_float("survival_temp", body_temp)

        -- HUD Update
        local name = player:get_player_name()
        if survival_hud_data[name] and survival_hud_data[name]["temp_bar"] then
            player:hud_change(survival_hud_data[name]["temp_bar"], "number", math.floor(body_temp))
        end

        -- Damage at extreme values (Optional)
        if body_temp >= TEMP_MAX or body_temp <= 0 then
            player:set_hp(player:get_hp() - 1)
        end
    end
end)
