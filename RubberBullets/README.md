# Rubber Bullets — Travmat

Fan-made mod for **Grand Theft Auto VI** (Xbox Series build 1.0.2.1 running on PC, story mode / offline only).
Not affiliated with Rockstar Games or Take-Two Interactive.

## What it does

- Adds non-lethal rubber weapons to gun vendors: the **«Travmat»** pistol (10-round magazine) and the **«Travmat-12»** shotgun (drops a standing person with one shot).
- Note: a third rifle entry is present in the mod but is unfinished (no rubber rounds, no custom name) — it is not part of this release's features.
- Rubber rounds use the game's own non-lethal ammo (damage type 5): no blood, no death from one hit. A shot multiplies weapon damage by 0.1.
- After a hit a person writhes in pain for 25–60 seconds, passes out for the last 10 seconds and then gets up on his own. A second shot on a writhing person knocks him out at once.
- 30 hits in a row kill; body armour needs more hits (3 shotgun / 8 pistol shots to the body, twice fewer to the head).
- Rubber rounds leave tyres and fuel tanks intact.
- The mod does not touch the police: wanted levels, stuns and arrests are handled by the game as usual.
- F9 — emergency key: stands the player up if he is left lying down.

## Requirements

- Grand Theft Auto VI, build 1.0.2.1, running on PC (for example VODKA / VODKA Launcher).
- **VISE — VI Script Extender** 0.9.0 or newer (<https://github.com/letilav0/VISE>), installed in the runner folder.
- Single-player story mode only. Do not use in any online mode.

## Installation

Copy the files into your runner folder (the folder with the runner .exe and `vise_core.dll`):

```
plugins/rubber_items.asi        ->  <runner folder>/plugins/
scripts/rubber_bullets.luau     ->  <runner folder>/scripts/
scripts/lib/rubber_*.luau       ->  <runner folder>/scripts/lib/
```

Start the game and load a story save. Look for the weapons at gun vendors (the «Travmat» pistol and the «Travmat-12» shotgun).

## Uninstall

Delete the copied files. Weapons already given to the player stay in the save; remove them in game if needed.

## License

MIT — see `LICENSE`.

## Credits

- Mod by its authors.
- VISE (VI Script Extender) by letilav0 — MIT License; the Luau language — MIT License. Third-party notices are in `licenses/`.
