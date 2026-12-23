local Controls = require("../scripts/lib/yandaxi_controls")
local UI = Controls.wrap(require("../scripts/lib/yandaxi_ui"))
local r = {phase="home",tab="profile",dev={experimental=false}}
local function press(command)
    assert(Controls.input(r,command,false)==nil)
end
assert(Controls.input(r,"right",false)=="right")
assert(Controls.input(r,"left",true)==nil and r.tab=="dev")
press("left")
assert(r.devRow==3)
press("right")
assert(r.devRow==1)
press("right")
press("accept")
assert(r.dev.urgent and r.dev.experimental)
press("accept")
assert(r.dev.urgent==false)
press("accept")
assert(r.dev.urgent==nil)
press("accept")
press("left")
press("accept")
assert(not r.dev.experimental and r.dev.urgent==nil)
press("right")
press("right")
for _,level in {1,1.5,2,3,0} do
    press("accept")
    assert((r.dev.demand or 0)==level)
end
for _,lang in {"ru","en"} do
    local drawn,clip = 0,nil
    local ui = {
        viewport_size=function() return 410,838 end,
        draw_rect=function() assert(not clip) end,
        push_clip_rect=function(x,y,w,h)
            assert(not clip and x>=12 and x+w<=398 and y>=61 and y+h<=800)
            clip={x,y,w,h}
        end,
        draw_image=function(path,x,y,w,h)
            assert(path=="media/yandaxi/dev_"..lang..".png")
            assert(clip and x<=clip[1] and y<=clip[2] and x+w>=clip[1]+clip[3] and y+h>=clip[2]+clip[4])
            drawn+=1
            return true
        end,
        pop_clip_rect=function()
            assert(clip)
            clip=nil
        end,
    }
    assert(UI.draw(ui,r,"kb",0,0,1,1,lang) and drawn==4 and not clip)
end
press("skip")
assert(r.dev.experimental==true and not r.dev.demand and not r.dev.urgent)
press("back")
assert(r.tab=="profile")
r.phase="offer"
assert(Controls.input(r,"skip",true)=="skip")
print("PASS developer menu, controls, reset, RU/EN sprite bounds and isolation")
