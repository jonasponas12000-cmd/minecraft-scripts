-- QAE Black Hole sender for one direct Energy Meter + Ender Modem
-- Run with "both" only if this feed isn't already included in Zeus.
local both = (...) == "both"
local wireless = false
for _, side in ipairs(rs.getSides()) do
  if peripheral.getType(side) == "modem" then
    local modem = peripheral.wrap(side)
    if modem.isWireless() then
      rednet.open(side)
      wireless = true
    end
  end
end
assert(wireless, "Ender Modem fehlt")
local function meter()
  for _,side in ipairs(rs.getSides()) do
    if peripheral.getType(side) == "energymeter" then
      return peripheral.wrap(side),side
    end
  end
end
while true do
  local m,side = meter()
  local ok,rate,total = pcall(function()
    return m.getEnergyRate(),m.getTotalEnergy()
  end)
  term.setCursorPos(1,1)
  term.clear()
  print("QAE BLACK HOLE | ID "..os.getComputerID())
  if ok and type(rate)=="number" then
    local data = {rate=rate,total=total,t=rate,n=1}
    rednet.broadcast(data,"QAE_BLACKHOLE")
    if both then rednet.broadcast({t=rate,n=1},"QAE") end
    print("Meter: "..side)
    print(string.format("%.1f FE/t",rate))
    print("Gesendet: QAE_BLACKHOLE")
    if both then print("Gesendet: QAE") end
  else
    print("Energy Meter nicht lesbar")
    if m then print(tostring(rate)) end
  end
  sleep(1)
end
