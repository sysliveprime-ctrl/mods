-- contractor_moves.luau (The Contractor): тихие приёмы. ASSASSINATE и HIDE BODY работают на ком угодно;
-- свисток и монета только на контракте (contractor.luau говорит кто его люди). Значок куста
-- показывается везде, так что можно понять какие кусты считаются прежде чем они понадобятся.
--
--   ASSASSINATE   подберись сзади к тому кто тебя не заметил (не в тревоге, не дерётся и не
--                 убегает от тебя): на нём показывается подсказка игры; нажми её кнопку и он
--                 падает без звука. Кто видел как это происходит — всё ещё видит.
--   СВИБОК        H (или RS + крестовина ВЛЕВО): ближайший охранник в слышимости приходит туда где ты стоял.
--   МОНЕТА        J (или RS + крестовина ВПРАВО): брошена туда куда смотришь; охранник ближайший к месту где она
--                 приземлится идёт посмотреть, отходя туда где был.
--   SPRYATAT TROU  подбери тело способом самой игры (его кнопка держится над тем кто лежит),
--                 неси в кусты и клади там, или брось/швырни в воду:
--                 никто не найдёт. Поднято снова, или вымыто из воды, его могут найти.
--   LEZHAT        F3 (или RS + крестовина ВНИЗ): лечь; то же снова чтобы встать. Ползти стиком.
--                 Лёжа тебя видят в два раза издалека и низкие стены прячут. С плагином
--                 contractor-prone.asi оружие остаётся в руках и работает (lib\contractor_prone.luau).
--   V KUSTE       листва вокруг тебя прячет тебя от любого кто не прямо наверху: значок говорит об этом
--                 на несколько секунд когда ты в них входишь (рисует contractor_cover.luau).
-- Кто что видит (конусы зрения, стены, кусты): lib\contractor_stealth.luau.
local CONFIG = {
	assassinate = true,
	anyone = true,         -- на любом к кому ты подкрался, не только на людях контракта
	story = false,         -- false: никогда на людях сюжета (модель именованного персонажа, в списке
	                       -- lib\contractor_story.luau, в миссии или вне её; и любого кого
	                       -- собственные скрипты игры сделали сущностью миссии); люди контракта всё равно
	                       -- могут быть. true: и на них, как раньше
	no_weapons = true,     -- true: нет ASSASSINATE там где игра не даёт тебе взять оружие
	                       -- (WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED на тебе: безопасные места), не
	                       -- даже на людях контракта; движение уже начатое всё равно кончится
	walls = true,          -- подсказка показывается только когда ничего твёрдого (стена, дверь, машина) между
	                       -- тобой и ними: луч игры от твоей груди к их груди
	strike = "grab",        -- как выполняется ASSASSINATE. "grab": мод даёт тебе собственный захват игры
	                       -- сзади (задача которую её миссии дают игроку), потом добивающий
	                       -- удар, так что игра проигрывает свой приём для того что ты держишь. "task": только
	                       -- Ближний бой игры. false: они падают сразу, без движения.
	                       -- (Нажатие кнопок игры за тебя ничего не делает: игра видит
	                       -- нажатия и игрок на них не реагирует, 16 дек.)
	grab_wait = 1.3,       -- секунд на каждый способ начать движение прежде чем пробуют следующий
	finish_wait = 5.0,     -- секунд движение может идти начавшись
	strike_wait = 2.5,     -- секунд обычный удар может идти чтобы попасть; после этого они всё равно падают
	dying_wait = 5.0,      -- секунд скрытное убийство игры может идти прежде чем их роняют
	press_for = 0.15,      -- секунд кнопка держится для каждого нажатия,
	press_gap = 0.35,      -- и секунд между двумя нажатиями
	reach = 1.9,           -- метров сзади от которых подсказка ASSASSINATE показывается
	scan_every = 0.3,      -- секунд между проверками ближайшего человека (игра ищет зону)
	scan_reach = 3.0,      -- метров вокруг тебя в которых их ищут
	whistle_key = { 0x48 },          -- H
	whistle_pad = { 0xD2, 0xCD },    -- RS + крестовина ВЛЕВО
	coin_key = { 0x4A },             -- J
	coin_pad = { 0xD2, 0xCE },       -- RS + крестовина ВПРАВО
	whistle_reach = 14,    -- метров на которые слышен свисток
	coin_throw = 12,       -- метров летит монета,
	coin_reach = 10,       -- и с какой расстояния слышно её приземление
	wait = 4,              -- секунд между двумя приманками
	prone = true,                    -- лёжа (lib\contractor_prone.luau имеет свои настройки)
	prone_key = { 0x72 },            -- F3
	prone_pad = { 0xD2, 0xCC },      -- RS + крестовина ВНИЗ
	hide_every = 0.4,      -- секунд между проверками тел (какое несут, какое положили),
	hide_near = 1.6,       -- метров: тело так близко к тебе пока ты что-то несёшь — это то что несёшь
	hide_rest = 0.15,      -- метров положенное тело всё ещё может сдвинуться между двумя проверками; меньше: оно лежит
	water_looks = 2,       -- проверок подряд тело должно быть в воде чтобы считаться спрятанным там,
	dry_looks = 5,         -- и проверок подряд вне её прежде чем его можно найти снова
	hide_tip = true,       -- подсказка, первый раз когда ты поднимаешь тело
	bush = true,           -- значок SKRYT когда ты входишь в кусты,
	bush_reach = 2.5,      -- метров вокруг тебя в которых ищут листву,
	bush_sides = 5,        -- из 8 направлений которых должно быть их,
	bush_every = 0.4,      -- секунд между проверками,
	bush_again = 6,        -- секунд вне их прежде чем значок показывается снова,
	bush_again_off = 20,   -- или столько вне контракта (там он только для твоей информации),
	note_for = 4,          -- и секунд значок остаётся
	debug = false,
}

local N = vise.native.call
local TAG = "contractor: moves: "
local function log(t)
	vise.log(TAG .. t)
end
local ok_s, STEALTH = pcall(require, "contractor_stealth")
if not ok_s then
	STEALTH = nil
	log("lib\\contractor_stealth.luau отсутствует: тихие приёмы выключены")
end
local ok_st, STORY = pcall(require, "contractor_story")
if not ok_st or type(STORY) ~= "table" then
	STORY = nil
	log("lib\\contractor_story.luau отсутствует: людьми сюжета считаются только люди миссии")
end
local ok_p, Prompt = pcall(require, "prompt_helpers")
if not ok_p then
	Prompt = nil
end
local G = type(vise.gameui) == "table" and vise.gameui or nil

local ZERO = string.rep("\0", 16)
local function yes(v)
	return v == true or (type(v) == "number" and v ~= 0)
end
local function ask(name, sig, ...)
	local ok, v = pcall(N, name, sig, ...)
	return ok and yes(v)
end
local function valid(h)
	return type(h) == "string" and #h == 16 and vise.native.handle_valid(h)
end
local function exists(h)
	return valid(h) and ask("ENTITY::DOES_ENTITY_EXIST", "h->b", h)
end
local function dead(h)
	return ask("ENTITY::IS_ENTITY_DEAD", "h->b", h)
end
local function down(h)
	return dead(h) or ask("PED::WAS_PED_KNOCKED_OUT", "h->b", h) or ask("PED::IS_PED_INCAPACITATED", "h->b", h)
		or ask("PED::_IN_DOWNED_MOTION_STATE", "h->b", h)
end
local function pos(h)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
		return x, y, z
	end
	return nil
end
local function hex(h)
	return (string.gsub(h, ".", function(c)
		return string.format("%02x", string.byte(c))
	end))
end
local function unhex(x)
	if type(x) ~= "string" or #x ~= 32 then
		return nil
	end
	return (string.gsub(x, "%x%x", function(b)
		return string.char(tonumber(b, 16))
	end))
end
local function held(list)
	if #list == 0 then
		return false
	end
	for _, c in list do
		local ok, d = pcall(vise.input.is_key_down, c)
		if not (ok and d == true) then
			return false
		end
	end
	return true
end
local tip_id = nil
local function tip(text, secs)
	log(text)
	if G ~= nil and type(G.notice) == "function" then
		if tip_id ~= nil and type(G.cancel) == "function" then
			pcall(G.cancel, tip_id)
		end
		local ok, id = pcall(G.notice, "tip", "", text, nil, secs or 4)
		tip_id = ok and id or nil
	end
end

-- Значок на несколько секунд, как у маскировки (lib\contractor_buff.luau, рисует contractor_cover.luau).
local function note(name, text, icon)
	log(name .. (text ~= "" and (": " .. text) or ""))
	pcall(vise.events.emit, "contractor_note", { name = name, text = text, icon = icon, secs = CONFIG.note_for })
end

-- ---- Люди контракта ---------------------------------------------------------------------------
local guards, mark = {}, nil
local hidden = {}
pcall(vise.events.on, "contractor_crew", function(list)
	guards = {}
	if type(list) == "table" then
		for _, x in list do
			local h = unhex(x)
			if h ~= nil then
				table.insert(guards, h)
			end
		end
	end
	if #guards == 0 then
		mark = nil   -- (контракт кончился)
	end
end)
pcall(vise.events.on, "contractor_mark", function(x)
	mark = unhex(x)
	hidden = {}
end)
local lure_asked = nil
pcall(vise.events.on, "contractor_lured", function(n)
	if lure_asked ~= nil then
		tip((tonumber(n) or 0) > 0 and (lure_asked .. " Кто-то идёт.") or (lure_asked .. " Никто не услышал."), 4)
		lure_asked = nil
	end
end)

local near = nil       -- ближайший другой человек, когда ASSASSINATE на ком угодно
local victims = {}     -- тех кого ты убил что не из контракта (их тела можно спрятать)
local function people(with_near)
	local list = {}
	if mark ~= nil then
		list[1] = mark
	end
	for _, g in guards do
		list[#list + 1] = g
	end
	for _, v in victims do
		if not table.find(list, v) then
			list[#list + 1] = v
		end
	end
	if with_near and near ~= nil and not table.find(list, near) then
		list[#list + 1] = near
	end
	return list
end
-- Ближайший к тебе человек который не твой (напарник) и не ты: ищется несколько раз в секунду.
local scan_at, scan_out = 0, buffer.create(16)
local story_said = {}  -- люди сюжета уже названные в логе (по одному разу)
-- Люди которых создал этот мод (lib\contractor_crew.luau говорит про каждого): игра считает их
-- людьми миссии тоже, но они никогда не люди сюжета.
local ours, ours_n = {}, 0
pcall(vise.events.on, "contractor_ours", function(x)
	local h = unhex(x)
	if h ~= nil and not ours[h] then
		if ours_n >= 600 then   -- (длинная сессия: начать список снова)
			ours, ours_n = {}, 0
		end
		ours[h], ours_n = true, ours_n + 1
	end
end)
-- Один из людей сюжета (и почему), никогда не наш.
local function storys(h)
	if ours[h] then
		return false, nil
	end
	if STORY ~= nil then
		return STORY.is(h)
	end
	return ask("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", h), "mission"
end
local unkillable = {}  -- людей которым игра не позволила бы умереть при убийстве (она их защищает): подсказка больше не показывается
local doubt = nil      -- { t, at }: только что убитый, чтобы проверить ещё раз через мгновение
-- Не предлагать: человек сюжета (если не CONFIG.story) или кого игра защищает.
-- Цель и охрана контракта всегда предлагаются (мод сам сделал их сущностями миссии).
local function off_limits(h)
	if h == mark or table.find(guards, h) then
		return false
	end
	if unkillable[h] then
		return true
	end
	if CONFIG.story then
		return false
	end
	return (storys(h))
end
local function scan(me, clock)
	if not CONFIG.anyone or clock < scan_at then
		return
	end
	scan_at = clock + CONFIG.scan_every
	near = nil
	local x, y, z = pos(me)
	if x == nil then
		return
	end
	local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", x, y, z, CONFIG.scan_reach, true, true,
		scan_out, false, true, true, true)
	if not ok or not yes(found) then
		return
	end
	local h = buffer.tostring(scan_out)
	if not valid(h) or h == me or not ask("PED::IS_PED_HUMAN", "h->b", h) then
		return
	end
	local ok2, partner = pcall(N, "PLAYER::_GET_PARTNER_PED", "->h")
	if ok2 and partner == h then
		return
	end
	-- Люди сюжета: модель именованного персонажа (lib\contractor_story.luau), или сущности миссии
	-- сделанные собственными скриптами игры (люди которых создал этот мод — тоже сущности миссии: storys
	-- их исключает).
	if not CONFIG.story then
		local story, why = storys(h)
		if story then
			if not story_said[h] then
				story_said[h] = true
				log("нет ASSASSINATE на людях сюжета: " .. tostring(why))
			end
			return
		end
	end
	near = h
end
-- Они что-то заметили: в тревоге, в драке, или бегут.
local function wary(h, me)
	return ask("PED::IS_PED_IN_COMBAT", "h,h->b", h, me) or ask("PED::IS_PED_FLEEING", "h->b", h)
		or ask("PED::_IS_PED_ALERTED", "h->b", h)
end

-- ---- ASSASSINATE -------------------------------------------------------------------------------
local prompt, prompt_on = nil, nil
local function prompt_off()
	if prompt ~= nil and Prompt ~= nil then
		pcall(Prompt.remove, prompt)
	end
	prompt, prompt_on = nil, nil
end
-- ENTITY::SET_ENTITY_HEALTH (0x03C13BE0, прочитано из кода игры): сущность, здоровье, кто
-- сделал (нет), и два переключателя.
local function kill(h)
	return pcall(N, "ENTITY::SET_ENTITY_HEALTH", "h,i32,h,b,b->", h, 0, ZERO, false, false)
end
-- TASK::TASK_GRAPPLE (0x044C67F0) и TASK::TASK_MELEE (0x044C7610): один аргумент, блок настроек
-- (0x44 байта, одинаковые для обоих; прочитано из кода игры и из того как её собственные скрипты его заполняют):
-- кто действует на +0x00, на ком на +0x10, переключатель на +0x20 (скрипты игры ставят его когда действует
-- игрок), другой на +0x21, флаги на +0x28, число на +0x2C и одно на +0x34, имя
-- одного движения на +0x3C (нет: игра выбирает его из того что держит действующий), флаги на +0x40.
local WAYS = {
	{ "TASK::TASK_GRAPPLE", "захват игры, как её миссии дают игроку", b20 = 1, b21 = 1, u28 = 0x10, f2c = 1.0 },
	{ "TASK::TASK_GRAPPLE", "захват игры, как её миссии дают другим", u28 = 0x10, f2c = 2.0 },
	{ "TASK::TASK_MELEE", "задача ближнего боя игры, с переключателем игрока", b20 = 1, f34 = 1.0, u40 = 0x80 },
}
local function strike(me, t, w)
	w = w or WAYS[3]
	local b = buffer.create(72)
	buffer.writestring(b, 0x00, me)
	buffer.writestring(b, 0x10, t)
	buffer.writeu8(b, 0x20, w.b20 or 0)
	buffer.writeu8(b, 0x21, w.b21 or 0)
	buffer.writeu32(b, 0x28, w.u28 or 0)
	buffer.writef32(b, 0x2c, w.f2c or 0)
	buffer.writef32(b, 0x34, w.f34 or 0)
	buffer.writeu32(b, 0x40, w.u40 or 0)
	return pcall(N, w[1], "buf->i32", b)
end
local function health(h)
	local ok, hp = pcall(N, "ENTITY::GET_ENTITY_HEALTH", "h->i32", h)
	return ok and type(hp) == "number" and hp or nil
end
-- PAD::SET_CONTROL_VALUE_NEXT_FRAME (0x04BD5E70: контрол, управление, насколько нажато; как вызывают
-- её собственные скрипты игры): игра видит что кнопка держится на этом кадре. Управление — собственное
-- из игры (их имена хэшированы): захват, удар внутри удержания, атака ближнего боя.
local GRAPPLE, GRAPPLE_ATTACK, MELEE_ATTACK = 0x2277FAE9, 0xADEAF48C, 0xB2F377E8
local function press(ctl)
	return pcall(N, "PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, ctl, 1.0)
end
local blow = nil    -- движение в процессе: { t, at, since, stage, hp, was (пострадал от тебя прежде), sent, seen }
local function count(t)
	if t ~= mark and not table.find(guards, t) and not table.find(victims, t) then
		table.insert(victims, t)
		if #victims > 12 then
			table.remove(victims, 1)
		end
	end
end
-- Кнопка нажимается импульсами. На следующем кадре после нажатия у игры спрашивают видела ли она его (для лога).
local function pulse(b, clock, ctl)
	if (clock - b.since) % (CONFIG.press_for + CONFIG.press_gap) < CONFIG.press_for then
		if b.last == ctl and ask("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, ctl) then
			b.seen = true
		end
		press(ctl)
		b.last, b.sent = ctl, (b.sent or 0) + 1
	else
		b.last = nil
	end
end
local function gripped(t)
	return ask("PED::GET_PED_IS_BEING_GRAPPLED", "h->b", t)
end
-- Что игра говорит о вас двоих (для лога: она говорит какой шаг движения не случился).
local function said(me, t)
	local ok, g = pcall(N, "PED::GET_PED_GRAPPLE_STATE", "h->i32", me)
	return string.format("ты: в драке %s, в движении %s, состояние захвата %s; они: держат %s, здоровье %s",
		tostring(ask("PED::IS_PED_IN_MELEE_COMBAT", "h->b", me)), tostring(ask("PED::IS_PED_PERFORMING_MELEE_ACTION", "h,i32,i32->b", me, 1, 0)),
		tostring(ok and g or "?"), tostring(gripped(t)), tostring(health(t)))
end
-- Ты начал движение игры (в покое состояние захвата -1).
local function engaged(me)
	local ok, g = pcall(N, "PED::GET_PED_GRAPPLE_STATE", "h->i32", me)
	return (ok and type(g) == "number" and g ~= -1) or ask("PED::IS_PED_IN_MELEE_COMBAT", "h->b", me)
		or ask("PED::IS_PED_PERFORMING_MELEE_ACTION", "h,i32,i32->b", me, 1, 0)
end
local function stage(b, name, clock, me, why)
	log(string.format("%s через %.1f с (%s; нажаний послано %d, игра видела: %s) -> %s", why, clock - b.since, said(me, b.t),
		b.sent or 0, b.seen and "да" or "нет", name))
	b.stage, b.since, b.sent, b.seen, b.last = name, clock, 0, false, nil
end
local function finish(b, clock, me, why)
	blow = nil
	local ok, err = kill(b.t)
	doubt = { t = b.t, at = clock + 1.0 }
	log(ok and string.format("убит: %s (%.1f с всего; %s; нажаний послано %d, игра видела: %s)", why, clock - b.at, said(me, b.t),
		b.sent or 0, b.seen and "да" or "нет")
		or ("убийство не удалось: " .. tostring(err)))
end
-- Движение, шаг за шагом: захват, потом добивающий удар; собственное скрытное убийство игры дают отработать.
-- Что не происходит за своё время — пропускается, и в конце они всё равно мертвы.
local function blow_tick(me, clock)
	local b = blow
	if not exists(b.t) or dead(b.t) then
		blow = nil
		log(string.format("убит: они умерли в движении (%s, %.1f с всего)", b.stage, clock - b.at))
		return
	end
	local hp = health(b.t)
	local hit = (hp ~= nil and b.hp ~= nil and hp < b.hp)
		or (not b.was and ask("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", b.t, me, true, true))
	local spent = clock - b.since
	if b.stage ~= "dying" and ask("PED::IS_PED_BEING_STEALTH_KILLED", "h->b", b.t) then
		stage(b, "dying", clock, me, "началось собственное скрытное убийство игры")
	elseif b.stage == "dying" then
		if not ask("PED::IS_PED_BEING_STEALTH_KILLED", "h->b", b.t) or spent >= CONFIG.dying_wait then
			finish(b, clock, me, "скрытное убийство игры")
		end
	elseif b.stage == "grab" then
		-- Один способ начать движения за другим, пока тебя не заметили действующим.
		if gripped(b.t) then
			stage(b, "finish", clock, me, "удержан")
		elseif hit then
			finish(b, clock, me, "удар попал")
		elseif b.way > 0 and engaged(me) then
			if not b.busy then
				b.busy = clock
				log(string.format("способ %d сработал: ты действуешь (%s)", b.way, said(me, b.t)))
			elseif clock - b.busy >= CONFIG.finish_wait then
				finish(b, clock, me, "движение отработало своё время")
			end
		elseif b.busy then
			finish(b, clock, me, "движение кончилось")
		elseif b.way == 0 or spent >= CONFIG.grab_wait then
			local w = WAYS[b.way + 1]
			if w == nil then
				finish(b, clock, me, "ни один способ начать движение не сработал, сброшен")
			else
				if b.way > 0 then
					log(string.format("способ %d не сделал ничего (%s)", b.way, said(me, b.t)))
				end
				b.way, b.since = b.way + 1, clock
				local ok, r = strike(me, b.t, w)
				log(string.format("способ %d: %s: %s", b.way, w[2], ok and "дано" or tostring(r)))
			end
		end
	elseif b.stage == "finish" then
		if not gripped(b.t) then
			stage(b, "after", clock, me, "удержание кончилось")
		elseif spent >= CONFIG.finish_wait then
			finish(b, clock, me, "удержан до конца")
		else
			pulse(b, clock, GRAPPLE_ATTACK)
		end
	elseif b.stage == "after" then
		-- Удержание прошло и они живы: добивающее движение игры всё ещё может идти.
		if not engaged(me) or spent >= 2.5 then
			finish(b, clock, me, "после удержания")
		end
	elseif hit then
		finish(b, clock, me, "удар попал")
	elseif spent >= CONFIG.strike_wait then
		finish(b, clock, me, "удара не видно, сброшен")
	elseif b.stage == "hit" then
		pulse(b, clock, MELEE_ATTACK)
	end
end

-- Ничего твёрдого между тобой и ними (стены, двери, машины, объекты; люди не считаются): луч
-- библиотеки скрытности от груди к груди, или собственный ответ игры когда луч сделать не удалось.
local function clear_to(me, h)
	if not CONFIG.walls then
		return true
	end
	local mx, my, mz = pos(me)
	local tx, ty, tz = pos(h)
	if mx == nil or tx == nil then
		return false
	end
	local blocked = nil
	if STEALTH ~= nil and type(STEALTH.ray) == "function" then
		local mask = type(STEALTH.C) == "table" and STEALTH.C.solid or 19
		blocked = STEALTH.ray(mx, my, mz + 0.25, tx, ty, tz + 0.25, mask)
	end
	if blocked == nil then
		-- (две сущности, потом два флага как их передают собственные скрипты игры, 1 и 1: прочитано из
		-- кода игры)
		return ask("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,i32,i32->b", me, h, 1, 1)
	end
	return not blocked
end
local function target(me)
	local best, bd = nil, CONFIG.reach
	for _, h in people(true) do
		if exists(h) and not down(h) and not ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false)
			and not wary(h, me) and not off_limits(h) then
			local behind, d = STEALTH.behind(me, h, CONFIG.reach)
			if behind and d <= bd and clear_to(me, h) then
				best, bd = h, d
			end
		end
	end
	return best
end
local function assassinate(me, look, clock)
	if Prompt == nil or not CONFIG.assassinate then
		return
	end
	if blow ~= nil then
		blow_tick(me, clock)
		return
	end
	if look then
		local t = target(me)
		if t ~= prompt_on or (prompt ~= nil and not Prompt.exists(prompt)) then
			prompt_off()
		end
		if t ~= nil and prompt == nil then
			local ok, id = pcall(Prompt.on, t, "УБИТЬ", 0, 0, 0.5)
			if ok and type(id) == "number" then
				prompt, prompt_on = id, t
			end
		end
	end
	if prompt ~= nil and Prompt.pressed(prompt) then
		local t = prompt_on
		prompt_off()
		if t ~= nil and exists(t) and not dead(t) then
			count(t)
			if CONFIG.strike then
				local ok, r = true, nil
				if CONFIG.strike == "task" then
					ok, r = strike(me, t)
				end
				if ok then
					blow = { t = t, at = clock, since = clock, hp = health(t), sent = 0, seen = false, way = 0,
						was = ask("ENTITY::HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY", "h,h,b,b->b", t, me, true, true),
						stage = CONFIG.strike == "grab" and "grab" or CONFIG.strike == "task" and "task" or "hit" }
					log(string.format("движение начинается (%s; %s)", blow.stage, said(me, t)))
					return
				end
				log("задача ближнего боя игры не сработала: " .. tostring(r))
			end
			local ok, why = kill(t)
			doubt = { t = t, at = clock + 1.0 }
			log(ok and "убит" or ("убийство не удалось: " .. tostring(why)))
		end
	end
end

-- ---- SPRYATAT TROU ---------------------------------------------------------------------------------
-- Тело прячется переноской (родной подъём игры) и класть среди листвы
-- (S.leaves из lib\contractor_stealth.luau, на высотах лежащего тела), или отправкой в
-- воду (ENTITY::IS_ENTITY_IN_WATER, как спрашивает lib\contractor_yacht.luau): сброшено, швырнуто или
-- упало туда, несли его туда или нет. Игра
-- говорит какая сущность поднята (ENTITY::_GET_IS_PICKED_UP) и несёшь ли ты что-то
-- (ENTITY::_GET_IS_CARRYING_SOMETHING: по одному хендлу каждое, прочитано из их кода); тело прямо рядом
-- с тобой пока ты что-то несёшь считается тем что несёшь, если первое не скажет этого про людей.
local carried = {}     -- тело -> true на твоём плече; { x, y, z } раз положено и затихает
local soak = {}        -- тело -> проверок подряд в воде (выше 0) или, раз спрятано ею, вне её (ниже 0)
local by_water = {}    -- тело -> true пока это вода его прячет
local hide_at, tipped, said_how = 0, false, false
local function hide_set(h, on)
	hidden[h] = on or nil
	pcall(vise.events.emit, "contractor_hidden", (on and "" or "-") .. hex(h))
end
local function hiding(me, clock)
	if clock < hide_at then
		return
	end
	hide_at = clock + CONFIG.hide_every
	local mx, my, mz = pos(me)
	if mx == nil then
		return
	end
	local carrying = ask("ENTITY::_GET_IS_CARRYING_SOMETHING", "h->b", me)
	for _, h in people() do
		if exists(h) and down(h) then
			local x, y, z = pos(h)
			local c = carried[h]
			local told = ask("ENTITY::_GET_IS_PICKED_UP", "h->b", h)
			local up = told or (carrying and x ~= nil
				and math.sqrt((x - mx) ^ 2 + (y - my) ^ 2 + (z - mz) ^ 2) <= CONFIG.hide_near)
			if up then
				if c ~= true then
					carried[h] = true
					if not said_how then
						said_how = true
						log("тело поднято (" .. (told and "игра говорит об этом" or "ты что-то несёшь и оно рядом") .. ")")
					end
					soak[h], by_water[h] = nil, nil
					if hidden[h] then
						hide_set(h, false)     -- вне своего куста или воды: его можно найти снова
					end
					if CONFIG.hide_tip and not tipped then
						tipped = true
						tip("Положи тело в кусты или в воду и никто его не найдёт.", 5)
					end
				end
			elseif ask("ENTITY::IS_ENTITY_IN_WATER", "h->b", h) then
				carried[h] = nil
				soak[h] = math.max(soak[h] or 0, 0) + 1
				if soak[h] >= CONFIG.water_looks and not hidden[h] then
					by_water[h] = true
					hide_set(h, true)
					log("тело в воде: спрятано")
					note("ТЕЛО СПРЯТАНО", "В ВОДЕ", "unseen")
				end
			elseif by_water[h] then
				soak[h] = math.min(soak[h] or 0, 0) - 1
				if soak[h] <= -CONFIG.dry_looks then
					soak[h], by_water[h] = nil, nil
					hide_set(h, false)
					log("тело снова вне воды: его можно найти")
				end
			elseif c ~= nil and x ~= nil then
				soak[h] = nil
				if c == true or math.sqrt((x - c[1]) ^ 2 + (y - c[2]) ^ 2 + (z - c[3]) ^ 2) > CONFIG.hide_rest then
					carried[h] = { x, y, z }     -- положено: всё ещё затихает
				else
					carried[h] = nil
					local n = STEALTH.leaves(x, y, z, STEALTH.C.lie, CONFIG.bush_reach)
					log(string.format("тело положено: листва на %d из 8 сторон (%d прячут его) на %.1f %.1f %.1f", n, CONFIG.bush_sides, x, y, z))
					if n >= CONFIG.bush_sides then
						hide_set(h, true)
						note("ТЕЛО СПРЯТАНО", "В КУСТАХ", "unseen")
					end
				end
			end
		elseif carried[h] ~= nil or soak[h] ~= nil then
			carried[h], soak[h], by_water[h] = nil, nil, nil
		end
	end
end

-- ---- V KUSTE -------------------------------------------------------------------------------------
-- Листва вокруг тебя: луч игры наружу от твоих бёдер и груди в 8 направлениях, останавливаемый
-- листвой но не чем-то твёрдым, в достаточном количестве из них (тот же тест который использует зрение охраны, так что
-- значок и что они видят согласованы). Не пока ты бежишь (листва не прячет бегущего).
local bush = { at = 0, on = false, out = 100 }
local function in_bush(me)
	local x, y, z = pos(me)
	if x == nil then
		return false
	end
	local ok, v = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", me)
	if ok and type(v) == "number" and v > STEALTH.C.run_speed then
		return false
	end
	local n = STEALTH.leaves(x, y, z, STEALTH.C.stand, CONFIG.bush_reach)
	return n >= CONFIG.bush_sides, n
end
local function bushes(me, clock, dt, contract)
	if not CONFIG.bush then
		return
	end
	if not bush.on then
		bush.out += dt
	end
	if clock < bush.at then
		return
	end
	bush.at = clock + CONFIG.bush_every
	local now, n = in_bush(me)
	if now ~= bush.on then
		log(now and string.format("в кустах: листва на %d из 8 сторон", n or 0) or "вне кустов")
	end
	if now and not bush.on then
		if bush.out >= (contract and CONFIG.bush_again or CONFIG.bush_again_off) then
			note("СКРЫТ", "В КУСТАХ", "leaf")
		end
		bush.out = 0
	end
	bush.on = now
end

-- ---- SVIBOK i MONETA ------------------------------------------------------------------------------
local lure_at = -100
local was = {}
local function edge(name, now)
	local hit = now and not was[name]
	was[name] = now
	return hit
end
local function lures(me, clock)
	local w = edge("whistle", held(CONFIG.whistle_key) or held(CONFIG.whistle_pad))
	local c = edge("coin", held(CONFIG.coin_key) or held(CONFIG.coin_pad))
	if not (w or c) or #guards == 0 or clock < lure_at + CONFIG.wait then
		return
	end
	local x, y, z = pos(me)
	if x == nil then
		return
	end
	lure_at = clock
	if w then
		lure_asked = "Ты свистишь."
		pcall(vise.events.emit, "contractor_lure", { x = x, y = y, z = z, r = CONFIG.whistle_reach })
		return
	end
	-- Монета: туда куда камера смотрит (её курс, градусы от севера, против часовой).
	local ok, _, _, rz = pcall(N, "CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
	if not ok or type(rz) ~= "number" then
		return
	end
	local a = math.rad(rz)
	lure_asked = "Ты швыряешь монету."
	pcall(vise.events.emit, "contractor_lure", { x = x - math.sin(a) * CONFIG.coin_throw, y = y + math.cos(a) * CONFIG.coin_throw,
		z = z, r = CONFIG.coin_reach })
end

-- ---- Lezhya ---------------------------------------------------------------------------------------
local PRONE, prone_err = nil, false
if CONFIG.prone then
	local okr, lib = pcall(require, "contractor_prone")
	if okr and type(lib) == "table" then
		PRONE = lib
		PRONE.say = function(text)
			tip(text, 3)
		end
	else
		log("lib\\contractor_prone.luau отсутствует: нет лёжа (" .. tostring(lib) .. ")")
	end
end

-- ---- Каждый тик ----------------------------------------------------------------------------------
local clock, look_at = 0, 0
-- Игра не даёт тебе взять здесь оружие (безопасное место: она выключает твой выбор оружия;
-- scripts\.disabled\open_access.luau читает это так же: ты, и 0).
local unarmed_here = false
local function no_weapons_here(me)
	if not CONFIG.no_weapons then
		return false
	end
	return ask("WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED", "h,u32->b", me, 0)
end
vise.on_tick(function(dt)
	dt = (type(dt) == "number" and dt > 0 and dt < 1) and dt or 1 / 30
	clock += dt
	if STEALTH == nil then
		return
	end
	local contract = mark ~= nil or #guards > 0
	if not contract and not CONFIG.anyone then
		if prompt ~= nil then
			prompt_off()
		end
		return
	end
	STEALTH.tick(dt)
	local ok, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok or not valid(me) then
		return
	end
	if PRONE ~= nil then
		local okp, why = pcall(PRONE.tick, dt, me, edge("prone", held(CONFIG.prone_key) or held(CONFIG.prone_pad)))
		if not okp and not prone_err then
			prone_err = true
			log("лёжа остановлено: " .. tostring(why))
		end
	end
	local look = clock >= look_at
	if look then
		look_at = clock + 0.2
		if mark ~= nil and not exists(mark) and #guards == 0 then
			mark = nil
			return
		end
	end
	if ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", me, false) then
		prompt_off()
		blow = nil
		return
	end
	scan(me, clock)
	if doubt ~= nil and clock >= doubt.at then
		local t = doubt.t
		doubt = nil
		if exists(t) and not dead(t) then
			unkillable[t] = true
			prompt_off()
			log("игра не дала им умереть (она их защищает): ASSASSINATE на них больше нет (модель "
				.. tostring(STORY ~= nil and STORY.key(t) or "?") .. ")")
		end
	end
	if look then
		local was = unarmed_here
		unarmed_here = no_weapons_here(me)
		if unarmed_here ~= was then
			log(unarmed_here and "здесь нет оружия: ASSASSINATE выключен" or "оружие снова разрешено: ASSASSINATE вернулся")
		end
	end
	if unarmed_here and blow == nil then
		prompt_off()
	else
		assassinate(me, look, clock)
	end
	hiding(me, clock)
	if contract then
		lures(me, clock)
	end
	bushes(me, clock, dt, contract)
end)

log("загружено: подберись сзади к любому кто тебя не заметил для ASSASSINATE; неси тело в кусты или отправляй в воду чтобы спрятать; на контракте H свистит и J швыряет монету")
