--!nonstrict
-- Dirty Work: люди за найм. Они не семья: каждый стреляет по-своему и может после дела поговорить с полицией о
-- тебе. Когда дело сделано — можно отпустить его, или убедиться, что он ни слова не скажет.
local NpcDirector = require("npc_director")
local WorldNav = require("world_nav")
local H = {}
local UNARMED = 0x5595784F
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function there(h) return h ~= nil and vise.native.handle_valid(h) == true and N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function dead(h) return N("PED::IS_PED_DEAD_OR_DYING", "h,b->b", h, true) == true or N("ENTITY::IS_ENTITY_DEAD", "h->b", h) == true end
local function where(h)
    local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, false)
    if type(x) == "number" then return x, y, z end
    return nil
end
local function riding(h) return N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", h, false, false, false) == true end

-- Доносчики: кто сдал тебя, уходит в засаду. Спустя день слух расходится, и можно идти за ним. Если он
-- ускользнёт — на следующий день объявится в другом месте. Хранится между сессиями.
H.snitches = {}
H.day = 1
local function keep()
    local out = {}
    for _, s in ipairs(H.snitches) do
        table.insert(out, table.concat({ s.name, s.model, s.aim, s.due, s.level, if s.woman then 1 else 0 }, ";"))
    end
    vise.storage.set("snitches", table.concat(out, "|"))
end
function H.load()
    H.snitches = {}
    local raw = vise.storage.get("snitches")
    if type(raw) ~= "string" then return end
    for name, model, aim, due, level, woman in string.gmatch(raw, "([^;|]+);([^;|]+);(%d+);(%d+);(%d+);(%d)") do
        table.insert(H.snitches, { name = name, model = model, aim = tonumber(aim), due = tonumber(due), level = tonumber(level), woman = woman == "1" })
    end
end
function H.find(name)
    for i, s in ipairs(H.snitches) do
        if s.name == name then return s, i end
    end
    return nil
end
function H.remember(c)
    if c.name == nil or H.find(c.name) ~= nil then return end
    if c.model == nil then c.model = if c.woman then "ie_cflee_f_00" else "ie_armcr_m_00" end
    c.aim = c.aim or 50
    H.lost(c.name) -- not working for you anymore
    table.insert(H.snitches, { name = c.name, model = c.model, aim = c.aim, woman = c.woman, due = H.day + 1, level = 1 })
    while #H.snitches > 5 do table.remove(H.snitches, 1) end
    keep()
end
function H.found(s) return H.day >= s.due end
-- Дело о поиске одного из них, то же самое пока не сделано. make() даёт обычное устранение где-то рядом.
function H.hunt(s, make)
    if not H.found(s) then return nil end
    if s.job ~= nil then return s.job end
    local c = make()
    if c == nil then return nil end
    local he, him = if s.woman then "Она" else "Он", if s.woman then "её" else "его"
    c.snitch, c.who, c.role, c.title = s, s.name, "ДОНОСЧИК", "ОМСТА"  -- "ОМСТА" = отыгрались
    c.model, c.threat, c.twist, c.goal, c.duo = s.model, math.min(5, 1 + s.level), nil, nil, false
    -- в основном один; иногда друг или двое; банда лишь изредка, тем вероятнее чем чаще он ускользал
    local luck, more = math.random(), math.min(0.3, (s.level - 1) * 0.1)
    if luck < 0.55 - more then
        c.guards = 0
    elseif luck < 0.8 - more then
        c.guards = math.random(1, 2)
    else
        c.guards = math.min(6, 2 + s.level)
    end
    if math.random() < 0.4 + more then c.twist = "armed" end
    c.best -= c.extra or 0
    c.targets, c.extra = 1, 0
    c.build = (if s.woman then "Женщина" else "Мужчина") .. ". Знаешь это лицо"
    c.look = { s.model, "", "", "Осматривается через " .. string.lower(if s.woman then "её" else "его") .. " плечо", nil }
    c.why = (if s.level == 1 then he .. " взял твои деньги, потом сдал твоё имя полиции. "
        else he .. " ускользнул(а) от тебя " .. (if s.level == 2 then "раз" else (s.level - 1) .. " раза(раз)") .. ". ")
        .. (if c.guards == 0 then "Прячется один(а). Не дай(ь) " .. him .. " сбежать."
            elseif c.guards < 3 then "Есть " .. (if c.guards == 1 then "друг" else "два друга") .. ", стерегут дверь."
            else "Платит " .. c.gang.name .. " за защиту.")
    c.scene, c.at = if c.guards >= 3 then "hide" else "out", "Прячется"
    s.job = c
    return c
end
function H.company(c) return if c.guards == 0 then "один(а)" elseif c.guards == 1 then "с одним другом" elseif c.guards < 3 then "с двумя друзьями" else "с " .. c.guards .. " бандитами-охранниками" end
function H.settled(s)
    local _, i = H.find(s.name)
    if i ~= nil then table.remove(H.snitches, i) end
    keep()
end
function H.escaped(s)
    s.level = math.min(9, s.level + 1)
    s.due, s.job = H.day + 1, nil
    keep()
end

-- Кто доступен прямо сейчас, один мужчина и одна женщина, пока их не использовали.
H.waiting = {}
H.buried = {} -- имена мёртвых: никто новый не назовётся так, пока ты играешь
-- Персонажи сюжета: ум, воля, сила, прицел. Они бы никогда не сдали.
H.friends = { JASON = { 78, 90, 86, 74 }, LUCIA = { 88, 94, 68, 76 }, CAL = { 54, 74, 76, 61 }, BRIAN = { 88, 91, 86, 90 }, ANDY = { 64, 55, 61, 57 } }
function H.away(_) return nil end -- заполняется: почему друг не может прийти, в нескольких словах
-- Чему научились, работая с тобой, и сколько дел это стоило. Друзья по имени; наёмные носят своё.
H.grown = {} -- имя = { ум, воля, сила, прицел, дела }
H.out = {} -- имя = день, когда они встанут на ноги
local KEYS = { "smart", "will", "strong", "aim" }
function H.save_crew()
    local a, b, c = {}, {}, {}
    for name, g in pairs(H.grown) do table.insert(a, name .. ";" .. table.concat(g, ";")) end
    for name, d in pairs(H.out) do table.insert(b, name .. ";" .. d) end
    for slot, p in pairs(H.waiting) do
        table.insert(c, table.concat({ slot, p.name, p.model, p.aim, p.risk, p.smart, p.will, p.strong, p.jobs or 0, if p.woman then 1 else 0 }, ";"))
    end
    vise.storage.set("grown", table.concat(a, "|"))
    vise.storage.set("hurt", table.concat(b, "|"))
    vise.storage.set("roster", table.concat(c, "|"))
end
function H.load_crew()
    local a, b, c = vise.storage.get("grown"), vise.storage.get("hurt"), vise.storage.get("roster")
    H.grown, H.out, H.waiting = {}, {}, {}
    if type(a) == "string" then
        for name, q, w, t, i, j in string.gmatch(a, "([^;|]+);(%d+);(%d+);(%d+);(%d+);(%d+)") do
            H.grown[name] = { tonumber(q), tonumber(w), tonumber(t), tonumber(i), tonumber(j) }
        end
    end
    if type(b) == "string" then for name, d in string.gmatch(b, "([^;|]+);(%d+)") do H.out[name] = tonumber(d) end end
    if type(c) == "string" then
        for slot, name, model, aim, risk, smart, will, strong, jobs, woman in string.gmatch(c, "([^;|]+);([^;|]+);([^;|]+);(%d+);(%d+);(%d+);(%d+);(%d+);(%d+);(%d)") do
            H.waiting[slot] = { name = name, model = model, aim = tonumber(aim), risk = tonumber(risk), smart = tonumber(smart), will = tonumber(will), strong = tonumber(strong),
                jobs = tonumber(jobs), woman = woman == "1" }
        end
    end
end
-- Days until a friend who went down is back, or nil.
function H.recovering(name)
    local d = H.out[name]
    if d == nil then return nil end
    if H.day >= d then
        H.out[name] = nil
        H.save_crew()
        return nil
    end
    return d - H.day
end
-- Кто-то умер. Друг выкарабкается и отсутствует несколько дней; любой другой уходит навсегда, и на следующий раз там
-- новое лицо под другим именем. Возвращает дни, или nil.
function H.lost(name)
    if H.friends[name] ~= nil then
        if H.out[name] == nil then H.out[name] = H.day + math.random(2, 3) end
        H.save_crew()
        return H.out[name] - H.day
    end
    for slot, p in pairs(H.waiting) do if p.name == name then H.waiting[slot], H.buried[name] = nil, true end end
    H.save_crew()
    return nil
end
-- Чему их научило дело. work: от 0 до 4, сколько делали. fought: были в перестрелке. Возвращает «прицел +2, ум +1».
function H.learn(name, work, fought, died)
    local points = if died then (if work >= 2 then math.random(0, 2) else math.random(0, 1)) else math.random(math.max(0, work - 1), work)
    local who, g = nil, nil
    for _, p in pairs(H.waiting) do if p.name == name then who = p end end
    if H.friends[name] ~= nil then
        g = H.grown[name] or { 0, 0, 0, 0, 0 }
        H.grown[name] = g
    elseif who == nil then
        return ""
    end
    if not died then if g ~= nil then g[5] += 1 else who.jobs = (who.jobs or 0) + 1 end end
    local got = {}
    for _ = 1, points do
        local k = if fought then ({ 4, 4, 3, 2 })[math.random(4)] else ({ 1, 1, 2, 3 })[math.random(4)]
        local now = if g ~= nil then H.friends[name][k] + g[k] else who[KEYS[k]]
        if now < 99 and (now < 85 or math.random() < 0.5) then -- последний процент дольше всего
            if g ~= nil then g[k] += 1 else who[KEYS[k]] += 1 end
            got[k] = (got[k] or 0) + 1
        end
    end
    if who ~= nil and not died and work >= 2 and who.risk > 3 and math.random() < 0.6 then who.risk = math.max(3, who.risk - math.random(1, 3)) got[5] = true end -- они начинают тебе верить
    local out = {}
    for k = 1, 4 do if got[k] then table.insert(out, ({ "ум", "воля", "сила", "прицел" })[k] .. " +" .. got[k]) end end
    if got[5] then table.insert(out, "меньше склонен доносить") end
    H.save_crew()
    return table.concat(out, ", ")
end
function H.offer(who)
    local c = H.waiting[who[1]]
    if c == nil then
        -- каждый в чём-то хорош: одна сильная сторона, одна слабая, остальные посередине
        local v = { math.random(35, 70), math.random(35, 70), math.random(35, 70), math.random(38, 70) }
        local up = math.random(4)
        local down = (up + math.random(0, 2)) % 4 + 1
        v[up], v[down] = math.random(78, 97), math.random(12, 36)
        local smart, will, strong, aim = v[1], v[2], v[3], v[4]
        -- хорошие стрелки часто те, кто уже имел дело; слабые волей сдаются первыми
        local risk = math.clamp(math.floor(math.random(10, 60) + (aim - 60) * 0.25 - (will - 50) * 0.6 + 0.5), 3, 95)
        local name = who[3][math.random(#who[3])]
        for _ = 1, 30 do
            local taken = H.find(string.upper(name)) ~= nil -- тот не вернётся на работу к тебе
            for _, o in pairs(H.waiting) do taken = taken or o.name == string.upper(name) end
            taken = taken or H.buried[string.upper(name)] == true
            if not taken then break end
            name = who[3][math.random(#who[3])]
        end
        local model = who[2][math.random(#who[2])]
        -- пол берём из модели педа (у женских в имени есть _f_), а не из строки ключа
        c = { name = string.upper(name), woman = string.find(model, "_f_") ~= nil, model = model, aim = aim, risk = risk,
            smart = smart, will = will, strong = strong }
        H.waiting[who[1]] = c
        H.save_crew()
    end
    return c
end
function H.word(risk) return if risk >= 60 then "ВЫСОКИЙ" elseif risk >= 30 then "СРЕДНИЙ" else "НИЗКИЙ" end
-- Что телефон показывает рядом с НАПАРНИК.
-- Всё о ком-то, кого можно позвать: имя, ум, воля, сила, прицел, риск.
function H.person(who)
    if type(who[2]) == "table" then return H.offer(who) end
    local f = H.friends[who[1]] or { 60, 60, 60, 60 }
    local g = H.grown[who[1]] or { 0, 0, 0, 0, 0 }
    return { name = who[1], smart = math.min(99, f[1] + g[1]), will = math.min(99, f[2] + g[2]), strong = math.min(99, f[3] + g[3]), aim = math.min(99, f[4] + g[4]), risk = 0, friend = true, jobs = g[5] }
end
function H.label(who)
    if type(who[2]) ~= "table" then
        local away = H.away(who[1])
        return if away ~= nil then who[1] .. "  " .. away else who[1]
    end
    local c = H.offer(who)
    return c.name .. "  ДОНОСЧИК " .. c.risk .. "%"
end
function H.stats(c)
    return string.format("Ум %d, воля %d, сила %d, прицел %d. Риск доносить %d%% (%s).", c.smart or 50, c.will or 50, c.strong or 50, c.aim, c.risk, H.word(c.risk))
        .. (if c.risk >= 60 then " Подумай, что будет после." else "")
end
-- Новый день: кто никогда на тебя не работал — уходит. Кто работал — остаётся в твоём телефоне.
function H.here(_) return false end -- заполняется: они с тобой прямо сейчас
function H.fresh()
    for slot, p in pairs(H.waiting) do if (p.jobs or 0) == 0 and not H.here(p.name) then H.waiting[slot] = nil end end
    H.save_crew()
end
function H.hire(who)
    return H.offer(who)
end

-- После дела --------------------------------------------------------------------------------------------------
local loose = nil -- тот, кто ещё стоит рядом с тобой
local calls = {} -- те, кто ушёл и заговорит
function H.busy() return loose ~= nil end
function H.fell(_, _) end -- заполняется: кто работал на тебя только что умер
function H.aimed() return nil end -- filled in: who you're pointing a gun at
-- Теперь о них заботится кто-то другой (они ранены). Возвращает, кто это.
function H.hand_over()
    local l = loose
    loose = nil
    if l == nil then return nil end
    for _, b in ipairs({ "blip", "to_blip" }) do
        if l[b] ~= nil then pcall(function() l.blips:remove_blip(l[b]) end) end
    end
    return l.c
end
-- Who's still with you after a job: their handle, their name, and whether they're a friend.
function H.with()
    if loose == nil or loose.turned or loose.left or not there(loose.ped) or dead(loose.ped) then return nil end
    return loose.ped, loose.c.name, loose.c.friend == true
end
-- Дело кончено и они живы: они уже не дело, а твои — решай сам.
function H.after(ped, c, notify, blips)
    if loose ~= nil then H.let_go() end
    loose = { ped = ped, c = c, t = 0, wait = 0, notify = notify, blips = blips, late = 6, stay = true }
end
local function ungroup(l)
    if l.free then return end
    l.free = true
    N("PED::REMOVE_PED_FROM_GROUP", "h->", l.ped)
    N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", l.ped, true) -- случайная пуля рядом — не повод на тебя обратиться
end
function H.let_go()
    local l = loose
    if l == nil then return end
    loose = nil
    if l.to_blip ~= nil then pcall(function() l.blips:remove_blip(l.to_blip) end) end
    if l.blip ~= nil then pcall(function() l.blips:remove_blip(l.blip) end) end
    if there(l.ped) then
        ungroup(l)
        if not l.turned then N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", l.ped, false) end
        local b = buffer.create(16)
        buffer.writestring(b, 0, l.ped)
        N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", b)
    end
end
-- Кого ты нанял — там, знает то, что знает.
function H.walks(c, notify)
    if c.friend then return end
    if math.random() * 100 < c.risk then
        table.insert(calls, { c = c, t = 60 + math.random() * 150, notify = notify })
    else
        table.insert(calls, { c = c, t = 90 + math.random() * 60, notify = notify, quiet = true })
    end
end
local function gone(l)
    H.let_go()
    H.walks(l.c, l.notify)
end
-- «Тебе меня высадить?» Иногда да, иногда лучше вызовёт машину, или пойдёт. `places` — куда они
-- могут хотеть. Возвращает, что сказали: "yes", "phone" или "walk".
function H.ride(places, sure)
    local l = loose
    if l == nil or l.plan ~= nil then return nil end
    local px, py = where((N("PLAYER::PLAYER_PED_ID", "->h")))
    local near = {}
    for _, p in ipairs(places) do
        local far = if px ~= nil then WorldNav.dist2d(px, py, p[1], p[2]) else 0
        if (p[5] == "condo" or p[5] == "rough" or p[5] == "hangout") and far > 500 and far < 2600 then table.insert(near, p) end
    end
    local roll = if sure then 0 else math.random()
    if roll < 0.6 and #near > 0 then
        local p = near[math.random(#near)]
        l.plan, l.plan_t = "ride", l.t
        l.to = p
        local z = N("PATH::GET_APPROX_HEIGHT_FOR_POINT", "f32,f32->f32", p[1], p[2])
        l.to_blip = l.blips:add_coord_blip(p[1], p[2], if type(z) == "number" then z else 10,
            { color = WorldNav.COLORS.OBJECTIVE, scale = 1.0, gps_slot = 3, gps_color = WorldNav.COLORS.OBJECTIVE })
        return "yes", p[3]
    elseif roll < 0.87 then
        l.plan, l.plan_t = "phone", l.t
        return "phone"
    end
    l.plan, l.plan_t = "walk", l.t
    return "walk"
end
-- Хочешь их место: они идут пешком.
-- С тобой столько, сколько хочешь: пока не отпустишь, или не спросишь, куда им.
function H.staying() return loose ~= nil and loose.stay == true and loose.plan == nil and not loose.turned end
function H.send_home()
    if loose == nil then return end
    loose.plan, loose.plan_t, loose.stay = "walk", loose.t, nil
end
function H.kick()
    if loose == nil then return end
    if loose.to_blip ~= nil then pcall(function() loose.blips:remove_blip(loose.to_blip) end) end
    loose.to_blip = nil
    loose.plan, loose.plan_t = "walk", loose.t
    loose.notify(loose.c.name, "It's all yours. I'll find my own way back.")
end
function H.planned() return loose ~= nil and loose.plan ~= nil end
function H.dest() return if loose ~= nil and loose.plan == "ride" then loose.to else nil end
H.thanks = function(_) end -- filled in: what they say when you drop them off
local function plan_step(l, me)
    local px, py = where(me)
    local x, y, z = where(l.ped)
    if px == nil or x == nil then return end
    local far = WorldNav.dist3d(x, y, z, px, py, select(3, where(me)))
    local seated = riding(l.ped)
    local slow = (N("ENTITY::GET_ENTITY_SPEED", "h->f32", l.ped) or 0) < 2.5
    if l.plan == "ride" then
        if l.t - l.plan_t > 1200 or far > 250 then gone(l) return end
        if WorldNav.dist2d(px, py, l.to[1], l.to[2]) < 45 and slow and (seated or far < 12) then
            pcall(function() l.blips:remove_blip(l.to_blip) end)
            H.thanks(l.c.name)
            if not l.c.friend then l.c.risk = math.max(0, l.c.risk - 15) end -- ты поступил с ними хорошо
            l.plan, l.plan_t = "bye", l.t
        end
        return
    end
    -- сначала из машины, когда она стоит
    if seated then
        if slow and (l.out == nil or l.t - l.out > 6) then
            l.out = l.t
            ungroup(l)
            N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", l.ped, 0, 0)
        end
        return
    end
    if l.alone == nil then
        l.alone = l.t
        ungroup(l)
        NpcDirector.clear_tasks(l.ped)
        N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", l.ped, UNARMED, true, 0, false, false)
        if l.plan == "phone" then
            NpcDirector.set_scenario(l.ped, 0x1C1FF1BA, { keep_blocking = true, play_enter_anim = true })
        else
            NpcDirector.set_ambient_wander(l.ped, { radius = 10, keep_blocking = true })
        end
    end
    if far > 70 or l.t - l.alone > (if l.plan == "phone" then 60 else 90) then gone(l) end
end
function H.tick(dt)
    for i = #calls, 1, -1 do
        local call = calls[i]
        call.t -= dt
        if call.t <= 0 then
            table.remove(calls, i)
            if call.quiet then
                call.notify(call.c.name .. " ПРОМОЛЧАЛ", "Никто не приходил спрашивать. Ты отмылся от этого.")
            else
                call.notify("ТЕБЯ СЛИЛИ", call.c.name .. " заговорил. У полиции есть твоё имя. Оторвись от них и дай день: кто-нибудь узнает, где " .. (if call.c.woman then "она" else "он") .. " прячется.")
                H.remember(call.c)
                local me = (N("PLAYER::PLAYER_PED_ID", "->h"))
                local stars = if call.c.risk >= 60 then 3 else 2
                if (N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me) or 0) < stars then
                    N("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", me, stars)
                end
            end
        end
    end
    local l = loose
    if l == nil then return end
    l.wait -= dt
    if l.wait > 0 then return end
    l.wait = 0.25
    l.t += 0.25
    if not there(l.ped) then gone(l) return end
    if dead(l.ped) then
        H.fell(l.ped, l.c.name)
        H.let_go()
        if l.c.friend then
            l.notify("Partner Down", l.c.name .. " didn't make it.")
            return
        end
        l.notify("Loose End Tied Up", l.c.name .. " won't be talking to anybody.")
        return
    end
    if l.said == nil then
        if l.t < l.late then return end -- let the payout be read first
        l.said = true
        if l.c.friend then return end
        l.blip = l.blips:add_entity_blip(l.ped, { color = vise.joaat("COLOR_BLUE"), scale = 0.8 })
        l.notify(l.c.name .. ": Snitch Risk " .. l.c.risk .. "% " .. H.word(l.c.risk), (if l.c.risk >= 60
            then "This one will probably talk once they go home. Stop somewhere quiet and deal with it, or take the chance."
            else "Hold " .. string.lower(require("dirty_work_keys").name("AIM")) .. " to send them home, or make sure nobody talks. Up to you."))
        return
    end
    local me = (N("PLAYER::PLAYER_PED_ID", "->h"))
    if l.plan ~= nil and l.turned == nil then
        if H.aimed() == l.ped and N("PED::IS_PED_SHOOTING", "h->b", me) == true then
            ungroup(l)
            l.plan, l.walk, l.marked = nil, l.t, l.t -- so much for that
        else
            plan_step(l, me)
            return
        end
    end
    local x, y, z = where(l.ped)
    local px, py, pz = where(me)
    if x == nil or px == nil then return end
    local far = WorldNav.dist3d(x, y, z, px, py, pz)
    if l.stay then
        if H.aimed() == l.ped and N("PED::IS_PED_SHOOTING", "h->b", me) == true and not riding(me) then
            l.stay, l.t = nil, math.max(l.t, 400) -- so that's how it is
            ungroup(l)
            l.walk, l.marked = l.t, l.t
            return
        end
        l.astray = if far > 420 then (l.astray or 0) + 0.25 else 0
        if l.astray > 60 then gone(l) end
        return
    end
    if l.walk == nil then
        if riding(me) and far < 12 and l.t < 400 then -- rides along until you get out
            if riding(l.ped) then l.rode = true end
            return
        end
        -- sticks around for a bit, unless you've dropped them off or you're pointing a gun at them
        if not l.rode and far < 60 and l.t < (if l.c.friend then 150 else 30) and H.aimed() ~= l.ped then return end
        if riding(l.ped) then
            if l.t < 240 or (N("ENTITY::GET_ENTITY_SPEED", "h->f32", l.ped) or 0) < 2 then
                if l.out == nil or l.t - l.out > 6 then
                    l.out = l.t
                    ungroup(l)
                    N("TASK::TASK_LEAVE_ANY_VEHICLE", "h,i32,i32->", l.ped, 0, 0)
                end
            end
            return
        end
        ungroup(l)
        l.walk = l.t
        NpcDirector.clear_tasks(l.ped)
        N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", l.ped, UNARMED, true, 0, false, false)
        N("TASK::TASK_STAND_STILL", "h,i32->", l.ped, 15000)
        l.health = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", l.ped)
        return
    end
    -- shot at and still up: they fight or they run
    if H.aimed() == l.ped then l.marked = l.t end
    if l.turned == nil and l.marked ~= nil and l.t - l.marked < 1.5 and N("PED::IS_PED_SHOOTING", "h->b", me) == true and far < 40 then
        l.turned = true
        if not l.c.friend and math.random() < 0.5 then
            NpcDirector.set_combat_target(l.ped, me)
        else
            NpcDirector.set_flee_from_player(l.ped)
        end
    end
    if l.turned == nil and l.left == nil and l.t - l.walk > 15 then
        l.left = true
        NpcDirector.set_ambient_wander(l.ped, { radius = 10 })
    end
    if far > 90 or (l.turned == nil and l.t - l.walk > 120) then gone(l) end
end
return H
