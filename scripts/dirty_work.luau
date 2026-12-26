--!nonstrict
-- ГРЯЗНАЯ РАБОТА 2.1 от Mari: криминальная карьера через приложение на телефоне в игре (GTA VI 1.0.2.1, VISE).
--
--   Открой телефон и выбери иконку Dirty Work, или нажми CTRL + J.
--   E   грабить, торговать, забирать, тихое устранение, проверить или помочь напарнику
--   G   поднять или опустить раненого напарника
--   T   надеть одежду мёртвого или оглушённого (удерживай T для своей одежды)
--   CTRL + K приказы для напарников в их машинах, F8 (при открытом приложении) страница на телефоне или на экране
--   Удерживай правый клик по одному из своих после задания, чтобы отправить его домой
--   Настройки прямо ниже: оплата, количество заданий, дистанция, клавиши.
--
-- Обычный скрипт: без DLL, без .asi, без интернета. Использует библиотеки, которые идут с VISE.
-- Удалить: удали scripts/dirty_work.luau, scripts/dirty_work/ и scripts/lib/dirty_work_*.luau.
-- Названия и позиции мест: "GTA VI Landmarks Data" (CC BY 4.0) от gtadb.org и контрибьюторов.
-- Заправки, магазины и закусочные: позиции из игровых данных ViceNET, https://github.com/trevaun23/ViceNET.

local UI = require("ui_kit")
local Draw = require("ui_kit_draw")
-- Русский текст: атлас глифов VISE содержит только латиницу, поэтому рисуем
-- через overlay (DirectWrite рисует кириллицу системным шрифтом Windows).
Draw.use("overlay")
local MissionFlow = require("mission_flow")
local NpcDirector = require("npc_director")
local WorldNav = require("world_nav")
local Keys = require("dirty_work_keys")
local Prompt = Keys.Prompt
local MenuBridge = require("menu_bridge")
local PLACES = require("dirty_work_places")
local DATA = require("dirty_work_data")
local Phone = require("dirty_work_phone")
local Disguise = require("dirty_work_disguise")
local Raid = require("dirty_work_raids")
local Pickup = require("dirty_work_pickup")
Raid.Doors = require("dirty_work_doors")
Raid.Saves = require("dirty_work_saves")
local Hired = require("dirty_work_rats")
local Talk = require("dirty_work_talk")
Raid.Wounds = require("dirty_work_wounds")
Raid.Hold = require("dirty_work_hold")
Raid.Traces = require("dirty_work_traces")
Raid.Crew = require("dirty_work_crew")
Raid.Garage = require("dirty_work_garage")
Raid.Revenge = require("dirty_work_revenge")
Raid.MEETS = require("dirty_work_meets")
Raid.load()

-- НАСТРОЙКИ: меняй под себя -----------------------------------------------------------------
local HOTKEY = "J"              -- открывает приложение с зажатой CTRL
local PAY = 1.0                 -- 2.0 = двойная оплата
local JOBS = { hit = 8, long = 5, rob = 8, turf = 4, wipe = 5, boat = 4, special = 6 } -- открытых заданий каждого типа; пара сверху в загруженный день
local MILES = 3                 -- ни одно задание дальше этого расстояния
local PARTNER_CUT = 0.2         -- что берёт напарник
local DISGUISE_KEY = "T"
local TAKEDOWN_KEY = "E"
local MAX_CREW = 11              -- больше всего живых врагов одновременно (меньше = легче для ПК)
local TURF_INCOME = 150         -- долларов каждый район приносит каждые TURF_MINUTES минут игры
local TURF_MINUTES = 5
local SPAWN_AT = 130            -- метров от точки, когда появляются враги

-- Константы -----------------------------------------------------------------------------------------
local WALLET = 0x96F2DE61       -- PATHSET_PLAYER_CURRENCY
local PISTOL = 0x5875B5DC
local STASH_FUSE = 8            -- секунд
local STASH_BLAST_SAFE = 14     -- метров

-- Что на самом деле происходит в тех или иных местах. Каждый тип заданий смотрит через эти типы мест по порядку, ища ближайшее доступное.
Raid.SPOTS = {
	home = { "estate", "condo" }, -- кто-то важный, дома, со своей охраной
	out = { "hangout", "rough", "corner" }, -- один человек сам по себе, или с приятелем
	hide = { "hide", "rough" }, -- банды, тайники, покупатели
	turf = { "corner", "shop" }, -- уличный угол
	rob = { "corner", "hangout" },
}
local function spots(scene)
	local lists = {}
	for i, class in ipairs(Raid.SPOTS[scene]) do
		lists[i] = {}
		for _, p in ipairs(PLACES) do
			if p[5] == class then table.insert(lists[i], p) end
		end
	end
	return lists
end
local GANGS = require("dirty_work_story").GANGS
local MARKS = require("dirty_work_story").MARKS
local SECURITY = { "s_m_x_aa_privatesecurityhighend_00", "s_m_x_privatesecuritybodyguard_00" }
local YACHT = { "a_m_x_aa_yachtwear_mixed_mixed_mid_00", "s_m_x_aa_yachtcrewmid_00" }
local BOATS = { "marquis", "rhode", "torlan" }
local FALLBACK_MODEL = "s_m_x_aa_privatesecurityhighend_00"
local FIRST = { "Рэй", "Доминик", "Эктор", "Винс", "Кёртис", "Мэнни", "Трей", "Оскар", "Леон", "Сайлас", "Бруно",
	"Дезмонд", "Феликс", "Уэйд", "Карлос", "Нико", "Эрл", "Маркус" }
local LAST = { "Кастеллано", "Бун", "Дельгадо", "Пруитт", "Восс", "Марреро", "Тейт", "Кинтеро", "Холлоуэй",
	"Сайкс", "Бомон", "Рохас", "Кесслер", "Фонтен", "Бриггс", "Салазар" }
local WHY = require("dirty_work_story").WHY
for kind, more in pairs({
	hit = { "Продал одну и ту же лодку четырём людям. Один из них нанял нас.", "Он вёл машину. Пацан не выжил. Семья платит.",
		"Болтает о клиенте в каждом баре округа.", "Вёл книги, потом сбежал. Далёко он не убежал." },
	rob = { "Собирает арендную плату наличными и возит её до пятницы.", "Выиграл крупно на иподроме. Хочет, чтобы все знали.",
		"Курьер украшений, который останавливается на обед. Каждый день. В том же месте." },
	turf = { "Они облагают каждый магазин в квартале. Магазинам нужен новый арендодатель.",
		"Их босс уехал из города. Их уголок — нет." },
	wipe = { "Ограбили не тот тайник. Убедись, что это последний.", "Отправь послание. Не оставляй никого, кто его донесёт." },
}) do
	for _, line in ipairs(more) do table.insert(WHY[kind], line) end
end
WHY.long = { "Он никогда не пускает никого на расстояние вытянутой руки. Так что не пытайся.",
	"Бронированная машина, бронежилет, обед на открытом воздухе. Делай это с крыши." }
WHY.boat = { "Он ведёт бизнес в море, потому что никто не может к нему подобраться. Возьми лодку.",
	"На воде со своей охраной. Он думает, что этого достаточно." }
WHY.special = { "Он подписывает то, что не должен, для людей, для которых не должен. Его охрана хорошо оплачивается.",
	"Значок, титул, водитель. Клиент сыт по горло всеми тремя." }
local OFFICES = { "Вице-мэр", "Член совета", "Директор порта", "Начальник безопасности", "Комиссар по зонированию", "Государственный аудитор" }
local KIND = { hit = "Устранение", long = "Дальний выстрел", rob = "Ограбление", turf = "Захват", wipe = "Зачистка", boat = "Морское задание",
	special = "Чиновник" }
KIND.sell = "Продажа"
local ORDER = { "hit", "long", "rob", "turf", "wipe", "boat", "special" }
local GROUP = { hit = "УСТРАНЕНИЯ", long = "ДАЛЬНИЕ ВЫСТРЕЛЫ", rob = "ОГРАБЛЕНИЯ", turf = "ЗАХВАТЫ", wipe = "ЗАЧИСТКИ",
	boat = "МОРСКИЕ ЗАДАНИЯ", special = "ЧИНОВНИКИ", home = "ВТОРЖЕНИЯ ДОМА" }
local ICON = { hit = 1, long = 0, rob = 12, turf = 3, wipe = 4, boat = 5, special = 6, home = -1 }
local BASE = { hit = 1800, long = 2600, rob = 1200, turf = 4500, wipe = 3200, boat = 6500, special = 9000 }
local LONG_SHOT = 100 -- метров
-- Рейтинги: лучшие первыми. Оплата умножается.
local RATINGS = { { "ПРИЗРАК", 1.25 }, { "ЧИСТО", 1.10 }, { "ШУМНО", 1.00 }, { "ГРЯЗНО", 0.90 } }

-- Сюжет «ПРЕДУПРЕЖДЕНИЕ О ПОЖАРЕ»: кто-то жжёт квартал дотла и скупает землю под ним.
-- Марлоу потеряла свой дом в первом пожаре. У неё есть имена; у тебя — руки. Начни с мужика с канистрой.
local STORY = require("dirty_work_story").STORY
-- Неязвленные цели: стоят на 30% больше. check(d, c) когда задание закончено.
local GOALS = require("dirty_work_story").GOALS
local GOALS_FOR = require("dirty_work_story").GOALS_FOR
-- Люди-цели выбираются из: модель, возраст, телосложение, стиль. Их лицо, кожа и одежда считываются у самого человека
-- до задания, и цель, которую ты находишь, одета ровно в это.
local CAST = require("dirty_work_story").CAST
local CARS = { { "paragon", "Paragon" }, { "drafter", "8F Drafter" }, { "cypher", "Cypher" }, { "jubilee", "Jubilee" },
	{ "intruder", "Intruder" }, { "banshee", "Banshee" }, { "jugular", "Jugular" }, { "coquette", "Coquette" } }
-- Напарник: кто, с чем, и чем прячет лицо.
local RANKS = { { 0, "Никто" }, { 3, "Бегун" }, { 8, "Стрелок" }, { 16, "Принудитель" }, { 30, "Решала" }, { 50, "Король" } }
-- Кого каждый из главных может позвать на помощь. Меняй по мере развития сюжета: имя и модель из
-- peds.txt от Kerosene (сюжетные персонажи — cs_...).
local LUCIA_CALLS = { { "NOBODY" }, { "JASON", "player_story000_01" }, { "CAL", "cs_cal" }, { "ANDY", "cs_andy" } }
local JASON_CALLS = { { "NOBODY" }, { "LUCIA", "player_story000_00" }, { "BRIAN", "cs_brian_heder" }, { "CAL", "cs_cal" } }
for _, list in ipairs({ LUCIA_CALLS, JASON_CALLS }) do -- и шесть наёмников, каждый раз новый
	for i = 1, 4 do table.insert(list, { "НАЁМНИК " .. i, Raid.MEN[2], Raid.MEN[3] }) end
	for i = 1, 2 do table.insert(list, { "НАЁМница " .. i, Raid.WOMEN[2], Raid.WOMEN[3] }) end
end
local PARTNERS = LUCIA_CALLS
local GUNS = { { "ПИСТОЛЕТ", 0x5875B5DC }, { "ПП", 0x9B877501 }, { "ДРОБОВИК", 0xF238661C }, { "ВИНТОВКА", 0x298D4E30 } }
-- Одежда для задания, всё чёрное: мужская и женская. Потом чем прячут лицо: кто реально носит
-- один из вариантов (мужик, баба), и тег, по которому его находят.
local SUIT = { "ie_armcr_m_00", "ie_cflee_f_00" }
local MASKS = {
	{ "ЛЫЖНАЯ МАСКА", { "ie_smgrb_robbers_m_00", "balaclava" }, { "ie_crmfl_f_00", "balaclava" } },
	{ "БАНАНА", { "ie_smgrb_robbers_m_00", "bandana" }, { "g_f_m_fap_02", "bandana" } },
	{ "МАСКА НА ЛИЦО", { "ie_armcr_m_00", "masks" }, { "cmp_cmush_f_00", "masks" } },
}
local choice = { who = 1, gun = 1, mask = 1, fit = 1, mates = {}, cars = {}, together = false } -- mates: индекс = "ride", "drive" (приезжает за тобой) или "ahead" (встречает там); cars: индекс = тип

-- Помощники -------------------------------------------------------------------------------------------
local function N(name, sig, ...)
	local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
	if ok then
		return a, b, c
	end
	return nil
end
local function log(text) vise.log("dirty_work: " .. tostring(text)) end
local function pick(t) return t[math.random(#t)] end
local function valid(h) return h ~= nil and vise.native.handle_valid(h) == true end
local function exists(h) return valid(h) and N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function dead(h) return N("ENTITY::IS_ENTITY_DEAD", "h->b", h) == true end
local function me() return (N("PLAYER::PLAYER_PED_ID", "->h")) end
local function coords(h)
	local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, false)
	if type(x) == "number" and type(z) == "number" and not (x == 0 and y == 0) then
		return x, y, z
	end
	return nil
end
local function money(n)
	local s = tostring(math.floor(n))
	while true do
		local r, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
		s = r
		if k == 0 then break end
	end
	return "$" .. s
end
local function pay(amount)
	local balance = N("VISE::_ADD_CASH", "u32,i64->i64", WALLET, math.floor(amount))
	if type(balance) ~= "number" or balance < 0 then
		log("игра отказала в выплате " .. money(amount))
		return false
	end
	return true
end
Raid.Say = require("dirty_work_say")
Raid.Pack = require("dirty_work_pack")
-- Собственные уведомления игры показывают только первые две строки: всё длиннее, и всё, что говорит человек, — это субтитр.
local function notify(title, text)
	text = tostring(text)
	if #text > 52 or #tostring(title) > 24 or title == "Medic" or title == "Marlowe" or string.match(title, "^%u[%u%d ,]+$") ~= nil then
		Raid.Say.say(title, text, nil, true)
	else
		UI.notify(text, { title = title, seconds = 6 })
	end
end
local function story_text(c, which)
	if c.story ~= nil then notify("Marlowe", STORY[c.story][which]) end
end

-- Собственные записанные реплики персонажа, для тех, у кого они есть (обоих главных спрашивают по имени; ничего нового не записывается).
local VOICE = true
local LINES = { rob = { "ROB_START" }, kill = { "FIGHT", "GENERIC_CURSE_MED" }, team = { "COVER_ME", "FIGHT" },
	quiet = { "CHOKE_START", "CHOKE" }, hush = { "HOSTAGE_SHUT_UP" }, pinned = { "PINNED_DOWN", "TAKE_COVER" } }
local function speak(what)
	if not VOICE then return end
	local ped = me()
	if not valid(ped) or N("AUDIO::IS_ANY_SPEECH_PLAYING", "h->b", ped) == true then return end
	local line = Talk.has(ped, LINES[what])
	if line ~= nil then Talk.say(ped, line) end
end

-- Сохранённый прогресс --------------------------------------------------------------------------------------
Raid.START = "2026-12-23b" -- новое значение здесь запускает всё заново, один раз
if vise.storage.get("start") ~= Raid.START then
	for _, key in ipairs({ "jobs", "earned", "kills", "owed", "failed", "best", "story", "ghosts", "day" }) do vise.storage.set(key, 0) end
	for _, key in ipairs({ "turf", "recent", "product", "snitches", "grown", "hurt", "roster", "resting", "grudges" }) do vise.storage.set(key, "") end
	vise.storage.set("start", Raid.START)
	Raid.load()
end
local function saved_number(key)
	local v = vise.storage.get(key)
	return if type(v) == "number" and v == v and v >= 0 then math.floor(v) else 0
end
local stats = { jobs = saved_number("jobs"), earned = saved_number("earned"), kills = saved_number("kills"),
	owed = saved_number("owed"), failed = saved_number("failed"), best = saved_number("best"),
	story = math.min(#STORY, saved_number("story")), ghosts = saved_number("ghosts") }
local turf = {} -- названия занятых мест, по порядку
do
	local raw = vise.storage.get("turf")
	if type(raw) == "string" and raw ~= "" then
		for name in string.gmatch(raw, "[^|]+") do
			table.insert(turf, name)
		end
	end
end
local function save()
	for key, value in pairs(stats) do
		vise.storage.set(key, value)
	end
	vise.storage.set("turf", table.concat(turf, "|"))
end
local function rank()
	local name, level, next_at = RANKS[1][2], 1, nil
	for i, r in ipairs(RANKS) do
		if stats.jobs >= r[1] then
			name, level = r[2], i
		elseif next_at == nil then
			next_at = r[1]
		end
	end
	return name, level, next_at
end

-- Доска -------------------------------------------------------------------------------------------
local board = {}
local function gang_threat()
	local _, level = rank()
	return math.clamp(math.random(1, 2) + math.floor((level - 1) / 2) + math.random(0, 1), 1, 5)
end
-- Сколько людей нужно, чтобы задание было сделано.
local function crew_size(c)
	if c.kind == "wipe" then return 4 + c.threat + (if c.duo then 2 else 0) end
	if c.kind == "rob" then return 0 end
	if c.kind == "turf" then return 3 + math.ceil(c.threat / 2) + 2 + math.ceil(c.threat / 2) end
	return 1
end
local function guards_of(c)
	if c.kind == "rob" or c.kind == "wipe" or c.kind == "turf" then return 0 end
	if c.duo then return 3 + math.ceil(c.threat / 2) end
	if c.kind == "hit" then return math.max(0, c.threat - 2) end
	if c.kind == "long" then return if c.threat > 3 then 2 else 0 end
	if c.kind == "boat" then return 1 + math.ceil(c.threat / 2) end
	if c.kind == "special" then return 2 + math.ceil(c.threat / 2) end
	return 0
end
local function round50(n) return math.floor(n / 50 + 0.5) * 50 end
local function price(c, base)
	c.base = round50(base * PAY)
	c.danger = round50(base * 0.35 * c.threat * PAY)
	c.pay = c.base + c.danger
	c.extra = round50(c.pay * 0.3) -- дополнительная цель
	c.best = round50(c.pay * RATINGS[1][2]) + c.extra -- сколько платит за идеальную работу
	c.targets, c.guards = crew_size(c), guards_of(c)
	if c.twist == "guarded" then c.guards += 2 end
	if c.scene == "home" or c.scene == "office" then
		c.guards = math.clamp(c.guards, 3, 7) -- настоящая охрана
	elseif c.scene == "out" and c.kind ~= "rob" then
		-- никто не бродит по городу с маленькой армией: один, или с приятелем (пару телохранителей для осторожных)
		c.guards = if c.kind == "long" then math.random(1, 2) elseif c.threat >= 3 and math.random() < 0.6 then 1 else 0
	end
	if not Raid.crewed(c) then
		c.look = pick(if c.kind == "boat" then CAST.boat elseif c.kind == "special" or c.kind == "long" or c.scene == "home" then CAST.rich else CAST.any)
		c.model = c.look[1]
		if c.kind ~= "boat" then c.car = pick(CARS) end
	end
	return c
end
-- Места и люди, использованные недавно, чтобы следующие задания были в другом месте с другими людьми.
local recent = {}
do
	local raw = vise.storage.get("recent")
	if type(raw) == "string" then
		for name in string.gmatch(raw, "[^|]+") do table.insert(recent, name) end
	end
end
local function remember(name)
	table.insert(recent, name)
	while #recent > 110 do table.remove(recent, 1) end
end
-- Игровой день, считается по тому, как часы пересекают полночь (сохраняется между сессиями).
local day = math.max(1, saved_number("day"))
local last_hour = nil
local function new_day()
	local hour = N("CLOCK::GET_CLOCK_HOURS", "->i32")
	if type(hour) ~= "number" then return false end
	local turned = last_hour ~= nil and hour < last_hour and last_hour - hour > 6
	last_hour = hour
	if turned then
		day += 1
		vise.storage.set("day", day)
	end
	return turned
end
-- Что отличает это задание от предыдущего такого же: имя, что оно значит, оплата.
local TWISTS = require("dirty_work_story").TWISTS
local TWISTS_FOR = require("dirty_work_story").TWISTS_FOR
local drop_file
local current_job
local make_contract
-- Слово о доме: с улицы, или от того, кто ест за их столом. %g банда, %p дом, %d что они
-- возят, %n кто их сдаёт.
Raid.WORD = require("dirty_work_story").WORD
Raid.INSIDE = require("dirty_work_story").INSIDE
function Raid.goal_for(kind)
	local g = pick(GOALS_FOR[kind])
	return if not Keys.clothes and (g == "police" or g == "security" or g == "yacht") then "nostars" else g
end
function Raid.crowd(c)
	local roll = math.random()
	local team = if roll < 0.3 then 5 elseif roll < 0.55 then 3 else nil
	if team == nil then return end
	c.team = team
	local group, more = team == 5, if team == 5 then 1.9 else 1.35
	c.threat = math.max(if group then 4 else 3, c.threat)
	if Raid.crewed(c) then
		local n = if group then math.random(14, 19) else math.random(9, 11)
		if c.invade then n = if group then math.random(10, 12) else math.random(7, 8) end
		c.targets = math.max(c.targets, n)
	else
		c.guards = math.max(c.guards, if group then math.random(9, 12) else math.random(5, 7))
	end
	if group then
		if c.twist == "quiet" or c.twist == "rush" or (c.twist == nil and math.random() < 0.5) then c.twist = "heavy" end
		if c.goal ~= nil then c.goal = "partner" end
	end
	for _, k in ipairs({ "base", "danger", "pay", "extra", "best" }) do if c[k] ~= nil then c[k] = math.floor(c[k] * more / 50 + 0.5) * 50 end end
	if c.raid ~= nil then -- их больше, и на кону больше
		c.raid.bag = {}
		for _, p in ipairs(c.raid.piles) do
			p.n = math.floor(p.n * more + 0.5)
			c.raid.bag[p.key] = (c.raid.bag[p.key] or 0) + p.n
		end
	end
end
function Raid.team(c)
	local n = c.team or (if c.duo then 2 else 1)
	return if n == 1 then nil elseif n == 5 then "бери банду" else "лучше с " .. n
end
function Raid.trap_house(c)
	c.invade, c.title, c.at = true, "ВТОРЖЕНИЕ В ДОМ", "Внутри"
	c.threat = math.max(3, c.threat)
	if c.raid ~= nil then c.targets = math.clamp(c.targets, 4, 9) elseif c.kind == "wipe" then c.targets = math.clamp(c.targets, 4, 9) else c.guards = math.clamp(c.guards, 3, 6) end
	c.twist, c.duo = nil, c.targets + c.guards >= 6
	local inside = math.random() < 0.5
	local name = pick(FIRST)
	local what = if c.raid ~= nil then string.lower(Raid.name(c.raid.piles[1].key)) else pick({ "наркота", "кокаин", "таблетки", "кристалл", "груз" })
	local line = pick(if inside then Raid.INSIDE else Raid.WORD)
	line = string.gsub(string.gsub(string.gsub(string.gsub(line, "%%g", c.gang.name), "%%p", c.place.name), "%%d", what), "%%n", name)
	c.why = line
	c.backdoor = inside
	if c.raid ~= nil then c.raid.from = if inside then name .. ", СВОЙ" else pick(Raid.TIPS_FROM) end
end
-- Дома, и те, мимо которых ты проходил, чья парадная на самом деле открывается (сохраняется между сессиями).
Raid.houses = {}
Raid.BLUE = vise.joaat("COLOR_BLUE")
for _, p in ipairs(PLACES) do
	local home = false
	for _, w in ipairs({ "House", "Home", "Mansion", "Residence", "Apartment", "Condo", "Motel", "Cabin", "Trailer", "Villa", "Estate", "Ranch" }) do home = home or string.find(p[3], w, 1, true) ~= nil end
	if home and not string.find(p[3], "Warehouse", 1, true) then table.insert(Raid.houses, p) end
end
-- Куда вламываться: дома, которые реально открываются, сначала те, где меньше всего движухи. Ничего из этого нигде рядом: любой дом.
function Raid.break_ins(px, py, only_near)
	local n = {}
	for _, c in ipairs(Raid.board()) do n[c.place.name] = (n[c.place.name] or 0) + 1 end
	return Raid.Doors.homes(px, py, n, MILES * 1609, only_near)
end
-- Что-нибудь из этого списка, чего ещё нет на доске.
Raid.lines = {}
function Raid.unused(list, key)
	local left = {}
	for _, v in ipairs(list) do if not Raid.lines[key .. tostring(if type(v) == "table" then v.key else v)] then table.insert(left, v) end end
	if #left == 0 then
		for _, v in ipairs(list) do Raid.lines[key .. tostring(if type(v) == "table" then v.key else v)] = nil end
		left = list
	end
	local v = pick(left)
	Raid.lines[key .. tostring(if type(v) == "table" then v.key else v)] = true
	return v
end
function make_contract(kind, px, py, used, want)
	-- какие-то полегче, какие-то тяжелее, чем ты привык
	local threat = math.clamp(gang_threat() + pick({ -1, 0, 0, 1 }), 1, 5)
	if kind == "boat" or kind == "special" then threat = math.min(5, threat + 1) end
	local forced = want == "invade"
	if forced then want = if kind == "hit" then "home" else "hide" end
	local raid = kind == "rob" and (forced or math.random() < 0.6) -- остальные — по одному человеку с чем-то при них
	local duo = kind ~= "long" and kind ~= "rob" and threat >= 2 and math.random() < 0.4
	local twist = if math.random() < 0.55 then pick(TWISTS_FOR[kind]) else nil
	-- тип человека решает тип места
	local scene = want
	if scene == nil then
		if kind == "hit" then
			scene = if duo or threat >= 4 or twist == "guarded" then "home" else "out"
		elseif kind == "long" then
			scene = if math.random() < 0.65 then "home" else "out"
		elseif kind == "special" then
			scene = if math.random() < 0.5 then "home" else "office"
		elseif kind == "rob" and not raid then
			scene = "out"
		elseif kind == "wipe" or kind == "rob" then
			scene = "hide"
		elseif kind == "turf" then
			scene = "turf"
		end
	end
	local function close_to(from)
		local near = {}
		for _, p in ipairs(from) do
			local d = WorldNav.dist2d(px, py, p[1], p[2])
			if d > 180 and d < MILES * 1609 and not used[p[3]] and not (kind == "turf" and table.find(turf, p[3])) then
				table.insert(near, { p = p, d = d })
			end
		end
		table.sort(near, function(a, b) return a.d < b.d end)
		return near
	end
	local near
	if kind == "boat" then
		near = close_to(DATA.MARINAS)
	elseif scene == "office" then
		near = close_to(DATA.OFFICIAL_PLACES)
		if #near == 0 then scene = "home" end
	end
	if near == nil or (#near == 0 and kind ~= "boat") then
		for _, list in ipairs(spots(scene)) do
			near = close_to(list)
			if #near > 0 then break end
		end
		if #near == 0 and scene == "home" and want == nil then
			-- таких важных тут не живёт
			scene, duo, twist = "out", false, if twist == "guarded" then nil else twist
			if kind ~= "special" then threat = math.min(threat, 3) end
			for _, list in ipairs(spots(scene)) do
				near = close_to(list)
				if #near > 0 then break end
			end
		end
	end
	-- некоторых придётся выковыривать из их собственного дома
	local invade = forced or (kind == "hit" and scene == "home" and math.random() < 0.6) or (kind == "wipe" and math.random() < 0.4) or (raid and math.random() < 0.5)
	if invade then
		local homes = Raid.break_ins(px, py, not forced)
		if forced and #homes == 0 then homes = close_to(Raid.houses) end -- (только дома, которые известны как открывающиеся, если такие есть)
		if #homes > 0 then near = homes else invade = false end
	end
	if #near == 0 then return nil end
	local place = near[if forced then 1 else math.random(math.min(if kind == "boat" or scene == "office" then 4 else 24, #near))].p
	used[place[3]] = true
	local who = nil
	for _ = 1, 12 do
		who = pick(FIRST) .. " " .. pick(LAST)
		if not table.find(recent, who) then break end
	end
	remember(who)
	local scale = 1
	if scene == "out" and twist == "guarded" then twist = nil end
	if twist ~= nil then scale = TWISTS[twist][3] end
	if raid and twist == "armed" then twist, scale = "heavy", 1 end
	local made = price({ duo = duo, twist = twist, goal = Raid.goal_for(kind), scene = scene,
		kind = kind, threat = threat, gang = Raid.unused(GANGS, kind), who = who, role = if kind == "special" then pick(OFFICES) else nil,
		at = if scene == "home" then "Дома," else nil, invade = invade or nil,
		place = { x = place[1], y = place[2], name = place[3], area = place[4] }, why = Raid.unused(WHY[kind], kind),
	}, (BASE[kind] + math.random(0, 6) * 50) * (if duo then 1.5 else 1) * scale)
	if raid then Raid.make(made, day, PAY) elseif kind == "rob" then Raid.mark(made, day, PAY) end
	if invade and (raid or kind ~= "rob") then Raid.trap_house(made) end
	if made.invade or raid or kind == "wipe" or kind == "turf" or kind == "special" or (kind == "hit" and scene == "home") then Raid.crowd(made) end
	return made
end
Hired.load()
Hired.load_crew()
Hired.day = day
function Hired.job(s)
	return Hired.hunt(s, function()
		local ok, px, py = WorldNav.player_coords()
		return if ok then make_contract("hit", px, py, {}, "out") else nil
	end)
end
function Raid.board() return if Raid.fill ~= nil then Raid.fill.list else board end
local function fill_board(news)
	local ok, px, py = WorldNav.player_coords()
	if not ok or Raid.fill ~= nil then return end
	local f = { x = px, y = py, list = {}, used = {}, old = {}, todo = {}, i = 0, news = news }
	for _, b in ipairs(board) do f.old[b.place.name .. b.who] = true end
	for _, name in ipairs(recent) do f.used[name] = true end
	-- каждый второй день приходит больше работы
	for _, kind in ipairs(ORDER) do
		for _ = 1, JOBS[kind] + (if day % 2 == 0 then 2 else 0) do table.insert(f.todo, { kind }) end
	end
	Raid.lines, Raid.fill = {}, f
end
-- Одно задание за тик: все сразу — больше, чем скрипт получает за один.
function Raid.fill_step()
	local f = Raid.fill
	if f == nil then return end
	f.i += 1
	local t = f.todo[f.i]
	if t ~= nil then
		local c = nil
		for _ = 1, 3 do -- не те же люди в том же месте, что в прошлый раз
			c = make_contract(t[1], f.x, f.y, f.used, t[2])
			if c == nil or not f.old[c.place.name .. c.who] then break end
		end
		if c ~= nil then
			table.insert(f.list, c)
			remember(c.place.name)
		elseif t[2] == nil and not t.again then
			-- всё рядом было использовано недавно: начать заново с этим типом
			f.used, t.again = {}, true
			for _, b in ipairs(f.list) do f.used[b.place.name] = true end
			f.i -= 1
		end
		return
	end
	if not f.homes then
		f.homes = true
		local n = 0
		for _, c in ipairs(f.list) do if c.invade then n += 1 end end
		for i = 1, 4 - n do table.insert(f.todo, { ({ "rob", "hit", "wipe", "rob" })[i], "invade" }) end
		f.i -= 1
		return
	end
	for _, b in ipairs(board) do if b ~= current_job() then drop_file(b) end end
	vise.storage.set("recent", table.concat(recent, "|"))
	-- сначала ближайшие
	for _, c in ipairs(f.list) do c.far = WorldNav.dist2d(f.x, f.y, c.place.x, c.place.y) end
	table.sort(f.list, function(a, b) return a.far < b.far end)
	board, Raid.fill, Raid.painted = f.list, nil, true
	if f.news then
		if day % 2 == 0 then notify("Грязная работа", "Запарный день. " .. #board .. " новых заданий на доске.") end
		for _, b in ipairs(board) do
			if b.raid ~= nil then notify(b.raid.from, b.why) break end
		end
	end
end
local app_story = nil
-- Следующая глава как контракт, или nil, когда сюжет закончен.
local function story_contract()
	local n = stats.story + 1
	local ch = STORY[n]
	if ch == nil then return nil end
	if app_story ~= nil and app_story.story == n then return app_story end -- то же место, пока не закончится
	local ok, px, py = WorldNav.player_coords()
	if not ok then return nil end
	local scene = ({ hit = "out", rob = "rob", long = "home", wipe = "hide", turf = "turf", special = "office" })[ch.kind]
	local from = if ch.kind == "boat" then DATA.MARINAS elseif ch.kind == "special" then DATA.OFFICIAL_PLACES else spots(scene)[1]
	local function closest(list)
		local place, best = nil, math.huge
		for _, p in ipairs(list) do
			local d = WorldNav.dist2d(px, py, p[1], p[2])
			if d > 400 and d < best then place, best = p, d end
		end
		return place, best
	end
	local place, best = closest(from)
	if place == nil or (ch.kind ~= "boat" and best > MILES * 1609) then
		if scene == "office" then scene = "home" end
		for _, list in ipairs(spots(scene)) do
			local other, far = closest(list)
			if other ~= nil and (place == nil or far < best) then place, best = other, far end
		end
	end
	app_story = price({ kind = ch.kind, scene = if scene == "rob" then "out" else scene, at = if scene == "home" then "Дома," else nil, threat = ch.threat, gang = GANGS[1], who = ch.who, role = ch.role, story = n, title = ch.title, goal = ch.goal, duo = ch.goal == "partner",
		place = { x = place[1], y = place[2], name = place[3], area = place[4] }, why = ch.why }, ch.pay)
	return app_story
end

local blips = WorldNav.BlipTracker.new()
Raid.blips = WorldNav.BlipTracker.new() -- живёт дольше задания
Raid.tails = {} -- id метки = { кто, чей список }
for _, list in ipairs({ blips, Raid.blips }) do
	list.add_entity_blip = function(self, ped, opts)
		local x, y, z = coords(ped)
		if x == nil then return nil end
		local id = self:add_coord_blip(x, y, z, opts)
		if id ~= nil then Raid.tails[id] = { ped, self } end
		return id
	end
end
-- Каждый кадр или около того: каждый маркер передвигается туда, где человек находится прямо сейчас.
function Raid.tail(dt)
	Raid.tail_wait = (Raid.tail_wait or 0) - dt
	if Raid.tail_wait > 0 then return end
	Raid.tail_wait = 0.05
	for id, t in pairs(Raid.tails) do
		local x, y, z = nil, nil, nil
		if t[2]._blips[id] == true and exists(t[1]) then x, y, z = coords(t[1]) end
		if x == nil then
			Raid.tails[id] = nil
		else
			t[2]:set_blip_coords(id, x, y, z)
		end
	end
end

local function people_near(x, y, z, radius) return Disguise.near(x, y, z, math.max(radius, 6), 1, 60) end

-- Что на экране во время задания --------------------------------------------------------------------------
local job -- поток миссии (определён ниже)
local current = nil -- контракт, который играется
function current_job() return current end
local hud = nil
local function hud_open(c)
	hud = { name = KIND[c.kind], line = UI.objective("", { time = 0 }) }
end
local function hud_label(target, text, height)
	if hud == nil then return end
	if hud.label ~= nil then
		hud.label:remove()
	end
	if type(target) == "string" and text ~= "Твоя лодка" then target = nil end -- никто не получит именную метку
	hud.label = if target ~= nil then UI.label(target, text, { distance = true, max_distance = 120, height = height }) else nil
end
local function hud_close()
	if hud ~= nil then
		hud_label(nil)
		if hud.panel ~= nil then hud.panel:remove() end
		hud.line:remove()
		hud = nil
	end
end
local function objective(text)
	if hud ~= nil then
		hud.line:set(Keys.words(text), 9)
	end
end
-- Маленький блок показывается только когда есть что знать: счёт, фитиль, или что тебя заметили.
local function panel(lines)
	if hud == nil then return end
	lines = lines or {}
	if #lines == 0 then
		if hud.panel ~= nil then hud.panel:remove() end
		hud.panel = nil
	elseif hud.panel == nil then
		hud.panel = Raid.Say.box({ title = hud.name, lines = lines })
	else
		hud.panel:set({ lines = lines })
	end
end
-- Красная зона на карте, чуть в стороне, вместо метки на ком-то.
local function mark_area(d, x, y, z, radius)
	if d.area ~= nil then blips:remove_blip(d.area) end
	d.area = nil
	if d.pinged then return end -- ты уже знаешь точно
	local off = radius * 0.4
	d.area_x, d.area_y = x, y
	x, y = x + (math.random() * 2 - 1) * off, y + (math.random() * 2 - 1) * off
	d.area = Raid.Home.zone(blips, x, y, z, radius, "blip_modifier_enemy") or blips:add_radius_blip(x, y, z, radius, { color = WorldNav.COLORS.RED })
end

-- Банда: каждый враг или метка задания ----------------------------------------------------------------------
local cast = NpcDirector.Director.new({ default_cleanup_mode = "release" })

-- Проходимая точка рядом с x, y (z — оценка), из игровой карты пути.
local function walkable(x, y, z, reach)
	local nx, ny, nz = N("PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, reach, 0)
	if type(nx) == "number" and type(nz) == "number" and (math.abs(nx) > 0.01 or math.abs(ny) > 0.01)
		and WorldNav.dist2d(x, y, nx, ny) <= reach + 5 then
		return nx, ny, nz
	end
	return nil
end

-- Оружие: игра отказывает ему на мгновение после появления человека, поэтому оно предлагается, пока его реально нет,
-- с патронами, и потом вкладывается в руку.
local attack
local function hand_gun(d, ped, gun)
	d.gear = d.gear or {}
	table.insert(d.gear, { ped = ped, gun = gun, wait = 0, tries = 0 })
end
local function gear_step(d, dt)
	if d.gear == nil then return end
	for i = #d.gear, 1, -1 do
		local g = d.gear[i]
		g.wait -= dt
		if g.wait <= 0 then
			g.wait = 250
			g.tries += 1
			if not exists(g.ped) or g.tries > 40 then
				table.remove(d.gear, i)
			elseif N("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", g.ped, g.gun, 0, false) == true then
				N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", g.ped, g.gun, true, 0, false, false)
				N("WEAPON::_SET_PED_INFINITE_AMMO_ALL", "h,b->", g.ped, true)
				table.remove(d.gear, i)
				for _, m in ipairs(d.crew) do
					if m.ped == g.ped and m.part ~= nil and not m.show and not m.fighting then
						N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", g.ped, 0x5595784F, true, 0, false, false)
					end
					if m.ped == g.ped and m.fighting then attack(m) end -- уже в драке: используй это
				end
			else
				N("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32->i32", g.ped, g.gun, 1)
				local ammo = N("WEAPON::_GET_DEFAULT_AMMO_TYPE_FOR_WEAPON", "u32->u32", g.gun)
				if type(ammo) == "number" and ammo ~= 0 then
					N("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", g.ped, ammo, 200, 0x066532DD)
				end
			end
		end
	end
end
local function arm(d, ped, threat, tough)
	hand_gun(d, ped, if current ~= nil and current.twist == "heavy" then (if math.random() < 0.5 then 0x298D4E30 else 0xF238661C) elseif tough and threat >= 4 then 0x9B877501 else PISTOL)
	N("WEAPON::_SET_PED_INFINITE_AMMO_ALL", "h,b->", ped, true)
	N("PED::SET_PED_COMBAT_ABILITY", "h,i32->", ped, if tough then 2 else 1)
	N("PED::SET_PED_ACCURACY", "h,i32->", ped, math.min(60, 14 + threat * 6 + (if tough then 8 else 0)))
	N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 46, true) -- стоит и дерётся
	N("PED::SET_PED_FLEE_ATTRIBUTES", "h,i32,b->", ped, 0, false)
end

local function model_for(c, role)
	if c.kind == "sell" then
		local set = job:context().data.deal.set
		return if role == "mark" then set[1] else pick(set[2])
	end
	if role == "guard" and c.kind == "hit" and c.snitch == nil and not c.invade then return pick(if c.scene == "home" then SECURITY else Raid.MEN[2]) end
	if c.snitch ~= nil and role == "guard" and c.guards < 3 then return pick(Raid.MEN[2]) end -- друзья, не банда
	if (role == "mark" or role == "target") and c.model ~= nil then return c.model end
	if role == "mark" or (role == "target" and c.kind ~= "boat" and (c.kind == "special" or c.kind == "long")) then
		return pick(MARKS)
	end
	if c.kind == "boat" then
		return if role == "target" then YACHT[1] elseif math.random() < 0.3 then YACHT[2] else pick(SECURITY)
	elseif c.kind == "special" or c.kind == "long" then
		return pick(SECURITY)
	end
	if c.gang.models ~= nil then return pick(c.gang.models) end
	return "g_m_m_" .. c.gang.key .. (if role == "boss" then "_ldr_00" elseif role == "guard" then "_grd_00" else "_00")
end

-- Просит ещё одного человека. Их делают по одному (см. spawn_step): легче, и двое не перепутаются.
local function enlist(d, role, x, y, z, hostile)
	table.insert(d.queue, { role = role, x = x, y = y, z = z, hostile = hostile, tries = 0 })
end
function attack(member)
	local player = me()
	if valid(player) and exists(member.ped) then
		member.fighting = true
		if member.part ~= nil then Raid.stop(member, NpcDirector.clear_tasks) end
		N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", member.ped, false)
		if member.gun ~= nil then N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", member.ped, member.gun, true, 0, false, false) end
		NpcDirector.set_combat_target(member.ped, player)
	end
end
local function living(d)
	local n = 0
	for _, m in ipairs(d.crew) do
		if not m.down then n += 1 end
	end
	return n
end
local function spawn_step(d)
	if d.spawning or #d.queue == 0 or living(d) >= MAX_CREW then
		return
	end
	local q = table.remove(d.queue, 1)
	d.spawning = true
	q.tries += 1
	if d.alarm and current.raid ~= nil and not q.far then
		local a = math.random() * 6.28
		local fx, fy, fz = walkable(d.x + math.cos(a) * 42, d.y + math.sin(a) * 42, d.z, 14)
		q.far, q.part = true, nil
		if fx ~= nil then q.x, q.y, q.z = fx, fy, fz end
	end
	local serial = d.serial
	local model = if q.tries >= 3 then FALLBACK_MODEL else model_for(current, if q.tries == 2 and q.role ~= "mark" then "crew" else q.role)
	cast:spawn_async({
		model = model, x = q.x, y = q.y, z = q.z, heading = math.random() * 6.28, search_radius = 3.0,
		snap_ground = false, timeout_ms = 12000, behavior = "none", tag = q.role,
		async_candidates = people_near,
	}, function(ped, err)
		if current == nil or d.serial ~= serial or job:context().data ~= d then
			if ped ~= nil then cast:delete(ped) end
			return
		end
		d.spawning = false
		if ped == nil then
			log(string.format("%s (%s) не появился: %s", q.role, model, tostring(err)))
			if q.tries < 3 then
				table.insert(d.queue, 1, q)
			else
				d.missing += 1
			end
			return
		end
		local member = { ped = ped, role = q.role, down = false, fighting = false, part = q.part, turn = q.turn, at = { q.x, q.y }, z = q.z, show = q.show, indoors = q.indoors, a = q.a, b = q.b }
		table.insert(d.crew, member)
		N("PED::SET_PED_CAN_BE_INCAPACITATED", "h,b->", ped, false) -- когда упал, значит упал
		if q.role == "mark" or q.role == "target" then
			-- описание дозорного, считанное у человека, который реально там есть
			d.look = { ped = ped, file = current.file }
		end
		if current.raid ~= nil then
			arm(d, ped, current.threat, q.role == "guard")
			local g = d.gear[#d.gear]
			g.gun = Raid.weapon(current.threat, q.role == "guard", current.twist == "heavy")
			member.gun = g.gun
			N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 5, true)
		elseif current.snitch ~= nil and ((q.role == "target" and current.twist ~= "armed") or (q.role == "guard" and current.guards < 3 and math.random() < 0.5)) then
			log(q.role .. " has no gun")
		elseif q.role == "target" and current.kind == "hit" and current.scene == "out" and current.twist ~= "armed" and current.threat < 3 then
			log("у цели нет оружия")
		elseif q.role ~= "mark" then
			arm(d, ped, if current.snitch ~= nil and current.guards < 3 then 1 else current.threat, q.role ~= "crew")
			member.gun = d.gear[#d.gear].gun
		end
		if q.hostile or d.alarm then
			attack(member)
		elseif q.part == nil and current.kind ~= "boat" and (q.role == "mark" or q.role == "target") then
			NpcDirector.set_ambient_wander(ped, { x = q.x, y = q.y, z = q.z, radius = 14 })
		end
	end)
end

-- Считает павших, пару раз в секунду. Возвращает, сколько ещё на ногах.
local function count_crew(d)
	local alive = 0
	for _, m in ipairs(d.crew) do
		if not m.down then
			if not exists(m.ped) then
				m.down, m.gone = true, true
			elseif dead(m.ped) then
				m.down = true
				m.x, m.y, m.z = coords(m.ped)
				d.kills += 1
				local ok, px, py, pz = WorldNav.player_coords()
				if ok and m.x ~= nil then m.range = WorldNav.dist3d(px, py, pz, m.x, m.y, m.z) end
				d.bodies = true
			else
				alive += 1
			end
			if m.down and m.blip ~= nil then
				blips:remove_blip(m.blip)
				m.blip = nil
			end
		end
	end
	return alive
end

-- Эти одежды проходят с этой бандой?
local function blends(c)
	if Raid.crewed(c) then return Disguise.good("gang_" .. c.gang.key) end
	if c.kind == "boat" then return Disguise.good("yacht") or Disguise.good("guest") or Disguise.good("security") or Disguise.good("coast") end
	if c.scene == "home" then return Disguise.good("security") or Disguise.good("police") end
	if c.kind == "hit" then return Disguise.good("police") or Disguise.good("gang_" .. c.gang.key) end
	return Disguise.good("security") or Disguise.good("police")
end
Raid.Eyes = require("dirty_work_eyes")
local current_weapon = Raid.Eyes.weapon
Raid.Eyes.on = { job = function() return current end, blends = blends, blips = blips, log = log, crew = function() return Raid.my_people() end }
local function provoked(d, px, py, pz, step)
	local player = me()
	return d.alarm or (valid(player) and Raid.Eyes.provoked(d, player, px, py, pz, step))
end

local function aimed_at()
	local id = N("PLAYER::GET_PLAYER_INDEX", "->i32")
	if type(id) ~= "number" then
		return nil
	end
	local buf = buffer.create(16)
	if N("PLAYER::GET_ENTITY_PLAYER_IS_FREE_AIMING_AT", "i32,buf->b", id, buf) == true then
		return buffer.readstring(buf, 0, 16)
	end
	return nil
end

-- Точка действия: промпт самой игры когда показывается, и E / X на геймпаде в любом случае.
local function offer(d, key, make, text, near)
	if Raid.Wounds.state() == "carried" or Raid.Wounds.state() == "help" then return false end
	if d.offered ~= key then
		if d.prompt ~= nil then
			Prompt.remove(d.prompt)
		end
		d.offered = key
		d.prompt = make(text)
	end
	if d.prompt ~= nil and Prompt.pressed(d.prompt) then
		return true
	end
	return near and not UI.busy() and (vise.input.just_pressed("E") or vise.input.pad_just_pressed("X"))
end
local function withdraw(d)
	if d.prompt ~= nil then
		Prompt.remove(d.prompt)
	end
	d.prompt, d.offered = nil, nil
end

-- E у любого на задании, кто ещё не на тебя не переключился: нож, и они падают без звука. Ближайшему —
-- слова над ним, чтобы ты знал, когда достаточно близко.
function Raid.stab_prompt(d, m)
	if d.stab_on == m then return end
	if d.stab_ask ~= nil then Prompt.remove(d.stab_ask) end
	d.stab_on, d.stab_ask = m, nil
	if m ~= nil then d.stab_ask = Prompt.on(m.ped, "ТИХОЕ УБИЙСТВО", 0, 0, 0.45) end
end
local function takedown(d, px, py, pz)
	d.behind = nil
	local player, least = me(), 2.4
	if d.stab == nil and not UI.busy() and Raid.Wounds.state() == nil and N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", player, false, false, false) ~= true then
		for _, m in ipairs(d.crew) do
			if not m.down and not m.yield and not m.gone and m.role ~= "mark" and exists(m.ped)
				and not (d.alarm and (m.fighting or N("PED::IS_PED_IN_COMBAT", "h,h->b", m.ped, player) == true)) then
				local x, y, z = coords(m.ped)
				local far = if x ~= nil then WorldNav.dist3d(px, py, pz, x, y, z) else 99
				if far < least then
					local fx, fy = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", m.ped, 0, 1, 0)
					-- позади них, или рядом, краем глаза
					if fx ~= nil and (px - x) * (fx - x) + (py - y) * (fy - y) < far * 0.25 and not Pickup.between(px, py, pz + 0.2, x, y, z + 0.2, player, 1) then
						d.behind, least = m, far
					end
				end
			end
		end
	end
	if d.behind ~= nil then pcall(vise.anim.request_dict, "gameplay@melee@blade@chr_base_female@vs_chr_base@noncombat") end
	Raid.stab_prompt(d, d.behind)
end
-- Досье на цель: человек нужного типа создаётся вне зоны видимости над тобой, считывается, и убирается обратно.
local casting = NpcDirector.Director.new({ default_cleanup_mode = "delete" })
local reading = nil
-- Человек, с которого списали вид, должен остаться, пока вся его одежда не загрузится.
local leaving = {}
local function leave_when_read(ped, look, other) table.insert(leaving, { ped = ped, look = look, other = other, t = 0 }) end
local function leaving_step(dt)
	for i = #leaving, 1, -1 do
		local l = leaving[i]
		l.t += dt
		if l.t > 8 or (l.t > 0.6 and Disguise.ready(l.look) and Disguise.ready(l.other)) then
			casting:delete(l.ped)
			table.remove(leaving, i)
		end
	end
end
local function read_file(c)
	if c.look == nil or c.file ~= nil or reading ~= nil or (c.file_tries or 0) >= 6 then return end
	local ok, x, y, z = WorldNav.player_coords()
	if not ok then return end
	reading, c.file_tries = c, (c.file_tries or 0) + 1
	casting:spawn_async({ model = c.model, x = x + 3, y = y + 3, z = z + 28, heading = 0, search_radius = 6, snap_ground = false,
		timeout_ms = 9000, behavior = "none", tag = "file", async_candidates = people_near }, function(ped, err)
		reading = nil
		if ped == nil then
			log("нет досье на " .. c.model .. ": " .. tostring(err))
			return
		end
		if not Disguise.has(ped, "tops") or not (Disguise.has(ped, "pants") or Disguise.has(ped, "shorts")) then
			casting:delete(ped) -- одет так, что его видно: попроси другого
			return
		end
		local face = {}
		local skin = Disguise.tone(ped)
		if skin == nil and c.file_tries < 6 then
			casting:delete(ped) -- цвет лица, который никто пока не описал словами: попроси другого
			return
		end
		for _, w in ipairs(Disguise.head(ped)) do table.insert(face, w) end
		if not Disguise.has(ped, "hair") and not Disguise.has(ped, "hats") then table.insert(face, 1, "лысый или гладко выбритая голова") end
		if #face == 0 then face = { "короткие волосы, очков нет" } end
		local words = Disguise.describe(ped)
		c.file = { coll = Disguise.hold(ped), skin = skin, face = table.concat(face, ", "), wore = table.concat(words, ", ") }
		leave_when_read(ped, c.file.coll)
	end)
end
-- Одевает цель так, как сказано в досье, как только больше никто не переодевается.
local function wear_file(d)
	if d.look == nil or Disguise.busy() then return end
	local l = d.look
	d.look = nil
	if l.file ~= nil and l.file.coll ~= nil and exists(l.ped) then
		local coll = l.file.coll
		l.file.coll = nil
		Disguise.wear(l.ped, coll)
	end
end
function drop_file(c)
	if c ~= nil and c.file ~= nil then
		if c.file.coll ~= nil then Disguise.release(c.file.coll) end
		c.file, c.file_tries = nil, 0
	end
end

-- Сюжетные персонажи появляются в чём игра их оставила в последний раз (или в пустоте), поэтому они остаются без дела, пока
-- не оденутся: тёмная одежда банды грабителей, на своём теле, без маски; и то же с маской, оставленной
-- для машины. Мужчины одеваются из мужчин, женщины — из женщин.
-- В чём каждый из них, чтобы все не явились в одном и том же. Мужчины, потом женщины.
Raid.WARDROBE = require("dirty_work_story").WARDROBE
Raid.FITS = { { "СМЕШАННЫЙ" }, { "МОЙ КАК У ТЕБЯ" }, { "ХУДИ, КАРГО", "ie_armcr_m_00", "ie_cflee_f_00" }, { "ХУДИ, ДЖИНСЫ", "ie_dtft_m_00", "ie_dtft_f_00" }, { "КУРТКА, БРЮКИ", "ie_smgrb_m_00", "ie_smgrb_f_00" },
	{ "ФУТБОЛКА, ДЖИНСЫ", "ie_cflee_m_00", "ie_snach_f_00" }, { "ФУТБОЛКА, КАРГО", "g_m_m_finalchapter_00", "g_f_m_fap_02" }, { "РУБАШКА, БРЮКИ", "ie_trapf_m_00", "ie_duist_f_00" } }
Raid.worn = {} -- в чём остальные уже одеты
-- Чью одежду они получают: модель, или «ты».
function Raid.fit_for(man)
	local fit = Raid.FITS[choice.fit] or Raid.FITS[1]
	if fit[2] ~= nil then return fit[if man then 2 else 3] end
	local like = nil
	if choice.fit == 2 then
		if (N("PED::IS_PED_MALE", "h->b", me()) == true) == man then return "you" end
		like = {} -- подобрали для другого: самое близкое что есть
		for _, w in ipairs({ "hoodies", "jackets", "tshirts", "shirts", "jeans", "cargo", "chinos", "pants", "boots", "sneakers" }) do if Disguise.has(me(), w) then table.insert(like, w) end end
	end
	local best, most = nil, -1e9
	for model, wears in pairs(Raid.WARDROBE[if man then 1 else 2]) do
		local score = math.random() - (Raid.worn[model] or 0) * 3
		if like ~= nil then
			score = math.random() * 0.4
			for _, w in ipairs(like) do if table.find(string.split(wears, " "), w) then score += 1 end end
		end
		if score > most then best, most = model, score end
	end
	Raid.worn[best] = (Raid.worn[best] or 0) + 1
	return best
end
local function dress_partner(d)
	if d.partner == nil or d.suited or d.suiting or Disguise.busy() or not exists(d.partner) then return end
	local x, y, z = coords(d.partner)
	if x == nil then return end
	d.suit_tries = (d.suit_tries or 0) + 1
	if d.suit_tries > 40 then
		d.suited = true
		N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", d.partner, true)
		return
	end
	d.suiting = true
	local partner = d.partner
	local man = N("PED::IS_PED_MALE", "h->b", partner) == true
	local mask = MASKS[choice.mask][if man then 2 else 3]
	-- нужны два человека вне зоны видимости: один для маски, один для одежды
	local for_mask = not exists(d.mask_ped)
	if d.fit == nil or d.suit_tries % 6 == 0 then d.fit = Raid.fit_for(man) end -- если тот не идёт, меняют на другой
	if not for_mask and d.fit == "you" then
		local function done(ok)
			d.suited, d.suiting = ok, nil
			if ok then N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", partner, true) end
			log("напарник " .. tostring(d.partner_name) .. " одет как ты: " .. tostring(ok))
		end
		local bare, masked, after = Disguise.two_looks(partner, me(), d.mask_ped, mask[2], true)
		d.suiting = nil
		if bare ~= nil then
			if d.mask_look ~= nil then Disguise.release(d.mask_look) end
			if d.after_look ~= nil then Disguise.release(d.after_look) end
			d.mask_look, d.after_look = masked, after
			d.suiting = Disguise.wear(partner, bare, done) or nil
		end
		if d.suiting then
			leave_when_read(d.mask_ped, masked, after)
			d.mask_ped = nil
		else
			d.fit = nil
		end
		return
	end
	casting:spawn_async({ model = if for_mask then mask[1] else d.fit, x = x - 3, y = y - 3, z = z + 28, heading = 0,
		search_radius = 6, snap_ground = false, timeout_ms = 9000, behavior = "none", tag = "suit", async_candidates = people_near }, function(ped, err)
		d.suiting = nil
		if ped == nil then
			log("одежды пока нет: " .. tostring(err))
			return
		end
		if for_mask then
			if exists(partner) and d.partner == partner and Disguise.has(ped, mask[2]) then d.mask_ped = ped else casting:delete(ped) end
			return
		end
		if exists(partner) and d.partner == partner and exists(d.mask_ped) and not Disguise.busy() then
			local function done(ok)
				d.suited, d.suiting = ok, nil
				if ok then N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", partner, true) end
				log("одежда " .. tostring(d.partner_name) .. ": " .. tostring(ok))
			end
			local bare, masked, after = Disguise.two_looks(partner, ped, d.mask_ped, mask[2], true)
			if bare ~= nil then
				if d.mask_look ~= nil then Disguise.release(d.mask_look) end
				d.mask_look = masked
				if d.after_look ~= nil then Disguise.release(d.after_look) end
				d.after_look = after
				d.suiting = Disguise.wear(partner, bare, done) or nil
			end
			if d.suiting then
				leave_when_read(ped, masked, after)
				leave_when_read(d.mask_ped, masked, after)
				d.mask_ped = nil
				return
			end
		end
		casting:delete(ped)
	end)
end

-- Напарник -----------------------------------------------------------------------------------------------------
Raid.faces = {} -- ped = { look, t }: маски, которые ещё снять
function Raid.face(d, p)
	local look = d.after_look
	d.after_look = nil
	if look == nil then return end
	if d.masked and p ~= nil and exists(p) and not dead(p) then Raid.faces[p] = { look = look, t = 0, wait = 0 } else Disguise.release(look) end
end
function Raid.unmask(dt)
	for p, f in pairs(Raid.faces) do
		f.t += dt
		f.wait -= dt
		if f.wait <= 0 then
			f.wait = 0.4
			if not exists(p) or dead(p) or f.t > 1500 then
				Disguise.release(f.look)
				Raid.faces[p] = nil
			elseif N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) == true then
				f.rode, f.foot = true, 0
			else
				f.foot = (f.foot or 0) + 0.4
				-- вышел из машины; или весь путь пешком и прощается
				local bye = Hired.with() ~= p or Hired.planned()
				if ((f.rode and f.foot > 1.2) or (bye and f.foot > 2.5)) and not Disguise.busy() then
					Raid.faces[p] = nil
					Disguise.wear(p, f.look, function(ok) log("маска снята: " .. tostring(ok)) end)
				end
			end
		end
	end
end
local function partner_leave(d)
	local p = d.partner
	if p ~= nil then Talk.unhush(p) end
	Raid.face(d, p)
	d.partner = nil
	if d.mask_look ~= nil then Disguise.release(d.mask_look) end
	d.mask_look = nil
	if d.mask_ped ~= nil then casting:delete(d.mask_ped) d.mask_ped = nil end
	if exists(p) then N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", p, true) end
	if exists(p) and not dead(p) then
		N("PED::REMOVE_PED_FROM_GROUP", "h->", p)
		N("PED::REMOVE_PED_DEFENSIVE_AREA", "h,b->", p, false)
		if d.low then N("TASK::TASK_SET_CROUCH_MOVEMENT", "h,i32,b->", p, 0, false) d.low = nil end
		N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, false)
	end
end
local function partner_join(d)
	local player, p = me(), d.partner
	local g = N("PED::GET_PED_GROUP_INDEX", "h->h", player)
	if not valid(g) then
		g = N("PED::CREATE_GROUP", "i32->h", 0)
		if valid(g) then N("PED::SET_PED_AS_GROUP_LEADER", "h,h,b->", player, g, true) end
	end
	if not valid(g) then return false end
	NpcDirector.clear_tasks(p)
	N("PED::SET_PED_AS_GROUP_MEMBER", "h,h->", p, g)
	N("PED::SET_PED_CAN_TELEPORT_TO_GROUP_LEADER", "h,h,b->", p, g, true)
	N("PED::SET_GROUP_SEPARATION_RANGE", "h,f32->", g, 300)
	N("PED::SET_GROUP_FORMATION_SPACING", "h,f32,f32,f32->", g, 1.4, -1.0, -1.0) -- вплотную друг к другу
	d.low, d.gun_out = nil, nil
	return true
end
-- Напарник в бою. Его никогда не начинает: он ждёт твоего первого выстрела (на удар позже, если ты был незамечен, дольше, если
-- ты только что подошёл и открыл огонь), или кого-то, стреляющего в вас двоих. Потом он берёт того, кто ближе всего к
-- тому, куда ты стреляешь. Один приказ за раз: один и тот же приказ по кругу заставлял его начинать заново каждый раз.
-- Валин, но ещё не мёртв: никому не нужен, и нет причины продолжать целиться в него.
function Raid.out(ped)
	return not exists(ped) or dead(ped) or N("PED::_IS_PED_DYING", "h->b", ped) == true or N("PED::IS_PED_INCAPACITATED", "h->b", ped) == true
end
function Raid.ours(ped)
	local d = if job:is_running() then job:context().data else nil
	return (d ~= nil and d.partner ~= nil and ped == d.partner) or Raid.Crew.ours(ped)
end
-- Кто прямо сейчас дерётся с тобой или твоим напарником, есть задание или нет: полиция, банда, кто угодно.
function Raid.foes(d, player, clock)
	if clock < (d.foe_next or 0) then return d.foes end
	d.foe_next = clock + 700
	local list, x, y, z = {}, coords(player)
	if x ~= nil then
		for _, ped in ipairs(Disguise.near(x, y, z, 80, 1, 60)) do
			if ped ~= player and ped ~= d.partner and not Raid.ours(ped) and not Raid.out(ped)
				and (N("PED::IS_PED_IN_COMBAT", "h,h->b", ped, player) == true or N("PED::IS_PED_IN_COMBAT", "h,h->b", ped, d.partner) == true) then
				table.insert(list, ped)
			end
		end
	end
	d.foes = list
	return list
end
-- Умные стреляют лучше и используют укрытия, сильные держат больше пуль.
function Raid.shape(d, ped)
	local w = d.person or { smart = 60, strong = 60, aim = 60 }
	N("PED::SET_PED_ACCURACY", "h,i32->", ped, Raid.Traces.aim(w.aim, w.smart))
	N("PED::SET_PED_COMBAT_ABILITY", "h,i32->", ped, if w.smart >= 55 then 2 elseif w.smart >= 30 then 1 else 0)
	N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 0, w.smart >= 40)
	local most = math.floor(250 + w.strong * 2.3)
	N("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, 209, true) -- один счастливый выстрел в голову — не конец
	Raid.Wounds.tough[ped] = most
	N("ENTITY::SET_ENTITY_MAX_HEALTH", "h,i32->", ped, most)
	N("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64->", ped, most, "0x0", "0x0")
end
-- Сильно ранен: одни продолжают, другим хватило, и они убегают.
function Raid.nerve(d, p, share)
	if d.nerved or d.loose or share > 0.45 or d.person == nil then return false end
	d.nerved = true
	if math.random() * 100 < d.person.will + 25 then return false end
	log(d.partner_name .. " lost their nerve")
	notify(d.partner_name .. " Сбежал", "Потеряли нервы и убежали. Воля " .. d.person.will .. "%.")
	if d.mask_look ~= nil then Disguise.release(d.mask_look) end
	if d.mask_ped ~= nil then casting:delete(d.mask_ped) end
	d.mask_look, d.mask_ped, d.masked = nil, nil, true
	Talk.unhush(p)
	cast:untrack(p)
	Raid.Crew.untrack(p)
	N("PED::REMOVE_PED_FROM_GROUP", "h->", p)
	NpcDirector.clear_tasks(p)
	NpcDirector.set_flee_from_player(p, (d.foes or {})[1])
	local b = buffer.create(16)
	buffer.writestring(b, 0, p)
	N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", b)
	if d.hired ~= nil then Hired.walks(d.hired, notify) end
	d.partner, d.partner_down = nil, true
	return true
end
local function partner_step(d, dt)
	if d.partner == nil or d.partner_down then return end
	local p, player, clock = d.partner, me(), (d.p_clock or 0) + dt
	d.p_clock = clock
	Talk.hush(p, dt / 1000, d.hired == nil)
	if N("PED::IS_PED_SHOOTING", "h->b", p) == true then
		d.p_shot = clock
		d.fire = (d.fire or 0) + dt / 1000
		if not d.partner_shot then
			d.partner_shot = true
			log(d.partner_name .. " opened fire")
			Talk.shout("open", d.partner_name)
		end
	end
	if N("PED::IS_PED_SHOOTING", "h->b", player) == true then
		if not d.first_shot then
			d.first_shot = true
			local quick = (d.person or { smart = 60 }).smart or 60
			d.p_go = math.min(d.p_go or 1e9, clock + 520 - quick * 4.2 + math.random(0, 200)) -- сообразительные берутся сразу
		end
		d.focus_at = clock
		local a = aimed_at()
		if a ~= nil and (a == p or Raid.ours(a)) then a = nil end
		if a ~= nil and not Raid.out(a) then d.focus = a end
		local x, y
		if a ~= nil then x, y = coords(a) end
		if x == nil then
			local b = buffer.create(16)
			if N("WEAPON::GET_PED_LAST_WEAPON_IMPACT_COORD", "h,buf->b", player, b) == true then x, y = buffer.readf32(b, 0), buffer.readf32(b, 4) end
		end
		if x ~= nil then d.focus_x, d.focus_y = x, y end
	end
	d.partner_wait = (d.partner_wait or 0) - dt
	if d.partner_wait > 0 then return end
	d.partner_wait = 250
	if not exists(p) or dead(p) then
		d.partner_down = true
		Talk.unhush(p)
		if d.loose then return end -- тот кто едет с тобой домой, опекается в другом месте
		cast:untrack(p)
		Raid.Crew.untrack(p)
		Raid.Wounds.keep(p)
		Raid.Traces.fell(p, d.partner_name)
		notify("Напарник повержен", d.partner_name .. " не выжил. Обыщи труп раньше, чем приедет полиция.")
		Raid.fallen(d)
		return
	end
	-- попал: они отвечают сразу
	local health = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", p)
	if type(health) == "number" then
		if d.p_health ~= nil and health < d.p_health - 4 and (d.alarm or d.first_shot or #(d.foes or {}) > 0) then
			d.p_go = math.min(d.p_go or 1e9, clock + 250)
			Talk.shout("hit", d.partner_name)
			if Raid.nerve(d, p, health / (Raid.Wounds.tough[p] or 260)) then return end
		end
		d.p_health = health
	end
	-- никогда не на тебя, что бы в него только что ни попало
	if N("PED::IS_PED_IN_COMBAT", "h,h->b", p, player) == true then
		log(d.partner_name .. " чуть было не развернулся на тебя: остановлено")
		NpcDirector.clear_tasks(p, true)
		N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true)
		d.partner_on, d.p_order = nil, nil
	end
	if d.alarm then
		if not d.p_told then
			d.p_told = true
			if not d.first_shot then Talk.shout("seen", d.partner_name) end
		end
		if d.p_go == nil or d.p_go > clock then
			for _, m in ipairs(d.crew) do
				if not m.down and N("PED::IS_PED_SHOOTING", "h->b", m.ped) == true then d.p_go = math.min(d.p_go or 1e9, clock + 350) break end
			end
			d.p_go = d.p_go or clock + (if d.first_shot then 250 else 3500) -- заметили, и ещё никто не открыл огонь
		end
	end
	-- обстрел — этого им достаточно
	local foes = Raid.foes(d, player, clock)
	if #foes > 0 then
		local mine = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", player)
		local hurt = type(mine) == "number" and d.my_health ~= nil and mine < d.my_health - 2
		d.my_health = mine
		if d.p_go == nil or d.p_go > clock + 300 then
			for _, ped in ipairs(foes) do
				hurt = hurt or N("PED::IS_PED_SHOOTING", "h->b", ped) == true
			end
			if hurt then
				d.p_go = clock + 200
				log(d.partner_name .. ": under fire, fighting back")
			end
		end
	else
		d.my_health = nil
	end
	if d.p_go == nil or clock < d.p_go then return end
	local x, y, z = coords(p)
	if x == nil then return end
	local aim = d.focus_x ~= nil and d.focus_at ~= nil and clock - d.focus_at < 9000
	local best, least = nil, 1e9
	local function weigh(ped)
		local mx, my, mz = coords(ped)
		if mx == nil then return end
		local far = WorldNav.dist3d(x, y, z, mx, my, mz)
		if far > 95 then return end
		local hx, hy = coords(player)
		local from_you = if hx ~= nil then WorldNav.dist2d(mx, my, hx, hy) else far
		if from_you > 85 then return end -- не твоя драка
		local score = far + math.max(0, from_you - 40) + (if aim then WorldNav.dist2d(mx, my, d.focus_x, d.focus_y) * 1.2 else 0) - (if ped == d.partner_on then 6 else 0)
		-- тот, кого они могут достать, лучше того, кто за домом; а тот, кто стреляет в тебя, идёт первым
		if N("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,i32->b", p, ped, 17) == true then d.p_sees = ped else score += 45 end
		if N("PED::IS_PED_SHOOTING", "h->b", ped) == true then score -= 14 end
		if score < least then best, least = ped, score end
	end
	for _, m in ipairs(d.crew) do
		if not m.down and not m.yield and not m.ran and m.role ~= "mark" and not Raid.out(m.ped) then weigh(m.ped) end
	end
	for _, ped in ipairs(foes) do
		if not Raid.out(ped) then weigh(ped) end
	end
	-- другой, в которого ты стреляешь: полиция, другая банда
	if aim and d.focus ~= nil and not Raid.out(d.focus) and d.focus ~= player and N("ENTITY::IS_ENTITY_A_PED", "h->b", d.focus) == true then
		local known = false
		for _, m in ipairs(d.crew) do known = known or m.ped == d.focus end
		if not known then weigh(d.focus) end
	end
	if best ~= nil then
		d.p_idle = nil
		-- вместе или никак: слишком далеко от тебя, и они возвращаются, прежде чем делать что-то ещё
		local you_x, you_y = coords(player)
		local apart = if you_x ~= nil then WorldNav.dist2d(x, y, you_x, you_y) else 0
		if d.partner_free and N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) ~= true then
			local bx, by = coords(best)
			local danger = bx ~= nil and WorldNav.dist2d(x, y, bx, by) < 9
			if d.p_back == nil and apart > 22 and not danger then
				d.p_back, d.p_back_at = clock, nil
				log(d.partner_name .. string.format(" is %.0f m off: back to you", apart))
			end
			if d.p_back ~= nil then
				if apart < 9 or danger or clock - d.p_back > 9000 then
					d.p_back, d.partner_on, d.p_order = nil, nil, nil
				else
					if d.p_back_at == nil or clock - d.p_back_at > 2500 then
						d.p_back_at = clock
						N("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", p, player, -1, 4.0, 3.0)
					end
					return
				end
			end
		end
		-- чистый выстрел: держись на месте и используй его. Нет выстрела: иди найди его. И не лазай по сторонам в перестрелке
		local quick = (d.person or { smart = 60 }).smart or 60
		local sees = N("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,i32->b", p, best, 17) == true
		d.p_blind = if sees then 0 else (d.p_blind or 0) + 250
		local way = if sees or d.p_blind < 1500 or apart > 12 then 1 else 2
		if N("PED::IS_PED_CLIMBING", "h->b", p) == true then d.p_climbed = clock end
		if d.p_climbed ~= nil and clock - d.p_climbed < 6000 then way = 1 end
		if way ~= d.p_way and d.partner_free then
			d.p_way = way
			N("PED::SET_PED_COMBAT_MOVEMENT", "h,i32->", p, way)
		end
		-- ты вошёл в их линию огня: они держат его
		local ax, ay = coords(best)
		local hx, hy = coords(player)
		if ax ~= nil and hx ~= nil then
			local lx, ly = ax - x, ay - y
			local long = math.max(0.5, math.sqrt(lx * lx + ly * ly))
			local along, off = ((hx - x) * lx + (hy - y) * ly) / long, math.abs((hx - x) * ly - (hy - y) * lx) / long
			local hold = along > 0 and along < long and off < 0.9
			if hold ~= (d.p_hold == true) then
				d.p_hold = hold
				N("PED::SET_PED_SHOOT_RATE", "h,i32->", p, if hold then 1 else 600 + quick * 4)
			end
		end
		if not d.partner_free then
			-- кто-то в твоей группе просто следует; отпусти их, чтобы они дрались
			d.partner_free = true
			if d.low then Raid.stoop(d, false) end -- выстрелы: каждый находит свою стойку
			d.low = nil
			N("PED::REMOVE_PED_FROM_GROUP", "h->", p)
			-- их земля там, где ты: она движется вместе с тобой
			N("PED::_SET_PED_DEFENSIVE_SPHERE_ATTACHED_TO_ENTITY", "h,h,v3,f32,b,b->", p, player, 0, 0, 0, 14.0, false, false)
			-- всё ещё глух ко всему, кроме приказов: твоя потерянная пуля не должна заставить их развернуться на тебя
			N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true)
			N("PED::SET_PED_COMBAT_MOVEMENT", "h,i32->", p, 2)
			N("PED::SET_PED_COMBAT_ABILITY", "h,i32->", p, 2)
			N("PED::SET_PED_SHOOT_RATE", "h,i32->", p, 600 + quick * 4)
			N("PED::SET_PED_COMBAT_RANGE", "h,i32->", p, 2)
			N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", p, 0, quick >= 35) -- укрываются
			d.p_way = 2
			N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", p, 46, true) -- стоит и дерётся
			N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", p, 5, true)
			N("PED::SET_PED_FLEE_ATTRIBUTES", "h,i32,b->", p, 0, false)
		end
		local old = d.partner_on
		local gone = old == nil or Raid.out(old)
		local since = clock - (d.p_order or -1e9)
		local stuck = since > 6000 and clock - (d.p_shot or -1e9) > 5000
		if gone or (best ~= old and since > 2500) or stuck then
			if gone and old ~= nil and d.p_shot ~= nil and clock - d.p_shot < 1500 then Talk.shout("kill", d.partner_name) end
			d.partner_on, d.p_order = best, clock
			local gun = GUNS[choice.gun][2]
			if current_weapon(p) ~= gun then N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", p, gun, true, 0, false, false) end
			NpcDirector.set_combat_target(p, best)
		elseif since > 500 and clock - (d.p_shot or -1e9) > 1500 - quick * 9 and clock > (d.p_burst or 0) and not d.p_hold then
			-- ствол поднят и не стреляет: скажи им, пока есть чистый выстрел и ты не мешаешь
			d.p_burst = clock + 2100 - quick * 9
			local tx, ty, tz = coords(best)
			local px, py = coords(player)
			if tx ~= nil and px ~= nil and N("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,i32->b", p, best, 17) == true then
				local lx, ly = tx - x, ty - y
				local long = math.max(0.5, math.sqrt(lx * lx + ly * ly))
				local along = ((px - x) * lx + (py - y) * ly) / long
				local off = math.abs((px - x) * ly - (py - y) * lx) / long
				if along < 0 or along > long or off > 1.4 then
					N("TASK::_TASK_FORCE_SHOOT_AT_COORD_WHILE_AIMING", "h,v3,i32,u32,b->", p, tx, ty, tz + 0.35, 1500, 0, true)
					if not d.p_told_off then
						d.p_told_off = true
						log(d.partner_name .. " wasn't firing: told to")
					end
				end
			end
		end
	elseif d.partner_free then
		d.p_idle = (d.p_idle or 0) + 350
		if d.p_idle > 2500 then
			d.partner_free, d.partner_on, d.p_order, d.p_idle, d.p_go, d.p_burst, d.p_back = nil, nil, nil, nil, nil, nil, nil
			N("PED::REMOVE_PED_DEFENSIVE_AREA", "h,b->", p, false)
			if not d.alarm then d.first_shot = nil end -- снова тихо: опять ждёт тебя
			N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true)
			partner_join(d)
		end
	end
end
-- Без маски, когда вы встречаетесь; маска надевается, когда они садятся в машину (или, пешком, когда вы почти там).
local function partner_mask(d, near)
	dress_partner(d)
	if d.masked or not d.suited or d.partner == nil or d.partner_down or Disguise.busy() or not exists(d.partner) then return end
	if near or N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", d.partner, false, false, false) == true then
local look = d.mask_look
		d.mask_look = nil
		d.masked = true
		if look ~= nil then Disguise.wear(d.partner, look, function(ok) log("маска напарника: " .. tostring(ok)) end) end
	end
end

-- Убийство: собственное двухлюдное ножное убийство из-за спины игры, один клип для нападающего и один для жертвы,
-- запущенные вместе. Он умирает, касаясь земли.
local STAB_DICT = "gameplay@melee@blade@chr_base_female@vs_chr_base@noncombat"
local STAB_ATT, STAB_VIC = "takedown_rear_d2_v1_ko_att", "takedown_rear_d2_v1_ko_vic"
local KNIFE = 0x4969611C
local function stab_start(d, m)
	if m.part ~= nil then Raid.stop(m, NpcDirector.clear_tasks) end
	local player = me()
	local x, y = coords(m.ped)
	local px, py = coords(player)
	if x == nil or px == nil then return end
	d.stab = { m = m, t = 0, before = current_weapon(player), heading = math.atan2(y - py, x - px) - math.pi / 2 }
	N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
	NpcDirector.clear_tasks(m.ped)
	N("TASK::TASK_STAND_STILL", "h,i32->", m.ped, 6000)
	pcall(vise.anim.request_dict, STAB_DICT)
	if N("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", player, KNIFE, 0, false) ~= true then
		N("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32->i32", player, KNIFE, 1)
	end
end
-- Сбоку: рядом с ними, лицом к ним; они продолжают смотреть туда, куда смотрели.
function Raid.stab_side(s, player, x, y, px, py, pz)
	local h = N("ENTITY::GET_ENTITY_HEADING", "h->f32", s.m.ped) or 0
	local lx, ly = -math.cos(h), -math.sin(h) -- их лево
	local side = (px - x) * lx + (py - y) * ly
	local ahead = -(px - x) * math.sin(h) + (py - y) * math.cos(h)
	local far = math.max(0.3, math.sqrt((px - x) ^ 2 + (py - y) ^ 2))
	local how = nil
	if math.abs(side) > far * 0.8 then how = if side > 0 then "left" else "right" -- там ты уже стоишь
	elseif ahead < 0 and math.random() < 0.6 then
		how = if s.m.ped ~= nil and Raid.last_stab ~= "left" and math.random() < 0.6 then "left" else "right"
		if how == Raid.last_stab then how = nil end
	end
	if how == nil then Raid.last_stab = "rear" return false end
	local sign = if how == "left" then 1 else -1
	local tx, ty = x + lx * sign * 1.05, y + ly * sign * 1.05
	if Pickup.between(x, y, pz + 0.2, tx + lx * sign * 0.35, ty + ly * sign * 0.35, pz + 0.2, player, 17) then Raid.last_stab = "rear" return false end -- там стена
	Raid.last_stab = how
	N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", player, tx, ty, pz, false, false, true, 0)
	N("ENTITY::SET_ENTITY_HEADING", "h,f32->", player, math.atan2(y - ty, x - tx) - math.pi / 2)
	pcall(vise.anim.play, player, STAB_DICT, "takedown_" .. how .. "_d2_v1_ko_att", { rate = 1, blend_in = 0.2, blend_out = 0.25, auto_request = true })
	pcall(vise.anim.play, s.m.ped, STAB_DICT, "takedown_" .. how .. "_d2_v1_ko_vic", { rate = 1, blend_in = 0.1, blend_out = 0.2, hold_last_frame = true, auto_request = true })
	log("нож со спины: " .. how)
	return true
end
local function stab_play(s, player)
	local x, y = coords(s.m.ped)
	local px, py, pz = coords(player)
	if x == nil or px == nil then return end
	if Raid.stab_side(s, player, x, y, px, py, pz) then return end
	local gap = math.sqrt((x - px) ^ 2 + (y - py) ^ 2)
	if gap > 0.1 then -- прямо за ним, на линии между двумя
		N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", player, x - (x - px) / gap * 1.1, y - (y - py) / gap * 1.1, pz, false, false, true, 0)
	end
	N("ENTITY::SET_ENTITY_HEADING", "h,f32->", player, s.heading)
	N("ENTITY::SET_ENTITY_HEADING", "h,f32->", s.m.ped, s.heading)
	pcall(vise.anim.play, player, STAB_DICT, STAB_ATT, { rate = 1, blend_in = 0.15, blend_out = 0.25, auto_request = true })
	pcall(vise.anim.play, s.m.ped, STAB_DICT, STAB_VIC, { rate = 1, blend_in = 0.1, blend_out = 0.2, hold_last_frame = true, auto_request = true })
end
local function stab_step(d, dt)
	local s = d.stab
	if s == nil then return end
	s.t += dt / 1000
	local player = me()
	if s.going == nil then
		local held = current_weapon(player) == KNIFE
		if not held then N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", player, KNIFE, true, 0, false, false) end
		local ok, loaded = pcall(vise.anim.has_dict_loaded, STAB_DICT)
		if (held and ok and loaded == true) or s.t > 1.5 then
			s.going = s.t
			stab_play(s, player)
		end
		return
	end
	local clock = s.t - s.going
	if clock > 2.2 and not s.killed then
		s.killed = true
		if exists(s.m.ped) and not dead(s.m.ped) then N("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64->", s.m.ped, 0, "0x0", "0x0") end
	end
	if clock > 2.9 then
		if s.before ~= nil and s.before ~= KNIFE then
			N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", player, s.before, false, 0, false, false)
		end
		d.stab = nil
	end
end

local function rate(d, c)
	local extra = math.max(0, d.kills - c.targets)
	if d.stars >= 2 or d.kills > c.targets + c.guards then return 4 end
	if not d.alarm and d.stars == 0 and extra == 0 then return 1 end
	if (not d.alarm and d.stars <= 1) or (d.stars == 0 and extra == 0) then return 2 end
	return 3
end
-- Наёмник уходит с тем, что он знает. Но не всегда.
-- Каждый, кто выжил, учит что-то с задания, которое удалось: чем больше он сделал, тем больше это.
function Raid.worth_of(o, d)
	local work, fire = 1, o.fire or 0
	if fire > 0.2 then work += 1 end
	if fire > 5 then work += 1 end
	if not d.alarm and (d.stars or 0) == 0 then work += 1 end -- никто никогда не знал
	if o.ran then work = 0 end
	return math.min(4, work), fire > 0.2
end
function Raid.graduate(d)
	if d.taught or current == nil or current.kind == "sell" then return end
	d.taught = true
	local lines = {}
	local function teach(o)
		if o.partner == nil or o.partner_down or not exists(o.partner) or dead(o.partner) then return end
		local work, fought = Raid.worth_of(o, d)
		local got = Hired.learn(o.partner_name, work, fought)
		log(string.format("%s сделал %d/4: %s", o.partner_name, work, got))
		if got ~= "" then table.insert(lines, o.partner_name .. ": " .. got) end
	end
	teach(d)
	for _, m in ipairs(Raid.Crew.mates) do teach(m) end
	if #lines > 0 then notify("Твоя банда улучшилась", table.concat(lines, ". ") .. ".") end
end
-- Один из твоих мёртв. Друзья выкарабкиваются, со временем.
function Raid.bury(name, o)
	if Hired.out[name] ~= nil then return end
	local got = ""
	if o ~= nil and job:is_running() then
		local work, fought = Raid.worth_of(o, job:context().data)
		if Hired.friends[name] ~= nil then got = Hired.learn(name, work, fought, true) end
	end
	local days = Hired.lost(name)
	if Raid.Wounds.mercied == name then
		Raid.Wounds.mercied = nil
		if days ~= nil then -- друг: этот номер не берут надолго
			Hired.out[name] = day + 14
			Hired.save_crew()
			for i, p in ipairs(PARTNERS) do if p[1] == name then choice.mates[i] = nil if choice.who == i then choice.who = 1 end end end
		end
		log(name .. " is gone")
		return
	end
	log(name .. (if days ~= nil then " is out for " .. days .. " days" else " is gone for good"))
	if days ~= nil then
		notify(name .. " В плохой форме", "Едва добрался до врача. Выбыл на " .. days .. " дней." .. (if got ~= "" then " Извлек урок: " .. got .. "." else ""))
		for i, p in ipairs(PARTNERS) do if p[1] == name then choice.mates[i] = nil if choice.who == i then choice.who = 1 end end end
	end
end
local function loose_end(d)
	Raid.graduate(d)
	local p = d.partner
	if p == nil or d.partner_down or not exists(p) or dead(p) then return end
	if d.partner_free then partner_join(d) end
	Raid.face(d, p)
	if d.mask_look ~= nil then Disguise.release(d.mask_look) end
	if d.mask_ped ~= nil then casting:delete(d.mask_ped) end
	d.mask_look, d.mask_ped, d.partner = nil, nil, nil
	cast:untrack(p)
	Talk.unhush(p)
	Hired.after(p, d.hired or { name = d.partner_name, friend = true, risk = 0 }, notify, Raid.blips)
end
-- Изредка кому-то хочется всего. Место чистое, всё в мешках, и ствол поворачивается к тебе:
-- они просят всю долю, или не просят вообще. Никогда раньше твоего шестого задания, и не дважды в пределах десяти.
Raid.GREED = require("dirty_work_story").GREED
function Raid.said(name, list, mine)
	Raid.Say.say(if mine then Talk.me else name, pick(Raid.GREED[list]))
end
Raid.AIM = { "gameplay@ai_combat@amb_m@shortarm@aggro@standing@aim@stance_lw", "gameplay@ai_combat@amb_m@longarm@base@standing@aim@stance_lw" }
-- Цель внизу, но всё ли кончено? Правда, пока ещё кто-то стреляет в тебя, или охрана ещё не знает.
function Raid.still_hot(d, c, px, py)
	local left = 0
	for _, m in ipairs(d.crew) do
		if not m.down and not m.yield and not m.ran and not m.gone and exists(m.ped) then
			local x, y = coords(m.ped)
			if x ~= nil and WorldNav.dist2d(x, y, px, py) < 140 then left += 1 end
		end
	end
	if not d.alarm then -- никто не заметил: ушли прежде чем заметили
		if left == 0 then return false end
		if not d.sneak then
			d.sneak = true
			objective("Никто не заметил. **Убирайся оттуда** раньше, чем они.")
		end
		return WorldNav.dist2d(px, py, d.x or px, d.y or py) < 45
	end
	if not d.mop then
		d.mop = 0
		-- некоторые держались только потому, что им платили
		local fled = 0
		for _, m in ipairs(d.crew) do
			if not m.down and not m.ran and not m.yield and exists(m.ped) and math.random() < 0.35 then
				m.ran, m.run_t, m.fighting = true, 0, false
				NpcDirector.set_flee_from_player(m.ped)
				fled += 1
			end
		end
		left -= fled
		if left > 0 then
			objective("**" .. c.who .. "** повержен. Доксибай остальных или уходи.")
		end
	end
	panel({ "Враги", tostring(left) })
	for _, m in ipairs(d.crew) do
		if not m.down and not m.ran and not m.yield and d.clock > (m.again or 0) and exists(m.ped) and N("PED::IS_PED_IN_COMBAT", "h,h->b", m.ped, me()) ~= true then
			m.again = d.clock + 4
			attack(m)
		end
	end
	d.mop = if left > 0 then 0 else d.mop + 0.2
	if left > 0 then return WorldNav.dist2d(px, py, d.x or px, d.y or py) < 170 end
	if d.mop >= 2.5 and not d.told_clear then
		d.told_clear = true
		notify("Зона чиста", "Никого не осталось.")
	end
	return d.mop < 2.5
end
function Raid.turncoat(d)
	local player = me()
	local px, py = coords(player)
	if px == nil or Raid.Wounds.busy() or Raid.Traces.busy() or N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", player, false, false, false) == true
		or (N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player) or 0) > 0 then return nil end
	for _, m in ipairs(d.crew) do if not m.down and not m.gone and not m.ran and not m.yield then return nil end end
	if Raid.hostiles(d) > 0 or #Raid.foes({ partner = d.partner or player }, player, 0) > 0 then return nil end
	local near = {}
	local function look(o)
		local p = o.partner
		if p == nil or o.partner_down or not exists(p) or dead(p) or N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) == true then return end
		local x, y = coords(p)
		if x ~= nil and WorldNav.dist2d(x, y, px, py) < 22 then table.insert(near, o) end
	end
	look(d)
	for _, m in ipairs(Raid.Crew.mates) do look(m) end
	return if #near > 0 then near else nil
end
-- Правда, пока это идёт: задание ждёт, чем всё кончится. what: "loot" или "cash".
function Raid.betrayal(d, what)
	local b = d.bet
	if b ~= nil then return not b.over end
	if d.bet_done then return false end
	local near = Raid.turncoat(d)
	if near == nil then return false end
	d.bet_done = true
	local count = stats.jobs + stats.failed
	local last = vise.storage.get("betrayed")
	if count < 6 or (type(last) == "number" and count - last < 10) then return false end
	for _, o in ipairs(near) do
		local w = o.person or { risk = 0, friend = true }
		-- друзья никогда. Наёмник: два-семь заданий из ста, чем мутнее — тем вероятнее
		if o.hired ~= nil and math.random() * 100 < 2 + (w.risk or 0) * 0.05 then
			vise.storage.set("betrayed", count)
			Raid.turn(d, o, what)
			return true
		end
	end
	return false
end
function Raid.turn(d, o, what)
	local p = o.partner
	local b = { ped = p, name = o.partner_name, will = (o.person or { will = 50 }).will or 50, hired = o.hired, what = what, step = "quiet", t = 0, ask = true, crowd = false }
	for _, a in ipairs({ d, table.unpack(Raid.Crew.mates) }) do
		if a ~= o and a.partner ~= nil and not a.partner_down and exists(a.partner) and not dead(a.partner) then b.crowd, b.ally = true, a.partner_name end
	end
	d.bet = b
	if o.hired ~= nil then Hired.lost(b.name) end -- этого больше не позовёшь
	log(b.name .. " разворачивается на тебя: " .. (if b.ask then "спрашивает сначала" else "без предупреждения"))
	if o.mask_look ~= nil then Disguise.release(o.mask_look) end
	if o.after_look ~= nil then Disguise.release(o.after_look) end
	if o.mask_ped ~= nil then casting:delete(o.mask_ped) end
	o.mask_look, o.after_look, o.mask_ped = nil, nil, nil
	o.partner, o.partner_down = nil, true
	cast:untrack(p)
	Raid.Crew.untrack(p)
	Talk.unhush(p)
	N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", p, true, true)
	N("PED::REMOVE_PED_FROM_GROUP", "h->", p)
	N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, true)
	N("PED::SET_PED_CAN_BE_INCAPACITATED", "h,b->", p, false)
end
function Raid.traitor(dt)
	local d = if job:is_running() then job:context().data else nil
	local b = if d ~= nil then d.bet else nil
	if b == nil or b.over then return end
	b.t += dt
	local player, p = me(), b.ped
	local function close(text, title)
		b.over = true
		if b.prompt ~= nil then Prompt.remove(b.prompt) end
		if b.blip ~= nil then Raid.blips:remove_blip(b.blip) end
		b.prompt, b.blip = nil, nil
		notify(title, text)
		log("предательство прошло: " .. title)
	end
	local function gun() N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", p, GUNS[choice.gun][2], true, 0, false, false) end
	local function shoot(list)
		if b.prompt ~= nil then Prompt.remove(b.prompt) b.prompt = nil end
		b.step, b.t = "war", 0
		if list ~= nil then Raid.said(b.name, list) end
		gun()
		N("PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", p, vise.joaat("HATES_PLAYER"))
		N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, false)
		NpcDirector.set_combat_target(p, player)
	end
	if not exists(p) then close("Их больше нет. Твоя доля у тебя.", "Потерял их") return end
	if dead(p) then
		Raid.Wounds.keep(p)
		Raid.Traces.fell(p, b.name)
		if b.hired == nil then Raid.bury(b.name) end
		close(if b.lost then b.name .. " не убежал далеко. Ты всё вернул." else b.name .. " хотел всё. Не получил ничего.", "Предатель повержен")
		b.lost = nil
		return
	end
	local x, y, z = coords(p)
	local px, py, pz = coords(player)
	if x == nil or px == nil then return end
	local far = WorldNav.dist3d(x, y, z, px, py, pz)
	if b.step == "quiet" then -- момент когда ничего не кажется не так
		if b.t < 2.5 then return end
		b.blip = Raid.blips:add_entity_blip(p, { color = WorldNav.COLORS.RED, scale = 0.9 })
		if not b.ask then shoot("sudden") return end
		b.step, b.t = "ask", 0
		NpcDirector.clear_tasks(p)
		gun()
		N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", p, player, 900)
		Raid.said(b.name, if b.crowd then "crowd" else "ask")
		if b.ally ~= nil then Raid.said(b.ally, "ally") end
		notify(b.name .. " Хочет всё", Keys.name("E") .. "  отдай. Или нет.")
	elseif b.step == "ask" then
		if b.t > 0.8 and not b.aimed then
			b.aimed = true
			b.prompt = Prompt.on(p, "ОТДАЙ ЭТО", 0, 0, 0.4)
		end
		b.face = (b.face or 1) - dt
		if b.face <= 0 then -- пушка и их глаза остаются на тебе
			b.face = 1.2
			gun()
			N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", p, player, 1500)
			-- ствол поднят, на тебя
			local pose = Raid.AIM[if choice.gun == 1 then 1 else 2]
			local ok, on = pcall(vise.anim.is_playing, p, pose, "idle_rh_2h_v01")
			if not (ok and on == true) then
				pcall(vise.anim.play, p, pose, "idle_rh_2h_v01", { loop = true, rate = 1, blend_in = 0.25, blend_out = 0.2, upper_body = true, secondary = true, auto_request = true })
			end
		end
		if N("PED::IS_PED_SHOOTING", "h->b", player) == true then shoot("enough") return end
		if aimed_at() == p then
			b.stare = (b.stare or 0) + dt
			if b.stare > 1.3 then
				if math.random() * 100 > b.will + 15 then -- одни слова
					if b.prompt ~= nil then Prompt.remove(b.prompt) b.prompt = nil end
					Raid.said(b.name, "fold")
					NpcDirector.clear_tasks(p)
					NpcDirector.set_flee_from_player(p, player)
					b.step, b.t = "run", 0
					return
				end
				shoot("enough")
				return
			end
		end
		if b.aimed and far < 14 and ((b.prompt ~= nil and Prompt.pressed(b.prompt)) or vise.input.just_pressed("E") or vise.input.pad_just_pressed("X")) then
			b.lost = true
			if b.prompt ~= nil then Prompt.remove(b.prompt) b.prompt = nil end
			Raid.said(b.name, "took")
			NpcDirector.clear_tasks(p)
			NpcDirector.set_flee_from_player(p, player)
			notify("Ты уступил", b.name .. " убегает с твоей долей. Останови " .. (if N("PED::IS_PED_MALE", "h->b", p) == true then "его" else "её") .. ", и она снова твоя.")
			b.step, b.t = "run", 0
		elseif b.t > 13 and not b.warned then
			b.warned = true
			Raid.said(b.name, "last")
		elseif b.t > 27 or far > 45 then -- ты угадал: у них этого не хватает
			if b.prompt ~= nil then Prompt.remove(b.prompt) b.prompt = nil end
			Raid.said(b.name, "fold")
			NpcDirector.clear_tasks(p)
			NpcDirector.set_flee_from_player(p, player)
			b.step, b.t = "run", 0
		end
	elseif b.step == "run" then
		if far > 110 or b.t > 60 then
			close(if b.lost then b.name .. " ушёл со всем." else b.name .. " дал драпу. Твоя доля в безопасности.", if b.lost then "Ограблен своим" else " одни слова")
			if b.hired == nil then
				Raid.Crew.resting[b.name] = 1500 -- не поднимет телефон ещё надолго
			elseif b.lost then -- одна в список: ты их найдёшь
				Hired.remember(b.hired)
				local s = Hired.find(b.hired.name)
				if s ~= nil then s.level = math.max(s.level, 2) end
				notify("Они в списке", b.name .. " имеет твои деньги. Дай день, потом смотри в СЛИВАЧИХ.")
			end
			local buf = buffer.create(16)
			buffer.writestring(buf, 0, p)
			N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buf)
		end
	elseif b.step == "war" then
		if b.t > 5 and not b.again then
			b.again = true
			NpcDirector.set_combat_target(p, player)
		end
		if far > 170 then close("Ты оторвался от " .. b.name .. ", со своей долей.", "Оставлен позади") end
	end
end
-- Что берёт каждый, кроме тебя, из всего. each: что каждый из банды получает сверх твоей доли напарника.
function Raid.cuts(d, each)
	local alive, taken, spare = 0, 0, 0
	local function count(o, share)
		if o.died then
			spare += share
		elseif o.partner ~= nil and not o.partner_down then
			alive += 1
			taken += share
		end
	end
	count(d, PARTNER_CUT)
	for _, m in ipairs(Raid.Crew.mates) do count(m, each) end
	return taken + spare * alive / (alive + 1), alive
end
function Raid.fallen(o) -- o: тот кто только что умер
	if o.died or not job:is_running() then return end
	local d = job:context().data
	if current == nil or current.kind == "sell" then return end
	o.died = true
	Raid.bury(o.partner_name, o)
	local share = if o == d then PARTNER_CUT elseif current.raid ~= nil then 0 else 0.1
	local _, alive = Raid.cuts(d, 0.1)
	log(string.format("%s умер: %.0f%% делить между %d", tostring(o.partner_name), share * 100, alive + 1))
	if alive == 0 or share == 0 then return end
	local up = share * 100 / (alive + 1)
	notify("Большая доля", "На одного меньше платить. Доля " .. tostring(o.partner_name) .. " делится " .. (alive + 1) .. " способами: +"
		.. (string.gsub(string.format("%.1f", up), "%.0$", "")) .. "% each.")
end
local function finish(ctx)
	local d, c = ctx.data, current
	if job:current_state() == "fight" and Raid.betrayal(d, "cash") then return end
	local n = rate(d, c)
	local amount = c.pay * RATINGS[n][2]
	local long = c.kind == "long" and d.range ~= nil and d.range < LONG_SHOT
	if long then amount *= 0.5 end
	local goal = c.goal ~= nil and GOALS[c.goal][2](d, c) == true
	if goal then amount += c.extra end
	amount *= 1 - Raid.cuts(d, 0.1)
	if d.bet ~= nil and d.bet.lost then amount = 0 end -- ушло, с кем-то кому ты верил
	loose_end(d)
	ctx:complete({ pay = round50(amount), goal = goal, kills = d.kills, rating = RATINGS[n][1], ghost = n == 1, short = long, range = d.range })
end

-- Задание ---------------------------------------------------------------------------------------------------
local function off_board(c)
	local i = if c ~= nil then table.find(board, c) else nil
	if i ~= nil then table.remove(board, i) end
	drop_file(c)
end
job = MissionFlow.new("dirty_work", {
	on_complete = function(summary)
		local c = current
		current = nil
		local before = rank()
		if summary.done then return end -- уже посчитано
		if summary.robbed then
			stats.jobs += 1
			stats.kills += summary.kills
			save()
			log("ограблен " .. c.who)
			off_board(c)
			if c.client ~= nil then
				table.insert(Raid.requests, { kind = "sell", meet = true, deliver = true, scene = "hide", threat = c.threat, gang = c.gang, who = c.client, why = "", loot = c.loot,
					best = c.pay, pay = c.pay, base = 0, extra = 0, targets = 0, guards = 0 })
			else
				for _, l in ipairs(c.loot) do Raid.add(l.key, l.n) end
				notify("Ограбил", "Ты получил " .. Raid.list(c.loot) .. ". Это в твоём тайнике.")
			end
			return
		end
		if summary.sale then
			stats.earned += summary.pay
			stats.best = math.max(stats.best, summary.pay)
			pay(summary.pay)
			save()
			notify("Продал", money(summary.pay) .. " наличными.")
			log("товар продан за " .. tostring(summary.pay))
			return
		end
		stats.jobs += 1
		stats.earned += summary.pay
		stats.kills += summary.kills
		stats.best = math.max(stats.best, summary.pay)
		if summary.ghost then stats.ghosts += 1 end
		if c.story ~= nil then stats.story = math.max(stats.story, c.story) end
		if c.gang ~= nil and c.gang.name ~= nil and c.snitch == nil then -- они это запомнят
			if c.kind == "turf" then Raid.Revenge.wrong(c.gang, "turf", c.place.name)
			elseif c.raid ~= nil then Raid.Revenge.wrong(c.gang, "stash", c.place.name)
			elseif c.kind == "wipe" and math.random() < 0.4 then Raid.Revenge.wrong(c.gang, "turf", c.place.name) end
		end
		if c.kind == "turf" and not table.find(turf, c.place.name) then
			table.insert(turf, c.place.name)
		end
		if summary.pay > 0 then pay(summary.pay) end
		save()
		local now = rank()
		if c.raid ~= nil then
			notify("Чистый побег", "Уличная стоимость " .. money(summary.worth) .. "."
				.. (if summary.share > 0 then " Твоя банда сохранила свою долю." else "") .. " Продай это: Грязная работа, МОЙ ТАЙНИК.")
		else notify("Контракт завершён", KIND[c.kind] .. ": " .. money(summary.pay)
			.. ". Рейтинг: " .. summary.rating .. "."
			.. (if c.kind == "turf" then " " .. c.place.name .. " теперь твой." else "")
			.. (if c.kind == "long" and summary.range ~= nil then string.format(" Выстрел с %d м%s.", math.floor(summary.range),
				if summary.short then ", слишком близко для полной оплаты" else "") else "")) end
		story_text(c, "done")
		if c.snitch ~= nil then
			Hired.settled(c.snitch)
			UI.notify(c.snitch.name .. " больше не будет болтать полиции.", { kind = "big", title = "Доносчик заглашен" })
		end
		if c.goal ~= nil then notify("Бонусная цель", GOALS[c.goal][1] .. (if summary.goal then ": выполнена. +" .. money(c.extra) else ": пропущена.")) end
		if now ~= before then
			UI.notify("Теперь ты " .. now, { kind = "big", title = "Репутация выросла" })
		end
		log("задание завершено " .. c.kind, "оплачено " .. tostring(summary.pay))
		off_board(c)
	end,
	on_fail = function(reason)
		if current ~= nil and current.snitch ~= nil then
			Hired.escaped(current.snitch)
			reason = tostring(reason) .. " " .. current.snitch.name .. " всё ещё где-то там. Попробуй завтра."
		end
		off_board(current)
		current = nil
		stats.failed += 1
		save()
		notify("Контракт провален", reason)
		log("провал: " .. tostring(reason))
	end,
	on_abort = function(reason)
		drop_file(current) -- брошенное задание можно взять снова: к тому времени они изменятся
		current = nil
		log("конец: " .. tostring(reason))
	end,
	on_error = function(where, err) log("ошибка в " .. where .. ": " .. err) end,
})

local function begin(ctx)
	local c, d = current, ctx.data
	if d.begun then return end
	d.begun = true
	ctx:track_cleanup(function()
		if d.bet ~= nil and not d.bet.over then
			if d.bet.prompt ~= nil then Prompt.remove(d.bet.prompt) end
			if d.bet.blip ~= nil then Raid.blips:remove_blip(d.bet.blip) end
		end
		if d.drink ~= nil then Pickup.toss(d.drink) end
		if d.stab_ask ~= nil then Prompt.remove(d.stab_ask) d.stab_ask = nil end
		local names = {}
		if d.kit ~= nil and d.hired == nil then table.insert(names, d.partner_name) end
		for _, m in ipairs(Raid.Crew.mates) do
			if m.kit ~= nil and m.friend then table.insert(names, m.partner_name) end
		end
		Raid.Crew.worked(names)
		Raid.Crew.done(true)
		if d.partner ~= nil and not d.partner_down and exists(d.partner) and not dead(d.partner) and not dead(me()) and (d.meet == nil or d.meet.coming == "in") then
			d.taught = true -- с этого нечего брать
			loose_end(d)
		end
		partner_leave(d)

			withdraw(d)
			Raid.Haul.stop()
			for _, p in ipairs(d.piles or {}) do if p.tag ~= nil then p.tag:remove() p.tag = nil end end
			Raid.sweep(d.piles)
			for _, m in ipairs(d.crew) do Raid.stop(m, NpcDirector.clear_tasks) end
			Raid.sweep(d.things)
			hud_close()
			blips:cleanup()
			cast:cleanup("release")
			for _, b in ipairs(d.boats) do
				local buf = buffer.create(16)
				buffer.writestring(buf, 0, b)
				if exists(b) and N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", me(), b, true) ~= true then
					N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buf)
				end
			end
		end)
	ctx:guard_player_death(true, "Ты не выжил.", 1500)
	hud_open(c)
	story_text(c, "start")
end

-- Они уже ждут на обочине. По мере приближения может открыться настоящая дверь, из которой они выйдет: тогда они там,
-- пока ты не можешь видеть, как они туда двигаются.
function Raid.better_meet(d, px, py)
	local meet, p = d.meet, d.partner
	local x, y = coords(p)
	if x == nil then return end
	local far = WorldNav.dist2d(px, py, d.spot[1], d.spot[2])
	if far > 85 then return end
	if WorldNav.dist2d(px, py, x, y) < 38 or N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", p) == true and WorldNav.dist2d(px, py, x, y) < 70 then
		meet.tries = (meet.tries or 0) + 1
		if meet.tries > 20 or WorldNav.dist2d(px, py, x, y) < 38 then meet.swap = nil end
		return
	end
	d.wait = 60
	d.scout = d.scout or { car = false }
	local found = Pickup.scout(d.scout, d.spot, Disguise.near, me(), 0.06, far, true)
	if found == nil then return end
	meet.swap = nil
	if found == false or (found.how ~= "store" and found.how ~= "exit") then return end
	d.meet = found
	found.hide = found.how == "exit"
	local at = found.inside or found.at
	NpcDirector.clear_tasks(p, true)
	N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", p, at[1], at[2], at[3] + 1, false, false, false, 0.0)
	N("ENTITY::SET_ENTITY_HEADING", "h,f32->", p, found.face)
	log(string.format("%s внутри: %s, %.0f м от тебя", d.partner_name, found.how, far))
end
-- Сначала забери напарника: они ждут рядом, в масках и с оружием.
job:state("pickup", {
	on_enter = function(ctx)
		local d = ctx.data
		begin(ctx)
		local ok, px, py, pz = WorldNav.player_coords()
		px, py, pz = px or 0, py or 0, pz or 10
		local spot = if ok then Pickup.choose(px, py, pz, { current.place.x, current.place.y }, PLACES, Raid.MEETS) else nil
		if spot == nil then spot = { px + 60, py, "right here", z = pz - 1 } end
		local who = PARTNERS[choice.who]
		d.partner_name, d.partner_model = who[1], who[2]
		d.person = Hired.person(who)
		d.smart = d.person.smart
		if type(who[2]) == "table" then -- наёмник: каждый раз новый
			d.hired = Hired.hire(who)
			d.partner_name, d.partner_model = d.hired.name, d.hired.model
		end
		d.spot, d.looks = spot, 0
		Raid.worn = {}
		Raid.gather(d)
		local along = Raid.carry
		Raid.carry = nil
		if along ~= nil and along.name == d.partner_name and exists(along.ped) and not dead(along.ped) then
			d.partner, d.suited, d.masked = along.ped, true, true
			d.meet = { how = "curb", at = { px, py, pz - 1 }, way = 0, coming = "in", t = if #Raid.Crew.mates > 0 then 16 else 10 } -- поехали через пару секунд
			hand_gun(d, along.ped, GUNS[choice.gun][2])
			Raid.shape(d, along.ped)
			local lead = Raid.Crew.lead
			if lead ~= nil and lead.partner == along.ped then lead.src, lead.d = d, d
			elseif along.was ~= nil then Raid.Crew.lead_drives(d, along.was) end
			if not Raid.Crew.lead_busy(along.ped) then partner_join(d) end
			Raid.Crew.go()
			Raid.filled = nil
			log(d.partner_name .. " comes straight along")
			return
		end
		d.spot_blip = blips:add_coord_blip(spot[1], spot[2], spot.z,
			{ color = WorldNav.COLORS.OBJECTIVE, scale = 1.0, gps_slot = 3, gps_color = WorldNav.COLORS.OBJECTIVE })
		objective("Забери **" .. d.partner_name .. "** " .. spot[3] .. ".")
		log(string.format("подбор в %d м, %s", math.floor(WorldNav.dist2d(px, py, spot[1], spot[2])), spot[3]))
	end,
	on_tick = function(ctx, dt)
		local d = ctx.data
		gear_step(d, dt)
		if d.drink ~= nil and d.partner ~= nil and exists(d.partner) then
			Pickup.sip(d.drink, dt / 1000, Disguise.near, function(thing, ped)
				if not Raid.Hold.on(thing, ped, "ph_r_hand", 0, 0, -0.05, 0) then Raid.Hold.on(thing, ped, "skel_r_hand", 0, 0.08, -0.05, 0) end
			end)
		end
		d.wait -= dt
		if d.wait > 0 then return end
		d.wait = 200
		local ok, px, py = WorldNav.player_coords()
		if not ok then return end
		local function alone(why)
			blips:cleanup()
			d.partner = nil
			Raid.Crew.go()
			notify("Грязная работа", d.partner_name .. " " .. why .. (if #Raid.Crew.mates > 0 then "" else " Ты один."))
			ctx:transition("travel")
		end
		-- где именно: когда загрузились земля, заборы и двери там
		if d.meet == nil then
			local far = WorldNav.dist2d(px, py, d.spot[1], d.spot[2])
			local kind = d.spot.kind ~= nil
			local shop = not d.spot.street -- где угодно: сначала дверь, чтобы выйти
			d.wait = 60
			d.looks += 1
			N("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", d.spot[1], d.spot[2], d.spot.z)
			if far > 85 and not d.spot.street then
				-- место где ждать у обочины возле магазина, найдено отсюда: они там стоят задолго до того как ты свернёшь за угол
				d.first = d.first or { n = 0, z = d.spot.z }
				d.first.n += 1
				local at = { d.spot[1], d.spot[2], z = d.first.z }
				local stand, way, edge = Pickup.refine(at, d.first.n, me())
				d.first.z = at.z
				if stand ~= nil then
					d.meet = { how = "curb", at = stand, way = way, edge = edge, swap = true }
				elseif d.first.n > 170 then
					d.spot.street, d.looks = true, 0
					return
				else
					return
				end
			elseif shop then
				d.scout = d.scout or {}
				local found = Pickup.scout(d.scout, d.spot, Disguise.near, me(), 0.06, far, not kind)
				if far > 45 then d.looks = 0 end
				if found == nil and d.looks < 420 then return end
				if found then
					d.meet = found
				else -- негде толком там: на улице рядом с ним
					d.spot.street, d.looks = true, 0
					return
				end
			else
				local stand, way, edge = Pickup.refine(d.spot, d.looks, me())
				if stand ~= nil then
					d.meet = { how = "curb", at = stand, way = way, edge = edge }
				elseif d.looks > 110 then
					d.moves = (d.moves or 0) + 1
					local next_one = if d.moves <= 3 then Pickup.choose(px, py, d.spot.z, { current.place.x, current.place.y }, PLACES, Raid.MEETS) else nil
					if next_one ~= nil then -- тогда где-то ещё,
						d.spot, d.looks, d.scout, d.first = next_one, 0, nil, nil
						if d.spot_blip ~= nil then blips:remove_blip(d.spot_blip) end
						d.spot_blip = blips:add_coord_blip(next_one[1], next_one[2], next_one.z,
							{ color = WorldNav.COLORS.OBJECTIVE, scale = 1.0, gps_slot = 3, gps_color = WorldNav.COLORS.OBJECTIVE })
						objective("Забери **" .. d.partner_name .. "** " .. next_one[3] .. ".")
						notify(d.partner_name, "Слишком много глаз здесь. Встреть меня " .. next_one[3] .. ".")
						log("подбор перенесён " .. next_one[3])
						return
					end
					-- вообще ничего: они идут туда, где ты
					local bx, by, bz = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", me(), 3, -14, 0)
					local x, y, wz = walkable(bx or px, by or py, bz or d.spot.z, 8)
					d.meet = { how = "curb", at = { x or bx or px, y or by or py, wz or (bz or 1) - 1 }, way = 0 }
				else
					return
				end
			end
			local m = d.meet
			log(string.format("встреча с ними: %s, %s, на %.1f %.1f %.1f", m.how, d.spot[3], m.at[1], m.at[2], m.at[3]))
			if d.spot_blip ~= nil then blips:remove_blip(d.spot_blip) end
			d.spot_blip = blips:add_coord_blip(m.at[1], m.at[2], m.at[3],
				{ color = WorldNav.COLORS.OBJECTIVE, scale = 1.0, gps_slot = 3, gps_color = WorldNav.COLORS.OBJECTIVE })
			return
		end
		local meet = d.meet
		if meet.swap and d.partner ~= nil and d.suited and not meet.coming then Raid.better_meet(d, px, py) meet = d.meet end
		if meet.how == "car" and meet.car == nil then
			meet.parking = meet.parking or { model = pick(CARS)[1] }
			local car = Pickup.park(meet.parking, meet.parking.model, meet.edge[1], meet.edge[2], meet.edge[3], meet.turn, 0.2, Disguise.near)
			if car == nil then return end
			if car == false then
				meet.how, meet.face = "stand", meet.turn
			else
				meet.car = car
				table.insert(d.boats, car) -- прибрано вместе с заданием
			end
		end
		if d.partner == nil then
			if d.calling then return end
			d.calls = (d.calls or 0) + 1
			if d.calls > 5 then alone("так и не явился.") return end
			d.calling = true
			local serial = d.serial
			local at = meet.inside or meet.at
			meet.hide = meet.how == "exit"
			local facing = meet.face or (if meet.edge ~= nil then Raid.facing(at[1], at[2], meet.edge[1], meet.edge[2]) else 0)
			cast:spawn_async({ model = d.partner_model, x = at[1], y = at[2], z = at[3], heading = facing, search_radius = 3.0,
				snap_ground = false, timeout_ms = 15000, behavior = "none", tag = "partner",
				async_candidates = people_near }, function(ped, err)
				if current == nil or d.serial ~= serial or not job:is_running() or job:context().data ~= d then
					if ped ~= nil then cast:delete(ped) end
					return
				end
				d.calling = false
				if ped == nil then
					log("напарник не появился: " .. tostring(err))
					return
				end
				d.partner = ped
				N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
				N("ENTITY::SET_ENTITY_LOAD_COLLISION_FLAG", "h,b->", ped, true) -- земля под ними, как бы далеко ты ни был
				N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", ped, false) -- пока они не одеты
				N("PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", ped, 1862763509)
				N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
				hand_gun(d, ped, GUNS[choice.gun][2])
				if d.partner_blip == nil then
					if d.spot_blip ~= nil then blips:remove_blip(d.spot_blip) end
					d.spot_blip = nil
					d.partner_blip = blips:add_entity_blip(ped, { color = Raid.BLUE, scale = 0.9 })
				end
				N("PED::SET_PED_COMBAT_ABILITY", "h,i32->", ped, 2)
				N("PED::SET_PED_ACCURACY", "h,i32->", ped, if d.hired ~= nil then d.hired.aim else 55)
				N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 46, true)
				N("PED::SET_PED_FLEE_ATTRIBUTES", "h,i32,b->", ped, 0, false)
				Raid.shape(d, ped)
				-- ровно там, где было замерено, ни шага в сторону
				N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, at[1], at[2], at[3] + 1, false, false, false, 0.0)
				N("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, facing)
				if meet.car ~= nil then
					N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, meet.car, -1)
				elseif meet.how == "curb" then
					NpcDirector.set_scenario(ped, pick(Pickup.WAITING), { keep_blocking = true, play_enter_anim = false })
				end
			end)
			return
		end
		if not exists(d.partner) or dead(d.partner) then alone("не идёт.") return end
		if meet.hide then N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", d.partner, false) end -- всё ещё там
		dress_partner(d)
		if not d.suited then return end
		local x, y = coords(d.partner)
		if x == nil then return end
		local player = me()
		local far = WorldNav.dist2d(px, py, x, y)
		local riding = N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", player, false, false, false) == true
		if meet.how == "store" or ((meet.how == "stand" or meet.how == "exit") and (d.spot.kind ~= nil or meet.sips)) then
			if meet.how == "exit" and d.drink == nil and meet.hide then meet.sips = true end
			if d.drink == nil and not meet.dry then -- что-то из магазина в их руке
				N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", d.partner, 0x5595784F, true, 0, false, false)
				d.drink = Pickup.drink(d.partner, d.spot.kind)
				meet.dry = d.drink == nil
			end
		end
		if meet.coming ~= "in" then -- без пушек на улице
			meet.tuck = (meet.tuck or 0) - 0.2
			if meet.tuck <= 0 then
				meet.tuck = 1
				N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", d.partner, 0x5595784F, true, 0, false, false)
			end
		end
		if not meet.coming then
			local near_enough = if meet.how == "store" or meet.how == "exit" then (if riding then 42 else 22) else (if riding then 30 else 14)
			if far > near_enough then return end
			-- они тебя видели: из машины, с обочины, или из двери
			meet.coming, meet.t = "out", 0
			N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", d.partner, 0x5595784F, true, 0, false, false)
			notify(d.partner_name, (if d.drink ~= nil then "Взял себе " .. d.drink.what .. ". Иду к тебе." else "Вижу тебя. Иду.") .. " "
				.. (if d.hired ~= nil then Hired.stats(d.hired) else ""))
			if meet.car ~= nil then
				N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", d.partner, 0, 0)
			elseif meet.how == "store" or meet.how == "exit" then
				if meet.hide then
					meet.hide = false
					N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", d.partner, true)
					log(d.partner_name .. " walks out of the building")
				end
				N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", d.partner, meet.at[1], meet.at[2], meet.at[3], 1.0, string.rep("\0", 16), false, 0, -1)
			elseif meet.how == "curb" then
				NpcDirector.clear_tasks(d.partner)
			end
			return
		end
		meet.t += 0.2
		if meet.coming == "out" then
			local inside = N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", d.partner, false, false, false) == true
			if meet.how == "store" then
				-- сначала через дверь, потом к тебе
				local left_to_go = WorldNav.dist2d(x, y, meet.at[1], meet.at[2])
				if left_to_go > 1.1 and meet.t < 10 then
					if meet.t > 5 and not meet.pushed then -- дверь не поддаётся: она их больше не держит
						meet.pushed = true
						log("дверь мешала")
						if exists(meet.door) then N("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", d.partner, meet.door, true) end
						N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", d.partner, meet.at[1], meet.at[2], meet.at[3], 1.0, string.rep("\0", 16), false, 0, -1)
					end
					return
				end
				if left_to_go > 1.1 and N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", d.partner) ~= true then
					N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", d.partner, meet.at[1], meet.at[2], meet.at[3] + 1, false, false, false, 0.0)
				end
				log(string.format("%s вышел из магазина через %.1f с", d.partner_name, meet.t))
			elseif (inside and meet.t < 6) or meet.t < (if meet.how == "curb" then 2 elseif meet.how == "exit" then 1.4 else 0.6) then
				return
			end
			meet.coming, meet.t, meet.go = "walk", 0, 0
		end
		if meet.coming == "walk" then
			-- рядом с тобой, без ничего между: никогда через забор или стену
			local _, _, pz = coords(d.partner)
			local _, _, mz = coords(player)
			local open_way = not Pickup.between(x, y, (pz or 0) + 0.1, px, py, (mz or 0) + 0.3, player, 1)
			if far >= 6 or not open_way then
				if meet.least == nil or far < meet.least - 1 then meet.least, meet.stuck = far, 0 else meet.stuck = (meet.stuck or 0) + 0.2 end
				if meet.stuck > 14 and not meet.told then
					meet.told = true
					notify(d.partner_name, "Не могу подобраться к тебе отсюда. Подъезжай ближе.")
				end
			end
			if (far < 6 and open_way) or (far < 4 and meet.stuck ~= nil and meet.stuck > 20) then
				if d.drink ~= nil then Pickup.toss(d.drink) end
				if not partner_join(d) then alone("не сядет.") return end
				meet.coming, meet.t = "in", 0
				N("ENTITY::SET_ENTITY_LOAD_COLLISION_FLAG", "h,b->", d.partner, false)
				Raid.Crew.go()
				return
			end
			meet.go -= 0.2
			if meet.go <= 0 then
				-- пешком, немного быстрее, когда далеко
				meet.go = 4
				N("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", d.partner, player, -1, 3.0, if far > 25 then 2.0 else 1.0)
			end
			return
		end
		-- с тобой, когда они сядут в машину (или сразу, пешком)
		local seated = N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", d.partner, false, false, false) == true
		if ((not riding or seated) and Raid.Crew.seated()) or meet.t > (if #Raid.Crew.mates > 0 then 20 else 14) then
			blips:cleanup()
			d.kit = d.kit or Raid.Traces.pack(d.smart, d.spot.kind ~= nil and meet.how ~= "curb")
			Raid.Traces.wear(d.partner, d.partner_name, d.kit)
			notify(d.partner_name, Raid.Traces.hint(d.kit))
			ctx:transition("travel")
		end
	end,
})

job:state("travel", {
	on_enter = function(ctx)
		local c, d = current, ctx.data
		begin(ctx)
		d.wait = 0
		objective("Отправляйся к **" .. c.place.name .. "**." .. (if c.model ~= nil and c.kind ~= "sell" then " Описание на твоём телефоне." else ""))
		local _, _, _, pz = WorldNav.player_coords()
		d.z = pz or 10
		local z = N("PATH::GET_APPROX_HEIGHT_FOR_POINT", "f32,f32->f32", c.place.x, c.place.y)
		if type(z) ~= "number" then z = d.z end
		local col = if c.kind == "sell" then WorldNav.COLORS.OBJECTIVE else WorldNav.COLORS.RED
		d.route = Raid.Home.zone(blips, c.place.x, c.place.y, z, 70, if c.kind == "sell" then "blip_modifier_friendly" else "blip_modifier_enemy")
		if d.route ~= nil then blips:start_gps_route(3, c.place.x, c.place.y, z, { color = col })
		else d.route = blips:add_coord_blip(c.place.x, c.place.y, z, { color = col, scale = 1.1, gps_slot = 3, gps_color = col }) end
	end,
	on_tick = function(ctx, dt)
		local d, c = ctx.data, current
		gear_step(d, dt)
		d.wait -= dt
		if d.wait > 0 then return end
		d.wait = 250
		if c.twist == "rush" then
			d.rush = (d.rush or 600) - 0.25
			if d.rush <= 0 then ctx:fail("Слишком медленно. Их больше нет.") return end
		end
		local ok, px, py = WorldNav.player_coords()
		if not ok then return end
		local far = WorldNav.dist2d(px, py, c.place.x, c.place.y)
		panel()
		partner_mask(d, far < 180)
		read_file(c) -- пока есть что читать
		if far < (if c.kind == "sell" then 230 else SPAWN_AT) then
			ctx:transition(if c.kind == "boat" then "sail" else "setup")
		end
	end,
})

job:state("setup", {
	on_enter = function(ctx) ctx.data.wait = 0 end,
	on_tick = function(ctx, dt)
		local d, c = ctx.data, current
		d.wait -= dt
		if d.wait > 0 then return end
		d.wait = 500
		-- земля там может ещё загружаться: искать до 12 секунд
		local gz, exact = WorldNav.resolve_ground_z(c.place.x, c.place.y, d.z, d.z)
		local x, y, z
		if d.camp ~= nil then
			x, y, z = d.camp.x, d.camp.y, d.camp.z
		elseif c.scene ~= nil then
			-- банда держится вне зоны видимости, кто-то дома на своей территории, все остальные вне бизнеса
			local mode = if c.kind == "sell" then "deal" elseif c.scene == "hide" then "hide" elseif c.scene == "home" or c.scene == "office" then "yard" else "front"
			d.wait = 50
			d.hide = d.hide or { z = d.z }
			if exact then d.hide.z = gz end
			if (c.scene == "home" or c.invade) and (c.kind == "hit" or c.kind == "wipe" or c.raid ~= nil) and d.house == nil then
				d.wait = 30
				d.search = d.search or { break_in = Raid.Doors.open }
				if d.search.doors == nil and not exact and ctx:elapsed_ms() < 9000 then return end
				local house = Pickup.enter(d.search, { c.place.x, c.place.y, z = Raid.Doors.z[c.place.name] or gz, known = Raid.Doors.z[c.place.name] ~= nil }, Disguise.near, me(), 55)
				if house == nil and ctx:elapsed_ms() < 20000 then return end
				d.house = house or false
				log(if house then string.format("внутри: %d мест, %.0f м в глубину", #house.spots, house.spots[#house.spots][4]) else "нет пути в дом: снаружи")
				if not house and c.invade then Raid.Doors.never(c.place.name) end
				d.wait = 50
			end
			local spot, all
			if d.house then
				local at = d.house.spots[#d.house.spots]
				spot, all = { x = at[1], y = at[2], z = at[3], walls = 8, hidden = 1, score = 99 }, true
				d.hide.best = spot
			elseif mode == "deal" then
				-- покупатель хочет переулок, задний двор, место за зданием. Никогда крышу, патио или толпу
				local worth = if c.deliver then c.pay else Raid.worth(Raid.held, day)
				spot, all = Pickup.quiet(d.hide, c.place.x, c.place.y, d.hide.z, me(), Disguise.near, if worth > 90000 then 3 elseif worth > 35000 then 2 else 1, 2)
				if not all and not (spot ~= nil and spot.score > 8 and d.hide.n > 90) and ctx:elapsed_ms() < 25000 then return end
				if spot == nil then
					d.moved = (d.moved or 0) + 1
					local ok, px, py = WorldNav.player_coords()
					local p = if ok and d.moved <= 4 then Raid.quiet_place(px, py, 130, 1500) else nil
					if p == nil then
						ctx:fail("Покупателю не понравился вид. Товар у тебя.")
						return
					end
					c.place = { x = p[1], y = p[2], name = p[3], area = p[4] }
					notify(c.who, "Слишком много глаз там. Приди в " .. p[3] .. " вместо этого.")
					log("сделка перенесена в " .. p[3])
					d.hide = nil
					blips:cleanup()
					ctx:transition("travel")
					return
				end
				log(string.format("место сделки: %s, стены %d, скрытность %.2f, людей вокруг %d, дорога %d м, мест для машин %d", if spot.alley then "переулок" else "за чем-то", spot.walls, spot.hidden, spot.people, spot.gate, #spot.spots))
			else
				spot, all = Pickup.hideout(d.hide, c.place.x, c.place.y, gz, me(), walkable, 2, mode)
			end
			if not all and not (spot ~= nil and spot.score > (if mode == "hide" then 7.5 else 4.2) and d.hide.n > 50) and ctx:elapsed_ms() < 25000 then return end
			if spot ~= nil then
				x, y, z = spot.x, spot.y, spot.z
				log(string.format("%s: %d м от булавки, стены %d, скрытность %.2f, не у дороги", mode, math.floor(WorldNav.dist2d(x, y, c.place.x, c.place.y)), spot.walls, spot.hidden))
			else
				-- ничего укрывающего: по крайней мере никогда на дороге
				for i = 1, 60 do
					local a, far = i * 2.4, 6 + i * 2
					local wx, wy, wz = walkable(c.place.x + math.cos(a) * far, c.place.y + math.sin(a) * far, gz, 10)
					if wx ~= nil and not Pickup.near_road(wx, wy, wz) and not Pickup.near_road(wx + 6, wy, wz) and not Pickup.near_road(wx - 6, wy, wz)
						and not Pickup.near_road(wx, wy + 6, wz) and not Pickup.near_road(wx, wy - 6, wz) then
						x, y, z = wx, wy, wz
						break
					end
				end
				if x == nil then
					if ctx:elapsed_ms() < (if exact then 40000 else 14000) then return end
					ctx:fail(if c.raid ~= nil then "Наводка была ни к чему. Они переместили вещи." else "Никого там. Задание отменено.")
					return
				end
				log(string.format("открытое место, не у дороги (дорога %d уклон %d проход %d близко %d)", d.hide.why.road, d.hide.why.slope, d.hide.why.foot, d.hide.why.close))
			end
		else
			x, y, z = walkable(c.place.x, c.place.y, gz, 60)
		end
		if x == nil then
			if ctx:elapsed_ms() < 12000 then return end
			if not exact then
				ctx:fail("Они так и не пришли. Задание отменено.")
				return
			end
			x, y, z = c.place.x, c.place.y, gz
		end
		if not d.house and (Raid.crewed(c) or c.kind == "special" or ((c.kind == "hit" or c.kind == "long") and c.guards > 1)) then
			d.camp = d.camp or { x = x, y = y, z = z } -- сперва обойди место, потом решай кто где стоит
			if not Raid.Camp.survey(d.camp, me(), 2) then d.wait = 20 return end
		end
		d.x, d.y, d.z = x, y, z
		blips:cleanup()
		d.area = nil
		mark_area(d, x, y, z, if Raid.crewed(c) then 45 else 70)
		d.clock = 0
		story_text(c, "near")
		local function around(role, i, n, radius, hostile)
			local a = (i / n) * 6.28 + math.random() * 0.5
			local ax, ay = x + math.cos(a) * radius, y + math.sin(a) * radius
			local wx, wy, wz = walkable(ax, ay, z, 8)
			if Raid.crewed(c) and Pickup.near_road(wx or ax, wy or ay, wz or z) then wx, wy, wz = walkable(x + math.cos(a) * 3, y + math.sin(a) * 3, z, 4) end -- никто не торчит посреди дороги
			enlist(d, role, wx or ax, wy or ay, wz or z, hostile)
		end
		d.around = around
		local best = if d.hide ~= nil then d.hide.best else nil
		local setting = { x = x, y = y, z = z, hx = 1, hy = 1, seats = {}, way = if best ~= nil then best.way else nil,
			private = best ~= nil and best.hidden >= (if c.scene == "home" then 0.35 else 0.6) }
		function setting.floor(ax, ay)
			local wx, wy, wz = walkable(ax, ay, z, 5)
			if wx == nil or Pickup.near_road(wx, wy, wz) then return nil end
			return wx, wy, wz
		end
		if c.kind == "hit" then
			enlist(d, "target", x, y, z)
			local guards = c.guards
			for i = 1, guards do around("guard", i, guards, 7) end
			Raid.stage(d.queue, setting, c.scene)
			objective("Убей **" .. c.who .. "**" .. (if c.scene == "home" then ". Он дома, с охраной." elseif c.guards == 0 then ". Должен быть один." else "."))
		elseif c.kind == "long" or c.kind == "special" then
			enlist(d, "target", x, y, z)
			for i = 1, c.guards do around("guard", i, c.guards, 8) end
			Raid.stage(d.queue, setting, c.scene)
			objective(if c.kind == "long" then "Убей **" .. c.who .. "** с " .. LONG_SHOT .. " м или более." else "Убей **" .. c.who .. "**, " .. c.role .. ".")
		elseif c.raid ~= nil then
			for i = 1, c.targets do around(if i % 4 == 2 then "guard" else "crew", i, c.targets, 4 + (i % 4) * 2.5) end
			local plan
			if d.camp ~= nil then d.piles, d.things, plan = Raid.lay(c, Raid.Camp.stash(d.camp, setting.way), Disguise.near, setting.private) d.desk = plan.desk else d.piles, d.things, plan = Raid.put(c, x, y, z, Disguise.near, walkable, d.hide ~= nil and d.hide.best ~= nil and d.hide.best.hidden >= 0.75) end
			plan.floor, plan.private = setting.floor, setting.private
			if d.camp == nil then Raid.cast(d.queue, plan) end
			d.total = c.targets
			objective("Найди тайник **" .. c.gang.name .. "** и забери его. Зачисти их, или чтобы тебя не заметили.")
		elseif c.kind == "sell" then
			-- сколько их придёт, зависит от того, сколько оно стоит
			local worth = if c.deliver then c.pay else Raid.worth(Raid.held, day)
			local cars = if worth > 90000 then 3 elseif worth > 35000 then 2 else 1
			local men = if worth < 6000 then 3 elseif cars == 1 then 4 elseif cars == 2 then 6 else 8
			for i = 1, men do
				enlist(d, if i == 1 then "mark" else "guard", x + (i % 3) * 1.5, y + math.floor(i / 3) * 1.5, z)
				d.queue[#d.queue].part = "deal"
			end
			d.deal = { step = "cars", t = 0, n = 1, moves = 0, put = {}, cars = {}, want = cars, men = men, face = if best ~= nil and best.way ~= nil then best.way else math.random() * 6.28,
				trap = not c.deliver and worth > 8000 and math.random() < 0.18, set = pick(Raid.BUYERS), trunk = math.random() < 0.5,
				spots = if best ~= nil then best.spots else nil }
			if best ~= nil and best.spots ~= nil then d.deal.want = math.min(cars, #best.spots) end
			d.total = men
			objective("Встреться с **" .. c.who .. "**, " .. (if c.deliver then "который ждёт." else "покупатель."))
		elseif c.kind == "rob" then
			enlist(d, "mark", x, y, z)
			Raid.stage(d.queue, setting, "out")
			objective("Наведи ствол на **" .. c.who .. "** и ограбь его (E).")
		elseif c.kind == "wipe" then
			enlist(d, "boss", x, y, z)
			local n = c.targets - 1
			for i = 1, n do around(if i <= 2 then "guard" else "crew", i, n, 5 + (i % 2) * 2) end
			Raid.cast(d.queue, setting)
			objective("Уничтожь банду **" .. c.gang.name .. "**.")
		else
			local n = 3 + math.ceil(c.threat / 2)
			for i = 1, n do around("crew", i, n, 5 + (i % 2) * 2) end
			setting.private = false -- это угол улицы: никто не достаёт пушку
			Raid.cast(d.queue, setting)
			objective("Выгони **" .. c.gang.name .. "** с этого угла.")
		end
		if d.camp ~= nil then
			local who, spots = Raid.Camp.cast(d.camp, d.queue, { private = setting.private, way = setting.way, boss = not Raid.crewed(c), desk = d.desk, goods = c.raid ~= nil }, me())
			log("обставлено: " .. who .. " (" .. spots .. " мест чтобы стоять)")
		end
		if d.house then
			-- цель в тылу, остальные по всему дому, один на крыльце
			local at = Pickup.rooms(d.house, #d.queue)
			for i, q in ipairs(d.queue) do
				local p = at[i]
				if p == nil or (i == #d.queue and #d.queue > 2) then p = { d.house.out[1], d.house.out[2], d.house.out[3] } end
				q.x, q.y, q.z, q.turn, q.show, q.indoors = p[1], p[2], p[3], Raid.Camp.face(p[1], p[2], p[3], me()), p[4] ~= nil, true
				q.part = if p[4] == nil then "guard" elseif i == 1 then "smoke" else (if i % 3 == 0 then "smoke" else "guard")
			end
			if c.raid ~= nil then -- всякая пакость разбросана по дому, а не кучей на виду
				Raid.sweep(d.things or {})
				d.things, d.piles = {}, {}
				local where_to = Pickup.rooms(d.house, #c.raid.piles + 2)
				for i, pile in ipairs(c.raid.piles) do
					local p = where_to[i] or d.house.spots[#d.house.spots]
					for k = 0, 7 do -- шаг в сторону от того кто там стоит
						local q = { p[1] + math.cos(k * 0.785) * 0.6, p[2] + math.sin(k * 0.785) * 0.6, p[3] }
						if Pickup.way_clear(p, q, me(), 17) and not Pickup.near_road(q[1], q[2], q[3]) then p = q break end
					end
					table.insert(d.piles, { key = pile.key, n = pile.n, x = p[1], y = p[2], z = p[3] + 0.05, model = vise.mm3_64(Raid.DRUGS[pile.key][3]), t = 0,
						near = Disguise.near, hidden = false, late = 0.2 })
				end
			end
			objective(if c.raid ~= nil then "Прокрись внутрь, разберись с **" .. c.gang.name .. "** и забери **всё**, что они держат." elseif c.kind == "wipe" then "Проникни внутрь и зачисти **каждую комнату**. " .. #d.queue .. " из них." else "Прокрись **внутрь** и убей **" .. c.who .. "**. Они разбросаны по дому.")
			notify("Вторжение в дом", (if c.backdoor then "Твой человек внутри оставил дверь открытой. " else "Передняя дверь открыта. ") .. "Они вооружены и по всему дому. Проверяй углы.")
		end
		d.wanted = #d.queue
		ctx:transition(if c.kind == "sell" then "sale" elseif c.kind == "rob" and c.raid == nil then "robbery" else "fight")
	end,
})

-- ЗАДАНИЕ НА ЛОДКЕ: находит открытую воду от марины, ставит лодку цели там и оставляет тебе надувную лодку.
local function open_water(x, y, clear)
	local b = buffer.create(16)
	local function wet(ax, ay)
		if N("WATER::GET_WATER_HEIGHT", "v3,buf->b", ax, ay, 50, b) ~= true then return false end
		local h = N("PATH::GET_APPROX_HEIGHT_FOR_POINT", "f32,f32->f32", ax, ay)
		return type(h) == "number" and h < 6
	end
	if not wet(x, y) then return nil end
	local z = buffer.readf32(b, 0)
	for a = 0, 315, 45 do
		if not wet(x + clear * math.cos(math.rad(a)), y + clear * math.sin(math.rad(a))) then return nil end
	end
	return z
end
-- Делает одну лодку за несколько тиков; возвращает handle, когда она есть, false, когда нельзя сделать.
local function make_boat(d, key, model, x, y, z, dt)
	local b = d[key] or { t = 0, step = 1 }
	d[key] = b
	b.t += dt
	local hash = vise.mm3_64(model)
	if b.t > 15000 then return false end
	if b.step == 1 then
		N("STREAMING::REQUEST_MODEL", "u64->", hash)
		b.step = 2
	elseif b.step == 2 then
		if N("STREAMING::HAS_MODEL_LOADED", "u64->b", hash) == true then
			N("VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", hash, x, y, z + 0.5, math.random() * 6.28)
			b.step, b.t = 3, 0
		end
	elseif b.t > 400 then
		for _, v in ipairs(Disguise.near(x, y, z, 15, 2, 12)) do
			if string.lower(tostring(N("ENTITY::GET_ENTITY_MODEL", "h->u64", v))) == string.lower(hash) then
				table.insert(d.boats, v)
				N("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", hash)
				return v
			end
		end
	end
	return nil
end
job:state("sail", {
	on_enter = function(ctx)
		ctx.data.wait = 0
		objective("Доберись до **воды**.")
	end,
	on_tick = function(ctx, dt)
		local d, c = ctx.data, current
		d.wait -= dt
		if d.wait > 0 then return end
		d.wait = 100
		if d.sea == nil then
			-- четыре точки за раз: тихое место для лодки в 170–420 м, и ближайшее для надувной
			for _ = 1, 4 do
				d.try = (d.try or 0) + 1
				local far = 25 + math.floor(d.try / 16) * 25
				local a = d.try * 0.3927
				if far > 420 then
					ctx:fail("Их лодка так и не подошла. Задание отменено.")
					return
				end
				local x, y = c.place.x + math.cos(a) * far, c.place.y + math.sin(a) * far
				if d.shore == nil then
					local z = open_water(x, y, 7)
					if z ~= nil then d.shore = { x, y, z } end
				elseif WorldNav.dist2d(x, y, d.shore[1], d.shore[2]) > 130 then
					local z = open_water(x, y, 35)
					if z ~= nil then
						d.sea = { x, y, z }
						break
					end
				end
			end
			return
		end
		if d.dinghy == nil then
			local v = make_boat(d, "making_dinghy", "dinghy", d.shore[1], d.shore[2], d.shore[3], 100)
			if v == nil then return end
			d.dinghy = v
			blips:cleanup()
			if v ~= false then
				blips:add_entity_blip(v, { color = WorldNav.COLORS.RED, scale = 0.9 })
				hud_label(v, "Твоя лодка", 1.5)
			end
			d.mark = blips:add_coord_blip(d.sea[1], d.sea[2], d.sea[3], { color = WorldNav.COLORS.RED, scale = 1.1 })
			objective("Возьми лодку и отправляйся к **" .. c.who .. "**.")
			return
		end
		local ok, px, py = WorldNav.player_coords()
		if not ok then return end
		local far = WorldNav.dist2d(px, py, d.sea[1], d.sea[2])
		panel()
		if far > 220 then return end -- их подмечают когда подходишь, поэтому игра держит их налегке
		if d.yacht == nil then
			d.model = d.model or pick(BOATS)
			local v = make_boat(d, "making_yacht", d.model, d.sea[1], d.sea[2], d.sea[3], 100)
			if v == false then ctx:fail("Их лодка так и не подошла. Задание отменено.") return end
			if v == nil then return end
			d.yacht = v
			N("VEHICLE::SET_BOAT_ANCHOR", "h,b->", v, true)
			local lo, hi = buffer.create(16), buffer.create(16)
			N("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", vise.mm3_64(d.model), lo, hi)
			d.deck = { back = buffer.readf32(lo, 4), front = buffer.readf32(hi, 4), top = buffer.readf32(hi, 8) }
			return
		end
		if far > 110 then return end
		d.x, d.y, d.z = d.sea[1], d.sea[2], d.sea[3]
		blips:cleanup()
		hud_label(nil)
		d.area = nil
		mark_area(d, d.x, d.y, d.z, 60)
		d.clock = 0
		story_text(c, "near")
		local n = c.guards + 1
		for i = 1, n do
			local f = if i == 1 then 0 else (i - 1) / math.max(1, c.guards) * 1.2 - 0.7
			local x, y, z = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", d.yacht, 0,
				f * (if f < 0 then -d.deck.back else d.deck.front), d.deck.top + 0.2)
			enlist(d, if i == 1 then "target" else "guard", x or d.x, y or d.y, z or d.z + 3)
		end
		objective("Убей **" .. c.who .. "**.")
		ctx:transition("fight")
	end,
})

-- Каждое задание, где кто-то должен умереть, и стреляющая часть ЗАХВАТА
function Raid.hostiles(d)
	local n = #d.queue + (if d.spawning then 1 else 0)
	for _, m in ipairs(d.crew) do
		if not m.down and not m.yield and not m.ran then n += 1 end
	end
	return n
end
-- Кто ещё дерётся, кому хватило, и сказать тебе, когда всё кончено.
function Raid.morale(d, px, py, pz)
	local left, running, gave, fled = Raid.hostiles(d), 0, 0, 0
	d.breath = (d.breath or 0) + 1
	for _, m in ipairs(d.crew) do
		if m.fled then
			fled += 1
		elseif m.yield and not m.down then
			gave += 1
		elseif m.ran and not m.down then
			m.run_t += 0.2
			local x, y, z = coords(m.ped)
			if x == nil or m.run_t > 30 or WorldNav.dist3d(px, py, pz, x, y, z) > 85 then
				m.down, m.fled, m.gone = true, true, true
				fled += 1
			else
				running += 1
			end
		elseif m.fighting and not m.down and d.breath % 7 == 0 and N("PED::IS_PED_IN_COMBAT", "h,h->b", m.ped, me()) ~= true
			and (d.partner == nil or N("PED::IS_PED_IN_COMBAT", "h,h->b", m.ped, d.partner) ~= true) then
			attack(m) -- потеряли тебя из виду, или так и не поехали
		end
	end
	if d.alarm and not d.broken and d.total >= 4 and left > 0 and left <= math.max(1, math.ceil(d.total * 0.2)) and d.kills >= 2 then
		d.broken = true
		d.queue = {} -- тот кто ещё шёл, одумается
		local ran, quit = Raid.break_up(d.crew, me(), NpcDirector.set_flee_from_player, NpcDirector.clear_tasks)
		notify("Они ломаются", (if ran > 0 then ran .. " бегут" else "Никто не бежит") .. ", " .. (if quit > 0 then quit .. " сдаются." else "никто не остался сражаться."))
		return
	end
	if left == 0 and running == 0 and not d.clear then
		d.clear = true
		notify("Зона чиста", "Больше нет врагов. " .. d.kills .. " повержено" .. (if fled > 0 then ", " .. fled .. " сбежали" else "") .. (if gave > 0 then ", " .. gave .. " сдались" else "") .. ".")
		if not d.leaving then objective("Зона чиста. **Собери товар** (E).") end
	end
end
-- Твой напарник ведёт себя как ты: ствол открыт, когда твой открыт, убран, когда твой убран.
-- Ты присел? У игры нет способа спросить, поэтому идёт по тому, как высоко твоя голова.
function Raid.head(ped)
	local i = N("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat("skel_head"))
	if type(i) ~= "number" or i < 0 then return 1 end
	local _, _, z = N("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
	local _, _, at = coords(ped)
	if type(z) ~= "number" or at == nil then return 1 end
	return z - at
end
Raid.crouch = { wait = 0, n = 0, low = false }
function Raid.crouched(dt, player)
	local k = Raid.crouch
	k.wait -= dt
	if k.wait > 0 then return end
	k.wait = 0.12
	local low = N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", player, false, false, false) ~= true and Raid.head(player) < 0.3
		and N("PED::IS_PED_RAGDOLL", "h->b", player) ~= true and not dead(player) and not Raid.Traces.busy() and not Raid.Wounds.busy()
	k.n = if low ~= k.low then k.n + 1 else 0
	if k.n >= 3 then k.low, k.n = low, 0 end
end
function Raid.stoop(d, low)
	d.low, d.low_at = low, 0
	N("TASK::TASK_SET_CROUCH_MOVEMENT", "h,i32,b->", d.partner, if low then 1 else 0, low)
end
function Raid.mirror(d, dt)
	d.mirror = (d.mirror or 0) - dt
	if d.mirror > 0 or d.partner == nil or d.partner_down or d.partner_free or d.hauling or d.pose ~= nil or not exists(d.partner) then return end
	if d.meet ~= nil and d.meet.coming ~= "in" then return end
	d.mirror = 0.35
	local hp, full = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", d.partner), Raid.Wounds.tough[d.partner]
	if type(hp) == "number" and full ~= nil and hp > 0 then
		d.calm = if hp < (d.hp_was or hp) then 0 else (d.calm or 0) + 0.35
		if d.calm > 8 and hp < full * 0.8 then
			hp = math.floor(hp + full * 0.015)
			N("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64->", d.partner, hp, "0x0", "0x0")
		end
		d.hp_was = hp
	end
	local player = me()
	if N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", player, false, false, false) == true then return end
	if N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", d.partner, false, false, false) ~= true then
		local low = Raid.crouch.low
		d.low_at = (d.low_at or 0) + 0.35
		if low ~= (d.low == true) or (low and d.low_at > 2 and Raid.head(d.partner) > 0.4) then
			if not d.stooped and low then d.stooped = true log(d.partner_name .. " gets down with you") end
			Raid.stoop(d, low)
		end
	end
	local held = current_weapon(player)
	local out = held ~= nil and held ~= 0x5595784F
	if out ~= d.gun_out and N("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", d.partner, GUNS[choice.gun][2], 0, false) == true then
		d.gun_out = out
		N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", d.partner, if out then GUNS[choice.gun][2] else 0x5595784F, false, 0, false, false)
	end
end
Raid.on_settle = { exists = exists, coords = coords, blips = blips, log = log, wander = NpcDirector.set_ambient_wander, stop = function(m) Raid.stop(m, NpcDirector.clear_tasks) end }
function Raid.live(d, dt)
	d.life = (d.life or 0) + dt / 1000
	if d.life > 0.1 then
		Raid.Camp.settle(d, me(), if Raid.crewed(current) then nil elseif current.kind == "rob" then "mark" else "target", Raid.on_settle)
		for _, m in ipairs(d.crew) do
			if m.down then
				if m.box ~= nil then Raid.stop(m, NpcDirector.clear_tasks) end
			elseif not m.fighting and not m.spooked and not d.alarm and (d.stab == nil or d.stab.m ~= m) then
				Raid.act(m, d.life, d.z, NpcDirector.set_scenario, Disguise.near)
			end
		end
		d.life = 0
	end
end
-- Мешки: E, или собственная подсказка игры о подборе. Можешь схватить их, пока банда ещё на ногах, если осмелишься.
function Raid.step(ctx, d, c, dt)
	local ok, px, py, pz = WorldNav.player_coords()
	if not ok or d.piles == nil then return false end
	for _, t in ipairs(d.things or {}) do Raid.watch(t, dt / 1000, false) end
	local left, close, reach, hid = 0, nil, 2.1, false
	for _, p in ipairs(d.piles) do
		if p.taken or not d.clear then
			if p.tag ~= nil then p.tag:remove() blips:remove_blip(p.blip) p.tag = nil end
		else
			if p.tag == nil then
				p.tag = Keys.label({ p.x, p.y, p.z + 0.25 }, p.n .. " " .. Raid.name(p.key), {})
				p.blip = blips:add_coord_blip(p.x, p.y, p.z, { color = WorldNav.COLORS.OBJECTIVE, scale = 0.6 })
			end
			p.tag.off = WorldNav.dist2d(px, py, p.x, p.y) < 2.6
		end
	end
	for i, p in ipairs(d.piles) do
		local far = WorldNav.dist3d(px, py, pz, p.x, p.y, p.z)
		local got = Raid.watch(p, dt / 1000, far < 4)
		if not p.taken and not got and far < reach then close, reach = i, far end
		if got then d.grab = i end
		if not p.taken then
			left += 1
			hid = hid or p.hidden
		end
	end
	local function took(p, who)
		Raid.take(p)
		d.got = (d.got or 0) + p.n * Raid.price(p.key, day)
		d.took = d.took or {}
		d.took[p.key] = (d.took[p.key] or 0) + p.n
		notify(if who ~= nil then who .. " Забрал" else "В сумке", p.n .. " x " .. Raid.name(p.key))
		left -= 1
	end
	if d.grab ~= nil then
		took(d.piles[d.grab])
		d.grab = nil
		withdraw(d)
	elseif close ~= nil and d.behind == nil and d.stab == nil then
		local p = d.piles[close]
		if offer(d, "pile" .. close, function(text) return Prompt.at(p.x, p.y, p.z + 0.25, text) end, "В МЕШОК: " .. p.n .. " " .. Raid.name(p.key), true) then
			took(p)
			withdraw(d)
		end
	elseif close == nil and d.offered ~= nil then
		withdraw(d)
	end
	if d.clear and left > 0 and not d.leaving and d.bet == nil and not Raid.Wounds.busy() and not Raid.Traces.busy() then
		local people = {}
		if d.partner ~= nil and exists(d.partner) and not dead(d.partner) and not d.partner_down and not d.partner_free and (d.meet == nil or d.meet.coming == "in") and not Raid.Crew.lead_busy(d.partner) then table.insert(people, d) end
		for _, m in ipairs(Raid.Crew.mates) do
			if m.partner ~= nil and m.with and m.grouped and m.mode == nil and not m.over and not m.partner_down and not m.partner_free and exists(m.partner) and not dead(m.partner)
				and N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", m.partner, false, false, false) ~= true then table.insert(people, m) end
		end
		Raid.Haul.step(d, dt / 1000, me(), d.piles, people, took)
	else
		Raid.Haul.stop()
	end
	if left == 1 and hid and not d.hinted and d.took ~= nil then
		d.hinted = true
		objective("Ещё один есть. Ищи **позади** чего-нибудь поблизости.")
	end
	if left == 0 and not d.leaving then
		d.leaving = true
		objective("Это всё. **Убирайся** отсюда.")
	end
	if left == 0 and d.got ~= nil and Raid.betrayal(d, "loot") then return false end
	if d.bet ~= nil and d.bet.lost and d.took ~= nil and next(d.took) ~= nil then -- у них теперь сумки
		for key, n in pairs(d.took) do Raid.add(key, -n) end
		d.took, d.got = {}, 0
	end
	if d.got ~= nil and WorldNav.dist2d(px, py, d.x, d.y) > 120 then
		-- фургон забирает то, что не влезло в сумки
		local van = Raid.Crew.van()
		if van ~= nil then
			local more = 0
			for key, n in pairs(d.took) do
				local add = math.floor(n * 0.25)
				Raid.add(key, add)
				d.took[key] = n + add
				more += add * Raid.price(key, day)
			end
			d.got += more
			if more > 0 then notify(van.partner_name .. "'s Фургон", "Загрузил остальное: ещё " .. money(more) .. ".") end
		end
		-- напарник берёт пятую часть всего
		local share = 0
		local theirs = Raid.cuts(d, 0)
		if theirs > 0 then
			for key, n in pairs(d.took) do
				local cut = math.floor(n * theirs)
				Raid.add(key, -cut)
				share += cut
			end
		end
		local n = rate(d, c)
		loose_end(d)
		ctx:complete({ pay = 0, worth = d.got, share = share, kills = d.kills, rating = RATINGS[n][1], ghost = n == 1 })
		return true
	end
	return false
end
Raid.VICTIM = "gameplay@interaction_ped@handover@robbery@victim"
-- Продажа: покупатель ждёт на точке встречи. Платит сегодняшнюю цену за всё, что у тебя есть.
-- Они приезжают на машинах, выходят вместе, один говорит, остальные смотрят. Ты передаёшь мешок; он его надевает
-- или кладёт в багажник, и все уезжают.
Raid.BUYERS = require("dirty_work_story").BUYERS
Raid.BAG = "prop_am_con_bag_player_duffle_01a"
Raid.GIVE = "gameplay@interaction_ped@handover@med_duffle@hand@give@default@stand@hold@rh"
Raid.TAKE = "gameplay@interaction_ped@handover@med_duffle@hand@receive@default@stand@hold@lh"
Raid.STOW = "gameplay@interaction_prop@veh_storage@quick_stow@car_sedan@default@duffle@stow@lh"
function Raid.in_car(ped) return N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) == true end
function Raid.seat(i, cars) -- какая машина, какое место: поболтающий едет впереди в первой, и в каждой машине есть водитель
	if i <= 4 then return 1, ({ 0, -1, 1, 2 })[i] end
	if (cars or 3) >= 3 then return if i <= 6 then 2 else 3, if i % 2 == 1 then -1 else 0 end
	return 2, ({ -1, 0, 1, 2 })[i - 4] or 2
end
function Raid.next(q, step)
	q.step, q.t = step, 0
	log("сделка: " .. step)
end
-- Все обратно, и уезжают.
function Raid.load_up(d, q, skip)
	Raid.places(q, d.crew, function(m) return not m.down and exists(m.ped) end)
	for i, m in ipairs(d.crew) do
		if not m.down and i ~= skip and not m.boarding and exists(m.ped) and not Raid.in_car(m.ped) then
			m.boarding = true -- сказано один раз: повторять — значит заставить их мешать друг другу
			N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
			NpcDirector.clear_tasks(m.ped)
			if m.place ~= nil and exists(m.place[1]) then N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", m.ped, m.place[1], -1, m.place[2], 1.6, 1)
			else
				m.walks = true
				NpcDirector.set_ambient_wander(m.ped, { radius = 80 })
			end
		end
	end
end
-- Где каждый из них стоит: номера 2 и 3 у его плеч, остальные разбросаны вокруг спиной к нему.
function Raid.posts(d, q, x, y, z, px, py)
	local a = math.atan2(py - y, px - x) -- к тебе
	for i, m in ipairs(d.crew) do
		if i > 1 and not m.down then
			m.post = nil
			if i > 3 then
				for try = 0, 7 do
					local b = a + math.pi / 2 + (i - 4) * 1.35 + try * 0.5
					local gx, gy = x + math.cos(b) * (6 + i % 3), y + math.sin(b) * (6 + i % 3)
					local gz = Pickup.standable(gx, gy, z, me(), 0.4)
					if gz ~= nil then m.post, m.out = { gx, gy, gz }, b break end
				end
			end
			m.at_post, m.go = false, 0
			m.show = true -- пушка в руке, и это видно
			for _, g in ipairs({ 0x298D4E30, 0x9B877501, 0x5875B5DC }) do
				if N("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", m.ped, g, 0, false) == true then
					N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", m.ped, g, false, 0, false, false)
					break
				end
			end
		end
	end
end
function Raid.watch_over(d, q, dt, x, y, px, py)
	for i, m in ipairs(d.crew) do
		if i > 1 and not m.down and not Raid.in_car(m.ped) then
			m.go = (m.go or 0) - dt
			if m.go <= 0 then
				m.go = 1.2 + i * 0.1
				local gx, gy = coords(m.ped)
				if gx ~= nil then
					local tx, ty, tz = nil, nil, nil
					if m.post ~= nil then tx, ty, tz = m.post[1], m.post[2], m.post[3] else
						-- шаг позади него, по одному с каждой стороны
						local a = math.atan2(py - y, px - x)
						local side = if i % 2 == 0 then 1 else -1
						tx, ty, tz = x - math.cos(a) * 1.2 - math.sin(a) * 1.7 * side, y - math.sin(a) * 1.2 + math.cos(a) * 1.7 * side, select(3, coords(m.ped))
					end
					local far = WorldNav.dist2d(gx, gy, tx, ty)
					if far > (if m.at_post then 1.8 else 0.8) then
						m.at_post = false
						N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", m.ped, tx, ty, tz or 0, 1.0, string.rep("\0", 16), false, 0, -1)
					elseif not m.at_post then
						m.at_post = true
						NpcDirector.clear_tasks(m.ped)
						if m.post ~= nil then
							N("TASK::TASK_TURN_PED_TO_FACE_COORD", "h,v3,i32->", m.ped, gx + math.cos(m.out) * 8, gy + math.sin(m.out) * 8, tz, 60000)
						else
							N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", m.ped, me(), 60000)
						end
					end
				end
			end
		end
	end
end
function Raid.scrap(v)
	if not exists(v) then return end
	local b = buffer.create(16)
	buffer.writestring(b, 0, v)
	N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v, true, true)
	N("VEHICLE::DELETE_VEHICLE", "buf->", b)
end
job:state("sale", {
	on_enter = function(ctx) ctx.data.wait = 0 end,
	on_tick = function(ctx, dt)
		local d, c, player = ctx.data, current, me()
		local q = d.deal
		q.t += dt / 1000
		local ok, px, py, pz = WorldNav.player_coords()
		if not ok then return end
		-- сначала машины, бок о бок, мордами к дороге
		if q.step == "cars" then
			if q.n > q.want then
				-- никто не придёт, кому некуда сесть и уехать домой
				local room = math.max(1, #q.cars) * 4
				q.rest = (q.rest or 0) + dt / 1000
				if q.rest < 1.2 then return end -- дай им усесться
				for i, car in ipairs(q.cars) do
					local b = q.put[i]
					local fine, why = Pickup.steady(car, b[1], b[2], b[3])
					if fine == false and q.moves < 4 then
						log("сделка: машина встала криво (" .. why .. "): в другом месте")
						q.moves += 1
						for _, v in ipairs(q.cars) do Raid.scrap(v) end
						local s = d.hide and d.hide.list and d.hide.list[q.moves + 1]
						if s ~= nil and q.moves < 3 then d.x, d.y, d.z, q.face, q.spots = s.x, s.y, s.z, s.way, s.spots
						else
							local x, y, z, way = Pickup.roadside(d.x, d.y, d.z, q.moves - 3)
							if x ~= nil then d.x, d.y, d.z, q.face, q.spots = x, y, z, way, { { x, y, z } } end
						end
						q.want = math.min(q.want, #(q.spots or { 1 }))
						for _, p in ipairs(d.queue) do p.x, p.y, p.z = d.x + 2, d.y + 2, d.z end
						q.cars, q.put, q.n, q.rest, q.making, d.boats = {}, {}, 1, 0, nil, {}
						return
					end
				end
				while #d.queue > room do table.remove(d.queue) end
				q.men = math.min(q.men, room)
				Raid.next(q, "seats")
				return
			end
			q.making = q.making or { model = pick(q.set[3]) }
			local side = (q.n - 1) * (if q.n % 2 == 0 then 5 else -2.5)
			local cx, cy = d.x - math.sin(q.face) * side, d.y + math.cos(q.face) * side
			local cz = WorldNav.resolve_ground_z(cx, cy, d.z, d.z)
			local bay = if q.spots ~= nil then q.spots[q.n] else nil
			if bay ~= nil then cx, cy, cz = bay[1], bay[2], bay[3] end -- замерено: место есть
			local car = Pickup.park(q.making, q.making.model, cx, cy, cz, q.face - math.pi / 2, dt / 1000, Disguise.near)
			if car ~= nil then
				if car ~= false then
					table.insert(q.cars, car)
					table.insert(q.put, { cx, cy, cz })
					table.insert(d.boats, car)
				end
				q.n, q.making = q.n + 1, nil
			end
			return
		end
		spawn_step(d)
		gear_step(d, dt)
		q.right = (q.right or 0) - dt / 1000
		if q.right <= 0 and q.step ~= "war" then
			q.right = 0.7
			for _, v in ipairs(q.cars) do
				if exists(v) and Raid.Crew.flipped(v) then -- снова на колёсах
					local vx, vy, vz = coords(v)
					N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", v, vx, vy, vz + 0.7, false, false, false, 0.0)
					N("ENTITY::SET_ENTITY_HEADING", "h,f32->", v, q.face - math.pi / 2)
					N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", v, false, 0, false)
					log("сделка: машина на крыше, перевёрнута")
				end
			end
		end
		for i, m in ipairs(d.crew) do
			if not m.placed then
				m.placed = true
				N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
				local n, seat = Raid.seat(i, #q.cars)
				if q.cars[n] ~= nil then N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", m.ped, q.cars[n], seat) end
			end
		end
		local t = d.crew[1]
		if t == nil then
			if #d.queue == 0 and not d.spawning then ctx:fail("Никто не пришёл. Товар у тебя.") end
			return
		end
		d.wait -= dt
		if d.wait <= 0 then
			d.wait = 250
			count_crew(d)
			d.stars = N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player) or 0
			if (d.stars > 0) ~= (d.hot == true) and not d.paid then
				d.hot = d.stars > 0
				objective(if d.hot then "**Отвяжись от копов** прежде чем торговать." else "Встреться с **" .. c.who .. "**.")
			end
		end
		local x, y, z = coords(t.ped)
		local far = if x ~= nil then WorldNav.dist3d(px, py, pz, x, y, z) else 999
		-- выстрелы, или один из ихних внизу: это конец разговорам
		local hurt = false
		for _, m in ipairs(d.crew) do hurt = hurt or m.down end
		if q.step ~= "war" and (hurt or (far < 60 and N("PED::IS_PED_SHOOTING", "h->b", player) == true)) then
			withdraw(d)
			if d.bag ~= nil and not d.paid then Raid.sweep({ d.bag }) d.bag = nil end
			Talk.line(if q.sprung then "setup" else "off", string.upper(c.who))
			d.alarm = true
			for _, m in ipairs(d.crew) do
				if not m.down then
					if Raid.in_car(m.ped) then N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", m.ped, 0, 0) end
					attack(m)
				end
			end
			Raid.next(q, "war")
			objective(if d.paid then "Они стреляют. Убирайся оттуда." else "**Сделка отменена.** Уложи их или уйди.")
			return
		end
		if q.step == "war" then
			local left = 0
			for _, m in ipairs(d.crew) do if not m.down then left += 1 end end
			left += #d.queue
			panel({ "БАНДА " .. c.who, left .. " осталось" })
			if q.t > 4 and q.again == nil then
				q.again = true
				for _, m in ipairs(d.crew) do if not m.down then attack(m) end end -- те, что всё ещё были в машине
			end
			if q.took ~= nil and t.down then
				-- твоя сумка на нём, и их деньги тоже
				if not q.told then
					q.told = true
					objective("**Твоя сумка на теле " .. c.who .. ".** Иди и забери её.")
				end
				if t.gone or offer(d, "loot", function(text) return Prompt.on(t.ped, text) end, "ВЗЯТЬ СУМКУ И ДЕНЬГИ", far < 2.8) then
					withdraw(d)
					local cash = round50(q.total * (0.6 + math.random() * 0.3))
					for k, n in pairs(q.took) do Raid.add(k, math.max(1, math.floor(n * (0.5 + math.random() * 0.3)))) end
					q.took = nil
					pay(cash)
					stats.earned += cash
					stats.kills += d.kills
					save()
					Raid.sweep({ d.bag })
					log("взял обратно: " .. cash)
					notify("Забрал обратно", money(cash) .. " наличными, и большая часть твоего товара. Часть испортилась.")
					ctx:complete({ done = true })
					return
				end
			end
			if left == 0 and q.took == nil then
				if d.paid then ctx:complete({ done = true }) return end
				-- их деньги всё ещё в машине
				local cash = round50((if c.deliver then c.pay else Raid.worth(Raid.held, day)) * 0.4)
				pay(cash)
				stats.earned += cash
				stats.kills += d.kills
				if c.deliver then for _, l in ipairs(c.loot) do Raid.add(l.key, l.n) end end
				save()
				notify("Всё твоё", "Ты снял с них " .. money(cash) .. ", и товар остаётся твоим.")
				ctx:complete({ done = true })
			elseif far > 170 then
				if q.took ~= nil then ctx:fail("Они ушли с твоей сумкой.") elseif d.paid then ctx:complete({ done = true }) else
					if c.deliver then for _, l in ipairs(c.loot) do Raid.add(l.key, l.n) end end
					ctx:fail("Сделка пошла не так. Товар у тебя.")
				end
			end
			return
		end
		if d.bag ~= nil then Raid.watch(d.bag, dt / 1000, false) end
		local boss = string.upper(c.who)
		if q.step == "seats" then
			if #d.crew >= q.men or (q.t > 25 and #d.queue == 0) then
				blips:add_entity_blip(t.ped, { color = WorldNav.COLORS.OBJECTIVE, scale = 0.9 })
				for _, dict in ipairs({ Raid.GIVE, Raid.TAKE, Raid.STOW }) do pcall(vise.anim.request_dict, dict) end
				Raid.next(q, "wait")
			end
		elseif q.step == "wait" then
			if q.t > 1.5 then -- из машин задолго до того как ты там
				for i, m in ipairs(d.crew) do
					if Raid.in_car(m.ped) then N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", m.ped, 0, 0) end
				end
				Raid.next(q, "out")
			end
		elseif q.step == "out" then
			if q.t < 2.6 then return end
			Raid.posts(d, q, x or d.x, y or d.y, z or d.z, px, py)
			Raid.next(q, "talk")
		elseif q.step == "talk" then
			-- он подходит к тебе; остальные следят за этим
			q.go = (q.go or 0) - dt / 1000
			if far > 18 and not q.met then
				if not q.idle then
					q.idle = true
					NpcDirector.set_scenario(t.ped, pick(Raid.ACTS.smoke), { keep_blocking = true, play_enter_anim = false })
				end
			elseif q.go <= 0 then
				if not q.met then
					q.met = true
					NpcDirector.clear_tasks(t.ped)
				end
				q.go = 3.5
				if far > 2.6 and far < 45 then N("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", t.ped, player, -1, 1.5, 1.0) else N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", t.ped, player, 3000) end
			end
			Raid.watch_over(d, q, dt / 1000, x or d.x, y or d.y, px, py)
			if not q.greeted and far < 9 then
				q.greeted = true
				Talk.chat("deal", boss)
			end
			if d.hot or Raid.in_car(player) then
				withdraw(d)
			elseif offer(d, "buyer", function(text) return Prompt.on(t.ped, text) end, if c.deliver then "ОТДАЙ ЭТО" else "ЗАКЛЮЧИТЬ СДЕЛКУ", far < 3) then
				withdraw(d)
				-- лицом к лицу, сумка в руке
				N("ENTITY::SET_ENTITY_HEADING", "h,f32->", player, Raid.facing(px, py, x, y))
				NpcDirector.clear_tasks(t.ped)
				N("TASK::TASK_STAND_STILL", "h,i32->", t.ped, 20000)
				N("ENTITY::SET_ENTITY_HEADING", "h,f32->", t.ped, Raid.facing(x, y, px, py))
				N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", player, 0x5595784F, true, 0, false, false)
				d.bag = { x = px, y = py, z = pz, model = vise.mm3_64(Raid.BAG), t = 0.3, near = Disguise.near, late = 0 }
				d.things = d.things or {}
				table.insert(d.things, d.bag)
				Raid.next(q, "bag")
			end
		elseif q.step == "bag" then
			Raid.watch_over(d, q, dt / 1000, x or d.x, y or d.y, px, py)
			if d.bag.ent ~= nil and not q.held then
				q.held = q.t
				Raid.Hold.on(d.bag.ent, player, "skel_r_hand", 0, 0, -0.5, 0)
			end
			if q.t > 1.3 and (q.held ~= nil or q.t > 4) then
				local gap = if x ~= nil then math.max(0.1, WorldNav.dist2d(px, py, x, y)) else 1
				if gap > 1.35 or gap < 0.9 then -- дистанция передачи
					N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", t.ped, px + (x - px) / gap * 1.1, py + (y - py) / gap * 1.1, z, false, false, true, 0)
					N("ENTITY::SET_ENTITY_HEADING", "h,f32->", t.ped, Raid.facing(x, y, px, py))
				end
				pcall(vise.anim.play, player, Raid.GIVE, "front_rf_enter", { rate = 1, blend_in = 0.15, blend_out = 0.25, auto_request = true })
				pcall(vise.anim.play, t.ped, Raid.TAKE, "front_lf_enter", { rate = 1, blend_in = 0.15, blend_out = 0.25, auto_request = true })
				Raid.next(q, "give")
			end
		elseif q.step == "give" then
			if not q.passed and q.t > 1 then
				q.passed = true
				if d.bag.ent ~= nil then Raid.Hold.on(d.bag.ent, t.ped, "skel_l_hand", 0, 0, -0.5, 0) end
			end
			if q.t > 2.2 and q.trap then
				-- он это взял, и он не собирается за это платить
				q.sprung, q.took, d.alarm = true, table.clone(Raid.held), true
				q.total = Raid.worth(Raid.held, day)
				Raid.empty()
				Raid.Say.say(boss, pick({ "Ладно. Прикончите их!", "Приятно иметь дело. Убейте их.", "Это моё теперь. Роняйте их!" }))
				if d.bag.ent ~= nil then Raid.Hold.on(d.bag.ent, t.ped, "skel_spine3", 0, -0.24, -0.2, 0) end
				NpcDirector.clear_tasks(t.ped)
				for _, m in ipairs(d.crew) do if not m.down then attack(m) end end
				objective("**Это засада!** Убей их и забери свою сумку.")
				log("сделка: обставлено, у них сумка")
				Raid.next(q, "war")
			elseif q.t > 2.2 then
				local total = if c.deliver then c.pay else Raid.worth(Raid.held, day)
				d.paid = true
				pay(total)
				stats.earned += total
				stats.best = math.max(stats.best, total)
				if not c.deliver then Raid.empty() end
				save()
				notify(if c.deliver then "Доставлено" else "Продано", money(total) .. " наличными.")
				log("продано за " .. tostring(total))
				Talk.line("dealt", boss)
				objective("Готово. **Уходи.**")
				Raid.next(q, "after")
			end
		elseif q.step == "after" then
			if q.t < 2.8 then return end
			if q.trunk and q.cars[1] ~= nil and exists(q.cars[1]) then
				Talk.line("trunk", boss)
				Raid.load_up(d, q, 1)
				-- вокруг к задней части
				local lo, hi = buffer.create(16), buffer.create(16)
				N("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", N("ENTITY::GET_ENTITY_MODEL", "h->u64", q.cars[1]), lo, hi)
				q.back = buffer.readf32(lo, 4) - 0.75
				q.bx, q.by, q.bz = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", q.cars[1], 0, q.back, 0)
				NpcDirector.clear_tasks(t.ped)
				N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", t.ped, q.bx, q.by, q.bz, 1.0, string.rep("\0", 16), false, 0, -1)
				Raid.next(q, "trunk")
			else
				Talk.line("worn", boss)
				if d.bag.ent ~= nil then Raid.Hold.on(d.bag.ent, t.ped, "skel_spine3", 0, -0.24, -0.2, 0) end
				Raid.load_up(d, q, nil)
				Raid.next(q, "leave")
			end
		elseif q.step == "trunk" then
			local gap = if x ~= nil then WorldNav.dist2d(x, y, q.bx, q.by) else 0
			if q.open == nil then
				if gap < 1.3 then
					q.open = q.t
					NpcDirector.clear_tasks(t.ped)
					N("ENTITY::SET_ENTITY_HEADING", "h,f32->", t.ped, N("ENTITY::GET_ENTITY_HEADING", "h->f32", q.cars[1]) or 0)
					N("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", q.cars[1], 5, false, false)
				elseif q.t > 14 then
					-- не может добраться: он держит её при себе
					if d.bag.ent ~= nil then Raid.Hold.on(d.bag.ent, t.ped, "skel_spine3", 0, -0.24, -0.2, 0) end
					Raid.load_up(d, q, nil)
					Raid.next(q, "leave")
				end
			else
				local s = q.t - q.open
				if s > 1.2 and not q.stowing then
					q.stowing = true
					pcall(vise.anim.play, t.ped, Raid.STOW, "lf_enter", { rate = 1, blend_in = 0.2, blend_out = 0.25, auto_request = true })
				elseif s > 2.6 and not q.stowed then
					q.stowed = true
					Raid.sweep({ d.bag }) -- в багажнике
				elseif s > 3.6 then
					N("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", q.cars[1], 5, false)
					Raid.load_up(d, q, nil)
					Raid.next(q, "leave")
				end
			end
		elseif q.step == "leave" then
			if d.bag.ent ~= nil and Raid.in_car(t.ped) then N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", d.bag.ent, false) end -- у него на коленях
			local all = true
			for _, m in ipairs(d.crew) do all = all and (m.down or m.walks or Raid.in_car(m.ped)) end
			if q.t > 7 and not all then -- достаточно долго: они внутри
				for _, m in ipairs(d.crew) do
					if not m.down and not m.walks and m.place ~= nil and exists(m.ped) and not Raid.in_car(m.ped) and exists(m.place[1]) then
						NpcDirector.clear_tasks(m.ped)
						N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", m.ped, m.place[1], m.place[2])
					end
				end
			end
			if all or q.t > 8.5 then
				for i, m in ipairs(d.crew) do
					local n, seat = 1, if m.place ~= nil then m.place[2] else nil
					for k, car in ipairs(q.cars) do if m.place ~= nil and car == m.place[1] then n = k end end
					if seat == -1 and Raid.in_car(m.ped) then
						N("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", q.cars[n], true, true, false)
						N("PED::SET_DRIVER_ABILITY", "h,f32->", m.ped, 1.0)
						-- первый ведёт, остальные остаются позади него
						if n == 1 then N("TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", m.ped, q.cars[n], 15, 786603, false)
						else N("TASK::TASK_VEHICLE_FOLLOW", "h,h,h,f32,u32,i32,b->", m.ped, q.cars[n], q.cars[1], 22, 786475, 6 + n * 4, false) end
						N("PED::SET_PED_KEEP_TASK", "h,b->", m.ped, true)
					end
				end
				Raid.next(q, "gone")
			end
		elseif q.step == "gone" then
			if (q.t > 12 and far > 45) or q.t > 26 or far > 90 then ctx:complete({ done = true }) return end
		end
		if d.paid and far > 130 then ctx:complete({ done = true }) end
	end,
})

job:state("fight", {
	on_enter = function(ctx) ctx.data.wait = 0 end,
	on_tick = function(ctx, dt)
		local d, c = ctx.data, current
		spawn_step(d)
		gear_step(d, dt)
		stab_step(d, dt)
		partner_mask(d, true)
		wear_file(d)
		d.clock = (d.clock or 0) + dt / 1000
		Raid.live(d, dt)
		-- нож раньше мешков: это та же кнопка
		if d.behind ~= nil and d.stab == nil and exists(d.behind.ped) then
			if vise.input.just_pressed(TAKEDOWN_KEY) or vise.input.pad_just_pressed("X") or (d.stab_ask ~= nil and Prompt.pressed(d.stab_ask)) then
				local m = d.behind
				d.behind = nil
				Raid.stab_prompt(d, nil)
				stab_start(d, m)
				m.quiet = true
				speak("quiet")
				log("убийство из-за спины: " .. m.role)
			end
		elseif c.raid ~= nil and Raid.step(ctx, d, c, dt) then
			return
		end
		d.wait -= dt
		if d.wait > 0 then return end
		d.wait = 200
		local ok, px, py, pz = WorldNav.player_coords()
		if not ok then return end
		takedown(d, px, py, pz)
		if not d.spoke and d.x ~= nil and WorldNav.dist2d(px, py, d.x, d.y) < 38 then
			d.spoke = true
			speak(if d.partner ~= nil then "team" else "kill")
		end
		-- зона следует за ними, если они бегут, с отставанием в несколько секунд
		d.area_wait = (d.area_wait or 8000) - 200
		if d.area_wait <= 0 then
			d.area_wait = 8000
			for _, m in ipairs(d.crew) do
				if not m.down and (m.role == "target" or Raid.crewed(c)) then
					local x, y, z = coords(m.ped)
					if x ~= nil and d.alarm and WorldNav.dist2d(x, y, d.area_x or 0, d.area_y or 0) > 45 then mark_area(d, x, y, z, 55) end
					break
				end
			end
		end
		-- их машина, припаркована у дороги
		if c.car ~= nil and d.car == nil and #d.crew > 0 then
			if d.car_at == nil then
				d.car_try = (d.car_try or 0) + 1
				local a, far = d.car_try * 0.7, 10 + d.car_try * 1.5
				local x, y = d.x + math.cos(a) * far, d.y + math.sin(a) * far
				if N("PATH::IS_POINT_ON_ROAD", "v3->b", x, y, d.z) == true then d.car_at = { x, y } elseif d.car_try > 40 then d.car = false end
			else
				d.car = make_boat(d, "making_car", c.car[1], d.car_at[1], d.car_at[2], d.z, 200)
			end
		end
		d.stars = math.max(d.stars, N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me()) or 0)
		d.notice = d.notice or 0
		local alive = count_crew(d)
		local pending = #d.queue + (if d.spawning then 1 else 0)

		if (#d.crew == 0 or d.none) and pending == 0 then
			ctx:fail("Они так и не пришли. Задание отменено.")
			return
		end
		if d.stab ~= nil then return end
		if not d.turned and provoked(d, px, py, pz, 0.2) then
			d.turned, d.alarm = true, true
			for _, m in ipairs(d.crew) do
				if m.eye ~= nil and m.blip == m.eye then
					blips:remove_blip(m.blip)
					m.blip = nil
				end
				m.eye = nil
			end
			if c.twist == "quiet" and d.kills == 0 then
    ctx:fail("Они тебя заметили. Клиент хотел тихо, поэтому отмена.")
				return
			end
			for _, m in ipairs(d.crew) do
				if not m.down then
					if m.role == "target" and not m.brave and m.spooked == nil and c.twist ~= "armed" and c.kind ~= "boat" and (c.threat <= 2 or c.kind ~= "hit" or c.snitch ~= nil) then
						m.running = true
						NpcDirector.set_flee_from_player(m.ped)
						objective("**" .. c.who .. "** убегает. Не потеряй его.")
					else
						attack(m)
					end
				end
			end
		end

		if not Raid.crewed(c) then
			local t = d.crew[1]
			for _, m in ipairs(d.crew) do if m.role == "target" then t = m end end
			if t ~= nil and t.role == "target" then
				if not d.labelled then
					d.labelled = true
				end
				if t.down then
					if t.gone then
						ctx:fail(c.who .. " got away.")
					else
						d.range = d.range or t.range
						if d.worn == nil then d.worn = if Disguise.good() then Disguise.kind else nil end
						if d.bet == nil and Raid.still_hot(d, c, px, py) then return end
						finish(ctx)
					end
					return
				end
				local x, y = coords(t.ped)
				local far = if x ~= nil then WorldNav.dist2d(px, py, x, y) else 0
				panel()
				if far > (if c.kind == "long" then 420 else 260) then
					d.lost += 200
					if d.lost > 12000 then
						ctx:fail(c.who .. " got away.")
					end
				else
					d.lost = 0
				end
			elseif pending == 0 then
    ctx:fail("Цель так и не появилась. Задание отменено.")
			end
			return
		end

		if Raid.Crew.driven() then d.was_driven = true end
		if c.raid == nil or not d.clear then
			panel({ c.gang.name, string.format("%d %s", Raid.hostiles(d), if c.raid ~= nil then "враг" else "осталось") })
		else
   panel({ c.gang.name, "Район чист" })
		end
		local off = WorldNav.dist2d(px, py, d.x, d.y)
		-- кто-то, кто возит тебя вокруг, или на минуту уходит оттуда, не бросает её
		if Raid.Wounds.busy() then
   if d.spare == nil and off > 320 then notify("Иди", "Работа подождёт. Вернись, когда они будут в безопасности.") end
			d.spare = 300
		elseif d.spare ~= nil then d.spare -= 0.2 end
		d.gone = if off > 320 and not Raid.Crew.driven() then (d.gone or 0) + 0.2 else 0
		if (d.spare or 0) <= 0 and (off > 1200 or (off > 320 and (d.gone > 20 or not d.was_driven))) then
   ctx:fail("Ты покинул зону.")
			return
		end
		if c.raid ~= nil then
			Raid.morale(d, px, py, pz)
			return
		end
		if alive + pending > 0 then return end
		if c.kind == "wipe" then
			finish(ctx)
		elseif d.wave == 1 then
			d.wave = 2
			local n = 2 + math.ceil(c.threat / 2)
			for i = 1, n do d.around("guard", i, n, 32, true) end
			objective("Подкрепление едет. **Держи угол.**")
		else
			ctx:transition("stash")
		end
	end,
})

job:state("robbery", {
	on_enter = function(ctx) ctx.data.wait = 0 end,
	on_tick = function(ctx, dt)
		local d, c = ctx.data, current
		spawn_step(d)
		if not d.frozen and d.offered == nil then Raid.live(d, dt) end
		d.clock = (d.clock or 0) + dt / 1000
		wear_file(d)
		gear_step(d, dt)
		partner_mask(d, true)
		local t = d.crew[1]
		if t == nil then
			if #d.queue == 0 and not d.spawning then
    ctx:fail("Метка так и не появилась. Задание отменено.")
			end
			return
		end
		if not d.labelled then
			d.labelled = true
		end
		local ok, px, py, pz = WorldNav.player_coords()
		if not ok then return end

		-- что у него есть: на теле, или передано
		local prize = if c.loot ~= nil then "ВЗЯТЬ ЭТО" else "ВЗЯТЬ НАЛИЧНЫЕ"
		local function got()
			withdraw(d)
			if c.loot == nil then finish(ctx) return end
			loose_end(d)
			ctx:complete({ robbed = true, pay = 0, kills = d.kills })
		end
		if t.down and not t.gone then
			local x, y, z = t.x or d.x, t.y or d.y, t.z or d.z
			local near = WorldNav.dist3d(px, py, pz, x, y, z) < 2.6
			if offer(d, "body", function(text) return Prompt.at(x, y, z, text) end, prize, near) then
				got()
				return
			end
		elseif not t.down and not d.frozen and not t.fighting then
			-- твой ствол на нём, достаточно близко: собственная подсказка игры об ограблении
			local x, y, z = coords(t.ped)
			local far = if x ~= nil then WorldNav.dist3d(px, py, pz, x, y, z) else 99
			if far < 12 and aimed_at() == t.ped then
				if offer(d, "stick", function(text) return Prompt.on(t.ped, text, 0, 0, 0.3) end, "ОГРАБИТЬ " .. string.upper(string.match(c.who, "^%S+") or "ЕГО"), true) then
					withdraw(d)
					Raid.stop(t, NpcDirector.clear_tasks)
					if c.twist == "armed" or math.random() < 0.06 + 0.05 * c.threat then
						Talk.line("fight", string.upper(string.match(c.who, "^%S+") or "ЕМУ"))
						arm(d, t.ped, c.threat, false)
						attack(t)
						d.alarm = true
						objective("**" .. c.who .. "** с пушкой. Уложи его.")
					else
						d.frozen, d.froze, d.hand_t = true, true, 0
						Talk.chat("stick", string.upper(string.match(c.who, "^%S+") or "ЕМУ"))
						N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", t.ped, true)
						NpcDirector.clear_tasks(t.ped, true)
						N("TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", t.ped, 60000, me(), -1, 0)
						pcall(vise.anim.request_dict, Raid.VICTIM)
      objective(if far < 3 then "Он передаёт её." else "Руки вверх. **Подойди к нему** и забери.")
					end
				end
			elseif d.offered == "stick" then
				withdraw(d)
			end
		elseif d.frozen and not t.down then
			local x, y, z = coords(t.ped)
			if d.giving == nil then
				d.hand_t += dt / 1000
				if x ~= nil and d.hand_t > 2.2 and WorldNav.dist3d(px, py, pz, x, y, z) < 3 then
					-- отдаёт
					d.giving = 0
					N("ENTITY::SET_ENTITY_HEADING", "h,f32->", t.ped, Raid.facing(x, y, px, py))
					NpcDirector.clear_tasks(t.ped, true)
					local big = c.loot ~= nil and Raid.DRUGS[c.loot[1].key][3] ~= nil
					pcall(vise.anim.play, t.ped, Raid.VICTIM, if big then "close_default_01_rh_stand_bag_hip" else "close_default_01_rh_stand_pocket_front",
						{ rate = 1, blend_in = 0.2, blend_out = 0.25, auto_request = true })
				end
			else
				d.giving += dt / 1000
				if d.giving > 2.2 then
					NpcDirector.clear_tasks(t.ped)
					N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", t.ped, false)
					NpcDirector.set_flee_from_player(t.ped)
					got()
					return
				end
			end
		end

		d.wait -= dt
		if d.wait > 0 then return end
		d.wait = 150
		count_crew(d)
		if t.down then
			if t.gone then
				ctx:fail(c.who .. " got away with the money.")
			elseif not d.told then
				d.told = true
    objective("Забери наличку с **тела** (E).")
			end
			return
		end
		local x, y, z = coords(t.ped)
		if x == nil then return end
		local far = WorldNav.dist3d(px, py, pz, x, y, z)
		panel()
		if far > 220 then
			d.lost += 150
			if d.lost > 10000 then
				ctx:fail(c.who .. " got away with the money.")
			end
			return
		end
		d.lost = 0
		if not d.spoke and far < 25 then
			d.spoke = true
			speak("rob")
		end
	end,
})

job:state("stash", {
	on_enter = function(ctx)
		local d = ctx.data
		d.wait = 0
		blips:add_coord_blip(d.x, d.y, d.z, { color = WorldNav.COLORS.YELLOW, scale = 1.0 })
		hud_label({ d.x, d.y, d.z + 1 }, "Тайник")
  objective("Заложи **тайник** на взрыв (E).")
  panel({ current.place.name, "Уничтожить тайник" })
  ctx:timeout(180000, "Банда вернулась за тайником.")
	end,
	on_tick = function(ctx, dt)
		local d, c = ctx.data, current
		local ok, px, py, pz = WorldNav.player_coords()
		if not ok then return end
		local far = WorldNav.dist3d(px, py, pz, d.x, d.y, d.z)
		if d.fuse == nil then
			if offer(d, "stash", function(text) return Prompt.at(d.x, d.y, d.z + 0.6, text) end, "ЗАЛОЖИТЬ ТАЙНИК", far < 3.2) then
				withdraw(d)
				hud_label(nil)
				d.fuse = STASH_FUSE * 1000
				objective("**Разойдись!**")
			end
			return
		end
		d.fuse -= dt
  panel({ c.place.name, string.format("Взрыв через %d", math.max(0, math.ceil(d.fuse / 1000))) })
		-- никогда не взрывать под игроком: после отсчёта ждёт, пока он отойдёт
		if d.fuse <= 0 and far > STASH_BLAST_SAFE then
			N("FIRE::ADD_EXPLOSION", "v3,i32,f32,b,b,f32->", d.x, d.y, d.z + 0.3, 0, 0.8, true, false, 0.35)
			finish(ctx)
		end
	end,
})

local serial = 0
-- Где может состояться сделка: дворы, склады, гаражи, и переулки вокруг магазинов. Никаких отелей, никаких мотелей.
Raid.shunned = {}
function Raid.quiet_place(px, py, least, most)
	local good, fine = {}, {}
	for _, p in ipairs(PLACES) do
		local far = WorldNav.dist2d(px, py, p[1], p[2])
		if far > least and far < most and not Raid.shunned[p[3]] then
			local public = false
			for _, w in ipairs({ "Motel", "Hotel", "Inn", "Lodge", "Resort", "Cabin", "House", "Office", "Airfield", "Beach", "Mall", "Plaza", "Transformer", "Solar", "Power", "Plant", "Station" }) do public = public or string.find(p[3], w, 1, true) ~= nil end
			if not public then
				if p[5] == "hide" or p[5] == "rough" then table.insert(good, p) elseif p[5] == "corner" or p[5] == "shop" then table.insert(fine, p) end
			end
		end
	end
	local list = if #good > 0 and (#fine == 0 or math.random() < 0.6) then good else fine
	if #list == 0 then return nil end
	local p = pick(list)
	Raid.shunned[p[3]] = true
	local n = 0
	for _ in pairs(Raid.shunned) do n += 1 end
	if n > 12 then Raid.shunned = {} end
	return p
end
function Raid.crew_size()
	local n = 0
	for _ in pairs(choice.mates) do n += 1 end
	return n
end
-- Кто ещё едет, из того, что выбрано в приложении.
-- Почему приятель не может приехать: пара слов для списка, и предложение. nil, когда может.
function Raid.absent(name)
	local w = Raid.Ward.away(name)
	if w ~= nil then return w[1], w[2], w[3] end
	local days = Hired.recovering(name)
 if days ~= nil then return "РАНЕН " .. days .. "Д", "Всё ещё восстанавливается. Вернётся через " .. days .. (if days == 1 then " день." else " дня."), "Ранен" end
	local away = Raid.Crew.away(name)
	if away ~= nil then return "ВНЕ СЕТИ " .. away .. " МИН", "Отдыхает. Вернётся минут через " .. away .. (if away == 1 then "." else ".") , "Вне сети" end
	return nil
end
Hired.away = Raid.absent
-- На задании с тобой, или всё ещё вокруг после него.
function Raid.with_you(name)
	if job:is_running() then
		local d = job:context().data
		if d ~= nil and d.partner_name == name and choice.who > 1 and not d.partner_down then return true end
		for _, m in ipairs(Raid.Crew.mates) do if m.partner_name == name and not m.over and not m.partner_down then return true end end
	end
	return Raid.here(name)
end
Hired.here = function(name) return Raid.with_you(name) or Raid.Ward.away(name) ~= nil end
Raid.Ward = require("dirty_work_ward")
Raid.Ward.log, Raid.Ward.notify, Raid.Ward.day = log, notify, day
Raid.Ward.load()
Raid.Ward.on = {
	snitch = function(c) Hired.remember(c) end,
	stars = function(n) if (N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me()) or 0) < n then N("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", me(), n) end end,
}
Raid.Wounds.saved = function(m) Raid.Ward.add(m.c, m.to[3], N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me())) end
-- Кто видел, как ты это сделал, думает об этом: наёмные доверяют тебе чуть меньше.
Raid.Wounds.seen = function(name)
	local n = 0
	for _, list in ipairs({ Raid.Crew.mates, Raid.Crew.after }) do
		for _, m in ipairs(list) do
			local p = m.person
			if p ~= nil and p.risk ~= nil and not p.friend and m.partner_name ~= name and not m.over then p.risk = math.min(95, p.risk + 6) n += 1 end
		end
	end
 if n > 0 then notify("Твоя банда", "Они это видели. Никто не скажет ни слова.") end
end
function Raid.around_now(name)
	for _, o in ipairs(Raid.Crew.around()) do if o.name == name then return true end end
	return false
end
function Raid.gather(d)
	local list, away = {}, {}
	for i = 2, #PARTNERS do
		local how, who = choice.mates[i], PARTNERS[i]
		if how ~= nil and i ~= choice.who then
			if type(who[2]) == "table" then
				local h = Hired.hire(who)
				table.insert(list, { name = h.name, model = h.model, smart = h.smart, person = h, hired = h, drives = how ~= "ride", ahead = how == "ahead", car = Raid.car_of(i) })
			elseif Raid.absent(who[1]) ~= nil then
				table.insert(away, who[1])
			else
				local h = Hired.person(who)
				table.insert(list, { name = h.name, model = who[2], smart = h.smart, person = h, drives = how ~= "ride", ahead = how == "ahead", car = Raid.car_of(i) })
			end
		end
	end
	if Raid.carry ~= nil then
		for _, p in ipairs(list) do if not p.drives and not Raid.around_now(p.name) then p.drives = true end end
	end
	local own = {}
	for k, p in ipairs(list) do if p.drives and not Raid.around_now(p.name) then table.insert(own, k) end end
	for _, car in ipairs(Raid.carpool(own)) do
		for n = 2, #car do
			list[car[n]].drives, list[car[n]].ahead, list[car[n]].host = false, false, car[1]
		end
	end
	Raid.Crew.gather(d, list)
	for i, m in ipairs(Raid.Crew.mates) do m.person = list[i].person end
	if #list > 0 then
		local names = {}
		for _, p in ipairs(list) do table.insert(names, p.name .. (if p.host ~= nil then " (с " .. list[p.host].name .. ")" elseif p.ahead then " (встретимся там)" elseif p.drives then " (своя машина)" else "")) end
		notify("Твоя банда", table.concat(names, ", ") .. (if #list == 1 then " тоже едет." else " тоже едут."))
		log("банда: " .. table.concat(names, ", "))
	end
 for _, name in ipairs(away) do notify(name, select(2, Raid.absent(name)) or "Пропустит это задание.") end
end
local function start_job(c)
	if choice.who > 1 and c.kind ~= "sell" then
		local name = PARTNERS[choice.who][1]
		local away, why, what = Raid.absent(name)
		if away ~= nil then
			notify(name .. " " .. what, why .. " Возьми другого, или подожди.")
			return false
		end
	end
	if job:is_running() then
		job:abort("replaced")
	end
	Raid.carry = nil
	if not c.deliver then
		local ped, name = Hired.with()
		local want = if choice.who > 1 then Hired.person(PARTNERS[choice.who]).name else nil
		if c.kind == "sell" then -- они просто едут с тобой к покупателю
		elseif ped ~= nil and Hired.staying() and want == name then
			Raid.carry = { ped = ped, name = name }
			Hired.hand_over()
		else
			Hired.let_go()
			local o = if want ~= nil then Raid.Crew.take(want) else nil
			if o ~= nil then Raid.carry = { ped = o.partner, name = want, was = o } end
			if want == nil then Raid.Crew.dismiss() end -- ты идёшь один
		end
	end
	serial += 1
	read_file(c)
	current = c
	log(string.format("начато %s в %s (угроза %d)", c.kind, c.place.name, c.threat))
	return job:start(if choice.who > 1 and c.kind ~= "sell" then "pickup" else "travel", { serial = serial, queue = {}, crew = {}, spawning = false, missing = 0, kills = 0,
		wait = 0, lost = 0, wave = 1, boats = {}, stars = 0, peak = 0 })
end

-- Приложение: страница на собственном экране телефона --------------------------------------------------------------------
local requests = {} -- сделано на следующем тике
Raid.requests = requests
-- Цвета приложения. Твои для изменения: MY COLORS в приложении. GREEN — это слова, HOT — акцент (иконки, полоса, заголовки).
local GREEN, DIM, HOT, DARK, WHITE = { 236, 238, 240 }, { 136, 140, 144 }, { 158, 240, 26 }, { 0, 0, 0 }, { 255, 255, 255 }
local LINE = { 44, 48, 50 }
Raid.GOOD, Raid.FAIR = { 74, 222, 98 }, { 255, 206, 58 }
Raid.RED, Raid.PHOTO = { 255, 72, 72 }, { 30, 33, 36 }
Raid.INK = require("dirty_work_story").INK
Raid.PAPER = { { "ЧЁРНЫЙ", 0, 0, 0 }, { "УГОЛЬ", 20, 22, 25 }, { "ТИХИЙ СИНИЙ", 6, 12, 34 }, { "ЛЕС", 5, 20, 13 }, { "ВИНО", 32, 6, 14 }, { "СЛИВА", 24, 8, 34 }, { "КОРИЧНЕВЫЙ", 28, 17, 8 } }
-- Целые стили: акцент (полоса, заголовки), слова, фон, иконки, и что рисуется вокруг них.
Raid.LOOKS = require("dirty_work_story").LOOKS
Raid.DECOR = { { "НЕТ", "" }, { "ВИС", "vice" }, { "ЗАКАТ", "sunset" }, { "ГИРЛЯНДА", "xmas" }, { "СНЕГ", "snow" }, { "ЛЕТУЧИЕ МЫШИ", "spooky" }, { "КРОВЬ", "blood" }, { "КОРОНА", "king" }, { "НЕОН", "neon" } }
Raid.colors, Raid.decor = { 1, 12, 1, 1 }, "" -- акцент, слова, фон, иконки
Raid.ICO = { 158, 240, 26 }
function Raid.paint()
	local a, t, b, o = Raid.INK[Raid.colors[1]], Raid.INK[Raid.colors[2]], Raid.PAPER[Raid.colors[3]], Raid.INK[Raid.colors[4]]
	for i = 1, 3 do
		HOT[i], GREEN[i], DARK[i], Raid.ICO[i] = a[i + 1], t[i + 1], b[i + 1], o[i + 1]
		WHITE[i] = math.floor(t[i + 1] + (255 - t[i + 1]) * 0.45)
		DIM[i] = math.floor(b[i + 1] * 0.42 + t[i + 1] * 0.58)
		LINE[i] = math.floor(b[i + 1] * 0.8 + t[i + 1] * 0.2)
	end
	Phone.retone()
end
-- За страницей: небо темы, и пара вещей, которые ей принадлежат.
Raid.T = { dusk = { 46, 22, 66 }, red = { 255, 48, 48 }, green = { 50, 210, 90 }, gold = { 255, 205, 60 }, blue = { 70, 150, 255 }, snow = { 120, 140, 160 }, faint = { 60, 74, 92 }, blood = { 150, 8, 14 },
	bat = { 92, 48, 128 }, pump = { 130, 66, 16 }, palm = { 14, 4, 26 }, pink = { 255, 80, 170 }, cyan = { 40, 220, 240 }, crown = { 74, 56, 22 }, sun = { 255, 150, 70 } }
Raid.SKY = { vice = { { 84, 0, 92 }, { 40, 0, 62 }, { 24, 0, 38 } }, sunset = { { 128, 24, 60 }, { 70, 24, 60 }, { 30, 24, 38 } }, neon = { { 0, 24, 40 }, { 0, 0, 24 }, { 30, 0, 34 } } }
function Raid.backdrop()
	local T, how = Raid.T, Raid.decor
	local sky = Raid.SKY[how]
	if sky ~= nil then
		for i = 0, 31 do
			local k = i / 31 * 2
			local p, q, f = sky[if k < 1 then 1 else 2], sky[if k < 1 then 2 else 3], if k < 1 then k else k - 1
			local c = Raid.bands and Raid.bands[how .. i]
			if c == nil then
				Raid.bands = Raid.bands or {}
				c = { math.floor(p[1] + (q[1] - p[1]) * f), math.floor(p[2] + (q[2] - p[2]) * f), math.floor(p[3] + (q[3] - p[3]) * f) }
				Raid.bands[how .. i] = c
			end
			Phone.rect(0, i * 20, 360, 20.4, c)
		end
	end
	if how == "vice" or how == "sunset" then
		-- низкое солнце с полосами сквозь него, и пальмы
		Phone.icon(22, 252, 24, 64, if how == "vice" then T.pink else T.sun)
		Phone.icon(16, 298, 34, 50, T.palm)
		Phone.icon(16, 238, 48, 36, T.palm)
	elseif how == "xmas" or how == "snow" then
		for i = 1, 26 do -- тот же снег каждый раз: он не прыгает
			local x, y, s = (i * 97) % 350, 88 + (i * 151) % 500, 7 + (i * 5) % 9
			Phone.icon(if i % 3 == 0 then 15 else 11, x, y, if i % 3 == 0 then s + 4 else s * 0.35, T.faint)
		end
		if how == "xmas" then
			Phone.icon(19, 304, 40, 42, T.green)
			Phone.icon(6, 319, 34, 12, T.gold)
		else
			Phone.icon(15, 306, 40, 40, T.blue)
		end
	elseif how == "spooky" then
		for i, p in ipairs({ { 230, 36, 34 }, { 268, 58, 22 }, { 196, 200, 54 }, { 150, 330, 40 }, { 226, 430, 46 } }) do Phone.icon(18, p[1], p[2], p[3], if i < 3 then T.bat else T.dusk) end
		Phone.icon(17, 300, 38, 44, T.pump)
	elseif how == "blood" then
		for i = 0, 11 do
			local w, long = 12 + (i * 7) % 11, 6 + (i * 37) % 27
			Phone.rect(i * 31, 0, w, long, T.blood)
			Phone.icon(11, i * 31, long - w / 2, w, T.blood)
		end
		Phone.icon(20 + 1, 316, 46, 26, T.blood)
	elseif how == "king" then
		Phone.icon(20, 296, 36, 46, T.crown)
		Phone.icon(20, 110, 300, 150, { 40, 27, 12 })
	elseif how == "neon" then
		Phone.icon(14, 300, 44, 40, T.pink)
		Phone.rect(2, 2, 3, 636, T.cyan)
		Phone.rect(355, 2, 3, 636, T.pink)
	end
end
-- Под заголовком: линия, или гирлянда огоньков.
function Raid.title_line()
	local T = Raid.T
	if Raid.decor ~= "xmas" then Phone.rect(12, 83, 336, 1.5, HOT) return end
	Phone.rect(12, 81, 336, 1.2, LINE)
	for i = 0, 13 do Phone.icon(11, 14 + i * 25, 80 + (i % 2) * 1.5, 7, ({ T.red, T.green, T.gold, T.blue })[i % 4 + 1]) end
end
do
	local raw = vise.storage.get("colors")
	if type(raw) == "string" then
		local a, t, b, o, how = string.match(raw, "^(%d+),(%d+),(%d+),(%d+),(%a*)$")
		a, t, b, o = tonumber(a), tonumber(t), tonumber(b), tonumber(o)
		if a ~= nil and Raid.INK[a] ~= nil and Raid.INK[t] ~= nil and Raid.PAPER[b] ~= nil and Raid.INK[o] ~= nil then Raid.colors, Raid.decor = { a, t, b, o }, how end
	end
	Raid.paint()
end
function Raid.theme()
	for _, l in ipairs(Raid.LOOKS) do
		if l[2] == Raid.colors[1] and l[3] == Raid.colors[2] and l[4] == Raid.colors[3] and l[5] == Raid.colors[4] and l[6] == Raid.decor then return l[1] end
	end
	return "СВОЙ"
end
function Raid.recolor(k, n)
	if k ~= nil then Raid.colors[k] = n end
	vise.storage.set("colors", table.concat(Raid.colors, ",") .. "," .. Raid.decor)
	Raid.paint()
	Raid.painted = true
end
local app = { open = false, view = "home", sel = 1, back = {}, dirty = true, t = 0, lost = 0, hold = {} }
local rows = {} -- что можно выбрать на этой странице: { y, h, act }

-- Столько строк сколько влезает: когда нужно больше, буквы становятся чуть меньше. Никогда не обрезать.
function Raid.fitted(text, width, size, most)
	local s = size
	local out = Phone.wrap(text, width, s)
	while #out > most and s > 11 do
		s -= 1
		out = Phone.wrap(text, width, s)
	end
	return out, s
end
local function go(view, arg)
	table.insert(app.back, { app.view, app.arg, app.sel })
	app.view, app.arg, app.sel, app.dirty = view, arg, 1, true
end
local function go_back()
	local b = table.remove(app.back)
	if b == nil then
		app.open = false
	else
		app.view, app.arg, app.sel, app.dirty = b[1], b[2], b[3], true
	end
end
local function jobs_of(kind)
	local out, best = {}, 0
	for _, c in ipairs(board) do
		if c.kind == kind or (kind == "home" and c.invade) then
			table.insert(out, c)
			best += c.best
		end
	end
	return out, best
end
-- Строка которую можно выбрать: яркий бар с тёмными словами когда она выбранная.
-- Одна из нарисованных иконок, или дом: тот сделан из нескольких полосок.
function Raid.icon(n, x, y, size, c)
	if n ~= -1 then Phone.icon(n, x, y, size, c) return end
	for i = 0, 7 do
		local w = size * (0.12 + i * 0.115)
		Phone.rect(x + (size - w) / 2, y + size * (0.08 + i * 0.05), w, size * 0.052, c)
	end
	Phone.rect(x + size * 0.17, y + size * 0.48, size * 0.66, size * 0.14, c)
	Phone.rect(x + size * 0.17, y + size * 0.62, size * 0.24, size * 0.3, c)
	Phone.rect(x + size * 0.59, y + size * 0.62, size * 0.24, size * 0.3, c)
end
local function row(y, h, left, right, act, icon)
	table.insert(rows, act)
	local on = #rows == app.sel
	local c = if on then DARK else GREEN
	if on then Phone.round(12, y, 336, h, HOT, 7) end
	local x = 20
	if icon ~= nil then
		Raid.icon(icon, 20, y + (h - 21) / 2, 21, if on then DARK else Raid.ICO)
		x = 54
	end
	local size = math.min(27, h - 2)
	local used = 0
	if right == ">" or right == nil or (on and icon ~= nil and string.sub(right, 1, 1) ~= "$") then
		if on or right == ">" then
			Phone.icon(10, 326, y + (h - 13) / 2, 13, c)
			used = 20
		end
	else
		right = string.gsub(right, "  >$", "")
		used = Phone.text(340, y + (h - size) / 2, right, if on then DARK else WHITE, size, "right", 170) + 10
	end
	Phone.text(x, y + (h - size) / 2, left, c, size, nil, 340 - x - used)
end
local function head(title)
	-- собственная полоска телефона сверху: сигнал, время, батарея
	local hour, minute = N("CLOCK::GET_CLOCK_HOURS", "->i32"), N("CLOCK::GET_CLOCK_MINUTES", "->i32")
	Phone.icon(8, 18, 13, 17, WHITE)
	if type(hour) == "number" and type(minute) == "number" then Phone.text(180, 9, string.format("%02d:%02d", hour, minute), WHITE, 25, "center") end
	Phone.icon(9, 320, 10, 23, WHITE)
	Phone.icon(0, 14, 40, 36, Raid.ICO)
	Phone.text(60, 33, title, WHITE, 45, nil, 284)
	Raid.title_line()
end
local function pair(y, left, right, c)
	local used = Phone.text(344, y - 1, right, c or GREEN, 23, "right", 230)
	Phone.text(16, y - 1, left, DIM, 23, nil, 318 - used)
end
-- Что делают две кнопки. text: "ENTER открыть  BACKSPACE назад"
local function foot(text) Keys.foot(Phone, text, { line = LINE, white = WHITE, ink = GREEN }) end

local views = {}
function views.colors()
	head("МОИ ЦВЕТА")
	local y, match = 92, nil
	for i, l in ipairs(Raid.LOOKS) do
		if l[2] == Raid.colors[1] and l[3] == Raid.colors[2] and l[4] == Raid.colors[3] and l[5] == Raid.colors[4] and l[6] == Raid.decor then match = i end
	end
	row(y, 36, "ТЕМА", if match ~= nil then Raid.LOOKS[match][1] else "СВОЙ", function()
		local l = Raid.LOOKS[(match or 0) % #Raid.LOOKS + 1]
		Raid.colors, Raid.decor = { l[2], l[3], l[4], l[5] }, l[6]
		Raid.recolor()
	end)
	y += 46
	for _, part in ipairs({ { "АКЦЕНТ", Raid.INK, 1 }, { "ИКОНКИ", Raid.INK, 4 }, { "ТЕКСТ", Raid.INK, 2 }, { "ФОН", Raid.PAPER, 3 } }) do
		local list, k = part[2], part[3]
		row(y, 31, part[1], list[Raid.colors[k]][1], function() Raid.recolor(k, Raid.colors[k] % #list + 1) end)
		-- все цвета, что есть, твой — крупнее
		local wide = 336 / #list
		for i, c in ipairs(list) do
			local size = if i == Raid.colors[k] then 22 else 13
			Raid.dots = Raid.dots or {}
			Raid.dots[c] = Raid.dots[c] or { c[2], c[3], c[4] }
			if k == 3 then Phone.icon(11, 12 + (i - 0.5) * wide - size / 2 - 1.5, y + 47 - size / 2 - 1.5, size + 3, DIM) end
			Phone.icon(11, 12 + (i - 0.5) * wide - size / 2, y + 47 - size / 2, size, Raid.dots[c])
		end
		y += 68
	end
	local at = 1
	for i, p in ipairs(Raid.DECOR) do if p[2] == Raid.decor then at = i end end
	row(y, 31, "ОФОРМЛЕНИЕ", Raid.DECOR[at][1], function()
		Raid.decor = Raid.DECOR[at % #Raid.DECOR + 1][2]
		Raid.recolor()
	end)
	y += 42
	Phone.rect(12, y, 336, 1.5, LINE)
	Phone.icon(6, 16, y + 11, 24, Raid.ICO)
	Phone.text(48, y + 8, "КАК ЭТО ВЫГЛЯДИТ", GREEN, 27)
	Phone.text(344, y + 8, "$12,500", WHITE, 27, "right")
	Phone.text(16, y + 38, "МЕЛКИЙ ШРИФТ", DIM, 23)
	Phone.text(344, y + 38, "ЗАГОЛОВОК", HOT, 23, "right")
	foot("ENTER изменить  BACKSPACE назад")
end
function views.settings()
	Keys.page({ head = head, row = row, foot = foot, theme = Raid.theme(), colors = function() go("colors") end, sel = function() return app.sel end,
		flat = function() return choice.flat end, flip = function()
			choice.flat = not choice.flat
			vise.storage.set("flat", if choice.flat then "1" else "0")
		end, progress = function() go("progress") end }, Phone, { line = LINE, dim = DIM, ink = GREEN, hot = HOT })
end
function views.progress()
	Raid.Saves.page({ head = head, row = row, foot = foot, sel = function() return app.sel end, busy = function() return job:is_running() end, again = Raid.again }, Phone, { line = LINE, dim = DIM, ink = GREEN })
end
function views.home()
	head("ГРЯЗНАЯ РАБОТА")
	local total = 0
	for _, c in ipairs(board) do total += c.best end
	local w = Phone.text(16, 87, "ДЕНЬ " .. day, WHITE, 24)
	Phone.text(30 + w, 87, #board .. " ЗАДАНИЙ", DIM, 24)
	Phone.text(344, 87, "ДО " .. money(total), HOT, 24, "right")
	local y = 114
	local step = if current ~= nil and #Hired.snitches > 0 then 23 elseif current ~= nil or #Hired.snitches > 0 then 25 else 27
	if current ~= nil then
		row(y, step - 1, "НА ЗАДАНИИ", money(current.best), function() go("job", current) end, ICON[current.kind])
		y += step
	end
	local ch = STORY[stats.story + 1]
	row(y, step - 1, "СЮЖЕТ", if ch ~= nil then (stats.story + 1) .. "/" .. #STORY else "ПРОЙДЕН", function()
		if ch ~= nil then go("job", story_contract()) end
	end, 6)
	y += step
	local shown = table.clone(ORDER)
	table.insert(shown, 1, "home")
	for _, kind in ipairs(shown) do
		local list = jobs_of(kind)
		row(y, step - 1, GROUP[kind], tostring(#list), function() go("list", kind) end, ICON[kind])
		y += step
	end
	row(y, step - 1, "МОЙ ТАЙНИК", money(Raid.worth(Raid.held, day)), function() go("stash") end, 2)
	y += step
	row(y, step - 1, "БЕЗОПАСНЫЕ ДОМА", nil, function() go("houses") end, ICON.home)
	y += step
	row(y, step - 1, "МОЯ ТЕРРИТОРИЯ", money(stats.owed), function() go("turf") end, 3)
	local hunted = #Hired.snitches
	if hunted > 0 then
		y += step
		row(y, step - 1, "ДОНОСЧИКИ", tostring(hunted), function() go("snitches") end, 1)
	end
	y += step
	row(y, step - 1, "НАСТРОЙКИ", nil, function() go("settings") end, 13)
	y += step + 4
	Phone.rect(12, y, 336, 1.5, LINE)
	y += 6
	local name, _, next_at = rank()
	if Disguise.kind ~= nil then
		pair(y, "НА ТЕБЕ", string.upper(Disguise.label) .. (if Disguise.blown then " ПРОБЛЕМА" else " " .. math.floor(Disguise.cover) .. "%"), HOT)
	else
		Phone.text(16, y - 1, "РАНГ", HOT, 23)
		Phone.text(344, y - 1, string.upper(name), HOT, 23, "right")
	end
	pair(y + 22, "ЦЕЛЕЙ УСТРАНЕНО", tostring(stats.kills))
	pair(y + 44, "СДЕЛАНО / ПРОВАЛЕНО", stats.jobs .. " / " .. stats.failed)
	if hunted == 0 or current == nil then pair(y + 66, "ЗАРАБОТАНО", money(stats.earned)) end
	if false then
		pair(y + 88, "СЛЕДУЮЩИЙ РАНГ", if next_at ~= nil then (next_at - stats.jobs) .. " ЗАДАНИЙ" else "ВЕРШИНА")
	end
	foot("ENTER открыть   BACKSPACE выход")
end
function views.list()
	local list, best = jobs_of(app.arg)
	head(GROUP[app.arg])
	pair(88, #list .. " ОТКРЫТО", "ДО " .. money(best), HOT)
	local _, px, py = WorldNav.player_coords()
	-- столько влезает, остальные по мере прокрутки
	local fit, tall = 6, 72
	local first = math.clamp(math.min(app.sel, #list) - 3, 1, math.max(1, #list - fit + 1))
	local y = 118
	for i, c in ipairs(list) do
		local open_it = function() go("job", c) end
		if i < first or i >= first + fit then
			table.insert(rows, open_it)
		else
			row(y, 28, if Raid.crewed(c) then c.gang.name else c.who, money(c.best), open_it, ICON[c.kind])
			Phone.text(54, y + 27, c.place.name, DIM, 19, nil, 280)
			local note = string.format("%.1f миль, угроза %d/5", WorldNav.dist2d(px or 0, py or 0, c.place.x, c.place.y) / 1609, c.threat)
			local used = Phone.text(54, y + 46, note, DIM, 19)
			local more = if app.arg == "home" then (if c.raid ~= nil then "ограбление, тайник" elseif c.kind == "hit" then "устранение" else "зачистка") elseif c.invade then "вторжение в дом" elseif c.raid ~= nil then "тайник" elseif c.kind == "rob" then "ограбление" else nil
			if c.twist ~= nil then more = (if more ~= nil then more .. ", " else "") .. string.lower(TWISTS[c.twist][1]) end
			if Raid.team(c) ~= nil then more = (if more ~= nil then more .. ", " else "") .. Raid.team(c) end
			if more ~= nil then Phone.text(340, y + 46, more, GREEN, 19, "right", 276 - used) end
			y += tall
		end
	end
	if #list > fit then -- где ты в этом списке
		Phone.rect(352, 122, 3, fit * tall - 8, LINE)
		Phone.rect(352, 122 + (fit * tall - 8) * (first - 1) / #list, 3, (fit * tall - 8) * fit / #list, HOT)
	end
 if #list == 0 then Phone.text(16, y, "Ничего в радиусе " .. MILES .. " миль от тебя.", DIM, 20) y += 30 end
	row(y + 2, 30, "НОВЫЕ ЗАДАНИЯ", nil, function() table.insert(requests, "refresh") end)
	foot("ENTER открыть  BACKSPACE назад")
end
-- Кого находит пинг: цель, или кто ближе всего, когда это целая банда. Второе значение: тайник, когда никого не осталось.
function Raid.ping_who(px, py)
	if current == nil or not job:is_running() then return nil end
	local d = job:context().data
	local best, near = nil, 1e9
	for _, m in ipairs(d.crew or {}) do
		if not m.down and exists(m.ped) then
			local x, y = coords(m.ped)
			local far = if x ~= nil then WorldNav.dist2d(px, py, x, y) else 1e9
			if not Raid.crewed(current) then far = if m.role == "target" or m.role == "mark" then 0 else 1e9 end
			if far < near then best, near = m, far end
		end
	end
	if best ~= nil then return best end
	if Raid.crewed(current) and #(d.queue or {}) == 0 and not d.spawning then
		for _, p in ipairs(d.piles or {}) do
			if not p.taken then return nil, p end
		end
	end
	return nil
end
function Raid.ping_state()
	if current == nil or not job:is_running() then return nil end
	for _, m in ipairs(job:context().data.crew or {}) do
		if m.blip ~= nil and m.blip ~= m.eye and not m.down then return "ВКЛ" end
	end
	return nil
end
function Raid.ping()
	local c = current
	if c == nil or not job:is_running() then return end
	local ok, px, py, pz = WorldNav.player_coords()
	if not ok then return end
	local d = job:context().data
	local m, pile = Raid.ping_who(px, py)
	local x, y, z
	if m ~= nil then x, y, z = coords(m.ped) elseif pile ~= nil then x, y, z = pile.x, pile.y, pile.z end
	if x == nil then
		local far = WorldNav.dist2d(px, py, c.place.x, c.place.y)
		if #d.crew == 0 or #(d.queue or {}) > 0 then
			d.ping_wait = true
   notify("Поиск", if far > SPAWN_AT then "Иди к " .. c.place.name .. ". Точное место появится на карте, когда подойдёшь ближе." else "Подожди. Точное место скоро появится на карте.")
		else
   notify("Нет сигнала", "Здесь больше ничего нет.")
		end
		return
	end
	if m ~= nil then
		for _, o in ipairs(d.crew) do -- по одному, и маркер движется с ними
			if o.blip ~= nil and (o.blip ~= o.eye or o == m) then
				blips:remove_blip(o.blip)
				o.blip = nil
			end
		end
		m.blip = blips:add_entity_blip(m.ped, { color = WorldNav.COLORS.RED, scale = 1.2 })
		d.pinged, d.ping_wait = true, nil
		if d.area ~= nil then -- грубый круг отработал своё
			blips:remove_blip(d.area)
			d.area = nil
		end
	else
		if d.pile_blip ~= nil then blips:remove_blip(d.pile_blip) end
		d.pile_blip = blips:add_coord_blip(x, y, z, { color = WorldNav.COLORS.YELLOW, scale = 1.0 })
	end
	local a = math.deg(math.atan2(x - px, y - py)) % 360
	local way = ({ "север", "северо-восток", "восток", "юго-восток", "юг", "юго-запад", "запад", "северо-запад" })[math.floor((a + 22.5) / 45) % 8 + 1]
	local up = z - pz
	notify(if m ~= nil then "Цель отмечена" else "Тайник отмечен", string.format("%d м на %s%s. Отмечено на карте.", math.floor(WorldNav.dist2d(px, py, x, y)), way,
		if up > 2.5 then ", выше тебя" elseif up < -2.5 then ", ниже тебя" else ""))
	log(string.format("пингануто %s на %d м, маркер %s", if m ~= nil then m.role else "тайник", math.floor(WorldNav.dist2d(px, py, x, y)), tostring(if m ~= nil then m.blip else d.pile_blip)))
end
local function same_job(c)
	return current ~= nil and (current == c or (c.story ~= nil and current.story == c.story))
end
local function cycle(key, list)
	return function() choice[key] = choice[key] % #list + 1 end
end
-- Люди с прошлого задания, которые ещё рядом, уже заполненные для следующего. Добавь кого-нибудь, или оставь как есть.
function Raid.survivors()
	local names, sign = {}, ""
	if job:is_running() then return names, sign end
	local ped, name = Hired.with()
	if ped ~= nil and Hired.staying() then table.insert(names, { name = name, lead = true }) end
	for _, o in ipairs(Raid.Crew.around()) do table.insert(names, o) end
	for _, o in ipairs(names) do sign ..= o.name .. (if o.drives then "+" else "-") end
	return names, sign
end
function Raid.fill_in()
	local names, sign = Raid.survivors()
	if #names == 0 then Raid.filled = nil return 0 end
	if Raid.filled ~= sign then
		Raid.filled = sign
		choice.who, choice.mates = 1, {}
		for _, o in ipairs(names) do
			local found = false
			for i = 2, #PARTNERS do found = found or Hired.person(PARTNERS[i]).name == o.name end
			for i = 2, #PARTNERS do
				-- другой занял их номер тем временем: они всё ещё с тобой, так что номер снова их
				if not found and o.person ~= nil and type(PARTNERS[i][2]) == "table" and not Raid.here(Hired.person(PARTNERS[i]).name) then
					found = true
					Hired.waiting[PARTNERS[i][1]] = o.person
				end
				if Hired.person(PARTNERS[i]).name == o.name then
					if choice.who == 1 then choice.who = i else choice.mates[i] = if o.drives then "drive" else "ride" end
				end
			end
		end
	end
	return #names
end
function views.job()
	local c = app.arg
	head(if c.title ~= nil then c.title else string.upper(KIND[c.kind]))
	Phone.text(16, 86, if Raid.crewed(c) then (if c.story then c.who else c.gang.name) else c.who, HOT, 27, nil, 328)
	Phone.text(16, 112, (if c.raid ~= nil then c.raid.scene .. ", " elseif c.role ~= nil then c.role .. ", " else "") .. (if c.at ~= nil then c.at .. " " else "") .. c.place.name, GREEN, 20, nil, 328)
	local y = 136
	for i, line in ipairs(Phone.wrap(c.why, 326, 19)) do
		if i > (if c.raid ~= nil then 4 else 3) then break end
		Phone.text(16, y, line, DIM, 19)
		y += 18
	end
	y = 214
	if c.raid ~= nil then
		pair(y, "НАВОДКА ОТ", string.upper(c.raid.from), WHITE)
		pair(y + 21, "БАНДА", "ОКОЛО " .. c.targets .. (if Raid.team(c) ~= nil then ", " .. string.upper(Raid.team(c)) else ""))
		pair(y + 42, "УГРОЗА", c.threat .. "/5" .. (if c.twist ~= nil then " " .. TWISTS[c.twist][1] else ""))
		local names = {}
		for key in pairs(c.raid.bag) do table.insert(names, string.lower(Raid.name(key))) end
		table.sort(names)
		local held, small = Raid.fitted("В тайнике: " .. table.concat(names, ", "), 326, 20, 2)
		for i, line in ipairs(held) do
			if i < 3 then Phone.text(16, y + 46 + i * 20, line, HOT, small) end
		end
		pair(y + 106, "ТЕБЕ ЗАПЛАТЯТ", "КОГДА ПРОДАШЬ ЭТО")
	elseif c.loot ~= nil then
		pair(y, "НЕСЁШЬ", "", WHITE)
		local loot, small = Raid.fitted(string.upper(Raid.list(c.loot)), 326, 21, 2)
		for i, line in ipairs(loot) do
			if i < 3 then Phone.text(16, y + i * 21, line, HOT, small) end
		end
		pair(y + 66, "УГРОЗА", c.threat .. "/5" .. (if c.twist ~= nil then " " .. TWISTS[c.twist][1] else ""))
		pair(y + 87, "ДЛЯ КОГО", if c.client ~= nil then string.upper(c.client) else "ДЛЯ СЕБЯ", WHITE)
  Phone.text(16, y + 108, if c.client ~= nil then "Ограбь его, потом принеси им." else "Ограбь его. Забери или продай.", DIM, 19)
	else
	pair(y, "ЦЕЛЬ/ОХРАНА", (if c.kind == "rob" then "0" else tostring(c.targets)) .. " / " .. c.guards)
	pair(y + 21, "УГРОЗА", c.threat .. "/5" .. (if Raid.team(c) ~= nil then ", " .. string.upper(Raid.team(c)) else ""))
	pair(y + 42, "ОПЛАТА", money(c.pay))
	pair(y + 63, "БОНУС ПРИРАКОМ", "+" .. money(c.best - c.extra - c.pay))
	if c.goal ~= nil then
		pair(y + 84, "ЦЕЛЬ БОНУСА", "+" .. money(c.extra))
		Phone.text(16, y + 104, GOALS[c.goal][1], HOT, 20)
	end
	if c.twist ~= nil then Phone.text(16, 194, TWISTS[c.twist][1] .. ": " .. TWISTS[c.twist][2], HOT, 17) end
	end
	local best = if choice.who > 1 then round50(c.best * (1 - PARTNER_CUT - Raid.crew_size() * 0.1)) else c.best
	Phone.rect(12, y + 130, 336, 1.5, LINE)
	pair(y + 134, if c.raid ~= nil then "СЛУХ, СТОИТ" else "МОЖЕШЬ ЗАРАБОТАТЬ", (if c.raid ~= nil then "~" else "") .. money(best), HOT)
	y = 378
	if c.model ~= nil then
		row(y, 27, "ЦЕЛЬ", ">", function() go("who", c) end, 1)
		y += 29
	end
	if same_job(c) then
		if c.kind ~= "sell" then
			row(y, 30, if Raid.crewed(c) then "МЕТКА БЛИЖАЙШЕГО ВРАГА" else "МЕТКА ЦЕЛИ", Raid.ping_state(), function() table.insert(requests, "ping") end)
			y += 34
		end
		if #Raid.Crew.drivers() > 0 then
			row(y, 30, "ТВОИ ВОДИТЕЛИ", ">", function() go("drivers") end)
			y += 34
		end
		row(y, 30, "БРОСИТЬ ЭТО ЗАДАНИЕ", nil, function() table.insert(requests, "drop") end)
		if c.deliver then row(y + 34, 30, "ОСТАВИТЬ СЕБЕ", nil, function() table.insert(requests, "keep") end) end
	else
		local still = Raid.fill_in()
		row(y, 27, "НАПАРНИК", Hired.label(PARTNERS[choice.who]), function()
			choice.who = choice.who % #PARTNERS + 1
			choice.mates[choice.who] = nil
			if choice.who == 1 then choice.mates = {} end
		end)
		y += 29
		row(y, 27, if still > 0 then "ДОБАВИТЬ В БАНДУ" else "ВОЗЬМИ БАНДУ", (if choice.who == 1 then "ТОЛЬКО Я" else (Raid.crew_size() + 1) .. " ИЗ " .. Raid.Crew.MOST) .. "  >", function() go("crew", c) end)
		y += 29
		if choice.who > 1 then
			row(y, 27, "ИХ ОРУЖИЕ", GUNS[choice.gun][1], cycle("gun", GUNS))
			row(y + 29, 27, "ИХ ЛИЦО", MASKS[choice.mask][1], cycle("mask", MASKS))
			y += 58
		end
		row(y + 4, 30, if current ~= nil then "ПЕРЕКЛЮЧИТЬСЯ НА ЭТО" elseif still > 0 and choice.who > 1 then "ПРОДОЛЖИТЬ С БАНДОЙ" else "ВЗЯТЬ ЗАДАНИЕ", if still > 0 and current == nil and choice.who > 1 then still .. " ТУТ" else nil, function() table.insert(requests, c) end)
	end
	foot("ENTER / BACKSPACE")
end
-- Досье на цель: считано у самого человека, которого ты найдёшь.
-- Картинка цели, нарисованная по тому, что о ней известно: кожа, волосы, лицо, телосложение, возраст и тип одежды, в которой она была.
-- Цвета одежды — это оценка: люди переодеваются.
Raid.SKINS = { ["Белый, светлая кожа"] = { 238, 200, 172 }, ["Белый, загорелая кожа"] = { 220, 172, 136 }, ["Оливковая или смуглая кожа"] = { 200, 152, 114 },
 ["Коричневая кожа"] = { 146, 98, 68 }, ["Черный, тёмная кожа"] = { 98, 66, 48 } }
Raid.CLOTH = { { 70, 110, 160 }, { 222, 222, 226 }, { 60, 64, 72 }, { 150, 60, 54 }, { 92, 120, 84 }, { 196, 176, 136 }, { 120, 150, 176 }, { 84, 70, 110 } }
Raid.DARKER = { { 44, 48, 60 }, { 84, 58, 42 }, { 58, 66, 52 }, { 62, 62, 66 } }
function Raid.sketch(c)
	local SKINS, CLOTH, DARKER = Raid.SKINS, Raid.CLOTH, Raid.DARKER
	local f, seed = c.file, 0
	for i = 1, #c.who do seed = (seed * 31 + string.byte(c.who, i)) % 99991 end
	local age = if string.find(c.look[2] or "", "60") then 2 elseif string.find(c.look[2] or "", "20") then 0 else 1
	local heavy = if string.find(c.look[3] or "", "Крупное") then 1 else 0
	local face, wore = string.lower(if f ~= nil then f.face or "" else ""), string.lower(if f ~= nil then f.wore or "" else "")
	local function has(text, word) return string.find(text, word, 1, true) ~= nil end
	local skin = SKINS[if f ~= nil then f.skin or "" else ""] or { 200, 152, 114 }
	local dark = skin[1] < 160
	local hair = if age == 2 then { 186, 186, 188 } elseif dark then { 34, 28, 26 } else ({ { 72, 48, 32 }, { 46, 34, 28 }, { 110, 76, 46 }, { 36, 30, 28 } })[seed % 4 + 1]
	local cloth, coat = CLOTH[seed % #CLOTH + 1], DARKER[seed % #DARKER + 1]
	local suit, jacket = has(wore, "костюм") or has(wore, "пиджак"), has(wore, "куртка") or has(wore, "жилет")
	local top = if suit then 6 elseif jacket then 3 elseif has(wore, "худи") or has(wore, "свитер") then 4 elseif has(wore, "поло") then 2 elseif has(wore, "футболка") or has(wore, "джерси") then 0
		elseif has(wore, "майка") then 5 else 1
	local low = if has(wore, "шорты") or has(wore, "юбка") then 2 elseif has(wore, "карго") then 1 else 0
	local legs = if suit then coat elseif has(wore, "джинсы") then { 62, 82, 124 } elseif low == 2 then { 186, 168, 136 } elseif low == 1 then { 104, 104, 78 } else { 74, 72, 76 }
	local out = { { body = heavy, c = skin }, { body = if has(wore, "ботинки") then 23 else 22, c = if has(wore, "ботинки") then { 84, 60, 44 } else { 232, 232, 232 } }, { body = 16 + low * 2 + heavy, c = legs } }
	if suit or jacket then table.insert(out, { body = (if suit or has(wore, "рубашка") then 4 else 2) + heavy, c = { 238, 238, 238 } }) end
	table.insert(out, { body = 2 + top * 2 + heavy, c = if suit or jacket or top == 4 then coat else cloth })
	table.insert(out, { head = age, c = { 255, 255, 255 } })
	for _, w in ipairs({ { "борода", 9 }, { "щетина", 10 }, { "усы", 11 } }) do
		if has(face, w[1]) then table.insert(out, { head = w[2], c = hair }) end
	end
	local hat = has(face, "шляпа") or has(face, "кепка") or has(face, "визор")
	local style = if has(face, "дреды") then 6 elseif has(face, "косички") or has(face, "плетёнки") then 7 elseif has(face, "хвост") then 8 elseif has(face, "под ноль") then 4
		elseif has(face, "кудрявые") then (if hat then nil else 5) elseif has(face, "лыс") or hat then nil else 3
	if style ~= nil then table.insert(out, { head = style, c = hair }) end
	if has(face, "солнечные очки") then table.insert(out, { head = 13, c = { 255, 255, 255 } }) elseif has(face, "очки") then table.insert(out, { head = 12, c = { 255, 255, 255 } }) end
	if hat then table.insert(out, { head = 14, c = CLOTH[(seed + 3) % #CLOTH + 1] }) end
	if f == nil then
		for _, q in ipairs(out) do q.c = { 20, 44, 36 } end -- только контур пока кто-то на него не посмотрел
	end
	return out
end
-- Досье на цель: считано у самого человека, которого ты найдёшь.
function views.who()
	local c = app.arg
	local f = c.file
	read_file(c)
	local waiting = f == nil and ((c.file_tries or 0) < 6 or reading == c)
	head("ЦЕЛЬ")
	-- картинка
	Phone.rect(14, 90, 152, 288, LINE)
	Phone.rect(16, 92, 148, 284, Raid.PHOTO)
	for i = 1, 6 do Phone.rect(16, 92 + i * 40, 148, 1, LINE) end
	Phone.person(20, 95, 278, Raid.sketch(c))
	if f == nil then Phone.text(90, 226, if waiting then "ЗАПРОС ДОСЬЕ" else "НЕТ ФОТО", GREEN, 20, "center") end
	local x, width, y = 176, 172, 88
	local function part(title, text, most)
		if text == nil or text == "" then return end
		if title ~= nil then
			Phone.text(x, y, title, DIM, 17)
			y += 16
		end
		local fits, small = Raid.fitted(text, width, 19, most or 3)
		for i, line in ipairs(fits) do
			if i > (most or 3) then break end
			Phone.text(x, y, line, GREEN, small)
			y += 18
		end
		y += 7
	end
	local name, big = Raid.fitted(c.who, width, 26, 2)
	for i, line in ipairs(name) do
		if i < 3 then Phone.text(x, y, line, HOT, big) y += 24 end
	end
	if c.role ~= nil then part(nil, c.role, 2) end
	part("ВОЗРАСТ И ТЕЛОСЛОЖЕНИЕ", c.build or "Мужик, " .. c.look[2] .. ", " .. string.lower(c.look[3]))
	if f ~= nil then
		local skin = f.skin
		if c.look[5] ~= nil then skin = if skin ~= nil then c.look[5] .. ", " .. string.lower(skin) else c.look[5] end
		part("ВЫГЛЯДИТ КАК", skin)
		part("ЛИЦО И ГОЛОВА", f.face)
	else
  part("ВЫГЛЯДИТ КАК", if waiting then "Кто-то смотрит..." else c.look[5] or "Никто не разглядел")
	end
	x, width, y = 16, 330, math.max(y, 386)
	if f ~= nil then part("ПОСЛЕДНИЙ РАЗ ВИДЕЛ В", f.wore .. ". Мог с тех пор переодеться.", 2) end
	part("СТИЛЬ", c.look[4], 1)
 part("ЕДЕТ НА", if c.car ~= nil then c.car[2] .. ", припаркована рядом" elseif c.kind == "boat" then "Никогда не покидает лодку" else nil, 1)
	part("ПОСЛЕДНИЙ РАЗ ВИДЕЛИ", c.place.name, 1)
	table.insert(rows, function() -- видел его
		if app.taken then app.open = false else go_back() end
	end)
	foot("ENTER понятно  BACKSPACE назад")
end
-- Всё, что у тебя есть, по сегодняшним ценам.
function views.stash()
	Raid.page({ head = head, row = row, pair = pair, foot = foot, money = money, day = day, sell = if current == nil or current.kind ~= "sell" then function() table.insert(requests, "sell") end else nil },
		Phone, { line = LINE, dim = DIM, ink = GREEN, white = WHITE, hot = HOT })
end
function views.houses()
	Raid.Home.page({ head = head, row = row, foot = foot, money = money, sel = function() return app.sel end, close = function() app.open = false end }, Phone, { line = LINE, dim = DIM, ink = GREEN })
end
-- Те, кто сдал тебя полиции.
-- Кто едет с тобой: всех, кого можно позвать, чем они хороши, и как они добираются.
function Raid.pick_mate(i)
	local who, mates = PARTNERS[i], choice.mates
	local away, why, what = Raid.absent(who[1])
	if away ~= nil then notify(who[1] .. " " .. what, why) mates[i] = nil return end
	local rides, drives = if choice.who > 1 then 1 else 0, 0
	for _, how in pairs(mates) do
		if how ~= "ride" then drives += 1 else rides += 1 end
	end
	if i == choice.who then -- не они: кто-то другой берёт на себя ведущего
		choice.who = 1
		for _, how in ipairs({ "ride", "drive", "ahead" }) do
			for k = 2, #PARTNERS do
				if choice.who == 1 and mates[k] == how then choice.who, mates[k] = k, nil end
			end
		end
	elseif choice.who == 1 then
		choice.who, mates[i] = i, nil
	elseif mates[i] == "ride" then
		mates[i] = if drives < Raid.Crew.OWN then "drive" else nil
	elseif mates[i] == "drive" then
		mates[i] = "ahead"
	elseif mates[i] == "ahead" then
		mates[i] = nil
	elseif rides + drives >= Raid.Crew.MOST then
  notify("Грязная работа", "Пятеро — максимум. Сначала брось кого-нибудь.")
	else
		mates[i] = if rides < 3 then "ride" else "drive" -- твоя машина полная
	end
end
-- Что привозят водители.
function Raid.car_of(i) return choice.cars[i] or (i % #Raid.Crew.KINDS) + 1 end
-- Все, кто едет без тебя, раскладываются по машинам: все в одну, или разложить по две. Первый ведёт.
function Raid.carpool(list)
	local cars = {}
	for k, who in ipairs(list) do
		local at = if choice.together then 1 else (k - 1) % Raid.Crew.CARS + 1
		cars[at] = cars[at] or {}
		table.insert(cars[at], who)
	end
	return cars
end
function views.cars()
	head("ИХ МАШИНЫ")
	local y, own = 92, {}
	for i = 2, #PARTNERS do
		local how = choice.mates[i]
		if how == "drive" or how == "ahead" then table.insert(own, i) end
	end
	local any = #own > 0
	if #own > 1 then
		row(y, 32, "ЕДЕМ ВМЕСТЕ", if choice.together then "ДА" else "НЕТ, 2 МАШИНЫ", function() choice.together = not choice.together end)
		y += 40
	end
	for _, car in ipairs(Raid.carpool(own)) do
		local i = car[1]
		local k = Raid.Crew.KINDS[Raid.car_of(i)]
		row(y, 32, Hired.person(PARTNERS[i]).name .. ": МАШИНА", k[1], function() choice.cars[i] = Raid.car_of(i) % #Raid.Crew.KINDS + 1 end)
		local names = {}
		for n = 2, #car do table.insert(names, Hired.person(PARTNERS[car[n]]).name) end
		Phone.text(20, y + 34, (if #names > 0 then "С " .. table.concat(names, ", ") else "Один") .. (if choice.mates[i] == "ahead" then ". Встречает вас там." else ". Приезжает за тобой."), GREEN, 19, nil, 322)
		y += 64
	end
	if not any then
		for _, line in ipairs(Phone.wrap("Никто не везёт машину. Выбери кого-нибудь на странице банды, пока там не появится СВОЯ МАШИНА или ВСТРЕЧАЕМСЯ ТАМ.", 326, 21)) do
			Phone.text(16, y, line, DIM, 21)
			y += 24
		end
	end
	y += 8
	for _, k in ipairs(Raid.Crew.KINDS) do
		Phone.text(16, y, k[1], HOT, 20)
		Phone.text(16, y + 20, k[5], GREEN, 18)
		y += 46
	end
	foot("ENTER изменить  BACKSPACE назад")
end
-- Говорить им, что делать, пока задание идёт. CTRL + K открывает это сразу.
Raid.ORDERS = { { "СЛЕДУЙ ЗА МНОЙ", "follow" }, { "ВСТРЕТЬ МЕНЯ У МЕСТА", "ahead" }, { "ЖДИ, ДВИГАТЕЛЬ РАБОТАЕТ", "hold" }, { "ПРИЕХАЙ ЗА МНОЙ", "fetch" },
	{ "ЕДЬ К МОЕЙ МЕТКЕ", "marker" }, { "ПОКРУГИ КВАРТАЛ", "spin" }, { "ПЕРЕКОРОЙ ДОРОГУ", "block" }, { "ЕДЬ ДОМОЙ", "home" } }
Raid.CHAIRS, Raid.chair = { { "ЛЮБОЕ СВОБОДНОЕ" }, { "ПРАВОЕ СИДЕНЬЕ" }, { "ЛЕВОЕ ЗАДНЕЕ" }, { "ПРАВОЕ ЗАДНЕЕ" }, { "Я ВОЖУ" }, -1 }, 1
function Raid.tell(what)
	local all = Raid.Crew.drivers()
	local one = Raid.told_who
	if what == "spin" then -- тот, чья машина, в которой ты сидишь
		local mine = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me(), false)
		for i, m in ipairs(all) do if m.car == mine then one = i end end
	end
	if what == "fetch" and (one == nil or one > #all) then -- одной машины достаточно: ближайшая
		local px, py = coords(me())
		local best = math.huge
		for i, m in ipairs(all) do
			local x, y = nil, nil
			if m.car ~= nil then x, y = coords(m.car) end
			local far = if x ~= nil and px ~= nil then WorldNav.dist2d(x, y, px, py) else 1e6
			if far < best then best, one = far, i end
		end
	end
	for i, m in ipairs(all) do
		if one == nil or one > #all or one == i then
			local text = Raid.Crew.order(m, what)
			if text ~= nil then notify(m.partner_name, text) log("приказ для " .. m.partner_name .. ": " .. what) end
		end
	end
	app.open = false
end
function views.drivers()
	head("ТВОИ ВОДИТЕЛИ")
	local all = Raid.Crew.drivers()
	local y = 88
	if #all == 0 then
  for _, line in ipairs(Phone.wrap("Сейчас ни у кого нет своей машины. Настрой это на задании: ВОЗЬМИ БАНДУ, потом выбери кого-нибудь, пока не появится СВОЯ МАШИНА.", 326, 21)) do
			Phone.text(16, y, line, DIM, 21)
			y += 24
		end
		foot("BACKSPACE назад")
		return
	end
	for _, m in ipairs(all) do
		local along = #Raid.Crew.riding_with(m)
		pair(y, m.partner_name .. (if along > 0 then " +" .. along else "") .. ", " .. string.lower(Raid.Crew.kind(m)[1]), Raid.Crew.status(m), HOT)
		y += 25
	end
	y += 10
	for _, o in ipairs(Raid.ORDERS) do
		local text = o[1]
		if o[2] == "spin" then for _, m in ipairs(all) do if m.spin ~= nil then text = "ХВАТИТ КРУГИТЬ" end end end
		row(y, 31, text, nil, function() Raid.tell(o[2]) end)
		y += 34
		if o[2] == "fetch" then -- где ты хочешь сидеть
			row(y, 31, "  МОЁ СИДЕНЬЕ", Raid.CHAIRS[Raid.chair][1], function()
				Raid.chair = Raid.chair % #Raid.CHAIRS + 1
				Raid.Crew.seat = Raid.CHAIRS[Raid.chair][2]
			end)
			y += 34
		end
	end
	if #all > 1 then
		local one = if Raid.told_who ~= nil and Raid.told_who <= #all then all[Raid.told_who].partner_name else "ОБИЕ"
		row(y + 6, 30, "КОМУ", one, function() Raid.told_who = if one == "ОБИЕ" then 1 elseif Raid.told_who < #all then Raid.told_who + 1 else nil end)
	end
	foot("ENTER сказать им  BACKSPACE назад")
end
do
	choice.flat = vise.storage.get("flat") == "1"
	Phone.log = log
	local kept = tonumber(vise.storage.get("fit") or "")
	if kept ~= nil and Raid.FITS[kept] ~= nil then choice.fit = kept end
end
Raid.PLACES_IN = { { "ПРАВОЕ СИДЕНЬЕ" }, { "ЛЕВОЕ ЗАДНЕЕ" }, { "ПРАВОЕ ЗАДНЕЕ" }, { "НЕ ЕДЕТ" } }
function views.wheels()
	local w = Raid.wheels
	local all = if w ~= nil then Raid.Crew.hands(Raid.lead_now()) else {}
	if w == nil or not exists(w.car) or #all == 0 then
		head("КТО ВОДИТ?")
		Phone.text(16, 96, "Никто не достаточно близко.", DIM, 21)
		foot("BACKSPACE назад")
		return
	end
	local y = 92
	if w.driver == nil or table.find(all, w.driver) == nil then
		head("КТО ВОДИТ?")
		for _, m in ipairs(all) do
			row(y, 34, m.partner_name, ">", function() w.driver, app.sel, app.dirty = m, 1, true end)
			y += 38
		end
		foot("ENTER выбрать  BACKSPACE назад")
		return
	end
	head("КТО ЕДЕТ?")
	pair(y, "ВОДИТЕЛЬ", w.driver.partner_name, HOT)
	y += 32
	local most = Raid.Crew.seats(w.car)
	local places = {}
	for _, s in ipairs(Raid.PLACES_IN) do if s[2] == nil or s[2] <= most - 2 then table.insert(places, s) end end
	if w.you > #places then w.you = 1 end
	local mine = places[w.you][2]
	local free, n = most - 1 - (if mine ~= nil then 1 else 0), 0
	for _, m in ipairs(all) do
		if m ~= w.driver then
			if w.along[m] then n += 1 if n > free then w.along[m] = nil n -= 1 end end
		end
	end
	row(y, 34, "Я", places[w.you][1], function() w.you, app.dirty = w.you % #places + 1, true end)
	y += 38
	for _, m in ipairs(all) do
		if m ~= w.driver then
			row(y, 34, m.partner_name, if w.along[m] then "ЕДЕТ" else "-", function()
				if w.along[m] then w.along[m] = nil
				elseif n < free then w.along[m] = true
    else notify("Грязная работа", "Эта машина полная.") end
				app.dirty = true
			end)
			y += 38
		end
	end
	row(y + 8, 38, "САДИТЬСЯ", nil, function()
		local along = {}
		for _, m in ipairs(all) do if m ~= w.driver and w.along[m] then table.insert(along, m) end end
		if Raid.Crew.assign(w.driver, w.car, along, mine) then
   notify(w.driver.partner_name, if mine ~= nil then "Понял. Забирайся, и поставь метку на карте." else "Понял. Будем прямо позади тебя.")
		end
		Raid.wheels = nil
		app.open = false
	end)
	foot("ENTER изменить  BACKSPACE назад")
end
function Raid.here(name)
	for _, o in ipairs((Raid.survivors())) do if o.name == name then return true end end
	return false
end
function views.crew()
	head("ТВОЯ БАНДА")
	local y = 88
	for i = 2, #PARTNERS do
		local p, how = Hired.person(PARTNERS[i]), choice.mates[i]
		local away = Raid.absent(PARTNERS[i][1])
		row(y, 26, p.name, if away ~= nil then away elseif Raid.here(p.name) and (i == choice.who or how ~= nil) then "С ТОБОЙ" elseif i == choice.who then "НАПАРНИК" elseif how == "ride" then "МОЯ МАШИНА" elseif how == "drive" then "СВОЯ МАШИНА" elseif how == "ahead" then "ВСТРЕТИМСЯ ТАМ" else "-",
			function() Raid.pick_mate(i) end)
		y += 27
	end
	y += 6
	Phone.rect(12, y, 336, 2, LINE)
	y += 8
	local p = Hired.person(PARTNERS[math.clamp(app.sel, 1, #PARTNERS - 1) + 1])
	Phone.text(16, y, p.name, HOT, 24)
	Phone.text(344, y, (if p.friend then "ДРУГ" else "НАЁМНИК") .. (if (p.jobs or 0) > 0 then ", " .. p.jobs .. (if p.jobs == 1 then " ЗАДАНИЕ" else " ЗАДАНИЙ") else ", НОВЫЙ"), DIM, 20, "right")
	y += 30
	for _, s in ipairs({ { "УМ", p.smart }, { "ВОЛЯ", p.will }, { "СИЛА", p.strong }, { "ПРИЦЕЛ", p.aim }, { "СКЛОНЕН ДОНОСИТЬ", p.risk } }) do
		local good = if s[1] == "СКЛОНЕН ДОНОСИТЬ" then 100 - s[2] else s[2]
		local c = if good >= 70 then Raid.GOOD elseif good > 50 then Raid.FAIR else Raid.RED
		Phone.text(16, y, s[1], DIM, 20)
		Phone.rect(140, y + 6, 150, 9, LINE)
		Phone.rect(140, y + 6, math.max(2, math.floor(150 * s[2] / 100)), 9, c)
		Phone.text(344, y, s[2] .. "%", c, 20, "right")
		y += 23
	end
	row(y + 1, 25, "НАРЯД", Raid.FITS[choice.fit][1], function()
		choice.fit = choice.fit % #Raid.FITS + 1
		vise.storage.set("fit", tostring(choice.fit))
	end)
	row(y + 28, 25, "ИХ МАШИНЫ", ">", function() go("cars") end)
	foot("ENTER выбрать  BACKSPACE назад")
end
function views.snitches()
	head("ДОНОСЧИКИ")
	local y = 94
	for _, s in ipairs(Hired.snitches) do
		local c = Hired.job(s)
		if c ~= nil then
			row(y, 31, s.name, "НАЙДЕН", function() go("job", c) end, 1)
			Phone.text(46, y + 34, c.place.name, GREEN, 20, nil, 298)
			Phone.text(46, y + 54, Hired.company(c) .. (if s.level > 1 then ", убежал " .. (s.level - 1) .. " раз(а)" else ""), DIM, 20)
		else
			row(y, 31, s.name, "ПРЯЧЕТСЯ", function() end, 1)
   Phone.text(46, y + 34, "Сведения должны прийти завтра.", DIM, 20)
		end
		y += 84
	end
 if #Hired.snitches == 0 then Phone.text(16, y, "Никто ещё не заговорил.", DIM, 20) end
	foot("ENTER открыть  BACKSPACE назад")
end
function views.turf()
	head("МОЯ ТЕРРИТОРИЯ")
	pair(90, "УГЛОВ УДЕРЖАНО", tostring(#turf))
	pair(112, "КАЖДЫЙ ПЛАТИТ", money(TURF_INCOME) .. " / " .. TURF_MINUTES .. " МИН")
	pair(134, "ЖДЁТ", money(stats.owed), HOT)
	row(168, 32, "СОБРАТЬ", money(stats.owed), function() table.insert(requests, "collect") end, 2)
	local y = 214
 if #turf == 0 then Phone.text(16, y, "Выиграй захват, чтобы удержать угол.", DIM, 20) end
	for i = math.max(1, #turf - 7), #turf do
		Phone.text(16, y, turf[i], GREEN, 20, nil, 328)
		y += 22
	end
	if #Raid.Revenge.list > 0 then
		y = 420
		Phone.text(16, y, "ХОЧЕШЬ ОТОМСТИТЬ", HOT, 23)
		y += 27
		for _, g in ipairs(Raid.Revenge.list) do
			pair(y, g.gang .. ", во главе " .. g.boss, if g.heat >= 4 then "ХОЧУТ КРОВИ" elseif g.heat >= 2 then "ЗЛЫЕ" else "НАБЛЮДАЮТ")
			y += 25
		end
	end
	foot("ENTER / BACKSPACE")
end
local function redraw()
	app.dirty = false
	rows = {}
	Phone.clear(DARK)
	Raid.backdrop()
	views[app.view]()
	if app.sel > #rows and #rows > 0 then
		app.sel = #rows
		redraw()
	end
end

function Raid.aspect()
	local a = N("GRAPHICS::GET_SCREEN_ASPECT_RATIO", "->f32")
	return if type(a) == "number" and a > 1 and a < 4 then a else 16 / 9
end
local function open_app(by_key)
	if app.open then return end
	app.keyed, app.blank, app.told_flat = by_key == true, 0, nil
	if #board == 0 then
		fill_board()
	end
	app.taken = nil
	app.open, app.view, app.arg, app.sel, app.back, app.dirty = true, "home", nil, 1, {}, true
	app.t, app.lost, app.fresh = 0, 0, true
	local list = if N("PED::IS_PED_MALE", "h->b", me()) == true then JASON_CALLS else LUCIA_CALLS
	if list ~= PARTNERS then
		PARTNERS, choice.who, choice.mates = list, 1, {} -- у другого главного другие приятели
	end
end

-- Собственная страница телефона за нашей не должна слушать те же клавиши.
local PHONE_KEYS = { 0x911CB09E, 0x0DC15ADD, 0x6319DB71, 0x4403F97F, 0xB1DA5574, 0x05CA7C52, 0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4,
	0x65F9EC5B, 0x82A9B758, 0xDEB34313, 0x43DBF61F, 0x37933367, 0xC7B5340A, 0x308588E6, 0x22A3B800, 0x156F7119, 0xFBD7B3E6,
	0xA4DB0458, 0x6DB8C62F, 0xD596CFB0, 0x771D6E13, 0x7C0162C0, 0x4CF871D0 }
-- С открытой страницей телефона в руках нет: эти всё равно заставляли бы тебя прыгать, бить или открывать колесо.
for _, n in ipairs({ "JUMP", "SPRINT", "RELOAD", "COVER", "DUCK", "ENTER", "OPEN_WHEEL_MENU", "SELECT_ITEM_WHEEL", "SELECT_NEXT_WHEEL", "CHARACTER_WHEEL", "SWITCH_CHARACTER", "OPEN_EMOTE_WHEEL",
	"MELEE_ATTACK", "MELEE_ATTACK_LIGHT", "MELEE_ATTACK_HEAVY", "MELEE_GRAPPLE", "MELEE_BLOCK", "VEH_DUCK", "VEH_JUMP", "VEH_RELOAD", "SWITCH_FIRING_MODE" }) do table.insert(PHONE_KEYS, vise.joaat("INPUT_" .. n)) end
local BUTTONS = {
	up = { { "UP" }, "DPAD_UP" }, down = { { "DOWN" }, "DPAD_DOWN" },
	pick = { { "RETURN", "SHIFT", "E" }, "A" }, back = { { "BACK", "LEFT", "R", "Q" }, "B" },
}
local function tapped(name, dt)
	local b, down = BUTTONS[name], false
	for _, k in ipairs(b[1]) do
		local ok, v = pcall(vise.input.is_down, k)
		down = down or (ok and v == true)
	end
	local ok, v = pcall(vise.input.pad_is_down, b[2])
	down = down or (ok and v == true)
	local was = app.hold[name]
	if not down then
		app.hold[name] = nil
		return false
	end
	app.hold[name] = (was or 0) + dt
	if was == nil then return not app.fresh end
	if (name == "up" or name == "down") and app.hold[name] > 0.42 then
		app.hold[name] = 0.32
		return true
	end
	return false
end
-- Выход из приложения: страница остаётся, пока телефон убирается в карман, чтобы его экран блокировки никогда не мелькал.
Raid.AWAY = { 0x22A3B800, 0x308588E6, 0x6319DB71, 0xDEB34313, 0x65F9EC5B, 0x82A9B758, 0x156F7119, 0xFBD7B3E6, 0x05CA7C52, 0xAD7FCC5B, 0x911CB09E, 0x0DC15ADD } -- кнопки, которые могли бы это сделать, наиболее вероятные первыми
function Raid.put_away(dt)
	local k = app.leaving
	local player = me()
	k.t += dt
	local up = valid(player) and Phone.up(player, dt)
	k.gone = if up then 0 else (k.gone or 0) + dt
	if (k.gone > 0.2 and not up) or k.t > 5 then
		if up then
			log("телефон не гаснет: ничего не убрало его")
		else
			log(string.format("телефон убран через %.1f с, %d нажатий", k.t, k.n))
		end
		app.leaving = nil
		Phone.close()
		return
	end
	for _, h in ipairs(PHONE_KEYS) do
		if table.find(Raid.AWAY, h) == nil then N("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end
	end
	if up then
		k.next -= dt
		if k.next <= 0 then
			k.n += 1
			k.next = 0.3
			k.press = 0.08
		end
		if (k.press or 0) > 0 then
			k.press -= dt
			for _, h in ipairs(Raid.AWAY) do N("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, h, 1.0) end
		end
	end
	if not choice.flat and not app.side and app.blank < 1.6 then Phone.draw(if valid(player) then Phone.find(player, dt) else nil) end
end
local function app_tick(dt)
	if not app.open then
		if app.was then -- только что вышел
			app.was = nil
			local up, how = false, "none"
			if valid(me()) then up, how = Phone.up(me(), 0) end
			if up and not app.lost_phone and not app.side then app.leaving = { t = 0, n = 0, next = 0.05 } end
			log("вышел из приложения, телефон: " .. how)
			app.lost_phone = nil
		end
		if app.leaving ~= nil then Raid.put_away(dt) return end
		Phone.close() -- телефон получает свой экран обратно (если он уже свой — ничего не происходит)
		return
	end
	app.was, app.leaving = true, nil
	app.t += dt
	if not Phone.ready() then
		if app.t > 5 then
			app.open = false
   notify("Грязная работа", "Картинки приложения не загрузились. Скопируй папку scripts\dirty_work ещё раз, рядом с dirty_work.luau.")
		end
		return
	end
	-- закрывается вместе с телефоном
	local ok, up = pcall(vise.gameui.phone.is_open)
	local held, how = false, "none"
	if valid(me()) then held, how = Phone.up(me(), dt) end
	if app.t - dt <= 0 then log("приложение открыто, дома " .. tostring(ok and up) .. ", телефон: " .. how) end
	app.lost = if (ok and up == true) or held then 0 else app.lost + dt
	if app.t - dt <= 0 then app.side = app.keyed and not held and not (ok and up == true) end -- телефона нет: оно открывается рядом с тобой
	if app.side then app.lost = 0 end
	if app.lost > (if app.t < 2 then 2 else 0.35) and not (choice.flat and app.keyed) then
		app.open, app.lost_phone = false, true
		return
	end
	for _, h in ipairs(PHONE_KEYS) do
		N("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) -- true: телефон сам его послушает
	end
	local up_, down_, pick_, back_ = tapped("up", dt), tapped("down", dt), tapped("pick", dt), tapped("back", dt)
	app.fresh = app.fresh and next(app.hold) ~= nil
	if #rows > 0 and (up_ or down_) then
		app.sel = (app.sel - 1 + (if down_ then 1 else -1)) % #rows + 1
		app.dirty = true
	elseif pick_ and rows[app.sel] ~= nil then
		rows[app.sel]()
		app.dirty = true
	elseif back_ then
		go_back()
		if not app.open then return end
	end
	app.redo = (app.redo or 0) - dt
	if app.dirty or app.redo <= 0 then
		app.redo = 1
		redraw()
	end
	local player = me()
	if vise.input.just_pressed("F8") then
		choice.flat = not choice.flat
		vise.storage.set("flat", if choice.flat then "1" else "0")
		log("страница на " .. (if choice.flat then "экране" else "телефоне"))
	end
	local phone = if valid(player) and not choice.flat and not app.side then Phone.find(player, dt) else nil
	app.blank = if phone ~= nil and Phone.works() then 0 else (app.blank or 0) + dt
	if choice.flat or app.side or app.blank > 1.6 then
		if not choice.flat and not app.side and not app.told_flat then
			app.told_flat = true
			log("страницу нельзя показать на этом телефоне (" .. (if phone == nil then "телефон не найден" else "для него нет картинки") .. "): показана на экране")
		end
		Phone.flat(Raid.aspect())
	end
	if not choice.flat and not app.side then Phone.draw(phone) end
end

local function handle(request)
	if request == "refresh" then
		fill_board()
		app.dirty = true
	elseif request == "sell" then
		app.open = false
		local ok, px, py = WorldNav.player_coords()
		local p = if ok then Raid.quiet_place(px, py, 250, 2600) else nil
		if p == nil then
   notify("Грязная работа", "Здесь нет покупателей. Попробуй где-нибудь поживее.")
			return
		end
		local worth = Raid.worth(Raid.held, day)
		start_job({ kind = "sell", scene = "hide", threat = 1, gang = GANGS[1], who = pick(FIRST), why = "", place = { x = p[1], y = p[2], name = p[3], area = p[4] },
			best = worth, pay = worth, base = 0, extra = 0, targets = 0, guards = 0 })
  notify("Покупатель найден", "Встречайся в " .. p[3] .. ". Около " .. money(worth) .. ".")
	elseif request == "keep" then
		app.open = false
		local c = current
		if c ~= nil and c.deliver and job:is_running() and not job:context().data.paid then
			for _, l in ipairs(c.loot) do Raid.add(l.key, l.n) end
			job:abort("игрок оставил товар")
			notify("Теперь твоё", Raid.list(c.loot) .. " в твоём тайнике. " .. c.who .. " будет недоволен.")
		end
	elseif request == "ping" then
		app.open = false
		Raid.ping()
	elseif request == "undress" then
		if not Disguise.remove(me()) then notify("Маскировка", "На тебе её нет.") end
	elseif request == "drop" then
		app.open = false
		if job:is_running() then
			job:abort("сброшено игроком")
   notify("Грязная работа", "Контракт сброшен.")
		end
	elseif request == "collect" then
		if stats.owed > 0 and pay(stats.owed) then
			notify("Крыша", "Собрано " .. money(stats.owed) .. ".")
			stats.earned += stats.owed
			stats.owed = 0
			save()
		end
		app.dirty = true
	elseif type(request) == "table" and request.meet then
		-- прямо с ограбления к тому, кто этого хочет
		local ok, px, py = WorldNav.player_coords()
		local near = {}
		for _, p in ipairs(PLACES) do
			local far = if ok and (p[5] == "hide" or p[5] == "rough") then WorldNav.dist2d(px, py, p[1], p[2]) else 0
			if far > 350 and far < 3200 then table.insert(near, p) end
		end
		if #near == 0 then
			for _, l in ipairs(request.loot) do Raid.add(l.key, l.n) end
			notify("Без встречи", request.who .. " не может добраться. Это твоё.")
			return
		end
		local p = pick(near)
		request.place = { x = p[1], y = p[2], name = p[3], area = p[4] }
		start_job(request)
  notify("Взял", "Отнеси это " .. request.who .. " в " .. p[3] .. " за " .. money(request.pay) .. ", или забери себе: Грязная работа, НА РАБОТЕ.")
	elseif type(request) == "table" then
		app.open = false
		if start_job(request) ~= false and request.model ~= nil and request.kind ~= "sell" then
			open_app(true)
			app.view, app.arg, app.sel, app.back, app.dirty, app.taken = "who", request, 1, { { "home", nil, 1 } }, true, true
			read_file(request)
		end
  notify(request.title or KIND[request.kind], (if request.raid ~= nil then "Стоит около " else "До ") .. money(request.best) .. ".")
	end
end

-- T: взять одежду, или придержать для себя; и слова над телом или неосторожной охраной ----------------------
Disguise.setup({ notify = notify })
local tag, tag_on, t_held = nil, nil, 0
-- Пять секунд на каждое тело, и всё.
Raid.tips = {}
function Raid.tip_left(body, dt)
	local t = (Raid.tips[body] or 0) + dt
	Raid.tips[body] = t
	return t < 5
end
local function disguise_tick(dt)
	local player = me()
	if not valid(player) then return end
	Disguise.tick(player, dt)
	local d = if job:is_running() then job:context().data else nil
	local target, text = nil, nil
	if d ~= nil and d.behind ~= nil then
		target, text = d.behind.ped, "{E} Тихое убийство"
	elseif Disguise.body ~= nil and not app.open and Keys.clothes and Keys.tip ~= 3 and (Keys.tip == 2 or Raid.tip_left(Disguise.body, dt)) then
		target, text = Disguise.body, "{T} Надеть одежду: " .. Disguise.label_of(Disguise.kind_of(Disguise.body))
	end
	if target ~= tag_on then
		if tag ~= nil then tag:remove() end
		tag_on = target
		tag = if target ~= nil then Keys.label(target, text, { height = if d ~= nil and d.behind ~= nil then 1.1 else 0.5 }) else nil
	end
	if app.open or UI.busy() then return end
	if vise.input.is_down(DISGUISE_KEY) == true or (vise.input.pad_is_down("DPAD_LEFT") == true and (Disguise.body ~= nil or Disguise.kind ~= nil)) then
		if t_held < 99 then
			t_held += dt
			if t_held > 0.6 then
				t_held = 99
				if Disguise.has_own(player) then Disguise.remove(player)
    elseif Disguise.kind ~= nil then notify("Маскировка", "Твоя одежда пропала. Возьми что-нибудь из гардероба.") end
			end
		end
	else
		if t_held > 0 and t_held < 99 and Keys.clothes and Disguise.body ~= nil and exists(Disguise.body) then
			if not Disguise.take(player, Disguise.body) then notify("Маскировка", "Эту одежду нельзя надеть.") end
		end
		t_held = 0
	end
end

-- Иконка на домашнем экране телефона. Телефон отвечает только когда она построена, поэтому спрашивай, пока не ответит.
local app_id, app_key, app_wait, app_said = nil, nil, 0, nil
local function phone_app(dt)
	app_wait -= dt
	if app_wait > 0 then return end
	app_wait = 0.1
	local g = vise.gameui
	if type(g) ~= "table" or type(g.phone) ~= "table" then return end
	if app_id == nil then
		app_wait = 2
		local ok, ready = pcall(g.available)
		if not ok or ready ~= true then return end
		local why
		if app_key == nil then
			ok, app_key, why = pcall(g.picture_load, "dirty_work/icon.png")
			if not ok or type(app_key) ~= "string" then
				why, app_key = tostring(why or app_key), nil
			end
		end
		if app_key ~= nil then
			local id
			ok, id, why = pcall(g.phone.app_add, "dirty_work", "Dirty Work", app_key)
			if ok and type(id) == "number" and id > 0 then
				app_id = id
				log("иконка телефона готова")
				return
			end
			why = tostring(why or id)
		end
		if why ~= app_said then
			app_said = why
			log("иконка телефона ещё не готова: " .. tostring(why))
		end
		return
	end
	local seen, home = pcall(g.phone.is_open)
	if seen and home == true and not app.open then -- телефон на руках: будь готов
		app_wait = 0
		Phone.warm()
		if valid(me()) then Phone.find(me(), dt) end
	end
	local ok, opened, why = pcall(g.phone.app_poll, app_id)
	if ok and opened == app_id then
		open_app()
	elseif ok and why == "not_found" then
		app_id = nil
	end
end

-- Меню мода VISE: Extensions > Dirty Work
local bridge = MenuBridge.new()
local menu = bridge:add_menu("dirty_work", "Dirty Work", "Contracts, story and disguises.")
menu:add_action("open", "Открыть контракты", "То же самое, что иконка на телефоне. Сначала закрой это меню.", function() open_app(true) end)
menu:add_action("flat", "Заблокировать экран вместо приложения?", "Переключает страницу между телефоном и боковой частью экрана. F8 делает то же самое, когда приложение открыто.", function()
	choice.flat = not choice.flat
	vise.storage.set("flat", if choice.flat then "1" else "0")
 notify("Грязная работа", if choice.flat then "Приложение теперь открывается на боку экрана." else "Приложение снова на телефоне.")
end)
menu:add_action("disguise", "Вернуться к своей одежде", "Снимает маскировку.", function() table.insert(requests, "undress") end)
menu:add_action("drop", "Сбросить текущий контракт", "Завершает задание, которое ты выполняешь.", function() table.insert(requests, "drop") end)
local hotkey = MenuBridge.bind_key(HOTKEY, { ctrl = true })
Raid.order_key = MenuBridge.bind_key("K", { ctrl = true }) -- приказы для твоих водителей

-- С кем можно поговорить прямо сейчас, и когда.
Hired.aimed = aimed_at
Raid.Wounds.log, Raid.Wounds.notify, Raid.Wounds.blips = log, notify, Raid.blips
Hired.thanks = function(name) Talk.chat("thanks", name) end
Raid.Traces.log, Raid.Traces.notify = log, notify
Raid.Crew.log, Raid.Crew.notify = log, notify
Disguise.log = log
-- Напарник, который стреляет, столь же разыскиваем, как и ты: полиция, которая видит это, приходит за всеми вами, и берёт того, кто ближе всего,
-- или всех, кто стрелял. Когда всё кончится, они теряют интерес к обоим.
Raid.law = { wait = 0, clock = 0, shot = {}, on = {} }
function Raid.police(dt, player)
	local k = Raid.law
	k.clock += dt
	local all = {}
	local lead = Raid.lead_now()
	if lead ~= nil then table.insert(all, lead) end
	for _, list in ipairs({ Raid.Crew.mates, Raid.Crew.after }) do for _, m in ipairs(list) do if not m.over then table.insert(all, m) end end end
	if #all == 0 then return end
	for _, m in ipairs(all) do
		if m.partner ~= nil and N("PED::IS_PED_SHOOTING", "h->b", m.partner) == true then k.shot[m.partner] = k.clock end
	end
	k.wait -= dt
	if k.wait > 0 then return end
	k.wait = 0.5
	local x, y, z = coords(player)
	if x == nil or dead(player) then return end
	local stars = N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player) or 0
	local loud = false
	for p, t in pairs(k.shot) do
		if k.clock - t > 60 or not exists(p) then k.shot[p] = nil elseif k.clock - t < 3 then loud = true end
	end
	if stars == 0 then
		k.on = {}
		if not loud then return end
	end
	local people = {}
	for _, m in ipairs(all) do
		local p = m.partner
		if p ~= nil and not m.partner_down and exists(p) and not Raid.out(p) then
			local a, b, c = coords(p)
			if a ~= nil and WorldNav.dist2d(a, b, x, y) < 110 then table.insert(people, { ped = p, x = a, y = b, z = c, name = m.partner_name, hot = k.clock - (k.shot[p] or -99) }) end
		end
	end
	if #people == 0 then return end
	for _, cop in ipairs(Disguise.near(x, y, z, 100, 1, 90)) do
		if Disguise.kind_of(cop) == "police" and not Raid.ours(cop) and not Raid.out(cop) then
			local cx, cy, cz = coords(cop)
			local best, least = nil, 1e9
			for _, q in ipairs(people) do
				local far = WorldNav.dist3d(cx, cy, cz, q.x, q.y, q.z)
				if stars == 0 and q.hot < 3 and far < 65 and not (Disguise.good("police"))
					and (far < 30 or N("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,i32->b", cop, q.ped, 17) == true) then
					stars = 2
					N("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", player, stars)
					log("полиция видела, как " .. q.name .. " стреляет")
     Raid.Say.say(q.name, pick({ "Копы! Они нас видели!", "Полицейские! У нас гости!", "Осторожно, копы!" }))
				end
				-- только те, кто реально в деле: стреляли недавно, или все уже цели к этому моменту
				if q.hot < 25 or stars >= 3 then
					local score = far - (if q.hot < 5 then 14 else 0)
					if score < least then best, least = q, score end
				end
			end
			if stars > 0 and best ~= nil then
				local o = k.on[cop]
				if o == nil or k.clock > o.again or not exists(o.ped) or Raid.out(o.ped) then
					local mine = WorldNav.dist3d(cx, cy, cz, x, y, z)
					local target = if least < mine - 2 or (math.random() < 0.45 and least < mine + 15) then best.ped else player
					if o ~= nil or target ~= player then
						if (o == nil or o.ped ~= target) and least < 80 then
							NpcDirector.set_combat_target(cop, target)
							if target ~= player and not k.said then k.said = true log("полиция стреляет в " .. best.name) end
						end
					end
					k.on[cop] = { ped = target, again = k.clock + 5 + math.random() * 4 }
				end
			end
		end
	end
end
-- Пешком: каждый, кто с тобой и не в драке, держится своего места рядом с тобой.
function Raid.pack(dt, player)
	local list = {}
	local d = if job:is_running() then job:context().data else nil
	local busy = dead(player) or Raid.Wounds.busy() or Raid.Traces.busy() or (d ~= nil and (d.stab ~= nil or (d.bet ~= nil and not d.bet.over)))
		or N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", player, false, false, false) == true or N("PED::IS_PED_GETTING_INTO_A_VEHICLE", "h->b", player) == true
	if not busy then
		local px, py = coords(player)
		local function add(m)
			local p = m.partner
			if p == nil or m.partner_free or m.hauling or m.partner_down or not exists(p) or dead(p) or Raid.Crew.lead_busy(p) then return end
			if N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) == true then return end
			local x, y = coords(p)
			if x ~= nil and px ~= nil and WorldNav.dist2d(x, y, px, py) < 60 then table.insert(list, p) end
		end
		if d ~= nil and d.partner ~= nil then
			if d.meet == nil or d.meet.coming == "in" then add(d) end
		elseif Raid.loose ~= nil and Hired.staying() then
			add(Raid.loose)
		end
		for _, all in ipairs({ Raid.Crew.mates, Raid.Crew.after }) do
			for _, m in ipairs(all) do
				if m.with and m.grouped and not m.over and m.host == nil and m.mode == nil and m.climb == nil then add(m) end
			end
		end
	end
	Raid.Pack.step(player, list, dt)
end
-- Зажми правую кнопку мыши и посмотри на своего, когда задание сделано: они идут домой, или все вместе.
Raid.bye = { wait = 0 }
function Raid.bye_off()
	local k = Raid.bye
	if k.label ~= nil then k.label:remove() end
	k.label, k.ped, k.who = nil, nil, nil
end
function Raid.goodbye(k)
	Talk.chat("thanks", k.name)
	if k.who == "loose" then Hired.send_home() else Raid.Crew.send_home(k.who) end
	log(k.name .. " отправлен домой")
end
function Raid.byes(dt, player)
	local k = Raid.bye
	if job:is_running() or app.open or UI.busy() or dead(player) or not (vise.input.is_down(2) or vise.input.pad_is_down("LT")) then
		Raid.bye_off()
		return
	end
	if k.ped ~= nil and exists(k.ped) then
		if vise.input.just_pressed("E") or vise.input.pad_just_pressed("X") then
			Raid.goodbye(k)
			Raid.bye_off()
			k.wait = 0.6
			return
		elseif vise.input.just_pressed("G") or vise.input.pad_just_pressed("Y") then
			for _, m in ipairs(table.clone(Raid.Crew.after)) do if not m.over then Raid.Crew.send_home(m) end end
			if Hired.staying() then Hired.send_home() end
			notify("Грязная работа", "Все едут домой.")
			Raid.bye_off()
			k.wait = 1
			return
		end
	end
	k.wait -= dt
	if k.wait > 0 then return end
	k.wait = 0.15
	local x, y, z = coords(player)
	local _, _, turn = N("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if x == nil or type(turn) ~= "number" then return end
	local best, least, who, name = nil, 0.5, nil, nil
	local function look(p, w, n)
		if p == nil or not exists(p) or dead(p) then return end
		local vx, vy = coords(p)
		local far = WorldNav.dist2d(x, y, vx, vy)
		if far > 11 then return end
		local off = math.atan2(vy - y, vx - x) - math.pi / 2 - turn
		off = math.abs((off + math.pi) % (2 * math.pi) - math.pi)
		if off < least then best, least, who, name = p, off, w, n end
	end
	if Hired.staying() then look(Hired.with(), "loose", select(2, Hired.with())) end
	for _, m in ipairs(Raid.Crew.after) do if not m.over then look(m.partner, m, m.partner_name) end end
	if best == k.ped then return end
	Raid.bye_off()
	if best ~= nil then
		k.ped, k.who, k.name = best, who, name
		k.label = Keys.label(best, name .. ": {E} домой {G} всем домой", { height = 0.9 })
	end
end
-- Посмотри на машину: кто за рулём, и кто сядет к ним.
Raid.eye = { wait = 0, t = 0 }
function Raid.lead_now()
	local d = if job:is_running() then job:context().data else nil
	if d ~= nil and d.partner ~= nil then
		if d.partner_down or (d.meet ~= nil and d.meet.coming ~= "in") then return nil end
		return d
	end
	return if Raid.loose ~= nil and Raid.loose.partner ~= nil and not Raid.loose.partner_down then Raid.loose else nil
end
function Raid.eye_off()
	local k = Raid.eye
	if k.id ~= nil then Prompt.remove(k.id) end
	k.id, k.car, k.t = nil, nil, 0
end
function Raid.eye_car(dt, player)
	local k = Raid.eye
	if k.id ~= nil and k.car ~= nil and (Prompt.pressed(k.id) or vise.input.just_pressed("E") or vise.input.pad_just_pressed("X")) then
		local car = k.car
		Raid.eye_off()
		k.wait = 2
		Raid.wheels = { car = car, along = {}, you = 1 }
		app.open = false
		open_app(true)
		app.view = "wheels"
		return
	end
	k.wait -= dt
	if k.wait > 0 then return end
	k.wait = 0.25
	local d = if job:is_running() then job:context().data else nil
	local lead = Raid.lead_now()
	if app.open or UI.busy() or (lead == nil and #Raid.Crew.mates == 0 and #Raid.Crew.after == 0) or (d ~= nil and (d.prompt ~= nil or d.stab_ask ~= nil))
		or (lead ~= nil and lead.partner_free) or Raid.Wounds.busy() or Raid.Traces.busy() or dead(player) or aimed_at() ~= nil
		or N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", player, false, false, false) == true then
		Raid.eye_off()
		return
	end
	local x, y, z = coords(player)
	local _, _, turn = N("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if x == nil or type(turn) ~= "number" then return end
	local best, least = nil, 0.45
	for _, v in ipairs(Disguise.near(x, y, z, 9, 2, 6)) do
		local vx, vy = coords(v)
		if vx ~= nil and not dead(v) and not Raid.Crew.crew_car(v) and not Raid.Crew.flipped(v) and (N("ENTITY::GET_ENTITY_SPEED", "h->f32", v) or 0) < 2 then
			local off = math.atan2(vy - y, vx - x) - math.pi / 2 - turn
			off = math.abs((off + math.pi) % (2 * math.pi) - math.pi)
			if off < least then best, least = v, off end
		end
	end
	if best == nil then Raid.eye_off() return end
	if best ~= k.car then Raid.eye_off() k.car = best return end
	k.t += 0.25
	if k.t >= 0.5 and k.id == nil and #Raid.Crew.hands(lead) > 0 then k.id = Prompt.on(best, "КТО ВОДИТ", 0, 0, 0.6) end
end
Raid.Crew.load()
Raid.Camp = require("dirty_work_camp")
Raid.Haul = require("dirty_work_haul")
Raid.Haul.on = { back = function(m) if partner_join(m) and m.extra then m.grouped = true end end, log = log, say = notify }
Raid.Crew.on = {
	here = Raid.with_you,
	near = Disguise.near, near_people = people_near, standable = Pickup.standable, clear = Pickup.way_clear, park = Pickup.park, facing = Raid.facing,
	car = function(m)
		local need = m.party or 1
		local function fits(model)
			if need <= 2 then return true end
			local n = N("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS", "u64->i32", if string.sub(model, 1, 2) == "0x" then model else vise.mm3_64(model))
			return type(n) ~= "number" or n <= 0 or n >= need
		end
		if m.car_kind == 5 and Raid.Garage.model ~= nil then
			if fits(Raid.Garage.model) then return Raid.Garage.model end
   notify(m.partner_name, "Твоя машина слишком маленькая для всех нас. Беру внедорожник.")
			m.car_kind = 2
		end
		local all = {}
		for _, model in ipairs(Raid.Crew.kind(m)[2]) do if fits(model) then table.insert(all, model) end end
		if #all > 0 then return pick(all) end
		return if need > 2 then "granger" else pick(CARS)[1]
	end,
	fit = function(car) if Raid.Garage.model ~= nil then Raid.Garage.fit(car) end end,
	wrecked = Raid.Garage.wrecked,
	-- ты занял их место: кто ещё с тобой с задания — идёт, любой другой просто выходит
	kick = function(ped)
		if Hired.with() == ped then Hired.kick() end
	end,
	kept = function(car) table.insert(Raid.Garage.kept, car) end,
	boarding = function(car) -- кто-то поднимается в неё
		if Raid.Crew.climbing(car) then return true end
		local ped = Hired.with()
		return ped ~= nil and not (Hired.planned() and Hired.dest() == nil) and N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) ~= true
	end,
	drop_off = function(car) -- тот, кого ты подобрал, говорит куда хочет: x, y, имя
		local ped, name = Hired.with()
		if ped == nil or N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false) ~= true
			or N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false) ~= car then return nil end
		if not Hired.planned() then return nil end -- их никто не спрашивал, где они живут
		local to = Hired.dest()
		if to == nil then return nil end
		return to[1], to[2], name
	end,
	curb = Pickup.refine, car_fits = Pickup.car_fits,
	goal = function() -- где это происходит
		if current == nil or not job:is_running() then return nil end
		local d = job:context().data
		if d.x ~= nil then return d.x, d.y end
		return current.place.x, current.place.y
	end,
	ask = function(m, thing, text)
		if m.ask_id == nil then m.ask_id = Prompt.on(thing, text, 0, 0, 0.6) or false end
		return false
	end,
	tap = function(m) return (m.ask_id and Prompt.pressed(m.ask_id)) or vise.input.just_pressed("E") or vise.input.pad_just_pressed("X") end,
	unask = function(m)
		if m.ask_id then Prompt.remove(m.ask_id) end
		m.ask_id = nil
	end,
	keep = function(m) -- задание кончено, и они остаются: маска снимается
		Raid.face(m, m.partner)
		if m.mask_look ~= nil then Disguise.release(m.mask_look) end
		if m.mask_ped ~= nil then casting:delete(m.mask_ped) end
		m.mask_look, m.mask_ped = nil, nil
	end,
	dress = dress_partner, join = partner_join,
	walks = function(c) Hired.walks(c, notify) end,
	ready = function(m, ped)
		Raid.shape(m, ped)
		N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 46, true)
		N("PED::SET_PED_FLEE_ATTRIBUTES", "h,i32,b->", ped, 0, false)
		hand_gun(m, ped, GUNS[choice.gun][2])
		Talk.know[ped] = m.partner_name
		Talk.peds[m.partner_name] = ped
	end,
	leave = function(m)
		if m.partner ~= nil then Talk.know[m.partner] = nil end
		partner_leave(m)
	end,
	brain = function(m, dt)
		if m.kit == nil then
			m.kit = Raid.Traces.pack(m.smart, false)
			Raid.Traces.wear(m.partner, m.partner_name, m.kit)
		end
		gear_step(m, dt * 1000)
		partner_step(m, dt * 1000)
		if m.partner == nil or m.partner_down then return end
		Raid.mirror(m, dt)
		m.face = (m.face or 0) - dt
		if m.face <= 0 then
			m.face = 0.4
			local x, y = coords(m.partner)
			partner_mask(m, current ~= nil and x ~= nil and WorldNav.dist2d(x, y, current.place.x, current.place.y) < 180)
		end
	end,
}
Raid.Wounds.fell = function(ped, name) -- истёк кровью
	local d = if job:is_running() then job:context().data else nil
	if d ~= nil and d.partner_name == name and d.partner == nil then Raid.fallen(d) end
	Raid.bury(name)
	Raid.Traces.fell(ped, name)
end
Hired.fell = function(ped, name)
	Raid.bury(name)
	Raid.Wounds.keep(ped)
	Raid.Traces.fell(ped, name)
end
Talk.log = log
Raid.lead_wait = 0
Raid.Clinic = Raid.Wounds.Clinic
Raid.Clinic.log, Raid.Clinic.notify = log, notify
Raid.Clinic.on = { curb = Pickup.refine, car_fits = Pickup.car_fits, park = Pickup.park, near = Disguise.near, near_people = people_near }
Raid.Wounds.passed = function(name)
	local friend = Hired.friends[name] ~= nil
	Raid.bury(name)
	return friend
end
Raid.Revenge.log, Raid.Revenge.notify = log, notify
Raid.Revenge.on = {
	blips = Raid.blips, near = Disguise.near, near_people = people_near, park = Pickup.park, behind = Raid.Crew.behind, awake = Raid.Crew.awake,
	say = function(name, text)
		Raid.Say.say(name, text)
	end,
	model = function(key, role)
		for _, g in ipairs(GANGS) do
			if g.key == key and g.models ~= nil then return pick(g.models) end
		end
		return "g_m_m_" .. key .. (if role == "boss" then "_ldr_00" else "_00")
	end,
	arm = function(ped, threat, tough)
		Raid.vgear = Raid.vgear or { crew = {} }
		arm(Raid.vgear, ped, threat, tough)
		N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 5, true)
		N("PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", ped, vise.joaat("HATES_PLAYER"))
		return Raid.vgear.gear[#Raid.vgear.gear].gun
	end,
}
Raid.Revenge.load()
function Raid.payback(dt)
	if Raid.vgear ~= nil then gear_step(Raid.vgear, dt * 1000) end
	local player = me()
	if not valid(player) then return end
	Raid.free_wait = (Raid.free_wait or 0) - dt
	if Raid.free_wait <= 0 then
		Raid.free_wait = 1
		local x, y, z = coords(player)
		Raid.free = x ~= nil and not job:is_running() and not Raid.Wounds.busy() and not Raid.Traces.busy() and not dead(player)
			and (N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player) or 0) == 0
			and N("INTERIOR::IS_COLLISION_MARKED_OUTSIDE", "v3->b", x, y, z) ~= false
	end
	Raid.Revenge.tick(dt, player, Raid.free)
end
Raid.Garage.log = log
-- Где твои люди: маркер каждому на карте, который движется с ними, и насколько далеко те, что в своей машине.
Raid.marks = { wait = 0, on = {} }
function Raid.far(m)
	local ft = m * 3.28084
	return if ft < 1000 then math.floor(ft / 10 + 0.5) * 10 .. " футов" else string.format("%.1f миль", m / 1609.34)
end
function Raid.map_crew(dt, player)
	local k = Raid.marks
	k.wait -= dt
	if k.wait > 0 then return end
	k.wait = 0.4
	local d = if job:is_running() then job:context().data else nil
	local want, lines = {}, {}
	local px, py = coords(player)
	if d ~= nil and d.partner ~= nil and not d.partner_down and (d.meet == nil or d.meet.coming == "in") then want[d.partner] = true end
	local everybody = table.clone(Raid.Crew.mates)
	for _, m in ipairs(Raid.Crew.after) do if not m.over then table.insert(everybody, m) end end
	for _, m in ipairs(everybody) do
		if m.partner ~= nil and m.with and not m.partner_down and exists(m.partner) then
			want[m.partner] = true
			local x, y = coords(m.partner)
			if m.drives and x ~= nil and px ~= nil and N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", m.partner, false, false, false) == true then
				table.insert(lines, { m.partner_name, Raid.far(WorldNav.dist2d(x, y, px, py)) .. (if m.mode ~= nil then ", " .. string.lower(Raid.Crew.status(m)) else "") })
			end
		elseif m.partner == nil and m.drives and m.with and not m.partner_down and not m.over then
			table.insert(lines, { m.partner_name, string.lower(Raid.Crew.status(m)) })
		end
	end
	local loose = Hired.with()
	if loose ~= nil then want[loose] = true end
 local title = "Твоя банда"
	if d ~= nil and px ~= nil and current ~= nil then
		local name, x, y = nil, nil, nil
		local state = job:current_state()
		if state == "pickup" and d.spot ~= nil and (d.meet == nil or d.meet.coming ~= "in") then
			name, x, y = d.partner_name, d.spot[1], d.spot[2]
			if exists(d.partner) then x, y = coords(d.partner) end
		elseif state == "travel" then name, x, y = current.place.name, current.place.x, current.place.y end
		local far = if x ~= nil then WorldNav.dist2d(x, y, px, py) else 0
		if far > 25 then
   if #lines == 0 then title = if state == "pickup" then "Забрать" else "Задание" end
			table.insert(lines, 1, { name, Raid.far(far) })
		end
	end
	local kept = {}
	for _, first in ipairs({ true, false }) do -- у кого уже есть маркер, тот и держит его, чтобы он не прыгал с одного на другой
		for ped in pairs(want) do
			if (k.on[ped] ~= nil) == first and exists(ped) then
				local x, y = coords(ped)
				local far = if x ~= nil and px ~= nil then WorldNav.dist2d(x, y, px, py) else 0
				local alone = far > (if first then 20 else 32)
				for _, o in ipairs(kept) do if x ~= nil and WorldNav.dist2d(x, y, o[1], o[2]) < 18 then alone = false end end
				if alone then table.insert(kept, { x, y, ped }) end
			end
		end
	end
	want = {}
	for _, o in ipairs(kept) do want[o[3]] = true end
	for ped, id in pairs(k.on) do
		if not want[ped] or not exists(ped) then
			Raid.blips:remove_blip(id)
			k.on[ped] = nil
		end
	end
	for ped in pairs(want) do
		if k.on[ped] == nil and exists(ped) then k.on[ped] = Raid.blips:add_entity_blip(ped, { color = Raid.BLUE, scale = 0.9 }) end
	end
	if #lines == 0 then
		if k.panel ~= nil then k.panel:remove() end
		k.panel = nil
	elseif k.panel == nil then
		k.panel = Raid.Say.box({ title = title, lines = lines })
	else
		k.panel:set({ lines = lines })
	end
	if k.panel ~= nil then
		local down = 64
		if hud ~= nil and hud.panel ~= nil then down += select(2, hud.panel:size()) + 12 end
		k.panel:set({ title = title, below = down, lines = lines })
	end
end
function Raid.guard(dt)
	local d = if job:is_running() then job:context().data else nil
	if d ~= nil and d.partner ~= nil then
		Raid.loose = nil
		if not d.partner_down and (d.meet == nil or d.meet.coming == "in") then
			partner_step(d, dt * 1000)
			d.seat_wait = (d.seat_wait or 0) - dt
			if d.seat_wait <= 0 and d.partner ~= nil and not d.partner_down and not d.partner_free and not d.hauling and not Raid.Crew.lead_busy(d.partner) then
				d.seat_wait = 0.25
				d.rider = if d.rider ~= nil and d.rider.partner == d.partner then d.rider else { partner = d.partner, partner_name = d.partner_name, seat = 0 }
				Raid.Crew.ride(d.rider, me(), 0.25)
			end
		end
		return
	end
	-- задание кончилось, но они всё ещё с тобой
	local ped, name = Hired.with()
	if ped == nil or Raid.Wounds.busy() or (Hired.planned() and Hired.dest() == nil) then
		Raid.loose = nil
		if Raid.Crew.lead ~= nil and not job:is_running() and Raid.carry == nil then Raid.Crew.lead.src = {} end
		return
	end
	if Raid.loose == nil or Raid.loose.partner ~= ped then Raid.loose = { partner = ped, partner_name = name, crew = {}, loose = true } end
	if Raid.Crew.lead ~= nil and Raid.Crew.lead.partner == ped then Raid.Crew.lead.src, Raid.Crew.lead.d = Raid.loose, Raid.loose end
	Raid.mirror(Raid.loose, dt)
	partner_step(Raid.loose, dt * 1000)
	-- один из других везёт тебя: они едут с тобой
	Raid.loose_wait = (Raid.loose_wait or 0) - dt
	if Raid.loose_wait <= 0 and not Raid.Crew.lead_busy(ped) and #Raid.Crew.after > 0 then
		Raid.loose_wait = 0.25
		local player = me()
		if N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", player, false, false, false) == true
			and Raid.Crew.crew_car(N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", player, false)) then
			Raid.loose.seat = 1
			Raid.Crew.ride(Raid.loose, player, 0.25)
		end
	end
end
function Raid.talk(dt)
	Talk.tick(dt)
	local player = me()
	if not valid(player) then return end
	Raid.guard(dt)
	Raid.lead_wait -= dt
	if Raid.lead_wait <= 0 then
		Raid.lead_wait = 5
		Talk.me = if N("PED::IS_PED_MALE", "h->b", player) == true then "JASON" else "LUCIA"
	end
	local d = if job:is_running() then job:context().data else nil
	local who, hot = nil, (N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player) or 0) > 0
	if d ~= nil and d.partner ~= nil and not d.partner_down then
		local started = d.alarm or d.first_shot
		local fighting = false
		for _, m in ipairs(d.crew) do fighting = fighting or (started and not m.down and not m.yield and not m.ran) end
		who = { ped = d.partner, name = d.partner_name, phase = if started then "after" else "before",
			busy = fighting or d.offered ~= nil or d.behind ~= nil or (d.meet ~= nil and d.meet.coming ~= "in") }
		hot = hot or fighting
		if not Raid.Wounds.busy() and (d.meet == nil or d.meet.coming == "in") and Raid.Wounds.watch(d.partner, dt) then
			-- внизу, но не выключен
			local p, name, hired = d.partner, d.partner_name, d.hired
			if d.mask_look ~= nil then Disguise.release(d.mask_look) end
			if d.mask_ped ~= nil then casting:delete(d.mask_ped) end
			d.mask_look, d.mask_ped, d.masked = nil, nil, true
			cast:untrack(p)
			Talk.unhush(p)
			d.partner, d.partner_down = nil, true
			who = nil
			Raid.Wounds.down(p, { name = name, woman = N("PED::IS_PED_MALE", "h->b", p) ~= true }, function(ped)
				if job:is_running() and job:context().data == d and d.partner == nil then
					cast:track(ped, "partner")
					d.partner, d.partner_down = ped, false
					d.partner_free, d.partner_on, d.p_order, d.p_go, d.p_health, d.gun_out = nil, nil, nil, nil, nil, nil
					partner_join(d)
					hand_gun(d, ped, GUNS[choice.gun][2])
					if d.first_shot or d.alarm then d.p_go = (d.p_clock or 0) + 200 end
				else
					Hired.after(ped, hired or { name = name, friend = true, risk = 0 }, notify, Raid.blips)
				end
			end)
		end
		-- последний отрезок, в машине
		if not d.nearly and d.meet ~= nil and job:context():elapsed_ms() > 15000 and current ~= nil and job:current_state() == "travel" then
			local x, y = coords(player)
			if x ~= nil and WorldNav.dist2d(x, y, current.place.x, current.place.y) < 330 and N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", d.partner, false, false, false) == true then
				d.nearly = Talk.chat("near", d.partner_name)
			end
		end
	else
		local ped, name = Hired.with()
		if ped ~= nil then who = { ped = ped, name = name, phase = "after", ride = if Hired.planned() then nil else function() return Hired.ride(PLACES) end } end
		if ped ~= nil and not Raid.Wounds.busy() and Raid.Wounds.watch(ped, dt) then
			who = nil
			local c = Hired.hand_over()
			c.woman = N("PED::IS_PED_MALE", "h->b", ped) ~= true
			Raid.Wounds.down(ped, c, function(back) Hired.after(back, c, notify, Raid.blips) end)
		end
	end
	Raid.Wounds.tick(dt, player, Disguise.near)
	Raid.Traces.tick(dt, player, not Raid.Wounds.busy())
	Talk.check(dt, if Raid.Wounds.busy() or Raid.bye.ped ~= nil then nil else who, player)
	Talk.rides(dt, player, who, hot)
end

-- Тик -------------------------------------------------------------------------------------------------------
local menu_wait, income, clock_wait = 0, 0, 0
Raid.Doors.log, Keys.log = log, log
Raid.Home = require("dirty_work_home")
Raid.Home.log = log
Raid.Home.load()
for k, v in pairs({
	near = Disguise.near, near_people = people_near, notify = notify, guns = GUNS, blips = Raid.blips, BLUE = Raid.BLUE, money = money,
	busy = function() return job:is_running() end,
	typing = function() return app.open or UI.busy() or Raid.Wounds.busy() end,
	saved = function() Raid.Saves.mark() end,
	you = function() return Talk.me or "ВЫ" end,
	first = function() local l = Raid.survivors() return l[1] and l[1].name end,
	along = function() return #(Raid.survivors()) end,
	route = function(x, y, z) Raid.blips:set_waypoint(x, y, z) end,
	ready = function(ped, p) Talk.know[ped], Talk.peds[p.name] = p.name, ped end,
	died = function(p) Raid.bury(p.name) end,
	people = function(n)
		local out = {}
		for i = 2, #PARTNERS do
			local who = PARTNERS[i]
			local p = Hired.person(who)
			if #out < n and Raid.absent(who[1]) == nil and Raid.absent(p.name) == nil and not Raid.here(p.name) then
				table.insert(out, { name = p.name, model = if type(who[2]) == "table" then p.model else who[2], person = p, hired = if type(who[2]) == "table" then p else nil })
			end
		end
		return out
	end,
	next_job = function()
		local b = nil
		for _, c in ipairs(board) do if (Raid.crewed(c) or c.invade) and (b == nil or c.best > b.best) then b = c end end
		return b or board[1]
	end,
	take_along = function(here, c)
		for i, g in ipairs(here) do
			local p = g.p
			if Hired.with() == nil then
				partner_join({ partner = g.ped })
				Hired.after(g.ped, p.hired or { name = p.name, friend = true, risk = 0 }, notify, Raid.blips)
			else
				table.insert(Raid.Crew.after, { partner = g.ped, partner_name = p.name, hired = p.hired, person = p.person, smart = p.person.smart, after = true, with = true, kit = true,
					n = i, d = {}, crew = {}, t = 0, look = 0, stay = 600, since = 0, still = 0, lost = 0, tries = 0, p_clock = 0, seat = math.min(2, i) })
			end
		end
		if not c.planned then c.planned, c.pay, c.best = true, round50(c.pay * 1.1), round50(c.best * 1.1) end
		Raid.filled = nil
		open_app(true)
		go("job", c)
		notify("План составлен", "Они едут с тобой. 10% сверху за хорошую работу.")
	end,
	areas = function()
		local out = {}
		for _, name in ipairs(turf) do
			for _, p in ipairs(PLACES) do if p[3] == name then table.insert(out, { key = name, x = p[1], y = p[2], mine = true }) break end end
		end
		for _, c in ipairs(board) do if c.kind == "turf" and c.place.x ~= nil then table.insert(out, { key = "r" .. c.place.name, x = c.place.x, y = c.place.y }) end end
		return out
	end,
}) do Raid.Home.on[k] = v end
-- Оружие работает где бы ни было задание, для всех.
function Raid.my_people()
	local out, p = {}, job:context().data.partner
	if exists(p) then table.insert(out, p) end
	for _, o in ipairs(Raid.Crew.mates) do if exists(o.partner) then table.insert(out, o.partner) end end
	return out
end
function Raid.guns(dt)
	local d, mine = job:context().data, Raid.mine or {}
	if d == nil or d.x == nil then return Raid.Doors.reset() end
	Raid.mine_t = (Raid.mine_t or 0) - dt
	if Raid.mine_t <= 0 then
		Raid.mine_t, mine = 0.5, Raid.my_people()
		for _, m in ipairs(d.crew or {}) do if not m.down then table.insert(mine, m.ped) end end
		Raid.mine = mine
		local x, y, z = coords(me())
		Raid.near_it = x ~= nil and WorldNav.dist2d(x, y, d.x, d.y) < 60
	end
	if Raid.near_it then Raid.Doors.armed(dt, me(), mine, d.house) end
	if d.house and Raid.near_it then Raid.Home.door(d.house, me(), dt, current.place.name) d.gated = true elseif d.gated then d.gated = nil Raid.Home.no_door() end
end
-- Всё пересчитано заново, после возврата к более ранней точке.
function Raid.again()
	for k in pairs(stats) do stats[k] = saved_number(k) end
	stats.story = math.min(#STORY, stats.story)
	table.clear(turf)
	for name in string.gmatch(tostring(vise.storage.get("turf") or ""), "[^|]+") do table.insert(turf, name) end
	day = math.max(1, saved_number("day"))
	Hired.day, Raid.Ward.day = day, day
	Raid.load() Hired.load() Hired.load_crew() Raid.Ward.load()
	Raid.Crew.resting, Raid.Revenge.list = {}, {}
	Raid.Crew.load() Raid.Revenge.load()
	Raid.Home.stop()
	Raid.Home.load()
	fill_board()
	app.dirty = true
	log("прогресс: " .. stats.jobs .. " заданий, день " .. day)
end
local part = Raid.Doors.part
part("app", function(dt)
	if hotkey() or (vise.input.pad_is_down("LB") == true and vise.input.pad_just_pressed("DPAD_UP")) then
		open_app(true)
	elseif Raid.order_key() or (vise.input.pad_is_down("LB") == true and vise.input.pad_just_pressed("DPAD_DOWN")) then
		if app.open and app.view == "drivers" then
			app.open = false -- те же кнопки снова: уходи от них
		else
			app.open = false
			open_app(true)
			app.view = "drivers"
			log("меню водителей, " .. Keys.kind())
		end
	end
	Keys.step(dt)
	if app.open then -- часы на странице
		if app.view == "who" and app.arg ~= nil and app.arg.file ~= Raid.last_file then Raid.last_file, app.dirty = app.arg.file, true end
		local minute = N("CLOCK::GET_CLOCK_MINUTES", "->i32")
		if minute ~= Raid.minute or Raid.painted then Raid.minute, Raid.painted, app.dirty = minute, nil, true end
	end
	if app.open and app.view == "drivers" then -- идёт отсчёт
		Raid.count = (Raid.count or 0) + dt
		if Raid.count > 1 then Raid.count, app.dirty = 0, true end
	end
	phone_app(dt)
	app_tick(dt)
	disguise_tick(dt)
	menu_wait -= dt
	if menu_wait <= 0 then
		menu_wait = 0.25
		bridge:sync()
		bridge:poll()
	end
	while #requests > 0 do
		local ok, err = pcall(handle, table.remove(requests, 1))
		if not ok then log("запрос не сработал: " .. tostring(err)) end
	end
end)
part("job", function(dt)
	casting:tick(dt)
	leaving_step(dt)
	if job:is_running() then
		cast:tick(dt)
		Raid.mirror(job:context().data, dt)
		job:tick(dt)
		Raid.guns(dt)
		if not job:is_running() then Raid.Home.no_door() end
	end
end)
part("talk", function(dt)
	Raid.talk(dt)
end)
part("crew", function(dt)
	Raid.Crew.step(dt, me(), job:is_running())
	Raid.map_crew(dt, me())
	if valid(me()) then
		Raid.crouched(dt, me())
		Raid.eye_car(dt, me())
		Raid.Crew.chauffeur(dt, me())
		Raid.byes(dt, me())
		Raid.pack(dt, me())
		Raid.police(dt, me())
	end
end)
part("streets", function(dt)
	Raid.traitor(dt)
	Raid.Garage.tick(dt, me(), Raid.Crew.crew_car)
	Raid.payback(dt)
	Raid.Clinic.tick(dt, me())
	Raid.unmask(dt)
	if valid(me()) then Raid.Home.tick(dt, me()) end
	blips:tick()
	Raid.blips:tick()
	Raid.tail(dt)
	if job:is_running() and job:context().data.ping_wait then
		local ok, px, py = WorldNav.player_coords()
		if ok and Raid.ping_who(px, py) ~= nil then Raid.ping() end
	end
	Hired.tick(dt)
	Raid.Ward.tick(dt)
end)
part("days", function(dt)
	Raid.fill_step()
	clock_wait -= dt
	if clock_wait <= 0 then
		clock_wait = 2
		if #board == 0 then fill_board() end -- готово до того, как ты откроешь приложение
		if not job:is_running() then
			local k = stats.jobs .. "|" .. stats.failed .. "|" .. stats.earned
			if k ~= Raid.marked then Raid.marked = k Raid.Saves.mark() end
		end
		if new_day() then
			fill_board(true)
			Hired.day, Raid.Ward.day = day, day
			Hired.fresh()
			for _, s in ipairs(Hired.snitches) do
				local c = if s.due == day then Hired.job(s) else nil
				if c ~= nil then
					notify("Нашли твоего доносчика", s.name .. (if s.level > 1 then " вернулся, " else " прячется ") .. Hired.company(c) .. ", в " .. c.place.name .. ". Грязная работа, ДОНОСЧИКИ.")
					break
				end
			end
			app.dirty = true
		end
	end
	if #turf > 0 then
		income += dt
		if income >= TURF_MINUTES * 60 then
			income = 0
			stats.owed += TURF_INCOME * #turf
			save()
		end
	end
end)
part("screen", function(dt)
	UI.tick(dt)
end)

vise.on_unload(function(reason)
	Hired.let_go()
	Raid.Wounds.stop()
	Talk.drop()
	Raid.Traces.clear()
	Raid.Crew.stop()
	Raid.Revenge.stop()
	Raid.Home.stop()
	for _, f in pairs(Raid.faces) do Disguise.release(f.look) end
	Raid.blips:cleanup()
	Phone.unload()
	Disguise.unload(me())
	if app_id ~= nil and reason ~= "shutdown" then
		pcall(vise.gameui.phone.app_remove, app_id)
	end
end)

log("готово: открой телефон и выбери Грязную работу, или нажми CTRL + " .. HOTKEY)
