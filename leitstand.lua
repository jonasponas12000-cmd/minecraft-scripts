-- AERION | Leitstand, separater Advanced Computer
local id=os.getComputerID()
assert(id<28 or id>37,"Nur auf dem freien Computer in der Zentrale starten")
assert(#{peripheral.find("monitor")}==1,"Genau einen Monitor anschliessen")
local m=assert(peripheral.find("monitor"),"Monitor fehlt")
m.setTextScale(0.5)
local w,h=m.getSize()
assert(w>=74 and h>=24,"Monitor zu klein, mindestens 74 x 24 Zeichen. Erkannt: "..w.." x "..h)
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
 assert(not fs.exists("startup") and not fs.exists(dst),"Autostart belegt. Freien Computer nehmen.")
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
local split=floor(w*0.46)
local right=w-split-2
local function big(s)
 local scale=math.min(4,floor((right-2)*2/(#s*4)))
 local n=math.ceil((4*#s-1)*scale/2)
 raster(split+2+floor((right-n)/2),4,n,5,function(x,y)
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
local page=1
local peaks={1,1}
local function aircraft(v)
 local width,height=split-2,h-7
 local cx,cy=width-0.5,(height*3-1)/2
 local a=frame*0.34
 local ca,sa=math.cos(a),math.sin(a)
 local radius=math.min(cx*0.22,cy*0.31)
 raster(2,4,width,height,function(x,y)
  local dx,dy=x-cx,y-cy
  local u,t=abs(dx)/cx,dy/cy
  local front=t<0
  local i=(front and 5 or 7)+(dx>0 and 1 or 0)
  local rx=abs(dx)-cx*(front and 0.69 or 0.52)
  local ry=dy-cy*(front and -0.29 or 0.47)
  local d=math.sqrt(rx*rx+ry*ry)/radius
  if d<1.10 then
   if d>0.94 or d<0.18 then return color(v[i]) end
   if v[i] and v[i]~=0 then rx,ry=rx*ca+ry*sa,ry*ca-rx*sa end
   if d<0.83 and math.min(abs(rx),abs(ry))<radius*0.15 then return color(v[i]) end
   return nil
  end
  if u<math.min(0.135,(t+1)*0.63,(1-t)*0.38) then
   if t< -0.53 and t> -0.77 then return "9" end
   if t> -0.42 and t<0.40 and u<0.06 then return color(v[1+floor((t+0.42)/0.205)]) end
   if u>0.096 then return "8" end
   return "0"
  end
  local edge=t-(front and -0.57 or 0.23)-u*0.32
  if u<(front and 0.96 or 0.79) and edge>0 and edge<0.32-u*0.16 then
   if edge<0.05 or u>0.88 then return "9" end
   return edge>0.15 and "8" or "3"
  end
  if u<0.33 and t>0.66+u*0.46 and t<0.91 then return "3" end
  local ring=math.sqrt(dx*dx+dy*dy)
  if abs(ring-math.min(cx,cy)*0.95)<0.58 then return "7" end
  if (x*37+y*41+x*y)%199==3 then return "8" end
 end)
 for i=5,8 do
  local x=i%2==1 and 2 or split-4
  put(x,i<=6 and 3 or h-3," "..ids[i].." ",color(v[i]),"b")
 end
 mid(floor(split/2),3,"BUG","8")
 mid(floor(split/2),h-3,"HECK","8")
end
local function graph(x,y,width,height)
 local max=0
 for _,n in ipairs(hist) do if n then max=math.max(max,n) end end
 put(x,y,"VERLAUF / "..width.." s","3")
 put(x+width-19,y,"MAX "..rate(max),"3")
 raster(x,y+1,width,height,function(i,j)
  local value=hist[#hist-width+1+floor(i/2)]
  if value then
   local top=floor((1-value/math.max(max,0.001))*(height*3-1))
   if j==top then return "9" elseif j>top then return "7" end
  end
  if i%10==0 and j%6==0 then return "b" end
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
 put(16,1,"LEITSTAND   /   0"..page.."","3","b")
 put(w-13,1,"FUNK   "..seen.." / 8",seen==8 and "5" or "4","b")
 local x=split+2
 local midx=x+floor(right/2)
 for j=2,h-2 do bar(split,j,1,"7") end
 aircraft(v)
 mid(midx,3,(ok==8 and "GESAMT" or "TEILWERT").."   /   MFE pro Tick",ok==8 and "3" or "4")
 big(ok==0 and "--.---" or fmt("%.4f",total/1e6))

 if frame%4==0 then
  hist[#hist+1]=ok==8 and abs(total) or false
  if #hist>right then table.remove(hist,1) end
 end
 local function group(title,val,n)
  return title..(n<4 and "* " or "  ")..(n>0 and rate(val) or "--")
 end
 put(x,10,group("THERMO",total-ws,ok-wc),"3")
 put(x+right-18,10,group("WIND",ws,wc),"9")
 for i=1,8 do
  local g=i<=4 and 1 or 2

  if v[i] then peaks[g]=math.max(peaks[g],abs(v[i])) end
 end
 if page==1 then
  local gap=h>=36 and 2 or 1
  for i=1,8 do
   local g=i<=4 and 1 or 2
   local y=12+(i-1)*gap+g-1
   local len=right-27
   put(x,y,ids[i].." "..labels[i],g==1 and "3" or "5")
   bar(x+12,y,len,"7")
   if v[i] and v[i]~=0 then bar(x+12,y,math.ceil(len*abs(v[i])/peaks[g]),g==1 and "9" or "5") end
   put(x+right-14,y,rate(v[i]),color(v[i]))
  end
  local y=14+7*gap+1
  if h-y>=6 then graph(x,y,right,h-y-3) end
 else
  graph(x,12,right,h-15)
 end
 bar(1,h-1,w,"b")
 put(2,h-1," 01  UEBERSICHT ",page==1 and "f" or "3",page==1 and "9" or "b")
 put(20,h-1," 02  VERLAUF ",page==2 and "f" or "3",page==2 and "9" or "b")
 put(w-32,h-1,"* TEILWERT   /   TOUCH: WECHSEL","3","b")
 local status=ok==8 and "ALLE STATIONEN ONLINE" or fmt("%d OFFLINE   %d MESSFEHLER",8-seen,seen-ok)
 if zeros>0 then status=status.."   /   "..zeros.."x NULLFLUSS" end
 local radio=connect()
 mid(floor(w/2),h,radio and status or "FUNKMODEM FEHLT",radio and ok==8 and zeros==0 and "5" or "4")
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
 elseif event=="monitor_touch" then
  if b<=18 and p==h-1 then page=1 elseif b>=20 and b<=32 and p==h-1 then page=2 else page=3-page end
 elseif event=="monitor_resize" or event=="peripheral" then
  last={}
 end
end
