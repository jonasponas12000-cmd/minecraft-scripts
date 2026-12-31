-- AERION | CC:Tweaked | 28 WIND, 29 POWER, 30-37 meters
-- On a separate base computer run: aerion base
local id,base=os.getComputerID(),(...)=="base"
local protocol="aerion.power.v1"
local names={[30]="THERMO L",[31]="THERMO LM",[32]="THERMO RM",[33]="THERMO R",
 [37]="WIND VL",[36]="WIND VR",[35]="WIND HL",[34]="WIND HR"}
local order={30,31,32,33,37,36,35,34}
local wind=id==28 and not base
assert(base or names[id] or wind or id==29,"Unbekannte ID. Fuer eigenen Basismonitor: aerion base")
local function radio()
 local ok=false
 for _,s in ipairs(peripheral.getNames()) do
  if peripheral.getType(s)=="modem" and peripheral.call(s,"isWireless") then
   if not rednet.isOpen(s) then rednet.open(s) end
   ok=true
  end
 end
 return ok
end
local fmt=string.format
local function unit(v)
 if math.abs(v)>=1e6 then return fmt("%.4f MFE/t",v/1e6) end
 if math.abs(v)>=1000 then return fmt("%.2f kFE/t",v/1000) end
 return fmt("%.1f FE/t",v)
end
if names[id] and not base then
 term.clear()
 while true do
  local ok,v=pcall(function() return peripheral.find("energymeter").getEnergyRate() end)
  if not ok or type(v)~="number" or not (math.abs(v)<math.huge) then v=false end
  local tx=radio()
  if tx then rednet.broadcast({rate=v},protocol) end
  term.setCursorPos(1,1)
  for i,s in ipairs({"AERION  /  "..names[id].."  #"..id,v and unit(v) or "MESSFEHLER",
     tx and "FUNK  /  SENDEN" or "KEIN FUNKMODEM"}) do
   term.setCursorPos(1,i) term.clearLine()
   term.setTextColor(i==1 and colors.cyan or (i==2 and v or i==3 and tx) and colors.lime or colors.red)
   term.write(s)
  end
  sleep(1)
 end
end
local m=assert(peripheral.find("monitor"),"Monitor fehlt")
m.setTextScale(0.5)
local w,h=m.getSize()
assert(w>=57 and h>=10,"Monitor zu klein. Mindestens 57 x 10 Zeichen.")
local c=colors
for k,v in pairs({black=0x041025,blue=0x10335a,gray=0x19456a,lightBlue=0x80ccff,
 cyan=0x21e5ef,lime=0x6bfac2,orange=0xffbc53,red=0xff636e,white=0xeafaff}) do
 m.setPaletteColor(c[k],v)
end
m.setBackgroundColor(c.black) m.clear()
local function put(x,y,s,fg,bg)
 m.setCursorPos(x,y) m.setBackgroundColor(bg or c.black)
 m.setTextColor(fg or c.white) m.write(s:sub(1,w-x+1))
end
local function line(y,s,fg,bg)
 put(1,y,s..(" "):rep(w),fg,bg)
end
local data,peaks={}, {1,1}
local frame=0
local function draw()
 local now=os.clock()
 local online,valid,total,zero=0,0,0,0
 local sum,count={0,0},{0,0}
 local values={}
 for n,k in ipairs(order) do
  local d=data[k]
  local g=n<=4 and 1 or 2
  if d and now-d.t<5 then
   online=online+1
   values[k]=d.v
   if d.v then
    valid=valid+1
    if d.v==0 then zero=zero+1 end
    total=total+d.v
    sum[g]=sum[g]+d.v count[g]=count[g]+1
    peaks[g]=math.max(peaks[g],math.abs(d.v))
   end
  end
 end
 local title=base and "LEITSTAND" or wind and "WIND" or "POWER"
 line(1,"  AERION   /   "..title,c.cyan,c.blue)
 put(w-14,1,fmt("  FUNK  %d/8  ",online),online==8 and c.lime or c.orange,c.blue)
 local function label(s,v,n,max)
  return s..(n==max and " " or " TEIL ")..(n>0 and unit(v) or "--")
 end
 line(2," "..label(wind and "WIND" or "GESAMT",wind and sum[2] or total,wind and count[2] or valid,wind and 4 or 8),c.white)
 put(w-26,2,label(wind and "THERMO" or "WIND",wind and sum[1] or sum[2],wind and count[1] or count[2],4),c.cyan)
 local tall=base and h>=15
 local function row(i,y)
  local k=order[i]
  local v=values[k]
  local g=i<=4 and 1 or 2
  local col=v==nil and c.red or (not v or v==0) and c.orange or g==1 and c.cyan or c.lime
  local rotor=g==2 and v and v~=0 and ("|/-\\"):sub(frame%4+1,frame%4+1) or " "
  line(y," "..rotor.." "..names[k],c.lightBlue)
  local len=w-35
  put(16,y,(" "):rep(len),c.white,c.blue)
  local fill=v and math.ceil(math.abs(v)/peaks[g]*len) or 0
  if fill>0 then put(16,y,(" "):rep(fill),c.white,col) end
  put(w-17,y,v==nil and "OFFLINE" or v==false and "MESSFEHLER" or unit(v),col)
 end
 local start=wind and 4 or 0
 if base and not tall and frame%24>=12 then start=4 end
 for i=1,tall and 8 or 4 do row(i+start,3+math.floor((i-1)*(h-5)/(tall and 8 or 4))) end
 line(h-2," "..(wind and label("GESAMT",total,valid,8) or label("THERMO",sum[1],count[1],4)),c.lightBlue)
 put(w-25,h-2,"BALKEN / GRUPPENPEAK",c.lightBlue)
 line(h-1,"",c.white,c.blue)
 for i,k in ipairs(order) do
  local v=values[k]
  put(2+7*(i-1),h-1,fmt("%02d %s",k,v==nil and "--" or v==false and "!!" or v==0 and " 0" or "OK"),
    v==nil and c.red or (not v or v==0) and c.orange or c.lime,c.blue)
 end
 local msg=valid<8 and fmt("%d OFFLINE   %d MESSFEHLER",8-online,online-valid) or "ALLE MESSWERTE DA"
 if zero>0 then msg=msg.."   "..zero.."x NULLFLUSS" end
 if not radio() then msg="KEIN FUNKMODEM AM MONITORCOMPUTER" end
 line(h," "..msg,valid==8 and zero==0 and c.lime or c.orange)
 frame=frame+1
end
print("AERION #"..id.." / Empfang")
draw()
local timer=os.startTimer(0.5)
while true do
 local event,a,b,p=os.pullEvent()
 if event=="rednet_message" and p==protocol and names[a] and type(b)=="table" then
  local v=b.rate
  if v==false or type(v)=="number" and math.abs(v)<math.huge then data[a]={t=os.clock(),v=v} end
 elseif event=="timer" and a==timer then
  draw() timer=os.startTimer(0.5)
 end
end
