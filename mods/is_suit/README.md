# Industrial Survival Suit (`is_suit`)

A full-body space suit in the **16 cave-crystal colours** of `is_core`, plus a
portable gas tank and a powered filling station. A player who wears a
**complete** suit (helmet + chestplate + leggings + boots) **and** carries a
charged tank survives deadly, airless or low-pressure environments.

* depends: `default`, `is_core`
* optional: `3d_armor`, `is_gas`, `is_plants`

## Items

| Item | Count | Notes |
|------|-------|-------|
| `is_suit:helmet_<colour>`     | 16 | head |
| `is_suit:chestplate_<colour>` | 16 | torso |
| `is_suit:leggings_<colour>`   | 16 | legs |
| `is_suit:boots_<colour>`      | 16 | feet |
| `is_suit:tank`                | 1  | portable tank (gas type + level in item metadata) |
| `is_suit:filling_station`     | 1  | powered machine |

`<colour>` is one of `white grey black red orange yellow green lime cyan
skyblue blue violet magenta purple pink brown` — the same names used by
`is_core:crystal_<colour>`.

## Complete-suit rule

Protection is granted **only** when all four elements are worn. Colours may be
mixed freely. A missing piece means **no protection**.

How "worn" is detected:

* **with `3d_armor`**: the pieces are registered as real 3d_armor pieces
  (`armor:register_armor`) and the check uses
  `armor:get_weared_armor_elements(player)` — so they must actually be equipped
  in the armour slots.
* **without `3d_armor`**: the pieces are plain tools and a piece counts as worn
  when it is anywhere in the player's inventory ("own inventory check").

`is_suit.has_full_suit(player)` returns `true/false` and the worn table.

## Portable tank

* Stores oxygen (`is_suit.get_oxygen`) and a gas type (`"oxygen"` or `"air"`)
  in the item's metadata, so it is emptied and refilled **in place**.
* Capacity `is_suit.TANK_CAPACITY` (default `300000` units) and drain
  `is_suit.TANK_DRAIN` (default `1000` units/second) are settings.
* Right-click the tank for a status readout.
* **Empty = no supply.**

## Filling station

`is_suit:filling_station` fills portable tanks. It is an electricity consumer in
the exact convention used by `is_machines`:

```
groups = {technic_machine = 1, machine_item = 1}
is_energy_consumer = true
meta "energy" / "max_energy"
```

so the `is_machines` cable network (via `is_machines.push_energy_network`) keeps
it charged. Open it, drop in a tank, choose **Oxygen** or **Air**, and it fills
automatically (or press *Fill now*).

Gas is taken from **a connected gas source**, or — when none is connected — the
station works as a **concentrator** (electricity only, higher energy cost). The
beam of a connected source is drawn down as tanks fill.

## Interfaces

### `is_gas` (all calls are guarded, exact names)

```
is_gas.get_pressure(pos)        -> bar (number)
is_gas.get_oxygen_fraction(pos) -> 0..1
is_gas.breathable(pos)          -> boolean
```

`is_suit` wraps these as `is_suit.get_pressure / get_oxygen_fraction /
breathable` and falls back to `1.0 bar`, `0.21` and *breathable* when `is_gas`
is absent. Every call is wrapped in `if is_gas and type(is_gas.<fn>) ==
"function"` + `pcall`, so nothing crashes without the mod.

**Protection contract:** while a fully-suited player with a charged tank stands
in a non-breathable spot, `is_suit` keeps their breath bar full and exposes
`is_suit.is_protected(player)` (accepts an ObjectRef or a name). `is_gas` should
skip its own suffocation damage for players where this returns `true`.
Without a complete suit `is_suit` applies no damage — the normal `is_gas`
damage applies.

Testing without `is_gas`: `/suit_sim` toggles a simulated airless environment
for yourself and `/suit_status` prints suit, tank and environment state.

### `is_mytank` / gas network

`is_suit.find_gas_source(pos)` scans the six neighbours of the station for a
node whose metadata has `fluid` = `"oxygen"`/`"air"` and `amount` > 0 (this is
the shape an `is_mytank` controller exposes) and converts `1 mB = is_suit.GAS_SCALE`
units (default `100`). If `is_gas` exposes `is_gas.get_gas(pos)` returning
`gas, units` it is preferred. `is_mytank` currently stores only water/lava, so it
becomes a gas source once it stores an `"oxygen"`/`"air"` fluid; the interface is
already in place.

### `3d_armor`

Pieces are registered through `armor:register_armor(name, def)` when available
(the mod is **not** modified). Without it, plain tools are registered instead.

## Configuration (`minetest.conf`)

```
is_suit_tank_capacity = 300000
is_suit_tank_drain    = 1000
is_suit_gas_scale     = 100
```

## Crafting

Each suit piece is crafted from the matching `is_core:crystal_<colour>` node
(which drops `is_core:crystal_shard_<colour>` when mined). The tank uses glass
and aluminium ingots, the filling station iron and copper ingots.

## Media

All textures are 16x16 and were generated for this mod (see `gen_textures.py`).
Licence: CC BY-SA 4.0 (see `LICENSE.txt`).
