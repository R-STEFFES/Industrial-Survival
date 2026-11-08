-- is_mobs/species.lua
-- Data for every planned animal.  Six are fully implemented (see README).
-- The rest are kept here as ready to activate records so they can easily be
-- added later (flip implemented = true and register the entity in entity.lua).

local S = minetest.get_translator("is_mobs")

-- name -> definition
local defs = {

	-- ============================ IMPLEMENTED ============================
	chicken = {
		implemented = true,
		title = S("Chicken"),
		diet = "herbivore",
		base_size = 0.55, hp = 4, speed = 1.8, jump = 1.05,
		meat = 1, leather = 0, food_need = 0.7,
		growth_days = 0.25, life_days = 6, starve_days = 3,
		graze = true, flee = true,
		spawn = {nodes = {"default:dirt_with_grass"}, light_min = 9,
			light_max = 15, interval = 40, chance = 8000},
	},

	rabbit = {
		implemented = true,
		title = S("Rabbit"),
		diet = "herbivore",
		base_size = 0.50, hp = 4, speed = 2.4, jump = 1.5,
		meat = 1, leather = 0, food_need = 0.6,
		growth_days = 0.20, life_days = 5, starve_days = 3,
		graze = true, flee = true,
		spawn = {nodes = {"default:dirt_with_grass"}, light_min = 9,
			light_max = 15, interval = 40, chance = 9000},
	},

	cow = {
		implemented = true,
		title = S("Cow"),
		diet = "herbivore",
		base_size = 1.00, hp = 12, speed = 1.8, jump = 1.2,
		meat = 4, leather = 2, food_need = 1.1,
		growth_days = 0.50, life_days = 20, starve_days = 4,
		graze = true, flee = false,
		spawn = {nodes = {"default:dirt_with_grass"}, light_min = 9,
			light_max = 15, interval = 60, chance = 12000},
	},

	pig = {
		implemented = true,
		title = S("Pig"),
		diet = "herbivore",
		base_size = 0.80, hp = 10, speed = 1.8, jump = 1.1,
		meat = 3, leather = 1, food_need = 1.0,
		growth_days = 0.40, life_days = 14, starve_days = 4,
		graze = true, flee = false,
		spawn = {nodes = {"default:dirt_with_grass"}, light_min = 9,
			light_max = 15, interval = 60, chance = 13000},
	},

	wolf = {
		implemented = true,
		title = S("Wolf"),
		diet = "carnivore",
		base_size = 0.75, hp = 10, speed = 2.6, jump = 1.4,
		meat = 2, leather = 1, food_need = 1.0,
		growth_days = 0.40, life_days = 12, starve_days = 4,
		graze = false, flee = false,
		spawn = {nodes = {"default:dirt_with_grass", "default:dirt_with_dry_grass"},
			light_min = 0, light_max = 15, interval = 90, chance = 20000},
	},

	fox = {
		implemented = true,
		title = S("Fox"),
		diet = "carnivore",
		base_size = 0.60, hp = 7, speed = 2.5, jump = 1.4,
		meat = 2, leather = 1, food_need = 0.9,
		growth_days = 0.35, life_days = 10, starve_days = 4,
		graze = false, flee = true,
		spawn = {nodes = {"default:dirt_with_grass", "default:dirt_with_dry_grass"},
			light_min = 0, light_max = 15, interval = 90, chance = 22000},
	},

	-- ============================== TODO ================================
	-- Records below carry sensible defaults but are not yet enabled
	-- (implemented = false).  See README "TODO / planned animals".

	bear = {
		implemented = true,
		title = S("Bear"),
		diet = "carnivore",
		base_size = 1.20, hp = 20, speed = 2.2, jump = 1.3,
		meat = 6, leather = 3, food_need = 1.3,
		growth_days = 0.75, life_days = 25, starve_days = 5,
		graze = false, flee = false,
		spawn = {nodes = {"default:dirt_with_grass"}, light_min = 0,
			light_max = 15, interval = 120, chance = 30000},
	},

	cat = {
		implemented = true,
		title = S("Cat"),
		diet = "carnivore",
		base_size = 0.45, hp = 6, speed = 2.5, jump = 1.6,
		meat = 1, leather = 0, food_need = 0.7,
		growth_days = 0.30, life_days = 12, starve_days = 4,
		graze = false, flee = true,
		spawn = {nodes = {"default:dirt_with_grass"}, light_min = 0,
			light_max = 15, interval = 90, chance = 24000},
	},

	dog = {
		implemented = true,
		title = S("Dog"),
		diet = "carnivore",
		base_size = 0.70, hp = 10, speed = 2.6, jump = 1.4,
		meat = 2, leather = 1, food_need = 1.0,
		growth_days = 0.40, life_days = 14, starve_days = 4,
		graze = false, flee = false,
		spawn = {nodes = {"default:dirt_with_grass"}, light_min = 0,
			light_max = 15, interval = 90, chance = 26000},
	},

	lion = {
		implemented = true,
		title = S("Lion"),
		diet = "carnivore",
		base_size = 1.10, hp = 18, speed = 3.0, jump = 1.5,
		meat = 5, leather = 2, food_need = 1.4,
		growth_days = 0.70, life_days = 22, starve_days = 5,
		graze = false, flee = false,
		spawn = {nodes = {"default:dirt_with_dry_grass"}, light_min = 0,
			light_max = 15, interval = 120, chance = 32000},
	},

	boar = {
		implemented = true,
		title = S("Wild Boar"),
		diet = "herbivore",
		base_size = 0.95, hp = 14, speed = 2.4, jump = 1.2,
		meat = 4, leather = 2, food_need = 1.1,
		growth_days = 0.50, life_days = 16, starve_days = 4,
		graze = true, flee = false,
		spawn = {nodes = {"default:dirt_with_grass"}, light_min = 0,
			light_max = 15, interval = 90, chance = 18000},
	},

	deer = {
		implemented = true,
		title = S("Deer"),
		diet = "herbivore",
		base_size = 1.05, hp = 12, speed = 3.0, jump = 1.6,
		meat = 4, leather = 2, food_need = 1.0,
		growth_days = 0.55, life_days = 18, starve_days = 4,
		graze = true, flee = true,
		spawn = {nodes = {"default:dirt_with_grass"}, light_min = 6,
			light_max = 15, interval = 90, chance = 20000},
	},
}

is_mobs.species = defs
-- give every record its own name (used to build the entity id / textures)
for k, def in pairs(defs) do def.name = k end

is_mobs.species_list = {
	"chicken", "rabbit", "cow", "pig", "wolf", "fox",           -- implemented
	"bear", "cat", "dog", "lion", "boar", "deer",              -- TODO
}
is_mobs.implemented = {}
for _, name in ipairs(is_mobs.species_list) do
	if defs[name] and defs[name].implemented then
		is_mobs.implemented[#is_mobs.implemented + 1] = name
	end
end
