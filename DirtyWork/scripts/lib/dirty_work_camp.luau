--!nonstrict
-- Dirty Work: как банда захватывает место. Сначала земля обходится: где можно стоять, где стены, как далеко
-- видно. Потом каждому достаётся место со смыслом: тайник у стены, с кем-то, кто с ним возится, дозорные там,
-- откуда видно, кто идёт, кто-то прислонился к стене, двое-трое поболтать, кто-то ходит кругами.
local WorldNav = require("world_nav")
local Pickup = require("dirty_work_pickup")
local K = {}
local LOOKS, WIDE = 84, 2.45
local function dir(k) return k * math.pi / 4 end
local function far_from(x, y, p) return math.sqrt((x - p.x) ^ 2 + (y - p.y) ^ 2) end
-- Пара шагов за вызов; истина, когда готово. s: { x, y, z } — середина.
function K.survey(s, me, looks)
    s.n, s.points = s.n or 0, s.points or {}
    for _ = 1, looks do
        s.n += 1
        if s.n > LOOKS then return true end
        local a, r = s.n * 2.4, if s.n == 1 then 0 else WIDE * math.sqrt(s.n - 1)
        local x, y = s.x + math.cos(a) * r, s.y + math.sin(a) * r
        -- от ближайшего уже известного места: на его высоте, и ничего между ними
        local by, least = nil, 9
        for _, p in ipairs(s.points) do
            local d = far_from(x, y, p)
            if d < least then by, least = p, d end
        end
        local z = if by ~= nil then by.z else s.z
        local g = Pickup.standable(x, y, z, me, 0.45)
        if g == nil and s.n == 1 then g = s.z end
        if g ~= nil and (by == nil and s.n <= 6 or by ~= nil and not Pickup.between(by.x, by.y, by.z + 0.9, x, y, g + 0.9, me, 1)) then
            local p = { x = x, y = y, z = g, r = r, open = {}, clear = 0 }
            for k = 0, 7 do
                local cx, cy = math.cos(dir(k)), math.sin(dir(k))
                if Pickup.between(x, y, g + 1.3, x + cx * 1.6, y + cy * 1.6, g + 1.3, me, 1) and Pickup.between(x, y, g + 0.5, x + cx * 1.6, y + cy * 1.6, g + 0.5, me, 1) then
                    p.wall = p.wall or dir(k)
                elseif not Pickup.between(x, y, g + 1.5, x + cx * 16, y + cy * 16, g + 1.5, me, 1) then
                    table.insert(p.open, dir(k))
                    p.clear += 1
                end
            end
            table.insert(s.points, p)
        end
    end
    return s.n >= LOOKS
end
local function turn_to(x, y, tx, ty) return math.atan2(ty - y, tx - x) - math.pi / 2 end
local function apart(a, b) return math.abs((a - b + math.pi) % (2 * math.pi) - math.pi) end
-- Где товар: у стены близко к середине, с местом перед ней. { x, y, z, front }
function K.stash(s, way)
    if s.stash ~= nil then return s.stash end
    local best, most = nil, -1e9
    for _, p in ipairs(s.points) do
        if p.r < 11 then
            local room = 0
            for _, q in ipairs(s.points) do if q ~= p and far_from(p.x, p.y, q) < 5 then room += 1 end end
            local score = (if p.wall ~= nil then 3.5 else 0) + math.min(room, 6) * 0.5 - p.r * 0.16 - (if p.clear >= 7 then 1.5 else 0)
            if score > most then best, most = p, score end
        end
    end
    best = best or { x = s.x, y = s.y, z = s.z, r = 0, open = {}, clear = 0 }
    local front = if best.wall ~= nil then best.wall + math.pi else way or best.open[1] or math.random() * 6.28
    s.stash = { x = best.x, y = best.y, z = best.z, front = front, wall = best.wall ~= nil }
    return s.stash
end
-- Все в очереди. o: private (с улицы никто не видит), way (дорога), boss (первый главный),
-- desk (есть стол со всяким товаром), goods (товар вообще есть).
function K.cast(s, queue, o, me)
    local stash = K.stash(s, o.way)
    local used, solos = {}, {}
    local function free(x, y, gap)
        for _, u in ipairs(used) do if far_from(x, y, u) < gap + u.r then return false end end
        return true
    end
    local function in_line(x, y) -- three in a row looks like a parade
        for i = 1, #solos do
            for j = i + 1, #solos do
                local a, b = solos[i], solos[j]
                local dx, dy = b.x - a.x, b.y - a.y
                local long = math.sqrt(dx * dx + dy * dy)
                if long > 0.5 and long < 16 and far_from(x, y, a) < 16 and math.abs((x - a.x) * dy - (y - a.y) * dx) / long < 1.1 then return true end
            end
        end
        return false
    end
    -- лучшее свободное место по этой мере (одно из трёх лучших, так что никогда не одинаково дважды)
    local function find(worth, gap)
        for _, g in ipairs({ gap, gap * 0.7, gap * 0.45 }) do
            local list = {}
            for _, p in ipairs(s.points) do
                if free(p.x, p.y, g) then
                    local w = worth(p)
                    if w ~= nil then table.insert(list, { p, w - (if in_line(p.x, p.y) then 3 else 0) + math.random() * 0.6 }) end
                end
            end
            if #list > 0 then
                table.sort(list, function(a, b) return a[2] > b[2] end)
                return list[math.random(math.min(#list, 2))][1]
            end
        end
        return nil
    end
    local at = 1
    local kinds = {}
    local function give(part, x, y, z, turn, show)
        local q = queue[at]
        if q == nil then return false end
        at += 1
        q.part, q.x, q.y, q.z, q.turn, q.show = part, x, y, z, turn, show == true and o.private == true
        kinds[part] = (kinds[part] or 0) + 1
        return true
    end
    local function claim(x, y, r, solo)
        table.insert(used, { x = x, y = y, r = r })
        if solo then table.insert(solos, { x = x, y = y }) end
    end
    local fx, fy = math.cos(stash.front), math.sin(stash.front)
    local lookouts = {}
    local DO = {}
    function DO.boss()
        claim(stash.x, stash.y, 1, true)
        if queue[at + 1] ~= nil and math.random() < 0.45 then -- in the middle of a conversation
            local sx, sy = -fy * 0.55, fx * 0.55
            give("talk", stash.x + sx, stash.y + sy, stash.z, turn_to(sx, sy, 0, 0))
            give("talk", stash.x - sx, stash.y - sy, stash.z, turn_to(-sx, -sy, 0, 0))
        else
            give(if math.random() < 0.7 then "smoke" else "walk", stash.x, stash.y, stash.z, turn_to(0, 0, fx, fy))
        end
        return true
    end
    function DO.work() -- one or two at the stash, facing it
        claim(stash.x, stash.y, 1.6)
        local out = o.desk or 1.15
        give(if o.desk ~= nil then "bag" else "talk", stash.x + fx * out, stash.y + fy * out, stash.z, turn_to(fx, fy, 0, 0))
        if queue[at] ~= nil and #queue >= 4 then
            local a = stash.front + (if math.random() < 0.5 then 1 else -1) * 0.95
            local x, y = stash.x + math.cos(a) * (out + 0.75), stash.y + math.sin(a) * (out + 0.75)
            give("smoke", x, y, stash.z, turn_to(x, y, stash.x, stash.y))
        end
        return true
    end
    function DO.look() -- sees far, stands off to the side the others don't cover
        local p = find(function(p)
            if p.r < 7 or p.clear < 2 then return nil end
            local w = p.clear * 0.45 + math.min(p.r, 17) * 0.16
            local a = math.atan2(p.y - stash.y, p.x - stash.x)
            if #lookouts == 0 then if o.way ~= nil then w += 2.4 - apart(a, o.way) * 1.6 end
            else
                local nearest = math.pi
                for _, l in ipairs(lookouts) do nearest = math.min(nearest, apart(a, l)) end
                w += nearest * 1.5
            end
            return w
        end, 6)
        if p == nil then return false end
        local a = math.atan2(p.y - stash.y, p.x - stash.x)
        local face, least = a, 9
        for _, k in ipairs(p.open) do local d = apart(k, a) if d < least then face, least = k, d end end
        table.insert(lookouts, a)
        claim(p.x, p.y, 0.6, true)
        return give("post", p.x, p.y, p.z, face - math.pi / 2)
    end
    function DO.lean()
        local p = find(function(p) return if p.wall ~= nil then 3 - math.abs(p.r - 8) * 0.1 else nil end, 4.2)
        if p == nil then return DO.smoke() end
        -- прямо к нему: спиной касается стены
        local cx, cy, gap = math.cos(p.wall), math.sin(p.wall), 1.6
        for k = 2, 15 do
            if Pickup.between(p.x, p.y, p.z + 1.2, p.x + cx * k * 0.1, p.y + cy * k * 0.1, p.z + 1.2, me, 1) then gap = k * 0.1 break end
        end
        local step = math.max(0, gap - 0.32)
        claim(p.x, p.y, 0.7, true)
        return give("lean", p.x + cx * step, p.y + cy * step, p.z, p.wall + math.pi - math.pi / 2)
    end
    local function chat(n)
        if queue[at + n - 1] == nil then return DO.smoke() end
        local p = find(function(p) return if p.r < 15 then 2 - math.abs(p.r - 6) * 0.12 else nil end, 4.6)
        if p == nil then return false end
        claim(p.x, p.y, 1.1, true)
        local a = math.random() * 6.28
        for i = 1, n do
            local b = a + (i - 1) * 6.28 / n + math.random() * 0.35
            local r = if n == 2 then 0.55 else 0.75
            give("talk", p.x + math.cos(b) * r, p.y + math.sin(b) * r, p.z, turn_to(math.cos(b), math.sin(b), 0, 0))
        end
        return true
    end
    function DO.two() return chat(2) end
    function DO.three() return chat(3) end
    function DO.walk()
        local p = find(function(p) return if p.r > 4 then 1 + math.random() else nil end, 4)
        if p == nil then return false end
        claim(p.x, p.y, 0.6)
        return give("walk", p.x, p.y, p.z, math.random() * 6.28, true)
    end
    function DO.smoke()
        local p = find(function(p) return 1.5 - math.abs(p.r - 9) * 0.08 end, 4.2)
        if p == nil then return false end
        claim(p.x, p.y, 0.6, true)
        local k = if #p.open > 0 then p.open[math.random(#p.open)] else math.random() * 6.28
        return give("smoke", p.x, p.y, p.z, k - math.pi / 2)
    end
    local plan = if o.boss then { "boss", "look", "lean", "walk", "look", "two", "look", "walk", "smoke", "two", "look", "lean" }
        else { if o.goods then "work" else "three", "look", "lean", "two", "walk", "look", "smoke", "three", "walk", "lean", "look", "two", "smoke", "walk", "look" }
    local k, missed = 0, 0
    while queue[at] ~= nil and missed < 6 do
        k += 1
        local what = plan[(k - 1) % #plan + 1]
        if k > #plan and (what == "boss" or what == "work") then what = "walk" end
        if DO[what]() then missed = 0 else missed += 1 end
    end
    -- места больше нет: кто лишний — приходит издалека, один здесь, другой там
    while queue[at] ~= nil do
        local p = s.points[math.random(math.max(1, #s.points))] or stash
        give("walk", p.x + math.random() * 1.6 - 0.8, p.y + math.random() * 1.6 - 0.8, p.z, math.random() * 6.28, true)
    end
    local words = {}
    for part, n in pairs(kinds) do table.insert(words, n .. " " .. part) end
    table.sort(words)
    return table.concat(words, ", "), #s.points
end
-- В комнате: лицом туда, где комната, а не в обои.
function K.face(x, y, z, me)
    local best, most = math.random(0, 7), 0
    for k = 0, 7 do
        local far = 0
        for _, d in ipairs({ 1.5, 3, 5, 8 }) do
            if Pickup.between(x, y, z + 1.2, x + math.cos(dir(k)) * d, y + math.sin(dir(k)) * d, z + 1.2, me, 1) then break end
            far = d
        end
        far += math.random() * 0.5
        if far > most then best, most = k, far end
    end
    return dir(best) - math.pi / 2
end
-- Этот человек там, где человек может быть? Не в стене, не в колонне или закрытой щели, и не под землёй.
-- Возвращает почему нет.
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function stuck(x, y, z, me)
    local f = z - 1
    local nx, ny, nz = N("PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", x, y, f, 3, 0)
    if type(nx) ~= "number" or (nx == 0 and ny == 0) then return "нет пути туда" end
    local off = math.sqrt((x - nx) ^ 2 + (y - ny) ^ 2)
    if off > 1.45 then return "негде пройти" end
    if math.abs(nz - f) > 1.6 then return "неверная высота" end
    if off > 0.2 and Pickup.between(nx, ny, nz + 1, x, y, f + 1, me, 1) then return "в стене" end
    for k = 0, 7 do
        if not Pickup.between(x, y, f + 1, x + math.cos(dir(k)) * 1.6, y + math.sin(dir(k)) * 1.6, f + 1, me, 1) then return nil end
    end
    return "зажат со всех сторон"
end
local function better(d, me, m)
    m.look = (m.look or 0) + 1
    local a, r = m.look * 2.4 + (m.spin or 0), 2 + m.look * 0.55
    local x, y = d.x + math.cos(a) * r, d.y + math.sin(a) * r
    local g = Pickup.standable(x, y, d.z, me, 0.5)
    if g ~= nil and Pickup.real_ground(x, y, g) and stuck(x, y, g + 1, me) == nil then return x, y, g end
    return nil
end
-- Вызывается всё время, пока дело идёт: кто появился в плохом месте — переставляется на настоящее, прежде чем ты доберёшься,
-- и цель, которую игра забрала или никогда не создавала, запрошивается снова. role: из-за кого дело (nil: вся банда).
-- on: { stop, wander, exists, coords, blips, log }
function K.settle(d, me, role, on)
    if d.house or d.yacht ~= nil or d.deal ~= nil or d.x == nil or d.alarm or d.stab ~= nil then return end
    local px, py = on.coords(me)
    if px == nil then return end
    if role ~= nil and (d.kills or 0) == 0 then
        local here = d.spawning
        for _, q in ipairs(d.queue) do if q.role == role then here = true end end
        for i = #d.crew, 1, -1 do
            local m = d.crew[i]
            if m.role == role then
                if m.down or on.exists(m.ped) then here = true
                else
                    if m.blip ~= nil then on.blips:remove_blip(m.blip) end
                    table.remove(d.crew, i)
                end
            end
        end
        if not here and not d.none then
            d.again = (d.again or 0) + 1
            if d.again > 4 then d.none = true return end
            local a = math.random() * 6.28
            local x, y, z = N("PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", d.x + math.cos(a) * 5 * d.again, d.y + math.sin(a) * 5 * d.again, d.z, 12, 0)
            if type(x) ~= "number" or (x == 0 and y == 0) or far_from(x, y, d) > 45 then x, y, z = d.x, d.y, d.z end
            table.insert(d.queue, 1, { role = role, x = x, y = y, z = z, tries = 0 })
            on.log("цель '" .. role .. "' не на месте: запрошено снова (" .. d.again .. ")")
            return
        end
    end
    if #d.crew == 0 then return end
    d.turn_of = (d.turn_of or 0) % #d.crew + 1
    local m = d.crew[d.turn_of]
    if m.down or m.fighting or m.running or m.spooked or m.indoors or m.fine or not on.exists(m.ped) then return end
    local x, y, z = on.coords(m.ped)
    if x == nil or math.sqrt((x - px) ^ 2 + (y - py) ^ 2) > 95 then return end -- стены там могут ещё не быть загружены
    local now = (d.clock or 0) * 1000
    if m.why == nil then
        if now < (m.check or 0) then return end
        m.check = now + 700
        local why = stuck(x, y, z, me)
        m.bad, m.good = if why then (m.bad or 0) + 1 else 0, if why then 0 else (m.good or 0) + 1
        if m.good >= 3 then m.fine = true end
        if m.bad >= 2 then m.why, m.look, m.spin = why, 0, math.random() * 6.28 end
        return
    end
    local nx, ny, nz = better(d, me, m)
    if nx == nil then
        if m.look < 70 then d.turn_of -= 1 return end
        nx, ny, nz = N("PATH::_FIND_CLOSEST_NAVMESH_POINT", "v3,f32,i32->v3", d.x, d.y, d.z, 30, 0)
        if type(nx) ~= "number" or (nx == 0 and ny == 0) then m.fine = true return end
    end
    on.log(string.format("%s был в плохом месте (%s): перемещён на %.0f м", m.role, m.why, math.sqrt((x - nx) ^ 2 + (y - ny) ^ 2)))
    m.why, m.bad, m.good, m.moved = nil, 0, 0, (m.moved or 0) + 1
    if m.moved >= 3 then m.fine = true end
    if m.part ~= nil then on.stop(m) end
    if m.part == "move" or m.part == "sit" then m.part = "guard" end
    m.at, m.z, m.act = { nx, ny }, nz, nil
    N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", m.ped, nx, ny, nz + 1, false, false, false, 0.0)
    if m.part == nil then on.wander(m.ped, { x = nx, y = ny, z = nz, radius = 10 }) end
end
return K
