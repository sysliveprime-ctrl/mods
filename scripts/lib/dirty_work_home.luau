--!nonstrict
-- Dirty Work: безопасные дома. Настоящие здания, которые покупаешь в приложении и заходишь через собственную дверь. Твои сумки ложатся
-- на пол там, на столе лежат пушки, твои люди приходят по зову, и на следующее дело идёте вместе.
-- И твои углы, и кто ещё там, как районы на карте.
local WorldNav = require("world_nav")
local NpcDirector = require("npc_director")
local Pickup = require("dirty_work_pickup")
local Doors = require("dirty_work_doors")
local Raids = require("dirty_work_raids")
local Crew = require("dirty_work_crew")
local Keys = require("dirty_work_keys")
local Say = require("dirty_work_say")
local Room = require("dirty_work_room")
local H = {}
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
local function pick(l) return l[math.random(#l)] end
local function pressed(key, pad) return vise.input.just_pressed(key) or vise.input.pad_just_pressed(pad) end
H.on = {} -- filled in by the main script
-- Что у тебя на самом деле: наличка при тебе, и что в BuckMe. nil: игра не сказала.
local WALLET = 0x96F2DE61
function H.funds()
    local cash = N("VISE::_ADD_CASH", "u32,i64->i64", WALLET, 0)
    local bank = N("VISE::_GET_BANK_BALANCE", "u32->i64", 0)
    return if type(cash) == "number" and cash >= 0 then cash else nil, if type(bank) == "number" and bank >= 0 then bank else nil
end
-- Платит за что-то, только за деньги, которые реально есть: всё из твоего кошелька, или всё из BuckMe. Возвращает
-- откуда, или nil когда ничего не куплено.
function H.on.charge(n)
    local cash, bank = H.funds()
    H.log(string.format("price %d, wallet %s, BuckMe %s", n, tostring(cash), tostring(bank)))
    if cash ~= nil and cash >= n then
        local after = N("VISE::_ADD_CASH", "u32,i64->i64", WALLET, -n)
        local now_ = H.funds()
        if type(after) == "number" and now_ ~= nil and cash - now_ >= n then
            H.log("оплатил из кошелька, осталось " .. now_)
            return "твой кошелёк"
        end
        if now_ ~= nil and now_ < cash then N("VISE::_ADD_CASH", "u32,i64->i64", WALLET, cash - now_) end
        H.log("кошелёк не оплатил")
        return nil
    end
    if bank ~= nil and bank >= n then
        local took = N("VISE::_BANK_DEBIT", "i64->i64", n)
        H.log("BuckMe paid " .. tostring(took))
        if type(took) == "number" and took >= n then return "BuckMe" end
    end
    return nil
end
-- Что происходит за столом: об этом задании, с тем, что реально есть.
function H.on.briefing(c, a, b)
    a = a or H.on.first() or "CAL"
    b = b or a
    local gang = if c.gang ~= nil and c.gang.name ~= nil and (c.raid ~= nil or c.kind == "wipe" or c.kind == "turf") then c.gang.name else nil
    local many = math.max(1, (c.targets or 1) + (c.guards or 0))
    local l = { { "ТЫ", "Так, слушайте сюда. " .. c.place.name .. "." .. (if gang ~= nil then " " .. gang .. "." else " Имя — " .. tostring(c.who) .. ".") } }
    if c.raid ~= nil then table.insert(l, { a, "Сколько они держат?" }) table.insert(l, { "ТЫ", "Хватит. Забираем всё и делим." })
    else table.insert(l, { a, "Сколько платят?" }) table.insert(l, { "ТЫ", H.on.money(c.best) .. ". Чисто." }) end
    table.insert(l, { b, "Сколько их?" })
    table.insert(l, { "ТЫ", if many >= 10 then "Дюжина, может больше. Они не дураки." elseif many >= 5 then "Шесть, семь. Все с оружием." else "Парочка. Не зевай." })
    if c.invade then table.insert(l, { a, "Это дом. Один входит спереди, другой смотрит сзади." }) table.insert(l, { "ТЫ", "Комната за комнатой. Никто не лезет вперёд." })
    else table.insert(l, { a, "Я бы зашёл с двух сторон." }) table.insert(l, { "ТЫ", "Хорошо. Ты слева, я справа. Ждёшь моего выстрела." }) end
    table.insert(l, { b, pick({ "А если приедут копы?", "А если всё пойдёт не так?" }) })
    table.insert(l, { "ТЫ", "Тогда мы уходим. Назад сюда, по одному." })
    table.insert(l, { a, pick({ "Я в деле. Пошли.", "Понял, без вопросов.", "Ждал этого задания." }) })
    for _, x in ipairs(l) do if x[1] == "ТЫ" then x[1] = H.on.you() end end
    return l
end
H.log = function(_) end
-- at: здание; следующие в списке — на когда в первое всё-таки не пустить.
H.LIST = {
    { key = "cuba", name = "МАЛЕНЬКАЯ КУБА", price = 45000, note = "Вайс-Сити. Маленькая тихая улица, всё рядом.",
        at = { { -1164.8, -204.4, 5.1 }, { -1297.8, -769.1, 2.6 }, { -1356.5, -726.7, 4.5 } } },
    { key = "beach", name = "ЮЖНЫЙ ПЛЯЖ", price = 90000, note = "Вайс-Бич. Два квартала от воды.",
        at = { { 1806, 24, 5.1 }, { 1780.2, 214.9, 5.4 }, { -980.8, 1487.2, 6.5 } } },
    { key = "gellhorn", name = "ПОРТ ГЕЛЛХОРН", price = 20000, note = "Номер в мотеле на севере. Никто не задаёт вопросов.",
        at = { { -5324.4, 3443.8, 67 }, { -5356.1, 3474.3, 67 }, { -6364.7, 4329.2, 12.9 } } },
}
H.own, H.stash = {}, { washer = {}, drawer = {} } -- key = which of its addresses; what's lying in your houses
H.show = vise.storage.get("map_areas") ~= "0"
local now = nil -- the house you're at, while you're near it
local function keep()
    local a, b = {}, {}
    for k, i in pairs(H.own) do table.insert(a, k .. "=" .. i) end
    for spot, l in pairs(H.stash) do for k, n in pairs(l) do table.insert(b, spot .. "." .. k .. "=" .. n) end end
    vise.storage.set("houses", table.concat(a, "|"))
    vise.storage.set("homestash", table.concat(b, "|"))
end
function H.load()
    H.own, H.stash = {}, { washer = {}, drawer = {} }
    Room.load()
    if vise.storage.get("homes_ok") ~= "1" then -- houses that were moved because nobody found the door: back to the first address
        vise.storage.set("homes_ok", "1")
        vise.storage.set("houses", (string.gsub(tostring(vise.storage.get("houses") or ""), "=%d+", "=1")))
        vise.storage.set("no_way_in", "")
    end
    for k, i in string.gmatch(tostring(vise.storage.get("houses") or ""), "(%w+)=(%d+)") do H.own[k] = tonumber(i) end
    for spot, k, n in string.gmatch(tostring(vise.storage.get("homestash") or ""), "(%w+)%.(%w+)=(%d+)") do if Raids.DRUGS[k] ~= nil and H.stash[spot] ~= nil then H.stash[spot][k] = tonumber(n) end end
end
local function place(h) return h.at[math.clamp(H.own[h.key] or 1, 1, #h.at)] end
function H.near() return now end
Doors.mine = function(x, y)
    for _, h in ipairs(H.LIST) do
        local p = place(h)
        if WorldNav.dist2d(x, y, p[1], p[2]) < 40 then return true end
    end
    return false
end
-- Внутри, всё расставлено.
function H.ready() return now ~= nil and now.house ~= nil end
-- Двигаем вещи --------------------------------------------------------------------------------------------------
local function sweep(list)
    for _, t in ipairs(list or {}) do if there(t.ent) then Raids.remove(t.ent) end end
end
local function off(s, what)
    if s[what] ~= nil then s[what]:remove() s[what] = nil end
end
-- В какую сторону комната оттуда.
local function room(spots, p)
    local x, y, n = 0, 0, 0
    for _, q in ipairs(spots) do
        if math.abs(q[3] - p[3]) < 1 and WorldNav.dist2d(q[1], q[2], p[1], p[2]) < 5 then x += q[1] y += q[2] n += 1 end
    end
    if n < 2 then return 0 end
    return math.atan2(y / n - p[2], x / n - p[1])
end
local function furnish(s, house)
    s.house = house
    local spots = Pickup.rooms(house, 9)
    local far = spots[1]
    s.corner = { x = far[1], y = far[2], z = far[3], front = room(house.spots, far) }
    local t = spots[2] or far
    s.table = { x = t[1], y = t[2], z = t[3], front = room(house.spots, t) }
    s.seats = {}
    for i = 3, #spots do table.insert(s.seats, spots[i]) end
    if #s.seats == 0 then table.insert(s.seats, far) end
    s.things, s.key = {}, s.h.key
    s.lay = Room.layout(s.p, H.on.near)
    s.hide = { s.corner.x, s.corner.y, s.corner.z }
    if s.lay ~= nil then -- we know these rooms: what's there is what you use
        local d, w = s.lay.desk, s.lay
        s.table = { x = d[1], y = d[2], z = d[3], front = room(house.spots, d) }
        house.gate, house.inn, house.out = w.way_in, w.step_in, w.way_out
        s.hide = { w.drawer.feet[1], w.drawer.feet[2], d[3] }
    else
        local name = Raids.choose(Raids.TABLES)
        local top, bottom = nil, nil
        if name ~= nil then top, bottom = Raids.measure(name) end
        if top ~= nil then
            Raids.prop(s.things, name, t[1], t[2], t[3] - bottom, H.on.near)
            s.things[1].turn = s.table.front + math.pi / 2
            s.table.top = math.clamp(top - bottom, 0.4, 1.1)
        end
    end
    Room.on = { near = H.on.near, near_people = H.on.near_people, notify = H.on.notify, log = H.log }
    Room.saved = H.on.saved or Room.saved
    Room.open(s)
    H.log(string.format("home: %s, %d spots, %d m deep, %s", s.h.name, #house.spots, math.floor(house.spots[#house.spots][4]), if s.lay ~= nil then "the furniture that's there" else "a table of ours"))
end
-- Твои люди ----------------------------------------------------------------------------------------------------
local cast = NpcDirector.Director.new({ default_cleanup_mode = "release" })
H.guests = {}
local HELLO = { "Хорошее место. Никто не шёл за мной.", "Так вот где ты прятался.", "У вас тут что-нибудь выпить есть?", "Тихая улица. Мне нравится.", "Дверь была открыта. Тебе бы починить это." }
local BUSY = { 0xE6B77638, 0x5C7082E0, 0x53C5566F, 0x1C1FF1BA, 0x4226A092, 0xB0941CD8 }
function H.invite()
    local s = now
    if s == nil or s.house == nil then return false end
    local list = H.on.people(3 - #H.guests)
    if #list == 0 then H.on.notify("Никого Рядом", "Все, кого ты знаешь, заняты, ранены или лежат низко.") return false end
    local names = {}
    for _, p in ipairs(list) do
        table.insert(names, p.name)
        table.insert(H.guests, { p = p, t = 0, wait = #names * 2.5, step = "call", seat = s.seats[(#H.guests % #s.seats) + 1] })
    end
    H.on.notify("В ПУТИ", table.concat(names, ", ") .. ". Дай им минутку.")
    H.log("invited " .. table.concat(names, ", "))
    return true
end
local function drop(g)
    if there(g.ped) then
        cast:untrack(g.ped)
        N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", g.ped, false)
        NpcDirector.set_ambient_wander(g.ped, { radius = 60 })
        local b = buffer.create(16)
        buffer.writestring(b, 0, g.ped)
        N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", b)
    end
end
function H.send_home()
    if #H.guests > 0 then Say.say(H.guests[1].p.name, "Alright. Call me when it's on.") end
    for _, g in ipairs(H.guests) do drop(g) end
    H.guests = {}
end
local function go_to(ped, x, y, z, fast) N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", ped, x, y, z, fast, string.rep("\0", 16), false, 0, -1) end
local function guest_step(s, g, dt, me)
    g.t += dt
    if g.step == "call" then
        if g.t < g.wait or g.asked then return end
        g.asked, g.tries = true, (g.tries or 0) + 1
        -- по улице когда есть улица позади, к передней двери иначе
        local x, y, z = Crew.behind(me, g.tries)
        local out = s.house.out
        if x == nil or WorldNav.dist2d(x, y, out[1], out[2]) > 90 then x, y, z = out[1], out[2], out[3] end
        cast:spawn_async({ model = g.p.model, x = x, y = y, z = z, heading = 0, search_radius = 3, snap_ground = false, timeout_ms = 12000, behavior = "none", tag = "guest", async_candidates = H.on.near_people }, function(ped, err)
            if ped == nil then
                H.log(g.p.name .. " did not make it: " .. tostring(err))
                if g.tries < 4 then g.asked, g.t = false, g.wait - 1 else g.step = "gone" end
                return
            end
            if g.over or now == nil then cast:delete(ped) return end
            g.ped, g.step, g.t = ped, "walk", 0
            N("PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", ped, 1862763509)
            N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
            Crew.awake(ped)
            H.on.ready(ped, g.p)
            go_to(ped, g.seat[1], g.seat[2], g.seat[3], 1)
        end)
        return
    end
    if g.step == "gone" then return end
    if not there(g.ped) or dead(g.ped) then
        g.step = "gone"
        if g.ped ~= nil and there(g.ped) then cast:untrack(g.ped) H.on.died(g.p) end
        return
    end
    g.look = (g.look or 0) - dt
    if g.look > 0 then return end
    g.look = 0.5
    local x, y, z = where(g.ped)
    if x == nil then return end
    local to = if g.step == "plan" then g.stand else g.seat
    local far = WorldNav.dist2d(x, y, to[1], to[2])
    if g.step == "walk" or g.step == "plan" then
        if far < 1.1 and math.abs(z - to[3]) < 2 then
            if g.step == "walk" then
                g.step = "home"
                Say.say(g.p.name, pick(HELLO))
                NpcDirector.set_scenario(g.ped, pick(BUSY), { keep_blocking = true, play_enter_anim = false })
            elseif not g.set then
                g.set = true
                NpcDirector.clear_tasks(g.ped)
                N("ENTITY::SET_ENTITY_HEADING", "h,f32->", g.ped, Raids.facing(x, y, s.table.x, s.table.y))
            end
        else
            g.still = if g.x ~= nil and WorldNav.dist2d(x, y, g.x, g.y) < 0.3 then (g.still or 0) + 0.5 else 0
            g.x, g.y = x, y
            if g.still > 2 then -- stuck: again, and in the end they're simply there
                g.still, g.again = 0, (g.again or 0) + 1
                if g.again > (if g.step == "plan" then 1 else 4) then
                    g.again = 0
                    N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", g.ped, to[1], to[2], to[3] + 1, false, false, false, 0.0)
                else go_to(g.ped, to[1], to[2], to[3], 1) end
            end
        end
    end
end
-- План ------------------------------------------------------------------------------------------------------
-- Кто здесь ради него: твои гости, и кто пришёл с тобой.
function H.here()
    local out = {}
    for _, g in ipairs(H.guests) do if (g.step == "home" or g.step == "plan") and there(g.ped) then table.insert(out, g) end end
    return out
end
function H.plan()
    local s = now
    if s == nil or s.house == nil or s.talk ~= nil or H.on.busy() then return false end
    local here = H.here()
    if #here == 0 and H.on.along() == 0 then
        H.on.notify("Пройтись По Плану", "Тут ещё никого нет. Сначала позови свою банду: Грязная работа, БЕЗОПАСНЫЕ ДОМА.")
        return false
    end
    local c = H.on.next_job()
    if c == nil then H.on.notify("Пройтись По Плану", "Сейчас ничего на доске.") return false end
    for i, g in ipairs(here) do
        local a = s.table.front + (i - (#here + 1) / 2) * 1.1
        local x, y = s.table.x + math.cos(a) * 1.5, s.table.y + math.sin(a) * 1.5
        local best, least = g.seat, 99
        for _, q in ipairs(s.house.spots) do
            local d = WorldNav.dist2d(q[1], q[2], x, y)
            if d < least and math.abs(q[3] - s.table.z) < 1 then best, least = q, d end
        end
        g.stand = if least > 1.2 then best else { x, y, s.table.z }
        g.step, g.set, g.still, g.again = "plan", nil, 0, 0
        NpcDirector.clear_tasks(g.ped)
        go_to(g.ped, g.stand[1], g.stand[2], g.stand[3], 1)
    end
    s.talk = { c = c, t = -2.5, n = 0, lines = H.on.briefing(c, here[1] and here[1].p.name, here[2] and here[2].p.name) }
    H.log("going over the plan: " .. c.kind .. " at " .. c.place.name .. ", " .. #here .. " around the table")
    return true
end
local function talk_step(s, dt)
    local k = s.talk
    k.t += dt
    if k.t < 0 then return end
    local l = k.lines[k.n + 1]
    if l == nil then
        s.talk = nil
        local here = H.here()
        for _, g in ipairs(here) do
            cast:untrack(g.ped)
            NpcDirector.clear_tasks(g.ped)
        end
        H.guests = {}
        H.on.take_along(here, k.c) -- they're coming with you
        return
    end
    k.n += 1
    k.t = -Say.time(l[2])
    Say.say(l[1], l[2])
end
-- Передняя дверь ----------------------------------------------------------------------------------------------------
-- Некоторые двери не откроются что бы кто ни делал. E у передней двери впускает тебя, и выпускает обратно.
local gate = { tag = nil, text = nil, wait = 0 }
function H.no_door()
    if gate.tag ~= nil then gate.tag:remove() gate.tag, gate.text = nil, nil end
end
function H.door(house, me, dt, name)
    gate.wait = math.max(0, gate.wait - dt)
    local x, y, z = where(me)
    if x == nil or house == nil or house.out == nil or H.on.typing() or N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", me, false, false, false) == true then H.no_door() return end
    local o, i = house.out, house.inn
    local inside = N("INTERIOR::IS_COLLISION_MARKED_OUTSIDE", "v3->b", x, y, z) == false
    local from, to = if inside then house.gate or i else o, if inside then o else i
    local reach = if inside and house.gate ~= nil then 1.0 else 1.6
    local far = WorldNav.dist2d(x, y, from[1], from[2]) + math.max(0, math.abs(z - from[3] - 1) - 1.2) * 3
    local text = if far < reach then (if inside then "{E} Go outside" else "{E} Go inside") elseif not inside and far < 22 and name ~= nil then name .. ": front door" else nil
    if text ~= gate.text then
        H.no_door()
        if text ~= nil then gate.text, gate.tag = text, Keys.label({ from[1], from[2], from[3] + 1.2 }, text, {}) end
    end
    if far < reach and gate.wait <= 0 and pressed("E", "X") then
        gate.wait = 1.5
        H.no_door()
        -- шаг за дверью, чтобы не стоять в косяке
        local dx, dy = to[1] - from[1], to[2] - from[2]
        N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", me, to[1], to[2], to[3] + 1, false, false, false, 0.0)
        N("ENTITY::SET_ENTITY_HEADING", "h,f32->", me, math.atan2(dy, dx) - math.pi / 2)
        H.log((if inside then "out of " else "into ") .. (name or "the house"))
        return true
    end
    return false
end
-- Каждый кадр ----------------------------------------------------------------------------------------------------
local function leave()
    if now == nil then return end
    for _, w in ipairs({ "tag_table", "tag_bags", "tag_plan" }) do off(now, w) end
    H.no_door()
    sweep(now.things)
    if now.key ~= nil then Room.close(now) end
    for _, g in ipairs(H.guests) do g.over = true drop(g) end
    H.guests, now = {}, nil
end
H.stop = leave
local wait, marks, mark_wait = 0, {}, 0
-- Районы на карте: твои, и те, что ещё держит кто-то другой. И твои дома.
-- Только район: без значка на нём, ничего не висящего в воздухе над местом. big: только на большой карте, не на маленькой.
-- (Названия этих настроек игры нашла sylvester, для VICEHUSTLING.) nil: игра не взяла.
local told = {}
function H.zone(blips, x, y, z, r, look, big)
    if told.no then return nil end
    local id = blips:add_radius_blip(x, y, z, r, { style = vise.joaat("blip_style_area") })
    if id == nil then return nil end
    for _, m in ipairs(if big then { "blip_modifier_area_only", "blip_modifier_pause_map_only", look } else { "blip_modifier_area_only", look }) do
        if N("MAP::BLIP_ADD_MODIFIER", "i32,u32->b", id, vise.joaat(m)) ~= true then
            if not told[m] then told[m] = true H.log("the map didn't take " .. m) end
            if m ~= look then
                if m == "blip_modifier_area_only" then told.no = true end
                blips:remove_blip(id)
                return nil
            end
        end
    end
    if not told.yes then told.yes = true H.log("areas without a symbol: yes") end
    return id
end
local function map_step()
    local want = {}
    if not H.on.busy() then
        for _, h in ipairs(H.LIST) do
            if H.own[h.key] ~= nil then local p = place(h) want["h" .. h.key] = { p[1], p[2], p[3], 40, "blip_modifier_friendly" } end
        end
        if H.show then
            for _, t in ipairs(H.on.areas()) do want[t.key] = { t.x, t.y, 10, 85, "blip_modifier_enemy" } end
        end
    end
    for k, id in pairs(marks) do
        if want[k] == nil then
            H.on.blips:remove_blip(id)
            marks[k] = nil
        end
    end
    for k, w in pairs(want) do
        if marks[k] == nil then marks[k] = H.zone(H.on.blips, w[1], w[2], w[3], w[4], w[5], true) end
    end
end
function H.forget() marks = {} mark_wait = 0 end
function H.tick(dt, me)
    cast:tick(dt)
    mark_wait -= dt
    if mark_wait <= 0 then mark_wait = 3 map_step() end
    wait -= dt
    local x, y, z = where(me)
    if x == nil then return end
    if wait <= 0 then
        wait = 0.5
        if now == nil then
            for _, h in ipairs(H.LIST) do
                local p = place(h)
                if H.own[h.key] ~= nil and WorldNav.dist2d(x, y, p[1], p[2]) < 60 and math.abs(z - p[3]) < 25 then
                    now = { h = h, p = p, s = { break_in = Doors.open }, t = 0, lock = 0 }
                    break
                end
            end
        elseif WorldNav.dist2d(x, y, now.p[1], now.p[2]) > 130 then leave() return end
    end
    local s = now
    if s == nil then return end
    s.t += dt
    if s.house == nil then
        s.look = (s.look or 0) - dt
        if s.look > 0 then return end
        s.look = 0.06
        local house = Pickup.enter(s.s, { s.p[1], s.p[2], z = s.p[3], known = true }, H.on.near, me, 14)
        if house then furnish(s, house)
        elseif house == false then
            s.tries = (s.tries or 0) + 1
            s.s, s.look = { break_in = Doors.open }, 2
            if s.tries >= 5 and WorldNav.dist2d(x, y, s.p[1], s.p[2]) < 30 then -- no way in: the next address, for the same money
                local i = H.own[s.h.key]
                H.log("no way into " .. s.h.name .. ", address " .. i)
                if i < #s.h.at then
                    H.own[s.h.key] = i + 1
                    keep()
                    marks["h" .. s.h.key] = marks["h" .. s.h.key] and (H.on.blips:remove_blip(marks["h" .. s.h.key]) and nil) or nil
                    mark_wait = 0
                    local p = place(s.h)
                    H.on.route(p[1], p[2], p[3])
                    H.on.notify(s.h.name, "Это не годится. Есть другое место за те же деньги: оно на твоей карте.")
                    leave()
                else s.tries = 0 end
            end
        end
        return
    end
    s.lock -= dt
    if s.lock <= 0 then
        s.lock = 3
        for _, e in ipairs(s.house.doors or { s.house.door }) do if there(e) then Doors.open(e) end end
    end
    for _, t in ipairs(s.things) do Raids.watch(t, dt, false) end
    for i = #H.guests, 1, -1 do
        guest_step(s, H.guests[i], dt, me)
        if H.guests[i].step == "gone" then table.remove(H.guests, i) end
    end
    if s.talk ~= nil then talk_step(s, dt) end
    -- что можно сделать отсюда
    if math.abs(z - s.table.z) < 3 and WorldNav.dist2d(x, y, s.p[1], s.p[2]) < 25 then Doors.armed(dt, me, {}, true) end
    local free = not H.on.typing() and s.talk == nil
    local alone = not H.on.busy() and #H.guests == 0
    local plan = free and WorldNav.dist2d(x, y, s.table.x, s.table.y) < 2.4 and math.abs(z - s.table.z) < 2.2 and not H.on.busy() and (#H.here() > 0 or H.on.along() > 0)
    if plan and pressed("G", "Y") then H.plan() off(s, "tag_table") return end
    if Room.tick(s, me, dt, free, alone, H.stash, keep, plan) then H.no_door() off(s, "tag_table") return end
    if not H.on.busy() and H.door(s.house, me, dt, s.h.name) then return end
    if plan and s.tag_table == nil then s.tag_table = Keys.label({ s.table.x, s.table.y, s.table.z + 1.2 }, "{G} Go over the plan", {}) elseif not plan then off(s, "tag_table") end
end
-- Страница -------------------------------------------------------------------------------------------------------
H.armed = nil
function H.page(u, Phone, c)
    if H.sel ~= u.sel() then H.sel, H.armed = u.sel(), nil end
    u.head("БЕЗОПАСНЫЕ ДОМА")
    local cash, bank = H.funds()
    local function can(n) return (cash ~= nil and cash >= n) or (bank ~= nil and bank >= n) end
    Phone.text(16, 88, "КОШЕЛЁК " .. (if cash ~= nil then u.money(cash) else "?"), c.ink, 20)
    Phone.text(344, 88, "BUCKME " .. (if bank ~= nil then u.money(bank) else "?"), c.ink, 20, "right")
    local y = 116
    for _, h in ipairs(H.LIST) do
        local mine = H.own[h.key] ~= nil
        u.row(y, 34, if H.armed == h.key then "ЕЩЁ РАЗ — И КУПИШЬ" else h.name, if mine then "ТВОЁ" else u.money(h.price), function()
            if mine then
                local p = place(h)
                H.on.route(p[1], p[2], p[3])
                H.on.notify(h.name, "Маршрут задан.")
                return
            end
            if not can(h.price) then
                H.on.notify("Не Хватает Денег", h.name .. " стоит " .. u.money(h.price) .. ". У тебя нет этого ни в кошельке, ни в BuckMe.")
                return
            end
            if H.armed ~= h.key then -- the way there first, so you can have a look at it
                H.armed = h.key
                local p = place(h)
                H.on.route(p[1], p[2], p[3])
                H.on.notify(h.name, "Это на твоём GPS. Нажми ещё раз, чтобы купить.")
                return
            end
            H.armed = nil
            local from = H.on.charge(h.price)
            if from == nil then
                H.on.notify("Не Хватает Денег", "Оплата не прошла. Ничего не куплено.")
                return
            end
            H.own[h.key] = 1
            keep()
            mark_wait = 0
            local p = place(h)
            H.on.route(p[1], p[2], p[3])
            H.log("купил " .. h.name)
            H.on.notify("Твоё: " .. h.name, u.money(h.price) .. " из " .. from .. ". Это на твоей карте: заходи через переднюю дверь.")
        end)
        y += 38
        Phone.text(20, y - 2, if H.armed == h.key then "Это на твоём GPS. Сходи посмотри, или купи сейчас." elseif mine or can(h.price) then h.note else "Ты пока не потянешь это.", c.dim, 18, nil, 326)
        y += 24
    end
    Phone.rect(12, y, 336, 1.5, c.line)
    y += 8
    if H.ready() then
        if #H.guests > 0 then
            u.row(y, 34, "ПРОЙТИСЬ ПО ПЛАНУ", ">", function() if H.plan() then u.close() end end)
            y += 38
            u.row(y, 34, "ОТПРАВИТЬ ИХ ДОМОЙ", nil, H.send_home)
        else
            u.row(y, 34, "ПОЗВАТЬ МОЮ БАНДУ", ">", function() if H.invite() then u.close() end end)
        end
        y += 38
    end
    u.row(y, 34, "ТЕРРИТОРИЯ НА КАРТЕ", if H.show then "ВКЛ" else "ВЫКЛ", function()
        H.show = not H.show
        vise.storage.set("map_areas", if H.show then "1" else "0")
        mark_wait = 0
    end)
    y += 44
    local n = 0
    for _, l in pairs(H.stash) do for _, v in pairs(l) do n += v end end
    local say = if H.ready() then "Ты дома. " .. (if n > 0 then n .. " сумок убрано." else "Сумки в стиральную машину или в ящик. Пушки на кровати, можно там поспать и сохраниться.")
        else "Заходи через переднюю дверь. Три пушки на кровати, сумки в стиралке или ящике, спи чтобы сохраниться, и позови свою банду. Красные районы на большой карте: углы."
    for _, line in ipairs(Phone.wrap(say, 326, 19)) do
        Phone.text(16, y, line, c.dim, 19)
        y += 21
    end
    u.foot("ENTER выбрать  BACKSPACE назад")
end
return H
