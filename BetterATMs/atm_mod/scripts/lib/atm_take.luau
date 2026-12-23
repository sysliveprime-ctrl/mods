--!strict
-- Follows the game's own ATM interaction: the character walks up and plays its
-- animation, our screen opens when that is done, and the character is told to
-- leave when our screen closes. Calls no natives itself, so it can be tested.
--
-- The plugin hides the game's messages about an ATM from the stock ATM script
-- and passes them here. The first starts us; the character's own step then tells
-- when it is ready.

local Take = {}
Take.__index = Take

local COMING = 6 -- seconds the character may need before its interaction starts
local LOST = 1.5 -- seconds without an interaction before we stop waiting for it
local TOO_LONG = 12
local GIVE_UP = 6

-- Should the game end the interaction by itself, our screen stays until the
-- player closes it.
--
-- game: begin(id), arrived(), handover(), state(id) -> number? (nil: not using that ATM), open(id) -> boolean,
-- is_open() -> boolean, close(), exit() -> boolean, clear(), done(), log(text)
function Take.new(game: any): any
    return setmetatable({ game = game, pending = nil, using = nil, leaving = nil } :: any, Take) :: any
end

-- The plugin hid one of the game's messages about this ATM.
function Take:message(id: string)
    if self.using ~= nil then
        self:_arrive(self.using)
        return
    elseif self.leaving ~= nil then
        return
    end
    local p = self.pending
    if p == nil or p.id ~= id or (p.seen and p.state == nil) then
        if p ~= nil and p.id ~= id then
            self.game.done()
        end
        self.pending = { id = id, age = 0, lost = 0, state = nil, came = false, seen = false, second = false }
        self.game.begin(id)
    elseif p.age > 0.5 then -- each message comes twice at once; this is a later one
        p.second = true
        if p.state == nil then
            p.age, p.lost = 0, 0
        end
    end
end

function Take:_arrive(u: any)
    if not u.arrived then
        u.arrived = true
        self.game.arrived()
    end
end

function Take:leave(id: string)
    self.pending, self.using = nil, nil
    self.leaving = { id = id, age = 0, again = 0, asked = false }
end

function Take:_left()
    self.leaving = nil
    self.game.done()
end

-- The stock screen opened after all: get out of its way.
function Take:stock()
    if self.pending ~= nil or self.using ~= nil then
        self.pending, self.using = nil, nil
        self.game.handover()
        self.game.close()
    end
end

-- True while the character is at the ATM or on the way out: keep controls off.
function Take:active(): boolean
    return self.using ~= nil or self.leaving ~= nil or (self.pending ~= nil and self.pending.state ~= nil)
end

function Take:_wait(p: any, dt: number, on: boolean)
    p.age += dt
    p.state = self.game.state(p.id)
    if p.state == nil then
        p.lost += dt
        if p.lost > (if p.seen then LOST else COMING) then
            self.game.log(if p.seen then "the character stopped on the way" else "the character did not start")
            self.pending = nil
            self.game.done()
        end
        return
    end
    p.lost = 0
    p.seen = true
    if p.state ~= 1 then
        p.came = true -- on the way; the game sets 1 on arrival
    end
    if not on or p.age > TOO_LONG then
        self.game.log("the character did not get ready, leaving")
        self:leave(p.id)
    elseif p.state == 1 and (p.came or p.second) then
        self.pending = nil
        if self.game.open(p.id) then
            self.using = { id = p.id, age = 0, lost = 0, arrived = false, free = false }
            if p.second then
                self:_arrive(self.using)
            end
        else
            self.game.log("the screen could not be opened")
            self:leave(p.id)
        end
    end
end

function Take:tick(dt: number, on: boolean)
    if self.pending ~= nil then
        self:_wait(self.pending, dt, on)
    end
    local u = self.using
    if u ~= nil then
        if not self.game.is_open() then
            self:leave(u.id)
        elseif not u.free then
            u.age += dt
            if u.age > 0.7 then
                self:_arrive(u)
            end
            u.lost = if self.game.state(u.id) == nil then u.lost + dt else 0
            if u.lost > 0.5 then
                self.game.log(string.format("the game ended the interaction after %.1f s, our screen stays", u.age))
                u.free = true
            end
        end
    end
    local l = self.leaving
    if l ~= nil then
        l.age += dt
        l.again -= dt
        if self.game.state(l.id) == nil then
            self:_left()
        elseif l.age > GIVE_UP then
            self.game.log("the character did not leave by itself, stopping it")
            self.game.clear()
            self:_left()
        elseif l.again <= 0 then
            l.again = 0.5
            local taken = self.game.exit()
            if l.asked and not taken then
                self:_left() -- already on the way out
            end
            l.asked = l.asked or taken
        end
    end
end

return Take
