--!nonstrict
-- Dirty Work: твой прогресс здесь. Хранится отдельно от собственных сохранений игры, так что после загрузки старого сохранения можно
-- вернуть это к тому же моменту, или начать заново с нуля.
local S = {}
local NUM = { "jobs", "earned", "kills", "owed", "failed", "best", "story", "ghosts", "day", "betrayed" }
local TXT = { "turf", "recent", "product", "snitches", "grown", "hurt", "roster", "resting", "grudges", "ward", "jail", "houses", "homestash", "racks" }
local MOST = 12
S.points = {}
S.armed = nil -- строка которая была нажата один раз
local function clean(v) return (string.gsub(tostring(v), "[\t\n]", " ")) end
local function load()
    S.points = {}
    local raw = vise.storage.get("points")
    if type(raw) ~= "string" then return end
    for line in string.gmatch(raw, "[^\n]+") do
        local p = {}
        for k, v in string.gmatch(line, "(%w+)=([^\t]*)") do p[k] = v end
        if p.jobs ~= nil then table.insert(S.points, p) end
    end
end
load()
local function keep()
    local out = {}
    for _, p in ipairs(S.points) do
        local l = {}
        for k, v in pairs(p) do table.insert(l, k .. "=" .. clean(v)) end
        table.insert(out, table.concat(l, "\t"))
    end
    vise.storage.set("points", table.concat(out, "\n"))
end
-- Как дела прямо сейчас, новые первыми. Вызывается после дела, когда всё сохранено.
function S.mark(name)
    local p = { name = name or "" }
    for _, k in ipairs(NUM) do p[k] = tostring(math.floor(tonumber(vise.storage.get(k)) or 0)) end
    for _, k in ipairs(TXT) do p[k] = tostring(vise.storage.get(k) or "") end
    local last = S.points[1]
    if last ~= nil and last.jobs == p.jobs and last.earned == p.earned and last.failed == p.failed then return end
    table.insert(S.points, 1, p)
    while #S.points > MOST do table.remove(S.points) end
    keep()
end
-- Пишет момент обратно (nil: ещё ничего не сделано). Что было после него — забыто.
function S.back(i)
    local p = if i ~= nil then S.points[i] else {}
    if p == nil then return false end
    for _, k in ipairs(NUM) do vise.storage.set(k, tonumber(p[k]) or 0) end
    for _, k in ipairs(TXT) do vise.storage.set(k, p[k] or "") end
    if i == nil then S.points = {} else for _ = 1, i - 1 do table.remove(S.points, 1) end end
    keep()
    return true
end
S.money = function(n)
    local s = tostring(math.floor(tonumber(n) or 0))
    local out = ""
    while #s > 3 do out, s = "," .. string.sub(s, -3) .. out, string.sub(s, 1, -4) end
    return "$" .. s .. out
end
-- Страница. u: голова, строка, подвал, sel, busy(), again()
function S.page(u, Phone, c)
    if S.sel ~= u.sel() then S.sel, S.armed = u.sel(), nil end -- сдвинулся
    u.head("МОЙ ПРОГРЕСС")
    local y = 96
    local function twice(key, act) return function()
        if u.busy() then return end
        if S.armed ~= key then S.armed = key return end
        S.armed = nil
        act()
        u.again()
    end end
    u.row(y, 34, if S.armed == "new" then "НАЖМИ СНОВА: НАЧАТЬ ЗАНОВО" else "НАЧАТЬ ЗАНОВО", nil, twice("new", function() S.back(nil) end))
    y += 44
    Phone.text(16, y, if #S.points > 0 then "ИЛИ ВЕРНУТЬСЯ К:" else "Пока нет более ранних моментов. Есть один после каждого дела.", c.ink, 18)
    y += 26
    for i, p in ipairs(S.points) do
        if i > 9 then break end
        local on = S.armed == "p" .. i
        u.row(y, 32, if on then "НАЖМИ СНОВА ЧТОБЫ ВЕРНУТЬСЯ" else (if i == 1 then "СЕЙЧАС: " else "") .. "ДЕНЬ " .. math.max(1, tonumber(p.day) or 1) .. ", " .. p.jobs .. (if p.jobs == "1" then " ДЕЛО" else " ДЕЛ"),
            if on then nil else S.money(p.earned), twice("p" .. i, function() S.back(i) end))
        y += 35
    end
    y += 6
    Phone.rect(12, y, 336, 1.5, c.line)
    y += 10
    local say = if u.busy() then "Сначала закончи дело на котором ты." else "Это сохранено отдельно от игры. Загрузил старое сохранение? Вернись к тому же количеству дел здесь. Твоя наличка в игре не меняется."
    for _, line in ipairs(Phone.wrap(say, 326, 19)) do
        Phone.text(16, y, line, c.dim, 19)
        y += 21
    end
    u.foot("ENTER выбрать  BACKSPACE назад")
end
return S
