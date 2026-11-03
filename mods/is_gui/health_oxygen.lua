-- health_oxygen.lua
local timer = 0
print("Health logic loaded!")
minetest.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < 0.5 then return end -- Update only every 0.5 seconds to save performance
    timer = 0

    for _, player in ipairs(minetest.get_connected_players()) do
        local name = player:get_player_name()
        if survival_hud_data[name] then
            -- Update health (Default Max: 20)
            local hp = player:get_hp()
            player:hud_change(survival_hud_data[name]["health"], "number", hp)

            -- Update oxygen
            -- Minetest breath is default 11 on the surface, your HUD has a max of 10.
            local breath = player:get_breath()
            if breath > 10 then breath = 10 end
            if breath < 0 then breath = 0 end

            player:hud_change(survival_hud_data[name]["oxygen_bar"], "number", breath)
        end
    end
end)
