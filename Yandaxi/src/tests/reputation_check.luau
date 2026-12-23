local Reputation = require("../project/experiments/reputation")
local Game = require("./game")
local Ride = require("./controller")
local create = require("./fake_world")

local function close(actual, expected)
    assert(math.abs(actual - expected) < 1e-12, tostring(actual) .. " != " .. tostring(expected))
end

-- I-04 matrix. Price pairs are Economy / Comfort, before tips.
local function example(rating, multiplier, shortE, shortC, longE, longC)
    local short = Reputation.quote(rating, 0.6, 1)
    close(short.multiplier, multiplier)
    assert(short.base == shortE and Reputation.quote(rating, 0.6, 1.2).base == shortC)
    assert(Reputation.quote(rating, 4, 1).base == longE and Reputation.quote(rating, 4, 1.2).base == longC)
end

example(nil,  1,     21, 25, 48, 58)
example(1,    0.7,   15, 17, 34, 40)
example(2,    5/6,   17, 21, 40, 48)
example(3,    29/30, 20, 24, 46, 56)
example(3.25, 1,     21, 25, 48, 58)
example(3.5,  31/30, 21, 26, 50, 60)
example(4,    1.1,   23, 27, 53, 63)
example(5,    1.1,   23, 27, 53, 63)
close(Reputation.quote(10/3, 1, 1).multiplier, 91/90)
print("PASS I-04 history anchors, unrounded interpolation and both tariffs on two routes")

do
    local floor = Reputation.quote(1, 0.4, 1, 5)
    assert(floor.base == 8 and Reputation.total(floor, 1) == 9)
    assert(Reputation.quote(1, 5, 1, 5).base == 32) -- 45 * 0.7 = 31.5
    assert(Reputation.quote(1, 4.999999, 1, 5).base == 31)
    local high = Reputation.quote(5, 5, 1.2)
    assert(high.base == 74 and Reputation.total(high, 0) == 74)
    assert(Reputation.total(high, 10) == 84 and Reputation.total(high, 100) == 174)
    for _, tip in {-1, 0.5, 101} do assert(not pcall(Reputation.total, high, tip)) end
    for _, rating in {0, 5.01, 0/0} do assert(not pcall(Reputation.quote, rating, 1, 1)) end
    assert(not pcall(Reputation.quote, nil, -1, 1))
    assert(not pcall(Reputation.quote, nil, 5.01, 1))
    assert(not pcall(Reputation.quote, nil, 1, 1.1))
    assert(not pcall(Reputation.quote, nil, 1, 1, 8))
end
print("PASS I-04 minimum, half-dollar boundary, independent tips and SIM-01 limits")

-- Only the opaque string supplied by Ride survives a reopen. No host storage.
local saved, saves = nil, 0
local function open()
    local s = create()
    local r = Ride.new(Game.new(s.host, s.dispatch), saved, function(value)
        saved, saves = value, saves + 1
    end, s.random)
    r.economy = true
    function s.tick(dt, command)
        local event, err = Ride.step(r, s.player, dt or 0.1, command)
        assert(event ~= "error", tostring(err))
        return event
    end
    function s.offer()
        if r.phase == "home" then s.tick(0, "accept") end
        assert(r.phase == "checking" and s.tick(2) == "alert" and r.phase == "offer")
        -- Same hypothetical 4 km for each order. r.meters measures pickup.
        return Reputation.quote(r.rating, 4, 1)
    end
    function s.finish(body)
        local before = saves
        s.body = 1
        s.tick(0, "accept")
        s.at(#s.routes)
        s.tick(4)
        s.inside, s.walking, s.sitting = true, false, 2
        s.tick()
        assert(r.phase == "drive")
        s.body = body
        s.at(#s.routes)
        s.tick()
        assert(r.phase == "exit" and saves == before)
        s.inside, s.walking, s.sitting = false, true, nil
        s.tick()
        assert(r.phase == "checking" and r.receipt.base == 24) -- runtime untouched
        return r.receipt
    end
    return s, r
end

local sim, ride = open()
local first = sim.offer()
assert(first.rating == nil and first.base == 48 and table.isfrozen(first))
assert(sim.finish(0.7).stars == 1 and ride.rating == 1 and saves == 1)
local second = sim.offer()
assert(second.rating == 1 and second.base == 34)
assert(first.rating == nil and first.multiplier == 1 and Reputation.total(first, 0) == 48)
print("PASS I-04 first rating affects only the next offer")

for i = 2, 100 do
    if i > 2 then sim.offer() end
    assert(sim.finish(0.96).stars == 3 and saves == i)
end
assert(saved == "1" .. string.rep("3", 99) and ride.rating == 2.98)
local order101 = sim.offer()
assert(order101.rating == 2.98 and order101.base == 46)
sim.rolls[101] = 1
local receipt = sim.finish(1)
assert(receipt.id == 101 and receipt.stars == 5 and receipt.tip == 2)
assert(saved == string.rep("3", 99) .. "5" and saves == 101 and ride.rating == 3.02)
local nextOrder = sim.offer()
assert(nextOrder.rating == 3.02 and nextOrder.base == 47)
assert(order101.rating == 2.98 and order101.base == 46 and Reputation.total(order101, receipt.tip) == 48)
print("PASS I-04 rating 101 evicts the oldest and keeps the previous quote plus its tip")

local fresh, reopened = open()
assert(reopened.count == 0 and #reopened.history == 0 and reopened.rating == 3.02)
local restored = fresh.offer()
assert(restored.base == nextOrder.base and restored.multiplier == nextOrder.multiplier)
local unassessed = fresh.finish(nil)
assert(unassessed.stars == nil and unassessed.tip == 0 and saves == 101)
assert(reopened.rating == 3.02 and fresh.offer().base == restored.base)
print("PASS I-04 reopened Ride restores the quote and missing telemetry preserves history")

for _, case in {
    {"15", 46}, {"155", 51}, {"1555", 53}, {string.rep("5", 99) .. "1", 53},
} do
    local s = create()
    local r = Ride.new(Game.new(s.host, s.dispatch), case[1], nil, s.random)
    assert(Reputation.quote(r.rating, 4, 1).base == case[2])
end
print("PASS I-04 recovery after a first one-star ride versus established history")
