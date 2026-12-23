PANIC SPREAD v1.1

When a pedestrian flees, people close by start running too, in the same direction.

REQUIREMENTS
- VISE with Luau scripts enabled (made with VISE 0.6.2)
- Game build 1.0.2.1

INSTALL
1. Extract this zip into the folder that contains vodka.exe.
   The script ends up at scripts\panic-spread.luau.
2. Start the game. There is no menu or hotkey; the mod is always on.
3. Optional check: vise.log should contain "panic-spread: v1.1 loaded".

UNINSTALL
Delete scripts\panic-spread.luau.

SETTINGS
Open panic-spread.luau in Notepad and edit the values at the top:
- spread_m      how close someone must be to join in (default 12 m)
- spread_steps  how many steps the panic spreads (default 3)
- run_m         how far people run (default 40 m)
- max_active    most people running because of the mod at once (default 20)

KNOWN LIMITATIONS
- Only the 23 or so people and animals closest to you are covered.
- People copy the direction of the person they follow, so some may run towards you.
- If there is nowhere walkable in that direction, a person won't join in.

CREDITS
Written with the help of AI (Claude).
Thanks to nilszh, whose Make Way script showed how to read the game's list of
nearby entities.