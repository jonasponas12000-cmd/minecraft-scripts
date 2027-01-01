-- HEPHAISTOS IV | display client for HEPH1. Keep the existing hub.
local a={...}
local install=a[1]=='install'
local page=tonumber(a[install and 2 or 1])
local labels={'MATTER CORE','ME DRIVE','RESOURCE GUARD','MATERIAL FLOW'}
if not labels[page] then print('h4 install 1 / 2 / 3 / 4') return end
local m,modem,w,h

if install then
 local p='startup/hephaistos.lua'
 assert(not fs.exists('startup.lua') and (not fs.exists('startup') or fs.isDir('startup')),'Autostart belegt. h4 '..page..' startet manuell')
 if not fs.exists('startup') then fs.makeDir('startup') end
 if fs.exists(p) then
  local f=assert(fs.open(p,'r'))
  local old=f.readAll()
  f.close()
  assert(old:match('^shell.run%("/h%.lua", "[1-4]"') or old:match('^shell.run%("/h", "[1-4]"') or old:match('^shell.run%("/h[234]%.lua", "[1-4]"') or old:match('^shell.run%("/hephaistos%.lua", "[1-4]"'),'Anderer Autostart. h4 '..page..' startet manuell')
  if not fs.exists('heph-first.bak') then fs.copy(p,'heph-first.bak') end
 end
 local f=assert(fs.open(p,'w'))
 f.writeLine(('shell.run(%q, "%d")'):format('/'..shell.getRunningProgram():gsub('^/',''),page))
 f.close()
end
local ch=48217

local cache={}
local function now()return os.epoch('utc')/1000 end
local function live(i)
 local d=cache[i]
 if d and now()-d.time<8 then return d end
end
local floor,sin,cos,min,max=math.floor,math.sin,math.cos,math.min,math.max
local names={'KOHLE','EISEN','GOLD','ENDERPERLEN','NETHERSTERNE','ROTTEN FLESH'}
local palette={0xf2fbff,0xffbd63,0xf387ff,0x68baff,0x293d68,0x54f4bd,0xff689e,0x121e3a,0x91a7cb,0x24e6fb,0xb496ff,0x3346a0,0x213366,0x7d50ef,0x147da9,0x060b1d}
local target,animate=nil,true
local function connect()
 m=assert((target and peripheral.wrap(target)) or peripheral.find('monitor'),'Monitor fehlt')
 modem=peripheral.find('modem',function(_,v)return v.isWireless() end)
 if modem then modem.open(ch) end
 if m.getTextScale()~=1 and m.getTextScale()~=.5 then m.setTextScale(1) end
 local width,height=m.getSize()
 if width<68 or height<17 then m.setTextScale(.5) elseif width>=140 and height>=36 then m.setTextScale(1) end
 m.setBackgroundColor(colors.black)
 m.clear()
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
 local d=live(0) or {}
 local total=0
 for i=1,10 do if d.cells and d.cells[i] then total=total+1 end end
 rows={}
 for y=1,h do rows[y]={(' '):rep(w),('0'):rep(w),('f'):rep(w)} end
 if w<68 or h<17 then
  put(1,1,'Monitor vergroessern (68 x 17 Zeichen)')
 else
 local big=h>=27
 local top=big and 5 or 4
 local k=h-top-(big and 3 or 2)
 local t=animate and os.clock()%(math.pi*100) or 1.5
 block(1,1,w,3,'7')
 put(2,2,' /// ','f','9') put(8,2,animate and 'HEPH V4' or 'V4 PAUSE','0','7')
 mid(floor(w/2),2,'0'..page..'   /   '..labels[page],'a','7')
 put(16,2,('%02d'):format(floor(t)%60),'9','7')
 put(w-15,2,live(0) and ' + HUB ONLINE ' or ' - KEIN FUNK ',live(0) and '5' or '1','7')
 if page==1 then
  local l=floor(w*.265)
  local left,right=2,w-l
  local a,b=left+floor(l/2),right+floor(l/2)
  local v=d.fe and d.cap and d.cap>0 and d.fe/d.cap
  local y=top+max(3,floor(k*.23))
  local scale=l>=34 and 2 or 1
  atom(l+2,top,w-2*l-2,k,t)
  for _,x in ipairs({left,right}) do box(x,top,l,k,x==left and '9' or 'a') end
  mid(a,top+1,'PIPE  /  ENERGIE','9','7')
  mid(b,top+1,'DRIVE  /  SLOTS','a','7')
  number(a,y,v and (floor(v*100+.5)..'%') or '--',v and '9' or '8',scale)
  number(b,y,d.cells and ('%02d'):format(total) or '--',d.cells and 'a' or '8',scale)
  local line=top+k-2
  if big then
   mid(a,y+6,v and (d.fe..' / '..d.cap..' FE') or 'KEINE DATEN','0','7')
   mid(b,y+6,d.cells and 'VON 10 BELEGT' or 'KEINE DATEN','0','7')
  end
  local unit=floor((l-3)/10)
  local offset=floor((l-unit*10)/2)+1
  for i=1,10 do
   local dx=offset+(i-1)*unit
   local height=big and min(5,k-y+top-10) or min(2,k-9)
   block(left+dx,line-height+1,max(1,unit-1),height,v and v*10>=i and '9' or '4')
   block(right+dx,line-height+1,max(1,unit-1),height,d.cells and d.cells[i] and 'a' or '4')
  end
  if k>=24 then
   mid(a,line-6,'LADESTAND','8','7') mid(b,line-6,'SLOT 01  -  10','8','7')
  end
 elseif page==2 then
  local step=floor((w-2)/5)
  local dy=floor((k-2)/2)
  mid(floor(w/2),top,d.cells and (total..' / 10   SLOTS BELEGT') or 'WARTE AUF DRIVE','9')
  for i=1,10 do
   local x=2+(i-1)%5*step
   local y=top+2+floor((i-1)/5)*dy
   local s=d.cells and d.cells[i]
   local col=s and '9' or '8'
   box(x,y,step-1,dy-1,col)
   put(x+2,y+1,('SLOT %02d'):format(i),col,'7')
   local val=s and s:upper() or (d.cells and 'FREI' or '--')
   if dy>=10 and step>=23 then
    block(x+3,y+3,step-7,3,s and 'b' or '4')
    for j=0,3 do block(x+4+j*2,y+4,1,1,col) end
    block(x+step-7,y+4,2,1,s and '5' or '8')
    mid(x+floor(step/2),y+dy-3,val..(s and s~='ANDERE' and ' MATTER' or ''),'0','7')
   else put(x+2,y+dy-2,val,'0','7') end
  end
 else
  local dx=floor((w-2)/3)
  local dy=floor(k/2)
  for i=1,6 do
   local x=2+((i-1)%3)*dx
   local y=top+floor((i-1)/3)*dy
   local s=live(i)
   local val,col,detail='WARTE AUF FUNK','1','h install sensor '..i..(page==3 and ' back' or '')
   if not s and dy>=12 and dx>=36 then
    put(x+2,y+3,'PC + FUNKMODEM AM FASS','8','7')
    put(x+2,y+4,page==3 and 'SIGNAL HINTEN ANLEGEN' or 'FASS DIREKT AM PC','8','7')
   end
   if s and page==3 then
    if s.signal==nil then val='KEIN EINGANG'
    else val=s.signal and 'FREIGABE' or 'GESPERRT' col=s.signal and '5' or '1' end
    detail='REDSTONE  /  '..(s.signal==nil and '--' or s.signal and 'AN' or 'AUS')
   elseif s then
    val=s.count and (s.count..' ITEMS') or 'FASS FEHLT'
    col=s.foreign and '1' or '9'
    detail=s.foreign and 'FREMDITEM' or (s.delta and ('%+d / ~60s'):format(s.delta) or 'MESSUNG ...')
   end
   box(x,y,dx-2,dy-1,col)
   put(x+2,y+1,('0%d   %s'):format(i,names[i]),'0','7')
   put(x+2,y+floor(dy/2),val,col,'7')
   if dy>=8 then put(x+2,y+dy-3,detail,'8','7') end
   if dy>=10 and page==4 and s and s.count then
    block(x+2,y+dy-2,dx-6,1,'4')
    block(x+2,y+dy-2,min(dx-6,floor((dx-6)*s.count/1728)),1,col)
   end
  end
 end
 local nav=big and 3 or 2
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
 print('V4 > '..labels[p])
 refresh()
end
print('HEPH V4 / 1-4 / P Pause / R Reset')
local function test()
 local ok,err=pcall(function()
  local monitor=assert((target and peripheral.wrap(target)) or peripheral.find('monitor'),'Monitor fehlt')
  monitor.setTextScale(2)
  monitor.setBackgroundColor(colors.blue)
  monitor.setTextColor(colors.white)
  monitor.clear()
  monitor.setCursorPos(2,2)
  monitor.write('HEPH V4 / TEST')
 end)
 if not ok then print(tostring(err)) else sleep(2) end
 online=false
end
test()
refresh()
local timer=os.startTimer(.25)
while true do
 local e,b,x,y,d=os.pullEvent()
 if e=='modem_message' and x==ch and type(d)=='table' and d.id=='HEPH1' and type(d.line)=='number' and d.line>=0 and d.line<=6 then
  d.time=now() cache[d.line]=d
 elseif e=='monitor_touch' then
  target=b
  if not online or peripheral.getName(m)~=b then online=false refresh() end
  if online then
  print('Touch '..x..' / '..y)
  if y>h-math.max(4,math.ceil(h*.17)) then selectPage(math.ceil(4*x/w))
  elseif page==1 and x>w*.72 then selectPage(2)
  else selectPage(page%4+1) end
   end
 elseif e=='char' then
  if b=='p' then animate=not animate refresh()
  elseif b=='r' then test() refresh() timer=os.startTimer(.25)
  else selectPage(tonumber(b)) end
 elseif e=='monitor_resize' or e=='peripheral' or e=='peripheral_detach' then
  online=false nextFrame=0
 end
 if os.clock()>=nextFrame then refresh() end
 if e=='timer' and b==timer then timer=os.startTimer(.25) end
end
