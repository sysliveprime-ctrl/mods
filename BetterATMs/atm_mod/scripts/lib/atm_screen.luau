--!strict
-- The ATM's own screen: draws atm_flow's pages on the ATM object and moves the
-- camera there, the way the game's ATM does. Call only inside vise.on_tick.

local Bank = require("@/atm_bank")
local Contacts = require("@/atm_contacts")
local Controls = require("@/atm_controls")
local Flow = require("@/atm_flow")
local History = require("@/atm_history")
local Logo = require("@/atm_logo")
local Sound = require("@/atm_sound")
local UI = require("ui_kit")
local View = require("@/atm_view")

local Draw = UI.draw
local Input = UI.input

local Screen = {}

Screen.original_background = true

local BACKGROUND = vise.mm3_64("atm_background")
local PICTURE_SIG = "u64,u64,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->"
local ROT_ORDER_ZYX = 2
-- Asked with false, the game gives every script the same picture (0x7FFF), the
-- stock ATM too: never ask for it or let it go while that is open.
local BYE = 2.2 -- seconds the last page stays

-- The page is laid out W x H; the ATM's screen is about 1.36 times as wide as high.
local H = 1080
local W = 1469
local MID = W / 2
local HEADER, FOOTER = 141, 925 -- where the bands end and start
local BUTTON_W, BUTTON_H = 546, 94

local PALE = { 226, 234, 214, 1 }
local PURPLE = { 92, 42, 146, 1 }
local DARK = { 52, 20, 96, 1 }
local FAINT = { 226, 234, 214, 0.75 }

local target: number? = nil
local camera: number? = nil
local entity: string? = nil
local hidden: string? = nil -- the character while it is out of the picture
local home = { 0, 0, 0 } -- the ATM's screen in the world
local flow: any = nil
local since_money = 0
local hold: { [string]: number } = {}
local bye = 0
local rows: { any } = {} -- the transactions on show, newest first
local logos: { [string]: any } = {}

local function call(name: string, sig: string, ...: any): ...any
    local result = { pcall(vise.native.call, name, sig, ...) }
    if not result[1] then
        vise.log("ATM: " .. name .. " failed: " .. tostring(result[2]))
        return nil
    end
    return table.unpack(result, 2)
end

-- Drawing ---------------------------------------------------------------------

local function label(text: string, x: number, middle: number, size: number, color: any, face: string?, align: string?)
    Draw.text(text, x, middle - Draw.cap_height(size, face) / 2,
        { size = size, face = face, color = color, align = align or "center", capline = true })
end

-- One of the logo's pictures; false while the game does not have it.
local OPACITY: { [string]: string } = {}
for i = 0, 15 do
    OPACITY[string.format("%X", i)] = "\255\255\255" .. string.char(i * 17)
end
local function logo(part: string, x: number, y: number, h: number, color: any): boolean
    local source = (Logo :: any)[part]
    local picture = logos[part]
    if picture == nil then
        local name = "atm_mod_logo_" .. string.lower(part)
        local ok, key, why = pcall((vise :: any).gameui.picture_rgba, name, source.w, source.h,
            (string.gsub(source.data, ".", OPACITY)))
        if ok and type(key) == "string" then
            picture = { key = key, name = name }
        elseif ok and why == "unavailable" then
            return false -- not yet: ask again
        else
            vise.log("ATM: no logo: " .. tostring(if ok then why else key))
            picture = false
        end
        logos[part] = picture
    end
    if picture == false then
        return false
    end
    Draw.image(picture, x, y, h * source.w / source.h, h, color)
    return true
end

-- A button; the one in focus has a ring round it, as on the original.
local function button(text: string, x: number, y: number, w: number, h: number, focus: boolean, dark: boolean?, size: number?)
    if focus then
        Draw.round_rect(x - 9, y - 9, w + 18, h + 18, 16, if dark then PURPLE else PALE)
        Draw.round_rect(x - 4, y - 4, w + 8, h + 8, 12, if dark then PALE else PURPLE)
    end
    Draw.round_rect(x, y, w, h, 9, if dark then DARK else PALE)
    label(text, x + w / 2, y + h / 2, size or 40, if dark then PALE else PURPLE, "bold")
end

local function draw_home()
    label(flow.message or "Выберите один из вариантов", MID, 330, 34, PALE)
    for i, text in { "Внести", "Снять", "История" } do
        button(text, MID - BUTTON_W / 2, 411 + (i - 1) * 124, BUTTON_W, BUTTON_H, flow.row == i)
    end
    button("Выход", MID - BUTTON_W / 2, 957, BUTTON_W, 88, flow.row == 4, true)
end

-- The original's rows ----------------------------------------------------------

local ROW_X, ROW_W, ROW_H, ROW_STEP, ROW_Y = 172, 1122, 56, 99, 208
local INK = { 48, 44, 54, 1 }
local pictures: { [string]: any } = {} -- key -> a picture, false while or when there is none
local asked: { [string]: boolean } = {}

-- One of the game's own pictures, once it has loaded it.
local function game_picture(key: string): any
    if pictures[key] == nil then
        local ok, loaded, why = pcall((vise :: any).gameui.texture_set, key)
        asked[key] = true
        if ok and loaded == true then
            pictures[key] = { key = key }
        elseif not ok or loaded == nil then
            vise.log("ATM: no picture " .. key .. ": " .. tostring(if ok then why else loaded))
            pictures[key] = false
        end
    end
    return pictures[key] or nil
end

-- The round picture before a name; without one, a head and shoulders or a letter.
local function draw_icon(row: any, name: string, x: number, y: number, size: number)
    local contact = Contacts[row.who]
    local keys = if contact then contact.pictures else { row.icon }
    for _, key in keys do
        if game_picture(key) ~= nil then
            if not Draw.state.skipped then
                call("GRAPHICS::_DRAW_SPRITE_WITH_UV", PICTURE_SIG, key, key, (x + size / 2) / W, (y + size / 2) / H,
                    size / W, size / H, 0, 255, 255, 255, 255, 0, 0, 1, 1)
            end
            return
        end
    end
    if row.who == 0 and row.title == 0 then
        Draw.shape("circle", x, y, size, size, { 120, 120, 118, 1 })
        Draw.shape("circle", x + size * 0.31, y + size * 0.16, size * 0.38, size * 0.38, PALE)
        Draw.round_rect(x + size * 0.2, y + size * 0.58, size * 0.6, size * 0.26, size * 0.13, PALE)
    else
        Draw.shape("circle", x, y, size, size, { 205, 190, 222, 1 })
        label(string.upper(string.sub(name, 1, 1)), x + size / 2, y + size / 2, size * 0.6, PURPLE, "bold")
    end
end

local function name_of(row: any): string
    if row.name == nil then
        local contact = Contacts[row.who]
        row.name = (if contact then History.text(contact.name) else nil) or History.text(row.title) or "Неизвестно"
    end
    return row.name
end

-- The game's own list; ours only when that cannot be read.
local function read_rows()
    local found = History.rows()
    if found ~= nil then
        History.claim(found, flow.history)
    else
        found = {}
        for _, entry in flow.history do
            local deposit = entry.kind == "deposit"
            table.insert(found :: { any }, { who = 0, title = 1, amount = if deposit then entry.amount else -entry.amount,
                balance = 0, name = if deposit then "Внесение" else "Снятие" })
        end
    end
    rows = found
    flow.count = #rows
end

local function draw_history()
    if #rows == 0 then
        label("Пока нет транзакций", MID, 520, 34, PALE)
    end
    for i = 0, Flow.VISIBLE - 1 do
        local row = rows[flow.top + i]
        if row == nil then
            break
        end
        local y, name = ROW_Y + i * ROW_STEP, name_of(row)
        Draw.round_rect(ROW_X, y, ROW_W, ROW_H, 9, PALE)
        draw_icon(row, name, ROW_X + 14, y + 9, ROW_H - 18)
        label(name, ROW_X + 66, y + ROW_H / 2, 34, INK, nil, "left")
        label((if row.amount < 0 then "-" else "") .. Flow.money(math.abs(row.amount)), ROW_X + ROW_W - 20, y + ROW_H / 2, 40,
            if row.amount < 0 then INK else PURPLE, "bold", "right")
    end
    if #rows > Flow.VISIBLE then
        local whole = ROW_STEP * (Flow.VISIBLE - 1) + ROW_H
        local bar = math.max(44, whole * Flow.VISIBLE / #rows)
        Draw.rect(1322, ROW_Y + (whole - bar) * (flow.top - 1) / (#rows - Flow.VISIBLE), 4, bar, { 226, 234, 214, 0.5 })
    end
    button("Назад", MID - BUTTON_W / 2, 957, BUTTON_W, 88, true, true)
end

local function draw_amount()
    local deposit = flow.page == "deposit"
    label(flow.message or flow:problem() or (if deposit then "Сколько вы хотите внести?" else "Сколько вы хотите снять?"), MID, 215, 34, PALE)
    label(if deposit then "Лимит счёта " .. Flow.money(flow:limit()) else "Наличные " .. Flow.money(flow.wallet),
        MID, 285, 34, FAINT)

    -- The amount, with the arrows that count it
    local x, y, w, h = MID - 330, 350, 660, 210
    local on_amount = flow.row == Flow.AMOUNT
    if on_amount then
        Draw.round_rect(x - 9, y - 9, w + 18, h + 18, 16, PALE)
        Draw.round_rect(x - 4, y - 4, w + 8, h + 8, 12, PURPLE)
    end
    Draw.round_rect(x, y, w, h, 9, PALE)
    label(Flow.money(flow.amount), MID, y + 70, 66, PURPLE, "bold")
    Draw.rect(x + 20, y + 130, w - 40, 2, { 92, 42, 146, 0.35 })
    label((if deposit then "Осталось наличных " else "Остаток ") .. Flow.money(flow:remaining()), MID, y + 170, 30, PURPLE)
    Draw.shape("chevron_left", x + 24, y + 146, 48, 48, if flow.amount > 0 then DARK else { 52, 20, 96, 0.3 })
    Draw.shape("chevron_right", x + w - 72, y + 146, 48, 48,
        if flow.amount < flow:most() then DARK else { 52, 20, 96, 0.3 })

    -- The digit places
    local each, gap = 176, 20
    local left = MID - (each * #Flow.PLACES + gap * (#Flow.PLACES - 1)) / 2
    for i, name in Flow.PLACE_NAMES do
        local px, py, ph = left + (i - 1) * (each + gap), 690, 90
        if i == flow.place then
            button(name, px, py, each, ph, flow.row == Flow.PLACE)
        else
            Draw.round_rect(px, py, each, ph, 9, { 226, 234, 214, 0.28 })
            label(name, px + each / 2, py + ph / 2, 40, PALE, "bold")
        end
    end
    label("Шаг изменения суммы", MID, 640, 30, FAINT)

    local fw = 527
    button("Назад", MID - 15 - fw, 957, fw, 88, flow.row == Flow.FOOTER and flow.footer == Flow.BACK, true)
    button("Подтвердить", MID + 15, 957, fw, 88, flow.row == Flow.FOOTER and flow.footer == Flow.CONFIRM, true)
end

-- The original's last page
local function draw_bye()
    if not logo("MARK", 640, 334, 197, PALE) then
        label("b", MID, 430, 200, PALE, "heavy")
    end
    if not logo("WORD", 594, 559, 55, PALE) then
        label("buckme", MID, 586, 66, PALE, "bold")
    end
    label("Спасибо, что с нами", MID, 711, 32, PALE)
end

local function draw_page()
    local top, bottom = HEADER, FOOTER
    if flow.page == "bye" then
        top, bottom = 0, H
    end
    Draw.rect(0, 0, W, H, PURPLE)
    if Screen.original_background and (vise :: any).gameui.texture_set(BACKGROUND) == true and not Draw.state.skipped then
        -- picture, group, centre x/y, width, height, heading, colour, u1, v1, u2, v2
        call("GRAPHICS::_DRAW_SPRITE_WITH_UV", PICTURE_SIG, BACKGROUND, BACKGROUND, 0.5, (top + bottom) / 2 / H,
            1, (bottom - top) / H, 0, 255, 255, 255, 255, 0, 0, 1, 1)
    end
    if flow.page == "bye" then
        draw_bye()
        return
    end
    Draw.rect(0, 0, W, HEADER, PALE)
    Draw.rect(0, FOOTER, W, H - FOOTER, PALE)
    if not logo("MARK", 56, HEADER / 2 - 24, 48, PURPLE) then
        label("b", 78, HEADER / 2, 62, PURPLE, "heavy")
    end
    label(if flow.page == "home" then "Ваш счёт" elseif flow.page == "deposit" then "Внесение"
        elseif flow.page == "withdraw" then "Снятие" else "История", MID, HEADER / 2, 42, PURPLE, "bold")
    label(Flow.money(flow.balance), W - 48, HEADER / 2, 42, PURPLE, "bold", "right")
    if flow.page == "home" then
        draw_home()
    elseif flow.page == "history" then
        draw_history()
    else
        draw_amount()
    end
end

-- Input -----------------------------------------------------------------------

-- Left and right repeat at one steady pace while held: the original's
-- speeding up is what made it miss.
local FIRST, NEXT = 0.4, 0.14
local ONCE = { "up", "down", "accept", "back", "tab_left", "tab_right" }
local HELD = { "left", "right" }
local HISTORY_ONCE = { "accept", "back", "tab_left", "tab_right" }
local HISTORY_HELD = { "up", "down" } -- scrolls while held
local function press(action: string)
    local before = { page = flow.page, amount = flow.amount, place = flow.place, row = flow.row, footer = flow.footer,
        message = flow.message, changed = flow.changed, top = flow.top }
    flow:press(action)
    if flow.page == "history" and before.page ~= "history" then
        read_rows()
    elseif flow.page == "deposit" and before.page ~= "deposit" and flow:problem() ~= nil then
        vise.log(string.format("ATM: no deposit possible: %s (cash %d, balance %d, room %d)",
            flow:problem(), flow.wallet, flow.balance, flow.room))
    end
    local event = Sound.event(action, before, flow)
    if event ~= nil then
        Sound.play(event)
    end
end
local function read_buttons(dt: number)
    local scrolling = flow.page == "history"
    for _, action in if scrolling then HISTORY_ONCE else ONCE do
        if Input.pressed(action) then
            press(action)
            return
        end
    end
    for _, action in if scrolling then HISTORY_HELD else HELD do
        if not Input.held(action) then
            hold[action] = nil
        elseif hold[action] == nil then
            hold[action] = FIRST
            press(action)
        else
            hold[action] -= dt
            if hold[action] <= 0 then
                hold[action] = if scrolling then NEXT / 2 else NEXT
                press(action)
            end
        end
    end
end

-- Opening and closing -----------------------------------------------------------

local function release()
    Sound.close()
    if hidden ~= nil then
        call("ENTITY::RESET_ENTITY_ALPHA", "h->", hidden)
        hidden = nil
    end
    if camera ~= nil then
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", false, true, 400, true, false, 0)
        call("CAMERA::SET_CAM_ACTIVE", "i32,b->", camera, false)
        call("CAMERA::DESTROY_CAM", "i32,b->", camera, false)
    end
    if target ~= nil then
        call("GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", target)
        ;(vise :: any).gameui.texture_set_release(BACKGROUND)
    end
    for key in asked do
        pcall((vise :: any).gameui.texture_set_release, key)
    end
    table.clear(asked)
    table.clear(pictures)
    rows = {}
    camera, target, entity = nil, nil, nil
end

-- Blocks every control of the game but the menu buttons and pause for this tick.
-- Call after UI.tick: the kit allows some of them again.
local locks = 0
local function lock_all()
    local native = vise.native.call
    for _, control in Controls do
        native("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, true)
    end
end
function Screen.lock()
    local ok, err = pcall(lock_all)
    locks += 1
    if locks == 1 or locks == 120 then -- the second time with what a tick costs
        vise.log(string.format("ATM: %d controls blocked: %s", #Controls, if ok then "ok" else tostring(err)))
    end
    if locks == 120 then
        for _, script in vise.perf.stats().scripts do
            if string.find(script.name, "atm_mod", 1, true) then
                vise.log(string.format("ATM: a tick takes %.2f ms, before %.2f ms on average", script.last_ms, script.avg_ms))
            end
        end
    end
end

-- True while one of the menu buttons is down: a press that closed our screen
-- must not reach the game.
function Screen.pressing(): boolean
    for _, action in { "up", "down", "left", "right", "accept", "back", "tab_left", "tab_right" } do
        if Input.held(action) then
            return true
        end
    end
    return false
end

-- One object for UI.focus: it has the controls while it is open.
local view: any = {}

function view:update(dt: number): boolean
    -- Gone, or the player was moved away (hurt, a mission, a load): let go.
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    local x, y, z = call("ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if type(z) ~= "number" or (x - home[1]) ^ 2 + (y - home[2]) ^ 2 + (z - home[3]) ^ 2 > 9
        or call("ENTITY::DOES_ENTITY_EXIST", "h->b", entity) ~= true
        or call("ENTITY::IS_ENTITY_DEAD", "h->b", ped) == true then
        vise.log("ATM: closed, the player is not at the ATM any more")
        return false
    end
    since_money += dt
    if since_money >= 0.5 then
        since_money = 0
        flow:refresh()
        if flow.page == "history" then
            read_rows()
        end
    end
    if flow.page == "bye" then
        bye += dt
        if bye >= BYE then
            return false
        end
    end
    read_buttons(dt)
    if flow.changed then
        flow.changed = false
        vise.log("ATM: " .. flow.message)
        pcall(vise.storage.set, "history", flow.history)
    end
    return not flow.done
end

function view:draw(_on_top: boolean)
    if target == nil then
        return
    end
    -- The kit measures in screen widths: make its screen the ATM's for a moment.
    local width = Draw.state.width
    Draw.state.width = W
    call("HUD::SET_TEXT_RENDER_ID", "i32->", target)
    local ok, err = pcall(draw_page)
    call("HUD::SET_TEXT_RENDER_ID", "i32->", 0)
    Draw.state.width = width
    if not ok then
        vise.log("ATM: drawing failed: " .. tostring(err))
        flow.done = true
        return
    end
    if flow.page == "bye" then
        return
    end
    local hints = { { "accept", "Выбрать" }, { "back", if flow.page == "home" then "Выход" else "Назад" } }
    if flow.page == "deposit" or flow.page == "withdraw" then
        table.insert(hints, 1, { "tab_right", "Цифра +" })
        table.insert(hints, 1, { "tab_left", "Цифра -" })
    elseif flow.page == "history" then
        table.insert(hints, 1, { "down", "Прокрутка" })
    end
    UI.hints(hints)
end

function view:_closed()
    release()
    vise.log("ATM: our screen closed")
end

function Screen.is_open(): boolean
    return target ~= nil
end

function Screen.close()
    UI.unfocus(view)
    release()
end

-- id: an ATM's. Returns false when the screen could not be set up.
function Screen.open(id: string): boolean
    local ped = call("PLAYER::PLAYER_PED_ID", "->h")
    local atm = View.handle(id)
    if target ~= nil or type(ped) ~= "string" or atm == nil then
        return false
    end
    local place = View.place(atm)
    if place == nil then
        vise.log("ATM: this ATM has no screen point")
        return false
    end
    local made: any = call("GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,i32->i32", 1024, 1024, 0x1C, 0)
    if type(made) ~= "number" or made < 0 then
        return false
    end
    bye = 0
    target, entity, home = made, atm, { place.x, place.y, place.z }
    call("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", entity, 0, made)

    local x, y, z, pitch, heading, fov = View.to_world(place, View.spot(place.model))
    local cam = call("CAMERA::CREATE_CAMERA_WITH_PARAMS", "u32,v3,v3,f32,b,i32->i32", vise.joaat("DEFAULT_SCRIPTED_CAMERA"),
        x, y, z, pitch, 0, heading, fov, true, ROT_ORDER_ZYX)
    if type(cam) == "number" and cam ~= 0 then
        camera = cam
        call("CAMERA::SET_CAM_ACTIVE", "i32,b->", cam, true)
        call("CAMERA::RENDER_SCRIPT_CAMS", "b,b,i32,b,b,i32->", true, true, 600, true, false, 0)
    else
        vise.log("ATM: no camera, the screen still works")
    end

    local ok, saved = pcall(vise.storage.get, "history")
    flow = Flow.new(Bank, if ok and type(saved) == "table" then saved else {})
    History.forget()
    History.wake()
    since_money = 0
    -- A direction held while opening counts only once it is let go.
    hold = { left = math.huge, right = math.huge }
    -- It stands before the camera. Transparent, not SET_ENTITY_VISIBLE or a
    -- freeze: those stick to the game script thread they were made on.
    call("ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", ped, 0, false)
    hidden = ped
    Sound.reopen()
    UI.focus(view)
    vise.log("ATM: our screen opened")
    return true
end

return Screen
