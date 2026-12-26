--!nonstrict
-- VISE 0.7.1. One snapshot per story save. Keep preferences and crash guards local.
return function(v)
 local ui,store=v.gameui,v.storage
 if not ui or type(ui.save_get)~="function" then
  return {get=store.get,set=store.set,poll=function() return true end,flush=function() end}
 end
 local S={data={}}
 local fields={liked=true,passed=true,matches=true,stage=true,asked=true,aff=true,hist=true,
  unread=true,trust=true,turn=true,mail=true,thread=true,cursor=true,chatv=true,outings=true,home=true,memo=true,again=true,look=true,looks=true}
 local function owned(k)
  return fields[string.match(k,"^swipe_L_(%l+)") or string.match(k,"^swipe_(%l+)")]==true
 end
 function S.get(k)
  if owned(k) then return S.data[k] end
  return store.get(k)
 end
 function S.set(k,x)
  if not owned(k) then return store.set(k,x) end
  if S.data[k]~=x then S.data[k]=x S.dirty=true end
 end
 local function encode(data)
  local keys,out={},{}
  for k in pairs(data) do table.insert(keys,k) end
  table.sort(keys)
  for _,k in ipairs(keys) do
   local x=data[k]
   local s=tostring(x)
   table.insert(out,string.sub(k,7)..":"..string.sub(type(x),1,1)..#s..":"..s)
  end
  return table.concat(out)
 end
 local function decode(s)
  local data,i={},1
  while i<=#s do
   local a,b,key,t,n=string.find(s,"([%w_]+):([nsb])(%d+):",i)
   assert(a==i and b+tonumber(n)<=#s,"invalid Swipe record")
   local k="swipe_"..key
   assert(owned(k),"invalid field")
   local x=string.sub(s,b+1,b+tonumber(n))
   data[k]=if t=="n" then assert(tonumber(x)) elseif t=="b" then x=="true" else x
   i=b+tonumber(n)+1
  end
  return data
 end
 -- Publish the index last. Alternate banks so an interrupted write leaves the old snapshot readable.
 function S.flush()
  if not S.dirty or not S.gen then return end
  if S.delay and S.delay>0 then S.delay-=1 return end
  S.delay=90
  local raw=encode(S.data)
  local bank=if S.bank=="a" then "b" else "a"
  local pages=math.ceil(#raw/4000)
  for i=1,pages do
   local ok,err=ui.save_set("swipe_"..bank..i,S.gen,string.sub(raw,(i-1)*4000+1,i*4000))
   assert(ok,err or "page rejected")
  end
  local ok,err=ui.save_set("swipe",S.gen,"v1:"..bank..":"..#raw)
  assert(ok,err or "index rejected")
  S.delay=0 S.bank=bank S.dirty=false
  if S.import then
   store.set("swipe_migrated_216",true)
   S.import=false
   v.log("swipe: legacy matches imported; save the game now ("..#raw.." bytes, "..pages.." pages)")
  end
 end
 function S.poll()
  local gen,index,status=ui.save_get("swipe")
  if type(gen)~="number" or gen<=0 or status=="not_read" then return false end
  if gen==S.gen then return true end
  local data,bank,import={},nil,false
  if type(index)=="string" and index~="" then
   local length
   bank,length=string.match(index,"^v1:([ab]):(%d+)$")
   assert(bank and tonumber(length)<=1048576,"unknown Swipe save")
   local pages={}
   for i=1,math.ceil(tonumber(length)/4000) do
    local g,s=ui.save_get("swipe_"..bank..i)
    if g~=gen or type(s)~="string" then return false end
    pages[i]=s
   end
   local raw=table.concat(pages)
   assert(#raw==tonumber(length),"incomplete Swipe save")
   data=decode(raw)
  elseif not store.get("swipe_migrated_216") then
   for _,k in ipairs(store.keys()) do
    if owned(k) then data[k]=store.get(k) end
   end
   import=true
  end
  S.delay=0
  S.data,S.gen,S.bank,S.import,S.dirty=data,gen,bank,import,import
  v.log("swipe: save generation "..gen.." "..(index or "empty"))
  return true,true
 end
 return S
end
