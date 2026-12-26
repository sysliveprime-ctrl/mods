-- The Contractor's files (scripts\contractor.luau): the ten in order, then the side work.
-- After editing, save contractor.luau too so it reloads with them. Its CONFIG is in that file.
-- The files, in the order they open. pay: dollars, for a Silent Assassin (other ratings earn a
-- share of it: lib\contractor_rank.luau); the big money is only in the last, hardest files.
-- far: metres to the area. minutes: the time limit. armour: 0 to 100. heat: the wanted level
-- the kill brings (0 to 5; the police stay on you until you lose it). driver: of 100
-- marks, how many are looked for in a car. note: two lines of capitals, 35 letters at most.
-- guards: the bodyguards with the mark (0 to 4). look: what the mark looks like ("plain",
-- "suit", "rich", "night", "cartel", "guard"), detail: who guards them ("security", "escort",
-- "cartel"); the people are in contractor_crew.luau. Both need spawning (contractor.luau's
-- CONFIG.spawn); without it the mark is someone from the crowd and nobody guards them.
local CONTRACTS = {
	{ code = "ДОЛЖНИК", guards = 0, look = "plain", pay = 1000, far = { 150, 300 }, minutes = 12, armour = 0, heat = 0, driver = 0,
		note = { "ОЛГ НЕ ТЕЛ ДАЛЬШЕ.", "ОДИН. НИКТО НЕ ИЩЕТ." } },
	{ code = "СВИДЕТЕЛЬ", guards = 0, look = "plain", pay = 2000, far = { 180, 340 }, minutes = 11, armour = 0, heat = 2, driver = 0,
		note = { "ВИДЕЛ ЧТО НЕ НАДО.", "ПАТРУЛЬ ВСЕГДА РЯДОМ." } },
	{ code = "КУРЬЕР", guards = 1, look = "plain", detail = "escort", pay = 3000, far = { 200, 380 }, minutes = 10, armour = 0, heat = 2, driver = 70,
		note = { "ВОЗИТ ДЛЯ КОНКУРЕНТОВ.", "РЕДКО ВЫХОДИТ ИЗ МАШИНЫ." } },
	{ code = "БРОКЕР", guards = 1, look = "suit", detail = "security", pay = 5000, far = { 220, 420 }, minutes = 10, armour = 25, heat = 3, driver = 0,
		note = { "ПРОДАЁТ ИМЕНА ЗА ЛИЧКО.", "ЖИЛЕТ ПОД КОСТЮМОМ." } },
	{ code = "ГРОЗИЛА", guards = 2, look = "plain", detail = "cartel", pay = 8000, far = { 250, 450 }, minutes = 9, armour = 50, heat = 3, driver = 20,
		note = { "ВЫБИВАЕТ ДАНЬ У ДОКОВ.", "УЖЕ БЫЛ РАНЕН. ВИДНО." } },
	{ code = "ИНФОРМАТОР", guards = 2, look = "suit", detail = "escort", pay = 13000, far = { 250, 480 }, minutes = 9, armour = 25, heat = 4, driver = 0,
		note = { "ГОВОРИТ С ФЕДЕРАЛОМ.", "БЫСТРО ОТВЕЧАЕТ КОГДА ОН ПАДАЕТ." } },
	{ code = "ЛЕЙТЕНАНТ", guards = 2, look = "cartel", detail = "cartel", pay = 20000, far = { 300, 520 }, minutes = 8, armour = 75, heat = 4, driver = 40,
		note = { "ВТОРОЙ В ЯЧЕЙКЕ КАРТЕЛЯ.", "БРОНЯ. РЕДКО ПЕШКОМ." } },
	{ code = "СУДЬЯ", guards = 3, look = "suit", detail = "security", pay = 40000, far = { 300, 560 }, minutes = 8, armour = 50, heat = 5, driver = 0,
		note = { "КУПИЛ, ПОТОМ КУПИЛ СНОВА.", "ГОРОД ВСТАНЕТ ЗА НЕГО." } },
	{ code = "БОСС", guards = 3, look = "rich", detail = "cartel", pay = 75000, far = { 350, 600 }, minutes = 7, armour = 100, heat = 5, driver = 50,
		note = { "ДЕРЖИТ ПОЛОВИНУ ПОБЕРЕЖЬЯ.", "ПОЛНАЯ ПЛИТА. ВСЕГДА В ДВИЖЕНИИ." } },
	{ code = "АРХИТЕКТОР", guards = 3, look = "rich", detail = "escort", pay = 150000, far = { 350, 650 }, minutes = 7, armour = 100, heat = 5, driver = 30,
		note = { "ПОСТРОИЛ МАШИНУ ЧТО ТОБОЙ ПРАВЯТ.", "КАЖДЫЙ ЗНАЧОК В ШТАТЕ ОТВЕЧАЕТ." } },
}
local MAIN = #CONTRACTS

-- The other kinds of work, each on its own page in the app. kind "quiet": the kill must go unseen (the
-- mark fights or runs, or any police: it is off). kind "take": the mark is wanted alive, made
-- to give up at gunpoint and driven to a meet, where a car waits. kind "snipe": a long shot:
-- you get up high near the marked area first (a rooftop, a balcony, a parking deck), the mark
-- is picked only then, walking the street below or, with car = true, coming past in a
-- convertible or another expensive car, and the kill counts only from up there (its rules are
-- in lib\contractor_snipe.luau). kind "driveby": the mark is always on the road, and the kill
-- counts only while you are in a car (on foot, the contract fails). kind "yacht": a party on a
-- party on a superyacht out at sea (lib\contractor_yacht.luau): spot = where (1 off South Beach,
-- 2 off Ocean Beach, 3 South Vice Bay), yacht = 1 a Calder Dibnah, 2 a Calder Yakuruna, guards =
-- the mark's bodyguards, posts = security round the decks, guests = the party, her = the mark is
-- a woman (in formal wear; a man is in a suit); heat 0 (unseen, nobody knows you were there),
-- loud = the wanted level when you go loud. With chase = true, a speedboat chase instead: the
-- mark at the wheel of a speedboat with a bodyguard (guards = all the security), escorts = boats
-- of security behind (1-2, two in each); heat as any hit. after: opens once that
-- many files are closed. Each can be taken again. The game's list holds 12 rows: 11 of a kind
-- at most.
for _, c in {
	{ code = "СПЯЩИЙ", kind = "quiet", after = 0, guards = 0, look = "guard", pay = 2000, far = { 150, 300 }, minutes = 12, armour = 0,
		heat = 0, driver = 0, note = { "НОЧНОЙ ОХРАННИК ВИДЕЛ СЛИШКОМ.", "ЧТОБЫ НИКТО НЕ ВИДЕЛ." } },
	{ code = "БУХГАЛТЕР", kind = "take", after = 2, guards = 0, look = "suit", pay = 4000, far = { 150, 300 }, minutes = 18, armour = 0,
		heat = 0, driver = 0, note = { "ВЕДЁТ КНИГИ КОНКУРЕНТОВ.", "ХОЧЕТ ЕГО ЖИВЫМ." } },
	{ code = "ИСПОВЕДНИК", kind = "quiet", after = 4, guards = 1, look = "plain", detail = "escort", pay = 7000, far = { 200, 380 }, minutes = 11, armour = 25,
		heat = 0, driver = 0, note = { "СЛЫШИТ ТАЙНЫ. ПРОДАЁТ.", "БЕЗ ШУМА. БЕЗ ПОЛИЦИИ." } },
	{ code = "ПЛЕМЕННИК", kind = "take", after = 5, guards = 1, look = "night", detail = "escort", pay = 10000, far = { 200, 380 }, minutes = 18, armour = 0,
		heat = 0, driver = 0, note = { "ПЛЕМЕННИК БОССА. РЫЧАГ.", "ЖИВЫМ, ИЛИ НЕ ЗАПЛАТИТ." } },
	{ code = "ХИМИК", kind = "quiet", after = 7, guards = 2, look = "plain", detail = "cartel", pay = 16000, far = { 250, 450 }, minutes = 10, armour = 50,
		heat = 0, driver = 0, note = { "ВАРИТ НА ТРИ БАНДЫ.", "УВИДИТ - ПОБЕЖИТ." } },
	{ code = "БАНКИР", kind = "take", after = 9, guards = 2, look = "suit", detail = "security", pay = 30000, far = { 250, 450 }, minutes = 18, armour = 0,
		heat = 0, driver = 0, note = { "ДВИЖЕТ ДЕНЬГИ. ЗНАЕТ ГДЕ.", "У КЛИЕНТА К НЕМУ ВОПРОСЫ." } },
	{ code = "КОЛУМНИСТ", kind = "snipe", after = 1, guards = 0, look = "plain", pay = 2500, far = { 150, 300 }, minutes = 15, armour = 0,
		heat = 2, driver = 0, note = { "ПЕЧАТАЕТ ЧТО НЕ НАДО.", "С КРЫШИ. ПРОХОДИТ МИМО." } },
	{ code = "ПЛЕЙБОЙ", kind = "snipe", car = true, after = 3, guards = 0, look = "rich", pay = 5000, far = { 180, 340 }, minutes = 15,
		armour = 0, heat = 2, driver = 0, note = { "ТРАТИТ ДЕНЬГИ КОНКУРЕНТА.", "КРЫША. ПРОЕЗЖАЕТ С ВЕТРОМ." } },
	{ code = "СЕНАТОР", kind = "snipe", after = 6, guards = 2, look = "suit", detail = "security", pay = 14000, far = { 200, 380 }, minutes = 14, armour = 25,
		heat = 4, driver = 0, note = { "ГОЛОСУЕТ КАК СКАЗАЛИ. НЕ НАШ.", "ОДИН ВЫСТРЕЛ СВЕРХУ. И БЕГАЙ." } },
	{ code = "НАСЛЕДНИК", kind = "snipe", car = true, after = 8, guards = 0, look = "night", pay = 25000, far = { 220, 420 }, minutes = 14,
		armour = 0, heat = 4, driver = 0, note = { "УСЛЕДИТ ПОБЕРЕЖЬЕ В МЕСЯЦ.", "КРЫША. БЫСТРАЯ МАШИНА МИМО." } },
	{ code = "ПРОМОТЕР", kind = "driveby", after = 2, guards = 0, look = "night", pay = 3500, far = { 200, 380 }, minutes = 12,
		armour = 0, heat = 2, driver = 100, note = { "ОЛГ ВЛАДЕЛЬЦУ КЛУБА. ВОДИТ ТАК ЖЕ.", "ИЗ МАШИНЫ. НЕ ПЕШКОМ." } },
	{ code = "БЕГУН", kind = "driveby", after = 5, guards = 0, look = "cartel", pay = 11000, far = { 250, 450 }, minutes = 11,
		armour = 50, heat = 3, driver = 100, note = { "Возит товар вдоль побережья.", "БРОНЯ. ПОДЪЕЗЖАЙ БЛИЗКО." } },
	{ code = "КАПИТАН", kind = "driveby", after = 8, guards = 0, look = "suit", pay = 26000, far = { 250, 480 }, minutes = 10,
		armour = 75, heat = 5, driver = 100, note = { "УЧАСТОК НА ЕГО ДЕНЬГАХ.", "ИЗ МАШИНЫ. КАЖДЫЙ ЗНАЧОК СЛЕДУЕТ." } },
	{ code = "ФИНАНСИСТ", kind = "yacht", after = 3, spot = 1, yacht = 1, guards = 2, posts = 2, guests = 8,
		look = "suit", detail = "security", pay = 14000, far = { 0, 0 }, minutes = 20, armour = 25, heat = 0, loud = 5, driver = 0,
		note = { "ПЬЕТ СДЕЛКУ У ЮЖНОГО БИЧА.", "ЕДИНЫЙ НА БОРТУ В КОСТЮМЕ." } },
	{ code = "КОНТРАБАНДИСТ", kind = "yacht", chase = true, after = 4, spot = 1, escorts = 1, guards = 3, look = "cartel",
		detail = "cartel", pay = 18000, far = { 0, 0 }, minutes = 15, armour = 25, heat = 3, driver = 0,
		note = { "ВОЗИТ ТОВАР НА 700 GT.", "КАТЕР С ПУШКАМИ СЗАДИ." } },
	{ code = "ПРОДЮСЕР", kind = "yacht", after = 6, spot = 2, yacht = 2, guards = 2, posts = 3, guests = 10,
		her = true, look = "suit", detail = "escort", pay = 35000, far = { 0, 0 }, minutes = 20, armour = 50, heat = 0, loud = 5,
		driver = 0, note = { "ЕЁ ВЕЧЕРИНКА НА ЯХТЕ У ОУШЕН-БИЧА.", "ЕДИНАЯ НЕ В КУПАЛЬНИКЕ." } },
	{ code = "ГОНЩИК", kind = "yacht", chase = true, after = 7, spot = 2, escorts = 2, guards = 5, look = "rich",
		detail = "security", pay = 45000, far = { 0, 0 }, minutes = 15, armour = 50, heat = 4, driver = 0,
		note = { "ГОНЯЕТ ОТЕЦ В БУХТЕ.", "ДВА КАТЕРА ОХРАНЫ ПРЕСЛЕДУЮТ." } },
	{ code = "ОЛИГАРХ", kind = "yacht", after = 9, spot = 3, yacht = 2, guards = 3, posts = 4, guests = 12,
		look = "suit", detail = "security", pay = 100000, far = { 0, 0 }, minutes = 20, armour = 75, heat = 0, loud = 5, driver = 0,
		note = { "ЕГО СУПЕРЯХТА В ЮЖНОЙ ВИСЕИ.", "УДАРИШЬ - ПРИДЕТ ВЕСЬ ШТАТ." } },
	-- barge = true: a party barge on the waterways (lib\contractor_barge.luau): at = where it is put
	-- on the water, hd = the way it points, cars = supercars on its deck (5 at most), guards = the
	-- mark's bodyguards, posts = guards round the deck, guests = the girls; beast = false for no
	-- animal. The boots of the cars hold product. heat 0: unseen, nobody knows you were there.
	{ code = "ШОУМЕН", kind = "yacht", barge = true, after = 0, at = { -64.52, 1793.53, 0.0 }, hd = 124.5, cars = 3, suvs = 2,
		guards = 2, posts = 4, guests = 7, look = "rich", detail = "cartel", pay = 50000, far = { 0, 0 }, minutes = 25, armour = 25,
		heat = 0, loud = 4, driver = 0, note = { "ЕГО АВТОСЬЮТ НА БАРАЖЕ.", "ТОВАР В БАГАЖНИКЕ SUVS." } },
	-- kind "mansion": a level in one house (lib\contractor_mansion.luau): at = the house's middle
	-- (where you stood to save it), office = the boss's spot (else the roofed spot nearest the
	-- middle), guards = his bodyguards, posts = guards round the grounds, guests = the pool party.
	-- The boss and his tiger both, then get clear. The house is the first one saved (16 Dec); the
	-- second, at { 467.37, 1220.62, 2.91 }, is locked by the game once its own robbery there is done.
	{ code = "ПОСЛАНИЕ КАРТЕЛЯ", kind = "mansion", after = 0, at = { 548.40, 444.68, 3.08 }, guards = 2, posts = 6,
		guests = 12, look = "cartel", detail = "cartel", pay = 60000, far = { 0, 0 }, minutes = 25, armour = 50, heat = 3,
		driver = 0, note = { "ПОСЛАНИЕ КАРТЕЛЮ.", "БОСС И ЕГО ТИГР. ОБОИХ." } },
	-- kind "snipe" with stage = a place of lib\contractor_stage.luau: a long shot at a place chosen by
	-- hand. "maven": from the helipad of Maven Residences (a lift inside goes up), at the walkway by
	-- the concert hall, about 250 m off. The mark is one of a crowd there, marked.
	{ code = "ПОКРОВИТЕЛЬ", kind = "snipe", stage = "maven", after = 0, guards = 0, look = "suit", pay = 30000, far = { 0, 0 },
		minutes = 25, armour = 0, heat = 3, driver = 0, note = { "ПОКРОВИТЕЛЬ КОНЦЕРТНОГО ЗАЛА.", "ОДИН ИЗ ТОЛПЫ. С ВЕРТОЛЁТНОЙ." } },
	-- STORY MODE (the app's ladder, lib\contractor_screen.luau): story = the chapter's number, from
	-- the bottom of the chain up. dossier: its page; say: the Cicada's texts when it is taken (with
	-- seconds after it), done: after the hit.
	-- Chapter 1: the rooftop bar of Effluvia (saved there with F9, 20 Dec 2026). A mansion level with
	-- bar = true (lib\contractor_mansion.luau): no tiger, a bar crowd; once the mark knows he is scared
	-- (he does not run: there is nowhere to go on a roof), and face to face he goes down and begs (killed
	-- then: the COLD BLOODED bonus). chute: a parachute first, the one quick way down, from the nearest
	-- of shops (Ammu-Nation doors, saved with F9: none yet, so none is marked); short of cash there,
	-- the Cicada fronts it, off the fee.
	{ code = "КУРЬЕР (ГЛАВА)", kind = "mansion", bar = true, chute = true, story = 1, after = 0, at = { 1477.40, 1322.24, 43.23 },
		guards = 1, posts = 2, guests = 10, look = "suit", mark = "0x37E46824DE0001A9", detail = "escort", pay = 15000,
		far = { 0, 0 }, minutes = 30, armour = 0, heat = 2, driver = 0, shops = {},
		note = { "КУРЬЕР С ПРИВЫЧКОЙ.", "КРЫША EFFLUVIA. ВОЗЬМИ ПАРАШЮТ." },
		dossier = "КАЖДУЮ НОЧЬ ВОЗИТ НЕОГЛАШЁННЫЕ КАМНИ ЧЕРЕЗ ГОРОД, И КАЖДУЮ НОЧЬ ЗАХОДИТ НА ПИВОК НА КРЫШУ EFFLUVIA. НИКТО НЕ ПЛАТИТ ДОСТАТОЧНО ЧТОБЫ ОН ИЗМЕНИЛ ПРИВЫЧКУ. У ЭТОЙ КРЫШИ ОДИН БЫСТРЫЙ СПОСОБ СПУСТИТЬСЯ: ВОЗЬМИ ПАРАШЮТ.",
		say = { { 4, "Ты нас не знаешь. Мы знаем тебя. Одна работа, потом поговорим." },
			{ 14, "Сначала парашют из Ammu-Nation: с этой крыши есть один быстрый способ спуситься. Не хватает денег? Мы одолжим.", chute = true } },
		near = "Он в баре. Один охранник, охрана на лестнице. Некуда бежать наверху.",
		done = "Хорошо. Он возил для человека из концертного зала. Жди нашего звонка." },
} do
	table.insert(CONTRACTS, c)
end
for _, c in CONTRACTS do
	c.own = c.kind == "yacht" or c.kind == "mansion" or nil
end
-- Demo mode (CONFIG demo in lib\contractor_crew.luau): a detail on every file but the rooftop and car ones.
if require("contractor_crew").C.demo then
	for _, c in CONTRACTS do
		if c.kind ~= "snipe" and c.kind ~= "driveby" and not c.own then
			c.guards = math.max(2, c.guards or 0)
			c.detail = c.detail or "security"
		end
	end
end
-- STORY MODE's chapters after the first: contracts already made, up the chain in this order (each
-- gets story = its number and leaves its kind's list; its progress stays, kept by its place here).
-- prev: the chapter before it, which has to be cut first (contractor.luau is_open).
local CHAPTERS = {
	{ "ПОКРОВИТЕЛЬ", dossier = "КАМНИ КУРЬЕРА УШЛИ К ОДНОМУ ЧЕЛОВЕКУ: ПОКРОВИТЕЛЮ КОНЦЕРТНОГО ЗАЛА, КОТОРЫЙ ПЛАТИТ НАЛИЧНЫМИ И НИКОГДА НЕ ПОДПИСЫВАЕТСЯ. СЕГОДНЯ ОН СТОИТ В ТОЛПЕ НА ПРОГУЛОЧНОЙ ДОРОЖКЕ. ОН ОТМЕЧЕН: ОДИН ВЫСТРЕЛ С ВЕРТОЛЁТНОЙ MAVEN RESIDENCES." },
	{ "ПОСЛАНИЕ КАРТЕЛЯ", dossier = "НАЛИЧНЫЕ ПОКРОВИТЕЛЯ ПРИХОДИЛИ ИЗ ОДНОГО ДОМА. ЕГО БОСС УСТРАИВАЕТ ВЕЧЕРИНКИ ЗА БИЛЬЯРДОМ ЗА ДЮЖИНОЙ ОХРАНЫ И ДЕРЖИТ ТИГРА В САДУ. КАРТЕЛЕЛЬ ХОЧЕТ ПОСЛАНИЯ: БОСС И ЕГО ТИГР. ОБОИХ." },
	{ "ФИНАНСИСТ", dossier = "КАЖДЫЙ ДОЛЛАР НА ЭТОЙ ЦЕПОЧКЕ КОНЧАЕТСЯ У ОДНОГО ЧЕЛОВЕКА, И ОН ДВИЖЕТ ИХ В МОРЕ. СЕГОДНЯ ОН УСТРАИВАЕТ ВЕЧЕРИНКУ НА СВОЕЙ ЯХТЕ, ОХРАНА НА ПАЛУБАХ. СЛИВАЙСЯ ИЛИ НЕТ." },
}
local at = {}
for i, c in CONTRACTS do
	at[c.code] = i
end
for n, ch in CHAPTERS do
	local c = CONTRACTS[at[ch[1]]]
	c.story, c.dossier = n + 1, ch.dossier
end
local by = {}
for i, c in CONTRACTS do
	if c.story then
		by[c.story] = i
	end
end
for _, c in CONTRACTS do
	if c.story and c.story > 1 then
		c.prev = by[c.story - 1]
	end
end
return CONTRACTS
