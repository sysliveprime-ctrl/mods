-- Copyright (c) 2026 LikesMod. All rights reserved. Part of Fishing Reimagined, licensed only under the LikesMod Licence in LICENSE.txt: no redistribution, modification, rebranding, commercial use or reuse of this code without written permission from LikesMod.
-- Every payment at Kenton's: fish sales, contract rewards and upgrades. v1.1.0 "The Merchant Update".
-- One record in the story save for all of them (pay, see fish_save.luau), so there is never more than one open payment:
--   1. The record is saved. The fish of a sale leave the inventory in the same write.
--   2. The money moves once. The balance is read back.
--   3. The result is saved. If that fails, it is saved later. Money is never moved again, or back, to "make sure".
--
-- What settles a payment by itself: the balance being exactly right in the session that made it, with the same character in the same loaded save, or the game saying no.
-- Time never does, and neither does a balance read with another character or one whose model cannot be read.
--
-- A game save can be taken between the money and the result, or hold the result with the money from just before. VISE does not say when a save is taken, so the mod keeps the
-- results of the last minute in the save (done). When a save is loaded that still has some, or an open payment:
--   the last result's balance is there, read with the character who was paid or who paid: the results stand
--   anything else: nothing is undone and nothing is given. No money moves until the player has answered (settle_payment in the settings file). The question has a code and is
--   saved with all it was asked about: the payments in question, the character and the balance. If any of that has changed, also after a restart, it is another question with
--   another code and an old answer means nothing. A payment that was asked about once is never settled by a balance any more, only by the answer.
--
-- Each kind of payment has an owner that knows its rules: { valid(t), result(t, s), journal(n, t, x), paid(n, t), unpaid(n, t), undo(n, t), applied(), settled(t, paid, live), waiting(t, s) }.
-- valid: may this payment be open now? result: can the state s be what this finished payment left?
-- journal / paid / unpaid / undo only change the new state n; undo returns false + a text when it is not possible. applied: the state in use has changed.
--
-- Revision 5 Part B: money owed to the player (a sale or a reward) goes into the wallet up to its live limit and the rest into genuine BuckMe (VISE 0.9.1), by itself.
--   Cash only when it fits: exactly the payment above, unchanged.
--   Otherwise BuckMe first: one record for the BuckMe part (bucket BUCKME, total, cash), paid and settled like any payment. If the game refuses it, nothing was paid and
--   the fish come back. BuckMe books a moment late; the balance decides, time never does. If BuckMe books less than asked, that is what the record pays.
--   What is still owed then becomes the open "rest" record in the same write that settles the BuckMe part, so it can never be lost. It is paid wallet first, with the
--   wallet's room read again just before; whatever does not fit goes to BuckMe. asked = false: no money was asked for it yet, so it is paid without a question.
--   Once part of a payment has gone through, the fish stay sold (the reward stays given): a part whose money did not arrive is owed again, never given back as fish.
--   The owners see a split payment as one payment of the whole amount (view), so their rules do not change.
--   Revision 5, review R5-01: the parts of one payment are reconciled together, never one by one. Every part keeps its own verdict (ok) until all are known; only then is
--   what is owed worked out, once: the whole amount less every confirmed part, from the newest record (rest n, the parts it counts in ids). Nothing arrived at all: the
--   fish come back, the reward is owed again. Review R5-02: a BuckMe part found open after a load can be answered with the amount it booked ("Q... PAID 500").
--   BANK (an upgrade's direct debit) and BUCKME are the same account read two ways: one does not follow the other within the minute in which results are checked.
--   Second review: R5-03 a payment whose debt is known while another payment is open waits, its parts' verdicts kept in the save, and is worked out once the open one is
--   settled; new payments wait meanwhile. R5-04 a rest lists only the parts still in the list of results (ids): one that left it is final, so the list never outgrows it, and no
--   part is asked for while that list is full. R5-05 a rest must agree with the other records of its payment before anything is paid. R4-01 a question is only about the
--   payment the save itself points to.
local M = {}

local Wallet, Save, say, who = nil, nil, function(_s) end, nil
local owners = {}
local answer = nil          -- the player's answer from the settings file: { code, paid }
local entry = nil           -- the payment made in this session that is not settled: { t, since, wait_until, next, stuck, late, refused, outcome, told }
local verdict = {}          -- id -> true / false: what this session knows about a payment, until another save is loaded
local made = {}             -- id -> clock: results of this session; after that time no save can lack their money any more
local gen = nil             -- the generation all of this belongs to
local blocked = nil         -- why no payment is possible at all in this story
local found = false         -- the loaded save has payments that are not checked yet
local note = nil            -- what the screens say about them
local clock, look_at, age_at = 0, 0, 0
local SETTLE_SECONDS = 30   -- how long an accepted payment that is not visible yet counts as normal
local SEAL_SECONDS = 60     -- how long after a payment a save could still be taken that has the result but not the money
local PREFIX = { sale = "F", upgrade = "U", contract = "C" }

function M.configure(o)
    Wallet = o.wallet; Save = o.save; say = o.log or say; who = o.who
    entry, answer, verdict, made, gen, blocked, found, note = nil, nil, {}, {}, nil, nil, false, nil
    local code, word, amount = string.match(string.upper(tostring(o.settle or "")), "^%s*(%w+)%s+(%a+)%s*%$?(%d*)%s*$")
    if code and (word == "PAID" or word == "UNPAID") and (amount == "" or (word == "PAID" and #amount <= 9)) then
        answer = { code = code, paid = word == "PAID", amount = amount ~= "" and tonumber(amount) or nil } -- amount: what a BuckMe deposit booked, when it was only part
    end
    for _, f in ipairs({ "balance", "add", "ready" }) do if type(Wallet) ~= "table" or type(Wallet[f]) ~= "function" then return false end end
    for _, f in ipairs({ "state", "hold", "generation", "new_id", "commit", "code", "trouble" }) do if type(Save) ~= "table" or type(Save[f]) ~= "function" then return false end end
    return type(who) == "function"
end
function M.owner(what, o) owners[what] = o end

local function person()
    local ok, v = pcall(who)
    return ok and type(v) == "number" and v > 0 and v or nil
end
local function state() return Save and Save.state() or nil end

-- ---- what the rest of the mod asks ------------------------------------------------------------------------------------------------------------------------------
-- Is a payment of this session still being checked, so that Kenton's shop waits a moment?
local function rest_open() local s = Save and Save.state() or nil; return s ~= nil and type(s.pay) == "table" and s.pay.what == "rest" and s.pay.asked == false end
-- Parts whose payment is known but waits for the open payment to be settled first (R5-03): their verdicts are kept in the list of results (ok).
local function waiting() local s = Save and Save.state() or nil; if not s or s.pay ~= nil then return false end for _, t in ipairs(s.done or {}) do if t.ok ~= nil then return true end end return false end
local owe = nil             -- why the rest of a split payment cannot be paid right now
function M.paying() return (entry ~= nil and not (entry.stuck or entry.late)) or (entry == nil and not found and blocked == nil and owe == nil and (rest_open() or waiting())) end
function M.stuck() return blocked ~= nil or (entry ~= nil and (entry.stuck or entry.late) == true) or (found and note ~= nil) end
function M.open() return entry ~= nil or found or blocked ~= nil end
-- The last payment of a kind that is not a minute old, and whether the character played now made it.
function M.recent(what)
    local s, out = state(), nil
    for _, t in ipairs(s and type(s.done) == "table" and s.done or {}) do if type(t) == "table" and t.what == what then out = t end end
    return out, out ~= nil and out.who == person()
end
-- One line for the screens while payments have to wait, or nil.
function M.text()
    if blocked then return blocked end
    if entry then return (entry.stuck or entry.late) and "ПЛАТЁЖ " .. entry.t.id .. " IS UNCERTAIN: SAVE, THEN LOAD THAT SAVE" or "ПРОВЕРЯЮ ВАШ ПЛАТЁЖ " .. entry.t.id end
    if found then return Save.hold() or note or "ПРОВЕРЯЮ ПОСЛЕДНИЙ ПЛАТЁЖ" end
    if rest_open() then return owe or "ОПЛАЧИВАЮ ОСТАТОК ПОСЛЕДНЕГО ПЛАТЕЖА" end -- the one open record: nothing else may be noted beside it
    if waiting() then return "ОПЛАЧИВАЮ ОСТАТОК ПОСЛЕДНЕГО ПЛАТЕЖА" end
    return nil
end
-- Why no money may move and nothing may be handed over right now, or nil.
function M.hold()
    local text = M.text()
    if text then return text end
    local s = state()
    if s and s.done and #s.done >= Save.MAX_DONE then return "СЛИШКОМ МНОГО ПЛАТЕЖЕЙ ЗА МИНУТУ: ПОДОЖДИТЕ" end
    return Save.hold()
end

-- Where a price is paid from: the wallet if it covers the price, otherwise the bank, never both. nil + reason when neither does.
function M.source(price)
    if not Wallet then return nil, nil, "PAYMENT UNAVAILABLE" end
    local wallet = Wallet.balance("WALLET")
    if not wallet then return nil, nil, "YOUR BALANCE CANNOT BE READ" end
    if wallet >= price then return "WALLET", wallet, nil end
    local bank, kind = Wallet.balance("BANK")
    if not bank and not kind then return nil, nil, "YOUR BALANCE CANNOT BE READ" end
    if bank and bank >= price then return "BANK", bank, nil end
    return nil, nil, "НЕДОСТАТОЧНО ДЕНЕГ"
end

-- ---- settling ---------------------------------------------------------------------------------------------------------------------------------------------------
local function push(list, item, max)
    local out = {}
    for _, x in ipairs(list or {}) do out[#out + 1] = x end
    out[#out + 1] = item
    while max and #out > max do table.remove(out, 1) end
    return out
end
-- paid, code: what the player answered, and to which question. Kept in the save, so it is on record that the question is used up.
local function file(n, t, paid, code)
    n.past = push(n.past, { id = t.id, what = t.what, bucket = t.bucket, before = t.before, delta = t.delta, unpaid = paid == false or nil, code = code, of = t.of, n = t.n, total = t.total }, Save.MAX_PAST)
end
local function copy(t) local out = {}; for k, v in pairs(t) do out[k] = v end return out end

-- ---- split payments (Revision 5 Part B) -------------------------------------------------------------------------------------------------------------------------
local function is_split(t) return t.what == "rest" or t.total ~= nil end
local function parent_of(t) return t.what == "rest" and t.of or t.id end
-- What the owner of a split payment sees: one payment of the whole amount.
local function view(t)
    if t.total == nil or t.what == "rest" then return t end
    local v = copy(t); v.delta = t.total; v.bucket = "WALLET"
    return v
end
-- A new rest record: owed dollars of payment src (its first part or a rest of it), nothing asked for yet. n: one more than the newest record before it;
-- ids: the parts whose money got counts.
local function make_rest(src, owed, got, n, ids, total)
    return { id = Save.new_id("R"), what = "rest", bucket = "WALLET", before = 0, delta = owed, who = src.who, of = parent_of(src), of_what = src.of_what or src.what,
             owed = owed, got = { cash = got.cash, buckme = got.buckme }, total = total, asked = false, desc = src.desc, contract = src.contract, n = n, ids = ids }
end
local REST = {
    valid = function(t)
        if type(t.got) ~= "table" or type(t.owed) ~= "number" or type(t.ids) ~= "table" or type(t.n) ~= "number" then return false end
        return t.got.cash + t.got.buckme + t.owed == t.total and t.delta > 0 and t.delta <= t.owed and owners[t.of_what] ~= nil
    end,
}
REST.result = REST.valid
owners.rest = REST
local function o_valid(t) local o = owners[t.what]; return o ~= nil and o.valid(view(t)) == true end
local function o_result(t, s) local o = owners[t.what]; return o ~= nil and o.result(view(t), s) == true end

-- One settlement in one save write: what was decided about which part, and what came of each payment they belong to.
local function new_ctx() return { settled = {}, rec = {}, was_open = {}, parents = {}, outcomes = {}, order = {} } end
local last = {}             -- parent id -> what came of it: { kind = "done" | "owed" | "back" | "pending", cash, buckme, total, src, told }

-- One payment decided in the new state n: went = its money moved. A part of a split payment is only noted here (resolve decides for the whole payment).
local function settle_one(n, t, went, ctx)
    local owner = owners[t.what]
    if not owner then return false end
    local open = type(n.pay) == "table" and n.pay.id == t.id
    if is_split(t) then
        local X = parent_of(t)
        if open then n.pay = nil; ctx.was_open[t.id] = true end
        if open and went and t.id == X then -- the first part, open until now: the sale or reward is given, as for any payment
            local good = owners[t.what].paid(n, view(t))
            if good == false then return false end
        end
        ctx.settled[t.id] = went; ctx.rec[t.id] = t
        if not ctx.parents[X] then ctx.parents[X] = true; ctx.order[#ctx.order + 1] = X end
        return true
    end
    if open then
        n.pay = nil
        if went then return owner.paid(n, t) end
        return owner.unpaid(n, t)
    elseif not went then return owner.undo(n, t) end
    return true
end

-- Every part of payment X the new state n knows, with its verdict: true (its money moved), false (it did not), nil (not known yet).
local function parts_of(n, X, ctx)
    local list, seen = {}, {}
    local function add(r, where)
        if type(r) ~= "table" or seen[r.id] or not (r.id == X or (r.what == "rest" and r.of == X)) then return end
        seen[r.id] = true
        local st
        if ctx.settled[r.id] ~= nil then st = ctx.settled[r.id]
        elseif where == "past" then st = not r.unpaid
        elseif where == "done" then if r.ok ~= nil then st = r.ok elseif made[r.id] or verdict[r.id] == true then st = true end
        elseif r.what == "rest" and r.asked == false then st = "none" end -- no money was asked for it: not a part
        list[#list + 1] = { r = r, where = where, st = st }
    end
    for id, r in pairs(ctx.rec) do if r.id == X or r.of == X then add(r, "settled") end end
    for _, r in ipairs(n.done or {}) do add(r, "done") end
    if type(n.pay) == "table" then add(n.pay, "pay") end
    for _, r in ipairs(n.past or {}) do add(r, "past") end
    return list
end

-- What came of payment X, worked out once from all its parts (R5-01). Changes n: the open rest, or the sale / reward given back. Returns ok, text.
local function resolve(n, X, ctx)
    local list = parts_of(n, X, ctx)
    local P, anchor, unasked = nil, nil, nil
    for _, e in ipairs(list) do
        if e.st == nil then ctx.outcomes[X] = { kind = "pending" }; return true end -- a part is not known yet: nothing is worked out, nothing is owed or given back
        if e.r.id == X then P = e end
        if e.st == "none" then unasked = e end
        if e.r.what == "rest" and (anchor == nil or (e.r.n or 0) > (anchor.r.n or 0)) then anchor = e end
    end
    local cash, buckme, ids = 0, 0, {}
    local function add(r, sign) if r.bucket == "BUCKME" then buckme = buckme + sign * r.delta else cash = cash + sign * r.delta end end
    local total
    if anchor then
        local a = anchor.r
        if type(a.got) ~= "table" or type(a.ids) ~= "table" then return false, "THE RECORDS OF A SPLIT PAYMENT ARE INCOMPLETE" end
        cash, buckme, total = a.got.cash, a.got.buckme, a.total
        local by = {}
        for _, e in ipairs(list) do by[e.r.id] = e end
        for _, id in ipairs(a.ids) do
            local e = by[id]
            if e and e.st == false then add(e.r, -1) else ids[#ids + 1] = id end -- a counted part whose money did not arrive after all; one no longer listed was confirmed
        end
        if anchor.st == true then add(a, 1); ids[#ids + 1] = a.id end -- the newest rest itself, asked for and arrived
    else
        if not P then return false, "THE RECORDS OF A SPLIT PAYMENT ARE INCOMPLETE" end
        total = P.r.total
        if P.st == true then add(P.r, 1); ids[1] = P.r.id end
    end
    if cash < 0 or buckme < 0 then return false, "THE RECORDS OF A SPLIT PAYMENT DO NOT ADD UP" end
    local got = cash + buckme
    local owed = total - got
    if owed < 0 then return false, "MORE THAN THIS PAYMENT ARRIVED: CHECK YOUR ANSWER" end
    if unasked then if n.pay and n.pay.id == unasked.r.id then n.pay = nil end end -- worked out again below, from what is known now
    local src = (P and P.where ~= "past" and P.r) or (anchor and anchor.where ~= "past" and anchor.r) or nil -- a whole record (the list of settled ones keeps only a summary)
    if not src or not total then return false, "THE RECORDS OF A SPLIT PAYMENT ARE INCOMPLETE" end
    if got == 0 then -- nothing of it arrived: as for any payment that did not go through
        if not P or not owners[P.r.what] then return false, "THE RECORDS OF A SPLIT PAYMENT ARE INCOMPLETE" end
        local given = not ctx.was_open[X] or ctx.settled[X] == true
        local good, text
        if given then good, text = owners[P.r.what].undo(n, view(P.r)) else good, text = owners[P.r.what].unpaid(n, view(P.r)) end
        if good == false then return false, text end
        ctx.outcomes[X] = { kind = "back", total = total, src = src, cash = 0, buckme = 0 }
        return true
    end
    if owed > 0 then
        if n.pay ~= nil then ctx.outcomes[X] = { kind = "pending", waits = true }; return true end -- another payment is open: this one waits for it (R5-03), nothing is lost
        local listed, keep_ids = {}, {}
        for _, r in ipairs(n.done or {}) do listed[r.id] = true end
        for _, id in ipairs(ids) do if listed[id] then keep_ids[#keep_ids + 1] = id end end -- a part no longer in the list of results is final (R5-04)
        n.pay = make_rest(src, owed, { cash = cash, buckme = buckme }, ((anchor and anchor.r.n) or 0) + 1, keep_ids, total)
        ctx.outcomes[X] = { kind = "owed", total = total, src = src, cash = cash, buckme = buckme }
        return true
    end
    ctx.outcomes[X] = { kind = "done", total = total, src = src, cash = cash, buckme = buckme }
    return true
end
local function resolve_all(n, ctx)
    for _, X in ipairs(ctx.order) do
        local good, text = resolve(n, X, ctx)
        if not good then return false, text end
    end
    return true
end
local function keep(ctx) for X, o in pairs(ctx.outcomes) do last[X] = o end end
-- R5-05: does the rest r agree with the other records of its payment in the state s? Each one can be valid on its own and still not fit the others.
--   ids: different parts of this payment, not itself; every older part still in the list of results is counted; what the counted parts that are on record moved fits in got;
--   the whole amount is the one every record of the payment carries; the first part, if it is whole, is of the same kind and character.
local function agrees(s, r)
    if type(r) ~= "table" or r.what ~= "rest" then return true end
    if type(r.ids) ~= "table" or type(r.got) ~= "table" then return false end
    local X, ids = r.of, {}
    for _, id in ipairs(r.ids) do if ids[id] or id == r.id then return false end ids[id] = true end
    local sum = { WALLET = 0, BUCKME = 0 }
    local function each(list, whole_rec)
        for _, x in ipairs(list or {}) do
            if type(x) == "table" and ids[x.id] and not (x.id == X or (x.what == "rest" and x.of == X)) then return false end -- a counted part of another payment
            if type(x) == "table" and x.id ~= r.id and (x.id == X or (x.what == "rest" and x.of == X)) then
                if x.total ~= nil and x.total ~= r.total then return false end
                if x.what == "rest" and x.n == r.n then return false end
                if whole_rec and x.id == X and (x.what ~= r.of_what or x.who ~= r.who or x.contract ~= r.contract) then return false end
                if whole_rec and list == s.done and (x.id == X or (x.n or 0) < r.n) and not ids[x.id] then return false end -- an older part in the list of results that is not counted
                if ids[x.id] then sum[x.bucket == "BUCKME" and "BUCKME" or "WALLET"] = sum[x.bucket == "BUCKME" and "BUCKME" or "WALLET"] + x.delta end
            end
        end
        return true
    end
    if not (each(s.done, true) and each(s.pay and { s.pay } or nil, true) and each(s.past, false)) then return false end
    return sum.WALLET <= r.got.cash and sum.BUCKME <= r.got.buckme
end
-- BANK and BUCKME are one account: a result on one of them within the minute says nothing the other could be checked against.
local function conflicting(bucket)
    local other = (bucket == "BUCKME" and "BANK") or (bucket == "BANK" and "BUCKME") or nil
    local s = state()
    if not other or not s then return false end
    for _, t in ipairs(s.done or {}) do if t.bucket == other then return true end end
    return false
end
local function without(list, ids)
    local out = {}
    for _, x in ipairs(list or {}) do if not ids[x.id] then out[#out + 1] = x end end
    return #out > 0 and out or nil
end
local function applied(what) local o = owners[what]; if o and o.applied then o.applied() end end
-- The owner hears of a payment once it is complete, with the amounts that were confirmed (receipt: cash, buckme). A split payment: once, when all of it is known.
local function tell(t, paid, live)
    if is_split(t) then
        local X = parent_of(t)
        local o = last[X]
        if not o or o.told or (o.kind ~= "done" and o.kind ~= "back") then return end
        o.told = true; last[X] = nil -- told once; nothing more is kept of it (R5-07)
        local src = o.src
        local owner = owners[src.of_what or src.what]
        if not (owner and owner.settled) then return end
        local v = { id = X, what = src.of_what or src.what, bucket = "WALLET", delta = o.total, desc = src.desc, contract = src.contract, who = src.who, sold = src.sold or {} }
        if o.kind == "done" then v.receipt = { cash = o.cash, buckme = o.buckme } end
        pcall(owner.settled, v, o.kind == "done", live)
        return
    end
    local o = owners[t.what]
    if not (o and o.settled) then return end
    local v = t
    if paid and t.delta > 0 then v = copy(t); v.receipt = { cash = t.bucket == "WALLET" and t.delta or 0, buckme = t.bucket == "BUCKME" and t.delta or 0 } end
    pcall(o.settled, v, paid, live)
end

-- Saves what came of this session's payment. false: not yet, it is tried again; the money is left alone.
local function finish(e, paid)
    local t = e.t
    verdict[t.id] = paid; e.outcome = paid
    local ctx
    local saved = Save.commit(function(n)
        if type(n.pay) ~= "table" or n.pay.id ~= t.id then return false end
        ctx = new_ctx()
        local good = settle_one(n, t, paid, ctx)
        if good == false then return false end
        if paid then n.done = push(n.done, t) end
        if not resolve_all(n, ctx) then return false end
    end, { after_money = true })
    if not saved then e.next = clock + 1; return false end
    keep(ctx)
    if paid then made[t.id] = clock + SEAL_SECONDS end
    if entry == e then entry = nil end
    applied(t.what)
    if t.of_what then applied(t.of_what) end
    say(string.format("PAYMENT SETTLED | %s | %s | %s", t.what, t.id, paid and "it went through" or "it did not go through"))
    return true
end

local function stick(e, why)
    if e.stuck then return end
    e.stuck = true
    say(string.format("PAYMENT UNCERTAIN | %s | %s | before=%d change=%d | %s | kept; no other payment is made", e.t.what, e.t.id, e.t.before, e.t.delta, why))
end

-- The money of the noted payment e.t moves once and is read back. kind: what the balance was before ("item" | "empty"). Returns like M.run.
local function move(e, world, p, kind)
    local t = e.t
    local before = t.before
    local returned, why_add, refused = Wallet.add(t.bucket, t.delta) -- the only call that moves money
    if t.bucket == "BUCKME" then -- BuckMe answers the amount it booked
        local got = returned
        returned, refused = got and before + got or nil, nil
        if got and got > 0 and got < t.delta then -- BuckMe booked part of it: that part is what this record pays, the rest stays owed (resolve)
            local asked = t.delta
            local noted = Save.commit(function(n) if type(n.pay) ~= "table" or n.pay.id ~= t.id then return false end local q = copy(n.pay); q.delta = got; n.pay = q end, { after_money = true })
            if noted then t = state().pay; e.t = t; say(string.format("PAY | %s | BuckMe booked %d of %d; the rest stays owed", t.id, got, asked))
            else stick(e, "BuckMe booked " .. got .. " of " .. asked .. " and that could not be noted") end
        end
    end
    local want = t.before + t.delta
    local now = Wallet.balance(t.bucket)
    say(string.format("PAY | %s | %s | %s | before=%d (%s) change=%d | returned=%s%s readback=%s expected=%d", t.what, t.id, t.bucket, before, tostring(kind), t.delta, tostring(returned),
        why_add and " (" .. why_add .. ")" or "", tostring(now), want))
    if Save.generation() ~= world then return "failed", "СОХРАНЕНИЕ ЗАГРУЖЕНО: НИЧЕГО НЕ ИЗМЕНИЛОСЬ" end -- the save that is loading brings its own money and records
    -- A definite no: the game said so and there was an item to change, which it changes at once or not at all. (An empty wallet is paid through a transaction of the
    -- game's that may still arrive; a call that raised tells nothing; a BuckMe deposit is never a definite no.)
    e.refused = t.bucket ~= "BUCKME" and kind == "item" and (refused == true or returned == before)
    if person() == p then
        if returned == want and now == want and not e.stuck then
            if finish(e, true) then
                if t.what ~= "rest" and t.total ~= nil and t.total - t.delta > 0 then return "pending", "ПЛАТЁЖ В ОЖИДАНИИ: ПРОВЕРЯЮ БАЛАНС", t end -- the rest follows
                local v = view(t)
                if t.delta > 0 then v = copy(v); v.receipt = { cash = t.bucket == "WALLET" and t.delta or 0, buckme = t.bucket == "BUCKME" and t.delta or 0 } end
                return "done", nil, v
            end
            return "pending", "ПЛАТЁЖ ЕЩЁ НЕ СОХРАНЁН: ПОПЫТАЙСЯ СНОВА", t
        end
        if e.refused and now == before then
            if finish(e, false) then return "failed", "ОПЛАТА НЕ ПРОШЛА: НИЧЕГО НЕ ИЗМЕНИЛОСЬ", t end
            return "pending", "ОПЛАТА НЕ ПРОШЛА: ПРОВЕРЯЮ", t
        end
        if now ~= nil and now ~= before and now ~= want then stick(e, "the balance is " .. now) end
    end
    return "pending", "ПЛАТЁЖ В ОЖИДАНИИ: ПРОВЕРЯЮ БАЛАНС", t
end

-- Notes the payment t and moves its money. Returns like M.run.
local function start(t, owner, x, p, kind)
    if o_valid(t) ~= true then return "failed", "НИЧЕГО НЕ ИЗМЕНИЛОСЬ: НЕВЕРНЫЙ ЗАПРОС" end
    local world = Save.generation()
    if world == nil or world ~= gen then return "failed", "YOUR SAVE IS STILL LOADING: TRY AGAIN SOON" end
    verdict[t.id] = false -- until the game is asked for the money
    if not Save.commit(function(n) n.pay = t; if owner.journal then return owner.journal(n, view(t), x) end end, { spare = true }) then return "failed", "НЕ СОХРАНЕНО: НИЧЕГО НЕ ИЗМЕНИЛОСЬ" end
    applied(t.what)
    local e = { t = t, since = clock, wait_until = clock + SETTLE_SECONDS, next = 0 }
    entry = e
    if Save.generation() ~= world or person() ~= p then -- the save or the character changed in this moment: the money is not asked for
        if finish(e, false) then return "failed", "НИЧЕГО НЕ ИЗМЕНИЛОСЬ: ПОПРОБУЙТЕ СНОВА" end
        return "pending", "НИЧЕГО НЕ ИЗМЕНИЛОСЬ: ПРОВЕРЯЮ СОХРАНЕНИЕ", t
    end
    verdict[t.id] = nil
    return move(e, world, p, kind)
end

-- Moves delta dollars (negative takes) on one bucket. data: what the record needs besides. x: handed to the owner's journal. expected_before: the balance the player was shown.
-- A sale or a reward into the wallet that does not fit is split (Revision 5 Part B): cash up to the wallet's room, the rest through BuckMe first.
-- Returns "done" | "pending" | "failed", text, and the payment.
function M.run(what, bucket, delta, data, expected_before, x)
    local owner = owners[what]
    local wait = M.hold()
    if wait then return "failed", wait end
    if not owner or what == "rest" then return "failed", "PAYMENT UNAVAILABLE" end
    local p = person()
    if not p then return "failed", "YOUR CHARACTER CANNOT BE READ: NOTHING CHANGED" end
    local ok, before, why, kind = Wallet.ready(bucket)
    if not ok then return "failed", "PAYMENT UNAVAILABLE: " .. tostring(why) end
    if expected_before ~= nil and before ~= expected_before then return "failed", "YOUR BALANCE CHANGED: CHECK AGAIN" end
    local want = before + delta
    if want < 0 then return "failed", "НЕДОСТАТОЧНО ДЕНЕГ" end
    if want > Wallet.MAX then return "failed", "YOUR " .. bucket .. " IS FULL" end
    if conflicting(bucket) then return "failed", "A BANK PAYMENT WAS JUST MADE: TRY AGAIN IN A MINUTE" end
    local split = nil
    if delta > 0 and bucket == "WALLET" and (what == "sale" or what == "contract") and type(Wallet.plan) == "function" then
        local cash, rest, why_p = Wallet.plan(before, delta)
        if not cash then
            say(string.format("PAY REFUSED | %s | WALLET | before=%d change=%d | %s", what, before, delta, tostring(why_p)))
            if rest == "full" then return "failed", "YOUR WALLET AND BUCKME ARE FULL" end
            if rest == "nobuckme" then return "failed", "YOUR WALLET IS FULL" end
            if rest == "down" then return "failed", "YOUR WALLET IS FULL AND BUCKME IS UNAVAILABLE" end
            return "failed", "YOUR WALLET LIMIT CANNOT BE READ: NOTHING CHANGED"
        end
        if rest > 0 then split = { cash = cash, rest = rest } end
    elseif delta > 0 then -- Revision 5: never more than the room the game reports now; money above a bucket's limit is cut when the story is saved and loaded (G15)
        if type(Wallet.fits) ~= "function" then return "failed", "PAYMENT UNAVAILABLE" end
        local fits, room, why_fit, why_lim = Wallet.fits(bucket, before, delta)
        if not fits then
            say(string.format("PAY REFUSED | %s | %s | before=%d change=%d | %s", what, bucket, before, delta,
                why_fit == "full" and ("room " .. tostring(room)) or ("limit unknown: " .. tostring(why_lim))))
            if why_fit == "full" then return "failed", "YOUR " .. bucket .. " IS FULL" end
            return "failed", "YOUR " .. bucket .. " LIMIT CANNOT BE READ: NOTHING CHANGED"
        end
    end
    if split then -- BuckMe first: if the game refuses it, nothing at all was paid
        if conflicting("BUCKME") then return "failed", "A BANK PAYMENT WAS JUST MADE: TRY AGAIN IN A MINUTE" end
        local okb, bb, why_b = Wallet.ready("BUCKME")
        if not okb then return "failed", "PAYMENT UNAVAILABLE: " .. tostring(why_b) end
        local t = { id = Save.new_id(PREFIX[what] or "X"), what = what, bucket = "BUCKME", before = bb, delta = split.rest, who = p, total = delta, cash = split.cash }
        for k, v in pairs(data or {}) do if t[k] == nil then t[k] = v end end
        say(string.format("PAY | %s | split %d: BuckMe %d first, then cash %d (wallet %d)", what, delta, split.rest, split.cash, before))
        return start(t, owner, x, p, "item")
    end
    local t = { id = Save.new_id(PREFIX[what] or "X"), what = what, bucket = bucket, before = before, delta = delta, who = p }
    for k, v in pairs(data or {}) do t[k] = v end
    return start(t, owner, x, p, kind)
end

-- The rest of a split payment: wallet first, its room read again now; what does not fit goes to BuckMe. No money was asked for it yet (asked = false).
local function issue(r)
    local p = person()
    if not p or p ~= r.who then owe = "THE LAST PAYMENT NEEDS YOUR OTHER CHARACTER"; return end
    if Save.hold() or Save.generation() ~= gen then return end
    local s = state()
    if s.done and #s.done >= Save.MAX_DONE then owe = "СЛИШКОМ МНОГО ПЛАТЕЖЕЙ ЗА МИНУТУ: ПОДОЖДИТЕ"; return end -- its result could not be noted: wait until one is a minute old (R5-04)
    local bucket, before, delta, kind = nil, nil, nil, nil
    local okw, wb, _, kw = Wallet.ready("WALLET")
    local room_w = okw and Wallet.room("WALLET", wb) or nil
    if room_w == nil then owe = "CHECKING YOUR WALLET: KENTON STILL OWES YOU $" .. r.owed; return end -- cash first: never to BuckMe only because the wallet's limit cannot be read now
    if room_w > 0 then bucket, before, delta, kind = "WALLET", wb, math.min(r.owed, room_w), kw end
    if not bucket and Wallet.buckme_supported() and not conflicting("BUCKME") then
        local okb, bb = Wallet.ready("BUCKME")
        local room = okb and Wallet.room("BUCKME") or nil
        if room and room > 0 then bucket, before, delta, kind = "BUCKME", bb, math.min(r.owed, room), "item" end
    end
    if not bucket then
        local text = string.format("KENTON STILL OWES YOU $%d: MAKE ROOM IN YOUR WALLET", r.owed)
        if owe ~= text then say("PAYMENT | " .. r.id .. " | " .. r.owed .. " still owed; neither the wallet nor BuckMe has room or can be read now") end
        owe = text
        return
    end
    owe = nil
    local world = Save.generation()
    if not Save.commit(function(n)
        if type(n.pay) ~= "table" or n.pay.id ~= r.id or n.pay.asked then return false end
        local q = copy(n.pay); q.bucket, q.before, q.delta, q.asked = bucket, before, delta, true; n.pay = q
    end, { spare = true }) then return end
    local e = { t = state().pay, since = clock, wait_until = clock + SETTLE_SECONDS, next = 0 }
    entry = e
    say(string.format("PAY | rest | %s of %s | %s %d of %d still owed", e.t.id, r.of, bucket, delta, r.owed))
    if Save.generation() ~= world or person() ~= p then return end -- noted as asked: its balance settles it, like any payment
    local st = move(e, world, p, kind)
    if st == "done" then tell(e.t, true, true) end
end

-- This session's payment, looked at again.
local function step(e)
    local t = e.t
    if e.outcome ~= nil then if finish(e, e.outcome) then tell(t, e.outcome, true) end return end
    if owners[t.what].waiting then pcall(owners[t.what].waiting, t, clock - e.since) end
    if e.stuck then return end
    if Save.generation() ~= gen or person() ~= t.who then return end -- another character's money says nothing about this payment, and neither does a character that cannot be read
    local bal, _, why = Wallet.balance(t.bucket)
    if not bal then
        if not e.told then e.told = true; say("PAYMENT CHECK | waiting for the balance (" .. tostring(why) .. ")") end
        return
    end
    local paid = nil
    if bal == t.before + t.delta then
        if e.refused then stick(e, "the game said no, but the balance is " .. bal); return end
        paid = true
    elseif bal ~= t.before then stick(e, "the balance is " .. bal); return
    elseif e.refused then paid = false
    else
        if clock >= e.wait_until and not e.late then
            e.late = true
            say("PAYMENT CHECK | " .. t.id .. " | not visible after " .. SETTLE_SECONDS .. " s; it may still come, so it stays open")
        end
        return
    end
    if finish(e, paid) then tell(t, paid, true) end
end

-- ---- what a loaded save brought -----------------------------------------------------------------------------------------------------------------------------------
-- list: the payments in question, oldest first, the open one last. The money of those before `from` is in this save.
-- paid: the money of list[from] is too; nothing is said about later ones. Otherwise neither its money nor that of any later one is.
-- code: the question this answers, if it was one.
local function settle_found(list, from, paid, code, amount)
    local why, ctx = nil, nil
    local saved = Save.commit(function(n)
        local ids = {}
        why, ctx = nil, new_ctx()
        if amount then list[from] = copy(list[from]); list[from].delta = amount end -- the part BuckMe booked, as the player read it (R5-02)
        for i = paid and from or #list, 1, -1 do
            local t = list[i]
            local went = paid or i < from
            local good, text = settle_one(n, t, went, ctx)
            if good == false then why = text or "THIS PAYMENT CANNOT BE TAKEN BACK"; return false end
            ids[t.id] = true
        end
        local good, text = resolve_all(n, ctx)
        if not good then why = text; return false end
        local kept = {}
        for i, t in ipairs(list) do
            if ids[t.id] then
                local went = paid or i < from
                if is_split(t) and ctx.outcomes[parent_of(t)].kind == "pending" then -- its verdict waits in the list of results until the whole payment is known
                    local r = copy(t); r.ok = went; kept[t.id] = r
                else file(n, t, went, i == from and code or nil) end
            end
        end
        local out = {}
        for _, x in ipairs(n.done or {}) do -- done parts of payments that are now known are settled with them
            local X = is_split(x) and parent_of(x) or nil
            local o = X and ctx.outcomes[X]
            if kept[x.id] then out[#out + 1] = kept[x.id]; kept[x.id] = nil
            elseif ids[x.id] then -- settled above
            elseif o and o.kind ~= "pending" and x.ok ~= nil then file(n, x, x.ok, nil)
            else out[#out + 1] = x end
        end
        for _, r in pairs(kept) do out[#out + 1] = r end -- a part that was the open payment
        n.done = #out > 0 and out or nil; n.case = nil
    end, { after_money = true })
    if not saved then return false, why end
    keep(ctx)
    for what in pairs(owners) do applied(what) end
    return true, nil, ctx
end

-- Payments whose parts all have their verdict, but that were not worked out yet (the last part was settled in an earlier session).
local function finish_parents()
    local s = state()
    local any = false
    for _, t in ipairs(s.done or {}) do if t.ok ~= nil then any = true end end
    if not any then return true end
    local ctx, idle
    local saved = Save.commit(function(n)
        ctx, idle = new_ctx(), false
        for _, t in ipairs(n.done or {}) do
            if t.ok ~= nil then
                local X = parent_of(t)
                if not ctx.parents[X] then ctx.parents[X] = true; ctx.order[#ctx.order + 1] = X end
            end
        end
        if not resolve_all(n, ctx) then return false end
        idle = true
        for _, o in pairs(ctx.outcomes) do if o.kind ~= "pending" then idle = false end end
        if idle then return false end -- nothing can be worked out yet: nothing is written
        local out = {}
        for _, x in ipairs(n.done or {}) do
            local o = x.ok ~= nil and ctx.outcomes[parent_of(x)]
            if o and o.kind ~= "pending" then file(n, x, x.ok, nil) else out[#out + 1] = x end
        end
        n.done = #out > 0 and out or nil
    end, { after_money = true })
    if not saved then return idle == true end
    keep(ctx)
    for what in pairs(owners) do applied(what) end
    for _, X in ipairs(ctx.order) do tell({ what = "rest", of = X }, nil, false) end
    return true
end

-- One purse at a time: payments of one purse follow on each other, those of different purses say nothing about each other.
local function check_found()
    if Save.hold() then return end
    local s = state()
    local me = person()
    if not me then note = "YOUR CHARACTER CANNOT BE READ"; return end
    local all, purses, order, case, asked = {}, {}, {}, s.case, nil
    for _, t in ipairs(s.done or {}) do if not made[t.id] and t.ok == nil then all[#all + 1] = t end end
    local open = s.pay and verdict[s.pay.id] == nil and not (s.pay.what == "rest" and s.pay.asked == false) and s.pay or nil
    if open then all[#all + 1] = open end
    for _, t in ipairs(all) do
        local mine = t.who == me or t.who == nil
        if mine then
            if not purses[t.bucket] then purses[t.bucket] = {}; order[#order + 1] = t.bucket end
            table.insert(purses[t.bucket], t)
        end
        if case and case.id == t.id then asked = mine and t.bucket or false end
    end
    if #all == 0 then
        if not finish_parents() then note = "ПРОВЕРЯЮ ПОСЛЕДНИЙ ПЛАТЁЖ"; return end
        found, note = false, nil; return
    end
    if asked == false then note = "THE LAST PAYMENT NEEDS YOUR OTHER CHARACTER"; return end -- the question is to them; it is not replaced by another one
    -- results whose money is there for certain: the last result in a purse, and with it everything before it. Never in a purse that a question is open about.
    local doubt, now = nil, nil
    for _, bucket in ipairs(order) do
        if asked == nil or asked == bucket then
            local list, bal = purses[bucket], (Wallet.balance(bucket))
            if not bal then note = "YOUR BALANCE CANNOT BE READ"; return end
            local last = list[#list] ~= open and #list or #list - 1
            local after = last > 0 and list[last].before + list[last].delta or nil
            local sure = after ~= nil and (bal == after or (list[last + 1] == open and open ~= nil and open.who == list[last].who and open.before == after and bal == after + open.delta))
            if sure and asked == nil then
                local good = {}
                for i = 1, last do good[i] = list[i] end
                if not settle_found(good, last, true) then return end
                say("PAYMENT CHECK | " .. last .. " payments from just before this save was made are in it")
                look_at = 0 -- the rest at the next look, with the new state
                return
            end
            if not doubt then doubt, now = list, bal end
        end
    end
    if not doubt then note = "THE LAST PAYMENT NEEDS YOUR OTHER CHARACTER"; return end
    -- A question for the player, about one payment at a time. The doubt starts with the first payment whose balance from before it is the balance now, otherwise with the first.
    local from, ids = 1, {}
    for i = #doubt, 1, -1 do if now == doubt[i].before then from = i end end
    if now ~= doubt[from].before then -- the balance is inside one deposit (BuckMe may book part of one): the question is about that one, the ones before it are probably in this save
        for i = #doubt, 1, -1 do
            local t = doubt[i]
            if t.delta > 0 and now > t.before and now < t.before + t.delta then from = i; break end
        end
    end
    for i, t in ipairs(doubt) do ids[i] = t.id end
    local seen = string.format("%s %d, %d: %s", doubt[1].bucket, now, me, table.concat(ids, " "))
    if not asked or case.seen ~= seen or case.id ~= doubt[from].id then -- new, or not what was asked about any more (also a question pointing at another payment of
        -- the same list than the save does: R4-01). The code also depends on the question before it, so no code ever comes back
        local code = Save.code("Q", seen .. "|" .. doubt[from].id .. "|" .. (asked and case.code or ""))
        if not Save.commit(function(n) n.case = { code = code, id = doubt[from].id, seen = seen } end, { quiet = true }) then return end
        if asked then say("PAYMENT UNCERTAIN | " .. case.code .. " | the balance or the payments are not those of this question any more: it is void, " .. code .. " takes its place") end
        case = state().case
    end
    note = "ПЛАТЁЖ " .. case.code .. " IS UNCERTAIN: SEE THE SETTINGS FILE"
    if not verdict[case.code] then
        verdict[case.code] = true
        for i, t in ipairs(doubt) do
            say(string.format("PAYMENT UNCERTAIN | %s | %s%s %s | %s: %d before, %d after it; now %d%s", case.code, t.what, t.desc and " " .. t.desc or "", t.id, t.bucket, t.before, t.before + t.delta, now,
                i < from and " | probably in this save" or ""))
        end
        say(string.format("PAYMENT UNCERTAIN | nothing was undone and nothing was given. Save the game. If the money of %s moved, write settle_payment = \"%s PAID\" into the settings file, if not \"%s UNPAID\"%s; then restart and load that save",
            doubt[from].id, case.code, case.code, from < #doubt and " (also takes back the later ones)" or ""))
        if doubt[from] == open and open.bucket == "BUCKME" then
            say(string.format("PAYMENT UNCERTAIN | %s is a BuckMe deposit of $%d. If BuckMe received only part of it, write \"%s PAID <dollars received>\", for example \"%s PAID %d\"",
                open.id, open.delta, case.code, case.code, math.max(1, math.floor(open.delta / 2))))
        end
        if answer and answer.code ~= case.code then say("PAYMENT | the answer " .. answer.code .. " in the settings file is for another question and does not count") end
    end
    if not (answer and answer.code == case.code) then return end
    local amount = answer.amount
    if amount then -- only for a BuckMe deposit that is the open payment, and only less than it asked
        local t = doubt[from]
        if not (t == open and t.bucket == "BUCKME" and from == #doubt and amount >= 1 and amount <= t.delta) then
            if not verdict["amount " .. case.code] then verdict["amount " .. case.code] = true; say("PAYMENT | the amount in the answer " .. case.code .. " does not fit this question: it does not count") end
            return
        end
        if amount == t.delta then amount = nil end
    end
    local ok, why, ctx = settle_found(doubt, from, answer.paid, case.code, amount)
    if not ok then if why then note = why end return end
    say("PAYMENT | " .. case.code .. " | settled by the player's answer: " .. (answer.paid and "PAID" or "UNPAID") .. (answer.amount and (" " .. answer.amount) or "") .. ". You can empty settle_payment in the settings file")
    local paid = answer.paid
    answer = nil -- one answer, one use
    for i, t in ipairs(doubt) do if not is_split(t) and (i == from or (i > from and not paid)) then tell(t, paid, false) end end
    for _, X in ipairs(ctx.order) do tell({ what = "rest", of = X }, nil, false) end -- a split payment: once, when all of it is known
    look_at = 0
end

-- Results of this session that are a minute old: every save from now on was begun after their money had moved.
local function age()
    local s = state()
    if not s or not s.done or blocked then return end
    local ids, any = {}, false
    for _, t in ipairs(s.done) do if made[t.id] and clock >= made[t.id] then ids[t.id] = true; any = true end end
    if any then Save.commit(function(n) for _, t in ipairs(n.done) do if ids[t.id] then file(n, t) end end n.done = without(n.done, ids) end, { after_money = true }) end
end

-- The state in use was replaced: another save, or the same one read again after an unclear write. The owners must know the new state already.
function M.attach()
    local s = state()
    local g = Save.generation()
    if g ~= gen then entry, verdict, made, last = nil, {}, {}, {} end
    gen, note, found, blocked, look_at, owe = g, nil, false, nil, 0, nil
    if not s then entry = nil; return end
    blocked = Save.trouble()
    if not blocked and s.pay and not owners[s.pay.what] then
        blocked = "УСТАНОВКА НЕЗАВЕРШЕНА: ПЛАТЕЖЕЙ НЕТ"
        say("PAYMENT | this save has an open payment (" .. s.pay.what .. ") whose module is missing: it is left untouched and no money moves")
    elseif not blocked and s.pay and o_valid(s.pay) ~= true then
        blocked = "ЗАПИСЬ ПЛАТЕЖА ПОВРЕЖДЕНА: ПЛАТЕЖЕЙ НЕТ"
        say("PAYMENT | the open payment of this save does not fit its records: it is left untouched and no money moves in this story")
    end
    if not blocked then
        for _, t in ipairs(s.pay and { s.pay } or {}) do if not agrees(s, t) then blocked = "ЗАПИСЬ ПЛАТЕЖА ПОВРЕЖДЕНА: ПЛАТЕЖЕЙ НЕТ" end end
        for _, t in ipairs(s.done or {}) do if not agrees(s, t) then blocked = "ЗАПИСЬ ПЛАТЕЖА ПОВРЕЖДЕНА: ПЛАТЕЖЕЙ НЕТ" end end
        if blocked then say("PAYMENT | the records of a split payment in this save do not agree with each other: all is left untouched and no money moves in this story") end
    end
    for _, t in ipairs(not blocked and s.done or {}) do
        local o = owners[t.what]
        if not o then
            blocked = "УСТАНОВКА НЕЗАВЕРШЕНА: ПЛАТЕЖЕЙ НЕТ"
            say("PAYMENT | this save has a recent payment (" .. t.what .. ") whose module is missing: it is left untouched and no money moves")
        elseif o_result(t, s) ~= true then
            blocked = "ЗАПИСЬ ПЛАТЕЖА ПОВРЕЖДЕНА: ПЛАТЕЖЕЙ НЕТ"
            say("PAYMENT | the recent payment " .. t.id .. " does not fit the other records of this save: all is left untouched and no money moves in this story")
        end
        if blocked then break end
    end
    if blocked then entry = nil; return end
    if s.pay then
        if not (entry and entry.t.id == s.pay.id) then
            entry = nil
            if verdict[s.pay.id] ~= nil then entry = { t = s.pay, since = clock, wait_until = clock, next = 0, outcome = verdict[s.pay.id] }
            elseif not (s.pay.what == "rest" and s.pay.asked == false) then found = true end -- no money was asked for an unasked rest: it is simply paid
        end
    elseif entry then -- its result was written after all
        local e = entry
        entry = nil
        for _, t in ipairs(s.done or {}) do if t.id == e.t.id then made[t.id] = made[t.id] or clock + SEAL_SECONDS end end
        if e.outcome ~= nil then tell(e.t, e.outcome, true) end
    end
    for _, t in ipairs(s.done or {}) do if not made[t.id] then if verdict[t.id] then made[t.id] = clock + SEAL_SECONDS else found = true end end end
end

function M.tick(dt)
    if not Save or not state() then return end
    clock = clock + dt
    if blocked then return end
    local e = entry
    if e then
        if clock >= e.next then e.next = clock + 0.25; step(e) end
    elseif found and clock >= look_at then look_at = clock + 1; check_found()
    elseif not found and rest_open() and clock >= look_at then look_at = clock + 1; issue(state().pay)
    elseif not found and waiting() and clock >= look_at then look_at = clock + 1; finish_parents() end
    if clock >= age_at then age_at = clock + 1; age() end
end

return M
