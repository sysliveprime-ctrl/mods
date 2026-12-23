-- Realistic Diving 1.0.0 | ThatDamn | 2026
-- Phone-only setup and preferences. The host owns all persistence.
local strings = require("realistic_diving_dive_setup_strings")
local guide_ui = require("realistic_diving_dive_guide_ui")
local guide_strings = require("realistic_diving_dive_guide_strings")
local guide_text = require("realistic_diving_dive_guide_text_cache")
local guide_imperial_text = require("realistic_diving_dive_guide_imperial_cache")
local pictures_pool = require("realistic_diving_dive_picture_lifecycle")
local M = {}
local function trace(s) pcall(vise.log,"Dive guide transition: "..s) end
local languages = {"fr","en","de","it","es","pt-BR"}
local language_names = {"Français","English","Deutsch","Italiano","Español","Português (Brasil)"}
local choices = {
    language=languages, controller={"xbox","playstation"}, units={"metric","imperial"},
    keyboard={"azerty","qwerty"}, computer_scale={75,100,125,150},
}
local fields = {"language","controller","units","keyboard","computer_scale"}
local function copy(p)
    local q = {}
    for k,v in pairs(p) do q[k] = v end
    return q
end
local function index(list, value)
    for i,v in ipairs(list) do if v == value then return i end end
    return 1
end

function M.new(ctx)
    local S = {}
    local current, draft, mode, step, focus, dialog, choice = nil,nil,nil,1,1,nil,1
    local request, pending, failed = nil,false,false
    local editing, general_pending, reset_allowed = false,nil,false
    local hold, hold_ready, original = 0,false,nil
    local pictures, tried = {}, {}
    local guide_chapter, guide_scroll, guide_rows = 1,1,1
    local guide_origin, guide_pending = nil,false
    local guide_constants = {hold=.75,min=180,surface=2}
    local guide_display_constants = {hold=.75,min=180,surface=2,units="metric"}
    local guide_picture, guide_text_picture, guide_asset_key = nil,nil,nil
    local guide_tick, guide_retry_at, guide_attempts = 0,0,0
    local guide_budget_logged = {}
    local function release_guide_assets()
        pictures_pool.retire(guide_picture)
        pictures_pool.retire(guide_text_picture)
        guide_picture,guide_text_picture,guide_asset_key = nil,nil,nil
    end
    local real, C = ctx.Draw, ctx.C
    -- The texture is 690 x 1206, while the drawing kit uses a 1080-unit
    -- height. Keep the setup layout in texture coordinates and map it once.
    local sx, sy, sf = 1, 1, 1
    local Draw = {}
    function Draw.round_rect(x,y,w,h,r,c)
        real.round_rect(x*sx,y*sy,w*sx,h*sy,r*sf,c)
    end
    function Draw.rect(x,y,w,h,c) real.rect(x*sx,y*sy,w*sx,h*sy,c) end
    function Draw.image(p,x,y,w,h,c,uv) real.image(p,x*sx,y*sy,w*sx,h*sy,c,uv) end
    function Draw.shape(kind,x,y,w,h,c) real.shape(kind,x*sx,y*sy,w*sx,h*sy,c) end
    function Draw.line(x1,y1,x2,y2,thick,c) real.line(x1*sx,y1*sy,x2*sx,y2*sy,thick*sf,c) end
    local function label(s,x,y,size,c,face,align)
        ctx.label(s,x*sx,y*sy,size*sf,c,face,align)
    end
    local function fit(s,x,y,size,width,c,face,align)
        ctx.fit(s,x*sx,y*sy,size*sf,width*sx,c,face,align)
    end
    local selected_bg = {5,101,118,1}
    local selected_line = {73,246,237,1}
    local inactive = {8,40,66,1}
    local final = {115,255,201,1}
    local ink = {1,36,56,1}
    local function tr(key)
        local language = (draft or current) and (draft or current).language or "fr"
        local t = strings[key]
        return t and (t[language] or t.fr) or key
    end
    local function value(field)
        local v = draft[field]
        if field == "language" then return language_names[index(languages,v)] end
        if field == "controller" then return if v == "xbox" then "Xbox" else "PlayStation" end
        if field == "units" then return tr(v) end
        if field == "keyboard" then return string.upper(v) end
        return tostring(v).."%"
    end
    local function dirty()
        if not draft or not current then return false end
        for _,f in ipairs(fields) do if draft[f] ~= current[f] then return true end end
        return false
    end
    local function close()
        release_guide_assets()
        for _,p in pairs(pictures) do pictures_pool.retire(p) end
        pictures, tried = {}, {}
        mode, draft, dialog, request, pending, failed = nil,nil,nil,nil,false,false
        editing, general_pending, hold, hold_ready, original = false,nil,0,false,nil
        guide_origin, guide_pending, guide_chapter, guide_scroll = nil,false,1,1
    end
    local function begin_guide(origin)
        mode, guide_origin, guide_chapter, guide_scroll, guide_rows, failed = "guide",origin,1,1,1,false
    end
    function S.set_guide_constants(v)
        if type(v) == "table" and v.hold and v.min and v.surface then guide_constants = v end
    end
    function S.is_guide() return mode == "guide" end
    function S.language() return if mode and (draft or current) then (draft or current).language else nil end
    function S.set_preferences(p)
        if type(p) == "table" then current = copy(p) end
    end
    function S.is_open() return mode == "setup" end
    function S.is_general() return mode == "settings" end
    function S.general_modal() return mode == "settings" and dialog ~= nil end
    function S.set_reset_allowed(v) reset_allowed = v == true end
    function S.start_setup()
        if not mode and current and not current.setup_complete then
            mode, draft, step, focus, failed = "setup", copy(current), 1, 1, false
            focus = index(languages,draft.language)
        elseif not mode and current and current.setup_complete and not current.guide_completed then
            begin_guide("automatic")
        end
    end
    function S.open_settings()
        if mode or not current then return end
        mode, draft, step, focus, failed = "settings", copy(current), 3, 1, false
    end
    function S.close_general()
        if mode == "settings" and not editing and not dialog and not pending then close() end
    end
    function S.close() close() end
    function S.release()
        close()
    end
    local function load()
        -- Controller illustrations are only used on the controller setup step.
        if mode ~= "setup" or step ~= 2 then
            for _,name in ipairs({"setup_xbox","setup_ps"}) do
                pictures_pool.retire(pictures[name])
                pictures[name],tried[name] = nil,nil
            end
        end
        local names = {setup_xbox="ldl_xb95",setup_ps="ldl_ps95",setup_buttons="ldl_bt95",setup_symbols="ldl_sy95"}
        for _,name in ipairs({"setup_xbox","setup_ps","setup_buttons","setup_symbols"}) do
            if (name == "setup_xbox" or name == "setup_ps") and (mode ~= "setup" or step ~= 2) then continue end
            if pictures[name] or (tried[name] and guide_tick < tried[name]) then continue end
            tried[name] = guide_tick+120
            local path, tex = "realistic_diving_assets/leonida/"..name..".png", names[name]
            local p,why = pictures_pool.load(path,tex)
            if p then pictures[name] = p
            elseif why == "deferred" then tried[name] = nil
            else pcall(vise.log, "Dive Log texture unavailable: "..path.." "..tostring(why)) end
            return -- one picture allocation per frame
        end
    end
    local function glyph(kind,x,y,size,color,ps)
        local p = pictures.setup_buttons
        local slots = if ps then {A=4,B=5,X=6,Y=7,LT=14,RT=15}
            else {A=0,B=1,X=2,Y=3,LT=10,RT=11}
        local slot = slots[kind]
        if p and slot then
            local col,row = slot%4, math.floor(slot/4)
            Draw.image(p,x,y,size,size,color,{col/4,row/4,(col+1)/4,(row+1)/4})
        else
            local lang = (draft or current) and (draft or current).language or "fr"
            local fallback = ctx.command(kind,if ps then "playstation" else "xbox",lang)
            fit(fallback,x+size/2,y+size*.18,size*.55,size*2.1,color,"bold","center")
        end
    end
    local function symbol(slot,x,y,size,color)
        local p = pictures.setup_symbols
        if not p then
            if slot == 7 or slot == 8 then
                Draw.shape(if slot == 7 then "chevron_left" else "chevron_right",x,y,size,size,color)
                return true
            end
            return false
        end
        local col,row = slot%4, math.floor(slot/4)
        Draw.image(p,x,y,size,size,color,{col/4,row/4,(col+1)/4,(row+1)/4})
        return true
    end
    local function box(x,y,w,h,active,fill)
        if not active then
            Draw.round_rect(x,y,w,h,18,fill or inactive)
            return
        end
        Draw.round_rect(x,y,w,h,18,active and selected_line or C.line)
        local b = if active then 5 else 2
        Draw.round_rect(x+b,y+b,w-2*b,h-2*b,15,fill or (active and selected_bg or inactive))
    end
    local function button(text,y,active)
        box(44,y,602,78,active,active and final or inactive)
        fit(text,345,y+19,32,550,active and ink or C.white,"bold","center")
    end
    local function send(kind)
        if pending then return end
        local p = copy(draft)
        p.setup_complete = true
        request, pending, failed = {kind=kind, value=p}, true, false
    end
    function S.take_request()
        local r = request
        request = nil
        return r
    end
    function S.result(ok, value)
        if not pending then return false end
        pending = false
        if guide_pending then
            guide_pending = false
            if not ok then failed = true trace("completion save failed; guide retained") return false end
            if value then current = copy(value) end
            local manual = guide_origin == "settings"
            if manual then
                mode, draft, focus, guide_origin, failed = "settings",copy(current),6,nil,false
                return false
            end
            close()
            return true
        end
        if general_pending then
            local kind = general_pending
            general_pending = nil
            if not ok then failed, hold, hold_ready = true,0,false return end
            if value then current = copy(value) end
            if kind == "reset_all" then close() S.start_setup()
            else draft, editing, original, failed = copy(current),false,nil,false end
            return
        end
        if not ok then
            failed = true
            return
        end
        if value then current = copy(value) end
        local setup_done = mode == "setup"
        if setup_done then
            begin_guide("automatic")
            return false
        end
        close()
        return setup_done
    end
    function S.guide_back()
        if mode ~= "guide" then return false end
        if pending then return true end
        if guide_origin == "settings" then
            release_guide_assets()
            mode, draft, focus, guide_origin, failed = "settings",copy(current),6,nil,false
        else
            local p = copy(current)
            p.guide_completed = true
            request, pending, guide_pending, failed = {kind="save",value=p},true,true,false
        end
        return true
    end
    function S.navigate_guide(pressed)
        if mode ~= "guide" then return end
        if pending then return end
        if pressed("DPAD_LEFT","LEFT") then
            guide_chapter,guide_scroll,failed = (guide_chapter-2)%5+1,1,false
        elseif pressed("DPAD_RIGHT","RIGHT") then
            guide_chapter,guide_scroll,failed = guide_chapter%5+1,1,false
        elseif pressed("DPAD_UP","UP") then guide_scroll = math.max(1,guide_scroll-1)
        elseif pressed("DPAD_DOWN","DOWN") then guide_scroll = math.min(guide_rows,guide_scroll+1)
        elseif pressed("A","ENTER") then
            if guide_chapter < 5 then guide_chapter,guide_scroll = guide_chapter+1,1
            else S.guide_back() end
        end
    end
    function S.general_back()
        if mode ~= "settings" then return false end
        if pending then return true end
        if dialog then dialog, choice, hold, hold_ready, failed = nil,1,0,false,false return true end
        if editing then draft, editing, original, failed = copy(current),false,nil,false return true end
        return false
    end
    function S.navigate_general(pressed, dt)
        if mode ~= "settings" then return false end
        if pending then return true end
        local up,down = pressed("DPAD_UP","UP"),pressed("DPAD_DOWN","DOWN")
        local left,right = pressed("DPAD_LEFT","LEFT"),pressed("DPAD_RIGHT","RIGHT")
        local accept = pressed("A","ENTER")
        if dialog then
            if failed then return true end
            if left then choice,hold,hold_ready = 1,0,false
            elseif right then choice,hold,hold_ready = 2,0,false end
            local down_a = vise.input.pad_is_down("A") or vise.input.is_down("ENTER")
            if not down_a then hold,hold_ready = 0,true end
            if choice == 1 and accept then dialog,hold,hold_ready,failed = nil,0,false,false
            elseif choice == 2 and hold_ready and down_a and reset_allowed then
                hold = math.min(3,hold+math.clamp(dt,0,.1))
                if hold >= 3 then
                    request, pending, general_pending = {kind="reset_all"},true,"reset_all"
                    hold_ready = false
                end
            end
            return true
        end
        if editing then
            local field = fields[focus]
            if left or right then
                local list = choices[field]
                draft[field] = list[(index(list,draft[field])-1+(if right then 1 else -1))%#list+1]
                failed = false
            end
            if accept then
                request, pending, general_pending = {kind="save",value=copy(draft)},true,"save"
                failed = false
            end
            return true
        end
        if up then focus = (focus-2)%7+1 elseif down then focus = focus%7+1 end
        if accept then
            if focus <= 5 then editing, original, failed = true,draft[fields[focus]],false
            elseif focus == 6 then begin_guide("settings")
            elseif reset_allowed then dialog,choice,hold,hold_ready,failed = "reset_all",1,0,false,false end
            return true
        end
        return up or down
    end
    function S.back()
        if not mode then return false end
        if pending then return true end
        if dialog then dialog, choice = nil, 1 return true end
        if mode == "setup" then
            if step == 1 then close() return false end
            step = math.max(1,step-1)
            focus = if step == 1 then index(languages,draft.language)
                elseif step == 2 then index(choices.controller,draft.controller) else 1
            failed = false
            return true
        end
        if dirty() then dialog, choice = "discard", 1 else close() end
        return true
    end
    function S.navigate(pressed)
        if mode ~= "setup" or pending then return end
        local up,down = pressed("DPAD_UP","UP"),pressed("DPAD_DOWN","DOWN")
        local left,right = pressed("DPAD_LEFT","LEFT"),pressed("DPAD_RIGHT","RIGHT")
        local accept = pressed("A","ENTER")
        if up or down or left or right or accept then failed = false end
        if mode == "setup" and step <= 2 then
            local list = if step == 1 then languages else choices.controller
            local field = if step == 1 then "language" else "controller"
            if up then focus = (focus-2)%#list+1
            elseif down then focus = focus%#list+1 end
            draft[field] = list[focus]
            if accept then step += 1 focus = if step == 2 then index(choices.controller,draft.controller) else 1 end
            return
        end
        if mode == "setup" and step == 4 then
            if accept then send("save") end
            return
        end
        local count = 4
        if up then focus = (focus-2)%count+1
        elseif down then focus = focus%count+1 end
        local field = fields[focus+2]
        if field and (left or right) then
            local list = choices[field]
            draft[field] = list[(index(list,draft[field]) - 1 + (if right then 1 else -1))%#list+1]
        end
        if accept then
            if focus == 4 then step, focus = 4,1 else focus += 1 end
        end
    end
    local function controller_art(name,x,y)
        Draw.round_rect(x,y,300,166,20,{83,132,148,1})
        local p = pictures[name]
        if p then
            Draw.image(p,x+22,y+3,256,160,C.white)
        else
            -- Keep both controller choices visible if the texture loader fails.
            local dark = {13,29,43,1}
            Draw.round_rect(x+35,y+39,230,81,25,dark)
            Draw.round_rect(x+39,y+82,48,65,20,dark)
            Draw.round_rect(x+213,y+82,48,65,20,dark)
            Draw.rect(x+64,y+68,34,8,C.muted)
            Draw.rect(x+77,y+55,8,34,C.muted)
            label(if name=="setup_xbox" then "X" else "PS",x+223,y+57,25,C.white,"bold","center")
        end
    end
    local function draw_general()
        if dialog then
            Draw.rect(0,0,690,1206,{2,14,24,.95})
            box(44,168,602,880,false)
            if failed then
                fit(tr("reset_error"),345,440,32,540,C.bad,"bold","center")
                fit(tr("back"),345,650,28,540,C.white,"bold","center")
                return
            end
            Draw.shape("ring",317,193,56,56,C.bad)
            label("!",345,198,38,C.bad,"bold","center")
            fit(tr("warning"),345,262,38,550,C.bad,"bold","center")
            for i=1,4 do
                fit(tr("reset_body"..tostring(i)),345,330+(i-1)*53,27,550,C.white,"plain","center")
            end
            fit(tr("irreversible"),345,560,29,550,C.bad,"bold","center")
            Draw.round_rect(65,650,270,82,18,choice==1 and selected_bg or inactive)
            if choice==1 then Draw.rect(85,724,230,4,C.cyan) end
            fit(tr("cancel"),200,673,28,240,C.cyan,"bold","center")
            Draw.round_rect(355,650,270,82,18,{93,25,35,1})
            if choice==2 then Draw.rect(375,724,230,4,C.bad) end
            fit(tr("reset_all"),490,673,26,245,C.white,"bold","center")
            if choice==2 then
                local hold_hint = string.gsub(tr("hold_reset"),"A / [^ ]+",ctx.command("A",draft.controller,draft.language),1)
                fit(hold_hint,345,777,27,550,C.muted,"bold","center")
                Draw.rect(90,832,510,18,C.line)
                if hold > 0 then Draw.rect(93,835,504*hold/3,12,C.bad) end
            end
            return
        end
        fit(tr("general_settings"),44,186,40,600,C.white,"bold","left")
        local hint = if editing then tr("edit_hint") else tr("general_hint")
        if draft.controller == "playstation" then
            hint = string.gsub(hint,"%f[%w]A%f[%W]",ctx.command("A","playstation",draft.language))
        end
        fit(hint,44,246,26,600,C.muted,"plain","left")
        for i,f in ipairs(fields) do
            local y = 310+(i-1)*90
            local active = focus == i
            box(44,y,602,78,active,if active then C.cyan else nil)
            local ink_color = if active then ink else C.white
            local accent = if active then ink else C.cyan
            if active and editing then Draw.rect(53,y+70,584,4,ink) end
            local key = if f=="computer_scale" then "scale" else f
            local slot = if i<=4 then i-1 else 4
            local has_icon = symbol(slot,63,y+22,34,accent)
            fit(tr(key),if has_icon then 109 else 66,y+24,26,260,ink_color,"bold","left")
            if active and editing then
                symbol(7,378,y+22,32,accent)
                symbol(8,598,y+22,32,accent)
                fit(value(f),504,y+22,29,178,ink_color,"bold","center")
            else
                fit(value(f),620,y+24,29,240,accent,"bold","right")
            end
        end
        local gy, guide_active = 760, focus==6
        local gc = if guide_active then ink else C.white
        box(44,gy,602,78,guide_active,if guide_active then C.cyan else inactive)
        -- Open book, drawn with the same primitives as the settings cards.
        Draw.rect(67,gy+24,16,3,gc); Draw.rect(67,gy+27,3,27,gc)
        Draw.rect(83,gy+27,3,30,gc); Draw.rect(86,gy+24,16,3,gc)
        Draw.rect(99,gy+27,3,27,gc); Draw.rect(70,gy+52,13,3,gc)
        Draw.rect(86,gy+52,13,3,gc)
        symbol(8,590,gy+21,36,gc)
        fit(guide_strings.get((draft or current).language).button,345,gy+22,29,460,gc,"bold","center")
        Draw.rect(44,851,602,2,C.line)
        local red = {93,25,35,1}
        local ry = 867
        box(44,ry,602,78,focus==7,red)
        Draw.shape("ring",66,ry+20,38,38,C.bad)
        label("!",85,ry+23,25,C.white,"bold","center")
        fit(tr("reset_app"),125,ry+23,27,495,reset_allowed and C.white or C.muted,"bold","left")
        if focus == 7 and not reset_allowed then
            fit(tr("reset_unavailable"),345,950,20,550,C.muted,"plain","center")
        end
        if failed then fit(tr("save_error"),345,950,20,540,C.bad,"bold","center") end
    end
    function S.draw(w)
        if not mode then return end
        guide_tick += 1
        sx, sy = w/690, real.height()/1206
        sf = math.min(sx,sy)
        load()
        if mode == "guide" then
            ctx.background(w,real.height())
            ctx.header(w)
            local lang = (draft or current).language
            local units = (draft or current).units
            guide_display_constants.hold,guide_display_constants.min = guide_constants.hold,guide_constants.min
            guide_display_constants.surface,guide_display_constants.units = guide_constants.surface,units
            local imperial = units == "imperial" and (guide_chapter == 2 or guide_chapter == 4)
            local text_key = lang..":"..tostring(guide_chapter)
            local asset_key = text_key..(if imperial then ":ft" else ":m")
            local meta = if imperial then guide_imperial_text[text_key] else guide_text[text_key]
            if guide_asset_key ~= asset_key then
                release_guide_assets()
                guide_asset_key = asset_key
                guide_attempts,guide_retry_at = 0,guide_tick+3
            end
            if guide_tick >= guide_retry_at and guide_attempts < 3 and (not guide_picture or not guide_text_picture) then
                local function load_guide(path,tex)
                    local p,why = pictures_pool.load("realistic_diving_assets/leonida/"..path,tex)
                    if p then
                        guide_attempts = 0
                        return p
                    end
                    if why ~= "deferred" then
                        guide_attempts += 1
                        guide_retry_at = guide_tick+60
                        pcall(vise.log,"Dive guide texture failed: "..path.." name="..tex.." reason="..tostring(why))
                    end
                    return nil
                end
                if not guide_picture then
                    guide_picture = load_guide(string.format("guide_%02d.png",guide_chapter),
                        "leonida_95o_"..tostring(guide_chapter))
                    if guide_picture then guide_picture.original = true end
                end
                -- Wait for the previous text texture's deferred release before
                -- loading another language or measurement system.
                if meta and guide_picture and not guide_text_picture
                    and not pictures_pool.has_retired_prefix("l95t_") then
                    guide_text_picture = load_guide(meta.file,"l95t_"..string.gsub(lang,"[^%w]","").."_"..tostring(guide_chapter)..(if imperial then "_ft" else ""))
                end
            end
            local rows, diag = guide_ui.draw({
                Draw=Draw,C=C,label=label,fit=fit,glyph=glyph,symbol=symbol,
                manual=guide_origin == "settings",
                layout_key=tostring(sx)..":"..tostring(sy),
                measure=function(s,size,face) return ctx.measure(s,size*sf,face)/sx end,
                count=real.count,
                dropped=function() return real.state.dropped or 0 end,
            },guide_chapter,guide_scroll,lang,(draft or current).controller,
                guide_display_constants,guide_picture,guide_text_picture,meta)
            guide_rows = rows
            if failed then fit(tr("save_error"),345,993,22,550,C.bad,"bold","center") end
            if diag.dropped > 0 then
                local budget_id = asset_key..":"..(draft or current).controller
                if not guide_budget_logged[budget_id] then
                    guide_budget_logged[budget_id] = true
                    pcall(vise.log,"Dive guide budget "..budget_id.." primitives="..tostring(real.count())
                        .."/320 dropped="..tostring(diag.dropped))
                end
            end
            return
        end
        if not dialog then
            ctx.background(w,real.height())
            ctx.header(w)
        end
        local setup = mode == "setup"
        if not setup then
            if not dialog then ctx.footer(w) end
            draw_general()
            return
        end
        if setup then
            for i=1,4 do
                Draw.round_rect(44+(i-1)*153,155,143,6,3,if i<=step then C.cyan else C.line)
            end
        end
        local title, hint
        if not setup then title,hint = "settings","adjust"
        elseif step == 1 then title,hint = "welcome","language_hint"
        elseif step == 2 then title,hint = "controller_title","controller_hint"
        elseif step == 3 then title,hint = "prefs","adjust"
        else title,hint = "review","review_hint" end
        fit(tr(title),44,224,45,600,C.white,"bold","left")
        fit(tr(hint),44,288,27,600,C.muted,"plain","left")
        if not dialog then
        if setup and step == 1 then
            for i,name in ipairs(language_names) do
                local y = 340+(i-1)*105
                box(44,y,602,90,focus==i)
                fit(name,72,y+23,34,515,C.white,"bold","left")
            end
        elseif setup and step == 2 then
            for i,name in ipairs({"Xbox","PlayStation"}) do
                local y = 340+(i-1)*320
                box(44,y,602,290,focus==i)
                controller_art(if i==1 then "setup_xbox" else "setup_ps",195,y+10)
                label(name,345,y+201,37,C.white,"bold","center")
            end
        elseif setup and step == 4 then
            box(44,340,602,475,false)
            for i,f in ipairs(fields) do
                local y = 354+(i-1)*90
                local key = if f=="computer_scale" then "scale" else f
                fit(tr(key),69,y+13,26,245,C.muted,"plain","left")
                fit(value(f),620,y+12,29,280,C.cyan,"bold","right")
            end
            button(tr("finish"),865,true)
        else
            local start = if setup then 3 else 1
            local rows = if setup then 3 else 5
            local spacing = if setup then 165 else 100
            local height = if setup then 145 else 90
            for i=1,rows do
                local f = fields[start+i-1]
                local y = 340+(i-1)*spacing
                box(44,y,602,height,focus==i)
                local key = if f=="computer_scale" then "scale" else f
                local slot = if f=="language" then 0 elseif f=="controller" then 1
                    elseif f=="units" then 2 elseif f=="keyboard" then 3 else 4
                local has_icon = symbol(slot,65,y+12,30,C.cyan)
                fit(tr(key),if has_icon then 103 else 66,y+12,26,510,C.muted,"plain","left")
                local active = focus==i
                local arrow_color = active and C.cyan or C.white
                symbol(7,94,y+height*.49,40,arrow_color)
                symbol(8,556,y+height*.49,40,arrow_color)
                fit(value(f),345,y+height*.49,35,390,C.white,"bold","center")
            end
            if setup then button(tr("next"),865,focus==4)
            else
                button(tr("save"),850,focus==6)
                button(tr("reset"),938,focus==7)
            end
        end
        end
        if dialog then
            Draw.rect(0,0,690,1206,{2,14,24,.92})
            box(44,360,602,350,false)
            fit(tr(if dialog=="discard" then "discard" else "reset_confirm"),345,400,34,540,C.white,"bold","center")
            fit(tr("cancel"),185,590,30,240,choice==1 and C.cyan or C.muted,"bold","center")
            fit(tr("yes"),505,590,30,240,choice==2 and C.cyan or C.muted,"bold","center")
            if failed then fit(tr("save_error"),345,515,26,540,C.bad,"bold","center") end
        elseif failed then
            fit(tr("save_error"),345,875,28,560,C.bad,"bold","center")
        end
        local ps = draft.controller == "playstation"
        glyph("A",48,1065,42,C.white,ps)
        fit(tr("choose"),98,1072,23,190,C.white,"plain","left")
        glyph("B",350,1065,42,C.white,ps)
        fit(tr("back"),400,1072,23,230,C.white,"plain","left")
        if setup and step <= 2 then
            glyph("A",48,1010,38,C.muted,not ps)
            fit(tr("choose"),98,1016,22,190,C.muted,"plain","left")
            glyph("B",350,1010,38,C.muted,not ps)
            fit(tr("back"),400,1016,22,230,C.muted,"plain","left")
        end
    end
    function S.budget_key()
        if dialog then return "dialog" end
        if mode == "guide" then return "guide_"..tostring(guide_chapter) end
        if mode == "settings" then return "settings" end
        return "setup_"..tostring(step)
    end
    return S
end
return M
