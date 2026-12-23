# Contributing to Yandaxi Taxi

See the [installation guide](README.md) to play. Use the [GitHub issue form](https://github.com/benzobak83/Yandaxi/issues/new/choose) to report bugs. Remove personal paths from logs before posting.

## Project layout

| File | Purpose |
|---|---|
| `plugin/locale.c` | Reads `plugins/yandaxi-locale.ini`, falls back to the Windows display language and replies to Luau over the VISE event bus |
| `scripts/yandaxi.luau` | Registers the phone tile and handles VISE events, input, and sound |
| `scripts/lib/yandaxi_game.luau` | Game adapter assembly and world cleanup. See the [module map](project/ENGINEERING.md) for dispatch, routes, vehicle, passenger, models and payments |
| `scripts/lib/yandaxi_ride.luau` | Trip lifecycle and settlement. City owns fare rules and Quality owns telemetry samples |
| `scripts/lib/yandaxi_phone.luau` | Phone opening, closing, and input |
| `scripts/lib/yandaxi_ui.luau` | Phone rendering and HUD prompts |
| `scripts/lib/yandaxi_places.luau` | Pickup and drop-off catalog |
| `docs/` | Static browser demo served by GitHub Pages |

Run game calls on the tick handler. The HUD handler reads the resulting state. Pay only once the passenger has left the vehicle. Retrying after a lost response can pay the fare twice. Yandaxi uses GPS slot 3 and leaves the player’s waypoint in slot 0.

## Tests and release builds

Run these offline checks from the repository root with Python 3.10+ and the [Luau CLI](https://github.com/luau-lang/luau/releases).

```sh
luau tests/ride.luau
luau tests/phone.luau
luau tests/live_check.luau
python tests/live_check.py
luau-analyze scripts tests tools/frames.luau
```

The Luau simulation covers boarding, exit, payment, failed spawns, timeouts and mission restrictions. The separate Python suite uses temporary fixtures and a mock process to test staging, report handling and ZIP contents. It substitutes a placeholder for the compiled plug-in. Neither suite launches the game. Run `python project/check.py --dispatch` to include both suites and the entry point check.

To build the Windows ZIP, use Python 3.10 or later, Zig 0.15.2, and the [VISE 0.9.0 developer SDK](https://github.com/letilav0/VISE/releases/tag/v0.9.0). Point `--vise-sdk` at the directory containing `vise.h`. Use `--zig` to specify the executable if it is outside your PATH.

```sh
python tools/release.py --vise-sdk <path-to-extracted-SDK>/include
python tests/installer.py dist/Yandaxi-0.5.0.zip
```

The build compiles the locale plug-in, verifies the public alert WAV, and writes the ZIP and its SHA-256 checksum to `dist/`. Update the image list in `tools/release.py` when adding UI textures. The ZIP contains the mod files and the locale plug-in. It excludes game and loader binaries, settings, personal data, and saves.

The build embeds the list of packaged game files in the Windows installer. With the game closed, run the installer test on Windows to check first install, updates and overlay settings in temporary folders.

Use a separate save to check sedans and two-seaters, stopping in a zone, cancellation, character changes, trips with the phone closed, a single payment per trip, and reopening receipts. Check a Russian Windows display language and at least one other display language. To validate native signatures, use `scripts/validate-luau-scripts.py --strict` from the VISE 0.5.0 source. Put the Yandaxi scripts in a test copy that contains the VISE libraries.

## Live boarding test on Windows

Run `python tests/live.py --source "<VODKA folder>"` with VISE installed, a local story save and the sibling `Game` folder. The runner opens a temporary VODKA copy with its own saves, script storage and Luau plug-in. It reuses a test-only shader cache under `%TEMP%\Yandaxi\test-cache`. Select **Player** on the title screen. If the copied save resumes in a mission, the default test waits for free roam. Use `--allow-mission` to test the ride modules in that copy even during a mission. The normal phone app blocks orders during missions.

The test spawns a sedan near the player, puts the driver inside and accepts an order. Both stops are within the stopping radius. The passenger must occupy a real seat for two seconds and leave before a single simulated payment and matching receipt. Ratings stay in memory. Driving, phone input, HUD rendering and real bank deposits need separate checks.

Use a fresh, empty staging directory outside the source. Linked files and junctions in the copied data are rejected. The scenario stages Game, Ride, Quality and the explicit GAME_PARTS list. Keep these modules independent of global VISE access and review new native names against the allowlist in `tests/live.luau`. Only the injected adapter may handle cash, including balance queries. Rerun both offline suites after adapter changes.

The runner prints the temporary folder and records the result in `scripts/.data/yandaxi_live.json` there. Exit codes are 0 for a verified pass, 1 for a failed scenario and 2 for no verdict or a setup error. Check `vise.log` and `runtime.log` if needed. The scenario fails after 120 seconds of ticks once the player is ready. The separate monitor retries unreadable or incomplete reports until exit or its deadline (`--timeout`, default 1200 seconds). It never kills the process. Close the test window normally before removing its temporary folder, which contains private save data. Keep these files local.

## Assets and demo

The repository includes the generated PNG and WAV files. To regenerate screens, install Chrome and Node.js, then run `npm install --no-save --package-lock=false playwright-core@1.66.0`.

- Run `node tools/export-screens.cjs --brand` and then `node tools/export-screens.cjs --brand --en` to rebuild the shared icon and branded screens from `tools/template.html`. Refresh the demo frames in both languages afterward.
- `node tools/export-screens.cjs --en` rebuilds the English phone textures. Edit `tools/screen-copy-en.cjs` for text shared with the Russian screen templates.
- `node tools/export-screens.cjs --boarding` rebuilds the Russian boarding screen and receipt. Use `--seats` to rebuild the Russian seat availability notices.
- `node tools/screenshots.cjs` runs `tools/frames.luau` and renders both ride classes for the web demo. Use `--en` to write the English frames to `docs/img/en/`.
- `node tools/catalog.cjs <Ober-lib-directory> <world_poi_catalog.hpp>` updates the stop catalog. Run `node tools/export-screens.cjs --routes` afterward to keep the catalog and shared place-name atlas in sync. The [third-party notices](THIRD_PARTY_NOTICES.md) list the source versions.
- `node tools/reactions.cjs` renders the Russian and English passenger notifications with Chrome and bundled PT Sans Bold. Run before `node tools/atlas.cjs`.
- `python tools/chime.py` creates the WAV used by the game and the website.
- `python -m http.server 8000 --bind 127.0.0.1 --directory docs` serves the demo [locally](http://127.0.0.1:8000/). GitHub Pages serves the `docs/` directory on `main`.

Only include assets you have permission to distribute. Keep the game client, third-party recordings, credentials, and local logs out of changes.
