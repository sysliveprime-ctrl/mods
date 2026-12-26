--!nonstrict
-- Dirty Work: они не забывают. Отбери блок банды или вычисти их тайник, и некоторое время спустя, когда ты занят своим делом,
-- машина полная их подъезжает. Ускользнёшь — тот, кто вёл их, вернётся злее.
local WorldNav = require("world_nav")
local NpcDirector = require("npc_director")
local V = {}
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
local function pick(t) return t[math.random(#t)] end
local function unneeded(h)
    local b = buffer.create(16)
    buffer.writestring(b, 0, h)
    N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", b)
end
V.on = {} -- filled in by the main script
V.log = function(_) end
V.notify = function(_, _) end
V.WAIT = { 480, 1200 } -- seconds of play before they come
V.MOST = 5
V.list = {} -- { key, gang, heat, due, boss, level, why, place }
local BOSSES = { "Туко", "Рейес", "Смоук", "Дьюс", "Марло", "Гхост", "Чино", "Буги", "Флако", "Айс", "Триггер", "Нано", "Псих", "Лефти", "Домино", "Скар" }
local LINES = {
    turf = { "Это НАШ блок!", "Ты думал, можно отобрать наш угол?", "Помнишь нас? Ты забрал наш блок!" },
    stash = { "Где наш товар?!", "Ты обобрал не тех людей!", "Это был наш тайник!" },
    again = { "В этот раз не уйдёшь!", "Помнишь меня?!", "Я говорил — мы тебя найдём!" },
}
local function clean(s) return (string.gsub(tostring(s), "[;|]", " ")) end
local function keep()
    local out = {}
    for _, g in ipairs(V.list) do
        table.insert(out, table.concat({ g.key, clean(g.gang), g.heat, math.floor(math.max(0, g.due)), g.boss, g.level, g.why, clean(g.place) }, ";"))
    end
    vise.storage.set("grudges", table.concat(out, "|"))
end
function V.load()
    local raw = vise.storage.get("grudges")
    if type(raw) ~= "string" then return end
    V.list = {}
    for key, gang, heat, due, boss, level, why, place in string.gmatch(raw, "([^;|]+);([^;|]+);(%d+);(%d+);([^;|]+);(%d+);([^;|]+);([^;|]*)") do
        table.insert(V.list, { key = key, gang = gang, heat = tonumber(heat), due = tonumber(due), boss = boss, level = tonumber(level), why = why, place = place })
    end
end
function V.find(key)
    for i, g in ipairs(V.list) do if g.key == key then return g, i end end
    return nil
end
-- Ты сделал им что-то. why: "turf" или "stash".
function V.wrong(gang, why, place)
    local g = V.find(gang.key)
    if g == nil then
        g = { key = gang.key, gang = gang.name, heat = 0, due = math.random(V.WAIT[1], V.WAIT[2]), boss = pick(BOSSES), level = 1 }
        table.insert(V.list, g)
        while #V.list > V.MOST do table.remove(V.list, 1) end
    else
        g.due = math.min(g.due, math.random(V.WAIT[1], V.WAIT[2]))
    end
    g.heat = math.min(6, g.heat + 1)
    g.why, g.place = why, place or ""
    keep()
    V.log(string.format("%s хотят отомстить (ярость %d) через %.0f с", g.gang, g.heat, g.due))
end
local function settle(g)
    local _, i = V.find(g.key)
    if i ~= nil then table.remove(V.list, i) end
    keep()
end

-- Визит ---------------------------------------------------------------------------------------------------------
local hit = nil
function V.busy() return hit ~= nil end
function V.visit() return hit end
local cast = NpcDirector.Director.new({ default_cleanup_mode = "release" })
local CARS = { "cavalcade3", "baller2", "granger", "emperor", "primo", "landstalker2" }
local function begin(g)
    local want = math.clamp(2 + g.heat // 2 + (if g.level >= 3 then 1 else 0), 2, 4)
    hit = { g = g, step = "find", t = 0, look = 0, men = {}, want = want, tries = 0, units = { { n = 1, want = want, step = "find", t = 0, men = {} } } }
    if g.level >= 2 or g.heat >= 4 then hit.units[2] = { n = 2, want = 2 + (if g.level >= 4 then 1 else 0), step = "find", t = 0, men = {} } end -- ещё машина за первой
    V.log(string.format("%s едут, %d из них в %d машина%s", g.gang, want + (if hit.units[2] ~= nil then hit.units[2].want else 0), #hit.units, if #hit.units > 1 then "и" else "а"))
end
local function finish(how)
    local h, g = hit, hit.g
    hit = nil
    for _, m in ipairs(h.men) do
        if m.blip ~= nil then V.on.blips:remove_blip(m.blip) end
        if there(m.ped) then
            cast:untrack(m.ped)
            if not dead(m.ped) then N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, false) end
            unneeded(m.ped)
        end
    end
    for _, u in ipairs(h.units) do if u.car ~= nil and there(u.car) then unneeded(u.car) end end
    if how == "never" then -- couldn't get to you: some other time
        g.due = 240
    elseif how == "won" then
        g.heat -= 2
        if h.boss_dead or g.heat <= 0 then
            settle(g)
            V.notify(g.gang .. ": СЧИТАЕМСЯ", if h.boss_dead then g.boss .. " мёртв. Никто больше не хочет проверять тебя." else "Они не вернутся.")
        else
            g.due = math.random(V.WAIT[1], V.WAIT[2]) * 1.4
            V.notify("ТЫ ВСЁ ЕЩЁ СТОИШЬ", g.gang .. " потерял нескольких. " .. g.boss .. " всё ещё где-то там.")
        end
    elseif how == "fled" then
        g.level, g.heat = math.min(9, g.level + 1), math.min(6, g.heat + 1)
        g.due = math.random(V.WAIT[1], V.WAIT[2])
        V.notify("ТЫ ПОТЕРЯЛ ИХ", g.boss .. " видел твоё лицо. " .. g.gang .. " вернётся, и приведёт побольше.")
    elseif how == "died" then
        settle(g)
        V.notify(g.gang .. ": СЧИТАЕМСЯ", "Они получили то, ради чего пришли.")
    end
    keep()
    V.log("визит окончен: " .. how)
end
local function fight(m, me)
    N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, false)
    if m.gun ~= nil then N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", m.ped, m.gun, true, 0, false, false) end
    NpcDirector.set_combat_target(m.ped, me)
end
local function enlist(h, u, i)
    h.calling = true
    local g = h.g
    local boss = u.n == 1 and i == 1 and (g.level >= 2 or g.heat >= 3 or math.random() < 0.5)
    local x, y, z = where(u.car)
    cast:spawn_async({ model = if h.tries > 4 then "g_m_m_" .. g.key .. "_00" else V.on.model(g.key, if boss then "boss" else "crew"), x = x + 2.5, y = y, z = z, heading = 0, search_radius = 3,
        snap_ground = false, timeout_ms = 10000, behavior = "none", tag = "revenge", async_candidates = V.on.near_people }, function(ped, err)
        h.calling = false
        h.tries += 1
        if ped == nil then V.log("one of them did not appear: " .. tostring(err)) return end
        if hit ~= h then cast:delete(ped) return end
        N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
        N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
        N("PED::SET_PED_CAN_BE_INCAPACITATED", "h,b->", ped, false)
        N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", ped, u.car, i - 2)
        N("ENTITY::SET_ENTITY_LOAD_COLLISION_FLAG", "h,b->", ped, true)
        N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, false)
        local m = { ped = ped, boss = boss, unit = u, gun = V.on.arm(ped, math.min(5, 1 + g.level), boss) }
        m.hp = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped)
        table.insert(h.men, m)
        table.insert(u.men, m)
    end)
end
local function node(x, y, z)
    local o, w = buffer.create(16), buffer.create(16)
    if N("PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", x, y, z, o, w, 1) ~= true then return nil end
    return buffer.readf32(o, 0), buffer.readf32(o, 4), buffer.readf32(o, 8), buffer.readf32(w, 0)
end
local function upright(car)
    local v = N("ENTITY::GET_ENTITY_UPRIGHT_VALUE", "h->f32", car)
    return type(v) ~= "number" or v > 0.6
end
-- On its wheels, on the ground, pointing along the road.
local function set_right(car, x, y, z, way)
    N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", car, x, y, z + 0.9, false, false, false, 0.0)
    N("ENTITY::SET_ENTITY_HEADING", "h,f32->", car, way)
    V.on.awake(car)
    N("VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", car, false, 0, false)
end
-- Где они начинают: на твоей дороге или похожей, на твоём уровне, достаточно далеко чтобы ты видел как они едут, никогда на виду.
local function start_at(me, k)
    local x, y, z = where(me)
    local _, _, yaw = N("CAMERA::GET_GAMEPLAY_CAM_ROT", "i32->v3", 2)
    local a = (if type(yaw) == "number" then yaw else 0) - math.pi / 2 + ((k % 7) - 3) * 0.33 -- behind the camera
    local r = 95 + (k % 5) * 16
    local nx, ny, nz, way = node(x + math.cos(a) * r, y + math.sin(a) * r, z)
    if nx == nil then return V.on.behind(me, k) end
    local far = WorldNav.dist2d(x, y, nx, ny)
    if far < 70 or far > 210 or math.abs(nz - z) > (if k > 20 then 12 else 6) then return if k > 28 then V.on.behind(me, k) else nil end
    N("STREAMING::REQUEST_COLLISION_AT_COORD", "v3->", nx, ny, nz)
    if #V.on.near(nx, ny, nz, 8, 2, 4) > 0 then return nil end
    if -(x - nx) * math.sin(way) + (y - ny) * math.cos(way) < 0 then way += math.pi end
    return nx, ny, nz, way
end
-- Где они останавливаются: на дороге, длина машины или три покороче тебя, с той стороны откуда приехали. Никогда на тебя.
local function stop_at(u, px, py, pz, x, y)
    local a = math.atan2(y - py, x - px)
    local back = 13 + (u.n - 1) * 8
    for _, off in ipairs({ 0, 0.4, -0.4, 0.8, -0.8 }) do
        local nx, ny, nz = node(px + math.cos(a + off) * back, py + math.sin(a + off) * back, pz)
        if nx ~= nil then
            local far = WorldNav.dist2d(nx, ny, px, py)
            if far > 8 and far < 32 + u.n * 6 and math.abs(nz - pz) < 5 then return nx, ny, nz end
        end
    end
    return px + math.cos(a) * back, py + math.sin(a) * back, pz
end
local SENSIBLE, CHASE = 786475 - 262144, 787004 - 262144
-- Ничего на твоей карте и ни слова, пока они не выйдут из машины, или не начнут стрелять из неё.
local function show(h, u)
    if not h.said then
        h.said = true
        local list = if h.g.level >= 2 and math.random() < 0.6 then LINES.again else LINES[h.g.why] or LINES.stash
        V.on.say(h.g.boss, pick(list))
        V.notify(h.g.gang .. " НАШЁЛ ТЕБЯ", if h.g.why == "turf" then "Они хотят отмщения за " .. (if h.g.place ~= "" then h.g.place else "их блок") .. "." else "Они хотят отмщения за свой тайник.")
    end
    for _, m in ipairs(u.men) do
        if m.blip == nil and there(m.ped) and not dead(m.ped) then m.blip = V.on.blips:add_entity_blip(m.ped, { color = WorldNav.COLORS.RED, scale = 0.8 }) end
    end
end
local function unit_step(h, u, me, dt, px, py, pz)
    u.t += dt
    if u.step == "gone" or u.step == "war" then return end
    local function drop() u.step = "gone" end
    if u.step == "find" then
        if u.t > 60 then drop() return end
        u.k = (u.k or (u.n - 1) * 3) + 1
        local x, y, z, way = start_at(me, u.k)
        if x == nil then return end
        for _, o in ipairs(h.units) do if o ~= u and o.at ~= nil and WorldNav.dist2d(x, y, o.at[1], o.at[2]) < 10 and there(o.car) then local ox, oy = where(o.car) if WorldNav.dist2d(x, y, ox, oy) < 10 then return end end end
        u.at, u.parking, u.model, u.step = { x, y, z, way }, {}, pick(CARS), "car"
    elseif u.step == "car" then
        local car = V.on.park(u.parking, u.model, u.at[1], u.at[2], u.at[3], u.at[4], dt, V.on.near)
        if car == nil then return end
        if car == false then drop() return end
        u.car = car
        if u.n == 1 then h.car = car end
        set_right(car, u.at[1], u.at[2], u.at[3], u.at[4])
        u.step, u.t = "load", 0
    elseif not there(u.car) then
        drop()
    elseif u.step == "load" then
        -- только машина, что стоит на колёсах, получает команду
        if u.t > 0.7 and not upright(u.car) then
            u.rights = (u.rights or 0) + 1
            if u.rights > 5 then drop() return end
            set_right(u.car, u.at[1], u.at[2], u.at[3] + 0.3, u.at[4])
            u.t = 0
            return
        end
        if u.t < 0.7 then return end
        if #u.men >= u.want or (u.t > 25 and #u.men >= 1) then
            u.step, u.t, u.order = "drive", 0, 0
        elseif u.t > 40 or h.tries > 14 then
            drop()
        elseif not h.calling then
            enlist(h, u, #u.men + 1)
        end
    elseif u.step == "drive" or u.step == "brake" then
        local x, y, z = where(u.car)
        local driver = u.men[1].ped
        if x == nil or not there(driver) then drop() return end
        local far, fast = WorldNav.dist2d(x, y, px, py), speed(u.car)
        u.still = if fast < 1 then (u.still or 0) + dt else 0
        local hurt = dead(driver) or dead(u.car)
        for _, m in ipairs(u.men) do
            local hp = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", m.ped)
            if type(hp) == "number" and type(m.hp) == "number" and hp < m.hp - 5 then hurt = true end
        end
        if not upright(u.car) then
            u.over = (u.over or 0) + dt
            if u.over > 0.8 then
                if N("ENTITY::IS_ENTITY_ON_SCREEN", "h->b", u.car) ~= true then
                    local nx, ny, nz, way = node(x, y, z)
                    if nx ~= nil then set_right(u.car, nx, ny, nz, way) u.over, u.order = 0, 0 end
                elseif u.over > 2 then
                    u.step, u.t = "out", 0 -- они вылезают из неё
                end
            end
            return
        end
        u.over = 0
        local mine = riding(me)
        local running = mine and speed(me) > 6
        if u.step == "brake" then
            if fast < 0.7 or u.t > 3.5 then u.step, u.t = "out", 0 end
            return
        end
        local at_spot = u.stop ~= nil and WorldNav.dist2d(x, y, u.stop[1], u.stop[2]) < 7
        if hurt or (not running and (at_spot or far < 13 or (far < 26 and fast < 3 and u.t > 2))) or (far < 60 and u.still > 4) then
            u.step, u.t = "brake", 0
            if there(driver) and not dead(driver) then N("TASK::TASK_VEHICLE_TEMP_ACTION", "h,h,i32,i32->", driver, u.car, 27, 4000) end
            return
        end
        if far > 380 or u.t > 150 then
            for _, m in ipairs(u.men) do if there(m.ped) then unneeded(m.ped) end end
            drop()
            return
        end
        u.order -= dt
        if u.order <= 0 then
            N("PED::SET_DRIVER_ABILITY", "h,f32->", driver, 1.0)
            N("PED::SET_DRIVER_AGGRESSIVENESS", "h,f32->", driver, if running then 0.8 else 0.4)
            N("VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", u.car, true, true, false)
            local tx, ty, tz, go, style = px, py, pz, 0, SENSIBLE
            if running then -- after you, a little faster than you, never flat out into you
                u.stop, u.order = nil, 2.5
                go, style = math.clamp(speed(me) + (if far > 40 then 9 else 3), 14, 38), CHASE
            else -- quick on the way, slower as they come up, and stop short
                tx, ty, tz = stop_at(u, px, py, pz, x, y)
                u.stop, u.order = { tx, ty }, if far > 80 then 2.5 else 1.2
                go = if far > 110 then 23 elseif far > 65 then 16 elseif far > 35 then 11 else 7
            end
            N("TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u64,i32,f32,f32->", driver, u.car, tx, ty, tz, go, 1, "0x0", style, if running then 8.0 else 3.0, -1.0)
            -- задние стреляют, пока вы оба движетесь
            if running and far < 45 then
                show(h, u)
                for i = 2, #u.men do if not u.men[i].at_it then u.men[i].at_it = true fight(u.men[i], me) end end
            end
        end
    elseif u.step == "out" then
        -- остановились: двери открываются, все выходят, и только потом начинается
        for i, m in ipairs(u.men) do
            if m.leave == nil and u.t > 0.25 + (i - 1) * 0.3 then
                m.leave = true
                if there(m.ped) and not dead(m.ped) then
                    N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", m.ped, 0, 0)
                    m.go = 1.7 + math.random() * 0.7
                end
            end
        end
        if u.t > 0.3 + #u.men * 0.3 then
            u.step, u.t = "war", 0
            show(h, u)
            if h.step ~= "war" then h.step, h.t = "war", 0 end
        end
    end
end
local function step(h, me, dt)
    h.t += dt
    local px, py, pz = where(me)
    if px == nil then return end
    if dead(me) then finish("died") return end
    local alive = 0
    for _, u in ipairs(h.units) do
        -- вторая машина едет когда первая тронулась
        if u.n == 1 or h.units[1].step ~= "find" and h.units[1].step ~= "car" and h.units[1].step ~= "load" then unit_step(h, u, me, dt, px, py, pz) end
        if u.step ~= "gone" then alive += 1 end
    end
    if h.step ~= "war" then
        if h.units[1].step ~= h.step and h.units[1].step ~= "war" then h.step = h.units[1].step end
        if h.units[1].step == "gone" and (alive == 0 or #h.men == 0) then finish(if h.said then "fled" else "never") end
        return
    end
    local up, nearest = 0, math.huge
    for _, m in ipairs(h.men) do
        if there(m.ped) and not dead(m.ped) and m.unit.step ~= "gone" then
            up += 1
            local x, y = where(m.ped)
            if x ~= nil then nearest = math.min(nearest, WorldNav.dist2d(x, y, px, py)) end
            if m.leave then
                m.go = (m.go or 0) - dt
                if m.go <= 0 then
                    m.go = if m.sent then 9 else 5
                    -- один приказ, и снова только для того, кто не дерётся
                    if not m.sent or N("PED::IS_PED_IN_COMBAT", "h,h->b", m.ped, me) ~= true then fight(m, me) end
                    m.sent = true
                end
            end
        elseif not m.fell then
            m.fell = true
            if m.boss and there(m.ped) and dead(m.ped) then h.boss_dead = true end
            if m.blip ~= nil then V.on.blips:remove_blip(m.blip) m.blip = nil end
        end
    end
    local coming = false
    for _, u in ipairs(h.units) do coming = coming or (u.step ~= "gone" and u.step ~= "war") end
    if up == 0 and not coming then finish("won") return end
    h.lost = if nearest > 200 and up > 0 and not coming then (h.lost or 0) + dt else 0
    if h.lost > 6 or h.t > 420 then finish("fled") end
end
local clock, saving, calm = 0, 0, 0
-- свободно: больше ничего не происходит, и ты снаружи.
function V.tick(dt, me, free)
    cast:tick(dt)
    clock += dt
    if clock < 0.25 then return end
    local s = clock
    clock = 0
    if hit ~= nil then
        step(hit, me, s)
        return
    end
    if #V.list == 0 then return end
    saving += s
    if saving > 30 then
        saving = 0
        keep()
    end
    local next_one = nil
    for _, g in ipairs(V.list) do
        g.due -= s
        if g.due <= 45 and not g.warned and free then
            g.warned = true
            if math.random() < 0.5 then V.notify("СТОРОЖЕ", "Слух по улице: " .. g.gang .. " ищут тебя.") end
        end
        if g.due <= 0 and next_one == nil then next_one = g end
    end
    calm = if free then calm + s else 0
    if next_one ~= nil and calm > 8 then
        next_one.warned = nil
        begin(next_one)
    end
end
function V.stop()
    if hit ~= nil then finish("never") end
    keep()
end
return V
