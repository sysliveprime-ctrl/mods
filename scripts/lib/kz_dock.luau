--!strict
-- KZIOX dock, by kziox: one icon instead of many. With KZIOX OS installed an app lives inside it and gives its place on the
-- phone's home screen back. Without KZIOX OS it has its own icon there, as before.
--   local dock = Dock.new({ id = "my_app", label = "Моё приложение", icon_path = "my_app/icon.png", app = App, log = "my_mod: " })
--   dock.tick(dt) every tick; dock.unload() at the end
local Dock = {}
function Dock.new(o: any): any
    local M = {}
    local okUI, GameUI: any = pcall(require, "game_ui")
    if not okUI then GameUI = nil end
    local tile: number? = nil
    local G: any = (vise :: any).gameui
    local key: any = nil
    local os_t, wait, try_at = 0.0, 5.0, 0.0 -- os_t: how long ago KZIOX OS was heard
    local os_on, from_os, was_open, said = false, false, false, ""
    local function me() vise.events.emit("kz_os:dock", { id = o.id, label = o.label }) end
    vise.events.on("kz_os:here", function()
        if not os_on then me() end
        os_on, os_t = true, 0
    end)
    vise.events.on("kz_os:gone", function() os_on, wait = false, 1 end)
    vise.events.on("kz_os:open", function(p: any)
        if type(p) == "table" and p.id == o.id then
            from_os = true
            o.app.open()
        end
    end)
    me()
    function M.tick(dt: number)
        os_t += dt
        if os_on and os_t > 12 then os_on = false end
        local open = o.app.is_open()
        if was_open and not open and from_os then
            from_os = false
            vise.events.emit("kz_os:back", { id = o.id })
        end
        was_open = open
        if GameUI == nil or GameUI.phone == nil then return end
        if os_on then
            if tile ~= nil and not open then
                pcall(GameUI.phone.remove, "app", tile)
                tile = nil
                -- VISE holds only 16 pictures of all mods together: the icon's goes back
                if key ~= nil and G ~= nil then pcall(G.picture_release, key) key = nil end
                o.app.set_tile(nil)
                vise.log(o.log .. "теперь живёт в KZIOX OS")
            end
            return
        end
        if wait > 0 then wait -= dt return end
        if tile ~= nil then return end
        try_at -= dt
        if try_at > 0 then return end
        try_at = 8 -- a mod that goes makes room
        if key == nil and G ~= nil and type(G.picture_load) == "function" then
            local okk, k = pcall(G.picture_load, o.icon_path, string.match(o.icon_path, "([^/]+)%.%w+$"))
            if okk and type(k) == "string" then key = k end
        end
        local ok, id, err = pcall(GameUI.phone.app, { id = o.id, label = o.label, icon_key = key, icon_path = if key == nil then o.icon_path else nil, on_open = function() o.app.open() end })
        if ok and type(id) == "number" then
            tile = id
            o.app.set_tile(id)
            vise.log(o.log .. "приложение телефона готово")
        else
            local why = tostring(if ok then err else id)
            if why ~= said then said = why vise.log(o.log .. "приложения телефона ещё нет: " .. why) end
            if o.failed ~= nil then o.failed(why) end
        end
    end
    function M.docked(): boolean return os_on end
    function M.unload() end
    return M
end
return Dock
