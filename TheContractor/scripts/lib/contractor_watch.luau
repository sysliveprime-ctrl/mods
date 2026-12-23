-- contractor_watch.luau (The Contractor): suspicion for every disguise. Used by contractor_cover.luau.
--
-- While a disguise's cover holds, the people near you who can see you fill a suspicion meter; full,
-- they see through it and the cover is blown. Who can (the model of each person: contractor_uniforms
-- via contractor_roles):
--   * the senior ones of your disguise's kind: a tactical officer or SWAT for a police uniform, the
--     head of security for a guard's, the site supervisor for work clothes, a pilot for airport
--     staff, the captain for a boat crew, a doctor for a medic, the manager (of that very workplace)
--     for staff clothes. They look hard at anyone in their people's clothes: close up, a few seconds;
--   * your "colleagues", in the same kind of clothes: only when you linger right next to them, or do
--     something odd where they see it (a gun raised, running, standing over a body);
--   * the police, whatever you wear: a gun raised or standing over a body where they see it.
-- Nobody sees through a stranger's own clothes ("civilian") just by looking. The contract's bodyguards
-- and guests ("guard", "guest") are left to contractor_crew.luau, which has its own meter.
local W = {}
local N = vise.native.call
local STEALTH = require("contractor_stealth")   -- who sees what: view cones, walls, bushes

W.CONFIG = {
	sight = 15,          -- metres within which anyone notices anything
	close = 5,           -- metres within which a senior one looks at full strength (less up to `sight`)
	senior = 0.28,       -- suspicion a second from a senior one close up (full in under 4 seconds)
	colleague = 0.08,    -- from a colleague you stand next to (within `next_to`)
	next_to = 3.5,
	raised = 0.6,        -- a gun raised where they see it (seniors, colleagues and the police)
	running = 0.15,      -- running where a senior one or a colleague sees it
	over = 0.5,          -- standing over a body where they see it
	calm_down = 0.08,    -- how fast it fades when nobody looks
}
local C = W.CONFIG

-- What a senior one of each kind is called (for "... saw through your disguise").
local SENIOR = {
	police = "a tactical officer", security = "their head of security", construction = "the site supervisor",
	pilot = "a pilot", sailor = "the captain", fire = "a station firefighter", medic = "a doctor",
	navy = "an officer", military = "an officer", staff = "the manager",
}
local COLLEAGUE = {
	police = "a fellow officer", security = "another guard", construction = "one of the crew", pilot = "airport staff",
	sailor = "one of the crew", fire = "a firefighter", medic = "a medic", navy = "a sailor", military = "a soldier",
	staff = "a coworker",
}

local api = nil
function W.init(a)
	api = a   -- { ask = function(name, sig, ...) -> bool, uniform = function(model) -> kind, senior }
end
local function ask(name, sig, ...)
	if api ~= nil then
		return api.ask(name, sig, ...)
	end
	local ok, v = pcall(N, name, sig, ...)
	return ok and (v == true or v == 1)
end
local function u32(v)
	return type(v) == "number" and bit32.band(v, 0xFFFFFFFF) or 0
end
local function get(name, sig, ...)
	local ok, v = pcall(N, name, sig, ...)
	return ok and v or nil
end

local state = nil   -- { kind, group, faction, sus, who, cache = { [h] = { kind, senior, group, faction, cop } } }

-- A disguise's cover began (kind, and what the game said of its owner: contractor_roles' info).
function W.start(kind, info)
	state = { kind = kind, group = info and info.group or 0, faction = info and info.faction or 0, sus = 0, who = nil,
		cache = {} }
end
function W.stop()
	state = nil
end
function W.level()
	return state ~= nil and state.sus or 0
end
-- The admin panel: suspicion set by hand (0..1).
function W.set(v)
	if state ~= nil then
		state.sus = math.clamp(tonumber(v) or 0, 0, 1)
		if state.sus == 0 then
			state.who = nil
		end
	end
end
function W.watcher()
	return state ~= nil and state.who or nil
end

local function about(h)
	local c = state.cache[h]
	if c == nil then
		local model = u32(get("ENTITY::GET_ENTITY_MODEL", "h->u32", h))
		local kind, senior = nil, false
		if api ~= nil and api.uniform ~= nil then
			kind, senior = api.uniform(model)
		end
		local cop = ask("PED::_IS_PED_A_COP", "h->b", h)
		if kind == nil and cop then
			kind = "police"
		end
		c = { kind = kind, senior = senior == true, cop = cop or kind == "police",
			group = u32(get("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", h)),
			faction = u32(get("ENTITY::_GET_ENTITY_FACTION", "h->u32", h)) }
		state.cache[h] = c
	end
	return c
end

-- Every quarter second or so, while the cover holds. you: { player, x, y, z, raised, running, over },
-- near: handles of the people near you, down(h): true when they are down (they see nothing).
-- Gives back who saw through you (a phrase, and whether they were police), or nil.
function W.tick(dt, you, near, down)
	STEALTH.tick(dt)
	local s = state
	if s == nil or s.kind == "guard" or s.kind == "guest" then
		return nil
	end
	local fill, top, top_who, top_cop = 0, 0, nil, false
	for _, h in near do
		if h ~= you.player and not down(h) then
			local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
			if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
				local d = math.sqrt((x - you.x) ^ 2 + (y - you.y) ^ 2 + ((z - you.z) * 0.5) ^ 2)
				if d <= C.sight then
					local c = about(h)
					local same = c.kind ~= nil and c.kind == s.kind
					local senior = same and c.senior
					-- A navy officer is senior to the troops too.
					if s.kind == "military" and c.kind == "navy" and c.senior then
						senior = true
					end
					if senior and s.kind == "staff" then
						-- A manager only knows their own workplace's people.
						senior = (c.faction ~= 0 and c.faction == s.faction) or (c.group ~= 0 and c.group == s.group)
					end
					local rate, who = 0, nil
					-- In police clothes, a raised gun or a body is part of the job: only the look counts.
					local acts = s.kind ~= "police"
					if senior or same or c.cop then
						local reach = d <= C.close and 1 or math.max(0, (C.sight - d) / (C.sight - C.close))
						if senior then
							rate += C.senior * reach
						elseif same and d <= C.next_to then
							rate += C.colleague
						end
						if acts and you.raised then
							rate += C.raised * reach
						end
						if acts and you.over then
							rate += C.over * reach
						end
						if acts and you.running and (senior or same) then
							rate += C.running * reach
						end
						who = senior and SENIOR[s.kind] or same and COLLEAGUE[s.kind] or "a police officer"
					end
					if rate > 0 and (STEALTH.sees(h, you.player)) then
						fill += rate
						if rate > top then
							top, top_who, top_cop = rate, who, c.cop
						end
					end
				end
			end
		end
	end
	if fill > 0 then
		s.sus = math.min(1, s.sus + fill * dt)
		s.who = top_who
	else
		s.sus = math.max(0, s.sus - C.calm_down * dt)
		if s.sus == 0 then
			s.who = nil
		end
	end
	if s.sus >= 1 and top_who ~= nil then
		return top_who, top_cop
	end
	return nil
end

return W
