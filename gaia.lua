-- GAIA ESSENCE MANAGEMENT | CC:Tweaked
-- gaia hub | gaia stock | gaia trend | gaia reserve [target] | gaia top
-- gaia install <role> [target] : autostart without overwriting existing startup
local args={...}
local role=args[1] or "help"
local install=role=="install"
if install then role=args[2] or "help" end
local goal=math.max(1,math.floor(tonumber(args[install and 3 or 2]) or 5000))
local PROTO="gaia.essence.v1"
local INTERVAL,STALE=5,18
local PAGE={"stock","trend","reserve","top"}
local TITLE={stock="ESSENCE MATRIX",trend="STOCK DYNAMICS",reserve="RESERVE CONTROL",top="TOP ESSENCES"}
local SUB={stock="LIVE INVENTORY",trend="NET FLOW / 5 MIN",reserve="LOW STOCK WATCH",top="LARGEST RESERVES"}
local function validRole(r)return TITLE[r]~=nil or r=="hub" end
local function clock()return os.epoch("utc")/1000 end
local floor,abs,min,max=math.floor,math.abs,math.min,math.max
local function fmt(n,short)
 n=tonumber(n) or 0
 local sign=n<0 and "-" or "";n=abs(n)
 if short and n>=1e9 then return sign..string.format("%.1fB",n/1e9)
 elseif short and n>=1e6 then return sign..string.format("%.1fM",n/1e6)
 elseif short and n>=1e4 then return sign..string.format("%.1fK",n/1e3)
 end
 local s=tostring(floor(n+0.5))
 s=s:reverse():gsub("(%d%d%d)","%1."):reverse():gsub("^%.","")
 return sign..s
end
local function signed(n,short)return (n>=0 and "+" or "")..fmt(n,short) end
local function pretty(id)
 return (id:match(":(.+)$") or id):gsub("_essence$",""):gsub("_"," "):gsub("(%a)([%w']*)",function(a,b)return a:upper()..b end)
end
local function aggregate(list)
 local counts,tot={},0
 for _,v in pairs(list) do
  if type(v)=="table" and type(v.name)=="string" and v.name:match("_essence$") and tonumber(v.count) and v.count>0 then
   counts[v.name]=(counts[v.name] or 0)+v.count;tot=tot+v.count
  end
 end
 return counts,tot
end
local function packet(history,seen,counts,total,now)
 for id in pairs(counts) do seen[id]=true end
 history[#history+1]={t=now,c=counts,total=total}
 -- Keep only the last 5 minutes + one sample for the window.
 while #history>1 and history[2].t<now-300 do table.remove(history,1) end
 while #history>100 do table.remove(history,1) end
 local prev
 for i=#history-1,1,-1 do if history[i].t<=now-60 then prev=history[i];break end end
 local duration=prev and now-prev.t
 local rows,types={},0
 for id in pairs(seen) do
  local n=counts[id] or 0
  local item={id=id,name=pretty(id),n=n}
  if duration and duration>0 then item.rate=(n-(prev.c[id] or 0))*60/duration end
  rows[#rows+1]=item
  if n>0 then types=types+1 end
 end
 table.sort(rows,function(a,b)return a.name==b.name and a.id<b.id or a.name<b.name end)
 local graph={}
 for _,v in ipairs(history) do graph[#graph+1]={t=v.t,n=v.total} end
 return {kind="gaia_essence",ok=true,sent=now,total=total,active=types,seen=#rows,items=rows,graph=graph,window=duration or 0,net=duration and (total-prev.total)*60/duration or nil}
end
-- Visual palette; CC monitor custom 16 colors. Hex chars are blit color codes.
local pal={
 ["0"]=0xe8fff2,["1"]=0xff994c,["2"]=0x7ad4c4,["3"]=0x42dbc9,
 ["4"]=0xfdd36f,["5"]=0x7cf5a5,["6"]=0x154e52,["7"]=0x15393f,
 ["8"]=0x729f98,["9"]=0x00c5b6,a=0x9fe676,b=0x102b32,
 c=0xfc795e,d=0x09656a,e=0xf26b7a,f=0x061d25}
local function setupPalette(m)for k,v in pairs(pal) do m.setPaletteColor(2^tonumber(k,16),v) end end
local function draw(m,screen,data,age,frame,target,override)
 local w,h=m.getSize(); local r={}
 for y=1,h do r[y]={(" "):rep(w),("0"):rep(w),("f"):rep(w)} end
 local function put(x,y,s,c,b)
  x=floor(x);y=floor(y);s=tostring(s)
  if y<1 or y>h or x>w then return end
  if x<1 then s=s:sub(2-x);x=1 end
  s=s:sub(1,w-x+1);if #s==0 then return end
  local line=r[y];local n=#s
  line[1]=line[1]:sub(1,x-1)..s..line[1]:sub(x+n)
  line[2]=line[2]:sub(1,x-1)..(c or "0"):rep(n)..line[2]:sub(x+n)
  if b then line[3]=line[3]:sub(1,x-1)..b:rep(n)..line[3]:sub(x+n) end
 end
 local function rect(x,y,width,height,b)
  if width<1 or height<1 then return end
  for i=y,y+height-1 do put(x,i,(" "):rep(width),"0",b) end
 end
 local function labelRight(x,y,width,s,c,b)
  s=tostring(s):sub(1,width);put(x+width-#s,y,s,c,b)
 end
 local function line(y,color)
  put(1,y,("-"):rep(w),color or "6")
 end
 local function center(y,s,c,b) s=s:sub(1,w);put(floor((w-#s)/2)+1,y,s,c,b) end
 local function bar(x,y,width,p,c,b)
  local n=max(0,min(width,floor((p or 0)*width+.5)))
  rect(x,y,width,1,b or "7");if n>0 then rect(x,y,n,1,c or "9") end
 end
 local function nav()
  for i,v in ipairs(PAGE) do
   local x=floor((i-1)*w/4)+1;local en=floor(i*w/4);rect(x,h,en-x+1,1,screen==v and "d" or "b")
   local navLabel=({stock="STOCK",trend="FLOW",reserve="LOW",top="TOP"})[v]
   local txt=navLabel:sub(1,max(0,en-x));put(x+max(0,floor((en-x+1-#txt)/2)),h,txt,screen==v and "0" or "8")
  end
 end
 rect(1,1,w,1,"d");put(2,1,"GAIA  /  "..(TITLE[screen] or "SYSTEM"),"0","d")
 local live=data and age<=STALE and data.ok==true
 local tag=live and ("LIVE "..({"+","x","+","*"})[frame%4+1]) or "OFFLINE"
 if w>=35 then labelRight(1,1,w-1,tag,live and "5" or "4","d") end
 if h<8 or w<20 then
  center(2,"Monitor vergroessern","4");nav()
 else
  put(2,2,SUB[screen] or "", "3"); if w>=42 then labelRight(1,2,w-1,"LINKED DRAWERS","8") end
  line(3)
  if not live then
   center(floor(h/2)-1,data and "VERBINDUNG UNTERBROCHEN" or "WARTE AUF GAIA HUB","4")
   center(floor(h/2)+1,data and "Letzter Wert nicht aktuell" or "Hub und Wireless Modem pruefen","8")
   if data and type(data.total)=="number" then center(floor(h/2)+3,"LETZTER BESTAND: "..fmt(data.total,true),"8") end
  else
   local items=data.items or {}
   local total=data.total or 0
   local contentLast=h-2
   local function summary()
    local half=floor(w/2)
    rect(2,4,half-2,3,"b");rect(half+1,4,w-half-1,3,"b")
    put(3,4,"GESAMTBESTAND","8","b");put(3,5,fmt(total,true),"5","b")
    put(half+2,4,"ESSENZTYPEN","8","b");put(half+2,5,tostring(data.active or 0).." / "..tostring(data.seen or 0),"3","b")
   end
   if screen=="stock" then
    summary()
    local cols=w>=48 and 2 or 1
    local cw=floor((w-3)/cols)
    local height=max(1,contentLast-8)
    local per=height*cols
    local nPages=max(1,math.ceil(#items/per));local page=override and ((override-1)%nPages+1) or floor(frame/8)%nPages+1
    put(2,7,"TYP / ANZAHL","8");labelRight(1,7,w-1,"SEITE "..page.."/"..nPages,"8")
    for pos=1,per do
     local item=items[(page-1)*per+pos];if item then
      local col=floor((pos-1)/height);local row=(pos-1)%height
      local x=2+col*(cw+1);local y=8+row;local bg=row%2==0 and "b" or "f"
      local amount=fmt(item.n,true);local nameWidth=max(1,cw-#amount-2)
      rect(x,y,cw,1,bg);put(x+1,y,item.name:sub(1,nameWidth),item.n>0 and "0" or "8",bg)
      labelRight(x,y,cw-1,amount,item.n>=target and "5" or item.n>0 and "4" or "e",bg)
     end
    end
    if #items==0 then center(10,"NO ESSENCES DETECTED","8") end
   elseif screen=="trend" then
    summary()
    local status=data.net and signed(data.net,true).."/min" or "SAMMLE 60s..."
    put(2,7,"NETTO: "..status,data.net and (data.net>=0 and "5" or "e") or "4")
    local graph=data.graph or {}
    local gh=max(2,min(6,floor((h-11)/2)))
    local gy=9;local gx=3;local gw=max(1,w-5)
    rect(gx,gy,gw,gh,"b")
    local lo,hi
    for _,v in ipairs(graph) do lo=lo and min(lo,v.n) or v.n;hi=hi and max(hi,v.n) or v.n end
    if lo and hi then
     for i=1,gw do
      local idx=max(1,min(#graph,math.ceil(i*#graph/gw)))
      local p=(hi==lo) and .5 or (graph[idx].n-lo)/(hi-lo)
      local cells=max(1,min(gh,floor(p*(gh-1)+1.5)))
      rect(gx+i-1,gy+gh-cells,1,cells,i==gw and "5" or "6")
      put(gx+i-1,gy+gh-cells," ","0",i==gw and "5" or "9")
     end
     put(2,gy+gh,fmt(lo,true),"8");labelRight(1,gy+gh,w-1,fmt(hi,true),"8")
    end
    local arr={};for _,a in ipairs(items) do if type(a.rate)=="number" then arr[#arr+1]=a end end
    table.sort(arr,function(a,b)return abs(a.rate)>abs(b.rate) end)
    put(2,gy+gh+1,"STAERKSTE NETTO-AENDERUNG","3")
    for i=1,min(#arr,max(0,contentLast-(gy+gh+1))) do
     local a=arr[i];local y=gy+gh+1+i;local s=signed(a.rate,true).."/min"
     put(2,y,a.name:sub(1,max(1,w-#s-4)),"0");labelRight(1,y,w-1,s,a.rate>=0 and "5" or "e")
    end
   elseif screen=="reserve" then
    local low,zero={},0
    for _,a in ipairs(items) do if a.n<target then low[#low+1]=a end;if a.n==0 then zero=zero+1 end end
    table.sort(low,function(a,b)return a.n==b.n and a.name<b.name or a.n<b.n end)
    rect(2,4,w-2,3,"b")
    put(3,4,"UNTER ZIEL: "..#low.." / "..#items,#low>0 and "4" or "5","b")
    put(3,5,"LEER: "..zero.."    ZIEL: "..fmt(target,true),"0","b")
    local capacity=max(1,contentLast-7);local nPages=max(1,math.ceil(#low/capacity));local page=override and ((override-1)%nPages+1) or floor(frame/8)%nPages+1
    put(2,7,"BEKANNTE SORTEN","8");labelRight(1,7,w-1,page.."/"..nPages,"8")
    if #low==0 then center(10,#items==0 and "NO DATA" or "ALLE UEBER SOLL","5") end
    local bw=max(3,floor(w*.25))
    for j=1,capacity do
     local a=low[(page-1)*capacity+j]
     if a then local y=7+j;local v=fmt(a.n,true);local c=a.n==0 and "e" or a.n<target/4 and "c" or "4"
      put(2,y,a.name:sub(1,max(1,w-bw-#v-5)),"0")
      labelRight(1,y,w-bw-3,v,c);bar(w-bw,y,bw,a.n/target,c,"7")
     end
    end
   elseif screen=="top" then
    local arr={};for _,a in ipairs(items) do if a.n>0 then arr[#arr+1]=a end end
    table.sort(arr,function(a,b)return a.n==b.n and a.name<b.name or a.n>b.n end)
    rect(2,4,w-2,3,"b")
    put(3,4,arr[1] and ("RANK 01  "..arr[1].name:upper()) or "KEINE DATEN","3","b")
    put(3,5,fmt(arr[1] and arr[1].n or 0,true),"5","b")
    local count=min(10,#arr,max(0,contentLast-7))
    put(2,7,"#  TYP / BESTAND","8")
    local bw=max(3,floor(w*.25))
    for i=1,count do
     local a=arr[i];local y=7+i;local v=fmt(a.n,true)
     put(2,y,string.format("%02d",i),"3")
     put(5,y,a.name:sub(1,max(1,w-bw-#v-8)),"0")
     labelRight(1,y,w-bw-3,v,"5");bar(w-bw,y,bw,a.n/max(1,arr[1].n),i==1 and "5" or "9","7")
    end
   end
   line(h-1);put(2,h-1,"", "8")
   local msg="LAST "..floor(age).."s  |  TAP: PAGE / VIEW"
   center(h-1,msg,"8")
  end
  nav()
 end
 for y=1,h do m.setCursorPos(1,y);m.blit(r[y][1],r[y][2],r[y][3]) end
end
if role=="test" then return {aggregate=aggregate,packet=packet,draw=draw,fmt=fmt,pretty=pretty} end
if not validRole(role) then
 print("GAIA ESSENCE MANAGEMENT")
 print("gaia hub         (Access Point PC)")
 print("gaia stock       (Monitor 1)")
 print("gaia trend       (Monitor 2)")
 print("gaia reserve     (Monitor 3, Ziel 5000)")
 print("gaia top         (Monitor 4)")
 print("gaia install <role> [Ziel] = Autostart")
 return
end
local function connect()
 local ok=false
 for _,n in ipairs(peripheral.getNames()) do
  if peripheral.hasType(n,"modem") then
   local success,v=pcall(peripheral.call,n,"isWireless")
   if success and v then
    if not rednet.isOpen(n) then rednet.open(n) end;ok=true
   end
  end
 end
 return ok
end
local function installStartup()
 if fs.exists("startup.lua") or (fs.exists("startup") and not fs.isDir("startup")) then
  print("Autostart nicht geaendert: vorhandener Startup.")
  print("GAIA wird jetzt nur manuell gestartet.")
  return
 end
 if not fs.exists("startup") then fs.makeDir("startup") end
 if fs.exists("startup/gaia.lua") then print("GAIA Autostart existiert bereits; erst pruefen/loeschen.");return end
 local path="/"..shell.getRunningProgram():gsub("^/","")
 local f=assert(fs.open("startup/gaia.lua","w"))
 f.write("shell.run("..string.format("%q",path)..","..string.format("%q",role)..","..string.format("%q",tostring(goal))..")\n");f.close()
 print("GAIA Autostart installiert.")
end
assert(connect(),"Advanced Wireless Modem fehlt! Bitte am Computer anbringen.")
if role=="hub" then
 local function findAccess()
  for _,n in ipairs(peripheral.getNames()) do
   if peripheral.hasType(n,"functionalstorage:controller_extension") and peripheral.hasType(n,"inventory") then return n end
  end
  -- The confirmed GAIA installation has access point directly below the computer.
  if peripheral.isPresent("bottom") and peripheral.hasType("bottom","inventory") then return "bottom" end
 end
 assert(findAccess(),"Kein Controller Access Point als Inventar gefunden.")
 if install then installStartup() end
 local seen,history={},{}
 local file="gaia-known-essences.json"
 if fs.exists(file) then
  local ok,s=pcall(function()local f=fs.open(file,"r");local raw=f.readAll();f.close();return textutils.unserializeJSON(raw) end)
  if ok and type(s)=="table" then for _,id in ipairs(s) do if type(id)=="string" then seen[id]=true end end end
 end
 local lastSaved=-1
 local function saveKnown()
  local a={};for id in pairs(seen) do a[#a+1]=id end;table.sort(a)
  if #a==lastSaved then return end
  local ok=pcall(function()local f=assert(fs.open(file,"w"));f.write(textutils.serializeJSON(a));f.close() end)
  if ok then lastSaved=#a end
 end
 while true do
  local name=findAccess();local ok,list=pcall(function()return peripheral.call(assert(name,"Access Point offline"),"list") end)
  local p
  if ok and type(list)=="table" then
   local counts,total=aggregate(list)
   p=packet(history,seen,counts,total,clock());saveKnown()
  else
   history={} -- don't calculate a trend across a failed inventory read
   p={kind="gaia_essence",ok=false,sent=clock(),error="Access Point offline"}
  end
  rednet.broadcast(p,PROTO)
  term.setBackgroundColor(colors.black);term.setTextColor(colors.white);term.clear();term.setCursorPos(1,1)
  print("GAIA | ESSENCE HUB")
  print("Access: "..tostring(name or "OFFLINE"))
  print("ID: "..os.getComputerID())
  if p.ok then print("Bestand: "..fmt(p.total));print("Sorten: "..p.active.." / "..p.seen);print("Netto/min: "..(p.net and signed(p.net,true) or "60s Messung"))
  else print("FEHLER: "..p.error) end
  print("Wireless broadcast alle 5s")
  sleep(INTERVAL)
 end
else
 local m=assert(peripheral.find("monitor"),"Kein Monitor am Computer")
 m.setTextScale(.5);setupPalette(m)
 if install then installStartup() end
 local mon=peripheral.getName(m)
 local data,last,source,frame,page=nil,0,nil,0,nil
 local screen=role
 local function paint()draw(m,screen,data,data and max(0,clock()-last) or 1e9,frame,goal,page) end
 paint()
 local timer=os.startTimer(1)
 while true do
  local ev,a,b,c=os.pullEvent()
  if ev=="rednet_message" and c==PROTO and type(b)=="table" and b.kind=="gaia_essence" then
   if not source or source==a or clock()-last>STALE then
    if b.ok and type(b.items)=="table" and type(b.total)=="number" then source=a;data=b;last=clock()
    elseif source==a then if data then data.ok=false end end
    paint()
   end
  elseif ev=="timer" and a==timer then frame=frame+1;paint();timer=os.startTimer(1)
  elseif ev=="monitor_touch" and a==mon then
   local w,h=m.getSize()
   if c==h then screen=PAGE[min(4,max(1,math.floor((b-1)*4/w)+1))];page=nil
   elseif screen=="stock" or screen=="reserve" then page=(page or (floor(frame/8)+1))+1 end
   paint()
  elseif ev=="monitor_resize" and a==mon then setupPalette(m);paint()
  end
 end
end
