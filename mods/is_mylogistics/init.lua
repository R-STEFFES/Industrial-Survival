-- Globally accessible functions for your logistics mod
is_mylogistics = {}

function is_mylogistics.register_machine_as_consumer(pos, power_demand)
    -- Function will be called by your machines later
    -- Allows drawing energy from the cable network
end

-- Load individual modules (order is important)
local modpath = minetest.get_modpath(minetest.get_current_modname())

dofile(modpath .. "/fluiduct.lua")
dofile(modpath .. "/itemduct.lua")
dofile(modpath .. "/energyduct.lua")
dofile(modpath .. "/recipes.lua")
