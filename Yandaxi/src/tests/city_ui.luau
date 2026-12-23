-- Offline command stream and layout checks. Pass --args ru or en to inspect a sample.
local UI = require("../scripts/lib/yandaxi_ui")
local function driverKey(u,v)
    for name,c in UI.driverCells do
        if math.round(u*2048)==c[1] and math.round(v*2048)==c[2] then return name end
    end
    error("unrecognized driver sprite")
end
local Display = require("../scripts/lib/yandaxi_display")
local Atlas = require("../scripts/lib/yandaxi_atlas")
local preview = ...
local function fixture()
    local receipt = {from=147,to=268,base=256,tip=100,amount=356,stars=5,income=123456,
        result="bank",tariff="business",tariffFactor=2,fareType="curve",ratingBefore=4.2,rating=4.9,tripMeters=12345,tripEstimate=true,demand=1.5,multiplier=1.1,
        economy=false,client=10,urgent=true,rushWon=true,review="rush"}
    local ride:any = table.clone(receipt)
    ride.rushWon,ride.economy,ride.tariff=nil,true,"economy"
    ride.amount,ride.meters,ride.estimate=receipt.base,532,true
    ride.phase,ride.seconds,ride.remaining="offer",83.2,12
    ride.radius,ride.offerDuration,ride.distance,ride.elapsed,ride.duration=16,15,53,76,128
    ride.history,ride.cursor,ride.receipt={receipt},1,receipt
    ride.count,ride.rating,ride.sound,ride.locked=1,4.9,true,true
    return ride
end

local function render(ride,lang,page,pad)
    local folded=page=="folded"
    local hud=folded or page=="timer" or page=="mini"
    local w,h=if hud then 1920 else 410,if hud then 1080 else 838
    local rushReviews=0
    local trip={}
    local fillWidth
    local clip,places,tiles,digits,images,content=nil,{},{},{},{},{}
    local function trace(...)
        if preview==lang then print(...) end
    end
    local function bounds(x,y,width,height)
        assert(width>0 and height>0 and x>=-0.01 and y>=-0.01 and x+width<=w+0.01 and y+height<=h+0.01,page)
    end
    local function isCity(path) return path:find("/atlas_city_",1,true) end
    local canvas={
        viewport_size=function() return w,h end,
        push_clip_rect=function(x,y,width,height)
            assert(not clip)
            bounds(x,y,width,height)
            clip={x,y,width,height}
            trace("clip",x,y,width,height)
        end,
        pop_clip_rect=function()
            assert(clip)
            clip=nil
            trace("pop")
        end,
        draw_rect=function(...)
            bounds(...)
            local _,_,width,height=...
            if page=="offer" and math.abs(height-3*386/392)<0.001 then fillWidth=width end
            trace("rect",...)
        end,
        draw_image=function(path,x,y,width,height,r,g,b,a)
            trace("image",path,x,y,width,height,r,g,b,a)
            local name=path:match("([^/]+)%.png$")
            images[name]=true
            if not name:find("_kb_") and not name:find("_xbox_") and not name:find("_ps_")
                and not name:match("^%a+_offer$") then
                table.insert(content,table.concat({path,x,y,width,height},"/"))
            end
            if not clip then
                bounds(x,y,width,height)
            elseif name=="atlas_driver_"..lang then
                local key=driverKey((clip[1]-x)/width,(clip[2]-y)/height)
                images["driver_"..key]=true
                if key=="urgent" then table.insert(tiles,clip) end
            elseif name=="r_rates" then
                local row=math.round((clip[2]-y)*4/height)
                assert(row>=0 and row<=3 and (page=="receipt" or page=="record"))
            elseif name=="atlas_trip" then
                local k=width/384
                local u,v=(clip[1]-x)/k,(clip[2]-y)/k-(if lang=="ru" then 0 else 256)
                assert(u>=0 and v>=0 and u+clip[3]/k<=384 and v+clip[4]/k<=256)
                if math.abs(v-218)<0.001 then
                    table.insert(places,{id="early",rect=clip})
                else
                    table.insert(trip,{u=u,v=v,rect=clip,alpha=a})
                end
            elseif isCity(path) then
                assert(path=="media/yandaxi/atlas_city_"..lang..".png")
                local u,v=math.round((clip[1]-x)*1024/width),math.round((clip[2]-y)*1024/height)
                assert(u>=0 and v>=0 and u+clip[3]*1024/width<=1024 and v+clip[4]*1024/height<=1024)
                if u==356 and v==616 then
                    assert(clip[3]==350 and clip[4]==44)
                    rushReviews+=1
                end
                if page~="income" or clip[3]<352 then table.insert(tiles,clip) end
            elseif name=="digits" or name=="hud_bill_paid" then
                if page=="mini" then
                    local left,right=clip[1]-1416,clip[1]+clip[3]-1416
                    if clip[2]<150 then assert(left>260 and right<402)
                    else assert((left>98 and right<190) or (left>302 and right<402)) end
                end
                local slot=math.round((clip[1]-x)*17/width)+1
                local glyphs="0123456789$.,kms~"
                table.insert(digits,glyphs:sub(slot,slot))
            elseif name=="r_places" then
                local id=math.round((clip[1]-x)*6/width)+6*math.round((clip[2]-y)*56/height)
                table.insert(places,{id=id,rect=clip})
            end
            return true
        end,
    }
    trace("page",page)
    if folded then
        UI.offer(canvas,ride,pad,lang)
    elseif page=="mini" then
        UI.miniReceipt(canvas,{bill=ride.receipt,rating=ride.rating,left=2},lang)
    elseif hud then
        UI.timer(canvas,ride,w,h,lang)
        UI.banner(canvas,ride,w,h,lang)
    else
        ride.phase=page
        assert(UI.draw(canvas,ride,pad,0,0,1,1,lang))
    end
    if page=="offer" and ride.remaining>0 then
        assert(fillWidth and math.abs(fillWidth-174*386/392*ride.remaining/ride.offerDuration)<0.01)
    end
    assert(not clip)
    for _,place in places do
        local p=place.rect
        for _,t in tiles do
            assert(p[1]+p[3]<=t[1] or t[1]+t[3]<=p[1] or p[2]+p[4]<=t[2] or t[2]+t[4]<=p[2],
                page.." city sprite over address")
        end
    end
    if (page~="profile" and page~="home" and not hud) or folded then
        local count=if page=="income" then math.min(3,#ride.history) else 1
        local row=if page=="record" or page=="income" then ride.history[ride.cursor]
            elseif page=="receipt" then ride.receipt else ride
        assert(#places==2*count and places[1].id==147 and places[2].id==(if row.earlyStop then "early" else 268),page)
    end
    if page=="receipt" or page=="record" or page=="mini" then
        local row=if page=="record" then ride.history[ride.cursor] else ride.receipt
        assert(rushReviews==(if row.review=="rush" then 1 else 0),page)
    end
    return table.concat(content),table.concat(digits),images,tiles,trip
end

local function tripPrompts(lang)
    local ride=fixture()
    ride.phase,ride.distance="drive",0
    for _,left in {30,29.1,1,0.1,0} do
        ride.driverWait=left
        local expected=string.format("0%02d",math.ceil(left))
        local _,numbers,images,tiles,sprites=render(ride,lang,"timer","none")
        assert(numbers=="01240"..expected and not images.r_zone_stop and not images.r_zone_move)
        assert(images.driver_msg_driverWait and #sprites==0 and #tiles==1)
        local _,phone,_,_,row=render(ride,lang,"drive","xbox")
        assert(phone:sub(-3)==expected and row[1].v==2 and row[1].rect[2]==683)
    end
    ride.urgent,ride.distance,ride.driverWait=false,600,9.1
    local _,countdown=render(ride,lang,"timer","none")
    assert(countdown=="0010")
    ride.urgent,ride.seconds,ride.rushWon=true,0,false
    local _,late=render(ride,lang,"timer","none")
    assert(late=="00000010")
    ride.distance,ride.seconds,ride.urgent,ride.earlyStop=0,nil,false,true
    assert(UI.hint(ride)=="driverWait")
    ride.driverWait,ride.tripMeters=nil,nil
    local _,digits,warning,_,task=render(ride,lang,"timer","none")
    assert(digits=="" and #task==0 and warning.driver_msg_earlyStop)
    local _,_,_,_,phone=render(ride,lang,"drive","dualsense")
    assert(phone[1].v==66)
    ride.reason="move"
    assert(UI.hint(ride)=="move")
    ride.earlyStop,ride.reason=nil,nil
    assert(UI.hint(ride)=="stop")
    local bill=ride.receipt
    bill.urgent,bill.tripMeters=false,nil
    bill.earlyStop,bill.why,bill.review,bill.rushWon=true,"damage","damage",false
    for _,page in {"receipt","record","mini"} do
        local _,_,shown,tiles,tag=render(ride,lang,page,"none")
        if page=="mini" then assert(shown.driver_msg_partial) continue end
        assert(#tag==1 and tag[1].v==130)
        local t=tag[1].rect
        for _,other in tiles do
            assert(other[2]+other[4]<=t[2] or t[2]+t[4]<=other[2],"partial fare overlaps review or rush")
        end
    end
    render(ride,lang,"income","none")
    ride.receipt=table.clone(bill)
    ride.receipt.earlyStop=nil
    local _,_,_,_,ordinary=render(ride,lang,"receipt","none")
    local _,_,_,_,archived=render(ride,lang,"record","none")
    assert(#ordinary==0 and #archived==1)
    ride.receipt.client,ride.receipt.earlyStop=nil,true
    local _,_,legacy,_,partial=render(ride,lang,"receipt","none")
    assert(legacy.r_damage and #partial==1)
    ride.phase="checking"
    assert(not UI.hint(ride))
    ride.receipt,ride.elapsed=nil,0
    local _,_,search=render(ride,lang,"timer","none")
    assert(search.driver_msg_orderSearch and search.driver_banner)
    print("PASS",lang,"driver countdown, rush clearance, safe stop, partial fare and search notice")
end

if preview then
    local ride=fixture()
    -- Use a coherent illustrative order for the visual preview. The larger
    -- boundary values in fixture() are reserved for layout stress tests.
    local bill=ride.receipt
    local seconds=assert(require("../scripts/lib/yandaxi_city").new().rush(2800,true))
    ride.economy,ride.locked,ride.tripMeters,ride.seconds=bill.economy,false,2800,seconds
    ride.amount=math.round((16+8*2.8)*1.2*ride.multiplier*ride.demand)
    bill.tripMeters,bill.base,bill.tip=ride.tripMeters,ride.amount,15
    bill.amount=bill.base+bill.tip
    bill.income=bill.amount
    for _,page in {"offer","folded","pickup","drive","timer","receipt","profile","income","mini"} do
        if page=="drive" then ride.seconds=seconds-ride.elapsed end
        render(ride,preview,page,"none")
    end
    return
end

for _,lang in {"ru","en"} do
    tripPrompts(lang)
    do
        local r=fixture()
        for _,n in {1,1.5,2,3} do
            r.demand=n
            for _,page in {"offer","folded"} do
                local _,_,seen=render(r,lang,page,"xbox")
                local device=if page=="offer" then "phone" else "xbox"
                assert(seen["driver_buttons"..device..(if n==1 then "0" else "1")])
                if n==1 then assert(not seen.driver_surge)
                else assert(seen.driver_surge and seen["driver_factor"..math.round(n*10)]) end
            end
        end
        local state={trips=42,level="comfort",day={start=720,count=7}}
        r.profile,r.gameMinute={state=state},800
        r.preview={tariff="comfort",vehicleStatus={model="car",baseClass="business",modelId=7,reasons={}}}
        local _,_,seen=render(r,lang,"home","none")
        assert(not seen.driver_goal50 and seen.driver_day and seen.driver_before and seen.driver_car7)
        assert(seen.driver_remaining13 and seen.driver_shift)
        local _,_,first=render(r,lang,"profile","none")
        assert(first.driver_goal50 and first.driver_met50 and first.driver_keep_comfort)
        assert(not first.driver_day and not first.driver_car7 and not first.driver_large_comfort)
        state.level,state.trips="comfort_plus",50
        local _,_,nextTier=render(r,lang,"profile","none")
        assert(nextTier.driver_goal100 and nextTier.driver_keep_comfort_plus and not nextTier.driver_goal50)
        state.trips,r.rating=99,3.51
        local _,_,last=render(r,lang,"profile","none")
        assert(last.driver_tripOne and last.driver_met100)
        state.trips,r.rating=105,3.504
        local _,_,waiting=render(r,lang,"profile","none")
        assert(waiting.driver_experience and waiting.driver_need100 and not waiting.driver_met100)
        state.level,state.trips,state.day.count,r.rating="business",105,20,4.9
        local _,_,highest=render(r,lang,"profile","none")
        assert(highest.driver_top and highest.driver_keep_business and not highest.driver_goal100)
        local _,_,earned=render(r,lang,"home","none")
        assert(earned.driver_earned and earned.driver_done and not earned.driver_top)
        state.day.count,state.day.pending=19,true
        local _,_,pending=render(r,lang,"home","none")
        assert(pending.driver_verify and pending.driver_pending and not pending.driver_remaining1)
        state.day.pending=false
        r.preview.blocked=true
        local _,_,blocked=render(r,lang,"home","none")
        assert(blocked.driver_shiftSmall and blocked.driver_remaining1)
        r.preview.blocked=false
        r.gameMinute=2160
        local _,_,expired=render(r,lang,"home","none")
        assert(expired.driver_start and not expired.driver_earned)
        r.receipt.bonus,r.receipt.amount=1000,1356
        local _,digits,bill=render(r,lang,"mini","none")
        assert(bill.driver_msg_bonusWin and digits:find("$1356$256$1000$100",1,true))
        local _,_,paid=render(r,lang,"receipt","none")
        assert(paid.driver_rewardWin)
    end
    local ride=fixture()
    local dec=if lang=="ru" then "," else "."
    for _,pad in {"none","xbox","dualsense"} do
        local _,offer=render(ride,lang,"offer",pad)
        local _,folded=render(ride,lang,"folded",pad)
        assert(offer==folded and offer=="~532m~12"..dec.."3km012412s",offer)
    end
    for _,page in {"offer","folded"} do
        local full,_,_,badges=render(ride,lang,page,"none")
        local scale=if page=="offer" then 386/392 else 1
        local function hasBadge(tiles,width,height)
            for _,t in tiles do
                if math.abs(t[3]-width*scale)<0.01 and math.abs(t[4]-height*scale)<0.01 then return true end
            end
            return false
        end
        assert(hasBadge(badges,84*1.08,36*1.08) and hasBadge(badges,128,36))
        assert(hasBadge(badges,356,39))
        local unique={}
        for _,name in {"economy","comfort","comfort_plus","business"} do
            ride.tariff=name
            local shown,nums=render(ride,lang,page,"none")
            assert(not unique[shown] and not nums:find("$",1,true))
            unique[shown]=true
        end
        assert(unique[full])
        ride.tariff=nil
        ride.locked,ride.urgent=true,false
        local _,_,_,normal=render(ride,lang,page,"none")
        assert(not hasBadge(normal,356,39))
        ride.urgent=true
    end
    for _,page in {"pickup","board","drive","exit","profile","income"} do
        local _,digits=render(ride,lang,page,"xbox")
        if page~="income" then assert(not digits:find("$",1,true) and not digits:find("1"..dec.."10",1,true)) end
    end
    ride.phase="drive"
    for _,seconds in {83.2,0,-0.5} do
        ride.seconds=seconds
        local _,digits,images,tiles=render(ride,lang,"timer","none")
        assert(digits==(if seconds>0 then "012437m" else "000037m"))
        assert(images.driver_msg_drive and #tiles==1 and tiles[1][2]+tiles[1][4]<1080*0.12)
    end
    ride.seconds,ride.rushWon=0,false
    local missed,late=render(ride,lang,"drive","none")
    ride.rushWon=true
    local _,remaining,zone,won=render(ride,lang,"timer","none")
    assert(zone.driver_msg_drive and remaining=="37m" and #won==0)
    local inTime,phone=render(ride,lang,"drive","none")
    assert(inTime~=missed and late=="0000"..phone,late.." "..phone)
    ride.rushWon=nil
    ride.urgent=false
    local _,_,_,tiles=render(ride,lang,"timer","none")
    assert(#tiles==0)
    ride.tripMeters,ride.seconds=nil,nil
    ride.offerDuration=24
    local ordinary,partial=render(ride,lang,"offer","none")
    assert(partial:find("~532m",1,true) and not partial:find("km",1,true))
    ride.urgent=true
    local noTime,shown=render(ride,lang,"offer","none")
    assert(noTime~=ordinary and shown==partial:sub(1,-4).."0000"..partial:sub(-3))
    local reviews={}
    for i,review in {"great","damage","speed","turn","damage_speed","damage_turn","rush"} do
        ride.receipt.review=review
        ride.history[1]=table.clone(ride.receipt)
        local bill=render(ride,lang,"receipt","xbox")
        assert(not reviews[bill])
        reviews[bill]=true
        ride.client,ride.demand,ride.amount,ride.income=i,3,2000,99999999
        ride.receipt.review=if review=="great" then "turn" else "great"
        ride.review=ride.receipt.review
        assert(render(ride,lang,"receipt","xbox")~=bill)
        assert(render(ride,lang,"record","xbox")==bill)
    end
    ride.receipt.review,ride.receipt.stars,ride.receipt.result=nil,nil,"unknown"
    local _,uncertain,images=render(ride,lang,"receipt","xbox")
    assert(not uncertain:find("$356",1,true) and not images.r_rates)
    assert(images.e04_unrated and not images.state_bank and not images.state_wallet)
    ride=fixture()
    local _,rate,paid=render(ride,lang,"record","xbox")
    assert(paid.r_rates and rate:find("4"..dec.."20",1,true) and rate:sub(-3)=="2"..dec.."0")
    for _,stage in {"wait","search","walk","enter","blocked","checking","stop"} do
        ride.phase,ride.boardStage,ride.passengerDistance,ride.boardRemaining="board",stage,12,10
        local _,last=render(ride,lang,"timer","none")
        local waiting=stage=="wait" or stage=="walk"
        assert(last==(if waiting then "10s12m" else "10s"),last)
        ride.boardRemaining=10.01
        local _,before=render(ride,lang,"timer","none")
        assert(before==(if waiting then "12m" else ""),before)
    end
    ride=fixture()
    for _,payment in {"bank","wallet"} do
        ride.receipt.result=payment
        -- Includes the maximum 30 km Comfort fare at 3x demand and a 1.10 rating factor.
        for _,price in {{99,0},{99,1},{100,100},{1014,100},{99999,100}} do
            local base,tip=price[1],price[2]
            ride.receipt.base,ride.receipt.tip,ride.receipt.amount=base,tip,base+tip
            local _,money,seen=render(ride,lang,"mini","none")
            assert(seen.driver_bill_tip and seen["driver_msg_"..payment])
            assert(money=="$"..(base+tip).."$"..base.."$"..tip.."4"..dec.."90",money)
        end
    end
    ride=fixture()
    local names={}
    for i=1,12 do
        ride.client=i
        local offer=render(ride,lang,"offer","xbox")
        assert(not names[offer])
        names[offer]=true
    end
    ride.history={ride.receipt,ride.receipt,ride.receipt}
    ride.cursor=3
    render(ride,lang,"income","xbox")
    print("PASS",lang,"city offer, trip, timers, receipt replay, review keys, bounds and address clearance")

    -- Test the actual native sprite path and texture budget without any game calls.
    local paths,freed,city,trip={},0,0,0
    local screen=Display.new({
        native={call=function(name,_,id,_,x,y,w,h,_,_,_,_,_,u,v,right,bottom)
            if name:find("MODEL") then return 42 end
            if name:find("RIGHT_HAND") then return 1 end
            if name:find("GET_ENTITY_RENDER_TARGET_ID") then return 71 end
            if name:find("_ALLOCATE_RENDER_TARGET") then return 72 end
            if name:find("SPRITE") and (paths[id]=="media/yandaxi/atlas_city_"..lang..".png"
                or paths[id]=="media/yandaxi/atlas_trip.png") then
                if paths[id]=="media/yandaxi/atlas_trip.png" then trip+=1 else city+=1 end
                assert(u>=0 and v>=0 and right<=1 and bottom<=1 and u<right and v<bottom)
                assert(x-w/2>=-1e-6 and y-h/2>=-1e-6 and x+w/2<=1.000001 and y+h/2<=1.000001)
            end
            return nil
        end,handle_valid=function(id) return id==1 end},
        gameui={picture_load=function(path)
            table.insert(paths,path)
            return #paths
        end,picture_release=function() freed+=1 end},
        joaat=string.len,log=function(s) assert(not s:find("failed"),s) end,
    },Atlas)
    assert(screen.acquire(1))
    for _,page in {"home","checking","offer","profile","income","pickup","board","drive","exit","receipt","record"} do
        ride.phase=page
        if page=="checking" then ride.receipt=nil elseif page=="receipt" then ride.receipt=ride.history[1] end
        assert(screen.draw(UI,ride,"none",lang))
        screen.hud(UI,ride,"none",lang,"controls")
        if page=="checking" then
            screen.hud(UI,ride,"none",lang,"banner")
            assert(trip==0)
        end
        if page=="offer" then screen.hud(UI,ride,"none",lang,"offer") end
        if page=="drive" then
            ride.driverWait=30
            screen.hud(UI,ride,"none",lang,"banner")
            assert(trip==0 and screen.draw(UI,ride,"none",lang) and trip==1)
            ride.driverWait=nil
            local before=city
            screen.hud(UI,ride,"none",lang,"timer")
            assert(city==before+1)
            ride.seconds,ride.rushWon=0,true
            screen.hud(UI,ride,"none",lang,"timer")
            assert(city==before+1,"won rush incorrectly drew a timeout")
        end
    end
    local controls=require("../scripts/lib/yandaxi_controls")
    ride.tab,ride.dev,ride.devRow="dev",{experimental=false},1
    assert(screen.draw(controls.wrap(UI),ride,"none",lang))
    local prior=city
    screen.hud(UI,ride,"none",lang,"receipt",{bill=ride.history[1],rating=ride.rating,left=3})
    assert(city==prior+1)
    screen.release()
    assert(city>20 and #paths<16 and freed==#paths)
    print("PASS",lang,"native city UVs, release and picture budget",#paths)
end
