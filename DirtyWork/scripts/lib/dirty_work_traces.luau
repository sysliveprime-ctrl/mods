--!nonstrict
-- Dirty Work: что носит твой напарник, и что это о тебе говорит когда они мертвы. Умные оставляют телефон дома
-- и носят перчатки. Другие приносят вещи, которые ведут полицию прямо к тебе, если сначала не обыщешь тело.
local UI = require("ui_kit")
local Keys = require("dirty_work_keys")
local Prompt = Keys.Prompt
local WorldNav = require("world_nav")
local T = {}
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
T.log = function(_) end
T.notify = function(_, _) end
T.CLEVER = 80 -- отсюда они никогда не промазывают
-- { что это, насколько сильно указывает на тебя (процент), что полиция из этого сделает }
local THINGS = {
    phone = { "телефон", 45, "твои тексты на телефоне" },
    prints = { "пушка с отпечатками", 25, "отпечатки на пушке вывели на людей, которых ты знаешь" },
    note = { "записка с адресом", 30, "адрес был записан, с твоим номером под ним" },
    photo = { "фото цели", 30, "в кармане было фото цели" },
    list = { "список кто сколько получает", 40, "твоё имя в списке кто сколько получает" },
    receipt = { "чек за сегодня", 20, "чек вывел их на камеру с вами обоими" },
}
T.THINGS = THINGS
-- Что человек приносит с собой, раз на дело. shop: ты подобрал их в магазине.
function T.pack(smart, shop)
    local kit = { smart = smart, gloves = true, items = {} }
    if smart >= T.CLEVER then return kit end
    local careless = (T.CLEVER - smart) / T.CLEVER -- 0 до 1
    kit.gloves = math.random() > 0.25 + careless * 0.7
    if not kit.gloves then table.insert(kit.items, "prints") end
    if math.random() < 0.2 + careless * 0.75 then table.insert(kit.items, "phone") end
    if math.random() < 0.05 + careless * 0.6 then
        local other = { "note", "photo", "list" }
        table.insert(kit.items, other[math.random(#other)])
    end
    if shop and math.random() < 0.1 + careless * 0.5 then table.insert(kit.items, "receipt") end
    return kit
end
function T.word(smart) return if smart >= T.CLEVER then "ОСТОРОЖНЫЙ" elseif smart >= 55 then "НОРМАЛЬНЫЙ" elseif smart >= 35 then "СЛАБЫЙ" else "БЕЗУМНЫЙ" end
-- Насколько хорошо они стреляют благодаря этому.
function T.aim(base, smart) return math.clamp(math.floor(base + (smart - 55) * 0.35 + 0.5), 12, 95) end
-- Что их выдаёт когда они присоединяются к тебе, если слушаешь.
function T.hint(kit)
    if kit.smart >= T.CLEVER then return "Перчатки надеты, телефон дома. Пошли." end
    if table.find(kit.items, "phone") ~= nil then return "Телефон без звука, не волнуйся. Пошли." end
    if table.find(kit.items, "note") ~= nil then return "Я записал адрес чтобы не забыть. Пошли." end
    if not kit.gloves then return "Перчатки? В такую жару? Пошли." end
    return "Я готов. Пошли."
end

T.kits = {} -- ped = { name, kit }
function T.wear(ped, name, kit) T.kits[ped] = { name = name, kit = kit } end
local bodies, cases = {}, {}
T.bodies, T.cases = bodies, cases
-- Они мертвы.
function T.fell(ped, name)
    for _, b in ipairs(bodies) do if b.ped == ped then return end end
    local k = T.kits[ped]
    T.kits[ped] = nil
    if k == nil then return end
    local x, y = where(ped)
    table.insert(bodies, { ped = ped, name = name or k.name, kit = k.kit, x = x or 0, y = y or 0, t = 0 })
    T.log(string.format("%s оставлен: %s", name or k.name, if #k.kit.items == 0 then "ничего" else table.concat(k.kit.items, ", ")))
end
local prompt, on = nil, nil
local function clear()
    if prompt ~= nil then Prompt.remove(prompt) end
    prompt, on = nil, nil
end
T.clear = clear
local function sum(kit)
    local n = 0
    for _, i in ipairs(kit.items) do n += THINGS[i][2] end
    return math.min(95, n)
end
T.sum = sum
local function names(kit)
    local out = {}
    for _, i in ipairs(kit.items) do table.insert(out, THINGS[i][1]) end
    return if #out == 1 then out[1] else table.concat(out, ", ", 1, #out - 1) .. " и " .. out[#out]
end
-- Ты ведь оставил их там: рано или поздно кто-нибудь найдёт тело.
local function left(b)
    if b.done then return end
    table.insert(cases, { name = b.name, kit = b.kit, t = 70 + math.random() * 110 })
    T.log(b.name .. " оставлен без обыска")
end
local LOOT = "gameplay@interaction_ped@loot@crouch_stance_left@rh"
local busy = nil
function T.busy() return busy ~= nil end
-- Одно движение за другим: к ним, на корточки, руки в карманы, и снова встать. Руки
-- накладываются поверх приседа, так что ничего никогда не поднимает тебя с земли.
local function low(me)
    local i = N("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", me, vise.joaat("skel_head"))
    if type(i) ~= "number" or i < 0 then return false end
    local _, _, z = N("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", "h,i32->v3", me, i)
    local _, _, at = where(me)
    return type(z) == "number" and at ~= nil and z - at < 0.3
end
local function search(b, me)
    clear()
    busy = { b = b, t = 0, step = "go", was = low(me) }
    pcall(vise.anim.request_dict, LOOT)
    N("WEAPON::SET_CURRENT_PED_WEAPON", "h,u32,b,i32,b,b->", me, 0x5595784F, false, 0, false, false)
    local px, py, pz = where(me)
    local x, y = where(b.ped)
    if px == nil or x == nil then return end
    local far = math.max(0.01, WorldNav.dist2d(px, py, x, y))
    if far > 1.05 then
        busy.x, busy.y = x + (px - x) / far * 0.8, y + (py - y) / far * 0.8
        N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", me, busy.x, busy.y, pz, 1.0, string.rep("\0", 16), false, 0, -1)
    end
end
local function search_step(dt, me)
    local s = busy
    s.t += dt
    local function next_step(name) s.step, s.t = name, 0 end
    if N("ENTITY::IS_ENTITY_DEAD", "h->b", me) == true then busy = nil return end
    if s.step == "go" then
        local x, y = where(me)
        if s.x == nil or s.t > 2.2 or (x ~= nil and WorldNav.dist2d(x, y, s.x, s.y) < 0.3) then
            next_step("face")
            N("TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", me, s.b.ped, 700)
        end
    elseif s.step == "face" and s.t > 0.7 then
        next_step("down")
        if not s.was then N("TASK::TASK_SET_CROUCH_MOVEMENT", "h,i32,b->", me, 1, true) end
    elseif s.step == "down" and s.t > (if s.was then 0.1 else 0.7) then
        next_step("hands")
        pcall(vise.anim.play, me, LOOT, "loot_close_0", { rate = 0.9, blend_in = 0.45, blend_out = 0.45, auto_request = true, upper_body = true, secondary = true })
    elseif s.step == "hands" and s.t > 2 then
        next_step("up")
        pcall(vise.anim.stop, me, LOOT, "loot_close_0", 0.45)
    elseif s.step == "up" and s.t > 0.45 then
        if not s.was then N("TASK::TASK_SET_CROUCH_MOVEMENT", "h,i32,b->", me, 0, false) end
        busy = nil
        local b = s.b
        b.done = true
        if #b.kit.items == 0 then
            T.notify("Обыскал " .. b.name, if b.kit.smart >= T.CLEVER then "Перчатки надеты, без телефона, ничего. Профессионал. Ничто не ведёт к тебе." else "Ничто, что ведёт к тебе.")
        else
            T.notify("Обыскал " .. b.name, "Ты забрал " .. names(b.kit) .. ". Теперь ничего не ведёт к тебе.")
        end
        T.log("обыскал " .. b.name)
    end
end
-- свободно: больше ничего не происходит с этой кнопкой.
function T.tick(dt, me, free)
    for i = #cases, 1, -1 do
        local c = cases[i]
        c.t -= dt
        if c.t <= 0 then
            table.remove(cases, i)
            if math.random() * 100 < sum(c.kit) then
                local worst = c.kit.items[1]
                for _, it in ipairs(c.kit.items) do if THINGS[it][2] > THINGS[worst][2] then worst = it end end
                T.notify("Выследили тебя", "Полиция нашла тело " .. c.name .. ", и " .. THINGS[worst][3] .. ". Они ищут тебя.")
                T.log("выследил через " .. c.name .. ": " .. worst)
                local stars = if #c.kit.items >= 3 then 3 else 2
                if (N("PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", me) or 0) < stars then N("PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32->", me, stars) end
            else
                T.notify("Нет зацепок", "Полиция нашла тело " .. c.name .. ". " .. (if #c.kit.items == 0 then "Ничто на нём не указывает на тебя." else "Они пропустили то, что было на нём. Тебе повезло."))
            end
        end
    end
    if busy ~= nil then search_step(dt, me) return end
    if #bodies == 0 then return end
    local px, py, pz = where(me)
    if px == nil then return end
    local close, least = nil, 2.6
    for i = #bodies, 1, -1 do
        local b = bodies[i]
        b.t += dt
        local x, y, z = nil, nil, nil
        if there(b.ped) then x, y, z = where(b.ped) end
        if x ~= nil then b.x, b.y = x, y end
        if b.done or x == nil or WorldNav.dist2d(px, py, b.x, b.y) > 140 then
            left(b)
            table.remove(bodies, i)
            if on == b.ped then clear() end
        else
            local far = WorldNav.dist3d(px, py, pz, x, y, z)
            if far < least then close, least = b, far end
        end
    end
    if close == nil or not free or UI.busy() or N("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", me, false, false, false) == true then clear() return end
    if on ~= close.ped then
        clear()
        on = close.ped
        prompt = Prompt.on(close.ped, "ОБЫСКАТЬ " .. close.name, 0, 0, 0.3)
    end
    if (prompt ~= nil and Prompt.pressed(prompt)) or vise.input.just_pressed("E") or vise.input.pad_just_pressed("X") then search(close, me) end
end
return T
