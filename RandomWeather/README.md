# Random Weather (Lua, for Vodka)

Every few game hours the weather is replaced by one picked at random, out of 40 weather types and their winter,
spring, summer and autumn looks. A Lua mod for ViceMenu; the same files work on Windows and Linux.

Needs `ViceHook.dll` and `ViceMenu.asi`, 0.12.0 or newer: https://github.com/0x000NULL/vicehook/releases

## Install

1. Close the game.
2. Unzip into the `mods` folder that holds `ViceMenu.asi`, so that you get `mods/scripts/randomweather/main.lua`.
   For Vodka that is the `mods` folder beside `vodka.exe`.
3. Start the game.

## Use

ViceMenu > Lua mods > Random Weather:

- Actions: **Change the weather now**, **Weather forecast** (now, next and when), **Hold or release the weather**.
  Highlight one and press Home to give it a key.
- Settings: how often (1 to 12 game hours, varied or exact), the mix (anything, balanced, mostly fair, stormy),
  natural or wild flow, seasonal looks, how long the change takes, whether fog favours the morning and thunder the
  afternoon, wind that follows the weather, and a storm warning about a game hour ahead.

A change waits while a cutscene plays or the screen is black. Outside cutscenes the mod can replace a mission's
scripted weather.

## State

The choosing is the same as in the PengVIn version, which has run in the game. This Lua version passes its test
against a stub game, with every native's arguments checked against ViceHook 0.13's own table, but it has **not yet
been tried in the game**. Test: `lua tests/test.lua` from the `vodka` folder of the repository.

To remove it, delete the `randomweather` folder. MIT licence.
