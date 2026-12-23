-- Contractor: disguises taken from a body (VISE Luau script, GTA VI 1.0.2.1, for VODKA; goes with
-- contractor.luau). Stand over someone you have knocked out or killed and take their clothes: you
-- wear them, the police lose your description (every star comes off), and for a few minutes a
-- quiet file's mark does not make you. One body gives one disguise. The cover is blown by a new
-- wanted level (a crime seen in the new clothes), or by a bodyguard detail seeing through it and
-- drawing on you: then the police have your new clothes and the stars you had come back.
--
-- The rule: you can only wear the clothes of your own sex, as in Hitman: women's for Lucia, men's
-- for Jason. The game lists what a body has on, garment by garment (kit, colour variant and
-- category: T-shirt, trousers, shoes...), the same pieces it makes the leads' looks of, and the
-- plugin contractor-dress.asi (version 6) puts those very garments on you over your own body, head
-- and hair, the way the game's wardrobe does. Clothes are cut for one body, so nothing is guessed:
-- a body of the other sex, or one whose clothes are all one piece (nothing listed), has no prompt
-- and gives nothing; the first time you stand over one, a tip says why.
-- A floating TAKE DISGUISE prompt shows over a body you can take clothes from; press its button,
-- or hold the key. Hold the key with nobody down near you to get your own clothes back. The key
-- and buttons below are the defaults: the Contractor app's CONTROLS page sets them in the game.
--
-- Edit CONFIG and save: the file reloads while the game runs.
local CONFIG = {
	enabled = true,
	key = 0x42,            -- Windows key code held over the body: B (K is "look down" on
	                       -- VODKA's keyboard). 0 = none
	pad = { 0xD1, 0xD2 },  -- controller buttons held together, as the helper plugin reads them: both
	                       -- sticks pressed in (0xCB to 0xCE the D-pad, 0xC3 A/Cross). {} = none
	hold = 0.7,            -- seconds it is held
	reach = 3.5,           -- metres from the body: the prompt shows from here, before the game's
	                       -- own OPEN (loot) one, which needs you closer
	prompt_height = 0.9,   -- metres above the body the prompt floats (OPEN sits on the body)
	prompt = true,         -- the game's floating button prompt over a body in reach
	tap = { 0xC6 },        -- one press over the body takes the clothes, as the helper plugin reads it: Y /
	                       -- Triangle, the floating prompt's button. On any other the prompt is left
	                       -- off (it can only show Y) and a tip names the button instead. {} = none
	tap_key = 0,           -- the same press on the keyboard (0 = none)
	back_hold = 2.0,       -- seconds the key is held with nobody down near you: your own clothes
	                       -- back (0 = never)
	seconds = 0,           -- how long the cover of a disguise lasts: 0 = until someone sees through it
	                       -- (a crime seen in the clothes, a bodyguard who makes you); or seconds
	stars_off = 5,         -- wanted stars a disguise takes off (5: all of them)
	keep_last = false,     -- true: never the last one (the police still search the area)
	stars_back = true,     -- a blown cover brings back the stars you had when it began
	cooldown = 75,         -- seconds after a disguise goes on before you can take another
	debug = true,
}

local TAG = "contractor: cover: "
if not vise.native.available() then
	vise.log(TAG .. "natives unavailable; idle")
	return
end
local N = vise.native.call
local G = type(vise.gameui) == "table" and vise.gameui or nil

-- The game's garment categories (the category of a kit a ped wears) that have a name, and the
-- names in words.
local CAT = {
	[0xB8F8D0AE] = "bandanas", [0x96B79275] = "bodice", [0x777EC6EF] = "boots", [0xE42FA6F7] = "bracelets",
	[0xA997270C] = "bras", [0xE067789F] = "dress", [0xAC641C9A] = "gilets", [0xEABE0032] = "gloves",
	[0x9925C067] = "hats", [0x70D4BE6A] = "hoodies", [0xB82D0DBA] = "jackets", [0x7505EF42] = "masks",
	[0x284F1925] = "necklaces", [0x1D4C528A] = "pants", [0xD49A5421] = "shades", [0x1B3E549C] = "shirts",
	[0xD7C6BADD] = "shoes", [0x917311A8] = "shorts", [0xA0E3AB7F] = "skirts", [0x7B420F92] = "socks",
	[0x690FFEE0] = "sweatshirts", [0x1FA32872] = "swimsuit", [0x3F50F104] = "tanktops", [0xB7174333] = "tshirts",
	[0x485EE834] = "vests",
}
local WORD = {
	jackets = "jacket", tshirts = "T-shirt", shirts = "shirt", tanktops = "tank top", sweatshirts = "sweatshirt",
	hoodies = "hoodie", bodice = "corset top", vests = "vest", gilets = "gilet", bras = "bra top",
	dress = "dress", swimsuit = "swimsuit", pants = "trousers", shorts = "shorts", skirts = "skirt",
	shoes = "shoes", boots = "boots", hats = "hat", shades = "shades", necklaces = "necklace",
	bracelets = "bracelet", bandanas = "bandana", gloves = "gloves", masks = "mask", socks = "socks",
}

local clock, scan_at = 0, 0
local player, px, py, pz = nil, 0, 0, 0
local people, order = {}, {}    -- everyone seen near you: handle -> { used, female, pieces }, oldest first
local taken = {}                -- bodies already used for a disguise (kept when `people` forgets them)
local late = nil                -- a change the plugin did not answer in time (its answer may still come)
local grace = 0                 -- until then, stars the game puts back after a disguise are cleared again
local body, told = nil, nil     -- the body in reach you can take clothes from, and the one the hint was for
local held = 0
local cover, stars_then = 0, 0  -- when the cover ends, and the stars left you when it began
local stars_had = 0             -- the stars you had before the disguise
local tip = nil
local change = nil              -- a change of clothes under way
-- The contract's bodyguards (contractor.luau says who they are): their clothes make you one of them.
local GUARD = {}
local GUEST = {}                -- a yacht party's guests (from the main script), as GUARD

-- A handle as text for the event bus (handles are 16 raw bytes), and back.
local function hex(h)
	return (string.gsub(h, ".", function(c)
		return string.format("%02x", string.byte(c))
	end))
end
pcall(vise.events.on, "contractor_guests", function(list)
	GUEST = {}
	if type(list) == "table" then
		for _, x in list do
			if type(x) == "string" then
				GUEST[x] = true
			end
		end
	end
end)
-- An inside man with a spare uniform (lib\contractor_kit.luau): his clothes can be taken while he stands.
local STASH = {}
pcall(vise.events.on, "contractor_stash", function(list)
	STASH = {}
	if type(list) == "table" then
		for _, x in list do
			if type(x) == "string" then
				STASH[x] = true
			end
		end
	end
end)
pcall(vise.events.on, "contractor_crew", function(list)
	GUARD = {}
	if type(list) == "table" then
		for _, x in list do
			if type(x) == "string" then
				GUARD[x] = true
			end
		end
	end
end)

-- The key and buttons: CONFIG's, or what the app's CONTROLS page set (contractor.luau says, and
-- it is kept here for the next load).
local KEYS = nil
do
	local ok, lib = pcall(require, "contractor_keys")
	KEYS = ok and type(lib) == "table" and lib or nil
end
-- Roles and the body left in its underwear (lib\contractor_roles.luau).
local ROLES = nil
do
	local ok, lib = pcall(require, "contractor_roles")
	ROLES = ok and type(lib) == "table" and lib or nil
end
-- The disguise on screen: its perks as the game lists what you pick up, and a buff chip while you
-- wear it (lib\contractor_buff.luau, drawn with the VISE UI kit's drawing layer).
local BUFF = nil
do
	local ok, lib = pcall(require, "contractor_buff")
	BUFF = ok and type(lib) == "table" and lib.available() and lib or nil
end
-- A chip for a few seconds (contractor_moves.luau: hidden in a bush, a body hidden).
pcall(vise.events.on, "contractor_note", function(t)
	if BUFF ~= nil and type(t) == "table" and type(t.name) == "string" then
		BUFF.note(t.name, t.text, t.icon, t.secs)
	end
end)
-- The rules of the disguise system, switched in the admin panel (F9; lib\contractor_admin.luau).
local RULES = { suspicion = true, police_law = true, keycards = true, marked_cars = true }
local ADMIN = nil
do
	local ok, lib = pcall(require, "contractor_admin")
	ADMIN = ok and type(lib) == "table" and lib or nil
end
-- Suspicion for every disguise: the senior ones of its kind see through it (lib\contractor_watch.luau).
local WATCH = nil
do
	local ok, lib = pcall(require, "contractor_watch")
	WATCH = ok and type(lib) == "table" and lib or nil
end
-- Which vehicle a keycard opens, by the game's name for its model (lib\contractor_vehicles.luau).
local VEH = {}
do
	local ok, lib = pcall(require, "contractor_vehicles")
	if ok and type(lib) == "table" then
		for name, kind in lib do
			for _, s in { name, string.upper(name) } do
				local okj, h = pcall(vise.joaat, s)
				if okj and type(h) == "number" then
					VEH[bit32.band(h, 0xFFFFFFFF)] = kind
				end
			end
		end
	end
end
local bind = { key = { CONFIG.key }, pad = CONFIG.pad, tap_pad = CONFIG.tap, tap_key = { CONFIG.tap_key } }
local function use_keys(t)
	if KEYS == nil then
		return
	end
	t = type(t) == "table" and t or {}
	bind.key = KEYS.parse(t.dis_key ~= nil and t.dis_key or { CONFIG.key })
	bind.pad = KEYS.parse(t.dis_pad ~= nil and t.dis_pad or CONFIG.pad)
	bind.tap_pad = KEYS.parse(t.tap_pad ~= nil and t.tap_pad or CONFIG.tap)
	bind.tap_key = KEYS.parse(t.tap_key ~= nil and t.tap_key or { CONFIG.tap_key })
end
-- The game's floating prompt is used while the tap button is Y, the one it shows.
local function world_prompt()
	return KEYS == nil or (#bind.tap_pad == 1 and bind.tap_pad[1] == 0xC6)
end
local tapped = false
do
	local ok, kept = pcall(vise.storage.get, "keys")
	use_keys(ok and kept or nil)
end
pcall(vise.events.on, "contractor_keys", function(t)
	use_keys(t)
	pcall(vise.storage.set, "keys", type(t) == "table" and t or {})
end)
-- The app's OPTIONS page (contractor.luau): the "... to take their clothes." tip on or off. Kept here
-- too, for a load before contractor.luau says it.
local tip_on = true
do
	local ok, kept = pcall(vise.storage.get, "options")
	if ok and type(kept) == "table" and kept.disguise_tip == false then
		tip_on = false
	end
end
pcall(vise.events.on, "contractor_options", function(t)
	if type(t) == "table" then
		tip_on = t.disguise_tip ~= false
		pcall(vise.storage.set, "options", { disguise_tip = tip_on })
	end
end)
pcall(vise.events.emit, "contractor_options_ask", 0)
local asked = false
-- "B (or LS + RS on the controller)", as the key and buttons are now.
local function how()
	local k = KEYS and KEYS.name(bind.key)
	local p = KEYS and KEYS.name(bind.pad)
	if KEYS == nil then
		return "B (or both sticks pressed in)"
	end
	return (k or p or "the key") .. ((k and p) and (" (or " .. p .. " on the controller)") or "")
end
-- "Press X, or hold B ..." when a tap button is set.
local function tap_words()
	local t = {}
	for _, l in { bind.tap_pad, bind.tap_key } do
		local n = KEYS and KEYS.name(l)
		if n ~= nil then
			t[#t + 1] = n
		end
	end
	return #t > 0 and ("Press " .. table.concat(t, " or ") .. ", or hold ") or "Hold "
end

local held_back = 0             -- how long the key is held with nobody down near you
local body_why = nil            -- why the body in reach gives nothing you can wear (nil: it does)
local refused_on, refused_until = nil, 0   -- the last body you were told no about, and till when
local next_change = 0           -- when another disguise can be taken (CONFIG.cooldown)
local prompt, prompt_on = nil, nil  -- the floating prompt, and the body it is on
local prompt_failed = nil
local Prompt = nil
do
	local ok, lib = pcall(require, "prompt_helpers")
	Prompt = ok and type(lib) == "table" and lib or nil
end
-- contractor-dress.asi's block (see that plugin): found by its mark at one of four addresses.
local DRESS_SPOTS = { 0x5D0000000000, 0x4D0000000000, 0x3D0000000000, 0x2D0000000000 }
local dress_at = nil
local ask_id = math.random(1, 1000000)

local function log(text)
	vise.log(string.sub(TAG .. text, 1, 250))
end
local function yes(v)
	return v == true or (type(v) == "number" and v ~= 0)
end
local function ask(name, sig, ...)
	local ok, v = pcall(N, name, sig, ...)
	return ok and yes(v)
end
local say
-- The cover is blown: the police have the new clothes, and the stars you had come back.
local roles_off
local function blow(why)
	if roles_off ~= nil then
		roles_off()
	end
	if cover <= 0 then
		return
	end
	cover = 0
	if BUFF ~= nil then
		BUFF.state("SEEN THROUGH", true)
	end
	pcall(vise.events.emit, "contractor_cover", 0)
	local now = 0
	local ok, n = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player)
	if ok and type(n) == "number" then
		now = n
	end
	if CONFIG.stars_back and stars_had > now then
		pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", player, stars_had)
		say(string.format("Your cover is blown: %s. The police have your new clothes: %d %s back.", why, stars_had,
			stars_had == 1 and "star" or "stars"), 7)
	else
		say("Your cover is blown: " .. why .. ".", 6)
	end
	log("cover blown: " .. why)
end
-- The police called to a hit (the main script's heat on the kill): the hit's own response, not
-- someone seeing through the disguise, so the cover holds and those stars stand.
pcall(vise.events.on, "contractor_heat", function(n)
	if cover > 0 and type(n) == "number" then
		stars_then, stars_had = math.max(stars_then, n), 0
		grace = 0
	end
end)
pcall(vise.events.on, "contractor_blown", function(why)
	blow(type(why) == "string" and why or "someone made you")
end)
function say(text, secs)
	log(text)
	if G ~= nil then
		if tip ~= nil then
			pcall(G.cancel, tip)
		end
		local ok, id = pcall(G.notice, "tip", "", text, nil, secs or 6)
		tip = (ok and type(id) == "number") and id or nil
	end
end
-- The game's own notification card, for a "no" you asked for (the help box if it cannot be shown).
local function card(text)
	log(text)
	local ok, id = false, nil
	if G ~= nil then
		ok, id = pcall(G.notice, "card", "DISGUISE", text, nil, 6)
	end
	if not ok or id == nil or id == false then
		say(text, 6)
	end
end
local function wanted()
	local ok, n = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player)
	return (ok and type(n) == "number") and n or 0
end

-- ---- The law in a disguise ----
-- Police clothes: the police's own crime reports are off (contractor_roles.luau: their ground is
-- open, stations and impound lots too) and small crimes are overlooked; the law is kept here: hurt an
-- officer, or let the police see you hurt a second person (within LAW_WINDOW seconds), and the cover
-- is blown. Any clothes: a car the police are looking for gives you stars as you get in; when no
-- officer near you sees it, the stars are held back and the car is marked: the cover holds until an
-- officer sees you in it, and the car stops mattering when you leave it.
local LAW_WINDOW = 120
local watch = { seen = {}, counted = {}, witnessed = {}, hp = {} }
local hot = nil              -- the marked car you are in: { car = handle, stars = n }
local overlooked = false     -- the "small crimes" tip was given (once a disguise)
local function law_reset()
	watch = { seen = {}, counted = {}, witnessed = {}, hp = {} }
	hot, overlooked = nil, false
end
local function police_now()
	return ROLES ~= nil and ROLES.kind_now() == "police"
end
local function set_stars(n)
	if n <= 0 then
		pcall(N, "PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", player)
	else
		pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", player, n)
	end
end
-- An officer near you (standing, alive) who sees you.
local function cop_sees()
	for _, h in order do
		local p = people[h]
		if h ~= player and p ~= nil and not p.downed and ask("PED::_IS_PED_A_COP", "h->b", h)
			and not ask("ENTITY::IS_ENTITY_DEAD", "h->b", h)
			and ask("PED::_CAN_PED_SEE_TARGET_ENTITY", "h,h->b", h, player) then
			return true
		end
	end
	return false
end
local function car_now()
	if not ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", player, false) then
		return nil
	end
	local ok, v = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", player, false)
	return (ok and type(v) == "string" and vise.native.handle_valid(v)) and v or nil
end
-- The disguise's vehicle keycard: the vehicle you get into is checked once; one of its kind's (or of the
-- workplace of the person whose clothes these were) is unlocked, needs no hotwiring and is yours, so
-- taking it is no crime. Every vehicle checked is logged (to learn the game's names for more of them).
local keycard_of, keycard_info = nil, nil
local keyed, checked, keyed_at = {}, {}, -100
local POLICE_FACTION = { [0x3F0DC507] = true, [0x639CCD75] = true }
local function u32(v)
	return type(v) == "number" and bit32.band(v, 0xFFFFFFFF) or 0
end
local function vehicle_kind(v)
	local okm, key = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", v)
	local disp = 0
	if okm and type(key) == "string" then
		local okd, d = pcall(N, "VEHICLE::GET_DISPLAY_NAME_FROM_VEHICLE_MODEL", "u64->u32", key)
		disp = okd and u32(d) or 0
	end
	local okf, f = pcall(N, "ENTITY::_GET_ENTITY_FACTION", "h->u32", v)
	local fac = okf and u32(f) or 0
	local mine = keycard_info ~= nil and keycard_info.faction or 0
	local k = VEH[disp]
	if type(k) == "string" and string.sub(k, -1) == "?" then
		-- A police (or military) version of a civilian model: theirs only when the game says so.
		k = string.sub(k, 1, -2)
		local theirs = (k == "police" and POLICE_FACTION[fac]) or (fac ~= 0 and (fac == mine
			or (keycard_info ~= nil and fac == keycard_info.law)))
		if not theirs then
			k = nil
		end
	end
	local own = fac ~= 0 and fac == mine
	return k, own, tostring(key), disp, fac
end
local function unlock(v)
	pcall(N, "VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", v, 1)
	pcall(N, "VEHICLE::SET_VEHICLE_NEEDS_TO_BE_HOTWIRED", "h,b->", v, false)
	pcall(N, "VEHICLE::SET_VEHICLE_HAS_BEEN_OWNED_BY_PLAYER", "h,b->", v, true)
	pcall(N, "VEHICLE::SET_VEHICLE_IS_STOLEN", "h,b->", v, false)
	pcall(N, "VEHICLE::SET_VEHICLE_IS_WANTED", "h,b->", v, false)
	keyed[v], keyed_at = true, clock
end
local function keycard()
	if keycard_of == nil then
		return
	end
	local v = nil
	local ok, e = pcall(N, "PED::GET_VEHICLE_PED_IS_ENTERING", "h,b->h", player, false)
	if ok and type(e) == "string" and vise.native.handle_valid(e) then
		v = e
	end
	v = v or car_now()
	if v == nil then
		return
	end
	if keyed[v] then
		keyed_at = clock
		return
	end
	if checked[v] then
		return
	end
	checked[v] = true
	local kind, own, key, disp, fac = vehicle_kind(v)
	local yours = own or (kind ~= nil and keycard_of.opens[kind] == true)
	log(string.format("keycard: vehicle %s, name %08x, faction %08x: %s%s", key, disp, fac, tostring(kind),
		yours and (own and " (their workplace's): opened" or ": opened") or ": not yours"))
	if yours then
		unlock(v)
		say("Your keycard opens it: no hotwiring, and it is yours to take.", 4)
	end
end
-- Blown by the law: at least `least` stars.
local function blow_law(why, least)
	stars_had = math.max(stars_had, least)
	blow(why)
	if wanted() < least then
		set_stars(least)
	end
end
-- Police clothes: who you hurt (someone hurt before they were first seen here does not count).
local function police_watch()
	for _, h in order do
		local p = people[h]
		if h ~= player and p ~= nil and not p.used and not watch.counted[h] then
			local okh, hp = pcall(N, "ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
			hp = (okh and type(hp) == "number") and hp or nil
			local before = watch.hp[h]
			watch.hp[h] = hp
			-- Hurt now: the game says you damaged them and their health fell since the last look.
			local hit = ask("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", h, player, true, true)
				and hp ~= nil and before ~= nil and hp < before
			if not watch.seen[h] then
				watch.seen[h] = true
				watch.counted[h] = hit or nil
			elseif hit then
				watch.counted[h] = true
				if ask("PED::_IS_PED_A_COP", "h->b", h) then
					blow_law("you attacked a police officer", 3)
					return
				elseif cop_sees() then
					local n = 1
					for _, t in watch.witnessed do
						if clock - t <= LAW_WINDOW then
							n += 1
						end
					end
					table.insert(watch.witnessed, clock)
					if n >= 2 then
						blow_law("the police saw you hurt people", 2)
						return
					end
					say("An officer saw that. Hurt someone else in front of the police and they will know you are no cop.", 7)
				end
			end
		end
	end
end
-- New stars while the cover holds: held back (a marked car nobody saw you take; a small crime in police
-- clothes), or not (false: the cover is blown).
local function law_hold(stars)
	local car = car_now()
	if RULES.keycards and ((car ~= nil and keyed[car]) or clock - keyed_at < 6) then
		-- Your keycard's vehicle: taking it is no crime.
		set_stars(stars_then)
		log("keycard: " .. stars .. " stars for taking it held back (it is yours)")
		return true
	end
	if RULES.marked_cars and car ~= nil and not cop_sees() then
		if hot == nil or hot.car ~= car then
			hot = { car = car, stars = stars }
			say("This car is marked by the police. Nobody saw you get in: your cover holds until an officer sees you in it.", 8)
			log("marked car: " .. stars .. " stars held back until an officer sees you in it")
		else
			hot.stars = math.max(hot.stars, stars)
		end
		set_stars(stars_then)
		return true
	end
	if police_now() and RULES.police_law then
		set_stars(stars_then)
		log("police clothes: a small crime overlooked (" .. stars .. " stars)")
		if not overlooked then
			overlooked = true
			say("Officers let that go. Hurting an officer, or hurting people in front of them, will not be.", 7)
		end
		return true
	end
	return false
end
-- Suspicion (lib\contractor_watch.luau): what you do where they see it, and who sees through you.
local watched_at = 0
local function suspicion()
	local dt = watched_at > 0 and math.min(1, clock - watched_at) or 0.25
	watched_at = clock
	local okv, speed = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", player)
	local running = okv and type(speed) == "number" and speed > 4.5 and ask("PED::IS_PED_ON_FOOT", "h->b", player)
	local raised = KEYS ~= nil and (KEYS.held({ 0xC9 }) or KEYS.held({ 0x02 })) or false
	local function gone(h)
		local p = people[h]
		return (p ~= nil and p.downed == true) or ask("ENTITY::IS_ENTITY_DEAD", "h->b", h)
	end
	local over = false
	for _, h in order do
		if not over and gone(h) then
			local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
			over = ok and type(x) == "number" and type(y) == "number" and type(z) == "number"
				and (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2 < 9
		end
	end
	local ok, who, cop = pcall(WATCH.tick, dt, { player = player, x = px, y = py, z = pz, raised = raised,
		running = running, over = over }, order, gone)
	if not ok then
		log("suspicion: " .. tostring(who))
	elseif who ~= nil then
		blow_law(who .. " saw through your disguise", cop and 2 or 1)
	end
end
-- The marked car: an officer who sees you in it blows the cover; out of it, it no longer matters.
local function hot_watch()
	if hot == nil then
		return
	end
	if car_now() ~= hot.car then
		hot = nil
		log("marked car: you left it")
	elseif cop_sees() then
		local n = hot.stars
		hot = nil
		blow_law("an officer saw you in a marked car", n)
	end
end
local function down(vk)
	if type(vk) ~= "number" or vk <= 0 or vk > 255 then
		return false
	end
	local ok, d = pcall(vise.input.is_key_down, vk)
	return ok and d == true
end
local function pressed()
	if KEYS ~= nil then
		return KEYS.held(bind.key) or KEYS.held(bind.pad)
	end
	if down(CONFIG.key) then
		return true
	end
	if type(CONFIG.pad) ~= "table" or #CONFIG.pad == 0 then
		return false
	end
	for _, vk in CONFIG.pad do
		if not down(vk) then
			return false
		end
	end
	return true
end

-- Which of the two the player is: 0 Lucia, 1 Jason, nil anyone else (no disguises).
local function build()
	local ok, i = pcall(N, "PLAYER::GET_PLAYER_INDEX", "->i32")
	local ok2, who = pcall(N, "PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", ok and i or 0)
	who = (ok2 and type(who) == "number") and bit32.band(who, 0xFFFFFFFF) or 0
	if who == 0xD058819F then
		return 0, "d058819f"
	elseif who == 0x072B3FF4 then
		return 1, "072b3ff4"
	end
	return nil
end

-- The dress plugin's answers: nil when it is not there (or not ready: game not found, key routine not its own).
local function dress_state()
	if dress_at == nil then
		for _, at in DRESS_SPOTS do
			local ok, b = pcall(vise.memory.read, at, 8)
			if ok and b ~= nil and buffer.tostring(b) == "CNTRDRS1" then
				dress_at = at
				break
			end
		end
		if dress_at == nil then
			return nil
		end
	end
	local ok, b = pcall(vise.memory.read, dress_at, 0x40)
	if not ok or b == nil or buffer.len(b) < 0x40 then
		return nil
	end
	return {
		as = string.match(buffer.readstring(b, 0x30, 16), "^[%w_]+") or "",
		answered = buffer.readu32(b, 0x0C),
		version = buffer.readu32(b, 0x08),
		result = buffer.readu32(b, 0x14),
		body = buffer.readu32(b, 0x18),
		clothes = buffer.readu32(b, 0x1C),
		ready = buffer.readu32(b, 0x20) == 1 and buffer.readu32(b, 0x24) == 1,
	}
end

-- Asks the plugin (vise.log lines it reads); the answer comes in tick_change.
local function next_id()
	-- Never the number answered last (the plugin skips that one): a reloaded script starts again.
	local st = dress_state()
	if st ~= nil and st.answered >= ask_id then
		ask_id = st.answered
	end
	ask_id = ask_id % 4000000000 + 1
	return ask_id
end
if ROLES ~= nil then
	ROLES.init({ log = log, ask = ask, dress_state = dress_state, next_id = next_id })
end
local function dress_ask(who, what)
	local id = next_id()
	vise.log("contractor_dress: " .. id .. " " .. who .. " " .. what)
	return id
end
-- The pieces to wear ("kit:variant"), eleven to a line (a vise.log line holds 256 characters):
-- "add" lines first, then the "wear" line the plugin starts on (plugin version 6).
local function dress_wear(who, pieces)
	local id = next_id()
	local i = 1
	while #pieces - i + 1 > 11 do
		vise.log("contractor_dress: " .. id .. " " .. who .. " add " .. table.concat(pieces, " ", i, i + 10))
		i += 11
	end
	vise.log("contractor_dress: " .. id .. " " .. who .. " wear " .. table.concat(pieces, " ", i, #pieces))
	return id
end

-- ---- What a body wears, garment by garment ----
-- The game lists the kits a ped has on (PED::_GET_EQUIPPED_ITEM_KIT_DATA_FOR_PED: a script array,
-- count at +0x08, entry size at +0x10, entries from +0x28: kit, variant, category, look). The
-- "managed" kits are the body's own (head, hair, skin, eyes); the rest are garments. People in the
-- street wear separate garments as the leads do (13 Dec 2026); a few are one piece, and their kits
-- have no category.
local LEAD_ONLY = { [0xA3F0DB54] = true, [0x97C8F4C1] = true, [0xFA521FA8] = true }  -- in every outfit of the
                                                    -- leads and on nobody else: kept from what you wear
local SKIP = { [0x1B2AE76C] = true }                -- piercings: they stay with the body they are in

local function garments(ped)
	local list = {}
	local ok, at = pcall(N, "PED::_GET_EQUIPPED_ITEM_KIT_DATA_FOR_PED", "h->u64", ped)
	at = ok and tonumber(at) or nil
	if at == nil or at < 0x10000 then
		return list
	end
	local ok2, head = pcall(vise.memory.read, at, 0x28)
	if not ok2 or head == nil or buffer.len(head) < 0x28 then
		return list
	end
	local n, size = buffer.readu32(head, 8), buffer.readu32(head, 0x10)
	if n == 0 or n > 200 or size < 12 or size > 64 then
		return list
	end
	for i = 0, n - 1 do
		local ok3, e = pcall(vise.memory.read, at + 0x28 + i * size, 12)
		if ok3 and e ~= nil and buffer.len(e) >= 12 then
			local kit = buffer.readu32(e, 0)
			if kit ~= 0 and not ask("MISC::_IS_KIT_MANAGED", "u32->b", kit) then
				local okc, cat = pcall(N, "MISC::_GET_KIT_CATEGORY", "u32->u32", kit)
				cat = (okc and type(cat) == "number") and bit32.band(cat, 0xFFFFFFFF) or 0
				if cat ~= 0 then
					table.insert(list, { kit = kit, var = buffer.readu32(e, 4), cat = cat })
				end
			end
		end
	end
	return list
end

-- A body's clothes as pieces to wear, and in words ("T-shirt, shorts, shoes"); nil when there is
-- nothing to take (one-piece clothes: fewer than two garments listed).
local function clothes_of(ped)
	local pieces, words, seen = {}, {}, {}
	for _, g in garments(ped) do
		if not SKIP[g.cat] and #pieces < 30 then
			table.insert(pieces, string.format("%08x:%08x", g.kit, g.var))
			local name = CAT[g.cat]
			if name ~= nil and not seen[name] then
				seen[name] = true
				table.insert(words, WORD[name] or name)
			end
		end
	end
	if #pieces < 2 then
		return nil
	end
	return pieces, table.concat(words, ", ")
end

-- Down: dead, dying, or knocked out. The game has several states for a body that is down and not
-- dead (each checked in the game's code to take the ped alone, 13 Dec 2026): "knocked out" is one
-- narrow life state, so the others count too.
local function is_down(h)
	return ask("ENTITY::IS_ENTITY_DEAD", "h->b", h) or ask("PED::WAS_PED_KNOCKED_OUT", "h->b", h)
		or ask("PED::IS_PED_INCAPACITATED", "h->b", h) or ask("PED::_IS_INCAPACITATED", "h,b,b->b", h, false, false)
		or ask("PED::_IN_DOWNED_MOTION_STATE", "h->b", h)   -- (never TASK::IS_PED_IN_WRITHE: it crashes the game)
		or ask("PED::IS_PED_FATALLY_INJURED", "h->b", h) or ask("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
end

-- Down, or put down and still on the ground: a knock-out stops reading as any of the game's down
-- states after a while (health state 0, full health) though they lie there until they get up.
-- Someone lying ragdolled for 2 seconds counts too (put down while you were not near).
local function still_down(h)
	local p = people[h]
	if is_down(h) then
		if p ~= nil then
			p.downed = true
		end
		return true
	end
	if p == nil then
		return false
	end
	local rag = ask("PED::IS_PED_RAGDOLL", "h->b", h)
	if (rag or ask("PED::_IS_PED_LYING_DOWN", "h->b", h)) and not ask("TASK::IS_PED_GETTING_UP", "h->b", h) then
		p.lie_since = p.lie_since or clock
		if p.downed or (rag and clock - p.lie_since >= 2) then
			p.downed = true
			return true
		end
		return false
	end
	p.downed, p.lie_since = false, nil
	return false
end

-- Roles (being worked out): who people are, for the disguise roles to come. Logged once for each
-- kind of person (model and relationship group): every body down near you, and anyone standing
-- whom the game calls police or who is in a group other than the plain public's.
local GROUP_NAMES = {}
for _, name in { "PLAYER", "CIVMALE", "CIVFEMALE", "COP", "SECURITY_GUARD", "PRIVATE_SECURITY", "FIREMAN", "MEDIC",
	"ARMY", "GUARD_DOG", "HATES_PLAYER", "NO_RELATIONSHIP", "SPECIAL", "MISSION2", "MISSION3", "AMBIENT_GANG_LOST",
	"AMBIENT_GANG_MEXICAN", "AMBIENT_GANG_FAMILY", "AMBIENT_GANG_BALLAS", "DEALER", "PRISONER", "SHARK", "DOMESTIC_ANIMAL",
	"WILD_ANIMAL", "AGGRESSIVE_INVESTIGATE", "LAW", "POLICE", "SHERIFF", "SWAT", "FIRE", "EMS", "SECURITY", "GUARD" } do
	GROUP_NAMES[bit32.band(vise.joaat(name), 0xFFFFFFFF)] = name
end
local probed = {}
local function probe(h, down)
	local p = people[h]
	if p == nil or p.probed == down then
		return
	end
	p.probed = down
	local okm, model = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u32", h)
	local okg, grp = pcall(N, "PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)
	model = (okm and type(model) == "number") and bit32.band(model, 0xFFFFFFFF) or 0
	grp = (okg and type(grp) == "number") and bit32.band(grp, 0xFFFFFFFF) or 0
	local cop = ask("PED::_IS_PED_A_COP", "h->b", h)
	local plain = GROUP_NAMES[grp] == "CIVMALE" or GROUP_NAMES[grp] == "CIVFEMALE" or grp == 0xA448EF1C
	local info = ROLES ~= nil and ROLES.read(h) or nil
	if not down and not cop and plain and (info == nil or info.faction == 0) then
		return
	end
	local key = string.format("%08x/%08x/%08x/%08x/%s", model, grp, info and info.faction or 0, info and info.role or 0,
		tostring(down))
	if probed[key] then
		return
	end
	probed[key] = true
	log(string.format("role probe: %s, model %08x, %s, %s", down and "DOWN" or "standing", model,
		info ~= nil and ROLES.describe(info) or string.format("group %08x, police %s", grp, tostring(cop)),
		ask("PED::IS_PED_MALE", "h->b", h) and "man" or "woman"))
end

-- Debug: what the game says of someone lying near you that does not count as down (once for each
-- change), to see which state a knocked-out body is in.
local told_state = {}
local function tell_state(h)
	if not CONFIG.debug or not ask("PED::IS_PED_RAGDOLL", "h->b", h) then
		return
	end
	local ok, hs = pcall(N, "PED::_GET_PED_HEALTH_STATE", "h->u32", h)
	local ok2, hp = pcall(N, "ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
	local line = string.format("health state %s, health %s", ok and tostring(hs) or "?", ok2 and tostring(hp) or "?")
	if told_state[h] ~= line then
		told_state[h] = line
		log("down? someone near you lies on the ground and does not count as down: " .. line)
	end
end

-- Whether a body that is down gives you a disguise; when not, why (a tip, told once).
local function can_take(h, kind)
	local p = people[h]
	if p.female == nil then
		p.female = not ask("PED::IS_PED_MALE", "h->b", h)
	end
	if p.female ~= (kind == 0) then
		return false, "sex"
	end
	if p.pieces == nil then
		local pieces, words = clothes_of(h)
		p.pieces, p.words = pieces or false, words
	end
	if not p.pieces then
		return false, "piece"
	end
	return true
end

-- ---- Changing clothes ----

-- Someone down near you is told to contractor.luau once: a body its bodyguards may find.
local function report(h)
	local p = people[h]
	if STASH[hex(h)] then
		return true   -- the inside man is no body
	end
	if p ~= nil and not p.reported then
		p.reported = true
		pcall(vise.events.emit, "contractor_body", hex(h))
	end
	return true
end

-- What their clothes make you: one of the bodyguards, the police, or just someone.
local function role_of(h)
	if GUARD[hex(h)] or STASH[hex(h)] then
		return "guard"
	elseif ROLES ~= nil and ROLES.swim(garments(h), h) then
		return "swim"   -- (a bikini, trunks: a guest at any party)
	elseif GUEST[hex(h)] then
		return "guest"
	elseif ask("PED::_IS_PED_A_COP", "h->b", h) then
		return "police"
	end
	return "civilian"
end

-- ---- The game dresses you again while you wear a disguise ----
-- Putting a hat or glasses on or taking them off (or losing a hat) makes the game dress the lead
-- again from its own record of their clothes, which is not the disguise: you stood there in your own
-- clothes with the cover still on. So while a disguise is worn its garments are looked for twice a
-- second. Gone, with your own clothes on in their place: the disguise goes back on, with the hat,
-- glasses and mask the game has on you now (so the one you took off stays off). Gone with other
-- clothes on (a shop, a wardrobe): you changed, and they are left alone.
local ACCESSORY = { hats = true, shades = true, masks = true }
local worn = nil       -- the disguise you wear: { who, pieces, snap (when its garments are read), core, n, next, tries }
local own_kits = nil   -- your own clothes when the disguise went on: { kits = { [kit] = true }, n }
local function accessory(cat)
	return ACCESSORY[CAT[cat] or ""] == true
end
-- The garments of a list that are clothes proper (no hat, glasses or mask, nothing the leads always keep).
local function core_of(list)
	local kits, n = {}, 0
	for _, g in list do
		if not accessory(g.cat) and not LEAD_ONLY[g.cat] and not SKIP[g.cat] and not kits[g.kit] then
			kits[g.kit] = true
			n += 1
		end
	end
	return { kits = kits, n = n }
end
local function count_in(list, set)
	local n, seen = 0, {}
	for _, g in list do
		if set.kits[g.kit] and not seen[g.kit] then
			seen[g.kit] = true
			n += 1
		end
	end
	return n
end
local function worn_on(c)
	worn = { who = c.who, pieces = c.pieces, snap = clock + 2, tries = (c.redo and worn ~= nil) and worn.tries or 0 }
end
local function worn_tick()
	local w = worn
	if w == nil or change ~= nil or player == nil then
		return
	end
	if w.core == nil then
		if clock >= w.snap then
			local core = core_of(garments(player))
			if core.n < 2 then
				worn = nil    -- one-piece clothes: the game does not list enough to tell
				return
			end
			w.core, w.n, w.next = core, core.n, clock + 0.5
		end
		return
	end
	if clock < w.next then
		return
	end
	w.next = clock + 0.5
	local list = garments(player)
	if #list == 0 then
		return   -- nothing to read just now
	end
	local left = count_in(list, w.core)
	if left * 2 > w.n then
		w.ok, w.quiet = w.ok or clock, nil
		if clock - w.ok > 20 then
			w.tries = 0   -- (it held: the five tries are for a fight with the game, not a whole evening)
		end
		return   -- the disguise is on
	end
	w.ok = nil
	local own = own_kits ~= nil and own_kits.n >= 2 and count_in(list, own_kits) or nil
	-- Other clothes on you (neither the disguise's nor your own): you changed. Hardly any: the game
	-- took garments off you (a takedown, a car, body armour: 17 Dec 2026) and they go back on.
	local other, seen = 0, {}
	for _, g in list do
		if not (accessory(g.cat) or LEAD_ONLY[g.cat] or SKIP[g.cat] or seen[g.kit] or w.core.kits[g.kit]
			or (own_kits ~= nil and own_kits.kits[g.kit])) then
			seen[g.kit] = true
			other += 1
		end
	end
	if own ~= nil and own * 5 < own_kits.n * 3 and other >= 2 then
		log(string.format("clothes: you changed into other clothes (%d of %d of the disguise's garments on, %d of %d of your own, %d others): left as they are",
			left, w.n, own, own_kits.n, other))
		worn = nil
		return
	end
	if w.tries >= 5 then
		log("clothes: the game took the disguise off five times: left as it is")
		worn = nil
		return
	end
	w.tries += 1
	local pieces, have = {}, {}
	for _, p in w.pieces do
		local kit = tonumber(string.sub(p, 1, 8), 16)
		local okc, cat = pcall(N, "MISC::_GET_KIT_CATEGORY", "u32->u32", kit or 0)
		cat = (okc and type(cat) == "number") and bit32.band(cat, 0xFFFFFFFF) or 0
		if not accessory(cat) then
			table.insert(pieces, p)
		end
	end
	local kept = {}
	for _, g in list do
		if accessory(g.cat) and not have[g.cat] then
			have[g.cat] = true
			table.insert(pieces, string.format("%08x:%08x", g.kit, g.var))
			table.insert(kept, WORD[CAT[g.cat]] or CAT[g.cat])
		end
	end
	if not w.quiet then   -- (said once while the plugin gives no answer)
		log(string.format("clothes: the game dressed you again (%d of %d of the disguise's garments on, %s of your own, %d others): the disguise back on, with %s",
			left, w.n, own ~= nil and (own .. " of " .. own_kits.n) or "?", other, #kept > 0 and table.concat(kept, ", ") or "no hat, glasses or mask"))
	end
	change = { pieces = pieces, who = w.who, give_up = clock + 7, redo = true }
end

local function start_change(victim)
	local _, who = build()
	local p = people[victim]
	local pieces, have = {}, {}
	for _, s in p.pieces do
		table.insert(pieces, s)
	end
	for _, g in garments(victim) do
		have[g.cat] = true
	end
	for _, g in garments(player) do
		if LEAD_ONLY[g.cat] and not have[g.cat] then
			table.insert(pieces, string.format("%08x:%08x", g.kit, g.var))
			have[g.cat] = true
		end
	end
	change = { pieces = pieces, victim = victim, who = who, give_up = clock + 7, what = p.words or "", role = role_of(victim) }
	if worn == nil then
		own_kits = core_of(garments(player))   -- your own clothes, as the game's record has them
	end
	if ROLES ~= nil then
		local okr, info = pcall(ROLES.read, victim)
		local oku, under = pcall(ROLES.strip_read, victim, p.female == true, SKIP)
		change.info = okr and info or nil
		change.under = oku and under or nil
		if CONFIG.debug and change.info ~= nil then
			log("clothes: their " .. ROLES.describe(change.info))
		end
	end
	if CONFIG.debug then
		log("clothes: taking " .. #p.pieces .. " garments {" .. (p.words or "") .. "}: "
			.. table.concat(pieces, " ", 1, math.min(#pieces, 6)))
	end
end

-- The disguise is on: now the police lose your description and the cover starts.
local function cover_on(what, role)
	local stars = wanted()
	local left = math.max(CONFIG.keep_last and math.min(stars, 1) or 0, stars - CONFIG.stars_off)
	next_change = clock + CONFIG.cooldown
	if stars > 0 and left == 0 then
		pcall(N, "PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", player)
	elseif stars > 0 then
		pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", player, left)
	end
	local timed = (tonumber(CONFIG.seconds) or 0) > 0
	law_reset()
	cover, stars_then, stars_had, grace = timed and clock + CONFIG.seconds or math.huge, left, stars, clock + 3
	pcall(vise.events.emit, "contractor_cover", timed and CONFIG.seconds or 1e9)
	pcall(vise.events.emit, "contractor_disguise", role == "swim" and "guest" or role or "civilian")
	local mins = timed and string.format("for %d:%02d", CONFIG.seconds // 60, CONFIG.seconds % 60)
		or "until someone sees through it"
	local text = "You are in their clothes" .. (what ~= "" and (": " .. what) or "") .. ". "
	if stars > left and left == 0 then
		text ..= string.format("The police lose your description: all %d %s gone. Cover %s.",
			stars, stars == 1 and "star" or "stars", mins)
	elseif stars > left then
		text ..= string.format("The police lose your description (%d of %d stars gone); cover %s.", stars - left,
			stars, mins)
	elseif stars > 0 then
		text ..= "The police are still searching the area: lose the last star yourself. Cover " .. mins .. "."
	else
		text ..= "Nobody knows your face " .. mins .. "."
	end
	if BUFF ~= nil then
		-- (the perks are in the feed)
	elseif role == "guard" then
		text ..= " A bodyguard's clothes: his detail takes you for one of them, all but their lead."
	elseif role == "guest" then
		text ..= " A guest's clothes: at their party, nobody looks twice."
	elseif role == "police" then
		text ..= " A police uniform: a calm bodyguard detail lets you close."
	elseif role == "civilian" then
		text ..= " Their own people take you for one of them while you wear it."
	end
	say(text, 9)
end

-- In a disguise, the lead picks up no hat (or glasses) from the ground: picking one up makes the game
-- dress him again from its own record of his clothes, which is not the disguise. Back on in your own
-- clothes. (PLAYER::_SET_PLAYER_CAN_PICKUP_HAT: player index, on/off; checked against the handler.)
local hats_off = false
local function hats(on)
	if hats_off == not on then
		return
	end
	local ok, id = pcall(N, "PLAYER::PLAYER_ID", "->i32")
	id = (ok and type(id) == "number" and id >= 0 and id < 32) and id or 0
	if pcall(N, "PLAYER::_SET_PLAYER_CAN_PICKUP_HAT", "i32,b->", id, on) then
		hats_off = not on
		if CONFIG.debug then
			log("clothes: picking up hats " .. (on and "on again" or "off while in a disguise"))
		end
	end
end

-- Their people take you for one of them; the body is left in its underwear.
local last_c = nil   -- the last disguise's change (the admin panel puts its role back on)
local function roles_on(c)
	if ROLES == nil then
		return
	end
	last_c = c
	local okk, kind = pcall(ROLES.on, c.info, player, c.victim, c.role, c.force)
	kind = okk and kind or "civilian"
	if WATCH ~= nil then
		pcall(WATCH.start, kind, c.info)
	end
	keycard_of, keycard_info, keyed, checked, keyed_at = ROLES.KEYCARD and ROLES.KEYCARD[kind] or nil, c.info, {}, {}, -100
	if BUFF ~= nil then
		local def = ROLES.KINDS[kind] or ROLES.KINDS.civilian
		local lines = {}
		if stars_had > stars_then then
			table.insert(lines, "The police lost your description")
		elseif stars_had == 0 then
			table.insert(lines, "Nobody knows your face")
		end
		local okp, perks = pcall(ROLES.perks, kind, c.info)
		for _, p in (okp and perks or {}) do
			table.insert(lines, p)
		end
		if keycard_of ~= nil then
			table.insert(lines, { keycard_of.line, "key" })
		end
		BUFF.show(kind, def.name, def.icon, lines)
		if CONFIG.debug then
			local said = {}
			for _, l in lines do
				table.insert(said, type(l) == "table" and l[1] or l)
			end
			log("clothes: on screen as " .. def.name .. ": " .. table.concat(said, "; "))
		end
	end
	if c.under ~= nil and c.victim ~= nil then
		pcall(ROLES.strip_start, c.victim, c.under, c.who)
	end
end
function roles_off()
	keycard_of = nil
	if WATCH ~= nil then
		WATCH.stop()
	end
	if ROLES ~= nil and ROLES.on_now() then
		pcall(ROLES.off, player)
	end
end

local function tick_change()
	local c = change
	if c.sent == nil then
		c.sent = c.pieces ~= nil and dress_wear(c.who, c.pieces) or dress_ask(c.who, "back")
		return
	end
	-- VK 0xE8 is no key: the plugin does the job on this thread when it is asked for it.
	pcall(vise.input.is_key_down, 0xE8)
	local st = dress_state()
	local back = c.pieces == nil   -- your own clothes asked for
	if st ~= nil and st.answered == c.sent then
		change = nil
		if CONFIG.debug then
			log(string.format("clothes: plugin answer %d (body %d pieces, clothes %d)", st.result, st.body, st.clothes))
		end
		if c.redo then
			if st.result == 1 then
				worn_on(c)
			else
				log("clothes: the disguise did not go back on (plugin answer " .. tostring(st.result) .. ")")
				if worn ~= nil then
					worn.next = clock + 3
				end
			end
			return
		end
		local p = c.victim and people[c.victim]
		if st.result == 1 then
			hats(false)
			cover_on(c.what, c.role)
			roles_on(c)
			worn_on(c)
			return
		elseif p ~= nil then
			p.used = false   -- nothing was taken: the body can be tried again
			taken[c.victim] = nil
		end
		if st.result == 3 then
			worn, own_kits = nil, nil
			if BUFF ~= nil then
				BUFF.off()
			end
			hats(true)
			roles_off()
			pcall(vise.events.emit, "contractor_disguise", "none")
			if cover > 0 then   -- in your own clothes again: no cover
				cover = 0
				pcall(vise.events.emit, "contractor_cover", 0)
			end
			say("You are back in your own clothes.", 6)
		elseif st.result == 4 then
			-- The Protagonist Swap Mod has the lead playing as someone else (plugin version 2).
			local lead = c.who == "d058819f" and "Lucia" or "Jason"
			local as = st.as ~= "" and string.gsub(string.upper(string.sub(st.as, 1, 1)) .. string.sub(st.as, 2), "_", " ")
				or "someone else"
			say("Disguises work only for Lucia and Jason as themselves, and " .. lead .. " is playing as " .. as
				.. ". Press F5 (Protagonist Swap) and pick " .. lead .. ".", 10)
		elseif st.result == 5 then
			-- Switched back to the lead in the swap mod since the game started: the body is still the
			-- other character's until the next start (plugin version 3).
			local lead = c.who == "d058819f" and "Lucia" or "Jason"
			local as = st.as ~= "" and (string.gsub(string.upper(string.sub(st.as, 1, 1)) .. string.sub(st.as, 2), "_", " ")
				.. "'s") or "someone else's"
			say(lead .. "'s body is still " .. as .. " from the Protagonist Swap mod: it only changes when the game "
				.. "starts. Save, restart the game as " .. lead .. ", and disguises work.", 10)
		elseif back then
			say("Your own clothes could not be put back on (see contractor-dress.log).", 8)
		else
			say("Their clothes would not go on you (see contractor-dress.log); try again.", 8)
		end
	elseif clock >= c.give_up and c.redo then
		change = nil
		-- No answer comes while another window is in front of the game (seen 17 Dec 2026: the plugin is
		-- reached through a key read, and VISE reads none then). Not one of the five tries: it is asked
		-- again, sooner at first, and said once.
		local w = worn
		if w == nil or not w.quiet then
			log("clothes: no answer from contractor-dress.asi (none comes while another window is in front): the disguise goes back on when it answers")
		end
		if w ~= nil then
			w.quiet = (w.quiet or 0) + 1
			w.tries = math.max(0, w.tries - 1)
			w.next = clock + (w.quiet > 3 and 10 or 3)
		end
	elseif clock >= c.give_up then
		change = nil
		local p = c.victim and people[c.victim]
		if p ~= nil then
			p.used = false
		end
		if c.victim then
			taken[c.victim] = nil
		end
		if c.pieces ~= nil then
			late = { sent = c.sent, what = c.what, role = c.role, victim = c.victim, until_ = clock + 30, info = c.info,
				under = c.under, who = c.who, pieces = c.pieces }
		end
		log("clothes: no answer from contractor-dress.asi")
		say(back and "Your clothes stay as they are." or "Their clothes did not go on you; try again.", 8)
	end
end

-- The plugin answered a change after it was given up on: if the clothes went on, the cover too.
local function tick_late()
	local st = dress_state()
	if clock > late.until_ then
		late = nil
	elseif st ~= nil and st.answered == late.sent then
		local l = late
		late = nil
		if st.result == 1 and change == nil then
			log("clothes: the plugin's answer came late: the clothes went on")
			if l.victim then
				taken[l.victim] = true
				if people[l.victim] then
					people[l.victim].used = true
				end
			end
			hats(false)
			cover_on(l.what, l.role)
			roles_on(l)
			worn_on(l)
		end
	end
end

local function prompt_off()
	if prompt ~= nil and Prompt ~= nil then
		pcall(Prompt.remove, prompt)
	end
	prompt, prompt_on = nil, nil
end

-- The game's floating prompt on the body in reach (one at a time).
local function prompt_tick()
	if Prompt == nil or not CONFIG.prompt then
		return
	end
	if body == nil or not world_prompt() then
		if prompt ~= nil then
			prompt_off()
		end
		return
	end
	if prompt ~= nil and (prompt_on ~= body or not Prompt.exists(prompt)) then
		prompt_off()
	end
	if prompt == nil then
		local ok, id, why = pcall(Prompt.on, body, "TAKE DISGUISE", 0, 0, CONFIG.prompt_height)
		if ok and type(id) == "number" then
			prompt, prompt_on = id, body
		elseif CONFIG.debug and prompt_failed ~= body then
			prompt_failed = body
			log("the prompt could not be made: " .. tostring(ok and why or id))
		end
	end
end

local function remember(h)
	if type(h) ~= "string" or #h ~= 16 or h == player or people[h] ~= nil or not vise.native.handle_valid(h) then
		return
	end
	if not ask("ENTITY::IS_ENTITY_A_PED", "h->b", h) or not ask("PED::IS_PED_HUMAN", "h->b", h) then
		return
	end
	people[h] = { used = taken[h] == true }
	table.insert(order, h)
	if #order > 24 then
		-- Forget the oldest who is neither down nor used (a body you are about to use stays).
		local drop = 1
		for i, o in order do
			if not people[o].used and not people[o].downed and not is_down(o) then
				drop = i
				break
			end
		end
		people[table.remove(order, drop)] = nil
	end
end

-- Four times a second: who is around you (the game is asked for the person nearest to you and
-- to four points around you), and whether one of them is down, within reach, and gives clothes.
local scans = 0
local function scan()
	scans += 1
	for i = 0, 4 do
		local x, y = px, py
		if i > 0 then
			x, y = px + math.sin(i * math.pi / 2) * 7, py + math.cos(i * math.pi / 2) * 7
		end
		local out = buffer.create(16)
		local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, pz, 12.0, true, true, out,
			false, true, true, true)
		if ok and yes(found) then
			remember(buffer.tostring(out))
		end
	end
	local kind = build()
	local st = kind ~= nil and dress_state() or nil
	local usable = st ~= nil and st.ready and st.version >= 6
	local best, best_d = nil, CONFIG.reach
	local keep = nil     -- the body the prompt is on stays it while it is in reach (+1 m), so the prompt holds still
	local best_why, keep_why = nil, nil   -- why they give nothing you can wear (nil: they do)
	local fine_h, fine_d = nil, CONFIG.reach   -- the nearest body whose clothes you can wear
	for i = #order, 1, -1 do
		local h = order[i]
		if not vise.native.handle_valid(h) or not ask("ENTITY::DOES_ENTITY_EXIST", "h->b", h) then
			people[h] = nil
			table.remove(order, i)
		elseif not people[h].used then
			local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
			if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
				local d = math.sqrt((x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2)
				if CONFIG.debug and d < 30 and scans % 4 == 2 then
					probe(h, still_down(h))
				end
				if d > CONFIG.reach + 1 and d < 25 and scans % 4 == 0 then
					still_down(h)     -- kept up to date for when you come back
				elseif d <= CONFIG.reach + 1 then
					if not still_down(h) and not STASH[hex(h)] then
						if d <= CONFIG.reach then
							tell_state(h)
						end
					elseif report(h) then
						-- Everyone down gets the prompt; pressing it says why when their clothes are no good.
						local reason = nil
						if not usable then
							reason = st == nil and "plugin" or "old"
						elseif kind ~= nil then
							local fine, r = can_take(h, kind)
							reason = not fine and r or nil
						end
						if h == body then
							keep, keep_why = h, reason
						end
						if d <= best_d then
							best, best_d, best_why = h, d, reason
						end
						if reason == nil and d <= fine_d then
							fine_h, fine_d = h, d
						end
					end
				end
			end
		end
	end
	-- The prompt stays on its body while in reach, unless that one is no good and another is.
	if keep ~= nil and (keep_why == nil or fine_h == nil) then
		best, best_why = keep, keep_why
	elseif fine_h ~= nil then
		best, best_why = fine_h, nil
	end
	if kind == nil or ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", player, false) then
		best, best_why = nil, nil
	end
	body, body_why = best, best_why
	prompt_tick()
	if body ~= nil and told ~= body and prompt == nil then
		told = body
		if tip_on then
			say(tap_words() .. how() .. " to take their clothes.", 6)
		end
	elseif body == nil then
		told = nil     -- back in reach later: the tip again
	end
end

-- Their clothes are no good to you: the card says why, once a press.
local function refuse(why)
	if refused_on == body and clock < refused_until then
		return
	end
	refused_on, refused_until = body, clock + 3
	local kind = build()
	local lead = kind == 0 and "Lucia" or "Jason"
	if why == "sex" then
		card(lead .. " can only wear " .. (kind == 0 and "women's" or "men's") .. " clothes. Take a disguise from a "
			.. (kind == 0 and "woman." or "man."))
	elseif why == "piece" then
		card("Their clothes are all one piece: nothing " .. lead .. " can wear.")
	elseif why == "cool" then
		local s = math.max(1, math.ceil(next_change - clock))
		card(string.format("Too soon for another disguise: wait %d:%02d.", s // 60, s % 60))
	elseif why == "plugin" then
		card("Disguises need contractor-dress.asi in the plugins folder.")
	else
		card("Disguises need contractor-dress.asi version 6: restart the game to load it.")
	end
end

-- You can change now: alive, on your feet, not in or getting into a vehicle.
local function free_to_change()
	return not ask("ENTITY::IS_ENTITY_DEAD", "h->b", player) and not ask("PED::IS_PED_RAGDOLL", "h->b", player)
		and not ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", player, true)
end

local function take()
	local victim = body
	if people[victim] == nil then
		body = nil
		return
	end
	if not free_to_change() then
		held = 0
		return
	end
	if body_why ~= nil or clock < next_change then
		held = 0
		refuse(body_why or "cool")
		return
	end
	people[victim].used = true
	taken[victim] = true
	prompt_off()
	body, held, held_back = nil, 0, -1000   -- (B still held does not ask for your own clothes back)
	if change == nil then
		start_change(victim)
	end
end

-- ---- The admin panel (F9) ----
-- Blended in: cover on, no stars, the last disguise's role (or one set by hand) back on.
local function blend_in(force)
	set_stars(0)
	stars_then, stars_had, grace = 0, 0, clock + 3
	law_reset()
	cover = math.huge
	pcall(vise.events.emit, "contractor_cover", 1e9)
	local base = last_c or { info = { group = 0, faction = 0, law = 0, role = 0, model = 0, cop = false } }
	local c = { info = base.info, role = base.role, force = force or base.force }
	if force ~= nil or ROLES == nil or not ROLES.on_now() then
		roles_on(c)
	end
	pcall(vise.events.emit, "contractor_disguise", ROLES ~= nil and ROLES.role_now() or "civilian")
	if WATCH ~= nil then
		WATCH.set(0)
	end
	hats(false)
end
local function onoff(v)
	return v and "ON" or "OFF"
end
local function rule(name, what)
	return { label = what, value = function()
		return onoff(RULES[name])
	end, hot = function()
		return not RULES[name]
	end, enter = function()
		RULES[name] = not RULES[name]
		log("admin: " .. name .. " " .. onoff(RULES[name]))
		return what .. ": " .. onoff(RULES[name])
	end, hint = "Enter switches it on or off (until the script reloads)." }
end
local function kind_step(d)
	if ROLES == nil then
		return "no roles library"
	end
	local order = ROLES.ORDER
	local now = ROLES.kind_now() or "civilian"
	local i = table.find(order, now) or #order
	local k = order[(i - 1 + d) % #order + 1]
	blend_in(k)
	return "Now in the role of " .. (ROLES.KINDS[k] and ROLES.KINDS[k].name or k) .. " (your clothes stay)"
end
if ADMIN ~= nil then
	ADMIN.rows = {
		{ label = "COVER", value = function()
			if cover > 0 then
				return "BLENDED IN"
			end
			return (last_c ~= nil) and "SEEN THROUGH" or "NO DISGUISE"
		end, hot = function()
			return cover <= 0
		end, enter = function()
			if cover > 0 then
				blow("the admin panel blew it")
				return "Cover blown"
			end
			blend_in(nil)
			return "Blended in: cover on, stars cleared"
		end, hint = "Enter: blow the cover, or blend back in." },
		{ label = "DISGUISE ROLE", value = function()
			local k = ROLES ~= nil and ROLES.kind_now() or nil
			return k and ((ROLES.KINDS[k] and ROLES.KINDS[k].name) or k) or "NONE"
		end, left = function()
			return kind_step(-1)
		end, right = function()
			return kind_step(1)
		end, hint = "Left / Right: be taken for another kind (perks, keycard, who sees through it)." },
		{ label = "SUSPICION", value = function()
			return string.format("%d%%", math.floor((WATCH ~= nil and WATCH.level() or 0) * 100 + 0.5))
		end, hot = function()
			return WATCH ~= nil and WATCH.level() >= 0.66
		end, left = function()
			if WATCH ~= nil then
				WATCH.set(WATCH.level() - 0.25)
			end
		end, right = function()
			if WATCH ~= nil then
				WATCH.set(WATCH.level() + 0.25)
			end
		end, enter = function()
			if WATCH ~= nil then
				WATCH.set(0)
			end
			return "Suspicion cleared"
		end, hint = "Left / Right: 25% down or up. Enter: clear it. Full blows the cover on the next look." },
		{ label = "WANTED STARS", value = function()
			return tostring(wanted())
		end, left = function()
			local n = math.max(0, wanted() - 1)
			set_stars(n)
			stars_then = n
		end, right = function()
			local n = math.min(5, wanted() + 1)
			set_stars(n)
			stars_then = n   -- (set by hand: not someone seeing through you)
		end, enter = function()
			set_stars(0)
			stars_then = 0
			return "Stars cleared"
		end, hint = "Left / Right: a star less or more (the cover holds). Enter: clear them." },
		{ label = "MARKED CAR", value = function()
			return hot ~= nil and "IN ONE" or "NO"
		end, hot = function()
			return hot ~= nil
		end, enter = function()
			hot = nil
			return "The car is no longer marked"
		end, hint = "Enter: the car you are in is no longer marked." },
		{ label = "VEHICLE KEYCARD", value = function()
			return keycard_of ~= nil and string.upper(keycard_of.line) or "NONE"
		end, enter = function()
			local v = car_now()
			if v == nil then
				local ok, e = pcall(N, "PED::GET_VEHICLE_PED_IS_ENTERING", "h,b->h", player, false)
				v = (ok and type(e) == "string" and vise.native.handle_valid(e)) and e or nil
			end
			if v == nil then
				return "Get in (or start getting into) a vehicle first"
			end
			unlock(v)
			return "This vehicle is unlocked and yours"
		end, hint = "Enter: unlock the vehicle you are in or getting into, whatever the keycard." },
		{ label = "NEXT DISGUISE", value = function()
			local s = math.ceil(next_change - clock)
			return s > 0 and string.format("IN %d:%02d", s // 60, s % 60) or "READY"
		end, enter = function()
			next_change = 0
			return "You can take another disguise now"
		end, hint = "Enter: no wait before the next disguise." },
		rule("suspicion", "SUSPICION SYSTEM"),
		rule("police_law", "POLICE LAW"),
		rule("keycards", "KEYCARDS"),
		rule("marked_cars", "MARKED CARS"),
		{ label = "OWN CLOTHES BACK", value = function()
			return ""
		end, enter = function()
			local kind, who = build()
			local st = dress_state()
			if change ~= nil or not free_to_change() then
				return "Not now (a change is under way, or you are not free to change)"
			elseif kind ~= nil and st ~= nil and st.ready then
				change = { who = who, give_up = clock + 7 }
				return "Changing back into your own clothes"
			end
			return "contractor-dress.asi is needed for it"
		end, hint = "Enter: your own clothes back (the cover ends)." },
	}
	if BUFF ~= nil then
		BUFF.overlay = ADMIN.render
	end
end

local swim_at = 0
vise.on_tick(function(dt)
	if not CONFIG.enabled then
		return
	end
	dt = (type(dt) == "number" and dt > 0 and dt < 1) and dt or 1 / 30
	clock += dt
	if ADMIN ~= nil then
		ADMIN.tick(dt)
	end
	if BUFF ~= nil and (BUFF.showing() or BUFF.noting() or (ADMIN ~= nil and ADMIN.open)) then
		local sus = (cover > 0 and WATCH ~= nil) and WATCH.level() or 0
		BUFF.meter(sus)
		if cover > 0 and sus > 0.02 and WATCH.watcher() ~= nil then
			BUFF.state(string.upper(WATCH.watcher()) .. " IS WATCHING", sus >= 0.66)
		elseif cover > 0 and hot ~= nil then
			BUFF.state("IN A MARKED CAR", true)
		elseif cover == math.huge then
			BUFF.state("COVER HOLDS", false)
		elseif cover > 0 then
			local left = math.max(0, math.ceil(cover - clock))
			BUFF.state(string.format("COVER %d:%02d", left // 60, left % 60), false)
		end
		BUFF.draw(dt)
	end
	if not asked and KEYS ~= nil then     -- contractor.luau, loaded before or after: what was set
		asked = true
		pcall(vise.events.emit, "contractor_keys_ask", { dis_key = KEYS.str(KEYS.parse({ CONFIG.key })),
			dis_pad = KEYS.str(KEYS.parse(CONFIG.pad)), tap_pad = KEYS.str(KEYS.parse(CONFIG.tap)),
			tap_key = KEYS.str(KEYS.parse({ CONFIG.tap_key })) })
	end
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not vise.native.handle_valid(ped) then
		player = nil
		return
	end
	player = ped
	local ok2, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if not ok2 or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return
	end
	px, py, pz = x, y, z

	local tap = KEYS ~= nil and (KEYS.held(bind.tap_pad) or KEYS.held(bind.tap_key))
	local tap_hit = tap and not tapped
	tapped = tap
	if body ~= nil and change == nil and (tap_hit or (prompt ~= nil and Prompt ~= nil and Prompt.pressed(prompt))) then
		take()
	elseif body ~= nil and change == nil and pressed() then
		held += dt
		if held >= CONFIG.hold then
			take()
		end
	else
		held = 0
	end
	-- The key held with nobody down near you: your own clothes back.
	if body == nil and CONFIG.back_hold > 0 and change == nil and pressed() then
		held_back += dt
		if held_back >= CONFIG.back_hold then
			held_back = -1000
			local kind, who = build()
			local st = dress_state()
			if not free_to_change() then
				held_back = 0
			elseif kind ~= nil and st ~= nil and st.ready then
				change = { who = who, give_up = clock + 7 }
				say("Changing back into your own clothes...", 3)
			else
				say("Your own clothes come back when the save is loaded (contractor-dress.asi is needed for it here).", 8)
			end
		end
	elseif not pressed() then
		held_back = 0
	end

	if clock < scan_at then
		return
	end
	scan_at = clock + 0.25
	if change ~= nil then
		tick_change()
	elseif late ~= nil then
		tick_late()
	end
	if worn ~= nil and change == nil then
		worn_tick()
	end
	scan()
	if ROLES ~= nil then
		if clock >= swim_at then   -- your own swimwear: a guest at a party (lib\contractor_roles.luau)
			swim_at = clock + 1
			local party = next(GUEST) ~= nil and next(GUARD) ~= nil and GUARD or nil
			local busy = worn ~= nil or change ~= nil or ROLES.on_now()
			pcall(ROLES.own, not busy and (party and garments(player) or {}) or nil, party, player)
		end
		if change == nil then
			pcall(ROLES.strip_tick, clock)
		end
		if ROLES.on_now() then
			pcall(ROLES.tick, clock, player, order)
			if cover <= 0 and wanted() > 0 then
				roles_off()   -- wanted after the cover wore off: they know you now
			end
		end
	end
	if cover > 0 then
		if RULES.keycards then
			keycard()
		end
		if RULES.marked_cars then
			hot_watch()
		end
	end
	if cover > 0 and police_now() and RULES.police_law then
		police_watch()
	end
	if cover > 0 and WATCH ~= nil and RULES.suspicion then
		suspicion()
	end
	if cover > 0 then
		local stars = wanted()
		if stars > stars_then and clock < grace then
			-- Stars the game puts back a moment after the change (a crime reported before it).
			pcall(N, "PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", player)
			stars = 0
		elseif stars > stars_then and law_hold(stars) then
			stars = stars_then
		elseif stars > stars_then then
			stars_had = 0   -- (the police are on you already: nothing to bring back)
			blow("you were seen")
		elseif clock >= cover then
			cover = 0
			if BUFF ~= nil then
				BUFF.state("COVER WORN OFF", false)
			end
			say("Your cover has worn off.", 6)
		end
		stars_then = math.min(stars_then, stars)
	end
end)

vise.on_unload(function(reason)
	if reason ~= "shutdown" and tip ~= nil and G ~= nil then
		pcall(G.cancel, tip)
	end
	roles_off()
	hats(true)
	if reason ~= "shutdown" then
		prompt_off()
		if cover > 0 then   -- the next load starts without cover: the other scripts are told
			pcall(vise.events.emit, "contractor_cover", 0)
		end
	end
end)

log("loaded: stand over someone of your own sex you put down and press TAKE DISGUISE or hold " .. how()
	.. ": their clothes, and cover; hold it with nobody down near you: your own clothes")
