-- EREBOS / Crafter sensor
local cmd,arg,mode=...
local install=cmd=='install'
local side=(install and (arg or 'left') or cmd) or 'left'
local useFE=(install and (mode or 'auto') or arg)~='nofe'
local function read()
 local c=assert(peripheral.wrap(side),'Kein Crafter an '..side)
 assert(c.list,'Inventar nicht lesbar')
 local m=assert(peripheral.find('modem',function(_,v)return v.isWireless() end),'Funkmodem fehlt')
 local scrap,box=0,0
 for _,s in pairs(c.list()) do
  if s.name=='ftbic:scrap' then scrap=scrap+s.count
  elseif s.name=='ftbic:scrap_box' then box=box+s.count end
 end
 local function send(k,v,cap)
  m.transmit(48193,48193,{id='ERE1',role=k,v=v,cap=cap})
 end
 send('scrap',scrap)
 send('box',box)
 local info=useFE and 'FE nicht lesbar' or 'FE aus'
 if useFE and c.getEnergy and c.getEnergyCapacity then
  local ok,v,cap=pcall(function()return c.getEnergy(),c.getEnergyCapacity() end)
  if ok and type(v)=='number' and type(cap)=='number' and cap>0 then
   send('fe',v,cap)
   info='FE '..v..' / '..cap
  end
 end
 return 'Scrap '..scrap..'   Boxen '..box..'\n'..info
end
if install then
 read()
 local p='/startup/erebos.lua'
 assert(not fs.exists('/startup.lua') and (not fs.exists('/startup') or fs.isDir('/startup')),'Autostart belegt')
 if not fs.exists('/startup') then fs.makeDir('/startup') end
 if fs.exists(p) then
  local f=assert(fs.open(p,'r')) local mark=f.readLine() f.close()
  assert(mark=='-- EREBOS','Fremder Autostart')
 end
 local f=assert(fs.open(p,'w'))
 f.writeLine('-- EREBOS')
 f.writeLine(('shell.run(%q,%q,%q)'):format('/'..shell.getRunningProgram():gsub('^/',''),side,useFE and 'auto' or 'nofe'))
 f.close()
end
while true do
 local ok,s=pcall(read)
 term.clear() term.setCursorPos(1,1) print('EREBOS / CRAFTER / '..side) print(s)
 sleep(2)
end
