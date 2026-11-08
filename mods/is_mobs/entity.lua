-- is_mobs/entity.lua
-- The behaviour engine: entity registration, life cycle, hunger, grazing,
-- fertilizer drop, breeding and the visuals (size + fur stage + colour).

local S = minetest.get_translator("is_mobs")

local function get_pos(self)
	return self.object:get_pos()
end

---------------------------------------------------------------------------
-- Visuals
---------------------------------------------------------------------------

function is_mobs.growth_factor(self)
	local gt = is_mobs.days(self.spec.growth_days)
	if gt <= 0 then return 1 end
	return math.min(1, (self.age or 0) / gt)
end

-- Build the six cube tiles for the current colour / fur stage.
-- Order for visual = "cube": +Y, -Y, +X, -X, +Z, -Z (node tile order).
function is_mobs.textures_for(spec, self)
	local hex = is_mobs.color_hex(self.genes and self.genes.color)
	local side = "is_mobs_" .. spec.name .. "_side.png"
	local top  = "is_mobs_" .. spec.name .. "_top.png"
	local fur  = "is_mobs_" .. spec.name .. "_fur.png"
	local gf = is_mobs.growth_factor(self)

	local body
	if gf < 0.5 then
		-- newborn: plain base texture, colour inherited but no fur yet
		body = side .. "^[colorize:" .. hex .. ":110"
		local t = top .. "^[colorize:" .. hex .. ":110"
		return {t, body, body, body, body, body}
	elseif gf < 1 then
		-- juvenile: stronger colour, still no fine fur
		body = side .. "^[colorize:" .. hex .. ":135"
		local t = top .. "^[colorize:" .. hex .. ":135"
		return {t, body, body, body, body, body}
	else
		-- adult: fine fur overlay appears (and colour is fully expressed)
		body = side .. "^" .. fur .. "^[colorize:" .. hex .. ":150"
		local t = top .. "^" .. fur .. "^[colorize:" .. hex .. ":150"
		return {t, body, body, body, body, body}
	end
end

function is_mobs.update_visual(self)
	local spec = self.spec
	local gf = is_mobs.growth_factor(self)
	local size = spec.base_size * self.genes.size * (0.45 + 0.55 * gf)
	self.cur_size = size
	local s = size / 2
	self.object:set_properties({
		visual_size = {x = size, y = size, z = size},
		collisionbox = {-s, -s, -s, s, s, s},
		selectionbox = {-s, -s, -s, s, s, s},
		textures = is_mobs.textures_for(spec, self),
		nametag = self.nametag or "",
	})
end

---------------------------------------------------------------------------
-- Death, drops and fertilizer
---------------------------------------------------------------------------

function is_mobs.drop_loot(self)
	if not is_mobs.drop_items then return end
	local spec = self.spec
	local pos = get_pos(self)
	if not pos then return end
	local gf = is_mobs.growth_factor(self)
	-- size controls the amount of meat (a bigger animal yields more)
	local base = spec.meat * self.genes.size * (0.5 + 0.5 * gf)
	local amount = math.max(1, math.floor(base * (1 - (self.inbreed or 0) * 0.5)))
	minetest.add_item({x = pos.x, y = pos.y + 0.2, z = pos.z},
		{name = "is_mobs:meat_raw", count = amount})
	if (spec.leather or 0) > 0 then
		local l = math.max(1, math.floor(spec.leather * self.genes.size))
		minetest.add_item({x = pos.x, y = pos.y + 0.2, z = pos.z},
			{name = "is_mobs:leather", count = l})
	end
end

function is_mobs.die(self, cause)
	if self.dead then return end
	self.dead = true
	is_mobs.drop_loot(self)
	self.object:remove()
end

function is_mobs.drop_fertilizer(self)
	local pos = get_pos(self)
	if not pos then return end
	minetest.add_item({x = pos.x, y = pos.y + 0.2, z = pos.z},
		{name = is_mobs.fertilizer_item(), count = 1})
end

---------------------------------------------------------------------------
-- Spawning helpers
---------------------------------------------------------------------------

local function apply_state(e, opts, spec)
	e.genes = opts.genes or is_mobs.random_genes()
	e.inbreed = opts.inbreed or 0
	e.parents = opts.parents or {}
	e.gen = opts.gen or 0
	e.pid = is_mobs.new_pid()
	e.age = opts.age or 0
	e.hunger = opts.hunger or 10
	e.fert_timer = opts.fert_timer or 0
	e.food_count = 0
	e.horny = false
	e.horny_timer = 0
	e.breed_cd = 0
	e.nametag = opts.nametag or ""
	e.hp = spec.hp
	local gf = is_mobs.growth_factor(e)
	e.stage = gf < 0.5 and 1 or (gf < 1 and 2 or 3)
	e.object:set_hp(e.hp)
	is_mobs.update_visual(e)
	return e
end

-- Spawn an animal in the world.
function is_mobs.spawn(spec, pos, opts)
	opts = opts or {}
	-- make sure the origin is the cube centre (a little above the node top)
	local obj = minetest.add_entity(pos, "is_mobs:" .. spec.name)
	if not obj then return nil end
	local e = obj:get_luaentity()
	if not e then return nil end
	return apply_state(e, opts, spec)
end

-- A baby from breeding: half the genes of each parent plus mutation.
function is_mobs.spawn_child(spec, pos, genes, parents, gen, F)
	return is_mobs.spawn(spec, pos, {
		genes = genes, parents = parents, gen = gen,
		inbreed = F or 0, age = 0, hunger = 15,
	})
end

-- Find a nearby, adult, willing mate of the same species.
function is_mobs.find_mate(self)
	local pos = get_pos(self)
	if not pos then return nil end
	local objs = minetest.get_objects_inside_radius(pos, 4)
	for _, o in ipairs(objs) do
		local e = o:get_luaentity()
		if e and e ~= self and e.spec == self.spec and not e.dead
			and e.stage == 3 and e.horny and (e.horny_timer or 0) > 0 then
			return e
		end
	end
	return nil
end

---------------------------------------------------------------------------
-- Breeding
---------------------------------------------------------------------------

function is_mobs.breed(a, b)
	a.horny = false ; b.horny = false
	a.horny_timer = 0 ; b.horny_timer = 0
	a.breed_cd = is_mobs.BREED_CD
	b.breed_cd = is_mobs.BREED_CD

	local F = is_mobs.child_inbreed(a, b)
	local genes = is_mobs.inherit(a.genes, b.genes)
	genes = is_mobs.apply_inbreed(genes, F)

	local pos = get_pos(a)
	if not pos then return end

	local gen = math.max(a.gen or 0, b.gen or 0) + 1
	is_mobs.spawn_child(a.spec, pos, genes, {a.pid, b.pid}, gen, F)

	if a.owner and a.owner ~= "" and a.owner == b.owner then
		local msg = S("@1 litter born (generation @2, inbreeding @3%).",
			a.spec.title, gen, math.floor((F or 0) * 100))
		minetest.chat_send_player(a.owner, msg)
	end
end

---------------------------------------------------------------------------
-- Movement
---------------------------------------------------------------------------

local function step_move(self, dtime)
	local spec = self.spec
	local v = self.object:get_velocity()
	local vy = v and v.y or 0
	local speed = spec.speed * self.genes.speed
	if self.stage < 3 then speed = speed * 0.6 end

	-- flee when hurt
	if (self.flee_timer or 0) > 0 then
		self.flee_timer = self.flee_timer - dtime
		local pos = get_pos(self)
		if pos and self.threat then
			local dx, dz = pos.x - self.threat.x, pos.z - self.threat.z
			local len = math.sqrt(dx * dx + dz * dz)
			if len > 0.01 then
				self.dir = {x = dx / len, z = dz / len}
			else
				self.dir = {x = 0, z = 1}
			end
		end
		self.object:set_velocity({x = self.dir.x * speed * 1.7, y = vy,
			z = self.dir.z * speed * 1.7})
		return
	end

	-- a willing adult walks toward a mate
	if self.horny and self.stage == 3 then
		local mate = is_mobs.find_mate(self)
		if mate then
			local pos, mp = get_pos(self), get_pos(mate)
			if pos and mp then
				local dx, dz = mp.x - pos.x, mp.z - pos.z
				local len = math.sqrt(dx * dx + dz * dz)
				if len > 1.0 then
					self.dir = {x = dx / len, z = dz / len}
					self.object:set_velocity({x = self.dir.x * speed, y = vy,
						z = self.dir.z * speed})
					return
				end
			end
		end
	end

	-- aimless wandering
	self.wander = (self.wander or 0) - dtime
	if self.wander <= 0 then
		self.wander = 2 + math.random() * 4
		self.moving = math.random() < 0.6
		local a = math.random() * 2 * math.pi
		self.dir = {x = math.sin(a), z = math.cos(a)}
	end

	if self.moving then
		self.jump_timer = (self.jump_timer or 0) - dtime
		if self.jump_timer <= 0 then
			self.jump_timer = 2 + math.random() * 3
			local below = is_mobs.node_below(self)
			if below and below ~= "air" then
				self.object:set_velocity({x = self.dir.x * speed,
					y = spec.jump * self.genes.jump, z = self.dir.z * speed})
				return
			end
		end
		self.object:set_velocity({x = self.dir.x * speed, y = vy,
			z = self.dir.z * speed})
	else
		self.object:set_velocity({x = 0, y = vy, z = 0})
	end
end

---------------------------------------------------------------------------
-- Once-per-second logic: grazing + breeding clock
---------------------------------------------------------------------------

local function step_slow(self)
	local spec = self.spec
	local pos = get_pos(self)
	if not pos then return end

	-- grazing on grass blocks
	if spec.graze and (self.hunger or 0) > 20 then
		local below, bp = is_mobs.node_below(self)
		if below == "default:dirt_with_grass"
			or below == "default:dirt_with_dry_grass"
			or below == "default:dry_dirt_with_dry_grass" then
			self.hunger = math.max(0, self.hunger - 18)
			if math.random() < 0.25 and bp then
				minetest.set_node(bp, {name = "default:dirt"})
			end
		end
	end

	-- breeding clock
	if (self.breed_cd or 0) > 0 then
		self.breed_cd = self.breed_cd - 1
	end
	if self.horny then
		self.horny_timer = (self.horny_timer or 0) - 1
		if self.horny_timer <= 0 then
			self.horny = false
		elseif self.stage == 3 then
			local mate = is_mobs.find_mate(self)
			if mate then
				is_mobs.breed(self, mate)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Entity registration
---------------------------------------------------------------------------

local function make_def(spec)
	local entname = "is_mobs:" .. spec.name

	local base_side = "is_mobs_" .. spec.name .. "_side.png"
	local base_top  = "is_mobs_" .. spec.name .. "_top.png"

	local def = {
		initial_properties = {
			physical = true,
			collide_with_objects = true,
			visual = "cube",
			visual_size = {x = spec.base_size, y = spec.base_size, z = spec.base_size},
			collisionbox = {-spec.base_size / 2, -spec.base_size / 2,
				-spec.base_size / 2, spec.base_size / 2, spec.base_size / 2,
				spec.base_size / 2},
			selectionbox = {-spec.base_size / 2, -spec.base_size / 2,
				-spec.base_size / 2, spec.base_size / 2, spec.base_size / 2,
				spec.base_size / 2},
			textures = {base_top, base_side, base_side, base_side, base_side,
				base_side},
			makes_footstep_sound = false,
			pointable = true,
			automatic_face_movement_dir = 0,
			hp_max = spec.hp,
		},

		-- ------------------------------------------------------------
		on_activate = function(self, staticdata, dtime_s)
			self.spec = spec

			if staticdata and staticdata ~= "" then
				local d = minetest.deserialize(staticdata)
				if type(d) == "table" then
					for k, val in pairs(d) do self[k] = val end
				end
			end

			self.genes = self.genes or is_mobs.random_genes()
			self.parents = self.parents or {}
			self.pid = self.pid or is_mobs.new_pid()
			self.gen = self.gen or 0
			self.inbreed = self.inbreed or 0
			self.age = self.age or 0
			self.hunger = self.hunger or 10
			self.fert_timer = self.fert_timer or 0
			self.food_count = self.food_count or 0
			self.horny = self.horny or false
			self.horny_timer = self.horny_timer or 0
			self.breed_cd = self.breed_cd or 0
			self.nametag = self.nametag or ""
			self.hp = self.hp or spec.hp
			self.dead = false
			self.wander = 0
			self.dir = {x = 0, z = 1}
			self.moving = true
			self.jump_timer = 0
			self.slow = 0
			self.vis_t = 0

			local gf = is_mobs.growth_factor(self)
			self.stage = gf < 0.5 and 1 or (gf < 1 and 2 or 3)

			self.object:set_hp(self.hp)
			is_mobs.update_visual(self)
		end,

		-- ------------------------------------------------------------
		get_staticdata = function(self)
			return minetest.serialize({
				genes = self.genes, hp = self.hp, hunger = self.hunger,
				age = self.age, fert_timer = self.fert_timer,
				food_count = self.food_count, horny = self.horny,
				horny_timer = self.horny_timer, breed_cd = self.breed_cd,
				pid = self.pid, parents = self.parents, gen = self.gen,
				inbreed = self.inbreed, nametag = self.nametag,
			})
		end,

		-- ------------------------------------------------------------
		on_step = function(self, dtime, moveresult)
			if self.dead then return end
			local spec = self.spec

			-- 1. grow older
			self.age = (self.age or 0) + dtime

			-- 2. get hungrier
			local starve = math.max(1, is_mobs.days(spec.starve_days or 3))
			local need = (spec.food_need or 1) * self.genes.food
			if self.stage < 3 then need = need * 1.4 end
			self.hunger = (self.hunger or 0) + (100 / starve) * need * dtime
			if self.hunger >= 100 then
				self.hunger = 100
				self.starve_t = (self.starve_t or 0) + dtime
				if self.starve_t >= 3 then
					self.starve_t = 0
					self.hp = (self.hp or spec.hp) - 1
					if self.hp <= 0 then
						is_mobs.die(self, "hunger")
						return
					end
					self.object:set_hp(self.hp)
				end
			end

			-- 3. die of old age
			local life = is_mobs.days(spec.life_days) * self.genes.life
			if self.age >= life then
				is_mobs.die(self, "age")
				return
			end

			-- 4. once-per-second logic
			self.slow = (self.slow or 0) + dtime
			if self.slow >= 1 then
				self.slow = 0
				step_slow(self)
			end

			-- 5. grow up / refresh the model + fur
			local gf = is_mobs.growth_factor(self)
			local stage = gf < 0.5 and 1 or (gf < 1 and 2 or 3)
			if stage ~= self.stage then
				self.stage = stage
				is_mobs.update_visual(self)
			elseif self.stage < 3 then
				self.vis_t = (self.vis_t or 0) + dtime
				if self.vis_t >= 2 then
					self.vis_t = 0
					is_mobs.update_visual(self)
				end
			end

			-- 6. drop fertilizer once per in-game day (24 h)
			self.fert_timer = (self.fert_timer or 0) + dtime
			if self.fert_timer >= is_mobs.DAY then
				self.fert_timer = self.fert_timer - is_mobs.DAY
				is_mobs.drop_fertilizer(self)
			end

			-- 7. walk / flee / seek mate
			step_move(self, dtime)
		end,

		-- ------------------------------------------------------------
		on_rightclick = function(self, clicker)
			if not clicker or not clicker:is_player() then return end
			local name = clicker:get_player_name()
			local item = clicker:get_wielded_item()
			if not is_mobs.is_food(spec, item:get_name()) then
				return
			end

			if not minetest.is_creative_enabled(name) then
				item:take_item()
				clicker:set_wielded_item(item)
			end

			self.hunger = math.max(0, (self.hunger or 0) - 40)
			self.food_count = (self.food_count or 0) + 1

			if self.stage < 3 then
				-- feeding a baby speeds up its growth
				self.age = self.age + is_mobs.days(spec.growth_days) * 0.1
			elseif (self.breed_cd or 0) <= 0 then
				if self.food_count >= is_mobs.FEED_COUNT then
					self.food_count = 0
					self.horny = true
					self.horny_timer = is_mobs.HORNY_TIME
					minetest.chat_send_player(name,
						S("@1 is ready to breed.", spec.title))
				end
			end
		end,

		-- ------------------------------------------------------------
		on_punch = function(self, puncher, tflp, tool_caps, dir, damage)
			if self.dead then return true end
			damage = damage or 0

			if puncher and puncher:is_player() then
				if spec.flee then self.flee_timer = 6 end
				self.threat = puncher:get_pos()
			end

			if damage <= 0 then return true end

			self.hp = (self.hp or spec.hp) - damage
			if self.hp <= 0 then
				is_mobs.die(self, "hit")
				return true
			end
			self.object:set_hp(self.hp)
			return true
		end,
	}

	minetest.register_entity(entname, def)
	return entname
end

---------------------------------------------------------------------------
-- Register every implemented species
---------------------------------------------------------------------------

for _, name in ipairs(is_mobs.implemented) do
	make_def(is_mobs.species[name])
end
