-- EREBOS II / CC:Tweaked
local args={...}
local install=args[1]=='install'
local n=install and 2 or 1
local role=args[n] or '1'
local side=args[n+1] or 'bottom'
local page=tonumber(role)
local labels={'KERN','ANTIMATERIE','SCRAP','ENERGIE'}
local roles={am=1,scrap=2,box=3,fe=4}
local channel=48193
if not labels[page] then print('e2 install 1-4') return end
if install then
 local p='/startup/erebos.lua'
 assert(not fs.exists('/startup.lua') and (not fs.exists('/startup') or fs.isDir('/startup')),'Autostart belegt. Ohne install starten.')
 if not fs.exists('/startup') then fs.makeDir('/startup') end
 if fs.exists(p) then
  local f=assert(fs.open(p,'r')) local mark=f.readLine() f.close()
  assert(mark=='-- EREBOS','Fremder Autostart')
 end
 local f=assert(fs.open(p,'w'))
 f.writeLine('-- EREBOS')
 f.writeLine(('shell.run(%q,%q,%q)'):format('/'..shell.getRunningProgram():gsub('^/',''),role,side))
 f.close()
end
local function radio()return peripheral.find('modem',function(_,v)return v.isWireless() end)end
local cache,history={},{{},{},{},{}}
local function now()return os.epoch('utc')/1000 end
local function live(i)
 local d=cache[i]
 if d and now()-d.time<8 then return d.v,d.cap end
end
local lastRise,window=0,1
local spans={60,300,3600}
local function receive(d)
 if type(d)~='table' or d.id~='ERE1' or type(d.v)~='number' then return end
 local i=roles[d.role]
 if not i or d.v~=d.v or d.v<0 or d.v>1e18 or (i==4 and (type(d.cap)~='number' or not (d.cap>0))) then return end
 local t=now()
 local old=live(i)
 if not old or t<cache[i].time then history[i]={} old=nil end
 if i==1 and (not old or d.v>old) then lastRise=t end
 local a=history[i]
 local s={v=d.v,time=t,cap=d.cap}
 cache[i]=s
 if #a>0 and t-a[#a].time<.5 then return end
 a[#a+1]=s
 while #a>1 and t-a[2].time>=3600 do table.remove(a,1) end
end
local function rate(i,seconds)
 if not live(i) then return end
 local a,s=history[i],cache[i]
 for j=#a,1,-1 do
  local dt=s.time-a[j].time
  if dt>=seconds then return (s.v-a[j].v)*seconds/dt end
 end
end
local m,modem,w,h
local floor,sin,cos,min,max=math.floor,math.sin,math.cos,math.min,math.max
local palette={0xfff7e9,0xffaa44,0xef82fc,0xff6d31,0x54202e,0x61e5b0,0xff6774,0x23131e,0xc098a3,0xff4537,0xc495ff,0x771837,0x49132d,0xc42637,0xad461d,0x0c070f}
local target,animate=nil,true
local zoom=.5
local function connect()
 m=assert(peripheral.find('monitor'),'Monitor fehlt')
 modem=radio()
 if modem then modem.open(channel) end
 m.setTextScale(zoom) m.setBackgroundColor(colors.black) m.clear()
 for i,v in ipairs(palette) do m.setPaletteColor(2^(i-1),v) end
 w,h=m.getSize()
end
local rows,prev={},{}
local function put(x,y,s,fg,bg)
 x,y=floor(x),floor(y)
 if x<1 or x>w or not rows[y] then return end
 s=tostring(s):sub(1,w-x+1)
 local r=rows[y]
 for j,v in ipairs({s,(fg or '0'):rep(#s),(bg or 'f'):rep(#s)}) do
  r[j]=r[j]:sub(1,x-1)..v..r[j]:sub(x+#s)
 end
end
local function mid(x,y,s,f,b)put(x-floor(#s/2),y,s,f,b)end
local function block(x,y,l,k,b)
 for j=0,k-1 do put(x,y+j,(' '):rep(max(0,l)),nil,b) end
end
local glyph={'75557','26227','71747','71717','55711','74717','74757','71111','75757','75717'}
local function number(cx,y,s,col,scale,b)
 local x=floor(cx-(#s*4-1)*scale/2+.5)
 for i=1,#s do
  local z=s:sub(i,i)
  local mask=z=='%' and '51245' or z=='-' and '00700' or glyph[tonumber(z)+1]
  for j=1,5 do for k=0,2 do
   if floor(tonumber(mask:sub(j,j))/2^(2-k))%2==1 then block(x+k*scale,y+j-1,scale,1,col) end
  end end
  x=x+4*scale
 end
end
local function box(x,y,l,k,col)
 block(x,y,l,k,'7') block(x,y,1,k,col)
 block(x+1,y,l-1,1,'4') block(x+1,y,min(l-1,6),1,col)
end
-- 2x3 pixels per glyph. Each sextant uses the dominant background and one highlight.
local function atom(x,y,l,k,t)
 local W,H=l*2,k*3
 local pix={}
 for i=1,H do pix[i]={} end
 local function dot(u,v,col)
  local i,j=floor(W/2+u+.5),floor(H/2+v+.5)
  if i>0 and i<=W and pix[j] then pix[j][i]=col end
 end
 local R=min(W*.35,H*.465)
 local function arc(r,a,b,col)
  for q=a,b,.65/r do dot(cos(q)*r,sin(q)*r,col) end
 end
 for i=1,85 do dot((i*73%197/197-.5)*W,(i*41%113/113-.5)*H,i%6==0 and '8' or '4') end
 for i=0,59 do
  local q=i*math.pi/30
  local r=R*(i%5==0 and 1 or .96)
  dot(r*cos(q),r*sin(q),i%5==0 and 'a' or '4')
 end
 for j=0,2 do
  local a=t*.3+j*2.094
  arc(.83*R,a,a+1.6,'4') arc(.83*R,a,a+.48,'d')
  arc(.58*R,-a,-a+1.7,'b')
 end
 local function orbit(front)
  for j=1,3 do
   local angle=(j-2)*.94-.22+.12*sin(t*.4)
   local ca,sa=cos(angle),sin(angle)
   local function pos(q)
    local u,v=R*1.04*cos(q),R*.36*sin(q)
    return u*ca-v*sa,u*sa+v*ca
   end
   local col=({'9','a','2'})[j]
   local a=front and 0 or math.pi
   for q=a,a+math.pi,.6/R do
    local u,v=pos(q)
    dot(u,v,front and col or (j==1 and 'e' or 'd'))
   end
   local q=t*(.84+j*.14)+j*2.09
   for i=10,0,-1 do
    local phi=q-i*.033
    if (sin(phi)>=0)==front then
     local u,v=pos(phi)
     dot(u,v,i<4 and '0' or col)
     if i==0 then
      for dx=-2,2 do for dy=-2,2 do
       local d=dx*dx+dy*dy
       if d<=5 then dot(u+dx,v+dy,d<2 and '0' or col) end
      end end
     end
    end
   end
  end
 end
 orbit(false)
 local r=R*(.31+.012*sin(t*2))
 for j=-floor(r*1.65),floor(r*1.65) do for i=-floor(r*1.65),floor(r*1.65) do
  local d=(i*i+j*j)/(r*r)
  if d<1 then
   local light=math.sqrt(1-d)-.28*(i+j)/r+.065*sin(i*.7+t+j*.35)
   dot(i,j,d>.88 and '9' or light>.94 and '0' or light>.79 and '9' or light>.58 and '3' or light>.34 and 'd' or 'b')
  elseif d<2.6 and (i*3+j*7)%7<3-d then dot(i,j,'b') end
 end end
 orbit(true)
   local bits,f,b
   local function add(v,n)
    v=v or 'f'
    if v~=b then
     bits=bits+n
     if not f or v=='0' or f=='4' then f=v end
    end
   end
 for j=1,k do
  local text,fg,bg={},{},{}
  local p,q,r=pix[j*3-2],pix[j*3-1],pix[j*3]
  for i=1,l do
   local a=i*2
   b=r[a] or 'f'
   bits,f=0,nil
   add(p[a-1],1) add(p[a],2) add(q[a-1],4) add(q[a],8) add(r[a-1],16)
   text[i]=bits==0 and ' ' or string.char(128+bits)
   fg[i]=f or b bg[i]=b
  end
  local line=rows[y+j-1]
  for z,v in ipairs({text,fg,bg}) do line[z]=line[z]:sub(1,x-1)..table.concat(v)..line[z]:sub(x+l) end
 end
end
local function fmt(v,sign)
 if not v then return '--' end
 if math.abs(v)<.5 then return '0' end
 return (sign and '%+.0f' or '%.0f'):format(v)
end
local function chart(x,y,l,k,i,col)
 if k<3 or not live(i) then return end
 local a=history[i]
 local span=spans[window]
 local t=cache[i].time
 local first=#a
 while first>1 and a[first].time>t-span do first=first-1 end
 local lo,hi=a[first].v,a[first].v
 for j=first,#a do lo=min(lo,a[j].v) hi=max(hi,a[j].v) end
 local left=x+min(floor(l*.3),max(5,#fmt(hi)+1))
 local len=l-(left-x)
 put(x,y,fmt(hi),'8','7')
 if hi~=lo then put(x,y+k-1,fmt(lo),'8','7') end
 local j=first
 local last
 for u=0,len-1 do
  local time=t-span+span*u/(len-1)
  while j<#a and a[j+1].time<=time do j=j+1 end
  if u%8==0 then block(left+u,y,1,k,'4') end
  if time>=a[first].time then
   local r=hi==lo and .5 or (a[j].v-lo)/(hi-lo)
   local z=y+k-1-floor(r*(k-1)+.5)
   block(left+u,z,1,y+k-z,'c')
   block(left+u,min(last or z,z),1,1+math.abs((last or z)-z),col)
   if u==len-1 then block(left+u,z,1,1,'0') end
   last=z
  end
 end
end
local function draw()
 rows={}
 for y=1,h do rows[y]={(' '):rep(w),('0'):rep(w),('f'):rep(w)} end
 if w<68 or h<20 then put(1,1,'Monitor vergroessern / 68 x 20') else
 local top,k=4,h-8
 local count=0
 for i=1,4 do if live(i) then count=count+1 end end
 block(1,1,w,2,'7')
 put(2,2,' / EREBOS II ','0','d')
 mid(floor(w/2),2,'0'..page..'   /   '..labels[page],'1','7')
 put(w-15,2,modem and ('FUNK    '..count..' / 4') or 'KEIN MODEM',count==4 and '5' or '1','7')
 local minute,hour=rate(1,60),rate(1,3600)
 local status='AM NETTO   '..fmt(minute,true)..' / MIN'
 local back='7'
 if not live(1) then status='AM  /  KEIN FUNK' back='b'
 elseif cache[1].time-lastRise>=120 then status='ALARM  /  KEIN AM-ZUWACHS SEIT '..floor(cache[1].time-lastRise)..' s' back='d'
 elseif not minute then status='AM  /  MESSUNG LAEUFT' end
 block(1,h-3,w,1,back)
 mid(floor(w/2),h-3,status,'0',back)
 if w>=90 then put(w-21,h-3,'KURVE  '..floor(spans[window]/60)..' MIN  >','0',back) end
 local function panel(x,l,i,name,col)
  local v,cap=live(i)
  local cx=x+floor(l/2)
  box(x,top,l,k,col)
  mid(cx,top+1,name,col,'7')
  local val=i==4 and v and (floor(100*v/cap)..'%') or fmt(v)
  local sc=min(2,floor((l-3)/(4*#val)))
  if sc>0 then number(cx,top+3,val,v and col or '8',sc) else mid(cx,top+5,val,col,'7') end
  local msg='KEIN FUNK'
  if v then
   if i==4 then msg=fmt(v)..' FE'
   elseif i==1 then msg=fmt(minute,true)..' / MIN'
   else msg='IM CRAFTER' end
  end
  mid(cx,top+9,msg,'0','7')
  if k>=15 then chart(x+2,top+11,l-4,k-12,i,col) end
 end
 if page==1 then
  local l=floor(w*.27)
  atom(l+2,top,w-2*l-2,k,animate and os.clock()%600 or 0)
  panel(2,l,1,'ANTIMATERIE','a') panel(w-l,l,4,'CRAFTER FE','1')
 elseif page==3 then
  local l=floor((w-3)/2)
  panel(2,l,2,'SCRAP / CRAFTER','1') panel(w-l,l,3,'BOXEN / CRAFTER','9')
 else
  local l=floor(w*.50)
  if page==2 then panel(2,l,1,'AM / BESTAND','a')
  else panel(2,l,4,'FE / CRAFTER','1') end
  local x=l+3
  local len=w-x
  box(x,top,len,k,'9')
  mid(x+floor(len/2),top+1,page==2 and 'ANTIMATERIE / NETTO' or 'SENSOREN / BESTAND','1','7')
  local names={'ANTIMATERIE','SCRAP','SCRAPBOXEN','FE'}
  local stats={'LETZTE MIN','PROGNOSE/H','LETZTE 60 MIN','OHNE PLUS'}
  local vals={fmt(minute,true),fmt(minute and minute*60,true),fmt(hour,true),live(1) and (floor(cache[1].time-lastRise)..' s') or '--'}
  for i=1,4 do
   local y=top+3+floor((i-1)*(k-3)/4)
   local v=live(i)
   local s=page==2 and vals[i] or (v and fmt(v) or 'OFFLINE')
   local col=(s=='--' or s=='OFFLINE') and '8' or s:sub(1,1)=='-' and '6' or '5'
   put(x+2,y,page==2 and stats[i] or names[i],'0','7')
   put(x+len-2-#s,y,s,col,'7')
   if k>=20 then
    block(x+2,y+2,len-4,1,'4')
    if page==4 and v then block(x+2,y+2,max(1,floor((len-4)*(1-(now()-cache[i].time)/8))),1,'5')
    elseif page==2 then
     local sub={'Nettoaenderung','Aus letzter Minute','Gemessener Saldo','Alarm ab 120 s'}
     put(x+2,y+1,sub[i],'8','7')
    end
   end
  end
 end
 local nav=3
 for i,label in ipairs(labels) do
  local x=1+floor((i-1)*w/4)
  local l=floor(i*w/4)-x+1
  local bg=i==page and 'd' or '7'
  block(x,h-nav+1,l,nav,bg)
  mid(x+floor(l/2),h-nav+2,label,i==page and '0' or '8',bg)
 end
 end
 for y,r in ipairs(rows) do
  local key=table.concat(r)
  if prev[y]~=key then m.setCursorPos(1,y) m.blit(r[1],r[2],r[3]) prev[y]=key end
 end
end
local online=false
local nextFrame=0
local function render()
 if not online then connect() prev={} online=true end
 draw()
end
local function refresh()
 local ok,err=pcall(render)
 if not ok then
  online=false
  print('Anzeige / '..tostring(err))
 end
 nextFrame=os.clock()+(not ok and 2 or page==1 and animate and .5 or 1)
end
local function selectPage(p)
 if not labels[p] then return end
 page=p prev={}
 print('EREBOS > '..labels[p])
 refresh()
end
print('EREBOS  1-4  P Pause  R Refresh')
refresh()
local timer=os.startTimer(.25)
while true do
 local e,b,x,y,d=os.pullEvent()
 if e=='modem_message' and x==channel then receive(d)
 elseif e=='monitor_touch' and online and b==peripheral.getName(m) then
  if y>h-3 then selectPage(math.ceil(4*x/w))
  elseif y==h-3 or page~=1 then window=window%3+1 refresh()
  elseif page==1 then animate=not animate refresh() end
 elseif e=='char' then
  if b=='p' then animate=not animate refresh()
  elseif b=='r' then online=false refresh()
  else selectPage(tonumber(b)) end
 elseif e=='monitor_resize' or e=='peripheral' or e=='peripheral_detach' then online=false nextFrame=0 end
 if os.clock()>=nextFrame then refresh() end
 if e=='timer' and b==timer then timer=os.startTimer(.25) end
end
