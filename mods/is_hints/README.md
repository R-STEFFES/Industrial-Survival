# is_hints — Industrial Survival Hints

Adds two non-intrusive HUD features on top of the `is_gui` survival HUD:

1. **Look-at display (top centre)** — shows the block you are aiming at: its
   name, its real texture, a derived **mining level** and, when available, the
   **soil score** (0–20).
2. **Hint system (top right)** — stacked notifications that pop up when you are
   about to die, stay for **20 seconds** (with a sound) and explain **why** you
   are dying and **what to do** about it.

The mod never modifies `is_gui` or any other mod. It only **reads** values.

## Dependencies

| Field            | Value                     |
|------------------|---------------------------|
| `depends`        | `default`, `is_gui`       |
| `optional_depends` | `is_plants`             |

Everything works with **and without** `is_plants`. When `is_plants` is absent the
soil score is simply omitted (no error, no crash).

## 1. Look-at display (top centre)

Rendered with two HUD elements (`hud_elem_type = "image"` for the texture and
`hud_elem_type = "text"` for the text), refreshed every 0.2 s. It is hidden
when nothing is aimed at.

* **Name** — the node's `description` (falls back to the node name).
* **Texture** — the node's first tile (`tiles[1]`), i.e. the *real* game
  texture, so it always matches the block. Nodes whose tile is a table
  (`{name=…, color=…}`) are handled too.
* **Mining level** — *derived*, see below.
* **Soil score** — only when the pointed node carries a soil/fertilizer value
  (see `is_plants` section). Format: `Soil: 12/20`.

### How the aimed block is found

The client keeps "what am I pointing at" to itself — there is **no**
`ObjectRef` method for it (`player:get_pointed_thing()` does not exist; calling
it aborts the whole server on the first globalstep), and the documented server
side call `minetest.raycast()` is **not usable here**: a 4-node test ray fired
straight at a stone wall 2.5 nodes away returned nothing, because the engine's
box test only matches rays that start on integer coordinates. `is_hints`
therefore walks the nodes along the view ray itself (`walk_nodes`, Amanatides &
Woo) and names the first node that is not "pointed through".

Pointed through = what the engine also ignores by default:

* air-like nodes and unknown nodes (unloaded map), and `air` / `ignore`
* liquids (`liquids_pointable = false` is the engine default)
* nodes with `pointable = false`; nodes with `pointable = "blocking"` hide the
  display entirely, like they block selection in the engine

The ray is cast from the eye (`pos.y + eye_height`) along `get_look_dir()` and is
as long as the client's pointing range: **4 nodes** by default (see
`getToolRange()` in `src/tool.cpp`) or the positive `range` of the wielded item,
so the display names exactly the block that carries the selection box.

Public API (also used by the load-time self test in
`~/Schreibtisch/Videos/is_dev_doku/selftest`, so a regression like the one above
is caught before a release):

```lua
is_hints.pointed_node(player)   --> {type = "node", under = pos, above = pos} | nil
is_hints.register_player(player)          -- HUD + hint state, called on join
is_hints.create_hud(player)               -- builds the HUD elements for one player
is_hints.update_lookat(player)            -- refreshes the top-centre display now
is_hints.step_player(player, do_lookat, do_hints)  -- one update tick for one player
```

`step_player` is what the globalstep runs for every connected player. It is
public on purpose: a globalstep never runs without a connected player, so the
self test calls `step_player` directly with a stand-in player — that is how a
stale call inside the loop is caught before a release.

`pointed_node` works with any object offering `get_pos` / `get_look_dir` (and
optionally `get_properties` / `get_wielded_item`), so it can be tested without a
connected client.

### HUD-Layout (Stand 08.11.2026)

* **Block-Info oben Mitte**: dunkle Platte (`is_hints_info_bg.png`, 16x64, oben
  und unten eine duenne Cyan-Linie) mit dem Blockbild (Faktor 2.5 = 40 px) und
  darunter zwei Textzeilen. Die Platte folgt der Textbreite.
* **Hinweise unten links**: je Hinweis eine Zeile mit Platte
  (`is_hints_slot_bg.png`), Icon links und farbigem Text. Der neueste Hinweis
  steht oben im Stapel, der ganze Stapel haengt 6 px ueber dem unteren Rand.
* **Wichtig zu `scale`:** Bei Bild-Elementen ist `scale` ein **Faktor** der
  Textur (`{x=1,y=1}` = 16 px), keine Pixelgroesse - `{x=32,y=32}` erzeugt ein
  512-px-Bild. Bei Text-Elementen wirkt `scale` gar nicht; die Schriftgroesse
  setzt man mit `size = {x = 1.1}`.
* **Ausrichtung:** `alignment` mit `1` zieht das Element vom Rand nach innen
  (rechts bzw. unten), mit `-1` schoebe es aus dem Bild.

### Mining-Level-Regel

Die Gruppenwerte sind zwischen Werkzeugfamilien nicht vergleichbar: `crumbly = 3`
heisst bei Erde "laesst sich mit der Hand graben", nicht "hart". Deshalb
entscheidet die Familie:

| Gruppe | Level | Label |
|---|---|---|
| `dig_immediate` | 0 | Instant (Blumen, Blaetter, Glas) |
| `crumbly`, `snappy` | 1 | Soft (Erde, Sand, Kies, Ton) |
| `choppy` | 2 | Medium (Holz) |
| `cracky` | Wert (1-3) | Hard ab 3 (Stein, Erz) |
| `level` | Wert | wenn ein Mod es setzt |

### Mining-level derivation

The game has **no `level` groups on terrain blocks** (only `cracky`, `crumbly`,
`choppy`, `snappy`, …). The mining level is therefore derived from the hardest
tool-group value found on the node:

```
mining_level = max( level, cracky, choppy, snappy, crumbly )   -- 0..4+
```

Mapping to a human label:

| Value | Label   |
|-------|---------|
| 0     | Instant |
| 1     | Soft    |
| 2     | Medium  |
| 3     | Hard    |
| 4+    | Extreme |

This matches the usual Minetest/Luanti convention where `cracky=2` (e.g. stone)
is "medium" and `cracky=3` (e.g. steel-grade blocks) is "hard". The raw numeric
value is shown in brackets, e.g. `Mining level: Medium (2)`.

## 2. Hint system (top right)

Up to 5 hints are stacked vertically in the top-right corner (newest on top).
Each hint occupies a text element plus a small icon element that uses an
**existing game texture** of the thing you need. A short self-generated sound
(`is_hints_ping.ogg`) plays when a hint appears. Each hint disappears after
**20 seconds**. Duplicates are suppressed so a hint is not re-added while it is
still on screen.

| Cause                    | Icon (existing texture)              | Hint / action |
|--------------------------|--------------------------------------|---------------|
| Too hot (`temp ≥ 18`)    | `fire_basic_flame.png`               | Jump into water, seek shade, colder biome, craft cooling armor |
| Too cold (`temp ≤ 2`)    | `default_torch_on_floor_animated.png`| Leave the water, torch/fire/furnace, warmer biome |
| Thirst (`thirst ≤ 2`)    | `vessels_drinking_glass.png`         | Drink from a water bottle or sneak while in water |
| Hunger (`hunger ≤ 2`)    | `default_apple.png`                  | Eat apples, bread or cooked meat |
| Out of air (`breath ≤ 4`)| `default_water.png`                  | Surface to breathe |
| Low health (`hp ≤ 6`)    | `heart_full.png` (from is_gui)       | Eat to heal, avoid hazards, retreat |
| Pressure (if meta set)   | `is_hints_info.png`                  | Find safe depth / pressurize suit |
| Radiation (if meta set)  | `is_hints_info.png`                  | Leave area / equip shielding |

## Metadata read from `is_gui`

`is_gui` stores its survival values in the **player meta** (`player:get_meta()`).
`is_hints` reads exactly these fields:

| Meta field          | Type  | Range        | Meaning                          |
|---------------------|-------|--------------|----------------------------------|
| `survival_hunger`   | int   | 0–20         | Hunger (20 = full)               |
| `survival_thirst`   | int   | 0–20         | Thirst (20 = full)               |
| `survival_temp`     | float | 0–20         | Body temperature (10 = optimal)  |

Plus the standard engine values:

* `player:get_hp()` — health 0–20
* `player:get_breath()` — breath 0–~11

### Fields that `is_gui` does *not* store (documented limitation)

* **Stamina** is kept only in a *local* Lua table inside `is_gui/init.lua`
  (`player_states[name].stamina`) and is **not** written to any meta field, so
  it cannot be read by another mod. No stamina hint is emitted.
* **Pressure** and **radiation** do not exist in `is_gui` yet. `is_hints`
  already handles them *forward-compatibly*: it shows the respective hint only
  if the meta fields `survival_pressure` (≥ 80) or `survival_radiation` (≥ 50)
  are present. Nothing is shown today; no code changes will be needed once
  `is_gui` (or another mod) provides them.

## `is_plants` integration (optional)

`is_plants` (soil / fertiliser) is an **optional** dependency. When it is
loaded, `is_hints` asks it for the soil under the pointed node via its API:

```lua
is_plants.get_soil(pos)   --> stype, level        -- level 0..20
```

`is_plants` encodes the fertility level in the node name
(`is_plants:soil_<type>_<level>`, 0 = barren … 20 = over-fertilised) and exposes
it through `is_plants.get_soil`. The look-at display then shows `Soil: <level>/20`.

If `is_plants` is **not** present the call is skipped (guarded by
`if is_plants and is_plants.get_soil`) and the soil part is silently omitted —
no error, no crash. A **node-meta fallback** is kept in case a future version
stores the value in meta (`is_plants:soil_score`, `soil_score`,
`is_plants:fertilizer`, `fertilizer`, `is_plants:fertility`, `fertility`).

## Files

```
mod.conf              name, title, description, depends, optional_depends
init.lua              all logic (look-at display + hint system)
LICENSE.txt           MIT (code) / CC BY-SA 4.0 (media)
locale/template.txt   translatable strings (textdomain = is_hints)
locale/de.tr          German translation
textures/is_hints_info.png   self-drawn 16×16 info badge (PIL)
sounds/is_hints_ping.ogg     self-generated two-tone ping (ffmpeg)
```

All media is self-made (PIL texture, ffmpeg sound). HUD icons additionally
reference existing game textures (listed above) so they match the items.

## Settings (constants in `init.lua`)

`HINT_DURATION` (20 s), `HINT_SLOTS` (5), thresholds `TEMP_HOT`, `TEMP_COLD`,
`THIRST_LOW`, `HUNGER_LOW`, `BREATH_LOW`, `HEALTH_LOW`.
