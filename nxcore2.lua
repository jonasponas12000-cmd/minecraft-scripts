-- QAE NEXUS 2 | monitor + touch remote. Passive meter receiver.
local hub=23
local remote=os.getComputerID()~=hub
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
 assert(remote and w>=23 and h>=8 or not remote and w>=120 and h>=38,"Monitorwand pruefen")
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
print(remote and "NEXUS 2 / PULT" or "NEXUS 2 / KERN")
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
local function good(n) return type(n)=="number" and n>=0 and n<1e18 end
local function receive(id,d,p)
 if type(d)~="table" then return end
 if remote then
  if id==hub and p==channel.."_ACK" and tabs[d.page] then page=d.page;last=os.clock();alarms=d.alarms or 0 end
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
 if not link then warning="MODEM FEHLT";alarms=alarms+1 end
 if now-started<5 then alarms=0;warning="SYNCHRONISIERUNG" end
 if frame%4==0 then
  hist[#hist+1]={count==6 and ol or false,n>0 and n==#senders and ze or false}
  if #hist>120 then table.remove(hist,1) end
  if link then rednet.broadcast({page=page,alarms=alarms},channel.."_ACK") end
 end
end
local function pad(now)
 local ok=link and now-last<4
 box(1,1,w,1,"2");put(2,1,"NEXUS  /  02","6","2")
 local s=not ok and "KEIN RX" or alarms>0 and "ALARM" or "LINK OK"
 put(w-#s,1,s,not ok and "a" or alarms>0 and "b" or "9","2")
 for i,t in ipairs(tabs) do
  local x=1+(i-1)%2*floor(w/2);local y=2+floor((i-1)/2)*floor((h-1)/2)
  local b=ok and i==page and "6" or "2"
  box(x,y,floor(w/2)-1,floor((h-1)/2)-1,b)
  center(x+floor(w/4),y+floor((h-1)/4)-1,t,b=="6" and "0" or "7",b)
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
 local cap=math.max(1,math.min(6,floor((h-16)/4)))
 local pages=math.max(1,math.ceil(#senders/cap));local off=floor(frame/20)%pages*cap
 local num=math.min(cap,#senders-off)
 if num==0 then node(false,1,1,"ZEUS","WARTE AUF QAE",false) end
 for i=1,num do local r=senders[off+i];node(false,i,num,"#"..r.id.."  "..r.label,r.live and power(r.v) or "OFFLINE",r.live) end
 reactor(cx,cy,R)
end
local function draw()
 local now=os.clock();rows={}
 for y=1,h do rows[y]={(" "):rep(w),("7"):rep(w),("0"):rep(w)} end
 if remote then pad(now);flush();return end
 sample(now)
 local cx=floor(w/2)
 local pulse=alarms>0 and (frame%8<4 and "c" or "d") or "2"
 box(1,1,w,1,pulse);put(3,1,"Q A E    /    N E X U S    02","7",pulse)
 center(cx,1,tabs[page],"7",pulse);put(w-19,1,link and "RX   /   ONLINE" or "MODEM FEHLT","7",pulse)
 for i,x in ipairs({floor(w/4),floor(w*3/4)}) do
  local v,label
  if i==1 then v=count==6 and ol;label="OLYMP   /   "..count.." VON 6 ZONEN"
  else v=n>0 and ze;label="ZEUS   /   "..n.." VON "..#senders.." SENDER"..(n<#senders and "   TEILSUMME" or "") end
  center(x,3,label,"8")
  big(x,5,v and fmt("%.2f",v/1e6):sub(1,7) or "--",i==1 and "6" or "5")
  center(x,10,"MFE/t","8")
 end
 box(3,11,w-4,1,"2")
 if page==1 then core(cx,now)
 elseif page==2 then
  local peak=1
  for _,r in pairs(zones) do if r.v then peak=math.max(peak,r.v) end end
  for i,label in ipairs(names) do
   local y=13+floor((i-1)*(h-17)/6);local r=zones[i]
   put(5,y,label,"f");put(w-25,y,r and (r.v and power(r.v) or r.err or "METER") or "OFFLINE",r and r.v and "6" or "b")
   box(5,y+1,w-10,1,"2")
   if r and r.v then box(5,y+1,floor((w-10)*r.v/peak),1,"6") end
  end
 elseif page==3 then
  for side=1,2 do
   local x=(side-1)*cx+4
   put(x,13,side==1 and "OLYMP   /   ZONE" or "ZEUS   /   QUELLE","6")
   for i=1,side==1 and 6 or math.min(#senders,floor((h-19)/2)) do
    local r=side==1 and zones[i] or nil;if side==2 then r=senders[i] end
    local y=13+2*i
    put(x,y,side==1 and names[i] or r.label,"f")
    if r and r.id then put(x+19,y,"#"..r.id,"8");put(x+29,y,fmt("%.1f s",now-r.t),"8") end
    put(x+40,y,(r and r.v and r.live~=false) and "OK" or r and r.err or "FEHLER",r and r.v and r.live~=false and "9" or "b")
   end
  end
 else
  local step=floor((h-16)/2)
  for s=1,2 do
   local peak=1;local y=12+(s-1)*step
   for _,r in ipairs(hist) do if r[s] then peak=math.max(peak,r[s]) end end
   put(4,y,(s==1 and "OLYMP" or "ZEUS").."   /   120 s   /   SKALA BIS "..power(peak),"8")
   for i,r in ipairs(hist) do
    local x=w-3-#hist+i
    if r[s] then local height=floor((step-4)*r[s]/peak)
     box(x,y+step-2-height,1,height+1,"2");box(x,y+step-2-height,1,1,s==1 and "6" or "5")
    else box(x,y+step-2,1,1,"c") end
   end
  end
 end
 box(1,h-4,w,1,pulse)
 center(cx,h-4,alarms>0 and ("SIGNALWARNUNG   /   "..alarms.."   /   "..warning) or warning~="" and warning or "SYSTEM ONLINE    /    OLYMP UND ZEUS GETRENNT","7",pulse)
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
  if remote and c>1 and link then
   local p=1+(b>floor(w/2) and 1 or 0)+(c>1+floor((h-1)/2) and 2 or 0)
   rednet.send(hub,{page=p},channel)
  elseif not remote and c>=h-2 then page=math.min(4,math.ceil(b*4/w)) end
 end
end
