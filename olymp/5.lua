local slot,name=5,"RUMPF W"
-- QAE Olymp 480 | one direct Energy Meter per computer
local zeus=false -- set true only if this output isn't already counted upstream
local seq=0
local function tick()
 local meter,radio=nil,false
 for _,s in ipairs(rs.getSides()) do
  local p=peripheral.wrap(s)
  if p and p.isWireless and p.isWireless() then
   if not rednet.isOpen(s) then rednet.open(s) end
   radio=true
  end
  if p and p.getEnergyRate then
   assert(not meter,"Zwei Meter angeschlossen")
   meter=p
  end
 end
 assert(radio,"Ender Modem fehlt")
 local ok,n=pcall(function() return meter.getEnergyRate() end)
 local good=ok and type(n)=="number" and n>=0 and n<math.huge
 seq=seq+1
 rednet.broadcast({slot=slot,rate=good and n or false},"QAE_OLYMP_480")
 if zeus and good then rednet.broadcast({t=n,n=1,label=name},"QAE") end
 print(good and string.format("%.3f kFE/t",n/1000) or "Meter fehlt oder nicht lesbar")
 print("Funk #"..seq.."  Zeus "..(zeus and "AN" or "AUS"))
end
while true do
 term.clear();term.setCursorPos(1,1)
 print("OLYMP 0"..slot.."  "..name.."  ID "..os.getComputerID())
 local ok,err=pcall(tick)
 if not ok then print(err) end
 sleep(1)
end
