local Urgency = require("../project/experiments/urgency")
local Economy = require("../project/experiments/economy")
local exit = {confirmed = true, hasTelemetry = true}

local function forceOffer() return 1 end

local function running(meters)
    local ride = assert(Urgency.new(meters or 600, forceOffer))
    assert(ride.answer(true) and ride.board())
    return ride
end

local function won()
    local ride = running()
    assert(ride.tick(60000, false, 16, true) == "success")
    return ride
end

local offers = 0
for roll = 1, 100 do
    local calls = 0
    local ride = assert(Urgency.new(600, function(low, high)
        assert(low == 1 and high == 100)
        calls += 1
        return roll
    end))
    if ride.status() == "offered" then
        offers += 1
        assert(roll <= 10 and ride.answer(false))
        assert(ride.status() == "declined")
    else
        assert(roll > 10 and ride.status() == "ordinary")
    end
    assert(not ride.answer(true) and not ride.board())
    assert(ride.tick(0, false, 0, true) == nil and ride.compare(exit, 2, 10, 10) == nil)
    assert(calls == 1)
end
assert(offers == 10)
local unanswered = assert(Urgency.new(600, forceOffer))
assert(not unanswered.board() and unanswered.status() == "declined" and not unanswered.answer(true))
print("PASS one draw per ride, exactly 10/100 offers, decline and no reply")

local ride = assert(Urgency.new(600, forceOffer))
assert(not ride.answer(1) and ride.answer(true) and not ride.answer(false))
assert(ride.tick(999999, false, 0, true) == nil and ride.status() == "accepted")
assert(ride.board() and not ride.board())
assert(ride.tick(1000, false, 16.001, true) == nil)
assert(ride.tick(1000, false, 0, false) == nil)
assert(ride.tick(999999, true, 0, true) == nil)
local phase, remaining = ride.status()
assert(phase == "running" and remaining == 73000)
assert(not ride.board() and ride.compare(exit, 1, 3, 1) == nil)
assert(ride.tick(73000, false, 16, true) == "success")
assert(ride.compare(1, 3, 1) == nil) -- old signature has no exit confirmation
assert(ride.compare({confirmed = false, hasTelemetry = true}, 1, 3, 1) == nil)
assert(ride.compare({confirmed = 1, hasTelemetry = true}, 1, 3, 1) == nil)
assert(ride.tick(10000, false, 0, true) == nil and ride.status() == "success")
local tips = assert(ride.compare(exit, 1, 3, 1))
assert(tips.multiply == 3 and tips.guarantee == 3)
assert(not ride.cancel() and ride.compare(exit, 10, 10, 10) == nil)
print("PASS boarding, pause, inclusive timer and radius, exit delay, single result")

for _, start in {"offered", "accepted", "running", "success"} do
    local r = assert(Urgency.new(600, forceOffer))
    if start ~= "offered" then assert(r.answer(true)) end
    if start == "running" or start == "success" then assert(r.board()) end
    if start == "success" then assert(r.tick(100, false, 0, true) == "success") end
    assert(r.compare({confirmed = false}, 10, 10, 10) == nil)
    assert(r.status() == start and r.cancel() and not r.cancel())
    assert(not r.answer(true) and not r.board() and r.tick(0, false, 0, true) == nil)
    assert(r.compare(exit, 10, 10, 10) == nil and r.status() == "cancelled")
end
print("PASS cancellation before decision, before boarding, en route and during exit")

local ulp = 2^-52
local maxMs = 2^53 - 1
for _, row in {{1.1 - ulp, 15110}, {1.1, 15110}, {1.1 + ulp, 15111},
    {(maxMs - 15000) / 100, maxMs}} do
    local r = running(row[1])
    local _, limit = r.status()
    assert(limit == row[2] and r.tick(limit, false, 0, true) == "success")
end
assert(Urgency.new((maxMs - 15000 + 1) / 100, forceOffer) == nil)
assert(running().tick(maxMs + 1, false, 0, true) == "invalid")
print("PASS fractional distance below, at and above 1.1 m and maximum safe timer")

for _, row in {{600, 75000}, {4000, 415000}} do
    local meters, limit = row[1], row[2]
    local _, budget = running(meters).status()
    assert(budget == limit)
    for _, speed in {24, 36, 48} do
        local time = meters * 3600 / speed
        local outcome = running(meters).tick(time, false, 16, true)
        assert(outcome == (if speed == 24 then "late" else "success"))
        print(string.format("%d m | %d km/h | %d / %d ms | %s", meters, speed, time, limit, outcome))
    end
    for _, offset in {-1, 0, 1} do
        local r = running(meters)
        assert(r.tick(limit + offset, false, 16, true) == (if offset <= 0 then "success" else "late"))
        assert(r.tick(0, false, 0, true) == nil)
    end
    for _, stop in {{16.001, true}, {16, false}} do
        local r = running(meters)
        assert(r.tick(limit, false, stop[1], stop[2]) == "late")
        assert(r.tick(0, false, 0, true) == nil and r.compare(exit, 2, 3, 1) == nil)
    end
end
print("PASS short and long SIM-01 examples, deadline +/-1 ms, moving or outside at deadline")

local nan = 0/0
for _, bad in {false, "1", -1, nan, math.huge, -math.huge, 1e308} do
    assert(Urgency.new(bad, forceOffer) == nil)
    assert(Urgency.new(600, function() return bad end) == nil)
    assert(running().tick(bad, false, 0, true) == "invalid")
end
assert(Urgency.new(0, forceOffer) == nil and Urgency.new(nil, forceOffer) == nil)
assert(Urgency.new(600, nil) == nil and Urgency.new(600, function() error("offline") end) == nil)
for _, roll in {0, 10.1, 101} do
    assert(Urgency.new(600, function() return roll end) == nil)
end
for _, args in {{0.5,false,0,true}, {0,1,0,true}, {0,false,-1,true}, {0,false,nan,true},
    {0,false,math.huge,true}, {0,false,0,1}, {0,false}} do
    local r = running()
    assert(r.tick(table.unpack(args)) == "invalid")
    assert(r.tick(0, false, 0, true) == nil and r.compare(exit, 1, 3, 1) == nil)
end
for _, args in {{-1,3,1}, {11,3,1}, {nan,3,1}, {0,2,1}, {0,11,1}, {0,3.5,1},
    {0,3,0}, {0,3,11}, {0,3,math.huge}, {}} do
    local r = won()
    assert(r.compare(exit, table.unpack(args)) == nil and r.compare(exit, 10, 10, 10) == nil)
end
print("PASS invalid distance, roll, clock, flags, telemetry and bonus inputs fail closed")

for _, missing in {{confirmed = true, hasTelemetry = false}, {confirmed = true}} do
    local r = won()
    local none = assert(r.compare(missing, 0, 10, 10))
    assert(none.multiply == 0 and none.guarantee == 0)
    assert(r.compare(exit, 10, 10, 10) == nil)
end
local unknown = won().compare({confirmed = true, hasTelemetry = false}, 10, 10, 10)
assert(unknown.multiply == 0 and unknown.guarantee == 0)
local knownZero = won().compare(exit, 0, 10, 10)
assert(knownZero.multiply == 0 and knownZero.guarantee == 100)
print("PASS missing telemetry forbids both bonuses, measured zero still permits guarantee")

-- Compare the two rules on the same 80 equally likely successful draws.
local total = 0
for amount = 1, 10 do
    for multiplier = 3, 10 do
        local zero = assert(won().compare(exit, 0, multiplier, amount))
        local paid = assert(won().compare(exit, amount, multiplier, amount))
        assert(zero.multiply == 0 and zero.guarantee == amount * multiplier)
        assert(paid.multiply == zero.guarantee and paid.guarantee == zero.guarantee)
        total += zero.guarantee
    end
end
assert(total / 80 == 35.75)
local distinct = assert(won().compare(exit, 2, 4, 7))
assert(distinct.multiply == 8 and distinct.guarantee == 28)
local cap = assert(won().compare(exit, 10, 10, 10))
assert(cap.multiply == 100 and cap.guarantee == 100)
assert(Economy.pay(16, 5, 1.2, Economy.rating(5), cap.guarantee) == 174)
for _, stars in {1, 5} do
    local ordinary = Economy.expect(Economy.lottery(stars, "multiply", 0))
    local expected = 0.94 * ordinary + 0.06 * total / 80
    assert(math.abs(Economy.expect(Economy.lottery(stars, "guarantee", 0.6)) - expected) < 1e-9)
end
print("PASS zero vs paid tips, all 80 combinations, SIM-01 mean and ceiling")
