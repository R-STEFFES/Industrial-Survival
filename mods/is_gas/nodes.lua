-- =========================================================================
-- is_gas/nodes.lua  --  task 1: space-frame parts
-- =========================================================================
-- Space Frame Block, Space Frame Window, Airlock Door, Pressure Reducer and
-- Inlet/Outlet ports. Walls are simply non-permeable nodes; our parts carry
-- the group "is_gas_sealed" so they are recognisable as gas-tight walls.
-- None of them emit light. The window is partially transparent but still a
-- wall; a closed airlock is a wall, an open airlock is permeable.
-- =========================================================================

local S = minetest.get_translator("is_gas")

local WALL_GROUPS = {cracky = 2, is_gas_wall = 1, is_gas_sealed = 1}

-- ---- Space Frame Block --------------------------------------------------
minetest.register_node("is_gas:spaceframe", {
	description = S("Space Frame Block"),
	tiles = {"is_gas_spaceframe.png"},
	groups = {cracky = 2, is_gas_wall = 1, is_gas_sealed = 1, stone = 1},
	sounds = default.node_sound_metal_defaults(),
})

-- ---- Space Frame Window -------------------------------------------------
minetest.register_node("is_gas:spaceframe_window", {
	description = S("Space Frame Window Block"),
	drawtype = "glasslike",
	-- ohne use_texture_alpha rendert die Engine die Textur deckend, das Glas
	-- wirkt also blau statt durchsichtig (Raphael, 08.11.)
	use_texture_alpha = "blend",
	paramtype = "light",
	sunlight_propagates = true,
	tiles = {"is_gas_spaceframe_window.png"},
	groups = {cracky = 2, is_gas_wall = 1, is_gas_sealed = 1, glass = 1},
	sounds = default.node_sound_glass_defaults(),
})

-- ---- Pressure reducer (valve block) -------------------------------------
minetest.register_node("is_gas:pressure_reducer", {
	description = S("Pressure Reducer"),
	tiles = {"is_gas_pressure_reducer.png"},
	groups = WALL_GROUPS,
	sounds = default.node_sound_metal_defaults(),
	on_rightclick = function(pos, node, player)
		local name = player:get_player_name()
		local key = is_gas.get_room_at({x = pos.x, y = pos.y + 1, z = pos.z})
			or is_gas.get_room_at({x = pos.x, y = pos.y - 1, z = pos.z})
		if key then
			local r = is_gas.rooms[key]
			minetest.chat_send_player(name, S("[Pressure Reducer] Room pressure: ")
				.. string.format("%.2f", is_gas.room_pressure(r)) .. " bar")
		else
			minetest.chat_send_player(name, S("[Pressure Reducer] No sealed room detected here."))
		end
	end,
})

-- ---- Gas inlet / outlet ports -------------------------------------------
local function port_node(id, desc, tex)
	minetest.register_node("is_gas:" .. id, {
		description = desc,
		tiles = {tex},
		groups = {cracky = 2, is_gas_wall = 1, is_gas_sealed = 1, is_gas_port = 1},
		sounds = default.node_sound_metal_defaults(),
		on_rightclick = function(pos, node, player)
			local name = player:get_player_name()
			local key = is_gas.get_room_at({x = pos.x, y = pos.y + 1, z = pos.z})
				or is_gas.get_room_at({x = pos.x, y = pos.y - 1, z = pos.z})
			if key then
				local r = is_gas.rooms[key]
				local total = is_gas.room_total(r)
				local p = is_gas.room_pressure(r)
				minetest.chat_send_player(name, S("[Gas Port] Pressure: ")
					.. string.format("%.2f", p) .. S(" bar, gas amount: ")
					.. string.format("%.1f", total))
				-- quick dump of composition to chat
				for _, g in ipairs(is_gas.gas_order) do
					local a = r.gases[g]
					if a and a > 0 then
						local frac = total > 0 and (a / total) or 0
						minetest.chat_send_player(name, "  - " .. is_gas.gases[g].description .. ": "
							.. string.format("%.1f%%", frac * 100))
					end
				end
			else
				minetest.chat_send_player(name, S("[Gas Port] No sealed room detected here."))
			end
		end,
	})
end

port_node("inlet",  S("Gas Inlet Port"),  "is_gas_inlet.png")
port_node("outlet", S("Gas Outlet Port"), "is_gas_outlet.png")

-- ---- Airlock door -------------------------------------------------------
minetest.register_node("is_gas:airlock", {
	description = S("Airlock Door (Closed)"),
	tiles = {"is_gas_airlock.png"},
	groups = {cracky = 2, is_gas_wall = 1, is_gas_sealed = 1},
	sounds = default.node_sound_metal_defaults(),
	on_rightclick = function(pos, node, player)
		minetest.set_node(pos, {name = "is_gas:airlock_open"})
		-- Opening a door is a boundary change: the affected room loses pressure.
		is_gas.notify_boundary_change(pos)
		minetest.chat_send_player(player:get_player_name(), S("Airlock opened."))
	end,
})

minetest.register_node("is_gas:airlock_open", {
	description = S("Airlock Door (Open)"),
	drawtype = "plantlike",
	paramtype = "light",
	sunlight_propagates = true,
	walkable = false,
	tiles = {"is_gas_airlock_open.png"},
	groups = {cracky = 2, is_gas_permeable = 1, not_in_creative_inventory = 1},
	sounds = default.node_sound_metal_defaults(),
	on_rightclick = function(pos, node, player)
		minetest.set_node(pos, {name = "is_gas:airlock"})
		minetest.chat_send_player(player:get_player_name(), S("Airlock closed."))
	end,
})

is_gas.clear_cache()   -- make sure detection sees the freshly registered nodes

-- ---- Equipment items ----------------------------------------------------
minetest.register_craftitem("is_gas:pressure_regulator", {
	description = S("Pressure Regulator") .. "\n" .. S("Carry it to survive room pressure above 1.2 bar."),
	inventory_image = "is_gas_pressure_regulator.png",
	stack_max = 1,
})

minetest.register_craftitem("is_gas:spacesuit", {
	description = S("Spacesuit") .. "\n" .. S("Carry it to survive an explosive hull breach."),
	inventory_image = "is_gas_spacesuit.png",
	stack_max = 1,
})

-- ---- Own gas furnace (registered here, logic in cycle.lua) --------------
-- The node definition lives in cycle.lua together with its behaviour.
