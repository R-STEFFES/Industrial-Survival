# Industrial Survival Vehicles (`is_vehicles`)

Own vehicles for the Industrial Survival game. This mod is fully self-contained:
it **does not modify** `is_carts` or `carts`. It builds on top of the game's own
rail system and on the public `carts:cart` entity API.

## How the rail-cart API is reused (no changes to `is_carts`)

`is_vehicles` takes the already-registered base entity
`minetest.registered_entities["carts:cart"]` and makes a `table.copy` of it for
every rail vehicle, exactly the way `is_carts/custom_carts.lua` does for its own
motor cart. Each clone:

* swaps only its mesh texture (`initial_properties.textures`), and
* overrides `get_staticdata` / `on_activate` / `on_rightclick` / `on_step`,
  calling the original `base_cart.*` functions first so the carts rail physics,
  the `is_carts` rubber-band coupling and the save-id logic keep working.

Because `carts` is a *hard* dependency and `is_carts` an *optional* one, whatever
those mods changed on `carts:cart` is already in place before the copy is made.
Nothing in `is_carts` or `carts` is touched. Coupling still works: the
`is_carts:coupling_chain` tool only checks `ent.name:find("cart")`, and all our
wagon names contain `cart`.

## Vehicles

| Vehicle | Energy source | Notes |
|---|---|---|
| `is_vehicles:battery_cart` | charged/discharged over `carts:powerrail` | Pure storage wagon, **no engine**. Sneak+click toggles charge / discharge. In discharge mode it feeds an adjacent `is_machines:battery` block. |
| `is_vehicles:electric_cart` | electricity from the powered rail **or** its own accumulator | Real motor vehicle (W/S). Distinct from the battery wagon. |
| `is_vehicles:diesel_loco` | diesel | Refuel at an `is_vehicles:refuel_station` block next to the rail, or via its inventory (canister / portable tank). |
| `is_vehicles:fuel_cart` | any fuel from the fuel table | **Directly burns crude oil.** Slower than the coal motor cart (`is_carts:motor_cart`) on purpose. |
| `is_vehicles:radio_cart` | — | Plays self-made music to nearby players; sneak+click to change station / volume / off. |
| `is_vehicles:fertilizer_cart` | fertilizer | Spreads fertilizer along the track. Refilled by the tank rail. |
| `is_vehicles:tank_rail` | — | Supply rail: refills fertilizer / fuel wagons that pass over it. |
| `is_vehicles:tractor` | — | Placeholder cube vehicle. W drives, S stops. |
| `is_vehicles:plane` | — | Placeholder crop plane. W forward, jump/sneak to climb/dive. |

### Fuel table

Defined in `fuel.lua`, shared by the multi-fuel wagon. `drive` = seconds of
engine time per unit, `speed` = relative power.

| Fuel | Item | drive | speed |
|---|---|---|---|
| Coal | `default:coal_lump` | 20 | 7 |
| Peat | `is_core:peat_piece` | 14 | 5 |
| Crude oil | `is_vehicles:crude_oil_canister` | 80 | 6 |
| Diesel | `is_vehicles:diesel_canister` | 220 | 9 |
| Gasoline | `is_vehicles:gasoline_canister` | 280 | 11 |

The battery wagon and the electric motor cart are **two separate vehicles**:
the battery wagon only stores energy and moves it to/from a rail; the electric
motor cart has an engine and drives itself.

## Music

The three radio "stations" are short melodies generated locally with ffmpeg
(`sounds/is_vehicles_radio_station1..3.ogg`). They are **own compositions** — no
third-party (e.g. NCS) audio was copied, so the licence question stays open.

## Placeholders / TODO

* **Portable fuel tank** — `is_vehicles:portable_tank` is a stand-in; it should
  later be produced by `is_mytank` (`optional_depends`).
* **Crude oil / diesel / gasoline** — the canisters use placeholder recipes.
  In the final game they come from the `is_industry` refinery
  (`optional_depends`, not required here).
* **`is_plants` integration** — the fertilizer wagon and the tractor/crop plane
  currently only drain their tank when `is_plants` is missing. When `is_plants`
  is present the code calls `is_plants.fertilize(pos)` if that function exists
  (see `fertilizer_cart.lua`, marked `TODO(is_plants)`).
* **Tank rail supply** — infinite for now (placeholder), should be fed from a
  real fluid source later.
* **Refuel station** — an `is_vehicles.add_station_fuel(pos, mb)` helper is
  exported so a future `is_mytank` outlet can fill it.

## Controls

* Rail wagons: normal right-click = enter/exit; **sneak + right-click** = open
  the vehicle's own menu (fuel / charge / radio / fertilizer).
* Tractor / plane: right-click = enter/exit, W/S (plane also jump/sneak).
