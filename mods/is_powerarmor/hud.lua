-- =========================================================================
-- is_powerarmor/hud.lua
-- Energy read-out of the worn suit.
--
-- The value is written to the player meta in the is_gui / is_hints
-- convention (see README):
--   survival_power      int 0..100  percent
--   survival_power_eu   int         absolute EU
--   survival_power_max  int         capacity in EU
-- and shown as a HUD text line above the hotbar.  is_gui is not modified.
-- =========================================================================

local S = is_powerarmor.S

local hud_ids = {}

local COLOR_OK     = 0x00ff88
local COLOR_LOW    = 0xff5555
local COLOR_NONE   = 0x999999

local function add_hud(player)
    local name = player:get_player_name()
    if hud_ids[name] then
        player:hud_remove(hud_ids[name])
        hud_ids[name] = nil
    end
    hud_ids[name] = player:hud_add({
        hud_elem_type = "text",
        position = { x = 0.5, y = 1 },
        offset = { x = -180, y = -188 },
        alignment = { x = 1, y = 0 },
        number = COLOR_NONE,
        text = S("Power Armor: not worn"),
        scale = { x = 200, y = 20 },
    })
end

local function remove_hud(player)
    local name = player:get_player_name()
    if hud_ids[name] then
        player:hud_remove(hud_ids[name])
        hud_ids[name] = nil
    end
end

local function update_player(player)
    local name = player:get_player_name()
    local pmeta = player:get_meta()
    local stack = is_powerarmor.worn_chestplate(player)

    -- Ohne getragene Power-Armor-Teile bleibt die Anzeige aus (Vorgabe Raphael,
    -- 08.11.2026): vorher stand dort immer "Power Armor: not worn".
    local worn_pieces = is_powerarmor.worn_pieces(player)
    if not next(worn_pieces) then
        remove_hud(player)
        pmeta:set_int("survival_power", 0)
        pmeta:set_int("survival_power_eu", 0)
        pmeta:set_int("survival_power_max", is_powerarmor.CAPACITY)
        return
    end

    local text, color
    if stack then
        local energy, max = is_powerarmor.get_energy(stack)
        local percent = 0
        if max > 0 then percent = math.floor(energy / max * 100 + 0.5) end

        pmeta:set_int("survival_power", percent)
        pmeta:set_int("survival_power_eu", energy)
        pmeta:set_int("survival_power_max", max)

        text = S("Power: ") .. percent .. S("% | ") .. energy .. " / " .. max .. S(" EU")
        color = percent > 20 and COLOR_OK or COLOR_LOW
        if energy <= 0 then
            text = text .. S("  (empty)")
        end
    else
        pmeta:set_int("survival_power", 0)
        pmeta:set_int("survival_power_eu", 0)
        pmeta:set_int("survival_power_max", is_powerarmor.CAPACITY)
        -- Teile getragen, aber ohne Brustteil: die Energie steckt im Brustteil
        text = S("Power Armor: chestplate missing")
        color = COLOR_NONE
    end

    if hud_ids[name] then
        player:hud_change(hud_ids[name], "text", text)
        player:hud_change(hud_ids[name], "number", color)
    else
        add_hud(player)
        if hud_ids[name] then
            player:hud_change(hud_ids[name], "text", text)
            player:hud_change(hud_ids[name], "number", color)
        end
    end
end

minetest.register_on_joinplayer(function(player)
    add_hud(player)
    update_player(player)
end)

minetest.register_on_leaveplayer(function(player)
    remove_hud(player)
end)

local timer = 0.0

minetest.register_globalstep(function(dtime)
    timer = timer + dtime
    if timer < 0.5 then return end
    timer = timer - 0.5

    for _, player in ipairs(minetest.get_connected_players()) do
        update_player(player)
    end
end)
