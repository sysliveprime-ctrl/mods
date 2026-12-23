--!strict
-- Plays the ATM's own sounds, from the sound bank the stock ATM script opens.
-- Only sounds the game says are in that bank are played; an event without one
-- stays silent. Call only inside vise.on_tick.

local Sound = {}

local BANK = 0x4DD56674 -- joaat("atm_frontend_sounds")
-- The bank's sounds for each event (names found by asking the game; it also has
-- button_press, cash_count, cash_dispense and card_insert).
local NAMES: { [string]: { string } } = {
    move = { "nav" },
    increase = { "amount_increase" },
    decrease = { "amount_decrease" },
    accept = { "select", "button_press" },
    back = { "back" },
    deposit = { "deposit" },
    withdraw = { "withdraw", "cash_dispense" },
}
-- An event without a sound of its own borrows this one's.
local ELSE: { [string]: string } = { increase = "move", decrease = "move", back = "accept", deposit = "accept", withdraw = "accept", refused = "back" }

local MOST = 6 -- voices at once
local LONGEST = 6 -- seconds until a voice is let go whatever it says

type Call = (string, string, ...any) -> any
local function native(name: string, sig: string, ...: any): any
    local ok, result = pcall(vise.native.call, name, sig, ...)
    return if ok then result else nil
end
local call: Call = native

local bank: number? = nil
local chosen: { [string]: number } = {}
local voices: { { id: number, age: number } } = {}

local function let_go(id: number)
    call("AUDIO::_AUDIO_SOUNDBANK_SOUND_STOP", "i32,i32->", id, 0)
    call("AUDIO::_AUDIO_SOUNDBANK_SOUND_CLEANUP", "i32->", id)
end

function Sound.open()
    if bank ~= nil then
        return
    end
    local id = call("AUDIO::_AUDIO_SOUNDBANK_CREATE", "u32,i32->i32", BANK, 0)
    if type(id) ~= "number" or id < 0 then
        vise.log("ATM: no sound bank")
        return
    end
    bank = id
    table.clear(chosen)
    local told = {}
    for event, names in NAMES do
        for _, name in names do
            local hash = vise.joaat(name)
            if call("AUDIO::_AUDIO_SOUNDBANK_CHECK_SOUND_EXISTS", "i32,u32->b", id, hash) == true then
                chosen[event] = hash
                table.insert(told, event .. "=" .. name)
                break
            end
        end
    end
    table.sort(told)
    vise.log("ATM: sounds: " .. (if #told > 0 then table.concat(told, ", ") else "none known"))
end

function Sound.play(event: string)
    local hash = chosen[event] or chosen[ELSE[event] or ""]
    if bank == nil or hash == nil then
        return
    end
    if #voices >= MOST then
        let_go(table.remove(voices, 1).id)
    end
    local options = buffer.create(80) -- all zero: the sound as it is
    local id = call("AUDIO::_AUDIO_SOUNDBANK_SOUND_CREATE", "i32,u32,sbuf->i32", bank, hash, options)
    if type(id) ~= "number" or id < 0 then
        return
    end
    table.insert(voices, { id = id, age = 0 })
    call("AUDIO::_AUDIO_SOUNDBANK_SOUND_PREPARE", "i32->", id)
    call("AUDIO::_AUDIO_SOUNDBANK_SOUND_PLAY", "i32,sbuf->", id, options)
end

-- Every tick, also after closing: lets go of sounds that ended, then the bank.
local closing = false
function Sound.tick(dt: number)
    for i = #voices, 1, -1 do
        local voice = voices[i]
        voice.age += dt
        -- The game says "not playing" just after the start.
        if voice.age > LONGEST or (voice.age > 0.25
            and call("AUDIO::_AUDIO_SOUNDBANK_SOUND_IS_PLAYING", "i32->b", voice.id) ~= true) then
            let_go(voice.id)
            table.remove(voices, i)
        end
    end
    if closing and #voices == 0 then
        Sound.stop()
    end
end

-- Closes once the last sound has ended.
function Sound.close()
    closing = true
end

function Sound.reopen()
    closing = false
    Sound.open()
end

-- Closes at once.
function Sound.stop()
    for _, voice in voices do
        let_go(voice.id)
    end
    table.clear(voices)
    if bank ~= nil then
        call("AUDIO::_AUDIO_SOUNDBANK_CLEANUP", "i32->", bank)
    end
    bank, closing = nil, false
end

-- What a press did, from the page before and after it.
function Sound.event(action: string, before: any, after: any): string?
    if after.changed and not before.changed then
        return after.history[1].kind -- deposit or withdraw
    elseif action == "back" then
        return "back"
    elseif action == "accept" then
        return if after.page == before.page and after.message ~= before.message and after.message ~= "" then "refused" else "accept"
    elseif after.amount ~= before.amount then
        return if after.amount > before.amount then "increase" else "decrease"
    elseif after.place ~= before.place or after.top ~= before.top or after.row ~= before.row or after.footer ~= before.footer then
        return "move"
    end
    return nil
end

function Sound.test(fake: Call?)
    Sound.stop()
    call = fake or native
end

return Sound
