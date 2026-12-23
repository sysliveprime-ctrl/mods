-- One invitation and at most one passenger. Time is active game time in seconds.
local Ride = {}
local OFFER, STALL = 15, 30
local BOARD_LIMIT = 30
local RENDEZVOUS_RADIUS = 12
local DRIVER_LIMIT = 30
local EPSILON = 1e-6
local TIP = 2
-- The short NPC fixture without City uses the original fixed-price tip schedule.
local LEGACY_CHANCE = {0,5,15,30,50}
local RANK = {economy=1, comfort=2, comfort_plus=3, business=4}
export type Phase = "home" | "checking" | "offer" | "pickup" | "board" | "drive" | "exit" | "cancel" | "receipt"
export type Receipt = {
    id:number, from:number, to:number, why:string?, result:"unknown" | "bank" | "wallet",
    window:number?, bonus:number?, bonusDeferred:boolean?, income:number, base:number, tip:number, stars:number?, amount:number, rating:number?,
    tripMeters:number?, tripEstimate:boolean?, demand:number?, multiplier:number?,
    tripSource:string?, fareType:string?, quotedBase:number?, ratingBefore:number?,
    tariff:string?, tariffFactor:number?, vehicleStatus:{[string]:any}?, level:string?, reasons:{string}?, blocked:boolean?,
    economy:boolean?, locked:boolean?, client:number?, earlyStop:boolean?,
    urgent:boolean?, seconds:number?, rushWon:boolean?, review:string?,
}

-- One digit per assessed ride, oldest first. Independent of session receipts.
local function average(ratings)
    if #ratings == 0 then return nil end
    local sum = 0
    for i=1,#ratings do sum += string.byte(ratings,i)-48 end
    return sum/#ratings
end

local function new(quality, world, ratings, saveRatings, random, city, profile)
    if profile then ratings = profile.state.ratings end
    ratings = ratings or ""
    return {world=world, quality=quality, radius=world.radius, offerDuration=OFFER,
        phase="home", id=0, income=0, amount=32, remaining=0,
        city=city, profile=profile, dev={experimental=true}, demand=1, multiplier=1, locked=false,
        urgent=false,
        ratings=ratings, rating=average(ratings), saveRatings=saveRatings, random=random or math.random,
        history={}, count=0, cursor=1, sound=true, economy=false}
end

function Ride.active(r)
    return r.phase ~= "home" and r.phase ~= "receipt"
end

function Ride.trace(r, event, details, unsafe)
    if r.world.rideEvent then
        pcall(r.world.rideEvent,event,r.phase,r.seat,details,unsafe)
    end
end

local function clearRush(r)
    r.urgent, r.seconds, r.limit, r.rushWon = false, nil, nil, nil
end

-- Observe the current cab without preparing a search or touching the active fare.
function Ride.preview(r,player)
    local ok, observed = pcall(r.world.vehicleStatus,player)
    if not ok or type(observed)~="table" then
        observed = {baseClass="economy",class="economy",blocked=true,reasons={"unavailable"}}
    end
    local vehicle = table.clone(observed)
    vehicle.reasons = table.freeze(table.clone(observed.reasons or {}))
    local reasons = vehicle.reasons
    local level = if r.profile and RANK[r.profile.state.level] then r.profile.state.level else "comfort"
    local tariff = if RANK[vehicle.class] then vehicle.class else "economy"
    if RANK[tariff] > RANK[level] then
        tariff = level
        reasons = table.clone(vehicle.reasons)
        table.insert(reasons,"level")
        table.freeze(reasons)
    end
    return {tariff=tariff, vehicleStatus=table.freeze(vehicle), level=level,
        reasons=reasons, blocked=vehicle.blocked==true}
end

local function clearOrder(r)
    r.reaction, r.reactionTime = nil,nil
    r.driverWait, r.earlyStop, r.kerb, r.partial = nil,nil,nil,nil
    if r.city then r.economy = false end
    r.locked = false
    r.tariff, r.vehicleStatus, r.level, r.reasons, r.blocked = nil,nil,nil,nil,nil
    r.quotedBase, r.ratingBefore, r.fareType, r.tariffFactor = nil,nil,nil,nil
    r.tripMeters, r.tripEstimate, r.tripSource, r.client, r.options = nil, nil, nil, nil, nil
    r.demand, r.multiplier = 1, 1
    r.samples = nil
    clearRush(r)
end

local function finish(r, reason)
    clearOrder(r)
    r.confirm, r.tab = nil, nil
    r.phase, r.reason, r.passenger = "home", reason, false
    r.seat, r.entering, r.remaining = nil, false, 0
    r.world.release()
end

-- A cancellation is never a paid drop-off.
-- Wait for a stop before requesting exit, and never settle this order.
local function cancel(r, reason)
    Ride.trace(r,"cancel","reason="..reason)
    r.reaction, r.reactionTime = nil,nil
    r.confirm = nil
    if r.phase=="pickup" or r.phase=="board" then
        r.world.endApproach()
        r.boardStage,r.passengerDistance,r.boardRemaining=nil,nil,nil
    end
    r.driverWait, r.earlyStop, r.kerb, r.partial = nil,nil,nil,nil
    r.world.clearRoutes()
    clearRush(r)
    if r.passenger and r.world.alive() then
        if (r.phase=="pickup" or r.phase=="board") and r.world.clearOfVehicles() and not r.world.entering() then
            finish(r,reason)
            return
        end
        r.phase, r.cancelReason, r.retry, r.reason = "cancel", reason, 0, nil
        if r.world.inCab() then return end
    end
    finish(r, reason)
end

function Ride.reset(r, stale)
    if stale then
        r.world.forget()
    else
        if r.passenger then
            local ok, requested = pcall(r.world.leave)
            -- The reset event already sampled the cab when safe.
            if ok and requested then Ride.trace(r,"leave","reason=reset",true) end
        end
        r.world.release()
    end
    local fresh = new(r.quality,r.world,r.ratings,r.saveRatings,r.random,r.city,r.profile)
    fresh.dev, fresh.sound = r.dev, r.sound
    table.clear(r)
    for k,v in fresh do r[k] = v end
end

function Ride.resetProfile(r)
    if r.phase~="home" or r.tab~="profile" or not r.profile then return false end
    if not r.profile.reset(true,true) then
        r.resetFailed = true
        return false
    end
    r.ratings, r.rating, r.resetFailed = "",nil,nil
    r.history, r.receipt, r.count, r.cursor, r.income = {},nil,0,1,0
    r.reason, r.reaction = nil,nil
    return true
end

local function assess(r)
    if r.earlyStop then return 1,0,"damage" end
    if r.rushWon then return 5, r.city.tip(5,true), nil end
    local stars, why = r.quality.score(r.samples,r.urgent)
    if not stars then return nil, 0, nil end
    if r.city then return stars, r.city.tip(stars,false), why end
    return stars, if r.random(1,100) <= LEGACY_CHANCE[stars] then TIP else 0, why
end

local function search(r,player)
    clearOrder(r)
    r.reason, r.meters, r.estimate = nil, nil, nil
    local w = r.world
    if r.city then
        r.options = table.clone(r.dev)
        w.experimental = r.options.experimental
    end
    r.amount = if r.economy then 24 else 32
    -- Prepare selects the cab and account. The actual fare is known only
    -- after routing, including any replacement pickup.
    local why = w.prepare(player,if r.city then 0 else r.amount+TIP)
    if why then return finish(r,why) end
    r.phase, r.elapsed, r.replanned = "checking", 0, false
    r.delay, r.probeStart = r.random(2,10), 0
    return nil
end

local function quote(r,player)
    local w, city, options = r.world, r.city, r.options
    local terms = Ride.preview(r,player)
    if terms.blocked then
        if terms.reasons[1]=="repair" then return "damage" end
        if terms.reasons[1]=="unavailable" then return "offline" end
        return "vehicle"
    end
    r.tariff, r.vehicleStatus, r.level = terms.tariff, terms.vehicleStatus, terms.level
    r.reasons, r.blocked = terms.reasons, terms.blocked
    r.economy = r.tariff=="economy"
    r.ratingBefore = if r.profile then r.profile.state.rating else r.rating
    if not city.usable(r.tripMeters) then r.tripMeters, r.tripEstimate = nil,nil end
    -- The estimate flag describes display precision, not the measurement source.
    local meters = if r.tripSource=="curve" then r.tripMeters else nil
    r.quotedBase, r.multiplier, r.fareType, r.demand, r.tariffFactor =
        city.quote(r.tariff,r.ratingBefore,meters,options.demand or w.demand(),options.experimental)
    r.amount = r.quotedBase
    if r.fareType=="curve" then
        r.limit = city.rush(meters,options.urgent)
        r.seconds, r.urgent = r.limit, r.limit~=nil
    end
    local day = r.profile and r.profile.state.day
    local now = day and w.gameMinute and w.gameMinute()
    local reserve = if now and now>=day.start and now<day.start+1440 and day.count==19 and not day.pending then 1000 else 0
    if not w.capacity(r.amount + city.maxTip(r.urgent) + reserve) then return "money" end
    r.client = city.customer()
    return nil
end

-- Report the driving event even if this voice is busy or lacks the line.
local function warnPassenger(r,key,line)
    r.reaction, r.reactionTime = key, 3
    -- A priority impact can replace a warning without delaying turn scoring.
    if r.complaintTimer<=EPSILON or key=="stop" then r.complaintTimer = 6 end
    pcall(r.world.say,line)
end

local function settle(r,player)
    local stars, tip, why = assess(r)
    local base = r.partial or r.quotedBase or r.amount
    local receipt: Receipt = {id=r.id, from=r.from, to=r.to, why=why, result="unknown", income=r.income,
        base=base, tip=tip, stars=stars, amount=base+tip, earlyStop=r.earlyStop}
    if r.city then
        receipt.tariffFactor = r.tariffFactor
        receipt.tariff, receipt.vehicleStatus, receipt.level = r.tariff, r.vehicleStatus, r.level
        receipt.reasons, receipt.blocked = r.reasons, r.blocked
        receipt.quotedBase, receipt.ratingBefore, receipt.fareType = r.quotedBase, r.ratingBefore, r.fareType
        receipt.tripMeters, receipt.tripEstimate, receipt.tripSource = r.tripMeters, r.tripEstimate, r.tripSource
        receipt.demand, receipt.multiplier = r.demand, r.multiplier
        receipt.economy, receipt.locked = r.economy, r.locked
        receipt.client = r.client
        receipt.urgent, receipt.seconds, receipt.rushWon = r.urgent and not r.earlyStop, r.seconds, r.rushWon==true
        if stars then receipt.review = r.city.review(stars,why,receipt.rushWon) end
    end
    -- Commit terminal state before calling the external API. Even an exception
    -- after a real write cannot trigger another attempt on a future frame.
    r.phase, r.receipt, r.passenger = "receipt", receipt, false
    r.world.remember(true)
    local day = r.profile and r.profile.state.day
    local now = day and r.world.gameMinute and r.world.gameMinute()
    if not receipt.earlyStop and now and now>=day.start and now<day.start+1440 then
        receipt.window = day.start
        if day.count==19 and not day.pending then
            if r.profile.reserveBonus(day.start) then
                receipt.bonus = 1000
                receipt.amount += 1000
            else
                receipt.bonusDeferred = true
            end
        end
    end
    local ok, result, detail = pcall(r.world.credit,receipt.amount)
    if ok and (result == "bank" or result == "wallet") then
        receipt.result = result
        r.income += receipt.amount
        receipt.income = r.income
        r.count += 1
        table.insert(r.history,1,receipt)
        if #r.history > 30 then table.remove(r.history) end
    end
    if receipt.result=="unknown" then
        if receipt.bonus and ok and detail=="rejected" then r.profile.rejectBonus(receipt.window) end
        receipt.bonus,receipt.bonusDeferred=nil,nil
        receipt.amount=base+tip
    end
    if r.profile then
        r.profile.record(receipt)
        r.ratings, r.rating = r.profile.state.ratings, r.profile.state.rating
    elseif stars then
        r.ratings = string.sub(r.ratings..stars,-100)
        r.rating = average(r.ratings)
        if r.saveRatings then pcall(r.saveRatings,r.ratings) end
    end
    receipt.rating = r.rating
    if r.world.departPassenger then pcall(r.world.departPassenger) end
    r.world.release()
    if receipt.result~="unknown" then search(r,player) end
end

-- A replacement has the same camera, route and identity checks as the first fare.
local function replacePassenger(r)
    r.world.releasePassenger()
    r.phase,r.reason,r.passenger,r.seat = "pickup",nil,false,nil
    r.entering,r.signalled = false,false
    r.boardStage,r.passengerDistance,r.failedSeat="search",nil,nil
    r.scan,r.stageTime = 0,0
    r.replacements+=1
    if r.replacements<=3 then r.world.preparePassenger(r.replacements) end
end

local function stagePassenger(r,player,range)
    if r.replacements>3 then return end
    local ready,expired=r.world.stagePassenger(player,range,r.stageTime)
    if expired then
        replacePassenger(r)
        return
    end
    r.passenger=ready
    if ready then
        r.passengerDistance=r.world.passengerDistance()
        r.boardStage="wait"
    end
    r.scan=if ready then 0 else 0.2
end

local function confirmBoarding(r)
    local w = r.world
    local actual = w.passengerSeat(r.seat)
    if actual~=nil then
        w.boardEvent("seated",r.boardTime,actual)
        r.boardStage,r.passengerDistance,r.boardRemaining=nil,nil,nil
        r.seat,r.entering = actual,false
        if not w.route(true) then
            cancel(r,"road")
            return true
        end
        r.samples = r.quality.new(w)
        r.reaction, r.reactionTime = nil, nil
        pcall(w.say,"hello")
        r.complaintTimer = 0
        r.distance = w.range(true)
        r.initialGap, r.crashes, r.lastCrash = r.distance, 0, nil
        r.waitVoice, r.thanked, r.brakeVoice, r.brakeAt = false,nil,false,nil
        r.phase, r.reason, r.unseated, r.seatMissing = "drive", nil, 0, false
        r.elapsed = 0
        return true
    end
    return false
end

local function board(r, dt, player)
    local w = r.world
    if confirmBoarding(r) then return end
    if r.boardTime+EPSILON>=BOARD_LIMIT then
        w.boardEvent("timeout, order cancelled",r.boardTime)
        return cancel(r,"blocked")
    end
    if r.seat~=nil then r.stalled += dt end
    r.attempt += dt
    r.distance = w.range(false)
    r.passengerDistance = w.passengerDistance()
    local outside=r.distance>w.radius
    local far=outside and not (r.passengerDistance<=RENDEZVOUS_RADIUS)
    if not w.stopped() or far then
        r.reason = if far then "pickup" else "stop"
        r.boardStage = if r.entering or w.entering() then "enter" else "stop"
        r.stalled = 0
        if not r.entering then
            w.pauseApproach()
            r.seat = nil
        end
        return
    end
    -- Walking and entering are separate tasks. Retargeting clears both.
    -- Allow one extra second for the seat handles to catch up.
    r.reason = nil
    if r.entering and w.doorMoved(r.seat) and w.readyToBoard() then
        r.entering,r.seat,r.stalled=false,nil,0
    end
    if r.entering or w.entering() then r.boardStage="enter" end
    local best: {[number]: number} = r.best
    local gap: number?
    if r.entering then
        if r.attempt < w.entryTimeout+1 and not w.takenByOther(r.seat) then return end
    elseif r.seat~=nil then
        gap = w.gap(r.seat)
        if gap + 0.6 < best[r.seat] then
            r.stalled, r.attempt, best[r.seat] = 0, 0, gap
        end
    end
    -- Keep the same passenger and deadline when another door is available.
    local alternate: number?
    if r.stalled>=16 or r.entering then
        if not w.readyToBoard() then return end
        if not w.hasFreeSeat() then return cancel(r,"full") end
        w.boardEvent(if r.entering then "entry failed" else "stalled",r.boardTime,r.seat)
        if r.entering or (r.seat~=nil and not r.switched) then
            r.failedSeat = r.seat
            alternate = w.choose(nil,r.failedSeat)
        end
        if alternate==nil then
            -- A new spawn is anchored to the original kerb. Keep this fare
            -- outside that zone and retry the door within the same deadline.
            if outside then
                r.entering,r.stalled,r.seat,r.failedSeat=false,0,nil,nil
                r.boardStage="blocked"
                w.pauseApproach()
                return
            end
            replacePassenger(r)
            stagePassenger(r,player,r.distance)
            return
        end
        r.entering, r.stalled, gap = false, 0, nil
    end
    local retry = false
    if gap==nil or r.attempt >= 10 or not w.hasFreeSeat(r.seat) then
        if not alternate and r.seat~=nil and not w.readyToBoard() then return end
        local seat: number? = alternate or w.choose(r.seat,r.failedSeat)
        -- If the alternate fills, the previously failed door may be the only option.
        if seat==nil and r.failedSeat~=nil and w.hasFreeSeat(r.failedSeat) then
            seat,r.failedSeat = r.failedSeat,nil
        end
        if seat==nil then
            r.reason = "full"
            r.boardStage="blocked"
            w.pauseApproach()
            return
        end
        w.boardEvent(if r.seat==nil then "selected" else "retry",r.boardTime,seat)
        if r.seat~=nil and seat~=r.seat then r.switched=true end
        r.seat, r.attempt = seat, 0
        -- A retry is not progress. Only physical movement towards a door is.
        retry = true
        gap = w.gap(seat)
        best[seat] = math.min(best[seat], gap)
    end
    if not w.readyToBoard() then return end
    local valid,approach=w.doorPath(player,r.seat,r.boardTime,retry)
    if not valid then
        r.boardStage=if valid==nil then "checking" else "blocked"
        return
    end
    r.boardStage="walk"
    if gap <= 1.6 and w.enter(r.seat) then
        r.entering, r.attempt, r.stalled = true, 0, 0
        r.boardStage="enter"
        -- Direct placement can finish synchronously. Capture proof now,
        -- before a long next frame could cross the deadline.
        confirmBoarding(r)
    elseif approach then
        w.approach(r.seat)
    end
    return
end

local function account(r, command)
    if command == "back" then
        if r.tab == "record" then r.tab = "income" else r.tab = nil end
    elseif r.tab == "profile" then
        if command == "accept" then
            r.sound = not r.sound
        elseif not r.city and (command == "left" or command == "right") then
            r.economy = not r.economy
        end
    elseif r.tab == "record" and command == "accept" then
        r.tab = nil
    elseif r.tab == "income" and #r.history > 0 then
        if command == "accept" then r.tab = "record"
        elseif command == "left" then r.cursor = (r.cursor-2) % #r.history + 1
        elseif command == "right" then r.cursor = r.cursor % #r.history + 1 end
    end
    return nil
end

-- The destination gap is available even when GPS returned no curve. Net
-- progress never rewards detours. Freeze the reduced fare before the exit.
local function requestStop(r)
    r.earlyStop = true
    r.kerbTimer = 0
    r.urgent, r.rushWon, r.seconds = false, false, nil
    r.world.clearRoutes()
    local fraction = 1-r.distance/math.max(1,r.initialGap)
    local base = r.quotedBase or r.amount
    r.partial = math.clamp(math.floor(base*fraction),1,math.floor(base*0.9))
    r.amount = r.partial
    if not r.city then r.tripMeters, r.tripEstimate = nil,nil end
    Ride.trace(r,"early_stop","reason=impacts amount="..r.partial)
end

local function driverAbsent(r,away,dt)
    if not away and not r.driverWait then return false end
    local left = (r.driverWait or DRIVER_LIMIT)-dt
    if left<=EPSILON then
        cancel(r,"driver")
        return true
    end
    if not away then
        Ride.trace(r,"returned","reason=driver")
        r.driverWait = nil
        return false
    end
    if not r.driverWait then
        Ride.trace(r,"waiting","reason=driver")
        -- Keep previous penalties but never infer one impact across a gap.
        r.samples.missedSamples += 1
        r.samples.damageTimer = 0
        r.samples.motion.x,r.samples.motion.fast,r.samples.motion.turn,r.samples.motion.time = nil,0,0,0
    end
    r.driverWait = left
    if not r.waitVoice and left<=DRIVER_LIMIT-3 and r.complaintTimer<=0 and not r.earlyStop then
        r.waitVoice = true
        pcall(r.world.say,"waiting")
        r.complaintTimer = 6
    end
    return true
end

local function update(r, player, dt, command)
    local w, phase = r.world, r.phase
    local away = false
    if phase == "receipt" and command == "skip" then
        phase, r.phase, command = "home", "home", "accept"
    end
    if phase == "home" then
        if r.tab then return account(r,command) end
        if command == "left" then
            r.tab, r.cursor = "income", 1
            return
        end
        if command == "right" then
            r.tab = "profile"
            return
        end
        if command ~= "accept" then return end
        r.receipt = nil
        search(r,player)
    elseif phase == "receipt" then
        if command == "accept" then
            clearOrder(r)
            r.phase = "home"
        end
        return
    elseif phase == "cancel" then
        if not w.inCab() then return finish(r,r.cancelReason) end
        r.retry -= dt
        if r.retry <= 0 and w.leave() then
            Ride.trace(r,"leave","reason="..r.cancelReason)
            r.retry = 8
        end
        return
    else
        local why = w.check(player, phase == "offer" or phase == "checking" or phase == "pickup",phase=="drive")
        away = why=="away" and phase=="drive"
        if why and not away then return cancel(r,why) end
        if r.passenger and not w.alive() then
            if phase~="pickup" and phase~="board" then return cancel(r,"lost") end
            replacePassenger(r)
            phase = "pickup"
        end
        if phase=="pickup" or phase=="board" or phase=="drive" then
            if command=="skip" then
                if r.confirm then return cancel(r,"cancelled") end
                r.confirm = true
            elseif r.confirm and (command=="accept" or command=="back") then
                r.confirm = nil
            end
        end
        if (phase=="pickup" or phase=="board") and r.boardTime then
            r.boardTime += dt
            r.boardRemaining=math.max(0,BOARD_LIMIT-r.boardTime)
            -- A confirmed seat at exactly 30 s wins. A late seat cannot start a fare.
            if r.boardTime>BOARD_LIMIT+EPSILON or (phase=="pickup" and r.boardTime+EPSILON>=BOARD_LIMIT) then
                w.boardEvent("timeout, order cancelled",r.boardTime)
                return cancel(r,"blocked")
            end
        end
    end

    if r.phase == "checking" then
        if phase == "checking" then r.elapsed += dt end
        -- The receipt stays visible briefly while the next route is checked.
        if r.receipt then
            if command=="accept" then return finish(r,nil) end
            if command=="skip" or r.elapsed>=2 then r.receipt=nil end
        elseif command=="skip" then return finish(r,nil) end
        if not r.meters then
            local route = w.roads(r.elapsed-r.probeStart)
            if route == false or (route==nil and r.elapsed>=10) then
                if not r.replanned and r.elapsed<5 and w.plan(nil) then
                    r.replanned, r.probeStart = true, r.elapsed
                    return
                end
                route = w.fallbackPickup()
                if not route then return finish(r,"road") end
            end
            if route then
                r.meters, r.estimate = route.pickup, route.pickupEstimate
                r.tripMeters, r.tripEstimate, r.tripSource = route.trip, route.tripEstimate, route.source
            end
        end
        if r.meters and r.elapsed+EPSILON >= r.delay then
            if r.city then
                local reason = quote(r,player)
                if reason then return finish(r,reason) end
            end
            r.id += 1
            r.phase, r.remaining, r.receipt = "offer", r.offerDuration, nil
            r.from,r.to = w.from,w.to
            w.remember(false)
            return "alert"
        end
    elseif phase == "offer" then
        r.remaining -= dt
        local expired = r.remaining < 1e-6
        if expired or command == "skip" then
            finish(r, if expired then "expired" else "skipped")
        elseif command == "accept" then
            if not w.route(false) then return cancel(r,"road") end
            if r.profile and r.profile.beginDay and w.gameMinute then
                r.profile.beginDay(w.gameMinute())
            end
            r.phase, r.scan, r.signalled = "pickup", 0, false
            r.waiting = nil
            r.stageTime, r.replacements, r.boardTime, r.failedSeat = 0, 0, nil, nil
            r.boardStage,r.passengerDistance,r.boardRemaining="search",nil,nil
            w.preparePassenger(0)
            r.distance = w.range(false)
            if r.distance<=150 then stagePassenger(r,player,r.distance) end
        end
    elseif phase == "pickup" then
        local range = w.range(false)
        r.distance = range
        local stopped = range <= w.radius and w.stopped()
        if stopped and not r.boardTime then r.boardTime,r.boardRemaining=0,BOARD_LIMIT end
        r.waiting = if stopped then r.boardTime else nil
        r.stageTime += dt
        r.scan -= dt
        if not r.passenger then
            if stopped and not w.hasFreeSeat() then return cancel(r,"full") end
            if r.replacements>3 then return cancel(r,"blocked") end
            if r.replacements>0 and r.boardTime and not stopped then return end
            if r.scan<=EPSILON or (stopped and r.boardTime==0) then
                stagePassenger(r,player,range)
            end
        end
        if stopped then
            if not r.passenger then return end
            r.phase, r.reason = "board", nil
            r.stalled, r.attempt, r.seat, r.switched = 0, 0, nil, false
            r.entering = false
            r.best = {[0]=math.huge,math.huge,math.huge}
            board(r,0,player)
        elseif r.passenger then
            r.passengerDistance=w.passengerDistance()
            r.boardStage=if range<=w.radius then "stop" else "wait"
            if r.scan<=EPSILON or (not r.signalled and range<=42) then
                w.waitForCab(player,range)
                r.scan=0.2
                if range<=42 then r.signalled = true end
            end
        end
    elseif phase == "board" then
        board(r,dt,player)
    elseif phase == "drive" then
        r.elapsed += dt
        r.complaintTimer -= dt
        if r.urgent and r.rushWon==nil then
            r.seconds = math.max(0,r.limit-r.elapsed)
            if away and r.seconds==0 then r.rushWon = false end
        end
        -- A seat lookup can lag behind the in-vehicle flag after boarding.
        local actual = w.passengerSeat(r.seat)
        if actual==nil then
            if not r.seatMissing then Ride.trace(r,"seat_missing","mission=false") end
            r.seatMissing = true
            r.unseated += dt
            if r.unseated>=2 and w.clearOfVehicles() then return cancel(r,"lost") end
            -- A stale sitting flag must not block a verified occupant forever.
            if r.unseated>=2 and w.stillSeated(r.seat) then
                actual = r.seat
            elseif r.unseated>=STALL then
                return cancel(r,"lost")
            end
        else
            if r.seatMissing then Ride.trace(r,"seat_found","mission=false") end
            r.seat, r.unseated, r.seatMissing = actual, 0, false
        end
        if driverAbsent(r,away,dt) then return end
        if actual==nil and (not r.urgent or not w.riding()) then
            r.samples.missedSamples += 1
            r.samples.damageTimer = 0
            r.samples.motion.brakeGap = true
            return
        end
        local previousDistance = r.distance
        r.distance = w.range(true)
        local arrived = r.distance <= w.radius and w.stopped()
        local line = "grumble"
        local hit,major = r.quality.damage(r.samples,dt,arrived)
        local canComplain = r.complaintTimer<=EPSILON
        local complaint = r.quality.motion(r.samples,dt,hit or not canComplain or arrived or r.earlyStop)
        local braking = r.samples.motion.braked
        local newBrake = braking and (not r.brakeAt or r.elapsed-r.brakeAt>=6)
        if braking then r.brakeAt = r.elapsed end
        if hit then
            complaint = "damage"
            if major and not arrived and not r.earlyStop then
                line = "impact"
                if not r.lastCrash or r.elapsed-r.lastCrash>=3 then
                    r.crashes+=1
                    r.lastCrash = r.elapsed
                    if r.crashes>=2 then
                        requestStop(r)
                        warnPassenger(r,"stop","protest")
                        return
                    end
                end
            end
        end
        if r.earlyStop then
            if not w.stopped() then r.reason=nil; return end
            if not arrived then
                r.kerbTimer -= dt
                if r.kerbTimer>0 then return end
                r.kerbTimer = 0.5
                local ok,kerb = pcall(w.earlyKerb,r.seat)
                if not ok or not kerb then r.reason="move"; return end
                r.kerb = kerb
            else
                r.kerb = nil
            end
            r.reason = nil
            arrived = true
        end
        -- Count the interval up to the first stop, including the deadline.
        -- A delayed exit task must not cost the driver the bonus.
        if r.urgent and r.rushWon==nil and (arrived or r.seconds==0) then
            r.rushWon = arrived and r.elapsed<=r.limit+EPSILON
        end
        if arrived and w.leave() then
            Ride.trace(r,"leave",if r.earlyStop then "reason=early_stop" else "reason=arrival")
            r.phase, r.elapsed, r.retry, r.duration, r.confirm = "exit", 0, 8, r.elapsed, nil
            local unhappy = not r.rushWon and r.quality.unhappy(r.samples,r.urgent)
            r.farewell = if unhappy then "curt" else "bye"
            r.reaction, r.reactionTime = nil,nil
            local ok,said = pcall(w.say,if r.thanked and not unhappy then "goodbye" else r.farewell)
            r.saidBye = ok and said==true
        elseif not r.earlyStop and complaint and (canComplain or major) then
            warnPassenger(r,complaint,line)
        elseif not r.earlyStop and not arrived and actual~=nil and newBrake
            and not r.brakeVoice and not r.thanked and r.elapsed>=6 and canComplain and r.distance>45 then
            -- A busy voice can react to a later event. Never reserve a complaint slot.
            local ok,said = pcall(w.say,"brake")
            r.brakeVoice = ok and said==true
        elseif not r.earlyStop and not arrived and r.thanked==nil and r.distance>w.radius
            and r.distance<=math.clamp(r.initialGap*0.15,45,120)
            and r.distance<previousDistance and not r.samples.motion.braking
            and (not r.brakeAt or r.elapsed-r.brakeAt>=6)
            and r.elapsed>=10 and r.samples.damageLoss==0 and r.samples.motion.strikes==0 and r.complaintTimer<=0
            and r.samples.health and actual~=nil and not w.stopped() then
            local ok,said = pcall(w.say,"thanks")
            r.thanked = ok and said==true
        end
    elseif phase == "exit" then
        r.elapsed += dt
        r.quality.damage(r.samples,dt,false)
        local ready = if r.kerb then w.atKerb(r.kerb) else w.stopped() and w.range(true) <= w.radius
        if r.elapsed >= STALL then
            cancel(r,"blocked")
        elseif w.outside() then
            if ready then
                if not r.saidBye then pcall(w.say,if r.thanked and r.farewell=="bye" then "goodbye" else r.farewell) end
                settle(r,player)
            else cancel(r,"blocked") end
        elseif r.elapsed >= r.retry then
            r.reason = "move"
            if ready and r.kerb then
                local ok,kerb = pcall(w.earlyKerb,r.seat)
                if not ok or not kerb then
                    r.retry = r.elapsed + 0.5
                    return
                end
            end
            if ready and w.leave() then
                Ride.trace(r,"leave","reason=arrival_retry")
                r.retry = r.elapsed + 8
            end
        end
    end
    return nil
end

function Ride.step(r: {phase: Phase, receipt: Receipt?}, player, dt: number, command: string?)
    local previous = r.receipt
    local ok, event = pcall(update,r,player,dt,command)
    -- Settlement may already have started (or failed) the next search on this frame.
    local settled = if previous~=r.receipt then r.receipt else nil
    if ok then return event, nil, settled end
    if r.phase ~= "receipt" and r.phase ~= "cancel" then pcall(cancel,r,"offline") end
    return "error", event, settled
end

return function(quality)
    local controller = table.clone(Ride)
    function controller.new(world, ratings, saveRatings, random, city, profile)
        return new(quality, world, ratings, saveRatings, random, city, profile)
    end
    return controller
end
