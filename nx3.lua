-- NEXUS 3 | compatible with the original NEXUS 2 touch remote
local hub=23
assert(os.getComputerID()==hub,"Nur fuer Hauptmonitor #23")
local mode=...
local start,backup,tmp="/startup.lua","/nexus2.bak","/nx3.tmp"
local v2='shell.run("/nxcore2.lua")'
local v3='shell.run("/nx3.lua")'
local function read(path)
 local f=assert(fs.open(path,"r"))
 local t=f.readAll()
 f.close()
 return t:match("^%s*(.-)%s*$")
end
local function swap(expected,new)
 assert(fs.exists(start) and read(start)==expected,"Autostart unbekannt. Keine Aenderung.")
 assert(not fs.exists(tmp),"nx3.tmp schon vorhanden")
 local f=assert(fs.open(tmp,"w"))
 f.writeLine(new)
 f.close()
 assert(read(tmp)==new)
 fs.move(start,backup)
 local ok,err=pcall(fs.move,tmp,start)
 if not ok then fs.move(backup,start) error(err) end
end
if mode=="zurueck" then
 assert(fs.exists(backup) and read(backup)==v2 and fs.exists("/nxcore2.lua"),"V2 fehlt")
 assert(read(start)==v3 and not fs.exists(tmp),"Autostart pruefen")
 fs.move(start,tmp)
 local ok,err=pcall(fs.move,backup,start)
 if not ok then fs.move(tmp,start) error(err) end
 fs.delete(tmp)
 shell.run(start)
 return
end
local m=assert(peripheral.find("monitor"),"Monitor fehlt")
local floor,abs,cos,sin,pi=math.floor,math.abs,math.cos,math.sin,math.pi
local fmt=string.format
local w,h,rows,cache,link
local page,frame,last,alarms,started=1,0,-100,0,os.clock()
local channel="NEXUS_VIEW_23"
local tabs={"KERN","ZONEN","FUNK","VERLAUF"}
local names={"BEIN WEST","BEIN OST","ARM WEST","ARM OST","RUMPF WEST","RUMPF OST"}
local pal={0x040d1d,0x091b32,0x102e4a,0x165474,0x197eac,0x26c4ee,0x54fff0,0xecffff,0x8eafca,0x49efad,0xffc362,0xff465d,0x80203b,0x42192d,0x275db6,0xc0e1fc}
local function setup()
 m.setTextScale(0.5)
 w,h=m.getSize()
 assert(w>=120 and h>=38,"Monitorwand pruefen")
 for i,v in ipairs(pal) do m.setPaletteColor(2^(i-1),v) end
 cache={}
end
local function radio()
 link=false
 for _,s in ipairs(rs.getSides()) do
  local p=peripheral.wrap(s)
  if p and p.isWireless and p.isWireless() then
   if not rednet.isOpen(s) then rednet.open(s) end
   link=true
  end
 end
end
setup();radio()
if mode=="install" then
 assert(link,"Funkmodem fehlt")
 assert(fs.exists("/nx3.lua") and fs.exists("/nxcore2.lua"),"nx3.lua und nxcore2.lua im Hauptordner erforderlich")
 assert(not fs.exists(backup),"Backup existiert schon")
 swap(v2,v3)
end
print("NEXUS 3 / KERN #23")
local function put(x,y,t,c,b)
 x,y=floor(x),floor(y)
 if y<1 or y>h or x<1 or x>w then return end
 t=t:sub(1,w-x+1)
 local r=rows[y]
 for j,v in ipairs({t,(c or '7'):rep(#t),(b or '0'):rep(#t)}) do
  r[j]=r[j]:sub(1,x-1)..v..r[j]:sub(x+#t)
 end
end
local function box(x,y,l,n,b)
 for j=y,y+n-1 do put(x,j,(" "):rep(l),"7",b) end
end
local function center(x,y,t,c,b) put(x-(#t-1)/2,y,t,c,b) end
local function flush()
 for i,r in ipairs(rows) do
  local key=table.concat(r)
  if key~=cache[i] then m.setCursorPos(1,i);m.blit(r[1],r[2],r[3]);cache[i]=key end
 end
end
local digits={['0']='75557',['1']='26227',['2']='71747',['3']='71717',['4']='55711',['5']='74717',['6']='74757',['7']='71111',['8']='75757',['9']='75717',['.']='00002',['-']='00700'}
local function big(x,y,t,col)
 x=floor(x-#t*4+1)
 for s in t:gmatch('.') do
  local g=digits[s]
  for j=1,5 do for k=0,2 do
   if floor(tonumber(g:sub(j,j))/2^(2-k))%2==1 then box(x+2*k,y+j-1,2,1,col) end
  end end
  x=x+8
 end
end
local function power(v) return v and fmt("%.3f MFE/t",v/1e6) or "--" end
local db,net,hist={},{},{}
local flight,air,ac,th,wi,tc,wc={}
local ids={30,31,32,33,37,36,35,34}
local station={"THERMO LINKS","THERMO MITTE L","THERMO MITTE R","THERMO RECHTS","WIND VORNE L","WIND VORNE R","WIND HINTEN L","WIND HINTEN R"}
local function valid(r) return r and r.v~=false and r.v~=nil end
local function rate(v) return v>=1e6 and power(v) or fmt("%.2f kFE/t",v/1000) end

local function good(n) return type(n)=="number" and n>=0 and n<1e18 end
local function receive(id,d,p)
 if type(d)~="table" then return end
 if p=="aerion.power.v1" and type(id)=="number" and id>=30 and id<=37 and id%1==0 and (good(d.rate) or d.rate==false) then
  flight[id]={v=d.rate,t=os.clock(),id=id}
 elseif p==channel and tabs[d.page] then page=d.page
 elseif p=="QAE_OLYMP_480" and names[d.slot] and (good(d.rate) or d.rate==false) then
  db[id]={id=id,i=d.slot,v=d.rate,t=os.clock()}
 elseif p=="QAE" and good(d.t) and good(d.n) then
  net[id]={id=id,v=d.t,t=os.clock(),label=type(d.label)=="string" and d.label:sub(1,17):gsub("[^ -~]","") or "QAE"}
 end
end
local zones,senders,ol,ze,count,n,warning
local function sample(now)
 zones,senders,ol,ze,count,n,alarms={},{},0,0,0,0,0
 warning=""
 for id,r in pairs(db) do
  if now-r.t>5 then db[id]=nil
  elseif zones[r.i] then zones[r.i]={err="DOPPELT"}
  else zones[r.i]=r end
 end
 for i=1,6 do
  local r=zones[i]
  if r and r.v then count=count+1;ol=ol+r.v
  else alarms=alarms+1;warning=names[i].." / "..(not r and "OFFLINE" or r.err or "METER") end
 end
 for id,r in pairs(net) do
  r.live=now-r.t<=5
  if r.live then ze=ze+r.v;n=n+1 else alarms=alarms+1;warning="QAE #"..id.." OFFLINE" end
  senders[#senders+1]=r
 end
 table.sort(senders,function(a,b)return a.id<b.id end)
 if #senders==0 then warning="KEIN QAE SIGNAL";alarms=alarms+1 end
 air,ac,th,wi,tc,wc=0,0,0,0,0,0
 for i,id in ipairs(ids) do
  local r=flight[id]
  if r and now-r.t>=5 then flight[id]=nil r=nil end
  if valid(r) then
   air=air+r.v ac=ac+1
   if i<=4 then th=th+r.v tc=tc+1 else wi=wi+r.v wc=wc+1 end
  else
   alarms=alarms+1 warning="AERION / "..station[i]..(r and " METER" or " OFFLINE")
  end
 end
 if not link then warning="MODEM FEHLT";alarms=alarms+1 end
 if now-started<5 then alarms=0;warning="SYNCHRONISIERUNG" end
 if frame%4==0 then
  hist[#hist+1]={count==6 and ol or false,n>0 and n==#senders and ze or false,ac==8 and air or false}
  if #hist>120 then table.remove(hist,1) end
  if link then rednet.broadcast({page=page,alarms=alarms},channel.."_ACK") end
 end
end
local function reactor(cx,cy,R)
 local a=frame*.105
 local hot=alarms>0
 local bright=hot and "b" or "6"
 for j=-R,R do
  local t,f,b={},{},{}
  for i=-2*R,2*R do
   local r=math.sqrt((i/2)^2+j*j)/R
   local c="0"
   if r<1.01 then
    local theta=math.atan2 and math.atan2(j,i/2) or math.atan(j,i/2)
    if r<.19+.02*sin(a*3) then c="7"
    elseif r<.28 then c=bright
    elseif r<.43 then c=hot and "c" or "4"
    elseif r<.51 then c="2"
    elseif r<.62 and cos(6*(theta-a))>-.65 then c=bright
    elseif r<.74 then c="1"
    elseif r<.81 and cos(3*(theta+a))>-.78 then c="5"
    elseif r>.91 and cos(30*theta)>.1 then c="3" end
    if abs(r-.88)<.035 and cos(theta-2*a)>.7 then c="7" end
   end
   t[#t+1]=" ";f[#f+1]="7";b[#b+1]=c
  end
  local row=rows[cy+j];local x=cx-2*R
  for k,v in ipairs({t,f,b}) do row[k]=row[k]:sub(1,x-1)..table.concat(v)..row[k]:sub(x+#v) end
 end
end
local function core(cx,now)
 local cy=floor((h+5)/2);local R=math.min(floor((h-16)/2),floor((w-88)/4))
 local size=math.min(34,cx-2*R-5)
 local function node(left,i,num,label,value,live)
  local y=12+floor((i-.5)*(h-16)/num)
  local x=left and 3 or w-size-1
  local col=live and "6" or "b"
  local start=left and x+size or x-1
  local dir=left and 1 or -1
  local len=abs(cx-start)-R
  for j=0,len do
   local yy=floor(y+(cy-y)*j/len+.5)
   put(start+dir*j,yy," ",nil,live and ((j-frame)%12<2 and "6" or "3") or "c")
  end
  box(x,y-1,size,3,"1");box(x,y-1,1,3,col)
  put(x+2,y-1,label:sub(1,size-3),"8","1");put(x+2,y+1,value,col,"1")
 end
 for i=1,6 do local r=zones[i];node(true,i,6,names[i],r and (r.v and power(r.v) or r.err or "METER") or "OFFLINE",r and r.v) end
 local cap=math.min(4,math.max(1,floor((h-16)/3)-2))
 local off=floor(frame/20)%math.max(1,math.ceil(#senders/cap))*cap
 local num=math.min(cap,#senders-off)
 local slots=math.max(num,1)+2
 if num==0 then node(false,1,slots,"ZEUS","WARTE AUF QAE",false) end
 for i=1,num do local r=senders[off+i];node(false,i,slots,"ZEUS #"..r.id.."  "..r.label,r.live and power(r.v) or "OFFLINE",r.live) end
 node(false,slots-1,slots,"AERION / THERMO  "..tc.."/4",tc==4 and rate(th) or "UNVOLLSTAENDIG",tc==4)
 node(false,slots,slots,"AERION / WIND    "..wc.."/4",wc==4 and rate(wi) or "UNVOLLSTAENDIG",wc==4)
 reactor(cx,cy,R)
end
local function draw()
 local now=os.clock();rows={}
 for y=1,h do rows[y]={(" "):rep(w),("7"):rep(w),("0"):rep(w)} end

 sample(now)
 local cx=floor(w/2)
 local pulse=alarms>0 and (frame%8<4 and "c" or "d") or "2"
 box(1,1,w,1,pulse);put(3,1,"Q A E    /    N E X U S    03","7",pulse)
 center(cx,1,tabs[page],"7",pulse);put(w-19,1,link and "RX   /   ONLINE" or "MODEM FEHLT","7",pulse)
 local title={"OLYMP","AERION","ZEUS"}
 local cols={"6","9","5"}
 local values={count==6 and ol,ac==8 and air,n>0 and ze}
 local nums={count,ac,n}
 local limits={6,8,#senders}
 for i=1,3 do
  local x=floor(w*(2*i-1)/6)+1
  local label=title[i].."   /   "..nums[i].." VON "..limits[i]
  if i==3 and n<#senders then label=label.."  TEILSUMME" end
  center(x,3,label,values[i] and cols[i] or "a")
  local v=values[i]
  local num=v and fmt("%.2f",v/1e6) or "--"
  if #num*8>w/3 then center(x,7,num,cols[i]) else big(x,5,num,cols[i]) end
  center(x,10,"MFE/t","8")
 end
 box(3,11,w-4,1,"2")
 if page==1 then core(cx,now)
 elseif page==2 then
  for side=1,2 do
   local x=side==1 and 4 or cx+3
   local labels=side==1 and names or station
   local max={1,1}
   local function get(i) if side==1 then return zones[i] end return flight[ids[i]] end
   local function group(i) return side==2 and i>4 and 2 or 1 end
   for i=1,#labels do
    local r=get(i)
    if valid(r) then max[group(i)]=math.max(max[group(i)],r.v) end
   end
   put(x,12,side==1 and "OLYMP  /  6 ZONEN" or "AERION  /  THERMO + WIND",side==1 and "6" or "9")
   for i,label in ipairs(labels) do
    local y=13+floor((i-1)*(h-17)/#labels)
    local r=get(i)
    local col=side==1 and "6" or i<=4 and "9" or "5"
    put(x,y,label,"f")
    put(x+cx-23,y,valid(r) and rate(r.v) or r and (r.err or "METER") or "OFFLINE",valid(r) and col or "b")
    box(x,y+1,cx-7,1,"2")
    if valid(r) then box(x,y+1,floor((cx-7)*r.v/max[group(i)]),1,col) end
   end
  end
 elseif page==3 then
  for side=1,3 do
   local x=floor((side-1)*w/3)+2
   put(x,13,title[side].."  /  FUNK",cols[side])
   local cap=floor((h-18)/2)
   local off=floor(frame/20)%math.max(1,math.ceil(#senders/cap))*cap
   for i=1,side==1 and 6 or side==2 and 8 or math.min(cap,#senders-off) do
    local r,label
    if side==1 then r=zones[i] label=names[i]
    elseif side==2 then r=flight[ids[i]] label=station[i]
    else r=senders[i+off] label=r.label end
    local y=13+2*i
    put(x,y,label:sub(1,15),"f")
    if r and r.id then put(x+16,y,"#"..r.id,"8");put(x+22,y,fmt("%.1fs",now-r.t):sub(1,6),"8") end
    local live=valid(r) and r.live~=false
    put(x+29,y,live and "OK" or r and (r.err or (r.live==false and "OFFLINE" or "METER")) or "OFFLINE",live and "9" or "b")
   end
  end
 else
  local step=floor((h-16)/3)
  for s=1,3 do
   local idx=({1,3,2})[s]
   local peak=1;local y=12+(s-1)*step
   for _,r in ipairs(hist) do if r[idx] then peak=math.max(peak,r[idx]) end end
   put(4,y,title[s].."   /   120 s   /   SKALA BIS "..power(peak),"8")
   for i,r in ipairs(hist) do
    local x=3+floor((w-6)*(120-#hist+i-1)/120)
    local width=3+floor((w-6)*(120-#hist+i)/120)-x
    if r[idx] then local height=floor((step-4)*r[idx]/peak)
     box(x,y+step-2-height,width,height+1,"2");box(x,y+step-2-height,width,1,cols[s])
    else box(x,y+step-2,width,1,"c") end
   end
  end
 end
 box(1,h-4,w,1,pulse)
 center(cx,h-4,alarms>0 and ("SIGNALWARNUNG   /   "..alarms.."   /   "..warning) or warning~="" and warning or "SYSTEM ONLINE    /    OLYMP   +   AERION   +   ZEUS","7",pulse)
 for i,t in ipairs(tabs) do
  local x=floor((i-1)*w/4)+1;local l=floor(w/4)-1;local b=page==i and "6" or "1"
  box(x,h-2,l,3,b);center(x+l/2,h-1,t,b=="6" and "0" or "7",b)
 end
 flush()
end
local timer=os.startTimer(0)
while true do
 local e,a,b,c=os.pullEvent()
 if e=="timer" and a==timer then
  if frame%12==0 then radio() end
  draw();frame=frame+1;timer=os.startTimer(.25)
 elseif e=="rednet_message" then receive(a,b,c)
 elseif e=="monitor_resize" then setup()
 elseif e=="monitor_touch" and a==peripheral.getName(m) then
  if c>=h-2 then page=math.min(4,math.ceil(b*4/w)) end
 end
end
