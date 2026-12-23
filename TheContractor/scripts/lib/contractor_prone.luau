-- lib\contractor_prone.luau (The Contractor): lie down, crawl and get up again; with the plugin
-- contractor-prone.asi, keep and use a gun while lying down.
--
-- Credit: prone and firing while prone are from "worldsmith by worldsmithh", in Zyder's prone
-- edition of it (GPL-3.0-or-later; licenses\WORLDSMITH-NOTICE.md). Taken from that source: the
-- game's three stances and the script call that asks a person's motion for one (the game's own
-- scripts only ever ask for standing and crouching), the way down through a crouch, the timings
-- below, holding fire while the body moves, the aim given ahead of a reload, and the three places
-- in the game's code the plugin changes. Written anew here for VISE.
--
-- The game does the lying down, the crawl and the getting up itself: nothing is animated from
-- here. Used by contractor_moves.luau, which reads the buttons and calls P.tick every tick.
local P = {}
local N = vise.native.call
function P.use(f)   -- (the offline tests put a world of their own here)
	N = f
end

P.C = {
	way = "crouch",        -- "crouch": a crouch first and prone from there (the game played its own
	                       -- lie-down every time that way); "straight": prone asked for from standing
	crouch_within = 0.9,   -- seconds the crouch that comes first may take before prone is asked for anyway
	ask_again = 0.15,      -- seconds between two askings while the game has not followed,
	most_asks = 4,         -- and how many at most (only when the stance changed to something else meanwhile)
	sync = 1.6,            -- seconds after which the game is told to switch at once (its longest own lie-down: 1.4)
	shot_window = 22,      -- seconds after a shot in which a straight lie-down is not played by the game,
	shot_sync = 0.1,       -- so it is told to switch at once this soon
	give_up = 3.0,         -- seconds after which a lie-down that did not happen is given up
	press_drop = 0.4,      -- seconds into a lie-down in which a second press is a bounce
	lie_settle = 0.2,      -- seconds lying before a press gets you up again
	fire_hold = 0.4,       -- seconds after the body is down or up in which aim and fire are still held back
	up_settle = 0.4,       -- seconds after getting up before the next press counts
	force_up = 4.0,        -- seconds prone after asking to stand before the game is told to stand at once
	hold_fire = true,      -- aim and fire are kept from the game while you lie down or get up
	weapons = true,        -- a gun stays in your hands and works lying down (needs contractor-prone.asi)
	item_key = 0x9E,       -- key codes Windows and the helper do not use: asking for them tells the plugin
	use_key = 0x9F,        -- to open its changes (it closes them itself when the asking stops)
	trigger = 0.1,         -- how far in the fire control counts as wanted,
	aim_linger = 0.7,      -- and seconds the aim given with it stays after the trigger is let go
	zoom = "snipers",      -- which guns keep their zoom lying down: "snipers" (the scope), "all", "none".
	                       -- The closer aim of other guns has no lying pose: the arms take a standing one.
	reload_aim = true,     -- a reload asked for while not aiming: the aim is given first (lying reload)
	reload_keys = { { 0x52 }, { 0xC4 } },   -- the reload button: R, or B / Circle on a controller
	aim_settles = 0.12,    -- seconds the game is left to take the aim before the reload is asked for,
	ask_reload = 0.2,      -- seconds between two askings,
	caught_wait = 0.9,     -- and seconds a reload is waited for before the aim is given back
	reload_most = 8,       -- seconds an aim given for a reload is kept at most
	debug = false,
}
local C = P.C

local STANDING, CROUCHING, PRONE = 0, 1, 2
local NAMES = { [0] = "standing", "crouching", "prone", "diving", "swimming", "none" }
-- The game's names for its controls, hashed (input_aim, input_attack, input_reload, input_accurate_aim).
local AIM, ATTACK, RELOAD, ZOOM = 0xF84FA74F, 0x07CE1E61, 0xE30CD707, 0x406ADFAE

local s = { phase = "up" }
local clock = 0
P.say = nil   -- function(text): a line for the player (set by contractor_moves.luau)
P.key = function(c)   -- a key or button, by its Windows code (the tests put their own here)
	local ok, d = pcall(vise.input.is_key_down, c)
	return ok and d == true
end

local function log(text)
	pcall(vise.log, "contractor: prone: " .. text)
end
local function say(text)
	if type(P.say) == "function" then
		pcall(P.say, text)
	end
end
local function yes(name, sig, ...)
	local ok, r = pcall(N, name, sig, ...)
	return ok and (r == true or r == 1)
end
local function stance(me)
	local ok, r = pcall(N, "PED::_GET_PED_MODE", "h->i32", me)
	return (ok and type(r) == "number") and r or nil
end
local function name(st)
	return st ~= nil and (NAMES[st] or tostring(st)) or "unknown"
end
local function ask(me, st, at_once)
	return (pcall(N, "PED::_SET_PED_MODE_TYPE", "h,i32,b->", me, st, at_once == true))
end
local function down_key(list)
	for _, c in list do
		if not P.key(c) then
			return false
		end
	end
	return #list > 0
end
-- The plugin: true while its change is in the game's code. Without the plugin the key is one
-- nobody can press, so this is false and the game goes by its own rules.
local function beat(key)
	if not C.weapons then
		return false
	end
	return P.key(key) == true
end
local function off(control)
	pcall(N, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, false)
end

-- Why prone cannot be asked for right now, if anything.
local function blocked(me)
	if yes("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", me, false) or not yes("PED::IS_PED_ON_FOOT", "h->b", me) then
		return "not on foot"
	elseif yes("PED::IS_PED_DEAD_OR_DYING", "h,b->b", me, true) then
		return "dead or dying"
	elseif yes("PED::IS_PED_RAGDOLL", "h->b", me) then
		return "knocked over"
	elseif yes("PED::IS_PED_SWIMMING", "h->b", me) then
		return "swimming"
	elseif yes("PED::IS_PED_FALLING", "h->b", me) then
		return "falling"
	end
	return nil
end

local function finish(why)
	if C.debug or why ~= nil then
		log("over" .. (why ~= nil and (": " .. why) or ""))
	end
	s = { phase = "up", shot = s.shot }
end

local function stand(me, st)
	s.phase, s.since, s.forced, s.pending = "rising", clock, false, false
	s.aim_until, s.catch = nil, nil
	ask(me, STANDING)
	log("asked the game to stand from " .. name(st))
end

-- What is in hand, asked of the game once for each weapon taken in hand.
local kinds = {}
local function kind_of(me)
	local ok, w = pcall(N, "WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", me)
	if not ok or type(w) ~= "number" or w == 0 then
		return nil
	end
	local k = kinds[w]
	if k == nil then
		k = { weapon = w, sniper = yes("WEAPON::_IS_WEAPON_SNIPER", "u32->b", w), pistol = yes("WEAPON::IS_WEAPON_PISTOL", "u32->b", w) }
		k.zoom = C.zoom == "all" or (C.zoom == "snipers" and k.sniper)
		k.name = k.sniper and "a sniper rifle" or (k.pistol and "a pistol" or "another weapon")
		kinds[w] = k
	end
	return k
end

-- A gun lying down: the aim comes with the trigger and stays through a reload, so the game plays
-- its lying reload and not its standing one (chosen in the frame the reload begins).
local function guns(me)
	local k = kind_of(me)
	if k ~= nil and s.weapon ~= k.weapon then
		s.weapon = k.weapon
		log(string.format("in hand lying down: %s (0x%08x); its zoom is %s", k.name, k.weapon, k.zoom and "left to the game" or "kept back"))
	end
	if k == nil or not k.zoom then
		off(ZOOM)
	end
	local reloading = yes("PED::IS_PED_RELOADING", "h->b", me)
	local okv, v = pcall(N, "PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, ATTACK)
	if okv and type(v) == "number" and v >= C.trigger then
		s.aim_until = math.max(s.aim_until or 0, clock + C.aim_linger)
	end
	if reloading then
		s.reload_from = s.reload_from or clock
		if clock - s.reload_from < C.reload_most then
			s.aim_until = math.max(s.aim_until or 0, clock + 0.15)
		end
	else
		s.reload_from = nil
	end
	if C.reload_aim then
		local okp, pid = pcall(N, "PLAYER::PLAYER_ID", "->i32")
		local aiming = okp and yes("PLAYER::IS_PLAYER_FREE_AIMING", "i32->b", pid)
		s.doing = (aiming and "aiming" or "not aiming") .. (reloading and ", reloading" or "")
			.. ((okv and type(v) == "number" and v >= C.trigger) and ", firing" or "")
		local pressed = false
		for _, keys in C.reload_keys do
			pressed = pressed or down_key(keys)
		end
		local hit = pressed and not s.reload_was
		s.reload_was = pressed
		if s.catch ~= nil then
			off(RELOAD)
			s.aim_until = math.max(s.aim_until or 0, clock + 0.2)
			if reloading or clock - s.catch > C.caught_wait then
				s.catch = nil
			elseif clock - s.catch >= C.aim_settles and clock >= (s.reload_ask or 0) then
				s.reload_ask = clock + C.ask_reload
				pcall(N, "WEAPON::MAKE_PED_RELOAD", "h->b", me)
			end
		elseif not aiming and not reloading and (s.aim_until or 0) <= clock then
			off(RELOAD)
			if hit then
				s.catch, s.reload_ask = clock, 0
				s.aim_until = clock + 0.2
			end
		end
	end
	if (s.aim_until or 0) > clock then
		pcall(N, "PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, AIM, 1.0)
	end
end

-- Whether the player lies prone (by this file's count), and the step it is at.
function P.lying()
	return s.phase == "prone"
end
function P.phase()
	return s.phase
end

-- Every tick. `me`: the player; `pressed`: the prone button went down in this tick.
function P.tick(dt, me, pressed)
	clock += dt
	if yes("PED::IS_PED_SHOOTING", "h->b", me) then
		s.shot = clock
	end
	local ph = s.phase
	if ph == "up" and not pressed then
		return
	end
	local st = stance(me)
	local moving = ph == "down" or ph == "rising" or ph == "settle"
		or (ph == "prone" and s.lie_at ~= nil and clock - s.lie_at < C.fire_hold)
	if C.hold_fire and moving then
		off(AIM)
		off(ATTACK)
	end
	-- The plugin's first change (held things do not stand you up) from the first asking until you are up.
	if ph ~= "up" and ph ~= "settle" then
		s.item = beat(C.item_key)
	end

	if ph == "up" then
		if st == nil then
			log("the game has no stance call here: nothing asked")
			return
		end
		local why = blocked(me)
		if why ~= nil then
			log("not asked for: " .. why)
			say("You can't lie down right now.")
			return
		end
		if st == PRONE then
			return stand(me, st)
		end
		local straight = C.way ~= "crouch" or st ~= STANDING
		s = { phase = "down", shot = s.shot, from = st, straight = straight, since = clock, asked = clock,
			asks = straight and 1 or 0, prone_at = straight and clock or nil, at_ask = st }
		s.item = beat(C.item_key)
		ask(me, straight and PRONE or CROUCHING)
		log(string.format("asked the game for %s from %s; guns lying down: %s", straight and "prone" or "a crouch first",
			name(st), s.item and "on" or (C.weapons and "off (no plugin)" or "off")))
	elseif ph == "down" then
		if blocked(me) ~= nil then
			return finish("the way down was cut short (" .. tostring(blocked(me)) .. ")")
		end
		if pressed and clock - s.since >= C.press_drop then
			s.pending = true   -- gets you up once you are down
		end
		if s.asks == 0 then
			if st == CROUCHING or clock - s.asked > C.crouch_within then
				ask(me, PRONE)
				s.asks, s.asked, s.prone_at, s.at_ask = 1, clock, clock, st
			end
		elseif st == PRONE then
			log(string.format("the game took it after %.2f s (asked %d times%s)", clock - s.since, s.asks,
				s.retried and ", the last at once" or ""))
			s.phase, s.lie_at = "prone", clock
		elseif s.straight and s.from == STANDING and st == CROUCHING and not s.yielded then
			-- Asked straight, the game began a crouch by itself: prone is asked for from that crouch.
			s.yielded = true
			ask(me, PRONE)
			s.asks, s.asked, s.at_ask = s.asks + 1, clock, st
		elseif not s.retried and clock - s.prone_at >= ((s.straight and s.from == STANDING and s.shot ~= nil
			and clock - s.shot < C.shot_window) and C.shot_sync or C.sync) then
			s.retried = true
			ask(me, PRONE, true)
		elseif clock - s.prone_at > C.give_up then
			if st ~= STANDING then
				ask(me, STANDING)
			end
			local armed = yes("WEAPON::IS_PED_ARMED", "h,i32->b", me, 7)
			say((armed and not s.item) and "Put your weapon away to lie down." or "You can't lie down here.")
			finish("the game did not take it: stance " .. name(st))
		elseif not s.retried and s.asks < C.most_asks and clock - s.asked > C.ask_again and st ~= s.at_ask then
			-- Something else asked for another stance meanwhile: prone is asked for again.
			ask(me, PRONE)
			s.asks, s.asked, s.at_ask = s.asks + 1, clock, st
		end
	elseif ph == "prone" then
		if st ~= PRONE then
			log(string.format("the game ended it after %.1f s: stance now %s; guns lying down %s%s", clock - s.lie_at, name(st),
				s.use and "on" or (s.item and "half on" or "off"), s.doing ~= nil and ("; last seen " .. s.doing) or ""))
			s.phase, s.since = "settle", clock
			return
		end
		if (pressed or s.pending) and clock - s.lie_at >= C.lie_settle then
			return stand(me, st)
		end
		-- The plugin's other two changes (a lying person may use what they hold; the aim button
		-- does not ask for a crouch) only while lying.
		local use = s.item and beat(C.use_key)
		if use ~= s.use then
			s.use = use
			log("guns lying down: " .. (use and "on (the plugin has made its changes)" or (C.weapons and "off (the plugin does not answer)" or "off")))
		end
		if use and yes("WEAPON::IS_PED_ARMED", "h,i32->b", me, 4) then
			guns(me)
		else
			s.doing, s.weapon = nil, nil
		end
	elseif ph == "rising" then
		if blocked(me) ~= nil then
			return finish()
		end
		if st ~= PRONE then
			log(string.format("up after %.2f s, stance now %s", clock - s.since, name(st)))
			s.phase, s.since = "settle", clock
		elseif not s.forced and clock - s.since >= C.force_up then
			s.forced = true
			ask(me, STANDING, true)
			log("still prone: asked the game to stand at once")
		elseif s.forced and clock - s.since >= C.force_up + 1.5 then
			log("the game does not stand you up: prone goes on")
			s.phase, s.lie_at = "prone", clock
		end
	elseif ph == "settle" then
		if clock - s.since >= C.up_settle then
			finish()
		end
	end
end

return P
