--!strict
-- What the ATM's buttons do: pages, focus and the amount. Draws nothing and
-- calls no natives, so it can be tested with a pretend bank.
--
-- On Deposit and Withdraw the player picks a digit place (1, 10 ... 100K);
-- left and right then change the amount by exactly that much.

local Flow = {}
Flow.__index = Flow

Flow.PLACES = { 1, 10, 100, 1000, 10000, 100000 }
Flow.PLACE_NAMES = { "1", "10", "100", "1K", "10K", "100K" }
Flow.HOME = { "deposit", "withdraw", "history" }
local HISTORY_MAX = 100 -- as many as the game keeps
Flow.VISIBLE = 7 -- transactions on the page at once

-- Rows of an amount page, top to bottom.
Flow.AMOUNT, Flow.PLACE, Flow.FOOTER = 1, 2, 3
Flow.BACK, Flow.CONFIRM = 1, 2

export type Entry = { kind: string, amount: number }

function Flow.money(n: number): string
    if n < 0 then
        return "..."
    end
    local grouped = string.reverse((string.gsub(string.reverse(string.format("%d", n)), "(%d%d%d)", "%1,")))
    return "$" .. (string.gsub(grouped, "^,", ""))
end

-- bank: wallet(), balance(), room(), deposit(n), withdraw(n). history: newest first.
function Flow.new(bank: any, history: { Entry }?): any
    local self = setmetatable({}, Flow) :: any
    self.bank = bank
    self.history = history or {}
    self.place = 3
    self.moved = false -- true once money was moved: then the last page says thanks
    self.count = 0 -- transactions there are to show; set by the screen
    self.top = 1 -- the first one on the page
    self.amount = 0
    self:refresh()
    self:go("home")
    return self
end

function Flow:go(page: string)
    self.page = page
    self.row = 1
    self.top = 1
    self.footer = Flow.CONFIRM
    self.amount = if page == "deposit" then self:most() else 0 -- a deposit starts at everything
    self.message = nil
    self.done = false
end

-- Reads the balances again (the game books a transaction a moment later).
function Flow:refresh()
    self.balance = self.bank.balance()
    self.wallet = self.bank.wallet()
    self.room = self.bank.room()
    if self.balance >= 0 and self.wallet >= 0 and self.room >= 0 then
        self.amount = math.min(self.amount, self:most())
    end
end

-- The most that can be moved on this page.
function Flow:most(): number
    local most = if self.page == "deposit" then math.min(self.wallet, self.room)
        else math.min(self.balance, 999999999 - math.max(0, self.wallet))
    return math.max(0, most)
end

-- What stays behind once this amount is moved: cash on a deposit, else bank money.
function Flow:remaining(): number
    local from = if self.page == "deposit" then self.wallet else self.balance
    return if from < 0 then -1 else math.max(0, from - self.amount)
end

-- Why nothing can be deposited right now, or nil when something can.
function Flow:problem(): string?
    if self.page ~= "deposit" then
        return nil
    elseif self.wallet < 0 or self.balance < 0 or self.room < 0 then
        return "Не могу сейчас прочитать ваш счёт"
    elseif self.room == 0 then
        return "Ваш банковский счёт переполнен"
    elseif self.wallet == 0 then
        return "У вас нет наличных для внесения"
    end
    return nil
end

function Flow:_leave()
    if self.moved then
        self:go("bye")
    else
        self.done = true
    end
end

function Flow:limit(): number
    return if self.balance >= 0 and self.room >= 0 then self.balance + self.room else -1
end

function Flow:_confirm()
    if self.amount < 1 then
        self.message = if self:problem() == nil then "Сначала выберите сумму" else nil -- the page shows the problem
        return
    end
    local kind = self.page
    local moved, problem = self.bank[kind](self.amount)
    if moved > 0 then
        table.insert(self.history, 1, { kind = kind, amount = moved })
        self.history[HISTORY_MAX + 1] = nil
        self.moved = true
        self:go("home")
        self.message = (if kind == "deposit" then "Внесено " else "Снято ") .. Flow.money(moved)
        self.changed = true
    end
    self.message = problem or self.message
    self:refresh()
end

function Flow:_press_home(action: string)
    if action == "up" then
        self.row = math.max(1, self.row - 1)
    elseif action == "down" then
        self.row = math.min(#Flow.HOME + 1, self.row + 1)
    elseif action == "back" then
        self:_leave()
    elseif action == "accept" then
        local page = Flow.HOME[self.row]
        if page ~= nil then
            self:go(page)
        else
            self:_leave()
        end
    end
end

function Flow:_press_amount(action: string)
    local step = if action == "left" then -1 elseif action == "right" then 1 else 0
    if action == "up" then
        self.row = math.max(Flow.AMOUNT, self.row - 1)
    elseif action == "down" then
        self.row = math.min(Flow.FOOTER, self.row + 1)
    elseif action == "tab_left" or action == "tab_right" then
        self.place = math.clamp(self.place + (if action == "tab_left" then -1 else 1), 1, #Flow.PLACES)
    elseif action == "back" then
        self:go("home")
    elseif step ~= 0 then
        self.message = nil
        if self.row == Flow.AMOUNT then
            self.amount = math.clamp(self.amount + step * Flow.PLACES[self.place], 0, self:most())
        elseif self.row == Flow.PLACE then
            self.place = math.clamp(self.place + step, 1, #Flow.PLACES)
        else
            self.footer = math.clamp(self.footer + step, Flow.BACK, Flow.CONFIRM)
        end
    elseif action == "accept" then
        if self.row == Flow.PLACE then
            self.row = Flow.AMOUNT -- picked: now left and right count by it
        elseif self.row == Flow.AMOUNT then
            self.row, self.footer = Flow.FOOTER, Flow.CONFIRM
        elseif self.footer == Flow.CONFIRM then
            self:_confirm()
        else
            self:go("home")
        end
    end
end

-- One press: up, down, left, right, accept, back, tab_left or tab_right.
function Flow:press(action: string)
    if self.page == "home" then
        self:_press_home(action)
    elseif self.page == "bye" then
        self.done = self.done or action == "accept" or action == "back"
    elseif self.page == "history" then
        local by = ({ up = -1, down = 1, tab_left = -Flow.VISIBLE, tab_right = Flow.VISIBLE } :: { [string]: number })[action]
        if action == "back" or action == "accept" then
            self:go("home")
        elseif by ~= nil then
            self.top = math.clamp(self.top + by, 1, math.max(1, self.count - Flow.VISIBLE + 1))
        end
    else
        self:_press_amount(action)
    end
end

return Flow
