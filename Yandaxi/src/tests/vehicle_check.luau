local Vehicle = require("../project/experiments/vehicle")
local Game = require("./game")
local Ride = require("./controller")
local create = require("./fake_world")

-- Synthetic only. A and B differ in the last bit above 2^53.
-- A and C share their low 32 bits. Neither a double nor a u32 suffices.
local A, B, C = "0xFA00000000000000", "0xFA00000000000001", "0xFB00000000000000"
local classes = {
    [A]={category="basic", comfort=false},
    [B]={category="standard", comfort=true},
    [C]={category="premium", comfort=true},
}

local function rig()
    local s = create()
    s.model, s.modelReads = A, 0
    local native = s.host.native
    function native.call(name, sig, handle, ...)
        if name == "ENTITY::GET_ENTITY_MODEL" and handle == s.vehicle then
            assert(sig == "h->u64")
            s.modelReads += 1
            if s.failModel then error("model unavailable") end
            return s.model
        end
        if name == "VEHICLE::IS_THIS_MODEL_A_CAR" then
            assert(sig == "u64->b" and handle == s.model)
        end
        return s.call(name, sig, handle, ...)
    end
    local r = Ride.new(Game.new(s.host, s.dispatch), nil, nil, s.random)
    local read = Vehicle.reader(native)
    function s.preview(manualEconomy)
        return Vehicle.forSearch(r, s.player, read, classes, manualEconomy)
    end
    function s.tick(dt, command)
        local event, err = Ride.step(r, s.player, dt, command)
        assert(event ~= "error", tostring(err))
        return event
    end
    return s, r
end

do
    local s = rig()
    for model, rule in classes do
        s.model = model
        for _, economy in {false, true} do
            local result = s.preview(economy)
            assert(result.reason == "known" and result.model == model and result.cab == s.cab)
            assert(result.category == rule.category and result.comfort == rule.comfort)
            assert(result.economy == (economy or model == A))
        end
    end
    s.doors, s.seats = 2, 1
    s.model = B
    assert(s.preview(false).comfort == true)
    s.doors, s.seats = 8, 6
    s.model = A
    assert(s.preview(false).comfort == false)
end
print("PASS exact VISE u64, three synthetic classes, manual Economy and independent seating")

for _, economy in {false, true} do
    local s, r = rig()
    local function fallback(reason)
        local result = s.preview(economy)
        assert(result.reason == reason and result.comfort == nil and result.economy == economy)
    end
    assert(s.preview(economy).comfort == false)
    s.model = "0xFA00000000000002"
    fallback("unknown")
    assert(s.preview(economy).model == s.model)
    for _, bad in {false, 42, "", "0xFF", "0x0000000000000000", "0xFA0000000000000G", A.."0"} do
        s.model = bad
        fallback("invalid")
    end
    s.model = nil
    fallback("missing")
    s.model, s.failModel = A, true
    fallback("api")
    local reads = s.modelReads
    s.vehicle = nil
    fallback("missing")
    s.vehicle, s.gone = s.cab, s.cab
    fallback("missing")
    s.gone, s.driver = nil, "another driver"
    fallback("missing")
    s.driver = s.player
    s.host.native.handle_valid = function(handle) return handle ~= s.cab end
    fallback("missing")
    assert(s.modelReads == reads)
    local function substitute() return s.cab, A end
    local function unknown(rules)
        local result = Vehicle.forSearch(r, s.player, substitute, rules, economy)
        assert(result.reason == "unknown" and result.model == A and result.economy == economy)
        assert(result.category == nil and result.comfort == nil)
    end
    local broken = {__index=function() error("classification lookup failed") end}
    unknown(nil)
    unknown(42)
    unknown({})
    unknown({[A]=42})
    unknown({[A]={comfort=false}})
    unknown(setmetatable({}, broken))
    unknown({[A]=setmetatable({category="basic"}, broken)})
end
print("PASS both preferences survive unavailable models and malformed classification tables")

local function driving()
    local s, r = rig()
    local preference = r.economy
    local function offer(amount)
        local result = s.preview(preference)
        assert(result.cab == s.vehicle and result.model == s.model)
        r.economy = result.economy
        s.tick(0, "accept")
        assert(r.phase == "checking" and r.amount == amount)
        assert(s.preview(preference) == nil)
        assert(s.tick(2) == "alert" and r.phase == "offer" and r.amount == amount)
        assert(s.preview(preference) == nil)
    end
    s.vehicle = "other cab"
    offer(24)
    s.tick(0, "skip")
    assert(r.phase == "home")
    s.vehicle, s.model = s.cab, B
    offer(32)
    s.tick(0, "accept")
    assert(r.phase == "pickup")
    local reads = s.modelReads
    s.model = A
    assert(s.preview(true) == nil and s.modelReads == reads)
    s.at(1)
    s.tick(0)
    assert(r.phase == "board")
    s.inside, s.walking, s.sitting = true, false, s.entered[1]
    s.tick(0.1)
    assert(r.phase == "drive" and r.amount == 32)
    return s, r, offer, reads
end

do
    local s, r, offer, reads = driving()
    s.vehicle, s.speed = "other cab", 5
    assert(s.preview(false) == nil and s.modelReads == reads)
    s.tick(0.1)
    assert(r.phase == "cancel" and r.cancelReason == "driver" and r.amount == 32 and s.leaves == 0)
    assert(s.preview(false) == nil)
    s.speed = 0
    s.tick(0.1)
    assert(s.leaves == 1)
    s.inside, s.walking = false, true
    s.tick(0.1)
    assert(r.phase == "home" and r.reason == "driver" and not r.receipt and s.writes == 0)
    offer(24)
end
print("PASS fresh tariff per search, Game and Ride cancel without payout on cab change")

for _, uncertain in {false, true} do
    local s, r = driving()
    s.uncertain = uncertain
    s.at(2)
    s.tick(0.1)
    assert(r.phase == "exit" and s.writes == 0 and s.preview(false) == nil)
    s.inside, s.walking = false, true
    s.tick(0.1)
    assert(r.receipt.base == 32 and r.receipt.amount == 32 and s.writes == 1 and s.balance == 132)
    if uncertain then
        -- Only an unconfirmed credit keeps Ride in receipt until explicit restart.
        local receipt = r.receipt
        assert(r.phase == "receipt" and receipt.result == "unknown")
        s.model = B
        assert(s.preview(false).economy == false)
        s.vehicle, s.model = "replacement cab", A
        local nextOrder = s.preview(false)
        assert(nextOrder.cab == s.vehicle and nextOrder.model == A and nextOrder.economy == true)
        r.economy = nextOrder.economy
        s.tick(0, "skip")
        assert(r.phase == "checking" and r.amount == 24)
        assert(s.tick(2) == "alert" and r.phase == "offer" and r.amount == 24)
        assert(receipt.amount == 32 and s.writes == 1)
    else
        assert(r.phase == "checking" and s.preview(false) == nil)
    end
end
print("PASS locked price, one simulated credit and fresh tariff on cab change at receipt")

-- Career uses the production world. These model keys, class codes and dirt
-- readings are fixtures only, not a catalog or calibration for the game.
local sedan, sport = 101, 102
local function career()
    local s = create()
    s.model, s.dirt, s.speedReads, s.dirtReads = C,0,0,0
    s.rules = {models={[A]="economy",[B]="comfort_plus",[C]="business"},
        classes={[sedan]="comfort",[sport]="economy"},dirtMax=100,canWash=true}
    s.host.vehicleRules = s.rules
    function s.host.native.call(name,sig,arg,...)
        if s.fail==name then error("missing native") end
        if name=="ENTITY::GET_ENTITY_MODEL" and arg==s.vehicle then
            assert(sig=="h->u64")
            return s.model
        elseif name=="VEHICLE::GET_VEHICLE_CLASS" then
            assert(arg==s.vehicle and sig=="h->i32")
            return s.class
        elseif name=="VEHICLE::GET_VEHICLE_DIRT_LEVEL" then
            assert(arg==s.vehicle and sig=="h->f32")
            s.dirtReads+=1
            return s.dirt
        elseif name=="VEHICLE::GET_VEHICLE_MODEL_ESTIMATED_MAX_SPEED" then
            s.speedReads+=1
            return 100
        end
        return s.call(name,sig,arg,...)
    end
    local w = Game.new(s.host,s.dispatch)
    function s.status()
        return w.vehicleStatus(s.player)
    end
    return s,w
end

do
    local s = career()
    s.model,s.class = A,sedan -- verified taxi overrides the sedan class
    local taxi = s.status()
    assert(taxi.class=="economy" and taxi.source=="model" and taxi.rear)
    s.model,s.class = B,sport
    assert(s.status().baseClass=="comfort_plus")
    s.model = C
    assert(s.status().baseClass=="business")
    s.model = "0xFA00000000000002"
    assert(s.status().class=="economy" and s.status().source=="class" and s.speedReads==0)
    s.class = nil
    local unknown = s.status()
    assert(unknown.class=="economy" and unknown.reasons[1]=="unknown" and not unknown.blocked)
    s.class = sedan
    assert(s.status().class=="comfort")
    s.rules.classes[sedan]="business"
    assert(s.status().class=="economy")
    s.model,s.notCar,s.bike = C,true,true
    assert(s.status().source=="bike" and s.status().class=="economy" and not s.status().rear)
    s.bicycle=true
    assert(s.status().blocked and s.status().reasons[1]=="vehicle")
    local other = create()
    local defaultWorld = Game.new(other.host,other.dispatch)
    local fallback = defaultWorld.vehicleStatus(other.player)
    assert(fallback.class=="economy" and fallback.source=="unknown" and not fallback.blocked)
end
print("PASS Career verified model priority, taxi, motorcycle, sports, unknown and sedan fallback")

do
    local s = career()
    for _,model in {B,C} do
        s.model,s.seats = model,1
        assert(s.status().class=="economy" and s.status().source=="no_rear")
        s.seats,s.warp = 3,{[1]=true,[2]=true}
        assert(not s.status().rear and s.status().class=="economy")
        s.warp[2],s.occupied[2] = false,true
        assert(s.status().rear and s.status().class==s.rules.models[model])
    end
    s.missing = "VEHICLE::GET_VEHICLE_MAX_NUMBER_OF_PASSENGERS"
    assert(s.status().class=="economy")
    s.missing,s.fail = nil,"VEHICLE::IS_SEAT_WARP_ONLY"
    assert(s.status().class=="economy")
end
print("PASS Career requires a real rear row regardless of transient occupancy")

do
    local s,w = career()
    -- Even an old host supplying a dirt scale and wash flag cannot affect fares.
    for _,pair in {{C,"business"},{B,"comfort_plus"},{"0xFA00000000000002","comfort"},{A,"economy"}} do
        s.model,s.class = pair[1],sedan
        for _,value in {1,0.7,0.699,0.56,0.01,0.75,0.81,1} do
            s.body,s.engine,s.dirt = value,value,100
            local car = s.status()
            assert(car.class==pair[2] and car.baseClass==pair[2] and not car.blocked)
            assert(#car.reasons==(if pair[2]=="economy" then 1 else 0))
            assert(s.dirtReads==0)
            w.release()
        end
    end
end
print("PASS Career keeps all four classes across damage and recovery without sampling dirt")

do
    local s = career()
    for _,bad in {-1,101,0/0,math.huge,false,"unknown"} do
        s.body,s.engine,s.dirt = bad,bad,bad
        local info = s.status()
        assert(info.class=="business" and not info.blocked and #info.reasons==0)
        assert(not info.body and not info.engine and not info.dirt)
    end
    s.missing,s.fail = "VEHICLE::GET_VEHICLE_BODY_HEALTH","VEHICLE::GET_VEHICLE_ENGINE_HEALTH"
    assert(s.status().class=="business" and #s.status().reasons==0)
    s.missing,s.fail = "VEHICLE::GET_VEHICLE_CLASS","ENTITY::GET_ENTITY_MODEL"
    s.body,s.dirt = 1,0
    assert(s.status().class=="economy" and s.status().source=="unknown")
    s.fail = "VEHICLE::IS_VEHICLE_DRIVEABLE"
    assert(s.status().blocked and s.status().reasons[1]=="unavailable")
    s.fail,s.drivable = nil,nil
    assert(s.status().blocked and s.status().reasons[1]=="unavailable")
end
print("PASS Career invalid channels and missing APIs")

do
    local s,w = career()
    s.body = 0.01
    assert(not s.status().blocked and s.status().class=="business")
    for _,case in {{"body",0},{"engine",0},{"drivable",false},{"dead",s.cab}} do
        local old = s[case[1]]
        s[case[1]] = case[2]
        assert(s.status().blocked and s.status().reasons[1]=="repair")
        s[case[1]] = old
    end
    s.body = 1
    assert(s.status().class=="business" and not s.status().blocked)
    s.vehicle = "replacement cab"
    assert(w.driverStatus(s.player)=="ready") -- preview did not bind the first vehicle
    s.vehicle = s.cab
    assert(not w.prepare(s.player,0))
    local offer = s.status()
    s.body,s.dirt = 0.6,90
    assert(s.status().class=="business" and offer.class=="business" and #offer.reasons==0)
    s.vehicle = "replacement cab"
    assert(s.status().blocked and s.status().reasons[1]=="differentCab")
    w.release()
    s.body,s.dirt = 0.75,70
    assert(s.status().class=="business" and #s.status().reasons==0)
    s.vehicle,s.model,s.dirt = s.cab,A,90
    assert(s.status().class=="economy")
    s.model,s.dirt = B,70
    assert(s.status().class=="comfort_plus" and #s.status().reasons==0)
    s.vehicle = nil
    assert(s.status().blocked and s.status().reasons[1]=="absent" and s.writes==0)
end
print("PASS Career critical damage blocks new orders, preview, fixed snapshot and cab replacement")

do
    local s=career()
    s.host.vehicleRules=nil
    local w=Game.new(s.host,s.dispatch)
    s.class,s.seats=1,3
    for model,expected in {
        ["0xBF0A70C52349C98F"]="economy",["0xAFB9906D03F76A66"]="comfort",
        ["0xD955DFF62D34D472"]="comfort",["0xFC18BB001EEEAB2F"]="business",
        ["0x503D4B6178ED53FF"]="business",["0x40992EE4E6B8203D"]="business",
        ["0xdfedafe6af0544ca"]="business",["0xE72C86983FEF4C16"]="comfort",
    } do
        s.model=model
        assert(w.vehicleStatus(s.player).class==expected,model)
    end
    s.seats,s.model=1,"0x503D4B6178ED53FF"
    assert(w.vehicleStatus(s.player).class=="business" and w.vehicleStatus(s.player).modelId)
    s.model,s.class="0xDFEDAFE6AF0544CA",6
    s.seats=1
    assert(w.vehicleStatus(s.player).class=="economy")
    s.seats,s.body,s.dirt=3,0.65,100
    local status=w.vehicleStatus(s.player)
    assert(status.class=="business" and #status.reasons==0)
    s.model,s.class,s.body=A,1,1
    assert(w.vehicleStatus(s.player).class=="comfort")
    s.class=7
    assert(w.vehicleStatus(s.player).class=="economy")
end
print("PASS shipped VISE model identities, conservative taxis, class fallback and rear access")
