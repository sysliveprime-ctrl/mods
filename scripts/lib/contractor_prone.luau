-- lib\contractor_prone.luau (The Contractor): лечь, поползти и снова встать; с плагином
-- contractor-prone.asi — держать и стрелять из оружия лёжа.
--
-- Благодарность: лёжа и стрельба лёжа взяты из «worldsmith by worldsmithh», в издании Zyder's prone
-- (GPL-3.0-or-later; licenses\WORLDSMITH-NOTICE.md). Взято из того источника: три стойки игры и
-- скриптовый вызов, который спрашивает движение человека для стойки (скрипты самой игры просят только
-- стоя и пригнувшись), путь вниз через пригибание, тайминги ниже, удержание огня пока тело движется,
-- прицел, данных раньше перезарядки, и три места в коде игры, которые меняет плагин. Написано заново
-- здесь для VISE.
--
-- Игра сама делает и укладывание, и ползание, и подъём: отсюда ничего не анимируется. Используется
-- contractor_moves.luau, который читает кнопки и вызывает P.tick каждый тик.
local P = {}
local N = vise.native.call
function P.use(f)   -- (офлайн-тесты подкладывают свой мир сюда)
	N = f
end

P.C = {
	way = "crouch",        -- "crouch": сначала пригнуться и лёжа оттуда (так игра всегда проигрывала своё
	                       -- укладывание); "straight": лёжа запрошено прямо из стояния
	crouch_within = 0.9,   -- секунд может занять предварительное пригибание, прежде чем лёжа запросят всё равно
	ask_again = 0.15,      -- секунд между двумя запросами, пока игра не подчинилась,
	most_asks = 4,         -- и сколько максимум (только если стойка тем временем сменилась на другую)
	sync = 1.6,            -- секунд, после которых игре сказано переключиться сразу (её самое долгое укладывание: 1.4)
	shot_window = 22,      -- секунд после выстрела, в течение которых прямое укладывание игрой не проигрывается,
	shot_sync = 0.1,       -- так что ей сказано переключиться сразу так скоро
	give_up = 3.0,         -- секунд, после которых не случившееся укладывание бросается
	press_drop = 0.4,      -- секунд в укладывании, в течение которых второе нажатие — подскок
	lie_settle = 0.2,      -- секунд лёжа, прежде чем нажатие снова поднимает
	fire_hold = 0.4,       -- секунд после того как тело легло или встало, в течение которых прицел и огонь ещё удержаны
	up_settle = 0.4,       -- секунд после подъёма, прежде чем следующее нажатие считается
	force_up = 4.0,        -- секунд лёжа после просьбы встать, прежде чем игре сказано встать сразу
	hold_fire = true,      -- прицел и огонь удерживаются от игры пока ты ложишься или встаёшь
	weapons = true,        -- оружие остаётся в руках и работает лёжа (нужен contractor-prone.asi)
	item_key = 0x9E,       -- коды клавиш, которые Windows и помощник не используют: запрос их сообщает плагину
	use_key = 0x9F,        -- открыть свои изменения (он закрывает их сам когда запрос прекращается)
	trigger = 0.1,         -- насколько нажата кнопка огня считается желаемой,
	aim_linger = 0.7,      -- и секунд прицел, данных с ней, держится после отпускания курка
	zoom = "snipers",      -- какое оружие сохраняет зум лёжа: "snipers" (оптика), "all", "none".
	                       -- Ближний прицел другого оружия не имеет позы лёжа: руки принимают стоячую.
	reload_aim = true,     -- перезарядка, запрошенная без прицела: прицел данных сначала (перезарядка лёжа)
	reload_keys = { { 0x52 }, { 0xC4 } },   -- кнопка перезарядки: R, или B / Круг на геймпаде
	aim_settles = 0.12,    -- секунд игре оставляют взять прицел, прежде чем перезарядка запрошена,
	ask_reload = 0.2,      -- секунд между двумя запросами,
	caught_wait = 0.9,     -- и секунд перезарядка ждётся, прежде чем прицел отдан обратно
	reload_most = 8,       -- секунд прицел, данных для перезарядки, хранится максимум
	debug = false,
}
local C = P.C

local STANDING, CROUCHING, PRONE = 0, 1, 2
local NAMES = { [0] = "standing", "crouching", "prone", "diving", "swimming", "none" }
-- Имена игры для её управлений, захешированные (input_aim, input_attack, input_reload, input_accurate_aim).
local AIM, ATTACK, RELOAD, ZOOM = 0xF84FA74F, 0x07CE1E61, 0xE30CD707, 0x406ADFAE

local s = { phase = "up" }
local clock = 0
P.say = nil   -- function(text): строка для игрока (ставится contractor_moves.luau)
P.key = function(c)   -- клавиша или кнопка, по её коду Windows (тесты подкладывают своё сюда)
	local ok, d = pcall(vise.input.is_key_down, c)
	return ok and d == true
end

local function log(text)
	pcall(vise.log, "contractor: prone: " .. text)
end
local function say(text)
	if type(P.say) == "function" then
		pcall(P.say, text)
	end
end
local function yes(name, sig, ...)
	local ok, r = pcall(N, name, sig, ...)
	return ok and (r == true or r == 1)
end
local function stance(me)
	local ok, r = pcall(N, "PED::_GET_PED_MODE", "h->i32", me)
	return (ok and type(r) == "number") and r or nil
end
local function name(st)
	return st ~= nil and (NAMES[st] or tostring(st)) or "unknown"
end
local function ask(me, st, at_once)
	return (pcall(N, "PED::_SET_PED_MODE_TYPE", "h,i32,b->", me, st, at_once == true))
end
local function down_key(list)
	for _, c in list do
		if not P.key(c) then
			return false
		end
	end
	return #list > 0
end
-- Плагин: true пока его изменение в коде игры. Без плагина клавиша — та, которую никто не может
-- нажать, так что это false и игра идёт по своим правилам.
local function beat(key)
	if not C.weapons then
		return false
	end
	return P.key(key) == true
end
local function off(control)
	pcall(N, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, false)
end

-- Почему лёжа нельзя запросить прямо сейчас, если что-то мешает.
local function blocked(me)
	if yes("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", me, false) or not yes("PED::IS_PED_ON_FOOT", "h->b", me) then
		return "not on foot"
	elseif yes("PED::IS_PED_DEAD_OR_DYING", "h,b->b", me, true) then
		return "dead or dying"
	elseif yes("PED::IS_PED_RAGDOLL", "h->b", me) then
		return "knocked over"
	elseif yes("PED::IS_PED_SWIMMING", "h->b", me) then
		return "swimming"
	elseif yes("PED::IS_PED_FALLING", "h->b", me) then
		return "falling"
	end
	return nil
end

local function finish(why)
	if C.debug or why ~= nil then
		log("over" .. (why ~= nil and (": " .. why) or ""))
	end
	s = { phase = "up", shot = s.shot }
end

local function stand(me, st)
	s.phase, s.since, s.forced, s.pending = "rising", clock, false, false
	s.aim_until, s.catch = nil, nil
	ask(me, STANDING)
	log("asked the game to stand from " .. name(st))
end

-- Что в руках, запрошено у игры раз для каждого оружия взятого в руки.
local kinds = {}
local function kind_of(me)
	local ok, w = pcall(N, "WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", me)
	if not ok or type(w) ~= "number" or w == 0 then
		return nil
	end
	local k = kinds[w]
	if k == nil then
		k = { weapon = w, sniper = yes("WEAPON::_IS_WEAPON_SNIPER", "u32->b", w), pistol = yes("WEAPON::IS_WEAPON_PISTOL", "u32->b", w) }
		k.zoom = C.zoom == "all" or (C.zoom == "snipers" and k.sniper)
		k.name = k.sniper and "a sniper rifle" or (k.pistol and "a pistol" or "another weapon")
		kinds[w] = k
	end
	return k
end

-- A gun lying down: the aim comes with the trigger and stays through a reload, so the game plays
-- its lying reload and not its standing one (chosen in the frame the reload begins).
local function guns(me)
	local k = kind_of(me)
	if k ~= nil and s.weapon ~= k.weapon then
		s.weapon = k.weapon
		log(string.format("in hand lying down: %s (0x%08x); its zoom is %s", k.name, k.weapon, k.zoom and "left to the game" or "kept back"))
	end
	if k == nil or not k.zoom then
		off(ZOOM)
	end
	local reloading = yes("PED::IS_PED_RELOADING", "h->b", me)
	local okv, v = pcall(N, "PAD::GET_CONTROL_NORMAL", "i32,u32->f32", 0, ATTACK)
	if okv and type(v) == "number" and v >= C.trigger then
		s.aim_until = math.max(s.aim_until or 0, clock + C.aim_linger)
	end
	if reloading then
		s.reload_from = s.reload_from or clock
		if clock - s.reload_from < C.reload_most then
			s.aim_until = math.max(s.aim_until or 0, clock + 0.15)
		end
	else
		s.reload_from = nil
	end
	if C.reload_aim then
		local okp, pid = pcall(N, "PLAYER::PLAYER_ID", "->i32")
		local aiming = okp and yes("PLAYER::IS_PLAYER_FREE_AIMING", "i32->b", pid)
		s.doing = (aiming and "aiming" or "not aiming") .. (reloading and ", reloading" or "")
			.. ((okv and type(v) == "number" and v >= C.trigger) and ", firing" or "")
		local pressed = false
		for _, keys in C.reload_keys do
			pressed = pressed or down_key(keys)
		end
		local hit = pressed and not s.reload_was
		s.reload_was = pressed
		if s.catch ~= nil then
			off(RELOAD)
			s.aim_until = math.max(s.aim_until or 0, clock + 0.2)
			if reloading or clock - s.catch > C.caught_wait then
				s.catch = nil
			elseif clock - s.catch >= C.aim_settles and clock >= (s.reload_ask or 0) then
				s.reload_ask = clock + C.ask_reload
				pcall(N, "WEAPON::MAKE_PED_RELOAD", "h->b", me)
			end
		elseif not aiming and not reloading and (s.aim_until or 0) <= clock then
			off(RELOAD)
			if hit then
				s.catch, s.reload_ask = clock, 0
				s.aim_until = clock + 0.2
			end
		end
	end
	if (s.aim_until or 0) > clock then
		pcall(N, "PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, AIM, 1.0)
	end
end

-- Whether the player lies prone (by this file's count), and the step it is at.
function P.lying()
	return s.phase == "prone"
end
function P.phase()
	return s.phase
end

-- Every tick. `me`: the player; `pressed`: the prone button went down in this tick.
function P.tick(dt, me, pressed)
	clock += dt
	if yes("PED::IS_PED_SHOOTING", "h->b", me) then
		s.shot = clock
	end
	local ph = s.phase
	if ph == "up" and not pressed then
		return
	end
	local st = stance(me)
	local moving = ph == "down" or ph == "rising" or ph == "settle"
		or (ph == "prone" and s.lie_at ~= nil and clock - s.lie_at < C.fire_hold)
	if C.hold_fire and moving then
		off(AIM)
		off(ATTACK)
	end
	-- The plugin's first change (held things do not stand you up) from the first asking until you are up.
	if ph ~= "up" and ph ~= "settle" then
		s.item = beat(C.item_key)
	end

	if ph == "up" then
		if st == nil then
			log("the game has no stance call here: nothing asked")
			return
		end
		local why = blocked(me)
		if why ~= nil then
			log("not asked for: " .. why)
			say("Сейчас нельзя лечь.")
			return
		end
		if st == PRONE then
			return stand(me, st)
		end
		local straight = C.way ~= "crouch" or st ~= STANDING
		s = { phase = "down", shot = s.shot, from = st, straight = straight, since = clock, asked = clock,
			asks = straight and 1 or 0, prone_at = straight and clock or nil, at_ask = st }
		s.item = beat(C.item_key)
		ask(me, straight and PRONE or CROUCHING)
		log(string.format("asked the game for %s from %s; guns lying down: %s", straight and "prone" or "a crouch first",
			name(st), s.item and "on" or (C.weapons and "off (no plugin)" or "off")))
	elseif ph == "down" then
		if blocked(me) ~= nil then
			return finish("the way down was cut short (" .. tostring(blocked(me)) .. ")")
		end
		if pressed and clock - s.since >= C.press_drop then
			s.pending = true   -- gets you up once you are down
		end
		if s.asks == 0 then
			if st == CROUCHING or clock - s.asked > C.crouch_within then
				ask(me, PRONE)
				s.asks, s.asked, s.prone_at, s.at_ask = 1, clock, clock, st
			end
		elseif st == PRONE then
			log(string.format("the game took it after %.2f s (asked %d times%s)", clock - s.since, s.asks,
				s.retried and ", the last at once" or ""))
			s.phase, s.lie_at = "prone", clock
		elseif s.straight and s.from == STANDING and st == CROUCHING and not s.yielded then
			-- Asked straight, the game began a crouch by itself: prone is asked for from that crouch.
			s.yielded = true
			ask(me, PRONE)
			s.asks, s.asked, s.at_ask = s.asks + 1, clock, st
		elseif not s.retried and clock - s.prone_at >= ((s.straight and s.from == STANDING and s.shot ~= nil
			and clock - s.shot < C.shot_window) and C.shot_sync or C.sync) then
			s.retried = true
			ask(me, PRONE, true)
		elseif clock - s.prone_at > C.give_up then
			if st ~= STANDING then
				ask(me, STANDING)
			end
			local armed = yes("WEAPON::IS_PED_ARMED", "h,i32->b", me, 7)
			say((armed and not s.item) and "Убери оружие чтобы лечь." or "Здесь нельзя лечь.")
			finish("the game did not take it: stance " .. name(st))
		elseif not s.retried and s.asks < C.most_asks and clock - s.asked > C.ask_again and st ~= s.at_ask then
			-- Something else asked for another stance meanwhile: prone is asked for again.
			ask(me, PRONE)
			s.asks, s.asked, s.at_ask = s.asks + 1, clock, st
		end
	elseif ph == "prone" then
		if st ~= PRONE then
			log(string.format("the game ended it after %.1f s: stance now %s; guns lying down %s%s", clock - s.lie_at, name(st),
				s.use and "on" or (s.item and "half on" or "off"), s.doing ~= nil and ("; last seen " .. s.doing) or ""))
			s.phase, s.since = "settle", clock
			return
		end
		if (pressed or s.pending) and clock - s.lie_at >= C.lie_settle then
			return stand(me, st)
		end
		-- The plugin's other two changes (a lying person may use what they hold; the aim button
		-- does not ask for a crouch) only while lying.
		local use = s.item and beat(C.use_key)
		if use ~= s.use then
			s.use = use
			log("guns lying down: " .. (use and "on (the plugin has made its changes)" or (C.weapons and "off (the plugin does not answer)" or "off")))
		end
		if use and yes("WEAPON::IS_PED_ARMED", "h,i32->b", me, 4) then
			guns(me)
		else
			s.doing, s.weapon = nil, nil
		end
	elseif ph == "rising" then
		if blocked(me) ~= nil then
			return finish()
		end
		if st ~= PRONE then
			log(string.format("up after %.2f s, stance now %s", clock - s.since, name(st)))
			s.phase, s.since = "settle", clock
		elseif not s.forced and clock - s.since >= C.force_up then
			s.forced = true
			ask(me, STANDING, true)
			log("still prone: asked the game to stand at once")
		elseif s.forced and clock - s.since >= C.force_up + 1.5 then
			log("the game does not stand you up: prone goes on")
			s.phase, s.lie_at = "prone", clock
		end
	elseif ph == "settle" then
		if clock - s.since >= C.up_settle then
			finish()
		end
	end
end

return P
