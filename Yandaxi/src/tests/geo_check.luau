-- Luau CLI only. No game, profile, RNG, fake_world or native measurements.
local Geo = require("./geo")
local Game = require("./game")
local places = require("../scripts/lib/yandaxi_places")

local function close(a,b)
    assert(math.abs(a-b)<0.002,tostring(a).." vs "..tostring(b))
end

local function checkStorage(value,depth)
    assert(depth<=8,"VISE storage nesting")
    local count = 1
    if type(value)=="table" then
        for _,v in value do count += checkStorage(v,depth+1) end
    elseif type(value)=="number" then
        assert(math.abs(value)<math.huge,"non-finite storage")
    else
        assert(type(value)=="string" or type(value)=="boolean")
    end
    return count
end

local function simulate(mode, staged)
    local tick,unload,report
    local active,created,deleted = {},0,0
    local player,mission = 1,mode=="mission" or mode=="allowed"
    if mode=="unknown" then mission=nil end
    local function call(name,sig,a,b,c,d,e,f)
        if name=="PLAYER::PLAYER_PED_ID" then return player end
        if name=="DLC::GET_IS_LOADING_SCREEN_ACTIVE" or name=="STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS"
            or name=="MISC::_GET_PAUSE_STATE_FLAGS" then return false end
        if name=="CAMERA::IS_SCREEN_FADED_IN" or name=="CAMERA::IS_GAMEPLAY_CAM_RENDERING" then return true end
        if name=="PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING" then
            assert(sig=="v3,buf,buf,i32->b" and f==1)
            if mode=="no-road" then return false end
            buffer.writef32(d,0,a)
            buffer.writef32(d,4,b)
            buffer.writef32(d,8,c)
            return true
        end
        if name=="PATH::_SIMULATED_ROUTE_CREATE" then
            assert(sig=="v3,v3->i32")
            if mode=="no-road" then return -1 end
            local id = if active[0] then 1 else 0
            assert(not active[id],"more than two concurrent paths")
            created += 1
            local dx,dy,dz = d-a,e-b,f-c
            active[id] = {x=a,y=b,z=c,dx=dx,dy=dy,dz=dz,first=created==1,
                port=math.abs(d-334.7)<1,reverse=d < -7000,eta=math.sqrt(dx^2+dy^2+dz^2)/10}
            return id
        end
        local p = assert(active[a],"access after delete or unexpected native "..name)
        if name=="PATH::_SIMULATED_ROUTE_DELETE" then
            assert(sig=="i32->")
            if mode=="delete-error" then error("delete refused") end
            active[a] = nil
            deleted += 1
            return
        end
        if name=="PATH::SIMULATED_ROUTE_IS_LOADED" then
            assert(sig=="i32->b")
            return mode~="silent" and not (mode=="alternate" and p.first)
        end
        if name=="PATH::SIMULATED_ROUTE_GET_ETA" then
            assert(sig=="i32->f32")
            if mode=="missing-eta" then return 0/0 end
            return p.eta
        end
        assert(name=="PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION" and sig=="i32,f32,buf,buf->",name)
        assert(b>=0 and b<=1)
        if mode=="exception" then error("sample refused") end
        if mode=="empty" or (mode=="bad-mid" and b==0.5)
            or (mode=="bad-second" and p.port and b==0.5) then return end
        local t = if p.reverse then 1-b else b
        if mode=="collapsed" then t=1 end
        -- Deliberate two-segment detour in the XY plane. Not a real harbor map.
        local bend = if p.port then 0.75*(1-math.abs(2*t-1)) else 0
        local x = p.x+t*p.dx-bend*p.dy
        if mode=="off-target" or (mode=="bad-start" and t==0) then x += 200 end
        if mode=="nan" and b==0.25 then x=0/0 end
        buffer.writef32(c,0,x)
        buffer.writef32(c,4,p.y+t*p.dy+bend*p.dx)
        buffer.writef32(c,8,p.z+t*p.dz)
        buffer.writef32(d,0,if p.reverse then -1 else 1)
        return
    end
    local host = {
        native={available=function() return true end,handle_valid=function(p) return p==player end,call=call},
        gameui={available=function() return true end,mission_flag=function() return mission end},
        log=function() end,
        storage={set=function(key,value)
            assert(key=="result" and checkStorage(value,0)<=1024)
            report=value
            return true
        end},
        on_tick=function(fn) tick=fn end,
        on_unload=function(fn) unload=fn end,
    }
    if staged then staged(host)
    else Geo.start(host,Game,places,"simulator",mode=="allowed" or mode=="unknown") end
    for i=1,100 do
        tick(0.25)
        if i==12 then
            if mode=="mission" or mode=="unknown" then
                assert(created==0 and report.status=="RUNNING")
                return report
            end
            assert(created==1 or mode=="no-road","pickup radius must skip probe")
            if mode=="unload" then
                unload("removed")
                assert(deleted==1 and not next(active))
                return report
            elseif mode=="switch" then
                player=2
            elseif mode=="interrupted" then
                mission=true
            end
        end
        if report.status~="RUNNING" then break end
    end
    assert(report.status~="RUNNING","simulation timed out")
    if mode=="switch" or mode=="delete-error" then
        assert(created==1 and deleted==0)
    else
        assert(created==deleted and not next(active),"probe leak")
    end
    local before = created
    tick(10)
    unload("removed")
    assert(created==before,"restarted after result")
    return report
end

local normal = simulate("normal")
assert(normal.status=="PASS" and normal.source=="simulator" and #normal.rows==4,tostring(normal.message))
local short,port,far,rural = unpack(normal.rows)
assert(short.legacyPickup==0 and short.legacyEstimate==nil and short.pickup.metric.source=="radius")
assert(short.trip.metric.value>0 and short.pickup.metric.value==0 and not short.pickup.metric.estimate)
assert(far.pickup.direct<100 and far.trip.direct>1800 and far.legacyEstimate==true)
assert(port.trip.metric.value>1.7*port.trip.direct)
assert(rural.trip.attempts[1].orientation=="reverse" and rural.trip.attempts[1].dir0.x==-1)
for _,row in normal.rows do
    assert(row.trip.source=="curve" and row.trip.estimate)
    close(row.trip.planned,row.trip.metric.value)
    for _,key in {"pickup","trip"} do
        local leg = row[key]
        local p = leg.attempts[1]
        if not p then continue end
        assert(p.deleted and p.status=="measured" and p.maxGap<0.001)
        assert(leg.metric.source=="curve48" and leg.metric.unit=="world" and leg.metric.estimate)
        close(leg.metric.value,p.sum48)
        close(p.sum12,p.sum48)
        close(p.etaRaw,leg.direct/10)
        if key=="pickup" then close(row.legacyPickup,p.sum48) end
        if row~=port or key~="trip" then close(p.sum48,leg.direct) end
        print(string.format("simulator %s %s %.2f %s %.2f %.2f %.2f",row.name,key,
            leg.direct,p.orientation,p.etaRaw,p.sum12,p.sum48))
    end
end
print("PASS catalog, zero pickup, detour, reversed endpoints, original pickup returns, ID reuse")

local missing = simulate("missing-eta")
assert(missing.status=="PASS" and type(missing.rows[1].trip.attempts[1].etaRaw)=="string")
close(missing.rows[3].legacyPickup,far.pickup.direct)
local retry = simulate("alternate")
local attempts = retry.rows[1].trip.attempts
assert(retry.status=="PASS" and #attempts==2 and attempts[1].deleted and not attempts[1].sum48)
assert(attempts[2].deleted and attempts[2].sum48==retry.rows[1].trip.metric.value)
assert(retry.rows[1].elapsed>=1.5 and retry.rows[1].elapsed<3)
print("PASS missing ETA, alternate road, new probe and cleanup")

local lost = simulate("no-road")
assert(lost.rows[1].legacyEstimate==nil)
assert(lost.status=="FAIL" and lost.failures==4 and lost.rows[1].legacyPickup==false)
assert(lost.rows[1].trip.attempts[1].status=="no-id" and lost.rows[1].elapsed==3)
local silent = simulate("silent")
assert(silent.status=="FAIL" and silent.failures==4)
for _,row in silent.rows do
    assert(row.elapsed==3 and row.legacyPickup~=false and not row.trip.metric and #row.trip.attempts==2)
    if row.name~="short" then
        assert(row.legacyEstimate and not row.pickup.metric)
        close(row.legacyPickup,row.pickup.direct)
    end
end
print("PASS pending vs rejected, timeout, straight fallback excluded from curve results")

local mixed = simulate("bad-second")
assert(mixed.status=="FAIL" and mixed.failures==1)
assert(mixed.rows[1].trip.metric and not mixed.rows[2].trip.metric and mixed.rows[2].pickup.metric)
close(mixed.rows[3].trip.metric.value,far.trip.metric.value)
assert(mixed.rows[3].trip.metric~=mixed.rows[1].trip.metric)
print("PASS good, failed and new orders have independent metrics")

for mode,reason in {empty="invalid-endpoints",collapsed="invalid-endpoints",["bad-mid"]="invalid-interior",
    nan="invalid-interior",["bad-start"]="off-target",["off-target"]="off-target"} do
    local report = simulate(mode)
    assert(report.status=="FAIL" and report.failures==4,mode)
    local row = report.rows[1]
    assert(row.trip.attempts[1].status==reason and not row.trip.metric,mode)
    if mode=="off-target" then assert(row.legacyPickup==false) end
end
local bad = table.clone(places)
bad[1] = {area=16,label=69,x=math.huge,y=1,z=1}
assert(not pcall(Geo.cases,bad))
print("PASS invalid catalog coordinates, endpoints, interior and wrong start or goal")

local blocked = simulate("mission")
assert(blocked.status=="RUNNING" and blocked.mission and not blocked.allowMission)
local allowed = simulate("allowed")
assert(allowed.status=="PASS" and allowed.mission and allowed.allowMission)
assert(simulate("unknown").status=="RUNNING")
assert(normal.mission==false and not normal.allowMission)
assert(simulate("unload").status=="RUNNING")
assert(simulate("switch").status=="FAIL")
assert(simulate("interrupted").status=="FAIL")
assert(simulate("exception").status=="FAIL")
assert(simulate("delete-error").cleanupFailed)
print("PASS mission gate, unload, stale IDs, interruption, native and deletion errors")

return function(staged)
    local report=simulate("normal",staged)
    assert(report.status=="PASS" and report.source=="VISE" and #report.rows==4)
    print("PASS staged geo")
end
