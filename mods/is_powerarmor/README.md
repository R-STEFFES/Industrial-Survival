# is_powerarmor — Industrial Survival Power Armor

Metal power armor with its own energy store, a charging dock and four
installable modules: oxygen, light, protection and speed.

## The suit

Four pieces, made from iron, titanium and chips:

| Item | Element | Armor value |
|---|---|---|
| `is_powerarmor:helmet_titan` | head | 14 |
| `is_powerarmor:chestplate_titan` | torso | 28 |
| `is_powerarmor:leggings_titan` | legs | 20 |
| `is_powerarmor:boots_titan` | feet | 8 |

With **3d_armor** the pieces are registered through `armor:register_armor()`
(the mod is not modified). Without 3d_armor they are plain tools and any
carried chestplate counts as "worn" — the inventory check documented below.

### Energy store

The **chestplate** carries the store in its item meta:

* `energy`      — EU stored
* `max_energy`  — capacity, 250000 EU (5x the reconfigurable battery block)

The store travels with the item. While no energy is left the suit still
protects with its base armor value, but no module runs.

`is_powerarmor.get_energy(stack)` returns `energy, max_energy`,
`is_powerarmor.charge_stack(stack, amount)` fills it and returns the amount
actually stored. Both are safe on empty / foreign stacks.

## Power Dock

`is_powerarmor:power_dock` is a normal `is_machines` energy consumer: it
exposes meta `energy` / `max_energy` (60000 EU) and the flag
`is_energy_consumer = true`, so a generator or an accumulator in output mode
feeds it through the cable network like any other machine.

Two ways to fill the suit:

1. Put a suit piece in the charging slot — the dock moves up to 500 EU/s
   into the item.
2. Right-click the dock and press **Charge worn suit** — 5000 EU per press
   go straight into the worn chestplate.

The same formspec lists the installed modules and removes them again
(the module item is returned).

## Modules

Right-click a module item while wearing the chestplate to install it
(max. 4, one of each). Every module drains the store while active:

| Module | Cost | Effect |
|---|---|---|
| Oxygen | 12 EU/s | keeps breath and `survival_oxygen` full; with **is_gas** also clears the vacuum counter (guarded, no is_gas change) |
| Light | 6 EU/s | places `is_powerarmor:light` lamps (light level 14) in a 5-block radius around the carrier and removes them again |
| Protection | 10 EU/s | 30 % less damage taken (hp change hook, stacks on top of the armor value) |
| Speed | 15 EU/s | `speed = 1.35`, `jump = 1.15` while powered |

If the store cannot pay for every module, they are served in the order
oxygen → light → protection → speed; the rest stay off.

## HUD and the read-out for other mods

The mod does not touch is_gui. It writes the player meta fields in the
is_gui / is_hints convention:

| player meta | type | meaning |
|---|---|---|
| `survival_power` | int 0..100 | charge in percent |
| `survival_power_eu` | int | absolute EU |
| `survival_power_max` | int | capacity in EU |

`survival_power` is `0` when no chestplate is worn, so `is_hints` can test
`meta:get_int("survival_power") <= 5` for a "battery low" hint.

In addition the mod draws its own HUD text line above the hotbar
(`Power: 87% | 218000 / 250000 EU`, green above 20 %, red below); it works
with and without is_gui.

## Crafting

Titanium/iron from `is_core`, chips from `is_industry` (fallback: mese
crystal), battery block from `is_machines` (fallback: steel block).

## Compatibility / fallbacks

* **3d_armor** missing: pieces are `minetest.register_tool`, "worn" means
  "carried in the inventory".
* **is_gas** missing: the oxygen module still tops up the engine breath
  value, it just has no vacuum counter to clear.
* **is_industry** missing: recipes use `default:mese_crystal` as chip.
* **is_gui** missing: the HUD line is still drawn, the meta fields are
  still written.
* No custom formspec/inventory action ever trusts player input: dock slots
  only accept items with the `power_armor` group, unknown fields are
  ignored, empty stacks and missing chestplates are handled.

## Licence

Code MIT, media CC BY-SA 4.0 — see `LICENSE.txt`. Textures are generated
by `gen_textures.py` (16x16, PIL).
