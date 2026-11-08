# Industrial Survival Gas (is_gas)

Gas and atmosphere system for the *Industrial Survival* game (STI).

## Overview

This mod adds the parts you need to build sealed habitats, to detect them as
rooms, to fill them with a breathable (or deadly) atmosphere, to lose that
atmosphere when the hull is breached, and to separate and store individual
gases.

## Physical model (simplified)

* A gas quantity is stored in **partial-pressure × volume** units
  (`bar · node`). A gas's partial pressure is `amount / volume`; the room
  pressure is the sum of all partial pressures.
* A newly sealed room starts as **vacuum (0 bar)**. You have to build the
  atmosphere up yourself.
* Molar masses are informational only and do not enter the maths.

## Blocks and items

| Node | Purpose |
|------|---------|
| `is_gas:spaceframe` | Space-Frame Block (wall, no light) |
| `is_gas:spaceframe_window` | Space-Frame Window Block (wall, partly transparent, no light) |
| `is_gas:airlock` / `is_gas:airlock_open` | Airlock door. Right-click toggles. Closed = wall, open = permeable |
| `is_gas:pressure_reducer` | Druckminderer valve (wall), right-click shows room pressure |
| `is_gas:inlet` / `is_gas:outlet` | Gas inlet / outlet ports (walls), right-click shows pressure + composition |
| `is_gas:separator` | Gas separator (1 input, 2 outputs, needs power + module card) |
| `is_gas:gas_furnace` | Coal-fired furnace that only burns while oxygen is available |
| `is_gas:pressure_regulator` | Item: protects you above 1.2 bar |
| `is_gas:spacesuit` | Item: protects you from a hull breach |
| `is_gas:module_<gas>` | Module card for the separator, one per gas |

**Windows and closed airlocks count as walls** and seal the room.
An **open** airlock is permeable, so opening one breaches the room.

## Closed-room detection

A room is a maximal connected set of *gas-permeable* nodes (air, our permeable
nodes and plants). If the flood-fill is enclosed by non-permeable walls
(anything that is not air/permeable — so ordinary stone counts too) it is a
room, registered under the key `"x,y,z"` of its lowest corner. If the fill
leaks past **4096** cells it is treated as open sky and is not a room
(`is_gas.MAX_ROOM_SIZE`). Room state (pressure + per-gas composition) is stored
persistently in the mod storage and ordered by that corner key.

A room that is breached (a wall/frame/window dug, or an airlock opened) loses
all pressure immediately, and NPCs, plants and unprotected players inside die.

## Pressure rules

| Condition | Effect |
|-----------|--------|
| pressure > 1.2 bar | death, unless you carry a `is_gas:pressure_regulator` |
| 0 bar | death after 5 s |
| 0 < pressure ≤ 0.7 bar | slow damage (2 HP/s) |
| outdoors / no room | ambient air, harmless |

A personal oxygen value is stored in player meta as **`survival_oxygen`**
(0..20) so other mods (`is_gui`, `is_hints`) can display it. The room pressure
is also written to `survival_pressure` (`bar × 100`).

## Gas cycle

* Players and mobs consume oxygen and produce CO₂ (1:1).
* Plants (is_plants crop nodes) consume CO₂ and produce O₂ (1:1).
* A coal-fired `default:furnace` consumes oxygen and produces 1.5× as much CO₂.
  The numbers make the brief's example hold: a 3×3×3 room with a furnace,
  filled with 0.5 bar of pure oxygen, ends up with the oxygen gone and
  **0.75 bar CO₂**.

**Placeholder / TODO:** the vanilla `default:furnace` cannot be stopped from
outside, so it keeps burning even when the room runs out of oxygen (we only
consume the atmosphere). The dedicated `is_gas:gas_furnace` stops when oxygen
runs out. Swapping the vanilla furnace for the gas furnace is the recommended
setup.

## Gas separator

One machine, `is_gas:separator`. Install a **module card** for the gas you want
(`is_gas:module_oxygen`, `..._hydrogen`, …) into its module slot. Principle:
**1 input, 2 outputs** — the input is the surrounding room atmosphere; the
selected gas is extracted into an internal buffer (output 1); the remaining
mixture stays in / is released back to the atmosphere (output 2). The machine
needs electric power (EU) from the is_machines / is_mylogistics grid. Several
separators can be chained, each pulling its own gas. The buffer can be stored
into an adjacent is_mytank tank or released back to the room.

## Tanks

Gases are stored in is_mytank tanks **through the meta API only** (extra keys
`is_gas_gas_<name>` on the tank controller) — is_mytank is not modified.
Pressure levels run from 5 to 200 bar; gases may be mixed and the mixture is
capped at 200 bar. The tank's own capacity is reused as the volume unit.

## Public API

```lua
is_gas.get_pressure(pos)         -- number, bar (0 if no room)
is_gas.get_oxygen_fraction(pos)  -- number 0..1 (outdoors: 0.21)
is_gas.get_room_at(pos)          -- room key or nil
is_gas.add_gas(room, gas, amount)
is_gas.remove_gas(room, gas, amount)
is_gas.register_gas(name, {description=, molar_mass=, color=})
is_gas.breathable(pos)           -- true/false
is_gas.damage_per_second(pos)    -- number
```

Extras: `is_gas.add_gas_at`/`remove_gas_at`, `is_gas.has_regulator(player)`,
`is_gas.has_suit(player)`, `is_gas.tank_add/tank_get/tank_remove`.

## Known simplifications / TODO

* Full spacesuit / regulator are represented by carried items, not by a
  per-armor-piece check (3d_armor integration is a TODO).
* The vanilla furnace keeps burning without oxygen (see above).
* Inlet/outlet ports display the atmosphere but do not yet auto-transfer gas
  from a connected tank network (TODO).
* Room value "amount" uses a simplified partial-pressure model.

Brand: STI.
