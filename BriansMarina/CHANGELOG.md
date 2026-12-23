# Changelog

## 1.2.4

- Compatibility fixes with my other mods and VISE.
- Fixed the marina's phone app missing on larp-more-better and LarpCity when VISE is installed.
- With VISE 0.7.1 or newer, you no longer need to copy the phone icon into a `scripts` folder.
- Fixed Gloves or Stash Bags going missing from the wardrobe when the marina is installed.
- Fixed the marina sometimes not starting when Gloves or Stash Bags start first.
- Tested on Vodka 0.9.0, larp-more-better 0.8.1 and LarpCity v1.4-rc.2, together with Glove Compartment 2.0.2 and Too Much Baggage 2.0.2, ViceHook 0.31.0 and VISE 0.9.8.
- To update from 1.2, 1.2.2 or 1.2.3, close the game and replace `BriansMarina.dll`. Your boats stay. If you use Glove Compartment or Too Much Baggage, update them to 2.0.2 too.

## 1.2.3

- Fixed the marina's map icon, shop and phone app not appearing on larp-more-better.
- Tested on Vodka 0.9.0, larp-more-better 0.8.1 and LarpCity v1.4-rc.2, together with my other mods.
- To update from 1.2 or 1.2.2, close the game and replace `BriansMarina.dll`. Your boats stay.

## 1.2.2

- Updated Marina's phone initialization so its app can appear alongside Homestead's. Both apps opened in testing with Homestead 0.2.0-rc.23 on Vodka.
- Known issue: Homestead's icon can disappear while Marina is highlighted. It returns when Homestead is highlighted.

## 1.2

- Turn on **Native mods** in Vodka to use the marina. No ViceHook, VISE or NMVI needed.
- Your boats carry over from the previous version.
- The respray camera now checks for walls and other obstructions.

## 1.0.4

Players install ViceHook and VISE separately. Marina bundles NMVI 0.2.0 with VISE 0.7.1 add-on `.ztyp` handling. The guided installer checks dependencies and detects a conflicting standalone loader before making changes. NMVI's provider and configuration replacements are backed up for undo.

The author reported that Marina, NMVI, Glove Compartment and Too Much Baggage worked in game on ViceHook 0.13.0 and 0.14.0 with keyboard and mouse. VISE 0.7.1 is recommended. The new provider passed only offline checks on VISE 0.6.0. Marina and NMVI passed in-game tests on VISE 0.7.1 with ViceHook 0.14.0 and 0.14.2. Custom prop (`.ztyp`) loading remains untested in game. The installer recognizes official ViceHook 0.14.2, which passed offline import and installer checks.

## 1.0.3

Supports ViceHook 0.3.2 or newer. Marina uses the runtime pad-state API when available. The guided installer keeps existing ViceHook DLLs and prompts before replacing a conflicting root loader. The manual ZIP keeps the official 0.14.0 DLL in an optional folder. Bundles NMVI 0.1.1 (tag `build-1794606036.1`).

On ViceHook 0.14.0 with Xbox build 1794606036, a live run verified startup, the Marina shop and phone app, keyboard navigation, and recalling and storing a boat. Live checks remain open for ViceHook 0.3.2 and 0.13.0, buying and selling, and a second launch.

If the Marina 1.0.2 installer downgraded ViceHook, install Marina 1.0.3 first, then reinstall your preferred ViceHook version using its runtime-only instructions for VISE. Marina 1.0.3 keeps an existing 0.3.2 DLL, so it will not upgrade it by itself.

## 1.0.2

Adds Q/Tab navigation for shop tabs and paint color groups, Shift+Tab for previous, and Esc for preview cancellation. Includes the pinned VISE 0.6.0 bundle, ViceHook 0.3.2 runtime and NMVI drop-in.

## 1.0.1

Copy the release ZIP into Vodka and launch normally. Marina uses NMVI to generate its shop and phone screens at startup. The ZIP ships without generated Rockstar UI assets.

The duplicate registration warning and fallback notifications use the Brian's Marina name. Existing fleet and customization data use the same storage paths.

## 1.0.0

Register, repair, customize, store, sell and request your boats through the marina and phone. Version 1.0.0 uses BuckMe for sale payments and removes the duplicate sale amount notification.
