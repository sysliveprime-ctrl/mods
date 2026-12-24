-- Уровни особняка The Contractor (scripts\contractor.luau, файлы типа "mansion" в
-- contractor_files.luau), управляемые из тика lib\contractor_yacht.luau.
--
-- "Послание картелю": босс картеля дома в своём особняке в городе. Босс в своём
-- кабинете (крытое место ближайшее к середине файла) со своей охраной, вооружённые охранники картеля
-- расставлены вокруг угодий, вечеринка у бассейна с гостями в купальниках, и его бенгальский тигр на воле
-- на угодьях. Работа — это босс И тигр: тебе платят только когда оба мертвы и ты чист.
-- В форме охранника весь дом принимает тебя за своего (роль guard из contractor_cover.luau и
-- коллеги из lib\contractor_roles.luau); тигра вблизи это не дурачит.
--
-- Как дом считывается (vise.log, строки "contractor: mansion:", говорит как каждый шаг прошёл):
--  1. издалека земля вокруг середины файла щупается точка за точкой с помощью теста
--     лучей игры: уровень пола там, есть ли крыша над ним (внутри дома), и низкая
--     земля бассейна;
--  2. какие из показаний под крышей достижимы с угодий: от каждого показания на
--     открытом, шаг за шагом к соседям, с двумя лучами (пояс и колени) которые стена или окно
--     останавливает и дверь — нет (двери открыты; спрашивается только карта). Босс, его охрана и
--     тигр ставятся только туда где есть путь входа. Это не ловит дом с запертыми дверями:
--     второй сохранённый дом был заперт после собственной ограбления игры там
--     (16 дек), с тигром запертым внутри, поэтому файл стоит на первом;
--  3. место каждого человека проверяется на стены вокруг прежде чем его туда ставят;
--  4. люди создаются: охрана и сторожа сначала, потом босс, тигр, вечеринка.
-- Если дом не удаётся считать, контракт недействителен без штрафа.
-- После правки сохрани и contractor.luau чтобы он перезагрузился вместе с этим файлом.
local C = {
	read_at = 170,      -- метров от дома он считывается и люди создаются (его форма должна быть загружена)
	reach = 34,         -- метров вокруг середины которые считываются,
	step = 2.0,         -- метров между показаниями,
	per_tick = 24,      -- показаний за раз,
	every = 0.1,        -- с таким интервалом (каждое показание просит у игры два луча)
	chest = 0.6,        -- показание начинается на это расстояние над высотой середины (твоей, сохранённой там:
	                    -- середина человека примерно 1.2 м над его ногами),
	below = 4.5,        -- и ищет пол на это расстояние ниже него
	level = 0.7,        -- снаружи: уровень угодий в пределах этого от пола середины,
	level_in = 1.6,     -- внутри (под крышей): в пределах этого (пол дома часто на несколько ступеней выше)
	inside_min = 6,     -- боссу нужно хотя бы столько показаний внутри дома; меньше, и
	                    -- дом считывается снова (последняя попытка ставит его где есть место)
	roof = 14,          -- что-то в пределах этой высоты над показанием: крыша (внутри)
	pool = 0.9,         -- снаружи, земля на это ниже пола: бассейн (или заглублённый сад)
	stair = 1.2,        -- два показания рядом по высоте не более этого: путь между ними
	walls = 1,          -- что останавливает этот путь: только карта игры (стены, окна), не двери или мебель
	room = 0.6,         -- метров свободно от стен вокруг места каждого человека (четыре луча на высоте пояса)
	spacing = 1.6,      -- метров хотя бы между людьми
	min_points = 40,    -- меньше показаний на уровне дома чем это: считать снова
	tries = 4,          -- максимум столько раз, каждые
	again = 3,          -- столько секунд
	drop = 1.0,         -- люди создаются на это расстояние над полом
	stay = 600000,      -- миллисекунд люди стоят вокруг
	tiger_pool = 13,    -- метров от середины бассейна тигра ставят, на воле на угодьях,
	tiger_roam = 5,     -- насколько он бродит оттуда, и
	tiger_leash = 16,   -- насколько он может уйти прежде чем его отправляют обратно;
	tiger_near = 9,     -- метров с которых тигр идёт на тебя, что бы ты ни носил,
	tiger_loud = 30,    -- и когда дом в тревоге, с этого расстояния
	brief_after = 6,    -- секунд после принятия контракта он описывается
	-- Бар на крыше (bar = true): пугается когда понимает (руки вверх, он не бежит), молится лицом к лицу.
	chute_price = 1000, -- долларов парашют стоит в Аммэ-Нэйшн: меньше в твоём кармане, остальное в долг
	shop_near = 10,     -- метров от двери магазина ты в магазине,
	shop_left = 30,     -- и на это расстояние ты его покинул
	face = 3.5,         -- метров на которых ты с ним лицом к лицу: он падает и молит
	beg_again = 8,      -- что он делает спрашивается снова так часто (задача может кончиться),
	plea_every = 3.5,   -- новая мольба так часто, показывается
	plea_near = 25,     -- пока ты в пределах этого количества метров
	aim_sight = 30,     -- он понимает когда ты целишься в него с такой близости
	chute_far = 300,    -- метров от бара парашют запрашивается (с ближе, путь наверх)
	roof_near = 45,     -- на крыше: так близко поперёк,
	roof_up = 6,        -- и так близко по высоте
	-- День босса и маршруты охраны (lib\contractor_routine.luau).
	routine = true,     -- босс обходит круг: свой кабинет, бассейн, место у дома наедине, задняя комната
	office_stay = 50,   -- секунд он остаётся на каждом
	pool_stay = 45,
	alone_stay = 40,
	room_stay = 35,
	pool_ring = 6,      -- метров от середины бассейна он стоит (его гости на 4)
	alone_gap = 7,      -- метров охрана держится в стороне на двух остановках которые он хочет для себя
	alone_far = 8,      -- метров хотя бы от бассейна место наедине,
	by_house = 3.1,     -- и в пределах этого от пути в дом
	room_far = 6,       -- метров хотя бы от кабинета задняя комната
	patrol = true,      -- каждый второй охранник на угодьях идёт маршрут; остальные держат свои посты
	patrol_stops = 3,   -- остановок на маршруте (его пост — первый),
	patrol_arc = 40,    -- градусов вокруг дома между двумя из них,
	patrol_near = 5,    -- метров от той линии остановка может быть,
	patrol_stay = 9,    -- и секунд он осматривается на каждой
	-- Наличные валяющиеся где попало (как только модель наличных известна: cash_model nil = нет).
	cash_model = nil,
	cash = { 2000, 6000 },   -- долларов стоит пачка, между этими
	grab = 1.4,         -- метров от пачки её поднимают
}

-- Бенгальский тигр босса (crm_tiger_bengal_m_00; льва в игре нет).
local TIGER = "0xE7F7F58DC54686D9"
-- Вечеринка у бассейна: гости в купальниках (как на вечеринке яхты), большинство — женщины.
local GUESTS = {
	f = { "0xB54CFC21ABEA6939", "0x8818463C6FCC6F56", "0xCC485E52964117DD", "0xF445696978A971D6", "0xBF0D36F6D7DFAC0E",
		"0x76E2FF92F25766E0" },
	-- Hip-Hop Beach Party, Sugardaddy Swim, Young Local Beachgoer Sexy, Yacht Club, Young Resort Tourist Swim, Boatyard
	-- (имена моделей, не переводим)
	m = { "0x005EECF9D1881384", "0x5DC67E7F9021223B", "0x885AFD55813398D7", "0xA2EFDCFD54060A34" },
}

-- Толпа с бара на крыше (bar = true): вышли попить, в вечерних и нарядных одеждах.
local BAR = {
	f = { "0x4754418711B410C1", "0xF445696978A971D6", "0x05FE32FB3876D61D" },   -- клубный VIP, яхт-клуб, деловой костюм
	m = { "0xA2EFDCFD54060A34", "0x13BB5F7616899F6D" },                          -- яхт-клуб, молодой местный
}
-- Что цель говорит пока молит, когда загнана в угол (строка цели внизу).
local PLEAS = { '"Умоляю! Я просто ношу камни!"', '"Забирайте. Забирайте всё!"', '"Я никогда не видел вашего лица. Клянусь."',
	'"У меня дочь. Пожалуйста."' }

local N = vise.native.call
local CREW = require("contractor_crew")
local ROUTINE = require("contractor_routine")
local TAG = "contractor: mansion: "
local M = { C = C }

local function log(text)
	vise.log(TAG .. text)
end
local function flat(x1, y1, x2, y2)
	return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
end
local function heading(dx, dy)
	return (math.deg(math.atan2(-dx, dy)) + 360) % 360
end

-- Где работа: родная точка файла (сохранена стоя в доме, с админ-панели).
function M.at(c)
	if c.kind ~= "mansion" or c.at == nil then
		return nil
	end
	return c.at[1], c.at[2], c.at[3]
end

-- ---- Тест лучей игры (раскладки как у lib\contractor_yacht.luau, прочитаны из кода игры) ----
local ZERO = string.rep("\0", 16)
local rb_hit, rb_at, rb_n, rb_e = buffer.create(8), buffer.create(32), buffer.create(32), buffer.create(32)
-- Из одной точки в другую: высота попадания, false если ничего не попало, nil если тест не удался.
local function ray(x1, y1, z1, x2, y2, z2, mask)
	local ok, id = pcall(N, "SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,u32,h,u32->i32",
		x1, y1, z1, x2, y2, z2, mask or 0xFFFFFFFF, ZERO, 0)
	if not ok or type(id) ~= "number" or id == 0 then
		return nil
	end
	buffer.writei32(rb_hit, 0, 0)
	local ok2, st = pcall(N, "SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, rb_hit, rb_at, rb_n, rb_e, false)
	if not ok2 or st ~= 2 then
		return nil
	end
	if buffer.readi32(rb_hit, 0) == 0 then
		return false
	end
	return buffer.readf32(rb_at, 8)
end
M.ray = ray   -- (офлайн-тесты подкладывают сюда свой дом)
local function put(h, x, y, z)
	pcall(N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", h, x, y, z, false, false, false, 0.0)
end
local function face(h, hd)
	pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", h, hd)
end

-- ---- 1. Чтение дома ---------------------------------------------------------------------------
local function new_read(s)
	s.cells, s.k, s.pts, s.at_tick = {}, 1, {}, 0
	local r = C.reach
	for dx = -r, r, C.step do
		for dy = -r, r, C.step do
			if dx * dx + dy * dy <= r * r then
				table.insert(s.cells, { s.x + dx, s.y + dy })
			end
		end
	end
	-- Сначала ближайшее к середине: пол там — уровень дома.
	table.sort(s.cells, function(a, b)
		return (a[1] - s.x) ^ 2 + (a[2] - s.y) ^ 2 < (b[1] - s.x) ^ 2 + (b[2] - s.y) ^ 2
	end)
	s.floor = nil
end
-- Срез показаний; true когда весь дом прочитан.
local function read(s, clock)
	if clock < s.at_tick then
		return false
	end
	s.at_tick = clock + C.every
	local top = s.z + C.chest
	for _ = 1, C.per_tick do
		local cell = s.cells[s.k]
		if cell == nil then
			return true
		end
		s.k += 1
		local x, y = cell[1], cell[2]
		local f = M.ray(x, y, top, x, y, s.z - C.below)
		if type(f) == "number" then
			s.floor = s.floor or f
			local up = M.ray(x, y, f + 1.0, x, y, f + C.roof)
			local roofed = type(up) == "number"
			if math.abs(f - s.floor) <= (roofed and C.level_in or C.level) then
				table.insert(s.pts, { x = x, y = y, z = f, inside = roofed })
			elseif not roofed and f < s.floor - C.pool then
				table.insert(s.pts, { x = x, y = y, z = f, pool = true })
			end
		end
	end
	return s.k > #s.cells
end
-- Какие показания достижимы с угодий. Каждое показание на открытом — может; от тех, наружу:
-- сосед достигается когда ничего нет между двумя на высоте пояса и колен.
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local function new_walk(s)
	s.grid, s.queue, s.qk = {}, {}, 1
	s.key = function(x, y)
		return math.floor((x - s.x) / C.step + 0.5) .. ":" .. math.floor((y - s.y) / C.step + 0.5)
	end
	for _, p in s.pts do
		if not p.pool then
			s.grid[s.key(p.x, p.y)] = p
			if not p.inside then
				p.walk = true
				table.insert(s.queue, p)
			end
		end
	end
end
-- Срез этого; true когда готово.
local function walk(s, clock)
	if clock < s.at_tick then
		return false
	end
	s.at_tick = clock + C.every
	local n = 0
	while n < C.per_tick do
		local a = s.queue[s.qk]
		if a == nil then
			return true
		end
		a.side = (a.side or 0) + 1
		local d = SIDES[a.side]
		if d == nil then
			s.qk += 1
		else
			local b = s.grid[s.key(a.x + d[1] * C.step, a.y + d[2] * C.step)]
			if b ~= nil and not b.walk and math.abs(b.z - a.z) <= C.stair then
				n += 1
				if M.ray(a.x, a.y, a.z + 1.0, b.x, b.y, b.z + 1.0, C.walls) == false
					and M.ray(a.x, a.y, a.z + 0.45, b.x, b.y, b.z + 0.45, C.walls) == false then
					b.walk = true
					table.insert(s.queue, b)
				end
			end
		end
	end
	return false
end
-- Место чтобы стоять: ничего в пределах C.room от точки на высоте пояса, в любую сторону.
local function room(p)
	local z = p.z + 1.0
	for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
		local hit = M.ray(p.x, p.y, z, p.x + d[1] * C.room, p.y + d[2] * C.room, z)
		if hit ~= false then
			return false
		end
	end
	return true
end
-- Один человек ставится за кадр (ставить всех за один кадр было слишком много работы для него):
-- точка ближайшая к лучшему счёту с местом вокруг неё, с соблюдением C.spacing от каждого поставленного.
local function pick(s, list, score)
	for _ = 1, 6 do
		local best, bs = nil, math.huge
		for _, p in list do
			if not s.used[p] and not p.pool then
				local v = score(p)
				if v < bs then
					local ok = true
					for _, q in s.placed do
						if (p.x - q.x) ^ 2 + (p.y - q.y) ^ 2 < C.spacing ^ 2 and math.abs(p.z - q.z) < 1.5 then
							ok = false
							break
						end
					end
					if ok then
						best, bs = p, v
					end
				end
			end
		end
		if best == nil then
			return nil
		end
		s.used[best] = true
		if room(best) then
			table.insert(s.placed, best)
			return best
		end
	end
	return nil
end

-- ---- 2./3. The people -------------------------------------------------------------------------
-- Шаги плана, каждый ставит одного человека (s.steps, запускаются по одному в кадр через M.tick); false если
-- дом считался слишком мал чтобы использовать.
local function plan_party(s, job, player)
	local c = job.c
	-- внутри: под крышей и достижимо с угодий; заперто: под крышей за стенами или дверями
	-- (туда никого не ставят); открыто: везде куда можно дойти.
	local inside, outside, pool, open, shut = {}, {}, {}, {}, 0
	for _, p in s.pts do
		if p.pool then
			table.insert(pool, p)
		elseif not p.inside then
			table.insert(outside, p)
			table.insert(open, p)
		elseif p.walk then
			table.insert(inside, p)
			table.insert(open, p)
		else
			shut += 1
		end
	end
	if #inside + shut + #outside < C.min_points then
		return false
	end
	if not c.bar and #inside + shut < C.inside_min and s.tries + 1 < C.tries then
		log(string.format("только %d показаний внутри дома: считать снова", #inside + shut))
		return false
	end
	log(string.format("под крышей: %d показаний с путём входа, %d заперто%s", #inside, shut,
		#inside < C.inside_min and ": босс снаружи на угодьях" or ""))
	local okm, male = pcall(N, "PED::IS_PED_MALE", "h->b", player)
	local lucia = okm and not CREW.yes(male)
	local team = CREW.GUARDS[c.detail or "cartel"] or CREW.GUARDS.security
	local armour = math.min(100, c.armour or 0)
	s.used, s.placed, s.plan, s.steps = {}, {}, {}, {}
	s.counts = { inside = #inside, outside = #outside, pool = #pool }
	local function add(role, model, p, hd, ready)
		table.insert(s.plan, { role = role, model = model, p = p, hd = hd % 360, ready = ready, n = #s.plan })
	end
	local function armed(h)
		CREW.arm(h)
		if armour > 0 then
			CREW.armour(h, armour)
		end
	end
	local function step(f)
		table.insert(s.steps, f)
	end
	local where = (#inside >= C.inside_min and not c.bar) and inside or open
	-- Босс: внутри, в середине дома (точка кабинета файла, если она есть).
	local ox, oy = s.x, s.y
	if c.office then
		ox, oy = c.office[1], c.office[2]
	elseif #inside >= C.inside_min and not c.bar then   -- (бар: на месте откуда он сохранён)
		ox, oy = 0, 0
		for _, p in inside do
			ox += p.x / #inside
			oy += p.y / #inside
		end
	end
	step(function()
		local boss = pick(s, where, function(p)
			return flat(p.x, p.y, ox, oy)
		end)
		if boss == nil then
			return false
		end
		s.boss = boss
		job.x, job.y, job.z = boss.x, boss.y, boss.z
		add("mark", c.mark or (CREW.MARKS[c.look or "cartel"] or CREW.MARKS.cartel)[1], boss, math.random(0, 359))
	end)
	for n = 1, c.guards or 0 do
		step(function()
			local b = s.boss
			local p = pick(s, where, function(q)
				return math.abs(flat(q.x, q.y, b.x, b.y) - 2.2) + math.abs(q.z - b.z) * 4
			end)
			if p then
				add("guard", CREW.pick(team, n), p, heading(p.x - b.x, p.y - b.y), armed)
				s.plan[#s.plan].escort = C.routine and n == 1   -- (он идёт куда идёт босс)
			end
		end)
	end
	-- Вечеринка у бассейна: вокруг бассейна если он есть, иначе на открытом центре угодий.
	local px, py = nil, nil
	if #pool >= 2 then
		px, py = 0, 0
		for _, p in pool do
			px += p.x / #pool
			py += p.y / #pool
		end
	elseif #outside > 0 then
		local q = outside[math.ceil(#outside / 2)]
		px, py = q.x, q.y
	else
		px, py = s.x, s.y   -- (угодья не прочитаны: вокруг середины; вечеринка всё равно будет)
	end
	-- Тигр: на воле на угодьях в поле зрения вечеринки, C.tiger_pool метров от середины бассейна
	-- (в доме его никогда не видели: дом заперт, и оставленного бродить он ушёл, 17 дек
	-- 2026). Он всегда там: без прочитанных угодий, в паре комнат от босса; без места
	-- нигде, на точке без проверки стен.
	step(function()
		if c.bar then
			return   -- (у бара нет тигра)
		end
		local b = s.boss
		local function near(q)
			return math.abs(flat(q.x, q.y, b.x, b.y) - 8)
		end
		local cat = #outside > 0 and pick(s, outside, function(q)
			return math.abs(flat(q.x, q.y, px, py) - C.tiger_pool) + math.random()
		end) or nil
		s.cat_out = cat ~= nil
		cat = cat or pick(s, where, near) or pick(s, open, near)
		if cat == nil then
			local best = math.huge
			for _, q in open do
				if not q.pool and not s.used[q] and near(q) < best then
					cat, best = q, near(q)
				end
			end
		end
		if cat then
			s.has_cat = true
			log(string.format("тигр: %s, %.0f м от середины бассейна", s.cat_out and "на воле на угодьях" or "в доме (угодья не прочитаны)",
				flat(cat.x, cat.y, px, py)))
			add("tiger", TIGER, cat, math.random(0, 359))
		end
	end)
	-- Сторожа расставлены вокруг угодий, далеко от босса и друг от друга.
	local posts = c.posts or 0
	for n = 1, posts do
		step(function()
			local b = s.boss
			local list = (#outside >= 4 and n % 3 ~= 0) and outside or open
			local p = pick(s, list, function(q)
				local m = flat(q.x, q.y, b.x, b.y)
				for _, o in s.placed do
					m = math.min(m, flat(q.x, q.y, o.x, o.y) * 1.5)
				end
				return -m
			end)
			if p then
				local women = lucia and n == posts and CREW.WOMEN[c.detail or "cartel"]
				add("post", women and CREW.pick(women) or CREW.pick(team, n + 3), p, heading(p.x - s.x, p.y - s.y), armed)
				s.plan[#s.plan].beat = C.patrol and n % 2 == 0   -- (он идёт маршрут)
			end
		end)
	end
	s.guests = 0
	if px ~= nil then
		for n = 1, c.guests or 0 do
			step(function()
				local p = pick(s, #outside > 0 and outside or open, function(q)
					if c.bar then   -- (бар: разбросаны по крыше)
						return math.abs(flat(q.x, q.y, s.x, s.y) - 7) + math.random() * 8
					end
					return math.abs(flat(q.x, q.y, px, py) - 4) + math.random() * 2
				end)
				if p then
					-- Большинство — женщины; некоторые мужчины, чтобы у Джейсона тоже был купальник чтобы взять.
					local men = (n % 4 == 0) ~= lucia and n > 1
					local G = c.bar and BAR or GUESTS
					add("guest", CREW.pick(men and G.m or G.f, n), p, heading(px - p.x, py - p.y))
					s.guests += 1
				end
			end)
		end
	end
	return true
end

-- Все запланированы: они создаются (охрана и сторожа сначала, чтобы охрана была вся когда
-- основной скрипт найдёт босса).
local function make_party(s, job)
	local c, sq = job.c, s.sq
	local ORDER = { guard = 1, post = 2, mark = 3, tiger = 4, guest = 5 }
	table.sort(s.plan, function(a, q)
		if ORDER[a.role] ~= ORDER[q.role] then
			return ORDER[a.role] < ORDER[q.role]
		end
		return a.n < q.n
	end)
	for _, q in s.plan do
		local e = sq:add("ped", q.role, q.model, q.p.x, q.p.y, q.p.z + C.drop, q.hd, function(h)
			CREW.hold(h)
			if q.role ~= "tiger" then
				CREW.stand(h, C.stay)
			else
				CREW.stroll(h, q.p.x, q.p.y, q.p.z, C.tiger_roam)   -- (он держится своего участка угодий)
			end
			face(h, q.hd)
			if q.ready then
				q.ready(h)
			end
		end)
		e.home, e.p, e.face = true, q.p, q.hd
		e.escort, e.beat = q.escort, q.beat
	end
	local r = 0
	for _, p in s.pts do
		r = math.max(r, flat(p.x, p.y, s.x, s.y))
	end
	s.zone = { x = s.x, y = s.y, z = s.floor or s.z, r = r + 3, keep = c.bar or nil }   -- (keep: охрана никогда не посылает цель бежать)
	local k, n = s.counts, { guard = 0, post = 0 }
	for _, q in s.plan do
		n[q.role] = (n[q.role] or 0) + 1
	end
	log(string.format("дом: %d показаний внутри, %d снаружи, %d бассейн; босс (%s), %d телохранителей, %d сторожей, %s, %d гостей",
		k.inside, k.outside, k.pool, (s.boss and s.boss.inside) and "внутри" or "НЕ внутри", n.guard, n.post, s.has_cat and "тигр" or (c.bar and "бар, без тигра" or "НЕТ тигра (нет места)"), s.guests))
	s.plan, s.steps, s.used, s.placed = nil, nil, nil, nil
end

-- ---- Пока дом работает --------------------------------------------------------------------------
local function hexes(list)
	local out = {}
	for _, h in list do
		table.insert(out, CREW.hex(h))
	end
	return out
end

local function go_loud(s, job, player, why)
	job.loud, job.alarm = true, true
	log("шум: " .. why)
	for _, e in s.sq.list do
		if e.st == "have" and CREW.exists(e.h) and not CREW.dead(e.h) then
			if e.role == "post" or e.role == "guard" then
				CREW.attack(e.h, player)
			elseif e.role == "guest" then
				CREW.flee(e.h, player)
			end
		end
	end
end

-- Тигр: идёт на тебя вблизи (и издалека когда дом в тревоге); его смерть — половина
-- работы (job.hold не даёт основному скрипту заплатить пока он жив).
local function tiger(s, job, player, clock)
	if job.c.bar then
		return
	end
	local e = s.cat
	if e == nil then
		for _, q in s.sq.list do
			if q.role == "tiger" then
				e = q
				s.cat = q
			end
		end
		if e == nil then
			return
		end
	end
	if e.st == "failed" then
		if not s.no_cat then
			s.no_cat = true
			job.hold = nil
			log("тигр так и не пришёл: босс один — это и есть работа")
		end
		return
	end
	if e.st ~= "have" or e.h == nil then
		job.hold = "Убей тигра босса"
		return
	end
	if CREW.dead(e.h) or not CREW.exists(e.h) then
		if job.hold ~= nil then
			job.hold = nil
			log("тигр мёртв")
			if s.sms then
				s.sms("Кот прилёг. Послание доставлено.", 6)
			end
		end
		return
	end
	job.hold = "Убей тигра босса"
	local x, y, z = CREW.pos(e.h)
	local mx, my = CREW.pos(player)
	if x and mx then
		local d = flat(x, y, mx, my)
		-- Где он, сказано один раз; забрёл со своего участка (не за тобой), его отправляют обратно.
		local far = e.p ~= nil and flat(x, y, e.p.x, e.p.y) or 0
		e.since = e.since or clock
		if not e.told and clock - e.since > 4 then
			e.told = true
			log(string.format("тигр %s: %.0f м от своего места, %.1f м %s него, %.0f м от тебя", s.cat_out and "на угодьях" or "в доме",
				far, math.abs(z - e.p.z), z < e.p.z and "под" or "над", d))
		end
		if not e.hunting and far > C.tiger_leash and clock >= (e.back or 0) then
			e.back = clock + 12
			CREW.stroll(e.h, e.p.x, e.p.y, e.p.z, C.tiger_roam)
			log(string.format("тигр забрёл на %.0f м: отправлен обратно", far))
		end
		if not e.hunting and (d <= C.tiger_near or (job.loud and d <= C.tiger_loud)) then
			e.hunting = true
			CREW.attack(e.h, player)
			log(string.format("тигр идёт на тебя (%.0f м)", d))
		end
	end
end

-- Наличные валяющиеся где попало: пачки выпускаются один раз (C.cash_model), подбираются если на них наступить.
local function cash(s, job, player)
	if C.cash_model == nil or s.cash_done or s.pts == nil then
		return
	end
	s.cash_done = true
	-- (ставится и подбирается здесь как только модель наличных известна)
end

-- ---- 5. День босса и маршруты охраны -----------------------------------------------------------
-- Лучший из `list` по `score` (наименьший; nil: не этот) с местом вокруг и ничьим местом в пределах C.spacing.
local function best_spot(s, list, score)
	local order = {}
	for _, p in list do
		local v = score(p)
		if v ~= nil then
			table.insert(order, { p = p, v = v })
		end
	end
	table.sort(order, function(a, b)
		return a.v < b.v
	end)
	for i = 1, math.min(#order, 6) do
		local p, free = order[i].p, true
		for _, e in s.sq.list do
			if e.p ~= nil and (e.p.x - p.x) ^ 2 + (e.p.y - p.y) ^ 2 < C.spacing ^ 2 then
				free = false
			end
		end
		for _, q in s.rt.spots do
			if (q.x - p.x) ^ 2 + (q.y - p.y) ^ 2 < C.spacing ^ 2 then
				free = false
			end
		end
		if free and room(p) then
			table.insert(s.rt.spots, p)
			return p
		end
	end
	return nil
end

-- Посчитано один раз когда все на месте, по шагу в кадр: куда идёт босс, где ждёт его охрана,
-- и как проходит маршрут каждого ходящего сторожа. Всё из показаний дома.
local function plan_day(s)
	local rt = { steps = {}, walkers = {}, spots = {} }
	s.rt = rt
	local inside, outside, pool, all = {}, {}, {}, {}
	for _, p in s.pts do
		if p.pool then
			table.insert(pool, p)
		elseif not p.inside then
			table.insert(outside, p)
			table.insert(all, p)
		elseif p.walk then
			table.insert(inside, p)
			table.insert(all, p)
		end
	end
	local boss = nil
	for _, e in s.sq.list do
		if e.role == "mark" and e.st == "have" and e.p ~= nil then
			boss = e
		elseif e.role == "guard" and e.escort and e.st == "have" then
			rt.guard = e
		end
	end
	local function step(f)
		table.insert(rt.steps, f)
	end
	if C.routine and boss ~= nil then
		local b = boss.p
		local stops = { { b.x, b.y, b.z, stay = C.office_stay, name = "office" } }
		local px, py = nil, nil
		if #pool >= 2 then
			px, py = 0, 0
			for _, p in pool do
				px += p.x / #pool
				py += p.y / #pool
			end
		elseif #outside > 0 then
			local q = outside[math.ceil(#outside / 2)]
			px, py = q.x, q.y
		end
		step(function()   -- у бассейна, со своими гостями
			if px == nil then
				return
			end
			local p = best_spot(s, outside, function(q)
				return math.abs(flat(q.x, q.y, px, py) - C.pool_ring)
			end)
			if p then
				table.insert(stops, { p.x, p.y, p.z, stay = C.pool_stay, name = "pool" })
			end
		end)
		step(function()   -- наедине: снаружи у дома, вдали от вечеринки и постов
			local by = {}
			for _, q in outside do
				for _, i in inside do
					if (q.x - i.x) ^ 2 + (q.y - i.y) ^ 2 <= C.by_house ^ 2 and math.abs(q.z - i.z) <= C.stair then
						table.insert(by, q)
						break
					end
				end
			end
			local p = best_spot(s, by, function(q)
				local far = px ~= nil and flat(q.x, q.y, px, py) or 20
				if far < C.alone_far then
					return nil
				end
				local post = 20
				for _, e in s.sq.list do
					if e.role == "post" and e.p ~= nil then
						post = math.min(post, flat(q.x, q.y, e.p.x, e.p.y))
					end
				end
				return -(far + post * 0.5)
			end)
			if p then
				table.insert(stops, { p.x, p.y, p.z, stay = C.alone_stay, name = "terrace", alone = true })
			end
		end)
		step(function()   -- задняя комната, дальний конец дома от его кабинета
			local p = best_spot(s, inside, function(q)
				local d = flat(q.x, q.y, b.x, b.y)
				return d >= C.room_far and -d or nil
			end)
			if p then
				table.insert(stops, { p.x, p.y, p.z, stay = C.room_stay, name = "back room", alone = true })
			end
		end)
		step(function()   -- где ждёт его охрана на остановках которые он хочет для себя
			local names = {}
			for i, st in stops do
				table.insert(names, st.name)
				if st.alone then
					local prev = stops[i - 1]
					st.wait = best_spot(s, all, function(q)
						local d = flat(q.x, q.y, st[1], st[2])
						if d < C.alone_gap - 2 then
							return nil
						end
						return math.abs(d - C.alone_gap) + flat(q.x, q.y, prev[1], prev[2]) * 0.15
					end)
				end
			end
			if #stops < 2 then
				log("босс держится своего кабинета: дом не дал ему другого места")
				return
			end
			rt.boss, rt.boss_e = ROUTINE.new(boss.h, stops, { loop = "round", name = "босс", first = 0.5 }), boss
			log(string.format("день босса: %s, и по кругу снова; %s", table.concat(names, ", "),
				rt.guard ~= nil and "один телохранитель идёт с ним и держится в стороне где он хочет быть один" or "никто с ним не идёт"))
		end)
	end
	if C.patrol then
		local turn = 1
		for _, e in s.sq.list do
			if e.role == "post" and e.beat and e.st == "have" and e.p ~= nil then
				local dir = turn
				turn = -turn
				step(function()
					local p = e.p
					local a0, rad = math.atan2(p.y - s.y, p.x - s.x), flat(p.x, p.y, s.x, s.y)
					local stops, far = { { p.x, p.y, p.z, stay = C.patrol_stay, name = "пост" } }, 0
					for j = 1, C.patrol_stops - 1 do
						local a = a0 + math.rad(C.patrol_arc) * j * dir
						local tx, ty = s.x + math.cos(a) * rad, s.y + math.sin(a) * rad
						local w = best_spot(s, outside, function(q)
							local d = flat(q.x, q.y, tx, ty)
							return d <= C.patrol_near and d or nil
						end)
						if w == nil then
							break
						end
						far += flat(w.x, w.y, stops[#stops][1], stops[#stops][2])
						table.insert(stops, { w.x, w.y, w.z, stay = C.patrol_stay, name = "beat " .. j })
					end
					if #stops < 2 then
						e.beat = false
						return
					end
						e.walk = ROUTINE.new(e.h, stops, { loop = "back", name = "сторож", first = math.random() })
						table.insert(rt.walkers, e)
						log(string.format("маршрут сторожа: %d остановок, %.0f м в одну сторону, %s вокруг дома", #stops, far,
							dir > 0 and "в одну сторону" or "в другую"))
				end)
			end
		end
	end
end

-- Телохранитель босса: с ним по пути, и отходит от него на остановке которую он хочет для себя.
local function escort(s, job, st)
	local rt = s.rt
	local g = rt.guard
	if g == nil or not CREW.exists(g.h) or CREW.dead(g.h) or CREW.dead(rt.boss_e.h) then
		return
	end
	local d = job.detail
	if d ~= nil and d.away ~= nil and d.guards[d.away.i] == g.h then
		return   -- (отозван на свисток или монету: он вернётся сам)
	end
	if st.alone and st.wait ~= nil then
		CREW.stroll(g.h, st.wait.x, st.wait.y, st.wait.z, 1.0)
	else
		CREW.escort(g.h, rt.boss_e.h, 1.4, -1.6)
	end
end

-- Каждый тик пока дом работает и спокоен. Шумно — всё кончено: у всех другие дела.
local function day(s, job, clock)
	local passed = clock - (s.day_at or clock)
	s.day_at = clock
	if not (C.routine or C.patrol) or (s.rt ~= nil and s.rt.over) or s.scared then   -- (s.scared: цель с бара поняла)
		return
	end
	local d = job.detail
	if job.loud or (d ~= nil and d.state == "hostile") then
		if s.rt ~= nil then
			s.rt.over = true
			log("круг дня закончен: дом шумит")
		end
		return
	end
	if s.rt == nil then
		if C.routine then
			job.rt_at = clock + 600
		end
		if s.sq:busy() then
			return
		end
		plan_day(s)
	end
	local rt = s.rt
	local f = table.remove(rt.steps, 1)
	if rt.boss ~= nil or (C.routine and f ~= nil) then
		-- Собственная прогулка основного скрипта для цели (каждые полминуты, 18 м вокруг где его
		-- поставили) с него снята: его день — тот что здесь.
		job.rt_at, job.moved_at = clock + 600, nil
	end
	if f ~= nil then
		f()
		return
	end
	local calm = d == nil or d.state ~= "alert"
	local away = (d ~= nil and d.away ~= nil) and d.guards[d.away.i] or nil
	if rt.boss ~= nil then
		local ev, st = ROUTINE.step(rt.boss, passed, calm)
		if ev == "to" then
			log(string.format("босс отправляется к %s%s", st.name,
				(st.alone and st.wait ~= nil and rt.guard ~= nil) and string.format(": его охрана держится %d м в стороне", C.alone_gap) or ""))
			escort(s, job, st)
			if st.alone and not rt.told and s.sms then
				rt.told = true
				s.sms("Он любит минутку для себя иногда. Смотри куда он идёт.", 7)
			end
		elseif ev == "at" then
			log(string.format("босс на %s %d с%s", st.name, st.stay, st.alone and ", наедине" or ""))
		elseif ev == "skip" then
			log("босс не смог добраться до " .. st.name .. ": к следующему месту")
			escort(s, job, (ROUTINE.at(rt.boss)))
		elseif ev == "over" then
			log("день босса закончен")
		end
	end
	for _, e in rt.walkers do
		local ev, st = ROUTINE.step(e.walk, passed, calm and e.h ~= away)
		if ev == "skip" then
			log("сторож не смог добраться до остановки своего маршрута (" .. st.name .. "): к следующей")
		elseif ev == "to" and not e.beat_said then
			e.beat_said = true
			-- Сторож который ходит возвращается на свой маршрут после свистка, а не чтобы стоять на посту.
			if d ~= nil and d.posts ~= nil and d.posts[e.h] ~= nil then
				d.posts[e.h].stay = false
			end
			log("сторож отправляется на свой маршрут")
		end
	end
end

-- ---- 6. Бар на крыше (bar = true) ----------------------------------------------------------------
-- Сначала парашют из Аммэ-Нэйшн (магазины файла: их двери, ближайший отмечен,
-- розовый маршрут туда); если наличных там не хватает, Цикада даёт в долг (за счёт выплаты: job.front). Потом
-- путь наверх, и тексты Цикады (слова файла: секунд через столько после принятия; chute = про
-- парашют, не отправляется когда он уже неважен).
local CASH_ITEM = 0x7c407083
local STYLE = vise.joaat("blip_style_objective")
local PINK = 0x0490DEB3   -- (цвет зоны основного скрипта)
local shop_blip = nil
local function blip_off()
	if shop_blip ~= nil then
		local b = buffer.create(4)
		buffer.writei32(b, 0, shop_blip)
		pcall(N, "MAP::REMOVE_BLIP", "buf->", b)
		shop_blip = nil
	end
end
M.off = blip_off   -- (когда контракт кончается: lib\contractor_yacht.luau)
-- Наличные которые ты несёшь (как их читает основной скрипт), или nil.
local function cash_of(ped)
	local ok, inv = pcall(N, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
	if not ok or type(inv) ~= "number" or inv == -1 or inv == 0 then
		return nil
	end
	local best = nil
	for _, flag in { false, true } do
		local ok2, n = pcall(N, "INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_WITH_ITEMID", "i32,u32,b->i32", inv, CASH_ITEM, flag)
		if ok2 and type(n) == "number" and n >= 0 and (best == nil or n > best) then
			best = n
		end
	end
	return best
end
local function shop_step(s, job, player, clock, x, y, z)
	local c = job.c
	if s.shop == nil then
		local best = math.huge
		for _, p in c.shops or {} do
			local d = flat(x, y, p[1], p[2])
			if d < best then
				s.shop, best = p, d
			end
		end
		if s.shop == nil then
			s.shop_done = true   -- (магазин не известен: цель только говорит где взять)
			s.no_shop = true
			log("Аммэ-Нэйшн для парашюта не известен: ни один не отмечен")
			return
		end
		local p = s.shop
		local ok, id = pcall(N, "MAP::BLIP_ADD_FOR_COORDS", "u32,v3->i32", STYLE, p[1], p[2], p[3])
		if ok and type(id) == "number" and id ~= 0 then
			shop_blip = id
			pcall(N, "MAP::_BLIP_OVERRIDE_COLOUR", "i32,b,u32->b", id, true, PINK)
		end
		log(string.format("Аммэ-Нэйшн для парашюта: %.0f м от тебя, отмечен", best))
	end
	local p = s.shop
	job.route = shop_blip and { shop_blip, p[1], p[2] } or nil   -- (розовый маршрут идёт в магазин)
	local d = flat(x, y, p[1], p[2])
	if not s.inside and d <= C.shop_near and math.abs(z - p[3]) <= 5 then
		s.inside = clock
		local cash = cash_of(player)
		log(string.format("в Аммэ-Нэйшн: %s наличными", tostring(cash)))
		if cash ~= nil and cash < C.chute_price and not s.fronted then
			local need = C.chute_price - cash
			s.fronted, job.front = true, need
			vise.log(string.format("drug_dealer: INV A %08x %d %s 0", CASH_ITEM, need, CREW.hex(player)))
			s.sms(string.format("Мало? $%d за парашют, от нас. Вычтём из твоей выплаты.", need), 8)
			log(string.format("дано в долг $%d за парашют", need))
		end
	elseif s.inside and d > C.shop_left then
		s.shop_done, s.chute, job.route = true, true, nil
		blip_off()
		log("вне Аммэ-Нэйшн: на крышу")
		s.sms("Теперь крыша. Бар на крыше Эффлювии.", 7)
	end
	job.tip = s.inside and "Купи парашют, потом иди на бар на крыше Эффлювии." or "Возьми парашют в Аммэ-Нэйшн."
end
local function bar_way(s, job, player, clock)
	local c = job.c
	s.told = s.told or 0
	local nxt = c.say and c.say[s.told + 1]
	if nxt ~= nil and clock - s.started >= nxt[1] then
		s.told += 1
		if not (nxt.chute and (s.shop_done or s.inside or s.up)) then
			s.sms(nxt[2], 9)
		end
	end
	if s.down or s.scared then
		return
	end
	local x, y, z = CREW.pos(player)
	if x == nil then
		return
	end
	local d = flat(x, y, s.x, s.y)
	if not s.up and s.told >= 1 and d <= C.roof_near and math.abs(z - s.z) <= C.roof_up then
		s.up = true
		log(string.format("ты на крыше (%.0f м от её середины)", d))
		if not s.shop_done then   -- (наверх не зайдя сначала в магазин: магазин отпускается)
			s.shop_done, s.chute, job.route = true, s.chute or s.inside ~= nil, nil
			blip_off()
		end
		if c.near then
			s.sms(c.near, 8)
		end
	end
	if s.up then
		job.tip = nil
	elseif c.chute and not s.shop_done then
		shop_step(s, job, player, clock, x, y, z)
	elseif s.no_shop and d > C.chute_far then
		job.tip = "Возьми парашют в Аммэ-Нэйшн, потом иди на бар на крыше Эффлювии."
	else
		job.tip = "Иди наверх, на бар на крыше Эффлювии."
	end
end
-- Испуган: руки вверх, лицом к тебе (TASK::TASK_HANDS_UP как это используют похищения основного скрипта). 
-- Лицом к лицу: лежит, молит (TASK::TASK_COWER: пед, миллисекунды (-1: всегда), от кого, 0; прочитано из
-- кода игры).
local function hands_up(h, player)
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
	pcall(N, "TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", h, -1, player, -1, 0)
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
end
local function beg(h, player)
	pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", h, true)
	pcall(N, "TASK::TASK_COWER", "h,i32,h,i32->", h, -1, player, 0)
	pcall(N, "PED::SET_PED_KEEP_TASK", "h,b->", h, true)
end
-- Цель: как только он понял (бар зашумел, его охрана достала, ты целился в него вблизи, или
-- игра пустила его бежать) он не бежит (некуда бежать на крыше): он испуган, руки
-- вверх где стоит. Лицом к с тобой — падает и молит. Убит молящим: job.cold (бонус ХОЛОДНАЯ
-- КРОВЬ, lib\contractor_rank.luau).
local function cornered(s, job, player, clock)
	if s.down then
		if s.done_at ~= nil and clock >= s.done_at then
			s.done_at = nil
			if job.c.done then
				s.sms(job.c.done, 9)
			end
		end
		return
	end
	local h = s.mark_h
	if h == nil then
		if s.sq:came("mark") ~= true then
			return
		end
		h = s.sq:get("mark")
		s.mark_h = h
		if h == nil then
			return
		end
	end
	if CREW.dead(h) or not CREW.exists(h) then
		s.down, job.tip = true, nil
		if s.begging and CREW.dead(h) then
			job.cold = true
			log("холодная кровь: он молил о пощаде")
		end
		s.sms(s.chute and "За край. Дёрни парашют." or "Теперь слезь с той крыши.", 6)
		s.done_at = clock + 10
		return
	end
	local x, y, z = CREW.pos(h)
	local mx, my, mz = CREW.pos(player)
	if x == nil or mx == nil then
		return
	end
	local d = math.sqrt((x - mx) ^ 2 + (y - my) ^ 2 + (z - mz) ^ 2)
	if not s.scared then
		local dt = job.detail
		local okf, run = pcall(N, "PED::IS_PED_FLEEING", "h->b", h)
		local why = (job.loud and "бар зашумел") or ((dt ~= nil and dt.state == "hostile") and "его охрана достала")
			or ((job.aimed and d <= C.aim_sight) and "ты целился в него") or ((okf and CREW.yes(run)) and "он понял что всё") or nil
		if why == nil then
			return
		end
		s.scared, s.again_at = clock, 0
		job.rt_at, job.moved_at = clock + 600, nil   -- (прогулка основного скрипта с него снята)
		log(string.format("курьер испуган: %s (%.0f м от тебя)", why, d))
		s.sms(string.format("%s испуган. Наверху некуда идти.", job.who or "Он"), 6)
	end
	if not s.begging and d <= C.face then
		s.begging, s.again_at = clock, 0
		log(string.format("курьер лицом к лицу с тобой: лежит, молит (%.1f м)", d))
	end
	if clock >= s.again_at then
		s.again_at = clock + C.beg_again
		if s.begging then
			beg(h, player)
		else
			hands_up(h, player)
		end
	end
	job.tip = (s.begging and d <= C.plea_near) and PLEAS[math.floor((clock - s.begging) / C.plea_every) % #PLEAS + 1] or nil
end

function M.tick(job, player, clock, sms, wanted, here_x, here_y)
	local c = job.c
	if c.kind ~= "mansion" then
		return nil
	end
	local s = job.house
	if s == nil then
		s = { c = c, x = c.at[1], y = c.at[2], z = c.at[3], state = "wait", started = clock, tries = 0 }
		job.house = s
		job.hold = not c.bar and "Убей тигра босса" or nil
	end
	s.sms = sms
	local d = flat(s.x, s.y, here_x, here_y)
	if s.sq == nil or s.sq:came("mark") ~= true then
		job.setup_at, job.look_stop = clock, clock + 75
	end
	if not s.said and clock - s.started >= C.brief_after then
		s.said = true
		if not c.bar then
			sms(string.format("Убей %s и его тигра. Форма его охраны делает тебя своим. Купальник делает тебя гостем.", job.who or "босс"), 8)
		end
	end
	if c.bar then
		bar_way(s, job, player, clock)
	end
	if not CREW.available() then
		if d <= C.read_at then
			return "Эта работа требует чтобы игра создавала людей (спавн VISE 0.5.0). Контракт недействителен, без штрафа."
		end
		return nil
	end
	if s.state == "wait" then
		if d > C.read_at then
			return nil
		end
		s.state, s.sq = "read", CREW.squad(false)
		job.squad = s.sq   -- основной скрипт оставляет босса где мы его поставили
		new_read(s)
		log(string.format("чтение дома (%.0f м от тебя)", d))
	end
	if s.state == "read" then
		if read(s, clock) then
			s.state = "walk"
			new_walk(s)
		end
		return nil
	end
	if s.state == "walk" then
		if walk(s, clock) then
			s.grid, s.queue, s.key = nil, nil, nil
			s.state = plan_party(s, job, player) and "place" or "short"
		end
		return nil
	end
	if s.state == "place" then
		local f = table.remove(s.steps, 1)
		if f ~= nil then
			if f() == false then
				log("нет места для босса в доме")
				s.state = "short"
			end
			return nil
		end
		make_party(s, job)
		s.state = "on"
		return nil
	end
	if s.state == "short" then
		s.tries += 1
		log(string.format("дом считался на %d показаний: мало (попытка %d из %d)", #s.pts, s.tries, C.tries))
		if s.tries >= C.tries then
			return "Босс так и не показался. Контракт недействителен, файл остаётся открытым, без штрафа."
		end
		s.state, s.again = "rest", clock + C.again
		return nil
	end
	if s.state == "rest" then
		if clock >= s.again then
			s.state = "read"
			new_read(s)
		end
		return nil
	end
	-- Дом работает: охрана знает свои посты и гостей; тигр; шум.
	local sq, dt = s.sq, job.detail
	if dt ~= nil then
		dt.zone = s.zone
		dt.posts = dt.posts or {}
		dt.land = true   -- (дом: свисток или монета может отвлечь сторожа с поста)
		local grew = false
		for _, e in sq.list do
			if (e.role == "post" or e.role == "guard") and e.st == "have" and CREW.exists(e.h) and not e.known then
				e.known = true
				if not e.escort then   -- (личный телохранитель босса без поста: он идёт куда идёт босс)
					dt.posts[e.h] = { e.p.x, e.p.y, e.p.z, stay = true, hd = e.face }
				end
				local i = table.find(dt.guards, e.h)
				if i == nil then
					table.insert(dt.guards, e.h)
					i = #dt.guards
				end
				dt:follow(i)
				grew = true
			end
		end
		if grew then
			pcall(vise.events.emit, "contractor_crew", hexes(dt.guards))
		end
		local bg = sq:all("guard")
		if dt.lead == nil and #bg >= 2 then
			dt.lead = bg[1]
		end
		if job.mine ~= nil and job.mine ~= s.stood and not job.loud then
			s.stood = job.mine   -- (основной скрипт только что отправил его погулять: у него здесь свой день)
			if s.rt ~= nil and s.rt.boss ~= nil then
				ROUTINE.again(s.rt.boss)
			else
				CREW.stand(job.mine, C.stay)
			end
		end
	end
	local guests = sq:all("guest")
	if #guests ~= (s.guests_told or 0) then
		s.guests_told = #guests
		pcall(vise.events.emit, "contractor_guests", hexes(guests))
	end
	if not job.loud then
		if dt ~= nil and dt.state == "hostile" then
			go_loud(s, job, player, dt.why or "охрана достала оружие")
		elseif wanted() > 0 and s.zone and CREW.aboard(s.zone, player) then
			go_loud(s, job, player, "полицию вызвали пока ты был в доме")
		end
	end
	tiger(s, job, player, clock)
	cash(s, job, player)
	day(s, job, clock)
	if c.bar then
		cornered(s, job, player, clock)
	end
	return nil
end

return M
