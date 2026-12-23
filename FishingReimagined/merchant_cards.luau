-- Copyright (c) 2026 LikesMod. All rights reserved. Part of Fishing Reimagined, licensed only under the LikesMod Licence in LICENSE.txt: no redistribution, modification, rebranding, commercial use or reuse of this code without written permission from LikesMod.
-- The merchant notification cards: one card on screen at a time, in one slot under the game's money. v1.1.0 "The Merchant Update", Stage 3 (owner-approved designs).
-- Presentation only. A card shows an outcome the payment, contract and capacity modules have ALREADY confirmed; it never moves money, retries, saves or decides anything,
-- and an expired card resolves nothing. The game shows its own money: its icons, amounts, animation and sound are never copied, replaced or hidden.
--
--   00 storage upgraded   01 contract accepted   02 fish delivered   03 contract completed (no money)   04 reward received (a separate later collection, no money)
--   05 insufficient funds   06 maximum storage   07 fish sold, cash   08 fish sold, BuckMe (or a direct bank route)   09 fish sold, cash and BuckMe
--   10A payment pending (genuine uncertainty only)   10B payment failed (a definite failure only)   11 payout limit (the wallet and BuckMe together are short)
--
-- fish_selling.luau uses this module as its card (M.show for a confirmed sale, M.draw last in every frame). FISH CAUGHT stays with fish_ui_art.luau (v1.0.1, unchanged): its
-- calls are passed through, and while that card is up the merchant card waits with its time stopped.
local M = {}
M.VERSION = "1.1.0-ui2"

local Art = nil         -- fish_ui_art.luau: the original FISH SOLD art (ui_art.png), its badges, keycaps, and the FISH CAUGHT card
local A = nil           -- merchant_ui_art.luau
local D, say, money = nil, function(_s) end, function(n) return "$" .. tostring(n) end
local species_fn = nil  -- name -> { art = cell, rarity = badge index } (the inventory's own tables)
local kpic, ktried = nil, false   -- kenton_panels.png (the storage equipment)
local fpic, ftried = nil, false   -- the species atlas, shared with the inventory

-- design times in seconds: total including fades, fade in, fade out (Stage 3 motion budget)
local TIME = { ["00"] = { 3.8, 0.18, 0.4 }, ["01"] = { 3.8, 0.18, 0.4 }, ["03"] = { 3.8, 0.18, 0.4 }, ["04"] = { 3.8, 0.18, 0.4 },
    ["02"] = { 3.4, 0.18, 0.4 }, ["06"] = { 3.4, 0.18, 0.4 }, ["07"] = { 4.2, 0.18, 0.5 }, ["08"] = { 4.2, 0.18, 0.5 }, ["09"] = { 4.8, 0.18, 0.5 },
    ["05"] = { 4.6, 0.18, 0.4 }, ["10B"] = { 4.6, 0.18, 0.4 }, ["11"] = { 4.6, 0.18, 0.4 }, ["10A"] = { 4.2, 0.18, 0.4 } }
local GAP = 0.08        -- clear time between two cards
local MAX_QUEUE, MAX_SEEN = 8, 48
local RESERVE = 2       -- sprites left free under the kit's limit (as the original card)
local ROOM_WAIT_MAX = 10 -- seconds a card may wait for room before it is dropped (a last resort: the merchant menus always make room; the queue must keep moving)
local sale_seconds = nil -- the player's card_seconds setting, for the cash and BuckMe sale cards

local queue, current, gap_left = {}, nil, 0
local seen, seen_order = {}, {}
local context = nil     -- the save the queued cards belong to
local waiting_logged = nil

local C = {}
local function colours()
    local h = A.hex
    C = { light = h("#F8F7FB"), label = h("#EDEEF4"), helper = h("#E6E7F1"), second = h("#D7D9E0"), green = h("#88EF85"), credit = h("#34EE6A"), debit = h("#FFA465"),
        pending = h("#FFCB61"), failed = h("#FF686D"), info = h("#78E8FA"), rail = h("#484955"), rule = h("#7C8089"), bm_glyph = h("#C985FF"), bm_label = h("#CF9BFF"),
        bm_disc = h("#222127"), test = { 255, 166, 90, 1 }, white = { 255, 255, 255, 1 } }
end

-- ---- set-up --------------------------------------------------------------------------------------------------------------------------------------------------
-- o: draw, log, notice (unused: no plain receipt fallback), species, cfg (the FISH CAUGHT card's cfg, passed on), money
function M.configure(o)
    o = o or {}
    D = o.draw or D
    if type(o.log) == "function" then say = o.log end
    if type(o.species) == "function" then species_fn = o.species end
    if type(o.money) == "function" then money = o.money end
    if o.cfg and tonumber(o.cfg.seconds) then sale_seconds = math.max(1.5, math.min(12, tonumber(o.cfg.seconds))) end
    if not Art then
        local ok, m = pcall(require, "fish_ui_art")
        if ok and type(m) == "table" then Art = m end
    end
    if Art then
        Art.configure({ draw = D, log = say, notice = o.notice, species = species_fn, cfg = o.cfg }) -- FISH CAUGHT exactly as before
        M.uv = Art.uv
    end
    if not A then
        local ok, m = pcall(require, "merchant_ui_art")
        if ok and type(m) == "table" then A = m end
    end
    if A then A.configure(D, say); colours() end
end
function M.picture() return Art and Art.picture() or nil end
function M.caught(dt, info, reason) if Art then return Art.caught(dt, info, reason) end return false end
function M.caught_active() return Art ~= nil and Art.caught_active() end

-- ---- the queue -----------------------------------------------------------------------------------------------------------------------------------------------
local function remember(key)
    if seen[key] then return false end
    seen[key] = true; seen_order[#seen_order + 1] = key
    while #seen_order > MAX_SEEN do seen[table.remove(seen_order, 1)] = nil end
    return true
end
-- The save the events belong to. A different one: everything queued or shown for the last is dropped (a delayed card never appears for another save).
function M.context(id)
    if id == context then return end
    if context ~= nil and (#queue > 0 or current) then say("MERCHANT CARD | the save changed: " .. (#queue + (current and 1 or 0)) .. " card(s) dropped") end
    context = id; queue = {}; current = nil; gap_left = 0; seen = {}; seen_order = {}
end
function M.clear(why)
    if #queue > 0 or current then say("MERCHANT CARD | cleared: " .. tostring(why)) end
    queue = {}; current = nil; gap_left = 0
end

-- what a card says, for vise.log (and the tests): its fields, never more than it shows
local function describe(ev)
    if ev.log then return tostring(ev.log) end
    local parts = {}
    for _, k in ipairs({ "to", "price", "source", "cap", "species", "n", "got", "need", "min", "subject", "value" }) do
        if ev[k] ~= nil then parts[#parts + 1] = k .. "=" .. tostring(ev[k]) end
    end
    return table.concat(parts, " ")
end

-- ev = { kind = "00".."11", key = identity of the operation (same key, same card: shown once), group = what a later card of the same operation replaces, ... display data }
function M.emit(ev)
    if type(ev) ~= "table" or not TIME[ev.kind] then return false end
    if not (D and A) then say("MERCHANT CARD | " .. tostring(ev.kind) .. " not shown: the drawing kit or merchant_ui.luau is missing"); return false end
    local key = ev.key and (ev.kind .. "|" .. tostring(ev.key)) or nil
    if key and not remember(key) then return false end
    if ev.group then -- a final delivery replaces a queued progress card of the same contract; a resolved pending card goes before its outcome
        for i = #queue, 1, -1 do if queue[i].group == ev.group then table.remove(queue, i) end end
        if current and current.group == ev.group and current.kind == "10A" and current.t < current.dur - current.fout then current.t = current.dur - 0.12 end
    end
    if #queue >= MAX_QUEUE then say("MERCHANT CARD | queue full: the oldest waiting card is dropped"); table.remove(queue, 1) end
    local tm = TIME[ev.kind]
    local dur = tm[1]
    if (ev.kind == "07" or ev.kind == "08") and sale_seconds then dur = sale_seconds end
    ev.t, ev.dur, ev.fin, ev.fout = 0, dur, tm[2], tm[3]
    queue[#queue + 1] = ev
    say(string.format("MERCHANT CARD | %s queued | %s", ev.kind, describe(ev)))
    return true
end

-- A confirmed sale (fish_selling.luau). info = { amount (whole dollars), amount_text, items = { { name, n } }, receipt = { cash, buckme } or nil, bucket, id, test }
-- 07 cash, 08 BuckMe only (or a direct bank route), 09 both. A breakdown that does not add up exactly to the sale gets no account details at all.
function M.show(info)
    if type(info) ~= "table" or type(info.items) ~= "table" or #info.items == 0 then say("SALE CARD | no sale details: no card"); return false end
    local total = tonumber(info.amount)
    local r = type(info.receipt) == "table" and info.receipt or nil
    local cash, bm = r and tonumber(r.cash) or nil, r and tonumber(r.buckme) or nil
    local kind, route = "07", "cash"
    local whole = total and total > 0 and total % 1 == 0
    if not whole then route = "total"; kind = "08"
    elseif r and cash and bm and cash >= 0 and bm >= 0 and cash % 1 == 0 and bm % 1 == 0 and cash + bm == total and (cash > 0 or bm > 0) then
        if cash > 0 and bm > 0 then kind, route = "09", "split" elseif bm > 0 then kind, route = "08", "buckme" else kind, route = "07", "cash" end
    elseif info.bucket == "BANK" then kind, route = "08", "bank"          -- the BANK setting: a direct bank credit, never called BuckMe
    elseif info.bucket == "WALLET" and not r then kind, route = "07", "cash" -- without save data (v1.0.1 way): the wallet is the only route
    else kind, route = "08", "total" end                                    -- the parts are not known: the total only
    local count = 0
    for _, it in ipairs(info.items) do count = count + (tonumber(it.n) or 0) end
    local ev = { kind = kind, route = route, key = info.id and ("sale " .. tostring(info.id)) or nil, total = total, cash = cash, buckme = bm, count = count,
        species_n = #info.items, single = #info.items == 1, test = info.test == true }
    if ev.single then
        ev.species = tostring(info.items[1].name)
        local sp = species_fn and species_fn(ev.species) or nil
        ev.art, ev.badge = sp and sp.art or nil, sp and sp.rarity or nil
    end
    ev.log = string.format("%s | %s | %s", tostring(info.amount_text), route, ev.single and (ev.species .. " x" .. count) or ("mixed: " .. count .. " fish"))
    if route ~= "cash" and route ~= "bank" then say(string.format("SALE CARD | %s | cash %s | BuckMe %s", route, tostring(cash), tostring(bm))) end
    return M.emit(ev)
end

function M.active() return current ~= nil end
function M.busy() return current ~= nil or #queue > 0 end

-- ---- drawing helpers -----------------------------------------------------------------------------------------------------------------------------------------
local X, Y, S, AL = 0, 0, 1, 1
local fits, fit_n, fit_font, fit_s = {}, 0, nil, nil
local function size_of(text, em, maxw, min_em)
    local key = em .. ":" .. (maxw or 0) .. ":" .. (min_em or 0) .. ":" .. text
    local hit = fits[key]
    if hit then return hit[1], hit[2] end
    local e = em
    local size = D.cap_size(0.7 * e * S, "condensed")
    local w = D.measure(text, size, "condensed") / S
    if maxw then
        while w > maxw and e > (min_em or em) do
            e = math.max(min_em or em, e - 1)
            size = D.cap_size(0.7 * e * S, "condensed"); w = D.measure(text, size, "condensed") / S
        end
        if w > maxw and w > 0 then size = size * maxw / w; w = maxw end -- last resort for an extraordinary string: never wider than its box
    end
    if fit_n > 300 then fits = {}; fit_n = 0 end
    fits[key] = { size, w }; fit_n = fit_n + 1
    return size, w
end
local function glyphs(t) return #(string.gsub(tostring(t), "[%s\194\160]", "")) end
-- text with its capitals' top at design y (box top + 15 % of the em, the cap centred in an em-high line)
local function text(t, x, y, em, c, align, maxw, min_em)
    local size = size_of(t, em, maxw, min_em)
    D.text(t, X + x * S, Y + (y + 0.15 * em) * S, { size = size, face = "condensed", align = align or "left", capline = true, color = A.fade(c, AL) })
end
local function width(t, em, maxw, min_em) local _, w = size_of(t, em, maxw, min_em); return w end
local function art(name, x, y, w, h, c) A.image(name, X + x * S, Y + y * S, w * S, h * S, A.fade(c or C.white, AL)) end
local function rect(x, y, w, h, c) D.rect(X + x * S, Y + y * S, math.max(w * S, 1), math.max(h * S, 1), A.fade(c, AL)) end

local function species_picture()
    if not ftried then ftried = true; local ok, p = pcall(D.picture, "fishing_ui/fish_species_atlas.png", "fishing_fish_species_v028"); fpic = ok and p or nil end
    return fpic
end
local function kenton_picture()
    if not ktried then ktried = true; local ok, p = pcall(D.picture, "fishing_ui/kenton_panels.png", "fishing_kenton_panels_v110"); kpic = ok and p or nil end
    return kpic
end
local GEAR_X = { [2] = 0, [3] = 256, [4] = 512, [5] = 768 } -- kenton_panels.png, y 864, 256 x 160: 35, 50, 75, 100 fish
local TIER = { [35] = 2, [50] = 3, [75] = 4, [100] = 5 }
local function gear(cap, x, y, w, h)
    local p = kenton_picture(); local gx = GEAR_X[TIER[cap] or 5]
    if p then D.image(p, X + x * S, Y + y * S, w * S, h * S, A.fade(C.white, AL), { (gx + 0.5) / 1024, 864.5 / 1024, (gx + 255.5) / 1024, 1023.5 / 1024 }) end
end
local function fish(cell, x, y, w, h) -- the whole 416 x 112 species cell, as the original card
    local p = cell and species_picture()
    if not p then return end
    local x0, y0 = (cell % 4) * 416, (cell // 4) * 112
    D.image(p, X + x * S, Y + y * S, w * S, h * S, A.fade(C.white, AL), { (x0 + 0.5) / 2048, (y0 + 0.5) / 1024, (x0 + 415.5) / 2048, (y0 + 111.5) / 1024 })
end
local function badge(i, x, y, w, h)
    local p = M.picture()
    if not (p and i) then return end
    local x0, y0 = 200 * (i // 3), 320 + 52 * (i % 3)
    D.image(p, X + x * S, Y + y * S, w * S, h * S, A.fade(C.white, AL), { (x0 + 0.5) / 1024, (y0 + 0.5) / 512, (x0 + 189.5) / 1024, (y0 + 47.5) / 512 })
end
local function disc(name, cx, cy, d, c) art(name, cx - d / 2, cy - d / 2, d, d, c) end
-- the green wallet baked into the original sale art (ui_art.png, 720-755 x 214-248), untinted: the cash cue of cards 09 and 11
local WALLET_UV = { 719.5 / 1024, 213.5 / 512, 756.5 / 1024, 249.5 / 512 }
local function wallet(x, y, w, h)
    local p = M.picture()
    if p then D.image(p, X + x * S, Y + y * S, w * S, h * S, A.fade(C.white, AL), WALLET_UV) end
end

-- A name in at most two lines of 22 (contract cards): one line if it fits at 18 or more, else split at the space that balances the lines.
local function name_lines(name, em, maxw)
    local _, w = size_of(name, em, maxw * 4)
    if w <= maxw then return { name } end
    local best, bestd = nil, 1e9
    for i = 1, #name do
        if string.sub(name, i, i) == " " then local d = math.abs(i - (#name - i)); if d < bestd then best, bestd = i, d end end
    end
    if not best then return { name } end
    return { string.sub(name, 1, best - 1), string.sub(name, best + 1) }
end

local SALE_UV = { 0.5 / 1024, 0.5 / 512, 799.5 / 1024, 304.5 / 512 } -- the original FISH SOLD surface (ui_art.png 0,0 800 x 305), unchanged
-- merchant_ui_whole.png "neutral" / "clean": the same surface already composited with the approved Neutralise layer, so a card draws ONE background and a fade
-- can never uncover the baked wallet or title (two layers fading together let a * (1 - a) of them through). "neutral": the whole layer (non-sale cards, their
-- heading drawn on top); "clean": only its wallet patch (08, 09: FISH SOLD stays). 07 keeps the original surface with its wallet.
local function bg_picture() return A.whole_picture() end

-- what one card costs in sprites, worked out once (text is one sprite a letter)
local function cost(c)
    local n = 1
    local k = c.kind
    if k ~= "07" and k ~= "08" and k ~= "09" then n = n + 2 elseif k ~= "07" then n = n + 1 end
    for _, t in ipairs(c.texts or {}) do n = n + glyphs(t) end
    return n + (c.extra or 0)
end

-- ---- the cards -----------------------------------------------------------------------------------------------------------------------------------------------
local HEAD = { ["00"] = "head_00", ["01"] = "head_01", ["02"] = "head_02", ["03"] = "head_03", ["04"] = "head_04", ["05"] = "head_05", ["06"] = "head_06",
    ["10A"] = "head_10A", ["10B"] = "head_10B", ["11"] = "head_11" }

-- Texts and sizes of a card, once per card (and again if the font or scale changes).
local function prepare(c)
    c.texts, c.extra = {}, 0
    local up = string.upper
    local function add(t) c.texts[#c.texts + 1] = t; return t end
    local k = c.kind
    if k == "00" then
        add("ВМЕСТИМОСТЬ УВЕЛИЧЕНА ДО"); add(c.to .. " РЫБ"); add("-" .. money(c.price)); add(c.source == "WALLET" and "WALLET" or "БАНКОВСКИЙ СЧЁТ"); c.extra = 2
    elseif k == "01" or k == "02" or k == "03" or k == "04" then
        c.lines = name_lines(up(c.species or "?"), 22, 172)
        for _, l in ipairs(c.lines) do add(l) end
        if k == "01" then add(c.need .. " FISH REQUIRED"); if c.min then add("МИНИМУМ " .. c.min .. " EACH") end
        elseif k == "02" then add((c.got) .. " / " .. c.need); add(c.n .. " DELIVERED"); c.extra = 7
        elseif k == "03" then add(c.need .. " / " .. c.need .. " FISH"); c.extra = 6 end
        c.extra = c.extra + 2
    elseif k == "05" then add(c.to .. "-FISH UPGRADE"); add(money(c.price)); add("More funds required."); c.extra = 1
    elseif k == "06" then add("ЛИМИТ ХРАНЕНИЯ"); add(c.cap .. " FISH"); add("Top upgrade owned."); c.extra = 1
    elseif k == "10A" or k == "10B" then
        add(up(c.subject or "ПЛАТЁЖ")); add(up(c.value or "")); add(c.helper or (k == "10A" and "Awaiting confirmation." or "Payment unsuccessful.")); c.extra = c.gear and 1 or (c.art and 2) or 3 -- gear, fish + badge, or the ringed glyph
    elseif k == "11" then add("WALLET & BUCKME"); add("Not enough room for"); add("the full payout."); c.extra = 5
    else -- 07 08 09
        if c.single then
            c.lines = name_lines(up(c.species), 24.8, 137 + 36)
            for _, l in ipairs(c.lines) do add(l) end
            c.extra = 1 + (c.art and 1 or 0) + (c.badge and 1 or 0)
        else add("СМЕШАННЫЙ УЛОВ"); add(c.species_n .. " ВИДОВ"); add(tostring(c.count)); add("РЫБ") end
        if k == "09" then add("CASH"); add("BUCKME"); add("+" .. money(c.cash)); add("+" .. money(c.buckme)); add("+" .. money(c.total)); c.extra = c.extra + 4
        else add("x" .. c.count); add("+" .. money(c.total)) end
        if k == "08" and c.route ~= "total" then add(c.route == "bank" and "БАНКОВСКИЙ СЧЁТ" or "BUCKME"); c.extra = c.extra + 2 end
        if c.test then add("TEST") end
    end
    c.cost = cost(c)
end

local function draw(c)
    local k = c.kind
    local bg = k ~= "07" and bg_picture() or nil
    if bg then -- one clean background
        D.image(bg, X, Y, 375 * S, 143 * S, A.fade(C.white, AL), A.whole_uv((k == "08" or k == "09") and "clean" or "neutral"))
        if k ~= "08" and k ~= "09" then art(HEAD[k], 36, 4.5, 254, 32) end
    else
        local p = M.picture()
        D.image(p, X, Y, 375 * S, 143 * S, A.fade(C.white, AL), SALE_UV)
        if k == "08" or k == "09" then -- fallback without merchant_ui_whole.png: the neutraliser's wallet patch (644,179)-(736,256) at (322, 89.5), 46 x 38.5
            if A.picture() then D.image(A.picture(), X + 322 * S, Y + 89.5 * S, 46 * S, 38.5 * S, A.fade(C.white, AL), A.uv("neutral", 644, 179, 92, 77)) end
        elseif k ~= "07" then
            art("neutral", 0, 0, 375, 143)
            art(HEAD[k], 36, 4.5, 254, 32)
        end
    end
    local lx = 186
    if k == "00" then
        gear(c.to, 30, 50, 131, 82)
        text(c.texts[1], lx, 52, 17, C.label, "left", 174, 14)
        text(c.texts[2], lx, 76, 32, C.green, "left", 174, 24)
        local dw = width(c.texts[3], 20, 120, 16)
        text(c.texts[3], lx, 111.5, 20, C.debit, "left", 120, 16)
        disc("disc", lx + dw + 7, 111.5 + 0.15 * 20 + 7, 4, C.light)
        text(c.texts[4], lx + dw + 13, 113, 16.5, C.light, "left", 174 - dw - 13, 12)
        return
    end
    if k == "05" or k == "06" then
        gear(k == "05" and c.to or c.cap, 30, 50, 131, 82)
        text(c.texts[1], lx, 52, 17, C.label, "left", 174, 13)
        text(c.texts[2], lx, 75, 29, k == "05" and C.debit or C.info, "left", 174, 22)
        text(c.texts[3], lx, 110, 18.5, C.helper, "left", 174, 14)
        return
    end
    if k == "10A" or k == "10B" then
        if c.gear then gear(c.gear, 30, 50, 131, 82) elseif c.art then fish(c.art, 30.65, 60, 129.03, 34.74); badge(c.badge, 53, 106.65, 89, 22.48)
        else
            local tone = k == "10A" and C.pending or C.failed
            disc("disc", 95, 91, 64, C.bm_disc); disc("ring", 95, 91, 64, tone)
            disc(k == "10A" and "glyph_pending" or "glyph_failed", 95, 91, 36, tone)
        end
        text(c.texts[1], lx, 52, 17, C.label, "left", 174, 13)
        text(c.texts[2], lx, 75, 29, k == "10A" and C.pending or C.failed, "left", 174, 18)
        text(c.texts[3], lx, 110, 18.5, C.helper, "left", 174, 14)
        return
    end
    if k == "11" then
        disc("disc", 65, 91, 56, C.bm_disc); disc("ring", 65, 91, 56, C.credit)
        disc("disc", 127, 91, 56, C.bm_disc); disc("ring", 127, 91, 56, C.bm_glyph)
        disc("glyph_buckme", 127, 91, 34, C.bm_glyph)
        wallet(65 - 15, 91 - 14.6, 30, 29.2) -- the wallet of the original sale art, in the left disc
        text(c.texts[1], lx, 53.5, 22, C.debit, "left", 174, 16)
        text(c.texts[2], lx, 87, 18.5, C.helper, "left", 174, 14)
        text(c.texts[3], lx, 109, 18.5, C.helper, "left", 174, 14)
        return
    end
    if k == "01" or k == "02" or k == "03" or k == "04" then
        fish(c.art, 30.65, 60, 129.03, 34.74)
        badge(c.badge, 53, 106.65, 89, 22.48)
        local two = #c.lines > 1
        local em = two and 22 or 22
        text(c.lines[1], lx, 52, em, C.light, "left", 172, 18)
        if two then text(c.lines[2], lx, 52 + 22.4, em, C.light, "left", 172, 18) end
        if k == "01" then
            if c.min then
                text(c.texts[#c.lines + 1], lx, 100.4, 20, C.green, "left", 172, 15)
                text(c.texts[#c.lines + 2], lx, 121, 14, C.debit, "left", 172, 11)
            else text(c.texts[#c.lines + 1], lx, 109.3, 23.5, C.green, "left", 172, 16) end
        elseif k == "02" then
            local cw = width(c.texts[#c.lines + 1], 20, 90, 15)
            text(c.texts[#c.lines + 1], lx, 101.5, 20, C.info, "left", 90, 15)
            rect(lx + cw + 7, 103.5, 1, 15, C.rule)
            text(c.texts[#c.lines + 2], lx + cw + 15, 103.5, 17, C.second, "left", 172 - cw - 15, 12)
            A.rail(X + lx * S, Y + 124 * S, 170 * S, 6 * S, c.got / c.need, A.fade(C.rail, AL), A.fade(C.info, AL), S)
        elseif k == "03" then
            text(c.texts[#c.lines + 1], lx, 101.5, 20, C.green, "left", 172, 15)
            A.rail(X + lx * S, Y + 124 * S, 170 * S, 6 * S, 1, A.fade(C.rail, AL), A.fade(C.green, AL), S)
        end
        return
    end
    -- the sale cards: the original surface; species, quantity and money in the right lane
    local t = c.texts
    local nl = c.single and #c.lines or 0
    if c.single then
        fish(c.art, 30.65, 60, 129.03, 34.74)
        badge(c.badge, 53, 106.65, 89, 22.48)
    else
        text(t[3], 95.16, 62, 40, C.white, "center", 120, 24)
        text(t[4], 95.16, 104, 14, C.second, "center", 100, 11)
    end
    if k == "09" then
        -- first row: quantity and species (or the mixed catch), the total on the right; then the two parts, each with its account
        local first = c.single and ((c.count) .. " x " .. t[1] .. (nl > 1 and (" " .. t[2]) or "")) or ("MIXED CATCH x" .. c.count)
        local tw = width(t[#t - (c.test and 1 or 0)], 22, 90, 16)
        text(first, lx, 48 + 2, 20, C.light, "left", 172 - tw - 6, 13)
        text(t[#t - (c.test and 1 or 0)], 358, 48 + 2, 22, C.credit, "right", 90, 16)
        rect(lx, 75, 172, 1, C.rule)
        local base_i = c.single and nl or 4
        wallet(lx, 84, 18, 17.5)
        text(t[base_i + 1], lx + 23, 83.5 + 1, 17, C.light, "left", 60, 13)
        text(t[base_i + 3], 358, 83.5, 20, C.credit, "right", 100, 14)
        art("glyph_buckme", lx - 1, 112.5, 18, 18, C.bm_glyph)
        text(t[base_i + 2], lx + 23, 114.5 + 1, 17, C.light, "left", 60, 13)
        text(t[base_i + 4], 358, 114.5, 20, C.credit, "right", 100, 14)
    else
        local qi = c.single and nl + 1 or 5
        local qty, amt = t[qi], t[qi + 1]
        if c.single then
            if nl == 1 then text(t[1], lx, 51, 24.8, C.white, "left", 173, 17)
            else text(t[1], lx, 44, 20, C.white, "left", 173, 15); text(t[2], lx, 65, 20, C.white, "left", 173, 15) end
        else
            text(t[1], lx, 48, 24.8, C.white, "left", 173, 17)
            text(t[2], lx, 74, 15, C.second, "left", 173, 11)
        end
        local bank = k == "08"
        local row_y = bank and 96 or 93
        local q_em, a_em = bank and 26 or 28, bank and 27.5 or 31.45
        local qw = width(qty, q_em, 50, 18)
        text(qty, lx, row_y, q_em, C.white, "left", 50, 18)
        rect(lx + qw + 10, row_y + 3, 1.4, 24, { 190, 186, 192, 1 })
        text(amt, 323, row_y, a_em, C.credit, "right", 323 - (lx + qw + 21), 18)
        if bank and c.route ~= "total" then
            if nl < 2 and c.single then text(t[qi + 2], lx, 79, 16, c.route == "bank" and C.second or C.bm_label, "left", 137, 12) end
            disc("disc", 346, 109.2, 30, C.bm_disc)
            if c.route == "bank" then text("$", 346, 101, 16, C.second, "center", 20, 12)
            else disc("glyph_buckme", 346, 109.2, 22, C.bm_glyph) end
        end
    end
    if c.test then text("TEST", 171, 13.3, 12, C.test, "left", 40, 9) end
end

-- What a card really costs: its own draw counted piece by piece (merchant_ui_art.count, as the kit counts), at full opacity. The estimate only if counting fails.
local function measure(c)
    local al = AL; AL = 1
    local n = A.count(function() draw(c) end, function(d) D = d end)
    AL = al
    c.cost = n or cost(c)
end
local function ready(c)
    if c.prepared then return true end
    if not (M.picture() and A.picture()) then return false, "art not loaded" end -- counted with every picture there, as it will be drawn
    bg_picture(); kenton_picture(); species_picture()
    local ok, why = pcall(prepare, c)
    if not ok then return false, why end
    measure(c); c.prepared = true
    return true
end

-- The most any card may cost (pieces). The merchant menus keep this much free in every frame they draw, so a card is never held back by a menu (test_v110_ui R1-R3
-- measure the largest real cards: long names, two-line names, mixed catches, the largest amounts). A card above it still shows: need() tells the menus.
M.MAX_COST = 80
-- The pieces the card on screen, or the next one, needs this frame (0: none). Read by the menus before they draw.
function M.need()
    local c = current or queue[1]
    if not (c and D and A) then return 0 end
    if not ready(c) then return M.MAX_COST end
    return c.cost or M.MAX_COST
end

-- ---- every frame, last ---------------------------------------------------------------------------------------------------------------------------------------
function M.draw(dt)
    if not (D and A) then return end
    local step = tonumber(dt) or 0
    if step < 0 or step > 0.25 then step = 1 / 60 end
    if not current then
        if gap_left > 0 then gap_left = gap_left - step; return end
        if #queue == 0 then return end
        current = table.remove(queue, 1)
    end
    local c = current
    -- waits, its time stopped: the FISH CAUGHT card owns the slot, or the art is not there yet
    if M.caught_active() then if waiting_logged ~= "caught" then waiting_logged = "caught"; say("MERCHANT CARD | " .. c.kind .. " waits: FISH CAUGHT is shown") end return end
    if not (M.picture() and A.picture()) then
        say("MERCHANT CARD | " .. c.kind .. " not shown: ui_art.png or merchant_ui.png is missing (no plain text instead; the game shows its own money)")
        current = nil; return
    end
    local s, right, top = A.place(D.width())
    X = right - math.floor(48 * s + 0.5) - math.floor(375 * s + 0.5) -- the approved anchor, rounded once (as the merchant menus' right edge)
    Y = top + math.floor(130 * s + 0.5)
    S = math.floor(375 * s + 0.5) / 375
    local font = type(D.font_source) == "function" and D.font_source() or "x"
    if font ~= fit_font or S ~= fit_s then fits = {}; fit_n = 0; fit_font = font; fit_s = S; c.prepared = false end
    if not c.prepared then
        local ok, why = ready(c)
        if not ok then say("MERCHANT CARD | " .. c.kind .. " could not be laid out and is dropped: " .. tostring(why)); current = nil; return end
    end
    local used = type(D.count) == "function" and D.count() or 0
    local cap = (type(D.GAME) == "table" and D.GAME.max_per_frame) or 360
    if used + c.cost > cap - RESERVE then -- no room in this frame: wait (time stopped) rather than lose a piece of what is under it
        if waiting_logged ~= "room" then waiting_logged = "room"; say(string.format("MERCHANT CARD | %s waits for room (%d used + %d > %d)", c.kind, used, c.cost, cap - RESERVE)) end
        c.room_wait = (c.room_wait or 0) + step
        if c.room_wait > ROOM_WAIT_MAX then
            say(string.format("MERCHANT CARD | %s dropped: no room for %d s (%d used + %d > %d); the next card may show", c.kind, ROOM_WAIT_MAX, used, c.cost, cap - RESERVE))
            waiting_logged = nil; current = nil; gap_left = GAP
        end
        return
    end
    waiting_logged = nil
    c.t = c.t + step
    if c.t >= c.dur then current = nil; gap_left = GAP; return end
    local a = math.min(1, c.t / c.fin) * math.min(1, (c.dur - c.t) / c.fout)
    if a <= 0 then return end
    AL = a
    local sale = c.kind == "07" or c.kind == "08" or c.kind == "09"
    if not sale and c.t < c.fin then X = X + 8 * S * (1 - c.t / c.fin) end -- eases in from 8 design units to the right, then stays
    local ok, why = pcall(draw, c)
    if not ok then say("MERCHANT CARD | " .. c.kind .. " drawing failed and the card is dropped: " .. tostring(why)); current = nil end
end

return M
