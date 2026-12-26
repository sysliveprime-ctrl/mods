-- rubber-bullets/lib/rubber_sweep.luau
-- Память перебора сущностей. Нативов нет.
-- Перебор идёт по сетке точек вокруг игрока (rubber_game.sweep_*), за тик обходится
-- только доля точек. Найденное копится здесь и живёт keep_s секунд после последнего
-- раза, когда сущность попадалась.

local Sweep = {}

function Sweep.new()
    return { vehicles = {}, peds = {} }
end

-- kind — "vehicles" или "peds". front — приоритет: такие хэндлы идут в списке первыми.
function Sweep.touch(s, kind, h, now_s, front)
    if h == nil or type(now_s) ~= "number" then return false end
    local t = s[kind]
    local rec = t[h]
    if rec == nil then
        rec = { last_s = now_s, front = false }
        t[h] = rec
    end
    rec.last_s = now_s
    if front then rec.front = true end
    return true
end

-- Хэндлы, которые встречались не дольше keep_s секунд назад, не больше max_count.
-- Сначала приоритетные, потом самые свежие. Забытые удаляются из памяти.
function Sweep.list(s, kind, now_s, keep_s, max_count)
    local out = {}
    local t = s[kind]
    local front = {}
    local rest = {}
    for h, rec in pairs(t) do
        if now_s - rec.last_s > keep_s then
            t[h] = nil
        elseif rec.front then
            table.insert(front, { h = h, last_s = rec.last_s })
        else
            table.insert(rest, { h = h, last_s = rec.last_s })
        end
    end
    local function fresh(a, b) return a.last_s > b.last_s end
    table.sort(front, fresh)
    table.sort(rest, fresh)
    local cap = max_count or 8
    for _, group in ipairs({ front, rest }) do
        for _, rec in ipairs(group) do
            if #out >= cap then return out end
            table.insert(out, rec.h)
        end
    end
    return out
end

function Sweep.clear(s, kind)
    s[kind] = {}
end

return Sweep
