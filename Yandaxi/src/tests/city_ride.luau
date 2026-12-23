-- Ride owns the lifecycle. A deterministic City records the inputs it sees,
-- while fake_world exercises actual seat, GPS, health and account handling.
local City = require("../scripts/lib/yandaxi_city")
local Profile = require("../scripts/lib/yandaxi_profile")
local Ride = require("./controller")
local Game = require("./game")
local create = require("./fake_world")

local function rig(profile)
    local s = create()
    local w = Game.new(s.host,s.dispatch)
    local prepare, roads, capacity, credit = w.prepare, w.roads, w.capacity, w.credit
    s.vehicleInfo = {baseClass="comfort",class="comfort",blocked=false,reasons={}}
    s.credits = 0
    s.meters, s.estimate, s.source, s.demand = 600, true, "curve", 1.5
    s.quotes, s.rushes, s.customers, s.models = 0,0,0,0
    function w.prepare(player,amount)
        s.experimental = w.experimental
        return prepare(player,amount)
    end
    function w.roads(elapsed)
        local route = roads(elapsed)
        if not route then return route end
        route.trip, route.tripEstimate, route.source = s.meters, s.estimate, s.source
        return route
    end
    function w.demand() return s.demand end
    function w.vehicleStatus(player)
        assert(player==s.player)
        s.models += 1
        return s.vehicleInfo
    end
    function w.capacity(amount)
        s.reserve = amount
        return amount <= (s.room or math.huge) and capacity(amount)
    end
    function w.credit(amount)
        s.credits += 1
        return credit(amount)
    end
    local city = City.new()
    local quote = city.quote
    function city.quote(tariff,rating,meters,demand,experimental)
        s.quotes += 1
        s.rated, s.billed, s.pricing = rating, meters, experimental
        return quote(tariff,rating,meters,demand,experimental)
    end
    function city.customer()
        s.customers += 1
        s.tipped = nil
        return 12
    end
    function city.rush(meters,force)
        s.rushes += 1
        assert(meters==600)
        return if force==false then nil else 10
    end
    function city.tip(stars,won)
        assert(stars and type(won)=="boolean" and not s.tipped)
        s.tipped = stars
        return if won then 100 else 1
    end
    local r = Ride.new(w,"4",function(value) s.saved=value end,s.random,city,profile)
    function s.tick(dt,command)
        local event, err, settled = Ride.step(r,s.player,dt,command)
        s.settled = settled
        assert(event~="error",tostring(err))
        return event
    end
    function s.offer()
        if r.phase=="home" then s.tick(0,"accept") end
        assert(r.phase=="checking" and s.tick(2)=="alert" and r.phase=="offer")
    end
    function s.drive()
        if r.phase~="offer" then s.offer() end
        local seconds = r.seconds
        s.tick(4,"accept")
        s.at(#s.routes)
        s.tick(8)
        assert(r.phase=="board")
        s.inside, s.walking, s.sitting = true,false,2
        s.tick(5)
        assert(r.phase=="drive" and r.seconds==seconds)
    end
    function s.drop(dt)
        s.at(#s.routes)
        s.tick(dt)
        assert(r.phase=="exit")
        s.inside, s.walking, s.sitting = false,true,nil
        s.tick(3)
        assert(s.settled==r.receipt)
        return assert(r.receipt)
    end
    return s,r
end

for _,mode in {"wait","late","partial","destination"} do
    local s,r=rig()
    s.drive()
    assert(r.urgent and r.seconds==10)
    if mode=="wait" or mode=="late" then
        s.vehicle,s.driver=nil,nil
        s.tick(2)
        assert(r.driverWait==28 and r.seconds==8)
        s.tick(0)
        assert(r.driverWait==28 and r.seconds==8)
        s.tick(if mode=="late" then 9 else 2)
        s.driver,s.vehicle=s.player,s.cab
        local receipt=s.drop(1)
        assert(receipt.rushWon==(mode=="wait") and s.writes==1)
    else
        s.body=0.89
        s.tick(0.5)
        s.tick(3)
        if mode=="destination" then s.at(2) else s.y+=550 end
        s.body=0.78
        s.tick(0.5)
        if mode=="partial" then
            assert(r.earlyStop and r.rushWon==false and not r.seconds and s.writes==0)
            s.tick(1)
        end
        assert(r.phase=="exit")
        s.inside,s.walking,s.sitting=false,true,nil
        s.tick(0)
        local bill=r.receipt
        if mode=="partial" then
            assert(bill.earlyStop and not bill.urgent and bill.tripMeters==600 and bill.review=="damage")
            assert(bill.quotedBase==78 and bill.tripSource=="curve" and bill.fareType=="curve")
            assert(bill.tip==0 and bill.base==bill.amount and bill.amount==37 and s.saved=="41")
        else
            assert(not bill.earlyStop and bill.rushWon and bill.stars==5 and s.saved=="45")
        end
        assert(s.writes==1 and #r.history==1)
    end
end
print("PASS urgent countdown through driver absence, early receipt and destination precedence")

do
    local s,r = rig()
    assert(r.dev.experimental)
    assert(r.dev.urgent==nil and r.dev.demand==nil)
    s.vehicleInfo = {baseClass="comfort",class="economy",blocked=false,reasons={"body"}}
    s.offer()
    assert(s.experimental and s.pricing and s.billed==600)
    assert(s.models==1 and s.rushes==1 and r.tariff=="economy" and r.urgent and r.amount==65)
end
print("PASS city defaults enable routing, pricing, class and rush without forcing events")

do
    local s,r = rig()
    r.dev.experimental = false
    r.dev.urgent = true
    s.drive()
    assert(s.experimental==false and s.pricing==false and s.models==1 and s.rushes==0)
    assert(s.reserve==58 and r.amount==48 and not r.locked and not r.urgent)
    local first = s.drop(1)
    assert(first.amount==49 and first.tip==1 and first.multiplier==1 and first.demand==1.5)
    assert(first.client==12 and first.review=="great" and first.fareType=="fixed")
    assert(first.tripMeters==600 and first.tripEstimate and not first.rushWon)
    s.drive()
    assert(r.client==12 and s.rated==4.5)
    local second = s.drop(2)
    assert(second.tip==1 and second.review=="great" and second.client==first.client)
    assert(r.history[2]==first and r.history[1]==second)
    assert(s.saved=="455" and s.writes==2 and s.balance==198 and r.income==98)
end
print("PASS city opt-out, demand, same name, rating and independent receipts")

do
    local s,r = rig()
    s.vehicleInfo = {baseClass="comfort",class="economy",blocked=false,reasons={"body"}}
    r.dev = {experimental=true,demand=2,urgent=true}
    s.offer()
    assert(s.experimental and s.pricing and s.billed==600 and s.rated==4)
    assert(r.economy and r.reasons[1]=="body" and r.amount==87 and r.multiplier==1.1 and s.reserve==187)
    assert(r.urgent and r.seconds==10)
    r.dev.urgent,r.dev.demand = false,3
    s.vehicleInfo.class, s.vehicleInfo.reasons[1], s.meters, s.demand = "comfort", nil, 700, 1
    s.drive()
    s.tick(9)
    assert(r.seconds==1)
    s.tick(0)
    assert(r.seconds==1 and s.writes==0)
    s.meters = 600
    local row = s.drop(1)
    assert(row.base==87 and row.reasons[1]=="body" and row.economy and row.demand==2 and row.multiplier==1.1)
    assert(row.urgent and row.seconds==0 and row.rushWon and row.amount==187)
    assert(s.quotes==1 and s.models==1 and s.writes==1 and s.draws==0)
    s.offer()
    assert(not r.economy and not r.locked and not r.urgent and not r.seconds)
    assert(r.amount==156 and s.reserve==166 and s.rated==4.5)
    s.tick(0,"skip")
    s.tick(0,"right")
    s.tick(0,"left")
    assert(not r.economy)
    s.tick(0,"right")
    assert(not r.economy)
    s.tick(0,"back")
    s.offer()
    assert(r.tariff=="comfort" and r.amount==156)
    local options, city = r.dev, r.city
    Ride.reset(r,false)
    assert(r.dev==options and r.city==city and r.dev.urgent==false and not r.seconds)
end
print("PASS frozen terms, exact deadline, automatic tariff recovery, no manual choice and reset")

for _,urgent in {true,false} do
    local s,r = rig()
    r.dev.experimental, r.dev.urgent = true,urgent
    local required = 78 + (if urgent then 100 else 10)
    s.room = required-1
    s.tick(0,"accept")
    assert(not s.tick(2) and r.phase=="home" and r.reason=="money" and s.reserve==required)
    assert(not r.economy and not r.locked and s.customers==0 and s.writes==0 and #s.routes==0)
    s.room = required
    s.offer()
    s.tick(15)
    assert(r.phase=="home" and not r.economy and not r.urgent and not r.seconds)
end
print("PASS capacity before alert includes the maximum applicable tip, expiry restores tariff")

do
    local s,r = rig()
    r.dev.experimental, r.dev.urgent = true,true
    s.offer()
    assert(r.urgent and r.limit==10 and r.amount==78)
    s.tick(2,"left")
    assert(r.phase=="offer" and r.remaining==13 and r.urgent and r.seconds==10 and r.limit==10)
    s.tick(1,"left")
    assert(r.phase=="offer" and r.remaining==12 and r.urgent and r.amount==78)
    assert(s.quotes==1 and s.customers==1 and s.rushes==1 and #s.routes==0)
    s.drive()
    local row = s.drop(1)
    assert(row.urgent and row.rushWon and row.base==78)
    s.offer()
    assert(r.urgent and r.seconds==10)
    s.drive()
    s.tick(1,"left")
    assert(r.urgent and r.seconds==9 and s.drop(1).rushWon)
end
print("PASS left leaves urgency unchanged, preserving the price, client and offer clock")

for _,meters in {0,-1,math.huge,0/0,false,30000.01} do
    local s,r = rig()
    r.dev.experimental, r.dev.urgent = true,true
    s.meters = meters or nil
    s.offer()
    assert(not s.billed and s.rushes==0 and not r.urgent and r.amount==84 and r.fareType=="fallback")
    assert(not r.tripMeters)
end
for _,source in {"curve","catalog",false} do
    for _,flag in {"yes","no","missing"} do
        local s,r = rig()
        r.dev.experimental, r.dev.urgent = true,true
        s.source = source or nil
        s.estimate = if flag=="missing" then nil else flag=="yes"
        s.offer()
        assert(r.tripMeters==600 and r.tripEstimate==s.estimate and r.tripSource==s.source)
        if source=="curve" then
            assert(s.billed==600 and s.rushes==1 and r.urgent and r.amount==78)
        else
            assert(not s.billed and s.rushes==0 and not r.urgent and r.amount==84)
        end
    end
end
print("PASS experimental pricing and rush require a valid curve regardless of the estimate flag")

do
    local s,r = rig()
    r.dev.experimental = true
    function r.world.roads() return false,nil,9900,false,"catalog" end
    local plan = r.world.plan
    function r.world.plan(here) return here~=nil and plan(here) end
    function r.world.fallbackPickup()
        r.world.clearRoutes()
        s.demand = 3
        return {pickup=400,pickupEstimate=true,trip=600,tripEstimate=true,source="curve"}
    end
    s.offer()
    assert(r.estimate and r.meters==400 and s.billed==600 and r.urgent and r.amount==156)
end
do
    local s,r = rig()
    r.dev.experimental = true
    function r.world.roads() return false,nil,600,false,"curve" end
    function r.world.fallbackPickup() return false end
    s.tick(0,"accept")
    assert(not s.tick(5) and r.phase=="home" and r.reason=="road")
    assert(not r.tripSource and not r.tripMeters and not r.urgent and not r.receipt)
    assert(not next(s.active) and #s.routes==0 and s.writes==0 and s.quotes==0 and s.customers==0)
end
print("PASS fallback uses the replacement route or closes a rejected search before quoting")

for _,mode in {"late","moving","delay","no health","lost health","damage"} do
    local s,r = rig()
    r.dev.experimental = true
    if mode=="no health" then s.body=nil end
    s.drive()
    if mode=="moving" then
        s.at(#s.routes)
        s.speed = 2
        s.tick(10)
        assert(r.seconds==0 and r.phase=="drive")
        s.speed = 0
    elseif mode=="delay" then
        local leave = r.world.leave
        r.world.leave = function() return false end
        s.at(#s.routes)
        s.tick(8)
        r.world.leave = leave
    elseif mode=="damage" then
        s.body = 0.96
    elseif mode=="lost health" then
        s.engine = nil
    end
    local row = s.drop(if mode=="late" then 10.001 elseif mode=="delay" then 4 else 0)
    assert(s.writes==1 and row==r.history[1] and r.count==1 and row.base==78)
    if mode~="late" and mode~="moving" then
        assert(row.rushWon and row.tip==100 and row.stars==5 and not row.why)
        assert(row.review=="rush" and s.tipped==5 and s.saved=="45" and not r.reaction and r.farewell=="bye")
        if mode=="delay" then assert(row.seconds==2) end
    else
        assert(not row.rushWon and row.seconds==0 and row.tip==1 and row.stars==5 and s.saved=="45")
    end
end
print("PASS on-time rush guarantees five stars even with missing health, damage or delayed exit")

for _,mode in {"on time","late","late damage","ordinary"} do
    local s,r = rig()
    if mode=="ordinary" then r.dev.urgent=false end
    s.offer()
    s.drive()
    s.vx,s.speed=7,13
    for _=1,3 do s.tick(0.2) end
    assert(r.reaction~="turn" and r.samples.motion.strikes==0)
    s.tick(0.2)
    assert(r.reaction=="turn" and s.lines[1]==0x26EE6CFC)
    s.vx,s.speed=0,36
    for _=1,36 do s.tick(0.2) end
    assert(r.reaction=="speed" and s.lines[2]==0x26EE6CFC)
    s.speed=0
    if mode=="late damage" then s.body=0.96 end
    local row=s.drop(if mode=="on time" then 2 else 2.001)
    assert(s.writes==1 and s.tipped==row.stars and row==r.history[1])
    if mode=="ordinary" then
        assert(not row.urgent and row.stars==3 and row.review=="speed" and not r.reaction and r.farewell=="curt")
    elseif mode=="late damage" then
        assert(not row.rushWon and row.stars==3 and row.review=="damage" and not r.reaction and r.farewell=="curt")
    else
        assert(row.rushWon==(mode=="on time") and row.stars==5 and s.saved=="45")
        assert(not row.why and not r.reaction and r.farewell=="bye" and row.review==(if row.rushWon then "rush" else "great"))
    end
end
print("PASS rush retains audible complaints without turn or speed penalties, ordinary rides retain penalties")

do
    local s,r = rig()
    r.dev.experimental = true
    s.drive()
    s.sitting = nil
    s.tick(1)
    assert(r.seconds==9)
    s.sitting = 2
    s.tick(1,"skip")
    assert(r.confirm and r.seconds==8)
    s.tick(0,"back")
    assert(not r.confirm and r.seconds==8)
    local row = s.drop(8.001)
    assert(not row.rushWon and row.tip==1 and s.writes==1)
end
print("PASS seat lookup lag and dismissed cancellation leave the active driving clock intact")

for _,elapsed in {9.5,10,10.001} do
    local s,r = rig()
    r.dev.experimental = true
    s.drive()
    s.tick(9)
    s.sitting = nil
    s.at(#s.routes)
    s.tick(elapsed-9)
    assert(r.phase=="exit" and r.rushWon==(elapsed<=10) and s.leaves==1)
    s.tick(2)
    assert(r.phase=="exit" and s.writes==0 and not s.tipped and not r.receipt)
    s.inside, s.walking = false,true
    s.tick(0.1)
    local row = assert(r.receipt)
    assert(row.rushWon==(elapsed<=10) and row.seconds==math.max(0,10-elapsed))
    assert(row.tip==(if elapsed<=10 then 100 else 1) and s.writes==1 and row==r.history[1])
end
do
    local s,r = rig()
    r.dev.experimental = true
    s.drive()
    s.tick(9)
    s.sitting, s.inside, s.walking = nil,false,true
    s.at(#s.routes)
    s.tick(1)
    assert(r.phase=="drive" and not r.rushWon and s.leaves==0)
    s.tick(1)
    assert(r.phase=="home" and r.reason=="lost" and s.writes==0 and not s.tipped)
end
print("PASS missing seat index requires in-cab confirmation for an on-time stop and actual exit for payment")

for _,percentile in {50,51} do
    for _,elapsed in {48.75,48.751} do
        local s,r = rig()
        -- Use production rules at the five-star tip cutoff for a 600 m rush trip.
        local rules=City.new(function(low,high)
            return if high==100 then percentile else low
        end)
        r.city.rush,r.city.tip=rules.rush,rules.tip
        r.dev.urgent=true
        s.drive()
        assert(r.limit==48.75)
        s.engine=nil
        local row=s.drop(elapsed)
        if elapsed==48.75 then
            assert(row.rushWon and row.review=="rush" and row.stars==5 and s.saved=="45")
            assert(row.tip==(if percentile==50 then 3 else 0))
        else
            assert(not row.rushWon and not row.review and not row.stars and row.tip==0)
            assert(not s.saved and row.amount==row.base)
        end
        assert(s.writes==1 and s.balance==100+row.amount)
    end
end
print("PASS production deadline, five-star tip threshold and late missing health")

for _,mode in {"skip","exit","throw","uncertain"} do
    local s,r = rig()
    r.dev.experimental = true
    s.drive()
    if mode=="skip" then
        s.tick(1,"skip")
        s.tick(1,"skip")
        assert(r.phase=="cancel" and not r.seconds)
    elseif mode=="exit" then
        s.at(#s.routes)
        s.tick(2)
        s.x += 50
    else
        s[mode] = true
        assert(s.drop(1).result=="unknown")
    end
    s.inside,s.walking,s.sitting = false,true,nil
    for _=1,5 do s.tick(1) end
    assert(r.count==0 and r.income==0 and #r.history==0)
    if mode=="skip" or mode=="exit" then
        assert(s.writes==0 and not s.saved and not r.receipt and not r.rushWon)
    else
        assert(s.writes==1 and s.saved=="45" and r.phase=="receipt")
    end
end
print("PASS cancelled or failed exit never pays, uncertain payment never repeats or enters history")

do
    local s,r = rig()
    s.drive()
    local bill = s.drop(1)
    assert(r.phase=="checking" and s.settled==bill)
    s.tick(0.1)
    assert(r.receipt==bill and not s.settled and s.writes==1)
end
print("PASS settlement signal is emitted once while the completed receipt stays visible")

do
    local s,r=rig()
    r.dev.experimental=true
    s.drive()
    assert(r.urgent)
    s.sitting=nil
    s.body=0.90
    s.tick(0.5)
    s.tick(3)
    s.body=0.78
    s.tick(0.5)
    assert(r.earlyStop and not r.urgent and not r.seconds and r.amount==r.partial and r.tripMeters==600)
end
print("PASS rush seat index gap still detects two impacts and removes the bonus")

-- Real City, Payments and Profile with only storage, vehicle observations,
-- route lengths and native calls under test control.
local function career(trips)
    local data = {driver_profile_v2="2:"..trips..":"..Profile.level(trips,4.2,nil)..":44445:"}
    local storage = {
        get=function(key) return data[key] end,
        set=function(key,value) data[key]=value end,
    }
    local profile = Profile.open(storage)
    local s,r = rig(profile)
    s.records = 0
    local record = profile.record
    function profile.record(receipt)
        s.records += 1
        return record(receipt)
    end
    s.vehicleInfo = {baseClass="business",class="business",blocked=false,reasons={}}
    s.meters = 3000
    r.city = City.new(function(low) return low end)
    r.dev.urgent = true
    function s.reload() return Profile.open(storage).state end
    return s,r
end

for _,trips in {49,99} do
    local s,r = career(trips)
    local old = if trips==49 then "comfort" else "comfort_plus"
    local new = if trips==49 then "comfort_plus" else "business"
    local preview = Ride.preview(r,s.player)
    assert(preview.level==old and preview.tariff==old and preview.reasons[1]=="level")
    assert(not preview.blocked and r.phase=="home" and not r.tariff and s.reads==0 and s.draws==0)
    s.tick(0,"accept")
    local checking = Ride.preview(r,s.player)
    assert(checking.tariff==old and checking.reasons[1]=="level")
    assert(#s.vehicleInfo.reasons==0 and r.phase=="checking" and not r.tariff)
    s.offer()
    assert(r.level==old and r.tariff==old and not r.blocked and r.ratingBefore==4.2)
    local order=r.id
    assert(r.quotedBase==(if trips==49 then 165 else 206))
    s.vehicleInfo.class,s.vehicleInfo.reasons[1] = "economy","unknown"
    s.drive()
    local row = s.drop(1)
    assert(row.id==order and row.tariffFactor==(if trips==49 then 1.2 else 1.5))
    assert(row.vehicleStatus.baseClass=="business" and row.vehicleStatus.class=="business")
    assert(row.tariff==old and row.level==old and row.ratingBefore==4.2 and not row.blocked)
    assert(row.reasons[1]=="level" and #row.vehicleStatus.reasons==0)
    assert(row.quotedBase==row.base and row.tip==3 and row.amount==(if trips==49 then 168 else 209))
    assert(row.tripMeters==3000 and row.tripSource=="curve" and row.fareType=="curve")
    assert(s.reload().trips==trips+1 and s.reload().level==new and r.phase=="checking")
    assert(r.receipt==row and s.models==3 and s.records==1 and s.credits==1 and s.writes==1)
    s.vehicleInfo.class,s.vehicleInfo.reasons = "business",{}
    s.offer()
    assert(r.id==order+1 and row.id==order)
    assert(r.level==new and r.tariff==new and r.amount==(if trips==49 then 206 else 275))
    assert(s.models==4 and r.ratingBefore==26/6 and r.history[1]==row and row.level==old)
    assert(not s.settled and s.records==1 and s.credits==1)
end
print("PASS previews, frozen vehicle reasons and 49/50 and 99/100 promotions on automatic offers")

for _,reason in {"repair","unavailable","vehicle"} do
    local s,r = career(100)
    s.tick(0,"accept")
    s.vehicleInfo.blocked,s.vehicleInfo.reasons = true,{reason}
    assert(Ride.preview(r,s.player).blocked)
    assert(not s.tick(2) and r.phase=="home" and not s.reserve)
    assert(r.reason==(if reason=="repair" then "damage" elseif reason=="unavailable" then "offline" else "vehicle"))
    assert(s.records==0 and s.credits==0 and s.writes==0 and not next(s.active))
end
print("PASS an unfit cab cannot receive an offer or a payment")

for _,source in {"catalog","curve"} do
    local s,r = career(100)
    s.source,s.meters,s.demand = source,if source=="curve" then 30001 else 3000,3
    s.drive()
    assert(r.fareType=="fallback" and not r.urgent and s.reserve==291)
    local row = s.drop(1)
    assert(row.base==281 and row.multiplier==1 and row.ratingBefore==4.2 and row.tripSource==source)
    assert(row.tripMeters==(if source=="catalog" then 3000 else nil))
    assert(row.fareType=="fallback" and row.tip==1 and s.reload().trips==101)
end
print("PASS catalog and invalid curve use one km without urgency or reputation through settlement")

for _,progress in {-0.1,0.95} do
    local s,r = career(100)
    s.drive()
    s.body=0.89
    s.tick(0.5)
    s.tick(3)
    local goal = s.routes[#s.routes]
    s.x += (goal.x-s.x)*progress
    s.y += (goal.y-s.y)*progress
    s.body=0.78
    s.tick(0.5)
    local expected = if progress<0 then 1 else 247
    assert(r.earlyStop and r.partial==expected and r.quotedBase==275)
    local row=s.drop(1)
    assert(row.amount==expected and row.stars==1 and row.tip==0 and row.quotedBase==275)
    assert(s.reload().trips==100 and s.credits==1 and s.writes==1)
end
print("PASS partial fare stays between one dollar and 90 percent even after driving on")

for _,wallet in {true,false} do
    local s,r = career(100)
    s.noBank,s.meters,s.demand = wallet,30000,3
    s.balance = 999999999-3891
    s.tick(0,"accept")
    assert(not s.tick(2) and r.phase=="home" and r.reason=="money" and s.reserve==3892)
    assert(s.writes==0 and s.credits==0 and s.records==0)
    s.balance -= 1
    r.city = City.new(function(low,high) return if high==10 then 10 else low end)
    s.drive()
    assert(r.amount==3792 and r.urgent and s.reserve==3892)
    local bill = s.drop(1)
    assert(bill.amount==3892 and bill.tip==100 and bill.result==(if wallet then "wallet" else "bank"))
    assert(s.balance==999999999 and r.income==3892 and s.reload().trips==101)
    s.tick(2)
    assert(r.phase=="home" and r.reason=="money" and not s.settled and r.history[1]==bill)
    assert(s.records==1 and s.credits==1 and s.writes==1)
end
print("PASS bank and wallet reserve exactly 3892, pay once and reject the next automatic offer")

for _,mode in {"no telemetry","one star","throw","uncertain","filled","partial","cancel","auto failure"} do
    local s,r = career(100)
    r.dev.urgent = false
    if mode=="no telemetry" then s.engine=nil end
    s.drive()
    if mode=="partial" then
        s.body=0.89
        s.tick(0.5)
        s.tick(3)
        s.y+=550
        s.body=0.78
        s.tick(0.5)
        assert(r.earlyStop and r.quotedBase==275 and r.amount==r.partial)
    elseif mode=="cancel" then
        s.tick(1,"skip")
        s.tick(1,"skip")
        s.inside,s.walking,s.sitting = false,true,nil
        s.tick(1)
        assert(r.phase=="home" and not r.receipt and s.credits==0 and s.records==0 and s.writes==0)
        assert(s.reload().trips==100 and s.reload().ratings=="44445")
        continue
    elseif mode=="one star" then s.body=0.70
    elseif mode=="filled" then s.balance=999999999
    elseif mode=="auto failure" then r.world.prepare=function() return "road" end
    else s[mode]=true end
    local row = s.drop(1)
    if mode=="no telemetry" then
        assert(not row.stars and not row.review and row.tip==0 and s.reload().ratings=="44445")
    elseif mode=="partial" or mode=="one star" then
        assert(row.stars==1 and row.tip==0 and s.reload().ratings=="444451")
        assert(row.quotedBase==275 and row.tripMeters==3000 and row.ratingBefore==4.2)
        if mode=="partial" then
            assert(row.earlyStop and row.base<275 and row.base==row.amount)
        else
            assert(not row.earlyStop and row.base==275)
        end
    else
        assert(row.stars==5 and s.reload().ratings=="444455")
    end
    local failed = mode=="throw" or mode=="uncertain" or mode=="filled"
    assert(row.result==(if failed then "unknown" else "bank"))
    assert(s.reload().trips==(if failed or mode=="partial" then 100 else 101))
    assert(r.income==(if failed then 0 else row.amount))
    if mode=="auto failure" then assert(r.phase=="home" and r.reason=="road" and s.settled==row) end
    for _=1,5 do
        s.tick(0.1)
        assert(not s.settled and s.credits==1 and s.records==1)
    end
    assert(s.writes==(if mode=="filled" then 0 else 1))
end
print("PASS career counts only confirmed full trips, retains independent stars and never retries credit")

-- Cross midnight and close the shift mid-window. No change of wall clock.
for _,mode in {"paid","wallet","expired","rollback","partial","unknown","cancel","capacity","missing","rejected","max"} do
    local s,r=career(100)
    local now=1439
    r.world.gameMinute=function() return now end
    r.profile.beginDay(now)
    for _=1,19 do assert(r.profile.record({result="bank",window=now})) end
    assert(s.reload().day.count==19 and s.reload().trips==119)
    now+=1
    s.noBank=mode=="wallet"
    if mode=="max" then
        s.meters,s.demand=30000,3
        r.city=City.new(function(low,high) return if high==10 then 10 else low end)
    end
    if mode=="capacity" then
        s.room=1300
        s.tick(0,"accept")
        s.tick(2)
        assert(r.reason=="money" and s.reserve==1375 and s.credits==0,s.reserve)
        continue
    end
    s.drive()
    assert(s.reserve==(if mode=="max" then 4892 else 1375) and s.reload().day.start==1439,s.reserve)
    if mode=="cancel" then
        s.tick(1,"skip")
        s.tick(1,"skip")
        s.inside,s.walking,s.sitting = false,true,nil
        s.tick(1)
        assert(s.reload().day.count==19 and s.credits==0 and r.phase=="home")
        continue
    elseif mode=="unknown" then s.uncertain=true
    elseif mode=="rejected" then s.balance=999999999
    elseif mode=="expired" then now=1439+1440
    elseif mode=="rollback" then now=0
    elseif mode=="missing" then now=nil
    elseif mode=="partial" then
        s.body=0.89
        s.tick(0.5)
        s.tick(3)
        s.body=0.78
        s.tick(0.5)
        assert(r.earlyStop)
    else now=1439+1439 end
    local balance=s.balance
    local bill=s.drop(1)
    local d=s.reload().day
    assert(s.credits==1)
    if mode=="paid" or mode=="wallet" or mode=="max" then
        if mode=="max" then assert(bill.amount==4892) end
        assert(bill.bonus==1000 and bill.amount==bill.base+bill.tip+1000 and r.income==bill.amount)
        assert(s.balance==balance+bill.amount and s.reload().trips==120)
        assert(not d.pending and d.count==20 and not r.profile.reserveBonus(d.start))
        assert(r.profile.record({result="bank",window=d.start}))
        assert(s.reload().day.count==20)
        assert(r.profile.reset(true,true))
        assert(s.reload().trips==0 and s.reload().day.count==20)
    else
        assert(not bill.bonus and d.count==19 and d.pending==(mode=="unknown"),mode)
        if mode=="unknown" then
            assert(bill.result=="unknown" and r.income==0 and not r.profile.reserveBonus(d.start))
        elseif mode=="expired" then
            r.profile.beginDay(now)
            assert(s.reload().day.start==now and s.reload().day.count==0)
        end
    end
end
do
    local s,r=career(0)
    r.world.gameMinute=function() return 720 end
    s.offer()
    assert(not s.reload().day)
    s.drive()
    assert(s.reload().day.start==720)
    s.drop(1)
    assert(s.reload().day.count==1)
end
print("PASS daily payout, account headroom, bank and wallet, pending credit, cancellations and clock boundaries")
