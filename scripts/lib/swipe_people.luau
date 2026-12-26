--!nonstrict
return function(Lx)
-- 2.25: the people of Swipe: profile, own story in the chat, own words.
-- The texts come from pessoas/*.txt (python pessoas.py writes this file).
local H={}
H.CHAT={
    {
        { Lx[215], { Lx[216], "flerte", Lx[217], Lx[218] }, { Lx[219], "calma", Lx[220], Lx[221] }, { Lx[222], "carro", Lx[223], Lx[224] }, { Lx[225], "piada", Lx[226], Lx[227] } },
        { Lx[228], { Lx[229], "flerte", Lx[230], Lx[231] }, { Lx[232], "piada", Lx[233], Lx[234] }, { Lx[235], "carro", Lx[236], Lx[237] }, { Lx[238], "calma", Lx[239], Lx[240] } },
        { Lx[241], { Lx[242], "piada", Lx[243], Lx[244] }, { Lx[245], "flerte", Lx[246], Lx[247] }, { Lx[248], "calma", Lx[249], Lx[250] }, { Lx[251], "festa", Lx[252], Lx[253] } },
    },
    {
        { Lx[254], { Lx[255], "carro", Lx[256], Lx[257] }, { Lx[258], "calma", Lx[259], Lx[260] }, { Lx[261], "festa", Lx[262], Lx[263] }, { Lx[264], "piada", Lx[265], Lx[266] } },
        { Lx[267], { Lx[268], "calma", Lx[269], Lx[270] }, { Lx[271], "festa", Lx[272], Lx[273] }, { Lx[274], "carro", Lx[275], Lx[276] }, { Lx[277], "flerte", Lx[278], Lx[279] } },
    },
    {}, -- p.q
    {
        { Lx[280], { Lx[281], "flerte", Lx[282], Lx[283] }, { Lx[284], "calma", Lx[285], Lx[286] }, { Lx[287], "carro", Lx[288], Lx[289] }, { Lx[290], "piada", Lx[291], Lx[292] } },
        { Lx[293], { Lx[294], "carro", Lx[295], Lx[296] }, { Lx[297], "festa", Lx[298], Lx[299] }, { Lx[300], "calma", Lx[301], Lx[302] }, { Lx[303], "piada", Lx[304], Lx[305] } },
        { Lx[306], { Lx[307], "carro", Lx[308], Lx[309] }, { Lx[310], "calma", Lx[311], Lx[312] }, { Lx[313], "festa", Lx[314], Lx[315] }, { Lx[316], "flerte", Lx[317], Lx[318] } },
    },
    {
        { Lx[319], { Lx[320], "calma", Lx[321], Lx[322] }, { Lx[323], "flerte", Lx[324], Lx[325] }, { Lx[326], "carro", Lx[327], Lx[328] } },
        { Lx[329], { Lx[330], "calma", Lx[331], Lx[332] }, { Lx[333], "flerte", Lx[334], Lx[335] }, { Lx[336], "carro", Lx[337], Lx[338] } },
    },
    {
        { Lx[339], { Lx[340], "piada", Lx[341], Lx[342] }, { Lx[343], "festa", Lx[344], Lx[345] }, { Lx[346], "carro", Lx[347], Lx[348] } },
        { Lx[349], { Lx[350], "festa", Lx[351], Lx[352] }, { Lx[353], "piada", Lx[354], Lx[355] }, { Lx[356], "calma", Lx[357], Lx[358] } },
    },
    {
        { Lx[359], { Lx[360], "calma", Lx[361], Lx[362] }, { Lx[363], "flerte", Lx[364], Lx[365] }, { Lx[366], "festa", Lx[367], Lx[368] } },
        { Lx[369], { Lx[370], "flerte", Lx[371], Lx[372] }, { Lx[373], "piada", Lx[374], Lx[375] }, { Lx[376], "calma", Lx[377], Lx[378] } },
    },
    {
        { Lx[379], { Lx[380], "calma", Lx[381], Lx[382] }, { Lx[383], "carro", Lx[384], Lx[385] }, { Lx[386], "piada", Lx[387], Lx[388] } },
        { Lx[389], { Lx[390], "calma", Lx[391], Lx[392] }, { Lx[393], "flerte", Lx[394], Lx[395] }, { Lx[396], "festa", Lx[397], Lx[398] } },
    },
    {
        { Lx[399], { Lx[400], "flerte", Lx[401], Lx[402] }, { Lx[403], "calma", Lx[404], Lx[405] }, { Lx[406], "festa", Lx[407], Lx[408] }, { Lx[409], "piada", Lx[410], Lx[411] } },
        { Lx[412], { Lx[413], "carro", Lx[414], Lx[415] }, { Lx[416], "calma", Lx[417], Lx[418] }, { Lx[419], "festa", Lx[420], Lx[421] }, { Lx[422], "flerte", Lx[423], Lx[424] } },
    },
}
-- Small talk once you know each other: { what you say, lands, does not }.
H.CHAT.KINDS = { "flerte", "piada", "carro", "calma", "festa" }
H.CHAT.topics = {
    flerte = { { Lx[425], Lx[426], Lx[427] }, { Lx[428], Lx[429], Lx[430] }, { Lx[431], Lx[432], Lx[433] } },
    piada = { { Lx[434], Lx[435], Lx[436] }, { Lx[437], Lx[438], Lx[439] }, { Lx[440], Lx[441], Lx[442] } },
    carro = { { Lx[443], Lx[444], Lx[445] }, { Lx[446], Lx[447], Lx[448] }, { Lx[449], Lx[450], Lx[451] } },
    calma = { { Lx[452], Lx[453], Lx[454] }, { Lx[455], Lx[456], Lx[457] }, { Lx[458], Lx[459], Lx[460] } },
    festa = { { Lx[461], Lx[462], Lx[463] }, { Lx[464], Lx[465], Lx[466] }, { Lx[467], Lx[468], Lx[469] } },
}
H.CHAT.chains = {
    flerte = {
        { Lx[470], Lx[471], Lx[472], Lx[473], Lx[474], Lx[475] },
        { Lx[476], Lx[477], Lx[478], Lx[479], Lx[480], Lx[481] },
        { Lx[482], Lx[483], Lx[484], Lx[485], Lx[486], Lx[487] },
        { Lx[488], Lx[489], Lx[490], Lx[491], Lx[492], Lx[493] },
        { Lx[494], Lx[495], Lx[496], Lx[497], Lx[498], Lx[499] },
        { Lx[500], Lx[501], Lx[502], Lx[503], Lx[504], Lx[505] },
        { Lx[506], Lx[507], Lx[508], Lx[509], Lx[510], Lx[511] },
    },
    piada = {
        { Lx[512], Lx[513], Lx[514], Lx[515], Lx[516], Lx[517] },
        { Lx[518], Lx[519], Lx[520], Lx[521], Lx[522], Lx[523] },
        { Lx[524], Lx[525], Lx[526], Lx[527], Lx[528], Lx[529] },
        { Lx[530], Lx[531], Lx[532], Lx[533], Lx[534], Lx[535] },
        { Lx[536], Lx[537], Lx[538], Lx[539], Lx[540], Lx[541] },
        { Lx[542], Lx[543], Lx[544], Lx[545], Lx[546], Lx[547] },
        { Lx[548], Lx[549], Lx[550], Lx[551], Lx[552], Lx[553] },
    },
    carro = {
        { Lx[554], Lx[555], Lx[556], Lx[557], Lx[558], Lx[559] },
        { Lx[560], Lx[561], Lx[562], Lx[563], Lx[564], Lx[565] },
        { Lx[566], Lx[567], Lx[568], Lx[569], Lx[570], Lx[571] },
        { Lx[572], Lx[573], Lx[574], Lx[575], Lx[576], Lx[577] },
        { Lx[578], Lx[579], Lx[580], Lx[581], Lx[582], Lx[583] },
        { Lx[584], Lx[585], Lx[586], Lx[587], Lx[588], Lx[589] },
        { Lx[590], Lx[591], Lx[592], Lx[593], Lx[594], Lx[595] },
    },
    calma = {
        { Lx[596], Lx[597], Lx[598], Lx[599], Lx[600], Lx[601] },
        { Lx[602], Lx[603], Lx[604], Lx[605], Lx[606], Lx[607] },
        { Lx[608], Lx[609], Lx[610], Lx[611], Lx[612], Lx[613] },
        { Lx[614], Lx[615], Lx[616], Lx[617], Lx[618], Lx[619] },
        { Lx[620], Lx[621], Lx[622], Lx[623], Lx[624], Lx[625] },
        { Lx[626], Lx[627], Lx[628], Lx[629], Lx[630], Lx[631] },
        { Lx[632], Lx[633], Lx[634], Lx[635], Lx[636], Lx[637] },
    },
    festa = {
        { Lx[638], Lx[639], Lx[640], Lx[641], Lx[642], Lx[643] },
        { Lx[644], Lx[645], Lx[646], Lx[647], Lx[648], Lx[649] },
        { Lx[650], Lx[651], Lx[652], Lx[653], Lx[654], Lx[655] },
        { Lx[656], Lx[657], Lx[658], Lx[659], Lx[660], Lx[661] },
        { Lx[662], Lx[663], Lx[664], Lx[665], Lx[666], Lx[667] },
        { Lx[668], Lx[669], Lx[670], Lx[671], Lx[672], Lx[673] },
        { Lx[674], Lx[675], Lx[676], Lx[677], Lx[678], Lx[679] },
    },
}
H.CHAT.meh = { Lx[680], Lx[681], Lx[682], Lx[683] }
local HAS={de=true,en=true,es=true,fr=true,it=true,pl=true,pt=true,ru=true}
local P=if Lx.code=="de" then require("swipe_people_de")(Lx) else if Lx.code=="en" then require("swipe_people_en")(Lx) else if Lx.code=="es" then require("swipe_people_es")(Lx) else if Lx.code=="fr" then require("swipe_people_fr")(Lx) else if Lx.code=="it" then require("swipe_people_it")(Lx) else if Lx.code=="pl" then require("swipe_people_pl")(Lx) else if Lx.code=="pt" then require("swipe_people_pt")(Lx) else if Lx.code=="ru" then require("swipe_people_ru")(Lx) else {}
H.P=P
-- Mandy talks to Lucia in another way; with Jason her chat stays in swipe_world.
-- [woman/man] in a text = who you play
local ready={Lucia={},Jason={}}
local function read(t,k)
 if type(t)=="string" then return (string.gsub(t,"%[([^/%]]*)/([^%]]*)%]",k)) end
 if type(t)~="table" then return t end
 local o={}
 for i,x in pairs(t) do o[i]=read(x,k) end
 return o
end
function H.info(w,id)
 if not HAS[Lx.code] then return nil end
 local i=if w=="Lucia" and id==9 then 109 else id
 local d=if w=="Lucia" then ready.Lucia else ready.Jason
 if not d[i] and P[i] then d[i]=read(P[i],if w=="Lucia" then "%1" else "%2") end
 return d[i]
end
function H.of(w,id)
 local x=H.info(w,id)
 return if x and x.stages then x else nil
end
-- the chat steps in the app's form; the best answer is not always the first
function H.script(w,p)
 local x=H.of(w,p.id)
 if not x then return nil end
 if x.script then return x.script end
 local points={2,1,if (p.hard or 1)>1 then -2 else -1}
 local out={}
 for s,st in ipairs(x.stages) do
  local r={}
  for i=0,2 do
   local k=(i+p.id+s*(if p.id%2==0 then 1 else 2))%3+1
   r[i+1]={st[k][1],points[k],st[k][2]}
  end
  out[s]={ask=st.ask,replies=r}
 end
 x.script=out
 return out
end
function H.chains(w,id,tag)
 local x=H.of(w,id)
 return x and string.sub(tag,1,1)=="q" and x.chains[string.sub(tag,2)] or nil
end
-- the app's fixed messages -> which of the person's own lines
H.FIXED={
 [Lx[741]]="kiss",[Lx[742]]="hug",
 [Lx[1323]]="bye",[Lx[1324]]="bye",
 [Lx[732]]="onway",[Lx[758]]="here",
 [Lx[832]]="busy",[Lx[833]]="busy",
}
function H.say(w,id,s)
 local x=H.of(w,id)
 local k=x and H.FIXED[s]
 return if k then x.msg[k] else s
end
-- where to pick someone up
function H.pickup(w,id,place)
 local x=H.of(w,id)
 local t=if x then x.msg.pickup elseif id==9 then Lx[1564] else Lx[1565]
 return (string.gsub(t,"#P",function() return place end))
end
function H.late(w,id)
 local x=H.of(w,id)
 return if x then x.msg.late elseif id==9 then Lx[1566] else Lx[1567]
end

-- ---- the profile screen -------------------------------------------------
-- e = { P = phone drawing, S = screen, g = woman/man text, w = who you play,
--   p = person, hard = name, status = text, done = chat finished, sel = row, again = button on, sure = pressed once }
local function blocks(e)
 local x=H.info(e.w,e.p.id)
 local b={{Lx[1545],e.p.bio}}
 if x then
  b[2]={Lx[1546],chips=x.like}
  b[3]={Lx[1547],x.good}
  b[4]={Lx[1548],x.bad}
  b[5]={Lx[1549],x.date}
  b[6]={Lx[1550],x.story}
  b[7]={Lx[1551],if e.done then x.secret else e.g(Lx[1552])}
 end
 return b
end
local HEAD,PAD=104,14
local function measure(e,LW)
 local P,y,out=e.P,HEAD+10+(if e.invite then 60 else 0),{}
 local w=LW-32-PAD*2
 for _,b in ipairs(blocks(e)) do
  local o={title=b[1],y=y}
  if b.chips then
   local cx,cy=0,0
   o.chips={}
   for _,t in ipairs(b.chips) do
    local cw=P.width(t,18,true)+24
    if cx>0 and cx+cw>w then cx,cy=0,cy+38 end
    table.insert(o.chips,{t,cx,cy,cw})
    cx+=cw+8
   end
   o.h=cy+32+44
  else
   o.lines=P.wrap(b[2],w,20,false)
   o.h=#o.lines*25+46
  end
  y+=o.h+9
  table.insert(out,o)
 end
 return out,y
end
-- how many steps the screen scrolls (one row each; the last one may be the button)
function H.steps(e,LW,room)
 local _,h=measure(e,LW)
 if e.again then h+=60 end
 return math.max(1,math.ceil((h-room)/130)+1)
end
function H.draw(e,y,LW,bottom)
 local P,S,p=e.P,e.S,e.p
 local out,h=measure(e,LW)
 local all=if e.again then h+60 else h
 local room=bottom-y
 local top=y-math.clamp((e.sel-1)*130,0,math.max(0,all-room))
 S.clip(0,y-4,LW,room+4)
 P.card(16,top,LW-32,HEAD,false)
 P.avatar(p,28,top+12,80)
 P.text(if p.age then p.name..", "..p.age else p.name,122,top+15,27,P.INK,true,0,1,LW-150)
 local hc=P.HARD[p.hard or 1]
 local hw=P.width(e.hard,16,true)+20
 S.rect(122,top+48,hw,26,hc[1],hc[2],hc[3],0.92,13)
 P.text(e.hard,132,top+52,16,P.CARD,true)
 P.text(e.status,122,top+79,17,P.SUB,false,0,1,LW-150)
 if e.invite then
  P.card(16,top+HEAD+9,LW-32,50,e.sel==1)
  P.text(e.invite,LW/2,top+HEAD+22,20,if e.sel==1 then P.PINK else P.INK,true,0.5)
 end
 for _,o in ipairs(out) do
  local yy=top+o.y
  if yy<bottom and yy+o.h>y-4 then
   P.card(16,yy,LW-32,o.h,false)
   P.text(o.title,16+PAD,yy+9,18,P.PINK,true)
   if o.chips then
    for _,c in ipairs(o.chips) do
     S.rect(16+PAD+c[2],yy+36+c[3],c[4],32,0.99,0.90,0.94,1,16)
     P.text(c[1],16+PAD+c[2]+12,yy+42+c[3],18,P.INK,true)
    end
   else
    for i,l in ipairs(o.lines) do P.text(l,16+PAD,yy+34+(i-1)*25,20,P.INK,false) end
   end
  end
 end
 if e.again then
  P.card(16,top+h,LW-32,50,e.last)
  P.text(if e.sure then Lx[1553] else Lx[1554],LW/2,top+h+13,20,if e.last then P.PINK else P.INK,true,0.5)
 end
 S.pop()
 if all>room then
  local k=math.max(24,room*room/all)
  S.rect(LW-11,y+(room-k)*math.clamp((e.sel-1)*130/(all-room),0,1),5,k,0.70,0.72,0.80,1,2.5)
 end
end
-- the same for the overlay without the phone screen: plain lines
function H.lines(e,maxw)
 local out={}
 if e.invite then table.insert(out,{e.invite,true}) end
 for _,b in ipairs(blocks(e)) do
  table.insert(out,{b[1],true})
  for _,l in ipairs(e.P.wrap(if b.chips then table.concat(b.chips,", ") else b[2],maxw,18,false)) do table.insert(out,{l,false}) end
 end
 if e.again then table.insert(out,{if e.sure then Lx[1553] else Lx[1554],true}) end
 return out
end
return H
end
