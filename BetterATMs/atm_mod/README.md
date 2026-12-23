# Better ATMs

![Better ATMs](docs/images/thumbnail.jpg)

A faster ATM screen for GTA VI. Pick a digit, count the exact amount up or down,
and see what you will have left before you confirm.

| Before | After |
| --- | --- |
| ![Before](docs/images/before.jpg) | ![After](docs/images/after.jpg) |

## Features

- **Exact amounts, quickly:** change the amount by 1, 10, 100, 1K, 10K or 100K.
- **See what is left:** your remaining balance or cash updates as you change the amount.
- **Deposit it all:** deposits start at the most you can deposit.
- **Your transactions:** the game's own list, with its names and pictures.
- **Feels original:** the game's own prompt, walk-up, animation and sounds, on the ATM's own screen.
- **Switch any time:** Page Down brings the original ATM back.

## Requirements

- GTA VI build **1.0.2.1** on PC. On another build the plugin does nothing.
- [**VISE**](https://github.com/letilav0/VISE/releases/latest) **0.9.7 or newer**, with its Luau scripts.
- **ViceHook is not required.**

Tested on Windows with VODKA and VISE 0.9.7. Other runners that VISE supports may
work but have not been tested. The game, the runner and VISE are not included.

## Install

1. Install VISE 0.9.7 or newer and start the game once to check that it works.
2. Close the game and back up your save.
3. Extract the zip into the folder with `vodka.exe` (other runners: the one with
   `vise_core.dll`). You should now have `packages/atm_mod/vise.mod.json` there.
4. Start the game and use any ATM.

Do not put it in the `mods` folder: that one is not for VISE mods.

It worked if `vise.log` has the lines `atm-mod: ready` and `ATM: custom ATM script loaded`.

**Update:** close the game, delete `packages/atm_mod` and extract the new version. If you
had 1.0.0, you can also delete its files: `plugins/atm-mod.asi`, `scripts/atm_mod.luau`,
all `scripts/lib/atm_*.luau` files and the `Better ATMs` folder.

**Turn off:** move the `atm_mod` folder to `packages/.disabled`.

**Uninstall:** close the game and delete `packages/atm_mod`.

## Controls

| | Controller | Keyboard |
| --- | --- | --- |
| Move / change the amount | D-pad | Arrow keys |
| Previous / next digit | LB / RB | Q / E |
| Select | A | Enter |
| Back | B | Backspace |
| Better ATMs on / off | - | Page Down |

## Known issues

- After about 8 seconds at the ATM the character plays the leaving animation early, behind
  the screen. The screen stays open and works.
- A kind of ATM the mod does not know yet shows the original screen the first time you use it.
- The buttons and messages are in English only.

## Build it yourself

Needs Visual Studio with C++ and the VISE source. The Visual Studio path is in `build.cmd`.

```
build.cmd <VISE source folder> out
python package.py out
```

`build.cmd` also runs the plugin's tests; `package.py` makes the package folder and puts
the zip in `dist`. While working on it, the scripts can also lie loose in `scripts`. The `.luau`
files in `tests` run in the game: put one in `scripts` and read the result in `vise.log`.

## License

[MIT](LICENSE) for the code. Unofficial fan project, not affiliated with or endorsed by
Rockstar Games or Take-Two Interactive.
