-- Drive the same UI as the mod with fixed demo data. No game calls.
local UI=require("../scripts/lib/yandaxi_ui")
local language = if ... == "en" then "en" else "ru"
local canvas={
    viewport_size=function() return 615,1400 end,
    draw_image=function(...)
        print("image",...)
        return true
    end,
    push_clip_rect=function(...) print("clip",...) end,
    pop_clip_rect=function() print("pop") end,
    draw_rect=function(...) print("rect",...) end,
}
for _,economy in {false,true} do
local base=if economy then 24 else 32
local receipt={from=147,to=268,base=base,tip=2,amount=base+2,stars=5,income=base+2,result="bank"}
local ride:any={phase="home",from=147,to=268,meters=532,remaining=15,elapsed=76,duration=128,
    radius=16,offerDuration=15,distance=56,sound=true,economy=economy,amount=base,income=0,count=0,cursor=1,history={},receipt=receipt}
local function render(phase:string,name:string?)
    if economy and (phase=="home" and not name or name=="empty") then return end
    print("page",(if economy then "eco-" else "")..(name or phase))
    ride.phase=phase
    assert(UI.draw(canvas,ride,"xbox",0,0,1,1257/1400,language))
end
render("home")
render("income","empty")
render("profile","new")
render("offer")
render("pickup")
ride.distance=12
render("pickup","stop")
render("board")
ride.distance=56
render("drive")
render("exit")
ride.history,ride.count,ride.income,ride.rating={receipt},1,base+2,5
render("receipt")
render("income")
render("profile")
render("home","paid")
end
