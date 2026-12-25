-- Realistic Diving 1.0.0 | ThatDamn | 2026
-- Leonida Dive Log: physical-phone rendering prototype. All game calls run in on_tick.
local Draw = require("realistic_diving_ui_kit_draw")
local display = require("realistic_diving_dive_display")
local ui_strings = require("realistic_diving_dive_ui_strings")
local atlas_coords = require("realistic_diving_dive_ui_atlas")
local special_glyphs = require("realistic_diving_dive_special_glyphs")
local settings = nil
local ui_prefs = {units="metric", controller="xbox", keyboard="azerty", language="fr"}
local function language() return (settings and settings.language()) or ui_prefs.language end
local function tr(s) return ui_strings.text(s,language()) end
local Log = {}
local app_id, icon_key, generation = nil, nil, nil
local visible, opened, retry, guard = false, 0, 0, 0
local back_latched = false
local rt = nil
local gps_pending, action_message, action_seconds, action_failed = nil, nil, 0, false
local logo = nil
local detail_atlas, detail_atlas_tried = nil, false
local custom_edit, custom_request = nil, nil
local bg_picture, bg_tried = nil, false
local page_art, page_art_tried = {}, false
local base = "realistic_diving_assets/leonida/"
local W, H, FORMAT = 690, 1206, 28
local navy, cyan, white = { 5, 18, 30, 255 }, { 5, 232, 237, 255 }, { 245, 250, 255, 255 }
-- Colours in the drawing kit use RGB 0..255 and alpha 0..1.
navy[4], cyan[4], white[4] = 1, 1, 1
-- Phone/player actions blocked by phone-kit while a custom screen is open.
local BLOCK = {
    0x911CB09E, 0x0DC15ADD, 0x6319DB71, 0x4403F97F, 0xB1DA5574, 0x05CA7C52,
    0xAD7FCC5B, 0x1AF81D9E, 0xA65EBAB4, 0x65F9EC5B, 0x82A9B758, 0xDEB34313,
    0x43DBF61F, 0x37933367, 0xC7B5340A, 0x308588E6, 0x22A3B800, 0x156F7119,
    0xD596CFB0, 0x771D6E13, 0x7C0162C0, 0x4CF871D0,
}
-- Additional gameplay actions listed by ui_kit_game while the text keyboard
-- has focus. VISE pad reads remain available to the editor.
local KEYBOARD_BLOCK = {
    0xD9D0E1C0, 0x8FFC75D6, 0xCEFD9220, 0x07CE1E61, 0xF84FA74F,
    0xB2F377E8, 0xE30CD707, 0xDE794E3E, 0xDB096B85, 0x06052D11,
    0x7DCA9C75, 0xB73BCA77, 0xF19BE385, 0x9469BE68, 0xCEE12B50,
    0xD0842EDF, 0xF78D7337, 0x7F8D09B8, 0x9959A6F0, 0xF6BB7378,
    0x424BD2D2, 0xFEFAB9B4, 0x22E0F7E7, 0x9785CE13, 0x889A626F,
    0x4D8FB4C1, 0xFDA83190, 0xF63A17F9, 0x26A18F47,
    0x09A92B8B, 0x63A0D258, 0x65D24C98,
}
local pictures_pool = require("realistic_diving_dive_picture_lifecycle")
local button_pictures, button_retry = {}, {}
local ui_atlas, ui_atlas_lang, atlas_target, atlas_wait, atlas_retry = nil,nil,nil,0,0
local special_atlas, special_wait, special_queued = nil,0,false
local function request_special_atlas()
    if special_atlas or special_wait > 0 or special_queued then return end
    special_queued = true
    local p, why = pictures_pool.load("realistic_diving_assets/leonida/ui_special_glyphs.png","ldl_special_glyphs")
    if p then special_atlas = p
    elseif why ~= "deferred" then special_wait = 120 end
end
local function atlas_entry(s)
    local map = atlas_coords[ui_atlas_lang]
    if ui_atlas and map then return map[s],map.__height end
    return nil
end
local function log(s) pcall(vise.log, "Leonida Dive Log RT: " .. s) end
local function native(name, sig, ...) return vise.native.call(name, sig, ...) end
local function phone()
    if type(vise.gameui) ~= "table" or not vise.gameui.available() then return nil end
    return vise.gameui.phone
end
local function valid(e) return type(e) == "string" and vise.native.handle_valid(e) end
local function handset()
    local ped = native("PLAYER::PLAYER_PED_ID", "->h")
    if not valid(ped) then return nil, nil end
    if native("ENTITY::IS_ENTITY_DEAD", "h->b", ped) == true then return nil, nil end
    -- Same model/attached-entity check as phone-kit's 1.0.2.1 runtime.
    local model = native("MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u32", ped)
    if type(model) ~= "number" or model == 0 then return ped, nil end
    for _, name in ipairs({
        "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND",
        "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND",
    }) do
        local e = native(name, "h->h", ped)
        if valid(e) and native("ENTITY::GET_ENTITY_MODEL", "h->u32", e) == model then
            return ped, e
        end
    end
    return ped, nil
end
local function screen(e) return native("HUD::_GET_ENTITY_RENDER_TARGET_ID", "h,i32->i32", e, 0) end
local function set_screen(e, id)
    return native("GRAPHICS::_UPDATE_RENDER_TARGET_ON_ENTITY", "h,i32,i32->i32", e, 0, id)
end
local function block()
    for _, control in ipairs(BLOCK) do
        native("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, false)
    end
    if custom_edit and custom_edit.keyboard then
        for _, control in ipairs(KEYBOARD_BLOCK) do
            native("PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, control, false)
        end
    end
end
local function free_target()
    if not rt then return end
    native("GRAPHICS::_DEALLOCATE_RENDER_TARGET", "i32->", rt.id)
    log("target released id=" .. tostring(rt.id))
    rt = nil
end
-- Never free a target that may still be attached to a live phone.
-- A display read can lag the swap. Request restoration even if it still reports the original ID.
local function release_step(dt, unloading)
    if not rt or not rt.releasing then return end
    if not rt.attached then free_target() return end
    local ok, current = pcall(screen, rt.entity)
    if not ok or type(current) ~= "number" or current <= 0 then
        local exists_ok, exists = pcall(native, "ENTITY::DOES_ENTITY_EXIST", "h->b", rt.entity)
        if exists_ok and exists == false then
            rt.detached = true
            rt.settle = rt.settle or 0.5
        else
            if not rt.warned then
                rt.warned = true
                log("cannot read screen during restoration; retaining target")
            end
            if unloading then log("unload: target retained for safety") end
            return
        end
    elseif current ~= rt.id and current ~= rt.original then
        -- Another display owns the slot. Do not overwrite it.
        rt.detached = true
        rt.settle = rt.settle or 0.5
        if not rt.external_logged then
            rt.external_logged = true
            log("screen replaced externally id=" .. tostring(current))
        end
    else
        rt.restore_age = (rt.restore_age or 0) + math.max(0, dt)
        if not rt.restore_requested or (current == rt.id and rt.restore_age >= 0.75) then
            local restored, err = pcall(set_screen, rt.entity, rt.original)
            rt.restore_requested = restored
            rt.restore_age = 0
            rt.settle = nil
            log(if restored then "native screen restoration requested"
                else "screen restoration error: " .. tostring(err))
        end
        if not rt.restore_requested or current ~= rt.original then
            rt.settle = nil
            if unloading then log("unload: restoration unconfirmed; target retained") end
            return
        end
        -- The read may be stale, so allow the game time to process the request.
        rt.settle = rt.settle or 0.5
    end
    if unloading then
        -- No future tick can establish the settling interval.
        log("unload: target retained until host cleanup (settling not confirmed)")
        return
    end
    rt.settle -= math.max(0, dt)
    if rt.settle <= 0 then free_target() end
end
local function stop(reason)
    if settings then settings.close() end
    custom_edit, custom_request = nil, nil
    gps_pending, action_message, action_seconds, action_failed = nil, nil, 0, false
    if visible then log("closed: " .. reason) end
    visible = false
    if rt and not rt.releasing then rt.releasing = true end
end
local function unregister()
    local p = phone()
    if p and app_id then pcall(p.app_remove, app_id) end
    app_id = nil
    if icon_key then pcall(vise.gameui.picture_release, icon_key) end
    icon_key = nil
end
function Log.is_open() return visible or guard > 0 or back_latched end
function Log.close()
    stop("unload")
    if settings then settings.release() end
    guard = 0
    back_latched = false
    pcall(release_step, 0, true)
    if rt then log("unload: target could not be safely released") end
    unregister()
    if logo then Draw.detach_picture(logo); pictures_pool.retire(logo); logo = nil end
    if bg_picture then Draw.detach_picture(bg_picture); pictures_pool.retire(bg_picture); bg_picture = nil end
    if detail_atlas then Draw.detach_picture(detail_atlas); pictures_pool.retire(detail_atlas); detail_atlas = nil end
    for _,p in pairs(button_pictures) do pictures_pool.retire(p) end
    table.clear(button_pictures)
    table.clear(button_retry)
    for _, picture in pairs(page_art) do pictures_pool.retire(picture) end
    page_art = {}
    pictures_pool.retire(ui_atlas)
    ui_atlas,ui_atlas_lang = nil,nil
    pictures_pool.retire(special_atlas)
    special_atlas = nil
    pictures_pool.shutdown()
    if Draw.state and Draw.state.atlas_key then
        pcall(vise.gameui.picture_release, Draw.state.atlas_key)
    end
end
local function trace_error(err)
    return tostring(err)
end
-- Screen content uses the same physical render target for the entire session.
local page, selected, loading, page_fade = 1, 1, 0, 1
local chosen_entry = nil
local detail_entry, detail_index, confirm_delete, delete_choice = nil, 1, false, 1
local detail_fallback_page = 1
local delete_request, delete_error = nil, nil
local favorite_request = nil
local selected_by_page = { 1, 1, 1, 1 }
local budget_warned = {}
local C = {
    bg = { 3, 21, 34, 1 }, panel = { 8, 42, 61, 1 }, cyan = { 0, 240, 245, 1 },
    white = { 255, 255, 255, 1 }, muted = { 168, 197, 211, 1 },
    coral = { 255, 120, 77, 1 }, line = { 38, 85, 105, 1 },
    dark = { 2, 14, 24, 1 }, faint = { 15, 55, 73, 1 },
    good = { 46, 224, 146, 1 }, warning = { 255, 166, 72, 1 }, bad = { 255, 83, 91, 1 },
}
local tabs = { "CARNET", "FAVORIS", "RECORDS", "RÉGLAGES" }
-- Empty until the statistics and history are connected in a later phase.
local entries = { {}, {} }

-- The game's dynamic font atlas can lack French glyphs. Use the bundled
-- Roboto atlas for accented labels, synthesizing only missing accent marks.
local Kit = require("realistic_diving_ui_kit_font")
local kit_fonts = {}
local accents = {
    [193]={65,"acute"}, [195]={65,"tilde"}, [196]={65,"diaeresis"}, [205]={73,"acute"},
    [209]={78,"tilde"}, [211]={79,"acute"}, [213]={79,"tilde"}, [214]={79,"diaeresis"},
    [218]={85,"acute"}, [225]={97,"acute"}, [227]={97,"tilde"}, [228]={97,"diaeresis"},
    [237]={105,"acute"}, [241]={110,"tilde"}, [243]={111,"acute"}, [245]={111,"tilde"},
    [250]={117,"acute"},
    [192]={65,"grave"}, [193]={65,"acute"}, [194]={65,"circumflex"}, [199]={67,"cedilla"},
    [200]={69,"grave"}, [201]={69,"acute"}, [202]={69,"circumflex"}, [203]={69,"diaeresis"},
    [206]={73,"circumflex"}, [207]={73,"diaeresis"}, [212]={79,"circumflex"},
    [217]={85,"grave"}, [219]={85,"circumflex"}, [220]={85,"diaeresis"},
    [224]={97,"grave"}, [226]={97,"circumflex"}, [231]={99,"cedilla"},
    [232]={101,"grave"}, [233]={101,"acute"}, [234]={101,"circumflex"}, [235]={101,"diaeresis"},
    [238]={105,"circumflex"}, [239]={105,"diaeresis"}, [244]={111,"circumflex"},
    [249]={117,"grave"}, [251]={117,"circumflex"}, [252]={117,"diaeresis"},
    [246]={111,"diaeresis"},
    [255]={121,"diaeresis"}, [376]={89,"diaeresis"},
    [204]={73,"grave"}, [210]={79,"grave"}, [236]={105,"grave"}, [242]={111,"grave"},
}
for _, font in ipairs(Kit.fonts) do
    local index = {}
    for i=1,#font.glyphs,7 do index[font.glyphs[i]] = i end
    table.insert(kit_fonts, {font=font, index=index})
end
local function decode_label(s)
    local out, i = {}, 1
    while i <= #s do
        local b = string.byte(s, i)
        local n, code = 0, b
        if b >= 0xF0 then n, code = 3, b-0xF0
        elseif b >= 0xE0 then n, code = 2, b-0xE0
        elseif b >= 0xC0 then n, code = 1, b-0xC0 end
        for j=1,n do code = code*64 + ((string.byte(s,i+j) or 0x80)-0x80) end
        table.insert(out, code)
        i += n+1
    end
    return out
end
-- Split UTF-8 into characters for limits and editing (all input comes from
-- the validated store or the on-screen key table).
local function text_chars(s)
    local out, i = {}, 1
    while i <= #s do
        local b = string.byte(s, i)
        local n = if b >= 240 then 4 elseif b >= 224 then 3 elseif b >= 192 then 2 else 1
        table.insert(out, string.sub(s, i, i+n-1))
        i += n
    end
    return out
end
local function accented_label(s, x, y, size, color, face, align, tracking)
    local target = size * Draw.state.screen_h / 1080
    local best, distance = nil, math.huge
    for _, entry in ipairs(kit_fonts) do
        if entry.font.face == face and math.abs(entry.font.size-target) < distance then
            best, distance = entry, math.abs(entry.font.size-target)
        end
    end
    if not best or not Draw.state.atlas_key then return false end
    request_special_atlas()
    local font, index = best.font, best.index
    local scale, glyphs, pieces, width = size/font.size, font.glyphs, {}, 0
    local codes = {}
    for _, code in ipairs(decode_label(s)) do
        if special_atlas and special_glyphs.glyphs[code] then table.insert(codes, code)
        elseif code == 223 then table.insert(codes, 115); table.insert(codes, 115)
        elseif code == 0x1E9E then table.insert(codes, 83); table.insert(codes, 83)
        elseif code == 339 then table.insert(codes, 111); table.insert(codes, 101)
        elseif code == 338 then table.insert(codes, 79); table.insert(codes, 69)
        elseif code == 230 then table.insert(codes, 97); table.insert(codes, 101)
        elseif code == 198 then table.insert(codes, 65); table.insert(codes, 69)
        else table.insert(codes, code) end
    end
    for _, code in ipairs(codes) do
        local special = special_atlas and special_glyphs.glyphs[code]
        if special then
            local advance = special[3]*size/special_glyphs.size
            table.insert(pieces, {special=special, advance=advance, code=code})
            width += advance + tracking
            continue
        end
        local mark = nil
        local pos = index[code]
        -- Draw accents ourselves: rotated sprite lines can reverse their slope
        -- on the game backend. Use the base atlas glyph and screen-space steps.
        if accents[code] then
            pos, mark = index[accents[code][1]], accents[code][2]
        end
        if not pos and code == 0x2019 then pos = index[39] end
        if not pos and code == 0x00B0 then pos, mark = index[32], "degree" end
        if not pos and code == 191 then pos, mark = index[63], "inverted_question" end
        if not pos and code == 161 then pos, mark = index[33], "inverted_exclamation" end
        if not pos and code == 186 then pos, mark = index[32], "ordinal" end
        if not pos and code == 216 then pos, mark = index[79], "slash" end
        if not pos and code == 248 then pos, mark = index[111], "slash" end
        if not pos and code == 0x2026 then pos, mark = index[32], "ellipsis" end
        if not pos and (code == 0x2013 or code == 0x2014 or code == 0x2212) then pos, mark = index[45], nil end
        if not pos then pos, mark = index[32], "unknown" end
        if pos then
            table.insert(pieces, {pos=pos, mark=mark, code=code})
            width += glyphs[pos+6]*scale + tracking
        end
    end
    if #pieces > 0 then width -= tracking end
    if align == "center" then x -= width/2 elseif align == "right" then x -= width end
    local atlas = {key=Draw.state.atlas_key, name=Kit.name}
    for _, p in ipairs(pieces) do
        if p.special then
            local g, k = p.special, size/special_glyphs.size
            Draw.image(special_atlas, x-4*k, y-special_glyphs.cap_top*k,
                special_glyphs.cell*k, special_glyphs.cell*k, color,
                {g[1]/special_glyphs.width,g[2]/special_glyphs.height,
                 (g[1]+special_glyphs.cell)/special_glyphs.width,
                 (g[2]+special_glyphs.cell)/special_glyphs.height})
            x += p.advance + tracking
            continue
        end
        local i = p.pos
        local gx,gy,gw,gh,off,advance = glyphs[i+1],glyphs[i+2],glyphs[i+3],glyphs[i+4],glyphs[i+5],glyphs[i+6]
        if glyphs[i] ~= 32 and p.mark ~= "inverted_question" and p.mark ~= "inverted_exclamation" then
            Draw.image(atlas, x+off*scale, y-(font.cap_top or font.pad)*scale, gw*scale, gh*scale, color,
                {gx/Kit.width,gy/Kit.height,(gx+gw)/Kit.width,(gy+gh)/Kit.height})
        end
        if p.mark then
            local cx, lower = x+advance*scale/2, p.code >= 224 and p.code < 256
            local top = y + (lower and size*.04 or -size*.22)
            local bottom = top + size*.13
            local thick = math.max(1.4,size*.05)
            local marks = {acute=0, grave=1, circumflex=2, diaeresis=3, cedilla=4}
            local mark_index = marks[p.mark]
            if p.mark == "inverted_question" or p.mark == "inverted_exclamation" then
                local left, top, t = x+size*.08, y, math.max(1,size*.055)
                Draw.rect(left+size*.10,top,t,t,color)
                Draw.rect(left+size*.10,top+size*.16,t,size*.24,color)
                if p.mark == "inverted_question" then
                    Draw.rect(left+size*.10,top+size*.39,size*.22,t,color)
                    Draw.rect(left+size*.28,top+size*.40,t,size*.17,color)
                    Draw.rect(left+size*.08,top+size*.56,size*.24,t,color)
                end
            elseif p.mark == "ordinal" then
                Draw.shape("ring",x+size*.02,y,size*.25,size*.25,color)
            elseif p.mark == "slash" then
                Draw.line(cx-size*.22,y+size*.67,cx+size*.22,y-size*.04,thick,color)
            elseif p.mark == "ellipsis" then
                for j=0,2 do Draw.rect(x+size*(.03+j*.13),y+size*.62,thick,thick,color) end
            elseif p.mark == "unknown" then
                Draw.shape("ring",x+size*.04,y+size*.18,size*.22,size*.22,color)
            elseif detail_atlas and mark_index then
                local u = mark_index*32
                if p.mark == "cedilla" then
                    Draw.image(detail_atlas, cx-size*.10, y+size*.64, size*.20, size*.23, color,
                        {u/1024,900/1024,(u+32)/1024,932/1024})
                else
                    Draw.image(detail_atlas, cx-size*.19, top-size*.025, size*.38, size*.18, color,
                        {u/1024,900/1024,(u+32)/1024,932/1024})
                end
            elseif p.mark == "degree" then
                Draw.shape("ring", x+size*.02, y-size*.02, size*.20, size*.20, color)
            elseif p.mark == "acute" or p.mark == "grave" then
                for step=0,2 do
                    local dx = (step-1)*size*.055
                    local dy = (1-step)*size*.045
                    if p.mark == "grave" then dx = -dx end
                    Draw.rect(cx+dx-size*.035, (top+bottom)/2+dy-size*.025,
                        size*.07, size*.05, color)
                end
            elseif p.mark == "tilde" then
                Draw.rect(cx-size*.16,top+size*.04,size*.11,thick,color)
                Draw.rect(cx-size*.05,top,size*.11,thick,color)
                Draw.rect(cx+size*.06,top-size*.02,size*.10,thick,color)
            elseif p.mark == "circumflex" then
                Draw.line(cx-size*.14,bottom,cx,top,thick,color)
                Draw.line(cx,top,cx+size*.14,bottom,thick,color)
            elseif p.mark == "diaeresis" then
                Draw.rect(cx-size*.12,top,thick*1.4,thick*1.4,color)
                Draw.rect(cx+size*.06,top,thick*1.4,thick*1.4,color)
            elseif p.mark == "cedilla" then
                Draw.line(cx,y+size*.66,cx-size*.06,y+size*.82,thick,color)
            end
        end
        x += advance*scale + tracking
    end
    return true
end
-- Fixed labels and stars share a texture. Each takes one game sprite.
local detail_labels = {
    ["DÉFINIR LE GPS"]=0, ["AJOUTER AUX FAVORIS"]=1, ["RETIRER DES FAVORIS"]=2,
    ["SUPPRIMER LA PLONGÉE"]=3, ["B  Retour"]=4, ["Supprimer cette plongée ?"]=5,
    ["Cette action est irréversible."]=6, ["ANNULER"]=7, ["SUPPRIMER"]=8,
    ["Destination GPS définie"]=9, ["GPS indisponible"]=10,
    ["Plongée ajoutée aux favoris"]=11, ["Plongée retirée des favoris"]=12,
    ["Sauvegarde du favori impossible"]=13, ["AJOUTER UNE NOTE"]=14,
    ["Données indisponibles"]=15,
    ["FICHE DE PLONGÉE"]=16, ["PROFONDEUR MAX."]=17, ["DURÉE"]=18,
    ["DISTANCE PARCOURUE"]=19, ["VITESSE MOYENNE"]=20, ["DÉCOMPRESSION"]=21,
    ["Aucun palier requis"]=22, ["Temps demandé"]=23, ["Temps effectué"]=24,
    ["Paliers validés"]=25, ["ACTIONS"]=26, ["CARNET"]=27, ["FAVORIS"]=28,
    ["PLONGÉES"]=29, ["TEMPS CUMULÉ"]=30, ["DISTANCE CUMULÉE"]=31,
}
local detail_widths = {232,343,325,370,137,386,417,148,175,348,246,411,395,482,298,331,285,297,99,346,280,261,286,244,230,212,136,121,130,157,236,305}
local function star_sprite(x, y, size, color, filled)
    if not detail_atlas then return false end
    local u = if filled then 64 else 0
    Draw.image(detail_atlas, x, y, size, size, color, {u/1024, 0, (u+64)/1024, 64/1024})
    return true
end
local ps_names = {
    fr={"Croix","Cercle","Carré","Triangle"}, en={"Cross","Circle","Square","Triangle"},
    de={"Kreuz","Kreis","Quadrat","Dreieck"}, it={"Croce","Cerchio","Quadrato","Triangolo"},
    es={"Cruz","Círculo","Cuadrado","Triángulo"}, ["pt-BR"]={"Cruz","Círculo","Quadrado","Triângulo"},
}
local function command_for(key, controller, lang)
    local index = ({A=1,B=2,X=3,Y=4})[key]
    if controller == "playstation" and index then
        return (ps_names[lang] or ps_names.fr)[index]
    end
    return display.button(key, controller)
end
local function command(key) return command_for(key,ui_prefs.controller,language()) end
local function command_text(s)
    if s == "B Retour" then return command("B").." "..tr("Retour") end
    if ui_prefs.controller ~= "playstation" then return s end
    -- Only known command legends are translated; user text is never rewritten.
    local legends = {
        ["B  Retour"]=command("B").."  "..tr("Retour"), ["B Retour"]=command("B").." "..tr("Retour"),
        ["A Modifier  |  B Retour"]=command("A").." "..tr("Modifier").."  |  "..command("B").." "..tr("Retour"),
        ["LB / RB"]="L1 / R1",
    }
    return legends[s] or s
end
local function label(s, x, y, size, color, face, align, tracking, raw)
    if not raw then s = command_text(tr(s)) end
    face, align, tracking = face or "plain", align or "left", tracking or 0
    local sprite, atlas_height = atlas_entry(s)
    if sprite and tracking == 0 then
        local k = size/32
        local width = (sprite[3]-6)*k
        if align == "center" then x -= width/2 elseif align == "right" then x -= width end
        Draw.image(ui_atlas,x-3*k,y-6*k,sprite[3]*k,sprite[4]*k,color,
            {sprite[1]/2048,sprite[2]/atlas_height,(sprite[1]+sprite[3])/2048,
                (sprite[2]+sprite[4])/atlas_height})
        return
    end
    local slot = if ui_prefs.language == "fr" then detail_labels[s] else nil
    if detail_atlas and slot and tracking == 0 then
        local u, v, scale = (slot%2)*512, 64+math.floor(slot/2)*48, size/30
        local center = if align == "center" then x
            elseif align == "right" then x-detail_widths[slot+1]*scale/2
            else x+detail_widths[slot+1]*scale/2
        Draw.image(detail_atlas, center-256*scale, y-10*scale, 512*scale, 48*scale, color,
            {u/1024, v/1024, (u+512)/1024, (v+48)/1024})
        return
    end
    local nonascii = false
    for i=1,#s do if string.byte(s,i) >= 128 then nonascii = true break end end
    if nonascii and accented_label(s,x,y,size,color,face,align,tracking) then return end
    Draw.text(s, x, y, { size=size, color=color, face=face, align=align, tracking=tracking, capline=true })
end
local function fit_label(s, x, y, size, max_width, color, face, align, raw)
    if not raw then s = command_text(tr(s)) end
    local sprite = atlas_entry(s)
    local measured = if sprite then (sprite[3]-6)*size/32 else Draw.measure(s, size, face)
    if measured > max_width and measured > 0 then size = size*max_width/measured end
    label(s, x, y, size, color, face, align, nil, true)
end
local function button_hint(key, caption, x, y, width, color)
    caption = tr(caption)
    local names = {A="cross",B="circle",X="square",Y="triangle"}
    local name = if ui_prefs.controller == "playstation" then names[key] or
        (if key == "LB" then "L1" elseif key == "RB" then "R1" elseif key == "LT" then "L2" elseif key == "RT" then "R2" else key) else key
    if not button_pictures[name] and opened >= (button_retry[name] or 0) then
        local p,why = pictures_pool.load("realistic_diving_assets/ocean_pro/hud/key_"..name..".png", "ldl_key_"..name)
        if p then
            button_pictures[name] = p
        elseif why ~= "deferred" then
            button_retry[name] = opened + 5
        end
    end
    local pic = button_pictures[name]
    if pic then
        Draw.image(pic, x, y-2, 29, 29, C.white)
        fit_label(caption, x+36, y, 21, width-36, color, "plain")
    else
        fit_label(command(key).." "..caption, x, y, 21, width, color, "plain")
    end
end
local function limited_label(s, x, y, size, width, color, limit, align)
    local chars, cost, shown = text_chars(s), 0, {}
    local room = math.max(0, limit-Draw.count()-3)
    for _, ch in ipairs(chars) do
        local code = decode_label(ch)[1]
        local n = if accents[code] then (if detail_atlas then 2 else 4)
            elseif code == 339 or code == 338 or code == 230 or code == 198 then 2 else 1
        if cost+n > room then table.insert(shown, "...") break end
        table.insert(shown, ch)
        cost += n
    end
    if #shown > 0 then fit_label(table.concat(shown), x, y, size, width, color, "plain", align or "left", true) end
end
local function line(x1, y1, x2, y2, color, thick)
    Draw.line(x1, y1, x2, y2, thick or 2, color)
end
local function card(x, y, w, h, selected_card)
    Draw.round_rect(x, y, w, h, 17, selected_card and C.cyan or C.line)
    Draw.round_rect(x + 2, y + 2, w - 4, h - 4, 15, C.panel)
end
local function icon(kind, x, y, s, color)
    local function l(a,b,c,d,t) line(x+a*s,y+b*s,x+c*s,y+d*s,color,t or 3) end
    local function ring(a,b,w,h) Draw.shape("ring", x+a*s, y+b*s, w*s, h*s, color) end
    if kind == "time" then
        ring(.13,.19,.74,.74); l(.39,.06,.61,.06); l(.5,.06,.5,.19)
        l(.5,.34,.5,.57); l(.5,.57,.68,.66)
    elseif kind == "pin" then
        ring(.22,.06,.56,.56); ring(.39,.23,.22,.22)
        l(.27,.51,.5,.91); l(.5,.91,.73,.51)
    elseif kind == "depth" then
        l(.5,.08,.5,.57); l(.32,.40,.5,.59); l(.5,.59,.68,.40)
        l(.08,.76,.29,.70); l(.29,.70,.51,.80); l(.51,.80,.72,.70); l(.72,.70,.92,.76)
    elseif kind == "star" then
        if star_sprite(x, y, s, color, false) then return end
        local pts = {{.5,.06},{.61,.37},{.94,.38},{.68,.58},{.78,.91},
            {.5,.71},{.22,.91},{.32,.58},{.06,.38},{.39,.37},{.5,.06}}
        for i=1,#pts-1 do l(pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2],3) end
    elseif kind == "book" then
        Draw.frame(x+.16*s,y+.12*s,.68*s,.76*s,3,color)
        l(.30,.32,.70,.32); l(.30,.49,.70,.49); l(.30,.66,.58,.66)
    elseif kind == "distance" then
        ring(.08,.12,.29,.29); ring(.63,.59,.29,.29)
        l(.30,.42,.46,.53); l(.46,.53,.64,.49); l(.64,.49,.74,.60)
    elseif kind == "trophy" then
        l(.25,.13,.75,.13); l(.25,.13,.32,.51); l(.75,.13,.68,.51)
        l(.32,.51,.50,.63); l(.50,.63,.68,.51); l(.5,.63,.5,.85); l(.27,.87,.73,.87)
        l(.25,.25,.08,.25); l(.08,.25,.14,.49); l(.14,.49,.32,.55)
        l(.75,.25,.92,.25); l(.92,.25,.86,.49); l(.86,.49,.68,.55)
    end
end
local function favorite_star(x, y, size, color, filled)
    if star_sprite(x, y, size, color, filled) then return end
    if filled then
        local points = {{.5,.06},{.61,.37},{.94,.38},{.68,.58},{.78,.91},
            {.5,.71},{.22,.91},{.32,.58},{.06,.38},{.39,.37}}
        -- Fill the star in horizontal strips using the same outline as the icon.
        for row=0,11 do
            local yy = .06 + (row+.5)*.85/12
            local crossings = {}
            for i=1,#points do
                local a, b = points[i], points[i%#points+1]
                if (a[2] <= yy and b[2] > yy) or (b[2] <= yy and a[2] > yy) then
                    table.insert(crossings, a[1]+(yy-a[2])*(b[1]-a[1])/(b[2]-a[2]))
                end
            end
            table.sort(crossings)
            for i=1,#crossings-1,2 do
                Draw.rect(x+crossings[i]*size, y+(.06+row*.85/12)*size,
                    (crossings[i+1]-crossings[i])*size, .85*size/12, color)
            end
        end
    end
    icon("star", x, y, size, color)
end
local function load_art()
    if not detail_atlas_tried then
        detail_atlas_tried = true
        detail_atlas = Draw.picture(base .. "detail_ui.png", "leonida_dive_log_detail_ui")
        if not detail_atlas then log("detail texture unavailable; using drawing fallback") end
    end
    if not logo then
        logo = Draw.picture(base .. "logo.png", "leonida_dive_log_logo")
        if not logo then error("logo texture unavailable") end
    end
    if not bg_tried then
        bg_tried = true
        bg_picture = Draw.picture(base .. "loading_background.png", "leonida_dive_log_loading")
        if not bg_picture then log("loading background unavailable; using navy background") end
    end
end
local function header(w)
    Draw.image(logo, 27, 28, 64, 64, C.white)
    line(105, 35, 105, 86, C.muted, 2)
    label("DIVE LOG", 124, 41, 34, C.white, "condensed", "left", 3)
    line(28, 107, w-28, 107, C.cyan, 2)
end
local function footer(w)
    local left, width = 24, (w-48)/4
    line(24, 982, w-24, 982, C.line, 2)
    for i=1,4 do
        local x = left+(i-1)*width
        fit_label(tabs[i], x+width/2, 1007, 21, width-12, i==page and C.white or C.muted, "bold", "center")
        if i==page then Draw.round_rect(x+12, 1042, width-24, 5, 2, C.cyan) end
    end
end
-- Read-only display values from the main script. No storage access here.
local stats_display, last_stats = nil, nil
local stat_keys = {"max_depth_m","longest_dive_s","max_distance_m","dive_count","total_underwater_s","total_distance_m"}
local function number(v)
    if type(v) ~= "number" or v ~= v or v < 0 or v >= 1000000000000 then return nil end
    return v
end
local function decimal(v, digits)
    return (string.format("%." .. tostring(digits) .. "f", v):gsub("%.", ","))
end
local function duration(v, long)
    if not v then return "--" end
    local s = math.floor(v)
    if long then
        return string.format("%02.0f:%02d:%02d", math.floor(s/3600), math.floor(s/60)%60, s%60)
    end
    return string.format("%02.0f:%02d", math.floor(s/60), s%60)
end
local function measure_text(s)
    return if ui_prefs.language == "en" then s else (s:gsub("%.", ","))
end
local function depth_text(v) return measure_text(display.depth(v, ui_prefs.units)) end
local function speed_text(v) return measure_text(display.speed(v, ui_prefs.units, 2)) end
local function distance(v) return measure_text(display.distance(v, ui_prefs.units)) end
function Log.set_history(records)
    if type(records) ~= "table" then return end
    local previous = detail_entry and detail_entry.id
    entries[1] = records
    local favorites = {}
    for _, r in ipairs(records) do if r.favorite then table.insert(favorites, r) end end
    entries[2] = favorites
    for i=1,2 do selected_by_page[i] = math.max(1, math.min(selected_by_page[i], #entries[i])) end
    selected = math.max(1, math.min(selected, #(entries[page] or {})))
    selected_by_page[page] = selected
    if previous then
        detail_entry = nil
        for _, r in ipairs(records) do
            if r.id == previous then detail_entry = r break end
        end
        if not detail_entry then confirm_delete = false end
    end
end
function Log.take_favorite_request()
    local request = favorite_request
    favorite_request = nil
    if request then return request.id, request.favorite end
    return nil, nil
end
function Log.favorite_result(id, favorite, ok, why)
    if ok then
        if detail_entry and detail_entry.id == id then detail_entry.favorite = favorite end
        action_message = if favorite then "Plongée ajoutée aux favoris" else "Plongée retirée des favoris"
    else
        action_message = "Sauvegarde du favori impossible"
    end
    action_seconds, action_failed = 3, not ok
end
function Log.take_custom_request()
    local r = custom_request
    custom_request = nil
    if r then return r.id, r.name, r.note end
    return nil, nil, nil
end
function Log.custom_result(id, name, note, ok, why)
    if not custom_edit or custom_edit.id ~= id then return end
    if ok then
        if string.match(name, "^%s*$") then name = "" end
        if detail_entry and detail_entry.id == id then
            detail_entry.name = if name == "" then string.format("Plongée N° %03d", id) else name
            detail_entry.notes = if note == "" then false else note
        end
        custom_edit = nil
        action_message, action_seconds, action_failed = "Modifications enregistrées", 3, false
    else
        custom_edit.error = "Sauvegarde impossible"
    end
end
function Log.take_delete_request()
    local id = delete_request
    delete_request = nil
    return id
end
function Log.delete_result(id, ok, why)
    if ok then
        detail_entry, confirm_delete, delete_error, detail_index = nil, false, nil, 1
        gps_pending, action_message, action_seconds, action_failed = nil, nil, 0, false
    else
        delete_error = "Enregistrement impossible"
        confirm_delete = false
    end
end
function Log.set_stats(values)
    if type(values) ~= "table" then stats_display, last_stats = nil, nil return end
    local same = last_stats ~= nil
    if same then
        for _, k in ipairs(stat_keys) do if last_stats[k] ~= values[k] then same = false break end end
    end
    if same then return end
    last_stats = {}
    for _, k in ipairs(stat_keys) do last_stats[k] = values[k] end
    local depth, count = number(values.max_depth_m), number(values.dive_count)
    stats_display = {
        depth = if depth then depth_text(depth) else "--",
        longest = duration(number(values.longest_dive_s), false),
        max_distance = distance(number(values.max_distance_m)),
        count = if count then string.format("%.0f", math.floor(count)) else "--",
        total_time = duration(number(values.total_underwater_s), true),
        total_distance = distance(number(values.total_distance_m)),
    }
end
local function stat_value(key)
    return stats_display and stats_display[key] or "--"
end

local function stat_pair(x, y, width, kind, title, key)
    icon(kind, x, y+4, 40, C.cyan)
    label(title, x+50, y+2, 20, C.muted, "bold")
    fit_label(stat_value(key), x+50, y+32, 34, width-52, C.white, "heavy")
end
local function empty_state(w, y, kind, message, hint)
    local height = math.min(600, 950-y)
    local center = y+height/2
    card(28, y, w-56, height, false)
    icon(kind, w/2-30, center-86, 60, kind=="star" and C.coral or C.cyan)
    label(message, w/2, center-7, 28, C.white, "bold", "center")
    fit_label(hint, w/2, center+40, 19, w-90, C.muted, "plain", "center")
end
-- Notes remain unregistered until a handler exists.
local detail_actions = {
    { id = "gps", label = "DÉFINIR LE GPS" },
    { id = "favorite", label = "AJOUTER AUX FAVORIS" },
    { id = "custom", label = "PERSONNALISER" },
    { id = "delete", label = "SUPPRIMER LA PLONGÉE" },
}
local function wrap_note(s)
    local chars, lines, start = text_chars(s), {}, 1
    while start <= #chars do
        local last = math.min(start+21, #chars)
        if last < #chars then
            for i=last, start+1, -1 do
                if chars[i] == " " then last = i-1 break end
            end
        end
        table.insert(lines, table.concat(chars, "", start, last))
        start = last+1
        if chars[start] == " " then start += 1 end
    end
    if #lines == 0 then lines[1] = "" end
    return lines
end
local function open_custom(r)
    local generic = string.format("Plongée N° %03d", r.id)
    local name = if type(r.name) == "string" and r.name ~= generic then r.name else ""
    local note = if type(r.notes) == "string" then r.notes else ""
    custom_edit = { id = r.id, name = name, note = note, old_name = name, old_note = note,
        focus = 1, scroll = 1, lines = wrap_note(note) }
end
local function cancel_custom()
    if custom_edit.name ~= custom_edit.old_name or custom_edit.note ~= custom_edit.old_note then
        custom_edit.discard, custom_edit.choice = true, 1
    else
        custom_edit = nil
    end
end
local function open_field(field)
    local e = custom_edit
    e.keyboard = { field = field, chars = text_chars(e[field]), row = 1, col = 1,
        page = 1, upper = false, repeat_elapsed = 0, repeat_next = 0 }
end
local function finish_field()
    local e, k = custom_edit, custom_edit.keyboard
    e[k.field] = table.concat(k.chars)
    e.keyboard, e.error, e.scroll = nil, nil, 1
    e.lines = wrap_note(e.note)
end
local lower_fr = text_chars("éèêëàâäçîïôöùûüÿœæáíóúñãõßìò")
local upper_fr = text_chars("ÉÈÊËÀÂÄÇÎÏÔÖÙÛÜŸŒÆÁÍÓÚÑÃÕẞÌÒ")
local upper_map = {}
for i, c in ipairs(lower_fr) do upper_map[c] = upper_fr[i] end
local key_pages = {
    { "azertyuiop", "qsdfghjklm", "wxcvbn'.,-" },
    { "1234567890", "!?;:()[]{}", "+-*/%=<>_#" },
    { "éèêëàâäçîï", "ôöùûüÿœæáí", "óúñãõßìò" },
    { "@&$!?;:()", "[]{}<>_#%", "+=*/|~^" .. string.char(34,92) },
}
local function key_rows(k)
    local rows = {}
    local page_keys = key_pages[k.page]
    if k.page == 1 and ui_prefs.keyboard == "qwerty" then
        page_keys = { "qwertyuiop", "asdfghjkl", "zxcvbnm'.," }
    end
    for _, s in ipairs(page_keys) do
        local row = text_chars(s)
        if k.upper then
            for i, c in ipairs(row) do row[i] = upper_map[c] or string.upper(c) end
        end
        if #row > 0 then table.insert(rows, row) end
    end
    table.insert(rows, { "OK" })
    return rows
end
local function keyboard_navigate(dt)
    local k = custom_edit.keyboard
    local rows = key_rows(k)
    -- VISE exposes physical virtual keys separately from gamepad buttons.
    -- Prioritize a typed key for this tick to avoid selecting a virtual key too.
    local limit = if k.field == "name" then 32 else 250
    local function insert(c) if #k.chars < limit then table.insert(k.chars, c) end end
    if vise.input.just_pressed("ESCAPE") then custom_edit.keyboard = nil return end
    if vise.input.just_pressed("BACKSPACE") or vise.input.just_pressed("BACK") then
        if #k.chars > 0 then table.remove(k.chars) end
        return
    end
    local shifted = vise.input.is_down("SHIFT")
    for code=65,90 do
        if vise.input.just_pressed(code) then
            local c = string.char(code)
            insert(if shifted then c else string.lower(c))
            return
        end
    end
    for code=48,57 do
        if vise.input.just_pressed(code) then insert(string.char(code)) return end
    end
    for key, c in pairs({SPACE=" ", MINUS="-", PERIOD=".", COMMA=",", APOSTROPHE="'"}) do
        if vise.input.just_pressed(key) then insert(c) return end
    end
    local function move(dir)
        if dir == "UP" or dir == "DOWN" then
            k.row = (k.row-1+(if dir == "UP" then -1 else 1))%#rows+1
            k.col = math.min(k.col, #rows[k.row])
        else
            k.col = (k.col-1+(if dir == "LEFT" then -1 else 1))%#rows[k.row]+1
        end
    end
    local dir = nil
    for _, d in ipairs({"UP","DOWN","LEFT","RIGHT"}) do
        if vise.input.pad_is_down("DPAD_"..d) or vise.input.is_down(d) then dir = d break end
    end
    if dir ~= k.direction then
        k.direction, k.repeat_elapsed, k.repeat_next = dir, 0, .42
        if dir then move(dir) end
    elseif dir then
        k.repeat_elapsed += dt
        if k.repeat_elapsed >= k.repeat_next then
            move(dir)
            k.repeat_next = k.repeat_elapsed + math.max(.065, .18-k.repeat_elapsed*.035)
        end
    end
    if vise.input.pad_just_pressed("X") then
        if #k.chars > 0 then table.remove(k.chars) end
        k.delete_elapsed, k.delete_next = 0, .42
        return
    elseif vise.input.pad_is_down("X") and k.delete_next then
        k.delete_elapsed += dt
        if k.delete_elapsed >= k.delete_next then
            if #k.chars > 0 then table.remove(k.chars) end
            k.delete_next = k.delete_elapsed + math.max(.055, .15-k.delete_elapsed*.025)
        end
        return
    else
        k.delete_elapsed, k.delete_next = nil, nil
    end
    if vise.input.pad_just_pressed("Y") then insert(" ") return end
    if vise.input.pad_just_pressed("LB") then k.upper = not k.upper return end
    if vise.input.pad_just_pressed("RB") then
        k.page, k.row, k.col = k.page%#key_pages+1, 1, 1
        return
    end
    if vise.input.pad_just_pressed("A") or vise.input.just_pressed("ENTER") then
        local key = rows[k.row][k.col]
        if k.row == #rows then finish_field() else insert(key) end
    end
end
local function gps_coords(entry)
    local p = entry and entry.start_xyz
    if type(p) ~= "table" then return nil end
    for i=1,3 do
        local v = p[i]
        if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge then return nil end
    end
    return p[1]/100, p[2]/100, p[3]/100
end
local function gps_result(ok)
    gps_pending = nil
    action_message = if ok then "Destination GPS définie" else "GPS indisponible"
    action_seconds, action_failed = 3, not ok
end
local function gps_begin(entry)
    if gps_pending then return end
    local x, y, z = gps_coords(entry)
    if not x or not vise.native.available() then gps_result(false) return end
    -- Same unpacked ABI as world_nav and vise_helpers. This native returns void.
    local ok = pcall(native, "HUD::_SET_NEW_WAYPOINT_AT_COORD", "f32,f32,f32,i32->", x, y, z, 0)
    if not ok then gps_result(false) return end
    action_message, action_seconds = nil, 0
    gps_pending = { x = x, y = y, age = 0, next_check = 0.1 }
end
local function gps_update(dt)
    if action_seconds > 0 then
        action_seconds = math.max(0, action_seconds-dt)
        if action_seconds == 0 then action_message = nil end
    end
    if not gps_pending then return end
    gps_pending.age += dt
    if gps_pending.age >= gps_pending.next_check then
        gps_pending.next_check = gps_pending.age + 0.15
        local active_ok, active = pcall(native, "MAP::IS_WAYPOINT_ACTIVE", "->b")
        if active_ok and active == true then
            local ok, x, y = pcall(native, "MAP::_GET_WAYPOINT_COORDS", "->v3")
            if ok and type(x) == "number" and type(y) == "number"
                and (x-gps_pending.x)^2 + (y-gps_pending.y)^2 <= 0.25 then
                gps_result(true)
                return
            end
        end
    end
    if gps_pending.age >= 2 then gps_result(false) end
end
local function trash_icon(x, y, size, color)
    Draw.frame(x+size*.22, y+size*.30, size*.56, size*.60, 2, color)
    Draw.rect(x+size*.13, y+size*.20, size*.74, 3, color)
    Draw.rect(x+size*.38, y+size*.10, size*.24, 3, color)
    Draw.rect(x+size*.39, y+size*.43, 2, size*.32, color)
    Draw.rect(x+size*.57, y+size*.43, 2, size*.32, color)
end
-- Shared selection treatment keeps future actions the same size and style.
local function draw_action_slot(w, y, focused, color, title, kind, filled, compact)
    local x, width, height, ink = 28, w-56, if compact then 48 else 58, if focused then C.dark else color
    Draw.round_rect(x, y, width, height, 14, color)
    if not focused then Draw.round_rect(x+3, y+3, width-6, height-6, 11, C.panel) end
    local iy, sz = if compact then y+6 else y+10, if compact then 34 else 38
    if kind == "favorite" then favorite_star(x+24, iy, sz, ink, filled)
    elseif kind == "delete" then trash_icon(x+24, iy, sz, ink)
    elseif kind == "custom" then
        if detail_atlas then
            Draw.image(detail_atlas, x+24, iy, sz, sz, ink, {160/1024,900/1024,192/1024,932/1024})
        else
            line(x+26, iy+sz*.8, x+26+sz*.7, iy+sz*.1, ink, 4)
            line(x+26, iy+sz*.8, x+26+sz*.25, iy+sz*.8, ink, 3)
        end
    elseif kind == "note" then
        Draw.frame(x+32, y+15, 25, 30, 2, ink)
        line(x+37, y+24, x+51, y+24, ink)
        line(x+37, y+31, x+51, y+31, ink)
    else icon(kind, x+24, y+10, 38, ink) end
    label(title, w/2, y+(if compact then 13 else 16), if compact then 22 else 24, ink, "bold", "center")
end

-- Decorative art is cached once. Missing pictures leave the text and controls usable.
local art_names = {
    "dive_log_background.png", "dive_log_icons.png",
    "depth_01_tropical_sand.png", "depth_02_seagrass.png", "depth_03_coral_reef.png",
    "depth_04_rock_wall.png", "depth_05_blue_depths.png", "depth_06_abyss.png",
}
local gold = { 255, 165, 31, 1 }
local art_slots = {
    time=0, pin=1, depth=2, distance=3, trophy=4, star=5, star_filled=6,
    speed=8, pencil=9, trash=10, note=11, left=12, right=13, check=14, calendar=15,
}
local page_art_tick, page_art_retry = 0,0
local background_retry, background_error_logged = 0,false
local art_frame, depth_seen, depth_retry = 0,{},{}
local function load_page_art()
    if page_art_tried then return end
    page_art_tick += 1
    if page_art_tick < page_art_retry then return end
    -- The background and icon atlas are shared. Depth art is loaded by visible cards.
    for i=1,2 do
        local name = art_names[i]
        if page_art[i] then continue end
        local texture_name = "leonida_9a_" .. tostring(i)
        local p,why = pictures_pool.load(base .. name, texture_name)
        if p then
            page_art[i] = p
        elseif why == "deferred" then
            return
        else
            log("9A picture unavailable: " .. name .. " (" .. tostring(why) .. ")")
            page_art_retry = page_art_tick+120
        end
        return -- decode at most one picture per frame
    end
    page_art_tried = true
end
-- Free the list illustrations while the settings/guide owns the screen.
-- VISE's picture pool can reject new pictures even with valid PNG files.
local function release_list_art()
    for i=2,#art_names do
        if page_art[i] then pictures_pool.retire(page_art[i]); page_art[i] = nil end
    end
    depth_seen, depth_retry = {},{}
    page_art_tried = false
    page_art_retry = 0
end
local function load_background_art()
    if page_art[1] then return end
    if background_retry > 0 then background_retry -= 1 return end
    local name = "leonida_9a_1"
    local p,why = pictures_pool.load(base..art_names[1],name)
    if p then page_art[1],background_error_logged = p,false
    elseif why ~= "deferred" then
        background_retry = 120
        if not background_error_logged then
            background_error_logged = true
            log("9A background unavailable: "..tostring(why))
        end
    end
end
local function art_icon(kind, x, y, size, color)
    local slot = art_slots[kind]
    if page_art[2] and slot then
        local col, row = slot%8, math.floor(slot/8)
        local tint = C.white
        if color ~= C.cyan and color ~= gold and color ~= C.white then
            tint = color
        elseif color == gold then
            row = row + 2
        elseif color == C.white then
            row = row + 4
        end
        Draw.image(page_art[2], x, y, size, size, tint,
            {col/8, row/8, (col+1)/8, (row+1)/8})
    elseif kind == "star_filled" then
        favorite_star(x, y, size, color, true)
    elseif kind == "right" or kind == "left" then
        Draw.shape(if kind == "right" then "chevron_right" else "chevron_left", x, y, size, size, color)
    else
        icon(kind, x, y, size, color)
    end
end
local function depth_art(depth)
    if type(depth) ~= "number" or depth ~= depth or depth < 0 or depth == math.huge then return nil end
    local band = if depth < 5 then 1 elseif depth < 10 then 2 elseif depth < 20 then 3
        elseif depth < 30 then 4 elseif depth < 40 then 5 else 6
    local i = band+2
    depth_seen[i] = art_frame
    if page_art[i] or art_frame < (depth_retry[i] or 0) then return page_art[i] end
    local p,why = pictures_pool.load(base..art_names[i],"leonida_9a_"..tostring(i))
    if p then
        page_art[i], depth_retry[i] = p,nil
    elseif why ~= "deferred" then
        depth_retry[i] = art_frame+120
        log("depth picture unavailable: "..art_names[i].." ("..tostring(why)..")")
    end
    return page_art[i]
end
local function landscape(picture, x, y, w, h)
    local ratio, source = w/h, 16/9
    local u, v = 0, 0
    if ratio < source then u = (1-ratio/source)/2 else v = (1-source/ratio)/2 end
    Draw.image(picture, x, y, w, h, C.white, {u, v, 1-u, 1-v})
end
local function short_name(s, limit)
    local chars = text_chars(s or "--")
    if #chars <= limit then return s or "--" end
    return table.concat(chars, "", 1, limit-1) .. "…"
end
local function record_name(r)
    local generic = string.format("Plongée N° %03d", r.id)
    return if not r.name or r.name == generic then string.format(tr("Plongée N° %03d"),r.id) else r.name
end
local function date_text(s)
    if type(s) ~= "string" then return nil end
    local day,month,year,rest = string.match(s,"^(%d%d)%.(%d%d)%.(%d%d%d%d)(.*)$")
    if not day then return s end
    local lang = language()
    if lang == "en" then return month.."/"..day.."/"..year..rest end
    if lang == "it" or lang == "es" or lang == "pt-BR" then return day.."/"..month.."/"..year..rest end
    return s
end
local function record_metrics(r)
    local depth = if type(r.depth) == "number" then depth_text(r.depth) else "--"
    return string.format("N° %03d  |  %s  |  %s", r.id, depth, duration(r.duration, false))
end
-- Keep dynamic text within a conservative sprite allowance, including long names.
local function page_label(s, x, y, size, width, color, limit)
    limited_label(s, x, y, size, width, color, limit or 312, "left")
end
local function entry_card(r, x, y, w, h, active, panoramic)
    card(x, y, w, h, active)
    local picture = depth_art(r.depth)
    if panoramic then
        local iw, ih = w-16, 276
        if picture then landscape(picture, x+8, y+8, iw, ih)
        else art_icon("depth", x+w/2-35, y+95, 70, C.cyan) end
        line(x+8, y+286, x+w-8, y+286, C.cyan)
        page_label(short_name(record_name(r), 26), x+18, y+301, 29, w-90)
        page_label(record_metrics(r), x+18, y+344, 22, w-65)
        if r.favorite then art_icon("star_filled", x+w-78, y+300, 29, gold) end
        art_icon("right", x+w-38, y+326, 25, C.cyan)
    else
        if picture then landscape(picture, x+10, y+10, 88, h-20)
        else art_icon("depth", x+24, y+23, 50, C.cyan) end
        page_label(short_name(record_name(r), 22), x+110, y+9, 24, w-170)
        page_label(record_metrics(r), x+110, y+42, 20, w-151)
        page_label(date_text(r.date) or tr("Date indisponible"), x+110, y+70, 19, w-151)
        if r.favorite then art_icon("star_filled", x+w-63, y+12, 26, gold) end
        art_icon("right", x+w-33, y+h/2-12, 24, C.cyan)
    end
end
local function list_area(w, y, list, empty_kind, empty_text, hint, panoramic)
    if #list == 0 then
        empty_state(w, y, empty_kind, empty_text, hint)
        return
    end
    local h, gap = (if panoramic then 386 else 105), 10
    local capacity = math.max(1, math.floor((960-y+gap)/(h+gap)))
    local current = math.clamp(selected, 1, #list)
    -- Estimate conservatively before choosing a contiguous visible window.
    local function card_cost(r)
        local text = short_name(record_name(r), if panoramic then 26 else 22) .. record_metrics(r)
        if not panoramic then text ..= (date_text(r.date) or "Date indisponible") end
        local n = 25
        for _, code in ipairs(decode_label(text)) do n += if code >= 128 then 4 else 1 end
        return n
    end
    local ceiling = if loading < 1.5 then 255 else 310
    local first, last = current, current
    local used = Draw.count() + card_cost(list[current])
    while first > 1 and last-first+1 < capacity and used+card_cost(list[first-1]) <= ceiling do
        first -= 1
        used += card_cost(list[first])
    end
    while last < #list and last-first+1 < capacity and used+card_cost(list[last+1]) <= ceiling do
        last += 1
        used += card_cost(list[last])
    end
    for i=first,last do
        entry_card(list[i], 28, y+(i-first)*(h+gap), w-56, h, i==current, panoramic)
    end
end
local function draw_carnet(w)
    label("CARNET", 28, 130, 35, C.white, "condensed")
    card(28, 182, w-56, 240, false)
    fit_label(stat_value("count"), w*.33, 198, 65, w*.32, C.cyan, "heavy", "center")
    label("PLONGÉES", w*.51, 222, 28, C.white, "condensed")
    line(48, 280, w-48, 280, C.cyan)
    art_icon("time", 48, 303, 43, C.cyan)
    label("TEMPS CUMULÉ", 99, 300, 19, C.muted, "bold")
    fit_label(stat_value("total_time"), 99, 334, 32, w/2-115, C.white, "heavy")
    line(w/2, 301, w/2, 391, C.line)
    art_icon("pin", w/2+14, 303, 43, C.cyan)
    label("DISTANCE CUMULÉE", w/2+63, 300, 18, C.muted, "bold")
    fit_label(stat_value("total_distance"), w/2+63, 334, 32, w/2-120, C.white, "heavy")
    label("Carnet de plongée", 28, 446, 30, C.white, "condensed")
    list_area(w, 490, entries[1], "book", "Aucune fiche disponible",
        "Vos prochaines plongées de 3 minutes ou plus apparaîtront ici.", false)
end
local function draw_favorites(w)
    art_icon("star_filled", 29, 132, 42, gold)
    label("Favoris", 80, 132, 37, C.white, "condensed")
    local n = #entries[2]
    local caption = if n == 0 then "Aucun favori" elseif n == 1 then "1 plongée favorite"
        else string.format(tr("%d plongées favorites"),n)
    label(caption, 30, 190, 24, C.muted)
    line(28, 235, w-28, 235, C.cyan)
    list_area(w, 260, entries[2], "star", "Aucun site favori", "Les sites favoris apparaîtront ici", true)
end
local function record_row(w, y, kind, title, key)
    art_icon(kind, 39, y+12, 54, C.cyan)
    line(103, y+10, 103, y+77, C.cyan)
    label(title, 119, y+6, 23, C.muted, "bold")
    fit_label(stat_value(key), 119, y+34, 40, w-150, C.white, "heavy")
    line(28, y+88, w-28, y+88, C.line)
end
local function draw_records(w)
    art_icon("trophy", 28, 128, 44, gold)
    label("Records", 82, 128, 37, C.white, "condensed")
    line(28, 184, w-28, 184, C.cyan)
    record_row(w, 201, "depth", "Profondeur maximale", "depth")
    record_row(w, 294, "time", "Plus longue immersion", "longest")
    record_row(w, 387, "distance", "Distance maximale en plongée", "max_distance")
    label("TOTAL", 28, 501, 30, C.white, "condensed", "left", 2)
    line(28, 540, w-28, 540, C.cyan)
    local titles = { "Plongées", "Temps sous l'eau", "Distance sous l'eau" }
    local keys = { "count", "total_time", "total_distance" }
    for i=1,3 do
        local y=552+(i-1)*70
        label(titles[i], 30, y+12, 25, C.muted)
        fit_label(stat_value(keys[i]), w-32, y+8, 31, w*.42, C.white, "heavy", "right")
        line(28, y+59, w-28, y+59, C.line)
    end
end

local function detail_stat(x, y, width, title, value, color)
    card(x, y, width, 145, false)
    fit_label(title, x+width/2, y+15, 20, width-20, C.muted, "bold", "center")
    fit_label(value, x+width/2, y+57, 43, width-22, color or C.white, "heavy", "center")
end
local function draw_delete_confirmation(w)
    Draw.round_rect(38, 380, w-76, 270, 18, C.line)
    Draw.round_rect(40, 382, w-80, 266, 16, C.dark)
    label("Supprimer cette plongée ?", w/2, 416, 28, C.white, "bold", "center")
    label("Cette action est irréversible.", w/2, 463, 22, C.muted, "plain", "center")
    local half = (w-112)/2
    Draw.round_rect(48, 550, half, 62, 12, delete_choice == 1 and C.cyan or C.line)
    Draw.round_rect(56+half, 550, half, 62, 12, delete_choice == 2 and C.coral or C.line)
    label("ANNULER", 48+half/2, 568, 22, C.white, "bold", "center")
    label("SUPPRIMER", 56+half+half/2, 568, 22, C.white, "bold", "center")
end
local function editor_button(w, y, title, focused, color)
    Draw.round_rect(28, y, w-56, 52, 12, color)
    if not focused then Draw.round_rect(31, y+3, w-62, 46, 9, C.panel) end
    label(title, w/2, y+14, 23, focused and C.dark or color, "bold", "center")
end
local function draw_custom_keyboard(w, e)
    local k, rows = e.keyboard, key_rows(e.keyboard)
    label(if k.field == "name" then "NOM DE LA PLONGÉE" else "NOTE PERSONNELLE",
        28, 135, 28, C.white, "bold")
    local page_title = if k.page == 1 then (if k.upper then "Lettres majuscules" else "Lettres minuscules")
        elseif k.page == 2 then "Chiffres et symboles"
        elseif k.page == 3 then "Caractères accentués" else "Symboles"
    fit_label(page_title, 28, 180, 20, w-170, C.cyan, "plain")
    local limit = if k.field == "name" then 32 else 250
    label(tostring(#k.chars).." / "..tostring(limit), w-28, 180, 20, C.muted, "plain", "right")
    Draw.round_rect(28, 225, w-56, 153, 12, C.line)
    Draw.round_rect(31, 228, w-62, 147, 9, C.panel)
    local unit, gap = (w-56-9*5)/10, 5
    for row, keys in ipairs(rows) do
        local y = 402+(row-1)*79
        for col, key in ipairs(keys) do
            local is_ok = row == #rows
            local kw = if is_ok then (w-56)/2 else unit
            local x = if is_ok then (w-kw)/2 else 28+(col-1)*(unit+gap)
            local focused = row == k.row and col == k.col
            Draw.rect(x, y, kw, 68, focused and C.cyan or C.line)
            if not focused then Draw.rect(x+2, y+2, kw-4, 64, C.panel) end
            label(key, x+kw/2, y+19, 27, focused and C.dark or C.white, "bold", "center")
        end
    end
    local half = (w-56)/2
    button_hint("X", "Effacer", 28, 760, half, C.white)
    button_hint("Y", "Espace", 28+half, 760, half, C.white)
    button_hint("LB", "Majuscules", 28, 810, half, C.cyan)
    button_hint("RB", "Changer de clavier", 28+half, 810, half, C.cyan)
    button_hint("A", "Sélectionner", 28, 860, half, C.muted)
    button_hint("B", "Annuler", 28+half, 860, half, C.muted)
    label("Clavier PC disponible", w/2, 915, 21, C.muted, "plain", "center")
    local tail = table.concat(k.chars, "", math.max(1, #k.chars-43), #k.chars)
    local lines = wrap_note(tail)
    for i=math.max(1,#lines-1),#lines do
        limited_label(lines[i], 44, 245+(i-math.max(1,#lines-1))*43, 25, w-88, C.white, 325)
    end
end
local function draw_custom(w)
    local e = custom_edit
    if e.keyboard then draw_custom_keyboard(w, e) return end
    if e.discard then
        label("Abandonner les modifications ?", w/2, 350, 26, C.white, "bold", "center")
        editor_button(w, 470, "CONTINUER", e.choice == 1, C.cyan)
        editor_button(w, 538, "ABANDONNER", e.choice == 2, C.bad)
        label("B Retour", w/2, 1010, 22, C.muted, "plain", "center")
        return
    end
    label("PERSONNALISATION", 28, 130, 34, C.white, "condensed")
    fit_label(string.format(tr("PLONGÉE N° %03d"), e.id), 28, 181, 25, w-56, C.cyan, "bold", "left", true)
    editor_button(w, 245, "NOM DE LA PLONGÉE", e.focus == 1, C.cyan)
    Draw.round_rect(28, 303, w-56, 101, 12, C.panel)
    editor_button(w, 421, "NOTE PERSONNELLE", e.focus == 2, C.coral)
    Draw.round_rect(28, 479, w-56, 161, 12, C.panel)
    editor_button(w, 718, "ENREGISTRER", e.focus == 3, C.good)
    editor_button(w, 786, "ANNULER", e.focus == 4, C.muted)
    if e.error then label(e.error, w/2, 880, 22, C.bad, "plain", "center") end
    button_hint("A", "Modifier", 28, 1010, (w-56)/2, C.muted)
    button_hint("B", "Retour", w/2, 1010, (w-56)/2, C.muted)
    label(tostring(#text_chars(e.name)).." / 32", w-44, 368, 18, C.muted, "plain", "right")
    label(tostring(#text_chars(e.note)).." / 250", w-44, 610, 18, C.muted, "plain", "right")
    if #e.lines > 2 then
        label("LB / RB", 44, 611, 18, C.cyan)
    end
    limited_label(if e.name == "" then tr("Nom générique") else e.name, 44, 320, 25, w-88, C.white, 225)
    for i=e.scroll,math.min(#e.lines,e.scroll+1) do
        limited_label(if e.lines[i] == "" then tr("Aucune note") else e.lines[i],
            44, 493+(i-e.scroll)*44, 23, w-88, C.white, 300)
    end
end
-- Compact, paged layout used while lettering resources are unavailable.
-- Keep actions visible and split long values into pages without losing characters.
local function detail_needs_fallback()
    return not detail_atlas or (language() ~= "fr" and (not ui_atlas or ui_atlas_lang ~= language()))
end
local function fallback_cost(s)
    local n = 0
    for _,code in ipairs(decode_label(s)) do
        if code ~= 32 then
            n += if code < 128 then 1 elseif special_atlas and special_glyphs.glyphs[code] then 1 else 5
        end
    end
    return n
end
local function detail_fallback_sections(r)
    local sections = {}
    local function add(title, value)
        local part, cost = "", 0
        for _,ch in ipairs(text_chars(tostring(value or "--"))) do
            local n = fallback_cost(ch)
            if cost+n > 40 and part ~= "" then
                table.insert(sections,{title,part})
                part,cost = "",0
            end
            part ..= ch
            cost += n
        end
        table.insert(sections,{title,part})
    end
    add("FICHE DE PLONGÉE",record_name(r))
    local character = if r.character == 0x072B3FF4 then "Jason"
        elseif r.character == 0xD058819F then "Lucia" else "--"
    add("Date",(date_text(r.date) or "--").."  |  "..character)
    add("PROFONDEUR MAX.",if r.depth then depth_text(r.depth) else "--")
    add("DURÉE",duration(r.duration,false))
    add("DISTANCE PARCOURUE",distance(r.distance))
    add("VITESSE MOYENNE",if r.speed then speed_text(r.speed) else "--")
    if type(r.required) == "number" and r.required > 0.01 then
        add("Temps demandé",duration(r.required,false))
        add("Temps effectué",duration(r.credited,false))
        add("Paliers validés",if type(r.done)=="number" and type(r.stops)=="number"
            then tostring(r.done).."/"..tostring(r.stops) else "--")
    else
        add("DÉCOMPRESSION",if type(r.required)=="number" then tr("Aucun palier requis") else tr("Données indisponibles"))
    end
    if action_message then add("ACTIONS",tr(action_message)) end
    return sections
end
local function draw_detail_fallback(w, r)
    if confirm_delete then draw_delete_confirmation(w) return end
    local sections = detail_fallback_sections(r)
    detail_fallback_page = math.clamp(detail_fallback_page,1,#sections)
    local section = sections[detail_fallback_page]
    local function fit_raw(s,x,y,size,width,color,face,align)
        fit_label(s,x,y,size,width,color,face,align,true)
    end
    -- One rectangle per surface keeps the character-rendering budget available.
    Draw.rect(28,140,w-56,510,C.panel)
    Draw.rect(28,770,w-56,90,C.cyan)
    Draw.rect(31,773,w-62,84,C.dark)
    fit_label("FICHE DE PLONGÉE",w/2,155,28,w-80,C.cyan,"bold","center")
    fit_label(section[1],w/2,270,24,w-90,C.muted,"bold","center")
    fit_raw(section[2],w/2,335,36,w-100,C.white,"bold","center")
    Draw.shape("chevron_left",w/2-85,675,32,32,C.cyan)
    fit_raw(tostring(detail_fallback_page).." / "..tostring(#sections),w/2,676,24,90,C.white,"bold","center")
    Draw.shape("chevron_right",w/2+53,675,32,32,C.cyan)
    local action = detail_actions[detail_index]
    local title = if action.id=="favorite" and r.favorite then "RETIRER DES FAVORIS" else action.label
    Draw.shape("arrow",45,799,30,30,C.cyan,-90)
    Draw.shape("arrow",w-75,799,30,30,C.cyan,90)
    fit_label(title,w/2,798,26,w-170,C.white,"bold","center")
    -- Notifications also remain reachable as a page if there is insufficient room.
    if action_message then
        local msg = tr(action_message)
        if Draw.count()+fallback_cost(msg)+35 <= 310 then
            fit_raw(msg,w/2,900,22,w-80,action_failed and C.bad or C.good,"plain","center")
        end
    end
    button_hint("A","Sélectionner",28,1025,(w-56)/2,C.muted)
    button_hint("B","Retour",w/2,1025,(w-56)/2,C.muted)
end
local function draw_detail(w)
    local r = detail_entry
    -- The modal owns the frame budget; never draw the obscured detail beneath it.
    if confirm_delete then draw_delete_confirmation(w) return end
    if detail_needs_fallback() then draw_detail_fallback(w,r) return end
    -- Render actions and feedback first so they retain their sprite budget.
    local gps_enabled = gps_coords(r) ~= nil
    draw_action_slot(w, 770, detail_index == 1, C.cyan, "DÉFINIR LE GPS", "pin", false, true)
    draw_action_slot(w, 824, detail_index == 2, C.coral,
        if r.favorite then "RETIRER DES FAVORIS" else "AJOUTER AUX FAVORIS", "favorite", r.favorite == true, true)
    draw_action_slot(w, 878, detail_index == 3, {116, 194, 255, 1}, "PERSONNALISER", "custom", false, true)
    draw_action_slot(w, 932, detail_index == 4, C.bad, "SUPPRIMER LA PLONGÉE", "delete", false, true)
    if action_message then
        label(action_message, w/2, 996, 20, action_failed and C.bad or C.good, "plain", "center")
    elseif not gps_enabled then
        label("GPS indisponible", w/2, 996, 20, C.bad, "plain", "center")
    end
    if delete_error then fit_label(delete_error, w/2, 1020, 20, w-72, C.bad, "plain", "center") end
    button_hint("B", "Retour", w/2-75, 1050, 150, C.muted)
    local character = if r.character == 0x072B3FF4 then "Jason"
        elseif r.character == 0xD058819F then "Lucia" else "--"
    label("FICHE DE PLONGÉE", 28, 130, 30, C.white, "condensed")
    if type(r.notes) == "string" and r.notes ~= "" then
        Draw.frame(w-58, 131, 24, 28, 2, C.coral)
        line(w-53, 140, w-39, 140, C.coral)
        line(w-53, 148, w-39, 148, C.coral)
    end
    local width = (w-68)/2
    detail_stat(28, 250, width, "PROFONDEUR MAX.", r.depth and depth_text(r.depth) or "--", C.cyan)
    detail_stat(40+width, 250, width, "DURÉE", duration(r.duration, false))
    detail_stat(28, 405, width, "DISTANCE PARCOURUE", distance(r.distance), C.coral)
    detail_stat(40+width, 405, width, "VITESSE MOYENNE", r.speed and speed_text(r.speed) or "--", C.cyan)
    card(28, 568, w-56, 166, false)
    label("DÉCOMPRESSION", 46, 580, 24, C.white, "condensed")
    if type(r.required) == "number" and r.required <= 0.01 then
        label("Aucun palier requis", w/2, 647, 26, C.muted, "bold", "center")
    elseif type(r.required) == "number" then
        local complete = type(r.credited) == "number" and r.credited + 0.01 >= r.required
        local status_color = if complete then C.good else C.warning
        local third = (w-80)/3
        local values = { duration(r.required, false), duration(r.credited, false),
            if type(r.done) == "number" and type(r.stops) == "number" then tostring(r.done).."/"..tostring(r.stops) else "--" }
        local titles = { "Temps demandé", "Temps effectué", "Paliers validés" }
        for i=1,3 do
            local x = 40+(i-1)*third
            fit_label(titles[i], x+third/2, 623, 19, third-8, C.muted, "bold", "center")
            fit_label(values[i], x+third/2, 654, 30, third-8, status_color, "heavy", "center")
            if i < 3 then line(x+third, 623, x+third, 704, C.line) end
        end
    else
        label("Données indisponibles", w/2, 647, 24, C.muted, "plain", "center")
    end
    label("ACTIONS", 28, 745, 22, C.muted, "bold")
    local generic = string.format("Plongée N° %03d", r.id)
    if r.name and r.name ~= generic and not confirm_delete then
        fit_label(string.format("N° %03d", r.id).."  |  "..(date_text(r.date) or "--").."  |  "..character,
            28, 211, 21, w-56, C.muted, "plain")
        limited_label(r.name, 28, 177, 27, w-56, C.cyan, 300)
    else
        label(string.format(tr("PLONGÉE N° %03d"), r.id), 28, 177, 27, C.cyan, "bold")
        fit_label((date_text(r.date) or "--") .. "  |  " .. character, 28, 211, 21, w-56, C.muted, "plain")
    end
    if confirm_delete then
        draw_delete_confirmation(w)
    end
end
settings = require("realistic_diving_leonida_settings_ui").new({
    Draw=Draw, C=C, label=label, fit=fit_label, header=header, footer=footer,
    command=command_for,
    measure=function(s,size,face) return Draw.measure(s,size,face) end,
    background=function(w,h)
        load_background_art()
        if page_art[1] then Draw.image(page_art[1], 0, 0, w, h or Draw.height(), C.white) end
    end,
})
function Log.set_preferences(p)
    if type(p) == "table" then
        if ui_prefs.units ~= p.units or ui_prefs.language ~= p.language then last_stats = nil end
        ui_prefs = p
    end
    settings.set_preferences(p)
end
function Log.set_reset_allowed(v) settings.set_reset_allowed(v) end
function Log.set_guide_constants(v) settings.set_guide_constants(v) end
function Log.take_preferences_request() return settings.take_request() end
function Log.preferences_result(ok, p)
    if settings.result(ok, p) then
        page, selected, chosen_entry, page_fade = 1, selected_by_page[1] or 1, nil, 0
    end
end
local function home(w)
    if settings.is_open() or settings.is_general() or settings.is_guide() then
        release_list_art()
        settings.draw(w)
        return
    end
    if not custom_edit and not detail_entry then
        load_page_art()
        if page_art[1] then Draw.image(page_art[1], 0, 0, w, H, C.white) end
    end
    header(w)
    if not detail_entry and not custom_edit then footer(w) end
    if custom_edit then draw_custom(w)
    elseif detail_entry then draw_detail(w)
    elseif page==1 then draw_carnet(w)
    elseif page==2 then draw_favorites(w)
    elseif page==3 then draw_records(w)
    elseif page==4 and settings.is_general() then settings.draw(w) end
end
local function loading_screen(w, h, alpha)
    Draw.set_alpha(alpha)
    Draw.rect(0, 0, w, h, C.bg)
    if bg_picture then
        -- Centre crop of the portrait image, preserving its aspect ratio.
        local visible_h = math.min(1, (h/w)/(1774/887))
        local inset = (1-visible_h)/2
        Draw.image(bg_picture, 0, 0, w, h, C.white, {0,inset,1,1-inset})
    end
    Draw.image(logo, w/2-119, h*.25, 238, 238, C.white)
    label("LEONIDA", w/2, h*.49, 64, C.white, "heavy", "center", 2)
    label("DIVE LOG", w/2, h*.57, 32, C.cyan, "bold", "center", 6)
    local bx, by, bw = w*.16, h*.84, w*.68
    Draw.round_rect(bx, by, bw, 13, 6, C.line)
    local progress = math.clamp(loading/1.5, 0, 1)
    if progress > 0 then Draw.round_rect(bx+2, by+2, (bw-4)*progress, 9, 4, C.cyan) end
end
local function render(dt)
    local default = native("HUD::GET_DEFAULT_SCRIPT_RENDERTARGET_RENDER_ID", "->i32")
    if type(default) ~= "number" or default < 0 then error("default render ID unavailable") end
    local sw, sh, old_alpha = Draw.state.screen_w, Draw.state.screen_h, Draw.state.alpha
    local old_limit = Draw.GAME.max_per_frame
    -- The shared drawing kit is used synchronously here; restore its limit on all exits.
    Draw.GAME.max_per_frame = math.min(old_limit, 320)
    local frame_started = false
    local ok, err = xpcall(function()
        Draw.set_screen(W, H)
        Draw.begin_frame(dt)
        frame_started = true
        if Draw.backend() ~= "game" then error("game drawing backend unavailable") end
        load_art()
        local faults = Draw.state.faults
        native("HUD::SET_TEXT_RENDER_ID", "i32->", rt.id)
        local w, h = Draw.width(), Draw.height()
        Draw.set_alpha(1)
        Draw.rect(0, 0, w, h, C.bg)
        if loading >= 1.2 then
            Draw.set_alpha(math.clamp(page_fade, 0, 1))
            home(w)
            Draw.set_alpha(1)
        end
        if loading < 1.5 then
            loading_screen(w, h, if loading < 1.2 then 1 else math.clamp((1.5-loading)/.3, 0, 1))
        end
        local budget_key = if loading < 1.5 then "loading" else tostring(page)
        if Draw.state.dropped > 0 and not budget_warned[budget_key] then
            budget_warned[budget_key] = true
            log("sprite budget exceeded on screen " .. budget_key .. " dropped=" .. tostring(Draw.state.dropped))
        end
        if Draw.state.faults ~= faults or Draw.backend() ~= "game" then
            error("game sprite drawing failed")
        end
    end, trace_error)
    Draw.GAME.max_per_frame = old_limit
    local restored = pcall(native, "HUD::SET_TEXT_RENDER_ID", "i32->", default)
    Draw.set_alpha(old_alpha or 1)
    Draw.set_screen(sw, sh)
    if frame_started then pcall(Draw.end_frame) end
    if not restored then error("default render ID restoration failed") end
    if not ok then error(err) end
    return not Draw.state.skipped
end
local accept_latched = false
local function navigate(dt)
    gps_update(dt)
    loading = math.min(1.5, loading+dt)
    page_fade = math.min(1, page_fade+dt/.18)
    if loading < 1.5 then return end
    local function pressed(pad, key)
        local edge = vise.input.pad_just_pressed(pad) or vise.input.just_pressed(key)
        if pad == "A" and edge then
            if accept_latched then return false end
            accept_latched = true
        end
        return edge
    end
    settings.start_setup()
    if settings.is_guide() then settings.navigate_guide(pressed) return end
    if settings.is_open() then settings.navigate(pressed) return end
    if settings.is_general() and settings.navigate_general(pressed,dt) then return end
    if not custom_edit and not detail_entry and vise.input.pad_just_pressed("R3") then
        if page ~= 4 then
            selected_by_page[page] = selected
            page, selected, chosen_entry, page_fade = 4,1,nil,0
            settings.open_settings()
        end
        return
    end
    if custom_edit then
        local e = custom_edit
        if e.keyboard then keyboard_navigate(dt) return end
        if e.discard then
            if pressed("DPAD_UP", "UP") or pressed("DPAD_LEFT", "LEFT") then e.choice = 1
            elseif pressed("DPAD_DOWN", "DOWN") or pressed("DPAD_RIGHT", "RIGHT") then e.choice = 2 end
            if pressed("A", "ENTER") then
                if e.choice == 2 then custom_edit = nil else e.discard = false end
            end
            return
        end
        if pressed("DPAD_UP", "UP") then e.focus = math.max(1, e.focus-1)
        elseif pressed("DPAD_DOWN", "DOWN") then e.focus = math.min(4, e.focus+1) end
        if e.focus == 2 then
            if vise.input.pad_just_pressed("LB") then e.scroll = math.max(1, e.scroll-1)
            elseif vise.input.pad_just_pressed("RB") then e.scroll = math.min(math.max(1,#e.lines-1), e.scroll+1) end
        end
        if pressed("A", "ENTER") then
            if e.focus == 1 then open_field("name")
            elseif e.focus == 2 then open_field("note")
            elseif e.focus == 3 then custom_request = { id = e.id, name = e.name, note = e.note }
            elseif e.focus == 4 then cancel_custom() end
        end
        return
    end
    if detail_entry then
        if confirm_delete then
            if pressed("DPAD_LEFT", "LEFT") then delete_choice = 1
            elseif pressed("DPAD_RIGHT", "RIGHT") then delete_choice = 2 end
            if pressed("A", "ENTER") then
                if delete_choice == 2 then delete_request = detail_entry.id end
                confirm_delete = false
            end
        else
            local last = #detail_actions
            if detail_needs_fallback() then
                local pages = #detail_fallback_sections(detail_entry)
                if pressed("DPAD_LEFT","LEFT") then detail_fallback_page = (detail_fallback_page-2)%pages+1
                elseif pressed("DPAD_RIGHT","RIGHT") then detail_fallback_page = detail_fallback_page%pages+1 end
            end
            if pressed("DPAD_UP", "UP") then detail_index = math.max(1, detail_index-1)
            elseif pressed("DPAD_DOWN", "DOWN") then detail_index = math.min(last, detail_index+1) end
            if pressed("A", "ENTER") and detail_actions[detail_index] then
                if detail_actions[detail_index].id == "gps" then
                    gps_begin(detail_entry)
                elseif detail_actions[detail_index].id == "favorite" then
                    favorite_request = { id = detail_entry.id, favorite = not detail_entry.favorite }
                elseif detail_actions[detail_index].id == "custom" then
                    open_custom(detail_entry)
                elseif detail_actions[detail_index].id == "delete" then
                    confirm_delete, delete_choice, delete_error = true, 1, nil
                end
            end
        end
        return
    end
    local delta = 0
    if pressed("DPAD_LEFT", "LEFT") then delta = -1
    elseif pressed("DPAD_RIGHT", "RIGHT") then delta = 1 end
    if delta ~= 0 then
        selected_by_page[page] = selected
        if page == 4 then settings.close_general() end
        page = (page-1+delta)%4+1
        selected, page_fade, chosen_entry = selected_by_page[page] or 1, 0, nil
        if page == 4 then settings.open_settings() end
    end
    if page <= 2 and #entries[page] > 0 then
        if pressed("DPAD_UP", "UP") then selected = math.max(1, selected-1)
        elseif pressed("DPAD_DOWN", "DOWN") then selected = math.min(#entries[page], selected+1) end
        selected_by_page[page] = selected
        if pressed("A", "ENTER") then
            chosen_entry, detail_entry = entries[page][selected], entries[page][selected]
            detail_fallback_page = 1
            detail_index, confirm_delete, delete_error = 1, false, nil
            gps_pending, action_message, action_seconds, action_failed = nil, nil, 0, false
        end
    end
end
local function update_target(dt)
    local ped, e = handset()
    if not ped then stop("player unavailable or dead") return end
    if rt and rt.ped ~= ped then stop("character changed") return end
    if not e then
        if rt or opened > 1.5 then stop("handset unavailable") end
        return
    end
    if rt and rt.entity ~= e then stop("handset changed") return end
    if not rt then
        local original = screen(e)
        if type(original) ~= "number" or original <= 0 then
            if opened > 1.5 then stop("native screen unavailable") end
            return
        end
        local id = native("GRAPHICS::_ALLOCATE_RENDER_TARGET", "i32,i32,i32,b->i32", W, H, FORMAT, false)
        if type(id) ~= "number" or id ~= id or id <= 0 or id % 1 ~= 0 then error("render target allocation failed: " .. tostring(id)) end
        if id == original then error("allocation returned original display ID; refusing to reuse it") end
        rt = { id = id, ped = ped, entity = e, original = original, draws = 0, attached = false }
        log("target allocated id=" .. tostring(id) .. " original=" .. tostring(original))
    end
    if not render(dt) then return end
    rt.draws += 1
    if rt.draws == 1 then log("first frame submitted to target") end
    if rt.draws >= 3 and not rt.attached then
        if screen(e) ~= rt.original then error("native screen changed before attachment") end
        rt.attached = true -- A failed call may still have changed the display.
        rt.attach_draw = rt.draws
        local result = set_screen(e, rt.id)
        log("target attachment requested id=" .. tostring(rt.id) .. " result=" .. tostring(result))
    elseif rt.attached then
        local age = rt.draws - rt.attach_draw
        if age == 1 or age == 5 or age == 30 or (age > 30 and age % 60 == 0) then
            local current = screen(e)
            if current == rt.id then
                if not rt.confirmed then log("target attachment confirmed") end
                rt.confirmed, rt.mismatches = true, 0
            elseif rt.confirmed then
                rt.mismatches = (rt.mismatches or 0) + 1
                if rt.mismatches >= 3 then error("target detached by game") end
            elseif age == 30 then
                log("attachment unconfirmed; display read may be stale, keeping physical rendering")
            end
        end
    end

end
function Log.update(dt)
    dt = math.max(0, dt)
    pictures_pool.tick()
    special_queued = false
    if special_wait > 0 then special_wait -= 1 end
    if not visible and special_atlas then
        pictures_pool.retire(special_atlas)
        special_atlas = nil
    end
    local lang = language()
    local wanted = if visible and atlas_coords[lang] then lang else nil
    if wanted ~= atlas_target then atlas_target,atlas_retry = wanted,0 end
    if ui_atlas_lang and ui_atlas_lang ~= wanted then
        pictures_pool.retire(ui_atlas)
        ui_atlas,ui_atlas_lang,atlas_wait = nil,nil,12
    end
    if atlas_wait > 0 then atlas_wait -= 1
    elseif wanted and not ui_atlas and atlas_retry <= 0 then
        local p,why = pictures_pool.load(base.."ui_text_"..wanted..".png",
            "ldl_text_"..string.gsub(wanted,"[^%w]",""))
        if p then ui_atlas,ui_atlas_lang = p,wanted
        elseif why ~= "deferred" then
            atlas_retry = 120
            log("UI lettering unavailable: "..wanted.." "..tostring(why))
        end
    end
    if atlas_retry > 0 then atlas_retry -= 1 end
    art_frame += 1
    -- Keep only illustrations used by cards in the current or previous frame.
    for i=3,#art_names do
        if page_art[i] and (not depth_seen[i] or depth_seen[i] < art_frame-1) then
            pictures_pool.retire(page_art[i])
            page_art[i],depth_seen[i] = nil,nil
        end
    end
    if not vise.input.pad_is_down("A") and not vise.input.is_down("ENTER") then
        accept_latched = false
    end
    if rt and rt.releasing then
        local ok, err = pcall(release_step, dt, false)
        if not ok and rt and not rt.release_error_logged then
            rt.release_error_logged = true
            log("release error: " .. tostring(err))
        end
    end
    local p = phone()
    if not p then
        stop("phone bridge unavailable")
        return
    end
    local gen = vise.gameui.generation()
    if generation ~= nil and generation ~= gen then
        stop("bridge changed")
        unregister()
        retry = 0
    end
    generation = gen
    retry = math.max(0, retry - dt)
    if not app_id and retry <= 0 then
        retry = 5
        if not icon_key then
            local key = vise.gameui.picture_load(base .. "icon_phone_256.png")
            if type(key) == "string" then icon_key = key end
        end
        if icon_key then
            local id, why = p.app_add("leonida_dive_log", "Dive Log", icon_key)
            if type(id) == "number" then
                app_id = id
                log("tile registered")
            elseif why then
                log("tile pending: " .. tostring(why))
            end
        end
    end
    if app_id then
        local launch = p.app_poll(app_id)
        if type(launch) == "number" and launch > 0 and not visible and not rt and guard <= 0 and not back_latched then
            visible, opened = true, 0
            page, selected, loading, page_fade, chosen_entry = 1, 1, 0, 1, nil
            detail_entry, detail_index, confirm_delete, delete_error = nil, 1, false, nil
            log("opened")
        end
    end
    if visible or guard > 0 or back_latched then
        local ok, err = pcall(block)
        if not ok then
            guard = 0
            back_latched = false
            stop("control blocking failed")
            log("control error: " .. tostring(err))
            return
        end
    end
    if guard > 0 then guard = math.max(0, guard - dt) end
    if back_latched and not vise.input.pad_is_down("B") and not vise.input.is_down("BACKSPACE") then
        back_latched = false
        log("back released")
    end
    if not visible then return end
    if not p.is_open() then stop("phone closed") return end
    if not back_latched and (vise.input.pad_just_pressed("B") or
        (not (custom_edit and custom_edit.keyboard) and vise.input.just_pressed("BACKSPACE"))) then
        back_latched = true
        if settings.is_guide() then settings.guide_back() return end
        if settings.is_general() and settings.general_back() then return end
        if settings.is_open() then
            if settings.back() then return end
            guard = 0.3
            stop("setup closed")
            return
        end
        if custom_edit then
            if custom_edit.keyboard then custom_edit.keyboard = nil
            elseif custom_edit.discard then custom_edit.discard = false
            else cancel_custom() end
            return
        end
        if confirm_delete then confirm_delete = false return end
        if detail_entry then
            detail_entry, detail_index, delete_error, chosen_entry = nil, 1, nil, nil
            gps_pending, action_message, action_seconds, action_failed = nil, nil, 0, false
            return
        end
        log("back pressed; blocking until release")
        guard = 0.3 -- Keep the closing press away from the native grid.
        stop("back")
        return
    end
    if rt and rt.attached then navigate(dt) end
    opened += dt
    local ok, err = xpcall(function() update_target(dt) end, trace_error)
    if not ok then
        log("render error: " .. tostring(err))
        stop("render error")
    end
end
-- No screen-space drawing. Rendering is performed only in the game target on tick.
function Log.draw() end
return Log
