# Changelog

## [2.7.0] - 2026-12-23
- **Real Miami Signs v1.9.0:** the Brightline, real banks and gas stations (TD Bank, Chase, Truist, Exxon, Shell, Gulf, Mobil), the Kaseya Center and its Nike store, hotels and stores with real raised logos, real firms on trucks and planes, real city signs, Wendy's, Nathan's Famous, 7-Eleven, Checkers, 133 more road signs with real route numbers, more Florida plates, and signs that keep their real names from far away.
- **Real Brands VI v1.8.3:** this season's Miami Heat jerseys, the official Marlins Retrowave jersey, 415 real item and shop names, and real 3D badges on 31 cars, now with Toyota and Volkswagen.
- **Real South Florida v1.10.1:** 48 real city logos when you enter a district, and store, bank, gas and railroad names on the map that match the new signs.
- **Real Apps VI v1.5.2:** new phone icon, repaired wallpapers and Cash App background.

## [2.6.0] - 2026-12-22
- **Real Miami Signs v1.8.0:** Pollo Tropical restaurants, real gas stations, banks and stores, road signs that fit, 76 more police decals, and billboards that keep their real ads from far away.
- **Real Brands VI v1.7.0:** full vehicle names on the map, Desert Eagle .50 AE and 22 more real gun names, 37 corrected names.
- **Real South Florida v1.9.0:** gas station names on the map match their signs.
- Real Apps VI stays at v1.5.0.

## [2.5.0] - 2026-12-22
- **Real South Florida v1.8.0:** 176 real stores on the map.
- **Real Miami Signs v1.7.0:** 18 Florida plates, 42 highway billboards and signs, 60 more police and civic car decals, Florida's Turnpike emblem, 7-Eleven sign fix.
- **Real Brands VI v1.6.0:** 15 clothing textures.
- Real Apps VI stays at v1.5.0.

## [2.4.0] - 2026-12-22
- Real Miami Signs v1.6.0 with 1,879 road signs.

## [2.3.0] - 2026-12-22
- **Fix: crash while loading.** Real Miami Radio, added in v2.2.0, is now off by default. Installing this version turns off the old copy and keeps your music files. `Install.bat -IncludeRadio` installs it anyway.
- **Real Miami Signs v1.5.0:** 859 highway and street sign models with real names and route numbers, 61 real police car decals, SunPass on toll signs.
- **Real South Florida v1.6.0:** real logo pins for E11EVEN, Club Space, Kaseya Center and Hard Rock Stadium.
- **Real Brands VI v1.5.2:** the radio change above.
- Real Apps VI stays at v1.5.0.

## [2.2.0] - 2026-12-22
- **Wave 2 Mega-Update — Now a 5-Mod Suite (`673 / 1,024` Native Labels in 10 Languages + `265` Native `.dgtex` Overrides + 5 Native Miami Radio Stations!):**
  - **NEW 5th Bundled Mod — Real Miami Radio (`v1.0.0`):** Adds **Power 96 (96.5 FM)**, **Y100 Miami (100.7 FM)**, **99 JAMZ (99.1 FM)**, **El Zol 106.7 FM**, and **Miami Vice 80s FM (88.4 FM)** right onto GTA VI's native radio wheel with official station tiles, built-in FM station-ID bumpers, and drop-in user `.wav` music folders (`Sync-Radio-Tracks.bat`)!
  - **Real South Florida `v1.5.0` & Real Apps VI `v1.5.0`:** Auto **10-Language Localization** via `LOCALIZATION::GET_CURRENT_LANGUAGE` (EN / FR / ES / DE / PT / IT / PL / RU / JA / KO / ZH-CN / ZH-TW).
  - **Real Miami Signs `v1.4.0` (`98` `.dgtex`):** Adds **Monroe County Sheriff** patrol door star, **Fort Lauderdale PD** uniform, **Broward County Sheriff** official shield, **Clewiston/Hendry PD** patch, **Miami PD** bumper sticker, **FL Design District** & **FL Rail Safety** plates, **Chevron & Shell** fuel tankers, **Miami Heat** bumper sticker, and real official **SunPass** logo upgrade!
  - **Real Brands VI `v1.5.0` (`282` Labels + `109` `.dgtex`):** Adds **+40 verified real car models** (*F-150 Raptor, Bronco, 718 Cayman, Civic Type R FK8, Impreza WRX, Wrangler, Suburban, Range Rover, Unmarked Crown Victoria, etc.*) AND **10 Wave 2 Miami sports jerseys & tees** (**Miami Marlins, Miami Dolphins, Miami Heat, Inter Miami CF #10 Messi, University of Miami Hurricanes, Harley-Davidson Miami FL, Instagram tee**) — keeping sports apparel strictly in athletic/sports contexts!

## [2.1.0] - 2026-12-21
- **Zero-Overflow Dual-Store Text Engine (`1,024` + `512` = `1,536` Global Slots) + `245` Native `.dgtex` Overrides (`0` `picture_bind` Slots Used!):**
  - **Solved Both VISE 0.9.5 Slot Caps Permanently:**
    - All 3 Luau text mods (`Real-South-Florida v1.4.0`, `Real-Brands-VI v1.4.0`, `Real-Apps-VI v1.4.0`) now route through VISE's independent **`VISE::_SET_TEXT_LABEL`** store (with seamless fallback to `vise.gameui.text_override`), and `Install.ps1` automatically configures `vise.ini` to `text_label_max_overrides = 1024` + `text_label_store_kib = 1024`!
    - **Unlocks EVERY SINGLE LABEL Simultaneously (`628 / 1,024` native slots, `0 / 512` `gameui` slots used!):** All **312** South Florida places/parks/roads (incl. all 10 extra Miami streets!), all **237** car makes (119 HUD+shop hashes) + 46 iconic car models + 55 firearms, and all **79** phone app labels — leaving **100% of `vise.gameui.text_override`** completely free for `Homestead`, `ExtendedShops`, `VICEHUSTLING`, `bhm`, and `Leonida Exchange`!
    - Converted all **10 custom Miami map blips** (`mods\textures\real-south-florida\blips\`) and all **48 phone visuals** (`mods\textures\real-apps\{icons,inapp,wallpapers}\`) from `picture_bind` (which had a 16-slot global cap) to native **`.dgtex`** overrides in `ttdb_ui.ttpf` (**`245` total `.dgtex` overrides**, ~74 MiB out of `vise-textures.asi`'s 1,024 MiB budget, **`0 / 16` `picture_bind` slots used**, zero `out_of_memory` errors!).

## [2.0.0] - 2026-12-21
- **Real Florida Overhaul v2.0.0 — Massive Zero-Text-Slot Immersion Mega-Update (187 Total `.dgtex` Overrides + 10 Custom Map Blips + 100% Phone Home Screen & Miami Wallpapers + Wearable Miami Sports Jerseys!):**
  - **Real South Florida `v1.3.0`:** Adds **10 custom real-world map & radar blips** via `picture_bind` — **E11EVEN** *(neon `11`)*, **Club Space** *(replacing The Vault's `V`)*, **MIA Airport**, **Kaseya Center / Miami Heat**, **Hard Rock Stadium**, **Jackson Memorial Hospital**, **Homestead-Miami / Sebring Speedway**, plus **Naples Police** & **Miami Firearms** avatars!
  - **Real Miami Signs `v1.3.0` (`88` `.dgtex`):** Adds **Miami Police Cruiser Dashboard MDT**, **Jackson Memorial Hospital** ambulance decal, **Miami-Dade Police** uniform/patch, **Miami Beach Police**, **Florida LE Accreditation**, **Monroe County Sheriff**, **Collier & Monroe County Fire Rescue**, **complete Miami-Dade Metrorail** EASY Card posters & Heat/Dolphins/Flanigan's/Publix transit ad strip, **Miami Beach Marina**, **Bayside Marketplace** flags, **E11EVEN Valet**, and **Georgia / loose FL / FHP** plates!
  - **Real Apps VI `v1.3.0` (`18` apps / `36` icons + `4` in-app + `8` wallpapers):** Finishes the last 2 stock home icons (**Phone** & **Settings** = 100% unified home screen), adds **Cash App**, **Coinbase**, and **AAA Roadside** in-app branding, plus **Miami Vice Sunset & Brickell Neon Skyline** phone wallpapers!
  - **Real Brands VI `v1.3.0` (`99` `.dgtex`):** Adds the **Chevrolet Tachometer Gauge Cluster**, **8 real firearm ammo boxes** (**Remington, Federal, Winchester, Hornady, CCI, Miami FL Case**), AND **8 wearable Miami Heat / Miami Dolphins jerseys, Florida tees & Rolex Daytona watch dial** worn by both Jason/Lucia and Miami NPCs!
  - **Still uses just `505 / 512` global VISE text slots (`0` extra text slots consumed!).**

## [1.6.0] - 2026-12-21
- **NEW Real 3D Car Grill, Hood & Trunk Badges Add-On (`+82` original `.dgtex` emblem overrides — `151` total `.dgtex` textures in the Overhaul!):**
  - Updated bundled **Real Brands VI** to **`v1.2.0`** adding **82 physical 3D vehicle manufacturer badges** across **18 real-world brands** (**Ford, Dodge/Ram, Chevrolet, Corvette, Cadillac, Lamborghini, Porsche, Mitsubishi, Buick, Ferrari, Honda, BMW & BMW M, Toyota, Land Rover, Audi R8, Jaguar, Kawasaki, Ducati, Hummer**) — zero VISE text slots used, cleanly modular by brand inside `mods\textures\real-brands\badges\`.

## [1.5.0] - 2026-12-21
- **Unlocked 46 Iconic Real Car Models Simultaneously!**
  - Updated bundled **Real Brands VI** to **`v1.1.0`** with **`Config.compact_hud_only = true`** + **`car_models_iconic = true`** ON by default (**149** slots: all 45 car makes + **46 real car models** like *Camry, Charger, Mustang GT, Corvette C8, Urus, Escalade ESV, 911, G-Class, AMG E63, Model S, Huracan, SF90 Stradale, Civic, Ram 1500, Wrangler/Explorer* + 10 firearm brands + 31 core firearms!).
  - Updated bundled **Real Apps VI** to **`v1.2.1`** with **`Config.compact_labels = true`** (**54** core app title slots + all **32** crisp icons), keeping the entire 4-mod suite cleanly under VISE's 512 global text cap (**`505 / 512`**, or **`509 / 512`** with `drug_phone`)!

## [1.4.0] - 2026-12-21
- Updated bundled **Real Apps VI** from `v1.1.1` → **`v1.2.0`** (**Complete Phone Home Screen Expansion — now 16 apps, 32 crisp `128x128` & `64x64` icons, and 79 verified text labels!**):
  - Adds **The Weather Channel** *(Weather)*, **Miami Herald** *(News / Weazel News)*, **Google Maps** *(Map)*, **Photos** *(Gallery)*, **Pro Camera** *(Camera)*, **Apple Fitness** *(Fitness)*, **Tinder** *(Dating)*, **Coinbase** *(DacityCoin)*, **Zillow** *(Vice City Real Estate)*, **AAA Roadside** *(Scooter Bros)*, and **iOS Reminders** *(Reminders)*.
  - Entire 4-mod suite uses **`497 / 512`** global VISE text slots (`501 / 512` with `drug_phone`), leaving safe headroom with zero overflows.

## [1.3.0] - 2026-12-21
- Updated bundled **Real South Florida** to **`v1.2.0`** (+20 iconic Miami Parks, Museums, Hospitals, Raceways & Pro Teams — **Bayfront Park, Bayside Marketplace, South Pointe Park, Wynwood Walls, loanDepot park, Homestead-Miami Speedway, Sebring International Raceway, Perez Art Museum Miami, Adrienne Arsht Center, Government Center, Zoo Miami, Jackson Memorial Hospital, Bahia Honda State Park, Miami Heat / Dolphins / Marlins** — 154 places & roads / 302 hashes).
- Updated bundled **Real Brands VI** to **`v1.0.1`** (Compact HUD Slot Optimization saving 74 VISE slots — entire 4-mod Overhaul uses just **`478 / 512`** global slots with 34 slots free!).

## [1.2.0] - 2026-12-21
- Updated bundled **Real South Florida** from `v1.0.2` → **`v1.1.0`** (**+28 iconic Miami Streets, Causeways & Highways**, 134 places & roads / 254 verified hashes — `Ocean Drive`, `Collins Ave`, `Biscayne Blvd`, `Brickell Ave`, `Calle Ocho`, `MacArthur / Julia Tuttle / Rickenbacker / Venetian Causeways`, `Seven Mile Bridge`, `I-95`, `I-395`, `I-195`, `Florida's Turnpike`, `Overseas Hwy (US-1)`, `Palmetto Expy`, `Dolphin Expy`, plus 10 opt-in extra streets).

## [1.1.0] - 2026-12-21
- Updated bundled **Real Miami Signs** from `v1.1.1` → **`v1.2.0`** (**+33 new `.dgtex` overrides — 69 total!**):
  - **15 live Florida license plates** (`MYFLORIDA.COM / SUNSHINE STATE`, Miami Heat, Miami Dolphins, Miami Marlins, University of Miami, Inter Miami CF, FHP, Everglades, Miami Beach, City/County/State)
  - **Miami-Dade Metrorail** interior signage & full route map
  - **Flanigan's**, **Dunkin'**, **Walgreens**, **Chick-fil-A**, **McDonald's**, **Uber Eats**, **Homestead-Miami Speedway**, **Sebring Raceway**, plus **6 Miami street bus-stop ads** (Miami Heat, Miami Dolphins, Inter Miami CF, Wawa, Dunkin', CVS).

## [1.0.0] - 2026-12-21
- Initial All-in-One **Real Florida Overhaul** bundle combining the complete **Real Miami Suite** into a single one-click VISE 0.9.5+ installer:
  - **Real South Florida `v1.0.2`** (106 real Miami & South Florida locations / 226 verified hashes, incl. MIA & Sawgrass Mills)
  - **Real Miami Signs `v1.1.1`** (36 original `.dgtex` 3D world signage overrides across 6 modular folders)
  - **Real Apps VI `v1.1.1`** (60 phone labels + 10 full-size circular home/small icons: Uber, Cash App, WhatsApp, Instagram, ChatGPT)
  - **Real Brands VI `v1.0.0`** (190 crash-free vehicle & firearm brand hashes + opt-in iconic car models)
- Automatic VODKA `data\ttdb` junction setup and legacy ASI conflict check.
