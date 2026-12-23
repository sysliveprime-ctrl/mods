local City = require("../scripts/lib/yandaxi_city")
local Urgency = require("../project/experiments/urgency")

local function first(low) return low end
local city = City.new(first)

for _, demand in {1, 1.5, 2, 3} do
    for tariff, class in {economy=1, comfort=1.2, comfort_plus=1.5, business=2} do
        local fixed = (if tariff=="economy" then 24 else 32) * demand
        local base, multiplier, kind = city.quote(tariff, 1, 4000, demand, false)
        assert(base == fixed and multiplier == 1 and kind=="fixed")
        local function missing(meters)
            local amount, factor, source = city.quote(tariff, 4, meters, demand, true)
            assert(amount == math.round(46.80*class*demand) and source=="fallback")
            assert(factor == 1 and city.rush(meters, true) == nil)
        end
        missing(nil)
        for _, meters in {0, -1, 0/0, math.huge, 30001} do missing(meters) end
    end
end
for _, value in {0, -1, 6, 0/0, math.huge} do
    local amount, factor, _, demand = city.quote("comfort", value, 1000, value, true)
    assert(amount == 56 and factor == 1 and demand==1)
end
assert(city.quote("business", 5, 30000, 3, true) == 3792)
print("PASS city fixed fares, demand and invalid measurement fallback")

for _,case in {
    {"economy",nil,43,83}, {"economy",1,30,58}, {"comfort",nil,52,100},
    {"comfort_plus",4.6,71,137}, {"business",4.6,95,183},
} do
    assert(city.quote(case[1],case[2],800,1,true)==case[3])
    assert(city.quote(case[1],case[2],3000,1,true)==case[4])
end
local _, factor = city.quote("economy",10/3,1000,1,true)
assert(math.abs(factor-91/90)<1e-12)
assert(city.quote("comfort_plus",4.2,3000,1.5,true)==206)
assert(city.quote("business",4.2,3000,1.5,true)==275)
assert(city.quote("business",4.2,3000,3,true)==549)
assert(city.quote("economy",nil,500,1,true)==38)
assert(city.quote("economy",nil,5000,3,true)==359) -- 119.6 * 3
assert(city.quote("economy",nil,4500,1,true)==111) -- 110.5
assert(city.quote("economy",nil,4499.999,1,true)==110)
print("PASS career rates, raw reputation and one rounding after all factors")

-- Exhaust every percentile, including the first failed roll in each band.
local chances = {0, 5, 15, 30, 50}
for percentile = 1, 100 do
    local function draw(low, high)
        return if high == 100 then percentile else low
    end
    local c = City.new(draw)
    for stars = 1, 5 do
        local ordinary = if percentile <= chances[stars] then 1 else 0
        assert(c.tip(stars, false) == ordinary)
        assert(c.tip(stars, true) == ordinary * (if stars >= 4 then 3 else 1))
    end
    assert(c.rush(1000) == (if percentile <= 10 then 74.75 else nil))
end
for dollars = 1, 10 do
    for bonus = 3, 10 do
        local c = City.new(function(low, high)
            return if high == 100 then 1 elseif low == 3 then bonus else dollars
        end)
        assert(c.tip(5, false) == dollars and c.tip(4, true) == dollars * bonus)
    end
end
print("PASS city all tip and urgency thresholds, ordinary and rush payouts")

local calls = 0
local broken = City.new(function()
    calls += 1
    error("unavailable")
end)
local function unassessed(stars)
    assert(broken.tip(stars, true) == 0 and broken.review(stars, "damage", true) == nil)
    assert(broken.quote("economy", nil, 1000, 1.5, true) == 70)
end
unassessed(nil)
for _, stars in {0, 4.5, 6, math.huge, 0/0} do unassessed(stars) end
assert(broken.rush(120, false) == nil and broken.rush(120, true) == 17.55 and calls == 0)
assert(broken.tip(5, true) == 0 and broken.rush(1000) == nil and calls == 2)
assert(broken.customer() == 1 and broken.customer() == 2)
for _, meters in {0.001, 1.1, 1.1000000000000003, 123.456, 1650, 4000, 30000} do
    local _, ms = Urgency.new(meters, first).status()
    assert(city.rush(meters, true) == ms * 65 / 100000)
end
for _, why in {"damage", "speed", "turn", "damage_speed", "damage_turn"} do
    assert(city.review(4, why, false) == why and city.review(1, why, false) == why)
end
assert(city.review(5, nil, false) == "great" and city.review(4, nil, false) == "great")
assert(city.review(2, "unknown", false) == nil)
assert(city.rush(1650, true) == 117 and city.rush(4000, true) == 269.75)
assert(city.review(5, "damage", true) == "rush")
print("PASS city missing telemetry, review keys, deadlines, override and RNG failure")

-- Every starting name has eleven equally likely successors, one draw each.
for initial = 1, 12 do
    local seen = {[initial]=true}
    for index = 1, 11 do
        local draws = 0
        local customers = City.new(function(_, high)
            draws += 1
            return if high == 12 then initial else index
        end)
        assert(customers.customer() == initial)
        local id = customers.customer()
        assert(draws == 2 and id >= 1 and id <= 12 and not seen[id])
        seen[id] = true
    end
end
print("PASS city uniform random names without adjacent repeats")

local other = City.new(first)
for i = 1, 500 do
    local expected = if i % 2 == 1 then 1 else 2
    assert(city.customer() == expected and other.customer() == expected)
end
print("PASS city name draws are independent across long shifts")
