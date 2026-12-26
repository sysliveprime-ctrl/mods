-- contractor_roles.luau (The Contractor): кем маскировка делает тебя для людей, к которым она
-- принадлежит, и тело, оставшееся в нижнем белье. Используется contractor_cover.luau.
--
-- Роли: человек, с которого ты снимаешь одежду, принадлежит к группе отношений (игровое «кто кого
-- любит»: строители, охрана, полиция...) и к фракции (владелец мест вроде стройки, куда чужой
-- вторгся). Пока ты в их одежде и твоя маскировка держится:
--   * их группа, и группа любого рядом с тобой той же фракции, и вы уважаете друг друга
--     (PED::SET_RELATIONSHIP_BETWEEN_GROUPS, в обе стороны), так что они не поднимаются на тебя за то,
--     что ты там есть;
--   * твои преступления против этой фракции не считаются (LAW::_BLOCK_ENTITY_CRIMES_FOR_FACTION): ты
--     не вторгаешься на свою же стройку. В полицейской форме это работает для каждой фракции рядом,
--     включая их собственную (участки, штрафные стоянки): тогда закон сам держит contractor_cover.luau
--     (офицеру сделали больно, или второго человека сделали при полиции — маскировка сорвана).
-- Что было раньше, возвращается когда маскировка кончается (сорвана, своя одежда, или другая одежда).
-- Расклад аргументов каждого натива сверялся с обработчиком самой игры (1.0.2.1).
--
-- Нижнее бельё: тело, с которого ты снял одежду, остаётся в своей коже и своём белье. Его части тела
-- (голова, волосы, кожа), его пирсинг и обычное бельё из гардероба игры идут в коллекцию нарядов,
-- которую contractor-dress.asi (версия 7) просит у игры, и она надевается на тело (метод из Modmee
-- Character Editor, GPL-3.0; благодарность KLVS и Z-ROX). Хэши предметов каталога: каталог гардероба
-- VISE (letilav0, MIT) и Kerosene (ACDevkit и участники, MIT).
local M = {}
local N = vise.native.call
local api = nil   -- from the cover script: log, ask, dress_state, next_id

-- Обычное бельё из гардероба игры (хэши наборов, базовый вариант).
local BASE = "44e21c90"
local UNDER = {
	men = { "26c92478" },               -- THIS/THAT Swim Shorts, Black Nylon
	women = { "c83cacb1", "b6ba92d3" }, -- Eris Basics Thin Strap Bra, Black; Skimpy Hike Bikini Bottoms, Black & Taupe
}
local RESPECT = 1   -- уровни отношений игры: 0 товарищ, 1 уважение, 2 симпатия, 3 нейтралитет, 4 нелюбовь, 5 ненависть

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

-- ---- Типы маскировки: кем делает одежда и что это позволяет ----
-- Каждый бонус — это то, что роли ниже действительно делают: "group" (их люди принимают тебя за своего),
-- "ground" (нет вторжения там, где их фракция владеет землёй), "anywhere" (нет вторжения на чью бы то
-- ни было землю) и "detail" (роли телохранителей в contractor.luau). Бонус показывается только когда
-- он применим к человеку, с которого эта одежда.
M.KINDS = {
	police = { name = "ФОРМА ПОЛИЦИИ", icon = "badge", perks = {
		{ "Офицеры принимают тебя за своего", "group" },
		{ "Участки, штрафные стоянки и запретные зоны открыты тебе", "anywhere" },
		{ "Офицеры прощают мелкие преступления", "law" },
		{ "Спокойная охрана позволяет подойти ближе", "detail" } } },
	security = { name = "ФОРМА ОХРАНЫ", icon = "shield", perks = {
		{ "Охранники принимают тебя за своего", "group" },
		{ "Их посты открыты тебе", "ground" } } },
	construction = { name = "РАБОЧАЯ ОДЕЖДА", icon = "hardhat", perks = {
		{ "Бригада принимает тебя за своего", "group" },
		{ "Стройки открыты тебе", "ground" } } },
	pilot = { name = "ФОРМА ПИЛОТА", icon = "plane", perks = {
		{ "Персонал аэропорта принимает тебя за своего", "group" },
		{ "Аэропорт открыт тебе", "ground" } } },
	sailor = { name = "ОДЕЖДА ЭКИПАЖА", icon = "anchor", perks = {
		{ "Команды катеров принимают тебя за своих", "group" },
		{ "Причалы и палубы открыты тебе", "ground" } } },
	fire = { name = "ФОРМА ПОЖАРНОГО", icon = "flame", perks = {
		{ "Пожарные принимают тебя за своего", "group" },
		{ "Их станция открыта тебе", "ground" } } },
	medic = { name = "ФОРМА МЕДИКА", icon = "medic", perks = {
		{ "Медики принимают тебя за своего", "group" },
		{ "Их отделение открыто тебе", "ground" } } },
	military = { name = "ВОЕННАЯ ФОРМА", icon = "star", perks = {
		{ "Войска принимают тебя за своих", "group" },
		{ "Их база открыта тебе", "ground" } } },
	navy = { name = "ФОРМА ВМФ", icon = "anchor", perks = {
		{ "Матросы принимают тебя за своего", "group" },
		{ "Их база открыта тебе", "ground" } } },
	staff = { name = "РАБОЧАЯ ОДЕЖДА", icon = "idcard", perks = {
		{ "Коллеги принимают тебя за своего", "group" },
		{ "Их рабочее место открыто тебе", "ground" } } },
	guard = { name = "КОСТЮМ ТЕЛОХРАНИТЕЛЯ", icon = "shades", perks = {
		{ "Охрана принимает тебя за своего", "detail" },
		{ "Только их старший видит насквозь", "detail" } } },
	guest = { name = "ПРАЗДНИЧНАЯ ОДЕЖДА", icon = "glass", perks = {
		{ "На их вечеринке никто не приглядывается", "detail" },
		{ "Держись подальше от их охраны", "detail" } } },
	-- Купальник (бикини, шорты), кто бы ни носил: гость на любой басейновой или яхт-вечеринке.
	swim = { name = "КУПАЛЬНИК", icon = "glass", perks = {
		{ "На басейновых и яхт-вечеринках никто не приглядывается", "detail" },
		{ "Держись подальше от их охраны", "detail" } } },
	civilian = { name = "ИХ ОДЕЖДА", icon = "mask", perks = {
		{ "Их друзья принимают тебя за своего", "group" } } },
}
-- Ключ-карта транспорта, которую носит каждый тип: какие машины она открывает (типы contractor_vehicles.luau) и
-- строка, которую лента показывает для неё.
M.KEYCARD = {
	police = { opens = { police = true }, line = "Ключ-карта полицейской машины" },
	military = { opens = { military = true }, line = "Ключ-карта военной машины" },
	navy = { opens = { military = true, boat = true }, line = "Ключ-карта военного судна" },
	pilot = { opens = { air = true }, line = "Ключ-карта самолёта" },
	sailor = { opens = { boat = true }, line = "Ключ-карта катера" },
	construction = { opens = { industrial = true }, line = "Ключ-карта строительной машины" },
	fire = { opens = { fire = true }, line = "Ключ-карта пожарной машины" },
	medic = { opens = { medic = true }, line = "Ключ-карта скорой помощи" },
	security = { opens = { security = true }, line = "Ключ-карта охранного фургона" },
}

-- Кто их носил: сначала по их модели (contractor_uniforms.luau: каждый служивый игры,
-- названный из таблицы педов VISE), потом по тому, что игра о них говорит (32-битные хэши, виденные
-- в игре: группы полиции и охранников, фракции полиции и стройки).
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
-- Тип маскировки модели и старший ли они (могут видеть насквозь), или nil.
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

-- Тип маскировки: `special` — роль скрипта маскировки для людей контракта
-- ("guard", "guest") или "police", когда игра называет их полицией.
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

-- Бонусы, которые применимы к этой одежде.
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

-- ---- Кто такой человек ----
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

-- ---- Роли ----
-- { info, kind, me = группа игрока, groups = { [группа] = { было_к, было_от } }, factions = { [фракция] = true } }
local active = nil

local function respect(group, me, player, sample)
	if active == nil or group == 0 or group == me or active.groups[group] ~= nil then
		return
	end
	-- Что было, чтобы можно было вернуть (читается между одним из них и тобой, в обе стороны; нейтралитет если неизвестно).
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

-- Твои преступления против фракции (вторжение на её землю) не считаются пока роль на нём.
local function open_ground(faction, player)
	if active == nil or faction == 0 or active.factions[faction] ~= nil then
		return   -- (already open, or kept closed: false)
	end
	active.factions[faction] = true
	pcall(N, "LAW::_BLOCK_ENTITY_CRIMES_FOR_FACTION", "h,u32,b->", player, faction, true)
	api.log(string.format("role: faction %08x's ground is open to you", faction))
end

-- Одежда `victim` (прочитанная M.read до того как они сменились) на `player`. Возвращает тип.
-- M.ORDER: каждый тип, в порядке панели админа.
M.ORDER = { "police", "security", "construction", "pilot", "sailor", "fire", "medic", "military", "navy", "staff",
	"guard", "guest", "swim", "civilian" }
function M.on(info, player, victim, special, force)
	M.off(player)
	-- force: тип, заданный вручную (панель админа).
	local kind = (force ~= nil and M.KINDS[force] ~= nil) and force or M.kind(info, special)
	local me = u32(get("PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", player))
	active = { info = info, kind = kind, me = me, groups = {}, factions = {}, at = 0 }
	if info ~= nil then
		respect(info.group, me, player, victim)
		if kind == "police" then
			-- Полицейская форма: земля самой полиции тоже (закон держит contractor_cover.luau).
			open_ground(info.faction, player)
			open_ground(info.law, player)
			open_ground(0x3F0DC507, player)
		else
			if not info.cop then
				open_ground(info.faction, player)
			end
			-- Фракции самого закона остаются как есть: полиция всё ещё видит что ты делаешь.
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

-- Маскировка кончилась: всё как было.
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
-- Роль для людей контракта (contractor.luau, lib\contractor_crew.luau): купальник — гостя.
function M.role_now()
	local k = active ~= nil and active.kind or "civilian"
	return (k == "police" or k == "guard" or k == "guest") and k or (k == "swim" and "guest" or "civilian")
end

-- ---- Купальник ----
-- Бикини или шорты делают тебя гостем на басейновой или яхт-вечеринке, как форма: кто бы их ни носил,
-- и твои тоже (17 дек 2026). Читается из надетой одежды (список { kit, var, cat } из contractor_cover.luau):
-- ничего закрывающего (верх, штаны, юбка, платье), и купальник, или топ-бюстгальтер у женщины, или шорты у мужчины.
local SWIMSUIT, BRAS, SHORTS = 0x1FA32872, 0xA997270C, 0x917311A8
local COVERS = { [0xB82D0DBA] = true, [0xB7174333] = true, [0x1B3E549C] = true, [0x3F50F104] = true, [0x690FFEE0] = true,
	[0x70D4BE6A] = true, [0x96B79275] = true, [0x485EE834] = true, [0xAC641C9A] = true, [0xE067789F] = true,
	[0x1D4C528A] = true, [0xA0E3AB7F] = true }   -- куртки, футболки, рубашки, майки, свитшоты, толстовки, корсетные топы, жилеты, платья, штаны, юбки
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
-- Твоя собственная одежда, спрашивается раз в секунду contractor_cover.luau. `list`: nil пока
-- маскировка на нём (у неё своя роль), твоя одежда пока вечеринка идёт, иначе любая.
-- `party`: охрана контракта когда у неё тоже есть гости (сама таблица: новая — новая охрана, сообщается снова),
-- nil когда вечеринки нет. В купальнике на вечеринке ты гость ("contractor_disguise"), с плашкой это сказать;
-- два чтения одинаковые прежде чем что-то меняется (игра одевает тебя по шагам).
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
		pcall(vise.events.emit, "contractor_note", { name = "КУПАЛЬНИК", icon = "glass", secs = 7,
			text = "Гость на их вечеринке. Держись подальше от охраны." })
	end
	if api ~= nil then
		api.log("role: твоя одежда: " .. (now == "guest" and "купальник, гость на вечеринке" or "не гость (или вечеринка кончилась)"))
	end
	return now
end
function M.kind_now()
	return active ~= nil and active.kind or nil
end

-- Типы, которые являются формой: надетая где угодно принимается за их форму всеми в той же
-- форме, кто бы где ни работал (каждая стройка — своя фракция для игры, так что одежда одной
-- открывала только её, 16 дек 2026). Армия и ВМФ — одна служба.
-- Персонал (магазина, отеля) — нет: считаются только та же одежда или то же рабочее место.
local SERVICE = { police = "police", security = "security", construction = "construction", pilot = "pilot",
	sailor = "sailor", fire = "fire", medic = "medic", military = "forces", navy = "forces" }

-- Время от времени, пока роль на нём: люди рядом в той же форме, или работающие на том же
-- месте (прораб, рабочие), принимают тебя за своих, и их земля открыта тебе; в полицейской форме
-- ничья земля не закрыта тебе (включая полицейскую).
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

-- ---- Тело, оставшееся в нижнем белье ----
local strip = nil   -- { жертва, части, st, coll, id, until_, id1, id2 }

-- Прочитать сейчас, пока на теле ещё одежда: `keep` says which of the rest stay on (piercings).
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

-- Начато когда одежда на тебе (the plugin takes one job at a time).
function M.strip_start(victim, pieces, who)
	if pieces == nil or strip ~= nil then
		return
	end
	local st = api.dress_state()
	if st == nil or st.version < 7 then
		return   -- старый contractor-dress.asi: тело остаётся в своей одежде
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
		api.log(string.format("бельё: %d из %d частей в коллекции %x; запрошено", n, #s.pieces, c))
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
			api.log("бельё: тело оставлено в своём белье: " .. tostring(ok and yes(r)))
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
