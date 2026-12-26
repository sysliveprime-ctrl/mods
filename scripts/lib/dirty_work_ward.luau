--!nonstrict
-- Dirty Work: огнестрельное ранение в больнице сообщается. Чаще всего они залатывают твоего напарника и на этом всё. Иногда
-- приходят детективы и садятся рядом с кроватью. Кто молчит — уходит, или сидит несколько дней за это. Кто не молчит — даёт
-- им твоё имя. Друзья никогда не делают этого.
local W = {}
W.pending, W.jail, W.day = {}, {}, 1
W.log, W.notify = function(_) end, function(_, _) end
W.on = {} -- заполняется: snitch(c), stars(n)
local function keep()
    local a, b = {}, {}
    for name, p in pairs(W.pending) do
        table.insert(a, table.concat({ name, p.place, math.floor(p.t), p.stage, p.c.will or 50, p.c.risk or 30, p.c.smart or 50, p.c.aim or 50, p.c.model or "", if p.c.friend then 1 else 0, if p.c.woman then 1 else 0, p.heat }, ";"))
    end
    for name, d in pairs(W.jail) do table.insert(b, name .. ";" .. d) end
    vise.storage.set("ward", table.concat(a, "|"))
    vise.storage.set("jail", table.concat(b, "|"))
end
function W.load()
    local a, b = vise.storage.get("ward"), vise.storage.get("jail")
    W.pending, W.jail = {}, {}
    if type(a) == "string" then
        for row in string.gmatch(a, "[^|]+") do
            local f = string.split(row, ";")
            if #f >= 12 then
                W.pending[f[1]] = { place = f[2], t = tonumber(f[3]) or 30, stage = tonumber(f[4]) or 1, heat = tonumber(f[12]) or 0,
                    c = { name = f[1], will = tonumber(f[5]), risk = tonumber(f[6]), smart = tonumber(f[7]), aim = tonumber(f[8]), model = f[9], friend = f[10] == "1", woman = f[11] == "1" } }
            end
        end
    end
    if type(b) == "string" then for name, d in string.gmatch(b, "([^;|]+);(%d+)") do W.jail[name] = tonumber(d) end end
end
-- Они донесли: теперь зависит от того кто войдёт в эту комнату. stars: насколько ты был горяч когда ты их туда сдал.
function W.add(c, place, stars)
    if c == nil or c.name == nil then return end
    W.pending[c.name] = { c = c, place = place, t = 60 + math.random(0, 50), stage = 1, heat = math.min(3, stars or 0) }
    W.log(c.name .. " в " .. place .. ", жар " .. (stars or 0))
    keep()
end
-- Почему кто-то не может прийти прямо сейчас: коротко, предложение, и для заголовка. Или nil.
function W.away(name)
    if W.pending[name] ~= nil then return { "БОЛЬНИЦА", "Всё ещё в больничной кровати. Дай пару минут.", "В Больнице" } end
    local d = W.jail[name]
    if d == nil then return nil end
    if W.day >= d then
        W.jail[name] = nil
        keep()
        return nil
    end
    local n = d - W.day
    return { "ТЮРЬМА " .. n .. "Д", "Заперт, и не сказал ни слова. Выйдет через " .. n .. (if n == 1 then " день." else " дней."), "Заперт" }
end
local save = 0
function W.tick(dt)
    if next(W.pending) == nil then return end
    save -= dt
    if save <= 0 then save = 15 keep() end
    for name, p in pairs(W.pending) do
        p.t -= dt
        if p.t <= 0 then
            local c = p.c
            local he = if c.woman then "Она" else "Он"
            if p.stage == 1 then
                -- горяч когда ты добрался, или невнимателен насчёт того что они несут: вероятейше кто-то придёт спросить
                local chance = 0.24 + p.heat * 0.1 + (if (c.smart or 50) < 50 then 0.12 else 0)
                if math.random() < chance then
                    p.stage, p.t = 2, 40 + math.random(0, 40)
                    W.notify("Копы В Больнице", "Детективы сидят у кровати " .. name .. " в " .. p.place .. ". Огнестрельное ранение, и много вопросов.")
                    W.log(name .. " допрашивается")
                else
                    W.pending[name] = nil
                    W.notify(name .. " Вышел", "Залатан, и никто ничего не спросил. Чистно. Зови следующего.")
                    W.log(name .. " выходит")
                end
            else
                W.pending[name] = nil
                local talks = if c.friend then 0 else math.clamp((78 - (c.will or 50)) / 110 + (c.risk or 30) / 250, 0.06, 0.8)
                if math.random() < talks then
                    W.notify(name .. " Заговорил", he .. " дал им твоё имя, и где ты будешь. Они идут за тобой.")
                    W.on.stars(if p.heat >= 2 then 3 else 2)
                    W.on.snitch(c)
                    W.log(name .. " заговорил")
                elseif math.random() < 0.5 then
                    local n = math.random(2, 4)
                    W.jail[name] = W.day + n
                    W.notify(name .. " Заперт", he .. " не сказал ни слова о тебе. Выйдет через " .. n .. " дней.")
                    W.log(name .. " в тюьме на " .. n .. " дней")
                else
                    W.notify(name .. " Вышел", he .. " молчал, и у них ничего не было. Вышел прямо через переднюю дверь.")
                    W.log(name .. " молчал и уходит")
                end
            end
            keep()
        end
    end
end
return W
