-- Owns one spawn request, the confirmed passenger, and the walk to the cab.
-- A replacement releases one attempt. A stale save must never touch old ped handles.
type Point = {x:number, y:number, z:number}
type Stage = {
    distant:boolean, early:boolean?, collision:number, seated:boolean?, departing:boolean?, screenChecked:boolean?,
    offset:number, replacing:boolean, retry:number, reported:{[string]:boolean},
    model:string?, requested:number?, loaded:boolean?, outfit:string?, dressed:string?,
    outfitId:number?, probeErrors:number?,
    hint:Point?, wait:Point?, opposite:boolean?, point:Point?, target:Point?, car:Point?,
    path:number?, pathSeat:number?, blockedDoor:number?, since:number?, toCab:boolean?,
    blip:number?, marked:boolean?, doorTarget:Point?, doorRetry:number?, approaching:boolean?,
    doorRoute:{Point}?, recheckAfter:number?,
    walking:boolean?, activity:("idle" | "face" | "walk")?, reason:string?, logged:boolean?,
}

return function(world, api, vehicle, routes, models)
    local optional = api.optional
    local native, host = api.native, api.host
    local call: (...any) -> ...any = native.call
    local exists, position, distance = api.exists, api.position, api.distance
    local NO_ENTITY, STOP_RADIUS = api.noEntity, world.radius
    local occupantAt, free = vehicle.occupantAt, vehicle.free
    local sideOf, choose, door = vehicle.sideOf, vehicle.choose, vehicle.door
    local fare, pendingSpawn, pickup
    local stage: Stage?
    local seenWalkers = {}

    function world.takenByOther(seat)
        local ped = occupantAt(seat)
        return ped~=nil and ped~=fare
    end

    -- Ober speech contexts. Try a related line when this voice lacks one.
    local lines = {
        -- VISE ambient speech: generic greet and friendly greet for voices
        -- that reject both original passenger contexts.
        hello={0xDA68DAB1,0x01C388B2,0x9C023ECA,0x9123729A},
        bye={0x697B520F,0x6BAB3DDF},
        curt={0x3844C3A7,0x697B520F},
        grumble={0x26EE6CFC,0xE49E566B,0xD24FF087},
        -- Use only existing ambient contexts. A voice may lack any of these.
        impact={0xE49E566B,0x26EE6CFC},
        brake={0xE49E566B,0x26EE6CFC},
        waiting={0xD24FF087},
        protest={0x26EE6CFC,0xE49E566B},
        thanks={0x697B520F},
        goodbye={0x9AE2B3FC},
    }
    function world.say(line)
        if line~="hello" then
            local playing = optional("AUDIO::_GET_PLAYING_SPEECH_CONTEXT","h->u32",fare)
            if playing and playing~=0 then return false end
        end
        local b = buffer.create(0x80)
        buffer.writeu32(b,0x18,0xFFFFFFFF)
        buffer.writeu32(b,0x1C,0xA7D938A5)
        buffer.writeu32(b,0x24,4)
        for _,offset in {0x28,0x3C,0x40} do buffer.writeu32(b,offset,2) end
        for offset=0x44,0x46 do buffer.writeu8(b,offset,1) end
        for _,context in lines[line] do
            buffer.writeu32(b,0x10,context)
            if call("AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE","h,sbuf->b",fare,b)==true then return true end
        end
        return false
    end

    -- Project on the game thread. The HUD receives only normalized points.
    local bx,by = buffer.create(8),buffer.create(8)
    local function project(x,y,z)
        if call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD","v3,buf,buf->b",x,y,z,bx,by)==true then
            local sx,sy = buffer.readf32(bx,0),buffer.readf32(by,0)
            if sx>=0 and sx<=1 and sy>=0 and sy<=1 then return {x=sx,y=sy} end
        end
        return false
    end

    -- VISE 0.9 world_nav entity style. This creates a separate blip, never a GPS route.
    local function markPassenger()
        stage.marked=true
        if not native.resolve("MAP::REMOVE_BLIP") then return end
        local id=optional("MAP::BLIP_ADD_FOR_ENTITY","u32,h,u32,i32,v3,b->i32",
            0x85C4987B,fare,0,0,0,0,0,false)
        if id and id~=0 and id%1==0 and id>=-2147483648 and id<=2147483647 then stage.blip=id end
    end

    function world.passengerDistance()
        return distance(position(fare),position(vehicle.handle()))
    end

    function world.passengerMarker()
        if not fare or not stage or not stage.marked then return nil end
        local p=position(fare)
        local shown,pin=pcall(project,p.x,p.y,p.z+2.2)
        if shown and pin then return pin end
        -- Camera yaw is in radians. Fall back to the cab's heading on older hosts.
        local cab=vehicle.handle()
        local c=position(cab)
        local ok,_,_,yaw=pcall(call,"CAMERA::GET_GAMEPLAY_CAM_ROT","i32->v3",2)
        local fx,fy
        if ok and type(yaw)=="number" and math.abs(yaw)<math.huge then
            fx,fy=-math.sin(yaw),math.cos(yaw)
        else
            fx,fy=call("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",cab)
        end
        local x,y=p.x-c.x,p.y-c.y
        local dx,dy=x*fy-y*fx,-x*fx-y*fy
        local length=math.sqrt(dx*dx+dy*dy)
        if not (length>0 and length<math.huge) then return nil end
        local scale=0.44/math.max(math.abs(dx),math.abs(dy))
        return {x=0.5+dx*scale,y=0.5+dy*scale,edge=true,dx=dx/length,dy=dy/length}
    end

    local function safePoint(p, sidewalk)
        local b = buffer.create(16)
        -- The boolean also enforces a sidewalk on 1.0.2.1, even with flag 12.
        -- Keep the outdoor and dry-ground flags even on roads without sidewalks.
        if call("PATH::GET_SAFE_COORD_FOR_PED", "v3,b,buf,i32->b", p.x,p.y,p.z,sidewalk,b,if sidewalk then 13 else 12) ~= true then return false end
        local q = {x=buffer.readf32(b,0), y=buffer.readf32(b,4), z=buffer.readf32(b,8)}
        if call("PATH::IS_POINT_ON_ROAD", "v3->b", q.x,q.y,q.z) == false then return q end
        return false
    end

    -- Keep cosmetic choices out of the dispatch, cast and payment RNG.
    local manner, approachSpeed = 0, nil
    local function nextManner()
        manner=optional("MISC::GET_GAME_TIMER","->i32") or (manner+1)
        return manner
    end
    local function pace()
        local rain = optional("MISC::GET_RAIN_LEVEL","->f32")
        if not rain or not (rain>=0 and rain<=1) then return 1 end
        local roll = math.floor(nextManner()/3)%10
        if roll < (if rain>=0.2 then 7 else 2) then return 1.45 end
        return if roll<8 then 1.15 else 1
    end

    local function walk(p, purpose)
        -- Only the walk to the door varies. Keep its speed through a reroute.
        if not purpose and not approachSpeed then approachSpeed=pace() end
        local b = buffer.create(0x80)
        buffer.writef32(b,0x08,p.x)
        buffer.writef32(b,0x0C,p.y)
        buffer.writef32(b,0x10,p.z)
        buffer.writef32(b,0x18,if purpose then 1 else approachSpeed)
        buffer.writei32(b,0x20,if purpose=="depart" then 6000 else 15000)
        buffer.writef32(b,0x24,0.6)
        buffer.writef32(b,0x2C,40000)
        buffer.writef32(b,0x58,40000)
        if purpose~="depart" then call("TASK::CLEAR_PED_TASKS", "h,b->", fare,false) end
        call("TASK::TASK_FOLLOW_NAV_MESH_TO_COORD", "h,sbuf->", fare,b)
    end

    -- Numeric keys are the zero-based IDs from yandaxi_places. Ordinary
    -- stores, gas stations and residences inherit the surrounding district.
    local function byId(groups)
        local result = {}
        for style,ids in groups do
            for _,id in ids do result[id]=style end
        end
        return result
    end
    local district = byId({
        office={1,19,24,28,58}, street={10,11,20,31,41,42},
        tourist={5,13,15,55,57}, beach={3,33,54,63,64},
        rural={6,8,9,12,16,21,22,23,26,36,39,40,45,60,61,67},
        industrial={4,37,38,48,50}, port={25,49}, airport={18,43},
        luxury={17,30,46,51,62}, sport={56,59}, ["local"]={7,14,47,53},
    })
    local venue = byId({
        office={10,11,15,18,21,22,50,56,70,78,88,91,92,99,104,110,117,133,145,152,153,
            161,164,201,208,240,246,261,262,283},
        sport={8,14,83,146,218,247,281,298},
        street={34,42,73,75,77,81,113,157,162,166,172,200,214,222,250,266,273,299,310},
        beach={2,36,39,64,123,170,173,230,244,245,296,307},
        tourist={6,12,24,29,32,37,80,129,150,168,195,210,224,253,258,267,279,285,302},
        club={31,67,126,136,163,179,180,189,234,268},
        luxury={57,96,109,130,140,167,178,192,204,223,311},
        rural={41,44,53,106,125,128,131,229,271,294},
        industrial={3,4,13,30,38,43,61,69,71,72,85,95,108,111,112,115,122,134,138,143,
            144,148,149,158,159,185,188,191,226,231,233,235,238,248,255,256,257,290,291,297,301,304},
        airport={135,276,277,300}, port={48,66,74,118,212,232,269}, ["local"]={241},
    })
    -- Secondary looks for daytime (06-19) and nightlife. With no clock
    -- keep the base mix. General draws also include every civilian family.
    local secondary = {
        office={"luxury","local"}, street={"local","club"}, beach={"sport","club"},
        tourist={"beach","club"}, sport={"local","street"}, luxury={"office","club"},
        port={"industrial","local"}, airport={"tourist","office"}, club={"street","luxury"},
        rural={"local","street"}, industrial={"local","street"}, ["local"]={"office","club"},
    }
    local outfits = {}
    for _,entry in models do
        if entry.outfit and not table.find(outfits,entry.outfit) then table.insert(outfits,entry.outfit) end
    end

    -- Private Park-Miller stream. Mix the host's steady clock with the
    -- game timer, which is also available on older hosts.
    local function readTime(fn)
        if type(fn)~="function" then return 0 end
        local ok,value=pcall(fn)
        return if ok and type(value)=="number" and value>=0 and value<1e12 then value else 0
    end
    local seed
    local function draw(n)
        if not seed then
            local timer:number?=optional("MISC::GET_GAME_TIMER","->i32")
            local time=if type(host.time)=="table" then host.time else {}
            if not timer or timer%1~=0 or timer< -2147483648 or timer>2147483647 then
                timer=math.floor(readTime(time.now))
            end
            local micros=math.floor(readTime(time.clock)*1e6)
            seed=(timer+micros)%2147483646+1
            seed=seed*48271%2147483647
        end
        seed=seed*48271%2147483647
        return seed%n+1
    end

    local function shuffle(list)
        for i=#list,2,-1 do
            local j=draw(i)
            list[i],list[j]=list[j],list[i]
        end
        return list
    end

    local cast, castOrder, choice, style, backupStart
    local recentCast, confirmed = {}, {}
    local function startCast()
        local roll=draw(100)
        style=if roll<=60 then venue[pickup.label] else nil
        if not style and roll<=90 then style=district[pickup.area] end
        local hour=optional("CLOCK::GET_CLOCK_HOURS","->i32")
        if style and hour and hour%1==0 and hour>=0 and hour<24 and draw(4)==1 then
            style=secondary[style][if hour>=6 and hour<20 then 1 else 2]
        end

        local last, pool, matches = {}, {}, {}
        for _,index in recentCast do last[index]=true end
        for index,entry in models do
            if last[index] then continue end
            table.insert(pool,index)
            if entry.style==style then table.insert(matches,index) end
        end
        local candidates=if #matches>0 then matches else pool
        local first=candidates[draw(#candidates)]
        local outfit=models[first].outfit or outfits[draw(#outfits)]
        castOrder,choice,backupStart={{index=first,outfit=outfit}},0,nil
    end

    -- Build the rest only after a refusal, timeout or replacement.
    local function extendCast(tryAlternatives)
        local first=castOrder[1]
        local function append(index,outfit)
            table.insert(castOrder,{index=index,outfit=outfit})
        end
        if tryAlternatives and not models[first.index].outfit then
            local saved=confirmed[first.index]
            if saved and saved~=first.outfit then append(first.index,saved) end
            for _,outfit in shuffle(table.clone(outfits)) do
                if outfit~=first.outfit and outfit~=saved then append(first.index,outfit) end
            end
        end
        backupStart=#castOrder+1
        local fallbackStyle=({beach="tourist",airport="tourist",port="industrial"})[style] or style
        local last, cached, backup, other = {}, {}, {}, {}
        for i,index in recentCast do last[index]=i end
        for index,entry in models do
            if last[index] or index==first.index then continue end
            if entry.outfit then
                table.insert(if entry.style==fallbackStyle then backup else other,index)
            elseif confirmed[index] and entry.style==style then
                table.insert(cached,index)
            end
        end
        -- At most one proven contextual pair ahead of the legacy pool.
        if #cached>0 then
            local index=cached[draw(#cached)]
            append(index,confirmed[index])
        end
        for _,list in {shuffle(backup),shuffle(other)} do
            for _,index in list do append(index,models[index].outfit) end
        end
        for i,index in recentCast do
            if last[index]==i then append(index,models[index].outfit or confirmed[index]) end
        end
    end

    local function unload()
        if stage and stage.loaded then
            pcall(call,"STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",stage.model)
            stage.loaded = false
        end
    end

    local function releaseLook()
        if stage and stage.outfit then
            pcall(call,"MISC::_RELEASE_OUTFIT_REQUEST","h->",stage.outfit)
            stage.outfit=nil
        end
    end

    local function clearPath()
        if stage and stage.path then
            pcall(call,"PATH::_NAVMESH_CLEAR_REQUESTED_PATH","i32->b",stage.path)
            stage.path = nil
        end
    end

    function world.endApproach()
        if not stage then return end
        clearPath()
        stage.doorRoute=nil
        local id=stage.blip
        stage.blip,stage.marked=nil,nil
        if id then
            -- REMOVE_BLIP takes an int32 pointer. Never re-use a possibly freed id.
            local b=buffer.create(4)
            buffer.writei32(b,0,id)
            local ok=pcall(call,"MAP::REMOVE_BLIP","buf->",b)
            if not ok or buffer.readi32(b,0)~=0 then
                host.log("[Yandaxi] passenger blip removal not confirmed")
            end
        end
    end

    local function nextModel(now)
        unload()
        releaseLook()
        -- Nearby acceptance also polls at zero. Never issue two batches
        -- at the same timestamp, even if creation failed immediately.
        if stage.requested==now then return end
        stage.requested=now
        for _=1,4 do
            if choice==1 and not backupStart then extendCast(not castOrder[1].accepted) end
            local pair=castOrder[choice+1]
            if not pair then return end
            cast=pair.index
            local model=models[cast].model
            stage.model=model
            local ok,h=pcall(call,"VISE::_REQUEST_MODEL_OUTFIT","u64,u32->h",model,pair.outfit)
            if not ok then
                -- Exceptions are transient. Keep this pair for the next poll.
                stage.probeErrors=(stage.probeErrors or 0)+1
                if stage.probeErrors>=3 then
                    -- A persistently faulting face must not block every replacement.
                    if not backupStart then extendCast(false) end
                    choice=math.max(choice+1,backupStart-1)
                end
                return
            end
            stage.probeErrors=nil
            choice+=1
            if h and h~=NO_ENTITY and native.handle_valid(h) then
                pair.accepted=true
                stage.outfit,stage.outfitId,stage.reason=h,pair.outfit,nil
                stage.loaded=pcall(call,"STREAMING::REQUEST_MODEL","u64->",model)
                -- A timeout or replacement must move on to another face.
                if backupStart and choice<backupStart then choice=backupStart-1 end
                return
            end
        end
    end

    local function status(reason)
        if stage.reason~=reason then
            stage.reason=reason
            if not stage.reported[reason] then
                stage.reported[reason]=true
                host.log("[Yandaxi] pickup "..world.from.." waiting: "..reason)
            end
        end
        return nil
    end

    local function concealed(q)
        return call("CAMERA::IS_SPHERE_VISIBLE","v3,f32->b",q.x,q.y,q.z+0.9,1.6)==false
    end

    local function pavement(p,strict)
        local q = safePoint(p,strict)
        if q and distance(q,p)<=5 and math.abs(q.z-pickup.z)<=1.5 then return q end
        return nil
    end

    -- First try the entrance side, then both directions along the kerb.
    -- If the entire frontage is in shot, check the opposite pavement too.
    local offsets = {0,6,-6,11,-11,16,-16,21,-21}
    local function location(car,early)
        local hint = stage.hint
        local dx,dy = (hint.x-pickup.x)/3.5,(hint.y-pickup.y)/3.5
        local reason = "no outdoor ground"
        for pass=1,if early then 1 else 2 do
            for i=1,#offsets do
                local index = (stage.offset+i-2)%#offsets+1
                local t = offsets[index]
                local side = if stage.opposite then -6 else 3.5
                local q = pavement({x=pickup.x+dx*side-dy*t,y=pickup.y+dy*side+dx*t,z=hint.z},pass==1)
                if q and distance(q,pickup)<=24 and distance(q,car)>=4 then
                    if concealed(q) then
                        stage.offset = index%#offsets+1
                        return q
                    end
                    reason="camera"
                end
            end
        end
        stage.opposite=not stage.opposite
        return status(reason)
    end

    -- The solver can omit the origin, including a one-point direct walk.
    -- Count the omitted leg in full instead of rejecting its first waypoint.
    local function reachable(id,a,b,doorRoute: {Point}?)
        if not call("PATH::_NAVMESH_REQUESTED_PATH_WAYPOINTS_FOUND","i32->b",id) then return status("no footpath") end
        local n = call("PATH::_NAVMESH_REQUESTED_PATH_NUM_WAYPOINTS","i32->i32",id)
        if n<1 or n>64 then return status("invalid waypoint count") end
        local last,length = a,0
        for i=0,n-1 do
            local x,y,z = call("PATH::_NAVMESH_REQUESTED_PATH_WAYPOINT_BY_INDEX","i32,i32->v3",id,i)
            local p = {x=x,y=y,z=z}
            if math.abs(z-(if doorRoute then b.z else pickup.z))>2 then return status("different level") end
            if doorRoute then table.insert(doorRoute,p) end
            length += distance(last,p)
            last = p
        end
        local tolerance=if doorRoute then 1 else 3
        if not (math.abs(last.z-b.z)<=1.5 and distance(last,b)<=tolerance and length+distance(last,b)<=distance(a,b)+9) then
            return status("walk detour or endpoint")
        end
        return true
    end

    -- Early termination needs a nearby dry, off-road place on the exit side.
    -- Normal destination stops continue to use the catalog's validated kerb.
    function world.earlyKerb(seat)
        if seat==nil or not world.stopped() then return false end
        local p = door(seat,position(fare))
        local q = safePoint(p,true) or safePoint(p,false)
        if not q or distance(q,p)>3.5 or math.abs(q.z-p.z)>1.25 then return false end
        local c = position(vehicle.handle())
        if sideOf(q)==sideOf(p) then return c end
        return false
    end

    function world.atKerb(point)
        return world.stopped() and distance(position(vehicle.handle()),point)<=2
    end

    -- A request for collision doesn't move the streaming focus or pin a region.
    -- Outside the original radius wait for a loaded mesh and a verified path.
    local EARLY_RADIUS = 280
    local function meshReady(p,radius)
        local ok,ready = pcall(call,"PATH::IS_NAVMESH_LOADED_IN_AREA","v3,v3->b",
            p.x-radius,p.y-radius,p.z-3,p.x+radius,p.y+radius,p.z+3)
        return ok and ready==true
    end

    local function plan(player,range,now)
        local early = range>150
        if range>(if stage.distant then EARLY_RADIUS else 200) then
            clearPath()
            return status("approaching")
        end
        -- Don't carry a distant probe's backoff or failed pavement hint into
        -- the original pickup window when the driver closes the gap quickly.
        if stage.early~=nil and stage.early~=early then
            clearPath()
            stage.hint,stage.retry,stage.opposite=nil,0,false
            if stage.distant then stage.offset=1 end
        end
        stage.early=early
        if now<stage.retry then return nil end
        if early and stage.distant and now>=stage.collision then
            stage.collision=now+1
            pcall(call,"STREAMING::REQUEST_COLLISION_AT_COORD","v3->",pickup.x,pickup.y,pickup.z)
        end
        local loaded = not early or (stage.distant and meshReady(pickup,24))
        -- Keep the original 200 m kerb probe. Farther out even sampling
        -- ground must wait for the streaming acknowledgement.
        if not stage.hint and (loaded or range<=200) then
            local hint = {x=pickup.wx or pickup.x+3.5,y=pickup.wy or pickup.y,z=pickup.z}
            stage.hint = hint
            stage.wait = pavement(hint,true)
            if not stage.wait and not early then stage.wait=pavement(hint,false) end
        end
        if not loaded then
            clearPath()
            stage.retry=now+0.4
            return status("navmesh streaming")
        end
        local car = position(vehicle.handle())
        if not stage.path then
            local q = location(car,early)
            if not q then
                stage.retry=now+0.4
                return nil
            end
            local waiting = range>42 and stage.wait and distance(q,stage.wait)>2 and not stage.opposite
            stage.toCab = range<=STOP_RADIUS
            stage.car = car
            local target = if waiting then stage.wait else pickup
            if stage.toCab then
                local seat = choose(sideOf(q),stage.blockedDoor,nil)
                if seat==nil then return status("no free door") end
                stage.pathSeat=seat
                target=door(seat,q)
            else
                stage.pathSeat,stage.blockedDoor=nil,nil
            end
            stage.target,stage.walking = target,waiting
            local id = call("PATH::NAVMESH_REQUEST_PATH","h,v3,v3,i32->i32",player,
                q.x,q.y,q.z,target.x,target.y,target.z,1)
            if type(id)~="number" or id<0 then
                stage.retry=now+1.1
                return status("path request refused")
            end
            stage.path,stage.since,stage.point = id,now,q
        end
        local q,id = stage.point,stage.path
        local state = call("PATH::_NAVMESH_REQUESTED_PATH_QUERY_STATUS","i32->i32",id)
        if state==2 and now-stage.since<2 then return status("path pending") end
        local ok = state==1 and reachable(id,q,stage.target,nil)
        clearPath()
        stage.retry=stage.since+1.1
        if not ok then
            stage.blockedDoor=stage.pathSeat
            if state~=1 then status("path unavailable") end
            stage.wait=nil
            stage.opposite=not stage.opposite
            return nil
        end
        if stage.toCab~=(range<=STOP_RADIUS) or (stage.toCab and distance(stage.car,car)>3) then return status("cab moved") end
        if not concealed(q) or distance(q,car)<4 then return status("camera or cab moved") end
        stage.wait = if stage.walking then stage.target else q
        return q
    end

    -- A partial snapshot could make an existing pedestrian look new.
    local function readHandles(set,q,radius)
        call("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",q.x,q.y,q.z,radius,set,1)
        local count = call("ITEMSETS::GET_ITEMSET_SIZE","i32->i32",set)
        if type(count)~="number" or count<0 or count>=96 then return nil end
        local handles = {}
        for i=0,count-1 do
            local item = call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET","i32,i32->i32",i,set)
            local ped = call("MISC::_GET_PED_FROM_INDEXED_ITEM","i32->h",item)
            if not ped or ped==NO_ENTITY or not native.handle_valid(ped) then
                return nil
            end
            handles[ped]=true
        end
        return handles
    end

    local function closest(q)
        local out = buffer.create(16)
        local found = call("PED::GET_CLOSEST_PED","v3,f32,b,b,buf,b,b,b,b->b",
            q.x,q.y,q.z,3,true,true,out,false,false,false,false)
        if found==false then return nil end
        local ped = buffer.readstring(out,0,16)
        assert(found==true and ped~=NO_ENTITY and native.handle_valid(ped),"invalid closest result")
        return ped
    end

    local function nearbyHandles(q,radius)
        local set = call("ITEMSETS::CREATE_ITEMSET","b->i32",true)
        if type(set)~="number" or set==-1 then return nil end
        local ok,handles = pcall(readHandles,set,q,radius)
        call("ITEMSETS::DESTROY_ITEMSET","i32->",set)
        if not ok or not handles then return nil end
        local found,near = pcall(closest,q)
        if not found then return nil end
        if near then handles[near]=true end
        return handles
    end

    local function optionalFlag(name,ped)
        local ok,value = pcall(call,name,"h->b",ped)
        return ok and value==true
    end

    local function eligible(ped,player)
        return ped ~= player and exists(ped)
            and call("ENTITY::IS_ENTITY_A_PED", "h->b", ped) == true
            and call("PED::IS_PED_HUMAN", "h->b", ped) == true
            and call("PED::IS_PED_A_PLAYER", "h->b", ped) == false
            and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped) == true
            and call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", ped,true) == false
            and call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,false,false,false)==false
            and not optionalFlag("PED::IS_PED_RAGDOLL",ped)
            and not optionalFlag("PED::IS_PED_SWIMMING",ped)
    end

    function world.preparePassenger(replacements)
        pickup = routes.pickup()
        local range = world.range(false)
        approachSpeed=nil
        stage = {offset=if replacements>0 then replacements+2 else 1, replacing=replacements>0,
            distant=replacements==0 and range>150,collision=0,retry=0,reported={}}
        if replacements==0 or not castOrder then
            startCast()
        elseif backupStart and choice>=#castOrder then
            -- Ride bounds replacements to three. Give each a fresh, short
            -- window of verified pairs if the host refused the entire queue.
            local start=backupStart+(replacements-1)*4
            for i=start,math.min(start+3,#castOrder) do table.insert(castOrder,castOrder[i]) end
        end
        nextModel(0)
        host.log(string.format("[Yandaxi] pickup %d preparing %s outfit=%s range=%.1f",world.from,
            tostring(stage.model),tostring(stage.outfit~=nil),range))
    end

    local function outfitReady()
        if not stage.outfit then return false end
        -- A failed poll must still let the streaming timeout advance.
        local ok,ready=pcall(call,"MISC::_HAS_OUTFIT_REQUEST_LOADED","h->b",stage.outfit)
        return ok and ready==true
    end

    local function queuePassenger(player,range,now)
        if not native.resolve("VISE::_CREATE_PED") then return status("create unavailable") end
        if not stage.outfit then
            nextModel(now)
            if not stage.outfit then return status("outfit unavailable") end
            return nil
        end
        local timeout=if models[cast].outfit or confirmed[cast]==stage.outfitId then 5 else 1
        if not outfitReady() then
            if now-stage.requested>=timeout then nextModel(now) end
            return status("outfit streaming")
        end
        local ok,loaded=false,false
        if stage.loaded then ok,loaded=pcall(call,"STREAMING::HAS_MODEL_LOADED","u64->b",stage.model) end
        if not ok or not loaded then
            -- A normal negative acknowledgement near the kerb may rely on
            -- VISE's own model request. A failed poll still has a deadline.
            if not ok or range>150 or now-stage.requested<1 then
                if now-stage.requested>=timeout then nextModel(now) end
                return status("model streaming")
            end
        end
        local q = plan(player,range,now)
        if not q then return nil end
        local before = nearbyHandles(q,24)
        if not before then return status("incomplete snapshot") end
        for ped in before do
            seenWalkers[ped]=true
            if exists(ped) and distance(position(ped),q)<1.5 then return status("spot occupied") end
        end
        local heading = math.atan2(q.x-pickup.x,pickup.y-q.y)
        if call("VISE::_CREATE_PED","u64,v3,f32->i32",stage.model,q.x,q.y,q.z,heading)==1 then
            pendingSpawn,q.queued,q.model,q.player = q,now,stage.model,player
            host.log(string.format("[Yandaxi] pickup %d queued %s at %.1f %.1f %.1f range=%.1f replacement=%s",
                world.from,stage.model,q.x,q.y,q.z,range,tostring(stage.replacing)))
        else
            stage.retry=now+2
            nextModel(now)
            return status("create refused")
        end
        return nil
    end

    -- Identify first, then wait for the ped to finish streaming. A new
    -- invisible ped can temporarily fail the human and on-foot checks.
    local function arrival(player)
        local q = pendingSpawn
        if q.ambiguous then return nil end
        local after = nearbyHandles(q,24)
        if not after then return status("incomplete arrival snapshot") end
        local match
        for ped in after do
            if seenWalkers[ped] or ped==player or not exists(ped) then continue end
            local p = position(ped)
            -- VISE 0.7.1 produces an invisible mission ped at the requested
            -- coordinates. Never acquire a visible passer-by with the same model.
            if (p.x-q.x)^2+(p.y-q.y)^2>1 or math.abs(p.z-q.z)>1.5
                or call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,false,false,false)~=false
                or call("PED::IS_PED_A_PLAYER","h->b",ped)~=false
                or call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",ped)~=true
                or (stage.dressed~=ped and call("ENTITY::IS_ENTITY_VISIBLE","h->b",ped)~=false) then
                seenWalkers[ped]=true
                continue
            end
            local model = call("ENTITY::GET_ENTITY_MODEL","h->u64",ped)
            if type(model)~="string" or #model~=18 or not string.match(model,"^0[xX]%x+$")
                or string.upper(model)=="0X0000000000000000" then
                q.unknown=q.unknown or {}
                q.unknown[ped]=true
                continue
            end
            if q.unknown then q.unknown[ped]=nil end
            if string.upper(model)~=string.upper(stage.model) then
                seenWalkers[ped]=true
                continue
            end
            if match or (q.match and q.match~=ped) then
                q.ambiguous=true
                return status("ambiguous spawn")
            end
            match=ped
        end
        if q.unknown and next(q.unknown) then return status("unresolved model") end
        q.match=match or q.match
        if not match then return status("no new matching model") end
        if not eligible(match,player) then return status("ped not ready") end
        local p=position(match)
        if call("PATH::IS_POINT_ON_ROAD","v3->b",p.x,p.y,p.z)~=false then return status("ped on road") end
        return match
    end

    local function dress(ped)
        local visible = call("ENTITY::IS_ENTITY_VISIBLE","h->b",ped)==true
        if not stage.dressed then
            if visible then return status("unexpected visible ped") end
            if not outfitReady() then return status("outfit streaming") end
            if not concealed(position(ped)) then return status("camera at reveal") end
            if not call("INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED","h,h,b->b",ped,stage.outfit,false) then
                return status("outfit refused")
            end
            stage.dressed=ped
        end
        if call("PED::IS_PED_READY_TO_RENDER","h->b",ped)~=true then return status("render pending") end
        if not visible then
            if not concealed(position(ped)) then return status("camera at reveal") end
            call("ENTITY::RESET_ENTITY_ALPHA","h->",ped)
            call("ENTITY::SET_ENTITY_VISIBLE","h,b->",ped,true)
        end
        if call("ENTITY::IS_ENTITY_VISIBLE","h->b",ped)~=true then return status("still invisible") end
        if call("PED::IS_PED_ON_FOOT","h->b",ped)~=true then return status("waiting for feet") end
        return true
    end

    local function pollPassenger(player,range,now)
        if not pendingSpawn then queuePassenger(player,range,now) end
        if not pendingSpawn then return false end
        local ped = arrival(player)
        if not ped then return false end
        pendingSpawn.owned=ped
        if stage.early and range>150 and not meshReady(pickup,24) then
            status("navmesh streaming")
            return false
        end
        if not dress(ped) then return false end
        -- Track the handle through setup so an exception cannot orphan it.
        fare=ped
        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY","h,b,b->",ped,true,false)
        if call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",ped)~=true then
            fare=nil
            return false
        end
        call("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", fare,true)
        seenWalkers[ped]=true
        pendingSpawn=nil
        releaseLook()
        unload()
        pcall(markPassenger)
        host.log("[Yandaxi] passenger confirmed at pickup "..world.from)
        return true
    end

    function world.stagePassenger(player,range,now)
        if fare then return true,false end
        if not stage.outfit and ((stage.probeErrors or 0)>=3 or (backupStart and choice>=#castOrder)) then
            return false,true
        end
        -- A late unrelated pedestrian must not satisfy a stale request.
        local limit = if stage.reason=="outfit refused" then 2 else 10
        local maxRange = if stage.early then EARLY_RADIUS+40 else 200
        if pendingSpawn and (now-pendingSpawn.queued>limit or range>maxRange) then
            host.log("[Yandaxi] unconfirmed passenger at pickup "..world.from)
            return false,true
        end
        local ok,result = pcall(pollPassenger,player,range,now)
        if ok and result then
            host.log(string.format("[Yandaxi] pickup %d ready range=%.1f",world.from,range))
        end
        if not ok then
            if fare then
                host.log("[Yandaxi] passenger setup failed: "..tostring(result))
                return false,true
            end
            clearPath()
            stage.retry=now+2
            if not stage.logged then
                host.log("[Yandaxi] passenger preparation failed: "..tostring(result))
                stage.logged=true
            end
        end
        return fare~=nil,false
    end

    function world.waitForCab(player,range)
        if not stage.screenChecked then
            local ok,shown=pcall(call,"ENTITY::IS_ENTITY_ON_SCREEN","h->b",fare)
            stage.screenChecked=not ok or shown~=false
            if ok and shown==true then
                host.log(string.format("[Yandaxi] pickup %d on screen range=%.1f",world.from,range))
            end
        end
        if stage.activity=="face" or (stage.activity=="idle" and range>42) then return end
        if world.entering() or not world.clearOfVehicles() then return end
        if range<=42 then
            if stage.activity then call("TASK::CLEAR_PED_TASKS","h,b->",fare,false) end
            stage.activity="face"
            local turned = pcall(call,"TASK::TASK_TURN_PED_TO_FACE_ENTITY","h,h,i32,f32,f32,f32->",
                fare,player,-1,-1.0,-1.0,-1.0)
            if not turned then call("TASK::TASK_STAND_STILL","h,i32->",fare,-1) end
        else
            if distance(position(fare),stage.wait)>2 then
                if not stage.activity then
                    stage.activity="walk"
                    walk(stage.wait,"wait")
                end
                return
            end
            stage.activity="idle"
            local choice = nextManner()%3
            local scenario = if choice==0 then 0xC6315488 elseif choice==1 then 0xA98783F1 else nil
            local name = "TASK::TASK_START_SCENARIO_IN_PLACE_HASH"
            local ok,started=pcall(function()
                if not scenario or not native.resolve(name) then return false end
                return call(name,"h,u32,i32,b,u32,f32,b->",fare,scenario,-1,true,0,0.0,false)~=false
            end)
            if not ok or not started then
                call("TASK::TASK_STAND_STILL","h,i32->",fare,-1)
            end
        end
    end

    function world.boardEvent(event,elapsed,seat)
        if event=="seated" and fare and stage and not stage.seated then
            world.endApproach()
            stage.seated=true
            if not models[cast].outfit then confirmed[cast]=stage.outfitId end
            table.insert(recentCast,cast)
            if #recentCast>20 then table.remove(recentCast,1) end
        end
        if stage and not fare and stage.reason then event ..= " reason="..stage.reason end
        host.log(string.format("[Yandaxi] pickup %d %s elapsed=%.2f seat=%s",
            world.from,event,elapsed,tostring(seat)))
    end

    function world.seatDetails(seat)
        if not exists(fare) then return "gone" end
        return string.format("inCab=%s onFoot=%s occupant=%s owned=%s",
            tostring(call("PED::IS_PED_IN_VEHICLE","h,h,b->b",fare,vehicle.handle(),false)),
            tostring(call("PED::IS_PED_ON_FOOT","h->b",fare)),
            tostring(seat~=nil and occupantAt(seat)==fare),
            tostring(call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",fare)))
    end

    function world.alive()
        return exists(fare) and call("PED::IS_PED_DEAD_OR_DYING", "h,b->b", fare,true) == false
    end

    function world.passengerSeat(preferred)
        if call("PED::IS_PED_SITTING_IN_VEHICLE", "h,h->b", fare,vehicle.handle()) ~= true then
            -- Boarding can finish before the sitting animation is reported.
            -- Require a finished transition AND the exact occupant below.
            if not stage or stage.seated or not world.riding() then return nil end
            local ok,entering=pcall(call,"PED::IS_PED_GETTING_INTO_A_VEHICLE","h->b",fare)
            if not ok or entering~=false then return nil end
        end
        -- A delayed entry may finish in a different passenger seat.
        if preferred~=nil and occupantAt(preferred)==fare then return preferred end
        for seat=0,vehicle.capacity()-1 do
            if seat~=preferred and occupantAt(seat)==fare then
                return seat
            end
        end
        return nil
    end

    -- The sitting animation can briefly disappear near scripted transitions.
    -- Keep only the original fare and seat. Never reseat a pedestrian or
    -- trigger a drop-off while the animation is unconfirmed.
    function world.riding()
        return call("PED::IS_PED_IN_VEHICLE","h,h,b->b",fare,vehicle.handle(),false)==true
            and call("PED::IS_PED_ON_FOOT","h->b",fare)==false
    end

    function world.stillSeated(seat)
        return seat~=nil and occupantAt(seat)==fare and world.riding()
    end

    function world.entering()
        return optionalFlag("PED::IS_PED_GETTING_INTO_A_VEHICLE",fare)
    end

    function world.clearOfVehicles()
        return call("PED::IS_PED_IN_VEHICLE", "h,h,b->b", fare,vehicle.handle(),false) == false
            and call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", fare,false,false,false) == false
    end

    function world.outside()
        return world.clearOfVehicles() and call("PED::IS_PED_ON_FOOT", "h->b", fare) == true
    end

    function world.choose(previous,failed)
        local near=sideOf(position(fare))
        local blocked=stage and stage.blockedDoor
        if stage then stage.blockedDoor=nil end
        return choose(near,previous or blocked,failed)
    end

    -- A refused direct entry can fall through to approach in the same tick.
    -- Neither task may interrupt a passenger already getting into a vehicle.
    function world.readyToBoard()
        local ok,entering=pcall(call,"PED::IS_PED_GETTING_INTO_A_VEHICLE","h->b",fare)
        return ok and entering==false and world.outside()
    end

    -- The spawn probe is finished before confirmation. Reuse its single request
    -- slot for a fresh route from the actual pedestrian to the current door.
    function world.pauseApproach()
        clearPath()
        stage.doorTarget,stage.doorRetry=nil,nil
        stage.doorRoute,stage.recheckAfter=nil,nil
        if stage.approaching and world.readyToBoard() then
            call("TASK::CLEAR_PED_TASKS","h,b->",fare,false)
            stage.approaching=false
        end
    end

    function world.doorMoved(seat)
        return stage.doorTarget and (stage.pathSeat~=seat
            or distance(stage.doorTarget,door(seat,if vehicle.isBike() then position(fare) else nil))>0.75)
    end

    local function followsRoute(route,p,now)
        -- Allow a metre of jitter plus a brisk walk, but recheck large jumps
        -- even along the route or across a long frame.
        if distance(stage.point,p)>math.min(3,1+3*(now-stage.since)) then return false end
        -- Check the actual bends, including the leg to the first waypoint.
        for i=2,#route do
            local a,b=route[i-1],route[i]
            local x,y,z=b.x-a.x,b.y-a.y,b.z-a.z
            local dx,dy,dz=p.x-a.x,p.y-a.y,p.z-a.z
            local length2=x*x+y*y+z*z
            local t=if length2==0 then 0 else math.clamp((dx*x+dy*y+dz*z)/length2,0,1)
            if (dx-t*x)^2+(dy-t*y)^2+(dz-t*z)^2<=1.5^2 then return true end
        end
        return false
    end

    function world.doorPath(player,seat,now,retry)
        if retry or world.doorMoved(seat) then world.pauseApproach() end
        if stage.doorRetry and now<stage.doorRetry then return false end
        local p=position(fare)
        if stage.doorRoute and not followsRoute(stage.doorRoute,p,now) then
            -- Stop the stale walk immediately. Repeated displacements share
            -- the same one-second backoff as a refused path.
            local nextProbe=math.max(now,stage.recheckAfter or 0)
            world.pauseApproach()
            stage.doorRetry,stage.recheckAfter=nextProbe,nextProbe+1
            if now<nextProbe then return false end
        end
        local target=stage.doorTarget or door(seat,p)
        if math.abs(p.z-target.z)>1.5 then
            world.pauseApproach()
            return false
        end
        if stage.doorRoute then
            stage.point,stage.since=p,now
            return true,false
        end
        if not stage.path then
            local id=optional("PATH::NAVMESH_REQUEST_PATH","h,v3,v3,i32->i32",player,
                p.x,p.y,p.z,target.x,target.y,target.z,1)
            if not id or id<0 then
                stage.doorRetry=now+1
                return false
            end
            stage.path,stage.since,stage.point=id,now,p
            stage.doorTarget,stage.pathSeat=target,seat
        end
        local state=optional("PATH::_NAVMESH_REQUESTED_PATH_QUERY_STATUS","i32->i32",stage.path)
        if state==2 and now-stage.since<2 then return nil end
        if state==1 and distance(stage.point,p)<=1 then
            local route={stage.point}
            local ok,valid=pcall(reachable,stage.path,stage.point,stage.doorTarget,route)
            if ok and valid then
                clearPath()
                stage.doorRoute,stage.point,stage.since=route,p,now
                return true,true
            end
        end
        clearPath()
        stage.doorTarget,stage.doorRetry=nil,now+1
        return false
    end

    function world.approach(seat)
        if not world.readyToBoard() then return end
        walk(door(seat,if vehicle.isBike() then position(fare) else nil))
        stage.approaching=true
    end

    function world.gap(seat)
        local p=position(fare)
        return distance(p,door(seat,p))
    end

    function world.enter(seat)
        -- Never start front entry from the driver's side.
        local entrySide = if seat==0 then 2 else seat
        local available,direct=free(seat)
        if not available or (not vehicle.isBike() and sideOf(position(fare))~=entrySide) then return false end
        if not world.readyToBoard() or (direct and world.gap(seat)>0.95) then return false end
        stage.approaching=false
        call("TASK::CLEAR_PED_TASKS", "h,b->", fare,false)
        if direct then
            call("TASK::TASK_WARP_PED_INTO_VEHICLE","h,h,i32->",fare,vehicle.handle(),seat)
            return true
        end
        call("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", fare,vehicle.handle(),world.entryTimeout*1000,seat,1.0,0)
        return true
    end

    function world.leave()
        if exists(vehicle.handle()) and world.stopped() and call("PED::IS_PED_IN_VEHICLE", "h,h,b->b", fare,vehicle.handle(),false) == true then
            call("TASK::TASK_LEAVE_VEHICLE", "h,h,i32,u64,u64,u64,i32->", fare,vehicle.handle(),0,0,0,0,0)
            return true
        end
        return false
    end

    function world.inCab()
        return exists(vehicle.handle()) and world.alive() and not world.outside()
    end

    local function pendingPassenger()
        local q=pendingSpawn
        if not q or q.ambiguous then return nil end
        -- A request can finish between two polls, just before cancellation.
        -- Keep the original snapshot until the final ownership check.
        local ped=q.owned or arrival(q.player)
        if not ped or (q.unknown and next(q.unknown)) then return nil end
        if not exists(ped) then return nil end
        local model=call("ENTITY::GET_ENTITY_MODEL","h->u64",ped)
        if type(model)=="string" and string.upper(model)==string.upper(q.model)
            and call("ENTITY::IS_ENTITY_A_MISSION_ENTITY","h->b",ped)==true
            and call("PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,false,false,false)==false then
            return ped
        end
        return nil
    end

    -- Only Ride's confirmed drop-off invokes this hook. Cancellation, loss and
    -- replacement also release a ped, but must never dispatch a new walk.
    function world.departPassenger()
        if not stage or stage.departing or not world.alive() or not exists(vehicle.handle())
            or not world.stopped() or not world.outside() then return end
        stage.departing=true
        if not eligible(fare,nil) or call("PED::IS_PED_GETTING_INTO_A_VEHICLE","h->b",fare)~=false then return end
        local car,p=position(vehicle.handle()),position(fare)
        if math.abs(p.z-car.z)>1.5 or distance(p,car)>4.5
            or not meshReady(p,6) or not native.resolve("PED::SET_PED_KEEP_TASK") then return end
        -- Stay on the exit side. Reject a sidewalk snapped across the road,
        -- around the cab or onto another level. Never force a straight line.
        local fx,fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR","h->v3",vehicle.handle())
        local side = (p.x-car.x)*fy-(p.y-car.y)*fx
        if math.abs(side)<0.75 then return end
        local k = if side<0 then -3.5 else 3.5
        local target={x=p.x+fy*k,y=p.y-fx*k,z=p.z}
        local q=safePoint(target,true)
        if not q or not (distance(q,target)<=1.5 and math.abs(q.z-p.z)<=0.75)
            or call("PATH::IS_POINT_ON_ROAD","v3->b",(p.x+q.x)/2,(p.y+q.y)/2,(p.z+q.z)/2)~=false then return end
        walk(q,"depart")
        call("PED::SET_PED_KEEP_TASK","h,b->",fare,true)
    end

    function world.releasePassenger()
        world.endApproach()
        local ped = fare
        local pendingOnly = not ped
        if pendingOnly then
            local ok,candidate=pcall(pendingPassenger)
            if ok then ped=candidate end
        end
        releaseLook()
        unload()
        local waiting = stage and stage.activity=="idle"
        local departing = stage and stage.departing
        stage=nil
        fare, pendingSpawn = nil,nil
        if ped and exists(ped) then
            if not pendingOnly and not departing then
                -- A direct stop may have skipped the turn-to-face task, so
                -- the last waiting activity can still say idle after entry.
                local ok, walking = pcall(call, "PED::IS_PED_ON_FOOT", "h->b", ped)
                local checked,inside=pcall(call,"PED::IS_PED_IN_ANY_VEHICLE","h,b,b,b->b",ped,false,false,false)
                if checked and inside==false and (waiting or (ok and walking==true)) then
                    pcall(call, "TASK::CLEAR_PED_TASKS", "h,b->", ped,false)
                end
            end
            if not pendingOnly then pcall(call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped,false) end
            local h = buffer.create(16)
            buffer.writestring(h,0,ped)
            local released, err = pcall(call, "ENTITY::SET_PED_AS_NO_LONGER_NEEDED", "buf->", h)
            if not released then host.log("[Yandaxi] release: " .. tostring(err)) end
        end
    end

    return function(stale)
        if stale then
            unload()
            table.clear(recentCast)
            table.clear(confirmed)
            cast,castOrder,choice,backupStart=nil,nil,nil,nil
            stage, fare, pendingSpawn = nil,nil,nil
        else
            world.releasePassenger()
        end
        table.clear(seenWalkers)
        pickup = nil
    end
end
