-- Contractor: маскировки снятые с тела (скрипт VISE Luau, GTA VI 1.0.2.1, для VODKA; идёт с
-- contractor.luau). Встань над тем кого ты вырубил или убил и возьми его одежду: ты
-- носишь её, полиция теряет твоё описание (все звёзды слетают), и несколько минут
-- тихая папка с меткой не делает тебя. Одно тело даёт одну маскировку. Маскировка срывается новым
-- уровнем розыска (преступление увиденное в новой одежде), или охраной которая видит её насквозь и
-- начинает на тебя: потом у полиции есть твоя новая одежда и твои прежние звёзды возвращаются.
--
-- Правило: носить можно только одежду своего пола, как в Hitman: женское для Люсии, мужское
-- для Джейсона. Игра перечисляет что на теле, одежда за одеждой (комплект, цветовой вариант и
-- категория: футболка, штаны, обувь...), те же предметы из которых игра делает облик главных героев, и
-- плагин contractor-dress.asi (версия 6) надевает эту самую одежду на тебя поверх твоего тела, головы
-- и волос, так же как гардероб игры. Одежда шьётся под одно тело, поэтому ничего не угадывается:
-- тело другого пола, или то у которого вся одежда одним куском (ничего не перечислено), не даёт подсказки
-- и ничего не даёт; первый раз когда ты встаёшь над таким, подсказка говорит почему.
-- Плавающая подсказка ВЗЯТЬ МАСКИРОВКУ показывается над телом с которого можно взять одежду; нажми её кнопку,
-- или держи клавишу. Держи клавишу когда рядом никого нет чтобы вернуть свою одежду. Клавиша
-- и кнопки ниже — по умолчанию: страница CONTROLS приложения Contractor задаёт их в игре.
--
-- Правь CONFIG и сохраняй: файл перезагружается пока игра работает.
local CONFIG = {
	enabled = true,
	key = 0x42,            -- код клавиши Windows держится над телом: B (K это «вниз» на
	                       -- клавиатуре VODKA). 0 = нет
	pad = { 0xD1, 0xD2 },  -- кнопки геймпада держатся вместе, как их читает вспомогательный плагин: оба
	                       -- стика вжаты (0xCB–0xCE крестовина, 0xC3 A/Cross). {} = нет
	hold = 0.7,            -- секунд держится
	reach = 3.5,           -- метров от тела: подсказка показывается отсюда, раньше чем у самой игры
	                       -- OPEN (обыск), которому нужно ближе
	prompt_height = 0.9,   -- метров над телом парит подсказка (OPEN сидит на теле)
	prompt = true,         -- плавающая кнопка игры над телом в досягаемости
	tap = { 0xC6 },        -- одно нажатие над телом берёт одежду, как его читает вспомогательный плагин: Y /
	                       -- Треугольник, кнопка плавающей подсказки. На любую другую подсказка выключена
	                       -- (она может показывать только Y) и подсказка называет кнопку вместо неё. {} = нет
	tap_key = 0,           -- то же нажатие на клавиатуре (0 = нет)
	back_hold = 2.0,       -- секунд клавиша держится когда рядом никого нет: твоя своя одежда
	                       -- обратно (0 = никогда)
	seconds = 0,           -- сколько длится маскировка: 0 = пока кто-то не увидит её насквозь
	                       -- (преступление в этой одежде, охрана которая тебя выдаёт); или секунд
	stars_off = 5,         -- звёзд розыска маскировка снимает (5: все)
	keep_last = false,     -- true: последнюю никогда (полиция всё равно ищет зону)
	stars_back = true,     -- сорвавшаяся маскировка возвращает звёзды которые были когда она началась
	cooldown = 75,         -- секунд после надевания маскировки прежде чем можно взять другую
	debug = true,
}

local TAG = "contractor: cover: "
if not vise.native.available() then
	vise.log(TAG .. "нативы недоступны; простоивает")
	return
end
local N = vise.native.call
local G = type(vise.gameui) == "table" and vise.gameui or nil

-- Категории одежды игры (категория комплекта который носит пед) которые имеют имя, и
-- имена словами.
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
	jackets = "куртка", tshirts = "футболка", shirts = "рубашка", tanktops = "майка", sweatshirts = "свитшот",
	hoodies = "худи", bodice = "корсет", vests = "жилет", gilets = "жилет", bras = "бюстгальтер",
	dress = "платье", swimsuit = "купальник", pants = "штаны", shorts = "шорты", skirts = "юбка",
	shoes = "обувь", boots = "ботинки", hats = "шляпа", shades = "очки", necklaces = "ожерелье",
	bracelets = "браслет", bandanas = "бандана", gloves = "перчатки", masks = "маска", socks = "носки",
}

local clock, scan_at = 0, 0
local player, px, py, pz = nil, 0, 0, 0
local people, order = {}, {}    -- все замеченные рядом: хендл -> { used, female, pieces }, старые первыми
local taken = {}                -- тела уже использованные для маскировки (хранятся пока `people` их не забудет)
local late = nil                -- переодеться на которое плагин не ответил вовремя (его ответ ещё может прийти)
local grace = 0                 -- до тех пор, звёзды которые игра возвращает после маскировки снова очищаются
local body, told = nil, nil     -- тело в досягаемости с которого можно взять одежду, и то для которого была подсказка
local held = 0
local cover, stars_then = 0, 0  -- когда маскировка кончается, и звёзды что остались когда она началась
local stars_had = 0             -- звёзды которые были у тебя прежде маскировки
local tip = nil
local change = nil              -- переодеться в процессе
-- Охрана контракта (contractor.luau говорит кто они): их одежда делает тебя одним из них.
local GUARD = {}
local GUEST = {}                -- гости вечеринки на яхте (из главного скрипта), как GUARD

-- Хендл как текст для шины событий (хендлы это 16 сырых байтов), и обратно.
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
-- Свой человек с запасной формой (lib\contractor_kit.luau): его одежду можно взять пока он стоит.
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

-- Клавиша и кнопки: из CONFIG, или то что задала страница CONTROLS приложения (contractor.luau говорит,
-- и оно хранится здесь для следующей загрузки).
local KEYS = nil
do
	local ok, lib = pcall(require, "contractor_keys")
	KEYS = ok and type(lib) == "table" and lib or nil
end
-- Роли и тело оставшееся в нижнем белье (lib\contractor_roles.luau).
local ROLES = nil
do
	local ok, lib = pcall(require, "contractor_roles")
	ROLES = ok and type(lib) == "table" and lib or nil
end
-- Маскировка на экране: её бонусы как игра перечисляет что ты поднимаешь, и значок пока ты
-- это носишь (lib\contractor_buff.luau, рисуется слоем отрисовки VISE UI).
local BUFF = nil
do
	local ok, lib = pcall(require, "contractor_buff")
	BUFF = ok and type(lib) == "table" and lib.available() and lib or nil
end
-- Значок на несколько секунд (contractor_moves.luau: спрятан в кустах, тело спрятано).
pcall(vise.events.on, "contractor_note", function(t)
	if BUFF ~= nil and type(t) == "table" and type(t.name) == "string" then
		BUFF.note(t.name, t.text, t.icon, t.secs)
	end
end)
-- Правила системы маскировок, переключаются в админ-панели (F9; lib\contractor_admin.luau).
local RULES = { suspicion = true, police_law = true, keycards = true, marked_cars = true }
local ADMIN = nil
do
	local ok, lib = pcall(require, "contractor_admin")
	ADMIN = ok and type(lib) == "table" and lib or nil
end
-- Подозрение для каждой маскировки: старшие её типа видят её насквозь (lib\contractor_watch.luau).
local WATCH = nil
do
	local ok, lib = pcall(require, "contractor_watch")
	WATCH = ok and type(lib) == "table" and lib or nil
end
-- Какую машину открывает ключ-карта, по игровому имени её модели (lib\contractor_vehicles.luau).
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
-- Плавающая подсказка игры используется пока кнопка нажатия это Y, которую она показывает.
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
-- Страница OPTIONS приложения (contractor.luau): подсказка «... чтобы взять их одежду» включена или выключена. Хранится здесь
-- тоже, для загрузки прежде чем contractor.luau скажет.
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
-- «B (или оба стика вжаты на геймпаде)», как клавиша и кнопки сейчас.
local function how()
	local k = KEYS and KEYS.name(bind.key)
	local p = KEYS and KEYS.name(bind.pad)
	if KEYS == nil then
		return "B (или оба стика вжаты)"
	end
	return (k or p or "клавиша") .. ((k and p) and (" (или " .. p .. " на геймпаде)") or "")
end
-- «Нажми X, или держи B ...» когда кнопка нажатия задана.
local function tap_words()
	local t = {}
	for _, l in { bind.tap_pad, bind.tap_key } do
		local n = KEYS and KEYS.name(l)
		if n ~= nil then
			t[#t + 1] = n
		end
	end
	return #t > 0 and ("Нажми " .. table.concat(t, " или ") .. ", или держи ") or "Держи "
end

local held_back = 0             -- как долго клавиша держится когда рядом никого нет
local body_why = nil            -- почему тело в досягаемости не даёт ничего что можно носить (nil: даёт)
local refused_on, refused_until = nil, 0   -- последнее тело которому тебе сказали нет, и до которого
local next_change = 0           -- когда можно взять другую маскировку (CONFIG.cooldown)
local prompt, prompt_on = nil, nil  -- плавающая подсказка, и тело на котором она
local prompt_failed = nil
local Prompt = nil
do
	local ok, lib = pcall(require, "prompt_helpers")
	Prompt = ok and type(lib) == "table" and lib or nil
end
-- Блок contractor-dress.asi (смотри этот плагин): найден по его метке на одном из четырёх адресов.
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
-- Маскировка сорвалась: у полиции есть новая одежда, и твои прежние звёзды вернулись.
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
		BUFF.state("ВИДИТ НАСКВОЗЬ", true)
	end
	pcall(vise.events.emit, "contractor_cover", 0)
	local now = 0
	local ok, n = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player)
	if ok and type(n) == "number" then
		now = n
	end
	if CONFIG.stars_back and stars_had > now then
		pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", player, stars_had)
		say(string.format("Твоя маскировка сорвана: %s. У полиции есть твоя новая одежда: %d %s обратно.", why, stars_had,
			stars_had == 1 and "звезда" or "звезды"), 7)
	else
		say("Твоя маскировка сорвана: " .. why .. ".", 6)
	end
	log("маскировка сорвана: " .. why)
end
-- Полиция вызвана на убийство (жар главного скрипта на убийство): ответ самого убийства, не
-- кто-то видящий маскировку насквозь, так что маскировка держится и эти звёзды стоят.
pcall(vise.events.on, "contractor_heat", function(n)
	if cover > 0 and type(n) == "number" then
		stars_then, stars_had = math.max(stars_then, n), 0
		grace = 0
	end
end)
pcall(vise.events.on, "contractor_blown", function(why)
	blow(type(why) == "string" and why or "кто-то тебя выдал")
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
-- Собственная карточка уведомления игры, для «нет» которое ты просил (окно помощи если нельзя показать).
local function card(text)
	log(text)
	local ok, id = false, nil
	if G ~= nil then
		ok, id = pcall(G.notice, "card", "МАСКИРОВКА", text, nil, 6)
	end
	if not ok or id == nil or id == false then
		say(text, 6)
	end
end
local function wanted()
	local ok, n = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player)
	return (ok and type(n) == "number") and n or 0
end

-- ---- Закон в маскировке ----
-- Одежда полиции: собственные рапорты о преступлениях полиции выключены (contractor_roles.luau: их земля
-- открыта, участки и стоянки тоже) и мелкие преступления прощаются; закон хранится здесь: обидь
-- офицера, или дай полиции увидеть как ты обидел второго (в пределах LAW_WINDOW секунд), и маскировка
-- срывается. Любая одежда: машина которую полиция ищет даёт тебе звёзды когда ты садишься; когда
-- никакой офицер рядом этого не видит, звёзды удерживаются и машина помечается: маскировка держится пока
-- офицер не увидит тебя в ней, и машина перестаёт иметь значение когда ты её покидаешь.
local LAW_WINDOW = 120
local watch = { seen = {}, counted = {}, witnessed = {}, hp = {} }
local hot = nil              -- помеченная машина в которой ты: { car = handle, stars = n }
local overlooked = false     -- подсказка «мелкие преступления» была дана (раз на маскировку)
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
-- Офицер рядом с тобой (стоит, жив) который видит тебя.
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
-- Ключ-карта машины маскировки: машина в которую ты садишься проверяется один раз; один из её типа (или места
-- работы человека чья это одежда) разблокирована, не требует проводки и твоя, так что
-- взять её — не преступление. Каждая проверенная машина логируется (чтобы узнать игровые имена для новых).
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
		-- Полицейская (или военная) версия гражданской модели: их только когда игра так говорит.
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
	log(string.format("ключ-карта: машина %s, имя %08x, фракция %08x: %s%s", key, disp, fac, tostring(kind),
		yours and (own and " (их рабочее место): открыта" or ": открыта") or ": не твоя"))
	if yours then
		unlock(v)
		say("Твоя ключ-карта её открывает: без проводки, и её можно взять.", 4)
	end
end
-- Сорвано законом: хотя бы `least` звёзд.
local function blow_law(why, least)
	stars_had = math.max(stars_had, least)
	blow(why)
	if wanted() < least then
		set_stars(least)
	end
end
-- Одежда полиции: кого ты обидел (кто обижал прежде чем впервые замечен здесь — не считается).
local function police_watch()
	for _, h in order do
		local p = people[h]
		if h ~= player and p ~= nil and not p.used and not watch.counted[h] then
			local okh, hp = pcall(N, "ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
			hp = (okh and type(hp) == "number") and hp or nil
			local before = watch.hp[h]
			watch.hp[h] = hp
			-- Обижен сейчас: игра говорит что ты их повредил и их здоровье упало с прошлой проверки.
			local hit = ask("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", h, player, true, true)
				and hp ~= nil and before ~= nil and hp < before
			if not watch.seen[h] then
				watch.seen[h] = true
				watch.counted[h] = hit or nil
			elseif hit then
				watch.counted[h] = true
				if ask("PED::_IS_PED_A_COP", "h->b", h) then
					blow_law("ты напал на полицейского", 3)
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
						blow_law("полиция видела как ты обижал людей", 2)
						return
					end
					say("Офицер это видел. Обиди кого-то ещё на глазах у полиции и они поймут что ты не коп.", 7)
				end
			end
		end
	end
end
-- Новые звёзды пока маскировка держится: удержаны (помеченная машина которую никто не видел как ты сел; мелкое
-- преступление в одежде полиции), или нет (false: маскировка сорвана).
local function law_hold(stars)
	local car = car_now()
	if RULES.keycards and ((car ~= nil and keyed[car]) or clock - keyed_at < 6) then
		-- Машина твоей ключ-карты: взять её — не преступление.
		set_stars(stars_then)
		log("ключ-карта: " .. stars .. " звёзд за её захват удержаны (она твоя)")
		return true
	end
	if RULES.marked_cars and car ~= nil and not cop_sees() then
		if hot == nil or hot.car ~= car then
			hot = { car = car, stars = stars }
			say("Эта машина помечена полицией. Никто не видел как ты сел: твоя маскировка держится пока офицер не увидит тебя в ней.", 8)
			log("помеченная машина: " .. stars .. " звёзд удержаны пока офицер не увидит тебя в ней")
		else
			hot.stars = math.max(hot.stars, stars)
		end
		set_stars(stars_then)
		return true
	end
	if police_now() and RULES.police_law then
		set_stars(stars_then)
		log("одежда полиции: мелкое преступление прощено (" .. stars .. " звёзд)")
		if not overlooked then
			overlooked = true
			say("Офицеры не пустят это. Обидеть офицера, или обижать людей на их глазах — не пустят.", 7)
		end
		return true
	end
	return false
end
-- Подозрение (lib\contractor_watch.luau): что ты делаешь там где они видят это, и кто видит тебя насквозь.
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
		log("подозрение: " .. tostring(who))
	elseif who ~= nil then
		blow_law(who .. " увидел твою маскировку насквозь", cop and 2 or 1)
	end
end
-- Помеченная машина: офицер который увидит тебя в ней срывает маскировку; вне её, она больше не имеет значения.
local function hot_watch()
	if hot == nil then
		return
	end
	if car_now() ~= hot.car then
		hot = nil
		log("помеченная машина: ты её покинул")
	elseif cop_sees() then
		local n = hot.stars
		hot = nil
		blow_law("офицер увидел тебя в помеченной машине", n)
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

-- Который из двух игрок: 0 Люсия, 1 Джейсон, nil кто-то ещё (без маскировок).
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

-- Ответы плагина одежды: nil когда его нет (или не готов: игра не найдена, ключевая рутина не своя).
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

-- Спрашивает плагин (строки vise.log которые он читает); ответ приходит в tick_change.
local function next_id()
	-- Никогда не число отвеченное последним (плагин пропускает это): перезагруженный скрипт начинает снова.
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
-- Предметы для ношения ("комплект:вариант"), одиннадцать в строке (строка vise.log держит 256 символов):
-- строки "add" сначала, потом строка "wear" на которой плагин начинается (версия плагина 6).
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

-- ---- Что тело носит, одежда за одеждой ----
-- Игра перечисляет комплекты которые на педу (PED::_GET_EQUIPPED_ITEM_KIT_DATA_FOR_PED: массив скрипта,
-- счётчик на +0x08, размер записи на +0x10, записи с +0x28: комплект, вариант, категория, облик). 
-- Комплекты "управляемые" — свои у тела (голова, волосы, кожа, глаза); остальные — одежда. Люди на
-- улице носят отдельную одежду как главные герои (13 дек 2026); некоторые — одним куском, и у их комплектов
-- нет категории.
local LEAD_ONLY = { [0xA3F0DB54] = true, [0x97C8F4C1] = true, [0xFA521FA8] = true }  -- в каждом наряде
                                                    -- главных героев и ни у кого больше: исключены из того что ты носишь
local SKIP = { [0x1B2AE76C] = true }                -- пирсинг: они остаются с телом в котором находятся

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

-- Одежда тела как предметы для ношения, и словами ("футболка, шорты, обувь"); nil когда нечего
-- взять (одежда одним куском: меньше двух предметов перечислено).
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

-- Вниз: мертв, умирает, или вырублен. У игры несколько состояний для тела которое внизу и не
-- мертво (каждое проверено в коде игры чтобы взять только педа, 13 дек 2026): «вырублен» — одно
-- узкое состояние жизни, так что остальные тоже считаются.
local function is_down(h)
	return ask("ENTITY::IS_ENTITY_DEAD", "h->b", h) or ask("PED::WAS_PED_KNOCKED_OUT", "h->b", h)
		or ask("PED::IS_PED_INCAPACITATED", "h->b", h) or ask("PED::_IS_INCAPACITATED", "h,b,b->b", h, false, false)
		or ask("PED::_IN_DOWNED_MOTION_STATE", "h->b", h)   -- (никогда TASK::IS_PED_IN_WRITHE: оно роняет игру)
		or ask("PED::IS_PED_FATALLY_INJURED", "h->b", h) or ask("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true)
end

-- Внизу, или положено и всё ещё на земле: нокаут перестаёт читаться как любое из состояний «внизу»
-- игры спустя время (состояние здоровья 0, полное здоровье) хотя они лежат там пока не встанут.
-- Кто-то лежащий в рэгдолле 2 секунды тоже считается (положен пока ты был не рядом).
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

-- Роли (в процессе разработки): кто такие люди, для ролей маскировок впереди. Логируется один раз для каждого
-- типа человека (модель и группа отношений): каждое тело внизу рядом с тобой, и любой стоящий
-- которого игра называет полицией или кто в группе кроме простой публики.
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
	log(string.format("проба роли: %s, модель %08x, %s, %s", down and "ВНИЗ" or "стоит", model,
		info ~= nil and ROLES.describe(info) or string.format("группа %08x, полиция %s", grp, tostring(cop)),
		ask("PED::IS_PED_MALE", "h->b", h) and "мужчина" or "женщина"))
end

-- Отладка: что игра говорит о ком-то лежащем рядом с тобой что не считается внизу (один раз на каждое
-- изменение), чтобы увидеть в каком состоянии вырубленное тело.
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
		log("внизу? кто-то рядом лежит на земле и не считается внизу: " .. line)
	end
end

-- Даёт ли тело которое внизу тебе маскировку; если нет, почему (подсказка, рассказана один раз).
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

-- ---- Переодеться ----

-- Кто-то внизу рядом с тобой рассказывается в contractor.luau один раз: тело которое его охранники могут найти.
local function report(h)
	local p = people[h]
	if STASH[hex(h)] then
		return true   -- свой человек не тело
	end
	if p ~= nil and not p.reported then
		p.reported = true
		pcall(vise.events.emit, "contractor_body", hex(h))
	end
	return true
end

-- Что их одежда делает из тебя: один из охраны, полиция, или просто кто-то.
local function role_of(h)
	if GUARD[hex(h)] or STASH[hex(h)] then
		return "guard"
	elseif ROLES ~= nil and ROLES.swim(garments(h), h) then
		return "swim"   -- (бикини, плавательные шорты: гость на любой вечеринке)
	elseif GUEST[hex(h)] then
		return "guest"
	elseif ask("PED::_IS_PED_A_COP", "h->b", h) then
		return "police"
	end
	return "civilian"
end

-- ---- Игра переодевает тебя снова пока ты носишь маскировку ----
-- Надеть шляпу или очки или снять их (или потерять шляпу) заставляет игру надеть героя
-- снова из своей записи об их одежде, которая не маскировка: ты стоял там в своей собственной
-- одежде с маскировкой ещё на ней. Так пока маскировка надрета её предметы ищутся два раза в
-- секунду. Пропали, с твоей собственной одеждой на их месте: маскировка возвращается, с шляпой,
-- очками и маской которые игра сейчас на тебе (так что та которую ты снял остаётся снятой). Пропали с другой
-- одеждой на тебе (магазин, гардероб): ты переодягнулся, и их оставляют в покое.
local ACCESSORY = { hats = true, shades = true, masks = true }
local worn = nil       -- маскировка которую ты носишь: { who, pieces, snap (когда её предметы прочитаны), core, n, next, tries }
local own_kits = nil   -- твоя собственная одежда когда маскировка надрета: { kits = { [kit] = true }, n }
local function accessory(cat)
	return ACCESSORY[CAT[cat] or ""] == true
end
-- Предметы из списка которые настоящая одежда (без шляпы, очков или маски, ничего что главные герои всегда хранят).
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
				worn = nil    -- одежда одним куском: игра не перечисляет достаточно чтобы понять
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
		return   -- нечего читать сейчас
	end
	local left = count_in(list, w.core)
	if left * 2 > w.n then
		w.ok, w.quiet = w.ok or clock, nil
		if clock - w.ok > 20 then
			w.tries = 0   -- (держалось: пять попыток для борьбы с игрой, не весь вечер)
		end
		return   -- маскировка на тебе
	end
	w.ok = nil
	local own = own_kits ~= nil and own_kits.n >= 2 and count_in(list, own_kits) or nil
	-- Другая одежда на тебе (ни маскировки ни твоей собственной): ты переодягнулся. Едва ли: игра
	-- сняла с тебя предметы (приём, машина, бронежилет: 17 дек 2026) и они надеваются обратно.
	local other, seen = 0, {}
	for _, g in list do
		if not (accessory(g.cat) or LEAD_ONLY[g.cat] or SKIP[g.cat] or seen[g.kit] or w.core.kits[g.kit]
			or (own_kits ~= nil and own_kits.kits[g.kit])) then
			seen[g.kit] = true
			other += 1
		end
	end
	if own ~= nil and own * 5 < own_kits.n * 3 and other >= 2 then
		log(string.format("одежда: ты переодягнулся в другую одежду (%d из %d предметов маскировки на тебе, %d из %d своих, %d чужих): оставлено как есть",
			left, w.n, own, own_kits.n, other))
		worn = nil
		return
	end
	if w.tries >= 5 then
		log("одежда: игра сняла маскировку пять раз: оставлено как есть")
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
	if not w.quiet then   -- (сказано один раз пока плагин не даёт ответ)
		log(string.format("одежда: игра переодела тебя (%d из %d предметов маскировки на тебе, %%s своих, %d чужих): маскировка обратно, с %s",
			left, w.n, own ~= nil and (own .. " из " .. own_kits.n) or "?", other, #kept > 0 and table.concat(kept, ", ") or "без шляпы, очков или маски"))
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
		own_kits = core_of(garments(player))   -- твоя собственная одежда, как её хранит запись игры
	end
	if ROLES ~= nil then
		local okr, info = pcall(ROLES.read, victim)
		local oku, under = pcall(ROLES.strip_read, victim, p.female == true, SKIP)
		change.info = okr and info or nil
		change.under = oku and under or nil
		if CONFIG.debug and change.info ~= nil then
			log("одежда: их " .. ROLES.describe(change.info))
		end
	end
	if CONFIG.debug then
		log("одежда: Taking " .. #p.pieces .. " предметов {" .. (p.words or "") .. "}: "
			.. table.concat(pieces, " ", 1, math.min(#pieces, 6)))
	end
end

-- Маскировка на тебе: теперь полиция теряет твоё описание и маскировка начинается.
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
	local mins = timed and string.format("на %d:%02d", CONFIG.seconds // 60, CONFIG.seconds % 60)
		or "пока кто-то не увидит насквозь"
	local text = "Ты в их одежде" .. (what ~= "" and (": " .. what) or "") .. ". "
	if stars > left and left == 0 then
		text ..= string.format("Полиция теряет твоё описание: все %d %s ушли. Маскировка %s.",
			stars, stars == 1 and "звезда" or "звезды", mins)
	elseif stars > left then
		text ..= string.format("Полиция теряет твоё описание (%d из %d звёзд ушли); маскировка %s.", stars - left,
			stars, mins)
	elseif stars > 0 then
		text ..= "Полиция всё ещё ищет зону: потеряй последнюю звезду сам. Маскировка " .. mins .. "."
	else
		text ..= "Никто не знает твоё лицо " .. mins .. "."
	end
	if BUFF ~= nil then
		-- (бонусы в ленте)
	elseif role == "guard" then
		text ..= " Одежда охраны: его люди принимают тебя за одного из них, кроме их лидера."
	elseif role == "guest" then
		text ..= " Одежда гостя: на их вечеринке никто не смотрит дважды."
	elseif role == "police" then
		text ..= " Полицейская форма: спокойная охрана пропускает ближе."
	elseif role == "civilian" then
		text ..= " Их собственные люди принимают тебя за одного из них пока ты это носишь."
	end
	say(text, 9)
end

-- В маскировке, герой не подбирает шляпу (или очки) с земли: подобрав одну игра
-- переодевает его снова из своей записи об его одежде, которая не маскировка. Обратно в твоей собственной
-- одежде. (PLAYER::_SET_PLAYER_CAN_PICKUP_HAT: индекс игрока, вкл/выкл; проверено против обработчика.)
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
			log("одежда: подбор шляп " .. (on and "снова включён" or "выключен в маскировке"))
		end
	end
end

-- Их люди принимают тебя за одного из них; тело остаётся в нижнем белье.
local last_c = nil   -- переодеться последней маскировки (админ-панель возвращает её роль обратно)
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
			table.insert(lines, "Полиция потеряла твоё описание")
		elseif stars_had == 0 then
			table.insert(lines, "Никто не знает твоё лицо")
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
			log("одежда: на экране как " .. def.name .. ": " .. table.concat(said, "; "))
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
	-- VK 0xE8 не клавиша: плагин делает работу на этом потоке когда его просят.
	pcall(vise.input.is_key_down, 0xE8)
	local st = dress_state()
	local back = c.pieces == nil   -- запрошена твоя собственная одежда
	if st ~= nil and st.answered == c.sent then
		change = nil
		if CONFIG.debug then
			log(string.format("одежда: ответ плагина %d (тело %d предметов, одежда %d)", st.result, st.body, st.clothes))
		end
		if c.redo then
			if st.result == 1 then
				worn_on(c)
			else
				log("одежда: маскировка не наделась обратно (ответ плагина " .. tostring(st.result) .. ")")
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
			p.used = false   -- ничего не взято: тело можно попробовать снова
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
			if cover > 0 then   -- снова в своей одежде: маскировки нет
				cover = 0
				pcall(vise.events.emit, "contractor_cover", 0)
			end
			say("Ты снова в своей одежде.", 6)
		elseif st.result == 4 then
			-- Протагонист-Своп мод имеет героя играющего за другого (версия плагина 2).
			local lead = c.who == "d058819f" and "Люсия" or "Джейсон"
			local as = st.as ~= "" and string.gsub(string.upper(string.sub(st.as, 1, 1)) .. string.sub(st.as, 2), "_", " ")
				or "кто-то другой"
			say("Маскировки работают только для Люсии и Джейсона как самих себя, и " .. lead .. " играет за " .. as
				.. ". Нажми F5 (Протагонист-Своп) и выбери " .. lead .. ".", 10)
		elseif st.result == 5 then
			-- Переключено обратно на героя в своп-моде с начала игры: тело всё ещё
			-- другого персонажа пока не следующий запуск (версия плагина 3).
			local lead = c.who == "d058819f" and "Люсия" or "Джейсон"
			local as = st.as ~= "" and (string.gsub(string.upper(string.sub(st.as, 1, 1)) .. string.sub(st.as, 2), "_", " ")
				.. "'s") or "кого-то другого"
			say("Тело " .. lead .. " всё ещё " .. as .. " из мода Протагонист-Своп: оно меняется только когда игра "
				.. "начнётся. Сохрани, перезапусти игру как " .. lead .. ", и маскировки работают.", 10)
		elseif back then
			say("Твою собственную одежду не удалось надеть обратно (смотри contractor-dress.log).", 8)
		else
			say("Их одежда не надела на тебя (смотри contractor-dress.log); попробуй снова.", 8)
		end
	elseif clock >= c.give_up and c.redo then
		change = nil
		-- Ответ не приходит пока другое окно перед игрой (видено 17 дек 2026: плагин
		-- достигается через чтение клавиши, и VISE тогда ничего не читает). Не из пяти попыток: его спрашивают
		-- снова, сначала быстрее, и рассказывается один раз.
		local w = worn
		if w == nil or not w.quiet then
			log("одежда: нет ответа от contractor-dress.asi (нет ответа пока другое окно перед игрой): маскировка наденется обратно когда он ответит")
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
		log("одежда: нет ответа от contractor-dress.asi")
		say(back and "Твоя одежда остаётся как есть." or "Их одежда не надела на тебя; попробуй снова.", 8)
	end
end

-- Плагин ответил на переодеться после того как его бросили: если одежда надела, то и маскировка.
local function tick_late()
	local st = dress_state()
	if clock > late.until_ then
		late = nil
	elseif st ~= nil and st.answered == late.sent then
		local l = late
		late = nil
		if st.result == 1 and change == nil then
			log("одежда: ответ плагина пришёл поздно: одежда надела")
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

-- Плавающая подсказка игры на теле в досягаемости (одна за раз).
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
		local ok, id, why = pcall(Prompt.on, body, "ВЗЯТЬ МАСКИРОВКУ", 0, 0, CONFIG.prompt_height)
		if ok and type(id) == "number" then
			prompt, prompt_on = id, body
		elseif CONFIG.debug and prompt_failed ~= body then
			prompt_failed = body
			log("подсказку не удалось сделать: " .. tostring(ok and why or id))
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
		-- Забыть самого старого который не внизу и не использован (тело которое ты собираешься использовать остаётся).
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

-- Четыре раза в секунду: кто вокруг тебя (игра спрашивается про человека ближайшего к тебе и
-- про четыре точки вокруг тебя), и не внизу ли один из них, в досягаемости, и даёт ли одежду.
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
	local keep = nil     -- тело на котором подсказка остаётся им пока оно в досягаемости (+1 м), так что подсказка стоит на месте
	local best_why, keep_why = nil, nil   -- почему они не дают ничего что можно носить (nil: дают)
	local fine_h, fine_d = nil, CONFIG.reach   -- ближайшее тело чью одежду можно носить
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
					still_down(h)     -- поддерживается в актуальном состоянии на случай когда ты вернёшься
				elseif d <= CONFIG.reach + 1 then
					if not still_down(h) and not STASH[hex(h)] then
						if d <= CONFIG.reach then
							tell_state(h)
						end
					elseif report(h) then
						-- Каждый внизу получает подсказку; нажатие говорит почему когда их одежда не годится.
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
	-- Подсказка остаётся на своём теле пока в досягаемости, если только это не то что не годится и другое годится.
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
			say(tap_words() .. how() .. " чтобы взять их одежду.", 6)
		end
	elseif body == nil then
		told = nil     -- снова в досягаемости позже: подсказка снова
	end
end

-- Их одежда тебе не годится: карточка говорит почему, раз на нажатие.
local function refuse(why)
	if refused_on == body and clock < refused_until then
		return
	end
	refused_on, refused_until = body, clock + 3
	local kind = build()
	local lead = kind == 0 and "Люсия" or "Джейсон"
	if why == "sex" then
		card(lead .. " может носить только " .. (kind == 0 and "женскую" or "мужскую") .. " одежду. Возьми маскировку с "
			.. (kind == 0 and "женщины." or "мужчины."))
	elseif why == "piece" then
		card("Их одежда вся одним куском: ничего что " .. lead .. " может носить.")
	elseif why == "cool" then
		local s = math.max(1, math.ceil(next_change - clock))
		card(string.format("Слишком рано для другой маскировки: подожди %d:%02d.", s // 60, s % 60))
	elseif why == "plugin" then
		card("Маскировкам нужен contractor-dress.asi в папке плагинов.")
	else
		card("Маскировкам нужен contractor-dress.asi версии 6: перезапусти игру чтобы его загрузить.")
	end
end

-- Ты можешь переодеться сейчас: жив, на ногах, не в машине и не садящийся в неё.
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
	body, held, held_back = nil, 0, -1000   -- (B всё ещё держится не просит свою одежду обратно)
	if change == nil then
		start_change(victim)
	end
end

-- ---- Админ-панель (F9) ----
-- Смешанный: маскировка на, без звёзд, роль последней маскировки (или заданная вручную) снова на.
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
	return v and "ВКЛ" or "ВЫКЛ"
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
	end, hint = "Enter переключает его (пока скрипт не перезагружен)." }
end
local function kind_step(d)
	if ROLES == nil then
		return "нет библиотеки ролей"
	end
	local order = ROLES.ORDER
	local now = ROLES.kind_now() or "civilian"
	local i = table.find(order, now) or #order
	local k = order[(i - 1 + d) % #order + 1]
	blend_in(k)
	return "Сейчас в роли " .. (ROLES.KINDS[k] and ROLES.KINDS[k].name or k) .. " (твоя одежда остаётся)"
end
if ADMIN ~= nil then
	ADMIN.rows = {
		{ label = "МАСКИРОВКА", value = function()
			if cover > 0 then
				return "СМЕШАЛСЯ"
			end
			return (last_c ~= nil) and "ВИДИТ НАСКВОЗЬ" or "НЕТ МАСКИРОВКИ"
		end, hot = function()
			return cover <= 0
		end, enter = function()
			if cover > 0 then
				blow("админ-панель сорвала её")
				return "Маскировка сорвана"
			end
			blend_in(nil)
			return "Смешался: маскировка на, звёзды очищены"
		end, hint = "Enter: сорвать маскировку, или смешаться обратно." },
		{ label = "РОЛЬ МАСКИРОВКИ", value = function()
			local k = ROLES ~= nil and ROLES.kind_now() or nil
			return k and ((ROLES.KINDS[k] and ROLES.KINDS[k].name) or k) or "НЕТ"
		end, left = function()
			return kind_step(-1)
		end, right = function()
			return kind_step(1)
		end, hint = "Влево / Вправо: быть принятым за другой тип (бонусы, ключ-карта, кто видит насквозь)." },
		{ label = "ПОДОЗРЕНИЕ", value = function()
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
			return "Подозрение очищено"
		end, hint = "Влево / Вправо: 25% вниз или вверх. Enter: очистить. Полное срывает маскировку на следующей проверке." },
		{ label = "ЗВЁЗДЫ РОЗЫСКА", value = function()
			return tostring(wanted())
		end, left = function()
			local n = math.max(0, wanted() - 1)
			set_stars(n)
			stars_then = n
		end, right = function()
			local n = math.min(5, wanted() + 1)
			set_stars(n)
			stars_then = n   -- (задано вручную: не кто-то видящий тебя насквозь)
		end, enter = function()
			set_stars(0)
			stars_then = 0
			return "Звёзды очищены"
		end, hint = "Влево / Вправо: звезда меньше или больше (маскировка держится). Enter: очистить." },
		{ label = "ПОМЕЧЕННАЯ МАШИНА", value = function()
			return hot ~= nil and "В ОДНОЙ" or "НЕТ"
		end, hot = function()
			return hot ~= nil
		end, enter = function()
			hot = nil
			return "Машина больше не помечена"
		end, hint = "Enter: машина в которой ты больше не помечена." },
		{ label = "КЛЮЧ-КАРТА МАШИНЫ", value = function()
			return keycard_of ~= nil and string.upper(keycard_of.line) or "НЕТ"
		end, enter = function()
			local v = car_now()
			if v == nil then
				local ok, e = pcall(N, "PED::GET_VEHICLE_PED_IS_ENTERING", "h,b->h", player, false)
				v = (ok and type(e) == "string" and vise.native.handle_valid(e)) and e or nil
			end
			if v == nil then
				return "Сначала сядь (или начни садиться) в машину"
			end
			unlock(v)
			return "Эта машина разблокирована и твоя"
		end, hint = "Enter: разблокировать машину в которой ты или в которую садишься, какая бы ключ-карта ни была." },
		{ label = "СЛЕДУЮЩАЯ МАСКИРОВКА", value = function()
			local s = math.ceil(next_change - clock)
			return s > 0 and string.format("ЧЕРЕЗ %d:%02d", s // 60, s % 60) or "ГОТОВО"
		end, enter = function()
			next_change = 0
			return "Ты можешь взять другую маскировку сейчас"
		end, hint = "Enter: без ожидания перед следующей маскировкой." },
		rule("suspicion", "СИСТЕМА ПОДОЗРЕНИЯ"),
		rule("police_law", "ЗАКОН ПОЛИЦИИ"),
		rule("keycards", "КЛЮЧ-КАРТЫ"),
		rule("marked_cars", "ПОМЕЧЕННЫЕ МАШИНЫ"),
		{ label = "СВОЯ ОДЕЖДА ОБРАТНО", value = function()
			return ""
		end, enter = function()
			local kind, who = build()
			local st = dress_state()
			if change ~= nil or not free_to_change() then
				return "Не сейчас (переодеться в процессе, или ты не свободен чтобы переодеться)"
			elseif kind ~= nil and st ~= nil and st.ready then
				change = { who = who, give_up = clock + 7 }
				return "Переодеться обратно в свою одежду"
			end
			return "Нужен contractor-dress.asi для этого"
		end, hint = "Enter: своя одежда обратно (маскировка кончается)." },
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
			BUFF.state(string.upper(WATCH.watcher()) .. " СМОТРИТ", sus >= 0.66)
		elseif cover > 0 and hot ~= nil then
			BUFF.state("В ПОМЕЧЕННОЙ МАШИНЕ", true)
		elseif cover == math.huge then
			BUFF.state("МАСКИРОВКА ДЕРЖИТСЯ", false)
		elseif cover > 0 then
			local left = math.max(0, math.ceil(cover - clock))
			BUFF.state(string.format("МАСКИРОВКА %d:%02d", left // 60, left % 60), false)
		end
		BUFF.draw(dt)
	end
	if not asked and KEYS ~= nil then     -- contractor.luau, загружен раньше или позже: что было задано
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
	-- Клавиша держится когда рядом никого нет: своя одежда обратно.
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
				say("Переодеться обратно в свою одежду...", 3)
			else
				say("Твоя собственная одежда вернётся когда сохранение загружено (тут нужен contractor-dress.asi).", 8)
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
		if clock >= swim_at then   -- твоё собственное купальное: гость на вечеринке (lib\contractor_roles.luau)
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
				roles_off()   -- розыск после того как маскировка спала: они уже знают тебя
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
			-- Звёзды которые игра возвращает через мгновение после переодеться (преступление сообщённое прежде).
			pcall(N, "PLAYER::CLEAR_PLAYER_WANTED_LEVEL", "h->", player)
			stars = 0
		elseif stars > stars_then and law_hold(stars) then
			stars = stars_then
		elseif stars > stars_then then
			stars_had = 0   -- (полиция уже на тебе: нечего возвращать)
			blow("тебя увидели")
		elseif clock >= cover then
			cover = 0
			if BUFF ~= nil then
				BUFF.state("МАСКИРОВКА СПАЛА", false)
			end
			say("Твоя маскировка спала.", 6)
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
		if cover > 0 then   -- следующая загрузка начинается без маскировки: другим скриптам сказано
			pcall(vise.events.emit, "contractor_cover", 0)
		end
	end
end)

log("загружено: встань над своим по полам кого ты положил и нажми ВЗЯТЬ МАСКИРОВКУ или держи " .. how()
	.. ": их одежда, и маскировка; держи когда рядом никого нет: своя одежда")
