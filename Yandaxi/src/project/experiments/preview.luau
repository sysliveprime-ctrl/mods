-- Export the real offline state machine, including the DEV-01 decision stream.
-- Only strings from fixed enumerations and integer test inputs are serialized.
local Urgency = require("./urgency")
local scenario = require("../../tests/scenario")
local places = require("../../scripts/lib/yandaxi_places")

local function unexpected()
    error("the preview must not consume the default dispatcher or tip RNG")
end

local function emit(meters, mode, offset, telemetry, tip, multiplier)
    local dispatch, _, draw = scenario({
        seed=130, pickup=333, destination=311,
        urgency=if mode=="ordinary" then "ordinary" else "urgent",
    }, places, unexpected, unexpected)
    dispatch()
    local request = assert(Urgency.new(meters,draw))
    local initial,limit = request.status()
    assert(initial==(if mode=="ordinary" then "ordinary" else "offered"))
    if mode~="ordinary" then assert(request.answer(mode=="accept")) end
    assert(request.board()==(mode=="accept"))
    local elapsed = limit+offset
    assert(request.tick(1000,true,17,false)==nil)
    request.tick(elapsed,false,16,true)
    local outcome = request.status()
    local base = if telemetry then tip else 0
    local tips = request.compare({confirmed=true,hasTelemetry=telemetry},base,multiplier,5)
    assert((tips~=nil)==(outcome=="success"))
    print(string.format("%d\t%s\t%d\t%s\t%d\t%d\t%d\t%d\t%s\t%d\t%d",
        meters,mode,offset,tostring(telemetry),tip,multiplier,limit,elapsed,outcome,
        if tips then tips.multiply else base,if tips then tips.guarantee else base))
end

for _,meters in {600,4000} do
    for _,mode in {"accept","decline","ordinary"} do
        for _,offset in {-1000,0,1} do
            for _,telemetry in {true,false} do
                for _,tip in {0,2,10} do
                    for _,multiplier in {3,6,10} do
                        emit(meters,mode,offset,telemetry,tip,multiplier)
                    end
                end
            end
        end
    end
end
