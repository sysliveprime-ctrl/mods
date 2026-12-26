--!strict
-- Offer terms and passenger names. Ride owns payment, ratings and the clock.
local City = {}
local NAMES = 12
local TIP_CHANCE = {0, 5, 15, 30, 50}
local MAX_TIP, MAX_RUSH_FACTOR = 10, 10
local CLASS: {[string]:number} = {economy=1, comfort=1.2, comfort_plus=1.5, business=2}

local function maxTip(urgent: boolean): number
    return MAX_TIP * (if urgent then MAX_RUSH_FACTOR else 1)
end
local complaints = {damage=true, speed=true, turn=true, damage_speed=true, damage_turn=true}

local function integer(x: number?, low: number, high: number): boolean
    return type(x) == "number" and x >= low and x <= high and x % 1 == 0
end

-- Ignore corrupt route measurements for both the fare and the deadline.
local function usable(meters: number?): boolean
    return type(meters) == "number" and meters > 0 and meters <= 30000
end

local function quote(tariff: string, rating: number?, tripMeters: number?, demand: number, experimental: boolean)
    if demand ~= 1.5 and demand ~= 2 and demand ~= 3 then demand = 1 end
    local class = CLASS[tariff] or 1
    if not experimental then
        return (if class == 1 then 24 else 32) * demand, 1, "fixed", demand, 1
    end
    -- No curve: reserve the equivalent of one km without applying reputation.
    local measured = tripMeters and usable(tripMeters)
    local fare = if measured and tripMeters then 28.60 + 18.20 * tripMeters / 1000 else 46.80
    local multiplier = 1
    if measured and rating and rating >= 1 and rating <= 5 then
        multiplier = 0.7 + 0.4 * (math.min(rating, 4) - 1) / 3
    end
    local raw = fare * class * multiplier * demand
    -- One rounding after all factors, compensating for binary error at $x.50.
    return math.round(raw + 1e-12), multiplier, if measured then "curve" else "fallback", demand, class
end

local function review(stars: number?, why: string?, rushWon: boolean?): string?
    if not stars or not integer(stars, 1, 5) then return nil end
    if rushWon then return "rush" end
    if why and complaints[why] then return why end
    if stars < 4 then return nil end
    return "great"
end

function City.new(random: ((number, number) -> number)?)
    local draw: (number, number) -> number = random or math.random
    local lastName: number? = nil
    local city = {quote=quote, review=review, maxTip=maxTip, usable=usable}

    local function roll(low: number, high: number): number?
        local ok, n = pcall(draw, low, high)
        if ok and integer(n, low, high) then return n end
        return nil
    end

    function city.customer(): number
        -- Skip the previous offer's name with one uniform draw.
        local previous = lastName
        local id = roll(1, if previous then NAMES - 1 else NAMES) or 1
        if previous and id >= previous then id += 1 end
        lastName = id
        return id
    end

    function city.tip(stars: number?, rushWon: boolean): number
        if not stars or not integer(stars, 2, 5) then return 0 end
        local chance = TIP_CHANCE[stars]
        if (roll(1, 100) or 101) > chance then return 0 end
        local tip = roll(1, MAX_TIP) or 0
        if tip > 0 and rushWon and stars >= 4 then tip *= roll(3, MAX_RUSH_FACTOR) or 1 end
        return tip
    end

    function city.rush(tripMeters: number?, forceUrgent: boolean?): number?
        if not tripMeters or not usable(tripMeters) or forceUrgent == false then return nil end
        if not forceUrgent and (roll(1, 100) or 101) > 10 then return nil end
        -- Keep 65% of the entire previous allowance, including the stop buffer.
        local ms = math.floor(tripMeters * 100)
        if tripMeters > ms / 100 then ms += 1 end
        return (15000 + ms) * 65 / 100000
    end

    return city
end

return City
