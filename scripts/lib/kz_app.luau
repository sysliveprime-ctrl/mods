--!strict
-- KZIOX phone app kit, by kziox (scripts/lib/kz_app.luau): a full page app on the handset's own screen, for any
-- controller and the keyboard. Same engine as Storm Watch; several apps can use it side by side (Kit.new).
--
-- How a page gets onto the handset's screen follows Storm Chaser's storm_phone.luau (MIT, (c) 2026 A Nobody), which had
-- it from vise-trailer (bagelshootingvertigo), Palmshift (Piixell) and phone-kit (dazacode, MIT / Apache-2.0).
--
-- Buttons, two ways:
--   direct  VISE sees the pad itself: the phone's buttons are all off and we read the pad.
--   shared  it doesn't: the phone keeps its buttons and its cursor is steered back to our own tile; Cross is off until
--           it is there, so it can never open another app. Circle is ours while a page is up.

local D = require("ui_kit_draw")
local Pic: any = require("kz_pic")
local call = vise.native.call
local phone: any = (vise :: any).gameui and (vise :: any).gameui.phone
local Kit = {}
export type Row = { icon: string?, label: string, value: string?, sub: string?, tint: any?, off: boolean?, go: (() -> ())?, side: ((number) -> ())? }

function Kit.new(cfg: any): any
local App = {}
local RT_W, RT_H = 690, 1206

local function clock(): number return vise.time.clock() end
local function log(s: string) vise.log(cfg.log .. s) end
local function try(name: string, sig: string, ...: any): any
    local ok, v = pcall(call, name, sig, ...)
    return if ok then v else nil
end
local function valid(h: any): boolean return type(h) == "string" and vise.native.handle_valid(h) end

local open, closing, opened_at, block_until, closed_at = false, false, 0.0, 0.0, -9.0
local tile_id: number? = nil

-- ---------- buttons ----------
local J = vise.joaat
local MENU = { -- the game's menu buttons: the only ones that fire inside the phone
    up = J("INPUT_GAME_MENU_UP"), down = J("INPUT_GAME_MENU_DOWN"), left = J("INPUT_GAME_MENU_LEFT"), right = J("INPUT_GAME_MENU_RIGHT"),
    ok = J("INPUT_GAME_MENU_ACCEPT"), back = J("INPUT_GAME_MENU_CANCEL"),
    prev = J("INPUT_GAME_MENU_TAB_LEFT"), next = J("INPUT_GAME_MENU_TAB_RIGHT"),
}
local EXTRA = { J("INPUT_GAME_MENU_OPTION"), J("INPUT_GAME_MENU_EXTRA_OPTION") } -- these open other phone screens
local PAD = { up = "DPAD_UP", down = "DPAD_DOWN", left = "DPAD_LEFT", right = "DPAD_RIGHT", ok = "A", back = "B", prev = "LB", next = "RB" }
local KEY = { up = "UP", down = "DOWN", left = "LEFT", right = "RIGHT", ok = "RETURN", back = "BACKSPACE", prev = "PAGEUP", next = "PAGEDOWN" }
local STICK = { up = { "LY", 1 }, down = { "LY", -1 }, left = { "LX", -1 }, right = { "LX", 1 } }
local DIRS = { "up", "down", "left", "right" }
local held: { [string]: boolean } = {}
local repeat_at: { [string]: number } = {}
local last_hit: { [string]: number } = {}
local direct = false
local home_slot: number? = nil -- where our own tile is
local inject: { [string]: number } = {} -- directions we press ourselves: ignored until this time
local steer_at = 0.0
local steer_ok = true -- false: this VISE can't say where the cursor is; then L1 / R1 move through everything

local pass: { [number]: number } = {} -- buttons we press ourselves
local function off(h: number) if clock() < (pass[h] or 0) then return end try("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true) end
local function input(name: string, ...: any): any
    local f = (vise.input :: any)[name]
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, ...)
    return if ok then v else nil
end
local function cursor(): number?
    if phone == nil or type(phone.selected_app) ~= "function" then return nil end
    local ok, a = pcall(phone.selected_app)
    if not (ok and type(a) == "table" and type(a.slot) == "number") then return nil end
    if tile_id ~= nil and a.id == tile_id then home_slot = a.slot end
    return a.slot
end
-- Newer VISE versions spread the apps over pages: ask it not to turn them while our page is up.
local function claim(on: boolean)
    if phone ~= nil and type(phone.overlay_set) == "function" then
        pcall(phone.overlay_set, tile_id or 1, on, cfg.name)
    end
end
local function own_slot(): number?
    if phone == nil or type(phone.home_apps) ~= "function" then return nil end
    local ok, list = pcall(phone.home_apps)
    if not ok or type(list) ~= "table" then return nil end
    for _, a in list do
        if a.custom == true and (a.id == tile_id or a.tile_id == tile_id) then return a.slot end
    end
    return nil
end

-- On the keyboard R and Backspace are ours while a page is up and the phone doesn't get them. A pad's Circle can't be read
-- once it is blocked, so on a pad without direct input it reaches the phone too, and L1 goes back.
-- Whose press it is: a menu button that goes down with no key down comes from a pad.
local on_keys = true
local ALL_KEYS = { "UP", "DOWN", "LEFT", "RIGHT", "RETURN", "BACKSPACE", "PAGEUP", "PAGEDOWN", "R", "SPACE", "SHIFT", "LSHIFT", "ESCAPE", "Q", "E", "W", "A", "S", "D" }
local function who()
    for _, k in ALL_KEYS do
        if input("is_down", k) == true then on_keys = true return end
    end
    for which, h in MENU do
        if clock() >= (inject[which] or 0) and try("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, h) == true then on_keys = false return end
    end
end
local function keys(): boolean return direct or on_keys end
local function is_down(which: string, now: number): boolean
    if which == "back" and input("is_down", "R") == true then return true end
    if direct then
        if input("pad_is_down", (PAD :: any)[which]) == true then return true end
        local s = (STICK :: any)[which]
        if s ~= nil then
            local v = input("pad_axis", s[1])
            if type(v) == "number" and v * s[2] > 0.6 then return true end
        end
    elseif now >= (inject[which] or 0) and try("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, (MENU :: any)[which]) == true then
        return true
    end
    return input("is_down", (KEY :: any)[which]) == true
end

-- New presses this tick; a held direction repeats like a menu list.
local function read_buttons(): { [string]: boolean }
    local now, out = clock(), {}
    for which in MENU do
        local d = is_down(which, now)
        local hit = false
        if d and not held[which] then
            hit = now - (last_hit[which] or -1) > 0.09 -- the same key can arrive twice, by two ways
            repeat_at[which] = now + 0.38
        elseif d and (which == "up" or which == "down" or which == "left" or which == "right") and now >= (repeat_at[which] or 0) then
            hit = true
            repeat_at[which] = now + 0.1
        end
        held[which] = d
        if hit then last_hit[which] = now end
        out[which] = hit
    end
    if now - opened_at < 0.3 then return {} end -- the press that opened the app is not a choice
    return out
end

-- Shared mode: put the phone's hidden cursor back on our own tile, one step at a time. VISE doesn't see the tiles some
-- other mods add: on those it goes on naming the last tile it knew. So after a press the cursor counts as lost until it
-- has been seen on another tile and then arriving on ours.
local lost, seen_away, tries = false, false, 0
local sent = 0 -- steps asked for since it was last seen moving
local last_at: number? = nil
local function steer()
    local now = clock()
    local at = cursor()
    for _, d in DIRS do
        if held[d] then lost, seen_away, sent = true, false, 0 end
    end
    if at ~= nil and at ~= home_slot then lost, seen_away = true, true
    elseif at == home_slot and seen_away then
        -- two steps asked for and one seen: it may be past ours, on a tile VISE can't see. Then once more from another tile.
        lost, seen_away = sent > 1, false
        sent = 0
    end
    if not lost then
        tries, last_at = 0, at
        return
    end
    off(MENU.ok) -- Cross would open whatever is under the cursor
    for _, d in DIRS do
        if held[d] then return end -- wait until the button is let go
    end
    if at ~= last_at then steer_at, tries, sent = math.min(steer_at, now + 0.05), 0, 0 end -- it has moved: go on at once
    last_at = at
    if now < steer_at then return end
    tries += 1
    local goal, dir = home_slot :: number, ""
    if at == nil then dir = "down" -- up in the reminders card
    elseif at == goal or tries > 2 then -- on ours or on a tile VISE can't see: step to one it can
        if goal // 4 == 0 then dir = if tries % 2 == 1 then "down" else "right"
        else dir = if tries % 4 == 0 then "left" else "up" end
    elseif at // 4 > goal // 4 then dir = "up"
    elseif at % 4 ~= goal % 4 then dir = if at % 4 > goal % 4 then "left" else "right" -- the column first, in a row it can see
    else dir = "down" end
    steer_at = now + 0.3 -- the phone can be slow: a second push too early goes one tile too far
    sent += 1
    inject[dir] = now + 0.09
    try("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, (MENU :: any)[dir], 1.0)
end

-- One of the phone's own apps: the phone's hidden cursor goes to it while our page still covers the screen, then Accept.
-- Left and right walk through all icons in reading order. slot past n - 1: an icon VISE can't see; those are counted.
local trip: any = nil
local function push(which: string)
    local h = (MENU :: any)[which]
    pass[h] = clock() + 0.12
    try("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, h, 1.0)
end
local function travel()
    local t, now = trip, clock()
    if now < t.push_until then push(t.push) return end
    if now < t.at then return end
    local at = cursor()
    if t.blind ~= nil then
        if t.blind > 0 then t.blind -= 1 t.push = "right" else t.done = true return end
    else
        local goal = math.min(t.slot, t.n - 1)
        if at == goal then
            if t.slot > goal then t.blind = t.slot - goal - 1 t.push = "right" else t.done = true return end
        else
            t.steps += 1
            if t.steps > 60 then t.failed = true return end
            if at == t.was then t.stuck += 1 else t.stuck = 0 end
            t.was = at
            if at == nil then t.push = "down"
            elseif t.stuck > 2 and t.stuck % 3 == 0 then t.push = "up" -- on an icon VISE can't see, or up in the reminders card
            elseif goal - at >= 4 then t.push = "down" elseif at - goal >= 4 then t.push = "up"
            elseif goal > at then t.push = "right" else t.push = "left" end
        end
    end
    t.push_until, t.at = now + 0.07, now + 0.3
end

local function guard_phone(all: boolean)
    for _, h in EXTRA do off(h) end
    if keys() then off(MENU.back) end
    if all then
        for _, h in MENU do off(h) end
    elseif not steer_ok then
        for _, d in DIRS do off((MENU :: any)[d]) end
    end
end

-- ---------- the handset's screen ----------
local rt: any = { draws = 0 }
local function handset(): string?
    local ped = try("PLAYER::PLAYER_PED_ID", "->h")
    if not valid(ped) then return nil end
    local model = try("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u32", ped)
    if type(model) ~= "number" or model == 0 then return nil end
    for _, n in { "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" } do
        local e = try(n, "h->h", ped)
        if valid(e) and try("ENTITY::GET_ENTITY_MODEL", "h->u32", e) == model then return e end
    end
    return nil
end
local function screen_of(e: string): number?
    local v = try("HUD::_GET_ENTITY_RENDER_TARGET_ID", "h,i32->i32", e, 0)
    return if type(v) == "number" and v > 0 then v else nil
end
local function set_screen(e: string, id: number) try("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", e, 0, id) end

-- The phone gets its own screen back, then ours is freed. Never waits longer than 1.5 s, so the phone can't get stuck.
local function give_back(): boolean
    if rt.id == nil then return true end
    local now = clock()
    rt.leave_at = rt.leave_at or now
    local late = now - rt.leave_at > 1.5
    -- the handset goes on naming its own screen while ours is up: so it is always told to take it, a few times
    if rt.original ~= nil and valid(rt.entity) and (rt.told or 0) < 4 and not late then
        rt.told = (rt.told or 0) + 1
        set_screen(rt.entity, rt.original)
        return false
    end
    rt.free_at = rt.free_at or now + 0.5 -- the game draws a frame or two behind
    if now < rt.free_at and not late then return false end
    try("GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", rt.id)
    rt = { draws = 0 }
    return true
end

local function close(why: string)
    if not open then return end
    open, closing = false, true
    closed_at = clock()
    claim(false)
    block_until = closed_at + 0.3
    log("закрыто (" .. why .. ")")
    if cfg.on_close ~= nil then cfg.on_close(why) end
end

local draw_page: () -> ()
local function render(dt: number)
    local e, now = handset(), clock()
    if e == nil then
        rt.gone = rt.gone or now
        if now - rt.gone > 1.5 then close("телефона нет в руках") end
        return
    end
    rt.gone = nil
    if rt.id == nil then
        local id = try("GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,b->i32", RT_W, RT_H, 28, false)
        if type(id) ~= "number" or id <= 0 then close("нет поверхности для экрана телефона") return end
        rt.id = id
    end
    if rt.entity ~= e then rt.entity, rt.original = e, nil end -- the game made a new handset
    if rt.draws >= 3 then -- the first draws land before anyone sees them
        local at = screen_of(e)
        if at ~= nil and at ~= rt.id then
            rt.original = at
            set_screen(e, rt.id)
        end
    end
    D.begin_frame(dt)
    if D.backend() ~= "game" then D.end_frame() close("отрисовка игры недоступна") return end
    local ow, oh = D.width(), D.height()
    D.set_screen(RT_W, RT_H)
    try("HUD::SET_TEXT_RENDER_ID", "i32->", rt.id)
    local ok, err = pcall(draw_page)
    D.clip(nil)
    try("HUD::SET_TEXT_RENDER_ID", "i32->", try("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID", "->i32") or 1)
    D.set_screen(ow, oh)
    D.end_frame()
    rt.draws += 1
    if not ok then close("ошибка страницы: " .. tostring(err)) end
end


-- ---------- drawing ----------
local W, H = 1080 * RT_W / RT_H, 1080
local AW, AH = cfg.sheet_w or 2048, cfg.sheet_h or 2048
local C = { TEXT = { 240, 238, 248, 1 }, DIM = { 164, 154, 184, 1 }, INK = { 22, 14, 32, 1 }, GOOD = { 104, 222, 150, 1 },
    BAD = { 246, 92, 96, 1 }, GOLD = { 250, 200, 92, 1 }, ACC = cfg.accent }
local ICONS = { "jobs", "shoot", "career", "studios", "home", "videos", "ranks", "money", "play", "pause", "people", "heart", "chat", "up",
    "tag", "lock", "check", "cross", "clock", "route", "left", "right", "dot" }
local CELL: { [string]: { number } } = {}
for i, n in ICONS do CELL[n] = { 1656 + (i - 1) % 3 * 128, (i - 1) // 3 * 128, 128, 128 } end
local PART: { [string]: { number } } = { hero = { 928, 8, 638, 300 }, row = { 928, 316, 638, 92 }, pick = { 928, 416, 638, 92 },
    tabs = { 930, 516, 28, 130 }, back = { 936, 662, 32, 346 }, tile = { 992, 660, 308, 168 }, frame = { 1312, 660, 300, 300 } }
for n, at in cfg.cells or {} do CELL[n] = { at[1], at[2], 128, 128 } end -- an app with a picture sheet of its own
for n, at in cfg.parts or {} do PART[n] = at end
local pic: any = nil
local ui: any = { W = W, H = H, C = C }
-- the lit screen shows everything paler than it is drawn, so colours are drawn darker
local SHOWN: { [any]: any } = {}
local FIXED: { [any]: boolean } = {}
for _, c in C do FIXED[c] = true end
local function deep(c: any?): any?
    if c == nil then return nil end
    local known = SHOWN[c]
    if known == nil then
        known = { 255 * (c[1] / 255) ^ 1.8, 255 * (c[2] / 255) ^ 1.8, 255 * (c[3] / 255) ^ 1.8, c[4] or 1 }
        if FIXED[c] then SHOWN[c] = known end
    end
    return known
end
function ui.box(x: number, y: number, w: number, h: number, c: any) D.rect(x, y, w, h, deep(c)) end
local function art(part: { number }, x: number, y: number, w: number, h: number, c: any?)
    if pic == nil then return end
    D.image(pic, x, y, w, h, deep(c), { part[1] / AW, part[2] / AH, (part[1] + part[3]) / AW, (part[2] + part[4]) / AH })
end
function ui.art(p: { number }, x: number, y: number, w: number, h: number, c: any?) art(p, x, y, w, h, c) end
function ui.part(name: string, x: number, y: number, w: number, h: number, c: any?) art(PART[name], x, y, w, h, c) end
function ui.icon(name: string, x: number, y: number, s: number, c: any?) art(CELL[name] or CELL.dot, x, y, s, s, c) end
function ui.text(s: string, x: number, y: number, size: number, c: any?, face: string?, align: string?, max: number?): number
    return (D.text(s, x, y, { size = size, color = deep(c or C.TEXT), face = face, align = align, max_width = max }))
end
function ui.measure(s: string, size: number, face: string?): number return (D.measure(s, size, face :: any)) end
function ui.wrap(s: string, x: number, y: number, size: number, w: number, c: any?) D.text(s, x, y, { size = size, color = deep(c or C.TEXT), wrap = w }) end
local LATE: { [number]: { number } } = { -- the last posters sit where there was room: x, y, w, h
    [26] = { 1672, 1672, 368, 210 }, [27] = { 8, 1604, 368, 210 }, [28] = { 380, 1604, 368, 210 }, [29] = { 8, 1818, 368, 210 },
    [30] = { 380, 1818, 368, 210 }, [31] = { 980, 836, 330, 188 }, [32] = { 928, 1888, 273, 156 }, [33] = { 1205, 1888, 273, 156 },
}
function ui.card(i: number, x: number, y: number, w: number, h: number, c: any?, pan: number?) -- picture card i (1..23, 26..33), cut to fit; pan 0..1 moves slowly in and across
    local pw, ph, px, py = 448, 256, 8 + (i - 1) % 2 * 456, 8 + (i - 1) // 2 * 264
    if i > 12 then pw, ph, px, py = 368, 210, 928 + (i - 13) % 3 * 372, 1030 + (i - 13) // 3 * 214 end -- the smaller posters
    local late = LATE[i]
    if late ~= nil then px, py, pw, ph = late[1], late[2], late[3], late[4] end
    local zoom = if pan ~= nil then 1 - 0.22 * pan else 1
    local cw = math.min(pw, ph * w / h) * zoom
    local ch = cw * h / w
    local fx = if pan ~= nil then 0.25 + 0.5 * pan else 0.5
    art({ px + (pw - cw) * fx, py + (ph - ch) * 0.5, cw, ch }, x, y, w, h, c)
end
function ui.tiles(y: number, list: { any }) -- { icon, label, value }
    local tw, th = (W - 60) / 2, 112
    for i, t in list do
        local x, ty = 24 + (i - 1) % 2 * (tw + 12), y + (i - 1) // 2 * (th + 12)
        art(PART.tile, x, ty, tw, th)
        ui.icon(t[1], x + 18, ty + 16, 30, C.ACC)
        ui.text(t[2], x + 58, ty + 16, 25, C.DIM, nil, nil, tw - 70)
        ui.text(t[3], x + 20, ty + 50, 48, t[4] or C.TEXT, "condensed", nil, tw - 36)
    end
end

-- ---------- pages ----------
local PAGES = cfg.pages
local page = 1
local sel: { number } = {}
for i in PAGES do sel[i] = 1 end
local view: any, view_sel = nil, 1 -- a detail view over the page: { title, rows = () -> rows, head = (ui) -> y, n }
local toast, toast_until = "", 0.0
function App.say(s: string) toast, toast_until = s, clock() + 3 end
function App.show(v: any) view, view_sel = v, 1 end
function App.go(id: string)
    view = nil
    for i, p in PAGES do if p.id == id then page = i end end
end
function App.top() sel[page] = 1 view_sel = 1 end
local function rows(): { Row }
    if view ~= nil then
        local list = view.rows()
        table.insert(list, { icon = "left", label = "Back", go = function() view = nil end })
        return list
    end
    return cfg.rows(PAGES[page].id)
end
local function get_sel(): number return if view ~= nil then view_sel else sel[page] end
local function set_sel(v: number) if view ~= nil then view_sel = v else sel[page] = v end end

local ROW_H = 84
local function draw_rows(list: { Row }, y: number, n: number)
    local s = math.clamp(get_sel(), 1, math.max(1, #list))
    set_sel(s)
    local first = math.clamp(s - n // 2, 1, math.max(1, #list - n + 1))
    for i = first, math.min(#list, first + n - 1) do
        local r, on = list[i], i == s
        art(if on then PART.pick else PART.row, 24, y, W - 48, ROW_H - 8)
        local ink = if on then C.INK elseif r.off then C.DIM else C.TEXT
        local x = 48
        if r.icon ~= nil then
            ui.icon(r.icon, 42, y + 18, 40, if on then C.INK elseif r.off then C.DIM else r.tint or C.ACC)
            x = 98
        end
        local vw = 0
        if r.value ~= nil then
            local right = W - 48
            if on and r.side ~= nil then ui.icon("right", right - 24, y + 25, 26, C.INK) right -= 30 end
            vw = ui.text(r.value, right, y + 22, 28, if on then C.INK else r.tint or C.ACC, "bold", "right", 230)
            if on and r.side ~= nil then ui.icon("left", right - vw - 32, y + 25, 26, C.INK) vw += 62 end
        end
        if r.sub ~= nil then
            ui.text(r.label, x, y + 9, 28, ink, "bold", nil, W - 58 - x - vw)
            ui.text(r.sub, x, y + 43, 22, if on then C.INK else C.DIM, nil, nil, W - 58 - x - vw)
        else
            ui.text(r.label, x, y + 21, 30, ink, "bold", nil, W - 58 - x - vw)
        end
        y += ROW_H
    end
    if #list > n then
        local top = y - n * ROW_H
        ui.box(W - 14, top, 4, n * ROW_H - 8, { 255, 255, 255, 0.12 })
        ui.box(W - 14, top + (first - 1) / #list * (n * ROW_H - 8), 4, n / #list * (n * ROW_H - 8), C.ACC)
    end
end

local toast_box = function()
    if clock() < toast_until then
        ui.box(24, H - 186, W - 48, 58, { 244, 240, 250, 1 })
        ui.text(toast, W / 2, H - 172, 26, C.INK, "bold", "center", W - 70)
    end
end
draw_page = function()
    pic = Pic.get(cfg.picture, cfg.picture_name) -- it may have been given back meanwhile
    if cfg.draw ~= nil then -- an app that draws all of its screen itself
        ui.ready = pic ~= nil
        cfg.draw(ui)
        toast_box()
        return
    end
    if pic ~= nil then art(PART.back, 0, 0, W, H) else ui.box(0, 0, W, H, { 18, 12, 28, 1 }) end
    local p = PAGES[page]
    ui.text(if view ~= nil then view.title else p.title, 28, 52, 48, C.TEXT, "condensed", nil, W - 170)
    ui.text(cfg.clock(), W - 28, 64, 30, C.DIM, "bold", "right")
    local list = rows()
    local y, n
    if view ~= nil then y, n = view.head(ui) else y, n = cfg.head(p.id, ui) end
    draw_rows(list, y, n)
    art(PART.tabs, 0, H - 116, W, 116)
    for i, t in PAGES do
        local cx, on = W * (i - 0.5) / #PAGES, i == page
        if on then ui.box(cx - 34, H - 116, 68, 5, C.ACC) end
        ui.icon(t.icon, cx - 21, H - 102, 42, if on then C.ACC else C.DIM)
        ui.text(t.tab, cx, H - 58, 24, if on then C.TEXT else C.DIM, "bold", "center")
    end
    toast_box()
end

local function turn(by: number) view, toast_until = nil, 0 page = (page - 1 + by) % #PAGES + 1 end
local function press(b: { [string]: boolean })
    if cfg.press ~= nil then
        -- without a pad VISE sees, Circle reaches the phone as well; Backspace doesn't
        b.safe = keys() or try("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, MENU.back) ~= true
        if not direct and not steer_ok then b.left, b.right, b.prev, b.next = b.prev, b.next, false, false end
        if cfg.press(b) == false then close("back") end
        return
    end
    if b.back then
        if view ~= nil and keys() then view = nil else close("back") end
        return
    end
    local list = rows()
    local s = get_sel()
    if not direct and not steer_ok then -- only L1 / R1: they walk through the rows and on to the next page
        if b.next then
            if s < #list then set_sel(s + 1) else turn(1) sel[page] = 1 end
        elseif b.prev then
            if s > 1 then set_sel(s - 1) elseif view ~= nil then view = nil else turn(-1) sel[page] = math.max(1, #rows()) end
        end
    elseif b.next then turn(1)
    elseif b.prev then if view ~= nil then view = nil else turn(-1) end
    elseif #list > 0 then
        if b.down then set_sel(s % #list + 1) elseif b.up then set_sel((s - 2) % #list + 1) end
        local r = list[math.clamp(get_sel(), 1, #list)]
        if b.left or b.right then
            if r.side ~= nil then r.side(if b.right then 1 else -1)
            elseif view == nil then turn(if b.right then 1 else -1) end
        end
    end
    if b.ok then
        list = rows()
        local r = list[math.clamp(get_sel(), 1, math.max(1, #list))]
        if r ~= nil and r.go ~= nil then r.go() end
    end
end

-- ---------- for the script ----------
function App.set_tile(id: number?) tile_id = id end
function App.is_open(): boolean return open end
-- closes, and calls back once the phone has its own screen again (another app can take it then)
local after: (() -> ())? = nil
function App.leave(f: () -> ())
    after = f
    close("другое приложение")
end
-- go to the icon in this slot of the phone's home screen (n: how many VISE sees) and open it
function App.visit(slot: number, n: number, on_fail: (() -> ())?)
    if open and trip == nil and n > 0 then trip = { slot = slot, n = n, on_fail = on_fail, at = clock(), push_until = 0, push = "right", steps = 0, stuck = 0, was = -1 } end
end
function App.travelling(): boolean return trip ~= nil end
function App.busy(): boolean return open or closing or trip ~= nil end
function App.open(now: boolean?)
    -- Cross on our page opens our own tile again: that is a choice, not a new start
    if open or (now ~= true and clock() - closed_at < 0.8) then return end
    open, closing, opened_at = true, false, clock()
    claim(true)
    page, toast_until, steer_ok, view = 1, 0, true, nil
    lost, seen_away, tries, last_at = false, false, 0, home_slot
    for i in PAGES do sel[i] = 1 end
    table.clear(held)
    for which in MENU do held[which] = true end -- a button still down from the phone doesn't count
    direct = input("pad_connected") == true
    home_slot = own_slot() or cursor()
    if not direct and home_slot == nil then steer_ok = false end
    if steer_ok and cursor() ~= home_slot then lost, seen_away = true, true end -- opened from elsewhere: the cursor goes to our icon first
    if rt.id ~= nil then rt.leave_at, rt.free_at, rt.told = nil, nil, nil end
    log(string.format("открыто; кнопки %s (гусь %s, %s), наша плитка в слоте %s", if direct then "direct" elseif steer_ok then "shared" else "только L1 / R1",
        tostring(input("pad_type")), tostring(input("pad_backend")), tostring(home_slot)))
end
-- In a vehicle the game greys out every added app and its select button does nothing: then we listen for the press ourselves.
local waiting, on_tile_t, was_down = 0.0, 0.0, true
local function vehicle_open(dt: number)
    waiting -= dt
    if waiting > 0 then return end
    local ok, up = pcall(phone.is_open)
    if tile_id == nil or not (ok and up == true) then waiting = 0.25 on_tile_t = 0 was_down = true return end
    local ped = try("PLAYER::PLAYER_PED_ID", "->h")
    if not valid(ped) or try("PED::IS_PED_IN_ANY_VEHICLE", "h,b,b,b->b", ped, true, false, false) ~= true then waiting = 0.25 on_tile_t = 0 return end
    local at: any = nil
    if type(phone.screen_state) == "function" then
        local oks, st = pcall(phone.screen_state)
        if oks and type(st) == "table" and (st.home_active == false or st.native_overlay_busy == true) then on_tile_t = 0 was_down = true return end
    end
    if type(phone.selected_app) == "function" then
        local oka, a = pcall(phone.selected_app)
        if oka and type(a) == "table" then at = a.id if a.tile_id == tile_id then at = tile_id end end
    end
    if at ~= tile_id then on_tile_t = 0 was_down = true return end
    on_tile_t += dt
    local d = input("pad_is_down", "A") == true or input("is_down", "RETURN") == true or input("is_down", "SPACE") == true
        or try("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, MENU.ok) == true
    if d and not was_down and on_tile_t > 0.15 then App.open() end
    was_down = d
end
local accept: any = nil
function App.tick(dt: number)
    if accept ~= nil and accept.go ~= nil and not open and not closing then
        local now = clock()
        if accept.off == nil and now >= accept.go then accept.off = now + 0.09 end
        if accept.off ~= nil then if now < accept.off then push("ok") else accept = nil was_down, waiting = true, 0.6 end end
        return
    end
    if not open and not closing then
        if clock() - closed_at < 1.5 and is_down("back", clock()) then off(MENU.back) end -- still held
        vehicle_open(dt)
        return
    end
    if closing then
        if clock() < block_until then guard_phone(direct) end
        if keys() then off(MENU.back) end -- one press is one step back
        if give_back() then
            closing = false
            if accept ~= nil then accept.go = clock() + accept.wait end
            local f = after
            after = nil
            if f ~= nil then f() end
        end
        return
    end
    local okp, up = pcall(phone.is_open)
    if not (okp and up == true) then trip = nil close("телефон убран") return end
    if trip ~= nil then
        for _, h in EXTRA do off(h) end
        for _, h in MENU do off(h) end
        travel()
        if trip.done or trip.failed then
            local t = trip
            trip = nil
            log(string.format("собственная иконка телефона %d %s", t.slot, if t.failed then "не достигнуто" else "reached"))
            if t.failed then if t.on_fail ~= nil then t.on_fail() end lost = true else
                accept = { wait = 0.12, until_ = 0 }
                close("другое приложение")
            end
        end
        if open then render(dt) end
        return
    end
    if not direct then who() end
    local b = read_buttons()
    guard_phone(direct)
    if not direct and steer_ok then steer() end
    press(b)
    if open then render(dt) end
end
-- something else needs the room: the app closes and gives its picture back
function App.free(why: string)
    close(why)
    pic = nil
    Pic.drop(cfg.picture)
end
function App.unload()
    if open then claim(false) end
    open = false
    if rt.id ~= nil then
        if rt.original ~= nil and valid(rt.entity) then set_screen(rt.entity, rt.original) end
        try("GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", rt.id)
        rt = { draws = 0 }
    end
end
App._preview = function(p: number, s: number) page = p set_sel(s) draw_page() end
App._state = function() return page, view ~= nil, get_sel() end
return App
end

return Kit
