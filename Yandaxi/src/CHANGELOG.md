# Changelog

## 0.5.0 · Driver Career

- **Career.** Comfort+ unlocks after 50 fully paid trips with a rating above 3.00. Business requires 100 trips and a rating above 3.50.
- **Daily bonus.** Earn $1,000 for 20 fully paid trips within 24 in-game hours. The clock starts when you accept the first order.
- **Vehicles.** 160 models across four classes. Your car and driver tier determine the fare.
- **City** shows shift totals and bonus progress. **Profile** shows your rating, trip count and tier requirements.
- **Orders.** High demand is highlighted in purple. The payout appears after drop-off.
- **Passengers.** 269 potential models, fewer repeats and new warnings above the minimap.
- **Fixes.** Improved boarding in sports cars. Fares go to your wallet when BuckMe is empty [#3](https://github.com/benzobak83/Yandaxi/issues/3).

## 0.5.0-career.9 · Local City and Profile update

- City shows the current fare class, daily bonus progress and shift totals. Profile shows the driver tier, total trips, rating and the conditions to unlock or keep a tier.
- Profile now has one sound toggle. Removed manual playback and renamed the reset action to “Restart career”. The confirmation and three-second hold remain.

## 0.5.0-career.8 · Local fare update

- Vehicle class and driver level set the fare tier. Damage and dirt leave it unchanged. Removed maintenance tips and fare changes after repairs. Disabled vehicles still cannot take orders, and passengers still react to crashes.

## 0.5.0-career.7 · Local sports car fix

- Fixed a false “no free seats” warning when a listed sports car reports extra seats and the free front seat requires direct entry. The passenger must still reach the door while the car is stopped.

## 0.5.0-career.6 · Local notification fix

- Added a white margin around the five top-right notification and mini-receipt icons to prevent dark seams when the HUD scales.

## 0.5.0-career.5 · Local driver career build

- Added 160 vehicle classifications. All 46 sports models have a Business base class even with only a front passenger seat. Damage affects future quotes. Dirt has no penalty.
- City shows the car, next fare class, driver progress and daily bonus. Comfort+ and Business now require 50 and 100 paid trips with the existing rating requirements. Existing profiles keep their trips and ratings.
- The first accepted order starts a 24-hour game clock. The twentieth full paid trip includes a single $1,000 bonus. Cancelling and going offline preserve progress.
- Both offer cards highlight high demand in purple. Top-right directions, passenger reactions, receipts and career notices share one slot.

## 0.5.0-passenger.1 · Local passenger HUD

- Replaced dialogue captions with three-second passenger reactions above the minimap in English and Russian. Warnings remain visible if speech is unavailable. Greetings and farewells use voice only.
- Passengers can react once to sustained hard braking and thank the driver earlier on a smooth approach. Both use existing ambient speech. Scoring and payouts are unchanged.

## 0.5.0-career.4 · Local driver career build

- Pickup location and time of day now influence who gets in. Expect more office workers near banks and more sportswear at the gym. Passengers are drawn randomly from 269 candidate models, subject to outfit availability.
- Yandaxi avoids the last 20 passengers when enough alternatives are available. Cancelled pickups do not count.

## 0.5.0-career.3 · Local driver career build

- Fares go to your wallet when BuckMe is empty, even if the balance reaches zero during the trip. This fixes missing payments on VISE 0.9.5 (#3).

## 0.5.0-career.2 · Local driver career build

- Rush orders can be accepted or skipped. The deadline stays with the order.

## 0.5.0-career.1 · Local driver career build

- Follow the assigned passenger beyond the pickup zone. The original 30-second deadline still applies.
- The first borderline turn prompts a warning. A repeat or slide can reduce the rating.
- Vehicle condition, verified model and driver experience determine tariff eligibility. Profile reset requires confirmation and a three-second hold.

- Offers and active trips show the route, tier, demand and rush status. Check the fare, tip and rating after drop-off in the receipt and trip history.
- Updated the phone and driving cards in Russian and English. The four-second receipt stays visible alongside the next offer.
- Only fully paid, completed trips count toward tier access. Existing saved ratings provide an initial estimate of experience.

## 0.4.6-beta.2 · Passengers Come to Life

- Passengers can wait at the pickup up to 280 metres ahead. The roster grows from 8 to 24, with local outfit choices, fewer repeats and varied waiting behaviour.
- Passengers may hurry in the rain, walk away after drop-off and react to impacts or a driver stepping out. Added fallback greetings.
- Return to the same vehicle within 30 seconds to keep the trip. Rush deadlines keep running.
- Two separate severe impacts can trigger an early drop-off for a partial fare and one star. Quick changes of direction are less likely to trigger a complaint.
- Added a trip search indicator, driver return countdown and early drop-off details in both languages.

## 0.4.6-city.12 · Local test build

- Split routing, vehicle checks, passenger preparation, payments and ride quality into dedicated modules. Gameplay rules and save formats remain unchanged.
- Check the release entry point, module bindings and separate QA results offline.

## 0.4.6-beta.1 · City fares

[Full release notes in Russian and English](RELEASE.md) · Changes since 0.4.5-beta.2

- See pickup and passenger distances separately. Longer trips, demand up to ×3, distance and rating pricing, vehicle restrictions and optional rush deadlines are enabled by default. Change session settings in Profile with Q + E or D-pad Up.
- Earn $1–10 tips and read passenger reviews. Completing a rush trip with an on-time stop earns five stars and multiplies any tip by 3–10.
- Use motorcycles and two-seaters. Dedicated passengers try the front seat first in cars and can retry another door within a shared 30-second boarding window.
- See a mini receipt, a rush timer and short status notices with the phone stowed. Passengers greet you by voice and react to driving. Random chatter and external phone control have been removed.
- Fall back to an estimated pickup when routing fails. Starting a mission ends the order immediately. Ride diagnostics are available in `vise.log`.

The local test builds below document intermediate changes. The beta includes the final behavior described above.

## 0.4.6-city.11 · Local test build

- Even a brief mission signal now cancels the ride immediately without payment. Passenger and cancellation diagnostics remain in vise.log.

## 0.4.6-city.10 · Local test build

- Prefer the front passenger seat in every car and check for occupants before boarding.
- If a door is blocked or another passenger takes the seat, try another available seat with the same customer. The original 30-second limit still applies.

## 0.4.6-city.9 · Local test build

- Show a four-second card when an order is cancelled, the driver goes offline automatically, the passenger cannot reach the vehicle or a rush deadline passes. Folded-phone notices share the receipt area and leave incoming orders visible.

## 0.4.6-city.8 · Local test build

- Carry a passenger on a motorcycle with a free pillion seat. The passenger can approach from either side.
- Recheck conflicting seat availability in two-seaters. A passenger who has walked up to a stopped vehicle can now use a free seat that requires direct placement.

## 0.4.6-city.7 · Local test build

- Keep the passenger and GPS during brief mission signals while driving. A continuous signal for two seconds still ends the ride without payment.
- Record mission interruptions, seat loss, exit requests and cancellations in vise.log with the route, cab position and speed when available.

## 0.4.6-city.6 · Local test build

- Reduced rush deadlines by 35%. Arrive on time for five stars and a thank-you for punctuality. Speed and sharp turns no longer lower rush ratings.
- Passengers greet the driver by voice once seated. Removed coffee and music chatter. Driving reactions remain.

## 0.4.6-city.5 · Local test build

- Start the passenger request on nearby acceptance, check both sides of the street and accept short pedestrian paths that omit the starting point.
- Load one of eight civilian models with its own outfit when accepting the order. The passenger can now appear on empty streets.
- Recognize the hidden mission ped produced by VISE 0.7.1, verify the outfit and camera before showing it, and reject visible bystanders and vehicle occupants.
- Allow safe outdoor ground away from traffic when no nearby sidewalk is available.
- Log the reason when a pickup stalls before creation or during appearance loading.

## 0.4.6-city.4 · Local test build

- Prepare a dedicated passenger on acceptance. Check outdoor ground, the walking route and camera before requesting a pedestrian near the kerb. Remove ambient passenger selection from every pickup.
- Vary the model and waiting activity. Keep the same boarding deadline and use the same checks for replacements.
- Include both City.3 changes below.

## 0.4.6-city.3 · Local test build

- Ignore small fluctuations and gradual engine wear on a damaged taxi when deciding passenger reactions and ratings. Continuous damage triggers one complaint. A separate impact can still trigger another.
- Allow 30 seconds from the first stop for the entire pickup, including replacements. Cancel without payment if nobody boards.
- After a failed boarding, only accept a newly observed pedestrian matching the requested model and spawn point. Keep waiting for a delayed replacement instead of assigning bystanders.

## 0.4.6-city.2 · Local test build

- Start every session with long trips, route and rating pricing, vehicle classes and rush requests enabled. Reset restores these defaults and clears overrides.
- Keep the regular event probabilities. Distance estimates still need in-game calibration. If the route is unavailable, the fixed fare with demand applies without urgency.

## 0.4.6-city.1 · Local test build

- Show pickup, passenger distance and the guaranteed fare separately on the phone and the driving card. Local demand can raise the fare up to threefold.
- Remember satisfied customers, show their reviews in receipts and Earnings, and vary tips from $1 to $10.
- Enable longer journeys, distance and rating pricing, vehicle classes and optional rush trips from Profile with Q + E or D-pad Up. These settings are experimental pending in-game calibration.

## 0.4.5-pax.5 · Local test build

- Removed the drunk passenger variant and its three lines. Regular chatter, greetings and driving complaints remain.

## 0.4.5-receipt.3 · Local test build

- With the phone closed, a four-second mini receipt shows the fare, tip, trip rating and driver rating in the upper right. The next offer remains available in the lower right.

## 0.4.5-pax.3 · Local test build

- After the first failed pickup, the taxi requests a new pedestrian near the stop. The game has six seconds to load the replacement before other pedestrians become eligible again.

## 0.4.5-dispatch.1 · Local test build

- Going online and searching after a trip now return an offer with an estimated pickup distance if route simulation fails. GPS still starts when you accept.

## 0.4.5-pax.2 · Local test build

- Tipsy passengers now cycle through three lines in English and Russian. An early drop-off or complaint before the line comes up leaves it for the next tipsy passenger.

## 0.4.5-pax.1 · Local test build

- A passenger who has had one drink too many may comment on it nine seconds into the trip. A driving complaint or an early drop-off takes priority. Boarding, fares and tips are unchanged.

## 0.4.5-beta.2 · Incoming offers

- With the phone stowed, the bottom-right card shows the fare, ride class, pickup distance and both stops. The green Accept button counts down the remaining seconds.
- Removed the Last order switch. Go offline from the receipt or while searching for the next fare.

## 0.4.5-beta.1 · Yandaxi Taxi

- Open the yellow Yandaxi Taxi icon on your character’s phone to view offers, active trips and receipts. A compact view is available if the phone display is unavailable.
- Accept a new offer with Enter / A or skip it with Delete / X while the phone is stowed. Your current route stays on GPS.
- Choose Русский or English in Install.cmd. Run it again to switch languages. Your driver rating and custom order sound carry over.
- Requires VISE 0.9.0 with Luau. Fares and tips are unchanged.

## 0.4.4-beta.8 · Passenger boarding

- Passengers already at the door start boarding directly. A retry waits for the entry task to finish and checks that the passenger is back on foot.
- Yandaxi recognizes the passenger in any supported passenger seat and tolerates a delayed seat update while they are still in the car.

## 0.4.4-beta.7 · Windows installer

- Run Install.cmd and select vodka.exe to install or update Yandaxi. The installer checks for VISE with Luau, backs up vise.ini before enabling the overlay, and preserves custom order sounds.
- English and Russian guides cover quick installation and the first trip.

## 0.4.4-beta.6 · Passenger marker

- Removed the parking ring and parking sign. The yellow arrow still marks the passenger.

## 0.4.4-beta.5 · Passenger pickup and subtitles

[Install ZIP](https://github.com/benzobak83/Yandaxi/releases/download/v0.4.4-beta.5/Yandaxi-0.4.4-beta.5.zip)

- Searches take 2–10 seconds and restart after confirmed payment unless the driver selected Last order.
- Pickup retries include safe roadside spots, delayed arrivals and passengers lost during boarding.
- Parking rings mark both stops. A green pickup status confirms arrival while the search continues, including at locations without sidewalks.
- Passenger subtitles cover greetings, farewells, small talk and reactions to rough driving. Voice playback depends on the NPC.
- Russian subtitles use the bundled PT Sans typeface so Cyrillic letters remain readable even when the overlay font replaces them with question marks.

## 0.4.4-beta.4 · English and Russian interfaces

- The in-game app follows the Windows display language. Russian selects the Russian interface, and English is the fallback.
- The browser demo follows the browser’s preferred language and includes both sets of screenshots.
- The release ZIP includes the Windows locale plug-in. Copy both the `scripts` and `plugins` directories when updating.

## 0.4.4-beta.3 · Passenger search

[Install ZIP](https://github.com/benzobak83/Yandaxi/releases/download/v0.4.4-beta.3/Yandaxi-0.4.4-beta.3.zip)

After you stop, Yandaxi searches for pedestrians within 48 m. If nobody suitable is nearby, it asks VISE once to spawn a passenger on the sidewalk. The order stays active for up to 15 seconds while the game loads the NPC. If the passenger disappears before getting in, the search resumes.

The Yandaxi phone app now accepts GTA6Wheel buttons alongside a gamepad.

## 0.4.4-beta.2 · Order alert

[Install ZIP](https://github.com/benzobak83/Yandaxi/releases/download/v0.4.4-beta.2/Yandaxi-0.4.4-beta.2.zip) · [Hear it in the demo](https://benzobak83.github.io/Yandaxi/demo/)

A short taxi-style chime replaced the first beta’s three-note alert. The demo and the game use the same chime. The README explains how to use a custom WAV file. Trips and saved data are compatible with the previous beta.

## 0.4.4-beta.1 · First public beta

[Install ZIP](https://github.com/benzobak83/Yandaxi/releases/download/v0.4.4-beta.1/Yandaxi-0.4.4-beta.1.zip) · [Try a ride](https://benzobak83.github.io/Yandaxi/demo/)

- In-game phone app with keyboard, Xbox, and PlayStation controls.
- Routes from 362 locations, duplicate route prevention, in-game GPS, and prompts with the phone closed.
- Free waiting, support for two-seaters, and passenger greetings.
- $24 Economy and $32 Comfort rides, tips, ratings, receipts, and trip history.
- An original order alert and an interactive browser demo.

### Known issues

The loader log identifies the script as E04.4. Testing covered the Luau simulation and app registration in VISE. A full in-game check across different car models remains pending. On some streets the game cannot build a route or find a suitable pedestrian. The app handles one order at a time.
