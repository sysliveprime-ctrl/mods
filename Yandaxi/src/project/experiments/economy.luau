-- SIM-01. All inputs are hypothetical passenger kilometres, never pickup or ETA.
local M = {}
local chance = {0, 0.05, 0.15, 0.30, 0.50}

function M.rating(history)
    if not history then return 1 end
    assert(history >= 1 and history <= 5)
    return 0.7 + 0.4 * (math.min(history, 4) - 1) / 3
end

-- A false boarding fee denotes beta 8. In "all" mode both multipliers
-- also apply to tips. Compare the two rules before any rounding.
function M.pay(boarding, km, tariff, rating, tip, all)
    if not boarding then return (if tariff == 1 then 24 else 32) + tip end
    local raw = boarding + 8 * km + (if all then tip else 0)
    -- Absorb binary error at a half-dollar tie (45 * 0.7 is just below 31.5).
    local guaranteed = math.max(8, math.round(raw * tariff * rating + 1e-12))
    return guaranteed + (if all then 0 else tip)
end

-- Enumerate the finite tip lottery, including zero. 'success' is conditional
-- on the 10% request, including the driver's willingness to accept it.
function M.lottery(stars, rule, success)
    local p = chance[stars] or 0
    if not stars then return {[0]=1} end -- no telemetry
    if rule == "beta" then return {[0]=1-p, [2]=p} end
    assert(rule == "multiply" or rule == "guarantee")
    local urgent = 0.1 * success
    local paid = if rule == "guarantee" then 1 else p
    local weights = {[0]=(1-urgent)*(1-p) + urgent*(1-paid)}
    for tip = 1, 10 do
        weights[tip] = (weights[tip] or 0) + (1-urgent)*p/10
        for multiplier = 3, 10 do
            local bonus = tip * multiplier
            weights[bonus] = (weights[bonus] or 0) + urgent*paid/80
        end
    end
    return weights
end

function M.expect(weights, value)
    local mean, mass = 0, 0
    for tip, weight in weights do
        mean += weight * (if value then value(tip) else tip)
        mass += weight
    end
    assert(math.abs(mass - 1) < 1e-10)
    return mean
end

return M
