local start="/startup.lua"
local old="/nexus_v1.bak"
local app="/nxcore2.lua"
local function readfile(path)
 local f=assert(fs.open(path,"r"))
 local data=f.readAll()
 f.close()
 return data
end
local v2='shell.run("/nxcore2.lua")'
local curr=fs.exists(start) and readfile(start) or ""
if (...)=="zurueck" then
 assert(curr:match("^%s*(.-)%s*$")==v2 and fs.exists(old),"Kein V2 mit Backup")
 fs.move(start,"/nx2.saved")
 fs.move(old,start)
 fs.delete("/nx2.saved")
 print("V1 wieder aktiv")
 shell.run(start)
 return
end
if curr:match("^%s*(.-)%s*$")==v2 then shell.run(app);return end
local role=os.getComputerID()==23 and "NEXUS" or "PULT"
assert(curr:match('^%s*shell%.run%("/qae_nexus23%.lua","'..role..'"%)%s*$'),"Nur fuer NEXUS 23 und PULT mit nx.lua-Autostart")
assert(not fs.exists(old) and not fs.exists("/nx2.tmp") and not fs.exists("/nx2.saved"),"Backup vorhanden")
local url="https://raw.githubusercontent.com/jonasponas12000-cmd/minecraft-scripts/7acc128fc07a203590b62ecf16aedc130b02428c/nxcore2.lua"
local f,err=http.get(url,nil,true)
assert(f,err)
local code=f.readAll()
f.close()
assert(#code==9834,"Download unvollstaendig")
assert(load(code,"nxcore2","t",_ENV))
if fs.exists(app) then
 assert(readfile(app)==code,"Fremde Datei nxcore2.lua")
else
 local out=assert(fs.open(app,"wb"))
 out.write(code)
 out.close()
end
local tmp=assert(fs.open("/nx2.tmp","w"))
tmp.writeLine(v2)
tmp.close()
fs.move(start,old)
fs.move("/nx2.tmp",start)
print("V2 installiert / "..role)
shell.run(app)
