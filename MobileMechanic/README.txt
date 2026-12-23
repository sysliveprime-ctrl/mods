MOBILE MECHANIC 0.1.0
for GTA VI (story mode) with VODKA / VISE
Author: OfficerDoofy (Kevn1220)

Call a mechanic from your phone. He drives a van to you, gets out, and fixes up
your car right where you stand: repair, wash or refuel.

------------------------------------------------------------
REQUIREMENTS
------------------------------------------------------------
- GTA VI, game build 1.0.2.1
- VODKA with VISE 0.9.0 or newer (the mod adds a phone contact)

------------------------------------------------------------
INSTALLATION
------------------------------------------------------------
1. Open your VODKA folder (usually %LocalAppData%\VODKA).
2. Copy the "scripts" folder from this archive into it and let it merge.
   You should end up with:
     VODKA\scripts\mobile_tuning_network.luau
     VODKA\scripts\mobile_tuning_network\ringback.wav
     VODKA\scripts\mobile_tuning_network\phone_icon.png
     VODKA\scripts\mobile_tuning_network\pickup_1.wav
3. Start the game (or, if it is running, VISE loads the script by itself).
To uninstall, delete those files.

------------------------------------------------------------
HOW TO USE
------------------------------------------------------------
1. Be in or next to a vehicle, not on a mission and without a wanted level.
2. Open the phone and call "Mobile Mechanic".
3. Press Backspace to put the phone away. The call banner shows "Dialing...",
   then "Connected" while the dispatcher talks.
4. A van (Bison or Speedo) drives to you. The mechanic gets out and walks up
   to your car. A mark on the map shows where the van is.
5. A list opens with what he can do:
     Repair   - engine, body, tank and tyres, puts out a fire.
                The list shows how damaged the car is and what it costs.
     Wash     - cleans the car (also the dust).
     Refuel   - fills the tank.
   Rows you do not need are greyed out. You can buy several things in a row.
6. Choose "That's all, thanks" when you are done. He gets back into the van and
   drives off.

------------------------------------------------------------
PRICES
------------------------------------------------------------
- Call-out fee: $150 (paid first, from your bank account; it stays paid if he
  has to give up).
- Repair: $100 plus up to $900, depending on the damage. Engine, body, tank
  and burst tyres all count.
- Wash: $35 plus a little for very dirty cars. Refuel: $60.
- Everything is multiplied by the vehicle class:
    Motorcycles 0.8 | Compacts 1.0 | Sedans and vans 1.2 | SUVs 1.5
    Coupes, muscle, off-road 1.8 | Commercial 2.0 | Sports classics 5
    Sports 10 | Super 20
  So a bike costs less than a compact, and a supercar a lot more.
  The prices are paid from your bank account.

------------------------------------------------------------
GOOD TO KNOW
------------------------------------------------------------
- He will not come during a mission, with a wanted level, if you have no
  vehicle, or if you cannot pay the call-out fee. If a mission starts or you
  get a wanted level while he is with you, he leaves.
- If you drive more than 400 m away from where you called, he gives up. The
  call-out fee stays paid.
- After every job his mechanics are busy for 1 to 10 minutes (random). Calling
  again in that time is refused: you hear "we're real busy" and a busy tone.
- If no road to you can be found (the van is stuck or takes more than a
  minute), the van is put at your spot and you get a message.
- VISE has 8 phone contact slots for all mods together. This mod uses one.
- The mechanic has no work animation yet (the game does not give us one). He
  turns to the car and, for a repair, opens the hood while he works.

------------------------------------------------------------
KNOWN LIMITS
------------------------------------------------------------
- The fuel level cannot be read, so "Refuel" is always available once per visit.
- The dirt value of the game sometimes reads 0 on a dusty car. "Wash" is then
  greyed out.
- The old contact name can stay in the phone until you restart the game if you
  had an earlier test version.

------------------------------------------------------------
PLANNED
------------------------------------------------------------
- More voice lines (random per mechanic)
- A wrench icon on the map
- Work animations, if the game offers any

------------------------------------------------------------
CREDITS
------------------------------------------------------------
- Voice lines made with Voicemod.
- Ring tone and phone icon made for this mod.
- Thanks to the VODKA / VISE team for the framework.

------------------------------------------------------------
CHANGELOG
------------------------------------------------------------
0.1.0
- First release: phone contact, van and mechanic, repair / wash / refuel,
  damage and class based prices, cool-down between calls.
