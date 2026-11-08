# Industrial Survival Space (is_space)

Launch vehicles, a flight console with the bodies of the solar system, and a
prototype orbital station with low gravity, simulated vacuum and a return
flight.

> **This mod does not create real planet worlds.** It cannot: in Luanti one
> save is one world. Additional worlds per planet are an engine/menu feature
> (a separate world directory per planet), not something a mod can register.
> Everything below is a single-world placeholder and the README says so
> everywhere it matters.

---

## What it actually does

1. You build a **launch pad**, place a **rocket** on it and put a
   **flight control console** next to it.
2. The rocket needs **one fuel canister**, **one guidance chip**
   (`is_industry:chip`, only required when is_industry is installed) and
   **4000 EU** from the power grid (the rocket is an `is_energy_consumer`,
   so cables from is_machines charge it).
3. The console offers the destination list (Mercury, Venus, Mars, Jupiter,
   Saturn, Earth's Moon) and starts a 5 second countdown with sound, chat
   messages and a status display.
4. After the countdown you are teleported to the **orbital station
   prototype** at `y = 1500`, a floating platform in the same world, with
   low gravity and a vacuum warning. The chosen destination is shown on the
   HUD and on the docking ring.
5. The **docking ring** (or the station console) flies you back to the exact
   position you launched from.

## Engine limits (read this before filing a bug)

| Wanted | Reality |
|---|---|
| A separate world per planet | Not possible in a mod. One Luanti save = one world. Each planet world would have to be its own world folder, created by the engine/menu, with its own map, seed and player transfer. |
| Real orbital mechanics | Not simulated. The "orbit" is a platform at `y = 1500`. |
| Weightlessness | Placeholder: `set_physics_override` with the body's relative gravity (Moon 0.17 g … Jupiter 2.53 g). |
| Vacuum | Simulated by is_space (see below), because is_gas has no suit exemption for hard vacuum. |

All six destinations currently lead to the **same** station. The destination
only changes the HUD label, the docking ring label and the gravity factor.
Real per-body content needs one world per body, i.e. engine support.

## Blocks and items

| Item | Purpose |
|---|---|
| `is_space:launch_pad` | Launch pad; a rocket must stand on it |
| `is_space:rocket` | Launch vehicle, holds fuel + guidance chip, stores 8000 EU |
| `is_space:control_console` | Destination selection, status, countdown, station return |
| `is_space:docking_ring` | Docking point on the station, opens the return ferry |
| `is_space:station_hull` | Station wall / shell block |
| `is_space:station_deck` | Station floor block |
| `is_space:station_window` | Sealed view port |
| `is_space:airlock` / `is_space:airlock_open` | Decorative airlock door (right-click toggles) |
| `is_space:station_lamp` | Light source |
| `is_space:beacon` | Station beacon |
| `is_space:fuel_canister` | Rocket fuel (kerosene/diesel canisters are accepted directly) |

## Vacuum and pressure

The station habitat is deliberately **not** sealed: its sides are open above a
low parapet. A sealed habitat would be a real `is_gas` room at 0 bar, and
is_gas kills every player in hard vacuum after 5 seconds — its vacuum rule
does not check for a space suit, so even a fully equipped player would die.

Therefore:

* The **habitat** uses the is_space vacuum simulation: without a protecting
  suit the player loses 1 HP/s and gets a chat warning; a complete is_suit
  suit with a filled tank (checked through `is_suit.is_protected()` and
  `is_gas.has_suit()`) makes it safe. Without any suit mod installed the
  hazard only warns, it does not damage.
* A small **sealed 3×3×3 chamber** next to the habitat (hull shell, one
  window, one interior air node) is a genuine is_gas room at 0 bar. It is
  sealed and not enterable; it exists so the pressure system can be inspected.
* The HUD shows `open vacuum (simulated)` on the open deck and the real
  is_gas pressure when the player stands inside a detected room.

Gravity is applied per player through `set_physics_override` and restored on
return, death or respawn.

## Recipes

Crafting uses `default:steel_ingot`, `is_core` titanium and
`is_industry:chip` when available. Highlights:

* Launch pad: 8 steel + 1 titanium block
* Rocket: 5 titanium ingots, 3 steel, 1 chip
* Console: 7 steel, 1 glass, 1 chip
* Docking ring: 4 steel + 4 titanium ingots
* Station hull: steel + titanium block (2 per craft)
* Fuel canister: kerosene or diesel canister + titanium ingot (2 per craft)

## Configuration

Constants in `init.lua`:

```lua
is_space.STATION_POS   = {x = 6000, y = 1500, z = 6000}
is_space.COUNTDOWN     = 5
is_space.LAUNCH_ENERGY = 4000
is_space.ROCKET_MAX_ENERGY = 8000
```

The station is generated once on the first launch and its build version is
stored in the mod storage. Deleting the storage entry regenerates it.

## Dependencies

* required: `default`, `is_core`
* optional: `is_machines` (power), `is_industry` (chip, kerosene/diesel),
  `is_gas` (pressure readout, sealed chamber), `is_suit` (suit protection)

Without the optional mods the rocket still launches (no chip requirement, no
pressure readout, hazard only warns).

## Known limitations

* One station for all destinations (engine limit, see above).
* No docking animation, no real flight physics — countdown plus teleport.
* The station is forceloaded after the first launch so the teleport target
  always exists; it is not a separate dimension.
* The vacuum simulation is not a pressure model; it is a suit-gated damage
  check.
