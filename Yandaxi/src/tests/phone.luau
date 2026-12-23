-- Run with the standalone Luau CLI from the repository root.
local Game = require("./game")
local Ride = require("./controller")
local create = require("./fake_world")
local Phone = require("../scripts/lib/yandaxi_phone")
local UI = require("../scripts/lib/yandaxi_ui")
local function driverKey(u,v)
    for name,c in UI.driverCells do
        if math.round(u*2048)==c[1] and math.round(v*2048)==c[2] then return name end
    end
    error("unrecognized driver sprite")
end
local Glass = require("../scripts/lib/yandaxi_glass")
local install = require("../scripts/yandaxi")
local CHANNEL, ACTION, CLOSE, BACK = 0xC44A10D7, 0xB841988C, 0xDE4D21CB, 0x728E4B44
local function yes() return true end
local function noop() end

do
    local function step(s, cmd, held, safe, dt)
        return Phone.resetStep(s,cmd,held,safe~=false,dt or 0.1)
    end
    local first = Phone.newReset()
    step(first)
    assert(step(first,"accept","key")=="back")
    for _,source in {"pad","wheel","key"} do
        local prompt = Phone.newReset()
        step(prompt,"right")
        for _=1,40 do assert(not step(prompt,nil,source)) end
        assert(prompt.seconds==0)
        for _,reason in {"release","focus","device","frame"} do
            step(prompt)
            step(prompt,"accept",source)
            for _=1,29 do assert(not step(prompt,nil,source)) end
            assert(prompt.seconds>2.8)
            if reason=="release" then step(prompt)
            elseif reason=="focus" then step(prompt,nil,source,false)
            elseif reason=="device" then step(prompt,nil,"other")
            else step(prompt,nil,source,true,2) end
            assert(prompt.seconds==0)
            for _=1,31 do assert(not step(prompt,nil,source)) end
        end
        step(prompt)
        step(prompt,"accept",source)
        for _=1,29 do assert(not step(prompt,nil,source)) end
        assert(step(prompt,nil,source)=="reset")
        for _=1,32 do assert(not step(prompt,nil,source)) end
    end
    print("PASS reset defaults to Back, requires release and three continuous seconds on one device")
end

local function rig(language: (string | boolean)?, tracking: boolean?)
    local sim = create()
    local r: any = {
        sim = sim, pad = "xbox",
        ms = 0, home = true, task = true, ped = "player", width = 1920, height = 1080,
        overlay = true, calls = 0, masks = 0, cancels = 0, plays = 0, stops = 0,
        images = {}, logs = {}, tiles = 0, releases = 0, draws = 0, clip = 0,
        keys = {}, buttons = {}, ringing = false, mission = false, paused = false,
        loading = false, switched = false, camera = true, fadedIn = true,
    }
    local function onScreen(x,y,w,h)
        assert(x >= 0 and y >= 0 and x+w <= r.width and y+h <= r.height, "outside viewport")
    end
    local game = {
        update = function()
            if r.launch then r.open(r.launch) end
            r.launch = nil
        end,
        close_all = function()
            assert(r.tiles == 1)
            r.tiles -= 1
            r.open = nil
        end,
    }
    local app = {register_home = function(opts)
        assert(opts.id == "yandaxi" and opts.label == "Yandaxi Taxi" and opts.icon_key == "key" and r.tiles == 0)
        if r.full then return nil, "grid full" end
        r.tiles += 1
        r.open = opts.on_open
        return 42
    end}
    local host = {
        events = {
            on = function(name, cb)
                if name == "Yandaxi.focus.response.v1" then
                    r.focus = cb
                elseif name == "Yandaxi.locale.response.v1" then
                    r.setLanguage = cb
                else
                    assert(name == "GTA6Wheel.buttons.v1")
                    r.wheel = cb
                end
                return 1
            end,
            emit = function(name,token)
                if name=="Yandaxi.focus.request.v1" then
                    r.focus(not r.background and token)
                    return 0
                end
                assert(name == "Yandaxi.locale.request.v1")
                if language ~= false then r.setLanguage(language or "ru") end
                return 0
            end,
        },
        on_tick = function(cb) r.tick = cb end,
        on_unload = function(cb) r.unload = cb end,
        joaat = function(name) return name end,
        stats = function() return {uptime_ms = r.ms} end,
        log = function(line) table.insert(r.logs, line) end,
        gameui = {
            available = yes,
            save_get = function() return sim.load end,
            mission_flag = function() return r.mission end,
            status = function()
                return "phone=ready; phone_call_screen=ready; phone_app_events=" .. (r.offline and "offline" or "ready")
            end,
            picture_load = function(path)
                assert(path == "media/yandaxi/icon.png")
                return "key"
            end,
            picture_release = function() r.releases += 1 end,
            phone = {
                screen_rect = function() return 0.775,0.445,0.175,0.485 end,
                app_add = noop, app_remove = noop, app_poll = noop,
                is_open = function() return r.home end,
                call_state = function()
                    return {state = if r.ringing then "ringing" else "idle",
                        screen_registered = r.ringing, is_on_call = false}
                end,
            },
        },
        input = {
            pad_type = function() return r.pad end,
            is_down = function(key) return r.keys[key] == true end,
            pad_is_down = function(key) return r.buttons[key] == true end,
        },
        audio = {
            play_at = function(path)
                assert(path == "media/yandaxi/order.wav")
                r.plays += 1
                if r.silent then return nil end
                return 8
            end,
            stop = function(id)
                assert(id == 8)
                r.stops += 1
            end,
        },
        native = {
            available = yes, resolve = sim.resolve, handle_valid = yes,
            call = function(name, sig, a, b, ...)
                assert(not r.rendering, "native called from HUD")
                r.calls += 1
                if name == "MISC::_GET_PAUSE_STATE_FLAGS" then return r.paused end
                if name == "CAMERA::IS_SCREEN_FADED_IN" then return r.fadedIn end
                if name == "CAMERA::IS_GAMEPLAY_CAM_RENDERING" then return r.camera end
                if name == "STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS" then return r.switched end
                if name == "DLC::GET_IS_LOADING_SCREEN_ACTIVE" then return r.loading end
                if name == "PLAYER::PLAYER_PED_ID" then return r.ped end
                if name == "PED::GET_PED_BONE_INDEX" then return if r.lost then -1 else 1 end
                if name == "PED::GET_PED_BONE_COORDS" then
                    local u,_,v=...
                    return u,r.travel or 0,v
                end
                if tracking and name == "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD" then
                    local z,bx,by = ...
                    if r.cab then
                        local scale=1/(1+4*b)
                        buffer.writef32(bx,0,(1280+(455+a*7200-z*60)*scale)/2560)
                        buffer.writef32(by,0,(720+(100+a*60-z*6680)*scale)/1440)
                    else
                        buffer.writef32(bx,0,(1233+a*6580+z*1000)/2560)
                        buffer.writef32(by,0,(775+a*640-z*6640)/1440)
                    end
                    return true
                end
                if name == "PED::IS_PED_RUNNING_MOBILE_PHONE_TASK" then return r.task end
                if name == "UIEVENTS::EVENTS_UI_IS_PENDING" then
                    assert(a == CHANNEL)
                    return r.event ~= nil
                end
                if name == "UIEVENTS::EVENTS_UI_PEEK_MESSAGE" then
                    assert(a == CHANNEL and sig == "u32,buf->b")
                    buffer.writeu32(b, 0, r.kind or ACTION)
                    buffer.writeu32(b, 8, r.event)
                    return true
                end
                if name == "PAD::IS_CONTROL_PRESSED" then return r.holding == true end
                if name == "PAD::SET_CONTROL_VALUE_NEXT_FRAME" then
                    assert(a == 0 and b == "INPUT_GAME_MENU_CANCEL" and r.home)
                    r.cancels += 1
                    return not r.refused
                end
                if name == "PAD::DISABLE_CONTROL_ACTION" then
                    r.masks += 1
                    return
                end
                return sim.call(name,sig,a,b,...)
            end,
        },
        ui = {
            on_hud = function(cb) r.hud = cb end,
            available = function() return r.overlay end,
            viewport_size = function() return r.width, r.height end,
            draw_image = function(path, x, y, w, h, _, _, _, alpha)
                if path:find("/atlas_driver_",1,true) then
                    assert(r.clip==1)
                    local key=driverKey((r.clipLeft-x)/w,(r.clipTop-y)/h)
                    local dir=if path:find("_ru.png",1,true) then "media/yandaxi/" else "media/yandaxi/en/"
                    path=dir..key..".png"
                    if key=="msg_turn" or key=="msg_speed" or key=="msg_damage" then r.reaction=path end
                elseif path:match("/digits%.png$") then
                    assert(r.clip == 1 and math.abs(w/r.clipWidth - 17) < 0.001)
                    assert(x <= r.clipLeft+0.001 and x+w >= r.clipLeft+r.clipWidth-0.001)
                    r.draws += 1
                    local index = math.round((r.clipLeft-x)/r.clipWidth)+1
                    local glyphs = if path:find("/en/",1,true) then "0123456789$.,kms~" else "0123456789$.,kmc~"
                    r.digits ..= glyphs:sub(index,index)
                elseif r.clip==1 and (path:find("e04_profile") or path:find("r_rates") or path:find("dev_") or path:find("city_") or path:find("atlas_trip")) then
                    assert(x<=r.clipLeft+0.001 and y<=r.clipTop+0.001)
                elseif path:match("/r_places%.png$") then
                    assert(r.clip==1 and math.abs(w/r.clipWidth-6)<0.001)
                    local col = math.round((r.clipLeft-x)/r.clipWidth)
                    local row = math.round((r.clipTop-y)*56/h)
                    assert(col>=0 and col<6 and row>=0 and row<56)
                    table.insert(r.labels,row*6+col)
                else
                    onScreen(x, y, w, h)
                end
                table.insert(r.images,path)
                return not r.missing
            end,
            measure_text = function(t) return #t*5,20 end,
            draw_text = function(_,_,t) r.reaction=t end,
            draw_rect = function(x,y,w,h,...)
                if h<3 and h>1 then r.bar=w end
                if r.reaction and h==4 then r.reactionProgress=w/370 end
                onScreen(x,y,w,h,...)
            end,
            draw_line = function(x,y,x2,y2,red,green,blue)
                assert(r.rendering)
                onScreen(x,y,0,0)
                onScreen(x2,y2,0,0)
                r.lines+=1
                r.lineColor={red,green,blue}
            end,
            push_clip_rect = function(x, y, w, h)
                onScreen(x, y, w, h)
                r.clip += 1
                r.clipLeft,r.clipWidth,r.clipTop = x,w,y
            end,
            pop_clip_rect = function() r.clip -= 1 end,
        },
    }
    function r.render()
        r.reaction=nil
        table.clear(r.images)
        r.lines=0
        r.digits,r.labels = "",{}
        r.rendering = true
        r.hud()
        r.rendering = false
        assert(r.clip == 0)
        return r.images[1]
    end
    function r.step(ms)
        -- Long timer tests still represent a running simulation and renderer.
        while ms and ms > 200 do
            r.ms += 200
            r.tick(0.2)
            r.render()
            ms -= 200
        end
        r.ms += ms or 16
        r.tick((ms or 16)/1000)
        r.event = nil
        return r.render()
    end
    function r.init(testHost,display,city,packaged)
        local render = table.clone(UI)
        function render.draw(surface,view,...)
            r.view = view
            return UI.draw(surface,view,...)
        end
        local inputs = {
            profile=require("../scripts/lib/yandaxi_profile"),
            gameUI=game, phoneApp=app, phone=Phone, ui=render, ride=Ride, game=Game,
            random=sim.random, dispatch=sim.dispatch, glass=tracking and Glass, display=display,
            controls=if city then require("../scripts/lib/yandaxi_controls") else nil,
            city=if city then require("../scripts/lib/yandaxi_city") else nil,
        }
        if packaged then
            local deps=table.clone(packaged.deps)
            deps.gameUI,deps.phoneApp,deps.ui=game,app,render
            deps.random,deps.dispatch,deps.display=sim.random,sim.dispatch,display
            packaged.install(testHost or host,deps)
        else
            install(testHost or host,inputs)
        end
        r.render()
        r.step()
    end
    function r.begin()
        r.home, r.task, r.launch = true, true, 42
        assert(r.step() == nil)
    end
    function r.finish()
        r.event, r.home, r.task = CLOSE, false, false
        return r.step()
    end
    r.host = host
    return r
end

local home, offer = "media/yandaxi/home.png", "media/yandaxi/phoneOrder.png"
for _, locale in {"ru","en"} do
    local h = rig(locale,true)
    local dir = if locale=="ru" then "media/yandaxi/" else "media/yandaxi/en/"
    h.init()
    h.launch, h.keys.ENTER = 42,true
    assert(h.step()==dir.."home.png" and h.cancels==0,table.concat(h.logs," ")..table.concat(h.images," "))
    assert(h.step()==dir.."home.png" and h.digits:sub(-2)=="$0",h.digits..table.concat(h.images," "))
    h.keys.ENTER=false
    h.step()
    h.keys.ENTER=true
    assert(h.step()==dir.."home.png")
    h.keys.ENTER=false
    assert(h.step(2000)==dir.."phoneOrder.png" and #h.labels==2)
    h.keys.ENTER=true
    assert(h.step()==dir.."glass/r_pickup.png")
    h.keys.ENTER,h.lost=false,true
    assert(h.step()==nil and h.cancels==0)
    h.begin()
    assert(h.cancels==1 and h.finish()=="media/yandaxi/"..(if locale=="ru" then "" else "en/").."r_pickup.png")
end
print("PASS hand launch, live localized offer, preserved ride on pose loss and fallback")
do
    local h = rig("ru",true)
    h.width=2560
    h.init()
    h.begin()
    assert(h.cancels==1 and h.finish()==home)
end
print("PASS compact view on uncalibrated aspect ratio")
do
    local h = rig("ru",true)
    h.cab=true
    h.init()
    h.launch=42
    local screen="media/yandaxi/home.png"
    assert(h.step()==screen and h.cancels==0)
    h.sim.speed,h.travel=3,0.1
    for _=1,10 do assert(h.step(1000/30)==screen) end
    h.lost=true
    assert(h.step(50)==screen)
    h.lost=false
    h.sim.speed,h.travel=0,0
    assert(h.step()==screen)
    h.ringing=true
    assert(h.step()==nil)
    h.ringing,h.launch=false,42
    assert(h.step()==screen)
    h.lost=true
    assert(h.step(110)==nil and h.cancels==0)
end
print("PASS in-car camera lag compensation, brief jolts and immediate call interruption")
for _, locale in {false, "en", "ru", "de", "invalid"} do
    local localized = rig(locale)
    localized.init()
    localized.begin()
    local directory = if locale == "ru" then "media/yandaxi/" else "media/yandaxi/en/"
    assert(localized.finish() == directory .. "home.png")
    localized.keys.ENTER = true
    localized.step()
    assert(localized.step(2000) == directory .. "phoneOrder.png")
    assert(localized.digits:sub(-1) == (if locale == "ru" then "c" else "s"))
end
print("PASS Russian and English assets, unknown and missing locale fallback")
local r = rig()
r.init()
r.launch = 43
assert(r.step() == nil and r.calls == 0)
for i = 1, 10 do
    local pad = i % 2 == 0
    r.buttons.A, r.keys.ENTER = pad, not pad
    r.begin()
    r.launch = 42
    assert(r.step() == nil and r.cancels == i)
    r.home, r.task = false, false
    assert(r.step() == nil) -- grid disappearance alone
    assert(r.finish() == home)
    assert(r.step() == home and r.plays == i-1)
    r.buttons.A, r.keys.ENTER = false, false
    assert(r.step() == home)
    r.buttons.A, r.keys.ENTER = pad, not pad
    assert(r.step() == "media/yandaxi/home.png" and r.plays == i-1)
    assert(r.step(2000) == offer and r.plays == i)
    local full = r.bar
    assert(r.step(7500) == offer and math.abs(r.bar * 2 - full) < 0.001)
    assert(r.plays == i)
    r.buttons.A, r.keys.ENTER = false, false
    r.step()
    r.buttons.X, r.keys.DELETE = pad, not pad
    assert(r.step() == home)
    assert(r.step() == home and #r.sim.routes == 0)
    r.buttons.X, r.keys.DELETE = false, false
    r.buttons.B, r.keys.BACKSPACE = pad, not pad
    local masks = r.masks
    assert(r.step() == nil and r.masks > masks and r.stops == i)
    masks = r.masks
    assert(r.step() == nil and r.masks > masks)
    r.buttons.B, r.keys.BACKSPACE = false, false
    masks = r.masks
    assert(r.step() == nil and r.masks == masks)
    local calls = r.calls
    assert(r.step() == nil and r.calls == calls)
end
assert(r.tiles == 1 and #r.logs == 11)
for i=2,11 do assert(string.find(r.logs[i],"route 45->164",1,true)) end
print("PASS 10 keyboard/gamepad cycles, release gating, one alert per offer, idle fast path")

for _, key in {"paused", "mission", "ringing", "switched", "loading", "camera", "fadedIn", "overlay"} do
    for stage = 1, 4 do
        local t = rig()
        t.init()
        if stage > 1 then t.begin() end
        if stage > 2 then assert(t.finish() == home) end
        if stage == 4 then
            t.buttons.B = true
            assert(t.step() == nil)
        end
        t[key] = not t[key]
        t.launch, t.keys.ENTER = 42, true
        local masks, cancels = t.masks, t.cancels
        assert(t.step() == nil and t.plays == 0 and t.masks == masks and t.cancels == cancels)
        t[key] = not t[key]
        assert(t.finish() == nil)
    end
end
for _, value in {BACK, 0xE15DE0A1, 0x1234} do
    r.begin()
    r.event = value
    assert(r.step() == nil and r.finish() == nil)
end
r.begin()
assert(r.step(2984) == nil)
assert(r.finish() == nil and string.find(r.logs[#r.logs], "3s"))
assert(r.finish() == nil)
r.event = CLOSE
r.begin()
assert(r.finish() == nil)
r.begin()
r.event = CLOSE
assert(r.step() == nil)
r.home = false
assert(r.step() == nil)
r.task = false
assert(r.step() == home)
r.ped = "new character"
assert(r.step() == nil)
r.refused = true
r.begin()
assert(r.finish() == nil)
print("PASS context priority, stale/late close, foreign events, timeout, ped and grid checks")

local h = rig()
h.init()
h.ms += 500 -- no HUD frames despite ui.available()
h.begin()
assert(h.cancels == 0)
h.begin()
assert(h.finish() == home)
h.width, h.height = 0, 0
assert(h.render() == nil)
local masks = h.masks
assert(h.step(600) == nil and h.masks == masks and h.tiles == 1)
h.width, h.height = 2560, 1440
assert(h.render() == home and h.step() == home)
h.keys.ENTER = true
h.step()
assert(h.step(2000) == offer)
masks = h.masks
h.ms += 500
assert(h.step() == nil and h.masks == masks and h.stops == 1)
assert(h.step() == nil and h.tiles == 1)
h.begin()
assert(h.finish() == offer) -- dismissing the overlay preserved the active invitation
print("PASS stale HUD at launch and display, zero-size viewport and recovery")

for _, key in {"full", "offline", "overlay"} do
    local t = rig()
    t[key] = not t[key]
    t.init()
    t.step(11000)
    t.step()
    assert(t.tiles == 0 and #t.logs == 1 and t.cancels == 0)
end
local t = rig()
t.silent = true
t.init()
t.begin()
assert(t.finish() == home)
for _, size in {{1280,720}, {1920,1080}, {3440,1440}, {3840,2160}, {640,480}, {360,800}} do
    t.width, t.height = size[1], size[2]
    t.keys.ENTER = false
    assert(t.step() == home)
    t.keys.ENTER = true
    t.step()
    assert(t.step(2000) == offer)
    assert(t.step(15000) == home)
end
assert(t.plays == 1 and t.draws > 0)
t.unload("reload")
assert(t.tiles == 0 and t.releases == 1)
t.init()
t.begin()
assert(t.finish() == home and t.tiles == 1)
t.ms += 500
assert(t.render() == nil and t.step() == nil)
t.begin()
assert(t.finish() == home)
t.missing = true
t.step()
t.step()
assert(t.tiles == 0)
local u = rig()
u.init()
u.begin()
assert(u.finish() == home)
local before = u.calls
u.unload("shutdown")
assert(u.calls == before and u.releases == 0 and u.render() == nil)
print("PASS unavailable grid/UI/media, timer expiry, resize, reload, paused tick and shutdown")

local trip, receipt = "media/yandaxi/r_pickup.png", "media/yandaxi/r_bill.png"
local function shows(t, name)
    return table.find(t.images,"media/yandaxi/" .. name .. ".png") ~= nil
end
local x,y,k = UI.layout(1920,1080,nil,nil,nil,nil)
assert(math.abs(410*k-256) < 1 and math.abs(838*k-524) < 1)
assert(math.abs(x+205*k-1656)<0.01 and y>480)
for _, bad in {{0,0,0,1},{0/0,0,1,1},{0,0,1,1.1},{-0.1,0,0.2,0.5}} do
    local left,top,scale = UI.layout(1920,1080,table.unpack(bad))
    assert(left == x and top == y and scale == k)
end
local a = rig()
a.init()
a.begin()
assert(a.finish() == home and shows(a,"v2_xbox_home"))
a.pad, a.buttons.A = "dualshock",true
assert(a.step() == home and shows(a,"v2_ps_home"))
a.buttons.A = false
a.step()
a.buttons.A = true
a.step()
assert(a.step(2000) == offer and shows(a,"ps_offer"))
a.pad, a.buttons.A = "none",false
assert(a.step() == offer and shows(a,"kb_offer"))
a.pad, a.buttons.A = "dualsense",true
assert(a.step() == offer and shows(a,"ps_offer"))
a.buttons.A = false
a.step()
local bar = a.bar
a.paused = true
assert(a.step(20000) == nil)
a.paused = false
a.begin()
assert(a.finish() == offer and a.bar > bar*0.99)
a.buttons.A = true
assert(a.step() == trip and #a.sim.routes == 1 and shows(a,"v2_ps_trip"))
a.buttons.A,a.buttons.B = false,true
assert(a.step() == nil)
a.buttons.B = false
local unlocked = a.masks
a.sim.at(1)
a.step(4300)
assert(a.sim.claims == 1 and a.masks == unlocked and #a.sim.entered == 1)
a.sim.inside,a.sim.sitting,a.sim.walking = true,2,false
a.ringing = true
a.step()
assert(#a.sim.routes == 2 and a.masks == unlocked)
a.ringing = false
a.sim.at(2)
a.step()
a.sim.inside,a.sim.walking = false,true
a.step()
assert(a.sim.writes == 1 and a.sim.balance == 132)
for _ = 1,3 do
    a.begin()
    assert(a.finish() == receipt and shows(a,"atlas_city_ru") and a.digits:find("$32",1,true))
    a.buttons.B = true
    assert(a.step() == nil)
    a.buttons.B = false
    a.step()
end
assert(a.sim.writes == 1 and a.sim.releases == 1)
print("PASS calibration, controller switch, paused offer, hidden GPS and receipt replay")

for _, mode in {"mission","loading","switched","generation","reload","shutdown"} do
    local b = rig()
    b.init()
    b.begin()
    b.finish()
    b.keys.ENTER = true
    b.step()
    b.keys.ENTER = false
    b.step(2000)
    b.keys.ENTER = true
    assert(b.step() == trip)
    b.sim.at(1)
    b.step()
    assert(b.sim.claimed)
    local n = b.calls
    if mode == "reload" or mode == "shutdown" then
        b.unload(mode)
    else
        if mode == "generation" then
            b.sim.stale,b.sim.load = true,2
        else
            b[mode] = true
        end
        assert(b.step() == nil)
    end
    if mode == "shutdown" then
        assert(n == b.calls)
    elseif mode == "generation" then
        assert(not b.sim.invalid and b.sim.releases == 0 and b.sim.stopped == 1)
    else
        assert(b.sim.releases == 1 and b.sim.stopped == 1)
    end
    assert(b.sim.writes == 0)
end
local off = rig()
off.sim.missing = "VISE::_ADD_CASH"
off.init()
off.begin()
assert(off.finish() == home)
off.keys.ENTER = true
assert(off.step() == home and shows(off,"state_money") and off.plays == 0)
print("PASS interruption cleanup, no stale handles and phone independent of ride API")
local customX,customY,customScale = UI.layout(1600,900,0.2,0.1,0.2,0.66)
assert(math.abs(customX+205*customScale-480)<0.001 and math.abs(customY+419*customScale-387)<0.001)
local reuse = rig()
reuse.init()
reuse.begin()
reuse.finish()
for i = 1,3 do
    local sim = reuse.sim
    reuse.keys.ENTER = true
    reuse.step()
    assert(reuse.step(2000) == offer)
    reuse.keys.ENTER = false
    reuse.step()
    reuse.keys.ENTER = true
    assert(reuse.step() == trip)
    reuse.keys.ENTER = false
    sim.at(i*2-1)
    reuse.step(4300)
    sim.inside,sim.walking,sim.sitting = true,false,2
    reuse.step()
    sim.at(i*2)
    reuse.step()
    sim.inside,sim.walking,sim.sitting = false,true,nil
    assert(reuse.step() == receipt)
    reuse.keys.ENTER = true
    assert(reuse.step() == home and sim.balance == 100+32*i and sim.writes == i)
    reuse.keys.ENTER = false
    reuse.step()
    assert(sim.releases == i and sim.stopped == 2*i and sim.deleted == 4*i)
end
print("PASS custom calibration and three consecutive manually requested rides")

do
    local p=rig()
    local s=p.sim
    s.x,s.y,s.z=-2647.9,-6156.8,3.5
    s.fx,s.fy,s.fz=-2699,-6162,3.5
    p.init()
    p.begin()
    assert(p.finish()==home and shows(p,"digits"))
    p.buttons.A=true
    p.step()
    p.step(2000)
    assert(shows(p,"phoneOrder") and p.labels[1]==91 and p.labels[2]==185)
    p.buttons.A=false
    p.step()
    p.buttons.A=true
    p.step()
    assert(shows(p,"r_pickup"))
    assert(s.routes[1].x==-2700.6 and s.routes[1].y==-6161.9)
    p.buttons.A=false
    s.at(1)
    p.step(4300)
    s.inside,s.walking,s.sitting=true,false,2
    p.step()
    assert(shows(p,"r_drive") and s.routes[2].x==-2101.3 and s.routes[2].y==-5675.1)
    s.at(2)
    p.step()
    s.inside,s.walking,s.sitting=false,true,nil
    p.step()
    assert(shows(p,"r_bill") and s.writes==1 and s.balance==132)
end
print("PASS nearby Fleeca pickup, matching art, both GPS targets, single receipt")

local function activeRig(checking, moving)
    local p = rig()
    p.init()
    p.begin()
    p.finish()
    p.sim.ready = not checking
    p.keys.ENTER = true
    p.step()
    p.keys.ENTER = false
    p.step()
    if not checking then
        p.step(2000)
        p.keys.ENTER = true
        assert(p.step() == trip)
        p.keys.ENTER = false
        p.sim.at(1)
        if moving then p.sim.speed=6 end
        p.step()
        assert(p.sim.claimed)
    end
    return p
end
for _, checking in {true,false} do
    for _, mode in {"gameui","native","session","stale"} do
        local p = activeRig(checking)
        local sim = p.sim
        local priorMasks = p.masks
        if mode == "session" or mode == "stale" then
            sim.load = nil
        else
            p.host[mode].available = function() return false end
        end
        assert(p.step(400) == nil and p.masks == priorMasks)
        assert(if checking then sim.deleted == 0 else sim.claimed and sim.stopped == 0)
        p.host.gameui.available,p.host.native.available = yes,yes
        sim.stale = mode == "stale"
        sim.load = if sim.stale then 2 else 1
        p.step()
        if sim.stale then
            assert(not sim.invalid and sim.releases == 0)
        elseif checking then
            assert(sim.deleted == 2)
        else
            assert(sim.releases == 1 and sim.stopped == 1)
        end
        assert(sim.writes == 0)
    end
end
do
    local p = activeRig(true)
    assert(shows(p,"search") and shows(p,"offline") and shows(p,"v2_xbox_search"))
    assert(not shows(p,"state_road") and not shows(p,"trip") and not shows(p,"online"))
    p.step(2000)
    p.buttons.B,p.sim.ready = true,true
    assert(p.step() == nil and p.plays == 1 and p.stops == 0)
    p.step(500)
    assert(p.stops == 0)
    p.ringing = true
    p.step()
    assert(p.stops == 1)
end
do
    local p = activeRig(false)
    p.buttons.B = true
    p.step()
    p.buttons.B = false
    local n = p.masks
    local hint = "media/yandaxi/banner.png"
    assert(p.step(12900) == hint and #p.images >= 1 and p.masks == n)
    for _, value in {"home","task","ringing","paused","camera","overlay"} do
        p[value] = not p[value]
        assert(p.step() == nil,value)
        p[value] = not p[value]
        assert(p.step() == hint and p.masks == n)
    end
    p.ms += 500
    assert(p.render() == nil)
end
print("PASS deferred cleanup, delayed alert during Back and folded boarding prompt")

-- Each controller command must require a fresh press and the prompt must
-- name a command that the current state can actually handle.
local function press(p, button)
    p.buttons[button] = true
    p.step()
    p.buttons[button] = false
    p.step()
end
-- Run the packaged adapter with City enabled. Hook the simulated graphics
-- surface only to capture the view model the player actually sees.
for _,fault in {"none","wheel","keyboard","read","write","focus","finalFocus","pause","call","change","disconnect","release"} do
    local p=rig("ru")
    local data={driver_ratings_v1=string.rep("4",50)}
    p.host.storage={
        get=function(key)
            if fault=="read" then error("unavailable") end
            return data[key]
        end,
        set=function(key,value)
            assert(not p.rendering)
            if fault=="write" and value=="2:0:comfort::" then return false end
            data[key]=value
            return true
        end,
    }
    local emit=p.host.events.emit
    local reply
    p.host.events.emit=function(name,token)
        if name~="Yandaxi.focus.request.v1" then return emit(name,token) end
        reply=not p.background and token
        return 0
    end
    p.init(nil,nil,true)
    local tick=p.tick
    p.tick=function(dt)
        if reply~=nil then p.focus(reply); reply=nil end
        tick(dt)
    end
    p.begin()
    p.finish()
    press(p,"DPAD_RIGHT")
    local ride = p.view
    local original = ride.profile.state
    ride.count,ride.income,ride.history,ride.sound=2,73,{{amount=73}},false
    press(p,"DPAD_DOWN")
    assert(ride.tab=="reset" and not ride.resetPrompt.confirm)
    press(p,"DPAD_RIGHT")
    if fault=="wheel" then
        local update=p.tick
        p.tick=function(dt)
            p.wheel(1)
            update(dt)
        end
    elseif fault=="keyboard" then
        p.keys.ENTER=true
    else
        p.buttons.A=true
    end
    p.step(2300)
    assert(ride.resetPrompt.seconds>=2 and ride.profile.state==original)
    if fault=="finalFocus" then
        p.step(800)
        assert(math.abs(ride.resetPrompt.seconds-2.9)<0.001)
        p.background=true
        p.step(100)
        assert(ride.resetPrompt.pending and ride.profile.state==original)
    elseif fault=="focus" then p.background=true
    elseif fault=="pause" then p.paused=true
    elseif fault=="call" then p.ringing=true
    elseif fault=="change" then p.pad="dualsense"
    elseif fault=="disconnect" then p.pad="none"
    elseif fault=="release" then p.buttons.A=false end
    p.step(1200)
    if fault=="none" or fault=="wheel" or fault=="keyboard" then
        assert(ride.tab=="profile" and not ride.rating and ride.profile.state.trips==0)
        assert(ride.count==0 and ride.income==0 and #ride.history==0)
        assert(require("../scripts/lib/yandaxi_profile").open(p.host.storage).state.trips==0)
    else
        assert(ride.profile.state==original and ride.income==73 and #ride.history==1,fault)
        if fault=="write" or fault=="read" then assert(ride.resetFailed) end
    end
    assert(not ride.sound and p.sim.writes==0)
end
print("PASS shared reset in tick, failed writes, focus loss, pause, calls, release and pad changes")

for _,profile in {{lang="ru"},{lang="ru",legacy="LA"},{lang="en",legacy="corrupt!"}} do
    local p=rig(profile.lang)
    local s, saved = p.sim, {driver_ratings_v1="4",regular_clients_v1=profile.legacy}
    local reads, writes = {}, {}
    p.host.storage = {
        get=function(key)
            reads[key] = true
            return saved[key]
        end,
        set=function(key,value)
            writes[key] = true
            assert(not p.rendering and (s.writes==1 or value=="2:1:comfort:4:"))
            saved[key] = value
        end,
    }
    -- All City draws take their lower bound. Keep dispatch delay at 2 s.
    s.random=function(low) return low end
    p.init(nil,nil,true)
    p.begin()
    assert(p.finish())
    press(p,"DPAD_RIGHT")
    p.keys.Q=true
    p.step()
    assert(not p.view.economy) -- the first half of the developer chord cannot change tariff
    p.keys.E=true
    p.step()
    assert(not p.view.economy)
    assert(shows(p,"dev_"..profile.lang))
    p.keys.Q,p.keys.E=nil,nil
    p.step()
    assert(p.view.dev.experimental)
    press(p,"A") -- opt out for the fixed-fare storage fixture
    press(p,"DPAD_LEFT")
    assert(p.view.devRow==3)
    press(p,"A")
    press(p,"A") -- demand x1.5
    press(p,"B")
    press(p,"B")
    assert(p.view.phase=="home" and not p.view.tab)
    press(p,"A")
    p.step(2100)
    assert(p.view.phase=="offer" and p.view.tariff=="economy" and p.view.amount==36 and p.view.demand==1.5)
    assert(p.view.client==1 and p.view.regular==nil)
    press(p,"A")
    s.at(1)
    p.step(4300)
    s.inside,s.walking,s.sitting=true,false,2
    p.step()
    s.at(2)
    p.step()
    s.inside,s.walking,s.sitting=false,true,nil
    p.step()
    assert(s.writes==1 and s.balance==137 and p.view.receipt.amount==37)
    assert(p.view.receipt.client==1 and p.view.receipt.regular==nil)
    assert(p.view.receipt.review=="great" and p.view.receipt.tip==1)
    assert(p.view.history[1]==p.view.receipt and p.view.count==1)
    assert(reads.driver_ratings_v1 and not writes.driver_ratings_v1 and saved.driver_ratings_v1=="4")
    assert(saved.driver_profile_v2=="2:2:comfort:45:" and saved.driver_profile_backup_v2=="2:1:comfort:4:")
    assert(not reads.regular_clients_v1 and not writes.regular_clients_v1)
    assert(saved.regular_clients_v1==profile.legacy)
    press(p,"A")
    press(p,"DPAD_LEFT")
    press(p,"A")
    assert(p.view.tab=="record" and s.writes==1)
end
print("PASS City ignores legacy client data, preserves ratings, names, payments and reviews")

-- Use the actual City, Game and Ride together. The simulated coordinates
-- describe a straight road of 1144 m, distinct from the pickup ETA of 1234.
local function sampledRide(mode,packaged)
    local p=rig("ru")
    local s=p.sim
    s.random=function(low) return low end
    s.blank=if mode=="broken" then 2 else nil
    s.uncertain=mode=="unknown"
    p.init(nil,nil,true,packaged)
    p.begin()
    p.finish()
    assert(p.view.dev.experimental and p.view.dev.urgent==nil)
    press(p,"A")
    p.step(3400)
    local ride=p.view
    assert(ride.phase=="offer" and ride.estimate and math.abs(ride.meters-397.2)<0.1,mode)
    if mode=="broken" then
        assert(ride.amount==47 and ride.fareType=="fallback" and not ride.urgent and not ride.tripMeters)
        press(p,"X")
        assert(s.writes==0)
        return
    end
    assert(ride.tripSource=="curve" and math.round(ride.tripMeters)==1144)
    assert(ride.amount==49 and ride.urgent and math.ceil(ride.seconds)==85)
    press(p,"A")
    s.at(1)
    p.step(4300)
    s.inside,s.walking,s.sitting=true,false,2
    p.step()
    assert(ride.phase=="drive" and ride.urgent)
    if mode=="paused" then
        local remaining=ride.seconds
        p.paused=true
        p.step(1000)
        assert(ride.seconds==remaining)
        p.paused=false
    elseif mode=="late" then
        p.step(90000) -- after the new deadline, before the old one
        assert(ride.seconds==0)
    elseif mode=="damaged" then
        s.body=0.6
    end
    s.at(2)
    p.step()
    s.inside,s.walking,s.sitting=false,true,nil
    p.step()
    local bill=ride.receipt
    assert(bill and bill.base==49 and bill.rushWon==(mode~="late"),mode)
    assert(ride.profile.state.trips==(if mode=="unknown" then 0 else 1))
    assert(bill.tip==(if mode=="late" then 1 else 3))
    if mode=="unknown" then
        assert(bill.result=="unknown" and not ride.history[1] and ride.income==0)
    else
        assert(bill==ride.history[1] and ride.income==bill.amount and s.balance==100+bill.amount)
    end
    assert(bill.stars==5 and bill.review==(if mode=="late" then "great" else "rush"))
    p.step(1600)
    assert(s.writes==1)
end
for _,mode in {"measured","broken","late","unknown","damaged","paused"} do sampledRide(mode,nil) end
print("PASS City sampled path and deadline through phone, fallback, pause, driving fault and uncertain credit")

for _,mode in {"long frame","pulse","sustained","session","loading","unknown","lost","log failure","stopped","arrived","retry"} do
    local p=rig("ru")
    local s=p.sim
    s.random=function(low) return low end
    p.init(nil,nil,true)
    p.begin()
    p.finish()
    press(p,"A")
    p.step(3400)
    press(p,"A")
    s.at(1)
    p.step(4300)
    s.inside,s.walking,s.sitting=true,false,2
    p.step()
    local ride=p.view
    assert(ride.phase=="drive")
    local stopped=s.stopped
    assert(#s.routes==2)
    s.speed=15
    if mode=="long frame" then
        s.vehicle,s.driver=nil,nil
        p.ms+=30100
        p.tick(30.1)
        assert(ride.phase=="cancel" and s.writes==0)
        continue
    end
    if mode=="lost" then
        s.inside,s.walking,s.sitting=false,true,nil
        p.step(0)
        p.step(0)
        p.step(2200)
        local log=table.concat(p.logs,"\n")
        local _,count=string.gsub(log,"ride seat_missing","")
        assert(count==1 and string.find(log,"ride cancel reason=lost",1,true))
        assert(s.writes==0 and s.leaves==0 and s.releases==1)
        continue
    end
    if mode=="retry" then
        s.at(2)
        s.speed=0
        p.step()
        assert(ride.phase=="exit" and s.leaves==1 and s.writes==0)
        p.step(8200)
        local log=table.concat(p.logs,"\n")
        assert(string.find(log,"leave reason=arrival phase=drive",1,true))
        assert(string.find(log,"leave reason=arrival_retry",1,true))
        s.inside,s.walking,s.sitting=false,true,nil
        p.step()
        assert(ride.receipt and s.writes==1 and s.leaves==2)
        continue
    end
    if mode=="log failure" then p.host.log=function() error("logging unavailable") end end
    if mode=="arrived" then s.at(2) end
    local stationary=mode=="stopped" or mode=="loading" or mode=="arrived"
    if stationary then s.speed=0 end
    p.mission=true
    if mode=="session" then s.stale,s.load=true,2
    elseif mode=="loading" then p.loading=true
    elseif mode=="unknown" then p.mission=nil end
    p.step(1)
    assert(ride.phase=="home" and s.writes==0 and s.leaves==(if stationary then 1 else 0),mode)
    assert(not s.invalid and s.releases==(if mode=="session" then 0 else 1))
    assert(s.stopped==stopped+1)
    if mode=="pulse" or mode=="sustained" or mode=="arrived" then
        if mode=="sustained" then p.step(2500) end
        if mode=="arrived" then s.inside,s.walking,s.sitting=false,true,nil end
        p.mission=false
        p.step()
        assert(ride.phase=="home" and not ride.receipt and s.writes==0)
        assert(s.releases==1 and s.leaves==(if stationary then 1 else 0))
        assert(s.stopped==stopped+1 and #s.routes==2)
    end
    if mode=="log failure" then continue end
    local reason=if mode=="session" or mode=="loading" then mode else "mission"
    local flag=if reason=="mission" and mode~="unknown" then "true" else "nil"
    local log=table.concat(p.logs,"\n")
    local _,leaves=string.gsub(log,"ride leave reason=reset","")
    local _,resets=string.gsub(log,"ride reset ","")
    assert(leaves==s.leaves and resets==1)
    local resetLine=assert(string.match(log,"ride reset [^\n]+"))
    assert(string.find(resetLine,"reason="..reason.." mission="..flag.." phase=drive",1,true))
    if mode=="loading" then assert(string.match(log,"leave reason=reset [^\n]+pos=%? mps=%?")) end
    if mode=="pulse" then
        local expected=string.format("route=45->164 seat=2 pos=%.1f,%.1f,%.1f mps=15.00",s.x,s.y,s.z)
        assert(string.find(resetLine,expected,1,true))
    end
end
print("PASS immediate mission reset, interrupted ride diagnostics, stale cab and single settlement")

for _,tryLeft in {false,true} do
    local p=rig()
    local s,drawn = p.sim,{}
    s.random=function(low) return low end
    local screen={acquire=noop,detach=noop,hud=function(_,view,_,_,mode)
        drawn[mode]=true
        p.view=view
    end}
    p.init(nil,{new=function() return screen end},true)
    p.begin()
    p.finish()
    press(p,"DPAD_RIGHT")
    press(p,"DPAD_UP")
    assert(p.view.tab=="dev")
    press(p,"DPAD_RIGHT")
    press(p,"A")
    press(p,"B")
    press(p,"B")
    press(p,"A")
    press(p,"B")
    p.step(2200)
    assert(drawn.offer and p.view.urgent)
    local price=p.view.amount
    if tryLeft then
        press(p,"DPAD_LEFT")
        assert(p.view.phase=="offer" and p.view.urgent and p.view.amount==price)
    end
    press(p,"A")
    s.at(1)
    p.step(4300)
    s.inside,s.walking,s.sitting=true,false,2
    p.step()
    assert(p.view.phase=="drive" and p.view.distance>100)
    assert(drawn.timer==true)
    assert(s.writes==0)
end
print("PASS gamepad access, fixed folded urgency and timer far from destination")
do
    local p=rig("en")
    p.init(nil,nil,true)
    p.begin()
    p.finish()
    press(p,"A")
    p.step(2200)
    local ride=p.view
    assert(ride.phase=="offer" and ride.remaining>14)
    p.ms+=16000
    p.tick(16)
    assert(ride.phase=="home" and ride.reason=="expired" and p.sim.writes==0)
end
print("PASS one long active frame expires the offer without a second clock")

local function launch()
    local p=rig()
    p.init()
    p.begin()
    assert(p.finish()==home)
    return p
end
do
    local p = launch()
    p.wheel(0x2000)
    p.step()
    assert(shows(p,"v2_income"))
    p.wheel(2)
    assert(p.step() == home)
    p.wheel(2)
    assert(p.step() == home) -- held Back must not also close the phone
    p.step()
    p.wheel(0x4000)
    p.step()
    assert(shows(p,"e04_profile"))
    press(p,"B")
    p.wheel(1)
    p.buttons.A = true
    assert(p.step() == "media/yandaxi/home.png")
    p.buttons.A = false
    assert(p.step(2000) == offer)
    p.wheel(4)
    assert(p.step() == home)
    p.step()
    p.wheel(0x40)
    assert(p.step() == nil)
end
do
    local p = launch()
    press(p,"DPAD_LEFT")
    assert(shows(p,"v2_income") and shows(p,"v2_empty") and shows(p,"v2_xbox_back"))
    p.buttons.B=true
    assert(p.step()==home and p.step(500)==home)
    p.buttons.B=false
    p.step()
    press(p,"DPAD_RIGHT")
    assert(shows(p,"e04_profile") and shows(p,"atlas_city_ru") and shows(p,"v2_on"))
    p.buttons.DPAD_LEFT=true
    p.step(500)
    assert(shows(p,"atlas_city_ru"))
    p.buttons.DPAD_LEFT=false
    p.step()
    press(p,"A")
    assert(shows(p,"v2_off"))
    press(p,"X")
    assert(p.plays==0 and shows(p,"v2_off"))
    press(p,"A")
    press(p,"X")
    assert(p.plays==0 and shows(p,"v2_on"))
    press(p,"A")
    press(p,"B")
    assert(p.render()==home and p.stops==0)
    press(p,"A")
    assert(shows(p,"search") and shows(p,"offline") and p.plays==0)
    p.step(2000)
    assert(shows(p,"phoneOrder") and not p.digits:find("$",1,true) and p.plays==0)
    press(p,"A")
    local s=p.sim
    s.at(1)
    p.step()
    assert(shows(p,"r_board") and shows(p,"atlas_city_ru") and #s.entered==1)
    p.paused=true
    p.step(20000)
    p.paused=false
    p.begin()
    p.finish()
    assert(shows(p,"r_board") and #s.entered==1)
    p.step()
    assert(shows(p,"atlas_city_ru") and #s.entered==1)
    s.inside,s.walking,s.sitting = true,false,2
    p.step()
    assert(shows(p,"r_drive") and not shows(p,"r_board"))
    press(p,"DPAD_RIGHT")
    assert(shows(p,"r_drive") and not shows(p,"v2_on"))
    s.at(2)
    p.step()
    assert(shows(p,"r_zone_exit") and s.writes==0)
    s.inside,s.walking,s.sitting = false,true,nil
    p.step()
    assert(shows(p,"r_bill") and shows(p,"v2_xbox_again") and s.balance==124)
    press(p,"X")
    assert(shows(p,"search"))
    press(p,"X")
    assert(p.render()==home)
    press(p,"DPAD_LEFT")
    assert(shows(p,"r_row") and shows(p,"v2_income"))
    press(p,"A")
    assert(shows(p,"r_bill") and shows(p,"v2_xbox_back"))
    press(p,"B")
    assert(shows(p,"v2_income") and s.writes==1 and s.balance==124)
end
do
    local p=launch()
    press(p,"A")
    press(p,"X")
    assert(p.render()==home and #p.sim.routes==0)
    press(p,"A")
    p.step(2000)
    press(p,"A")
    p.keys.E=true
    p.step()
    assert(shows(p,"r_pickup") and not shows(p,"v2_on"))
    p.keys.E=false
    p.step()
    p.buttons.X=true
    p.step(450)
    assert(shows(p,"v2_confirm") and p.sim.stopped==0)
    p.buttons.X=false
    p.step()
    press(p,"A")
    assert(shows(p,"r_pickup") and not shows(p,"v2_confirm"))
    press(p,"X")
    press(p,"X")
    assert(p.render()==home and shows(p,"v2_cancelled") and p.sim.stopped==1 and p.sim.writes==0)
    p.pad="none"
    p.step()
    p.keys.E=true
    p.step()
    assert(shows(p,"v2_kb_profile"))
    local played=p.plays
    p.keys.E=false
    p.step()
    p.keys.DELETE=true
    p.step()
    assert(p.plays==played and shows(p,"v2_on"))
    p.keys.DELETE=false
    p.step()
    p.keys.BACKSPACE=true
    assert(p.step()==home)
end
print("PASS search, immediate boarding, ride, continued search, manual cancel, income, tariff and sound controls")

local function firstTierDigits(trips, rating)
    -- Total and average, progress out of 50, trips remaining and rating check.
    return trips..rating..trips.."50"..(50-trips)..rating
end

for _,keys in {false,true} do
    local p=rig()
    local s=p.sim
    local value,saves="2:2:comfort:34:",0
    local backup
    p.host.storage={
        get=function(key)
            if key=="driver_profile_backup_v2" then return backup end
            assert(key=="driver_profile_v2")
            return value
        end,
        set=function(key,data)
            assert(not p.rendering and s.writes==1)
            if key=="driver_profile_backup_v2" then backup=data; return end
            assert(key=="driver_profile_v2")
            saves+=1
            if keys then error("storage full") end
            value=data
        end,
    }
    if keys then
        s.x,s.y,s.z=-2647.9,-6156.8,3.5
        s.fx,s.fy,s.fz=-2699,-6162,3.5
    end
    s.rolls={1}
    p.init()
    p.begin()
    p.finish()
    press(p,"DPAD_RIGHT")
    assert(shows(p,"e04_star") and p.digits==firstTierDigits(2,"3,50"))
    press(p,"B")
    press(p,"A")
    p.step(2000)
    press(p,"A")
    s.at(1)
    p.step()
    assert(shows(p,"r_board") and shows(p,"atlas_city_ru") and not p.digits:find("$",1,true) and #s.entered==1)
    p.paused=true
    p.step(60000)
    p.paused=false
    p.begin()
    p.finish()
    assert(shows(p,"r_board") and not shows(p,"r_wait") and #s.entered==1)
    s.inside,s.walking,s.sitting=true,false,2
    p.step()
    s.at(2)
    p.step()
    s.inside,s.walking,s.sitting=false,true,nil
    p.step()
    local art="r_bill"
    local digits=p.digits
    assert(shows(p,art) and shows(p,"e04_star") and digits=="$34$32$2$341,01,004,00",digits)
    assert(saves==1 and value==(if keys then "2:2:comfort:34:" else "2:3:comfort:345:"))
    press(p,"A")
    press(p,"DPAD_LEFT")
    press(p,"A")
    assert(shows(p,art) and p.digits==digits and shows(p,"v2_xbox_back"))
    press(p,"B")
    press(p,"B")
    press(p,"DPAD_RIGHT")
    assert(shows(p,"e04_star") and p.digits==firstTierDigits(3,"4,00"))
    p.unload("reload")
    p.init()
    p.begin()
    p.finish()
    assert(p.digits:sub(-2)=="$0")
    press(p,"DPAD_LEFT")
    assert(shows(p,"v2_empty"))
    press(p,"B")
    press(p,"DPAD_RIGHT")
    assert(p.digits==(if keys then firstTierDigits(2,"3,50") else firstTierDigits(3,"4,00")))
    assert(saves==1 and s.writes==1 and s.balance==134 and s.draws==1)
end
for _,invalid in {false,5,{}, "0","15x",string.rep("1",101),"error"} do
    local p=rig()
    p.host.storage={get=function()
        if invalid=="error" then error("storage unavailable") end
        return invalid
    end}
    p.init()
    p.begin()
    p.finish()
    press(p,"DPAD_RIGHT")
    assert(shows(p,"e04_profile") and not shows(p,"e04_star") and p.sim.writes==0)
end
print("PASS E04.3 immediate boarding, both live and archived receipts, validated shared rating, storage failure and reload")

for _,failed in {false,true} do
    local p=rig()
    local s,saved=p.sim,nil
    p.host.storage={
        get=function()
            if failed then error("read failed") end
            return nil
        end,
        set=function(_,value) saved=value end,
    }
    p.init()
    p.begin()
    p.finish()
    press(p,"A")
    p.step(2000)
    press(p,"A")
    s.at(1)
    p.step(4300)
    s.inside,s.walking,s.sitting=true,false,2
    p.step()
    s.at(2)
    p.step()
    s.inside,s.walking,s.sitting=false,true,nil
    p.step()
    press(p,"A")
    press(p,"DPAD_RIGHT")
    assert(shows(p,"e04_star") and p.digits==firstTierDigits(1,"5,00") and s.writes==1 and s.balance==132)
    assert(saved==(if failed then nil else "2:1:comfort:5:"))
end
print("PASS failed profile read prevents writes, first-use nil allows saving")

do
    local p=activeRig(false,true)
    local s=p.sim
    s.x+=51
    p.step()
    assert(shows(p,"r_pickup") and p.labels[1]==45 and p.labels[2]==164)
    p.buttons.B=true
    p.step()
    p.buttons.B=false
    assert(p.step()=="media/yandaxi/banner.png" and p.digits:match("^%d+m$"),p.digits)
    s.at(1)
    s.x+=15.5
    assert(p.step()=="media/yandaxi/banner.png")
    s.speed=0
    assert(p.step()=="media/yandaxi/banner.png")
    s.at(1)
    assert(p.step(4100)=="media/yandaxi/banner.png")
    s.inside,s.walking,s.sitting=true,false,2
    assert(p.step()==nil)
    s.speed=36
    p.step(3600)
    s.at(2)
    s.x+=50
    assert(p.step()=="media/yandaxi/banner.png" and shows(p,"msg_speed") and not shows(p,"msg_drive"))
    s.speed=10
    assert(p.step(3100)=="media/yandaxi/banner.png" and p.digits=="34m",p.digits..table.concat(p.images," "))
    s.at(2)
    assert(p.step()=="media/yandaxi/banner.png")
    s.speed=0
    assert(p.step()=="media/yandaxi/banner.png")
    s.inside,s.walking=false,true
    assert(p.step()==nil)
    p.begin()
    assert(p.finish()==receipt and shows(p,"r_speed") and p.labels[1]==45 and p.labels[2]==164)
end
print("PASS folded and open arrival HUD, route labels, speed reason on receipt")

do
    local p=launch()
    local s=p.sim
    s.doors,s.seats=2,0
    press(p,"A")
    assert(shows(p,"state_vehicle"))
    s.seats,s.occupied[0]=1,true
    press(p,"A")
    assert(shows(p,"state_full"))
    s.occupied[0]=false
    press(p,"A")
    p.step(2000)
    assert(shows(p,"phoneOrder"))
    press(p,"A")
    s.at(1)
    p.step()
    assert(shows(p,"r_board") and s.entered[1]==0)
    s.inside,s.walking,s.sitting=true,false,0
    p.step()
    assert(shows(p,"r_drive"))
    s.at(2)
    p.step()
    s.inside,s.walking,s.sitting=false,true,nil
    p.step()
    assert(shows(p,"r_bill") and s.writes==1)
end
print("PASS two-seat vehicle messages and front passenger trip via gamepad")

do
    local p=activeRig(false)
    local s=p.sim
    s.inside,s.sitting,s.walking,s.mute=true,2,false,true
    p.step()
    assert(not p.reaction and s.greeted==1)
    press(p,"B")
    s.at(2)
    p.step()
    assert(not p.reaction)
    s.inside,s.sitting,s.walking=false,nil,true
    p.step()
    assert(s.writes==1 and p.plays==1)
    p.step(2000)
    assert(p.plays==2 and s.writes==1)
    p.begin()
    assert(p.finish()==offer)
end
print("PASS no farewell text with unavailable speech, automatic next offer with phone closed")

-- Use the QA preset through the real install/tick/HUD chain. The first
-- payment must reach the test ledger only. The underlying fake host records no cash calls.
for _,lang in {"ru","en"} do
    for _,seed in {1,130} do
        local p=rig(lang)
        local s=p.sim
        local places=require("../scripts/lib/yandaxi_places")
        local options={seed=seed,pickup=333,destination=311,tipRoll=50}
        local stored=false
        p.host.storage={get=function() return "5" end, set=function() stored=true end}
        local testHost,ledger
        testHost,s.random,s.dispatch,ledger=require("./passenger_hud")(
            p.host,require("./scenario"),places,s.dispatch,s.random,options)
        assert(testHost.storage==nil and p.host.storage)
        p.init(testHost)
        p.begin()
        p.finish()
        press(p,"A")
        p.step(10000)
        press(p,"A")
        s.at(1)
        p.step()
        assert(s.claimed)
        press(p,"B")
        s.inside,s.sitting,s.walking,s.mute=true,2,false,true
        p.step() -- board -> drive
        assert(not p.reaction and s.greeted==1)
        for ms=125,16000,125 do
            p.step(125)
            assert(not p.reaction,lang.." "..seed.." "..ms)
            if ms==10000 then
                p.paused=true
                p.step(5000)
                assert(not p.reaction)
                p.paused=false
                p.step(0)
                assert(not p.reaction)
            end
        end
        assert(not p.reaction and ledger.payments==0)
        s.vx,s.speed=7,13
        p.step(800)
        s.vx,s.speed=0,0
        local complaint=if lang=="ru" then "media/yandaxi/msg_turn.png"
            else "media/yandaxi/en/msg_turn.png"
        assert(p.reaction==complaint)
        p.paused=true
        p.step(5000)
        assert(not p.reaction)
        p.paused=false
        p.step(0)
        assert(p.reaction==complaint)
        p.home=true
        p.step(3500)
        assert(not p.reaction)
        p.home=false
        p.step(250)
        assert(p.reaction==complaint and p.reactionProgress>0.8)
        p.step(2250)
        assert(p.reaction==complaint and p.reactionProgress<0.2)
        p.step(400)
        assert(p.reaction==complaint and math.abs(p.reactionProgress-0.1/3)<0.001)
        p.step(100)
        assert(not p.reaction)
        s.at(2)
        p.step()
        assert(ledger.payments==0)
        s.inside,s.sitting,s.walking=false,nil,true
        p.step()
        p.step(3000)
        assert(ledger.payments==1 and ledger.balance==132 and p.plays==2)
        assert(s.reads==0 and s.writes==0 and s.balance==100 and not stored)
    end
end
print("PASS quiet drive, muted RU/EN turn complaint, pause, rating penalty and next offer")

for _,result in {"bank","wallet","unknown","open","slowOpen","failedSearch","failedOpen"} do
    local p=rig()
    local s=p.sim
    s.rolls={1}
    s.noBank=result=="wallet"
    s.uncertain=result=="unknown"
    local drawn={}
    local screen={acquire=noop,detach=noop,hud=function(_,_,_,_,mode,notice)
        drawn[mode]=notice or true
    end}
    p.init(nil,{new=function() return screen end})
    p.begin()
    p.finish()
    press(p,"A")
    p.step(2000)
    press(p,"A")
    s.at(1)
    p.step()
    if result=="slowOpen" then s.delay=8 end
    if result~="open" and result~="slowOpen" and result~="failedOpen" then press(p,"B") end
    s.inside,s.sitting,s.walking=true,2,false
    p.step()
    s.at(2)
    p.step()
    assert(not drawn.receipt and s.writes==0)
    if result=="failedSearch" or result=="failedOpen" then
        local resolve=p.host.native.resolve
        p.host.native.resolve=function(name)
            if s.writes==1 and result=="failedOpen" then return false end
            if s.writes==1 then error("search interrupted") end
            return resolve(name)
        end
    end
    s.inside,s.sitting,s.walking=false,nil,true
    p.step()
    assert(s.writes==1)
    if result=="slowOpen" or result=="failedOpen" then
        table.clear(drawn)
        p.step(2200)
        assert(drawn.compact and not drawn.offer and drawn.receipt and drawn.receipt.bill.amount==34,result)
        assert(drawn.receipt.left>1.7 and drawn.receipt.left<1.9 and s.writes==1)
        p.step(1900)
        table.clear(drawn)
        p.step()
        assert(not drawn.receipt)
    elseif result=="open" then
        assert(drawn.compact and not drawn.receipt)
        p.step(2100)
        local first=assert(drawn.receipt)
        assert(first.bill.amount==34 and first.left>1.8 and first.left<2)
        press(p,"B")
        table.clear(drawn)
        p.step()
        assert(drawn.offer and drawn.receipt==first and s.writes==1)
        p.step(2000)
        table.clear(drawn)
        p.step()
        assert(not drawn.receipt and drawn.offer and s.writes==1)
    else
        local first=assert(drawn.receipt)
        assert(first.bill.result==(if result=="failedSearch" then "bank" else result))
        assert(first.bill.amount==34 and first.rating==5 and first.left==4)
        table.clear(drawn)
        p.paused=true
        p.step(5000)
        assert(not drawn.receipt and first.left==4)
        p.paused=false
        p.step(2100)
        table.clear(drawn)
        p.step(10)
        assert(drawn.receipt==first and (drawn.offer==true)==(result=="bank" or result=="wallet"))
        p.step(1900)
        table.clear(drawn)
        p.step(100)
        assert(not drawn.receipt and s.writes==1)
    end
end
print("PASS mini receipt after exit, simultaneous offer, pause, expiry and open phone")

do
    local p=activeRig(true)
    p.buttons.B=true
    p.step()
    p.buttons.B=false
    local sheet="media/yandaxi/banner.png"
    assert(p.step()==sheet and shows(p,"msg_orderSearch"))
    for _,key in {"task","home","paused","ringing"} do
        p[key]=true
        assert(p.step()==nil,key)
        p[key]=false
        assert(p.step()==sheet,key)
    end
    p.sim.ready=true
    p.step(2200)
    assert(p.view.phase=="offer" and not shows(p,"msg_orderSearch"))
end
for _,lang in {"ru","en"} do
    local p=rig(lang)
    local s,drawn=p.sim,{}
    local stored={}
    p.host.storage={get=function(k) return stored[k] end,set=function(k,v) stored[k]=v end}
    local screen={acquire=noop,detach=noop,hud=function(ui,view,_,language,kind)
        assert(language==lang)
        p.view=view
        drawn[kind]=if kind=="banner" then ui.hint(view) else true
    end}
    local function frame(ms)
        table.clear(drawn)
        p.step(ms)
    end
    p.init(nil,{new=function() return screen end})
    p.begin()
    p.finish()
    press(p,"A")
    assert(drawn.compact and not drawn.banner)
    press(p,"B")
    frame()
    assert(drawn.banner=="orderSearch")
    for _,key in {"task","home","paused","ringing"} do
        p[key]=true
        frame()
        assert(not drawn.banner,key)
        p[key]=false
        frame()
        assert(drawn.banner=="orderSearch",key)
    end
    p.step(2100)
    frame()
    assert(drawn.offer and not drawn.banner)
    press(p,"A")
    s.at(1)
    p.step()
    s.inside,s.sitting,s.walking=true,2,false
    p.step()
    p.overlay=false
    s.vx,s.speed=7,13
    frame(1200)
    assert(drawn.reaction and p.view.reaction=="turn" and p.view.reactionTime>0)
    p.overlay=true
    s.vx,s.speed=0,0
    s.at(2)
    p.step()
    s.delay=8
    s.inside,s.sitting,s.walking=false,nil,true
    frame()
    assert(drawn.receipt and not drawn.banner and p.view.receipt)
    frame(2200)
    assert(drawn.receipt and not drawn.banner and not p.view.receipt)
    p.step(2000)
    frame()
    assert(drawn.banner=="orderSearch" and not drawn.receipt)
    p.step(4000)
    frame()
    assert(drawn.offer and not drawn.banner)
    press(p,"X")
    frame()
    assert(not drawn.banner and p.view.phase=="home")
end
print("PASS folded order search, phone, call, pause, receipt lifetime, next offer and skip")

for _,mode in {"driver","wanted","damage","stall","late","mission","skip","expiry","normal","receipt","full","call","next","promotion","condition","capped"} do
    local p=rig("ru")
    local s,drawn=p.sim,{}
    local stored={}
    if mode=="promotion" then stored.driver_profile_v2="2:49:comfort:555:" end
    if mode=="condition" or mode=="capped" then
        if mode=="condition" then stored.driver_profile_v2="2:100:business:555:" end
        local native=p.host.native.call
        p.host.native.call=function(name,sig,arg,...)
            if name=="ENTITY::GET_ENTITY_MODEL" and arg==s.vehicle then return "0x503D4B6178ED53FF" end
            return native(name,sig,arg,...)
        end
    end
    p.host.storage={get=function(k) return stored[k] end,set=function(k,v) stored[k]=v end}
    s.random=function(low) return low end
    local screen={acquire=noop,detach=noop,hud=function(_,view,_,_,kind,payload)
        p.view=view
        drawn[kind]=payload or true
    end}
    p.init(nil,{new=function() return screen end},true)
    p.begin()
    p.finish()
    press(p,"A")
    press(p,"B")
    p.step(3400)
    assert(drawn.offer and not drawn.notice)
    if mode=="skip" or mode=="expiry" then
        if mode=="skip" then press(p,"X") else p.step(16000) end
        assert(not drawn.notice and p.view.phase=="home")
        continue
    end
    if mode=="driver" then s.driver=nil
    elseif mode=="wanted" then s.wanted=1
    elseif mode=="damage" then s.drivable=false end
    if not s.driver or s.wanted>0 or not s.drivable then
        p.step()
        local n=assert(drawn.notice,mode)
        assert(n.kind=="offline" and n.reason==mode and n.left==4)
        table.clear(drawn)
        p.paused=true
        p.step(5100)
        assert(not drawn.notice and n.left==4)
        p.paused=false
        p.step(3900)
        assert(drawn.notice==n)
        table.clear(drawn)
        p.step(200)
        assert(not drawn.notice and s.writes==0)
        continue
    end
    press(p,"A")
    s.at(1)
    s.fx=s.x+6
    p.step(4300)
    assert(not drawn.notice and p.view.phase=="board")
    if mode=="full" then
        s.occupied={[0]=true,true,true}
        p.step(7500)
        assert(p.view.reason=="full" and not drawn.notice)
        continue
    end
    if mode=="stall" or mode=="normal" then
        p.step(6200)
        assert(drawn.notice and drawn.notice.kind=="approach" and drawn.notice.reason=="move")
        table.clear(drawn)
        if mode=="stall" then
            p.step(4800)
            table.clear(drawn)
            p.step(14500)
            assert(not drawn.notice)
            p.step(600)
            assert(drawn.notice.kind=="cancel" and drawn.notice.reason=="blocked" and s.writes==0)
            continue
        end
    end
    s.inside,s.sitting,s.walking=true,2,false
    p.step()
    assert(p.view.phase=="drive" and not drawn.notice)
    if mode=="condition" or mode=="capped" then
        local fare=p.view.amount
        s.body=0.65
        p.step(3900)
        local expected=if mode=="condition" then "business" else "comfort"
        assert(not drawn.notice and p.view.preview.tariff==expected and p.view.tariff==expected)
        assert(p.view.amount==fare)
        s.body=0.9
        table.clear(drawn)
        p.step(650)
        assert(not drawn.notice and p.view.preview.tariff==expected and p.view.amount==fare)
        continue
    end
    if mode=="mission" then
        p.mission=true
        p.step()
        assert(not drawn.notice and p.view.phase=="home" and s.writes==0)
        p.step(3500)
        assert(not drawn.notice and p.view.phase=="home")
        p.mission=false
        p.step()
        assert(drawn.notice.kind=="offline" and drawn.notice.reason=="mission")
        continue
    end
    if mode=="late" then
        p.step(math.ceil(p.view.seconds*1000)+100)
        assert(drawn.notice.kind=="late" and drawn.notice.reason=="bonus" and s.writes==0)
        p.step(4300)
        table.clear(drawn)
        p.step()
        assert(not drawn.notice)
    elseif mode=="call" then
        p.ringing=true
        p.step(math.ceil(p.view.seconds*1000)+100)
        assert(p.view.rushWon==false and not drawn.notice)
    end
    s.at(2)
    p.step()
    s.inside,s.sitting,s.walking=false,nil,true
    if mode=="next" then s.occupied={[0]=true,true,true} end
    p.step()
    if mode=="call" then
        p.ringing=false
        p.step(3400)
        assert(drawn.offer and not drawn.notice and s.writes==1)
        continue
    end
    assert(drawn.receipt and not drawn.notice and s.writes==1)
    if mode=="promotion" then
        p.step(3600)
        assert(not drawn.notice and p.view.profile.state.level=="comfort_plus")
        p.step(600)
        table.clear(drawn)
        p.step()
        assert(drawn.notice and drawn.notice.kind=="plus" and not drawn.receipt)
        continue
    end
    if mode=="receipt" or mode=="next" then
        if mode=="receipt" then s.driver=nil end
        p.step(500)
        assert(not drawn.notice)
        table.clear(drawn)
        p.step(3600)
        table.clear(drawn)
        p.step()
        assert(not drawn.receipt and drawn.notice.kind=="offline")
        assert(drawn.notice.reason==(if mode=="next" then "full" else "driver"))
    end
end
print("PASS folded notices, auto offline, approach, cancellation, deadline, receipt priority and quiet skips")

do
    local p=rig()
    local s=p.sim
    s.project,s.manualSpawn=true,true
    p.init()
    p.begin()
    p.finish()
    press(p,"A")
    p.step(2000)
    press(p,"A")
    s.at(1)
    s.x+=36
    p.step()
    assert(p.lines==0 and not p.digits:find("$",1,true))
    s.x-=25
    p.step(9500)
    assert(shows(p,"r_pickup") and shows(p,"atlas_city_ru") and not shows(p,"v2_move"))
    assert(p.lines==0)
    press(p,"B")
    assert(p.lines==0 and shows(p,"banner"))
    s.spawnArrival(true)
    p.step(500)
    assert(p.lines==4 and shows(p,"banner"))
    p.begin()
    p.finish()
    assert(p.lines==4 and shows(p,"r_board"))
    press(p,"B")
    s.inside,s.sitting,s.walking=true,1,false
    p.step()
    assert(#s.routes==2 and p.lines==0)
    s.at(2)
    s.x+=60
    p.step()
    assert(p.lines==0 and shows(p,"msg_drive"))
    p.paused=true
    p.step()
    assert(p.lines==0)
end
print("PASS no parking overlay, waiting status, passenger marker and drop-off")

return function(packaged)
    assert(packaged and packaged.deps.city)
    sampledRide("damaged",packaged)
    print("PASS packaged ride")
end
