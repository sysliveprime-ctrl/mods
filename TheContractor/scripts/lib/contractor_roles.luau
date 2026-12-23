-- contractor_roles.luau (The Contractor): what a disguise makes you to the people it belongs to, and the
-- body left in its underwear. Used by contractor_cover.luau.
--
-- Roles: the person whose clothes you take belongs to a relationship group (the game's "who likes whom":
-- construction workers, security, police ...) and to a faction (the owner of places such as a building
-- site, where a stranger is trespassing). While you wear their clothes and your cover holds:
--   * their group, and the group of anyone near you of the same faction, and you respect each other
--     (PED::SET_RELATIONSHIP_BETWEEN_GROUPS, both ways), so they do not turn on you for being there;
--   * your crimes against that faction are not counted (LAW::_BLOCK_ENTITY_CRIMES_FOR_FACTION): you are
--     not trespassing on your own site. In police clothes this goes for every faction near you, the
--     police's own too (stations, impound lots): contractor_cover.luau keeps the law itself then (an
--     officer hurt, or a second person hurt in front of the police, blows the cover).
-- What it was before comes back when the cover ends (blown, your own clothes, or other clothes).
-- Every native's argument layout was checked against the game's own handler (1.0.2.1).
--
-- Underwear: the body you took the clothes from is left in its own skin and underwear. Its body pieces
-- (head, hair, skin), its piercings and a plain pair of underwear from the game's wardrobe go into an
-- outfit collection, contractor-dress.asi (version 7) asks the game for it, and it is put on the body
-- (method from Modmee Character Editor, GPL-3.0; credit KLVS and Z-ROX). Catalogue piece hashes: the
-- wardrobe catalogue of VISE (letilav0, MIT) and Kerosene (ACDevkit and contributors, MIT).
local M = {}
local N = vise.native.call
local api = nil   -- from the cover script: log, ask, dress_state, next_id

-- Plain underwear from the game's wardrobe (kit hashes, base variant).
local BASE = "44e21c90"
local UNDER = {
	men = { "26c92478" },               -- THIS/THAT Swim Shorts, Black Nylon
	women = { "c83cacb1", "b6ba92d3" }, -- Eris Basics Thin Strap Bra, Black; Skimpy Hike Bikini Bottoms, Black & Taupe
}
local RESPECT = 1   -- the game's relationship levels: 0 companion, 1 respect, 2 like, 3 neutral, 4 dislike, 5 hate

local function yes(v)
	return v == true or (type(v) == "number" and v ~= 0)
end
local function u32(v)
	return type(v) == "number" and bit32.band(v, 0xFFFFFFFF) or 0
end
local function get(name, sig, ...)
	local ok, v = pcall(N, name, sig, ...)
	return ok and v or nil
end

function M.init(a)
	api = a
end

-- ---- Disguise kinds: what the clothes make you, and what that lets you do ----
-- Each perk is something the roles below really do: "group" (their people take you for one of
-- them), "ground" (no trespassing where their faction owns the ground), "anywhere" (no trespassing
-- on anyone's ground) and "detail" (the bodyguard roles in contractor.luau). A perk is shown only
-- when it applies to the person whose clothes these were.
M.KINDS = {
	police = { name = "POLICE UNIFORM", icon = "badge", perks = {
		{ "Officers take you for one of them", "group" },
		{ "Stations, impound lots and restricted areas are open to you", "anywhere" },
		{ "Officers overlook small crimes", "law" },
		{ "A calm bodyguard detail lets you close", "detail" } } },
	security = { name = "SECURITY UNIFORM", icon = "shield", perks = {
		{ "Guards take you for one of them", "group" },
		{ "Their post is open to you", "ground" } } },
	construction = { name = "WORK CLOTHES", icon = "hardhat", perks = {
		{ "The crew takes you for one of them", "group" },
		{ "Building sites are open to you", "ground" } } },
	pilot = { name = "PILOT UNIFORM", icon = "plane", perks = {
		{ "Airport staff take you for one of them", "group" },
		{ "The airport is open to you", "ground" } } },
	sailor = { name = "CREW CLOTHES", icon = "anchor", perks = {
		{ "Boat crews take you for one of them", "group" },
		{ "Docks and decks are open to you", "ground" } } },
	fire = { name = "FIRE GEAR", icon = "flame", perks = {
		{ "Firefighters take you for one of them", "group" },
		{ "Their station is open to you", "ground" } } },
	medic = { name = "MEDIC UNIFORM", icon = "medic", perks = {
		{ "Medics take you for one of them", "group" },
		{ "Their ward is open to you", "ground" } } },
	military = { name = "MILITARY UNIFORM", icon = "star", perks = {
		{ "Troops take you for one of them", "group" },
		{ "Their base is open to you", "ground" } } },
	navy = { name = "NAVY UNIFORM", icon = "anchor", perks = {
		{ "Sailors take you for one of them", "group" },
		{ "Their base is open to you", "ground" } } },
	staff = { name = "STAFF CLOTHES", icon = "idcard", perks = {
		{ "Coworkers take you for one of them", "group" },
		{ "Their workplace is open to you", "ground" } } },
	guard = { name = "BODYGUARD SUIT", icon = "shades", perks = {
		{ "The detail takes you for one of them", "detail" },
		{ "Only their lead can see through it", "detail" } } },
	guest = { name = "PARTY CLOTHES", icon = "glass", perks = {
		{ "At their party nobody looks twice", "detail" },
		{ "Keep your distance from their security", "detail" } } },
	-- Swimwear (a bikini, trunks), whoever wore it: a guest at any pool or boat party.
	swim = { name = "SWIMWEAR", icon = "glass", perks = {
		{ "At pool and boat parties nobody looks twice", "detail" },
		{ "Keep your distance from their security", "detail" } } },
	civilian = { name = "THEIR CLOTHES", icon = "mask", perks = {
		{ "Their friends take you for one of them", "group" } } },
}
-- The vehicle keycard each kind carries: which vehicles it opens (contractor_vehicles.luau kinds) and
-- the line the feed shows for it.
M.KEYCARD = {
	police = { opens = { police = true }, line = "Police vehicle keycard" },
	military = { opens = { military = true }, line = "Military vehicle keycard" },
	navy = { opens = { military = true, boat = true }, line = "Navy vessel keycard" },
	pilot = { opens = { air = true }, line = "Aircraft keycard" },
	sailor = { opens = { boat = true }, line = "Boat keycard" },
	construction = { opens = { industrial = true }, line = "Construction vehicle keycard" },
	fire = { opens = { fire = true }, line = "Fire truck keycard" },
	medic = { opens = { medic = true }, line = "Ambulance keycard" },
	security = { opens = { security = true }, line = "Security van keycard" },
}

-- Who wore them: first by their model (contractor_uniforms.luau: every service person of the game,
-- named from VISE's ped table), then by what the game says of them (32-bit hashes seen in play:
-- the police's and the security guards' groups, the police's and a building site's factions).
local UNIFORMS = {}
do
	local ok, t = pcall(require, "contractor_uniforms")
	if ok and type(t) == "table" then
		UNIFORMS = t
	end
end
local MATCH = {
	group = { [0xA49E591C] = "police", [0x1C02219E] = "construction", [0xB85C6736] = "security" },
	faction = { [0x3F0DC507] = "police", [0x639CCD75] = "police", [0xC0518001] = "construction" },
	role = { [0x23FE66D8] = "police" },
	model = {},
}
-- A model's disguise kind and whether they are senior (they can see through it), or nil.
function M.uniform(model)
	local u = UNIFORMS[model or 0]
	if type(u) ~= "string" then
		return nil, false
	end
	local senior = string.sub(u, -1) == "!"
	return senior and string.sub(u, 1, -2) or u, senior
end
for name, kind in { COP = "police", POLICE = "police", SHERIFF = "police", SWAT = "police", SECURITY_GUARD = "security",
	PRIVATE_SECURITY = "security", FIREMAN = "fire", MEDIC = "medic", REL_CONSTRUCTION = "construction",
	REL_SECURITY = "security", REL_AIRPORT = "pilot", REL_PILOT = "pilot", REL_SAILOR = "sailor",
	REL_MARINA = "sailor", REL_FIRE = "fire", REL_MEDIC = "medic" } do
	local ok, h = pcall(vise.joaat, name)
	if ok and type(h) == "number" then
		MATCH.group[bit32.band(h, 0xFFFFFFFF)] = MATCH.group[bit32.band(h, 0xFFFFFFFF)] or kind
	end
end
M.MATCH = MATCH

-- The kind of disguise: `special` is the cover script's own role for the contract's people
-- ("guard", "guest") or "police" when the game calls them police.
function M.kind(info, special)
	if special == "guard" or special == "guest" or special == "swim" then
		return special
	end
	if info ~= nil then
		local k = M.uniform(info.model) or MATCH.model[info.model or 0] or MATCH.role[info.role]
			or MATCH.group[info.group] or MATCH.faction[info.faction]
		if k == nil and info.cop then
			k = "police"
		end
		if k ~= nil then
			return k
		end
		if info.faction ~= 0 then
			return "staff"
		end
	end
	return special == "police" and "police" or "civilian"
end

-- The perks that apply to these clothes.
function M.perks(kind, info)
	local list = {}
	local def = M.KINDS[kind] or M.KINDS.civilian
	for _, p in def.perks do
		local need = p[2]
		if need == "group" and info ~= nil and info.group == 0 then
			continue
		elseif need == "ground" and (info == nil or info.faction == 0 or info.cop) then
			continue
		end
		table.insert(list, p[1])
	end
	return list
end

-- ---- Who someone is ----
function M.read(h)
	return {
		group = u32(get("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)),
		faction = u32(get("ENTITY::_GET_ENTITY_FACTION", "h->u32", h)),
		law = u32(get("LAW::_GET_LAW_FACTION_OF_PED", "h->u32", h)),
		role = u32(get("PED::_GET_PED_ROLE", "h->u32", h)),
		model = u32(get("ENTITY::GET_ENTITY_MODEL", "h->u32", h)),
		cop = api.ask("PED::_IS_PED_A_COP", "h->b", h),
	}
end
function M.describe(i)
	return string.format("model %08x, group %08x, faction %08x, law faction %08x, role %08x%s (kind %s)", i.model or 0,
		i.group, i.faction, i.law, i.role, i.cop and ", police" or "", M.kind(i, nil))
end

-- ---- Roles ----
-- { info, kind, me = player's group, groups = { [group] = { was_to, was_from } }, factions = { [faction] = true } }
local active = nil

local function respect(group, me, player, sample)
	if active == nil or group == 0 or group == me or active.groups[group] ~= nil then
		return
	end
	-- What it was, so it can be put back (read between one of them and you, both ways; neutral if unknown).
	local to, from = 3, 3
	if sample ~= nil then
		local a = get("PED::GET_RELATIONSHIP_BETWEEN_PEDS", "h,h->i32", sample, player)
		local b = get("PED::GET_RELATIONSHIP_BETWEEN_PEDS", "h,h->i32", player, sample)
		to = type(a) == "number" and a >= 0 and a <= 5 and a or 3
		from = type(b) == "number" and b >= 0 and b <= 5 and b or 3
	end
	active.groups[group] = { to, from }
	pcall(N, "PED::SET_RELATIONSHIP_BETWEEN_GROUPS", "i32,u32,u32->", RESPECT, group, me)
	pcall(N, "PED::SET_RELATIONSHIP_BETWEEN_GROUPS", "i32,u32,u32->", RESPECT, me, group)
	api.log(string.format("role: group %08x and you respect each other now (it was %d / %d)", group, to, from))
end

-- Your crimes against a faction (trespassing on its ground) are not counted while the role is on.
local function open_ground(faction, player)
	if active == nil or faction == 0 or active.factions[faction] ~= nil then
		return   -- (already open, or kept closed: false)
	end
	active.factions[faction] = true
	pcall(N, "LAW::_BLOCK_ENTITY_CRIMES_FOR_FACTION", "h,u32,b->", player, faction, true)
	api.log(string.format("role: faction %08x's ground is open to you", faction))
end

-- The clothes of `victim` (read with M.read before they changed) are on `player`. Gives back the kind.
-- M.ORDER: every kind, in the admin panel's order.
M.ORDER = { "police", "security", "construction", "pilot", "sailor", "fire", "medic", "military", "navy", "staff",
	"guard", "guest", "swim", "civilian" }
function M.on(info, player, victim, special, force)
	M.off(player)
	-- force: a kind set by hand (the admin panel).
	local kind = (force ~= nil and M.KINDS[force] ~= nil) and force or M.kind(info, special)
	local me = u32(get("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", player))
	active = { info = info, kind = kind, me = me, groups = {}, factions = {}, at = 0 }
	if info ~= nil then
		respect(info.group, me, player, victim)
		if kind == "police" then
			-- Police clothes: the police's own ground too (contractor_cover.luau keeps the law).
			open_ground(info.faction, player)
			open_ground(info.law, player)
			open_ground(0x3F0DC507, player)
		else
			if not info.cop then
				open_ground(info.faction, player)
			end
			-- The law's own factions stay as they are: the police still see what you do.
			if info.law ~= 0 then
				active.factions[info.law] = false
			end
			if info.cop then
				active.factions[info.faction] = false
			end
		end
	end
	api.log("role: on as " .. kind)
	return kind
end

-- The cover is over: everything as it was.
function M.off(player)
	local a = active
	if a == nil then
		return
	end
	active = nil
	for group, was in a.groups do
		pcall(N, "PED::SET_RELATIONSHIP_BETWEEN_GROUPS", "i32,u32,u32->", was[1], group, a.me)
		pcall(N, "PED::SET_RELATIONSHIP_BETWEEN_GROUPS", "i32,u32,u32->", was[2], a.me, group)
	end
	if player ~= nil then
		for faction, on in a.factions do
			if on then
				pcall(N, "LAW::_BLOCK_ENTITY_CRIMES_FOR_FACTION", "h,u32,b->", player, faction, false)
			end
		end
	end
	api.log("role: off (relationships and factions as they were)")
end
function M.on_now()
	return active ~= nil
end
-- What the role is to a contract's people (contractor.luau, lib\contractor_crew.luau): swimwear is a guest's.
function M.role_now()
	local k = active ~= nil and active.kind or "civilian"
	return (k == "police" or k == "guard" or k == "guest") and k or (k == "swim" and "guest" or "civilian")
end

-- ---- Swimwear ----
-- A bikini or trunks make you a guest at a pool or boat party, like a uniform: whoever wore them,
-- and your own too (17 Dec 2026). Read from the garments on (contractor_cover.luau's list of
-- { kit, var, cat }): nothing that covers (a top, trousers, a skirt, a dress), and a swimsuit, or
-- a bra top on a woman, or shorts on a man.
local SWIMSUIT, BRAS, SHORTS = 0x1FA32872, 0xA997270C, 0x917311A8
local COVERS = { [0xB82D0DBA] = true, [0xB7174333] = true, [0x1B3E549C] = true, [0x3F50F104] = true, [0x690FFEE0] = true,
	[0x70D4BE6A] = true, [0x96B79275] = true, [0x485EE834] = true, [0xAC641C9A] = true, [0xE067789F] = true,
	[0x1D4C528A] = true, [0xA0E3AB7F] = true }   -- jackets, T-shirts, shirts, tank tops, sweatshirts, hoodies, corset tops, vests, gilets, dresses, trousers, skirts
function M.swim(list, ped)
	local suit, bra, shorts = false, false, false
	for _, g in list or {} do
		if COVERS[g.cat] then
			return false
		end
		suit, bra, shorts = suit or g.cat == SWIMSUIT, bra or g.cat == BRAS, shorts or g.cat == SHORTS
	end
	if suit then
		return true
	elseif not (bra or shorts) then
		return false
	end
	local male = yes(get("PED::IS_PED_MALE", "h->b", ped))
	return (male and shorts) or (not male and bra)
end
-- Your own clothes, asked about once a second by contractor_cover.luau. `list`: nil while a
-- disguise is on (that has its own role), your garments while a party is on, else anything.
-- `party`: the contract's security while it has guests too (the table itself: a new one is a new
-- detail, told again), nil with no party. In swimwear at a party you are a guest
-- ("contractor_disguise"), with a chip to say so; two readings the same before anything changes
-- (the game dresses you in steps).
local own = { role = "none", seen = "none", n = 0, party = nil, calls = 0, noted = -100 }
function M.own(list, party, ped)
	own.calls += 1   -- (one a second: the chip comes at most once a minute)
	if list == nil then
		own.role, own.seen, own.n, own.party = "none", "none", 0, nil
		return nil
	end
	if party ~= own.party then
		own.party, own.role = party, nil   -- (whatever you wear is said again: the main script may be new)
	end
	if party and #list == 0 then
		return nil   -- (nothing read just now)
	end
	local now = party and M.swim(list, ped) and "guest" or "none"
	if now ~= own.seen then
		own.seen, own.n = now, 0
	end
	own.n += 1
	if now == own.role or own.n < 2 then
		return nil
	end
	own.role = now
	pcall(vise.events.emit, "contractor_disguise", now)
	if now == "guest" and own.calls - own.noted > 60 then
		own.noted = own.calls
		pcall(vise.events.emit, "contractor_note", { name = "SWIMWEAR", icon = "glass", secs = 7,
			text = "A guest at their party. Keep clear of security." })
	end
	if api ~= nil then
		api.log("role: your own clothes: " .. (now == "guest" and "swimwear, a guest at the party" or "no guest's (or the party is over)"))
	end
	return now
end
function M.kind_now()
	return active ~= nil and active.kind or nil
end

-- The kinds that are a uniform: one worn anywhere is taken for theirs by everyone in the same
-- uniform, whatever site or company they work for (each site is its own faction to the game, so
-- the clothes of one only opened that one, 2026-12-16). The military and the navy are one service.
-- Staff (a shop's, a hotel's) are not: only the same clothes or the same workplace count.
local SERVICE = { police = "police", security = "security", construction = "construction", pilot = "pilot",
	sailor = "sailor", fire = "fire", medic = "medic", military = "forces", navy = "forces" }

-- Now and then, while a role is on: people near you who wear the same uniform, or work at the same
-- place (the foreman, the workers), take you for one of them, and their ground is open to you; in a
-- police uniform, nobody's ground is closed to you (the police's included).
function M.tick(clock, player, near)
	local a = active
	if a == nil or clock < a.at then
		return
	end
	a.at = clock + 2
	a.seen = a.seen or {}
	local anywhere = a.kind == "police"
	local service = SERVICE[a.kind]
	for _, h in near do
		local s = a.seen[h]
		if s == nil then
			local i = M.read(h)
			s = { info = i, kind = M.kind(i, nil) }
			a.seen[h] = s
		end
		local i = s.info
		local f = i.faction
		local same = (a.info ~= nil and f ~= 0 and f == a.info.faction)
			or (service ~= nil and SERVICE[s.kind] == service)
			or (a.info ~= nil and i.model ~= 0 and i.model == a.info.model)
		if same then
			if a.groups[i.group] == nil and i.group ~= 0 then
				api.log("role: " .. M.describe(i) .. ": one of yours")
			end
			respect(i.group, a.me, player, h)
			if f ~= 0 and (anywhere or not i.cop) then
				open_ground(f, player)
			end
		elseif f ~= 0 and anywhere then
			open_ground(f, player)
		end
		if anywhere then
			open_ground(i.law, player)
		end
	end
end

-- ---- What a body has on: its own pieces (head, hair, skin: "managed" kits) and the rest ----
local function kits(ped)
	local body, rest = {}, {}
	local at = tonumber(get("PED::_GET_EQUIPPED_ITEM_KIT_DATA_FOR_PED", "h->u64", ped))
	if at == nil or at < 0x10000 then
		return nil
	end
	local ok, head = pcall(vise.memory.read, at, 0x28)
	if not ok or head == nil or buffer.len(head) < 0x28 then
		return nil
	end
	local n, size = buffer.readu32(head, 8), buffer.readu32(head, 0x10)
	if n == 0 or n > 200 or size < 12 or size > 64 then
		return nil
	end
	for i = 0, n - 1 do
		local oke, e = pcall(vise.memory.read, at + 0x28 + i * size, 12)
		if oke and e ~= nil and buffer.len(e) >= 12 then
			local kit, var = buffer.readu32(e, 0), buffer.readu32(e, 4)
			if kit ~= 0 then
				table.insert(api.ask("MISC::_IS_KIT_MANAGED", "u32->b", kit) and body or rest,
					{ kit = kit, var = var, cat = u32(get("MISC::_GET_KIT_CATEGORY", "u32->u32", kit)) })
			end
		end
	end
	return body, rest
end

-- ---- The body left in its underwear ----
local strip = nil   -- { victim, pieces, st, coll, id, until_, id1, id2 }

-- Read now, while the body still has its clothes: `keep` says which of the rest stay on (piercings).
function M.strip_read(victim, female, keep)
	local body, rest = kits(victim)
	if body == nil or #body < 4 then
		return nil
	end
	local pieces = {}
	for _, k in body do
		table.insert(pieces, string.format("%08x:%08x", k.kit, k.var))
	end
	for _, k in rest do
		if keep[k.cat] then
			table.insert(pieces, string.format("%08x:%08x", k.kit, k.var))
		end
	end
	for _, kit in UNDER[female and "women" or "men"] do
		table.insert(pieces, kit .. ":" .. BASE)
	end
	return pieces
end

-- Started once the clothes are on you (the plugin takes one job at a time).
function M.strip_start(victim, pieces, who)
	if pieces == nil or strip ~= nil then
		return
	end
	local st = api.dress_state()
	if st == nil or st.version < 7 then
		return   -- an older contractor-dress.asi: the body keeps its clothes
	end
	strip = { victim = victim, pieces = pieces, who = who, st = "make" }
end
function M.busy()
	return strip ~= nil
end

function M.strip_tick(clock)
	local s = strip
	if s == nil then
		return
	end
	if s.st == "make" then
		local c = get("MISC::_REQUEST_OUTFIT_COLLECTION", "->u32")
		if type(c) ~= "number" or bit32.band(c, 0xFFFF) == 0xFFFF then
			strip = nil
			return
		end
		s.coll = c
		local n = 0
		for _, p in s.pieces do
			local k, v = string.match(p, "^(%x+):(%x+)$")
			if api.ask("MISC::_INSERT_OUTFIT_COLLECTION_ITEM", "u32,u64->b", c, "0x" .. v .. k) then
				n += 1
			end
		end
		s.id = api.next_id()
		vise.log(string.format("contractor_dress: %d %s request %x", s.id, s.who, c))
		s.st, s.until_ = "ask", clock + 8
		api.log(string.format("underwear: %d of %d pieces in collection %x; asked for", n, #s.pieces, c))
	elseif s.st == "ask" then
		pcall(vise.input.is_key_down, 0xE8)
		local st = api.dress_state()
		if st ~= nil and st.answered == s.id then
			if st.result ~= 6 then
				s.st = "done"
				return
			end
			local ok, i1, i2 = pcall(N, "MISC::_GET_APPEARANCE_OF_OUTFIT_COLLECTION", "u32->u64,u32", s.coll)
			if not ok or i1 == nil then
				s.st = "done"
				return
			end
			s.id1, s.id2, s.st, s.until_ = i1, i2, "load", clock + 10
		elseif clock > s.until_ then
			s.st = "done"
		end
	elseif s.st == "load" then
		local loaded = api.ask("MISC::_HAS_OUTFIT_REQUEST_LOADED", "u64,u32->b", s.id1, s.id2)
		if loaded or clock > s.until_ then
			local ok, r = pcall(N, "INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "h,u64,u32,b->b", s.victim, s.id1, s.id2, false)
			api.log("underwear: the body is left in its underwear: " .. tostring(ok and yes(r)))
			s.st, s.until_ = "hold", clock + 8
		end
	elseif s.st == "hold" then
		if clock > s.until_ then
			s.st = "done"
		end
	end
	if s.st == "done" then
		if s.coll ~= nil then
			pcall(N, "MISC::_RELEASE_OUTFIT_COLLECTION", "u32->", s.coll)
		end
		strip = nil
	end
end

return M
