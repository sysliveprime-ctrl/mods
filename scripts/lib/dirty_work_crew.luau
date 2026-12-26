--!nonstrict
-- Dirty Work: больше одного напарника. До четырёх человек: трое могут ехать с тобой, двое — привести свою машину и
-- следовать за тобой туда. Первый — твой напарник как таковой; остальные здесь, у каждого свой характер (используют
-- напарнический, см. основной скрипт). Друзья, отработавшие дважды подряд, пропадают с радаров на пару минут.
local Keys = require("dirty_work_keys")
local WorldNav = require("world_nav")
local NpcDirector = require("npc_director")
local C = {}
C.MOST, C.CARS, C.OWN = 5, 2, 4 -- people, cars they bring, and how many can go in those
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
local function riding(h) return N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true end
local function speed(h) return N("ENTITY::GET_ENTITY_SPEED", "h->f32", h) or 0 end
local function unneeded(h)
    local b = buffer.create(16)
    buffer.writestring(b, 0, h)
    N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", b)
end
-- Заполняется основным скриптом: что он уже умеет делать с напарником.
C.on = {}
C.log = function(_) end
C.notify = function(_, _) end

-- Пропажа с радаров ------------------------------------------------------------------------------------------------------
C.resting = {} -- name = seconds left
C.streak = {} -- name = jobs in a row
C.tired = {} -- name = seconds until they lay low, once they've left you
local function keep()
    local out = {}
    for name, t in pairs(C.resting) do table.insert(out, name .. ":" .. math.floor(t)) end
    vise.storage.set("resting", table.concat(out, ";"))
end
function C.load()
    local raw = vise.storage.get("resting")
    if type(raw) ~= "string" then return end
    for name, t in string.gmatch(raw, "([^:;]+):(%d+)") do C.resting[name] = tonumber(t) end
end
-- Минут, пока они не ответят снова, или nil.
function C.away(name)
    local t = C.resting[name]
    return if t ~= nil then math.max(1, math.ceil(t / 60)) else nil
end
-- Дело с этими друзьями кончено. Дважды подряд — достаточно надолго.
function C.worked(names)
    local now = {}
    for _, name in ipairs(names) do
        now[name] = (C.streak[name] or 0) + 1
        if now[name] >= 2 then
            now[name] = nil
            C.tired[name] = 2 -- пока с тобой — работают дальше; остальное придёт, когда они уйдут домой
        end
    end
    C.streak = now
    keep()
end
local save_wait = 0
local function rest_step(dt)
    for name, t in pairs(C.tired) do
        if not C.on.here(name) then
            C.tired[name] = t - dt
            if t - dt <= 0 then
                C.tired[name] = nil
                C.resting[name] = 240 + math.random(0, 120)
                C.notify(name .. " ПРОПАЛ С РАДАРА", "Лежит низом, отдыхает. Вернётся часа через " .. C.away(name) .. ".")
                keep()
            end
        end
    end
    if next(C.resting) == nil then return end
    for name, t in pairs(C.resting) do
        C.resting[name] = t - dt
        if t - dt <= 0 then
            C.resting[name] = nil
            C.notify(name, "Я вернулся. Зови, как будет дело.")
            keep()
        end
    end
    save_wait -= dt
    if save_wait <= 0 then
        save_wait = 20
        keep()
    end
end

-- Остальные --------------------------------------------------------------------------------------------------------
local SHARED = { alarm = true, crew = true, meet = true }
local cast = NpcDirector.Director.new({ default_cleanup_mode = "release" })
C.mates = {}
local function drop_ask(m)
    if m.asks then C.on.unask(m) m.asks = nil end
end
-- список: { { name, model, smart, hired, drives, host } }; host: чья машина для поездки (место в списке), когда не твоя. d: дело, чужую тревогу и врагов они разделяют.
function C.gather(d, list)
    local kept = {}
    C.kept = kept
    for i = #C.after, 1, -1 do
        local o = C.after[i]
        for k, p in ipairs(list) do
            if p.name == o.partner_name and not o.over and o.partner ~= nil and there(o.partner) and not dead(o.partner) and kept[k] == nil then
                drop_ask(o)
                kept[k] = o
                table.remove(C.after, i)
                break
            end
        end
    end
    C.dismiss()
    C.mates, C.riders = {}, {}
    for i, p in ipairs(list) do
        table.insert(C.mates, setmetatable({ partner_name = p.name, partner_model = p.model, smart = p.smart, hired = p.hired, drives = p.drives, extra = true, car_kind = p.car, mode = if p.ahead then "ahead" else nil,
            friend = p.hired == nil, n = i, seat = math.min(2, i), t = 0, look = i * 0.07, tries = 0, partner = false, p_clock = 0, d = d }, { __index = function(_, k) return if SHARED[k] then d[k] else nil end }))
    end
    local mine, full = 0, {}
    for i, m in ipairs(C.mates) do
        m.partner = nil
        local o = kept[i]
        if o ~= nil then -- already here: no waiting, no pickup
            m.partner, m.with, m.suited, m.grouped, m.t = o.partner, true, true, o.grouped, 0
            m.car, m.car_kind, m.since, m.still, m.lost = o.car, o.car_kind or m.car_kind, 9, 0, 0
            m.drives = o.car ~= nil and there(o.car)
            m.mode, m.due = if m.drives and list[i].ahead then "ahead" else nil, 60
            C.on.ready(m, m.partner)
            C.log(m.partner_name .. " идёт сразу за тобой")
        end
        local h = list[i].host
        if h ~= nil then
            m.host = C.mates[h]
            full[h] = (full[h] or 0) + 1
            m.seat = full[h] - 1 -- shotgun first, then the back
            m.host.party = 1 + full[h]
        elseif not m.drives then
            mine += 1
            m.seat = math.min(2, mine)
        end
    end
    -- пришедшие с тобой сохраняют свои места, даже в чужой машине
    for i, o in pairs(kept) do
        local m = C.mates[i]
        if o.host ~= nil then
            local h = if o.host == C.lead then C.lead else nil
            for k, x in pairs(kept) do if x == o.host then h = C.mates[k] end end
            if h ~= nil and h ~= m then m.host, m.seat, m.drives, m.car = h, o.seat, false, nil end
        elseif m.host ~= nil and kept[table.find(C.mates, m.host) or 0] == nil then
            m.host = nil -- their ride isn't here yet: with you
        end
    end
end
-- Кто-то из прошлого дела, взятый из стоящих вокруг: их записи, с машиной, на которой ездят.
function C.take(name)
    for i, o in ipairs(C.after) do
        if o.partner_name == name and not o.over and o.partner ~= nil and there(o.partner) and not dead(o.partner) then
            drop_ask(o)
            table.remove(C.after, i)
            return o
        end
    end
    return nil
end
-- Твой напарник как таковой уже имеет свою машину.
function C.lead_drives(lead, o)
    if o.car == nil or not there(o.car) then return end
    C.hands(lead)
    local m = C.lead
    m.drives, m.car, m.car_kind, m.mode, m.grouped, m.since = true, o.car, o.car_kind, nil, o.grouped, 9
    for _, list in ipairs({ C.mates, C.after }) do for _, x in ipairs(list) do if x.host == o then x.host = m end end end
end
-- Все из прошлого дела, кто ещё с тобой: { name, drives, host }.
function C.around()
    local out = {}
    for _, o in ipairs(C.after) do
        if not o.over and o.partner ~= nil and there(o.partner) and not dead(o.partner) then table.insert(out, { name = o.partner_name, drives = o.drives == true and o.car ~= nil, person = o.person or o.hired }) end
    end
    return out
end
-- Люди, едущие в машине этого.
C.lead = nil -- your partner proper, while he drives (or rides in) a car you gave him
local function everyone()
    local out = {}
    if C.lead ~= nil then table.insert(out, C.lead) end
    for _, m in ipairs(C.mates) do table.insert(out, m) end
    return out
end
function C.riding_with(m)
    local out = {}
    for _, o in ipairs(everyone()) do if o.host == m and not o.over and not o.partner_down then table.insert(out, o) end end
    for _, o in ipairs(C.after) do if o.host == m and not o.over then table.insert(out, o) end end
    return out
end
function C.ours(ped)
    for _, m in ipairs(C.after) do if m.partner ~= nil and m.partner == ped then return true end end
    for _, m in ipairs(C.mates) do if m.partner ~= nil and m.partner == ped then return true end end
    return false
end
function C.up() -- how many are still with you
    local n = 0
    for _, m in ipairs(C.mates) do if m.partner ~= nil and not m.partner_down then n += 1 end end
    return n
end
local calling = false
local function make(m, x, y, z, heading, done)
    calling = true
    m.tries += 1
    cast:spawn_async({ model = m.partner_model, x = x, y = y, z = z, heading = heading, search_radius = 3, snap_ground = false, timeout_ms = 12000, behavior = "none",
        tag = "mate", async_candidates = C.on.near_people }, function(ped, err)
        calling = false
        if ped == nil then C.log(m.partner_name .. " не появился: " .. tostring(err)) return end
        if m.over then cast:delete(ped) return end
        m.partner = ped
        N("PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", ped, 1862763509)
        N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
        C.on.ready(m, ped)
        done(ped)
    end)
end
-- Место, где встать рядом с напарником.
local function beside(m, at, me)
    for i = 0, 11 do
        local a, r = m.n * 2.1 + i * 0.9, 1.5 + (i // 6) * 1.1
        local x, y = at[1] + math.cos(a) * r, at[2] + math.sin(a) * r
        local z = C.on.standable(x, y, at[3], me, 0.35)
        if z ~= nil and C.on.clear({ x, y, z }, at, me) then return { x, y, z } end
    end
    return at
end
-- Кусток дороги позади тебя, чтобы появиться на ней: x, y, z, курс. Далеко достаточно, чтобы ты этого не видел.
local function road_behind(me, k)
    local x, y, z = where(me)
    local h = N("ENTITY::GET_ENTITY_HEADING", "h->f32", me) or 0
    local a = h + math.pi / 2 + math.pi + ((k % 5) - 2) * 0.5
    local r = 55 + (k % 4) * 14
    local o, w = buffer.create(16), buffer.create(16)
    if N("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", x + math.cos(a) * r, y + math.sin(a) * r, z, o, w, 1) ~= true then return nil end
    local nx, ny, nz = buffer.readf32(o, 0), buffer.readf32(o, 4), buffer.readf32(o, 8)
    local far = WorldNav.dist2d(x, y, nx, ny)
    if far < 42 or far > 150 or math.abs(nz - z) > (if k > 12 then 7 else 4) then return nil end -- your road, not the one up the hill
    for _, v in ipairs(C.on.near(nx, ny, nz, 7, 2, 4)) do if there(v) then return nil end end
    local way = buffer.readf32(w, 0)
    -- из двух путей, куда идёт дорога, тот, что ведёт к тебе
    if -(x - nx) * math.sin(way) + (y - ny) * math.cos(way) < 0 then way += math.pi end
    return nx, ny, nz, way
end
-- Что-то, скрытое от твоего взгляда, висит там, заморожено, пока не велено загрузить землю вокруг: никакой приказ его не двигает.
local function awake(h)
    N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
    N("ENTITY::SET_ENTITY_LOAD_COLLISION_FLAG", "h,b->", h, true)
    N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", h, false)
end
C.behind, C.awake = road_behind, awake
local STYLE = 786603 -- keeps to the road, stops for lights only when there's time
-- Как и другой ведущий: вдали они берут дорогу к месту, где ты, вблизи — встают за твоей машиной. Оторвутся,
-- когда ты уезжаешь, едут примерно с твоей скоростью и догоняют потерянное, не висая у тебя на бампере.
local CALM, HARD = 786475 - 262144, 787004 - 262144 -- (без «любых коротких путей»: никаких грунтовых дорог через холм); ни один не ждёт на светофорах; второй объезжает всё, что встречается
local function place_in_line(m)
    local n = 0
    for _, o in ipairs(C.drivers()) do
        if o == m then return n end
        if o.partner ~= nil and (o.mode == nil or o.mode == "fetch") then n += 1 end
    end
    return n
end
local function pace(m, fast, far) -- how fast to go now: your speed, and more the further behind they are
    local over = far - m.gap
    local top = C.kind(m)[4]
    if fast < 1.5 and over < 6 then return 6 end
    return math.clamp(fast + math.clamp(over * 0.45, -4, 22), 7, top)
end
local function follow(m, v, far)
    local x, y, z = where(v)
    if x == nil then return end
    local fast = speed(v)
    m.order = "follow"
    m.gap = 9 + math.min(9, math.floor(fast * 0.3)) + place_in_line(m) * 9
    N("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", m.car, true, true, false)
    N("PED::SET_DRIVER_ABILITY", "h,f32->", m.partner, 1.0)
    N("PED::SET_DRIVER_AGGRESSIVENESS", "h,f32->", m.partner, if fast > 20 or far > 45 then 0.9 else 0.5)
    local style = if m.d.alarm or far > 45 or fast > 22 then HARD else CALM
    m.style = style
    if far < 90 and riding(C.me) then
        m.how = "behind"
        N("TASK::TASK_VEHICLE_FOLLOW", "h,h,h,f32,u32,i32,b->", m.partner, m.car, v, math.max(14, pace(m, fast, far)), style, m.gap, false)
    else
        m.how = "to you"
        N("TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u64,i32,f32,f32->", m.partner, m.car, x, y, z, math.clamp(fast + C.kind(m)[3] + 6, 22, C.kind(m)[4]), 1, "0x0", style, 8.0, -1.0)
    end
    N("PED::SET_PED_KEEP_TASK", "h,b->", m.partner, true)
    m.closest = far
end
-- Между приказами: тот же приказ, с твоей скоростью.
local function keep_up(m, v, far)
    local fast = speed(v)
    m.power = if far > 30 then 1 + math.min(1.2, (far - 30) / 50) else 1
    if m.power ~= m.had_power then
        m.had_power = m.power
        N("VEHICLE::SET_VEHICLE_CHEAT_POWER_INCREASE", "h,f32->", m.car, m.power)
    end
    if m.how == "behind" then
        N("TASK::SET_DRIVE_TASK_CRUISE_SPEED", "h,f32->", m.partner, pace(m, fast, far))
        local style = if m.d.alarm or far > 45 or fast > 22 then HARD else CALM
        if style ~= m.style then
            m.style = style
            N("TASK::SET_DRIVE_TASK_DRIVING_STYLE", "h,u32->", m.partner, style)
        end
    end
    -- ты поехал, а они всё ещё стоят: скажи им ещё раз, сейчас
    local asleep = fast > 3 and speed(m.car) < 1.2 and far > m.gap + 1
    m.asleep = if asleep then (m.asleep or 0) + 0.25 else 0
    return m.asleep >= 0.5 and m.since > 1.4
end
local function arrive(m, me, dt) -- in a car of their own, coming up behind you
    if m.parking == nil then
        m.k = (m.k or 0) + 1
        local x, y, z, h = road_behind(me, m.k)
        if x == nil then return end
        m.parking = { model = C.on.car(m), x = x, y = y, z = z, h = h }
    end
    local p = m.parking
    local car = C.on.park(p, p.model, p.x, p.y, p.z, p.h, dt, C.on.near)
    if car == nil then return end
    m.parking = nil
    if car == false then return end
    awake(car)
    N("ENTITY::SET_ENTITY_DYNAMIC", "h,b->", car, true)
    N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", car, false, 0, false)
    m.car = car
    if m.car_kind == 5 then C.on.fit(car) end
    if m.car_kind == 1 then N("VEHICLE::MODIFY_VEHICLE_TOP_SPEED", "h,f32->", car, 15.0) end
    if m.car_kind == 2 then
        N("VEHICLE::SET_VEHICLE_STRONG", "h,b->", car, true)
        N("VEHICLE::SET_VEHICLE_TYRES_CAN_BURST", "h,b->", car, false)
    end
    C.log(m.partner_name .. "'s car is here")
end
-- Потеряли тебя или застряли: возвращаются за угол, позади тебя, за рулём. Никогда, пока ты это видишь.
local function catch_up(m, me)
    local ped, car = m.partner, m.car
    if N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", car) == true or N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", ped) == true then return false end
    m.k = (m.k or 0) + 1
    local x, y, z, h = road_behind(me, m.k)
    if x == nil then return false end
    if m.grouped then N("PED::REMOVE_PED_FROM_GROUP", "h->", ped) m.grouped = nil end
    if N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", ped, car, false) ~= true then N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, car, -1) end
    N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", car, x, y, z + 0.9, false, false, false, 0.0)
    N("ENTITY::SET_ENTITY_HEADING", "h,f32->", car, h)
    awake(car)
    N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", car, false, 0, false)
    m.lost, m.order, m.closest, m.still = 0, nil, nil, 0
    C.log(m.partner_name .. " caught up")
    return true
end
-- Кто-то, едущий с тобой, всё ещё в пути к машине.
local function still_boarding(m, dt)
    local wait = false
    for _, o in ipairs(C.riding_with(m)) do
        if o.partner ~= nil and there(o.partner) and not dead(o.partner) and N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", o.partner, m.car, false) ~= true then
            local x, y = where(o.partner)
            local cx, cy = where(m.car)
            if x ~= nil and cx ~= nil and WorldNav.dist2d(x, y, cx, cy) < 30 then wait = true end
        end
    end
    m.held = if wait then (m.held or 0) + dt else 0
    return wait and m.held < 9
end
local function drive_to(m, x, y, z, fast, style, stop)
    N("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", m.car, true, true, false)
    N("PED::SET_DRIVER_ABILITY", "h,f32->", m.partner, 1.0)
    N("TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u64,i32,f32,f32->", m.partner, m.car, x, y, z, fast, 1, "0x0", style, stop or 8.0, -1.0)
    N("PED::SET_PED_KEEP_TASK", "h,b->", m.partner, true)
end
local function node(x, y, z)
    local o, w = buffer.create(16), buffer.create(16)
    if N("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", x, y, z, o, w, 1) ~= true then return nil end
    return buffer.readf32(o, 0), buffer.readf32(o, 4), buffer.readf32(o, 8), buffer.readf32(w, 0)
end
-- Где они бросают машину, когда ты пешком: в линию позади твоей, или впереди неё; иначе вдоль дороги, по которой ты идёшь.
-- На твоём уровне, где встанет машина, и никогда там, куда едет кто-то другой из твоих.
local function berth(m, me)
    local px, py, pz = where(me)
    if px == nil then return nil end
    local function good(x, y, z, h)
        local g, exact = WorldNav.resolve_ground_z(x, y, z, z)
        if exact ~= true or math.abs(g - pz) > 4.5 or WorldNav.dist2d(x, y, px, py) > 48 then return nil end
        for _, o in ipairs(C.drivers()) do
            if o ~= m and o.berth ~= nil and WorldNav.dist2d(x, y, o.berth[1], o.berth[2]) < 6 then return nil end
        end
        for _, v in ipairs(C.on.near(x, y, g, 3.6, 2, 6)) do if v ~= m.car and there(v) then return nil end end
        if not C.on.car_fits(x, y, g, h + math.pi / 2, me) then return nil end
        return { x, y, g, h, px, py }
    end
    local car = C.ridden
    if car ~= nil and there(car) and car ~= m.car then
        local x, y, z = where(car)
        if WorldNav.dist2d(x, y, px, py) < 40 and math.abs(z - pz) < 6 then
            local h = N("ENTITY::GET_ENTITY_HEADING", "h->f32", car) or 0
            local fx, fy = -math.sin(h), math.cos(h)
            for _, k in ipairs({ -1, -2, -3, 1, 2, -4, 3 }) do
                local b = good(x + fx * k * 7.4, y + fy * k * 7.4, z, h)
                if b ~= nil then return b end
            end
        end
    end
    m.tries_b = (m.tries_b or 0) + 1
    for i = 0, 5 do
        local a, far = m.tries_b * 1.3 + i * 1.05, 5 + i * 4
        local nx, ny, nz, h = node(px + math.cos(a) * far, py + math.sin(a) * far, pz)
        if nx ~= nil and math.abs(nz - pz) < 5 then
            for _, side in ipairs({ 3.4, 5, 0 }) do -- at the right-hand edge of it
                local b = good(nx + math.cos(h) * side, ny + math.sin(h) * side, nz, h)
                if b ~= nil then return b end
            end
        end
    end
    return nil
end
-- В пути к тому месту. истина, когда машина стоит там, где должна.
local function parked(m, me, dt, far)
    local ped, car = m.partner, m.car
    local px, py, pz = where(me)
    local cx, cy, cz = where(car)
    if car == C.ridden and far < 40 then return true end -- you just got out of it
    local b = m.berth
    if b ~= nil and WorldNav.dist2d(px, py, b[5], b[6]) > 26 then b = nil m.berth = nil end -- you walked on
    if b == nil then
        m.berth_wait = (m.berth_wait or 0) - dt
        if m.berth_wait <= 0 then
            m.berth_wait = 0.5
            b = berth(m, me)
            if b ~= nil then m.berth, m.berth_t, m.order = b, 0, nil end
        end
    end
    local level = math.abs(cz - pz) < 4.5
    if b == nil then
        m.no_berth = (m.no_berth or 0) + dt
        if level and (far < 16 or (far < 40 and m.still > 3)) then return true end
        if m.order ~= "follow" or m.behind ~= me or m.since > 5 then
            m.behind, m.since = me, 0
            follow(m, me, far)
        end
        if m.no_berth > 12 and (not level or far > 60) then m.no_berth = 6 catch_up(m, me) end
        return false
    end
    m.no_berth = 0
    m.berth_t += dt
    local left = WorldNav.dist2d(cx, cy, b[1], b[2])
    if level and (left < 3.5 or (left < 9 and m.still > 1.2) or (far < 20 and m.still > 5)) then return true end
    if m.order ~= "park" or m.since > 5 then
        m.order, m.since = "park", 0
        drive_to(m, b[1], b[2], b[3], if left > 150 then 26 elseif left > 45 then 16 else 8, CALM, 2.5)
    end
    if m.berth_t > (if left > 150 then 30 else 14) or m.still > 5 then
        -- не выходит: они просто там, как только ты отвернёшься
        if N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", car) ~= true and N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", ped) ~= true then
            N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", car, b[1], b[2], b[3] + 0.9, false, false, false, 0.0)
            N("ENTITY::SET_ENTITY_HEADING", "h,f32->", car, b[4])
            awake(car)
            N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", car, false, 0, false)
            C.log(m.partner_name .. " припарковался рядом с тобой")
            return true
        end
    end
    return false
end
local function inside_wheel(ped, car) return N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, -1) == ped end
local set_mode
-- Кто-то со своей машиной. Ты ведёшь: они за рулём позади тебя. Выходишь: доезжают до тебя,
-- паркуются, выходят и остаются с тобой. Садиться обратно: они тоже. Сколько угодно.
local function drive(m, me, dt)
    local ped, car = m.partner, m.car
    if not there(car) or dead(car) then m.car, m.drives = nil, false return end
    local x, y = where(ped)
    local px, py = where(me)
    local cx, cy = where(car)
    if x == nil or px == nil or cx == nil then return end
    local far = WorldNav.dist2d(cx, cy, px, py)
    local mine = if riding(me) then N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) else nil
    local driving = mine ~= nil and there(mine) and mine ~= car
    if mine == nil and N("PED::IS_PED_GETTING_INTO_A_VEHICLE", "h->b", me) == true and N("PED::GET_VEHICLE_PED_IS_ENTERING", "h,b->h", me, false) ~= car then
        if not inside_wheel(ped, car) then driving = true else return end -- hands on the wheel, wait for you to go
    end
    if mine == car and inside_wheel(ped, car) then set_mode(m, "run") return end
    local inside = N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", ped, car, false) == true
    m.still = if inside and speed(car) < 1 then (m.still or 0) + dt else 0
    m.say = (m.say or 0) - dt
    if m.say <= 0 then
        m.say = 15
        C.log(string.format("%s: машина в %.0f м, %.0f м/с, %s", m.partner_name, far, speed(car), if inside then (m.how or "-") else "пешком"))
    end
    if driving then
        m.foot, m.berth, m.no_berth = 0, nil, 0
        if not inside then
            -- обратно к своей машине, быстро
            m.back = (m.back or 0) + dt
            if m.order ~= "enter" or m.since > 8 then
                if m.grouped then N("PED::REMOVE_PED_FROM_GROUP", "h->", ped) m.grouped = nil end
                m.order, m.since = "enter", 0
                N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", ped, car, -1, -1, 3.0, 1)
            end
            if WorldNav.dist2d(x, y, cx, cy) < 4 and m.back > 8 then
                N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, car, -1) -- дверь не пускала
            elseif m.back > 10 and far > 90 then
                catch_up(m, me) -- you drove off long ago
            end
            return
        end
        m.back = 0
        if still_boarding(m, dt) then return end
        local now = m.order == "follow" and m.behind == mine and keep_up(m, mine, far)
        local gap = 9 + math.min(9, math.floor(speed(mine) * 0.3)) + place_in_line(m) * 9
        if now or m.order ~= "follow" or m.behind ~= mine or m.since > (if m.how == "behind" then 15 else 4) or (m.how == "behind" and (far > 110 or (m.since > 3 and math.abs(gap - (m.gap or gap)) > 4))) or (m.how == "to you" and far < 70) then
            m.behind, m.since = mine, 0
            follow(m, mine, far)
        end
        m.closest = math.min(m.closest or far, far)
        m.lost = if far > 160 or (far > 60 and far > m.closest + 45) or (far > 40 and m.still > 3) then (m.lost or 0) + dt else 0
        if m.lost > 2.5 then catch_up(m, me) end
        return
    end
    -- you're on foot
    m.foot, m.back = (m.foot or 0) + dt, 0
    if inside then
        if m.foot < 0.8 then return end
        if m.order ~= "stop" and m.order ~= "out" and not parked(m, me, dt, far) then
            m.closest = math.min(m.closest or far, far)
        elseif m.foot > 1.5 then
            if m.order ~= "stop" and m.order ~= "out" then
                m.order, m.since = "stop", 0
                N("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", ped, car, 27, 2500)
            elseif (m.order == "stop" and ((speed(car) < 1 and m.since > 0.8) or m.since > 4)) or (m.order == "out" and m.since > 5) then
                m.order, m.since = "out", 0
                N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", ped, 0, 0)
            end
        end
    elseif not m.grouped and not riding(ped) then
        m.order, m.grouped = nil, true
        C.on.join(m)
        C.log(m.partner_name .. " припарковался и вышел")
    end
end
-- На чём они являются, и чем это хорошо.
C.KINDS = {
    { "БЫСТРАЯ МАШИНА", { "coquette", "banshee", "jugular", "drafter", "elegy" }, 20, 66, "Тебя не потеряет." },
    { "ВНЕДОРОЖНИК", { "granger", "baller2", "cavalcade3", "landstalker2" }, 12, 50, "Примет удар. Шины целы." },
    { "ФУРГОН", { "burrito", "rumpo", "speedo", "trotter" }, 9, 42, "Везёт на 25% больше из тайника." },
    { "ТРЬЯПКА", { "emperor", "willard", "primo", "bogan" }, 10, 44, "Никто не посмотрит дважды. Паркуется ближе." },
    { "КАК ТВОЯ", {}, 14, 55, "Копия твоей машины: краска, колёса, всё." },
}
C.after = {} -- те, кто остаётся после дела: на всякий случай, если нужна подъедет
function C.kind(m) return C.KINDS[m.car_kind or 2] or C.KINDS[2] end
function C.van()
    for _, m in ipairs(C.mates) do
        if m.drives and m.car_kind == 3 and m.partner ~= nil and not m.partner_down and m.car ~= nil and there(m.car) and not dead(m.car) then return m end
    end
    return nil
end
-- Приказы для тех, у кого своя машина --------------------------------------------------------------------------
C.ETA = { 35, 55 } -- секунд, пока доберутся до тебя: всегда меньше минуты
C.THERE = 90 -- и до места, когда встречаетесь там (быстрее, если ты быстрее)
C.GAP = 260 -- ближе этого к месту, для того, кто сказал, что встретит тебя там, подбирается место для парковки
local function clock(t)
    t = math.max(0, math.ceil(t))
    return string.format("%d:%02d", t // 60, t % 60)
end
C.clock = clock
-- Что они делают, в двух словах.
function C.status(m)
    if m.partner_down then return "ЛЕЖИТ" end
    if not m.with then return "СОБИРАЕТСЯ" end
    if m.mode == "ahead" then
        if (m.due or 0) > 0 and not m.told then return "БУДЕТ ТАМ ЧЕРЕЗ " .. clock(m.due) end
        if m.there then return if m.pose ~= nil and not m.pose.stay then "ЖДЁТ У МАШИНЫ" else "ПРИПАРКОВАЛСЯ РЯДОМ" end
        return if m.partner == nil then "ЕДЕТ ТУДА" else "ЕДЕТ ТУДА" 
    end
    if m.partner == nil then return if (m.eta or 0) > 0 then "БУДЕТ ТАМ ЧЕРЕЗ " .. clock(m.eta) else "ПОДЪЕЗЖАЕТ" end
    if m.mode == "run" then
        if m.spin ~= nil and m.to == nil then return if m.spin.go == "out" then "ВЫСАЖИВАЕТ ТЕБЯ" else "ОБЪЕЗЖАЕТ КВАРТАЛ" end
        return if m.dropping then "ВЫСАЖИВАЕТ " .. m.dropping elseif m.to ~= nil then "ВЕЗЁТ ТЕБЯ, " .. math.floor((m.left or 0) / 160.934) / 10 .. " МИЛЬ" else "ВЕЗЁТ ТЕБЯ" 
    end
    local say = { linger = "ЖДЁТ, МОЖЕТ ОТВЕЗТИ", marker = if m.there then "У ТВОЕЙ МЕТКИ" else "ЕДЕТ К ТВОЕЙ МЕТКЕ", coming = "ИДЁТ К ТЕБЕ ПЕШКОМ", hold = "ДВИГАТЕЛЬ РАБОТАЕТ", fetch = "ЕДЕТ ЗА ТОБОЙ", block = if m.blocked then "ДОРОГА ПЕРЕКРЫТА" else "ЕДЕТ ПЕРЕКРЫТЬ" }
    return say[m.mode] or "С ТОБОЙ"
end
function C.drivers()
    local out = {}
    for _, list in ipairs({ everyone(), C.after }) do
        for _, m in ipairs(list) do if m.drives and not m.partner_down and not m.over then table.insert(out, m) end end
    end
    return out
end
function set_mode(m, mode)
    drop_ask(m)
    if m.pose ~= nil then C.unpose(m) end
    m.mode, m.order, m.since, m.mode_t, m.still, m.lost = mode, nil, 0, 0, 0, 0
    m.hp = if m.partner ~= nil then N("ENTITY::GET_ENTITY_HEALTH", "h->i32", m.partner) else nil
    m.there, m.blocked, m.spot, m.at_end, m.told, m.away = nil, nil, nil, nil, nil, nil
    m.to, m.left, m.dropping, m.asked, m.stuck = nil, nil, nil, nil, 0
    m.spin, m.no_spin = nil, nil
    m.ring, m.looked, m.look_at, m.near_t = 0, 0, nil, 0
end
-- Твоя собственная метка на карте.
function C.marker()
    if N("MAP::IS_WAYPOINT_ACTIVE", "->b") ~= true then return nil end
    local x, y = N("MAP::_GET_WAYPOINT_COORDS", "->v3")
    if type(x) ~= "number" or type(y) ~= "number" or (x == 0 and y == 0) then return nil end
    return x, y
end
-- Сколько занимает поездка туда.
local function trip(m, x, y)
    local gx, gy = C.on.goal()
    if gx == nil then return 30 end
    return math.clamp(WorldNav.dist2d(x, y, gx, gy) * 1.25 / (if m.car_kind == 1 then 24 elseif m.car_kind == 3 then 16 else 19), 15, 420)
end
-- Как обычно: с тобой, пока есть дело, наготове, когда кончено.
local function settle(m)
    set_mode(m, nil)
end
local function go_home(m, out)
    drop_ask(m)
    if m == C.lead then -- he stays with you: only the car goes
        m.drives, m.car, m.host, m.mode = false, nil, nil, nil
        return
    end
    m.over = true
    local ped = m.partner
    for _, o in ipairs(C.riding_with(m)) do o.host, o.grouped = nil, nil end
    if m.walks then m.walks = nil C.on.walks(m.hired) end
    if ped ~= nil and there(ped) and not dead(ped) then N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", ped, 0x5595784F, true, 0, false, false) end
    if (m.after or m.host ~= nil) and not out and ped ~= nil and there(ped) and riding(ped) and not m.drives then -- goes with whoever drives
        C.on.leave(m)
        cast:untrack(ped)
        unneeded(ped)
    elseif ped ~= nil and there(ped) and not dead(ped) then
        C.on.leave(m)
        cast:untrack(ped)
        table.insert(C.leaving, { ped = ped, car = m.car, t = 0, wait = 0.5 })
    end
    m.partner, m.partner_down = nil, true
end
-- what: "follow", "ahead", "hold", "fetch", "block" или "home". Возвращает, что они отвечают.
function C.order(m, what)
    if m.over or m.partner_down or not m.drives or not m.with then return nil end
    local x, y = where(C.me)
    if x == nil then return nil end
    m.stay = 420
    if m.after and (what == "ahead" or what == "block") then return "Дело кончено. Поставь метку на карте, если нужно куда-то ехать." end
    if what == "marker" then
        if C.marker() == nil then return "Куда? Сначала поставь метку на карте." end
        if m.partner == nil then return "Дай сначала доберусь до тебя. " .. clock(m.eta or m.due or 0) .. "." end
        if riding(C.me) and N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", C.me, false) == m.car then
            set_mode(m, "run")
            return "Метку взял. Погнали."
        end
    end
    if what == "spin" then
        if m.partner == nil or not riding(C.me) or N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", C.me, false) ~= m.car then return "Сначала сядь ко мне." end
        if m.spin ~= nil then
            m.spin, m.no_spin, m.order, m.away, m.at_end = nil, true, nil, nil, nil
            C.log(m.partner_name .. " прекращает кружить")
            return "Ладно, выезжаем."
        end
        local wx, wy = C.marker()
        local gx, gy = nil, nil
        if not m.after then gx, gy = C.on.goal() end
        set_mode(m, "run")
        m.mode_t = 7
        if wx ~= nil then m.done_at = { wx, wy } end
        m.spin = { gx or x, gy or y, said = true }
        return "Понял. Кружу квартал."
    end
    if what == "home" then
        if m == C.lead then return "Я останусь, пока дело не кончено." end
        for _, o in ipairs(C.riding_with(m)) do go_home(o) end
        go_home(m)
        return "Ладно, я вышел. Удачи."
    end
    if m.partner == nil then
        if what == "ahead" then
            set_mode(m, "ahead")
            m.due, m.told = C.THERE, nil
            m.parking = nil
            return "Понял. Припаркуюсь рядом и буду скрыт. " .. clock(m.due) .. " или около того."
        elseif what == "follow" or what == "fetch" then
            if m.mode == "ahead" then
                set_mode(m, nil)
                m.eta, m.parking = math.random(35, 55), nil
                return "Планы поменялись? Ладно, еду к тебе."
            end
            return "Еду, еду. " .. clock(m.eta or 0) .. "."
        end
        return "Я ещё даже не доехал."
    end
    set_mode(m, if what == "follow" then nil else what)
    if what == "ahead" then
        m.due, m.told = math.min(C.THERE, trip(m, x, y)), nil
        return "Поеду впереди и припаркуюсь рядом. Жди там."
    elseif what == "hold" then
        return "Двигатель работает. Скажи, когда выходишь."
    elseif what == "fetch" then
        return "Уже еду! Готовься запрыгивать!"
    elseif what == "block" then
        return "Перекрою ту дорогу."
    elseif what == "marker" then
        m.due = 0
        local tx, ty = C.marker()
        m.to = { tx, ty }
        m.due = math.clamp(WorldNav.dist2d(x, y, tx, ty) * 1.25 / 19, 10, 600)
        return "Метку видел. Буду там ждать."
    end
    return "Следом за тобой."
end
-- Сидят в машине нарочно: без стрельбы, без выхода, пока их не обидят.
local function quiet(m)
    if m.host ~= nil then return m.host.mode ~= nil and m.host.mode ~= "coming" and m.partner ~= nil and there(m.partner) and not dead(m.partner) and riding(m.partner) end
    if m.mode == nil or m.mode == "coming" or m.partner == nil or not there(m.partner) or dead(m.partner) or not riding(m.partner) then return false end
    local hp = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", m.partner)
    if type(hp) == "number" and type(m.hp) == "number" and hp < m.hp - 20 and m.mode ~= "run" and m.mode ~= "fetch" then
        C.log(m.partner_name .. " по тебе стреляют: больше не ждём")
        set_mode(m, nil)
        return false
    end
    return true
end
-- Где оставить машину возле места: у обочины, с твоей стороны, не мешая. Чуть-чуть на каждый вызов.
-- Возвращает x, y, z, курс; nil пока ищет; false когда ничего нет.
local function staging(m, me)
    local gx, gy = C.on.goal()
    local px, py, pz = where(me)
    if gx == nil or px == nil then return nil end
    local near, far = 115, 175
    if m.car_kind == 4 then near, far = 70, 115 end
    -- ты там, они тоже должны быть там, и всё ещё нет места для парковки
    m.near_t = if WorldNav.dist2d(px, py, gx, gy) < 80 and (m.due or 0) <= 0 then (m.near_t or 0) + 0.25 else 0
    if m.near_t > 20 or (m.looked or 0) > 220 then return false end
    for _ = 1, 3 do
        local s = m.look_at
        if s == nil or s.n > 14 then
            m.ring = (m.ring or 0) + 1
            local k = m.ring
            local a = math.atan2(py - gy, px - gx) + ((k % 7) - 3) * 0.38 + m.n * 0.13
            local d = near + 12 + (k * 23) % (far - near - 20)
            local o, w = buffer.create(16), buffer.create(16)
            local x, y = gx + math.cos(a) * d, gy + math.sin(a) * d
            s = { n = 99 }
            m.look_at = s
            if N("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", x, y, pz, o, w, 1) == true then
                local nx, ny = buffer.readf32(o, 0), buffer.readf32(o, 4)
                if WorldNav.dist2d(nx, ny, gx, gy) >= near - 20 then
                    s.n, s[1], s[2], s.z, s.wait = 0, nx, ny, buffer.readf32(o, 8), 0
                end
            end
        end
        if s[1] ~= nil and s.wait ~= nil then -- far away from you: ask for the ground there, and give it a moment
            N("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", s[1], s[2], s.z)
            if s.wait < 14 and N("ENTITY::HAS_COLLISION_LOADED_AROUND_POSITION", "v3->b", s[1], s[2], s.z) == false then
                s.wait += 1
                return nil
            end
            if s.wait < 5 then s.wait += 1 return nil end
            s.wait = nil
        end
        if s[1] ~= nil then
            N("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", s[1], s[2], s.z)
            m.looked = (m.looked or 0) + 1
        end
        s.n += 1
        if s[1] ~= nil then
            local stand, way, edge = C.on.curb(s, s.n, me)
            if stand ~= nil and WorldNav.dist2d(edge[1], edge[2], gx, gy) >= near then
                -- середина машины, чуть больше метра от обочины, с той стороны, где поток едет туда
                local ox, oy = edge[1] - stand[1], edge[2] - stand[2]
                local l = math.max(0.1, math.sqrt(ox * ox + oy * oy))
                ox, oy = ox / l, oy / l
                local x, y = edge[1] + ox * 1.45, edge[2] + oy * 1.45
                if ox * math.sin(way) - oy * math.cos(way) > 0 then way += math.pi end
                local seen = WorldNav.dist2d(x, y, px, py)
                if seen > 45 and C.on.car_fits(x, y, edge[3], way, me) and #C.on.near(x, y, edge[3], 5, 2, 2) == 0 then return x, y, edge[3], way - math.pi / 2 end
            end
        end
    end
    return nil
end
local function put(m, x, y, z, h) -- there they are, while nobody's looking
    local ped, car = m.partner, m.car
    if N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", car) == true or N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", ped) == true then return false end
    if m.grouped then N("PED::REMOVE_PED_FROM_GROUP", "h->", ped) m.grouped = nil end
    if N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", ped, car, false) ~= true then N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, car, -1) end
    N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", car, x, y, z + 0.9, false, false, false, 0.0)
    N("ENTITY::SET_ENTITY_HEADING", "h,f32->", car, h)
    awake(car)
    N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", car, false, 0, false)
    return true
end
local function arrived(m)
    m.there, m.since, m.order = true, 0, "parked"
    C.log(m.partner_name .. " припарковался возле места")
end
-- Прошла полторы минуты, или ты приехал первым: говорят об этом один раз.
local function say_there(m, you)
    if m.told or not m.there or ((m.due or 0) > 0 and you > 350) then return end
    m.told = true
    C.notify(m.partner_name, "Я здесь, припарковался рядом. Я на твоей карте.")
end
-- Ещё не здесь. истина, когда пора их машине появляться (m.parking говорит где, когда не позади тебя).
local function waited(m, me, dt)
    if m.mode ~= "ahead" then
        if m.eta == nil then
            m.eta = if C.ETA[2] > 0 then math.random(C.ETA[1], C.ETA[2]) * (if m.car_kind == 1 then 0.75 else 1) else 0
            C.log(string.format("%s будет здесь через %.0f с", m.partner_name, m.eta))
        end
        m.eta -= dt
        return m.eta <= 0
    end
    m.due = (m.due or 0) - dt
    if m.car ~= nil or m.parking ~= nil then return true end
    if m.spot == nil then
        local x, y, z, h = staging(m, me)
        if x == false then
            C.log(m.partner_name .. ": негде припарковаться возле места, подъезжает сзади")
            set_mode(m, nil)
            m.eta = 0
            return false
        end
        if x == nil then return false end
        m.spot = { x, y, z, h }
        C.log(string.format("%s parks at %.0f %.0f", m.partner_name, x, y))
    end
    N("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", m.spot[1], m.spot[2], m.spot[3])
    m.parking = { model = C.on.car(m), x = m.spot[1], y = m.spot[2], z = m.spot[3], h = m.spot[4] }
    return true
end
local function at_wheel(m, dt) -- back in their seat; true once they are
    local ped, car = m.partner, m.car
    if N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", ped, car, false) == true then m.back = 0 return true end
    m.back = (m.back or 0) + dt
    if m.grouped then N("PED::REMOVE_PED_FROM_GROUP", "h->", ped) m.grouped = nil end
    if m.order ~= "enter" or m.since > 9 then
        m.order, m.since = "enter", 0
        N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", ped, car, -1, -1, 2.0, 1)
    end
    if m.back > 2.5 and C.me ~= nil and riding(C.me) and N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", C.me, false) == car then
        N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, car, -1) -- you're sitting there already: no more walking round
    end
    if m.back > 30 or (m.back > 12 and N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", ped) ~= true) then N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, car, -1) end
    return false
end
local function halt(m, ms) N("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", m.partner, m.car, 27, ms or 4000) end
local MODES = {}
-- Припаркованы и ждут: как люди. Прислонившись к машине с сигаретой, в телефоне, скрестив руки; иногда один из них
-- остаётся в машине. Меняются каждые минуту или около того.
local LEAN = { 0x4226A092, 0x289A69E5, 0xE1D399AD, 0xB0941CD8, 0xBB02456C, 0xC5B2C76A } -- back against something: smoke, phone, chilling, both, a drink, nothing
local STAND = { 0x53C5566F, 0x9C6DD335, 0xA98783F1, 0x68299154, 0xC5F4E955, 0xC6315488, 0xC62144F0 } -- smoke, phone, a drink, just waiting
local function pose(o, car, slot, dt)
    local ped = o.partner
    local k = o.pose
    if k == nil then
        k = { t = 0, step = "out", stay = slot == 1 and math.random() < 0.25, order = 9 }
        o.pose = k
        if o.grouped then N("PED::REMOVE_PED_FROM_GROUP", "h->", ped) o.grouped = nil end
        N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
    end
    k.t += dt
    k.order += dt
    if k.stay then return end
    if riding(ped) then
        if k.t > 1.5 + slot * 0.7 and k.order > 5 then
            k.order = 0
            N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", ped, 0, 0)
        end
        return
    end
    if k.x == nil then
        local lo, hi = buffer.create(16), buffer.create(16)
        N("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", N("ENTITY::GET_ENTITY_MODEL", "h->u64", car), lo, hi)
        local w, l = math.max(0.8, buffer.readf32(hi, 0)), math.max(1.8, buffer.readf32(hi, 4))
        local at = ({ { -w - 0.2, 0.35, 1 }, { w + 0.2, 0.2, -1 }, { w + 1.4, l * 0.7, 0 }, { -w - 1.5, -l * 0.6, 0 } })[slot] or { w + 1.6, -l * 0.8, 0 }
        local h = N("ENTITY::GET_ENTITY_HEADING", "h->f32", car) or 0
        local x, y, z = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", car, at[1], at[2], 0)
        if type(x) ~= "number" then return end
        k.x, k.y, k.z, k.lean = x, y, z, at[3] ~= 0
        k.h = if at[3] ~= 0 then h + at[3] * math.pi / 2 else math.atan2(select(2, where(car)) - y, (where(car)) - x) - math.pi / 2
        k.t, k.order = 0, 9
    end
    local x, y = where(ped)
    local far = WorldNav.dist2d(x, y, k.x, k.y)
    if k.step == "idle" then
        if far > 2.5 then k.step, k.t, k.order = "go", 0, 9 -- something moved them
        elseif k.t > k.long then k.step, k.t = "go", 0 end
        return
    end
    if far > 0.55 and k.t < 9 then
        if k.order > 3 then
            k.order = 0
            NpcDirector.clear_tasks(ped)
            N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", ped, k.x, k.y, k.z, 1.0, string.rep("\0", 16), false, 0, -1)
        end
        return
    end
    if far > 1.6 then k.lean = false end -- couldn't get to the car: right here, then
    k.step, k.t, k.long = "idle", 0, math.random(45, 95)
    NpcDirector.clear_tasks(ped)
    N("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, k.h)
    local list = if k.lean then LEAN else STAND
    NpcDirector.set_scenario(ped, list[math.random(#list)], { keep_blocking = true, play_enter_anim = true })
end
local function unpose(o)
    local k = o.pose
    o.pose = nil
    if k ~= nil and not k.stay and o.partner ~= nil and there(o.partner) and not riding(o.partner) then NpcDirector.clear_tasks(o.partner) end
end
function C.unpose(m)
    unpose(m)
    for _, o in ipairs(C.riding_with(m)) do unpose(o) end
end
local function posted(m, dt)
    pose(m, m.car, 1, dt)
    for i, o in ipairs(C.riding_with(m)) do
        if o.partner ~= nil and there(o.partner) and not dead(o.partner) and not o.partner_free then pose(o, m.car, math.min(i + 1, 4), dt) end
    end
end
function MODES.ahead(m, me, dt, x, y, z, px, py, pz, far)
    local gx, gy = C.on.goal()
    if gx == nil then set_mode(m, nil) return end
    m.due = (m.due or 0) - dt
    local you = WorldNav.dist2d(px, py, gx, gy)
    say_there(m, you)
    if m.there then
        if m.since > 3 and m.order == "parked" then m.order = "sit" halt(m, 1500) end
        if riding(me) and far < 28 and you > 95 and speed(N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)) < 10 then
            -- ты подъехал к ним, а всё ещё ехать: они едут с тобой
            set_mode(m, nil)
            C.notify(m.partner_name, "Вот ты где. Веди, мы следом.")
            return
        end
        if m.since > 4 and not m.d.alarm then posted(m, dt) end
        if m.d.alarm or (not riding(me) and (far < 60 or you < 75)) then
            set_mode(m, "coming")
            C.notify(m.partner_name, "Вижу тебя. Подъезжаю.")
        end
        return
    end
    if not at_wheel(m, dt) then return end
    if m.spot == nil then
        local sx, sy, sz, sh = staging(m, me)
        if sx == false then set_mode(m, nil) return end
        if sx ~= nil then m.spot, m.order = { sx, sy, sz, sh }, nil end
    end
    local mine = WorldNav.dist2d(x, y, gx, gy)
    if m.spot ~= nil and (m.due <= 0 or mine < 200 or you < 400) and put(m, m.spot[1], m.spot[2], m.spot[3], m.spot[4]) then arrived(m) return end
    -- до точки перед местом, со своей стороны: никогда в саму середину
    if m.order ~= "ahead" or m.since > 20 then
        m.order, m.since = "ahead", 0
        local tx, ty, tz = gx + (x - gx) / math.max(mine, 1) * 150, gy + (y - gy) / math.max(mine, 1) * 150, z
        if m.spot ~= nil then tx, ty, tz = m.spot[1], m.spot[2], m.spot[3] end
        if mine > 165 or m.spot ~= nil then drive_to(m, tx, ty, tz, if m.car_kind == 1 then 28 else 21, STYLE) else halt(m, 3000) end
    end
    if m.spot ~= nil and WorldNav.dist2d(x, y, m.spot[1], m.spot[2]) < 12 and speed(m.car) < 1 then arrived(m) return end
end
function MODES.coming(m, me, dt, _, _, _, px, py) -- they leave the car and come over on foot
    local ped = m.partner
    m.mode_t += dt
    if riding(me) then set_mode(m, nil) return end
    if riding(ped) then
        if m.order ~= "out" or m.since > 5 then
            m.order, m.since = "out", 0
            N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", ped, 0, 0)
        end
        return
    end
    local x, y = where(ped)
    if m.d.alarm or m.mode_t > 60 or WorldNav.dist2d(x, y, px, py) < 14 then
        set_mode(m, nil)
        m.grouped = true
        C.on.join(m)
        C.log(m.partner_name .. " теперь с тобой")
    elseif m.order ~= "walk" or m.since > 5 then
        m.order, m.since = "walk", 0
        N("TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32->", ped, me, -1, 6.0, 2.0)
    end
end
function MODES.hold(m, me, dt)
    if not at_wheel(m, dt) then return end
    if m.order ~= "hold" or m.since > 25 then
        m.order, m.since = "hold", 0
        N("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", m.car, true, true, false)
        halt(m, 3500)
    end
end
-- Твоё место: -1 руль, 0 справа, 1 и 2 сзади; nil — что свободно. Кто сел — сам найдёт дорогу домой.
C.seat = nil
local function take_seat(m, me)
    local car, seat = m.car, C.seat
    local most = N("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS", "u64->i32", (N("ENTITY::GET_ENTITY_MODEL", "h->u64", car)))
    if type(most) ~= "number" or most <= 0 then most = 4 end
    local function who(k) return N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, k) end
    if seat ~= nil and seat > most - 2 then
        C.notify(m.partner_name, "В этой тачке нет заднего сиденья. Садись справа.")
        seat = 0
    end
    if seat == nil then
        local kept = {}
        for _, o in ipairs(C.riding_with(m)) do kept[o.seat] = true end
        for _, k in ipairs({ 0, 1, 2 }) do if seat == nil and k <= most - 2 and not kept[k] and not there(who(k)) then seat = k end end
        seat = seat or 0
    end
    local ped = who(seat)
    if seat == -1 then
        ped = m.partner
        N("VEHICLE::SET_VEHICLE_EXCLUSIVE_DRIVER", "h,h,i32->", car, 0, 0) -- руль твой
    else
        N("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", me, 51, true) -- остаёшься на своём месте
        C.belted = me
        N("VEHICLE::SET_VEHICLE_EXCLUSIVE_DRIVER", "h,h,i32->", car, m.partner, 0)
    end
    m.yours = math.max(seat, 0)
    m.boarding = 9
    if there(ped) and ped ~= me then
        C.log("ты сел на место " .. seat .. ", кто-то выходит")
        N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", ped, 0, 0)
        local mate = nil
        for _, list in ipairs({ C.mates, C.after }) do for _, o in ipairs(list) do if o.partner == ped then mate = o end end end
        if mate ~= nil then
            C.notify(mate.partner_name, if seat == -1 then "Ты ведёшь? Ладно, бери. Я доберусь сам." else "Всё твоё. Я доберусь сам.")
            if mate == m then C.on.kept(car) end
            mate.car = nil
            go_home(mate, true)
        else
            C.on.kick(ped)
        end
    end
    N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", me, car, 12000, seat, 2.0, 1)
end
function MODES.fetch(m, me, dt, x, y, z, px, py, pz, far)
    if riding(me) then
        local mine = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
        if mine == m.car then
            set_mode(m, "run")
            C.notify(m.partner_name, "Hold on!")
        elseif m.mode_t > 3 then
            settle(m)
        end
        return
    end
    m.mode_t += dt
    if m.boarding ~= nil then
        m.boarding -= dt
        if m.boarding <= 0 then m.boarding = nil end
        at_wheel(m, dt)
        return
    end
    if not at_wheel(m, dt) then return end
    m.still = if speed(m.car) < 1 then m.still + dt else 0
    if far < 13 or (far < 45 and m.still > 4) then
        if m.order ~= "here" then
            m.order, m.since = "here", 0
            halt(m, 60000)
            C.notify(m.partner_name, "Get in!")
        end
        if far < 7 and speed(m.car) < 2 then
            m.asks = true
            local yes = C.on.ask(m, m.car, "GET IN") or m.tapped
            m.tapped = nil
            if yes then
                drop_ask(m)
                take_seat(m, me)
            end
        else
            drop_ask(m)
        end
        return
    end
    drop_ask(m)
    if (m.order == "here" and far > 22) or m.order ~= "follow" and m.order ~= "here" or m.since > 5 and m.order == "follow" then
        m.since = 0
        follow(m, me, far)
    end
    m.closest = math.min(m.closest or far, far)
    m.lost = if far > 200 or far > m.closest + 60 or (m.still > 9 and far > 45) then m.lost + dt else 0
    if m.lost > 4 then catch_up(m, me) end
end
-- Кругами вокруг места. Ты начал стрелять: он сильно сбавляет, чтобы ты мог во что-то попасть, пока ты давишь
-- дальше (пару секунд максимум). Потом даёт газу, вывозит тебя оттуда и возвращается. Пока не скажешь остановиться.
local function spin_step(m, dt, x, y, z)
    if m.spin == nil then
        local gx, gy = C.on.goal()
        m.spin = { gx, gy }
    end
    local k = m.spin
    local far = WorldNav.dist2d(x, y, k[1], k[2])
    k.t = (k.t or 0) + dt
    m.left, m.dropping = far, nil
    m.still = if speed(m.car) < 1 then m.still + dt else 0
    local shot = C.shot_t or 99
    local function at(a, reach)
        for n = 0, 5 do
            local b = a + math.pi * 0.12 * n
            local nx, ny, nz = node(k[1] + math.cos(b) * reach, k[2] + math.sin(b) * reach, z)
            if nx ~= nil and WorldNav.dist2d(nx, ny, x, y) > 40 and (k.to == nil or WorldNav.dist2d(nx, ny, k.to[1], k.to[2]) > 20) then
                k.to = { nx, ny, nz }
                m.order = nil
                return
            end
        end
    end
    local a = math.atan2(y - k[2], x - k[1])
    if k.go == "slow" then
        k.slow += dt
        if shot > 1.8 or k.slow > 7 then
            k.go, k.t = "out", 0
            at(a + math.pi * 0.25, 220)
            m.order = nil
            C.log(m.partner_name .. " вытаскивает тебя оттуда")
        end
    elseif k.go == "out" then
        if far > 160 or k.t > 14 then
            k.go, k.t, k.to = nil, 0, nil
            C.log(m.partner_name .. " объезжает обратно")
        end
    elseif shot < 0.6 and far < 170 then
        k.go, k.slow = "slow", 0
        m.order = nil
        C.log(m.partner_name .. " сбавляет для тебя")
    end
    if k.go == nil and (k.to == nil or WorldNav.dist2d(x, y, k.to[1], k.to[2]) < 26 or k.t > 40 and far < 220) or (m.still > 5 and k.t > 5 and k.go ~= "slow") then
        k.t, m.still = 0, 0
        at(a + math.pi * 0.35, if k.go == "out" then 220 else 95)
    end
    if k.to == nil then k.to = { k[1], k[2], z } end
    if m.order ~= "spin" or m.since > 12 then
        if not k.said then
            k.said = true
            C.notify(m.partner_name, if far > 260 then "Довезу и покружу квартал." else "Кружу квартал. Стёкла опущены.")
            C.log(m.partner_name .. " кружит квартал")
        end
        m.order, m.since, m.going = "spin", 0, nil
        local fast = if k.go == "slow" then 5 elseif k.go == "out" then 30 elseif far > 260 then 28 else 12
        drive_to(m, k.to[1], k.to[2], k.to[3], fast, if k.go == "out" or far > 260 then HARD else CALM, 6.0)
        N("TASK::SET_DRIVE_TASK_CRUISE_SPEED", "h,f32->", m.partner, fast)
    end
end
-- Ты сел, они везут. Кто ехал с тобой — высаживают первым, куда захотят. Потом к метке на твоей карте,
-- когда бы ты её ни поставил или ни сдвинул. Метки в разгар дела: подальше отсюда, около полумили.
function MODES.run(m, me, dt, x, y, z)
    if not riding(me) then settle(m) return end
    if N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) ~= m.car then settle(m) return end
    if not at_wheel(m, dt) then return end
    m.mode_t += dt
    m.stay = 420
    if m.mode_t < 1.5 then return end -- doors shut first
    local function stop_here()
        if m.order ~= "stop" then
            m.order, m.since = "stop", 0
            halt(m, 60000)
        end
    end
    -- все сели? кто ещё подходит к машине — подождёт немного
    if (m.mode_t < 7 and C.on.boarding(m.car)) or still_boarding(m, dt) then return end
    local tx, ty, why = nil, nil, nil
    local dx, dy, name = C.on.drop_off(m.car)
    if dx ~= nil then
        tx, ty, why = dx, dy, "drop"
        if m.dropping ~= name then
            m.dropping, m.order = name, nil
            C.notify(m.partner_name, "Сначала высажу " .. name .. ".")
        end
        if WorldNav.dist2d(x, y, dx, dy) < 28 then stop_here() return end
    else
        if m.dropping ~= nil then
            -- они выходят
            m.letting = (m.letting or 0) + dt
            stop_here()
            if m.letting < 7 then return end
            m.dropping, m.letting, m.order = nil, nil, nil
        end
        local wx, wy = C.marker()
        if wx ~= nil and (m.done_at == nil or WorldNav.dist2d(wx, wy, m.done_at[1], m.done_at[2]) > 60) then
            m.to, m.done_at = { wx, wy }, nil
        elseif wx == nil and m.to ~= nil and WorldNav.dist2d(x, y, m.to[1], m.to[2]) > 150 then
            m.to, m.asked = nil, nil -- you took it off the map
        end
        local cops = (N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me) or 0) > 0
        if cops and m.spin ~= nil and m.order == "spin" then m.order, m.away, m.at_end = nil, nil, nil end -- lose them first
        if m.to ~= nil then
            tx, ty, why = m.to[1], m.to[2], "marker"
            m.asked, m.at_end, m.spin = nil, nil, nil
        elseif not cops and (m.spin ~= nil or (not m.after and m.done_at == nil and not m.at_end and not m.no_spin and C.on.goal() ~= nil)) then
            spin_step(m, dt, x, y, z)
            return
        elseif not m.after and not m.at_end and m.done_at == nil then
            if m.away == nil then
                local gx, gy = C.on.goal()
                gx, gy = gx or x + 1, gy or y
                local best, most = { x, y }, 0
                for k = 0, 11 do
                    local a = k * math.pi / 6
                    local nx, ny = node(x + math.cos(a) * 750, y + math.sin(a) * 750, z)
                    if nx ~= nil then
                        local far = WorldNav.dist2d(nx, ny, gx, gy) + math.random(0, 120)
                        if WorldNav.dist2d(nx, ny, x, y) > 350 and far > most then best, most = { nx, ny }, far end
                    end
                end
                m.away = best
            end
            tx, ty, why = m.away[1], m.away[2], "away"
        end
    end
    if tx == nil then
        stop_here()
        if not m.asked then
            m.asked = true
            C.notify(m.partner_name, "Куда? Поставь метку на карте.")
        end
        return
    end
    local left = WorldNav.dist2d(x, y, tx, ty)
    m.left = left
    m.still = if speed(m.car) < 1 then m.still + dt else 0
    if left < 30 or (left < 90 and m.still > 5) then
        stop_here()
        if why == "marker" then
            m.done_at, m.to, m.asked = m.to, nil, true
            C.notify(m.partner_name, "Вот и здесь.")
        elseif why == "away" and m.spin ~= nil then
            m.away, m.order = nil, nil -- всё ещё копчики за тобой: едем дальше
        elseif why == "away" then
            m.at_end, m.asked = true, true
            C.notify(m.partner_name, "Чисто. Ставь метку, довезу, или выходи.")
        end
        return
    end
    if m.order == "run" and m.fast and left < 250 then m.order = nil end -- почти там: сбавить
    local moved = m.going == nil or WorldNav.dist2d(tx, ty, m.going[1], m.going[2]) > 5
    if moved or m.order ~= "run" or (m.still > 6 and m.since > 8) then
        m.order, m.since, m.going, m.still = "run", 0, { tx, ty }, 0
        local tz = N("PATH::GET_APPROX_HEIGHT_FOR_POINT", "f32,f32->f32", tx, ty)
        local nx, ny, nz = node(tx, ty, if type(tz) == "number" then tz else z)
        if nx == nil or WorldNav.dist2d(nx, ny, tx, ty) > 120 then nx, ny, nz = tx, ty, if type(tz) == "number" then tz else z end
        local hot = why == "away" or (N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me) or 0) > 0
        drive_to(m, nx, ny, nz, (if hot then 36 elseif left > 250 then 30 else 20) + (if m.car_kind == 1 then 6 else 0), if hot or left > 600 then HARD else CALM, 10.0)
        m.fast = left > 250
        C.log(string.format("%s везёт тебя: %s, %.0f м", m.partner_name, why, left))
    end
end
-- К метке на твоей карте без тебя и ждать там.
function MODES.marker(m, me, dt, x, y, z, px, py)
    m.due = (m.due or 0) - dt
    if m.there then return end
    if not at_wheel(m, dt) then return end
    local wx, wy = C.marker()
    if wx ~= nil and WorldNav.dist2d(wx, wy, m.to[1], m.to[2]) > 5 then m.to, m.order = { wx, wy }, nil end
    local tx, ty = m.to[1], m.to[2]
    local left = WorldNav.dist2d(x, y, tx, ty)
    m.still = if speed(m.car) < 1 then m.still + dt else 0
    if left < 30 or (left < 90 and m.still > 5) then
        m.there = true
        halt(m, 4000)
        C.notify(m.partner_name, "Я у твоей метки.")
        return
    end
    -- ты добрался, а их нет рядом, хотя должны быть: появляются из-за угла
    if m.due <= 0 and WorldNav.dist2d(px, py, tx, ty) < 170 and left > 150 then
        m.k = (m.k or 0) + 1
        local a = m.k * 2.4
        local nx, ny, nz, way = node(tx + math.cos(a) * 60, ty + math.sin(a) * 60, select(3, where(me)))
        if nx ~= nil and WorldNav.dist2d(nx, ny, px, py) > 50 and put(m, nx, ny, nz, way) then m.order = nil end
        return
    end
    if m.order ~= "marker" or (m.still > 8 and m.since > 10) then
        m.order, m.since, m.still = "marker", 0, 0
        local tz = N("PATH::GET_APPROX_HEIGHT_FOR_POINT", "f32,f32->f32", tx, ty)
        drive_to(m, tx, ty, if type(tz) == "number" then tz else z, if m.car_kind == 1 then 30 else 22, STYLE, 10.0)
    end
end
-- Дело кончено: снова за рулём, рядом с тобой, пока тебе может понадобиться поездка.
function MODES.linger(m, me, dt)
    if not at_wheel(m, dt) then return end
    if m.order ~= "linger" or m.since > 25 then
        m.order, m.since = "linger", 0
        halt(m, 3500)
    end
    if riding(me) and N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) == m.car then set_mode(m, "run") end
end
-- Через дорогу, возле места если ты там, иначе просто позади тебя.
function MODES.block(m, me, dt, x, y, z, px, py, pz)
    if not at_wheel(m, dt) then return end
    if m.blocked then return end
    m.mode_t += dt
    if m.spot == nil then
        local gx, gy = C.on.goal()
        local bx, by, reach = px, py, 40
        if gx ~= nil and WorldNav.dist2d(px, py, gx, gy) < 260 then bx, by, reach = gx, gy, 75 end
        local l = math.max(1, WorldNav.dist2d(x, y, bx, by))
        local nx, ny, nz, way = node(bx + (x - bx) / l * reach, by + (y - by) / l * reach, z)
        m.spot = if nx ~= nil then { nx, ny, nz, way } else { x, y, z, N("ENTITY::GET_ENTITY_HEADING", "h->f32", m.car) or 0 }
    end
    local s = m.spot
    local left = WorldNav.dist2d(x, y, s[1], s[2])
    if left < 9 or m.mode_t > 60 then
        if m.order ~= "turn" then
            m.order, m.since = "turn", 0
            if not put(m, s[1], s[2], s[3], s[4] + math.pi / 2) then
                N("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", m.partner, m.car, 4, 1400) -- hard over, on the brakes
            end
        elseif m.since > 1.5 then
            m.blocked = true
            halt(m, 60000)
            C.log(m.partner_name .. " перекрывает дорогу")
            C.notify(m.partner_name, "Дорога закрыта. Никто сюда не проедет.")
        end
    elseif m.order ~= "block" or m.since > 12 then
        m.order, m.since = "block", 0
        drive_to(m, s[1], s[2], s[3], 18, STYLE, 4.0)
    end
end
local function ordered(m, me, dt)
    if not there(m.car) or dead(m.car) then
        drop_ask(m)
        m.car, m.drives, m.mode = nil, false, nil
        return
    end
    local x, y, z = where(m.car)
    local px, py, pz = where(me)
    if x == nil or px == nil then return end
    -- ты сам залез, чем бы они ни занимались
    if m.mode ~= "run" and m.mode ~= "linger" and riding(me) and N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) == m.car then set_mode(m, "run") end
    MODES[m.mode](m, me, dt, x, y, z, px, py, pz, WorldNav.dist2d(x, y, px, py))
end
-- Едет с тобой: своё место в твоей машине, сидит в ней, пока не выйдешь, а потом выходит тоже.
-- m: { partner, seat }. Используется и для напарника, и для остальных.
local function into(ped, car, seat) N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, car, seat) end
local function free_seat(car, ped, first)
    for _, seat in ipairs({ first, 0, 1, 2 }) do
        local who = N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, seat)
        if not there(who) or who == ped then
            local taken = false
            for _, o in ipairs(C.riders) do if o.partner ~= ped and o.want == seat and o.want_car == car then taken = true end end
            local most = N("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS", "u64->i32", (N("ENTITY::GET_ENTITY_MODEL", "h->u64", car)))
            if not taken and (type(most) ~= "number" or most <= 0 or seat < most - 1) then return seat end
        end
    end
    return nil
end
C.riders = {}
function C.ride(m, me, dt)
    local ped = m.partner
    m.ride_t = (m.ride_t or 9) + dt
    if not table.find(C.riders, m) then table.insert(C.riders, m) end
    local inside = riding(ped)
    if riding(me) then
        m.out_t = 0
        local car = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
        if not there(car) then return end
        if m.stays ~= true then
            m.stays = true
            N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 3, false) -- doesn't jump out, whatever happens
        end
        if inside then
            m.foot_t, m.want = 0, nil
            local theirs = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
            if theirs == car or C.crew_car(theirs) then return end
        end
        m.foot_t = (m.foot_t or 0) + dt
        local seat = free_seat(car, ped, m.seat or 1)
        local target = car
        if seat == nil then -- your car is full: whoever brought their own takes them
            for _, o in ipairs(C.mates) do
                if seat == nil and o.car ~= nil and there(o.car) then
                    local x, y = where(o.car)
                    local px, py = where(ped)
                    if WorldNav.dist2d(x, y, px, py) < 60 then target, seat = o.car, free_seat(o.car, ped, 0) end
                end
            end
            if seat == nil then return end
        end
        m.want, m.want_car = seat, target
        local x, y = where(ped)
        local cx, cy = where(target)
        local far = WorldNav.dist2d(x, y, cx, cy)
        local seen = N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", ped) == true
        if (far < 3.5 and m.foot_t > 9) or (far > 18 and m.foot_t > 7 and not seen) or m.foot_t > 28 then
            into(ped, target, seat) -- stuck at the door, or left behind out of sight
            C.log((m.partner_name or "напарник") .. " занял своё место")
            m.foot_t = 0
            return
        end
        if m.ride_t > 7 then
            m.ride_t = 0
            N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", ped, target, -1, seat, if far > 9 then 2.0 else 1.4, 1)
        end
        return
    end
    m.foot_t, m.want = 0, nil
    if m.stays then
        m.stays = false
        N("PED::SET_PED_COMBAT_ATTRIBUTES", "h,i32,b->", ped, 3, true)
        m.ride_t = 9
    end
    if inside then -- you're out: so are they, once it stands still
        m.out_t = (m.out_t or 0) + dt
        local v = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
        if m.out_t > 1.2 and m.ride_t > 4 and (not there(v) or speed(v) < 1.5) then
            m.ride_t = 0
            N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", ped, 0, 0)
        end
    end
end
function C.crew_car(v)
    for _, list in ipairs({ everyone(), C.after }) do for _, o in ipairs(list) do if o.car ~= nil and o.car == v then return true end end end
    return false
end
-- Ждут у машины с тем, кто вёл: это там уже обработано.
local function o_waits(m, h) return h.mode == "ahead" and h.there == true and m.pose ~= nil end
-- Едут в чужой машине: внутри, когда они за рулём, вне, когда они выходят, где бы это ни было.
local function hosted(m, me, dt)
    local h, ped = m.host, m.partner
    if h.partner_down or h.over or h.partner == nil or not there(h.partner) or dead(h.partner) or h.car == nil or not there(h.car) or dead(h.car) then
        local car = h.car
        m.host = nil
        if car ~= nil and there(car) and not dead(car) and not h.over then -- водитель лежит: кто-то берёт руль
            m.drives, m.car, m.car_kind, m.mode, m.order, m.since, m.grouped = true, car, h.car_kind, nil, nil, 9, m.grouped
            h.car = nil
            for _, o in ipairs(everyone()) do if o.host == h then o.host = m end end
            C.log(m.partner_name .. " берёт руль")
            C.notify(m.partner_name, "Руль у меня.")
        elseif not m.grouped then
            m.grouped = true
            C.on.join(m)
        end
        return
    end
    if o_waits(m, h) then return end
    local inside = N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", ped, h.car, false) == true
    local driver_in = N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", h.partner, h.car, false) == true
    if (driver_in and h.order ~= "out") or h.order == "enter" then
        if inside then m.foot_t = 0 return end
        if m.grouped then N("PED::REMOVE_PED_FROM_GROUP", "h->", ped) m.grouped = nil end
        m.foot_t = (m.foot_t or 0) + dt
        m.ride_t = (m.ride_t or 9) + dt
        local seat = m.seat
        local who = N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", h.car, seat)
        if there(who) and who ~= ped then seat = C.free(h.car)[1] end -- you're in it
        if seat == nil then
            m.host = nil -- full: with you, then
            m.grouped = true
            C.on.join(m)
            return
        end
        if m.foot_t > 26 or (m.foot_t > 11 and N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", ped) ~= true) then
            N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, h.car, seat)
            m.foot_t = 0
        elseif m.ride_t > 7 then
            m.ride_t = 0
            N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", ped, h.car, -1, seat, 1.8, 1)
        end
        return
    end
    m.foot_t = 0
    if inside then
        m.ride_t = (m.ride_t or 9) + dt
        if m.ride_t > 4 and speed(h.car) < 1.5 then
            m.ride_t = 0
            N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", ped, 0, 0)
        end
    elseif not m.grouped and not riding(ped) then
        m.grouped, m.ride_t = true, 9
        C.on.join(m)
    end
end
-- На крыше или на боку: на этом никуда не поедешь. Скажи им выйти, или разберутся сами.
local function get_out(m)
    drop_ask(m)
    local car = m.car
    C.log(m.partner_name .. ": вышел из тряски")
    local all = C.riding_with(m)
    table.insert(all, m)
    for _, o in ipairs(all) do
        if o.partner ~= nil and there(o.partner) and N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", o.partner, car, false) == true then
            N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", o.partner, 0, 0)
            o.climb, o.climb_car = 0, car
        end
        o.host, o.grouped, o.order, o.ride_t = nil, nil, nil, 0
    end
    m.drives, m.car, m.mode, m.over_t = false, nil, nil, 0
    C.notify(m.partner_name, "Мы вышли. Посмотри на машину и скажи, кто ведёт.")
end
C.get_out = get_out
function C.flipped(car)
    if N("ENTITY::IS_ENTITY_UPSIDEDOWN", "h->b", car) == true then return true end
    local up = N("ENTITY::GET_ENTITY_UPRIGHT_VALUE", "h->f32", car)
    return type(up) == "number" and up < 0.35
end
-- Истина, пока им нечего делать.
local function wreck(m, me, dt)
    if m.climb ~= nil then
        m.climb += dt
        local ped = m.partner
        if not riding(ped) then m.climb = nil return false end
        if m.climb > 4 then -- the door's jammed: out through the window
            local x, y, z = where(m.climb_car)
            m.climb = 2
            N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", ped, 0, 16)
            m.jams = (m.jams or 0) + 1
            if m.jams > 1 and x ~= nil then
                local gz = C.on.standable(x + 2.6 + m.jams * 0.3, y, z, me, 0.35)
                if gz ~= nil then
                    NpcDirector.clear_tasks(ped, true)
                    N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, x + 2.6 + m.jams * 0.3, y, gz + 1, false, false, false, 0.0)
                end
            end
        end
        return true
    end
    local car = m.car
    if not m.drives or car == nil or not there(car) then return false end
    if not C.flipped(car) or speed(car) > 2 then
        if (m.over_t or 0) > 0 then drop_ask(m) end
        m.over_t = 0
        return false
    end
    m.over_t = (m.over_t or 0) + dt
    if m.over_t < 1 then return true end
    local x, y = where(car)
    local px, py = where(me)
    if not riding(m.partner) then -- nobody goes back into that
        m.drives, m.car, m.mode = false, nil, nil
        for _, o in ipairs(C.riding_with(m)) do o.host = nil end
        drop_ask(m)
        return false
    end
    if x ~= nil and px ~= nil and WorldNav.dist2d(x, y, px, py) < 30 then
        m.asks = true
        local yes = C.on.ask(m, car, "СКАЖИ ИМ ВЫЙТИ") or m.tapped
        m.tapped = nil
        if yes then get_out(m) return true end
    else
        drop_ask(m)
    end
    if m.over_t > 18 or N("FIRE::IS_ENTITY_ON_FIRE", "h->b", car) == true then get_out(m) end
    return true
end
-- Who could take a car: everybody who's here and standing, and your partner first. { m, name }
function C.hands(lead)
    if lead ~= nil and (C.lead == nil or C.lead.partner ~= lead.partner) then
        C.lead = { partner = lead.partner, partner_name = lead.partner_name, d = lead, src = lead, n = 0, seat = 0, with = true, since = 9, look = 0, t = 0, still = 0, lost = 0, drives = false, grouped = true }
    end
    local out = {}
    for _, list in ipairs({ everyone(), C.after }) do
        for _, m in ipairs(list) do
            if m.partner ~= nil and m.with and not m.over and not m.partner_down and there(m.partner) and not dead(m.partner) then
                local x, y = where(m.partner)
                local px, py = where(C.me)
                if x ~= nil and px ~= nil and WorldNav.dist2d(x, y, px, py) < 70 then table.insert(out, m) end
            end
        end
    end
    return out
end
function C.seats(car)
    local most = N("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS", "u64->i32", (N("ENTITY::GET_ENTITY_MODEL", "h->u64", car)))
    return if type(most) == "number" and most > 0 then most else 4
end
-- This one drives that car. along: who gets in with them; you: your seat (0, 1, 2), or nil when you don't come.
function C.assign(m, car, along, you)
    if not there(car) or dead(car) or m.partner == nil then return false end
    N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", car, true, true)
    N("VEHICLE::SET_VEHICLE_DOORS_LOCKED", "h,i32->", car, 1)
    local function free(o)
        drop_ask(o)
        if o.grouped then N("PED::REMOVE_PED_FROM_GROUP", "h->", o.partner) o.grouped = nil end
        if o.drives and o.car ~= nil and o.car ~= car then
            for _, r in ipairs(C.riding_with(o)) do r.host, r.grouped = nil, nil end
            if there(o.car) then C.on.kept(o.car) end
        end
        o.host, o.climb, o.foot_t, o.ride_t, o.order, o.since, o.want = nil, nil, 0, 9, nil, 9, nil
        local i = table.find(C.riders, o)
        if i ~= nil then table.remove(C.riders, i) end
    end
    free(m)
    m.drives, m.car, m.had_power, m.back = true, car, nil, 0
    m.car_kind = 2
    m.stay = 420
    local seat = 0
    for _, o in ipairs(along) do
        if seat == you then seat += 1 end
        if o ~= m and seat <= C.seats(car) - 2 then
            free(o)
            o.drives, o.car, o.mode, o.host, o.seat = false, nil, nil, m, seat
            o.stay = 420
            seat += 1
        end
    end
    C.seat = you
    set_mode(m, if you ~= nil then "fetch" else nil)
    C.log(string.format("%s берёт машину, %d поехали%s", m.partner_name, #along, if you ~= nil then ", и ты" else ""))
    return true
end
-- Он занят машиной, которую ты дал? Значит, с тобой не едет.
function C.lead_busy(ped)
    local m = C.lead
    return m ~= nil and m.partner == ped and (m.drives or m.host ~= nil or m.climb ~= nil)
end
local function lead_step(dt, me)
    local m = C.lead
    if m == nil then return end
    if m.src.partner ~= m.partner or m.src.partner_down or not there(m.partner) or dead(m.partner) then
        for _, o in ipairs(C.riding_with(m)) do o.host, o.grouped = nil, nil end
        drop_ask(m)
        C.lead = nil
        return
    end
    m.look -= dt
    m.since += dt
    if m.look > 0 then return end
    m.look = 0.25
    if m.src.partner_free then m.was_free = true return end
    if m.was_free then m.was_free, m.order, m.grouped = nil, nil, nil end
    if wreck(m, me, 0.25) then return end
    if m.drives and m.mode ~= nil then ordered(m, me, 0.25)
    elseif m.drives then drive(m, me, 0.25)
    elseif m.host ~= nil then hosted(m, me, 0.25)
    elseif not m.grouped and not riding(m.partner) then
        m.grouped = true
        C.on.join(m)
    end
end
C.send_home = function(m) go_home(m) end
-- Their car, them driving, you next to them. Walking up and getting in never throws them out any more.
local lift = nil -- the one whose car you're standing next to
function C.chauffeur(dt, me)
    if riding(me) or C.seat == -1 then
        if lift ~= nil then C.on.unask(lift) lift.lifts = nil lift = nil end
        return
    end
    local px, py = where(me)
    if px == nil then return end
    local best, least = nil, 4.6
    for _, m in ipairs(C.drivers()) do
        if m.with and m.partner ~= nil and m.car ~= nil and there(m.car) and not dead(m.car) and not m.partner_free and not m.asks and (m.over_t or 0) == 0 and there(m.partner) and not dead(m.partner) then
            local x, y = where(m.car)
            local far = WorldNav.dist2d(x, y, px, py)
            if far < least and speed(m.car) < 3 then best, least = m, far end
            -- встроенное «сесть» лезет за руль: обходим с другой стороны
            if far < 9 and N("PED::IS_PED_GETTING_INTO_A_VEHICLE", "h->b", me) == true and N("PED::GET_VEHICLE_PED_IS_ENTERING", "h,b->h", me, false) == m.car
                and m.boarding == nil and N("PED::GET_SEAT_PED_IS_TRYING_TO_ENTER", "h->i32", me) == -1 then
                C.log("обходим с другой стороны машины " .. m.partner_name)
                C.get_in(m, me)
                return
            end
        end
    end
    if lift ~= nil and lift ~= best then C.on.unask(lift) lift.lifts = nil lift = nil end
    if best == nil or best.boarding ~= nil then return end
    lift = best
    best.lifts = true
    if C.on.ask(best, best.car, "ЕДЁМ С " .. best.partner_name) or C.on.tap(best) then
        C.on.unask(best)
        best.lifts, lift = nil, nil
        C.get_in(best, me)
    end
end
-- You in their car, them at the wheel, whatever the game wants: it slides whoever sits next to an empty driver's seat over
-- к рулю и выкидывает оттуда водителя.
local wait_in = 0
function C.passenger(dt, me)
    if not riding(me) then
        wait_in += dt
        if C.belted ~= nil and wait_in > 15 then
            N("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", me, 51, false)
            C.belted = nil
        end
        return
    end
    wait_in = 0
    C.ridden = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
    C.shot_t = if N("PED::IS_PED_SHOOTING", "h->b", me) == true then 0 else (C.shot_t or 99) + dt
    local car = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
    local m = nil
    for _, o in ipairs(C.drivers()) do if o.car == car and o.partner ~= nil and there(o.partner) and not dead(o.partner) and not o.partner_free and not o.partner_down then m = o end end
    if m == nil then
        if C.belted ~= nil then
            N("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", me, 51, false)
            C.belted = nil
        end
        return
    end
    if C.belted ~= me or m.locked ~= car then
        C.belted, m.locked = me, car
        N("PED::SET_PED_CONFIG_FLAG", "h,i32,b->", me, 51, true)
        N("VEHICLE::SET_VEHICLE_EXCLUSIVE_DRIVER", "h,h,i32->", car, m.partner, 0)
    end
    if N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, -1) == me then
        local seat = m.yours or 0
        if there(N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, seat)) then
            for k = 0, C.seats(car) - 2 do if not there(N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, k)) then seat = k break end end
        end
        N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", me, car, seat)
        N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", m.partner, car, -1)
        m.order, m.since, m.back = nil, 0, 0
        C.log(m.partner_name .. " остаётся за рулём")
    end
end
-- Прямо сейчас кто-то из них везёт тебя.
function C.driven()
    if C.me == nil or not riding(C.me) then return false end
    local car = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", C.me, false)
    for _, m in ipairs(C.drivers()) do if m.car == car and m.partner ~= nil then return true end end
    return false
end
function C.get_in(m, me)
    if not inside_wheel(m.partner, m.car) then
        if m.grouped then N("PED::REMOVE_PED_FROM_GROUP", "h->", m.partner) m.grouped = nil end
        N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", m.partner, m.car, -1, -1, 2.0, 1)
    elseif speed(m.car) > 0.3 then
        halt(m, 9000)
    end
    if m.mode ~= "fetch" then set_mode(m, "fetch") end
    m.order, m.since = "enter", 0
    take_seat(m, me)
end
-- Все здесь (или в пути): поехали.
function C.go()
    local late, ahead = {}, {}
    for _, m in ipairs(C.mates) do
        if m.drives and not m.with and not m.over then
            m.with = true
            if m.mode == "ahead" then
                local x, y = where(C.me)
                m.due = C.THERE
                table.insert(ahead, m.partner_name)
            else
                m.eta = nil
                waited(m, C.me, 0)
                if m.eta > 5 then table.insert(late, m.partner_name .. " " .. clock(m.eta)) end
            end
        end
        m.with = true
    end
    if #ahead > 0 then C.notify(table.concat(ahead, " и "), "Встречу вас там. Припаркуюсь рядом, вне зоны видимости.") end
    if #late > 0 then C.notify("В ПУТИ: " .. table.concat(late, ", "), "Подожди их здесь, или " .. Keys.name("K") .. " и скажи им встречи там.") end
end
function C.seated()
    for _, m in ipairs(C.mates) do
        if m.partner ~= nil and not m.partner_down and not m.drives and m.host == nil and not riding(m.partner) then return false end
    end
    return true
end
function C.step(dt, me, going)
    cast:tick(dt)
    rest_step(dt)
    C.me = me
    C.passenger(dt, me)
    for _, m in ipairs(C.drivers()) do if m.asks and C.on.tap(m) then m.tapped = true end end
    for _, m in ipairs(C.mates) do
        m.look -= dt
        m.since = (m.since or 0) + dt
        if m.partner ~= nil and not m.partner_down and m.with and not quiet(m) then
            C.on.brain(m, dt)
        end
        if m.look <= 0 and not m.over and not m.partner_down then
            local step = 0.25 - m.look
            m.look = 0.25
            m.t += step
            if m.partner == nil then
                local meet = m.d.meet
                if not calling and m.tries < 5 and going then
                    if m.drives then
                        if m.with and waited(m, me, step) then
                            if m.car == nil then
                                arrive(m, me, step)
                            else
                                local x, y, z = where(m.car)
                                if x == nil then m.car = nil else
                                    make(m, x + 2.5, y, z, 0, function(ped)
                                        N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, m.car, -1)
                                        awake(ped)
                                        C.log(m.partner_name .. " ведёт")
                                        if m.mode == "ahead" then arrived(m) else C.notify(m.partner_name, "Следом за тобой. Поеду за тобой.") end
                                    end)
                                end
                            end
                        end
                    elseif m.host ~= nil then -- в машине друга, когда она будет там
                        local h = m.host
                        if h.over or h.partner_down then
                            m.over = true -- never got here
                        elseif h.partner ~= nil and h.car ~= nil and there(h.car) then
                            local x, y, z = where(h.car)
                            make(m, x - 2.5, y, z, 0, function(ped)
                                N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, h.car, m.seat)
                                awake(ped)
                                C.log(m.partner_name .. " едет с " .. h.partner_name)
                            end)
                        end
                    elseif meet ~= nil and m.d.partner ~= nil and m.d.suited then -- когда напарник там и одет
                        local at = beside(m, meet.at, me)
                        make(m, at[1], at[2], at[3], C.on.facing(at[1], at[2], meet.at[1], meet.at[2]), function(ped)
                            N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, at[1], at[2], at[3] + 1, false, false, false, 0.0)
                            N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", ped, false) -- пока не оденутся
                            C.log(m.partner_name .. " тоже ждёт")
                        end)
                    end
                end
            elseif there(m.partner) and not dead(m.partner) then
                C.on.dress(m)
                if not m.suited and not m.drives and m.host == nil and m.t > 40 and not m.shown then
                    m.shown = true
                    N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", m.partner, true)
                end
                if m.with and not m.partner_free and not m.hauling and not wreck(m, me, step) then
                    if m.drives and m.mode ~= nil then
                        ordered(m, me, step)
                    elseif m.drives then
                        drive(m, me, step)
                    elseif m.host ~= nil then
                        hosted(m, me, step)
                    elseif not m.grouped and (m.suited or m.shown) then
                        m.grouped = true
                        C.on.join(m)
                    elseif m.grouped then
                        C.ride(m, me, step)
                    end
                end
            end
        end
    end
    lead_step(dt, me)
    C.after_step(dt, me)
    -- the ones on their way home
    for i = #C.leaving, 1, -1 do
        local l = C.leaving[i]
        l.t += dt
        l.wait -= dt
        if l.wait <= 0 and l.car ~= nil and there(l.car) and me ~= nil and riding(me) and N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false) == l.car then
            l.wait, l.t = 1, 0 -- you're still in their car: they drive on
        elseif l.wait <= 0 then
            l.wait = 1
            if not there(l.ped) or dead(l.ped) or l.t > 420 then
                if there(l.ped) then unneeded(l.ped) end
                table.remove(C.leaving, i)
            elseif l.car ~= nil and there(l.car) and N("PED::IS_PED_IN_VEHICLE", "h,h,b->b", l.ped, l.car, false) == true then
                N("TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,u32,b->", l.ped, l.car, 18.0, STYLE, false)
                unneeded(l.ped)
                unneeded(l.car)
                table.remove(C.leaving, i)
            elseif l.car ~= nil and there(l.car) and not l.tried then
                l.tried = true
                l.wait = 12
                N("TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32->", l.ped, l.car, 20000, -1, 1.0, 1)
            elseif riding(l.ped) then
                local v = N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", l.ped, false)
                if v == nil or speed(v) < 2 then
                    l.wait = 5
                    N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", l.ped, 0, 0)
                end
            else
                NpcDirector.set_ambient_wander(l.ped, { radius = 10 })
                unneeded(l.ped)
                if l.car ~= nil and there(l.car) then unneeded(l.car) end
                table.remove(C.leaving, i)
            end
        end
    end
end
C.leaving = {}
-- Дело кончено, так или иначе.
function C.done(stay)
    local px, py = nil, nil
    if C.me ~= nil then px, py = where(C.me) end
    local broke = stay and C.on.wrecked()
    if C.lead ~= nil then
        drop_ask(C.lead)
        if stay and C.lead_busy(C.lead.partner) then
            C.lead.src, C.lead.d = { partner = C.lead.partner }, {}
        else
            for _, o in ipairs(C.mates) do if o.host ~= nil and o.host == C.lead then o.host = nil end end
            C.lead = nil
        end
    end
    local waits, names = false, {}
    local function near(m) -- their car is here and they can take you
        if not stay or px == nil or not m.drives or m.partner == nil or m.partner_down or m.car == nil or not there(m.car) or dead(m.car) then return false end
        local x, y = where(m.car)
        return x ~= nil and WorldNav.dist2d(x, y, px, py) < 260
    end
    local stays, new = {}, {}
    for _, m in ipairs(C.mates) do stays[m] = near(m) end
    for _, m in ipairs(C.mates) do waits = waits or near(m) end
    for _, m in ipairs(C.mates) do
        local keep_them = stays[m] or (m.host ~= nil and stays[m.host] == true)
        if m.asks then C.on.unask(m) m.asks = nil end
        m.over = true
        local ped = m.partner
        if ped ~= nil and there(ped) and not dead(ped) and not m.partner_down then
            cast:untrack(ped)
            if stay and not keep_them then -- everybody who's around stays around, until you tell them otherwise
                local x, y = where(ped)
                keep_them = x ~= nil and px ~= nil and WorldNav.dist2d(x, y, px, py) < 260
            end
            if keep_them then
                N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
                N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
                local n = { partner = ped, partner_name = m.partner_name, car = m.car, car_kind = m.car_kind, drives = m.drives, hired = m.hired, after = true, with = true,
                    n = m.n, d = {}, crew = {}, t = 0, look = 0, stay = 600, since = 0, still = 0, lost = 0, tries = 0, seat = m.seat, grouped = m.grouped, kit = m.kit or true, smart = m.smart, person = m.person,
                    walks = m.hired ~= nil and m.kit ~= nil, p_clock = 0, partner_free = m.partner_free, low = m.low, gun_out = m.gun_out, host_was = m.host }
                if m.drives then
                    n.mode = if m.mode == "run" or m.mode == "fetch" then m.mode else nil
                    n.mode_t, n.hp = m.mode_t or 0, nil
                    n.to, n.order, n.going, n.done_at = m.to, m.order, m.going, m.done_at
                    table.insert(names, m.partner_name)
                end
                table.insert(C.after, n)
                new[m] = n
                C.on.keep(m)
            else
                C.on.leave(m)
                N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", ped, 0x5595784F, true, 0, false, false)
                table.insert(C.leaving, { ped = ped, car = m.car, t = 0, wait = 3 })
                if m.hired ~= nil and m.kit ~= nil then C.on.walks(m.hired) end
            end
        else
            if ped ~= nil then C.on.leave(m) end
            if m.car ~= nil and there(m.car) then unneeded(m.car) end
        end
    end
    for _, n in ipairs(C.after) do if n.host_was ~= nil then n.host, n.host_was = if n.host_was == C.lead then C.lead else new[n.host_was], nil end end
    C.mates, C.riders = {}, {}
    if #C.after > 0 and stay then
        C.notify(if broke and #names > 0 then "МАШИНА ОТЪЕЗЖАЕТ" else "ВСЁ ЕЩЁ С ТОБОЙ", if broke and #names > 0 then table.concat(names, " и ") .. " могут отвезти: подойди к машине."
            else "Держи " .. string.lower(Keys.name("AIM")) .. " на ком-нибудь, чтобы отправить домой.")
    end
end
function C.free(car)
    local out = {}
    local most = N("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS", "u64->i32", (N("ENTITY::GET_ENTITY_MODEL", "h->u64", car)))
    for k = 0, (if type(most) == "number" and most > 0 then most else 4) - 2 do
        if not there(N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", car, k)) then table.insert(out, k) end
    end
    return out
end
-- Кто-то из банды ещё в пути в эту машину?
function C.climbing(car)
    for _, m in ipairs(C.after) do
        if not m.drives and not m.over and m.host == nil and m.partner ~= nil and there(m.partner) and not riding(m.partner) and #C.free(car) > 0 then return true end
    end
    return false
end
local function after_step(dt, me)
    local driver = false
    for i = #C.after, 1, -1 do
        local m = C.after[i]
        m.look -= dt
        m.since += dt
        driver = driver or (m.drives and not m.over)
        if not m.over and m.partner ~= nil and there(m.partner) and not dead(m.partner) and not quiet(m) then C.on.brain(m, dt) end
        if m.look <= 0 then
            m.look = 0.25
            local ped = m.partner
            if m.over or ped == nil or not there(ped) or dead(ped) then
                drop_ask(m)
                if not m.over and m.car ~= nil and there(m.car) then unneeded(m.car) end
                table.remove(C.after, i)
            else
                local ax, ay = where(ped)
                local bx, by = where(me)
                m.astray = if ax ~= nil and bx ~= nil and WorldNav.dist2d(ax, ay, bx, by) > 420 then (m.astray or 0) + 0.25 else 0
                m.stay = if m.astray > 60 then 0 else 600 -- lost you for good
                if wreck(m, me, 0.25) or m.partner_free then
                    m.stay = math.max(m.stay, 60)
                elseif m.host ~= nil then
                    hosted(m, me, 0.25)
                elseif m.drives then
                    if m.mode ~= nil then ordered(m, me, 0.25) elseif m.car ~= nil then drive(m, me, 0.25) end
                elseif not m.grouped then
                    m.grouped = true
                    C.on.join(m)
                else
                    C.ride(m, me, 0.25)
                end
                if m.stay <= 0 then go_home(m) end
            end
        end
    end
end
C.after_step = after_step
function C.dismiss() for _, m in ipairs(C.after) do if not m.over then go_home(m) end end end
function C.untrack(ped) cast:untrack(ped) end
function C.stop()
    C.done()
    C.dismiss()
    for _, l in ipairs(C.leaving) do
        if there(l.ped) then unneeded(l.ped) end
        if l.car ~= nil and there(l.car) then unneeded(l.car) end
    end
    C.leaving = {}
    keep()
end
return C
