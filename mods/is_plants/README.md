# is_plants — Industrial Survival Plants

Agriculture for the **Industrial Survival** game: soil fertility, fertiliser,
plant breeding with genes, fruit stages, seasons and frost.

Depends on: `default`, `is_core`.

---

## 1. Soil score (0–20)

There is no single global "soil" — the fertility lives in the **is_plants
soil node family**:

```
is_plants:soil_<type>_<level>
    type  = loam | clay | sand
    level = 0 .. 20
```

* **0** = barren — nothing grows (or extremely slowly).
* **1–18** = plants can grow, but **every plant has its own window**; the best
  growth is in the **middle** of that window.
* **20** = totally over-fertilised — the plant **dies before it finishes**
  (it is replaced by a Death Bush).

Temperature and light must fit as well; only when soil score, temperature and
light all match do you get optimal growth.

### How to get farmland
Use the **Garden Hoe** (`is_plants:hoe`, right click) on ground:

| Ground | becomes |
|---|---|
| dirt / grass / crumbly blocks | `loam` farmland |
| `default:sand` and other `group:sand` | `sand` farmland |
| `is_core:clay` (and any "clay" node) | `clay` farmland |

All three soil types can be fertilised.

## 2. Fertilising (Düngen)

A right click with fertiliser raises the soil level by **exactly 1**.

* `is_plants:bio_fertilizer` — comes from the toilet; the item is **defined
  here** so that the (future) `is_deco` mod can hand it out. It has no recipe
  in this mod on purpose.
* `is_plants:mineral_fertilizer` — craftable: 1 cave crystal (any
  `group:crystal`, e.g. `is_core:crystal_*`) + 3 sand → 2 mineral fertiliser.

## 3. Visible dung stages

The 20 ready-made overlay textures `is_plants_duenge_01.png … _20.png` are
applied as an overlay on top of the soil tile, so the dung level is **visible
on the block**. This is the documented robust solution (node-name swap, one
node per level — no fragile per-node metadata rendering).

## 4. Plant breeding (main focus)

Wild plants only carry **10–30 %** of the maximum yield. The **genes live in
the seed** (ItemStack metadata) — the item stays the same, a better seed just
means a bigger drop (and the tooltip shows yield %, generation, ranges).

* **Crossing:** harvest a **mature plant that has a mature neighbour of the
  same crop** beside it → the seeds get crossed genes with **at least 30 %**
  yield, and improve over generations towards 100 %.
* Harvesting a plant **without** a neighbour gives self-pollinated seeds
  (roughly the same genes, small mutation).

Genes carried per seed:

| Gene | Meaning |
|---|---|
| yield | fraction of the crop's max yield (10 %…100 %) |
| speed | growth-speed multiplier |
| hunger | nutrients consumed per growth cycle (crop-dependent range) |
| score_min / score_max | the soil-score window the plant wants |
| temp_min / temp_max | temperature window (°C) |
| light_min / light_max | light window |

Crossing averages the parents and adds a little **random mutation**. The
**midpoint** of each range is the optimum.

Per-crop nutrient hunger differs, e.g. wild maize eats ~2 points per cycle,
high-bred maize up to 8; onions much less. So you have to re-fertilise
regularly.

## 5. Special soils

Some plants grow **only** on a certain soil:

| Crop | allowed soils |
|---|---|
| Wheat | loam |
| Maize | loam |
| Onion | **clay only** (special-soil example) |
| Carrot | loam, sand |
| Potato | loam |

Trying to sow on a forbidden soil shows a message and places nothing.

## 6. Crops & fruit

Crops: **Wheat, Maize, Onion, Carrot, Potato** — each has its own seed item
(`is_plants:<crop>_seed`) and growth stages. Wrapping the seed (in the
inventory) with itself is used for wheat → seed.

Fruit:

* **Apple tree** — `is_plants:apple_sapling` grows (spring/summer) into a trunk
  + leaf canopy. Leaves bear **blossom → unripe → ripe** apples. Only ripe
  apples can be harvested.
* **Berry bush** — visible stages **flowering → unripe → ripe**.

Harvested produce/fruit **never spoils**.

## 7. Seasons, day clock & frost (simplified)

The repo has no full season system, so this mod brings its own simple clock:

* `is_plants.day_length` (setting `is_plants_day_length`, default 1200 s) =
  length of one in-game day.
* One in-game **year = 365 days**.
* API: `is_plants.get_day()`, `is_plants.get_day_of_year()`,
  `is_plants.get_season()` (spring/summer/autumn/winter),
  `is_plants.get_temperature(pos)` (°C), `is_plants.is_night()`.

Plants grow only **above 0 °C**. In winter temperatures drop below 0 °C.

* **Sow too early** and the seedling survives during the warm day, but
  **freezes at night** (frost ABM) → in the morning a **Death Bush**
  (`is_plants:death_bush`) stands there instead.
* Unharvested fruit (apple blossom/unripe/ripe, ripe berries) **despawns in
  winter** (winter ABM).

## 8. Notes / simplifications / TODO (placeholders)

* The clock is an approximation (season + time-of-day + biome heat + altitude),
  not a physical climate model — a *full* season system does not exist in the
  repo and a simple one was requested.
* `is_deco` does not exist yet; `is_plants:bio_fertilizer` is only *defined*
  here so `is_deco` can use it later. **TODO:** no recipe — intentional.
* The Apple tree builds a small fixed canopy (trunk height 4 + a leaf blob),
  not a schematic/voxel tree. **Placeholder** for a richer tree.
* Some crops have an unused extra stage texture (`*_5.png`) because a shared
  generator drew 5 stages; only the registered stages are used.
* Breeding "crossing" uses *adjacency at harvest time* (a mature neighbour of
  the same crop), not a separate breeding bench. Simple and robust by design.

## Textures

All textures are drawn for this mod (16×16, PIL) except the 20 `_duenge_*`
overlays which were provided as ready-made templates. See `LICENSE.txt`.
