-- Projection for the 16:9 hand camera. VISE only draws axis-aligned images.
-- tools/glass.cjs projects fixed sheets and skews each variable layer once.
-- Game natives run on tick only. HUD receives an immutable pose.
local Glass = {}
local bx,by = buffer.create(4),buffer.create(4)

local function point(call,ped,u,v,dx,dy,dz)
    local x,y,z=call("PED::GET_PED_BONE_COORDS","h,i32,v3->v3",ped,7966,u,0,v)
    if call("GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD","v3,buf,buf->b",x-dx,y-dy,z-dz,bx,by) then
        return buffer.readf32(bx,0)*2560,buffer.readf32(by,0)*1440
    end
    return nil,nil
end
function Glass.track(call,ped,prev,dt,valid)
    if not ped or ped==0 or call("PED::GET_PED_BONE_INDEX","h,i32->i32",ped,7966)<0 then return end
    -- In the vehicle the projection matrix is a frame behind the skeleton.
    -- At only 3 m/s the uncorrected 10 cm parallax loses the whole screen.
    local dx,dy,dz = 0,0,0
    local car = call("PED::GET_VEHICLE_PED_IS_USING","h,b->h",ped,false)
    if car and valid(car) then
        local vx,vy,vz = call("ENTITY::GET_ENTITY_VELOCITY","h,i32->v3",car,-1)
        local tick = math.clamp(dt,0,0.1)
        dx,dy,dz = vx*tick,vy*tick,vz*tick
    end
    local x,y=point(call,ped,0,0,dx,dy,dz)
    if not x then return end
    local cab = x>1500
    if prev and prev.cab~=cab then return end
    if math.abs(x-(if cab then 1735 else 1233))>145 or math.abs(y-(if cab then 820 else 775))>140 then return end
    local a,b=point(call,ped,.05,0,dx,dy,dz)
    local c,d=point(call,ped,0,.05,dx,dy,dz)
    if not (a and c) then return end
    local size=((a-x)/(if cab then 360 else 329)+(y-d)/333)*.5
    if size<.885 or size>1.115 or math.abs((b-y)-(if cab then 3 else 32))>19
        or math.abs((c-x)-(if cab then -3 else 50))>21 then return end
    local s=prev and (prev.s*.7+size*.3) or size
    return {x=x,y=y,s=s,cab=cab}
end

function Glass.supported(w,h)
    return w>0 and h>0 and math.abs(w/h-16/9)<0.025
end

function Glass.draw(hud,UI,ride,pad,pose,language)
    local screenW,screenH = hud.viewport_size()
    if not Glass.supported(screenW,screenH) then return nil end
    local k = screenH/1440
    local s = k*pose.s
    local cab = pose.cab
    local x = pose.x*k-(if cab then 268 else 321)*s
    local y = pose.y*k-(if cab then 535 else 531)*s
    local width = if cab then 568 else 627
    local sx,sy = if cab then width*s/560 else width*s/620, if cab then s else 950*s/946
    local clip,offer,dim=nil,ride.phase=="offer",if ride.confirm then 0.55 else 1
    local proxy = {
        viewport_size = function() return 410,838 end,
        push_clip_rect = function(l,t,w,h) clip={l=l,t=t,w=w,h=h} end,
        pop_clip_rect = function() clip=nil end,
    }
    -- Same homography and source crop as the fixed artwork. Use the local
    -- derivatives to scale dynamic labels at their actual position.
    local function bounds(l,t,w,h)
        local y0 = if offer then 90 else 109
        local u,v = ((l+w/2)*1.5-18)/578,((t+h/2)*1.5-y0)/(1198-y0)
        if cab then
            local z = 1-0.043602*u-0.042204*v
            local px,py = (9+500.760*u-4.211*v)/z,(25-19.262*u+860.003*v)/z
            local dw = (500.760+0.043602*px)/z*w*1.5/578
            local dh = (860.003+0.042204*py)/z*h*1.5/(1198-y0)
            return x+(px-dw/2)*sx,y+(py-dh/2)*sy,dw*sx,dh*sy
        end
        local z = 1-0.043575*u-0.014917*v
        local px,py = (143+448.071*u-141.030*v)/z,(2+21.911*u+864.873*v)/z
        local dx = (448.071+0.043575*px)/z*w*1.5/578
        local dy = (864.873+0.014917*py)/z*h*1.5/(1198-y0)
        local dw,dh = (dx+0.16*dy)*sx,(dy+0.09*dx)*sy
        return x+px*sx-dw/2,y+py*sy-dh/2,dw,dh
    end
    function proxy.draw_image(path,l,t,w,h,r,g,b,a)
        local dir,name = path:match("^(.+/)([^/]+)%.png$")
        if name:find("kb_") or name:find("xbox_") or name:find("ps_") then
            local ph = 48*screenH/1080
            local pw = w*ph/h
            return hud.draw_image(path,(screenW-pw)/2,screenH-2*ph,pw,ph,1,1,1,1)
        end
        local projected = if cab then path else dir.."glass/"..name..".png"
        if w==410 and h==838 then
            offer = name=="r_offer"
            dim = ride.confirm and 0.55 or 1
            if cab then projected=dir.."glass/cab_"..name..".png" end
            return hud.draw_image(projected,x,y,width*s,950*s,0.83*dim,0.83*dim,0.86*dim,1)
        end
        r,g,b = r*0.83*dim,g*0.83*dim,b*0.86*dim
        if clip and name:find("atlas_") then
            local cx,cy,cw,ch = bounds(clip.l,clip.t,clip.w,clip.h)
            hud.push_clip_rect(cx,cy,cw,ch)
            local ok=hud.draw_image(path,cx-(clip.l-l)*cw/clip.w,cy-(clip.t-t)*ch/clip.h,
                w*cw/clip.w,h*ch/clip.h,r,g,b,a)
            hud.pop_clip_rect()
            return ok
        end
        if clip then
            local col,row = math.round((clip.l-l)/clip.w),math.round((clip.t-t)/clip.h)
            local cols,rows = math.round(w/clip.w),math.round(h/clip.h)
            local cx,cy,cw,ch = bounds(clip.l,clip.t,clip.w,clip.h)
            hud.push_clip_rect(cx,cy,cw,ch)
            local ok = hud.draw_image(projected,cx-col*cw,cy-row*ch,cols*cw,rows*ch,r,g,b,a)
            hud.pop_clip_rect()
            return ok
        end
        local cx,cy,cw,ch = bounds(l,t,w,h)
        return hud.draw_image(projected,cx,cy,cw,ch,r,g,b,a)
    end
    function proxy.draw_rect(l,t,w,h,r,g,b,a,radius)
        -- The dialog backdrop is applied to the preceding layers directly.
        if w==390 then dim=1 return end
        local cx,cy,cw,ch = bounds(l,t,w,h)
        if clip then hud.push_clip_rect(cx,cy,cw*clip.w/w,ch) end
        local ok = true
        if cab or (not clip and w~=350) then
            hud.draw_rect(cx,cy,cw,ch,r*0.83*dim,g*0.83*dim,b*0.86*dim,a,radius*cw/w)
        else
            ok = hud.draw_image("media/yandaxi/glass/rect_"..w..".png",cx,cy,cw,ch,
                r*0.83*dim,g*0.83*dim,b*0.86*dim,a)
        end
        if clip then hud.pop_clip_rect() end
        if not ok then error("missing phone mask") end
    end
    return UI.draw(proxy,ride,pad,0,0,1,1,language)
end

return Glass
