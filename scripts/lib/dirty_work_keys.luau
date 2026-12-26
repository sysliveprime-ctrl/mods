--!nonstrict
-- Dirty Work: какие кнопки показаны. Клавиатура, Xbox или PlayStation, или что ты держишь прямо сейчас.
local UI = require("ui_kit")
local Draw = require("ui_kit_draw")
local Game = require("prompt_helpers")
local K = {}
K.MODES = { "АВТО", "КЛАВИАТУРА", "XBOX", "PLAYSTATION" }
K.TIPS = { "5 СЕКУНД", "ВСЕГДА", "СКРЫТА" }
K.clothes = vise.storage.get("no_clothes") ~= "1" -- ношение одежды кого ты свалил
K.less = vise.storage.get("less") == "1" -- меньше коробок на экране
K.mode, K.tip = 1, 1
do
    local a, b = tonumber(vise.storage.get("buttons") or ""), tonumber(vise.storage.get("tip") or "")
    if a ~= nil and K.MODES[a] ~= nil then K.mode = a end
    if b ~= nil and K.TIPS[b] ~= nil then K.tip = b end
end
local pad, wait = false, 0
-- Какой геймпад, для AUTO. Кнопки читаются по месту, так что каждый геймпад работает; это только выбирает картинки.
local make = "xbox"
local function pad_make()
    local all = ""
    for _, f in ipairs({ "pad_type", "pad_name" }) do
        local fn = vise.input[f]
        local ok, v = false, nil
        if type(fn) == "function" then ok, v = pcall(fn) end
        if ok and v ~= nil then all ..= " " .. string.lower(tostring(v)) end
    end
    for _, w in ipairs({ "dual", "playstation", "sony", "ps4", "ps5", "ps3" }) do if string.find(all, w, 1, true) then return "ps", all end end
    for _, w in ipairs({ "nintendo", "switch", "joy" }) do if string.find(all, w, 1, true) then return "switch", all end end
    return "xbox", all
end
K.log = function(_) end
function K.step(dt)
    wait -= dt
    if wait > 0 then return end
    wait = 0.3
    local ok, v = pcall(vise.native.call, "PAD::IS_USING_KEYBOARD_AND_MOUSE", "i32->i32", 0)
    if ok and type(v) == "number" then
        local was = pad
        pad = v == 0
        if pad and not was then
            local m, all = pad_make()
            if m ~= make or K.said == nil then K.said = true K.log("controller:" .. all .. " (" .. m .. " buttons)") end
            make = m
        end
    end
end
function K.kind()
    if K.mode == 1 then return if pad then make else "keys" end
    return if K.mode == 2 then "keys" elseif K.mode == 3 then "xbox" else "ps"
end
-- E это X / квадрат, G это Y / треугольник, T это влево на крестовине, ENTER это A / крест, BACK это B / круг.
local NAMES = {
    xbox = { TAB = "VIEW", J = "LB + D-PAD UP", AIM = "LT", K = "LB + D-PAD DOWN", B = "B", E = "X", G = "Y", T = "D-PAD LEFT", ENTER = "A", BACK = "B" },
    switch = { TAB = "MINUS", J = "L + D-PAD UP", K = "L + D-PAD DOWN", B = "A", E = "Y", G = "X", T = "D-PAD LEFT", ENTER = "B", BACK = "A", AIM = "ZL" },
    ps = { TAB = "SHARE", J = "L1 + D-PAD UP", AIM = "L2", K = "L1 + D-PAD DOWN", B = "CIRCLE", E = "SQUARE", G = "TRIANGLE", T = "D-PAD LEFT", ENTER = "CROSS", BACK = "CIRCLE" },
}
local BOARD = { J = "CTRL + J", K = "CTRL + K", AIM = "RIGHT-CLICK" }
function K.name(key)
    local list = NAMES[K.kind()] or BOARD
    return list[key] or key
end
-- «(E)» в строке текста становится чем это для тебя является.
function K.words(text)
    if type(text) ~= "string" then return text end
    text = string.gsub(text, "%((%u)%)", function(k) return "(" .. K.name(k) .. ")" end)
    return text
end
-- Сами кнопки, на экране ---------------------------------------------------------------------------
local INK, DISC, KEYCAP = { 18, 18, 22, 1 }, { 46, 48, 58, 1 }, { 246, 246, 246, 1 }
local XBOX = { X = { 50, 120, 215, 1 }, Y = { 226, 176, 32, 1 }, A = { 76, 165, 66, 1 }, B = { 206, 52, 52, 1 } }
local PS = { E = { 226, 140, 190, 1 }, G = { 92, 200, 170, 1 }, ENTER = { 130, 165, 235, 1 }, BACK = { 238, 100, 104, 1 } }
local function wide(key, h)
    if (K.kind() ~= "keys" and key ~= "TAB") or #key == 1 then return h end
    return Draw.measure(K.name(key), h * 0.6, "heavy") + h * 0.5
end
local function button(key, x, y, h)
    local kind, w = K.kind(), wide(key, h)
    if key == "B" and kind ~= "keys" then key = "BACK" end
    local cx, cy = x + w / 2, y + h / 2
    if kind == "keys" or key == "TAB" then
        key = K.name(key)
        Draw.round_rect(x, y, w, h, h * 0.2, KEYCAP)
        Draw.text(key, cx, cy - h * 0.36, { size = h * 0.66, face = "heavy", color = INK, align = "center" })
    elseif key == "T" then
        Draw.shape("circle", x, y, h, h, DISC)
        Draw.rect(cx - h * 0.08, cy - h * 0.3, h * 0.16, h * 0.6, { 150, 152, 160, 1 })
        Draw.rect(cx, cy - h * 0.08, h * 0.3, h * 0.16, { 150, 152, 160, 1 })
        Draw.rect(cx - h * 0.3, cy - h * 0.08, h * 0.3, h * 0.16, { 255, 255, 255, 1 })
    elseif kind == "xbox" or kind == "switch" then
        local n = K.name(key)
        Draw.shape("circle", x, y, h, h, if kind == "xbox" then XBOX[n] or DISC else DISC)
        Draw.text(n, cx, cy - h * 0.38, { size = h * 0.7, face = "heavy", color = KEYCAP, align = "center" })
    else
        local c, t, r = PS[key] or KEYCAP, h * 0.09, h * 0.22
        Draw.shape("circle", x, y, h, h, DISC)
        if key == "E" then
            Draw.frame(cx - r, cy - r, r * 2, r * 2, t, c)
        elseif key == "G" then
            local a, b = r * 1.15, r * 0.75
            Draw.line(cx, cy - a, cx - a, cy + b, t, c)
            Draw.line(cx, cy - a, cx + a, cy + b, t, c)
            Draw.line(cx - a, cy + b, cx + a, cy + b, t, c)
        elseif key == "ENTER" then
            Draw.line(cx - r, cy - r, cx + r, cy + r, t, c)
            Draw.line(cx - r, cy + r, cx + r, cy - r, t, c)
        else
            Draw.shape("circle", cx - r * 1.15, cy - r * 1.15, r * 2.3, r * 2.3, c)
            Draw.shape("circle", cx - r * 1.15 + t, cy - r * 1.15 + t, r * 2.3 - t * 2, r * 2.3 - t * 2, DISC)
        end
    end
    return w
end
K.button = button
-- Слова над кем-то или чем-то, с кнопками в них: «{E} УПАКОВАТЬ   {G} БРОСИТЬ».
local BOX = { 20, 20, 28, 0.86 }
function K.label(target, text, o)
    o = o or {}
    local parts = {}
    local from = 1
    while true do
        local a, b, key = string.find(text, "{(%u+)}", from)
        local before = string.match(string.sub(text, from, (a or 0) - 1), "^%s*(.-)%s*$")
        if before ~= "" then table.insert(parts, { text = before }) end
        if a == nil then break end
        table.insert(parts, { key = key })
        from = b + 1
    end
    local l = { height = o.height or 0, t = 0 }
    l.hud = UI.hud(function()
        if UI.busy() or l.off then return end
        local hk, x, y, z = UI.hooks, nil, nil, nil
        if type(target) == "table" then x, y, z = target[1], target[2], target[3]
        elseif hk.entity_pos ~= nil then x, y, z = hk.entity_pos(target) end
        if x == nil or hk.world_to_screen == nil then return end
        local sx, sy = hk.world_to_screen(x, y, z + l.height)
        if sx == nil or sy == nil then return end
        sx, sy = sx * Draw.width(), sy * Draw.height()
        local size, h, gap, w = Draw.cap_size(16, "plain"), 30, 9, 0
        for i, p in ipairs(parts) do
            w += (if p.key ~= nil then wide(p.key, h) else Draw.measure(p.text, size, "plain")) + (if i == 1 then 0 elseif p.key ~= nil then 20 else gap)
        end
        local left, top = sx - w / 2, sy - 60
        Draw.round_rect(left - 12, top, w + 24, 46, 8, BOX)
        for i, p in ipairs(parts) do
            if i > 1 then left += if p.key ~= nil then 20 else gap end
            if p.key ~= nil then left += button(p.key, left, top + 8, h)
            else
                UI.text(p.text, left, top + 15, { size = size, capline = true })
                left += Draw.measure(p.text, size, "plain")
            end
        end
    end)
    function l.remove(_) l.hud:remove() end
    return l
end
-- Что нажимать на чём-то в мире. Собственная подсказка игры выбирает свою картинку сама; как только ты
-- выбираешь кнопки сам, она наша. Само нажатие читается тем кто спросил, в любом случае.
local P = {}
K.Prompt = P
function P.on(entity, text, x, y, z)
    if K.mode == 1 and K.kind() ~= "ps" and K.kind() ~= "switch" then return Game.on(entity, text, x, y, z) end
    return K.label(entity, "{E} " .. text, { height = (z or 0) + 0.2 })
end
function P.at(x, y, z, text)
    if K.mode == 1 and K.kind() ~= "ps" and K.kind() ~= "switch" then return Game.at(x, y, z, text) end
    return K.label({ x, y, z }, "{E} " .. text, { height = 0.1 })
end
function P.pressed(id) return type(id) == "number" and Game.pressed(id) end
function P.remove(id) if type(id) == "table" then id:remove() elseif id then Game.remove(id) end end
-- В приложении -------------------------------------------------------------------------------------------------------
-- Низ страницы: что делают две кнопки.
function K.foot(Phone, text, c)
    Phone.rect(12, 594, 336, 1.5, c.line)
    local a = string.match(text, "ENTER%s+([%l%u][%l%u ]-)%s+BACKSPACE") or (if string.find(text, "ENTER", 1, true) then "открыть" else nil)
    local b = string.match(text, "BACKSPACE%s+([%l%u]+)") or "назад"
    local kind = K.kind()
    local function one(x, key, word)
        if kind == "keys" then
            local cap = if key == "ENTER" then "ENTER" else "BACKSPACE"
            local w = if key == "ENTER" then 50 else 82
            Phone.round(x, 603, w, 22, c.white, 4)
            Phone.text(x + w / 2, 603, cap, { 18, 18, 22 }, 19, "center")
            Phone.text(x + w + 8, 602, word, c.ink, 22, nil, 90)
        else
            if kind ~= "ps" then
                Phone.icon(11, x, 603, 22, if kind == "switch" then { 62, 64, 76 } elseif key == "ENTER" then { 70, 160, 60 } else { 200, 40, 44 })
                Phone.text(x + 11, 602, K.name(key), c.white, 22, "center")
            else
                Phone.icon(11, x, 603, 22, { 62, 64, 76 })
                if key == "ENTER" then
                    Phone.text(x + 11, 601, "X", { 140, 175, 245 }, 24, "center")
                else
                    Phone.icon(11, x + 5, 608, 12, { 245, 105, 110 })
                    Phone.icon(11, x + 7.5, 610.5, 7, { 62, 64, 76 })
                end
            end
            Phone.text(x + 30, 602, word, c.ink, 22, nil, 110)
        end
    end
    if a ~= nil then
        one(34, "ENTER", a)
        one(if kind == "keys" then 178 else 210, "BACK", b)
    else
        one(120, "BACK", b)
    end
end
-- НАСТРОЙКИ. u: голова, строка, подвал, перенос текста и цвета приложения; go открывает другую страницу.
function K.page(u, Phone, c)
    u.head("НАСТРОЙКИ")
    u.row(96, 30, "ЗНАЧКИ КНОПОК", K.MODES[K.mode], function()
        K.mode = K.mode % #K.MODES + 1
        vise.storage.set("buttons", tostring(K.mode))
    end)
    local function flip(name, field) return function()
        K[field] = not K[field]
        vise.storage.set(name, if (name == "less") == K[field] then "1" else "0")
    end end
    u.row(129, 30, "ТЬ ОДЕЖДУ", if K.clothes then "ВКЛ" else "ВЫКЛ", flip("no_clothes", "clothes"))
    u.row(162, 30, "ПОДСКАЗКА ОДЕЖДЫ", if K.clothes then K.TIPS[K.tip] else "ВЫКЛ", function()
        K.tip = K.tip % #K.TIPS + 1
        vise.storage.set("tip", tostring(K.tip))
    end)
    u.row(195, 30, "НА ЭКРАНЕ", if K.less then "МЕНЬШЕ" else "ВСЁ", flip("less", "less"))
    u.row(228, 30, "ЭТО ПРИЛОЖЕНИЕ", if u.flat() then "РЯДОМ С ТОБОЙ" else "НА ТЕЛЕФОНЕ", u.flip)
    u.row(261, 30, "МОИ ЦВЕТА", u.theme, u.colors)
    u.row(294, 30, "МОЙ ПРОГРЕСС", nil, u.progress)
    local y = 332
    Phone.rect(12, y, 336, 1.5, c.line)
    local say = ({ "Какие кнопки показаны. AUTO переключается само: клавиатура, Xbox, PlayStation или геймпад Switch.",
        "Ношение одежды кого ты свалил. ВЫКЛ: без маскировок, и ничего о них на экране.",
        "Слова об чьей-то одежде. Скрыто или нет, " .. K.name("T") .. " всё равно делает это. Держи для своей.",
        "МЕНЬШЕ: без списка банды и без коробки дела. Ты всё равно слышишь от своих людей, и всё равно видишь что делать дальше.",
        "Где это приложение показывается: на телефоне в руке, или рядом с тобой. F8 делает то же.",
        "Облик этого приложения.", "Начать заново, или вернуться к более раннему моменту: для когда ты загружаешь старое сохранение." })[u.sel()] or ""
    y += 10
    for _, line in ipairs(Phone.wrap(say, 326, 20)) do
        Phone.text(16, y, line, c.dim, 20)
        y += 22
    end
    y = 446
    for _, l in ipairs({ { K.name("E"), "ИСПОЛЬЗОВАТЬ, УПАКОВАТЬ, ЕХАТЬ С" }, { K.name("G"), "ПОНЕСТИ НАПАРНИКА" }, { "ДЕРЖАТЬ " .. K.name("B"), "ЗAKОНЧИТЬ ИХ МУЧЕНИЯ" }, { K.name("T"), "НАДЕТЬ ОДЕЖДУ" }, { K.name("TAB"), "ВЗЯТЬ ПУШКУ ДОМА" }, { K.name("J"), "ОТКРЫТЬ ЭТО ПРИЛОЖЕНИЕ" }, { K.name("K"), "ТВОИ ВОДИТЕЛИ" } }) do
        if l[2] ~= "НАДЕТЬ ОДЕЖДУ" or K.clothes then
            Phone.text(16, y, l[1], c.hot, 20)
            Phone.text(344, y, l[2], c.ink, 20, "right")
            y += 21
        end
    end
    u.foot("ENTER изменить  BACKSPACE назад")
end
return K
