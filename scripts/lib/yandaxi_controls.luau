-- Session-only controls. Only the profile can open them, never an active order.
local Controls = {}
local keys = {"experimental", "urgent", "demand"}
local levels = {1, 1.5, 2, 3}
local function nextValue(value)
    if value == nil then return true end
    if value then return false end
    return nil
end

function Controls.input(ride, command, chord)
    if ride.phase ~= "home" or not ride.dev then return command end
    if ride.tab == "profile" and chord then
        ride.tab, ride.devRow = "dev", 1
        return nil
    end
    if ride.tab ~= "dev" then return command end
    local row, dev = ride.devRow, ride.dev
    if command == "back" then
        ride.tab = "profile"
    elseif command == "left" then
        ride.devRow = (row-2) % #keys + 1
    elseif command == "right" then
        ride.devRow = row % #keys + 1
    elseif command == "skip" then
        table.clear(dev)
        dev.experimental = true
    elseif command == "accept" then
        local key = keys[row]
        if key == "experimental" then
            dev.experimental = not dev.experimental
            if not dev.experimental then dev.urgent = nil end
        elseif key == "demand" then
            dev.demand = levels[(table.find(levels,dev.demand) or 0)+1]
        elseif key == "urgent" then
            dev.urgent = nextValue(dev.urgent)
            if dev.urgent then dev.experimental = true end
        end
    end
    return nil
end

-- Keep the same sprite sheet on the handset and in the compact fallback.
function Controls.wrap(UI)
    local wrapped = table.clone(UI)
    function wrapped.draw(ui,ride,pad,rx,ry,rw,rh,language)
        if ride.tab ~= "dev" then return UI.draw(ui,ride,pad,rx,ry,rw,rh,language) end
        local w,h = ui.viewport_size()
        if w<=0 or h<=0 then return nil end
        local x,y,k = UI.layout(w,h,rx,ry,rw,rh)
        local file = "media/yandaxi/dev_"..(if language=="ru" then "ru" else "en")..".png"
        local function sprite(left,top,width,height,sx,sy)
            ui.push_clip_rect(x+left*k,y+top*k,width*k,height*k)
            local ok = ui.draw_image(file,x+(left-sx)*k,y+(top-sy)*k,386*k,803*k,1,1,1,1)
            ui.pop_clip_rect()
            return ok
        end
        if not sprite(12,61,386,739,0,0) then return false end
        for row,key in keys do
            local top = 215 + (row-1)*68
            if row == ride.devRow then ui.draw_rect(x+31*k,y+top*k,5*k,32*k,1,0.78,0,1) end
            local value = ride.dev[key]
            local index = if value == nil then 0 elseif key=="demand" then
                2+(table.find(levels,value) or 1) elseif value then 1 else 2
            if not sprite(270,top,96,32,index%4*96,739+math.floor(index/4)*32) then return false end
        end
        return true
    end
    return wrapped
end

return Controls
