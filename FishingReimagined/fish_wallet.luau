-- Copyright (c) 2026 LikesMod. All rights reserved. Part of Fishing Reimagined, licensed only under the LikesMod Licence in LICENSE.txt: no redistribution, modification, rebranding, commercial use or reuse of this code without written permission from LikesMod.
-- fish_wallet.luau 1.4 | The player's cash for Fishing Reimagined (GTA VI build 1.0.2.1). Only verified VISE natives; no memory offsets.
--
-- Reads and books one of the player's money buckets through VISE::_ADD_CASH ("u32,i64->i64": bucket pathset, delta; the bucket's new balance, or -1).
-- Units are whole dollars; VISE clamps a balance to 0..999,999,999 (core/src/cash.cpp).
--
-- What VISE's source says (v0.5.2, core/src/cash.cpp and docs/luau-cookbook.md "Money"):
--   * A delta of 0 only reads. It answers -1 when the bucket has no CURRENCY_CASH item (a $0 wallet has none) or when the inventory is not there (a save is loading).
--   * A positive delta on the WALLET with no item makes the game's own credit transaction (the call that books a wage), so a $0 wallet CAN be paid in v0.5.2 and later.
--     That call returns the credited amount at once; the item can show up in the inventory a moment later, so the balance is verified by reading it back.
--   * BANK and STASH are only changed when their item exists. An empty BANK cannot be credited.
--
-- So -1 from a read is ambiguous. It means "$0" when the inventory is demonstrably there, which this module decides by reading the other buckets: if any other bucket reads
-- a number, the inventory is up and the missing item is an empty bucket. If every bucket reads -1 nothing is known and the balance is "unavailable".
--
-- 1.2 (v1.1.0): only the documented -1 counts as "no item". A call that raised, or an answer that is not a whole number from 0 to 999,999,999, means "unknown", never $0.
--
-- 1.3 (v1.1.0 Revision 5): INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_IN_PATHSET is the bucket's LIMIT, not its balance. Seen in the game (2026-12-20, VISE 0.5.2 and 0.9.1):
-- wallet 20,000 with balances of $0, $903 and $20,000; bank 15,000 / 500,000 / 2,000,000 as the story went on; stash 100,000. A wallet paid to $20,900 held $20,000 after
-- a save and a new start: the game cuts money above the limit, VISE does not stop it. So a credit is allowed only into the room the game reports at that moment (M.fits).
-- The limit is never a number in this file. It reads 0 while a save loads: that is "not ready", never "full". (An older log showed 25,000,000 / 100,000,000 / 75,000,000
-- from the same call; not seen since and not explained. The mod can only trust what the game says.)
--
-- 1.4 (v1.1.0 Revision 5 Part B): BUCKME, the player's genuine BuckMe account, through VISE 0.9.1's bank transaction (seen in the game 2026-12-21: one $1 deposit was booked
-- about a second after the call, with the game's own notification, sound, animation and history, and kept after saving and loading):
--   balance("BUCKME")  VISE::_GET_BANK_BALANCE(0), the whole bank (0 does not touch the display); -1 is "cannot be read"
--   room("BUCKME")     VISE::_BANK_ROOM, what the account can still take; -1 is "not available"
--   add("BUCKME", d)   VISE::_BANK_CREDIT(d): the amount the game booked (it can be less than asked), or nil. Never a definite no: -1 can also follow a fault.
-- Older VISE builds lack these natives: a call that raises, or -1, is "no BuckMe", and plan() pays cash only.
--
-- Buckets: WALLET = PATHSET_PLAYER_CURRENCY (on-hand cash, what is spent); BANK = PATHSET_PLAYER_CURRENCY_BANK; STASH = PATHSET_PLAYER_CURRENCY_STASH.

local M = {}
M.VERSION = "1.4"
M.BUCKETS = { WALLET = 0x96F2DE61, BANK = 0x545AA73A, STASH = 0xA1768710 }
M.CASH_ITEM = 0x7C407083
M.MAX = 999999999

local function ready()
    return vise ~= nil and vise.native ~= nil and type(vise.native.call) == "function"
        and type(vise.native.available) == "function" and vise.native.available() == true
end

local function num(v)
    if type(v) == "number" then return v end
    if type(v) == "string" then return tonumber(v) end
    return nil
end
-- "ok" a possible balance | "none" the documented -1 | "bad" anything else
local function judge(v)
    if v == -1 then return "none" end
    if v == nil or v ~= v or v % 1 ~= 0 or v < 0 or v > M.MAX then return "bad" end
    return "ok"
end

function M.supported()
    if not ready() then return false, "natives are not available" end
    if type(vise.native.resolve) == "function" and vise.native.resolve("VISE::_ADD_CASH") == nil then
        return false, "VISE::_ADD_CASH is not offered by this VISE build"
    end
    return true
end

-- Raw result of VISE::_ADD_CASH: ok (the call ran), value (number or nil), raw (what came back), err.
local function raw_add(bucket, delta)
    local pathset = M.BUCKETS[bucket]
    if not pathset then return false, nil, nil, "unknown bucket " .. tostring(bucket) end
    if not ready() then return false, nil, nil, "natives are not available" end
    local ok, r = pcall(vise.native.call, "VISE::_ADD_CASH", "u32,i64->i64", pathset, delta)
    if not ok then return false, nil, nil, tostring(r) end
    return true, num(r), r, nil
end

-- Balance of an existing cash item through VISE::_ADD_CASH with delta 0. Returns balance, or nil, why, and true when the bucket has no item (the native answered -1).
function M.read(bucket)
    local ok, v, raw, err = raw_add(bucket, 0)
    if not ok then return nil, "the native call failed: " .. tostring(err), false end
    local what = judge(v)
    if what == "none" then return nil, "no cash item in the " .. tostring(bucket) .. " bucket (the native answered -1)", true end
    if what == "bad" then return nil, "unexpected result " .. type(raw) .. " " .. tostring(raw), false end
    return v
end

-- ---- BuckMe (VISE 0.9.1) ----------------------------------------------------------------------------------------------------------------------------------------
M.BUCKME = "BUCKME"
local BANK_NATIVES = { "VISE::_BANK_CREDIT", "VISE::_BANK_ROOM", "VISE::_GET_BANK_BALANCE" }
-- Returns true | false, why, absent. absent: this VISE build does not have BuckMe at all (VISE 0.5.2; vise.native.resolve, which VISE 0.5.2 and 0.9.1 both offer, says so).
function M.buckme_supported()
    if not ready() then return false, "natives are not available" end
    if type(vise.native.resolve) == "function" then -- where VISE can say so; otherwise the call itself tells (it raises)
        for _, n in ipairs(BANK_NATIVES) do
            local ok, h = pcall(vise.native.resolve, n)
            if ok and h == nil then return false, n .. " is not offered by this VISE build (BuckMe needs VISE 0.9.1)", true end
        end
    end
    return true
end
local function bank_call(name, sig, ...)
    local ok, why = M.buckme_supported()
    if not ok then return false, nil, why end
    local okc, r = pcall(vise.native.call, name, sig, ...)
    if not okc then return false, nil, tostring(r) end
    return true, num(r), nil
end
local function buckme_balance()
    local ok, v, why = bank_call("VISE::_GET_BANK_BALANCE", "u32->i64", 0)
    if not ok then return nil, nil, why end
    local what = judge(v)
    if what == "none" then return nil, nil, "the bank cannot be read (the native answered -1)" end
    if what == "bad" then return nil, nil, "unexpected bank balance " .. tostring(v) end
    return v, "item"
end

-- Balance with the empty-bucket rule. Returns balance, kind ("item" | "empty"), or nil, nil, why.
function M.balance(bucket)
    if bucket == M.BUCKME then return buckme_balance() end
    local a, why, none = M.read(bucket)
    if a then return a, "item" end
    if not M.BUCKETS[bucket] or not none then return nil, nil, why end -- it could not be read: nothing is known
    -- The bucket has no item. It is empty only if the inventory is demonstrably there: another bucket must read a number.
    local ran_any = false
    for _, other in ipairs({ "WALLET", "BANK", "STASH" }) do
        if other ~= bucket then
            local ok, v = raw_add(other, 0)
            if ok and judge(v) ~= "bad" then ran_any = true; if judge(v) == "ok" then return 0, "empty" end end
        end
    end
    if not ran_any then return nil, nil, why end
    return nil, nil, "the inventory does not answer (every bucket read -1): a save may be loading"
end

-- Books a delta (positive pays, negative takes). Returns the balance the native reports, or nil, why, and true only when the native itself said no (-1).
-- nil without that true means the outcome is unknown: the money may still move. Verify with M.balance afterwards.
function M.add(bucket, delta)
    if bucket == M.BUCKME then -- returns the amount the game booked, not a balance; a deposit is booked a moment later, so the balance is read back by the caller
        if type(delta) ~= "number" or delta < 1 or delta % 1 ~= 0 or delta > M.MAX then return nil, "BuckMe only takes deposits of whole dollars", false end
        local ok, v, why = bank_call("VISE::_BANK_CREDIT", "i64->i64", delta)
        if not ok then return nil, "the native call failed: " .. tostring(why), false end
        if v == -1 then return nil, "the native answered -1", false end -- not a definite no: VISE also answers -1 after a fault
        if v == nil or v ~= v or v % 1 ~= 0 or v < 0 or v > delta then return nil, "unexpected result " .. tostring(v), false end
        return v
    end
    local ok, v, raw, err = raw_add(bucket, delta)
    if not ok then return nil, "the native call failed: " .. tostring(err), false end
    local what = judge(v)
    if what == "none" then return nil, "the native answered -1", true end
    if what == "bad" then return nil, "unexpected result " .. type(raw) .. " " .. tostring(raw), false end
    return v
end

-- Read-only path through the inventory natives: the bucket's limit (see the header). M.limit checks the answer; diagnose() prints it.
function M.read_independent(bucket)
    local pathset = M.BUCKETS[bucket]
    if not pathset then return nil, "unknown bucket" end
    if not ready() then return nil, "natives are not available" end
    local okp, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
    if not okp or type(ped) ~= "string" then return nil, "no player ped" end
    if type(vise.native.handle_valid) == "function" and not vise.native.handle_valid(ped) then return nil, "player ped handle invalid" end
    local oki, inv = pcall(vise.native.call, "INVENTORY::_INVENTORY_GET_INVENTORY_ID_FROM_PED", "h->i32", ped)
    inv = oki and num(inv) or nil
    if not inv or inv == 0 or inv == -1 then return nil, "no inventory id for the player ped" end
    local okq, q = pcall(vise.native.call, "INVENTORY::_INVENTORY_GET_ITEM_QUANTITY_IN_PATHSET", "i32,u32,u32->i64", inv, M.CASH_ITEM, pathset)
    q = okq and num(q) or nil
    if not q then return nil, "the quantity query failed" end
    return q
end

-- The bucket's limit as the game reports it now. Returns limit | nil, why. 0, a negative or a broken answer is not a limit.
-- A limit that is not the one read before (in this session) is used only once it has read the same for a second: an odd reading is read again, never trusted at once
-- (review of Revision 5); without a clock to wait with, a changed reading is never used (second review, R5-06). There is no fixed number it is compared with: the
-- game's limits differ with the story.
local seen = {}             -- bucket -> { v = the limit in use, new = a different reading, since = when it was first read }
local CHANGE_MS = 1000
local function now_ms()
    if type(vise.perf) ~= "table" or type(vise.perf.now_ms) ~= "function" then return nil end
    local ok, v = pcall(vise.perf.now_ms)
    return ok and type(v) == "number" and v or nil
end
function M.limit(bucket)
    local q, why = M.read_independent(bucket)
    if q == nil then return nil, why end
    if q ~= q or q % 1 ~= 0 or q < 0 or q > M.MAX then return nil, "unexpected limit " .. tostring(q) end
    if q == 0 then return nil, "the limit reads 0: the story is not ready" end
    local s = seen[bucket]
    if s == nil or s.v == q then seen[bucket] = { v = q }; return q end
    local t = now_ms()
    if t == nil then return nil, string.format("the limit reads %d instead of %d and cannot be read again a moment later (no clock): it is not used", q, s.v) end -- R5-06
    if s.new ~= q then s.new, s.since = q, t end
    if t - s.since < CHANGE_MS then return nil, string.format("the limit reads %d instead of %d: it is read again in a moment", q, s.v) end
    seen[bucket] = { v = q }
    return q
end

-- May amount be credited into bucket that holds before? Returns true, room | false, room, "full" | false, nil, "unknown", why.
-- room = limit - balance, never below 0 (a balance above the limit leaves no room).
function M.fits(bucket, before, amount)
    local room, why = M.room(bucket, before)
    if not room then return false, nil, "unknown", why end
    if amount > room then return false, room, "full" end
    return true, room
end

-- Room for a credit into a bucket now: limit - balance (never below 0), or BuckMe's own room. Returns room | nil, why.
function M.room(bucket, before)
    if bucket == M.BUCKME then
        local ok, v, why = bank_call("VISE::_BANK_ROOM", "->i64")
        if not ok then return nil, why end
        if v == -1 then return nil, "BuckMe is not available (the native answered -1)" end
        if v == nil or v ~= v or v % 1 ~= 0 or v < 0 or v > M.MAX then return nil, "unexpected BuckMe room " .. tostring(v) end
        return v
    end
    local lim, why = M.limit(bucket)
    if not lim then return nil, why end
    return math.max(0, lim - before)
end

-- How a payment of amount is split, the wallet holding before: cash first, up to the wallet's room, the rest through BuckMe.
-- Returns cash, rest | nil, why, detail. why: "unknown" the wallet's limit cannot be read; "nobuckme" the wallet is short and this VISE has no BuckMe (VISE 0.5.2);
-- "down" the wallet is short and BuckMe is there but cannot be used now (-1, a call that raised or an answer that makes no sense); "full" wallet and BuckMe together are
-- short. Every one of them refuses the whole payment.
function M.plan(before, amount)
    local room_w, why_w = M.room("WALLET", before)
    if not room_w then return nil, "unknown", "wallet limit: " .. tostring(why_w) end
    local cash = math.min(amount, room_w)
    local rest = amount - cash
    if rest == 0 then return cash, 0 end
    local okb, why_s, absent = M.buckme_supported()
    if not okb then return nil, absent and "nobuckme" or "down", "wallet room " .. room_w .. "; BuckMe: " .. tostring(why_s) end
    local room_b, why_b = M.room(M.BUCKME)
    if not room_b then return nil, "down", "wallet room " .. room_w .. "; BuckMe: " .. tostring(why_b) end
    if room_b < rest then return nil, "full", "wallet room " .. room_w .. ", BuckMe room " .. room_b end
    return cash, rest
end

-- Is this bucket safe to pay into? Returns true, balance, nil, kind | false, nil, reason.
function M.ready(bucket)
    if bucket == M.BUCKME then
        local b, kind, why_b = buckme_balance()
        if not b then return false, nil, "CANNOT READ BUCKME (" .. tostring(why_b) .. ")" end
        return true, b, nil, kind
    end
    local ok, why = M.supported()
    if not ok then return false, nil, why end
    local b, kind, why_b = M.balance(bucket)
    if not b then return false, nil, "CANNOT READ " .. tostring(bucket) .. " CASH (" .. tostring(why_b) .. ")" end
    if kind == "empty" and bucket ~= "WALLET" then
        return false, nil, "NO CASH ITEM IN YOUR " .. tostring(bucket) .. ": VISE can only credit an empty WALLET"
    end
    return true, b, nil, kind
end

-- Read-only report for the log: every bucket with the empty-bucket rule applied, plus the raw answers.
function M.diagnose(say)
    local ok, why = M.supported()
    say("WALLET DIAG | module " .. M.VERSION .. " | _ADD_CASH usable=" .. tostring(ok) .. (why and (" (" .. why .. ")") or ""))
    if not ok then return end
    for _, name in ipairs({ "WALLET", "BANK", "STASH" }) do
        local callok, v, raw, err = raw_add(name, 0)
        local ind, why_i = M.read_independent(name)
        local b, kind = M.balance(name)
        say(string.format("WALLET DIAG | %s | _ADD_CASH(0): ran=%s value=%s type=%s%s | balance=%s (%s) | limit (inventory path): %s%s",
            name, tostring(callok), tostring(v), type(raw), err and (" err=" .. err) or "",
            tostring(b), tostring(kind), tostring(ind), why_i and (" (" .. why_i .. ")") or ""))
    end
    local okb, why_s = M.buckme_supported()
    if okb then
        local b, _, why_b = buckme_balance(); local r, why_r = M.room(M.BUCKME)
        say(string.format("WALLET DIAG | BUCKME | whole bank=%s%s | room=%s%s", tostring(b), why_b and (" (" .. why_b .. ")") or "", tostring(r), why_r and (" (" .. why_r .. ")") or ""))
    else say("WALLET DIAG | BUCKME | not available: " .. tostring(why_s)) end
end

return M
