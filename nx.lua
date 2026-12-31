local file="/qae_nexus23.lua"
if fs.exists(file) then
 print("Datei existiert bereits. Start: /qae_nexus23.lua")
 return
end
local url="https://raw.githubusercontent.com/jonasponas12000-cmd/minecraft-scripts/aa0bde1e657e0384baf1d800d5045c8c4276b3bc/nexus23.lua"
local r,err=http.get(url,nil,true)
assert(r,err)
local data=r.readAll()
r.close()
assert(#data==79847,"Download unvollstaendig")
assert(load(data,"nexus23","t",_ENV))
local h=assert(fs.open(file,"wb"))
h.write(data)
h.close()
shell.run(file)
