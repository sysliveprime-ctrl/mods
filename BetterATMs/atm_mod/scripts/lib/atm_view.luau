--!strict
-- Where the camera goes at an ATM: copied from the stock ATM once it has been
-- seen at that model, else as built in below.
-- Reads only. Call inside vise.on_tick.

local View = {}

local SCREEN_BONE = 0x207A08BB -- joaat("screen")
local ZYX = 2

-- Metres from the screen's middle (back towards the player, up, to the right),
-- pitch and turn in radians, and the field of view in degrees.
export type Spot = { back: number, up: number, side: number, pitch: number, turn: number, fov: number }
export type Place = { x: number, y: number, z: number, fx: number, fy: number, heading: number, model: string }

-- As the stock ATM's own camera was at two models; the first does for the others.
local DEFAULT: Spot = { back = 0.3683, up = 0.1561, side = 0, pitch = -0.4010, turn = 0, fov = 48.35 } -- 0x12A9C71EF5A236F6
local KNOWN: { [string]: Spot } = {
    ["0xFE7B62C0C593BF6A"] = { back = 0.3690, up = 0.1544, side = 0, pitch = -0.3964, turn = 0, fov = 48.35 }, -- vise-validate: model-hash
}

local function call(name: string, sig: string, ...: any): ...any
    local result = { pcall(vise.native.call, name, sig, ...) }
    if not result[1] then
        return nil
    end
    return table.unpack(result, 2)
end

local function wrap(a: number): number
    return (a + math.pi) % (2 * math.pi) - math.pi
end

-- The game's handle for an ATM id sent by the plugin.
function View.handle(id: string): string?
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    if type(ped) ~= "string" then
        return nil
    end
    -- A handle is two 64-bit halves; the first is the same for every entity.
    local atm = string.sub(ped, 1, 8) .. string.pack("<I4I4", tonumber(string.sub(id, 11, 18), 16) :: number,
        tonumber(string.sub(id, 3, 10), 16) :: number)
    return if call("ENTITY::DOES_ENTITY_EXIST", "h->b", atm) == true then atm else nil
end

-- Where an ATM's screen is and which way the ATM faces (into its wall).
function View.place(atm: string): Place?
    local bone = call("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", atm, SCREEN_BONE)
    if type(bone) ~= "number" or bone < 0 then
        return nil
    end
    local x, y, z = call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", atm, bone)
    local fx, fy = call("ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", atm)
    if type(z) ~= "number" or type(fy) ~= "number" then
        return nil
    end
    local flat = math.max(0.001, math.sqrt(fx * fx + fy * fy))
    fx, fy = fx / flat, fy / flat
    local model = call("ENTITY::GET_ENTITY_MODEL", "h->u64", atm)
    return { x = x, y = y, z = z, fx = fx, fy = fy, heading = math.atan2(-fx, fy), model = tostring(model) }
end

-- World camera -> spot, and back.
function View.to_spot(p: Place, x: number, y: number, z: number, pitch: number, heading: number, fov: number): Spot
    local dx, dy = x - p.x, y - p.y
    return { back = -(dx * p.fx + dy * p.fy), up = z - p.z, side = dx * p.fy - dy * p.fx,
        pitch = pitch, turn = wrap(heading - p.heading), fov = fov }
end

function View.to_world(p: Place, s: Spot): (number, number, number, number, number, number)
    return p.x - p.fx * s.back + p.fy * s.side, p.y - p.fy * s.back - p.fx * s.side, p.z + s.up,
        s.pitch, p.heading + s.turn, s.fov
end

local function sane(s: any): boolean
    if type(s) ~= "table" then
        return false
    end
    for _, key in { "back", "up", "side", "pitch", "turn", "fov" } do
        local v = s[key]
        if type(v) ~= "number" or v ~= v then
            return false
        end
    end
    return s.back > 0.05 and s.back < 0.8 and math.abs(s.up) < 0.6 and math.abs(s.side) < 0.4
        and math.abs(s.pitch) < 0.9 and math.abs(s.turn) < 0.5 and s.fov > 10 and s.fov < 110
end
View.sane = sane

function View.spot(model: string): Spot
    local ok, saved = pcall(vise.storage.get, "view " .. model)
    if ok and sane(saved) then
        return saved
    end
    return KNOWN[model] or DEFAULT
end

-- Which step the character is at with this ATM: 3 walking up, 1 there, nil when
-- not using it.
function View.interaction(id: string): number?
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    -- The record outlives the visit; task 13 runs only during one. The stock
    -- script asks for it too.
    if type(ped) ~= "string" or call("TASK::GET_IS_TASK_ACTIVE", "h,i32->b", ped, 13) ~= true then
        return nil
    end
    local record = buffer.create(512)
    call("PED::_QUERY_PED_ITEM_INTERACTION", "h,buf->", ped, record)
    if buffer.readu32(record, 0x28) ~= tonumber(string.sub(id, 11, 18), 16)
        or buffer.readu32(record, 0x2C) ~= tonumber(string.sub(id, 3, 10), 16) then
        return nil
    end
    return buffer.readu32(record, 0x18)
end

-- Watching the stock ATM --------------------------------------------------------

local still = 0
local last = { 0, 0, 0, 0 }
local learned = false
local lines = 0

local function note(text: string)
    if lines < 150 then
        lines += 1
        vise.log("ATM watch: " .. text)
    end
end

function View.reset()
    still, learned, lines = 0, false, 0
end

local function watch_camera(p: Place, dt: number)
    local x, y, z = call("CAMERA::GET_FINAL_RENDERED_CAM_COORD", "->v3")
    local pitch, roll, heading = call("CAMERA::GET_FINAL_RENDERED_CAM_ROT", "i32->v3", ZYX)
    local fov = call("CAMERA::GET_FINAL_RENDERED_CAM_FOV", "->f32")
    if type(z) ~= "number" or type(heading) ~= "number" or type(fov) ~= "number" then
        return
    end
    local moved = math.abs(x - last[1]) + math.abs(y - last[2]) + math.abs(z - last[3]) + math.abs(fov - last[4])
    last = { x, y, z, fov }
    local near = (x - p.x) ^ 2 + (y - p.y) ^ 2 + (z - p.z) ^ 2 < 0.64
    if not near then
        still, learned = 0, false
        return
    end
    still = if moved < 0.002 then still + dt else 0
    if learned or still < 0.4 then
        return
    end
    learned = true
    local s = View.to_spot(p, x, y, z, pitch, heading, fov)
    note(string.format("camera at %s: back %.4f up %.4f side %.4f pitch %.4f roll %.4f turn %.4f fov %.2f", p.model,
        s.back, s.up, s.side, s.pitch, roll, s.turn, s.fov))
    if sane(s) then
        local ok, saved = pcall(vise.storage.set, "view " .. p.model, s)
        note("camera copied: " .. tostring(ok and saved ~= false))
    else
        note("camera not used, it does not look at the screen")
    end
end

-- id: the ATM the player stands at, while the stock ATM is on.
function View.watch(id: string, dt: number)
    local atm = View.handle(id)
    local p = if atm ~= nil then View.place(atm) else nil
    if p ~= nil then
        watch_camera(p, dt)
    end
end

return View
