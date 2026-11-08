-- is_mobs/genetics.lua
-- Inheritable traits.  Every gene is a plain number so that inheritance,
-- averaging and mutation stay simple and readable.

local clamp = is_mobs.clamp

-- All genes with the range they are allowed to occupy.
is_mobs.GENES = {
	color = {min = 0.0,  max = 1.0,  wrap = true,  label = "Colour"},
	size  = {min = 0.70, max = 1.35, label = "Size"},
	food  = {min = 0.70, max = 1.50, label = "Food need"},
	speed = {min = 0.70, max = 1.40, label = "Speed"},
	jump  = {min = 0.70, max = 1.35, label = "Jump height"},
	life  = {min = 0.75, max = 1.30, label = "Lifespan"},
}

local G = is_mobs.GENES

-- Random genes for an animal found in the wild (mean trait value is 1.0).
function is_mobs.random_genes()
	local g = {}
	g.color = math.random()
	for k, def in pairs(G) do
		if k ~= "color" then
			-- symmetric spread around 1.0
			local amp = math.max(def.max - 1, 1 - def.min)
			g[k] = clamp(1 + (math.random() - 0.5) * 2 * amp, def.min, def.max)
		end
	end
	return g
end

-- Child genes = average of both parents + a little mutation.
function is_mobs.inherit(g1, g2)
	local g = {}
	for k, def in pairs(G) do
		local mid = (g1[k] + g2[k]) / 2
		local noise = (math.random() - 0.5) * 2 * is_mobs.MUTATION *
			(def.wrap and 1 or 1)
		local v = mid + noise
		if def.wrap then
			v = v % 1
		else
			v = clamp(v, def.min, def.max)
		end
		g[k] = v
	end
	return g
end

-- How closely related are two animals?  Returns 0, 0.25 (half siblings) or
-- 0.5 (full siblings or parent/child).  Lineages are followed through the
-- stored parent ids (self.parents) and the animal's own id (self.pid).
function is_mobs.relatedness(a, b)
	-- parent / offspring
	if a.pid and b.parents then
		for _, p in ipairs(b.parents) do
			if p == a.pid then return 0.5 end
		end
	end
	if b.pid and a.parents then
		for _, p in ipairs(a.parents) do
			if p == b.pid then return 0.5 end
		end
	end

	local pa, pb = a.parents or {}, b.parents or {}
	if #pa == 0 or #pb == 0 then return 0 end

	-- identical pair of parents -> full siblings
	if #pa == #pb and
		((pa[1] == pb[1] and pa[2] == pb[2]) or
		 (pa[1] == pb[2] and pa[2] == pb[1])) then
		return 0.5
	end

	-- one shared parent -> half siblings
	for _, x in ipairs(pa) do
		for _, y in ipairs(pb) do
			if x == y then return 0.25 end
		end
	end
	return 0
end

-- Apply the inbreeding penalty to a set of genes.
-- F is the inbreeding coefficient of the child (0 .. 0.5):
--   F = relatedness(parent1, parent2) / 2
-- Higher F -> shorter life, smaller and slower animals.
function is_mobs.apply_inbreed(g, F)
	if not F or F <= 0 then return g end
	g.life  = clamp(g.life  * (1 - F * 0.60), G.life.min,  G.life.max)
	g.size  = clamp(g.size  * (1 - F * 0.45), G.size.min,  G.size.max)
	g.speed = clamp(g.speed * (1 - F * 0.45), G.speed.min, G.speed.max)
	g.jump  = clamp(g.jump  * (1 - F * 0.30), G.jump.min,  G.jump.max)
	return g
end

-- Combined inbreeding coefficient for a child of two parents.
-- It accumulates the parents' own inbreeding plus the new contribution.
function is_mobs.child_inbreed(a, b)
	local r = is_mobs.relatedness(a, b)   -- relatedness of the two parents
	local F = r / 2                        -- new inbreeding for the child
	F = F + ((a.inbreed or 0) + (b.inbreed or 0)) / 2
	return clamp(F, 0, 0.5)
end
