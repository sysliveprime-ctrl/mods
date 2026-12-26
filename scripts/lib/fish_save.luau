-- Copyright (c) 2026 LikesMod. All rights reserved. Part of Fishing Reimagined, licensed only under the LikesMod Licence in LICENSE.txt: no redistribution, modification, rebranding, commercial use or reuse of this code without written permission from LikesMod.
-- Keeps the mod's records inside the player's story save, next to the money they belong to. v1.1.0 "The Merchant Update".
--
-- Why: vise.storage is one file for every playthrough. Money goes back when an older save is loaded; records in that file would not, so an upgrade could end up free
-- and a reward or fish could be lost. VISE 0.5.2 offers vise.gameui.save_get / save_set: named texts that the game's own save file carries and gives back when that
-- save is loaded, with a generation number that rises at every load.
--
-- One state, changed in one step: { v, uid, rev, seed, inv, cap, con, pay, done, past, case, take, took }
--   inv, cap, con   fish, capacity, contracts
--   pay             the ONE payment that is not settled: a fish sale, an upgrade or a reward. The fish of a sale are in it, not in inv.
--   done            results of the last minute. A game save taken in that time may hold the result without the money, so a load checks them (kenton_money.luau).
--   past            the last settled payments, as evidence only
--   case            the question to the player about payments this save cannot answer, with its code
--   take, took      fish that v1.0.1 left, see set_aside
--
-- It is JSON in one of two slots (A, B), cut into parts of at most PART bytes. A short index text names the valid slot. A change writes the other slot, reads every part
-- back, and writes the index last: a save taken at any moment holds the old state or the new one, never a mixture. The slot in use is never written to. If it stays unclear
-- whether the index was written, nothing more is written and no money moves until the save has been read again.
-- Every new generation is a load of its own: nothing is carried over from before it, whatever the two saves look like. The game may read a save again within the first seconds;
-- whatever was written in between would be gone then. So nothing is written, and nothing can be kept, in the first LOAD_SECONDS of a load.
--
-- vise.storage keeps:
--   fishing_save_base_v1    what a story without our data starts with: the v1.0.1 fish (or none) and the starting capacity. Written once, never changed.
--   fishing_inventory_v1    a copy of the fish in v1.0.1's own format, for going back. "owner" in it says which state it copies and whether a payment is open;
--                           v1.0.1 drops that field when it writes, which is how its changes are noticed. Before a change it is marked "changing" and only becomes
--                           final when the story save has the change, so it never passes a change off as done that the story save refused.
--   fishing_v101_fish_v1    fish v1.0.1 left after such a return. They never replace a story's fish by themselves.
-- Anything unreadable or unavailable: status "off". Nothing is written then, nothing can be kept, sold, bought or delivered, and the data stays as it is.
local M = {}
M.NAME = "LikesMod Fishing"
M.BASE_KEY, M.FISH_KEY, M.CAP_KEY, M.LEFT_KEY = "fishing_save_base_v1", "fishing_inventory_v1", "fishing_capacity_v1", "fishing_v101_fish_v1"
M.MAX_FISH = 100                    -- no version holds more
M.MAX_DONE, M.MAX_PAST = 24, 8
local PART, MAX_PARTS = 4000, 4     -- VISE allows 4096 bytes a name and 16 names for all scripts together; more parts are only asked for when needed
local SPARE = 700                   -- bytes left free when a payment is noted, so that its result always fits
local LOAD_SECONDS = 30             -- the game reads a save up to three times, the last about 20 s after the first: no money moves before that is over
local MAX_MONEY, MAX_LEFT = 999999999, 8

local say, get, set, storage, check, take = function(_s) end, nil, nil, nil, nil, nil
local status, why = "off", "YOUR SAVE IS NOT LOADED"
local state = nil                   -- the state in use; never changed in place
local gen, index, seen_gen = nil, nil, nil
local tried_gen, tried_index = nil, nil
local clock, loaded_at, retry_at, mirror_at, slow_at, tries = 0, 0, 0, nil, 0, 0
local unsure, unsaved = false, false -- the last write is unclear | a new story's first state is not in the save data yet
local trouble = nil                 -- why the payment records of this state cannot be trusted; they are then kept exactly as they are and no money moves
local left = nil                    -- { n, inv, by }: fish v1.0.1 left that can still be given to a story
local told = {}

-- ---- JSON, only what the state needs ------------------------------------------------------------------------------------------------------------------------
local function quote(s)
    return '"' .. string.gsub(s, '[%c"\\\127-\255]', function(c) return string.format("\\u%04x", string.byte(c)) end) .. '"'
end
local function number(v)
    if v ~= v or v >= 1e15 or v <= -1e15 then error("number out of range") end
    if v % 1 == 0 then return string.format("%d", v) end
    local s = string.format("%.9g", v)
    if tonumber(s) ~= v then s = string.format("%.17g", v) end
    return s
end
local function encode(v, out, depth)
    local t = type(v)
    if depth > 12 then error("too deep") end
    if t == "table" then
        if #v > 0 then
            for i = 1, #v do out[#out + 1] = i == 1 and "[" or ","; encode(v[i], out, depth + 1) end
            out[#out + 1] = "]"
        else
            local first = true
            out[#out + 1] = "{"
            for k, x in pairs(v) do
                if type(k) ~= "string" then error("bad key") end
                out[#out + 1] = (first and "" or ",") .. quote(k) .. ":"; first = false
                encode(x, out, depth + 1)
            end
            out[#out + 1] = "}"
        end
    elseif t == "string" then out[#out + 1] = quote(v)
    elseif t == "number" then out[#out + 1] = number(v)
    elseif t == "boolean" then out[#out + 1] = v and "true" or "false"
    else error("cannot save a " .. t) end
end
local ESC = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", ['"'] = '"', ["\\"] = "\\", ["/"] = "/" }
local function decode(s)
    local at = 1
    local function skip() at = string.find(s, "[^ \t\r\n]", at) or #s + 1 end
    local function text()
        local out = {}
        at = at + 1
        while true do
            local stop = string.find(s, '["\\]', at)
            if not stop then error("open text") end
            out[#out + 1] = string.sub(s, at, stop - 1)
            if string.sub(s, stop, stop) == '"' then at = stop + 1; return table.concat(out) end
            local c = string.sub(s, stop + 1, stop + 1)
            if c == "u" then
                local hex = string.match(s, "^%x%x%x%x", stop + 2)
                if not hex or tonumber(hex, 16) > 255 then error("bad escape") end
                out[#out + 1] = string.char(tonumber(hex, 16)); at = stop + 6
            elseif ESC[c] then out[#out + 1] = ESC[c]; at = stop + 2
            else error("bad escape") end
        end
    end
    local value
    value = function(depth)
        if depth > 12 then error("too deep") end
        skip()
        local c = string.sub(s, at, at)
        if c == '"' then return text() end
        if c == "{" or c == "[" then
            local list, out, close = c == "[", {}, c == "[" and "]" or "}"
            at = at + 1; skip()
            if string.sub(s, at, at) == close then at = at + 1; return out end
            while true do
                skip()
                if list then out[#out + 1] = value(depth + 1)
                else
                    if string.sub(s, at, at) ~= '"' then error("bad key") end
                    local k = text()
                    skip()
                    if string.sub(s, at, at) ~= ":" or out[k] ~= nil then error("bad entry") end
                    at = at + 1
                    out[k] = value(depth + 1)
                end
                skip()
                local n = string.sub(s, at, at)
                at = at + 1
                if n == close then return out elseif n ~= "," then error("bad list") end
            end
        end
        for word, v in pairs({ ["true"] = true, ["false"] = false }) do
            if string.sub(s, at, at + #word - 1) == word then at = at + #word; return v end
        end
        local num = string.match(s, "^-?%d+%.?%d*[eE]?[+-]?%d*", at)
        local v = num and tonumber(num)
        if not v or v ~= v or v >= 1e300 or v <= -1e300 then error("bad value") end
        at = at + #num
        return v
    end
    local v = value(1)
    skip()
    if at <= #s then error("text after the end") end
    return v
end
local function sum(s)
    local a, b = 1, 0
    for i = 1, #s do a = (a + string.byte(s, i)) % 65521; b = (b + a) % 65521 end
    return b * 65536 + a
end

-- ---- small helpers ------------------------------------------------------------------------------------------------------------------------------------------
local function whole(v, lo, hi) return type(v) == "number" and v == v and v % 1 == 0 and v >= lo and v <= hi end
function M.loading() return status ~= "on" or unsure or clock - loaded_at < LOAD_SECONDS end -- nothing can be written now
local function copy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in pairs(v) do out[k] = copy(x) end
    return out
end
local function same(a, b)
    if type(a) == "number" and type(b) == "number" then return math.abs(a - b) < 1e-6 end
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, x in pairs(a) do if not same(x, b[k]) then return false end end -- numbers: a store may round the last digit of a weight
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
local function once(key, s) if not told[key] then told[key] = true; say("SAVE | " .. s) end end
local LETTERS = "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
local function letters(prefix, n)
    n = n % 1073741789
    local out = prefix
    for _ = 1, 6 do local i = n % 32 + 1; n = n // 32; out = out .. string.sub(LETTERS, i, i) end
    return out
end
local id_n = 0
local function used(id) -- by a payment this state still knows
    if not state then return false end
    if type(state.pay) == "table" and state.pay.id == id then return true end
    for _, list in ipairs({ state.done or {}, state.past or {} }) do
        if type(list) == "table" then for _, r in pairs(list) do if type(r) == "table" and r.id == id then return true end end end
    end
    return false
end
function M.new_id(prefix) -- made from the running timer, VISE's generation, the story and its change number, so it does not come back after an older save is loaded or a restart
    local ms = 0
    if type(vise.perf) == "table" and type(vise.perf.now_ms) == "function" then
        local ok, v = pcall(vise.perf.now_ms)
        if ok and type(v) == "number" and v >= 0 and v < 1e12 then ms = math.floor(v * 1000) end
    end
    local id
    repeat
        id_n = id_n + 1
        id = letters(prefix, sum(string.format("%d|%d|%d|%d|%s", ms, gen or 0, id_n, state and state.rev or 0, state and state.uid or "")) * 31 + ms * 7 + id_n)
    until not used(id)
    return id
end
-- A code for a question to the player. s: everything the question is about. It also belongs to exactly the save that was loaded, as it was then: another save, also one that
-- holds the same payment, gets another code, and the same save gets the same one each time.
local loaded_as, named_gen = "", nil
function M.code(prefix, s)
    local h = 7
    for c in string.gmatch(loaded_as .. "|" .. s, ".") do h = (h * 131 + string.byte(c)) % 1073741789 end
    return letters(prefix, h)
end
local function read_stored(key)
    local ok, v = pcall(storage.get, key)
    return ok, v
end

-- ---- what a state may look like -----------------------------------------------------------------------------------------------------------------------------
local function pounds(v) return type(v) == "number" and v == v and v > 0 and v < 100000 end
local function count(inv)
    local n = 0
    for _, v in pairs(inv.stock) do n = n + v end
    return n
end
local function weights_ok(inv)
    if inv.weights == nil then return true end
    if type(inv.weights) ~= "table" then return false end
    for k, list in pairs(inv.weights) do
        if type(list) ~= "table" or not inv.stock[k] or #list > inv.stock[k] then return false end
        local n = 0
        for i, w in pairs(list) do
            if not whole(i, 1, #list) or not pounds(w) then return false end
            n = n + 1
        end
        if n ~= #list then return false end
    end
    return true
end
local function sold_ok(list)
    if type(list) ~= "table" or #list < 1 or #list > M.MAX_FISH then return false end
    local n = 0
    for _, f in pairs(list) do
        n = n + 1
        if type(f) ~= "table" or type(f.k) ~= "string" or not string.match(f.k, "^%x%x%x%x%x%x%x%x$") or not (f.w == false or pounds(f.w)) then return false end
    end
    return n == #list
end
-- A payment: the open one, or a result of the last minute. Whether price, size and reward are the right ones is checked by the module it belongs to (kenton_money.luau).
-- Revision 5 Part B (split payments; Revision 4 and older call these records damaged, keep them untouched and move no money):
--   BUCKME             the genuine BuckMe account; only deposits
--   total, cash        on the BuckMe part of a sale or reward: the whole amount and the cash planned after it. delta is what BuckMe booked, at most total
--   what = "rest"      what is still owed of such a payment, paid wallet first: of (the first part's id), of_what, owed, got { cash, buckme }, total, asked.
--                      asked = false: no money was asked for it yet. Always total = got.cash + got.buckme + owed. n: its place after the payment's first part (1, 2, ...);
--                      ids: the parts whose money got counts that are still in the list of results (one that left it is final), so never more than it holds and one
--   ok                 on a part of such a payment in the list of results: what was decided about it while other parts are not known yet (true: its money moved)
local function split_ok(p)
    if p.what == "rest" or (p.total == nil and p.cash == nil) then return true end
    return p.bucket == "BUCKME" and whole(p.total, 1, MAX_MONEY) and whole(p.cash, 0, p.total - 1) and p.delta <= p.total and (p.what == "sale" or p.what == "contract")
end
local function rest_ok(p)
    if type(p.of) ~= "string" or not string.match(p.of, "^%w+$") or #p.of > 16 or (p.of_what ~= "sale" and p.of_what ~= "contract") or type(p.asked) ~= "boolean" then return false end
    if type(p.got) ~= "table" or not whole(p.got.cash, 0, MAX_MONEY) or not whole(p.got.buckme, 0, MAX_MONEY) or not whole(p.total, 1, MAX_MONEY) then return false end
    if not whole(p.owed, 1, MAX_MONEY) or p.delta > p.owed or p.got.cash + p.got.buckme + p.owed ~= p.total then return false end
    if not whole(p.n, 1, MAX_MONEY) or type(p.ids) ~= "table" or #p.ids > M.MAX_DONE + 1 then return false end -- ids: parts still in the list of results, and the one settled with it
    local count = 0
    for i, id in pairs(p.ids) do
        if not whole(i, 1, #p.ids) or type(id) ~= "string" or not string.match(id, "^%w+$") or #id > 16 then return false end
        count = count + 1
    end
    if count ~= #p.ids then return false end
    if p.of_what == "contract" and type(p.contract) ~= "string" then return false end
    return p.delta > 0 and (p.bucket == "WALLET" or p.bucket == "BUCKME")
end
local function payment_ok(p)
    if type(p) ~= "table" or type(p.id) ~= "string" or not string.match(p.id, "^%w+$") or #p.id > 16 then return false end
    if (p.bucket ~= "WALLET" and p.bucket ~= "BANK" and p.bucket ~= "BUCKME") or not whole(p.before, 0, MAX_MONEY) or not whole(p.delta, -MAX_MONEY, MAX_MONEY) or p.delta == 0 then return false end
    if p.bucket == "BUCKME" and p.delta < 0 then return false end
    if not split_ok(p) then return false end
    if p.ok ~= nil and (type(p.ok) ~= "boolean" or not (p.what == "rest" or p.total ~= nil)) then return false end
    if p.what == "rest" then return whole(p.who, 1, 4294967295) and (p.desc == nil or (type(p.desc) == "string" and #p.desc <= 200)) and whole(p.before + p.delta, 0, MAX_MONEY) and rest_ok(p) end
    if not whole(p.before + p.delta, 0, MAX_MONEY) then return false end
    if not whole(p.who, 1, 4294967295) and not (p.who == nil and p.old == true) then return false end -- old: taken over from v1.0.1, which did not note the character
    if p.desc ~= nil and (type(p.desc) ~= "string" or #p.desc > 200) then return false end
    if p.pv ~= nil and not (p.what == "sale" and (p.pv == 1 or p.pv == 2)) then return false end -- a sale's pricing version (v1.1.0: 2); none: version 1
    if p.what == "sale" then return p.delta > 0 and sold_ok(p.sold) end
    if p.what == "upgrade" then return p.delta < 0 and whole(p.from, 1, M.MAX_FISH) and whole(p.to, p.from + 1, M.MAX_FISH) end
    if p.what == "contract" then return p.delta > 0 and type(p.contract) == "string" end
    return false
end
-- A list of records with different ids. Returns true, ids or false.
local function list_ok(list, max, f)
    if list == nil then return true, {} end
    if type(list) ~= "table" or #list > max then return false end
    local n, ids = 0, {}
    for i, r in pairs(list) do
        if not whole(i, 1, #list) or not f(r) or ids[r.id] then return false end
        ids[r.id] = true; n = n + 1
    end
    if n ~= #list then return false end
    return true, ids
end
-- nil: the payment records can be used. Otherwise a text: they are kept as they are and no money moves in this story.
local function payment_problem(s)
    local bad = "ЗАПИСЬ ПЛАТЕЖА ПОВРЕЖДЕНА: ПЛАТЕЖЕЙ НЕТ"
    if s.seal ~= nil or s.inv.txn ~= nil or (type(s.cap) == "table" and s.cap.txn ~= nil) or (type(s.con) == "table" and s.con.pay ~= nil) then return bad end -- a second record beside the one there may be
    if s.pay ~= nil and not payment_ok(s.pay) then return bad end
    local ok, ids = list_ok(s.done, M.MAX_DONE, payment_ok)
    if not ok or (s.pay and ids[s.pay.id]) then return bad end
    for _, r in ipairs(s.past or {}) do if ids[r.id] or (s.pay and s.pay.id == r.id) then return bad end end -- settled and not settled at once
    if s.pay and s.pay.what == "sale" and count(s.inv) + #s.pay.sold > M.MAX_FISH then return bad end
    if s.case ~= nil and (type(s.case) ~= "table" or type(s.case.code) ~= "string" or type(s.case.id) ~= "string" or not (s.case.seen == nil or type(s.case.seen) == "string")) then return bad end
    if s.inv.pending then return "СТАРЫЙ ПРОДАЖА НЕ ЗАВЕРШЕНА: ПЛАТЕЖЕЙ НЕТ" end -- v1.0.1's mark for a sale in flight, without a record of it
    return nil
end
-- nil: a state this version can use and may write
local function state_problem(s)
    if type(s) ~= "table" or s.v ~= 2 or type(s.uid) ~= "string" or not whole(s.rev, 0, 1e12) or not whole(s.seed, 1, 2147483646) then return "it is not a state this version knows" end
    if check(s.inv) ~= "valid" or count(s.inv) > M.MAX_FISH then return "its fish cannot be counted" end
    if not weights_ok(s.inv) then return "its fish weights do not fit its fish" end
    if not list_ok(s.past, M.MAX_PAST, function(r) return type(r) == "table" and type(r.id) == "string" end) then return "its list of settled payments is damaged" end
    if s.took ~= nil and not whole(s.took, 1, 1e9) then return "its note about v1.0.1 fish is damaged" end
    if s.take ~= nil and (type(s.take) ~= "table" or not whole(s.take.n, 1, 1e9) or type(s.take.code) ~= "string" or not (s.take.of == nil or whole(s.take.of, 0, 4294967295))) then return "its note about v1.0.1 fish is damaged" end
    return nil
end
local function open_payments(s) -- what is not settled in a state, for the copy in vise.storage and for the rollback check
    local out = {}
    if payment_problem(s) then out[1] = "damaged" end
    if type(s.pay) == "table" then out[#out + 1] = tostring(s.pay.what) end
    if type(s.done) == "table" and next(s.done) ~= nil then out[#out + 1] = "settling" end
    return out
end
-- Fish back into an inventory record. Returns a new record, or nil + how many do not fit. No fish is ever left out.
function M.put_back(inv, sold)
    local over = count(inv) + #sold - M.MAX_FISH
    if over > 0 then return nil, over end
    inv = copy(inv)
    local w = inv.weights or {}
    for _, f in ipairs(sold) do
        inv.stock[f.k] = (inv.stock[f.k] or 0) + 1
        if f.w then w[f.k] = w[f.k] or {}; table.insert(w[f.k], f.w) end
    end
    inv.weights = next(w) ~= nil and w or nil
    return inv
end

-- ---- writing ------------------------------------------------------------------------------------------------------------------------------------------------
-- The copy in vise.storage. What is read back decides, all of it, not the answer to the write.
local function store_copy(s, mark)
    local rec = copy(s.inv)
    rec.owner = { uid = s.uid, rev = s.rev, open = mark and { mark } or open_payments(s) }
    pcall(storage.set, M.FISH_KEY, rec)
    local ok, back = read_stored(M.FISH_KEY)
    return ok and same(back, rec)
end
local function mirror(s)
    local ok, done = pcall(store_copy, s)
    if not (ok and done) then return false end
    mirror_at = nil
    return true
end

-- true: the save data holds s. false: it holds what it held before. nil: unclear.
local function put(s, spare)
    local out = {}
    encode(s, out, 1)
    local text = table.concat(out)
    if #text + spare > PART * MAX_PARTS then once("big", "the state is too large to be saved (" .. #text .. " bytes)"); return false end
    if state_problem(decode(text)) then once("self", "a state that could not be read again was not written"); return false end
    local ok, g, now, note = pcall(get, M.NAME) -- the slot in use is the one the save data names now, not the one remembered
    if not ok or note ~= nil or g ~= gen or now ~= index then return false end
    local slot = index and string.match(index, "^%d+ (%u)") == "A" and "B" or "A"
    local parts = math.max(1, math.ceil(#text / PART))
    for i = 1, parts do
        local name, part = M.NAME .. " " .. slot .. i, string.sub(text, (i - 1) * PART + 1, i * PART)
        pcall(set, name, gen, part)
        local okr, gr, back, noter = pcall(get, name)
        if not (okr and noter == nil and gr == gen and back == part) then return false end -- the index still names the other slot
    end
    local new = string.format("2 %s %d %d %d %d", slot, parts, #text, sum(text), s.rev)
    pcall(set, M.NAME, gen, new)
    for _ = 1, 3 do -- what VISE holds now decides, not the answer to the write
        ok, g, now, note = pcall(get, M.NAME)
        if ok and note == nil and type(g) == "number" then
            if g ~= gen then return false end -- another save was loaded: poll takes it over
            if now == new then index = new; return true end
            if now == index then return false end
            break
        end
    end
    return nil
end

-- Changes the state: f gets a copy of its top level and replaces whole records in it; it may return false to give up. how.after_money: the money has moved already, so it is
-- saved even when the copy in vise.storage cannot be marked. how.quiet: nothing changed that the copy holds. how.spare: leave room for a payment's result.
-- Returns true only when the save data holds the new state. Otherwise the old state stays in use; if the write was unclear, poll finds out and reports a load.
function M.commit(f, how)
    if M.loading() then return false, "save" end
    how = how or {}
    local n = {}
    for k, v in pairs(state) do n[k] = v end
    if f(n) == false then return false, "given up" end
    n.rev = state.rev + 1
    local bad = state_problem(n)
    if not bad then
        if trouble then bad = (n.pay ~= state.pay or n.done ~= state.done or n.case ~= state.case) and "its payment records are damaged" or nil
        else bad = payment_problem(n) end
    end
    if bad then once("bad" .. bad, "a change was not written: " .. bad); return false, "invalid" end
    local marks = not how.after_money and not how.quiet
    if marks then -- until the story save has the change, the copy is the old state and says so: neither v1.0.1 nor a rollback can take a change for done that was refused
        local okm, marked = pcall(store_copy, state, "changing")
        if not (okm and marked) then mirror_at = clock; return false, "storage" end
    end
    local ok, done = pcall(put, n, how.spare and SPARE or 0)
    if not (ok and done) then
        if not how.quiet and not (marks and ok and done == false and mirror(state)) then mirror_at = clock end
        if not ok or done == nil then
            unsure = true
            say("SAVE | it is unclear whether a change was written: nothing more is written until the save data has been read again")
        else once("refused", "a change was refused") end
        return false, "save"
    end
    state = n; unsaved = false
    if not how.quiet and not mirror(n) then mirror_at = clock + 2 end
    return true
end

-- ---- loading ------------------------------------------------------------------------------------------------------------------------------------------------
local function off(text, note)
    status, why = "off", text
    state, trouble, unsure, unsaved = nil, nil, false, false
    once("off" .. note, note .. " | nothing is written; fish, sales, contracts and upgrades are off")
end

-- A v1.0.1 record as a story's fish. Weights that do not fit are dropped, as v1.0.1 does. An unfinished sale of v1.0.1 becomes this version's open payment, which the
-- player settles. Returns inv, pay; nil when the sale cannot be read.
local function adopt(rec)
    local inv = { version = 1, stock = copy(rec.stock), pending = rec.pending }
    local w = {}
    if type(rec.weights) == "table" then
        for k, list in pairs(rec.weights) do
            local n, keep = type(k) == "string" and inv.stock[k] or 0, {}
            if type(list) == "table" then for _, v in ipairs(list) do if #keep < n and pounds(v) then keep[#keep + 1] = v end end end
            if #keep > 0 then w[k] = keep end
        end
    end
    local t, pay = rec.txn, nil
    if t ~= nil then
        if type(t) ~= "table" then return nil end
        pay = { id = M.new_id("F"), what = "sale", bucket = t.bucket, before = t.before, delta = t.amount, sold = copy(t.sold), old = true, desc = type(t.desc) == "string" and string.sub(t.desc, 1, 200) or nil }
        if not payment_ok(pay) then return nil end
        for _, f in ipairs(pay.sold) do -- in v1.0.1's record these fish are still in the inventory
            local list, at = w[f.k] or {}, nil
            if not inv.stock[f.k] then return nil end
            if f.w then
                for i, v in ipairs(list) do if math.abs(v - f.w) < 1e-6 then at = i; break end end
                if not at then return nil end
                table.remove(list, at)
                if #list == 0 then w[f.k] = nil end
            end
            inv.stock[f.k] = inv.stock[f.k] > 1 and inv.stock[f.k] - 1 or nil
            if #list > (inv.stock[f.k] or 0) then return nil end
        end
    end
    inv.weights = next(w) ~= nil and w or nil
    if pay then inv.pending = false end -- the payment record takes the mark's place
    return inv, pay
end

local function base_ok(b)
    return type(b) == "table" and b.version == 1 and whole(b.seed, 1, 2147483646) and type(b.inv) == "table" and check(b.inv) == "valid"
        and type(b.cap) == "table" and b.cap.version == 1 and (b.cap.capacity == 20 or b.cap.capacity == 50) and type(b.cap.origin) == "string"
end
local function stock_ok(r) return check(r) == "valid" and weights_ok(r) end
local function left_ok(v)
    if type(v) ~= "table" or v.version ~= 1 or type(v.items) ~= "table" or #v.items > MAX_LEFT then return false end
    local n = 0
    for _, i in pairs(v.items) do
        n = n + 1
        if type(i) ~= "table" or not whole(i.n, 1, 1e9) or check(i.inv) ~= "valid" or not (i.by == nil or type(i.by) == "string") then return false end
        if not (i.code == nil or type(i.code) == "string") or not (i.instead_of == nil or stock_ok(i.instead_of)) then return false end
        if i.more ~= nil then
            if type(i.more) ~= "table" or #i.more > MAX_LEFT then return false end
            for _, x in pairs(i.more) do if type(x) ~= "table" or type(x.code) ~= "string" or not stock_ok(x.inv) then return false end end
        end
    end
    return n == #v.items
end
local function bare(fish) return { version = 1, stock = fish.stock, weights = fish.weights, pending = fish.pending, txn = fish.txn } end
-- v1.0.1 was used since: its one stock belongs to whatever story was played with it, which nothing here can know. It is kept beside the stories' own fish, and the player
-- can give it to one of them (v101_fish in the settings file). Returns false when it cannot be stored.
local function set_aside(fish, all)
    local last = all.items[#all.items]
    local rec = bare(fish)
    if last and same(last.inv, rec) then return true end
    if #all.items >= MAX_LEFT then
        local n = nil
        for i, x in ipairs(all.items) do if x.by then n = i; break end end -- one that a story has taken
        if not n then return false end
        table.remove(all.items, n)
    end
    local new = { n = (last and last.n or 0) + 1, inv = rec }
    all.items[#all.items + 1] = new
    pcall(storage.set, M.LEFT_KEY, all)
    local ok, back = read_stored(M.LEFT_KEY)
    local b = ok and left_ok(back) and back.items[#back.items]
    if not (b and b.n == new.n and same(b.inv, rec)) then return false end
    say(string.format("SAVE | v1.0.1 was used since: the %d fish it left are set aside as number %d. No story's own fish are replaced", count(rec), new.n))
    return true
end
-- What a save without our data starts with. Made once, before anything else is written.
-- Returns the base, or nil + text + note; a third value true means: try again later.
local function load_base()
    local ok1, base = read_stored(M.BASE_KEY)
    local ok2, fish = read_stored(M.FISH_KEY)
    local ok3, cap = read_stored(M.CAP_KEY)
    local ok4, all = read_stored(M.LEFT_KEY)
    if not (ok1 and ok2 and ok3 and ok4) then return nil, "СОХРАНЁННУЮ РЫБУ НЕЛЬЗЯ ПРОЧИТАТЬ", "the stored records cannot be read", true end
    if base ~= nil and not base_ok(base) then return nil, "СОХРАНЁННАЯ РЫБА ПОВРЕЖДЕНА", "the starting record is damaged" end
    if all ~= nil and not left_ok(all) then return nil, "СОХРАНЁННАЯ РЫБА ПОВРЕЖДЕНА", "the record of v1.0.1 fish is damaged" end
    local kind = check(fish)
    if kind == "bad" then return nil, "ЗАПИСЬ ИНВЕНТАРЯ ПОВРЕЖДЕНА", "Inventory data invalid; no overwrite attempted" end
    local ours = kind == "valid" and type(fish.owner) == "table"
    if not base and ours then return nil, "СОХРАНЁННАЯ РЫБА НЕПОЛНА", "the starting record is missing" end
    left = nil
    if base then
        all = all and copy(all) or { version = 1, items = {} }
        -- A record without an owner that still is what the starting record was made from, and nothing was ever set aside: the first start was cut short before a story was
        -- saved. Nobody went back to v1.0.1, and the stories start with these very fish already.
        local untouched = kind == "valid" and not ours and #all.items == 0 and same(bare(fish), base.inv)
        if untouched then once("untouched", "the v1.0.1 record has not changed since the first start of this version: nothing is set aside")
        elseif kind == "valid" and not ours and not set_aside(fish, all) then return nil, "FISH FROM v1.0.1 COULD NOT BE SET ASIDE", "the fish v1.0.1 left cannot be stored", true end
        left = all.items[#all.items] -- the last ones; older ones stay stored
        return base
    end
    -- a new player has neither record; a v1.0.1 player has the fish record only
    local n, origin = kind == "valid" and 50 or 20, kind == "valid" and "v1.0.1" or "new"
    if cap ~= nil then
        if type(cap) ~= "table" or cap.version ~= 1 or (cap.capacity ~= 20 and cap.capacity ~= 50) or type(cap.origin) ~= "string" or cap.txn ~= nil then
            return nil, "ЗАПИСЬ ВМЕСТИМОСТИ ПОВРЕЖДЕНА", "the stored capacity record is not one this version can take over"
        end
        n, origin = cap.capacity, cap.origin
    end
    if kind == "valid" and not adopt(fish) then return nil, "A FISH SALE FROM v1.0.1 IS NOT FINISHED", "the unfinished sale in the v1.0.1 record cannot be read; finish it with v1.0.1" end
    local new = { version = 1, seed = sum(M.new_id("S")) % 2147483645 + 1, cap = { version = 1, capacity = n, origin = origin },
        inv = kind == "valid" and bare(fish) or { version = 1, stock = {}, pending = false } }
    local oks, done = pcall(storage.set, M.BASE_KEY, new)
    local okr, back = read_stored(M.BASE_KEY)
    if not (okr and base_ok(back) and back.seed == new.seed) then
        return nil, "ВМЕСТИМОСТЬ НЕ МОЖЕТ БЫТЬ СОХРАНЕНА", "the starting record could not be written" .. ((oks and done == true) and "" or " (refused)"), true
    end
    say(string.format("SAVE | %s player: %d fish", origin == "new" and "new" or "v1.0.1", n))
    return back
end

-- The state an index names, or nil + what is wrong + true when it only could not be read just now.
local function read_state(text)
    local slot, parts, size, check_sum, rev = string.match(text, "^2 ([AB]) (%d+) (%d+) (%d+) (%d+)$")
    parts = tonumber(parts)
    if not slot or parts < 1 or parts > MAX_PARTS then return nil, "its index is damaged" end
    local out = {}
    for i = 1, parts do
        local ok, g, part, note = pcall(get, M.NAME .. " " .. slot .. i)
        if not ok or g ~= gen or note ~= nil then return nil, "part " .. i .. " cannot be read at the moment", true end
        if type(part) ~= "string" then return nil, "part " .. i .. " is missing" end
        out[i] = part
    end
    local all = table.concat(out)
    if #all ~= tonumber(size) or sum(all) ~= tonumber(check_sum) then return nil, "it is incomplete" end
    local ok, s = pcall(decode, all)
    if not ok then return nil, "it is not a state this version knows" end
    local bad = state_problem(s)
    if bad or s.rev ~= tonumber(rev) then return nil, bad or "it does not belong to its index" end
    return s
end

local function load(g, text)
    local fresh = g ~= seen_gen -- another generation is always another load; the same one is only read again after an unclear write or a reading fault
    tried_gen, tried_index = g, text
    gen, index, seen_gen, mirror_at, unsure, unsaved, trouble = g, text, g, nil, false, false, nil
    if fresh then loaded_at = clock; tries = 0 end
    local base, short, note, again = load_base()
    if not base then
        off(short, note)
        if again then tried_gen, retry_at = nil, clock + 5 end
        return "lost"
    end
    local s, problem = nil, nil
    if text ~= nil then
        local later
        s, problem, later = read_state(text)
        if later then -- nothing is wrong with the data: looked at again after 1, 2, 4 ... 30 s, and nothing is written meanwhile
            off("ВАШЕ СОХРАНЕНИЕ ЕЩЁ НЕ МОЖЕТ БЫТЬ ПРОЧИТАНО", "the data in this save cannot be read at the moment: " .. problem)
            tried_gen, retry_at, tries = nil, clock + math.min(2 ^ tries, 30), tries + 1
            return "lost"
        end
        if not s then off("YOUR SAVE'S FISHING DATA IS DAMAGED", "the data in this save was left untouched: " .. problem); return "lost" end
        trouble = payment_problem(s)
        if trouble then say("SAVE | " .. trouble .. ": a payment record in this save is damaged, there are two, or a sale is only marked: all is left untouched and no money moves in this story") end
    else
        local inv, pay = adopt(base.inv)
        if not inv then off("СОХРАНЁННАЯ РЫБА ПОВРЕЖДЕНА", "the starting record holds a sale that cannot be read"); return "lost" end
        s = { v = 2, uid = M.new_id("P"), rev = 0, seed = base.seed, inv = inv, pay = pay, cap = copy(base.cap) }
        unsaved = true -- written with the first change, or when the loading is over
        say("SAVE | no fishing data in this story yet: it starts with the fish and the capacity from before")
    end
    state, status, why = s, "on", nil
    if fresh or named_gen ~= g then loaded_as, named_gen = s.uid .. "|" .. tostring(text), g end
    if not unsaved and not mirror(s) then mirror_at = clock + 5 end
    say(string.format("SAVE | loaded | story %s | change %d | generation %d%s", s.uid, s.rev, g, fresh and "" or " (read again)"))
    return "loaded"
end

-- Every own stock that was put away for a set: the first one in instead_of, later ones (from other checkpoints of the story) in more. None is ever replaced.
local function put_away(item)
    local out = {}
    if item.instead_of then out[1] = { code = item.code, inv = item.instead_of } end
    for _, x in ipairs(item.more or {}) do out[#out + 1] = x end
    return out
end
-- The fish v1.0.1 left: offered to the loaded story with a code, taken only when the player has written that code into the settings file. A code is good for one stock it
-- replaces: after it was used, an older save of the same story with other fish gets a new code, so a code left in the settings never replaces fish the player did not mean.
-- The same code with the same fish is the same step again (the game was closed without saving), and that goes through.
-- The fish a code is offered against (R4-02): a code is only good for the stock it was given for; when the story's own fish change, it gets a new one.
local function stock_mark(inv)
    local keys, out = {}, {}
    for k in pairs(inv.stock) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do
        local w = {}
        for i, v in ipairs(inv.weights and inv.weights[k] or {}) do w[i] = string.format("%.3f", v) end
        out[#out + 1] = k .. "=" .. inv.stock[k] .. ":" .. table.concat(w, ",")
    end
    return sum(table.concat(out, ";"))
end
local function offer_left()
    if not left or trouble or mirror_at or state.pay or (state.done and #state.done > 0) or state.took == left.n or (left.by ~= nil and left.by ~= state.uid) then return nil end
    local own = { version = 1, stock = state.inv.stock, weights = state.inv.weights, pending = false }
    local mark = stock_mark(state.inv)
    local spent, again = false, false
    for _, x in ipairs(put_away(left)) do
        if state.take and (x.code == nil or x.code == state.take.code) then if same(x.inv, own) then again = true else spent = true end end
    end
    if not state.take or state.take.n ~= left.n or (spent and not again) or (state.take.of ~= mark and not again) then
        local code = M.code("V", "v101 " .. left.n .. "|" .. #put_away(left) .. "|" .. (state.take and tostring(state.take.code) or "") .. "|" .. mark)
        if not M.commit(function(n) n.take = { n = left.n, code = code, of = mark } end, { quiet = true }) then return nil end
        again = false
    end
    if take ~= state.take.code then
        once("take" .. state.take.code, string.format("%d fish that v1.0.1 left are set aside. To give them to THIS story instead of its own %d fish: save, write v101_fish = \"%s\" into the settings file, restart and load that save",
            count(left.inv), count(state.inv), state.take.code))
        return nil
    end
    local inv, pay = adopt(left.inv)
    if not inv then once("takebad", "the fish v1.0.1 left hold a sale that cannot be read: they stay set aside"); return nil end
    if not again then -- first the story's own fish are put away for good, then the story changes; cut short in between, the same step is done again
        local ok, all = read_stored(M.LEFT_KEY)
        if not ok or not left_ok(all) then return nil end
        all = copy(all)
        local mine = nil
        for _, x in ipairs(all.items) do if x.n == left.n then mine = x end end
        if not mine or not same(mine.inv, left.inv) or not (mine.by == nil or mine.by == state.uid) then return nil end
        if not mine.instead_of then mine.by, mine.code, mine.instead_of = state.uid, state.take.code, own
        else
            mine.more = mine.more or {}
            if #mine.more >= MAX_LEFT then once("takefull", "these fish were given to this story too often: its own fish could not be put away any more, nothing changes"); return nil end
            mine.more[#mine.more + 1] = { code = state.take.code, inv = own }
        end
        pcall(storage.set, M.LEFT_KEY, all)
        local okr, back = read_stored(M.LEFT_KEY)
        if not (okr and same(back, all)) then return nil end
        left = mine
    end
    if not M.commit(function(n) n.inv = inv; n.pay = pay; n.took = left.n; n.take = nil end) then return nil end
    take = nil -- one answer, one use
    say(string.format("SAVE | this story has taken the %d fish that v1.0.1 left; its own are kept on record. You can empty v101_fish in the settings file", count(inv)))
    return "loaded"
end

-- o: log, gameui { save_get, save_set }, storage, check(record) -> "none" | "valid" | "bad", take (v101_fish from the settings file)
function M.configure(o)
    say, storage, check = o.log, o.storage, o.check
    take = string.match(string.upper(tostring(o.take or "")), "^%s*(%w+)%s*$")
    get, set = o.gameui.save_get, o.gameui.save_set
    return type(get) == "function" and type(set) == "function" and type(storage) == "table" and type(storage.get) == "function" and type(storage.set) == "function"
end

-- Once per tick, before anything else uses the state. "loaded": a state was taken over, everything read from the old one is void. "lost": there is none now. nil: no change.
function M.poll(dt)
    if dt > 0 then clock = clock + math.min(dt, 1) end
    local ok, g, text, note = pcall(get, M.NAME)
    if not ok or type(g) ~= "number" or note ~= nil then
        local reason = not ok and tostring(g) or tostring(note or text)
        once("get" .. reason, "VISE cannot give the save data: " .. reason)
        tried_gen = nil
        if status == "off" and why == "YOUR SAVE CANNOT BE READ" then return nil end
        local had = status == "on"
        status, why, state, gen, trouble, unsure, unsaved = "off", "YOUR SAVE CANNOT BE READ", nil, nil, nil, false, false
        return had and "lost" or nil
    end
    if status == "on" and g == gen and text == index then
        if unsure then unsure = false; say("SAVE | the last change was not written: the state before it stays in use") end
        if mirror_at and clock >= mirror_at and not mirror(state) then mirror_at = clock + 5 end
        if clock - loaded_at >= LOAD_SECONDS and clock >= slow_at then
            slow_at = clock + 5
            if not unsaved then return offer_left() end
            M.commit(function() end, { after_money = true }) -- so that the next game save has the story's first state
        end
        return nil
    end
    if g == tried_gen and text == tried_index and status == "off" then return nil end -- this one was looked at already
    if clock < retry_at and status == "off" then return nil end
    return load(g, text)
end

function M.state() return state end
function M.status() return status end
function M.why() return why end
function M.trouble() return trouble end
-- Fish of an unsettled sale: they are not in the inventory, but they may come back, so their places stay taken.
function M.reserved()
    local p = state and state.pay
    return type(p) == "table" and p.what == "sale" and type(p.sold) == "table" and #p.sold or 0
end
function M.generation() -- as VISE has it now, not as of the last tick; nil when it cannot be read
    local ok, g = pcall(get, M.NAME)
    return ok and type(g) == "number" and g or nil
end
-- Why no money may move and nothing may be handed over right now, or nil.
function M.hold()
    if status ~= "on" then return why end
    if M.loading() then return "YOUR SAVE IS STILL LOADING: TRY AGAIN SOON" end
    if unsaved then return "YOUR SAVE CANNOT TAKE FISHING DATA YET" end
    return nil
end
return M
