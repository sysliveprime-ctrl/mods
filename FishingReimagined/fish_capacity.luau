-- Copyright (c) 2026 LikesMod. All rights reserved. Part of Fishing Reimagined, licensed only under the LikesMod Licence in LICENSE.txt: no redistribution, modification, rebranding, commercial use or reuse of this code without written permission from LikesMod.
-- How many fish the inventory holds, and buying more room. v1.1.0 "The Merchant Update".
-- The capacity is a record of its own (state.cap in fish_save.luau), never part of the fish record, and only ever goes up.
--   a new player: 20 | a v1.0.1 player (there is a valid fish record, also an empty one): 50, and nothing up to 50 is ever charged for
--   a damaged record: 20 for this session, the size everybody has; it is left as it is and nothing can be bought. Fish beyond that stay and can be sold.
-- load() is for a VISE without save data (before 0.5.2): the mod then works like v1.0.1, without contracts and upgrades, and the starting capacity is in vise.storage.
local M = {}
M.KEY = "fishing_capacity_v1"
M.TIERS = { { cap = 20, price = 0 }, { cap = 35, price = 5000 }, { cap = 50, price = 12500 }, { cap = 75, price = 25000 }, { cap = 100, price = 50000 } }
M.LEGACY = 50
M.HARD_MAX = 100

local say = function(_s) end
local Save = nil
local capacity, origin = M.TIERS[1].cap, nil
local sound = false     -- the record is readable and ours to write
local why_locked = "ВМЕСТИМОСТЬ НЕ ЗАГРУЖЕНА"
local on_change = nil

local function index_of(cap)
    for i, t in ipairs(M.TIERS) do if t.cap == cap then return i end end
    return nil
end
local function readable(rec) return type(rec) == "table" and rec.version == 1 and index_of(rec.capacity) ~= nil and type(rec.origin) == "string" end

-- The record of a loaded save.
function M.attach(save, log)
    say = log or say; Save = save
    local rec = save.state().cap
    capacity, origin, sound, why_locked = M.TIERS[1].cap, nil, false, nil
    if not readable(rec) then
        why_locked = "ЗАПИСЬ ВМЕСТИМОСТИ ПОВРЕЖДЕНА"
        say("CAPACITY | the record is damaged and is left untouched: " .. capacity .. " for this session, upgrades off")
        return capacity
    end
    capacity, origin, sound = rec.capacity, rec.origin, true
    say(string.format("CAPACITY | %d fish", capacity))
    return capacity
end

-- Without save data. fish_record: "none" | "valid" | "bad". Returns the capacity, and false when the fish record may not be created: a new player without a saved capacity
-- would look like a v1.0.1 player next time and get 50.
function M.load(storage, fish_record, log)
    say = log or say; Save = nil
    capacity, origin, sound, why_locked = M.TIERS[1].cap, nil, false, "THIS NEEDS VISE 0.5.2 OR NEWER"
    local ok, rec = pcall(storage.get, M.KEY)
    if ok and rec ~= nil and readable(rec) then
        capacity = rec.capacity
        say(string.format("CAPACITY | %d fish", capacity))
        return capacity, true
    end
    if not ok or rec ~= nil or fish_record == "bad" then
        say("CAPACITY | the record cannot be used: " .. capacity .. " for this session, nothing is written")
        return capacity, fish_record == "valid"
    end
    capacity = fish_record == "none" and M.TIERS[1].cap or M.LEGACY
    pcall(storage.set, M.KEY, { version = 1, capacity = capacity, origin = fish_record == "none" and "new" or "v1.0.1" })
    local okr, back = pcall(storage.get, M.KEY)
    local saved = okr and readable(back) and back.capacity == capacity -- what is stored now decides, not the answer to the write
    say(string.format("CAPACITY | %s player: %d fish%s", fish_record == "none" and "new" or "v1.0.1", capacity, saved and "" or " (not saved)"))
    return capacity, saved or fish_record ~= "none"
end

function M.capacity() return capacity end
function M.on_change(f) on_change = f end
function M.locked() return why_locked end
function M.next_index()
    local i = index_of(capacity)
    return i and i < #M.TIERS and i + 1 or nil
end
-- "owned" | "next" | "locked"
function M.status(i)
    if M.TIERS[i].cap <= capacity then return "owned" end
    return i == M.next_index() and "next" or "locked"
end

-- An upgrade as a payment (see kenton_money.luau).
local function set_size(n, size) n.cap = { version = 1, capacity = size, origin = origin } end
M.owner = {
    valid = function(t) -- exactly the next size at exactly its price
        local i = index_of(t.from)
        return sound and i ~= nil and M.TIERS[i + 1] ~= nil and t.to == M.TIERS[i + 1].cap and t.from == capacity and t.delta == -M.TIERS[i + 1].price
    end,
    result = function(t, s) -- a step that exists at its price, and the size after it is where the next recent upgrade started, or the size now
        local i, size, at = index_of(t.from), sound and s.cap.capacity or nil, false
        if not i or not M.TIERS[i + 1] or t.to ~= M.TIERS[i + 1].cap or t.delta ~= -M.TIERS[i + 1].price then return false end
        for _, x in ipairs(s.done) do
            if at and x.what == "upgrade" then size = x.from; break end
            if x.id == t.id then at = true end
        end
        return t.to == size
    end,
    paid = function(n, t) set_size(n, t.to) end,
    unpaid = function() return true end,
    -- The size goes back only when it is the one that payment gave. Fish beyond the smaller size stay; none can be added until there is room.
    undo = function(n, t)
        local i = index_of(t.from)
        if not sound or not i or not M.TIERS[i + 1] or t.to ~= M.TIERS[i + 1].cap or t.delta ~= -M.TIERS[i + 1].price or n.cap.capacity ~= t.to then return false end
        set_size(n, t.from)
        return true
    end,
    applied = function()
        local now = Save and Save.state() and Save.state().cap
        if not sound or not readable(now) or now.capacity == capacity then return end
        capacity = now.capacity
        say(string.format("CAPACITY | now %d fish", capacity))
        if on_change then on_change(capacity) end
    end,
}

-- What buying a size would do right now. Returns an offer, or nil + reason.
function M.offer(Money, i)
    if why_locked then return nil, why_locked end
    local st = M.status(i)
    if st == "owned" then return nil, "УЖЕ ЕСТЬ" end
    if st == "locked" then return nil, string.format("BUY THE %d FISH UPGRADE FIRST", M.TIERS[M.next_index()].cap) end
    if Money.hold() then return nil, Money.hold() end
    local tier = M.TIERS[i]
    local bucket, balance, why = Money.source(tier.price)
    if not bucket then return nil, why end
    -- Two upgrades within a minute from different purses could not be told apart in a save taken in between: the second waits until the first is certain.
    local recent, mine = Money.recent("upgrade")
    if recent and (recent.bucket ~= bucket or not mine) then return nil, "ПРОВЕРЯЮ ПОСЛЕДНЕЕ УЛУЧШЕНИЕ: ПОДОЖДИТЕ МИНУТУ" end
    return { index = i, from = capacity, to = tier.cap, price = tier.price, bucket = bucket, balance = balance }
end

-- Buys exactly the offer the player confirmed: if anything about it changed meanwhile, nothing happens.
function M.buy(Money, offer)
    local now, why = M.offer(Money, offer.index)
    if not now then return "failed", why end
    if now.from ~= offer.from or now.price ~= offer.price or now.bucket ~= offer.bucket or now.balance ~= offer.balance then return "failed", "БАЛАНС ИЗМЕНИЛСЯ: ПРОВЕРЬТЕ СНОВА" end
    return Money.run("upgrade", offer.bucket, -offer.price, { from = offer.from, to = offer.to }, offer.balance)
end

return M
