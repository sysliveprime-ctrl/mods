--!nonstrict
return function(Lx, vise, require, GameUI, Helpers, NpcDirector)
local VERSION="1.5.0-beta"
local PROFILES={
{ id = 9, hard = 1, love = "flerte", hate = "festa", greed = 5, name = "Mandy", likes = Lx[1], model = "cs_mandy", bio = Lx[2],
q={ Lx[3], { Lx[4], 2, Lx[5] }, { Lx[6], 1, Lx[7] }, { Lx[8], -1, Lx[9] } } },
{ id = 1, model = "cs_camila_fuentes", hard = 1, love = "carro", hate = "calma", name = "Camila", age = 26, likes = Lx[10], bio = Lx[11],
q={ Lx[12], { Lx[13], 2, Lx[14] }, { Lx[15], 1, Lx[16] }, { Lx[17], -1, Lx[18] } } },
{ id = 2, model = "cs_bianca_celestino", hard = 2, love = "carro", hate = "piada", greed = 12, name = "Bianca", age = 29, likes = Lx[19], bio = Lx[20],
q={ Lx[21], { Lx[22], 2, Lx[23] }, { Lx[24], 0, Lx[25] }, { Lx[26], -2, Lx[27] } } },
{ id = 3, model = "cs_lorena_caminos", hard = 1, love = "calma", hate = "festa", name = "Larissa", age = 49, likes = Lx[28], bio = Lx[29],
q={ Lx[30], { Lx[31], 2, Lx[32] }, { Lx[33], 1, Lx[34] }, { Lx[35], -2, Lx[36] } } },
{ id = 4, model = "cs_jada_watts", hard = 2, love = "calma", hate = "flerte", greed = 4, name = "Tainara", age = 31, likes = Lx[37], bio = Lx[38],
q={ Lx[39], { Lx[40], 2, Lx[41] }, { Lx[42], 1, Lx[43] }, { Lx[44], -1, Lx[45] } } },
{ id = 5, model = "cs_raina_koleva", hard = 2, love = "festa", hate = "calma", greed = 6, name = "Rafaela", age = 27, likes = Lx[46], bio = Lx[47],
q={ Lx[48], { Lx[49], 2, Lx[50] }, { Lx[51], 1, Lx[52] }, { Lx[53], -2, Lx[54] } } },
{ id = 6, model = "cs_julia_pena", hard = 3, love = "flerte", hate = "carro", greed = 8, name = "Juliana", age = 25, likes = Lx[10], bio = Lx[55],
q={ Lx[56], { Lx[57], 2, Lx[58] }, { Lx[59], 1, Lx[60] }, { Lx[61], -1, Lx[62] } } },
{ id = 7, model = "cs_pricilla_pace", hard = 1, love = "calma", hate = "carro", greed = 3, name = "Priscila", age = 33, likes = Lx[1], bio = Lx[63],
q={ Lx[64], { Lx[65], 2, Lx[66] }, { Lx[67], 2, Lx[68] }, { Lx[69], -1, Lx[70] } } },
{ id = 8, model = "cs_debora", hard = 1, love = "festa", hate = "calma", name = "Debora", age = 28, likes = Lx[19], bio = Lx[71],
q={ Lx[72], { Lx[73], 2, Lx[74] }, { Lx[75], 1, Lx[76] }, { Lx[77], -1, Lx[78] } } },
{ id = 10, model = "cs_lexy_campbell", hard = 2, love = "carro", hate = "calma", greed = 10, name = "Yasmin", age = 23, likes = Lx[10], bio = Lx[79],
q={ Lx[80], { Lx[81], 2, Lx[82] }, { Lx[83], 1, Lx[84] }, { Lx[85], -2, Lx[86] } } },
{ id = 11, model = "cs_liliana_saavedra", hard = 1, love = "calma", hate = "festa", greed = 6, name = "Leticia", age = 30, likes = Lx[28], bio = Lx[87],
q={ Lx[88], { Lx[89], 2, Lx[90] }, { Lx[91], 1, Lx[92] }, { Lx[93], -1, Lx[94] } } },
{ id = 12, model = "cs_monalisa", hard = 2, love = "festa", hate = "piada", greed = 8, name = "Monique", age = 27, likes = Lx[19], bio = Lx[95],
q={ Lx[96], { Lx[97], 2, Lx[98] }, { Lx[99], 1, Lx[100] }, { Lx[101], -1, Lx[102] } } },
{ id = 13, hard = 3, love = "calma", hate = "flerte", greed = 8, name = "Valentina", age = 32, likes = Lx[37], model = "cs_valentina", bio = Lx[1522],
q={ Lx[1523], { Lx[1524], 2, Lx[1525] }, { Lx[1526], 0, Lx[1527] }, { Lx[1528], -2, Lx[1529] } } },
{ id = 14, hard = 3, love = "festa", hate = "piada", greed = 12, name = "Isabela", age = 26, likes = Lx[10], model = "cs_isabella", bio = Lx[111],
q={ Lx[112], { Lx[113], 2, Lx[114] }, { Lx[115], 2, Lx[116] }, { Lx[117], -2, Lx[118] } } },
{ id = 15, hard = 2, love = "piada", hate = "carro", greed = 4, name = "Nicole", age = 28, likes = Lx[1], model = "cs_nicole", bio = Lx[119],
q={ Lx[120], { Lx[121], 2, Lx[122] }, { Lx[123], 1, Lx[124] }, { Lx[125], -1, Lx[126] } } },
{ id = 16, hard = 1, love = "flerte", hate = "carro", name = "Carol", age = 42, likes = Lx[28], model = "cs_courtney", bio = Lx[127],
q={ Lx[128], { Lx[129], 2, Lx[130] }, { Lx[131], 1, Lx[132] }, { Lx[133], -2, Lx[134] } } },
{ id = 17, g = "m", hard = 1, love = "carro", hate = "festa", name = "Diego", age = 29, likes = Lx[19], model = "cs_diego_lamora", bio = Lx[135],
q={ Lx[136], { Lx[137], 2, Lx[138] }, { Lx[139], 1, Lx[140] }, { Lx[141], -1, Lx[142] } } },
{ id = 18, g = "m", hard = 1, love = "calma", hate = "flerte", greed = 4, name = "Rafael", age = 31, likes = Lx[28], model = "cs_rafanavarro", bio = Lx[143],
q={ Lx[144], { Lx[145], 2, Lx[146] }, { Lx[147], 2, Lx[148] }, { Lx[149], -2, Lx[150] } } },
{ id = 19, g = "m", hard = 2, love = "festa", hate = "calma", name = "Bruno", age = 25, likes = Lx[10], model = "cs_beau_carson", bio = Lx[151],
q={ Lx[152], { Lx[153], 2, Lx[154] }, { Lx[155], 1, Lx[156] }, { Lx[157], -2, Lx[158] } } },
{ id = 20, g = "m", hard = 1, love = "piada", hate = "calma", name = "Marcos", age = 34, likes = Lx[1], model = "cs_marco", bio = Lx[159],
q={ Lx[160], { Lx[161], 2, Lx[162] }, { Lx[163], 1, Lx[164] }, { Lx[165], -2, Lx[166] } } },
{ id = 21, g = "m", hard = 2, love = "calma", hate = "carro", greed = 3, name = "Thiago", age = 27, likes = Lx[37], model = "cs_thiago", bio = Lx[167],
q={ Lx[168], { Lx[169], 2, Lx[170] }, { Lx[171], 1, Lx[172] }, { Lx[173], -1, Lx[174] } } },
{ id = 22, g = "m", hard = 3, love = "calma", hate = "piada", greed = 10, name = "Gustavo", age = 36, likes = Lx[10], model = "cs_gustavo_herrera", bio = Lx[175],
q={ Lx[176], { Lx[177], 2, Lx[178] }, { Lx[179], 1, Lx[180] }, { Lx[181], -1, Lx[182] } } },
{ id = 23, g = "m", hard = 3, love = "flerte", hate = "carro", greed = 12, name = "Felipe", age = 30, likes = Lx[1], model = "cs_felipe", bio = Lx[183],
q={ Lx[184], { Lx[185], 2, Lx[186] }, { Lx[187], 2, Lx[188] }, { Lx[189], -2, Lx[190] } } },
{ id = 24, g = "m", hard = 1, love = "festa", hate = "calma", name = "Renan", age = 28, likes = Lx[28], model = "cs_enrique_romero", bio = Lx[191],
q={ Lx[192], { Lx[193], 2, Lx[194] }, { Lx[195], 1, Lx[196] }, { Lx[197], -1, Lx[198] } } },
{ id = 25, g = "m", hard = 2, love = "carro", hate = "piada", greed = 6, name = "Caio", age = 33, likes = Lx[46], model = "cs_cesar_navarro", bio = Lx[199],
q={ Lx[200], { Lx[201], 1, Lx[202] }, { Lx[203], 2, Lx[204] }, { Lx[205], -1, Lx[206] } } },
{ id = 26, g = "m", hard = 3, love = "carro", hate = "festa", greed = 12, name = "Leonardo", age = 38, likes = Lx[37], model = "cs_sebastian_nunez", bio = Lx[207],
q={ Lx[208], { Lx[209], 2, Lx[210] }, { Lx[211], 1, Lx[212] }, { Lx[213], -1, Lx[214] } } },
}
for _,p in ipairs(PROFILES) do
local key=string.lower(p.name)
p.cards={}
if p.photos then
for _,ph in ipairs(p.photos) do
local base=string.match(ph, "([^/]+)%.png$")
table.insert(p.cards, "swipe_ui/card_" .. base .. ".png")
end
else
table.insert(p.cards, "swipe_ui/card_" .. key .. ".png")
p.avatar="swipe_ui/avatar_" .. key .. ".png"
end
end
local CLASS_LABEL={
[2] = Lx[28], [9] = Lx[28], [4] = Lx[19], [5] = Lx[37],
[6] = Lx[10], [7] = Lx[10], [8] = Lx[46],
}
local CLASS_TIER={ [7] = 3,[6] = 3,[4] = 2,[5] = 2,[3] = 2,[1] = 1,[2] = 1,[9] = 1,[8] = 1 }
Lx.H=require("swipe_people")(Lx)
local CHAT=Lx.H.CHAT
local PLACES={
{ name = "Top Score Sports Bar", x = -6675.7, y = -125.2 },
{ name = "Nellie's Diner (Capri)", x = -7016.3, y = 288.6 },
{ name = Lx[684], x = -2558.5, y = -3460.0 },
{ name = "Delights", x = -6373, y = 3576.8, club=true },
{ name = "Malibu", x = 1808.5, y = -105.3, club=true },
}
local MAX_FRIENDS=3
local Bk={S=require("swipe_saves")(vise)}
local function get_num(key,default)
local v=Bk.S.get(key)
return if type(v) == "number" then v else default
end
local function get_set(key)
local out={}
local v=Bk.S.get(key)
if type(v) == "string" then
for n in string.gmatch(v, "%d+") do
out[tonumber(n)] = true
end
end
return out
end
local function put_set(key,set)
local parts={}
for id in pairs(set) do
table.insert(parts,tostring(id))
end
table.sort(parts)
Bk.S.set(key, table.concat(parts, ","))
end
local Who={
cur=if Bk.S.get("swipe_who") == "Lucia" then "Lucia"
elseif Bk.S.get("swipe_who") == nil and Bk.S.get("swipe_partner") == "Jason" then "Lucia" else "Jason",
HASH={ [0x072B3FF4] = "Jason", [0xD058819F] = "Lucia" },
}
function Who.key(k)
return if Who.cur == "Lucia" then "swipe_L_" .. string.sub(k, 7) else k
end
-- a group's name in the middle of a sentence (German keeps its capital)
function Who.low(s)
if Lx.code == "de" then return s end
return (string.gsub(string.lower(s), "^\208[\146\150\156]", { ["В"]="в", ["Ж"]="ж", ["М"]="м" }))
end
function Who.g(p,s)
return (string.gsub(s, "{([^|}]*)|([^}]*)}", if p.g == "m" then "%2" else "%1"))
end
Who.PLAIN={[" "]=" ",["¡"]="",["¿"]="",["À"]="A",["Á"]="A",["Â"]="A",["Ã"]="A",["Ä"]="A",["Ç"]="C",["È"]="E",["É"]="E",["Ê"]="E",["Ì"]="I",["Í"]="I",["Î"]="I",["Ï"]="I",["Ñ"]="N",["Ò"]="O",["Ó"]="O",["Ô"]="O",["Õ"]="O",["Ö"]="O",["Ù"]="U",["Ú"]="U",["Û"]="U",["Ü"]="U",["ß"]="ss",["à"]="a",["á"]="a",["â"]="a",["ã"]="a",["ä"]="a",["ç"]="c",["è"]="e",["é"]="e",["ê"]="e",["ì"]="i",["í"]="i",["î"]="i",["ï"]="i",["ñ"]="n",["ò"]="o",["ó"]="o",["ô"]="o",["õ"]="o",["ö"]="o",["ù"]="u",["ú"]="u",["û"]="u",["ü"]="u",["Ą"]="A",["ą"]="a",["Ć"]="C",["ć"]="c",["Ę"]="E",["ę"]="e",["Ł"]="L",["ł"]="l",["Ń"]="N",["ń"]="n",["Œ"]="OE",["œ"]="oe",["Ś"]="S",["ś"]="s",["Ź"]="Z",["ź"]="z",["Ż"]="Z",["ż"]="z",["Ё"]="E",["А"]="A",["Б"]="B",["В"]="V",["Г"]="G",["Д"]="D",["Е"]="E",["Ж"]="Zh",["З"]="Z",["И"]="I",["Й"]="Y",["К"]="K",["Л"]="L",["М"]="M",["Н"]="N",["О"]="O",["П"]="P",["Р"]="R",["С"]="S",["Т"]="T",["У"]="U",["Ф"]="F",["Х"]="Kh",["Ц"]="Ts",["Ч"]="Ch",["Ш"]="Sh",["Щ"]="Shch",["Ъ"]="",["Ы"]="Y",["Ь"]="",["Э"]="E",["Ю"]="Yu",["Я"]="Ya",["а"]="a",["б"]="b",["в"]="v",["г"]="g",["д"]="d",["е"]="e",["ж"]="zh",["з"]="z",["и"]="i",["й"]="y",["к"]="k",["л"]="l",["м"]="m",["н"]="n",["о"]="o",["п"]="p",["р"]="r",["с"]="s",["т"]="t",["у"]="u",["ф"]="f",["х"]="kh",["ц"]="ts",["ч"]="ch",["ш"]="sh",["щ"]="shch",["ъ"]="",["ы"]="y",["ь"]="",["э"]="e",["ю"]="yu",["я"]="ya",["ё"]="e"}
-- Lx.cards: the game's own cards keep the letters (Cyrillic); the overlay's font only has the Latin ones
function Who.flat(s)
s=tostring(s)
if string.find(s, "[\128-\255]") == nil then return s end
return (string.gsub(s, "[\194-\223][\128-\191]", Who.PLAIN))
end
function Who.plain(s)
return if Lx.cards then tostring(s) else Who.flat(s)
end
function Who.show()
local v=Bk.S.get(Who.key("swipe_show"))
if v == "f" or v == "m" or v == "all" then return v, true end
return if Who.cur == "Lucia" then "m" else "f", false
end
Who.SHOW_NAME={ f = Lx[685], m = Lx[686], all = Lx[687] }
function Who.fits(p)
local v=Who.show()
return v == "all" or (p.g or "f") == v
end
Who.HARD={
{ name = Lx[688], chance = 0, max = 95, date = 2, over = 3, gang = 0, no = 0 },
{ name = Lx[689], chance = 18, max = 75, date = 4, over = 6, gang = 3, no = 15 },
{ name = Lx[690], chance = 35, max = 45, date = 6, over = 9, gang = 7, no = 30 },
}
function Who.hard(p) return Who.HARD[p.hard or 1] end
function Who.lands(p,kind)
if type(kind) == "number" then return kind end
if kind == p.love then return 2 end
if kind == p.hate then return if (p.hard or 1) > 1 then -2 else -1 end
return if p.hard == 3 then 0 else 1
end
function Who.script(p)
if Bk.W.mandy(Who.cur,p.id) then return Bk.W.stages end
local own=Bk.H.script(Who.cur,p)
if own then return own end
if p.script ~= nil then return p.script end
local out={}
for s,pool in ipairs(CHAT) do
local v=if s == 3 then p.q elseif s>=5 and s<=8 then pool[(p.id + math.floor(p.id/2^(s-4)))%#pool+1] else pool[(p.id * (s + 2) + s) % #pool + 1]
local stage={ ask = Who.g(p,v[1]),replies = {} }
for i = 2,#v do
local r=v[i]
local d=Who.lands(p,r[2])
local ans=if s == 3 or d > 0 then r[3] elseif d < 0 then r[4] else CHAT.meh[(p.id + i) % #CHAT.meh + 1]
table.insert(stage.replies,{ Who.g(p,r[1]),d,Who.g(p,ans) })
end
out[s] = stage
end
p.script=out
return out
end
local liked=get_set(Who.key("swipe_liked"))
local passed=get_set(Who.key("swipe_passed"))
local matches=get_set(Who.key("swipe_matches"))
local function stage_of(id)
return get_num(Who.key("swipe_stage_" .. id), 1)
end
local function affinity_of(id)
return get_num(Who.key("swipe_aff_" .. id), 0)
end
local function add_affinity(id,delta)
Bk.S.set(Who.key("swipe_aff_" .. id), affinity_of(id) + delta)
end
local function affinity_text(id)
local a=affinity_of(id)
local p=nil
for _,q in ipairs(PROFILES) do if q.id == id then p = q end end
local need=if p ~= nil then Who.hard(p).date else 3
local t=if a >= need + 2 then Lx[691] elseif a >= need then Lx[692] elseif a >= 1 then Lx[693]
elseif a >= 0 then Lx[694] else Lx[695]
if p ~= nil then t = Who.g(p,t) end
if a < need then t ..= "  -  " .. math.max(0, a) .. Lx[696] .. need .. Lx[697] end
return t
end
local function profile_by_id(id)
for _,p in ipairs(PROFILES) do
if p.id == id then
return p
end
end
return nil
end
local function post_profile(p,photo,body)
local opts={ author = p.name .. (if p.age ~= nil then ", " .. p.age else ""), body = Who.plain(body), picture = photo }
local ok,id,err = pcall(GameUI.phone.post,opts)
if photo ~= nil and (not ok or not id) then
vise.log("swipe: post with photo refused (" .. tostring(if ok then err else id) .. "); posting without it")
opts.picture=nil
pcall(GameUI.phone.post,opts)
end
end
local function match_list()
local out={}
for _,p in ipairs(PROFILES) do
if matches[p.id] then
table.insert(out,p)
end
end
return out
end
do
for _, name in ipairs({ "spawn", "tile", "group_ui", "ik", "follow", "ungroup", "anim", "turn", "blipmove", "look" }) do
if Bk.S.get("swipe_bad_" .. name) == true and Bk.S.get("swipe_faults_" .. name) == nil then
Bk.S.set("swipe_bad_" .. name, false)
Bk.S.set("swipe_faults_" .. name, 1)
vise.log("swipe: '" .. name .. "' was off after one fault; it gets one more chance")
end
end
local left=Bk.S.get("swipe_inflight")
if type(left) == "string" and left ~= "" then
local n=(tonumber(Bk.S.get("swipe_faults_" .. left)) or 0) + 1
Bk.S.set("swipe_faults_" .. left, n)
Bk.S.set("swipe_inflight", "")
if n >= 2 then
Bk.S.set("swipe_bad_" .. left, true)
vise.log("swipe: '" .. left .. "' faulted twice in a row; it stays off (delete swipe_bad_" .. left .. " and swipe_faults_" .. left .. " in swipe.json to retry)")
else
vise.log("swipe: the game went down while '" .. left .. "' ran; it stays on (off if it happens again)")
end
end
end
local bad,guarded
do
local bad_cache={}
local cleared={}
function bad(name)
local v=bad_cache[name]
if v == nil then
v=Bk.S.get("swipe_bad_" .. name) == true
bad_cache[name] = v
end
return v
end
local LIGHT={
blipmove=true,follow = true,turn = true,ungroup = true,ik = true,look = true,anim = true,
nofire=true,melee = true,meleeflags = true,meleecheck = true,sidembr = true,pace = true,grip = true,
paircollision=true,affectionIK = true,torsoLookIK = true,partnerEmbrace = true,buddy = true,avoidradius = true,keepmotion = true,
buddyevents=true,buddyadd = true,partnerped = true,blocktarget = true,blockinteract = true,
ambientinteract=true,pairedWalk = true,group = true,blip = true,mapstyle = true,
waypoint=true,stand = true,heartTrace = true,
}
function guarded(name,fn)
if bad(name) then
return false, "off after a fault"
end
if LIGHT[name] == "proven" then
return pcall(fn)
end
Bk.S.set("swipe_inflight", name)
local ok,result = pcall(fn)
Bk.S.set("swipe_inflight", "")
if ok and LIGHT[name] then LIGHT[name] = "proven" end
if ok and not cleared[name] then
cleared[name] = true
if Bk.S.get("swipe_faults_" .. name) ~= nil then Bk.S.set("swipe_faults_" .. name, 0) end
end
return ok,result
end
end
local prof={ t = {},worst = {},frames = 0,next_log = 60.0 }
function prof.now()
local ok,v = pcall(vise.perf.now_ms)
if ok and type(v) == "number" then return v end
return 0.0
end
function prof.add(name,ms)
prof.t[name] = (prof.t[name] or 0.0) + ms
if ms > (prof.worst[name] or 0.0) then prof.worst[name] = ms end
end
local now=0.0
local later={}
local function after(seconds,fn)
table.insert(later,{ at = now + seconds,fn = fn,who = Who.cur })
end
function Who.as(w,fn)
if w == Who.cur then return pcall(fn) end
local back=Who.cur
Who.away=true
Who.load(w)
local ok,err = pcall(fn)
Who.load(back)
Who.away=false
return ok,err
end
local function run_later()
if #later == 0 then
return
end
local due={}
for i = #later,1,-1 do
if later[i].at <= now then
table.insert(due,later[i])
table.remove(later,i)
end
end
for i = #due,1,-1 do
local ok,err = Who.as(due[i].who,due[i].fn)
if not ok then
vise.log("swipe: " .. tostring(err))
end
end
end
local said={}
local function log_once(key,text)
if not said[key] then
said[key] = true
vise.log("swipe: " .. text)
end
end
local function message_card(name,body,picture)
body=Who.plain(body)
local ok, id, err = pcall(GameUI.notice, "card", name, body, { seconds = 7, picture = picture })
if ok and type(id) == "number" then
return
end
if picture ~= nil then
ok, id, err = pcall(GameUI.notice, "card", name, body, { seconds = 7 })
if ok and type(id) == "number" then
return
end
end
log_once("card", "card notice refused (" .. tostring(if ok then err else id) .. "); using the hint")
pcall(GameUI.hint,name,body,7)
end
Bk.BUZZ={ msg = { { 120,90 } },met = { { 150,110 } },kiss = { { 380,70 } },
match={ { 180,150 },{ 220,210 } },caught = { { 450,230 } } }
Bk.buzz_at={}
function Bk.buzz(kind)
local pat=Bk.BUZZ[kind]
if pat == nil or Who.away or Bk.no_buzz or now < (Bk.buzz_at[kind] or -9) + 1 then return end
Bk.buzz_at[kind] = now
for i,b in ipairs(pat) do
after((i - 1) * 0.32,function()
local ok, e = pcall(vise.native.call, "PAD::SET_CONTROL_SHAKE", "i32,i32,i32->", 0, b[1], b[2])
if not ok then Bk.no_buzz = true vise.log("swipe: rumble off: " .. tostring(e)) end
end)
end
end
Bk.T=require("swipe_talk")(vise, Bk, Who, Lx)
Bk.W=require("swipe_world")(Lx)
Bk.H=Lx.H
Bk.R=require("swipe_trip")(vise, Bk, Who, Lx)
Bk.card,Bk.PLACES,Bk.guarded = message_card,PLACES,guarded
local function text_me(profile,body)
if Bk.T.hear(profile,body,affinity_of(profile.id)) then return end
message_card(profile.name,Bk.H.say(Who.cur,profile.id,Bk.W.say(Who.cur,profile.id,body)),profile.avatar)
end
local function toast(title,body)
body=Who.plain(body)
local ok, id = pcall(GameUI.notice, "card", title, body, { seconds = 4.5 })
if ok and type(id) == "number" then return end
ok, id = pcall(GameUI.notice, "toast", title, body, { seconds = 4.5 })
if ok and type(id) == "number" then return end
ok, id = pcall(GameUI.notice, "tip", title, body, { seconds = 4.5 })
if ok and type(id) == "number" then return end
pcall(GameUI.hint,title,body,4)
end
local car_class=get_num("swipe_car_class", -1)
local money=get_num("swipe_money", 0)
local function player_ped()
local ok, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
if ok and type(ped) == "string" then
return ped
end
return nil
end
function Bk.read_car()
local ped=player_ped()
if ped == nil then return end
local okv, veh = pcall(vise.native.call, "PED::GET_VEHICLE_PED_IS_USING", "h,b->h", ped, false)
if not okv or not vise.native.handle_valid(veh) then return end
local okc, class = pcall(vise.native.call, "VEHICLE::GET_VEHICLE_CLASS", "h->i32", veh)
if okc and type(class) == "number" and class ~= car_class then
car_class=class
Bk.S.set("swipe_car_class", class)
end
end
function Bk.read_money()
local ped=player_ped()
if ped == nil then return end
local inv=Helpers.get_inventory_id_from_ped(ped)
if inv == nil then return end
local total,got = 0,false
for _,bucket in ipairs({ Helpers.CURRENCY_HASHES.PATHSET_PLAYER_CURRENCY,Helpers.CURRENCY_HASHES.PATHSET_PLAYER_CURRENCY_BANK }) do
local ok,amount = Helpers.get_currency_balance(inv,bucket)
if ok then
total += amount
got=true
end
end
if got and total ~= money then
money=total
Bk.S.set("swipe_money", total)
end
end
local function car_label()
return CLASS_LABEL[car_class] or Lx[698]
end
Bk.car_label=car_label
local function money_tier()
if money >= 100000 then return 3 end
if money >= 10000 then return 2 end
if money >= 1000 then return 1 end
return 0
end
local function match_chance(profile)
if Bk.W.mandy(Who.cur,profile.id) then return 100 end
local chance=25 + (CLASS_TIER[car_class] or 0) * 15 + money_tier() * (profile.greed or 8)
if profile.likes == Lx[1] then
chance += 10
elseif profile.likes == car_label() then
chance += 25
end
local h=Who.hard(profile)
return math.clamp(chance - h.chance,5,h.max)
end
local partner_is=if Who.cur == "Jason" then "Lucia" else "Jason"
if Bk.S.get("swipe_trustv") ~= 2 then
Bk.S.set("swipe_trustv", 2)
Bk.S.set("swipe_trust", 10)
Bk.S.set("swipe_L_trust", 10)
end
local trust=get_num(Who.key("swipe_trust"), 10)
function Who.load(w)
Who.cur=w
liked=get_set(Who.key("swipe_liked"))
passed=get_set(Who.key("swipe_passed"))
matches=get_set(Who.key("swipe_matches"))
trust=get_num(Who.key("swipe_trust"), 10)
partner_is=if w == "Jason" then "Lucia" else "Jason"
end
Bk.SMS={
Lucia={
{ 0x5405FE7F, Lx[699] },
{ 0xF830E5F9, Lx[700] },
{ 0x28529730, Lx[701] },
{ 0x3C591BEB, Lx[702] },
{ 0xCFB796B4, Lx[703] },
{ 0xC9B4CA6A, Lx[704] },
{ 0xBB46951E, Lx[705] },
{ 0xBC8EE8A5, Lx[706] },
{ 0x4C4E499A, Lx[707] },
{ 0x21603A08, Lx[708] },
},
Jason={
{ 0x317A28C0, Lx[709] },
{ 0x417FD063, Lx[710] },
{ 0x52B717E0, Lx[711] },
{ 0xF5044980, Lx[712] },
{ 0x6337D0AA, Lx[713] },
},
}
for who,more in pairs(Bk.T.SMS) do
for _,m in ipairs(more) do table.insert(Bk.SMS[who],m) end
end
Bk.KISSES=3
Bk.kisses=0
function Bk.sms_label(hash,words)
local ok, r = pcall(vise.native.call, "VISE::_SET_TEXT_LABEL", "u32,str->b", hash, words)
return ok and r == true
end
function Bk.sms_each(fn)
for _,pool in pairs(Bk.SMS) do
for _,m in ipairs(pool) do
local words=Bk.S.get(string.format("swipe_sms_%08X", m[1]))
if type(words) == "string" and words ~= "" then pcall(fn, m[1], words) end
end
end
end
function Bk.sms(profile)
local last
for _,m in ipairs(Bk.SMS[partner_is] or {}) do
local key=string.format("swipe_sms_%08X", m[1])
if Bk.S.get(key) then continue end
local words=string.gsub(Who.g(profile, m[2]), "{n}", profile.name)
last=words
local named=Bk.sms_label(m[1],words)
local ok, added = pcall(vise.native.call, "VISE::_ADD_TEXT_MESSAGE", "u32->b", m[1])
vise.log(string.format("swipe: WhatUp %s %08X: words=%s added=%s", partner_is, m[1], tostring(named), tostring(added)))
if not ok then break end
if added == true then
Bk.S.set(key,words)
return true
end
if named then pcall(vise.native.call, "VISE::_CLEAR_TEXT_LABEL", "u32->b", m[1]) end
end
return false,last
end
function Bk.found_out(profile)
Bk.buzz("caught")
trust=math.max(0,trust - 1)
Bk.S.set(Who.key("swipe_trust"), trust)
local sent=Bk.sms(profile)
if not sent then
local pool=Bk.SMS[partner_is]
Bk.sms_i=(Bk.sms_i or math.random(#pool)) % #pool + 1
local words=string.gsub(Who.g(profile, pool[Bk.sms_i][2]), "{n}", profile.name)
toast(partner_is, (string.gsub(words, " ?~[%w_]+~", "")))
vise.log("swipe: WhatUp: every message was sent in this save; shown on a card")
end
toast(if sent then "WhatUp" else "Swipe", string.format(if sent then Lx[714] else Lx[715], partner_is, trust))
local okv, v = pcall(vise.native.call, "PLAYER::_GET_RELATIONSHIP_VALUE", "->f32")
local okl, locked = pcall(vise.native.call, "PLAYER::_IS_PROTAGONIST_RELATIONSHIP_LEVEL_LOCKED", "->b")
vise.log(string.format("swipe: %s found out: trust %d, the game's level %s, locked by the story=%s", partner_is, trust, tostring(okv and v), tostring(okl and locked)))
if okl and locked == false then
guarded("relation", function() vise.native.call("PLAYER::_ADD_RELATIONSHIP_EVENT", "u32->", 0x9DF7C658) end)
end
end
function Bk.kissed(a)
if a.kissed or a.orig_kind == "dance" or a.orig_kind == "hug" then return end
a.kissed=true
Bk.kisses += 1
if Bk.kisses < Bk.KISSES or now < (Bk.told_at or -999) + 120 then return end
Bk.kisses=0
Bk.told_at=now
local who,p = Who.cur,a.profile
after(16,function()
if Who.cur == who and not Who.away then Bk.found_out(p) end
end)
end
local director=NpcDirector.Director.new()
local companions={}
local date=nil
local function my_pos()
local ped=player_ped()
if ped == nil then return nil end
local ok, x, y, z = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
if not ok or type(x) ~= "number" then return nil end
return ped,x,y,z
end
local function exists(h)
if h == nil or not vise.native.handle_valid(h) then return false end
local ok, e = pcall(vise.native.call, "ENTITY::DOES_ENTITY_EXIST", "h->b", h)
return ok and e == true
end
function Bk.met(p)
if not date or date.profile.id~=p.id or date.met then return end
date.met=true
Bk.buzz("met")
date.fun=0
date.earned={}
local k=Who.key("swipe_outings")
local n=get_num(k,0)+1
Bk.S.set(k,n)
end
function Bk.reward(p,event,points,label)
if not date or date.profile.id~=p.id or not date.met or date.earned[event] then return end
local c=companions[p.id]
local _,x,y,z=my_pos()
if not c or not x or not exists(c.ped) then return end
local u,v,h=Bk.coords(c.ped)
if not u or (x-u)^2+(y-v)^2+(z-h)^2>36 then return end
date.earned[event]=true
Bk.T.react(p,event)
date.fun=math.min(100,date.fun+points)
if event~="place" then add_affinity(p.id,1) end
vise.log("swipe: date "..p.id.." "..event.." "..date.fun.."/100")
local earned=date
local score=date.fun
after(1.2,function()
if not Who.away and date==earned and score==earned.fun then
message_card(p.name,label.."  "..score.."/100",p.avatar)
end
end)
end
function Bk.talk_near(p,far)
local c=companions[p.id]
if not date or date.cab or not date.met or date.profile.id ~= p.id or Who.away or not c or not exists(c.ped) then return end
local me,x,y = my_pos()
local u,w = Bk.coords(c.ped)
if me and u and (x - u) ^ 2 + (y - w) ^ 2 < (far or 64) then return me,c.ped end
end
function Bk.talk_done(p,good,sour)
if not date or date.profile.id ~= p.id then return end
if good then return Bk.reward(p, "talk", 15, Lx[716]) end
date.fun=math.max(0,date.fun - 5)
if sour and not date.sour and affinity_of(p.id) > 0 then
date.sour=true
add_affinity(p.id,-1)
end
end
local function bring_along(ped)
local me=my_pos()
if me == nil then return end
local joined=false
if not bad("group") then
guarded("group", function()
local group=Helpers.get_ped_group_index(me)
if group ~= nil then
Helpers.set_ped_as_group_member(ped,group)
Helpers.set_ped_never_leaves_group(ped,true)
joined=true
end
end)
end
if not joined then
guarded("follow", function()
vise.native.call("TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY", "h,h,f32,f32,f32,f32,i32,f32,b->",
ped,me,1.0,-1.5,0.0,2.0,60000,2.5,true)
end)
end
end
Bk.bring_along=bring_along
local function friend_count()
local n=0
for _,c in pairs(companions) do
if c.kind == "friend" and exists(c.ped) then n += 1 end
end
return n
end
local COLOR_RED=0x333FC632
local heart_style=nil
local heart_sprite=nil
local markers={}
local function heart_marker_style()
if heart_style ~= nil or bad("mapstyle") then
return heart_style,heart_sprite
end
guarded("mapstyle", function()
local sprite, serr = GameUI.map.sprite("swipe_heart", { image = "swipe_icon.png" })
if sprite == nil then
log_once("sprite", "map sprite refused: " .. tostring(serr))
end
local style, terr = GameUI.map.style("swipe_partner", {
sprite=sprite,sprite_color = 0xFF4FA3,frame_color = 0xFF4FA3,
})
if style == nil then
log_once("style", "map style refused: " .. tostring(terr))
return
end
heart_style,heart_sprite = style,sprite
end)
return heart_style,heart_sprite
end
local function unmark(profile)
local id=markers[profile.id]
if id ~= nil then
markers[profile.id] = nil
pcall(GameUI.remove_blip,id)
end
end
function Bk.gap2(ped)
local x,y = Bk.coords(player_ped())
local u,v = Bk.coords(ped)
return if x and u then (x - u) ^ 2 + (y - v) ^ 2 else 0
end
function Bk.pin(at,words)
local style,sprite = heart_marker_style()
local ok, id = guarded("blip", function()
local made
if style ~= nil then made = GameUI.blip({ coords = at,style = style,sprite = sprite,text = words }) end
return made or GameUI.blip({ coords = at,color = COLOR_RED,text = words }) or GameUI.blip({ coords = at,color = COLOR_RED })
end)
return if ok and type(id) == "number" then id else nil
end
function Bk.unpin(id) pcall(GameUI.remove_blip,id) end
local function mark(profile,ped,kind)
unmark(profile)
if kind == "date" and date and date.waiting and date.profile == profile then return end
local held=companions[profile.id]
if held ~= nil then held.who = profile end
if bad("blip") then return end
if Bk.gap2(ped) < 1600 then return end
local words=(if kind == "date" then Who.g(profile, Lx[717]) else Lx[718]) .. profile.name
local style,sprite = heart_marker_style()
local ok, id = guarded("blip", function()
local made,err = nil,nil
local okc, x, y, z = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
if not okc or type(x) ~= "number" then
return nil
end
local at={ x = x,y = y,z = z }
if style ~= nil then
made,err = GameUI.blip({ coords = at,style = style,sprite = sprite,text = words })
if made == nil then
log_once("blip1", "heart marker refused: " .. tostring(err))
end
end
if made == nil then
made,err = GameUI.blip({ coords = at,color = COLOR_RED,text = words })
end
if made == nil then
made,err = GameUI.blip({ coords = at,color = COLOR_RED })
end
if made == nil then
log_once("blip2", "marker refused: " .. tostring(err))
end
return made
end)
if ok and type(id) == "number" then
markers[profile.id] = id
end
end
local marker_next=0.0
local function marker_tick(dt)
marker_next -= dt
if marker_next > 0.0 or bad("blipmove") then return end
marker_next=0.5
for pid,c in pairs(companions) do
if c.who == nil or not exists(c.ped) then continue end
local gap,bid = Bk.gap2(c.ped),markers[pid]
if bid == nil then
if gap > 1600 and now > (c.mark_at or 0) then
c.mark_at=now + 10
mark(c.who,c.ped,c.kind)
end
elseif gap < 900 then
unmark(c.who)
else
local x,y,z = Bk.coords(c.ped)
if x then
guarded("blipmove", function()
vise.native.call("MAP::SET_BLIP_COORDS", "i32,v3->b", bid, x, y, z)
end)
end
end
end
end
local function befriend(ped,kind)
local me=player_ped()
if me == nil or not exists(ped) then return end
local okg, group = pcall(vise.native.call, "PED::GET_PED_RELATIONSHIP_GROUP_HASH", "h->u32", me)
if okg and type(group) == "number" and group ~= 0 then
pcall(vise.native.call, "PED::SET_PED_RELATIONSHIP_GROUP_HASH", "h,u32->", ped, group)
end
pcall(vise.native.call, "PED::SET_PED_CAN_RAGDOLL_FROM_PLAYER_IMPACT", "h,b->", ped, false)
if kind == "date" then
pcall(vise.native.call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, true)
pcall(vise.native.call, "ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, true)
pcall(vise.native.call, "PED::SET_PED_CAN_BE_KNOCKED_OFF_VEHICLE", "h,i32->", ped, 1)
pcall(vise.native.call, "PED::SET_PED_CAN_BE_INCAPACITATED", "h,b->", ped, false)
guarded("avoidradius", function()
vise.native.call("PED::_SET_PED_COLLISION_AVOIDANCE_RADIUS", "h,f32->", ped, 0.0)
end)
guarded("keepmotion", function()
vise.native.call("PED::_SET_PED_KEEP_PARTNER_MOTION", "h,b->", ped, true)
end)
else
pcall(vise.native.call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", ped, false)
pcall(vise.native.call, "ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ped, false)
end
guarded("buddyadd", function()
vise.native.call("PED::_BUDDY_ADD_PED", "h,h->", ped, me)
vise.native.call("PED::_BUDDY_ADD_PED", "h,h->", me, ped)
end)
if kind == "date" then
guarded("buddyevents", function()
vise.native.call("PED::_SET_BLOCK_EVENTS_FOR_BUDDY_PEDS", "h,h,b,b->", ped, me, true, true)
end)
end
local okr, rel = pcall(vise.native.call, "PED::GET_RELATIONSHIP_BETWEEN_PEDS", "h,h->i32", ped, me)
log_once("friend_" .. tostring(kind), string.format("befriend %s: player group %s, relationship to you %s",
tostring(kind), tostring(group), if okr then tostring(rel) else "?"))
end
local function spawn_companion(profile,kind,at,on_ready,cab)
local c=companions[profile.id]
if c ~= nil and exists(c.ped) then
c.kind=kind
befriend(c.ped,kind)
bring_along(c.ped)
mark(profile,c.ped,kind)
if on_ready then pcall(on_ready,c.ped) end
return
end
companions[profile.id] = nil
if kind == "friend" and friend_count() >= MAX_FRIENDS then
toast(Lx[719], Lx[720] .. MAX_FRIENDS .. Lx[721])
return
end
local _,x,y,z = my_pos()
if x == nil then return end
if cab then
x,y,z=cab.x-9,cab.y-6,cab.z
elseif kind=="date" and not at then
local fx,fy=Bk.forward(player_ped())
if not fx then fx,fy=0,1 end
local tx,ty=x-fx*32+fy*6,y-fy*32-fx*6
guarded("datePath",function()
local u,v,h=vise.native.call("PATH::_FIND_CLOSEST_NAVMESH_POINT","v3,f32,i32->v3",tx,ty,z,9.0,0)
if u and v and h and (u-tx)^2+(v-ty)^2<100 and math.abs(h-z)<5 then
tx,ty,z=u,v,h
end
end)
x,y=tx-6,ty-6
end
if at ~= nil then
x,y,z = at.x - 6.0,at.y - 6.0,at.z or z
end
local who=Who.cur
local requested=date
local model=Bk.look(profile)
Bk.face_set(profile,model)
director:spawn_async({
model=model,x = x + 6.0,y = y + 6.0,z = z,
invincible=kind == "date", block_non_temp_events = kind == "date", tag = "swipe_" .. profile.id,
},function(ped,err)
if cab and (date~=requested or not date or date.cab~=cab) then
if ped then director:release(ped) end
return
end
if ped == nil then
if cab then cab.phase="failed" return end
vise.log("swipe: could not bring " .. profile.name .. " (" .. tostring(model) .. "): " .. tostring(err))
Bk.missed=Bk.missed or {}
Bk.missed[profile.id] = (Bk.missed[profile.id] or 0) + 1
if Bk.missed[profile.id] >= 2 and model ~= profile.model then Bk.missed[profile.id] = 0 Bk.look_next(profile) end
if who ~= Who.cur or (kind=="date" and requested~=date) then return end
if kind=="date" and date and date.met then return end
if kind=="date" then date=nil end
toast("Swipe", profile.name .. Lx[722])
return
end
if who ~= Who.cur or (kind=="date" and requested~=date) then
director:release(ped)
pcall(NpcDirector.set_ambient_wander,ped)
return
end
vise.log("swipe: arrived "..profile.id.." model "..model)
if Bk.missed then Bk.missed[profile.id] = nil end
companions[profile.id] = { ped = ped,kind = kind }
if cab then cab.rider=ped cab.phase="seat" return end
befriend(ped,kind)
mark(profile,ped,kind)
if at ~= nil then
guarded("stand", function()
vise.native.call("TASK::TASK_STAND_STILL", "h,i32->", ped, -1)
end)
toast(profile.name, Lx[723] .. tostring(at.name) .. Lx[724])
else
bring_along(ped)
if kind=="date" and date and date.met and date.back then
elseif kind=="date" then
text_me(profile,Lx[725])
else
toast(profile.name,Lx[726])
end
end
if on_ready then pcall(on_ready,ped) end
end)
end
function Who.l2(p) return if p.g == "m" then "Jason 2" else "Lucia 2" end
local lucia2=nil
local function partner_ped()
local ok, h = pcall(vise.native.call, "PLAYER::_GET_PARTNER_PED", "->h")
if ok and type(h) == "string" and vise.native.handle_valid(h) then
return h
end
return nil
end
local function set_partner(ped)
return guarded("partnerped", function()
vise.native.call("PLAYER::_SET_PARTNER_PLAYER_PED", "h->", ped)
end)
end
local function lucia2_off(why)
if lucia2 == nil then return end
if why ~= nil then vise.log("swipe: lucia 2 off because " .. why) end
local l=lucia2
lucia2=nil
if l.partner_set then
local cur_story=partner_ped()
local restore
local me=player_ped()
if l.old == nil or l.old == me then l.old = Who.prev_ped end
if cur_story ~= nil and cur_story ~= l.ped and cur_story ~= me and exists(cur_story) then
restore=cur_story
Bk.touched_partner_slot=false
elseif l.old ~= nil and l.old ~= l.ped and l.old ~= me and exists(l.old) then
restore=l.old
Bk.touched_partner_slot=false
else
restore=Bk.ZERO_H or string.rep("\0", 16)
end
set_partner(restore)
end
if exists(l.ped) then
guarded("buddy", function()
vise.native.call("PED::_SET_ENABLE_BUDDY_MODE", "h,b->", l.ped, false)
end)
pcall(vise.native.call, "PED::_SET_PED_COLLISION_AVOIDANCE_RADIUS", "h,f32->", l.ped, 0.5)
pcall(vise.native.call, "PED::_SET_PED_KEEP_PARTNER_MOTION", "h,b->", l.ped, false)
end
vise.log("swipe: lucia 2 off (partner restored: " .. tostring(l.partner_set == true) .. ")")
end
local function lucia2_on(profile,auto)
local c=companions[profile.id]
if c == nil or not exists(c.ped) then
toast(Who.l2(profile), profile.name .. Lx[727])
return
end
lucia2_off()
local me=player_ped()
local old=partner_ped()
if old == c.ped then old = nil end
local story_near=false
if old ~= nil and exists(old) and me ~= nil then
local okm, mx, my = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true)
local oko, ox, oy = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", old, true)
if okm and oko and type(mx) == "number" and type(ox) == "number" then
story_near=(mx - ox) * (mx - ox) + (my - oy) * (my - oy) < 25.0 * 25.0
end
end
lucia2={ id = profile.id,ped = c.ped,old = old,partner_set = false,next = 3.0 }
local b_ok=guarded("buddy", function()
vise.native.call("PED::_SET_ENABLE_BUDDY_MODE", "h,b->", c.ped, true)
end)
befriend(c.ped, "date")
if not story_near and not bad("partnerped") then
local p_ok=set_partner(c.ped)
if p_ok then
lucia2.partner_set=true
Bk.touched_partner_slot=true
end
end
local s1, s2, s3 = "?", "?", "?"
if me ~= nil then
local ok1, r1 = pcall(vise.native.call, "TASK::_HAS_SOCIAL_INTERACTION_OPTION", "h,h,i32->b", me, c.ped, 1)
local ok2, r2 = pcall(vise.native.call, "TASK::_HAS_SOCIAL_INTERACTION_OPTION", "h,h,i32->b", me, c.ped, 2)
local ok3, r3 = pcall(vise.native.call, "TASK::_HAS_SOCIAL_INTERACTION_OPTION", "h,h,i32->b", me, c.ped, 3)
if ok1 then s1 = tostring(r1) end
if ok2 then s2 = tostring(r2) end
if ok3 then s3 = tostring(r3) end
end
local slot_txt=if lucia2.partner_set then "set" elseif story_near then "kept story partner (nearby)" else "skipped"
vise.log(string.format("swipe: lucia 2 on for %s (buddy=%s partner_slot=%s social=%s/%s/%s)",
profile.name,tostring(b_ok),slot_txt,s1,s2,s3))
if not auto then
toast(Who.l2(profile), Who.g(profile, profile.name .. Lx[728]))
end
end
function Bk.story_for(c)
local me=player_ped()
local function valid(p)
if not p or p==me or p==c.ped or not exists(p) then return false end
for _,member in pairs(companions) do
if member.ped==p then return false end
end
return true
end
local l=lucia2
local same=l and l.ped==c.ped
local story=partner_ped()
if valid(story) then
if same then l.old=story end
return story
end
if same and valid(l.old) then return l.old end
return nil
end
local function lucia2_tick(dt)
if Bk.h2 and Bk.h2.isolated then return end
if date and date.cab then return end
if Bk.embracing then return end
if date and date.holding then return end
Bk.l2_next=(Bk.l2_next or 3.0) - dt
if Bk.l2_next > 0.0 then return end
Bk.l2_next=3.0
local story=partner_ped()
if date == nil and Bk.touched_partner_slot and story ~= nil and exists(story) then
set_partner(story)
Bk.touched_partner_slot=false
vise.log("swipe: partner slot restored to story partner")
end
local l=lucia2
if l == nil then
if date ~= nil then
local c=companions[date.profile.id]
if c ~= nil and exists(c.ped) then
vise.log("swipe: lucia 2 was off on the date; on again")
lucia2_on(date.profile,true)
end
end
return
end
local c=companions[l.id]
if c ~= nil and exists(c.ped) then
l.misses=0
l.ped=c.ped
if not bad("buddy") then
guarded("buddy", function()
vise.native.call("PED::_SET_ENABLE_BUDDY_MODE", "h,b->", c.ped, true)
end)
end
if not bad("avoidradius") then
pcall(vise.native.call, "PED::_SET_PED_COLLISION_AVOIDANCE_RADIUS", "h,f32->", c.ped, 0.0)
end
local me=player_ped()
local story_near=false
story=Bk.story_for(c)
if story ~= nil and me ~= nil then
local okm, mx, my = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true)
local oko, ox, oy = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", story, true)
if okm and oko and type(mx) == "number" and type(ox) == "number" then
story_near=(mx - ox) * (mx - ox) + (my - oy) * (my - oy) < 25.0 * 25.0
end
end
if story_near then
if l.partner_set then
set_partner(story)
l.partner_set=false
Bk.touched_partner_slot=false
vise.log("swipe: story partner nearby (< 25 m); returned partner slot to story partner")
end
elseif l.partner_set and not bad("partnerped") then
set_partner(c.ped)
end
return
end
l.misses=(l.misses or 0) + 1
if l.misses >= 3 then
lucia2_off("she was gone 3 checks in a row")
end
end
local function dismiss(profile,keep)
if Bk.h2 and Bk.h2.p.id==profile.id then Bk.h2_stop("dismiss") end
if Bk.h2_offer and Bk.h2_offer.p.id==profile.id then Bk.h2_offer=nil end
if date and date.profile.id==profile.id and date.cab then Bk.cab_clear(date.cab) date.cab=nil end
if date ~= nil and date.profile.id == profile.id and date.holding then
date.holding=false
end
if lucia2 ~= nil and lucia2.id == profile.id then
lucia2_off("the date ended")
end
unmark(profile)
local c=companions[profile.id]
if c ~= nil then
local me=player_ped()
if me ~= nil and exists(c.ped) then
guarded("buddyadd", function()
vise.native.call("PED::_BUDDY_REMOVE_PED", "h,h->", c.ped, me)
vise.native.call("PED::_BUDDY_REMOVE_PED", "h,h->", me, c.ped)
end)
pcall(vise.native.call, "PED::_SET_PED_COLLISION_AVOIDANCE_RADIUS", "h,f32->", c.ped, 0.5)
pcall(vise.native.call, "PED::_SET_PED_KEEP_PARTNER_MOTION", "h,b->", c.ped, false)
pcall(vise.native.call, "ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", c.ped, false)
pcall(vise.native.call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", c.ped, false)
end
if not keep then director:release(c.ped) end
pcall(NpcDirector.clear_tasks,c.ped)
pcall(NpcDirector.set_ambient_wander,c.ped)
companions[profile.id] = nil
end
if date ~= nil and date.profile.id == profile.id then
date=nil
end
end
function Bk.end_date(p)
local c=companions[p.id]
local ped=c and c.ped
dismiss(p,true)
Bk.T.leave(p,ped)
end
Bk.ph={ phone = GameUI.phone,list = match_list,aff = affinity_of,has = function(id) return matches[id] end,
done=function(p) return Bk.chat_done(p.id) end,date = function() return date end }
function Bk.delete_ped(h) return director:delete(h) end
function Bk.start_date(profile,place)
date={ profile = profile,place = place,arrived = false,holding = false }
local c=companions[profile.id]
if c ~= nil and exists(c.ped) then
date.together=true
Bk.R.go(date)
spawn_companion(profile, "date", nil, function()
if date ~= nil and date.profile.id == profile.id then lucia2_on(profile,true) end
end)
text_me(profile, Lx[729] .. place.name .. "!")
else
date.waiting=true
Bk.R.begin(date)
end
end
function Bk.come_over(profile)
if date then return end
date={ profile = profile,place = nil,arrived = false,holding = false,invited=now }
text_me(profile,Lx[732])
local c=companions[profile.id]
if not c or not exists(c.ped) then
date.cab={phase="road",since=now}
return
end
spawn_companion(profile, "date", nil, function()
if date ~= nil and date.profile.id == profile.id then lucia2_on(profile,true) end
end)
end
do
local ARM_L,ARM_R = 3,4
local HAND_TAGS={ r = { 57005, "SKEL_R_Hand" }, l = { 18905, "SKEL_L_Hand" } }
local bone_cache={}
local function j32(str)
local h=vise.joaat(str)
if h < 0 then h += 4294967296 end
return h
end
local function hand_bone(ped,side)
local key=ped .. side
local v=bone_cache[key]
if v ~= nil then return v end
local tag,name = HAND_TAGS[side][1],HAND_TAGS[side][2]
local ok, idx = pcall(vise.native.call, "PED::GET_PED_BONE_INDEX", "h,i32->i32", ped, tag)
local how="tag"
if not ok or type(idx) ~= "number" or idx < 0 then
ok, idx = pcall(vise.native.call, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, j32(name))
how="name"
end
if not ok or type(idx) ~= "number" then idx = -1 end
bone_cache[key] = idx
log_once("bone_" .. side .. how, string.format("hand bone %s: index %d (by %s)", name, idx, how))
return idx
end
local function bone_by(ped,name)
local key=ped .. name
local v=bone_cache[key]
if v ~= nil then return v end
local ok, idx = pcall(vise.native.call, "ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", "h,u32->i32", ped, j32(name))
if not ok or type(idx) ~= "number" then idx = -1 end
bone_cache[key] = idx
log_once("bone_" .. name, string.format("bone %s: index %d", name, idx))
return idx
end
local function bone_first(ped,names)
for _,n in ipairs(names) do
local i=bone_by(ped,n)
if i >= 0 then return i end
end
return -1
end
local function arm_to(ped,part,target,bone)
if bone < 0 then return end
guarded("ik", function()
vise.native.call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->",
ped,part,target,bone,0.0,0.0,0.0,0,200,300)
end)
end
local function look_at(ped,target,ms)
guarded("look", function()
vise.native.call("TASK::TASK_LOOK_AT_ENTITY", "h,h,i32,i32,i32->", ped, target, ms, 0, 2)
end)
end
local KISS_DICTS={
{ dict = "mp_ped_interaction", her = "kisses_guy_b", me = "kisses_guy_a", hug_her = "hugs_guy_b", hug_me = "hugs_guy_a" },
{ dict = "anim@mp_player_intcelebrationfemale@blow_kiss", her = "blow_kiss" },
{ dict = "anim@mp_player_intcelebrationmale@blow_kiss", me = "blow_kiss" },
{ dict = "mini@hookers_sp", her = "idle_reject" },
{ dict = "scripted@contact_interaction@ci_kiss", her = "kiss_lucia", me = "kiss_jason" },
{ dict = "scripted@contact_interaction@kiss", her = "kiss_lucia", me = "kiss_jason" },
{ dict = "scripted@partner@kiss", her = "kiss_lucia", me = "kiss_jason" },
{ dict = "scripted@contact_interaction@ci_partner_kiss", her = "kiss_lucia", me = "kiss_jason" },
{ dict = "scripted@contact_interaction@ci_partner_hug", hug_her = "hug_lucia", hug_me = "hug_jason" },
{ dict = "scripted@contact_interaction@ci_affection", her = "kiss_lucia", me = "kiss_jason", hug_her = "hug_lucia", hug_me = "hug_jason" },
{ dict = "scripted@contact_interaction@ci_buddy_hug", hug_her = "hug_lucia", hug_me = "hug_jason" },
{ dict = "scripted@contact_interaction@ci_buddy_kiss", her = "kiss_lucia", me = "kiss_jason" },
{ dict = "scripted@buddy@affection", her = "kiss_lucia", me = "kiss_jason", hug_her = "hug_lucia", hug_me = "hug_jason" },
}
local kiss_found=nil
local kiss_probed=false
local function probe_kiss()
if kiss_probed then return kiss_found end
kiss_probed=true
local seen={}
for _,k in ipairs(KISS_DICTS) do
local ok, e = pcall(vise.native.call, "STREAMING::DOES_ANIM_DICT_EXIST", "u32->b", j32(k.dict))
if ok and e == true then
table.insert(seen,k.dict)
if kiss_found == nil then kiss_found = k end
end
end
vise.log("swipe: kiss/hug clips: " .. (if #seen > 0 then "found " .. table.concat(seen, ", ")
else "none of the " .. #KISS_DICTS .. " known names exist in this game; using the close-up kiss"))
return kiss_found
end
local function anim_params(dict,clip,dur,flags)
local p=buffer.create(0x200)
buffer.writeu32(p,0x08,dict)
buffer.writeu32(p,0x0C,clip)
buffer.writef32(p,0x10,0.0)
buffer.writef32(p,0x14,1.0)
buffer.writef32(p,0x18,1.0)
buffer.writef32(p,0x20,0.25)
buffer.writef32(p,0x24,0.25)
buffer.writei32(p,0x28,dur)
buffer.writeu32(p,0x38,flags)
buffer.writef32(p,0x50,0.25)
return p
end
local function play_pair(k,her_clip,me_clip,ped,me)
if k == nil or (her_clip == nil and me_clip == nil) then return false end
local dh=j32(k.dict)
pcall(vise.native.call, "STREAMING::REQUEST_ANIM_DICT", "u32->", dh)
local okl, loaded = pcall(vise.native.call, "STREAMING::HAS_ANIM_DICT_LOADED", "u32->b", dh)
if not okl or loaded ~= true then return false end
guarded("anim", function()
if her_clip ~= nil then
vise.native.call("TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", ped, anim_params(dh, j32(her_clip), -1, 2))
end
if me_clip ~= nil then
vise.native.call("TASK::PLAY_ENTITY_SCRIPTED_ANIM", "h,buf->", me, anim_params(dh, j32(me_clip), -1, 2))
end
end)
return true
end
local function playing(ped,k,clip)
if clip == nil then return false end
local ok, p = pcall(vise.native.call, "ENTITY::IS_ENTITY_PLAYING_ANIM", "h,u32,u32,i32->b", ped, j32(k.dict), j32(clip), 3)
return ok and p == true
end
Bk.ARM_L,Bk.ARM_R = ARM_L,ARM_R
Bk.j32,Bk.hand_bone,Bk.arm_to,Bk.look_at,Bk.bone_by = j32,hand_bone,arm_to,look_at,bone_by
Bk.bone_first=bone_first
Bk.probe_kiss,Bk.play_pair,Bk.playing = probe_kiss,play_pair,playing
end
local hold_pace=0
local hold_next=0.0
local body={ kiss_until = 0.0,hug_until = 0.0,kiss_ped = nil,walking_fast = false,moving = false }
function Bk.coords(ped)
local ok, x, y, z = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
if ok and type(x) == "number" then return x, y, z end
return nil
end
function Bk.control(on)
Bk.locked=not on
end
function Bk.heading(ped)
local ok, h = pcall(vise.native.call, "ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
if ok and type(h) == "number" then return h end
return nil
end
function Bk.forward(ped)
local ok, x, y = pcall(vise.native.call, "ENTITY::GET_ENTITY_FORWARD_VECTOR", "h->v3", ped)
if ok and type(x) == "number" then
local l=math.sqrt(x * x + y * y)
if l > 0.01 then return x / l,y / l end
end
return nil
end
function Bk.head_pos(ped)
local x, y, z = Bk.bone_pos(ped, "SKEL_Head")
if x ~= nil then return x,y,z end
x, y, z = Bk.bone_pos(ped, "SKEL_Neck_1")
if x ~= nil then return x,y,z + 0.09 end
x, y, z = Bk.bone_pos(ped, "SKEL_L_UpperArm")
if x ~= nil then return x,y,z + 0.21 end
return nil
end
function Bk.task_ids(ped)
local set={}
for id = 0,520 do
local ok, on = pcall(vise.native.call, "TASK::GET_IS_TASK_ACTIVE", "h,i32->b", ped, id)
if ok and on == true then set[id] = true end
end
return set
end
Bk.TASK_NOISE={ [14] = true,[16] = true,[19] = true,[46] = true,[137] = true,[199] = true,
[201] = true,[214] = true,[218] = true,[221] = true,[222] = true,[238] = true,
[242] = true,[251] = true,[255] = true,[267] = true,[280] = true,[298] = true,
[354] = true,[355] = true,[430] = true }
function Bk.task_new(base,cur)
local out={}
for id in pairs(cur) do
if (base == nil or not base[id]) and not Bk.TASK_NOISE[id] then table.insert(out,id) end
end
table.sort(out)
return out
end
function Bk.any_task(ped,ids)
for _,id in ipairs(ids) do
local ok, on = pcall(vise.native.call, "TASK::GET_IS_TASK_ACTIVE", "h,i32->b", ped, id)
if ok and on == true then return true end
end
return false
end
function Bk.embrace_cancel(why)
local a=Bk.aff
Bk.aff=nil
body.kiss_until=0.0
body.hug_until=0.0
body.kiss_ped=nil
if Bk.locked then Bk.control(true) end
Bk.embracing=false
if a == nil then return end
if why=="native finished" or why=="finished" or why=="native timeout" then
if a.orig_kind=="dance" and a.paired and a.phase=="native_play" and now-a.phase_t0>=0.6 then
local _,x,y=my_pos()
local club=false
for _,v in ipairs(PLACES) do
if v.club and x and (x-v.x)^2+(y-v.y)^2<=30^2 then club=true end
end
Bk.reward(a.profile,if club then "club" else "dance",if club then 40 else 25,if club then Lx[733] else Lx[734])
elseif a.orig_kind~="dance" and not a.home2 then
Bk.reward(a.profile,"heart",25,Lx[735])
if why~="native timeout" and date and date.profile.id==a.profile.id and date.home and date.atHome and not Bk.h2 then
Bk.h2_arm(a.profile)
end
end
end
if a.native_used then Bk.cool_until = now + Bk.COOLDOWN end
if a.native_used and exists(a.me) then
pcall(vise.native.call, "PED::_SET_PARTNER_PED_TARGET", "h,h,b->b", a.me, a.me, false)
end
if exists(a.ped) then
pcall(vise.native.call, "PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO", "h->", a.ped)
if a.phase and a.phase ~= "retreat" and a.phase ~= "native_play" then
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", a.ped, false)
end
if date ~= nil and date.profile.id == a.profile.id then
Bk.block_target(a.ped,true)
end
end
vise.log("swipe: affection pose " .. tostring(a.kind) .. " " .. tostring(why))
if not a.home2 and why ~= "unload" and date ~= nil and date.profile.id == a.profile.id and exists(a.ped) then
if date.holding then
hold_pace=0
Bk.parked=false
Bk.side_task_t=0.0
Bk.walkTried=false
Bk.walkRetry=now + 0.8
else
bring_along(a.ped)
end
end
end
Bk.PICK_BASE=0x53800000
Bk.PICK_ENTRY=1
Bk.PICK_CARINHO=0x53E00101
function Bk.pick_for(kind)
if kind == "dance" then return Bk.PICK_BASE + Bk.PICK_ENTRY * 256 + 1 end
return Bk.PICK_CARINHO
end
function Bk.partner_req(me,ped,pick)
if pick ~= nil and Bk.pick_i32 ~= false then
local ok, r = pcall(vise.native.call, "PED::_SET_PARTNER_PED_TARGET", "h,h,i32->b", me, ped, pick)
if ok then
Bk.pick_i32=true
return r
end
Bk.pick_i32=false
vise.log("swipe: partner item pick refused (" .. tostring(r) .. "); the game picks")
end
return vise.native.call("PED::_SET_PARTNER_PED_TARGET", "h,h,b->b", me, ped, true)
end
Bk.COOLDOWN=3.0
Bk.cool_until=0.0
Bk.pending=nil
Bk.busy_at=0.0
Bk.busy_last=false
function Bk.partner_busy(me,ped)
if now < Bk.busy_at then return Bk.busy_last end
Bk.busy_at=now + 0.25
local busy=false
for _,t in ipairs({ 459,163,164 }) do
local ok, r = pcall(vise.native.call, "TASK::GET_IS_TASK_ACTIVE", "h,i32->b", me, t)
if ok and r == true then busy = true break end
end
if not busy then
for _,t in ipairs({ 460,163,164 }) do
local ok, r = pcall(vise.native.call, "TASK::GET_IS_TASK_ACTIVE", "h,i32->b", ped, t)
if ok and r == true then busy = true break end
end
end
Bk.busy_last=busy
return busy
end
function Bk.pending_tick()
local p=Bk.pending
if p == nil or Bk.embracing or Bk.aff ~= nil or Bk.h2 ~= nil then return end
if now < Bk.cool_until then return end
if now - p.t > 10.0 or not exists(p.ped) or not exists(p.me)
or date == nil or date.profile.id ~= p.profile.id then
Bk.pending=nil
vise.log("swipe: affection waiting carinho dropped (too long, date over or ped gone)")
if p.kind == "dance" and date and exists(p.ped) then toast("Swipe",Lx[737]) end
return
end
if Bk.partner_busy(p.me,p.ped) then
if Bk.stuck and now - p.t > 1.5 then
Bk.stuck=nil
vise.log("swipe: affection the last carinho is stuck: letting both go")
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", p.me, false)
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", p.ped, false)
end
return
end
Bk.stuck=nil
Bk.pending=nil
Bk.embrace(p.ped,p.me,p.kind,p.profile,p.msg,p.retry)
end
function Bk.embrace(ped,me,kind,profile,msg,retry)
if Bk.embracing or Bk.aff ~= nil then return end
if now < Bk.cool_until or Bk.partner_busy(me,ped) then
if Bk.pending == nil then
vise.log(string.format("swipe: affection %s waits for the last carinho to end (%.1f s left)",
kind,math.max(0.0,Bk.cool_until - now)))
end
Bk.pending={ ped = ped,me = me,kind = kind,profile = profile,msg = msg,retry = retry,t = now }
return
end
local orig_kind=kind
local pick=Bk.pick_for(kind)
local mx,my,mz = Bk.coords(me)
local hx,hy,hz = Bk.coords(ped)
if mx == nil or hx == nil then return end
local dx,dy = hx - mx,hy - my
local d=math.sqrt(dx * dx + dy * dy)
if d > 3.2 or math.abs(hz - mz) > 1.0 then return end
local kdict=Bk.probe_kiss()
if date and date.holding then
Bk.side_release(ped)
else
Bk.walk_end("affection")
end
Bk.embracing=true
Bk.unlock_at=now + 11.0
pcall(function()
local g=Helpers.get_ped_group_index(me)
if g then Helpers.set_ped_as_group_member(ped,g) end
end)
local nat_ok,nat_ret = false,false
if not bad("partnerEmbrace") then
Bk.block_target(ped,false)
nat_ok, nat_ret = guarded("partnerEmbrace", function()
return Bk.partner_req(me,ped,pick)
end)
end
local _,_,mhead = Bk.head_pos(me)
local _,_,hhead = Bk.head_pos(ped)
local dh=if mhead and hhead then math.abs(mhead - hhead) else 0.0
local gap=if kind == "hug" then math.clamp(0.285 + dh * 0.05, 0.275, 0.310)
else math.clamp(0.285 - dh * 0.03,0.270,0.295)
local lat=if kind == "hug" then 0.070 else 0.025
if nat_ok and nat_ret == true then
Bk.aff={
ped=ped,me = me,kind = kind,profile = profile,msg = msg,
phase="native_wait", t0 = now, phase_t0 = now, step_sent = false,
gap=gap,base_gap = gap,lat = lat,dh = dh,kdict = kdict,
native_used=true,pick = pick,orig_kind = orig_kind,retried = retry == true,
}
vise.log(string.format("swipe: affection %s native Lucia/Jason embrace requested (code 0x%08X, d=%.2f m)",
kind,pick,d))
return
end
if date ~= nil and date.profile.id == profile.id then
Bk.block_target(ped,true)
end
if Bk.h2 then Bk.embracing=false return end
if kind=="dance" then
Bk.embracing=false
toast("Swipe",Lx[736])
return
end
Bk.control(false)
pcall(vise.native.call, "PED::_SET_PED_COLLISION_AVOIDANCE_RADIUS", "h,f32->", ped, 0.0)
pcall(vise.native.call, "TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", me, ped, 1200)
guarded("follow", function()
vise.native.call("TASK::CLEAR_PED_TASKS", "h,b->", ped, false)
end)
Bk.aff={
ped=ped,me = me,kind = kind,profile = profile,msg = msg,
phase="approach", t0 = now, phase_t0 = now, step_sent = false,
gap=gap,base_gap = gap,lat = lat,dh = dh,kdict = kdict,
native_used=false,orig_kind=orig_kind,
}
vise.log(string.format("swipe: affection %s approach started (d=%.2f m, dh=%.3f m, gap=%.2f m, native_ret=%s)",
kind,d,dh,gap,tostring(nat_ret)))
end
function Bk.embrace_tick()
local a=Bk.aff
if a == nil then
Bk.pending_tick()
return
end
if not exists(a.ped) or not exists(a.me) then
Bk.embrace_cancel("aborted (ped gone)")
return
end
local elapsed=now - a.phase_t0
if a.phase == "native_wait" then
if a.base_me == nil then
a.base_me=Bk.task_ids(a.me)
a.base_her=Bk.task_ids(a.ped)
end
local ok459, t459 = pcall(vise.native.call, "TASK::GET_IS_TASK_ACTIVE", "h,i32->b", a.me, 459)
local ok460, t460 = pcall(vise.native.call, "TASK::GET_IS_TASK_ACTIVE", "h,i32->b", a.ped, 460)
local started=(ok459 and t459 == true) or (ok460 and t460 == true)
if a.orig_kind~="dance" and not started and now >= (a.diff_at or (a.phase_t0 + 0.5)) then
a.diff_at=now + 0.5
local new_me=Bk.task_new(a.base_me,Bk.task_ids(a.me))
local new_her=Bk.task_new(a.base_her,Bk.task_ids(a.ped))
if #new_me > 0 and #new_her > 0 then
started=true
a.watch_me,a.watch_her = new_me,new_her
end
if #new_me > 0 or #new_her > 0 then
vise.log(string.format("swipe: affection wait t=%.1f new tasks you=[%s] her=[%s]", elapsed,
table.concat(new_me, ","), table.concat(new_her, ",")))
end
end
if a.orig_kind=="dance" then
started=ok459 and t459==true and ok460 and t460==true
a.paired=started
end
if started then
a.phase="native_play"
a.phase_t0=now
vise.log(string.format("swipe: affection native %s ACTIVE (task459=%s task460=%s)",a.orig_kind,
tostring(ok459 and t459),tostring(ok460 and t460)))
if not a.home2 then text_me(a.profile, a.msg) Bk.buzz("kiss") Bk.kissed(a) end
return
end
if now >= (a.native_retry or (a.phase_t0 + 0.4)) and elapsed < 3.6 then
a.native_retry=now + 0.4
pcall(Bk.partner_req,a.me,a.ped,a.pick)
end
if elapsed >= 4.0 and not a.retried then
vise.log("swipe: affection native embrace did not start within 4s; asking again after the pause")
local p={ ped = a.ped,me = a.me,kind = a.orig_kind or a.kind,profile = a.profile,
msg=a.msg,retry = true,t = now }
Bk.embrace_cancel("native retry")
Bk.pending=p
return
end
if elapsed >= 4.0 and a.orig_kind=="dance" then
Bk.embrace_cancel("dance unavailable")
toast("Swipe",Lx[737])
return
end
if a.home2 then
if elapsed>=4 then Bk.embrace_cancel("home2 native unavailable") end
return
end
if elapsed >= 4.0 then
vise.log("swipe: affection native embrace did not start; falling back to IK")
pcall(vise.native.call, "PED::_SET_PARTNER_PED_TARGET", "h,h,b->b", a.me, a.me, false)
if date ~= nil and date.profile.id == a.profile.id then
Bk.block_target(a.ped,true)
end
a.native_used=false
a.phase="approach"
a.phase_t0=now
a.step_sent=false
Bk.control(false)
pcall(vise.native.call, "PED::_SET_PED_COLLISION_AVOIDANCE_RADIUS", "h,f32->", a.ped, 0.0)
pcall(vise.native.call, "TASK::TASK_TURN_PED_TO_FACE_ENTITY", "h,h,i32->", a.me, a.ped, 1200)
guarded("follow", function()
vise.native.call("TASK::CLEAR_PED_TASKS", "h,b->", a.ped, false)
end)
end
return
elseif a.phase == "native_play" then
local ok459, t459 = pcall(vise.native.call, "TASK::GET_IS_TASK_ACTIVE", "h,i32->b", a.me, 459)
local ok460, t460 = pcall(vise.native.call, "TASK::GET_IS_TASK_ACTIVE", "h,i32->b", a.ped, 460)
local running=(ok459 and t459 == true) or (ok460 and t460 == true)
if not running and a.watch_me then
running=Bk.any_task(a.me,a.watch_me) or Bk.any_task(a.ped,a.watch_her)
end
if running and elapsed>=10.0 then
Bk.embrace_cancel("native timeout")
Bk.stuck=true
elseif elapsed >= 0.60 and not running then
Bk.embrace_cancel("native finished")
end
return
end
guarded("paircollision", function()
vise.native.call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", a.ped, a.me, true)
vise.native.call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", a.me, a.ped, true)
end)
if now - a.t0 > 0.35 then
local okk, kb = pcall(vise.input.just_pressed, "BACKSPACE")
local okp, pb = pcall(vise.input.pad_just_pressed, "B")
if (okk and kb == true) or (okp and pb == true) then
Bk.embrace_cancel("cancelled by user")
return
end
end
local mx,my,mz = Bk.coords(a.me)
local hx,hy,hz = Bk.coords(a.ped)
if mx == nil or hx == nil or math.abs(hz - mz) > 1.0 then
Bk.embrace_cancel("aborted (position)")
return
end
local fx,fy = Bk.forward(a.me)
if fx == nil then fx,fy = 0.0,1.0 end
local offset=a.lat or (if a.kind == "hug" then 0.085 else 0.032)
local sx,sy = mx + fx * a.gap + fy * offset,my + fy * a.gap - fx * offset
if a.phase == "approach" then
if not a.step_sent and elapsed >= 0.15 then
a.step_sent=true
guarded("follow", function()
vise.native.call("TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY", "h,h,f32,f32,f32,f32,i32,f32,b->",
a.ped,a.me,offset,a.gap,0.0,1.35,3600,0.05,false)
end)
end
local err=math.sqrt((hx - sx) * (hx - sx) + (hy - sy) * (hy - sy))
if (elapsed >= 0.55 and err <= 0.28) or elapsed >= 3.6 then
if err < 1.55 then
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", a.me, false)
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", a.ped, false)
pcall(vise.native.call, "TASK::TASK_STAND_STILL", "h,i32->", a.ped, 4200)
pcall(vise.native.call, "PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", a.ped, 0.0)
pcall(vise.native.call, "TASK::SET_PED_DESIRED_MOVE_BLEND_RATIO", "h,f32->", a.ped, 0.0)
pcall(vise.native.call, "PED::SET_PED_CAN_ARM_IK", "h,b->", a.me, true)
pcall(vise.native.call, "PED::SET_PED_CAN_ARM_IK", "h,b->", a.ped, true)
pcall(vise.native.call, "PED::SET_PED_CAN_HEAD_IK", "h,b->", a.me, true)
pcall(vise.native.call, "PED::SET_PED_CAN_HEAD_IK", "h,b->", a.ped, true)
pcall(vise.native.call, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->",
a.ped,sx,sy,hz,false,false,false,0.0)
local mh=Bk.heading(a.me)
if mh ~= nil then
local her_h=(mh + math.pi) % (2 * math.pi)
pcall(vise.native.call, "ENTITY::SET_ENTITY_HEADING", "h,f32->", a.ped, her_h)
end
if a.kdict ~= nil then
local hclip=if a.kind == "kiss" then a.kdict.her else a.kdict.hug_her
local mclip=if a.kind == "kiss" then a.kdict.me else a.kdict.hug_me
Bk.play_pair(a.kdict,hclip,mclip,a.ped,a.me)
end
a.phase="contact"
a.phase_t0=now
if a.kind == "hug" then body.hug_until = now + 3.6 else body.kiss_until = now + 3.6 end
body.kiss_ped=a.ped
body.pose_start,body.shorter,body.kiss_report = now,nil,nil
body.aff_kind=a.kind
body.bones,body.ik_flags,body.ik_swapped = nil,4,false
vise.log(string.format("swipe: affection pose %s started (dh=%.3f m, gap=%.2f m)", a.kind, a.dh, a.gap))
if not a.home2 then text_me(a.profile, a.msg) Bk.buzz("kiss") Bk.kissed(a) end
else
Bk.embrace_cancel("skipped (partner did not reach)")
end
end
elseif a.phase == "contact" then
pcall(vise.native.call, "PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", a.ped, 0.0)
pcall(vise.native.call, "TASK::SET_PED_DESIRED_MOVE_BLEND_RATIO", "h,f32->", a.ped, 0.0)
if a.kind == "kiss" or a.kind == "affection" then
local bg=a.base_gap or 0.285
local target_gap=bg
if elapsed >= 0.40 and elapsed < 2.90 then
local tin=math.clamp((elapsed - 0.40) / 0.45,0.0,1.0)
target_gap=bg * (1.0 - tin) + 0.240 * tin
elseif elapsed >= 2.90 then
local tout=math.clamp((elapsed - 2.90) / 0.55,0.0,1.0)
target_gap=0.240 * (1.0 - tout) + (bg + 0.025) * tout
end
local mhx,mhy = Bk.head_pos(a.me)
local hhx,hhy = Bk.head_pos(a.ped)
if mhx and hhx and elapsed >= 0.50 and elapsed < 2.85 then
local hxy=math.sqrt((mhx - hhx) * (mhx - hhx) + (mhy - hhy) * (mhy - hhy))
if hxy < 0.135 then target_gap = math.max(target_gap,a.gap + 0.004) end
end
a.gap=a.gap + (target_gap - a.gap) * 0.25
sx,sy = mx + fx * a.gap + fy * offset,my + fy * a.gap - fx * offset
end
local cerr=math.sqrt((hx - sx) * (hx - sx) + (hy - sy) * (hy - sy))
if cerr > 0.012 and cerr < 0.85 then
local nx=hx + (sx - hx) * 0.40
local ny=hy + (sy - hy) * 0.40
pcall(vise.native.call, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->",
a.ped,nx,ny,hz,false,false,false,0.0)
end
local mh=Bk.heading(a.me)
if mh ~= nil then
local her_h=(mh + math.pi) % (2 * math.pi)
pcall(vise.native.call, "ENTITY::SET_ENTITY_HEADING", "h,f32->", a.ped, her_h)
end
if elapsed >= 3.6 then
a.phase="retreat"
a.phase_t0=now
body.kiss_until=0.0
body.hug_until=0.0
pcall(vise.native.call, "PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO", "h->", a.ped)
end
elseif a.phase == "retreat" then
if elapsed >= 0.55 then
Bk.embrace_cancel("finished")
end
end
end
local function follow_beside(ped,me,pace)
guarded("follow", function()
vise.native.call("TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY", "h,h,f32,f32,f32,f32,i32,f32,b->",
ped,me,0.62 * (Bk.hold_side or 1),0.0,0.0,pace,30000,0.3,true)
end)
end
local function hold_hands(ped,me,on)
if on then
hold_pace=1
hold_next=0.5
Bk.grip,Bk.grip_logged = nil,false
Bk.side_task_t=0.0
Bk.still_time=0
else
hold_pace=0
Bk.side_release(ped)
if not Bk.embracing then bring_along(ped) end
end
end
local function in_vehicle(ped)
local ok, v = pcall(vise.native.call, "PED::IS_PED_IN_ANY_VEHICLE", "h,b->b", ped, false)
return ok and v == true
end
function Bk.mbr_for(v)
if v <= 1.6 then return v / 1.6 end
if v <= 1.88 then return 1.0 + (v - 1.6) * (0.15 / 0.28) end
return math.min(1.58,1.15 + v - 1.88)
end
function Bk.pace_me(on)
local me=player_ped()
if on then
if me == nil or bad("pace") then return end
Bk.pace_t=(Bk.pace_t or 0.0) - (Bk.last_dt or 0.03)
if Bk.paced and Bk.pace_t > 0.0 then return end
Bk.pace_t=1.0
guarded("pace", function()
vise.native.call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", me, 1.0)
vise.native.call("PLAYER::_SET_SCRIPTED_PLAYER_MOVE_SPEED_MULTIPLIER", "f32,b->", 0.80, true)
end)
if not Bk.paced then vise.log("swipe: hand in hand: you walk (no jog or sprint), 0.80 of your pace") end
Bk.paced=true
Bk.paced_ped=me
elseif Bk.paced then
Bk.paced=false
local p=Bk.paced_ped or me
Bk.paced_ped=nil
if p ~= nil and exists(p) then pcall(vise.native.call, "PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO", "h->", p) end
pcall(vise.native.call, "PLAYER::_RESET_SCRIPTED_PLAYER_MOVE_SPEED_MULTIPLIER", "->")
vise.log("swipe: hand in hand over: your pace is yours again")
end
end
function Bk.side_release(ped)
Bk.walk_end("release")
Bk.walkTried,Bk.walkRetry = false,nil
ped=ped or Bk.side_ped
Bk.side_ok=false
Bk.hold_side=nil
Bk.parked,Bk.still_time = false,0
Bk.lost_time,Bk.repath_at,Bk.recovering = 0,0,false
Bk.side_mbr=nil
Bk.grip=nil
if Bk.side_active then
Bk.side_active=false
if ped ~= nil and exists(ped) then
pcall(vise.native.call, "PED::_CLEAR_PED_MIN_MOVE_BLEND_RATIO", "h->", ped)
pcall(vise.native.call, "PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO", "h->", ped)
pcall(vise.native.call, "PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", ped, 1.0)
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", ped, false)
end
end
Bk.side_ped=nil
Bk.pace_me(false)
end
function Bk.side_tick(dt)
if date == nil or not date.holding then
if Bk.side_active or Bk.paced or Bk.hold_side ~= nil then Bk.side_release(nil) end
return
end
if Bk.embracing then return end
local c=companions[date.profile.id]
local me=player_ped()
if c == nil or me == nil or not exists(c.ped) or in_vehicle(me) then Bk.side_ok = false return end
local mx,my,mz = Bk.coords(me)
local hx,hy,hz = Bk.coords(c.ped)
if mx == nil or hx == nil then return end
local h=Bk.heading(me)
local fx,fy = Bk.forward(me)
local oks, sp = pcall(vise.native.call, "ENTITY::GET_ENTITY_SPEED", "h->f32", me)
if h == nil or fx == nil then return end
sp=if oks and type(sp) == "number" then sp else 0.0
if Bk.hold_side == nil then
local sd=(hx - mx) * fy - (hy - my) * fx
Bk.hold_side=if sd >= 0 then 1 else -1
end
Bk.still_time=if sp < 0.16 then (Bk.still_time or 0) + dt else 0
local stopped=Bk.still_time >= 0.18 or (not Bk.side_active and sp < 0.16)
if stopped and not Bk.parked then
local lateral=(hx - mx) * fy - (hy - my) * fx
if math.abs(lateral) > 0.32 then Bk.hold_side = if lateral > 0 then 1 else -1 end
end
local sg=Bk.hold_side
local rx,ry = fy * sg,-fx * sg
local tx,ty = mx + rx * 0.62 - fx * 0.03,my + ry * 0.62 - fy * 0.03
local ex,ey = tx - hx,ty - hy
local e=math.sqrt(ex * ex + ey * ey)
local okl, sl = pcall(vise.native.call, "ENTITY::GET_ENTITY_SPEED", "h->f32", c.ped)
sl=if okl and type(sl) == "number" then sl else 0.0
local side_along=(hx - mx) * fx + (hy - my) * fy
local side_across=((hx - mx) * fy - (hy - my) * fx) * sg
if side_across >= 0.42 and side_across <= 1.15 and math.abs(side_along) <= 0.45 and math.abs(hz - mz) < 0.6 then
guarded("paircollision", function()
vise.native.call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", c.ped, me, true)
vise.native.call("ENTITY::SET_ENTITY_NO_COLLISION_ENTITY", "h,h,b->", me, c.ped, true)
end)
end
if Bk.parked then
local drift=(mx-Bk.parkX)^2 + (my-Bk.parkY)^2
if sp < 0.42 and drift < 0.16^2 and e < 0.65 and math.abs(mz-hz) < 0.45 then
if Bk.nativeWalk then
pcall(vise.native.call, "PED::_CLEAR_PED_MIN_MOVE_BLEND_RATIO","h->",c.ped)
pcall(vise.native.call, "PED::SET_PED_MAX_MOVE_BLEND_RATIO","h,f32->",c.ped,0.0)
pcall(vise.native.call, "TASK::SET_PED_DESIRED_MOVE_BLEND_RATIO","h,f32->",c.ped,0.0)
if sp < 0.08 and e > 0.10 and math.abs(mz - hz) < 0.30 then
local nx=hx + (tx - hx) * 0.25
local ny=hy + (ty - hy) * 0.25
pcall(vise.native.call, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->",
c.ped,nx,ny,hz,false,false,false,0.0)
pcall(vise.native.call, "ENTITY::SET_ENTITY_HEADING","h,f32->",c.ped,h)
elseif sl > 0.12 and e > 0.055 then
pcall(vise.native.call, "ENTITY::SET_ENTITY_HEADING","h,f32->",c.ped,h)
end
elseif sl > 0.22 and now >= Bk.stopAgain then
Bk.stopAgain=now + 1.0
pcall(vise.native.call, "TASK::TASK_STAND_STILL", "h,i32->", c.ped, -1)
end
return
end
pcall(vise.native.call, "PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO", "h->", c.ped)
Bk.parked=false
Bk.side_task_t=0
Bk.side_mbr=nil
end
if e > (if Bk.recovering then 1.25 else 2.3) then
if not Bk.recovering then
Bk.recovering=true
body.renew=0
Bk.side_ok=false
Bk.grip=nil
vise.log(string.format("swipe: free follow at %.2f m error", e))
pcall(vise.native.call, "PED::_CLEAR_PED_MIN_MOVE_BLEND_RATIO", "h->", c.ped)
pcall(vise.native.call, "PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO", "h->", c.ped)
Bk.side_mbr=nil
end
return
end
Bk.recovering=false
if not Bk.side_ok then Bk.side_task_t = 0.0 end
Bk.side_ok=true
if not Bk.side_active then
Bk.side_active=true
Bk.side_n,Bk.side_log = 0,0
Bk.side_ped=c.ped
Bk.side_task_t=0.0
pcall(vise.native.call, "PED::SET_PED_MOVE_RATE_OVERRIDE", "h,f32->", c.ped, 1.0)
end
Bk.pace_me(true)
if stopped and e <= 0.42 and math.abs(mz - hz) < 0.30 then
Bk.parked=true
Bk.parkX,Bk.parkY,Bk.stopAgain = mx,my,now + 0.6
Bk.side_lead=false
Bk.grip=nil
pcall(vise.native.call, "PED::_CLEAR_PED_MIN_MOVE_BLEND_RATIO", "h->", c.ped)
pcall(vise.native.call, "PED::_CLEAR_PED_MAX_MOVE_BLEND_RATIO", "h->", c.ped)
if not Bk.nativeWalk then
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", c.ped, false)
if e > 0.06 then
pcall(vise.native.call, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->",
c.ped,tx,ty,hz,false,false,false,0.0)
end
pcall(vise.native.call, "ENTITY::SET_ENTITY_HEADING", "h,f32->", c.ped, h)
end
pcall(vise.native.call, "PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", c.ped, 0.0)
vise.log(string.format("swipe: [%s] standing beside you, last step %.2f m", tostring(date.profile.id), e))
return
end
local face=Bk.heading(c.ped)
local lost=sp > 0.7 and e > 1.35 and (sl < 0.45 or (face and math.cos(face - h) < 0.2))
Bk.lost_time=if lost then (Bk.lost_time or 0) + dt else 0
if Bk.lost_time > 0.55 and now >= (Bk.repath_at or 0) then
Bk.side_task_t,Bk.lost_time,Bk.repath_at = 0,0,now + 2.5
Bk.side_mbr=nil
vise.log(string.format("swipe: replan walk at %.2f m error", e))
end
if sl < 0.15 and e > 0.6 and not lost then
Bk.side_stall=(Bk.side_stall or 0.0) + dt
else
Bk.side_stall=0.0
end
Bk.side_task_t=(Bk.side_task_t or 0.0) - dt
local moving=if Bk.side_lead then sp > 0.16 else sp > 0.22
if moving ~= Bk.side_lead then
Bk.lead_time=(Bk.lead_time or 0) + dt
else
Bk.lead_time=0
end
local native_converse=Bk.nativeWalk ~= nil and (Bk.nativeWalk.task221 or Bk.nativeWalk.task222 or now-Bk.nativeWalk.start < 0.65) and e < 1.35
if not native_converse and (Bk.side_task_t <= 0.0 or Bk.side_stall > 1.0 or Bk.lead_time > 0.35) then
Bk.side_lead=moving
Bk.lead_time=0
Bk.side_task_t=28.0
Bk.side_stall=0.0
guarded("follow", function()
vise.native.call("TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY", "h,h,f32,f32,f32,f32,i32,f32,b->",
c.ped,me,0.62 * sg,(if moving then 0.85 else -0.03),0.0,1.6,30000,0.1,true)
end)
end
local a=ex * fx + ey * fy
local steer=0
if face and sp > 0.22 and e < 1.75 and math.abs(hz - mz) < 0.45 then
local rightError=ex * fy - ey * fx
local look=math.max(0.48,sp * 0.52 + math.max(a,0))
local correction=math.clamp(math.atan(rightError / look),-0.82,0.82)
local target=h - correction
local delta=(target - face + math.pi) % (2 * math.pi) - math.pi
local step=math.min(dt,0.08) * 3.8
steer=math.clamp(delta * (1 - math.exp(-dt * 14)),-step,step)
if math.abs(delta) > 0.035 then
pcall(vise.native.call, "ENTITY::SET_ENTITY_HEADING", "h,f32->", c.ped, (face + steer) % (2 * math.pi))
end
end
local v
if sp < 0.3 then
v=if e < 0.3 then 0.0 else math.clamp(0.85 * e,0.35,1.25)
else
local cap=1.95 + math.clamp((a - 0.08) * 0.75,0,0.35)
local damping=math.clamp(0.25 * (sp - sl),-0.35,0.35)
local aligned=if face then math.cos(face - h) else 1.0
local lateral=(hx - mx) * rx + (hy - my) * ry
if aligned < 0.25 then
v=0.32
elseif lateral < 0.42 and a > 0 and a < 0.9 and sp > 0.75 then
v=math.min(1.10,sp * 0.65)
elseif aligned < 0.6 then
v=math.clamp(e,0.45,1.25)
else
v=math.clamp(sp + 1.05 * a + damping,0.0,cap)
end
end
guarded("sidembr", function()
local m=Bk.mbr_for(v)
local k=1.0 - math.exp(-dt * 6.0)
Bk.side_mbr=if Bk.side_mbr == nil then m else Bk.side_mbr + (m - Bk.side_mbr) * k
local sm=Bk.side_mbr
if v <= 0.0 then
vise.native.call("PED::_CLEAR_PED_MIN_MOVE_BLEND_RATIO", "h->", c.ped)
vise.native.call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", c.ped, if sp < 0.3 then 1.0 else 0.1)
else
vise.native.call("PED::SET_PED_MIN_MOVE_BLEND_RATIO", "h,f32->", c.ped, math.max(0.0, sm - 0.08))
vise.native.call("PED::SET_PED_MAX_MOVE_BLEND_RATIO", "h,f32->", c.ped, math.min(3.0, sm + 0.08))
vise.native.call("TASK::SET_PED_DESIRED_MOVE_BLEND_RATIO", "h,f32->", c.ped, sm)
end
end)
Bk.side_log=(Bk.side_log or 0.0) - dt
if Bk.side_log <= 0.0 and (Bk.side_n or 0) < 90 then
Bk.side_log=0.4
Bk.side_n=(Bk.side_n or 0) + 1
local vx,vy = hx - mx,hy - my
local hl=Bk.heading(c.ped)
local dh=if hl then math.deg(hl - h) else 0.0
dh=(dh + 540.0) % 360.0 - 180.0
vise.log(string.format("swipe: [%s] hand in hand: partner is %.2f m ahead, %.2f m to your right; speeds you %.2f her %.2f; heading diff %.0f deg; steer %.1f deg; her move blend %.2f (for %.2f m/s); hands %s",
tostring(date.profile.id), vx * fx + vy * fy, vx * fy - vy * fx, sp, sl, dh, math.deg(steer), Bk.side_mbr or -1, v, if Bk.grip_on and Bk.grip and Bk.grip.distance then string.format("IK distance %.2f signed lateral %.3f advance %.3f dz %.3f", Bk.grip.distance, Bk.grip.gap, Bk.grip.advance, Bk.grip.vertical) else "apart"))
end
end
local function hold_tick(dt)
if Bk.embracing then return end
if date == nil or not date.holding then return end
hold_next -= dt
if hold_next > 0.0 then return end
hold_next=0.5
local c=companions[date.profile.id]
local me=my_pos()
if c == nil or not exists(c.ped) or me == nil then
date.holding=false
return
end
if in_vehicle(me) then
date.holding=false
hold_hands(c.ped,me,false)
return
end
local oks, speed = pcall(vise.native.call, "ENTITY::GET_ENTITY_SPEED", "h->f32", me)
local pace=1
if oks and type(speed) == "number" then
if speed > 4.5 then pace = 3 elseif speed > 2.2 then pace = 2 end
body.moving=speed > 0.8
end
body.walking_fast=pace >= 3
body.renew=(body.renew or 0.0) - 0.5
if Bk.side_ok then
hold_pace=pace
return
end
if Bk.recovering then pace = 3 end
if pace ~= hold_pace or body.renew <= 0.0 then
hold_pace=pace
body.renew=if Bk.recovering then 8.0 else 3.0
follow_beside(c.ped,me,pace)
end
end
Bk.ZERO_H=string.rep("\0", 16)
function Bk.bone_pos(ped,name)
local tag=Bk.j32(name)
if tag >= 2147483648 then tag -= 4294967296 end
local ok, x, y, z = pcall(vise.native.call, "PED::GET_PED_BONE_COORDS", "h,i32,v3->v3", ped, tag, 0.0, 0.0, 0.0)
if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" and (x ~= 0 or y ~= 0) then
return x,y,z
end
return nil
end
function Bk.grip_anchor(ped,right)
local prefix=if right then "SKEL_R_" else "SKEL_L_"
local x,y,z = Bk.bone_pos(ped, prefix.."Hand")
if not x then return nil end
for _,suffix in ipairs({"Hand","Finger20","Finger10","Finger30","Finger00","Finger40"}) do
local name=prefix..suffix
local tag=Bk.j32(name)
if tag <= 0 or tag >= 2147483648 then continue end
local ok, idx = pcall(vise.native.call, "PED::GET_PED_BONE_INDEX", "h,i32->i32", ped, tag)
if not ok or type(idx) ~= "number" or idx <= 0 then continue end
local a,b,c = Bk.bone_pos(ped,name)
if not a then continue end
local dist=math.sqrt((a-x)^2+(b-y)^2+(c-z)^2)
if dist > 0.14 or (suffix ~= "Hand" and dist < 0.008) then continue end
vise.log(string.format("swipe: grip anchor %s tag %d index %d wrist %.3f",name,tag,idx,dist))
return tag
end
return nil
end
function Bk.grip_tick(me,her,mx,my,hx,hy)
local fx,fy = Bk.forward(me)
if fx == nil then return end
local vx,vy = hx - mx,hy - my
local along=vx * fx + vy * fy
local side=vx * fy - vy * fx
local sg=Bk.hold_side or (if side >= 0 then 1 else -1)
local my_arm=if sg > 0 then Bk.ARM_R else Bk.ARM_L
local her_arm=if sg > 0 then Bk.ARM_L else Bk.ARM_R
if math.abs(along) > 0.35 or side * sg < 0.35 or side * sg > 0.95 then
Bk.grip=nil
return
end
local ax, ay, az = Bk.bone_pos(me, if sg > 0 then "SKEL_R_UpperArm" else "SKEL_L_UpperArm")
local bx, by, bz = Bk.bone_pos(her, if sg > 0 then "SKEL_L_UpperArm" else "SKEL_R_UpperArm")
if ax == nil or bx == nil then return end
local gx=(mx + hx) * 0.5 + fx * 0.11
local gy=(my + hy) * 0.5 + fy * 0.11
local gz=(az + bz) * 0.5 - (if Bk.parked then 0.383 else 0.409)
local dzTarget=math.clamp((bz - az) * 0.16,-0.032,0.032)
if Bk.parked then dzTarget = math.clamp(dzTarget,-0.028,0.028) end
local g=Bk.grip
if g == nil or (g.x - gx) * (g.x - gx) + (g.y - gy) * (g.y - gy) > 0.25 then
g={ x = gx,y = gy,z = gz,started = now }
Bk.grip=g
else
local k=1.0 - math.exp(-(Bk.last_dt or 0.03) * 12.0)
g.x,g.y = gx,gy
g.z += (gz - g.z) * k
end
local lateral=if Bk.parked then 0.052 else 0.013
local ahead=if Bk.parked then 0.037 else 0.052
if now >= (g.sample or 0) then
g.sample=now
local ux, uy, uz = Bk.bone_pos(me, if sg > 0 then "SKEL_R_Hand" else "SKEL_L_Hand")
local wx, wy, wz = Bk.bone_pos(her, if sg > 0 then "SKEL_L_Hand" else "SKEL_R_Hand")
if ux and wx then
local dx,dy,dz = wx-ux,wy-uy,wz-uz
g.measured=now
g.distance=math.sqrt(dx*dx + dy*dy + dz*dz)
g.gap,g.advance,g.vertical = (dx*fy-dy*fx)*sg,dx*fx+dy*fy,dz
if Bk.parked and now >= (g.logAt or 0) then
g.logAt=now + 1
vise.log(string.format("swipe: parked grip gap %.3f lateral %.3f advance %.3f dz %.3f", g.distance,g.gap,g.advance,dz))
end
end
end
if g.anchor == nil then
g.anchor=Bk.grip_anchor(me,sg > 0) or false
if not g.anchor then
g.anchor=Bk.grip_anchor(her,sg < 0) or false
g.reverse=g.anchor ~= false
end
if not g.anchor then log_once("noGripAnchor","no valid finger tag; world grip") end
end
local rx=(fy*sg*lateral + fx*ahead)*0.5
local ry=(-fx*sg*lateral + fy*ahead)*0.5
if g.measured == now then
local dt=math.clamp(Bk.last_dt or 0.03,0.01,0.09)
local delta=if g.prevGap then g.gap - g.prevGap else 0
g.prevGap=g.gap
local predicted=g.gap + math.clamp(delta * 0.5,-0.025,0.025)
if g.easing then
if predicted >= lateral + 0.012 or now - g.easing > 0.48 then
g.easing=nil
g.prevGap=nil
end
elseif g.sent and predicted < lateral - 0.012 then
g.easing=now
end
if g.easing then
g.relaxed=(g.relaxed or 0) + dt
Bk.grip_on=true
return
end
else
g.easing,g.prevGap = nil,nil
end
local fadeIn=if Bk.parked then 520 else 380
local fadeOut=if Bk.parked then 420 else 320
local sent, reason = guarded("grip", function()
local function reach(ped,arm,sign)
vise.native.call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->",
ped,arm,Bk.ZERO_H,-1,g.x+sign*rx,g.y+sign*ry,g.z+sign*dzTarget*0.5,0,fadeIn,fadeOut)
end
local function follow(ped,arm,target)
vise.native.call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->",
ped,arm,target,g.anchor,0.0,0.0,0.0,0,fadeIn,fadeOut)
end
if g.anchor and g.reverse then
reach(her,her_arm,1)
follow(me,my_arm,her)
elseif g.anchor then
reach(me,my_arm,-1)
follow(her,her_arm,me)
else
reach(me,my_arm,-1)
reach(her,her_arm,1)
end
end)
if not sent then
log_once("grip_send", "grip IK failed: " .. tostring(reason))
return
end
Bk.grip_on=true
g.sent=true
if not g.confirmed and now - g.started >= 0.7 then
g.confirmed=true
vise.log(string.format("swipe: both arm IK calls completed; anchor %s; wrist gap %.3f m", tostring(g.anchor), g.distance or -1))
end
if not Bk.grip_logged then
Bk.grip_logged=true
vise.log(string.format("swipe: hands targeting a grip point %.2f m below your shoulder, %.2f m to your side",
az - g.z,math.sqrt((g.x - mx) * (g.x - mx) + (g.y - my) * (g.y - my))))
end
end
function Bk.aff_bone(ped,names)
for _,name in ipairs(names) do
local tag=Bk.j32(name)
if tag > 0 and tag < 2147483648 then
local ok, idx = pcall(vise.native.call, "PED::GET_PED_BONE_INDEX", "h,i32->i32", ped, tag)
if ok and type(idx) == "number" and idx > 0 then
return tag
end
end
end
return nil
end
function Bk.aff_bones(ped)
return {
upper=Bk.aff_bone(ped, { "SKEL_Spine3", "SKEL_Spine0", "SKEL_ROOT" }),
waist=Bk.aff_bone(ped, { "SKEL_Spine0", "SKEL_Spine3", "SKEL_ROOT" }),
l_sh  = Bk.aff_bone(ped, { "SKEL_L_UpperArm", "SKEL_Spine3" }),
r_sh  = Bk.aff_bone(ped, { "SKEL_R_UpperArm", "SKEL_Spine3" }),
head  = Bk.aff_bone(ped, { "SKEL_Head" }),
}
end
function Bk.hand_dist(ped,hand_name,target_ped,target_bone_name)
local hx,hy,hz = Bk.bone_pos(ped,hand_name)
local tx,ty,tz = Bk.bone_pos(target_ped,target_bone_name)
if not hx or not tx then return -1 end
return math.sqrt((hx - tx) ^ 2 + (hy - ty) ^ 2 + (hz - tz) ^ 2)
end
function Bk.bone_basis(ped,bone_tag)
if ped == nil or bone_tag == nil then return nil end
local ok0, ox, oy, oz = pcall(vise.native.call, "PED::GET_PED_BONE_COORDS", "h,i32,v3->v3", ped, bone_tag, 0.0, 0.0, 0.0)
if not ok0 or type(ox) ~= "number" then return nil end
local okx, xx, xy, xz = pcall(vise.native.call, "PED::GET_PED_BONE_COORDS", "h,i32,v3->v3", ped, bone_tag, 1.0, 0.0, 0.0)
local oky, yx, yy, yz = pcall(vise.native.call, "PED::GET_PED_BONE_COORDS", "h,i32,v3->v3", ped, bone_tag, 0.0, 1.0, 0.0)
local okz, zx, zy, zz = pcall(vise.native.call, "PED::GET_PED_BONE_COORDS", "h,i32,v3->v3", ped, bone_tag, 0.0, 0.0, 1.0)
if not (okx and oky and okz and type(xx) == "number" and type(yx) == "number" and type(zx) == "number") then
return nil
end
local bxx,bxy,bxz = xx - ox,xy - oy,xz - oz
local byx,byy,byz = yx - ox,yy - oy,yz - oz
local bzx,bzy,bzz = zx - ox,zy - oy,zz - oz
local lx=bxx * bxx + bxy * bxy + bxz * bxz
local ly=byx * byx + byy * byy + byz * byz
local lz=bzx * bzx + bzy * bzy + bzz * bzz
if lx < 0.25 or lx > 2.25 or ly < 0.25 or ly > 2.25 or lz < 0.25 or lz > 2.25 then
return nil
end
return {
ox=ox,oy = oy,oz = oz,
bxx=bxx,bxy = bxy,bxz = bxz,
byx=byx,byy = byy,byz = byz,
bzx=bzx,bzy = bzy,bzz = bzz,
}
end
function Bk.project_bone_off(basis,dwx,dwy,dwz)
if basis == nil then return 0.0,0.0,0.0 end
return dwx * basis.bxx + dwy * basis.bxy + dwz * basis.bxz,
dwx * basis.byx + dwy * basis.byy + dwz * basis.byz,
dwx * basis.bzx + dwy * basis.bzy + dwz * basis.bzz
end
function Bk.torso_look(ped,wx,wy,wz,dur_ms)
if ped == nil or bad("torsoLookIK") or type(buffer) ~= "table" or type(buffer.create) ~= "function" then
return false
end
if Bk.look_buf == nil then
local b=buffer.create(0x80)
buffer.writei32(b,0x20,-1)
buffer.writeu32(b,0x24,0)
buffer.writeu32(b,0x28,0)
buffer.writeu32(b,0x30,2)
buffer.writeu32(b,0x34,3)
buffer.writeu32(b,0x38,3)
buffer.writeu32(b,0x3C,3)
buffer.writeu32(b,0x40,3)
buffer.writeu32(b,0x44,4)
buffer.writeu32(b,0x48,2)
buffer.writeu32(b,0x4C,2)
buffer.writeu32(b,0x50,3)
buffer.writeu32(b,0x54,0)
buffer.writeu32(b,0x58,0)
buffer.writeu32(b,0x5C,3)
buffer.writeu32(b,0x60,2)
buffer.writeu32(b,0x64,3)
buffer.writeu32(b,0x68,3)
buffer.writeu32(b,0x6C,0)
buffer.writeu32(b,0x70,0)
Bk.look_buf=b
end
local b=Bk.look_buf
buffer.writef32(b,0x00,wx)
buffer.writef32(b,0x04,wy)
buffer.writef32(b,0x08,wz)
buffer.writef32(b,0x0C,0.0)
buffer.writei32(b,0x2C,dur_ms or 450)
local ok=guarded("torsoLookIK", function()
vise.native.call("IK::_INVERSE_KINEMATICS_REQUEST_LOOK_AT", "h,buf->", ped, b)
end)
return ok == true
end
function Bk.body_tick()
Bk.grip_on=false
if now >= body.kiss_until and now >= body.hug_until then return end
if bad("ik") then return end
local me=player_ped()
if me == nil then return end
local her=body.kiss_ped
if her == nil or not vise.native.handle_valid(her) then return end
local okm, mx, my_, mz = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", me, true)
local okh, hx, hy, hz = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", her, true)
if not okm or not okh or type(mx) ~= "number" or type(hx) ~= "number" then return end
local d=math.sqrt((mx - hx) * (mx - hx) + (my_ - hy) * (my_ - hy))
if d > 0.75 or math.abs(mz - hz) > 0.6 then return end
do
local _, _, a = Bk.bone_pos(me, "SKEL_L_UpperArm")
local _, _, b = Bk.bone_pos(her, "SKEL_L_UpperArm")
if not a or not b or d < 0.05 then return end
if body.shorter == nil then body.shorter = a < b end
local low,high,lo,hi = her,me,b,a
local lx,ly,tx,ty = hx,hy,mx,my_
if body.shorter then
low,high,lo,hi = me,her,a,b
lx,ly,tx,ty = mx,my_,hx,hy
end
if body.bones == nil then
body.bones={ low = Bk.aff_bones(low),high = Bk.aff_bones(high) }
vise.log(string.format("swipe: affection bone anchors low(u=%s w=%s) high(u=%s w=%s)",
tostring(body.bones.low.upper),tostring(body.bones.low.waist),
tostring(body.bones.high.upper),tostring(body.bones.high.waist)))
end
local bl,bh = body.bones.low,body.bones.high
local lhead_x,lhead_y,lo_head = Bk.head_pos(low)
local hhead_x,hhead_y,hi_head = Bk.head_pos(high)
lo_head=lo_head or (lo + 0.21)
hi_head=hi_head or (hi + 0.21)
local fx,fy = (tx - lx) / d,(ty - ly) / d
local rx,ry = fy,-fx
local elapsed=now - (body.pose_start or now)
local kiss=now < body.kiss_until
local ikf=body.ik_flags or 4
local basis_hi_u=Bk.bone_basis(high,bh.upper)
local basis_lo_u=Bk.bone_basis(low,bl.upper)
local basis_lo_w=Bk.bone_basis(low,bl.waist)
local function attach_arm_ext(ped,part,target,bone_tag,basis,dwx,dwy,dwz,wx,wy,wz,fin,fout)
if bone_tag ~= nil then
local ox,oy,oz = Bk.project_bone_off(basis,dwx,dwy,dwz)
vise.native.call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->",
ped,part,target,bone_tag,ox,oy,oz,ikf,fin or 360,fout or 440)
else
vise.native.call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->",
ped,part,Bk.ZERO_H,-1,wx,wy,wz,ikf,fin or 360,fout or 440)
end
end
local function aim_body(ped,x,y,side,depth,z,dur)
local txp,typ = x + rx * side + fx * depth,y + ry * side + fy * depth
if Bk.torso_look(ped,txp,typ,z,dur or 450) then
return true
end
vise.native.call("PED::SET_IK_TARGET", "h,i32,h,i32,v3,i32,i32,i32->",
ped,1,Bk.ZERO_H,-1,txp,typ,z,8,320,420)
return false
end
guarded("affectionIK", function()
local unified=kiss and (body.aff_kind == "affection" or body.aff_kind == "kiss")
local wrap=1.0
if elapsed < 0.55 then
wrap=math.clamp((elapsed - 0.05) / 0.50,0.0,1.0)
elseif elapsed > 2.95 then
wrap=math.clamp(1.0 - (elapsed - 2.95) / 0.55,0.0,1.0)
end
local ang=wrap * (math.pi * 0.5)
local lat_c=0.21 * math.cos(ang) + 0.085 * math.sin(ang)
local back_c=0.165 * math.sin(ang)
attach_arm_ext(low,Bk.ARM_L,high,bh.upper,basis_hi_u,
fx * back_c - rx * lat_c,fy * back_c - ry * lat_c,0.04,
tx - rx * lat_c + fx * back_c,ty - ry * lat_c + fy * back_c,lo + 0.06,360,440)
attach_arm_ext(low,Bk.ARM_R,high,bh.upper,basis_hi_u,
fx * back_c + rx * lat_c,fy * back_c + ry * lat_c,0.04,
tx + rx * lat_c + fx * back_c,ty + ry * lat_c + fy * back_c,lo + 0.06,360,440)
attach_arm_ext(high,Bk.ARM_L,low,bl.upper,basis_lo_u,
-fx * back_c + rx * lat_c,-fy * back_c + ry * lat_c,0.02,
lx + rx * lat_c - fx * back_c,ly + ry * lat_c - fy * back_c,hi - 0.22,360,440)
attach_arm_ext(high,Bk.ARM_R,low,bl.waist,basis_lo_w,
-fx * back_c - rx * lat_c,-fy * back_c - ry * lat_c,-0.02,
lx - rx * lat_c - fx * back_c,ly - ry * lat_c - fy * back_c,hi - 0.34,360,440)
local torso_ok=false
if unified then
if elapsed > 0.18 and elapsed < 3.20 then
local t1=aim_body(low,tx,ty,0.035,0.36,hi_head + 0.22,450)
local t2=aim_body(high,lx,ly,-0.035,-0.36,lo_head - 0.34,450)
torso_ok=t1 and t2
end
else
local t1=aim_body(low,tx,ty,0.20,0.32,math.min(hi + 0.04,lo_head + 0.10),450)
local t2=aim_body(high,lx,ly,-0.20,-0.32,math.max(lo - 0.06,hi_head - 0.24),450)
torso_ok=t1 and t2
end
if lhead_x and hhead_x and elapsed >= (body.kiss_report or 0.70) then
body.kiss_report=elapsed + 0.90
local planar=math.sqrt((lhead_x - hhead_x) ^ 2 + (lhead_y - hhead_y) ^ 2)
local meL=Bk.hand_dist(me, "SKEL_L_Hand", her, "SKEL_Spine3")
local meR=Bk.hand_dist(me, "SKEL_R_Hand", her, if body.shorter then "SKEL_Spine3" else "SKEL_Spine0")
local herL=Bk.hand_dist(her, "SKEL_L_Hand", me, "SKEL_Spine3")
local herR=Bk.hand_dist(her, "SKEL_R_Hand", me, if body.shorter then "SKEL_Spine0" else "SKEL_Spine3")
vise.log(string.format("swipe: affection t=%.2f flags=%d basis=%s torsoIK=%s bodies=%.3f headXY=%.3f headZ=%.3f meL=%.2f meR=%.2f herL=%.2f herR=%.2f",
elapsed,ikf,tostring(basis_lo_u ~= nil and basis_hi_u ~= nil),tostring(torso_ok),
d,planar,hi_head - lo_head,meL,meR,herL,herR))
if not body.ik_swapped and ikf ~= 0 and elapsed < 2.60
and ((meR > 0.42) or (herR > 0.42) or (meL > 0.42) or (herL > 0.42)) then
body.ik_flags=0
body.ik_swapped=true
ikf=0
vise.log("swipe: affection arm reach > 0.42 m with flags=4; switching to flags=0 bone-attached IK")
end
end
end)
end
end
local date_action
function date_action(act)
if date == nil then return end
local p=date.profile
local c=companions[p.id]
local me=my_pos()
local here=c ~= nil and exists(c.ped) and me ~= nil
if act == "talk" or string.sub(act, 1, 4) == "say:" then
if here then Bk.T.act(p,act,affinity_of(p.id)) end
elseif act == "give" then
if here then Bk.give(p,c.ped,me) end
return
elseif act == "affection" then
if here then
Bk.embrace(c.ped, me, "affection", p, Lx[738])
end
return
elseif act == "dance" then
if here then
Bk.embrace(c.ped, me, "dance", p, Lx[739])
end
return
elseif act == "home2" then
Bk.h2_offer=nil
if here then Bk.h2_start() end
return
elseif act == "h2_no" then
Bk.h2_offer=nil
return
elseif act == "kiss" then
if affinity_of(p.id) < 3 then
text_me(p, Lx[740])
else
if here then
Bk.embrace(c.ped, me, "kiss", p, Lx[741])
end
end
elseif act == "hug" then
if here then
Bk.embrace(c.ped, me, "hug", p, Lx[742])
end
elseif act == "hands" then
if here and not date.holding then
local okh, hx, hy = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", c.ped, true)
local _,x,y = my_pos()
if okh and type(hx) == "number" and x ~= nil and (x - hx) * (x - hx) + (y - hy) * (y - hy) > 6.0 * 6.0 then
return
end
end
if here then
date.holding=not date.holding
hold_hands(c.ped,me,date.holding)
end
elseif act == "door" then
if here then
if date.holding then date_action("hands") end
Bk.T.door_go(date,me,c.ped)
end
elseif act == "ride" then
add_affinity(p.id,1)
text_me(p, Lx[743])
elseif act == "end" then
text_me(p, Who.g(p, Lx[744]))
Bk.end_date(p)
return
end
end
local near_group=nil
local near_date=false
local group_wait=0.0
local group_next=0.0
function Bk.aim_held()
local okp, p = pcall(vise.input.pad_is_down, "LT")
if okp and p == true then return true end
local oka, a = pcall(vise.input.pad_axis, "LEFT_TRIGGER")
if oka and type(a) == "number" and a > 0.45 then return true end
local okm, m = pcall(vise.input.is_down, "RMB")
return okm and m == true
end
function Bk.aiming_at(me,her,x,y,hx,hy)
if not Bk.aim_held() then return false end
local okt, t = pcall(vise.native.call, "PLAYER::IS_PLAYER_TARGETTING_ENTITY", "i32,h,b->b", 0, her, false)
if okt and t == true then return true end
local fx,fy = Bk.forward(me)
if fx == nil then return false end
local dx,dy = hx - x,hy - y
local d=math.sqrt(dx * dx + dy * dy)
return d < 3.5 and d > 0.05 and (dx * fx + dy * fy) / d > 0.6
end
function Bk.has_item(ped)
local ok, r = pcall(vise.native.call, "PED::_IS_PED_USING_HAND_ITEM", "h->b", ped)
if ok and r == true then return true end
ok, r = pcall(vise.native.call, "TASK::IS_PED_RUNNING_TASK_ITEM_INTERACTION", "h,b->b", ped, false)
return ok and r == true
end
function Bk.prompt_target()
local ok, h = pcall(vise.native.call, "PLAYER::_GET_PROMPT_TARGET_ENTITY", "->h")
if ok and type(h) == "string" and h ~= Bk.ZERO_H and vise.native.handle_valid(h) then return h end
return nil
end
function Bk.partner_tick(dt)
Bk.pt_t=(Bk.pt_t or 0.0) - dt
if Bk.pt_t > 0.0 or Bk.embracing then return end
Bk.pt_t=1.5
local me=player_ped()
if me == nil or bad("asjl") then return end
local c=date and not date.cab and companions[date.profile.id]
local ped=if c and exists(c.ped) then c.ped else nil
if ped == nil and Bk.pt_on == nil then return end
local function ask(who,n)
local ok, r = guarded("asjl", function()
return vise.native.call("PED::_SET_PARTNER_PED_TARGET", "h,h,i32->b", me, who, n)
end)
return ok and r == true
end
if not Bk.pt_ver and (Bk.pt_try or 0) < 5 then
Bk.pt_try=(Bk.pt_try or 0) + 1
Bk.pt_ver=ask(me,0x54000002)
vise.log("swipe: plugin can make the date the game's partner: " .. tostring(Bk.pt_ver))
end
if not Bk.pt_ver then return end
if ped ~= nil then
if ask(ped,0x54000001) and Bk.pt_on ~= ped then
vise.log("swipe: " .. date.profile.name .. " counts as the game's partner now")
end
else
ask(me,0x54000000)
vise.log("swipe: nobody else counts as the game's partner")
end
Bk.pt_on=ped
end
function Bk.read_busy(me,her,d2)
local mine=Bk.has_item(me)
local oks, sc = pcall(vise.native.call, "PED::IS_PED_USING_ANY_SCENARIO", "h,b->b", me, false)
Bk.busy=mine or (oks and sc == true)
Bk.my_item=mine
local hers=d2 < 9.0 and Bk.has_item(her)
if mine then Bk.item_at = now end
if hers and Bk.her_item == false and not mine and now - (Bk.item_at or -9) < 4.0 then
vise.log("swipe: what you held is in her hand now")
Bk.reward(date.profile, "drink", 20, Lx[745])
end
Bk.her_item=hers
local ok, sp = pcall(vise.native.call, "ENTITY::GET_ENTITY_SPEED", "h->f32", me)
if ok and type(sp) == "number" and sp > 0.3 then Bk.walk_at = now end
local key=string.format("item=%s scenario=%s hers=%s", tostring(mine), tostring(oks and sc), tostring(hers))
if key ~= Bk.busy_key then
Bk.busy_key=key
vise.log("swipe: near her: " .. key)
end
end
local function drop_group()
near_group=nil
Bk.prompt=nil
end
function Bk.is_phone(h)
local ok, m = pcall(vise.native.call, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
local okp, p = pcall(vise.native.call, "MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u64", player_ped())
m=string.lower(tostring(ok and m))
return m == "0xf16c7bad368c5ade" or -- vise-validate: model-hash
(okp and m == string.lower(tostring(p)))
end
function Bk.in_hand(ped)
for _, nat in ipairs({ "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" }) do
local ok, h = pcall(vise.native.call, nat, "h->h", ped)
if ok and type(h) == "string" and exists(h) then return h end
end
return nil
end
function Bk.phone_in_hand()
local h=Bk.in_hand(player_ped())
return h ~= nil and Bk.is_phone(h)
end
function Bk.gift_end(keep)
local g,n = Bk.gift,vise.native.call
Bk.gift=nil
if g and g.obj ~= keep and exists(g.obj) then
pcall(n, "ENTITY::DETACH_ENTITY", "h,b,b->", g.obj, false, false)
pcall(n, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", g.obj, true, true)
pcall(n, "OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(g.obj))
end
end
function Bk.pin_gift(g)
if not g or not exists(g.obj) or not exists(g.her) then return false end
return guarded("giveprop", function()
local n=vise.native.call
pcall(n, "ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", g.obj, false, false, false)
pcall(n, "ENTITY::DETACH_ENTITY", "h,b,b->", g.obj, false, false)
n("ENTITY::ATTACH_ENTITY_TO_ENTITY", "h,h,i32,v3,v3,b,b,b,b,i32->", g.obj, g.her, g.bone, 0, 0, 0, 0, 0, 0, false, false, false, false, 2)
pcall(n, "ENTITY::SET_ENTITY_VISIBLE", "h,b->", g.obj, true)
end)
end
function Bk.hand_over(p,her,me)
local n,obj = vise.native.call,Bk.in_hand(me)
if obj and Bk.is_phone(obj) then return false end
local function model_of(h)
local okm, m = pcall(n, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
return if okm and type(m) == "string" and m ~= "" then m else nil
end
local model=if obj then model_of(obj) else nil
local ok, h = pcall(n, "TASK::_TASK_CLEAR_ITEM_INTERACTION", "h,b,b,b->h", me, true, true, false)
if ok and type(h) == "string" and h ~= Bk.ZERO_H and h ~= her and exists(h) and not Bk.is_phone(h) then
obj=h; model = model or model_of(obj)
end
if (not obj or not exists(obj)) and not model then return false end
if obj and exists(obj) then pcall(n, "ENTITY::SET_ENTITY_COLLISION", "h,b,b,b->", obj, false, false, false) end
local bone=Bk.bone_by(her, "PH_R_Hand")
if bone < 0 then bone = Bk.hand_bone(her, "r") end
Bk.gift_end(obj)
Bk.gift={ p = p, her = her, me = me, obj = obj, model = model, bone = bone, t = now, stage = "wait", ticks = 0, pins = 0 }
vise.log(string.format("swipe: give: hand_over model=%s bone=%d", tostring(model), bone))
return true
end
function Bk.give(p,her,me)
local function ask(name,sig,...)
local ok,r = pcall(vise.native.call,name,sig,...)
if not ok then log_once("give" .. name, "give: " .. tostring(r)) end
return if ok then r else nil
end
local item=ask("TASK::GET_ITEM_INTERACTION_ITEM_ID", "h,b->u32", me, false) or 0
local how=item ~= 0 and ask("TASK::GET_ITEM_INTERACTION_STATE", "h->u32", me) or 0
local started=false
if item ~= 0 and not bad("give") then
for _,state in ipairs({ 0,how }) do
local b=buffer.create(256)
buffer.writeu32(b,0,item)
buffer.writeu32(b,4,state)
buffer.writei32(b,8,-1)
buffer.writef32(b,0x28,-1)
buffer.writef32(b,0x2C,45)
guarded("give", function()
if vise.native.call("TASK::CAN_START_ITEM_INTERACTION", "h,buf->b", her, b) == true then
started=vise.native.call("TASK::_START_ITEM_INTERACTION", "h,buf->b", her, b) == true
end
end)
if started then break end
end
end
vise.log(string.format("swipe: give: item %08X held as %08X -> %s", item, how, tostring(started)))
if not started then
if not Bk.hand_over(p, her, me) then toast("Swipe", Lx[746]) end
return
end
Bk.giving={ p = p,her = her,me = me,t = now }
end
function Bk.give_tick()
local g=Bk.gift
if g then
local n=vise.native.call
if not date or date.profile ~= g.p or date.holding or Bk.embracing or not exists(g.her)
or (g.stage == "hold" and now - g.t > 25) then
Bk.gift_end()
elseif g.stage == "wait" then
g.ticks += 1
if (not Bk.has_item(g.me) and g.ticks >= 3) or now - g.t >= 0.35 then
if exists(g.obj) then
g.pins=1; g.pin_at = now; g.t0 = now; g.stage = "pin"; Bk.pin_gift(g)
elseif g.model then
g.stage="spawn"; g.asked = nil
else
Bk.gift_end()
end
end
elseif g.stage == "spawn" then
if not g.asked then
local hx,hy,hz = Bk.coords(g.her)
if not hx then Bk.gift_end() return end
local okq, q = pcall(n, "VISE::_CREATE_OBJECT", "u64,v3,b->i32", g.model, hx, hy, hz + 0.5, false)
if not okq or q == 0 then
if now - g.t > 3.0 then Bk.gift_end() end
return
end
g.asked={ x = hx,y = hy,z = hz + 0.5,t = now }; g.cloned = true
else
local a=g.asked
for _,m in ipairs({ true,false }) do
local okf, h = pcall(n, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h", a.x, a.y, a.z, 0.45, g.model, 0, m)
if okf and type(h) == "string" and h ~= g.old and exists(h) then
local okm, md = pcall(n, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
local oki, on_me = pcall(n, "ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", h, g.me)
if (not okm or string.upper(tostring(md)) == string.upper(g.model)) and not (oki and on_me == true) then
g.obj=h; g.pins = 1; g.pin_at = now; g.t0 = now; g.held_since = nil; g.stage = "pin"
Bk.pin_gift(g); break
end
end
end
if g.stage == "spawn" and now - a.t > 3.0 then
vise.log("swipe: give: clean bottle did not spawn"); Bk.gift_end()
end
end
elseif g.stage == "pin" then
if not exists(g.obj) then
if not g.cloned and g.model then g.stage = "spawn"; g.asked = nil else Bk.gift_end() end
else
local oka, att = pcall(n, "ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", g.obj, g.her)
if oka and att == true then
g.held_since=g.held_since or now
if now - g.held_since >= 0.35 then
g.stage="hold"; g.t = now; g.check = now
vise.log(string.format("swipe: give: bottle held (bone=%d pins=%d cloned=%s)", g.bone, g.pins, tostring(g.cloned == true)))
Bk.reward(g.p, "drink", 20, Lx[745])
end
else
g.held_since=nil
if now - (g.pin_at or 0) >= 0.12 then g.pins += 1; g.pin_at = now; Bk.pin_gift(g) end
if g.pins >= 4 and now - (g.t0 or g.t) >= 0.45 then
if not g.cloned and g.model then
vise.log(string.format("swipe: give: detached after %d pins; cloning", g.pins))
pcall(n, "ENTITY::DETACH_ENTITY", "h,b,b->", g.obj, false, false)
pcall(n, "ENTITY::SET_ENTITY_AS_MISSION_ENTITY", "h,b,b->", g.obj, true, true)
pcall(n, "OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(g.obj))
g.old=g.obj; g.obj = nil; g.stage = "spawn"; g.asked = nil
else
vise.log(string.format("swipe: give: attach failed (pins=%d cloned=%s)", g.pins, tostring(g.cloned == true)))
Bk.gift_end()
end
end
end
end
elseif g.stage == "hold" and now - (g.check or 0) >= 0.5 then
g.check=now
if not exists(g.obj) then
Bk.gift_end()
else
local oka, att = pcall(n, "ENTITY::IS_ENTITY_ATTACHED_TO_ENTITY", "h,h->b", g.obj, g.her)
if oka and att == false then Bk.pin_gift(g) end
end
end
end
g=Bk.giving
if not g then return end
if not date or date.profile ~= g.p or not exists(g.her) or player_ped() ~= g.me then Bk.giving = nil return end
if not Bk.has_item(g.her) then
if now - g.t > 4.0 then
Bk.giving=nil
vise.log("swipe: give: the game never put it in her hand")
if not Bk.hand_over(g.p, g.her, g.me) then toast("Swipe", Lx[747]) end
end
return
end
if now - g.t < 0.4 then return end
Bk.giving=nil
Bk.her_item=true
local ok, h = pcall(vise.native.call, "TASK::_TASK_CLEAR_ITEM_INTERACTION", "h,b,b,b->h", g.me, true, true, false)
local gone=ok and type(h) == "string" and h ~= Bk.ZERO_H and h ~= g.her and exists(h)
if gone then pcall(vise.native.call, "OBJECT::DELETE_OBJECT", "buf->", buffer.fromstring(h)) end
vise.log(string.format("swipe: give: she has it after %.1f s; yours is gone: %s", now - g.t, tostring(gone)))
Bk.reward(g.p, "drink", 20, Lx[745])
end
function Bk.interact_tick(dt)
group_wait -= dt
group_next -= dt
if group_next > 0.0 then return end
group_next=0.1
Bk.rt_hint=false
if date == nil then near_date = false; Bk.near_d2 = nil end
if bad("group_ui") or date == nil or date.cab then
drop_group()
return
end
local p=date.profile
local c=companions[p.id]
local me,x,y = my_pos()
if c == nil or not exists(c.ped) or me == nil or in_vehicle(me) then
near_date=false
Bk.near_d2=nil
drop_group()
return
end
local okc, hx, hy = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", c.ped, true)
if not okc or type(hx) ~= "number" then return end
local d2=(x - hx) * (x - hx) + (y - hy) * (y - hy)
near_date=d2 < 2.5 * 2.5
Bk.near_d2=d2
if Bk.embracing or Bk.h2 or Bk.T.door then drop_group() return end
Bk.read_busy(me,c.ped,d2)
if now < (Bk.threat_until or 0) then drop_group() return end
local block=if not date.met then "not together yet" elseif Bk.busy then "your hands are busy" elseif Bk.giving then "the drink"
elseif Bk.aim_held() then "LT" elseif not Bk.player_unarmed(me) then "a weapon in hand" else nil
if Bk.T.door_row(me,c.ped,d2,block) and not block then
Bk.prompt={ name = p.name, solo = true, rows = { { key = "R", pad = "Y", label = Lx[748], act = "door" } } }
near_group=true
return
elseif Bk.prompt and Bk.prompt.solo then
drop_group()
end
if Bk.h2_offer and date.home and date.atHome and not Bk.busy and not date.holding and now<Bk.h2_offer.t and d2<20.25 and not Bk.aim_held() and Bk.player_unarmed(me) then
Bk.prompt={name=p.name,h2=true,rows={{key="G",pad="Y",heart2=true,label="",act="home2"},{key="X",pad="B",label=Lx[749],act="h2_no"}}}
near_group=true return
end
Bk.rt_hint=not date.holding and not Bk.busy and not Bk.her_item and d2 < 3.0 * 3.0 and not Bk.aim_held()
and now - (Bk.walk_at or -9) < 2.0 and Bk.walking_speed(me)
if not Bk.aim_held() then Bk.aim_at = nil end
if near_group ~= nil and d2 > 3.5 * 3.5 then
drop_group()
end
if date.holding and body.moving then
drop_group()
return
end
if d2 > 3.0 * 3.0 or group_wait > 0.0 then return end
if not Bk.player_unarmed(me) then
if near_group ~= nil then drop_group() end
return
end
if not Bk.aiming_at(me,c.ped,x,y,hx,hy) then
if near_group ~= nil then drop_group() end
return
end
Bk.aim_at=Bk.aim_at or now
local to=Bk.prompt_target()
if (to ~= nil and to ~= c.ped) or Bk.giving then
drop_group()
return
end
if near_group == nil and now - Bk.aim_at < 0.3 then return end
local rows={
{ key = "R", pad = "X", heart = true, label = Lx[735], act = "affection" },
{ key = "G", pad = "Y", label = Lx[750], act = "dance" },
{ key = "CTRL", show = "Ctrl", pad = "A", label = Lx[751], act = "talk" },
}
if Bk.busy then
table.remove(rows,1)
table.remove(rows,1)
if Bk.my_item and not Bk.her_item and not Bk.phone_in_hand() then
table.insert(rows, 1, { key = "R", pad = "X", label = Who.g(p, Lx[752]), act = "give" })
end
end
Bk.prompt={ name = p.name,rows = Bk.T.rows(rows,p,affinity_of(p.id)) }
near_group=true
end
Bk.rt_set={ 0x78114AB3,0x63898D36 }
local NO_FIGHT={ 0x07CE1E61,0xB2F377E8,0xF8982F00,0xF63A17F9,0x26A18F47,0x09A92B8B,0xDE794E3E,0xF84FA74F }
function Bk.melee_flags(ped,on)
if bad("meleeflags") then return end
local fn=if on then "PED::_SET_PED_MELEE_ACTION_DISABLE_FLAG" else "PED::_CLEAR_PED_MELEE_ACTION_DISABLE_FLAG"
guarded("meleeflags", function()
for i = 0,63 do
vise.native.call(fn, "h,i32->", ped, i)
end
end)
end
function Bk.melee_flags_set(ped)
if bad("meleecheck") then return nil end
local b=buffer.create(0x28 + 64 * 4)
buffer.writeu32(b,0x08,64)
buffer.writeu32(b,0x10,4)
for i = 0,63 do
buffer.writeu32(b,0x28 + i * 4,i)
end
local ok, r = guarded("meleecheck", function()
return vise.native.call("PED::_ARE_PED_MELEE_ACTION_DISABLE_FLAGS_SET", "h,buf->b", ped, b)
end)
if not ok then return "error: " .. tostring(r) end
return r == true
end
function Bk.melee_other(me)
local okf, fights = pcall(vise.native.call, "PED::IS_PED_IN_MELEE_COMBAT", "h->b", me)
if not okf or fights ~= true then return false end
local c=date and companions[date.profile.id]
local ok, t = pcall(vise.native.call, "PED::GET_MELEE_TARGET_FOR_PED", "h->h", me)
return ok and type(t) == "string" and t ~= Bk.ZERO_H and t ~= me and (c == nil or t ~= c.ped) and exists(t)
end
function Bk.threat_tick(me,her)
if now >= (Bk.threat_t or 0) then
Bk.threat_t=now + 0.15
local why
local _, hers = pcall(vise.native.call, "PED::IS_PED_IN_COMBAT", "h,h->b", her, me)
local okc, n = pcall(vise.native.call, "PED::COUNT_PEDS_IN_COMBAT_WITH_TARGET", "h,i32->i32", me, 0)
if okc and type(n) == "number" and n > (if hers == true then 1 else 0) and n < 1000 then why = "in combat with you: " .. n end
if Bk.melee_other(me) then why = why or "your fists are for someone else" end
local ok, hp = pcall(vise.native.call, "ENTITY::GET_ENTITY_HEALTH", "h->i32", me)
if ok and type(hp) == "number" then
if Bk.my_hp and hp > 0 and hp < Bk.my_hp then why = why or "you got hurt" end
Bk.my_hp=hp
end
local to=Bk.aim_held() and Bk.prompt_target()
Bk.aim_other=to and to ~= her
if why then
if now >= (Bk.threat_until or 0) then vise.log("swipe: your fists are free beside her (" .. why .. ")") end
Bk.threat_until=now + 12
end
end
return now < (Bk.threat_until or 0) or Bk.aim_other
end
function Bk.no_melee(on)
local me=player_ped()
if me == nil or bad("melee") then return end
if on then
if not Bk.melee_off then
Bk.melee_off=true
guarded("melee", function()
vise.native.call("PED::_SET_PED_MELEE_TARGET_RANGE", "h,f32->", me, 0.0)
end)
end
Bk.mf_t=(Bk.mf_t or 0.0) - (Bk.last_dt or 0.03)
if Bk.mf_t <= 0.0 or Bk.mf_ped ~= me then
Bk.mf_t=2.0
local first=Bk.mf_ped ~= me
if first and Bk.mf_ped ~= nil and exists(Bk.mf_ped) then Bk.melee_flags(Bk.mf_ped,false) end
Bk.mf_ped=me
Bk.melee_flags(me,true)
if first then
vise.log("swipe: your melee is off near her (64 game flags; all on: " .. tostring(Bk.melee_flags_set(me)) .. ")")
end
end
local ok, m = pcall(vise.native.call, "PED::IS_PED_IN_MELEE_COMBAT", "h->b", me)
if ok and m == true and not Bk.melee_other(me) then
guarded("melee", function()
vise.native.call("PED::_CLEAR_PED_MELEE_STATE", "h->", me)
end)
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", me, false)
Bk.melee_cut=(Bk.melee_cut or 0) + 1
if Bk.melee_cut <= 10 then
vise.log("swipe: a punch near her was cut (melee flags all on: " .. tostring(Bk.melee_flags_set(me)) .. ")")
end
end
elseif Bk.melee_off then
Bk.melee_off=false
guarded("melee", function()
vise.native.call("PED::_RESET_PED_MELEE_TARGET_RANGE", "h->", me)
end)
if Bk.mf_ped ~= nil then
if exists(Bk.mf_ped) then Bk.melee_flags(Bk.mf_ped,false) end
vise.log("swipe: your melee is back (away from her)")
end
Bk.mf_ped=nil
Bk.mf_t=0.0
end
end
function Bk.player_unarmed(me)
local oklb, lb = pcall(vise.input.pad_is_down, "LB")
if oklb and lb == true then return false end
local okw, w = pcall(vise.native.call, "WEAPON::GET_SELECTED_PED_WEAPON", "h->u32", me)
if not okw or type(w) ~= "number" then return true end
return w == 0 or w == 0xA2719263 or w == 0x969C3D67
end
function Bk.scene_ref(ped)
local ok,id=pcall(vise.native.call,"ANIMSCENE::_FIND_SCENE_FOR_ENTITY","h->u64",ped)
if not ok or (type(id)~="string" and type(id)~="number") then return "?" end
return tostring(id)
end
function Bk.block_target(ped,on)
if ped == nil or bad("blocktarget") then return end
guarded("ambientinteract", function()
vise.native.call("PED::_DISABLE_PED_AMBIENT_INTERACTIONS", "h,i32->", ped, if on then 7 else 0)
end)
end
function Bk.block_tick()
if Bk.aff and Bk.aff.home2 then return end
Bk.block_t=(Bk.block_t or 0.0) - (Bk.last_dt or 0.03)
if Bk.block_t > 0.0 then return end
Bk.block_t=2.0
local c=date and companions[date.profile.id]
local ped=if c ~= nil and exists(c.ped) then c.ped else nil
if Bk.blocked_ped ~= nil and Bk.blocked_ped ~= ped then
if exists(Bk.blocked_ped) then Bk.block_target(Bk.blocked_ped,false) end
Bk.blocked_ped=nil
end
if ped ~= nil then
Bk.block_target(ped,true)
Bk.blocked_ped=ped
end
end
local function no_fight_tick()
if date == nil then
if Bk.melee_off then pcall(Bk.no_melee,false) end
return
end
local me=player_ped()
local unarmed=me == nil or Bk.player_unarmed(me)
if not unarmed and not date.holding then
if Bk.melee_off then pcall(Bk.no_melee,false) end
return
end
local near=companions[date.profile.id]
if me ~= nil and near ~= nil and exists(near.ped) and Bk.threat_tick(me,near.ped) then
if Bk.melee_off then pcall(Bk.no_melee,false) end
if date.holding then
Bk.hold_by_rt=false
Bk.rt_wait_up=true
date_action("hands")
end
return
end
local close=Bk.near_d2 ~= nil and Bk.near_d2 < (if Bk.rt_hint or Bk.prompt ~= nil then 3.5 * 3.5 else 1.9 * 1.9)
pcall(Bk.no_melee,close or date.holding)
if date.holding or (close and (Bk.rt_hint or Bk.prompt ~= nil)) then
if date.holding and not bad("nofire") then
guarded("nofire", function()
vise.native.call("PLAYER::DISABLE_PLAYER_FIRING", "->")
end)
end
for _,h in ipairs(NO_FIGHT) do
pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
end
if Bk.rt_set ~= nil then
for _,h in ipairs(Bk.rt_set) do
if h ~= 0x462CDB2C then
pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
end
end
end
end
if date.holding then Bk.pair_until = now + 2.0 end
Bk.fight_t=(Bk.fight_t or 0.0) - (Bk.last_dt or 0.03)
if Bk.fight_t > 0.0 then return end
Bk.fight_t=if date.holding or now < (Bk.pair_until or 0) then 0.04 else 0.25
local c=companions[date.profile.id]
local me=player_ped()
if c == nil or me == nil or not exists(c.ped) then return end
local ok, fighting = pcall(vise.native.call, "PED::IS_PED_IN_COMBAT", "h,h->b", c.ped, me)
if date.holding or now < (Bk.pair_until or 0) then
local active, melee = pcall(vise.native.call, "PED::IS_PED_IN_MELEE_COMBAT", "h->b", c.ped)
if active and melee == true then
pcall(vise.native.call, "PED::_CLEAR_PED_MELEE_STATE", "h->", c.ped)
ok,fighting = true,true
end
end
if ok and fighting == true then
pcall(vise.native.call, "PED::SET_BLOCKING_OF_NON_TEMPORARY_EVENTS", "h,b->", c.ped, true)
vise.log("swipe: " .. date.profile.name .. " was in a fight with you; stopped it")
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", c.ped, false)
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", me, false)
if date.holding then
hold_pace=0
Bk.parked=false
Bk.side_task_t=0.0
else
bring_along(c.ped)
end
end
end
local PROMPT_BLOCK={
0xD9D0E1C0,0x8FFC75D6,0x07CE1E61,0xF84FA74F,0xB2F377E8,0xDE794E3E,0xDB096B85,
0x7DCA9C75,0xB73BCA77,0xF19BE385,0xF6BB7378,0x424BD2D2,0x9469BE68,0xCEFD9220,
0x972F8D1E,0xAC4BD4F1,0xD0842EDF,0xF78D7337,
}
function Bk.prompt_tick()
local pr=Bk.prompt
if pr == nil or date == nil then return end
for _,h in ipairs(PROMPT_BLOCK) do
pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
end
if Bk.app_visible ~= nil and Bk.app_visible() then return end
for _,r in ipairs(pr.rows) do
if r.hold then continue end
local okk,k = pcall(vise.input.just_pressed,r.key)
local okp,pd = pcall(vise.input.pad_just_pressed,r.pad)
if (okk and k == true) or (okp and pd == true) then
drop_group()
group_wait=0.8
date_action(r.act)
return
end
end
end
function Bk.rt_down()
local okp, p = pcall(vise.input.pad_is_down, "RT")
if okp and p == true then return true end
local oka, a = pcall(vise.input.pad_axis, "RIGHT_TRIGGER")
if oka and type(a) == "number" and a > 0.45 then return true end
local okk, k = pcall(vise.input.is_down, "F")
local okm, m = pcall(vise.input.is_down, "RMB")
return okk and k == true and not (okm and m == true)
end
function Bk.rt_pad_down()
local okp, p = pcall(vise.input.pad_is_down, "RT")
if okp and p == true then return true end
local oka, a = pcall(vise.input.pad_axis, "RIGHT_TRIGGER")
return oka and type(a) == "number" and a > 0.45
end
function Bk.walking_speed(me)
local ok, speed = pcall(vise.native.call, "ENTITY::GET_ENTITY_SPEED", "h->f32", me)
return ok and type(speed) == "number" and speed >= 0.0 and speed <= 2.4
end
function Bk.rt_tick()
if date and date.cab then return end
if date == nil then
Bk.hold_by_rt=false
return
end
local c=companions[date.profile.id]
if c == nil or not exists(c.ped) then return end
local held=Bk.rt_down()
if not held then Bk.rt_wait_up = false end
if date.holding then
for _,h in ipairs(PROMPT_BLOCK) do
pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, false)
end
if Bk.hold_by_rt and not held then
Bk.hold_by_rt=false
vise.log("swipe: RT up: let go of her hand")
date_action("hands")
end
return
end
if Bk.hold_by_rt then
Bk.hold_by_rt=false
Bk.rt_wait_up=true
end
if Bk.embracing or not held or Bk.rt_wait_up or Bk.aim_held() then return end
if Bk.near_d2 == nil or Bk.near_d2 >= 3.0 * 3.0 then return end
if not Bk.rt_hint then
Bk.rt_wait_up=true
return
end
local me=player_ped()
if me == nil or in_vehicle(me) or not Bk.walking_speed(me) then return end
drop_group()
date_action("hands")
Bk.hold_by_rt=date ~= nil and date.holding
if not Bk.hold_by_rt then Bk.rt_wait_up = true end
vise.log(string.format("swipe: RT: took her hand at %.1f m (holding=%s)", math.sqrt(Bk.near_d2 or 0), tostring(Bk.hold_by_rt)))
end
function Bk.walk_end(why)
local w=Bk.nativeWalk
if not w then return end
Bk.nativeWalk=nil
if why == "separated" or why == "inactive" or why == "pair changed" or why == "affection" or why == "no position" then
Bk.walkTried,Bk.walkRetry = false,now + 0.8
end
if w.npcStyle and exists(w.ped) then
pcall(vise.native.call,"TASK::_SET_WALK_AND_TALK_STYLE","h,i32->",w.ped,3)
end
if w.playerStyle and exists(w.me) then
pcall(vise.native.call,"TASK::_SET_WALK_AND_TALK_STYLE","h,i32->",w.me,3)
end
if why ~= "release" and date ~= nil and date.holding then
Bk.side_task_t=0.0
end
Bk.grip=nil
vise.log("swipe: native walk ended "..why)
end
function Bk.walk_start_converse(ped,me,side,style)
vise.native.call(
"TASK::TASK_FOLLOW_AND_CONVERSE_WITH_PED",
"h,h,i64,i64,f32,f32,u64,f32,f32,f32,f32,i32,h->",
ped,me,0,0,-1.0,-1.0,0x10,0.62 * side,-0.03,-1.0,2.0,style,Bk.ZERO_H
)
end
function Bk.walk_start(me,ped,side)
Bk.walkTried=true
local story=partner_ped()
if story and exists(story) then
local x,y = Bk.coords(story)
local u,v = Bk.coords(me)
if story == ped or (x and u and (x-u)^2+(y-v)^2 < 16) then
vise.log("swipe: native walk skipped, story partner nearby")
return
end
end
local w={me=me,ped=ped,side=side,start=now,sample=now,report=now,streak=0,style=4,aligned=0,task221=false,task222=false,rearmed=0}
Bk.nativeWalk=w
local sent,err = guarded("pairedWalk",function()
Bk.walk_start_converse(ped,me,side,4)
w.converse=true
if Bk.parked then
pcall(vise.native.call, "PED::SET_PED_MAX_MOVE_BLEND_RATIO","h,f32->",ped,0.0)
end
vise.native.call("TASK::_SET_WALK_AND_TALK_STYLE","h,i32->",me,4)
w.playerStyle=true
vise.native.call("TASK::_SET_WALK_AND_TALK_STYLE","h,i32->",ped,4)
w.npcStyle=true
end)
if not sent then
Bk.walk_end("setup failed "..tostring(err))
return
end
local ok221, t221 = pcall(vise.native.call,"TASK::GET_IS_TASK_ACTIVE","h,i32->b",ped,221)
w.task221=ok221 and t221 == true
Bk.grip=nil
vise.log("swipe: native walk style 4 requested (task221="..tostring(w.task221).."); manual IK suspended")
end
function Bk.walk_tick()
local w=Bk.nativeWalk
if date == nil or not date.holding or Bk.embracing or not Bk.side_ok or not Bk.hold_side then
if w then Bk.walk_end("inactive") end
return
end
if not w and (Bk.walkTried or now < (Bk.walkRetry or 0)) then return end
local c=companions[date.profile.id]
local me=player_ped()
if not c or not me or not exists(c.ped) or (w and (w.me ~= me or w.ped ~= c.ped or w.side ~= Bk.hold_side)) then
Bk.walk_end("pair changed")
return
end
if w and now < w.sample then return end
local x,y,z = Bk.coords(me)
local u,v,h = Bk.coords(c.ped)
local fx,fy = Bk.forward(me)
if not x or not u or not fx then Bk.walk_end("no position") return end
local side=Bk.hold_side
local along=(u-x)*fx+(v-y)*fy
local across=((u-x)*fy-(v-y)*fx)*side
if not w then
if math.abs(along)<0.30 and across>0.40 and across<0.86 and math.abs(z-h)<0.35 then
Bk.walk_start(me,c.ped,side)
elseif now >= (Bk.walk_say or 0) then
Bk.walk_say=now + 5
vise.log(string.format("swipe: hands wait for her place: along=%.2f across=%.2f dz=%.2f", along, across, z-h))
end
return
end
if math.abs(along)>1.1 or across<0.1 or across>1.3 or math.abs(z-h)>0.65 then
Bk.walk_end("separated")
return
end
w.sample=now + 0.12
local ok221, on221 = pcall(vise.native.call,"TASK::GET_IS_TASK_ACTIVE","h,i32->b",w.ped,221)
local ok222, on222 = pcall(vise.native.call,"TASK::GET_IS_TASK_ACTIVE","h,i32->b",w.ped,222)
w.task221=ok221 and on221 == true
w.task222=ok222 and on222 == true
if w.task221 or w.task222 then
w.missingSince=nil
elseif ok221 and ok222 then
w.missingSince=w.missingSince or now
end
if w.missingSince and now-w.missingSince >= 0.6 and (w.rearmed or 0) < 2 then
w.missingSince=nil
w.rearmed=(w.rearmed or 0) + 1
local okr=pcall(function()
Bk.walk_start_converse(w.ped,w.me,w.side,w.style)
vise.native.call("TASK::_SET_WALK_AND_TALK_STYLE","h,i32->",w.ped,w.style)
end)
if okr then
vise.log("swipe: native walk re-armed task 221 style "..tostring(w.style))
end
end
local ax,ay,az = Bk.bone_pos(me,if side>0 then "SKEL_R_Hand" else "SKEL_L_Hand")
local bx,by,bz = Bk.bone_pos(c.ped,if side>0 then "SKEL_L_Hand" else "SKEL_R_Hand")
local gap=-1
if ax and bx then gap = math.sqrt((ax-bx)^2+(ay-by)^2+(az-bz)^2) end
if gap>0 and gap<0.105 then
w.streak += 1
if w.streak >= 4 then
w.close=true
Bk.reward(date.profile,"hands",20,Lx[753])
end
else
w.streak=0
end
if gap > 0 and math.abs(along)<0.22 and math.abs(across-0.62)<0.15 then
w.aligned += 1
end
if now >= w.report then
w.report=now + 0.75
local s221=if ok221 then tostring(on221) else "?"
local s222=if ok222 then tostring(on222) else "?"
vise.log(string.format("swipe: native walk style %d t=%.2f wrist gap %.3f streak %d aligned %d npc221=%s npc222=%s parked=%s across=%.3f along=%.3f",
w.style,now-w.start,gap,w.streak,w.aligned,s221,s222,tostring(Bk.parked),across,along))
end
if not Bk.parked and not w.close and w.style == 4 and w.aligned >= 40 and now-w.start >= 6 then
w.style=9
w.streak=0
vise.native.call("TASK::_SET_WALK_AND_TALK_STYLE","h,i32->",w.me,9)
vise.native.call("TASK::_SET_WALK_AND_TALK_STYLE","h,i32->",w.ped,9)
vise.log("swipe: native walk trying style 9, same pair (task221="..tostring(w.task221)..")")
end
end
local date_next=0.0
Bk.taxiModel="0x1226EFAFEE3CCE80" -- vise-validate: model-hash
function Bk.road(x,y,z,near,batch)
local n=vise.native.call
for _,r in ipairs(if near then {3,6,10,14,19,25,31} else {65,53,75,43}) do
for j=0,11 do
local a=(j*30+batch*5)*math.pi/180
local u,v=x+math.cos(a)*r,y+math.sin(a)*r
local h=n("PATH::GET_APPROX_HEIGHT_FOR_POINT","f32,f32->f32",u,v)
if type(h)~="number" then return nil,nil,nil,"no road height" end
if math.abs(h-z)<(if near then 6 else 10) and n("PATH::IS_POINT_ON_ROAD","v3->b",u,v,h) then
return u,v,h
end
end
end
end
function Bk.cab_clear(t)
if not t then return end
if t.driver then
director:release(t.driver)
t.driver=nil
end
if t.car and exists(t.car) then
guarded("cabRelease",function()
vise.native.call("ENTITY::SET_VEHICLE_AS_NO_LONGER_NEEDED","buf->",buffer.fromstring(t.car))
end)
t.car=nil
end
if t.stream then
pcall(NpcDirector.release_model,Bk.taxiModel)
t.stream=nil
end
end
function Bk.cab_end(d,why)
local t=d.cab
d.cab=nil
Bk.cab_clear(t)
vise.log("swipe: taxi "..why)
if date~=d then return end
local c=companions[d.profile.id]
if c and exists(c.ped) then
befriend(c.ped,"date")
mark(d.profile,c.ped,"date")
bring_along(c.ped)
d.distance=nil
text_me(d.profile,if t.early then Lx[754] else Lx[755])
else
companions[d.profile.id]=nil
spawn_companion(d.profile,"date")
end
end
function Bk.cab_show(t,why)
local n=vise.native.call
for who,h in pairs({car=t.car,driver=t.driver,rider=t.rider}) do
if exists(h) then
local seen,alpha=n("ENTITY::IS_ENTITY_VISIBLE","h->b",h),n("ENTITY::GET_ENTITY_ALPHA","h->i32",h)
local need=seen~=true or (type(alpha)=="number" and alpha<255)
if who=="car" and (need or why=="creation") then
n("ENTITY::SET_ENTITY_VISIBLE","h,b->",h,true)
pcall(n,"ENTITY::_SET_ENTITY_APPEARANCE_VISIBLE","h,b->",h,true)
pcall(n,"ENTITY::RESET_ENTITY_ALPHA","h->",h)
elseif need then
n("ENTITY::SET_ENTITY_VISIBLE","h,b->",h,true)
pcall(n,"ENTITY::RESET_ENTITY_ALPHA","h->",h)
local a2=n("ENTITY::GET_ENTITY_ALPHA","h->i32",h)
if type(a2)=="number" and a2<255 then n("ENTITY::SET_ENTITY_ALPHA","h,i32,b->",h,255,false) end
end
if who=="car" and (why~=t.log_why or need) and (t.shows or 0)<10 then
t.shows=(t.shows or 0)+1
t.log_why=why
local s2,a2=n("ENTITY::IS_ENTITY_VISIBLE","h->b",h),n("ENTITY::GET_ENTITY_ALPHA","h->i32",h)
vise.log(string.format("swipe: taxi car %s vis=%s->%s alpha=%s->%s model=%s",
why,tostring(seen),tostring(s2),tostring(alpha),tostring(a2),
Bk.taxiModel))
end
end
end
end
function Bk.cab_go(d,t,mode)
vise.native.call("TASK::TASK_VEHICLE_DRIVE_TO_COORD","h,h,v3,f32,i32,u64,i32,f32,f32->",t.driver,t.car,t.u,t.v,t.h,9.0,0,Bk.taxiModel,mode or 786603,3.0,2.0)
t.stopped=nil
end
function Bk.cab_out(ped)
guarded("cabOut",function()
local n=vise.native.call
local me,x,y,z=my_pos()
local u,v,h=n("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",me,2,-14,0)
local a,b,c=n("PATH::_FIND_CLOSEST_NAVMESH_POINT","v3,f32,i32->v3",u,v,z,9.0,0)
if a and b and c and (a-x)^2+(b-y)^2<900 and math.abs(c-z)<5 then u,v,h=a,b,c+1 end
n("TASK::CLEAR_PED_TASKS_IMMEDIATELY","h,b,b->",ped,false,false)
n("ENTITY::SET_ENTITY_COORDS_NO_OFFSET","h,v3,b,b,b,f32->",ped,u,v,h,false,false,false,0.0)
end)
end
function Bk.cab_step(d,t)
local n=vise.native.call
local function nearby(model,r)
for _,flags in ipairs({70,0,127}) do
local h=n("VEHICLE::GET_CLOSEST_VEHICLE","v3,f32,u64,i32->h",t.x,t.y,t.z,r,model,flags)
if exists(h) then return h end
end
end
if t.phase=="road" then
local me,x,y,z=my_pos()
if not me then return "no player" end
t.batch=t.batch or 0
if not t.u then
t.u,t.v,t.h,t.err=Bk.road(x,y,z,true,t.batch)
if t.u then t.batch=0 end
end
if t.u then
t.x,t.y,t.z,t.err=Bk.road(t.u,t.v,t.h,false,t.batch)
end
if t.err then return t.err end
if not t.x then
t.batch+=1
if t.batch>=6 then return if t.u then "no road" else "no stop" end
return
end
vise.log(string.format("swipe: taxi road batch=%d distance=%.0f",t.batch,math.sqrt((t.x-t.u)^2+(t.y-t.v)^2)))
if not t.stream then n("STREAMING::REQUEST_MODEL","u64->",Bk.taxiModel) end
t.stream=true
t.phase="load"
elseif t.phase=="load" then
if not n("STREAMING::HAS_MODEL_LOADED","u64->b",Bk.taxiModel) then return end
if n("MISC::IS_POSITION_OCCUPIED","v3,f32,b,b,b,b,b,u64,u64,b->b",t.x,t.y,t.z,5.0,false,true,true,false,false,0,0,false)~=false then
t.taken=(t.taken or 0)+1
if t.taken>3 then return "occupied road" end
t.batch+=1
t.x=nil
t.phase="road"
return
end
local heading=math.atan2(t.x-t.u,t.v-t.y)
if n("VISE::_CREATE_VEHICLE","u64,v3,f32->i32",Bk.taxiModel,t.x,t.y,t.z+0.2,heading)~=1 then return "create refused" end
t.phase="car"
elseif t.phase=="car" then
local car=nearby(Bk.taxiModel,3)
if not car then return end
local model=n("ENTITY::GET_ENTITY_MODEL","h->u64",car)
if type(model)~="string" or string.lower(model)~=string.lower(Bk.taxiModel) then return "wrong car" end
for seat=-1,2 do
if exists(n("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",car,seat)) then return "occupied" end
end
t.car=car
Bk.cab_show(t,"creation")
t.phase="paint"
elseif t.phase=="paint" then
if not exists(t.car) then return "lost car" end
Bk.cab_show(t,"paint")
local vis=n("ENTITY::IS_ENTITY_VISIBLE","h->b",t.car)==true
local gfx=n("VEHICLE::_IS_VEHICLE_GRAPHICS_READY","h->b",t.car)==true
local okr,ru=pcall(n,"VEHICLE::_IS_VEHICLE_READY_FOR_USE","h->b",t.car)
local use=not okr or ru~=false
local alpha=n("ENTITY::GET_ENTITY_ALPHA","h->i32",t.car)
t.waits=(t.waits or 0)+1
t.ready=if vis and gfx and use and alpha==255 then (t.ready or 0)+1 else 0
if t.ready<3 then
if t.waits>=20 then return "Granger not ready" end
return
end
vise.log("swipe: taxi Granger ready, stock")
t.phase="driver"
director:spawn_async({model="s_m_x_aa_taxidriver_00",x=t.x+3,y=t.y,z=t.z,tag="swipe_cab"},function(ped)
if d~=date or d.cab~=t then
if ped then director:release(ped) end
return
end
t.driver=ped
t.phase=if ped then "board" else "failed"
end)
elseif t.phase=="board" then
if not exists(t.car) or not exists(t.driver) then return "no driver" end
if exists(n("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",t.car,-1)) then return "driver occupied" end
n("PED::SET_PED_INTO_VEHICLE","h,h,i32->",t.driver,t.car,-1)
t.phase="passenger"
t.passengerRequested=true
spawn_companion(d.profile,"date",nil,nil,t)
elseif t.phase=="seat" then
if not exists(t.car) or not exists(t.rider) then return "lost passenger" end
if exists(n("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",t.car,2)) then return "seat occupied" end
n("PED::SET_PED_INTO_VEHICLE","h,h,i32->",t.rider,t.car,2)
t.phase="check"
elseif t.phase=="check" then
if not exists(t.car) or not exists(t.driver) or not exists(t.rider) then return "lost seat" end
if n("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",t.car,-1)~=t.driver or
n("VEHICLE::GET_PED_IN_VEHICLE_SEAT","h,i32->h",t.car,2)~=t.rider then return end
Bk.cab_show(t,"start")
local _,x,y=my_pos()
t.px,t.py=x,y
Bk.cab_go(d,t)
t.phase="ride"
mark(d.profile,t.rider,"date")
text_me(d.profile,Lx[756])
elseif t.phase=="ride" then
if not exists(t.car) or not exists(t.driver) or not exists(t.rider) then return "lost cab" end
Bk.cab_show(t,"ride")
local x,y=Bk.coords(t.car)
local me,px,py,pz=my_pos()
if not x or not me then return end
if (px-t.px)^2+(py-t.py)^2>15^2 and (t.moved or 0)<6 then
t.turn=((t.turn or -1)+1)%6
local u,v,h=Bk.road(px,py,pz,true,t.turn)
if u then
t.u,t.v,t.h,t.px,t.py=u,v,h,px,py
t.moved=(t.moved or 0)+1
Bk.cab_go(d,t)
end
end
d.distance=math.floor(math.sqrt((x-t.u)^2+(y-t.v)^2)+0.5)
local you=math.sqrt((x-px)^2+(y-py)^2)
local speed=n("ENTITY::GET_ENTITY_SPEED","h->f32",t.car)
if not speed or speed>=0.7 then t.stopped=nil return end
t.stopped=t.stopped or now
local near=d.distance<6 or you<9
if not near and now-t.stopped>=3 and (t.again or 0)<5 and now-t.since<=40 then
t.again=(t.again or 0)+1
vise.log(string.format("swipe: taxi stood %.0f m from you; driving on",you))
Bk.cab_go(d,t,786475)
return
end
if near or (now-t.since>40 and now-t.stopped>=3) then
t.early=not near
vise.log(string.format("swipe: taxi stops %.0f m from you",you))
n("TASK::TASK_LEAVE_ANY_VEHICLE","h,i32,i32->",t.rider,0,0)
t.phase="exit"
end
elseif t.phase=="exit" then
if not exists(t.rider) then return "lost rider" end
if n("PED::IS_PED_IN_ANY_VEHICLE","h,b->b",t.rider,false)==false then return "arrived" end
elseif t.phase=="failed" then return "spawn failed" end
end
function Bk.cab_tick(d)
local t=d.cab
if now<(t.next or 0) then return end
t.next=now+0.3
local before=t.phase
local ok,why=guarded("taxi_"..before,function() return Bk.cab_step(d,t) end)
if not ok or why or now-t.since>(if before=="ride" then 55 else 12) then
if t.rider and exists(t.rider) and in_vehicle(t.rider) then
Bk.cab_out(t.rider)
t.early=true
end
Bk.cab_end(d,tostring(if ok then why or "timeout" else "error: "..tostring(why)))
elseif before~=t.phase then
vise.log("swipe: taxi "..before.." -> "..t.phase)
t.since=now
end
end
function Bk.guard_tick()
local d=date
if not d or d.cab or now < (d.guard or 0) then return end
d.guard=now + 0.5
local n=vise.native.call
local p=d.profile
local c=companions[p.id]
if c and exists(c.ped) then
d.seen=true
c.look_at=c.look_at or now + 3
if now >= c.look_at then
c.look_at=now + 20
guarded("lookcheck", function()
local v, a = n("ENTITY::IS_ENTITY_VISIBLE", "h->b", c.ped), n("ENTITY::GET_ENTITY_ALPHA", "h->i32", c.ped)
local s="visible=" .. tostring(v) .. " alpha=" .. tostring(a)
if s ~= c.look_said then c.look_said = s vise.log("swipe: body of " .. p.id .. " " .. s) end
if v == false then n("ENTITY::SET_ENTITY_VISIBLE", "h,b->", c.ped, true) end
if type(a) == "number" and a < 255 then n("ENTITY::RESET_ENTITY_ALPHA", "h->", c.ped) end
end)
end
local function yes(name)
local ok, r = pcall(n, name, "h->b", c.ped)
return ok and r == true
end
local okm, most = pcall(n, "ENTITY::GET_ENTITY_MAX_HEALTH", "h->i32", c.ped)
local okh, hp = pcall(n, "ENTITY::GET_ENTITY_HEALTH", "h->i32", c.ped)
local full=okm and type(most) == "number" and most > 0
local down=yes("ENTITY::IS_ENTITY_DEAD") or yes("PED::IS_PED_DEAD_OR_DYING") or yes("PED::IS_PED_INCAPACITATED")
if not down then
if d.back and now > d.back_at + 45 then d.back = nil end
if c.down then
vise.log("swipe: " .. p.name .. " is up again; the date goes on")
c.down=nil
befriend(c.ped, "date")
bring_along(c.ped)
elseif now >= (c.safe or 0) then
c.safe=now + 2
pcall(n, "ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", c.ped, true)
if full and okh and type(hp) == "number" and hp < most then
pcall(n, "ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", c.ped, most, 0, 0, false, false)
end
end
return
end
c.down=(c.down or 0) + 1
if c.down == 1 then
vise.log(string.format("swipe: %s went down (health %s of %s); getting her up", p.name, tostring(hp), tostring(most)))
if Bk.aff then Bk.embrace_cancel("she went down") end
if d.holding then date_action("hands") end
end
if c.down <= 6 then
guarded("revive", function()
n("PED::RESURRECT_PED", "h->", c.ped)
n("PED::REVIVE_INJURED_PED", "h->", c.ped)
n("PED::_REVIVE_DYING_PED", "h->", c.ped)
if full then n("ENTITY::SET_ENTITY_HEALTH", "h,i32,u64,u64,b,b->", c.ped, most, 0, 0, false, false) end
end)
return
end
unmark(p)
director:release(c.ped)
companions[p.id] = nil
end
if d.waiting and d.seen then
companions[p.id] = nil
d.seen,d.spawned = nil,nil
return
end
if not d.seen or now < (d.back_at or 0) then return end
d.back=(d.back or 0) + 1
d.back_at=now + 15
if d.holding then d.holding = false Bk.hold_by_rt = false pcall(Bk.walk_end, "she is gone") end
if d.back > 4 then
vise.log("swipe: " .. p.name .. " could not come back; the date ends")
dismiss(p)
toast("Swipe", p.name .. Lx[722])
return
end
vise.log("swipe: " .. p.name .. " is gone from the world; bringing her back, date " .. tostring(d.fun) .. "/100")
companions[p.id] = nil
spawn_companion(p, "date", nil, function()
if date == d then lucia2_on(p,true) end
end)
end
function Bk.date_home() return date ~= nil and date.atHome == true end
Bk.trip={
pos=function() return my_pos() end,
ped=function(p) local c = companions[p.id] if c and exists(c.ped) then return c.ped end return nil end,
spawn=function(p, at) spawn_companion(p, "date", at) end,
call=function(p,ped)
pcall(NpcDirector.clear_tasks,ped)
bring_along(ped)
end,
join=function(p)
Bk.met(p)
lucia2_on(p,true)
text_me(p, Lx[758])
end,
toast=toast,
current=function() return date end,
}
function Bk.date_tick(dt)
if Bk.R.tick(date) then return end
if date and date.cab then
local d=date
local ok,err=pcall(Bk.cab_tick,d)
if not ok then
vise.log("swipe: taxi interrupted "..tostring(err))
if date==d then dismiss(d.profile) end
end
return
end
if not date then return end
if date.arrived and date.met then
if date.earned.place or now < (date.checkPlace or 0) then return end
date.checkPlace=now+1
local c=companions[date.profile.id]
local _,x,y,z=my_pos()
if not c or not x or not exists(c.ped) then return end
local u,v,h=Bk.coords(c.ped)
if not u or (x-u)^2+(y-v)^2+(z-h)^2>36 then return end
for _,place in ipairs(PLACES) do
if (x-place.x)^2+(y-place.y)^2<25^2 then
Bk.reward(date.profile,"place",20,place.name)
break
end
end
return
end
date_next -= dt
if date_next > 0.0 then return end
date_next=0.5
local _,x,y = my_pos()
if x == nil then return end
local p=date.profile
if not date.place then
local c=companions[p.id]
if now-(date.invited or now)>120 then
dismiss(p)
text_me(p,Lx[757])
return
end
if c and exists(c.ped) then
local u,v,h=Bk.coords(c.ped)
local _,_,_,z=my_pos()
if u and z then
local distance=math.sqrt((x-u)^2+(y-v)^2+(z-h)^2)
date.distance=math.floor(distance+0.5)
if distance<(date.nearest or math.huge)-1 then date.nearest,date.near_t=distance,now end
local me=player_ped()
if distance>=5 and now-(date.near_t or now)>15 and me and not in_vehicle(me) then
date.near_t=now
date.nearest=nil
local oko,ox,oy,oz=pcall(vise.native.call,"ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS","h,v3->v3",me,0.6,-1.8,0.0)
if oko and type(ox)=="number" then
vise.log("swipe: no way to you from "..date.distance.." m; put right behind you")
pcall(vise.native.call,"ENTITY::SET_ENTITY_COORDS_NO_OFFSET","h,v3,b,b,b,f32->",c.ped,ox,oy,oz,false,false,false,0.0)
bring_along(c.ped)
end
end
if distance<5 then
date.arrived=true
Bk.met(p)
text_me(p,Lx[758])
end
end
end
return
end
local dx,dy = x - date.place.x,y - date.place.y
local d2=dx * dx + dy * dy
if date.waiting and not date.spawned and d2 < 150.0 * 150.0 then
date.spawned=true
spawn_companion(p, "date", date.place)
return
end
local c=companions[p.id]
local hd2=math.huge
if c ~= nil and exists(c.ped) then
local okc, hx, hy = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", c.ped, true)
if okc and type(hx) == "number" then hd2 = (x - hx) * (x - hx) + (y - hy) * (y - hy) end
end
local here=if date.waiting then hd2 < 6.0 * 6.0 else d2 < 40.0 * 40.0
if hd2<25 then Bk.met(p) end
if here and hd2<25 then
date.arrived=true
Bk.reward(p,"place",20,Lx[759])
if c ~= nil and exists(c.ped) then
pcall(NpcDirector.clear_tasks,c.ped)
bring_along(c.ped)
lucia2_on(p,true)
end
toast(p.name, Who.g(p, Lx[760] .. Who.l2(p) .. Lx[761]))
end
end
local follow_w={ next = 0.0,far = 0,slow = 0 }
function Bk.follow_tick(dt)
if Bk.embracing then return end
follow_w.next -= dt
if follow_w.next > 0.0 then return end
follow_w.next=2.0
if date == nil or not date.arrived or date.holding then follow_w.far = 0 return end
if now < body.kiss_until + 1.0 or now < body.hug_until + 1.0 then return end
local c=companions[date.profile.id]
local me,x,y,z = my_pos()
if c == nil or me == nil or not exists(c.ped) then return end
local okc, hx, hy = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", c.ped, true)
if not okc or type(hx) ~= "number" then return end
local d=math.sqrt((x - hx) * (x - hx) + (y - hy) * (y - hy))
local mine_car=in_vehicle(me)
if d < 7.0 or (mine_car and d < 12.0) then
follow_w.far,follow_w.slow,follow_w.near = 0,0,nil
return
end
follow_w.far += 1
local moved=follow_w.x == nil or (x - follow_w.x) ^ 2 + (y - follow_w.y) ^ 2 > 9.0
follow_w.x,follow_w.y = x,y
if moved or mine_car or date.atHome or Bk.h2 or follow_w.near == nil or d < follow_w.near - 1.0 or d > follow_w.near + 5.0 then
follow_w.near,follow_w.slow = d,0
else
follow_w.slow += 1
end
if (d > 60.0 or follow_w.slow >= 7) and not mine_car then
follow_w.near,follow_w.slow = nil,0
local bx,by,bz = nil,nil,nil
local oko, ox, oy, oz = pcall(vise.native.call, "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", me, 0.8, -2.0, 0.0)
if oko and type(ox) == "number" then bx, by, bz = ox, oy, oz end
if bx ~= nil then
guarded("teleport", function()
vise.native.call("ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", c.ped, bx, by, bz, false, false, false, 0.0)
end)
log_once("follow_tp", "she got lost " .. math.floor(d) .. " m away; put her behind you")
end
bring_along(c.ped)
follow_w.far=0
return
end
if mine_car then
bring_along(c.ped)
return
end
if follow_w.far == 1 then
bring_along(c.ped)
else
guarded("follow", function()
vise.native.call("TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY", "h,h,f32,f32,f32,f32,i32,f32,b->",
c.ped,me,0.8,-1.2,0.0,3.0,4000,1.5,true)
end)
after(4.2,function()
if date ~= nil and not date.holding and exists(c.ped) then bring_along(c.ped) end
end)
log_once("follow_run", "she fell behind (" .. math.floor(d) .. " m); told her to run to you")
end
end
local HIST_MAX=40
local app
function Bk.app_visible() return app ~= nil and app.visible == true end
function Bk.app_screen() return Bk.app_visible() and app.screen end
local posted={}
local on_match
local match_fx
local function hist_of(id)
local v=Bk.S.get(Who.key("swipe_hist_" .. id))
local out={}
if type(v) == "string" and v ~= "" then
for line in string.gmatch(v, "[^\n]+") do
table.insert(out, { me = string.sub(line, 1, 1) == ">", text = string.sub(line, 2) })
end
end
return out
end
local function hist_add(id,me,text)
local h=hist_of(id)
table.insert(h,{ me = me,text = text })
while #h > HIST_MAX do
table.remove(h,1)
end
local parts={}
for _,m in ipairs(h) do
table.insert(parts, (if m.me then ">" else "<") .. string.gsub(m.text, "\n", " "))
end
Bk.S.set(Who.key("swipe_hist_" .. id), table.concat(parts, "\n"))
end
local function unread(id)
return Bk.S.get(Who.key("swipe_unread_" .. id)) == true
end
local function set_unread(id,on)
Bk.S.set(Who.key("swipe_unread_" .. id), on)
end
local function chat_open_with(id)
return app ~= nil and not Who.away and app.visible and app.screen == "chat" and app.who ~= nil and app.who.id == id
end
local function she_says(profile,body)
body=Bk.H.say(Who.cur,profile.id,Bk.W.say(Who.cur,profile.id,body))
hist_add(profile.id,false,body)
if Who.away then
set_unread(profile.id,true)
return
end
if not chat_open_with(profile.id) then
set_unread(profile.id,true)
message_card(profile.name,body,profile.avatar)
Bk.buzz("msg")
end
end
Bk.she_says=she_says
function Bk.heart_end(reason)
if Bk.traceHeart then
vise.log("swipe: [heart] end "..reason)
Bk.traceHeart=nil
app.rows_cache=nil
end
end
function Bk.heart_frame()
local r=Bk.traceHeart
if date or Who.cur~=r.who or now-r.start>=120 then Bk.heart_end("auto") return end
local me,x,y,z=my_pos()
if not me then return end
local other=partner_ped()
if other==me or not exists(other) then other=nil end
local u,v,h
if other then u,v,h=Bk.coords(other) end
if not u or (x-u)^2+(y-v)^2+(z-h)^2>25^2 then other=nil end
if other and now>=(r.ping or 0) then
r.ping=now+0.8
local function ping(p,key)
local ok,ack=pcall(vise.native.call,"ENTITY::IS_ENTITY_PLAYING_ANIM","h,u32,u32,i32->b",p,0x53575035,key,3)
return ok and ack==true
end
local active=ping(me,0x48454152) and ping(other,0x48454153)
if active~=r.active then
r.active=active
vise.log("swipe: [heart] observers="..tostring(active))
toast("Swipe",if active then Lx[762] else Lx[763])
end
end
local buttons=""
for _,k in ipairs({"LT","RT","X","A","B","Y"}) do
if vise.input.pad_is_down(k) then buttons..=k end
end
local function raw(name,ped)
local id
if ped then id=vise.native.call(name,"h->u32",ped)
else id=vise.native.call(name,"->u32") end
return if type(id)=="number" then string.format("%08X",id) else "?"
end
local function info(p)
if not p then return "missing" end
local ids={}
for _,id in ipairs({163,164,459,460}) do
if vise.native.call("TASK::GET_IS_TASK_ACTIVE","h,i32->b",p,id) then table.insert(ids,id) end
end
return Bk.scene_ref(p).."/"..raw("ENTITY::_GET_LINKED_INTERACTION_HASH_OF_ENTITY",p).."/"..raw("TASK::_GET_SCENARIO_TYPE_OF_POINT_PED_IS_USING",p).."["..table.concat(ids,",").."]"
end
local state="pad="..buttons.." prompt="..raw("PLAYER::_GET_ENTITY_PROMPT_TARGET_HASH").." me="..info(me).." other="..info(other)
if state~=r.last or now>=r.next then
local pos=if other then string.format("%.2f,%.2f,%.2f",u,v,h) else "-"
vise.log(string.format("swipe: [heart] %.2f %s xyz=%.2f,%.2f,%.2f/%s",now-r.start,state,x,y,z,pos))
r.last=state r.next=now+1
end
end
function Bk.address()
return Bk.W.spot(Bk.S.get(Who.key("swipe_home_xyz")))
end
function Bk.home_moved()
if not date or not date.home then return end
date.home=Bk.address()
date.homeCheck,date.atHome,Bk.h2_offer=nil,nil,nil
if date.home then pcall(vise.native.call,"HUD::_SET_NEW_WAYPOINT_AT_COORD","f32,f32,f32,i32->",date.home.x,date.home.y,date.home.z,0) end
end
function Bk.home_watch()
if now<(Bk.hw or 0) or Bk.h2 or Who.swapping then return end
Bk.hw=now+2
local me,x,y,z=my_pos()
local a=if me and z and not in_vehicle(me) then Bk.W.here(Bk.S,Who.key,x,y,z) else nil
local id=a and Who.cur..a.raw
if id~=Bk.hs then Bk.hs=id return end
if not a or not Bk.W.enter(Bk.S,Who.key,a) then return end
Bk.home_moved()
app.rows_cache=nil
vise.log("swipe: [home] in use "..Who.cur.." "..a.raw)
toast("Swipe",Lx[1568]..(Bk.W.name(a) or Who.cur))
end
function Bk.mark_home()
if Bk.h2 then toast("Swipe",Lx[764]) return end
local me,x,y,z=my_pos()
if not me or not z or in_vehicle(me) or (x==0 and y==0 and z==0) then
toast("Swipe",Lx[765]) return
end
local oh,hd=pcall(vise.native.call,"ENTITY::GET_ENTITY_HEADING","h->f32",me)
local pos=string.format("%.2f,%.2f,%.2f,%.3f",x,y,z,if oh and type(hd)=="number" then hd else 0)
Bk.W.enter(Bk.S,Who.key,Bk.W.spot(pos))
Bk.W.keep(Bk.S,Who.key,pos)
Bk.home_moved()
vise.log("swipe: [home] marked "..Who.cur.." "..pos)
toast("Swipe",Lx[766]..Who.cur..Lx[767])
end
function Bk.home_dist(a,x,y)
return (x-a.x)^2+(y-a.y)^2
end
Bk.HOME_PRIV=false
Bk.sharedHome={x=-5365.52,y=3481.05,z=66.74}
function Bk.shared(a)
local b=Bk.sharedHome
return Who.cur=="Lucia" and Bk.home_dist(b,a.x,a.y)<=15^2 and math.abs(b.z-a.z)<5
end
function Bk.privacy(d)
local a=d.home or Bk.address()
if not a then return false,Lx[768] end
local c=companions[d.profile.id]
if not c or not exists(c.ped) then return false,Lx[769] end
local shared=Bk.shared(a)
if not shared and not Bk.HOME_PRIV then return true end
local unknown=if shared then Lx[770] else Lx[771]
local story=Bk.story_for(c)
if not story then return false,unknown end
local x,y,z=Bk.coords(story)
if not x or not y or not z or (x==0 and y==0 and z==0) or not (math.abs(x)+math.abs(y)+math.abs(z)<math.huge) then return false,unknown end
if shared and Bk.home_dist(Bk.sharedHome,x,y)<35^2 and math.abs(z-Bk.sharedHome.z)<12 then
return false,Lx[772]
end
if Bk.home_dist(a,x,y)<35^2 and math.abs(z-a.z)<12 then return false,partner_is..Lx[773] end
return true,Lx[774]
end
Bk.INVITE=75
function Bk.invite(p,aloud)
local d=date
if not d or d.profile.id~=p.id or not d.met or d.fun<Bk.INVITE or d.home or now<(d.no_home or 0) then return end
local safe,why=Bk.privacy(d)
if not safe then toast("Swipe",why) return end
local c=companions[p.id]
local me,x,y,z=my_pos()
local u,v,h=Bk.coords(c.ped)
if not me or not u or (x-u)^2+(y-v)^2+(z-h)^2>36 then
toast("Swipe",Lx[775]) return
end
d.home=Bk.address()
if not d.home then return end
guarded("waypoint",function()
vise.native.call("HUD::_SET_NEW_WAYPOINT_AT_COORD","f32,f32,f32,i32->",d.home.x,d.home.y,d.home.z,0)
end)
if aloud then return true end
hist_add(p.id,true,Lx[776])
she_says(p,Lx[777])
end
function Bk.suspend_home(d,why)
d.home,d.atHome,d.homeCheck,Bk.h2_offer=nil,nil,nil,nil
if Bk.h2 then Bk.h2_stop("privacy") end
if Bk.prompt and Bk.prompt.h2 then drop_group() end
vise.log("swipe: [home] privacy "..why)
toast("Swipe",why..Lx[778])
end
function Bk.home_tick()
local d=date
if not d or not d.home or now<(d.homeCheck or 0) then return end
d.homeCheck=now+0.5
local safe,why=Bk.privacy(d)
if not safe then
Bk.suspend_home(d,why)
return
end
local _,x,y,z=my_pos()
local u,v,h=Bk.coords(companions[d.profile.id].ped)
d.atHome=x and u and Bk.home_dist(d.home,x,y)<15^2 and Bk.home_dist(d.home,u,v)<15^2 and math.abs(z-d.home.z)<4 and math.abs(h-d.home.z)<4 and (x-u)^2+(y-v)^2+(z-h)^2<9
end
Bk.H2_BED={x=-472.07,y=1236.19,z=7.10,rz=-2.4}
function Bk.h2_ask(m,w,c) local o,r=pcall(vise.native.call,"PED::_SET_PARTNER_PED_TARGET","h,h,i32->b",m,w,c) return o and r==true end
function Bk.h2_arm(p) Bk.h2_offer={p=p,t=now+12} end
function Bk.h2_ret(h) if date and date.profile.id==h.p.id and exists(h.ped) then bring_along(h.ped) end end
function Bk.h2_motion(h,on)
if not h or not h.isolated or not exists(h.ped) then return end
local n=vise.native.call
pcall(n,"PED::_SET_PED_KEEP_PARTNER_MOTION","h,b->",h.ped,on)
if lucia2 and lucia2.ped==h.ped then pcall(n,"PED::_SET_ENABLE_BUDDY_MODE","h,b->",h.ped,on) end
end
function Bk.h2_pair(h)
local n=vise.native.call
pcall(n,"ENTITY::SET_ENTITY_NO_COLLISION_ENTITY","h,h,b->",h.ped,h.me,true)
pcall(n,"ENTITY::SET_ENTITY_NO_COLLISION_ENTITY","h,h,b->",h.me,h.ped,true)
if now >= (h.sample or 0) then
h.sample=now+0.5
local x,y,z=Bk.coords(h.me)
local u,v,w=Bk.coords(h.ped)
if z and w then vise.log(string.format("swipe: [home2] %.2f Lucia %.2f %.2f %.2f Jason-role %.2f %.2f %.2f",now-h.bed,x,y,z,u,v,w)) end
end
end
function Bk.h2_stop(why)
local h,m=Bk.h2,player_ped() Bk.h2=nil
if Bk.aff and Bk.aff.home2 then Bk.embrace_cancel("home2 stop") end
if m and h and h.bed then Bk.h2_ask(m,m,0x54000013) end
Bk.h2_motion(h,true)
if h then vise.log("swipe: [home2] "..tostring(why)) if why~="unload" and why~="dismiss" then Bk.h2_ret(h) end end
end
function Bk.h2_start()
local d=date if not d or not d.home or not d.atHome or Bk.h2 then return end
local ok,why=Bk.privacy(d) if not ok then Bk.suspend_home(d,why) return end
local c,m=companions[d.profile.id],player_ped() if not c or not exists(c.ped) or not m then return end
Bk.h2_ver=Bk.h2_ver or Bk.h2_ask(m,m,0x54000010)
if not Bk.h2_ver then toast("Swipe",Lx[779]) return end
Bk.pending=nil if Bk.aff then Bk.embrace_cancel("home2") end
if d.holding then d.holding=false hold_hands(c.ped,m,false) end
drop_group()
Bk.h2={p=d.profile,ped=c.ped,me=m,t0=now,alpha=0}
local x,y,z=Bk.coords(m)
local u,v,w=Bk.coords(c.ped)
if z and w then
Bk.h2.beforeMe={x=x,y=y,z=z,h=Bk.heading(m)}
Bk.h2.beforeNpc={x=u,y=v,z=w,h=Bk.heading(c.ped)}
end
vise.log("swipe: [home2] Y accepted")
end
Bk.keyLento={x=-2352.81,y=-5534.16,z=7.00,h=4.284}
function Bk.h2_land(h)
local elapsed=now-h.cut
if elapsed<0.28 then return end
if not h.landed then
local function stand(p,q)
local ok=pcall(vise.native.call,"ENTITY::SET_ENTITY_COORDS_NO_OFFSET","h,v3,b,b,b,f32->",p,q.x,q.y,q.z,false,false,false,0.0)
if ok and q.h then pcall(vise.native.call,"ENTITY::SET_ENTITY_HEADING","h,f32->",p,q.h) end
return ok
end
local me=stand(h.me,h.exit1)
local npc=stand(h.ped,h.exit2)
h.landed=now
h.success=me and npc
vise.log("swipe: [home2] Key Lento landing "..tostring(h.success))
end
h.alpha=1-Bk.h2_curve((now-h.landed-0.25)/0.75)
if h.alpha<=0 then Bk.h2_finish(h,h.success) end
end
function Bk.h2_bed(h,d,m)
local safe,why=Bk.privacy(d) if not safe then Bk.suspend_home(d,why) return end
local nc,fl,b,a=vise.native.call,math.floor,Bk.H2_BED,d.home
local ox,oy,oz,orz=a.x,a.y,a.z-1.02,a.h
local k=Bk.keyLento
if Bk.home_dist(k,ox,oy)<16 and math.abs(a.z-k.z)<1.5 then
ox,oy,oz,orz=k.x,k.y,k.z-1.02,k.h
h.exit1,h.exit2=h.beforeMe,h.beforeNpc
elseif Bk.home_dist(b,ox,oy)<625 and math.abs(a.z-b.z)<6 then ox,oy,oz,orz=b.x,b.y,b.z,b.rz
elseif not orz then local oh,hd=pcall(nc,"ENTITY::GET_ENTITY_HEADING","h->f32",m) orz=if oh and type(hd)=="number" then hd else 0 end
local function put(t,x,v) pcall(nc,"ENTITY::IS_ENTITY_PLAYING_ANIM","h,u32,u32,i32->b",m,t,bit32.band(fl(x+0.5),0xFFFFFFFF),fl(v+0.5)) end
put(0x53575036,ox*100,oy*100) put(0x53575037,oz*100,orz*1000)
if Who.cur=="Lucia" then h.isolated=true Bk.h2_motion(h,false) end
if not Bk.h2_ask(m,h.ped,0x54000011) then Bk.h2_stop("start failed") toast("Swipe",Lx[780]) return end
h.bed=now
vise.log(string.format("swipe: [home2] start %s %.2f,%.2f,%.2f/%.2f",d.profile.name,ox,oy,oz,orz))
end
function Bk.h2_curve(t)
t=math.clamp(t,0,1)
return t*t*(3-2*t)
end
function Bk.h2_intro(h,d,m)
local c=companions[h.p.id]
if not d.atHome or not c or c.ped~=h.ped then Bk.h2_stop("left home") return end
if not h.sent then
if now<Bk.cool_until then return end
if not h.prepared then
h.prepared=now
local x,y=Bk.coords(m)
local u,v=Bk.coords(h.ped)
if x and u and (x-u)^2+(y-v)^2<0.70^2 then
pcall(vise.native.call,"TASK::TASK_FOLLOW_TO_OFFSET_OF_ENTITY","h,h,f32,f32,f32,f32,i32,f32,b->",h.ped,m,0,1.05,0,1.0,1300,0.12,false)
h.wait=1.55
end
end
if now-h.prepared<(h.wait or 0) then return end
if Bk.partner_busy(m,h.ped) then
if now-h.t0>8 then Bk.h2_stop("busy") toast("Swipe",Lx[781]) end
return
end
h.sent=now
Bk.embrace(h.ped,m,"affection",h.p,nil,true)
if Bk.aff then Bk.aff.home2=true end
return
end
local a=Bk.aff
if a and a.home2 and not h.fade and (a.phase=="native_play" or a.phase=="contact") then
h.fade=now+1.4
vise.log("swipe: [home2] carinho "..a.phase)
end
if not h.fade then
if not a then h.fade=now vise.log("swipe: [home2] no native, fade without IK") end
return
end
h.alpha=Bk.h2_curve((now-h.fade)/2.2)
if h.alpha<1 then return end
if not h.black then h.black=now return end
if now-h.black<0.15 then return end
if a and a.home2 then
if Who.cur=="Lucia" or now-h.black<2.5 then return end
Bk.embrace_cancel("home2 transition")
end
Bk.h2_bed(h,d,m)
end
function Bk.h2_tick()
local d,o=date,Bk.h2_offer
if o and (not d or not d.home or not d.atHome or now>=o.t or d.profile.id~=o.p.id) then Bk.h2_offer=nil if Bk.prompt and Bk.prompt.h2 then drop_group() end end
local h,m=Bk.h2,player_ped() if not h then return end
if not d or not d.home or d.profile.id~=h.p.id or m~=h.me or not exists(h.ped) then Bk.h2_stop("invalid") return end
if h.cut then Bk.h2_land(h) return end
if now-h.t0>=0.8 then
local vi=vise.input local ob,pb=pcall(vi.pad_just_pressed,"B") local ok,kb=pcall(vi.just_pressed,"Backspace")
if (ob and pb==true) or (ok and kb==true) then Bk.h2_stop("cancel") return end
end
if not h.bed then Bk.h2_intro(h,d,m) return end
if h.isolated then Bk.h2_pair(h) end
h.alpha=1-Bk.h2_curve((now-h.bed-1.35)/1.3)
if not Bk.h2_ask(m,h.ped,0x54000012) then
Bk.h2_finish(h,Bk.h2_ask(m,m,0x54000014))
elseif h.exit1 and now-h.bed>=9 then
h.alpha=Bk.h2_curve((now-h.bed-9)/1.2)
if h.alpha==1 then
if not h.dark then h.dark=now return end
if now-h.dark>=0.1 and Bk.h2_ask(m,m,0x54000013) then
h.cut=now
vise.log("swipe: [home2] Key Lento exit")
end
end
end
end
function Bk.h2_finish(h,ok)
Bk.h2=nil Bk.h2_motion(h,true)
if h.isolated and now-h.bed<9 then ok=false vise.log("swipe: [home2] wake interrupted") end
vise.log("swipe: [home2] end "..tostring(ok))
if ok then Bk.reward(h.p,"home2",40,Lx[782]) text_me(h.p,Lx[783]) else toast("Swipe",Lx[784]) end
Bk.h2_ret(h)
end
Who.queue={}
function Who.mail(id)
return Who.key("swipe_mail_" .. id)
end
function Who.save_mail(key,q)
Bk.S.set(key, if q then tostring(math.ceil(q.left*10)) .. ":" .. q.mode .. ":" .. q.text else "")
end
function Who.restore_mail()
Who.queue={}
for _, owner in ipairs({"Jason","Lucia"}) do
for _,p in ipairs(PROFILES) do
local key=(if owner=="Lucia" then "swipe_L_mail_" else "swipe_mail_") .. p.id
local raw=Bk.S.get(key)
if type(raw)=="string" then
local t,m,b = string.match(raw,"^(%d+):(%w+):(.+)$")
if t then Who.queue[key]={owner=owner,p=p,left=tonumber(t)/10,mode=m,text=b} end
end
end
end
end
function Who.schedule(p,mode,text)
local key=Who.mail(p.id)
local count=Who.key("swipe_turn_"..p.id)
local n=get_num(count,0)+1
Bk.S.set(count,n)
local delay=2.5
if n % 4 == 0 then
delay=math.random(45,105) + ((p.hard or 1)-1)*25 - math.clamp(affinity_of(p.id)*2,-10,20)
end
local q={owner=Who.cur,p=p,left=delay,mode=mode,text=text}
Who.queue[key]=q
Who.save_mail(key,q)
end
function Who.status(id)
local q=Who.queue[Who.mail(id)]
if q then return if q.left>3 then Lx[785] else Lx[786] end
if date and date.profile.id==id then
if date.home then return if date.atHome then Lx[787] else Lx[788] end
if date.met then return if date.fun>=75 then Lx[789] elseif date.fun>=40 then Lx[790] else Lx[791] end
if date.waiting and date.spot then return if date.distance then Lx[1562]..date.distance.." m" else Lx[1563] end
if date.place then return Lx[792] end
if date.cab and date.cab.phase=="ride" then
return if date.distance then Lx[793]..date.distance..Lx[794] else Lx[795]
end
return if date.distance then Lx[796]..date.distance.." m" else Lx[797]
end
return affinity_text(id)
end
function Who.thread(id)
local token=Bk.S.get(Who.key("swipe_thread_"..id))
if type(token)~="string" then return nil end
local kind,idx=string.match(token,"^(%a+)(%d+)$")
local c=kind and (CHAT.chains[kind] or Bk.W.chains[kind] or Bk.H.chains(Who.cur,id,kind))
if c then return c[tonumber(idx)] end
return nil
end
function Who.option(p,k)
local own=Bk.H.chains(Who.cur,p.id,"q"..k)
local cursor=Who.key("swipe_cursor_"..p.id.."_"..(if own then "q" else "")..k)
local n=get_num(cursor,0)
local tag=if Bk.W.mandy(Who.cur,p.id) then "m"..k else k
local pool=CHAT.chains[tag] or Bk.W.chains[tag]
local first=if own then #own else 0
local pos=n % (first + #pool + #CHAT.topics[k])
if own and pos<first then return {kind=k,tag="q"..k,line=own[pos+1],idx=pos+1,cursor=cursor,n=n} end
pos-=first
local offset=p.id * 3 + (if Who.cur == "Lucia" then 2 else 0)
local i=if pos < #pool then (pos + offset) % #pool + 1 else pos + 1
return {kind=k,tag=tag,line=pool[i] or CHAT.topics[k][i-#pool],idx=i,cursor=cursor,n=n}
end
function Who.update_mail(dt)
if not Who.restored then Who.restore_mail() Who.restored=true end
Who.mail_tick(dt)
end
function Who.mail_tick(dt)
for key,q in pairs(Who.queue) do
local prev=q.left
q.left=math.max(0,prev-dt)
if math.ceil(prev/5)~=math.ceil(q.left/5) then Who.save_mail(key,q) end
if q.left<=0 and q.owner==Who.cur and ((Who.same or 0)>=4 or (not Who.detected and not Who.swapping and (Who.manual or now>5))) then
local p=q.p
Who.queue[key]=nil
Who.save_mail(key,nil)
if matches[p.id] then
she_says(p,q.text)
if not Who.gave_up(p) then
if q.mode=="step" then
local s=stage_of(p.id)
local stage=Who.script(p)[s]
if stage then
Bk.S.set(Who.key("swipe_asked_"..p.id),s)
hist_add(p.id,false,stage.ask)
end
elseif q.mode~="end" then
Bk.S.set(Who.key("swipe_thread_"..p.id),q.mode)
end
end
if chat_open_with(p.id) then app.rows_cache=nil app.sel=1 end
end
end
end
end
local function waiting_reply(profile)
if Who.queue[Who.mail(profile.id)] then return nil end
local s=stage_of(profile.id)
local stage=Who.script(profile)[s]
if stage == nil then return nil end
if Bk.S.get(Who.key("swipe_asked_" .. profile.id)) ~= s then return nil end
return stage
end
function Bk.again(id) return Bk.S.get(Who.key("swipe_again_" .. id)) == true end
function Bk.chat_done(id) return stage_of(id) > #CHAT or Bk.again(id) end
function Bk.fresh_ask(p)
local stage=waiting_reply(p)
if stage == nil then return end
for _,m in ipairs(hist_of(p.id)) do if not m.me and m.text == stage.ask then return end end
hist_add(p.id,false,stage.ask)
end
local function ask_next(profile)
if Who.queue[Who.mail(profile.id)] then return end
if not matches[profile.id] then return end
local s=stage_of(profile.id)
local stage=Who.script(profile)[s]
if stage == nil then return end
if Bk.S.get(Who.key("swipe_asked_" .. profile.id)) == s then return end
Bk.S.set(Who.key("swipe_asked_" .. profile.id), s)
she_says(profile,stage.ask)
end
local function answer(profile,slot)
local stage=waiting_reply(profile)
if stage == nil then return end
local s=stage_of(profile.id)
local reply=stage.replies[slot]
if reply == nil then return end
if not Bk.again(profile.id) then add_affinity(profile.id,reply[2]) end
hist_add(profile.id,true,reply[1])
Bk.S.set(Who.key("swipe_stage_" .. profile.id), s + 1)
Bk.S.set(Who.key("swipe_asked_" .. profile.id), 0)
Who.schedule(profile,"step",reply[3])
end
Who.talked={}
function Who.talk(p,t)
if Who.queue[Who.mail(p.id)] or Who.thread(p.id) then return end
local line=t.line
hist_add(p.id,true,Who.g(p,line[1]))
Bk.S.set(t.cursor,t.n+1)
local key=Who.cur..p.id
local d=Who.lands(p,t.kind)
if not Who.talked[key] or now-Who.talked[key]>=90 then
Who.talked[key]=now
add_affinity(p.id,d)
end
local mode=if line[4] then t.tag..t.idx else "end"
local response=if line[4] or d>0 then line[2] elseif d<0 then line[3] else CHAT.meh[math.random(1,#CHAT.meh)]
Who.schedule(p,mode,Who.g(p,response))
end
function Who.gave_up(profile)
if (profile.hard or 1) < 2 or affinity_of(profile.id) > -4 then return false end
if companions[profile.id] ~= nil then return false end
local id=profile.id
Bk.S.set(Who.key("swipe_thread_"..id),"")
Bk.S.set(Who.key("swipe_turn_"..id),0)
matches[id] = nil
passed[id] = true
put_set(Who.key("swipe_matches"), matches)
put_set(Who.key("swipe_passed"), passed)
Bk.S.set(Who.key("swipe_stage_" .. id), 1)
Bk.S.set(Who.key("swipe_again_" .. id), false)
Bk.S.set(Who.key("swipe_asked_" .. id), 0)
Bk.S.set(Who.key("swipe_aff_" .. id), 0)
Bk.S.set(Who.key("swipe_hist_" .. id), "")
set_unread(id,false)
if not Who.away then
toast(profile.name, Lx[798])
Who.lost(profile)
end
return true
end
local function resume_chats()
local ver=Bk.S.get(Who.key("swipe_chatv"))
local old=ver ~= 2 and ver ~= 3
for _,p in ipairs(match_list()) do
local s=stage_of(p.id)
if old then
s=if s >= 4 then 99 elseif s == 3 then #CHAT else s
Bk.S.set(Who.key("swipe_stage_" .. p.id), s)
Bk.S.set(Who.key("swipe_asked_" .. p.id), 0)
if s == 1 then Bk.S.set(Who.key("swipe_hist_" .. p.id), "") end
end
if ver==2 and s>=5 and s~=99 then
local asked=Who.key("swipe_asked_"..p.id)
if s==5 and Bk.S.get(asked)==5 then Bk.S.set(asked,#CHAT) end
s=if s==5 then #CHAT else 99
Bk.S.set(Who.key("swipe_stage_"..p.id),s)
end
local stage=Who.script(p)[s]
if not Who.queue[Who.mail(p.id)] and stage ~= nil and Bk.S.get(Who.key("swipe_asked_" .. p.id)) ~= s then
Bk.S.set(Who.key("swipe_asked_" .. p.id), s)
hist_add(p.id,false,stage.ask)
set_unread(p.id,true)
end
end
Bk.S.set(Who.key("swipe_chatv"), 3)
end
local UI="swipe_ui/"
local TABS={ "discover", "matches", "me" }
local TAB_NAME={ discover = Lx[799], matches = Lx.m, me = Lx[800] }
app={
visible=false,
source=nil,
screen="discover",
tab=1,
sel=1,
who=nil,
photo=1,
swipe=nil,
opened_at=0.0,
}
local RECT_DEFAULT={ cx = 0.49,cy = 0.57,h = 0.80 }
local rect={
cx=get_num("swipe_rect_cx", RECT_DEFAULT.cx),
cy=get_num("swipe_rect_cy", RECT_DEFAULT.cy),
h=get_num("swipe_rect_h", RECT_DEFAULT.h),
}
local function save_rect()
Bk.S.set("swipe_rect_cx", rect.cx)
Bk.S.set("swipe_rect_cy", rect.cy)
Bk.S.set("swipe_rect_h", rect.h)
end
local function card_of(p,i)
local cards=p.cards
if cards == nil or #cards == 0 then return nil end
return cards[((i - 1) % #cards) + 1]
end
local shown_now={}
local function discover_list()
local out={}
for _,p in ipairs(PROFILES) do
if Who.fits(p) and not liked[p.id] and not passed[p.id] then
table.insert(out,p)
end
end
for _,p in ipairs(PROFILES) do
if Who.fits(p) and (liked[p.id] or passed[p.id]) and not matches[p.id] and not shown_now[Who.cur .. p.id] then
table.insert(out,p)
end
end
local back={}
for _,p in ipairs(PROFILES) do
local t=shown_now[Who.cur .. p.id]
if type(t) == "number" and now >= t and Who.fits(p) and liked[p.id] and not matches[p.id] then table.insert(back, { p, t }) end
end
table.sort(back,function(a,b) return a[2] < b[2] end)
for _,b in ipairs(back) do table.insert(out,b[1]) end
return out
end
local function next_profile()
return discover_list()[1]
end
local function profile_after(p)
local list=discover_list()
for i,q in ipairs(list) do
if q == p then return list[i + 1] end
end
return list[2]
end
local phone_open
local Scr={
on=Bk.S.get("swipe_inphone") ~= false,
capture=false,buf = nil,cap = 0,pos = 0,seq = 0,
LW=420,LH = 840,dead = false,fails = 0,noreply = 0,answered = false,
st={ state = 0,w = 0,h = 0,fmt = 0,copies = 0,age = 0xFFFFFFFF,cands = 0,ver = 0 },
said=-1,pending = false,ok_at = -100000,
}
Scr.NATIVE="MISC::_GET_CAR_ENTITY_OF_ELEVATOR"
Scr.CALL=0x53575031
Scr.MAGIC=0x31465753
Scr.REPLY=0x31535753
Scr.HDR=80
Scr.STATE_NAME={ [0] = "starting", [1] = "looking for the phone screen", [2] = "screen found", [3] = "drawing in the phone" }
function Scr.need(n)
if Scr.pos + n <= Scr.cap then return true end
local cap=math.max(65536,Scr.cap * 2)
while cap < Scr.pos + n do cap *= 2 end
if cap > 1048576 then return false end
local nb=buffer.create(cap)
if Scr.buf ~= nil then buffer.copy(nb,0,Scr.buf,0,Scr.pos) end
Scr.buf,Scr.cap = nb,cap
return true
end
local function scr_rgba(r,g,b,a)
local function c(v) return math.clamp(math.floor((v or 0) * 255 + 0.5),0,255) end
return c(r) + c(g) * 256 + c(b) * 65536 + c(if a == nil then 1 else a) * 16777216
end
function Scr.rect(x,y,w,h,r,g,b,a,round)
if not Scr.need(25) then return end
local B,p = Scr.buf,Scr.pos
buffer.writeu8(B,p,1)
buffer.writef32(B,p + 1,x); buffer.writef32(B,p + 5,y)
buffer.writef32(B,p + 9,w); buffer.writef32(B,p + 13,h)
buffer.writeu32(B,p + 17,scr_rgba(r,g,b,a))
buffer.writef32(B,p + 21,round or 0)
Scr.pos=p + 25
end
function Scr.outline(x,y,w,h,r,g,b,a,round,th)
if not Scr.need(29) then return end
local B,p = Scr.buf,Scr.pos
buffer.writeu8(B,p,2)
buffer.writef32(B,p + 1,x); buffer.writef32(B,p + 5,y)
buffer.writef32(B,p + 9,w); buffer.writef32(B,p + 13,h)
buffer.writeu32(B,p + 17,scr_rgba(r,g,b,a))
buffer.writef32(B,p + 21,round or 0); buffer.writef32(B,p + 25,th or 1)
Scr.pos=p + 29
end
function Scr.line(x1,y1,x2,y2,r,g,b,a,th)
if not Scr.need(25) then return end
local B,p = Scr.buf,Scr.pos
buffer.writeu8(B,p,3)
buffer.writef32(B,p + 1,x1); buffer.writef32(B,p + 5,y1)
buffer.writef32(B,p + 9,x2); buffer.writef32(B,p + 13,y2)
buffer.writeu32(B,p + 17,scr_rgba(r,g,b,a))
buffer.writef32(B,p + 21,th or 1)
Scr.pos=p + 25
end
function Scr.text(x,y,s,r,g,b,a,code)
s=tostring(s or "")
if #s > 1000 then s = string.sub(s,1,1000) end
local n=#s
if not Scr.need(16 + n) then return end
local B,p = Scr.buf,Scr.pos
buffer.writeu8(B,p,4)
buffer.writef32(B,p + 1,x); buffer.writef32(B,p + 5,y)
buffer.writeu32(B,p + 9,scr_rgba(r,g,b,a))
buffer.writeu8(B,p + 13,code)
buffer.writeu16(B,p + 14,n)
if n > 0 then buffer.writestring(B,p + 16,s) end
Scr.pos=p + 16 + n
end
function Scr.image(path,x,y,w,h,a)
path=tostring(path)
local n=#path
if n == 0 or n > 190 or not Scr.need(23 + n) then return end
local B,p = Scr.buf,Scr.pos
buffer.writeu8(B,p,5)
buffer.writef32(B,p + 1,x); buffer.writef32(B,p + 5,y)
buffer.writef32(B,p + 9,w); buffer.writef32(B,p + 13,h)
buffer.writef32(B,p + 17,a or 1)
buffer.writeu16(B,p + 21,n)
buffer.writestring(B,p + 23,path)
Scr.pos=p + 23 + n
end
function Scr.text2(x,y,s,px,bold,r,g,b,a)
if #s > 1000 then s = string.sub(s,1,1000) end
local n=#s
if n == 0 or not Scr.need(20 + n) then return end
local B,p = Scr.buf,Scr.pos
buffer.writeu8(B,p,8)
buffer.writef32(B,p + 1,x); buffer.writef32(B,p + 5,y)
buffer.writeu32(B,p + 9,scr_rgba(r,g,b,a))
buffer.writeu8(B,p + 13,if bold then 1 else 0)
buffer.writef32(B,p + 14,px)
buffer.writeu16(B,p + 18,n)
buffer.writestring(B,p + 20,s)
Scr.pos=p + 20 + n
end
function Scr.image2(path,x,y,w,h,a,round)
path=tostring(path)
local n=#path
if n == 0 or n > 190 or not Scr.need(27 + n) then return end
local B,p = Scr.buf,Scr.pos
buffer.writeu8(B,p,9)
buffer.writef32(B,p + 1,x); buffer.writef32(B,p + 5,y)
buffer.writef32(B,p + 9,w); buffer.writef32(B,p + 13,h)
buffer.writef32(B,p + 17,a or 1); buffer.writef32(B,p + 21,round or 0)
buffer.writeu16(B,p + 25,n)
buffer.writestring(B,p + 27,path)
Scr.pos=p + 27 + n
end
function Scr.grad(x,y,w,h,c1,c2,round)
if not Scr.need(29) then return end
local B,p = Scr.buf,Scr.pos
buffer.writeu8(B,p,10)
buffer.writef32(B,p + 1,x); buffer.writef32(B,p + 5,y)
buffer.writef32(B,p + 9,w); buffer.writef32(B,p + 13,h)
buffer.writeu32(B,p + 17,scr_rgba(c1[1],c1[2],c1[3],c1[4]))
buffer.writeu32(B,p + 21,scr_rgba(c2[1],c2[2],c2[3],c2[4]))
buffer.writef32(B,p + 25,round or 0)
Scr.pos=p + 29
end
function Scr.rot(deg,x,y)
if not Scr.need(13) then return end
local B,p = Scr.buf,Scr.pos
buffer.writeu8(B,p,11)
buffer.writef32(B,p + 1,deg); buffer.writef32(B,p + 5,x); buffer.writef32(B,p + 9,y)
Scr.pos=p + 13
end
function Scr.unrot()
if not Scr.need(1) then return end
buffer.writeu8(Scr.buf,Scr.pos,12)
Scr.pos += 1
end
function Scr.clip(x,y,w,h)
if not Scr.need(17) then return end
local B,p = Scr.buf,Scr.pos
buffer.writeu8(B,p,6)
buffer.writef32(B,p + 1,x); buffer.writef32(B,p + 5,y)
buffer.writef32(B,p + 9,w); buffer.writef32(B,p + 13,h)
Scr.pos=p + 17
end
function Scr.pop()
if not Scr.need(1) then return end
buffer.writeu8(Scr.buf,Scr.pos,7)
Scr.pos += 1
end
function Scr.frame(fn,ahead,extra)
if Scr.dead or Scr.pending then return false end
Scr.pos=0
if not Scr.need(Scr.HDR) then return false end
Scr.pos=Scr.HDR
Scr.capture=true
local ok,err = pcall(fn)
Scr.capture=false
if not ok then
log_once("scr_draw", "phone screen frame failed: " .. tostring(err))
return false
end
local B=Scr.buf
Scr.seq=(Scr.seq + 1) % 1000000000
local flip=get_num("swipe_scr_flip", 0)
local flags=(if ahead then 8 else 1) + (extra or 0)
if flip == 1 or flip == 3 then flags += 2 end
if flip == 2 or flip == 3 then flags += 4 end
buffer.writeu32(B,0,Scr.MAGIC)
buffer.writeu32(B,4,Scr.pos)
buffer.writeu32(B,8,Scr.seq)
buffer.writeu32(B,12,flags)
buffer.writef32(B,16,Scr.LW); buffer.writef32(B,20,Scr.LH)
buffer.writef32(B,24,0); buffer.writef32(B,28,0)
buffer.writef32(B,32,1); buffer.writef32(B,36,1)
Scr.pending=true
return true
end
function Scr.send()
if not Scr.pending or Scr.dead then return false end
Scr.pending=false
local B=Scr.buf
buffer.fill(B,40,0,40)
local okc, cerr = pcall(vise.native.call, Scr.NATIVE, "buf,u32->h", B, Scr.CALL)
if not okc then
Scr.fails += 1
log_once("scr_call", "phone screen call failed: " .. tostring(cerr))
if Scr.fails >= 5 then
Scr.dead=true
vise.log("swipe: phone screen plugin unreachable; the app stays on the flat overlay")
end
return false
end
Scr.fails=0
if buffer.readu32(B,40) ~= Scr.REPLY then
Scr.noreply += 1
if not Scr.answered and Scr.noreply >= 120 then
Scr.dead=true
vise.log("swipe: swipe-screen.asi did not answer; the app stays on the flat overlay")
end
return false
end
Scr.answered=true
Scr.ok_at=prof.now()
local st=Scr.st
st.state=buffer.readu32(B,44)
st.w=buffer.readu32(B,48); st.h = buffer.readu32(B,52)
st.fmt=buffer.readu32(B,56); st.copies = buffer.readu32(B,60)
st.age=buffer.readu32(B,64); st.cands = buffer.readu32(B,68)
st.ver=buffer.readu32(B,72)
if st.w > 0 and st.h > 0 then Scr.LH = Scr.LW * st.h / st.w end
if st.state ~= Scr.said then
Scr.said=st.state
vise.log(string.format("swipe: phone screen: %s (texture %dx%d format %d, %d candidates, %d copies, plugin v%d)",
Scr.STATE_NAME[st.state] or tostring(st.state),st.w,st.h,st.fmt,st.cands,st.copies,st.ver))
end
if app.visible and app.source == "tile" and not Scr.shown
and st.state == 3 and st.copies > (Scr.open_copies or 0) and st.age < 400 then
Scr.shown=true
Scr.stale_ms,Scr.stale_retried = nil,false
Bk.phone_overlay(true)
Bk.nav_settle()
Bk.phone_debounce()
vise.log(string.format("swipe: phone screen first copy in %d ms (retries=%d, state=%d, cands=%d, copies=%d)",
math.floor(prof.now() - (Scr.open_ms or prof.now()) + 0.5),Scr.open_retries or 0,st.state,st.cands,st.copies))
end
return true
end
function Scr.raw(flags)
Scr.pos=0
if not Scr.need(Scr.HDR) then return false end
Scr.pos=Scr.HDR
buffer.fill(Scr.buf,0,0,Scr.HDR)
buffer.writeu32(Scr.buf,0,Scr.MAGIC)
buffer.writeu32(Scr.buf,4,Scr.HDR)
buffer.writeu32(Scr.buf,12,flags or 0)
Scr.pending=true
return Scr.send()
end
function Scr.push_now(reset)
if Scr.dead or not Scr.on then return end
Scr.pending=false
local extra=if reset then 16 else 0
if Scr.st.ver >= 4 then
if Scr.frame(function() Bk.P.draw(Scr.LW,Scr.LH) end,false,extra) then Scr.send() end
else
Scr.raw(1 + extra)
end
end
function Bk.no_hud()
return prof.now() - (Bk.hud_t or -100000) > 700
end
function Scr.lost(never)
Scr.miss=(Scr.miss or 0) + (if never then 2 else 1)
if Bk.no_hud() then
vise.log("swipe: neither the phone screen nor on_hud works here; closing")
toast("Swipe", Lx[836])
return Bk.app_close()
end
if Scr.miss < 2 then return Bk.app_close() end
Scr.dead=true
Bk.phone_overlay(true)
vise.log("swipe: the phone screen failed; the app opens over the phone now")
end
function Scr.is_opening()
return app.visible and app.source == "tile" and Scr.on and not Scr.dead and not Scr.shown
end
function Scr.watch_open()
if not app.visible or app.source ~= "tile" or not Scr.on or Scr.dead then return end
local t=prof.now()
if Scr.shown and Bk.no_hud() and t - (Scr.ok_at or -100000) >= 60 then Scr.push_now(false) end
if not Scr.shown then
if not phone_open() and t - (Scr.open_ms or t) > 600 then Bk.app_close(); return end
if phone_open() and not Scr.pending and t - (Scr.ok_at or -100000) >= 60 then Scr.push_now(false) end
if Scr.shown then return end
local el=t - (Scr.open_ms or t)
if (Scr.open_retries or 0) == 0 and el >= 900 then
Scr.open_retries,Scr.open_retry_ms,Scr.open_copies = 1,t,Scr.st.copies
vise.log(string.format("swipe: phone screen no copy in %d ms (state=%d cands=%d); retrying", math.floor(el + 0.5), Scr.st.state, Scr.st.cands))
Scr.push_now(true)
elseif (Scr.open_retries or 0) >= 1 and t - (Scr.open_retry_ms or Scr.open_ms or t) >= (if Scr.st.state == 0 then 1000 else 3500) then
if Scr.st.state == 0 then
Scr.dead=true
Bk.phone_overlay(true)
vise.log("swipe: phone screen plugin is off; the app opens over the phone instead")
return
end
vise.log(string.format("swipe: phone screen failed after %d ms (state=%d cands=%d)", math.floor(el + 0.5), Scr.st.state, Scr.st.cands))
Scr.lost(true)
end
elseif Scr.live() then
Scr.stale_ms,Scr.stale_retried = nil,false
if t - (Scr.open_ms or t) > 5000 then Scr.miss = 0 end
else
Scr.stale_ms=Scr.stale_ms or t
local st_el=t - Scr.stale_ms
if not Scr.stale_retried and st_el >= 1000 then
Scr.stale_retried=true
vise.log("swipe: phone screen stalled 1000 ms; re-syncing")
Scr.push_now(true)
elseif st_el >= 2200 then
vise.log("swipe: phone screen lost; closing")
Scr.lost()
end
end
end
function Scr.idle()
if Scr.dead or not Scr.on then return end
local open=phone_open()
if Scr.was_open and not open then
Scr.was_open=false
if Scr.answered then Scr.raw(16) end
return
elseif open and not Scr.was_open then
Scr.was_open=true
Scr.idle_at=nil
end
local t=prof.now()
if t - (Scr.idle_at or -100000) < (if open and Scr.st.state < 2 then 100 else 250) then return end
Scr.idle_at=t
if not open and Scr.hello then return end
if open and Scr.hello and Scr.st.ver >= 4 then
Who.first()
if Scr.frame(function() Bk.P.draw(Scr.LW,Scr.LH) end,true) and Scr.send() then Scr.hello = true end
elseif Scr.raw(0) then
Scr.hello=true
end
end
function Scr.mine()
if not Scr.on or Scr.dead then return false end
local t=prof.now()
if Scr.live() then
Scr.wait_from,Scr.flat = nil,false
return true
end
if Scr.flat then return false end
if Scr.wait_from == nil or t - (Scr.wait_seen or 0) > 1000 then Scr.wait_from = t end
Scr.wait_seen=t
if t - Scr.wait_from > 3000 then
Scr.flat=true
vise.log("swipe: the phone screen did not take the app in 3 s; using the flat overlay (plugin state " .. tostring(Scr.st.state) .. ")")
return false
end
return true
end
function Scr.live()
return not Scr.dead and Scr.st.state == 3 and Scr.st.age < 400
and prof.now() - Scr.ok_at < 500
end
local FONT_BIG,FONT_MED,FONT_SMALL = nil,nil,nil
local fonts_checked=false
local font_try={}
do
local function load(name,size)
if type(vise.ui) ~= "table" or type(vise.ui.load_font) ~= "function" then return nil end
local tried={}
for _, path in ipairs({ "swipe_ui/fonts/" .. name, "scripts/swipe_ui/fonts/" .. name, "C:/Windows/Fonts/" .. name }) do
local ok,id = pcall(vise.ui.load_font,path,size)
if ok and type(id) == "number" and id >= 0 and id == math.floor(id) then
log_once("fontok", "load_font works with '" .. path .. "'")
return id
end
table.insert(tried, path .. "=" .. tostring(id))
end
log_once("font", "load_font gave no font (" .. table.concat(tried, ", ") .. "); using the default font")
return nil
end
font_try.big=load("segoeuib.ttf", 30)
font_try.med=load("segoeuib.ttf", 21)
font_try.small=load("segoeui.ttf", 18)
end
local function check_fonts()
if fonts_checked then return end
local function usable(id)
if id == nil then return nil end
local ok, w, h = pcall(vise.ui.measure_text, "Swipe", id)
if ok and type(w) == "number" and w > 0 and type(h) == "number" and h > 0 then return id end
return nil
end
FONT_BIG,FONT_MED,FONT_SMALL = usable(font_try.big),usable(font_try.med),usable(font_try.small)
fonts_checked=true
vise.log(string.format("swipe: fonts big=%s med=%s small=%s", tostring(FONT_BIG), tostring(FONT_MED), tostring(FONT_SMALL)))
end
local function font_code(font)
if font == nil then return 0 end
if font == FONT_BIG then return 1 end
if font == FONT_MED then return 2 end
if font == FONT_SMALL then return 3 end
return 0
end
local function text(x,y,s,r,g,b,a,font)
s=Who.flat(s)
if Scr.capture then
Scr.text(x,y,s,r,g,b,a,font_code(font))
return
end
if font ~= nil then
local ok=pcall(vise.ui.draw_text,x,y,s,r,g,b,a,font)
if ok then return end
end
pcall(vise.ui.draw_text,x,y,s,r,g,b,a)
end
local function measure(s,font)
s=Who.flat(s)
if font ~= nil then
local ok,w,h = pcall(vise.ui.measure_text,s,font)
if ok and type(w) == "number" then return w, h end
end
local ok,w,h = pcall(vise.ui.measure_text,s)
if ok and type(w) == "number" then return w, h end
return #s * 7,13
end
local function wrap(s,maxw,font)
local lines, line = {}, ""
for word in string.gmatch(s, "%S+") do
local try=if line == "" then word else line .. " " .. word
if measure(try, font) > maxw and line ~= "" then
table.insert(lines,line)
line=word
else
line=try
end
end
if line ~= "" then table.insert(lines, line) end
return lines
end
local function box(x,y,w,h,r,g,b,a,round)
if Scr.capture then
Scr.rect(x,y,w,h,r,g,b,a,round or 0)
return
end
pcall(vise.ui.draw_rect,x,y,w,h,r,g,b,a,round or 0)
end
local function line(x1,y1,x2,y2,r,g,b,a,th)
if Scr.capture then
Scr.line(x1,y1,x2,y2,r,g,b,a,th)
return
end
pcall(vise.ui.draw_line,x1,y1,x2,y2,r,g,b,a,th)
end
local function outline(x,y,w,h,r,g,b,a,round,th)
if Scr.capture then
Scr.outline(x,y,w,h,r,g,b,a,round,th)
return
end
pcall(vise.ui.draw_rect_outline,x,y,w,h,r,g,b,a,round,th)
end
local function clip_push(x,y,w,h)
if Scr.capture then
Scr.clip(x,y,w,h)
return
end
pcall(vise.ui.push_clip_rect,x,y,w,h)
end
local function clip_pop()
if Scr.capture then
Scr.pop()
return
end
pcall(vise.ui.pop_clip_rect)
end
local function image(path,x,y,w,h,a)
if path == nil then return false end
if Scr.capture then
Scr.image(path,x,y,w,h,a or 1)
return true
end
local ok,drawn = pcall(vise.ui.draw_image,path,x,y,w,h,1,1,1,a or 1)
return ok and drawn == true
end
Bk.dev=nil
Bk.dev_next=0.0
Bk.PAD_BTNS={ "A", "B", "X", "Y", "LB", "RB", "LT", "RT", "DPAD_UP", "DPAD_DOWN", "DPAD_LEFT", "DPAD_RIGHT", "START", "VIEW", "LS", "RS" }
Bk.KB_KEYS={ "W", "A", "S", "D", "ENTER", "BACKSPACE", "Q", "E", "R", "F", "SPACE", "CTRL", "UP", "DOWN", "LEFT", "RIGHT", "END", "SHIFT", "RMB" }
function Bk.pad_family()
if Bk.family ~= nil and now < Bk.family_until then return Bk.family end
local fam="xbox"
local okt,t = pcall(vise.input.pad_type)
local okn,n = pcall(vise.input.pad_name)
local id=string.lower((if okt then tostring(t) else "") .. " " .. (if okn then tostring(n) else ""))
if string.find(id, "dual", 1, true) or string.find(id, "playstation", 1, true)
or string.find(id, "ps4", 1, true) or string.find(id, "ps5", 1, true) then
fam="ps"
end
if Bk.family_logged ~= id then
Bk.family_logged=id
vise.log("swipe: controller '" .. id .. "' -> " .. fam .. " buttons")
end
Bk.family=fam
Bk.family_until=now + 5.0
return fam
end
function Bk.device_tick()
local okc,con = pcall(vise.input.pad_connected)
if not okc or con ~= true then
Bk.dev="kb"
return
end
for _,k in ipairs(Bk.KB_KEYS) do
local ok,d = pcall(vise.input.is_down,k)
if ok and d == true then Bk.dev = "kb"; return end
end
for _,b in ipairs(Bk.PAD_BTNS) do
local ok,d = pcall(vise.input.pad_is_down,b)
if ok and d == true then Bk.dev = "pad"; return end
end
if Bk.dev == nil then Bk.dev = "pad" end
end
function Bk.device()
if Bk.dev ~= "pad" then return "kb" end
return Bk.pad_family()
end
Bk.PS_NAME={ LB = "L1", RB = "R1", LT = "L2", RT = "R2", START = "OPTIONS", VIEW = "CREATE" }
function Bk.glyph(x,y,h,pad,key)
local dev=Bk.device()
local font=FONT_SMALL
if dev == "kb" or pad == nil then
local label=key or "?"
local kw,kh = measure(label,font)
local w=math.max(h,kw + 12)
box(x,y,w,h,1,1,1,0.95,6)
text(x + (w - kw) / 2,y + (h - kh) / 2,label,0.08,0.08,0.1,1,font)
return w
end
local face=pad == "A" or pad == "B" or pad == "X" or pad == "Y"
if face then
box(x,y,h,h,1,1,1,0.95,h / 2)
local cx,cy,r = x + h / 2,y + h / 2,h * 0.26
local dk=0.08
if dev == "ps" then
local th=math.max(1.5,h * 0.08)
if pad == "A" then
line(cx - r,cy - r,cx + r,cy + r,dk,dk,dk,1,th)
line(cx - r,cy + r,cx + r,cy - r,dk,dk,dk,1,th)
elseif pad == "B" then
outline(cx - r,cy - r,r * 2,r * 2,dk,dk,dk,1,r,th)
elseif pad == "X" then
outline(cx - r * 0.9,cy - r * 0.9,r * 1.8,r * 1.8,dk,dk,dk,1,0,th)
else
local top,bl,br = cy - r,cy + r * 0.8,cy + r * 0.8
line(cx,top,cx - r,bl,dk,dk,dk,1,th)
line(cx - r,bl,cx + r,br,dk,dk,dk,1,th)
line(cx + r,br,cx,top,dk,dk,dk,1,th)
end
else
local kw,kh = measure(pad,font)
text(cx - kw / 2,cy - kh / 2,pad,dk,dk,dk,1,font)
end
return h
end
local label=if dev == "ps" then (Bk.PS_NAME[pad] or pad) else pad
label=string.gsub(label, "DPAD_", "")
local kw,kh = measure(label,font)
local w=math.max(h,kw + 14)
box(x - 2,y - 2,w + 4,h + 4,1,1,1,0.9,8)
box(x,y,w,h,0.12,0.12,0.14,0.95,6)
text(x + (w - kw) / 2,y + (h - kh) / 2,label,1,1,1,1,font)
return w
end
function Bk.hints(x,y,h,list,r,g,b)
local cx=x
for _,it in ipairs(list) do
local w=Bk.glyph(cx,y,h,it[1],it[2])
cx += w + 5
local tw,th = measure(it[3],FONT_SMALL)
text(cx,y + (h - th) / 2,it[3],r,g,b,0.95,FONT_SMALL)
cx += tw + 14
end
end
local function ease_out(t)
t=math.clamp(t,0,1)
return 1 - (1 - t) * (1 - t) * (1 - t)
end
local function viewport()
local ok,vw,vh = pcall(vise.ui.viewport_size)
if not ok or type(vw) ~= "number" or vw <= 0 then return 1920, 1080 end
return vw,vh
end
function phone_open()
if type(vise.gameui) ~= "table" or type(vise.gameui.phone) ~= "table" then return false end
local ok,open = pcall(vise.gameui.phone.is_open)
return ok and open == true
end
function Bk.clock_text()
local okh, hh = pcall(vise.native.call, "CLOCK::GET_CLOCK_HOURS", "->i32")
local okm, mm = pcall(vise.native.call, "CLOCK::GET_CLOCK_MINUTES", "->i32")
if okh and okm and type(hh) == "number" and type(mm) == "number" then
return string.format("%02d:%02d", hh, mm)
end
return ""
end
local PHONE_L,PHONE_W = 0.150,0.072
local last_vw,last_vh = 1920,1080
local trk={ phone = nil,find_next = 0.0,long = nil,short = nil,ok = false,t = -10.0,
x=0.0,y = 0.0,w = 0.0,h = 0.0,outline = false }
local cal={
dx=get_num("swipe_trk_dx", 0.0), dy = get_num("swipe_trk_dy", 0.0),
s=get_num("swipe_trk_s", 0.92), ws = get_num("swipe_trk_ws", 1.0),
}
local function save_cal()
Bk.S.set("swipe_trk_dx", cal.dx)
Bk.S.set("swipe_trk_dy", cal.dy)
Bk.S.set("swipe_trk_s", cal.s)
Bk.S.set("swipe_trk_ws", cal.ws)
end
local function w2s(x,y,z)
local bx,by = buffer.create(8),buffer.create(8)
local ok, on = pcall(vise.native.call, "GRAPHICS::GET_SCREEN_COORD_FROM_WORLD_COORD", "v3,buf,buf->b", x, y, z, bx, by)
if not ok or on ~= true then return nil,nil end
return buffer.readf32(bx,0) * last_vw,buffer.readf32(by,0) * last_vh
end
local function offset_of(h,ox,oy,oz)
local ok, x, y, z = pcall(vise.native.call, "ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", "h,v3->v3", h, ox, oy, oz)
if ok and type(x) == "number" and type(y) == "number" and type(z) == "number" then return x, y, z end
return nil,nil,nil
end
local function find_phone()
local me=player_ped()
if me == nil then return nil, "no player", 0 end
local okm, model = pcall(vise.native.call, "MOBILE::_GET_MOBILE_PHONE_MODEL_FOR_PED", "h->u64", me)
if not okm or type(model) ~= "number" then model = 0 end
for _, nat in ipairs({ "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_RIGHT_HAND", "ENTITY::_GET_ENTITY_ATTACHED_TO_PED_LEFT_HAND" }) do
local ok, h = pcall(vise.native.call, nat, "h->h", me)
if ok and type(h) == "string" and exists(h) then
local oke, em = pcall(vise.native.call, "ENTITY::GET_ENTITY_MODEL", "h->u64", h)
if model == 0 or (oke and em == model) then
return h, nat .. " model " .. tostring(if oke then em else "?"), model
end
end
end
if model ~= 0 then
local _,x,y,z = my_pos()
if x ~= nil then
local ok, h = pcall(vise.native.call, "OBJECT::GET_CLOSEST_OBJECT_OF_TYPE", "v3,f32,u64,u64,b->h",
x,y,z,2.5,model,0,false)
if ok and type(h) == "string" and exists(h) then
return h, "closest object of the phone model", model
end
end
end
return nil, "not found (phone model " .. tostring(model) .. ")", model
end
Bk.find_phone=find_phone
local function pick_axes(h)
local cx,cy,cz = offset_of(h,0,0,0)
if cx == nil then return false end
local sx,sy = w2s(cx,cy,cz)
if sx == nil then return false end
local len,vert = {},{}
local units={ { 0.1,0,0 },{ 0,0.1,0 },{ 0,0,0.1 } }
for i,u in ipairs(units) do
local ex,ey,ez = offset_of(h,u[1],u[2],u[3])
if ex == nil then return false end
local px,py = w2s(ex,ey,ez)
if px == nil then return false end
local dx,dy = px - sx,py - sy
len[i] = math.sqrt(dx * dx + dy * dy)
vert[i] = if len[i] > 0 then math.abs(dy) / len[i] else 0
end
local thin=1
for i = 2,3 do
if len[i] < len[thin] then thin = i end
end
local a,b = (thin % 3) + 1,((thin + 1) % 3) + 1
local was=tostring(trk.long) .. tostring(trk.short)
if vert[a] >= vert[b] then trk.long,trk.short = a,b else trk.long,trk.short = b,a end
if was == tostring(trk.long) .. tostring(trk.short) then return true end
vise.log(string.format("swipe: phone axes long=%d short=%d thin=%d (screen lengths %.0f %.0f %.0f)",
trk.long,trk.short,thin,len[1],len[2],len[3]))
return true
end
local function axis_vec(i,v)
if i == 1 then return v,0,0 elseif i == 2 then return 0,v,0 end
return 0,0,v
end
local function track_tick(dt)
if trk.phone ~= nil and not exists(trk.phone) then
trk.phone,trk.long,trk.short = nil,nil,nil
end
if trk.phone == nil then
trk.find_next -= dt
if trk.find_next > 0.0 then
trk.ok=false
return
end
trk.find_next=0.5
local h,how = find_phone()
log_once("phone_" .. tostring(h ~= nil), "game phone " .. (if h ~= nil then "found via " else "") .. tostring(how))
trk.phone=h
trk.found_at=now
trk.repick=0.0
end
if trk.phone == nil then
trk.ok=false
return
end
trk.repick=(trk.repick or 0.0) - dt
if trk.long == nil or (now - (trk.found_at or 0.0) < 2.0 and trk.repick <= 0.0) then
trk.repick=0.3
if not pick_axes(trk.phone) and trk.long == nil then
trk.ok=false
return
end
end
local hl,hw = PHONE_L * cal.s / 2,PHONE_W * cal.s * cal.ws / 2
local minx,miny,maxx,maxy = math.huge,math.huge,-math.huge,-math.huge
for _,c in ipairs({ { 1,1 },{ 1,-1 },{ -1,1 },{ -1,-1 } }) do
local lx,ly,lz = axis_vec(trk.long,c[1] * hl)
local sx,sy,sz = axis_vec(trk.short,c[2] * hw)
local wx,wy,wz = offset_of(trk.phone,lx + sx,ly + sy,lz + sz)
if wx == nil then trk.ok = false return end
local px,py = w2s(wx,wy,wz)
if px == nil then trk.ok = false return end
minx,miny = math.min(minx,px),math.min(miny,py)
maxx,maxy = math.max(maxx,px),math.max(maxy,py)
end
local w,h = maxx - minx,maxy - miny
if w < 20 or h < 30 or h / w < 1.1 or h / w > 4.0 then
log_once("trk_shape", string.format("tracked phone shape refused (%.0fx%.0f); using the fixed phone", w, h))
trk.ok=false
return
end
local x,y = minx + cal.dx * w,miny + cal.dy * h
if trk.ok and now - trk.t < 0.25 then
local k=0.35
x=trk.x + (x - trk.x) * (1 - k)
y=trk.y + (y - trk.y) * (1 - k)
w=trk.w + (w - trk.w) * (1 - k)
h=trk.h + (h - trk.h) * (1 - k)
end
trk.x,trk.y,trk.w,trk.h = x,y,w,h
trk.last_x,trk.last_y,trk.last_w,trk.last_h,trk.last_t = x,y,w,h,now
trk.ok,trk.t = true,now
log_once("trk_ok", string.format("phone tracked on screen: %.0fx%.0f at %.0f,%.0f", w, h, x, y))
end
local function tracking()
return trk.ok and now - trk.t < 0.25
end
function Bk.phone_screen_rect()
local vw,vh = viewport()
last_vw,last_vh = vw,vh
if tracking() then
return trk.x,trk.y,trk.w,trk.h,true
end
if phone_open() then
if trk.last_t ~= nil and now - trk.last_t < 1.0 and trk.last_w ~= nil and trk.last_w > 20 then
return trk.last_x,trk.last_y,trk.last_w,trk.last_h,true
end
local P=type(vise.gameui) == "table" and vise.gameui.phone or nil
if type(P) == "table" and type(P.screen_rect) == "function" then
local okr,rx,ry,rw,rh = pcall(P.screen_rect)
if okr and type(rx) == "number" and type(ry) == "number" and type(rw) == "number" and type(rh) == "number"
and rw > 0.05 and rh > 0.1 then
return rx * vw,ry * vh,rw * vw,rh * vh,true
end
end
end
local h=rect.h * vh
local w=h * 0.49
return rect.cx * vw - w / 2,rect.cy * vh - h / 2,w,h,false
end
function Bk.phone_overlay(on)
local P=type(vise.gameui) == "table" and vise.gameui.phone or nil
if type(P) ~= "table" or type(P.overlay_set) ~= "function" then return end
if on then
if not phone_open() then return end
local tok=if type(Bk.tile_token) == "number" and Bk.tile_token > 0 then Bk.tile_token else 1
local ok, r, err = pcall(P.overlay_set, tok, true, "Swipe")
if ok and r == true then
Bk.overlay_token=tok
log_once("ov_on", "phone overlay state active (token " .. tostring(tok) .. ")")
else
log_once("ov_err", "phone overlay_set on refused: " .. tostring(if ok then err else r))
end
elseif Bk.overlay_token ~= nil then
local tok=Bk.overlay_token
Bk.overlay_token=nil
pcall(P.overlay_set,tok,false)
end
end
function Bk.out_text(p)
local c=companions[p.id]
if date ~= nil or c ~= nil and exists(c.ped) or Who.busy(p) then return nil end
local a,need = affinity_of(p.id),Who.hard(p).date
return if a >= need then Lx[1533] else Lx[1533] .. " (" .. math.max(0, a) .. "/" .. need .. ")"
end
function Bk.out_rows(rows,p)
if date == nil or date.profile.id ~= p.id then
local t=Bk.out_text(p)
if t then table.insert(rows, { text = t, act = "out" }) end
return
end
if date.met and not date.home then
if date.fun>=Bk.INVITE then
table.insert(rows,{text=Lx[809],act="invite_home"})
else
table.insert(rows,{text=Lx[810]..Bk.INVITE..Lx[811],act="none"})
end
end
if date.waiting and date.spot then table.insert(rows, { text = Lx[1544], act = "remap" }) end
local c=companions[p.id]
if c ~= nil and not date.cab and not date.home and exists(c.ped) then table.insert(rows, { text = Who.g(p, Lx[1534]), act = "look" }) end
table.insert(rows, { text = Lx[812], act = "end" })
end
Bk.LOOKS={
m={ "a_m_y_aa_genpop_casual_mixed_mid_00",
"a_m_y_aa_localnightlife_casual_mixed_mid_00",
"a_m_y_aa_hiphop_casual_mixed_mid_00",
"a_m_y_aa_genpopcuban_casual_mixed_mid_00",
"a_m_y_aa_streetwear_casual_mixed_mid_00",
"a_m_m_aa_corporate_formal_mixed_high_00",
"a_m_y_aa_hypebeast_casual_mixed_high_00",
"a_m_y_aa_tourist_casual_mixed_mid_00",
"a_m_y_aa_hipsterarty_casual_mixed_mid_00",
"a_m_y_aa_touristglamrefined_mixed_mixed_mid_00" },
f={ "a_f_y_aa_hypebeast_casual_mixed_high_00", "a_f_y_aa_streetwear_casual_mixed_mid_00", "a_f_y_aa_hipsterarty_casual_mixed_mid_00", "a_f_y_aa_localnightlife_casual_mixed_mid_00", "a_f_x_aa_daywearelegant_mixed_mixed_high_00" },
}
Bk.LOOK_STORY={ [17] = true,[19] = true }
Bk.GYM={ "s_m_x_aa_gymstaffcasual_00", "s_m_x_aa_gymstaffhigh_00", "s_m_x_yh_gymstaffhigh_00" }
Bk.GYM_OWN={ [23] = 3,[26] = 3 }
function Bk.look(p)
local n=get_num(Who.key("swipe_looks_" .. p.id), 0)
if p.g == "m" then
if n == 0 then return if Bk.LOOK_STORY[p.id] then p.model else Bk.GYM[Bk.GYM_OWN[p.id] or (p.id - 17) % #Bk.GYM + 1] end
return if n > #Bk.LOOKS.m then p.model else Bk.LOOKS.m[(p.id - 18 + n) % #Bk.LOOKS.m + 1]
end
if n < 1 then return p.model end
return Bk.LOOKS.f[(n - 1 + p.id) % #Bk.LOOKS.f + 1]
end
Bk.FACE={ [23] = 0,[26] = 5 }
function Bk.face_n(p)
if Bk.FACE[p.id] and get_num(Who.key("swipe_looks_" .. p.id), 0) == 0 then return Bk.FACE[p.id] end
if p.g == "m" and get_num(Who.key("swipe_looks_" .. p.id), 0) == 0 then return (p.id - 17) // #Bk.GYM end
return p.id
end
function Bk.face_ask(n)
local me=player_ped()
if me == nil then return nil end
local ok, r = pcall(vise.native.call, "PED::_SET_PARTNER_PED_TARGET", "h,h,i32->b", me, me, n)
return ok and r == true
end
function Bk.face_make(hash,x,y,z,heading)
local n=Bk.face_want and Bk.face_want[hash]
if n then Bk.face_ask(0x54100000 + n) end
local ok, r = pcall(vise.native.call, "VISE::_CREATE_PED", "u64,v3,f32->i32", hash, x, y, z, heading)
if n then Bk.face_ask(0x5411FFFF) end
return ok and r == 1
end
function Bk.face_set(p,model)
local hooks=NpcDirector.hooks
if type(hooks) ~= "table" or NpcDirector.resolve_model_hash == nil then return end
if Bk.face_ver == nil then
if player_ped() == nil then return end
Bk.face_ver=Bk.face_ask(0x5411FFFE) == true and Bk.face_ask(0x5411FFFF) == false
if not Bk.face_ver then
pcall(vise.native.call, "PED::_SET_PARTNER_PED_TARGET", "h,h,b->b", player_ped(), player_ped(), false)
end
vise.log("swipe: plugin can keep the same face: " .. tostring(Bk.face_ver))
end
if not Bk.face_ver then return end
local hash=NpcDirector.resolve_model_hash(model)
if hash == nil then return end
Bk.face_want=Bk.face_want or {}
Bk.face_want[hash] = if string.sub(model, 1, 3) == "cs_" then nil else Bk.face_n(p)
hooks.create_ped=Bk.face_make
end
function Bk.look_next(p)
local n=get_num(Who.key("swipe_looks_" .. p.id), 0) + 1
if n > (if p.g == "m" then #Bk.LOOKS.m + 1 else #Bk.LOOKS.f) then n = 0 end
Bk.S.set(Who.key("swipe_looks_" .. p.id), n)
vise.log("swipe: look " .. p.id .. " is now " .. Bk.look(p))
end
function Bk.look_change(p)
local c=companions[p.id]
if not c or not date or date.profile.id ~= p.id then return end
Bk.look_next(p)
if date.holding then date.holding = false end
if Bk.aff then Bk.embrace_cancel("new look") end
if lucia2 ~= nil and lucia2.id == p.id then lucia2_off("new look") end
unmark(p)
director:delete(c.ped)
companions[p.id] = nil
date.seen,date.back_at,date.back,date.spawned = true,0,nil,nil
toast("Swipe", p.name .. Lx[1535])
end
function Bk.profile_env()
local p=app.who
local done=Bk.chat_done(p.id)
return { P = Bk.P,S = Scr,g = function(t) return Who.g(p,t) end,w = Who.cur,p = p,hard = Who.g(p,Who.hard(p).name),
status=affinity_text(p.id),done = done,sel = app.sel,last = app.rows_cache ~= nil and app.sel == #app.rows_cache,
invite=Bk.out_text(p),
again=done and Bk.H.info(Who.cur,p.id) ~= nil and waiting_reply(p) == nil and Who.queue[Who.mail(p.id)] == nil,
sure=app.sure == p.id }
end
local function app_rows()
local rows={}
if app.screen == "matches" then
for _,p in ipairs(match_list()) do
local h=hist_of(p.id)
local last=if #h > 0 then h[#h].text else Lx[801]
table.insert(rows, { text = p.name, sub = last, avatar = p.avatar, dot = unread(p.id), act = "chat", who = p })
end
elseif app.screen == "chat" then
local p=app.who
local stage=waiting_reply(p)
if stage ~= nil then
for i,r in ipairs(stage.replies) do
table.insert(rows, { text = r[1], act = "reply", slot = i })
end
end
if stage ~= nil and not Bk.again(p.id) then
Bk.out_rows(rows,p)
elseif app.topics ~= nil then
rows={}
for _,t in ipairs(app.topics) do
table.insert(rows, { text = Who.g(p, t.line[1]), act = "topic", topic = t })
end
table.insert(rows, { text = Lx[802], act = "notopic" })
else
local pending=Who.queue[Who.mail(p.id)]
local chat_done=Bk.chat_done(p.id) and (not pending or pending.mode~="step")
local need=Who.hard(p)
local no_today=Who.busy(p)
local c=companions[p.id]
local here=c ~= nil and exists(c.ped)
local on_date=date ~= nil and date.profile.id == p.id
local thread=Who.thread(p.id)
if thread then
for _,i in ipairs({3,5}) do
table.insert(rows,{text=thread[i],act="continue_chat",slot=i})
end
elseif chat_done and stage == nil and not Who.queue[Who.mail(p.id)] then
table.insert(rows, { text = Lx[803], act = "topics" })
end
if no_today and not here then
table.insert(rows, { text = Bk.T.wait_text(p) or Who.g(p, Lx[804]), act = "none" })
end
if not date and chat_done and not here and not no_today and affinity_of(p.id) >= need.over then
table.insert(rows, { text = Lx[805], act = "over" })
end
if not on_date then Bk.out_rows(rows,p) end
if chat_done then
if here and c.kind == "friend" then
table.insert(rows, { text = Lx[807], act = "dismiss" })
elseif not on_date and not here and not Bk.T.wait(p) and affinity_of(p.id) >= need.gang then
table.insert(rows, { text = Lx[808], act = "friend" })
end
end
if on_date then Bk.out_rows(rows,p) end
if not chat_done then
table.insert(rows, { text = Who.g(p, Lx[813]), act = "none" })
end
end
if app.topics == nil then table.insert(rows, { text = Lx[1543], act = "profile" }) end
elseif app.screen == "profile" then
local e=Bk.profile_env()
local n=Bk.H.steps(e,Scr.LW,Scr.LH - 46 - 118)
if Scr.showing == false then n = math.max(1,math.ceil((#Bk.H.lines(e,300) - 12) / 6) + 1) end
if e.invite and e.again then n = math.max(n,2) end
for i = 1, n do table.insert(rows, { text = "", act = if i == 1 and e.invite then "out" elseif i == n and e.again then "again" else "none" }) end
elseif app.screen == "places" then
if affinity_of(app.who.id) >= Who.hard(app.who).over then table.insert(rows, { text = Lx[805], act = "over" }) end
for i,pl in ipairs(PLACES) do
table.insert(rows, { text = pl.name, act = "place", place = i })
end
table.insert(rows, { text = Lx[802], act = "back" })
elseif app.screen == "lang" then
table.insert(rows, { text = Lx[1571], sub = if Lx.choice == "auto" then Lx[814] else Lx[1572], act = "setlang", code = "auto" })
for _, l in ipairs(Lx.all) do
table.insert(rows, { text = l[2], sub = if Lx.choice == l[1] then Lx[814] else nil, act = "setlang", code = l[1] })
end
elseif app.screen == "show" then
local cur,chosen = Who.show()
for _, v in ipairs({ "f", "m", "all" }) do
table.insert(rows, { text = Who.SHOW_NAME[v], act = "show", show = v,
sub=if chosen and v == cur then Lx[814] elseif v == "all" then Lx[815] else Lx[816] .. Who.low(Who.SHOW_NAME[v]) })
end
elseif app.screen == "me" then
table.insert(rows, { text = Lx[817] .. Who.SHOW_NAME[(Who.show())], sub = Lx[818], act = "pick" })
table.insert(rows, { text = Lx[1569] .. (if Lx.choice == "auto" then Lx[1571] .. " (" .. Lx.name .. ")" else Lx.name), sub = Lx[818], act = "lang" })
table.insert(rows,{text=if Bk.address() then Lx[819] else Lx[820],sub=Bk.W.name(Bk.address()) or Lx[821],act="mark_home"})
table.insert(rows, { text = if Bk.R.cam_on() then Lx[1540] else Lx[1541], sub = Lx[1542], act = "cam" })
if not Who.detected then
table.insert(rows, { text = Lx[825] .. Who.cur, sub = Lx[818], act = "partner" })
end
if not Scr.live() then
table.insert(rows, { text = Lx[826], sub = Lx[827], act = "rect" })
end
table.insert(rows, { text = Lx[828], act = "close" })
end
return rows
end
Bk.app_rows=app_rows
local app_close
local function goto_screen(screen)
app.screen=screen
app.sel=1
app.topics=nil
app.sure=nil
app.rows_cache=nil
if screen == "discover" or screen == "matches" or screen == "me" then
for i,t in ipairs(TABS) do
if t == screen then app.tab = i end
end
end
end
local function open_chat(p)
app.who=p
set_unread(p.id,false)
Bk.fresh_ask(p)
goto_screen("chat")
end
local start_match_fx
local function do_swipe(dir)
if app.swipe ~= nil then return end
local p=next_profile()
if p == nil then return end
app.swipe={ dir = dir,t0 = now,profile = p }
shown_now[Who.cur .. p.id] = true
if not posted[p.id] then
posted[p.id] = true
post_profile(p, if p.photos then p.photos[1] else nil, p.bio .. Lx[829] .. p.likes .. ")")
end
if dir > 0 then
liked[p.id] = true
passed[p.id] = nil
put_set(Who.key("swipe_liked"), liked)
put_set(Who.key("swipe_passed"), passed)
if math.random(1,100) <= match_chance(p) then
after(0.45,function() on_match(p) end)
else
shown_now[Who.cur .. p.id] = now + 60
end
else
passed[p.id] = true
put_set(Who.key("swipe_passed"), passed)
end
end
local function do_row(row)
if row == nil then return end
app.rows_cache=nil
local p=app.who
local a=row.act
if a == "chat" then
open_chat(row.who)
elseif a == "reply" then
answer(p,row.slot)
app.sel=1
elseif a == "topics" then
app.topics={}
for _,k in ipairs(CHAT.KINDS) do
table.insert(app.topics,Who.option(p,k))
end
app.sel=1
elseif a == "notopic" then
app.topics=nil
app.sel=1
elseif a == "topic" then
app.topics=nil
app.sel=1
Who.talk(p,row.topic)
elseif a=="continue_chat" then
local t=Who.thread(p.id)
if t and not Who.queue[Who.mail(p.id)] then
hist_add(p.id,true,t[row.slot])
Bk.S.set(Who.key("swipe_thread_"..p.id),"")
Who.schedule(p,"end",t[row.slot+1])
app.sel=1
end
elseif a == "lang" then
goto_screen("lang")
elseif a == "setlang" then
vise.storage.set("swipe_lang", row.code)
local same=Lx.pick(row.code) == Lx.code
Lx.choice=row.code
Lx.want=not same
goto_screen("me")
if Lx.want and not Lx.free() then
toast("Swipe", Lx[1573])
end
elseif a == "pick" then
goto_screen("show")
elseif a == "show" then
Bk.S.set(Who.key("swipe_show"), row.show)
app.photo=1
goto_screen("discover")
elseif a == "over" then
if app.screen == "places" then goto_screen("chat") end
if Who.says_no(p) then return end
Bk.come_over(p)
elseif a == "places" then
goto_screen("places")
elseif a == "look" then
Bk.look_change(p)
elseif a == "out" then
if affinity_of(p.id) >= Who.hard(p).date then goto_screen("places") return end
goto_screen("chat")
local h=hist_of(p.id)
local no=if p.hard == 3 then Lx[1537] elseif p.hard == 2 then Lx[1538] else Lx[1539]
for i = math.max(1,#h - 2),#h do if h[i].text == no then return end end
hist_add(p.id, true, Lx[1536])
hist_add(p.id,false,no)
elseif a == "place" then
if Who.says_no(p) then
goto_screen("chat")
return
end
Bk.start_date(p,PLACES[row.place])
goto_screen("chat")
elseif a == "back" then
goto_screen("chat")
elseif a == "profile" then
goto_screen("profile")
elseif a == "remap" then
Bk.R.show()
elseif a == "again" then
if app.sure ~= p.id then app.sure = p.id return end
Bk.S.set(Who.key("swipe_again_" .. p.id), true)
Bk.S.set(Who.key("swipe_thread_" .. p.id), "")
Bk.S.set(Who.key("swipe_stage_" .. p.id), 1)
Bk.S.set(Who.key("swipe_asked_" .. p.id), 0)
goto_screen("chat")
ask_next(p)
elseif a == "friend" then
spawn_companion(p, "friend")
elseif a == "dismiss" then
dismiss(p)
elseif a == "end" then
she_says(p, Who.g(p, Lx[744]))
Bk.end_date(p)
elseif a=="invite_home" then
Bk.invite(p)
elseif a=="trace_heart" and not date then
if Bk.traceHeart then Bk.heart_end("manual")
else
Bk.traceHeart={who=Who.cur,start=now,next=now}
vise.log("swipe: [heart] begin "..Who.cur)
toast("Swipe",Lx[830])
end
elseif a == "cam" then
Bk.R.cam_flip()
elseif a=="mark_home" then
Bk.mark_home()
elseif a == "partner" then
Who.manual=true
Who.switch(partner_is)
elseif a == "rect" then
rect.cx,rect.cy,rect.h = RECT_DEFAULT.cx,RECT_DEFAULT.cy,RECT_DEFAULT.h
save_rect()
cal.dx,cal.dy,cal.s,cal.ws = 0.0,0.0,0.92,1.0
save_cal()
elseif a == "close" then
app_close()
end
end
function Who.first()
local _,chosen = Who.show()
if not chosen and app.screen == "discover" and app.swipe == nil then goto_screen("show") end
end
local function app_open(source)
app.rows_cache=nil
app.topics=nil
app.visible=true
app.source=source
app.opened_at=now
Bk.list_scroll=Bk.list_scroll or {}
Bk.nav_settle()
Bk.phone_debounce()
if app.screen == "places" or app.screen == "profile" then goto_screen("chat") end
if app.screen == "chat" and app.who == nil then goto_screen("discover") end
Who.first()
if source == "tile" then
Scr.shown,Scr.was_open = false,true
Scr.open_ms,Scr.open_copies = prof.now(),Scr.st.copies
Scr.open_retries,Scr.open_retry_ms = 0,nil
Scr.stale_ms,Scr.stale_retried = nil,false
vise.log("swipe: app opened from phone tile (screen=" .. tostring(app.screen) .. ")")
if Scr.on and not Scr.dead then
app.rows_cache=app_rows()
pcall(Scr.push_now,false)
else
Bk.phone_overlay(true)
end
end
end
app_close=function()
local was_visible=app.visible
local was_shown=Scr.shown or app.source ~= "tile" or not Scr.on or Scr.dead
app.visible=false
Scr.shown,Scr.stale_ms,Scr.stale_retried,Scr.open_retries = false,nil,false,0
Scr.idle_at=nil
app.swipe=nil
Bk.phone_overlay(false)
if was_visible and was_shown then
Bk.phone_debounce()
Bk.close_block_until=now + 0.35
end
end
Bk.app_close=app_close
on_match=function(profile)
matches[profile.id] = true
put_set(Who.key("swipe_matches"), matches)
if not Who.away then
start_match_fx(profile)
Bk.buzz("match")
end
if profile.photos then
local last=profile.photos[#profile.photos]
after(6.0, function() if not Who.away then post_profile(profile, last, Lx[831]) end end)
end
after(5.0,function() ask_next(profile) end)
end
Who.no_until={}
function Who.busy(p)
if Bk.T.wait(p) then return true end
local t=Who.no_until[Who.cur .. p.id]
return t ~= nil and now < t
end
function Who.says_no(p)
if Bk.T.wait(p) then return true end
local h=Who.hard(p)
if h.no == 0 or affinity_of(p.id) >= h.over + 3 or math.random(1,100) > h.no then return false end
Who.no_until[Who.cur .. p.id] = now + 120
she_says(p, if p.hard == 3 then Lx[832] else Lx[833])
return true
end
function Who.lost(p)
app.rows_cache=nil
if app.who == p then
app.who=nil
if app.screen == "chat" or app.screen == "places" or app.screen == "profile" then goto_screen("matches") end
end
end
function Who.switch(w,reload)
if not reload and w == Who.cur then return end
vise.log("swipe: you play " .. w .. " now (was " .. Who.cur .. "); own matches loaded")
match_fx=nil
app.swipe=nil
if Bk.aff ~= nil then pcall(Bk.embrace_cancel, "character switch") end
if Bk.nativeWalk ~= nil then pcall(Bk.walk_end, "character switch") end
if date ~= nil then pcall(dismiss,date.profile) end
for id in pairs(table.clone(companions)) do
local p=profile_by_id(id)
if p ~= nil then pcall(dismiss,p) end
end
date=nil
Who.load(w)
Bk.S.set("swipe_who", w)
app.who=nil
app.photo=1
Bk.P.news=nil
Bk.list_scroll={}
goto_screen("discover")
Who.first()
if not reload then pcall(resume_chats) end
end
function Who.tick(dt)
Who.next=(Who.next or 0.0) - dt
if Who.next > 0.0 then return end
Who.next=0.25
local oks, busy = pcall(vise.native.call, "PLAYER::_GET_PLAYER_CHARACTER_SWAP_ACTIVE", "->b")
Who.swapping=oks and busy == true
if Who.swapping then Who.same = 0 return end
local ok, h = pcall(vise.native.call, "PLAYER::_GET_PLAYER_CHARACTER_HASH", "i32->u32", 0)
local w=if ok and type(h) == "number" then Who.HASH[h] else nil
if w == nil then
Who.same=0
log_once("who_" .. tostring(h), "player character not read yet: " .. tostring(h))
return
end
if w ~= Who.seen then Who.seen,Who.same = w,0 end
Who.same += 1
if Who.same < 4 then return end
if not Who.detected then
Who.detected=true
app.rows_cache=nil
vise.log("swipe: the game says you play " .. w)
end
if w ~= Who.cur then
Who.switch(w)
toast("Swipe", Lx[834] .. w .. Lx[835])
else
Who.prev_ped=player_ped()
end
end
local function pressed(key,pad)
return vise.input.just_pressed(key) or (pad ~= nil and vise.input.pad_just_pressed(pad))
end
Bk.NAV_ACTIONS={ "up", "down", "left", "right", "accept", "back", "alt", "tab_l", "tab_r" }
Bk.NAV_REPEAT={ up = true,down = true }
Bk.nav_held={}
Bk.nav_next={}
Bk.nav_pressed={}
Bk.nav_wait_up={}
function Bk.nav_raw_down(act)
local function kdown(k)
local ok,v = pcall(vise.input.is_down,k)
return ok and v == true
end
local function pdown(b)
local ok,v = pcall(vise.input.pad_is_down,b)
return ok and v == true
end
local function axis(a)
local ok,v = pcall(vise.input.pad_axis,a)
return if ok and type(v) == "number" then v else 0.0
end
if act == "up" then return kdown("UP") or pdown("DPAD_UP") or axis("LY") > 0.58 end
if act == "down" then return kdown("DOWN") or pdown("DPAD_DOWN") or axis("LY") < -0.58 end
if act == "left" then return kdown("LEFT") or pdown("DPAD_LEFT") or axis("LX") < -0.58 end
if act == "right" then return kdown("RIGHT") or pdown("DPAD_RIGHT") or axis("LX") > 0.58 end
if act == "accept" then return kdown("ENTER") or pdown("A") end
if act == "back" then return kdown("BACKSPACE") or pdown("B") end
if act == "alt" then return kdown("X") or pdown("X") end
if act == "tab_l" then return kdown("Q") or pdown("LB") end
if act == "tab_r" then return kdown("E") or pdown("RB") end
return false
end
function Bk.nav_settle()
Bk.nav_pressed={}
Bk.nav_wait_up={}
Bk.nav_held={}
Bk.nav_next={}
for _,act in ipairs(Bk.NAV_ACTIONS) do
if Bk.nav_raw_down(act) then
Bk.nav_wait_up[act] = true
end
end
end
function Bk.nav_poll(dt,allow_repeat)
Bk.nav_pressed={}
for _,act in ipairs(Bk.NAV_ACTIONS) do
local down=Bk.nav_raw_down(act)
if Bk.nav_wait_up[act] then
if not down then
Bk.nav_wait_up[act] = nil
Bk.nav_held[act] = nil
Bk.nav_next[act] = nil
end
elseif down then
local t=Bk.nav_held[act]
if t == nil then
Bk.nav_held[act] = 0.0
Bk.nav_pressed[act] = true
Bk.nav_next[act] = 0.36
else
t += dt
Bk.nav_held[act] = t
if allow_repeat and Bk.NAV_REPEAT[act] and t >= (Bk.nav_next[act] or 0.36) then
Bk.nav_pressed[act] = true
Bk.nav_next[act] = t + 0.11
end
end
else
Bk.nav_held[act] = nil
Bk.nav_next[act] = nil
end
end
end
function Bk.nav_hit(act)
return Bk.nav_pressed[act] == true
end
local function app_input(dt)
if match_fx ~= nil then
if now - match_fx.t0 > 1.0 and (pressed("ENTER", "A") or pressed("BACKSPACE", "B")) then
match_fx.t0=now - 10.0
end
return
end
local ctrl=vise.input.is_down("CTRL")
if ctrl then
local shift=vise.input.is_down("SHIFT")
local moved=false
if tracking() then
if shift then
if vise.input.is_down("UP") then cal.s = math.min(2.0, cal.s + 0.25 * dt); moved = true end
if vise.input.is_down("DOWN") then cal.s = math.max(0.3, cal.s - 0.25 * dt); moved = true end
if vise.input.is_down("RIGHT") then cal.ws = math.min(2.0, cal.ws + 0.25 * dt); moved = true end
if vise.input.is_down("LEFT") then cal.ws = math.max(0.4, cal.ws - 0.25 * dt); moved = true end
else
if vise.input.is_down("LEFT") then cal.dx = math.max(-1.0, cal.dx - 0.2 * dt); moved = true end
if vise.input.is_down("RIGHT") then cal.dx = math.min(1.0, cal.dx + 0.2 * dt); moved = true end
if vise.input.is_down("UP") then cal.dy = math.max(-1.0, cal.dy - 0.2 * dt); moved = true end
if vise.input.is_down("DOWN") then cal.dy = math.min(1.0, cal.dy + 0.2 * dt); moved = true end
end
elseif shift then
if vise.input.is_down("UP") then rect.h = math.min(0.98, rect.h + 0.4 * dt); moved = true end
if vise.input.is_down("DOWN") then rect.h = math.max(0.35, rect.h - 0.4 * dt); moved = true end
else
if vise.input.is_down("LEFT") then rect.cx = math.max(0.1, rect.cx - 0.25 * dt); moved = true end
if vise.input.is_down("RIGHT") then rect.cx = math.min(0.9, rect.cx + 0.25 * dt); moved = true end
if vise.input.is_down("UP") then rect.cy = math.max(0.2, rect.cy - 0.25 * dt); moved = true end
if vise.input.is_down("DOWN") then rect.cy = math.min(0.8, rect.cy + 0.25 * dt); moved = true end
end
if moved then app.rect_dirty = true end
return
end
if app.rect_dirty then
app.rect_dirty=false
save_rect()
save_cal()
end
Bk.nav_poll(dt, app.screen ~= "discover")
if now - app.opened_at < 0.12 then return end
if Bk.nav_hit("tab_l") then
app.tab=if app.tab <= 1 then #TABS else app.tab - 1
goto_screen(TABS[app.tab])
return
end
if Bk.nav_hit("tab_r") then
app.tab=if app.tab >= #TABS then 1 else app.tab + 1
goto_screen(TABS[app.tab])
return
end
if app.screen == "discover" then
if Bk.nav_hit("left") or Bk.nav_hit("alt") then do_swipe(-1) return end
if Bk.nav_hit("right") or Bk.nav_hit("accept") then do_swipe(1) return end
if Bk.nav_hit("up") then app.photo -= 1 return end
if Bk.nav_hit("down") then app.photo += 1 return end
if Bk.nav_hit("back") then app_close() return end
return
end
local rows=app.rows_cache or app_rows()
if Bk.nav_hit("up") then app.sel = if app.sel <= 1 then math.max(1, #rows) else app.sel - 1 end
if Bk.nav_hit("down") then app.sel = if app.sel >= #rows then 1 else app.sel + 1 end
app.sel=math.clamp(app.sel,1,math.max(1,#rows))
if Bk.nav_hit("accept") then
do_row(rows[app.sel])
return
end
if Bk.nav_hit("back") then
if app.topics ~= nil then
app.topics=nil
app.sel=1
app.rows_cache=nil
elseif app.screen == "show" or app.screen == "lang" then
goto_screen(TABS[app.tab])
elseif app.screen == "chat" then
goto_screen("matches")
elseif app.screen == "places" or app.screen == "profile" then
goto_screen("chat")
else
app_close()
end
end
end
local BLOCK={
0x911CB09E,0x0DC15ADD,0x6319DB71,0x4403F97F,0xB1DA5574,0x05CA7C52,
0xAD7FCC5B,0x1AF81D9E,0xA65EBAB4,0x65F9EC5B,0x82A9B758,0xDEB34313,
0x43DBF61F,0x37933367,0xC7B5340A,0x308588E6,0x22A3B800,0x156F7119,
0xCBD5B26E,0xE624C062,0xE885EF16,0x110AD1D2,0x91E9231C,0x17BEC168,
0xD9D0E1C0,0x8FFC75D6,0x07CE1E61,0xF84FA74F,0xB2F377E8,0xDE794E3E,0xDB096B85,
0x7DCA9C75,0xB73BCA77,0xF19BE385,0xF6BB7378,0x424BD2D2,0x9469BE68,0xCEFD9220,
0x972F8D1E,0xAC4BD4F1,0xD0842EDF,0xF78D7337,
}
Bk.PHONE_EXTRA_BLOCK={
0x4CF871D0,
0x4D8FB4C1,0xFDA83190,
0xFBD7B3E6,0xA4DB0458,0x6DB8C62F,
0xD596CFB0,0x771D6E13,0x7C0162C0,
0xF8982F00,0xF63A17F9,0x26A18F47,0x09A92B8B,
0xE30CD707,0x06052D11,0x7F8D09B8,0x9959A6F0,
0xFEFAB9B4,0x63A0D258,0x65D24C98,0x22E0F7E7,0x9785CE13,0x889A626F,
0x0F39B3D4,0x580C4473,0xE8342FF2,0xF1301666,
}
Bk.PHONE_FRONTEND_BLOCK={
0x911CB09E,0x0DC15ADD,0x6319DB71,0x4403F97F,0xB1DA5574,0x05CA7C52,
0xAD7FCC5B,0x1AF81D9E,0xA65EBAB4,0x65F9EC5B,0x82A9B758,0xDEB34313,
0x43DBF61F,0x37933367,0xC7B5340A,0x308588E6,0x22A3B800,0x156F7119,
0xFBD7B3E6,0xA4DB0458,0x6DB8C62F,0xD596CFB0,0x771D6E13,0x7C0162C0,
0xCBD5B26E,0xE624C062,0xE885EF16,0x110AD1D2,0x91E9231C,0x17BEC168,
0x4CF871D0,
}
function Bk.phone_debounce()
for _,h in ipairs(Bk.PHONE_FRONTEND_BLOCK) do
pcall(vise.native.call, "PAD::_DEBOUNCE_CONTROL_ACTION", "i32,u32->", 0, h)
pcall(vise.native.call, "PAD::_DEBOUNCE_CONTROL_ACTION", "i32,u32->", 2, h)
end
end
local function block_controls()
for _,h in ipairs(BLOCK) do
pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true)
end
for _,h in ipairs(Bk.PHONE_EXTRA_BLOCK) do
pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 0, h, true)
end
for _,h in ipairs(Bk.PHONE_FRONTEND_BLOCK) do
pcall(vise.native.call, "PAD::DISABLE_CONTROL_ACTION", "i32,u32,b->", 2, h, true)
end
end
local clock_next=0.0
local function app_tick(dt)
if vise.input.just_pressed("END") then
if vise.input.is_down("CTRL") then
trk.outline=not trk.outline
elseif app.visible then
app_close()
else
app_open("key")
end
return
end
if match_fx ~= nil and (now - match_fx.t0 > 4.6 or Bk.no_hud() and not app.visible) then match_fx = nil end
if app.visible and Bk.no_hud() and (app.source ~= "tile" or Scr.dead or not Scr.on) and now - app.opened_at > 1.5 then
log_once("no_hud", "VISE never calls on_hud: nothing can be drawn over the game")
toast("Swipe", Lx[836])
app_close()
return
end
if match_fx ~= nil and not app.visible then
block_controls()
app_input(dt)
end
if not app.visible then
if Bk.close_block_until ~= nil then
if now < Bk.close_block_until or Bk.nav_raw_down("back") or Bk.nav_raw_down("accept") then
block_controls()
else
Bk.close_block_until=nil
end
end
return
end
if app.source == "tile" and not phone_open() and now - app.opened_at > 1.0 then
app_close()
return
end
if app.swipe ~= nil and now - app.swipe.t0 > 0.45 then
app.swipe=nil
app.photo=1
end
local opening=Scr.is_opening()
if phone_open() then
if app.source == "tile" and not opening and Bk.overlay_token == nil then
Bk.phone_overlay(true)
end
if not opening then
local okt,errt = pcall(track_tick,dt)
if not okt then
trk.ok=false
log_once("trk_err", "phone tracking failed: " .. tostring(errt))
end
end
else
trk.ok=false
trk.phone,trk.long,trk.short = nil,nil,nil
trk.find_next=0.0
end
if not opening then
block_controls()
app_input(dt)
end
app.rows_next=(app.rows_next or 0.0) - dt
if app.rows_cache == nil or app.rows_next <= 0.0 or app.rows_key ~= app.screen .. tostring(app.sel) then
app.rows_next=0.25
app.rows_key=app.screen .. tostring(app.sel)
app.rows_cache=app_rows()
end
clock_next -= dt
if clock_next <= 0.0 then
clock_next=1.0
app.clock=Bk.clock_text()
end
end
local PINK={ 0.99,0.16,0.48 }
local DARK={ 0.13,0.13,0.16 }
local GREY={ 0.45,0.46,0.5 }
local function draw_card(p,x,y,w,h,alpha,photo_i)
box(x - 1,y - 1,w + 2,h + 2,0,0,0,0.18 * alpha,14)
if not image(card_of(p,photo_i),x,y,w,h,alpha) then
box(x,y,w,h,PINK[1],PINK[2],PINK[3],alpha,14)
end
image(UI .. "fade.png", x, y + h * 0.45, w, h * 0.55, alpha)
local n=if p.cards then #p.cards else 1
if n > 1 then
local bw=(w - 16 - (n - 1) * 4) / n
local cur=((photo_i - 1) % n) + 1
for i = 1,n do
local on=i == cur
box(x + 8 + (i - 1) * (bw + 4),y + 8,bw,4,1,1,1,(if on then 0.95 else 0.4) * alpha,2)
end
end
local ty=y + h - 118
local name=if p.age ~= nil then p.name .. "  " .. p.age else p.name
text(x + 14,ty,name,1,1,1,alpha,FONT_BIG)
text(x + 14, ty + 38, Lx[837] .. p.likes .. Lx[838] .. match_chance(p) .. "%", 1, 1, 1, 0.9 * alpha, FONT_SMALL)
local lines=wrap(p.bio,w - 28,FONT_SMALL)
for i = 1,math.min(2,#lines) do
text(x + 14,ty + 60 + (i - 1) * 22,lines[i],1,1,1,0.85 * alpha,FONT_SMALL)
end
end
function Bk.draw_discover(x,y,w,h)
local cx,cy,cw,ch = x + w * 0.04,y + h * 0.155,w * 0.92,h * 0.64
local current=if app.swipe ~= nil then app.swipe.profile else next_profile()
local upcoming=if app.swipe ~= nil then next_profile() else profile_after(current or PROFILES[1])
if current == nil then
image(UI .. "heart.png", x + w * 0.35, y + h * 0.3, w * 0.3, w * 0.3, 0.9)
text(x + w * 0.12, y + h * 0.3 + w * 0.34, Lx[839], DARK[1], DARK[2], DARK[3], 1, FONT_MED)
text(x + w * 0.12, y + h * 0.3 + w * 0.34 + 30, Lx[840], GREY[1], GREY[2], GREY[3], 1, FONT_SMALL)
return
end
if upcoming ~= nil then
local grow=if app.swipe ~= nil then ease_out((now - app.swipe.t0) / 0.45) else 0
local s=0.94 + 0.06 * grow
draw_card(upcoming,cx + cw * (1 - s) / 2,cy + ch * (1 - s) / 2,cw * s,ch * s,0.55 + 0.45 * grow,1)
end
local off,stamp_a,dir = 0,0,0
if app.swipe ~= nil then
local t=math.clamp((now - app.swipe.t0) / 0.45,0,1)
dir=app.swipe.dir
off=dir * t * t * w * 1.25
stamp_a=math.min(1,t * 3)
end
draw_card(current,cx + off,cy + math.abs(off) * 0.08,cw,ch,1,if app.swipe ~= nil then 1 else app.photo)
if dir > 0 then
image(UI .. Lx.code .. "_stamp_like.png", cx + off + 16, cy + 30, cw * 0.48, cw * 0.48 * 0.54, stamp_a)
elseif dir < 0 then
image(UI .. Lx.code .. "_stamp_nope.png", cx + off + cw * 0.48, cy + 30, cw * 0.48, cw * 0.48 * 0.52, stamp_a)
end
local bs=w * 0.2
local by=y + h * 0.815
local pop_l=if dir < 0 then 1.12 else 1.0
local pop_r=if dir > 0 then 1.12 else 1.0
image(UI .. "btn_nope.png", x + w * 0.27 - bs * pop_l / 2, by + bs * (1 - pop_l) / 2, bs * pop_l, bs * pop_l, 1)
image(UI .. "btn_like.png", x + w * 0.73 - bs * pop_r / 2, by + bs * (1 - pop_r) / 2, bs * pop_r, bs * pop_r, 1)
text(x + w * 0.27 - 26, by + bs + 4, Lx[841], GREY[1], GREY[2], GREY[3], 1, FONT_SMALL)
text(x + w * 0.73 - 26, by + bs + 4, Lx[842], GREY[1], GREY[2], GREY[3], 1, FONT_SMALL)
end
local function draw_list(x,y,w,h,rows,row_h,with_avatar)
local vis=math.max(1,math.floor(h / row_h))
local skey=app.screen
Bk.list_scroll=Bk.list_scroll or {}
local first=Bk.list_scroll[skey] or 1
if app.sel < first then
first=app.sel
elseif app.sel > first + vis - 1 then
first=app.sel - vis + 1
end
local max_first=math.max(1,#rows - vis + 1)
first=math.clamp(first,1,max_first)
Bk.list_scroll[skey] = first
local yy=y
for i = first,#rows do
if yy + row_h > y + h then break end
local r=rows[i]
local selected=i == app.sel
if selected then
box(x + 6,yy + 2,w - 12,row_h - 4,1.0,0.89,0.93,1,10)
box(x + 6,yy + 6,4,row_h - 12,PINK[1],PINK[2],PINK[3],1,2)
end
local tx=x + 18
if with_avatar then
local s=row_h - 14
if not image(r.avatar,x + 16,yy + 7,s,s,1) then
box(x + 16,yy + 7,s,s,PINK[1],PINK[2],PINK[3],1,s / 2)
end
tx=x + 26 + s
end
local tc=if r.act == "none" then GREY else DARK
text(tx,yy + (if r.sub then 8 else row_h / 2 - 11),r.text,tc[1],tc[2],tc[3],1,FONT_MED)
if r.sub ~= nil then
local sub=r.sub
local maxw=w - (tx - x) - 30
while #sub > 3 and measure(sub,FONT_SMALL) > maxw do
sub=string.sub(sub, 1, #sub - 4)
if string.byte(sub, #sub) >= 192 then sub=string.sub(sub, 1, #sub - 1) end
sub ..= "..."
end
text(tx,yy + 36,sub,GREY[1],GREY[2],GREY[3],1,FONT_SMALL)
end
if r.dot then
box(x + w - 30,yy + row_h / 2 - 6,12,12,PINK[1],PINK[2],PINK[3],1,6)
end
box(tx,yy + row_h - 1,w - (tx - x) - 12,1,0.9,0.9,0.92,1,0)
yy += row_h
end
if #rows > vis then
local bar_h=math.max(18,h * (vis / #rows))
local frac=if max_first > 1 then (first - 1) / (max_first - 1) else 0
local bar_y=y + (h - bar_h) * frac
box(x + w - 5,y + 2,3,h - 4,0.86,0.86,0.89,0.6,2)
box(x + w - 5,bar_y,3,bar_h,PINK[1],PINK[2],PINK[3],0.85,2)
end
end
function Bk.draw_chat(x,y,w,h)
local p=app.who
if p == nil then return end
local s=40
if not image(p.avatar,x + 14,y,s,s,1) then box(x + 14,y,s,s,PINK[1],PINK[2],PINK[3],1,s / 2) end
text(x + 64,y + 2,p.name,DARK[1],DARK[2],DARK[3],1,FONT_MED)
local status=Who.plain(Who.status(p.id))
if date and date.profile.id==p.id and date.met then status ..= " "..date.fun.."/100" end
text(x + 64,y + 24,status,GREY[1],GREY[2],GREY[3],1,FONT_SMALL)
box(x,y + s + 8,w,1,0.9,0.9,0.92,1,0)
local rows=app.rows_cache or {}
local row_h=40
local opts_h=math.min(#rows,4) * row_h + 8
local oy=y + h - opts_h
box(x,oy - 4,w,1,0.9,0.9,0.92,1,0)
draw_list(x,oy,w,opts_h,rows,row_h,false)
local top=y + s + 16
local bottom=oy - 10
local maxw=w * 0.68
local hist=hist_of(p.id)
local by=bottom
for i = #hist,1,-1 do
local m=hist[i]
local lines=wrap(m.text,maxw - 24,FONT_SMALL)
local _, lh = measure("Ag", FONT_SMALL)
lh=math.max(16,lh or 16) + 3
local bh=#lines * lh + 14
local bw=0
for _,l in ipairs(lines) do bw = math.max(bw,measure(l,FONT_SMALL)) end
bw += 24
by -= bh
if by < top then break end
local bx=if m.me then x + w - bw - 12 else x + 12
if m.me then
box(bx,by,bw,bh,PINK[1],PINK[2],PINK[3],1,14)
else
box(bx,by,bw,bh,0.92,0.92,0.94,1,14)
end
for li,l in ipairs(lines) do
local c=if m.me then { 1,1,1 } else DARK
text(bx + 12,by + 7 + (li - 1) * lh,l,c[1],c[2],c[3],1,FONT_SMALL)
end
by -= 8
end
end
function Bk.draw_me(x,y,w,h)
local s=w * 0.3
image(UI .. "avatar_me.png", x + (w - s) / 2, y + 6, s, s, 1)
local ty=y + s + 18
local lines={
string.format(Lx[843], math.floor(money)),
Lx[844] .. car_label(),
string.format(Lx[845], partner_is, trust),
Lx.m .. ": " .. #match_list(),
}
for i,l in ipairs(lines) do
text(x + 20,ty + (i - 1) * 28,l,DARK[1],DARK[2],DARK[3],1,FONT_MED)
end
local ly=ty + #lines * 28 + 14
draw_list(x,ly,w,y + h - ly,app.rows_cache or {},56,false)
end
local function draw_phone_at(x,y,w,h,in_phone,into)
if into then
box(x,y,w,h,0.98,0.98,0.99,1,0)
elseif in_phone then
box(x,y,w,h,0.98,0.98,0.99,1,w * 0.08)
else
local bez=w * 0.035
box(x - bez - 2,y - bez - 2,w + bez * 2 + 4,h + bez * 2 + 4,0.25,0.25,0.28,1,w * 0.13)
box(x - bez,y - bez,w + bez * 2,h + bez * 2,0.04,0.04,0.05,1,w * 0.12)
box(x,y,w,h,0.98,0.98,0.99,1,w * 0.09)
end
clip_push(x,y,w,h)
text(x + w * 0.08, y + 8, app.clock or "", DARK[1], DARK[2], DARK[3], 1, FONT_SMALL)
box(x + w * 0.38,y + 8,w * 0.24,18,0.04,0.04,0.05,1,9)
text(x + w - 64, y + 8, "5G", DARK[1], DARK[2], DARK[3], 1, FONT_SMALL)
local lh=h * 0.045
image(UI .. "logo.png", x + (w - lh * 3.67) / 2, y + 36, lh * 3.67, lh, 1)
local tab_y=y + 36 + lh + 8
local tw=w / #TABS
for i,t in ipairs(TABS) do
local on=app.tab == i and (app.screen == t or (t == "matches" and (app.screen == "chat" or app.screen == "places" or app.screen == "profile")))
local label=TAB_NAME[t]
local lw=measure(label,FONT_SMALL)
local c=if on then PINK else GREY
text(x + (i - 1) * tw + (tw - lw) / 2,tab_y,label,c[1],c[2],c[3],1,FONT_SMALL)
if on then box(x + (i - 1) * tw + tw * 0.25,tab_y + 24,tw * 0.5,3,PINK[1],PINK[2],PINK[3],1,2) end
end
local by=tab_y + 34
local bh=y + h - by - 26
if app.screen == "discover" then
Bk.draw_discover(x,y,w,h)
elseif app.screen == "matches" then
local rows=app.rows_cache or {}
if #rows == 0 then
text(x + 20, by + 20, Lx[846], GREY[1], GREY[2], GREY[3], 1, FONT_MED)
else
draw_list(x,by,w,bh,rows,66,true)
end
elseif app.screen == "chat" or app.screen == "places" or app.screen == "show" or app.screen == "lang" then
if app.screen ~= "chat" then
text(x + 20, by + 4, if app.screen == "lang" then Lx[1570] elseif app.screen == "show" then Lx[847] else Lx[848], DARK[1], DARK[2], DARK[3], 1, FONT_MED)
draw_list(x,by + 40,w,bh - 40,app.rows_cache or {},50,false)
else
Bk.draw_chat(x,by,w,bh)
end
elseif app.screen == "profile" and app.who then
local list=Bk.H.lines(Bk.profile_env(),300)
local fit=math.floor((bh - 34) / 21)
local from=math.clamp((app.sel - 1) * 6,0,math.max(0,#list - fit))
text(x + 20,by,app.who.name,DARK[1],DARK[2],DARK[3],1,FONT_MED)
for i = 1,math.min(fit,#list - from) do
local l=list[from + i]
local c=if l[2] then PINK else DARK
text(x + 20,by + 30 + (i - 1) * 21,Who.plain(l[1]),c[1],c[2],c[3],1,FONT_SMALL)
end
elseif app.screen == "me" then
Bk.draw_me(x,by,w,bh)
end
local hl
if app.screen == "discover" then
hl={ { "X", "X", Lx[849] }, { "A", "Enter", Lx[850] }, { "B", "Backspace", Lx[851] } }
else
hl={ { "LB", "Q", "" }, { "RB", "E", Lx[852] }, { "A", "Enter", "ok" }, { "B", "Backspace", Lx[853] } }
end
Bk.hints(x + 12,y + h - 30,22,hl,GREY[1],GREY[2],GREY[3])
clip_pop()
if trk.outline and not into then
local c=if tracking() then { 0.2,1,0.4 } else { 1,0.3,0.3 }
pcall(vise.ui.draw_rect_outline,x,y,w,h,c[1],c[2],c[3],1,0,2)
end
end
Bk.P={
BG={ 0.925,0.933,0.965 },CARD = { 1,1,1 },INK = { 0.12,0.13,0.19 },SUB = { 0.40,0.42,0.50 },
HARD={ { 0.10,0.60,0.36 },{ 0.82,0.47,0.05 },{ 0.80,0.12,0.20 } },
PINK={ 0.96,0.17,0.42 },LINE = { 0.80,0.82,0.88 },RED = { 0.90,0.16,0.18 },
W0={ 278,278,355,556,556,889,667,191,333,333,389,584,278,333,278,278,556,556,556,556,556,556,556,556,556,556,278,278,584,584,584,556,1015,667,667,722,722,667,611,778,722,278,500,667,556,833,722,778,667,778,722,667,611,722,667,944,667,667,611,278,278,278,469,556,333,556,556,500,556,556,278,556,556,222,222,500,222,833,556,556,556,556,333,500,278,556,500,722,500,500,500,334,260,334,584 },
W1={ 278,333,474,556,556,889,722,238,333,333,389,584,278,333,278,278,556,556,556,556,556,556,556,556,556,556,333,333,584,584,584,611,975,722,722,722,722,667,611,778,722,278,556,722,611,833,722,778,667,778,722,667,611,722,667,944,667,667,611,333,278,333,584,556,333,556,611,556,611,556,333,611,611,278,278,556,278,889,611,611,611,611,389,556,333,611,556,778,556,556,500,389,280,389,584 },
PHRASES={
{ "Qual e a sua", "Qual é a sua" }, { "V8 e minha", "V8 é minha" }, { "nao e passeio", "não é passeio" },
{ "Hoje a noite", "Hoje à noite" }, { "Ja da pra", "Já dá pra" }, { "um role", "um rolê" },
{ "esta noite", "esta\1noite" }, { "esta semana", "esta\1semana" },
},
WORDS={
nao="não", voce = "você", voces = "vocês", tambem = "também", ninguem = "ninguém", alguem = "alguém",
musica="música", amanha = "amanhã", entao = "então", ate = "até", ja = "já", so = "só", tras = "trás",
classico="clássico", cafe = "café", mae = "mãe", mao = "mão", maos = "mãos", ligacao = "ligação",
posicao="posição", confianca = "confiança", danco = "danço", dancar = "dançar", dancando = "dançando",
abracar="abraçar", abraco = "abraço", paciencia = "paciência", estao = "estão", sera = "será",
proximo="próximo", proxima = "próxima", familia = "família", horario = "horário", ta = "tá",
esta="está", ai = "aí", ve = "vê",
},
pt={},ptn = 0,
}
function Bk.P.acc(s)
if Lx.code ~= "pt" then return s end
local P=Bk.P
local c=P.pt[s]
if c ~= nil then return c end
if string.find(s, "[\128-\255]") ~= nil then return s end
local o=s
for _,f in ipairs(P.PHRASES) do
local i,j = string.find(o,f[1],1,true)
if i ~= nil then o = string.sub(o,1,i - 1) .. f[2] .. string.sub(o,j + 1) end
end
o=string.gsub(o, "[%a\1\128-\255]+", function(w)
local v=P.WORDS[string.lower(w)]
if v == nil then return w end
local first=string.sub(w,1,1)
if first ~= string.lower(first) then return string.upper(string.sub(v,1,1)) .. string.sub(v,2) end
return v
end)
o=string.gsub(o, "\1", " ")
P.ptn += 1
if P.ptn > 600 then P.pt = {}; P.ptn = 0 end
P.pt[s] = o
return o
end
Bk.P.X0,Bk.P.X1={[160]=278,[161]=333,[191]=611,[192]=667,[193]=667,[194]=667,[195]=667,[196]=667,[199]=722,[200]=667,[201]=667,[202]=667,[204]=278,[205]=278,[206]=278,[207]=278,[209]=722,[210]=778,[211]=778,[212]=778,[213]=778,[214]=778,[217]=722,[218]=722,[219]=722,[220]=722,[223]=611,[224]=556,[225]=556,[226]=556,[227]=556,[228]=556,[231]=500,[232]=556,[233]=556,[234]=556,[236]=278,[237]=278,[238]=278,[239]=278,[241]=556,[242]=556,[243]=556,[244]=556,[245]=556,[246]=556,[249]=556,[250]=556,[251]=556,[252]=556,[260]=667,[261]=556,[262]=722,[263]=500,[280]=667,[281]=556,[321]=556,[322]=222,[323]=722,[324]=556,[338]=1000,[339]=944,[346]=667,[347]=500,[377]=611,[378]=500,[379]=611,[380]=500,[1025]=667,[1040]=667,[1041]=656,[1042]=667,[1043]=542,[1044]=677,[1045]=667,[1046]=923,[1047]=604,[1048]=719,[1049]=719,[1050]=583,[1051]=656,[1052]=833,[1053]=722,[1054]=778,[1055]=719,[1056]=667,[1057]=722,[1058]=611,[1059]=635,[1060]=760,[1061]=667,[1062]=740,[1063]=667,[1064]=917,[1065]=938,[1066]=792,[1067]=885,[1068]=656,[1069]=719,[1070]=1010,[1071]=722,[1072]=556,[1073]=573,[1074]=531,[1075]=365,[1076]=584,[1077]=556,[1078]=669,[1079]=459,[1080]=559,[1081]=559,[1082]=438,[1083]=584,[1084]=688,[1085]=552,[1086]=556,[1087]=542,[1088]=556,[1089]=500,[1090]=458,[1091]=500,[1092]=823,[1093]=500,[1094]=573,[1095]=521,[1096]=802,[1097]=823,[1098]=625,[1099]=719,[1100]=521,[1101]=510,[1102]=750,[1103]=542,[1105]=556},{[160]=278,[161]=333,[191]=611,[192]=722,[193]=722,[194]=722,[195]=722,[196]=722,[199]=722,[200]=667,[201]=667,[202]=667,[204]=278,[205]=278,[206]=278,[207]=278,[209]=722,[210]=778,[211]=778,[212]=778,[213]=778,[214]=778,[217]=722,[218]=722,[219]=722,[220]=722,[223]=611,[224]=556,[225]=556,[226]=556,[227]=556,[228]=556,[231]=556,[232]=556,[233]=556,[234]=556,[236]=278,[237]=278,[238]=278,[239]=278,[241]=611,[242]=611,[243]=611,[244]=611,[245]=611,[246]=611,[249]=611,[250]=611,[251]=611,[252]=611,[260]=722,[261]=556,[262]=722,[263]=556,[280]=667,[281]=556,[321]=611,[322]=278,[323]=722,[324]=611,[338]=1000,[339]=944,[346]=667,[347]=556,[377]=611,[378]=500,[379]=611,[380]=500,[1025]=667,[1040]=722,[1041]=719,[1042]=722,[1043]=567,[1044]=712,[1045]=667,[1046]=904,[1047]=626,[1048]=719,[1049]=719,[1050]=610,[1051]=702,[1052]=833,[1053]=722,[1054]=778,[1055]=719,[1056]=667,[1057]=722,[1058]=611,[1059]=622,[1060]=854,[1061]=667,[1062]=730,[1063]=703,[1064]=1005,[1065]=1019,[1066]=870,[1067]=979,[1068]=719,[1069]=711,[1070]=1031,[1071]=719,[1072]=556,[1073]=618,[1074]=615,[1075]=417,[1076]=635,[1077]=556,[1078]=709,[1079]=497,[1080]=615,[1081]=615,[1082]=500,[1083]=635,[1084]=740,[1085]=604,[1086]=611,[1087]=604,[1088]=611,[1089]=556,[1090]=490,[1091]=556,[1092]=875,[1093]=556,[1094]=615,[1095]=581,[1096]=834,[1097]=844,[1098]=729,[1099]=854,[1100]=615,[1101]=552,[1102]=854,[1103]=584,[1105]=556}
function Bk.P.width(s, px, bold)
local W=if bold then Bk.P.W1 else Bk.P.W0
local X=if bold then Bk.P.X1 else Bk.P.X0
local sum=0
for i=1,#s do
local b=string.byte(s, i)
if b < 128 then
sum += W[b - 31] or 0
elseif b >= 192 then
sum += X[(b - 192) * 64 + (string.byte(s, i + 1) or 128) - 128] or 600
end
end
return sum * px / 1000
end
function Bk.P.text(s,x,y,px,c,bold,al,a,maxw)
local P=Bk.P
s=P.acc(tostring(s or ""))
local w=P.width(s,px,bold)
if maxw ~= nil and w > maxw then
while #s > 1 and P.width(s,px,bold) > maxw - px * 0.84 do
s=string.sub(s,1,#s - 1)
if string.byte(s,#s) >= 192 then s = string.sub(s,1,#s - 1) end
end
s=string.gsub(s, "%s+$", "") .. "..."
w=P.width(s,px,bold)
end
if al ~= nil and al > 0 then x -= w * al end
Scr.text2(x,y,s,px,bold == true,c[1],c[2],c[3],a or 1)
return w
end
function Bk.P.wrap(s,maxw,px,bold)
local lines, cur = {}, ""
for word in string.gmatch(Bk.P.acc(s), "%S+") do
local try=if cur == "" then word else cur .. " " .. word
if cur ~= "" and Bk.P.width(try, px, bold) > maxw then
table.insert(lines,cur)
cur=word
else
cur=try
end
end
if cur ~= "" then table.insert(lines, cur) end
return lines
end
function Bk.P.rows()
if app.rows_cache == nil then app.rows_cache = Bk.app_rows() end
return app.rows_cache
end
function Bk.P.card(x,y,w,h,sel,round)
local P=Bk.P
Scr.rect(x,y + 1.5,w,h,0.55,0.58,0.70,0.18,round or 14)
Scr.rect(x,y,w,h,1,1,1,1,round or 14)
if sel then Scr.outline(x,y,w,h,P.PINK[1],P.PINK[2],P.PINK[3],1,round or 14,3) end
end
function Bk.P.avatar(p,x,y,s,a,path)
local P=Bk.P
local pic=path or (p and p.avatar)
if pic ~= nil then
Scr.image2(pic,x,y,s,s,a or 1,s / 2)
else
Scr.rect(x,y,s,s,P.PINK[1],P.PINK[2],P.PINK[3],a or 1,s / 2)
P.text(string.sub(if p then p.name else "?", 1, 1), x + s / 2, y + s * 0.2, s * 0.52, P.CARD, true, 0.5, a)
end
end
function Bk.P.key_label(pad,key)
local dev=Bk.device()
if dev == "kb" then return key, false end
if dev == "ps" then
if pad == "A" or pad == "B" or pad == "X" or pad == "Y" then return pad, true end
return Bk.PS_NAME[pad] or pad,false
end
return pad,false
end
function Bk.P.key_w(pad,key,h)
local label,shape = Bk.P.key_label(pad,key)
if shape then return h end
return math.max(h,Bk.P.width(label,h * 0.58,true) + h * 0.6)
end
function Bk.P.key(pad,key,cx,cy,h,a)
local P=Bk.P
local label,shape = P.key_label(pad,key)
local w=P.key_w(pad,key,h)
a=a or 1
Scr.rect(cx - w / 2,cy - h / 2,w,h,0.16,0.17,0.24,a,h / 2)
if not shape then
local px=h * 0.58
P.text(label,cx,cy - px * 0.575,px,P.CARD,true,0.5,a)
return
end
local r=h * 0.22
if label == "A" then
Scr.line(cx - r,cy - r,cx + r,cy + r,1,1,1,a,2.4)
Scr.line(cx - r,cy + r,cx + r,cy - r,1,1,1,a,2.4)
elseif label == "B" then
Scr.outline(cx - r,cy - r,r * 2,r * 2,1,1,1,a,r,2.4)
elseif label == "X" then
Scr.outline(cx - r,cy - r,r * 2,r * 2,1,1,1,a,0,2.4)
else
Scr.line(cx,cy - r,cx - r,cy + r * 0.8,1,1,1,a,2.4)
Scr.line(cx - r,cy + r * 0.8,cx + r,cy + r * 0.8,1,1,1,a,2.4)
Scr.line(cx + r,cy + r * 0.8,cx,cy - r,1,1,1,a,2.4)
end
end
function Bk.P.footer(LW,LH,list)
local P=Bk.P
local h,px,total,ws = 24,17,0,{}
for i,it in ipairs(list) do
local kw=P.key_w(it[1],it[2],h)
local tw=if it[3] ~= "" then P.width(P.acc(it[3]), px, false) + 6 else 0
ws[i] = { kw,tw }
total += kw + tw + (if i == #list then 0 elseif it[3] ~= "" then 18 else 5)
end
local x,cy = (LW - total) / 2,LH - 22
for i,it in ipairs(list) do
P.key(it[1],it[2],x + ws[i][1] / 2,cy,h)
x += ws[i][1]
if it[3] ~= "" then P.text(it[3], x + 6, cy - px * 0.575, px, P.SUB, false) end
x += ws[i][2] + (if it[3] ~= "" then 18 else 5)
end
end
function Bk.P.header(LW)
local P=Bk.P
Scr.rect(16,14,38,38,P.PINK[1],P.PINK[2],P.PINK[3],1,19)
Scr.image(UI .. "heart_white.png", 25, 23.5, 20, 20, 1)
P.text("Swipe", 64, 17, 28, P.INK, true)
if P.news == nil or math.abs(now - (P.news_at or -10)) > 0.5 then
P.news,P.news_at = 0,now
for _,p in ipairs(match_list()) do if unread(p.id) then P.news += 1 end end
end
local y,h,n = 64,42,#TABS
local tw=(LW - 32) / n
Scr.rect(16,y,LW - 32,h,0.85,0.865,0.915,1,h / 2)
for i,t in ipairs(TABS) do
local on=app.tab == i
local x=16 + (i - 1) * tw
if on then Scr.rect(x + 3,y + 3,tw - 6,h - 6,1,1,1,1,(h - 6) / 2) end
local w=P.text(TAB_NAME[t],x + tw / 2,y + h / 2 - 11.5,20,if on then P.PINK else P.SUB,on,0.5)
if t == "matches" and P.news > 0 then
Scr.rect(x + tw / 2 + w / 2 + 4,y + 9,10,10,P.RED[1],P.RED[2],P.RED[3],1,5)
end
end
return y + h + 12
end
function Bk.P.person(p,x,y,w,h,alpha,photo_i,deg,stamp,stamp_a)
local P=Bk.P
if deg ~= 0 then Scr.rot(deg,x + w / 2,y + h * 1.2) end
local round=22
Scr.rect(x,y + 3,w,h,0.35,0.37,0.50,0.28 * alpha,round)
local pic=card_of(p,photo_i)
if pic ~= nil then
Scr.image2(pic,x,y,w,h,alpha,round)
else
Scr.grad(x,y,w,h,{ 1.0,0.35,0.45,alpha },{ 0.75,0.15,0.45,alpha },round)
end
Scr.grad(x,y + h * 0.42,w,h * 0.58,{ 0.03,0.02,0.06,0 },{ 0.03,0.02,0.06,0.9 * alpha },round)
local n=if p.cards then #p.cards else 1
if n > 1 then
local bw=(w - 32 - (n - 1) * 6) / n
local cur=((photo_i - 1) % n) + 1
for i = 1,n do
Scr.rect(x + 16 + (i - 1) * (bw + 6),y + 12,bw,5,1,1,1,(if i == cur then 0.95 else 0.4) * alpha,2.5)
end
end
local white=P.CARD
local ht=Who.g(p,Who.hard(p).name)
local hc=P.HARD[p.hard or 1]
local hw=P.width(ht,17,true) + 24
Scr.rect(x + w - hw - 14,y + 28,hw,30,hc[1],hc[2],hc[3],0.92 * alpha,15)
P.text(ht,x + w - hw - 2,y + 33.5,17,white,true,0,alpha)
local lines=P.wrap(p.bio,w - 40,20,false)
local nl=math.min(3,#lines)
local ty=y + h - 16 - nl * 25 - 88
local nw=P.text(p.name,x + 20,ty,36,white,true,0,alpha)
if p.age ~= nil then P.text(tostring(p.age),x + 20 + nw + 10,ty + 4,31,white,false,0,0.92 * alpha) end
local cx=x + 20
for _, t in ipairs({ if p.likes == Lx[1] then Lx[854] else Lx[855] .. p.likes .. Lx.s, match_chance(p) .. Lx[856] }) do
local cw=P.width(P.acc(t),17,true) + 24
Scr.rect(cx,ty + 46,cw,30,1,1,1,0.24 * alpha,15)
P.text(t,cx + 12,ty + 51.5,17,white,true,0,alpha)
cx += cw + 8
end
for i = 1,nl do
P.text(lines[i],x + 20,ty + 86 + (i - 1) * 25,20,white,false,0,0.92 * alpha)
end
if stamp ~= nil and stamp_a > 0 then
local sw=w * 0.5
Scr.image(UI .. Lx.code .. "_" .. stamp, if stamp == "stamp_like.png" then x + 18 else x + w - sw - 18, y + 34, sw, sw * 0.54, stamp_a)
end
if deg ~= 0 then Scr.unrot() end
end
function Bk.P.discover(y0,LW,LH)
local P=Bk.P
local x,w = 16,LW - 32
local h=LH - y0 - 138
local sw=app.swipe
local current=if sw ~= nil then sw.profile else next_profile()
if current == nil then
local cy=y0 + (LH - y0) * 0.36
Scr.rect(LW / 2 - 70,cy - 70,140,140,1,1,1,1,70)
Scr.image(UI .. "heart.png", LW / 2 - 36, cy - 33, 72, 72, 1)
P.text(Lx[857], LW / 2, cy + 92, 27, P.INK, true, 0.5)
P.text(Lx[858] .. Who.low(Who.SHOW_NAME[(Who.show())]) .. ".", LW / 2, cy + 130, 20, P.SUB, false, 0.5)
P.text(Lx[859], LW / 2, cy + 157, 20, P.SUB, false, 0.5)
P.footer(LW, LH, { { "LB", "Q", "" }, { "RB", "E", Lx[852] }, { "B", "Backspace", Lx[851] } })
return
end
local upcoming=if sw ~= nil then next_profile() else profile_after(current)
local t=if sw ~= nil then math.clamp((now - sw.t0) / 0.45,0,1) else 0
local dir=if sw ~= nil then sw.dir else 0
if upcoming ~= nil and upcoming ~= current then
local g=ease_out(t)
local k=0.93 + 0.07 * g
local ux,uy = x + w * (1 - k) / 2,y0 + (1 - g) * 12 + h * (1 - k)
P.person(upcoming,ux,uy,w * k,h * k,1,1,0,nil,0)
if g < 1 then Scr.rect(ux,uy,w * k,h * k,P.BG[1],P.BG[2],P.BG[3],0.45 * (1 - g),22) end
end
P.person(current,x + dir * t * t * LW * 1.35,y0 + t * t * 20,w,h,1,if sw ~= nil then 1 else app.photo,dir * t * 16,
if dir > 0 then "stamp_like.png" elseif dir < 0 then "stamp_nope.png" else nil, math.min(1, t * 4))
local by,bs = LH - 119,76
for _, b in ipairs({ { "btn_nope.png", 0.30, dir < 0, "X", "X", Lx[860] }, { "btn_like.png", 0.70, dir > 0, "A", "Enter", Lx[850] } }) do
local s=bs * (if b[3] then 1 + 0.18 * math.sin(math.min(1,t * 2) * math.pi) else 1)
local cx=LW * b[2]
Scr.image(UI .. b[1],cx - s / 2,by + (bs - s) / 2,s,s,1)
local kw,lw = P.key_w(b[4],b[5],24),P.width(b[6],18,false)
local kx=cx - (kw + 7 + lw) / 2
P.key(b[4],b[5],kx + kw / 2,LH - 22,24)
P.text(b[6],kx + kw + 7,LH - 22 - 10.4,18,P.SUB,false)
end
end
function Bk.P.list(rows,y,bottom,LW,kind)
local P=Bk.P
local rh=if kind == "people" then 92 elseif kind == "small" then 50 else 60
local gap=if kind == "small" then 7 else 9
local vis=math.max(1,math.floor((bottom - y + gap) / (rh + gap)))
Bk.list_scroll=Bk.list_scroll or {}
local key="p_" .. app.screen
local first=Bk.list_scroll[key] or 1
if app.sel < first then first = app.sel elseif app.sel > first + vis - 1 then first = app.sel - vis + 1 end
local maxf=math.max(1,#rows - vis + 1)
first=math.clamp(first,1,maxf)
Bk.list_scroll[key] = first
local x,w = 16,LW - 32 - (if #rows > vis then 8 else 0)
for i = first,math.min(#rows,first + vis - 1) do
local r=rows[i]
local sel=i == app.sel
local yy=y + (i - first) * (rh + gap)
P.card(x,yy,w,rh,sel)
if kind == "people" then
P.avatar(r.who,x + 12,yy + 13,66)
if r.dot then
Scr.rect(x + 11,yy + 12,18,18,1,1,1,1,9)
Scr.rect(x + 13,yy + 14,14,14,P.RED[1],P.RED[2],P.RED[3],1,7)
end
P.text(r.text,x + 92,yy + 18,24,P.INK,true,0,1,w - 108)
P.text(r.sub or "", x + 92, yy + 48, 21, if r.dot then P.INK else P.SUB, false, 0, 1, w - 108)
elseif r.sub ~= nil then
P.text(r.text,x + 16,yy + 9,20,P.INK,true,0,1,w - 32)
P.text(r.sub,x + 16,yy + 33,17,P.SUB,false,0,1,w - 32)
else
local none=r.act == "none"
local lit=sel and not none
P.text(r.text,x + 16,yy + rh / 2 - 12,21,if none then P.SUB elseif lit then P.PINK else P.INK,lit,0,1,w - 32)
end
end
if #rows > vis then
local bh=bottom - y
local k=math.max(24,bh * vis / #rows)
Scr.rect(LW - 12,y + (bh - k) * (if maxf > 1 then (first - 1) / (maxf - 1) else 0),5,k,0.70,0.72,0.80,1,2.5)
end
end
function Bk.P.chat(y,LW,LH)
local P=Bk.P
local p=app.who
if p == nil then return end
P.card(16,y,LW - 32,72,false)
P.avatar(p,28,y + 10,52)
P.text(p.name,92,y + 12,24,P.INK,true)
P.text(Who.status(p.id),92,y + 40,19,P.SUB,false)
if date and date.profile.id==p.id and date.met then
Scr.rect(280,y+27,104,9,0.90,0.89,0.93,1,4)
if date.fun>0 then Scr.rect(280,y+27,1.04*date.fun,9,P.PINK[1],P.PINK[2],P.PINK[3],1,4) end
P.text(date.fun.."/100",332,y+39,16,P.PINK,true,0.5)
end
local rows=P.rows()
local shown=math.min(#rows,4)
local oy=LH - 46 - shown * 57 + 7
if shown > 0 then P.list(rows, oy, LH - 46, LW, "small") end
local top,by = y + 80,oy - 12
Scr.clip(0,top,LW,math.max(1,oy - 6 - top))
local hist=hist_of(p.id)
for i = #hist,1,-1 do
local m=hist[i]
local lines=P.wrap(m.text,LW * 0.66,20,false)
local bw=0
for _,l in ipairs(lines) do bw = math.max(bw,P.width(l,20,false)) end
bw += 28
local bh=#lines * 25 + 17
if by < top then break end
by -= bh
local bx=if m.me then LW - 16 - bw else 16
local c=if m.me then P.PINK else P.CARD
Scr.rect(bx,by,bw,bh,c[1],c[2],c[3],1,19)
for li,l in ipairs(lines) do
P.text(l,bx + 14,by + 8 + (li - 1) * 25,20,if m.me then P.CARD else P.INK,false)
end
by -= 8
end
if #hist == 0 then
P.text(Lx[861], LW / 2, top + 40, 22, P.INK, true, 0.5)
P.text(Lx[862], LW / 2, top + 70, 20, P.SUB, false, 0.5)
end
Scr.pop()
end
function Bk.P.me(y,LW,LH)
local P=Bk.P
P.card(16,y,LW - 32,92,false)
P.avatar(nil, 28, y + 13, 66, 1, UI .. "avatar_me.png")
P.text(Who.cur,108,y + 17,26,P.INK,true)
P.text(Lx[863], 108, y + 49, 20, P.SUB, false)
y += 104
local stats={
{ Lx[864], string.format("$%d", math.floor(money)) },
{ Lx[865], car_label() },
{ Lx[866] .. partner_is, string.format("%d/10", trust) },
{ Lx.m, tostring(#match_list()) },
}
P.card(16,y,LW - 32,#stats * 48 + 8,false)
for i,st in ipairs(stats) do
local yy=y + 4 + (i - 1) * 48
P.text(st[1],32,yy + 13,20,P.SUB,false)
P.text(st[2],LW - 32,yy + 13,20,P.INK,true,1)
if i < #stats then Scr.rect(32,yy + 47.5,LW - 64,1,P.LINE[1],P.LINE[2],P.LINE[3],0.7,0) end
end
y += #stats * 48 + 20
P.list(P.rows(), y, LH - 46, LW, "row")
end
function Bk.P.match(LW,LH)
local P=Bk.P
local fx=match_fx
local t=now - fx.t0
local len=4.5
local a=math.clamp(t / 0.25,0,1) * math.clamp((len - t) / 0.35,0,1)
if a <= 0 then return end
Scr.grad(0,0,LW,LH,{ 1.0,0.24,0.50,a },{ 1.0,0.42,0.33,a },0)
for _,k in ipairs(fx.hearts) do
local ht=t - k.delay
if ht > 0 then
local s=18 + k.size * 620
local hx=k.x * (LW + s) - s + math.sin(ht * 2 + k.phase) * 12
local hy=LH - (ht * k.speed * LH * 1.2) % (LH + s)
Scr.image(UI .. "heart_white.png", hx, hy, s, s, 0.20 * a)
end
end
local pop=ease_out(t / 0.45)
local over=1 + 0.12 * math.sin(math.min(1,t / 0.6) * math.pi)
local tw=366 * pop * over
Scr.image(UI .. Lx.code .. "_match_title.png", (LW - tw) / 2, 176 - tw * 0.0885, tw, tw * 0.177, a)
local b1=a * math.clamp((t - 0.3) / 0.3,0,1)
P.text(Lx[867] .. fx.profile.name .. Lx[868], LW / 2, 226, 23, P.CARD, true, 0.5, b1)
local sl=ease_out((t - 0.15) / 0.6)
local s,cy = 186,380
local lx=-s - 10 + (LW / 2 + 22 + 10) * sl
local rx=LW + 10 - (LW / 2 + 22 + 10) * sl
Scr.rect(lx - 6,cy - s / 2 - 6,s + 12,s + 12,1,1,1,a,s / 2 + 6)
P.avatar(nil, lx, cy - s / 2, s, a, UI .. "avatar_me.png")
Scr.rect(rx - 6,cy - s / 2 - 6,s + 12,s + 12,1,1,1,a,s / 2 + 6)
P.avatar(fx.profile,rx,cy - s / 2,s,a)
local beat=ease_out((t - 0.65) / 0.3) * (1 + 0.10 * math.sin(t * 8))
if beat > 0.01 then
local d=74 * beat
Scr.rect(LW / 2 - d / 2,cy + s * 0.36 - d / 2,d,d,1,1,1,a,d / 2)
local hh=d * 0.58
Scr.image(UI .. "heart.png", LW / 2 - hh / 2, cy + s * 0.36 - hh / 2 + 1.5, hh, hh, a)
end
local b=a * math.clamp((t - 0.8) / 0.35,0,1)
P.text((if fx.profile.g == "m" then Lx[869] else Lx[870]) .. Lx[871], LW / 2, 560, 22, P.CARD, false, 0.5, b)
P.text(Lx[872], LW / 2, 590, 22, P.CARD, false, 0.5, b)
if t > 1.0 then
Scr.rect(LW / 2 - 125,660,250,56,1,1,1,b,28)
local kw, lw = P.key_w("A", "Enter", 28), P.width(Lx[873], 23, true)
local kx=LW / 2 - (kw + 10 + lw) / 2
P.key("A", "Enter", kx + kw / 2, 688, 28, b)
P.text(Lx[873], kx + kw + 10, 688 - 13.2, 23, P.PINK, true, 0, b)
end
end
function Bk.P.draw(LW,LH)
local P=Bk.P
Scr.rect(0,0,LW,LH,P.BG[1],P.BG[2],P.BG[3],1,0)
local y=P.header(LW)
local sc=app.screen
if sc == "discover" then
P.discover(y,LW,LH)
else
if sc == "matches" then
local rows=P.rows()
if #rows == 0 then
P.text(Lx[874], LW / 2, LH * 0.42, 27, P.INK, true, 0.5)
P.text(Lx[875], LW / 2, LH * 0.42 + 38, 20, P.SUB, false, 0.5)
else
P.text(Lx[876], 20, y - 2, 20, P.SUB, false)
P.list(rows, y + 28, LH - 46, LW, "people")
end
elseif sc == "chat" then
P.chat(y,LW,LH)
elseif sc == "profile" then
if app.who then
P.rows()
Bk.H.draw(Bk.profile_env(),y,LW,LH - 46)
end
elseif sc == "places" then
P.text(Lx[877], 20, y + 4, 24, P.INK, true)
P.list(P.rows(), y + 46, LH - 46, LW, "row")
elseif sc == "lang" then
P.text(Lx[1570], 20, y + 4, 24, P.INK, true)
P.list(P.rows(), y + 46, LH - 46, LW, "row")
elseif sc == "show" then
P.text(Lx[878], 20, y + 4, 24, P.INK, true)
P.text(Lx[879] .. Who.cur .. ".", 20, y + 36, 19, P.SUB, false)
P.list(P.rows(), y + 72, LH - 46, LW, "row")
elseif sc == "me" then
P.me(y,LW,LH)
end
P.footer(LW, LH, { { "LB", "Q", "" }, { "RB", "E", Lx[852] }, { "A", "Enter", "ok" },
{ "B", "Backspace", if sc == "chat" or sc == "places" or sc == "show" or sc == "profile" or sc == "lang" then Lx[880] else Lx[851] } })
end
if match_fx ~= nil then P.match(LW,LH) end
end
local function draw_phone()
Scr.showing=false
if Scr.on and not Scr.dead and phone_open() then
Scr.frame(function()
if Scr.st.ver >= 4 then
Bk.P.draw(Scr.LW,Scr.LH)
else
draw_phone_at(0,0,Scr.LW,Scr.LH,true,true)
end
end)
if app.source == "tile" then
Scr.showing=Scr.shown and Scr.st.ver >= 4
return
end
if Scr.mine() then
Scr.showing=Scr.st.ver >= 4
return
end
elseif app.source == "tile" and Scr.on and not Scr.dead then
return
end
local x,y,w,h,in_phone = Bk.phone_screen_rect()
draw_phone_at(x,y,w,h,in_phone,false)
end
local FX_LEN=4.5
start_match_fx=function(profile)
local hearts={}
for i = 1,18 do
table.insert(hearts,{
x=math.random(),speed = 0.18 + math.random() * 0.25,size = 0.025 + math.random() * 0.045,
phase=math.random() * 6.28,delay = math.random() * 1.2,
})
end
match_fx={ t0 = now,profile = profile,hearts = hearts }
end
local function draw_match_fx()
if match_fx == nil then return end
local t=now - match_fx.t0
if t > FX_LEN then
match_fx=nil
return
end
if app.visible and Scr.showing then return end
local vw,vh = viewport()
local fade=math.min(1,t / 0.3) * math.min(1,(FX_LEN - t) / 0.4)
box(0,0,vw,vh,0.10,0.02,0.07,0.86 * fade,0)
box(0,vh * 0.25,vw,vh * 0.5,PINK[1],PINK[2],PINK[3],0.18 * fade,0)
for _,hrt in ipairs(match_fx.hearts) do
local ht=t - hrt.delay
if ht > 0 then
local s=hrt.size * vh
local hx=hrt.x * vw + math.sin(ht * 2 + hrt.phase) * vw * 0.02
local hy=vh - (ht * hrt.speed * vh) % (vh + s)
image(UI .. "heart.png", hx, hy, s, s, 0.75 * fade)
end
end
local pop=ease_out(t / 0.45)
local over=1 + 0.12 * math.sin(math.min(1,t / 0.6) * math.pi)
local tw=vw * 0.42 * pop * over
local th=tw * 0.177
image(UI .. Lx.code .. "_match_title.png", (vw - tw) / 2, vh * 0.2 - th / 2 + (1 - pop) * 30, tw, th, fade)
local sw=vw * 0.2
image(UI .. Lx.code .. "_match_sub.png", (vw - sw) / 2, vh * 0.2 + th / 2 + 8, sw, sw * 0.121, fade * math.min(1, math.max(0, (t - 0.3) / 0.3)))
local slide=ease_out((t - 0.2) / 0.6)
local s=vh * 0.24
local gap=vh * 0.03
local cxm=vw / 2
local ly=vh * 0.5 - s / 2
local lx=(cxm - s - gap) * slide - s * (1 - slide)
local rx=(cxm + gap) * slide + vw * (1 - slide)
box(lx - 6,ly - 6,s + 12,s + 12,1,1,1,fade,18)
image(UI .. "avatar_me.png", lx, ly, s, s, fade)
box(rx - 6,ly - 6,s + 12,s + 12,1,1,1,fade,18)
if not image(match_fx.profile.avatar,rx,ly,s,s,fade) then
box(rx,ly,s,s,PINK[1],PINK[2],PINK[3],fade,14)
end
local hs=s * 0.38 * (1 + 0.08 * math.sin(t * 8))
image(UI .. "heart.png", cxm - hs / 2, ly + s / 2 - hs / 2, hs, hs, fade * slide)
local msg=match_fx.profile.name .. Lx[881]
local mw=measure(msg,FONT_BIG)
text((vw - mw) / 2,ly + s + 26,msg,1,1,1,fade,FONT_BIG)
local hint=(if match_fx.profile.g == "m" then Lx[869] else Lx[870]) .. Lx[882]
local hw=measure(hint,FONT_SMALL)
text((vw - hw) / 2,ly + s + 68,hint,1,1,1,0.8 * fade,FONT_SMALL)
end
Lx.on_hud=(function()
Bk.hud_t=prof.now()
local okv,vw,vh = pcall(vise.ui.viewport_size)
if okv and type(vw) == "number" and vw > 0 and type(vh) == "number" and vh > 0 then
last_vw,last_vh = vw,vh
end
if not fonts_checked and (app.visible or match_fx ~= nil) then
pcall(check_fonts)
fonts_checked=true
end
if app.visible then
local td=prof.now()
local ok,err = pcall(draw_phone)
prof.add("draw", prof.now() - td)
if not ok then log_once("draw", "phone draw failed: " .. tostring(err)) end
end
if Bk.rt_hint and not app.visible then
if not fonts_checked then
pcall(check_fonts)
fonts_checked=true
end
pcall(Bk.T.hud,nil,last_vw,last_vh)
end
if Bk.prompt ~= nil then
if not fonts_checked then
pcall(check_fonts)
fonts_checked=true
end
local okp,errp = pcall(function() if not app.visible then Bk.T.hud(Bk.prompt,last_vw,last_vh) end end)
if not okp then log_once("prompt", "prompt draw failed: " .. tostring(errp)) end
end
if match_fx ~= nil then
local ok,err = pcall(draw_match_fx)
if not ok then
log_once("fx", "match animation failed: " .. tostring(err))
match_fx=nil
end
end
local h=Bk.h2
if h and h.alpha>0 then pcall(vise.ui.draw_rect,0,0,last_vw,last_vh,0,0,0,h.alpha,0) end
end)
local tile_id=Lx.tile
Bk.tile_token=tile_id
Lx.open=function() app_open("tile") end
local tile_next=0.0
function Bk.tile_tick(dt)
if tile_id ~= nil or bad("tile") then return end
tile_next -= dt
if tile_next > 0.0 then return end
tile_next=8.0
local ok, id = guarded("tile", function()
local made,err = GameUI.phone.app({
id="swipe", label = "Swipe", icon_path = "swipe_icon.png",
on_open=function()
Lx.open()
end,
})
if not made then
log_once("tile", "phone tile not yet: " .. tostring(err))
end
return made
end)
if ok and type(id) == "number" then
tile_id=id
Bk.tile_token=id
vise.log("swipe: phone tile registered (id " .. tostring(id) .. ")")
end
end
local car_check,money_check,ui_next = 0.0,1.0,0.0
local resumed=false
function prof.log()
local f=math.max(1,prof.frames)
local parts={}
local total=0.0
for name,t in pairs(prof.t) do
total += t
table.insert(parts,{ name = name,avg = t / f,worst = prof.worst[name] or 0.0 })
end
table.sort(parts,function(a,b) return a.avg > b.avg end)
local out={}
for i = 1,math.min(6,#parts) do
table.insert(out, string.format("%s %.3f/%.1f", parts[i].name, parts[i].avg, parts[i].worst))
end
local all=""
local oks,snap = pcall(vise.perf.stats)
if oks and type(snap) == "table" and type(snap.scripts) == "table" then
local each={}
for _,sc in ipairs(snap.scripts) do
table.insert(each, string.format("%s %.2f", tostring(sc.name), tonumber(sc.avg_ms) or 0))
end
all=" | all scripts ms/tick: " .. table.concat(each, ", ")
end
local build=""
local okn, NA = pcall(require, "game_ui_native")
if okn and type(NA) == "table" and type(NA.provider_from) == "function" then
local tb=prof.now()
pcall(NA.provider_from,vise.gameui)
build=string.format(" | ui bridge rebuild %.2f ms", prof.now() - tb)
end
vise.log(string.format("swipe: perf %d frames: tick avg %.3f ms; ms avg/worst: %s%s%s",
prof.frames, total / f, table.concat(out, ", "), all, build))
prof.t,prof.worst,prof.frames = {},{},0
end
function Bk.sync_save()
local ready,changed=Bk.S.poll()
if not ready then return false end
if changed then
table.clear(later)
table.clear(shown_now)
Bk.pending,Bk.h2_offer,app.rows_cache,app.topics=nil,nil,nil,nil
Who.restore_mail()
Who.restored=true
Who.switch(Who.cur,true)
resumed=false
end
return true
end
Lx.on_tick=(function(dt)
local okSave,ready=pcall(Bk.sync_save)
if not okSave then log_once("saveRead","save read failed "..tostring(ready)) end
if not okSave or not ready then return end
if not app.visible then
Scr.pending=false
local oki,erri = pcall(Scr.idle)
if not oki then log_once("scr_idle", "phone screen warm-up failed: " .. tostring(erri)) end
else
if Scr.pending then
local oks,errs = pcall(Scr.send)
if not oks then log_once("scr_send", "phone screen send failed: " .. tostring(errs)) end
end
if app.visible and app.source == "tile" and Scr.on and not Scr.dead then
local okw,errw = pcall(Scr.watch_open)
if not okw then log_once("scr_watch", "phone screen watch failed: " .. tostring(errw)) end
end
end
now += dt
Bk.last_dt=dt
if Bk.locked and now > (Bk.unlock_at or 0) then
Bk.control(true)
Bk.embracing=false
end
pcall(Bk.device_tick)
prof.frames += 1
local t0=prof.now()
ui_next -= dt
if ui_next <= 0.0 then
ui_next=0.1
pcall(GameUI.update)
if date ~= nil then prof.add("gameui_date", prof.now() - t0) end
end
local t1=prof.now(); prof.add("gameui", t1 - t0)
run_later()
local okw,errw = pcall(Who.tick,dt)
if not okw then log_once("who", "character check failed: " .. tostring(errw)) end
local okmail,mailerr = pcall(Who.update_mail,dt)
if not okmail then log_once("mail", "mail tick failed: "..tostring(mailerr)) end
Bk.tile_tick(dt)
local t2=prof.now(); prof.add("misc", t2 - t1)
if director:pending_count() > 0 then
guarded("spawn", function() director:tick(dt) end)
else
director:tick(dt)
end
local t3=prof.now(); prof.add("director", t3 - t2)
Bk.date_tick(dt)
do
local ok,err=pcall(Bk.home_watch)
if not ok then log_once("homeWatch",tostring(err)) end
end
if date and date.home then Bk.home_tick() end
do
local ok,err=pcall(Bk.h2_tick)
if not ok then pcall(Bk.h2_stop,"error") log_once("home2",tostring(err)) end
end
if Bk.traceHeart then
local ok,err=guarded("heartTrace",Bk.heart_frame)
if not ok then Bk.heart_end(tostring(err)) end
end
local okg,errg = pcall(Bk.guard_tick)
if not okg then log_once("guard", "guard tick failed: " .. tostring(errg)) end
if not Bk.h2 then
Bk.follow_tick(dt)
hold_tick(dt)
end
Bk.interact_tick(dt)
Bk.T.now=now
Bk.T.away()
Bk.T.calls(Bk.ph)
if date and now >= (Bk.talk_t or 0) then
Bk.talk_t=now + 0.25
pcall(function()
local me=my_pos()
Bk.T.tick(date,affinity_of(date.profile.id),me and in_vehicle(me),not me or Bk.embracing or Bk.h2 or Bk.giving or date.cab or Bk.app_visible())
end)
end
if not Bk.h2 then
local okpt,errpt = pcall(Bk.partner_tick,dt)
if not okpt then log_once("asjl", "partner tick failed: " .. tostring(errpt)) end
end
if not (Bk.h2 and Bk.h2.isolated) then no_fight_tick() end
if date ~= nil then
pcall(Bk.prompt_tick)
pcall(Bk.block_tick)
if not Bk.h2 then
local okr,errr = pcall(Bk.rt_tick)
if not okr then log_once("rt", "RT tick failed: " .. tostring(errr)) end
end
else
Bk.hold_by_rt,Bk.rt_wait_up = false,false
if Bk.blocked_ped ~= nil then pcall(Bk.block_tick) end
end
if not Bk.h2 then
local oks2,errs2 = pcall(Bk.side_tick,dt)
if not oks2 then log_once("side", "side tick failed: " .. tostring(errs2)) end
end
Bk.R.cam_run(dt)
marker_tick(dt)
Bk.give_tick()
Bk.T.door_tick(date)
if date or Bk.nativeWalk then
local okWalk,walkErr = pcall(Bk.walk_tick)
if not okWalk then
Bk.walkTried=true
Bk.walk_end("error")
log_once("nativeWalkError","native walk error "..tostring(walkErr))
end
end
local oke,erre = pcall(Bk.embrace_tick)
if not oke then log_once("embrace", "embrace tick failed: " .. tostring(erre)); pcall(Bk.embrace_cancel, "error") end
local okb,errb = pcall(Bk.body_tick)
if not okb then log_once("body", "body tick failed: " .. tostring(errb)) end
local t4=prof.now(); prof.add("date", t4 - t3)
car_check += dt
if car_check >= 0.5 then
car_check=0.0
Bk.read_car()
end
money_check += dt
if money_check >= 2.0 then
money_check=0.0
Bk.read_money()
end
local t5=prof.now(); prof.add("car_money", t5 - t4)
local oka,erra = pcall(app_tick,dt)
if not oka then log_once("app", "app tick failed: " .. tostring(erra)) end
local t6=prof.now(); prof.add("app", t6 - t5)
local okl,errl = pcall(lucia2_tick,dt)
if not okl then log_once("l2tick", "lucia 2 tick failed: " .. tostring(errl)) end
if not resumed then
resumed=true
guarded("resume", resume_chats)
Bk.sms_each(Bk.sms_label)
end
if Lx.back and not Lx.want then
-- back on the profile screen, where it was chosen
Lx.back_t=(Lx.back_t or 0) + dt
if Lx.back_t > 0.3 and (Lx.back ~= "tile" or Scr.hello or Scr.dead or not Scr.on or Lx.back_t > 1.5) then
local from=Lx.back
Lx.back,Lx.back_t=nil,nil
if not app.visible and (from ~= "tile" or phone_open()) then
goto_screen("me")
app_open(from)
end
end
end
local wrote,err=pcall(Bk.S.flush)
if not wrote then log_once("saveWrite","save write failed "..tostring(err)) end
prof.add("rest", prof.now() - t6)
prof.next_log -= dt
if prof.next_log <= 0.0 then
prof.next_log=60.0
pcall(prof.log)
end
end)
-- free = nobody would vanish; ready = free, and nothing is about to happen or be saved
Lx.free=function() return date == nil and next(companions) == nil and #Bk.T.leaving == 0 and not Bk.h2 and not Bk.traceHeart end
Lx.ready=function() return Lx.free() and not Bk.S.dirty and #later == 0 and match_fx == nil end
Lx.on_unload=(function(reason)
Lx.back=if reason == "language" and app.visible then app.source else nil
if reason ~= "shutdown" then
Bk.sms_each(function(h) vise.native.call("VISE::_CLEAR_TEXT_LABEL", "u32->b", h) end)
end
pcall(Bk.R.cam_off)
Bk.gift_end()
if Bk.h2 then pcall(Bk.h2_stop, "unload") end
Bk.h2_offer=nil
Bk.T.hang(Bk.ph)
for key,q in pairs(Who.queue) do Who.save_mail(key,q) end
if Bk.aff ~= nil then pcall(Bk.embrace_cancel, "unload") end
if Bk.melee_off then pcall(Bk.no_melee,false) end
if Bk.blocked_ped ~= nil and exists(Bk.blocked_ped) then
pcall(Bk.block_target,Bk.blocked_ped,false)
Bk.blocked_ped=nil
end
pcall(Bk.side_release,nil)
if Bk.locked then Bk.control(true) end
app_close()
drop_group()
lucia2_off()
for _,id in pairs(markers) do
pcall(GameUI.remove_blip,id)
end
pcall(Bk.R.clear)
if date and date.cab then Bk.cab_clear(date.cab) date.cab=nil end
for _,c in pairs(companions) do
pcall(vise.native.call, "PED::SET_PED_CONFIG_FLAG", "h,i32,b->", c.ped, 222, false)
end
local paired=false
local me=player_ped()
for _,c in pairs(companions) do
Bk.busy_at=0
if me and exists(c.ped) and Bk.partner_busy(me,c.ped) then
paired=true
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", me, false)
pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h,b->", c.ped, false)
end
end
director:cleanup(if paired then "release" else "delete")
Bk.phone_overlay(false)
Lx.tile=if reason == "language" then tile_id else nil
if tile_id ~= nil and reason ~= "language" then
pcall(GameUI.phone.remove, "app", tile_id)
tile_id=nil
Bk.tile_token=nil
end
end)
do
local P=type(vise.gameui) == "table" and vise.gameui.phone or nil
if type(P) == "table" and type(P.overlay_set) == "function" then
local okst,st = pcall(P.screen_state)
if okst and type(st) == "table" and st.native_overlay_busy == true then
local ok,r,err = pcall(P.overlay_set,0,false)
vise.log("swipe: cleared the test overlay state -> " .. tostring(ok) .. " " .. tostring(r) .. " " .. tostring(err))
end
end
end
vise.log("swipe: Swipe " .. VERSION .. " loaded: open the Swipe tile in the phone (or press End)")
end
