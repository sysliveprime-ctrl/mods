local Game = require("./game")
local Ride = require("./controller")
local create = require("./fake_world")

-- A centred right-angle detour makes the measured approach distinguishable
-- from the catalog fallback, even when both are marked approximate.
local function detour(s,pathId)
    function s.host.native.call(name,sig,id,t,b,...)
        if name=="PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION" and id==pathId then
            local a,c = unpack(s.paths[id])
            local dx,dy,dz = c[1]-a[1],c[2]-a[2],c[3]-a[3]
            local bend = math.min(t,1-t)
            buffer.writef32(b,0,a[1]+t*dx-bend*dy)
            buffer.writef32(b,4,a[2]+t*dy+bend*dx)
            buffer.writef32(b,8,a[3]+t*dz)
            s.expected = math.sqrt(2*(dx^2+dy^2)+dz^2)
            return
        end
        return s.call(name,sig,id,t,b,...)
    end
end

local function rig(curved,configure)
    local s = create()
    if curved then detour(s,1) end
    if configure then configure(s) end
    local r = Ride.new(Game.new(s.host,s.dispatch),nil,nil,s.random)
    function s.tick(dt, command)
        local event, err = Ride.step(r,s.player,dt or 0.1,command)
        assert(event ~= "error",tostring(err))
        return event
    end
    function s.accept()
        assert(s.tick(0,"accept") == nil and r.phase=="checking")
        assert(s.tick(2) == "alert")
        assert(r.phase == "offer" and r.remaining == 15 and s.writes == 0 and not s.claimed and #s.routes == 0)
        assert(s.deleted == 2 and next(s.active) == nil)
        s.tick(0,"accept")
    end
    function s.board()
        s.accept()
        assert(r.phase == "pickup" and #s.routes == 1)
        s.at(1)
        s.speed = 2
        s.tick()
        assert(s.claims == 1 and not s.set and #s.entered == 0 and r.phase == "pickup")
        s.speed = 0
        s.tick(0)
        assert(r.phase=="board" and not s.target and s.draws==0 and #s.entered==1)
        s.tick()
        assert(s.entered[1] == 0)
    end
    function s.drive()
        s.board()
        s.inside, s.walking, s.sitting = true, false, nil
        s.tick()
        assert(r.phase == "board" and #s.routes == 1)
        s.sitting = 2
        s.tick()
    end
    function s.drop()
        s.drive()
        assert(r.phase == "drive" and #s.routes == 2 and s.stopped == 1)
        s.at(2)
        s.speed = 3
        s.tick()
        assert(r.phase == "drive" and s.leaves == 0)
        s.speed = 0
        s.tick()
        assert(r.phase == "exit" and s.leaves == 1 and s.writes == 0)
        s.inside = false
        s.tick()
        assert(s.writes == 0) -- transition alone does not confirm feet on ground
        s.walking = true
        s.tick()
        assert(r.phase == (if s.throw or s.uncertain then "receipt" else "checking") and s.stopped == 2 and s.releases == 1)
    end
    return s,r
end

for _, row in {
    {"driver","other","driver"}, {"wanted",1,"wanted"}, {"drivable",false,"damage"},
    {"notCar",true,"vehicle"}, {"seats",0,"vehicle"}, {"occupied",{[0]=true,true,true},"full"},
    {"warp",{[0]=true,true,true},"full"}, {"balance",-1,"money"}, {"balance",999999990,"money"},
    {"missing","VISE::_CREATE_PED","offline"}, {"missing","PATH::NAVMESH_REQUEST_PATH","offline"},
    {"missing","VISE::_ADD_CASH","money"}, {"missing","VISE::_START_GPS_ROUTE","offline"},
} do
    local s,r = rig()
    s[row[1]] = row[2]
    s.tick(0,"accept")
    s.tick(5)
    assert(r.phase == "home" and r.reason == row[3], tostring(row[1]))
    assert(s.writes == 0 and next(s.active) == nil and #s.routes == 0)
end
print("PASS driver, vehicle, passenger seats, capabilities and cash")

for _,row in {{"badPath",2},{"ready",false},{"blank",2},{"blank",1}} do
    local s,r=rig(row[2]==2)
    s[row[1]]=row[2]
    s.tick(0,"accept")
    assert(s.tick(5)=="alert" and r.phase=="offer" and not r.reason)
    if row[2]==2 then
        assert(r.estimate and math.abs(r.meters-s.expected)<0.01 and r.meters>550)
    else
        assert(r.estimate and math.abs(r.meters-397.2)<0.1)
    end
    assert(not next(s.active) and #s.routes==0 and s.writes==0)
    s.tick(0,"accept")
    assert(r.phase=="pickup" and s.routes[1].x==1715.5)
end
print("PASS delayed tick, estimated pickup and measured pickup despite missing trip simulation")

do
    local s,r=rig()
    s.accept()
    assert(s.loading and s.spawns==0 and not s.pavement)
    s.realPosition=true
    s.at(1)
    s.x+=180
    s.tick()
    assert(s.pavement and not s.nav and s.spawns==0)
    s.x-=60
    s.tick(0.25)
    assert(r.phase=="pickup" and s.scenario and s.claimed and not s.loading and not s.nav)
    assert(s.spawns==1 and not r.boardTime and not s.facing and s.scans==2)
    s.x-=80
    s.tick()
    assert(s.facing and not s.greeted and not r.reaction and #s.entered==0)
    s.at(1)
    s.tick()
    assert(r.phase=="board" and s.target and not r.reason)
end
-- Reproduce the City.4 gates with the real kerbs and continuous positions.
for _,pair in {{30,34,0,254},{18,36,143,114},{28,23,297,79}} do
    local places=require("../scripts/lib/yandaxi_places")
    local s,r=rig()
    s.pickup,s.destination=places[pair[1]],places[pair[2]]
    s.realPosition,s.direct,s.hidden=true,true,true
    s.x,s.y,s.z=s.pickup.x-320,s.pickup.y,s.pickup.z
    s.accept()
    assert(r.from==pair[3] and r.to==pair[4] and s.outfit and s.loading and s.outfitId)
    s.at(1)
    s.x+=90
    s.focus=s.y
    s.forming,s.walking=true,false
    s.tick(0.25)
    assert(s.spawns==1 and not s.claimed and not s.applied)
    s.forming,s.lookPending=false,true
    s.tick(0.25)
    assert(not s.applied and s.hidden and s.outfit)
    s.lookPending,s.renderPending=false,true
    s.tick(0.25)
    assert(s.hidden and s.applied==s.fare and not s.resetAlpha)
    s.renderPending=false
    s.tick(0.25)
    assert(not s.claimed and not s.hidden and s.resetAlpha and s.applied==s.fare)
    s.walking=true
    s.tick(0.25)
    assert(s.claims==1 and not s.outfit and s.freed==1 and not s.loading and r.passenger)
    s.at(1)
    s.tick(0.25)
    assert(r.phase=="board" and s.target)
    s.fx,s.fy=s.target,s.targetY
    s.tick(0.25)
    assert(s.entered[1]~=nil)
    s.inside,s.sitting,s.walking=true,s.entered[1],false
    s.tick(0.25)
    assert(r.phase=="drive" and #s.routes==2 and s.writes==0)
end
print("PASS 24/7, June and Watkins kerbs, direct path, delayed outfit, on-foot readiness and boarding")

for _,mode in {"lookRefused","noOutfit","lookPending","train","reset","cancel"} do
    local s,r=rig()
    s.noOutfit=mode=="noOutfit"
    s.accept()
    s[mode]=true
    s.lookPending=mode=="lookPending" or mode=="cancel" or mode=="reset"
    s.at(1)
    s.tick(0.25)
    assert(not s.claimed and s.hidden and not s.resetAlpha,mode)
    if mode=="reset" then
        Ride.reset(r,true)
    else
        s.tick(0,"skip")
        s.tick(0,"skip")
    end
    assert((if mode=="reset" then s.outfit and not s.freed else not s.outfit)
        and not s.loading and not s.nav and s.writes==0,mode)
    if mode=="train" then assert(not s.applied and s.claims==0) end
end
do
    local s,r=rig()
    s.x,s.y,s.z=1650,174.1,2.1
    s.realPosition=true
    s.accept()
    assert(s.spawns==1 and s.claims==1 and r.phase=="pickup" and not r.boardTime)
end
print("PASS first request on nearby acceptance, cancellation and unavailable outfit safety")

for _,mode in {"zero","twin","visible","ambient"} do
    local s,r=rig()
    s.manualSpawn=true
    s.accept()
    s.at(1)
    s.tick(0)
    s.spawnArrival()
    s.zero=mode=="zero" or mode=="twin"
    s.twin=mode=="twin"
    s.hidden=mode~="visible"
    s.ambient=mode=="ambient"
    s.tick(0.25)
    assert(not r.passenger and not s.applied and s.claims==0,mode)
    s.zero=false
    s.tick(0.25)
    assert((s.claims==1)==(mode=="zero"),mode)
end
print("PASS unresolved model blocks twin, late hash recovers, hidden mission spawn only")

do
    local s,r=rig()
    s.delayModel=true
    s.realPosition=true -- The second probe starts from the confirmed pedestrian.
    s.accept()
    s.at(1)
    s.x+=10
    s.tick(0.75)
    assert(not s.spawn)
    s.tick(0.25)
    assert(r.passenger and s.pathStart[1]==s.spawn.x and math.abs(s.pathEnd[1]-s.x)<2)
end
do
    local s=rig()
    s.navPending=true
    s.accept()
    s.at(1)
    s.tick(0)
    s.tick(2)
    assert(not s.nav and s.spawns==0)
    s.navPending=false
    s.tick(0.25)
    assert(s.spawn.x<s.x and s.claims==1)
end
do
    local s=rig()
    s.lookPending=true
    s.accept()
    s.at(1)
    local model=s.loading
    s.tick(5)
    assert(s.spawns==0 and s.freed==1 and s.loading~=model and s.outfitModel==s.loading and s.outfit)
    s.lookPending=false
    s.tick(0.25)
    assert(s.claims==1 and s.freed==2)
end
do
    local s=rig()
    s.noOutfit=true
    s.accept()
    s.at(1)
    s.realPosition=true
    s.x+=90
    local first=s.loading
    s.noOutfit=false
    s.tick(0.5)
    assert(s.spawns==0 and s.loading~=first and s.outfit)
    s.tick(0.25)
    assert(s.claims==1 and s.spawns==1 and not s.outfit and s.freed==1)
    local expected,authentic
    for _,entry in require("../scripts/lib/yandaxi_models") do
        if entry.model==s.spawn.model then expected=entry end
        if entry.outfit==s.outfitId then authentic=true end
    end
    assert(expected and authentic and (not expected.outfit or expected.outfit==s.outfitId) and s.scenario==0xA98783F1)
end
do
    local s,r=rig()
    s.renderPending=true
    s.accept()
    s.at(1)
    s.tick()
    assert(s.applied and s.hidden and s.claims==0)
    s.tick(0,"skip")
    s.tick(0,"skip")
    assert(r.phase=="home" and s.pendingReleased and not s.outfit and s.clears==0)
end
for _,name in {"INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED","VISE::_REQUEST_MODEL_OUTFIT","MISC::_RELEASE_OUTFIT_REQUEST"} do
    local s,r=rig()
    s.missing=name
    s.tick(0,"accept")
    assert(r.phase=="home" and r.reason=="offline" and not s.outfit)
end
print("PASS delayed model, actual door path, timed-out path changes side, complete outfits on empty streets")

for _,mode in {"inView","cameraError","bridge","fence","detour","navPending","delayModel","noPavement","onRoad"} do
    local s,r=rig()
    s[mode]=true
    s.accept()
    s.at(1)
    s.tick()
    assert(not r.passenger and s.spawns==0 and not s.claimed,mode)
    if mode=="navPending" then
        assert(s.nav)
        s.tick(0,"skip")
        s.tick(0,"skip")
        assert(not s.loading and not s.nav and r.phase=="home")
    else
        s[mode]=false
        s.tick(2.5)
        assert(s.spawns==1 and r.phase=="board" and not s.nav,mode)
    end
end
do
    local s,r=rig()
    s.accept()
    s.realPosition=true
    s.at(1)
    s.focus=s.y
    s.x+=90
    s.tick()
    assert(s.claimed and math.abs(s.spawn.y-s.focus)>4 and s.target)
    s.fx,s.fy=s.target,s.targetY
    s.tick(0.25)
    assert(s.scenario and not r.boardTime)
    s.walking=false
    s.tick(0,"skip")
    s.tick(0,"skip")
    assert(r.phase=="home" and s.releases==1 and not s.claimed and s.writes==0)
end
do
    local s,r=rig()
    local p=require("../scripts/lib/yandaxi_places")[1]
    s.pickup,s.realPosition=p,true
    s.x,s.y,s.z=p.x-400,p.y,p.z
    s.accept()
    s.at(1)
    s.x+=151
    s.tick()
    assert(s.spawns==0 and s.pavement)
    s.x-=1
    s.tick(0.25)
    assert(r.boardStage=="wait" and s.claimed and s.scenario and math.abs(s.fx-p.wx)<0.01 and math.abs(s.fy-p.wy)<0.01)
end
for _,mode in {"turn","move","leave","pendingReset","setup"} do
    local s,r=rig()
    s.navPending=mode~="pendingReset" and mode~="setup"
    s.manualSpawn=mode=="pendingReset"
    s.blockError=mode=="setup"
    s.accept()
    s.at(1)
    s.tick()
    if mode=="pendingReset" then
        assert(s.spawns==1 and s.loading)
        s.stale=true
        Ride.reset(r,true)
        assert(not s.invalid and not s.loading and r.phase=="home")
    elseif mode=="setup" then
        assert(not r.passenger and not s.claimed and s.releases==1)
    else
        assert(s.nav and s.loading and s.spawns==0)
        s.navPending=false
        if mode=="turn" then s.inView=true elseif mode=="move" then s.x+=5 else s.x+=220 end
        s.tick(0.25)
        assert(not s.nav and s.spawns==0,mode)
    end
end
do
    local s,r=rig()
    s.delayModel=true
    s.accept()
    local previous=s.loading
    s.tick(5)
    assert(s.loading and s.loading~=previous)
    s.delayModel=false
    s.centerBlocked=true
    s.at(1)
    s.tick(0.25)
    assert(r.phase=="board" and s.spawns==1 and not s.loading)
end
do
    local s,r=rig()
    s.accept()
    s.at(1)
    s.fx,s.fy=s.x+3.5,s.y+6
    s.tick()
    assert(s.spawns==0 and s.claims==0)
    s.tick(1.2)
    assert(r.passenger and s.claims==1 and s.spawn.y<s.y)
end
for _,mode in {"missing","rejectSpawn","spawnError"} do
    local s,r=rig()
    s.accept()
    if mode=="missing" then s.missing="VISE::_CREATE_PED" else s[mode]=true end
    s.at(1)
    s.tick()
    s.tick(0.5)
    s.tick(1)
    assert(r.phase=="pickup" and s.claims==0 and s.spawns==(if mode=="missing" then 0 else 1))
    s[mode]=nil
    s.tick(0.5)
    assert(r.phase=="board" and s.claims==1 and s.writes==0)
end
do
    local s,r=rig()
    s.accept()
    s.at(1)
    s.speed=3
    s.tick()
    s.manualSpawn=true
    s.dead=s.fare
    s.tick()
    assert(r.phase=="pickup" and not r.passenger and s.releases==1 and s.stopped==0)
    assert(not s.greeted and not r.reaction)
    s.dead,s.speed=nil,0
    s.spawnArrival(true)
    s.fx,s.fy=s.x+1.5,s.y
    s.tick(0.25)
    assert(r.phase=="board" and s.claims==2 and s.spawns==2)
    s.inside,s.walking=true,false
    s.tick()
    assert(r.phase=="board" and not s.greeted and not r.reaction)
    s.sitting=s.entered[1]
    s.tick()
    assert(r.phase=="drive" and s.greeted==1 and not r.reaction)
    s.tick(9)
    assert(not r.reaction and s.greeted==1)
end
print("PASS preload, concealed spawn, no ambient fallback and lost reservation recovery")

for _, mode in {"normal","noBank","uncertain","throw"} do
    local s,r = rig()
    s[mode] = true
    s.drop()
    local result = if mode == "normal" then "bank" elseif mode == "noBank" then "wallet" else "unknown"
    assert(r.receipt.result == result and r.receipt.amount == 32 and r.receipt.id == 1)
    assert(r.income == (if result == "unknown" then 0 else 32))
    assert(s.bucket == (if mode == "noBank" then 0x96F2DE61 else 0x545AA73A))
    for _ = 1,10 do s.tick() end
    s.tick(0,"accept")
    assert(s.writes == 1 and s.balance == 132 and r.phase == "home")
end
print("PASS confirmed exit, rear seat identity, BuckMe / wallet, uncertain result never retried")

do
    local s,r = rig()
    s.balance = 0
    s.drop()
    assert(r.receipt.result=="wallet" and r.income==32 and s.balance==32)
    assert(s.bucket==0x96F2DE61 and s.writes==1)
end
print("PASS passenger exit pays an empty wallet when BuckMe is empty")

-- Van at pickup 131. A passenger on the driver's side must walk around
-- to the free front seat, even when both rear seats report as accessible.
for _,mode in {"front","occupied","taken","retry","deadline","switch","only"} do
    local s,r=rig()
    local places=require("../scripts/lib/yandaxi_places")
    s.pickup,s.destination=places[35],places[18]
    s.x,s.y,s.z=s.pickup.x-320,s.pickup.y,s.pickup.z
    if mode~="front" and mode~="taken" then s.occupant=0 end
    s.accept()
    s.at(1)
    assert(r.from==131 and r.to==143)
    s.fx,s.fy,s.fz=s.x-1.9,s.y-0.7,s.z
    if mode=="retry" or mode=="deadline" then s.fx=s.x-7 end
    s.tick(0)
    local fare=s.fare
    if mode=="front" or mode=="taken" then
        assert(r.seat==0 and s.target>s.x and s.targetY>s.y and #s.entered==0)
        assert(s.pathEnd[1]>s.x and s.pathEnd[2]>s.y)
        if mode=="taken" then s.occupant=0 else s.fx,s.fy=s.target,s.targetY end
        s.tick()
        assert(s.entered[1]==(if mode=="taken" then 1 else 0))
    else
        if mode=="retry" or mode=="deadline" then
            s.fx,s.fy=s.target,s.targetY
            s.tick(7.35)
        end
        assert(r.seat==1 and s.entered[1]==1)
        if mode~="occupied" then
            s.occupant=nil
            s.tick(16)
            assert(r.seat==0 and s.target>s.x and s.targetY>s.y and #s.entered==1)
            assert(s.fare==fare and s.spawns==1 and s.releases==0)
            if mode=="switch" or mode=="only" then
                s.occupant=0
                s.occupied[2]=mode=="only"
                s.tick()
                assert(r.seat==(if mode=="only" then 1 else 2) and r.reason==nil)
                continue
            end
            assert(math.abs(r.boardTime-23.35)<0.001)
            s.fx,s.fy=s.target,s.targetY
            s.tick(1)
            assert(s.entered[2]==0 and #s.routes==1 and s.writes==0)
            if mode=="deadline" then
                s.tick(5.65)
                assert(r.phase=="home" and r.reason=="blocked" and s.writes==0)
                continue
            end
        end
    end
    s.inside,s.walking,s.sitting=true,false,s.entered[#s.entered]
    s.tick()
    assert(r.phase=="drive" and s.claims==1 and s.releases==0 and s.writes==0)
end
print("PASS van front priority, occupant conflict, door change with same fare and original deadline")

for _,mode in {"busy","unknown","conflict","path"} do
    local s,r=rig()
    if mode=="path" then s.fence=true end
    if mode=="conflict" then s.occupied[0],s.occupant=true,2 end
    s.accept()
    s.at(1)
    s.tick(0)
    if mode=="path" then
        assert(not r.passenger and s.pathEnd[2]>s.y)
        s.fence=false
        s.tick(1.2)
        assert(s.pathEnd[2]<s.y and r.seat~=0 and r.passenger)
    elseif mode=="conflict" then
        assert(r.seat==1 and #s.entered==0)
    else
        assert(s.entered[1]==0)
        s.occupant=0
        if mode=="busy" then s.gettingIn=true else s.missing="PED::IS_PED_GETTING_INTO_A_VEHICLE" end
        local clears=s.clears
        s.tick(1)
        assert(s.clears==clears and #s.entered==1 and r.seat==0)
        s.missing,s.gettingIn=nil,false
        s.tick()
        assert(s.entered[2]==2 and s.releases==0)
    end
end
print("PASS blocked path, rear occupant, occupied entry and safe retry")

do
    local s,r = rig()
    s.board()
    s.manualSpawn=true
    local clears = s.clears
    s.tick(10)
    assert(s.clears==clears and r.seat==0 and #s.entered==1)
    s.tick(6)
    assert(#s.entered==2 and s.entered[2]==2 and s.spawns==1 and s.claims==1 and #s.routes==1)
    assert(r.phase=="board" and s.releases==0 and s.writes==0)
    s.inside,s.walking,s.sitting=true,false,2
    s.tick()
    assert(r.phase=="drive" and r.seat==2)
end
for _,seats in {1,3} do
    local s,r=rig()
    s.seats=seats
    s.accept()
    s.at(1)
    s.fx=s.x+8
    s.tick()
    s.tick(9)
    s.fx,s.fy=s.target,s.targetY
    s.tick()
    local clears=s.clears
    assert(#s.entered==1)
    s.tick(12)
    s.gettingIn=true
    s.tick(5)
    s.gettingIn,s.inside,s.walking=false,true,false
    s.tick(3)
    assert(r.phase=="board" and s.clears==clears and s.releases==0 and #s.entered==1)
    s.sitting=0
    s.tick()
    s.tick(3)
    assert(r.phase=="drive" and s.claims==1 and s.leaves==0 and #s.routes==2)
end
print("PASS slow entry, delayed seat confirmation and actual passenger seat in sedans and two-seaters")
do
    local s,r=rig()
    s.seats=1
    s.accept()
    s.at(1)
    s.tick()
    s.manualSpawn=true
    s.speed=1
    s.tick(5)
    s.speed=0
    s.tick(10)
    assert(#s.entered==1 and s.clears==1 and r.seat==0)
    s.tick(1)
    assert(r.phase=="pickup" and s.releases==1 and s.claims==1 and #s.entered==1 and s.spawns==2)
end
print("PASS replacement on first entry timeout after rolling forward in a two-seater")

for _,mode in {"arrival","listOnly","late","rejected"} do
    local s,r=rig()
    s.seats=1
    s.accept()
    s.at(1)
    s.fx=s.x+8
    s.nextWalker="second walker   "
    s.tick()
    s.tick(15)
    s.manualSpawn=true
    assert(r.phase=="board" and s.claims==1 and s.spawns==1)
    s.rejectSpawn=mode=="rejected"
    s.tick(1)
    assert(r.phase=="pickup" and s.releases==1 and s.spawns==2 and not r.passenger)
    if s.rejectSpawn then
        s.tick(0.5)
        assert(not r.passenger and s.claims==1)
        s.rejectSpawn=false
        s.tick(1.5)
        assert(s.spawns==3 and not r.passenger)
    end
    s.tick(0.5)
    s.tick(if mode=="late" then 7 else 1)
    assert(r.phase=="pickup" and not r.passenger and s.claims==1)
    -- Same model and position, but the handle existed before the request.
    s.arrival=true
    s.fx,s.fy,s.fz=s.spawn.x,s.spawn.y,s.spawn.z
    s.tick(0.5)
    assert(not r.passenger and not s.claimed)
    s.spawnArrival()
    s.listOnly,s.closestOnly,s.refusedPed=mode=="listOnly",mode=="arrival",true
    s.onRoad=true
    s.tick(0.5)
    s.onRoad=false
    assert(not r.passenger and not s.refusals)
    s.fz=s.spawn.z
    s.tick(0.5)
    assert(not s.refusals and s.claimed)
    assert(r.phase=="board" and s.claims==2 and s.spawns==(if mode=="rejected" then 3 else 2) and s.writes==0)
    s.fx,s.fy=s.target,s.targetY
    s.tick()
    s.inside,s.walking,s.sitting=true,false,s.entered[1]
    s.tick()
    assert(r.phase=="drive" and s.writes==0 and #s.routes==2)
end
print("PASS immediate replacement after a stalled walk, late arrivals, pre-existing handles and rejected requests")
for _,cancelMoving in {true,false} do
    local s,r=rig()
    s.board()
    s.manualSpawn=true
    s.speed,s.gone=3,s.fare
    s.tick()
    s.tick(2)
    assert(r.phase=="pickup" and s.claims==1 and s.spawns==1)
    if not cancelMoving then
        s.speed,s.refusedPed,s.claimed=0,true,false
        s.tick()
        assert(s.spawns==2 and not r.passenger and not s.refusals)
    end
    s.tick(0,"skip")
    s.tick(0,"skip")
    assert(r.phase=="home" and s.writes==0)
    s.manualSpawn=false
    s.gone,s.claimed,s.speed,s.refusedPed=nil,false,0,false
    s.tick(0,"accept")
    assert(s.tick(2)=="alert")
    s.tick(0,"accept")
    s.at(2)
    s.tick()
    assert(r.phase=="board" and s.claims==2 and s.spawns==(if cancelMoving then 2 else 3))
end
print("PASS replacement waits for stop after loss, cancellation resets spawn priority")
do
    local s,r=rig()
    s.board()
    s.manualSpawn=true
    s.walking=false
    s.tick(16)
    assert(r.phase=="board" and s.spawns==1 and s.releases==0)
    s.walking=true
    s.tick()
    assert(s.spawns==1 and s.releases==0 and s.entered[2]==2)
end
for _,lost in {true,false} do
    local s,r=rig()
    s.board()
    s.manualSpawn=true
    s.occupied={[0]=true,true,true}
    if lost then s.gone=s.fare end
    s.tick(16)
    assert(r.phase=="home" and r.reason=="full" and s.spawns==1)
end
do
    local s,r=rig()
    s.board()
    s.manualSpawn=true
    s.occupied[1],s.occupied[2]=true,true
    s.tick(16)
    s.twin=true
    s.spawnArrival()
    s.tick(0.2)
    s.twin=false
    s.tick(7)
    assert(r.phase=="pickup" and not r.passenger and s.spawns==2)
    s.tick(7)
    assert(r.phase=="home" and r.reason=="blocked" and s.claims==1 and s.writes==0)
end
print("PASS transition safety, occupied seats and ambiguous new arrivals")
for _,mode in {"missing","crowd","movement","invalidSnapshot","busy","lost","saturated","closestError"} do
    local s,r=rig()
    s.seats=1
    s.accept()
    s.speed=8
    s.tick(45)
    assert(r.phase=="pickup" and not r.boardTime)
    s.at(1)
    s.speed=0
    s.fx=s.x+8
    s.busy=mode=="busy"
    s.nextWalker="second walker   "
    s.tick(0)
    s.manualSpawn=true
    if mode=="missing" then s.missing="VISE::_CREATE_PED" end
    if mode=="invalidSnapshot" then s.invalidItem=true end
    s.saturated,s.closestError=mode=="saturated",mode=="closestError"
    s.tick(16)
    if mode=="movement" then s.speed=3; s.x+=40 end
    if mode=="lost" then s.spawnArrival(); s.tick(0); s.gone=s.fare end
    for _=1,55 do s.tick(0.25) end
    assert(r.phase=="pickup" and not s.set and not r.passenger,mode)
    if mode=="movement" then s.speed=0; s.at(1) end
    s.tick(0.25)
    assert(r.phase=="home" and r.reason=="blocked" and s.stopped==1 and s.writes==0 and not r.receipt,mode)
    if mode=="crowd" then assert(s.claims==1 and s.spawns==3) end
    if mode=="invalidSnapshot" or mode=="missing" or s.saturated or s.closestError then assert(s.spawns==1) end
end
for _,mode in {"wrongModel","walkIn","missionTwin","lostHandle"} do
    local s,r=rig()
    s.board()
    s.occupied[1],s.occupied[2]=true,true
    s.manualSpawn=true
    if mode=="lostHandle" then
        s.gone=s.fare
        s.tick()
        s.gone,s.claimed,s.arrival=nil,false,true
        s.fx,s.fy,s.fz=s.spawn.x,s.spawn.y,s.spawn.z
    else
        s.tick(16)
        s.spawnArrival()
        if mode=="wrongModel" then s.arrival=false end
        if mode=="walkIn" then s.fx+=3.5 end
        if mode=="missionTwin" then s.twin,s.protectedTwin=true,true end
    end
    s.tick(0.25)
    if mode=="missionTwin" then
        assert(r.phase=="board" and s.claims==2)
    else
        assert(r.phase=="pickup" and s.claims==1,mode)
        if mode=="walkIn" then s.fx=s.spawn.x end
        s.tick(0.25)
        assert(not r.passenger and s.claims==1,mode)
    end
end
do
    local s,r=rig()
    s.board()
    s.manualSpawn=true
    for i=1,3 do
        s.gone=s.fare
        s.tick(0.25)
        assert(s.spawns==i+1 and r.phase=="pickup")
        s.spawnArrival()
        s.tick(0.25)
        assert(r.phase=="board" and s.claims==i+1)
    end
    s.gone=s.fare
    s.tick(0.25)
    s.tick(2)
    assert(s.spawns==4 and r.phase=="home" and not r.passenger and r.reason=="blocked")
end
for _,late in {true,false} do
    local s,r=rig()
    s.board()
    s.manualSpawn=true
    s.walking=false
    if late then s.inside,s.sitting=true,2 end
    s.tick(if late then 29.91 else 29.9)
    assert(s.stopped==1 and s.writes==0 and #s.routes==1)
    if late then
        assert(r.phase=="cancel" and s.releases==0)
        s.inside,s.sitting,s.walking=false,nil,true
        s.tick()
    end
    assert(r.phase=="home" and r.reason=="blocked" and s.releases==1)
end
print("PASS new pedestrian identity, repeated losses, late seat cleanup and off-foot timeout")
for _,seated in {true,false} do
    local s,r=rig()
    s.seats=1
    s.accept()
    s.at(1)
    s.tick(0)
    s.manualSpawn=true
    s.tick(16)
    s.spawnArrival()
    s.tick(7)
    s.fx,s.fy=s.target,s.targetY
    s.tick(0.25)
    assert(r.phase=="board" and s.claims==2)
    if seated then s.inside,s.walking,s.sitting=true,false,s.entered[2] end
    s.tick(6.75)
    if seated then assert(r.phase=="drive" and #s.routes==2)
    else assert(r.phase=="home" and r.reason=="blocked" and s.releases==2) end
    assert(s.writes==0)
end
print("PASS one 30s pickup deadline including search, movement, loss and replacement, confirmed seat at deadline")

-- One passenger waits 24 m from the address, beyond the initial stop radius.
local function rendezvous()
    local s,r=rig()
    s.accept()
    s.at(1)
    local address=s.x
    s.fx,s.fy,s.fz=address+24,s.y,s.z
    s.x=address+16.001
    s.tick(2)
    assert(r.phase=="pickup" and r.passenger and not r.boardRemaining and not s.target)
    s.x=address+16
    s.tick()
    assert(r.phase=="board" and r.boardStage=="walk" and r.boardRemaining==30)
    assert(r.passengerDistance==8 and s.target and not s.nav)
    return s,r
end

do
    local s,r=rendezvous()
    local fare,oldTarget,clears=s.fare,s.target,s.clears
    s.x,s.speed=s.fx-1.9,0.3
    s.tick(5)
    assert(r.boardStage=="stop" and s.clears==clears+1 and #s.entered==0)
    s.tick(1)
    assert(s.target==oldTarget and s.clears==clears+1)
    s.x,s.speed=s.fx+12.001,0
    s.tick(4)
    assert(r.boardStage=="stop" and r.boardRemaining==20 and s.target==oldTarget)
    s.x=s.fx+12
    s.navPending=true
    s.tick(1)
    assert(r.boardStage=="checking" and s.nav and s.pathStart[1]==s.fx and s.pathEnd[1]>s.x)
    s.speed=1
    s.tick(1)
    assert(not s.nav and #s.entered==0)
    s.x,s.speed,s.navPending=s.fx-6,0,false
    s.tick(8)
    assert(r.boardStage=="walk" and r.boardRemaining==10 and s.target~=oldTarget)
    s.fx,s.fy=s.target,s.targetY
    s.tick(1)
    assert(r.boardStage=="enter" and #s.entered==1 and s.claims==1 and s.fare==fare)
    clears=s.clears
    s.gettingIn,s.speed,s.x=true,2,s.x+3
    s.tick(2)
    s.speed=0
    s.tick(2)
    assert(s.clears==clears and #s.entered==1 and r.boardRemaining==5)
    s.gettingIn,s.inside,s.sitting,s.walking=false,true,2,false
    s.tick(5)
    assert(r.phase=="drive" and r.seat==2 and #s.routes==2 and s.greeted==1 and s.writes==0)
    assert(not r.passengerDistance and not r.boardStage and not r.boardRemaining)
end
print("PASS first stop at 16 m, same fare at 12 m outside, moving cab, reroute, entry and 30 s")

for _,mode in {"fence","detour","bridge","otherLevel","pending","away"} do
    local s,r=rendezvous()
    s.speed,s.x=2,s.fx-1.9
    s.tick(1)
    s.speed=0
    if mode=="otherLevel" then s.z+=4
    elseif mode=="away" then s.x+=40
    elseif mode=="pending" then s.navPending=true
    else s[mode]=true end
    s.tick(1)
    assert(r.boardStage==(if mode=="away" then "stop" elseif mode=="pending" then "checking" else "blocked"),mode)
    assert(#s.entered==0 and r.boardRemaining==28)
    s.tick(18)
    assert(r.phase=="board" and r.boardRemaining==10 and s.releases==0 and #s.entered==0,mode)
    s.tick(10)
    assert(r.phase=="home" and r.reason=="blocked" and not s.nav and not r.boardRemaining)
    assert(s.writes==0 and s.spawns==1 and s.releases==1 and #s.routes==1 and s.stopped==1)
end
print("PASS inaccessible doors, other levels, pending route and driving away never extend boarding")

do
    local s,r=rendezvous()
    -- One long frame can hide all movement between two stopped samples.
    s.x,s.fence=s.fx-1.9,true
    s.tick(2)
    assert(r.boardStage=="blocked" and #s.entered==0 and not s.nav)
    s.fence=false
    s.tick(1)
    assert(r.boardStage=="enter" and #s.entered==1)
    s.x,s.navPending=s.x+4,true
    s.tick(1)
    assert(r.boardStage=="checking" and s.nav and #s.entered==1 and s.claims==1)
    s.inside,s.walking=true,false
    s.tick(0,"skip")
    s.tick(0,"skip")
    assert(not s.nav and r.phase=="cancel" and not r.boardStage and not r.boardRemaining)
    s.inside,s.walking=false,true
    s.tick()
    assert(r.phase=="home" and s.writes==0 and s.releases==1)
end
print("PASS moved door between stopped samples, cleared barrier and cancellation during path query")

for _,mode in {"seated","animation","transition","other","late"} do
    local s,r=rendezvous()
    s.speed=1
    s.tick(4)
    assert(not r.seat and r.boardRemaining==26)
    s.inside,s.walking,s.sitting=true,false,2
    s.bump=mode~="seated"
    if mode=="transition" then s.gettingIn=true end
    if mode=="other" then s.sitting,s.occupant=nil,2 end
    s.tick(if mode=="late" then 26.001 else 26)
    if mode=="seated" or mode=="animation" then
        assert(r.phase=="drive" and r.seat==2 and #s.routes==2 and s.greeted==1,mode)
    else
        assert(r.phase=="cancel" and #s.routes==1 and not s.greeted,mode)
        s.inside,s.walking,s.sitting,s.gettingIn=false,true,nil,false
        s.tick()
        assert(r.phase=="home" and r.reason=="blocked")
    end
    assert(s.writes==0 and #s.entered==0 and not r.boardRemaining)
end
local function immediateWarp(s)
    function s.host.native.call(name,...)
        if name=="TASK::TASK_WARP_PED_INTO_VEHICLE" then
            s.call(name,...)
            s.inside,s.sitting,s.walking=true,0,false
            return
        end
        return s.call(name,...)
    end
end
do
    local s,r=rig(false,immediateWarp)
    s.seats,s.warp[0]=1,true
    s.accept()
    s.at(1)
    s.fx=s.x+7
    s.tick()
    s.fx,s.fy=s.target,s.targetY
    s.tick(29.95)
    assert(r.phase=="drive" and r.seat==0)
    s.tick(2)
    assert(s.greeted==1 and #s.entered==1 and #s.routes==2 and s.writes==0)
end
print("PASS proof before a long frame, no preferred seat, lagging animation, wrong rider and late evidence")

local function markerHost(s)
    s.blips,s.removed={},{}
    function s.host.native.call(name,sig,a,b,...)
        if name=="MAP::BLIP_ADD_FOR_ENTITY" then
            local p2,p3,x,y,z,last=...
            s.badBlip=s.hidden or not s.claimed or b~=s.fare or sig~="u32,h,u32,i32,v3,b->i32"
                or a~=0x85C4987B or p2~=0 or p3~=0 or x~=0 or y~=0 or z~=0 or last~=false
            table.insert(s.blips,b)
            if s.badMap then error("failed map") end
            return s.blipId or 80+#s.blips
        elseif name=="MAP::REMOVE_BLIP" then
            s.badRemove=s.badRemove or s.stale or sig~="buf->" or buffer.len(a)~=4
            table.insert(s.removed,buffer.readi32(a,0))
            buffer.writei32(a,0,0)
            return
        elseif name=="CAMERA::GET_GAMEPLAY_CAM_ROT" and s.yaw then
            return 0,0,s.yaw
        elseif name=="GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD" and s.noProjection then
            error("projection unavailable")
        end
        return s.call(name,sig,a,b,...)
    end
end

for _,mode in {"drive","cancel","mission","stale","replace","timeout"} do
    local s,r=rig(false,markerHost)
    s.renderPending=true
    s.accept()
    s.at(1)
    s.x+=24
    s.tick()
    assert(s.hidden and #s.blips==0 and not r.world.passengerMarker())
    s.renderPending=false
    s.tick(0.25)
    assert(r.phase=="pickup" and s.blips[1]==s.fare and not s.badBlip and r.world.passengerMarker())
    s.at(1)
    s.tick()
    assert(r.phase=="board" and #s.blips==1 and #s.removed==0)
    if mode=="replace" then
        s.dead=s.fare
        s.tick()
        assert(s.blips[2]==s.fare and s.blips[1]~=s.fare and #s.removed==1 and s.removed[1]==81)
        assert(r.passenger and not s.badBlip and r.boardRemaining<30)
        Ride.reset(r,false)
        assert(s.removed[2]==82)
    elseif mode=="drive" then
        s.inside,s.sitting,s.walking=true,0,false
        s.tick()
        assert(r.phase=="drive" and #s.removed==1 and not r.world.passengerMarker())
        Ride.reset(r,false)
    elseif mode=="cancel" or mode=="timeout" then
        s.inside,s.walking=true,false
        if mode=="cancel" then s.tick(0,"skip"); s.tick(0,"skip") else s.tick(30) end
        assert(r.phase=="cancel" and #s.removed==1 and not r.world.passengerMarker())
        s.inside,s.walking=false,true
        s.tick()
    else
        s.stale=mode=="stale"
        Ride.reset(r,s.stale)
    end
    assert(not s.badRemove and not s.invalid and not r.world.passengerMarker() and s.writes==0)
    assert(#s.removed==(if s.stale then 0 else #s.blips) and (s.stale or s.removed[1]==81),mode)
end
for _,mode in {"missingAdd","missingRemove","refused","error"} do
    local s,r=rig(false,markerHost)
    if mode=="missingAdd" then s.missing="MAP::BLIP_ADD_FOR_ENTITY" end
    if mode=="missingRemove" then s.missing="MAP::REMOVE_BLIP" end
    s.blipId,s.badMap=0,mode=="error"
    s.board()
    s.x,s.y,s.speed=s.fx+24,s.fy,1
    s.tick()
    s.project=true
    local pin=r.world.passengerMarker()
    assert(not pin.edge and pin.x>0 and pin.x<1 and r.distance>16)
    s.noProjection=true
    pin=r.world.passengerMarker()
    assert(pin.edge and pin.dx==-1 and pin.x<0.1 and pin.y==0.5)
    s.yaw=math.pi/2
    pin=r.world.passengerMarker()
    assert(pin.edge and pin.dy< -0.99 and pin.y<0.1)
    s.tick(0,"skip")
    s.tick(0,"skip")
    assert(r.phase=="home" and s.writes==0 and #s.removed==0)
    assert(#s.blips==(if s.missing then 0 else 1))
end
print("PASS confirmed entity blips, replacement, cancellation, stale session and screen-edge fallback")

for _,mode in {"train","wrongModel","known","walkIn","twin","tooHigh"} do
    local s,r=rig()
    s.manualSpawn=true
    s.accept()
    s.at(1)
    s.tick(0)
    assert(s.claims==0 and r.phase=="pickup" and s.spawns==1 and s.spawn.sig=="u64,v3,f32->i32")
    if mode=="known" then
        s.arrival=true
        s.fx,s.fy,s.fz=s.spawn.x,s.spawn.y,s.spawn.z
    else
        s.spawnArrival()
    end
    if mode=="train" then s.train=true end
    if mode=="wrongModel" then s.arrival=false end
    if mode=="walkIn" then s.fx+=3.5 end
    if mode=="tooHigh" then s.fz+=2.5 end
    if mode=="twin" then s.twin=true end
    s.tick(0.25)
    s.twin,s.train,s.walking,s.arrival=false,false,true,true
    s.fx,s.fz=s.spawn.x,s.spawn.z
    s.tick(1)
    assert(not r.passenger and s.claims==0 and s.clears==0 and s.spawns==1,mode)
    s.tick(29)
    assert(r.phase=="home" and not s.loading and s.writes==0 and #s.routes==1,mode)
end
do
    local s,r = rig()
    s.drive()
    s.at(2)
    s.tick()
    s.tick(8)
    assert(r.phase == "exit" and r.reason == "move")
    s.tick(22)
    assert(r.phase == "cancel" and s.writes == 0 and s.releases == 0)
    local leaves = s.leaves
    s.speed = 2
    s.tick(31,"accept")
    assert(s.leaves == leaves and s.claimed and r.phase == "cancel")
    s.speed = 0
    s.tick()
    s.tick(31,"accept")
    assert(s.leaves == leaves+2 and s.releases == 0 and s.claims == 1)
    s.inside = false
    s.tick()
    assert(s.claimed)
    s.walking = true
    s.tick()
    assert(r.phase == "home" and r.reason == "blocked" and s.releases == 1 and s.writes == 0)
end
print("PASS bounded scans, mission NPC exclusion and 30s timeouts")

do
    local s,r = rig()
    s.fenced = true
    s.drive()
    s.at(2)
    s.bump = true
    s.tick(0.016)
    assert(r.phase == "drive" and s.leaves == 0 and s.writes == 0)
    s.bump,s.speed = false,5
    s.tick()
    s.bump = true
    s.tick(1.99)
    assert(r.phase == "drive")
    s.tick(0.02)
    assert(r.phase == "drive" and s.leaves == 0)
    s.inside,s.walking=false,true
    s.tick()
    assert(r.phase == "home" and s.writes == 0)
end
do
    local s,r = rig()
    s.noPavement,s.busy = true,true
    s.accept()
    s.at(1)
    s.tick()
    s.tick(0.5)
    s.tick(14.5)
    assert(s.claims == 0 and r.phase=="pickup" and not r.reason and s.spawns==0 and s.stopped==0)
end
do
    local s,r = rig()
    s.failRoute = 1
    s.accept()
    assert(r.phase == "home" and s.stopped == 0)
end
do
    local s,r = rig()
    s.releaseError = true
    s.drop()
    assert(s.log and r.receipt.result == "bank")
    s.tick(0,"accept")
    s.vehicle = "different cab"
    assert(s.tick(0,"accept") == nil and r.phase=="checking")
    assert(s.tick(2) == "alert")
    s.tick(0,"accept")
    s.at(3)
    s.speed = 2
    s.tick()
    assert(s.claims == 2 and s.scans == 4 and s.writes == 1)
end
print("PASS transient seat loss, pavement, failed GPS ownership and release exception")

for _, failure in {"gone","dead","vehicle","drivable","failRoute"} do
    local s,r = rig()
    if failure == "failRoute" then s.failRoute = 2 end
    s.drive()
    if failure == "failRoute" then assert(not s.greeted and not r.reaction) end
    if failure == "gone" then s.gone = s.fare
    elseif failure == "dead" then s.dead = s.player
    elseif failure == "vehicle" then s.vehicle = "other"
    elseif failure == "drivable" then s.drivable = false end
    s.speed = 5
    s.tick()
    assert(s.stopped >= 1 and s.leaves == 0 and s.writes == 0)
    s.speed = 0
    s.tick()
    if failure ~= "gone" then assert(s.leaves == 1) end
    s.inside, s.walking = false,true
    s.tick()
    assert(r.phase == "home" and s.writes == 0 and r.receipt == nil)
end
do
    local s,r = rig()
    s.drive()
    s.stale = true
    Ride.reset(r,true)
    assert(not s.invalid and r.phase == "home" and s.stopped == 2)
end
print("PASS safe cancellation while moving, lost player/car/passenger, GPS failure and new session")

do
    local s,r = rig()
    s.empty,s.reverse = 1,true
    s.accept()
    assert(r.estimate and math.abs(r.meters-397.2)<0.1)
end
do
    local s,r = rig()
    s.nodes,s.parking = true,true
    s.accept()
    local node = s.paths[1][1]
    local road = math.sqrt((node[1]-1715.5)^2+(node[2]-174.1)^2)
    assert(r.estimate and math.abs(r.meters-(40+road))<0.01)
end
do
    local s,r = rig()
    s.nodes,s.stuck = true,1
    s.tick(0,"accept")
    assert(r.phase=="checking" and s.writes==0)
    s.tick(2)
    assert(#s.paths==3 and s.deleted==2 and s.active[3])
    assert(s.tick()=="alert" and s.deleted==3 and r.phase=="offer")
end
for _,mode in {"timeout","badPath","blank","off"} do
    local s,r = rig()
    s.nodes = true
    if mode=="timeout" then s.ready=false else s[mode]=1 end
    s.tick(0,"accept")
    s.tick(3)
    assert(next(s.active)==nil and #s.routes==0 and s.writes==0)
    assert(r.phase=="offer" and r.estimate and r.meters>390)
    s.tick(0,"accept")
    assert(#s.routes==1 and s.routes[1].x==1715.5)
end
do
    local s,r = rig()
    s.x,s.y,s.z=1715.5,174.1,2.1
    s.tick(0,"accept")
    assert(s.tick(2)=="alert" and r.meters==0 and s.deleted==1)
end
print("PASS parking, alternate nodes, reversed path without ETA, bounded estimate, wrong end and pickup on site")

do
    local s,r = rig()
    s.drop()
    s.ready=false
    assert(s.tick(3)=="alert" and r.estimate and not r.receipt and s.writes==1)
    s.tick(0,"skip")
    assert(r.phase=="home" and not next(s.active) and #s.routes==2)
end
do
    local s,r = rig()
    s.drop()
    s.tick(0,"skip")
    assert(r.phase=="checking" and s.writes==1)
    assert(s.tick(2)=="alert" and r.phase=="offer")
    s.tick(0,"skip")
    assert(#r.history==1 and r.income==32 and r.phase=="home")
end
do
    local s,r = rig()
    s.drive()
    s.speed=8
    s.tick(0,"skip")
    assert(r.confirm and s.stopped==1)
    s.tick(0,"skip")
    assert(r.phase=="cancel" and s.stopped==2 and s.leaves==0)
    s.tick(1)
    assert(s.leaves==0 and s.writes==0)
    s.speed=0
    s.tick(1)
    assert(s.leaves==1)
    s.inside,s.walking=false,true
    s.tick()
    assert(r.phase=="home" and r.reason=="cancelled" and #r.history==0 and s.writes==0)
end
do
    local s,r=rig()
    s.accept()
    s.at(1)
    s.speed=4
    s.tick(10)
    assert(r.phase=="pickup" and #s.entered==0)
    s.speed=0
    s.tick(2)
    assert(r.phase=="board" and s.writes==0)
end
print("PASS next order, cancellation in motion and boarding only while stopped")

local function complete(s)
    s.at(#s.routes)
    s.tick()
    s.inside,s.walking,s.sitting = false,true,nil
    s.tick()
end

for _,base in {24,32} do
    local s,r=rig()
    r.economy=base==24
    s.balance=999999999-base-1
    s.tick(0,"accept")
    assert(r.phase=="home" and r.reason=="money" and s.writes==0)
    s.balance-=1
    s.rolls={1}
    s.accept()
    assert(r.amount==base)
    s.at(1)
    s.tick(0)
    s.inside,s.walking,s.sitting=true,false,2
    s.tick()
    complete(s)
    assert(r.receipt.base==base and r.income==base+2 and s.balance==999999999 and s.writes==1)
end
print("PASS immediate final rescan and full payout preflight for both fares")

do
    local s,r = rig()
    s.rolls = {50}
    s.accept()
    s.at(1)
    s.fx=s.x+27
    s.tick(0)
    assert(r.phase=="board" and s.radius==24 and s.target and #s.entered==0)
    s.tick(15)
    assert(s.draws==0 and s.healthReads==0)
    s.fx=s.target
    s.tick()
    s.inside,s.walking,s.sitting = true,false,2
    s.tick()
    complete(s)
    local row = r.receipt
    assert(row.base==32 and row.wait==nil and row.tip==2 and row.amount==34 and row.stars==5)
    assert(row.income==34 and r.income==34 and s.balance==134 and s.writes==1)
    s.tick(0,"accept")
    s.tick(0,"left")
    s.tick(0,"accept")
    assert(r.tab=="record" and r.history[1]==row and s.draws==1 and s.writes==1)
end
for _,mode in {"cancel","lost","blocked","limit","throw"} do
    local s,r = rig()
    s.rolls={1}
    s.accept()
    s.at(1)
    s.tick(0)
    assert(r.phase=="board" and s.draws==0)
    if mode=="cancel" then
        s.tick(0,"skip")
        s.tick(0,"skip")
    elseif mode=="lost" then
        s.gone=s.fare
        s.tick()
    else
        if mode=="blocked" then
            s.tick(30)
        else
            s.inside,s.walking,s.sitting=true,false,2
            s.tick()
            if mode=="limit" then s.balance=999999967 else s.throw=true end
            complete(s)
        end
    end
    for _=1,5 do s.tick() end
    if mode=="limit" or mode=="throw" then
        assert(r.receipt.amount==34 and r.receipt.result=="unknown" and r.receipt.income==0)
        assert(s.writes==(if mode=="limit" then 0 else 1) and s.draws==1)
    else
        assert(not r.receipt and not r.rating and s.draws==0 and s.writes==0)
    end
    assert(r.income==0 and r.count==0 and #r.history==0)
end
print("PASS immediate boarding, $34 receipt, stalled approach, cancellations, credit limit and lost acknowledgement")

for _,case in {{0,5,50},{0.001,4,30},{0.03,3,15},{0.10,2,5},{0.20,1,0}} do
    local loss,stars,chance = table.unpack(case)
    for _,roll in {math.max(1,chance),chance+1} do
        local s,r=rig()
        s.rolls={roll}
        s.body,s.engine=0.56,0.63
        s.drive()
        s.speed=40
        s.tick()
        s.speed=0
        for _=1,10 do s.tick() end
        assert(s.healthReads>2 and s.draws==0 and not r.rating)
        s.body,s.engine=s.body-loss/2,s.engine-loss/2
        complete(s)
        local tip=if roll<=chance then 2 else 0
        assert(s.healthReads>=4 and s.draws==1 and r.rating==stars and r.receipt.stars==stars)
        assert(r.receipt.tip==tip and s.balance==132+tip)
    end
end
for _,mode in {"missing","invalid","nan","absent"} do
    local s,r=rig()
    if mode=="missing" then s.missing="VEHICLE::GET_VEHICLE_ENGINE_HEALTH" end
    if mode=="invalid" then s.body=1000 end
    s.drive()
    s.body=1
    if mode=="nan" then s.engine=0/0 end
    if mode=="absent" then s.body=nil end
    complete(s)
    assert(not r.rating and not r.receipt.stars and r.receipt.tip==0 and r.ratings=="")
    assert(s.writes==1 and s.balance==132 and s.draws==0)
end
print("PASS health monitoring, damage and chance boundaries, old damage, braking and missing data")

for _,hit in {"none","body","engine"} do
    local s,r=rig()
    s.body,s.engine=0.56,0.63
    s.drive()
    for i=1,40 do
        s.engine-=0.001
        s.body=if i%2==0 then 0.5601 else 0.5599
        s.tick(0.5)
        assert(r.reaction~="damage" and #s.lines==0,"wear mistaken for a crash")
    end
    if hit~="none" then
        for n=1,2 do
            s[hit]-=0.02
            s.tick(0.5)
            assert(r.reaction=="damage" and #s.lines==n)
            for _=1,16 do
                s.engine-=0.001
                s.tick(0.5)
            end
            assert(#s.lines==n)
        end
    end
    complete(s)
    if hit=="none" then
        assert(not r.reaction and r.farewell=="bye" and r.receipt.stars==5 and not r.receipt.why)
    else
        assert(not r.reaction and r.farewell=="curt" and r.receipt.stars==3 and r.receipt.why=="damage")
    end
end
for _,case in {"uneven","wear","gap"} do
    local s,r=rig()
    if case=="wear" then s.engine=0.6 end
    s.drive()
    if case=="uneven" then
        s.body,s.engine=0.9996,0.9994
    elseif case=="wear" then
        s.engine=0.599
        s.tick(0.5)
        s.body,s.engine=0.971,0.598
    else
        s.engine=nil
        s.tick(0.5)
        s.engine,s.body=1,0.7
    end
    s.tick(0.5)
    assert(r.reaction=="damage" and #s.lines==1)
    complete(s)
    assert(r.receipt.stars==(if case=="gap" then 1 else 4))
end
do
    local s,r=rig()
    s.engine=0.6
    s.drive()
    s.engine=nil
    s.tick(0.5)
    s.engine=0.594
    s.tick(0.5)
    assert(#s.lines==0)
    s.at(2)
    s.tick()
    for _=1,16 do
        s.engine-=0.001
        s.tick(0.5)
    end
    s.inside,s.walking,s.sitting = false,true,nil
    s.tick()
    assert(r.receipt.stars==5 and not r.receipt.why)
end
do
    local s,r=rig()
    s.drive()
    for _=1,20 do
        s.body-=0.01
        s.tick(0.5)
    end
    assert(#s.lines==1)
    complete(s)
    assert(r.receipt.stars==1)
end
print("PASS damaged cab, wear, jitter, delayed exit, continuous and distinct impacts")

do
    local s,r=rig()
    assert(not r.rating)
    for i=1,101 do
        s.body=1
        s.tick(0,"accept")
        s.tick(2)
        s.tick(0,"accept")
        s.at(#s.routes)
        s.tick(4)
        s.inside,s.walking,s.sitting=true,false,2
        s.tick()
        if i==1 then s.body=0.7 elseif i==2 then s.body=0.99 end
        complete(s)
        assert(r.receipt.id==i and r.income==32*i)
        s.tick(0,"accept")
    end
    assert(r.rating==4.99 and #r.ratings==100 and #r.history==30 and r.count==101)
    assert(r.history[30].income==72*32 and r.history[30].stars==5)
    Ride.reset(r,true)
    assert(r.rating==4.99 and not r.receipt and r.income==0 and #r.history==0 and s.writes==101)
end
print("PASS rolling 100 ratings, 30 immutable receipts and session reset")

do
    local places=require("../scripts/lib/yandaxi_places")
    for _,p in places do
        assert(math.abs(math.sqrt((p.wx-p.x)^2+(p.wy-p.y)^2)-3.5)<0.08)
    end
    math.randomseed(7357)
    assert(#places==362)
    for _,p in places do
        assert(p.label>=0 and p.label<336)
        local _,to=Game.dispatch(places)(p,{},{})
        assert(to and to.label>=0)
    end
    for _,origin in {{x=-2647.9,y=-6156.8,z=3.5},{x=1320,y=211,z=2.1}} do
        local choose=Game.dispatch(places)
        local recent={}
        local lastFrom,lastTo
        local starts,ends={},{}
        for _=1,100 do
            local from,to=choose(origin,recent,{})
            local d=math.sqrt((from.x-to.x)^2+(from.y-to.y)^2+(from.z-to.z)^2)
            assert(d>=400 and d<=1800 and from.label~=to.label)
            for _,route in recent do
                assert(route.from~=from.label or route.to~=to.label)
                assert(route.to~=from.label or route.from~=to.label)
            end
            table.insert(recent,{from=from.label,to=to.label})
            if #recent>4 then table.remove(recent,1) end
            assert(from.label~=lastFrom and to.label~=lastTo and from.label~=lastTo and to.label~=lastFrom)
            assert((from.area==3)==(origin.y<-6000) and (from.area==3)==(to.area==3))
            if not table.find(starts,from.label) then table.insert(starts,from.label) end
            if not table.find(ends,to.label) then table.insert(ends,to.label) end
            lastFrom,lastTo=from.label,to.label
        end
        assert(#starts>=6 and #ends>=6)
        print("PASS 100 dispatches",origin.y,"pickups",#starts,"destinations",#ends)
    end
end

do
    local s,r=rig()
    s.accept()
    s.at(1)
    s.x+=16.01
    s.tick()
    assert(r.phase=="pickup")
    s.x=s.routes[1].x+16
    s.tick(4)
    assert(r.phase=="board" and not s.greeted and not r.reaction)
    s.inside,s.sitting,s.walking=true,2,false
    s.tick()
    assert(r.phase=="drive" and s.validGreeting)
    s.at(2)
    s.x+=16.01
    s.tick()
    assert(s.leaves==0)
    s.x=s.routes[2].x+16
    s.tick()
    assert(r.phase=="exit" and s.leaves==1 and s.greeted==1)
end

for _,mode in {"speed","slide","brief","combined","missing","turn","repeat"} do
    local s,r=rig()
    s.mute=true
    s.noVelocity=mode=="missing"
    s.drive()
    assert(s.validGreeting and s.greeted==1 and not r.reaction) -- optional audio failed after seating
    if mode=="combined" then s.body=0.99 end
    for i=1,(if mode=="brief" then 14 elseif mode=="repeat" then 60 else 16) do
        s.speed=36
        if mode=="turn" then
            s.vx,s.speed=20*math.sin(i*0.12),20*math.cos(i*0.12)
        elseif mode=="slide" then s.vx,s.speed=7,13 end
        s.tick(0.2)
    end
    s.vx,s.speed=0,0
    complete(s)
    local expected=if mode=="missing" or mode=="brief" then 5 elseif mode=="combined" or mode=="repeat" then 3 else 4
    local why=if expected==5 then nil elseif mode=="combined" then "damage_speed" elseif mode=="turn" or mode=="slide" then "turn" else "speed"
    assert(r.rating==expected and r.receipt.why==why and s.greeted==1 and s.writes==1,mode)
end
print("PASS 16 m boundary, greeting once, unsupported voice/velocity, speed, slide, hard turn, combined and repeated penalties")

for _,mode in {"repeat while waiting","impact","speed","late slide","arrival"} do
    local s,r=rig()
    s.drive()
    local function straight(n)
        for _=1,n do s.tick(0.2) end
    end
    -- Four samples at ~11 m/s². Keep sideways speed below the slide threshold.
    local function arc(i)
        s.vx,s.speed=20*math.sin(i*0.11),20*math.cos(i*0.11)
        s.tick(0.2)
    end
    local speeding=mode=="speed"
    if speeding then
        s.speed=36
        straight(15)
    end
    arc(-2)
    -- Include the initial heading so sample 7 coincides with a damage
    -- check, or sample 25 lands five seconds after the speed complaint.
    straight(if speeding then 20 else 2)
    for i=-1,1 do arc(i) end
    if not speeding then s.body=0.92 end
    arc(2)
    local first=if speeding then "speed" else "damage"
    assert(r.reaction==first and #s.lines==1 and s.lines[1]==(if speeding then 0x26EE6CFC else 0xE49E566B))
    assert(r.samples.motion.strikes==(if speeding then 1 else 0))
    if mode=="arrival" then
        s.vx,s.speed=0,0
        complete(s)
        assert(#s.lines==2 and not r.reaction and r.farewell=="curt" and r.receipt.why=="damage")
        continue
    elseif mode=="late slide" then
        s.vx,s.speed=7,20
        straight(35)
        assert(r.samples.motion.strikes==1 and #s.lines==1)
    else
        if mode=="repeat while waiting" then
            straight(21)
            for i=1,-2,-1 do arc(i) end
            assert(r.samples.motion.strikes==0,"penalty before the first turn request")
        end
        -- Wait until one sample before the six-second speech window opens.
        straight(if mode=="impact" then 29 else 4)
        assert(#s.lines==1 and r.reaction==first)
        s.tick(0.2)
        assert(r.reaction=="turn" and #s.lines==2 and s.lines[2]==0x26EE6CFC,mode)
        straight(31)
        assert(#s.lines==2,"replayed turn request")
        local sign=if mode=="repeat while waiting" then 1 else -1
        for i=-1,2 do arc(sign*i) end
        assert(r.samples.motion.strikes==(if speeding then 2 else 1))
    end
    s.vx,s.speed=0,0
    complete(s)
    assert(r.receipt.stars==(if speeding then 3 else 2) and r.receipt.why==(if speeding then "turn" else "damage_turn"))
end
print("PASS one turn request after impact or speed, no early repeat penalty, late slide and arrival")

for _,mode in {"recover","off","blank","timeout"} do
    local s=create()
    if mode=="recover" then detour(s,3) end
    local r=Ride.new(Game.new(s.host,Game.dispatch(require("../scripts/lib/yandaxi_places"))),nil,nil,s.random)
    if mode=="timeout" then s.ready=false elseif mode=="blank" then s.blank=1 else s.off=1 end
    if mode=="blank" then s.nodes,s.noOrigin=true,true end
    Ride.step(r,s.player,0,"accept")
    local first,firstTo=r.world.from,r.world.to
    Ride.step(r,s.player,3,nil)
    assert(r.phase=="checking" and r.replanned and r.world.from~=first and s.deleted==2)
    local second,secondTo=r.world.from,r.world.to
    if mode=="off" then s.off=3 elseif mode=="blank" then s.blank=3 end
    assert(Ride.step(r,s.player,3,nil)=="alert")
    assert(not next(s.active) and s.deleted==4 and #s.routes==0 and s.writes==0)
    assert(r.phase=="offer" and not r.reason and r.from==r.world.from and r.to==r.world.to)
    if mode=="recover" then
        assert(r.estimate and math.abs(r.meters-s.expected)<0.01)
    else
        assert(r.estimate)
        if mode=="off" then
            for _,pair in {{first,firstTo},{second,secondTo}} do
                assert(not (r.from==pair[1] and r.to==pair[2] or r.from==pair[2] and r.to==pair[1]))
            end
        end
    end
    Ride.step(r,s.player,0,"accept")
    assert(r.phase=="pickup" and #s.routes==1)
    if mode=="off" then
        for _,id in {1,3} do
            local wrong=s.paths[id][2]
            assert(s.routes[1].x~=wrong[1] or s.routes[1].y~=wrong[2])
        end
    end
    if mode=="recover" then
        assert(r.meters>r.distance)
    else
        assert(math.abs(r.meters-r.distance)<0.01)
    end
end
print("PASS retry, estimated catalog offer after two failures, GPS and bounded cleanup")

-- One nearby pickup, five destinations clustered too close together for
-- a trip between them. The sixth offer must be the first pair again.
local function fiveRoutes()
    local places={{x=1715.5,y=174.1,z=2.1,area=47,label=0}}
    for i=1,5 do
        table.insert(places,{x=2800+i*50,y=174.1,z=2.1,area=47,label=i})
    end
    return places
end

do
    -- Of two possible pairs, the first is unmeasured, the second misses
    -- the drop-off. Keep the unmeasured pair, excluding the missed kerb.
    local s=create()
    local points=fiveRoutes()
    local r=Ride.new(Game.new(s.host,Game.dispatch({points[1],points[2],points[3]})),nil,nil,s.random)
    s.blank=1
    Ride.step(r,s.player,0,"accept")
    local first=r.world.to
    Ride.step(r,s.player,3,nil)
    assert(r.replanned and r.world.to~=first)
    s.paths[4][2][1]+=100 -- miss only the drop-off, not the shared pickup
    assert(Ride.step(r,s.player,3,nil)=="alert")
    assert(r.from==0 and r.to==first and r.estimate and not next(s.active))
end
do
    local s=create()
    local r=Ride.new(Game.new(s.host,Game.dispatch(fiveRoutes())),nil,nil,s.random)
    local seen={}
    for i=1,50 do
        -- A checked candidate discarded before the alert is not an offer.
        Ride.step(r,s.player,0,"accept")
        Ride.step(r,s.player,0,"skip")
        assert(r.phase=="home")
        Ride.step(r,s.player,0,"accept")
        assert(Ride.step(r,s.player,2,nil)=="alert" and r.from==0)
        if i<=5 then assert(not seen[r.to]) else assert(seen[r.to]==i-5) end
        seen[r.to]=i
        if i%3==0 then
            Ride.step(r,s.player,15,nil)
        elseif i%3==1 then
            Ride.step(r,s.player,0,"skip")
        else
            Ride.step(r,s.player,0,"accept")
            Ride.step(r,s.player,0,"skip")
            Ride.step(r,s.player,0,"skip")
        end
        assert(r.phase=="home" and not next(s.active))
    end
end

do
    local s=create()
    local places=fiveRoutes()
    local r=Ride.new(Game.new(s.host,Game.dispatch(places)),nil,nil,s.random)
    local function step(dt,command)
        local event,err=Ride.step(r,s.player,dt,command)
        assert(event~="error",tostring(err))
        return event
    end
    step(0,"accept")
    assert(step(2)=="alert")
    local done=r.to
    step(0,"accept")
    s.at(1)
    step(4)
    s.inside,s.sitting,s.walking=true,2,false
    step(0.1)
    s.at(2)
    step(0.1)
    s.inside,s.sitting,s.walking=false,nil,true
    step(0.1)
    assert(r.phase=="checking")
    step(0,"accept")
    -- Stand near the other endpoints so the only options are return trips.
    for _=1,4 do
        step(0,"accept")
        assert(step(2)=="alert" and r.to==0 and r.from~=done)
        step(0,"skip")
    end
    step(0,"accept")
    assert(r.phase=="checking" and r.world.from==done and r.world.to==0)
    step(0,"skip")
    -- A farther eligible route beats a repeat when local pairs run out.
    table.insert(places,{x=5500,y=174.1,z=2.1,area=47,label=6})
    table.insert(places,{x=6200,y=174.1,z=2.1,area=47,label=7})
    step(0,"accept")
    assert(step(2)=="alert" and r.from+r.to==13)
end
do
    local s=create()
    local points=fiveRoutes()
    local r=Ride.new(Game.new(s.host,Game.dispatch({points[1],points[2]})),nil,nil,s.random)
    for _=1,3 do
        Ride.step(r,s.player,0,"accept")
        assert(Ride.step(r,s.player,2,nil)=="alert" and r.from==0 and r.to==1)
        Ride.step(r,s.player,0,"skip")
    end
end
print("PASS rolling five offers, expiry, skip, cancellation, hidden checks, reverse trips, completed history and sparse fallback")

for _,mode in {"wave","refuse","noTurn","late"} do
    local s,r=rig()
    s[mode]=true
    s.accept()
    s.at(1)
    if mode~="late" then
        s.fx=s.x+1.6
        s.x+=90
        s.tick()
        assert(not s.facing and s.claimed and not s.greeted)
        s.x-=60
        for _=1,20 do s.tick() end
        assert(not s.greeted and not r.reaction and not s.target)
        s.at(1)
    end
    s.tick(0)
    assert(r.phase=="board" and not s.target and s.entered[1]==0 and s.draws==0)
    s.inside,s.sitting,s.walking=true,2,false
    s.tick()
    assert(r.phase=="drive" and s.greeted==1 and s.validGreeting)
    assert(not s.onFootGreeting and not r.reaction)
    complete(s)
    assert(s.releases==1 and s.writes==1 and s.balance==132)
end
print("PASS face, one seated greeting, declined speech, optional turn and arrival without a run-up")

-- A two-seater exposes one passenger seat (0). A coupe may report
-- rear seats despite only having front doors.
for _,mode in {"two","coupe","rearFull","rearWarp","left","retry"} do
    local s,r=rig()
    s.doors,s.seats=4,1
    if mode=="coupe" then s.seats=3 end
    if mode=="rearFull" then s.doors,s.seats,s.occupied=6,3,{true,true} end
    if mode=="rearWarp" then s.doors,s.seats,s.warp=6,3,{true,true} end
    s.accept()
    s.at(1)
    if mode=="left" or mode=="retry" then s.fx=s.x-2 end
    s.tick(0)
    assert(r.phase=="board" and r.seat==0)
    if mode=="left" or mode=="retry" then
        assert(s.target>s.x and s.targetY>s.y)
        assert(#s.entered==0)
        if mode=="retry" then s.tick(10) end
        assert(r.seat==0 and #s.entered==0)
        s.fx,s.fy=s.target,s.targetY
        s.tick()
    end
    assert(#s.entered==1 and s.entered[1]==0 and s.driver==s.player)
    s.inside,s.walking,s.sitting=true,false,nil
    s.tick()
    assert(r.phase=="board" and #s.routes==1)
    s.sitting=0
    s.tick()
    assert(r.phase=="drive" and #s.routes==2)
    complete(s)
    assert(r.phase=="checking" and s.writes==1 and s.releases==1 and s.leaves==1)
end
-- VODKA reported five passenger slots for both sports cars. On some
-- instances every probed slot was free but flagged for direct entry only.
local sports = {banshee="0x4892BE1F9E76DE37",d10="0x96F79E5E3405B7E9"}
for _,mode in {"indexBusy","direct","bikeLeft","bikeRight","bikeDirect","banshee","d10"} do
    local s,r=rig()
    s.seats,s.doors=1,2
    s.bike=mode:sub(1,4)=="bike"
    s.notCar,s.indexBusy=s.bike,mode=="indexBusy"
    s.warp[0]=mode=="direct" or mode=="bikeDirect"
    if sports[mode] then
        s.cabModel,s.seats,s.warp=sports[mode],5,{[0]=true,true,true}
    end
    s.accept()
    s.at(1)
    local side=if mode=="bikeLeft" then -1 else 1
    s.fx=s.x+side*5
    s.tick()
    assert(r.phase=="board" and r.seat==0 and #s.entered==0)
    assert((s.target-s.x)*side>0 and (s.targetY<s.y)==s.bike)
    if s.bike then
        assert((s.pathEnd[1]-s.x)*(s.pathStart[1]-s.x)>0 and s.pathEnd[2]<s.y)
    end
    s.fx,s.fy,s.speed=s.target,s.targetY,0.3
    s.tick()
    assert(#s.entered==0)
    s.speed=0.29
    if s.warp[0] then
        s.fx=s.target+0.96
        s.tick()
        assert(#s.entered==0 and not r.entering)
        s.fx=s.target+0.94
    end
    s.tick()
    assert(#s.entered==1 and s.entered[1]==0 and r.phase=="board")
    s.inside,s.walking=true,false
    s.tick()
    assert(r.phase=="board" and s.writes==0)
    s.sitting=0
    s.tick()
    assert(r.phase=="drive" and s.driver==s.player)
    s.speed=0
    complete(s)
    assert(s.writes==1 and s.leaves==1)
end
for _,mode in {"occupied","occupant","missingWarp","sedan","unknown","bike"} do
    local s,r=rig()
    s.seats,s.warp,s.cabModel=5,{[0]=true,true,true},sports.banshee
    if mode=="occupied" then s.occupied[0]=true end
    if mode=="occupant" then s.occupant=0 end
    if mode=="missingWarp" then s.missing="TASK::TASK_WARP_PED_INTO_VEHICLE" end
    if mode=="sedan" then s.cabModel="0xBF0A70C52349C98F" end
    if mode=="unknown" then s.cabModel="0x1234567890ABCDEF" end
    if mode=="bike" then s.bike,s.notCar=true,true end
    s.tick(0,"accept")
    assert(r.phase=="home" and r.reason=="full" and #s.routes==0 and #s.entered==0,mode)
end
do
    local s,r=rig()
    s.cabModel,s.seats,s.warp=sports.d10,5,{[0]=true,true,true}
    s.accept()
    s.at(1)
    s.fx=s.x+5
    s.tick()
    assert(r.seat==0 and #s.entered==0)
    s.fx,s.fy,s.occupant=s.target,s.targetY,0
    s.tick()
    assert(r.phase=="board" and #s.entered==0 and s.writes==0)
    -- Re-read the current flags. Normal entry works even without the warp native.
    s.occupant,s.warp[0],s.missing=nil,false,"TASK::TASK_WARP_PED_INTO_VEHICLE"
    s.tick()
    assert(#s.entered==1 and s.entered[1]==0 and s.writes==0)
end
print("PASS sports front entry, occupied seat, normal door recovery and no rear warp")
for _,mode in {"occupied","occupant","bikeOccupied","solo","bicycle","missingWarp","bikeCount","noBike","noBicycle"} do
    local s,r=rig()
    s.seats,s.doors=1,2
    s.bike=mode=="bikeOccupied" or mode=="solo" or mode=="bicycle" or mode=="bikeCount"
        or mode=="noBike" or mode=="noBicycle"
    s.notCar,s.bicycle=s.bike,mode=="bicycle"
    if mode=="solo" then s.seats=0 end
    if mode=="occupant" then s.occupant,s.indexBusy=0,true end
    if mode=="missingWarp" then s.warp[0],s.missing=true,"TASK::TASK_WARP_PED_INTO_VEHICLE" end
    if mode=="noBike" then s.missing="VEHICLE::IS_THIS_MODEL_A_BIKE" end
    if mode=="noBicycle" then s.missing="VEHICLE::IS_THIS_MODEL_A_BICYCLE" end
    if mode=="bikeCount" then s.seats=3 end
    s.occupied[0]=mode=="occupied" or mode=="bikeOccupied" or mode=="bikeCount"
    s.tick(0,"accept")
    local reason=if mode=="solo" or mode=="bicycle" or mode=="noBike" or mode=="noBicycle" then "vehicle" else "full"
    assert(r.phase=="home" and r.reason==reason and #s.routes==0 and #s.entered==0)
end
do
    local s,r=rig()
    s.seats,s.warp[0],s.bike,s.notCar=1,true,true,true
    s.accept()
    s.at(1)
    s.fx=s.x-5
    s.tick()
    s.fx,s.fy,s.occupant=s.target,s.targetY,0
    s.tick()
    assert(r.phase=="board" and #s.entered==0 and s.writes==0)
    s.occupant=nil
    s.tick()
    assert(#s.entered==1 and s.writes==0)
end
for _,mode in {"entering","unknown","offFoot"} do
    local s,r=rig()
    s.seats,s.warp[0]=1,true
    s.accept()
    s.at(1)
    s.speed=2
    s.tick()
    assert(s.claimed)
    s.speed=0
    s.gettingIn,s.walking=mode=="entering",mode~="offFoot"
    if mode=="unknown" then s.missing="PED::IS_PED_GETTING_INTO_A_VEHICLE" end
    s.tick()
    assert(r.phase=="board" and not r.entering and #s.entered==0 and not s.target,mode)
    s.gettingIn,s.walking,s.missing=false,true,nil
    s.tick()
    assert(#s.entered==1 and r.entering)
end
do
    local s,r=rig()
    s.doors,s.warp[0]=4,true
    s.accept()
    s.at(1)
    s.tick()
    assert(r.seat==2 and s.entered[1]==2)
end
print("PASS single-seat fallback, direct placement, both pillion sides, occupancy, solo and bicycle rejection")
print("PASS two-seaters, front approach and retry, coupe priority, occupied or unreachable seats, drop-off and payout")

do
    local s,r=rig()
    s.delay=10
    s.tick(0,"accept")
    for _=1,99 do assert(not s.tick(0.1) and r.phase=="checking") end
    assert(s.tick(0.1)=="alert")
end
do
    local s,r=rig()
    s.drive()
    s.delay=10
    complete(s)
    assert(r.phase=="checking" and not r.reaction and r.farewell=="bye" and s.lines[1]==0x697B520F)
    s.tick(2)
    assert(not r.receipt and r.history[1].amount==32)
    s.tick(7.99)
    assert(r.phase=="checking" and s.tick(0.01)=="alert" and s.writes==1)
end
do
    local s,r=rig()
    s.rural,s.hidden,s.rejectSpawn,s.manualSpawn=true,true,true,true
    s.accept()
    s.at(1)
    s.tick()
    assert(s.spawns==1)
    local model=s.spawn.model
    s.rejectSpawn=false
    s.tick(2)
    assert(s.spawns==2 and model~=s.spawn.model)
    s.tick(6)
    assert(s.spawns==2)
    s.spawnArrival()
    s.inView=true
    s.tick(0.5)
    assert(s.hidden and s.claims==0)
    s.inView=false
    s.tick(0.5)
    assert(not s.hidden and s.claims==1 and r.phase=="board")
    s.gone,s.refusedPed,s.claimed=s.fare,true,false
    s.tick()
    assert(r.phase=="pickup" and not r.passenger and s.spawns==3 and not s.refusals)
    s.spawnArrival()
    s.tick(0.5)
    assert(r.phase=="board" and s.claims==2)
end
do
    local s,r=rig()
    s.manualSpawn=true
    s.accept()
    s.at(1)
    s.tick()
    local model = s.spawn.model
    s.spawnArrival()
    s.tick(10.1)
    assert(r.phase=="pickup" and s.spawns==1 and s.claims==0)
    s.tick(0.25)
    assert(s.spawns==2 and model~=s.spawn.model and s.claims==0)
    s.spawnArrival()
    s.tick(0.5)
    assert(r.phase=="board" and s.claims==1)
end
do
    local s,r=rig()
    s.drive()
    assert(not r.reaction and s.greeted==1)
    s.tick(9)
    assert(not r.reaction)
    s.body=0.98
    s.tick(0.5)
    assert(r.reaction=="damage" and s.lines[1]==0x26EE6CFC)
    s.body=0.97
    s.tick(0.5)
    assert(#s.lines==1)
    complete(s)
    assert(not r.reaction and r.farewell=="curt" and s.lines[2]==0x3844C3A7)
end
print("PASS ten-second searches, rural spawn retries, invisible arrivals, late boarding and complaints")

do
    local s,r=rig()
    s.drive()
    for _=1,1200 do
        s.tick(1/60)
        assert(not r.reaction and #s.lines==0)
    end
    assert(s.greeted==1 and s.draws==0)
    complete(s)
    assert(not r.reaction and r.farewell=="bye" and r.rating==5 and s.draws==1)
end
print("PASS no small talk or additional random draw on a quiet drive")

for _,action in {"cancel","reset","lost"} do
    local s,r=rig()
    s.drive()
    s.tick(9)
    if action=="reset" then
        Ride.reset(r,true)
    elseif action=="lost" then
        s.gone=s.fare
        s.tick()
        assert(r.reason=="lost")
    else
        s.tick(0,"skip")
        assert(r.confirm)
        s.tick(0,"skip")
        assert(r.phase=="cancel")
        s.inside,s.walking,s.sitting=false,true,nil
        s.tick()
        assert(r.reason=="cancelled")
    end
    assert(r.phase=="home" and not r.reaction and s.writes==0)
    if action=="cancel" then
        s.tick(0,"accept")
        assert(s.tick(2)=="alert")
        s.tick(0,"accept")
        s.at(3)
        s.tick()
        assert(r.phase=="board" and s.greeted==1)
        s.inside,s.walking,s.sitting=true,false,s.entered[2]
        s.tick()
        s.tick(9)
        assert(r.phase=="drive" and s.greeted==2 and not r.reaction)
    end
end
print("PASS no stray dialogue after cancellation, reset or passenger loss")

for _,key in {"damage","bye","curt"} do
    local s,r=rig()
    s.drive()
    if key~="bye" then
        s.body=0.98
        s.tick()
    end
    if key~="damage" then
        s.at(2)
        s.tick()
    end
    if key=="damage" then assert(r.reaction==key and r.reactionTime==3)
    else assert(not r.reaction and r.farewell==key) end
    s.gone=s.fare
    s.tick()
    assert(r.reason=="lost" and not r.reaction and not r.reactionTime)
end
print("PASS cancellation clears warnings and farewells stay voice-only")

do
    local s,r=rig()
    s.anchor,s.rural=true,true
    s.x,s.y,s.z=-2330,-5280,2.4
    s.accept()
    s.at(1)
    s.x+=11
    s.fx,s.fy,s.fz=s.x+4,s.y+3,s.z
    s.tick()
    assert(r.from==268 and r.distance==11 and r.phase=="board" and s.claims==1 and s.spawns==1)
    s.manualSpawn=true
    s.tick(9)
    assert(not r.reason and r.phase=="board")
    s.tick(7)
    assert(r.phase=="board" and s.releases==0 and not r.reason and r.seat==2)
    s.tick(0.5)
    assert(s.claims==1 and r.passenger and not r.reason)
end
do
    local s,r=rig()
    s.refusedPed,s.invalidItem=true,true
    s.accept()
    s.at(1)
    s.tick()
    assert(r.phase=="pickup" and not s.refusals and s.claims==0 and not s.set)
end
print("PASS Rusty Anchor at 11 m without sidewalk, blocked pedestrian excluded, incomplete snapshot rejected")

for _,mode in {"return","expiry","boundary","long frame","cab","wanted","death","damage","lost","reset","cancel","stolen"} do
    local s,r=rig()
    s.drive()
    local stopped = s.stopped
    s.driver,s.vehicle=nil,nil
    s.speed=1
    s.tick(0)
    assert(r.phase=="drive" and r.driverWait==30 and s.stopped==stopped and s.leaves==0)
    s.tick(3)
    assert(r.driverWait==27 and #s.lines==1 and not r.reaction)
    if mode=="return" then
        s.tick(25)
        s.driver,s.vehicle=s.player,s.cab
        s.tick(1)
        assert(not r.driverWait and r.phase=="drive" and r.elapsed==29 and s.greeted==1)
        assert(s.stopped==stopped and #s.routes==2 and #s.lines==1)
        s.speed=0
        complete(s)
        assert(s.writes==1 and r.receipt.stars==5)
        continue
    elseif mode=="expiry" then s.tick(27)
    elseif mode=="boundary" then s.driver,s.vehicle=s.player,s.cab; s.tick(27)
    elseif mode=="long frame" then s.tick(40)
    elseif mode=="cab" then s.vehicle="other"; s.tick()
    elseif mode=="wanted" then s.wanted=1; s.tick()
    elseif mode=="death" then s.dead=s.player; s.tick()
    elseif mode=="damage" then s.drivable=false; s.tick()
    elseif mode=="lost" then s.inside,s.sitting,s.walking=false,nil,true; s.tick(2)
    elseif mode=="reset" then Ride.reset(r,false)
    elseif mode=="cancel" then s.tick(0,"skip"); s.tick(0,"skip")
    elseif mode=="stolen" then s.driver="thief"; s.tick() end
    assert((r.phase=="home" or r.phase=="cancel") and not r.driverWait and s.writes==0 and s.leaves==0,mode)
end
print("PASS driver wait 29/30, missed frame, passenger loss, mission reset, stolen car and hard cancellations")

for _,mode in {"paid","bank","unsafe","opposite","retry","moving","manual","lost","timeout","mission","finish","wear","gap","continuous","nearby"} do
    local s,r=rig()
    s.drive()
    s.speed=12
    s.y+=550
    s.body=0.90
    s.tick(0.5)
    assert(not r.earlyStop and r.crashes==1)
    if mode=="continuous" then s.body=0.79 end
    s.tick(if mode=="nearby" then 0.5 else 3)
    if mode=="gap" then s.body=nil; s.tick(0.5) end
    if mode=="finish" then s.at(2); s.speed=0 end
    if mode=="wear" then s.engine=0.5 else s.body=0.65 end
    s.tick(0.5)
    if mode=="finish" then
        assert(r.phase=="exit" and not r.earlyStop)
        continue
    elseif mode=="gap" or mode=="wear" or mode=="continuous" or mode=="nearby" then
        assert(r.phase=="drive" and not r.earlyStop,mode)
        continue
    end
    assert(r.earlyStop and r.phase=="drive" and s.leaves==0 and s.writes==0)
    assert(r.reaction=="stop" and r.reactionTime==3)
    local partial=r.partial
    assert(partial==15 and r.amount==partial and not r.urgent and not r.tripMeters)
    assert(s.lines[#s.lines]==0x26EE6CFC)
    s.y+=120
    s.tick(1)
    assert(s.leaves==0 and r.partial==partial)
    if mode=="manual" then s.tick(0,"skip"); s.tick(0,"skip")
    elseif mode=="lost" then s.gone=s.fare; s.tick()
    elseif mode=="mission" then Ride.reset(r,false)
    else
        s.speed=0
        if mode=="unsafe" or mode=="opposite" then
            s.noPavement,s.wrongSide=mode=="unsafe",mode=="opposite"
            s.tick(1)
            assert(s.leaves==0 and r.phase=="drive" and r.reason=="move")
            s.noPavement,s.wrongSide=false,false
        end
        s.tick(1)
        assert(r.phase=="exit" and s.leaves==1 and s.writes==0,mode)
        if mode=="retry" then
            s.noPavement=true
            s.tick(8)
            assert(s.leaves==1 and s.writes==0)
            s.noPavement=false
            s.tick(0.5)
            assert(s.leaves==2)
        end
        if mode=="timeout" then s.tick(31)
        else
            if mode=="moving" then s.y+=6 end
            s.uncertain=mode=="bank"
            s.inside,s.walking,s.sitting=false,true,nil
            s.tick()
            if mode~="moving" then
                assert(s.balance==100+partial and s.writes==1 and r.receipt.earlyStop and r.receipt.amount==partial)
                assert(r.receipt.stars==1 and r.receipt.tip==0 and r.rating==1)
                assert(r.income==(if mode=="bank" then 0 else partial))
                s.tick(0)
                assert(s.writes==1 and not r.earlyStop or (mode=="bank" and r.phase=="receipt" and s.writes==1))
                continue
            end
        end
    end
    assert(s.writes==0 and not r.rating and not r.receipt,mode)
end
print("PASS distinct serious crashes, safe exit, frozen partial fare, ambiguous bank, no false payouts")

for _,mode in {"normal","muted","busy"} do
    local s,r=rig()
    s.drive()
    s.bump=true
    s.tick(31)
    assert(r.phase=="drive" and r.seatMissing and s.leaves==0 and s.writes==0)
    s.bump=false
    s.at(2)
    s.y-=32
    s.speed=10
    s.mute=mode=="muted"
    if mode=="busy" then s.playing=42 end
    s.tick()
    s.tick()
    assert(not r.seatMissing and not r.reaction and #s.lines==(if mode=="busy" then 0 else 1))
    assert(r.thanked==(mode=="normal"))
    s.speed=0
    complete(s)
    assert(s.writes==1 and r.receipt.stars==5)
    if mode=="normal" then assert(#s.lines==2 and s.lines[2]==0x9AE2B3FC) end
end
print("PASS confirmed occupant during a sitting flag gap, approach thanks, mute and busy voice")

for _,mode in {"confirmed","other","absent","muted","busy"} do
    local s,r=rig()
    s.drive()
    if mode=="confirmed" or mode=="other" then
        s.bump=true
        if mode=="other" then s.sitting,s.occupant=nil,2 end
        s.tick(30)
        if mode=="other" then
            assert(r.phase=="cancel" and s.writes==0)
        else
            s.at(2)
            s.tick()
            assert(r.phase=="exit" and s.leaves==1)
        end
    else
        s.mute=mode=="muted"
        if mode=="busy" then s.playing=42 end
        s.body=0.90
        s.tick(0.5)
        assert(r.crashes==1)
        if mode=="absent" then
            s.tick(1)
            local loss=r.samples.damageLoss
            r.samples.motion.strikes=2
            s.driver,s.vehicle=nil,nil
            s.tick(5)
            s.body=0.60
            s.driver,s.vehicle=s.player,s.cab
            s.tick(0.5)
            assert(r.crashes==1 and not r.earlyStop and r.samples.motion.strikes==2)
            assert(r.samples.damageLoss>=loss and not r.driverWait)
        else
            assert(r.reaction=="damage" and r.reactionTime==3)
        end
    end
end
print("PASS stale seat flag at arrival, other occupant, retained penalties, muted and busy impact")

for _,mode in {"normal","busy","gap","soft","noise","damage","muted"} do
    local s,r=rig()
    s.drive()
    s.tick(7)
    if mode=="busy" then s.playing=42 end
    s.mute=mode=="muted"
    for i,speed in {24,21,18} do
        s.speed=if mode=="soft" then 24-i elseif mode=="noise" and i==3 then 21 else speed
        if mode=="damage" and i==1 then s.body=0.9; r.samples.damageTimer=0 end
        s.tick(if mode=="gap" and i==2 then 1 else 0.2)
    end
    assert(r.samples.motion.strikes==0 and s.writes==0)
    if mode=="damage" then
        assert(r.reaction=="damage" and not r.brakeVoice and #s.lines==1)
        continue
    end
    assert(not r.reaction and r.complaintTimer<=0)
    if mode=="normal" or mode=="muted" then
        assert(r.brakeVoice==(mode=="normal") and s.lines[1]==0xE49E566B)
        local calls=#s.lines
        for _,speed in {24,21,18} do s.speed=speed; s.tick(0.2) end
        assert(#s.lines==calls)
    else
        assert(#s.lines==0)
    end
    s.speed=0
    complete(s)
    assert(r.receipt.stars==5 and not r.receipt.why)
end
print("PASS hard braking once, no text or score change, muted, busy, noisy and interrupted motion")

do
    local s,r=rig()
    s.drive()
    s.tick(10)
    s.at(2)
    s.speed=13
    s.y-=80
    s.tick(0.2)
    s.tick(0.2)
    assert(r.thanked and #s.lines==1 and not r.reaction and s.lines[1]==0x697B520F)
    s.speed=0
    complete(s)
    assert(#s.lines==2 and s.lines[2]==0x9AE2B3FC and r.receipt.stars==5 and not r.reaction)
end
print("PASS early approach thanks and separate voice-only goodbye")

for _,mode in {"seat","velocity","frame","normal","busy"} do
    local s,r=rig()
    s.drive()
    s.tick(10)
    if mode=="busy" then s.playing=42 end
    for i,speed in {24,21,18} do
        s.speed=speed
        if i==3 and mode~="normal" and mode~="busy" then
            s.bump,s.noVelocity=mode=="seat",mode=="velocity"
            s.tick(if mode=="frame" then 1 else 0.2)
            s.bump,s.noVelocity=false,false
        end
        for _=1,12 do s.tick(1/60) end
    end
    if mode=="normal" then
        assert(r.brakeVoice and #s.lines==1)
        s.at(2)
        s.y-=80
        s.tick(5.8)
        assert(r.thanked==nil)
        s.y-=1
        s.tick(0.3)
        assert(r.thanked==nil,"thanked while moving away")
        s.y+=2
        s.tick(0.2)
        assert(r.thanked and #s.lines==2 and not r.reaction)
        for _,speed in {24,21,18} do s.speed=speed; s.tick(0.2) end
        assert(#s.lines==2)
    elseif mode=="busy" then
        assert(not r.brakeVoice and #s.lines==0)
        s.playing=nil
        s.tick(7)
        for _,speed in {24,21,18} do s.speed=speed; s.tick(0.2) end
        assert(r.brakeVoice and #s.lines==1)
    else
        assert(not r.brakeVoice and #s.lines==0,mode)
    end
end
print("PASS braking at 60 FPS, telemetry gaps, later retry, delayed thanks on approach only")

do
    local s,r=rig()
    s.drive()
    s.speed=36
    for _=1,15 do s.tick(0.2) end
    assert(r.reaction=="speed" and r.complaintTimer==6)
    s.playing=42
    s.body=0.9
    s.tick(0.5)
    assert(r.reaction=="damage" and r.reactionTime==3 and r.crashes==1)
    assert(#s.lines==1 and r.complaintTimer==5.5 and r.samples.motion.strikes==1)
    s.tick(3)
    s.body=0.8
    s.tick(0.5)
    assert(r.earlyStop and r.reaction=="stop" and r.reactionTime==3 and #s.lines==1)
end
print("PASS priority impact preserves scoring window, busy early-stop warning replaces impact")
