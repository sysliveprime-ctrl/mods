-- VISE, build 1.0.2.1. Called on the script thread only.
-- Adapted from Ober Driver 0daacc6 (MIT, see media/yandaxi/Ober-LICENSE.txt).
local STOP_RADIUS = 16
local NO_ENTITY = string.rep("\0",16)
local required = {
    "PED::IS_PED_READY_TO_RENDER", "VISE::_REQUEST_MODEL_OUTFIT", "MISC::_RELEASE_OUTFIT_REQUEST", "MISC::_HAS_OUTFIT_REQUEST_LOADED",
    "INVENTORY::_APPLY_INVENTORY_ITEM_TO_PED", "ENTITY::RESET_ENTITY_ALPHA",
    "ENTITY::SET_ENTITY_VISIBLE",
    "VISE::_CREATE_PED", "PED::GET_CLOSEST_PED", "CAMERA::IS_SPHERE_VISIBLE",
    "STREAMING::REQUEST_MODEL", "STREAMING::HAS_MODEL_LOADED", "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED",
    "PATH::NAVMESH_REQUEST_PATH", "PATH::_NAVMESH_REQUESTED_PATH_QUERY_STATUS",
    "PATH::_NAVMESH_REQUESTED_PATH_WAYPOINTS_FOUND", "PATH::_NAVMESH_REQUESTED_PATH_NUM_WAYPOINTS",
    "PATH::_NAVMESH_REQUESTED_PATH_WAYPOINT_BY_INDEX", "PATH::_NAVMESH_CLEAR_REQUESTED_PATH",
    "ENTITY::DOES_ENTITY_EXIST", "ENTITY::IS_ENTITY_DEAD", "ENTITY::GET_ENTITY_SPEED",
    "ENTITY::GET_ENTITY_COORDS", "ENTITY::GET_ENTITY_FORWARD_VECTOR", "ENTITY::GET_ENTITY_MODEL",
    "ENTITY::IS_ENTITY_A_MISSION_ENTITY", "ENTITY::IS_ENTITY_VISIBLE", "ENTITY::IS_ENTITY_A_PED",
    "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "ENTITY::SET_PED_AS_NO_LONGER_NEEDED",
    "PLAYER::GET_PLAYER_WANTED_LEVEL", "PED::IS_PED_DEAD_OR_DYING", "PED::GET_VEHICLE_PED_IS_USING",
    "PED::IS_PED_IN_ANY_VEHICLE", "PED::IS_PED_A_PLAYER", "PED::IS_PED_HUMAN", "PED::IS_PED_ON_FOOT",
    "PED::IS_PED_IN_VEHICLE", "PED::IS_PED_SITTING_IN_VEHICLE", "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS",
    "VEHICLE::GET_PED_IN_VEHICLE_SEAT", "VEHICLE::IS_THIS_MODEL_A_CAR", "VEHICLE::IS_VEHICLE_DRIVEABLE",
    "VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS",
    "VEHICLE::IS_VEHICLE_SEAT_FREE", "VEHICLE::IS_SEAT_WARP_ONLY",
    "PATH::_SIMULATED_ROUTE_CREATE", "PATH::_SIMULATED_ROUTE_DELETE", "PATH::SIMULATED_ROUTE_IS_LOADED",
    "PATH::_SIMULATED_ROUTE_GET_COORD_AND_DIRECTION",
    "VISE::_START_GPS_ROUTE", "PATH::_STOP_ROUTE_IN_GPS_SLOT",
    "ITEMSETS::CREATE_ITEMSET", "ITEMSETS::DESTROY_ITEMSET", "ITEMSETS::GET_ITEMSET_SIZE",
    "ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "ENTITY::_GET_ENTITIES_NEAR_POINT",
    "MISC::_GET_PED_FROM_INDEXED_ITEM", "PATH::IS_POINT_ON_ROAD", "PATH::GET_SAFE_COORD_FOR_PED",
    "TASK::TASK_STAND_STILL", "TASK::CLEAR_PED_TASKS", "TASK::TASK_ENTER_VEHICLE",
    "TASK::TASK_LEAVE_VEHICLE", "TASK::TASK_FOLLOW_NAV_MESH_TO_COORD",
}

local function new(parts, host, dispatch)
    local native = host.native
    local call: (...any) -> ...any = native.call
    local world = {radius=STOP_RADIUS, entryTimeout=15, experimental=false}
    local function exists(h)
        return h ~= nil and native.handle_valid(h) and call("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true
    end

    local function position(h)
        local x,y,z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
        return {x=x, y=y, z=z}
    end

    local function optional(name,signature,...)
        if native.resolve then
            local resolved, available = pcall(native.resolve,name)
            if not resolved or not available then return nil end
        end
        local ok, value = pcall(call,name,signature,...)
        if ok and type(value)=="number" then return value end
        return nil
    end

    -- Gregorian day number, zero-based game month. Avoid a wall-clock
    -- fallback: pausing, sleeping and changing shifts must use game time.
    function world.gameMinute()
        local h = optional("CLOCK::GET_CLOCK_HOURS","->i32")
        local m = optional("CLOCK::GET_CLOCK_MINUTES","->i32")
        local d = optional("CLOCK::GET_CLOCK_DAY_OF_MONTH","->i32")
        local month = optional("CLOCK::GET_CLOCK_MONTH","->i32")
        local year = optional("CLOCK::GET_CLOCK_YEAR","->i32")
        if not (year and month and d and h and m) or year<1 or year>9999
            or month<0 or month>11 or d<1 or d>31 or h<0 or h>23 or m<0 or m>59
            or year%1~=0 or month%1~=0 or d%1~=0 or h%1~=0 or m%1~=0 then return nil end
        local leap = year%4==0 and (year%100~=0 or year%400==0)
        if d>({31,if leap then 29 else 28,31,30,31,30,31,31,30,31,30,31})[month+1] then return nil end
        local y = year - (if month<2 then 1 else 0)
        local days = 365*y+math.floor(y/4)-math.floor(y/100)+math.floor(y/400)
            +math.floor((153*((month+10)%12)+2)/5)+d-1
        return days*1440+h*60+m
    end

    local api = {
        host=host, native=native, position=position, exists=exists, optional=optional,
        noEntity=NO_ENTITY, distance=parts.dispatch.distance, samePair=parts.dispatch.samePair,
    }
    local vehicle = parts.vehicle(world, api)
    local account = parts.payments(world, native)
    local routes = parts.routes(world, api, vehicle, dispatch)
    local releasePassenger = parts.passenger(world, api, vehicle, routes, parts.models)

    function world.prepare(player, amount)
        for _, name in required do
            if not native.resolve(name) then
                host.log("[Yandaxi] missing ride native " .. name)
                return "offline"
            end
        end
        local reason = world.check(player, true)
        if reason then return reason end
        reason = account.prepare(amount)
        if reason then return reason end
        if not world.plan(position(vehicle.handle())) then return "road" end
        return nil
    end

    -- Sample only on transitions. A changed save can reuse old cab handles.
    function world.rideEvent(event,phase,seat,details,unsafe)
        local cab = vehicle.handle()
        local posText, speedText = "?", "?"
        local checked, valid = false, false
        if not unsafe then checked, valid = pcall(exists,cab) end
        if checked and valid then
            local ok, coords = pcall(function()
                local p = position(cab)
                return string.format("%.1f,%.1f,%.1f",p.x,p.y,p.z)
            end)
            if ok then posText = coords end
            local got, speed = pcall(call,"ENTITY::GET_ENTITY_SPEED","h->f32",cab)
            if got and type(speed)=="number" then speedText = string.format("%.2f",speed) end
        end
        if checked and valid and (event=="seat_missing" or event=="seat_found" or event=="cancel") then
            local ok,state=pcall(world.seatDetails,seat)
            if ok then details ..= " "..state end
        end
        host.log(string.format("[Yandaxi] ride %s %s phase=%s route=%s->%s seat=%s pos=%s mps=%s",
            event,details,phase,tostring(world.from),tostring(world.to),tostring(seat),posText,speedText))
    end

    local function release(stale)
        vehicle.release(stale)
        account.release()
        routes.release(stale)
        releasePassenger(stale)
    end
    function world.release() release(false) end
    function world.forget() release(true) end
    return world
end

-- Bind dependencies once at startup. Each new world owns independent resources.
return function(parts)
    return {
        dispatch=parts.dispatch.new,
        new=function(host, dispatch) return new(parts, host, dispatch) end,
    }
end
