-- HEPHAISTOS | CC:Tweaked | read-only telemetry
-- install hub | install 1..4 | install sensor 1..6 [back]
-- Sensor next to one barrel, optional isolated emitter signal on named side.
local a={...}
local roles={"CORE","DRIVE","GUARD","FLOW"}
local names={"Kohle","Eisen","Gold","Enderperlen","Nethersterne","Rotten Flesh"}
local ids={"coal","iron_ingot","gold_ingot","ender_pearl","nether_star","rotten_flesh"}
local install=a[1]=="install"
if install then table.remove(a,1) end
local role,n,side=a[1],tonumber(a[2]),a[3]
if side=="" then side=nil end
local page=tonumber(role)
if not roles[page] and role~="hub" and not(role=="sensor" and names[n]) then
 print("hephaistos install hub | 1 | 2 | 3 | 4")
 print("hephaistos install sensor 1..6 [back]")
 return
end
if side then assert(({top=true,bottom=true,left=true,right=true,front=true,back=true})[side],"Seite ungueltig") end
local modem=assert(peripheral.find("modem",function(_,m)return m.isWireless() end),"Funkmodem fehlt")
local monitor=page and assert(peripheral.find("monitor"),"Monitor fehlt")
local box
if role=="sensor" then
 box=assert(peripheral.find("inventory",function(k)return peripheral.getType(k)=="minecraft:barrel" end),"Barrel fehlt")
end
if install then
 local path="startup/hephaistos.lua"
 assert(not fs.exists("startup.lua") and (not fs.exists("startup") or fs.isDir("startup")),"Bestehender Autostart. Ohne install starten.")
 if not fs.exists("startup") then fs.makeDir("startup") end
 local f=assert(fs.open(path,"w"))
 f.writeLine("shell.run("..string.format("%q","/"..shell.getRunningProgram():gsub("^/",""))..", "..string.format("%q",role)..", "..string.format("%q",tostring(n or ""))..", "..string.format("%q",side or "")..")")
 f.close()
end
local ch=48217
local function read(p,k,...)
 if not p or not p[k] then return end
 local ok,v=pcall(p[k],...)
 if ok then return v end
end
local function now()return os.epoch("utc")/1000 end
if not page then
 local history={}
 while true do
  local d={id="HEPH1",line=n or 0}
  if role=="hub" then
   local p,b=peripheral.wrap("left"),peripheral.wrap("bottom")
   d.fe=read(p,"getEnergy")
   d.cap=read(p,"getEnergyCapacity")
   local items=read(b,"list")
   if items then
    d.cells={}
    for i,v in pairs(items) do
     d.cells[i]=v.name:match("^apprep:matter_cell_(.+)$") or "ANDERE"
    end
   end
  else
   local t=now()
   local items=read(box,"list")
   if items then
    d.count=0
    for _,v in pairs(items) do
     if v.name=="minecraft:"..ids[n] then d.count=d.count+v.count else d.foreign=true end
    end
    history[#history+1]={t,d.count}
    while #history>1 and history[2][1]<=t-60 do table.remove(history,1) end
    local dt=t-history[1][1]
    if dt>=60 then d.delta=d.count-history[1][2] end
   else history={} end
   if side then d.signal=redstone.getInput(side) end
  end
  modem.transmit(ch,ch,d)
  term.clear() term.setCursorPos(1,1)
  print("HEPHAISTOS / "..(names[n] or "HUB").." / FUNK "..ch)
  if n then print("Bestand",d.count,"Signal",d.signal)
  else print("FE",d.fe,"Max",d.cap) print("Drive",d.cells and "OK" or "FEHLT") end
  sleep(2)
 end
end
modem.open(ch)
local m,c=monitor,colors
m.setTextScale(0.5)
local w,h=m.getSize()
local floor=math.floor
local cache={}
local function live(i)
 local d=cache[i]
 if d and now()-d.time<8 then return d end
end
local function draw()
 local hub=live(0) or {}
 local frame={}
 for y=1,h do frame[y]={string.rep(" ",w),string.rep("0",w),string.rep("f",w)} end
 local function put(x,y,s,fg,bg)
  x,y=floor(x),floor(y)
  if not frame[y] or x<1 or x>w then return end
  s=tostring(s):sub(1,w-x+1)
  local r=frame[y]
  for i,t in ipairs({s,colors.toBlit(fg or c.white):rep(#s),colors.toBlit(bg or c.black):rep(#s)}) do
   r[i]=r[i]:sub(1,x-1)..t..r[i]:sub(x+#s)
  end
 end
 local function bar(x,y,len,v,col)
  put(x,y,(" "):rep(len),nil,c.gray)
  put(x,y,(" "):rep(floor(len*math.min(1,math.max(0,v)))),nil,col)
 end
 put(1,1,(" "):rep(w),nil,c.purple)
 put(2,1,"HEPHAISTOS   /   0"..page.."   "..roles[page],c.white,c.purple)
 put(w-12,1,live(0) and "HUB ONLINE" or "HUB OFFLINE",live(0) and c.lime or c.yellow,c.purple)
 if page==1 then
  local t=now()%3600
  local radius=math.min((h-10)/2,w/4.5)
  local x,y=floor(w/2),floor((h-3)/2)
  for j=1,3 do
   local tilt=j*math.pi/3+t*.13
   for k=0,100 do
    local theta=k==100 and t*1.6+j*2 or k*math.pi/50
    local u,v=radius*math.cos(theta),radius*.32*math.sin(theta)
    put(x+1.6*(u*math.cos(tilt)-v*math.sin(tilt)),y+u*math.sin(tilt)+v*math.cos(tilt),k==100 and "@" or ".",k==100 and c.white or ({c.cyan,c.magenta,c.lightBlue})[j])
   end
  end
  put(x-3,y,"[ CORE ]",c.white,c.purple)
  if hub.fe and hub.cap and hub.cap>0 then
   local v=hub.fe/hub.cap
   put(3,h-4,("PIPE  %d / %d FE   %.1f%%"):format(hub.fe,hub.cap,100*v),c.lightBlue)
   bar(3,h-3,w-4,v,c.cyan)
  else put(3,h-3,"PIPE / KEINE DATEN",c.yellow) end
 elseif page==2 then
  put(3,3,"ME DRIVE   /   ZELLTYP JE SLOT",c.lightBlue)
  local total=0
  for i=1,10 do
   local x=3+floor((i-1)/5)*floor(w/2)
   local y=5+floor(((i-1)%5)*(h-8)/5)
   local v=hub.cells and hub.cells[i]
   if v then total=total+1 end
   put(x,y,(" %02d "):format(i),c.white,v and c.purple or c.gray)
   put(x+5,y,v and (v=="ANDERE" and v or v:upper().." MATTER") or (hub.cells and "FREI" or "--"),v and c.cyan or c.lightGray)
  end
  put(3,h-3,hub.cells and (total.." / 10 SLOTS BELEGT") or "DRIVE / KEINE DATEN",c.yellow)
 else
  put(3,3,page==3 and "RESSOURCE       EMITTER-SIGNAL" or "FASS            BESTAND     DELTA ~60s",c.lightBlue)
  for i,name in ipairs(names) do
   local y=5+floor((i-1)*(h-7)/6)
   local d=live(i)
   put(3,y,name)
   if not d then put(19,y,"SENSOR FEHLT",c.gray)
   elseif page==3 then
    put(19,y,d.signal==nil and "KEIN EINGANG" or (d.signal and "FREIGABE" or "GESPERRT"),d.signal==nil and c.gray or (d.signal and c.lime or c.orange))
   elseif d.count then
    put(19,y,d.count,c.cyan)
    put(31,y,d.delta and ("%+d"):format(d.delta) or "...",c.lightBlue)
    if d.foreign then put(w-6,y,"MIX",c.yellow) end
    if h>=20 then bar(3,y+1,w-5,d.count/1728,c.purple) end
   else put(19,y,"FASS FEHLT",c.orange) end
  end
 end
 local step=floor(w/4)
 for i,label in ipairs(roles) do put((i-1)*step+1,h,("  "..label..(" "):rep(step)):sub(1,step),c.white,i==page and c.purple or c.gray) end
 for y,r in ipairs(frame) do m.setCursorPos(1,y) m.blit(r[1],r[2],r[3]) end
end
local timer=os.startTimer(0)
while true do
 local e,b,x,y,d=os.pullEvent()
 if e=="modem_message" and x==ch and type(d)=="table" and d.id=="HEPH1" and type(d.line)=="number" then
  d.time=now() cache[d.line]=d
 elseif e=="monitor_touch" and y==h then page=math.min(4,1+floor((x-1)/floor(w/4))) draw()
 elseif e=="monitor_resize" then w,h=m.getSize()
 elseif e=="timer" and b==timer then draw() timer=os.startTimer(page==1 and .18 or 1) end
end
