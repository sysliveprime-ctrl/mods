<div align="center">

# Leonida Motels

This mod makes 13 motel rooms at four motels rentable. Most of them are locked, boarded up or only used in a mission, so the mod unlocks the doors, adds a rent prompt to each room and gets the bed and wardrobe inside working.

[**Download**](https://github.com/sjackp/leonida-motels/releases/latest) · [Install](#install) · [Changelog](CHANGELOG.md) · [Report a problem](#report-a-problem) · [Discord](https://discord.gg/uFNfZY4MCX) · [Fluxer](https://fluxer.gg/YsZkVK3l)

</div>

<!-- photos -->
![The Starlet Motel sign at dusk](images/starlet-dusk.jpg)
<!-- /photos -->

## What this mod does
- **Adds paid rooms.** Each door gets a **Rent Room** prompt with a price. The money comes out of your pocket cash, or out of BuckMe if you’re not carrying enough.
- **Restores the Starlet Motel.** It removes the boards, turns the outside lights back on, cleans up the reception and opens 8 rooms.
- **Unlocks the 3 Sweetbay Inn rooms from the Halifax mission.** Normally you can only get into them during that mission.
- **Opens a room at the Big Day Motel and one at the Easy Inn.**
- **Uses the game’s own sleep scene.** You lie down, pick a wake-up time, the clock moves forward and your character wakes up rested.
- **Uses the game’s own wardrobe.** You get the same menu and clothes as at a safehouse.
- **Locks the room after 24 game hours,** but only once you’ve left it. Closing the game also ends your stay.
- **Adds a map icon for each motel.**

## What you need

GTA VI Xbox 1.0.2.1 (build `1794606036`) on Windows, and a launcher that loads native `.dll` mods.

You don’t need ViceHook or VISE.

## Install

1. In Vodka, turn on **Native mods**, then click **Open folder** next to **Mods folder**.
2. Close the game if it’s running.
3. Unzip the download and copy `Motels.dll` into that folder.
4. Start the game and load your save.

## Pick a motel

Each motel has a **Motel** icon on the map.

| Motel | Rooms | Price |
| --- | --- | --- |
| Easy Inn | one room | $60 |
| Starlet Motel | 03, 05, 06, 07, 09, 11, 13, 14 | $95 |
| Big Day Motel | 105 | $140 |
| Sweetbay Inn | 105, 111, 115 | $350 |

<!-- photos -->
![The four motels by day: Starlet Motel, Sweetbay Inn, Easy Inn and Big Day Motel](images/grid-day.jpg)
<!-- /photos -->

## Stay the night

**Rent.** Walk up to a room’s door and choose **Rent Room**. The prompt shows the price. You pay with your pocket cash. If you’re not carrying enough, the whole price comes out of BuckMe instead.

**Sleep.** Lie down on the bed, choose **Sleep** and pick when to wake up.

**Change clothes.** Every room has a working wardrobe.

The room is yours for 24 game hours. When your time is up, it locks after you’ve stepped out and moved away from the door, so you’re never locked in. Closing the game ends your stay.

<!-- photos -->
![Rooms at the Sweetbay Inn and the Starlet Motel](images/grid-rooms.jpg)
<!-- /photos -->

## Room 06 at the Starlet

If room 06 is still your safehouse, it stays yours and isn’t for rent. Want it back as a safehouse? Add [Checking Out](https://github.com/sjackp/checking-out). The two mods work together.

## Settings

The first launch creates `Motels.ini` in your mods folder. Open it in Notepad. Changes apply a couple of seconds after you save the file, even while you’re playing. To get the defaults back, delete the file and restart the game.

| Setting | Default | What it does |
| --- | --- | --- |
| `Gellhorn` | `60` | Price at the Easy Inn, from 0 to 10000. `0` is free |
| `Starlet` | `95` | Price at the Starlet Motel |
| `BigDay` | `140` | Price at the Big Day Motel |
| `Capri` | `350` | Price at the Sweetbay Inn |
| `Hours` | `24` | Game hours before your room locks, from 1 to 720. `0` means never |
| `Together` | `0` | `1` lets Jason and Lucia share the bed |
| `Icons` | `1` | `0` hides the motel icons on the map |
| `Restore` | `1` | `0` leaves the Starlet boarded up |

Want Jason and Lucia to share the bed? Set `Together=1` in `Motels.ini`. Both of them need to be in the room.

## Known issues

- The Sweetbay Inn rooms are dark at night.
- Showers don’t work.
- TVs don’t work.
- You may see some clipping.
- Kerosene’s Wardrobe Anywhere won’t open while you’re inside a motel room. It works everywhere else.

## If something is wrong

- **There are no motel icons or prompts.** Look for `Motels.log` in your mods folder. No log means the launcher didn’t load the mod, so check that **Native mods** is on.
- **Your room is locked after a restart.** Closing the game ends your stay. Rent the room again.
- **You can’t rent room 06 at the Starlet.** It’s your safehouse in that save, or you have Checking Out installed.

## Remove it

Close the game and delete `Motels.dll`, `Motels.ini` and `Motels.log` from your mods folder.

## Tested on

I tested it on Vodka 0.9.0, larp-more-better 0.8.1 and LarpCity v1.4-rc.2. Other launchers haven’t been tested. If you try one, tell us how it goes.

## Report a problem

Post in **#feedback** on [Discord](https://discord.gg/uFNfZY4MCX) or [Fluxer](https://fluxer.gg/YsZkVK3l). Say which room you were in, who you were playing and what happened, and attach `Motels.log` from your mods folder.

## More photos

<!-- photos -->
![The four motels at night](images/grid-night.jpg)

| Outside | Inside |
| --- | --- |
| ![Sweetbay Inn at dusk](images/sweetbay-inn-dusk.jpg) | ![A room at the Sweetbay Inn](images/sweetbay-inn-room.jpg) |
| ![Big Day Motel at dusk](images/big-day-dusk.jpg) | ![Room 105 at the Big Day Motel](images/big-day-room.jpg) |
| ![Easy Inn at dusk](images/easy-inn-dusk.jpg) | ![The room at the Easy Inn](images/easy-inn-room.jpg) |
| ![The Starlet Motel at dusk](images/starlet-dusk.jpg) | ![A room at the Starlet Motel](images/starlet-room.jpg) |
<!-- /photos -->

## Source code

The source isn't public. If you're a modder and want to use something from this mod, ask me on Discord (https://discord.gg/uFNfZY4MCX). I'm usually happy to help if you credit and link the mod.

## Credits

Includes adapted [ViceHook](https://github.com/0x000NULL/vicehook) code by Ethan Aldrich, [MinHook](https://github.com/TsudaKageyu/minhook) by Tsuda Kageyu, and native declarations based on the GTA VI NativeDB. Their licenses are in the `licenses` folder. This is an independent mod with no affiliation with Rockstar Games.
