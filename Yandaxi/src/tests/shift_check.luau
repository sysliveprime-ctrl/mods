-- Cross-check I-04..06 and I-08 against a real Ride running in fake_world.
-- The forecast is a separate calculation. Only Ride can update the fake balance.
local Game = require("./game")
local Ride = require("./controller")
local Vehicle = require("../project/experiments/vehicle")
local Reputation = require("../project/experiments/reputation")
local Urgency = require("../project/experiments/urgency")
local scenario = require("./scenario")
local create = require("./fake_world")

local basic, premium, unknown = "0xFA00000000000000", "0xFA00000000000001", "0xFA00000000000002"
local rules = {
    [basic]={category="basic",comfort=false},
    [premium]={category="premium",comfort=true},
}
-- SIM-01 reference totals before tips, indexed by history, then distance and tariff.
local expected = {
    [""]={[600]={21,25}, [4000]={48,58}},
    ["1"]={[600]={15,17}, [4000]={34,40}},
    ["45"]={[600]={23,27}, [4000]={53,63}},
}

local function replay(model, history, seed, meters, telemetry, urgency, accept)
    local s = create()
    local options = {seed=seed,pickup=1,destination=2,tipRoll=50,urgency=urgency}
    local dispatch,random,drawUrgency = scenario(options,{s.dispatch({y=s.y})},s.dispatch,s.random)
    local r = Ride.new(Game.new(s.host,dispatch),history,nil,random)
    local function step(command, dt)
        local event,err = Ride.step(r,s.player,dt or 0.1,command)
        assert(event~="error",tostring(err))
    end
    local preview = Vehicle.forSearch(r,s.player,function() return s.cab,model end,rules,false)
    assert(preview.economy==(model==basic))
    -- Leave the user's Comfort selection and the production quote unchanged.
    step("accept")
    step(nil,r.delay)
    assert(r.phase=="offer" and r.amount==32)
    local quote = Reputation.quote(r.rating,meters/1000,if preview.economy then 1 else 1.2)
    local frozen = expected[history][meters][if model==basic then 1 else 2]
    assert(quote.base==frozen)
    step("accept")
    local request = assert(Urgency.new(meters,drawUrgency))
    local offered = urgency=="urgent"
    local timed = offered and accept
    assert(request.status()==(if offered then "offered" else "ordinary"))
    assert(request.answer(accept)==offered)
    s.at(1)
    step()
    assert(r.phase=="board" and s.entered[1])
    s.inside,s.walking,s.sitting = true,false,s.entered[1]
    if not telemetry then s.body=nil end
    step()
    assert(r.phase=="drive" and request.board()==timed)
    assert(request.status()==(if timed then "running" elseif offered then "declined" else "ordinary"))
    -- Both clocks advance together. Distances are synthetic, never read from pickup.
    for ms=250,meters*100-250,250 do
        step(nil,0.25)
        assert(not r.reaction)
        assert(request.tick(250,false,r.distance,false)==nil)
    end
    s.at(2)
    step(nil,0.25)
    assert(r.phase=="exit" and s.writes==0)
    local outcome = request.tick(250,false,r.distance,true)
    assert(outcome==(if timed then "success" else nil))
    assert(request.compare({confirmed=false},2,10,10)==nil)
    s.inside,s.walking,s.sitting = false,true,nil
    step()
    local bill = r.receipt
    assert(r.phase=="checking" and bill and bill.result=="bank")
    local exit = {confirmed=not r.passenger,hasTelemetry=bill.stars~=nil}
    local tips = request.compare(exit,bill.tip,10,10)
    if timed then
        assert(tips.multiply==(if telemetry then 20 else 0))
        assert(tips.guarantee==(if telemetry then 100 else 0))
        assert(Reputation.total(quote,tips.guarantee)==frozen+tips.guarantee)
    else
        assert(tips==nil)
    end
    assert(request.compare(exit,bill.tip,10,10)==nil and quote.base==frozen)
    assert(s.draws==0 and bill.tip==(if telemetry then 2 else 0))
    assert(bill.amount==(if telemetry then 34 else 32))
    assert(s.writes==1 and s.balance==100+bill.amount and #r.history==1)
    assert(r.ratings==history..(if telemetry then "5" else ""))
end

local runs = 0
for _,model in {basic,premium,unknown} do
    for _,history in {"","1","45"} do
        for _,seed in {130,1} do
            for _,meters in {600,4000} do
                for _,telemetry in {false,true} do
                    for _,urgency in {"urgent","ordinary"} do
                        for _,accept in {false,true} do
                            replay(model,history,seed,meters,telemetry,urgency,accept)
                            runs+=1
                        end
                    end
                end
            end
        end
    end
end
assert(runs==288)
print("PASS",runs,"combined forecasts, isolated trip charges, tips and ratings")
