-- is_backpacks: init.lua
is_backpacks = {} -- Global namespace
is_backpacks.slots = 32

-- Helper function to save the inventory into the item held by the player
local function save_backpack_data(inv, player)
	local sheet = player:get_wielded_item()

	-- Safer check via pattern matching (finds anything starting with this)
	if sheet:get_name():find("^is_backpacks:backpack_") then
		local meta = sheet:get_meta()
		local inv_list = inv:get_list("main")
		local serialized = {}
		for i, stack in ipairs(inv_list) do
			serialized[i] = stack:to_string()
		end
		meta:set_string("contents", minetest.serialize(serialized))
		player:set_wielded_item(sheet)
	end
end

-- Registration of the detached inventory
minetest.register_on_joinplayer(function(player)
	local name = player:get_player_name()

	local inv = minetest.create_detached_inventory("is_backpacks_" .. name, {
		-- Prevents moving backpacks INSIDE the backpack inventory
		allow_move = function(inv, from_list, from_index, to_list, to_index, count, player)
			local stack = inv:get_stack(from_list, from_index)
			if stack:get_name():find("^is_backpacks:backpack_") then
				return 0
			end
			return count
		end,

		-- Prevents dropping backpacks from the player inventory into it
		allow_put = function(inv, listname, index, stack, player)
			if stack:get_name():find("^is_backpacks:backpack_") then
				return 0 -- Blocks placing inside the backpack
			end
			return stack:get_count()
		end,

		allow_take = function(inv, listname, index, stack, player)
			return stack:get_count()
		end,

		-- Instantly saves to the player's itemstack on any allowed action
		on_move = function(inv, from_list, from_index, to_list, to_index, count, player)
			save_backpack_data(inv, player)
		end,
		on_put = function(inv, listname, index, stack, player)
			save_backpack_data(inv, player)
		end,
		on_take = function(inv, listname, index, stack, player)
			save_backpack_data(inv, player)
		end,
	})

	inv:set_size("main", is_backpacks.slots)
end)

-- Load additional files
local modpath = minetest.get_modpath("is_backpacks")
dofile(modpath .. "/backpack.lua")
dofile(modpath .. "/recepies.lua")
