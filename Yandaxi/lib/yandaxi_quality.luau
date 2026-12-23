--!strict
-- One sample history per confirmed boarding. No routing, money, storage or UI.
local Quality = {}
local EPSILON = 1e-6
local TURN_SPEED = 45/3.6
local SLIDE_SPEED = 25/3.6
local TURN_ACCELERATION = 10
local REQUEST_LIMIT = 12
local TURN_DURATION = 0.8
type Health = {body:number, engine:number}
type Telemetry = {
    health: () -> Health?,
    motion: () -> (number?,number?,number?),
}
type Motion = {time:number, fast:number, turn:number, cooldown:number, strikes:number,
    x:number?, y:number?, braking:boolean?, braked:boolean?, brakeGap:boolean?, direction:number, reason:string?,
    warning:("current"|"pending"|"given")?, turnState:("hard"|"requested"|"penalized")?}
export type Samples = {
    world:Telemetry, motion:Motion, health:Health?, damageLoss:number, takingDamage:boolean,
    missedSamples:number, engineWear:boolean, damageTimer:number,
}

function Quality.new(world: Telemetry): Samples
    return {world=world, health=world.health(),
        motion={time=0,fast=0,turn=0,direction=0,cooldown=0,strikes=0},
        damageLoss=0,takingDamage=false,missedSamples=0,engineWear=false,damageTimer=0}
end

local quality = {
    {loss=0.20, stars=1},
    {loss=0.10, stars=2},
    {loss=0.03, stars=3},
    {loss=0.00, stars=4},
}

-- Motion samples at ~5 Hz. Require sustained lateral force or a slide,
-- not one noisy frame. Straight-line braking never counts as a turn.
-- The returned key drives speech. Only a strike changes the receipt reason.
local function sampleMotion(r: Samples,dt: number): string?
    local m = r.motion
    m.time += dt
    if m.time+EPSILON<0.2 or m.strikes>=2 then return nil end
    local t = m.time
    m.time=0
    local ok,x,y,side = pcall(r.world.motion)
    if not ok or not x or not y or not side or t>0.5 then
        m.x,m.fast,m.turn,m.braking=nil,0,0,false
        return nil
    end
    local speed = math.sqrt(x*x+y*y)
    -- Two consecutive deceleration samples avoid a single noisy velocity change.
    -- This signal is only for passenger audio, independent of strikes.
    local previous = if m.x and m.y then math.sqrt(m.x*m.x+m.y*m.y) else 0
    local braking = not m.brakeGap and previous>=12 and previous-speed+EPSILON>=8*t
        and math.abs(side)<SLIDE_SPEED
    m.braked = braking and m.braking==true
    m.braking, m.brakeGap = braking, false
    local lateral = if m.x and m.y and speed>0 then (x*m.y-y*m.x)/(speed*t) else 0
    m.x,m.y=x,y
    m.cooldown=math.max(0,m.cooldown-t)
    -- Prefer the actual change of course when both signals qualify.
    -- The first sample after reversing starts a new interval.
    local direction = 0
    local sliding = math.abs(side)>=SLIDE_SPEED
    if speed>TURN_SPEED then
        if math.abs(lateral)>=TURN_ACCELERATION then direction=math.sign(lateral)
        elseif sliding then direction=math.sign(side) end
    end
    if direction==0 or direction~=m.direction or m.turn==0 then
        -- A later slide can only upgrade its own turn.
        if m.warning=="current" then m.warning="pending" end
        m.turn,m.turnState=0,nil
    end
    m.direction=direction
    -- Keep watching the same turn through cooldown. A late peak upgrades
    -- the request to one penalty without repeating the passenger's line.
    local hard = math.abs(lateral)>REQUEST_LIMIT+EPSILON or sliding
    if m.turnState=="requested" and hard then
        m.reason,m.turnState="turn","penalized"
        if m.warning=="current" then m.warning=nil end
        m.strikes+=1
    end
    if m.cooldown>0 or m.strikes>=2 then return nil end
    m.fast = if speed>120/3.6 then m.fast+t else 0
    if m.fast+EPSILON>=3 then
        m.reason="speed"
        m.turn=0
    else
        if direction==0 or m.turnState=="requested" or m.turnState=="penalized" then return nil end
        m.turn+=t
        if hard then m.turnState="hard" end
        if m.turn+EPSILON<TURN_DURATION then return nil end
        if m.warning~="given" and m.turnState~="hard" then
            m.warning,m.turnState=m.warning or "current","requested"
            m.fast,m.cooldown=0,4
            return nil
        end
        m.reason,m.turnState="turn","penalized"
    end
    m.strikes+=1
    m.fast,m.cooldown=0,4
    return m.reason
end

-- Ride can reserve speech for an impact or a previous complaint. Coalesce
-- borderline turns until the first request can actually be presented.
function Quality.motion(r: Samples,dt: number, deferRequest: boolean?): string?
    r.motion.braked = false
    local event = sampleMotion(r,dt)
    local warning = r.motion.warning
    if not deferRequest and event~="speed" and (warning=="current" or warning=="pending") then
        r.motion.warning="given"
        return "turn"
    end
    return event
end

-- Health channels are fractions. Track new lows from boarding so a rebound
-- cannot replay an impact. Advance the baseline even for ignored wear.
local function sampleDamage(r: Samples): (boolean?,boolean?)
    local health = r.world.health()
    local low = r.health
    if not low or not health then
        r.missedSamples += 1
        return nil,nil
    end
    local body = math.max(0,low.body-health.body)
    local engine = math.max(0,low.engine-health.engine)
    -- A damaged engine may keep deteriorating. Require a clear engine
    -- step, or a fresh loss on both channels above body sensor noise.
    -- Missed samples widen the wear window but never erase a body hit.
    local consecutive = r.missedSamples==0
    local wear = low.engine<1 and engine+EPSILON<0.005*(1+r.missedSamples)
    local combined = body>0.0001+EPSILON and not r.engineWear and r.missedSamples==0
    r.engineWear = wear and engine>EPSILON
    r.missedSamples = 0
    low.body = math.min(low.body,health.body)
    low.engine = math.min(low.engine,health.engine)
    if wear and not combined then engine = 0 end
    local hit = body+engine+EPSILON>=0.001
    local newHit = hit and not r.takingDamage
    r.takingDamage = hit
    if hit then r.damageLoss += body+engine end
    return newHit, newHit and consecutive and body+EPSILON>=0.08
end

function Quality.damage(samples: Samples, dt: number, arrived: boolean): (boolean,boolean)
    samples.damageTimer -= dt
    if (samples.damageTimer<=0 or arrived) and samples.health then
        samples.damageTimer = 0.5
        local hit,major = sampleDamage(samples)
        return hit==true,major==true
    end
    return false,false
end

function Quality.unhappy(samples: Samples, urgent: boolean): boolean
    return samples.damageLoss>0 or (not urgent and samples.motion.strikes>0)
end

function Quality.score(r: Samples, urgent: boolean): (number?,string?)
    if sampleDamage(r)==nil then return nil,nil end
    local loss = r.damageLoss
    local stars = 5
    if loss > 0 then
        for _,band in quality do
            if loss + EPSILON >= band.loss then
                stars = band.stars
                break
            end
        end
    end
    local why: string?
    if not urgent then
        stars = math.max(1,stars-r.motion.strikes)
        why = r.motion.reason
    end
    if loss>0 then why = if why then "damage_"..why else "damage" end
    return stars, why
end

return Quality
