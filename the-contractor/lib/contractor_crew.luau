-- Люди и машины The Contractor (scripts\contractor.luau): цели, их охрана, экипажи на встречах и машины,
-- сделаны для контракта со своим спавном VISE 0.5.0 (VISE::_CREATE_PED и VISE::_CREATE_VEHICLE: ключ
-- модели, место и курс в радианах; игра отвечает 1 и новый появляется через мгновение, потом он
-- находится по своей модели, как делает библиотека npc_director VISE), отслеживаются и убираются когда
-- контракт кончается. Если спавн не работает, ничего не ломается: основной скрипт выбирает свою цель
-- из толпы.
--
-- Охрана (охранение): они ходят с целью и следят за тобой. Подойдёшь слишком близко без маскировки —
-- предупредят; продолжайшь идти, целишься в цель на их виду, или начинаешь драку — они бросаются на тебя
-- пока цель убегает. Одежда охранника (contractor_cover.luau) позволяет ходить с ними, полицейская форма
-- подпускает ближе пока они спокойны; их старший видит насквозь любую маскировку вовремя. Найденные тела
-- ставят их в тревогу и цель перемещается.
-- После правки сохрани и contractor.luau чтобы он перезагрузился вместе с этим файлом.
local C = {
	-- РЕЖИМ ДЕМО, для съёмки: true даёт каждому файлу кроме крыш двух охранников или больше
	-- (читает lib\contractor_files.luau), и охранник обходит периметр один примерно каждые 20 секунд
	-- вместо каждой минуты. С Люцией, женщина в охране — та которая ходит. Сохрани contractor.luau
	-- после изменения, чтобы всё перезагрузилось.
	demo = false,
	load_wait = 6,      -- секунд модель может загружаться
	find_wait = 12,     -- и новый появляется (5 было мало: 4-5 с каждый при полной нагрузке, 16 дек)
	look_every = 0.25,  -- секунд между проверками на нового (каждая проверка просит игру искать
	                    -- зону: каждый кадр было слишком много для медленных ПК, 16 дек 2026)
	share_models = 2,   -- максимум столько разных моделей среди людей одной роли (охрана,
	                    -- экипаж): каждая новая модель больше для игры загрузить и нарисовать в первый раз
	find_radius = 6,    -- метров от своего места ищется
	delete_far = 60,    -- в конце, что дальше этого от тебя убирается; ближе
	                    -- люди занимаются своим днём (и игра очистит их позже)
	close = 7,          -- метров от цели охрана не пустит без маскировки
	warn_after = 2.0,   -- секунд замечен так близко прежде чем предупредят
	turn_after = 3.0,   -- и секунд ещё, всё так близко, прежде чем достанут
	near_fade = 0.5,    -- как быстро это спадает когда никто из них тебя не видит (секунд в секунду)
	native_near = 35,   -- собственное обнаружение игры (охрана с native = true): охранники — твои
	                    -- враги для игры с этого количества метров, так что это игра замечает тебя
	sight = 30,         -- метров в пределах которых они видят что ты целишься в цель
	arm = false,        -- дать охране полицейский набор (WEAPON::_GIVE_WEAPON_COLLECTION_TO_PED):
	                    -- игра зависла в первый раз когда это запустили (13 дек 2026), так что выключено
	body_sight = 22,    -- метров в пределах которых цель или охранник видит тело
	alert_for = 120,    -- секунд охрана остаётся в тревоге после найденного тела
	patrol_every = 55,  -- секунд (примерно) между прогулками одного охранника по периметру,
	patrol_far = 22,    -- насколько далеко от цели он уходит,
	patrol_for = 28,    -- и на сколько
	demo_every = 20,    -- секунд между прогулками в режиме демо
	notice = 15,        -- метров в пределах которых охранник замечает что ты делаешь
	running = 0.35,     -- подозрение в секунду за бег на их виду,
	raised = 0.9,       -- поднятое оружие,
	over = 0.6,         -- стоишь над телом
	lead_reach = 10,    -- метров в пределах которых их старший приглядывается к маскировке,
	lead_rate = 0.3,    -- как быстро он видит её насквозь (секунда, вблизи),
	calm_down = 0.1,    -- и как быстро подозрение спадает когда они ничего не видят
	vip_close = 3.0,    -- на вечеринке на борту: метров от цели гость не может задерживаться,
	vip_rate = 0.14,    -- как быстро охрана замечает того кто это делает (секунда),
	lead_close = 3.5,   -- и метров от их старшего чужой в форме охраны замечен
	guest_close = 2.5,  -- на вечеринке: метров от одного из их охраны гость (купальник, праздничная одежда) приглядывается,
	guest_rate = 0.22,  -- и как быстро он видит что ты не их гость (секунда)
	lure_for = 18,      -- секунд охранник смотрит в свисток или монету прежде чем вернуться
	witness = 6,        -- метров от кого-то падающего в пределах которых охранник видящий ТЕБЯ знает что это ты
}

local N = vise.native.call
local TAG = "contractor: crew: "
local STEALTH = require("contractor_stealth")   -- кто что видит: конусы зрения, стены, кусты
local function use(f)   -- (офлайн-тесты подкладывают свой мир сюда)
	N = f
	STEALTH.use(f)
end

local M = { C = C, use = use }
if C.demo then
	vise.log(TAG .. "РЕЖИМ ДЕМО: два охранника или больше на каждом файле, обход периметра каждые " .. C.demo_every .. " с")
end

-- Ключи моделей (64-битные, как их знает игра; имена из Menyoo).
M.MARKS = {
	plain = { "0x13BB5F7616899F6D", "0xF8BC61E07CA8A431", "0x2A183FEB65E84A8C" },   -- молодые местные
	suit = { "0x37E46824DE0001A9", "0x05FE32FB3876D61D" },                          -- деловой костюм (М, Ж)
	rich = { "0x69BE63292F881387", "0xBE1A87B5EF38F084", "0xA2EFDCFD54060A34", "0xFD8BE3600D59CC8B" },
	night = { "0x4754418711B410C1", "0xF445696978A971D6" },                         -- клубный VIP, яхт-клуб (Ж)
	cartel = { "0x981AF9CDFF8A08EC" },                                              -- отель картеля (М)
	guard = { "0x0F020235CF8C75C3", "0x51048E72E85EB5C5" },                         -- охранник, как цель
}
M.GUARDS = {
	security = { "0x0F020235CF8C75C3", "0x7A0560E1931C1ECE", "0x6D7137FE5BA42A8B" },
	escort = { "0x4A492270AE764890", "0x4A5FBDC56F8AAE85", "0x3B0B638338D40714" },
	cartel = { "0x108784DACF931E96", "0xC6B3819144CF441A", "0xB4CF8F8E15A66567" },
}
-- Когда играет Люция, одна женщина в охране (CONFIG.women_guards), чтобы ей было что снять.
M.WOMEN = {
	security = { "0x15F5FCD02A72293B" },  -- Охранник (Ж), как у мужчин s_m_x_aa_securityguard_00
	escort = { "0x19C1DCF503E4D576" },    -- Охранник банка (Ж)
	cartel = { "0xD507B1E6ED90A635" },    -- Банда Гвардиа (Ж)
}

-- Женские модели (одна женщина в охране сохраняет свою).
local WOMAN = {}
for _, l in M.WOMEN do
	for _, m in l do
		WOMAN[m] = true
	end
end

-- Хендл как текст для шины событий (хендлы — 16 сырых байт).
function M.hex(h)
	return (string.gsub(h, ".", function(ch)
		return string.format("%02x", string.byte(ch))
	end))
end
M.CARS = {
	open = { "0xE35F4C932B2E9C3F", "0x30034415462A23E1" },                          -- Windsor Drop, Vigero ZX кабриолет
	fast = { "0x4892BE1F9E76DE37", "0x541613F9417C82BA", "0xEAAF21F38026627D", "0x503D4B6178ED53FF" },
	suv = { "0xAC66DA55BED1EB5F", "0x40992EE4E6B8203D", "0xE10EC77986103679", "0x2E0B7176D1978A5C", "0x4BAA0F622BBAB2AD" },
}
M.LOADOUT, M.REASON = 0xADBC0C67, 0x066532DD   -- lo_police_officer, LoadOut (as VISE's npc_director)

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
local function pos(h)
	local ok, x, y, z = pcall(N, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
	if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
		return x, y, z
	end
	return nil
end
-- Ключ модели как "0x" и 16 заглавных шестнадцатеричных цифр.
local function key(v)
	if type(v) == "string" and string.match(v, "^0[xX]%x+$") then
		local hex = string.upper(string.sub(v, 3))
		return "0x" .. string.rep("0", 16 - #hex) .. hex
	elseif type(v) == "number" then
		return string.format("0x%016X", math.floor(v))
	end
	return nil
end

M.yes, M.valid, M.exists, M.dead, M.pos = yes, valid, exists, dead, pos

function M.pick(list, n)
	return list[((n or math.random(#list)) - 1) % #list + 1]
end

-- Спавн работает здесь: VISE 0.5.0 или новее, и его спавн не выключен.
function M.available()
	return vise.native.resolve("VISE::_CREATE_PED") ~= nil
end

-- Проходимая точка около x, y, z (или сама эта точка).
function M.ground(x, y, z, reach)
	local ok, nx, ny, nz = pcall(N, "PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, reach or 8.0, 3)
	if ok and type(nz) == "number" and not (nx == 0 and ny == 0) and (nx - x) ^ 2 + (ny - y) ^ 2 < (reach or 8) ^ 2 * 4 then
		return nx, ny, nz
	end
	return x, y, z
end

function M.on_road(x, y, z)
	return ask("PATH::IS_POINT_ON_ROAD", "v3->b", x, y, z)
end

-- ---- Приказы ----------------------------------------------------------------------------------
function M.hold(h)
	pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
end
function M.arm(h)
	if not C.arm then
		return
	end
	pcall(N, "WEAPON::_GIVE_WEAPON_COLLECTION_TO_PED", "h,u32,u32->", h, M.LOADOUT, M.REASON)
end
function M.armour(h, amount)
	for zone = 0, 5 do
		pcall(N, "PED::_FORCE_SET_PED_ARMOUR_ON_BODY_PART", "h,f32,i32,b->", h, amount, zone, false)
	end
end
-- Ходит около `r` метров от точки, останавливаясь время от времени (вызов npc_director VISE).
function M.stroll(h, x, y, z, r)
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
	return pcall(N, "TASK::TASK_WANDER_IN_AREA", "h,v3,f32,f32,f32,b->", h, x, y, z, r, 2.0, 6.0, false)
end
function M.wander(h)
	pcall(N, "TASK::TASK_WANDER_STANDARD", "h,f32,i32->", h, 10.0, 0)
end
function M.stand(h, ms)
	pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", h, ms)
end
-- Держит `ox` метров сбоку и `oy` метров позади или впереди лидера.
function M.escort(h, leader, ox, oy)
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
	return pcall(N, "TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY", "h,h,v3,f32,i32,f32,b,b,b,b,b->", h, leader, ox, oy, 0.0,
		1.0, -1, 1.5, true, false, false, false, false)
end
function M.face(h, other, ms)
	pcall(N, "TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32,f32,f32,f32->", h, other, ms or 3000, 0, 0, 0)
end
-- Дерётся с `target` (вызов npc_director VISE, реакция на угрозу 16).
function M.attack(h, target)
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
	pcall(N, "TASK::TASK_COMBAT_PED", "h,h,u32,i32,i32,i32->", h, target, 0, 16, 0, 0)
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
end
function M.flee(h, from)
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
	pcall(N, "TASK::TASK_FLEE_PED", "h,h,i32,u64->", h, from, 0, "0x0000000000000000")
end
-- Маршрут к розовому кругу контракта, цветом самого круга (решение пользователя, 20 дек 2026:
-- розовый, не синяя точка маршрута которую заменяет своя точка игрока). MAP::_PLAYER_ADD_ROUTE_TO_BLIP (0, 
-- блип; прочитано из кода игры, как destination.set_blip у VISE). Делит маршрут игрока с точкой маршрута 
-- карты: своя точка берёт верх, и когда она исчезает (сброшена или достигнута) маршрут к кругу 
-- возвращается. MAP::IS_WAYPOINT_ACTIVE и _GET_WAYPOINT_COORDS различают их. Вызывается каждый тик с 
-- кругом (nil: нет) и часами.
M.rt = nil
local function route_add(r)
	pcall(N, "MAP::_PLAYER_ADD_ROUTE_TO_BLIP", "i32,i32->", 0, r.blip)
	r.added = (r.added or 0) + 1
	if r.added <= 3 then
		vise.log(TAG .. string.format("route to the pink circle at %.0f, %.0f (blip %d)", r.x, r.y, r.blip))
	end
end
function M.route(blip, x, y, clock)
	local r = M.rt
	if type(blip) ~= "number" or blip == 0 or type(x) ~= "number" or type(y) ~= "number" then
		if r ~= nil then
			if not r.theirs then
				pcall(N, "MAP::SET_WAYPOINT_OFF", "->")
			end
			M.rt = nil
		end
		return
	end
	if r == nil or r.blip ~= blip then
		r = { blip = blip, x = x, y = y, next = clock + 2 }
		M.rt = r
		route_add(r)
		return
	end
	if clock < r.next then
		return
	end
	r.next = clock + 2
	local on = ask("MAP::IS_WAYPOINT_ACTIVE", "->b")
	local ok, wx, wy = pcall(N, "MAP::_GET_WAYPOINT_COORDS", "->v3")
	local theirs = on and ok and type(wx) == "number" and type(wy) == "number"
		and (math.abs(wx - r.x) > 30 or math.abs(wy - r.y) > 30) or false
	if theirs ~= (r.theirs or false) then
		r.theirs = theirs
		vise.log(TAG .. (theirs and "a waypoint of your own: the route to the circle waits" or "the route to the circle is ours"))
	end
	if on then
		r.seen = true
	elseif r.seen then   -- (yours was cleared or reached, or ours was: the circle's route again)
		r.seen = false
		route_add(r)
	elseif not r.told then
		r.told = true
		vise.log(TAG .. "the route to the circle does not show as a waypoint")
	end
end
-- Into a car's front left seat, then off driving about; false when they are not in it.
function M.drive(h, car, speed)
	for _, seat in { -1, 0 } do
		pcall(N, "PED::SET_PED_INTO_VEHICLE", "h,h,i32->", h, car, seat)
		if ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false) then
			pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", car, true, true, false)
			pcall(N, "TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", h, car, speed or 12.0, 0, false)
			pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
			return true
		end
	end
	return false
end

local function delete(h)
	pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
	if ask("ENTITY::IS_ENTITY_A_PED", "h->b", h) then
		if pcall(N, "PED::DELETE_PED", "buf->", buffer.fromstring(h)) and not exists(h) then
			return
		end
	end
	pcall(N, "ENTITY::DELETE_ENTITY", "buf->", buffer.fromstring(h))
end
M.remove = function(h)   -- taken away now (made the script's first, so the game lets it go)
	delete(h)
	return not exists(h)
end
local function release(h)
	pcall(N, "ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", buffer.fromstring(h))
end

-- ---- A squad: what one contract made ----------------------------------------------------------
-- Each entry: { kind = "ped" | "car", role, model, x, y, z, hd (degrees), st = "load" | "find" |
-- "have" | "failed", h }. One is spawned at a time; tick it a few times a second.
local Squad = {}
Squad.__index = Squad

function M.squad(cars)
	return setmetatable({ list = {}, claimed = {}, cars = cars ~= false }, Squad)
end

function Squad:add(kind, role, model, x, y, z, hd, ready)
	if kind == "car" and not self.cars then
		return
	end
	model = key(model)
	if kind == "ped" and C.share_models > 0 and not WOMAN[model] then
		self.used = self.used or {}
		local used = self.used[role] or {}
		self.used[role] = used
		if not table.find(used, model) then
			if #used >= C.share_models then
				self.n = (self.n or 0) + 1
				model = used[(self.n - 1) % #used + 1]
			else
				table.insert(used, model)
			end
		end
	end
	local e = { kind = kind, role = role, model = model, x = x, y = y, z = z, hd = hd or 0, st = "load", ready = ready }
	table.insert(self.list, e)
	return e   -- e.aboard = true: on a boat's deck (not put down on the ground under it)
end

-- What was made is where it was asked for: a same-model ped or vehicle of the world's nearby is
-- not taken for it (peds within 2.5 m of the spot, cars 4 m, boats where they were looked for).
local function at_spot(e, h)
	local x, y = pos(h)
	local r = e.kind == "ped" and 2.5 or (e.boat and C.find_radius + 14 or 4)
	return x ~= nil and (x - e.x) ^ 2 + (y - e.y) ^ 2 <= r * r
end
local function model_of(h)
	local ok, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
	return ok and key(m) or nil
end
local function find(e, claimed, me)
	local h = nil
	local mine = nil   -- your own vehicle is never taken for one that was made
	if e.kind ~= "ped" and me ~= nil then
		local ok, v = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
		mine = ok and valid(v) and v or nil
	end
	if e.kind == "ped" then
		local out = buffer.create(16)
		local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b", e.x, e.y, e.z, C.find_radius,
			true, true, out, false, false, false, false)
		if ok and yes(found) then
			h = buffer.readstring(out, 0, 16)
		end
	else
		-- Its layout checked against the game's own code (its arguments: a point, a radius, a model key and
		-- flags). The flags pick the kind (checked by disassembly): 0 = cars, 0x2000 = boats (the game's
		-- types 9 to 11, VEHICLE::IS_THIS_MODEL_A_BOAT's), 0x1000 = helicopters, 0x4000 = planes. The low
		-- bits leave out some vehicles (not yet known which), so each of these is tried.
		if e.boat == nil then
			e.boat = ask("VEHICLE::IS_THIS_MODEL_A_BOAT", "u64->b", e.model)
		end
		-- (A model that is not a boat to the game is looked for as each kind in turn: a yacht may be
		-- something else to it.)
		-- One search a look, each kind of search in turn (all eight at once, every frame, was too much).
		local tries = {}
		for _, kind in (e.boat and { 0x2000 } or { 0, 0x7000 }) do
			for _, low in { 0, 0x2, 0x40, 0x42 } do
				table.insert(tries, kind + low)
			end
		end
		e.try = (e.try or 0) % #tries + 1
		local flags = tries[e.try]
		local ok, v = pcall(N, "VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", e.x, e.y, e.z,
			C.find_radius + (e.boat and 14 or 4), e.model, flags)
		if ok and valid(v) and v ~= me and v ~= mine and not claimed[v] and exists(v) and model_of(v) == e.model
			and at_spot(e, v) then
			h = v
			e.flags = flags
		end
	end
	if not valid(h) or h == me or h == mine or claimed[h] or not exists(h) or not at_spot(e, h) then
		return nil
	end
	return model_of(h) == e.model and h or nil
end

-- What vehicle is nearest a spot (any model; for the log when a car or boat is not found).
function M.near_note(e)
	local kind = e.boat and 0x2000 or 0
	local ok, v = pcall(N, "VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", e.x, e.y, e.z, 40, "0x0000000000000000", kind + 1)
	if not ok or not valid(v) or not exists(v) then
		return string.format(" (a %s: nothing of its kind within 40 m)", e.boat and "boat" or "car")
	end
	local okm, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", v)
	local x, y, z = M.pos(v)
	return string.format(" (a %s: nearest of its kind %s, %.0f m off, at height %.1f)", e.boat and "boat" or "car",
		okm and key(m) or "?", x and math.sqrt((x - e.x) ^ 2 + (y - e.y) ^ 2) or -1, z or 0)
end

function Squad:tick(clock, me)
	-- Каждая модель этой команде нужна запрошена сразу, так что они загружаются параллельно пока
	-- первая создаётся (не по одной по очереди), и снова каждые 2 с.
	if clock >= (self.ask_at or 0) then
		self.ask_at = clock + 2
		for _, e in self.list do
			if e.st == "load" then
				pcall(N, "STREAMING::REQUEST_MODEL", "u64->", e.model)
			end
		end
	end
	-- Создано, но не найдено вовремя: оно всё ещё может прийти, без отслеживания (вторая яхта). 
	-- Ищется каждые 2 с в течение минуты и убирается.
	for _, e in self.list do
		if e.st == "failed" and e.late ~= nil and clock >= (e.late_next or 0) then
			e.late_next = clock + 2
			local h = find(e, self.claimed, me)
			if h ~= nil then
				e.late = nil
				delete(h)
				vise.log(string.format("%s%s %s came late: taken away", TAG, e.kind, e.role))
			elseif clock > e.late then
				e.late = nil
			end
		end
	end
	for _, e in self.list do
		if e.st == "load" then
			if e.t == nil then
				e.t = clock
				pcall(N, "STREAMING::REQUEST_MODEL", "u64->", e.model)
			end
			local loaded = ask("STREAMING::HAS_MODEL_LOADED", "u64->b", e.model)
			if loaded or clock - e.t > C.load_wait then
				if not loaded then
					vise.log(string.format("%s%s %s %s: its model had not loaded after %d s, made anyway", TAG, e.kind,
						e.role, e.model, C.load_wait))
				end
				local native = e.kind == "ped" and "VISE::_CREATE_PED" or "VISE::_CREATE_VEHICLE"
				local ok, r = pcall(N, native, "u64,v3,f32->i32", e.model, e.x, e.y, e.z, math.rad(e.hd))
				if ok and r == 1 then
					e.st, e.t = "find", clock
				else
					e.st = "failed"
					vise.log(string.format("%s%s %s %s: not taken (%s)", TAG, e.kind, e.role, e.model, tostring(ok and r or "error")))
					pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", e.model)
				end
			end
			return
		elseif e.st == "find" then
			if clock < (e.look_at or 0) then
				return
			end
			e.look_at = clock + C.look_every
			local h = find(e, self.claimed, me)
			if h ~= nil then
				e.h, e.st = h, "have"
				self.claimed[h] = true
				pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
				if e.kind == "ped" then
					-- (игра теперь считает их людьми миссии, как людей сюжета: это говорит
					-- contractor_moves.luau что они наши, так что ASSASSINATE всё ещё показывается на них)
					pcall(vise.events.emit, "contractor_ours", M.hex(h))
					pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", h, true)
					pcall(N, "ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", h, 255, false)
					if not e.aboard then
						pcall(N, "ENTITY::PLACE_ENTITY_ON_GROUND_PROPERLY", "h,b->b", h, false)
					end
				end
				pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", e.model)
				vise.log(string.format("%s%s %s is there (%.1f s)%s", TAG, e.kind, e.role, clock - e.t,
					e.flags and string.format(", found with flags 0x%X", e.flags) or ""))
				if e.ready then
					pcall(e.ready, h)
				end
			elseif clock - e.t > C.find_wait then
				e.st, e.late = "failed", clock + 60
				pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", e.model)
				vise.log(string.format("%s%s %s %s: not found after %d s%s", TAG, e.kind, e.role, e.model, C.find_wait,
					e.kind == "car" and M.near_note(e) or ""))
			end
			return
		end
	end
end

-- Everyone of a role there (alive or not), in the order they were asked for.
function Squad:all(role)
	local out = {}
	for _, e in self.list do
		if e.role == role and e.st == "have" and exists(e.h) then
			table.insert(out, e.h)
		end
	end
	return out
end
function Squad:get(role)
	return self:all(role)[1]
end
-- Всё ещё создаётся: nil. Иначе пришёл ли хоть кто-то из роли.
function Squad:came(role)
	local any, busy = false, false
	for _, e in self.list do
		if e.role == role then
			busy = busy or e.st == "load" or e.st == "find"
			any = any or e.st == "have"
		end
	end
	if busy then
		return nil
	end
	return any
end
function Squad:busy()
	for _, e in self.list do
		if e.st == "load" or e.st == "find" then
			return true
		end
	end
	return false
end

-- Контракт кончился: далёкое уходит, близкие люди расходятся, остальное снова у игры.
-- `keep`: хендл оставленный в покое (основной скрипт отпускает цель сам).
function Squad:clear(px, py, keep)
	for _, e in self.list do
		local h = e.h
		if e.st == "have" and h ~= keep and exists(h) then
			local x, y = pos(h)
			local far = x == nil or (x - px) ^ 2 + (y - py) ^ 2 > C.delete_far ^ 2
			if e.sweep and x ~= nil and (x - px) ^ 2 + (y - py) ^ 2 > 30 ^ 2 then
				far = true   -- a yacht goes unless you are on it (or right by it)
			end
			if e.kind == "car" then
				pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, false)   -- a moored party boat floats again
			end
			if far then
				delete(h)
			else
				if e.kind == "ped" and not dead(h) and not e.aboard and not ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", h, false) then
					pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, false)
					pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, false)
					M.wander(h)
				end
				release(h)
			end
		elseif e.st == "load" or e.st == "find" or (e.st == "failed" and e.late ~= nil) then
			if e.st ~= "load" then
				local late = find(e, self.claimed, nil)
				if late ~= nil then
					delete(late)
				end
			end
			pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", e.model)
		end
		e.st = "gone"
	end
end

-- Что охрана видит о тебе: твоя одежда (роль), бег, поднятое оружие (raised), стоишь над
-- телом (твоим, или охранника).
function M.you(me, px, py, pz, bodies, detail, role, raised, run_speed)
	local function near(b)
		if not exists(b) or M.hidden[b] then
			return false
		end
		local x, y, z = pos(b)
		return x ~= nil and (x - px) ^ 2 + (y - py) ^ 2 + (z - pz) ^ 2 < 9
	end
	local over = false
	for _, b in bodies or {} do
		over = over or near(b)
	end
	for g in detail and detail.is_down or {} do
		over = over or near(g)
	end
	local ok, speed = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", me)
	return { role = role, raised = raised, over = over,
		running = ok and type(speed) == "number" and speed > run_speed and ask("PED::IS_PED_ON_FOOT", "h->b", me) }
end

-- ---- Охрана: телохранители цели ------------------------------------------------------
-- состояние: "calm" (спокойны), "wary" (насторожены, предупредили отойти), "alert" (тревога,
-- найдено тело: цель перемещена, все на взводе), "hostile" (враждебны, достают оружие; цель убегает).
--
-- Кого маскировка дурачит (роль, из contractor_cover.luau): "guard" (своя одежда охранника)
-- позволяет ходить с ними; "police" подпускает ближе пока они спокойны; "civilian" или "none"
-- — чужой, отгоняют. С двумя или больше телохранителями первый — их старший, силовики:
-- он знает своих и полицию что работает с ними, так что никакая маскировка не дурачит его
-- надолго. Быть замеченным делающим что-то странное (бег, поднятое оружие, стоишь над телом)
-- заполняет шкалу подозрения; заполнится, они видят тебя насквозь.
local Detail = {}
Detail.__index = Detail
M.hidden = {}      -- тела которые ты спрятал (говорит contractor_moves.luau): никто не находит
local LIVE = nil   -- охрана контракта, для свистка и монеты

-- Внизу: мёртв, или выключен, или на земле ранен (проверки которые использует скрипт маскировки). 
-- Спрашивается раз в человек в тик (Detail:tick очищает что сохранено).
local DOWN = {}
local function down(h)
	local v = DOWN[h]
	if v == nil then
		v = not exists(h) or dead(h) or ask("PED::WAS_PED_KNOCKED_OUT", "h->b", h) or ask("PED::IS_PED_INCAPACITATED", "h->b", h)
			or ask("PED::_IS_INCAPACITATED", "h,b,b->b", h, false, false) or ask("PED::_IN_DOWNED_MOTION_STATE", "h->b", h)
		-- (Никогда не TASK::IS_PED_IN_WRITHE: игра читает данные педа там без проверки, и на ком-то
		-- наполовину созданном или убираемом она падает и игра крашится вскоре после: 13 дек 2026.)
		DOWN[h] = v
	end
	return v
end
M.down = down

local function dist(a, b)
	local ax, ay, az = pos(a)
	local bx, by, bz = pos(b)
	if ax == nil or bx == nil then
		return 1e9
	end
	return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2 + ((az - bz) * 0.5) ^ 2)
end

-- На борту: внутри зоны яхты ({ x, y, z = её нижняя палуба, r }) и на её палубе.
function M.aboard(zone, h)
	local x, y, z = pos(h)
	-- (zone.drop: насколько ниже палубы ещё считается; палуба баржи низкая, так там ты должен быть на ней)
	return x ~= nil and (x - zone.x) ^ 2 + (y - zone.y) ^ 2 <= zone.r ^ 2 and z >= zone.z - (zone.drop or 1.5)
end

function M.detail(mark, guards)
	local d = setmetatable({ mark = mark, guards = guards, state = "calm", near = 0, warned_at = nil, sus = 0,
		lead = #guards >= 2 and guards[1] or nil, is_down = {}, found = {}, patrol_at = nil, away = nil,
		alert_left = 0, said = {} }, Detail)
	LIVE = d
	for i, g in guards do
		M.hold(g)
		M.arm(g)
		d:follow(i)
	end
	return d
end

-- Что текст контракта говорит о них.
function Detail:brief()
	return " " .. #self.guards .. (#self.guards == 1 and " телохранитель." or " телохранителя." or " охранника." or " охраны.")
end

function Detail:follow(i)
	local g = self.guards[i]
	-- Охранник в машине или лодке остаётся в ней (он едет с ней).
	if ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", g, false) then
		return
	end
	-- Охранник поставленный где-то (палуба яхты) держится своего поста.
	local p = self.posts and self.posts[g]
	if p ~= nil then
		if exists(g) and not down(g) then
			if p.stay then
				-- На лодке (нет земли для ходьбы для людей игры): он стоит свой пост.
				M.stand(g, 600000)
				if p.hd then
					pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", g, p.hd)
				end
			else
				M.stroll(g, p[1], p[2], p[3], 2)
			end
		end
		return
	end
	if exists(g) and not down(g) and exists(self.mark) then
		M.escort(g, self.mark, (i % 2 == 1) and 1.4 or -1.4, -1.2 - math.floor((i - 1) / 2) * 1.3)
	end
end

function Detail:alive()
	table.clear(DOWN)
	local n = 0
	for _, g in self.guards do
		if exists(g) and not down(g) then
			n += 1
		end
	end
	return n
end
-- Телохранителей убито (выключенные не считаются против тебя).
function Detail:killed()
	local n = 0
	for _, g in self.guards do
		if (self.died and self.died[g]) or (exists(g) and dead(g)) then
			n += 1
		end
	end
	return n
end
function Detail:total()
	return #self.guards
end

-- По прямой видимости (lib\contractor_stealth.luau): перед ними, ничего твёрдого между, нет листвы.
local function sees(g, other)
	return (STEALTH.sees(g, other))
end

-- Кто-то из охраны видит тебя: по прямой видимости, или по осведомлённости о тебе.
function Detail:seen_by(me)
	for _, g in self.guards do
		if exists(g) and not down(g) and sees(g, me) then
			return g
		end
	end
	return nil
end

-- Кто-то упал: охранник (или цель) который видит это происходящим, или видит тебя прямо рядом с ним.
function Detail:witness(victim, me)
	local close = dist(victim, me) < C.witness
	for _, g in { self.mark, table.unpack(self.guards) } do
		if g ~= victim and exists(g) and not down(g) and not dead(g)
			and (STEALTH.sees_body(g, victim) or (close and g ~= self.mark and sees(g, me))) then
			return g
		end
	end
	return nil
end

-- Свисток или монета на x, y, z: ближайший охранник внутри `r` метров от неё кто свободен приходит
-- посмотреть, отходя от своего поста. Возвращает сколько пришло (0 или 1).
function Detail:lure(x, y, z, r)
	if self.state == "hostile" or self.afloat or (self.zone ~= nil and not self.land) or self.away ~= nil then
		return 0
	end
	local best, bd = nil, r
	for i, g in self.guards do
		if exists(g) and not down(g) and not ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", g, false) then
			local gx, gy, gz = pos(g)
			local d = gx and math.sqrt((gx - x) ^ 2 + (gy - y) ^ 2 + (gz - z) ^ 2) or 1e9
			if d < bd and d > 1.5 then
				best, bd = i, d
			end
		end
	end
	if best == nil then
		return 0
	end
	local gx, gy, gz = M.ground(x, y, z, 4)
	M.stroll(self.guards[best], gx, gy, gz, 1.5)
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", self.guards[best], true)
	self.away = { i = best, left = C.lure_for, lure = true }
	vise.log(string.format("%soхранник приходит посмотреть (%.0f м)", TAG, bd))
	return 1
end

function Detail:turn(me, why)
	if self.state == "hostile" then
		return
	end
	self.state = "hostile"
	self.why = why
	vise.log(TAG .. "охрана достает оружие: " .. why)
	pcall(vise.events.emit, "contractor_blown", "охрана видела тебя насквозь и достала оружие")
	for _, g in self.guards do
		if exists(g) and not down(g) then
			M.attack(g, me)
		end
	end
	if exists(self.mark) and not dead(self.mark) and not ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", self.mark, false) then
		if self.zone ~= nil and self.zone.keep then
			M.stand(self.mark, 600000)   -- (баржа: бег это в воду и мимо контракта)
		else
			M.flee(self.mark, me)
		end
	end
end

-- Тело найдено: цель уводится от него, охрана остаётся на взводе какое-то время.
function Detail:alarm(body)
	self.state, self.alert_left, self.sus = "alert", C.alert_for, math.max(self.sus, 0.25)
	self:recall()
	if exists(self.mark) and not dead(self.mark) and exists(body) then
		if self.zone ~= nil then
			M.stand(self.mark, 600000)   -- на борту некуда идти: цель остаётся на месте
		elseif ask("PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", self.mark, false) then
			-- (в машине, заложник в твоей среди них: они остаются в ней)
		else
			M.flee(self.mark, body)
		end
		self.moved_at = 0
	end
end

-- Охранник отправленный вокруг зоны возвращается.
function Detail:recall()
	local a = self.away
	if a ~= nil then
		self.away = nil
		local g = self.guards[a.i]
		local p = self.posts and self.posts[g]
		if a.lure and p ~= nil and p.stay and exists(g) and not down(g) then
			M.stroll(g, p[1], p[2], p[3], 1.2)   -- (обратно к своему посту пешком)
		else
			self:follow(a.i)
		end
	end
end

-- Временами, когда всё спокойно, один телохранитель (никогда не старший) обходит периметр сам:
-- момент взять его и его одежду. Возвращает true когда один отправляется.
function Detail:patrol(dt)
	if self.away ~= nil then
		self.away.left -= dt
		local g = self.guards[self.away.i]
		if self.away.left <= 0 or not exists(g) or down(g) or self.state ~= "calm" then
			self:recall()
		end
		return false
	end
	if self.state ~= "calm" or #self.guards == 0 or self.zone ~= nil or self.afloat then
		self.patrol_at = nil
		return false
	end
	local every = C.demo and C.demo_every or C.patrol_every
	self.patrol_at = (self.patrol_at or every * (0.5 + math.random())) - dt
	if self.patrol_at > 0 then
		return false
	end
	self.patrol_at = every * (0.7 + math.random() * 0.6)
	local i = #self.guards
	local g = self.guards[i]
	if self.lead == g or not exists(g) or down(g) then
		return false
	end
	local mx, my, mz = pos(self.mark)
	if mx == nil then
		return false
	end
	local a = math.random() * math.pi * 2
	local r = C.patrol_far * (0.75 + math.random() * 0.5)
	local x, y, z = M.ground(mx + math.cos(a) * r, my + math.sin(a) * r, mz, 6)
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", g, true)
	M.stroll(g, x, y, z, 4)
	self.away = { i = i, left = C.patrol_for }
	vise.log(string.format("%soхранник обходит периметр, %.0f м от цели", TAG, r))
	return true
end

-- Пять раз в секунду. dist: метры от тебя до цели; aiming: ты целишься в цель;
-- you: { role = "guard" | "police" | "civilian" | "none", running, raised (оружие поднято), over
-- (стоишь над телом) }; bodies: другие люди которых ты положил. Возвращает "warn" один раз когда они
-- говорят отойти, "suspect" когда шкала проходит половину, "found" когда тело найдено,
-- "patrol" когда охранник уходит один, и "turn" один раз когда они достают оружие.
function Detail:tick(dt, me, d_mark, aiming, you, bodies)
	table.clear(DOWN)
	STEALTH.tick(dt)
	self.stat_t = (self.stat_t or 0) + dt
	if self.stat_t >= 120 then
		self.stat_t = 0
		vise.log(TAG .. STEALTH.stats())
	end
	if self.state == "hostile" or #self.guards == 0 then
		return nil
	end
	you = you or {}
	-- Тот кто отвернулся чтобы предупредить тебя возвращается к цели.
	if self.facing ~= nil then
		self.facing.left -= dt
		if self.facing.left <= 0 then
			self:follow(self.facing.i)
			self.facing = nil
		end
	end
	for _, g in self.guards do
		if ask("PED::IS_PED_IN_COMBAT", "h,h->b", g, me) then
			self:turn(me, "охранник в драке с тобой")
			return "turn"
		end
	end
	-- Охранник падает: замечен, они достают оружие; не замечен, он тело для них чтобы найти. Тот кто
	-- встаёт снова поднимает тревогу сам.
	self.down_t, self.up_t, self.died = self.down_t or {}, self.up_t or {}, self.died or {}
	for i, g in self.guards do
		local raw = not exists(g) or down(g)
		if exists(g) and dead(g) then
			self.died[g] = true
		end
		self.down_t[g] = raw and (self.down_t[g] or 0) + dt or 0
		self.up_t[g] = raw and 0 or (self.up_t[g] or 0) + dt
		local now = raw and (self.down_t[g] >= 1 or not exists(g) or dead(g))
		if self.is_down[g] then
			now = self.up_t[g] < 2
		end
		if now and not self.is_down[g] then
			self.is_down[g] = true
			if self.away and self.away.i == i then
				self.away = nil
			end
			if self:witness(g, me) then
				self:turn(me, "они видели охранника падающим")
				return "turn"
			end
			vise.log(TAG .. "охранник упал, не замечен")
		elseif not now and self.is_down[g] and not M.hidden[g] then
			self.is_down[g] = nil
			self.found[g] = true
			vise.log(TAG .. "охранник пришёл в себя и поднял тревогу")
			self:alarm(g)
			return "found"
		end
	end
	if self:alive() == 0 then
		return nil
	end
	if dead(self.mark) then
		if self:witness(self.mark, me) then
			self:turn(me, "цель упала у них на виду")
			return "turn"
		end
		return nil
	end
	-- Тела: их охранник, или любой кого ты положил, замеченный целью или охранником.
	local list = {}
	for g in self.is_down do
		table.insert(list, g)
	end
	for _, b in bodies or {} do
		table.insert(list, b)
	end
	self.body_t = (self.body_t or 0) + dt
	if self.body_t < 1 then
		list = {}
	else
		self.body_t = 0
	end
	for _, b in list do
		if not self.found[b] and not M.hidden[b] and exists(b) then
			for _, w in { self.mark, table.unpack(self.guards) } do
				if exists(w) and not down(w) then
					local far = dist(w, b)
					if far < C.body_sight and STEALTH.sees_body(w, b) then
						self.found[b] = true
						vise.log(string.format("%sтело найдено (%.0f м)", TAG, far))
						self:alarm(b)
						return "found"
					end
				end
			end
		end
	end
	if self.state == "alert" then
		self.alert_left -= dt
		if self.alert_left <= 0 then
			self.state = "calm"
		end
	end
	if aiming and d_mark < C.sight and self:seen_by(me) then
		self:turn(me, "ты достал оружие на цель")
		return "turn"
	end
	if self.state ~= "alert" and self:patrol(dt) then
		return "patrol"
	end
	-- Подозрение: что они видят тебя делать, и старший приглядывается к маскировке.
	local role = you.role or "none"
	local alert = self.state == "alert"
	-- На яхте (self.zone): одежда гостя тоже доверяется, и доверенная маскировка не привлекает
	-- близкого взгляда старшего; только то что ты делаёшь выдаёт тебя.
	local zone = self.zone
	local trusted = role == "guard" or (zone ~= nil and role == "guest") or (role == "police" and not alert)
	local g = self:seen_by(me)
	local was = self.sus
	local rise = 0
	if g ~= nil and dist(g, me) < C.notice then
		if you.running then
			rise += C.running
		end
		if you.raised then
			rise += C.raised
		end
		if you.over then
			rise += C.over
		end
	end
	-- На вечеринке на борту, маскировка всё ещё имеет свои пределы: гость который торчит прямо рядом с
	-- целью замечен, и их старший знает своих, так что форма охраны не стоит прямо рядом с ним
	-- надолго.
	if zone ~= nil and g ~= nil and role == "guest" and d_mark < C.vip_close then
		rise += C.vip_rate
	end
	-- Гость также не стоит прямо рядом с их охраной: вблизи охранник знает кого пустили.
	local by_guard = false
	if zone ~= nil and role == "guest" then
		for _, w in self.guards do
			if exists(w) and not down(w) and dist(w, me) < C.guest_close and sees(w, me) then
				by_guard = true
				break
			end
		end
		if by_guard then
			rise += C.guest_rate
		end
	end
	local lead = self.lead
	if zone ~= nil and role == "guard" and lead ~= nil and exists(lead) and not down(lead) and dist(lead, me) < C.lead_close
		and sees(lead, me) then
		rise += C.lead_rate * 0.35
	end
	if lead ~= nil and role ~= "none" and not (zone ~= nil and trusted) and exists(lead) and not down(lead) and sees(lead, me) then
		local dl = dist(lead, me)
		local reach = alert and C.lead_reach * 1.4 or C.lead_reach
		if dl < reach then
			rise += C.lead_rate * (1.25 - dl / reach) * (alert and 1.5 or 1)
		end
	end
	if rise > 0 then
		self.sus = math.min(1, self.sus + rise * dt)
	else
		self.sus = math.max(0, self.sus - C.calm_down * dt)
	end
	if self.sus >= 1 then
		self:turn(me, by_guard and "гость слишком подобрался к охране" or zone ~= nil and role == "guest" and d_mark < C.vip_close and "гость слишком подобрался к цели"
			or (role ~= "none" and role ~= "civilian" and "они увидели твою маскировку насквозь" or "они увидели что ты делал"))
		return "turn"
	end
	if self.sus < 0.3 then
		self.said.suspect = nil
	end
	if was < 0.5 and self.sus >= 0.5 and not self.said.suspect then
		self.said.suspect = true
		if g ~= nil then
			M.face(g, me, 2000)
			self.facing = { i = table.find(self.guards, g) or 1, left = 2.3 }
		end
		return "suspect"
	end
	-- Чужие рядом с целью отгоняются (дальше для доверенной маскировки); на яхте,
	-- любой на борту.
	if self.native_seen then
		return nil   -- (собственное обнаружение игры работает на них: оно предупреждает и достаёт, не это)
	end
	local close = alert and C.close * 1.8 or C.close
	local near = d_mark
	if zone ~= nil then
		near = M.aboard(zone, me) and 0 or 1e9
	end
	if trusted or near > close then
		self.near = math.max(0, self.near - dt)
		if self.near == 0 then
			self.said.warn_now = nil
		end
		if self.state == "wary" and self.near == 0 and near > close * 2 then
			self.state = "calm"
		end
		return nil
	end
	if g == nil then
		self.near = math.max(0, self.near - dt * C.near_fade)   -- никто не видит тебя: спадает
		return nil
	end
	self.near += dt * (alert and 2 or 1)
	if self.state ~= "hostile" and self.near >= C.warn_after and not self.said.warn_now then
		if self.state == "calm" then
			self.state = "wary"
		end
		self.said.warn_now, self.warned_at = true, self.near
		M.face(g, me, 2500)
		self.facing = { i = table.find(self.guards, g) or 1, left = 2.8 }
		return "warn"
	elseif self.said.warn_now and self.near >= C.warn_after + C.turn_after then
		self:turn(me, "ты продолжал идти")
		return "turn"
	end
	return nil
end

-- Собственное обнаружение игры (17 дек: "использовать нативную систему обнаружения игры но применить её к этим
-- НПС"). Охрана с native = true (пока баржа вечеринки) ставит свою охрану в группу
-- своя, CONTRACTOR_GUARDS, что ненавидит группу игрока пока ты рядом и не в маскировке которую они
-- доверяют: для игры они враги которые ещё не заметили тебя, так что её собственное
-- восприятие, её собственное подозрение (PLAYER::_GET_SUSPICION_LEVEL_OF_PED, число для человека) и её
-- собственное погоня за тобой — это то что происходит. Здесь оно только читается: уровень логируется как меняется, и
-- охранник которого игра послала за тобой разворачивает всю охрану. Раскладки по дизассемблированию (17 дек):
-- ADD_RELATIONSHIP_GROUP u32,buf->b; _IS_RELATIONSHIP_GROUP_ADDED u32->b; _GET_SUSPICION_LEVEL_OF_PED
-- h->f32; SET_PED_RELATIONSHIP_GROUP_HASH h,u32 и SET_RELATIONSHIP_BETWEEN_GROUPS i32,u32,u32 как
-- их собственные хелперы VISE вызывают.
local GROUP, PLAYER_GROUP = vise.joaat("CONTRACTOR_GUARDS"), 0x6F0783F5
local grp = { made = nil, rel = nil }
local function group_rel(v)
	if grp.made and grp.rel ~= v then
		grp.rel = v
		pcall(N, "PED::SET_RELATIONSHIP_BETWEEN_GROUPS", "i32,u32,u32->", v, GROUP, PLAYER_GROUP)
		vise.log(string.format("%sгруппа охраны %s к тебе", TAG, v == 5 and "враг" or "ничего"))
	end
end
local function group_make()
	if grp.made == nil then
		local was = ask("PED::_IS_RELATIONSHIP_GROUP_ADDED", "u32->b", GROUP)
		if not was then
			pcall(N, "PED::ADD_RELATIONSHIP_GROUP", "u32,buf->b", GROUP, buffer.create(16))
		end
		grp.made = was or ask("PED::_IS_RELATIONSHIP_GROUP_ADDED", "u32->b", GROUP)
		vise.log(string.format("%sсобственная группа охраны %08x: %s", TAG, GROUP, grp.made and (was and "уже есть" or "создана")
			or "игра не хочет её создавать: собственное обнаружение игры не используется"))
	end
	return grp.made
end
function M.native_off()   -- контракт кончился: они тебе ничто
	group_rel(3)
end
function Detail:watchers(me, you)
	if not group_make() then
		self.native = false
		return
	end
	self.enrolled = self.enrolled or {}
	local near, top, fight = false, 0, nil
	for _, g in self.guards do
		if exists(g) and not down(g) then
			if not self.enrolled[g] then
				self.enrolled[g] = true
				pcall(N, "PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", g, GROUP)
				pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", g, false)
			end
			if dist(g, me) < C.native_near then
				near = true
			end
			local ok, v = pcall(N, "PLAYER::_GET_SUSPICION_LEVEL_OF_PED", "h->f32", g)
			if ok and type(v) == "number" and v == v and v > top then
				top = v
			end
			if fight == nil and ask("PED::IS_PED_IN_COMBAT", "h,h->b", g, me) then
				fight = g
			end
		end
	end
	local role = you and you.role or "none"
	local trusted = role == "guard" or (self.zone ~= nil and role == "guest") or (role == "police" and self.state ~= "alert")
	group_rel((self.state == "hostile" or (near and not trusted)) and 5 or 3)
	local step = math.floor(top * 10 + 0.5)
	if step ~= self.native_step then
		self.native_step = step
		vise.log(string.format("%sсобственное обнаружение игры: подозрение %.2f (ты: %s%s)", TAG, top, role, near and ", рядом" or ""))
	end
	if top > 0.02 then
		self.native_seen = true
	end
	self.native_level = top
	if fight ~= nil and self.state ~= "hostile" then
		vise.log(TAG .. "охранник пошёл за тобой по собственному слову игры")
		self:turn(me, "они объявили тебя")
	end
end

-- Шкала обнаружения (рисуется сверху экрана lib\contractor_buff.luau, который слышит её
-- на шине событий): насколько охрана близко к тому чтобы достать на тебя. Заполняется пока охранник видит тебя
-- там где тебе не надо быть (полная: они достают; они предупреждают тебя по пути) и пустеет когда ты
-- вне их взгляда. Там где собственное обнаружение игры работает (выше) ничего не рисуется: 
-- игра показывает своё.
local tick0 = Detail.tick
function Detail:tick(dt, me, d_mark, aiming, you, bodies)
	local r = tick0(self, dt, me, d_mark, aiming, you, bodies)
	if self.native then
		self:watchers(me, you)
	end
	local v, label, hot = 0, "ЗАМЕЧЕН", self.state == "hostile"
	if self.native_seen then
		v, hot = 0, false
	elseif hot then
		v, label = 1, "ОНИ ЗНАЮТ"
	elseif #self.guards > 0 then
		v = math.max(self.sus, math.min(1, self.near / (C.warn_after + C.turn_after)))
		label = self.said.warn_now and "ПРЕДУПРЕЖДЁН" or "ЗАМЕЧЕН"
	end
	self.meter = v
	if v > 0 or (self.told or 0) > 0 then
		self.told = v
		pcall(vise.events.emit, "contractor_seen", { v = v, t = label, hot = hot })
	end
	return r
end

-- Свисток, монета и тела которые ты прячешь (contractor_moves.luau), на шине событий.
local function unhex(x)
	if type(x) ~= "string" or #x ~= 32 then
		return nil
	end
	return (string.gsub(x, "%x%x", function(b)
		return string.char(tonumber(b, 16))
	end))
end
pcall(vise.events.on, "contractor_lure", function(t)
	local n = 0
	if LIVE ~= nil and type(t) == "table" and tonumber(t.x) and tonumber(t.y) and tonumber(t.z) then
		n = LIVE:lure(tonumber(t.x), tonumber(t.y), tonumber(t.z), tonumber(t.r) or 12)
	end
	pcall(vise.events.emit, "contractor_lured", n)
end)
-- Тело положенное в кустах (его хендл в hex), или подобранное из них снова ("-" перед ним).
pcall(vise.events.on, "contractor_hidden", function(x)
	local off = type(x) == "string" and string.sub(x, 1, 1) == "-"
	local h = unhex(off and string.sub(x, 2) or x)
	if h ~= nil then
		M.hidden[h] = (not off) or nil
		vise.log(TAG .. (off and "спрятанное тело подобрано снова" or "тело спрятано"))
	end
end)

return M
