Night Shops Closed (VISE)
========================

A drop-in Luau script for GTA VI build 1.0.2.1 running through LarpMoreBetter with VISE's Luau loader.

Behavior
--------
- Mapped non-bar, non-gym businesses close at 10:00 p.m. and stay closed through 5:59 a.m.
- Bars in Vice City and Vice Beach stay open through 2:59 a.m.; the script closes them at 3:00 a.m. and reopens them at 6:00 a.m. Bars outside those two city areas follow the regular 10:00 p.m. schedule.
- Gas stations stay open. Their mapped locations are protected from door locking and pedestrian clearing, and the script periodically unlocks nearby gas station doors.
- All 13 mapped gyms and fitness facilities, plus mapped nightclubs, stay open at all hours. The mod protects their nearby doors, staff, vacancy state, and interior lights from closure passes.
- The restoration pass scans all mapped business markers within 40 m of these locations and resets eligible interior light intensity to 1.0 as those areas stream within 100 m of the player. The pass also unlocks/reopens protected venue doors, including any left closed by an earlier version.
- Nightclubs include NINE1NINE, The Vault, Jack of Hearts, Delights Cabaret, and VYB. Their venue and associated bar/food points are also scanned to unlock/reopen doors and restore interior lights if an earlier version changed them.
- At 06:00, doors this script changed are unlocked again.
- Mission failsafe: while VISE reports a mission active, the script suspends shop closures, ped clearing, and lighting edits. It releases doors it previously locked and gradually restores interior lights near the player. If the mission flag cannot be read, shop changes stay suspended.
- While closed, the script clears ambient peds near each mapped storefront and tries to remove non-player, non-mission peds inside interiors within 30 m. Mission-entity peds are excluded from explicit deletion; protected story characters may remain.
- It applies the per-entity light intensity native in small rotating batches only to entities with a valid interior ID and a nonzero room key. Exterior entities receive no intensity writes, so shared street lighting is left alone. A Hash64 model exclusion also protects recognized streetlights, path lights, roadway lights, and a pole floodlight if the game assigns them an interior room key. Interior light entities at ordinary businesses are restored to intensity 1 during daytime scans; protected gym/nightclub interiors are restored at all hours. No light handles are retained, so this does not add a growing memory cache. Some baked/emissive lights may not respond.
- It starts scanning mapped locations within 100 m of the player and keeps a rotating cursor across refreshes. This gives streamed doors and lights time to update before the player reaches the storefront, without scanning the full map each frame.

Install
-------
1. Install VISE's Luau script loader for your LarpMoreBetter runner. VISE is not included in this ZIP.
2. Close the game.
3. Extract the `scripts` folder from this ZIP into the folder containing the VISE/Larp runner executable (typically `bin`). Merge with an existing `scripts` folder.
4. Start the game in offline single-player. VISE should load `scripts/night_shops_closed.luau` automatically.

Remove
------
Delete `scripts/night_shops_closed.luau` and `scripts/lib/night_shops_locations.luau` from the runner folder.

Notes
-----
- Built for GTA VI Xbox Series build 1.0.2.1 through the Windows LarpMoreBetter runner and VISE.
- NPCs already removed before a mission starts cannot be recreated by this script. The failsafe prevents ped removal while the mission flag is active.
- The location table contains 1,363 unique shop/business points, 13 gym points, and 17 mapped nightlife venue/associated bar points, plus 114 city bar points in Vice City and Vice Beach and 61 gas station points from the public `gta6-runtime-hashes` dataset. Exact gym/nightclub points are excluded from closure targets, and a 40 m protection radius blocks adjacent closure scans from modifying their nearby entities or peds. Bar points are collected across the source's location tables so bars mislabeled under another category still receive the 3:00 a.m. schedule unless they belong to an excluded nightclub. Gas station points are used as protected areas and are never closure or vacancy targets. Other mapped categories include clothing, convenience, electronics, gun stores, jewelry, liquor, pawn, Pay n Spray, vehicle workshops, food, restaurants/bars, banks, venues, and other businesses. The dataset does not identify every speculative subcategory in the user-provided GTA 6 list as a separate location type (for example hotels, pet stores, or paint suppliers), so those are only covered when represented by a mapped business coordinate. Storefront doors are detected from the game while nearby; the package does not modify or include game files.
- The light filter uses both the entity's interior ID and its room key. The room-key native returns 0 for exterior entities; known public light model keys are also excluded as a second guard. The model keys are from Kerosene's GTA VI 1.0.2.1 object database (generated 2026-12-21): https://kerosene.gg/research/database/objects/

Data credit
-----------
Location coordinates: `shyncf-source/gta6-runtime-hashes`, GTA VI Xbox build 1.0.2.1, `data/item_links/stores.tsv` and `data/locations/*.tsv`.
https://github.com/shyncf-source/gta6-runtime-hashes
