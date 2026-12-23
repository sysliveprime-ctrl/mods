-- contractor_moves.luau (The Contractor): the quiet moves. ASSASSINATE and HIDE BODY work on anyone;
-- the whistle and the coin only on a contract (contractor.luau says who its people are). The bush
-- chip shows anywhere, so you can tell which bushes count before you need them.
--
--   ASSASSINATE   come up behind someone who has not noticed you (not alerted, not fighting or
--                 running from you): the game's prompt shows on them; press its button and they
--                 drop without a sound. Whoever sees it happen still sees it.
--   WHISTLE       H (or RS + D-PAD LEFT): the nearest guard in earshot comes to where you stood.
--   COIN          J (or RS + D-PAD RIGHT): thrown the way you look; the guard nearest to where it
--                 lands goes to look, his back to where he was.
--   HIDE BODY     pick the body up the game's own way (its button held over someone who is down),
--                 carry it into bushes and put it down there, or drop or throw it into water:
--                 nobody finds it. Picked up again, or washed out of the water, it can be found.
--   PRONE         F3 (or RS + D-PAD DOWN): lie down; the same again to get up. Crawl with the stick.
--                 Lying, you are seen from half as far and low walls hide you. With the plugin
--                 contractor-prone.asi a gun stays in your hands and works (lib\contractor_prone.luau).
--   IN A BUSH     leaves round you hide you from anyone not right on top of you: a chip says so
--                 for a few seconds when you get into them (drawn by contractor_cover.luau).
-- Who sees what (view cones, walls, bushes): lib\contractor_stealth.luau.
local CONFIG = {
	assassinate = true,
	anyone = true,         -- on anyone you get behind, not only a contract's people
	story = false,         -- false: never on the story's people (a named character's model, listed in
	                       -- lib\contractor_story.luau, in a mission or out of one; and anyone the
	                       -- game's own scripts made a mission entity); a contract's own people still
	                       -- can be. true: on them too, as before
	no_weapons = true,     -- true: no ASSASSINATE where the game does not let you take out a weapon
	                       -- (WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED on you: safe places), not
	                       -- even on a contract's people; a move already begun still finishes
	walls = true,          -- the prompt only shows when nothing solid (a wall, a door, a car) is between
	                       -- you and them: the game's ray from your chest to theirs
	strike = "grab",        -- how ASSASSINATE is carried out. "grab": the mod gives you the game's own grab
	                       -- from behind (the task its missions give the player), then the finishing
	                       -- blow, so the game plays its own takedown for what you hold. "task": only
	                       -- the game's melee task. false: they drop at once, with no move.
	                       -- (Pressing the game's buttons for you does nothing: the game sees the
	                       -- presses and the player does not act on them, 16 Dec.)
	grab_wait = 1.3,       -- seconds each way of starting the move gets before the next is tried
	finish_wait = 5.0,     -- seconds the move may take once it has started
	strike_wait = 2.5,     -- seconds a plain blow may take to land; after that they drop anyway
	dying_wait = 5.0,      -- seconds the game's own stealth kill may run before they are dropped
	press_for = 0.15,      -- seconds a button is held down for each press,
	press_gap = 0.35,      -- and seconds between two presses
	reach = 1.9,           -- metres behind them the ASSASSINATE prompt shows from
	scan_every = 0.3,      -- seconds between looks for the nearest person (the game searches the area)
	scan_reach = 3.0,      -- metres round you they are looked for in
	whistle_key = { 0x48 },          -- H
	whistle_pad = { 0xD2, 0xCD },    -- RS + D-PAD LEFT
	coin_key = { 0x4A },             -- J
	coin_pad = { 0xD2, 0xCE },       -- RS + D-PAD RIGHT
	whistle_reach = 14,    -- metres a whistle carries
	coin_throw = 12,       -- metres a coin flies,
	coin_reach = 10,       -- and from how far its landing is heard
	wait = 4,              -- seconds between two lures
	prone = true,                    -- lying down (lib\contractor_prone.luau has its own settings)
	prone_key = { 0x72 },            -- F3
	prone_pad = { 0xD2, 0xCC },      -- RS + D-PAD DOWN
	hide_every = 0.4,      -- seconds between looks at the bodies (which is carried, which was put down),
	hide_near = 1.6,       -- metres: a body this near you while you carry something is the one you carry
	hide_rest = 0.15,      -- metres a body put down may still move between two looks; less: it lies
	water_looks = 2,       -- looks in a row a body must be in water to count as hidden there,
	dry_looks = 5,         -- and looks in a row out of it before it can be found again
	hide_tip = true,       -- a tip, the first time you pick a body up
	bush = true,           -- the HIDDEN chip when you get into bushes,
	bush_reach = 2.5,      -- metres round you leaves are looked for in,
	bush_sides = 5,        -- of 8 directions that must have them,
	bush_every = 0.4,      -- seconds between looks,
	bush_again = 6,        -- seconds out of them before the chip shows again,
	bush_again_off = 20,   -- or this many off a contract (it is only for your information there),
	note_for = 4,          -- and seconds a chip stays
	debug = false,
}

local N = vise.native.call
local TAG = "contractor: moves: "
local function log(t)
	vise.log(TAG .. t)
end
local ok_s, STEALTH = pcall(require, "contractor_stealth")
if not ok_s then
	STEALTH = nil
	log("lib\\contractor_stealth.luau is missing: the quiet moves are off")
end
local ok_st, STORY = pcall(require, "contractor_story")
if not ok_st or type(STORY) ~= "table" then
	STORY = nil
	log("lib\\contractor_story.luau is missing: only the people of a mission count as the story's")
end
local ok_p, Prompt = pcall(require, "prompt_helpers")
if not ok_p then
	Prompt = nil
end
local G = type(vise.gameui) == "table" and vise.gameui or nil

local ZERO = string.rep("\0", 16)
local function yes(v)
	return v == true or (type(v) == "number" and v ~= 0)
end
local function ask(name, sig, ...)
	local ok, v = pcall(N, name, sig, ...)
	return ok and yes(v)
end
local function valid(h)
	return type(h) == "string" and #h == 16 and vise.native.handle_valid(h)
end
local function exists(h)
	return valid(h) and ask("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
end
local function dead(h)
	return ask("ENTITY::IS_ENTITY_DEAD", "h->b", h)
end
local function down(h)
	return dead(h) or ask("PED::WAS_PED_KNOCKED_OUT", "h->b", h) or ask("PED::IS_PED_INCAPACITATED", "h->b", h)
		or ask("PED::_IN_DOWNED_MOTION_STATE", "h->b", h)
end
local function pos(h)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
		return x, y, z
	end
	return nil
end
local function hex(h)
	return (string.gsub(h, ".", function(c)
		return string.format("%02x", string.byte(c))
	end))
end
local function unhex(x)
	if type(x) ~= "string" or #x ~= 32 then
		return nil
	end
	return (string.gsub(x, "%x%x", function(b)
		return string.char(tonumber(b, 16))
	end))
end
local function held(list)
	if #list == 0 then
		return false
	end
	for _, c in list do
		local ok, d = pcall(vise.input.is_key_down, c)
		if not (ok and d == true) then
			return false
		end
	end
	return true
end
local tip_id = nil
local function tip(text, secs)
	log(text)
	if G ~= nil and type(G.notice) == "function" then
		if tip_id ~= nil and type(G.cancel) == "function" then
			pcall(G.cancel, tip_id)
		end
		local ok, id = pcall(G.notice, "tip", "", text, nil, secs or 4)
		tip_id = ok and id or nil
	end
end

-- A chip for a few seconds, as the disguise's (lib\contractor_buff.luau, drawn by contractor_cover.luau).
local function note(name, text, icon)
	log(name .. (text ~= "" and (": " .. text) or ""))
	pcall(vise.events.emit, "contractor_note", { name = name, text = text, icon = icon, secs = CONFIG.note_for })
end

-- ---- The contract's people -------------------------------------------------------------------
local guards, mark = {}, nil
local hidden = {}
pcall(vise.events.on, "contractor_crew", function(list)
	guards = {}
	if type(list) == "table" then
		for _, x in list do
			local h = unhex(x)
			if h ~= nil then
				table.insert(guards, h)
			end
		end
	end
	if #guards == 0 then
		mark = nil   -- (the contract ended)
	end
end)
pcall(vise.events.on, "contractor_mark", function(x)
	mark = unhex(x)
	hidden = {}
end)
local lure_asked = nil
pcall(vise.events.on, "contractor_lured", function(n)
	if lure_asked ~= nil then
		tip((tonumber(n) or 0) > 0 and (lure_asked .. " Someone's coming.") or (lure_asked .. " Nobody heard."), 4)
		lure_asked = nil
	end
end)

local near = nil       -- the nearest other person, when ASSASSINATE is for anyone
local victims = {}     -- those you assassinated who are not the contract's (their bodies can be hidden)
local function people(with_near)
	local list = {}
	if mark ~= nil then
		list[1] = mark
	end
	for _, g in guards do
		list[#list + 1] = g
	end
	for _, v in victims do
		if not table.find(list, v) then
			list[#list + 1] = v
		end
	end
	if with_near and near ~= nil and not table.find(list, near) then
		list[#list + 1] = near
	end
	return list
end
-- The nearest person to you who is not yours (the partner) nor you: looked for a few times a second.
local scan_at, scan_out = 0, buffer.create(16)
local story_said = {}  -- the story's people already named in the log (once each)
-- The people this mod made (lib\contractor_crew.luau says each one): the game counts them as a
-- mission's people too, but they are never the story's.
local ours, ours_n = {}, 0
pcall(vise.events.on, "contractor_ours", function(x)
	local h = unhex(x)
	if h ~= nil and not ours[h] then
		if ours_n >= 600 then   -- (a long session: start the list again)
			ours, ours_n = {}, 0
		end
		ours[h], ours_n = true, ours_n + 1
	end
end)
-- One of the story's people (and why), never one of ours.
local function storys(h)
	if ours[h] then
		return false, nil
	end
	if STORY ~= nil then
		return STORY.is(h)
	end
	return ask("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h), "mission"
end
local unkillable = {}  -- people the game would not let die when assassinated (it protects them): no prompt again
local doubt = nil      -- { t, at }: someone just assassinated, to be looked at once more a moment later
-- Not to be offered: one of the story's people (unless CONFIG.story) or someone the game protects.
-- A contract's mark and guards are always offered (the mod made them mission entities itself).
local function off_limits(h)
	if h == mark or table.find(guards, h) then
		return false
	end
	if unkillable[h] then
		return true
	end
	if CONFIG.story then
		return false
	end
	return (storys(h))
end
local function scan(me, clock)
	if not CONFIG.anyone or clock < scan_at then
		return
	end
	scan_at = clock + CONFIG.scan_every
	near = nil
	local x, y, z = pos(me)
	if x == nil then
		return
	end
	local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, CONFIG.scan_reach, true, true,
		scan_out, false, true, true, true)
	if not ok or not yes(found) then
		return
	end
	local h = buffer.tostring(scan_out)
	if not valid(h) or h == me or not ask("PED::IS_PED_HUMAN", "h->b", h) then
		return
	end
	local ok2, partner = pcall(N, "PLAYER::_GET_PARTNER_PED", "->h")
	if ok2 and partner == h then
		return
	end
	-- The story's people: a named character's model (lib\contractor_story.luau), or made mission
	-- entities by the game's own scripts (the people this mod made are mission entities too: storys
	-- leaves them out).
	if not CONFIG.story then
		local story, why = storys(h)
		if story then
			if not story_said[h] then
				story_said[h] = true
				log("no ASSASSINATE on the story's people: " .. tostring(why))
			end
			return
		end
	end
	near = h
end
-- They have noticed something: alerted, in a fight, or running.
local function wary(h, me)
	return ask("PED::IS_PED_IN_COMBAT", "h,h->b", h, me) or ask("PED::IS_PED_FLEEING", "h->b", h)
		or ask("PED::_IS_PED_ALERTED", "h->b", h)
end

-- ---- ASSASSINATE -------------------------------------------------------------------------------
local prompt, prompt_on = nil, nil
local function prompt_off()
	if prompt ~= nil and Prompt ~= nil then
		pcall(Prompt.remove, prompt)
	end
	prompt, prompt_on = nil, nil
end
-- ENTITY::SET_ENTITY_HEALTH (0x03C13BE0, read from the game's code): the entity, the health, who
-- did it (none), and two switches.
local function kill(h)
	return pcall(N, "ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", h, 0, ZERO, false, false)
end
-- TASK::TASK_GRAPPLE (0x044C67F0) and TASK::TASK_MELEE (0x044C7610): one argument, a block of settings
-- (0x44 bytes, the same for both; read from the game's code and from how its own scripts fill it):
-- who acts at +0x00, on whom at +0x10, a switch at +0x20 (the game's scripts set it when it is the
-- player who acts), another at +0x21, flags at +0x28, a number at +0x2C and one at +0x34, the name of
-- one move at +0x3C (none: the game picks it from what the one who acts holds), flags at +0x40.
local WAYS = {
	{ "TASK::TASK_GRAPPLE", "the game's grab, as its missions give it to the player", b20 = 1, b21 = 1, u28 = 0x10, f2c = 1.0 },
	{ "TASK::TASK_GRAPPLE", "the game's grab, as its missions give it to others", u28 = 0x10, f2c = 2.0 },
	{ "TASK::TASK_MELEE", "the game's melee task, with the player's switch", b20 = 1, f34 = 1.0, u40 = 0x80 },
}
local function strike(me, t, w)
	w = w or WAYS[3]
	local b = buffer.create(72)
	buffer.writestring(b, 0x00, me)
	buffer.writestring(b, 0x10, t)
	buffer.writeu8(b, 0x20, w.b20 or 0)
	buffer.writeu8(b, 0x21, w.b21 or 0)
	buffer.writeu32(b, 0x28, w.u28 or 0)
	buffer.writef32(b, 0x2c, w.f2c or 0)
	buffer.writef32(b, 0x34, w.f34 or 0)
	buffer.writeu32(b, 0x40, w.u40 or 0)
	return pcall(N, w[1], "buf->i32", b)
end
local function health(h)
	local ok, hp = pcall(N, "ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
	return ok and type(hp) == "number" and hp or nil
end
-- PAD::SET_CONTROL_VALUE_NEXT_FRAME (0x04BD5E70: the pad, the control, how far it is pressed; as the
-- game's own scripts call it): the game sees that button held this frame. The controls are the game's
-- own (their names hashed): the grab, the blow inside a hold, the melee attack.
local GRAPPLE, GRAPPLE_ATTACK, MELEE_ATTACK = 0x2277FAE9, 0xADEAF48C, 0xB2F377E8
local function press(ctl)
	return pcall(N, "PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, ctl, 1.0)
end
local blow = nil    -- a move under way: { t, at, since, stage, hp, was (hurt by you before), sent, seen }
local function count(t)
	if t ~= mark and not table.find(guards, t) and not table.find(victims, t) then
		table.insert(victims, t)
		if #victims > 12 then
			table.remove(victims, 1)
		end
	end
end
-- A button pressed in pulses. The frame after a press the game is asked whether it saw it (for the log).
local function pulse(b, clock, ctl)
	if (clock - b.since) % (CONFIG.press_for + CONFIG.press_gap) < CONFIG.press_for then
		if b.last == ctl and ask("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, ctl) then
			b.seen = true
		end
		press(ctl)
		b.last, b.sent = ctl, (b.sent or 0) + 1
	else
		b.last = nil
	end
end
local function gripped(t)
	return ask("PED::GET_PED_IS_BEING_GRAPPLED", "h->b", t)
end
-- What the game says of the two of you (for the log: it tells which step of the move did not happen).
local function said(me, t)
	local ok, g = pcall(N, "PED::GET_PED_GRAPPLE_STATE", "h->i32", me)
	return string.format("you: in a fight %s, in a move %s, grapple state %s; they: held %s, health %s",
		tostring(ask("PED::IS_PED_IN_MELEE_COMBAT", "h->b", me)), tostring(ask("PED::IS_PED_PERFORMING_MELEE_ACTION", "h,i32,i32->b", me, 1, 0)),
		tostring(ok and g or "?"), tostring(gripped(t)), tostring(health(t)))
end
-- You have begun a move of the game (at rest the grapple state is -1).
local function engaged(me)
	local ok, g = pcall(N, "PED::GET_PED_GRAPPLE_STATE", "h->i32", me)
	return (ok and type(g) == "number" and g ~= -1) or ask("PED::IS_PED_IN_MELEE_COMBAT", "h->b", me)
		or ask("PED::IS_PED_PERFORMING_MELEE_ACTION", "h,i32,i32->b", me, 1, 0)
end
local function stage(b, name, clock, me, why)
	log(string.format("%s after %.1f s (%s; presses sent %d, seen by the game: %s) -> %s", why, clock - b.since, said(me, b.t),
		b.sent or 0, b.seen and "yes" or "no", name))
	b.stage, b.since, b.sent, b.seen, b.last = name, clock, 0, false, nil
end
local function finish(b, clock, me, why)
	blow = nil
	local ok, err = kill(b.t)
	doubt = { t = b.t, at = clock + 1.0 }
	log(ok and string.format("assassinated: %s (%.1f s in all; %s; presses sent %d, seen by the game: %s)", why, clock - b.at, said(me, b.t),
		b.sent or 0, b.seen and "yes" or "no")
		or ("the kill could not be made: " .. tostring(err)))
end
-- The move, step by step: the grab, then the finishing blow; the game's own stealth kill is left to run.
-- Whatever does not happen in its time is skipped, and in the end they are dead either way.
local function blow_tick(me, clock)
	local b = blow
	if not exists(b.t) or dead(b.t) then
		blow = nil
		log(string.format("assassinated: they died in the move (%s, %.1f s in all)", b.stage, clock - b.at))
		return
	end
	local hp = health(b.t)
	local hit = (hp ~= nil and b.hp ~= nil and hp < b.hp)
		or (not b.was and ask("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", b.t, me, true, true))
	local spent = clock - b.since
	if b.stage ~= "dying" and ask("PED::IS_PED_BEING_STEALTH_KILLED", "h->b", b.t) then
		stage(b, "dying", clock, me, "the game's own stealth kill began")
	elseif b.stage == "dying" then
		if not ask("PED::IS_PED_BEING_STEALTH_KILLED", "h->b", b.t) or spent >= CONFIG.dying_wait then
			finish(b, clock, me, "the game's stealth kill")
		end
	elseif b.stage == "grab" then
		-- One way of starting the move after another, until you are seen to act.
		if gripped(b.t) then
			stage(b, "finish", clock, me, "held")
		elseif hit then
			finish(b, clock, me, "a blow landed")
		elseif b.way > 0 and engaged(me) then
			if not b.busy then
				b.busy = clock
				log(string.format("way %d took: you act (%s)", b.way, said(me, b.t)))
			elseif clock - b.busy >= CONFIG.finish_wait then
				finish(b, clock, me, "the move ran its time")
			end
		elseif b.busy then
			finish(b, clock, me, "the move ended")
		elseif b.way == 0 or spent >= CONFIG.grab_wait then
			local w = WAYS[b.way + 1]
			if w == nil then
				finish(b, clock, me, "no way of starting the move took, dropped")
			else
				if b.way > 0 then
					log(string.format("way %d did nothing (%s)", b.way, said(me, b.t)))
				end
				b.way, b.since = b.way + 1, clock
				local ok, r = strike(me, b.t, w)
				log(string.format("way %d: %s: %s", b.way, w[2], ok and "given" or tostring(r)))
			end
		end
	elseif b.stage == "finish" then
		if not gripped(b.t) then
			stage(b, "after", clock, me, "the hold ended")
		elseif spent >= CONFIG.finish_wait then
			finish(b, clock, me, "held to the end")
		else
			pulse(b, clock, GRAPPLE_ATTACK)
		end
	elseif b.stage == "after" then
		-- The hold is over and they live: a finishing move of the game may still be playing.
		if not engaged(me) or spent >= 2.5 then
			finish(b, clock, me, "after the hold")
		end
	elseif hit then
		finish(b, clock, me, "the blow landed")
	elseif spent >= CONFIG.strike_wait then
		finish(b, clock, me, "no blow seen, dropped")
	elseif b.stage == "hit" then
		pulse(b, clock, MELEE_ATTACK)
	end
end

-- Nothing solid between you and them (walls, doors, cars, objects; people do not count): the
-- stealth library's ray from chest to chest, or the game's own answer when no ray could be made.
local function clear_to(me, h)
	if not CONFIG.walls then
		return true
	end
	local mx, my, mz = pos(me)
	local tx, ty, tz = pos(h)
	if mx == nil or tx == nil then
		return false
	end
	local blocked = nil
	if STEALTH ~= nil and type(STEALTH.ray) == "function" then
		local mask = type(STEALTH.C) == "table" and STEALTH.C.solid or 19
		blocked = STEALTH.ray(mx, my, mz + 0.25, tx, ty, tz + 0.25, mask)
	end
	if blocked == nil then
		-- (two entities, then two flags as the game's own scripts pass them, 1 and 1: read from the
		-- game's code)
		return ask("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,i32,i32->b", me, h, 1, 1)
	end
	return not blocked
end
local function target(me)
	local best, bd = nil, CONFIG.reach
	for _, h in people(true) do
		if exists(h) and not down(h) and not ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false)
			and not wary(h, me) and not off_limits(h) then
			local behind, d = STEALTH.behind(me, h, CONFIG.reach)
			if behind and d <= bd and clear_to(me, h) then
				best, bd = h, d
			end
		end
	end
	return best
end
local function assassinate(me, look, clock)
	if Prompt == nil or not CONFIG.assassinate then
		return
	end
	if blow ~= nil then
		blow_tick(me, clock)
		return
	end
	if look then
		local t = target(me)
		if t ~= prompt_on or (prompt ~= nil and not Prompt.exists(prompt)) then
			prompt_off()
		end
		if t ~= nil and prompt == nil then
			local ok, id = pcall(Prompt.on, t, "ASSASSINATE", 0, 0, 0.5)
			if ok and type(id) == "number" then
				prompt, prompt_on = id, t
			end
		end
	end
	if prompt ~= nil and Prompt.pressed(prompt) then
		local t = prompt_on
		prompt_off()
		if t ~= nil and exists(t) and not dead(t) then
			count(t)
			if CONFIG.strike then
				local ok, r = true, nil
				if CONFIG.strike == "task" then
					ok, r = strike(me, t)
				end
				if ok then
					blow = { t = t, at = clock, since = clock, hp = health(t), sent = 0, seen = false, way = 0,
						was = ask("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", t, me, true, true),
						stage = CONFIG.strike == "grab" and "grab" or CONFIG.strike == "task" and "task" or "hit" }
					log(string.format("the move begins (%s; %s)", blow.stage, said(me, t)))
					return
				end
				log("the game's melee task failed: " .. tostring(r))
			end
			local ok, why = kill(t)
			doubt = { t = t, at = clock + 1.0 }
			log(ok and "assassinated" or ("the kill could not be made: " .. tostring(why)))
		end
	end
end

-- ---- HIDE BODY -----------------------------------------------------------------------------------
-- A body is hidden by carrying it (the game's own pick-up) and putting it down among leaves
-- (lib\contractor_stealth.luau's S.leaves, at a lying body's heights), or by getting it into
-- water (ENTITY::IS_ENTITY_IN_WATER, as lib\contractor_yacht.luau asks it): dropped, thrown or
-- fallen in, carried there or not. The
-- game says which entity is picked up (ENTITY::_GET_IS_PICKED_UP) and whether you carry something
-- (ENTITY::_GET_IS_CARRYING_SOMETHING: one handle each, read from their code); a body right by
-- you while you carry something counts as the one carried, should the first not say so of people.
local carried = {}     -- body -> true on your shoulder; { x, y, z } once put down and coming to rest
local soak = {}        -- body -> looks in a row in water (above 0) or, once hidden by it, out of it (below 0)
local by_water = {}    -- body -> true while it is the water that hides it
local hide_at, tipped, said_how = 0, false, false
local function hide_set(h, on)
	hidden[h] = on or nil
	pcall(vise.events.emit, "contractor_hidden", (on and "" or "-") .. hex(h))
end
local function hiding(me, clock)
	if clock < hide_at then
		return
	end
	hide_at = clock + CONFIG.hide_every
	local mx, my, mz = pos(me)
	if mx == nil then
		return
	end
	local carrying = ask("ENTITY::_GET_IS_CARRYING_SOMETHING", "h->b", me)
	for _, h in people() do
		if exists(h) and down(h) then
			local x, y, z = pos(h)
			local c = carried[h]
			local told = ask("ENTITY::_GET_IS_PICKED_UP", "h->b", h)
			local up = told or (carrying and x ~= nil
				and math.sqrt((x - mx) ^ 2 + (y - my) ^ 2 + (z - mz) ^ 2) <= CONFIG.hide_near)
			if up then
				if c ~= true then
					carried[h] = true
					if not said_how then
						said_how = true
						log("a body is picked up (" .. (told and "the game says so of it" or "you carry something and it is by you") .. ")")
					end
					soak[h], by_water[h] = nil, nil
					if hidden[h] then
						hide_set(h, false)     -- out of its bush or the water: it can be found again
					end
					if CONFIG.hide_tip and not tipped then
						tipped = true
						tip("Put the body down in bushes or in water and nobody finds it.", 5)
					end
				end
			elseif ask("ENTITY::IS_ENTITY_IN_WATER", "h->b", h) then
				carried[h] = nil
				soak[h] = math.max(soak[h] or 0, 0) + 1
				if soak[h] >= CONFIG.water_looks and not hidden[h] then
					by_water[h] = true
					hide_set(h, true)
					log("a body is in the water: hidden")
					note("BODY HIDDEN", "IN THE WATER", "unseen")
				end
			elseif by_water[h] then
				soak[h] = math.min(soak[h] or 0, 0) - 1
				if soak[h] <= -CONFIG.dry_looks then
					soak[h], by_water[h] = nil, nil
					hide_set(h, false)
					log("a body is out of the water again: it can be found")
				end
			elseif c ~= nil and x ~= nil then
				soak[h] = nil
				if c == true or math.sqrt((x - c[1]) ^ 2 + (y - c[2]) ^ 2 + (z - c[3]) ^ 2) > CONFIG.hide_rest then
					carried[h] = { x, y, z }     -- put down: still coming to rest
				else
					carried[h] = nil
					local n = STEALTH.leaves(x, y, z, STEALTH.C.lie, CONFIG.bush_reach)
					log(string.format("a body was put down: leaves on %d of 8 sides (%d hide it) at %.1f %.1f %.1f", n, CONFIG.bush_sides, x, y, z))
					if n >= CONFIG.bush_sides then
						hide_set(h, true)
						note("BODY HIDDEN", "IN THE BUSHES", "unseen")
					end
				end
			end
		elseif carried[h] ~= nil or soak[h] ~= nil then
			carried[h], soak[h], by_water[h] = nil, nil, nil
		end
	end
end

-- ---- IN A BUSH -------------------------------------------------------------------------------------
-- Leaves round you: the game's ray out from your hips and your chest in 8 directions, stopped by
-- foliage but not by anything solid, in enough of them (the same test the guards' sight uses, so
-- the chip and what they see agree). Not while you run (leaves do not hide a runner).
local bush = { at = 0, on = false, out = 100 }
local function in_bush(me)
	local x, y, z = pos(me)
	if x == nil then
		return false
	end
	local ok, v = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", me)
	if ok and type(v) == "number" and v > STEALTH.C.run_speed then
		return false
	end
	local n = STEALTH.leaves(x, y, z, STEALTH.C.stand, CONFIG.bush_reach)
	return n >= CONFIG.bush_sides, n
end
local function bushes(me, clock, dt, contract)
	if not CONFIG.bush then
		return
	end
	if not bush.on then
		bush.out += dt
	end
	if clock < bush.at then
		return
	end
	bush.at = clock + CONFIG.bush_every
	local now, n = in_bush(me)
	if now ~= bush.on then
		log(now and string.format("in the bushes: leaves on %d of 8 sides", n or 0) or "out of the bushes")
	end
	if now and not bush.on then
		if bush.out >= (contract and CONFIG.bush_again or CONFIG.bush_again_off) then
			note("HIDDEN", "IN THE BUSHES", "leaf")
		end
		bush.out = 0
	end
	bush.on = now
end

-- ---- WHISTLE and COIN ----------------------------------------------------------------------------
local lure_at = -100
local was = {}
local function edge(name, now)
	local hit = now and not was[name]
	was[name] = now
	return hit
end
local function lures(me, clock)
	local w = edge("whistle", held(CONFIG.whistle_key) or held(CONFIG.whistle_pad))
	local c = edge("coin", held(CONFIG.coin_key) or held(CONFIG.coin_pad))
	if not (w or c) or #guards == 0 or clock < lure_at + CONFIG.wait then
		return
	end
	local x, y, z = pos(me)
	if x == nil then
		return
	end
	lure_at = clock
	if w then
		lure_asked = "You whistle."
		pcall(vise.events.emit, "contractor_lure", { x = x, y = y, z = z, r = CONFIG.whistle_reach })
		return
	end
	-- The coin: the way the camera looks (its heading, degrees from north, anticlockwise).
	local ok, _, _, rz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if not ok or type(rz) ~= "number" then
		return
	end
	local a = math.rad(rz)
	lure_asked = "You throw a coin."
	pcall(vise.events.emit, "contractor_lure", { x = x - math.sin(a) * CONFIG.coin_throw, y = y + math.cos(a) * CONFIG.coin_throw,
		z = z, r = CONFIG.coin_reach })
end

-- ---- Prone ---------------------------------------------------------------------------------------
local PRONE, prone_err = nil, false
if CONFIG.prone then
	local okr, lib = pcall(require, "contractor_prone")
	if okr and type(lib) == "table" then
		PRONE = lib
		PRONE.say = function(text)
			tip(text, 3)
		end
	else
		log("lib\\contractor_prone.luau is missing: no lying down (" .. tostring(lib) .. ")")
	end
end

-- ---- Every tick ----------------------------------------------------------------------------------
local clock, look_at = 0, 0
-- The game does not let you take out a weapon here (a safe place: it turns your weapon selection
-- off; scripts\.disabled\open_access.luau reads it the same way: you, and 0).
local unarmed_here = false
local function no_weapons_here(me)
	if not CONFIG.no_weapons then
		return false
	end
	return ask("WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED", "h,u32->b", me, 0)
end
vise.on_tick(function(dt)
	dt = (type(dt) == "number" and dt > 0 and dt < 1) and dt or 1 / 30
	clock += dt
	if STEALTH == nil then
		return
	end
	local contract = mark ~= nil or #guards > 0
	if not contract and not CONFIG.anyone then
		if prompt ~= nil then
			prompt_off()
		end
		return
	end
	STEALTH.tick(dt)
	local ok, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not valid(me) then
		return
	end
	if PRONE ~= nil then
		local okp, why = pcall(PRONE.tick, dt, me, edge("prone", held(CONFIG.prone_key) or held(CONFIG.prone_pad)))
		if not okp and not prone_err then
			prone_err = true
			log("prone stopped: " .. tostring(why))
		end
	end
	local look = clock >= look_at
	if look then
		look_at = clock + 0.2
		if mark ~= nil and not exists(mark) and #guards == 0 then
			mark = nil
			return
		end
	end
	if ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", me, false) then
		prompt_off()
		blow = nil
		return
	end
	scan(me, clock)
	if doubt ~= nil and clock >= doubt.at then
		local t = doubt.t
		doubt = nil
		if exists(t) and not dead(t) then
			unkillable[t] = true
			prompt_off()
			log("the game would not let them die (it protects them): no ASSASSINATE on them again (model "
				.. tostring(STORY ~= nil and STORY.key(t) or "?") .. ")")
		end
	end
	if look then
		local was = unarmed_here
		unarmed_here = no_weapons_here(me)
		if unarmed_here ~= was then
			log(unarmed_here and "no weapons here: ASSASSINATE is off" or "weapons allowed again: ASSASSINATE is back")
		end
	end
	if unarmed_here and blow == nil then
		prompt_off()
	else
		assassinate(me, look, clock)
	end
	hiding(me, clock)
	if contract then
		lures(me, clock)
	end
	bushes(me, clock, dt, contract)
end)

log("loaded: come up behind anyone who has not noticed you for ASSASSINATE; carry a body into bushes, or get it into water, to hide it; on a contract H whistles and J throws a coin")
