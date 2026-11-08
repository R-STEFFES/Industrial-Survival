-- is_mobs/init.lua
-- Industrial Survival Mobs: a self-contained animal system written directly on
-- the Luanti engine API (minetest.register_entity).  No external mob API.
--
-- Core ideas:
--   * every animal carries a table of inheritable GENES
--       colour, size, food need, speed, jump height, lifespan
--   * offspring inherit the mean of both parents' genes plus random mutation
--   * full life cycle: born small -> grows -> gets finer fur -> dies of old age
--   * animals must eat (hand-feeding or grazing) or they starve to death
--   * every animal drops fertilizer once per 24 in-game hours
--   * breeding with an inbreeding penalty for related parents

is_mobs = {}

local S = minetest.get_translator("is_mobs")

---------------------------------------------------------------------------
-- Timing configuration
---------------------------------------------------------------------------

-- One full in-game day/night cycle in real seconds.
-- Default engine time_speed is 72 -> 1440 / 72 * 60 = 1200 s.
local time_speed = tonumber(minetest.settings:get("time_speed")) or 72
if time_speed <= 0 then time_speed = 72 end

is_mobs.DAY = (1440 / time_speed) * 60

-- Debug / testing accelerator: higher value makes the whole life cycle faster.
local life_speed = tonumber(minetest.settings:get("is_mobs_life_speed")) or 1
if life_speed <= 0 then life_speed = 1 end

-- Convert a number of in-game days into real seconds (scaled by life_speed).
function is_mobs.days(d)
	return d * is_mobs.DAY / life_speed
end

-- Drop items on death (server setting).
is_mobs.drop_items = minetest.settings:get_bool("is_mobs_drop_items")
if is_mobs.drop_items == nil then is_mobs.drop_items = true end

---------------------------------------------------------------------------
-- Tunables
---------------------------------------------------------------------------

is_mobs.MUTATION     = 0.08   -- gene noise added to the parents' average
is_mobs.HORNY_TIME   = 30     -- seconds an animal stays ready to mate
is_mobs.BREED_CD     = 120    -- cooldown between two matings (seconds)
is_mobs.FEED_COUNT   = 3      -- feeds needed before an adult becomes ready
is_mobs.MATURE_FUR   = 1.0    -- growth factor at which the fine fur appears

---------------------------------------------------------------------------
-- Small helpers
---------------------------------------------------------------------------

local function clamp(v, lo, hi)
	if v < lo then return lo end
	if v > hi then return hi end
	return v
end
is_mobs.clamp = clamp

-- HSL -> "#rrggbb".  Genes store colour as a value in [0,1].
function is_mobs.color_hex(g)
	g = g or 0.5
	local h = (g % 1) * 6
	local s, l = 0.55, 0.55
	local c = (1 - math.abs(2 * l - 1)) * s
	local x = c * (1 - math.abs((h % 2) - 1))
	local r1, g1, b1
	if     h < 1 then r1, g1, b1 = c, x, 0
	elseif h < 2 then r1, g1, b1 = x, c, 0
	elseif h < 3 then r1, g1, b1 = 0, c, x
	elseif h < 4 then r1, g1, b1 = 0, x, c
	elseif h < 5 then r1, g1, b1 = x, 0, c
	else              r1, g1, b1 = c, 0, x end
	local m = l - c / 2
	local function b(v)
		return string.format("%02x", math.floor((v + m) * 255 + 0.5))
	end
	return "#" .. b(r1) .. b(g1) .. b(b1)
end

-- A short unique id used to track lineages (for the inbreeding check).
local pid_counter = 0
function is_mobs.new_pid()
	pid_counter = pid_counter + 1
	return tostring(minetest.get_gametime()) .. "-" ..
		tostring(pid_counter) .. "-" .. tostring(math.random(100000, 999999))
end

-- Node directly below the animal (used for grazing and jump checks).
function is_mobs.node_below(self)
	local pos = self.object:get_pos()
	if not pos then return nil end
	local s = (self.cur_size or 1) / 2
	local p = {x = pos.x, y = pos.y - s - 0.2, z = pos.z}
	return minetest.get_node(p).name, p
end

-- The fertilizer item: prefer the plant mod's item when present.
function is_mobs.fertilizer_item()
	if minetest.registered_items["is_plants:bio_fertilizer"] then
		return "is_plants:bio_fertilizer"
	end
	return "is_mobs:bio_fertilizer"
end

-- Which food items (by diet) actually exist in this game.
local food_pool = {
	herbivore = {
		"is_mobs:animal_feed", "farming:wheat", "farming:seed_wheat",
		"farming:bread", "default:apple",
	},
	carnivore = {
		"is_mobs:animal_feed", "is_mobs:meat_raw", "is_mobs:meat_cooked",
	},
}

local food_cache = {}
function is_mobs.food_items(diet)
	if food_cache[diet] then return food_cache[diet] end
	local out = {}
	for _, name in ipairs(food_pool[diet] or {}) do
		if minetest.registered_items[name] then
			out[#out + 1] = name
		end
	end
	food_cache[diet] = out
	return out
end

function is_mobs.is_food(spec, itemname)
	for _, name in ipairs(is_mobs.food_items(spec.diet)) do
		if name == itemname then return true end
	end
	return false
end

---------------------------------------------------------------------------
-- Load the rest of the mod
---------------------------------------------------------------------------

local path = minetest.get_modpath("is_mobs")

dofile(path .. "/genetics.lua")   -- gene creation / inheritance / inbreeding
dofile(path .. "/species.lua")    -- all animal data (implemented + TODO)
dofile(path .. "/entity.lua")     -- the entity behaviour engine
dofile(path .. "/items.lua")      -- drops & spawn eggs
dofile(path .. "/spawn.lua")      -- natural world spawning
dofile(path .. "/recipes.lua")    -- crafting / cooking recipes

minetest.log("action", "[is_mobs] Industrial Survival Mobs loaded (" ..
	#is_mobs.species_list .. " species, " ..
	#is_mobs.implemented .. " implemented)")
