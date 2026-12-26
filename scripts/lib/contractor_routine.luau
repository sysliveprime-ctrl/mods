-- lib\contractor_routine.luau (The Contractor): люди, которые держат расписание. Расписание — список
-- точек (место и сколько там оставаться); человек идёт от одной к другой, по кругу или туда-обратно,
-- пока всё спокойно. Используется lib\contractor_mansion.luau для дня босса и обходов охраны:
-- расписание, которое можно наблюдать, изучать и планировать вокруг него.
--
-- Здесь ничего не решает, что такое спокойствие: вызывающий говорит каждый раз (поле `go` в R.step).
-- Когда остановлено — расписание просто ждёт: оно не даёт человеку дела (у того, кто его остановил,
-- может быть своё: охранника позвали на свисток, дом зашумел), и таймер ожидания замирает.
-- Отпустил снова — прерванная прогулка продолжается с того же места.
local R = {}
local CREW = require("contractor_crew")

R.C = {
	near = 1.9,        -- метры от точки, которые считаются «на месте»
	high = 2.5,        -- и максимум столько вверх или вниз (другой этаж — это не «на месте»)
	check = 0.5,       -- секунды между проверками, где они
	stuck = 8,         -- секунды без приближения, прежде чем их отправляют снова
	leg_most = 75,     -- секунд на переход, прежде чем точка бросается и берётся следующая
	walk_r = 1.2,      -- метры вокруг точки, до которых игра должна их довести
}
local C = R.C

-- Что это делает с миром (офлайн-тесты подкладывают своё сюда).
R.io = {
	pos = function(h)
		return CREW.pos(h)
	end,
	alive = function(h)
		return CREW.exists(h) and not CREW.dead(h)
	end,
	walk = function(h, x, y, z)
		CREW.stroll(h, x, y, z, C.walk_r)
	end,
	stand = function(h)
		CREW.stand(h, 600000)
	end,
}

-- Расписание для `h`. stops: { { x, y, z, stay = секунды, name = "..." }, ... }, первая — где они сейчас.
-- o.loop: "round" (после последней точки снова первая) или "back" (туда-обратно тем же путём);
-- o.first: сколько осталось от первой стоянки (0-1).
function R.new(h, stops, o)
	o = o or {}
	return { h = h, stops = stops, k = 1, dir = 1, loop = o.loop or "round", state = "stay",
		left = (stops[1].stay or 10) * (o.first or 1), t = 0, held = false, name = o.name or "кто-то" }
end

local function next_stop(r)
	local n = #r.stops
	if n < 2 then
		return r.k
	end
	if r.loop == "back" then
		if r.k + r.dir > n or r.k + r.dir < 1 then
			r.dir = -r.dir
		end
		return r.k + r.dir
	end
	return r.k % n + 1
end
local function set_off(r)
	local p = r.stops[r.k]
	r.state, r.leg, r.best, r.since = "go", 0, math.huge, 0
	R.io.walk(r.h, p[1], p[2], p[3])
end

-- Где они в нём: точка, где находятся или к которой идут, и на месте ли.
function R.at(r)
	return r.stops[r.k], r.state == "stay"
end

-- Им снова говорят, что они должны делать сейчас (что-то другое дало им другие дела).
function R.again(r)
	if r.state == "stay" then
		R.io.stand(r.h)
	elseif r.state == "go" then
		set_off(r)
	end
end

-- Каждый тик. go: false останавливает расписание. Возвращает, что случилось, если что, и точку,
-- о которой речь: "to" (тронулся к ней), "at" (прибыл), "skip" (не смог добраться; пробуется следующая),
-- "over" (мёртв или пропал: расписание окончено).
function R.step(r, dt, go)
	if r.state == "over" then
		return nil
	end
	r.t += dt
	if r.t < C.check then
		return nil
	end
	local passed = r.t
	r.t = 0
	if not R.io.alive(r.h) then
		r.state = "over"
		return "over", r.stops[r.k]
	end
	if not go then
		r.held = true
		return nil
	end
	if r.held then
		r.held = false
		if r.state == "go" then
			set_off(r)
		end
		return nil
	end
	if r.state == "stay" then
		r.left -= passed
		if r.left > 0 or #r.stops < 2 then
			return nil
		end
		r.k = next_stop(r)
		set_off(r)
		return "to", r.stops[r.k]
	end
	local p = r.stops[r.k]
	local x, y, z = R.io.pos(r.h)
	r.leg += passed
	if x ~= nil then
		local d = math.sqrt((x - p[1]) ^ 2 + (y - p[2]) ^ 2)
		if d <= C.near and math.abs((z or p[3]) - p[3]) <= C.high then
			r.state, r.left = "stay", p.stay or 10
			R.io.stand(r.h)
			return "at", p
		end
		if d < r.best - 0.4 then
			r.best, r.since = d, 0
		else
			r.since += passed
			if r.since >= C.stuck then
				r.since = 0
				R.io.walk(r.h, p[1], p[2], p[3])
			end
		end
	end
	if r.leg >= C.leg_most then
		r.k = next_stop(r)
		set_off(r)
		return "skip", p
	end
	return nil
end

return R
