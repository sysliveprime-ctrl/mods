# Yandaxi Taxi — GTA 6 Taxi Driver Mod

<p align="center">
  <strong><a href="README.ru.md">Читать на русском</a></strong>
</p>

<p align="center">
  <img src="assets/readme/banner-en.jpg" width="100%" alt="Yandaxi Taxi — GTA VI story mode. You’re still on your way. Your passenger’s already there.">
</p>

<p align="center">
  <strong><a href="https://github.com/benzobak83/Yandaxi/releases/download/v0.5.0/Yandaxi-0.5.0.zip">Download for Windows</a></strong> ·
  <a href="#install-in-three-steps">Installation</a> ·
  <a href="https://benzobak83.github.io/Yandaxi/">Website</a> ·
  <a href="https://benzobak83.github.io/Yandaxi/demo/?lang=en">Browser demo</a> ·
  <a href="RELEASE.md">What’s new</a>
</p>

**Yandaxi Taxi** is a taxi driver mod for GTA VI story mode. Take fares on your in-game phone, drive your own car or motorcycle and earn tips for a smooth ride.

<p align="center">
  <strong>362</strong> stops &nbsp; · &nbsp; <strong>269</strong> models in the passenger catalog &nbsp; · &nbsp; Up to <strong>3×</strong> demand &nbsp; · &nbsp; Tips up to <strong>$100</strong>
</p>

## Your passenger can be waiting when you pull up

<img align="left" width="49%" src="assets/readme/pickup.gif" alt="A passenger walks up to the cab at 24/7 and gets in, seen from the driver’s seat at 1.56× speed">

**Yandaxi creates a dedicated passenger for each trip.** Nearby pedestrians go about their day, so dispatch won’t assign you a passerby stuck behind a fence or inside a building.

Once the street loads and there’s a clear walking route, your passenger can appear out of sight **up to 280 m before you arrive**. Turn the corner and you might spot them checking their phone or looking out for you.

<br clear="all">

You’ll meet more beachgoers along the coast and workers near warehouses. When it rains, passengers are more likely to hurry to your car.

## From offer to receipt on your in-game phone

Check the pickup distance and trip length before you accept. The receipt shows your fare after drop-off. Here’s a ride from **24/7 to Starlet Motel** with the app set to Russian.

<p align="center">
  <img width="32%" src="assets/readme/phone-offer.jpg" alt="Offer for $36, about 488 m to pickup and 1.8 km to the motel">
  <img width="32%" src="assets/readme/phone-trip.jpg" alt="After 1 minute and 32 seconds, 53 m remain to the drop-off">
  <img width="32%" src="assets/readme/phone-receipt.jpg" alt="Receipt for $36 with three stars and a passenger review">
</p>

> **The driver earned $36.** Ben gave the driver three stars and said the impact scared him. Open **Earnings** to revisit the receipts and reviews from your last 30 paid rides.

<p align="center">
  <img width="49%" src="assets/readme/offer.gif" alt="A new offer arrives in the phone app">
  <img width="49%" src="assets/readme/dropoff.gif" alt="The passenger gets out and the receipt appears">
</p>

## Drive with your phone put away

Tap **Go online** and put your phone away. New offers appear in the bottom right. You have **15 seconds** to accept with **Enter / A / ×** or skip with **Delete / X / □**.

![An offer for $38 with the phone closed, about 891 m to pickup and a 2.1 km trip](assets/readme/offer-hud.jpg)

A yellow prompt shows how far you are from pickup.

<p align="center">
  <img width="640" src="assets/readme/pickup-distance.jpg" alt="A yellow prompt shows 55 m to the pickup zone">
</p>

Once your passenger gets in, the GPS switches to their destination. After drop-off, the mini receipt and the next offer can appear together.

## Which fare will you take next?

- 📈 **Local demand.** Rain and rush hour can raise fares. The local multiplier applies automatically.
- ⏱ **Rush fares.** Stop at the destination in time and complete the ride for five stars and a chance at a larger tip.
- 🏍 **Cars and motorcycles.** A two-seater works too. You just need a free passenger seat.
- 💬 **Passenger reactions.** Riders greet you, react to impacts and may ask to get out after two serious crashes. Pull over safely to collect a partial fare.
- 🚶 **30 seconds to get back.** Once your passenger is on board, you can step out briefly. Get back behind the wheel of the same vehicle to keep the trip. The rush timer keeps running.

💡 **Have an idea to make Yandaxi even better? [Let us know!](https://github.com/benzobak83/Yandaxi/issues/new?template=feature_request.yml)**

## Install in three steps

**Requirements** · Windows x64, GTA VI 1.0.2.1, VODKA and [VISE 0.9.0 with Luau](https://github.com/letilav0/VISE/releases/tag/v0.9.0).

1. Close the game. [Download the Yandaxi ZIP](https://github.com/benzobak83/Yandaxi/releases/download/v0.5.0/Yandaxi-0.5.0.zip) and extract it to a new folder.
2. Run **Install.cmd**, choose **English** or **Русский**, then select **vodka.exe**. The installer copies the mod and enables the VISE overlay. It backs up `vise.ini` before changing it.
3. Start the game in free roam. Get behind the wheel, open **Yandaxi Taxi** on your phone and tap **Go online**.

**Make a separate save before your first trip.** Yandaxi pays your character in-game money.

[Release files and SHA-256](https://github.com/benzobak83/Yandaxi/releases/tag/v0.5.0) · [Settings and controls](INSTALL.txt)

## Driver’s guide

<details>
<summary><b>No Install.cmd in your ZIP? Install manually</b></summary>

For older releases, close the game and open the folder containing `vodka.exe`. VISE with Luau adds `vise_core.dll`, `vise.ini` and `plugins/vise-luau.asi`. In `vise.ini`, set `enable_overlay = true` under `[vise]`. Copy the extracted `scripts` and `plugins` folders next to `vodka.exe`, merging folders. Replace only Yandaxi Taxi files. Skip `scripts/media/yandaxi/order.wav` if you use a custom alert.

</details>

<details>
<summary><b>Your first fare and how to go offline</b></summary>

1. Pick a car or motorcycle with a free passenger seat. Finish active missions and lose any wanted level.
2. Select **Go online**. When the alert sounds, press **Enter / A / ×** within 15 seconds to accept.
3. Follow the GPS. Stop when prompted, leave the door clear and watch for the yellow arrow above your passenger.
4. Once they’re in, the GPS switches to the destination. Stop there and let them out to get paid. Search resumes after payment. To go offline, open Yandaxi Taxi and press **Enter / A / ×** on the receipt or **Delete / X / □** while searching.

To switch languages, run **Install.cmd** again and complete the installation. Without a saved preference, Yandaxi Taxi uses Russian on Russian-language Windows and English otherwise. The [browser demo](https://benzobak83.github.io/Yandaxi/demo/) shows an earlier version, follows your browser language and pauses the order timer.

</details>

<details>
<summary><b>Keyboard and controller shortcuts</b></summary>

| Action | Keyboard | Xbox | PlayStation |
|---|---|---|---|
| Go online, accept, confirm | Enter | A | × |
| Close or go back | Backspace | B | ○ |
| Skip, go offline or take another order | Delete | X | □ |
| Open Earnings or Profile from Home | Q / E | ← / → | ← / → |
| Browse receipts | Q / E | ← / → | ← / → |
| Open the career reset confirmation in Profile | ↓ | ↓ | ↓ |
| Open session settings from Profile | Q + E | ↑ | ↑ |
| Toggle the order sound in Profile | Enter | A | × |
| Cancel an accepted order | Delete twice | X twice | □ twice |

Arrows mean the D-pad. Release the button between presses. In the cancellation dialog, press Enter, A or × to continue driving.

</details>

<details>
<summary><b>Orders, ratings and custom alerts</b></summary>

- Searches take 2–10 seconds. You still get an offer if the game can’t calculate a route. A `~` marks an estimated pickup distance. Dispatch avoids the last four routes, including reverse trips.
- Your vehicle class and driver tier determine your fare class automatically. Trip length, rating and demand affect the fare.
- On ordinary trips, new damage, sustained skids, hard turns and driving over 120 km/h for three seconds can cost stars. Tips range from $1 to $10. On-time rush trips multiply any tip by 3–10.
- Earnings shows 30 recent paid trips. Switching characters or restarting the script clears that history. Your rating uses up to 100 recent scores across all characters.
- Replace `scripts/media/yandaxi/order.wav` with a 16-bit mono PCM WAV at 44.1 kHz to change the chime.

</details>

<details>
<summary><b>Missing icon, stuck passenger or missing payment?</b></summary>

- **No icon.** Reopen the phone and check for a free app slot. Check `scripts/yandaxi.luau` and the overlay setting. In `vise.log`, search for `[Yandaxi]`. The entry `tile registered` confirms the app requested a slot. If you see `grid full`, free up a slot.
- **No route after accepting a ride.** Check whether another taxi mod is using GPS slot 3.
- **No passenger.** Stay parked within 16 m of pickup. Leave the front passenger door clear. Turn the camera if the entire area is in view. Boarding and retries share 30 seconds from the first stop.
- **Payment unconfirmed.** Check BuckMe and cash. Yandaxi Taxi skips a second attempt to avoid paying twice.

</details>

<details>
<summary><b>Update or uninstall</b></summary>

Close the game. To update, run **Install.cmd** from the new extracted ZIP. It keeps your alert sound and rating. To uninstall, delete `plugins/yandaxi-locale.asi`, `plugins/yandaxi-locale.ini`, `scripts/yandaxi.luau`, the `scripts/lib/yandaxi_*.luau` files and `scripts/media/yandaxi/`. Keep `scripts/.data/yandaxi.json` to retain your rating. Money earned stays in your save.

</details>

[Report a bug](https://github.com/benzobak83/Yandaxi/issues/new?template=bug.yml) · [Changelog](CHANGELOG.md) · [Contributing](CONTRIBUTING.md) · [Press kit](https://benzobak83.github.io/Yandaxi/press/)

Thanks to [Armaku](https://github.com/armaku-mods/OberDriver) for Ober Driver and [letilav0](https://github.com/letilav0/VISE) for VISE. Yandaxi Taxi’s code and original assets use the [MIT License](LICENSE). See [third-party notices](THIRD_PARTY_NOTICES.md).

Yandaxi Taxi is an independent, unofficial mod with no affiliation with Rockstar Games, Take-Two Interactive or Yandex.
