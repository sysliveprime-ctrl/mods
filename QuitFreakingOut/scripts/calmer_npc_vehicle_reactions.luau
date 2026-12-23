-- Calmer NPC Vehicle Reactions for GTA VI 1.0.2.1 + VISE.
-- Briefly suppresses evasive dives for ambient pedestrians close to moving
-- traffic around the player, then restores each pedestrian's previous state.

local DISABLE_EVASIVE_DIVES_FLAG = 229 -- PCF_DisableEvasiveDives (VI 1.0.2.1)
local MIN_VEHICLE_SPEED = 2.5          -- metres per second
local VEHICLE_SCAN_RADIUS = 45.0
local PED_ACTIVATE_RADIUS = 8.5
local PED_RELEASE_RADIUS = 12.0
local SCAN_INTERVAL = 0.20
local MAX_VEHICLE_CANDIDATES = 120
local MAX_MOVING_VEHICLES = 12
local MAX_ITEMS_PER_SCAN = 2000

local function log(message: string)
    vise.log("calmer_npc_vehicle_reactions: " .. string.sub(message, 1, 220))
end

if not vise.native.available() then
    log("VISE natives unavailable; script idle")
    return
end

local function call(name: string, signature: string, ...: any)
    return pcall(vise.native.call, name, signature, ...)
end

local function distance_squared(ax: number, ay: number, az: number, bx: number, by: number, bz: number): number
    local dx, dy, dz = ax - bx, ay - by, az - bz
    return dx * dx + dy * dy + dz * dz
end

local activation_squared = PED_ACTIVATE_RADIUS * PED_ACTIVATE_RADIUS
local release_squared = PED_RELEASE_RADIUS * PED_RELEASE_RADIUS
local active_peds: { [string]: boolean } = {}
local itemset: string? = nil
local scan_elapsed = SCAN_INTERVAL
local mission_warning_shown = false

local function get_itemset(): string?
    if itemset ~= nil then
        local ok, valid = call("ITEMSETS::IS_ITEMSET_VALID", "u64->b", itemset)
        if ok and valid == true then
            return itemset
        end
        itemset = nil
    end

    local ok, created = call("ITEMSETS::CREATE_ITEMSET", "b->u64", true)
    if ok and type(created) == "string" then
        itemset = created
        return created
    end
    return nil
end

local function fill_near(x: number, y: number, z: number, radius: number, entity_type: number): number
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

local function entity_at(index: number): string?
    if itemset == nil then
        return nil
    end
    local ok_item, item = call("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,u64->u64", index, itemset)
    if not ok_item or type(item) ~= "string" then
        return nil
    end
    local ok_entity, entity = call("MISC::_GET_ENTITY_FROM_ITEM", "u64->h", item)
    if ok_entity and type(entity) == "string" and vise.native.handle_valid(entity) then
        return entity
    end
    return nil
end

local function restore_ped(ped: string, previous: boolean)
    if vise.native.handle_valid(ped) then
        call("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, DISABLE_EVASIVE_DIVES_FLAG, previous)
    end
end

local function restore_all()
    for ped, previous in pairs(active_peds) do
        restore_ped(ped, previous)
        active_peds[ped] = nil
    end
end

local function consider_ped(ped: string, vehicle_x: number, vehicle_y: number, vehicle_z: number, seen: { [string]: boolean })
    if not vise.native.handle_valid(ped) then
        return
    end

    local ok_player, is_player = call("PED::IS_PED_A_PLAYER", "h->b", ped)
    if not ok_player or is_player == true then
        return
    end

    local ok_mission, is_mission = call("ENTITY::IS_ENTITY_A_MISSION_ENTITY", "h->b", ped)
    if not ok_mission or is_mission == true then
        return
    end

    local ok_in_vehicle, in_vehicle = call("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, false, false, false)
    if not ok_in_vehicle or in_vehicle == true then
        return
    end

    local ok_pos, px, py, pz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not ok_pos then
        return
    end

    local distance = distance_squared(px, py, pz, vehicle_x, vehicle_y, vehicle_z)
    if distance > release_squared then
        return
    end

    local was_modified = active_peds[ped]
    if was_modified ~= nil then
        seen[ped] = true
        return
    end

    if distance <= activation_squared then
        local ok_flag, already_disabled = call("PED::GET_PED_CONFIG_FLAG", "h,i32->b", ped, DISABLE_EVASIVE_DIVES_FLAG)
        if ok_flag and already_disabled == false then
            local ok_set = call("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", ped, DISABLE_EVASIVE_DIVES_FLAG, true)
            if ok_set then
                active_peds[ped] = false
                seen[ped] = true
            end
        elseif ok_flag and already_disabled == true then
            -- This ped already had dives disabled; leave the existing setting alone.
            seen[ped] = true
        end
    end
end

local function scan_traffic_near_player()
    local ok_player, player_ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if not ok_player or type(player_ped) ~= "string" or not vise.native.handle_valid(player_ped) then
        restore_all()
        return
    end

    local ok_pos, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", player_ped, true)
    if not ok_pos then
        restore_all()
        return
    end

    local vehicle_count = fill_near(x, y, z, VEHICLE_SCAN_RADIUS, 2)
    local moving_vehicles: { string } = {}
    local candidate_limit = math.min(vehicle_count, MAX_VEHICLE_CANDIDATES)
    for index = 0, candidate_limit - 1 do
        local vehicle = entity_at(index)
        if vehicle ~= nil then
            local ok_speed, speed = call("ENTITY::GET_ENTITY_SPEED", "h->f32", vehicle)
            if ok_speed and type(speed) == "number" and speed >= MIN_VEHICLE_SPEED then
                table.insert(moving_vehicles, vehicle)
                if #moving_vehicles >= MAX_MOVING_VEHICLES then
                    break
                end
            end
        end
    end

    local seen: { [string]: boolean } = {}
    for _, vehicle in ipairs(moving_vehicles) do
        local ok_vehicle_pos, vx, vy, vz = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", vehicle, true)
        if ok_vehicle_pos then
            local ped_count = fill_near(vx, vy, vz, PED_RELEASE_RADIUS, 1)
            for index = 0, ped_count - 1 do
                local ped = entity_at(index)
                if ped ~= nil then
                    consider_ped(ped, vx, vy, vz, seen)
                end
            end
        end
    end

    for ped, previous in pairs(active_peds) do
        if not seen[ped] then
            restore_ped(ped, previous)
            active_peds[ped] = nil
        end
    end
end

log("loaded; softens evasive dives near moving traffic")

vise.on_tick(function(dt: number)
    if not vise.native.available() then
        return
    end

    scan_elapsed += if dt > 0 and dt < 1 then dt else (1.0 / 60.0)
    if scan_elapsed < SCAN_INTERVAL then
        return
    end
    scan_elapsed = 0.0

    -- Pause during missions. If the mission-state native cannot be read,
    -- suspend changes rather than touching a potentially scripted scene.
    local ok_mission, mission_active = call("VISE::_IS_MISSION_ACTIVE", "->b")
    if not ok_mission or type(mission_active) ~= "boolean" or mission_active then
        restore_all()
        if not mission_warning_shown then
            log("mission active or state unavailable; reactions left untouched")
            mission_warning_shown = true
        end
        return
    end
    mission_warning_shown = false

    scan_traffic_near_player()
end)

vise.on_unload(function(_reason: string)
    restore_all()
    if itemset ~= nil then
        call("ITEMSETS::DESTROY_ITEMSET", "u64->", itemset)
        itemset = nil
    end
end)
