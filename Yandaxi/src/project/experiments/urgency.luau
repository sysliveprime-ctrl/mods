-- I-06. One instance per accepted ride. No world, clock or shared RNG.
local Urgency = {}
local STOP_RADIUS = 16
local MAX_INTEGER = 2^53 - 1

local function distance(x)
    return type(x) == "number" and x >= 0 and x < math.huge
end

local function integer(x, low, high)
    return type(x) == "number" and x >= low and x <= high and x % 1 == 0
end

function Urgency.new(tripMeters, draw)
    -- SIM-01: 36 km/h (100 ms/m), plus a fixed allowance for the final stop.
    if not distance(tripMeters) or tripMeters == 0 then return nil, "distance" end
    -- Test the fractional part in metres: 1.1 * 100 is just above 110,
    -- but only the next representable distance above 1.1 needs 111 ms.
    local travelMs = math.floor(tripMeters * 100)
    if tripMeters > travelMs / 100 then travelMs += 1 end
    local remaining = 15000 + travelMs
    if remaining > MAX_INTEGER then return nil, "distance" end

    local ok, roll = pcall(draw, 1, 100)
    if not ok or not integer(roll, 1, 100) then return nil, "roll" end
    local phase = if roll <= 10 then "offered" else "ordinary"
    local ride = {}

    function ride.status()
        return phase, remaining
    end

    function ride.answer(accept)
        if phase ~= "offered" or type(accept) ~= "boolean" then return false end
        phase = if accept then "accepted" else "declined"
        return true
    end

    function ride.board()
        if phase == "offered" then phase = "declined" end -- unanswered at departure
        if phase ~= "accepted" then return false end
        phase = "running"
        return true
    end

    -- Supply the active interval ending at this sample, in integer milliseconds.
    -- Only the resolving tick emits an outcome. No time spent waiting for exit.
    function ride.tick(dtMs, paused, rangeMeters, stopped)
        if phase ~= "running" or paused == true then return nil end
        if paused ~= false or not integer(dtMs, 0, MAX_INTEGER)
            or not distance(rangeMeters)
            or type(stopped) ~= "boolean" then
            phase = "invalid"
            return phase
        end

        local inTime = dtMs <= remaining
        remaining = math.max(0, remaining - dtMs)
        if inTime and stopped and rangeMeters <= STOP_RADIUS then
            phase = "success"
        elseif remaining == 0 then
            phase = "late"
        else
            return nil
        end
        return phase
    end

    function ride.cancel()
        if phase ~= "offered" and phase ~= "accepted" and phase ~= "running"
            and phase ~= "success" then return false end
        phase = "cancelled"
        return true
    end

    -- Waiting for exit must not consume the result. A confirmed exit without
    -- telemetry resolves both alternatives to zero, regardless of any rolls.
    function ride.compare(exit, ordinary, multiplier, guaranteed)
        if phase ~= "success" or type(exit) ~= "table" or exit.confirmed ~= true then return nil end
        if exit.hasTelemetry ~= true then
            phase = "compared"
            return {multiply = 0, guarantee = 0}
        end
        if not integer(ordinary, 0, 10) or not integer(multiplier, 3, 10)
            or not integer(guaranteed, 1, 10) then
            phase = "invalid"
            return nil
        end
        phase = "compared"
        return {multiply = ordinary * multiplier, guarantee = guaranteed * multiplier}
    end

    return ride
end

return Urgency
