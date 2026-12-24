--!nonstrict
-- Dirty Work: пешком, все двигаются как одно. Собственное следование игры позволяет людям отставать далеко и начинать поздно, так что
-- у каждого есть место рядом с тобой или сразу за тобой, и идёт туда где это место скоро будет, с твоей скоростью.
local K = {}
local function N(name, sig, ...)
    local ok, a, b, c = pcall(vise.native.call, name, sig, ...)
    if ok then return a, b, c end
    return nil
end
local function where(h)
    local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, false)
    if type(x) == "number" then return x, y, z end
    return nil
end
-- Твоя правая сторона, и за тобой, в метрах.
K.SLOTS = { { 1.35, 0.5 }, { -1.35, 0.7 }, { 0.8, 2.0 }, { -0.9, 2.2 }, { 0, 3.3 }, { 1.8, 3.3 } }
local on = {} -- пед = что им было сказано в последний раз
local last = nil -- где ты был, и когда: твоя скорость из этого
function K.forget(ped) on[ped] = nil end
function K.step(player, peds, dt)
    local px, py, pz = where(player)
    if px == nil then return end
    if last == nil or last.who ~= player then last = { who = player, x = px, y = py, vx = 0, vy = 0, h = nil } end
    if dt > 0 then
        local vx, vy = (px - last.x) / dt, (py - last.y) / dt
        if vx * vx + vy * vy > 400 then vx, vy = 0, 0 end -- перемещён игрой, не пешком
        local k = math.min(1, dt * 7)
        last.vx += (vx - last.vx) * k
        last.vy += (vy - last.vy) * k
        last.x, last.y = px, py
    end
    local vx, vy = last.vx, last.vy
    local fast = math.sqrt(vx * vx + vy * vy)
    local moving = fast > 0.45
    local h = if moving then math.atan2(vy, vx) - math.pi / 2 else (last.h or N("ENTITY::GET_ENTITY_HEADING", "h->f32", player) or 0)
    if moving then last.h = h end
    local fx, fy = -math.sin(h), math.cos(h) -- впереди
    local rx, ry = fy, -fx -- справа
    local seen = {}
    for i, ped in ipairs(peds) do
        seen[ped] = true
        local o = on[ped]
        if o == nil then
            o = { t = 9, mode = "" }
            on[ped] = o
        end
        o.t += dt
        local x, y = where(ped)
        if x ~= nil then
            local s = K.SLOTS[(i - 1) % #K.SLOTS + 1]
            local sx, sy = px + rx * s[1] - fx * s[2], py + ry * s[1] - fy * s[2]
            local far = math.sqrt((sx - x) ^ 2 + (sy - y) ^ 2)
            local behind = (sx - x) * fx + (sy - y) * fy
            local go, tx, ty, blend = false, 0, 0, 1
            if moving then
                local want = fast + math.clamp(behind, -1.5, 8) * 0.9
                blend = if want < 2.7 then 1 elseif want < 6.4 then 2 else 3
                if o.blend ~= nil and blend < o.blend and o.t < 0.9 then blend = o.blend end -- без дёрганья между двумя
                local ahead = math.max(2.4, math.min(16, fast * 2.7))
                tx, ty = sx + fx * ahead, sy + fy * ahead
                local turned = o.h == nil or math.abs((h - o.h + math.pi) % (2 * math.pi) - math.pi) > 0.45
                local short = o.tx ~= nil and math.sqrt((o.tx - x) ^ 2 + (o.ty - y) ^ 2) < math.max(1.4, fast * 0.8)
                go = o.mode ~= "with" or (o.t > 0.35 and (turned or blend ~= o.blend or short)) or o.t > 2.4
                if go then o.mode, o.h = "with", h end
                N("PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", ped, math.clamp(1 + behind * 0.07, 0.86, 1.22))
                o.rate = true
            else
                if o.rate then o.rate = nil N("PED::_CLEAR_PED_MOVE_RATE_OVERRIDE", "h->", ped) end
                -- ты остановился: они тоже, рядом
                if (o.mode == "with" and o.t > 0.3) or (far > 3.2 and o.t > 2) then
                    go, tx, ty = true, sx, sy
                    blend = if far > 6 then 2 else 1
                    o.mode, o.h = "stop", nil
                end
            end
            if go then
                o.t, o.tx, o.ty, o.blend = 0, tx, ty, blend
                N("TASK::TASK_GO_TO_COORD_ANY_MEANS", "h,v3,f32,h,b,u32,f32->", ped, tx, ty, pz, blend + 0.0, string.rep("\0", 16), false, 0, -1)
            end
        end
    end
    for ped in pairs(on) do
        if not seen[ped] then
            if on[ped].rate and N("ENTITY::DOES_ENTITY_EXIST", "h->b", ped) == true then N("PED::_CLEAR_PED_MOVE_RATE_OVERRIDE", "h->", ped) end
            on[ped] = nil
        end
    end
end
return K
