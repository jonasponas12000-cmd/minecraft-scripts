-- CRYO | CC:Tweaked | cryo [install] [capacity_mB] [side]
local a,b,c=...
local install=a=="install"
if not install then c=b b=a end
local cap=tonumber(b)
if cap and cap<=0 then cap=nil end
if install then
 assert(not fs.exists("/startup.lua") and not fs.exists("/startup"),"Autostart belegt. Starte mit cryo")
 local path="/"..fs.combine("",shell.getRunningProgram())
 local f=assert(fs.open("/startup.lua","w"))
 f.writeLine(('shell.run(%q,%q,%q)'):format(path,tostring(cap or ""),c or ""))
 f.close()
end
local floor,abs=math.floor,math.abs
local function read()
 local empty,other
 for _,s in ipairs(peripheral.getNames()) do
  local d=peripheral.wrap(s)
  if (not c or c=="" or c==s) and d and d.tanks then
   local ok,t=pcall(d.tanks)
   if ok and type(t)=="table" then
    local sum,found=0,false
    for _,v in pairs(t) do
     if type(v)=="table" and tostring(v.name):lower():find("coolant",1,true) and not tostring(v.name):find("hot") then
      found=true sum=sum+(tonumber(v.amount) or 0)
     end
    end
    if found then return sum,s end
    if not next(t) then empty=s else other=s end
   end
  end
 end
 if empty then return 0,empty end
 return nil,other and "FLUID PRUEFEN" or "DRAWER OFFLINE"
end
local function radio(data)
 for _,s in ipairs(peripheral.getNames()) do
  if peripheral.getType(s)=="modem" and peripheral.call(s,"isWireless") then
   if not rednet.isOpen(s) then rednet.open(s) end
   rednet.send(23,data,"cryo.coolant.v1")
   return true
  end
 end
end
local function fmt(n)
 if not n then return "--" end
 if abs(n)>=1e6 then return ("%.2fM"):format(n/1e6) end
 if abs(n)>=10000 then return ("%.1fk"):format(n/1000) end
 return ("%.0f"):format(n)
end
local hist,cache={},{}
local amount,rate,side,wifi,last,mon
local function sample(t)
 local val,s=read()
 if s~=side or not val then hist={} end
 amount,side,rate=val,s,nil
 if val then
  hist[#hist+1]={t,val}
  while #hist>1 and hist[2][1]<=t-60 do table.remove(hist,1) end
  local dt=t-hist[1][1]
  if dt>=5 then rate=(val-hist[1][2])*60/dt end
 end
 local ok,r=pcall(radio,{amount=val or false,capacity=cap or false,net=rate or false,side=s})
 wifi=ok and r
 term.clear() term.setCursorPos(1,1)
 print("CRYO / "..s)
 print("Coolant "..(val or "--").." mB")
 print("Netto "..fmt(rate).." mB/min")
 print(cap and ("Kapazitaet "..cap.." mB") or "Kapazitaet optional: cryo <mB>")
 if not mon then print("Monitor suchen ...") end
end
local function draw(t)
 if not mon then
  mon=peripheral.find("monitor")
  if not mon then return end
  mon.setTextScale(.5) cache={}
 end
 local w,h=mon.getSize()
 if w<32 or h<15 then mon.setCursorPos(1,1) mon.write("3x2 Monitor") return end
 local rows={}
 for y=1,h do rows[y]={(" "):rep(w),("0"):rep(w),("f"):rep(w)} end
 local function put(x,y,str,fg,bg)
  x,y=floor(x+.5),floor(y+.5)
  if x<1 or x>w or not rows[y] then return end
  str=str:sub(1,w-x+1)
  local r=rows[y]
  for i,v in ipairs({str,(fg or "0"):rep(#str),(bg or "f"):rep(#str)}) do
   r[i]=r[i]:sub(1,x-1)..v..r[i]:sub(x+#str)
  end
 end
 local function mid(x,y,s,col)put(x-(#s-1)/2,y,s,col)end
 local pct=amount and cap and amount/cap*100
 local alarm=not amount or amount==0 or (pct and pct<15)
 local state=not amount and side or amount==0 and "LEER" or alarm and "NIEDRIG" or "ONLINE"
 put(1,1,(" "):rep(w),"0","b")
 put(2,1,"/// CRYO","0","b")
 put(w-#state,1,state,alarm and "e" or "5","b")
 local cx=(w+1)/2
 mid(cx,3,"INDUSTRIAL COOLANT","3")
 local y0=floor(h*.42)+1
 local radius=math.min((h-9)/2.5,w/9)
 local function point(angle,r,off,col)
  put(cx+1.48*(r*math.cos(angle)-off*math.sin(angle)),y0+r*math.sin(angle)+off*math.cos(angle)," ","0",col)
 end
 for i=0,5 do
  local ang=t*.32+i*math.pi/3
  for k=0,radius,.25 do point(ang,k,0,k<1 and "0" or "3") end
  for _,sign in ipairs({-1,1}) do
   for k=0,radius*.29,.22 do point(ang,radius*.51+k,k*sign,"9") end
  end
 end
 mid(w*.175,y0-1,"BESTAND","9")
 mid(w*.175,y0+1,fmt(amount),"0")
 mid(w*.175,y0+2,"mB","3")
 mid(w*.825,y0-1,"NETTO","9")
 mid(w*.825,y0+1,(rate and rate>0 and "+" or "")..fmt(rate),rate and rate<0 and "e" or "5")
 mid(w*.825,y0+2,"mB/min","3")
 if amount then
  local low,high=amount,amount
  for _,v in ipairs(hist) do low=math.min(low,v[2]) high=math.max(high,v[2]) end
  for i,v in ipairs(hist) do
   local x=w-1-floor((#hist-i)*(w-3)/math.max(1,#hist-1))
   local ht=floor((v[2]-low)/math.max(1,high-low)*floor(h*.14))
   for j=0,ht do put(x,h-3-j," ","0",j==ht and "3" or "b") end
  end
 end
 if pct then
  local len=math.min(w-2,floor((w-2)*pct/100))
  put(2,h-1,(" "):rep(w-2),"0","7")
  put(2,h-1,(" "):rep(len),"0",alarm and "e" or "9")
 end
 put(2,h,pct and ("%.1f%%"):format(pct) or "TREND 60s","3")
 local msg=wifi and "TX #23" or "LOKAL"
 put(w-#msg,h,msg,"9")
 for y,r in ipairs(rows) do
  local key=table.concat(r)
  if key~=cache[y] then mon.setCursorPos(1,y) mon.blit(r[1],r[2],r[3]) cache[y]=key end
 end
end
while true do
 local t=os.clock()
 if not last or t-last>=1 then
  last=t
  local ok,err=pcall(sample,t)
  if not ok then print(err) amount=nil rate=nil side="SENSOR" hist={} end
 end
 if not pcall(draw,t) then mon=nil cache={} end
 sleep(.2)
end
