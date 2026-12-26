--!nonstrict
-- Dirty Work: a terminal-style page on the real screen of the phone in the player's hand.
-- The page is painted on a picture of its own, and the phone's model shows that picture as its screen, the way the
-- game shows its own apps: it is part of the phone, so it can't slide or shake, and fingers and light fall over it.
-- Font: Saira Extra Condensed (SIL Open Font License 1.1), The Saira Project Authors.
local P = {}

P.W, P.H = 360, 640 -- the page's own units
local SPRITE = "0x9F47B86CD5A28148" -- GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV
local SIG = "u64,u32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->"
local NAME = "dirty_work_letters"
local CELL_W, CELL_H, COLS, SHEET = 52, 104, 19, 1024
local RUSSIAN = true -- true: кириллица из letters_rus.png, остальное из оригинального letters.png
local CYR_Y = { [0] = 0, 104, 208, 312 } -- в русском листе кириллица сверху: ряды 0..3
local MAX = 760
local TRACK = 0.004 -- a little air between letters
local WIDE = { 0.137, 0.188, 0.277, 0.414, 0.316, 0.442, 0.401, 0.153, 0.215, 0.215, 0.344, 0.398, 0.18, 0.241, 0.18, 0.247, 0.354, 0.226, 0.329, 0.315, 0.346, 0.329, 0.347, 0.305, 0.357, 0.347, 0.18, 0.18, 0.399, 0.398, 0.399, 0.286, 0.442, 0.37, 0.362, 0.285, 0.367, 0.307, 0.287, 0.358, 0.386, 0.18, 0.204, 0.359, 0.274, 0.442, 0.388, 0.376, 0.35, 0.376, 0.368, 0.324, 0.306, 0.377, 0.349, 0.442, 0.366, 0.333, 0.315, 0.218, 0.247, 0.218, 0.336, 0.291, 0.116, 0.326, 0.345, 0.262, 0.345, 0.326, 0.226, 0.345, 0.347, 0.162, 0.162, 0.321, 0.162, 0.442, 0.347, 0.336, 0.345, 0.345, 0.232, 0.281, 0.22, 0.347, 0.316, 0.442, 0.319, 0.347, 0.289, 0.237, 0.184, 0.237, 0.381 } -- how far each letter goes, from the space on

local key, hash, asked = nil, 0, 0
local items, bg = {}, { 1, 1, 1 }

P.log = function(_) end
P.why = nil -- what went wrong with the pictures, if anything
local ckey, chash = nil, 0 -- вторая текстура: только кириллица
function P.ready()
    if key ~= nil then return true end
    asked -= 1
    if asked > 0 then return false end
    asked = 60
    local ok, k, why = pcall(vise.gameui.picture_load, "dirty_work/letters.png", NAME)
    if not (ok and type(k) == "string") then
        local said = "the page's letters won't load: " .. tostring(if ok then why else k)
        if said ~= P.why then P.why = said P.log(said) end
    end
    if ok and type(k) == "string" then
        key, hash = k, vise.joaat(NAME)
        if RUSSIAN then
            local ok2, k2 = pcall(vise.gameui.picture_load, "dirty_work/letters_rus.png", NAME .. "_rus")
            if ok2 and type(k2) == "string" then ckey, chash = k2, vise.joaat(NAME .. "_rus") end
        end
        return true
    end
    return false
end

-- A phone screen glows, so the game shows colours on it lighter than they are: they're darkened to come out right.
local deep = {}
local function tone(c)
    local d = deep[c]
    if d == nil then
        d = { 0, 0, 0, c[4] or 255 }
        for i = 1, 3 do d[i] = math.floor(255 * (c[i] / 255) ^ 2.2 + 0.5) end
        deep[c] = d
    end
    return d
end
-- A colour was changed from the inside: work it out again.
function P.retone() deep = {} end
-- Building a page: P.clear(), then P.rect / P.text / P.icon; it stays until the next P.clear().
function P.clear(color)
    items = {}
    if color ~= nil then bg = tone(color) end
end
local function add(x, y, w, h, c, u1, v1, u2, v2, sheet)
    if #items < MAX then
        table.insert(items, { x + w / 2, y + h / 2, w, h, tone(c), u1, v1, u2, v2, sheet })
    end
end
function P.rect(x, y, w, h, c)
    add(x, y, w, h, c, 0.95, 0.95, 0.98, 0.98)
end
-- A bar with round corners: four quarters of a disc and the rest in between.
function P.round(x, y, w, h, c, radius)
    local k = math.min(radius or 6, h / 2, w / 2)
    local u0, v0, half = (11 % 8) * 128 / SHEET, (640 + 128) / SHEET, 64 / SHEET
    add(x, y, k, k, c, u0, v0, u0 + half, v0 + half)
    add(x + w - k, y, k, k, c, u0 + half, v0, u0 + half * 2, v0 + half)
    add(x, y + h - k, k, k, c, u0, v0 + half, u0 + half, v0 + half * 2)
    add(x + w - k, y + h - k, k, k, c, u0 + half, v0 + half, u0 + half * 2, v0 + half * 2)
    P.rect(x + k - 0.3, y, w - 2 * k + 0.6, h, c)
    P.rect(x, y + k - 0.3, k, h - 2 * k + 0.6, c)
    P.rect(x + w - k, y + k - 0.3, k, h - 2 * k + 0.6, c)
end
function P.icon(n, x, y, size, c)
    local u, v = (n % 8) * 128 / SHEET, (640 + math.floor(n / 8) * 128) / SHEET
    add(x, y, size, size, c, u, v, u + 128 / SHEET, v + 128 / SHEET)
end
-- A person, built up from pieces: figure pieces are a 256 x 512 cell, head pieces a smaller one over the head.
local PEOPLE = "dirty_work_people"
local people, people_asked = nil, 0
function P.person(x, y, h, pieces)
    if people == nil then
        people_asked -= 1
        if people_asked <= 0 then
            people_asked = 30
            local ok, k = pcall(vise.gameui.picture_load, "dirty_work/people.png", PEOPLE)
            if ok and type(k) == "string" then people = { k, vise.joaat(PEOPLE) } end
        end
        if people == nil then return false end
    end
    local s = h / 512
    for _, q in ipairs(pieces) do
        if q.head ~= nil then
            local u, v = (q.head % 8) / 8, 0.75 + math.floor(q.head / 8) / 8
            add(x + 72 * s, y + 8 * s, 112 * s, 112 * s, q.c, u + 0.0005, v + 0.0005, u + 0.1245, v + 0.1245, people)
        else
            local u, v = (q.body % 8) / 8, math.floor(q.body / 8) / 4
            add(x, y, 256 * s, 512 * s, q.c, u + 0.0005, v + 0.0005, u + 0.1245, v + 0.2495, people)
        end
    end
    return true
end
-- The small sizes come out a little bigger: this lettering is narrow. Accents are left off, the sheet hasn't got them.
local function real(size) return if size <= 21 then size * 1.12 else size end
local PLAIN = { ["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ñ"] = "n", ["ü"] = "u", ["ç"] = "c", ["Ç"] = "C", ["à"] = "a", ["â"] = "a", ["ã"] = "a", ["è"] = "e", ["ê"] = "e", ["ô"] = "o", ["ö"] = "o", ["ä"] = "a", ["î"] = "i", ["Á"] = "A", ["É"] = "E", ["Í"] = "I", ["Ó"] = "O", ["Ú"] = "U", ["Ñ"] = "N", ["’"] = "'", ["–"] = "-", ["—"] = "-" }
local function plain(text)
    text = tostring(text)
    if string.find(text, "[\128-\255]") == nil then return text end
    for a, b in pairs(PLAIN) do text = string.gsub(text, a, b) end
    return text
end
-- Cyrillic lives on the sheet after the icons: rows at 1024, 1128, 1232, 1336. Letters are UTF-8.
local CYR = { ["А"] = 0, ["Б"] = 1, ["В"] = 2, ["Г"] = 3, ["Д"] = 4, ["Е"] = 5, ["Ж"] = 6, ["З"] = 7, ["И"] = 8, ["Й"] = 9, ["К"] = 10, ["Л"] = 11, ["М"] = 12, ["Н"] = 13, ["О"] = 14, ["П"] = 15, ["Р"] = 16, ["С"] = 17, ["Т"] = 18, ["У"] = 19, ["Ф"] = 20, ["Х"] = 21, ["Ц"] = 22, ["Ч"] = 23, ["Ш"] = 24, ["Щ"] = 25, ["Ъ"] = 26, ["Ы"] = 27, ["Ь"] = 28, ["Э"] = 29, ["Ю"] = 30, ["Я"] = 31, ["Ё"] = 32, ["а"] = 33, ["б"] = 34, ["в"] = 35, ["г"] = 36, ["д"] = 37, ["е"] = 38, ["ж"] = 39, ["з"] = 40, ["и"] = 41, ["й"] = 42, ["к"] = 43, ["л"] = 44, ["м"] = 45, ["н"] = 46, ["о"] = 47, ["п"] = 48, ["р"] = 49, ["с"] = 50, ["т"] = 51, ["у"] = 52, ["ф"] = 53, ["х"] = 54, ["ц"] = 55, ["ч"] = 56, ["ш"] = 57, ["щ"] = 58, ["ъ"] = 59, ["ы"] = 60, ["ь"] = 61, ["э"] = 62, ["ю"] = 63, ["я"] = 64, ["ё"] = 65 }
local CYR_W = { ["А"] = 0.506, ["Б"] = 0.477, ["В"] = 0.486, ["Г"] = 0.467, ["Д"] = 0.506, ["Е"] = 0.486, ["Ж"] = 0.506, ["З"] = 0.467, ["И"] = 0.467, ["Й"] = 0.467, ["К"] = 0.496, ["Л"] = 0.477, ["М"] = 0.477, ["Н"] = 0.477, ["О"] = 0.486, ["П"] = 0.467, ["Р"] = 0.486, ["С"] = 0.477, ["Т"] = 0.486, ["У"] = 0.506, ["Ф"] = 0.486, ["Х"] = 0.506, ["Ц"] = 0.506, ["Ч"] = 0.467, ["Ш"] = 0.486, ["Щ"] = 0.506, ["Ъ"] = 0.496, ["Ы"] = 0.477, ["Ь"] = 0.477, ["Э"] = 0.457, ["Ю"] = 0.496, ["Я"] = 0.467, ["Ё"] = 0.486, ["а"] = 0.443, ["б"] = 0.467, ["в"] = 0.467, ["г"] = 0.434, ["д"] = 0.496, ["е"] = 0.457, ["ж"] = 0.506, ["з"] = 0.443, ["и"] = 0.467, ["й"] = 0.467, ["к"] = 0.486, ["л"] = 0.467, ["м"] = 0.477, ["н"] = 0.457, ["о"] = 0.457, ["п"] = 0.457, ["р"] = 0.477, ["с"] = 0.448, ["т"] = 0.457, ["у"] = 0.477, ["ф"] = 0.486, ["х"] = 0.477, ["ц"] = 0.486, ["ч"] = 0.448, ["ш"] = 0.477, ["щ"] = 0.506, ["ъ"] = 0.486, ["ы"] = 0.477, ["ь"] = 0.457, ["э"] = 0.434, ["ю"] = 0.486, ["я"] = 0.457, ["ё"] = 0.457 }
local function chars(text) -- the letters of a UTF-8 string, one by one
    local t, i, out = tostring(text), 1, {}
    while i <= #t do
        local b = string.byte(t, i)
        local n = if b < 128 then 1 elseif b >= 192 and b < 224 then 2 elseif b >= 224 and b < 240 then 3 else 4
        table.insert(out, string.sub(t, i, i + n - 1))
        i += n
    end
    return out
end
local function cyr_uv(L)
    local k = CYR[L]
    if k == nil then return nil end
    local row = math.floor(k / COLS)
    return (k % COLS) * CELL_W / SHEET, CYR_Y[row] / SHEET
end
function P.width(text, size)
    local w = 0
    for _, L in ipairs(chars(text)) do
        local b = string.byte(L)
        if b >= 128 then w += (CYR_W[L] or 0.7) + TRACK else w += (WIDE[b - 31] or 0.2) + TRACK end
    end
    return w * (size or 20)
end
-- size is the line's height in page units. most: made smaller when it would get wider than that. Returns the width used.
function P.text(x, y, text, c, size, align, most)
    size = size or 20
    y -= (real(size) - size) / 2
    size = real(size)
    text = plain(text)
    local w = P.width(text, size)
    if most ~= nil and w > most then
        y += size * (1 - most / w) / 2
        size *= most / w
        w = most
    end
    if align == "right" then x -= w elseif align == "center" then x -= w / 2 end
    for _, L in ipairs(chars(text)) do
        local b = string.byte(L)
        if b >= 128 and ckey ~= nil then
            local u, v = cyr_uv(L)
            if u ~= nil then
                add(x - 2 / CELL_H * size, y, size * 0.5, size, c, u, v, u + CELL_W / SHEET, v + CELL_H / SHEET, { ckey, chash })
            end
        elseif b > 32 and b < 127 then
            local k = b - 32
            local u, v = (k % COLS) * CELL_W / SHEET, math.floor(k / COLS) * CELL_H / SHEET
            add(x - 2 / CELL_H * size, y, size * 0.5, size, c, u, v, u + CELL_W / SHEET, v + CELL_H / SHEET)
        end
        if b >= 128 then x += ((CYR_W[L] or 0.7) + TRACK) * size else x += ((WIDE[b - 31] or 0.2) + TRACK) * size end
    end
    return w
end
function P.wrap(text, width, size)
    local lines, line = {}, ""
    for word in string.gmatch(text, "%S+") do
        local more = if line == "" then word else line .. " " .. word
        if line ~= "" and P.width(plain(more), real(size or 20)) > width then
            table.insert(lines, line)
            line = word
        else
            line = more
        end
    end
    if line ~= "" then table.insert(lines, line) end
    return lines
end
function P.count() return #items end

local function N(name, sig, ...)
    local ok, r = pcall(vise.native.call, name, sig, ...)
    if ok then return r end
    return nil
end
local canvas, shown = nil, nil -- the picture, and the phone that is showing it
-- Puts the page on this phone's screen. Call every tick while the app is open.
function P.warm() -- everything ready before it's needed, so there's nothing to see in between
    P.ready()
    if key ~= nil and canvas == nil then
        canvas = N("0x1C97BB4B57671734", "i32,i32,i32,b->i32", 720, 1280, 28, false)
        if type(canvas) ~= "number" or canvas == -1 then canvas = nil end
    end
end
function P.draw(phone)
    if key == nil or phone == nil then return end
    if canvas == nil then
        canvas = N("0x1C97BB4B57671734", "i32,i32,i32,b->i32", 720, 1280, 28, false)
        if type(canvas) ~= "number" or canvas == -1 then canvas = nil end
        return
    end
    if shown ~= phone then
        shown = phone
        N("0x8322B5196D98C143", "h,i32,i32->i32", phone, 0, canvas)
    end
    local W, H, call = P.W, P.H, vise.native.call
    N("HUD::SET_TEXT_RENDER_ID", "i32->", canvas)
    pcall(call, SPRITE, SIG, key, hash, 0.5, 0.5, 1.02, 1.02, 0, bg[1], bg[2], bg[3], 255, 0.95, 0.95, 0.98, 0.98)
    for _, t in items do
        local c = t[5]
        local sheet = t[10]
        pcall(call, SPRITE, SIG, if sheet then sheet[1] else key, if sheet then sheet[2] else hash, t[1] / W, t[2] / H, t[3] / W, t[4] / H, 0, c[1], c[2], c[3], c[4] or 255, t[6], t[7], t[8], t[9])
    end
    N("HUD::SET_TEXT_RENDER_ID", "i32->", N("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID", "->i32") or 0)
end
-- True when the page can really be put on a phone.
function P.works() return canvas ~= nil end
-- Your screen doesn't glow like the phone's: the colours as they were meant.
local bright = setmetatable({}, { __mode = "k" })
local function plain_tone(c)
    local b = bright[c]
    if b == nil then
        b = { 0, 0, 0, c[4] or 255 }
        for i = 1, 3 do b[i] = math.floor(255 * (c[i] / 255) ^ (1 / 2.2) + 0.5) end
        bright[c] = b
    end
    return b
end
-- The page next to you on the screen instead, for when the phone won't show it (or you'd rather have it that way).
function P.flat(aspect)
    if key == nil then return end
    if shown ~= nil then P.close() end
    local call = vise.native.call
    local tall = 0.74
    local wide = tall * P.W / P.H / (aspect or 16 / 9)
    local left, top = 0.965 - wide, 0.5 - tall / 2
    N("HUD::SET_TEXT_RENDER_ID", "i32->", N("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID", "->i32") or 0)
    local back = plain_tone(bg)
    local mid_x, mid_y = left + wide / 2, top + tall / 2
    pcall(call, SPRITE, SIG, key, hash, mid_x, mid_y, wide * 1.045, tall * 1.025, 0, 12, 12, 14, 255, 0.95, 0.95, 0.98, 0.98) -- the edge of it
    pcall(call, SPRITE, SIG, key, hash, mid_x, mid_y, wide * 1.01, tall * 1.006, 0, back[1], back[2], back[3], 255, 0.95, 0.95, 0.98, 0.98)
    for _, t in items do
        local c, sheet = plain_tone(t[5]), t[10]
        pcall(call, SPRITE, SIG, if sheet then sheet[1] else key, if sheet then sheet[2] else hash, left + t[1] / P.W * wide, top + t[2] / P.H * tall, t[3] / P.W * wide, t[4] / P.H * tall,
            0, c[1], c[2], c[3], c[4] or 255, t[6], t[7], t[8], t[9])
    end
end
-- Gives the phone its own screen back.
function P.close()
    local phone = shown
    shown = nil
    if phone == nil or not vise.native.handle_valid(phone) or N("ENTITY::DOES_ENTITY_EXIST", "h->b", phone) ~= true then return end
    N("0x8322B5196D98C143", "h,i32,i32->i32", phone, 0, -1)
    N("0x86F7B27E53A30C34", "h,b->", phone, false)
    N("0x6CEAB8DEDA79634D", "h->", phone)
end
function P.unload()
    P.close()
    if canvas ~= nil then N("0xB349B42239365CDF", "i32->", canvas) end
    canvas = nil
end

-- The phone in the player's hand. Once found it's held on to for as long as it exists; nothing is drawn without it.
local set, held, look_in = nil, nil, 0
local MODEL = "27FF07A669B198F4" -- the leads' phone
function P.find(me, dt)
    local function N(name, sig, ...)
        local ok, r1, r2, r3 = pcall(vise.native.call, name, sig, ...)
        if ok then return r1, r2, r3 end
        return nil
    end
    look_in -= dt
    if held ~= nil then
        if vise.native.handle_valid(held) and N("ENTITY::DOES_ENTITY_EXIST", "h->b", held) == true then
            if look_in > 0 then return held end
            -- now and then: is it still the one by the player?
            look_in = 0.5
            local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", held, true)
            local a, b, c = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true)
            if x == nil or a == nil or (x - a) ^ 2 + (y - b) ^ 2 + (z - c) ^ 2 < 9 then return held end
        end
        held = nil
        look_in = 0
    end
    if look_in > 0 then return nil end
    look_in = 0.1
    local x, y, z = N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true)
    if x == nil then return nil end
    if set == nil or N("ITEMSETS::IS_ITEMSET_VALID", "u64->b", set) ~= true then
        set = N("ITEMSETS::CREATE_ITEMSET", "b->u64", true)
        if set == nil then return nil end
    end
    N("ITEMSETS::_CLEAR_ITEMSET", "u64->", set)
    N("ENTITY::_GET_ENTITIES_NEAR_POINT", "v3,f32,u64,i32->i32", x, y, z, 3, set, 3)
    local other = nil
    for i = 0, math.min(N("ITEMSETS::GET_ITEMSET_SIZE", "u64->i32", set) or 0, 400) - 1 do
        local item = N("ITEMSETS::GET_INDEXED_ITEM_IN_ITEMSET", "i32,u64->u64", i, set)
        local e = if item ~= nil then N("MISC::_GET_ENTITY_FROM_ITEM", "u64->h", item) else nil
        if e ~= nil and vise.native.handle_valid(e) then
            local model = N("ENTITY::GET_ENTITY_MODEL", "h->u64", e)
            local mine = N("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", e, me) == true
            if type(model) == "string" and string.find(string.upper(model), MODEL, 1, true) then
                if mine then
                    held = e
                    break
                end
                other = other or e
            elseif mine and other == nil then
                -- another phone model: thin, about 9 cm by 17 cm
                local lo, hi = buffer.create(16), buffer.create(16)
                N("MISC::GET_MODEL_DIMENSIONS", "u64,buf,buf->", model, lo, hi)
                local d = {}
                for k = 0, 8, 4 do table.insert(d, buffer.readf32(hi, k) - buffer.readf32(lo, k)) end
                table.sort(d)
                if d[1] < 0.035 and d[2] > 0.05 and d[2] < 0.13 and d[3] > 0.1 and d[3] < 0.23 then
                    other = e
                    if P.seen ~= model then P.seen = model P.log("another kind of phone: " .. model) end
                end
            end
        end
    end
    held = held or other
    if held ~= nil then
        look_in = 0.5
    end
    return held
end

-- Is there a phone in your hand? The game's own word for it, or one that's really attached to you.
function P.up(me, dt)
    if N("PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", me, false) == true then return true, "task" end
    local phone = P.find(me, dt)
    if phone ~= nil and N("ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", phone, me) == true then return true, "hand" end
    return false, "none"
end
return P
