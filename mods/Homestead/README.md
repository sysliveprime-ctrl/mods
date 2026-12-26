# Homestead

Buy, furnish and sell up to 14 homes in single-player free roam. You can also buy and furnish
20 garages with space for 22 cars. Homestead needs the Xbox Series 1.0.2.1 game build and
a launcher that loads native mods. Supply the game and launcher separately. Homestead works
with and without ViceHook. It is independent of the game's publisher and developer.

## Install and play

For Linux, follow [PengVIn](#pengvin-on-linux). The DLL is for Windows.

### Windows

1. Close the game and back up your whole save folder.
2. Download [Homestead.exe](https://git.gtahub.st/seven/homestead-installer/releases/latest)
   and open it. Windows may show an unknown publisher warning because the installer
   has no Windows code signature.
3. Choose **Install** beside your game. If your game isn't listed, choose **Add a game…**
   and pick the folder you start your launcher from, or its `mods` folder.
4. Turn on native mods in your launcher and start the game. In free roam, on foot, press
   **H** or hold both sticks in. See [Open Homestead](#open-homestead). Save manually after
   buying a home or garage.

The app downloads Homestead, puts it in your launcher's `mods` folder and leaves a
**Homestead** shortcut on your desktop. The [Windows installer](https://git.gtahub.st/seven/homestead-installer)
is open source and ships separately from the mod.

Homestead has run with LarpCity 1.3.1 NVIDIA, larp-more-better Universal 0.6.2 and 0.6.3,
Vodka 0.7.6, 0.7.7, 0.8.0, 0.8.1 and 0.9.2, Vodka RDNA 1.4.1 and VIctory Bogdy 2.5.0, and with
standard Vodka under AmericasLauncher. Other versions and launchers that load native mods
from a `mods` folder need nothing extra. Homestead checks the game itself and changes nothing
on another game build. See [Playing with other mods](#playing-with-other-mods).

### PengVIn on Linux

If you build the [Linux installer](https://git.gtahub.st/seven/homestead-installer) from source, use **Add a game** and choose PengVIn's `mods` folder.
Enable Homestead in PengVIn after installing. The app checks for mod updates when opened.
For a manual install, follow these steps.

1. Close the game and back up your saves. Download
   `Homestead-<version>-pengvin.zip` from the [mod releases](https://git.gtahub.st/seven/homestead/releases).
2. Extract the whole `homestead` folder into PengVIn's `mods` folder. Keep `mod.toml`,
   `libhomestead.so` and `Homestead/` together inside `mods/homestead/`. Remove any
   loose copy of `libhomestead.so` directly under `mods/`.
3. Install Noto Sans, DejaVu Sans or Liberation Sans. For Chinese, Japanese or Korean
   also install Noto Sans CJK or WenQuanYi.
4. Enable Homestead under **Mods** in PengVIn. In free roam press **H**. Pressing it while
   paused can open the map instead.

To update, close the game and replace `mods/homestead/` with the new package. To uninstall,
remove that folder. Keep `mods/.pengvin/data/homestead/` unless you set
`LARP_DATA_DIR`, in which case your records are there.

## Open Homestead

On foot in free roam, press **H**, or hold both sticks in together for about a second on a
controller. Everything is in this one menu. A tip shows the key at the start of each session, and
**Manage home** shows it for a few seconds when you come to a place you own, go in or come out.
A quick click of both sticks is still the game's Focus. You can
[choose two other buttons](#profile-settings).

The five icons on the left are:

- **The pin: where you are.** At a home or garage you own, the menu opens here, with
  **Decorate** already chosen: H, then Enter, and you are furnishing. Below it are the parking, the
  dock, a party, pets, who lives there, doors, sharing the layout and selling. Something that
  can't be done where you stand is grey and says what to do, such as **Go inside**.
  Away from your places it lists the nearest ones, and the menu opens on Properties.
- **The house: Properties.** What you own, what is for sale, and garages.
- **The car: Vehicles.** [Your cars and boats](#your-vehicles), as pictures in their spaces.
- **The briefcase: Professions.** [How the work goes](#professions), what your next step is and what
  every level brings.
- **The gear: Settings.**

**Hold H** for a wheel with the actions you use most. Point at one and let go. Let go in the middle
and the menu stays open as a list. On a controller holding both sticks opens the wheel: keep them in and push
the left one toward an action, then let go. Let go without pushing and you have the list.

| | Keyboard and mouse | Controller |
|---|---|---|
| Choose | Arrows, mouse wheel or point | D-pad or left stick |
| Open, change | Enter, Space or click | A |
| Back | R, Backspace or right-click | B |
| Next icon on the left | Tab | LT, RT |
| Tabs at the top | Q, E | LB, RB |
| Close | H or Esc | Both sticks |

Other keys are in the bottom right corner when they do something. You can click those too. The
game keeps running while the menu is open and your character stands still. Getting hurt or knocked
down closes it. Change the key under **Settings → General → Homestead key**.

## Backups and preferences

Close the game. In the app, select the launcher and choose **Backup save**. The app looks
for saves automatically. If prompted, select the whole save folder. Use **…** to check or change both folders, especially
when Homestead records live separately. If you change save sets, select the new folders
before editing or backing up. Open backups from the same menu. Each verified copy includes
all slots and a record of the source paths in `backup.json`. Restore both sets from one
copy with the game closed. Keep current files separately so newer records cannot mix with
older slots.

In **Homes**, click a picture to hide or offer a home. Set a fixed price below it or
clear the field to use the multiplier. At 0× even fixed prices are free. **Gameplay**
shares preferences with the in-game settings. Changes save on toggle, Enter or leaving
a field. They apply on the next launch to every slot sharing the records folder.

Without the app, you can control availability in `homestead-offers.tsv` beside the other
Homestead records. Close the game first. Use UTF-8 and end the last line with a newline.
Use the first column from `Homestead/listings.tsv`, a tab, then 0 to hide or 1 to offer.
This example opts into Watson Lake House, which can interfere with missions.

```text
# homestead offers 1
3bd46e8b	1
# end
```

Delete a row to restore its default. Hidden homes stay available to their owners until
sold. Finish pending purchases before editing.

## Update on Windows

Close the game and open **Homestead** from your desktop. The installer checks for updates
to itself and the mod separately. It updates itself automatically. Choose **Update** beside
your game to update the mod. Your homes, parking and settings stay in your save folder.
Homestead in the game never goes online.

Coming from the older setup app, up to 0.2.0-rc.15? Choose its **Update available**, or
download the new **Homestead.exe**, then choose **Update** beside your game. Your homes,
home packs and pictures carry over, and the payment history of every game the old setup
knew goes beside that game's saves. The old installation stays in
`%LOCALAPPDATA%\Homestead` as a copy, and no longer starts with the game.

## Remove on Windows

Open the app and choose **Remove** beside the game. Your homes stay in your save folder and
come back when you install again. With a [large vehicle collection](#more-registered-vehicles),
sell down to 38 vehicles or copy your save first: the game deletes those over 40.

## Windows without the app

Download `Homestead-<version>.zip` from the [mod releases](https://git.gtahub.st/seven/homestead/releases)
and extract it into your launcher's `mods` folder, so that `homestead.dll` and the `Homestead` folder are directly
inside `mods`. To update, extract a newer ZIP over it. To remove, delete those two. The app
recognises a folder filled this way.

On Vodka use `mods` beside `vodka.exe`. In 0.8 choose **Mods → Folders → Open folder**.
Enable native mods and `homestead.dll` in the launcher. Check the extra mods folder too.
Vodka searches it first and can skip a newer DLL with the same name.

On LarpCity use `mods` beside `BUILD.txt`. On larp-more-better and VIctory Bogdy use
`mods` beside `larp-launcher.exe` and `victory-amd.exe` respectively.
VIctory Suspect loads `%LOCALAPPDATA%\VIctorySuspect\mods` with every engine
version; its importer brings saves from VIctory Bogdy but not mods, so install Homestead there
again. With AmericasLauncher it is the `mods` folder beside the `vodka.exe` it
starts: for a Vodka it built, in `%LOCALAPPDATA%\AmericasLauncher\sources\vodka\target\release`.
In the app choose that folder under **Add a game…**, not `sources\vodka`; the app makes `mods`.

A launcher or front end can install without a window. Close the game first and give
absolute Windows paths:

```text
Homestead.exe --install --mods "D:\Games\Vodka\mods"
Homestead.exe --install --launcher "D:\Games\Vodka"
```

`--launcher` takes only a folder the app recognises as a launcher's; for any other, give
its `mods` folder with `--mods`. Without `--install`, `--launcher` opens the app, as it
opened setup up to 0.2.0-rc.15.
Exit 0 means installed, with a message on standard output. Exit 1 means it could not be,
and 2 invalid arguments, both with the reason on standard error. This mode needs no
WebView2 and makes no shortcut. It downloads Homestead when the PC holds no copy of it.
Under Wine or Proton run it in the same prefix as the game. That is untested here.

## Playing with other mods

- **Keep one `homestead.dll`.** A second copy in another folder your launcher loads
  (`bin\mods`, the shared `%LOCALAPPDATA%\larp\mods` or Vodka's extra mods folder) is
  refused when the game starts, and `homestead.log` says so.
- **Kerosene** and Homestead share one `ViceHook.dll`. Keep the copy that came with
  Kerosene, in its usual place. Never replace another mod's DLL. On LarpCity 1.3.1
  with Kerosene, check for `mods\homestead.dll` beside `mods\ViceHook.dll` and
  `mods\Homestead\natives.tsv`.
- **ExtendedShops or Wardrobe Studio through VISE** — keep the VISE bridge with its
  loader. A second standalone ViceHook can conflict with it.
- **Phone apps and mods that add to the pause menu** — Homestead uses neither, so it
  takes no icon or row from them.
- **ViceGarage and Vice-Parq** — each keeps the cars of its own garages, and Homestead those of
  your homes. In Homestead 0.3.1 and older, either one left Homestead without parking spaces:
  use a newer version. Their garages raise the shop's registration limit by themselves.
  Homestead adds your homes' spaces only up to its own limit and never lowers theirs. Before
  you remove one of these mods, read what its page says about the cars in its garages.
- **VicePatch, Custom Radio or another mod that uses H** — tap your Homestead key without
  modifiers. If the other mod answers too, change the key under
  **Settings → General → Homestead key**. With Quick warp on, a waypoint on one of your
  homes opens that home's page. Clear it to open the menu as usual.
- **Another mod or trainer changed PLAYER_PED_ID** — the editor shows this when it can't
  add furniture, and pets and purchase props can be missing for the same reason. A trainer,
  cheat tool or script mod has patched the game code Homestead adds things through. Close
  it, restart the game and try again. If the message stays, send `homestead.log`: its
  `PLAYER_PED_ID's handler reads` line shows what was changed.
- **Vodka fails even with Homestead off** — for error `0x887E0003`, check the Direct3D 12
  Agility SDK under **System → Components**. Allow several minutes for the first shader
  build. Check the base game opens before installing Homestead.

## What it does

- Approach a Homestead For Sale sign to see the home's name and price. Use the displayed
  action (F on keyboard or Y on controller) to spend the current character's money.
  The sign disappears once you own the home. Older listings can have a sign at the entrance.
- A **PROPERTY PURCHASED** tip confirms ownership. If a separate reminder appears, save the game
  manually to keep your progress. If payment or ownership is uncertain, check your balance
  and the home's status before trying again.
- Former residents and their parked cars clear out when you own the home. Your cars,
  active traffic and mission vehicles are protected.
- Security at Tallaloko Lakeside Resort leaves the owner of Lake Tallaloko Cabin alone, and
  Star Island's security the owner of Star Island Mansion. Hurt a guard and that guard
  reacts as before. The police are never affected.

### Key Lento

From Chapter 2, look for **Key Lento** under **Properties → For sale** after the fire. We recommend waiting
until Chapter 3. The default $75,000 price covers repairs. Buy it, then use H inside to
furnish it. Selling it brings back the fire damage.

If a save editor enabled the story house, you may see two house icons. Check
**Properties → Owned** for Key Lento to confirm your Homestead purchase. A story icon alone does not repair the
house or activate Homestead parking. Your Homestead homes do not depend on it.

Use F at the original fridge for drinks, beside the bed to sleep, or in front of the
wardrobe to browse clothes. You can also select the fridge in H.

Like other homes, the purchase belongs to your save folder. Loading a Chapter 1 slot keeps
the story house unchanged. Return to a later slot to use your purchase again. Leave Home
Sweet Home disabled so only one mod controls the house.

## Garages

[Open Homestead](#open-homestead) and choose **Garages**. Each card shows the price and
how many cars fit. There are 18 single garages and two doubles, including eight places
without a game price. Prices range from $4,400 to $75,000.

If either character already owns a garage, the card says **Owned**. Otherwise **Buy garage**
charges the displayed price from checking. Save the game after buying. Home discounts
and sale credit do not apply. If you bought Switchback Garage before the tab was renamed,
your purchase and furniture carry over.

Choose **Set as waypoint** on any garage card or enable **Quick warp** to travel to one you own.
Approach the shutter in free roam. Drive up slowly and give it room to open. At Foundry the
three sliding gates around the yard open for you too. Use your editor
key inside to furnish the garage. A new purchase starts with a fresh layout.

Check the garage card for storage and delivery. At Marsh Bend, Palm Key, Tidepool, Underpass,
Canal Yard, Lakeside, Foundry, Sea Glass and Tandem, the game can record your purchase without
activating the garage. When that happens, Homestead supplies the map icon and
[marked parking](#park-a-car). These spaces work independently of the game's delivery
service, and count towards [more registered vehicles](#more-registered-vehicles). The other 11
garages use the game's own system.

### More registered vehicles

Each parking space at a home you own lets you register one more vehicle at a shop. So does each
space at the nine garages above. You need at least one of the game's own garages, and the limit
stops at 36. A vehicle without a garage of its own waits with ScooterBros, who deliver it.
**Vehicles** in the menu shows how many you have and may have at the top, as **Registered cars: 5 / 36**.
Cars that Homestead saves without registration are not in that count.

Your vehicles stay in the save if you remove Homestead or sell a home. Register is then locked
until you are under the limit again. Turn it off with **More registered vehicles** in Settings,
under Parking.

**Large vehicle collection**, below it, raises the limit to 200 whatever your homes have. It is
off until you agree to its warning: the game itself keeps only 40 vehicles, story vehicles
included. If you have more and load the save without Homestead, the game deletes the rest for
good, and they can be ones in your garages. The same happens if a game update stops Homestead
from working. Before you remove Homestead or update the game, sell down to 38 or fewer, or copy
your save. Turning the switch off deletes nothing, but the extra vehicles stay at risk.

## Profile settings

[Open Homestead](#open-homestead) and choose the gear. Q and E, or LB and RB, change the tab.
Enter switches something on or off, Left and Right change a value, and the text at the bottom says
what the chosen row does. Every change is saved at once. **Defaults** (F, or Y on a controller)
puts everything back when you press it twice. The settings apply to all slots in this save folder.

- **General** has the **Homestead key**: choose it, then press a letter or a digit. **Controller
  shortcut** is the two buttons that open the menu when you hold them, both sticks unless you change it:
  choose it, hold two buttons together and let go. Start, View and the triggers can't be used. Left and
  Right turn it off. **Quick warp** and **Spawn at home** have
  [their](#quick-warp) [own](#spawn-at-home) sections. **Map icons** are those of properties you own
  or can buy and of [furniture you can use](#using-furniture-at-home). **Set as waypoint** works
  without them, and the game's own icons stay on. **Sale signs** are the boards in the world.
  **Key prompts** are **Manage home** at your places and the tip as the game starts. **Routine
  notices** are parking updates and the like: payment and save warnings stay on. **Entrance
  distance** is how near you have to be to manage a home from outside its lot.
- **Economy** changes the price multiplier from x0 to x100 in steps of 0.1. **Sale credit**
  ranges from x0 to x1 in steps of 0.05 and applies to the amount originally paid. Both
  default to full price. Press Enter on a number to type it, with up to two decimal places, and
  Enter again to finish.
  **Furniture prices** is on: you [pay for furniture](#paying-for-furniture) you add in the
  editor. Turn it off for free furniture. **Furniture multiplier** scales every piece's price from x0 to x100
  in steps of 0.1, separately from homes. x0 makes furniture free.
  Below, choose a **Property** to give it a **Fixed price** in whole dollars, which replaces the
  multiplier. **Use multiplier** clears it. A zero multiplier makes even fixed
  prices free. A free claim costs no cash or credit and has no resale value.
- **Parking** controls automatic parking, returns and bay outlines. Turning off returns
  keeps existing reservations.
- **Professions** has **Wheelman levels**, which is on: some garage tools
  [open with a level](#wheelman-levels). Turn it off to buy them all right away.
- **Lifestyle** lets you pause **Pet visits** while keeping your pet and its home.
  **Sleep** and **Wardrobe** show or hide your home's bedside, wardrobe and mirror prompts.
  [**Wardrobe Studio**](#wardrobe-studio) chooses which wardrobe opens.
  **Garages** starts on. Step outside before turning it off. This hides them,
  pauses furnishing and lets the game lock its shutters again. Ownership and layouts stay
  intact. The switch keeps your previous Safehouses setting.
  **Lamps** are experimental. Lights can flicker for a moment when you enter a home
  while it loads. Near your home, about as far as its furniture shows, the lamps stay as you
  set them while you are outside. The ceiling
  lights of your garages are brighter than the game's, day and night. **Lamps** off leaves every
  lamp and garage light, built-in ones included, as the game has it.
  **Lamp controls** off keeps the defaults without F prompts at lamps and light switches:
  built-in and placed lamps light at night, and choices you made before stay.

Finish any pending purchase before changing prices. Save the game after buying a home.
Keep `homestead-settings.tsv` with your saves. If the log reports invalid settings, close the
game, back up the profile and move only that file aside to restore defaults.

## Spawn at home

In **Settings → General → Spawn at home**, use Left and Right to choose an owned home
or garage. Select **Off** to keep the game's starting
location. Quick warp can stay off.

On the next launch, the game may show its opening wide shot before the view cuts to
your entrance. Wait for the screen to fade back in. The choice applies once per launch
across the save folder. Loading another slot from the menu and respawning after death
keep the game's usual behaviour.

You need to load on foot in free roam and still own the property. If you already start
on the lot or within 15 metres of the entrance, you stay there.

## Quick warp

Turn on **Settings → General → Quick warp**. On foot in free roam, open **Properties → Owned**,
choose a home and select **Quick warp**. The menu closes and the game loads the entrance. Wait for
the ground to load before moving.

You can also place a waypoint on one of your homes on the map, go back to play and press your
Homestead key: the menu opens on that home's page. The waypoint has to be within 15 metres of the
entrance of exactly one home you own. It stays on the map.

## Browse homes

[Open Homestead](#open-homestead) and choose the house on the left. The tabs are **Owned**,
**For sale** and **Garages**. Beside the list is the chosen property with its photo, price and
parking. G sets a waypoint to it, F sorts the list and Enter opens its page, as a click on the home does.
Scroll with the mouse wheel or pull the bar beside a long list.

**Buy home** shows the home and what you pay before anything is taken, with **Cancel** chosen.
Homestead uses credit if it covers the entire price. Otherwise the active character pays the full
price from checking. You can still buy at the sign.

Properties appear on the map automatically, along with garages the game leaves unmarked. Select an
icon to see the asking price, **Your home** or **Your garage**. Allow five seconds in play for
changes.

The page of a home you own has the actions that work from anywhere, such as pets and sharing. Only
nearby spaces show what stands in them now.

Home photos and furniture pictures are in `properties` and `pictures` among Homestead's
files. Without a picture there is an icon. Restart the game after changing local pictures.

## Jason or Lucia lives here

Give Jason a home, Lucia a home, or both the same one. Whoever you are not playing is there
when you come by, walks round, and sits on the furniture. This is the real character, not a copy.

1. Press H at a house you own, or open it under **Properties**, and choose **Lives here**.
2. Choose **Live here** beside Jason or Lucia. **Move here** moves them from another home and
   **Move out** gives them back to the story.

- **They have a life.** The story comes first. During missions, calls and outings they are away.
  While the story keeps someone out of play, as when Jason recovers in bed, nobody comes. After a
  load or a mission, give the game up to half a minute.
- **Meet Up works from home.** Invite them where they are. After **Split Up** they walk off and
  are home again about a minute later, once you are near and not looking.
- **The story's own home still counts.** Go to the motel or another story home and you find them
  there, as in the game without Homestead.
- **A day at home.** What they do depends on the hour and on what the home has. They sit, lie on a
  sun lounger, look at their phone, read, eat, drink, smoke, stretch and look in the mirror. In a
  kitchen they cook or wipe the worktop. A radio that plays gets them dancing, and at night they lie
  in bed if there is one. The better a home is furnished, the more there is to see.
- **Furniture.** They use what a home came with and what you add in **Decorate**, but not a chair
  pushed under a table unless the home came with it. They sometimes have a snack on a **Guest
  chair** (**+ Add furniture → Seating**), with free floor in front.
- **Company.** They greet you when you come in, look up when you are near and say something now and
  then. Sit down, and they may sit with you. Stand by them and press **Talk** (**F**, or the
  button shown on a controller) for a short talk.
- They leave when you drive off or the police are after you, and never while you are watching.

Selling a home ends the setting. It is kept in `homestead-partner.tsv` beside your saves.
**Partner visits** from earlier versions is gone: choose who lives where once.

## Adopt a pet

Press H at a home you own, or open it under **Properties**, and choose
**Pets → Adopt a pet**. One dog or cat can live with you for free. All save slots in the
same launcher data folder share that pet.

Homes with a yard have a second tab on the Pets page, **Yard**. Adopt a horse, cow, goat,
sheep, pig, hen or peafowl there for free as well. It lives outside, beside your dog or cat
indoors. When you walk onto the lot it appears on the most open ground. It roams there,
grazes and lies down, and keeps calm around you. The game picks its coat. It can only move to another home with a yard.

To choose where it lives, stand on the spot in the yard and press your Homestead key. Open
**Pets → Yard**, choose **Live here** and confirm. It reappears
there. Choose Live here again to move it.

1. Choose a dog breed or cat group, then pick a coat. There are 158 looks in all.
2. Type a name up to 16 characters long or use Left and Right to browse suggestions.
   Press Enter or A to review. The first selection is **Cancel**. Choose **Adopt** to confirm.
3. Visit the home in free roam. Give your pet a moment to appear in an open room away
   from doors and stairs. Face your pet nearby and follow the game's prompts. Feeding
   can use a snack. You don't need special furniture.

Use **Pets** at your pet’s home to rename it. Selling the house keeps your pet but leaves
it without a home. You can then open **Pets** at a home you own and confirm **Move here**.
To part with your pet, open **Pets** at any home you own, choose **Say goodbye** and confirm.
Your pet goes to a new family for good, and every save slot in the folder can adopt again.
Back up `homestead-pets.tsv` and `homestead-farm.tsv` with the rest of your saves.

## Park a car

Star Island Mansion has seven marked spaces and 9th Ave House has two. The 10th Ave
Apartment has no Homestead parking. Look for outlines on the ground while driving.

Park in a marked space at an owned home or a garage with Homestead parking. Get out in
free roam and wait for the saved or reserved notice before calling another car. If the game
doesn't identify the last driver, walk at least 3 m away. Check **Vehicles** to confirm.
With **Vehicle returns** on, leave the bay clear and stay about 10 m away for at least eight
seconds while it loads. Each bay can keep one car, even when you switch cars.

**Cars without game registration.** Park one in any unreserved space. Homestead saves the
car and its fitted parts. Driving away keeps the record. Park it in another free space to
move the record. A different car cannot overwrite it. If the car disappears,
Homestead can recreate it. If it is still out, switch cars and leave it empty and out of
sight over 400 m away. A car that matches the model of a personal reservation may be skipped
when Homestead cannot verify its identity.

**Registered cars.** Look for **Space reserved**. A car Homestead saved keeps its space when you
register it at a shop. Parking the original in another space
moves the reservation. Choose a free space. The game keeps the
original, including its parts and trunk.

- If you leave the original out, walk back after leaving it empty about 150 m from home.
  The one-minute wait starts when you're at least 80 m from the stationary car and the car
  is at least 60 m from its space. Driving another registered car can shorten the wait.
- The game decides how many registered cars stay out. When ScooterBros brings one from a
  garage or the impound, it can send one that is out to a game garage. A car parked in its
  space stays there with **Vehicle returns** on, wherever you order.
- If the game stores the original, your space waits. Open **Vehicles** to check where it went. **Reserved** means Homestead cannot confirm its location.
  Request the original through the game or recover it from impound. After a delivery, drive
  it again or park it in its bay to resume automatic returns.
- When you load a save, the game brings one registered car for each of Jason and Lucia: the
  **current car**, which is the last one you drove or ordered. It stands near you, or in its space
  if you left it there. Your other registered cars stand in their spaces when you come near, with
  **Vehicle returns** on. The page of a car under [Vehicles](#your-vehicles) says which one is current.

When recreating a street car, Homestead restores fitted parts, including paint, and checks
for unwanted factory options. Some finishes and details can still differ. Plates, damage and trunk
contents do not transfer.
Back up your profile before upgrading. Earlier builds cannot read recovery rows (version 8).
Homestead keeps migration backups such as `homestead-parked.before-v8.bak`. Restoring one
loses later changes. An older
street car can regain its exact finish after a clean restoration. If it has an unexpected
factory part, Homestead waits for a matching restoration before learning which slots were empty.

## Moor a boat

Star Island Mansion, Vespucci Mansion, Watson Lake House and Key Lento have docks where Homestead
keeps your boats, for free. Bring any boat or jet ski alongside, stop and get off. Wait for **Boat
saved at your dock**. It stays where you left it and is there on your next visit and after a reload.

- Any size fits where there is free water. The dock keeps as many boats as fit beside each other.
- Take the wheel to cast off. Get off at another free place, or at another of your docks, and the
  boat is kept there instead.
- **Another of your boats is kept here** means its place is still reserved while it is out. Moor
  further along.
- A boat you leave more than 400 m away is back at its dock when you come home.
- When you load a save made on a dock, the game can put you ashore nearby. Your boats appear as you
  walk back.
- A wrecked boat is lost, unless you registered it. Damage and contents are not kept.
- The boats the game leaves at your docks go while you look away. Take one out before that and moor it
  to keep it.

**Automatic parking** and **Vehicle returns** in **Settings → Parking** cover boats too. Boats do
not count towards your registered vehicles.

### Register a boat

Every boat you keep is under [Vehicles](#your-vehicles), and under **Dock** at its home. While
a boat lies at its dock, choose **Register**. You pay once, by its length:

| Length | Register | Recover from a wreck |
|---|---|---|
| Up to 5 m | $1,500 | $300 |
| Up to 10 m | $7,500 | $1,500 |
| Up to 20 m | $25,000 | $5,000 |
| Longer | $125,000 | $25,000 |

Your property price setting raises or lowers these, as it does homes. A registered boat:

- stays wherever you leave it, with an icon on the map, until you take it or send it home;
- comes when you choose **Call it here**, to deep, open water within 45 m of you, for $100. At its own
  dock it takes its place there for free;
- goes back with **Send to its dock**, for free;
- can have another of your docks (**Change its dock**) and a name of up to 16 characters (**Rename**);
- waits to be recovered when it is wrecked: **Recover** puts it back at its dock.

**Stop keeping it** ends all this for any boat. A registration is not paid back.

## Your vehicles

[Open Homestead](#open-homestead) and choose the car on the left. Every car you own and every boat you
keep is there as a picture, under the place it belongs to: in a space, out, in one of the game's
garages, impounded or kept by the game. The free spaces of each place are there too. What needs you is
at the top. **Parking** and **Dock** at a home show the same for that home alone.

**Give a car another space:** drag its picture onto a free space at another home or garage, or onto
another car to swap the two. Hold it at the top or bottom of the screen to scroll. If it can't go there,
it goes back and the text at the bottom says why. Without a mouse, choose the car, press Enter, choose the
space and press Enter again. Spaces that don't suit the car are then dark, and the text says what will happen.

A click on any vehicle, left or right, opens its page: where it is, why, and what you can do next. So does F
(Y on a controller), and Enter on anything you can't move.

- **Registered** cars are kept by the game, with their parts and trunk. **Saved by Homestead**
  cars are not registered. Homestead makes them again in their space.
- **Set as waypoint** leads to the car's space or garage.
- A car stands in its new space when you come near. One in a game garage or the impound you get yourself, there or
  through ScooterBros, and park there. To move one that is with you, or the current car, park it in another free space.
- **Send it to its space** takes a registered car home from wherever you left it, at no cost.
- **Make it the current car** chooses the registered car the game brings when you load a save. Driving or
  ordering a car does the same.
- **Choose a new space** is for a car whose home you sold or whose parking changed.
- Two registered cars of one model are numbered **#1** and **#2** and keep their numbers.
- **Last vehicle shop**, on a free space, sets a waypoint to the shop you last drove into. It lasts
  until you quit. The shop decides which vehicles it accepts and what service costs.

**How do I use all my spaces?** Each place shows how many of its spaces are used. Drive a car into a free marked space, get out and wait for the
notice. Each car needs its own space. Garages marked **Game garage** take registered cars only.

**Why did my other car disappear?** ScooterBros brings one car at a time, and the game can send the
last one to a garage. It is not lost: **Vehicles** shows where it went, and you can order it again. A car
parked in its own space stays there with **Vehicle returns** on, also after you load a save.

**The picture of a car is a photo of yours,** with its paint and parts. Homestead takes it by itself: park
the car in its space, step aside and look at it from a few meters away, in good light. When you leave a
workshop tool, the view stays on the car for a moment to take one. After a respray the next good look gives
a new photo. The photos are in `homestead-vehicles` beside your saves and go nowhere else. You can delete them.
PengVIn on Linux takes no photos and keeps the game's picture.

Until a car has its photo, and for boats, you see the game's own picture of the model, from your copy of the
game. It has none of some vehicles, and some launchers hide the game's folder. Those show an icon.

## Steal cars for scrap

A **Shop computer** pays you for stolen cars. Add one from **Upgrades** at a home or garage with a
Homestead parking bay, face it and choose **Shop computer** (F or Y). It lists three cars. New ones
come at 6 in the morning, game time. Sleep until morning to get there right away, but not during a
**Rush** job: its clock runs on. A second Shop computer at another home or garage has cars of its own.

1. Choose a car with Up and Down and take the job with Enter (A). You need a free bay here, and you
   can have one job at a time.
2. Your map shows a circle. The car is parked somewhere inside it. Its color can differ from the
   picture. Break in and hotwire it. A route back appears once you drive.
3. Lose the police on the road, then park in a bay at the computer's home or garage and get out. They
   don't give up while you hide in a garage they saw you enter.
4. Choose **Scrap** at the computer. The car is gone for good and the pay goes to your checking
   account. Keep playing for a minute before you quit, so that the save includes it.

Better cars stand further away and can have terms. A term you miss costs only its own part of
the pay.

| Term | What it asks |
|---|---|
| Clean | Bring the car in with little damage |
| Rush | Be back by the hour on the card |
| Hot | The police come after you as soon as you drive off. This one always pays. From level 3, the car has a tracker that calls them whenever you slow down or stop. Keep moving for a minute and a half and it dies |

A job's car is for scrapping, so Homestead never saves it in a parking space unless you register it. The job ends without pay if you register, sell, wreck or lose it, or choose
**Drop job**. If you load a save during a
job, the job is on the list again.

### Professions

[Open Homestead](#open-homestead) and choose the briefcase on the left. **How it works** goes through the
work in five steps, with a check on what you have done and **Next step** on what comes now. **Levels**
shows all five, what each brings and how many cars are left to it. Point at a step or a level to
read more about it at the bottom.

Enter helps with the chosen step: it opens **Upgrades** where you can place the piece, sets a waypoint to
your nearest place for it, or shows the properties for sale if you have none yet.

### Wheelman levels

Each scrapped car teaches you, and better cars teach more. Jason and Lucia share the levels. The
computer shows how many cars are left to the next one. From level 2, each level adds 5% to all pay.

| Level | Cars, about | Opens | Also |
|---|---|---|---|
| 2 | 5 | Welding cart, sandblaster | Better cars. The circle gets smaller after you search it for a minute |
| 3 | 11 | Spray trolley, air compressor, paint table | The cars of your jobs are no longer locked. **Hot** cars have a tracker |
| 4 | 19 | Wrap station, vinyl cutter, vinyl rolls | The best cars. **Strip** a car for half as much again in parts credit instead of cash |
| 5 | 25 | | A special order every third morning, for the rarest cars |

Parts credit pays you back for work at your own garage tools. You need the full price in checking
first. Loading an older save brings back the level, money and credit you had then.

A tool with a padlock says which level it needs. One that already stands in your home stays there
and works once you reach its level. To buy every tool without levels, turn off **Wheelman levels** in
**Settings → Professions**.

## Edit a home

Press your Homestead key (H by default) on foot inside a room of an owned home or garage
in free roam and choose **Decorate**. Separate interiors on the same lot can each have their own
furniture. Outdoors on your home's own lot, it edits the yard. The game keeps running.
Hold the right mouse button to look around. The editor works with a keyboard and mouse or
[with a controller](#with-a-controller).

| Action | Control |
|---|---|
| Browse | Click **+ Add furniture**. Choose a category on the left, scroll through pages or click Search and type. Search also knows other words for a piece, such as couch or fridge. Enter or Esc leaves the search field. |
| Upgrades | Click **Upgrades** on the shelf for equipment that adds a service to your home, such as home keys and garage tools. |
| See every style | Click the number on a card's corner for a page with all its styles. Esc or **‹** goes back. The arrows on a card, or Left and Right while you point at it, show the next one in place. |
| Try a design | Click the picture or name. Move the pointer across the floor, hold Shift to lift and scroll to turn. Left and Right try other variants in place. |
| Place | Click the room or press Enter once the preview appears. Esc cancels and returns to the shelf. |
| Find a copy | **My pieces** lists your additions in this interior. Select one by its number, even behind another piece. |
| Select furniture | Point and click. Look for the piece name and gold highlight. |
| Move, raise or lower | Drag, or hold Shift while dragging for height. Stay in the same interior. |
| Turn | Scroll for 15° steps, Shift and scroll for 1°. |
| Remove | Delete or Remove |
| Undo or redo | Ctrl+Z or Ctrl+Y, within this editing session |
| Cancel a drag, clear selection or go back | Esc |
| Finish | **Done** or your Homestead key |

### With a controller

Press any button and the editor follows the controller: its prompts replace the keyboard's and
a ring marks the middle of the picture. Move the mouse to go back. Walk and look with the
sticks as in play. What the ring is on is what you point at.

| Action | Control |
|---|---|
| Select, move | Aim at a piece and hold A to carry it. Look or walk to move it. Release A to put it down. A short press only selects. |
| Raise or lower | Hold LT while carrying and look up or down. |
| Turn | LB and RB for 15° steps, 1° with LT held. Hold the button to keep turning. |
| Remove | X |
| Add furniture | Y opens the shelf. The D-pad moves between cards, categories and buttons. A tries a design, X shows all its styles, LB and RB change page. Aim and press A to place. D-pad Left and Right change the variant in place. |
| Undo or redo | View, or LT with View |
| Other buttons | The D-pad steps onto the buttons on screen, such as **Undo**. A presses one. B returns to aiming. |
| Back | B |
| Finish | Start, or both sticks |

Search needs the keyboard. While you edit with the controller, its buttons do nothing in the
game: the phone, the weapon wheel and pause wait until you finish.

A controller that works in the game works in Homestead, a PlayStation one too. Homestead calls the
buttons by their Xbox names: A is Cross, B is Circle, X is Square and Y is Triangle.

The number on a design card shows how many styles it has. The arrows wrap around.
The shelf remembers your choice while the editor is open. Choose the same card again to place another
copy. You can try the actual model in the room even if its card uses a category icon.
Done or your Homestead key cancels an unplaced preview. Choose Hide shelf to resume dragging.

Drag to move a piece at its current height, even under a table. Release it inside the
same interior. If the drop is outside, the piece returns to where you picked it up.

Hold Shift and drag down until **On surface** appears. The piece stops on the floor or
the first support below its centre. Reverse the mouse to lift again. To move a piece
off a table, slide it sideways first, then lower it. **No support detected** keeps the
last height. Try a clearer spot. The edges of wide pieces can still pass through walls.

You can select individual pictures, folded clothes, shelves, dressers and potted plants.
Small items such as books, bottles and bags are selectable by default. Aim from the
open side of a shelf or above a bed. Check the name before dragging. Some built-in
decorations show only their name until moved. If a picture snaps back at a wall, try
placing it slightly farther into the room. If a rack snaps back on a flat floor, hold
Shift and lift it a few millimetres before releasing.

You can take out parts of a shower: the head, taps, basket, curtain or glass. Point at the
part and choose **Remove**. At Lake Bonner House the cupboard under the sink goes with the glass.
At Belville House the green tiles, the tray and the window blind go with it and leave an open wet
room. The cabin's glass is part of its bathroom and stays. Remove the shower itself and its
prompt goes too.

Decorations built into one model move together. Identical objects packed too closely
together may be fixed to protect their neighbours. Point at a chair's back or seat to
highlight it, then click for a stronger gold glow.
Keep paths and doors clear. The editor checks the interior, but furniture can overlap.

In the yard, point at garden furniture, planters and other loose objects on your lot. Fences,
gates, sheds, large structures and scripted objects stay as they are. A dragged piece follows
the ground. Release it on your lot, away from doors and off parking spaces, or it returns.
Pieces you add can stand in the yard too. Your yard stays as you left it while you are in the
house or nearby. After a long trip it is put back as you step onto the lot. Homes without a
marked lot can't be decorated outside.

Each completed change saves automatically. A trip or interruption cancels an unfinished
drag. Wait for Saved before quitting. If Unsaved appears, keep playing while Homestead
retries and check the save folder for write access. The backup `homestead-layout.bak`
holds the previous save for **all homes**. Recover it only with the game closed and
after backing up the whole folder.

Under **Doors** you lock or unlock the home and set how early its gate and garage open for you, where
it has them. If locked out, unlock from outside. **Use default distances** restores the
property's own.

To put all furniture and decorations back, choose **Layout → Restore original**. Check the
piece count and choose **Restore**, or **Cancel** to keep your changes.
Restoring clears additions and brings back removed pieces. You keep the home, locks and ranges.
The restore saves automatically and clears undo and redo for this session.

**Watson Lake House** starts off because it overlaps a story safehouse. You can enable it
in [Homes](#backups-and-preferences). Turning it off while you own it only hides the offer
after you sell. You keep your furniture and chosen look until then.

**Vespucci Mansion** is also a robbery location in the game. Its page says so before you buy.
If you want the robbery, do it first. Once you own the home, the robbery is off: no gang, no loot
that comes back, no posted police or their cars, and no robbery icon on the map. If it was under way as
you bought the home, leave and come back once. Police who are after you still follow you there.
Sell the home and the gang returns; the loot can take some days in the game longer.

To show a home to others or use one of theirs, see [Share your home](#share-your-home).

To sell, step outside, press your Homestead key, choose **Sell home** and confirm. This clears your layout and
restores the home's access settings. Parked cars stay in **Vehicles** and wait for a new space.
By default you get the original payment back in
**Homestead credit**. The Sale credit setting applies when you sell.
The next purchase it covers in full uses credit automatically. Any remainder stays on
your account. A more expensive home still charges the full price to your character.

### Christmas decorations

With the game closed, open Homestead Installer, choose the game and use **Add-ons → Download
& install**. On the furniture shelf choose **Christmas**. The 15 cards include 24 pieces.
Open a card's numbered badge or press X to see every style. Aim at a wall for stockings,
wreaths, the sign, the print and the star. The hat is a decoration. Place the snow globes and
candles on furniture or a counter.

During the holiday, **Christmas pack** opens a preview on the shelf. **Queue download** asks the
installer to show that pack next time it opens. Close the game and confirm there. Remove it
from **Add-ons** to hide the pieces. Installing it again brings them back in the same places.

### Paying for furniture

**Furniture prices** is on unless you turn it off in Settings → Economy, so added furniture
costs money from checking. Before your character has a checking account, turn it off to keep
furnishing for free. With prices on, each design card shows what the piece costs and the preview
shows the price for the exact variant. A piece's price depends on what it is, its material
and its size. Placing a piece needs enough in your character's checking account for it,
everything else you added in this visit and anything still owed. Otherwise the editor says
how much more you need.

The status shows what this visit owes under **Saved**. Undo and redo add or take away the
full price, and so does removing a piece you placed in this visit. When you close the
editor, Homestead takes the total from checking in one payment, asks the game to save and
shows **Furniture paid**. If checking is short by then, the bill waits and you can't add
priced pieces until you have the money. Removing a piece bought in an earlier visit, or the
home's own furniture, returns nothing. Moving pieces is always free. Pieces placed while
prices were off stay free.

## Share your home

Your furniture changes in a home or garage fit in one small file. Anyone with the same home and
Homestead can put it in theirs.

### Post yours

1. Press your Homestead key in the home and choose **Layout**, then **Share**. From anywhere else,
   open the home under **Properties** and do the same.
2. Type a name, or leave it empty to use the home's, and press Enter.
3. The file is copied. Click in your Discord or Fluxer message, or another app that takes files,
   and press Ctrl+V. A screenshot beside it shows people what they get.

For a mod site, upload the file from `shared homes` in your Homestead folder.

The file holds the furniture you added, moved and removed, and the name of the home's look. It has
nothing about you, your save, your money or your locks.

### Use someone else's

1. Download the `.homestead` file and leave it in Downloads, or put it in `shared homes`. You can
   also select it in Explorer and press Ctrl+C. Unpack a zip first.
2. Go into the same home in the game, press your Homestead key and choose **Layout**, then
   **Import**.
3. Choose the file. The furniture appears around you, and nothing is paid or saved yet. Hold the
   right mouse button to look around.
4. Choose **Keep it** or **Go back**.

The panel says what you get and the price:

- The shared layout takes the place of all your furniture changes in that home.
- Pieces you already have there are used again for free. New ones cost
  [what they cost on the shelf](#paying-for-furniture), upgrades too, and are paid when you close
  the editor.
- Your pieces that the layout has no use for go, without a refund.
- Pieces that have no place in the room you are in, or that your Homestead does not have, are left
  out and not paid for. This happens most when the other home has a different look.
- Other rooms and the yard change when you go there. Homestead cannot try pieces in a room you are
  not in, so **one that turns out to have no place there is still paid for** and does not appear.
  The panel warns you when this can happen.

**To get your old layout back**, undo in the same visit. Later, choose **Layout**, then
**Earlier layouts**. Each is named after what you imported over it, with the date, and going back
is free. Homestead keeps the last seven for each home and always the first one, so what you had
before your first import stays. Pieces you placed in the same visit as an import are not in it.

A file for another home names that home and cannot be chosen. If one is damaged, download it again.
If it is from a newer Homestead, update yours.

## Using furniture at home

Wait for **Saved** and close the editor. Inside a home you own, the map marks the beds,
wardrobes, showers, fridges, cash safes and TVs you can use, a few seconds after you enter. If
you see no minimap, press D-pad Down or open the pause map. Pieces of a kind side by side share
an icon. Safes get one only if you added them. Turn them off with the other
**Map icons** in **Settings → General**. Other furniture has no icon. In free roam, walk up
to a supported piece and face it to see its prompt.
Check **Settings → Lifestyle** for Sleep and Wardrobe if either prompt is missing.
Use the interaction button shown by the game. For radios, hold **Left**. If you see the wrong
prompt, step closer to the piece you want or move its neighbour in the editor.

| Furniture | How to use it |
|---|---|
| Beds | Leave a clear path along one side of a supported queen, twin or double bed. Press **Sleep**, then use Left or Right (arrow keys or D-pad) to choose morning, noon, evening or night. The prompt shows the alarm time and estimated hours. Press the interaction button again to sleep or Back to cancel. A past hour means tomorrow. Choosing the current hour wakes you at the next full hour. You wake beside the bed. Check your rest status in Fitness. You can still wake up hungry. Save separately. |
| Wardrobe or chest of drawers | Face the doors or drawers and use **Wardrobe** to preview and wear clothes in the game's wardrobe. A chest at least waist high works. Bedside cabinets don't. |
| Mirror | Stand close in front of a mirror, look into it and choose **Use mirror**. The game's own mirror page opens: makeup and hair for Lucia, hair and beard for Jason. It works at the mirrors your homes come with and at a **Mirror** from **Decor**, hung at head height or standing on the floor. A small one works on a chest of drawers, and the golden **Vanity** has one. Tap the button. At a basin, holding it is **Freshen up**. Hold Back to leave. The page closes at once while the phone rings: take or refuse the call, then try again. |
| Chair, armchair or sofa | Walk up to the front of a seat, or to any side of a chair, and choose **Sit down**. On a long sofa you can then **Lie down** and **Sit up**. Push the left stick or a movement key to get up. Move cushions off the seat first. Stools, benches and corner sofas don't work yet, except where the game shows its own **Sit**. |
| Coffee maker | Choose **Appliances** and use Shift to set it on a counter. Leave standing room in front. Choose **Pour Coffee**, then follow the game's prompts to drink or put down the mug. |
| Sink | Choose **Appliances** and stand it against a wall with standing room in front. Choose **Freshen up**: your character washes at the basin and the game buffs Focus. The bathroom sinks at 10th Ave and in the Keys house offer it too. In a small bathroom, look down at the basin to see the prompt. |
| Shower | Stand by the shower your home came with, outside the glass or beside the tub, with empty hands and choose **Take a shower**. The view stays fixed high behind your character, above the waist. They wash in the swimwear of their **Swimwear** outfit and get their own clothes back after. Stay as long as you like and press **R** (**B** on a controller) when you are done. Dirt and blood are gone, and you step out dry where you stood. In a tight stall with no room for the camera, you wash during the fade. To add one, choose **Appliances**, then **Shower** for a freestanding unit or **Shower basket** to use a stall of your own. Place the basket at chest height and save the layout. |
| Fridge | Try the kitchen fridge or add one from **Kitchen**: every **Drinks fridge**, **Refrigerator** and **Bar fridge** works indoors. Stand a step back from the door with empty hands and press F. Choose a drink, something you stocked or **Stock the fridge** with the game's list. Use the displayed select key (Shift or A) or Back (R or B). Once you have the drink, step clear of the counter to drink, put it down or throw it. |
| File cabinet | Add one from **Storage** inside an owned home or garage with parking. Face the drawers and use **Parking** (F or Y). Left and Right cycle spaces, recoverable cars and **Last vehicle shop** when available. Choose the shop to set a waypoint. Identified cars parked here show engine, body and tank condition. Select an assignment, choose a free destination, review and confirm. Back or walking away cancels. Game garages show storage only. |
| Workshop | Add tools from **Upgrades** near a Homestead parking bay. Park a personal vehicle there, step out, face a tool with empty hands and use **Inspect vehicle** (F or Y). The tools do not work while the police are after you. A card with a padlock needs a [Wheelman level](#wheelman-levels). A shop screen opens with the car beside it. The **rolling tool chest** restores the engine, interior and wheels. The **floor jack** or a **vehicle lift** sells wheel kits, which change tires and ride height together. The **engine hoist** sells engine upgrades and transmissions, the **tire changer**, **wheel balancer** or **tire rack** rims and the **workbench** boost. The **welding cart** or a **sandblaster** sells hoods, bumpers, spoilers, exhausts, roofs, trim and mirrors, and restores the bodywork. The first line of its lists takes your part off again, for what the shop charges. The **spray trolley**, an **air compressor** or a **paint table** paints the car: choose a color, then a finish on the other tab, and pay for both together. The **wrap station**, a **vinyl cutter** or **vinyl rolls** put wraps, stripes and window tint on the car and take them off. Stripes work like paint: choose a pattern, then a stripe style on the next tab, and pay for both together. A body part or window tint for a car with worn bodywork includes its restoration for $200. Press Left or Right over a tool's card for the game's own looks. They do the same work at the same price. Choose with Up and Down, turn the view with Left and Right, change the tab with Tab (LB or RB) and the car with Space (X). The car shows the chosen part before you pay and gets its own back when you choose another or leave. Buy with Enter (A), once to see the price again and once more to pay it from checking. Leave with R (B). With the mouse, click a part, a tab or a button, scroll with the wheel and leave with a right-click. A new part takes the place of the old one at its full price. An engine upgrade also cleans a worn engine. Keep playing for a minute before you quit, so that the save includes the work. If it is missing after loading, select it at the same tool again. It costs nothing more. Where the screen says **Another kit is fitted**, go to a specialist. Window decals, plates, lights, repairs and other upgrades still require a shop. |
| Shop computer | Add one from **Upgrades** at a home or garage with a Homestead parking bay. It has [cars to steal and scrap](#steal-cars-for-scrap). |
| Home keys | Add **Home keys** from **Upgrades** and choose a look with Left and Right: an oak key rail or a steel key cabinet. Point at a wall and the rack hangs flat on it. Hold Shift to change its height. Put one in each home you want to travel between. Face it and press F (Y) for **Home keys**. Choose a home with Up and Down. **Go there** is Enter (A) and takes you to its entrance. **Spawn here** is Space (X): your saves then load at that home, the same choice as [Spawn at home](#spawn-at-home). Press it again to clear it. Leave with R (B). With the mouse, click a home and then its buttons. The wheel moves through the list and a right-click leaves. It works with **Quick warp** off, in free roam only. |
| Cash safe | Choose **Storage → Cash safe**. Put the small safe on a shelf, counter or floor. For the tall floor safe, hover over the card and press Right to select variant 2. Face the lock and choose **Open safe**. Up deposits from your wallet and Down withdraws from the stash. Tap for $1 or hold to speed up. Release, press F to review and press again to confirm. Back or walking away cancels. |
| Lamps | Experimental: lights can flicker for a moment when you enter a home while it loads. Lamps light up at 18:00, including the lamps, pendants, ceiling lights and downlights that came with the house. In a garage the ceiling lights stay on day and night, brighter than the game's, until you set them. Elsewhere, from 7:00 a lamp you have not set is as the game has it. For a lamp you added, stand within two steps, face it and press F for **Always on**. For one that came with the house, look straight at it from up to about two steps away: the prompt appears on the light itself, and walking past shows none. Press again for **Always off**, then **On at night**, which is dark by day. At a light switch, F turns off the built-in lights of the switch's room day and night, or turns them on when they are off. Your latest choice counts, at the switch or at a single lamp. A notice confirms each choice. Lamps go back to the game's lighting when you leave. To keep the defaults without F prompts, turn off **Lamp controls** in **Settings → Lighting**. |
| Television | Face a supported TV in an owned home. Press F or Y for **Turn on TV**, again for **Next TV channel**, then for **Turn off TV**. The first press starts a stock program even if the house already had its TV on. Only one TV plays through Homestead at a time. Search for **TV** under **Add furniture → Electronics**. The initial selection supports playback. Decorative variants have no prompt. |
| Radio, stereo, boombox, jukebox, speakers | Search for **radio** or **speaker** in **Add furniture** under **Appliances**. Face the radio and hold **Left** (D-pad Left on a controller). While holding it, use the controls shown by the game to change stations or switch off. Release Left to close the overlay. Look for the **Radio** prompt to see which pieces support controls. |
| Dancing | Stand by a radio, stereo or speaker you added while it plays, look at it and choose **Dance**. **Another dance** changes the style. Move to stop. |
| Ashtray | Add an **Ashtray** from **Decor**, stand close with empty hands and choose **Smoke**. Move to stop. If the cigarette stays in hand, the game shows how to smoke or drop it. |
| Gym equipment | Search for **gym** in **Add furniture** for the kettlebell, treadmill, weight bench, exercise bike, chest fly machine, lat pulldown and leg extension. **Gym machine (decor)** is a cable machine, leg press or cross trainer to look at: the game has no workout for them. Place each on the floor, indoors or in your yard, with space to swing or step off. The bench comes with its barbell. Use the bench from its foot end. Keep doorways clear and separate identical pieces. Follow the workout prompts to the end (**Put Down**, **Get Off** or **Rerack**) before editing again. The kettlebell and bench bar move with your hands, and the bike pedals follow your feet. The arms and weights of the fly machine, pulldown and leg extension stay still. |

Fridges offer drinks even when you have none in your bag. At Lake Tallaloko Cabin and
Belville House, the drinks list appears with the fridge doors closed. For fridges with a swinging door, leave
room for it to open and close. At Star Island Mansion, 9th Ave House and 10th Ave Apartment,
stay in front of the fridge for a few seconds after selecting a drink. Walking away or opening
the editor during the closing animation cancels the pickup.

Beer, protein shakes and water are always there and free. To add food and other drinks, choose
**Stock the fridge**, select each thing you want (again for more, up to 12 of each) and press
Back. Homestead pays for everything at once from checking and the groceries are there the next
time you open the fridge. Walking away or leaving the list open for 30 seconds buys nothing.
Prices follow **Furniture prices** and its multiplier in Settings → Economy: off means free.
Jason and Lucia each have their own groceries, and every fridge a character uses holds the same
ones. They belong to the game's save: save to keep them, and loading an older save brings back
what was there. The shelves look the same whatever you stock.

Both the original furnishings and your saved additions can offer actions.
Aim at a bedroom closet in Belville or the mirrored doors by the gym at Star Island to
check your clothes. For help with [sleep at Star Island Mansion](#only-the-house-icon-appears-at-star-island-mansion),
see the troubleshooting steps below. Some basement furnishings are built into
larger sections of the room and cannot be removed individually.

Every cash safe accesses Jason's existing Keys stash. Moving or removing a safe or selling
the home leaves the money there. Save the game to keep transfers. Loading an older save
restores its balances. Other accounts are ignored. An empty wallet or Keys stash can
receive cash if its container exists. Each transfer must leave $1 to $20,000 on each side.
If a move is unconfirmed, check the money in game. Safe transfers stay off until restart.

Leave room in front of your wardrobe for the preview camera. If you only see a clothing
count, step to one side or try a more open spot. **Check wardrobe** shows your character's
tops, hats and eyewear when the game's wardrobe is unavailable.

If a mod gave you thousands of clothes, the list takes longer to open. **Cancel loading** shows when
it does. Wait for the list, or press **R** (**B** on a controller) to leave.

### Throw a party

Stand in the room of your home where you want it, press your Homestead key and choose
**Throw a party**. Up to eight guests come in one by one. They dance while a radio plays,
so add a **Radio** or **Stereo** first: the party switches it on. They also drink, smoke and
walk over to your sofas and chairs, sit for a while and get up again. Chairs at a dining table
fill when you aren't looking.

- Leave some open floor. In a room that is too full it says **No room for guests here**.
- **End the party** is in the same place. It also ends when you leave the room for
  half a minute, start a mission, switch character or have the police after you.
- Hurt a guest and everybody runs.
- Guests are free, bring nothing, take nothing and aren't saved.

### Wardrobe Studio

Your wardrobes open the game's own outfit list, also with Wardrobe Studio installed. To open
Studio at home instead, turn on **Wardrobe Studio** in **Settings → Lifestyle** and leave
**Wardrobe** on. It starts off, and an update to this version turns it off once. You can always
open Studio from the pause menu.

If you see only your character and **Exit** in Studio, check its pause menu page. The plugin may
be running without its clothing files.

Wardrobe Studio normally takes you to its studio and brings you back. If you set
`native_shop_teleport=0` in its own settings, leave space for the camera. In a small room
a door or wall can block the view. Homestead leaves that setting alone.

The game controls when it offers coffee and workouts. Some designs and rooms have too
little clearance to use a piece. Try another spot or variant if the prompt stays hidden.

## Your saves

Homestead keeps your homes, parking, pets, lamps, settings and payment history as `homestead-*.tsv`
files in the launcher's save folder, so one backup of that folder holds everything. Every
save slot under one save folder shares them. Groceries are the exception: they are ordinary
game items in your character's inventory. A save still loads without the mod. The game saves money separately from Homestead's
ownership: save manually when prompted. Under a launcher that names no save folder, the
files are in the `Homestead` folder instead.

## A purchase stopped

Save the game manually when asked. Money and Homestead ownership save separately. The
previous ownership and credit record is `homestead-owned.bak`. Restoring it by itself can
undo a purchase.

1. Stop buying. Back up the save folder with the game closed. Compare the last entries in
   `homestead.log`, the character's saved balance and **Properties → Owned**.
2. If a notice said **OWNERSHIP UNCONFIRMED**, the payment is recorded: select the same home
   again and it completes without another charge.
3. If a notice said **PAYMENT UNCONFIRMED**, Homestead could not tell whether the game took
   the money. Press **H**, open the home and choose **Review payment**. It
   asks whether checking dropped by the price when the purchase stopped:
   - **Yes, claim keys** gives you the home without another charge.
   - **No, clear it** closes the payment. The home is for sale again, and buying it charges
     the full price, so choose No only if the money is still there.

   Until you answer, the sign sends you to this review, and prices can't be
   changed. Players have seen the game refuse payments while a trainer or save editor was
   changing their money. Turn that off before buying again.

## If something is wrong

Open the app first: a game whose row says **Repair** or **Update** is fixed by that button.
Then look at `homestead.log` in the `Homestead` folder inside `mods`. It says what happened
at the last start.

| The log says | What to do |
|---|---|
| Nothing new, or there is no log | The launcher didn't load the mod. Turn on native mods, and check in the app that Homestead is installed for the game you start. |
| `no image of the game's build` | The game isn't the Xbox Series 1.0.2.1 build. Homestead changes nothing on another build. |
| `another homestead.dll already runs` | Remove the second copy from the other mods folder. |
| `an older Homestead setup starts Homestead` | Open the app and choose **Update** beside the game. |
| `the game does not spend` | A save editor put bank money outside checking's own accounts. The bank app shows it, but the game doesn't spend it, so Homestead counts only the rest. Edit the bank again within your account's limit, without extra stacks, or earn the difference in the game. |
| `Homestead stopped:` anything else | The line names the file. Restore it from your backup of the save folder. |
| `entry protection failed` on RC22 | Update Homestead. RC22 can load and still miss the running game, even with the files in the right folder. |
| `home: editing disabled:` | The home editor couldn't open your layouts. See below. |

If the game runs but **H** in free roam does nothing, focus the game, try windowed or
borderless mode and see [Playing with other mods](#playing-with-other-mods).
When you report a problem, include your launcher and its version, your other mods and the
last session in `homestead.log`. Remove personal paths first.

Finish open purchases before changing home packs. If an optional home pack fails to load,
move its file out of `packs` in the `Homestead` folder and restart. Missing packs hide
their homes. Keep their files to bring them back.

### Only the house icon appears at Star Island Mansion

The house icon covers all seven parking spaces. Drive up to see the outlines on the ground.
In **Settings → Parking**, check **Parking outlines**, **Automatic parking** and
**Vehicle returns**. After you get out, check **Vehicles** for a saved or reserved space
before requesting another car. The game can send the first car to storage.
[Park a car](#park-a-car) explains when a replacement can appear.

If the fridge and lamps work but you can't sleep, check **Settings → Lifestyle → Sleep**.
In free roam, press **H** inside, choose **Decorate**, then **+ Add furniture**, and place a **Double bed**
(variant 1) on a clear floor. Choose **Done** and stand beside the bed with a clear path to
the mattress. Some furnishings are part of the building and have no interaction.

If Sleep still doesn't appear, check the latest session for `fixtures: sleep unavailable`.
On Windows with RC22, update Homestead and restart. If the problem persists, include the log
and say which bed you tried and whether **Vehicles** showed a saved or reserved space.

### Save Game is greyed out at Star Island Mansion

Hitting the garage wall with a vehicle can set off the mansion alarm even if you own the
house. If **Pause > Game > Save Game** is greyed out, leave Star Island and check again.
A wanted level of zero doesn't guarantee that you can save.

### The home editor won't open

Your layouts are in `homestead-layout.tsv`, in the folder that the `owners' records in` line
of `homestead.log` names: your save folder, or the `Homestead` folder when the launcher names
none. Homestead creates the file when the game starts, before your first edit. Each
press of your Homestead key tries again, so once you have fixed the cause you don't need to
restart the game. Homestead never replaces a layout file it can't read. The
`home: editing disabled:` line names the file and the reason:

- **held by another game**: another game is running with the same saves. Close it, then press
  your Homestead key again.
- A Windows error such as `Access is denied` or `cannot find the path`: Homestead can't write
  in that folder. Check that the folder exists and isn't read-only or blocked by your antivirus'
  folder protection, then press the key again.
- **damaged or incomplete**, or **written by a newer Homestead**: close the game and back up
  the folder. Then update Homestead, or replace `homestead-layout.tsv` with
  `homestead-layout.bak`, which holds your previous save.
- **is missing and ... is there**: close the game and rename `homestead-layout.bak` to
  `homestead-layout.tsv`.

If the editor still won't open, send `homestead.log` from its last `loaded into process`
line to the end (it holds the `owners' records in` line and every `home:` line), the names
of the `homestead-*` files in that folder, your launcher and its version, and the message
the editor shows.

## Credits

See `CREDITS.md` for sources, ported code and licences.
