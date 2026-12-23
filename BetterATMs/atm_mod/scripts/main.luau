--!strict
-- Our own screen in the game's ATMs (lib/atm_screen, lib/atm_flow, lib/atm_bank).
-- The prompt, the walk-up and the character's animation are the game's own:
-- plugins/atm-mod.asi only keeps the stock screen from opening, and lib/atm_take
-- opens ours in its place. If the plugin cannot do that, it hides the stock
-- prompt instead and this script offers its own.
--   Page Down  our ATM or the stock one

local History = require("@/atm_history")
local Prompt = require("prompt_helpers")
local Sound = require("@/atm_sound")
local Screen = require("@/atm_screen")
local Stay = require("@/atm_stay")
local Take = require("@/atm_take")
local UI = require("ui_kit")
local View = require("@/atm_view")

local REACH = 3 -- metres from the ATM at which our prompt is made

type Atm = { id: string, x: number, y: number, z: number, stock: boolean? }

local on = true
local atms: { Atm } = {}
local heard = math.huge -- seconds since the plugin last sent ATMs
local since_hold = math.huge
local since_look = 0
local prompt: number? = nil
local prompt_atm = ""
local messages: { string } = {}
local stock_opened = false
local locked = math.huge -- seconds since our screen last had the controls

local function on_player(name: string, sig: string, ...: any): any
    local ok_ped, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok_ped then
        return nil
    end
    local ok, result = pcall(vise.native.call, name, sig, ped, ...)
    return if ok then result else nil
end

local EXIT = vise.joaat("exit")
local step: number? = nil -- the last one, to log changes
local take = Take.new({
    begin = function(id: string)
        History.wake() -- it may take a few seconds: start during the walk-up
        Stay.begin(View.handle(id))
    end,
    arrived = Stay.arrive,
    handover = Stay.forget,
    state = function(id: string): number?
        local now = View.interaction(id)
        if now ~= step then
            step = now
            vise.log("ATM: the character's step is now " .. tostring(now))
        end
        return now
    end,
    open = function(id: string): boolean
        return Screen.open(id)
    end,
    is_open = Screen.is_open,
    close = Screen.close,
    exit = function(): boolean
        return on_player("TASK::_REQUEST_TASK_INTERACTION_STATE_TRANSITION", "h,u32,b->b", EXIT, false) == true
    end,
    clear = function()
        on_player("TASK::CLEAR_PED_TASKS", "h,b,b->", false, false)
    end,
    done = function()
        Stay.finish()
        vise.events.emit("atm-mod:done", {})
    end,
    log = function(text: string)
        vise.log("ATM: " .. text)
    end,
})

vise.events.on("atm-mod:use", function(use: any)
    if on and type(use) == "table" and type(use.id) == "string" then
        table.insert(messages, use.id)
    end
end)

vise.events.on("atm-mod:stock", function(_: any)
    stock_opened = true
end)

vise.events.on("atm-mod:atms", function(list: any)
    -- With the stock ATM on the list is empty: keep the last one, to watch it
    if type(list) == "table" and (on or #list > 0) then
        atms = list
        heard = 0
    end
end)

local function drop_prompt()
    if prompt ~= nil then
        Prompt.remove(prompt)
        prompt = nil
        prompt_atm = ""
    end
end

local function nearest(): (Atm?, number)
    local ok_ped, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if not ok_ped then
        return nil, 0
    end
    local ok, x, y, z = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
    if not ok then
        return nil, 0
    end
    local best, best_distance = nil :: Atm?, REACH
    for _, atm in atms do
        local distance = math.sqrt((atm.x - x) ^ 2 + (atm.y - y) ^ 2 + (atm.z - z) ^ 2)
        if distance < best_distance then
            best, best_distance = atm, distance
        end
    end
    return best, z
end

-- Keeps one prompt, at the ATM the player stands at.
local function look()
    local atm: Atm?, height = nil, 0
    if on and heard < 2 and not UI.busy() then
        atm, height = nearest()
    end
    if atm == nil or atm.stock then -- the game has its own prompt there
        drop_prompt()
        return
    end
    if prompt ~= nil and (prompt_atm ~= atm.id or not Prompt.exists(prompt)) then
        drop_prompt()
    end
    if prompt == nil then
        -- At the player's height: an ATM's own position may be at its foot.
        local id, problem = Prompt.at(atm.x, atm.y, height + 0.3, "ИСПОЛЬЗОВАТЬ БАНКОМАТ")
        if problem ~= nil then
            vise.log("ATM: prompt: " .. problem)
        end
        if id ~= nil then
            prompt, prompt_atm = id, atm.id
        end
    end
end

vise.on_tick(function(dt: number)
    UI.tick(dt)
    if not vise.native.available() then
        return
    end
    heard += dt
    since_hold += dt
    since_look += dt
    if vise.input.just_pressed("PAGEDOWN") then
        on = not on
        since_hold = math.huge
        View.reset()
        if not on then
            Screen.close()
        end
        UI.notify(if on then "Банкомат включён." else "Банкомат выключен. Оригинальный экран вернётся через 3 секунды.")
        vise.log("ATM: custom ATM " .. (if on then "on" else "off"))
    end
    if on and since_hold >= 1 then
        since_hold = 0
        vise.events.emit("atm-mod:hold", {})
    end
    if prompt ~= nil and not UI.busy() and Prompt.pressed(prompt) then
        local id = prompt_atm
        drop_prompt()
        if not Screen.open(id) then
            vise.log("ATM: the screen could not be opened")
        end
    end
    for _, id in messages do
        take:message(id)
    end
    table.clear(messages)
    if stock_opened then
        stock_opened = false
        take:stock() -- never two screens at once: both would hear the buttons
    end
    take:tick(dt, on)
    History.tick()
    Sound.tick(dt)
    if not on then
        local atm = nearest() -- the stock ATM is on: copy its camera
        if atm ~= nil then
            View.watch(atm.id, dt)
        end
    end
    if since_look >= 0.25 then
        since_look = 0
        look()
    end
end)

-- After the other handler, so after the kit; on its own because it is many calls.
vise.on_tick(function(dt: number)
    if not vise.native.available() then
        return
    end
    locked = if take:active() or Screen.is_open() then 0 else locked + dt
    if locked < 0.3 or (locked < 2 and Screen.pressing()) then
        Screen.lock()
    end
end)

vise.on_unload(function(_reason: string)
    if vise.native.available() then
        Screen.close()
        Sound.stop()
        if take:active() then
            take.game.exit()
        end
        Stay.finish()
    end
end)

vise.log("ATM: custom ATM script loaded")
