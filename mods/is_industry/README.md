# Industrial Survival Industry (`is_industry`)

Adds late-game industry to **Industrial Survival**: electric grow lights,
synthetic crude oil, an oil refinery and a full semiconductor chain that
produces integrated circuits (chips).

Everything is a standalone mod. **No file of `is_core`, `is_machines`,
`is_mylogistics` or any other mod is modified.**

---

## Energy convention

All machines are electric consumers and behave exactly like the is_machines
machines:

* node definition carries `is_energy_consumer = true`
* metadata fields `energy` / `max_energy` (unit **EU**)
* power is delivered by the existing cable network (`is_mylogistics:cable`)
  and by accumulators (`is_machines:battery`) in *output* mode
* a machine only runs while it has energy; cables wake its node timer

Connect a machine to a coal generator / battery with energy cables (you may
also place a battery directly next to a machine). Running machines show a
brightened "active" front texture.

---

## Machines

| Machine | Node | Job | Power |
|---|---|---|---|
| Grow Light (Tiers 1–5) | `is_industry:grow_light_1..5` | speeds up plant growth in a radius | 5–100 EU/s |
| High-Pressure Workbench | `is_industry:hp_workbench` | coal + hydrogen → crude oil | 120 EU/s |
| Oil Refinery | `is_industry:refinery` | crude oil → 6 fractions | 150 EU/s |
| Electrolyzer | `is_industry:electrolyzer` | water → hydrogen cells (+ empty bucket) | 60 EU/s |
| Silicon Refiner | `is_industry:si_refiner` | 2× quartz sand → silicon bar | 100 EU/s |
| Wafer Saw | `is_industry:wafer_saw` | silicon bar → 3× silicon wafer | 80 EU/s |
| Doping Chamber | `is_industry:doping_chamber` | wafer + dopant → doped wafer | 120 EU/s |
| Lithography Stepper | `is_industry:litho` | p-wafer + n-wafer → chip | 300 EU/s |

---

## 1. Grow Light (5 tiers)

An electric lamp that accelerates plant growth in a box around it, up to
**250 %** of the speed of the sun at tier 5.

| Tier | Radius | Growth | Power |
|---|---|---|---|
| 1 | 4 | 130 % | 5 EU/s |
| 2 | 6 | 160 % | 12 EU/s |
| 3 | 8 | 190 % | 25 EU/s |
| 4 | 10 | 220 % | 50 EU/s |
| 5 | 12 | 250 % | 100 EU/s |

Tier 4 and 5 also require **integrated circuits** and (tier 5) **indium** +
a cave crystal. The light glows dim while unpowered and bright while running.

### is_plants integration

The mod declares `optional_depends = is_plants` and calls, for every plant
inside its box:

```lua
is_plants.boost_growth(pos, factor)   -- preferred hook, factor e.g. 2.50 for tier 5
```

If that hook does not exist yet, the light falls back to the **current**
`is_plants` API:

* is_plants already scales growth by the *real light level*, so the light the
  lamp emits increases its growth factor automatically, and
* the lamp calls `is_plants.grow_tick(pos, crop)` at a throttled rate
  (`(factor-1)/is_plants.tick` extra ticks per second) so the total speed
  actually reaches the advertised percentage.

Without `is_plants` the light **still works and shows its status**, but has no
growth effect — nothing crashes.

> **Suggested API for is_plants:** `is_plants.boost_growth(pos, factor)` — a
> single call that applies a temporary growth-speed multiplier `factor` to the
> plant at `pos`. Recommended groups for the light to find plants:
> `is_plants_crop` (used by the current is_plants) plus `plant`/`sapling`.

---

## 2. High-Pressure Workbench (synthetic crude oil)

```
1× Coal Lump + 1× Hydrogen Cell  -->  1× Canister of Crude Oil
```

### Hydrogen placeholder

Industrial Survival has **no gas system** yet, so hydrogen is represented by
the solid placeholder item **`is_industry:hydrogen_cell`**. It is produced by
the **Electrolyzer** from water (the intended source) or crafted from
`is_core:ingot_hydrogen` + iron as a fallback. This is documented as a
placeholder and can be replaced once a real gas/fluid system exists.

---

## 3. Oil Refinery

One canister of crude oil is split into a fixed batch. The yields are a
**gameplay abstraction** of real fractional distillation (a real barrel
separates into all fractions at once, which this batch models):

| Fraction | Item | Amount |
|---|---|---|
| Methane (gas) | `is_industry:methane_canister` | 2 |
| Naphtha / Gasoline | `is_industry:gasoline_canister` | 3 |
| Diesel | `is_industry:diesel_canister` | 3 |
| Kerosene | `is_industry:kerosene_canister` | 2 |
| Motor Oil | `is_industry:motor_oil_canister` | 2 |
| Tar | `is_industry:tar_canister` | 4 |

All fluids are items (sealed canisters) because there is no stored-fluid
system in this mod. The refinery has 8 output slots, enough for a full batch.

---

## 4. Semiconductor chain

```
quartz sand (is_core:sand)
      |  Silicon Refiner  (x2 sand -> 1 bar)
      v
 Silicon Bar (polysilicon)  is_industry:silicon_bar
      |  Wafer Saw  (-> 3 wafers)
      v
 Silicon Wafer  is_industry:silicon_wafer
      |                                   \
      |  Doping Chamber + Aluminum         \   Doping Chamber + Phosphorus
      |  (p-type)                           \  (n-type)
      v                                      v
 p-Doped Wafer is_industry:wafer_p     n-Doped Wafer is_industry:wafer_n
              \                          /
               \  Lithography Stepper   /
                v                      v
              Integrated Circuit  is_industry:chip
```

Chemically correct doping:

* **Aluminum** → **p-type** (electron holes)
* **Phosphorus** → **n-type** (extra electrons)

Chips are required for grow-light tiers 4 and 5 and for the lithography
stepper itself.

---

## 5. Indium (placeholder) — TODO

Industrial Survival's `is_core` has **no indium**. To keep the semiconductor
and grow-light recipes self-contained, this mod registers indium itself:

* `is_industry:indium_ingot` / `_nugget` / `_powder` / `_lump`

Crafting: `zinc + tin + silver` (indium is a real zinc/tin refining
by-product). The pulverizer (`is_machines`) turns `indium_lump` into
`indium_powder` automatically (its `lump`→`powder` name substitution).

> **TODO:** when an `indium` element is added to `is_core` (with ore
> generation and the standard `is_core:<type>_indium` items), remove the
> indium items here and point every recipe at the `is_core` items. Do **not**
> add indium to `is_core` from this mod.

---

## Crafting overview

* **Grow Light tiers** upgrade from the previous tier (tier 1 is built from
  iron/glass/copper/tin); tiers 4–5 need chips, indium and a cave crystal.
* **Machines** are built from `is_core` ingots/blocks plus components of
  `is_machines` (e.g. the refinery uses a Fluid Filler, the wafer saw a
  Pulverizer, the litho stepper an Electric Furnace).
* **Indium** from zinc + tin + silver; hydrogen cell from the electrolyzer or
  from `is_core:ingot_hydrogen` + iron.

---

## Files

```
mod.conf  init.lua (engine + machine framework)
items.lua growlight.lua hp_workbench.lua refinery.lua
semiconductor.lua electrolyzer.lua recipes.lua
locale/template.txt  locale/de.tr
textures/*.png (all drawn in-mod, 16×16)
LICENSE.txt
```

All textures are created for this mod (CC BY-SA 4.0 / MIT, see LICENSE.txt).
There are no third-party media files.
