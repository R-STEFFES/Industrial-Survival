# Industrial Survival Mobs (`is_mobs`)

A **self-contained** animal system for the *Industrial Survival* game, written
directly on the Luanti engine API. It uses **no external mob API** at all
(no third-party mob mod). Animals are plain entities registered with
`minetest.register_entity`, and all behaviour (walking, eating, growing, aging,
dropping fertilizer, breeding) lives in our own `on_step` logic.

Depends on: `default`, `is_core`. Optional: `is_plants` (for fertilizer).

---

## Features

* **Inheritable genes** – colour, size, food requirement, speed, jump height and
  lifespan are carried in a per-animal gene table.
* **Life cycle** – born small → grows slowly to full size → gets finer fur →
  dies when it reaches its (gene-driven) lifespan.
* **Hunger** – animals must eat (hand-feed by right-clicking with food, or graze
  on grass blocks) or they starve to death.
* **Fertilizer** – every animal drops one fertilizer item every 24 in-game hours.
* **Breeding** – feed two adults of the same species until both are
  *ready to breed*; they approach each other and produce an offspring.
  Inheritance = average of the parents + random mutation.
* **Inbreeding penalty** – breeding related animals (siblings / parent-child)
  yields smaller, slower offspring with a shorter lifespan.

The visuals are deliberately simple **placeholder cubes** (`visual = "cube"`)
with self-drawn 16×16 textures, exactly as requested for the first pass.

---

## Animals

Fully implemented (12):

| Animal     | Diet      | Grazes | Notes |
|---------|-----------|--------|-------|
| Chicken | herbivore | yes    | small, fast breeder |
| Rabbit  | herbivore | yes    | very fast, high jump |
| Cow     | herbivore | yes    | large, most meat + leather |
| Pig     | herbivore | yes    | medium |
| Wolf    | carnivore | no     | fast, neutral (flees if hurt) |
| Fox     | carnivore | no     | small, fleet |
| Bear    | carnivore | no     | biggest land animal, 20 HP, plenty of meat |
| Cat     | carnivore | no     | small, quick |
| Dog     | carnivore | no     | medium, fast |
| Lion    | carnivore | no     | fastest hunter, spawns on dry grass |
| Wild Boar | herbivore | yes  | sturdy, grazes like a pig |
| Deer    | herbivore | yes    | very fast, flees immediately |

All twelve carry the same heritable genes (colour, size, food need, speed, jump height,
lifespan), grow from young to adult, need feeding, drop fertiliser once per in-game day and
suffer the inbreeding penalty. All of them are registered from the same table in
`species.lua` — adding a new animal means adding a record plus a texture set and nothing else.

### Adding another animal

1. add a record to `species.lua` (all fields are already used by the shared code);
2. add `is_mobs_<name>_side.png`, `_top.png`, `_fur.png` and `_egg.png` to `textures/`
   (regenerate via `tools/gen_textures.py` — the species table at the top of that script
   takes the base and fur colour);
3. nothing else – the entity, spawn egg and natural spawner are created automatically
   because they loop over `is_mobs.implemented`.

---

## Genetics

Every animal stores a gene table (`self.genes`). Ranges in
`genetics.lua`:

| Gene    | Meaning                              | Range |
|---------|--------------------------------------|-------|
| `color` | base colour (mapped to a hex tint)   | 0 – 1 |
| `size`  | body size scale (also = meat amount) | 0.70 – 1.35 |
| `food`  | how much food it needs               | 0.70 – 1.50 |
| `speed` | walking speed                        | 0.70 – 1.40 |
| `jump`  | jump height                          | 0.70 – 1.35 |
| `life`  | lifespan                              | 0.75 – 1.30 |

* **Wild animals** start with random genes.
* **Offspring** inherit the *mean* of both parents for every gene, plus a
  random mutation of ±`is_mobs.MUTATION` (0.08). Colour wraps around 0/1,
  the others are clamped to their range.
* The **visible rich colour** comes from `^[colorize:<hex>` applied to the
  cube texture, so a cow's colour really can be bred "in and out".
* **Size** drives both the model size **and** the amount of meat dropped.

---

## Life cycle

Growth is a factor from 0 (newborn) to 1 (adult), reached after
`growth_days` in-game days (see `species.lua`):

* **newborn** (growth < 0.5): plain texture, 45 % of adult size;
* **juvenile** (growth < 1): stronger colour, still no fine fur, 72 % size;
* **adult** (growth ≥ 1): the `_fur` overlay appears → *finer fur*;
* when `self.age ≥ lifespan` the animal dies of old age (and still drops loot).

Lifespan = `life_days × gene.life` (in-game days).

---

## Eating

* **Hand feeding** – right-click an animal while holding one of its food items
  (`is_mobs:animal_feed`, `farming:wheat`, `farming:seed_wheat`, `farming:bread`,
  `default:apple` for herbivores; meat for carnivores). Feeding also speeds up a
  baby's growth.
* **Grazing** – herbivores standing on `default:dirt_with_grass` (or dry grass)
  eat the grass to reduce hunger.
* Hunger rises over time (faster for big / hungry-gene animals and for babies).
  At 100 % the animal starts losing health every few seconds and eventually
  **dies of starvation**.

---

## Fertilizer

Each animal drops **one fertilizer item every 24 in-game hours**
(`is_mobs.DAY` real seconds). The dropped item is:

* `is_plants:bio_fertilizer` **if** the `is_plants` mod is installed, otherwise
* the built-in fallback `is_mobs:bio_fertilizer`.

---

## Breeding & inbreeding

1. Feed an adult `is_mobs.FEED_COUNT` (3) times → it becomes *ready to breed*
   for `is_mobs.HORNY_TIME` (30 s).
2. Two ready adults of the same species within 4 nodes walk toward each other
   and, once close, produce a baby (cooldown `is_mobs.BREED_CD` = 120 s).

Inheritance: `child_gene = (parent1_gene + parent2_gene) / 2 ± mutation`.

**Inbreeding coefficient** `F` (0 … 0.5) is computed from how the parents are
related (`genetics.lua`):

```
F = relatedness(parent1, parent2) / 2
F = F + (parent1.inbreed + parent2.inbreed) / 2     -- accumulate over generations
```

`relatedness` is `0.5` for full siblings or parent/child and `0.25` for
half-siblings. The child's genes are then penalised:

```
life  *= 1 - F * 0.60     -- dies earlier
size  *= 1 - F * 0.45     -- smaller
speed *= 1 - F * 0.45     -- slower
jump  *= 1 - F * 0.30
meat   is further reduced by F
```

So repeatedly crossing siblings gives visibly smaller, slower animals that die
sooner — the requested inbreeding malus.

---

## Items

| Item | Source |
|------|--------|
| `is_mobs:meat_raw` | drops from every animal (amount = size gene) |
| `is_mobs:meat_cooked` | smelt raw meat |
| `is_mobs:leather` | cow, pig, wolf, fox |
| `is_mobs:animal_feed` | crafted (wheat seeds, else apples) |
| `is_mobs:bio_fertilizer` | fallback fertilizer |
| `is_mobs:<animal>_spawn_egg` | creative / right-click to place an adult |

---

## Configuration (`minetest.conf`)

| Setting | Default | Meaning |
|---------|---------|---------|
| `is_mobs_life_speed` | 1 | Multiplier for all durations (higher = faster life cycle; handy for testing). |
| `is_mobs_drop_items` | true | Whether animals drop loot on death. |

The in-game day length is derived from the engine's `time_speed`
(`is_mobs.DAY = (1440 / time_speed) * 60` real seconds).

---

## Files

```
mods/is_mobs/
  mod.conf              depends = default, is_core ; optional = is_plants
  init.lua              config, helpers, mod load order
  genetics.lua          genes, inheritance, inbreeding maths
  species.lua           all 12 animal records (all implemented)
  entity.lua            entity engine: cycle, hunger, breeding, visuals
  items.lua             drops, food, spawn eggs
  spawn.lua             natural world spawning (ABM)
  recipes.lua           crafting / cooking
  tools/gen_textures.py texture generator (PIL)
  textures/             self-drawn 16x16 textures
  locale/               translations (template.txt, de.tr)
  LICENSE.txt
```

## Credits

Created for *Industrial Survival* by Raphael Steffes / STI.
All textures are self-drawn (see `tools/gen_textures.py`); no third-party media.
