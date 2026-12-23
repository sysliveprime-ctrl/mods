# Prone Restored

Go prone in GTA VI, crawl, aim, shoot and reload while lying down.

The game has prone animations and prone aim data, but the devs left them unused. This mod restores them. Getting down, crawling, getting up, aiming, aiming around you, and the reloads all use the game's own animations, with some tweaks I've done to improve them. It's not perfect yet, but it's getting there.

**Warning:** ADS, weapons with scopes, and first-person shooting are currently broken while prone. A fix is planned, avoid them while prone until then.

## What it does

- Hold **Crouch** to go prone.
- The game's own Rest (hold crouch while standing still) is not available while this is on. The Rest function will be brought back in future updates.
- While prone, **Crouch** and **Jump** get you up. Pressing **Crouch** makes you crouch, **Jump** gets you up standing.
- You can go prone and get up while moving too. The animation depends on how fast you're going: standing still, walking and running each have their own animation to get down, and lying still, crawling and fast crawling each have their own animation to get up.
- Crawl with the normal movement keys.
- Aim, shoot, and reload while prone.
- Optional: You can switch the aim style for pistols between two handed and one handed, it looks good behind low cover. Off by default in the **INI**.

## Requirements

- GTA VI, Xbox build **1.0.2.1**, running through **vodka** (tested with 0.9.0)
- **VISE (0.9.8 or Latest)** installed in vodka

On any other game build the mod switches itself off and says so in `ProneRestored.log`.
Other launchers aren't tested and may crash. 

## Install

Copy `ProneRestored.asi` into vodka's `plugins` folder (for example `D:\Vodka\plugins`) and start the game.
The mod creates `ProneRestored.ini` next to itself on first launch, or when missing.

To uninstall, delete `ProneRestored.asi`, `ProneRestored.ini`, `ProneRestored.ini.bak` (if there is one) and `ProneRestored.log` from the `plugins` folder.

## Settings

`ProneRestored.ini` in the `plugins` folder. Changes are read when the game starts.

The file explains each setting with its type and default value. If you delete it, the mod writes a fresh one with the defaults. When you update the mod, it brings your ini up to date by itself: new settings show up with their defaults, your own values are kept, and the old file is saved as `ProneRestored.ini.bak`.

**[Controls]**
- `HoldCrouch` (0 or 1, default 1): holding the game's crouch button or key goes prone. With 0 the mod does nothing: holding crouch rests as in the game and there is no prone.

**[Experimental]**
- `HandgunStyle` (default empty): a key that switches the prone aim style for pistols between two handed and one handed. Empty turns the switch off, and pistols always aim two handed.

A key can be a letter or digit (`Z`), `F1` to `F24`, `Numpad0` to `Numpad9`, `NumpadPlus`, `NumpadMinus`, `NumpadStar`, `NumpadSlash`, `NumpadDot`, or a Windows key code like `0x5A` for any other key (see Microsoft's [virtual-key code list](https://learn.microsoft.com/en-us/windows/win32/inputdev/virtual-key-codes)). Case doesn't matter.

**[Advanced]**
- `GetDownStillSpeed`, `GetDownWalkingSpeed`, `GetDownRunningSpeed` (0.5 to 1.5, default 0.8): animation speed of getting down from standing still, walking and running. 1.0 is the game's own speed.
- `GetUpStillSpeed`, `GetUpWalkingSpeed`, `GetUpRunningSpeed` (0.5 to 1.5, default 0.8): the same for getting up from lying still, crawling and fast crawling.
- `WalkTransitionAbove` (m/s, default 0.4): above this speed, getting down plays the walking animation instead of the standing one.
- `RunTransitionAbove` (m/s, default 3.0): above this speed, getting down plays the running animation.
- `ShotDelay` (ms, 0 to 1000, default 150): when you fire without aiming while prone, how long to wait after the gun is up before the shot. Lower fires sooner, but may show a standing pose for a moment.

Values outside a setting's range are clamped to it.

**[Debug]**
- `Detailed` (0 or 1, default 0): set to 1 to log every get-down, get-up and prone aim to `ProneRestored.log`. Useful when reporting a bug.

## Known issues

- ADS, weapons with scopes, and first person are currently broken while prone. A fix is planned, avoid them while prone until then.
- Jump may sometimes stop responding. Going prone and pressing Jump to get up fixes it.
- Every now and then aiming with a handgun may flash a different pose.
- Some small hitches in the animations, will be worked on in future updates.
- Getting up while crawling can still "slide" a little.
- The body doesn't follow the slope of the ground while prone, so on hills parts of the player float or sink. Update planned.
- With a mouse, a quick shot without aiming is sent as a real left click once the gun is up. On a controller it's a short right-trigger press on a small virtual controller instead, so the game stays on the controller.

## Log

`ProneRestored.log` in the `plugins` folder, new each time the game starts. If something goes wrong, include it when you report the issue.

## Building from source

The source is `src/ProneRestored.cpp`, one file, built with MinGW-w64 against the VISE SDK:

```sh
x86_64-w64-mingw32-g++ -std=c++20 -O2 -shared -Wall -Wextra -static -s -I <vise>/sdk/include src/ProneRestored.cpp -o ProneRestored.asi
```

## How it works

The full write-up is coming; see [`docs/RESEARCH.md`](docs/RESEARCH.md).

## Contributing

Bug reports, fixes and improvements are welcome as issues and pull requests at https://github.com/ItsReaperGirl/ProneRestored-VI.

## License

Prone Restored is free software under the **GNU General Public License v3.0** (see `LICENSE`). You may use, change and share it. If you release a changed version, it must stay under GPL-3.0, its source must be published, and the credit to the original author must be kept.

## Credits

- [ItsReaperGirl](https://github.com/ItsReaperGirl): the mod
- VISE by letilav0 (MIT License): the plugin system the mod runs on. Its license is in `THIRD_PARTY_NOTICES.txt`.
- vodka: running the game on PC
