--!nonstrict
-- Mobile Mechanic v0.1.0 - by OfficerDoofy (Kevn1220)
-- Call a mechanic from your phone; he drives a van to you and looks after your car.
--
-- Call: one phone contact, "Mobile Mechanic". Put the phone away (Backspace), a call banner
--   (bottom right, drawn by the mod in the game's look) shows "Dialing..." with two ring tones,
--   then the dispatcher picks up. He turns you down during a mission, with a wanted level,
--   without a vehicle, when you cannot pay the $150 call-out fee, or while his mechanics are
--   out on another job (1 to 10 minutes after every job).
-- Van: after a short wait a mechanic drives a van (Bison or Speedo) to you (blip on the map),
--   parks, gets out and walks to you. If you drive off more than 400 m he gives up (the
--   call-out stays paid); with a wanted level or a mission he leaves too.
-- Job: a list opens with what he can do - repair, wash, refuel. The price follows the damage
--   and the vehicle class. When you are done he drives off.
-- (VISE has only 8 contact slots for all mods together, so there is just this one contact.)
--
local GameUI = require("game_ui")
local UI = require("ui_kit") -- draws our own call banner in the game's look

local N = vise.native.call
local VERSION = "0.1.0"
local TAG = "[mobile-tuning] "

local CALLOUT_FEE = 150
local BANK = 0x545AA73A -- PATHSET_PLAYER_CURRENCY_BANK (as in Real Garages VI)
local REGISTER_RETRY = 10.0 -- seconds between contact registration tries

-- kind: "car" = cars only, "bike" = motorcycles/ATVs only, "any" = everything
local SHOPS = {
    { name = "Мобильный механик", specialty = "Выездное обслуживание", kind = "any", van = "bison" },
}

-- Shop vehicles and mechanics (64-bit model hashes, names from Menyoo DX12's list).
-- The Speedo and the Auto Mechanic (M) are tested; the others fall back to them if
-- their model does not load.
local VANS: { [string]: string } = {
    speedo = "0xFBE64412FD712CE6", -- Vapid Speedo -- vise-validate: model-hash
    rumpo = "0xF1F7FF01F23FE089", -- Vapid Rumpo -- vise-validate: model-hash
    burrito = "0x6D2E53BDC0867BE1", -- Declasse '98 Burrito -- vise-validate: model-hash
    youga = "0x9694FFEC76339500", -- Bravado '74 Youga -- vise-validate: model-hash
    youga_xl = "0x96E180FBD7265F71", -- Bravado '79 Youga XL -- vise-validate: model-hash
    bison = "0x81BDC927EE9C8D03", -- Bravado Bison -- vise-validate: model-hash
}
local FALLBACK_VAN = "speedo"

local MECHANICS = {
    "0x8B334A8E4B5B476B", -- Auto Mechanic (M) -- vise-validate: model-hash
    "0x203B84A16BA6BC77", -- Garage Mechanic (M) -- vise-validate: model-hash
    "0xB6B7E5184CB63070", -- Auto Mechanic (F) -- vise-validate: model-hash
}
local FALLBACK_MECHANIC = MECHANICS[1]

local CONTACT_NAME = "Мобильный механик"
local PHONE_AWAY_DELAY = 0.7 -- after the phone is put away, wait this long before the call starts
local BACK_INPUT = vise.joaat("INPUT_GAME_MENU_CANCEL") -- the key that puts the phone away (seen in the tests)
local PHONE_HINT_AFTER = 0.6 -- then ask the player to put the phone away (if it is still out)
local RING_TIME = 6.8 -- two US ring tones (ringback.wav), then the dispatcher picks up
local ANSWER_TIME = 3.0 -- the answer stays on the call banner this long before hanging up
local RING_SOUND = "mobile_tuning_network/ringback.wav"
-- Voice lines when the dispatcher picks up (one is chosen at random). seconds = length of the
-- file; the call stays "Connected" until it is over. To add a line: put the .wav next to
-- ringback.wav and add its name and length here.
local PICKUP_LINES = {
    { file = "mobile_tuning_network/pickup_1.wav", seconds = 2.14 },
}
-- Played instead of the pickup line when the dispatcher is in his cooldown: "we're real busy"
-- followed by the busy tone (one file, seconds = its length).
local BUSY_LINE = { file = "mobile_tuning_network/busy_1.wav", seconds = 4.14 }
local NO_COOLDOWN = false -- TEST ONLY: true = no wait between calls
local PICKUP_PAUSE = 0.5 -- seconds of quiet after the line before the call ends
local PHONE_ICON = "mobile_tuning_network/phone_icon.png"
local PHONE_AWAY_TIMEOUT = 30.0 -- give up waiting for the phone to be put away

local TEXT = {
    subtitle = "Служба выездного ремонта",
    put_away = "Уберите телефон. Мы соединяем вас с диспетчером.",
    dialing = "Набор номера...",
    picked_up = "Мобильный механик, чем можем помочь?",
    cant_help = "Сейчас не можем помочь",
    connected_status = "Соединено",
    hung_up = "Без проблем. Звоните в любое время.",
    mission = "Похоже, вы заняты. Позвоните, когда закончите.",
    wanted = "Полиция вас преследует. Сначала скройтесь, потом звоните.",
    no_vehicle = "О какой машине речь? Сядьте в неё и позвоните снова.",
    no_money = "Выезд стоит $%d. Приходите, когда сможете заплатить.",
    no_bank = "Наш терминал не работает. Попробуйте позже.",
    busy = "Механик уже едет к вам.",
    cooldown = "All our mechanics are out on other jobs. Try again in a few minutes.",
    accepted = "Механик в пути. Выезд оплачен: $%d. Прибытие через %s.",
    pay_failed = "Оплата не прошла: %s",
    arrived = "Хорошо, я здесь. Скажите, что нужно.",
    job_done = "Всё готово. Звоните в любое время.",
    no_car = "Where's the car? I can't work on a car that isn't here. Call-out stays paid.",
    no_route = "Sorry, there was no proper route to you. We are sending him straight to your spot.",
    gave_up = "I drove all the way out here and you're gone? Call-out stays paid. Next time, wait for me.",
    too_hot = "Too much heat around you. I'm out of here. Call-out stays paid.",
    on_mission = "Похоже, вы заняты. Я поеду обратно. Выезд оплачен.",
    no_spawn = "Sorry, we couldn't get a van out to you. Your $%d were refunded.",
    working = "Минутку...",
    nothing = "Делать нечего, ваша машина в порядке.",
    done_drivable = "Она снова работает.",
    done_refuel = "Бак полон.",
    done_repair = "Как новая.",
    done_wash = "Чисто до блеска.",
    done_all = "Полное обслуживание, всё готово.",
    row_drivable = "Ремонт двигателя  (%d%% повреждено)  $%s",
    row_refuel = "Заправка  $%s",
    row_repair = "Ремонт  (%d%% повреждено)  $%s",
    row_wash = "Мойка  $%s",
    row_all = "Полное обслуживание  $%s",
    row_done = "Это всё, спасибо",
    row_not_needed = "%s  (не требуется)",
}

local function log(s: string)
    vise.log(TAG .. s)
end

local function notice(title: string, body: string, seconds: number?)
    log("notice: " .. title .. " | " .. body)
    if type(vise.gameui) == "table" and type(vise.gameui.notice) == "function" then
        local ok, id, why = pcall(vise.gameui.notice, "tip", title, body, nil, seconds or 8)
        if not ok or type(id) ~= "number" then
            log("notice refused: " .. tostring(if ok then why else id))
        end
    end
end

---------------------------------------------------------------------------------------------------------
-- Game state checks

local function player_ped(): string?
    local ok, me = pcall(N, "PLAYER::PLAYER_PED_ID", "->h")
    if ok and type(me) == "string" and vise.native.handle_valid(me) then
        return me
    end
    return nil
end

local function player_vehicle(): string?
    local me = player_ped()
    if me == nil then
        return nil
    end
    local okV, inveh = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", me, false)
    if not okV or inveh ~= true then
        return nil
    end
    local ok, veh = pcall(N, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", me, false)
    if ok and type(veh) == "string" and vise.native.handle_valid(veh) then
        return veh
    end
    return nil
end

local function mission_active(): boolean
    return vise.story ~= nil and type(vise.story.is_mission_active) == "function"
        and vise.story.is_mission_active() == true
end

-- No native says "the phone screen is open" for sure, so we read three phone values
-- and treat any change from the moment of the call as "the phone was put away".
local function phone_signature(): (string, number?)
    local me = player_ped()
    if me == nil then
        return "?", nil
    end
    local okA, active = pcall(N, "MOBILE::_IS_PED_MOBILE_PHONE_ACTIVE", "h->b", me)
    local okS, state = pcall(N, "MOBILE::_GET_MOBILE_PHONE_STATE_FOR_PED", "h->i32", me)
    local okP, pid = pcall(N, "PLAYER::GET_PLAYER_INDEX", "->i32")
    local okM, mode = false, nil
    if okP and type(pid) == "number" then
        okM, mode = pcall(N, "MOBILE::_GET_PLAYER_MOBILE_PHONE_MODE", "i32->i32", pid)
    end
    return string.format("active=%s state=%s mode=%s",
        if okA then tostring(active) else "ERR",
        if okS then tostring(state) else "ERR",
        if okM then tostring(mode) else "ERR"), if okS and type(state) == "number" then state else nil
end

-- The player puts the phone away. Tested in 1.0.2.1 without success (dev5-dev18):
-- closing all UI apps (blank screen, phone stays in hand), a simulated back press
-- (ignored by the phone), and setting the phone state 4/5/-1 (plays the put-away
-- animation, but the contacts app raises the phone again; closing the apps then leaves
-- a black phone that only goes away when leaving the vehicle). Not worth the risk.

local function wanted_level(): number
    local okP, pid = pcall(N, "PLAYER::GET_PLAYER_INDEX", "->i32")
    if not okP or type(pid) ~= "number" then
        return 0
    end
    local ok, w = pcall(N, "PLAYER::GET_PLAYER_WANTED_LEVEL", "i32->i32", pid)
    return if ok and type(w) == "number" then w else 0
end

-- "bike" for motorcycles and ATVs, "car" for everything else
local function vehicle_kind(veh: string): string
    local okM, model = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", veh)
    if not okM or type(model) ~= "number" then
        return "car"
    end
    local okB, bike = pcall(N, "VEHICLE::IS_THIS_MODEL_A_BIKE", "u64->b", model)
    local okQ, quad = pcall(N, "VEHICLE::IS_THIS_MODEL_A_QUADBIKE", "u64->b", model)
    if (okB and bike == true) or (okQ and quad == true) then
        return "bike"
    end
    return "car"
end

local function bank(): number
    if not vise.native.resolve("VISE::_ADD_CASH") then
        return -1
    end
    local ok, v = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", BANK, 0)
    return if ok and type(v) == "number" then v else -1
end

---------------------------------------------------------------------------------------------------------
-- Service state

local cooldownUntil = 0.0 -- vise.time.clock() value until which the dispatcher is busy
local serviceShop: number? = nil -- index into SHOPS while a mechanic is on his way (step 2)

-- Returns the refusal text, or nil and the vehicle kind ("car"/"bike") when a job is possible.
local function check_job(): (string?, string?)
    if serviceShop ~= nil then
        return TEXT.busy, nil
    end
    if vise.time.clock() < cooldownUntil then
        return TEXT.cooldown, nil
    end
    if mission_active() then
        return TEXT.mission, nil
    end
    if wanted_level() > 0 then
        return TEXT.wanted, nil
    end
    local veh = player_vehicle()
    if veh == nil then
        return TEXT.no_vehicle, nil
    end
    local money = bank()
    if money < 0 then
        return TEXT.no_bank, nil
    end
    if money < CALLOUT_FEE then
        return string.format(TEXT.no_money, CALLOUT_FEE), nil
    end
    return nil, vehicle_kind(veh)
end

---------------------------------------------------------------------------------------------------------
-- Phone call
--   1. "closing": the mod puts the phone away (the game's list menu would sit under it).
--   2. "ringing": the call banner of the game shows "Dialing..." and two ring tones play.
--      (VISE's call screen exists once the game made its own first call this session;
--      without it a notice stands in.)
--   3. "answered": the dispatcher checks the job and answers on the banner.
--   4. Hang up; with the job accepted the shop list opens.

local clock = 0.0
local menuOpen = false
local call: { phase: string, at: number, hintAt: number?, deadline: number,
    lastSig: string, kind: string?, refusal: string?, awayAt: number?, backWasDown: boolean }? = nil

-- Our call banner, bottom right like the game's own (green phone, name, status, and
-- the call time once connected). It stays up while the shop list is open.
local banner: { name: string, status: string, since: number? }? = nil
local function call_time(since: number?): string
    if since == nil then
        return ""
    end
    local t = math.max(0, math.floor(clock - since))
    return string.format("%d:%02d", t // 60, t % 60)
end
UI.hud(function(_dt: number)
    local b = banner
    if b == nil then
        return
    end
    local Draw = UI.draw
    local w, h = 396, 78
    local x = Draw.width() - w - 34
    local y = 1080 - h - 30
    Draw.shadow(x, y, w, h, 16, { 0, 0, 0, 0.45 })
    Draw.round_rect(x, y, w, h, 14, { 18, 20, 27, 0.92 })
    Draw.frame(x + 1, y + 1, w - 2, h - 2, 1, { 255, 255, 255, 0.07 })
    Draw.rect(x + 7, y + 14, 3, h - 28, { 31, 158, 74, 0.95 })
    local icon = Draw.picture(PHONE_ICON)
    if icon ~= nil then
        Draw.image(icon, x + 18, y + 12, 54, 54)
    end
    local tx = x + 86
    local timeText = call_time(b.since)
    local timeW = if timeText ~= "" then Draw.measure(timeText, 18, "plain") + 14 else 0
    Draw.text(b.name, tx, y + 17, { size = 21, face = "bold", color = { 255, 255, 255, 1 }, max_width = w - 100 - timeW })
    Draw.text(b.status, tx, y + 45, { size = 20, color = { 186, 189, 198, 1 }, max_width = w - 100 })
    if timeText ~= "" then
        Draw.text(timeText, x + w - 16, y + 19, { size = 18, color = { 140, 214, 160, 1 }, align = "right" })
    end
end)

local function call_banner(status: string?, connected: boolean?)
    if status == nil then
        banner = nil
        return
    end
    local since = if banner ~= nil then banner.since else nil
    if connected and since == nil then
        since = clock
    end
    banner = { name = CONTACT_NAME, status = status, since = if connected then since else nil }
end


local start_service: (index: number) -> () -- defined in the service section below

local function back_down(): boolean
    local ok, down = pcall(N, "PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, BACK_INPUT)
    return ok and down == true
end

local function start_call()
    if menuOpen or call ~= nil then
        log("call ignored: a call or the shop list is still open")
        return
    end
    local sig = phone_signature()
    log("calling " .. CONTACT_NAME .. " (phone now: " .. sig .. ")")
    call = { phase = "closing", at = clock, hintAt = clock + PHONE_HINT_AFTER,
        deadline = clock + PHONE_AWAY_TIMEOUT, lastSig = sig, kind = nil, refusal = nil, awayAt = nil,
        backWasDown = back_down() }
end

local function end_call()
    local c = call
    call = nil
    if c == nil then
        return
    end
    call_banner(nil)
    if c.kind ~= nil then
        local ok, err = pcall(start_service, 1)
        if not ok then
            log("service start failed: " .. tostring(err))
        end
    end
end

local function update_call()
    local c = call
    if c == nil then
        return
    end
    if c.phase == "closing" then
        if clock > c.deadline then
            call = nil
            log("phone was not put away (" .. c.lastSig .. "); call dropped")
            return
        end
        local sig = phone_signature()
        if sig ~= c.lastSig then
            log("phone values: " .. c.lastSig .. " -> " .. sig)
            c.lastSig = sig
        end
        if c.hintAt ~= nil and clock >= c.hintAt then
            c.hintAt = nil
            if c.awayAt == nil then
                notice(CONTACT_NAME, TEXT.put_away, 4)
            end
        end
        -- The phone is away once the player pressed the back key (a fresh press; the call
        -- starts PHONE_AWAY_DELAY after the last one, in case one press only went back a
        -- screen).
        local down = back_down()
        if down and not c.backWasDown then
            c.awayAt = clock
            log("back key pressed: phone going away")
        end
        c.backWasDown = down
        -- after our steps: the phone is down once state is -1 and no phone task runs,
        -- and it has to stay that way for AWAY_STABLE seconds
        if c.awayAt == nil or clock < c.awayAt + PHONE_AWAY_DELAY then
            return
        end
        c.phase = "ringing"
        c.at = clock + RING_TIME
        call_banner(TEXT.dialing)
        if not GameUI.sound(RING_SOUND) then
            log("ring tone could not be played (" .. RING_SOUND .. ")")
        end
    elseif c.phase == "ringing" then
        if clock < c.at then
            return
        end
        local refusal, kind = check_job()
        c.refusal = refusal
        c.kind = if refusal == nil then kind else nil
        log("dispatch picked up: " .. (if refusal == nil then ("shop list for a " .. tostring(kind)) else ("refused - " .. refusal)))
        call_banner(if refusal == nil then TEXT.connected_status else TEXT.cant_help, true)
        if refusal ~= nil then
            notice(CONTACT_NAME, refusal, ANSWER_TIME + 3)
        end
        c.phase = "answered"
        local stay = if refusal == nil then 1.0 else ANSWER_TIME
        if refusal == TEXT.cooldown then
            if GameUI.sound(BUSY_LINE.file) then
                stay = math.max(ANSWER_TIME, BUSY_LINE.seconds + PICKUP_PAUSE)
            else
                log("busy line could not be played (" .. BUSY_LINE.file .. ")")
            end
        end
        if refusal == nil and #PICKUP_LINES > 0 then
            local line = PICKUP_LINES[math.random(1, #PICKUP_LINES)]
            if GameUI.sound(line.file) then
                stay = line.seconds + PICKUP_PAUSE
            else
                log("pickup line could not be played (" .. line.file .. ")")
            end
        end
        c.at = clock + stay
    elseif c.phase == "answered" then
        if clock >= c.at then
            end_call()
        end
    end
end

---------------------------------------------------------------------------------------------------------
-- Step 2: the mechanic's van
-- Natives tested with mtn_van_probe (dev, 2026-12-19): VISE::_CREATE_VEHICLE/_CREATE_PED
-- (queued; found again with GET_CLOSEST_VEHICLE flags 70 / GET_CLOSEST_PED), peds arrive
-- hidden (SET_ENTITY_VISIBLE), PED::SET_PED_INTO_VEHICLE, TASK_VEHICLE_DRIVE_TO_COORD
-- with the model as u64, TASK_LEAVE_VEHICLE and TASK_GO_TO_ENTITY.

local WAIT_MIN, WAIT_MAX = 10.0, 17.0 -- seconds before the van leaves the shop
local SPAWN_MIN, SPAWN_MAX = 110.0, 160.0 -- metres from you where the van starts
local DRIVE_SPEED = 15.0 -- m/s on the way
local SLOW_SPEED = 5.0 -- m/s for the last metres
local SLOW_FROM = 45.0 -- metres from the parking spot to slow down
local DRIVE_TIMEOUT = 60.0 -- seconds; after this the van is simply put at the parking spot
local PARKED_AT = 9.0 -- metres from the spot that count as arrived
local DRIVING_STYLE = 786603 -- normal: stops at lights, goes round cars
local NEAREST_FLAGS = 70 -- GET_CLOSEST_VEHICLE flags that find cars a script made
local GIVE_UP_DISTANCE = 400.0 -- you drove this far from where you called: he gives up
local STUCK_TIME = 12.0 -- no real progress for this long: the van is moved closer
local DESPAWN_DISTANCE = 180.0 -- leaving: removed once this far away
local DESPAWN_TIME = 60.0 -- leaving: removed after this long anyway

local svc: { [string]: any }? = nil -- the running service (one at a time)

local function valid(h: any): boolean
    if type(h) ~= "string" or #h ~= 16 or not vise.native.handle_valid(h) then
        return false
    end
    local ok, exists = pcall(N, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
    return ok and exists == true
end

local function coords(h: string): (number, number, number)
    return N("ENTITY::GET_ENTITY_COORDS", "h,b->v3", h, true)
end

local function dist2d(ax: number, ay: number, bx: number, by: number): number
    return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
end

local function road_node(x: number, y: number, z: number): (number?, number?, number?, number?)
    local at, hd = buffer.create(16), buffer.create(16)
    local ok, found = pcall(N, "PATH::GET_CLOSEST_VEHICLE_NODE_WITH_HEADING", "v3,buf,buf,i32->b", x, y, z, at, hd, 0)
    if not ok or found ~= true then
        return nil, nil, nil, nil
    end
    local nx, ny, nz, nh = buffer.readf32(at, 0), buffer.readf32(at, 4), buffer.readf32(at, 8), buffer.readf32(hd, 0)
    if nx ~= nx or (nx == 0 and ny == 0) then
        return nil, nil, nil, nil
    end
    return nx, ny, nz, nh
end

local function pay(amount: number): (boolean, string?)
    local before = bank()
    if before < 0 then
        return false, "the bank can't be reached"
    end
    if amount > before then
        return false, "not enough money in the bank"
    end
    local ok, after = pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", BANK, -amount)
    if not ok or after ~= before - amount then
        return false, "the bank refused"
    end
    return true, nil
end

local function refund(amount: number)
    pcall(N, "VISE::_ADD_CASH", "u32,i64->i64", BANK, amount)
end

local function delete_entity(h: any)
    if not valid(h) then
        return
    end
    pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", h, true, true)
    local b = buffer.create(16)
    buffer.writestring(b, 0, h)
    pcall(N, "ENTITY::DELETE_ENTITY", "buf->", b)
end

local function remove_blip()
    local s = svc
    if s ~= nil and s.blip ~= nil then
        pcall(GameUI.remove_blip, s.blip)
        s.blip = nil
    end
end

local job_cleanup: () -> () = function() end -- defined in the job section below

local function end_service(deleteNow: boolean)
    local s = svc
    if s == nil then
        return
    end
    job_cleanup()
    remove_blip()
    if deleteNow then
        delete_entity(s.mech)
        delete_entity(s.van)
    end
    for _, m in { s.vanModel, s.mechModel } do
        if m ~= nil then
            pcall(N, "STREAMING::SET_MODEL_AS_NO_LONGER_NEEDED", "u64->", m)
        end
    end
    svc = nil
    serviceShop = nil
end

local function say(text: string, seconds: number?)
    local s = svc
    notice(if s ~= nil then s.shop.name else CONTACT_NAME, text, seconds or 8)
end

-- A road point SPAWN_MIN..SPAWN_MAX away from you, out of sight (tries 10 directions).
local function spawn_point(px: number, py: number, pz: number): (number?, number?, number?, number?)
    local start = math.random() * math.pi * 2
    for i = 0, 9 do
        local a = start + i * (math.pi * 2 / 10)
        local d = SPAWN_MIN + math.random() * (SPAWN_MAX - SPAWN_MIN)
        local nx, ny, nz, nh = road_node(px + math.cos(a) * d, py + math.sin(a) * d, pz)
        if nx ~= nil and dist2d(nx, ny, px, py) >= SPAWN_MIN * 0.6 then
            return nx, ny, nz, nh
        end
    end
    return nil, nil, nil, nil
end

-- Where the van parks: on the road about PARK_GAP metres from you, on the side the van
-- comes from (so it stops short of your car instead of driving into it).
local PARK_GAP = 12.0
local function parking_spot(fromX: number, fromY: number): (number?, number?, number?)
    local me = player_ped()
    if me == nil then
        return nil, nil, nil
    end
    local x, y, z = coords(me)
    local d = dist2d(x, y, fromX, fromY)
    local gx, gy = x, y
    if d > 1 then
        gx, gy = x + (fromX - x) / d * PARK_GAP, y + (fromY - y) / d * PARK_GAP
    end
    local nx, ny, nz = road_node(gx, gy, z)
    if nx ~= nil and dist2d(nx, ny, gx, gy) < 25 and dist2d(nx, ny, x, y) > 6 then
        return nx, ny, nz
    end
    return gx, gy, z
end

local function wake_van(s)
    pcall(N, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", s.van, false)
    pcall(N, "VEHICLE::SET_VEHICLE_HANDBRAKE", "h,b->", s.van, false)
    pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_ON", "h,b,b,b->", s.van, true, true, false)
end

local function drive_to(s, x: number, y: number, z: number, speed: number, stopRange: number)
    pcall(N, "TASK::CLEAR_PED_TASKS", "h,b->", s.mech, false)
    local ok, err = pcall(N, "TASK::TASK_VEHICLE_DRIVE_TO_COORD", "h,h,v3,f32,i32,u64,i32,f32,f32->",
        s.mech, s.van, x, y, z, speed, 0, s.vanModel, DRIVING_STYLE, stopRange, 20.0)
    if not ok then
        log("drive task refused: " .. tostring(err))
    end
end

local function drive_away(s)
    pcall(N, "TASK::CLEAR_PED_TASKS", "h,b->", s.mech, false)
    local ok, err = pcall(N, "TASK::TASK_VEHICLE_DRIVE_WANDER", "h,h,f32,i32->", s.mech, s.van, DRIVE_SPEED, DRIVING_STYLE)
    log("van drives off (wander): " .. tostring(ok) .. " " .. (if ok then "" else tostring(err)))
end

local function leave(reason: string?, phaseText: string?)
    local s = svc
    if s == nil then
        return
    end
    if reason ~= nil then
        say(reason, 9)
    end
    remove_blip()
    cooldownUntil = if NO_COOLDOWN then 0.0 else vise.time.clock() + 60.0 + math.random() * 540.0
    log(string.format("mechanic leaves (%s); dispatcher busy for %.0f s", phaseText or "done", cooldownUntil - vise.time.clock()))
    if not (valid(s.van) and valid(s.mech)) then
        end_service(true)
        return
    end
    s.phase = "leaving"
    s.at = clock
    local okIn, inside = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", s.mech, false)
    if okIn and inside == true then
        drive_away(s)
        s.drivingAway = true
    else
        pcall(N, "TASK::TASK_ENTER_VEHICLE", "h,h,i32,i32,f32,i32,i32->", s.mech, s.van, -1, -1, 2.0, 1, 0)
        s.drivingAway = false
    end
end

start_service = function(index: number)
    local shop = SHOPS[index]
    if svc ~= nil then
        notice(shop.name, TEXT.busy, 6)
        return
    end
    local ok, why = pay(CALLOUT_FEE)
    if not ok then
        notice(shop.name, string.format(TEXT.pay_failed, tostring(why)), 8)
        log("call-out not paid: " .. tostring(why))
        return
    end
    local me = player_ped()
    local cx, cy, cz = 0, 0, 0
    if me ~= nil then
        cx, cy, cz = coords(me)
    end
    local vanKey = if math.random() < 0.5 then "speedo" else "bison" -- both tested in game
    local wait = WAIT_MIN + math.random() * (WAIT_MAX - WAIT_MIN)
    svc = {
        shop = shop, phase = "waiting", at = clock + wait, callX = cx, callY = cy, callZ = cz,
        vanModel = VANS[vanKey] or VANS[FALLBACK_VAN], vanKey = vanKey,
        mechModel = MECHANICS[math.random(1, #MECHANICS)],
        van = nil, mech = nil, blip = nil, tries = 0, car = player_vehicle(),
    }
    serviceShop = index
    local eta = wait + (SPAWN_MIN + SPAWN_MAX) / 2 / 11.0
    local etaText = if eta < 90 then "a minute" else string.format("%d minutes", math.floor(eta / 60 + 0.5))
    say(string.format(TEXT.accepted, CALLOUT_FEE, etaText), 9)
    log(string.format("service started: %s, van %s, leaves the shop in %.0f s", shop.name, vanKey, wait))
end

local function find_spawned_van(s): string?
    local ok, v = pcall(N, "VEHICLE::GET_CLOSEST_VEHICLE", "v3,f32,u64,i32->h", s.sx, s.sy, s.sz, 10.0, s.vanModel, NEAREST_FLAGS)
    return if ok and valid(v) then v else nil
end

local function find_spawned_mech(s): string?
    local out = buffer.create(16)
    local ok, found = pcall(N, "PED::GET_CLOSEST_PED", "v3,f32,b,b,buf,b,b,b,b->b",
        s.sx + 3, s.sy, s.sz, 15.0, true, true, out, false, false, false, false)
    if not ok or found ~= true then
        return nil
    end
    local h = buffer.readstring(out, 0, 16)
    if not valid(h) or h == player_ped() then
        return nil
    end
    -- the model value comes back in a format that did not match the hash string in game
    -- (dev20: "spawned mechanic not found"); the spawn point is 200+ m away on a road,
    -- so the closest ped there is ours. The model is only logged.
    local _, m = pcall(N, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
    if not s.modelLogged then
        s.modelLogged = true
        log("mechanic candidate model: " .. type(m) .. " " .. tostring(m) .. " (wanted " .. tostring(s.mechModel) .. ")")
    end
    return h
end


---------------------------------------------------------------------------------------------------------
-- The job: what the mechanic does at your car
--   When he stands next to you a list opens: repair / wash / refuel. The price follows the
--   damage and the vehicle class; rows that are not needed are greyed out.

local MENU_GAP = 0.3 -- pause before the menu opens again (a leftover key press would cancel it)
local MENU_EARLY_CANCEL = 0.5
local WORK_TIME = 6.0 -- seconds he spends on one job
local CAR_MAX_DISTANCE = 60.0 -- the car must still be this close to you

local function clampf(v: number, lo: number, hi: number): number
    return math.max(lo, math.min(hi, v))
end

local function money_text(n: number): string
    local out = tostring(math.floor(n))
    while true do
        local r, k = string.gsub(out, "^(-?%d+)(%d%d%d)", "%1,%2")
        out = r
        if k == 0 then
            break
        end
    end
    return out
end

local function round5(n: number): number
    return math.floor(n / 5 + 0.5) * 5
end

local function float_of(name: string, car: string, default: number): number
    local ok, v = pcall(N, name, "h->f32", car)
    return if ok and type(v) == "number" and v == v then v else default
end

local function burst_tyres(car: string): number
    local n = 0
    for wheel = 0, 5 do
        local ok, burst = pcall(N, "VEHICLE::IS_VEHICLE_TYRE_BURST", "h,i32,b->b", car, wheel, false)
        if ok and burst == true then
            n += 1
        end
    end
    return n
end

type Job = { id: string, needed: boolean, price: number, dmg: number? }

-- What is wrong with the car and what each job would cost.
local CLASS_FACTOR: { [number]: number } = {
    [0] = 1.0, [1] = 1.2, [2] = 1.5, [3] = 1.8, [4] = 1.8, [5] = 5.0, [6] = 10.0, [7] = 20.0,
    [8] = 0.8, [9] = 1.8, [12] = 1.2, [20] = 2.0,
}

local function class_factor(car: string): (number, number)
    local ok, c = pcall(N, "VEHICLE::GET_VEHICLE_CLASS", "h->i32", car)
    if ok and type(c) == "number" then
        return CLASS_FACTOR[c] or 1.5, c
    end
    return 1.0, -1
end

local function job_offers(car: string): { Job }
    local factor, class = class_factor(car)
    local engine = clampf(float_of("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", car, 1.0), 0, 1) * 1000
    local body = clampf(float_of("VEHICLE::GET_VEHICLE_BODY_HEALTH", car, 1.0), 0, 1) * 1000
    local tank = clampf(float_of("VEHICLE::GET_VEHICLE_PETROL_TANK_HEALTH", car, 1.0), 0, 1) * 1000
    local dirt = clampf(float_of("VEHICLE::GET_VEHICLE_DIRT_LEVEL", car, 0), 0, 15)
    local tyres = burst_tyres(car)
    local engineDmg = (1000 - engine) / 1000
    local bodyDmg = (1000 - body) / 1000
    local tankDmg = (1000 - tank) / 1000
    local onFire = false
    do
        local okF, f = pcall(N, "FIRE::IS_ENTITY_ON_FIRE", "h->b", car)
        onFire = okF and f == true
    end
    local combinedDmg = clampf(0.35 * engineDmg + 0.5 * bodyDmg + 0.15 * tankDmg + 0.04 * tyres, 0, 1)
    local repairShare = math.floor(combinedDmg * 100 + 0.5)
    local repairNeeded = engine < 990 or body < 990 or tank < 990 or tyres > 0 or onFire
    local repair = round5((100 + 900 * combinedDmg) * factor)
    local wash = round5((35 + 3 * dirt) * factor)
    local refuel = round5(60 * factor)
    log(string.format("job offers: engine %.2f body %.2f tank %.2f dirt %.1f burst tyres %d fire %s class %d factor %.1f", engine / 1000, body / 1000, tank / 1000, dirt, tyres, tostring(onFire), class, factor))
    return {
        { id = "repair", needed = repairNeeded, price = repair, dmg = repairShare },
        { id = "wash", needed = dirt > 0.1, price = wash },
        { id = "refuel", needed = true, price = refuel },
    }
end

-- After SET_VEHICLE_FIXED the game lifts the engine again a moment later, so the old
-- engine value is put back for a short while (bodywork job only).
local engineHold: { car: string, value: number, untilT: number, nextT: number }? = nil

-- Does the work. Returns the "done" text.
local function do_job(car: string, id: string): string
    local function fix_all()
        pcall(N, "VEHICLE::SET_VEHICLE_FIXED", "h->", car)
        pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", car, 1.0)
        pcall(N, "VEHICLE::SET_VEHICLE_BODY_HEALTH", "h,f32->", car, 1.0)
        pcall(N, "VEHICLE::SET_VEHICLE_PETROL_TANK_HEALTH", "h,f32->", car, 1.0)
        for wheel = 0, 5 do
            pcall(N, "VEHICLE::SET_VEHICLE_TYRE_FIXED", "h,i32->", car, wheel)
        end
    end
    local function wash()
        pcall(N, "VEHICLE::SET_VEHICLE_DIRT_LEVEL", "h,f32->", car, 0.0)
        -- the visible grime also sits in decals (dust, mud): wash those off too
        local ok1 = pcall(N, "GRAPHICS::WASH_DECALS_FROM_VEHICLE", "h,f32->", car, 1.0)
        local ok2 = pcall(N, "GRAPHICS::REMOVE_DECALS_FROM_VEHICLE", "h->", car)
        local ok3 = pcall(N, "VEHICLE::_RESET_ALL_VEHICLE_DIRT", "h->", car)
        log(string.format("wash: decals washed %s, decals removed %s, dirt reset %s", tostring(ok1), tostring(ok2), tostring(ok3)))
    end
    local function refuel()
        -- not tested in game yet; a refused call does nothing
        pcall(N, "VEHICLE::_SET_PETROL_LEVEL_FRACTION", "h,f32->", car, 1.0)
    end
    if id == "repair" then
        pcall(N, "FIRE::STOP_ENTITY_FIRE", "h->", car)
        fix_all()
        return TEXT.done_repair
    elseif id == "refuel" then
        refuel()
        return TEXT.done_refuel
    elseif id == "wash" then
        wash()
        return TEXT.done_wash
    end
    fix_all()
    refuel()
    wash()
    return TEXT.done_all
end

local job: { hoodOpen: boolean?, washed: boolean?, refueled: boolean?, car: string, state: string, offers: { Job }, openedAt: number, waitUntil: number, pending: Job?, doneText: string? }? = nil

-- What the mechanic does while he works (the game has no repair animation we can use):
-- he turns to the car and looks at it; for a repair the hood is open meanwhile.
local HOOD_DOOR = 4

local function begin_work(j, offer)
    local s = svc
    if s ~= nil and valid(s.mech) and valid(j.car) then
        pcall(N, "TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", s.mech, j.car, 1500)
        pcall(N, "TASK::TASK_LOOK_AT_ENTITY", "h,h,i32,i32,i32->", s.mech, j.car, WORK_TIME * 1000 + 1000, 0, 2)
    end
    if offer.id == "repair" and valid(j.car) then
        pcall(N, "VEHICLE::SET_VEHICLE_DOOR_OPEN", "h,i32,b,b->", j.car, HOOD_DOOR, false, false)
        j.hoodOpen = true
    end
end

local function end_work(j)
    if j.hoodOpen then
        j.hoodOpen = false
        if valid(j.car) then
            pcall(N, "VEHICLE::SET_VEHICLE_DOOR_SHUT", "h,i32,b->", j.car, HOOD_DOOR, false)
        end
    end
end

local function job_cleanup_impl()
    if job ~= nil then
        end_work(job)
        if menuOpen then
            pcall(GameUI.close_menu)
            menuOpen = false
        end
        job = nil
    end
end
job_cleanup = job_cleanup_impl

local function begin_job(s)
    local car = s.car
    if not valid(car) then
        car = player_vehicle()
    end
    if not valid(car) then
        leave(TEXT.no_car, "no car")
        return
    end
    job = { car = car, state = "menu", offers = {}, openedAt = 0, waitUntil = clock + 0.5, pending = nil, doneText = nil }
    s.phase = "job"
end

local function finish_job(text: string?)
    job_cleanup()
    leave(text or TEXT.job_done, "job done")
end

local function show_job_menu(j)
    j.offers = job_offers(j.car)
    for _, o in j.offers do
        if (o.id == "wash" and j.washed) or (o.id == "refuel" and j.refueled) then
            o.needed = false
        end
    end
    local rows: { any } = {}
    local labels = {
        drivable = TEXT.row_drivable, refuel = TEXT.row_refuel, repair = TEXT.row_repair,
        wash = TEXT.row_wash, all = TEXT.row_all,
    }
    for _, o in j.offers do
        local text = if o.dmg ~= nil
            then string.format(labels[o.id], o.dmg :: number, money_text(o.price))
            else string.format(labels[o.id], money_text(o.price))
        if o.needed then
            table.insert(rows, text)
        else
            table.insert(rows, { text = string.format(TEXT.row_not_needed, (string.gsub(string.gsub(text, "%s+%$[%d,]+$", ""), "%s+%(%d+%%%s+damaged%)", ""))), enabled = false })
        end
    end
    table.insert(rows, TEXT.row_done)
    local doneRow = #rows
    menuOpen = true
    j.openedAt = clock
    local ok, why = GameUI.menu(rows, {
        on_select = function(row: number, _label)
            menuOpen = false
            j.waitUntil = clock + MENU_GAP
            if row == doneRow then
                finish_job(nil)
                return
            end
            local offer = j.offers[row]
            if offer == nil or not offer.needed then
                return
            end
            local okP, whyP = pay(offer.price)
            if not okP then
                notice(CONTACT_NAME, string.format(TEXT.pay_failed, tostring(whyP)), 6)
                return
            end
            log(string.format("job %s paid: $%d", offer.id, offer.price))
            j.pending = offer
            j.state = "working"
            begin_work(j, offer)
            j.waitUntil = clock + WORK_TIME
            say(TEXT.working, WORK_TIME)
        end,
        on_cancel = function()
            menuOpen = false
            j.waitUntil = clock + MENU_GAP
            if clock - j.openedAt < MENU_EARLY_CANCEL then
                return -- a leftover key press: the same menu opens again
            end
            finish_job(nil)
        end,
    })
    if not ok then
        menuOpen = false
        log("job menu refused: " .. tostring(why))
        j.waitUntil = clock + 2.0
    end
end

local function update_job(s)
    local j = job
    if j == nil then
        return
    end
    if not valid(j.car) then
        finish_job(TEXT.no_car)
        return
    end
    local me = player_ped()
    if me ~= nil then
        local px, py = coords(me)
        local cx, cy = coords(j.car)
        if dist2d(px, py, cx, cy) > CAR_MAX_DISTANCE then
            finish_job(TEXT.no_car)
            return
        end
    end
    local hold = engineHold
    if hold ~= nil then
        if clock >= hold.untilT or hold.car ~= j.car then
            engineHold = nil
        elseif clock >= hold.nextT then
            hold.nextT = clock + 0.15
            pcall(N, "VEHICLE::SET_VEHICLE_ENGINE_HEALTH", "h,f32->", hold.car, hold.value)
        end
    end
    if menuOpen or clock < j.waitUntil then
        return
    end
    if j.state == "working" then
        local offer = j.pending
        j.pending = nil
        if offer ~= nil then
            local text = do_job(j.car, offer.id)
            end_work(j)
            if offer.id == "wash" then
                j.washed = true
            elseif offer.id == "refuel" then
                j.refueled = true
            end
            say(text, 6)
            log("job done: " .. offer.id)
        end
        j.state = "menu"
        j.waitUntil = clock + 1.5
        return
    end
    show_job_menu(j)
end

local function update_service()
    local s = svc
    if s == nil then
        return
    end
    local me = player_ped()
    if me == nil then
        return
    end
    local px, py, pz = coords(me)

    -- during the job: a wanted level or a mission ends it
    if s.phase == "job" then
        if wanted_level() > 0 then
            finish_job(TEXT.too_hot)
            return
        end
        if mission_active() then
            finish_job(TEXT.on_mission)
            return
        end
    end

    -- reasons to give up before he is with you
    if s.phase ~= "leaving" and s.phase ~= "waiting_at_car" and s.phase ~= "job" then
        if wanted_level() > 0 then
            leave(TEXT.too_hot, "wanted level")
            return
        end
        if mission_active() then
            leave(TEXT.on_mission, "mission")
            return
        end
        if dist2d(px, py, s.callX, s.callY) > GIVE_UP_DISTANCE then
            leave(TEXT.gave_up, "player drove off")
            return
        end
    end

    if s.phase == "waiting" then
        if clock < s.at then
            return
        end
        local sx, sy, sz, sh = spawn_point(px, py, pz)
        if sx == nil then
            s.tries += 1
            s.at = clock + 3
            if s.tries >= 5 then
                refund(CALLOUT_FEE)
                say(string.format(TEXT.no_spawn, CALLOUT_FEE), 9)
                log("no road found for the van; refunded")
                end_service(true)
            end
            return
        end
        s.sx, s.sy, s.sz, s.sh = sx, sy, sz + 0.5, sh
        pcall(N, "STREAMING::REQUEST_MODEL", "u64->", s.vanModel)
        pcall(N, "STREAMING::REQUEST_MODEL", "u64->", s.mechModel)
        s.phase = "models"
        s.at = clock + 6
        log(string.format("van starts %.0f m away", dist2d(sx, sy, px, py)))
    elseif s.phase == "models" then
        local okV, lv = pcall(N, "STREAMING::HAS_MODEL_LOADED", "u64->b", s.vanModel)
        local okP, lp = pcall(N, "STREAMING::HAS_MODEL_LOADED", "u64->b", s.mechModel)
        if okV and lv == true and okP and lp == true then
            s.phase = "create_van"
            s.at = clock + 8
        elseif clock > s.at then
            -- an untested model did not load: fall back to the tested ones once
            if not (okV and lv == true) and s.vanModel ~= VANS[FALLBACK_VAN] then
                log("van model " .. s.vanKey .. " did not load; using the Speedo")
                s.vanModel = VANS[FALLBACK_VAN]
                pcall(N, "STREAMING::REQUEST_MODEL", "u64->", s.vanModel)
            end
            if not (okP and lp == true) and s.mechModel ~= FALLBACK_MECHANIC then
                log("mechanic model did not load; using the Auto Mechanic (M)")
                s.mechModel = FALLBACK_MECHANIC
                pcall(N, "STREAMING::REQUEST_MODEL", "u64->", s.mechModel)
            end
            s.at = clock + 6
            s.tries += 1
            if s.tries >= 4 then
                refund(CALLOUT_FEE)
                say(string.format(TEXT.no_spawn, CALLOUT_FEE), 9)
                end_service(true)
            end
        end
    elseif s.phase == "create_van" then
        local ok, r = pcall(N, "VISE::_CREATE_VEHICLE", "u64,v3,f32->i32", s.vanModel, s.sx, s.sy, s.sz, s.sh)
        if ok and r == 1 then
            s.phase = "find_van"
        elseif not ok or clock > s.at then
            log("van not created: " .. tostring(r))
            refund(CALLOUT_FEE)
            say(string.format(TEXT.no_spawn, CALLOUT_FEE), 9)
            end_service(true)
        end
    elseif s.phase == "find_van" then
        local v = find_spawned_van(s)
        if v ~= nil then
            s.van = v
            pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", v, true, true)
            pcall(N, "VEHICLE::SET_VEHICLE_ON_GROUND_PROPERLY", "h,b,i32,b->b", v, false, 0, false)
            s.phase = "create_mech"
            s.at = clock + 8
        elseif clock > s.at then
            log("spawned van not found")
            refund(CALLOUT_FEE)
            say(string.format(TEXT.no_spawn, CALLOUT_FEE), 9)
            end_service(true)
        end
    elseif s.phase == "create_mech" then
        local ok, r = pcall(N, "VISE::_CREATE_PED", "u64,v3,f32->i32", s.mechModel, s.sx + 3, s.sy, s.sz, s.sh)
        if ok and r == 1 then
            s.phase = "find_mech"
            s.at = clock + 10
        elseif not ok or clock > s.at then
            log("mechanic not created: " .. tostring(r))
            refund(CALLOUT_FEE)
            say(string.format(TEXT.no_spawn, CALLOUT_FEE), 9)
            end_service(true)
        end
    elseif s.phase == "find_mech" then
        local m = find_spawned_mech(s)
        if m ~= nil then
            s.mech = m
            pcall(N, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", m, true, true)
            pcall(N, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", m, true)
            pcall(N, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", m, true) -- async peds can arrive hidden
            pcall(N, "PED::SET_PED_INTO_VEHICLE", "h,h,i32->", m, s.van, -1)
            local okB, id = pcall(GameUI.blip, { entity = s.van, text = "Механик" })
            if okB and type(id) == "number" then
                s.blip = id
            end
            s.phase = "driving"
            s.slow = false
            s.lastProgress = clock
            s.driveStart = clock
            s.bestDist = math.huge
            s.retask = clock + 1.0
            log("mechanic on his way")
        elseif clock > s.at then
            log("spawned mechanic not found")
            refund(CALLOUT_FEE)
            say(string.format(TEXT.no_spawn, CALLOUT_FEE), 9)
            end_service(true)
        end
    elseif s.phase == "driving" then
        if not (valid(s.van) and valid(s.mech)) then
            log("van or mechanic gone while driving")
            end_service(true)
            return
        end
        local vx, vy = coords(s.van)
        local tx, ty, tz = parking_spot(vx, vy)
        if tx == nil then
            return
        end
        local d = dist2d(vx, vy, tx, ty)
        if d < s.bestDist - 5 then
            s.bestDist = d
            s.lastProgress = clock
        end
        if not s.forced and clock - (s.driveStart or clock) > DRIVE_TIMEOUT and d >= PARKED_AT then
            -- he has been driving far too long (detour, dead end): he turns up at your car now
            s.forced = true
            local nx, ny, nz, nh = road_node(tx, ty, tz)
            if nx ~= nil then
                pcall(N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", s.van, nx, ny, nz + 0.5, false, false, false, 0.0)
                pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", s.van, nh)
                log(string.format("van took longer than %.0f s: put at the spot (%.0f m from you)", DRIVE_TIMEOUT, dist2d(nx, ny, px, py)))
                say(TEXT.no_route, 8)
                s.lastProgress = clock
                s.bestDist = math.huge
                s.retask = clock
                return
            end
        end
        if d < PARKED_AT then
            local okS, sp = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", s.van)
            if okS and type(sp) == "number" and sp < 1.0 then
                remove_blip()
                pcall(N, "TASK::TASK_LEAVE_VEHICLE", "h,h,i32->", s.mech, s.van, 0)
                s.phase = "getting_out"
                s.at = clock + 2.5
                log("van parked")
            end
            return
        end
        if not s.slow and d < SLOW_FROM then
            s.slow = true
            s.retask = clock
        end
        -- re-aim every few seconds (you may have moved), slower on the last metres
        if clock >= s.retask then
            s.retask = clock + (if s.slow then 2.0 else 6.0)
            drive_to(s, tx, ty, tz, if s.slow then SLOW_SPEED else DRIVE_SPEED, if s.slow then 3.0 else 8.0)
        end
        if clock >= (s.nextLog or 0) then
            s.nextLog = clock + 5
            local okS, sp = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", s.van)
            log(string.format("driving: %.0f m to the spot, speed %.1f, stuck %d", d, if okS and type(sp) == "number" then sp else -1, s.stuckCount or 0))
        end
        if clock - s.lastProgress > STUCK_TIME and d > SLOW_FROM then
            -- stuck: put the van on a road closer to you, a bit closer every time
            s.stuckCount = (s.stuckCount or 0) + 1
            local f = if s.stuckCount == 1 then 0.4 elseif s.stuckCount == 2 then 0.7 else 0.9
            local nx, ny, nz, nh = road_node(vx + (px - vx) * f, vy + (py - vy) * f, pz)
            if nx ~= nil then
                pcall(N, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", s.van, nx, ny, nz + 0.5, false, false, false, 0.0)
                pcall(N, "ENTITY::SET_ENTITY_HEADING", "h,f32->", s.van, nh)
                log(string.format("van was stuck: moved closer (%d)", s.stuckCount))
            end
            s.lastProgress = clock
            s.bestDist = math.huge
            s.retask = clock
        end
    elseif s.phase == "getting_out" then
        if clock >= s.at then
            pcall(N, "TASK::TASK_GO_TO_ENTITY", "h,h,i32,f32,f32,f32,i32->", s.mech, me, -1, 2.5, 1.0, 0.0, 0)
            s.phase = "walking"
            s.at = clock + 25
        end
    elseif s.phase == "walking" then
        if not valid(s.mech) then
            end_service(true)
            return
        end
        local mx, my = coords(s.mech)
        if dist2d(mx, my, px, py) < 3.5 or clock > s.at then
            pcall(N, "TASK::TASK_STAND_STILL", "h,i32->", s.mech, -1)
            say(TEXT.arrived, 8)
            log("mechanic is with you")
            begin_job(s)
        end
    elseif s.phase == "job" then
        update_job(s)
    elseif s.phase == "waiting_at_car" then
        if clock >= s.at then
            leave(TEXT.leaving, "waited long enough")
        end
    elseif s.phase == "leaving" then
        if not (valid(s.van) and valid(s.mech)) then
            end_service(true)
            return
        end
        if not s.drivingAway then
            local okIn, inside = pcall(N, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", s.mech, false)
            if not (okIn and inside == true) and clock - s.at > 20.0 then
                log("mechanic did not get into the van: put in by force")
                pcall(N, "PED::SET_PED_INTO_VEHICLE", "h,h,i32->", s.mech, s.van, -1)
                inside = true
                okIn = true
            end
            if okIn and inside == true then
                log("van drives away")
                wake_van(s)
                drive_away(s)
                s.drivingAway = true
            end
        end
        if s.drivingAway and clock - (s.checkAt or 0) > 4.0 then
            s.checkAt = clock
            local okSp, sp = pcall(N, "ENTITY::GET_ENTITY_SPEED", "h->f32", s.van)
            local speedNow = if okSp and type(sp) == "number" then sp else -1
            log(string.format("van leaving: speed %.1f", speedNow))
            if speedNow >= 0 and speedNow < 0.5 and (s.retries or 0) < 6 then
                s.retries = (s.retries or 0) + 1
                wake_van(s)
                drive_away(s)
                log("van stands still: drive task given again")
            end
        end
        local vx, vy = coords(s.van)
        if dist2d(vx, vy, px, py) > DESPAWN_DISTANCE or clock - s.at > DESPAWN_TIME then
            log("van removed")
            end_service(true)
        end
    end
end

---------------------------------------------------------------------------------------------------------
-- Contacts

local contactId: number? = nil
local nextRegister = 0.0
local reportedUnavailable = false

local function register_contacts()
    if contactId ~= nil then
        return 0
    end
    local pictureKey: string? = nil
    local okPic, key = pcall(vise.gameui.picture_load, PHONE_ICON, "ui_kit_mobile_tuning_network_phone_icon_png")
    if okPic and type(key) == "string" then
        pictureKey = key
    end
    local id, why = GameUI.phone.contact({
        name = CONTACT_NAME,
        subtitle = TEXT.subtitle,
        picture = pictureKey,
        on_call = function(_id)
            start_call()
        end,
    })
    if type(id) == "number" then
        contactId = id
        log("contact '" .. CONTACT_NAME .. "' is in the phone")
        return 0
    end
    if not reportedUnavailable then
        reportedUnavailable = true
        log("contact not added yet (" .. tostring(why) .. "); retrying every " .. REGISTER_RETRY .. " s")
    end
    return 1
end

local allRegistered = false

vise.on_tick(function(dt: number)
    clock += dt
    if not vise.native.available() then
        return
    end
    pcall(GameUI.update)
    pcall(UI.tick, dt)

    if not allRegistered and clock >= nextRegister then
        nextRegister = clock + REGISTER_RETRY
        local ok, missing = pcall(register_contacts)
        if ok and missing == 0 then
            allRegistered = true
        elseif not ok then
            log("contact registration failed: " .. tostring(missing))
        end
    end

    local okS, errS = pcall(update_service)
    if not okS then
        log("service failed: " .. tostring(errS))
    end
    local ok, err = pcall(update_call)
    if not ok then
        log("call failed: " .. tostring(err))
        call = nil
        banner = nil
    end
end)

vise.on_unload(function(reason)
    pcall(end_service, true)
    banner = nil
    if menuOpen then
        pcall(GameUI.close_menu)
    end
    if contactId ~= nil then
        pcall(GameUI.phone.remove, "contact", contactId)
    end
    log("unloaded (" .. tostring(reason) .. ")")
end)

log("v" .. VERSION .. " loaded: " .. #SHOPS .. " shops")
