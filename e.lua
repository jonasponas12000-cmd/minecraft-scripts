-- EREBOS / CC:Tweaked
local args={...}
local install=args[1]=='install'
local n=install and 2 or 1
local role=args[n] or '1'
local side=args[n+1] or 'bottom'
local page=tonumber(role)
local labels={'KERN','ANTIMATERIE','SCRAP','ENERGIE'}
local roles={am=1,scrap=2,box=3,fe=4}
local channel=48193
if not labels[page] and not roles[role] then print('e install 1-4 | am / scrap / box / fe [side]') return end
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
if roles[role] then
 local function read()
  local device=assert(peripheral.wrap(side),'Kein Geraet an '..side)
  local v,cap=0,nil
  if role=='fe' then
   assert(device.getEnergy and device.getEnergyCapacity,'FE nicht lesbar')
   v,cap=device.getEnergy(),device.getEnergyCapacity()
  else
   assert(device.list,'Inventar nicht lesbar')
   for _,item in pairs(device.list()) do
    if role~='box' or item.name=='ftbic:scrap_box' then v=v+item.count end
   end
  end
  assert(radio(),'Funkmodem fehlt').transmit(channel,channel,{id='ERE1',role=role,v=v,cap=cap})
  return role..' / '..v
 end
 while true do
  local ok,s=pcall(read)
  term.clear() term.setCursorPos(1,1) print('EREBOS / '..side) print(s) sleep(2)
 end
end
local cache,history={},{{},{},{},{}}
local function now()return os.epoch('utc')/1000 end
local function live(i)
 local d=cache[i]
 if d and now()-d.time<8 then return d.v,d.cap end
end
local function receive(d)
 if type(d)~='table' or d.id~='ERE1' or type(d.v)~='number' then return end
 local i=roles[d.role]
 if not i or (i==4 and (type(d.cap)~='number' or d.cap<=0)) then return end
 if not live(i) then history[i]={} end
 local a=history[i]
 d.time=now() cache[i]=d
 a[#a+1]=d
 while #a>64 or (#a>1 and d.time-a[2].time>=60) do table.remove(a,1) end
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
local function draw()
 rows={}
 for y=1,h do rows[y]={(' '):rep(w),('0'):rep(w),('f'):rep(w)} end
 if w<68 or h<19 then put(1,1,'Monitor zu klein / 68 x 19 Zeichen') else
 local top,k=5,h-8
 local t=animate and os.clock()%600 or 0
 local online=0
 for i=1,4 do if live(i) then online=online+1 end end
 block(1,1,w,3,'7') put(2,2,' /// ','0','d') put(8,2,'EREBOS','0','7')
 mid(floor(w/2),2,'0'..page..'   /   '..labels[page],'1','7')
 put(w-15,2,modem and ('FUNK    '..online..' / 4') or 'KEIN MODEM',online>0 and '5' or '1','7')
 local function panel(x,l,i,name,col)
  local v,cap=live(i)
  local cx=x+floor(l/2)
  box(x,top,l,k,col)
  mid(cx,top+2,name,col,'7')
  local value=v and (i==4 and (floor(100*v/cap)..'%') or ('%.0f'):format(v)) or '--'
  local sc=min(2,floor((l-3)/(4*#value)))
  local y=top+max(4,floor(k*.24))
  if sc>0 then number(cx,y,value,v and col or '8',sc) else mid(cx,y+2,value,col,'7') end
  if k>=13 then mid(cx,y+6,v and (i==4 and 'FE PUFFER' or 'BESTAND') or 'KEIN SIGNAL','8','7') end
  if k>=17 then
   local a=history[i]
   local msg='SENSOR '..({'AM','SCRAP','BOX','FE'})[i]
   if v then
    msg=i==4 and ('%.0f FE'):format(v) or 'MESSUNG ...'
    if i~=4 and a[1] and cache[i].time-a[1].time>=60 then msg=('%+.0f / MIN'):format((v-a[1].v)*60/(cache[i].time-a[1].time)) end
   end
   mid(cx,top+k-2,msg,'0','7')
   local base=top+k-4
   block(x+2,base,l-4,1,'4')
   if v and i==4 then block(x+2,base,min(l-4,floor((l-4)*v/cap)),1,col)
   elseif v then
    local low,high=v,v
    for _,q in ipairs(a) do low=min(low,q.v) high=max(high,q.v) end
    for u=0,l-5 do
     local sample=a[1+floor(u*(#a-1)/(l-5))]
     local ht=1+floor((k-17)*(sample.v-low)/max(1,high-low))
     block(x+2+u,base-ht+1,1,ht,col)
    end
   end
  end
 end
 if page==1 then
  local l=floor(w*.27)
  atom(l+2,top,w-2*l-2,k,t)
  panel(2,l,1,'ANTIMATERIE','a') panel(w-l,l,4,'ENERGIE','1')
 elseif page==3 then
  local l=floor((w-3)/2)
  panel(2,l,2,'SCRAP / DRAWER','1') panel(w-l,l,3,'BOXEN / CRAFTER','9')
 else
  local l=floor(w*.49)
  if page==2 then panel(2,l,1,'ANTIMATERIE / NETTO','a')
  else panel(2,l,4,'FE / MESSPUNKT','1') end
  local x=l+3
  local len=w-x
  box(x,top,len,k,'9')
  mid(x+floor(len/2),top+1,page==2 and 'FUNK / LETZTER EMPFANG' or 'SENSOREN / BESTAND','1','7')
  for i,name in ipairs({'ANTIMATERIE','SCRAP','SCRAPBOXEN','FE'}) do
   local y=top+3+floor((i-1)*(k-3)/4)
   local v=live(i)
   local s=v and (page==2 and (floor(now()-cache[i].time)..' s') or ('%.0f'):format(v)) or 'OFFLINE'
   put(x+2,y,name,'0','7') put(x+len-2-#s,y,s,v and '5' or '8','7')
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
  elseif page==1 then animate=not animate refresh() end
 elseif e=='char' then
  if b=='p' then animate=not animate refresh()
  elseif b=='r' then online=false refresh()
  else selectPage(tonumber(b)) end
 elseif e=='monitor_resize' or e=='peripheral' or e=='peripheral_detach' then online=false nextFrame=0 end
 if os.clock()>=nextFrame then refresh() end
 if e=='timer' and b==timer then timer=os.startTimer(.25) end
end
