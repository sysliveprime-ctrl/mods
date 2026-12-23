-- Exercise the real native adapter including handle ownership and exact cash writes.
local function create()
    local player, cab, fare = "player", "cab", "local walker    "
    local sim: any = {
        player=player, cab=cab, fare=fare, driver=player, vehicle=cab, doors=6, seats=3,
        wanted=0, speed=0, drivable=true, occupied={}, warp={}, balance=100, writes=0, reads=0,
        scans=0, spawns=0, claims=0, releases=0, leaves=0, deleted=0, stopped=0, entered={}, routes={},
        paths={}, active={}, x=1320, y=211, z=2.1, fx=1717, fy=174, fz=2.1,
        hidden=true, ready=true, walking=true, load=1, api=true, body=1, engine=1, healthReads=0, clears=0,
        rolls={}, draws=0, lines={},
    }
    -- Fixed known kerbs for the lifecycle tests. Production dispatch has
    -- its own tests using the complete map.
    function sim.dispatch(here)
        if sim.pickup then return sim.pickup,sim.destination or {x=1744.4,y=1317.8,z=2.9,label=164} end
        if sim.anchor then
            return {x=-2221.7,y=-5269.4,z=2.4,label=268},{x=-2101.3,y=-5675.1,z=4.2,label=185}
        end
        if here.y < -4000 then
            return {x=-2700.6,y=-6161.9,z=3.5,label=91},{x=-2101.3,y=-5675.1,z=4.2,label=185}
        end
        return {x=1715.5,y=174.1,z=2.1,label=45},{x=1744.4,y=1317.8,z=2.9,label=164}
    end
    function sim.random(low,high)
        if low==2 and high==10 then return sim.delay or 2 end
        sim.draws += 1
        local value = sim.rolls[sim.draws] or 80 -- no tip
        assert(low <= value and value <= high)
        return value
    end
    function sim.at(index)
        local p = sim.routes[index]
        sim.x,sim.y,sim.z = p.x,p.y,p.z
    end
    function sim.resolve(name)
        return name ~= sim.missing
    end
    function sim.spawnArrival(auto)
        fare=string.format("spawned ped %04d",sim.spawns)
        sim.fare,sim.arrival,sim.claimed=fare,true,false
        sim.hidden=not sim.visibleSpawn
        sim.automatic=auto and not sim.realPosition
        if not sim.automatic then sim.fx,sim.fy,sim.fz=sim.spawn.x,sim.spawn.y,sim.spawn.z end
    end
    function sim.call(name,sig,a:any,b,c,d,e,f,g,flags)
        if name=="VISE::_REQUEST_MODEL_OUTFIT" then
            assert(sig=="u64,u32->h" and not sim.loading and b>0 and not sim.outfit)
            if sim.noOutfit then return string.rep(string.char(0),16) end
            sim.outfit="outfit request  "
            sim.outfitId,sim.outfitModel=b,a
            return sim.outfit
        end
        if name=="MISC::_HAS_OUTFIT_REQUEST_LOADED" then
            assert(a==sim.outfit and sig=="h->b")
            return not sim.lookPending
        end
        if name=="INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED" then
            assert(a==fare and b==sim.outfit and not c)
            sim.applied=a
            return not sim.lookRefused
        end
        if name=="PED::IS_PED_READY_TO_RENDER" then return sim.applied==a and not sim.renderPending end
        if name=="ENTITY::RESET_ENTITY_ALPHA" then
            assert(sim.applied==a and a==fare)
            sim.resetAlpha=true
            return
        end
        if name=="MISC::_RELEASE_OUTFIT_REQUEST" then
            assert(a==sim.outfit and sig=="h->")
            sim.outfit=nil
            sim.freed=(sim.freed or 0)+1
            return
        end
        if name=="STREAMING::REQUEST_MODEL" then
            assert(sig=="u64->" and not sim.loading)
            -- The live-runner fixture also streams its test sedan.
            if a~="0xBF0A70C52349C98F" then assert(sim.outfit and sim.outfitModel==a) end
            sim.loading=a
            return
        end
        if name=="STREAMING::HAS_MODEL_LOADED" then
            assert(sig=="u64->b" and a==sim.loading)
            return not sim.delayModel
        end
        if name=="STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED" then
            assert(a==sim.loading)
            sim.loading=nil
            return
        end
        if name=="CAMERA::IS_SPHERE_VISIBLE" then
            assert(sig=="v3,f32->b" and d>=1.5)
            if sim.cameraError then error("camera missing") end
            return sim.inView==true or (sim.focus and math.abs(b-sim.focus)<4) or false
        end
        if name=="PATH::NAVMESH_REQUEST_PATH" then
            assert(not sim.nav and sig=="h,v3,v3,i32->i32" and a==player and flags==1)
            sim.nav={{b,c,d},{e,f,g}}
            sim.pathStart,sim.pathEnd=sim.nav[1],sim.nav[2]
            if sim.direct then table.remove(sim.nav,1) end
            if sim.detour then table.insert(sim.nav,2,{b+25,c,d}) end
            return 0
        end
        if name=="PATH::_NAVMESH_REQUESTED_PATH_QUERY_STATUS" then return if sim.navPending then 2 else 1 end
        if name=="PATH::_NAVMESH_REQUESTED_PATH_WAYPOINTS_FOUND" then return not sim.fence end
        if name=="PATH::_NAVMESH_REQUESTED_PATH_NUM_WAYPOINTS" then return #sim.nav end
        if name=="PATH::_NAVMESH_REQUESTED_PATH_WAYPOINT_BY_INDEX" then
            local q=sim.nav[b+1]
            return q[1],q[2],q[3]+(if sim.bridge then 6 else 0)
        end
        if name=="PATH::_NAVMESH_CLEAR_REQUESTED_PATH" then
            assert(sim.nav and a==0)
            sim.nav=nil
            return true
        end
        if name=="TASK::TASK_START_SCENARIO_IN_PLACE_HASH" then
            assert(a==fare and sim.claimed and (b==0xA98783F1 or b==0xC6315488))
            sim.scenario=b
            return
        end
        if name=="GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD" then
            assert(sig=="v3,buf,buf->b")
            if not sim.project then return false end
            local point=sim.routes[#sim.routes]
            buffer.writef32(d,0,0.5+(a-point.x)/100)
            buffer.writef32(e,0,0.5+(b-point.y)/100)
            return true
        end
        if sim.stale and (a == fare or a == cab or b == cab or name == "PATH::_SIMULATED_ROUTE_DELETE") then
            sim.invalid = true
            error("stale handle")
        end
        if name == "ENTITY::GET_ENTITY_MODEL" then
            if a==cab and sim.cabModel then return sim.cabModel end
            if sim.zero and a==fare then return "0x0000000000000000" end
            if a==fare and not sim.arrival then return "0x1111111111111111" end
            if a=="twin" or (a==fare and sim.arrival) then return string.lower(sim.spawn.model) end
            return if a == player then "hero" else "model"
        end
        if name=="PED::GET_CLOSEST_PED" then
            if sim.closestError then error("failed closest") end
            if not sim.arrival or sim.listOnly then return false end
            assert(sig=="v3,f32,b,b,buf,b,b,b,b->b")
            if a~=sim.spawn.x or b~=sim.spawn.y or sim.gone==fare then return false end
            buffer.writestring(g,0,fare)
            return true
        end
        if name=="ENTITY::SET_ENTITY_VISIBLE" then
            assert(a==fare and b)
            sim.hidden=false
            return
        end
        if name=="ENTITY::IS_ENTITY_VISIBLE" then return (a=="twin" and sim.protectedTwin==true) or sim.busy==true or not sim.hidden end
        if name == "ENTITY::DOES_ENTITY_EXIST" then return a ~= nil and a ~= sim.gone end
        if name == "ENTITY::IS_ENTITY_DEAD" then return sim.dead == a end
        if name == "PED::IS_PED_DEAD_OR_DYING" then return sim.dead == a end
        if name == "PLAYER::GET_PLAYER_WANTED_LEVEL" then return sim.wanted end
        if name == "PED::GET_VEHICLE_PED_IS_USING" then return sim.vehicle end
        if name == "VEHICLE::GET_PED_IN_VEHICLE_SEAT" then
            if b == -1 then return sim.driver end
            assert(b>=0 and b<sim.seats,"nonexistent passenger seat")
            return if sim.sitting == b then fare elseif sim.occupant==b then "another ped" else nil
        end
        if name == "VEHICLE::IS_THIS_MODEL_A_CAR" then return not sim.notCar end
        if name == "VEHICLE::IS_THIS_MODEL_A_BIKE" then return sim.bike==true end
        if name == "VEHICLE::IS_THIS_MODEL_A_BICYCLE" then return sim.bicycle==true end
        if name == "VEHICLE::GET_NUMBER_OF_VEHICLE_DOORS" then
            if sim.missing==name then error("door count unavailable") end
            return sim.doors
        end
        if name == "VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS" then return sim.seats end
        if name == "VEHICLE::IS_VEHICLE_DRIVEABLE" then return sim.drivable end
        if name == "VEHICLE::GET_VEHICLE_BODY_HEALTH" or name == "VEHICLE::GET_VEHICLE_ENGINE_HEALTH" then
            assert(a == cab and sig == "h->f32")
            sim.healthReads += 1
            if name == sim.missing then error("missing health native") end
            return if name == "VEHICLE::GET_VEHICLE_BODY_HEALTH" then sim.body else sim.engine
        end
        if name == "VEHICLE::IS_VEHICLE_SEAT_FREE" then
            if b==-2 then
                assert(sim.seats==1)
                return not sim.occupied[0]
            end
            assert(b>=0 and b<sim.seats,"nonexistent seat lookup")
            return not sim.occupied[b] and not sim.indexBusy
        end
        if name == "VEHICLE::IS_SEAT_WARP_ONLY" then return sim.warp[b] == true end
        if name == "ENTITY::GET_ENTITY_COORDS" then
            if a=="twin" or (a==fare and sim.automatic and not sim.claimed) then return sim.spawn.x,sim.spawn.y,sim.spawn.z end
            if a == "fenced" then return 1715.6,174.1,2.1 end
            if a == fare then return sim.fx,sim.fy,sim.fz end
            return sim.x,sim.y,sim.z
        end
        if name=="TASK::TASK_TURN_PED_TO_FACE_ENTITY" then
            sim.facing = a==fare and b==player and c==-1 and sig=="h,h,i32,f32,f32,f32->"
            if sim.noTurn then error("turn unavailable") end
            return
        end
        if name == "AUDIO::_GET_PLAYING_SPEECH_CONTEXT" then return sim.playing or 0 end
        if name == "AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE" then
            local context=buffer.readu32(b,0x10)
            assert(a==fare and sim.claimed)
            if context==0x01C388B2 or context==0x9C023ECA or context==0x9123729A then
                return not sim.refuse
            end
            if context~=0xDA68DAB1 then
                table.insert(sim.lines,context)
                return not sim.mute
            end
            sim.greeted = (sim.greeted or 0)+1
            sim.onFootGreeting = not sim.inside
            sim.validGreeting = a==fare and sim.claimed and sig=="h,sbuf->b" and buffer.readu32(b,0x10)==0xDA68DAB1
                and buffer.readu32(b,0x1C)==0xA7D938A5 and buffer.readu8(b,0x46)==1
            if sim.mute then error("missing audio") end
            if sim.refuse then return false end
            return true
        end
        if name=="ENTITY::GET_ENTITY_VELOCITY" then
            assert(sig=="h,i32->v3" and a==cab and b==-1)
            if sim.noVelocity then error("missing channel") end
            return sim.vx or 0,sim.speed,0
        end
        if name == "ENTITY::GET_ENTITY_SPEED" then return sim.speed end
        if name == "ENTITY::GET_ENTITY_FORWARD_VECTOR" then return 0,1,0 end
        if name == "VISE::_ADD_CASH" then
            assert(sig == "u32,i64->i64")
            if b == 0 then
                sim.reads += 1
                if sim.noBank and a == 0x545AA73A then return -1 end
                return sim.balance
            end
            sim.writes += 1
            sim.bucket = a
            sim.balance += b
            if sim.throw then error("lost acknowledgement") end
            return if sim.uncertain then -1 else sim.balance
        end
        if name == "PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING" then
            assert(sig == "v3,buf,buf,i32->b" and f == 1)
            if not sim.nodes then return false end
            if sim.noOrigin and (a-sim.x)^2+(b-sim.y)^2<=41^2 then return false end
            if sim.parking and math.abs(a-sim.x)<5 and math.abs(b-sim.y)<5 then return false end
            buffer.writef32(d,0,a)
            buffer.writef32(d,4,b)
            buffer.writef32(d,8,c)
            return true
        end
        if name == "PATH::_SIMULATED_ROUTE_CREATE" then
            local id = #sim.paths+1
            if sim.badPath == id then return -1 end
            sim.paths[id] = {{a,b,c},{d,e,f}}
            sim.active[id] = true
            return id
        end
        if name == "PATH::SIMULATED_ROUTE_IS_LOADED" then return sim.ready end
        if name == "PATH::SIMULATED_ROUTE_GET_ETA" then return if sim.empty == a then 0 else 1234 end
        if name == "PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION" then
            local path = sim.paths[a]
            if sim.blank == a or sim.stuck == a then return end
            for i = 1,3 do
                local t = if sim.reverse then 1-b else b
                buffer.writef32(c,(i-1)*4,path[1][i]*(1-t)+path[2][i]*t+(if sim.off == a then 100 else 0))
            end
            return
        end
        if name == "PATH::_SIMULATED_ROUTE_DELETE" then
            assert(sim.active[a])
            sim.active[a] = nil
            sim.deleted += 1
            return
        end
        if name == "VISE::_START_GPS_ROUTE" then
            assert(a == 3 and g == string.rep("\0",16))
            table.insert(sim.routes,{x=d,y=e,z=f})
            return if sim.failRoute == #sim.routes then 0 else 1
        end
        if name == "PATH::_STOP_ROUTE_IN_GPS_SLOT" then
            assert(a == 3)
            sim.stopped += 1
            return
        end
        if name == "VISE::_CREATE_PED" then
            sim.spawns += 1
            sim.spawn = {model=a,x=b,y=c,z=d,sig=sig}
            if sim.spawnError then error("spawn unavailable") end
            if sim.rejectSpawn then return 0 end
            if not sim.manualSpawn then sim.spawnArrival(true) end
            return 1
        end
        if name == "ITEMSETS::CREATE_ITEMSET" then
            assert(not sim.set)
            sim.set = true
            sim.scans += 1
            return 19
        end
        if name == "ITEMSETS::GET_ITEMSET_SIZE" then
            if sim.saturated then return 96 end
            return if sim.fenced or sim.refusedPed or sim.twin then 3 else 2
        end
        if name == "ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET" then return a end
        if name == "MISC::_GET_PED_FROM_INDEXED_ITEM" then
            if a==0 and sim.invalidItem then error("streamed out") end
            if a==2 and sim.twin then return "twin" end
            if a==1 and (sim.closestOnly or sim.gone==fare) then return "mission" end
            if a==2 and sim.refusedPed then return "refused" end
            return if a == 0 then "mission" elseif a == 2 then "fenced" else fare
        end
        if name == "PATH::GET_SAFE_COORD_FOR_PED" then
            sim.pavement=true
            assert((d==true and f==13) or (d==false and f==12))
            buffer.writef32(e,0,if sim.wrongSide then sim.x-0.6 elseif a == 1715.6 then a+7 else a)
            buffer.writef32(e,4,if sim.wrongSide then sim.y-2.9 else b)
            buffer.writef32(e,8,c)
            if sim.centerBlocked and math.abs(b-sim.y)<3 then return false end
            return not sim.noPavement and (f==12 or not sim.rural)
        end
        if name == "ITEMSETS::DESTROY_ITEMSET" then
            sim.set = false
            return
        end
        if name == "ENTITY::_GET_ENTITIES_NEAR_POINT" then
            sim.radius=d
            return 2
        end
        if name == "ENTITY::IS_ENTITY_A_MISSION_ENTITY" then
            return a=="mission" or a=="twin" or (a==fare and sim.arrival and not sim.ambient) or sim.claimed==true or sim.busy==true
        end
        if name == "ENTITY::IS_ENTITY_A_PED" or name == "PED::IS_PED_HUMAN" then
            return a~=fare or not sim.forming
        end
        if name=="PED::IS_PED_RAGDOLL" or name=="PED::IS_PED_SWIMMING" then return false end
        if name == "PATH::IS_POINT_ON_ROAD" then return sim.onRoad==true end
        if name == "PED::IS_PED_A_PLAYER" then return false end
        if name == "ENTITY::SET_ENTITY_AS_MISSION_ENTITY" then
            if a=="refused" then
                sim.refusals=(sim.refusals or 0)+1
                return
            end
            assert(a == fare and not sim.claimed and not c)
            sim.claims += 1
            sim.automatic = false
            sim.claimed = true
            return
        end
        if name == "PED::IS_PED_ON_FOOT" then return sim.walking end
        if name == "PED::IS_PED_GETTING_INTO_A_VEHICLE" then
            if sim.missing==name then error("entry state unavailable") end
            return sim.gettingIn == true
        end
        if name == "TASK::CLEAR_PED_TASKS" then
            assert(a == fare)
            sim.clears += 1
            return
        end
        if name == "PED::IS_PED_SITTING_IN_VEHICLE" then return not sim.bump and sim.inside == true and b == cab end
        if name == "PED::IS_PED_IN_VEHICLE" then return sim.inside == true and b==cab end
        if name == "PED::IS_PED_IN_ANY_VEHICLE" then return sim.inside==true or sim.train==true end
        if name == "TASK::TASK_WARP_PED_INTO_VEHICLE" then
            assert(a==fare and b==cab and c==0 and sig=="h,h,i32->" and sim.warp[0])
            assert(sim.speed>=0 and sim.speed<0.3 and sim.walking and not sim.occupied[0] and sim.occupant~=0)
            table.insert(sim.entered,c)
            return
        end
        if name == "TASK::TASK_ENTER_VEHICLE" then
            assert(b == cab and d>=0 and d<sim.seats and not sim.occupied[d] and not sim.warp[d] and f == 0)
            table.insert(sim.entered,d)
            return
        end
        if name == "TASK::TASK_LEAVE_VEHICLE" then
            assert(sim.speed == 0 and b == cab)
            sim.leaves += 1
            return
        end
        if name == "TASK::TASK_FOLLOW_NAV_MESH_TO_COORD" then
            sim.target = buffer.readf32(b,8)
            sim.targetY = buffer.readf32(b,12)
            return
        end
        if name == "ENTITY::SET_PED_AS_NO_LONGER_NEEDED" then
            assert(buffer.readstring(a :: any,0,16) == fare)
            if not sim.claimed then
                assert(sim.arrival and sim.hidden)
                sim.pendingReleased=true
                return
            end
            sim.claimed = false
            sim.releases += 1
            if sim.nextWalker then
                fare = sim.nextWalker
                sim.fare,sim.nextWalker = fare,nil
            end
            if sim.releaseError then error("lost release response") end
            return
        end
        if name == "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS"
            or name == "TASK::TASK_STAND_STILL" then
            assert(a == fare)
            if sim.blockError and b==true then error("setup failed") end
            return
        end
        error("unexpected native " .. name)
    end
    sim.host = {native={call=sim.call,resolve=sim.resolve,handle_valid=function(h) return h ~= nil end},
        log=function(message) sim.log = message end}
    return sim
end
return create
