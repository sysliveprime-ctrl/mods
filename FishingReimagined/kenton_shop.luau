-- Copyright (c) 2026 LikesMod. All rights reserved. Part of Fishing Reimagined, licensed only under the LikesMod Licence in LICENSE.txt: no redistribution, modification, rebranding, commercial use or reuse of this code without written permission from LikesMod.
-- Puts Kenton's contracts and upgrades together: payments, capacity, contracts and the two screens. v1.1.0 "The Merchant Update".
-- The main script and fish_selling.luau only talk to this module. If any part is missing or refuses, ready() is false, the two rows of Kenton's list say so, and
-- fishing, the inventory and SELL FISH go on. Payments (kenton_money.luau) are not a part of it: sales need them too, so the main script owns them.
local M = {}

local Money, Contracts, Panels, Capacity, Save = nil, nil, nil, nil, nil
local o = nil
local is_ready = false      -- every part is there and started
local attached = false      -- the records of a loaded save are in use
local broken = {}           -- part -> true: it raised an error in the background and is not called again until the next load

local function need(name, ok, m, functions)
    if not ok or type(m) ~= "table" then o.log("KENTON SHOP | " .. name .. " is missing"); return nil end
    for _, f in ipairs(functions) do
        if type(m[f]) ~= "function" then o.log("KENTON SHOP | " .. name .. " is incomplete (" .. f .. ")"); return nil end
    end
    return m
end

-- The in-game clock: the date as the game gives it, and the minutes of the day.
local function read(name)
    local ok, v = pcall(vise.native.call, name, "->i32")
    if ok and type(v) == "number" and v % 1 == 0 then return v end
    return nil
end
local function now()
    local h, m = read("CLOCK::GET_CLOCK_HOURS"), read("CLOCK::GET_CLOCK_MINUTES")
    if not h or not m or h < 0 or h > 23 or m < 0 or m > 59 then return nil end
    return { t = h * 60 + m, y = read("CLOCK::GET_CLOCK_YEAR"), m = read("CLOCK::GET_CLOCK_MONTH"), d = read("CLOCK::GET_CLOCK_DAY_OF_MONTH") }
end
local function natives() return vise.native ~= nil and vise.native.available() == true end

-- opts: log, notice, money, format_weight, draw, glyphs, on_pad, save (fish_save.luau), capacity (the module the script uses), payments (kenton_money.luau, ready to use),
-- economy, price (name, lb, pricing version), pricing (the version used now), rows, plan, apply, fish_count, weights_ok, bucket, near, species_info, species_art
function M.init(opts)
    o = opts; is_ready = false; attached = false
    Capacity, Save = opts.capacity, opts.save
    Money = need("kenton_money", opts.payments ~= nil, opts.payments, { "run", "owner", "hold", "text", "source", "stuck", "open" })
    local okC, mC = pcall(require, "fish_contracts")
    Contracts = need("fish_contracts", okC, mC, { "load", "unload", "tick", "save", "opened", "list", "get", "plan", "deliver", "collect", "accept", "problem", "waiting", "caught" })
    local okP, mP = pcall(require, "kenton_panels")
    Panels = need("kenton_panels", okP, mP, { "configure", "open", "close", "tick", "draw", "page" })
    if Money and Contracts and Contracts.owner then Money.owner("contract", Contracts.owner) end
    if not (Capacity and Save and Money and Contracts and Panels) then return false end
    -- v1.1.0 Stage 3: the merchant cards (the same module fish_selling.luau draws every frame). Without them outcomes are in vise.log only.
    local okK, mK = pcall(require, "merchant_cards")
    local Cards = okK and type(mK) == "table" and mK or nil
    if not Cards then opts.log("KENTON SHOP | merchant_cards.luau is missing: purchases and contracts are not announced on screen") end
    if not Panels.configure({ cards = Cards, draw = opts.draw, glyphs = opts.glyphs, on_pad = opts.on_pad, log = opts.log, notice = opts.notice, money = opts.money, format_weight = opts.format_weight, contracts = Contracts,
        capacity = Capacity, money_flow = Money, source = Money.source, rows = opts.rows, fish_count = opts.fish_count, species_info = opts.species_info, species_art = opts.species_art,
        hold = Money.hold, near = opts.near }) then
        opts.log("KENTON SHOP | the drawing kit is not available"); return false
    end
    -- Display only: the upgrade's owner tells of a payment that was settled after the button press (kenton_money.luau, the same call it makes for sales).
    -- The panels show the STORAGE UPGRADED card for a live, paid upgrade once. It is never inferred from the capacity, a balance or a press, and changes nothing.
    if type(Capacity.owner) == "table" and Capacity.owner.settled == nil and type(Panels.upgrade_settled) == "function" then
        Capacity.owner.settled = function(t, paid, live) pcall(Panels.upgrade_settled, t, paid, live) end
    end
    is_ready = true
    return true
end

-- The records of a save that was just loaded. Everything kept from the save before is dropped first.
function M.attach()
    M.detach()
    if not is_ready then return false end
    broken = {}
    local names = {}
    for name in pairs(o.economy) do names[#names + 1] = name end
    table.sort(names)
    local ok, why = pcall(function()
        Contracts.load({ log = o.log, save = Save, money = Money, species = o.economy, species_names = names, price = o.price, pricing = o.pricing, rows = o.rows, plan = o.plan, apply = o.apply,
            now = now, natives = natives, seed = Save.state().seed, weights_ok = o.weights_ok, bucket = o.bucket,
            paid = function(paid, t)
                -- v1.1.0 Stage 3: the game shows the money itself; no amounts are repeated. The panels show the right card (or none, see kenton_panels.luau).
                local r = t.receipt
                o.log(string.format("KENTON SHOP | contract reward %s | %s | %s%s", paid and "paid" or "НЕ ОПЛАЧЕНО", tostring(t.id), o.money(t.delta or 0),
                    paid and type(r) == "table" and string.format(" | cash %d | BuckMe %d", r.cash or 0, r.buckme or 0) or ""))
                local ok = type(Panels.contract_settled) == "function" and pcall(Panels.contract_settled, paid, t)
                if not ok and not paid then o.notice("CONTRACT PAYMENT FAILED: COLLECT IT AGAIN AT KENTON'S", 6) end
            end })
    end)
    attached = ok
    o.log(ok and "KENTON SHOP | contracts and upgrades ready" or "KENTON SHOP | could not start: " .. tostring(why))
    return ok
end
function M.detach()
    attached = false
    local okK, mK = pcall(require, "merchant_cards") -- cards of the save that is going away are never shown for the next one
    if okK and type(mK) == "table" and type(mK.clear) == "function" then pcall(mK.clear, "the save was unloaded") end
    if Contracts then Contracts.unload() end
    if Panels then Panels.close() end
end

function M.ready() return is_ready and attached and next(broken) == nil end

-- A fault in the background never reaches the rest of the mod: that part stops until the next load, its records stay as they are, and the screens close.
local function guarded(part, f, ...)
    if broken[part] then return end
    local ok, why = pcall(f, ...)
    if ok then return end
    broken[part] = true
    o.log("KENTON SHOP | " .. part .. " stopped working and is off until the next load: " .. tostring(why))
end
function M.caught(name, lb) if attached then guarded("contracts", Contracts.caught, name, lb) end end

-- Every tick, whether a screen is open or not.
function M.tick(dt)
    if not attached then return end
    if dt < 0 or dt > 0.25 then dt = 1 / 60 end
    guarded("contracts", Contracts.tick, dt, Panels.page() == "contracts")
end
function M.unload() if attached then guarded("contracts", Contracts.save) end end

function M.open(name) if not M.ready() then return false end return Panels.open(name) == true end
function M.page_tick(dt, inp) return M.ready() and Panels.tick(dt, inp) == true end
function M.draw() Panels.draw() end
function M.close() if Panels then Panels.close() end end

return M
