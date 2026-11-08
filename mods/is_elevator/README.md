# Industrial Survival — Elevator (`is_elevator`)

An electrically driven elevator system for **Industrial Survival**. It adds a
shaft you build yourself, a moving cabin, per-floor call buttons and an
in-cabin floor selector. The cabin is powered by the **is_machines energy
grid** — without electricity the elevator simply stays where it is.

Nothing outside `mods/is_elevator/` is modified.

---

## Blocks

| Node | Purpose |
|---|---|
| `is_elevator:shaft` | Transparent, solid shaft wall — build the enclosure out of these. |
| `is_elevator:rack` | Steel guide rack for the inside of the shaft (structural / decorative). |
| `is_elevator:motor` | The drive. **This is the energy consumer** — connect it to the grid. |
| `is_elevator:cabin` | The moving platform. Stand on top of it; right-click it to pick a floor. |
| `is_elevator:button` | Per-floor call button. Right-click to call the cabin to that height. |

All English text is passed through `S(...)`; a German translation is included
(`locale/de.tr`, textdomain `is_elevator`).

---

## How to build a working elevator

1. Dig a **vertical shaft column** (1×1 air) as tall as you need (up to
   **64 blocks**).
2. Line the column with `is_elevator:shaft` walls (the transparent block) and
   optionally place `is_elevator:rack` along the inside for looks.
3. Place **one `is_elevator:motor`** somewhere in the shaft column (a good
   spot is the bottom). The cabin finds it anywhere in the same column.
4. Place **one `is_elevator:cabin`** in the column. Rules of thumb:
   - only **one cabin per shaft** — a second one is refused and returned;
   - the column must be free (air) at every height the cabin travels through.
5. Put a `is_elevator:button` into the **wall next to the column at each
   floor**. Every button defines a floor of the shaft.
6. **Power the motor**: place an accumulator (`is_machines:battery`, in
   *output* mode) or a coal generator directly next to the motor, or run
   energy cables (`is_mylogistics:cable`) from a generator to the motor.

Use the cabin:

* Stand on top of the cabin and **right-click it** → a formspec lists every
  floor (derived from the call buttons along the shaft) plus the motor's
  current charge. Pick a floor and the cabin starts moving.
* Alternatively **right-click a call button** to summon the cabin to that
  floor.

---

## Energy connection (is_machines convention)

The motor follows the exact energy protocol used by `is_machines` and
`is_industry`:

* node definition carries `is_energy_consumer = true`
* metadata fields `energy` / `max_energy` (unit **EU**, buffer 5000 EU)
* the motor is charged by cables and by accumulators in *output* mode; a
  generator pushes power through the cable network to it
* a machine only works while it holds energy

Each block of travel costs **10 EU**. If the motor has no charge:

* pressing a floor shows *“Elevator has no power — connect the motor to the
  energy grid.”* and the cabin does not move;
* if power runs out **during** a ride, the cabin stops at its current block
  and the rider is told *“Out of power — the elevator stopped.”*

The motor block lights up (bright front texture) while it holds energy.

---

## Movement model (documented placeholder)

This is a **deliberately simple, robust placeholder**, not a physics-based
entity:

* The cabin is a **single node**, not an entity. You stand on top of it.
* Travel is **step-wise**: the cabin moves one block at a time, at most one
  block every 0.4 s (≈2.5 blocks/s), so the ride is smooth and speed-limited.
* Riders standing in the cabin column are carried along on each step.
* The cabin stops safely (no crash) if the shaft is missing/blocked, the
  motor is gone, or power runs out.

Known limits (intentional):

* Shaft travel is capped at **64 blocks** up/down from a cabin.
* The cabin occupies exactly one node; a “real” multi-block cabin interior and
  a dynamic collision entity are left as future work.
* The shaft column must stay free of obstacles on the travel path.

---

## Crafting

| Item | Recipe |
|---|---|
| Shaft wall ×4 | iron ingots + glass (framed) |
| Guide rack ×4 | iron ingots + 1 copper ingot |
| Elevator motor | iron / copper / gold + a battery |
| Cabin | iron + glass + copper |
| Call button ×2 | copper + iron |

See `recipes.lua` for the exact shapes.

---

## Files

```
mod.conf            depends = default, is_core, is_machines
init.lua            nodes + ride engine
recipes.lua         crafting recipes
LICENSE.txt         MIT (code) / CC BY-SA 4.0 (media)
README.md           this file
locale/template.txt translation template (textdomain=is_elevator)
locale/de.tr        German translation
textures/*.png      16×16 textures
```

*Branding: only the “STI” abbreviation is used in build metadata; the name
“Steffes Industries” does not appear in any in-game visible text.*
