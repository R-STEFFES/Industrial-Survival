-- is_suit/tank.lua
-- The portable gas tank: a single item carried in the inventory whose oxygen
-- level and gas type live in the item's metadata, so it is emptied and refilled
-- in place.  A tank holds is_suit.TANK_CAPACITY units and is drained by
-- is_suit.TANK_DRAIN units per second inside a deadly environment.

local S = is_suit.S

is_suit.TANK_ITEM = "is_suit:tank"

--- Current oxygen (units) stored in a tank ItemStack.
function is_suit.get_oxygen(stack)
    return stack:get_meta():get_int("oxygen")
end

--- Store an oxygen amount in a tank ItemStack (clamped to >= 0).
function is_suit.set_oxygen(stack, value)
    stack:get_meta():set_int("oxygen", math.max(0, math.floor(value)))
end

--- Gas type stored in a tank ("oxygen" or "air"); defaults to "oxygen".
function is_suit.get_gas(stack)
    local g = stack:get_meta():get_string("gas")
    if g ~= "oxygen" and g ~= "air" then g = "oxygen" end
    return g
end

function is_suit.set_gas(stack, gas)
    if gas == "oxygen" or gas == "air" then
        stack:get_meta():set_string("gas", gas)
    end
end

--- Refresh the human readable tooltip of a tank stack.
function is_suit.update_tank_meta(stack)
    local ox = is_suit.get_oxygen(stack)
    local gas = is_suit.get_gas(stack)
    local pct = 0
    if is_suit.TANK_CAPACITY > 0 then
        pct = math.floor(ox / is_suit.TANK_CAPACITY * 100)
    end
    stack:get_meta():set_string("description",
        S("Portable Tank") .. " (" .. is_suit.gas_names[gas] .. ") - "
        .. ox .. " / " .. is_suit.TANK_CAPACITY .. " (" .. pct .. "%)")
end

-- Default metadata for freshly created tanks.
local function init_tank(stack)
    if is_suit.get_gas(stack) == "oxygen"
        and stack:get_meta():get_string("gas") == "" then
        is_suit.set_gas(stack, "oxygen")
    end
    if stack:get_meta():get_string("oxygen") == "" then
        is_suit.set_oxygen(stack, 0)
    end
    is_suit.update_tank_meta(stack)
end

minetest.register_craftitem(is_suit.TANK_ITEM, {
    description = S("Portable Tank"),
    inventory_image = "is_suit_tank.png",
    stack_max = 1,
    groups = {is_suit_tank = 1},
    on_construct = init_tank,
    on_use = function(itemstack, user)
        if not (user and user:is_player()) then return itemstack end
        local name = user:get_player_name()
        local ox = is_suit.get_oxygen(itemstack)
        minetest.chat_send_player(name, S("[Suit] Tank @1: @2 / @3 units",
            is_suit.gas_names[is_suit.get_gas(itemstack)], ox, is_suit.TANK_CAPACITY))
        if is_suit.TANK_DRAIN > 0 then
            minetest.chat_send_player(name, S("[Suit] Consumes @1 units per second.",
                is_suit.TANK_DRAIN))
        end
        return itemstack
    end,
})

-- Give freshly crafted tanks a well formed metadata block.
minetest.register_on_craft(function(itemstack, player, old_craft_grid, craft_inv)
    if itemstack:get_name() == is_suit.TANK_ITEM then
        init_tank(itemstack)
    end
end)

--- Find the first charged tank in the player's inventory.
--  @return listname, index, ItemStack|nil
function is_suit.find_tank(player)
    local inv = player and player:get_inventory()
    if not inv then return nil end
    for listname in pairs(inv:get_lists()) do
        if listname ~= "armor" then
            for i = 1, inv:get_size(listname) do
                local stack = inv:get_stack(listname, i)
                if stack:get_name() == is_suit.TANK_ITEM
                    and is_suit.get_oxygen(stack) > 0 then
                    return listname, i, stack
                end
            end
        end
    end
    return nil
end

--- First tank of any charge (used by the filling station).
--  @return listname, index, ItemStack|nil
function is_suit.find_any_tank(player)
    local inv = player and player:get_inventory()
    if not inv then return nil end
    for listname in pairs(inv:get_lists()) do
        if listname ~= "armor" then
            for i = 1, inv:get_size(listname) do
                local stack = inv:get_stack(listname, i)
                if stack:get_name() == is_suit.TANK_ITEM then
                    return listname, i, stack
                end
            end
        end
    end
    return nil
end
