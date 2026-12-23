-- Owns both simulated paths, route history and GPS slot 3.
-- nil means pending, false means rejected. A ready route always has pickup metres.
export type Route = {
    pickup: number, pickupEstimate: boolean?,
    trip: number?, tripEstimate: boolean?, source: "curve"?,
}
local CURVE_STEPS, MAX_LENGTH, MAX_GAP = 48, 30000, 50
local SLOT = 3

local function measured(pickup, pickupEstimate, trip, tripEstimate): Route
    return {pickup=pickup, pickupEstimate=pickupEstimate, trip=trip, tripEstimate=tripEstimate,
        source=if trip then "curve" else nil}
end

return function(world, api, vehicle, dispatch)
    local call, host, optional = api.native.call, api.host, api.optional
    local position, distance, samePair = api.position, api.distance, api.samePair
    local STOP_RADIUS, NO_ENTITY = world.radius, api.noEntity
    local pickup, destination, demand
    local probes: {{id:number?,name:string,origin:any,goal:any,target:any,start:any?,onRoad:boolean,
        goalNode:boolean,status:string?,length:number?,gap:number?,badStart:boolean?,badEnd:boolean?,
        estimate:boolean?,retried:boolean?}} = {}
    local gps = false
    local searches = 0
    local missed = {}
    local offers, completed = {}, {}

    -- Record actual offers and completed trips separately. Skipping several
    -- offers cannot push the last completed ride out of its own window.
    function world.remember(finished)
        local history = if finished then completed else offers
        table.insert(history,{from=world.from,to=world.to})
        if #history>4 then table.remove(history,1) end
    end

    -- Rotate the busy districts every two game hours. Without a clock,
    -- advance once per three searches, never on a retry or a UI refresh.
    function world.demand()
        if demand then return demand end
        if not pickup or type(pickup.area)~="number" then return 1 end
        local hour = optional("CLOCK::GET_CLOCK_HOURS","->i32")
        local rain = optional("MISC::GET_RAIN_LEVEL","->f32")
        local period = math.floor((searches-1)/3)
        local score = 0
        if hour and hour>=0 and hour<24 and hour%1==0 then
            period = math.floor(hour/2)
            if (hour>=7 and hour<10) or (hour>=17 and hour<20) then score+=1 end
        end
        if (pickup.area+period)%4==0 then score+=1 end
        if rain and rain>=0.2 and rain<=1 then score+=1 end
        demand = ({1,1.5,2,3})[score+1]
        return demand
    end

    -- As in Ober, start the simulation on a road, not at a parked car.
    -- Keep the real GPS targets and arrival radii at the original kerbs.
    local function node(p, radius)
        local pos, heading = buffer.create(16), buffer.create(4)
        local best, gap = nil, math.huge
        for i=0,(if radius == 0 then 0 else 7) do
            local angle = i*math.pi/4
            local ok, found = pcall(call,"PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING","v3,buf,buf,i32->b",
                p.x+radius*math.cos(angle),p.y+radius*math.sin(angle),p.z,pos,heading,1)
            if not ok then break end
            if found then
                local q = {x=buffer.readf32(pos,0), y=buffer.readf32(pos,4), z=buffer.readf32(pos,8)}
                local d = distance(p,q)
                if d < gap and d <= radius+26 and math.abs(q.z-p.z) < 12 and (radius==0 or d >= 10) then
                    best, gap = q, d
                end
            end
        end
        return best
    end

    local function deleteProbe(p)
        if p.id then
            pcall(call,"PATH::_SIMULATED_ROUTE_DELETE","i32->",p.id)
            p.id = nil
        end
    end

    local function start(p, origin)
        deleteProbe(p)
        p.start = origin
        local b = p.target
        local id = call("PATH::_SIMULATED_ROUTE_CREATE", "v3,v3->i32", origin.x,origin.y,origin.z,b.x,b.y,b.z)
        if type(id) == "number" and id ~= -1 then p.id = id end
        p.status = if p.id then "loading" else "no-id"
    end

    local function probe(name, a, b, nearA, nearB)
        local p = {name=name, origin=a, goal=b, target=nearB or b, onRoad=nearA~=nil, goalNode=nearB~=nil}
        table.insert(probes,p)
        if name == "pickup" and distance(a,b) <= STOP_RADIUS then
            p.length = 0
            return
        end
        start(p,nearA or a)
    end

    local function failedPair()
        for _,p in probes do
            if p.length then continue end
            -- A bad start on the pickup leg is the car, not a catalog kerb.
            if p.badStart and p.name=="destination" then missed[p.origin] = true end
            if p.badEnd then missed[p.goal] = true end
        end
        return {from=world.from,to=world.to,avoid=missed}
    end

    local function selectKerbs(here, rejected)
        local far = world.experimental and not rejected and math.random(1,10)==1
        local fromPoint,toPoint = dispatch(here,offers,completed,rejected,far)
        -- Only relax history when even the wider search found no pair.
        if not fromPoint and #completed>0 then
            fromPoint,toPoint = dispatch(here,offers,{},rejected,far)
        end
        if not fromPoint and #offers>0 then
            fromPoint,toPoint = dispatch(here,{},{},rejected,far)
        end
        if not fromPoint or not toPoint then return false end
        if rejected and (samePair(rejected,fromPoint.label,toPoint.label)
            or missed[fromPoint] or missed[toPoint]
            or (world.experimental and distance(fromPoint,toPoint)>1800)) then return false end
        world.clearRoutes()
        pickup,destination = fromPoint,toPoint
        demand = nil
        if not rejected then searches+=1 end
        world.from,world.to = pickup.label,destination.label
        return true
    end

    function world.plan(here)
        if here then table.clear(missed) end
        local rejected = if here==nil then failedPair() else nil
        here = here or position(vehicle.handle())
        if not selectKerbs(here,rejected) then return false end
        local first = node(here,0) or node(here,40)
        local from,to = node(pickup,0),node(destination,0)
        probe("pickup",here,pickup,first,from)
        probe("destination",pickup,destination,from,to)
        return true
    end

    local function longTrip()
        return world.experimental and distance(pickup,destination)>1800
    end

    -- Simulation can be empty in a parked cab even when GPS works.
    -- Prefer a fresh pair over any path known to end at the wrong kerb.
    function world.fallbackPickup()
        local here = position(vehicle.handle())
        local meters, estimate = probes[1].length, probes[1].estimate
        local trip = probes[2].length
        local rejected = failedPair()
        local distant = longTrip()
        if missed[pickup] or missed[destination] or distant then
            if selectKerbs(here,rejected) then
                meters,trip = nil,nil
            elseif distant then
                world.clearRoutes()
                return false
            end
        end
        world.clearRoutes()
        if not meters then
            host.log("[Yandaxi] catalog estimate "..world.from.."->"..world.to)
            meters,estimate = distance(here,pickup),true
        end
        return measured(meters,estimate,trip,if trip then true else nil)
    end

    local pos,dir = buffer.create(16),buffer.create(16)
    local function point(id, t)
        -- All-ones float bits are NaN. Reject even a partially written vector.
        buffer.fill(pos,0,255)
        local ok = pcall(call,"PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION", "i32,f32,buf,buf->", id,t,pos,dir)
        if not ok then return nil end
        local x,y,z = buffer.readf32(pos,0),buffer.readf32(pos,4),buffer.readf32(pos,8)
        if (x~=0 or y~=0) and math.abs(x)+math.abs(y)+math.abs(z)<math.huge then
            return {x=x,y=y,z=z}
        end
        return nil
    end

    local function curve(id,a,b,offset)
        local length,largest = 0,0
        for i=1,CURVE_STEPS do
            local q = if i==CURVE_STEPS then b else point(id,i/CURVE_STEPS)
            if not q then return nil end
            local step = distance(a,q)
            largest = math.max(largest,step)
            length += step
            if length+offset>MAX_LENGTH then return nil end
            a = q
        end
        -- Reject isolated jumps even on routes whose total is below the cap.
        -- Allow short curves some slack for unevenly spaced samples.
        if largest>math.max(100,4*length/CURVE_STEPS) then return nil end
        return length+offset
    end

    local function deviation(endpoint,nodePoint,kerb)
        return math.max(distance(endpoint,nodePoint),distance(endpoint,kerb))
    end

    local function measure(p)
        if not p.id or not call("PATH::SIMULATED_ROUTE_IS_LOADED","i32->b",p.id) then return end
        local a,b = point(p.id,0),point(p.id,1)
        if not a or not b or distance(a,b)<0.1 then
            p.status = "empty"
            return
        end
        local startA,startB = deviation(a,p.start,p.origin),deviation(b,p.start,p.origin)
        local endA,endB = deviation(a,p.target,p.goal),deviation(b,p.target,p.goal)
        local forward,reverse = math.max(startA,endB),math.max(startB,endA)
        local gap = math.min(forward,reverse)
        if gap > MAX_GAP or forward==reverse then
            p.status = "off-target"
            p.gap = gap
            p.badStart = math.min(startA,startB)>MAX_GAP
            p.badEnd = math.min(endA,endB)>MAX_GAP
            return
        end
        p.gap,p.badStart,p.badEnd = nil,nil,nil
        -- Sample in native order. Connect each kerb to the actual curve end
        -- exactly once, including when the planner returned a reversed path.
        local first,last = a,b
        if reverse<forward then first,last = b,a end
        local offset = distance(p.origin,first)+distance(last,p.goal)
        p.length = curve(p.id,a,b,offset)
        if p.length then p.estimate = true else p.status = "incomplete" end
        deleteProbe(p)
    end

    function world.roads(elapsed)
        local pending, rejected = false,false
        for _, p in probes do
            if not p.length then
                measure(p)
                if not p.length and not p.retried and elapsed >= 1.5 and elapsed < 3 then
                    p.retried = true
                    local alt = node(p.origin,40)
                    if alt and distance(alt,p.start)>8 then
                        host.log("[Yandaxi] "..p.name.." "..p.status.." -> alternate road")
                        p.onRoad = true
                        start(p,alt)
                    end
                end
                if not p.length and elapsed >= 3 then
                    -- A silent planner is not a GPS failure. Only use the
                    -- selected kerbs with independent road evidence.
                    local fallback = not p.gap and p.onRoad and p.goalNode and not longTrip()
                    host.log(string.format("[Yandaxi] %s %s originNode=%s goalNode=%s gap=%.0f %s",
                        p.name,p.status,tostring(p.onRoad),tostring(p.goalNode),p.gap or -1,
                        if not fallback then "rejected" elseif p.name=="pickup" then "estimate" else "unknown"))
                    if not fallback then
                        rejected = true
                    elseif p.name=="pickup" then
                        p.length = distance(p.origin,p.goal)
                        p.estimate = true
                    end
                elseif not p.length then
                    pending = true
                end
            end
        end
        if rejected then return false end
        if pending then return nil end
        local meters, estimate = assert(probes[1].length), probes[1].estimate
        local trip,tripEstimate = probes[2].length,probes[2].estimate
        host.log("[Yandaxi] route "..world.from.."->"..world.to.." pickup="..
            tostring(math.round(meters)).."m trip="..(if trip then "~"..math.round(trip).."m" else "unknown"))
        world.clearRoutes()
        return measured(meters,estimate,trip,tripEstimate)
    end

    function world.clearRoutes()
        for _, p in probes do
            deleteProbe(p)
        end
        table.clear(probes)
        if gps then
            pcall(call, "PATH::_STOP_ROUTE_IN_GPS_SLOT", "i32->", SLOT)
            gps = false
        end
    end

    function world.route(toDestination)
        world.clearRoutes()
        local p = if toDestination then destination else pickup
        gps = call("VISE::_START_GPS_ROUTE", "i32,u32,u32,v3,h->i32", SLOT,0x0490DEB3,0,p.x,p.y,p.z,NO_ENTITY) == 1
        if not gps then host.log("[Yandaxi] GPS start failed: "..(if toDestination then "destination" else "pickup")) end
        return gps
    end

    function world.range(toDestination)
        return distance(position(vehicle.handle()), if toDestination then destination else pickup)
    end

    local function release(stale)
        pickup, destination, demand = nil,nil,nil
        if stale then
            -- Handles might have been recycled in the new world. GPS 3 remains ours.
            table.clear(probes)
            searches = 0
        end
        world.clearRoutes()
    end
    return {pickup=function() return pickup end, release=release}
end
