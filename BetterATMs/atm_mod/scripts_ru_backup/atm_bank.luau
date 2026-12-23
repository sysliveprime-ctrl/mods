--!strict
-- Moves in-game money between the wallet and the bank for atm_mod.luau.
-- The bank only changes through the game's own transactions (_BANK_DEBIT and
-- _BANK_CREDIT); writing it directly would make the game refuse ATMs until the
-- next load. Call only inside vise.on_tick.

local Bank = {}

local WALLET = 0x96F2DE61 -- PATHSET_PLAYER_CURRENCY
local BANK = 0x545AA73A -- PATHSET_PLAYER_CURRENCY_BANK
local WALLET_MAX = 999999999
local BUSY = "Банк занят. Попробуйте через минуту."

-- Tests put a pretend bank here.
Bank.call = function(name: string, signature: string, ...: any): any
    local ok, value = pcall(vise.native.call, name, signature, ...)
    return if ok and type(value) == "number" then value else -1
end

local function add_wallet(delta: number): number
    return Bank.call("VISE::_ADD_CASH", "u32,i64->i64", WALLET, delta)
end

-- What is in the wallet and the bank; -1 when it cannot be read.
function Bank.wallet(): number
    return add_wallet(0)
end

function Bank.balance(): number
    return Bank.call("VISE::_ADD_CASH", "u32,i64->i64", BANK, 0) -- 0 only reads
end

-- What still fits in the bank; -1 when it cannot be read.
function Bank.room(): number
    return Bank.call("VISE::_BANK_ROOM", "->i64")
end

-- Both return the amount moved, or 0 and what to tell the player.
function Bank.withdraw(amount: number): (number, string?)
    local wallet = Bank.wallet()
    if wallet < 0 then
        return 0, BUSY
    end
    amount = math.min(math.floor(amount), WALLET_MAX - wallet)
    if amount < 1 then
        return 0, "Нечего снимать."
    end
    local taken = Bank.call("VISE::_BANK_DEBIT", "i64->i64", amount)
    if taken == 0 then
        return 0, "Недостаточно денег на счёте."
    elseif taken < 0 then
        return 0, BUSY
    end
    if add_wallet(taken) < 0 then
        local back = Bank.call("VISE::_BANK_CREDIT", "i64->i64", taken)
        vise.log(string.format("ATM: wallet refused $%d; $%d put back in the bank", taken, back))
        return 0, "Что-то пошло не так. Загрузите последнее сохранение."
    end
    return taken, nil
end

function Bank.deposit(amount: number): (number, string?)
    local wallet = Bank.wallet()
    local room = Bank.room()
    if wallet < 0 or room < 0 then
        return 0, BUSY
    end
    amount = math.floor(amount)
    if amount < 1 then
        return 0, "Нечего вносить."
    elseif amount > wallet then
        return 0, "Недостаточно наличных."
    elseif room == 0 then
        return 0, "Ваш банковский счёт переполнен."
    end
    amount = math.min(amount, room)
    if add_wallet(-amount) < 0 then
        return 0, BUSY
    end
    local taken = math.max(0, Bank.call("VISE::_BANK_CREDIT", "i64->i64", amount))
    if taken < amount and add_wallet(amount - taken) < 0 then
        vise.log(string.format("ATM: $%d could not be returned to the wallet", amount - taken))
        return taken, "Что-то пошло не так. Загрузите последнее сохранение."
    end
    return taken, if taken == 0 then BUSY else nil
end

return Bank
