--!nonstrict
-- Dirty Work: что можно делать в тайной квартире, с мебелью которая уже там. Не больше трёх пушек на кровати (а
-- винтовка, пистолет-пулемёт и Glock): возьми одну, или положи свою где есть место. Мешки идут в стиральную машину или в ящик.
-- И можно поспать, это сохраняет игру.
local WorldNav = require("world_nav")
local NpcDirector = require("npc_director")
local UI = require("ui_kit")
local Draw = require("ui_kit_draw")
local Keys = require("dirty_work_keys")
local Raids = require("dirty_work_raids")
local M = {}
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function there(h) return type(h) == "string" and vise.native.handle_valid(h) == true and N("ENTITY::DOES_ENTITY_EXIST", "h->b", h) == true end
local function where(h)
    local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, false)
    if type(x) == "number" then return x, y, z end
    return nil
end
local function pressed(key, pad)
    if vise.input.just_pressed(key) then return true end
    local ok, v = pcall(vise.input.pad_just_pressed, pad)
    return ok and v == true
end
local function pick(l) return l[math.random(#l)] end
M.on = {} -- заполняется тайными квартирами: near, near_people, notify, log
-- Где что находится ------------------------------------------------------------------------------------------------
-- Измерено в Литтл-Куба. Другие здания такого типа — те же комнаты повёрнутые по-другому: два типа дверей там
-- говорят как. feet: где ты стоишь для этого.
local DOOR, INNER = "0xee66bb8b3bdf9159", "0x70b74a41ea47b688"
local F0, M0 = { -1166.49, -207.45, 5.08 }, { -1162.295, -204.075 }
local PLAN = {
    washer = { -1163.1, -202.4, 6.1, feet = { -1163.86, -202.81 } },
    drawer = { -1160.1, -202.0, 6.0, feet = { -1160.66, -202.17 } },
    bed = { -1161.55, -201.15, 5.72, turn = 0.26 },
    desk = { -1164.8, -207.0, 5.08 },
    way_in = { -1166.2, -206.8, 5.08 }, step_in = { -1165.75, -206.68, 5.08 }, way_out = { -1167.7, -207.2, 5.08 },
}
function M.layout(spot, near)
    local front, pair = nil, {}
    for _, e in ipairs(near(spot[1], spot[2], spot[3], 14, 3, 400)) do
        local m = string.lower(tostring(N("ENTITY::GET_ENTITY_MODEL", "h->u64", e)))
        if m == DOOR or m == INNER then
            local x, y, z = where(e)
            if x ~= nil and math.abs(z - spot[3]) < 1.5 then
                local d = WorldNav.dist2d(x, y, spot[1], spot[2])
                if m == DOOR then if front == nil or d < front[4] then front = { x, y, z, d } end
                else table.insert(pair, { x, y, z, d }) end
            end
        end
    end
    if front == nil or #pair < 2 then return nil end
    table.sort(pair, function(a, b) return a[4] < b[4] end)
    local mx, my = (pair[1][1] + pair[2][1]) / 2, (pair[1][2] + pair[2][2]) / 2
    if math.abs(WorldNav.dist2d(mx, my, front[1], front[2]) - WorldNav.dist2d(M0[1], M0[2], F0[1], F0[2])) > 0.25 then return nil end
    local turn = math.atan2(my - front[2], mx - front[1]) - math.atan2(M0[2] - F0[2], M0[1] - F0[1])
    local c, s = math.cos(turn), math.sin(turn)
    local function to(p)
        local dx, dy = p[1] - F0[1], p[2] - F0[2]
        local q = { front[1] + dx * c - dy * s, front[2] + dx * s + dy * c, if p[3] ~= nil then p[3] - F0[3] + front[3] else nil }
        if p.feet ~= nil then q.feet = to(p.feet) end
        if p.turn ~= nil then q.turn = p.turn + turn end
        return q
    end
    local out = {}
    for k, p in pairs(PLAN) do out[k] = to(p) end
    return out
end
-- Пушки -----------------------------------------------------------------------------------------------------------
-- Что каждая из них, и встроенные сборки игры: те идут со своими обвесами.
M.KINDS = { "rifle", "smg", "glock" }
local NAMES = { rifle = "RIFLE", smg = "SMG", glock = "GLOCK" }
M.GUNS = {
    rifle = {
        { "Duke 556", 0x298D4E30, { { "Raul's CQB 556", 0x2D4B3165 }, { "Raul's Heist 556", 0x8AF6ECB7 }, { "GRX 556", 0x00E292B5 }, { "Star Spangled 556", 0x5F754AA1 } } },
        { "Vom Feuer VF-G1", 0xB371B958, { { "La Polilla Negra VF-G1", 0x9F65ABB0 } } },
        { "Kozlov Hind", 0x01B42DD9, { { "Little Cuba Hind", 0xDAE3171D } } },
        { "Kozlov KZ-59", 0x5DD5E66D, { { "San4San KZ-59", 0xE4E24E72 } } },
    },
    smg = {
        { "Wortham W-10", 0x241C85A2, { { "Little Friend W-10", 0x555E2464 }, { "Moneymaker W-10", 0x7334A196 } } },
        { "Schlamm DW-9", 0x42A2194A, { { "Dazzler DW-9", 0x53371ED1 } } },
        { "Vom Feuer VF5", 0x9B877501, { { "Guardia Brothers VF5", 0x6856D78E } } },
        { "Deever Tech DSG", 0x3B209582, { { "Pocketblast DSG", 0x21C5830F } } },
    },
    glock = {
        { "Klose K17", 0x5875B5DC, { { "Nite Raptor K17", 0x64C5A615 }, { "San4San K17", 0xC8DB537A }, { "Caminos Signature K17", 0x818F19BC } } },
        { "Klose K17 MCD", 0x58A6DAA2, { { "Stoner K17 MCD", 0x0EB9AEDE }, { "Dumpster K17 MCD", 0x9E7557A0 } } },
    },
}
local KIND = {} -- оружие = которое из трёх, и как называется
for kind, list in pairs(M.GUNS) do for _, g in ipairs(list) do KIND[g[2]] = { kind, g[1] } end end
for h, name in pairs({ [0xEDDA1BF8] = "Vom Feuer VF5C", [0x5EA6E528] = "BZI Vatra", [0x78F78BAD] = "AdB PD-90", [0x817F229B] = "Zhang Wu Type 9" }) do KIND[h] = { "smg", name } end
for h, name in pairs({ [0xD20C3144] = "AdB FRA", [0x1CDD313E] = "Hillinger Heathen" }) do KIND[h] = { "rifle", name } end
for h, name in pairs({ [0x362C337E] = "Girardi ES9", [0xB46F4EFE] = "Girardi ES18", [0x9FCAD864] = "Schlamm DRX", [0x63701876] = "Duke 1922", [0x29EB8AE0] = "Kalinga .50", [0xA0F6D6A7] = "Nipper .38" }) do KIND[h] = { "glock", name } end
M.racks = {} -- дом = { rifle = { hash, build, name } или nil, ... }
-- Как пушка выглядит, как вещь в мире. Выучено у кого-то кто держит её, и запомнено.
local looks = { [0x298D4E30] = "0x7D7E76F580E5B0AD", [0x241C85A2] = "0x4AA2D88CE998B55F", [0x5875B5DC] = "0xE612820E3BE5E777" }
local function keep()
    local out, l = {}, {}
    for house, r in pairs(M.racks) do
        for _, k in ipairs(M.KINDS) do
            local g = r[k]
            table.insert(out, table.concat({ house, k, if g ~= nil then g[1] else 0, if g ~= nil then g[2] or 0 else 0, if g ~= nil then (string.gsub(g[3], "[;|]", " ")) else "-" }, ";"))
        end
    end
    for h, m in pairs(looks) do table.insert(l, h .. "=" .. m) end
    vise.storage.set("racks", table.concat(out, "|"))
    vise.storage.set("gunlooks", table.concat(l, "|"))
end
function M.load()
    M.racks = {}
    for house, k, h, b, name in string.gmatch(tostring(vise.storage.get("racks") or ""), "([^;|]+);([^;|]+);(%d+);(%d+);([^;|]*)") do
        M.racks[house] = M.racks[house] or {}
        if h ~= "0" then M.racks[house][k] = { tonumber(h), if b ~= "0" then tonumber(b) else nil, name } end
    end
    for h, m in string.gmatch(tostring(vise.storage.get("gunlooks") or ""), "(%d+)=(0x%x+)") do looks[tonumber(h)] = m end
end
-- Первый раз когда ты там: по одной из каждой, никогда один и тот же набор дважды.
local function stock(key)
    if M.racks[key] ~= nil then return end
    local r = {}
    for _, k in ipairs(M.KINDS) do
        local g = pick(M.GUNS[k])
        local b = pick(g[3])
        r[k] = { g[2], b[2], b[1] }
    end
    M.racks[key] = r
    keep()
end
-- Плаш на боку, как бы эта модель ни была построена: поворот который оставляет её ниже всего.
local function lay_flat(e, yaw, long_x)
    local best, low = nil, 99
    for _, r in ipairs({ { 0, math.pi / 2 }, { math.pi / 2, 0 }, { 0, 90 }, { 90, 0 }, { 0, 0 } }) do
        N("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", e, r[1], r[2], yaw, 2, true)
        local _, _, z0 = where(e)
        local _, _, zx = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 1, 0, 0)
        local _, _, zy = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 0, 1, 0)
        local _, _, zz = N("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", e, 0, 0, 1)
        if z0 ~= nil and zx ~= nil and zy ~= nil and zz ~= nil then
            local bad = math.abs((if long_x then zx else zy) - z0) + math.abs(zz - z0) -- the barrel level, and its top to the side
            if bad < low - 0.01 then best, low = r, bad end
        end
    end
    if best ~= nil then N("ENTITY::SET_ENTITY_ROTATION", "h,v3,i32,b->", e, best[1], best[2], yaw, 2, true) end
end
local function gone(t) if t ~= nil and there(t.ent) then Raids.remove(t.ent) end end
-- A room: s.key the house, s.lay the measured places (or nil), s.table, s.corner. Called once when you get there.
function M.open(s)
    stock(s.key)
    s.guns, s.sel, s.helper = {}, 1, nil
    local b = s.lay and s.lay.bed
    if b == nil then b = { s.table.x, s.table.y, s.table.z + (s.table.top or 0.8), turn = s.table.front + math.pi / 2 } s.small = true end
    s.bed = b
    s.dirty = true
    pcall(vise.anim.request_dict, Raids.STOW)
end
local PLACE = { rifle = -0.55, smg = 0.12, glock = 0.62 }
-- Пушки которые должны лежать там, и те которые лежат.
local function guns_step(s, dt)
    s.gun_t = (s.gun_t or 0) - dt
    if s.gun_t > 0 then return end
    s.gun_t = 0.15
    local r = M.racks[s.key]
    for _, k in ipairs(M.KINDS) do
        local want, have = r[k], s.guns[k]
        if have ~= nil and (want == nil or have.hash ~= want[1]) then gone(have) s.guns[k] = nil have = nil end
        if want ~= nil and have == nil and looks[want[1]] ~= nil then
            local off, side = PLACE[k] * (if s.small then 0.75 else 1), if s.small then 0 else 0.38 -- дальняя половина кровати: ближняя твоя
            local t = s.bed.turn
            local x, y = s.bed[1] + math.cos(t) * off - math.sin(t) * side, s.bed[2] + math.sin(t) * off + math.cos(t) * side
            s.guns[k] = { hash = want[1], x = x, y = y, z = s.bed[3] + 0.04, t = 0, model = looks[want[1]] }
            N("STREAMING::REQUEST_MODEL", "u64->", looks[want[1]])
            N("VISE::_CREATE_OBJECT", "u64,v3,b->i32", looks[want[1]], x, y, s.bed[3] + 0.15, false)
        elseif have ~= nil and have.ent == nil then
            have.t += 0.15
            for _, e in ipairs(M.on.near(have.x, have.y, have.z, 1.2, 3, 30)) do
                if string.lower(tostring(N("ENTITY::GET_ENTITY_MODEL", "h->u64", e))) == string.lower(have.model) then have.ent = e break end
            end
            if have.ent ~= nil then
                local lo, hi = buffer.create(16), buffer.create(16)
                N("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", have.model, lo, hi)
                N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", have.ent, true)
                N("ENTITY::SET_ENTITY_COLLISION", "h,b,b->", have.ent, false, false)
                N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", have.ent, have.x, have.y, have.z, false, false, false, 0.0)
                local long_x = buffer.readf32(hi, 0) - buffer.readf32(lo, 0) >= buffer.readf32(hi, 4) - buffer.readf32(lo, 4)
                lay_flat(have.ent, s.bed.turn + (if long_x then 0 else -math.pi / 2), long_x)
                M.on.log("на кровати: " .. (r[k] and r[k][3] or k))
            elseif have.t > 8 then s.guns[k] = nil M.on.log("нет картинки " .. k) looks[have.hash] = nil end
        end
    end
end
-- Кто-то кого никто не видит держит каждый новый вид пушки секунду, так что мы знаем как она выглядит.
local cast = NpcDirector.Director.new({ default_cleanup_mode = "delete" })
local function learn_step(s, dt)
    local h = s.helper
    if h == nil then
        for _, k in ipairs(M.KINDS) do
            local g = M.racks[s.key][k]
            if g ~= nil and looks[g[1]] == nil then h = { todo = {}, t = 0 } end
        end
        if h == nil then return end
        for _, k in ipairs(M.KINDS) do local g = M.racks[s.key][k] if g ~= nil and looks[g[1]] == nil then table.insert(h.todo, g[1]) end end
        s.helper = h
        cast:spawn_async({ model = "ie_armcr_m_00", x = s.hide[1], y = s.hide[2], z = s.hide[3] + 1, heading = 0, search_radius = 3, snap_ground = false, timeout_ms = 12000, behavior = "none", tag = "helper", async_candidates = M.on.near_people }, function(ped)
            if ped == nil then h.failed = true return end
            if h.over then cast:delete(ped) return end
            h.ped = ped
            N("ENTITY::SET_ENTITY_VISIBLE", "h,b->", ped, false)
            N("PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
        end)
        return
    end
    if h.ped == nil or h.over then return end
    h.t += dt
    local g = h.todo[1]
    if g == nil or not there(h.ped) then
        h.over = true
        if there(h.ped) then cast:delete(h.ped) end
        keep()
        return
    end
    if h.step == nil then h.step, h.t = "give", 0 N("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32->i32", h.ped, g, 1)
    elseif h.step == "give" and h.t > 0.7 then h.step, h.t = "hold", 0 N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", h.ped, g, true, 0, false, false)
    elseif h.step == "hold" and h.t > 1.1 then
        local o = N("WEAPON::GET_WEAPON_OBJECT_FROM_PED", "h->h", h.ped)
        if there(o) then looks[g] = tostring(N("ENTITY::GET_ENTITY_MODEL", "h->u64", o)) M.on.log("looks: " .. looks[g]) end
        table.remove(h.todo, 1)
        h.step, h.t = nil, 0
    end
end
-- Взять одну, или положить одну --------------------------------------------------------------------------------
local box = buffer.create(32)
local function held(me)
    if N("WEAPON::GET_CURRENT_PED_WEAPON", "h,buf,i32,b->b", me, box, 0, true) == true then return buffer.readu32(box, 0) end
    return nil
end
local function has(me, h) return N("WEAPON::HAS_PED_GOT_WEAPON", "h,u32,i32,b->b", me, h, 0, false) == true end
local function take(s, me, k)
    local g = M.racks[s.key][k]
    if g == nil then return end
    if has(me, g[1]) then
        M.on.notify("У ТЕБЯ ЕСТЬ ОДНА", "Ты уже несёшь " .. KIND[g[1]][2] .. ". Положи свою сначала, или оставь.")
        return
    end
    -- сборка сначала: это та что со всем на ней. Простая пушка только когда игра не хочет
    s.taking = { g = g, k = k, t = 0 }
    N("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32->i32", me, g[2] or g[1], 1)
    M.racks[s.key][k] = nil
    keep()
    s.gun_t = 0
end
local function taking_step(s, me, dt)
    local t = s.taking
    if t == nil then return end
    t.t += dt
    if t.t > 0.5 and not t.checked then
        t.checked = true
        t.built = has(me, t.g[1]) or (t.g[2] ~= nil and has(me, t.g[2]))
        M.on.log("взял " .. t.g[3] .. ", сборка " .. (if t.built then "взята" else "не взята: простая"))
        if not t.built then N("VISE::_GIVE_ITEM_TO_PED", "h,u32,i32->i32", me, t.g[1], 1) end
    elseif t.t > 1.1 then
        s.taking = nil
        local ammo = N("WEAPON::_GET_DEFAULT_AMMO_TYPE_FOR_WEAPON", "u32->u32", t.g[1])
        if type(ammo) == "number" then N("WEAPON::SET_PED_AMMO_BY_TYPE", "h,u32,i32,u32->", me, ammo, 300, 0x066532DD) end
        N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", me, t.g[1], true, 0, false, false)
        local o = N("WEAPON::GET_WEAPON_OBJECT_FROM_PED", "h->h", me)
        M.on.notify("С КРОВАТИ", t.g[3] .. ", заряжена.")
    end
end
local function put_down(s, me, k, h)
    local guid = buffer.create(32)
    if N("WEAPON::_GET_CURRENT_PED_WEAPON_GUID", "h,buf->b", me, guid) ~= true then return end
    if looks[h] == nil then
        local o = N("WEAPON::GET_WEAPON_OBJECT_FROM_PED", "h->h", me)
        if there(o) then looks[h] = tostring(N("ENTITY::GET_ENTITY_MODEL", "h->u64", o)) end
    end
    N("WEAPON::_REMOVE_WEAPON_FROM_PED_BY_GUID", "h,buf,u32->i32", me, guid, 0x066532DD)
    M.racks[s.key][k] = { h, nil, KIND[h][2] }
    keep()
    s.gun_t = 0
    M.on.log("положил " .. KIND[h][2])
    M.on.notify("НА КРОВАТИ", "Твой " .. KIND[h][2] .. " остаётся здесь.")
end
-- Сон ------------------------------------------------------------------------------------------------------------
local dark = { a = 0, to = 0, hud = nil, text = nil }
local LIE = "ambient@scenarios@beachchair@lying@sunbathe@male_a@base"
local function curtain(dt)
    if dark.hud == nil then
        dark.hud = UI.hud(function()
            if dark.a <= 0 then return end
            Draw.rect(0, 0, Draw.width(), Draw.height(), { 0, 0, 0, dark.a })
            if dark.text ~= nil and dark.a > 0.95 then UI.text(dark.text, Draw.width() / 2, Draw.height() / 2, { size = 34, align = "center" }) end
        end)
    end
    dark.a = if dark.a < dark.to then math.min(dark.to, dark.a + dt) else math.max(dark.to, dark.a - dt)
end
function M.sleep(s, me)
    s.nap = { t = 0, step = "down" }
    s.nap.x, s.nap.y, s.nap.z = where(me)
    pcall(vise.anim.request_dict, LIE)
    N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", me, 0x5595784F, true, 0, false, false)
    dark.to = 1
    M.on.log("иду спать")
end
local function saving() return N("MISC::_IS_SAVE_IN_PROGRESS", "->b") == true or N("MISC::_IS_AUTOSAVE_QUEUED", "->b") == true end
local function nap_step(s, me, dt)
    local n = s.nap
    n.t += dt
    if n.step == "down" then
        if n.t > 0.2 and not n.lying and s.lay ~= nil then
            n.lying = true
            local b = s.lay.bed
            local x, y = b[1] + math.sin(b.turn) * 0.42, b[2] - math.cos(b.turn) * 0.42 -- твоя половина
            N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", me, x, y, b[3] + 0.95, false, false, false, 0.0)
            N("ENTITY::SET_ENTITY_HEADING", "h,f32->", me, b.turn - math.pi / 2)
            pcall(vise.anim.play, me, LIE, "base", { loop = true, blend_in = 0.3, blend_out = 0.2, auto_request = true })
        end
        if dark.a >= 1 and n.t > 2 then
            n.step, n.t = "night", 0
            local h = N("CLOCK::GET_CLOCK_HOURS", "->i32") or 0
            local to = if h >= 20 or h < 6 then 7 else (h + 8) % 24
            N("CLOCK::ADVANCE_CLOCK_TIME_TO", "i32,i32,i32->", to, 0, 0)
            dark.text = string.format("%02d:00", to)
            if not saving() then n.asked = N("MISC::_REQUEST_AUTO_SAVE", "->b") else n.asked, n.saw = true, true end
            M.on.log("спал до " .. to .. ", сохранение запрошено: " .. tostring(n.asked))
        end
    elseif n.step == "night" then
        n.saw = n.saw or saving()
        if n.t > 2.5 and (not saving() or n.t > 9) then
            n.step, n.t = "up", 0
            pcall(vise.anim.stop, me)
            NpcDirector.clear_tasks(me)
            if n.x ~= nil then N("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", me, n.x, n.y, n.z, false, false, false, 0.0) end
            dark.to, dark.text = 0, nil
            M.on.log("сохранено: " .. tostring(n.saw))
            M.saved()
            M.on.notify(if n.asked == true then "ИГРА СОХРАНЕНА" else "ДОБРОЕ УТРО", if n.asked == true then "Хорошо поспал. Твоя игра и твой прогресс здесь сохранены." else "Игра сейчас не может сохраниться. Твой прогресс здесь сохранён.")
        end
    elseif n.t > 1.2 then s.nap = nil end
end
M.saved = function() end -- заполняется
-- Каждый кадр пока ты там ------------------------------------------------------------------------------
local WHEEL = {}
for _, n in ipairs({ "OPEN_WHEEL_MENU", "SELECT_ITEM_WHEEL", "SELECT_NEXT_WHEEL", "CHARACTER_WHEEL", "SWITCH_CHARACTER" }) do table.insert(WHEEL, vise.joaat("INPUT_" .. n)) end
local function tag(s, at, text)
    if s.tag_text ~= text or (s.tag_at ~= nil and at ~= nil and WorldNav.dist2d(at[1], at[2], s.tag_at[1], s.tag_at[2]) > 0.05) or (text == nil) then
        if s.tag ~= nil then s.tag:remove() s.tag = nil end
        s.tag_text, s.tag_at = text, at
        if text ~= nil then s.tag = Keys.label(at, text, {}) end
    end
end
-- мешки: { washer = {...}, drawer = {...} }. free: больше никто не держит кнопки. alone: нет дела, никого за столом.
function M.tick(s, me, dt, free, alone, bags, moved, plan)
    cast:tick(dt)
    guns_step(s, dt)
    learn_step(s, dt)
    taking_step(s, me, dt)
    if s.nap ~= nil or dark.a > 0 then curtain(dt) end
    if s.nap ~= nil then nap_step(s, me, dt) tag(s, nil, nil) return true end
    local x, y, z = where(me)
    if x == nil or not free or s.taking ~= nil or math.abs(z - s.bed[3]) > 2.2 then tag(s, nil, nil) return false end
    -- стиральная машина и ящик
    for _, k in ipairs({ "washer", "drawer" }) do
        local p = s.lay and s.lay[k]
        if p == nil and k == "washer" then p = { s.corner.x, s.corner.y, s.corner.z + 0.8, feet = { s.corner.x, s.corner.y } } end
        if p ~= nil and WorldNav.dist2d(x, y, p.feet[1], p.feet[2]) < (if s.lay then 0.95 else 1.8) then
            local name = if s.lay == nil then "тут" elseif k == "washer" then "в стиральной машине" else "в ящике"
            bags[k] = bags[k] or {}
            local mine, kept = next(Raids.held) ~= nil, next(bags[k]) ~= nil
            tag(s, p, if mine then "{E} Спрячь свои мешки " .. name elseif kept then "{E} Достань свои мешки" else "Можно спрятать мешки " .. name)
            if (mine or kept) and pressed("E", "X") then
                pcall(vise.anim.play, me, Raids.STOW, "lf_enter", { rate = 1, blend_in = 0.2, blend_out = 0.25, auto_request = true })
                if mine then
                    for key, n in pairs(Raids.held) do bags[k][key] = (bags[k][key] or 0) + n end
                    Raids.empty()
                else
                    for key, n in pairs(bags[k]) do Raids.add(key, n) end
                    bags[k] = {}
                end
                moved()
                M.on.log((if mine then "мешки в " else "мешки из ") .. k)
                M.on.notify(if mine then "СПРЯТАНО" else "НА ТЕБЕ", if mine then "Никто туда не заглядывает. Чтобы продать, возьми с собой." else "Теперь найди покупателя: Dirty Work, МОЙ ТАЙНИК.")
            end
            return true
        end
    end
    -- кровать
    if WorldNav.dist2d(x, y, s.bed[1], s.bed[2]) < (if s.small then 1.7 else 2.1) then
        for _, h in ipairs(WHEEL) do N("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end
        local r, list = M.racks[s.key], {}
        for _, k in ipairs(M.KINDS) do if r[k] ~= nil then table.insert(list, k) end end
        s.sel = if #list > 0 then (s.sel - 1) % #list + 1 else 1
        local h = held(me)
        local mine = if h ~= nil then KIND[h] else nil
        local parts, at = {}, { s.bed[1], s.bed[2], s.bed[3] + 0.5 }
        local put = mine ~= nil and r[mine[1]] == nil
        if put then table.insert(parts, "{TAB} Положи свою " .. mine[2])
        elseif #list > 0 then
            local k = list[s.sel]
            local g = s.guns[k]
            if g ~= nil then at = { g.x, g.y, g.z + 0.3 } end
            table.insert(parts, "{TAB} Возьми " .. r[k][3])
            if #list > 1 then table.insert(parts, "{E} Следующая пушка") end
        end
        if plan then table.insert(parts, "{G} Пройтись по плану") elseif alone then table.insert(parts, "{G} Спать и сохранить") end
        tag(s, at, if #parts > 0 then table.concat(parts, " ") else "Место для винтовки, пистолета-пулемёта и Glock")
        if pressed("TAB", "VIEW") then
            if put then put_down(s, me, mine[1], h) elseif #list > 0 then take(s, me, list[s.sel]) end
        elseif #list > 1 and not put and pressed("E", "X") then s.sel += 1
        elseif alone and not plan and pressed("G", "Y") then M.sleep(s, me) end
        return true
    end
    tag(s, nil, nil)
    return false
end
function M.close(s)
    tag(s, nil, nil)
    for _, g in pairs(s.guns or {}) do gone(g) end
    s.guns = {}
    if s.helper ~= nil then
        s.helper.over = true
        if there(s.helper.ped) then cast:delete(s.helper.ped) end
    end
    if dark.hud ~= nil then dark.hud:remove() end
    dark.hud, dark.a, dark.to, dark.text, s.nap = nil, 0, 0, nil, nil
end
return M
