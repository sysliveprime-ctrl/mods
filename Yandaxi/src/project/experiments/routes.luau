-- SIM-01. Run in a separate Luau CLI process. Only dispatch touches game code.
local Dispatch = require("../../scripts/lib/yandaxi_dispatch")
local places = require("../../scripts/lib/yandaxi_places")
local dispatch = Dispatch.new(places)
local seed, rounds = 191226, 10

local function metres(a, b)
    return math.sqrt((a.x-b.x)^2 + (a.y-b.y)^2 + (a.z-b.z)^2)
end

local function same(pair, a, b)
    return (pair.from == a and pair.to == b) or (pair.from == b and pair.to == a)
end

local function eligible(a, b, recent, rejected)
    if a.label == b.label or (a.area == 3) ~= (b.area == 3) then return false end
    if rejected and same(rejected, a.label, b.label) then return false end
    for _, pair in recent do
        if same(pair, a.label, b.label) then return false end
    end
    return true
end

-- Only the destination changes. Keep the real pickup and ordinary fallback.
local function distant(a, recent, rejected, roll)
    local age = {}
    for i, pair in recent do age[pair.from], age[pair.to] = i, i end
    if rejected then age[rejected.from], age[rejected.to] = 5, 5 end
    local pool, oldest = {}, math.huge
    for _, p in places do
        local d = metres(a, p)
        local rank = age[p.label] or 0
        if d > 1800 and d <= 4000 and rank <= oldest and eligible(a, p, recent, rejected) then
            if rank < oldest then
                table.clear(pool)
                oldest = rank
            end
            table.insert(pool, {point=p, score=d + (if a.area ~= p.area then 450 else 0)})
        end
    end
    if #pool == 0 then return nil end
    table.sort(pool, function(x,y) return x.score < y.score end)
    return pool[1 + math.floor(roll * math.min(10, #pool))].point
end

-- Catalogue control, without history. A protected zone can have no long
-- trips even when the rest of the map is well covered.
local empty = 0
for _, point in places do
    local missing = distant(point, {}, nil, 0) == nil
    assert(missing == (point.area == 3), "Recheck the long-trip coverage by area")
    if missing then empty += 1 end
end
assert(empty == 18)

-- Index independent variates by search and attempt. Never consume a dispatch
-- random number for the experimental band, destination or road failure.
local draws = {}
math.randomseed(seed + 1)
for i = 1, #places * rounds do
    draws[i] = {band=math.random(), target={math.random(), math.random()}, road={math.random(), math.random()}}
end

-- In paired mode advance the reference history even for a counterfactual
-- long trip. In chain mode advance only on actual success, to the chosen end.
local function simulate(share, paired, ordinaryFail, longFail, retryOrdinary)
    assert(not paired or (ordinaryFail == 0 and longFail == 0))
    local result = {rides={}, requests=0, fallback=0, retries=0, failed=0, areas={}}
    local index = 0
    math.randomseed(seed)
    for _, origin in places do
        local here, recent = origin, {}
        for _ = 1, rounds do
            index += 1
            local draw = draws[index]
            local wantLong = draw.band < share
            if wantLong then result.requests += 1 end
            local areas = result.areas
            areas[here.area] = areas[here.area] or {searches=0, failures=0, pickups={}}
            local area = areas[here.area]
            area.searches += 1
            local rejected = nil
            for attempt = 1, 2 do
                -- Every visible offer is accepted, so the two histories agree.
                local a, ordinary = dispatch(here, recent, recent, rejected)
                assert(a and ordinary, "No ordinary dispatch in reference catalogue")
                local b = ordinary
                if wantLong and (attempt == 1 or not retryOrdinary) then
                    b = distant(a, recent, rejected, draw.target[attempt]) or ordinary
                    if b == ordinary then result.fallback += 1 end
                end
                local d = metres(a, b)
                assert(eligible(a, b, recent, rejected))
                assert(d >= 400 and d <= 4000 and (d > 1800) == (b ~= ordinary))
                local probability = if d > 1800 then longFail else ordinaryFail
                if draw.road[attempt] < probability then
                    if attempt == 1 then
                        result.retries += 1
                        rejected = {from=a.label, to=b.label}
                    else
                        result.failed += 1
                        area.failures += 1
                    end
                    continue
                end
                local pickup = metres(here, a)
                table.insert(area.pickups, pickup)
                table.insert(result.rides, {pickup=pickup, trip=d})
                here = if paired then ordinary else b
                table.insert(recent, {from=a.label, to=here.label})
                if #recent > 4 then table.remove(recent, 1) end
                break
            end
        end
    end
    assert(index == #draws and #result.rides + result.failed == index)
    return result
end

return simulate
