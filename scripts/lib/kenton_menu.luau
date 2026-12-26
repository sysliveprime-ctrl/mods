-- Copyright (c) 2026 LikesMod. All rights reserved. Part of Fishing Reimagined, licensed only under the LikesMod Licence in LICENSE.txt: no redistribution, modification, rebranding, commercial use or reuse of this code without written permission from LikesMod.
--!strict
-- Kenton's interaction list (v1.1.0 "The Merchant Update").
-- Three rows in the game's own vertical list menu (the kind a fridge or a cupboard opens), through the
-- list helper fishing_list_menu.luau (VISE's list_menu_helpers.luau, MIT, with LikesMod's recovery changes).
--   SELL FISH             -> hands over to the existing SELL FISH panel (fish_selling.luau). Nothing about selling changes.
--                            Greyed while there is no fish to sell.
--   KENTON'S CONTRACTS    -> the contracts screen (kenton_panels.luau). Greyed when it could not be loaded.
--   UPGRADES              -> the inventory upgrades screen. Greyed when it could not be loaded.
-- No prices, no fish and no money are touched here. If the list cannot open for any reason, open() returns false and the
-- caller opens the SELL FISH panel directly, exactly as v1.0.1 does.
local M = {}

M.ROWS = { "ПРОДАТЬ РЫБУ", "KENTON'S CONTRACTS", "УЛУЧШЕНИЯ" }
M.PICKS = { "sell", "contracts", "upgrades" }
M.GREYED = { "НЕТ РЫБЫ ДЛЯ ПРОДАЖИ", "KENTON'S CONTRACTS ARE NOT AVAILABLE", "УЛУЧШЕНИЯ НЕДОСТУПНЫ" }

local cfg = {}
local LM = nil
local tried = false
local opened = false
local away = 0 -- ticks in a row without natives while the list is open
local unsettled = false -- logged: the list could not be taken away yet
local NEEDS = { "open", "update", "close", "is_open", "settle" }
local AWAY_TICKS = 10
local last_notice = -10
local clock = 0

local function say(s)
    if cfg.log then pcall(cfg.log, "[kenton_menu] " .. s) end
end

local function natives_ready()
    return vise ~= nil and vise.native ~= nil and vise.native.available() == true
end

local function module()
    if not tried then
        tried = true
        local ok, m = pcall(require, "fishing_list_menu")
        local good = ok and type(m) == "table"
        for _, name in ipairs(NEEDS) do good = good and type(m[name]) == "function" end
        if good then LM = m else say("list menu helper unavailable: the SELL FISH panel opens directly") end
    end
    return LM
end

function M.configure(opts)
    cfg = opts or {}
    -- Loaded here, while the script loads, so the helper's own unload clean-up is registered like every other module's.
    if module() then say("v1.1.0: Kenton list module loaded (SELL FISH | KENTON'S CONTRACTS | UPGRADES)") end
end

-- Call every tick while the list is not open. The helper keeps a record of a list or labels it could not take back (a native failed, a
-- loading screen, a script reload) and tries again here. Returns false while the list may still be on screen: until then the caller
-- shows neither the prompt nor the SELL FISH panel.
function M.settle()
    local lm = module()
    if lm == nil then return true end
    local ok, done = pcall(lm.settle)
    done = ok and done == true
    if done == unsettled then
        unsettled = not done
        say(done and "the list is closed now" or "the list could not be closed yet; trying again")
    end
    return done
end

local function release()
    local lm = module()
    if lm ~= nil then pcall(lm.close) end
end

-- cfg.can(row): may this row be picked right now? Without it only SELL FISH can.
local function can(row)
    if not cfg.can then return row == 1 end
    local ok, yes = pcall(cfg.can, M.PICKS[row])
    return ok and yes == true
end
local function rows()
    local out = {}
    for i, text in ipairs(M.ROWS) do out[i] = { text = text, enabled = can(i) } end
    return out
end

-- true when the list is open. false + reason: the caller falls back to the SELL FISH panel.
function M.open()
    local lm = module()
    if lm == nil then return false, "no list helper" end
    local ok, a, b = pcall(lm.open, rows(), { highlight = (can(1) or not can(2)) and 1 or 2 })
    if not ok then say("list open raised: " .. tostring(a)); release(); return false, tostring(a) end
    if a ~= true then say("list refused: " .. tostring(b)); release(); return false, tostring(b) end
    opened = true; away = 0
    say("opened: SELL FISH | KENTON'S CONTRACTS | UPGRADES")
    return true, nil
end

local function notice(row)
    if clock - last_notice < 1.0 then return end
    last_notice = clock
    local text = M.GREYED[row]
    if cfg.notice and text then pcall(cfg.notice, text, 2) end
end

-- Call every tick while the menu is open. Returns "sell" | "contracts" | "upgrades" (that row was picked; the list is closed), "closed" (B, or the list ended
-- itself or natives went away), "failed" (the list stopped working and was taken away: the caller opens the SELL FISH panel directly) or nil (still open).
function M.update(dt)
    clock = clock + (dt or 0)
    if not opened then return nil end
    local lm = module()
    if lm == nil then opened = false; return "failed" end
    if not natives_ready() then -- a loading screen, not a fault: the list is closed once natives are back, and works again later
        away = away + 1
        if away < AWAY_TICKS then return nil end
        M.close("natives are away"); return "closed"
    end
    away = 0
    local ok, ev, row = pcall(lm.update)
    if not ok then say("list update raised: " .. tostring(ev)); M.close("update error"); return "failed" end
    if ev == "failed" then say("the buttons cannot be read"); opened = false; return "failed" end
    if ev == "picked" then
        if M.PICKS[row] and can(row) then opened = false; return M.PICKS[row] end
        -- A greyed row the game let through anyway: say so and put the list back with the same row highlighted.
        notice(row or 2)
        local okr, reopened = pcall(lm.open, rows(), { highlight = row or 2 })
        if not (okr and reopened == true) then M.close("the list did not open again"); return "failed" end
        return nil
    elseif ev == "blocked" then
        notice(row or 2)
        return nil
    elseif ev == "back" then
        opened = false; return "closed"
    end
    local okq, isopen = pcall(lm.is_open)
    if not okq or type(isopen) ~= "boolean" then M.close("its state cannot be read"); return "failed" end
    if not isopen then opened = false; return "closed" end
    return nil
end

function M.is_open() return opened end

function M.close(why)
    if not opened then return end
    opened = false
    release()
    if why then say("closed: " .. why) end
end

return M
