-- Dirty Work: как зона очищена, твои люди помогают нести. Каждый берёт ближайший мешок за который ещё не взялся кто-то.
local WorldNav = require("world_nav")
local H = {}
local function N(sig, types, ...)
    local ok, a, b, c = pcall(vise.native.call, sig, types, ...)
    if ok then return a, b, c end
    return nil
end
local function there(e) return e ~= nil and N("ENTITY::DOES_ENTITY_EXIST", "h->b", e) == true end
local function where(e) return N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", e, false) end
local function in_car(p) return N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) == true end
local function walk(p, b, fast) N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", p, b.x, b.y, b.z, fast, string.rep("\0", 16), false, 0, -1) end
local busy = {} -- кто несёт: m -> { bag, t, ... }
H.on = nil -- заполняется: back = обратно у тебя, name = что в нём, log, say
local function back(m)
    busy[m] = nil
    m.hauling = nil
    if there(m.partner) and N("ENTITY::IS_ENTITY_DEAD", "h->b", m.partner) ~= true then
        N("TASK::TASK_SET_CROUCH_MOVEMENT", "h,i32,b->", m.partner, 0, false)
        H.on.back(m)
    end
end
function H.stop() for m in pairs(busy) do back(m) end end
-- s: собственная память дела. piles: мешки. people: кто может идти. took(bag, name): он теперь твой.
function H.step(s, dt, me, piles, people, took)
    local px, py = where(me)
    if px == nil then return end
    if in_car(me) then H.stop() return end -- ты уезжаешь: они тоже
    s.haul = (s.haul or 0) + dt
    if s.haul < 2 then return end
    local claimed = {}
    for m, o in pairs(busy) do
        local p, b = m.partner, o.bag
        o.t += dt
        local x, y, z = nil, nil, nil
        if there(p) then x, y, z = where(p) end
        if b.taken or x == nil or m.partner_down or m.partner_free or in_car(p) or WorldNav.dist2d(x, y, px, py) > 115 then
            back(m)
        elseif o.grab ~= nil then
            claimed[b] = true
            o.grab += dt
            if o.grab > 1.5 then
                took(b, m.partner_name)
                H.on.log(m.partner_name .. " упаковал " .. b.key)
                back(m)
            end
        else
            claimed[b] = true
            local far = WorldNav.dist2d(x, y, b.x, b.y)
            if far < 1.7 and math.abs(z - b.z) < 2.2 then
                o.grab = 0
                N("TASK::TASK_TURN_PED_TO_FACE_COORD", "h,v3,i32->", p, b.x, b.y, b.z, 600)
                N("TASK::TASK_SET_CROUCH_MOVEMENT", "h,i32,b->", p, 1, true)
            else
                if far < o.least - 0.6 then o.least, o.stuck = far, 0 else o.stuck += dt end
                if o.stuck > 9 then -- нет пути туда: этот твой
                    b.no_way = b.no_way or {}
                    b.no_way[m] = true
                    H.on.log(m.partner_name .. " не может добраться до мешка, " .. math.floor(far) .. " м")
                    back(m)
                else
                    o.again -= dt
                    if o.again <= 0 then o.again = 4 walk(p, b, if far > 8 then 2.0 else 1.0) end
                end
            end
        end
    end
    for _, m in ipairs(people) do
        if busy[m] == nil then
            local x, y = where(m.partner)
            local best, least = nil, 100
            for _, b in ipairs(piles) do
                -- скрытый им нужно время найти
                if x ~= nil and not b.taken and b.late == nil and not claimed[b] and (not b.hidden or s.haul > 14) and not (b.no_way ~= nil and b.no_way[m]) then
                    local far = WorldNav.dist2d(x, y, b.x, b.y)
                    if far < least and WorldNav.dist2d(px, py, b.x, b.y) > 2.5 then best, least = b, far end
                end
            end
            if best ~= nil then
                claimed[best] = true
                if not s.haul_said then
                    s.haul_said = true
                    H.on.say(m.partner_name, "Помогу тебе загрузить. Бери что можешь.")
                end
                busy[m] = { bag = best, t = 0, least = least + 1, stuck = 0, again = 4 }
                m.hauling = true
                if m.pose ~= nil then m.pose = nil end
                N("PED::REMOVE_PED_FROM_GROUP", "h->", m.partner)
                walk(m.partner, best, if least > 8 then 2.0 else 1.0)
            end
        end
    end
end
return H
