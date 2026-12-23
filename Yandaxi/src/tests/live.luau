-- Only staged by live.py, in a disposable copy of the game profile.
-- Review each new adapter native before exposing it to the test process.
-- Never forward a cash operation, even through resolve or a numeric hash.
local allowed = {}
for _,name in {
    "PED::IS_PED_READY_TO_RENDER", "VISE::_REQUEST_MODEL_OUTFIT", "MISC::_RELEASE_OUTFIT_REQUEST", "MISC::_HAS_OUTFIT_REQUEST_LOADED",
    "INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "ENTITY::RESET_ENTITY_ALPHA",
    "CAMERA::IS_SPHERE_VISIBLE", "TASK::TASK_START_SCENARIO_IN_PLACE_HASH",
    "CLOCK::GET_CLOCK_HOURS", "MISC::GET_GAME_TIMER", "MISC::GET_RAIN_LEVEL", "ENTITY::IS_ENTITY_ON_SCREEN",
    "PATH::IS_NAVMESH_LOADED_IN_AREA", "STREAMING::REQUEST_COLLISION_AT_COORD", "PED::SET_PED_KEEP_TASK",
    "STREAMING::REQUEST_MODEL", "STREAMING::HAS_MODEL_LOADED", "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED",
    "PATH::NAVMESH_REQUEST_PATH", "PATH::_NAVMESH_REQUESTED_PATH_QUERY_STATUS",
    "PATH::_NAVMESH_REQUESTED_PATH_WAYPOINTS_FOUND", "PATH::_NAVMESH_REQUESTED_PATH_NUM_WAYPOINTS",
    "PATH::_NAVMESH_REQUESTED_PATH_WAYPOINT_BY_INDEX", "PATH::_NAVMESH_CLEAR_REQUESTED_PATH",
    "AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE", "AUDIO::_GET_PLAYING_SPEECH_CONTEXT",
    "ENTITY::_GET_ENTITIES_NEAR_POINT",
    "ENTITY::DOES_ENTITY_EXIST", "ENTITY::GET_ENTITY_COORDS", "ENTITY::GET_ENTITY_FORWARD_VECTOR",
    "ENTITY::GET_ENTITY_MODEL", "ENTITY::GET_ENTITY_SPEED", "ENTITY::GET_ENTITY_VELOCITY",
    "ENTITY::IS_ENTITY_A_MISSION_ENTITY", "ENTITY::IS_ENTITY_A_PED", "ENTITY::IS_ENTITY_DEAD",
    "ENTITY::IS_ENTITY_VISIBLE", "ENTITY::SET_ENTITY_AS_MISSION_ENTITY",
    "ENTITY::SET_ENTITY_VISIBLE", "ENTITY::SET_PED_AS_NO_LONGER_NEEDED",
    "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "ITEMSETS::CREATE_ITEMSET",
    "ITEMSETS::DESTROY_ITEMSET", "ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET",
    "ITEMSETS::GET_ITEMSET_SIZE", "MISC::_GET_PED_FROM_INDEXED_ITEM",
    "PATH::_SIMULATED_ROUTE_CREATE", "PATH::_SIMULATED_ROUTE_DELETE",
    "PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION", "PATH::_STOP_ROUTE_IN_GPS_SLOT",
    "PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "PATH::GET_SAFE_COORD_FOR_PED",
    "PATH::IS_POINT_ON_ROAD", "PATH::SIMULATED_ROUTE_GET_ETA", "PATH::SIMULATED_ROUTE_IS_LOADED",
    "PED::GET_CLOSEST_PED", "PED::GET_VEHICLE_PED_IS_USING", "PED::IS_PED_A_PLAYER",
    "PED::IS_PED_DEAD_OR_DYING", "PED::IS_PED_GETTING_INTO_A_VEHICLE", "PED::IS_PED_HUMAN",
    "PED::IS_PED_IN_ANY_VEHICLE", "PED::IS_PED_IN_VEHICLE", "PED::IS_PED_ON_FOOT",
    "PED::IS_PED_RAGDOLL", "PED::IS_PED_SITTING_IN_VEHICLE", "PED::IS_PED_SWIMMING",
    "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "PLAYER::GET_PLAYER_WANTED_LEVEL",
    "TASK::CLEAR_PED_TASKS", "TASK::TASK_ENTER_VEHICLE", "TASK::TASK_FOLLOW_NAV_MESH_TO_COORD",
    "TASK::TASK_LEAVE_VEHICLE", "TASK::TASK_STAND_STILL", "TASK::TASK_TURN_PED_TO_FACE_ENTITY",
    "VEHICLE::GET_PED_IN_VEHICLE_SEAT",
    "VEHICLE::GET_VEHICLE_BODY_HEALTH", "VEHICLE::GET_VEHICLE_ENGINE_HEALTH",
    "VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS", "VEHICLE::IS_SEAT_WARP_ONLY",
    "VEHICLE::IS_THIS_MODEL_A_CAR", "VEHICLE::IS_VEHICLE_DRIVEABLE",
    "VEHICLE::IS_VEHICLE_SEAT_FREE", "VISE::_CREATE_PED", "VISE::_START_GPS_ROUTE",
} do
    allowed[name] = true
end

local function start(host, Game, Ride, allowMission, scenario, seed, tipRoll)
    local model = "0xBF0A70C52349C98F" -- vise-validate: model-hash (sedan)
    local native = host.native
    local call = native.call
    local result = {status="RUNNING", phase="start", payments=0, trace={}}
    local elapsed, stable, driving, total = 0, 0, 0, 0
    local player, cab, point, previous, ride
    local requested, done = false, false
    local violation

    local function stage(name)
        if result.phase == name then return end
        result.phase = name
        elapsed = 0
        table.insert(result.trace,name)
        host.log("[Yandaxi test] "..name)
        host.storage.set("result",result)
    end

    local function release()
        if requested then
            requested = false
            call("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED","u64->",model)
        end
    end

    local function finish(status, why)
        done = true
        pcall(release)
        if ride then pcall(Ride.reset,ride,false) end
        if violation then status, why = "FAIL", violation end
        result.status, result.message = status, why
        host.log("[Yandaxi test] "..status.." "..why)
        host.storage.set("result",result)
    end

    local function vehicles(allModels)
        local set = call("ITEMSETS::CREATE_ITEMSET","b->i32",true)
        assert(set and set~=-1,"vehicle scan unavailable")
        local ok, found = pcall(function()
            local cars = {}
            call("ENTITY::_GET_ENTITIES_NEAR_POINT","v3,f32,i32,i32->i32",
                point.x,point.y,point.z,6,set,2)
            for i=0,call("ITEMSETS::GET_ITEMSET_SIZE","i32->i32",set)-1 do
                local item = call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET","i32,i32->i32",i,set)
                local car = call("MISC::_GET_VEHICLE_FROM_INDEXED_ITEM","i32->h",item)
                if native.handle_valid(car) and (allModels or call("ENTITY::GET_ENTITY_MODEL","h->u64",car)==model) then
                    cars[car] = true
                end
            end
            return cars
        end)
        call("ITEMSETS::DESTROY_ITEMSET","i32->",set)
        if not ok then error(found) end
        return found
    end

    local function testRide()
        -- Keep real world queries, NPC tasks, GPS, seat checks and settlement.
        -- Only simulate cash and a short route with overlapping stop radii.
        local balance = 100
        local function block(reason)
            -- The adapter may catch errors from optional calls or settlement.
            violation = reason
            error(reason)
        end
        local function checkNative(name)
            if not allowed[name] then block("unexpected native: "..tostring(name)) end
        end
        local function isolatedResolve(name)
            if name=="VISE::_ADD_CASH" then return true end
            -- The isolated NPC test deliberately has no map-marker capability.
            if name=="MAP::REMOVE_BLIP" or name=="MAP::BLIP_ADD_FOR_ENTITY" then return false end
            checkNative(name)
            return native.resolve(name)
        end
        local function isolatedCall(name,signature,...)
            -- Only the disposable seeded run fixes the cosmetic clock and hour.
            if seed and name=="MISC::GET_GAME_TIMER" then return seed end
            if seed and name=="CLOCK::GET_CLOCK_HOURS" then return 12 end
            if name=="VISE::_ADD_CASH" then
                local key, amount = ...
                if signature~="u32,i64->i64" or select("#",...)~=2
                    or (key~=0x545AA73A and key~=0x96F2DE61) or type(amount)~="number"
                    or amount<0 or amount%1~=0 then
                    block("unexpected cash arguments")
                end
                if amount~=0 then
                    if not ride or ride.phase~="receipt" or result.phase~="exit"
                        or result.payments~=0 or not ride.world.outside() then
                        block("early or duplicate payment")
                    end
                    result.payments += 1
                    result.amount = amount
                    result.paidOutside = true
                end
                balance += amount
                return balance
            end
            checkNative(name)
            return call(name,signature,...)
        end
        local function nearby(here)
            local x,y,z = here.x,here.y,here.z
            -- Simulate a bank in the office district at the safe QA kerb.
            return {x=x,y=y,z=z,label=91,area=24},{x=x+8,y=y,z=z,label=2}
        end
        local function minimum(low) return low end
        local dispatch,random = nearby,minimum
        local world = Game.new({native={call=isolatedCall,resolve=isolatedResolve,
            handle_valid=native.handle_valid},log=host.log,
            time=if seed then {clock=function() return 0 end} else host.time}, function(here)
            if scenario and not result.preset then
                -- Always keep both QA stops within reach. Never teleport to catalogue points.
                result.preset = {seed=seed,pickup=1,destination=2,tipRoll=tipRoll}
                dispatch,random = scenario(result.preset,{nearby(here)},nearby,minimum)
            end
            return dispatch(here)
        end)
        ride = Ride.new(world,nil,nil,function(low,high) return random(low,high) end)
        assert(ride.saveRatings==nil,"rating persistence enabled")
    end

    local function step(dt)
        elapsed += dt
        if result.phase=="start" then stage("loading") end
        if player then total += dt end
        assert(total<120,"timeout: "..result.phase)
        if not native.available() then return end
        local ped = call("PLAYER::PLAYER_PED_ID","->h")
        if not native.handle_valid(ped) or call("DLC::GET_IS_LOADING_SCREEN_ACTIVE","->b")~=false
            or call("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS","->b")~=false then
            stable = 0
            assert(not player,"world changed")
            return
        end
        local mission = host.gameui.mission_flag()
        if mission~=false and not (mission==true and allowMission==true) then
            stable = 0
            assert(not player,"mission started")
            stage("waiting for free roam")
            return
        end
        if call("MISC::_GET_PAUSE_STATE_FLAGS","->b")~=false
            or not call("CAMERA::IS_SCREEN_FADED_IN","->b")
            or not call("CAMERA::IS_GAMEPLAY_CAM_RENDERING","->b") then
            stable = 0
            return
        end
        assert(not player or player==ped,"character changed")
        if not player then
            stable += dt
            if stable<3 then return end
            result.mission = mission
            player = ped
            local x,y,z = call("ENTITY::GET_ENTITY_COORDS","h,b->v3",ped,true)
            local pos, heading = buffer.create(16), buffer.create(4)
            local found = false
            -- A story save may resume indoors, outside the road query's search radius.
            for radius=0,80,20 do
                for i=0,(if radius==0 then 0 else 11) do
                    local angle = i*math.pi/6
                    if call("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING","v3,buf,buf,i32->b",
                        x+radius*math.cos(angle),y+radius*math.sin(angle),z,pos,heading,1) then
                        point = {x=buffer.readf32(pos,0),y=buffer.readf32(pos,4),
                            z=buffer.readf32(pos,8),heading=buffer.readf32(heading,0)}
                        local gap = (x-point.x)^2+(y-point.y)^2+(z-point.z)^2
                        if gap<100^2 and next(vehicles(true))==nil then
                            found = true
                            break
                        end
                    end
                end
                if found then break end
            end
            assert(found,"no empty road near player")
            call("STREAMING::REQUEST_MODEL","u64->",model)
            requested = true
            stage("model")
        elseif not previous then
            if not call("STREAMING::HAS_MODEL_LOADED","u64->b",model) then return end
            local existing = vehicles()
            local queued = call("VISE::_CREATE_VEHICLE","u64,v3,f32->i32",
                model,point.x,point.y,point.z+0.5,point.heading)
            if queued==0 then return end
            assert(queued==1,"vehicle request refused")
            previous = existing
            stage("spawn")
        elseif not cab then
            for car in vehicles() do
                if not previous[car] and call("VEHICLE::IS_VEHICLE_SEAT_FREE","h,i32->b",car,-1) then
                    cab = car
                    call("TASK::TASK_WARP_PED_INTO_VEHICLE","h,h,i32->",ped,cab,-1)
                    stage("driver")
                    break
                end
            end
        elseif not ride then
            if elapsed<3 or call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",cab,-1)~=ped then return end
            release()
            testRide()
            stage("order")
        else
            local before = ride.phase
            local command = if before=="home" or before=="offer" then "accept" else nil
            if before=="drive" then
                assert(ride.world.passengerSeat(ride.seat)==ride.seat and ride.seat~=nil,"seat lost")
                driving += dt
                if driving<2 then return end
            end
            local event, err = Ride.step(ride,ped,dt,command)
            assert(event~="error",tostring(err))
            assert(ride.phase~="home" and ride.phase~="cancel",tostring(ride.reason or ride.cancelReason))
            if ride.phase=="drive" then result.seat = ride.seat end
            if ride.phase=="checking" and ride.receipt then
                assert(driving>=2 and result.seat~=nil and result.paidOutside,"boarding or exit unconfirmed")
                assert(result.payments==1 and result.amount==ride.receipt.amount and ride.count==1
                    and #ride.history==1 and ride.income==result.amount,"settlement mismatch")
                stage("receipt")
                -- Leave the line from the receipt before the next offer.
                local stopped = Ride.step(ride,ped,0,"accept")
                assert(stopped~="error" and ride.phase=="home" and result.payments==1,"failed to go offline")
                finish("PASS","passenger seated, exited, one simulated payment")
                return
            else
                assert(result.payments==0,"early payment")
            end
            stage(ride.phase)
        end
    end
    host.on_tick(function(dt)
        if done then return end
        local ok, err = pcall(step,dt)
        if not done and (not ok or violation) then finish("FAIL",tostring(err)) end
    end)
end

return start
