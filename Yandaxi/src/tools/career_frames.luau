-- Capture the real VISE sprite calls, including native atlas UVs, without a game.
local Display = require("../scripts/lib/yandaxi_display")
local UI = require("../scripts/lib/yandaxi_ui")
local Atlas = require("../scripts/lib/yandaxi_atlas")
local lang = if ...=="en" then "en" else "ru"
local function call(name,_,...)
    if name:find("SPRITE") then print("sprite",...) end
    return 1
end
local frame = Display.new({
    native={call=call,handle_valid=function() return true end},
    gameui={picture_load=function(path) return path end},
    joaat=string.len,log=function(msg) assert(msg:find("display bound"),msg) end,
},Atlas)
assert(frame.acquire(1))
local bill = {id=41,client=1,from=147,to=268,base=206,tip=3,amount=209,stars=5,income=209,
    result="bank",rating=4.2,review="great",tariff="comfort_plus",tripMeters=3000,
    tripSource="curve",tariffFactor=1.5,fareType="curve",demand=1.5,multiplier=1.1,quotedBase=206,ratingBefore=4.2}
local state = {level="comfort_plus",trips=60,rating=4.2,day={start=720,count=7}}
local vehicle = {model="0x503D4B6178ED53FF",modelId=7,class="business",baseClass="business",reasons={}}
local ride:any={phase="offer",gameMinute=900,id=41,from=147,to=268,meters=545,estimate=true,remaining=14,elapsed=76,
    tariff="comfort_plus",reasons=vehicle.reasons,vehicleStatus=vehicle,level=state.level,
    preview={tariff="comfort_plus",reasons=vehicle.reasons,vehicleStatus=vehicle,level=state.level},
    profile={state=state},city={},client=1,tripMeters=3000,tripEstimate=false,demand=1.5,
    multiplier=1.1,rating=4.2,urgent=true,seconds=125,radius=16,offerDuration=15,distance=56,
    sound=true,amount=206,income=209,count=1,cursor=1,history={bill}}
local function phone(page)
    print("frame",page,386,739)
    assert(frame.draw(UI,ride,"xbox",lang))
end
local function hud(page,mode,value)
    print("frame",page,1920,1080)
    frame.hud(UI,ride,"xbox",lang,mode,value)
end
ride.phase="home"
phone("home")
ride.preview.blocked,ride.preview.reasons=true,{"repair"}
phone("unavailable")
ride.preview.vehicleStatus,ride.preview.reasons=nil,{"vehicle"}
phone("no-vehicle")
ride.preview.vehicleStatus=vehicle
ride.preview.blocked,ride.preview.reasons=false,{}
ride.reason="money"
phone("payment-error")
ride.reason=nil
state.level,state.trips="business",102
state.day.count=20
ride.preview.tariff="business"
phone("business")
state.level,state.trips="comfort_plus",60
state.day.count=7
ride.preview.tariff="comfort_plus"
ride.phase="checking"
phone("search")
hud("search-hud","banner")
hud("promotion","notice",{kind="plus",left=3})
ride.phase="offer"
phone("offer")
hud("offer-hud","offer")
ride.phase,ride.boardStage,ride.passengerDistance,ride.boardRemaining="board","walk",12,8
phone("board")
hud("board-hud","banner")
ride.phase,ride.passengerDistance,ride.boardRemaining="drive",nil,nil
phone("drive")
hud("drive-hud","timer")
frame.hud(UI,ride,"xbox",lang,"banner")
ride.phase,ride.receipt="receipt",bill
phone("receipt")
ride.id,ride.phase,ride.receipt,ride.client,ride.remaining=42,"offer",nil,2,15
ride.from,ride.to,ride.meters,ride.tripMeters=54,134,745,5300
hud("compact","compact")
frame.hud(UI,ride,"xbox",lang,"receipt",{bill=bill,left=3,rating=4.2},true)
hud("next","receipt",{bill=bill,left=3,rating=4.2})
frame.hud(UI,ride,"xbox",lang,"offer")
hud("cancel","notice",{kind="cancel",reason="blocked",left=3})
hud("offline","notice",{kind="offline",reason="damage",left=3})
hud("late","notice",{kind="late",reason="bonus",left=3})
hud("approach","notice",{kind="approach",reason="move",left=3})
ride.phase,ride.tab="home","profile"
phone("profile")
state.level,state.trips,ride.rating="comfort",0,nil
ride.sound=false
phone("profile-new")
state.level,state.trips,ride.rating="comfort_plus",105,3.50
phone("profile-rating")
state.level,state.trips,ride.rating="business",105,4.2
phone("profile-top")
state.level,state.trips,ride.sound="comfort_plus",60,true
ride.tab,ride.resetPrompt="reset",{confirm=true,seconds=1.4}
phone("reset")
ride.tab="record"
phone("history")
ride.tab="income"
phone("income")
ride.tab,ride.phase,ride.receipt=nil,"receipt",table.clone(bill)
ride.receipt.result,ride.receipt.review,ride.receipt.stars,ride.receipt.income="unknown",nil,nil,0
phone("unknown")
ride.receipt.result,ride.receipt.fareType,ride.receipt.tripMeters="wallet","fallback",nil
ride.receipt.multiplier,ride.receipt.base,ride.receipt.amount,ride.receipt.income=1,105,108,108
phone("fallback")
ride.receipt=table.clone(bill)
local large=ride.receipt
large.amount,large.base,large.tip,large.income=3892,3792,100,99999999
large.tariff,large.demand,large.tripMeters,large.tariffFactor="business",3,30000,2
phone("large")
hud("large-hud","receipt",{bill=large,left=3,rating=4.2})

large.amount,large.bonus=4892,1000
phone("bonus")
hud("bonus-hud","receipt",{bill=large,left=4,rating=4.2})
ride.phase,ride.demand,ride.urgent="offer",1,false
phone("plain")
