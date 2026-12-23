local Display = require("../scripts/lib/yandaxi_display")
local UI = require("../scripts/lib/yandaxi_ui")
local function driverKey(u,v)
    for name,c in UI.driverCells do
        if math.round(u*2048)==c[1] and math.round(v*2048)==c[2] then return name end
    end
    error("unrecognized driver sprite")
end
local Ride = require("./controller")
local Atlas = require("../scripts/lib/yandaxi_atlas")
local Game = require("./game")
local create = require("./fake_world")

do
    local s=create()
    local t={HOURS=23,MINUTES=59,DAY_OF_MONTH=31,MONTH=11,YEAR=2023}
    function s.host.native.call(name,sig,...)
        local k=name:match("^CLOCK::GET_CLOCK_(.+)")
        if k then assert(sig=="->i32") return t[k] end
        return s.call(name,sig,...)
    end
    local world=Game.new(s.host,s.dispatch)
    local now=world.gameMinute()
    t.YEAR,t.MONTH,t.DAY_OF_MONTH,t.HOURS,t.MINUTES=2024,0,1,0,0
    assert(world.gameMinute()==now+1)
    t.MONTH,t.DAY_OF_MONTH=1,29
    now=world.gameMinute()
    t.MONTH,t.DAY_OF_MONTH=2,1
    assert(world.gameMinute()==now+1440)
    t.MINUTES=0/0
    assert(not world.gameMinute())
    t.MINUTES,t.MONTH,t.DAY_OF_MONTH=0,1,30
    assert(not world.gameMinute())
    s.missing="CLOCK::GET_CLOCK_YEAR"
    t.DAY_OF_MONTH=1
    assert(not world.gameMinute())
end
print("PASS game clock, midnight, leap day and unavailable values")

-- Keep the real model, outfit, spawn and seat checks. Only the native
-- responses and pickup/destination are supplied by the offline fixture.
local function casting(timer,hour)
    local s=create()
    s.clockReads,s.timerReads=0,0
    function s.host.native.call(name,sig,a,...)
        if name=="MISC::GET_GAME_TIMER" then
            s.timerReads+=1
            return timer
        end
        if name=="CLOCK::GET_CLOCK_HOURS" then
            s.clockReads+=1
            return hour
        end
        if name=="AUDIO::PLAY_PED_AMBIENT_SPEECH_NATIVE" and s.contexts then
            assert(s.inside and a==s.fare and sig=="h,sbuf->b")
            local context=buffer.readu32((...),0x10)
            table.insert(s.contexts,context)
            return context==s.acceptContext
        end
        if name=="VISE::_REQUEST_MODEL_OUTFIT" then
            table.insert(s.attempts,a)
            table.insert(s.ids,(...))
            if s.requestErrors and s.requestErrors>0 then
                s.requestErrors-=1
                error("outfit request failed")
            end
            s.noOutfit=s.available and s.available[a]~=(...)
        elseif name=="MISC::_HAS_OUTFIT_REQUEST_LOADED" and s.pollError then
            error("outfit poll failed")
        elseif name=="STREAMING::HAS_MODEL_LOADED" and s.modelError then
            error("model poll failed")
        end
        return s.call(name,sig,a,...)
    end
    local w=Game.new(s.host,s.dispatch)
    function s.begin(label,to,area)
        s.attempts,s.ids,s.now={},{},0
        s.pickup={x=1715.5,y=174.1,z=2.1,label=label,area=area}
        s.destination={x=1744.4,y=1317.8,z=2.9,label=to}
        s.x,s.y,s.z=s.pickup.x,s.pickup.y,s.pickup.z
        assert(not w.prepare(s.player,0))
        w.preparePassenger(0)
        return s.loading
    end
    function s.poll(now,range)
        assert(now>=s.now)
        s.now,s.log=now,nil
        return w.stagePassenger(s.player,range or 230,now)
    end
    function s.replace(n)
        w.releasePassenger()
        s.now=0
        w.preparePassenger(n)
    end
    function s.resolveLook()
        for _=1,16 do
            if s.loading then break end
            local before=#s.attempts
            local ready,expired=s.poll(s.now+0.2)
            assert(not ready and #s.attempts-before<=4)
            if s.loading then assert(not s.log or not s.log:find("outfit unavailable")) end
            if expired then break end
        end
        return s.loading
    end
    function s.finish(seated)
        assert(s.poll(s.now+0.2,0) and s.applied==s.fare and not s.hidden)
        w.boardEvent("selected",0,0)
        if seated then
            s.inside,s.sitting=true,0
            local seat=w.passengerSeat(0)
            assert(seat==0)
            local r=Ride.new(w,nil,nil,s.random)
            r.phase,r.seat,r.passenger,r.boardTime="board",seat,true,0
            local event,err=Ride.step(r,s.player,1,nil)
            assert(event~="error" and r.phase=="drive" and r.seat==seat,tostring(err))
            s.inside,s.sitting=false,nil
        end
        w.release()
        s.arrival=false
        assert(not s.loading and not s.outfit and not s.claimed)
        return s.spawn.model
    end
    return s,w
end

do
    local expected={0xDA68DAB1,0x01C388B2,0x9C023ECA,0x9123729A}
    for success=1,5 do
        local s=casting()
        s.contexts,s.acceptContext={},expected[success]
        s.begin(297,17)
        s.finish(true)
        assert(#s.contexts==math.min(success,4))
        for i,context in s.contexts do assert(context==expected[i]) end
    end
    print("PASS greeting stops at first accepted context or runs out silently")
end

local catalog,known={},{}
for _,entry in require("../scripts/lib/yandaxi_models") do
    catalog[entry.model]=entry
    known[entry.model]=entry.outfit
end

-- Replay the private stream with the same timer, never the dispatch RNG.
local function firstLook(timer,hour,label,area)
    local s,w=casting(timer,hour)
    local model=s.begin(label,22,area)
    assert(model and s.draws==0 and s.scans==0 and #s.attempts==1)
    w.release()
    assert(not s.loading and not s.outfit and s.freed==1)
    return catalog[model].style,model
end

do
    -- Timer 6 selects the venue, timer 1 the district, timer 0 general.
    for label,style in {[91]="office",[8]="sport",[273]="street",[2]="beach",[4]="industrial",
        [212]="port",[277]="airport",[44]="rural",[180]="club",[140]="luxury",[129]="tourist",[241]="local"} do
        assert(firstLook(6,12,label,24)==style)
        assert(firstLook(1,12,label,24)=="office")
    end
    assert(firstLook(6,nil,0,18)=="airport")
    assert(firstLook(6,nil,999,25)=="port")
    assert(firstLook(0,nil,8,18)==firstLook(0,nil,2,25))
    assert(firstLook(nil,nil,0,nil))
    local _,day=firstLook(6,12,8,24)
    local _,other=firstLook(8,12,8,24)
    assert(day~=other)
    assert(firstLook(7,12,2,33)=="sport" and firstLook(7,23,2,33)=="club")
    print("PASS venue, district, general, time of day, varying first faces and missing clock")
end

do
    local function withTime(timer,clock,now)
        local s=casting(timer,12)
        s.host.time={clock=clock,now=now}
        local first=s.begin(8,22,24)
        assert(first and #s.attempts==1)
        s.finish(false)
        assert(#s.attempts==1 and s.timerReads==1)
        return first
    end
    local function failed() error("clock unavailable") end
    local six=withTime(6)
    assert(six==withTime(6,failed) and six==withTime(6,function() return math.huge end))
    assert(six==withTime(nil,function() return 0/0 end,function() return 6 end))
    assert(six~=withTime(nil,failed,function() return 8 end))
    assert(six~=withTime(6,function() return 0.000002 end))
    assert(withTime(nil,failed,failed)==withTime(nil))
    print("PASS injected steady clock and wall time, invalid or throwing time sources")
end

do
    local points=require("../scripts/lib/yandaxi_places")
    local areas,count={},0
    for _,p in points do
        local style=firstLook(1,nil,p.label,p.area)
        assert(style==firstLook(6,nil,0,p.area))
        if not areas[p.area] then
            areas[p.area]=style
            count+=1
        end
        assert(areas[p.area]==style)
    end
    assert(count==57 and #points==362)
    for id,style in {[24]="office",[33]="beach",[20]="street",[22]="rural",[48]="industrial",
        [25]="port",[18]="airport",[56]="sport",[46]="luxury",[5]="tourist",[47]="local"} do
        assert(areas[id]==style)
    end
    print("PASS all pickup points inherit a district, including label zero")
end

do
    local a,b=casting(8,12),casting(8,12)
    local last={}
    for i=1,80 do
        local model=a.begin(8,22,24)
        assert(model==b.begin(8,45,24) and a.outfitId==b.outfitId)
        assert(not last[model] or i-last[model]>20)
        last[model]=i
        assert(a.finish(true)==model and b.finish(true)==model)
    end
    assert(a.freed==80 and a.claims==80 and a.releases==80)
    print("PASS pickup-only choice, independent destinations and 20 confirmed rides without repeats")
end

do
    local s,w=casting(6,12)
    local history={}
    s.available=known
    for i=1,40 do
        s.begin(45,164)
        local model=s.resolveLook()
        assert(model and not table.find(history,model))
        if i<=20 then table.insert(history,model) end
        s.finish(i<=20)
    end
    s.available={}
    for _,model in history do s.available[model]=known[model] end
    for i=1,2 do
        s.begin(45,164)
        assert(s.resolveLook()==history[i])
        -- Four unused known pairs are tried before the oldest seated model.
        local seen=0
        for _,model in s.attempts do if known[model] then seen+=1 end end
        assert(seen==5)
        s.finish(true)
    end
    w.forget()
    s.begin(45,164)
    assert(s.resolveLook())
    local attempts=0
    for _,model in s.attempts do if known[model] then attempts+=1 end end
    assert(attempts<5)
    s.finish(true)
    print("PASS cancellations do not age history, oldest eligible fallback and stale reset")
end

do
    local s=casting(6,12)
    -- Beach has no legacy pairs. Learn the shuffled order with every
    -- request refused, then accept only the very last authentic ID.
    s.available={}
    assert(not s.begin(2,22,24) and #s.attempts==4)
    assert(not s.poll(0,0) and #s.attempts==4)
    assert(not s.resolveLook() and #s.attempts==17+24 and not s.outfit and not s.loading)
    local candidate,ids,visited=s.attempts[1],{},{}
    for i,model in s.attempts do
        if i<=17 then
            assert(model==candidate and not ids[s.ids[i]])
            ids[s.ids[i]]=true
        else
            assert(known[model]==s.ids[i] and not visited[model] and ids[s.ids[i]])
            visited[model]=true
        end
    end
    for _=1,5 do
        local ready,expired=s.poll(4)
        assert(not ready and expired and #s.attempts==41 and s.spawns==0)
    end
    s.replace(1)
    assert(#s.attempts==45 and not s.loading)
    s.available=known
    s.replace(2)
    assert(#s.attempts==46 and known[s.loading] and s.attempts[42]~=s.loading)
    s.finish(true)
    local limited=casting(6,12)
    limited.available={[candidate]=s.ids[17]}
    assert(not limited.begin(2,22,24) and limited.resolveLook()==candidate and #limited.attempts==17)
    assert(limited.finish(true)==candidate and limited.freed==1)
    for label,style in {[2]="tourist",[277]="tourist",[212]="industrial"} do
        local fallback=casting(6,12)
        fallback.available=known
        fallback.begin(label,22,24)
        assert(known[fallback.resolveLook()] and #fallback.attempts==18)
        assert(catalog[fallback.loading].style==style)
        fallback.finish(true)
    end
    print("PASS bounded refusals, rare outfit compatibility and all 24 verified fallback pairs")
end

do
    local s=casting(6,12)
    s.requestErrors=1
    assert(not s.begin(2,22,24) and #s.attempts==1)
    assert(not s.poll(0) and #s.attempts==1)
    assert(s.resolveLook() and #s.attempts==2 and s.attempts[1]==s.loading and s.ids[1]==s.outfitId)
    s.finish(true)
    s.requestErrors=3
    assert(not s.begin(2,22,24) and not s.resolveLook() and #s.attempts==3)
    local _,expired=s.poll(s.now+0.2)
    assert(expired and not s.outfit and not s.loading)
    s.replace(1)
    assert(s.loading~=s.attempts[1] and known[s.loading]==s.outfitId)
    s.finish(true)
    print("PASS transient outfit exceptions retry the same pair within a bounded budget")
end

do
    local s=casting(6)
    local first=s.begin(0,22)
    assert(known[first])
    s.modelError=true
    assert(not s.poll(4.9,0) and s.loading==first and not s.freed)
    assert(not s.poll(5,0) and s.loading~=first and s.freed==1)
    s.modelError=false
    s.finish(true)
    print("PASS ordinary known first model keeps five seconds even on a failed nearby poll")
end

do
    local s,w=casting(6)
    local first=s.begin(2,22,33)
    local outfit=s.outfitId
    assert(not known[first] and catalog[first].style=="beach")
    s.finish(true)
    -- With only that new pair compatible, the oldest seated model returns
    -- after every legacy pair has been tried.
    s.available={[first]=outfit}
    s.begin(2,22,33)
    assert(s.resolveLook()==first and s.outfitId==outfit and #s.attempts==42)
    s.finish(true)
    s.available=known
    for _=1,20 do
        s.begin(0,22)
        assert(known[s.resolveLook()])
        s.finish(true)
    end
    s.available={[first]=outfit}
    s.begin(2,22,33)
    assert(s.resolveLook()==first and s.outfitId==outfit and #s.attempts==18)
    assert(s.attempts[1]~=first and catalog[s.attempts[1]].style=="beach")
    s.finish(false)
    w.forget()
    s.available={}
    s.begin(2,22,33)
    assert(not s.resolveLook() and #s.attempts==41)
    w.release()
    print("PASS last seated outfit participates in oldest and matching fallback until save reset")
end

do
    for _,mode in {"delayModel","lookPending","pollError","modelError"} do
        local s=casting(6,12)
        local first=s.begin(2,22,24)
        s[mode]=true
        assert(not s.poll(0.9) and s.loading==first)
        assert(not s.poll(1) and s.freed==1 and known[s.loading])
        local second=s.loading
        assert(not s.poll(5.9) and s.freed==1 and s.loading==second)
        assert(not s.poll(6) and s.freed==2 and known[s.loading] and s.loading~=second)
        s.replace(1)
        assert(s.freed==3 and known[s.loading] and s.loading~=second)
        assert(s.timerReads==1 and s.clockReads==1 and #s.attempts==4)
        s[mode]=false
        s.finish(true)
        assert(s.freed==4)
    end
    print("PASS model and outfit timeouts, replacement without reroll and request cleanup")
end

for _,lang in {"ru","en"} do
    local pics,freed,draws=0,0,0
    local ids,errors={},{}
    local function call(name,_,...)
        if name:find("MODEL") then return 42 end
        if name:find("RIGHT_HAND") then return nil end
        if name:find("LEFT_HAND") then return 1 end
        if name:find("GET_ENTITY_RENDER_TARGET_ID") then return 71 end
        if name:find("_ALLOCATE_RENDER_TARGET") then return 72 end
        if name:find("UPDATE_RENDER_TARGET") then table.insert(ids,select(3,...)) end
        if name:find("SPRITE") then draws+=1 end
        return nil
    end
    local screen=Display.new({
        native={call=call,handle_valid=function(id) return id==1 end},
        log=function(s) if s:find("failed") then table.insert(errors,s) end end,
        joaat=function(s) return #s end,
        gameui={picture_load=function()
            pics+=1
            if pics>=16 then return nil,"picture limit" end
            return pics
        end,picture_release=function() freed+=1 end},
    },Atlas)
    local ride=Ride.new({radius=12})
    ride.meters,ride.distance,ride.remaining=325,125,14
    ride.from,ride.to,ride.duration,ride.elapsed=1,2,20,16
    local bill={from=1,to=2,amount=32,tip=0,base=32,stars=5,income=32,result="bank"}
    ride.history={bill}
    for _,page in {"home","income","profile","checking","offer","pickup","board","drive","exit","receipt","record"} do
        ride.tab=if page=="income" or page=="profile" or page=="record" then page else nil
        ride.phase=if ride.tab then "home" else page
        if page=="receipt" then ride.receipt=bill end
        assert(screen.acquire(2))
        for _,pad in {"none","xbox","dualsense"} do
            assert(screen.draw(UI,ride,pad,lang),errors[1])
            screen.hud(UI,ride,pad,lang,"controls")
            if page=="offer" then screen.hud(UI,ride,pad,lang,"offer") end
        end
        if page=="home" then assert(ids[1]==72) end
    end
    ride.reaction,ride.reactionTime="damage",2
    screen.hud(UI,ride,"none",lang,"reaction")
    screen.hud(UI,ride,"none",lang,"marker",{x=.2,y=.3})
    screen.release()
    assert(#errors==0,errors[1])
    assert(#ids==2 and ids[2]==71 and draws>100 and freed==pics)
    print("PASS",lang,"all phone pages, folded card, restore, pictures",pics)
end

-- Inspect the actual sprite batch, including atlas lookup and clipping.
for _,lang in {"ru","en"} do
    local sprites,paths={},{}
    local screen=Display.new({
        native={call=function(name,_,id,_,x,y,w,h,_,_,_,_,alpha,u,v)
            assert(name:find("SPRITE"))
            local path=paths[id]
            local page=tonumber(path:match("atlas_"..lang.."(%d+)%.png"))
            if path=="media/yandaxi/atlas_city_"..lang..".png" then
                table.insert(sprites,{name="city",v=v,u=u})
                return
            end
            if path=="media/yandaxi/atlas_driver_"..lang..".png" then
                table.insert(sprites,{name=driverKey(u,v),x=x*1920,y=y*1080,w=w*1920,h=h*1080,slot=1,alpha=alpha})
                return
            end
            if not page then
                assert(path=="media/yandaxi/r_places.png",path)
                table.insert(sprites,{name="address",v=v,u=u})
                return
            end
            for file,cell in Atlas[lang] do
                if page==cell[1] and u*2048>=cell[2] and u*2048<cell[2]+cell[4]
                    and v*2048>=cell[3] and v*2048<cell[3]+cell[5] then
                    local slot=math.round((u*2048-cell[2]-0.5)*17/(cell[4]-1))+1
                    table.insert(sprites,{name=file,x=x*1920,y=y*1080,w=w*1920,h=h*1080,slot=slot,alpha=alpha})
                    return
                end
            end
            error("sprite outside atlas")
        end},
        gameui={picture_load=function(path)
            table.insert(paths,path)
            return #paths
        end},
        joaat=string.len,log=error,
    },Atlas)
    for _,case in {{"none","kb",15},{"xbox","xbox",9},{"dualshock","ps",1},{"dualsense","ps",0}} do
        table.clear(sprites)
        local economy=case[1]=="none"
        local offer={from=259,to=17,amount=if economy then 24 else 32,economy=economy,
            remaining=case[3],offerDuration=20,meters=if economy then 1049.5 else 5.6,estimate=economy}
        screen.hud(UI,offer,case[1],lang,"offer")
        local seen,addresses={},{}
        local digits,distance="",""
        local symbols=if lang=="ru" then "0123456789$.,kmc~" else "0123456789$.,kms~"
        for _,pic in sprites do
            seen[pic.name]=pic
            if pic.name=="digits.png" then digits..=symbols:sub(pic.slot,pic.slot) end
            if pic.name=="hud_distance.png" then distance..=symbols:sub(pic.slot,pic.slot) end
            if pic.name=="address" then table.insert(addresses,math.floor(pic.v*56+0.5)*6+math.floor(pic.u*6+0.5)) end
        end
        local card=seen.edgeBottom
        assert(card and card.x+card.w/2==1832 and card.y+card.h/2==958)
        assert(seen.city and seen["buttons"..case[2].."0"])
        local pickup=if not economy then "6m" elseif lang=="ru" then "~1,0km" else "~1.0km"
        assert(digits==pickup..case[3]..(if lang=="ru" then "c" else "s"),digits)
        assert(distance=="" and not digits:find("$",1,true))
        assert(#addresses==2 and addresses[1]==offer.from and addresses[2]==offer.to)
        local fill=seen["pixel.png"]
        if fill and fill.h>3.01 then fill=nil end
        if case[3]==0 then assert(not fill)
        else assert(math.abs(fill.w-174*case[3]/20)<1e-5) end
    end
    local budget=#paths
    assert(budget<=5)
    print("PASS",lang,"folded card anchor, tariff, pickup, endpoints, device buttons and countdown")
    for _,key in {"speed","turn","damage","stop"} do
        for _,left in {2.9,2,0.1} do
            table.clear(sprites)
            screen.hud(UI,{reaction=key,reactionTime=left},"none",lang,"reaction")
            local card=sprites[1]
            assert(card.name=="banner" and card.w==416 and card.h==92 and card.x==1624 and card.y==120)
            assert(sprites[3].name=="msg_"..(if key=="stop" then "earlyStop" else key))
            assert(math.abs(sprites[5].w-370*left/3)<0.001)
        end
    end
    assert(#paths==budget)
    print("PASS",lang,"passenger reaction in native HUD")
    for _,result in {"bank","wallet","unknown"} do
        table.clear(sprites)
        local bill={result=result,amount=26,base=24,tip=2,stars=if result=="wallet" then nil else 4}
        screen.hud(UI,{},"none",lang,"receipt",{bill=bill,rating=if bill.stars then 4.79 else nil,left=2})
        local seen,nums={},""
        for _,pic in sprites do
            assert(pic.y-pic.h/2>=73 and pic.y+pic.h/2<=283 and pic.x-pic.w/2>=1415)
            seen[pic.name]=(seen[pic.name] or 0)+1
            local glyph=("0123456789$.,"):sub(pic.slot,pic.slot)
            if pic.name=="digits.png" then nums..=glyph end
        end
        local rating=if lang=="ru" then "4,79" else "4.79"
        if result=="unknown" then
            assert(seen.msg_uncertain and nums=="" and not seen.bill and not seen["hud_bill_star.png"])
        else
            assert(seen["msg_"..result] and seen.bill==1 and seen.bill_tip)
            assert(nums=="$26$24$2"..(if bill.stars then rating else ""),nums)
            if bill.stars then assert(seen["hud_bill_star.png"]==4 and seen["hud_bill_empty.png"]==1)
            else assert(seen.msg_unrated and not seen["hud_bill_star.png"]) end
        end
    end
    print("PASS",lang,"mini receipt location, confirmed totals, tips, stars and rating")
    for kind,reasons in {cancel={"blocked","lost","exit","road","full"},
        offline={"driver","wanted","damage","unavailable","mission"},approach={"move"},late={"bonus"}} do
        for _,reason in reasons do
            for _,left in {3.9,2,0.1} do
                table.clear(sprites)
                screen.hud(UI,{},"none",lang,"notice",{kind=kind,reason=reason,left=left})
                local card,line=sprites[1],sprites[4]
                assert(#sprites==5 and card.name=="banner")
                local sub=if kind=="late" then "sub_late" elseif kind=="approach" then "sub_blocked" else "msg_why_"..reason
                assert(line.name==sub,line.name)
                assert(card.w==416 and card.h==92 and card.y==120 and card.x==1624)
                assert(math.abs(sprites[5].w-370*left/4)<0.001)
            end
        end
    end
    print("PASS",lang,"notice sprites, reasons, timing and position")
end

-- The old adapter tests also run without any optional streaming native.
-- Here we can control mesh load, on-screen status and the approach speed.
local places = require("../scripts/lib/yandaxi_places")
local function pickup(index, meters, timer, bike)
    local s=create()
    s.pickup,s.destination=places[index],places[if index==35 then 18 else 34]
    s.x,s.y,s.z=s.pickup.x-meters,s.pickup.y,s.pickup.z
    s.realPosition,s.mesh,s.timer=true,true,timer or 0
    s.walks,s.weather,s.collisions,s.screen={},0,0,0
    if bike then s.bike,s.notCar,s.seats=true,true,1 end
    function s.host.native.call(name,sig,a,b,...)
        if name=="MISC::GET_GAME_TIMER" then return s.timer end
        if name=="PATH::NAVMESH_REQUEST_PATH" and s.probes then
            s.probes+=1
            local id=s.call(name,sig,a,b,...)
            if s.bend then table.insert(s.nav,2,s.bend) end
            return id
        end
        if name=="MISC::GET_RAIN_LEVEL" then
            s.weather+=1
            return s.rain
        end
        if name=="STREAMING::REQUEST_COLLISION_AT_COORD" then
            assert(sig=="v3->" and a==s.pickup.x and b==s.pickup.y)
            s.collisions+=1
            return
        end
        if name=="PATH::IS_NAVMESH_LOADED_IN_AREA" then
            assert(sig=="v3,v3->b")
            if s.meshError then error("optional mesh query unavailable") end
            return s.mesh
        end
        if name=="ENTITY::IS_ENTITY_ON_SCREEN" then
            s.screen+=1
            return s.shown==true
        end
        if name=="TASK::TASK_STAND_STILL" then s.still=true end
        if name=="TASK::TASK_FOLLOW_NAV_MESH_TO_COORD" then
            table.insert(s.walks,{speed=buffer.readf32(b,0x18),timeout=buffer.readi32(b,0x20)})
        end
        if name=="TASK::TASK_ENTER_VEHICLE" then s.entrySpeed=select(3,...) end
        if name=="PED::SET_PED_KEEP_TASK" then
            assert(sig=="h,b->" and a==s.fare and b and s.claimed)
            s.kept=true
            return
        end
        return s.call(name,sig,a,b,...)
    end
    local r=Ride.new(Game.new(s.host,s.dispatch),nil,nil,s.random)
    function s.tick(dt,command)
        local event,err=Ride.step(r,s.player,dt or 0.25,command)
        assert(event~="error",tostring(err))
    end
    function s.range(m)
        s.at(1)
        s.x-=m
    end
    function s.cancel()
        s.tick(0,"skip")
        s.tick(0,"skip")
        assert(r.phase=="home" and s.writes==0 and not s.nav and not s.outfit and not s.loading)
    end
    s.tick(0,"accept")
    s.tick(2)
    assert(r.phase=="offer")
    s.tick(0,"accept")
    assert(r.phase=="pickup")
    return s,r
end

for _,poll in {true,false} do
    local s,r=pickup(30,245)
    s.manualSpawn=true
    for _=1,8 do if s.spawns==0 then s.tick() end end
    assert(s.spawns==1 and not r.passenger)
    s.mesh=false
    s.spawnArrival(true)
    if poll then s.tick() end
    assert(not r.passenger and s.hidden)
    s.cancel()
    assert(s.pendingReleased and s.releases==0)
end

for _,index in {30,28} do
    local s,r=pickup(index,330)
    s.tick()
    assert(not s.pavement and s.collisions==0 and s.spawns==0)
    s.range(270)
    s.mesh=false
    s.tick()
    assert(s.collisions==1 and s.spawns==0)
    s.mesh,s.inView=true,true
    s.tick(0.5)
    assert(s.collisions==1 and s.spawns==0)
    s.inView,s.navPending=false,true
    s.range(250)
    s.tick(0.5)
    assert(s.nav and s.spawns==0)
    s.navPending,s.renderPending=false,true
    s.tick()
    assert(s.spawns==1 and s.hidden and not r.passenger and not s.nav)
    s.renderPending,s.mesh=false,false
    s.tick()
    assert(s.hidden and not r.passenger and r.replacements==0)
    s.mesh,s.inView=true,true
    s.tick()
    assert(s.hidden and not r.passenger and r.replacements==0)
    s.inView=false
    s.tick()
    assert(r.passenger and not s.hidden and not s.loading and not s.outfit and not r.boardTime)
    local fare=s.fare
    s.shown=true
    s.range(190)
    s.tick()
    assert(s.log:find("on screen range=190") and s.screen==2)
    s.range(40)
    s.tick()
    assert(s.facing and s.screen==2)
    s.range(0)
    s.tick()
    assert(r.phase=="board" and s.target and r.boardTime==0)
    s.fx,s.fy=s.target,s.targetY
    s.tick()
    assert(s.entered[1]==0 and s.entrySpeed==1)
    s.inside,s.sitting,s.walking=true,0,false
    s.tick()
    assert(r.phase=="drive" and s.fare==fare and s.claims==1 and s.spawns==1)
end
print("PASS distant pickup at 24/7 and Watkins, delayed reveal, first screen sample and same front passenger")

for _,mode in {"navPending","renderPending","lookPending","delayModel","saturated","twin","fence","rural"} do
    local s,r=pickup(30,250)
    if mode=="twin" then
        s.manualSpawn=true
        s.tick()
        s.spawnArrival()
    end
    s[mode]=true
    s.tick()
    assert(not r.passenger and s.claims==0 and s.spawns==(if mode=="renderPending" or mode=="twin" then 1 else 0),mode)
    s.cancel()
    assert(not s.claimed and not s.kept and not s.set and s.clears==0)
    assert((s.pendingReleased==true)==(mode=="renderPending"),mode)
end
do
    local s,r=pickup(30,250)
    s.meshError=true
    s.tick()
    assert(s.spawns==0)
    s.range(150)
    s.tick()
    assert(s.spawns==1 and r.passenger)
    s.cancel()
    assert(s.releases==1 and s.clears==1)
end
do
    local s,r=pickup(30,120)
    assert(r.passenger and s.spawns==1 and s.collisions==0)
    s.cancel()
end
do
    local s,r=pickup(30,250)
    s.renderPending=true
    s.tick()
    s.range(325)
    s.tick()
    assert(s.pendingReleased and r.replacements==1 and not r.passenger)
    s.range(245)
    s.tick()
    assert(s.spawns==1)
    s.cancel()
end
print("PASS cancellation during early streaming, ambiguous arrivals, strict pavement and original close pickup")

for i,expected in {0xC6315488,0xA98783F1,false,false} do
    local s=pickup(30,245,i-1)
    if i==4 then s.missing="TASK::TASK_START_SCENARIO_IN_PLACE_HASH" end
    s.tick()
    assert((s.scenario or false)==expected and (s.still==true)==(not expected))
    s.tick()
    assert(s.clears==0)
    s.range(42)
    s.tick()
    assert(s.clears==1 and s.facing)
    s.cancel()
    assert(s.releases==1 and not s.kept)
end
print("PASS independent waiting choices, missing scenario fallback and approach interruption")

local function doorWalk(bend)
    local s,r=pickup(30,120)
    s.range(0)
    s.fx,s.fy=s.x+10,s.y+0.6
    s.probes=0
    if bend then s.bend={s.x+6,s.y+3.6,s.z} end
    s.tick()
    assert(r.boardStage=="walk" and s.probes==1 and #s.walks==1 and not s.nav)
    return s,r
end

do
    local s,r=doorWalk()
    -- Same door and level, but the passenger jumped to the other side of a fence.
    s.fx,s.fy,s.fence=s.target,s.targetY+0.8,true
    s.tick(0.125)
    assert(r.boardStage=="blocked" and #s.entered==0 and s.probes==2)
    assert(s.pathStart[1]==s.fx and s.pathStart[2]==s.fy and not s.nav)
    for _=1,7 do s.tick(0.125) end
    assert(s.probes==2 and #s.walks==1 and r.boardRemaining==29)
    s.fence=false
    s.tick(0.125)
    assert(s.probes==3 and #s.entered==1 and s.claims==1)
end
do
    local s,r=doorWalk()
    s.navPending=true
    s.fx,s.fy=s.target,s.targetY
    s.tick()
    assert(r.boardStage=="checking" and s.nav and #s.entered==0)
    s.tick(29.75)
    assert(r.phase=="home" and r.reason=="blocked" and not s.nav and s.writes==0 and #s.entered==0)
end
do
    local s,r=doorWalk(true)
    local clears=s.clears
    -- Walk along both legs of a detour, including the turn 3 m off the direct line.
    for _,point in {{s.x+6,s.y+3.6},{s.target,s.targetY}} do
        local x,y=s.fx,s.fy
        for i=1,14 do
            s.fx,s.fy=x+(point[1]-x)*i/14,y+(point[2]-y)*i/14
            s.tick()
            if r.entering then break end
            assert(s.clears==clears)
        end
    end
    assert(s.probes==1 and #s.walks==1 and #s.entered==1)
end
do
    local s,r=doorWalk()
    s.fence=true
    for _=1,8 do
        s.fy+=0.375
        s.tick()
    end
    assert(r.boardStage=="blocked" and s.probes==2 and #s.entered==0)
end
do
    local s=doorWalk()
    for i=1,16 do
        s.fx=s.x+(if i%2==1 then 5 else 10)
        s.tick(0.0625)
    end
    assert(s.probes==2 and #s.entered==0)
    s.tick(0.0625)
    assert(s.probes==3 and s.pathStart[1]==s.fx and #s.walks==3)
end
print("PASS passenger jumps, blocked and pending rechecks, 30 s limit, normal detour and gradual drift")

for _,vehicle in {"van","bikeLeft","bikeRight"} do
    for _,weather in {"dry","rain","unknown","invalid"} do
        local s,r=pickup(35,250,12,vehicle~="van")
        s.rain=if weather=="dry" then 0 elseif weather=="rain" then 0.7 elseif weather=="invalid" then 2 else nil
        s.tick()
        local fare=s.fare
        s.range(0)
        s.fx,s.fy=s.x+(if vehicle=="bikeRight" then 6 else -6),s.y
        s.tick()
        local speed=if weather=="rain" then 1.45 elseif weather=="dry" then 1.15 else 1
        assert(r.seat==0 and (s.target<s.x)==(vehicle=="bikeLeft"))
        assert(math.abs(s.walks[1].speed-speed)<0.001 and s.walks[1].timeout==15000)
        s.rain=1
        if vehicle=="van" then
            s.occupant=0
            s.tick()
            assert(r.seat==1 and s.target<s.x and s.walks[2].speed==s.walks[1].speed)
        end
        s.fx,s.fy=s.target,s.targetY
        s.tick()
        assert(s.entrySpeed==1 and s.weather==1 and #s.entered==1 and s.fare==fare and s.claims==1)
    end
end
print("PASS rain and unknown weather, fixed pace around an occupied van, both pillion sides and unchanged entry")

for _,mode in {"left","right","road","missing","rural","unloaded","cancel","seatedReset"} do
    local s,r=pickup(30,250)
    s.tick()
    s.range(0)
    s.tick()
    s.fx,s.fy=s.target,s.targetY
    s.tick()
    s.inside,s.sitting,s.walking=true,0,false
    s.tick()
    assert(r.phase=="drive")
    if mode=="seatedReset" then
        local before=s.clears
        Ride.reset(r,false)
        assert(s.clears==before and s.releases==1 and not s.kept)
        continue
    end
    s.at(2)
    s.tick()
    assert(r.phase=="exit" and s.leaves==1)
    local walks,clears=#s.walks,s.clears
    r.world.departPassenger()
    assert(#s.walks==walks and s.writes==0)
    s.inside,s.sitting,s.walking=false,nil,true
    s.fx,s.fy,s.fz=s.x+(if mode=="left" then -2 else 2),s.y,s.z
    if mode=="cancel" then
        Ride.reset(r,false)
        assert(s.writes==0 and #s.walks==walks and not s.kept and s.releases==1)
        continue
    end
    s.onRoad,s.rural,s.mesh=mode=="road",mode=="rural",mode~="unloaded"
    if mode=="missing" then s.missing="PED::SET_PED_KEEP_TASK" end
    -- Only Ride can start the departure after a confirmed exit.
    s.tick()
    assert(s.writes==1 and s.releases==1 and s.clears==clears and r.phase=="checking")
    if mode=="left" or mode=="right" then
        assert(s.kept and #s.walks==walks+1 and s.walks[#s.walks].timeout==6000)
        assert((s.target<s.fx)==(mode=="left") and math.abs(s.target-s.fx)>2)
    else
        assert(not s.kept and #s.walks==walks)
    end
end
print("PASS departure on the exit side, native fallback, cancellation, single payment and immediate search")
