Calmer NPC Vehicle Reactions (VISE)
===================================

Reduces sudden pedestrian dives when moving traffic passes very close. The
script temporarily disables the game's evasive-dive response for ambient
pedestrians within 8.5 metres of moving vehicles near the player. It restores
each pedestrian's prior setting after the vehicle moves away, and leaves
mission peds and player characters alone. Normal walking and collision
behavior remain active.

Install
-------
1. Install VISE's Luau loader for your LarpMoreBetter runner.
2. Close the game.
3. Extract the scripts folder from this ZIP into the folder containing the
   runner executable (usually its bin folder). Merge with the existing
   scripts folder.
4. Start the game in offline single-player. VISE should load
   scripts/calmer_npc_vehicle_reactions.luau automatically.

Remove
------
Delete scripts/calmer_npc_vehicle_reactions.luau from the runner folder.

Notes
-----
- Built for GTA VI 1.0.2.1 and the installed VISE Luau API.
- Only ambient pedestrians near moving vehicles within 45 metres of the
  player are affected. The scan runs five times per second.
- Mission scenes are skipped. If mission state cannot be read, the script
  restores its changes and pauses.
- This mod suppresses evasive dives briefly; it does not disable collision,
  all pedestrian reactions, or vehicle avoidance.
- No executable, DLL, installer, or game files are included.
