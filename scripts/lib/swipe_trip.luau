--!nonstrict
-- 2.25: a date is a small mission. The person waits somewhere near you (heart and
-- route on the map); you go there, pick them up, and the way to the place follows.
-- Positions: "GTA VI Landmarks Data" (CC BY 4.0) by gtadb.org and contributors,
-- https://map.gtadb.org (a choice of public places; reformatted).
return function(v, Bk, Who, Lx)
local R={}
-- x, y, name, kind: g garage or petrol, c food, b bar, p beach, r art or books, s shops, h hotel, e park or sport
R.SPOTS={
 {1628,130,"LTD Gas Station","g"},{1690,197,"Escalera Rent-a-Car","g"},{1837,1170,"JiffiRent","g"},{1688,482,"Wipeout Surf Store","p"},{1708,1219,"Kaimana Surf & Skate Shop","p"},
 {1572,1305,"Beach Please","p"},{2024,338,"Beach Volleyball","p"},{2022,388,"Muscle Sands","p"},{1926,421,"Bobby Hurricane's","p"},{1633,470,"Bean Machine","c"},
 {1745,478,"Lou's Diner","c"},{1690,465,"Pablo's Tacos","c"},{1735,413,"Colette French Bakery","c"},{1602,1362,"Rusty Brown's Ring Donuts","c"},{1723,836,"Zoom Burger","c"},
 {1726,868,"Flamingo's Ice Cream","c"},{1641,943,"Barilotti Cucina Italiana","c"},{1720,1201,"Cluckin' Bell","c"},{1885,1352,"Bean Machine","c"},{1724,-149,"Fate's Brew Coffee House","c"},
 {1685,402,"Elements Bar & Lounge","b"},{1627,1368,"Laurie's Cocktail Lounge","b"},{1924,493,"The Banana Hole","b"},{2093,1154,"The Atoll Bar & Grill","b"},{1930,539,"The Neptune","h"},
 {1978,806,"Cirque de Cuisine","h"},{1970,8,"The Sumerian Hotel","h"},{1910,396,"Atlantis Hotel","h"},{1845,-245,"Annabelle Hotel","h"},{1556,1280,"Juxta Gallery","r"},
 {1814,1395,"Dystopia Gallery","r"},{1792,1474,"Vice Museum of Art","r"},{2010,605,"Elliott Design Museum","r"},{1828,1477,"Crayshaw Park","e"},{1776,991,"Culture Skateboarding","e"},
 {1802,1307,"Overboard Board Game Cafe","r"},{1603,1288,"Trinity Theater","r"},{1599,606,"Holden Food Store","s"},{1754,1292,"Ocean Beach Pharmacy","s"},{1409,2803,"Vice Regal Hotel","h"},
 {1420,1766,"Ajax Gym","e"},{1531,2083,"Void Gallery","r"},{1722,2186,"The Wash Haus","h"},{1964,1865,"High Tide Hotel","h"},{1699,1673,"Firefly Plaza","s"},
 {-1558,-65,"Xero Gas Station","g"},{-1305,994,"Xero Gas Station","g"},{-1101,724,"Emilio's Auto Center","g"},{-1130,1199,"Auto Shop","g"},{-870,972,"Rideout Customs","g"},
 {-241,1954,"Stockyard Speedshop","g"},{-1164,-119,"Euroform Automotive","g"},{-1220,-4,"Café Coyote","c"},{-1216,105,"Yuma's Restaurant","c"},{-1215,36,"Matador Park","e"},
 {-1163,111,"Calle Creativa","r"},{-1183,103,"El Lienzo Art Supplies","r"},{-1066,1354,"Restaurant Anel","c"},{-1067,1337,"Ti Bibliyotek Bookstore","r"},{-1126,1116,"Duke's Iron Boxing Gym","e"},
 {-1249,1004,"Cornerback Sports Bar & Grill","b"},{-1312,919,"Lou's Restaurant","c"},{-507,-489,"Roasters Coffee Cafe","c"},{-515,-470,"Mammacita's","c"},{-649,-112,"Sun International Mall","s"},
 {-476,316,"Break Inn","h"},{-272,-501,"Clarissa Hotel","h"},{-679,483,"NINE1NINE","b"},{-774,467,"The Vault","b"},{-106,-10,"V-Rock Café","b"},
 {-307,451,"Sahara Arena","e"},{-411,1640,"Bean Machine","c"},{-612,1034,"Neveah's Bakery & Cafe","c"},{-359,1571,"Bruiser Skate Shop","s"},{-309,1838,"Spiral Cafe","c"},
 {-338,1914,"Rosa's Cocktail Bar","b"},{-368,1840,"Redford Gallery","r"},{-381,1669,"Vice Vinyl","r"},{-356,1839,"Block Books","r"},{-285,2184,"Cazzotto Espresso Bar","c"},
 {-40,2020,"State Gallery","r"},{-425,2175,"Etna Gallery","r"},{-902,-1060,"Cafe Carraway","c"},{-912,-1017,"Podium Sports","e"},{-851,-513,"The Moorhouse Gallery","r"},
 {-1074,-1358,"Full Plate Brasserie","c"},{-309,-1866,"Courtland Park Tennis Complex","e"},{0,-1754,"Vice City Oceanarium","e"},{-1652,-2373,"Peewees","c"},{-1318,-1910,"Pompano Bistro","c"},
 {-1829,-2443,"Gator Plaza","s"},{-1275,-713,"Vice City Megamart","s"},{-1531,2777,"Between the Lines Bookstore","r"},{-1391,2727,"Goode & Wilde Wine Warehouse","b"},{-1281,2589,"Chariot Grand Forum Hotel","h"},
 {-173,3109,"Vice City Casino","b"},{171,4021,"Xero Gas Station","g"},{-304,4201,"Arrow Gas Station","g"},{-333,4052,"Evergreen Mall","s"},{-502,4868,"Chariot Hotel and Resort","h"},
 {-2568,-3617,"LTD Gas Station","g"},{-3280,-2993,"Xero Gas Station","g"},{-2224,-3244,"Bite","c"},{-2570,-3532,"Te Invito","c"},{-2592,-3880,"Skeeter's","c"},
 {-2550,-3365,"Vinylism","r"},{-2596,-3180,"Mariana's Cafeteria","c"},{-2248,-3241,"Hamlet Shopping Plaza","s"},{-3983,-3062,"Paradise Motel","h"},{-3584,-2790,"Marshland Animal Park","e"},
 {-2151,-5219,"Arrow Gas Station","g"},{-1993,-5345,"24/7 Supermarket","s"},{-2272,-5257,"The Rusty Anchor","b"},{-2582,-5782,"Key Lento Marina Club","p"},{-2379,-5862,"Billie's Key Lento Gift Shop","s"},
 {-2936,-6420,"Wonder Whale","p"},{-6378,-6400,"Xero Gas Station","g"},{-6323,-6544,"Tiki Bar","b"},{-6353,-6475,"Linda's Coffee Shop","c"},{-4836,-3389,"Randy's Big Gas Mart","g"},
 {-4717,-3380,"The Flying Fish Cafe","c"},{-4999,-3295,"Beachie's Bar","b"},{-4951,-3342,"Arts & Antiques","r"},{-5033,-3321,"Watson Bay Motel","h"},{-3634,746,"Xero Gas Station","g"},
 {-4062,683,"Kowaachobee Hotel & Casino","h"},{-6234,-763,"Xero Gas Station","g"},{-6320,276,"Fontana Motorsports","g"},{-6847,220,"Charlie's Kitchen","c"},{-6870,40,"Wild Goat Tavern","b"},
 {-6871,50,"Mary's Books","r"},{-6912,224,"Beacon Circle Park","e"},{-6919,142,"Sacred Cow Ice Cream","c"},{-6992,290,"Capri Lodge","h"},{-6405,484,"Leonida Brewing Company","b"},
 {-6187,4527,"Hank's Waffles","c"},{-6114,4346,"Easy Inn Motel","h"},{-6477,3139,"Red Raccoon Diner","c"},{-6866,3958,"La Cascara Motel","h"},{-6562,3977,"Gellhorn Drive-In Theatre","r"},
 {-6280,4256,"Qwick-Fix Autocare","g"},{-6733,2325,"Gellhorn International Raceway","g"},{-5251,3522,"Taco Bomb","c"},{-3760,2952,"Tucker's Farmshop","s"},{-3998,2124,"Emerald Springs Country Store","s"},
 {-2698,4179,"Xero Gas Station","g"},{-2782,4526,"Big Day Motel","h"},{-2735,4694,"Allied Crystal Stadium","e"},{-3156,4368,"Ambrosia Rodeo","e"},{-5756,6618,"Huck's Pump & Go","g"},
 {-5604,6865,"Williams Guest House","h"},{-3144,6980,"Redshaw's Gas Station","g"},{-4257,7352,"Grayson Motel","h"},{-1103,6481,"Jacob's Tavern Bar","b"},{-1124,6475,"Trotman's Super Market","s"},
}
-- where each one hangs around
R.LIKES={"gc","gb","pc","gr","gc","ch","cr","hb",[9]="ch",[10]="gs",[11]="ec",[12]="bc",[13]="rh",[14]="bh",[15]="bc",[16]="sc",[17]="gc",[18]="ec",
 [19]="rb",[20]="be",[21]="rc",[22]="hr",[23]="cp",[24]="pb",[25]="pg",[26]="gr"}

local function call(...)
 local ok,a,b,c=pcall(v.native.call,...)
 if ok then return a,b,c end
 return nil
end
local function gap(ax,ay,bx,by) return math.sqrt((ax-bx)^2+(ay-by)^2) end

-- Far enough for a drive, near enough to be one: 250 m to 1.6 km from you, where
-- the person likes to be, rather on the way. Nothing in that range: the nearest.
function R.pick(id,x,y,place)
 local likes,best,score=R.LIKES[id] or "",nil,math.huge
 local near,far=nil,math.huge
 for _,s in ipairs(R.SPOTS) do
  local d,on=gap(x,y,s[1],s[2]),gap(place.x,place.y,s[1],s[2])
  if d>150 and on>120 and s~=R.last then
   if d<far then near,far=s,d end
   if d>=250 and d<=1600 then
    local n=d*0.5+on*0.3+math.random(0,350)+(if string.find(likes,s[4],1,true) then 0 else 600)
    if n<score then best,score=s,n end
   end
  end
 end
 best=best or near
 R.last=best
 return {x=best[1],y=best[2],name=best[3]}
end

-- the way on the game's map; cleared again only when it is still ours
local function way(x,y)
 R.way={x,y}
 Bk.guarded("waypoint",function() v.native.call("HUD::_SET_NEW_WAYPOINT_AT_COORD","f32,f32,f32,i32->",x,y,0.0,0) end)
end
local function unway()
 local w=R.way
 R.way=nil
 if not w or call("MAP::IS_WAYPOINT_ACTIVE","->b")~=true then return end
 local x,y=call("MAP::_GET_WAYPOINT_COORDS","->v3")
 if type(x)=="number" and type(y)=="number" and gap(x,y,w[1],w[2])<8 then call("MAP::SET_WAYPOINT_OFF","->") end
end
local function pin(x,y,z,words)
 if R.id then Bk.unpin(R.id) end
 R.id=Bk.pin({x=x,y=y,z=z},words)
 R.at={x,y}
end
function R.clear()
 if R.id then Bk.unpin(R.id) end
 R.id,R.at,R.d,R.text=nil,nil,nil,nil
 unway()
end
-- the goal, as in the game's missions: a subtitle, after whatever is being said
local function goal(text,wait)
 R.text={text,(Bk.T.now or 0)+(wait or 0),(Bk.T.now or 0)+30}
end
local function speak()
 local t=R.text
 if not t or (Bk.T.now or 0)<t[2] then return end
 if (Bk.T.now or 0)>t[3] then R.text=nil return end
 if (Bk.T.now or 0)<(Bk.T.busy or 0)+0.5 or Bk.T.talking then return end
 R.text=nil
 local ok,r=pcall(v.subtitle.show,t[1],5500)
 if not ok or r==false then Bk.trip.toast("Swipe",t[1]) end
end

function R.begin(d)
 local p=d.profile
 local _,x,y,z=Bk.trip.pos()
 if not x then x,y,z=d.place.x,d.place.y,0 end
 d.spot=R.pick(p.id,x,y,d.place)
 d.since=(Bk.T.now or 0)
 R.d=d
 pin(d.spot.x,d.spot.y,z,Lx[1555]..p.name)
 way(d.spot.x,d.spot.y)
 v.log(string.format("swipe: date: pick up %d at %s, %.0f m away, then %s",p.id,d.spot.name,gap(x,y,d.spot.x,d.spot.y),d.place.name))
 Bk.she_says(p,Bk.H.pickup(Who.cur,p.id,d.spot.name))
 goal(string.format(Lx[1556],p.name,d.spot.name),2)
end
-- the second half: to the place, together
function R.go(d)
 local _,_,_,z=Bk.trip.pos()
 R.d=d
 d.goal=true
 pin(d.place.x,d.place.y,z or 0,Lx[1557]..d.place.name)
 way(d.place.x,d.place.y)
 goal(string.format(Lx[1558],d.profile.name,d.place.name),5)
end
function R.show()
 local d=R.d
 if not d then return end
 local a=if d.goal then d.place else d.spot
 way(a.x,a.y)
 Bk.trip.toast("Swipe",Lx[1559]..a.name)
end

-- A spot on the pavement next to the place (its own position may be inside a
-- building): the nearest bit of street, then a few steps back towards the place.
local RINGS={4,8,12,16,20,26,32,40,50,60}
local function navmesh(x,y,z,far)
 local a,b,c=call("PATH::_FIND_CLOSEST_NAVMESH_POINT","v3,f32,i32->v3",x,y,z,9.0,0)
 if type(a)=="number" and type(b)=="number" and type(c)=="number" and (a~=0 or b~=0) and gap(a,b,x,y)<far and math.abs(c-z)<4 then return a,b,c end
 return nil
end
local function ground(x,y,z,up)
 local h=call("PATH::GET_APPROX_HEIGHT_FOR_POINT","f32,f32->f32",x,y)
 if type(h)=="number" and math.abs(h-z)<up then return h end
 return nil
end
local function street(x,y,h) return call("PATH::IS_POINT_ON_ROAD","v3->b",x,y,h)==true end
local function stand(d,z)
 local s=d.spot
 d.tries=(d.tries or 0)+1
 for _,r in ipairs(RINGS) do
  for j=0,11 do
   local a=(j*30+d.tries*7)*math.pi/180
   local x,y=s.x+math.cos(a)*r,s.y+math.sin(a)*r
   local h=ground(x,y,z,12)
   if h and street(x,y,h) then
    for k=1,7 do
     local u,w=x-math.cos(a)*k,y-math.sin(a)*k
     local g=ground(u,w,h,1.5)
     if g and not street(u,w,g) then
      local p,q,t=navmesh(u,w,g,3)
      if p and not street(p,q,t) then return {x=p,y=q,z=t,name=s.name} end
     end
    end
   end
  end
 end
 return nil
end

local function waiting(d)
 local p=d.profile
 local me,x,y,z=Bk.trip.pos()
 if not x then return end
 local ped=Bk.trip.ped(p)
 if not ped then
  local far=gap(x,y,d.spot.x,d.spot.y)
  d.distance=math.floor(far+0.5)
  if d.spawned then
   -- asked for and not here yet: again after a while
   if (Bk.T.now or 0)-d.spawned>15 then d.spawned=nil end
   return
  end
  if not d.late and (Bk.T.now or 0)-d.since>300 and far>400 then
   d.late=true
   Bk.she_says(p,Bk.H.late(Who.cur,p.id))
  end
  if far>140 then return end
  local at=stand(d,z)
  if not at and far>45 and d.tries<40 then return end
  d.spawned=(Bk.T.now or 0)
  v.log(string.format("swipe: date: %d waits %s (try %d, you %.0f m away)",p.id,if at then "by the street" else "at the place itself",d.tries,far))
  if not at then
   local a,b,c=navmesh(d.spot.x,d.spot.y,z,9)
   if a then at={x=a,y=b,z=c,name=d.spot.name} end
  end
  Bk.trip.spawn(p,at or d.spot)
  goal(string.format(Lx[1560],p.name))
  return
 end
 local u,w,h=Bk.coords(ped)
 if not u then return end
 local far,up=gap(x,y,u,w),math.abs(z-h)
 d.distance=math.floor(far+0.5)
 if R.id and gap(R.at[1],R.at[2],u,w)>1.5 then
  R.at={u,w}
  Bk.guarded("blipmove",function() v.native.call("MAP::SET_BLIP_COORDS","i32,v3->b",R.id,u,w,h) end)
 end
 if far<16 and not d.called then
  d.called=(Bk.T.now or 0)
  Bk.trip.call(p,ped)
 end
 local long=d.called and (Bk.T.now or 0)-d.called or 0
 -- on a roof or below you: beside you instead
 if d.called and up>4 and long>8 and not d.moved then d.moved=true Bk.cab_out(ped) Bk.trip.call(p,ped) return end
 if (far<5 and up<4) or (long>25 and far<25) then
  v.log(string.format("swipe: date: %d picked up after %.0f s",p.id,(Bk.T.now or 0)-d.since))
  d.waiting,d.distance=nil,nil
  d.arrived=true
  R.go(d)
  Bk.trip.join(p)
 end
end

-- true while the person still waits for you (nothing else of the date runs then)
function R.tick(d)
 if R.d and R.d~=d then R.clear() end
 if not d or R.d~=d then return false end
 speak()
 if (Bk.T.now or 0)<(R.next or 0) then return d.waiting==true end
 R.next=(Bk.T.now or 0)+0.5
 if d.waiting then
  local ok,e=pcall(waiting,d)
  if not ok and e~=R.err then R.err=e v.log("swipe: date: "..tostring(e)) end
  return Bk.trip.current()==d and d.waiting==true
 end
 if d.goal then
  local _,x,y=Bk.trip.pos()
  if x and gap(x,y,d.place.x,d.place.y)<40 then
   d.goal=nil
   R.clear()
   d.arrived=true
   if not d.together then Bk.trip.toast(d.profile.name,Lx[1561]..d.place.name) end
  elseif d.home then R.clear() end
 end
 return false
end
-- 2.28: the hug, the kiss and the dance seen from the side. The camera goes to
-- the side of the pair nearest the game's own camera, and only where that one
-- has room (there is no wall check in VISE). Never at home. Off: Perfil.
local cam,cam_t,cam_a,cam_dead=nil,0,nil,false
local function cc(name,sig,...) return pcall(v.native.call,"CAMERA::"..name,sig,...) end
function R.cam_off()
 if not cam then return end
 local c=cam
 cam=nil
 cc("RENDER_SCRIPT_CAMS","b,b,i32,b,b,i32->",false,false,0,true,false,0)
 cc("SET_CAM_ACTIVE","i32,b->",c,false)
 cc("DESTROY_CAM","i32,b->",c,false)
end
function R.cam_on() return v.storage.get("swipe_cam")~="off" end
function R.cam_flip() v.storage.set("swipe_cam",if R.cam_on() then "off" else "on") R.cam_off() end
-- four good angles around the pair (from the side, a little over a shoulder).
-- The first one is the nearest to the game's camera; then, as they turn, the
-- nearest to where the scene camera already is, so it never swings round them.
function R.cam_angle(mx,my,hx,hy,near)
 if (hx-mx)^2+(hy-my)^2<0.0025 then return near end
 local axis=math.atan2(hy-my,hx-mx)
 local best,gapto
 for _,o in ipairs({1.12,2.02,-1.12,-2.02}) do
  local d=(axis+o-near+math.pi)%(2*math.pi)-math.pi
  if not gapto or math.abs(d)<math.abs(gapto) then best,gapto=near+d,d end
 end
 return best
end
function R.cam_tick(dt)
 local a=Bk.aff
 local on=a and not a.home2 and not Bk.h2 and (a.phase=="native_play" or a.phase=="contact") and not (Bk.date_home and Bk.date_home())
 if not on then
  R.cam_off()
  cam_a=nil
  return
 end
 if cam_dead or not R.cam_on() then return end
 if cam_a==a and not cam then return end
 if not cam then
  cam_a,cam_t=a,0
 end
 cam_t+=dt
 local dance=a.orig_kind=="dance"
 if cam_t>(if dance then 9 else 7) then R.cam_off() return end
 local mx,my,mz=Bk.head_pos(a.me)
 local hx,hy,hz=Bk.head_pos(a.ped)
 local okg,gx,gy,gz=cc("GET_GAMEPLAY_CAM_COORD","->v3")
 if not mx or not hx or not okg or type(gx)~="number" then R.cam_off() return end
 local far=if dance then 3.0 else 1.9
 if not cam then
  local gd=math.sqrt((gx-(mx+hx)/2)^2+(gy-(my+hy)/2)^2)
  if gd<far*0.85 or gd>12 then return end
  R.ang=R.cam_angle(mx,my,hx,hy,math.atan2(gy-(my+hy)/2,gx-(mx+hx)/2))
  R.mid={(mx+hx)/2,(my+hy)/2,(mz+hz)/2}
 else
  local d=R.cam_angle(mx,my,hx,hy,R.ang)-R.ang
  R.ang+=math.clamp(d,-0.22*dt,0.22*dt)
  local k=math.min(1,dt*4)
  for i,q in ipairs({(mx+hx)/2,(my+hy)/2,(mz+hz)/2}) do R.mid[i]+=(q-R.mid[i])*k end
 end
 local dx,dy=math.cos(R.ang),math.sin(R.ang)
 local x,y,yaw=R.mid[1]+dx*far,R.mid[2]+dy*far,math.atan2(dx,-dy)
 local z=R.mid[3]-(if dance then 0.35 else 0.06)
 local rise=0.10
 local pitch,fov=-math.atan2(rise,far),if dance then 45.0 else 34.0
 if not cam then
  local ok,c=cc("CREATE_CAMERA_WITH_PARAMS","u32,v3,v3,f32,b,i32->i32",Bk.j32("DEFAULT_SCRIPTED_CAMERA"),x,y,z+rise,pitch,0.0,yaw,fov,true,2)
  if not ok or type(c)~="number" or c==0 then
   cam_dead=true
   v.log("swipe: scene camera did not open ("..tostring(c)..")")
   return
  end
  cam=c
  cc("SET_CAM_ACTIVE","i32,b->",cam,true)
  cc("RENDER_SCRIPT_CAMS","b,b,i32,b,b,i32->",true,false,0,true,false,0)
  v.log("swipe: scene camera on ("..tostring(a.orig_kind)..")")
  return
 end
 cc("SET_CAM_COORD","i32,v3,b->",cam,x,y,z+rise,false)
 cc("SET_CAM_ROT","i32,v3,i32,b->",cam,pitch,0.0,yaw,2,false)
end
function R.cam_run(dt)
 local ok,err=pcall(R.cam_tick,dt)
 if not ok then
  cam_dead=true
  R.cam_off()
  v.log("swipe: scene camera off: "..tostring(err))
 end
end
return R
end
