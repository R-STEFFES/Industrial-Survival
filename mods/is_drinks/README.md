# Industrial Survival Drinks (is_drinks)

Thirst for Industrial Survival. The value lives in the player meta as `survival_thirst`
(0..20) and follows the same convention as `survival_hunger` and `survival_temp` from `is_gui`,
so the hint system of `is_hints` reports thirst without any extra wiring.

## What works

* **Thirst value** `survival_thirst` 0..20, saved in the player meta (survives a restart).
  It drains one point every `is_drinks_drain_seconds` (default 90 seconds) while online.
* **At 0** the player loses one hit point every `is_drinks_damage_seconds` (default 5 seconds).
* **Water bottle** (`is_drinks:water_bottle`): right click it to drink (+6 thirst) and get the
  empty `vessels:glass_bottle` back.
* **Fill bottles** at water: hold a glass bottle and right click water (or river water).
* **Drink directly**: sneak and right click water with an empty hand (+3 thirst).

## API

* `is_drinks.get_thirst(player)` → 0..20
* `is_drinks.set_thirst(player, value)` → new value (clamped)
* `is_drinks.drink(player, amount)` → new value, plays the drinking sound

## Settings

* `is_drinks_drain_seconds` (default 90) — seconds per thirst point
* `is_drinks_damage_seconds` (default 5) — seconds between damage ticks at thirst 0

## Placeholder / TODO

* No own HUD bar. Feedback comes from the `is_hints` thirst hint and the chat messages.
  If a bar is wanted later, `is_gui` would have to draw it — `is_gui` was not modified.
* Canteens, juice, milk and tanks from `is_mytank` are not implemented yet.
* Drinking straight from water uses sneak plus right click, because Luanti 5.16 has no
  per-player key binding for player actions in Lua.

## License

Code MIT, media CC BY-SA 4.0, both as part of the Industrial Survival game. All media in this
mod was created for the project (texture drawn with Python/PIL, sound generated with ffmpeg).
