-- Panic Spread v1.1: when someone runs away in panic, people right next to them run too, in the
-- same direction.
--
-- That is all it does. The game decides who panics and why; this script does not listen for
-- shots, stop what people are doing, or steer them afterwards. Each person gets one order.
--
-- Cops, armed peds, mission characters, animals and people in vehicles are left alone.
-- It only sees the peds closest to the player (about 23, a limit of the game).
-- To switch it off, move this file out of the scripts folder.

local CONFIG = {
    spread_m = 12.0, -- how close someone must be to a panicking person to join in
    spread_steps = 3, -- 1: only people next to the first runner; 2: also people next to those
    run_m = 40.0, -- how far people who join in run
    run_speed = 3.0, -- 2 = run, 3 = sprint
    running_mps = 1.5, -- someone must really be moving this fast before others follow
    scan_s = 0.5, -- how often it looks around
    max_new = 3, -- most people who join in per look
    max_active = 20, -- most people running because of this script at once
    active_s = 10.0, -- how long someone who joined in counts as running
    rest_s = 20.0, -- how long before the same person can join in again
    debug_log = true, -- writes a short summary to vise.log
}

local ARRAY_HEADER = 0x28
local HANDLE_SIZE = 0x10
local ARRAY_MAX = 64
local NO_ENTITY = string.rep("\0", 16)

type Runner = { x: number, y: number, dx: number, dy: number, step: number }
type Follower = { step: number, active_until: number, rest_until: number }

local clock = 0.0
local next_scan = 0.0
local followers: { [string]: Follower } = {}
local joined = 0
local no_spot = 0
local next_log = 0.0

local function log(text: string)
    vise.log("panic-spread: " .. text)
end

local function valid(h: any): boolean
    return type(h) == "string" and vise.native.handle_valid(h)
end

local function call(name: string, sig: string, ...): (boolean, ...any)
    return pcall(vise.native.call, name, sig, ...)
end

-- True only when the call works and answers `wanted`; a failed check never counts.
local function is(name: string, h: string, wanted: boolean): boolean
    local ok, answer = call(name, "h->b", h)
    return ok and answer == wanted
end

local function speed_of(h: string): number
    local ok, speed = call("ENTITY::GET_ENTITY_SPEED", "h->f32", h)
    return if ok and type(speed) == "number" then speed else 0.0
end

-- An unarmed civilian on foot who is alive and not part of a mission.
local function is_civilian(h: string): boolean
    if
        not is("ENTITY::DOES_ENTITY_EXIST", h, true)
        or not is("ENTITY::IS_ENTITY_DEAD", h, false)
        or not is("PED::IS_PED_HUMAN", h, true)
        or not is("PED::_IS_PED_A_COP", h, false)
        or not is("ENTITY::IS_ENTITY_A_MISSION_ENTITY", h, false)
    then
        return false
    end
    local ok_armed, armed = call("WEAPON::IS_PED_ARMED", "h,i32->b", h, 7)
    local ok_vehicle, vehicle = call("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", h, false)
    return ok_armed and armed == false and ok_vehicle and not valid(vehicle)
end

-- The peds closest to the player. The game hands out a pointer to an array that only lives for
-- this tick: u32 count at +0x08, u32 element size at +0x10, 16-byte handles from +0x28.
-- vise.memory.read returns nil for a bad address instead of crashing.
local function peds_near(player: string): { string }
    local list: { string } = {}
    local out = buffer.create(1024)
    if not call("PED::GET_PED_NEARBY_PEDS", "h,buf,i32->", player, out, -1) then
        return list
    end
    local address = buffer.readu32(out, 0) + buffer.readu32(out, 4) * 4294967296
    local head = if address ~= 0 then vise.memory.read(address, ARRAY_HEADER) else nil
    if head == nil or buffer.readu32(head, 0x10) ~= HANDLE_SIZE then
        return list
    end
    local count = math.min(buffer.readu32(head, 0x08), ARRAY_MAX)
    local items = if count > 0 then vise.memory.read(address + ARRAY_HEADER, count * HANDLE_SIZE) else nil
    if items == nil then
        return list
    end
    for i = 0, count - 1 do
        local h = buffer.readstring(items, i * HANDLE_SIZE, HANDLE_SIZE)
        if valid(h) and h ~= player then
            table.insert(list, h)
        end
    end
    return list
end

-- Sends a ped once to a walkable point in the direction the runner is heading.
local function follow(ped: string, x: number, y: number, z: number, runner: Runner): boolean
    local ok, nx, ny, nz = call(
        "PATH::_FIND_CLOSEST_NAVMESH_POINT",
        "v3,f32,i32->v3",
        x + runner.dx * CONFIG.run_m,
        y + runner.dy * CONFIG.run_m,
        z,
        10.0,
        0
    )
    if not ok or type(nx) ~= "number" or type(ny) ~= "number" or type(nz) ~= "number" then
        return false
    end
    -- The point must really lie that way; otherwise the ped is left to the game.
    local ahead = (nx - x) * runner.dx + (ny - y) * runner.dy
    if ahead < CONFIG.run_m * 0.5 or ahead > CONFIG.run_m * 1.5 then
        return false
    end
    local sent = call(
        "TASK::TASK_GO_TO_COORD_ANY_MEANS",
        "h,v3,f32,h,b,u32,f32->",
        ped, nx, ny, nz, CONFIG.run_speed, NO_ENTITY, false, 0, -1.0
    )
    return sent
end

local function look_around(player: string)
    local active = 0
    for h, f in pairs(followers) do
        if clock >= f.rest_until then
            followers[h] = nil
        elseif clock < f.active_until then
            active += 1
        end
    end

    -- Who is running in panic, and who is just standing or walking nearby?
    local runners: { Runner } = {}
    local calm: { { ped: string, x: number, y: number, z: number } } = {}
    for _, h in ipairs(peds_near(player)) do
        local f = followers[h]
        local joined_in = f ~= nil and clock < f.active_until
        local fleeing = joined_in or is("PED::IS_PED_FLEEING", h, true)
        if is_civilian(h) then
            local ok, x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
            if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then
                if fleeing then
                    local step = if f ~= nil and joined_in then f.step else 0
                    if step < CONFIG.spread_steps and speed_of(h) >= CONFIG.running_mps then
                        local ok_f, fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", h)
                        if ok_f and type(fx) == "number" and type(fy) == "number" then
                            local length = math.sqrt(fx * fx + fy * fy)
                            if length > 0.01 then
                                table.insert(runners, { x = x, y = y, dx = fx / length, dy = fy / length, step = step })
                            end
                        end
                    end
                elseif f == nil then
                    table.insert(calm, { ped = h, x = x, y = y, z = z })
                end
            end
        end
    end

    local new = 0
    for _, c in ipairs(calm) do
        if new >= CONFIG.max_new or active + new >= CONFIG.max_active then
            break
        end
        local nearest: Runner? = nil
        local best = CONFIG.spread_m
        for _, r in ipairs(runners) do
            local distance = math.sqrt((r.x - c.x) ^ 2 + (r.y - c.y) ^ 2)
            if distance <= best then
                nearest = r
                best = distance
            end
        end
        if nearest ~= nil then
            if follow(c.ped, c.x, c.y, c.z, nearest) then
                followers[c.ped] = {
                    step = nearest.step + 1,
                    active_until = clock + CONFIG.active_s,
                    rest_until = clock + CONFIG.rest_s,
                }
                new += 1
            else
                no_spot += 1
            end
        end
    end
    joined += new
end

vise.on_tick(function(dt: number)
    clock += math.clamp(dt, 0.0, 0.25)
    if clock < next_scan or not vise.native.available() then
        return
    end
    next_scan = clock + CONFIG.scan_s

    local ok, player = call("PLAYER::PLAYER_PED_ID", "->h")
    if ok and valid(player) then
        look_around(player)
    end

    if CONFIG.debug_log and clock >= next_log then
        next_log = clock + 5.0
        if joined + no_spot > 0 then
            log(string.format("%d joined in, %d had nowhere to run that way", joined, no_spot))
            joined, no_spot = 0, 0
        end
    end
end)

log("v1.1 loaded")
