--!strict
-- What the stock ATM script does around its screen, besides the screen: it tells
-- the game that the player is using an ATM, and takes that back afterwards. We
-- keep that script out, so we do it, in the order recorded from it.
-- Left out: its two PLAYER::SET_PLAYER_CONTROL calls (5, 0x95310819 and 3,
-- 0xF9EC8070). After a run with them the character stayed invisible, and nothing
-- recorded takes them back.

local Stay = {}

local USING = vise.joaat("playerusingatm") -- 0x537A6618
local COMING = 0x0C89E461 -- these two names are not known
local FREE = 0x78626ED2

type Call = (string, string, ...any) -> any

local function native(name: string, sig: string, ...: any): any
    local ok, result = pcall(vise.native.call, name, sig, ...)
    if not ok then
        vise.log("ATM: " .. name .. " failed: " .. tostring(result))
        return nil
    end
    return result
end

local call: Call = native
local atm: any = nil -- the ATM's handle, from the prompt until the player has left
local arrived = false

local function goal(on: boolean, context: number)
    if on then
        call("MISC::ACTIVATE_GOAL_CONTEXT", "u32->u32", context)
    else
        call("MISC::DEACTIVATE_GOAL_CONTEXT", "u32->", context)
    end
end

local function in_use(on: boolean)
    call("ENTITY::_SET_ENTITY_INTERACTION_ENABLED", "h,i32,b,b->", atm, 0, on, false)
end

-- The player pressed the prompt.
function Stay.begin(handle: any)
    if atm ~= nil or handle == nil then
        return
    end
    atm, arrived = handle, false
    in_use(true)
    call("MISC::_SET_SCRIPT_GLOBAL_FLAG", "i32,b->", 0, false)
    goal(false, FREE)
    goal(true, COMING)
end

-- The character is ready at the ATM.
function Stay.arrive()
    if atm == nil or arrived then
        return
    end
    arrived = true
    goal(true, USING)
end

-- The player has left, or never came. Safe to call at any time.
function Stay.finish()
    if atm == nil then
        return
    end
    if arrived then
        goal(false, USING)
    end
    call("MISC::_SET_SCRIPT_GLOBAL_FLAG", "i32,b->", 0, true)
    goal(true, FREE)
    goal(false, COMING)
    in_use(false)
    atm, arrived = nil, false
end

-- The stock script is running after all and cleans up itself.
function Stay.forget()
    atm, arrived = nil, false
end

-- For the test: calls go to fake instead of the game (nil: back to the game).
function Stay.test(fake: Call?)
    Stay.forget()
    call = fake or native
end

return Stay
