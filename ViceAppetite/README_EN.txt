Hunger and thirst 1.0.0 - survival mod for GTA VI (story mode, offline)
==========================================================================

Two gauges, hunger and thirst, go down with play time. What you eat and drink in the game
fills them back up. Below a third you run out of breath faster; at 0 you lose health.

Requirements
------------
   GTA VI 1.0.2.1 on PC with VISE (VI Script Extender), for example through LMB
   (Larp More Better). Tested with VISE 0.9.7.

Install
-------
1. Copy faim_soif.luau and faim_soif_config.luau, side by side, into VISE's scripts folder
   (LMB: ...\larp-more-better-...\bin\scripts\). No subfolder.
2. English texts: open faim_soif_config.luau with Notepad and set  langue = "en",
3. To SEE the gauges with frame generation: open vise.ini (bin folder), add this line at the
   end, save, and restart the game:
      frame_gen_compat = off
   Without it VISE draws nothing while frame generation is on. The mod still works: it
   notices, and writes the percentages in the game's own messages.

Update: replace faim_soif.luau and keep your faim_soif_config.luau.
Uninstall: delete both files.

In game
-------
   Eat and drink as usual. Every sip or bite gives its share: a finished drink gives +35
   thirst, a finished snack +35 hunger and +5 thirst. Items the mod does not know yet count
   half and half. At 0 you lose 2 % health every 5 seconds. Nothing goes down while paused, loading or on a mission.

   D-pad down (Down arrow or Z): show the gauges with the map.   End: keep them on screen.
   Page Up: eat. Page Down: drink (cheats; set the keys to "" to turn them off).
   Gamepad: LB + RB + D-pad up or down (not tested in the real game).

Settings (faim_soif_config.luau, applied within 2 seconds, comments in French)
------------------------------------------------------------------------------
   vitesse: speed (2.0 = twice as fast)       faim_minutes / soif_minutes: minutes from 100 to 0
   jeu_faim / jeu_soif: points per item       mortel = false: health never goes below 60 %
   effet_stamina = false: no stamina effect   missions = false: also active during missions
   jauges: "avec_carte" (with the map), "toujours" (always), "bas" (when low), "jamais" (never)
   aliments / boissons / jamais: item codes that count as food / as a drink / never

Trouble? Open vise.log and search for "faim_soif". Each consumed item leaves a line with its code.
