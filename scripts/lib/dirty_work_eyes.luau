--!nonstrict
-- Dirty Work: кто тебя видит и что они с этим делают. Пушки наизготовку, твои или твоих, рядом с людьми, которые их видят:
-- у кого пушка — поднимает её, кричит, может начать стрелять. Кто один и без дела — паникует: руки вверх, бежит, или
-- идёт на тебя голыми руками.
local WorldNav = require("world_nav")
local NpcDirector = require("npc_director")
local Say = require("dirty_work_say")
local E = {}
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function where(h)
    local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, false)
    if type(x) == "number" and not (x == 0 and y == 0) then return x, y, z end
    return nil
end
local function pick(l) return l[math.random(#l)] end
E.on = {} -- заполняется: job() контракт, blends(c), blips, log, crew() твои люди как хэндлы
local FISTS = 0x5595784F
-- Истина, когда у участника m точка перед глазами и ничего не мешает.
function E.sees(m, x, y, z, reach, target)
    local mx, my, mz = where(m.ped)
    if mx == nil then return false, 999 end
    local far = WorldNav.dist3d(x, y, z, mx, my, mz)
    if far > reach then return false, far end
    local fx, fy = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", m.ped, 0, 1, 0)
    if fx == nil then return true, far end
    local flat = math.max(0.1, WorldNav.dist2d(x, y, mx, my))
    if ((x - mx) * (fx - mx) + (y - my) * (fy - my)) / flat < 0.35 then return false, far end
    if target ~= nil and far > 3 and N("ENTITY::HAS_ENTITY_CLEAR_LOS_TO_ENTITY", "h,h,i32->b", m.ped, target, 17) == false then return false, far end
    return true, far
end
local box = buffer.create(16)
function E.weapon(ped)
    if N("WEAPON::GET_CURRENT_PED_WEAPON", "h,buf,i32,b->b", ped, box, 0, true) == true then return buffer.readu32(box, 0) end
    return nil
end
local function armed(ped)
    local g = E.weapon(ped)
    return g ~= nil and g ~= 0 and g ~= FISTS
end
-- Этот смотрит на тебя? Встроенная проверка зрения игры должна сказать это, и простые факты тоже: ты перед ними,
-- ничего между, и ты не на крыше.
function E.eyes(m, player, px, py, pz, reach)
    if N("PED::CAN_PED_SEE_PED_CACHED", "h,h->u32", m.ped, player) ~= 0 then m.saw = 1.2 end -- её ответ то есть, то нет: держится момент
    m.saw = math.max(0, (m.saw or 0) - 0.2)
    if m.saw <= 0 then return false, 999 end
    local _, _, mz = where(m.ped)
    if mz == nil or math.abs(pz - mz) > 4 then return false, 999 end
    return E.sees(m, px, py, pz, reach, player)
end
-- Нервишки --------------------------------------------------------------------------------------------------------
local RAISE = { "Эй! Убери это!", "Э, чего это ты с пушкой?", "Кто ты вообще такой?", "Пушка! У него пушка!", "Отошли! Отошли, зараза!", "Ты заблудился что ли?" }
local PANIC = { "Э, э! Не стреляй!", "О боже. Пожалуйста, у меня семья!", "Эй, спокойно! Забери кошелёк!", "Нет, нет, нет... кто-нибудь, поможете!" }
local BRAVE = { "Ты не того выбрал!", "Ну давай! Давай!", "Я так не закончу!" }
local function gun_up(m, at)
    m.spooked, m.spook_t = at, 0
    N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
    NpcDirector.clear_tasks(m.ped)
    N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", m.ped, m.gun, true, 0, false, false)
    -- стоит на своём, пушка на того, кто это (последнее число: без паттерна стрельбы, так что только целится)
    N("TASK::TASK_GO_TO_ENTITY_WHILE_AIMING_AT_ENTITY", "h,h,h,f32,f32,i32,i32,u32->", m.ped, at, at, 1, 60, 0, 0, 0)
end
local function calm(m)
    m.spooked, m.panic = nil, nil
    NpcDirector.clear_tasks(m.ped)
    N("PED::_SET_PED_FORCE_AIM", "h,b->", m.ped, false)
    N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", m.ped, FISTS, true, 0, false, false)
    if m.part ~= nil then m.act, m.act_t = nil, 0
    else
        local x, y, z = where(m.ped)
        if x ~= nil then NpcDirector.set_ambient_wander(m.ped, { x = x, y = y, z = z, radius = 14 }) end
    end
end
-- Кто без дела. Истина, когда он сорвался, или идёт на тебя.
local function panic_step(d, m, at, step)
    if m.panic == nil then
        m.panic = 0
        m.brave = math.random() < 0.3
        m.beat = if m.brave then 0.5 else 0.7 + math.random() * 1.1
        N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
        NpcDirector.clear_tasks(m.ped)
        N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", m.ped, at, 600)
        if not m.brave then N("TASK::TASK_HANDS_UP", "h,i32,h,i32,i32->", m.ped, math.floor(m.beat * 1000), at, -1, 0) end
        Say.say(d.scared_name or "ОНИ", pick(if m.brave then BRAVE else PANIC))
        E.on.log(m.role .. (if m.brave then " дрется за жизнь" else " паникует"))
    end
    m.panic += step
    return m.panic >= m.beat
end
-- Примерно каждые пятьдесятых секунды. Истина, когда они поняли, и это начинается.
function E.provoked(d, player, px, py, pz, step)
    if d.alarm then return true end
    local c = E.on.job()
    local shooting = N("PED::IS_PED_SHOOTING", "h->b", player) == true
    local fits = E.on.blends(c)
    local mine = armed(player)
    d.guns_t = (d.guns_t or 0) - step
    if d.guns_t <= 0 or d.guns == nil then -- твои люди с пушкой в руке
        d.guns_t, d.guns = 0.6, {}
        for _, p in ipairs(E.on.crew()) do if armed(p) and N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", p, false, false, false) ~= true then table.insert(d.guns, p) end end
    end
    d.scared_name = c.who
    local private = c.scene == "hide" or c.scene == "home" or c.scene == "office" or c.kind == "boat"
    local top = 0
    d.shout = math.max(0, (d.shout or 0) - step)
    for _, m in ipairs(d.crew) do
        if not m.down and (d.stab == nil or d.stab.m ~= m) then
            if N("PED::IS_PED_IN_COMBAT", "h,h->b", m.ped, player) == true then E.on.log(m.role .. " пошёл на тебя") return true end -- решение за игройd
            local x, y, z = where(m.ped)
            if x ~= nil and shooting and WorldNav.dist3d(px, py, pz, x, y, z) < 70 then return true end
            if m.role ~= "mark" then
                local lead = m.role == "target"
                local seen, far = E.eyes(m, player, px, py, pz, if mine then (if fits then 12 else 26) elseif fits then 4 else 14)
                if seen and not (mine or (private and not lead)) then seen = false end
                local at, gun = player, seen and mine
                if x ~= nil and mine and not gun and WorldNav.dist3d(px, py, pz, x, y, z) < 4 then seen, gun, far = true, true, 4 end -- прямо позадиhim with a gun: he hears that
                if not gun then
                    for _, p in ipairs(d.guns) do
                        local qx, qy, qz = where(p)
                        if qx ~= nil then
                            local s, f = E.sees(m, qx, qy, qz, 24, p)
                            if s then seen, gun, far, at = true, true, f, p break end
                        end
                    end
                end
                if m.panic ~= nil then
                    if panic_step(d, m, m.scare or player, step) then return true end
                elseif seen then
                    -- примерно 2 секунды вблизи, 5 издалека; подходящая одежда даёт гораздо больше
                    local long = (if fits and not gun then 12 else (if gun then 1.4 else 1.8) + far * 0.13) / (if c.twist == "jumpy" then 2 else 1)
                    m.notice = math.min(1, (m.notice or 0) + step / long)
                else
                    m.notice = math.max(0, (m.notice or 0) - step / (if m.spooked then 4 else 1.5))
                end
                if gun and m.notice > 0.4 and m.panic == nil and m.spooked == nil then
                    if m.gun ~= nil then
                        gun_up(m, at)
                        if d.shout <= 0 then
                            d.shout = 3.5
                            Say.say(if lead then c.who else "ОНИ", pick(RAISE))
                        end
                        E.on.log(m.role .. " поднимает пушку, в " .. math.floor(far) .. " м")
                    elseif lead then
                        m.scare = at
                        panic_step(d, m, at, 0)
                    end
                end
                if m.spooked ~= nil then
                    m.spook_t += step
                    if m.spook_t > 1 and not m.checked then
                        m.checked = true
                        local aims = N("PED::_IS_PED_AIMING", "h->b", m.ped)
                        E.on.log("прицеливание: " .. tostring(aims))
                        if aims ~= true then N("PED::_SET_PED_FORCE_AIM", "h,b->", m.ped, true) end
                    end
                    -- чем дольше длится, тем вероятнее что палец сорвётся
                    if m.spook_t > 1.2 and gun and math.random() < step * (0.12 + (c.threat or 1) * 0.05) then
                        E.on.log(m.role .. " стреляет первым")
                        return true
                    end
                    if m.notice < 0.08 then calm(m) end
                end
                if m.notice > 0.15 and m.blip == nil then
                    m.blip = E.on.blips:add_entity_blip(m.ped, { color = WorldNav.COLORS.RED, scale = 0.7 })
                    m.eye = m.blip
                    if m.spooked == nil and m.panic == nil then N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, false) end
                    if m.notice < 0.5 and m.show == nil and m.turned == nil then
                        m.turned = true
                        E.on.log(m.role .. " смотрит на тебя")
                    end
                elseif m.notice <= 0 and m.eye ~= nil then
                    if m.blip == m.eye then
                        E.on.blips:remove_blip(m.blip)
                        m.blip = nil
                    end
                    m.eye = nil
                    N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
                end
                top = math.max(top, m.notice)
                if m.notice >= 1 and m.panic == nil and not (lead and m.gun == nil and not gun) then
                    E.on.log(string.format("%s тебя увидел, в %d м", m.role, math.floor(far)))
                    return true
                end
            end
            if d.bodies then
                for _, b in ipairs(d.crew) do
                    if b.down and not b.gone and b.x ~= nil and E.sees(m, b.x, b.y, b.z, 14, b.ped) then
                        E.on.log(m.role .. " нашёл тело")
                        return true
                    end
                end
            end
        end
    end
    d.notice = top
    d.peak = math.max(d.peak, top)
    return false
end
return E
