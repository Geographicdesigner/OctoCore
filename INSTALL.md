# Installing OctoCore

OctoCore is two add-ons for Octo (WoW 1.12.1) that share one client mod:

- **OctoHarvest**: live gathering markers on the minimap and a pointer over each node in the world.
- **OctoRings**: combat rings on the ground (your target's attack and aggro range, nearby mobs' aggro range, where
  enemies look, your facing arrow, an outline on lootable corpses).

Use one or both. Each add-on works without the other.

**It's not only add-on folders.** OctoCore goes into **3 places** in your game folder, plus **1 line** in `dlls.txt`.
If you only copy the add-ons into `Interface/AddOns`, nothing shows and the chat says
*"the OctoCore mod is not loaded"*.

Close the game before you start.

## 1. Download

Get `OctoCore-<version>.zip` from the [Releases page](../../releases), not the green "Code" button: that one has only
the add-ons, without the mod. Unzip it. Inside you'll find:

```
OctoCore-<version>/
├── Interface/
│   └── AddOns/
│       ├── OctoHarvest/      ← 1. the add-ons (keep the one you want, or both)
│       └── OctoRings/
├── mods/
│   └── OctoCore.dll          ← 2. the client mod both add-ons need (required)
├── Data/
│   └── patch-R.mpq           ← 3. the ring pictures, sharper minimap arrows, smaller loot sparkle
└── INSTALL.md
```

## 2. Copy the 3 folders into your game folder

Your game folder is the one with `WoW.exe` (or `WoW_tweaked.exe`) and the `Data`, `Interface` and `WTF` folders in it.
On a Mac with WoWSilicon, it's the folder you picked in WoWSilicon.

| From the zip | Goes into your game folder at |
|---|---|
| `Interface/AddOns/OctoHarvest` | `Interface/AddOns/OctoHarvest` |
| `Interface/AddOns/OctoRings` | `Interface/AddOns/OctoRings` |
| `mods/OctoCore.dll` | `mods/OctoCore.dll` (create `mods` if you don't have it) |
| `Data/patch-R.mpq` | `Data/patch-R.mpq` |

The simplest way: drag the `Interface`, `mods` and `Data` folders from the zip onto your game folder and choose
**Merge** (Mac) or **Yes to all** (Windows). Nothing of yours is replaced except an older copy of these files.

`patch-R.mpq` is needed for the rings. For OctoHarvest it's optional: without it, the game's own minimap arrows stay.

## 3. Tell the game to load the mod

Open `dlls.txt` in your game folder with a text editor and add this line at the end:

```
mods/OctoCore.dll
```

Save the file. If the line is already there, don't add it twice.

**Updating from an older version?** If you have the line `mods/OctoRings.dll`, delete that line and the file
`mods/OctoRings.dll`: `OctoCore.dll` replaces it. Keep only one of them, never both.

`dlls.txt` is read by VanillaFixes, the DLL loader most Octo setups already have. If you have no `dlls.txt`, your client
has no DLL loader yet; install one first (for example through the Octo updater).

**After an Octo launcher update:** launcher updates sometimes rewrite `dlls.txt`. Open it and check that the line
`mods/OctoCore.dll` is still there, once.

## 4. Start the game and check

- Type `/oh` for OctoHarvest. The window should say **Mod loaded** at the bottom.
- Type `/or` for OctoRings. Its window opens with a switch for each ring.

If something's missing:

- **"OctoCore mod not loaded"**: `OctoCore.dll` isn't in `mods`, or the `dlls.txt` line is missing. Restart the game
  fully after fixing it (a `/reload` isn't enough).
- **No rings at all**: check `Data/patch-R.mpq` is there, then restart the game fully.
- **OctoHarvest shows nothing on the minimap**: it shows each kind only on a character with its skill (Herbalism,
  Mining, Survival, Fishing, Skinning, Lockpicking). Chests and world finds show for everyone.

## Other client mods the add-ons use

These are separate mods many Octo players already have. OctoCore doesn't include them.

| Mod | OctoHarvest | OctoRings |
|---|---|---|
| **Nampower** | not used | **needed** for the attack and aggro rings (their sizes). Without it, the chat says so. |
| **SuperWoW** | optional: names, levels and types of corpses. Without it, only already-looted corpses show. | **needed** for the rings round nearby mobs and the arrows showing where enemies look. Without it, the chat says so. |
| **ClassicAPI** | optional: turns the sharper player arrow with you. Without it, the game's own arrow stays. | not used |

## Uninstall

- **One add-on:** delete its folder in `Interface/AddOns` (`OctoHarvest` or `OctoRings`).
- **Both:** delete both folders, then also `mods/OctoCore.dll`, `Data/patch-R.mpq` and the `mods/OctoCore.dll` line in
  `dlls.txt`.
