-- Offline baseline. No native calls, GPS or simulated roads.
local Dispatch = require("../scripts/lib/yandaxi_dispatch")
local places = require("../scripts/lib/yandaxi_places")
local choose = Dispatch.new(places)
local lengths, misses, seen = {}, 0, {}
local seed, rounds = 191226, 10
math.randomseed(seed)
for _, start in places do
    local recent = {}
    local here = start
    for _ = 1, rounds do
        -- All offers accepted. Offers and completed history coincide.
        local a, b = choose(here, recent, recent)
        if not a or not b then
            misses += 1
            continue
        end
        local d = math.sqrt((a.x-b.x)^2 + (a.y-b.y)^2 + (a.z-b.z)^2)
        table.insert(lengths, d)
        local k = math.floor(d/500)
        seen[k] = (seen[k] or 0) + 1
        table.insert(recent,{from=a.label, to=b.label})
        if #recent > 4 then table.remove(recent,1) end
        here = b
    end
end
table.sort(lengths)
assert(#lengths > 0, "No trips")
local function percentile(p)
    return math.round(lengths[math.ceil(#lengths*p)])
end
print("seed",seed,"origins",#places,"offers",#lengths,"misses",misses)
print("3D metres: p10",percentile(0.10),"median",percentile(0.50),"p90",percentile(0.90),"max",percentile(1))
for k=0,math.floor(lengths[#lengths]/500) do
    print(string.format("[%d, %d) m: %d",k*500,(k+1)*500,seen[k] or 0))
end
