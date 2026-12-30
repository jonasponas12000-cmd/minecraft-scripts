-- QAE V4 autostart installer. Run on the display computer only.
local mode=...
local target,backup,tmp="startup","bh4_original","bh4_stage"
local marker="-- QAE V4 AUTO\n"
local function read(path)
  local f=assert(fs.open(path,"r"),"Fehlt: "..path)
  local text=f.readAll()
  f.close()
  return text
end
local function write(path,text)
  local f=assert(fs.open(path,"w"))
  f.write(text)
  f.close()
  assert(read(path)==text,"Schreibfehler: "..path)
end
local current=read(target)
if mode=="restore" then
  assert(current:sub(1,#marker)==marker,"Kein V4 Autostart")
  local original=read(backup)
  assert(load(original,"@original","t"))
  write(target,original)
  print("Original wiederhergestellt. reboot")
  return
end
if current:sub(1,#marker)==marker then print("V4 Autostart bereits aktiv"); return end
assert(current:find("mon.setTextScale",1,true) and current:find("lastStock",1,true)
  and current:find("lastEnergy",1,true),"Falscher PC oder anderes startup")
assert(load(current,"@original","t"))
assert(not fs.exists(tmp),"bh4_stage vorhanden")
if fs.exists(backup) then assert(read(backup)==current,"Andere Sicherung vorhanden") end
local code=read("bh4")
assert(code:find("QAE / Black Hole V4",1,true),"Falsche bh4 Datei")
local updated,n=code:gsub('fs%.open%("startup","r"%)','fs.open("bh4_original","r")')
assert(n==1,"Unbekannte V4 Version")
updated=marker..updated
assert(load(updated,"@startup","t"))
write(tmp,updated)
if not fs.exists(backup) then fs.copy(target,backup) end
assert(read(backup)==current,"Backup nicht vollstaendig")
local ok,err=pcall(function()
  fs.delete(target)
  fs.move(tmp,target)
  assert(read(target)==updated)
end)
if not ok then
  write(target,current)
  error(tostring(err))
end
print("V4 Autostart OK. Backup: bh4_original")
print("Jetzt reboot eingeben.")
