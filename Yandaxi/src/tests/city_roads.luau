-- Offline only. Exercise the shipping adapter against a simulated host.
local Game = require("./game")
local create = require("./fake_world")

local function kerb(dx,label,area)
    return {x=1420+dx,y=211,z=2.1,label=label,area=area or 4}
end
local start,near,far = kerb(0,1),kerb(1800,2),kerb(4000,3)
local choose = Game.dispatch({start,near,far,kerb(1801,1),kerb(2400,4,3),kerb(4001,5)})
do
    local reverse = {from=3,to=1}
    for _,case in {
        {{},{},nil,true,far},
        {{},{},nil,false,near},
        {{reverse},{},nil,true,near},
        {{},{reverse},nil,true,near},
        {{},{},reverse,true,near},
    } do
        local a,b = choose(start,case[1],case[2],case[3],case[4])
        assert(a==start and b==case[5])
    end
    local catalog = require("../scripts/lib/yandaxi_places")
    local dispatch = Game.dispatch(catalog)
    local long = 0
    for i,here in catalog do
        math.randomseed(i)
        local ordinary = dispatch(here,{},{})
        math.randomseed(i)
        local a,b = dispatch(here,{},{},nil,true)
        assert(a==ordinary and a.label~=b.label and (a.area==3)==(b.area==3))
        local d = math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
        assert(d>=400 and d<=4000)
        if d>1800 then
            assert(a.area~=3)
            long+=1
        end
    end
    assert(long>0 and long<#catalog)
    print("PASS same pickup across catalog, zones, distance, labels, history and rejection",long,#catalog)
end

do
    math.randomseed(1907)
    local s = create()
    s.nodes = true
    local w = Game.new(s.host,choose)
    local long = 0
    for i=1,4100 do
        w.experimental = i>100
        assert(w.prepare(s.player,0)==nil and w.from==1)
        if w.to==3 then
            assert(w.experimental)
            long+=1
            s.ready = false
            assert(w.roads(3)==false and w.plan(nil))
            s.ready = true
            assert(w.from==1 and w.to==2)
        end
        w.release()
    end
    assert(long>320 and long<480 and not next(s.active))
    print("PASS experimental attempts, ordinary retry, probe cleanup",long,4000)
end

local function pair() return start,near end
local function roads(mode)
    local s = create()
    local samples,eta = 0,0
    s.reverse = mode=="reverse"
    s.nodes = mode=="silent" or mode=="mid"
    if mode=="silent" then s.ready=false end
    if mode=="pickup" then s.blank=1 end
    if mode=="no-eta" then s.missing="PATH::SIMULATED_ROUTE_GET_ETA" end
    function s.host.native.call(name,sig,id,t,b,...)
        if name=="PATH::SIMULATED_ROUTE_GET_ETA" then
            eta+=1
            if name==s.missing then error("missing ETA") end
            return 888
        end
        if name=="PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION" and id==2 then
            samples+=1
            if t==0.5 then
                if mode=="mid" then return end
                if mode=="partial" then
                    buffer.writef32(b,0,1800)
                    return
                end
                if mode=="error" then error("sample unavailable") end
            end
            s.call(name,sig,id,t,b,...)
            if mode=="wrong" and t==0 then buffer.writef32(b,0,500) end
            if mode=="nan" and t==0.25 then buffer.writef32(b,8,0/0) end
            -- Two 900 x 1200 right triangles, 3000 total along the path.
            local height = if mode=="too-long" then 15000 else 1200
            buffer.writef32(b,4,211+height*(1-math.abs(2*t-1)))
            if mode=="jump" and t==0.5 then buffer.writef32(b,4,2100) end
            return
        end
        return s.call(name,sig,id,t,b,...)
    end
    local w = Game.new(s.host,pair)
    assert(w.prepare(s.player,0)==nil)
    local route = w.roads(3)
    if route==false then
        assert(not w.plan(nil))
        route = w.fallbackPickup()
    end
    local meters,estimated = route.pickup,route.pickupEstimate
    local trip,tripEstimate,source = route.trip,route.tripEstimate,route.source
    assert(eta==0 and not next(s.active) and s.writes==0)
    assert(math.abs(meters-100)<0.01 and estimated,mode)
    if mode=="reverse" or mode=="no-eta" or mode=="pickup" then
        assert(samples==49 and math.abs(trip-3000)<0.01 and tripEstimate==true and source=="curve")
    else
        assert(trip==nil and tripEstimate==nil and source==nil,mode)
    end
end
for _,mode in {"reverse","no-eta","pickup","silent","mid","partial","error","wrong","nan","too-long","jump"} do
    roads(mode)
end
print("PASS curve48, no ETA, broken samples, length and jump limits, fallback source and cleanup")

-- Nodes at y=231 are 20 m north of both kerbs. A curve can miss the node
-- while close to the kerb, or the kerb while close to the node.
for _,reverse in {false,true} do
    for _,case in {
        {2,241,251}, -- valid, 30 and 40 m from the actual kerbs
        {2,262,231,start}, {2,180,231,start},
        {2,231,262,near}, {2,231,180,near},
        {2,262,262,start,near},
        {1,262,231,false}, -- bad car endpoint must not blacklist pickup
        {1,231,262,start},
    } do
        local s = create()
        s.nodes,s.reverse = true,reverse
        function s.host.native.call(name,sig,x,y,z,...)
            if name=="PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING" then y+=20 end
            return s.call(name,sig,x,y,z,...)
        end
        local avoided
        local w = Game.new(s.host,function(_,_,_,rejected)
            if rejected then avoided = rejected.avoid end
            return pair()
        end)
        assert(w.prepare(s.player,0)==nil)
        local path = s.paths[case[1]]
        path[1][2],path[2][2] = case[2],case[3]
        local route = w.roads(3)
        if case[4]==nil then
            local pickup,estimate = route.pickup,route.pickupEstimate
            local trip,approx,source = route.trip,route.tripEstimate,route.source
            assert(estimate and math.abs(pickup-140)<0.01)
            assert(approx and source=="curve" and math.abs(trip-(70+math.sqrt(1800^2+10^2)))<0.01)
        else
            assert(route==false and not w.plan(nil))
            assert((avoided[start]==true)==(case[4]==start))
            assert((avoided[near]==true)==(case[4]==near or case[5]==near))
            assert(w.fallbackPickup()) -- ordinary offers retain the catalog fallback
        end
        assert(not next(s.active))
    end
end
print("PASS kerb connectors, reversed curves, node and kerb limits and individual endpoint rejection")

for _,replace in {false,true} do
    local s = create()
    s.ready = false
    local w = Game.new(s.host,function(_,_,_,rejected)
        if rejected and replace then return pair() end
        return start,far
    end)
    w.experimental = true
    assert(w.prepare(s.player,0)==nil and w.roads(3)==false)
    if not replace then assert(not w.plan(nil)) end
    local route = w.fallbackPickup()
    if replace then
        assert(route.pickup==100 and route.pickupEstimate and w.to==near.label)
        assert(not route.trip and not route.tripEstimate and not route.source)
    else
        assert(route==false)
    end
    assert(not next(s.active) and s.writes==0)
end
print("PASS rejected long trip gets an ordinary replacement or no offer")

local function city()
    local s = create()
    s.area,s.hour,s.rain = 4,8,0
    s.model = "0x"..string.rep("A",16) -- synthetic test key only
    s.host.vehicleRules = {models={[s.model]="business"}}
    function s.host.native.call(name,sig,arg,...)
        if name=="CLOCK::GET_CLOCK_HOURS" then return s.hour end
        if name=="MISC::GET_RAIN_LEVEL" then return s.rain end
        if name=="ENTITY::GET_ENTITY_MODEL" and arg==s.cab then return s.model end
        return s.call(name,sig,arg,...)
    end
    local w = Game.new(s.host,function()
        return kerb(0,1,s.area),kerb(500,2,47)
    end)
    return s,w
end

do
    local s,w = city()
    assert(w.demand()==1)
    for _,case in {{4,8,0,2},{4,8,0.5,3},{5,8,0,1.5},{5,12,0,1},{4,12,0.5,1.5},
        {5,16,0,1},{5,17,0,1.5},{5,19,0,1.5},{5,20,0,1}} do
        s.area,s.hour,s.rain = case[1],case[2],case[3]
        assert(w.prepare(s.player,0)==nil and w.demand()==case[4])
        s.hour,s.rain = 18,1
        w.clearRoutes()
        assert(w.demand()==case[4])
        w.release()
    end
    w.forget()
    s.area,s.missing,s.rain = 4,"CLOCK::GET_CLOCK_HOURS",0/0
    for i=1,4 do
        assert(w.prepare(s.player,0)==nil)
        assert(w.demand()==(if i<=3 then 1.5 else 1))
        assert(not w.plan(nil))
        w.release()
    end
    print("PASS demand by pickup, clock, rain, fixed offer and missing-clock search periods")
end

do
    local s = create()
    s.off = 1
    local w = Game.new(s.host,function(_,_,_,rejected)
        if rejected then
            assert(rejected.avoid[start] and not rejected.avoid[near])
            return kerb(100,5,7),kerb(700,6)
        end
        return start,near
    end)
    assert(w.prepare(s.player,0)==nil and w.demand()==1.5)
    assert(w.roads(3)==false)
    local route = w.fallbackPickup()
    assert(w.from==5 and w.to==6 and route.pickup==200 and route.pickupEstimate and w.demand()==1)
    assert(not route.trip and not route.tripEstimate and not route.source and not next(s.active))
    print("PASS fallback pair discards previous trip and pickup demand")
end

do
    local s,w = city()
    w.experimental = true
    assert(w.prepare(s.player,0)==nil)
    local original = w.vehicleStatus(s.player)
    assert(original.class=="business" and not original.blocked)
    s.body = 0.6
    assert(w.roads(3).source=="curve")
    local offer = w.vehicleStatus(s.player)
    assert(offer.class=="business" and #offer.reasons==0)
    assert(original.class=="business" and #original.reasons==0)
    w.release()
    s.model,s.body = "unknown",1
    assert(w.prepare(s.player,0)==nil and w.vehicleStatus(s.player).class=="economy")
    print("PASS cab condition changes while routing and a replacement model gets its own class")
end

for _,wallet in {false,true} do
    local s,w = city()
    s.noBank = wallet
    assert(not w.capacity(1) and w.prepare(s.player,0)==nil)
    s.balance = 999999999-3892
    assert(w.capacity(3892) and not w.capacity(3893))
    assert(not w.capacity(-1) and not w.capacity(0/0) and not w.capacity(0.5))
    s.balance = 0/0
    assert(not w.capacity(1) and s.writes==0)
    w.release()
    assert(not w.capacity(1))
end
print("PASS final capacity against bank or wallet without a write")
