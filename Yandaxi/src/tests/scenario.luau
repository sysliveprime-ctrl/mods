-- Disposable QA inputs only. No native calls, persistence or global RNG writes.
local function integer(n, low, high, field)
    assert(type(n)=="number" and n>=low and n<=high and n%1==0, "invalid "..field)
    return n
end

local function point(places, index)
    local p = places[integer(index, 1, #places, "stop")]
    assert(type(p)=="table", "missing stop")
    for _, key in {"x", "y", "z"} do
        assert(type(p[key])=="number" and math.abs(p[key])<math.huge, "invalid coordinate")
    end
    integer(p.label, 0, 2147483647, "label")
    return table.clone(p)
end

-- Pass the returned functions to Game.new, Ride.new and optionally Urgency.new.
-- Consume the override on the first dispatch, including rejected/skipped offers.
return function(options, places, nextDispatch, nextRandom)
    assert(type(nextDispatch)=="function" and type(nextRandom)=="function", "missing defaults")
    for key in options do
        assert(key=="seed" or key=="pickup" or key=="destination" or key=="tipRoll"
            or key=="urgency", "unknown option")
    end
    local seed = integer(options.seed, 1, 2147483646, "seed")
    local a, b = point(places, options.pickup), point(places, options.destination)
    assert(a.label~=b.label and (a.x~=b.x or a.y~=b.y or a.z~=b.z), "duplicate stops")
    local tip = options.tipRoll
    if tip~=nil then integer(tip, 1, 100, "tipRoll") end
    local urgency = options.urgency
    assert(urgency==nil or urgency=="urgent" or urgency=="ordinary", "invalid urgency")
    -- One independent Park-Miller draw from the original seed, before Ride advances it.
    local urgencyRoll = if urgency=="urgent" then 1 elseif urgency=="ordinary" then 11
        else 1 + (seed * 16807 % 2147483647) % 100

    local state = "pending"
    local function dispatch(...)
        if state=="pending" then
            state = "active"
            return a,b
        end
        state = "complete"
        return nextDispatch(...)
    end
    local function random(low, high)
        if state~="active" then return nextRandom(low, high) end
        if low==1 and high==100 and tip~=nil then return tip end
        -- Park-Miller with an exact integer intermediate in Luau.
        seed = (seed * 48271) % 2147483647
        return low + seed % (high-low+1)
    end
    local function drawUrgency(low, high)
        if state~="active" or urgencyRoll==nil or low~=1 or high~=100 then
            return nextRandom(low, high)
        end
        local roll = urgencyRoll
        urgencyRoll = nil
        return roll
    end
    return dispatch, random, drawUrgency
end
