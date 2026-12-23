local Game = require("./game")
local Ride = require("./controller")
local places = require("../scripts/lib/yandaxi_places")
local create = require("./fake_world")
local scenario = require("./scenario")

-- Use real catalog coordinates, including the stop labels shown to the driver.
local function replay(seed, roll, urgency, action)
    local s = create()
    local settings = {seed=seed, pickup=1, destination=3, tipRoll=roll, urgency=urgency}
    local dispatch, random, drawUrgency = scenario(settings, places, s.dispatch, s.random)
    settings.destination = 2
    local r = Ride.new(Game.new(s.host, dispatch), nil, nil, random)
    local function step(command, dt)
        local event, err = Ride.step(r, s.player, dt or 0.1, command)
        assert(event~="error", tostring(err))
    end
    local function board()
        local entry = #s.entered+1
        s.at(#s.routes)
        s.fx, s.fy, s.fz = s.x+1, s.y, s.z
        step()
        assert(r.phase=="board" and s.entered[entry])
        s.walking, s.inside, s.sitting = false, true, s.entered[entry]
        step()
        assert(r.phase=="drive" and not r.reaction and s.validGreeting)
    end
    local function checkDefault()
        assert(r.phase=="offer" and r.from==45 and r.to==164)
        step("accept")
        assert(drawUrgency(1,100)==80 and s.draws==1)
        board()
        assert(s.draws==1 and not r.reaction)
        assert(random(1,100)==80 and s.draws==2)
    end
    if action=="replan" then s.off = 1 end -- first pickup probe misses the kerb
    step("accept")
    local delay = r.delay
    if action=="replan" then
        step(nil, 3)
        assert(r.phase=="checking" and r.replanned and #s.entered==0)
        step(nil, delay)
        checkDefault()
        return
    end
    step(nil, delay)
    assert(r.phase=="offer" and r.from==places[1].label and r.to==places[3].label)
    s.delay = 9
    local tip
    if action~="skip" then
        step("accept")
        assert(r.phase=="pickup")
        local requestRoll = drawUrgency(1,100)
        if urgency then assert(requestRoll==(if urgency=="urgent" then 1 else 11)) end
        assert(s.draws==0)
    end
    if action=="skip" or action=="cancel" then
        if action=="cancel" then
            step("skip")
            assert(r.confirm and #s.entered==0)
        end
        step("skip")
        assert(r.phase=="home" and s.writes==0 and #r.history==0)
        assert(r.reason==(if action=="cancel" then "cancelled" else "skipped"))
        step("accept")
    else
        board()
        s.at(2)
        step()
        assert(r.phase=="exit" and s.writes==0)
        s.walking, s.inside, s.sitting = true, false, nil
        step()
        assert(#r.history==1 and s.writes==1 and s.draws==0)
        tip = r.history[1].tip
    end
    assert(r.phase=="checking" and r.delay==9)
    step(nil, 9)
    checkDefault()
    return delay, tip
end

local a,c = replay(130,50)
local d,f = replay(130,50)
assert(a==d and c==2 and f==2)
local alt,noTip = replay(131,51)
assert(alt~=a and noTip==0)
local seedDelay,seedTip = replay(130)
local againDelay,againTip = replay(130)
assert(seedDelay==againDelay and seedTip==againTip and seedTip==2)
for _=1,2 do
    local probe = create()
    local first, draw = scenario({seed=130,pickup=1,destination=3},places,probe.dispatch,probe.random)
    first()
    assert(draw(1,100)==31 and draw(1,100)==4 and draw(1,100)==15)
end
print("PASS deterministic offer, tip boundary and automatic next order")

for _,urgency in {"urgent","ordinary"} do
    for _,action in {"skip","cancel","replan"} do
        replay(130,1,urgency,action)
    end
    -- For seed 131 the second draw now determines the tip.
    local delay,tip = replay(131,nil,urgency)
    assert(delay==alt and tip==0)
    local _,explicit = replay(131,51,urgency)
    assert(explicit==0)
end
print("PASS urgency and tips reset after completion, skip, cancellation or road replan")

-- A two-result caller that never requests urgency must see exactly the same Ride draws.
for _,case in {
    {seed=1,expected=8}, {seed=131,expected=18},
    {seed=1,urgency="ordinary",expected=11}, {seed=131,urgency="urgent",expected=1},
} do
    local options = {seed=case.seed,pickup=1,destination=3,urgency=case.urgency}
    local probe = create()
    local first,rideDraw,drawUrgency = scenario(options,places,probe.dispatch,probe.random)
    options.urgency = nil
    local plain,control = scenario(options,places,probe.dispatch,probe.random)
    assert(drawUrgency(1,100)==80 and probe.draws==1)
    first()
    plain()
    assert(rideDraw(2,10)==control(2,10))
    assert(drawUrgency(1,100)==case.expected and probe.draws==1)
    assert(rideDraw(1,100)==control(1,100))
    assert(drawUrgency(1,100)==80 and probe.draws==2)
end
print("PASS one independent seeded urgency draw with defaults before and after")

local s = create()
for _,bad in {
    {passenger="regular"},
    {seed=0}, {seed=1.5}, {seed=math.huge}, {pickup=0}, {destination=1},
    {destination=#places+1}, {tipRoll=0}, {tipRoll=101}, {tipRoll=false}, {typo=true},
    {urgency=false}, {urgency=true}, {urgency=1}, {urgency={}}, {urgency=""},
    {urgency="Urgent"}, {urgency="ordinary "}, {urgency="unknown"},
} do
    local config:any = {seed=1, pickup=1, destination=3}
    for key,value in bad do config[key] = value end
    assert(not pcall(scenario, config, places, s.dispatch, s.random))
end
local choose, random = scenario({seed=42, pickup=1, destination=3},places,s.dispatch,s.random)
choose()
local nextPoint = choose({y=0}, {}, {}, {from=places[1].label,to=places[3].label})
assert(nextPoint.label==45 and random(1,100)==80 and s.writes==0 and s.reads==0)
print("PASS invalid presets rejected before use and replan falls back to default dispatch")

-- Catalog rows are one-based, but atlas labels start at zero.
for i,stop in places do
    local other = if stop.label==places[1].label then 2 else 1
    local selectPair = scenario({seed=17, pickup=i, destination=other},places,s.dispatch,s.random)
    local aStop,bStop = selectPair()
    assert(aStop.label==stop.label and bStop.label==places[other].label)
end
print("PASS all catalog stops, including atlas label zero")
