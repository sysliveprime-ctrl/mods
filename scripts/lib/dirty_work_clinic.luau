--!nonstrict
-- Dirty Work: больница. Два фельдшера и скорая ждут у обочины снаружи. Ты подъезжаешь, они бегут к машине,
-- открывают дверь и вытаскивают напарника; кто совсем плох — на плечах, кто ещё может стоять — ведут туда,
-- опираясь на кого-нибудь. В скорую, двери захлопнулись, и поехала с сиреной.
local WorldNav = require("world_nav")
local NpcDirector = require("npc_director")
local C = {}
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function there(h) return type(h) == "string" and vise.native.handle_valid(h) == true and N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function dead(h) return N("ENTITY::IS_ENTITY_DEAD", "h->b", h) == true end
local function where(h)
    local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, false)
    if type(x) == "number" then return x, y, z end
    return nil
end
local function unneeded(h)
    local b = buffer.create(16)
    buffer.writestring(b, 0, h)
    N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", b)
end
local function offset(e, x, y, z) return N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, x, y, z) end
C.on = {} -- filled in by the main script: curb, car_fits, park, near, near_people
C.tools = {} -- filled in by the wounds: how one person carries another
C.log = function(_) end
C.notify = function(_, _) end
C.result = function(_, _) end -- filled in: who, and whether they made it
local PULL = "gameplay@interaction_ped@veh_storage@car@sedan@remove"
local LIMP = "gameplay@locomotion@male_generic@injured@standing@generic@walk@stance_neutral"
local LEAN = "gameplay@locomotion@male_generic@assist@standing@walk"
local PUSH = "gameplay@locomotion@male_generic@carry@heavy@standing@two_hands@walk"
local LIE = "ambient@scenarios@beachchair@lying@sunbathe@male_a@base"
local GURNEY, HIGH = vise.mm3_64("prop_am_gurney_01a"), 0.76 -- where somebody lies on it, over its wheels
local MEDICS = { "s_m_x_aa_emt_00", "s_f_x_aa_emt_00" }
local cast = NpcDirector.Director.new({ default_cleanup_mode = "release" })
local show = nil
function C.busy() return show ~= nil end
function C.show() return show end
local function clear(s, keep)
    for _, p in ipairs(s.medics) do
        if there(p) then
            cast:untrack(p)
            if not keep then
                N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", p, false)
                NpcDirector.set_ambient_wander(p, { radius = 10 })
            end
            unneeded(p)
        end
    end
    if s.van ~= nil and there(s.van) then unneeded(s.van) end
    if s.bed ~= nil and there(s.bed) then
        N("ENTITY::DETACH_ENTITY", "h,b,b->", s.bed, true, true)
        unneeded(s.bed)
    end
end
local function remove(what, h)
    if h == nil or not there(h) then return end
    local b = buffer.create(16)
    N("ENTITY::DETACH_ENTITY", "h,b,b->", h, true, true)
    buffer.writestring(b, 0, h)
    N(what, "buf->", b)
end
-- Руки на каталке: она катится впереди того, кто её толкает.
local function push(s, ped, dt)
    if s.bed == nil or not there(s.bed) then return end
    if s.pusher ~= ped then
        s.pusher = ped
        N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", s.bed, false, false)
        N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", s.bed, ped, -1, 0, 1.1, -0.95, 0, 0, 0, false, false, false, false, 2)
    end
    s.grip = (s.grip or 0) - dt
    if s.grip > 0 then return end
    s.grip = 0.5
    local ok, on = pcall(vise.anim.is_playing, ped, PUSH, "walk_neutral")
    if not (ok and on == true) then C.tools.play(ped, PUSH, "walk_neutral", { loop = true, blend_in = 0.2, blend_out = 0.2, upper_body = true, secondary = true, movable = true }) end
end
-- Ты приближаешься к раненому: фельдшеры выходят. to: { x, y, name }.
function C.open(to)
    if show ~= nil then
        if show.to == to then return show end
        if show.m ~= nil then return nil end -- still busy with the last one
        clear(show)
    end
    show = { to = to, t = 0, tries = 0, medics = {}, calls = 0, step = "spot" }
    for _, d in ipairs({ PULL, LIMP, LEAN, PUSH, LIE }) do pcall(vise.anim.request_dict, d) end
    return show
end
-- Обочина снаружи, когда улица там загрузилась.
local function find(s, me)
    s.tries += 1
    if s.look == nil then
        local z = select(3, where(me)) or 10
        local o, w = buffer.create(16), buffer.create(16)
        s.look = { s.to[1], s.to[2], z = z }
        if N("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", s.to[1], s.to[2], z, o, w, 1) == true then
            local x, y = buffer.readf32(o, 0), buffer.readf32(o, 4)
            if WorldNav.dist2d(x, y, s.to[1], s.to[2]) < 130 then s.look = { x, y, z = buffer.readf32(o, 8) } end
        end
    end
    local stand, way, edge = C.on.curb(s.look, s.tries, me)
    if stand == nil then
        if s.tries > 130 then s.step = "none" C.log("нет обочины у " .. s.to[3]) end
        return
    end
    local ox, oy = edge[1] - stand[1], edge[2] - stand[2]
    local l = math.max(0.1, math.sqrt(ox * ox + oy * oy))
    ox, oy = ox / l, oy / l -- towards the road
    if ox * math.sin(way) - oy * math.cos(way) > 0 then way += math.pi end
    s.stand, s.way, s.out = stand, way, { ox, oy }
    -- где ты подъезжаешь, и скорая парой машин дальше
    s.pull = { edge[1] + ox * 1.5, edge[2] + oy * 1.5, edge[3] }
    for _, d in ipairs({ 12, 15, -12, -15, 19 }) do
        local x, y = s.pull[1] + math.cos(way) * d, s.pull[2] + math.sin(way) * d
        if s.van_at == nil and C.on.car_fits(x, y, edge[3], way, me) then s.van_at = { x, y, edge[3], way - math.pi / 2 } end
    end
    s.step, s.t = "people", 0
    C.log(string.format("фельдшеры ждут снаружи %s%s", s.to[3], if s.van_at then ", со скорой" else ""))
end
local function people(s, dt)
    if s.van_at ~= nil and s.van == nil and s.van_off == nil then
        s.parking = s.parking or {}
        local v = C.on.park(s.parking, "ambulance", s.van_at[1], s.van_at[2], s.van_at[3], s.van_at[4], dt, C.on.near)
        if v == false then s.van_off = true elseif v ~= nil then
            s.van = v
            N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v, true, true)
            N("VEHICLE::SET_VEHICLE_HAS_MUTED_SIRENS", "h,b->", v, true)
            N("VEHICLE::SET_VEHICLE_SIREN", "h,b->", v, true) -- lights only
            for _, d in ipairs({ 2, 3 }) do N("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", v, d, false, false) end
        end
    end
    if #s.medics < 2 and not s.calling and s.calls < 6 then
        s.calling = true
        s.calls += 1
        local i = #s.medics + 1
        local side = if i == 1 then 0.7 else -0.7
        local x, y = s.stand[1] + math.cos(s.way) * side, s.stand[2] + math.sin(s.way) * side
        cast:spawn_async({ model = MEDICS[i], x = x, y = y, z = s.stand[3] + 1, heading = math.atan2(s.out[2], s.out[1]) - math.pi / 2, search_radius = 3, snap_ground = false,
            timeout_ms = 10000, behavior = "none", tag = "medic", async_candidates = C.on.near_people }, function(ped, err)
            s.calling = false
            if ped == nil then C.log("a medic did not appear: " .. tostring(err)) return end
            if show ~= s then cast:delete(ped) return end
            N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
            N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
            table.insert(s.medics, ped)
        end)
    end
    -- каталка, рядом с ними
    if s.bed == nil and (s.bed_try or 0) < 8 and #s.medics == 2 then
        s.bed_wait = (s.bed_wait or 0) - dt
        if s.bed_wait <= 0 then
            s.bed_wait, s.bed_try = 0.6, (s.bed_try or 0) + 1
            local x, y, z = offset(s.medics[2], 0, 1.2, -0.95)
            if s.bed_try == 1 then N("STREAMING::REQUEST_MODEL", "u64->", GURNEY)
            elseif s.bed_at == nil and N("STREAMING::HAS_MODEL_LOADED", "u64->b", GURNEY) == true and type(x) == "number" then
                s.bed_at = { x, y, z }
                N("VISE::_CREATE_OBJECT", "u64,v3,b->i32", GURNEY, x, y, z, false)
            elseif s.bed_at ~= nil then
                for _, e in ipairs(C.on.near(s.bed_at[1], s.bed_at[2], s.bed_at[3], 3, 3, 40)) do
                    if s.bed == nil and N("ENTITY::GET_ENTITY_MODEL", "h->u64", e) == GURNEY then s.bed = e end
                end
                if s.bed ~= nil then
                    N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", s.bed, true, true)
                    push(s, s.medics[2], 1)
                end
            end
        end
    elseif s.bed ~= nil and there(s.medics[2]) then
        push(s, s.medics[2], dt)
    end
    if #s.medics >= 1 and s.m == nil then s.ready = true end
end
-- Куда подъезжать; nil пока снаружи никого нет.
function C.pull_up() return if show ~= nil and show.ready and show.m == nil then show.pull else nil end
-- Машина остановилась возле них. m: кто ранен (ped, car, seat, tail, chance, name). good: выживет ли.
-- Возвращает true, когда фельдшеры берут всё на себя.
function C.take(m, good)
    local s = show
    if s == nil or not s.ready or s.m ~= nil or not there(s.medics[1]) or dead(s.medics[1]) then return false end
    s.m, s.good, s.step, s.t = m, good, "run", 0
    s.walks = m.seat ~= "bed" and m.chance >= 72 -- can still stand, with help
    local x, y, z = where(s.medics[1])
    s.voice = false
    C.log(string.format("фельдшеры идут к машине за %s (%s)", m.name, if s.walks then "идёт сам" else "несут"))
    return x ~= nil and z ~= nil
end
local DOOR = { [0] = 1, [1] = 2, [2] = 3 }
local SIDE = { [0] = { 1.35, 0.15 }, [1] = { -1.35, -0.75 }, [2] = { 1.35, -0.75 } }
local function go(ped, x, y, z, fast)
    N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", ped, x, y, z, fast, string.rep("\0", 16), false, 0, -1)
end
local function door_spot(m, back)
    if m.seat == "bed" then return offset(m.car, 0, (m.tail or -2.5) - 0.8 - (back or 0), 0) end
    local o = SIDE[m.seat] or SIDE[0]
    return offset(m.car, o[1] + (if o[1] > 0 then 0.1 + (back or 0) else -0.1 - (back or 0)), o[2] - (back or 0) * 0.6, 0)
end
local function gone_wrong(s, why)
    C.log("фельдшеры сдались: " .. why)
    if s.m ~= nil then remove("PED::DELETE_PED", s.m.ped) end
    if s.m ~= nil and not s.told then s.told = true C.result(s.m, s.good) end
    clear(s)
    show = nil
end
local function deliver(s) -- they're in: gone from here
    local m = s.m
    remove("PED::DELETE_PED", m.ped)
    if s.aboard then remove("OBJECT::DELETE_OBJECT", s.bed) s.bed = nil end
    if not s.told then s.told = true C.result(m, s.good) end
end
function C.tick(dt, me)
    cast:tick(dt)
    local s = show
    if s == nil then return end
    s.t += dt
    local T, m = C.tools, s.m
    local px, py = where(me)
    if s.step == "spot" or s.step == "people" or s.step == "none" then
        s.wait = (s.wait or 0) - dt
        if s.wait > 0 or px == nil then return end
        s.wait = 0.08
        local far = WorldNav.dist2d(px, py, s.to[1], s.to[2])
        if far > 420 then clear(s) show = nil return end
        if s.step == "spot" and far < 150 then find(s, me) elseif s.step == "people" then people(s, 0.08) end
        return
    end
    local a, b = s.medics[1], s.medics[2]
    if not there(a) or dead(a) then gone_wrong(s, "фельдшер пропал") return end
    if not s.told and not there(m.ped) then gone_wrong(s, "пациент пропал") return end
    if b ~= nil and there(b) and s.step ~= "load" and s.step ~= "leave" then push(s, b, dt) end
    if s.step ~= "load" and s.step ~= "leave" and s.t > 45 then gone_wrong(s, "слишком долго на этапе " .. s.step) return end
    if s.step == "run" then
        if not there(m.car) then gone_wrong(s, "машина пропала") return end
        s.order = (s.order or 0) - dt
        local x, y, z = door_spot(m)
        if type(x) ~= "number" then gone_wrong(s, "нет двери") return end
        if s.order <= 0 then
            s.order = 1.5
            go(a, x, y, z, 3.0)
            if b ~= nil and there(b) then
                local bx, by, bz = door_spot(m, if s.bed ~= nil then 2.6 else 0.9)
                go(b, bx, by, bz, if s.bed ~= nil then 2.0 else 3.0)
            end
        end
        local ax, ay = where(a)
        local far = WorldNav.dist2d(ax or 0, ay or 0, x, y)
        if not s.voice and far < 9 then
            s.voice = true
            C.notify("Фельдшер", if m.chance >= 72 then "Мы его! Тихо, тихо. Опирайся на меня." else "Тут плохо! Дверь! Вытащите его, быстро!")
        end
        if far < 1.1 or (s.t > 7 and far < 2.6) or s.t > 11 then
            s.step, s.t = "door", 0
            NpcDirector.clear_tasks(a)
            if s.walks then m.ready = nil end
            N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", a, m.car, 700)
            if DOOR[m.seat] ~= nil then N("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", m.car, DOOR[m.seat], false, false) end
        end
    elseif s.step == "door" then
        if s.t < 0.55 then return end
        -- руки на них, и наружу
        s.step, s.t = "pull", 0
        T.play(a, PULL, "remove_ped1", { rate = 1.25, blend_in = 0.2, blend_out = 0.3 })
        if not s.walks then T.play(m.ped, PULL, "remove_ped2", { rate = 1.25, blend_in = 0.15, blend_out = 0.2 }) end
    elseif s.step == "pull" then
        if s.t < 0.6 then return end
        if s.from == nil then
            local x, y, z = where(m.ped)
            local ax, ay, az = where(a)
            local h = T.facing(a)
            s.from = { (x - ax) * math.cos(h) + (y - ay) * math.sin(h), -(x - ax) * math.sin(h) + (y - ay) * math.cos(h), z - az, T.facing(m.ped) - h }
            N("ENTITY::DETACH_ENTITY", "h,b,b->", m.ped, true, true)
            N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", m.ped, false, false)
            NpcDirector.clear_tasks(m.ped, true)
            N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", m.ped, x, y, z, false, false, false, 0.0)
            m.limp, m.tried, m.hangs = 0, 0, false
        end
        local to = if s.walks then { -0.42, 0.04, 0, 0 } else T.SHOULDER
        local k = T.ease((s.t - 0.6) / 0.95)
        T.steady(m.ped, a, s.from[1] + (to[1] - s.from[1]) * k, s.from[2] + (to[2] - s.from[2]) * k + math.sin(k * math.pi) * 0.12, s.from[3] + (to[3] - s.from[3]) * k, T.bend(s.from[4], to[4], k))
        if s.walks then
            if not s.up then
                s.up = true
                T.wake(m.ped, 0.6)
                T.play(m.ped, LIMP, "move", { loop = true, blend_in = 0.2, blend_out = 0.2 })
            end
        else
            T.limp(m, dt)
        end
        if k >= 1 and s.t > 1.9 then
            if not s.walks then T.shoulder(m.ped, a, to[1], to[2], to[3], to[4]) end
            local flat = not s.walks and s.bed ~= nil and there(s.bed) and b ~= nil and there(b)
            s.step, s.t, s.order = if flat then "lay" else "away", 0, 0
            if DOOR[m.seat] ~= nil then s.shut = 1.1 end
            if b ~= nil and there(b) and there(m.car) then N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", b, m.car, 900) end
            C.log("у них " .. m.name)
        end
    elseif s.step == "lay" then
        -- на каталку, на спину
        if s.shut ~= nil and s.t > s.shut and s.lying then
            s.shut = nil
            if there(m.car) then N("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", m.car, DOOR[m.seat], false) end
        end
        if not there(s.bed) or not there(b) then s.step, s.t = "away", 0 return end
        if s.lying == nil then
            T.limp(m, dt)
            T.arm(m, a, dt)
            local x, y, z = offset(s.bed, 0.75, 0, 0)
            local ax, ay = where(a)
            s.order -= dt
            if s.order <= 0 then
                s.order = 1.5
                NpcDirector.clear_tasks(b, false)
                s.grip = 0
                go(a, x, y, z + 0.95, 1.4)
            end
            if WorldNav.dist2d(ax or 0, ay or 0, x, y) < 0.8 or s.t > 5 then
                s.lying, s.t = 0, 0
                NpcDirector.clear_tasks(a)
                pcall(vise.anim.stop, a, T.CARRIED, "carriedbyhuman_exp_ped1", 0.3)
                N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", a, s.bed, 500)
                local px1, py1, pz1 = where(m.ped)
                local gx, gy, gz = where(s.bed)
                local h = T.facing(s.bed)
                s.from = { (px1 - gx) * math.cos(h) + (py1 - gy) * math.sin(h), -(px1 - gx) * math.sin(h) + (py1 - gy) * math.cos(h), pz1 - gz, T.facing(m.ped) - h }
                N("ENTITY::DETACH_ENTITY", "h,b,b->", m.ped, true, true)
                NpcDirector.clear_tasks(m.ped, true)
                N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", m.ped, false, false)
                T.play(m.ped, LIE, "base", { loop = true, blend_in = 0.45, blend_out = 0.2 })
                s.shut = 1.4
            end
            return
        end
        local k = T.ease(s.t / 0.9)
        if k < 1 or not s.settled then
            s.settled = k >= 1
            N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", m.ped, s.bed, 0, s.from[1] * (1 - k), s.from[2] * (1 - k), s.from[3] + (HIGH - s.from[3]) * k, 0, 0, T.bend(s.from[4], 0, k), false, false, false, false, 2)
        end
        if s.t > 1.9 then
            s.step, s.t, s.order = "away", 0, 0
            C.log(m.name .. " на каталке")
        end
    elseif s.step == "away" then
        if s.shut ~= nil and s.t > s.shut then
            s.shut = nil
            if there(m.car) then N("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", m.car, DOOR[m.seat], false) end
        end
        if s.lying ~= nil then
            s.flat = (s.flat or 0) - dt
            if s.flat <= 0 then
                s.flat = 0.5
                local ok, on = pcall(vise.anim.is_playing, m.ped, LIE, "base")
                if not (ok and on == true) then T.play(m.ped, LIE, "base", { loop = true, blend_in = 0.2, blend_out = 0.2 }) end
            end
        elseif s.walks then
            s.sway = (s.sway or 0) - dt
            if s.sway <= 0 then
                s.sway = 0.5
                local ok, on = pcall(vise.anim.is_playing, m.ped, LIMP, "move")
                if not (ok and on == true) then T.play(m.ped, LIMP, "move", { loop = true, blend_in = 0.2, blend_out = 0.2 }) end
                ok, on = pcall(vise.anim.is_playing, a, LEAN, "move_left")
                if not (ok and on == true) then T.play(a, LEAN, "move_left", { loop = true, blend_in = 0.25, blend_out = 0.25, upper_body = true, secondary = true, movable = true }) end
            end
        else
            T.limp(m, dt)
            T.arm(m, a, dt)
        end
        -- в зад скорой, или к дверям больницы
        local x, y, z = nil, nil, nil
        if s.van ~= nil and there(s.van) then x, y, z = offset(s.van, 0, -4.3, 0) end
        if type(x) ~= "number" then x, y, z = s.to[1], s.to[2], s.stand[3] end
        s.order -= dt
        if s.order <= 0 then
            s.order = 3
            if s.lying ~= nil then
                go(b, x, y, z, 1.6) -- the one with the gurney leads, the other keeps up beside it
                local wx, wy, wz = offset(s.bed, 0.95, 1.2, 0.95)
                go(a, wx, wy, wz, 1.6)
                s.order = 1.2
            else
                go(a, x, y, z, if s.walks then 1.0 else 1.6)
                if s.t > 1.6 and b ~= nil and there(b) then go(b, x + 1.4, y + 0.8, z, 1.6) end
            end
        end
        local ax, ay = where(if s.lying ~= nil then b else a)
        local seen = N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", a) == true
        local far = WorldNav.dist2d(ax or 0, ay or 0, x, y)
        local yours = WorldNav.dist2d(px or 0, py or 0, ax or 0, ay or 0)
        if far < (if s.lying ~= nil then 2.2 else 1.3) or (s.t > 14 and (not seen or yours > 60)) or s.t > 32 then
            s.step, s.t = "load", 0
            NpcDirector.clear_tasks(a)
            if s.van ~= nil and there(s.van) then N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", a, s.van, 700) end
        end
    elseif s.step == "load" then
        if s.t < 0.7 then return end
        if s.van == nil or not there(s.van) then deliver(s) clear(s) show = nil return end
        if s.lie == nil then
            s.lie = true
            pcall(vise.anim.stop, a, T.CARRIED, "carriedbyhuman_exp_ped1", 0.25)
            pcall(vise.anim.stop, a, LEAN, "move_left", 0.25)
            if s.lying ~= nil and there(s.bed) then -- gurney and all
                s.aboard = true
                if there(b) then pcall(vise.anim.stop, b, PUSH, "walk_neutral", 0.25) end
                N("ENTITY::DETACH_ENTITY", "h,b,b->", s.bed, true, true)
                N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", s.bed, s.van, 0, 0, -2.0, -0.05, 0, 0, 0, false, false, false, false, 2)
                return
            end
            N("ENTITY::DETACH_ENTITY", "h,b,b->", m.ped, true, true)
            NpcDirector.clear_tasks(m.ped, true)
            T.play(m.ped, T.IN_BED, "carriedbyveh", { loop = true, blend_in = 0.1, blend_out = 0.2 })
            N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", m.ped, s.van, 0, -0.77, -1.9, 0.35, 0, 0, 0, false, false, false, false, 2)
            return
        end
        if s.t > 2.1 and not s.closed then
            s.closed = true
            for _, d in ipairs({ 2, 3 }) do N("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", s.van, d, false) end
            if b ~= nil and there(b) then N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", b, s.van, 15000, 0, 2.0, 1) end
            N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", a, s.van, 15000, -1, 2.0, 1)
        end
        if s.t > 3.2 and not s.told then deliver(s) end -- behind closed doors
        if s.told and s.t > 4 then s.step, s.t = "leave", 0 end
    elseif s.step == "leave" then
        if there(s.van) and N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", a, s.van, false) == true and (b == nil or not there(b) or N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", b, s.van, false) == true or s.t > 10) then
            N("VEHICLE::SET_VEHICLE_HAS_MUTED_SIRENS", "h,b->", s.van, false)
            N("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", s.van, true, true, false)
            N("TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", a, s.van, 24.0, 787004, false)
            N("PED::SET_PED_KEEP_TASK", "h,b->", a, true)
            C.log("скорая уезжает")
            clear(s, true)
            show = nil
        elseif s.t > 25 then
            clear(s)
            show = nil
        end
    end
end
function C.stop()
    local s = show
    show = nil
    if s ~= nil then
        if s.m ~= nil and there(s.m.ped) then
            N("ENTITY::DETACH_ENTITY", "h,b,b->", s.m.ped, true, true)
            N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", s.m.ped, true, true)
            unneeded(s.m.ped)
        end
        clear(s)
    end
end
return C
