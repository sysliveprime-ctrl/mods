-- Check component boundaries independently of a complete ride.
local Game = require("./game")
local create = require("./fake_world")
local models = require("../scripts/lib/yandaxi_models")

local seen,ids,styles = {},{},{}
local known,unique = 0,0
for _, entry in models do
    assert(entry.model:match("^0x%x+$") and #entry.model==18 and not seen[entry.model])
    assert(type(entry.style)=="string")
    styles[entry.style]=(styles[entry.style] or 0)+1
    if entry.outfit then
        assert(entry.outfit>0 and entry.outfit<=0xFFFFFFFF)
        known+=1
        if not ids[entry.outfit] then unique+=1 end
        ids[entry.outfit]=true
    end
    seen[entry.model] = true
end
assert(#models>=150 and #models<=300 and known==24 and unique==17)
for _,style in {"local","office","street","sport","beach","tourist","club","luxury","rural","industrial","airport","port"} do
    assert(styles[style]>=2,style)
    styles[style]=nil
end
assert(next(styles)==nil,"unknown passenger style")
print("PASS unique civilian models, 24 fallback pairs and 17 outfit IDs")

local a,b = create(),create()
local first,second = Game.new(a.host,a.dispatch),Game.new(b.host,b.dispatch)
assert(not first.prepare(a.player,0) and not second.prepare(b.player,0))
for _,case in {
    {"vehicle",nil,"absent"}, {"vehicle","other","differentCab"},
    {"driver",nil,"notDriving"}, {"gone",a.player,"unavailable"}, {"dead",a.player,"dead"},
} do
    local old = a[case[1]]
    a[case[1]] = case[2]
    assert(first.driverStatus(a.player)==case[3] and first.check(a.player,false)=="driver")
    a[case[1]] = old
    assert(first.driverStatus(a.player)=="ready")
end
first.release()
assert(not next(a.active) and not first.capacity(1) and a.writes==0)
assert(next(b.active) and second.capacity(1) and b.writes==0)
second.release()
assert(not next(b.active) and not second.capacity(1))
print("PASS driver observations, unchanged cancellation and independent worlds")

-- VISE 0.9.5 reads an empty bank as zero but only creates cash in a wallet.
local payments = require("../scripts/lib/yandaxi_payments")
local BANK, WALLET = 0x545AA73A, 0x96F2DE61
local function paymentCase(failure)
    local world, writes = {}, 0
    local funds = {[BANK]=100, [WALLET]=0}
    local account = payments(world,{
        resolve=function() return true end,
        call=function(_,_,key,delta)
            if delta==0 then
                if writes>0 and failure=="mismatch" then return 0 end
                return funds[key]
            end
            writes+=1
            if key==BANK and funds[key]==0 then return -1 end
            funds[key]+=delta
            return if failure=="uncertain" then -1 else funds[key]
        end,
    })
    return world, account, funds, function() return writes end
end

for _,stage in {"prepare","quote","arrival"} do
    local world, account, funds, writes = paymentCase(nil)
    if stage=="prepare" then funds[BANK]=0 end
    assert(not account.prepare(1))
    if stage=="quote" then funds[BANK]=0 end
    assert(world.capacity(54))
    assert(writes()==0)
    if stage=="prepare" or stage=="quote" then
        funds[BANK]=5 -- once selected, stay on the wallet
    else
        funds[BANK]=0
    end
    assert(world.credit(54)=="wallet",stage)
    assert(writes()==1 and funds[WALLET]==54)
end
for _,wallet in {-1,999999946} do
    for _,stage in {"prepare","quote","arrival"} do
        local world, account, funds, writes = paymentCase(nil)
        funds[WALLET]=wallet
        if stage=="prepare" then
            funds[BANK]=0
            assert(account.prepare(54)=="money")
        else
            assert(not account.prepare(54))
            if stage=="quote" then
                funds[BANK]=0
                assert(not world.capacity(54))
            else
                assert(world.capacity(54))
                funds[BANK]=0
                assert(world.credit(54)=="unknown")
            end
        end
        assert(writes()==0)
    end
end
for _,mode in {"confirmed","uncertain","mismatch"} do
    local world, account, funds, writes = paymentCase(mode)
    funds[BANK], funds[WALLET]=0,999999945
    assert(not account.prepare(54) and world.capacity(54))
    assert(world.credit(54)==(if mode=="confirmed" then "wallet" else "unknown"))
    assert(writes()==1 and funds[WALLET]==999999999)
end
print("PASS empty BuckMe before quote or payout, wallet limits and single $54 write")

local City = require("../scripts/lib/yandaxi_city")
local city = City.new(function(low,high) return if high==100 then low else high end)
for _,urgent in {false,true} do
    local maxTip = city.maxTip(urgent)
    assert(maxTip==(if urgent then 100 else 10))
    assert(city.tip(5,urgent)==maxTip)
    for stars=1,5 do
        assert(city.tip(stars,urgent)<=maxTip)
    end
end
print("PASS maximum possible City tip matches reserved amount")

local Quality = require("../scripts/lib/yandaxi_quality")
assert(first.health()==nil)
assert(not first.check(a.player,true))
local samples = Quality.new(first)
a.body=0.97
assert(Quality.damage(samples,0,false))
assert(not Quality.damage(samples,1,false))
local stars,why = Quality.score(samples,false)
assert(stars==3 and why=="damage")
assert(Quality.score(Quality.new(first),false)==5)
print("PASS fresh sampling baseline and one penalty per impact")

-- Keep the vehicle aligned with the velocity to isolate changes of course.
local function corner()
    local angle,side,speed = 0,0,20
    local ride = Quality.new({
        health=first.health,
        motion=function()
            if side==nil then return nil,nil,nil end
            return speed*math.sin(angle),speed*math.cos(angle),side
        end,
    })
    assert(not Quality.motion(ride,0.2))
    return function(delta,slip,velocity,dt,deferRequest)
        angle+=delta or 0
        side=if delta==nil then nil else slip or 0
        speed=velocity or 20
        return Quality.motion(ride,dt or 0.2,deferRequest)
    end,ride
end
for _,sign in {-1,1} do
    local steer,ride = corner()
    for _=1,5 do assert(not steer(sign*0.09)) end -- ~9 m/s²
    for _=1,3 do assert(not steer(sign*0.14)) end -- brief peak before reversal
    for _=1,3 do assert(not steer(-sign*math.asin(0.12))) end -- exactly 12 m/s²
    assert(steer(-sign*0.11)=="turn")
    for _=1,30 do assert(not steer(-sign*0.11)) end
    local rating,reason = Quality.score(ride,false)
    assert(rating==5 and not reason and city.review(rating,reason,false)=="great")
    assert(not Quality.unhappy(ride,false) and ride.motion.strikes==0)
    for _=1,21 do assert(not steer(0)) end
    for _=1,3 do assert(not steer(sign*0.11)) end
    assert(steer(sign*0.11)=="turn")
    for _=1,30 do assert(not steer(sign*0.11)) end
    rating,reason = Quality.score(ride,false)
    assert(rating==4 and reason=="turn" and city.review(rating,reason,false)=="turn")
    assert(Quality.unhappy(ride,false) and not Quality.unhappy(ride,true))
    rating,reason = Quality.score(ride,true)
    assert(rating==5 and not reason and city.review(rating,reason,true)=="rush")
end
print("PASS reversal restarts the window, one request per ride, repeat costs one star unless urgent")

for _,peak in {2,5,28} do
    for _,slide in {false,true} do
        local steer,ride = corner()
        for i=1,55 do
            local event = steer(if i==peak and not slide then 0.13 else 0.11,if i==peak and slide then 7 else 0)
            assert(event==(if i==4 then "turn" else nil))
            assert(ride.motion.strikes==(if i>=math.max(peak,4) then 1 else 0))
        end
        assert(Quality.score(ride,false)==4)
    end
end
print("PASS a peak above 12 or slide before or after a request counts once, even past cooldown")

for _,mode in {"same turn","later turn","simultaneous complaint"} do
    local steer,ride = corner()
    local earlier = mode~="same turn"
    if earlier then
        for _=1,4 do assert(not steer(0.11,0,20,0.2,true)) end
        for _=1,21 do assert(not steer(0,0,20,0.2,true)) end
    end
    if mode=="simultaneous complaint" then
        for _=1,3 do assert(not steer(0.11,7,20,0.2,true)) end
        assert(steer(0.11,7)=="turn")
        for _=1,30 do assert(not steer(0),"duplicate turn complaint") end
        assert(ride.motion.strikes==1)
        continue
    end
    for _=1,4 do assert(not steer(0.11,0,20,0.2,true)) end
    assert(ride.motion.strikes==0)
    assert(not steer(0.11,7,20,0.2,true))
    assert(ride.motion.strikes==1)
    -- Upgrading this turn cancels only its own request. A completed
    -- borderline turn still needs its warning, even between samples.
    assert(steer(0,0,20,0.05)==(if earlier then "turn" else nil))
    for _=1,30 do assert(not steer(0)) end
    for _=1,3 do assert(not steer(0.11)) end
    assert(steer(0.11)=="turn")
    assert(Quality.score(ride,false)==(if earlier then 3 else 4))
    assert(Quality.score(ride,true)==5 and not Quality.unhappy(ride,true))
end
print("PASS a slide during deferred speech costs once and preserves any earlier request and rush rules")

do
    local steer,ride = corner()
    for _=1,14 do assert(not steer(0,0,35)) end
    assert(steer(0,0,35)=="speed")
    for _=1,19 do assert(not steer(0.11)) end -- still inside the four-second cooldown
    assert(not steer(0))
    for _=1,3 do assert(not steer(0.11)) end
    assert(steer(0.11)=="turn")
    local rating,reason = Quality.score(ride,false)
    assert(rating==4 and reason=="speed" and city.review(rating,reason,false)=="speed")
end
print("PASS a request preserves an earlier speeding penalty and its review")

do
    local steer,ride = corner()
    for _,gap in {"missing","long frame"} do
        for _=1,3 do assert(not steer(0.13)) end
        if gap=="missing" then assert(not steer(nil)) else assert(not steer(0,0,20,0.6)) end
        assert(not steer(0))
    end
    for speed=20,13,-1 do assert(not steer(0,0,speed)) end
    assert(not steer(0))
    for _=1,3 do assert(not steer(0.11)) end
    assert(steer(0.11)=="turn" and ride.motion.strikes==0)
    local body = a.body
    a.body-=0.04
    assert(Quality.damage(ride,0,false))
    a.body=body
    local rating,reason = Quality.score(ride,false)
    assert(rating==3 and reason=="damage" and city.review(rating,reason,false)=="damage")
    ride.world.health=function() return nil end
    rating,reason = Quality.score(ride,false)
    assert(not rating and not reason and not city.review(rating,reason,false))
end
print("PASS interrupted motion and braking, independent damage and missing final health after request")

-- Use the native adapter here to catch accidental loss of the slide sign.
for _,sign in {-1,1} do
    local ride = Quality.new(first)
    local function slide(side,forward)
        a.vx,a.speed=sign*side,forward
        return Quality.motion(ride,0.2)
    end
    for _=1,5 do assert(not slide(7.5,10)) end -- exactly 45 km/h
    for _=1,5 do assert(not slide(6.9,13)) end -- below 25 km/h sideways
    for _=1,3 do assert(not slide(25/3.6,13)) end
    for _=1,3 do assert(not slide(-25/3.6,13)) end
    assert(slide(-25/3.6,13)=="turn")
end
print("PASS signed slide thresholds, reversal and sustained slide in either direction")
