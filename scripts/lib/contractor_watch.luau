-- contractor_watch.luau (The Contractor): подозрение для каждого замаскирования. Используется
-- contractor_cover.luau.
--
-- Пока маскировка держится, люди рядом с тобой, которые могут тебя видеть, заполняют шкалу
-- подозрения; заполнившись, они видят насквозь и маскировка сорвана. Кто может (модель каждого
-- человека: contractor_uniforms через contractor_roles):
--   * старшие твоего типа маскировки: тактик или SWAT для формы полиции, начальник охраны для
--     охранника, прораб для стройкомбинезона, пилот для персонала аэропорта, капитан для команды
--     катера, доктор для медика, управляющий (того самого места) для рабочей формы. Они приглядываются
--     к каждому в форме своих людей: вблизи, несколько секунд;
--   * твои «коллеги» в той же форме: только когда ты задерживаешься прямо рядом с ними или делаешь
--     что-то странное на их виду (поднятое оружие, бег, стоишь над трупом);
--   * полиция, что бы ты ни носил: поднятое оружие или труп на их виду.
-- Никто не видит насквозь чужую собственную одежду («гражданский») просто от взгляда. Охранники
-- контракта и гости («охранник», «гость») оставлены contractor_crew.luau, у которого своя шкала.
local W = {}
local N = vise.native.call
local STEALTH = require("contractor_stealth")   -- кто что видит: конусы зрения, стены, кусты

W.CONFIG = {
	sight = 15,          -- метры, в пределах которых кто-то что-то замечает
	close = 5,           -- метры, в пределах которых старший смотрит на полную силу (меньше до `sight`)
	senior = 0.28,       -- подозрение в секунду от старшего вблизи (полная шкала меньше чем за 4 секунды)
	colleague = 0.08,    -- от коллеги рядом с которым стоишь (в пределах `next_to`)
	next_to = 3.5,
	raised = 0.6,        -- поднятое оружие на их виду (старшие, коллеги и полиция)
	running = 0.15,      -- бег на виду у старшего или коллеги
	over = 0.5,          -- стоишь над трупом на их виду
	calm_down = 0.08,    -- как быстро спадает когда никто не смотрит
}
local C = W.CONFIG

-- Как зовут старшего каждого типа (для «...видел тебя насквозь»).
local SENIOR = {
	police = "тактик", security = "начальник охраны", construction = "прораб",
	pilot = "пилот", sailor = "капитан", fire = "пожарный", medic = "доктор",
	navy = "офицер", military = "офицер", staff = "управляющий",
}
local COLLEAGUE = {
	police = "коллега-офицер", security = "другой охранник", construction = "коллега по бригаде", pilot = "персонал аэропорта",
	sailor = "член команды", fire = "пожарный", medic = "медик", navy = "матрос", military = "солдат",
	staff = "коллега",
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

-- Маскировка началась (тип, и что игра сказала о владельце: инфо из contractor_roles).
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
-- Панель админа: подозрение заданное вручную (0..1).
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

-- Примерно каждые четверть секунды, пока маскировка держится. you: { player, x, y, z, raised, running, over },
-- near: хендлы людей рядом с тобой, down(h): true когда они внизу (они ничего не видят).
-- Возвращает кто видел тебя насквозь (фраза, и был ли он полицией), или nil.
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
					-- Офицер ВМФ старший и для солдат тоже.
					if s.kind == "military" and c.kind == "navy" and c.senior then
						senior = true
					end
					if senior and s.kind == "staff" then
						-- Управляющий знает только людей своего места.
						senior = (c.faction ~= 0 and c.faction == s.faction) or (c.group ~= 0 and c.group == s.group)
					end
					local rate, who = 0, nil
					-- В полицейской форме поднятое оружие или труп часть работы: считается только взгляд.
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
						who = senior and SENIOR[s.kind] or same and COLLEAGUE[s.kind] or "полицейский"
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
