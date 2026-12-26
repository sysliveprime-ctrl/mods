-- The Contractor app's MORE pages (for contractor.luau and lib\contractor_screen.luau): MORE, the
-- last row of the first list, and what it holds: CONTROLS (lib\contractor_keys.luau), HOW TO PLAY
-- and ABOUT. After editing, save contractor.luau too so it reloads with this file.
local M = {}
local KEYS = nil

M.VERSION = "2.0 BETA 5"
M.pages = { more = true, controls = true, guide = true, about = true }
M.opts = { disguise_tip = true }   -- the switches on MORE, kept between games (vise.storage "options")

-- MORE's rows: { words, page, icon, what the row is }. A page of "opt:<name>" is a switch on MORE
-- itself: picking it turns M.opts[name] on or off (M.opt), its words get ": ON" or ": OFF".
M.ITEMS = {
	{ "УПРАВЛЕНИЕ", "controls", "controls", "КАЖДАЯ КЛАВИША И КНОПКА МОДА, НАСТРОЕННЫЕ ПОД ТЕБЯ И СОХРАНЯЕМЫЕ ДЛЯ СЛЕДУЮЩЕЙ ИГРЫ." },
	{ "СОВЕТ ПО МАСКЕ", "opt:disguise_tip", "controls", "ЗАМЕТКА, НАЗЫВАЮЩАЯ КЛАВИШУ ДЛЯ СНИМАНИЯ ОДЕЖДЫ, КОГДА ТЫ СТОИШЬ НАД ТЕЛОМ. ВЫКЛ: БЕЗ ЗАМЕТКИ; КЛАВИША ВСЁ РАБОТАЕТ. СОХРАНЯЕТСЯ ДЛЯ СЛЕДУЮЩЕЙ ИГРЫ." },
	{ "КАК ИГРАТЬ", "guide", "record", "РАБОТА, МАСКИРОВКИ И ОПЛАТА, КОРОТКО." },
	{ "О МОДЕ", "about", "about", "КТО СДЕЛАЛ ЭТО, ВЕРСИЯ И КУДА СКАЗАТЬ, ЧТО НЕ ТАК." },
}

-- What the switches are, told to contractor_cover.luau (it keeps its own copy for the next load).
local function tell()
	pcall(vise.events.emit, "contractor_options", { disguise_tip = M.opts.disguise_tip })
end
function M.init(keys)
	KEYS = keys
	local ok, kept = pcall(vise.storage.get, "options")
	if ok and type(kept) == "table" and kept.disguise_tip == false then
		M.opts.disguise_tip = false
	end
	pcall(vise.events.on, "contractor_options_ask", function()
		tell()
	end)
	tell()
end

-- A switch picked on MORE (its act "opt:<name>"): turned over, kept, told. False for any other act.
function M.opt(act)
	local name = string.match(tostring(act), "^opt:(.+)$")
	if name == nil then
		return false
	end
	M.opts[name] = M.opts[name] == false
	pcall(vise.storage.set, "options", { disguise_tip = M.opts.disguise_tip })
	tell()
	vise.log("contractor: options: " .. name .. (M.opts[name] and " on" or " off"))
	return true
end

-- One of the story's named characters (lib\contractor_story.luau): never a contract's mark.
local ok_story, STORY = pcall(require, "contractor_story")
if not ok_story or type(STORY) ~= "table" then
	STORY = nil
end
function M.story(h)
	return STORY ~= nil and STORY.name(h) ~= nil
end

-- The game's list for a page: its rows and what each does ("go:<page>", "home", "ctl").
function M.rows(page)
	if page == "controls" then
		return KEYS.rows()
	elseif page == "more" then
		local rows, acts = {}, {}
		for i, it in M.ITEMS do
			rows[i], acts[i] = M.words(it), string.find(it[2], "^opt:") and it[2] or ("go:" .. it[2])
		end
		table.insert(rows, "BACK")
		table.insert(acts, "home")
		return rows, acts
	end
	return { "BACK" }, { "go:more" }
end

-- A row's words, with a switch's ON or OFF.
function M.words(it)
	local name = string.match(it[2], "^opt:(.+)$")
	if name == nil then
		return it[1]
	end
	return it[1] .. ": " .. (M.opts[name] == false and "OFF" or "ON")
end

-- The row of MORE a page is on (to come back to it), nil for MORE itself.
function M.from(page)
	for i, it in M.ITEMS do
		if it[2] == page then
			return i
		end
	end
	return nil
end

local function key(a, b)
	local n = KEYS and (KEYS.name(KEYS.get(a)) or (b and KEYS.name(KEYS.get(b))))
	return n or "ITS KEY"
end

-- HOW TO PLAY: its paragraphs, with the keys as they are set now.
function M.guide()
	return {
		"1. ДОСТАНЬ ТЕЛЕФОН И ОТКРОЙ ПРИЛОЖЕНИЕ (" .. key("open_pad", "open_key") .. ", ИЛИ ЕГО ПЛИТКУ).",
		"2. ВЫБЕРИ ДОСЬЕ И ПРИМИ. РАЙОН НА КАРТЕ; НАЙТИ ЦЕЛЬ СКАЖЕТ ГДЕ ЦЕЛЬ.",
		"3. СДЕЛАЙ ЧТО ПРОСИТ ДОСЬЕ, ПОTEM УЙДИ ОТ ТЕЛА И ПОЛИЦИИ ЧТОБЫ ЗАПЛАТИЛИ.",
		"4. УЛОЖИ КОГО-ТО СВОЕГО ПОЛА И ДЕРЖИ " .. key("dis_pad", "dis_key")
			.. " НАД НИМ: ЕГО ОДЕЖДА, И ПОЛИЦИЯ ЗАБЫЕТ ТВОЁ ОПИСАНИЕ.",
		"5. ЧИСТАЯ РАБОТА ПЛАТИТ БОЛЬШЕ. ЗАКРЫВАЙ ДОСЬЕ ЧТОБЫ ОТКРЫВАТЬ НОВЫЕ И РАСТИ В ЗВАНИИ.",
	}
end

-- ABOUT: { label, value } lines.
function M.about()
	return {
		{ "ВЕРСИЯ", M.VERSION },
		{ "АВТОР", "ZAZATSAR" },
		{ "ЛИЦЕНЗИЯ", "ОТКРЫТЫЙ КОД, GPL-3.0" },
		{ "НУЖНО", "VODKA И VISE" },
	}
end
M.SITE = "GITHUB.COM/ZAZATSAR/THE-CONTRACTOR"

return M
