-- Copyright (c) 2026 LikesMod. All rights reserved. Part of Fishing Reimagined, licensed only under the LikesMod Licence in LICENSE.txt: no redistribution, modification, rebranding, commercial use or reuse of this code without written permission from LikesMod.
-- Kenton's contracts: rules and saved state, without any drawing. v1.1.0 "The Merchant Update".
-- Three listings per rotation, a new rotation every three in-game days. Accepted contracts stay until they are finished, next to the new listings.
-- Everything is one record (state.con in fish_save.luau). A change is saved first and only used once that was accepted. The random numbers go on from the saved record, so
-- loading the same save again brings the same listings. A delivery changes the fish and the contract in one write: it has happened completely or not at all.
local M = {}
M.RULES = {
    listings = 3, period = 3 * 1440, min_need = 8, max_need = 20,
    bonus = { { 16, 30 }, { 12, 20 }, { 8, 10 } },             -- at least this many fish -> percent
    weight_chance = 20, weight_bonus = 15, weight_share = 0.6, -- percent of listings; extra percent; share of your own heaviest fish of that species
    exclusive_chance = 2.5, exclusive_bonus = 50, exclusive_need = 8,
    floor_percent = 110,                                       -- never less than the normal sale value of the delivered fish + 10%
    pick = { ["Common"] = 10, ["Uncommon"] = 6, ["Rare"] = 3, ["Very rare"] = 1 }, -- how often a species of this rarity is asked for
    exclusive_rarity = "Legendary",
}
local JUMP_MAX = 1440       -- one jump of the clock between two looks (sleeping) counts for a day at most
local MAX_OPEN = 30         -- technical limit: keeps the saved record small
local SAVE_SECONDS = 30     -- real seconds between two notes of the elapsed time in the save data (a game save in between lacks at most that much of it)

local R = M.RULES
local api, Save = nil, nil
local rec = nil             -- the saved state in use
local problem = "КОНТРАКТЫ НЕ ЗАГРУЖЕНЫ"
local Money = nil
local raw = nil             -- a damaged record, kept as it is
local rng = 1
local last = nil            -- the clock at the last look: { y, m, d = the date or nil, t = minutes of the day }
local retries = 0
local gap = true            -- the clock was unreadable since the last look (start, loading screen)
local clock, look_at, save_at, retry_at = 0, 0, SAVE_SECONDS, 0
local dirty = false         -- rec is ahead of the saved record: catches and time, written with the next change
local synced = nil          -- the saved record rec was made from
M.revision = 0              -- changes whenever something to show changed

local function say(s) api.log("CONTRACTS | " .. s) end
local function random(n) rng = (rng * 16807) % 2147483647; return rng % n + 1 end
local function whole(v, lo, hi) return type(v) == "number" and v == v and v % 1 == 0 and v >= lo and v <= hi end
local function copy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = copy(x) end
    return out
end

-- Applies a change to a copy, saves it, and only then uses it.
local function change(f, how)
    if not rec or problem then return false end
    local n = copy(rec)
    f(n)
    if not Save.commit(function(s) s.con = n end, how) then return false end
    rec = n; synced = Save.state().con; dirty = false; M.revision = M.revision + 1
    return true
end
local function find(r, id)
    for _, c in ipairs(r.items) do if c.id == id then return c end end
    return nil
end

local STATES = { offer = true, active = true, owed = true, done = true }
local function pounds(v) return type(v) == "number" and v > 0 and v < 100000 end
local function weights_ok(t)
    if type(t) ~= "table" then return false end
    for name, lb in pairs(t) do if not api.species[name] or not pounds(lb) then return false end end
    return true
end
local function valid(r)
    if type(r) ~= "table" or r.version ~= 1 or type(r.items) ~= "table" or not weights_ok(r.best) or not (r.second == nil or weights_ok(r.second)) then return false end
    if not whole(r.rotation, 0, 1e9) or not whole(r.seq, 0, 1e12) or not whole(r.elapsed, 0, R.period) or not (r.rng == nil or whole(r.rng, 1, 2147483646)) then return false end
    local n, ids, taken, offers, open = 0, {}, {}, 0, 0
    for k in pairs(r.items) do
        if not whole(k, 1, 2 * MAX_OPEN) then return false end
        n = n + 1
    end
    if n ~= #r.items then return false end
    for _, c in ipairs(r.items) do
        if type(c) ~= "table" or type(c.id) ~= "string" or not string.match(c.id, "^%d+%-%d+$") or ids[c.id] or type(c.sp) ~= "string" or not STATES[c.st] or not api.species[c.sp] then return false end
        ids[c.id] = true
        if not whole(c.need, R.min_need, R.max_need) or not whole(c.got, 0, c.need) or not whole(c.list, c.need, 99999999) or not whole(c.bonus, 0, 500) then return false end
        if not whole(c.value, c.got, 99999999) or (c.got == 0 and c.value ~= 0) then return false end
        if c.min ~= false and not pounds(c.min) then return false end
        if c.ex ~= nil and c.ex ~= true then return false end
        if c.pv ~= nil and c.pv ~= api.pricing then return false end
        if c.st == "offer" then offers = offers + 1; if c.got ~= 0 then return false end
        elseif c.st == "active" then open = open + 1; if c.got >= c.need then return false end
        else
            if c.got ~= c.need then return false end
            if c.st == "owed" then open = open + 1 end
        end
        if c.st ~= "done" then if taken[c.sp] then return false end taken[c.sp] = true end -- one open contract a species
    end
    if offers > R.listings or open > MAX_OPEN then return false end
    return true
end

-- The reward: what was listed, or the real sale value of the delivered fish (weights included) + 10%, whichever is more. Rounded up to whole dollars.
function M.reward(c)
    local floor_value = (c.value * R.floor_percent + 99) // 100
    return math.max(c.list, floor_value), floor_value > c.list
end

-- ---- payment of a finished contract (see kenton_money.luau) --------------------------------------------------------------------------------------------------------
local function reward_of(r, t) -- the contract a payment is for, in exactly the state and with exactly the amount it must have
    local c = type(t.contract) == "string" and r and find(r, t.contract) or nil
    return c ~= nil and t.delta == M.reward(c) and c or nil
end
local function set_state(n, t, from, to)
    if not rec or problem then return false end
    local r = copy(n.con ~= Save.state().con and n.con or rec) -- rec also holds the time since the last write
    local c = reward_of(r, t)
    if not c or c.st ~= from then return false end
    c.st = to; n.con = r
    return true
end
M.owner = {
    valid = function(t) local c = not problem and reward_of(rec, t); return c ~= nil and c ~= false and c.st == "owed" end,
    result = function(t) local c = not problem and reward_of(rec, t); return c ~= nil and c ~= false and c.st == "done" end,
    paid = function(n, t) return set_state(n, t, "owed", "done") end,
    unpaid = function() return true end,
    undo = function(n, t) return set_state(n, t, "done", "owed") end,
    applied = function()
        local now = Save.state() and Save.state().con
        if now == synced then return end -- another payment, or only the note of one: what was caught and the time that passed since the last write stay
        if rec and not problem and now and valid(now) then synced = now; rec = copy(now); rec.second = rec.second or {}; dirty = false; M.revision = M.revision + 1 end
    end,
    settled = function(t, paid) if api.paid then api.paid(paid, t) end end,
}
-- Contracts whose reward may still have to be given again: a result of the last minute, or a question that is not answered.
local function in_payment()
    local s, out = Save.state(), {}
    for _, t in ipairs(type(s.done) == "table" and s.done or {}) do if type(t) == "table" and t.contract then out[t.contract] = true end end
    if type(s.pay) == "table" and s.pay.contract then out[s.pay.contract] = true end
    return out
end

-- ---- loading --------------------------------------------------------------------------------------------------------------------------------------------------
-- o.save: the state of the loaded save (fish_save.luau). Called again whenever another save was loaded.
function M.load(o)
    api, Money, Save = o, o.money, o.save
    rec, raw, problem = nil, nil, nil
    last, gap, dirty, retry_at, retries = nil, true, false, 0, 0
    M.revision = M.revision + 1
    local saved = Save.state().con
    if saved ~= nil and not valid(saved) then
        raw = saved
        problem = "ЗАПИСЬ КОНТРАКТА ПОВРЕЖДЕНА"
        say("the record is damaged; it is left untouched and contracts are off")
        return false
    end
    synced = saved
    rec = saved and copy(saved) or { version = 1, seq = 0, rotation = 0, elapsed = 0, items = {}, best = {}, second = {} }
    rec.second = rec.second or {}
    rng = rec.rng or math.floor(tonumber(o.seed) or 0) % 2147483646 + 1
    if not rec.rng then for _ = 1, 5 do random(2) end end
    say(string.format("loaded | rotation %d | %d contracts | %d in-game minutes into the rotation", rec.rotation, #rec.items, rec.elapsed))
    return true
end
function M.unload() rec, problem = nil, "ВАШЕ СОХРАНЕНИЕ НЕ ЗАГРУЖЕНО"; M.revision = M.revision + 1 end
function M.damaged() return raw ~= nil end
function M.problem()
    return problem
end
-- Why nothing can be accepted, delivered or collected at the moment (a payment is being checked, the save is still loading), or nil.
function M.waiting() return Money.hold() end

-- ---- listings ------------------------------------------------------------------------------------------------------------------------------------------------
local function bonus_for(need)
    for _, b in ipairs(R.bonus) do if need >= b[1] then return b[2] end end
    return R.bonus[#R.bonus][2]
end
-- Older accepted and completed contracts retain the original version and terms.
local function listed(sp, need, min, bonus, pv) return (api.price(sp, min or nil, pv or 1) * need * (100 + bonus) + 99) // 100 end

-- Quote legacy offers at Standard prices without writing during load, payment
-- recovery or browsing. Acceptance persists only the selected offer, atomically.
local function quote(c)
    if not c or c.st ~= "offer" or c.pv ~= nil or api.pricing ~= 2 then return c end
    local q = copy(c)
    q.pv = api.pricing
    q.list = listed(q.sp, q.need, q.min, q.bonus, q.pv)
    return q
end

local function new_listings(r)
    local pool, special, used = {}, {}, {}
    for _, c in ipairs(r.items) do used[c.sp] = true end -- not a species that is still on a contract
    for _, name in ipairs(api.species_names) do
        local rarity = api.species[name].rarity
        if not used[name] then
            if rarity == R.exclusive_rarity then special[#special + 1] = name
            elseif R.pick[rarity] then pool[#pool + 1] = name end
        end
    end
    for _ = 1, R.listings do
        if #pool == 0 and #special == 0 then break end -- every species is on an open contract
        r.seq = r.seq + 1
        local c = { id = string.format("%d-%d", r.rotation, r.seq), got = 0, value = 0, st = "offer", min = false }
        if #special > 0 and (random(1000) <= R.exclusive_chance * 10 or #pool == 0) then
            c.sp = table.remove(special, random(#special)); c.need = R.exclusive_need; c.bonus = R.exclusive_bonus; c.ex = true
        else
            local total = 0
            for _, name in ipairs(pool) do total = total + R.pick[api.species[name].rarity] end
            local at, picked = random(total), #pool
            for n, name in ipairs(pool) do
                at = at - R.pick[api.species[name].rarity]
                if at <= 0 then picked = n; break end
            end
            c.sp = table.remove(pool, picked)
            c.need = R.min_need + random(R.max_need - R.min_need + 1) - 1
            c.bonus = bonus_for(c.need)
            -- A weight is only asked for while weights are being measured, and only if two fish of the species at least that heavy were landed: one wrong reading is never enough.
            local min = r.best[c.sp] and math.floor(r.best[c.sp] * R.weight_share * 2) / 2 or 0
            local proven = (r.second[c.sp] or 0) >= min and (not api.weights_ok or api.weights_ok() == true)
            if random(100) <= R.weight_chance and min >= 0.5 and proven then c.min = min; c.bonus = c.bonus + R.weight_bonus end
        end
        c.pv = api.pricing
        c.list = listed(c.sp, c.need, c.min, c.bonus, c.pv)
        r.items[#r.items + 1] = c
    end
end

-- The two heaviest fish of each species the player has landed: from each catch, and from the inventory's rows (a fish there may be one that is already noted).
local function remember(r, name, lb)
    local best, second = r.best[name] or 0, r.second[name] or 0
    if lb > best then r.best[name] = lb; if best > 0 then r.second[name] = best end
    elseif lb > second then r.second[name] = lb
    else return false end
    return true
end
local function note(r, row)
    if not api.species[row.name] then return end
    local one, two = 0, 0
    for _, e in ipairs(row.fish) do
        local lb = pounds(e.lb) and e.lb or 0
        if lb > one then one, two = lb, one elseif lb > two then two = lb end
    end
    if one > 0 and one ~= r.best[row.name] then remember(r, row.name, one) end
    if two > 0 and two > (r.second[row.name] or 0) then r.second[row.name] = two end
end
function M.caught(name, lb)
    if not rec or problem or not pounds(lb) or not api.species[name] then return end
    if remember(rec, name, lb) then dirty = true end -- saved with the next write
end

local function unfinished(c) return c.st == "active" or c.st == "owed" end
local function rotate()
    local start, paying = rng, in_payment()
    local done = change(function(r)
        local keep = {}
        for _, c in ipairs(r.items) do if unfinished(c) or paying[c.id] then keep[#keep + 1] = c end end
        r.items = keep
        r.elapsed = 0
        r.rotation = r.rotation + 1
        for _, row in ipairs(api.rows()) do note(r, row) end
        new_listings(r)
        r.rng = rng
    end)
    if done then say(string.format("rotation %d: %d new listings", rec.rotation, #M.list(1))) else rng = start end
    return done
end

-- ---- time ----------------------------------------------------------------------------------------------------------------------------------------------------
-- Days from one date to another, or nil when one is no date. Nobody has confirmed whether the game counts months from 0 or from 1: both are tried, and where both are possible
-- the smaller difference counts, so that no time is ever won by it.
local LENGTH = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }
local function serial(c, first)
    local y, m, d = c.y, c.m, c.d
    if not whole(y, 1, 9999) or not whole(m, first, first + 11) or not whole(d, 1, 31) then return nil end
    m = m - first + 1
    local leap = y % 4 == 0 and (y % 100 ~= 0 or y % 400 == 0)
    if d > LENGTH[m] + ((m == 2 and leap) and 1 or 0) then return nil end
    local n = (y - 1) * 365 + (y - 1) // 4 - (y - 1) // 100 + (y - 1) // 400 + d
    for i = 1, m - 1 do n = n + LENGTH[i] end
    return n + ((m > 2 and leap) and 1 or 0)
end
local function days_between(a, b)
    local out = nil
    for first = 0, 1 do
        local x, y = serial(a, first), serial(b, first)
        if x and y and (out == nil or math.abs(y - x) < math.abs(out)) then out = y - x end
    end
    return out
end
M.days_between = days_between
local function look()
    local now = api.now()
    if not now then gap = true; return end
    if not last or gap then last = now; gap = false; return end -- after a start or a loading screen the clock may be anywhere: that difference never counts
    local d, days = now.t - last.t, days_between(last, now)
    if days then d = d + days * 1440
    elseif d < -720 then d = d + 1440 end
    if days and days < 0 then say("the in-game date went back without another save being loaded (VISE generation " .. tostring(Save.generation and Save.generation()) .. "): no time counts") end
    last = now
    if d <= 0 then return end -- the clock went back: no time is lost and none is won
    local before = rec.elapsed
    rec.elapsed = math.min(R.period, before + math.min(d, JUMP_MAX))
    if rec.elapsed ~= before then dirty = true; M.revision = M.revision + 1 end
end
function M.remaining() return rec and math.max(0, R.period - rec.elapsed) or 0 end
function M.countdown()
    local m = M.remaining()
    return string.format("%dD %dH %dM", m // 1440, (m % 1440) // 60, m % 60)
end

function M.save()
    if dirty and rec and not problem then return change(function() end, { quiet = true }) end
    return true
end

-- watching: the contracts screen is open (the countdown is live then; otherwise the clock is read every 10 s)
function M.tick(dt, watching)
    if not rec or problem then return end
    clock = clock + dt
    if not api.natives() then gap = true; return end
    if clock >= look_at or (watching and look_at > clock + 1) then look_at = clock + (watching and 1 or 10); look() end
    if ((rec.elapsed >= R.period and rec.rotation > 0) or (watching and rec.rotation == 0)) and clock >= retry_at then
        if rotate() then retries = 0 else retries = math.min(retries + 1, 6) end
        retry_at = clock + 2 ^ retries -- refused writes are tried again after 2, 4, 8 ... 64 s
    end
    if clock >= save_at then save_at = clock + SAVE_SECONDS; M.save() end
end

-- The first rotation is made the first time the player looks at Kenton's contracts.
function M.opened()
    if rec and not problem and rec.rotation == 0 then return rotate() end
    return problem == nil
end

-- ---- for the screen ------------------------------------------------------------------------------------------------------------------------------------------
function M.list(tab)
    local out = {}
    for _, c in ipairs(rec and rec.items or {}) do
        if (tab == 1 and c.st == "offer") or (tab == 2 and unfinished(c)) then out[#out + 1] = quote(c) end
    end
    return out
end
function M.get(id) return rec and quote(find(rec, id)) or nil end
function M.all_done() return rec ~= nil and rec.rotation > 0 and #M.list(1) == 0 and #M.list(2) == 0 end

-- The player's fish that count for a contract, cheapest first so heavy fish are not used up needlessly. A fish of unknown weight never meets a weight requirement.
function M.fitting(c)
    local out = {}
    for _, row in ipairs(api.rows()) do
        if row.name == c.sp then
            for _, e in ipairs(row.fish) do if c.min == false or (e.lb and e.lb >= c.min) then out[#out + 1] = e end end
        end
    end
    table.sort(out, function(a, b)
        if a.price ~= b.price then return a.price < b.price end
        if (a.lb or 0) ~= (b.lb or 0) then return (a.lb or 0) < (b.lb or 0) end
        if a.key ~= b.key then return a.key < b.key end
        return (a.idx or 0) < (b.idx or 0)
    end)
    return out
end

-- ---- actions -------------------------------------------------------------------------------------------------------------------------------------------------
function M.accept(id)
    if M.problem() or M.waiting() then return false, M.problem() or M.waiting() end
    local c = find(rec, id)
    if not c or c.st ~= "offer" then return false, "ЭТОТ КОНТРАКТ БОЛЕЕ НЕДОСТУПЕН" end
    local open, paying = 0, in_payment()
    for _, x in ipairs(rec.items) do if unfinished(x) or paying[x.id] then open = open + 1 end end
    if open >= MAX_OPEN then return false, "СНАЧАЛА ЗАВЕРШИТЕ ДРУГОЙ КОНТРАКТ" end
    c = quote(c)
    if not change(function(r)
        local selected = find(r, id)
        selected.list, selected.pv, selected.st = c.list, c.pv, "active"
    end) then return false, "НЕ СОХРАНЕНО: НЕ ПРИНЯТО" end
    say(string.format("accepted | %s | %s x%d%s | listed $%d", c.id, c.sp, c.need, c.min and " min " .. c.min .. " lb" or "", c.list))
    return true, nil
end

-- What a delivery would hand over now: { id, n, value, entries, rows } or nil + reason.
function M.plan(id)
    if M.problem() or M.waiting() then return nil, M.problem() or M.waiting() end
    local c = find(rec, id)
    if not c or c.st ~= "active" then return nil, "ЭТОТ КОНТРАКТ НЕ АКТИВЕН" end
    local fit = M.fitting(c)
    if #fit == 0 then return nil, "У ВАС НЕТ РЫБЫ ДЛЯ ЭТОГО КОНТРАКТА" end
    local p = { id = id, n = math.min(#fit, c.need - c.got), value = 0, entries = {}, rows = api.rows() }
    for i = 1, p.n do p.entries[i] = fit[i]; p.value = p.value + fit[i].price end
    return p, nil
end

-- Hands over exactly what the player confirmed. Returns true (and "owed" when that finished the contract) or false + reason.
function M.deliver(p)
    local now, why = M.plan(p.id)
    if not now then return false, why end
    if now.rows ~= p.rows or now.n ~= p.n or now.value ~= p.value then return false, "ИНВЕНТАРЬ ИЗМЕНЁН: НИЧЕГО НЕ ДОСТАВЛЕНО" end
    local fish_plan, why_plan = api.plan(p.entries)
    if not fish_plan then return false, tostring(why_plan) .. ": NOTHING DELIVERED" end
    local n = copy(rec)
    local c = find(n, p.id)
    c.got = c.got + p.n; c.value = c.value + p.value
    if c.got >= c.need then c.st = "owed" end
    if not api.apply(fish_plan, function(s) s.con = n end) then return false, "НЕ СОХРАНЕНО: НИЧЕГО НЕ ДОСТАВЛЕНО" end -- the fish and the contract change together
    rec = n; synced = Save.state().con; dirty = false; M.revision = M.revision + 1
    say(string.format("delivered | %s | %d fish | sale value $%d", p.id, p.n, p.value))
    return true, c.st
end

-- A contract with a minimum weight can become impossible: the weights are off, or a reading was wrong. What the player can turn it into: the same contract without the
-- weight. The reward follows the usual rule for that contract (without the 15 % for the weight); delivered fish and their value stay. Returns the new terms, or nil.
function M.without_weight(id)
    local c = rec and not problem and find(rec, id)
    if not c or c.st ~= "active" or not c.min then return nil end
    local bonus = math.max(0, c.bonus - R.weight_bonus)
    local t = { id = id, min = c.min, bonus = bonus, list = listed(c.sp, c.need, false, bonus, c.pv), got = c.got }
    t.reward = M.reward({ list = t.list, value = c.value })
    return t
end
function M.drop_weight(t)
    if M.problem() or M.waiting() then return false, M.problem() or M.waiting() end
    local now = M.without_weight(t.id)
    if not now or now.min ~= t.min or now.list ~= t.list or now.got ~= t.got then return false, "ЭТОТ КОНТРАКТ ИЗМЕНИЛСЯ: ПРОВЕРЬТЕ СНОВА" end
    if not change(function(r) local c = find(r, t.id); c.min = false; c.bonus = now.bonus; c.list = now.list end) then return false, "НЕ СОХРАНЕНО: НИЧЕГО НЕ ИЗМЕНИЛОСЬ" end
    say(string.format("minimum weight removed | %s | was %s lb | now listed $%d", t.id, tostring(t.min), now.list))
    return true
end
-- Does the player hold fish of the contract's species, whatever they weigh?
function M.has_species(c)
    for _, row in ipairs(api.rows()) do if row.name == c.sp and #row.fish > 0 then return true end end
    return false
end

-- Pays a finished contract. Returns the payment's state and text.
function M.collect(id)
    if M.problem() then return "failed", M.problem() end
    local c = find(rec, id)
    if not c or c.st ~= "owed" then return "failed", "НЕЧЕГО СОБИРАТЬ" end
    if M.waiting() then return "failed", M.waiting() end
    return Money.run("contract", api.bucket, (M.reward(c)), { contract = id })
end

return M
