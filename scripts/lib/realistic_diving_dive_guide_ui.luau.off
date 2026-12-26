-- Realistic Diving 1.0.0 | ThatDamn | 2026
local strings = require("realistic_diving_dive_guide_strings")
local G = {}
local layouts = {}

local function characters(s)
    local out, i = {}, 1
    while i <= #s do
        local b = string.byte(s,i)
        local n = if b >= 240 then 4 elseif b >= 224 then 3 elseif b >= 192 then 2 else 1
        table.insert(out,string.sub(s,i,i+n-1))
        i += n
    end
    return out
end

local function cost(s)
    local n = 0
    for _, ch in ipairs(characters(s)) do n += if #ch > 1 then 4 else 1 end
    return n
end

local function wrap(s, width, measure)
    local lines, line = {}, ""
    for word in string.gmatch(s, "%S+") do
        local candidate = if line == "" then word else line.." "..word
        if measure(candidate) <= width then
            line = candidate
        else
            if line ~= "" then table.insert(lines,line) end
            line = ""
            for _, ch in ipairs(characters(word)) do
                if line ~= "" and measure(line..ch) > width then
                    table.insert(lines,line)
                    line = ""
                end
                line ..= ch
            end
        end
    end
    if line ~= "" then table.insert(lines,line) end
    return lines
end

function G.content(language, chapter, constants)
    local t = strings.get(language)
    local source = t.chapters[chapter] or t.chapters[1]
    local decimal = if language == "en" then "." else ","
    local hold = string.gsub(string.format("%.2f", constants.hold), "%.", decimal)
    local minute_names = {fr="minutes",en="minutes",de="Minuten",it="minuti",es="minutos",["pt-BR"]="minutos"}
    local duration = if constants.min % 60 == 0 then tostring(constants.min/60).." "..(minute_names[language] or "minutes")
        else tostring(constants.min).." s"
    -- Convert only the displayed guide values. Gameplay remains in metres.
    local imperial = constants.units == "imperial"
    local separator = if language == "en" then "." else ","
    local step = if imperial then (string.gsub("16.4 ft", "%.", separator)) else "5 m"
    local start = if imperial then (string.gsub("32.8 ft", "%.", separator)) else "10 m"
    local zone = if imperial then (string.gsub("6.6 ft", "%.", separator)) else "2 m"
    local function expand(s)
        return (s:gsub("{hold}",hold):gsub("{min}",tostring(constants.min))
            :gsub("{duration}",duration)
            :gsub("{step}",step):gsub("{start}",start):gsub("{zone}",zone)
            :gsub("{surface}",tostring(constants.surface)))
    end
    return t.labels, {source[1],source[2],expand(source[3]),source[4],expand(source[5])}
end

-- The paragraph cache contains only the lettering, never the interface.
-- Compare the expanded text before using it so changed constants stay accurate.
function G.draw(ctx, chapter, scroll, language, controller, constants, picture, text_picture, meta)
    local labels, content = G.content(language,chapter,constants)
    local C,D = ctx.C,ctx.Draw
    for i=1,5 do
        D.round_rect(46+(i-1)*121,145,109,6,3,if i<=chapter then C.cyan else C.line)
    end
    ctx.fit(labels[1],46,185,26,460,C.cyan,"bold","left")
    ctx.symbol(7,510,181,30,C.cyan)
    ctx.symbol(8,544,181,30,C.cyan)
    ctx.fit(string.format("%02d / 05",chapter),644,185,26,68,C.white,"bold","right")
    ctx.fit(content[1],45,225,57,600,C.white,"heavy","left")
    if picture then
        if picture.original then D.image(picture,45,316,600,250,C.white)
        else D.image(picture,45,316,600,250,C.white,{0,56/432,1,376/432}) end
    end
    D.rect(45,if picture then 566 else 304,600,4,C.cyan)
    -- Submit navigation first so it always has its share of the sprite budget.
    D.rect(45,1023,600,1,C.line)
    ctx.fit(labels[2],345,1032,23,590,C.muted,"bold","center")
    D.rect(45,1070,600,1,C.line)
    ctx.symbol(7,45,1092,43,C.cyan)
    ctx.symbol(8,90,1092,43,C.cyan)
    ctx.fit(labels[3],140,1100,26,135,C.white,"bold","left")
    local ps = controller == "playstation"
    ctx.glyph("A",280,1088,49,C.white,ps)
    ctx.fit(if chapter == 5 then labels[6] else labels[5],333,1100,26,125,C.white,"bold","left")
    ctx.glyph("B",463,1088,49,C.coral,ps)
    ctx.fit(if ctx.manual then labels[4] else labels[7],517,1100,26,128,C.white,"bold","left")
    local cached = text_picture and meta and meta.b1 == content[3] and meta.b2 == content[5]
    local last, total_rows, shown, used = 0,0,0,0
    local available = 1008 - (if picture then 592 else 330)
    if cached then
        local scale = math.min(600/768, 306/(meta.h1+meta.h2))
        local width = 768*scale
        local y = if picture then 592 else 330
        for i=1,2 do
            local heading = content[if i == 1 then 2 else 4]
            local color = if i == 2 and chapter ~= 1 then C.coral else C.cyan
            ctx.fit(heading,45,y,33,if chapter == 1 and i == 2 then 480 else 600,color,"bold","left")
            if chapter == 1 and i == 2 then
                ctx.symbol(7,540,y,32,C.cyan)
                ctx.symbol(8,580,y,32,C.cyan)
            elseif chapter == 2 and i == 1 then
                local ps = controller == "playstation"
                ctx.glyph("LT",520,y-2,39,C.cyan,ps)
                ctx.fit("+",570,y+4,25,20,C.cyan,"bold","center")
                ctx.glyph("RT",584,y-2,39,C.cyan,ps)
            elseif chapter == 1 and i == 1 then
                ctx.glyph("Y",582,y-2,39,C.cyan,controller == "playstation")
            end
            y += 42
            local h = if i == 1 then meta.h1 else meta.h2
            local v = if i == 1 then 0 else .5
            D.image(text_picture,45,y,width,h*scale,C.white,{0,v,1,v+h/432})
            y += h*scale + 13
        end
        total_rows = (meta.l1 or 0)+(meta.l2 or 0)+2
        shown, last, used = total_rows,total_rows,y-(if picture then 592 else 330)
    else
        -- Dynamic fallback for missing textures or changed constants.
        local rows = {}
        for i=1,2 do
            table.insert(rows,{s=content[if i == 1 then 2 else 4],heading=true,second=i==2})
            for _, line in ipairs(wrap(content[if i == 1 then 3 else 5],600,
                function(s) return ctx.measure(s,28,"plain") end)) do
                table.insert(rows,{s=line})
            end
        end
        total_rows = #rows
        scroll = math.clamp(scroll,1,total_rows)
        local y = if picture then 592 else 330
        last = scroll-1
        for i=scroll,total_rows do
            local row = rows[i]
            local estimate = cost(row.s)+5
            -- Leave room for the scroll indicator and accented glyphs.
            if y+40 > 982 or ctx.count()+estimate > 305 then break end
            if row.heading then
                ctx.fit(row.s,45,y,31,600,if row.second then C.coral else C.cyan,"bold","left")
            else ctx.label(row.s,45,y,28,C.white,"plain","left") end
            y += 40
            last = i
            shown += 1
        end
        used = y-(if picture then 592 else 330)
        if scroll > 1 or last < total_rows then
            ctx.fit(labels[8].."  "..tostring(scroll).."/"..tostring(total_rows),
                345,990,19,550,C.muted,"plain","center")
        end
    end
    return total_rows,{calculated=total_rows,shown=shown,available=available,used=used,
        primitives=ctx.count(),dropped=ctx.dropped(),cached=not not cached}
end
return G
