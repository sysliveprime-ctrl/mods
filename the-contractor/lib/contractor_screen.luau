-- The Contractor app's screen (scripts\contractor.luau): its pages, drawn into the game's phone
-- by the helper plugin (plugins\contractor-helper.dll, the Drug Dealer mod's; "GFX" lines in vise.log, as
-- drug_menu.luau draws its own). Its letters are in contractor_font.luau.
-- After editing, save contractor.luau too so it reloads with this file.
local M = {}

local N = vise.native.call
local GLYPH, GN, GLYPH_RU
do
	local ok, lib = pcall(require, "contractor_font")
	if ok and type(lib) == "table" and type(lib.GLYPH) == "table" and type(lib.GN) == "table" then
		GLYPH, GN = lib.GLYPH, lib.GN
		-- поддержка кириллицы: загружаем GLYPH_RU если есть
		if type(lib.GLYPH_RU) == "table" then
			GLYPH_RU = lib.GLYPH_RU
		end
	end
end

-- From the main script (M.init), and what it is doing now (M.compose and M.step).
local CONFIG, CONTRACTS, MAIN, JOB, STEP, RANK, KEYS, MORE
local money, clean, closed, is_open, pay_of, log
local app, job, save, phase, clock, tick, phone, last = nil, nil, nil, "idle", 0, 0, nil, nil
local spawning = false
local bands, gen = {}, 0

function M.init(k)
	CONFIG, CONTRACTS, MAIN, JOB, STEP, RANK, KEYS, MORE = k.CONFIG, k.CONTRACTS, k.MAIN, k.JOB, k.STEP, k.RANK, k.KEYS, k.MORE
	money, clean, closed, is_open, pay_of, log = k.money, k.clean, k.closed, k.is_open, k.pay_of, k.log
	-- The ladder is as tall as the chapters made; a kind whose files all became chapters is not listed.
	local n = 0
	for _, c in CONTRACTS do
		n = math.max(n, c.story or 0)
	end
	M.STORY.planned = n
	for g = #M.GROUPS, 1, -1 do
		if #M.files(M.GROUPS[g].key) == 0 then
			table.remove(M.GROUPS, g)
		end
	end
	return GLYPH ~= nil
end

local function take(S)
	app, job, save, phase, clock, tick, phone, last = S.app, S.job, S.save, S.phase, S.clock, S.tick, S.phone, S.last
	spawning = S.spawn == true
end


-- ---- What is on the display ----------------------------------------------------------------
-- The display is 230 wide and 402 high. A band is a strip of it (y0 to y1) with what is drawn
-- there: boxes { 1, x, y, w, h, r, g, b, a }, lines { 2, x1, y1, x2, y2, r, g, b, a, thick } and
-- texts { 3, x, y, words, r, g, b, a, size } (a letter is 6 wide and 8 high at size 1).
local BG = { 4, 6, 5 }
local INK = { 218, 232, 224 }
local GRN = { 0, 224, 110 }
local OLD = { 44, 150, 92 }
local DIM = { 96, 122, 106 }
local FAINT = { 36, 52, 43 }
local HASH = { 52, 80, 64 }
local RED = { 235, 60, 60 }

local building, ops = nil, nil
local function band(y0, y1)
	ops = {}
	building[#building + 1] = { y0 = y0, y1 = y1, ops = ops }
end
local function B(x, y, w, h, c)
	ops[#ops + 1] = { 1, x, y, w, h, c[1], c[2], c[3], 255 }
end
local function Ln(x1, y1, x2, y2, c, thick)
	ops[#ops + 1] = { 2, x1, y1, x2, y2, c[1], c[2], c[3], 255, thick or 1 }
end
local function Tx(x, y, words, c, size)
	if #words > 0 then
		ops[#ops + 1] = { 3, x, y, words, c[1], c[2], c[3], 255, size or 1 }
	end
end
-- поддержка кириллицы: считаем символы, а не байты
local function count_chars(str)
	local n = 0
	local i = 1
	while i <= #str do
		local byte = string.byte(str, i)
		if byte >= 0xD0 and byte <= 0xD1 then
			-- кириллица (2 байта), пропускаем оба
			i += 2
		else
			-- латынь/цифры (1 байт)
			i += 1
		end
		n += 1
	end
	return n
end

local function TxR(right, y, words, c, size)
	Tx(right - count_chars(words) * 6 * (size or 1), y, words, c, size)
end
local function TxC(y, words, c, size)
	Tx(math.floor((230 - count_chars(words) * 6 * (size or 1)) / 2), y, words, c, size)
end

local function kv(y, label, value, c)
	Tx(8, y, label, DIM)
	Tx(68, y, clean(value, 26), c or INK)
end

local function stars(x, y, n)
	for i = 1, 5 do
		local sx = x + (i - 1) * 11
		if i <= n then
			B(sx, y, 7, 7, RED)
		else
			B(sx, y, 7, 1, HASH)
			B(sx, y + 6, 7, 1, HASH)
			B(sx, y, 1, 7, HASH)
			B(sx + 6, y, 1, 7, HASH)
		end
	end
end

local function armour_word(a)
	if a <= 0 then
		return "НЕТ"
	elseif a < 50 then
		return "ЛЁГКИЙ ЖИЛЕТ"
	elseif a < 100 then
		return "ТЯЖЁЛЫЙ ЖИЛЕТ"
	end
	return "ПОЛНАЯ ПЛИТА"
end

-- The app's own word on something (LOCATE TARGET, NO SIGNAL): at most `max` lines from y.
-- поддержка кириллицы: перенос по символам, не байтам (в строке до 38 символов)
local function note_lines(y, words, c, max)
	local line, k, len = "", 0, 0
	for w in string.gmatch(clean(words), "%S+") do
		local wl = count_chars(w)
		if len > 0 and len + 1 + wl > 35 then
			Tx(8, y + k * 12, line, c)
			k += 1
			if k == max then
				return k
			end
			line = w
			len = wl
		else
			line = len > 0 and (line .. " " .. w) or w
			len = len + wl + (len > 0 and 1 or 0)
		end
	end
	if len > 0 then
		Tx(8, y + k * 12, line, c)
		k += 1
	end
	return k
end

-- Rows of the game's list, as the display repeats them.
local function page_rows(y, labels)
	for i, words in labels do
		local yy = y + (i - 1) * 16
		if i == app.sel then
			B(6, yy - 4, 218, 15, GRN)
			Tx(12, yy, "> " .. words, BG)
		else
			Tx(12, yy, "  " .. words, INK)
		end
	end
end

-- ---- The kinds of work ------------------------------------------------------------------------
-- The home list: a row for each kind of work (a file's kind; none = a hit), each with its
-- picture, then RECORD. one: what a single file of it is called on its page.
M.GROUPS = {
	{ key = "hit", name = "КИЛЛЫ", one = "ДОСЬЕ",
		blurb = "ДЕСЯТЬ ДОСЬЕ ПОРЯДОК: КАЖДОЕ ЗАКРЫТОЕ ОТКРЫВАЕТ СЛЕДУЮЩЕЕ. ЛЮБУЮ СПОСОБ. ПОЛИЦИЯ ПРИДЁТ КОГДА ЗАКОНЧИШЬ." },
	{ key = "quiet", name = "ТИШИНА", one = "ТИХО",
		blurb = "ЧТОБЫ НИКТО НЕ ВИДЕЛ. ЕСЛИ ЦЕЛЬ ЗАМТИТ ИЛИ ПРИЕДЕТ ПОЛИЦИЯ - ПРОВАЛ." },
	{ key = "take", name = "ПОХИЩЕНИЯ И ДОПРОСЫ", lines = { "ПОХИЩЕНИЯ И", "ДОПРОСЫ" }, one = "ПОХИЩЕНИЕ",
		blurb = "ТОЛЬКО ЖИВЫМ. СДАДИТСЯ ПОД ПИСТОЛЕТОМ, ВЕЗЁШЬ ЕГО К ВСТРЕЧЕ. У КЛИЕНТА ВОПРОСЫ." },
	{ key = "snipe", name = "ДАЛЬНИЕ ВЫСТРЕЛЫ", one = "ДАЛЬНИЙ",
		blurb = "ЛЕЗИ ВЫШЕ МЕТКИ: КРЫША, БАЛКОН, ПАРКИНГ. ОДИН ВЫСТРЕЛ ОТТУДА - И СБЕГАЙ." },
	{ key = "driveby", name = "СТРЕЛЬБА ИЗ МАШИНЫ", one = "ИЗ МАШИНЫ",
		blurb = "ЦЕЛЬ НА ДОРОГЕ. СЧИТАЕТСЯ ТОЛЬКО ВЫСТРЕЛ ИЗ МАШИНЫ. ПОЛИЦИЯ ПРИЕДЕТ ПОСЛЕ." },
	{ key = "yacht", name = "В МОРЕ", one = "В МОРЕ",
		blurb = "ВЕЧЕРИНКИ НА ЯХТАХ: СЛИВАЙСЯ, ВАС НИКТО НЕ ЗНАЕТ. ПОГОНИ НА КАТЕРЕ: НЕ ДАЙ УЙТИ." },
	{ key = "mansion", name = "ОСОБНЯКИ", one = "ОСОБНЯК",
		blurb = "ОДИН ДОМ, ОХРАНА У КАЖДЫХ ДВЕРЕЙ. ПРОБИРАЙСЯ КАК МОЖЕШЬ: ОДЕЖДА ОХРАННИКА = СВОЙ." },
}

-- STORY MODE: the chapters (a file with story = its number), climbed from the bottom of the chain.
-- planned: the rungs the ladder shows (M.init: the chapters made); tiers: who each one is.
M.STORY = { key = "story", name = "РЕЖИМ ИСТОРИЙ", one = "ГЛАВА", planned = 1,
	tiers = { "УЛИЦА", "ОБЩЕСТВО", "КАРТЕЛЬ", "ДЕНЬГИ" },
	blurb = "ОДИН СЮЖЕТ ПОРЯДОК. КАЖДОЕ ЗВЕНО ЦЕПОЧКИ ВЕДЁТ К ВЫШЕСТОЯЩЕМУ." }

-- 13 x 13 pixel pictures for the kinds of work: "#" ink, "+" green, "-" dim, "r" red, "." none.
local ICONS = {
	story = {   -- a ladder, its top rung lit
		"..#.......#..",
		"..#+++++++#..",
		"..#.......#..",
		"..#.......#..",
		"..#########..",
		"..#.......#..",
		"..#.......#..",
		"..#########..",
		"..#.......#..",
		"..#.......#..",
		"..#########..",
		"..#.......#..",
		"-------------",
	},
	mansion = {   -- a house with columns
		".............",
		"......#......",
		"....#####....",
		"..#########..",
		"#############",
		".............",
		".#.#.#.#.#.#.",
		".#.#.#.#.#.#.",
		".#.#.###.#.#.",
		".#.#.#+#.#.#.",
		".#.#.#+#.#.#.",
		"#############",
		"-------------",
	},
	yacht = {   -- a superyacht
		".............",
		".............",
		"...+.........",
		"...#.........",
		"..###........",
		"..#-#-#......",
		".########....",
		".#-#-#-#####.",
		"#############",
		"############.",
		".#########...",
		"..-.-.-.-.-..",
		"-.-.-.-.-.-.-",
	},
	hit = {   -- a pistol
		".............",
		".............",
		"..#.......#..",
		".###########r",
		".###########.",
		".#-#-#-#####.",
		".######......",
		".####.#+#....",
		".####..+#....",
		".####.###....",
		"..####.......",
		"..####.......",
		"..####.......",
	},
	quiet = {   -- a knife
		"...........##",
		"..........###",
		".........###.",
		"........###..",
		".......###...",
		"......###....",
		".....###.....",
		"..+.###......",
		"...+##.......",
		"...-++.......",
		"..---.+......",
		".---.........",
		"--...........",
	},
	take = {   -- handcuffs
		".............",
		".............",
		"..-.......-..",
		".###.....###.",
		"#---#...#---#",
		"#...#...#...#",
		"#...#+++#...#",
		"#...#...#...#",
		"#...#...#...#",
		".###.....###.",
		".............",
		".............",
		".............",
	},
	snipe = {   -- a scope
		"....#####....",
		"..##..+..##..",
		".#....+....#.",
		".#....+....#.",
		"#.....+.....#",
		"#...........#",
		"#++++.r.++++#",
		"#...........#",
		"#.....+.....#",
		".#....+....#.",
		".#....+....#.",
		"..##..+..##..",
		"....#####....",
	},
	driveby = {   -- a car with a shot from its window
		".............",
		".............",
		".............",
		"...######....",
		"..#-#.-.#....",
		".#--#.--#r+r.",
		"###########r.",
		"#############",
		"#############",
		".-##-...-##-.",
		"..--.....--..",
		".............",
		".............",
	},
	record = {   -- a dossier
		".#######.....",
		".#.....##....",
		".#.....#.#...",
		".#.....####..",
		".#.-----..#..",
		".#........#..",
		".#.-----..#..",
		".#........#..",
		".#.---+++.#..",
		".#........#..",
		".#.--.....#..",
		".##########..",
		".............",
	},
	more = {   -- three dots
		".............",
		".............",
		".............",
		".............",
		".............",
		".##..##..++..",
		".##..##..++..",
		".............",
		".............",
		".............",
		".............",
		".............",
		".............",
	},
	about = {   -- an i in a box
		".###########.",
		"#...........#",
		"#.....+.....#",
		"#...........#",
		"#....##.....#",
		"#.....#.....#",
		"#.....#.....#",
		"#.....#.....#",
		"#....###....#",
		"#...........#",
		".###########.",
		".............",
		".............",
	},
	controls = {   -- a controller
		".............",
		".............",
		".............",
		"..##.....##..",
		".###########.",
		"##+######-###",
		"#+++####-#-##",
		"##+######-###",
		"#############",
		"####.....####",
		"###.......###",
		".#.........#.",
		".............",
	},
}
local PAINT = { ["#"] = INK, ["+"] = GRN, ["-"] = DIM, r = RED }

-- A picture, s screen pixels to its pixel; one colour for all of it when tint is given.
local function icon(x, y, name, s, tint)
	local rows = ICONS[name]
	if rows == nil then
		return
	end
	for r, line in rows do
		local k = 1
		while k <= 13 do
			local ch = string.sub(line, k, k)
			local e = k
			while e < 13 and string.sub(line, e + 1, e + 1) == ch do
				e += 1
			end
			local c = PAINT[ch]
			if c ~= nil then
				B(x + (k - 1) * s, y + (r - 1) * s, (e - k + 1) * s, s, tint or c)
			end
			k = e + 1
		end
	end
end

-- Corner marks round a box, as a viewfinder's.
local function corners(x, y, w, h, c)
	for _, p in { { x, y, 1, 1 }, { x + w, y, -1, 1 }, { x, y + h, 1, -1 }, { x + w, y + h, -1, -1 } } do
		B(p[3] > 0 and p[1] or p[1] - 8, p[4] > 0 and p[2] or p[2] - 2, 8, 2, c)
		B(p[3] > 0 and p[1] or p[1] - 2, p[4] > 0 and p[2] or p[2] - 8, 2, 8, c)
	end
end

local function kind_of(c)
	return c.story and "story" or c.kind or "hit"   -- (a story chapter is on the ladder, not with its kind)
end
-- The files of a kind, in order.
function M.files(key)
	local t = {}
	for i = 1, #CONTRACTS do
		if kind_of(CONTRACTS[i]) == key then
			table.insert(t, i)
		end
	end
	if key == "story" then   -- (the ladder lists the highest chapter first)
		table.sort(t, function(a, b)
			return CONTRACTS[a].story > CONTRACTS[b].story
		end)
	end
	return t
end
-- The row a kind's list opens on: STORY MODE's next chapter (the lowest open one not cut yet; the
-- top once all are cut), else the first.
function M.first(key)
	local pick = nil
	if key == "story" then
		for r, i in M.files(key) do
			if is_open(i) and not closed(i) then
				pick = r
			end
		end
	end
	return pick or 1
end
-- Where file i is: its kind, its place among them, and that kind's row on the home list.
function M.where(i)
	local key = kind_of(CONTRACTS[i])
	if key == "story" then
		return key, table.find(M.files(key), i) or 1, 0
	end
	for g, gr in M.GROUPS do
		if gr.key == key then
			return key, table.find(M.files(key), i) or 1, g
		end
	end
	return key, 1, 1
end
-- A kind's state: open (any file of it can be taken), closed files, all its files, and the
-- file to close for it to open.
local function group_state(g)
	local files = M.files(g.key)
	local open, done, need = false, 0, nil
	for _, i in files do
		open = open or is_open(i)
		done += closed(i) and 1 or 0
		local n = i <= MAIN and i - 1 or CONTRACTS[i].after
		need = need and math.min(need, n) or n
	end
	return open, done, #files, need or 0
end
-- Any file of this kind can be taken.
function M.open(g)
	return (group_state(g))
end
local function group_of(key)
	if key == "story" then
		return M.STORY
	end
	for _, g in M.GROUPS do
		if g.key == key then
			return g
		end
	end
	return M.GROUPS[1]
end
-- "FILE 03", "LONG SHOT 02": what a file is called on its pages.
local function file_name(i)
	if CONTRACTS[i].story then
		return string.format("ГЛАВА %02d", CONTRACTS[i].story)
	elseif i <= MAIN then
		return string.format("ДОСЬЕ %02d", i)
	end
	local key, pos = M.where(i)
	return string.format("%s %02d", group_of(key).one, pos)
end

-- The top of the app: a cicada, the name, a line. It never changes.
local function draw_head()
	band(0, 92)
	local cx = 115
	Tx(8, 4, "3301", HASH)
	TxR(222, 4, "ЗАЩИЩЕНО", HASH)
	B(cx - 4, 16, 8, 5, INK)
	B(cx - 8, 17, 3, 3, GRN)
	B(cx + 5, 17, 3, 3, GRN)
	B(cx - 5, 21, 10, 8, INK)
	Ln(cx - 5, 29, cx, 50, INK, 1.4)
	Ln(cx + 5, 29, cx, 50, INK, 1.4)
	B(cx - 4, 33, 8, 1, DIM)
	B(cx - 3, 37, 6, 1, DIM)
	B(cx - 2, 41, 4, 1, DIM)
	for _, s in { -1, 1 } do
		Ln(cx + s * 5, 22, cx + s * 36, 30, INK, 1.4)
		Ln(cx + s * 36, 30, cx + s * 30, 50, INK, 1.4)
		Ln(cx + s * 30, 50, cx + s * 5, 28, INK, 1.4)
		Ln(cx + s * 5, 24, cx + s * 31, 42, DIM, 1)
	end
	local name = clean(CONFIG.app_name, 30)
	local spaced = string.sub(string.gsub(name, ".", "%0 "), 1, -2)
	TxC(58, #spaced * 6 <= 214 and spaced or name, INK)
	TxC(72, "НИКТО НЕ НАЗОВЁТ. ТОЛЬКО ЦИФРЫ.", DIM)
	B(8, 90, 214, 1, FAINT)
end

-- Noise where a locked file's words would be.
local function hash_lines(y, seed, lines)
	local x = (seed * 7919 + 104729) % 2147483647
	for i = 0, lines - 1 do
		local parts = table.create(12)
		for k = 1, 12 do
			x = (x * 48271) % 2147483647
			parts[k] = string.format("%02X", x % 256)
		end
		Tx(8, y + i * 12, table.concat(parts, " "), HASH)
	end
end

-- The row under a kind's files: the way back.
local EXTRA = { home = "<  НАЗАД" }

-- Who is with the mark, and how the mark spends the day (the dossier).
local function detail_word(c)
	if c.chase then
		local b = math.min(c.escorts or 1, 2)
		return (c.guards or 0) .. " ОХРАНЫ, " .. b .. (b == 1 and " КАТЕР" or " КАТЕРА")
	elseif c.kind == "yacht" or c.kind == "mansion" then
		return ((c.guards or 0) + (c.posts or 0)) .. ((c.kind == "mansion" or c.barge) and " ОХРАННИКОВ, " or " ОХРАНЫ, ") .. (c.guests or 0) .. " ГОСТЕЙ"
	end
	local n = c.guards or 0
	if not spawning then
		return n > 0 and "ПОД ОХРАНОЙ" or "ОДИН"
	end
	return n == 0 and "ОДИН" or (n == 1 and "1 ТЕЛОХРАНИТЕЛЬ" or n .. " ТЕЛОХРАНИТЕЛЯ")
end
local function routine_word(c)
	if c.kind == "snipe" then
		return c.stage and "СРЕДИ ТОЛПЫ" or (c.car and "ЕДЕТ МИМО" or "ИДЁТ ПО УЛИЦЕ")
	elseif c.kind == "driveby" then
		return "НА ДОРОГЕ"
	elseif c.chase then
		return "НА КАТЕРЕ"
	elseif c.kind == "yacht" then
		return c.barge and "НА ВЕЧЕРИНКЕ, СО СВОИМ КОРАБЛЁМ" or "ВЕЧЕРИНКА НА ЯХТЕ"
	elseif c.kind == "mansion" then
		return c.bar and "ПЬЁТ НА КРЫШЕ" or "ДОМА, СО СВОИМ ТИГРОМ"
	elseif c.driver >= 50 then
		return "ПОЧТИ ВСЕГДА ЗА РУЛЁМ"
	end
	return "ИДЁТ, ОТВЕЧАЕТ НА ЗВОНКИ"
end

-- What RECORD and MORE show under the first page's list.
local function record_panel()
	local _, name, need = RANK.rank(save)
	Tx(8, 211, "ТВОИ ЗАПИСИ", DIM)
	Tx(8, 225, name, INK, 2)
	kv(252, "КИЛЛЫ", tostring(save.hits))
	kv(266, "ТА", tostring(save.sa or 0) .. " ТИХИХ УБИЙЦ")
	kv(280, "ПРОВАЛ", tostring(save.failed))
	kv(294, "ЗАРАБОТАНО", money(save.earned))
	note_lines(312, need ~= "" and ("ДАЛЬШЕ: " .. need) or "ВЫШЕ ЭТОГО НЕТ.", DIM, 2)
end
local function more_panel()
	Tx(8, 211, "И ВСЁ ОСТАЛЬНОЕ", DIM)
	Tx(8, 225, "ЕЩЁ", INK, 2)
	local gap = #MORE.ITEMS > 3 and 13 or 16
	for k, it in MORE.ITEMS do
		local y = 252 + (k - 1) * gap
		icon(8, y - 3, it[3], 1)
		Tx(28, y, MORE.words(it), INK)
	end
	kv(306, "ОТКРЫТЬ", KEYS.summary()[1][2])
	kv(320, "МАСКИРОВКА", KEYS.summary()[4][2])
	Tx(8, 340, "ВЕРСИЯ " .. MORE.VERSION, HASH)
end

-- STORY MODE's chapters (highest first, as the ladder lists them), the ones cut, and the next one.
local function story_state()
	local files, cut, nxt = M.files("story"), 0, nil
	for _, i in files do
		if closed(i) then
			cut += 1
		elseif is_open(i) then
			nxt = i
		end
	end
	return files, cut, nxt
end

-- The first page: STORY MODE or CONTRACTS, then RECORD and MORE; under them the one the list is on.
local HOME = { { "ИСТОРИИ", "story" }, { "КОНТРАКТЫ", "hit" }, { "ЗАПИСИ", "record" }, { "ЕЩЁ", "more" } }
local function draw_home()
	local row = app.sel
	local _, cut, nxt = story_state()
	band(92, 206)
	Tx(8, 97, "> РАБОТА", GRN)
	TxR(222, 97, "ВЫБЕРИ, КАК РАБОТАТЬ", DIM)
	for r, it in HOME do
		local y = 115 + (r - 1) * 21
		local c = INK
		if r == row then
			B(6, y - 5, 218, 17, GRN)
			c = BG
		end
		icon(10, y - 3, it[2], 1, r == row and BG or nil)
		Tx(30, y, it[1], c)
		local right = r == 1 and (cut .. "/" .. M.STORY.planned) or (r == 2 and (save.done .. "/" .. MAIN)
			or (r == 3 and select(2, RANK.rank(save)) or "УПРАВЛЕНИЕ, ПОМОЩЬ"))
		TxR(220, y, right, r == row and BG or DIM)
	end
	B(8, 204, 214, 1, FAINT)

	band(206, 366)
	if row == 1 then
		Tx(8, 211, "ЦЕПОЧКА", DIM)
		Tx(8, 225, "РЕЖИМ ИСТОРИИ", INK, 2)
		kv(252, "ГЛАВ", cut .. " ИЗ " .. M.STORY.planned .. " СРЕЗАНО")
		kv(266, "ДАЛЬШЕ", nxt ~= nil and (file_name(nxt) .. ": " .. CONTRACTS[nxt].code) or "СКОРО БОЛЬШЕ")
		note_lines(286, M.STORY.blurb, DIM, 4)
	elseif row == 2 then
		Tx(8, 211, "ЛЮБОЙ ПОРЯДОК", DIM)
		Tx(8, 225, "КОНТРАКТЫ", INK, 2)
		kv(252, "ДОСЬЕ", save.done .. " ИЗ " .. MAIN .. " ЗАКРЫТО")
		kv(266, "ВИДЫ", #M.GROUPS .. " ВИДА РАБОТЫ")
		note_lines(286, "КАЖДЫЙ ВИД КОНТРАКТА ОТ ЦИКАДЫ: КИЛЛЫ, ТИШИНА, ПОХИЩЕНИЯ, ДАЛЬНИЕ, ИЗ МАШИНЫ, В МОРЕ. ИГРАЙ КАК ХОЧЕШЬ.", DIM, 4)
	elseif row == 3 then
		record_panel()
	else
		more_panel()
	end
end

-- CONTRACTS: the kinds of work, each with its picture, then BACK; under them the one the list is on.
local function draw_groups()
	local G, row = M.GROUPS, app.sel
	band(92, 206)
	Tx(8, 97, "> КОНТРАКТЫ", GRN)
	TxR(222, 97, save.done .. " ИЗ " .. MAIN .. " ЗАКРЫТО", DIM)
	for r = 1, #G + 1 do
		local y, g = 109 + (r - 1) * 12, G[r]
		local open, done, n = true, 0, 0
		if g ~= nil then
			open, done, n = group_state(g)
		end
		local c = g == nil and GRN or (open and INK or DIM)
		if r == row then
			B(6, y - 3, 218, 13, GRN)
			c = BG
		end
		if g ~= nil then
			icon(10, y - 3, g.key, 1, (r == row and BG) or (not open and HASH) or nil)
			Tx(30, y, g.name, c)
			TxR(220, y, open and (done .. "/" .. n) or "--", r == row and BG or (done == n and OLD or DIM))
		else
			Tx(30, y, "НАЗАД", c)
		end
	end
	B(8, 204, 214, 1, FAINT)

	band(206, 366)
	local g = G[row]
	if g == nil then
		Tx(8, 211, "НАЗАД К", DIM)
		Tx(8, 225, "РАБОТЕ", INK, 2)
		note_lines(252, "ИСТОРИИ, КОНТРАКТЫ, ТВОИ ЗАПИСИ.", DIM, 2)
		return
	end
	local open, done, n, need = group_state(g)
	Tx(8, 211, string.format("ВИД %02d", row), DIM)
	if open then
		TxR(222, 211, done .. " ИЗ " .. n .. " ЗАКРЫТО", done == n and OLD or GRN)
	else
		TxR(222, 211, "ЗАШИФРОВАНО", RED)
	end
	corners(83, 222, 64, 64, open and GRN or HASH)
	icon(89, 228, g.key, 4, not open and HASH or nil)
	local lines = g.lines or { g.name }
	for k, w in lines do
		TxC(294 + (k - 1) * 16, w, open and INK or DIM, 2)
	end
	local yb = 294 + #lines * 16 + 4
	if open then
		note_lines(yb, g.blurb, DIM, (366 - yb) // 12)
	else
		Tx(8, yb, string.format("ЗАКРОЙ ДОСЬЕ %02d ЧТОБЫ ОТКРЫТЬ", need), DIM)
		if app.flash ~= nil then
			B(8, yb + 16, 214, 16, RED)
			TxC(yb + 20, "ДОСТУП ЗАПРЕЩЁН", BG)
		end
	end
end

-- ---- STORY MODE: the ladder ------------------------------------------------------------------
-- The best run of each chapter, kept ("story": { c1 = { n = 1 to 3, cold = true } }), from the
-- debrief the main script keeps: 3 a silent assassin, 2 a professional, 1 done. cold: killed while
-- he begged (the COLD BLOODED bonus).
local best = nil
local function story_best()
	if best == nil then
		local ok, kept = pcall(vise.storage.get, "story")
		best = (ok and type(kept) == "table") and kept or {}
	end
	local d = last
	local ch = (d ~= nil and type(d.index) == "number") and CONTRACTS[d.index] or nil
	if ch ~= nil and ch.story ~= nil then
		local k = tostring(d.time) .. "/" .. tostring(d.total) .. "/" .. tostring(d.code)
		if best.last ~= k then
			best.last = k
			local key = "c" .. ch.story
			local b = type(best[key]) == "table" and best[key] or { n = 0 }
			b.n = math.max(b.n or 0, d.rating == "SA" and 3 or (d.rating == "PRO" and 2 or 1))
			if type(d.why) == "string" and string.find(d.why, "ХОЛОДНОКРОВНЫЙ", 1, true) then
				b.cold = true
			end
			best[key] = b
			pcall(vise.storage.set, "story", best)
		end
	end
	return best
end
-- Three marks: n filled.
local function marks(x, y, n, c)
	for i = 1, 3 do
		local sx = x + (i - 1) * 9
		if i <= n then
			B(sx, y, 6, 6, c)
		else
			B(sx, y, 6, 1, HASH)
			B(sx, y + 5, 6, 1, HASH)
			B(sx, y, 1, 6, HASH)
			B(sx + 5, y, 1, 6, HASH)
		end
	end
end
-- The chain, climbed from the bottom: the rungs not made yet on top (locked), then the chapters,
-- highest first, then BACK; a bar up the right edge fills as the chain is cut. Under it, the one
-- the list is on.
local function draw_ladder()
	local files, row = app.files or {}, app.sel
	local S, done = M.STORY, story_best()
	local _, cut = story_state()
	local made = 0
	for _, i in files do
		if type(i) == "number" then
			made = math.max(made, CONTRACTS[i].story)
		end
	end
	band(92, 196)
	icon(8, 94, "story", 1)
	Tx(26, 97, "РЕЖИМ ИСТОРИИ: ЦЕПОЧКА", GRN)
	local k = 0
	for n = made + math.max(0, math.min(S.planned - made, 6 - #files)), made + 1, -1 do
		local y = 113 + k * 13
		Tx(10, y, string.format("%02d", n), HASH)
		Tx(30, y, S.tiers[n] or "", HASH)
		Tx(80, y, "???????", HASH)
		TxR(218, y, "ЗАКРЫТО", HASH)
		k += 1
	end
	for r, i in files do
		local y = 113 + k * 13
		k += 1
		local live = type(i) == "number" and is_open(i)
		local c = type(i) ~= "number" and GRN or (closed(i) and OLD or (live and INK or DIM))
		if r == row then
			B(6, y - 3, 214, 13, GRN)
			c = BG
		end
		if type(i) ~= "number" then
			Tx(10, y, "НАЗАД", c)
		else
			local ch = CONTRACTS[i]
			local b = done["c" .. ch.story]
			Tx(10, y, string.format("%02d", ch.story), c)
			Tx(30, y, S.tiers[ch.story] or "", c)
			Tx(80, y, live and clean(ch.code, 15) or "???????", c)
			if type(b) == "table" and (b.n or 0) > 0 then
				marks(194, y, b.n, r == row and BG or GRN)
			else
				TxR(218, y, live and "ДАЛЬШЕ" or "ЗАКРЫТО", c)
			end
		end
	end
	B(225, 110, 2, 82, FAINT)
	local fill = math.floor(82 * cut / S.planned + 0.5)
	if fill > 0 then
		B(225, 192 - fill, 2, fill, GRN)
	end
	B(8, 194, 214, 1, FAINT)

	band(196, 366)
	if app.note ~= nil then
		note_lines(330, app.note, RED, 3)
	end
	local sel = files[row]
	if type(sel) ~= "number" then
		Tx(8, 202, "НАЗАД К", DIM)
		Tx(8, 216, "РАБОТЕ", INK, 2)
		note_lines(244, S.blurb, DIM, 4)
		return
	end
	local ch = CONTRACTS[sel]
	Tx(8, 202, file_name(sel) .. " / " .. (S.tiers[ch.story] or ""), DIM)
	if not is_open(sel) then
		TxR(222, 202, "ЗАШИФРОВАНО", RED)
		Tx(8, 216, "???????", DIM, 2)
		hash_lines(244, sel * 31, 4)
		Tx(8, 300, string.format("СРЕЗЬ ГЛАВУ %02d ЧТОБЫ ОТКРЫТЬ", ch.story - 1), DIM)
		return
	end
	TxR(222, 202, closed(sel) and "СРЕЗАНО" or "ОТКРЫТО", closed(sel) and OLD or GRN)
	Tx(8, 216, ch.code, INK, 2)
	kv(244, "ВЫПЛАТА", "ДО " .. money(pay_of(sel)) .. (closed(sel) and " (ПОВТОР)" or ""))
	kv(258, "ОКНО", ch.minutes .. " МИН")
	local b = done["c" .. ch.story]
	Tx(8, 272, "ЛУЧШИЙ", DIM)
	if type(b) == "table" and (b.n or 0) > 0 then
		marks(68, 272, b.n, GRN)
		if b.cold then
			Tx(104, 272, "ХОЛОДНОКРОВНЫЙ", RED)
		end
	else
		Tx(68, 272, "ЕЩЁ НЕ ИГРАЛ", DIM)
	end
	kv(286, "ОЦЕНКИ", "СДЕЛАНО, ПРО, ТИХО")
	if app.note == nil then
		Tx(8, 306, clean(ch.note[1] or "", 35), DIM)
		Tx(8, 318, clean(ch.note[2] or "", 35), DIM)
	end
end

-- A kind's page: its files, and under them the one the list is on.
local function draw_files()
	if app.cat == "story" then
		return draw_ladder()
	end
	local files, row = app.files or {}, app.sel
	local n, sel = #files, files[app.sel]
	local g = group_of(app.cat)
	local open, done, all = group_state(g)
	band(92, 196)
	icon(8, 94, g.key, 1)
	Tx(26, 97, g.name, GRN)
	local count = done .. "/" .. all .. " ЗАКРЫТО"
	if 26 + #g.name * 6 + 12 + #count * 6 <= 222 then
		TxR(222, 97, count, DIM)
	end
	local first = math.clamp(row - 2, 1, math.max(1, n - 5))
	for k = 0, math.min(5, n - 1) do
		local r = first + k
		local i, y = files[r], 113 + k * 13
		local live = type(i) == "number" and is_open(i)
		local c = type(i) ~= "number" and GRN or (closed(i) and OLD or (live and INK or DIM))
		if r == row then
			B(6, y - 3, 218, 13, GRN)
			c = BG
		end
		if type(i) ~= "number" then
			Tx(10, y, EXTRA[i] or "", c)
		else
			Tx(10, y, string.format("%02d", r), c)
			Tx(30, y, live and CONTRACTS[i].code or "???????", c)
			TxR(220, y, live and money(pay_of(i)) or "ЗАКРЫТО", c)
		end
	end
	B(8, 194, 214, 1, FAINT)

	band(196, 366)
	if app.note ~= nil then
		note_lines(330, app.note, RED, 3)
	end
	local c = type(sel) == "number" and CONTRACTS[sel] or nil
	if c == nil then
		Tx(8, 202, "НАЗАД К", DIM)
		Tx(8, 216, "РАБОТЕ", INK, 2)
		note_lines(244, "КАЖДЫЙ ВИД КОНТРАКТА ОТ ЦИКАДЫ.", DIM, 2)
		return
	end
	Tx(8, 202, file_name(sel), DIM)
	if not is_open(sel) then
		TxR(222, 202, "ЗАШИФРОВАНО", RED)
		Tx(8, 216, "???????", DIM, 2)
		hash_lines(244, sel * 31, 4)
		Tx(8, 300, string.format("ЗАКРОЙ ДОСЬЕ %02d ЧТОБЫ ОТКРЫТЬ", sel <= MAIN and sel - 1 or c.after), DIM)
		if app.flash ~= nil then
			B(8, 316, 214, 16, RED)
			TxC(320, "ДОСТУП ЗАПРЕЩЁН", BG)
		end
		return
	end
	if closed(sel) then
		TxR(222, 202, "ЗАКРЫТО", OLD)
	else
		TxR(222, 202, "ОТКРЫТО", GRN)
	end
	Tx(8, 216, c.code, INK, 2)
	kv(244, "ВЫПЛАТА", "ДО " .. money(pay_of(sel)) .. (closed(sel) and " (ПОВТОР)" or ""))
	kv(258, "ОКНО", c.minutes .. " МИН")
	Tx(8, 272, c.loud and "ШУМ" or "ТРЕВОГА", DIM)
	stars(68, 272, c.loud or c.heat)
	kv(286, "БРОНЯ", armour_word(c.armour))
	kv(300, "ОХРАНА", detail_word(c), (c.guards or 0) > 0 and RED or nil)
	if app.note == nil then
		Tx(8, 320, clean(c.note[1] or "", 35), DIM)
		Tx(8, 332, clean(c.note[2] or "", 35), DIM)
	end
end

-- A file picked: who, where, and the two rows.
local function draw_confirm()
	local o = app.offer
	band(92, 296)
	Tx(8, 97, "> " .. file_name(o.index) .. " / ПОДТВЕРДИТЬ", GRN)
	Tx(8, 114, o.c.code, INK, 2)
	if o.c.dossier then   -- (a story chapter: its file instead of the details)
		kv(142, "ЦЕЛЬ", o.who)
		kv(156, "ВЫПЛАТА", "ДО " .. money(o.pay) .. (o.replay and " (ПОВТОР)" or ""))
		kv(170, "ОКНО", o.c.minutes .. " МИН")
		if app.note ~= nil then
			note_lines(188, app.note, RED, 3)
		else
			Tx(8, 188, "> ДЕЛО", GRN)
			note_lines(202, o.c.dossier, INK, 7)
		end
		band(296, 366)
		B(8, 298, 214, 1, FAINT)
		page_rows(312, { "ПРИНЯТЬ КОНТРАКТ", "НАЗАД" })
		return
	end
	kv(142, "ЦЕЛЬ", o.who)
	kv(156, "РАЙОН", o.where)
	kv(170, "ВЫПЛАТА", "ДО " .. money(o.pay) .. (o.replay and " (ПОВТОР)" or ""))
	kv(184, "ОКНО", o.c.minutes .. " МИН")
	Tx(8, 198, o.c.loud and "ШУМ" or "ТРЕВОГА", DIM)
	stars(68, 198, o.c.loud or o.c.heat)
	kv(212, "БРОНЯ", armour_word(o.c.armour))
	kv(226, "ОХРАНА", detail_word(o.c), (o.c.guards or 0) > 0 and RED or nil)
	kv(240, "РАСПОРЯДОК", routine_word(o.c))
	if app.note ~= nil then   -- (why it was not taken: the police are on you)
		note_lines(260, app.note, RED, 3)
	end
	Tx(8, 260, app.note == nil and ((o.c.guards or 0) > 0 and "МАСКИРОВКА ПРОПУСТИТ ЧЕРЕЗ ОХРАНУ." or "ЧАСЫ ПОШЛИ ПОСЛЕ ПРИНЯТИЯ.") or "", DIM)
	Tx(8, 272, app.note ~= nil and "" or o.c.kind == "take" and "ОПЛАТА ПРИ ПЕРЕДАЧЕ. ТОЛЬКО ЖИВЫМ."
		or (o.c.kind == "quiet" and "УВИДЯТ - ВСЁ, КОНЕЦ."
		or (o.c.kind == "driveby" and "ТОЛЬКО ИЗ МАШИНЫ. ПОTEM УХОДИ."
		or (o.c.chase and "ХВАТАЙ БЫСТРЫЙ КАТЕР. НЕ ОТСТАВАЙ." or (o.c.kind == "yacht" and (o.c.barge and "Возьми джетски. Проверь сувы." or "КАТЕР ИЛИ ПЛЫВИ. СЛИВАЙСЯ.") or (o.c.kind == "mansion" and "БОСС И ТИГР, ПОTEM УХОДИ." or "ОПЛАТА КОГДА УЙДЁШЬ ЧИСТО."))))), DIM)
	band(296, 366)
	B(8, 298, 214, 1, FAINT)
	page_rows(312, { "ПРИНЯТЬ КОНТРАКТ", "НАЗАД" })
end

-- A few seconds after ACCEPT CONTRACT: the deal is on, then the file's page follows.
local function draw_accepted()
	band(92, 296)
	Tx(8, 97, "> " .. file_name(job.index) .. " / ПРИНЯТ", GRN)
	B(8, 114, 214, 28, GRN)
	TxC(120, "КОНТРАКТ ПРИНЯТ", BG, 2)
	kv(154, "ЦЕЛЬ", job.who)
	kv(168, "РАЙОН", job.where)
	kv(182, "ВЫПЛАТА", "ДО " .. money(job.pay))
	kv(196, "ОКНО", job.c.minutes .. " МИН")
	Tx(8, 216, "РАЙОН ОТМЕЧЕН НА КАРТЕ.", DIM)
	Tx(8, 228, CONFIG.route and "МАРШРУТ НА ТВОЁМ GPS." or "НЕТ МАРШРУТА: ИЩИ СВОЙ ПУТЬ.", DIM)
	if job.c.heat > 0 then
		Tx(8, 240, "ПОЛИЦИЯ ОТВЕТИТ НА ЭТО.", RED)
	end
	hash_lines(260, job.index * 17, 2)
	band(296, 366)
	B(8, 298, 214, 1, FAINT)
	page_rows(312, { "ОТКРЫТЬ ДОСЬЕ", "ЗАКРЫТЬ" })
end

local function job_status()
	if phase == "travel" then
		return "В ПУТИ"
	elseif phase == "escape" then
		return "УХОДИ"
	elseif job.target == nil then
		return "ИЩЕТ"
	end
	return STEP[job.step] or "ОТМЕЧЕН"
end

local function job_minutes()
	return math.max(0, math.ceil((job.deadline - clock) / 60))
end

-- The contract that is running.
local function draw_job()
	band(92, 296)
	Tx(8, 97, "> " .. file_name(job.index) .. " / АКТИВЕН", GRN)
	Tx(8, 114, job.c.code, INK, 2)
	kv(142, "ЦЕЛЬ", job.who)
	kv(156, "СТАТУС", job_status(), GRN)
	kv(170, "ВРЕМЯ", phase == "escape" and "БЕЗ ЛИМИТА" or (job_minutes() .. " МИН"))
	kv(184, "ВЫПЛАТА", "ДО " .. money(job.pay))
	Tx(8, 198, "ЖАР", DIM)
	stars(68, 198, job.c.heat)
	if job.dline ~= nil then
		kv(212, "ОХРАНА", job.dline, job.dline_c == 2 and RED or (job.dline_c == 1 and INK or GRN))
	end
	if app.note ~= nil then
		Tx(8, 228, "> РАЗВЕДДАННЫЕ", GRN)
		note_lines(242, app.note, INK, 4)
	end
	band(296, 366)
	B(8, 298, 214, 1, FAINT)
	page_rows(312, { "НАЙТИ ЦЕЛЬ", "ОТМЕНИТЬ", "ЗАКРЫТЬ" })
end

-- How the last contract went (last: kept by the main script when it was paid).
local RATED = { SA = GRN, PRO = OLD, LOUD = DIM, MESS = RED }
local function draw_debrief()
	local d = last
	band(92, 296)
	Tx(8, 97, "> " .. file_name(d.index) .. " / ОТЧЁТ", GRN)
	Tx(8, 114, clean(d.code, 17), INK, 2)
	B(8, 140, 214, 26, RATED[d.rating] or DIM)
	TxC(145, clean(d.name, 17), BG, 2)
	kv(176, "ЦЕЛЬ", d.who)
	kv(190, "ВРЕМЯ", d.time)
	kv(204, "ТРЕВОГА", d.alerts, d.alerts == "НИКТО" and GRN or RED)
	kv(218, "ТЕЛА", d.bodies == 0 and "ТОЛЬКО ЦЕЛЬ" or ("ЦЕЛЬ + " .. d.bodies), d.bodies == 0 and GRN or RED)
	kv(232, "ПОЛИЦИЯ", d.police and "ДА" or "НЕТ", d.police and RED or GRN)
	kv(246, "ОПЛАЧЕНО", money(d.total), GRN)
	note_lines(262, d.why, DIM, 2)
	band(296, 366)
	B(8, 298, 214, 1, FAINT)
	if d.promoted then
		TxC(300, "ПОВЫШЕНИЕ: " .. clean(d.promoted, 20), GRN)
	end
	page_rows(318, { "ДОСЬЕ", "ЗАКРЫТЬ" })
end

-- CONTROLS: every key and button of the mod (lib\contractor_keys.luau), the one being set.
local function draw_controls()
	local v = KEYS.view(app.sel)
	band(92, 274)
	icon(8, 94, "controls", 1)
	Tx(26, 97, "ЕЩЁ / УПРАВЛЕНИЕ", GRN)
	TxR(222, 97, "СОХРАНЕНО", DIM)
	for r, it in v.rows do
		local y = 112 + (r - 1) * 13
		local on = r == app.sel
		if on then
			B(6, y - 3, 218, 13, GRN)
		end
		Tx(10, y, it[1], on and BG or (r > #v.rows - 2 and GRN or DIM))
		TxR(220, y, clean(it[2], 15), on and BG or (it[3] and RED or INK))
	end
	B(8, 270, 214, 1, FAINT)
	band(274, 366)
	if v.cap ~= nil then
		local big = #v.cap * 12 <= 206
		B(8, 278, 214, 26, GRN)
		TxC(big and 284 or 288, v.cap, BG, big and 2 or 1)
		note_lines(312, v.note, INK, 4)
	else
		note_lines(280, v.note, v.warn and RED or DIM, 7)
	end
end

-- MORE: CONTROLS, HOW TO PLAY, ABOUT, BACK.
local function draw_more()
	band(92, 366)
	icon(8, 94, "more", 1)
	Tx(26, 97, "ЕЩЁ", GRN)
	local gap = #MORE.ITEMS + 1 > 4 and 15 or 18
	for r = 1, #MORE.ITEMS + 1 do
		local it, y = MORE.ITEMS[r], 116 + (r - 1) * gap
		local on = r == app.sel
		if on then
			B(6, y - 5, 218, 17, GRN)
		end
		if it ~= nil then
			icon(10, y - 3, it[3], 1, on and BG or nil)
		end
		Tx(30, y, it and MORE.words(it) or "НАЗАД", on and BG or (it and INK or GRN))
	end
	B(8, 194, 214, 1, FAINT)
	local it = MORE.ITEMS[app.sel]
	if it == nil then
		Tx(8, 204, "НАЗАД К", DIM)
		Tx(8, 218, "РАБОТЕ", INK, 2)
		return
	end
	corners(83, 206, 64, 64, GRN)
	icon(89, 212, it[3], 4)
	TxC(282, it[1], INK, 2)
	note_lines(306, it[4], DIM, 4)
end

-- HOW TO PLAY.
local function draw_guide()
	band(92, 366)
	icon(8, 94, "record", 1)
	Tx(26, 97, "ЕЩЁ / КАК ИГРАТЬ", GRN)
	local y = 116
	for _, p in MORE.guide() do
		y += note_lines(y, p, INK, 5) * 12 + 8
	end
	page_rows(math.max(y + 6, 350), { "НАЗАД" })
end

-- ABOUT.
local function draw_about()
	band(92, 366)
	icon(8, 94, "about", 1)
	Tx(26, 97, "ЕЩЁ / О МОДЕ", GRN)
	TxC(122, "КОНТРАКТОР", INK, 2)
	TxC(144, "АВТОР ZAZATSAR", GRN)
	for k, line in MORE.about() do
		kv(170 + (k - 1) * 14, line[1], line[2])
	end
	Tx(8, 236, "БАГИ И ИДЕИ:", DIM)
	Tx(8, 250, MORE.SITE, INK)
	note_lines(270, "РАННЯЯ БЕТА. СКОРО БОЛЬШЕ: РОЛИ ДЛЯ МАСКИРОВОК, НОВЫЕ ВИДЫ РАБОТЫ.", DIM, 3)
	page_rows(340, { "НАЗАД" })
end

local function draw_foot()
	band(366, 402)
	B(8, 368, 214, 1, FAINT)
	Tx(8, 375, "УБИЙСТВ " .. save.hits, DIM)
	TxR(222, 375, "ЗАРАБОТАНО " .. money(save.earned), DIM)
	local _, rank = RANK.rank(save)
	if save.owed > 0 then
		Tx(8, 388, "ДОЛГ " .. money(save.owed), GRN)
		TxR(222, 388, rank, DIM)
	else
		Tx(8, 388, "РАНГ " .. rank, DIM)
		TxR(222, 388, "0x0CE5  7 11 13", HASH)
	end
end

local function compose()
	building = {}
	draw_head()
	if app ~= nil then
		if app.page == "confirm" and app.offer ~= nil then
			draw_confirm()
		elseif app.page == "accepted" and job ~= nil then
			draw_accepted()
		elseif app.page == "job" and job ~= nil then
			draw_job()
		elseif app.page == "debrief" and last ~= nil and last.code ~= nil then
			draw_debrief()
		elseif app.page == "home" then
			draw_home()
		elseif app.page == "work" then
			draw_groups()
		elseif app.page == "controls" then
			draw_controls()
		elseif app.page == "more" then
			draw_more()
		elseif app.page == "guide" then
			draw_guide()
		elseif app.page == "about" then
			draw_about()
		else
			draw_files()
		end
		draw_foot()
	end
	bands, building, ops = building, nil, nil
	gen += 1
end

-- ---- Drawn into the phone's own display (the Drug Dealer mod's helper plugin) --------------
-- A surface is put on the phone and the helper plugin draws into it, asked as drug_menu.luau
-- asks ("GFX" lines in vise.log). It keeps what was drawn: only changed bands are sent.
local rt = { id = -1, ent = nil, was = -1, fail = 0, queue = {}, at = 1, wait = 0, live = false, painted = {}, gen = -1 }
local VEH_PAGE = 4   -- seconds the page shows across the screen when the app is opened while not on foot (0: never)
local DOT = string.format("%04X%04X", math.floor(65535 / 230 + 0.5), math.floor(65535 / 402 + 0.5))

local function gfx(s)
	vise.log("drug_menu: GFX " .. s)
end

local function rt_put(e, id)
	pcall(N, "GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", e, 0, id)
end

-- Gives the display back: the game's own surface on the phone again, then ours released.
local function real_end()
	if rt.id < 0 then
		return
	end
	gfx("X")
	if rt.was > 0 and rt.ent ~= nil and vise.native.handle_valid(rt.ent) then
		rt_put(rt.ent, rt.was)
	end
	pcall(N, "GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", rt.id)
	rt.id, rt.ent, rt.at, rt.wait, rt.live, rt.gen = -1, nil, 1, 0, false, -1
	table.clear(rt.queue)
	table.clear(rt.painted)
end

local function hexbox(x, y, w, h, r, g, b, a)
	if x < 0 then
		w += x
		x = 0
	end
	if y < 0 then
		h += y
		y = 0
	end
	w, h = math.min(w, 230 - x), math.min(h, 402 - y)
	if w <= 0 or h <= 0 then
		return nil
	end
	return string.format("%03X%03X%03X%03X%02X%02X%02X%02X", math.floor(x / 230 * 4095 + 0.5),
		math.floor(y / 402 * 4095 + 0.5), math.floor(w / 230 * 4095 + 0.5), math.floor(h / 402 * 4095 + 0.5), r, g, b, a)
end

-- A band as the plugin takes it: its ground, then boxes (20 hex digits each) and texts
-- ("T", where, a dot's size, the colour, the words).
local function band_items(bd)
	local items = {}
	local function add(s)
		if s ~= nil then
			items[#items + 1] = s
		end
	end
	add(hexbox(0, bd.y0, 230, bd.y1 - bd.y0, BG[1], BG[2], BG[3], 255))
	for _, o in bd.ops do
		local kind = o[1]
		if kind == 1 then
			add(hexbox(o[2], o[3], o[4], o[5], o[6], o[7], o[8], o[9]))
		elseif kind == 2 then
			-- A row of square dabs.
			local t = o[10]
			local dx, dy = o[4] - o[2], o[5] - o[3]
			local n = math.max(1, math.ceil(math.max(math.abs(dx), math.abs(dy)) / t))
			for i = 0, n do
				add(hexbox(o[2] + dx * i / n - t / 2, o[3] + dy * i / n - t / 2, t, t, o[6], o[7], o[8], o[9]))
			end
		else
			-- All letters (any size): their rectangles, as boxes (кириллица через GLYPH_RU).
			local x, y, words, size = o[2], o[3], o[4], o[9]
			-- поддержка кириллицы: while вместо for, чтобы реально пропускать 2-й байт UTF-8
			local i = 1
			while i <= #words do
				local byte = string.byte(words, i)
				local gl
				if byte >= 0xD0 and byte <= 0xD1 then
					-- кириллица: 2 байта в UTF-8, берём полный символ
					local full_char = string.sub(words, i, i + 1)
					if #full_char == 2 then
						gl = GLYPH_RU[full_char] or GLYPH_RU[string.upper(full_char)]
						i += 2 -- пропускаем оба байта
					else
						-- обрыв: одна старшая часть, рисуем как есть
						gl = GLYPH_RU[full_char]
						i += 1
					end
				else
					-- латынь или цифры: 1 байт
					gl = GLYPH[byte - 31]
					i += 1
				end
				if gl ~= nil then
					for j = 1, #gl, 4 do
						add(hexbox(x + gl[j] * size, y + gl[j + 1] * size, gl[j + 2] * size, gl[j + 3] * size,
							o[5], o[6], o[7], o[8]))
					end
				end
				x += 6 * size
			end
		end
	end
	return items
end

-- Queues them in lists ("B" to "E") of at most 320 boxes (the game takes 400 a frame): boxes
-- ten to a line, each text a line.
local function real_queue(items)
	local q = rt.queue
	local n, row = 0, nil
	local function flush()
		if row ~= nil and #row > 1 then
			q[#q + 1] = table.concat(row)
		end
		row = { "R " }
	end
	for _, s in items do
		local text = string.byte(s) == 84   -- "T"
		local m = 1
		if text then
			m = 0
			for p = 25, #s do
				m += GN[string.byte(s, p) - 31] or 0
			end
		end
		if row == nil or n + m > 320 then
			if row ~= nil then
				flush()
				q[#q + 1] = "E"
			end
			q[#q + 1] = "B " .. rt.id .. " 0 -1 -1 1"
			q[#q + 1] = "P 0 FEE7DFDA875924C4 0000000082079169 0.5 0.5 0.5 0.5"
			n, row = 0, { "R " }
		end
		n += m
		if text then
			flush()
			q[#q + 1] = "T " .. string.sub(s, 2)
		else
			row[#row + 1] = s
			if #row > 10 then
				flush()
			end
		end
	end
	if row ~= nil then
		flush()
		q[#q + 1] = "E"
	end
end

-- Every tick. App open and phone in hand: the surface on the phone and the page on it.
-- Otherwise the phone's own screen is given back.
local function real_step()
	local show = app ~= nil and rt.fail < 2 and phone.out and phone.ent ~= nil
	if show and phone.veh then
		-- Not on foot (driving, swimming) no phone is in your hand: the game shows the surface large and
		-- see-through across the whole screen, and every change of the page flickers over it. Liked as
		-- an effect, not as a constant: it shows for VEH_PAGE seconds when the app opens, then the
		-- surface is given back and the app's list is all there is (17 Dec 2026).
		if rt.flash ~= app then
			rt.flash, rt.flash_end = app, clock + VEH_PAGE
		end
		show = clock < rt.flash_end
	end
	if not show then
		real_end()
		return
	end
	if rt.id < 0 then
		local ok, id = pcall(N, "GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,b->i32", 690, 1206, 28, false)
		if not ok or type(id) ~= "number" or id < 0 then
			rt.fail += 1
			log("the game gave no surface for the phone's screen (" .. tostring(id) .. ")")
			return
		end
		rt.id = id
	end
	if rt.ent ~= phone.ent then
		local ok, was = pcall(N, "HUD::_GET_ENTITY_RENDER_TARGET_ID", "h,i32->i32", phone.ent, 0)
		rt.was = (ok and type(was) == "number" and was ~= rt.id) and was or -1
		rt_put(phone.ent, rt.id)
		rt.ent, rt.gen, rt.sent = phone.ent, -1, clock
		table.clear(rt.painted)
		if CONFIG.debug then
			log("the app is on the phone's screen (surface " .. rt.id .. ", the phone's own was " .. rt.was
				.. "); the helper plugin draws it. A blank screen means it is not loaded (contractor-pay.log says which helper is used)")
		end
	end
	-- The plugin stops listening after 20 s without a word: the bottom strip again now and then.
	if clock - (rt.sent or clock) > 8 and rt.at > #rt.queue and not rt.live then
		rt.painted[#bands] = nil
		rt.gen = -1
	end
	if rt.wait > 0 then
		rt.wait -= 1
		return
	end
	local q = rt.queue
	if rt.at <= #q then
		-- Twelve lines a tick (the log takes sixteen). A list is drawn from its "E" on.
		for _ = 1, 12 do
			local s = q[rt.at]
			if s == nil then
				break
			end
			rt.at += 1
			gfx(s)
			if s == "E" then
				rt.wait, rt.live, rt.sent = 2, true, clock
				break
			end
		end
	elseif rt.live then
		gfx("X")
		rt.live = false
	elseif gen ~= rt.gen or tick % 900 == 0 then
		if tick % 900 == 0 then
			table.clear(rt.painted)   -- now and then all of it again, should a list have been lost
		end
		rt.gen = gen
		table.clear(q)
		rt.at = 1
		local all = {}
		for i, bd in bands do
			local items = band_items(bd)
			local sig = table.concat(items, "\n")
			if rt.painted[i] ~= sig then
				rt.painted[i] = sig
				table.move(items, 1, #items, #all + 1, all)
			end
		end
		for i = #bands + 1, #rt.painted do
			rt.painted[i] = nil
		end
		if #all > 0 then
			real_queue(all)
		end
	end
end

-- ---- For the main script ----------------------------------------------------------------------
function M.compose(S)
	take(S)
	compose()
end
function M.step(S)
	take(S)
	real_step()
end
M.stop = real_end
-- The words on the display, in order (for the offline tests).
function M.words()
	local t = {}
	for _, b in bands do
		for _, o in b.ops do
			if o[1] == 3 then
				table.insert(t, o[4])
			end
		end
	end
	return table.concat(t, " | ")
end
function M.status(S)
	take(S)
	return job_status() .. job_minutes() .. tostring(job.dline)
end

return M
