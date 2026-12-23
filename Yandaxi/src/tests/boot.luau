-- Mock only the host surface used at startup. No native calls or storage.
local function noop() end
local function yes() return true end
local registered = false
local tick, unload
local gameUI = {update=noop, close_all=function() registered=false end}
local phoneApp = {
    register_home=function(tile)
        assert(tile.id=="yandaxi" and tile.icon_key==42 and not registered)
        registered=true
        return 1
    end,
}
local host = {
    on_tick=function(fn) tick=fn end,
    on_unload=function(fn) unload=fn end,
    stats=function() return {uptime_ms=1} end,
    joaat=string.len,
    log=function(msg) assert(msg:find("tile registered",1,true),msg) end,
    native={available=yes, resolve=yes, handle_valid=yes, call=error},
    ui={available=yes, on_hud=noop, viewport_size=noop, draw_image=noop,
        draw_rect=noop, push_clip_rect=noop, pop_clip_rect=noop},
    input={is_down=noop, pad_is_down=noop, pad_type=noop},
    gameui={
        available=yes, mission_flag=noop,
        status=function() return "phone=ready phone_call_screen=ready phone_app_events=ready" end,
        picture_load=function() return 42 end, picture_release=noop,
        phone={is_open=noop,call_state=noop,app_add=noop,app_poll=noop,app_remove=noop},
    },
}
return function(start)
    start(host,gameUI,phoneApp)
    assert(tick and unload)
    tick(0.016)
    assert(registered)
    unload("reload")
    assert(not registered)
    print("PASS registration and teardown")
end
