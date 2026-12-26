--!nonstrict
-- Dirty Work: всё что кто-то говорит, в одной маленькой подписи возле низа. По одной за раз, всегда вся строка: она
-- переносится, буквы становятся немного меньше когда её много, и она остаётся столько сколько нужно чтобы прочитать.
local UI = require("ui_kit")
local Draw = require("ui_kit_draw")
local Keys = require("dirty_work_keys")
local S = {}
S.color = { 255, 128, 190, 255 }
local queue, cur, hud = {}, nil, nil
local BOX = { 16, 16, 22, 0.62 }
local function layout(l)
    for _, cap in ipairs({ 17, 15, 13 }) do
        local size = Draw.cap_size(cap, "plain")
        local space, wide = Draw.measure(" ", size, "plain"), 720
        local lines, line = {}, { w = 0 }
        local function word(t, who)
            local w = Draw.measure(t, size, "plain")
            if line.w > 0 and line.w + space + w > wide then
                table.insert(lines, line)
                line = { w = 0 }
            end
            if line.w > 0 then line.w += space end
            table.insert(line, { t, who, line.w })
            line.w += w
        end
        if l.who ~= nil then for t in string.gmatch(l.who .. ":", "%S+") do word(t, true) end end
        for t in string.gmatch(l.text, "%S+") do word(t, false) end
        table.insert(lines, line)
        if #lines <= 2 or cap == 13 then return lines, size, cap end
    end
    return {}, 10, 10
end
local function draw(_)
    if cur == nil or UI.busy() then return end
    if cur.lines == nil then cur.lines, cur.size, cur.cap = layout(cur) end
    local step, most = cur.cap * 1.62, 0
    for _, l in ipairs(cur.lines) do most = math.max(most, l.w) end
    local h = #cur.lines * step + 14
    local top = Draw.height() - 54 - h
    Draw.rect((Draw.width() - most) / 2 - 18, top, most + 36, h, BOX)
    for i, l in ipairs(cur.lines) do
        if l.runs == nil then -- слово за словом медленно: всё в одном цвете идёт одним куском
            l.runs = {}
            local r = nil
            for _, w in ipairs(l) do
                if r ~= nil and r[2] == w[2] then r[1] ..= " " .. w[1] else r = { w[1], w[2], w[3] } table.insert(l.runs, r) end
            end
        end
        for _, w in ipairs(l.runs) do
            UI.text(w[1], (Draw.width() - l.w) / 2 + w[3], top + 9 + (i - 1) * step, { size = cur.size, capline = true, color = if w[2] then S.color else nil })
        end
    end
end
-- Сколько нужно чтобы кто-то это прочитал.
function S.time(text) return math.clamp(1.5 + #text * 0.058, 2, 9) end
function S.say(who, text, seconds, notice)
    if hud == nil then hud = UI.hud(function(dt) S.step(dt) draw(dt) end) end
    text = tostring(text)
    if cur ~= nil and cur.text == text then return end
    for _, l in ipairs(queue) do if l.text == text then return end end
    if notice then -- новости не накапливаются за разговором
        local waiting = 0
        for _, l in ipairs(queue) do if l.notice then waiting += 1 end end
        if waiting >= 4 then for i, l in ipairs(queue) do if l.notice then table.remove(queue, i) break end end end
    end
    table.insert(queue, { who = who, text = text, left = math.max(seconds or 0, S.time(text)), notice = notice })
end
function S.step(dt)
    if cur ~= nil then
        cur.left -= dt
        if cur.left <= 0 then cur = nil end
    end
    if cur == nil and #queue > 0 then cur = table.remove(queue, 1) end
end
function S.current() return cur end
function S.waiting() return #queue end
function S.clear() queue, cur = {}, nil end
function S.layout(who, text) return layout({ who = who, text = text }) end
-- Маленькая коробка в правом верхнем углу. Никогда не отрезает слово: она настолько широкая насколько её самая длинная строка, и когда это было бы слишком
-- широко буквы становятся меньше. Строки это текст, или { left, right }. below: насколько вниз от угла.
local EDGE = { 255, 105, 180, 255 }
local SOFT = { 205, 208, 216, 255 }
function S.fit(title, lines)
    local out = nil
    for _, cap in ipairs({ 13, 12, 11, 10 }) do
        local size, head = Draw.cap_size(cap, "plain"), Draw.cap_size(cap + 4, "condensed")
        local wide = Draw.measure(title, head, "condensed", 0.8)
        for _, l in ipairs(lines) do
            local w = if type(l) == "table" then Draw.measure(l[1], size, "plain") + 22 + Draw.measure(l[2], size, "plain") else Draw.measure(l, size, "plain")
            wide = math.max(wide, w)
        end
        out = { size = size, head = head, cap = cap, w = math.ceil(wide) + 34, h = math.ceil(cap + 4 + 24 + #lines * cap * 2) }
        if out.w <= 430 then break end
    end
    return out
end
function S.box(o)
    local b = { title = "", lines = {}, below = 64 }
    local look = nil
    function b.set(s, more)
        for k, v in pairs(more) do s[k] = v end
        look = nil
    end
    local function fit()
        if look == nil then look = S.fit(string.upper(tostring(b.title)), b.lines) end
        return look
    end
    function b.size(_) return fit().w, fit().h end
    b:set(o or {})
    b.hud = UI.hud(function()
        if UI.busy() or Keys.less then return end
        local f = fit()
        local x, y = Draw.width() - 48 - f.w, 48 + b.below
        Draw.rect(x, y, f.w, f.h, BOX)
        Draw.rect(x, y, 4, f.h, EDGE)
        UI.text(string.upper(tostring(b.title)), x + 17, y + 12, { size = f.head, face = "condensed", capline = true, tracking = 0.8 })
        for i, l in ipairs(b.lines) do
            local ly = y + 12 + f.cap + 4 + 12 + (i - 1) * f.cap * 2
            if type(l) == "table" then
                UI.text(l[1], x + 17, ly, { size = f.size, capline = true })
                UI.text(l[2], x + f.w - 17, ly, { size = f.size, capline = true, align = "right", color = SOFT })
            else
                UI.text(l, x + 17, ly, { size = f.size, capline = true })
            end
        end
    end)
    function b.remove(s) s.hud:remove() end
    return b
end
return S
