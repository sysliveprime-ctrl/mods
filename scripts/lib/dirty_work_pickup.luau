--!nonstrict
-- Dirty Work: где подбирают напарника, и как он к тебе приходит. Место рядом с настоящей улицей, короткой поездкой
-- оттуда, на одном уровне с ней (никогда на крыше), или на настоящей заправке, магазине или закусочной: они выходят из двери с напитком,
-- ждут у стены, сидят в припаркованной машине, или встают с обочины.
local WorldNav = require("world_nav")
local P = {}
P.MOST = 1300 -- metres in a straight line (a mile is 1609): the drive stays around a mile, a mile and a half at most

local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function near_road(x, y, z) return N("PATH::_IS_POINT_NEAR_ROAD", "v3,b->b", x, y, z, false) == true end
local function ground(x, y, z)
    local g, exact = WorldNav.resolve_ground_z(x, y, z, z)
    return if exact then g else nil
end
-- Ничего сверху: не под мостом и не под навесом.
local function open(x, y, z)
    local g = ground(x, y, z + 35)
    return g ~= nil and math.abs(g - z) < 1.5
end
-- Ровно, и на одном уровне с улицей: крыша, канава или стена — нет.
local function level(x, y, z)
    local g = ground(x, y, z)
    if g == nil or math.abs(g - z) > 0.7 then return nil end
    for i = 0, 3 do
        local o = ground(x + math.cos(i * 1.571) * 0.8, y + math.sin(i * 1.571) * 0.8, g)
        if o == nil or math.abs(o - g) > 0.35 then return nil end
    end
    return g
end
local function height(x, y, z)
    local h = N("PATH::GET_APPROX_HEIGHT_FOR_POINT", "f32,f32->f32", x, y)
    return if type(h) == "number" and h == h and math.abs(h) < 900 and h ~= 0 then h else z
end
P.near_road, P.height = near_road, height

-- Где встретиться: в основном настоящая заправка, магазин, кофейня или закусочная рядом, иногда просто улица.
-- avoid: { x, y } от чего держаться подальше (дело).
P.used = {} -- not the same place twice in a row
local function used(x, y)
    for _, u in ipairs(P.used) do if WorldNav.dist2d(u[1], u[2], x, y) < 60 then return true end end
    return false
end
local function remember(spot)
    table.insert(P.used, { spot[1], spot[2] })
    while #P.used > 5 do table.remove(P.used, 1) end
    return spot
end
function P.choose(px, py, pz, avoid, places, meets, street)
    if meets ~= nil and not street and math.random() < 0.85 then
        local list, sum = {}, 0
        for _, m in ipairs(meets) do
            local d = WorldNav.dist2d(px, py, m[1], m[2])
            if d > 170 and d < P.MOST and WorldNav.dist2d(m[1], m[2], avoid[1], avoid[2]) > 180 and not used(m[1], m[2]) then
                local w = 1 / (1 + math.max(0, d - 350) / 250)
                sum += w
                table.insert(list, { m, w })
            end
        end
        local roll = math.random() * sum
        for _, l in ipairs(list) do
            roll -= l[2]
            if roll <= 0 then
                local m = l[1]
                return remember({ m[1], m[2], "at " .. m[4], z = m[3], kind = m[5], name = m[4] })
            end
        end
    end
    local turn = math.random() * 6.28
    local spare = nil
    for _, r in ipairs({ 450, 600, 350, 750, 260, 900, 1100, P.MOST }) do
        for i = 0, 15 do
            local a = turn + i * 2.4
            local x, y = px + math.cos(a) * r, py + math.sin(a) * r
            local z = height(x, y, pz)
            if near_road(x, y, z) and not used(x, y) then
                local far = WorldNav.dist2d(x, y, avoid[1], avoid[2])
                if far > 400 then
                    local name, best = nil, 450
                    for _, p in ipairs(places) do
                        local d = WorldNav.dist2d(x, y, p[1], p[2])
                        if d < best then name, best = p[3], d end
                    end
                    return remember({ x, y, if name ~= nil then "on the street by " .. name else "on the street on your map", z = z })
                end
                if far > 180 and spare == nil then spare = { x, y, "on the street on your map", z = z } end
            end
        end
    end
    return spare
end

-- Это действительно место, где можно стоять? ------------------------------------------------------------------------------------
-- Что между двумя точками: map = стены, заборы, земля. solid = ещё и объекты (17). С машинами: 19.
local function between(ax, ay, az, bx, by, bz, me, flags)
    local id = N("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", ax, ay, az, bx, by, bz, flags, me, 7)
    if type(id) ~= "number" or id == 0 then return false end
    local hit, at, normal, what = buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16)
    N("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, hit, at, normal, what, false)
    return buffer.readu8(hit, 0) ~= 0
end
P.between = between
-- Никакого забора, стены или скамейки на пути, на уровне голени, пояса и груди.
local function way_clear(a, b, me, flags)
    for _, h in ipairs({ 0.45, 0.95, 1.4 }) do
        if between(a[1], a[2], a[3] + h, b[1], b[2], b[3] + h, me, flags or 17) then return false end
    end
    return true
end
P.way_clear = way_clear
-- Место для тела: ничего твёрдого в длине руки, куда бы ни смотрел (смотрит с обоих концов, так что стоять
-- в середине забора не считается местом).
local function roomy(x, y, z, me, reach)
    for k = 0, 3 do
        local dx, dy = math.cos(k * 0.785) * reach, math.sin(k * 0.785) * reach
        for _, h in ipairs({ 0.45, 1.2 }) do
            if between(x - dx, y - dy, z + h, x + dx, y + dy, z + h, me, 19) or between(x + dx, y + dy, z + h, x - dx, y - dy, z + h, me, 19) then return false end
        end
    end
    return true
end
local function outdoors(x, y, z) return N("INTERIOR::IS_COLLISION_MARKED_OUTSIDE", "v3->b", x, y, z + 1) end
-- Человек может здесь стоять: на ровной земле, вне движения, на улице, с местом вокруг. Возвращает высоту.
local function standable(x, y, z, me, reach)
    local g = level(x, y, z)
    if g == nil or outdoors(x, y, g) == false or near_road(x, y, g) then return nil end
    for k = 0, 3 do
        if near_road(x + math.cos(k * 1.571) * 0.9, y + math.sin(k * 1.571) * 0.9, g) then return nil end
    end
    return if roomy(x, y, g, me, reach or 0.55) then g else nil
end

P.standable = standable

-- Точное место рядом с улицей, ищется по чуть-чуть, когда ты достаточно близко и земля там есть.
-- Returns { x, y, z } to stand, the road's direction, and the curb next to it; nil while there's nothing yet.
function P.refine(spot, tries, me)
    for i = 1, 4 do
        local n = tries * 4 + i
        local a, r = n * 2.4, math.min(75, 2 + n * 0.45)
        local x, y = spot[1] + math.cos(a) * r, spot[2] + math.sin(a) * r
        -- первый взгляд сверху, следующие — с улицы, найденной так далеко
        local z = ground(x, y, spot.z)
        if z ~= nil and near_road(x, y, z) then
            spot.z = z
            -- в какую сторону идёт дорога: куда она длиннее
            local way, most = 0, -1
            for k = 0, 11 do
                local h, c = k * math.pi / 12, 0
                for _, s in ipairs({ 5, 10, 16, 24 }) do
                    if near_road(x + math.cos(h) * s, y + math.sin(h) * s, z) then c += 1 end
                    if near_road(x - math.cos(h) * s, y - math.sin(h) * s, z) then c += 1 end
                end
                if c > most then way, most = h, c end
            end
            -- улица продолжается на одной высоте; крыша над ней — нет
            local along = 0
            for _, s in ipairs({ -22, -11, 11, 22 }) do
                local g = ground(x + math.cos(way) * s, y + math.sin(way) * s, z)
                if g ~= nil and math.abs(g - z) < math.abs(s) * 0.12 + 0.4 then along += 1 end
            end
            -- в сторону, пока это ещё дорога
            for _, side in ipairs({ 1, -1 }) do
                local sx, sy = -math.sin(way) * side, math.cos(way) * side
                for s = 1, if along >= 3 then 16 else 0 do
                    local ex, ey = x + sx * s, y + sy * s
                    if not near_road(ex, ey, z) then
                        -- полоса в середине большой дороги имеет ещё дорогу с другой стороны
                        local middle = false
                        for more = 2, 18, 2 do
                            if near_road(ex + sx * more, ey + sy * more, z) then middle = true break end
                        end
                        if not middle then
                            for _, back in ipairs({ 1.5, 2.3, 3.1 }) do
                                local wx, wy = ex + sx * back, ey + sy * back
                                local foot = standable(wx, wy, z, me)
                                local curb = ground(ex - sx * 1.2, ey - sy * 1.2, z)
                                if foot ~= nil and curb ~= nil and math.abs(curb - foot) < 0.6 and open(wx, wy, foot)
                                    and way_clear({ wx, wy, foot }, { ex - sx * 1.2, ey - sy * 1.2, curb }, me) then
                                    return { wx, wy, foot }, way, { ex, ey, curb }
                                end
                            end
                        end
                        break
                    end
                end
            end
        end
    end
    return nil
end

-- Настоящие места -----------------------------------------------------------------------------------------------------
-- Каждая дверь вокруг здесь, с землёй с обеих сторон.
local function doors(spot, near)
    local list = {}
    for _, e in ipairs(near(spot[1], spot[2], spot.z, 45, 3, 400)) do
        local m = N("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
        local lo, hi = buffer.create(16), buffer.create(16)
        N("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", m, lo, hi)
        local x0, y0, x1, y1 = buffer.readf32(lo, 0), buffer.readf32(lo, 4), buffer.readf32(hi, 0), buffer.readf32(hi, 4)
        local w, d, h = x1 - x0, y1 - y0, buffer.readf32(hi, 8) - buffer.readf32(lo, 8)
        local shape = h > 1.8 and h < 3 and math.min(w, d) < 0.35 and math.max(w, d) > 0.65 and math.max(w, d) < 1.9
        if shape then
            local real = N("OBJECT::_IS_PROP_A_DOOR", "h->b", e) == true
            local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
            local nx, ny = if w >= d then 0 else 1, if w >= d then 1 else 0
            local ax, ay, az = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, cx + nx * 1.7, cy + ny * 1.7, 0)
            local bx, by = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, cx - nx * 1.7, cy - ny * 1.7, 0)
            if type(ax) == "number" and type(bx) == "number" and math.abs(az - spot.z) < 6 then
                local ga, gb = ground(ax, ay, az + 0.3), ground(bx, by, az + 0.3)
                table.insert(list, { ent = e, real = real, a = { ax, ay, ga }, b = { bx, by, gb },
                    far = WorldNav.dist2d((ax + bx) / 2, (ay + by) / 2, spot[1], spot[2]) + (if real then 0 else 12) })
            end
        end
    end
    table.sort(list, function(p, q) return p.far < q.far end)
    return list
end
-- Могут ли они пройти оттуда на улицу? Скажет встроенный маршрут ходьбы игры, или свободная линия.
local function route_start(s, at, me)
    local o, h = buffer.create(16), buffer.create(16)
    if N("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", at[1], at[2], at[3], o, h, 1) ~= true then return false end
    local to = { buffer.readf32(o, 0), buffer.readf32(o, 4), buffer.readf32(o, 8) }
    local far = WorldNav.dist2d(at[1], at[2], to[1], to[2])
    if far > 75 or math.abs(to[3] - at[3]) > 5 then return false end
    s.to, s.straight, s.t = to, far, 0
    s.path = N("PATH::NAVMESH_REQUEST_PATH", "h,v3,v3,i32->i32", me, at[1], at[2], at[3], to[1], to[2], to[3], 0)
    return true
end
local function route_done(s, at, dt, me)
    s.t += dt
    local id = s.path
    if type(id) == "number" and id >= 0 then
        local n = N("PATH::_NAVMESH_REQUESTED_PATH_NUM_WAYPOINTS", "i32->i32", id)
        if type(n) ~= "number" or n < 1 then
            if s.t < 1.5 then return nil end
        else
            local long, lx, ly = 0, at[1], at[2]
            for i = 0, math.min(n, 60) - 1 do
                local x, y = N("PATH::_NAVMESH_REQUESTED_PATH_WAYPOINT_BY_INDEX", "i32,i32->v3", id, i)
                if type(x) == "number" then
                    long += WorldNav.dist2d(x, y, lx, ly)
                    lx, ly = x, y
                end
            end
            N("PATH::_NAVMESH_CLEAR_REQUESTED_PATH", "i32->b", id)
            s.path = nil
            return WorldNav.dist2d(lx, ly, s.to[1], s.to[2]) < 5 and long < s.straight * 1.8 + 10
        end
        N("PATH::_NAVMESH_CLEAR_REQUESTED_PATH", "i32->b", id)
    end
    s.path = nil
    return way_clear(at, s.to, me)
end
-- Свободный бокс, чтобы оставить машину: вне дороги с дорогой рядом, ровно, пусто, и носом к стене или обочине.
local function bay(spot, n, me)
    local a, r = n * 2.4, 6 + math.sqrt(n) * 4.2
    local x, y = spot[1] + math.cos(a) * r, spot[2] + math.sin(a) * r
    local z = ground(x, y, spot.z)
    if z == nil or math.abs(z - spot.z) > 3 or near_road(x, y, z) or outdoors(x, y, z) == false then return nil end
    for k = 0, 11 do
        local h = k * math.pi / 6
        local fx, fy = math.cos(h), math.sin(h) -- where the nose points
        local function at(f, s) return x + fx * f - fy * s, y + fy * f + fx * s end
        local x1, y1 = at(2.6, 0)
        local x2, y2 = at(5.2, 0)
        if between(x1, y1, z + 0.7, x2, y2, z + 0.7, me, 1) then
            local ok = true
            for _, c in ipairs({ { 2.4, 1 }, { 2.4, -1 }, { -2.4, 1 }, { -2.4, -1 }, { -6, 0 } }) do
                local cx, cy = at(c[1], c[2])
                local g = ground(cx, cy, z)
                if g == nil or math.abs(g - z) > (if c[1] == -6 then 0.5 else 0.22) or (c[1] > -6 and near_road(cx, cy, z)) then ok = false break end
            end
            for _, l in ipairs(if ok then { { 2.6, 1.3, -2.8, 1.3 }, { 2.6, -1.3, -2.8, -1.3 }, { 2.6, 1.3, -2.8, -1.3 }, { -2.8, 1.3, 2.6, -1.3 }, { 2.3, 0, -7, 0 } } else {}) do
                local ax, ay = at(l[1], l[2])
                local bx, by = at(l[3], l[4])
                for _, up in ipairs({ 0.4, 1.1 }) do
                    if between(ax, ay, z + up, bx, by, z + up, me, 19) or between(bx, by, z + up, ax, ay, z + up, me, 19) then ok = false end
                end
            end
            if ok then
                local sx, sy = at(0, 2.1) -- the driver's side
                local g = standable(sx, sy, z, me, 0.4)
                if g ~= nil then return { sx, sy, g }, { x, y, z }, h - math.pi / 2 end
            end
        end
    end
    return nil
end
-- Works out the scene at a gas station, a store or a diner, a little per call. nil while it's looking, false when this
-- место не годится, или как они встретятся: { how = "store" | "stand" | "car", at, inside, door, face, ... }.
-- far: как далеко ты. Двери грузятся только ближе, так что издалека он ещё ищет какое-то время.
-- only: ничего кроме двери не подойдёт.
function P.scout(s, spot, near, me, dt, far, only)
    if s.rest ~= nil then
        s.rest -= dt
        if s.rest > 0 then return nil end
        s.rest, s.doors = nil, nil
    end
    if s.doors == nil then
        local g = ground(spot[1], spot[2], spot.z)
        if g ~= nil and math.abs(g - spot.z) < 4 then spot.z = g end
        s.doors, s.i, s.n, s.bays = doors(spot, near), 0, 0, 0
        s.shut = nil
        if s.car == nil then s.car = not only and math.random() < 0.15 end
        return nil
    end
    if s.found ~= nil then -- is there a way from there to the street?
        local ok = route_done(s, s.found.at, dt, me)
        if ok == nil then return nil end
        local f = s.found
        s.found = nil
        return if ok then f else nil
    end
    local function try(f)
        if route_start(s, f.at, me) then s.found = f end
        return nil
    end
    if s.car and s.bays < 60 then
        for _ = 1, 2 do
            s.bays += 1
            local at, car, face = bay(spot, s.bays, me)
            if at ~= nil then return try({ how = "car", at = at, edge = car, turn = face }) end
        end
        return nil
    end
    if s.i < math.min(#s.doors, 24) then
        s.i += 1
        local d = s.doors[s.i]
        -- дверь, которая не открывается: они всё равно могли только выйти из неё. Оставлено на когда нет лучшей
        if s.shut == nil or #s.shut < 4 then
            for _, w in ipairs({ { d.a, d.b }, { d.b, d.a } }) do
                local o, i = w[1], w[2]
                if o[3] ~= nil and standable(o[1], o[2], o[3], me, 0.5) ~= nil and open(o[1], o[2], o[3]) and (i[3] == nil or standable(i[1], i[2], i[3], me, 0.5) == nil) then
                    local l = math.max(0.1, WorldNav.dist2d(o[1], o[2], i[1], i[2]))
                    local ux, uy = (o[1] - i[1]) / l, (o[2] - i[2]) / l
                    s.shut = s.shut or {}
                    table.insert(s.shut, { how = "exit", at = o, inside = { o[1] - ux * 1.15, o[2] - uy * 1.15, o[3] }, door = d.ent, face = math.atan2(uy, ux) - math.pi / 2 })
                    break
                end
            end
        end
        if d.a[3] == nil or d.b[3] == nil then return nil end
        -- какая сторона улицей
        local oa, ob = outdoors(d.a[1], d.a[2], d.a[3]) ~= false, outdoors(d.b[1], d.b[2], d.b[3]) ~= false
        if oa and ob then oa, ob = open(d.a[1], d.a[2], d.a[3]), open(d.b[1], d.b[2], d.b[3]) end
        if oa == ob then return nil end
        local out, inn = if oa then d.a else d.b, if oa then d.b else d.a
        if standable(out[1], out[2], out[3], me, 0.5) == nil then return nil end
        local face = math.atan2(out[2] - inn[2], out[1] - inn[1]) - math.pi / 2
        local mid = { (out[1] + inn[1]) / 2, (out[2] + inn[2]) / 2 }
        -- дверной проём, через который можно реально пройти: нет стены за дверью, ровный пол, и не заперто
        local lock = N("OBJECT::_IS_LOCKED_DOOR", "u64->b", (N("OBJECT::_GET_DOOR_FROM_ENTITY", "h->u64", d.ent)))
        if d.real and lock ~= true and math.abs(out[3] - inn[3]) < 0.35 and level(inn[1], inn[2], inn[3]) ~= nil and way_clear(inn, out, me, 1) then
            return try({ how = "store", at = out, inside = inn, door = d.ent, face = face })
        end
        if s.shut ~= nil or only then return nil end
        -- иначе рядом с дверью, спиной к стене
        for _, side in ipairs({ 1.5, -1.5, 2.2, -2.2 }) do
            local x = mid[1] + (out[1] - mid[1]) * 0.6 + math.cos(face) * side
            local y = mid[2] + (out[2] - mid[2]) * 0.6 + math.sin(face) * side
            local g = standable(x, y, out[3], me, 0.45)
            if g ~= nil then return try({ how = "stand", at = { x, y, g }, face = face }) end
        end
        return nil
    end
    if s.shut ~= nil and #s.shut > 0 then return try(table.remove(s.shut, 1)) end
    if far ~= nil and far > 42 then s.rest = 0.8 return nil end -- there may be more once you're closer
    if only then return false end
    -- никакой подходящей двери: где-то вдоль стены
    for _ = 1, 3 do
        s.n += 1
        if s.n > 150 then return false end
        local a, r = s.n * 2.4, 2 + math.sqrt(s.n) * 2.6
        local x, y = spot[1] + math.cos(a) * r, spot[2] + math.sin(a) * r
        local z = ground(x, y, spot.z)
        if z ~= nil and math.abs(z - spot.z) < 2.5 then
            for k = 0, 7 do
                local h = k * math.pi / 4
                local cx, sy = math.cos(h), math.sin(h)
                if between(x, y, z + 1.2, x + cx * 1.3, y + sy * 1.3, z + 1.2, me, 1) and between(x, y, z + 0.6, x + cx * 1.3, y + sy * 1.3, z + 0.6, me, 1) then
                    local g = standable(x, y, z, me, 0.5)
                    if g ~= nil then return try({ how = "stand", at = { x, y, g }, face = math.atan2(-sy, -cx) - math.pi / 2 }) end
                    break
                end
            end
        end
    end
    return nil
end

-- Дома, в которые можно войти ---------------------------------------------------------------------------------------------
-- Крыша сверху: что-нибудь твёрдое между этим и небом.
local function covered(x, y, z, me) return between(x, y, z + 1.6, x, y, z + 14, me, 1) end
-- Ищет переднюю дверь возле `spot`, через которую можно пройти, потом мысленно обходит комнаты за ней. Чуть-чуть за
-- call. nil while looking, false when there's nothing to walk into, or { door, out, inn, spots = { { x, y, z, far } } },
-- места, упорядоченные от двери до дальнего конца дома.
function P.indoors(s, spot, near, me, reach)
    if s.doors == nil then
        local g = ground(spot[1], spot[2], spot.z)
        if g ~= nil and math.abs(g - spot.z) < 6 then spot.z = g end
        s.doors, s.i = doors(spot, near), 0
        for i = #s.doors, 1, -1 do if s.doors[i].far > (reach or 45) + 12 then table.remove(s.doors, i) end end
        return nil
    end
    local w = s.walk
    if w ~= nil then
        for _ = 1, 2 do
            w.k += 1
            local n = w.list[w.k]
            if n == nil or #w.list > 70 then
                s.walk = nil
                local last = w.list[#w.list]
                if #w.list < 9 or last[4] < 5 then return nil end -- a cupboard, or a porch
                return { door = w.door, out = w.out, inn = w.inn, spots = w.list }
            end
            for i = 0, 7 do
                local a = i * math.pi / 4
                local x, y = n[1] + math.cos(a) * 1.9, n[2] + math.sin(a) * 1.9
                local new = true
                for _, o in ipairs(w.list) do
                    if math.abs(o[3] - n[3]) < 1.5 and WorldNav.dist2d(o[1], o[2], x, y) < 1.5 then new = false break end
                end
                if new then
                    local z = ground(x, y, n[3] + 0.5)
                    if z ~= nil and math.abs(z - n[3]) < 1.1 and covered(x, y, z, me) and way_clear({ n[1], n[2], math.max(n[3], z) }, { x, y, math.max(n[3], z) }, me, 17) then
                        table.insert(w.list, { x, y, z, n[4] + 1.9 })
                    end
                end
            end
        end
        return nil
    end
    s.i += 1
    local d = s.doors[s.i]
    if d == nil or s.i > 16 then return false end
    if d.a[3] == nil or d.b[3] == nil or math.abs(d.a[3] - d.b[3]) > 0.6 then return nil end
    local ca, cb = covered(d.a[1], d.a[2], d.a[3], me), covered(d.b[1], d.b[2], d.b[3], me)
    local oa, ob = outdoors(d.a[1], d.a[2], d.a[3]), outdoors(d.b[1], d.b[2], d.b[3])
    local a_in = if oa ~= ob then oa == false elseif ca ~= cb then ca else nil
    if a_in == nil then return nil end
    local inn, out = if a_in then d.a else d.b, if a_in then d.b else d.a
    if N("OBJECT::_IS_LOCKED_DOOR", "u64->b", (N("OBJECT::_GET_DOOR_FROM_ENTITY", "h->u64", d.ent))) == true then
        if s.break_in == nil then return nil end
        if s.break_in(d.ent) ~= true then
            s.tries = (s.tries or 0) + 1
            if s.tries % 6 ~= 0 then s.i -= 1 end -- it takes a moment to open
            return nil
        end
    end
    if level(inn[1], inn[2], inn[3]) == nil or not way_clear(inn, out, me, 1) then return nil end
    s.walk = { list = { { inn[1], inn[2], inn[3], 0 } }, k = 0, door = d.ent, inn = inn, out = out }
    return nil
end
-- Дом, внутри которого мы знаем точку: комнаты обходятся оттуда, по тому, что сама игра говорит — внутри. Потом путь
-- наружу: где «внутри» кончается без ничего твёрдого посередине. Тот же ответ, что и P.indoors, который пробует, когда это не работает.
local STEP = 1.3
function P.enter(s, spot, near, me, reach)
    if spot.known ~= true or s.failed then return P.indoors(s, spot, near, me, reach) end
    if s.cells == nil then
        local x, y, z = spot[1], spot[2], spot.z
        for k = 0, 24 do -- the point itself, or the nearest one that's really in there
            local a, r = k * 2.4, k * 0.22
            local cx, cy = x + math.cos(a) * r, y + math.sin(a) * r
            local g = ground(cx, cy, z + 0.6)
            if g ~= nil and math.abs(g - z) < 1.6 and outdoors(cx, cy, g) == false then
                s.cells, s.k = { { cx, cy, g } }, 0
                return nil
            end
        end
        s.waited = (s.waited or 0) + 1 -- not loaded yet, most likely
        if s.waited > 60 then s.failed = true end
        return nil
    end
    if s.k < #s.cells and #s.cells < 110 then
        for _ = 1, 2 do
            s.k += 1
            local n = s.cells[s.k]
            if n == nil then break end
            for i = 0, 7 do
                local a = i * math.pi / 4
                local x, y = n[1] + math.cos(a) * STEP, n[2] + math.sin(a) * STEP
                local new = true
                for _, o in ipairs(s.cells) do if math.abs(o[3] - n[3]) < 1.5 and WorldNav.dist2d(o[1], o[2], x, y) < STEP * 0.8 then new = false break end end
                if new then
                    local g = ground(x, y, n[3] + 0.5)
                    if g ~= nil and math.abs(g - n[3]) < 0.6 and not between(n[1], n[2], math.max(n[3], g) + 1.2, x, y, math.max(n[3], g) + 1.2, me, 1) then
                        if outdoors(x, y, g) == false then table.insert(s.cells, { x, y, g })
                        elseif i % 2 == 0 and s.out == nil or (s.out ~= nil and i % 2 == 0 and WorldNav.dist2d(x, y, spot[1], spot[2]) < WorldNav.dist2d(s.out[1], s.out[2], spot[1], spot[2])) then s.out, s.inn = { x, y, g }, n end
                    end
                end
            end
        end
        return nil
    end
    if #s.cells < 6 then s.failed = true return nil end
    if s.out == nil then -- no open way out seen: the street side will do
        for k = 0, 40 do
            local a, r = k * 2.4, 4 + k * 0.35
            local x, y = spot[1] + math.cos(a) * r, spot[2] + math.sin(a) * r
            local g = ground(x, y, s.cells[1][3] + 0.6)
            if g ~= nil and math.abs(g - s.cells[1][3]) < 1.5 and outdoors(x, y, g) ~= false then s.out = { x, y, g } break end
        end
        s.out = s.out or s.cells[1]
        s.inn = s.cells[1]
        for _, c in ipairs(s.cells) do if WorldNav.dist2d(c[1], c[2], s.out[1], s.out[2]) < WorldNav.dist2d(s.inn[1], s.inn[2], s.out[1], s.out[2]) then s.inn = c end end
    end
    local list = {}
    for _, c in ipairs(s.cells) do table.insert(list, { c[1], c[2], c[3], WorldNav.dist2d(c[1], c[2], s.inn[1], s.inn[2]) + math.abs(c[3] - s.inn[3]) * 2 }) end
    table.sort(list, function(p, q) return p[4] < q[4] end)
    local all = {}
    for _, e in ipairs(near(spot[1], spot[2], spot.z, 16, 3, 400)) do
        if N("OBJECT::_IS_PROP_A_DOOR", "h->b", e) == true then
            table.insert(all, e)
            if s.break_in ~= nil then s.break_in(e) end
        end
    end
    return { door = all[1], doors = all, out = s.out, inn = s.inn, spots = list }
end
-- Где все внутри: первый на дальнем конце, остальные размазаны по комнатам, максимально далеко друг от друга.
function P.rooms(house, n)
    local picked = { house.spots[#house.spots] }
    while #picked < n do
        local best, most = nil, 1.6
        for _, p in ipairs(house.spots) do
            if p[4] > 1.5 then
                local least = 99
                for _, q in ipairs(picked) do least = math.min(least, WorldNav.dist3d(p[1], p[2], p[3], q[1], q[2], q[3] + (if math.abs(p[3] - q[3]) > 1.5 then 5 else 0))) end
                if least > most then best, most = p, least end
            end
        end
        if best == nil then break end
        table.insert(picked, best)
    end
    return picked
end

-- Что выпить ----------------------------------------------------------------------------------------------
local CAN = { "ambient@iteminteraction@drink@can@righthand@male@storyped@high", "ambient@iteminteraction@drink@can@righthand@female@storyped@high" }
local CUP = { "ambient@iteminteraction@drink@coffeetogocup@righthand@male@storyped@high", "ambient@iteminteraction@drink@coffeetogocup@righthand@female@storyped@mid" }
P.DRINKS = {
    gas = { { "prop_am_drinkable_ecola_can_02a_open", CAN, "газировку" }, { "prop_am_energy_junkenergy_can_01a", CAN, "энергетик" }, { "prop_am_drink_coffee_01a", CUP, "кофе" } },
    liquor = { { "prop_am_beer_logger_can_01a_open", CAN, "пиво" }, { "prop_am_beer_patriot_can_01a_open", CAN, "пиво" } },
    coffee = { { "prop_am_drink_coffee_01a", CUP, "кофе" } },
    food = { { "prop_am_drinkable_ecola_can_02a_open", CAN, "газировку" }, { "prop_am_drink_coffee_01a", CUP, "кофе" } },
}
function P.drink(ped, kind)
    local list = P.DRINKS[kind or "gas"] or P.DRINKS.gas
    local pick = list[math.random(#list)]
    local model = vise.mm3_64(pick[1])
    if N("STREAMING::IS_MODEL_VALID", "u64->b", model) == false then return nil end
    N("STREAMING::REQUEST_MODEL", "u64->", model)
    local dict = pick[2][if N("PED::IS_PED_MALE", "h->b", ped) == true then 1 else 2]
    pcall(vise.anim.request_dict, dict)
    return { ped = ped, model = model, dict = dict, what = pick[3], step = "make", t = 0, sip = 3 + math.random() * 5 }
end
local function clip(k, name, loop)
    pcall(vise.anim.play, k.ped, k.dict, name, { loop = loop, upper_body = true, secondary = true, movable = true, blend_in = 0.25, blend_out = 0.3, rate = 1, auto_request = true })
end
-- Звать часто. `hold(thing, ped)` кладёт это им в руку.
function P.sip(k, dt, near, hold)
    k.t += dt
    if k.step == "make" then
        if k.t > 8 then k.step = "gone" return end
        if N("STREAMING::HAS_MODEL_LOADED", "u64->b", k.model) ~= true then return end
        local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", k.ped, false)
        N("VISE::_CREATE_OBJECT", "u64,v3,b->i32", k.model, x, y, z + 0.2, false)
        clip(k, "base", true)
        k.step, k.t = "find", 0
    elseif k.step == "find" then
        if k.t > 5 then k.step = "gone" return end
        if k.t < 0.6 then return end
        local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", k.ped, false)
        for _, e in ipairs(near(x, y, z, 3, 3, 30)) do
            if string.lower(tostring(N("ENTITY::GET_ENTITY_MODEL", "h->u64", e))) == string.lower(k.model) then
                k.ent = e
                N("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", k.model)
                hold(e, k.ped)
                k.step, k.t = "has", 0
                break
            end
        end
    elseif k.step == "has" then
        k.sip -= dt
        if k.sip <= 0 then
            k.sip = 9 + math.random() * 10
            clip(k, if math.random() < 0.5 then "chug_a" else "chug_b", false)
            k.back = k.t + 4
        elseif k.back ~= nil and k.t > k.back then
            k.back = nil
            clip(k, "base", true)
        end
    end
end
-- С этим кончено: роняет где стоит.
function P.toss(k)
    if k.step == "gone" then return end
    k.step = "gone"
    pcall(vise.anim.stop, k.ped, k.dict, "base", 0.25)
    if k.ent ~= nil and N("ENTITY::DOES_ENTITY_EXIST", "h->b", k.ent) == true then
        N("ENTITY::DETACH_ENTITY", "h,b,b->", k.ent, true, true)
        N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", k.ent, true, true)
        local b = buffer.create(16)
        buffer.writestring(b, 0, k.ent)
        N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", b)
    end
end
-- A car parked at the edge of the street. Call it until it gives a handle, or false when it can't be made.
function P.park(b, model, x, y, z, heading, dt, near)
    b.t = (b.t or 0) + dt
    local hash = if string.sub(model, 1, 2) == "0x" then model else vise.mm3_64(model) -- a name, or what a car says it is
    if b.t > 12 then return false end
    if b.step == nil then
        N("STREAMING::REQUEST_MODEL", "u64->", hash)
        b.step = 1
    elseif b.step == 1 then
        if N("STREAMING::HAS_MODEL_LOADED", "u64->b", hash) == true then
            N("VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", hash, x, y, z + 0.4, heading)
            b.step = 2
        end
    else
        for _, v in ipairs(near(x, y, z, 8, 2, 12)) do
            if string.lower(tostring(N("ENTITY::GET_ENTITY_MODEL", "h->u64", v))) == string.lower(hash) then
                N("STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", hash)
                N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", v, false, 0, false)
                return v
            end
        end
    end
    return nil
end
-- Место для машины, целиком: ровно, и ничего твёрдого поперёк, вдоль или сверху. h: куда смотрит нос (как угол).
-- Настоящая земля, по которой ходят люди. Верх солнечной панели, контейнера или крыши — нет.
local function real_ground(x, y, z)
    local nx, ny, nz = N("PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, z, 1.5, 0)
    return type(nx) == "number" and WorldNav.dist2d(x, y, nx, ny) < 1.6 and math.abs(nz - z) < 0.6
end
P.real_ground = real_ground
local function car_fits(x, y, z, h, me)
    local fx, fy = math.cos(h), math.sin(h)
    local function at(f, s) return x + fx * f - fy * s, y + fy * f + fx * s end
    -- большая: 5,8 на 2,5 метров. Ровно всё под ней, и ничего там не лежит
    local low, high = math.huge, -math.huge
    for _, f in ipairs({ -2.9, 0, 2.9 }) do
        for _, s in ipairs({ -1.25, 0, 1.25 }) do
            local cx, cy = at(f, s)
            local g = ground(cx, cy, z)
            if g == nil or math.abs(g - z) > 0.4 or outdoors(cx, cy, g) == false then return false end
            if s == 0 and not real_ground(cx, cy, g) then return false end
            low, high = math.min(low, g), math.max(high, g)
            if high - low > 0.38 or between(cx, cy, g + 2.3, cx, cy, g + 0.22, me, 19) then return false end
        end
    end
    for _, l in ipairs({ { 3.2, 1.45, -3.2, 1.45 }, { 3.2, -1.45, -3.2, -1.45 }, { 3.2, 0, -3.2, 0 }, { 3.2, 1.45, -3.2, -1.45 }, { 3.2, -1.45, -3.2, 1.45 }, { 3.2, 1.45, 3.2, -1.45 }, { -3.2, 1.45, -3.2, -1.45 } }) do
        local ax, ay = at(l[1], l[2])
        local bx, by = at(l[3], l[4])
        for _, up in ipairs({ 0.45, 1.2 }) do
            if between(ax, ay, z + up, bx, by, z + up, me, 19) or between(bx, by, z + up, ax, ay, z + up, me, 19) then return false end
        end
    end
    return true
end
-- Is it standing there the way a parked car does? On its wheels, level, and where it was put. nil: it's gone.
function P.steady(car, x, y, z)
    local cx, cy, cz = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", car, false)
    if type(cx) ~= "number" then return nil end
    local up = N("ENTITY::GET_ENTITY_UPRIGHT_VALUE", "h->f32", car)
    if type(up) == "number" and up < 0.965 then return false, string.format("наклонено, вертикаль %.2f", up) end
    if x ~= nil and WorldNav.dist2d(cx, cy, x, y) > 1.6 then return false, "уехал" end
    if z ~= nil and math.abs(cz - z) > 1.3 then return false, string.format("%.1f м от земли там", cz - z) end
    if N("VEHICLE::IS_VEHICLE_ON_ALL_WHEELS", "h->b", car) == false then return false, "не на колёсах" end
    return true
end
-- Дорога рядом с местом: x, y, z, и в какую сторону идёт. Когда больше ничего не подходит: дорога всегда ровная.
function P.roadside(x, y, z, k)
    local o, w = buffer.create(16), buffer.create(16)
    local a = (k or 0) * 2.4
    local r = if k == nil then 0 else 8 + k * 6
    if N("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", x + math.cos(a) * r, y + math.sin(a) * r, z, o, w, 1) ~= true then return nil end
    return buffer.readf32(o, 0), buffer.readf32(o, 4), buffer.readf32(o, 8), buffer.readf32(w, 0) + math.pi / 2
end
P.car_fits = car_fits
-- Могла ли машина въехать оттуда? Без ступенек, обрывов или стен на пути, достаточно широкая всё время.
local function drivable(x, y, z, rx, ry, me)
    local far = WorldNav.dist2d(x, y, rx, ry)
    local dx, dy = (rx - x) / far, (ry - y) / far
    local last, lx, ly = z, x, y
    for d = 2, math.ceil(far), 2 do
        local nx, ny = x + dx * math.min(d, far), y + dy * math.min(d, far)
        local g = ground(nx, ny, last)
        if g == nil or math.abs(g - last) > 0.4 then return false end
        for _, s in ipairs({ -1.1, 1.1 }) do
            if between(lx - dy * s, ly + dx * s, last + 0.6, nx - dy * s, ny + dx * s, g + 0.6, me, 17) then return false end
        end
        last, lx, ly = g, nx, ny
    end
    return true
end
-- Место, куда никто не смотрит: переулок, за зданием, во дворе. На уровне улицы с проездом для машин, стены вокруг,
-- вне вида с улицы, и никто не торчит. cars: сколько должно влезть. Пара взглядов за вызов; лучшее так, и
-- закончился ли поиск.
function P.quiet(s, cx, cy, cz, me, near, cars, looks)
    s.n = s.n or 0
    local mx, my = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, false)
    for _ = 1, looks do
        s.n += 1
        local a, r = s.n * 2.4, 3 + math.sqrt(s.n) * 6
        local x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
        local z = ground(x, y, cz)
        if z ~= nil and not near_road(x, y, z) and outdoors(x, y, z) ~= false and (mx == nil or WorldNav.dist2d(x, y, mx, my) > 40) then
            -- проезд: дорога рядом, на той же высоте
            local face, gate = nil, 99
            for k = 0, 15 do
                local h = k * math.pi / 8
                for _, far in ipairs({ 8, 13, 19, 26, 34 }) do
                    if far >= gate then break end
                    local rx, ry = x + math.cos(h) * far, y + math.sin(h) * far
                    if near_road(rx, ry, z) then
                        local g = ground(rx, ry, z)
                        if g ~= nil and math.abs(g - z) < 1.3 and drivable(x, y, z, rx, ry, me) then face, gate = h, far end
                        break
                    end
                end
            end
            if face ~= nil and car_fits(x, y, z, face, me) then
                -- другие машины рядом или позади
                local spots, fx, fy = { { x, y, z } }, math.cos(face), math.sin(face)
                for _, o in ipairs({ { 0, 3.6 }, { 0, -3.6 }, { -6.8, 0 }, { -13.6, 0 }, { -6.8, 3.6 }, { -6.8, -3.6 } }) do
                    if #spots >= cars then break end
                    local ox, oy = x + fx * o[1] - fy * o[2], y + fy * o[1] + fx * o[2]
                    local g = ground(ox, oy, z)
                    if g ~= nil and math.abs(g - z) < 0.6 and not near_road(ox, oy, g) and car_fits(ox, oy, g, face, me) then table.insert(spots, { ox, oy, g }) end
                end
                local walls, side = 0, {}
                for k = 0, 7 do
                    local h = face + k * math.pi / 4
                    if between(x, y, z + 1.4, x + math.cos(h) * 13, y + math.sin(h) * 13, z + 1.4, me, 1) then
                        walls += 1
                        side[k] = true
                    end
                end
                local alley = side[2] == true and side[6] == true
                -- сколько улицы тебя видит
                local seen, all = 0, 0
                for k = 0, 11 do
                    local h = k * math.pi / 6
                    for _, far in ipairs({ 12, 20, 30, 42 }) do
                        local rx, ry = x + math.cos(h) * far, y + math.sin(h) * far
                        if near_road(rx, ry, z) then
                            all += 1
                            if not between(x, y, z + 1.5, rx, ry, (ground(rx, ry, z) or z) + 1.5, me, 1) then seen += 1 end
                            break
                        end
                    end
                end
                local people = 0
                for _, e in ipairs(near(x, y, z, 24, 1, 12)) do if e ~= me then people += 1 end end
                local hidden = if all == 0 then 0.7 else 1 - seen / all
                if walls >= 3 and hidden >= 0.5 and people <= 2 and #spots >= math.min(cars, 2) then
                    local score = walls * 0.6 + hidden * 4 + (if alley then 3 else 0) - people * 1.5 - r * 0.015 + #spots * 0.5
                    local this = { x = x, y = y, z = z, score = score, walls = walls, hidden = hidden, way = face, spots = spots, alley = alley, people = people, gate = gate }
                    s.list = s.list or {}
                    table.insert(s.list, this)
                    table.sort(s.list, function(p, q) return p.score > q.score end)
                    while #s.list > 5 do table.remove(s.list) end
                    s.best = s.list[1]
                end
            end
        end
    end
    return s.best, s.n >= 330
end
P.WAITING = { 0x43D7AD1C, 0x6DD7B1BD, 0x0567F8BF } -- sitting on the curb with a drink, on the ground with a smoke or a phone

-- Hideouts --------------------------------------------------------------------------------------------------------
-- Is there a wall (or anything solid) between two points? nil when the game doesn't say.
function P.blocked(ax, ay, az, bx, by, bz, me)
    local id = N("SHAPETEST::START_EXPENSIVE_SYNCHRONOUS_SHAPE_TEST_LOS_PROBE", "v3,v3,i32,h,i32->i32", ax, ay, az, bx, by, bz, 1, me, 7)
    if type(id) ~= "number" or id == 0 then return nil end
    local hit, at, normal, what = buffer.create(16), buffer.create(16), buffer.create(16), buffer.create(16)
    N("SHAPETEST::GET_SHAPE_TEST_RESULT", "i32,buf,buf,buf,buf,b->u32", id, hit, at, normal, what, false)
    return buffer.readu8(hit, 0) ~= 0, buffer.readf32(at, 0), buffer.readf32(at, 4)
end
-- Смотрит вокруг (cx, cy) на место, которое имеет смысл, и держит лучшее так в `s`. Пара взглядов за вызов.
--   hide  банда и её вещи: вне дороги, стены вокруг, не на виду с улицы
--   yard  чей-то дом: на участке, у здания, вне дороги
--   front  снаружи у заведения: у его стены, со стороны тротуара
-- Никогда на дороге, и никогда посреди открытого поля, когда есть что-нибудь лучше.
P.MODES = { hide = { 8, 5.5, 220 }, deal = { 7, 4.5, 200 }, yard = { 4, 4.5, 130 }, front = { 3.5, 2.2, 130 } }
function P.hideout(s, cx, cy, cz, me, foot, looks, mode)
    local how = P.MODES[mode or "hide"]
    s.n = s.n or 0
    s.why = s.why or { road = 0, slope = 0, foot = 0, close = 0 }
    local mx, my = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, false)
    for _ = 1, looks do
        s.n += 1
        local a, r = s.n * 2.4, 4 + math.sqrt(s.n) * how[1]
        local x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
        local z = ground(x, y, s.z or cz)
        local ok, unsure = z ~= nil, 0
        if ok and mx ~= nil and WorldNav.dist2d(x, y, mx, my) < 45 then -- not in front of your eyes
            ok = false
            s.why.close += 1
        end
        if ok then
            local clear = not near_road(x, y, z)
            for k = 0, 5 do
                clear = clear and not near_road(x + math.cos(k * 1.047) * how[2], y + math.sin(k * 1.047) * how[2], z)
            end
            if not clear then
                ok = false
                s.why.road += 1
            end
        end
        if ok then
            local flat = 0
            for k = 0, 5 do
                local g = ground(x + math.cos(k * 1.047) * 3, y + math.sin(k * 1.047) * 3, z)
                if g ~= nil and math.abs(g - z) < 0.7 then flat += 1 end
            end
            if flat < 4 then
                ok = false
                s.why.slope += 1
            elseif foot(x, y, z, 3) == nil then
                unsure = 1.5 -- the game's walking map isn't always loaded this far out: level ground will do, second choice
                s.why.foot += 1
            end
        end
        if ok then
            local roads, nearest, way = {}, 99, nil
            for k = 0, 11 do
                local h = k * math.pi / 6
                for _, far in ipairs({ 9, 16, 26, 40, 55 }) do
                    if near_road(x + math.cos(h) * far, y + math.sin(h) * far, z) then
                        table.insert(roads, { x + math.cos(h) * far, y + math.sin(h) * far })
                        if far < nearest then nearest, way = far, h end
                        break
                    end
                end
            end
            local walls = 0
            for k = 0, 7 do
                local h = k * math.pi / 4
                if P.blocked(x, y, z + 1.3, x + math.cos(h) * 16, y + math.sin(h) * 16, z + 1.3, me) then walls += 1 end
            end
            local seen, level_with = 0, #roads == 0
            for _, q in ipairs(roads) do
                local g = ground(q[1], q[2], z)
                if g ~= nil and math.abs(g - z) < 3 then level_with = true end
                if P.blocked(x, y, z + 1.5, q[1], q[2], (g or z) + 1.5, me) ~= true then seen += 1 end
            end
            local hidden = if #roads == 0 then 0.8 else 1 - seen / #roads
            local score
            if mode == "front" then
                score = math.min(walls, 4) * 0.8 + (if nearest <= 26 then 1.5 else 0) - r * 0.06 - (if walls == 0 then 3 else 0)
            elseif mode == "deal" then
                -- вне пути, но с дорогой прямо там, чтобы уехать
                score = math.min(walls, 4) * 0.5 + hidden * 2.5 + (if nearest <= 9 then 1.5 elseif nearest <= 26 then 3 elseif nearest <= 40 then 1 else 0) - r * 0.012 - (if walls == 0 then 2.5 else 0)
            elseif mode == "yard" then
                score = math.min(walls, 5) * 0.6 + hidden * 2 - (if nearest <= 9 then 1.5 else 0) - r * 0.05 - (if walls == 0 then 4 else 0)
            else
                score = walls * 0.5 + hidden * 5 - (if nearest <= 9 then 2.5 elseif nearest <= 16 then 1 else 0) - r * 0.012
                    - (if walls == 0 then 4 elseif walls >= 7 then 1.5 else 0)
            end
            score -= unsure
            if level_with and walls < 8 and (s.best == nil or score > s.best.score) then
                s.best = { x = x, y = y, z = z, score = score, walls = walls, hidden = hidden, roads = #roads, way = way }
            end
        end
    end
    return s.best, s.n >= how[3]
end
return P
