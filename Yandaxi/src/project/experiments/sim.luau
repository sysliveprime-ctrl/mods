-- Run from the repository root with luau project/experiments/sim.luau.
local simulate = require("./routes")
local E = require("./economy")
local fmt = string.format

local function row(pattern, ...)
    print("| " .. fmt(pattern, ...):gsub("(%d)%.(%d)", "%1,%2") .. " |")
end

local function close(x, y)
    assert(math.abs(x-y) < 1e-9, fmt("%.9f != %.9f", x, y))
end

local function quantile(sorted, p)
    return sorted[math.ceil(#sorted*p)]
end

local function values(rides, field)
    local xs = {}
    for _, ride in rides do table.insert(xs, ride[field]) end
    table.sort(xs)
    return xs
end

local function summary(xs)
    return fmt("%d / %d / %d", math.round(quantile(xs,0.5)), math.round(quantile(xs,0.9)), math.round(xs[#xs]))
end

print("Контроль PRODUCT, Эконом / Комфорт")
for _, example in {{0.6,10,12,21,25}, {1,13,16,24,29}, {4,37,44,48,58}} do
    local km = example[1]
    local quotes = {}
    for i, boarding in {false,5,16} do
        local a = E.pay(boarding, km, 1, E.rating(nil), 0)
        local b = E.pay(boarding, km, 1.2, E.rating(nil), 0)
        assert(a == (if boarding then example[2*i-2] else 24))
        assert(b == (if boarding then example[2*i-1] else 32))
        table.insert(quotes, fmt("%d / %d", a, b))
    end
    row("%g | %s", km, table.concat(quotes," | "))
end
close(E.rating(1), 0.7)
close(E.rating(3.5), 31/30)
close(E.rating(4), 1.1)
close(E.rating(5), 1.1)
assert(E.pay(5, 0.4, 1, 0.7, 0) == 8)
assert(E.pay(16, 0.6, 1.2, E.rating(1), 0) == 17) -- rounding 20.8 first would give 18
assert(E.pay(16, 0.8125, 1, 1, 0) == 23)
assert(E.pay(5, 5, 1, E.rating(1), 0) == 32)
assert(E.pay(5, 4.999999, 1, E.rating(1), 0) == 31)
assert(E.pay(16, 5, 1.2, E.rating(5), 100) == 174)
assert(E.pay(16, 5, 1.2, E.rating(5), 100, true) == 206)

local baseline = simulate(0, false, 0, 0)
local reference = values(baseline.rides, "trip")
assert(#reference == 3620 and summary(reference) == "588 / 1220 / 1796")
assert(math.round(quantile(reference,0.1)) == 430)
local bins = {0,0,0,0}
for _, d in reference do bins[1 + math.floor(d/500)] += 1 end
assert(table.concat(bins, "/") == "1118/1946/398/158")
print("PASS PRODUCT", #reference, table.concat(bins,"/"))

local function describe(label, sample)
    local lengths = values(sample.rides, "trip")
    local pickups = values(sample.rides, "pickup")
    local far, short = 0, 0
    for _, d in lengths do
        if d > 1800 then far += 1 elseif d < 1000 then short += 1 end
    end
    assert(far + sample.fallback == sample.requests and short > 0)
    row("%s | %d | %d | %d (%.1f%%) | %.1f%% | %s | %d / %d", label, sample.requests, sample.fallback,
        far, far*100/#lengths, short*100/#lengths, summary(lengths),
        math.round(quantile(pickups,0.5)), math.round(quantile(pickups,0.9)))
end

print("Диапазоны")
describe("Бета", baseline)
local scenarios = {[0]=baseline}
for _, pct in {10,20,30} do
    local paired = simulate(pct/100, true, 0, 0)
    for i, ride in paired.rides do
        assert(ride.pickup == baseline.rides[i].pickup)
        assert(ride.trip > 1800 or ride.trip == baseline.rides[i].trip)
    end
    describe(fmt("Парно %d%%", pct), paired)
    scenarios[pct] = simulate(pct/100, false, 0, 0)
    describe(fmt("Смена %d%%", pct), scenarios[pct])
end

local normal = {detour=1.25, speed=36, fixed=36}
local oldTip = E.expect(E.lottery(5, "beta", 0))
local newTip = E.expect(E.lottery(5, "multiply", 0))
close(oldTip, 1)
close(newTip, 2.75)

-- Ratio of totals, not the unweighted mean of individual earnings rates.
local function measure(sample, boarding, tariff, conditions, band)
    assert(not band or sample.failed == 0)
    local seconds, total, prices = 6*sample.failed, 0, {}
    for _, ride in sample.rides do
        if band and band ~= (if ride.trip > 1800 then "far" else "near") then continue end
        local km = ride.trip * conditions.detour / 1000
        local price = E.pay(boarding, km, tariff, 1, 0)
        table.insert(prices, price)
        total += price
        seconds += conditions.fixed + (ride.pickup + ride.trip) * conditions.detour * 3.6 / conditions.speed
    end
    table.sort(prices)
    local tip = if boarding then newTip else oldTip
    return {prices=prices, rate=60*total/seconds, withTip=60*(total + tip*#prices)/seconds, seconds=seconds}
end

print("Длительность при посадке $16")
for _, pct in {10,20,30} do
    local near = measure(scenarios[pct], 16, 1, normal, "near")
    local far = measure(scenarios[pct], 16, 1, normal, "far")
    row("%d%% | %.1f / %.1f | %.1f%% | %.2f / %.2f", pct, near.seconds/#near.prices, far.seconds/#far.prices,
        100*far.seconds/(near.seconds+far.seconds), near.rate, far.rate)
end

print("Цены и доход за минуту")
for _, pct in {0,10,20,30} do
    for _, boarding in {false,5,16} do
        local a = measure(scenarios[pct], boarding, 1, normal)
        local b = measure(scenarios[pct], boarding, 1.2, normal)
        row("%d%% | %s | %s | %.2f / %.2f | %s | %.2f / %.2f", pct, boarding or "Бета",
            summary(a.prices), a.rate, a.withTip, summary(b.prices), b.rate, b.withTip)
    end
end

-- Exact mixture over the sampled base prices and all possible tips.
local guarantee = E.lottery(5, "guarantee", 0.6)
local function receipts(stats, lottery)
    local histogram, maximum, sum = {}, 0, 0
    for _, price in stats.prices do
        for tip, weight in lottery do
            if weight == 0 then continue end
            local amount = price + tip
            histogram[amount] = (histogram[amount] or 0) + weight
            maximum = math.max(maximum, amount)
            sum += weight * amount
        end
    end
    local function percentile(p)
        local count = 0
        for dollars = 1, maximum do
            count += histogram[dollars] or 0
            if count + 1e-8 >= p*#stats.prices then return dollars end
        end
        error("Incomplete payout distribution")
    end
    return fmt("%d / %d / %d", percentile(0.5), percentile(0.9), maximum), 60*sum/stats.seconds
end

print("Чеки с чаевыми и срочностью")
for _, pct in {10,20} do
    for _, boarding in {false,5,16} do
        local lottery = if boarding then guarantee else E.lottery(5, "beta", 0)
        local eco, income = receipts(measure(scenarios[pct], boarding, 1, normal), lottery)
        local comfort, premium = receipts(measure(scenarios[pct], boarding, 1.2, normal), lottery)
        if not boarding then assert(eco == "24 / 26 / 26" and comfort == "32 / 34 / 34") end
        row("%d%% | %s | %s | %.2f | %s | %.2f", pct, boarding or "Бета", eco, income, comfort, premium)
    end
end

print("Чувствительность, смена 20%")
local sample = scenarios[20]
for _, c in {normal, {detour=1,speed=36,fixed=36}, {detour=1.5,speed=36,fixed=36},
    {detour=1.25,speed=24,fixed=36}, {detour=1.25,speed=48,fixed=36},
    {detour=1.25,speed=36,fixed=18}, {detour=1.25,speed=36,fixed=72}} do
    local rates = {}
    for _, boarding in {false,5,16} do
        local near = measure(sample, boarding, 1, c, "near")
        local far = measure(sample, boarding, 1, c, "far")
        table.insert(rates, fmt("%.2f / %.2f", near.rate, far.rate))
    end
    row("%g | %d | %d | %s", c.detour, c.speed, c.fixed, table.concat(rates," | "))
end

print("Отказы дорог")
local areas
for _, cfg in {{0,0,0},{20,0,0},{0,0.05,0.2},{10,0.05,0.2},{10,0.05,0.2,true},{20,0.05,0.2},{20,0.05,0.2,true},
    {30,0.05,0.2},{20,0.05,1},{20,0.05,1,true},{20,1,1}} do
    local pct, near, far, retryOrdinary = table.unpack(cfg)
    local s = if near == 0 then scenarios[pct] else simulate(pct/100, false, near, far, retryOrdinary)
    if pct == 20 and far == 0.2 and not retryOrdinary then areas = s.areas end
    local completedFar = 0
    for _, ride in s.rides do
        if ride.trip > 1800 then completedFar += 1 end
    end
    if near == 1 then assert(#s.rides == 0 and s.retries == 3620) end
    row("%d%% | %d / %d | %s | %d | %d (%.2f%%) | %d | %d | %.2f / %.2f / %.2f",
        pct, near*100, far*100, if retryOrdinary then "Обычный" else "Тот же",
        s.retries, s.failed, 100*s.failed/3620, #s.rides, completedFar,
        measure(s,false,1,normal).rate, measure(s,5,1,normal).rate, measure(s,16,1,normal).rate)
end

print("Районы старта, от 100 поисков и зона 3")
local ids = {}
for id, area in areas do
    assert(area.searches == #area.pickups + area.failures)
    if area.searches >= 100 or id == 3 then table.insert(ids, id) end
end
table.sort(ids)
for _, id in ids do
    local area = areas[id]
    table.sort(area.pickups)
    local seconds = normal.detour * 3.6 / normal.speed
    row("%d | %d | %d (%.2f%%) | %.1f / %.1f", id, area.searches, area.failures,
        100*area.failures/area.searches, seconds*quantile(area.pickups,0.5), seconds*quantile(area.pickups,0.9))
end

print("Рейтинг, Комфорт 1 км и максимальная выплата")
for _, history in {false,1,3.5,4,5,"alt"} do
    local rating = if history == "alt" then 1.15 else E.rating(history)
    local function combined(tip) return E.pay(16, 1, 1.2, rating, tip, true) end
    row("%s | %.4f | %d / %d | %.2f / %.2f | %d / %d", if history == "alt" then "5 (рост)" else history or "Нет", rating,
        E.pay(16,1,1,rating,0), combined(0), combined(0)+E.expect(guarantee), E.expect(guarantee,combined),
        E.pay(16,5,1.2,rating,100), E.pay(16,5,1.2,rating,100,true))
end

print("Чаевые за заказ")
for _, stars in {false,1,2,3,4,5} do
    local old = E.lottery(stars,"beta",0)
    local plain = E.lottery(stars,"multiply",0)
    local multiply = E.lottery(stars,"multiply",0.6)
    local guaranteed = E.lottery(stars,"guarantee",0.6)
    close(1-old[0], 1-plain[0])
    close(1-old[0], 1-multiply[0])
    if stars then
        close(plain[1], plain[10])
        close(guaranteed[100], 0.06/80)
    else
        close(E.expect(guaranteed), 0)
    end
    row("%s | %.0f%% | %g | %g | %g | %g | %.1f%%", stars or "Нет", 100*(1-old[0]),
        E.expect(old), E.expect(plain), E.expect(multiply), E.expect(guaranteed), 100*(1-guaranteed[0]))
end
close(E.expect(guarantee), 4.73)
close(E.expect(E.lottery(5,"guarantee",1)), 6.05)
print("PASS SIM-01")
