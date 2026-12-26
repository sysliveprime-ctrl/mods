-- The Contractor's ratings and ranks (scripts\contractor.luau): how a finished contract went,
-- what that adds to or takes off the pay, and the rank your record earns.
-- After editing, save contractor.luau too so it reloads with this file.
local R = {}

-- A finished contract's rating, best first. sa: nobody was alerted, nobody warned you, nobody
-- else died, no police. clean: no alarm, no police. share: how much of the file's payout the
-- rating earns (a file's payout is what a Silent Assassin gets).
R.RATINGS = {
	{ code = "SA", name = "ТИХИЙ УБИЙЦА", share = 1.00 },
	{ code = "PRO", name = "ПРОФЕССИОНАЛ", share = 0.80 },
	{ code = "LOUD", name = "НАЁМНИК", share = 0.60 },
	{ code = "MESS", name = "МЯСНИК", share = 0.35 },
}
R.COLLATERAL = 0.05     -- taken off for each bodyguard killed,
R.COLLATERAL_MAX = 0.25 -- at most this much
-- Small extras on top: done in half the time, a stealth kill, and each hit in a row (at most).
R.FAST, R.SILENT, R.STREAK, R.STREAK_MAX = 0.05, 0.05, 0.02, 0.10
-- Killed while begging for his life (a story mark cornered with nowhere to run: job.cold).
R.COLD = 0.10

-- Ранги: сколько нужно заданий и тихих убийц.
R.RANKS = {
	{ 0, 0, "НЕИЗВЕСТНЫЙ" },
	{ 3, 0, "АГЕНТ" },
	{ 8, 1, "ОПЕРАТИВНИК" },
	{ 15, 3, "СПЕЦИАЛИСТ" },
	{ 25, 6, "ПРИЗРАК" },
	{ 40, 10, "ЦИКАДА" },
}

-- j: тревога (какая-то деталь вызвала), предупреждён (какая-то деталь отругала тебя или пристально посмотрела), замечен (тихая цель тебя заметила и ты ушёл), тело найдено, сопутствующие жертвы (охранники убиты), полиция (уровень розыска до убийства или после на деле без него).
function R.rate(j)
	local r
	if (j.collateral or 0) >= 3 then
		r = R.RATINGS[4]
	elseif j.alarm or j.police then
		r = R.RATINGS[3]
	elseif j.warned or j.spotted or j.found or (j.collateral or 0) > 0 then
		r = R.RATINGS[2]
	else
		r = R.RATINGS[1]
	end
	local off = math.min(R.COLLATERAL_MAX, (j.collateral or 0) * R.COLLATERAL)
	return r, off
end

-- Сколько платят за законченный контракт: выплата дела × доля рейтинга, плюс бонусы, минус сопутщие.
-- Возвращает доллары (до $10), причины, рейтинг.
function R.payout(job, streak, bodies)
	local rated, off = R.rate({ alarm = job.alarm, warned = job.warned, spotted = job.eyes, found = job.found,
		collateral = bodies, police = not job.quiet })
	local why = { string.format("%s %d%%", string.lower(rated.name), math.floor(rated.share * 100 + 0.5)) }
	local extra = 0
	local function add(v, text)
		if v > 0 then
			extra += v
			table.insert(why, string.format("%s %+d%%", text, math.floor(v * 100 + 0.5)))
		end
	end
	add(job.fast and R.FAST or 0, "быстро")
	add(job.silent and R.SILENT or 0, "тихо")
	add(job.cold and R.COLD or 0, "хладнокровно")
	add(math.min(streak or 0, R.STREAK_MAX / R.STREAK) * R.STREAK, "серия")
	if off > 0 then
		extra -= off
		table.insert(why, string.format("тела -%d%%", math.floor(off * 100 + 0.5)))
	end
	local total = math.floor(job.pay * rated.share * math.max(0, 1 + extra) / 10 + 0.5) * 10
	if (job.front or 0) > 0 then   -- нал, выданный Цикадой под работу (парашют: lib\contractor_mansion.luau)
		total = math.max(0, total - job.front)
		table.insert(why, string.format("аванс -$%d", job.front))
	end
	if (job.cash or 0) > 0 then   -- наличка, подобранная во время работы (lib\contractor_mansion.luau)
		total += job.cash
		table.insert(why, string.format("наличные $%d", job.cash))
	end
	return total, why, rated
end

-- Ранг по статистике и что нужно для следующего ("" на вершине).
function R.rank(save)
	local at = 1
	for i, k in R.RANKS do
		if save.hits >= k[1] and (save.sa or 0) >= k[2] then
			at = i
		end
	end
	local nxt = R.RANKS[at + 1]
	local need = ""
	if nxt ~= nil then
		local parts = {}
		if save.hits < nxt[1] then
			table.insert(parts, (nxt[1] - save.hits) .. " ЗАДАНИЙ")
		end
		if (save.sa or 0) < nxt[2] then
			table.insert(parts, (nxt[2] - (save.sa or 0)) .. " ТУ")
		end
		need = table.concat(parts, " + ") .. " ДО " .. nxt[3]
	end
	return at, R.RANKS[at][3], need
end

return R
