# OctoCore

Two add-ons for Octo (WoW 1.12.1) that share one client mod. Use one or both: each works without the other.

## OctoHarvest: gathering

Live gathering markers on the minimap, and a pointer over each node in the world. It only shows what is really there
right now, nothing remembered.

- Herbs, Mining, Survival trees, Fishing pools, Skinnable corpses, Chests, Locked chests (with a padlock)
- World finds: Blood of Heroes, power crystals, Un'Goro dirt piles, cleansed plants, giant clams, half-buried bottles, garden seeds
- Each kind shows only on a character with its skill. Chests and world finds show for everyone.
- Nodes above your skill are dimmed, with the skill they need in red.
- Sharper minimap arrows, and a smaller loot sparkle.
- `/oh` or the minimap button opens its window. Every switch works at once, no reload.

## OctoRings: combat rings

Rings on the ground around you, your target and nearby mobs.

- Your target's attack range and aggro range
- The aggro range of hostile mobs near you, and an arrow showing where each enemy looks
- Your own facing arrow, and an outline on lootable corpses
- `/or` opens its window: a switch, colour and opacity for each ring. Everything works at once, no reload.

## Install

**It's not only add-on folders.** Download the zip from [Releases](../../releases). It has 3 folders
(`Interface/AddOns`, `mods/OctoCore.dll`, `Data/patch-R.mpq`), and you also add one line to `dlls.txt`.
Step by step: **[INSTALL.md](INSTALL.md)**.

OctoRings also needs Nampower and SuperWoW; the install guide lists what each add-on uses.
