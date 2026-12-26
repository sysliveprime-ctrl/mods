-- Yandaxi E04.5 · VISE 0.9.0 / GTA VI 1.0.2.1
-- This is a standalone tile, never a clone of a stock application.
local MEDIA = "media/yandaxi/"
local HEARTBEAT_MS = 250
local CHANNEL = 0xC44A10D7
local ACTION, CLOSE, BACK = 0xB841988C, 0xDE4D21CB, 0x728E4B44
local natives = {
    "UIEVENTS::EVENTS_UI_IS_PENDING", "UIEVENTS::EVENTS_UI_PEEK_MESSAGE",
    "PAD::SET_CONTROL_VALUE_NEXT_FRAME", "PAD::DISABLE_CONTROL_ACTION", "PAD::IS_CONTROL_PRESSED",
    "MISC::_GET_PAUSE_STATE_FLAGS", "CAMERA::IS_SCREEN_FADED_IN", "CAMERA::IS_GAMEPLAY_CAM_RENDERING",
    "STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS", "DLC::GET_IS_LOADING_SCREEN_ACTIVE",
    "PLAYER::PLAYER_PED_ID", "PED::IS_PED_RUNNING_MOBILE_PHONE_TASK",
}

local function check(api, names)
    for _, name in names do
        assert(type(api) == "table" and type(api[name]) == "function", "missing API: " .. name)
    end
end

-- Observe transitions once, including cancellations that still need to unload
-- a passenger. Never advance the order or repeat the reason on return home.
local function noticeEvent(ride, phase, timedOut, warned, settled)
    if phase=="cancel" or phase=="home" or phase=="receipt" then return end
    if ride.phase=="home" or ride.phase=="cancel" then
        local why = if ride.phase=="cancel" then ride.cancelReason else ride.reason
        if not why or why=="expired" or why=="skipped" or why=="cancelled" then return end
        if why=="driver" or why=="damage" or why=="wanted" then return "offline",why end
        if why=="road" or why=="full" or why=="lost" or why=="blocked" then
            if phase=="exit" and why=="blocked" then why="exit" end
            if settled or phase=="checking" or (phase=="offer" and why~="road") then return "offline",why end
            return "cancel",why
        end
        if why=="money" or why=="vehicle" then return "offline",why end
        return "offline","unavailable"
    end
    -- Let the ten-second seat recheck distinguish a blocked path from a full cab.
    if ride.phase=="board" and not warned and not ride.entering and not ride.reason and ride.stalled>=10 then
        return "approach","move"
    end
    if phase=="drive" and ride.urgent and not ride.earlyStop and not timedOut and ride.rushWon==false then
        return "late","bonus"
    end
    return
end

local function install(host, deps)
    local GameUI, PhoneApp, Phone, UI = deps.gameUI, deps.phoneApp, deps.phone, deps.ui
    local Ride, Game, random, dispatch = deps.ride, deps.game, deps.random, deps.dispatch
    local Glass, Display, Atlas = deps.glass, deps.display, deps.atlas
    local Controls, City = deps.controls, deps.city
    if Controls then UI = Controls.wrap(UI) end
    local g, ui, input, native = host.gameui, host.ui, host.input, host.native
    check(host, {"on_tick", "on_unload", "joaat", "stats", "log"})
    check(GameUI, {"update", "close_all"})
    check(PhoneApp, {"register_home"})
    check(ui, {"available", "on_hud", "viewport_size", "draw_image", "draw_rect",
        "push_clip_rect", "pop_clip_rect"})
    check(g, {"available", "status", "picture_load", "picture_release", "mission_flag"})
    check(g.phone, {"is_open", "call_state", "app_add", "app_poll", "app_remove"})
    check(native, {"available", "resolve", "call", "handle_valid"})
    check(input, {"is_down", "pad_is_down", "pad_type"})

    -- VISE polls one pad. Merge the wheel's SDL buttons for this tick only.
    local pendingButtons, wheelButtons = 0, 0
    local focusRequest, focusReply, resetHeld = 0, nil, false
    local language = "en"
    local requestLanguage = host.events and host.events.emit
    if host.events and host.events.on then
        if deps.profile and host.events.emit then
            host.events.on("Yandaxi.focus.response.v1", function(token)
                focusReply = token
            end)
        end
        if requestLanguage then
            host.events.on("Yandaxi.locale.response.v1", function(value)
                if value == "ru" or value == "en" then language = value end
            end)
        end
        host.events.on("GTA6Wheel.buttons.v1", function(bits)
            if type(bits) == "number" and bits >= 0 and bits <= 0x7fff and bits % 1 == 0 then
                pendingButtons = bits
            end
        end)
    end
    local function down(button, mask)
        return input.pad_is_down(button) or bit32.band(wheelButtons, mask) ~= 0
    end

    local state = Phone.new()
    local screen = Display and Display.new(host,Atlas)
    local foldedArmed, foldedOffer, stow = false, false, false
    local devHeld, lastPreview = false, -math.huge
    local miniReceipt, notice, warnedOrder
    local careerNotice, saveNotice
    local nextClock, hadError = 0,false
    local pose, handCamera, lastPose
    local menuControls = {}
    for _, key in {"ACCEPT","CANCEL","UP","DOWN","LEFT","RIGHT"} do
        table.insert(menuControls,host.joaat("INPUT_GAME_MENU_"..key))
    end
    local profile = deps.profile.open(host.storage)
    local ride = Ride.new(Game.new(host,dispatch),profile.state.ratings,nil,random,
        if City then City.new(random) else nil,profile)
    local generation, pad = nil, "none"
    local tile, icon, character, sound
    local failed, launch, muted = false, false, false
    local started, now = nil, 0
    local lastHud, viewportValid = -math.huge, false
    local interrupted, drawFailed, exiting = false, false, false
    local pendingCleanup, hint, hudSafe = false, false, false
    local passengerMarker
    local message = buffer.create(128)
    local call = native.call
    local accept = host.joaat("INPUT_GAME_MENU_ACCEPT")
    local cancel = host.joaat("INPUT_GAME_MENU_CANCEL")
    local context, cover = host.joaat("INPUT_CONTEXT"), host.joaat("INPUT_COVER")
    local function log(reason)
        host.log("[Yandaxi] " .. tostring(reason))
    end

    local function stopSound()
        if sound then
            pcall(host.audio.stop, sound)
            sound = nil
        end
    end

    local function alert()
        stopSound()
        if muted then return end
        -- No listener is set, so this script's sound plays centred. Unlike
        -- PlaySound it has its own handle and can be stopped on interruption.
        local audio = host.audio
        if audio and audio.play_at and audio.stop then
            local ok, id = pcall(audio.play_at, MEDIA .. "order.wav", 0, 0, 0)
            if ok and type(id) == "number" then
                sound = id
                return
            end
        end
        muted = true
        log("order.wav unavailable, continuing silently")
    end

    local function reset()
        ride.resetPrompt, focusReply, resetHeld = nil, nil, false
        devHeld, lastPreview = false, -math.huge
        foldedArmed, foldedOffer, stow = false, false, false
        if screen then screen.detach() end
        pose = nil
        ride.tab,ride.confirm = nil,nil
        Phone.reset(state)
        launch, exiting, interrupted = false, false, false
        stopSound()
    end

    local function session(ped)
        local ok, gen = pcall(g.save_get, "Yandaxi")
        if not ok or type(gen) ~= "number" then return nil end
        local got, model = pcall(call, "ENTITY::GET_ENTITY_MODEL", "h->u64", ped)
        if got and type(model) == "string" then return tostring(gen) .. "/" .. model end
        return nil
    end

    local function release()
        -- On reload or removal VISE runs this callback on the script tick.
        -- Revalidate identity even after a render/adapter failure.
        local fresh = false
        if character and native.available() then
            local ok, ped = pcall(call, "PLAYER::PLAYER_PED_ID", "->h")
            fresh = ok and ped == character and session(ped) == generation
        end
        pcall(Ride.reset,ride,not fresh)
        if screen then pcall(screen.release) end
        reset()
        -- GameUI also installs its own reload/removal callback. Its resources
        -- are local to this script VM. Never call it in shutdown.
        if tile then pcall(GameUI.close_all) end
        if icon then pcall(g.picture_release, icon) end
        tile, icon = nil, nil
    end

    local function disable(reason)
        if not failed then
            failed = true
            release()
            log(reason)
        end
    end

    local function register()
        local time = host.stats().uptime_ms
        if screen then viewportValid=true end
        if not screen and (not ui.available() or time - lastHud > HEARTBEAT_MS) then
            started = started or time
            if time - started >= 10000 then
                disable("HUD unavailable, check enable_overlay")
            end
            return
        end
        if not viewportValid then return end
        assert(native.available() and g.available(), "game UI or natives unavailable")
        for _, name in natives do
            assert(native.resolve(name), "missing native: " .. name)
        end
        local status = g.status()
        for _, token in {"phone_app_events=ready", "phone_call_screen=ready", "phone=ready"} do
            assert(string.find(status, token, 1, true), "missing capability: " .. token)
        end
        local key, why = g.picture_load(MEDIA .. "icon.png", "yandaxi_icon")
        assert(key, why or "icon unavailable")
        icon = key
        local id, reason = PhoneApp.register_home({
            id = "yandaxi", label = "Yandaxi Taxi", icon_key = icon,
            on_open = function(selected)
                if tile and selected == tile then launch = true end
            end,
        })
        assert(type(id) == "number" and id ~= 0, reason or "no free phone tile")
        tile = id
        log("tile registered " .. tostring(id) .. ", awaiting grid fill (E04.4)")
    end

    local function noCall()
        local info = g.phone.call_state()
        return type(info) == "table" and info.screen_registered == false and info.is_on_call == false
            and (info.state == "idle" or info.state == "ended")
    end

    local function peek()
        -- Read only. The phone script owns the channel and consumes its messages.
        local pending = call("UIEVENTS::EVENTS_UI_IS_PENDING", "u32->b", CHANNEL)
        if pending == false then return "none" end
        if pending ~= true or call("UIEVENTS::EVENTS_UI_PEEK_MESSAGE", "u32,buf->b", CHANNEL, message) ~= true then
            return "other"
        end
        local kind, value = buffer.readu32(message, 0), buffer.readu32(message, 8)
        if kind == ACTION and value == CLOSE then return "close" end
        if kind == ACTION and value == BACK then return "back" end
        return "other"
    end

    local function handoff(ped,dt)
        local home = g.phone.is_open()
        local task = call("PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", ped, true)
        local visible = Phone.visible(state)
        if not viewportValid then
            launch = false
            if not visible or home ~= false or task ~= false then reset() end
            return nil
        end
        local event = if visible or exiting then "none" else peek()
        local kind = input.pad_type()
        local changed = kind ~= pad
        pad = kind
        local ok = input.is_down("ENTER") or down("A", 0x0001)
            or call("PAD::IS_CONTROL_PRESSED", "i32,u32->b", 0, accept)
        local held = state.held
        if screen and (held or launch) and home then
            pose = screen.acquire(ped) or nil
        elseif (held or launch) and handCamera and home and Glass then
            local tracked, nextPose = pcall(Glass.track,call,ped,pose,dt,native.handle_valid)
            if tracked and nextPose then
                pose, lastPose = nextPose, now
            elseif not (held and task and pose and pose.cab and now-lastPose<=100) then
                pose = nil
            end
        else
            pose = nil
        end
        local back = input.is_down("BACKSPACE") or down("B", 0x0002) or (held and input.is_down("R"))
        local skip = input.is_down("DELETE") or down("X", 0x0004)
        local left = input.is_down("Q") or down("DPAD_LEFT", 0x2000)
        local right = input.is_down("E") or down("DPAD_RIGHT", 0x4000)
        exiting = (visible or exiting) and back and home == false and task == false and type(ok) == "boolean"
        local command = Phone.step(state, {
            now = now, launch = launch, home = home, phoneTask = task,
            tracked = pose ~= nil,
            event = event, accept = ok, back = back, skip = skip, deviceChanged = changed,
            left = left, right = right, nested = ride.tab ~= nil or ride.confirm == true,
            safe = type(home) == "boolean" and type(task) == "boolean" and type(ok) == "boolean",
        })
        launch = false
        if screen and held and back and not state.held and Ride.active(ride) then stow=true end
        if not state.held then
            pose = nil
            if screen then screen.detach() end
        end
        if held or state.held then
            for _, action in menuControls do
                call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, action, false)
            end
        end
        if not Phone.visible(state) then
            ride.confirm, ride.tab, ride.resetPrompt, focusReply, resetHeld = nil,nil,nil,nil,false
        end
        if command == "requestClose" then
            if call("PAD::SET_CONTROL_VALUE_NEXT_FRAME", "i32,u32,f32->b", 0, cancel, 1) ~= true then
                reset()
                log("native phone close request rejected")
            end
        elseif command == "timeout" then
            log("phone close unconfirmed after 3s")
        end
        if Phone.visible(state) or exiting then
            -- One-frame masks only. Never suppress the pause control.
            for _, action in {0x4CF871D0, 0x8FFC75D6, 0xD9D0E1C0, 0xB2F377E8, 0x65D24C98, 0x7F8D09B8,context,cover} do
                call("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, action, false)
            end
        end
        if Phone.visible(state) and ride.phase=="home" and ride.profile then
            local openReset = input.is_down("DOWN") or down("DPAD_DOWN",0x1000)
            local fresh = openReset and not resetHeld and not changed and not back
            resetHeld = openReset
            if ride.tab=="reset" then
                -- A deferred reply proves focus for the preceding input sample.
                -- Missing bridge, stale replies and long frames all fail closed.
                local focused = focusReply==focusRequest and focusRequest>0
                focusReply = nil
                focusRequest += 1
                if host.events and host.events.emit then
                    pcall(host.events.emit,"Yandaxi.focus.request.v1",focusRequest)
                end
                local source = if input.is_down("ENTER") then "key"
                    elseif bit32.band(wheelButtons,1)~=0 then "wheel"
                    elseif input.pad_is_down("A") then "pad" elseif ok then "native" else nil
                -- The final held sample must receive its own foreground reply.
                -- Do not commit using the token from the penultimate sample.
                local choice = ride.resetPrompt
                local safeHold = focused and not changed and not openReset and not skip
                    and not (left and right) and dt>=0 and dt<=0.25
                local action
                if choice.pending and safeHold and source==choice.pending and not command then
                    action = "reset"
                else
                    choice.pending = nil
                    action = Phone.resetStep(choice,command,source,safeHold,dt)
                    if action=="reset" then
                        choice.pending,choice.seconds = source,3
                        return nil
                    end
                end
                if action then
                    ride.tab, ride.resetPrompt, focusReply = "profile",nil,nil
                    if action=="reset" then
                        if Ride.resetProfile(ride) then
                            miniReceipt,notice,warnedOrder=nil,nil,nil
                            careerNotice,saveNotice=nil,nil
                        end
                    end
                end
                return nil
            elseif ride.tab=="profile" and fresh and not command and not ok then
                ride.tab, ride.resetPrompt, focusReply = "reset",Phone.newReset(),nil
                return nil
            end
        end
        if Controls and Phone.visible(state) then
            local chord = (left and right) or (ride.tab=="profile" and down("DPAD_UP",0x0800))
            local open = chord and not devHeld and not back and not skip and not ok
            devHeld = chord
            command = Controls.input(ride,command,open)
            if ride.tab=="profile" and (command=="left" or command=="right") then return nil end
        end
        return command
    end

    local function tick(dt)
        hudSafe = false
        passengerMarker = nil
        wheelButtons, pendingButtons = pendingButtons, 0
        hint = false
        if failed then return end
        if drawFailed then
            disable("HUD draw failed, check media/yandaxi")
            return
        end
        if requestLanguage then
            pcall(requestLanguage, "Yandaxi.locale.request.v1")
            requestLanguage = nil
        end
        if not tile then
            register()
            return
        end
        if not native.available() or not g.available() then
            miniReceipt, notice = nil,nil
            pendingCleanup = Ride.active(ride)
            reset()
            return
        end
        GameUI.update()
        if not launch and not exiting and not stow and state.page == "idle" and not Ride.active(ride)
            and not ride.reaction and (not screen or (not miniReceipt and not notice and not careerNotice
            and not saveNotice)) then return end
        now = host.stats().uptime_ms
        local loading = call("DLC::GET_IS_LOADING_SCREEN_ACTIVE", "->b") ~= false
            or call("STREAMING::IS_PLAYER_SWITCH_IN_PROGRESS", "->b") ~= false
        local ped = call("PLAYER::PLAYER_PED_ID", "->h")
        local valid = native.handle_valid(ped)
        local key = if valid then session(ped) else nil
        -- Missing identity is inconclusive. Keep ownership until we can
        -- distinguish a bridge interruption from an actual world change.
        if not key and Ride.active(ride) then
            pendingCleanup = true
            reset()
            return
        end
        local changed = character and (character ~= ped or generation ~= key)
        local unsafe = pendingCleanup or changed or not valid or loading
        local mission
        if not unsafe then mission = g.mission_flag() end
        if unsafe or mission ~= false then
            -- A mission can outlast the drive. Wait for a safe HUD in the
            -- same session, without repeatedly resetting the idle driver.
            if not unsafe and mission and notice and notice.reason=="mission" and not launch then return end
            notice, warnedOrder = nil,nil
            careerNotice, saveNotice = nil,nil
            lastPreview,nextClock=-math.huge,0
            if Ride.active(ride) then
                if screen and not unsafe and mission and ride.phase~="cancel" then
                    notice={kind="offline",reason="mission",left=4}
                end
                local reason = if changed or not valid then "session" elseif loading then "loading"
                    elseif pendingCleanup then "offline" else "mission"
                Ride.trace(ride,"reset","reason="..reason.." mission="..tostring(mission),unsafe)
            end
            miniReceipt = nil
            Ride.reset(ride,changed or not valid)
            if not loading and not changed and valid then
                ride.reason = if pendingCleanup then "offline" else "mission"
            end
            pendingCleanup = false
            if not notice then generation, character = nil, nil end
            reset()
            return
        end
        character, generation = ped, key
        local paused = call("MISC::_GET_PAUSE_STATE_FLAGS", "->b") ~= false
            or input.is_down("ESCAPE") or down("START", 0x0040)
        local hudLive = ui.available() and now-lastHud<=HEARTBEAT_MS
        local safe = not interrupted and not paused and noCall() and (screen~=nil or hudLive)
            and call("CAMERA::IS_SCREEN_FADED_IN", "->b") == true
            and call("CAMERA::IS_GAMEPLAY_CAM_RENDERING", "->b") == true
        interrupted = false
        local command
        if not safe then
            reset()
        elseif stow then
            stow=false
            if g.phone.is_open() then
                call("PAD::SET_CONTROL_VALUE_NEXT_FRAME","i32,u32,f32->b",0,cancel,1)
            end
        elseif launch or exiting or state.page ~= "idle" then
            command = handoff(ped,dt)
        end
        local folded = screen and safe and state.page=="idle" and not exiting and g.phone.is_open()==false
            and call("PED::IS_PED_RUNNING_MOBILE_PHONE_TASK","h,b->b",ped,true)==false
        if folded and ride.phase=="offer" and not command then
            local kind=input.pad_type()
            local yes=input.is_down("ENTER") or down("A",1)
            local no=input.is_down("DELETE") or down("X",4)
            if foldedArmed and pad==kind and (yes or no) then
                command=if no then "skip" else "accept"
            end
            foldedArmed=not (yes or no)
            pad=kind
        else
            foldedArmed=false
        end
        if paused then return end
        if miniReceipt then
            if safe then miniReceipt.left -= math.max(dt,0) end
            if miniReceipt.left <= 0 then miniReceipt = nil end
        end
        if notice then
            if Phone.visible(state) then
                notice=nil
            elseif folded and not miniReceipt and not ride.reaction and not ride.driverWait
                and not (ride.earlyStop and ride.phase=="drive") and ride.reason~="move" then
                notice.left -= math.clamp(dt,0,0.25)
                if notice.left<=0 then notice=nil end
            end
        end
        hudSafe = safe
        if ride.reaction and not miniReceipt and (folded or (safe and screen and Phone.visible(state))
            or (not screen and safe and hudLive and g.phone.is_open()==false)) then
            ride.reactionTime -= math.clamp(dt,0,0.25)
            if ride.reactionTime<=1e-6 then ride.reaction,ride.reactionTime=nil,nil end
        end
        -- A closed overlay, a ringing phone and the native home grid do not
        -- own the ride. Only the script-thread tick can advance it.
        if key == nil and not ride.tab and (command == "accept" or command == "skip") then
            ride.reason = "offline"
        elseif Ride.active(ride) or (Phone.visible(state) and command) then
            local phase, timedOut = ride.phase, ride.rushWon==false
            local priorLevel=profile.state.level
            -- Active-game deadlines must also account for a slow frame.
            local timed = ride.phase=="offer" or ride.phase=="pickup" or ride.phase=="board" or ride.phase=="drive"
            local event, err, settled = Ride.step(ride,ped,if timed then math.max(dt,0) else math.clamp(dt,0,0.25),command)
            -- Search clears the phone receipt after 2 s. Keep the completed fare
            -- independent of the next offer, even if its tariff changes.
            if settled then
                notice=nil
                miniReceipt = {bill=settled, rating=ride.rating, left=if settled.bonus then 5 else 4}
                local level=profile.state.level
                if priorLevel~=level then
                    local kind=if level=="business" then "business" elseif level=="comfort_plus" and priorLevel=="comfort" then "plus" else "leveldown"
                    careerNotice={kind=kind,level=level,left=4}
                end
            end
            if screen and not Phone.visible(state) then
                local kind, reason = noticeEvent(ride,phase,timedOut,warnedOrder==ride.id,settled)
                if kind then
                    if kind=="approach" then warnedOrder=ride.id end
                    notice={kind=kind,reason=reason,left=4}
                elseif notice and notice.kind=="approach" and (ride.phase~="board" or ride.entering or ride.reason) then
                    notice=nil
                end
            end
            if safe and event == "alert" and ride.sound then alert() end
            if event == "error" then log(err) end
        end
        -- Poll the next fare independently from the quote frozen at offer time.
        if City and safe and Ride.preview then
            if now>=nextClock and ride.world.gameMinute then
                ride.gameMinute=ride.world.gameMinute()
                nextClock=now+500
            end
            if not ride.preview or now-lastPreview>=500 or ride.preview.level~=profile.state.level then
                ride.preview,lastPreview=Ride.preview(ride,ped),now
            end
        end
        if screen and profile.error and not hadError then saveNotice={kind="error",left=4} end
        if not profile.error and saveNotice and saveNotice.kind=="error" then saveNotice=nil end
        if screen and miniReceipt and miniReceipt.bill.bonusDeferred and not miniReceipt.warned then
            miniReceipt.warned=true
            saveNotice={kind="retry",left=4}
        end
        hadError=profile.error~=nil
        if ride.phase ~= "offer" then stopSound() end
        if state.held and screen and not screen.draw(UI,ride,pad,language) then reset() end
        hint = safe and state.page == "idle" and UI.hint(ride)
            and (ride.phase~="checking" or (not exiting and not miniReceipt and not notice))
            and (folded or call("PED::IS_PED_RUNNING_MOBILE_PHONE_TASK", "h,b->b", ped, true) == false)
        if screen and safe then
            if folded and ride.urgent and ride.phase=="drive" then
                screen.hud(UI,ride,pad,language,"timer")
            end
            local fullReceipt = ride.receipt and (ride.phase=="checking" or ride.phase=="receipt")
            local urgentHint=ride.driverWait~=nil or (ride.earlyStop and ride.phase=="drive") or ride.reason=="move"
            local visible=Phone.visible(state)
            -- At most one upper-right card. The timer and order have their own anchors.
            if miniReceipt and (folded or (visible and not fullReceipt)) then
                screen.hud(UI,ride,pad,language,"receipt",miniReceipt,visible)
            elseif (folded or visible) and ride.reaction and not miniReceipt then
                screen.hud(UI,ride,pad,language,"reaction")
            elseif folded and urgentHint and hint then
                screen.hud(UI,ride,pad,language,"banner")
            elseif folded and notice then
                screen.hud(UI,ride,pad,language,"notice",notice)
            elseif (folded or visible) and not miniReceipt and (saveNotice or careerNotice) then
                local n=saveNotice or careerNotice
                screen.hud(UI,ride,pad,language,"notice",n)
                n.left-=math.clamp(dt,0,0.25)
                if n.left<=0 then
                    if n==saveNotice then saveNotice=nil
                    else careerNotice=nil end
                end
            elseif folded and hint then
                screen.hud(UI,ride,pad,language,"banner")
            end
            foldedOffer=folded and ride.phase=="offer"
            if visible then
                screen.hud(UI,ride,pad,language,if state.held then "controls" else "compact")
            elseif foldedOffer then
                screen.hud(UI,ride,pad,language,"offer")
            end
        end
        if (screen or ui.draw_line) and ride.passenger and (ride.phase=="pickup" or ride.phase=="board") and not ride.confirm
            and (folded or hint or (safe and Phone.visible(state))) then
            local ok,pin = pcall(ride.world.passengerMarker)
            if ok then passengerMarker=pin end
            if screen and (not hudLive or not ui.draw_line) and passengerMarker and (folded or Phone.visible(state)) then
                screen.hud(UI,ride,pad,language,"marker",passengerMarker)
            end
        end
        if state.page == "idle" and not exiting and ride.phase == "home" and ride.income == 0 then
            character, generation = nil, nil
        end
    end
    host.on_unload(function(reason)
        failed = true
        if reason == "shutdown" then
            Phone.reset(state)
            return
        end
        release()
    end)

    ui.on_hud(function()
        if failed or interrupted or drawFailed then return end
        lastHud = host.stats().uptime_ms
        if passengerMarker and lastHud-now<=HEARTBEAT_MS and noCall() and (Phone.visible(state) or g.phone.is_open()==false) then
            pcall(UI.passengerMarker,ui,passengerMarker)
        end
        if not screen and hudSafe and ride.reaction and not miniReceipt and lastHud-now<=HEARTBEAT_MS and noCall() and g.phone.is_open()==false then
            pcall(UI.reaction,ui,ride.reaction,ride.reactionTime,language)
        end
        if screen then return end
        if not Phone.visible(state) then
            local w, h = ui.viewport_size()
            viewportValid = w > 0 and h > 0
            handCamera = Glass and Glass.supported(w,h)
            if hudSafe and ride.urgent and viewportValid and lastHud-now<=HEARTBEAT_MS
                and g.phone.is_open()==false and noCall() then
                pcall(UI.timer,ui,ride,w,h,language)
            end
            if hint and not ride.reaction and viewportValid and lastHud - now <= HEARTBEAT_MS
                and g.phone.is_open() == false and noCall() then
                pcall(UI.banner,ui,ride,w,h,language)
            end
            return
        end
        -- Only lock-free snapshots on the render thread. A stopped simulation
        -- must not leave the last phone frame pinned over a pause menu.
        if g.phone.is_open() ~= state.held or not noCall() or lastHud - now > HEARTBEAT_MS then
            interrupted = true
            return
        end
        local ok, drawn
        if state.held then
            ok, drawn = pcall(Glass.draw,ui,UI,ride,pad,pose,language)
        else
            local _, x,y,w,h = pcall(g.phone.screen_rect)
            ok, drawn = pcall(UI.draw, ui, ride, pad, x,y,w,h,language)
        end
        viewportValid = drawn ~= nil
        if not ok or drawn == false then
            drawFailed = true
        end
    end)
    host.on_tick(function(dt)
        local ok, err = pcall(tick,dt)
        if not ok then disable(err) end
    end)
end

if vise then
    local ok, reason = pcall(function()
        local Game = require("yandaxi_game")({
            dispatch=require("yandaxi_dispatch"),
            vehicle=require("yandaxi_vehicle"),
            payments=require("yandaxi_payments"),
            routes=require("yandaxi_routes"),
            passenger=require("yandaxi_passenger"),
            models=require("yandaxi_models"),
        })
        install(vise, {
            gameUI=require("game_ui"), phoneApp=require("phone_app"),
            phone=require("yandaxi_phone"), ui=require("yandaxi_ui"),
            game=Game, dispatch=Game.dispatch(require("yandaxi_places")),
            ride=require("yandaxi_ride")(require("yandaxi_quality")), city=require("yandaxi_city"),
            display=require("yandaxi_display"), atlas=require("yandaxi_atlas"),
            controls=require("yandaxi_controls"), profile=require("yandaxi_profile"),
        })
    end)
    if not ok then vise.log("[Yandaxi] " .. tostring(reason)) end
end

-- The CLI tests run this same adapter with a simulated host.
return install
