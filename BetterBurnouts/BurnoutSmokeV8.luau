-- Burnout Smoke V8 | VISE 1.0.2.1
local vehicles=require("vehicle_helpers")
local n=vise.native
local call=n.call
local core=0xC27BFEA1
local clouds, ground, tracks = {}, {}, {}
local DENSE, PALE = 0x60F8F9E7, 0xA7B518BA
-- After the first stage, add a cooler, wider ground layer over another 6 seconds.
local EXTRA_LIMIT, SECOND_MS = 8, 6000
local sustained, extraDue, extraIndex = 0, 0, 0
local paleSeen, warned = false, false
-- Full throttle takes about 4.6 s to heat the tires. All times use the game clock.
local MAX_CLOUDS, BUILD_MS, LINGER_MS = 20, 4600, 12200
local ACCELERATE = 0x5B9FD4E2 -- INPUT_VEH_ACCELERATE
local heat, sampled, previousSpin, lastGas = 0, 0, nil, 0
local canReadGas = true
local function smooth(x)
    x=math.max(0,math.min(1,x))
    return x*x*(3-2*x)
end
local function updateHeat(now)
    local dt=math.min(220,math.max(0,now-sampled))
    sampled=now
    local gas=0
    if canReadGas then
        local ok,value=pcall(call,"PAD::GET_CONTROL_NORMAL","i32,u32->f32",0,ACCELERATE)
        if ok and type(value)=="number" and value==value then
            gas=math.min(1,math.abs(value))
        else
            canReadGas=false
        end
    end
    -- A few runners do not expose the accelerator even during a confirmed burnout.
    if gas>0.03 then lastGas=now end
    local input=gas
    if gas<=0.03 and (lastGas==0 or now-lastGas>350) then input=0.85 end
    local target=0.32+0.68*input
    local change=dt*(0.42+0.58*input)/BUILD_MS
    if heat<target then heat=math.min(target,heat+change)
    else heat=math.max(target,heat-dt/2400) end
    if heat>=0.86 and input>=0.60 then
        sustained=math.min(1,sustained+dt*input/SECOND_MS)
    else
        sustained=math.max(0,sustained-dt/3300)
    end
    previousSpin=now
end
local sequence=0
local car, due, last, chosen=nil,0,0,nil
local failed, marksOff, logged=false,false,false
local function clear()
    for _,pool in ipairs({clouds,ground}) do
        for _,c in ipairs(pool) do
            pcall(call,"GRAPHICS::STOP_PARTICLE_FX_LOOPED","i32,b->",c.id,false)
        end
    end
    ground,sustained,extraDue,extraIndex={},0,0,0
    clouds,tracks,car,due={},{},nil,0
    previousSpin,heat,sampled,lastGas=nil,0,0,0
end
local function move(now,pool)
    for i=#pool,1,-1 do
        local c=pool[i]
        local age=now-c.time
        local t=age/c.life
        if t>=1 then
            call("GRAPHICS::STOP_PARTICLE_FX_LOOPED","i32,b->",c.id,false)
            table.remove(pool,i)
        else
            -- Follow the road behind the wheel first. The heavier plumes
            -- take a few seconds to curl up the sides and cross the roof.
            local roll=1-math.exp(-age/950)
            local wrap=smooth((age-c.delay)/c.crossTime)
            local lift=smooth((age-900)/4500)
            local phase=c.phase+age*c.rate
            local curl=roll*(0.16+0.23*c.strength)
            local along=-c.back*roll+c.reach*wrap+curl*math.sin(phase)
            local across=c.spread*roll+c.cross*wrap+curl*math.cos(phase*0.83)
            local height=0.04+lift*c.rise+c.lateRise*t*t+0.12*roll*(1+math.sin(phase*0.76))
            -- Slow shared drift in world coordinates, even after the car leaves.
            local drift=t*(0.55+1.30*t)
            call("GRAPHICS::SET_PARTICLE_FX_LOOPED_OFFSETS","i32,v3,v3->",c.id,
                c.x+c.fx*along+c.rx*across+0.73*drift,c.y+c.fy*along+c.ry*across+0.36*drift,c.z+height,0,0,0)
            if now>=c.fade then
                call("GRAPHICS::SET_PARTICLE_FX_LOOPED_ALPHA","i32,f32->",c.id,c.alpha*smooth((1-t)/0.55))
                c.fade=now+120
            end
        end
    end
end
local function mark(now,side,x,y,z,fx,fy)
    local out,normal=buffer.create(4),buffer.create(16)
    if not call("MISC::GET_GROUND_Z_AND_NORMAL_FOR_3D_COORD","v3,buf,buf->b",x,y,z+0.6,out,normal) then return end
    local ground=buffer.readf32(out,0)
    if not (math.abs(ground-z)<0.65) then return end
    z=ground+0.012
    local p=tracks[side]
    if p then
        local d=(p.x-x)^2+(p.y-y)^2
        if d<0.09 then
            if now-p.time<650 or p.passes>=3 then return end
            p=nil
        end
        if p and (d>6.25 or math.abs(p.z-z)>0.5) then p=nil end
    end
    local passes=1
    local ex,ey=x,y
    if not p then
        passes=tracks[side] and math.min(3,tracks[side].passes+1) or 1
        p={x=x-fx*1.05,y=y-fy*1.05,z=z}
        ex,ey=x+fx*0.25,y+fy*0.25
    end
    call("GRAPHICS::_START_SCRIPT_TRAIL_DECALS","f32->",0.34)
    local ok,err=pcall(function()
        local function point(a,b,c)
            call("GRAPHICS::_ADD_TRAIL_DECAL_INFO","v3,f32->",a,b,c,1.0)
        end
        for j=0,6 do
            local f=j/6
            point(p.x+(ex-p.x)*f,p.y+(ey-p.y)*f,p.z+(z-p.z)*f)
        end
    end)
    call("GRAPHICS::END_SKIDMARK_DECALS","->")
    if not ok then error(err) end
    tracks[side]={x=x,y=y,z=z,time=now,passes=passes}
    if not logged then vise.log("BurnoutSmokeV8: submitted ground skid trail") logged=true end
end
local function reserve(pool,limit)
    if #pool>=limit then
        local old=table.remove(pool,1)
        call("GRAPHICS::STOP_PARTICLE_FX_LOOPED","i32,b->",old.id,false)
    end
end
local function spawn(effect,x,y,z,size)
    call("GRAPHICS::USE_PARTICLE_FX_ASSET","u32->",core)
    return call("GRAPHICS::_START_PTFX_LOOPED_AT_COORD","u32,v3,v3,f32,b,b,b,b,i32->i32",
        effect,x,y,z,0,0,0,size,false,false,false,false,0)
end
local function add(pool,c)
    table.insert(pool,c)
    call("GRAPHICS::SET_PARTICLE_FX_LOOPED_ALPHA","i32,f32->",c.id,c.alpha)
end
local rear={1.60,0.78,1.15,0.44,0.87}
local front={0.20,2.70,0.60,3.55,1.90}
local function groundPuff(now,side,x,y,z,fx,fy,rx,ry,boost,slow)
    -- Separate particle budget. Never duplicate the dense effect on failure.
    if chosen~=DENSE then return end
    reserve(ground,EXTRA_LIMIT)
    local id=spawn(PALE,x,y,z,1.40+1.90*boost)
    if not id or id<=0 then
        if not warned then vise.log("BurnoutSmokeV8: pale effect unavailable") warned=true end
        return
    end
    local band=extraIndex%4
    add(ground,{id=id,time=now,fade=now+120,x=x,y=y,z=z,
        phase=extraIndex*1.8-side,rate=0.0026+band*0.00025,
        life=13100+2450*boost+band*260,alpha=0.50+0.45*boost,strength=0.75,
        delay=1400,crossTime=4800,lateRise=0.42,
        back=0.75+band*0.7,reach=slow*(band%2==0 and 2.5 or 0.30),
        spread=0.90+band*0.41,cross=0.55+boost*0.30,
        rise=0.12+0.065*band,rx=rx,ry=ry,fx=fx,fy=fy})
    if not paleSeen then vise.log("BurnoutSmokeV8: pale ground smoke active") paleSeen=true end
end
local function wheel(now,side,hash,emit,slow,extra,fx,fy)
    local function offset(a,b,c)
        return call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",car,a,b,c)
    end
    local x,y,z=offset(side*0.81,-1.32,-0.29)
    if not z then return end
    local bone=call("ENTITY::_GET_INDEX_OF_ENTITY_BONE","h,i32->i32",car,hash)
    if bone and bone>0 then
        local a,b,c=call("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE","h,i32->v3",car,bone)
        if c and (a-x)^2+(b-y)^2<0.64 and math.abs(c-z)<0.8 then x,y,z=a,b,c-0.20 end
    end
    if not marksOff then
        local ok,reason=pcall(mark,now,side,x,y,z,fx,fy)
        if not ok then marksOff=true vise.log("BurnoutSmokeV8 marks paused: "..tostring(reason)) end
    end
    if not emit then return end
    local rx,ry=side*fy,-side*fx
    x,y,z=x+rx*0.15,y+ry*0.15,z+0.07
    local strength=smooth(heat)
    local boost=smooth(sustained)
    local size=0.72+2.63*strength+0.62*boost
    local alpha=0.22+0.78*strength-0.065*boost
    local wrap=smooth((heat-0.27)/0.68)*slow
    local lane=sequence%5+1
    local life=3700+(LINGER_MS-3700)*strength+2600*boost+((sequence*421)%1300)-650
    reserve(clouds,MAX_CLOUDS)
    local effect=chosen or DENSE
    local id=spawn(effect,x,y,z,size)
    if not chosen and (not id or id<=0) then
        effect=PALE
        id=spawn(effect,x,y,z,size)
    end
    if id and id>0 then
        -- Gradually restore the V5 sweep, keeping the hood clear at first.
        add(clouds,{id=id,time=now,fade=now+120,x=x,y=y,z=z,
            phase=sequence*2.4+side,rate=0.0032+0.00021*(sequence%6),
            life=life,alpha=alpha,strength=strength,delay=1250+210*(sequence%4)-640*boost,
            crossTime=3300-1130*boost,lateRise=0.76,
            back=rear[lane]*(0.55+0.70*strength)*(1-0.30*boost),
            reach=(front[lane]+0.78*boost)*wrap,
            spread=0.38+0.24*(sequence%4)+0.18*boost,
            cross=wrap*(0.38-0.72*(sequence%3)-0.25*boost),
            rise=(0.38+0.33*(sequence%4))*(0.35+0.65*strength)+0.26*boost,
            rx=rx,ry=ry,fx=fx,fy=fy})
        if not chosen then vise.log("BurnoutSmokeV8 effect: "..string.format("%08X",effect)) end
        chosen=effect
    elseif not chosen then
        vise.log("BurnoutSmokeV8: effects unavailable")
        due=now+2000
    end
    if extra then groundPuff(now,side,x,y,z,fx,fy,rx,ry,boost,slow) end
end
local poll=0
local function tick()
    local now=call("MISC::GET_GAME_TIMER","->u32")
    if now<last then clear() poll=0 end
    last=now
    move(now,clouds)
    move(now,ground)
    if now<poll then return end
    poll=now+65
    local ped=call("PLAYER::PLAYER_PED_ID","->h")
    local v=ped and n.handle_valid(ped) and vehicles.current_vehicle(ped)
    if not v or call("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",v,-1)~=ped then
        car=nil
        return
    end
    if not call("VEHICLE::IS_VEHICLE_IN_BURNOUT","h->b",v) then
        if car and (car~=v or not previousSpin or now-previousSpin>360) then car=nil end
        return
    end
    if car~=v or not previousSpin or now-previousSpin>360 then
        car,tracks,due,sequence=v,{},now,0
        heat,sampled,lastGas=0,now,0
        sustained,extraDue,extraIndex=0,now,0
    end
    updateHeat(now)
    local emit=now>=due
    local slow=1
    if emit then
        local speed=call("ENTITY::GET_ENTITY_SPEED","h->f32",v) or 0
        slow=1-smooth((speed-0.7)/4.5)
        local interval=510-285*smooth(heat)
        if #clouds>=MAX_CLOUDS then interval=math.max(interval,465*slow) end
        due=now+interval
        if not call("STREAMING::HAS_NAMED_PTFX_ASSET_LOADED","u32->b",core) then
            call("STREAMING::REQUEST_NAMED_PTFX_ASSET","u32->",core)
            emit=false
        end
    end
    local extra=emit and sustained>=0.10 and now>=extraDue
    if extra then extraDue=now+1300-400*smooth(sustained) end
    local ox,oy=call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",v,0,0,0)
    local ax,ay=call("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",v,0,1,0)
    if not oy or not ay then return end
    wheel(now,-1,0x6512E1D6,emit,slow,extra,ax-ox,ay-oy)
    wheel(now,1,0x638BE088,emit,slow,extra,ax-ox,ay-oy)
    if extra then extraIndex=extraIndex+1 end
    if emit then sequence=sequence+1 end
end
vise.on_tick(function()
    if failed or not n.available() then return end
    local ok,reason=pcall(tick)
    if not ok then failed=true clear() vise.log("BurnoutSmokeV8 paused: "..tostring(reason)) end
end)
vise.on_unload(clear)
vise.log("BurnoutSmokeV8 loaded")
