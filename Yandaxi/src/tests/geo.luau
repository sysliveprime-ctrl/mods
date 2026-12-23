-- GEO-01. Only staged in a disposable VISE copy. Run the actual planner,
-- without preparing a ride, accessing a balance, moving a player or setting GPS.
local Geo = {}

local function finite(n)
    return type(n)=="number" and math.abs(n)<math.huge
end

local function valid(p)
    return p and finite(p.x) and finite(p.y) and finite(p.z) and (p.x~=0 or p.y~=0)
end

local function distance(a,b)
    return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2+(a.z-b.z)^2)
end

function Geo.cases(places)
    -- Names repeat. Pin each kerb by area and label, fail on catalog drift.
    local function find(area,label)
        local found
        for _,p in places do
            if p.area==area and p.label==label then
                assert(not found and valid(p),"ambiguous or invalid kerb")
                found = p
            end
        end
        return assert(found,"missing kerb")
    end
    local burger,shiloh,hq = find(47,45),find(47,242),find(24,246)
    return {
        {name="short",here=burger,pickup=burger,trip=shiloh},
        {name="port",here=find(24,175),pickup=hq,trip=find(25,212)},
        {name="far",here=shiloh,pickup=burger,trip=hq},
        {name="airfield",here=find(16,159),pickup=find(16,69),trip=find(43,300)},
    }
end

local function vector(b)
    return {x=buffer.readf32(b,0),y=buffer.readf32(b,4),z=buffer.readf32(b,8)}
end

local function sample(call,id,p)
    local function point(t)
        local pos,dir = buffer.create(16),buffer.create(16)
        call("PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION","i32,f32,buf,buf->",id,t,pos,dir)
        local v,d = vector(pos),vector(dir)
        -- Direction buffer contents are diagnostic only. Never serialize NaN.
        return if valid(v) then v else nil, if finite(d.x) and finite(d.y) and finite(d.z) then d else nil
    end
    local eta = call("PATH::SIMULATED_ROUTE_GET_ETA","i32->f32",id)
    p.etaRaw = if finite(eta) then eta else tostring(eta)
    local a,b
    a,p.dir0 = point(0)
    b,p.dir1 = point(1)
    p.first,p.last = a,b
    if not a or not b or distance(a,b)<0.1 then return "invalid-endpoints" end

    -- Both ends must match the actual CREATE arguments, even for reversed curves.
    local forward = math.max(distance(a,p.start),distance(b,p.target))
    local reverse = math.max(distance(b,p.start),distance(a,p.target))
    p.orientation = if forward<reverse then "forward" elseif reverse<forward then "reverse" else "ambiguous"
    p.maxGap = math.min(forward,reverse)
    local prev,coarse = a,a
    local sum48,sum12 = 0,0
    for i=1,48 do
        local q = if i==48 then b else point(i/48)
        if not q then
            p.badIndex = i
            return "invalid-interior"
        end
        sum48 += distance(prev,q)
        prev = q
        if i%4==0 then
            sum12 += distance(coarse,q)
            coarse = q
        end
    end
    p.sum12,p.sum48 = sum12,sum48
    if p.maxGap>50 or forward==reverse then return "off-target" end
    -- Snapshot scalar data while the probe still exists. Do not retain its ID.
    p.metric = {value=sum48,unit="world",source="curve48",estimate=true}
    return "measured"
end

local create = "PATH::_SIMULATED_ROUTE_CREATE"
local loaded = "PATH::SIMULATED_ROUTE_IS_LOADED"
local delete = "PATH::_SIMULATED_ROUTE_DELETE"
local allowed = {
    [create]=true,[loaded]=true,[delete]=true,
    ["PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING"]=true,
    ["PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION"]=true,
    ["PATH::SIMULATED_ROUTE_GET_ETA"]=true,
}

-- Observe each handle once, while loaded and before Game can delete it.
-- Replacements have the same target but a fresh record, even on ID reuse.
local function planner(Game,call,c,row)
    local active = {}
    local function observe(name,sig,...)
        assert(allowed[name],"unexpected planner native "..name)
        if name==create then
            local x,y,z,u,v,w = ...
            local start,target = {x=x,y=y,z=z},{x=u,y=v,z=w}
            assert(valid(start) and valid(target),"invalid road node")
            local leg = if distance(target,c.pickup)<distance(target,c.trip) then row.pickup else row.trip
            local p = {start=start,target=target,status="loading"}
            table.insert(leg.attempts,p)
            local id = call(name,sig,...)
            if type(id)=="number" and id~=-1 then
                assert(not active[id],"duplicate route id")
                active[id] = p
            else
                p.status = "no-id"
            end
            return id
        end
        local id = ...
        if name==delete then
            local p = assert(active[id],"unknown route")
            call(name,sig,...)
            if p.status=="loading" then p.status = "unloaded" end
            p.deleted = true
            active[id] = nil
            return
        end
        local result = call(name,sig,...)
        if name==loaded and result then
            local p = assert(active[id],"unknown route")
            if p.status=="loading" then p.status = sample(call,id,p) end
        end
        return result
    end
    local world = Game.new({native={call=observe},log=function(line)
        table.insert(row.log,line)
    end},function() return c.pickup,c.trip end)
    local function cleanup(stale)
        if stale then
            world.forget()
        else
            world.clearRoutes()
            -- Game suppresses native deletion errors. Do not mask a leak.
            assert(next(active)==nil,"route deletion failed")
        end
    end
    return world,cleanup
end

local function metric(leg)
    local p = leg.attempts[#leg.attempts]
    return p and p.metric
end

function Geo.start(host,Game,places,source,allowMission)
    local cases = Geo.cases(places)
    local native,call = host.native,host.native.call
    local result = {status="RUNNING",source=source,allowMission=allowMission==true,rows={},failures=0}
    local stable,elapsed = 0,0
    local player,world,cleanup,row
    local function save()
        assert(host.storage.set("result",result),"cannot store GEO report")
    end
    local function step(dt)
        local ready = native.available()
        local ped = ready and call("PLAYER::PLAYER_PED_ID","->h")
        if not ready or not native.handle_valid(ped)
            or call("DLC::GET_IS_LOADING_SCREEN_ACTIVE","->b")~=false
            or call("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")~=false
            or (player and player~=ped) then
            stable = 0
            if cleanup then
                cleanup(true)
                cleanup = nil
            end
            assert(not player,"world changed, route IDs discarded")
            return
        end
        local mission = if host.gameui.available() then host.gameui.mission_flag() else nil
        if not player and result.mission~=mission then
            stable = 0
            result.mission = mission
            save()
        end
        if (mission~=false and not (mission==true and result.allowMission))
            or (player and mission~=result.mission)
            or call("MISC::_GET_PAUSE_STATE_FLAGS","->b")~=false
            or not call("CAMERA::IS_SCREEN_FADED_IN","->b")
            or not call("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b") then
            stable = 0
            assert(not player,"measurement interrupted")
            return
        end
        stable += dt
        if stable<3 then return end
        player = ped
        if not world then
            local c = cases[#result.rows+1]
            row = {name=c.name,here=c.here,from=c.pickup,to=c.trip,log={},
                pickup={direct=distance(c.here,c.pickup),attempts={}},
                trip={direct=distance(c.pickup,c.trip),attempts={}}}
            table.insert(result.rows,row)
            world,cleanup = planner(Game,call,c,row)
            assert(world.plan(c.here),"plan rejected")
            elapsed = 0
            return
        end
        elapsed += dt
        local route = world.roads(elapsed)
        local pickup = route and route.pickup
        if pickup==nil then
            assert(elapsed<5,"planner timeout")
            return
        end
        row.elapsed,row.legacyPickup = elapsed,pickup
        if route then
            row.legacyEstimate = route.pickupEstimate
            row.trip.planned,row.trip.estimate,row.trip.source = route.trip,route.tripEstimate,route.source
        end
        local inRadius = row.pickup.direct<=world.radius
        cleanup(false)
        world,cleanup = nil,nil
        if pickup~=false then
            row.pickup.metric = if inRadius and pickup==0 and #row.pickup.attempts==0
                then {value=0,unit="world",source="radius",estimate=false} else metric(row.pickup)
            row.trip.metric = metric(row.trip)
            if row.trip.metric and (not row.trip.planned or row.trip.source~="curve" or not row.trip.estimate
                or row.trip.planned<row.trip.metric.value-0.01) then
                row.trip.mismatch = true
                row.trip.metric = nil
            end
        end
        if not row.pickup.metric or not row.trip.metric then result.failures += 1 end
        if #result.rows==#cases then result.status = if result.failures==0 then "PASS" else "FAIL" end
        save()
    end
    save()
    host.on_tick(function(dt)
        if result.status~="RUNNING" then return end
        local ok,err = pcall(step,dt)
        if not ok then
            if cleanup then
                local cleared = pcall(cleanup,false)
                if not cleared then result.cleanupFailed = true end
                cleanup = nil
            end
            result.status,result.message = "FAIL",tostring(err)
            host.log("[GEO-01] "..result.message)
            save()
        end
    end)
    host.on_unload(function(reason)
        if cleanup then cleanup(reason=="shutdown") end
    end)
end

return Geo
