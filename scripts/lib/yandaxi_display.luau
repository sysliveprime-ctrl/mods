-- VISE 0.9 frame tick. A private target belongs to exactly one phone.
-- Render-target lifecycle inspired by Armaku's Ober Driver and VICEHUSTLING.
local Display = {}
local sprite = "GRAPHICS::_DRAW_SCRIPT_SPRITE_WITH_UV"
local format = "u64,u32,f32,f32,f32,f32,f32,i32,i32,i32,i32,f32,f32,f32,f32->"
local assign = "GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY"

function Display.new(host,atlas)
    local native, g = host.native, host.gameui
    local call = native.call
    local textures, frame = {}, {}
    local phone, target, original, frames, linked, broken
    local clip, hint, hud, languageKey

    local function texture(path)
        local cell = atlas[languageKey][path:match("[^/]+$")]
        if cell then path="media/yandaxi/atlas_"..languageKey..cell[1]..".png" end
        if not textures[path] then
            local name = "yx_"..string.format("%08x",host.joaat(path))
            local key, err = g.picture_load(path,name)
            if not key then error(err or path) end
            textures[path] = {key,host.joaat(name)}
        end
        return textures[path],cell
    end

    local function bind(id)
        call(assign,"h,i32,i32->i32",phone,0,id)
    end
    function frame.detach()
        if not target then return end
        if linked and native.handle_valid(phone) then bind(original) end
        call("GRAPHICS::_DEALLOCATE_RENDER_TARGET","i32->",target)
        phone,target,original,frames,linked,hint = nil,nil,nil,0,false,nil
    end
    function frame.release()
        frame.detach()
        for _,pic in textures do pcall(g.picture_release,pic[1]) end
        table.clear(textures)
    end
    local function attach(ped)
        local model = call("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED","h->u32",ped)
        if not model or model==0 then return false end
        for _,side in {"RIGHT","LEFT"} do
            local entity = call("ENTITY::_GET_ENTITY_ATTACHED_TO_PED_"..side.."_HAND","h->h",ped)
            if entity and native.handle_valid(entity) and call("ENTITY::GET_ENTITY_MODEL","h->u32",entity)==model then
                if phone==entity and target then return true end
                frame.detach()
                local previous = call("HUD::_GET_ENTITY_RENDER_TARGET_ID","h,i32->i32",entity,0)
                if type(previous)~="number" or previous<0 then return false end
                local id = call("GRAPHICS::_ALLOCATE_RENDER_TARGET","i32,i32,i32,b->i32",690,1206,28,false)
                if type(id)~="number" or id<0 then return false end
                phone,original,target,frames = entity,previous,id,0
                return true
            end
        end
        return false
    end
    function frame.acquire(ped)
        if broken then return false end
        local ok, ready = pcall(attach,ped)
        if not ok then
            broken=true
            host.log("[Yandaxi] phone display unavailable: "..tostring(ready))
        end
        if not ok or not ready then
            frame.detach()
            return false
        end
        return true
    end

    -- The source artwork includes a bezel. Crop it and all atlas cells in
    -- logical UI coordinates. VISE submits UVs to the game's sprite batch.
    local surface = {
        viewport_size=function()
            if hud then return 1920,1080 end
            return 410,838
        end,
        push_clip_rect=function(x,y,w,h) clip={x,y,x+w,y+h} end,
        pop_clip_rect=function() clip=nil end,
    }
    local function tint(value)
        return math.round(255*value^2.2)
    end
    local function paint(path,x,y,w,h,r,gc,b,a,angle)
        local pic,cell=texture(path)
        local ox,oy,vw,vh=12,61,386,739
        if hud then ox,oy,vw,vh=0,0,1920,1080 end
        local l,t = math.max(ox,x),math.max(oy,y)
        local right,bottom = math.min(ox+vw,x+w),math.min(oy+vh,y+h)
        if clip then
            l,t = math.max(l,clip[1]),math.max(t,clip[2])
            right,bottom = math.min(right,clip[3]),math.min(bottom,clip[4])
        end
        if right<=l or bottom<=t then return true end
        local u,v,du,dv=0,0,1,1
        if cell then
            u,v=(cell[2]+0.5)/2048,(cell[3]+0.5)/2048
            du,dv=(cell[4]-1)/2048,(cell[5]-1)/2048
        end
        call(sprite,format,pic[1],pic[2],((l+right)/2-ox)/vw,((t+bottom)/2-oy)/vh,
            (right-l)/vw,(bottom-t)/vh,angle or 0,tint(r),tint(gc),tint(b),math.round(a*255),
            u+du*(l-x)/w,v+dv*(t-y)/h,u+du*(right-x)/w,v+dv*(bottom-y)/h)
        return true
    end
    function surface.draw_image(path,x,y,w,h,r,gc,b,a)
        if not hud and (path:find("kb_") or path:find("xbox_") or path:find("ps_")) then
            hint={path,w/h}
            return true
        end
        return paint(path,x,y,w,h,r,gc,b,a)
    end
    function surface.draw_rect(x,y,w,h,r,gc,b,a)
        return paint("media/yandaxi/pixel.png",x,y,w,h,r,gc,b,a)
    end
    function frame.draw(UI,ride,pad,language)
        languageKey=language
        clip,hint,hud=nil,nil,false
        call("HUD::SET_TEXT_RENDER_ID","i32->",target)
        local ok, result = pcall(UI.draw,surface,ride,pad,0,0,1,1,language)
        call("HUD::SET_TEXT_RENDER_ID","i32->",0)
        if not ok or not result then
            broken=true
            frame.detach()
            host.log("[Yandaxi] display render failed: "..tostring(result))
            return false
        end
        frames+=1
        if not linked and frames>=3 then
            bind(target)
            linked=true
            host.log("[Yandaxi] handset display bound")
        end
        return true
    end
    -- Frame-generation safe VISE can have no DX12 HUD callback. Keep all
    -- driving prompts on the native script sprite surface in that case too.
    function surface.draw_line(x,y,x2,y2,r,gc,b,a,width)
        local dx,dy=x2-x,y2-y
        local length=math.sqrt(dx*dx+dy*dy)+width/2
        return paint("media/yandaxi/pixel.png",(x+x2-length)/2,(y+y2-width)/2,
            length,width,r,gc,b,a,math.deg(math.atan2(dy,dx)))
    end
    local function drawHud(UI,ride,pad,language,mode,pin,phoneVisible)
        languageKey=language
        hud,clip=true,nil
        if mode=="controls" and linked and hint then
            local w=48*hint[2]
            surface.draw_image(hint[1],960-w/2,984,w,48,1,1,1,1)
        elseif mode=="compact" then
            UI.draw(surface,ride,pad,nil,nil,nil,nil,language)
        elseif mode=="offer" then
            UI.offer(surface,ride,pad,language)
        elseif mode=="receipt" then
            UI.miniReceipt(surface,pin,language,phoneVisible)
        elseif mode=="notice" then
            UI.notice(surface,pin,language)
        elseif mode=="banner" then
            UI.banner(surface,ride,1920,1080,language)
        elseif mode=="timer" then
            UI.timer(surface,ride,1920,1080,language)
        elseif mode=="marker" then
            UI.passengerMarker(surface,pin)
        elseif mode=="reaction" then
            UI.reaction(surface,ride.reaction,ride.reactionTime,language)
        end
    end
    local warned=false
    function frame.hud(...)
        local ok,err=pcall(drawHud,...)
        hud,clip=false,nil
        if not ok and not warned then
            warned=true
            host.log("[Yandaxi] prompt failed: "..tostring(err))
        end
    end
    return frame
end

return Display
