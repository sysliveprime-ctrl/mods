# Credits and sources

Our code is written here. What it knows about the game was first worked out by others; this
file says what came from where, so the licence position of every part stays clear.

## Original Homestead art

The H on our screens redraws the initial from the Homestead wordmark.
The keys, wordmark and setup illustrations were made for Homestead. The house photographs
and furniture pictures in the download's Artwork folder show the game's own homes and
models: the photographs are captures of the game and the pictures are rendered from its
files. That art belongs to the game's publisher. None of it is stored in the source
repository.

## Ported, with its licence

**modsdk** (`git.gtahub.st/jack/mod-sdk`, commit `33727a4d`, MIT). `crates/homestead/src/script.rs`
follows its `game/gta6/script_tick.cpp`: the script update's address and patterns, the offsets
in it, the scope layout, and the rule for picking the game script the tick runs as.
`crates/homestead/src/natives.rs` follows its native call context and cell layout
(`core/natives.h`, `include/modsdk/native.hpp`). `crates/homestead/src/nearby.rs` takes the blip
natives' argument forms and the objective style hash from its `include/modsdk/game/blip.hpp`,
and the waypoint call form. `nearby.rs` takes
from its MAP notes that `_BLIP_SET_TEXT` reads its text through the object's +0x18; the
string's virtual call, the copy, and the title's blip styles and icons were then read from the
executable and the running game.
`notices/hud.rs` uses the tip request, status and cancellation natives identified in its
HUD notes. The type ids, field layout, literal copy and queue states were checked against
the executable and the running game.
`tools/realestate.py` starts from what its `docs/tentative-natives` (MISC, SCRIPT, INVENTORY,
ITEMDATABASE) say about the real-estate tables, the script array and the inventory and cost
natives; the record layouts in the tool were then read from the running game.
`crates/homestead/src/inventory.rs` builds the add and spend requests as its INVENTORY notes
describe typed script requests (the type hash at +0x10 of the record the struct points at),
with the add reason and the money item from `game/gta6/direct.h`; the fields, the fee and the
checking account were then read from the executable and the running game.
`inventory/stash.rs` uses the move request layout from those INVENTORY notes, checked against
the handler and the two live cash stacks in Chapter 1. `fixtures/drink.rs` uses its TASK
notes for the item interaction parameters and the live pickup for the state. `nearby.rs`'s
for-sale check uses the quantity native as those notes give it. `crates/homestead/src/doors.rs`
takes the door record's state bits and flag layers and the cells of the door natives from its
OBJECT notes, and the line probe's cells and options from `include/modsdk/game/world.hpp` (now
in `probe.rs`, which `travel.rs` also uses); the tables' layouts, the record pool and the door
ids were then read from the executable and the running game. `crates/homestead/src/presets.rs`
takes the entity-set natives' cells from its `include/modsdk/game/interior.hpp` and the set list's
place in an interior's definition from its INTERIOR notes; the pool, the id check and the active
list were then read from the executable and the running game. `nearby.rs` takes the item set
natives' cells and the list of entities near a point from its ENTITY and ITEMSETS notes.

**Home Sweet Home** (`github.com/sjackp/Home-Sweet-Home`, commit `8d5ae0e5`, MIT).
`lento.rs` adapts the chapter conditions, map and interior native calls and the appearance
arguments from the 0.3.0 preset. Homestead uses its own listing, receipt and room editor.
Both projects use the following notice.

> MIT License
>
> Copyright (c) 2026 The modsdk authors
>
> Copyright (c) 2026 Home Sweet Home contributors
>
> Permission is hereby granted, free of charge, to any person obtaining a copy of this software
> and associated documentation files (the "Software"), to deal in the Software without
> restriction, including without limitation the rights to use, copy, modify, merge, publish,
> distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the
> Software is furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all copies or
> substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING
> BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
> NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM,
> DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

`crates/homestead/src/making.rs` also follows modsdk's `game/gta6/async_natives.cpp` and
`script_types.h`: an async native is called from inside a native a game script is calling (a
carrier), because the tick's own script context has no program. `parking.rs` and `nearby.rs`
take the nearby-entities lists' layout from its `include/modsdk/game/world.hpp`.
`crates/homestead/src/marking.rs` builds the block `_ADD_DECAL_WITH_PARAMS` takes as its
`docs/tentative-natives/GRAPHICS.md` places the fields; which way a decal's width runs, what
the byte at +0x75 does for a car standing there and that a decal removed early is removed
again were then read from the running game (runs 228 to 232).
`crates/homestead/src/radios.rs` builds the settings `_PUSH_ENTITY_RADIO_OVERRIDE` takes as its
`docs/tentative-natives/AUDIO.md` places the fields, checked against this build's reader; which
models have a radio, that a station's name tunes one and that the station change native
refuses those names were read from the running game (`docs/radios.md`). That game scripts turn
the radio and stereo models on by these natives comes from the script literals of ScriptHook
VI's NativeDB (CC BY 4.0); no name from it is kept. The volume native and its cells are as
`AUDIO.md` gives them, and the text object a station's name is read from is made by the native
`docs/tentative-natives/HUD.md` describes; where its characters lie was read from the running
game.

**Kerosene** (`github.com/ACDevkit/Kerosene`, commit `2e42fa0`, MIT) and **vicehook**
(`github.com/0x000NULL/vicehook`, commit `10d4c35`, MIT). `crates/homestead/src/making.rs`
follows Kerosene's `src/spawn.cpp` and vicehook's `docs/SPAWNING.md` for the ped and vehicle
creation layouts and task types, the script context in the game's thread block, its program
function and the program's type ranges and records. The object request, task
type and result fields follow vicehook's `docs/SPAWNING.md` (run120). Native props and
parked cars in `making.rs` follow vicehook's `src/spawn.cpp` for strong task handles, relocation
and release on completion. Runs 94 to 97 verified the change of thread storage slot on the layer, the
absence of a script program in the tick and vehicle creation without holding the task.
`crates/homestead/src/overlay.rs` and its shared `layer.rs` are ported from vicehook's `src/overlay.cpp`: how the game's
window is found (this process's visible window with the largest client area), the panel's
window (topmost, layered, transparent, non-activating tool window owned by the game's), hiding
it while the game is not in front or is minimised, painting a premultiplied DIB shown with
UpdateLayeredWindow, and the thread woken by an event or every 250 ms; here it draws with GDI,
not Direct2D, in a window the size of the panel. Kerosene's `research/visuals/NOTES.md` was read
for how that overlay behaves in play (it is not in a capture of the game's own picture). That it
is made, painted and held back on a hands-off run was then seen in the running game (run110).
The names of the scenario types in `crates/homestead/src/poses.rs` and `seats.rs`, and the cells
of the call that starts one in place, are from Kerosene's `src/animations_data.inc` and
`src/animations.cpp`; which of them the player can hold was seen in the running game (sit1 to sit8). The guests and
their activities in `crates/homestead/src/party.rs` were picked by name from its
`src/models_default.inc` and `src/animations_data.inc`; what they do was seen (party1 to party5).
Their notices, each under the MIT terms quoted above:

> Copyright (c) 2026 ACDevkit and the Kerosene contributors (https://github.com/ACDevkit/Kerosene, https://kerosene.gg)

> Copyright (c) 2026 Ethan Aldrich


**vicerpf** (`github.com/0x000NULL/vicerpf`, commit `3fcd7f9`, MIT) and **bcpack-rs**
(`github.com/Ahmet-Dedeler/bcpack-rs`, commit `c23cf5c`, MIT or Apache-2.0).
`crates/homestead/src/photos.rs` follows vicerpf's `src/ttpf.rs` for how the game's picture
file lays out its chunks and index, and bcpack-rs's `src/ttpf.rs` for the order of a tile's blocks.
bcpack-rs itself is built in to unpack the pictures packed with BCPack; its decoder and tables come from
Microsoft's **silicon-rans** (`github.com/microsoft/silicon-rans`, commit `2f6827d`, MIT). Under the MIT
terms quoted above:

> Copyright (c) 2026 Ethan Aldrich

> Copyright (c) Microsoft Corporation

> Copyright (c) 2026 Ahmet Dedeler

**Kaushan Script** by Pablo Impallari and Igino Marini (SIL Open Font License 1.1). The face of the
car's name on the chop shop's banner, inside the DLL unchanged
(`crates/homestead/art/KaushanScript.ttf`).

> Copyright (c) 2011, Pablo Impallari (www.impallari.com|impallari@gmail.com),
> Copyright (c) 2011, Igino Marini. (www.ikern.com|mail@iginomarini.com),
> with Reserved Font Name Kaushan Script.
>
> This Font Software is licensed under the SIL Open Font License, Version 1.1.
> This license is copied below, and is also available with a FAQ at:
> http://scripts.sil.org/OFL
>
>
> -----------------------------------------------------------
> SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007
> -----------------------------------------------------------
>
> PREAMBLE
> The goals of the Open Font License (OFL) are to stimulate worldwide
> development of collaborative font projects, to support the font creation
> efforts of academic and linguistic communities, and to provide a free and
> open framework in which fonts may be shared and improved in partnership
> with others.
>
> The OFL allows the licensed fonts to be used, studied, modified and
> redistributed freely as long as they are not sold by themselves. The
> fonts, including any derivative works, can be bundled, embedded,
> redistributed and/or sold with any software provided that any reserved
> names are not used by derivative works. The fonts and derivatives,
> however, cannot be released under any other type of license. The
> requirement for fonts to remain under this license does not apply
> to any document created using the fonts or their derivatives.
>
> DEFINITIONS
> "Font Software" refers to the set of files released by the Copyright
> Holder(s) under this license and clearly marked as such. This may
> include source files, build scripts and documentation.
>
> "Reserved Font Name" refers to any names specified as such after the
> copyright statement(s).
>
> "Original Version" refers to the collection of Font Software components as
> distributed by the Copyright Holder(s).
>
> "Modified Version" refers to any derivative made by adding to, deleting,
> or substituting -- in part or in whole -- any of the components of the
> Original Version, by changing formats or by porting the Font Software to a
> new environment.
>
> "Author" refers to any designer, engineer, programmer, technical
> writer or other person who contributed to the Font Software.
>
> PERMISSION & CONDITIONS
> Permission is hereby granted, free of charge, to any person obtaining
> a copy of the Font Software, to use, study, copy, merge, embed, modify,
> redistribute, and sell modified and unmodified copies of the Font
> Software, subject to the following conditions:
>
> 1) Neither the Font Software nor any of its individual components,
> in Original or Modified Versions, may be sold by itself.
>
> 2) Original or Modified Versions of the Font Software may be bundled,
> redistributed and/or sold with any software, provided that each copy
> contains the above copyright notice and this license. These can be
> included either as stand-alone text files, human-readable headers or
> in the appropriate machine-readable metadata fields within text or
> binary files as long as those fields can be easily viewed by the user.
>
> 3) No Modified Version of the Font Software may use the Reserved Font
> Name(s) unless explicit written permission is granted by the corresponding
> Copyright Holder. This restriction only applies to the primary font name as
> presented to the users.
>
> 4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
> Software shall not be used to promote, endorse or advertise any
> Modified Version, except to acknowledge the contribution(s) of the
> Copyright Holder(s) and the Author(s) or with their explicit written
> permission.
>
> 5) The Font Software, modified or unmodified, in part or in whole,
> must be distributed entirely under this license, and must not be
> distributed under any other license. The requirement for fonts to
> remain under this license does not apply to any document created
> using the Font Software.
>
> TERMINATION
> This license becomes null and void if any of the above conditions are
> not met.
>
> DISCLAIMER
> THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
> EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
> MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
> OF COPYRIGHT, PATENT, TRADEMARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
> COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
> INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, OR CONSEQUENTIAL
> DAMAGES, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING
> FROM, OUT OF THE USE OR INABILITY TO USE THE FONT SOFTWARE OR FROM
> OTHER DEALINGS IN THE FONT SOFTWARE.

`crates/homestead/art/car-scrapped.png`, the banner's title, is lettered with **Pricedown** by
Typodermic. Its desktop license allows a finished picture of words and forbids the font in a mod:
only the picture is here.

[Real Garages VI v0.6.1](https://github.com/korpsicle/real-garages-vi/tree/v0.6.1)
(MIT) by korpsicle. Its design notes and Luau parking script informed the handling of
cars away from their bays and the retry of missing parts after creation in
`parking/appearance.rs`. Under the MIT terms quoted above:

> Copyright (c) 2026 korpsicle

## Native table and Windows setup

The player uses a subset of [rage.tools / vi-natives](https://github.com/ragetools/vi-natives)
as distributed in modsdk's `natives.tsv`. Homestead selects the rows it calls and keeps
hashes, handler offsets and cell counts. It removes names and type descriptions. The
SDK credits missing parameter types to GTA VI NativeDB from
[ScriptHook VI](https://github.com/modpapi/scripthook-vi), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The native table and the [WebView2 Rust bindings](https://github.com/wravery/webview2-rs)
used by setup carry these notices under the MIT terms quoted above, respectively.

> Copyright (c) 2026 rage.tools contributors

> Copyright (c) 2021 Bill Avery

The Windows calls go through Microsoft's [windows-rs](https://github.com/microsoft/windows-rs)
bindings. The locked packages and their licence notices go in `THIRD-PARTY.txt`.

## Local research data

**gta6-hash-database by NotHGM** (MIT; its `data/community-gpl` part GPL-3.0): hash to name, read
by `tools/realestate.py` when it writes tables outside this repository. The only names from it
here are the ped attributes `SA_Fatigued` and `PA_MeleeStamina`, in `docs/furniture.md`.

**vicerpf by 0x000NULL** (MIT) with **bcpack-rs** (MIT or Apache-2.0): built from source and run
outside the game by a maker, to read the catalogue's models from the user's own game files for
the card pictures `tools/render_pictures.py` renders (`docs/pictures-from-files.md`). None of
their code is in that step; the models and pictures stay outside this repository.

## Read, nothing copied

- **worldsmith by worldsmithh** (GPL-3.0-or-later with an attribution term): read to learn that
  an injected DLL works on the CNF build of larp and that the game image can be found by its
  CodeView record. The build's identity values in `image.rs` were checked against our own copy
  of the game. No code of it is here; keep it that way, or its licence applies.
- **ViceHook** and **Kerosene** (MIT; what is ported from them is above), **ViceX**,
  **scripthook-vi** (GPL-3.0-or-later), **menyoo-dx12**: read for what is possible and how
  others load. Kerosene's cash notes
  (`research/cash/NOTES.md`) gave the fact that a shop purchase calls `_INVENTORY_SPEND_ITEM`
  and that big purchases are charged to the bank; `buy.rs` was written here from that.
  menyoo-dx12's changelog suggested the earlier ped attribute probe for tiredness.
- Kerosene's [training notes](https://github.com/ACDevkit/Kerosene/blob/94fc572d2d21e67256936250e2129b6b9579b01d/research/training/NOTES.md)
  and [LeonidaPedia](https://leonidapedia.wiki/code/app?p=gamemodes&f=1F9369) helped trace
  the character layout, Fitness timers and sleep handlers for `fixtures/story/fitness.rs`.
- **save-garage** (GPL-3.0) and worldsmith's garage code: read for facts about the inventory
  (a property item under the property storage, its garage container, the garage item, cars in
  vehicle slots; the save file is an encrypted container). Each was then read from the
  running game with our own commands. No code or structure of either is here.
  Save Garage's money notes gave checking's own cash containers per tier and that the game
  spends only the first stack of each. `inventory.rs` keeps the ids: Standard and Silver match
  our chapter 3 tree and Gold our $500,000 maker run. A player's edited bank, counted as
  $4,480,000, paid $5,000 of $260,000 (2026-12-18). Black is a game item in our sweep, its
  place unverified.
  Its consumables notes said food is kept at the safehouse in `slotid_safehouse_storage`, and
  [gta6-hash-database](https://github.com/NotHGM/gta6-hash-database) (MIT) names the food items.
  `inventory/pantry.rs` keeps the ids we saw or used on our own save copies.
- The name `_INVENTORY_USE_STACKABLE_ITEM` is from the modsdk project's native table (MIT). Its
  request was read from the executable and tried on save copies.
- **ViceGarage** (`github.com/vicegarage/vicegarage`, commit `e01551e`, no licence): read for
  facts about the game's garage system (property tables, parking points, slot names, spot
  lists, zone entry, car park fill), studied in `docs/garages.md`. Its hook sites were checked
  on our executable. Read again at commit `f964aee` (0.4.5, MIT) for what it shares with
  Homestead: how many slots of a car it accepts, its first garage's id and the sizes it writes for
  the delivery app's lists, which `spaces.rs` writes too. No code or structure of it is here.
- worldsmith's decals on a car: read for facts (that a setting's pictures are asked for before
  a decal of it is laid, what it gives the block's depth, alpha, lifetime and bytes, and the
  ids of the settings scripts lay). Each was then seen in the running game (runs 227 to 229).
  The ids are in the tables' folder (`marks.tsv`), not here. No code or structure of it is here.
- `crates/homestead/src/ui.rs`: the UI app manager's and event hub's layouts were read from
  the executable here; scripthook-vi's native database gave facts only (which natives scripts
  poll the hub with). No code or structure of it is here.
- [Wardrobe Studio 1.0.5](https://github.com/SirReborn/wardrobe-studio/releases/tag/v1.0.5)
  by SirReborn. We checked its pause selection event for compatibility.
  `fixtures/studio.rs` can signal that version's existing per-process pause selection event.
  Homestead includes no Wardrobe Studio code or assets.
- **larp-more-better Universal 0.6.2 and 0.6.3** (GPL-3.0). The running launchers' logs
  identified a replacement for the game's lock. We measured its entry and destination on
  private copies. Homestead calls the game entry as installed. No launcher code or
  structure was ported.
- PandaMart v5.2.1 pointed to map pinning during exercise.
  We measured the failed lookup, result cells, handler sites and workout lifecycle on stock
  LarpCity. No code, data or structure from PandaMart or VODKA is included.
- [LeonidaPedia](https://leonidapedia.wiki)'s decompiled script listing (no licence stated): read for
  how the story opens the mirror of a safehouse and how long its pages may load. Every offset was checked in our own copy of the
  scripts. For `robbery.rs` it showed the state flag of a gang that is gone, whose effect was then seen in
  private runs, and which mission claims Vespucci Mansion. No text or code of it is included.
- `crates/homestead/src/fixtures`: Kerosene's wardrobe notes gave leads on inventory slots
  and the difference between equip flags and appearance. Our measurements on copies verified
  the item records, interaction handles, sleep task and clock. No source was ported.
- `crates/homestead/src/fixtures/story.rs`: Kerosene's `src/native_wardrobe.cpp` (MIT) and Leonida Outfitters
  2.1.1 (Wardrobe Studio's later name, all rights reserved) were read to find out why a wardrobe with
  thousands of clothes closed again. No code of either is here.
- `crates/homestead/src/fixtures/shower/clothes.rs`: Kerosene's wardrobe notes (MIT) said which calls
  load an outfit collection and put it on a ped. The task type and the looks were found in the game.
- `crates/homestead/src/partner/doings.rs`: Kerosene's scenario list (MIT) gave leads on what a
  resident can do. Each one used was watched in the game first: one was not what the list says.
- `crates/homestead/src/fixtures/shower.rs`: Kerosene's scenario list (MIT) named the beach
  shower's scenario, and modsdk's `natives.tsv` (MIT) its natives. scripthook-vi's native database
  gave facts only (argument counts). The attached point, the clear post and every offset were
  found here by private runs. No source was ported.
- **VIper** (`github.com/viper-community/viper`, commit `562e79ba`, GPL-3.0). Leads on game
  entry points, shader parameters, buffer and texture layouts only. Checked on the known
  executable and in private runs. Homestead constructs its own meshlets, materials and
  instance drawables. No VIper code or structure is included.
- **mod-sdk**, **Kerosene**, **vicehook** (MIT), **ViceX**, **WorldSmith**, **scripthook-vi**
  (GPL-3.0), **PandaMart** and **menyoo-dx12**: read for how each reads a controller and keeps
  the game from reacting (`docs/controller.md`). The home editor's controller was written here. The
  game's list of input actions was found in our own copy of the executable; the names in
  **gta6-hash-database** (MIT) helped tell which entries are the sticks'. No code was ported.
- **ViceGarageBoats** (`github.com/vicegarage/ViceGarageBoats`, commit `52a6b13`, MIT), XTBK's **Marina:
  Boats & Docks** 1.0 (no licence) and **Brian's Boatworks & Marina** 1.2.4 (closed, its page only):
  read for how boats behave at a dock and what players expect of one. The mooring calls were found
  in our own copy of the game's scripts and measured in private runs. No code, data or structure
  from them is included.
- **gta6-native-db**: its README forbids reading by AI tools. It is not read and not used.
  (On 2026-12-11 a session listed its folder and its table's first lines before it had read
  this line; nothing was taken from it.)

Rule for new work: port from MIT sources and say so above; from GPL sources take facts about
the game (an address, an id, a layout) and verify them, never code or structure.
