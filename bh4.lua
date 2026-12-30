-- QAE / Black Hole V4. Run next to the original /startup (do not replace it).
-- The original program runs in a hidden window for stock decoding and alarms.
local m=assert(peripheral.wrap("right"),"Monitor rechts fehlt")
local speaker=peripheral.wrap("bottom")
assert(m.isColor and m.isColor(),"Advanced Monitor rechts erforderlich")
local f=assert(fs.open("startup","r"),"Original /startup fehlt")
local src=f.readAll()
f.close()
assert(not src:find("QAE / Black Hole V4",1,true),"Original startup wiederherstellen")
m.setTextScale(0.5)
local w,h=m.getSize()
assert(w>=30 and h>=23,"Monitor zu klein: mindestens 30 x 23 Zeichen")
local old=window.create(m,1,1,w,h,false)
old.setTextScale=function() end
old.getTextScale=function() return 0.5 end
local muted=false
local proxy={}
if speaker then
  for k,v in pairs(speaker) do
    local fn=v
    if k=="playSound" or k=="playNote" or k=="playAudio" then
      proxy[k]=function(...) if muted then return true end return fn(...) end
    else proxy[k]=fn end
  end
end
local api=setmetatable({},{__index=peripheral})
function api.wrap(side)
  if side=="right" then return old end
  if side=="bottom" and speaker then return proxy end
  return peripheral.wrap(side)
end
local env=setmetatable({peripheral=api},{__index=_ENV or _G})
local run=assert(load(src,"@startup","t",env))
-- Keep the old touch target from reacting behind the new controls.
local function legacy()
  local co=coroutine.create(run)
  local ok,filter=coroutine.resume(co)
  while true do
    if not ok then error(tostring(filter),0) end
    if coroutine.status(co)=="dead" then error("Original startup beendet") end
    local e=table.pack(os.pullEventRaw())
    if e[1]~="monitor_touch" and (not filter or filter==e[1] or e[1]=="terminate") then
      ok,filter=coroutine.resume(co,table.unpack(e,1,e.n))
    end
  end
end
local begin=os.clock()
local last,zero,rate,total,peak,sum,count=nil,nil,0,0,0,0,0
local history={}
local function receive()
  while true do
    local id,d=rednet.receive("QAE_BLACKHOLE")
    if id==13 and type(d)=="table" and type(d.rate)=="number" then
      local now=os.clock()
      if not last or now-last>5 then zero=nil end
      last=now
      rate=d.rate
      total=tonumber(d.total) or 0
      peak=math.max(peak,rate)
      sum=sum+rate
      count=count+1
      if rate>0 then zero=nil else zero=zero or now end
      history[#history+1]=rate
      if #history>w-2 then table.remove(history,1) end
    end
  end
end
local function stockInfo()
  local label,link="",false
  local flags={}
  for y=1,h do
    local s=old.getLine(y):upper()
    if s:find("COBBLESTONE",1,true) and y<h then
      label=old.getLine(y+1):match("^%s*(.-)%s*$"):upper()
    end
    local threshold=s:match("(%d+)K%s+")
    if threshold and (s:find("WARNING") or s:find("CRITICAL") or s:find("EMERGENCY")) then
      flags[threshold]=s:find("CLEAR",1,true) and "clear" or (s:find("ACTIVE") or s:find("TRIGGERED")) and "active" or nil
    end
    if s:match("STOCK%s+LINK") then link=s:find("ONLINE",1,true)~=nil end
  end
  if not link then return 0,"SIGNAL FEHLT",false end
  if flags["15"]=="active" or label:find("EMER") or label:find("BELOW 15") or label:find("< 15") then return 1,"< 15K  NOTFALL",true end
  if flags["50"]=="active" or label:find("CRIT") or label:find("BELOW 50") or label:find("< 50") then return 2,"< 50K  KRITISCH",true end
  if flags["75"]=="active" or label:find("WARN") or label:find("BELOW 75") or label:find("< 75") then return 3,"< 75K  WARNUNG",true end
  if label:find("FULL") or label:find("OVER 80") or label:find("> 80") then return 5,"> 80K  VOLL",true end
  if label=="" or label:find("UNKNOWN") or label:find("OFFLINE") then return 0,"UNBEKANNT",true end
  -- Keep nonstandard descriptions visible rather than invent a count.
  if label:find("75") and label:find("80") or label:find("STABLE") or label:find("NORMAL") or label:find("SAFE") or label:find("OK") then
    return 4,label,true
  end
  return 0,label,true
end
local floor,sin,cos,sqrt=math.floor,math.sin,math.cos,math.sqrt
local rows,cache={},{}
local function put(x,y,s,c,b)
  if y<1 or y>h or x>w or x<1 then return end
  local r=rows[y]
  s=s:sub(1,w-x+1)
  local n=#s
  for i,t in ipairs({s,string.rep(c or "0",n),string.rep(b or "f",n)}) do
    r[i]=r[i]:sub(1,x-1)..t..r[i]:sub(x+n)
  end
end
local function box(x,y,a,d,b)
  for j=y,y+d-1 do put(x,j,string.rep(" ",a),"0",b) end
end
local function mid(x,y,a,s,c,b)
  s=s:sub(1,a)
  put(x+floor((a-#s)/2),y,s,c,b)
end
local function flush()
  for y,r in ipairs(rows) do
    local key=table.concat(r)
    if cache[y]~=key then
      m.setCursorPos(1,y)
      m.blit(r[1],r[2],r[3])
      cache[y]=key
    end
  end
end
-- Inclined disk with a lens arc behind the central shadow.
local function hole(aw,ah,t,danger,live)
  local radius=math.min(aw*2/4.55,ah*3/3.05)
  local hot=danger and "e" or "1"
  local light=danger and "1" or "4"
  local pixels={}
  for y=1,ah*3 do
    local row={}
    pixels[y]=row
    for x=1,aw*2 do
      local u=(x-0.5-aw)/radius
      local v=(y-0.5-ah*1.5)/radius+u*0.19
      local r=sqrt(u*u+v*v)
      local disk=sqrt(u*u+v*v*18)
      local c="f"
      local wave=sin(17*disk+t*2+u*3)+cos(u*5+t*3)
      if (x*37+y*97+x*y*17)%137==1 then c="8" end
      if r>0.71 and r<1.17 then c="b" end
      if r>0.68 and r<0.92 then c=hot end
      if r>0.63 and r<=0.74 then c=light end
      if r<=0.63 then c="f" end
      if disk<2.1 and disk>0.64 and (v>0 or r>0.76) then
        c=wave>1 and "0" or wave>0 and light or wave> -1 and hot or "c"
        if disk>1.8 and wave<0.4 then c="f" end
      end
      if math.abs(v)<0.058 and math.abs(u)>0.64 and math.abs(u)<2.05 then c="0" end
      if not live and c~="f" then c="7" end
      row[x]=c
    end
  end
  if live then
    for k=1,13 do
      local a=t*0.9+k*2.4
      local d=(2.25-((t*0.32+k*0.23)%1)*1.38)*radius
      local x=floor(aw+cos(a)*d+1)
      local y=floor(ah*1.5+(sin(a)*0.46-cos(a)*0.19)*d+1)
      if pixels[y] and x>=1 and x<=aw*2 then pixels[y][x]="0" end
    end
  end
  for j=1,ah do
    for i=1,aw do
      local p,cnt={},{}
      for k=0,5 do
        local c=pixels[j*3-2+floor(k/2)][i*2-1+k%2]
        p[k+1]=c
        cnt[c]=(cnt[c] or 0)+1
      end
      local bg=p[6]
      local fg,n=bg,0
      for k=1,5 do
        local c=p[k]
        if c~=bg and cnt[c]>n then fg,n=c,cnt[c] end
      end
      local mask=0
      for k=1,5 do if p[k]~=bg then mask=mask+2^(k-1) end end
      put(i,j+2,mask==0 and " " or string.char(128+mask),fg,bg)
    end
  end
end
local bw=math.min(16,floor(w*0.39))
local bx=w-bw+1
local function touch()
  while true do
    local _,side,x,y=os.pullEvent("monitor_touch")
    if side=="right" and x>=bx and y>=h-4 and y<=h then
      muted=not muted
      if muted and speaker and speaker.stop then pcall(speaker.stop) end
    end
  end
end
local function fmt(n)
  if n>=1e9 then return string.format("%.2f G",n/1e9) end
  if n>=1e6 then return string.format("%.3f M",n/1e6) end
  if n>=1e3 then return string.format("%.1f k",n/1e3) end
  return string.format("%.0f ",n)
end
local lastBeep=-100
local function render()
  local now=os.clock()
  local live=last and now-last<=5
  local stall=live and zero and now-zero>=15
  local stage,label,stock=stockInfo()
  local fault=not live or not stock or stage==0 or stall
  local danger=fault or stage<=2
  if fault and now-begin>6 and now-lastBeep>20 and speaker and not muted then
    pcall(speaker.playSound,"minecraft:block.note_block.chime",0.32,0.8)
    lastBeep=now
  end
  for j=1,h do rows[j]={string.rep(" ",w),string.rep("0",w),string.rep("f",w)} end
  box(1,1,w,1,"9")
  put(2,1,"QAE / BLACK HOLE","0","9")
  put(w-6,1,"V4  13","0","9")
  local ah=math.min(18,math.max(8,h-19))
  local aw=math.floor(w*0.54)
  local tw=w-aw
  local x=aw+1
  hole(aw,ah,now,danger,live)
  local function line(y,s,c) mid(x,y+2,tw,s,c) end
  line(1,"ENERGIE","3")
  line(3,live and fmt(rate).."FE/t" or "OFFLINE",live and "5" or "e")
  line(5,"PEAK","8")
  line(6,fmt(peak).."FE/t","4")
  line(7,"AVG "..fmt(sum/math.max(1,count)).."FE/t","0")
  if ah>=10 then line(9,"TOTAL","8");line(10,fmt(total).."FE","0") end
  if ah>=13 then line(12,stall and "KEIN STROM" or live and "LINK OK" or "KEIN SIGNAL",danger and "1" or "5") end
  local top=ah+3
  local barY=h-10
  local gh=barY-top
  if gh>0 then
    for i=1,w-2 do
      local v=history[#history-(w-2)+i]
      local n=v and math.max(0,math.min(gh,floor(v*gh/math.max(1,peak)+0.5))) or 0
      if n>0 then box(i+1,barY-n,1,n,"9");put(i+1,barY-n," ","0","3") end
    end
  end
  box(1,barY,w,1,"7")
  put(2,barY,"COBBLESTONE","0","7")
  local cc=({[0]="8","e","1","4","d","5"})[stage]
  if stage>0 and stage<=2 and floor(now*2)%2==0 then cc="0" end
  put(math.max(14,w-#label),barY,label,cc,"7")
  local shades={"e","1","4","d","5"}
  for k=1,5 do
    local a=2+floor((k-1)*(w-1)/5)
    local z=2+floor(k*(w-1)/5)-2
    box(a,barY+2,z-a+1,1,k<=stage and shades[k] or "7")
  end
  mid(1,barY+3,w,"15K    50K    75K    80K","8")
  for i=2,w-3 do
    local n=(i-floor(now*4))%7
    if stock and stage>0 and n<3 then put(i,barY+4," ","0",n==1 and "7" or "8") end
  end
  put(2,barY+5,string.rep("=",w-2),"9")
  put(2,h-4,live and "ENERGIE  ONLINE" or "ENERGIE  OFFLINE",live and "5" or "e")
  put(2,h-3,stock and "LAGER    ONLINE" or "LAGER    OFFLINE",stock and "5" or "e")
  local warning=not live and "ENERGIE FEHLT" or not stock and "LAGER FEHLT" or stall and "PRODUKTION 0" or stage==0 and "STATUS PRUEFEN" or stage==1 and "NOTFALL" or stage==2 and "KRITISCH" or stage==3 and "WARNUNG" or "SYSTEM OK"
  put(2,h-1,warning,danger and "e" or stage==3 and "4" or "5")
  put(2,h,not speaker and "KEIN SPEAKER" or muted and "ALARM STUMM" or "ALARM SCHARF",speaker and (muted and "1" or "3") or "e")
  local bg=muted and "e" or "d"
  box(bx,h-4,bw,5,bg)
  local ix=bx+floor((bw-8)/2)
  box(ix,h-3,2,1,"0")
  box(ix+2,h-4,1,3,"0")
  if muted then
    put(ix+5,h-3,"X","0",bg)
  else
    put(ix+4,h-3,")","0",bg)
    if floor(now*2)%2==0 then
      put(ix+6,h-4,string.char(150),"0",bg)
      put(ix+7,h-3,"|","0",bg)
      put(ix+6,h-2,string.char(149),"0",bg)
    end
  end
  mid(bx,h-1,bw,muted and "TON AN" or "TON AUS","0",bg)
  flush()
end
local function display()
  while true do render();sleep(0.25) end
end
print("QAE V4 | Sender 13 | Ctrl+T: Ende")
print("Zurueck zum Original: reboot")
parallel.waitForAny(legacy,receive,touch,display)
