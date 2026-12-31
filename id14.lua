-- QAE: migrate the Black Hole V4 or Zeus V4 display to sender 14.
local function read(p)
  local f=assert(fs.open(p,"r"))
  local s=f.readAll()
  f.close()
  return s
end
local function patch(s)
  if s:find("QAE / Black Hole V4",1,true) and s:find("QAE_BLACKHOLE",1,true) then
    s=s:gsub("if id==13 and","if id==14 and"):gsub("V4  13","V4  14"):gsub("Sender 13","Sender 14")
    -- Keep legacy alarms working if the embedded receiver expects ID 13.
    if not s:find("QAE_ID14_COMPAT",1,true) then
      s=s:gsub("local run=assert%(load%(src,",function() return [[-- QAE_ID14_COMPAT
src=src:gsub("(%a[%w_]*%s*==%s*)13%f[%D]",function(prefix)
  local key=prefix:lower():match("^[%w_]+")
  if key=="id" or key=="sender" or key=="senderid" then return prefix.."14" end
  return prefix.."13"
end)
local run=assert(load(src,]] end)
    end
    if s:find("if id==14 and",1,true) then return s end
  elseif s:find("QAE_BLACKHOLE",1,true) and s:find("local BH_ID=" ,1,true) then
    s=s:gsub("local BH_ID=13%f[%D]","local BH_ID=14")
    if s:find("local BH_ID=14",1,true) then return s end
  end
end
local launch
for _,p in ipairs({"/startup.lua","/startup","/bh4","/bh4.lua","/zeus4","/zeus4.lua"}) do
  if fs.exists(p) and not fs.isDir(p) then
    local old=read(p)
    local new=patch(old)
    if new then
      assert(load(new,"@"..p,"t"))
      if new~=old then
        local bak=p..".before14"
        local i=0
        while fs.exists(bak) do i=i+1; bak=p..".before14."..i end
        local tmp=bak..".tmp"
        assert(not fs.exists(tmp),"Temp existiert")
        local f=assert(fs.open(tmp,"w"))
        f.write(new)
        f.close()
        assert(read(tmp)==new)
        fs.move(p,bak)
        local ok,err=pcall(fs.move,tmp,p)
        if not ok then fs.move(bak,p); error(err) end
        print("Backup: "..bak)
      end
      launch=launch or p
    end
  end
end
assert(launch,"Kein V4 gefunden. Bitte ls zeigen.")
print("Sender 14: "..launch)
shell.run(launch)
