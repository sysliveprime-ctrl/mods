--!nonstrict
return function(Lx)
local W={}
W.homes={
 {name=Lx[1386],x=-474.4,y=1238.11,z=8.04,h=5.462},
 {name="Key Lento",owner="Jason",x=-2352.81,y=-5534.16,z=7,h=4.284},
 {name=Lx[1387],owner="Lucia",x=-5365.52,y=3481.05,z=66.74,h=3.373},
 {name="Hotel Y",owner="Jason",x=1999.16,y=1594.09,z=25.81,h=5.329}
}
-- A home is a spot "x,y,z,h". Known homes above; the ones the player marked are kept per character
-- (swipe_home_list) and win over a known one next to them. swipe_home_xyz is the home in use.
function W.spot(raw)
 if type(raw)~="string" then return nil end
 local x,y,z,h=string.match(raw,"^([%d.-]+),([%d.-]+),([%d.-]+),?([%d.-]*)$")
 x,y,z,h=tonumber(x),tonumber(y),tonumber(z),tonumber(h)
 if not x or not y or not z then return nil end
 return {x=x,y=y,z=z,h=h,raw=raw}
end
-- Same reach as the check that offers the scene at home.
function W.close(a,x,y,z)
 return math.abs(z-a.z)<4 and (x-a.x)^2+(y-a.y)^2<225
end
local function pick(list,x,y,z)
 local best,bd
 for _,a in ipairs(list) do
  local d=(x-a.x)^2+(y-a.y)^2
  if W.close(a,x,y,z) and (not bd or d<bd) then best,bd=a,d end
 end
 return best
end
function W.name(a)
 local k=a and pick(W.homes,a.x,a.y,a.z)
 return k and k.name
end
local function marked(S,key)
 local out={}
 for raw in string.gmatch(tostring(S.get(key("swipe_home_list")) or ""),"[^;]+") do
  local a=W.spot(raw)
  if a then table.insert(out,a) end
 end
 return out
end
-- Keep the newest 12, one per place.
function W.keep(S,key,raw)
 local a=W.spot(raw)
 if not a then return end
 local out={}
 for _,b in ipairs(marked(S,key)) do
  if not W.close(b,a.x,a.y,a.z) then table.insert(out,b.raw) end
 end
 table.insert(out,raw)
 while #out>12 do table.remove(out,1) end
 S.set(key("swipe_home_list"),table.concat(out,";"))
end
-- The home this spot belongs to, or nil.
function W.here(S,key,x,y,z)
 local cur=W.spot(S.get(key("swipe_home_xyz")))
 if cur and W.close(cur,x,y,z) then return cur end
 local a=pick(marked(S,key),x,y,z)
 if a then return a end
 a=pick(W.homes,x,y,z)
 return a and W.spot(string.format("%.2f,%.2f,%.2f,%.3f",a.x,a.y,a.z,a.h))
end
-- Make it the home in use. An old mark from before the list is kept. False when nothing changes.
function W.enter(S,key,a)
 local old=S.get(key("swipe_home_xyz"))
 if old==a.raw then return false end
 local o=W.spot(old)
 if o and not pick(marked(S,key),o.x,o.y,o.z) then W.keep(S,key,old) end
 S.set(key("swipe_home_xyz"),a.raw)
 return true
end
function W.mandy(w,id)
 return w=="Jason" and id==9
end
W.stages={
 {ask=Lx[1388],replies={
  {Lx[1389],2,Lx[1390]},
  {Lx[1391],1,Lx[1392]},
  {Lx[1393],-1,Lx[1394]}}},
 {ask=Lx[1395],replies={
  {Lx[1396],2,Lx[1397]},
  {Lx[1398],1,Lx[1399]},
  {Lx[1400],0,Lx[1401]}}},
 {ask=Lx[1402],replies={
  {Lx[1403],2,Lx[1404]},
  {Lx[1405],1,Lx[1406]},
  {Lx[1407],-1,Lx[1408]}}},
 {ask=Lx[1409],replies={
  {Lx[1410],2,Lx[1411]},
  {Lx[1412],1,Lx[1413]},
  {Lx[1414],0,Lx[1415]}}},
 {ask=Lx[1416],replies={
  {Lx[1417],2,Lx[1418]},
  {Lx[1419],1,Lx[1420]},
  {Lx[1421],0,Lx[1422]}}},
 {ask=Lx[1423],replies={
  {Lx[1424],2,Lx[1425]},
  {Lx[1426],1,Lx[1427]},
  {Lx[1428],-1,Lx[1429]}}},
 {ask=Lx[1430],replies={
  {Lx[1431],2,Lx[1432]},
  {Lx[1433],1,Lx[1434]},
  {Lx[1435],0,Lx[1436]}}},
 {ask=Lx[1437],replies={
  {Lx[1438],2,Lx[1439]},
  {Lx[1440],1,Lx[1441]},
  {Lx[1442],-1,Lx[1443]}}},
 {ask=Lx[1444],replies={
  {Lx[1445],2,Lx[1446]},
  {Lx[1447],1,Lx[1448]},
  {Lx[1449],0,Lx[1450]}}}
}
-- Separate token names let old generic follow-ups finish with their original replies.
W.chains={
 mflerte={
  {Lx[1451],Lx[1452], Lx[1453],Lx[1454],Lx[1455],Lx[1456]},
  {Lx[1457],Lx[1458],Lx[1459],Lx[1460],Lx[1461],Lx[1462]}},
 mpiada={
  {Lx[1463],Lx[1464],Lx[1465],Lx[1466],Lx[1467],Lx[1468]},
  {Lx[1469],Lx[1470],Lx[1471],Lx[1472],Lx[1473],Lx[1474]}},
 mcarro={
  {Lx[1475],Lx[1476],Lx[1477],Lx[1478],Lx[1479],Lx[1480]},
  {Lx[1481],Lx[1482],Lx[1483],Lx[1484],Lx[1485],Lx[1486]}},
 mcalma={
  {Lx[1487],Lx[1488],Lx[1489],Lx[1490],Lx[1491],Lx[1492]},
  {Lx[1493],Lx[1494],Lx[1495],Lx[1496],Lx[1497],Lx[1498]}},
 mfesta={
  {Lx[1499],Lx[1500],Lx[1501],Lx[1502],Lx[1503],Lx[1504]},
  {Lx[1505],Lx[1506],Lx[1507],Lx[1508],Lx[1509],Lx[1510]}}
}
W.lines={
 [Lx[777]]=Lx[1511],
 [Lx[741]]=Lx[1512],
 [Lx[742]]=Lx[1513],
 [Lx[783]]=Lx[1514],
 [Lx[1323]]=Lx[1515],
 [Lx[743]]=Lx[1516],
 [Lx[756]]=Lx[1517],
 [Lx[758]]=Lx[1518],
 [Lx[732]]=Lx[1519],
 [Lx[725]]=Lx[1520],
 [Lx[755]]=Lx[1521]
}
-- her own words for the app's fixed messages
function W.say(w,id,s)
 return if W.mandy(w,id) then W.lines[s] or s else s
end
return W
end
