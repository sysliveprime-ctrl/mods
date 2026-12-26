-- Contractor: hit contracts as an app on the game's phone (VISE Luau script, GTA VI 1.0.2.1; for VODKA).
-- Phone out, then RB / R1 (Q or mouse button 5). How it plays: contractor.readme.txt, beside this
-- file. Its parts are in lib\: contractor_screen (pages), _font, _files, _snipe, _crew (who it makes),
-- _rank. Needs plugins\contractor-helper.dll (the screen, the
-- pad, the satnav path, the pay). The game call for random cars is never used: it faulted.
-- Edit CONFIG below and save: the file reloads while the game runs (close the app first).

local CONFIG = {
	enabled = true,
	app_name = "КОНТРАКТОР",      -- on the prompt and at the top of the app
	pad_open = 0xC7,              -- the controller's button, as the plugin reads it: RB / R1
	keys_open = { 0x51, 0x06 },   -- Windows key codes: Q and mouse button 5, VODKA's keys for RB
	key_anywhere = 0x71,          -- F2: opens it without the phone, but only when the game
	game_prompt = false,          -- the app's name among the game's own phone prompts (off по просьбе Сергея 26.12.2026: плашка не нужна)
	tile = true,                  -- the app's own tile on the phone's home screen (VISE 0.5.0)
	tile_icon = "lib/contractor_icon.png",   -- its picture, under scripts\
	prompt_control = "input_frontend_rb",   -- the button that prompt shows
	drive_list = true,            -- in a vehicle the list is the mod's own, so you can still drive
	list_pin = true,              -- the game's list sits beside the phone (on foot only);
	list_dx = 0.10,               -- how far right of the phone's middle, in metres,
	list_dz = 0.0115,             -- and how far up
	replay_pay = 0.4,             -- what a closed file pays when taken again (1 = in full)
	acquire_range = 70,           -- metres from the spot at which the mark is picked
	target_min = 12,              -- the mark is at least this far from you when picked
	target_max = 95,              -- and at most about this far
	escape_range = 150,           -- metres to put between you and the body
	grab_range = 15,              -- take contracts: aimed at from this close, the mark gives up
	meet_far = { 450, 900 },      -- and the meet is this far from where they did
	keep_target = true,           -- ask the game not to clear the mark away
	route = true,                 -- a path on the satnav to the area, from the helper plugin, as the
	route_slot = 3,               -- the plugin's route number (the Drug Dealer mod uses 1 and 2)
	pay_with_helper = true,       -- ask the helper plugin for the money
	pay_to_buckme = true,         -- into Buckme (needs plugins\contractor-pay.asi); else cash
	buckme_slot = 0x81CC2559,     -- the game's slot for the Buckme stack
	cash_cut = 0,                 -- this share of a Buckme payout comes in cash instead (0.1 =
	texts = "tip",                -- the Contractor's messages: "tip", the game's help box (top
	aim_keys = { 0xC9, 0x02 },    -- held while aiming at the mark, their name is shown: LT /
	name_range = 40,              -- metres within which it is
	marker_up = 1.0,              -- metres the mark's marker floats above their middle
	marker_icon = nil,            -- a blip picture's name for it (as "blip_ambient_cash");
	hud = true,                   -- a small tracker on screen while a contract runs (needs
	hud_x = 40,
	hud_y = 220,
	debug = true,                 -- say in vise.log how the mark was looked for
	spawn = true,                 -- false: always out of the crowd, nobody guards them
	women_guards = true,          -- when Lucia plays, a woman among the bodyguards (one whose
	run_speed = 4.5,              -- metres a second on foot the detail calls running
	spawn_cars = true,            -- cars too (the meet's car, the getaway car, a mark's own
	setup_range = 170,            -- metres from the area at which the mark and detail arrive
	getaway_heat = 4,             -- a file with this much heat or more leaves you a car
}
local CONTRACTS = require("contractor_files")
local CREW = require("contractor_crew")
local RANK = require("contractor_rank")
local YACHT = require("contractor_yacht")
local KEYS = require("contractor_keys")
local MORE = require("contractor_more")
MORE.init(KEYS)
KEYS.owner(CONFIG, function(t) vise.log("contractor: " .. t) end)
local MAIN = 10
local JOB = { quiet = "УБИТЬ, НЕЗАМЕТНО", take = "ПРИВЕСТИ ЖИВЫМ", snipe = "ДАЛЬНИЙ ВЫСТРЕЛ", driveby = "ИЗ МАШИНЫ", yacht = "В МОРЕ" }
local STEP = { load = "ПОГРУЗИ ИХ", drive = "К ВСТРЕЧЕ", drop = "ПЕРЕДАЧА" }
local FINDERS = { "closest" }
local FIRST = { "Дарио", "Винс", "Тедди", "Ретт", "Бун", "Юсеф", "Энцо", "Маркус", "Клей" }
local FIRST_F = { "Марисоль", "Одалис", "Камила", "Лорна", "Делия", "Инес", "Рената" }
local LAST = { "Квилл", "Вега", "Марлоу", "Очоа", "Прутт", "Сальседо", "Крейнд", "Делакруа", "Уитлок",
	"Батиста", "Моро", "Странд", "Ибарра", "Кэлловей", "Рейес", "Данмор" }
local COMPASS = { "север", "северо-восток", "восток", "юго-восток", "юг", "юго-запад", "запад", "северо-запад" }
local TAG = "contractor: "
local STYLE = 0x9A7FB0BF
local COLOR_YELLOW = 0x0490DEB3
local COLOR_RED = 0x333FC632
local CASH = 0x7c407083
local WALLET, BANK, STASH = 0x96F2DE61, 0x545AA73A, 0xA1768710
local PLACES = { [WALLET] = "наличные", [BANK] = "Buckme", [STASH] = "твой тайник" }
local QUANTITY = "INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_WITH_ITEMID"
if not vise.native.available() then
	vise.log(TAG .. "natives unavailable; mod idle")
	return
end
local ListMenu
do
	local ok, lib = pcall(require, "list_menu_helpers")
	if not ok or type(lib) ~= "table" then
		vise.log(TAG .. "scripts\\lib\\list_menu_helpers.luau is missing (it comes with VISE 0.3.2); mod idle")
		return
	end
	ListMenu = lib
	local ok2, car = pcall(require, "contractor_carlist")
	if ok2 and type(car) == "table" then
		ListMenu = car.wrap(lib)
	end
end
local N = vise.native.call
local overlay = false
do
	local ok, on = pcall(vise.ui.available)
	overlay = ok and on == true
end
local save = { done = 0, hits = 0, earned = 0, owed = 0, streak = 0, failed = 0, ops = 0, sa = 0 }
local last = nil
local clock = 0
local tick = 0
local slow_at = 0
local seeded = false
local player = nil
local px, py, pz = 0, 0, 0
local have_pos = false
local phase = "idle"            -- idle | travel | hunt | escape
local job = nil
local paying = nil
local pay_at = nil
local hud_title, hud_1, hud_2 = nil, "", ""
local app = nil
local open_ok_at = 0
local dirty = true
local drug_open = false
local draw_failed = false
local phone = { out = false, state = -2, fails = 0, said = 0, veh = false, ent = nil, tries = 0 }
local function log(text)
	vise.log(string.sub(TAG .. text, 1, 250))
end
local function yes(value)
	return value == true or (type(value) == "number" and value ~= 0)
end
local function money(n)
	local out = tostring(math.floor(n + 0.5))
	while true do
		local changed
		out, changed = string.gsub(out, "^(%d+)(%d%d%d)", "%1,%2")
		if changed == 0 then
			break
		end
	end
	return "$" .. out
end
local function cstr(text)
	text = string.sub(string.gsub(text, "%c", " "), 1, 250)
	local b = buffer.create(#text + 1)
	buffer.writestring(b, 0, text)
	return b
end
local G = type(vise.gameui) == "table" and vise.gameui or nil
local tips, tip_id, tip_at, tip_told = {}, nil, -100, false
local function notice(kind, title, body, secs)
	if G == nil then
		return nil
	end
	local ok, id = pcall(G.notice, kind, title, string.sub(body, 1, 250), nil, secs)
	return (ok and type(id) == "number") and id or nil
end
local function tell(body, secs)
	log(body)
	if #tips == 4 then
		table.remove(tips, 1)
	end
	table.insert(tips, { body, secs or 7 })
end
local function sms(body, secs)
	if CONFIG.texts ~= "card" or notice("card", CONFIG.app_name, body, secs or 10) == nil then
		tell(CONFIG.app_name .. ": " .. body, secs)
	else
		log("text: " .. body)
	end
end
local function tip_step()
	if #tips == 0 or clock < tip_at + 3.5 then
		return
	end
	local t = table.remove(tips, 1)
	if tip_id ~= nil then
		pcall(G.cancel, tip_id)
	end
	tip_id, tip_at = notice("tip", "", t[1], t[2]), clock
	if tip_id == nil and not tip_told then
		tip_told = true
		log("the game's help box did not answer (VISE's game UI bridge): messages are in this log only")
	end
end
local function hex(handle)
	return string.format("%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x%02x", string.byte(handle, 1, 16))
end
local function compass(dx, dy)
	return COMPASS[math.floor(math.atan2(dx, dy) / (math.pi / 4) + 0.5) % 8 + 1]
end
local function flat(x, y)
	local dx, dy = x - px, y - py
	return math.sqrt(dx * dx + dy * dy)
end
local function mmss(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d", seconds // 60, seconds % 60)
end
local function number3(x, y, z)
	return type(x) == "number" and type(y) == "number" and type(z) == "number" and x == x and y == y and z == z
end
local function clean(text, n)
	-- поддержка кириллицы: заменяем только символы вне ASCII 32-126 и вне кириллицы (0xD0-0xD1 + 0x80-0xBF)
	text = string.upper(string.gsub(tostring(text), "[^\32-\126\208-\209\128-\191]", "?"))
	if n ~= nil and #text > n then
		-- обрезать по символам, не разрывая UTF-8:
		local i = 0
		while i < n do
			i += 1
			local b = string.byte(text, i)
			if b ~= nil and b >= 0xD0 and b <= 0xD1 and i < #text then
				i += 1 -- кириллица: 2 байта
			elseif b ~= nil and b >= 128 then
				-- многобайтовый: досчитать продолжения
				while i < #text and string.byte(text, i + 1) >= 128 and string.byte(text, i + 1) <= 191 do i += 1 end
			end
		end
		text = string.sub(text, 1, i)
	end
	return text
end
local function load_career()
	local ok, kept = pcall(vise.storage.get, "career")
	if ok and type(kept) == "table" then
		for key in save do
			if type(kept[key]) == "number" and kept[key] >= 0 then
				save[key] = math.floor(kept[key])
			end
		end
		if kept.hits == nil then
			save.hits, save.done = save.done, 0
		end
	end
	save.done = math.min(save.done, MAIN)
end
local function keep_career()
	pcall(vise.storage.set, "career", save)
end
local function load_last()
	local ok, kept = pcall(vise.storage.get, "last")
	if ok and type(kept) == "table" and type(kept.code) == "string" and type(kept.total) == "number"
		and type(kept.index) == "number" and CONTRACTS[kept.index] ~= nil and type(kept.bodies) == "number" then
		last = kept
	end
end
local function spawning()
	return CONFIG.spawn == true and CREW.available()
end
local function closed(i)
	if i <= MAIN then
		return i <= save.done
	end
	return bit32.btest(save.ops, bit32.lshift(1, i - MAIN))
end
local function is_open(i)
	local c = CONTRACTS[i]
	if c.prev then
		return closed(c.prev)
	end
	if i > MAIN then
		return save.done >= c.after
	end
	return i <= save.done + 1
end
local function pay_of(i)
	local c = CONTRACTS[i]
	if closed(i) then
		return math.floor(c.pay * CONFIG.replay_pay / 10 + 0.5) * 10
	end
	return c.pay
end
local function standing()
	local text = string.format("%d из %d досье закрыто, %d попаданий, заработано %s.", save.done, MAIN, save.hits,
		money(save.earned))
	local nxt = save.done < MAIN and CONTRACTS[save.done + 1] or nil
	if nxt ~= nil then
		text ..= " Открыто: " .. nxt.code .. " (" .. money(nxt.pay) .. ")."
	else
		text ..= " Все досье закрыты."
	end
	if save.owed > 0 then
		text ..= " Долг: " .. money(save.owed) .. "."
	end
	return text
end
local function read_player()
	local ok, ped = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not vise.native.handle_valid(ped) then
		player, have_pos = nil, false
		return
	end
	player = ped
	local ok2, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	have_pos = ok2 and number3(x, y, z)
	if have_pos then
		px, py, pz = x, y, z
		if not seeded then
			seeded = true
			local up = 0
			local ok3, stats = pcall(vise.stats)
			if ok3 and type(stats) == "table" and type(stats.uptime_ms) == "number" then
				up = stats.uptime_ms
			end
			math.randomseed(math.floor(math.abs(px * 1000 + py * 3571 + pz * 17) + up) % 2147483647)
		end
	end
end
local function wanted()
	local ok, stars = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", player)
	if ok and type(stars) == "number" then
		return stars
	end
	return 0
end
local function dead(entity)
	local ok, gone = pcall(N, "ENTITY::IS_ENTITY_DEAD", "h->b", entity)
	return ok and yes(gone)
end
local function exists(entity)
	local ok, there = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", entity)
	return ok and yes(there)
end
local function in_car(ped)
	local ok, sits = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
	return ok and yes(sits)
end
local function cash_of(ped)
	local ok, inv = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
	if not ok or type(inv) ~= "number" or inv == -1 or inv == 0 then
		return nil
	end
	local best = nil
	for _, flag in { false, true } do
		local ok2, n = pcall(N, QUANTITY, "i32,u32,b->i32", inv, CASH, flag)
		if ok2 and type(n) == "number" and n >= 0 and (best == nil or n > best) then
			best = n
		end
	end
	return best
end
local function find_spot(near, far)
	for _ = 1, 8 do
		local angle = math.random() * 2 * math.pi
		local d = near + math.random() * (far - near)
		local ok, x, y, z = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3",
			px + math.sin(angle) * d, py + math.cos(angle) * d, pz, 100.0, 3)
		if ok and number3(x, y, z) and not (x == 0 and y == 0) then
			local got = flat(x, y)
			if got >= near * 0.6 and got <= far * 1.4 then
				return x, y, z
			end
		end
	end
	return nil
end
local function blip_off(id)
	if type(id) == "number" and id ~= 0 then
		local b = buffer.create(4)
		buffer.writei32(b, 0, id)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
	end
end
local function blip_colour(id, colour)
	if type(id) == "number" and id ~= 0 then
		pcall(N, "MAP::_BLIP_OVERRIDE_COLOUR", "i32,b,u32->b", id, true, colour)
		return id
	end
	return nil
end
local function blip_at(x, y, z)
	local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", vise.joaat("blip_style_objective"), x, y, z)
	if ok and type(id) == "number" and id ~= 0 then
		return blip_colour(id, COLOR_YELLOW)
	end
	ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", STYLE, x, y, z)
	return blip_colour(ok and id or nil, COLOR_YELLOW)
end
local function blip_on(entity)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", entity, true)
	local id = ok and type(z) == "number" and blip_at(x, y, z + CONFIG.marker_up) or nil
	if id and CONFIG.marker_icon then
		pcall(N, "MAP::SET_BLIP_SPRITE", "i32,u32,b->", id, vise.joaat(CONFIG.marker_icon), true)
	end
	return blip_colour(id, COLOR_RED)
end
local function route_ask(at)
	if CONFIG.route and not YACHT.route(at, CONFIG.route_slot) then
		vise.log("drug_dealer: ROUT " .. CONFIG.route_slot .. " " .. at)
	end
end
local function waypoint(on)
	if job == nil or (not on and not job.way) then
		return
	end
	route_ask(on and string.format("%.2f %.2f %.2f", job.x, job.y, job.z) or "off")
	job.way = on
end
local function usable(h, partner, far)
	if type(h) ~= "string" or #h ~= 16 or not vise.native.handle_valid(h) or h == player or h == partner then
		return false
	end
	if not exists(h) or dead(h) then
		return false
	end
	local ok, is_car = pcall(N, "ENTITY::IS_ENTITY_A_VEHICLE", "h->b", h)
	if ok and yes(is_car) then
		return false
	end
	local ok2, is_ped = pcall(N, "ENTITY::IS_ENTITY_A_PED", "h->b", h)
	if ok2 and not yes(is_ped) then
		return false
	end
	local ok3, human = pcall(N, "PED::IS_PED_HUMAN", "h->b", h)
	if ok3 and not yes(human) then
		return false
	end
	local ok4, mission = pcall(N, "ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h)
	if (ok4 and yes(mission)) or MORE.story(h) then
		return false
	end
	local ok5, x, y = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if not ok5 or type(x) ~= "number" or type(y) ~= "number" then
		return false
	end
	local d = flat(x, y)
	return d >= CONFIG.target_min and d <= far
end
local function partner_ped()
	local ok, ped = pcall(N, "PLAYER::_GET_PARTNER_PED", "->h")
	return ok and ped or nil
end
local function find_closest()
	local partner = partner_ped()
	local seen, good, cars, answers = {}, {}, {}, 0
	for i = 0, 6 do
		local x, y = job.x, job.y
		if i > 0 then
			local a = i * math.pi / 3 + job.spin
			x, y = x + math.sin(a) * 28, y + math.cos(a) * 28
		end
		local out = buffer.create(16)
		local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, job.z + 1.0, 30.0,
			true, true, out, false, true, true, true)
		if not ok then
			return nil, "the call failed: " .. tostring(found)
		end
		local h = buffer.tostring(out)
		if yes(found) and vise.native.handle_valid(h) and not seen[h] then
			seen[h] = true
			answers += 1
			if usable(h, partner, CONFIG.target_max * 1.5) then
				table.insert(good, h)
				if in_car(h) then
					table.insert(cars, h)
				end
			end
		end
	end
	if #good == 0 then
		return nil, answers .. " people answered, none usable"
	end
	local walk = {}
	for _, h in good do
		if not table.find(cars, h) then
			table.insert(walk, h)
		end
	end
	local from = (job.driver and #cars > 0) and cars or (#walk > 0 and walk or good)
	return from[math.random(#from)], #good .. " of " .. answers .. " usable, " .. #cars .. " in a car"
end
local FIND = {
	closest = { fn = find_closest, needs = { "PED::GET_CLOSEST_PED" } },
}
local function note(name, text)
	if CONFIG.debug and job.notes[name] ~= text then
		job.notes[name] = text
		log("finder " .. name .. ": " .. tostring(text))
	end
end
local function try_finder(name)
	local finder = FIND[name]
	if finder == nil then
		return nil
	end
	for _, native in finder.needs do
		if vise.native.resolve(native) == nil then
			note(name, "this game build has no " .. native)
			return nil
		end
	end
	local ok, h, why = pcall(finder.fn)
	if not ok then
		note(name, "error: " .. tostring(h))
		return nil
	end
	note(name, why)
	return h
end
local function find_mark()
	for _, name in FINDERS do
		local h = try_finder(name)
		if h ~= nil then
			return h
		end
	end
	return nil
end
local function routine()
	local h = job.target
	if job.mine ~= h or job.ride ~= nil or (job.detail and job.detail.state == "hostile") or (job.step and job.step ~= "grab") then
		return
	end
	if job.moved_at ~= nil and clock >= job.moved_at then
		local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
		if ok and type(z) == "number" then
			job.x, job.y, job.z = x, y, z
		end
		job.moved_at, job.calling, job.rt_at = nil, true, clock
	end
	if job.moved_at == nil and clock >= (job.rt_at or 0) then
		if job.calling then
			CREW.stroll(h, job.x, job.y, job.z, 18)
			job.calling, job.rt_at = false, clock + 30 + math.random() * 25
		else
			CREW.stand(h, 11000)
			job.calling, job.rt_at = true, clock + 11
		end
	end
end
local function brief_mark(h)
	local sq = job.squad
	if sq == nil or sq:get("mark") ~= h or job.mine == h then
		return
	end
	job.mine = h
	local car = sq:get("ride")
	if car ~= nil and CREW.drive(h, car, 11.0) then
		job.ride = car
		log("цель за рулём")
	else
		CREW.stroll(h, job.x, job.y, job.z, 18)
		job.rt_at = clock + 25 + math.random() * 20
	end
	local guards = sq:all("guard")
	if #guards > 0 then
		job.detail = CREW.detail(h, guards)
		local list = {}
		for _, g in guards do
			table.insert(list, CREW.hex(g))
		end
		pcall(vise.events.emit, "contractor_crew", list)
		log(#guards .. " телохранителей у цели" .. (job.detail.lead and ", the first their lead" or ""))
	end
end
local function lock_on(h)
	job.target = h
	job.blip_mark = blip_on(h)
	log(job.blip_mark and "метка цели на месте" or "the game made no marker on the mark")
	if CONFIG.keep_target then
		pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
	end
	if job.c.armour > 0 then
		for zone = 0, 5 do
			pcall(N, "PED::_FORCE_SET_PED_ARMOUR_ON_BODY_PART", "h,f32,i32,b->", h, job.c.armour, zone, false)
		end
	end
	blip_off(job.blip_area)
	job.blip_area = nil
	waypoint(false)
	local extra = ""
	if job.c.armour > 0 then
		extra = " Бронированная."
	end
	local how = ({ take = " Живым.", quiet = " Тихо.", snipe = " Только оттуда.", driveby = " Только из машины.",
		yacht = " В море." })[job.c.kind] or ""
	if job.c.kind == "take" then
		job.step, job.aim = "grab", 0
	end
	brief_mark(h)
	pcall(vise.events.emit, "contractor_mark", CREW.hex(h))
	if job.detail ~= nil then
		extra ..= job.detail:brief()
	end
	if not job.mute then sms(job.who .. " отмечен на твоей карте." .. how .. extra, 8) end
end
local function release(e)
	if e ~= nil and exists(e) then
		pcall(N, "ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(e))
	end
end
local function let_go()
	if job.squad ~= nil then
		job.squad:clear(px, py)
		job.squad = nil
	end
	blip_off(job.blip_car)
	if job.detail ~= nil then
		pcall(vise.events.emit, "contractor_crew", {})
	end
	job.blip_car, job.detail = nil, nil
	release(job.target)
	for _, e in job.crew or {} do
		release(e)
	end
	release(job.suv)
	job.target, job.crew, job.suv = nil, nil, nil
end
local function balances()
	local ok, inv = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", player)
	if not ok or type(inv) ~= "number" or inv == -1 or inv == 0 then
		return nil
	end
	local b = { all = cash_of(player) }
	for place in PLACES do
		local ok2, n = pcall(N, "INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_IN_PATHSET", "i32,u32,u32->i64", inv, CASH, place)
		if ok2 and type(n) == "number" and n >= 0 then
			b[place] = n
		end
	end
	return b
end
local function balance_words(b)
	local words = {}
	for place, name in PLACES do
		table.insert(words, name .. " " .. (b[place] ~= nil and money(b[place]) or "unreadable"))
	end
	return table.concat(words, ", ")
end
local SPOTS = { 0x5C0000000000, 0x4C0000000000, 0x3C0000000000, 0x2C0000000000 }
local block = nil
local function peek(at, n)
	local ok, b = pcall(vise.memory.read, at, n)
	return ok and b or nil
end
local function find_block()
	for _, at in SPOTS do
		local b = peek(at, 8)
		if b ~= nil and buffer.tostring(b) == "CNTRPAY1" then
			return at
		end
	end
	return nil
end
local function cash_list()
	vise.log("drug_dealer: INV Q " .. string.format("%08x", CASH) .. " 1 " .. hex(player) .. " 0")
end
local function cash_ask(p)
	p.layout, p.stop = 0, clock + 20
	vise.log("drug_dealer: INV A " .. string.format("%08x", CASH) .. " " .. p.amount .. " " .. hex(player) .. " 0")
end
local listed = 0
local armed, find_at = nil, 0
local armer_at = 0
local function arm_watch()
	if block == nil then
		if clock < find_at then
			return
		end
		find_at = clock + 5
		block = find_block()
	end
	local r = block and peek(block + 0x24, 8)
	if not r or player == nil then
		return
	end
	local seq, amount = buffer.readu32(r, 0), buffer.readu32(r, 4)
	if seq ~= armed and amount > 0 then
		armed = seq
		vise.log("drug_dealer: INV A " .. string.format("%08x", CASH) .. " " .. amount .. " " .. hex(player) .. " 0")
	end
end
local function pay_start()
	if paying ~= nil then
		pay_at = clock + 5
		return
	end
	if save.owed <= 0 or not CONFIG.pay_with_helper or player == nil then
		return
	end
	local b = balances()
	if b == nil or (b.all == nil and b[WALLET] == nil) then
		log("could not read your money; " .. money(save.owed) .. " stays on the tab")
		return
	end
	block = block or find_block()
	local layout = 0
	if block and CONFIG.pay_to_buckme then
		local v = peek(block + 8, 4)
		layout = (v ~= nil and buffer.readu32(v, 0) >= 8) and 4 or 3
	end
	paying = { before = b, amount = save.owed, stop = clock + 30, q = clock + 2, layout = layout, id = math.random(1, 999999999) }
	local cut = math.clamp(math.floor(save.owed * CONFIG.cash_cut), 0, math.max(0, save.owed - 1))
	paying.cut = cut
	log("paying " .. money(save.owed) .. (layout > 0 and " into Buckme" or " in cash") .. "; before: " .. balance_words(b))
	if layout > 0 then
		vise.log(string.format("contractor_pay: %d %08x %d %d", paying.id, CONFIG.buckme_slot, layout, paying.amount - cut))
		cash_list()
	else
		cash_ask(paying)
	end
end
local function pay_watch()
	local p = paying
	local got = nil
	if p.layout > 0 then
		local r = peek(block + 12, 20)
		if r ~= nil and buffer.readu32(r, 0) == p.id then
			if buffer.readu32(r, 16) == 1 then
				got = "Buckme"
			else
				log("Buckme не найден; плачу наличными")
				cash_ask(p)
			end
		elseif clock > p.stop then
			cash_ask(p)
		elseif clock > p.q then
			p.q = clock + 2
			cash_list()
		end
		if got == nil then
			return
		end
	end
	local b, was = balances(), p.before
	if got == nil and b ~= nil then
		for place, name in PLACES do
			if b[place] ~= nil and was[place] ~= nil and b[place] - was[place] >= p.amount - p.cut then
				got = name
			end
		end
		if got == nil and b.all ~= nil and was.all ~= nil and b.all - was.all >= p.amount - p.cut then
			got = "cash"
		end
	end
	if got ~= nil then
		save.owed = math.max(0, save.owed - p.amount)
		keep_career()
		log("paid into " .. got)
		local text = money(p.amount) .. " оставлено для тебя в " .. got .. "."
		if got == "Buckme" then
			text = money(p.amount - p.cut) .. " отправлено на твой Buckme" .. (p.cut > 0 and ", " .. money(p.cut) .. " наличными" or "") .. ". Как договаривались."
			if p.cut > 0 then
				vise.log("drug_dealer: INV A " .. string.format("%08x", CASH) .. " " .. p.cut .. " " .. hex(player) .. " 0")
			end
		end
		cash_list()
		sms(text, 8)
		paying, dirty = nil, true
	elseif clock > p.stop then
		tell("Контрактор: " .. money(p.amount) .. " не дошли. Они остаются на счету и будут отправлены снова "
			.. "когда откроешь приложение.", 9)
		paying = nil
	end
end
local function name_off()
	if job ~= nil then
		if job.name_id then
			pcall(G.cancel, job.name_id)
		end
		job.name_id = nil
	end
end
local function clear_job()
	name_off()
	if job ~= nil then
		blip_off(job.blip_area)
		blip_off(job.blip_mark)
		waypoint(false)
		let_go()
	end
	job, phase, hud_title = nil, "idle", nil
	dirty = true
end
local function fail_job(text)
	clear_job()
	save.streak = 0
	save.failed += 1
	keep_career()
	sms("Контракт провалился. " .. text, 10)
end
local function finish_job()
	local bodies = job.detail and job.detail:killed() or 0
	local total, why, rated = RANK.payout(job, save.streak, bodies)
	local rank_was = RANK.rank(save)
	local index, who, kind = job.index, job.who, job.c.kind
	local first = not closed(index)
	if first and index > MAIN then
		save.ops = bit32.bor(save.ops, bit32.lshift(1, index - MAIN))
	elseif first then
		save.done = index
	end
	save.hits += 1
	save.streak += 1
	save.earned += total
	save.owed += total
	if rated.code == "SA" then
		save.sa += 1
	end
	keep_career()
	local rank_now, rank_name = RANK.rank(save)
	local secs = math.floor(clock - job.started)
	last = {
		index = index, code = job.c.code, who = who, rating = rated.code, name = rated.name, total = total,
		time = string.format("%02d:%02d", secs // 60, secs % 60), bodies = bodies, police = not job.quiet,
		alerts = job.alarm and "ОХРАНА ПОДНЯЛА ТРЕВОГУ" or ((job.warned or job.eyes) and "ОНИ ЗАМЕТИЛИ ТЕБЯ" or "НИКТО"),
		why = #why > 0 and string.upper(table.concat(why, ", ")) or "БЕЗ БОНУСА.",
		promoted = rank_now > rank_was and rank_name or nil, seen = false,
	}
	pcall(vise.storage.set, "last", last)
	clear_job()
	local text = who .. (kind == "take" and " теперь у них. " or " сняли с доски. ") .. money(total)
	local nxt = index < MAIN and CONTRACTS[index + 1] or nil
	if first and nxt ~= nil then
		text ..= ". Новое досье: " .. nxt.code .. "."
	elseif first and index == MAIN then
		text ..= ". Это было последнее досье."
	else
		text ..= "."
	end
	for k = MAIN + 1, #CONTRACTS do
		if first and index <= MAIN and CONTRACTS[k].after == index then
			text ..= " Теперь открой: " .. CONTRACTS[k].code .. "."
		end
	end
	sms(text, 12)
	tell("Оценка " .. rated.name .. "." .. (last.promoted and (" Повышен: " .. last.promoted .. ".") or "")
		.. " Разбор в приложении.", 8)
	log("career: " .. standing())
	pay_at = clock + 10
end
local function road_near(x, y, z, r0, r1)
	for _ = 1, 10 do
		local a, r = math.random() * 2 * math.pi, r0 + math.random() * (r1 - r0)
		local rx, ry, rz = CREW.ground(x + math.sin(a) * r, y + math.cos(a) * r, z, 12)
		if CREW.on_road(rx, ry, rz) then
			return rx, ry, rz
		end
	end
	return nil
end
local function setup(x, y, z)
	local c = job.c
	local sq = CREW.squad(CONFIG.spawn_cars)
	job.squad, job.setup_at = sq, clock
	local hd = math.random(0, 359)
	if job.driver and CONFIG.spawn_cars and (c.guards or 0) == 0 then
		local rx, ry, rz = road_near(x, y, z, 5, 45)
		if rx ~= nil then
			sq:add("car", "ride", CREW.pick(CREW.CARS[c.car and "open" or "fast"]), rx, ry, rz, hd)
			x, y, z = CREW.ground(rx + 2.5, ry, rz, 4)
		end
	end
	sq:add("ped", "mark", CREW.pick(CREW.MARKS[c.look or "plain"] or CREW.MARKS.plain), x, y, z, hd)
	local team = CREW.GUARDS[c.detail or "security"] or CREW.GUARDS.security
	local okm, male = pcall(N, "PED::IS_PED_MALE", "h->b", player)
	local lucia = okm and not yes(male)
	for i = 1, c.guards or 0 do
		if lucia and i == c.guards and CONFIG.women_guards then
			team = CREW.WOMEN[c.detail or "security"] or CREW.WOMEN.security
		end
		local a = math.rad(hd + 120 + i * 60)
		local gx, gy, gz = CREW.ground(x + math.sin(a) * 2.6, y + math.cos(a) * 2.6, z, 3)
		sq:add("ped", "guard", CREW.pick(team, i), gx, gy, gz, hd, function(g)
			CREW.hold(g)
			CREW.arm(g)
			if c.armour > 0 then
				CREW.armour(g, math.min(100, c.armour))
			end
		end)
	end
	log(string.format("setting up: the mark%s and %d bodyguards", sq.list[1].kind == "car" and ", a car" or "", c.guards or 0))
end
local function tick_travel()
	local d = flat(job.x, job.y)
	if job.squad == nil and job.c.kind ~= "snipe" and not job.c.own and spawning() and d <= CONFIG.setup_range then
		setup(job.x, job.y, job.z)
	end
	hud_1 = string.format("Иди к отмеченному району: %d м %s", math.floor(d), compass(job.x - px, job.y - py))
	if d <= CONFIG.acquire_range then
		phase = "hunt"
		job.look_at = clock + 2
		job.look_stop = clock + 75
		sms(job.squad and ("Ты близко. " .. job.who .. " здесь рядом. Дай мне минуту их найти.")
			or ("Ты близко. Дай мне минуту заметить " .. job.who .. " в толпе."), 8)
	end
end
local function hunt_search()
	hud_1 = "Останься в районе: ищем " .. job.who
	if flat(job.x, job.y) > CONFIG.acquire_range * 2.5 then
		phase = "travel"
		return
	end
	if clock < job.look_at then
		return
	end
	job.look_at = clock + 1
	local sq, h = job.squad, nil
	if sq ~= nil then
		local came = sq:came("mark")
		if came == nil and clock - job.setup_at < 20 then
			return
		end
		h = came and sq:get("mark") or nil
		if h ~= nil and CREW.dead(h) then
			h = nil
		end
	end
	h = h or (not job.c.own and find_mark() or nil)
	if h ~= nil then
		lock_on(h)
	elseif clock > job.look_stop then
		clear_job()
		sms("Никого там не видно. Контракт аннулирован, дело остаётся открытым, без штрафа.", 10)
	end
end
local function on_kill()
	name_off()
	if job.c.kind == "quiet" then
		local ok, s = pcall(N, "PED::WAS_PED_KILLED_BY_STEALTH", "h->b", job.target)
		job.silent = ok and yes(s)
		log("тихое убийство: " .. tostring(ok and s))
	end
	job.fast = clock - job.started <= job.c.minutes * 30
	job.kx, job.ky = job.tx or px, job.ty or py
	blip_off(job.blip_mark)
	job.blip_mark = nil
	if job.c.heat > 0 and wanted() < job.c.heat then
		pcall(vise.events.emit, "contractor_heat", job.c.heat)
		pcall(N, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", player, job.c.heat)
	end
	phase = "escape"
	tell("Отметка снята. Держись " .. CONFIG.escape_range .. " м от тела и сбрось жар, чтобы получить оплату.", 8)
	if job.c.heat >= CONFIG.getaway_heat and spawning() and CONFIG.spawn_cars and job.squad ~= nil then
		local rx, ry, rz = road_near(px, py, pz, 25, 60)
		if rx ~= nil then
			job.squad:add("car", "getaway", CREW.pick(CREW.CARS.fast), rx, ry, rz, math.random(0, 359), function(v)
				pcall(N, "VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", v, 1)
				local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", v, true)
				if ok and type(z) == "number" and job ~= nil then
					job.blip_car = blip_colour(blip_at(x, y, z + 1.5), COLOR_YELLOW)
					sms(string.format("Есть машина в %d м %s, не заперта. Забери и уезжай.", math.floor(flat(x, y)),
						compass(x - px, y - py)), 8)
				end
			end)
		end
	end
end
local function aim_held()
	return KEYS.down("aim_pad") or KEYS.down("aim_key")
end
local function aim_name(x, y, d)
	local on = false
	if d <= CONFIG.name_range and d > 0.5 then
		if aim_held() then
			local ok, _, _, rz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
			if ok and type(rz) == "number" then
				local along = ((x - px) * -math.sin(rz) + (y - py) * math.cos(rz)) / d
				on = along >= math.cos(math.max(math.rad(8), math.atan(1.5 / d)))
			end
		end
	end
	if on and job.name_id == nil then
		job.name_id = notice("tip", "", job.who .. ", твоя цель (" .. string.lower(job.c.code) .. ")", 30) or false
	elseif not on and job.name_id ~= nil then
		if job.name_id then
			pcall(G.cancel, job.name_id)
		end
		job.name_id = nil
	end
	return on
end
local function spotted(h, d)
	local function ask(name, sig, ...)
		local ok, v = pcall(N, name, sig, ...)
		return ok and yes(v)
	end
	local fight, run = ask("PED::IS_PED_IN_COMBAT", "h,h->b", h, player), ask("PED::IS_PED_FLEEING", "h->b", h)
	local alert, aware = ask("PED::_IS_PED_ALERTED", "h->b", h), ask("PED::_ARE_PED_AWARE_OF_ENTITY", "h,h->b", h, player)
	local key = string.format("combat %s, fleeing %s, alerted %s, aware of you %s", tostring(fight), tostring(run),
		tostring(alert), tostring(aware))
	if key ~= job.seen then
		job.seen = key
		log(string.format("stealth at %d m: %s", math.floor(d), key))
	end
	if (alert or aware) and d < 30 and not job.eyes then
		job.eyes = true
		tell(job.who .. " начинает нервничать. Держись в тени.", 6)
	end
	return fight or (run and d < 60)
end
local function car_of(ped)
	local ok, v = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
	return (ok and in_car(ped) and vise.native.handle_valid(v)) and v or nil
end
local function seat_in(v)
	for _, s in { 1, 2, 0 } do
		local ok, free = pcall(N, "VEHICLE::IS_VEHICLE_SEAT_FREE", "h,i32->b", v, s)
		if ok and yes(free) then
			return s
		end
	end
	return 0
end
local function board(ped, v)
	pcall(N, "TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", ped, v, 20000, seat_in(v), 1.0, 1)
end
local function hold(e, ped)
	pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", e, true, true)
	if ped then
		pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", e, true)
		pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", e, true)
	end
end
local function hands_up()
	pcall(N, "TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", job.target, -1, player, -1, 0)
end
local function to_meet()
	if job.met then
		blip_off(job.blip_mark)
		job.blip_mark = nil
		job.step = "drive"
		tell(job.who .. " снова в строю. Иди на встречу.", 6)
		return
	end
	if clock < (job.meet_try or 0) then
		return
	end
	job.meet_try = clock + 3
	local x, y, z = find_spot(CONFIG.meet_far[1], CONFIG.meet_far[2])
	if x == nil then
		x, y, z = find_spot(150, 400)
	end
	if x == nil then
		return
	end
	blip_off(job.blip_mark)
	job.blip_mark = nil
	job.x, job.y, job.z, job.step, job.met = x, y, z, "drive", true
	job.blip_area = blip_at(x, y, z)
	waypoint(true)
	sms(string.format("%s в строю. Веди к встрече, %d м %s. Друзья ждут. Полицию не зови.",
		job.who, math.floor(flat(x, y)), compass(x - px, y - py)), 10)
end
local function tick_take(on, d)
	local s, v, h = job.step, car_of(player), job.target
	if s == "grab" then
		hud_1 = string.format("Целься в %s вплотную: %d м", job.who, math.floor(d))
		local guarded = job.detail ~= nil and job.detail.state == "hostile" and job.detail:alive() > 0
		if guarded then
			hud_1 = "Разберись с охраной: " .. job.who .. " сдастся, когда они падут"
		end
		job.aim = (on and d <= CONFIG.grab_range and not guarded) and job.aim + 0.2 or 0
		if job.aim >= 1 then
			hands_up()
			hold(h, true)
			job.step = "load"
			sms("Руки вверх. Подгони машину к " .. job.who .. " и они сядут. Следи, чтобы дышали.", 10)
		end
	elseif s == "load" then
		if v ~= nil and car_of(h) == v then
			to_meet()
		elseif d > 80 then
			fail_job(job.who .. " скрылся.")
		elseif v ~= nil and d <= 12 then
			hud_1 = job.who .. " садится"
			if job.boarding == nil then
				job.boarding = clock
				board(h, v)
			elseif clock - job.boarding > 12 then
				pcall(N, "PED::SET_PED_INTO_VEHICLE", "h,h,i32->", h, v, seat_in(v))
				job.boarding = clock
			end
		else
			if job.boarding ~= nil then
				job.boarding = nil
				hands_up()
			end
			hud_1 = v and string.format("Подъехать к %s: %d м", job.who, math.floor(d)) or "Найди машину для " .. job.who
		end
	elseif s == "drive" then
		local mv = car_of(h)
		if mv == nil then
			job.step, job.boarding = "load", nil
			hands_up()
			job.blip_mark = blip_on(h)
			tell(job.who .. " вышел из машины. Верни его.", 7)
			return
		end
		local dm, stars = flat(job.x, job.y), wanted()
		if job.met_crew == nil and job.squad ~= nil and dm <= CONFIG.setup_range then
			job.met_crew = true
			local team = CREW.GUARDS.escort
			if job.squad.cars then
				local rx, ry, rz = road_near(job.x, job.y, job.z, 0, 20)
				if rx ~= nil then
					job.squad:add("car", "suv", CREW.pick(CREW.CARS.suv), rx, ry, rz, math.random(0, 359))
				end
			end
			for i = 1, 2 do
				local gx, gy, gz = CREW.ground(job.x + i * 1.8, job.y - 1.5, job.z, 3)
				job.squad:add("ped", "crew", CREW.pick(team, i), gx, gy, gz, 0, function(g)
					CREW.hold(g)
					CREW.arm(g)
					CREW.stand(g, -1)
				end)
			end
		end
		if job.met_crew and job.crew == nil and not job.squad:busy() then
			job.crew, job.suv = job.squad:all("crew"), job.squad:get("suv")
		end
		hud_1 = string.format("Доставь %s к встрече: %d м %s", job.who, math.floor(dm), compass(job.x - px, job.y - py))
		if v ~= mv then
			hud_1 = "Вернись в машину с " .. job.who
		end
		if stars > 0 then
			hud_2 = "Сначала сбрось полицию"
		end
		local ok, speed = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", mv)
		local near = (job.tx - job.x) ^ 2 + (job.ty - job.y) ^ 2 <= 225
		if near and stars > 0 and not job.hot then
			job.hot = true
			tell("Они не возьмут горячий груз. Сбрось полицию, потом возвращайся.", 7)
		elseif near and stars == 0 and ok and type(speed) == "number" and speed < 2 then
			job.step, job.drop_at = "drop", clock
			pcall(N, "TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", h, 0, 0)
			sms(job.suv and "Высади их: они сядут в другую машину." or "Высади их. Их заберут.", 8)
		end
	elseif s == "drop" then
		hud_1 = "Передача " .. job.who
		local t, suv, crew = clock - job.drop_at, job.suv, job.crew or {}
		if suv ~= nil and exists(suv) and crew[1] ~= nil then
			if t > 2.5 and not job.sent then
				job.sent = true
				board(h, suv)
				pcall(N, "PED::SET_PED_INTO_VEHICLE", "h,h,i32->", crew[1], suv, -1)
			elseif t > 25 and car_of(h) ~= suv then
				pcall(N, "PED::SET_PED_INTO_VEHICLE", "h,h,i32->", h, suv, seat_in(suv))
			end
			if car_of(h) ~= suv and t < 40 then
				return
			end
			if job.crew[1] ~= nil then
				pcall(N, "TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", job.crew[1], suv, 14.0, 0, false)
			end
		elseif crew[1] ~= nil and exists(crew[1]) then
			if not job.sent then
				job.sent = true
				CREW.wander(crew[1])
				CREW.escort(h, crew[1], 0.6, -1.0)
				if crew[2] ~= nil then
					CREW.escort(crew[2], h, -0.8, -1.2)
				end
			end
			if t < 7 then
				return
			end
		elseif t < 4 then
			return
		end
		for _, e in job.squad and job.squad.list or {} do
			if e.role == "mark" or e.role == "crew" then
				e.aboard = true
			end
		end
		finish_job()
	end
end
local OPS = require("contractor_snipe")(lock_on, sms, tell)
local function nest_setup(nx, ny, nz)
	for _ = 1, 12 do
		local a, r = math.random() * 2 * math.pi, 50 + math.random() * 70
		local x, y = nx + math.sin(a) * r, ny + math.cos(a) * r
		local gx, gy, gz = CREW.ground(x, y, job.z, 15)
		if nz - gz >= 6 and (not job.c.car or CREW.on_road(gx, gy, gz)) then
			job.x, job.y, job.z = gx, gy, gz
			if job.c.car and CONFIG.spawn_cars then
				job.driver = true
			elseif job.c.car then
				return false
			end
			setup(gx, gy, gz)
			return true
		end
	end
	return false
end
local function nest_pick(nx, ny, nz)
	if not spawning() then
		return nil
	end
	if job.squad == nil and not job.nest_tried then
		job.nest_tried = true
		if not nest_setup(nx, ny, nz) then
			log("nest: no street within the shot for the mark: the crowd it is")
			return nil
		end
	end
	local sq = job.squad
	if sq == nil then
		return nil
	end
	local came = sq:came("mark")
	if came == nil and clock - job.setup_at < 20 then
		return false
	end
	local h = came and sq:get("mark") or nil
	if h == nil or CREW.dead(h) then
		return nil
	end
	local car = sq:get("ride")
	return { h, car, car and "кабриолет" or nil }
end
local cover = 0
pcall(vise.events.on, "contractor_cover", function(s)
	cover = clock + (tonumber(s) or 0)
end)
local disguise = "none"
pcall(vise.events.on, "contractor_disguise", function(r)
	disguise = type(r) == "string" and r or "none"
	log("disguise: " .. disguise)
end)
pcall(vise.events.on, "contractor_body", function(x)
	if job == nil or type(x) ~= "string" or #x ~= 32 then
		return
	end
	local h = string.gsub(x, "%x%x", function(b)
		return string.char(tonumber(b, 16))
	end)
	if h ~= job.target and not table.find(job.bodies, h) and #job.bodies < 16 then
		table.insert(job.bodies, h)
	end
end)
local function you_now()
	return CREW.you(player, px, py, pz, job.bodies, job.detail, disguise, aim_held(), CONFIG.run_speed)
end
local function detail_said(ev, during)
	local dt = job.detail
	if ev == "warn" then
		job.warned = true
		tell("Охранник: \"Отошли. Сейчас.\" Они тебя видели. Держись дальше или надень маску.", 7)
	elseif ev == "suspect" then
		job.warned = true
		tell(dt.lead ~= nil and "Их лидер пристально смотрит на тебя. Не беги, не доствай оружие, держись дальше."
			or "Они наблюдают за тобой. Не беги, не доствай оружие.", 7)
	elseif ev == "found" then
		job.found = true
		tell(" Тело найдено. Охрана на тревоге и " .. job.who .. " его переводят.", 8)
		job.moved_at = clock + 18
	elseif ev == "patrol" and flat(job.tx or job.x, job.ty or job.y) < 160 then
		tell("Один из охранников обходит периметр. Один.", 6)
	elseif ev == "turn" then
		job.alarm = true
		if during == "escape" then
			tell("Охрана это увидела. Они идут за тобой.", 7)
		elseif dt.why == " они раскрыли твою маскировку" then
			tell("Твоя маска сорвалась. Охрана достала оружие. " .. job.who .. (job.c.bar and " в панике." or " убегает."), 7)
		else
			tell("Охрана достала оружие. " .. job.who .. (job.c.bar and " в панике." or " убегает."), 7)
		end
	end
end
local function hunt_watch()
	local h = job.target
	if not exists(h) and job.step ~= nil and job.step ~= "grab" then
		fail_job("Потерял " .. job.who .. ". Заказчик хотел, чтобы они дышали.")
		return
	elseif not exists(h) then
		name_off()
		job.target = nil
		blip_off(job.blip_mark)
		job.blip_mark = nil
		job.relocks += 1
		if job.relocks > 2 then
			fail_job(job.who .. " навсегда ускользнул.")
		else
			job.look_at, job.look_stop = clock + 2, clock + 60
			sms("Потерял из виду цель. Вернись в район, их снова заметят.", 9)
			job.blip_area = blip_at(job.x, job.y, job.z)
			waypoint(true)
		end
		return
	end
	if dead(h) and job.c.kind == "take" then
		fail_job(job.who .. " мёртв. Его хотели живым.")
		return
	elseif dead(h) then
		local bad = OPS.shot(job, px, py, pz)
		if bad then
			fail_job(bad)
		else
			on_kill()
		end
		return
	end
	local ok, x, y = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" then
		local d = flat(x, y)
		job.tx, job.ty = x, y
		hud_1 = string.format("Убери %s: %d м %s", job.who, math.floor(d), compass(x - px, y - py))
		local on = aim_name(x, y, d)
		job.aimed = on
		routine()
		local dt = job.detail
		if dt ~= nil then
			detail_said(dt:tick(0.2, player, d, on, you_now(), job.bodies), "hunt")
			local alive = dt:alive()
			job.dline = string.format("%d ИЗ %d / %s", alive, dt:total(), string.upper(dt.state == "wary" and "наблюдает"
				or (dt.state == "hostile" and (alive > 0 and "вооружены" or "лежат") or (dt.state == "alert" and "тревога" or "спокойно"))))
			job.dline_c = dt.state == "hostile" and 2 or ((dt.state == "wary" or dt.state == "alert") and 1 or 0)
			job.sus = dt.sus
			if dt.state == "hostile" and d > (job.lose or 320) and job.c.kind ~= "snipe" then
				fail_job(job.who .. " скрылся. Охрана не дала.")
				return
			end
		end
		if job.c.kind == "take" then
			tick_take(on, d)
		elseif job.c.kind == "quiet" and clock > cover and spotted(h, d) then
			fail_job("Тебя раскусили. " .. job.who .. " увидел это заранее.")
		end
	end
end
local function tick_escape()
	local d = flat(job.kx, job.ky)
	local stars = wanted()
	if stars > (job.c.heat or 0) then
		job.quiet = false
	end
	hud_1 = job.hold or string.format("Уходи: %d из %d м", math.floor(math.min(d, CONFIG.escape_range)), CONFIG.escape_range)
	hud_2 = stars > 0 and "Сбрось уровень розыска" or ""
	if job.detail ~= nil then
		local ev = job.detail:tick(0.2, player, d, false, you_now(), job.bodies)
		if ev == "turn" or ev == "found" then
			detail_said(ev, "escape")
		end
		job.sus = job.detail.sus
	end
	if d >= CONFIG.escape_range and stars == 0 and not job.hold then
		finish_job()
	end
end
local function tick_job()
	if dead(player) then
		fail_job("Ты рухнул. Мёртвому контрактору никто не платит.")
		return
	end
	hud_title = string.format(job.c.story and "ГЛАВА %02d // %s" or "ДОСЬЕ %02d // %s", job.c.story or job.index, job.c.code)
	if job.c.kind == "quiet" and phase ~= "escape" and wanted() > 0 then
		fail_job("Полиция включилась. Тишина значит тишина.")
		return
	end
	local void = YACHT.tick(job, player, clock, sms, wanted, px, py)
	if void then
		clear_job()
		sms(void, 10)
		return
	end
	if phase == "escape" then
		if job.squad ~= nil then
			job.squad:tick(clock, player)
		end
		tick_escape()
		return
	end
	local left = job.deadline - clock
	if left <= 0 then
		fail_job("Время вышло. Заказчик ушёл.")
		return
	end
	if left <= 60 and not job.minute then
		job.minute = true
		tell("Осталась минута на " .. job.who .. ".", 6)
	end
	hud_2 = "Осталось времени " .. mmss(left)
	if wanted() > 0 then
		job.quiet = false
	end
	if job.squad ~= nil then
		job.squad:tick(clock, player)
	end
	if job.c.kind == "snipe" and OPS.nest(job, player, px, py, pz, clock) then
		phase, hud_1 = "hunt", job.hud     -- no mark yet: the nest comes first
	elseif phase == "travel" then
		tick_travel()
	elseif job.target == nil then
		hunt_search()
	else
		hunt_watch()
	end
end
local function name_for(c)
	local list, who = c.her and FIRST_F or FIRST, nil
	for _ = 1, 6 do
		who = list[math.random(#list)] .. " " .. LAST[math.random(#LAST)]
		if who ~= (last and last.who) and who ~= (job and job.who) then
			break
		end
	end
	return who
end
local function make_offer(i)
	local c = CONTRACTS[i]
	local x, y, z = YACHT.at(c, px, py)
	if x == nil then
		x, y, z = find_spot(c.far[1], c.far[2])
	end
	if x == nil then
		x, y, z = find_spot(120, 260)
	end
	if x == nil then
		return nil
	end
	return {
		index = i, c = c, x = x, y = y, z = z,
		who = name_for(c),
		pay = pay_of(i), replay = closed(i),
		where = string.format("%d М %s", math.floor(flat(x, y) / 10 + 0.5) * 10, string.upper(compass(x - px, y - py))),
	}
end
local function take_job(o)
	job = {
		index = o.index, c = o.c, x = o.x, y = o.y, z = o.z, who = o.who, pay = o.pay, where = o.where,
		started = clock, deadline = clock + o.c.minutes * 60,
		quiet = wanted() == 0, fast = false, relocks = 0, notes = {},
		driver = math.random(100) <= o.c.driver, spin = math.random() * math.pi,
		alarm = false, warned = false, found = false, bodies = {}, sus = 0,
	}
	job.nest_pick = function(nx, ny, nz)
		return nest_pick(nx, ny, nz)
	end
	phase = "travel"
	job.blip_area = blip_at(job.x, job.y, job.z)
	waypoint(true)
	log(string.format("contract accepted: %s, %s, %s, %d minutes, %s", o.who, string.lower(o.c.code), money(o.pay),
		o.c.minutes, string.lower(o.where)))
end
local function where_now()
	if job == nil then
		return ""
	end
	if phase == "travel" then
		waypoint(true)
		return string.format("Район в %d м %s. Маршрут снова на твоём GPS.", math.floor(flat(job.x, job.y)),
			compass(job.x - px, job.y - py))
	elseif phase == "escape" then
		return string.format("Готово. Держись %d м от тела и сбрось полицию.", CONFIG.escape_range)
	elseif job.step == "drive" or job.step == "drop" then
		waypoint(true)
		return string.format("%s с тобой. Встреча в %d м %s. Маршрут на твоём GPS.", job.who,
			math.floor(flat(job.x, job.y)), compass(job.x - px, job.y - py))
	elseif job.step == "load" and job.tx ~= nil then
		return string.format("%s поднял руки, %d м %s. Подъедь рядом на тачке.", job.who,
			math.floor(flat(job.tx, job.ty)), compass(job.tx - px, job.ty - py))
	elseif job.target ~= nil and job.tx ~= nil then
		return string.format("%s отмечен на твоей карте, %d м %s.", job.who, math.floor(flat(job.tx, job.ty)),
			compass(job.tx - px, job.ty - py))
	end
	return job.hud or "Останься в районе: " .. job.who .. " всё ещё выбирается."
end
local function phone_look()
	local ok1, task = pcall(N, "PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", player, false)
	local ok2, state = pcall(N, "MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", player)
	if not ok1 or not ok2 or type(state) ~= "number" then
		phone.fails += 1
		if phone.fails == 5 then
			phone.out = false
			log("the game does not say whether its phone is out: the app opens with " .. (KEYS.name(KEYS.get("anywhere")) or "no key") .. " instead")
		end
		return
	end
	phone.fails = 0
	local ok3, foot = pcall(N, "PED::IS_PED_ON_FOOT", "h->b", player)
	phone.veh = ok3 and foot == false
	local ok4, inside = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", player, false)
	phone.car = ok4 and inside == true
	local out = state >= 0 and (task == true or (phone.veh and state == 9))
	if state ~= phone.state or out ~= phone.out then
		if CONFIG.debug and phone.said < 30 then
			phone.said += 1
			log(" телефон игры " .. (out and "out" or "away") .. " (state " .. state
				.. (task == true and "" or ", нет задачи телефона") .. (phone.veh and ", в машине)" or ")"))
		end
		phone.state, phone.out = state, out
	end
end
local function phone_find()
	phone.ent = nil
	local okm, model = pcall(N, "MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u32", player)
	for _, name in { "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" } do
		local ok, e = pcall(N, name, "h->h", player)
		if ok and e and vise.native.handle_valid(e) then
			local ok2, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u32", e)
			if ok2 and okm and m == model and type(m) == "number" and m ~= 0 then
				phone.ent = e
				return
			end
		end
	end
	if app ~= nil then
		phone.tries += 1
		if phone.tries == 20 and not phone.told then
			phone.told = true
			log("the game does not say which entity your phone is: the app cannot be put on its screen")
		end
	end
end
local SCREEN
do
	local ok, lib = pcall(require, "contractor_screen")
	if not ok or type(lib) ~= "table" or not lib.init({ CONFIG = CONFIG, CONTRACTS = CONTRACTS, MAIN = MAIN, JOB = JOB,
		STEP = STEP, RANK = RANK, KEYS = KEYS, MORE = MORE, money = money, clean = clean, closed = closed, is_open = is_open, pay_of = pay_of, log = log }) then
		vise.log(TAG .. "scripts\\lib\\contractor_screen.luau or contractor_font.luau is missing or broken; mod idle")
		return
	end
	SCREEN = lib
end
local function screen_state()
	return { app = app, job = job, save = save, phase = phase, clock = clock, tick = tick, phone = phone, last = last,
		spawn = spawning() }
end
local function compose()
	SCREEN.compose(screen_state())
	dirty = false
end
local function real_step()
	SCREEN.step(screen_state())
end
local real_end = SCREEN.stop
local mk = { moves = nil, x = 0, y = 0, at = 0 }
local function mark_track()
	local id = job ~= nil and phase == "hunt" and job.target ~= nil and job.blip_mark or nil
	if id == nil or tick % 6 ~= 0 then
		return
	end
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", job.target, true)
	if not ok or type(z) ~= "number" then
		return
	end
	z += CONFIG.marker_up
	if mk.moves ~= false then
		pcall(N, "MAP::SET_BLIP_COORDS", "i32,v3->", id, x, y, z)
		if mk.moves == nil and (x - mk.x) ^ 2 + (y - mk.y) ^ 2 > 4 then
			local ok2, bx, by = pcall(N, "MAP::GET_BLIP_COORDS", "i32->v3", id)
			if ok2 and type(by) == "number" then
				mk.moves = (bx - x) ^ 2 + (by - y) ^ 2 < 1
				log(mk.moves and " метка цели следует за ними" or "the game does not move markers: it is made anew as the mark walks")
			end
		end
		if mk.moves ~= false then
			mk.x, mk.y = x, y
			return
		end
	end
	if (x - mk.x) ^ 2 + (y - mk.y) ^ 2 > 9 and clock >= mk.at then
		blip_off(id)
		job.blip_mark, mk.x, mk.y, mk.at = blip_on(job.target), x, y, clock + 1.5
	end
end
local function hud_draw()
	if hud_title ~= nil and CONFIG.hud and app == nil then
		local x, y = CONFIG.hud_x, CONFIG.hud_y
		vise.ui.draw_rect(x, y, 380, 70, 0.016, 0.024, 0.02, 0.86, 3.0)
		vise.ui.draw_rect(x, y, 3, 70, 0.0, 0.88, 0.43, 0.95, 0)
		vise.ui.draw_text(x + 14, y + 8, hud_title, 0.0, 0.88, 0.43, 1.0)
		vise.ui.draw_text(x + 14, y + 28, hud_1, 0.86, 0.91, 0.88, 1.0)
		vise.ui.draw_text(x + 14, y + 46, hud_2, 0.45, 0.55, 0.49, 1.0)
		local sus = job and job.sus or 0
		if sus > 0.02 then
			local hot = sus >= 0.5
			vise.ui.draw_rect(x, y + 72, 380, 22, 0.016, 0.024, 0.02, 0.86, 3.0)
			vise.ui.draw_text(x + 14, y + 75, disguise ~= "none" and disguise ~= "civilian" and "ПОДОЗРЕВАЕМОСТЬ // МАСКИРОВКА" or "ПОДОЗРЕВАЕМОСТЬ",
				hot and 0.95 or 0.86, hot and 0.25 or 0.91, hot and 0.2 or 0.88, 1.0)
			vise.ui.draw_rect(x + 200, y + 80, 166, 8, 0.2, 0.22, 0.21, 0.9, 0)
			vise.ui.draw_rect(x + 200, y + 80, 166 * sus, 8, hot and 0.95 or 0.95, hot and 0.25 or 0.75, hot and 0.2 or 0.2, 1.0, 0)
		end
	end
end
local prompt = { id = nil, bad = 0, at = 0 }
local function U(name, sig, ...)
	return pcall(N, "HUD::_UI_PROMPT_" .. name, sig, ...)
end
local function game_prompt(on)
	if prompt.id ~= nil then
		if on and tick % 60 ~= 0 then
			return
		end
		local ok, valid = U("IS_VALID", "i32->b", prompt.id)
		valid = ok and valid == true
		if on and valid then
			return
		end
		if valid then
			U("УДАЛИТЬ", "i32->", prompt.id)
		end
		prompt.id = nil
	end
	local ctl = KEYS.control(CONFIG.prompt_control)
	if not on or ctl == nil or prompt.bad > 2 or tick < prompt.at then
		return
	end
	prompt.at = tick + 60
	local label = vise.joaat("INTERACT_GREET")
	local ok, set = pcall(N, "VISE::_SET_TEXT_LABEL", "u32,buf->b", label, cstr(CONFIG.app_name))
	if not ok or set ~= true then
		prompt.bad = 3
		log("the game's prompt could not be given the app's name: no prompt (RB still opens the app)")
		return
	end
	local ok2, id = U("REGISTER_BEGIN", "->i32")
	if ok2 and type(id) == "number" and id ~= 0 then
		U("SET_CONTROL_ACTION", "i32,u32->i32", id, vise.joaat(ctl))
		pcall(N, "HUD::UI_PROMPT_SET_TEXT", "i32,u32->", id, label)
		U("SET_STANDARD_MODE", "i32,i32->", id, 1)
		for _, a in { 14, 17, 18 } do
			U("SET_ATTRIBUTE", "i32,i32,b->", id, a, true)
		end
		U("SET_TYPE", "i32,i32->", id, 18)
		U("SET_VISIBLE", "i32,b->", id, true)
		U("SET_ENABLED", "i32,b->", id, true)
		U("END_REGISTRATION", "i32->", id)
		prompt.id, prompt.bad = id, 0
		if CONFIG.debug and not prompt.said then
			prompt.said = true
			log("the game made the app's prompt (number " .. id .. ")")
		end
	else
		prompt.bad += 1
		if prompt.bad == 3 then
			log("the game made no prompt: none is shown (RB still opens the app)")
		end
	end
	pcall(N, "VISE::_CLEAR_TEXT_LABEL", "u32->b", label)
end
local function app_close()
	if app ~= nil then
		pcall(ListMenu.close)
		KEYS.cancel()
		app, dirty = nil, true
	end
end
local function show_page(page, sel)
	local rows, acts = {}, {}
	if page == "home" then
		rows, acts = { "ИСТОРИЯ", "КОНТРАКТЫ", "ЗАПИСИ", "ЕЩЁ" }, { "story", "work", "record", "go:more" }
	elseif page == "work" then
		for k, g in SCREEN.GROUPS do
			rows[k], acts[k] = SCREEN.open(g) and g.name or { text = g.name, enabled = false }, "cat"
		end
		table.insert(rows, "НАЗАД")
		table.insert(acts, "home")
	elseif page == "cat" then
		app.files = SCREEN.files(app.cat)
		for k, i in app.files do
			if is_open(i) then
				rows[k], acts[k] = CONTRACTS[i].code, "file"
			else
				rows[k], acts[k] = { text = "???????", enabled = false }, "locked"
			end
		end
		table.insert(app.files, "home")
		table.insert(rows, "НАЗАД")
		table.insert(acts, "home")
		sel = sel or (app.cat == "hit" and math.min(save.done + 1, MAIN) or SCREEN.first(app.cat))
	elseif page == "debrief" then
		rows, acts = { "ФАЙЛЫ", "ЗАКРЫТЬ" }, { "home", "bye" }
		if last ~= nil then
			last.seen = true
			pcall(vise.storage.set, "last", last)
		end
	elseif page == "confirm" then
		rows, acts = { "ПРИНЯТЬ КОНТРАКТ", "НАЗАД" }, { "take", "back" }
	elseif MORE.pages[page] then
		rows, acts = MORE.rows(page)
	elseif page == "accepted" then
		rows, acts = { "ОТКРЫТЬ ФАЙЛ", "ЗАКРЫТЬ" }, { "job", "bye" }
	else
		rows, acts = { "НАЙТИ ЦЕЛЬ", "ОТМЕНИТЬ КОНТРАКТ", "ЗАКРЫТЬ" }, { "where", "abort", "bye" }
	end
	local opts = { highlight = math.clamp(sel or 1, 1, #rows) }
	if app.pin ~= nil then
		opts.x, opts.y, opts.z = app.pin[1], app.pin[2], app.pin[3]
	end
	local ok, opened, why = pcall(ListMenu.open, rows, opts)
	if not ok or opened ~= true then
		log("the game's list would not open: " .. tostring(ok and why or opened))
		tell("Контрактор: приложение не может открыть список. vise.log скажет почему.", 6)
		app_close()
		return false
	end
	app.page, app.acts, app.sel, app.flash, app.key, app.note = page, acts, opts.highlight, nil, nil, nil
	dirty = true
	return true
end
local function app_open()
	if drug_open or not have_pos then
		return
	end
	app = { opened = tick, sel = 1 }
	if phone.out and phone.ent == nil then
		phone_find()
	end
	if CONFIG.list_pin and phone.out and phone.ent ~= nil and not phone.veh then
		local ok, x, y, z = pcall(N, "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", phone.ent,
			CONFIG.list_dx, 0, CONFIG.list_dz)
		if ok and number3(x, y, z) and not (x == 0 and y == 0 and z == 0) then
			app.pin = { x, y, z }
		end
	end
	if not show_page(job ~= nil and "job" or ((last ~= nil and last.seen == false) and "debrief" or "home")) then
		return
	end
	if save.owed > 0 and paying == nil and pay_at == nil then
		pay_at = clock + 1
	end
end
local function app_step(event, row)
	if drug_open then
		app_close()
		return
	end
	local function file_page(i)
		local key, at = SCREEN.where(i)
		app.cat = key
		return show_page("cat", at)
	end
	local function home()
		local _, _, g = SCREEN.where(SCREEN.files(app.cat or "hit")[1] or 1)
		if app.page == "cat" and g > 0 then
			show_page("work", g)
		else
			show_page("home", app.page == "cat" and 1 or (app.page == "work" and 2 or (app.page == "more" and 4 or nil)))
		end
	end
	if KEYS.busy() then
		if not ListMenu.is_open() then
			show_page("controls", app.sel)
		end
		return
	end
	if event == "back" then
		if app.page == "confirm" and app.offer ~= nil then
			file_page(app.offer.index)
		elseif app.page == "cat" or app.page == "more" or app.page == "work" then
			home()
		elseif MORE.pages[app.page] then
			show_page("more", MORE.from(app.page))
		else
			app_close()
		end
		return
	elseif event == "blocked" then
		app.flash, dirty = tick + 50, true
	elseif event == "picked" then
		local act = app.acts[row]
		if act == "file" then
			local i = app.files[row]
			local o = make_offer(i)
			if o == nil then
				log(" цели негде рядом")
				if file_page(i) then
					app.note = " НЕТ СИГНАЛА. ЦЕЛИ НЕПОБЛИЗОСТИ: ЕДЬ ГДЕ ЕСТЬ УЛИЦЫ."
				end
			else
				app.offer = o
				show_page("confirm", 1)
			end
		elseif act == "take" and app.offer ~= nil and job == nil and wanted() > 0 then
			if show_page("confirm", 1) then
				app.note = " СНАЧАЛА СОРВИ ПОЛИЦИЮ. Контрактника с хвостом не нанимают."
			end
		elseif act == "take" and app.offer ~= nil and job == nil then
			take_job(app.offer)
			if show_page("accepted", 1) then
				app.shut = clock + 4
			end
		elseif act == "job" and job ~= nil then
			show_page("job")
		elseif act == "back" and app.offer ~= nil then
			file_page(app.offer.index)
		elseif act == "cat" then
			app.cat = SCREEN.GROUPS[row].key
			show_page("cat")
		elseif act == "home" then
			home()
		elseif act == "story" or act == "work" then
			app.cat = "story"
			show_page(act == "story" and "cat" or "work")
		elseif MORE.opt(act) then
			show_page("more", row)
		elseif string.find(tostring(act), "^go:") then
			show_page(string.sub(act, 4), MORE.from(app.page))
		elseif act == "ctl" then
			KEYS.pick(row)
			show_page("controls", row)
		elseif act == "record" then
			if last ~= nil then
				show_page("debrief")
			else
				app.flash, dirty = tick + 50, true
			end
		elseif act == "where" then
			local note = where_now()
			if show_page("job", row) then
				app.note = note
			end
		elseif act == "abort" and job ~= nil then
			app_close()
			fail_job("Ты отвернулся от контракта.")
		else
			app_close()
		end
		return
	end
	if not ListMenu.is_open() then
		app_close()
		return
	end
	if (app.page == "job" or app.page == "accepted") and job == nil then
		show_page("home")     -- the contract ended while you looked at it
		return
	end
	if app.page == "accepted" and app.shut ~= nil and clock >= app.shut then
		show_page("job")
		return
	end
	local sel = ListMenu.highlighted()
	if sel ~= app.sel then
		app.sel, app.flash, dirty = sel, nil, true
	end
	if app.flash ~= nil and tick >= app.flash then
		app.flash, dirty = nil, true
	end
	if app.page == "job" and job ~= nil then
		local key = SCREEN.status(screen_state())
		if key ~= app.key then
			app.key, dirty = key, true
		end
	end
end
local function keys()
	local press = KEYS.hit("open_pad") and "контроллер" or ((KEYS.hit("open_key") or KEYS.hit("open_key2")) and "клавиша")
	if phone.out and prompt.id ~= nil then
		local ok, hit = U("IS_JUST_PRESSED", "i32->b", prompt.id)
		if ok and hit == true then
			press = "подсказка"
		end
	end
	local anywhere = KEYS.hit("anywhere") and phone.fails >= 5
	if KEYS.busy() or tick < open_ok_at or not (press or anywhere) then
		return
	end
	open_ok_at = tick + 10
	if CONFIG.debug and (phone.out or app ~= nil or anywhere) then
		log((app ~= nil and "закрыто" or "открыто") .. " через " .. tostring(press or "клавишу без телефона"))
	end
	if app ~= nil then
		app_close()
	elseif anywhere or (press and phone.fails < 5 and phone.out) then
		app_open()
	end
end
pcall(vise.events.on, "drug_menu", function(text)
	if type(text) == "string" then
		local kind = string.match(text, "|(%d+)$")
		drug_open = kind ~= nil and kind ~= "0"
	end
end)
local tile = require("contractor_tile").new()
pcall(vise.on_unload, function()
	tile:remove()
end)
load_career()
load_last()
route_ask("off")     -- a satnav path an earlier load of this script left
compose()
log("loaded: " .. standing() .. " Приложение на телефоне: достань его и выбери плитку или нажми " .. (KEYS.name(KEYS.get("open_pad")) or "его клавишу") .. ". Спавн машин: "
	.. (spawning() and ("включён" .. (CONFIG.spawn_cars and ", и машины тоже" or ", без машин")) or "выключен (только толпа)"))
if overlay then
	pcall(vise.ui.on_hud, function()
		local ok, why = pcall(hud_draw)
		if not ok and not draw_failed then
			draw_failed = true
			vise.log(TAG .. "drawing failed: " .. tostring(why))
		end
	end)
end
vise.on_tick(function(dt)
	if not CONFIG.enabled then
		return
	end
	tick += 1
	clock += (type(dt) == "number" and dt > 0 and dt < 1) and dt or 1 / 30
	read_player()
	if player == nil then
		return
	end
	if ListMenu.driving ~= nil then
		ListMenu.driving(CONFIG.drive_list ~= false and phone.fails < 5 and phone.car == true)
		if not phone.car_said and ListMenu.in_car() then
			phone.car_said = true
			log(" в машине: свой список приложения, можно ехать")
		end
	end
	local ok, event, row = pcall(ListMenu.update)
	if not ok then
		event = nil
	end
	if phone.fails < 5 and tick % 6 == 0 then
		phone_look()
	end
	if not phone.out then
		phone.ent, phone.tries = nil, 0
	elseif app ~= nil and tick % 10 == 0 and (phone.ent == nil or not vise.native.handle_valid(phone.ent)) then
		phone_find()
	end
	local ks = KEYS.step(type(dt) == "number" and dt or 1 / 30)
	if ks == "set" then
		game_prompt(false)
		if app ~= nil and app.page == "controls" then
			show_page("controls", app.sel)
		end
	elseif ks then
		dirty = true
	end
	keys()
	tile:step(type(dt) == "number" and dt or 1 / 30, CONFIG, log, function()
		if app == nil then
			app_open()
		end
	end)
	mark_track()
	if app ~= nil then
		app_step(event, row)
	end
	game_prompt(CONFIG.game_prompt == true and phone.out and app == nil and not drug_open and phone.fails < 5)
	if dirty then
		pcall(compose)
		dirty = false
	end
	pcall(real_step)
	tip_step()
	if clock < slow_at then
		return
	end
	slow_at = clock + 0.2
	if listed < 8 and clock > 15 + listed * 3 and player ~= nil and paying == nil then
		listed += 1
		if find_block() then
			cash_list()
		end
	end
	arm_watch()
	if clock >= armer_at then
		armer_at = clock + 3
		pcall(vise.events.emit, "contractor_pay_armer", 1)
	end
	if pay_at ~= nil and clock >= pay_at then
		pay_at = nil
		pay_start()
	end
	if paying ~= nil then
		pay_watch()
	end
	if job ~= nil and have_pos then
		local ok, e = pcall(tick_job)
		if not ok then
			vise.log("contractor: FAULT " .. tostring(e))
			clear_job()
			sms("Контракт аннулирован: сбой с нашей стороны.", 9)
		end
	end
	pcall(YACHT.guide, job, hud_1, hud_2)
end)
vise.on_unload(function(reason)
	if reason ~= "shutdown" then
		pcall(app_close)
		pcall(game_prompt, false)
		pcall(real_end)
		pcall(clear_job)
		pcall(YACHT.guide)
		if tip_id ~= nil then
			pcall(G.cancel, tip_id)
		end
	end
end)
