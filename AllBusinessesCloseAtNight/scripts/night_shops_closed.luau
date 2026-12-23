-- Night Shops Closed for GTA VI 1.0.2.1 + VISE.
-- Closes non-bar businesses from 22:00 through 05:59, except gas stations,
-- gyms, and mapped nightclubs.
-- Vice City and Vice Beach bars stay open through 02:59 and close at 03:00.
-- Clears ambient peds in the immediate storefront area while non-gas locations are closed.

local Locations = require("night_shops_locations")

local NIGHT_START_HOUR = 22
local NIGHT_END_HOUR = 6
local CITY_BAR_CLOSE_HOUR = 3
local BUSINESS_SCAN_RADIUS = 18.0
-- Start working on a location before it is immediately beside the player.
local BUSINESS_NEAR_PLAYER = 100.0
local GAS_NEAR_PLAYER = 25.0
local VACANT_RADIUS = 8.0
local VACANT_PED_SCAN_RADIUS = 30.0
local MAX_LIGHT_OBJECTS_PER_SCAN = 64
local GAS_EXCLUSION_RADIUS = 25.0
-- Protect a full gym/nightclub campus, including its streamed interior assets.
local ALWAYS_OPEN_PROTECTION_RADIUS = 40.0
local CLEAR_AREA_PROTECTION_RADIUS = ALWAYS_OPEN_PROTECTION_RADIUS + VACANT_RADIUS
local SCAN_INTERVAL = 0.12
local MAX_ITEMS_PER_SCAN = 2000
local entity_type = 3

-- Hash64 model keys for public street, path, and roadway lights. This extra
-- guard keeps them untouched even if the game incorrectly gives one an MLO
-- room key while it sits beside a shop.
local PUBLIC_LIGHT_MODELS: { [string]: boolean } = {
    ["0x6EF495CAE5017FD8"] = true, ["0x69D60E9E57F91FB0"] = true,
    ["0x32A76FED02AF0597"] = true, ["0x23E87B3F90BD52AE"] = true,
    ["0x071B24019A501F24"] = true, ["0xCAE8C5C9360B9945"] = true,
    ["0x1C9D6F44BEEE5478"] = true, ["0x529AF4942EDE1C7A"] = true,
    ["0xAAA54059ED2E2F5C"] = true, ["0x4F0026793E414AEC"] = true,
    ["0x0029240B6BD0D6A0"] = true, ["0x87467B2C4733A44D"] = true,
    ["0x9AAA42E082112333"] = true, ["0x5E3EDB38D2D555C5"] = true,
    ["0xFC0D8BDE81B7F976"] = true, ["0xF667188EF9B85261"] = true,
    ["0xAB1DA01557B798EB"] = true, ["0x731E4408BCE0CB3D"] = true,
    ["0xD80F0FCCF8C5B242"] = true, ["0x49A4108A9676F0CA"] = true,
    ["0x8BCCDD601A38E417"] = true, ["0x080CD9506D361DBD"] = true,
    ["0xC9007709A41E306B"] = true, ["0xC42118C798B8CCBB"] = true,
    ["0x56F2929D909094D4"] = true, ["0xB808F46919D31A63"] = true,
    ["0xD1DB8AC169F66C35"] = true, ["0xC8A70C6610571E25"] = true,
    ["0x7B234DC7CF90941D"] = true, ["0x7FF693F93DA4F46D"] = true,
    -- Roadway/path lights and a pole-mounted floodlight.
    ["0x29E8FD2101CA5D3A"] = true, ["0x6F3F4E2D25651FF1"] = true,
    ["0xEA4FC1EA95D2EE19"] = true, ["0x46B716E1AF917ECF"] = true,
    ["0x16F0DC241556FA19"] = true, ["0x27CACD931528B9C8"] = true,
}

local function log(message: string)
    vise.log("night_shops_closed: " .. string.sub(message, 1, 220))
end

if not vise.native.available() then
    log("VISE natives unavailable; script idle")
    return
end

log("loaded; gas stations, gyms, and nightclubs stay open; mission failsafe active")

local function call(name: string, signature: string, ...: any)
    return pcall(vise.native.call, name, signature, ...)
end

local function distance_squared(ax: number, ay: number, az: number, bx: number, by: number, bz: number): number
    local dx, dy, dz = ax - bx, ay - by, az - bz
    return dx * dx + dy * dy + dz * dz
end

local gas_exclusion_squared = GAS_EXCLUSION_RADIUS * GAS_EXCLUSION_RADIUS
local function coordinate_key(x: number, y: number, z: number): string
    return string.format("%.1f:%.1f:%.1f", x, y, z)
end

local function near_gas_station(x: number, y: number, z: number): boolean
    for _, station in ipairs(Locations.gas) do
        if distance_squared(x, y, z, station[1], station[2], station[3]) <= gas_exclusion_squared then
            return true
        end
    end
    return false
end

local city_bar_points: { [string]: boolean } = {}
for _, bar in ipairs(Locations.bars) do
    city_bar_points[coordinate_key(bar[1], bar[2], bar[3])] = true
end

local gym_points: { [string]: boolean } = {}
for _, gym in ipairs(Locations.gyms) do
    gym_points[coordinate_key(gym[1], gym[2], gym[3])] = true
end

local nightclub_points: { [string]: boolean } = {}
for _, nightclub in ipairs(Locations.nightclubs) do
    nightclub_points[coordinate_key(nightclub[1], nightclub[2], nightclub[3])] = true
end

-- Keep separate scan points for active restoration. The nightclub data also
-- includes associated bar/food markers which can map to separate doors.
local always_open_points: { { number } } = {}
local always_open_keys: { [string]: number } = {}
local function add_always_open_point(point: { number }, unlock_doors: boolean)
    local key = coordinate_key(point[1], point[2], point[3])
    local existing_index = always_open_keys[key]
    if existing_index ~= nil then
        if unlock_doors then
            always_open_points[existing_index][4] = 1
        end
        return
    end
    table.insert(always_open_points, { point[1], point[2], point[3], if unlock_doors then 1 else 0, 0 })
    always_open_keys[key] = #always_open_points
end
for _, gym in ipairs(Locations.gyms) do
    add_always_open_point(gym, true)
end
for _, nightclub in ipairs(Locations.nightclubs) do
    add_always_open_point(nightclub, true)
end

local always_open_protection_squared = ALWAYS_OPEN_PROTECTION_RADIUS * ALWAYS_OPEN_PROTECTION_RADIUS
local clear_area_protection_squared = CLEAR_AREA_PROTECTION_RADIUS * CLEAR_AREA_PROTECTION_RADIUS
local always_open_anchor_count = #always_open_points

-- Include every mapped business marker near a gym/club as a light-restoration
-- point. Some facilities have separate entrance, lobby, and interior markers.
-- These extra points restore lights but don't unlock neighboring businesses.
for _, business in ipairs(Locations.businesses) do
    local near_anchor = false
    for index = 1, always_open_anchor_count do
        local anchor = always_open_points[index]
        if distance_squared(business[1], business[2], business[3], anchor[1], anchor[2], anchor[3]) <= always_open_protection_squared then
            near_anchor = true
            break
        end
    end
    if near_anchor then
        add_always_open_point(business, false)
    end
end

local function near_always_open_location(x: number, y: number, z: number, radius_squared: number): boolean
    for index = 1, always_open_anchor_count do
        local point = always_open_points[index]
        if distance_squared(x, y, z, point[1], point[2], point[3]) <= radius_squared then
            return true
        end
    end
    return false
end

-- Exact gym/nightclub points are omitted from closure targets. A second
-- spatial guard below protects their nearby doors, peds, and interior lights.
-- Other targets store {x, y, z, is_city_bar}; urban bars close at 03:00.
local targets: { { number } } = {}
for _, business in ipairs(Locations.businesses) do
    local key = coordinate_key(business[1], business[2], business[3])
    if not gym_points[key] and not nightclub_points[key] then
        local is_city_bar = city_bar_points[key]
        table.insert(targets, { business[1], business[2], business[3], if is_city_bar then 1 else 0 })
    end
end

local set_handle: any = nil
local function get_itemset(): any
    if set_handle ~= nil then
        local ok, valid = call("ITEMSETS::IS_ITEMSET_VALID", "u64->b", set_handle)
        if ok and valid == true then
            return set_handle
        end
    end
    local ok, handle = call("ITEMSETS::CREATE_ITEMSET", "b->u64", true)
    if ok and type(handle) == "string" then
        set_handle = handle
        return handle
    end
    return nil
end

local function fill_near(x: number, y: number, z: number, radius: number): number
    local handle = get_itemset()
    if handle == nil then
        return 0
    end
    call("ITEMSETS::_CLEAR_ITEMSET", "u64->", handle)
    call("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,u64,i32->i32", x, y, z, radius, handle, entity_type)
    local ok, size = call("ITEMSETS::GET_ITEMSET_SIZE", "u64->i32", handle)
    if ok and type(size) == "number" and size > 0 then
        return math.min(size, MAX_ITEMS_PER_SCAN)
    end
    return 0
end

local function fill_near_type(x: number, y: number, z: number, radius: number, kind: number): number
    local handle = get_itemset()
    if handle == nil then
        return 0
    end
    call("ITEMSETS::_CLEAR_ITEMSET", "u64->", handle)
    call("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,u64,i32->i32", x, y, z, radius, handle, kind)
    local ok, size = call("ITEMSETS::GET_ITEMSET_SIZE", "u64->i32", handle)
    if ok and type(size) == "number" and size > 0 then
        return math.min(size, MAX_ITEMS_PER_SCAN)
    end
    return 0
end

local function entity_at(index: number): string?
    if set_handle == nil then
        return nil
    end
    local ok, item = call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,u64->u64", index, set_handle)
    if not ok or type(item) ~= "string" then
        return nil
    end
    local ok_entity, entity = call("MISC::_GET_ENTITY_FROM_ITEM", "u64->h", item)
    if ok_entity and type(entity) == "string" and vise.native.handle_valid(entity) then
        return entity
    end
    return nil
end

local function remove_nearby_shop_peds(x: number, y: number, z: number)
    local count = fill_near_type(x, y, z, VACANT_PED_SCAN_RADIUS, 1)
    for index = 0, count - 1 do
        local ped = entity_at(index)
        if ped ~= nil then
            local ok_player, is_player = call("PED::IS_PED_A_PLAYER", "h->b", ped)
            local ok_mission_entity, is_mission_entity = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped)
            if ok_player and is_player ~= true and ok_mission_entity and is_mission_entity ~= true then
                local ok_pos, px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
                if ok_pos and distance_squared(px, py, pz, x, y, z) <= VACANT_PED_SCAN_RADIUS * VACANT_PED_SCAN_RADIUS
                    and not near_gas_station(px, py, pz)
                    and not near_always_open_location(px, py, pz, always_open_protection_squared) then
                    local ok_interior, interior_id = call("INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", px, py, pz)
                    if ok_interior and type(interior_id) == "number" and interior_id > 0 then
                        call("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
                        local ped_buffer = buffer.create(16)
                        buffer.writestring(ped_buffer, 0, ped, 16)
                        pcall(vise.native.call, "PED::DELETE_PED", "buf->", ped_buffer)
                    end
                end
            end
        end
    end
end

local door_cache: { [string]: any } = {}
local function door_from_entity(entity: string): any
    local cached = door_cache[entity]
    if cached ~= nil then
        return if cached == false then nil else cached
    end
    local ok_object, is_object = call("ENTITY::IS_ENTITY_AN_OBJECT", "h->b", entity)
    if not ok_object or is_object ~= true then
        return nil
    end
    local ok_door, is_door = call("OBJECT::_IS_PROP_A_DOOR", "h->b", entity)
    if not ok_door or is_door ~= true then
        return nil
    end
    local ok_id, door_id = call("OBJECT::_GET_DOOR_FROM_ENTITY", "h->u64", entity)
    if ok_id and type(door_id) == "string" and door_id ~= "0x0000000000000000" then
        door_cache[entity] = door_id
        return door_id
    end
    return nil
end

local changed: { [string]: any } = {}
local function unlock_door(door_id: any)
    local key = tostring(door_id)
    call("OBJECT::_REQUEST_SET_DOOR_FLAGS", "u64,b,i32,i32,i32->", door_id, true, 1, 0, 0)
    call("OBJECT::_SET_DOOR_LOCK_STATE", "u64,i32->", door_id, 0)
    changed[key] = nil
end

local function close_and_lock(door_id: any)
    local key = tostring(door_id)
    local ok_locked, locked = call("OBJECT::_IS_LOCKED_DOOR", "u64->b", door_id)
    if not ok_locked or locked == true then
        return
    end
    -- Close the leaf first, then request the lock through the game's door system.
    call("OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32->", door_id, 0.0, false, 2)
    call("OBJECT::_REQUEST_SET_DOOR_FLAGS", "u64,b,i32,i32,i32->", door_id, true, 1, 1, 0)
    call("OBJECT::_SET_DOOR_LOCK_STATE", "u64,i32->", door_id, 1)
    changed[key] = door_id
end

local function restore_changed()
    local restored = 0
    for key, door_id in pairs(changed) do
        unlock_door(door_id)
        restored += 1
        if restored >= 8 then
            break
        end
    end
end

local active = false
local mission_suspended = false
local mission_guard_warned = false
local elapsed = 0.0
local scan_elapsed = 0.0
local target_cursor = 0
local gas_cursor = 0
local selected: { { number } } = {}
local next_refresh = 0.0
local cache_age = 0.0
local last_status = ""

local function make_nearby_targets(px: number, py: number, pz: number)
    local nearby: { { number } } = {}
    local limit_squared = BUSINESS_NEAR_PLAYER * BUSINESS_NEAR_PLAYER
    for _, point in ipairs(targets) do
        local d2 = distance_squared(px, py, pz, point[1], point[2], point[3])
        if d2 <= limit_squared and not near_gas_station(point[1], point[2], point[3]) then
            table.insert(nearby, { d2, point[1], point[2], point[3], point[4] or 0 })
        end
    end
    table.sort(nearby, function(a, b) return a[1] < b[1] end)
    local previous = selected
    selected = {}
    local count = math.min(#nearby, 48)
    for i = 1, count do
        local x, y, z, is_city_bar = nearby[i][2], nearby[i][3], nearby[i][4], nearby[i][5]
        local light_cursor = 0
        for _, old in ipairs(previous) do
            if old[1] == x and old[2] == y and old[3] == z and old[4] == is_city_bar then
                light_cursor = old[5] or 0
                break
            end
        end
        selected[i] = { x, y, z, is_city_bar, light_cursor }
    end
end

local function scan_business(
    point: { number },
    closing: boolean,
    manage_lights: boolean,
    unlock: boolean,
    allow_protected_open: boolean
)
    local x, y, z = point[1], point[2], point[3]
    if closing then
        -- The engine clears ambient peds, then remove any remaining non-player
        -- shop peds (for example a worker held in a scenario). Suppress the
        -- broad native clear if its radius could overlap an always-open site.
        if not near_always_open_location(x, y, z, clear_area_protection_squared) then
            call("MISC::CLEAR_AREA_OF_PEDS", "v3,f32,b,b,b->", x, y, z, VACANT_RADIUS, true, false, false)
        end
        remove_nearby_shop_peds(x, y, z)
    end
    local radius = BUSINESS_SCAN_RADIUS
    local count = fill_near(x, y, z, radius)
    if count >= 250 then
        radius = 12.0
        count = fill_near(x, y, z, radius)
    end
    if count >= 250 then
        radius = 8.0
        count = fill_near(x, y, z, radius)
    end
    local light_start = if count > 0 then (point[5] or 0) % count else 0
    local light_batch = math.min(count, MAX_LIGHT_OBJECTS_PER_SCAN)
    for index = 0, count - 1 do
        local entity = entity_at(index)
        if entity ~= nil then
            local ok_pos, ex, ey, ez = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", entity, true)
            local protected = if ok_pos then near_always_open_location(ex, ey, ez, always_open_protection_squared) else false
            local action_allowed = if allow_protected_open then protected else not protected
            if ok_pos and distance_squared(ex, ey, ez, x, y, z) <= radius * radius
                and action_allowed
                and (not closing or not near_gas_station(ex, ey, ez)) then
                if manage_lights and not near_gas_station(ex, ey, ez) and ((index - light_start + count) % count) < light_batch then
                    local ok_interior, interior_id = call("INTERIOR::GET_INTERIOR_AT_COORDS", "v3->i32", ex, ey, ez)
                    local ok_room, room_key = call("INTERIOR::GET_ROOM_KEY_FROM_ENTITY", "h->u32", entity)
                    local is_interior_light = ok_interior and type(interior_id) == "number" and interior_id > 0
                        and ok_room and type(room_key) == "number" and room_key ~= 0
                    if is_interior_light then
                        local ok_model, model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", entity)
                        local model_key = if ok_model and type(model) == "string" then string.upper(model) else ""
                        if not PUBLIC_LIGHT_MODELS[model_key] then
                            -- Never write a default intensity to exterior objects: doing so
                            -- can dim shared street lighting near a closed storefront.
                            local intensity = if closing then 0.0 else 1.0
                            call("GRAPHICS::_SET_LIGHTS_INTENSITY_FOR_ENTITY", "h,f32->", entity, intensity)
                        end
                    end
                end
                local door_id = door_from_entity(entity)
                if door_id ~= nil then
                    if closing then
                        close_and_lock(door_id)
                    elseif unlock then
                        unlock_door(door_id)
                        if allow_protected_open then
                            -- Reopen leaves a previous mod version closed,
                            -- not just clear their lock state.
                            call("OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32->", door_id, 1.0, false, 2)
                        end
                    end
                end
            end
        end
    end
    if manage_lights and count > 0 then
        point[5] = (light_start + light_batch) % count
    end
end

local always_open_cursor = 0
local function scan_nearby_always_open(px: number, py: number, pz: number)
    local nearby: { { number } } = {}
    local limit_squared = BUSINESS_NEAR_PLAYER * BUSINESS_NEAR_PLAYER
    for index, point in ipairs(always_open_points) do
        local d2 = distance_squared(px, py, pz, point[1], point[2], point[3])
        if d2 <= limit_squared then
            table.insert(nearby, { d2, index })
        end
    end
    table.sort(nearby, function(a, b) return a[1] < b[1] end)
    if #nearby == 0 then
        return
    end

    always_open_cursor = always_open_cursor % #nearby + 1
    local point_index = nearby[always_open_cursor][2]
    local point = always_open_points[point_index]
    scan_business(point, false, true, point[4] == 1, true)
end

vise.on_tick(function(dt: number)
    if not vise.native.available() then
        return
    end
    local step_dt = if dt > 0 and dt < 1 then dt else (1.0 / 60.0)
    elapsed += step_dt
    scan_elapsed += step_dt
    cache_age += if dt > 0 and dt < 1 then dt else (1.0 / 60.0)
    if cache_age >= 90.0 then
        door_cache = {}
        cache_age = 0.0
    end

    local ok_hour, hour = call("CLOCK::GET_CLOCK_HOURS", "->i32")
    if not ok_hour or type(hour) ~= "number" then
        return
    end

    -- VISE exposes the game's mission flag through this native. If it is not
    -- readable, fail closed: do not let shop cleanup touch a mission scene.
    local ok_mission, mission_active = call("VISE::_IS_MISSION_ACTIVE", "->b")
    local mission_state_known = ok_mission and type(mission_active) == "boolean"
    if not mission_state_known then
        mission_active = true
        if not mission_guard_warned then
            log("mission state unavailable; shop changes safely suspended")
            mission_guard_warned = true
        end
    else
        mission_guard_warned = false
    end

    local is_night = hour >= NIGHT_START_HOUR or hour < NIGHT_END_HOUR
    if is_night ~= active then
        active = is_night
        last_status = if active then "night: closing businesses; gyms/nightclubs stay open" else "day: restoring changed doors"
        log(last_status)
        if not active then
            selected = {}
        end
    end

    if mission_active then
        if not mission_suspended then
            mission_suspended = true
            selected = {}
            next_refresh = 0.0
            log("mission active; shop closures suspended and nearby interiors restoring")
        end
        if scan_elapsed < SCAN_INTERVAL then
            return
        end
        scan_elapsed = 0.0

        local ok_ped, ped = call("PLAYER::PLAYER_PED_ID", "->h")
        if not ok_ped or type(ped) ~= "string" or not vise.native.handle_valid(ped) then
            return
        end
        local ok_pos, px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
        if not ok_pos then
            return
        end

        -- Undo this mod's door locks and restore streamed interiors gradually
        -- so entering a mission near a shop does not inherit its shutdown state.
        restore_changed()
        if elapsed >= next_refresh or #selected == 0 then
            make_nearby_targets(px, py, pz)
            next_refresh = elapsed + 1.0
        end
        if #selected > 0 then
            target_cursor = target_cursor % #selected + 1
            scan_business(selected[target_cursor], false, true, false, false)
        end
        return
    elseif mission_suspended then
        mission_suspended = false
        selected = {}
        next_refresh = 0.0
        log("mission ended; shop schedule resumed")
    end

    if not active then
        restore_changed()
    end
    if scan_elapsed < SCAN_INTERVAL then
        return
    end
    scan_elapsed = 0.0

    local ok_ped, ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ok_ped or type(ped) ~= "string" or not vise.native.handle_valid(ped) then
        return
    end
    local ok_pos, px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not ok_pos then
        return
    end
    if elapsed >= next_refresh or #selected == 0 then
        make_nearby_targets(px, py, pz)
        next_refresh = elapsed + 1.0
    end
    if #selected > 0 then
        target_cursor = target_cursor % #selected + 1
        local point = selected[target_cursor]
        local is_city_bar = point[4] == 1
        local city_bars_closed = hour >= CITY_BAR_CLOSE_HOUR and hour < NIGHT_END_HOUR
        local closing = active and (not is_city_bar or city_bars_closed)
        scan_business(point, closing, true, false, false)
    end

    -- Keep gas stations open, including doors an earlier version may have locked.
    gas_cursor = gas_cursor % #Locations.gas + 1
    local station = Locations.gas[gas_cursor]
    if distance_squared(px, py, pz, station[1], station[2], station[3]) <= GAS_NEAR_PLAYER * GAS_NEAR_PLAYER then
        scan_business(station, false, false, true, false)
    end

    -- Explicitly keep nearby gyms/nightclubs restored and unlocked at all
    -- hours, including doors/light settings left behind by earlier mod versions.
    scan_nearby_always_open(px, py, pz)
end)


