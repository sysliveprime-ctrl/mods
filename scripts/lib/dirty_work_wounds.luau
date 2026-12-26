--!nonstrict
-- Dirty Work: напарник которого ранили не просто падает мёртвым. Куда попали, и как часто, решает насколько всё плохо.
-- Пока они ещё живы на земле — можно работать над ними там, или забросить на плечо, уложить в машину
-- и доехать до больницы прежде чем они истекут кровью. Некоторые выживают. Некоторые нет.
local UI = require("ui_kit")
local Keys = require("dirty_work_keys")
local Prompt = Keys.Prompt
local WorldNav = require("world_nav")
local NpcDirector = require("npc_director")
local Talk = require("dirty_work_talk")
local Clinic = require("dirty_work_clinic")
local W = {}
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
local function health(h, n) N("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64->", h, n, "0x0", "0x0") end
local function safe(h, on) N("ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", h, on) end
W.HOSPITALS = { { -2958.1, 4498.4, "Медицентр Адамс-Олсен" }, { -1418, 2873.2, "Медицентр Дональд Уэст" }, { -6876.5, -123.4, "Капри Региональный Медцентр" },
    { -2004.1, -5189.8, "Частная Клиника Хэмилтона" }, { -4872.5, -3423.2, "Медицентр Берчерс" }, { 1036.6, 2105.6, "Медицентр Святого Вита" },
    { -1052.9, 912.1, "Больница Вайс-Сити" }, { -1176.5, 1070.5, "Медицентр Веллбеинг" } }
local PICKUPS = {}
for _, m in ipairs({ "bison", "bison1800", "bison3800", "bison900", "bison4", "bobcatxl", "caracara4x4", "contender", "declasse500", "ganado", "kamacho", "montagnepu",
    "picador", "rebel", "riata", "riataclassic", "sandking_4dr", "sandkingxt", "walton", "yosemite", "yosemite1500" }) do PICKUPS[string.lower(vise.mm3_64(m))] = true end
-- Встроенные клипы игры на двоих: одна половина для того кто помогает, другая для того кто ранен.
local CARRIED = "gameplay@interaction_ped@carry@injured@carried"
local GROUND = "gameplay@interaction_ped@carry@injured@putdown_body@to_ground"
local LIFT = "gameplay@interaction_ped@carry@buck@pickup_body@lt"
local STOW = "gameplay@interaction_ped@veh_storage@car@sedan@stow"
local LOOK = "gameplay@interaction_ped@loot@stand@rh"
local IN_BED = "gameplay@interaction_ped@carry@dead@carried@veh@pickup_modern"
local BUDDY = "gameplay@interaction_ped@revive@buddy"
W.log = function(_) end
W.notify = function(_, _) end
W.blips = nil

-- Куда попало -----------------------------------------------------------------------------------------------------
local PARTS = { { "skel_l_thigh", "бедро", 9 }, { "skel_l_foot", "лодыжку", 5 }, { "skel_r_thigh", "бедро", 9 }, { "skel_r_foot", "лодыжке", 5 }, { "skel_spine0", "живот", 21 },
    { "skel_spine2", "грудь", 27 }, { "skel_l_clavicle", "руку", 9 }, { "skel_neck", "шею", 38 }, { "skel_head", "голову", 50 }, { "skel_r_clavicle", "руку", 9 } }
local function bone(ped, name) return (N("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, vise.joaat(name))) end
-- Скелет пронумерован по конечностям, поэтому последняя конечность, начинающаяся до этого номера, — это то куда попали.
local function part_of(ped, map)
    local b = buffer.create(16)
    if N("PED::GET_PED_LAST_DAMAGE_BONE", "h,buf->b", ped, b) == true then
        local n = buffer.readu32(b, 0)
        if n > 5000 then
            local i = N("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, n)
            n = if type(i) == "number" and i >= 0 then i else -1
        end
        local best = nil
        for _, p in ipairs(map) do
            if n >= p[1] and (best == nil or p[1] > best[1]) then best = p end
        end
        if best ~= nil then return best[2], best[3] end
    end
    local p = PARTS[({ 1, 5, 6, 6, 7, 10 })[math.random(6)]] -- игра не говорит
    return p[2], p[3]
end

-- Приглядываю за кем-то ----------------------------------------------------------------------------------------
local eye = nil
W.tough = {} -- ped = сколько они выдержат
W.scars = {} -- те кто уже лежал
-- Вызывается каждый тик с напарником. Возвращает true когда они валятся, но ещё живы.
function W.watch(ped, dt)
    if eye == nil or eye.ped ~= ped then
        eye = { ped = ped, t = 0, hits = {}, bad = W.scars[ped] or 0, map = {} }
        for _, p in ipairs(PARTS) do
            local i = bone(ped, p[1])
            if type(i) == "number" and i >= 0 then table.insert(eye.map, { i, p[2], p[3] }) end
        end
        N("PED::SET_PED_CAN_BE_INCAPACITATED", "h,b->", ped, true) -- валятся раньше чем умирают
        N("PED::SET_PED_DIES_WHEN_INJURED", "h,b->", ped, false)
        N("PED::_SET_PED_BLEEDOUT_TIME", "h,f32->", ped, 600)
        local most = N("ENTITY::GET_ENTITY_MAX_HEALTH", "h->i32", ped)
        local want = W.tough[ped] or 260
        if type(most) == "number" and most > 0 and most < want then
            N("ENTITY::SET_ENTITY_MAX_HEALTH", "h,i32->", ped, want)
            health(ped, want)
        end
    end
    eye.t -= dt
    if eye.t > 0 then return false end
    eye.t = 0.1
    local now = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", ped)
    if type(now) ~= "number" then return false end
    local dying = N("PED::_IS_PED_DYING", "h->b", ped) == true or N("PED::IS_PED_INCAPACITATED", "h->b", ped) == true
    if eye.last ~= nil and now < eye.last - 5 and not eye.dying then
        local name, weight = part_of(ped, eye.map)
        eye.hits[name] = (eye.hits[name] or 0) + 1
        eye.bad += weight * math.clamp((eye.last - now) / 40, 0.6, 1.5) -- большая дыра считается больше
    end
    eye.last = now
    if dying and not dead(ped) then
        eye.dying = (eye.dying or 0) + 0.1
        return eye.dying > 0.35
    end
    eye.dying = nil
    return false
end

-- Валицца --------------------------------------------------------------------------------------------------------------
local man = nil -- тот кто ранен
function W.busy() return man ~= nil end
local ROUGH = { goto_help = "help", tend = "help", pull = "help", goto_lift = "carried", lifting = "carried", putting = "carried", stowing = "carried" }
function W.state() return if man ~= nil then ROUGH[man.step] or man.step else nil end
function W.man() return man end
local function places(hits)
    local out = {}
    for name, n in pairs(hits) do table.insert(out, if n > 2 then name .. " (" .. n .. " раза)" elseif n == 2 then name .. " (дважды)" else name) end
    table.sort(out)
    return if #out == 0 then "плохо" elseif #out == 1 then "в " .. out[1] else "в " .. table.concat(out, ", ", 1, #out - 1) .. " и " .. out[#out]
end
local function odds(m) return if m.chance >= 75 then "Должен вытянуть" elseif m.chance >= 45 then "Может и не вытянуть" elseif m.chance >= 20 then "Плохо" else "Еле держится" end
-- c: имя, слова он/его; back(ped) вызывается когда они снова на ногах.
function W.down(ped, c, back)
    local seen = if eye ~= nil and eye.ped == ped then eye else { hits = {}, bad = 40 }
    eye = nil
    man = { ped = ped, name = c.name, c = c, back = back, step = "down", t = 0, wait = 0, hits = seen.hits,
        chance = math.clamp(math.floor(98 - seen.bad * 0.62 + math.random(-12, 12) + 0.5), 4, 96) }
    man.left = 75 + man.chance * 1.3 -- сколько им осталось
    safe(ped, true) -- отсюда решают твоя помощь и часы, не случайная пуля
    man.blip = W.blips:add_entity_blip(ped, { color = vise.joaat("COLOR_BLUE"), scale = 1.1 })
    N("PED::REMOVE_PED_FROM_GROUP", "h->", ped)
    for _, d in ipairs({ CARRIED, IN_BED, BUDDY, GROUND, LIFT, STOW, LOOK }) do pcall(vise.anim.request_dict, d) end
    W.log(string.format("%s валится, попал %s, шанс %d%%", c.name, places(man.hits), man.chance))
    W.notify(c.name .. " Валяется", "Попал " .. places(man.hits) .. ". Ещё жив. " .. odds(man) .. ": " .. man.chance .. "%.")
    Talk.peds[c.name] = ped
    Talk.line("down", c.name)
end
local prompt, on_what, hint = nil, nil, nil
local function clear_prompts()
    if prompt ~= nil then Prompt.remove(prompt) end
    if hint ~= nil then hint:remove() end
    prompt, on_what, hint = nil, nil, nil
end
local function ask(what, entity, text, second)
    if on_what ~= what then
        clear_prompts()
        on_what = what
        prompt = Prompt.on(entity, text, 0, 0, 0.3)
        if second ~= nil then hint = Keys.label(entity, second, { height = 0.6 }) end
    end
    return (prompt ~= nil and Prompt.pressed(prompt)) or vise.input.just_pressed("E") or vise.input.pad_just_pressed("X")
end
local function second_key() return vise.input.just_pressed("G") or vise.input.pad_just_pressed("Y") end
local function release()
    local m = man
    man = nil
    clear_prompts()
    if m == nil then return end
    for _, b in ipairs({ "blip", "goal" }) do
        if m[b] ~= nil then pcall(function() W.blips:remove_blip(m[b]) end) end
    end
    return m
end
W.fell = function(_, _) end -- заполняется: они мертвы, и что было при них всё ещё там
local function let_go_of(ped)
    if there(ped) then
        local b = buffer.create(16)
        buffer.writestring(b, 0, ped)
        N("ENTITY::SET_ENTITY_AS_NO_LONGER_NEEDED", "buf->", b)
    end
end
-- Мёртвые остаются где упали: их отдают игре только когда ты давно ушёл.
W.bodies = {}
function W.keep(ped)
    if not there(ped) then return end
    for _, b in ipairs(W.bodies) do if b.ped == ped then return end end
    N("ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", ped, true, true)
    table.insert(W.bodies, { ped = ped, t = 0 })
    if #W.bodies > 4 then let_go_of(table.remove(W.bodies, 1).ped) end
end
local body_wait = 0
local function bodies_step(dt, me)
    body_wait -= dt
    if body_wait > 0 then return end
    body_wait = 2
    local px, py = where(me)
    for i = #W.bodies, 1, -1 do
        local b = W.bodies[i]
        b.t += 2
        local x, y = nil, nil
        if there(b.ped) then
            x, y = where(b.ped)
            if not dead(b.ped) then health(b.ped, 0) end
        end
        if x == nil then
            table.remove(W.bodies, i)
        elseif px ~= nil and (WorldNav.dist2d(px, py, x, y) > 220 or b.t > 1800) then
            let_go_of(b.ped)
            table.remove(W.bodies, i)
        end
    end
end
local function lost(why, mercy)
    local m = release()
    if m == nil then return end
    if there(m.ped) then
        safe(m.ped, false)
        if m.held then
            N("ENTITY::DETACH_ENTITY", "h,b,b->", m.ped, true, true)
            N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", m.ped, true, true)
            N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", m.ped, false)
        end
        N("PED::SET_PED_CAN_BE_INCAPACITATED", "h,b->", m.ped, false) -- на этот раз навсегда
        N("PED::SET_PED_DIES_WHEN_INJURED", "h,b->", m.ped, true)
        if not dead(m.ped) then health(m.ped, 0) end
        W.keep(m.ped)
        W.fell(m.ped, m.name)
    end
    W.log(m.name .. " умер: " .. why)
    if mercy then W.notify("Это КОНЧЕНО", m.name .. " больше не страдает. Обыщи тело прежде чем полиция.")
    else W.notify("НАПАРНИК ВАЛИТСЯ", m.name .. " не выжил. Обыщи тело прежде чем полиция.") end
end
W.lost = lost
local function wake(ped, share)
    N("PED::_REVIVE_DYING_PED", "h->", ped)
    N("PED::REVIVE_INJURED_PED", "h->", ped)
    N("PED::_RESET_PED_INJURY_STATE", "h->", ped)
    safe(ped, true)
    local most = N("ENTITY::GET_ENTITY_MAX_HEALTH", "h->i32", ped)
    health(ped, math.floor(math.max(150, (if type(most) == "number" and most > 0 then most else 200) * share)))
    N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
end
-- Что ты собирался класть их, стоя где ты: машина, место (или "кровать"), и как это называть.
function W.vehicle(me, near)
    local x, y, z = where(me)
    if x == nil then return nil end
    local best, least = nil, 6
    for _, v in ipairs(near(x, y, z, 6, 2, 12)) do
        local vx, vy, vz = where(v)
        if vx ~= nil and not dead(v) then
            local far = WorldNav.dist3d(x, y, z, vx, vy, vz)
            if far < least then best, least = v, far end
        end
    end
    if best == nil then return nil end
    local model = N("ENTITY::GET_ENTITY_MODEL", "h->u64", best)
    local lo, hi = buffer.create(16), buffer.create(16)
    N("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, lo, hi)
    local tail, nose = buffer.readf32(lo, 4), buffer.readf32(hi, 4)
    local vx, vy = where(best)
    local h = N("ENTITY::GET_ENTITY_HEADING", "h->f32", best) or 0
    local ahead = -(x - vx) * math.sin(h) + (y - vy) * math.cos(h) -- насколько вдоль машины ты стоишь
    local aside = math.abs((x - vx) * math.cos(h) + (y - vy) * math.sin(h))
    if aside > math.max(1, buffer.readf32(hi, 0)) + 1.6 or ahead < tail - 1.6 or ahead > nose + 1 then return nil end
    local function free(seat) return not there(N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", best, seat)) end
    if ahead < tail * 0.3 then
        if PICKUPS[string.lower(tostring(model))] then return best, "bed", "КУЗОВ МАШИНЫ", tail end
        local seats = N("VEHICLE::GET_VEHICLE_MODEL_NUMBER_OF_SEATS", "u64->i32", model)
        if (type(seats) ~= "number" or seats > 2) and (free(2) or free(1)) then return best, if free(2) then 2 else 1, "ЗАДНЕЕ МЕСТО", tail end
    end
    if free(0) then return best, 0, "ПЕРЕДНЕЕ МЕСТО", tail end
    return nil
end
-- Двое двигаются как одно ------------------------------------------------------------------------------------------
local TURN = math.pi
local function play(ped, dict, clip, o)
    o.auto_request = true
    o.rate = o.rate or 1
    pcall(vise.anim.play, ped, dict, clip, o)
end
local function facing(h) return N("ENTITY::GET_ENTITY_HEADING", "h->f32", h) or 0 end
local function ease(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function bend(a, b, t) return a + ((b - a + TURN) % (2 * TURN) - TURN) * t end -- короткий путь
local function hold_still(ped, on)
    N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", ped, not on, not on)
    N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ped, on)
end
local function place(ped, x, y, z, a)
    N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ped, x, y, z, false, false, false, 0.0)
    N("ENTITY::SET_ENTITY_HEADING", "h,f32->", ped, a)
end
local function spot(ped, name)
    local i = bone(ped, name)
    if type(i) ~= "number" or i < 0 then return where(ped) end
    local x, y, z = N("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
    if type(x) == "number" then return x, y, z end
    return where(ped)
end
-- Относительно тебя: вправо, вперёд, вверх, и куда они смотрят по сравнению с тобой.
local function beside(me, right, ahead, up, turn)
    local x, y, z = where(me)
    local a = facing(me)
    return x + right * math.cos(a) - ahead * math.sin(a), y + right * math.sin(a) + ahead * math.cos(a), z + up, a + turn
end
local SHOULDER = { -0.2, 0.02, 0.55, -math.pi / 2 } -- через левое плечо, голова за тобой, твоя левая рука вокруг их ног
local function shoulder(ped, me, right, ahead, up, turn)
    N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", ped, me, 0, right, ahead, up, 0, 0, turn, false, false, false, false, 2)
end
-- То же, но ровное: оно не гнётся вместе с тобой. Для всего между землёй и плечом. (Двигать их
-- там покадрово вместо этого перезапускало бы их анимацию каждый раз.)
local function steady(ped, me, right, ahead, up, turn)
    N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", ped, me, -1, right, ahead, up, 0, 0, turn, false, false, false, false, 2)
end
-- Где точка от тебя: вправо, вперёд, вверх.
local function from_you(me, x, y, z)
    local px, py, pz = where(me)
    local a = facing(me)
    return (x - px) * math.cos(a) + (y - py) * math.sin(a), -(x - px) * math.sin(a) + (y - py) * math.cos(a), z - pz
end
local function drop_hold(ped)
    N("ENTITY::DETACH_ENTITY", "h,b,b->", ped, true, true)
end
-- Сначала шагает к их правой стороне, потом `next` начинается.
local function step_up(m, me, step, gap)
    clear_prompts()
    local x, y = spot(m.ped, "skel_pelvis")
    local px, py, pz = where(me)
    local dx, dy = px - x, py - y
    local long = math.sqrt(dx * dx + dy * dy)
    if long < 0.15 then dx, dy, long = -math.sin(facing(me)) * -1, math.cos(facing(me)) * -1, 1 end
    m.gx, m.gy, m.gap = x + dx / long * gap, y + dy / long * gap, gap
    m.step, m.t = step, 0
    N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", me, 0x5595784F, true, 0, false, false)
    N("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.ped, me, true)
    NpcDirector.clear_tasks(me, false)
    if WorldNav.dist2d(px, py, m.gx, m.gy) > 0.3 then
        N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", me, m.gx, m.gy, pz, 1.0, string.rep("\0", 16), false, 0, -1)
    else
        N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", me, m.ped, 600)
    end
end
-- Истина когда ты стоишь где надо, смотришь на них.
local function arrived(m, me)
    local px, py = where(me)
    local off = WorldNav.dist2d(px, py, m.gx, m.gy)
    if (off > 0.3 and m.t < 1.8) or m.t < 0.45 then return false end
    if not m.faced then
        m.faced = m.t
        N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", me, m.ped, 500)
    end
    if m.t - m.faced < 0.45 then return false end
    m.faced = nil
    local x, y = spot(m.ped, "skel_pelvis")
    N("ENTITY::SET_ENTITY_HEADING", "h,f32->", me, math.atan2(y - py, x - px) - math.pi / 2)
    return true
end
function W.lift(me)
    if man == nil or man.step ~= "down" then return end
    step_up(man, me, "goto_lift", 0.5)
    Talk.line("lift", man.name, true)
end
-- Их половина переноски: начинается снова пока не пойдёт по-настоящему (кто только что пришёл в себя иногда сбрасывает это).
local function limp(m, dt)
    m.limp = (m.limp or 0) - dt
    if m.limp > 0 then return end
    m.limp = 0.2
    local ok, on = pcall(vise.anim.is_playing, m.ped, CARRIED, "carriedbyhuman_exp_ped2")
    if ok and on == true then m.hangs = true return end
    m.tried = (m.tried or 0) + 1
    if not m.hangs then NpcDirector.clear_tasks(m.ped, true) end -- иначе они бы встали раньше
    play(m.ped, CARRIED, "carriedbyhuman_exp_ped2", { loop = true, blend_in = if m.hangs then 0.1 else 0, blend_out = 0.25 })
    if m.tried == 3 then W.log(m.name .. " не обмяк: попробовал снова") end
end
local function lift_begin(m, me)
    m.limp, m.tried, m.hangs = 0, 0, false
    pcall(vise.anim.request_dict, CARRIED)
    m.step, m.t, m.up_now = "lifting", 0, false
    NpcDirector.clear_tasks(me, false)
    play(me, LIFT, "pickup_ped1", { rate = 1.1, blend_in = 0.25, blend_out = 0.25 })
end
local function lift_step(m, me, dt)
    if m.t < 0.75 then return end
    if not m.up_now then
        -- с земли: от того как они лежат к тому как они висят
        m.up_now = true
        local x, y, z = spot(m.ped, "skel_pelvis")
        local hx, hy = spot(m.ped, "skel_head")
        local right, ahead, up = from_you(me, x, y, z)
        m.from = { right, ahead, up, math.atan2(hy - y, hx - x) - facing(me) }
        wake(m.ped, 0.8)
        NpcDirector.clear_tasks(m.ped, true)
        N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", m.ped, false, false)
        steady(m.ped, me, m.from[1], m.from[2], m.from[3], m.from[4])
        m.held = true
    end
    limp(m, dt)
    local k = ease((m.t - 0.75) / 1.05)
    if k < 1 then
        local out = math.sin(k * TURN) * 0.18 -- качается впереди тебя, не через тебя
        steady(m.ped, me, m.from[1] + (SHOULDER[1] - m.from[1]) * k, m.from[2] + (SHOULDER[2] - m.from[2]) * k + out, m.from[3] + (SHOULDER[3] - m.from[3]) * k, bend(m.from[4], SHOULDER[4], k))
    elseif not m.on then
        m.on = true
        shoulder(m.ped, me, SHOULDER[1], SHOULDER[2], SHOULDER[3], SHOULDER[4])
    end
    if m.t > 3.1 then
        m.on = nil
        m.step, m.t, m.arm = "carried", 0, 0.3
        m.freed, m.stuck, m.sx = 0, 0, nil
        -- твои ноги снова твои: ничего не осталось от подъёма их
        pcall(vise.anim.stop, me, LIFT, "pickup_ped1", 0.2)
        NpcDirector.clear_tasks(me, false)
        N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", me, false)
        W.log("несу " .. m.name)
    end
end
-- Ты пробуешь идти?
local function pushing()
    for _, k in ipairs({ "W", "A", "S", "D" }) do if vise.input.is_down(k) == true then return true end end
    if vise.input.pad_axis == nil then return false end
    for _, a in ipairs({ "LX", "LY" }) do
        local ok, v = pcall(vise.input.pad_axis, a)
        if ok and type(v) == "number" and math.abs(v) > 0.4 then return true end
    end
    return false
end
-- Кто висит на твоём плече никогда не мешает тебе, и никто из твоих рядом тоже. Если ты
-- всё ещё застрял пока толкаешься вперёд, что бы тебя ни держало отпускается, одно за другим.
local function free_legs(m, me, dt, near)
    N("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.ped, me, true)
    N("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", me, m.ped, true)
    for _, p in ipairs(m.crowd or {}) do if there(p) then N("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", p, me, true) end end
    m.legs = (m.legs or 0) - dt
    if m.legs > 0 then return end
    m.legs = 0.25
    N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", m.ped, false, false)
    local x, y, z = where(me)
    if x == nil then return end
    m.crowd = {}
    if near ~= nil then for _, p in ipairs(near(x, y, z, 2, 1, 6)) do if p ~= me and p ~= m.ped then table.insert(m.crowd, p) end end end
    local moved = if m.sx ~= nil then WorldNav.dist2d(x, y, m.sx, m.sy) else 1
    m.sx, m.sy = x, y
    m.stuck = if pushing() and moved < 0.1 then (m.stuck or 0) + 0.25 else 0
    if m.stuck < 1 then return end
    m.stuck = 0
    m.freed = (m.freed or 0) + 1
    W.log("застрял неся " .. m.name .. ": отпускаю " .. (if m.freed == 1 then "руку" else "всё"))
    pcall(vise.anim.stop, me, CARRIED, "carriedbyhuman_exp_ped1", 0.1)
    m.arm = 1e9 -- лучше без руки чем стоять там
    if m.freed > 1 then
        NpcDirector.clear_tasks(me, true)
        N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", me, false)
        shoulder(m.ped, me, SHOULDER[1], SHOULDER[2], SHOULDER[3] + 0.1, SHOULDER[4])
    end
end
-- Твоя левая рука остаётся вокруг их ног пока ты идёшь.
local function arm(m, me, dt)
    m.arm = (m.arm or 0) - dt
    if m.arm > 0 then return end
    m.arm = 0.4
    local ok, on = pcall(vise.anim.is_playing, me, CARRIED, "carriedbyhuman_exp_ped1")
    if not (ok and on == true) then
        m.arms = (m.arms or 0) + 1
        if m.arms > 4 then m.arm = 6 end -- начинать снова и снова держит тебя на месте
        play(me, CARRIED, "carriedbyhuman_exp_ped1", { loop = true, blend_in = 0.25, blend_out = 0.25, upper_body = true, secondary = true, movable = true })
    end
end
local function arm_down(me) pcall(vise.anim.stop, me, CARRIED, "carriedbyhuman_exp_ped1", 0.25) end
local function put_begin(m, me)
    clear_prompts()
    m.step, m.t, m.off = "putting", 0, false
    arm_down(me)
    play(me, GROUND, "putdown_ped1", { blend_in = 0.25, blend_out = 0.3 })
    play(m.ped, GROUND, "putdown_ped2", { blend_in = 0.25, hold_last_frame = true })
end
function W.put(me) if man ~= nil and man.step == "carried" then put_begin(man, me) end end
local function put_step(m, me)
    if m.t > 0.25 and m.t < 2.9 then
        local k = ease((m.t - 0.25) / 1.7)
        steady(m.ped, me, SHOULDER[1] * (1 - k), SHOULDER[2] + 0.12 * k, SHOULDER[3] - (SHOULDER[3] + 0.12) * k, SHOULDER[4] * (1 - k))
    elseif m.t >= 2.9 then
        drop_hold(m.ped)
        hold_still(m.ped, false)
        m.held, m.off = false, nil
        m.step, m.t = "down", 0
        N("PED::_FORCE_AI_INCAPACITATION", "h->b", m.ped)
        W.log(m.name .. " снова на земле")
    end
end
local function set_down(m, me) -- отпустить сразу
    arm_down(me)
    drop_hold(m.ped)
    hold_still(m.ped, false)
    NpcDirector.clear_tasks(m.ped, true)
    m.held, m.on, m.off = false, nil, nil
end
local function to_hospital(m, me)
    local x, y = where(me)
    local best, least = nil, math.huge
    for _, h in ipairs(W.HOSPITALS) do
        local far = WorldNav.dist2d(x or 0, y or 0, h[1], h[2])
        if far < least then best, least = h, far end
    end
    m.to = best
    if m.goal == nil then
        local z = N("PATH::GET_APPROX_HEIGHT_FOR_POINT", "f32,f32->f32", best[1], best[2])
        m.goal = W.blips:add_coord_blip(best[1], best[2], if type(z) == "number" then z else 10,
            { color = WorldNav.COLORS.OBJECTIVE, scale = 1.1, gps_slot = 3, gps_color = WorldNav.COLORS.OBJECTIVE })
        -- честная поездка туда, меньше если им хуже
        m.left = math.max(m.left, (45 + least / 15) * (0.75 + m.chance / 160))
        W.notify("ДОВЕДИ " .. m.name .. " ДО БОЛЬНИЦЫ", "Ближайшая — " .. best[3] .. ". " .. math.floor(m.left) .. " секунд прежде чем " .. (if m.c.woman then "она" else "он") .. " истечёт кровью.")
    end
end
local function stow(m, me, car, seat, tail)
    arm_down(me)
    drop_hold(m.ped)
    N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", m.ped, false)
    N("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", m.ped, car, true)
    NpcDirector.clear_tasks(m.ped, true)
    m.held, m.on, m.off = false, nil, nil
    m.car, m.seat, m.step, m.t = car, seat, "car", 0
    if seat == "bed" then
        N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", m.ped, false, false)
        pcall(vise.anim.play, m.ped, IN_BED, "carriedbyveh", { loop = true, rate = 1, blend_in = 0.1, blend_out = 0.2, auto_request = true })
        N("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", m.ped, car, 0, -0.77, tail * 0.66 - 0.1, -0.14, 0, 0, 0, false, false, false, false, 2)
        m.held = true
    else
        N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", m.ped, car, seat)
    end
    to_hospital(m, me)
    W.log(m.name .. " в машине, " .. tostring(seat))
end
local DOORS = { [0] = 1, [1] = 2, [2] = 3 }
local function stow_begin(m, me, car, seat, tail)
    clear_prompts()
    m.step, m.t, m.car, m.seat, m.tail, m.lowered = "stowing", 0, car, seat, tail, nil
    arm_down(me)
    N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", me, car, 500)
    if DOORS[seat] ~= nil then N("VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", car, DOORS[seat], false, false) end
    W.log("кладу " .. m.name .. " в машину, " .. tostring(seat))
end
function W.load(me, car, seat, tail) if man ~= nil and man.step == "carried" then stow_begin(man, me, car, seat, tail) end end
local function stow_step(m, me)
    if not there(m.car) then set_down(m, me) m.step, m.t = "down", 0 return end
    if m.t > 0.5 and m.lowered == nil then
        m.lowered = 0
        play(me, STOW, "stow_ped1", { rate = 1.15, blend_in = 0.25, blend_out = 0.3 })
    end
    if m.t > 1.3 and m.t < 2.0 then -- с плеча и внутрь
        local k = ease((m.t - 1.3) / 0.7)
        steady(m.ped, me, SHOULDER[1] * (1 - k), SHOULDER[2] + 0.6 * k, SHOULDER[3] - 0.55 * k, SHOULDER[4] * (1 - k * 0.5))
    elseif m.t >= 2.0 then
        local car, seat = m.car, m.seat
        stow(m, me, car, seat, m.tail)
        m.shut = if DOORS[seat] ~= nil then 1.3 else nil
    end
end
-- Ровно: голова заметно выше бёдер, и игра закончила поднимать их на ноги.
local function standing(ped, least)
    if N("PED::_IS_PED_DYING", "h->b", ped) == true or N("PED::IS_PED_INCAPACITATED", "h->b", ped) == true or N("PED::IS_PED_RAGDOLL", "h->b", ped) == true
        or N("TASK::IS_PED_GETTING_UP", "h->b", ped) == true then return false end
    local i = bone(ped, "skel_head")
    if type(i) ~= "number" or i < 0 then return true end
    local _, _, hz = N("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", ped, i)
    local _, _, z = where(ped)
    return type(hz) ~= "number" or z == nil or hz - z > (least or 0.42), if type(hz) == "number" and z ~= nil then hz - z else 0
end
W.standing = standing
-- Вытягивают: ты хватает их и подтягиваешь на ноги, оба одним движением.
local function pull(m, me)
    m.step, m.t = "pull", 0
    W.scars[m.ped] = 20
    local x, y, z = spot(m.ped, "skel_pelvis")
    m.from = { x, y, z, facing(m.ped) }
    wake(m.ped, 0.6 + m.chance / 300)
    hold_still(m.ped, true)
    local tx, ty, tz, a = beside(me, 0, 0.8, 0, TURN)
    m.to_at = { tx, ty, tz, a }
    place(m.ped, tx, ty, tz, a)
    play(m.ped, BUDDY, "revive_ped", { blend_in = 0.3, blend_out = 0.35 })
    play(me, BUDDY, "revive", { blend_in = 0.25, blend_out = 0.35 })
    m.held = true
    W.log(m.name .. " встаёт")
end
local calm = nil -- снова на ногах: пара секунд прежде чем их могут ранить снова
local function up_again(m)
    release()
    calm = { ped = m.ped, t = 2.5 }
    N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m.ped, true)
    W.log(string.format("%s снова на ногах через %.1f с", m.name, m.t))
    W.notify(m.name .. " СНОВА НА НОГАХ", "Ранен, но всё ещё с тобой.")
    Talk.line("up", m.name)
    m.back(m.ped)
end
-- Один выстрел, и для них кончено. Никто в больнице не спрашивает мёртвого ничего.
function W.mercy(me)
    local m = man
    if m == nil or m.step ~= "down" then return end
    local gun = nil
    for _, g in ipairs({ 0x5875B5DC, 0x9B877501, 0x298D4E30, 0xF238661C }) do
        if gun == nil and N("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", me, g, 0, false) == true then gun = g end
    end
    if gun == nil then
        W.notify("НЕТ ПУШКИ", "Для этого нужна пушка при тебе.")
        return
    end
    clear_prompts()
    m.step, m.t, m.shot = "mercy", 0, nil
    N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", me, gun, true, 0, false, false)
    N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", me, m.ped, 600)
    W.log("кончаю " .. m.name)
end
-- Подходишь, смотришь на рану, и потом идёт одно или другое.
function W.help(me)
    local m = man
    if m == nil or m.step ~= "down" then return end
    step_up(m, me, "goto_help", 0.8)
    Talk.line("help", m.name, true)
    W.log(string.format("помогаю %s, шанс %d%%", m.name, m.chance))
end
function W.tick(dt, me, near)
    if #W.bodies > 0 then bodies_step(dt, me) end
    if calm ~= nil then
        calm.t -= dt
        if calm.t <= 0 then
            if there(calm.ped) then safe(calm.ped, false) end
            calm = nil
        end
    end
    local m = man
    if m == nil then return end
    m.t += dt
    m.left -= dt
    if not there(m.ped) then lost("пропал") return end
    if dead(m.ped) then lost("выстрел") return end
    if m.left <= 0 and (m.step == "down" or m.step == "carried" or m.step == "car") then lost("истёк кровью") return end
    if dead(me) then return end
    local x, y, z = where(m.ped)
    local px, py, pz = where(me)
    if x == nil or px == nil then return end
    local far = WorldNav.dist3d(x, y, z, px, py, pz)
    local on_foot = not riding(me)
    if m.said == nil and m.left < 25 and m.step == "down" then
        m.said = true
        W.notify(m.name, (if m.c.woman then "Теряю её" else "Теряю его") .. ". " .. math.floor(m.left) .. " секунд.")
    end
    if m.step == "down" then
        m.wait -= dt
        if m.wait <= 0 then
            m.wait = 0.5
            -- игра оставила бы их на секунды: решает часы здесь
            local now = N("ENTITY::GET_ENTITY_HEALTH", "h->i32", m.ped)
            if type(now) == "number" and now > 0 and now < 36 then health(m.ped, 45) end
            if N("PED::_IS_PED_DYING", "h->b", m.ped) ~= true and N("PED::IS_PED_INCAPACITATED", "h->b", m.ped) ~= true and m.t > 3 then
                N("PED::_FORCE_AI_INCAPACITATION", "h->b", m.ped) -- снова на земле после переноски
            end
        end
        if far > 160 then
            m.alone = (m.alone or 0) + dt
            if m.alone > 25 then lost("брошен") return end
        else
            m.alone = nil
        end
        if on_foot and far < 2.4 and not UI.busy() then
            -- держи: никто не делает этого случайно
            m.end_t = if vise.input.is_down("B") == true or vise.input.pad_is_down("B") == true then (m.end_t or 0) + dt else 0
            if ask("help", m.ped, "ПОМОЧЬ " .. m.name .. " (" .. m.chance .. "%)", "{G} Донести до больницы  {B} Держать: кончить его мучения") then
                W.help(me)
            elseif m.end_t > 0.7 then
                m.end_t = 0
                W.mercy(me)
            elseif second_key() then
                W.lift(me)
            end
        elseif on_what == "help" then
            clear_prompts()
        end
    elseif m.step == "goto_help" or m.step == "goto_lift" then
        if far > 5 or not on_foot then m.step, m.t, m.faced = "down", 0, nil return end -- ты ушёл
        if not arrived(m, me) then return end
        if far > 1.7 then m.step, m.t = "down", 0 return end -- что-то мешает: обойди и попробуй снова
        if m.step == "goto_lift" then lift_begin(m, me) return end
        m.step, m.t = "tend", 0
        play(me, LOOK, "loot_close_0", { rate = 0.8, blend_in = 0.25, blend_out = 0.3 })
    elseif m.step == "mercy" then
        local hx, hy, hz = spot(m.ped, "skel_head")
        if m.shot == nil then
            if far > 4 or not on_foot then m.step, m.t = "down", 0 return end
            if m.t > 0.65 then
                m.shot = m.t
                N("TASK::_TASK_FORCE_SHOOT_AT_COORD_WHILE_AIMING", "h,v3,i32,u32,b->", me, hx, hy, hz, 1400, 0, true)
            end
        elseif N("PED::IS_PED_SHOOTING", "h->b", me) == true or m.t - m.shot > 1.6 then
            W.log(if m.t - m.shot > 1.6 then "выстрела не было: кончил всё равно" else "один выстрел")
            NpcDirector.clear_tasks(me, false)
            safe(m.ped, false)
            W.mercied = m.name
            lost("кончил его мучения", true)
            if W.seen ~= nil then W.seen(m.name) end
        end
    elseif m.step == "tend" then
        if m.t < 1.7 then return end
        -- один заход: вытянет, или умрёт прямо там
        if math.random() * 100 < m.chance then pull(m, me) else lost("не удалось спасти") end
    elseif m.step == "pull" then
        if m.t < 2.7 then return end
        hold_still(m.ped, false)
        m.held = false
        m.step, m.t, m.wait, m.up = "rising", 0, 0, 0
    elseif m.step == "lifting" then
        lift_step(m, me, dt)
    elseif m.step == "putting" then
        put_step(m, me)
    elseif m.step == "stowing" then
        stow_step(m, me)
    elseif m.step == "rising" then
        m.wait -= dt
        if m.wait > 0 then return end
        m.wait = 0.2
        local fine, tall = standing(m.ped, if m.t > 3.5 then 0.3 else nil)
        m.up = if fine then m.up + 1 else 0
        if m.up >= 3 then up_again(m) return end
        if m.t > 3.5 and not m.nudged then
            m.nudged = true
            W.log(string.format("%s медленно встаёт (голова %.2f)", m.name, tall or -1))
            wake(m.ped, 0.6 + m.chance / 300)
            NpcDirector.clear_tasks(m.ped, false)
        elseif m.t > 7.5 then
            NpcDirector.clear_tasks(m.ped, true) -- никогда не оставлять их застрявшими на полу
            up_again(m)
        end
    elseif m.step == "carried" then
        local car, seat, label, tail = nil, nil, nil, nil
        if on_foot then car, seat, label, tail = W.vehicle(me, near) end
        local getting_in = N("PED::GET_VEHICLE_PED_IS_ENTERING", "h,b->h", me, false)
        if not on_foot or there(getting_in) then
            -- ты садишься с ними: они заходят первыми
            local v = if there(getting_in) then getting_in else N("PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
            clear_prompts()
            if there(v) then stow(m, me, v, if there(N("VEHICLE::GET_PED_IN_VEHICLE_SEAT", "h,i32->h", v, 0)) then 2 else 0, -2.5) end
            return
        end
        arm(m, me, dt)
        limp(m, dt)
        free_legs(m, me, dt, near)
        if car ~= nil then m.near_car, m.car_for = { car, seat, tail }, 0.8 else m.car_for = (m.car_for or 0) - dt end -- шаг в сторону не теряет её
        if (m.car_for or 0) <= 0 then m.near_car = nil end
        if m.near_car ~= nil and m.t > 0.3 then
            -- слова висят на том кого несёшь: на самой машине игра забрала кнопку посадки
            local go = ask("stow", m.ped, "ПОЛОЖИТЬ " .. m.name .. " В " .. (label or m.label or "МАШИНУ"), nil)
            m.label = label or m.label
            for _, k in ipairs({ "E", "G", "F", "SHIFT", "RETURN" }) do go = go or vise.input.just_pressed(k) end
            for _, k in ipairs({ "X", "Y", "A" }) do go = go or vise.input.pad_just_pressed(k) end
            if go then
                stow_begin(m, me, m.near_car[1], m.near_car[2], m.near_car[3])
                return
            end
        elseif on_what ~= nil then
            clear_prompts()
        end
        if m.t > 0.6 and m.near_car == nil and second_key() then put_begin(m, me) end
    elseif m.step == "car" then
        if m.shut ~= nil and m.t > m.shut then
            N("VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", m.car, DOORS[m.seat] or 1, false)
            m.shut = nil
        end
        if m.seat ~= "bed" and m.t > 0.5 and not m.checked then
            m.checked = true
            N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", m.ped, true, true) -- только когда сели: раньше это толкнуло бы машину
            if not riding(m.ped) and there(m.car) then N("PED::SET_PED_INTO_VEHICLE", "h,h,i32->", m.ped, m.car, 0) end -- нет такого места: вперёд
        end
        if not there(m.car) or dead(m.car) then lost("машина") return end
        local cx, cy = where(m.car)
        local speed = N("ENTITY::GET_ENTITY_SPEED", "h->f32", m.car) or 0
        if m.groan == nil and m.t > 12 then
            m.groan = true
            Talk.chat("drive", m.name)
        end
        -- медики выходят когда ты почти там, и там ты подъезжаешь
        local far_to = if cx ~= nil then WorldNav.dist2d(cx, cy, m.to[1], m.to[2]) else 999
        if far_to < 230 and m.clinic == nil then m.clinic = Clinic.open(m.to) or false end
        local curb = if m.clinic then Clinic.pull_up() else nil
        if curb ~= nil and not m.moved then
            m.moved = true
            if m.goal ~= nil then pcall(function() W.blips:remove_blip(m.goal) end) end
            m.goal = W.blips:add_coord_blip(curb[1], curb[2], curb[3], { color = WorldNav.COLORS.OBJECTIVE, scale = 1.1, gps_slot = 3, gps_color = WorldNav.COLORS.OBJECTIVE })
            W.notify("МЕДИКИ ЖДУТ", "Подъедь к ним у обочины.")
        end
        local near = curb ~= nil and WorldNav.dist2d(cx or 0, cy or 0, curb[1], curb[2]) < 16
        if speed < 2.5 and far_to < 140 then m.here = (m.here or 0) + dt else m.here = 0 end
        if speed < 2.5 and (near or (far_to < 60 and m.here > (if m.clinic and curb == nil then 14 else 6))) then
            local good = math.random() * 100 < math.min(98, m.chance + 38)
            if near and Clinic.take(m, good) then
                release() -- дальше они сами
                return
            end
            -- никто не вышел: ты сам заносишь их, за кадром
            release()
            if m.held then N("ENTITY::DETACH_ENTITY", "h,b,b->", m.ped, true, true) end
            local b = buffer.create(16)
            buffer.writestring(b, 0, m.ped)
            N("PED::DELETE_PED", "buf->", b)
            Clinic.result(m, good)
        end
    end
end
W.passed = function(_) return false end -- заполняется: они умерли там. True когда это уже сказано
Clinic.result = function(m, good)
    W.log(m.name .. (if good then " спасён" else " умер") .. " в " .. m.to[3])
    if good then
        W.notify(m.name .. " ВЫТЯНУЛ", "Доктора в " .. m.to[3] .. " успели. Но огнестрельное ранение придётся записать. Посмотрим кто явится.")
        if W.saved ~= nil then W.saved(m) end
    elseif not W.passed(m.name) then
        W.notify("НАПАРНИК ВАЛИТСЯ", "Ты дотащил " .. m.name .. " туда, но было слишком много. " .. (if m.c.woman then "Она" else "Он") .. " не выжил.")
    end
end
Clinic.tools = { play = play, steady = steady, shoulder = shoulder, limp = limp, arm = arm, facing = facing, ease = ease, bend = bend, wake = wake, SHOULDER = SHOULDER, CARRIED = CARRIED, IN_BED = IN_BED }
W.Clinic = Clinic
function W.stop()
    Clinic.stop()
    local m = release()
    if m ~= nil and there(m.ped) then
        if m.held then
            N("ENTITY::DETACH_ENTITY", "h,b,b->", m.ped, true, true)
            N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", m.ped, true, true)
            N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", m.ped, false)
        end
        safe(m.ped, false)
        let_go_of(m.ped)
    end
    if calm ~= nil and there(calm.ped) then safe(calm.ped, false) end
    calm = nil
    for _, b in ipairs(W.bodies) do let_go_of(b.ped) end
    W.bodies = {}
    eye = nil
end
return W
