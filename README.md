# Industrial Survival

Industrial Survival is a standalone game for [Luanti](https://www.luanti.org/) (formerly Minetest) with a strong focus on realism, automation and exploration.

From humble beginnings to complex industrial manufacturing: set the foundation for your own industrial empire.

## Features

While the game is in active development, it already offers extensive gameplay elements:

* **Complex industry** - fluid tanks, ducts and intricate production chains built on a full energy network; every metal of the game has its own plate and gear for building machines.
* **Geology based world generation** - rock strata of limestone, basalt and granite with 43 geologically placed elements instead of a flat ore list.
* **Machines** - coal generator, battery, electric furnace, pulverizer, alloy smelter, autocrafter, gold washer, fluid filler, quarry and steam pump.
* **Farming, soil and breeding** - soil has a fertility score from 0 to 20 (0 = nothing grows, 20 = over-fertilised and the plant dies), fertilise one step per click, cross plants to breed better seeds over generations, fruit trees with blossom, unripe and ripe stages, and frost that kills seedlings sown too early.
* **Animals** - twelve species with heritable genes (colour, size, food need, speed, jump height, lifespan): chicken, rabbit, cow, pig, wolf, fox, bear, cat, dog, lion, wild boar and deer. Animals are born small and grow up, need feeding, drop fertiliser once per in-game day, and suffer from inbreeding when siblings are crossed.
* **Industry beyond the basics** - grow lights in five tiers, a high-pressure workbench, a refinery from methane down to tar, an electrolyser and a semiconductor chain: silicon, wafer, doping with aluminium (p-type) and phosphorus (n-type), and finally integrated circuits.
* **Logistics** - item, fluid and energy ducts with servo and filter upgrades.
* **Mobility** - motorised minecarts with coupling chains, hyperspeed rails and a coal powered airplane, plus a battery wagon that charges on power rails, an electric cart, a diesel locomotive with a refuelling station, a multi-fuel wagon that burns crude oil directly and a radio wagon with three stations.
* **Decoration** - crystal, torch and glowstone lamps, mesecon-switchable lamps, wall posters, furniture and a toilet, including a toilet break survival mechanic.
* **Power armor** - a full suit of industrial armour with its own 250,000 EU energy store, charged at a power dock from the energy network, plus swappable modules for oxygen, light, damage reduction and speed. The charge level is shown on screen and written to the player meta for the hint system.
* **Space programme** - a launch pad, a rocket (fuel canister, guidance chip and power), a control console to pick one of six destinations, a five second countdown, an orbital station with reduced gravity and a return flight. Honest limitation: a Luanti save is a single world, so separate planet worlds cannot be created by a mod - every destination currently leads to the same station.
* **Pressure and atmosphere** - build sealed rooms from space frame blocks (windows and closed airlock doors seal too), a realistic pressure model from 0 to 200 bar carrying oxygen, nitrogen, CO2, argon, helium, neon, krypton, xenon, hydrogen and methane, pressure regulators and inlets/outlets. Hard rules apply: breaching a wall vents the room, above 1.2 bar without a regulator you die, from 0.7 bar down you take damage, and at 0 bar you are dead after five seconds. A gas separator with craftable module cards takes air apart one gas at a time.
* **Spacesuit** - a full suit in 16 colours (helmet, chestplate, leggings, boots) plus a portable tank of oxygen or mixed air in the inventory, and a filling station. Only a complete suit protects against decompression.
* **Elevator** - shafts with a cabin, call buttons and floor selection, driven by the energy network; without power the cabin stops.
* **Survival systems** - health, oxygen, hunger, temperature and thirst (sprinting is always possible and costs extra hunger and thirst instead of stamina), plus armor and tools made from every element. Water bottles can be filled at any water and thirst is reported by the hint system.
* **On-screen guidance** - a look-at display in the top centre (block name, texture, mining level, soil score) and a hint system at the bottom left that explains why you are dying and what to do about it.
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
