--!nonstrict
-- Dirty Work: куда ты вторгаешься, и что делает перестрелку там возможной. Игра выключает твоё оружие внутри
-- многих мест, и держит большинство дверей запертыми. Не пока ты на задании.
local WorldNav = require("world_nav")
local D = {}
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
D.log = function(_) end
-- Каждый запрос сохраняет весь файл снова. Ничего не изменилось: нет запроса.
do
    local get, set = vise.storage.get, vise.storage.set
    pcall(function()
        vise.storage.set = function(k, v)
            if v ~= nil and type(v) ~= "table" and get(k) == v then return true end
            return set(k, v)
        end
    end)
end
-- Дома, хижины и убежища с комнатами в них: x, y, z, как они называются. (Имена и позиции: rage.tools vi-data.)
D.HOMES = {
    { -1453.1, -1291.7, 2.6, "House by Slator Towing" }, { -980.8, 1487.2, 6.5, "House in Midtown" }, { -1643.9, -580.2, 5.2, "House by the Airport" },
    { -1297.8, -769.1, 2.6, "House by the Velvet Palm" }, { -1164.8, -204.4, 5.1, "House in Little Cuba" }, { 1806, 24, 5.1, "House in South Beach" },
    { -1720.6, -2162.8, 5.5, "Southside Trap House" }, { -785.3, 1703.5, 5.8, "San4San Stash House" }, { -6364.7, 4329.2, 12.9, "Gellhorn Stash House" },
    { -3469.0, -4464.6, 5, "Kingfishers Shack, Keys" }, { -3495.8, -4452.8, 3.1, "Kingfishers Back Shack" }, { -3494.4, -4513.6, 4, "Kingfishers Trailer" },
    { -4481.6, -4436.3, 2.5, "Kingfishers Shack, Grassrivers" }, { -4509.9, -4430.2, 4.3, "Kingfishers Lookout" }, { 79, -3049, 2.4, "Kingfishers Stilt House" },
    { -6561.7, -46.8, 7.9, "Fumigation House" }, { -2214.5, -5454.2, 3.6, "House on Key Lento" }, { -1356.5, -726.7, 4.5, "House in Vice City West" },
    { -2799.8, -3328.7, 4.6, "House in Hamlet" }, { -1419.2, 2989.1, 14.8, "House up North" }, { -1417.3, 3367.7, 33.7, "Cecilia's Mansion" },
    { -773.9, 1138.6, 3.1, "Private Residence" }, { -5554.6, -1445.7, 41.5, "Gator Shack" }, { -2426.8, -5885.6, 3.3, "Flip Flop House" },
    { -6337.2, 4373.2, 12.1, "Circles of Hell House" }, { -4536.2, -2379.9, 2.9, "Abandoned Cabin" }, { -3568.9, -4086.5, 2.9, "Swamp Cabin" },
    { -2019.2, 7045.9, 41.8, "Lake View Cabin" }, { -3867, 5318.9, 56.5, "Hillside Winery House" }, { -6480, 3613.7, 6.8, "Abandoned Garage" },
    { -2947.1, -1695.6, 3.1, "Old Garage" }, { -2206, 6019.7, 71.5, "Abandoned Barn" }, { -4042.1, 4068.9, 38.4, "McKittrick Farmhouse" },
    { -4711.4, 4141.4, 43.2, "Walker Farm" }, { -5960, 4544, 10.6, "Rodgers Ranch" }, { -2620.5, 4179.6, 24.6, "Broken Oak Ranch" },
    { -1034.3, 95.5, 2.7, "Synthetics Lab, Vice City" }, { -2679.7, 540.3, 3.7, "Synthetics Lab, West" }, { -1849.3, 518.6, 3.5, "Synthetics Lab, Doral Side" },
    { -447.5, 1814.6, 3.8, "Warehouse, North Bay" }, { -85.8, 2127.2, 3.2, "Warehouse, Leonard Side" }, { 1282.1, -574.1, 5.4, "Warehouse, Port Side" },
    { 1777, 470.1, 3.6, "Warehouse, Beach Side" }, { -1303.1, 1251.1, 4.9, "Warehouse, Allapattah" }, { -1415.4, 175.6, 3.5, "Warehouse, River Side" },
    { -1165.8, -662.1, 4.2, "Warehouse, South Side" }, { -1542.8, -1072.3, 3.9, "Warehouse, Gables Side" }, { -1642.1, -1645.8, 7.4, "Warehouse, Kendall Side" },
    { -6482, 3104.4, 4, "Warehouse, Gellhorn" }, { -5449.1, 3593.9, 68.1, "Warehouse, Ambrosia Road" }, { -2484.6, -3407.4, 9.3, "Warehouse, Hamlet" },
    { -2892.5, 3722.2, 18, "Warehouse, Ambrosia" }, { 175.1, -1649.3, 3.8, "Warehouse, Harbor" }, { -3126.5, -2048.1, 2.7, "Warehouse, Grassrivers" },
}
-- Двери которые ты прошёл что открыты используются только когда нет ничего лучшего: некоторые из них комнаты в мотеле.
D.z = {}
for _, h in ipairs(D.HOMES) do D.z[h[4]] = h[3] end
-- Места которые оказалось что не имеют входа, или нет места для драки.
D.bad = {}
do
    local raw = vise.storage.get("no_way_in")
    if type(raw) == "string" then for name in string.gmatch(raw, "[^|]+") do D.bad[name] = true end end
end
function D.never(name)
    if D.bad[name] then return end
    D.bad[name] = true
    local out = {}
    for n in pairs(D.bad) do table.insert(out, n) end
    vise.storage.set("no_way_in", table.concat(out, "|"))
    D.log("no more jobs inside " .. name)
end
-- Каждое место для вторжения, ближние первыми.
D.mine = function(_, _) return false end -- заполняется: это твой дом
function D.homes(px, py, busy, reach, only_near)
    local near, far = {}, {}
    for _, h in ipairs(D.HOMES) do
        if not D.bad[h[4]] and not D.mine(h[1], h[2]) then
            local n, d = busy[h[4]] or 0, WorldNav.dist2d(px, py, h[1], h[2])
            if n < 2 and d > 120 then table.insert(if d < reach then near else far, { p = { h[1], h[2], h[4], "", "home" }, d = d + n * 1e6 }) end
        end
    end
    if #near == 0 and not only_near then near = far end
    table.sort(near, function(a, b) return a.d < b.d end)
    return near
end
-- Мод работает по частям, каждая со своей долей времени. Когда одна из них останавливается, другие запускают её снова.
local parts = {}
-- Новые обработчики можно делать только пока скрипт загружается: несколько пустых ждут чтобы принять управление.
local spare, used = {}, 0
function D.part(name, fn)
    local me = { name = name, n = 0, seen = 0, at = 0, back = 0 }
    table.insert(parts, me)
    local function run(dt)
        me.n += 1
        if me.n % 60 == 0 then
            for _, p in ipairs(parts) do
                if p ~= me and used < 12 then
                    if p.n ~= p.seen then p.seen, p.still = p.n, {}
                    else
                        p.still = p.still or {}
                        p.still[me] = (p.still[me] or 0) + 1
                        if p.still[me] >= 2 then
                            p.still, p.back = {}, p.back + 1
                            used += 1
                            local k = (used - 1) % 4 + 1
                            spare[k] = spare[k] or {}
                            table.insert(spare[k], p.run)
                            D.log("часть '" .. p.name .. "' была остановлена: запущена снова")
                        end
                    end
                end
            end
        end
        fn(if type(dt) == "number" and dt == dt then math.clamp(dt, 0, 0.5) else 1 / 30)
    end
    me.run = run
    vise.on_tick(run)
    if name == "screen" then -- the last one
        for i = 1, 4 do -- (there's a limit on how many a script may have)
            pcall(vise.on_tick, function(dt) for _, run in ipairs(spare[i] or {}) do run(dt) end end)
        end
    end
end
-- Measuring text is slow, and the same words get measured every frame. Once is enough.
local Draw = require("ui_kit_draw")
do
    local measure, cap = Draw.measure, Draw.cap_size
    local seen, n, tall = {}, 0, 0
    local function fresh()
        local h = if Draw.height ~= nil then Draw.width() + Draw.height() * 7 else 0
        if n > 1500 or h ~= tall then seen, n, tall = {}, 0, h end
    end
    function Draw.measure(text, size, face, tracking)
        fresh()
        local k = tostring(face) .. "|" .. tostring(size) .. "|" .. tostring(tracking) .. "|" .. text
        local w = seen[k]
        if w == nil then
            w = measure(text, size, face, tracking)
            seen[k] = w
            n += 1
        end
        return w
    end
    function Draw.cap_size(c, face)
        fresh()
        local k = "cap|" .. tostring(face) .. "|" .. tostring(c)
        local v = seen[k]
        if v == nil then
            v = cap(c, face)
            seen[k] = v
            n += 1
        end
        return v
    end
end
-- A locked door, unlocked. True once it isn't locked any more.
function D.open(ent)
    local door = N("OBJECT::_GET_DOOR_FROM_ENTITY", "h->u64", ent)
    if door == nil then return false end
    if N("OBJECT::_IS_LOCKED_DOOR", "u64->b", door) ~= true then return true end
    -- some doors are locked by the game underneath whatever anybody else says: then it takes a stronger word
    N("ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ent, false)
    for _, w in ipairs({ { 0x1, 0 }, { 0x200001, 0 }, { 0x280001, 0x80000 } }) do
        N("OBJECT::_REQUEST_SET_DOOR_FLAGS", "u64,b,i32,i32,i32->", door, true, w[1], w[2], 0)
        if N("OBJECT::_IS_LOCKED_DOOR", "u64->b", door) ~= true then return true end
    end
    return false
end
-- Your gun, wherever the job is. people: everybody of yours. Every frame: the game's own scripts keep putting it away.
local PAD = {}
for _, n in ipairs({ "AIM", "ATTACK", "DRAW_WEAPON", "TOGGLE_HOLSTER", "OPEN_WHEEL_MENU", "SELECT_ITEM_WHEEL", "RELOAD", "MELEE_ATTACK", "COVER", "SPRINT", "JUMP", "NEXT_WEAPON", "PREV_WEAPON",
    "SELECT_WEAPON_HANDGUN", "SELECT_WEAPON_SMG", "SELECT_WEAPON_AUTO_RIFLE", "SELECT_WEAPON_SHOTGUN" }) do table.insert(PAD, vise.joaat("INPUT_" .. n)) end
local FISTS = 0x5595784F
local had, had_t, said, again = nil, 9, false, 0
local function off(ped) return N("WEAPON::_IS_WEAPON_SELECTION_DISABLED_FOR_PED", "h,i32->b", ped, 0) == true end
local function held(ped)
    if N("WEAPON::GET_CURRENT_PED_WEAPON", "h,buf,i32,b->b", ped, D.box, 0, true) == true then return buffer.readu32(D.box, 0) end
    return nil
end
D.box = buffer.create(16)
D.gun = held
function D.reset() had, had_t, said, again = nil, 9, false, 0 end
function D.armed(dt, me, people, indoors)
    had_t += dt
    again = math.max(0, again - dt)
    if not off(me) then
        local g = D.gun(me)
        if g ~= nil and g ~= FISTS and g ~= 0 then had, had_t = g, 0 end
        if not indoors then return end
    else
        N("WEAPON::_ENABLE_WEAPON_SELECTION_FOR_PED", "h,b->", me, false)
        N("PLAYER::_REENABLE_PLAYER_ACTION_CATEGORIES", "->")
        if not said then
            said = true
            D.log("weapons were switched off in here: on again")
        end
        -- it was in your hand a moment ago: back in it goes
        if had ~= nil and had_t < 3 and again <= 0 then
            again = 0.5
            N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", me, had, true, 0, false, false)
        end
    end
    for _, h in ipairs(PAD) do N("PAD::ENABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end
    for _, p in ipairs(people) do if off(p) then N("WEAPON::_ENABLE_WEAPON_SELECTION_FOR_PED", "h,b->", p, false) end end
end
return D
