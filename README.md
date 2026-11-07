# Industrial Survival

Industrial Survival is a standalone game for [Luanti](https://www.luanti.org/) (formerly Minetest) with a strong focus on realism, automation and exploration.

From humble beginnings to complex industrial manufacturing: set the foundation for your own industrial empire.

## Features

While the game is in active development, it already offers extensive gameplay elements:

* **Complex industry** - fluid tanks, ducts and intricate production chains built on a full energy network.
* **Geology based world generation** - rock strata of limestone, basalt and granite with 43 geologically placed elements instead of a flat ore list.
* **Machines** - coal generator, battery, electric furnace, pulverizer, alloy smelter, autocrafter, gold washer, fluid filler, quarry and steam pump.
* **Logistics** - item, fluid and energy ducts with servo and filter upgrades.
* **Mobility** - motorised minecarts with coupling chains, hyperspeed rails and a coal powered airplane.
* **Survival systems** - health, oxygen, hunger, stamina and temperature, plus armor and tools made from every element.
* **Expeditions** - venture into the wilderness to hunt for rare resources like uranium, specialized sands and rare earth elements.

Industrial Survival is built upon the Luanti engine and on top of Minetest Game.

## Installation

### Manual installation

1. Download the repository as a ZIP file.
2. Extract the archive.
3. Rename the folder to `industrial_survival` (lowercase and underscores are the standard for Luanti game identifiers).
4. Move the folder into your local Luanti directory under `games/`.
   * Path example: `.../luanti/games/industrial_survival/`

## License

* Source code: GNU Lesser General Public License, version 3 only (LGPL-3.0-only) for the package as a whole, because the bundled Minetest Game mods (LGPL v2.1 or later), 3D Armor (LGPL v2.1) and Mesecons (LGPL v3) are LGPL code. The code written for Industrial Survival itself (the `is_*` mods) is additionally available under the MIT License.
* Media (textures, models, sounds): Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0), except where noted otherwise.

The game bundles third-party mods that keep their own licenses; every one of them has its own LICENSE file in its mod directory. The code license of each bundled mod is listed in `LICENSE.txt`.

Media that was taken from or derived from other projects is credited file by file in:

* `mods/is_core/LICENSE-media.md` (Minetest Game and 3D Armor derivatives)
* `mods/is_carts/license.txt` (fork of the `carts` mod)

See `LICENSE.txt` for the full summary.

## Translations

The source strings of the first-party `is_*` mods are English. Client side translations live in the `locale/` directory of each mod; a German translation is included.

## Resources and help

* Luanti engine: [official repository](https://github.com/luanti-org/luanti)
* Luanti wiki: [installing games and mods](https://wiki.luanti.org/)
