--!strict
-- Your Neon Palms at home (Leonida Films, by kziox): you stand in front of a shelf or a table, and they go there. They come
-- back whenever you do.
local M = {}
local MODEL, SIZE, GAP, MOST = "0x272AC76A5B923176", 0.4, 0.27, 5
function M.new(call: any, H: any, log: (string) -> (), load: (string) -> { any }, save: (string, { any }) -> ()): any
    local S = {} :: any
    local at: { any } = {} -- x, y, z, turn, room
    local up: { any } = {}
    for _, f in load("trophy_places") do
        local x, y, z, h = tonumber(f[1]), tonumber(f[2]), tonumber(f[3]), tonumber(f[4])
        if x ~= nil and y ~= nil and z ~= nil and h ~= nil then table.insert(at, { x = x, y = y, z = z, h = h }) end
    end
    local function keep() local l = {} for i, p in at do l[i] = { string.format("%.3f", p.x), string.format("%.3f", p.y), string.format("%.3f", p.z), string.format("%.3f", p.h) } end save("trophy_places", l) end
    local function away()
        for _, u in up do if u.o ~= nil and vise.native.handle_valid(u.o) then call("OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(u.o)) end end
        table.clear(up)
    end
    S.close = away
    function S.count(): number return #at end
    -- what's under this point: a table, a shelf, or the floor
    local function top(x: number, y: number, z: number): number?
        local me = H.player_ped()
        local ok, t = call("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", x, y, z, x, y, z - 2.4, -1, me, 7)
        if ok and type(t) == "number" and t ~= 0 then
            local hit, at_, n, e = buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16)
            local okr, r = call("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", t, hit, at_, n, e, false)
            if okr and r == 2 and buffer.readu8(hit, 0) ~= 0 then
                local h = buffer.readf32(at_, 8)
                if h == h and h < z and h > z - 2.5 and buffer.readf32(n, 8) > 0.7 then return h end
            end
        end
        local b, n = buffer.create(8), buffer.create(16)
        local okg, g = call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD", "v3,buf,buf->b", x, y, z, b, n)
        return if okg and g == true then buffer.readf32(b, 0) else nil
    end
    -- in a row in front of you, on whatever is there
    function S.place(many: number): boolean
        local me = H.player_ped()
        if me == nil then return false end
        local ok, x, y, z = H.entity_coords(me)
        local okh, h = call("ENTITY::GET_ENTITY_HEADING", "h->f32", me)
        if not ok or not okh or type(h) ~= "number" then return false end
        away()
        local fx, fy = -math.sin(h), math.cos(h)
        local best, dist = nil :: number?, 0.0
        for _, d in { 0.4, 0.5, 0.6, 0.7, 0.85, 1.0 } do -- the highest thing within reach
            local g = top(x + fx * d, y + fy * d, z + 0.65)
            if g ~= nil and (best == nil or g > best + 0.1) then best, dist = g, d end
        end
        if best == nil then return false end
        dist += 0.12 -- not on the very edge
        table.clear(at)
        local n = math.clamp(many, 1, MOST)
        for i = 1, n do
            local s = (i - (n + 1) / 2) * GAP
            local px, py = x + fx * dist + fy * s, y + fy * dist - fx * s
            local g = top(px, py, z + 0.65)
            table.insert(at, { x = px, y = py, z = if g ~= nil and math.abs(g - best) < 0.06 then g else best, h = h + math.pi })
        end
        log(string.format("статуэтки: %d на %.2f %.2f, %.2f над твоими ногами", n, x, y, best - (z - 1)))
        keep()
        return true
    end
    function S.remove() away() table.clear(at) keep() end
    local wait = 0.0
    function S.tick(dt: number)
        if #at == 0 then return end
        wait -= dt
        if wait > 0 then return end
        wait = 0.4
        local me = H.player_ped()
        if me == nil then return end
        local ok, x, y, z = H.entity_coords(me)
        if not ok then return end
        local far = math.sqrt((x - at[1].x) ^ 2 + (y - at[1].y) ^ 2 + (z - at[1].z) ^ 2)
        if far > 45 then if #up > 0 then away() end return end
        if far > 25 and #up == 0 then return end
        for i, p in at do
            local u = up[i]
            if u == nil then
                if i > 1 and (up[i - 1] == nil or up[i - 1].o == nil) and #up >= i - 1 and up[i - 1] ~= nil and up[i - 1].tries < 4 then return end -- one after the other
                up[i] = { tries = 1, t = 0 }
                call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", MODEL, p.x, p.y, p.z + 0.5, false)
                return
            elseif u.o == nil then
                local okc, o = call("OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", p.x, p.y, p.z + 0.5, 1.2, MODEL, 0, false)
                local new = okc and type(o) == "string" and vise.native.handle_valid(o)
                if new then for _, q in up do if q.o == o then new = false end end end
                if new then
                    u.o = o
                    call("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", o, true)
                    call("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", o, false, false)
                    call("OBJECT::_SET_OBJECT_SCALE", "h,f32->", o, SIZE)
                    call("ENTITY::SET_ENTITY_HEADING", "h,f32->", o, p.h)
                    call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", o, p.x, p.y, p.z, false, false, false, 0.0)
                else
                    u.t += 1
                    if u.t > 6 and u.tries < 4 then u.t = 0 u.tries += 1 call("VISE::_CREATE_OBJECT", "u64,v3,b->i32", MODEL, p.x, p.y, p.z + 0.5, false) end
                    if u.tries < 4 then return end
                end
            elseif not vise.native.handle_valid(u.o) then table.remove(up, i) return end
        end
    end
    return S
end
return M
