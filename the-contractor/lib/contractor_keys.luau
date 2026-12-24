-- Клавиши и кнопки The Contractor (для contractor.luau и contractor_cover.luau): их названия,
-- чтение их, и страница ПРИЛОЖЕНИЯ «УПРАВЛЕНИЕ», где они назначены в игре и хранятся для
-- следующей. После правки сохрани и contractor.luau, и contractor_cover.luau, чтобы они перезагрузились.
--
-- Привязка — до двух кодов клавиш Windows, нажимаемых вместе, хранится как шестнадцатеричные коды:
-- «C7», «D1+D2» или «» если нет. Геймпад читается через плагин-помощник, который отвечает кодами
-- клавиш геймпада Windows (0xC3 A и до 0xD2 нажатый правый стик); клавиатура и мышь через Windows.
-- Спрашивают только клавиши, названные ниже: помощник берёт некоторые неиспользуемые коды клавиш
-- как свои собственные запросы (0xBA, 0xDA и 0xDB удерживают управление игры, например), так что
-- клавишу, которую список не называет, назначить нельзя.
local M = {}

local NAMES = {
	[0x02] = "ПРАВАЯ МЫШЬ", [0x04] = "СРЕДНЯЯ МЫШЬ", [0x05] = "МЫШЬ 4", [0x06] = "МЫШЬ 5",
	[0x09] = "TAB", [0x0D] = "ENTER", [0x10] = "SHIFT", [0x11] = "CTRL", [0x12] = "ALT", [0x14] = "CAPS LOCK",
	[0x20] = "ПРОБЕЛ", [0x21] = "СТР ВВЕРХ", [0x22] = "СТР ВНИЗ", [0x23] = "END", [0x24] = "HOME",
	[0x25] = "ВЛЕВО", [0x26] = "ВВЕРХ", [0x27] = "ВПРАВО", [0x28] = "ВНИЗ", [0x2D] = "INSERT", [0x2E] = "DELETE",
	[0x6A] = "NUM *", [0x6B] = "NUM +", [0x6D] = "NUM -", [0x6E] = "NUM .", [0x6F] = "NUM /",
	[0xBB] = "=", [0xBC] = ",", [0xBD] = "-", [0xBE] = ".", [0xBF] = "/", [0xC0] = "`", [0xDD] = "]", [0xDE] = "'",
	-- Геймпад, по именам Xbox (LS и RS: стик, нажатый внутрь, L3 и R3 на геймпаде PlayStation).
	[0xC3] = "A", [0xC4] = "B", [0xC5] = "X", [0xC6] = "Y", [0xC7] = "RB", [0xC8] = "LB", [0xC9] = "LT", [0xCA] = "RT",
	[0xCB] = "КРЕСТ ВВЕРХ", [0xCC] = "КРЕСТ ВНИЗ", [0xCD] = "КРЕСТ ВЛЕВО", [0xCE] = "КРЕСТ ВПРАВО",
	[0xCF] = "MENU", [0xD0] = "VIEW", [0xD1] = "LS", [0xD2] = "RS",
}
for c = 0x30, 0x39 do
	NAMES[c] = string.char(c)
end
for c = 0x41, 0x5A do
	NAMES[c] = string.char(c)
end
for c = 0x60, 0x69 do
	NAMES[c] = "NUM " .. (c - 0x60)
end
for c = 0x70, 0x7B do
	NAMES[c] = "F" .. (c - 0x6F)
end
local BACKSPACE = 0x08     -- пока клавиша назначается: сброс

local function is_pad(c)
	return c >= 0xC3 and c <= 0xD2
end
local PAD_SCAN, KEY_SCAN = {}, {}
for c = 1, 255 do
	if NAMES[c] ~= nil then
		table.insert(is_pad(c) and PAD_SCAN or KEY_SCAN, c)
	end
end

-- «D1+D2» -> { 0xD1, 0xD2 }; всё, что не названная клавиша, отбрасывается.
function M.parse(s)
	local list = {}
	if type(s) == "number" then
		s = string.format("%X", s)
	end
	if type(s) == "table" then
		for _, c in s do
			if type(c) == "number" and NAMES[c] ~= nil and #list < 2 then
				list[#list + 1] = c
			end
		end
		return list
	end
	for h in string.gmatch(type(s) == "string" and s or "", "%x+") do
		local c = tonumber(h, 16)
		if c ~= nil and NAMES[c] ~= nil and #list < 2 then
			list[#list + 1] = c
		end
	end
	return list
end
function M.str(list)
	local t = {}
	for i, c in list do
		t[i] = string.format("%02X", c)
	end
	return table.concat(t, "+")
end
-- { 0xD1, 0xD2 } -> «LS + RS»; nil если нет.
function M.name(list)
	if type(list) ~= "table" or #list == 0 then
		return nil
	end
	local t = {}
	for i, c in list do
		t[i] = NAMES[c] or string.format("KEY %02X", c)
	end
	return table.concat(t, " + ")
end
local function key_down(c)
	local ok, d = pcall(vise.input.is_key_down, c)
	return ok and d == true
end
-- Все клавиши привязки нажаты (ничего не назначено: false).
function M.held(list)
	if type(list) ~= "table" or #list == 0 then
		return false
	end
	for _, c in list do
		if not key_down(c) then
			return false
		end
	end
	return true
end

-- ---- Привязки (ими владеет contractor.luau) --------------------------------------------------
-- В порядке страницы «УПРАВЛЕНИЕ». `pad`: назначается кнопками геймпада, иначе клавишами.
local SLOTS = {
	{ id = "open_pad", act = "ОТКРЫТЬ ПРИЛОЖЕНИЕ", pad = true,
		what = "ОТКРЫВАЕТ И ЗАКРЫВАЕТ ПРИЛОЖЕНИЕ, КОГДА ТЕЛЕФОН ДОСТАН. ПОДСКАЗКА ТЕЛЕФОНА ПОКАЗЫВАЕТ ЭТО, КОГДА ЭТО RB, X, Y ИЛИ КРЕСТОВИНА." },
	{ id = "open_key", act = "ОТКРЫТЬ ПРИЛОЖЕНИЕ", what = "ТО ЖЕ НА КЛАВИАТУРЕ ИЛИ МЫШИ. VODKA САМА ПРЕВРАЩАЕТ Q И МЫШЬ 5 В RB." },
	{ id = "open_key2", act = "ОТКРЫТЬ ПРИЛОЖЕНИЕ", n = 2, what = "ВТОРАЯ КЛАВИША ДЛЯ ЭТОГО." },
	{ id = "anywhere", act = "БЕЗ ТЕЛЕФОНА", what = "ОТКРЫВАЕТ ПРИЛОЖЕНИЕ БЕЗ ТЕЛЕФОНА, ТОЛЬКО КОГДА ИГРА НЕ МОЖЕТ СКАЗАТЬ, ДОСТАН ЛИ ТЕЛЕФОН." },
	{ id = "aim_pad", act = "НАВЕСТИ ИМЯ", pad = true, what = "УДЕРЖИВАЙ, КОГДА НАВЕДЁШЬСЯ НА ЦЕЛЬ, ЧТОБЫ УВИДЕТЬ ИМЯ." },
	{ id = "aim_key", act = "НАВЕСТИ ИМЯ", what = "ТО ЖЕ НА КЛАВИАТУРЕ ИЛИ МЫШИ." },
	{ id = "dis_pad", act = "СНЯТЬ ОДЕЖДУ", pad = true,
		what = "УДЕРЖИВАЙ НАД ТЕЛОМ, ЧТОБЫ ВЗЯТЬ ИХ ОДЕЖДУ. УДЕРЖИВАЙ, КОГДА РЯДОМ НИКОГО НЕТ, ЧТОБЫ ВЕРНУТЬ СВОЮ ОДЕЖДУ." },
	{ id = "dis_key", act = "СНЯТЬ ОДЕЖДУ", what = "ТО ЖЕ НА КЛАВИАТУРЕ." },
	{ id = "tap_pad", act = "СНЯТЬ ОДЕЖДУ", pad = true,
		what = "ОДНО НАЖАТИЕ НАД ТЕЛОМ БЕРЁТ ИХ ОДЕЖДУ. ПЛАВАЮЩАЯ ПОДСКАЗКА ИГРЫ МОЖЕТ ПОКАЗАТЬ ТОЛЬКО Y: НА ЛЮБОЙ ДРУГОЙ КНОПКЕ СОВЕТ НАЗОВАЛ БЫ ЕЁ." },
	{ id = "tap_key", act = "СНЯТЬ ОДЕЖДУ", what = "ТО ЖЕ НА КЛАВИАТУРЕ. НИЧЕГО ПРИ УСТАНОВКЕ МОДА." },
}
local BY_ID = {}
for i, s in SLOTS do
	BY_ID[s.id] = s
	s.row = i
	s.label = s.act .. " / " .. (s.pad and "ГЕЙМПАД" or ("КЛАВИША" .. (s.n and (" " .. s.n) or "")))
end
local RESET_ROW, BACK_ROW = #SLOTS + 1, #SLOTS + 2

local DEF = { dis_pad = { 0xD1, 0xD2 }, dis_key = { 0x42 }, tap_pad = { 0xC6 }, tap_key = {} }   -- as contractor_cover.luau comes
local COVER = { "dis_key", "dis_pad", "tap_key", "tap_pad" }   -- what contractor_cover.luau reads
local saved = {}        -- id -> list: what was set on the CONTROLS page
local hit, was = {}, {}
local cap = nil         -- the binding being set: { slot, t, armed, got, held }
local note = nil       -- { words, on a key another uses, the row they are about }
local send = false      -- contractor_cover.luau is to be told
local log = function(_) end
local MINE = { "open_pad", "open_key", "open_key2", "anywhere", "aim_pad", "aim_key" }

function M.get(id)
	return saved[id] or DEF[id] or {}
end
local function same(a, b)
	if #a ~= #b or #a == 0 then
		return false
	end
	for _, c in a do
		if not table.find(b, c) then
			return false
		end
	end
	return true
end
-- Другие привязки на тех же клавишах.
local function clash(s)
	local mine, other = M.get(s.id), nil
	for _, o in SLOTS do
		if o ~= s and o.pad == s.pad and same(mine, M.get(o.id)) then
			other = o.label
		end
	end
	return other
end

local function store()
	local t = {}
	for id, list in saved do
		t[id] = M.str(list)
	end
	pcall(vise.storage.set, "keys", t)
	send = true
end

-- contractor.luau: значения по умолчанию из своего CONFIG, потом то, что было назначено в прошлой игре.
function M.owner(CONFIG, logf)
	log = logf or log
	DEF.open_pad = M.parse({ CONFIG.pad_open })
	local ko = type(CONFIG.keys_open) == "table" and CONFIG.keys_open or {}
	DEF.open_key, DEF.open_key2 = M.parse({ ko[1] }), M.parse({ ko[2] })
	DEF.anywhere = M.parse({ CONFIG.key_anywhere })
	DEF.aim_pad, DEF.aim_key = {}, {}
	for _, c in type(CONFIG.aim_keys) == "table" and CONFIG.aim_keys or {} do
		local id = (type(c) == "number" and is_pad(c)) and "aim_pad" or "aim_key"
		if #DEF[id] == 0 then
			DEF[id] = M.parse({ c })
		end
	end
	local ok, kept = pcall(vise.storage.get, "keys")
	if ok and type(kept) == "table" then
		for id, s in kept do
			if BY_ID[id] ~= nil and type(s) == "string" then
				saved[id] = M.parse(s)
			end
		end
	end
	-- contractor_cover.luau говорит, что есть в его CONFIG, и получает, что здесь было назначено.
	pcall(vise.events.on, "contractor_keys_ask", function(t)
		if type(t) == "table" then
			for _, id in COVER do
				if t[id] ~= nil then
					DEF[id] = M.parse(t[id])
				end
			end
		end
		send = true
	end)
	send = true
end

-- Каждый тик, прежде чем что-то читает клавишу: какие привязки нажаты на этом тике, и та, что
-- назначается. Возвращает «set», когда привязка изменилась или назначение закончилось, true когда
-- изменился только текст страницы, иначе nil.
function M.step(dt)
	if send then
		send = false
		local t = {}
		for _, id in COVER do
			t[id] = saved[id] and M.str(saved[id])
		end
		pcall(vise.events.emit, "contractor_keys", t)
	end
	for _, id in MINE do
		local now = M.held(M.get(id))
		hit[id] = now and not was[id]
		was[id] = now
	end
	if cap == nil then
		return nil
	end
	cap.t += dt
	local now = {}
	for _, c in cap.slot.pad and PAD_SCAN or KEY_SCAN do
		if key_down(c) then
			now[#now + 1] = c
		end
	end
	local clear = key_down(BACKSPACE)
	local s = cap.slot
	if not cap.armed then
		-- То, что выбрало строку (A, Enter), сначала отпускается.
		if #now == 0 and not clear and cap.t > 0.25 then
			cap.armed, cap.t = true, 0
		elseif cap.t > 10 then
			note, cap = { "NOTHING CHANGED.", false, s.row }, nil
			return "set"
		end
		return nil
	end
	local result = nil
	if clear then
		saved[s.id] = {}
		result = s.label .. " ТЕПЕРЬ БЕЗ НАЗНАЧЕНИЯ."
	else
		for _, c in now do
			if #cap.got < 2 and not table.find(cap.got, c) then
				table.insert(cap.got, c)
			end
		end
		if #cap.got > 0 and #now > 0 then
			cap.held += dt
		end
		if #cap.got > 0 and (#now == 0 or cap.held > 2.5) then
			saved[s.id] = cap.got
			result = s.label .. " ТЕПЕРЬ " .. M.name(cap.got) .. "."
		elseif #cap.got == 0 and cap.t > 10 then
			note, cap = { "НИЧЕГО НЕ ИЗМЕНИЛОСЬ.", false, s.row }, nil
			return "set"
		end
	end
	if result == nil then
		local shown = M.name(cap.got)
		if shown ~= cap.shown then
			cap.shown = shown
			return true
		end
		return nil
	end
	local other = clash(s)
	note = { result .. (other and (" " .. other .. " ТОЖЕ НА НЕЙ.") or " СОХРАНЕНО."), other ~= nil, s.row }
	log("controls: " .. s.id .. " = " .. (M.name(M.get(s.id)) or "none"))
	cap = nil
	store()
	return "set"
end

function M.hit(id)
	return hit[id] == true
end
function M.down(id)
	return M.held(M.get(id))
end
function M.busy()
	return cap ~= nil
end
function M.cancel()
	cap = nil
end

-- Управление игры, которое показывает подсказка приложения на телефоне: кнопка открытия, если у игры есть своя.
local CONTROL = { [0xC7] = "input_frontend_rb", [0xC5] = "input_frontend_x", [0xC6] = "input_frontend_y",
	[0xCB] = "input_frontend_up", [0xCC] = "input_frontend_down", [0xCD] = "input_frontend_left",
	[0xCE] = "input_frontend_right" }
function M.control(default)
	local list = M.get("open_pad")
	if #list ~= 1 then
		return nil
	end
	if same(list, DEF.open_pad) then
		return default
	end
	return CONTROL[list[1]]
end

-- ---- Страница «УПРАВЛЕНИЕ» --------------------------------------------------------------------
-- Список игры: строка на привязку, СБРОСИТЬ ВСЁ, НАЗАД.
function M.rows()
	local rows, acts = {}, {}
	for i, s in SLOTS do
		rows[i] = s.label .. ": " .. ((cap and cap.slot == s) and "..." or (M.name(M.get(s.id)) or "НЕТ"))
		acts[i] = "ctl"
	end
	rows[RESET_ROW], acts[RESET_ROW] = "СБРОСИТЬ ВСЁ", "ctl"
	rows[BACK_ROW], acts[BACK_ROW] = "НАЗАД", "go:more"
	return rows, acts
end

-- Строка выбрана: назначить эту привязку или вернуть все обратно.
function M.pick(row)
	local s = SLOTS[row]
	if s ~= nil then
		cap, note = { slot = s, t = 0, armed = false, got = {}, held = 0 }, nil
	elseif row == RESET_ROW then
		saved, cap = {}, nil
		note = { "ВСЕ КЛАВИШИ И КНОПКИ КАК ПРИ УСТАНОВКЕ МОДА.", false, RESET_ROW }
		log("управление: значения по умолчанию")
		store()
	end
end

-- Для экрана телефона: строки (название, значение, на клавише которой её использует другой), текст под ними.
function M.view(sel)
	local rows = {}
	for i, s in SLOTS do
		local busy = cap ~= nil and cap.slot == s
		rows[i] = { s.label, busy and (cap.shown or "...") or (M.name(M.get(s.id)) or "НЕТ"), not busy and clash(s) ~= nil }
	end
	rows[RESET_ROW] = { "СБРОСИТЬ ВСЁ", "" }
	rows[BACK_ROW] = { "НАЗАД", "" }
	local v = { rows = rows, warn = false }
	if cap ~= nil then
		v.cap = cap.shown or (cap.armed and "ЖМИ СЕЙЧАС" or "ОТПУСТИ...")
		v.note = (cap.slot.pad and "НАЖМИ НУЖНУЮ КНОПКУ НА ГЕЙМПАДЕ" or "НАЖМИ НУЖНУЮ КЛАВИШУ")
			.. ", ИЛИ ДВЕ ВМЕСТЕ, ПОТОМ ОТПУСТИ. BACKSPACE: БЕЗ НАЗНАЧЕНИЯ. 10 СЕКУНД НИЧЕГО: БЕЗ ИЗМЕНЕНИЙ."
	elseif note ~= nil and note[3] == sel then
		v.note, v.warn = note[1], note[2]
	else
		local s = SLOTS[sel or 0]
		v.note = s and s.what or (sel == RESET_ROW and "СТАВИТ ВСЕ КЛАВИШИ И КНОПКИ КАК ПРИ УСТАНОВКЕ МОДА." or "НАЗАД В МЕНЮ.")
		if s ~= nil and clash(s) ~= nil then
			v.note, v.warn = clash(s) .. " НА ТОЙ ЖЕ КЛАВИШЕ.", true
		end
	end
	return v
end
-- Сводка для главной страницы: строки { что, клавиши }.
function M.summary()
	local function both(a, b, c)
		local t = {}
		for _, id in { a, b, c } do
			local n = id and M.name(M.get(id))
			if n ~= nil then
				t[#t + 1] = n
			end
		end
		return #t > 0 and table.concat(t, " / ") or "НЕТ"
	end
	return {
		{ "ОТКРЫТЬ ПРИЛОЖЕНИЕ", both("open_pad", "open_key", "open_key2") },
		{ "БЕЗ ТЕЛЕФОНА", both("anywhere") },
		{ "НАВЕСТИ ИМЯ", both("aim_pad", "aim_key") },
		{ "СНЯТЬ ОДЕЖДУ", both("dis_pad", "dis_key") },
		{ "НАЖАТЬ", both("tap_pad", "tap_key") },
	}
end

M.ROWS = BACK_ROW
return M
