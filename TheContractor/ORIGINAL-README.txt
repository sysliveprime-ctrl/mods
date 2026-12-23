ZAZATSAR HITMAN MOD (BETA) for GTA VI, on VODKA
===============================================
Hit contracts from the Contractor, an app on the game's phone: a story mode, hits, stealth,
kidnappings & interrogations, long shots, drive-bys, yacht parties and speedboat chases, pay
into Buckme, and disguises taken from a body. For VODKA (https://github.com/skuza-oss/vodka).
Nothing in this zip runs by itself: you copy two folders, see "INSTALL" below.

Game build 1.0.2.1. Put together against VODKA v0.6.3. Version 2.0 beta 9.1 (21 December
2026) is beta 9 packed again, with the same game: no installer any more (you copy the files
yourself) and the helper plugin is now plugins\contractor-helper.dll. Beta 9 (20 December 2026):
STORY MODE, four chapters played in order; the courier on the rooftop of Effluvia; a long shot
from a helipad; a party barge; lying prone with a gun; a pink route to every contract; and the
bug fixes sent in by rune (see "WHAT IS NEW IN BETA 9"). Beta 8 fixed a disguise that left you
undressed (see "WHAT IS NEW IN BETA 8"). Beta 7 made it
install beside the Drug Dealer mod without the two sharing a file, made low hedges hide you,
let bodies go in the water, and moved the mansion to a house that stays open (see "WHAT IS
NEW IN BETA 7"). Beta 6 was the stealth update: ASSASSINATE from behind, guards who see and hear
for themselves, bushes that hide you and the bodies, a whistle and a coin, a mansion to clear,
and the app usable while you drive (see "WHAT IS NEW IN BETA 6"). Beta 5 fixed the slowdown
near a guarded mark and made a uniform count at any site or company. Beta 4 was the disguise
update, with uniforms, roles, perks, the law, suspicion and vehicle keycards (see "WHAT IS NEW
IN BETA 4"). Beta 3 let every key and button be set in the game and added the MORE
page. Beta 2 made it open source (GPL-3.0). Version 2 brought
VISE 0.5.0, marks made for each contract with their own bodyguards, ratings, ranks and a
debrief. A BETA: see "KNOWN ISSUES" below, and send vise.log with any report.


WHAT YOU NEED
-------------
  * GTA VI (build 1.0.2.1) running on PC through VODKA. That is all: everything else the mod
    uses (the VISE script extender, its plugins, the scripts) is in this zip. You do not need
    the Drug Dealer mod or anything else, and if you have that mod, the two sit side by side:
    neither touches the other's files.
  * Install: copy the two folders' contents beside vodka.exe (see "INSTALL"). In the game:
    phone out (Up arrow / D-pad up), then RB (Q) for the Contractor app.


WHAT IS NEW IN BETA 9: STORY MODE
---------------------------------
  * STORY MODE, the first row of the app. One story, played in order, from the bottom of a
    chain of money, blackmail and protection to the top. The app shows it as a ladder: each
    chapter is decrypted once you cut the one below it, with a dossier and the Cicada's texts
    along the way. Each chapter keeps your best run (done, professional, silent assassin).
      1 THE COURIER     the rooftop bar of Effluvia (new)
      2 THE PATRON      a long shot from the helipad of Maven Residences (new)
      3 CARTEL MESSAGE  the mansion: the boss and his tiger
      4 THE FINANCIER   the party on his yacht
    More chapters are coming. The mansion and the yacht party moved into the story; whatever
    you had done of them stays done. MANSIONS is no longer a kind of contract.
  * Chapter 1, the courier: he drinks every night on the rooftop of Effluvia with a bodyguard,
    security and a crowd. Get a parachute from Ammu-Nation first: that roof has one quick way
    down. Once he knows you are there he does not run, there is nowhere to go: he is scared
    and puts his hands up. Face to face he goes down on his knees and begs. Kill him then for
    the COLD BLOODED bonus (+10%).
  * Chapter 2, the patron: from the helipad on the roof of Maven Residences, a long shot at a
    crowd walking by the concert hall, about 250 m below. The mark has the contract's marker
    over him. Hit somebody else and it costs a quarter of the pay, and they all run.
  * The mansion's boss keeps a routine (his office, the pool, a quiet spot, a back room) with
    a bodyguard on his heels, and every second guard walks a beat. A found body stops it all.
  * THE SHOWMAN (AT SEA): his car show on a party barge on the waterways, with music, supercars,
    SUVs with product in the boots, and a jetski for you. New and rough: see KNOWN ISSUES.
  * Prone: F3, or the right stick pressed in with D-pad down, lies you down; the same again
    gets you up. Crawl with the stick. Lying, you are seen from half as far and low walls hide
    you, and with plugins\contractor-prone.asi a gun stays in your hands. prone_key and
    prone_pad in CONFIG at the top of scripts\contractor_moves.luau. From worldsmith by
    worldsmithh, in Zyder's prone edition (see SOURCE AND CREDITS).
  * A pink route to every contract's area (the pink circle on the map), instead of the white
    waypoint that went away whenever you set one of your own. A waypoint of your own takes over
    while you have it; clear it or reach it and the pink route comes back.
  * A detection meter at the top of the screen, under the compass, fills while a contract's
    guards see you where you should not be or grow suspicious. Full, they draw.
  * Swimwear counts as a guest's at any pool or boat party, your own bikini or trunks too
    (SWIMWEAR on screen). A guard who sees you up close still works out nobody let you in.
  * Bug fixes and changes sent in by rune, merged and checked:
      - ASSASSINATE no longer shows through walls, doors or cars, nor where the game does not
        let you take out a weapon, nor on the story's named characters or the people the
        game's own missions put in place (the people the mod makes always count). CONFIG in
        contractor_moves.luau has a switch for each: walls, no_weapons, story.
      - MORE has DISGUISE TIP: switch off the note that names the key for taking someone's
        clothes (the key still works). It is kept for the next game.
      - The MORE page is drawn tighter, and words fit their rows.


WHAT IS NEW IN BETA 8
---------------------
  * Undressed in a disguise. While you wear a disguise the game sometimes takes garments off
    you again: after a takedown, getting out of a car, taking off a hat, glasses or body
    armour. The mod is meant to put the disguise back on, but it mistook that for you changing
    clothes yourself and left you as you were, part undressed. Now it only leaves you alone
    when you really have other clothes on (two garments or more that are neither the
    disguise's nor your own); otherwise the disguise goes back on within about a second.
  * It no longer gives up for good after the game has taken the disguise off five times: the
    count starts again once the disguise has stayed on for 20 seconds.
  * With another window in front of the game the disguise cannot be put back on (the plugin
    that dresses you is not reached then). That used to end the watch. Now it keeps asking
    and the disguise goes back on when you return to the game.
  Nothing else is changed from beta 7.


WHAT IS NEW IN BETA 7
---------------------
  * Beside the Drug Dealer mod. Earlier betas installed their helper plugin as
    plugins\drug-inv.asi, which is that mod's own file name, so installing or removing one mod
    could change or break the other. The Contractor's copy is now plugins\contractor-helper.dll
    and its installer never writes or removes drug-inv.asi again. With the Drug Dealer mod
    installed, its plugin serves both mods; without it, the Contractor starts its own copy.
    contractor-pay.log (beside vodka.exe) says which, on a line starting "helper:".
    Installing over an earlier beta takes the old drug-inv.asi away only if it is still the one
    the Contractor put there and the Drug Dealer mod is not installed.
  * Low hedges hide you. Waist-high hedges and planted borders were not counted as bushes;
    now leaves anywhere from the knee to the chest count, and guards do not see you through
    them. The HIDDEN IN THE BUSHES chip shows off a contract too. A single pot plant or tree
    beside you no longer counts: it takes leaves on most sides.
  * Bodies in water. A body dropped or thrown into water is hidden, as one put down in bushes
    is. Washed out again, it can be found again.
  * The mansion is a different house. The game locks the first one after its own robbery
    there, which left the boss and the tiger shut inside. The new house stays open, and the
    boss, his guards and the tiger are only put where there is a way to walk in.
  * People who took long to appear (the boss, the tiger, some guards) were given up on after
    five seconds and went missing from the job. They get twelve now.


WHAT IS NEW IN BETA 6: THE STEALTH UPDATE
-----------------------------------------
  * ASSASSINATE: come up behind anyone who has not noticed you and the game's prompt shows on
    them. Press its button and you take them in the game's own grab from behind; they go down
    without a shot. On a contract or off it, on anyone. Whoever sees it happen still sees it.
  * Guards see for themselves now. They see well ahead, less to the sides and nothing behind
    them; walls, cars and anything solid block their view. Standing still or walking slowly
    you are seen from less far; running you are seen from further, and heard from behind.
    (The game's own test knew where you were through walls and hedges once it had seen you.)
  * Bushes hide you: with leaves round you nobody sees you, unless they are right on top of
    you or you run. A chip, HIDDEN IN THE BUSHES, says so when you get into them. Low hedges
    count too, from the waist up.
  * Bodies: pick one up the game's own way (its button held over someone who is down), carry
    it into bushes and put it down there, or drop or throw it into water, and nobody finds
    it. Picked up again, or washed out of the water, it can be found again. A body behind a
    wall is not seen either.
  * Lures, on a contract: H whistles, and the nearest guard in earshot comes to where you
    stood. J throws a coin the way you look, and the guard nearest to where it lands goes to
    look. On a controller: the right stick pressed in with D-pad left, or with D-pad right.
  * A new kind of contract, MANSIONS: "A message to the cartel". A cartel boss at home, his
    bodyguards, armed guards round the grounds, a pool party, and his tiger loose in the
    house. The job is the boss and the tiger, both. In a guard's clothes the house takes you
    for one of theirs; the tiger is not fooled up close. $60,000.
  * The app while you drive: in a vehicle the app has a list of its own (D-pad or the arrow
    keys, A or Enter to choose, B or Backspace to go back) and leaves you the steering, the
    pedals and getting out.
  * Fixed: putting on or taking off a hat, glasses or a mask while disguised could change
    your whole outfit (the game dressed you again from its own record). The disguise is put
    back on, with the hat or glasses you chose.
  * Fixed: a Lucia made with Modmee was refused a disguise (contractor-dress.asi version 8).


FIXED IN BETA 5
---------------
  * Slowdown as you close in on a guarded mark (worst on File 10): while the mark, the
    bodyguards and the getaway car were being made, the game was asked to search the area for
    them every frame. It now looks a few times a second, loads their models side by side, and
    a detail uses at most two bodyguard models.
  * People in the same uniform as yours turned on you on their own ground: a uniform only
    counted with the site or company it came from. Now everyone in the same uniform (security
    at any firm, workers at any building site, airport staff, boat crews, fire, medics, the
    military and the navy) takes you for one of them, and their ground is open to you. Shop
    and hotel staff clothes still count only at their own workplace.


WHAT IS NEW IN BETA 4: THE DISGUISE UPDATE
------------------------------------------
  * Every uniform in the game is known (533 kinds of people): police, security, construction,
    airport staff, boat crews, firefighters, medics, the military, the navy and workplace staff.
  * Their clothes give you their role: that group takes you for one of them, and their ground
    (a police station, a building site, an airport, a base) is open to you.
  * A disguise lists its perks when it goes on, in the game's own style, and a chip above the
    map shows it while you wear it, with a meter for how closely you are being watched.
  * The cover lasts until someone sees through it. The seniors of each kind look closer: SWAT
    and tactical officers, the site supervisor, the head of security, a captain, an officer.
    Raising a gun, running or standing over a body in front of them fills the meter faster.
  * The police uniform: stations, impound lots and restricted areas are open, small crimes are
    overlooked. Hurting an officer, or a second person in front of the police within two
    minutes, blows the cover.
  * Marked cars: a car the police are after, taken with no officer seeing, does not blow your
    cover until an officer sees you in it.
  * Vehicle keycards: a uniform opens its own vehicles, with no hotwiring and no crime for
    taking them: police cars, military vehicles, navy boats, aircraft for airport staff, boats
    for a boat crew, forklifts and other building-site vehicles for work clothes, fire trucks,
    ambulances and security vans.
  * Whole looks: the person you take a disguise from is left in their underwear.
  * Fixed: picking up a hat while disguised changed your outfit (hats are left alone while you
    wear a disguise); a security guard counted as work clothes; a police uniform could be blown
    as "you attacked a police officer" the moment it went on.


WHAT IS NEW IN VERSION 2
------------------------
  * The app is grouped by kind of work, each with its own pixel picture in the cicada style:
    HITS, STEALTH, KIDNAPPINGS & INTERROGATIONS, LONG SHOTS, DRIVE-BYS, then RECORD.
  * Drive-bys, a new kind: the mark is on the road, and the kill counts only from a car.
  * Work at sea, a new kind: yacht parties, the mark's party on a superyacht (a Calder Dibnah or
    Yakuruna) out at sea, guests in swimwear, security on every deck, the mark the one in a suit;
    and speedboat chases, the mark on a Speeder 700 GT with boats of security behind. At a party,
    in a guest's or security's clothes nobody looks twice (within limits), and an unseen kill
    brings no police at all; go loud and it is five stars, held there, and more security.
  * The app has its own tile on the phone's home screen, a green cicada in the app's colours.
  * The mark is made for the contract (VISE 0.5.0's spawning): they walk the area and stop now
    and then to take a call, or drive, and on the bigger files they have bodyguards (one to
    three, armoured like the mark). Get too close as a stranger and the detail warns you; keep
    coming, draw on the mark in front of them, or start a fight, and they turn on you while
    the mark runs.
  * Disguises have roles, as in Hitman: a bodyguard's clothes let you walk with the detail, a
    police uniform gets you close while they are calm. Their lead, the enforcer, sees through
    any disguise if you linger in front of him: a SUSPICION meter shows it filling. Running, a
    gun raised or standing over a body fills it too.
  * Bodies get found: a bodyguard or the mark who sees one puts the detail on alert, and the
    mark is moved somewhere new. A found body costs you SILENT ASSASSIN. Now and then one
    bodyguard walks the perimeter alone: the moment to take him and his clothes.
  * On take-alive files the client's crew (and their car, where one can be made) waits at the
    meet. A hot file leaves you an unlocked getaway car near the body.
  * Harder, and the money has to be earned: more police on the kill (two stars from file 02,
    five on the last three), the pay climbs slowly to the big money of the last files, and a
    file taken again pays 40%. A disguise clears every wanted star (the police lose your
    description) until your cover is blown, and the next one waits 75 seconds.
  * Every paid contract is rated, and the rating decides the pay: SILENT ASSASSIN (nobody
    alerted, nobody warned you, no body found, nobody else died, no police) gets the file's
    full price, PROFESSIONAL 80%, CONTRACTOR 60%, BUTCHER 35%. Each bodyguard killed takes 5% off. Ranks follow your hits and silent assassin ratings: UNKNOWN, ASSET,
    OPERATIVE, SPECIALIST, PHANTOM, CICADA.
  * The app: a dossier on each contract (the detail, the routine), the detail's state on the
    job page, a debrief after every payout, and RECORD with your rank. Same look as before.
  * Disguises, as in Hitman: take the clothes of someone of your own sex you have knocked out
    or killed (women's for Lucia, men's for Jason): their very garments, cut and colours.
  * Disguises (clothes from a body) work for Lucia and Jason as themselves. With the
    Protagonist Swap mod set to play as someone else, the app says so and you keep your
    clothes: pick Lucia or Jason again in its menu (F5).
  * The agency kit: a boat at the shore for work at sea, an inside man with a spare uniform on
    stealth files with a bodyguard detail (and the detail marked on your map once you wear
    it).
  * The objective is written at the bottom of the screen, as in the game's own missions, and
    the area is marked on your map. Your own map waypoint is never touched.
  * Should spawning not work on your setup, nothing breaks: the mark is picked out of the
    crowd as in version 1, and nobody guards them. CONFIG.spawn = false in contractor.luau
    does that on purpose; CONFIG.spawn_cars = false leaves out only the cars.


INSTALL
-------
1. Close the game.
2. Open the folder vodka.exe is in. With the AmericasLauncher it is
     %LOCALAPPDATA%\AmericasLauncher\sources\vodka\target\release
   (paste that into the address bar of a File Explorer window and press Enter).
3. Folder "1 - VISE": copy everything INSIDE it into that folder. Skip this step if you
   already have VISE 0.5.0 or newer there (vise_core.dll beside vodka.exe): yours stays.
   If another mod already has an xinput1_4.dll there that is not VISE's, stop: VISE loads the
   same way and only one of them can.
4. Folder "2 - The Contractor": copy everything INSIDE it into that same folder. Say yes when
   Windows asks to merge the folders (plugins, scripts, licenses) and to replace files.
   If you changed CONFIG at the top of a contractor script, keep a copy of it first.
5. Updating from beta 9 or older: delete plugins\contractor-helper.bin (the helper's old
   name; it is now contractor-helper.dll). From beta 6 or older, delete plugins\drug-inv.asi
   too, unless you have the Drug Dealer mod (then that file is the mod's own: leave it).
6. Start the game the way you always do.

Your progress is kept: it is in scripts\.data, which this zip does not touch.
VISE loads no script at all if scripts\ (beside vodka.exe) holds more than 8 .luau files: the
Contractor puts 3 there.

In the game: take the phone out (Up arrow, or D-pad up), then choose the Contractor's cicada
tile among the phone's apps, or press RB (Q, or mouse button 5).
How it plays is in files\scripts\contractor.readme.txt (after the install: scripts\ beside
vodka.exe).

If VODKA is updated and the mod stops showing, copy the two folders again: your progress
stays.


WHAT GOES BESIDE vodka.exe
--------------------------
"1 - VISE" is the first three rows; "2 - The Contractor" is the rest:

  xinput1_4.dll, vise_core.dll, vise.ini   VISE 0.5.0, the script extender (MIT licence). VODKA
  profiles\, licenses\                     loads xinput1_4.dll by itself; that
  plugins\vise-luau.asi, scripts\lib\      file is VISE's loader and passes the controller on.
  plugins\contractor-helper.dll            the helper: draws the app into the phone, reads the
                                           controller, satnav path, the pay. It is the Drug
                                           Dealer mod's plugin under the Contractor's own name,
                                           so the two mods never share a file (see below)
  plugins\contractor-pay.asi               the Contractor's own plugin: the pay into Buckme
  plugins\contractor-dress.asi             and the one that puts a body's clothes on you
  plugins\contractor-prone.asi             and the one that lets you keep and use a gun lying down
  scripts\contractor.luau                  the mod (its settings are at the top)
  scripts\contractor_cover.luau            cover and clothes from a body
  scripts\contractor_moves.luau            the quiet moves: ASSASSINATE, the whistle, the coin,
                                           hiding a body (remove it to turn them off)
  scripts\lib\contractor_*.luau            its screen and letters, its files, the long shots,
                                           the people it makes, the ratings, the work at sea,
                                           the agency kit, the phone tile, who sees what, the
                                           mansion, the app's list in a vehicle, the story,
                                           the routines, prone, the helipad, the barge
  scripts\lib\contractor_party.wav         the barge's music (made for the mod)
  scripts\contractor.readme.txt            how it plays, what it stands on

Nothing of VODKA's own is changed, nothing goes into the game's folder, and your saves are not
touched. The Contractor never writes or removes the Drug Dealer mod's plugins\drug-inv.asi.
An older VISE (0.3.2) cannot make people: the marks then come from the crowd, without
bodyguards.

"1 - VISE" is only VISE's Luau host, not VISE's menu, its mouse-and-keyboard plugin or its file
plugin: the Contractor does not use them, and VODKA has its own controls.


CONTROLS AND OPTIONS
--------------------
  * Every key and button of the mod can be changed in the game: open the app, choose MORE
    (the last row of its first list), then CONTROLS. Pick a row, press the key or button you
    want (or two together) and let go. Backspace sets none; RESET ALL puts them all back.
    They are kept for the next game. DISGUISE TAP is the one press over a body (Y, the
    floating prompt's button); on any other button the prompt is left off and a tip names it.
  * As the mod comes, the app opens on Q or mouse button 5 (VODKA's keys for RB), or RB / R1
    on a controller. If you change RB in VODKA's bindings.ini, set the app's key to match.
  * A disguise is taken by holding B (or both sticks pressed in) over a body.
  * The quiet moves: ASSASSINATE is the button of the prompt that shows on someone you are
    behind. H whistles and J throws a coin (right stick pressed in with D-pad left / right).
    These two are not on the CONTROLS page yet: they are whistle_key, whistle_pad, coin_key
    and coin_pad in CONFIG at the top of scripts\contractor_moves.luau.
  * VISE's overlay starts OFF, so the small on-screen tracker is not drawn (it has not been
    tried on VODKA). To turn it on, close the game and set enable_overlay = true in vise.ini
    beside vodka.exe. The app, LOCATE TARGET and the messages say the same things without it.


UNINSTALL
---------
Close the game, then delete from the folder vodka.exe is in:
  plugins\contractor-pay.asi, contractor-dress.asi, contractor-prone.asi, contractor-helper.dll
  scripts\contractor.luau, contractor_cover.luau, contractor_moves.luau, contractor.readme.txt
  scripts\lib\contractor_* (all of them) and scripts\lib\disguise
  licenses\WORLDSMITH-NOTICE.md, and what the plugins write: contractor-pay.log,
  contractor-pay.native, contractor-dress.log, contractor-prone.log
Your progress is scripts\.data\contractor.json and what is still to be paid is
contractor-pay.ledger: keep them for a later install, or delete them too. If nothing else of
yours uses VISE, you can also delete what "1 - VISE" put there.
An install made by Install.cmd in an earlier beta can be removed this way too (and its list,
contractor-install.json).


WHAT HAS BEEN TRIED, AND WHAT HAS NOT (13 December 2026)
-------------------------------------------------------
Played on VODKA with the game: the phone app and its tile, contracts, the made marks and their
bodyguards, cars, disguises (the clothes plugin), the pay into Buckme, the objective line and the
yacht parties (the yacht, its guests and security).
Newer, checked offline only so far (a stand-in game that runs the scripts): reading a yacht's
decks up close and settling the party onto them, the leftover-yacht clean-up, speedboat chases,
the agency's boat and inside man, the disguise's cover rules, and the fixes of this beta.
Beta 4 (16 December 2026): the underwear, roles, perks list and police law were played in the
game; uniform recognition, suspicion and keycards have been checked offline only so far.
Beta 6 (16 December 2026): ASSASSINATE (the grab from behind), taking a guard's uniform after
it and the HIDDEN IN THE BUSHES chip were played in the game. Carrying a body into bushes, the
whistle and the coin, the mansion, the app's list in a vehicle and the hat-and-glasses fix
have been checked offline only so far: tell us how they go (send vise.log).
Beta 7 (16 December 2026): the low-hedge chip and the longer wait for people to appear were
played in the game. A body in a hedge, a body in water and the mansion at its new house have
been checked offline only so far. The helper under its new name was run in VISE's own plugin
host and the installer in test folders, with and without the Drug Dealer mod's plugin; it has
not yet been played in the game without that mod installed. If the app's screen stays blank,
send contractor-pay.log and vise.log.


KNOWN ISSUES
------------
  * ASSASSINATE: the game plays its grab from behind and then they drop; there is no finishing
    move of its own yet.
  * The mansion: if the house cannot be read when you get there, the contract is void at no
    cost: send the "mansion:" lines of vise.log.
  * THE SHOWMAN (the barge) is new and rough: the barge can run aground on its way down the
    waterway, and the game may put its own cargo on the deck. If the deck cannot be cleared
    the contract is void at no cost.
  * Chapter 1: no Ammu-Nation is marked on the map yet. The objective tells you to get a
    parachute; buy one at any Ammu-Nation before you go up.
  * Prone: aiming and firing lying down are new; moving while aiming does not work.
  * Yacht parties: the game only loads a yacht's full shape when you are close, so from far off
    the party can look as if it stands above the yacht; within about 130 m it is read again and
    everyone is put on the decks. Tell us if anyone still floats (send vise.log).
  * Reloading the scripts in the middle of a contract drops that contract.
  * Keycards: most police cars are a civilian model in police colours (a police Buffalo is a
    Buffalo). Those open only when the game says the car belongs to the police. If a vehicle
    your uniform should open stays locked, send the "keycard:" lines of vise.log.
  * If the game ever closes on you, vise.log beside vodka.exe shows a line "live native
    trampoline faulted" just before: please send it, it names the call.
  * Keep some free space on the drive the game and VODKA are on (C: for most): with the drive
    full, the game and its logs cannot write.


IF SOMETHING DOES NOT SHOW
--------------------------
Read vise.log beside vodka.exe.
  * It is missing or empty after a start: VISE did not start. Is xinput1_4.dll still there?
  * No "matched target image" line: VISE did not find the game (another game build?).
  * No "contractor: loaded" line: the script did not load; the line above it says why.
  * "contractor: loaded" is there but the phone shows nothing: look for "drug_inv" lines near
    the top (the helper plugin), and in contractor-pay.log for its "helper:" line and the pay.
The mod's own readme (scripts\contractor.readme.txt) has more.


SOURCE AND CREDITS
------------------
The Contractor by ZazaTsar (c) 2026 ZazaTsar. Free and open source under the GNU General
Public License v3.0 only (LICENSE.txt), with the additional terms in ADDITIONAL-TERMS.txt: the
mod's scripts, its plugins (contractor-pay.asi, contractor-dress.asi, contractor-prone.asi),
installer and pictures.
Source code, and how to build every file of ours from it:
https://github.com/ZazaTsar/the-contractor . You may share and change it; changed copies must
stay under the same licence with their source, keep the credit "Based on The Contractor by
ZazaTsar", say they are changed, and use their own name and logo.
  * VISE, the VI Script Extender, and Luau: MIT licence, texts in files\licenses. The VISE
    helper libraries in scripts\lib (game_ui, vise_helpers and the other *_helpers) are VISE's.
  * The VISE UI kit in scripts\lib (ui_kit_draw, ui_kit_font, ui_kit_atlas.png) is VISE's too.
  * Bug fixes in beta 9 (ASSASSINATE's checks, DISGUISE TIP, the named characters list, the
    MORE page): sent in by rune. Thank you.
  * Prone, and firing while prone (scripts\lib\contractor_prone.luau, contractor-prone.asi):
    from worldsmith by worldsmithh, in Zyder's prone edition of it (GPL-3.0-or-later):
    the game's stance call, the way down and up, the timings and the three places in the
    game's code that keep a gun out of a lying person's hands. Written anew for VISE. Its
    notice is files\licenses\WORLDSMITH-NOTICE.md and stays with every copy.
  * Whole looks (contractor-dress.asi): the method of putting a person's whole look on the
    player is credited to KLVS and Z-ROX and to Modmee. Modmee is not needed for this mod.
  * contractor-helper.dll is the Drug Dealer mod's plugin, drug-inv.asi, and belongs to that
    mod; only the file's name is the Contractor's. With the Drug Dealer mod installed its own
    drug-inv.asi is used for both mods and contractor-helper.dll is not loaded (only one copy
    may run); without it, contractor-pay.asi loads contractor-helper.dll.
  * VODKA by skuza, GPL-3.0-or-later; nothing of it is in this folder.
