-- AERION cockpit 2 | compatible with aerion.lua transmitters
local id=os.getComputerID()
assert(id==28 or id==29,"Nur fuer Cockpit 28 und 29")
local wind=id==28
local m=assert(peripheral.find("monitor"),"Monitor fehlt")
m.setTextScale(0.5)
local w,h=m.getSize()
assert(w>=56 and h>=20,"Monitor verbinden: 4 x 2. Erkannt: "..w.." x "..h)
local function connect()
 local ok=false
 for _,s in ipairs(peripheral.getNames()) do
  if peripheral.getType(s)=="modem" and peripheral.call(s,"isWireless") then
   if not rednet.isOpen(s) then rednet.open(s) end
   ok=true
  end
 end
 return ok
end
if ...=="install" then
 assert(connect(),"Wireless Modem fehlt")
 local src=shell.getRunningProgram()
 local dst="startup.lua"
 assert(not fs.exists("startup") or fs.isDir("startup"),"Datei startup vorhanden. Bitte manuell pruefen.")
 if fs.exists(dst) then
  assert(not fs.exists("aerion-old.bak"),"Backup vorhanden. Kein Ueberschreiben.")
  fs.copy(dst,"aerion-old.bak")
 end
 local f=assert(fs.open(src,"r"))
 local code=f.readAll()
 f.close()
 assert(load(code))
 f=assert(fs.open(dst,"w"))
 f.write(code)
 f.close()
 print("Autostart installiert")
end
local floor,abs,fmt=math.floor,math.abs,string.format
local pal={["0"]=0xeafaff,["3"]=0x88ccff,["4"]=0xffbc47,["5"]=0x53ffb7,["7"]=0x16385b,["8"]=0x537fa0,["9"]=0x1af1ec,b=0x0b2544,e=0xff5969,f=0x030f23}
for k,v in pairs(pal) do m.setPaletteColor(2^tonumber(k,16),v) end
local ids={30,31,32,33,37,36,35,34}
local labels={"LINKS","L MITTE","R MITTE","RECHTS","VORNE L","VORNE R","HINTEN L","HINTEN R"}
local data,hist,peak,frame,last={}, {}, 0,0,{}
local rows={}
local function put(x,y,s,c,b)
 local r=rows[y]
 assert(r and x>=1 and x+#s-1<=w,"Layout "..x.."/"..y.." "..s)
 local function splice(a,t) return a:sub(1,x-1)..t..a:sub(x+#s) end
 r[1]=splice(r[1],s)
 r[2]=splice(r[2],(c or "0"):rep(#s))
 r[3]=splice(r[3],(b or "f"):rep(#s))
end
local function mid(x,y,s,c,b) put(x-floor(#s/2),y,s,c,b) end
local function bar(x,y,n,b) put(x,y,(" "):rep(n),"0",b) end
-- CC sextants, two horizontal by three vertical pixels per cell
local function raster(x,y,width,height,fn)
 for j=0,height-1 do
  for i=0,width-1 do
   local mask,fg=0,nil
   for k=0,5 do
    local col=fn(2*i+k%2,3*j+floor(k/2))
    if col then mask=mask+2^k if fg~="9" then fg=col end end
   end
   if fg then
    local bg="f"
    if mask>=32 then mask=63-mask fg,bg=bg,fg end
    put(x+i,y+j,string.char(128+mask),fg,bg)
   end
  end
 end
end
local digits={["0"]="75557",["1"]="26227",["2"]="71747",["3"]="71717",["4"]="55711",
 ["5"]="74717",["6"]="74757",["7"]="71111",["8"]="75757",["9"]="75717",["."]="00002",["-"]="00700"}
local function big(s)
 local scale=math.min(4,floor((w-6)*2/(#s*4)))
 local n=math.ceil((4*#s-1)*scale/2)
 raster(floor((w-n)/2)+1,3,n,5,function(x,y)
  local i=floor(x/scale)
  local d=digits[s:sub(floor(i/4)+1,floor(i/4)+1)]
  local a=floor(y/3)+1
  if d and i%4<3 and floor(tonumber(d:sub(a,a))/2^(2-i%4))%2==1 then return y<3 and "0" or "9" end
 end)
end
local function color(v)
 if v==nil or v==false then return "e" end
 return v==0 and "4" or "9"
end
local function rate(v)
 if v==nil then return "OFFLINE" end
 if v==false then return "FEHLER" end
 if abs(v)>=1e6 then return fmt("%.3f MFE/t",v/1e6) end
 if abs(v)>=1e3 then return fmt("%.2f kFE/t",v/1e3) end
 return fmt("%.1f FE/t",v)
end
local center=floor((w+1)/2)
local function plane(v)
 local n=h-6
 local half=floor(w/2)-16
 local rot={}
 for i=5,8 do
  local side=i%2==1 and -1 or 1
  local front=i<7
  local y=floor(n*(front and 0.30 or 0.72))
  local cx=half*2+side*floor(half*(front and 1.48 or 1.15))
  local r=math.min(8,floor(n*0.52))
  rot[#rot+1]={cx,y*3+1,r,i}
  local x=side<0 and 9 or w-8
  mid(x,3+y,labels[i].." /"..ids[i],"3")
  mid(x,5+y,rate(v[i]),color(v[i]))
 end
 raster(center-half,4,half*2,n,function(x,y)
  local u,t=abs(x-2*half)/(2*half),y/(n*3)
  for _,p in ipairs(rot) do
   local dx,dy=x-p[1],y-p[2]
   local d=math.sqrt(dx*dx+dy*dy)
   if d<=p[3] then
    if d>p[3]-1 or d<1.6 then return color(v[p[4]]) end
    local a=(v[p[4]] and v[p[4]]~=0) and frame*0.32 or 0
    if math.min(abs(dx*math.cos(a)+dy*math.sin(a)),abs(dx*math.sin(a)-dy*math.cos(a)))<0.92 then return color(v[p[4]]) end
    return nil
   end
  end
  if u<math.min(0.115,t*0.75,(1-t)*0.68) then
   if t>0.14 and t<0.22 and u<0.075 then return "9" end
   return u<0.05 and "0" or "3"
  end
  if (u<0.94 and t>0.22+u*0.15 and t<0.42+u*0.035) or
    (u<0.75 and t>0.63+u*0.16 and t<0.8+u*0.025) or
    (u<0.32 and t>0.86+u*0.14 and t<0.96) then return "3" end
 end)
end
local function draw()
 local now=os.clock()
 local v,ok,seen,total,ws,wc,zeros={},0,0,0,0,0,0
 for i,k in ipairs(ids) do
  local d=data[k]
  if d and now-d.t<5 then
   seen=seen+1 v[i]=d.v
   if d.v then
    ok=ok+1 total=total+d.v
    if d.v==0 then zeros=zeros+1 end
    if i>=5 then ws=ws+d.v wc=wc+1 else peak=math.max(peak,abs(d.v)) end
   end
  end
 end
 for y=1,h do rows[y]={(" "):rep(w),("0"):rep(w),("f"):rep(w)} end
 bar(1,1,w,"b")
 put(2,1," A E R I O N ","f","9")
 put(16,1,wind and "02  /  WIND" or "01  /  POWER","0","b")
 put(w-13,1,"FUNK   "..seen.." / 8",seen==8 and "5" or "4","b")
 if wind then
  mid(center,3,(wc==4 and "WIND  /  " or "TEILWERT  /  ")..(wc>0 and rate(ws) or "--"),"0")
  plane(v)
 else
  big(ok==0 and "--.---" or fmt("%.4f",total/1e6))
  mid(center,8,(ok==8 and "GESAMT" or "TEILWERT").."   /   MFE pro Tick",ok==8 and "3" or "4")
  for i=1,4 do
   local y=9+i
   put(2,y,labels[i],"3")
   local n=w-29
   bar(12,y,n,"7")
   if v[i] and peak>0 then bar(12,y,math.ceil(n*abs(v[i])/peak),"9") end
   put(w-15,y,rate(v[i]),color(v[i]))
  end
  local width=w-4
  if frame%4==0 then
   hist[#hist+1]=ok==8 and abs(total) or false
   if #hist>width then table.remove(hist,1) end
  end
  local mx=0
  for _,val in ipairs(hist) do if val then mx=math.max(mx,val) end end
  put(3,15,"GESAMT  /  "..width.." s","3")
  put(w-24,15,"MAX  "..rate(mx),"3")
  local height=h-18
  raster(3,16,width,height,function(x,y)
   local val=hist[#hist-width+floor(x/2)+1]
   if val then
    local top=floor((1-val/math.max(mx,0.001))*(3*height-1))
    if y==top then return "9" elseif y>top then return "7" end
   end
  end)
 end
 bar(1,h-1,w,"b")
 for i,k in ipairs(ids) do
  local s=v[i]==nil and "--" or v[i]==false and "!!" or v[i]==0 and " 0" or "OK"
  put(2+floor((i-1)*w/8),h-1,k.." "..s,color(v[i]),"b")
 end
 local status=ok==8 and "ALLE STATIONEN ONLINE" or fmt("%d OFFLINE   %d MESSFEHLER",8-seen,seen-ok)
 if zeros>0 then status=status.."   /   "..zeros.."x NULLFLUSS" end
 local radio=connect()
 mid(center,h,radio and status or "FUNKMODEM FEHLT",radio and ok==8 and zeros==0 and "5" or "4")
 for y,r in ipairs(rows) do
  local key=table.concat(r)
  if key~=last[y] then m.setCursorPos(1,y) m.blit(r[1],r[2],r[3]) last[y]=key end
 end
 frame=frame+1
end
print("AERION / "..id.." / "..w.." x "..h)
draw()
local timer=os.startTimer(0.25)
while true do
 local event,a,b,p=os.pullEvent()
 if event=="rednet_message" and p=="aerion.power.v1" and type(a)=="number" and a>=30 and a<=37 and a%1==0 and type(b)=="table" then
  local v=b.rate
  if v==false or type(v)=="number" and abs(v)<math.huge then data[a]={t=os.clock(),v=v} end
 elseif event=="timer" and a==timer then
  draw() timer=os.startTimer(0.25)
 elseif event=="monitor_resize" or event=="peripheral" then
  last={}
 end
end
