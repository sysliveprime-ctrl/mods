-- Copyright (c) 2026 LikesMod. All rights reserved. Part of Fishing Reimagined, licensed only under the LikesMod Licence in LICENSE.txt: no redistribution, modification, rebranding, commercial use or reuse of this code without written permission from LikesMod.
-- The two screens behind Kenton's list: KENTON'S CONTRACTS and INVENTORY UPGRADES. v1.1.0 "The Merchant Update", owner-approved Stage 1 and Stage 2 designs (Revision 5).
-- Screen and buttons only: what may happen is decided in fish_contracts.luau, fish_capacity.luau and kenton_money.luau, exactly as before this redesign. The confirmations,
-- the arming delay, the checks made again at the moment of an action and every business call are unchanged; what changed is what is drawn and how outcomes are shown:
-- confirmed outcomes go to the merchant cards (merchant_cards.luau), reasons and restrictions are shown inside the screen, routine payment checks are not shown at all.
--
-- Drawn with the kit (o.draw), the button pictures (o.glyphs), the species atlas, fishing_ui/kenton_panels.png (banners, branding, equipment, check, lock) and
-- fishing_ui/merchant_ui.png (frames, tabs, controls; merchant_ui_art.luau). Texts are measured once and rebuilt only when something changed (and the prices once a second,
-- because what can be bought follows the balance). The game shows at most 360 script sprites a frame; the tests count the fullest screens offline. Neither the real count nor
-- the frame rate has been measured in the game.
local M = {}

local o = {}                -- what the script provides (kenton_shop.luau)
local D, G, A, Cards = nil, nil, nil, nil
local page = nil            -- nil | "contracts" | "upgrades"
local tab, sel = 1, 1
local confirm = nil         -- { kind, title, facts, note, row, yes }: a question waiting for CONFIRM or CANCEL
local view = nil            -- what the current screen shows, built from the modules' answers
local seen_rows, seen_rev, seen_cap, seen_wait, seen_problem, seen_pad = nil, nil, nil, nil, nil, nil
local clock, armed_at, balance_at = 0, 0, 0
local msg = nil             -- { text, colour, until }: a reason shown inside the screen for a few seconds
local pic, tried = nil, false
local ARM_SECONDS = 0.45    -- how long after opening, and after asking for confirmation, the accept button starts to count
local PER_PAGE = 3
local press_n = 0           -- presses, so two refusals of the same thing are two cards
local inflight = {}         -- payment id -> what this session asked for (upgrade / collection), until its outcome is known (its failure card names it)
local collecting = {}       -- contract id -> "auto" | "explicit": a collection this session started

-- kenton_panels.png (1024 x 1024): banners, branding, check, lock, equipment
local AT = 1024
local function uv(x, y, w, h) return { (x + 0.5) / AT, (y + 0.5) / AT, (x + w - 0.5) / AT, (y + h - 0.5) / AT } end
local UV = { title_upgrades = uv(0, 480, 1024, 112), title_contracts = uv(0, 592, 686, 88), check = uv(696, 592, 96, 96), lock = uv(800, 592, 48, 56),
    slogan = uv(0, 808, 300, 48), credit = uv(304, 808, 392, 48) }
local GEAR = { [2] = uv(0, 864, 256, 160), [3] = uv(256, 864, 256, 160), [4] = uv(512, 864, 256, 160), [5] = uv(768, 864, 256, 160) } -- by capacity tier

local K = {} -- colours (Stage 2 section 3)
local function colours()
    local h = A.hex
    K = { text = h("#F7F7FC"), second = h("#C5C9D2"), accent = h("#78E8FA"), green = h("#88EF85"), money = h("#FFA465"), nomatch = h("#FFC267"), fail = h("#FF686D"),
        rail = h("#4A4855"), tab_off = h("#B6B6C1"), label = h("#BDC3D0"), rule = h("#484953"), helper = h("#D3D5E0"), slogan = h("#88EF85"), credit = h("#96D9FC"),
        sep = h("#6A6873"), muted = h("#B5B4BE"), white = { 255, 255, 255, 1 }, dim = { 255, 255, 255, 0.58 }, locked = { 205, 203, 215, 0.82 } }
    K.rarity = { Common = h("#ACB8C6"), Uncommon = h("#43E6A0"), Rare = h("#39BAFF"), ["Very rare"] = h("#D16AFF"), Legendary = h("#FFD05A"), Exclusive = h("#FFD05A"),
        Unclassified = h("#85919D") }
end
local BADGE = { Common = 0, Uncommon = 1, Rare = 2, ["Very rare"] = 3, Legendary = 4, Unclassified = 5 } -- the rarity badges of ui_art.png

function M.configure(opts)
    o = opts; D = opts.draw; G = opts.glyphs; Cards = opts.cards
    if type(D) ~= "table" or type(D.image) ~= "function" or type(D.picture) ~= "function" or type(D.text) ~= "function" then return false end
    local ok, m = pcall(require, "merchant_ui_art")
    if not ok or type(m) ~= "table" then return false end
    A = m; A.configure(D, o.log); colours()
    return true
end
function M.page() return page end
function M.confirming() return confirm ~= nil end
function M.selection() return tab, sel end

local function arm() armed_at = clock + ARM_SECONDS end
local function ask(q) confirm = q; view = nil; arm() end
-- a reason or restriction: inside the screen while it is open (and in vise.log); a short notice when no screen is open to show it
local function tell(text, colour)
    if not text then return end
    o.log("KENTON | " .. tostring(text))
    -- walking away closes the screen: that one is always a notice, as before
    if page and text ~= "СЛИШКОМ ДАЛЕКО ОТ КЕНТОНА" then msg = { text = tostring(text), colour = colour, until_t = clock + 4 }; view = nil else o.notice(text, 4) end
end
local function card(ev)
    if Cards and Cards.emit then local ok = pcall(Cards.emit, ev); if ok then return end end
    o.log("KENTON | card not available: " .. tostring(ev.kind))
end
local function next_press() press_n = press_n + 1; return press_n end
-- A refusal card (05, 06, 11) for the same thing again within a few seconds is not queued again: one press shows it, mashing does not stack copies.
local last_refusal, last_refusal_t = nil, -10
local function refusal(ev, what)
    if last_refusal == what and clock - last_refusal_t < 4 then o.log("KENTON | " .. ev.kind .. " card already shown"); return end
    last_refusal, last_refusal_t = what, clock
    ev.key = ev.kind .. "|" .. next_press()
    card(ev)
end

function M.open(name)
    page, tab, sel, confirm, view, msg = name, 1, 1, nil, nil, nil
    if name == "contracts" then
        o.contracts.opened()
        if #o.contracts.list(1) == 0 and #o.contracts.list(2) > 0 then tab = 2 end
    else
        sel = math.max(1, (o.capacity.next_index() or #o.capacity.TIERS) - 1)
    end
    arm()
    return true
end
function M.close() page, confirm, view, msg = nil, nil, nil, nil end

-- Asked again at the moment something is done, not only now and then: is the player still at Kenton's, and may anything be paid or handed over?
local function refused()
    if o.near and not o.near() then return "СЛИШКОМ ДАЛЕКО ОТ КЕНТОНА" end
    return o.contracts.waiting()
end
-- Why nothing may be done now, split in two: a routine check of a payment that is going through (not shown: nothing is wrong, the actions wait),
-- or a real restriction with its own words (shown).
local function hold_state()
    local why = o.contracts.waiting()
    if not why then return nil, nil end
    local routine = o.money_flow and o.money_flow.paying and o.money_flow.paying() == true
    return why, (not routine) and why or nil
end

-- ---- what the screens show -----------------------------------------------------------------------------------------------------------------------------------
local up = string.upper
local function rarity_of(c, info)
    if c.ex then return "ЭКСКАЛЮЗИВ", K.rarity.Exclusive end
    return up(info.rarity or "Unclassified"), K.rarity[info.rarity or "Unclassified"] or K.rarity.Unclassified
end
-- One contract row. Readiness is a display calculation only: D delivered, N needed, H eligible fish held (the contract's own species and weight rules),
-- U = what a delivery would take now, A = D + U. Nothing here changes a contract.
local function contract_row(c, active, hold)
    local Kc = o.contracts
    local info = o.species_info(c.sp)
    local D_, N_ = c.got, c.need
    local fit = Kc.fitting(c)
    local H_ = #fit
    local U_ = math.min(H_, N_ - D_)
    -- Mirror plan's cheapest eligible fish, including earlier deliveries. No writes or payment calls.
    -- A hold only changes availability. The offer stays at its listed value until accepted.
    local quoted = c
    if c.st == "active" and U_ > 0 and D_ + U_ == N_ then
        local value = c.value
        for i = 1, U_ do value = value + fit[i].price end
        quoted = { list = c.list, value = value }
    end
    local amount, over = Kc.reward(quoted)
    local row = { id = c.id, st = c.st, name = up(c.sp), art = info.art, need = N_, got = D_, held = H_, take = U_, reward = o.money(amount), bonus = over and "+10% SALE VALUE" or string.format("+%d%%", c.bonus),
        min = c.min and ("МИН " .. o.format_weight(c.min) .. " EACH") or nil }
    row.rarity, row.rcolour = rarity_of(c, info)
    if c.st == "owed" then
        row.count, row.part, row.full = string.format("%d / %d FISH", N_, N_), 1, true
        if not hold then row.status, row.scolour, row.tick = "НАГРАДА ГОТОВА", K.green, true end -- never while a payment is being checked or held
    elseif active then
        local A_ = D_ + U_
        row.active = true
        row.count, row.part, row.full = string.format("%d / %d", A_, N_), A_ / N_, A_ >= N_
        -- Enough fish is not the same as a delivery that can be made now: READY TO DELIVER only when nothing holds deliveries and the contract's own plan
        -- (read only) would hand them in. Otherwise the true count stays and the row says the delivery waits; it returns to READY by itself (the view is rebuilt
        -- when the hold or the contracts change). The hold's reason, when it is a genuine warning, is in the branding row as before.
        if A_ >= N_ then
            if not hold and Kc.plan(c.id) then row.status, row.scolour = "ГОТОВО К ДОСТАВКЕ", K.green
            else row.status, row.scolour, row.on_hold = "ДОСТАВКА ПРИОСТАНОВЛЕНА", K.nomatch, true end
        elseif H_ > 0 then row.status, row.scolour = "В ПРОЦЕССЕ", K.second
        else row.status, row.scolour = "НЕТ ПОДХОДЯЩЕЙ РЫБЫ", K.nomatch end
        -- two runs with a drawn dot between them (the game font is only known to have ASCII). With no eligible fish there is no breakdown: the count is D / N
        -- and the status says no matching fish (03_State_and_layout_checklist, D3 H0 N20).
        if H_ > 0 then
            row.facts = { string.format("%d DELIVERED", D_), string.format("%d ELIGIBLE HELD", H_) }
            row.facts_short = { row.facts[1], string.format("%d HELD", H_) }
        end
    else
        row.count, row.part = string.format("%d / %d FISH", D_, N_), 0
        if H_ > 0 then row.status, row.scolour = string.format("%d IN STOCK", math.min(H_, N_)), K.second end
    end
    return row
end

local function build()
    local v = { rows = {} }
    local hold, shown_hold = hold_state()
    v.hold, v.hold_text = hold, shown_hold
    if page == "contracts" then
        local Kc = o.contracts
        v.problem = Kc.problem()
        v.countdown = Kc.countdown()
        local list = v.problem and {} or Kc.list(tab)
        sel = math.max(1, math.min(sel, #list))
        v.count = #list
        local first = (sel - 1) // PER_PAGE * PER_PAGE
        for i = 1, math.min(PER_PAGE, #list - first) do v.rows[i] = contract_row(list[first + i], tab == 2, hold) end
        v.on = sel - first
        v.pages = #list > PER_PAGE and string.format("%d / %d", sel, #list) or nil
        v.item = list[sel]
        v.done = not v.problem and Kc.all_done()
        local action = nil
        if v.item and not hold then
            local r = v.rows[v.on]
            if v.item.st == "offer" then action = "ПРИНЯТЬ"
            elseif v.item.st == "owed" then action = "СОБРАТЬ"
            elseif r and r.take > 0 and Kc.plan(v.item.id) then action = "ДОСТАВИТЬ"
            elseif v.item.min and Kc.has_species(v.item) and r and r.held == 0 and Kc.without_weight(v.item.id) then action = "ОТКАЗАТЬСЯ" end
        end
        v.action = action
        if confirm then v.footer = { { "ПОДТВЕРДИТЬ", "sell" }, { "ОТМЕНА", "back" } }
        else
            v.footer = {}
            if #list > 1 then v.footer[#v.footer + 1] = { "ВЫБРАТЬ", "select" } end
            v.footer[#v.footer + 1] = { "ВКЛАДКИ", "tabs" }
            if action then v.footer[#v.footer + 1] = { action, "sell" } end
            v.footer[#v.footer + 1] = { "НАЗАД", "back" }
        end
    else
        local C = o.capacity
        local cap, fish = C.capacity(), o.fish_count()
        v.problem = C.locked()
        local blocked = v.problem ~= nil or hold ~= nil
        v.fish, v.cap = fish, cap
        v.part = cap > 0 and math.min(1, fish / cap) or 0
        v.full = fish >= cap
        v.max = C.next_index() == nil and not v.problem
        for i = 2, #C.TIERS do
            local t, st = C.TIERS[i], C.status(i)
            local row = { gear = i, st = st, cap = t.cap }
            if st ~= "owned" then
                row.price = o.money(t.price)
                if st == "locked" then row.note, row.ncolour = "ЗАБЛОКИРОВАНО", K.muted
                elseif blocked then row.note, row.ncolour = "НЕ СЕЙЧАС", K.muted -- a hold or a problem: the reason is in the summary band or the branding row
                else
                    local src, _, why = o.source(t.price)
                    row.can = src ~= nil or why == "НЕДОСТАТОЧНО ДЕНЕГ" -- Purchase stays for verified insufficient funds (the press shows card 05)
                    if src then row.note, row.ncolour = "ДОСТУПНО", K.accent
                    elseif why == "НЕДОСТАТОЧНО ДЕНЕГ" then row.note, row.ncolour = "НЕДОСТАТОЧНО ДЕНЕГ", K.nomatch -- a positive answer, never an unreadable balance
                    else row.note, row.ncolour = "БАЛАНС НЕИЗВЕСТЕН", K.muted end -- never shown as insufficient
                end
            end
            v.rows[i - 1] = row
        end
        v.on = sel
        v.can = C.status(sel + 1) == "next" and not blocked and v.rows[sel] and v.rows[sel].can
        if confirm then v.footer = { { "ПОДТВЕРДИТЬ", "sell" }, { "ОТМЕНА", "back" } }
        else
            v.footer = { { "ВЫБРАТЬ", "select" } }
            if v.can then v.footer[#v.footer + 1] = { "КУПИТЬ", "sell" } end
            v.footer[#v.footer + 1] = { "НАЗАД", "back" }
        end
    end
    return v
end

-- ---- outcomes -> cards (presentation only: the payment and contract modules decide them) ---------------------------------------------------------------------------
local function failed_card(text) return type(text) == "string" and string.sub(text, 1, 14) == "ОПЛАТА НЕ ПРОШЛА" end
local function contract_snapshot(id)
    local c = o.contracts.get(id)
    if not c then return nil end
    local info = o.species_info(c.sp)
    return { species = c.sp, art = info.art, badge = BADGE[info.rarity or "Unclassified"] or 5, need = c.need, got = c.got }
end

-- Native money popups use the right edge. Move the panel on the payment frame,
-- keep the lane through verification, then ease it back. No change to native HUD or cards.
local hud_until = 0
local function hud_time()
    if vise.perf and type(vise.perf.now_ms) == "function" then
        local ok, ms = pcall(vise.perf.now_ms)
        if ok and type(ms) == "number" then return ms / 1000 end
    end
    return clock
end
local function reserve_hud()
    hud_until = hud_time() + 5
end
local function hud_offset()
    if hud_until == 0 then return 0 end
    local now = hud_time()
    if o.money_flow and o.money_flow.paying and o.money_flow.paying() then hud_until = now + 5 end
    local left = hud_until - now
    if left <= 0 then hud_until = 0; return 0 end
    local t = math.min(1, left / 0.24)
    return 256 * t * t * (3 - 2 * t)
end

local function collect(id, how)
    local Kc = o.contracts
    local snap = contract_snapshot(id)
    local state, text, t = Kc.collect(id)
    if state == "done" or state == "pending" then reserve_hud() end
    if state == "done" then
        if how == "explicit" and snap then card({ kind = "04", key = (t and t.id) or id, group = t and t.id, species = snap.species, art = snap.art, badge = snap.badge }) end
    elseif state == "pending" then
        collecting[id] = how -- its outcome comes later (M.contract_settled); checking it is routine and not shown
        if t and t.id then inflight[t.id] = { what = "contract", id = id, snap = snap } end
    elseif text == "ВАШ КОШЕЛЁК И BUCKME ПОЛНЫ" then refusal({ kind = "11" }, "11|" .. id)
    elseif failed_card(text) and snap then card({ kind = "10B", key = "10B|" .. next_press(), subject = "НАГРАДА ЗА КОНТРАКТ", value = snap.species, art = snap.art, badge = snap.badge })
    else tell(text, K.nomatch) end
end

local function press_upgrade()
    local C = o.capacity
    if C.next_index() == nil and not C.locked() then -- at the top already: the explanation, on this distinct request only
        refusal({ kind = "06", cap = C.capacity() }, "06"); return
    end
    local offer, why = C.offer(o.money_flow, sel + 1)
    if not offer then
        if why == "НЕДОСТАТОЧНО ДЕНЕГ" then refusal({ kind = "05", to = C.TIERS[sel + 1].cap, price = C.TIERS[sel + 1].price }, "05|" .. (sel + 1))
        else tell(why, K.nomatch) end
        return
    end
    local where = offer.bucket == "WALLET" and "КОШЕЛЬКА" or "БАНКОВСКОГО СЧЁТА"
    ask({ kind = "upgrade", title = string.format("КУПИТЬ ХРАНИЛИЩЕ НА %d РЫБ?", offer.to), source = "ОТ " .. where, offer = offer, yes = function()
        local state, text, t = C.buy(o.money_flow, offer)
        if state == "done" or state == "pending" then reserve_hud() end
        if state == "done" then card({ kind = "00", key = (t and t.id) or ("up" .. next_press()), group = t and t.id, to = offer.to, price = offer.price, source = offer.bucket })
        elseif state == "pending" then if t and t.id then inflight[t.id] = { what = "upgrade", offer = offer } end
        elseif text == "НЕДОСТАТОЧНО ДЕНЕГ" then refusal({ kind = "05", to = offer.to, price = offer.price }, "05|" .. offer.index)
        elseif failed_card(text) then card({ kind = "10B", key = "10B|" .. next_press(), subject = "УЛУЧШЕНИЕ ХРАНИЛИЩА", value = offer.to .. " РЫБ", gear = offer.to })
        else tell(text, K.nomatch) end
    end })
end

local function press_contract()
    local Kc = o.contracts
    local c = view and view.item
    if Kc.problem() then tell(Kc.problem(), K.nomatch); return end
    local _, shown = hold_state()
    if shown then tell(shown, K.nomatch); return end
    if not c or not view.action then return end -- nothing to do here: no action is offered, so none is taken
    local id = c.id
    local row = view.rows[view.on]
    if c.st == "offer" then
        ask({ kind = "accept", title = "ПРИНЯТЬ ЭТОТ КОНТРАКТ?", row = row, facts = { { "ТРЕБУЕТСЯ", string.format("%d РЫБ", c.need) .. (c.min and (", " .. row.min) or ""), K.text },
            { "ИТОГОВАЯ НАГРАДА", row.reward, K.money } }, note = "Принятые контракты остаются активными до завершения.", yes = function()
            local ok, why = Kc.accept(id)
            if ok then
                local snap = contract_snapshot(id)
                if snap then card({ kind = "01", key = id .. "|accepted", species = snap.species, art = snap.art, badge = snap.badge, need = snap.need, min = c.min and o.format_weight(c.min) or nil }) end
            else tell(why, K.nomatch) end
        end })
    elseif c.st == "owed" then collect(id, "explicit")
    else
        local plan, why = Kc.plan(id)
        if not plan then
            -- fish of the species are there, but none counts for the minimum weight: the contract can go on without it
            local t = c.min and Kc.has_species(c) and #Kc.fitting(c) == 0 and Kc.without_weight(id)
            if t then
                ask({ kind = "waive", title = "УБРАТЬ МИНИМАЛЬНЫЙ ВЕС?", row = row, facts = { { "ТЕКУЩАЯ НАГРАДА", row.reward, K.text }, { "НОВАЯ НАГРАДА", o.money(t.reward), K.money } },
                    note = "Delivered fish still count. The bonus drops by 15 points.", yes = function()
                    local ok, reason = Kc.drop_weight(t)
                    tell(ok and "МИНИМАЛЬНЫЙ ВЕС УБРАН" or reason, ok and K.green or K.nomatch)
                end })
            else tell(why, K.nomatch) end
            return
        end
        local after = c.got + plan.n
        local last_one = after >= c.need
        ask({ kind = "deliver", title = string.format("DELIVER %d FISH?", plan.n), row = row,
            facts = { { "УЖЕ ДОСТАВЛЕНО", string.format("%d / %d РЫБ", c.got, c.need), K.text }, { "ПОСЛЕ ДОСТАВКИ", string.format("%d / %d РЫБ", after, c.need), last_one and K.green or K.accent } },
            note = last_one and "Delivery will complete the contract. Fish cannot be returned." or "Delivered fish cannot be returned.", yes = function()
            local snap = contract_snapshot(id)
            local ok, state = Kc.deliver(plan)
            if not ok then tell(state, K.nomatch); return end
            local now = o.contracts.get(id)
            if state == "owed" then
                if snap then card({ kind = "03", key = id .. "|completed", group = id, species = snap.species, art = snap.art, badge = snap.badge, need = snap.need }) end
                collect(id, "auto") -- the reward is collected at once, as before; the completion card is all the player is told about it
            elseif snap then
                card({ kind = "02", key = id .. "|" .. tostring(now and now.got or after), group = id, species = snap.species, art = snap.art, badge = snap.badge, n = plan.n, got = now and now.got or after, need = snap.need })
            end
        end })
    end
end

-- A payment this session started was settled later (kenton_money tells its owner; kenton_shop passes it on). Display only.
function M.upgrade_settled(t, paid, live)
    if type(t) ~= "table" or t.what ~= "upgrade" or not live then return end -- a loaded save's history is never announced again
    local mine = inflight[t.id]; inflight[t.id] = nil
    local tier = nil
    for i, x in ipairs(o.capacity.TIERS) do if x.cap == t.to then tier = i end end
    if paid then reserve_hud() end
    if paid and tier and t.delta == -o.capacity.TIERS[tier].price and (t.bucket == "WALLET" or t.bucket == "BANK") then
        card({ kind = "00", key = t.id, group = t.id, to = t.to, price = -t.delta, source = t.bucket })
    elseif paid == false and mine then
        card({ kind = "10B", key = t.id, group = t.id, subject = "УЛУЧШЕНИЕ ХРАНИЛИЩА", value = tostring(t.to) .. " РЫБ", gear = t.to })
    end
end
function M.contract_settled(paid, t)
    if type(t) ~= "table" then return end
    local how = t.contract and collecting[t.contract] or nil
    if t.contract then collecting[t.contract] = nil end
    inflight[t.id or ""] = nil
    local snap = t.contract and contract_snapshot(t.contract) or nil
    if paid then
        reserve_hud()
        if how == "explicit" and snap then card({ kind = "04", key = t.id, group = t.id, species = snap.species, art = snap.art, badge = snap.badge }) end
    elseif snap then -- a definite failure: the reward stays ready to collect
        card({ kind = "10B", key = t.id, group = t.id, subject = "НАГРАДА ЗА КОНТРАКТ", value = snap.species, art = snap.art, badge = snap.badge })
    end
end
-- One call per tick with the new presses { up, dn, left, right, lb, rb, mark, accept, back }. Returns false when the player leaves.
function M.tick(dt, inp)
    clock = clock + dt
    if not page then return false end
    if clock >= balance_at then
        balance_at = clock + 1
        if page == "upgrades" and not confirm then view = nil end -- what can be bought follows the balance
    end
    if msg and clock >= msg.until_t then msg = nil; view = nil end
    local Kc = o.contracts
    local rows, rev, cap, wait, problem, pad = o.rows(), Kc.revision, o.capacity.capacity(), Kc.waiting(), Kc.problem(), o.on_pad()
    if rows ~= seen_rows or rev ~= seen_rev or cap ~= seen_cap or wait ~= seen_wait or problem ~= seen_problem or pad ~= seen_pad then
        seen_rows, seen_rev, seen_cap, seen_wait, seen_problem, seen_pad = rows, rev, cap, wait, problem, pad
        view = nil
    end
    if not view then view = build() end
    if confirm then
        if inp.back then confirm = nil; view = nil; armed_at = clock + 0.15
        elseif inp.accept and clock >= armed_at then
            local yes = confirm.yes
            confirm = nil; view = nil; arm()
            local no = refused()
            if no then
                local routine = o.money_flow and o.money_flow.paying and o.money_flow.paying() == true
                if not routine then tell(no, K.nomatch) end
            else yes() end
        end
        return true
    end
    if inp.back then return false end
    local n = page == "contracts" and view.count or #view.rows
    if inp.up and n > 1 then sel = (sel - 2) % n + 1; view = nil
    elseif inp.dn and n > 1 then sel = sel % n + 1; view = nil
    elseif page == "contracts" and (inp.left or inp.right or inp.lb or inp.rb or inp.mark) then
        local want = (inp.left or inp.lb) and 1 or (inp.right or inp.rb) and 2 or 3 - tab
        if want ~= tab then tab, sel, view = want, 1, nil end
    elseif inp.accept and clock >= armed_at then
        if o.near and not o.near() then tell("СЛИШКОМ ДАЛЕКО ОТ КЕНТОНА", K.nomatch)
        elseif page == "contracts" then press_contract() else press_upgrade() end
        view = nil
    end
    return true
end

-- ---- drawing -------------------------------------------------------------------------------------------------------------------------------------------------
local X, Y, S = 0, 0, 1
local last_lod = 0
local fits, fit_n, fit_font, fit_scale = {}, 0, nil, nil
-- the kit text size for a design em size, made smaller (to min_em, then squeezed only as a last resort) to stay within maxw design units; and the width it takes
local function fit(t, em, maxw, min_em)
    local key = em .. ":" .. (maxw or 0) .. ":" .. (min_em or 0) .. ":" .. t
    local f = fits[key]
    if f then return f[1], f[2] end
    local e = em
    local size = D.cap_size(0.7 * e * S, "condensed")
    local w = D.measure(t, size, "condensed") / S
    if maxw then
        while w > maxw and e > (min_em or em) do
            e = math.max(min_em or em, e - 1); size = D.cap_size(0.7 * e * S, "condensed"); w = D.measure(t, size, "condensed") / S
        end
        if w > maxw and w > 0 then size = size * maxw / w; w = maxw end
    end
    if fit_n > 500 then fits = {}; fit_n = 0 end
    fits[key] = { size, w }; fit_n = fit_n + 1
    return size, w
end
-- text with its capitals centred on design y
local function text(t, x, cy, em, c, align, maxw, min_em)
    local size = fit(t, em, maxw, min_em)
    D.text(t, X + x * S, Y + (cy - 0.35 * em) * S, { size = size, face = "condensed", align = align or "left", capline = true, color = c })
end
local function width(t, em, maxw, min_em) local _, w = fit(t, em, maxw, min_em); return w end
local function image(name, x, y, w, h, c) D.image(pic, X + x * S, Y + y * S, w * S, h * S, c, name) end
local function rect(x, y, w, h, c) D.rect(X + x * S, Y + y * S, math.max(w * S, 1), math.max(h * S, 1), c) end
local function frame(name, x, y, w, h, c) A.frame(name, X + x * S, Y + y * S, w * S, h * S, S, c) end
local function art(name, x, y, w, h, c) A.image(name, X + x * S, Y + y * S, w * S, h * S, c) end
local function rail(x, y, w, h, part, c) A.rail(X + x * S, Y + y * S, w * S, h * S, part, K.rail, c, S, true) end

-- The species: its own outline in the inventory's atlas (FISH_BOX), fitted undistorted into the approved 119 x 60 box, so a long mackerel and a deep parrotfish
-- both show their body (Stage 2 section 4; the transparent padding of the cell is left out)
local spic, stried = nil, false
local function fish(i, cx, cy, maxw, maxh)
    if not stried then stried = true; local ok, p = pcall(D.picture, A.SPECIES_FILE, A.SPECIES_KEY); spic = ok and p or nil end
    local uvf, w, h = A.fish_fit(i, maxw, maxh)
    if not (spic and uvf) then return end
    D.image(spic, X + (cx - w / 2) * S, Y + (cy - h / 2) * S, w * S, h * S, K.white, uvf)
end

-- The control strip: one device family at a time, unavailable actions already left out. Glyph and label centred as a pair in each slot.
local SLOTS = { key = { 136.5, 110.5, 147.5, 122.5 }, pad = { 122.5, 144.5, 135.5, 114.5 } }
local glyph_cost, glyph_ver = {}, 0 -- pieces each control glyph took when it was drawn (keycap art, a pad picture or a labelled box); bumped on a change
local function controls(list)
    art("controls", 0, 506.5, 544, 47)
    local pad = o.on_pad()
    local n = #list
    local widths = {}
    if n == 4 then widths = pad and SLOTS.pad or SLOTS.key
    else for i = 1, n do widths[i] = (520 - (n - 1)) / n end end
    G.use_keycap_art(true)
    local x = 12
    for i, it in ipairs(list) do
        local slot = widths[i]
        local label, act = it[1], it[2]
        local gh = pad and (act == "select" and 29 or act == "tabs" and 21 or 25) or 23
        local ids
        if pad then
            if act == "tabs" then ids = { "LB", "RB" } else local a = G.action(act); ids = { a and a.pad or "A" } end
        else
            local a = G.action(act == "tabs" and "fish" or act); ids = { a and a.key or act }
        end
        local gw = 0
        for j, id in ipairs(ids) do local w = G.size(id, gh * S, pad and "pad" or "keyboard"); gw = gw + w / S + (j > 1 and 4 or 0) end
        local lw = width(label, 20, slot - gw - 9 - 8, 15)
        local left = x + (slot - (gw + 9 + lw)) / 2
        local gx = left
        for j, id in ipairs(ids) do
            local gk = (pad and "pad:" or "key:") .. tostring(id)
            local w
            if D.counting then -- a dry run (the sprite budget): the glyph's pieces as measured when it was last really drawn (12 before that: a keycap and its label)
                D.n = D.n + (glyph_cost[gk] or 12); w = G.size(id, gh * S, pad and "pad" or "keyboard")
            else
                local before = type(D.count) == "function" and D.count() or nil
                w = G.draw(id, X + gx * S, Y + (530 - gh / 2) * S, gh * S, { device = pad and "pad" or "keyboard" })
                if before then
                    local n = math.max(0, D.count() - before)
                    if glyph_cost[gk] ~= n then glyph_cost[gk] = n; glyph_ver = glyph_ver + 1 end -- counts made with the old value are made again
                end
            end
            gx = gx + w / S + 4
        end
        text(label, left + gw + 9, 530, 20, K.text, "left", slot - gw - 9 - 8, 15)
        x = x + slot
        if i < n then rect(x, 519.5, 1, 21, K.sep); x = x + 1 end
    end
    G.use_keycap_art(false)
end

-- branding, or (for a few seconds, or while a real restriction lasts) the reason something cannot be done, in the same row
local function branding(v)
    local note = (msg and msg.text) or v.hold_text
    if note then
        text(note, 272, 472, 17, (msg and msg.colour) or K.nomatch, "center", 500, 12)
        return
    end
    image(UV.slogan, 26, 460, 150, 24, K.slogan)
    image(UV.credit, 322, 460, 196, 24, K.credit)
    if v.pages then text(v.pages, 249, 472, 17, K.second, "center", 130, 13) end
end

-- ---- Stage 2: KENTON'S CONTRACTS -----------------------------------------------------------------------------------------------------------------------------
-- lod: how much of the approved detail a row keeps when the frame's sprite budget needs room (0 = everything). Chosen per frame by draw_contracts from exact counts.
--   1  the breakdown uses its short form ("3 DELIVERED . 4 HELD", Stage 2 section 4) on every row
--   2  rows that are not selected leave the breakdown out (their count and rail still show the progress; the selected row keeps it)
--   3  ... and their bonus line        4  ... and their rarity label        5  ... and a status under the rail beside a minimum
--   6  ... and any other status (NO MATCHING FISH, DELIVERY ON HOLD ...): the count and rail still show the progress, the selected row says why
--   7  ... and READY TO DELIVER (their count is green and their rail full and green: ready shows; the selected row says it)
-- Only while a card is waiting or shown and finds no room otherwise (a few seconds; then the usual level returns), so that no card can be held back by the menu:
--   8  ... and their minimum weight        9  ... and their reward
-- Never left out: the frame, species picture and name, the count and rail, and everything on the selected row (and up to level 7 a required minimum and the reward).
-- The game draws text one piece a letter from its own font (ui_kit_draw), so the letters themselves cannot be made cheaper: these levels are the room.
local LOD_MAX, LOD_CARD = 7, 9
local function contract_card(r, y, on, lod)
    lod = lod or 0
    local trim = not on and lod or 0
    frame(on and "selected" or "card", 12, y, 520, 106)
    fish(r.art, 79.5, y + 43, 119, 60)
    if trim < 4 then text(r.rarity, 79.5, y + 76 + 8.5, 17, r.rcolour, "center", 133, 12) end
    -- the money first: its lane decides how wide the middle may be
    local rw = math.max(104, math.ceil(math.max(width(r.reward, 27), width(r.bonus, 20)) * 1.04))
    if rw > 130 then rw = math.max(104, math.ceil(math.max(width(r.reward, 27, 130, 22), width(r.bonus, 20, 130, 17)) * 1.04)) end
    local lane = 359 - rw
    local railw = math.min(245, lane)
    if trim < 9 then text(r.reward, 515, y + 26 + 13.5, 27, K.money, "right", rw, 22) end
    if trim < 3 then text(r.bonus, 515, y + 60 + 10, 20, K.green, "right", rw, 17) end
    if r.active then
        text(r.name, 146, y + 9 + 11.5, 23, K.text, "left", lane, 20)
        text(r.count, 146, y + 35 + 10.5, 21, r.full and K.green or K.accent, "left", 90, 16)
        local keep = trim < 6 or (trim < 7 and r.status == "ГОТОВО К ДОСТАВКЕ")
        local companion = (trim < 8 and r.min) or (keep and r.status) or nil
        local ccol = (companion == r.min) and K.money or r.scolour
        if companion then text(companion, 146 + railw, y + 35 + 10.5, 17, ccol, "right", railw - width(r.count, 21, 90, 16) - 3, 12) end
        if r.facts and trim < 2 then
            local facts = (lod < 1 and width(r.facts[1], 17) + 14 + width(r.facts[2], 17) <= railw) and r.facts or r.facts_short
            local w1 = width(facts[1], 17, railw / 2, 13)
            text(facts[1], 146, y + 57 + 8.5, 17, K.second, "left", railw / 2, 13)
            art("disc", 146 + w1 + 5, y + 57 + 8.5 - 2, 4, 4, K.second)
            text(facts[2], 146 + w1 + 14, y + 57 + 8.5, 17, K.second, "left", railw - w1 - 14, 13)
        elseif r.min and r.status and not r.facts and keep then
            -- no breakdown (no eligible fish): the status takes the spare line above the rail (Stage 2 section 4)
            text(r.status, 146, y + 57 + 8.5, 17, r.scolour, "left", railw, 12)
        end
        rail(146, y + 80.5, railw, 8, r.part, r.full and K.green or K.accent)
        -- a minimum, a status and a breakdown: the minimum is the companion, the status moves beneath the rail (Stage 2 section 4: the expanded stack)
        if r.min and r.status and r.facts and (trim < 5 or (trim < 7 and r.status == "ГОТОВО К ДОСТАВКЕ")) then text(r.status, 146, y + 91.5 + 5, 14, r.scolour, "left", railw, 11) end
    else
        text(r.name, 146, y + 17.5 + 11.5, 23, K.text, "left", lane, 20)
        local cw = width(r.count, 21, 140, 16)
        text(r.count, 146, y + 50 + 10.5, 21, on and K.accent or K.text, "left", 140, 16)
        local companion = r.status or r.min
        if r.min and r.status and r.st == "offer" then companion = r.min end
        if trim >= 8 and companion == r.min then companion = nil end
        if companion then
            local ccol = (companion == r.min) and K.money or r.scolour
            local right = 146 + railw
            if r.tick then
                local tw = width(companion, 17, railw - cw - 30, 12)
                art("glyph_check", right - tw - 20, y + 50 + 1.5, 17, 17, K.green)
            end
            text(companion, right, y + 50 + 10.5, 17, ccol, "right", railw - cw - (r.tick and 24 or 3), 12)
        end
        rail(146, y + 80.5, railw, 8, r.part, r.full and K.green or K.accent)
    end
end

local function clipboard(x, y, c) -- 64 x 64 line art
    rect(x + 14, y + 10, 36, 2.5, c); rect(x + 14, y + 10, 2.5, 46, c); rect(x + 47.5, y + 10, 2.5, 46, c); rect(x + 14, y + 53.5, 36, 2.5, c)
    rect(x + 24, y + 5, 16, 9, c)
    rect(x + 22, y + 25, 4, 2.5, c); rect(x + 30, y + 25, 12, 2.5, c)
    rect(x + 22, y + 34, 4, 2.5, c); rect(x + 30, y + 34, 12, 2.5, c)
    rect(x + 22, y + 43, 4, 2.5, c); rect(x + 30, y + 43, 12, 2.5, c)
end

local function well_message(lines)
    frame("card", 12, 117.5, 520, 330)
    for _, l in ipairs(lines) do text(l[1], 272, l[2], l[3], l[4], "center", 480, l[5] or 14) end
end

local draw_contracts
-- The level of detail this frame: the least trimming whose exact count (a dry run of the whole screen) fits what the frame has left after keeping room for a card:
-- the larger of merchant_cards.MAX_COST and what the card on screen or next actually needs. So the menu never pushes a card out, and the menu does not change
-- when a card appears or goes. Counts are kept per view, device family and inline message.
local function choose_lod(v)
    local used, limit = A.frame_room()
    local need = 0
    if o.cards and type(o.cards.need) == "function" then need = tonumber(o.cards.need()) or 0 end
    local reserve = math.max((o.cards and tonumber(o.cards.MAX_COST)) or 0, need)
    v.costs = v.costs or {}
    local key0 = (o.on_pad() and "p" or "k") .. glyph_ver .. ((msg and msg.text) or "")
    local function cost(lod)
        local key = key0 .. "|" .. lod
        local n = v.costs[key]
        if not n then
            n = A.count(function() draw_contracts(v, lod) end, function(d) D = d end) or math.huge
            v.costs[key] = n
        end
        return n
    end
    -- usually: room for the largest card at all times, so nothing moves when one arrives
    local room = limit - used - reserve
    for lod = 0, LOD_MAX do local n = cost(lod); if n <= room then return lod, n, room end end
    -- a card is waiting or shown and that reserve cannot be kept: room for exactly that card, down to level 9 if needed (only while it lasts)
    if need > 0 then
        room = limit - used - need
        for lod = 0, LOD_CARD do local n = cost(lod); if n <= room then return lod, n, room end end
        return LOD_CARD, cost(LOD_CARD), room
    end
    return LOD_MAX, cost(LOD_MAX), room
end
M.choose_lod = function() if view and page == "contracts" then return choose_lod(view) end end -- for the tests
M.lod_costs = function() -- for the tests: the exact count of the current contracts screen at each level, and the level drawn last
    if not (view and page == "contracts") then return nil end
    local t = {}
    for lod = 0, LOD_CARD do t[lod + 1] = A.count(function() draw_contracts(view, lod) end, function(d) D = d end) end
    return t, last_lod
end

function draw_contracts(v, lod)
    frame("body", 0, 55.5, 544, 441)
    image(UV.title_contracts, 0, 0, 544, 69.78)
    art(tab == 1 and "tab_on" or "tab", 12, 71.5, 256.5, 37)
    art(tab == 2 and "tab_on" or "tab", 275.5, 71.5, 256.5, 37)
    text("ДОСТУПНО", 140.25, 90, 21, tab == 1 and K.accent or K.tab_off, "center", 230, 16)
    text("АКТИВЕН", 403.75, 90, 21, tab == 2 and K.accent or K.tab_off, "center", 230, 16)
    if confirm then
        local r = confirm.row or v.rows[v.on]
        if r then contract_card(r, 117.5, true) end
        frame("card", 12, 229.5, 520, 218)
        text(confirm.title, 33, 257.1 + 17.36, 28, K.text, "left", 478, 20)
        rect(33, 307.9, 478, 1, K.rule); rect(33, 384.9, 478, 1, K.rule); rect(272, 307.9, 1, 77, K.rule)
        for i, f in ipairs(confirm.facts or {}) do
            local fx = i == 1 and 33 or 296
            text(f[1], fx, 321.4 + 7, 17, K.label, "left", 226, 12)
            text(f[2], fx, 344.4 + 12.5, 25, f[3], "left", 226, 16)
        end
        text(confirm.note, 33, 400.9 + 9.5, 19, K.helper, "left", 478, 13)
    elseif v.problem then
        well_message({ { "КОНТРАКТЫ НЕДОСТУПНЫ", 288.1 + 17.36, 28, K.nomatch }, { v.problem, 333.9 + 13, 20, K.helper } })
    elseif v.done then
        frame("card", 12, 117.5, 520, 330)
        image(UV.check, 240, 150, 64, 64, K.green)
        text("ВСЕ КОНТРАКТЫ ВЫПОЛНЕНЫ", 272, 245, 28, K.green, "center", 480, 18)
        text("Kenton has no new orders at the moment.", 272, 280, 20, K.helper, "center", 480, 14)
        text("СЛЕДУЮЩИЙ РЕЛИЗ КОНТРАКТОВ", 272, 330, 19, K.text, "center", 480, 14)
        text(v.countdown, 272, 380, 44, K.accent, "center", 480, 24)
    elseif #v.rows == 0 then
        frame("card", 12, 117.5, 520, 330)
        if tab == 2 then
            clipboard(240, 205.1, K.accent)
            text("НЕТ АКТИВНЫХ КОНТРАКТОВ", 272, 288.1 + 17.36, 28, K.text, "center", 480, 18)
            local a, b, c = "Choose a contract in ", "ДОСТУПНО", " to get started."
            local wa, wb, wc = width(a, 20), width(b, 20), width(c, 20)
            local x0 = 272 - (wa + wb + wc) / 2
            text(a, x0, 333.9 + 13, 20, K.helper, "left"); text(b, x0 + wa, 333.9 + 13, 20, K.accent, "left"); text(c, x0 + wa + wb, 333.9 + 13, 20, K.helper, "left")
        else
            text("НЕТ КОНТРАКТОВ В ЭТОМ ОБНОВЛЕНИИ", 272, 288.1 + 17.36, 28, K.text, "center", 480, 18)
            text("СЛЕДУЮЩИЙ РЕЛИЗ ЧЕРЕЗ " .. v.countdown, 272, 333.9 + 13, 20, K.accent, "center", 480, 14)
        end
    else
        for i, r in ipairs(v.rows) do contract_card(r, 117.5 + (i - 1) * 112, i == v.on, lod) end
    end
    branding(v)
    controls(v.footer)
end

-- ---- Stage 1: INVENTORY UPGRADES -----------------------------------------------------------------------------------------------------------------------------
local function draw_upgrades(v)
    frame("body", 0, 55.5, 544, 441)
    image(UV.title_upgrades, 0, 0, 544, 59.5)
    -- the summary band: stock, then the rail, or the question / the top reached / why nothing can be bought
    local lw = width("СКЛАД", 22)
    text("СКЛАД", 21, 86.5, 22, K.text, "left")
    local stock = string.format("%d / %d FISH", v.fish, v.cap)
    local sw = width(stock, 25, 150, 18)
    text(stock, 21 + lw + 10, 86.5, 25, K.money, "left", 150, 18)
    local right_room = 523 - (21 + lw + 10 + sw) - 12
    if confirm then text(confirm.title, 523, 86.5, 22, K.text, "right", right_room, 16)
    elseif v.max then text("ДОСТИГНУТ МАКСИМАЛЬНЫЙ ЛИМИТ", 523, 86.5, 21, K.green, "right", right_room, 15)
    elseif v.problem then text(v.problem, 523, 86.5, 18, K.nomatch, "right", right_room, 12)
    else rail(265, 82, 258, 9, v.part, v.full and K.money or K.accent) end
    for i, r in ipairs(v.rows) do
        local y = 117.5 + (i - 1) * 84
        local on = i == v.on
        local locked = r.st == "locked"
        frame(on and "selected" or "card", 12, y, 520, 78, locked and not on and K.locked or nil)
        image(GEAR[r.gear], 17, y + 2.75, 116, 72.5, locked and K.dim or nil)
        local fig = tostring(r.cap)
        local fw = width(fig, 33)
        local cy = y + 39
        text(fig, 148, cy, 33, locked and K.muted or K.text, "left")
        text("РЫБ", 148 + fw + 7, cy + 0.35 * 33 - 0.35 * 26 * 2 + 0.35 * 26, 26, locked and K.muted or K.text, "left")
        if r.st == "owned" then
            local ow = width("КУПЛЕНО", 21)
            image(UV.check, 514 - ow - 6 - 21, cy - 10.5, 21, 21, K.green)
            text("КУПЛЕНО", 514, cy, 21, K.green, "right")
        else
            local confirming = confirm and on
            text(r.price, 514, y + 25, 27, (r.can or confirming) and K.money or K.muted, "right", 200, 20)
            local note, ncol = r.note, r.ncolour
            if confirming then note, ncol = confirm.source, K.accent end
            local nw = width(note, 18, 230, 13)
            text(note, 514, y + 55, 18, ncol, "right", 230, 13)
            if locked and not confirming then image(UV.lock, 514 - nw - 5 - 9, y + 55 - 6, 9, 10.5, K.muted) end
        end
    end
    branding(v)
    controls(v.footer)
end

function M.draw()
    if not page then return end
    -- A press (move, tab, confirm, cancel) or a message ending drops the view in M.tick, which runs before this draw in the same frame. Build it again here,
    -- from the same answers, so that frame shows the new state instead of nothing (the flicker while scrolling). Display only: nothing is decided here.
    if not view then view = build() end
    if not view then return end
    if not tried then
        tried = true
        local ok, p = pcall(D.picture, "fishing_ui/kenton_panels.png", "fishing_kenton_panels_v110")
        pic = ok and p or nil
        o.log("АРТ ПАНЕЛЕЙ КЕНТОНА: " .. (pic and "loaded" or "unavailable"))
        A.picture()
    end
    if not pic then error("fishing_ui/kenton_panels.png is missing") end
    if not A.picture() then error("fishing_ui/merchant_ui.png is missing") end
    local s, right, top = A.place(D.width())
    S = s
    local font = D.font_source()
    if font ~= fit_font or S ~= fit_scale then fits = {}; fit_n = 0; fit_font = font; fit_scale = S end
    X = right - (592 + hud_offset()) * S
    Y = top + 298 * S
    if page == "contracts" then
        local lod = choose_lod(view)
        if lod ~= last_lod then last_lod = lod; if lod > 0 then o.log(string.format("KENTON PANELS | contracts drawn at detail level %d (sprite budget)", lod)) end end
        draw_contracts(view, lod)
    else draw_upgrades(view) end
end

return M
