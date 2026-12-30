-- QAE ZEUS V4 | CC:Tweaked Advanced Monitor
local m = assert(peripheral.find("monitor"), "Monitor fehlt")
assert(m.isColor(), "Advanced Monitor erforderlich")
local demo = (...) == "demo"
local opened = false
for _,name in ipairs(peripheral.getNames()) do
    if peripheral.hasType(name,"modem") then
        local p=peripheral.wrap(name)
        if p.isWireless() then rednet.open(name); opened=true end
    end
end
assert(demo or opened, "Ender Modem fehlt")
m.setTextScale(0.5)
local w,h=m.getSize()
local palette={"101522","1b2940","304761","506a86","9ab3c5","d6dbe0","fff4dc","4a2d32","97604c","cb906d","f1bd8e","95602c","dca744","ffe296","6fe5ff","ffffff"}
local hex="0123456789abcdef"
local rgb,dist={},{}
for i=0,15 do
    local v=tonumber(palette[i+1],16)
    m.setPaletteColor(2^i,v)
    rgb[i]={math.floor(v/65536)%256,math.floor(v/256)%256,v%256}
end
for a=0,15 do
    dist[a]={}
    for b=0,15 do
        local t=0
        for c=1,3 do t=t+(rgb[a][c]-rgb[b][c])^2 end
        dist[a][b]=t
    end
end
local sprite={
    "111111111111222222222233333333333333333333333222333333333333333333333333333333333333",
    "111111111111222222222222222333333333333333222222233333333333333333333333333333333333",
    "111111111111222222222222222222222222222222222222223333333333333333333333333333333333",
    "111111111111222222222222222222222222222022222222222223333333333333333333333333333333",
    "111111111111122222222222222222222220000000000222222222223333333333333333333333333333",
    "113333333333322222222222222222200000444444444000000222222222223333333333333333332222",
    "3333333333333322222222222222220000c444c444c44444000022222222222222222222222222222333",
    "333333333333333222222222222222004cd55cd46cd555c4440002222222222222222222222223333333",
    "3333333333333333322242222222204cccdcccdcccdc5cd55c4440222224222222222222222333333333",
    "333333333333333333242222222200cdccdcccdcccdcccdccd4440022242222222222222233333333333",
    "33333333333333333334222222220ccdcccbbccbbccbccdccdc544002242222222222222333333333333",
    "33333333333333333333333222220ccdcc666c555c555ccccdc544000222222222222223333433333333",
    "33333333333333333333333222100bccb668888889888c85ccbb54400222222222222223334333333333",
    "333333333333333333333332221004c66659aaaaaaaa9998c55bbb400222222222222223334333333333",
    "333333333333333333333322222004666689aaaaaaaaa9998855b4440222222222222223333333333333",
    "333333333333333333333222222044666589aaaaaaa666a9988555440222222222222222333333333333",
    "333333333333333333322222222046666889aaaaa6697766988555440222222222222222033333333333",
    "333333333333333332222222220446668889aaaaaa90ee99785555440022222222222000002333333333",
    "223333333333322222222222220446668a89aaaaa9900079885554440012222222220000080223333333",
    "2222222222222222222222222204435688a9999a99999997798854440011111122200888888022222333",
    "222222222222222222222222220443558a88999999999999977988440011111111008878898002222222",
    "222222222222242222222222220045358838999939999939778844440011111110088897998802222222",
    "222222222222422222222222220044355353333333366663338544440011111100888997777802222222",
    "222222222222422222222222221044353355533666666666658444440111111108888999998002222222",
    "222222222222222222222222221044433355666666666665553444400111111007889a99998002222222",
    "22222222222222222222222221138443335455666677777653344440111111108878aa99980002222222",
    "22222222222222222222220000533343355455565555455653444400111111108887aa99980002222222",
    "222222222222222222222000056553333555455655545565544444011111110888ba7779800022222222",
    "2222222222222222222088888566555335554555655455653444480111111108ddbba999000222222222",
    "22222222222222222208889855666653333554556554565344498811110008bdcbccb990002222222222",
    "22222422222222222088a99356666665333355456545653444a99988888888cbbbbbcb80011122222222",
    "1112422222222110088aa9955666666655333546554553a4aaaaa9898a8888bbbbbbb800011111222222",
    "111141111101110089aaaa335566666665533356545333aaaaaaa9889aaaabbbbbbb8000111111111122",
    "11111111100011088aaaaa93545666666555335555333aaaaaaaa99899aaabbbbbb80001111111111110",
    "11111111000000089aaaaa883545666666555335333399999999999889aaaa999b800011111111111100",
    "11111100000000889aaaaa88335455666665533339999999999999888999999998000111111111111000",
    "1111100000000089aaaaa998833545566666553339999999999998888889888888001111111111100000",
    "1111000000000089aaaa9998883354456666655533999999999998888888888880011111111111000000",
    "111000000000089999a99998888335545666665553399999999988888888888800111111111110000000",
    "100000000000089999999988888833354566666555339999998888800000000000001111111100000000",
    "000000000000089999999988888883335455666655533399998888800000000000000011110000004000",
    "000000000000889999999888888888333545566666555339998888800000000000000001100000040000",
    "000000000000887799998888888888933354556666655533999888000000000000000000000000040000",
    "000000000000889877888800088888993335455666665553399888000000000000000000000000000000",
    "000000000008888888778000088888999333545556666555338888001000000000000000000000000000",
    "000000011008899999880000008888899933334555666655538880001110000004000000000000100000",
    "000000111008899999880000000888899993333445566655533880011111000040000000000011111000",
    "000011111008899999800000000088889999333354c555655533b0011111110040000000001111111100",
    "001111110088999998800000000b3333333333ccccccbbbcccccb0011111111000000000011111111111",
    "11111111008ccc9998000000000ccddddbbbbbcddddccdcbbbbbb0011111111110000001111111111111",
    "11111111008bddcccb001111000bbbbccddddccdbbdcccbbbbbbbb001111111111000111111111111111",
    "11111111008bbbddbb00111100bbbbbbbbbbbbcdbbdccbbbbbbbbb001111111111111111111111111111",
    "1111111100bbbbbbb801111100bbbbbbbbbbbbccccccbbbbb55333000111111111111111111111111111",
    "1111111108bbbbbbb00111100033356666bbbbbbbbcbb333555553300111111111111111111111111111",
    "1111111008899998b0011110033336666655554445444333565553300011111111111111111111111111",
    "111111100888898880011110033356666655554445544333566655330011111111111111111111111111",
    "111111100088888800111110333356666655554455553333566655333001111111111111111111111111",
    "111111111000888000111110333356666555544455553333566665433001111111111111111114111111",
    "111111111100080000111110333566666555544555543333566665433300111111111111111141111111",
    "111111111111000011111100333566666555544555543335666665543330111111111111111141111111",
    "111111111111101111111100333566666555544555543335666665543330011111111111111111111111",
    "111141111111111111111100335666665555445555543335666666554333011111111111111111111111",
    "111411111111111111111100335666665555445555433335666666554333011111111111111111111111",
    "111411111111111111111003355666655555455555433335666666554333301111111111111111111111",
    "111111111111111111111003355666655554455555433335566666655433301111111111111111111111",
    "111111111111111222222003355663555554455555433335566666655433301111111111111111111111",
    "111111111122222222220003355663555534455554433335556666655433300111111111111111111111",
    "111111122222222222220003356635555544555554443335556666655543330111111111111111111111",
    "111112222222222222220003356635555544555554443333556666665543330011111222222222222211",
    "111122222222222222200003556355555344555554443333555666665543330022222222222222222222",
    "112222333222222222200033556355555444555554444333555666665554330022222223333222222222",
    "112233222333322222200033553555553445555555444333555555555554333002222332222333322222",
    "223322222222233222000033553555553445555555444333355555555555333002233222222222233222",
    "232222222222222332220033533333334445555555444433355555533333222223322222222222222332",
    "222222222222222223222222223333334444444444444433353333333332222232222222222222222222",
    "222222222222222222222222222333333333333333333333333333333322222222222222222222222222",
    "222222222222222222222222222220000000000000000000000000000222222222222222222222222222",
    "222222222222222222222222222222000000000000000000000000002222222222222222222222222222"
}
local source={}
for y,row in ipairs(sprite) do
    source[y]={}
    for x=1,#row do source[y][x]=tonumber(row:sub(x,x),16) end
end
local nodes,peak,frame={},0,0
local last={}
local function col(c) return hex:sub(c+1,c+1) end
local function write(x,y,s,fg,bg)
    if y<1 or y>h or x>w then return end
    if x<1 then s=s:sub(2-x); x=1 end
    s=s:sub(1,w-x+1)
    if #s==0 then return end
    m.setCursorPos(x,y)
    m.blit(s,string.rep(col(fg),#s),string.rep(col(bg or 0),#s))
end
local function fill(x,y,n,bg)
    if n>0 then write(x,y,string.rep(" ",n),0,bg) end
end
local function center(x,y,width,s,fg,bg)
    s=s:sub(1,width)
    local pad=math.floor((width-#s)/2)
    write(x,y,string.rep(" ",pad)..s..string.rep(" ",width-pad-#s),fg,bg)
end
local function setPixel(p,x,y,c)
    if x>=1 and x<=84 and y>=1 and y<=78 then p[y][x]=c end
end
local function segment(p,x,y,a,b,c,thick)
    local steps=math.max(math.abs(a-x),math.abs(b-y),1)
    for i=0,steps do
        local xx=math.floor(x+(a-x)*i/steps+0.5)
        local yy=math.floor(y+(b-y)*i/steps+0.5)
        setPixel(p,xx,yy,c)
        if thick then setPixel(p,xx+1,yy,c); setPixel(p,xx,yy+1,c) end
    end
end
local function bolt(p,pts,c,thick)
    for i=1,#pts-1 do
        segment(p,pts[i][1],pts[i][2],pts[i+1][1],pts[i+1][2],c,thick)
    end
end
local sin,cos=math.sin,math.cos
local function round(v) return math.floor(v+0.5) end
local function art(active,power)
    local p={}
    local k=(frame-1)%26
    local on=active and power>0
    local tint=power>=100 and 13 or 14
    local drift=frame*1.1
    for y=1,78 do
        p[y]={}
        for x=1,84 do p[y][x]=source[y][x] end
    end
    for x=1,84 do
        local edge=10+3*sin((x+drift)*0.16)+2*cos((x+drift)*0.34)
        local lower=22+3*cos((x+drift*.55)*.17)
        local ridge=34+math.abs(x-72)*.55
        for y=1,41 do
            if (x<=25 and y<=24) or (x>=59) or y<4 or
                (x>=55 and y>=28 and x<=58 and source[y][x]>=7) then
                p[y][x]=y<edge and 3 or y<lower and 2 or y<ridge and 1 or 0
            end
        end
    end
    for i=1,14 do
        local x=2+(i*11)%21
        local y=2+(i*17+frame)%22
        setPixel(p,x,y,4)
    end
    if on and k>=11 and k<=14 then
        local d=k%3
        bolt(p,{{19,1},{12+d,7},{16,9},{6+d,17},{11,18},{2,32}},14,true)
        bolt(p,{{12+d,7},{6,8},{2,14}},15)
    end
    if power>=100 then
        local radius=18+1.6*sin(frame*.48)
        for i=0,82 do
            local a=2.86+i*.045
            local x,y=round(42+radius*cos(a)),round(19+(radius-2)*sin(a))
            if y>=1 and p[y][x]<=3 then
                setPixel(p,x,y,(i+frame*3)%19<6 and 15 or 12)
                if i%5==0 then setPixel(p,x,y-1,13) end
            end
        end
    end
    for y=27,35 do
        local shift=round((y-26)*.23*sin(frame*.45))
        for x=33,49 do p[y][x]=source[y][x-shift] end
    end
    if frame%29==0 then segment(p,44,18,47,18,7)
    elseif on then segment(p,44,18,46,18,tint,true); segment(p,45,18,46,18,15) end
    -- Rotate the arm around the shoulder, then throw the charged bolt.
    local angle=0
    if on then
        if k<10 then angle=-.49*k/9
        elseif k<14 then angle=-.49+1.25*(k-9)/4
        elseif k<19 then angle=.76
        else angle=.76*(1-(k-18)/7) end
    end
    local c,s=cos(angle),sin(angle)
    for y=6,49 do
        for x=54,84 do
            local u=round(55+(x-55)*c+(y-34)*s)
            local v=round(34-(x-55)*s+(y-34)*c)
            if u>=55 and u<=78 and v>=17 and v<=39 then
                local ink=source[v][u]
                if ink>=7 and ink<=13 or (ink==0 and u>=60) then p[y][x]=ink end
            end
        end
    end
    if on then
        local x,y=round(55+18*c+13*s),round(34+18*s-13*c)
        local d=frame%4
        local path
        if k>=13 and k<=19 then
            path={{x,y},{73+d,45},{80,46},{69+d,56},{76,56},{65+d,71},{72,69},{68,78}}
            bolt(p,{{69+d,56},{80,60},{78,65},{84,69}},tint)
        elseif k<13 then
            path={{x,y},{x-4+d,y-5},{x+3,y-6},{x+d,y-10},{81-d,1}}
        end
        if path then bolt(p,path,tint,true); bolt(p,path,15) end
        for i=1,6 do
            local a=i*math.pi/3+frame*.3
            setPixel(p,round(x+6*cos(a)),round(y+6*sin(a)),tint)
        end
    end
    return p
end
-- Each CC character has 2x3 pixels. Last pixel is the background.
local function encode(a)
    local counts={}
    for i=1,6 do counts[a[i]]=(counts[a[i]] or 0)+1 end
    local c1,c2=-1,-1
    local n1,n2=0,0
    for c=0,15 do
        local n=counts[c] or 0
        if n>n1 then c2,n2=c1,n1; c1,n1=c,n
        elseif n>n2 then c2,n2=c,n end
    end
    if c2<0 then return " ",col(c1),col(c1) end
    local mask={}
    for i=1,6 do mask[i]=dist[a[i]][c1]<=dist[a[i]][c2] and c1 or c2 end
    local bg=mask[6]
    local fg=bg==c1 and c2 or c1
    local bits=0
    for i=1,5 do if mask[i]==fg then bits=bits+2^(i-1) end end
    return string.char(128+bits),col(fg),col(bg)
end
local glyph={
    ["0"]="111101101101111", ["1"]="010110010010111",
    ["2"]="111001111100111", ["3"]="111001111001111",
    ["4"]="101101111001001", ["5"]="111100111001111",
    ["6"]="111100111101111", ["7"]="111001001001001",
    ["8"]="111101111101111", ["9"]="111101111001111",
    ["."]="000000000000010", ["-"]="000000111000000"
}
local function big(x,y,width,s,fg)
    local pw=width*2
    local sc=math.min(2,math.floor(pw/(#s*4-1)))
    if sc<1 then center(x,y,width,s,fg,0); return end
    local offset=math.floor((pw-(#s*4-1)*sc)/2)
    local function pixel(xx,yy)
        local a=math.floor((xx-1-offset)/sc)
        local b=math.floor((yy-1-math.floor((12-5*sc)/2))/sc)
        if a<0 or b<0 or b>=5 or a%4==3 then return 0 end
        local g=glyph[s:sub(math.floor(a/4)+1,math.floor(a/4)+1)]
        if g and g:sub(b*3+a%4+1,b*3+a%4+1)=="1" then return fg end
        return 0
    end
    for j=1,4 do
        local t,f,b={},{},{}
        for i=1,width do
            local a={}
            for dy=0,2 do for dx=0,1 do
                a[#a+1]=pixel((i-1)*2+dx+1,(j-1)*3+dy+1)
            end end
            t[i],f[i],b[i]=encode(a)
        end
        m.setCursorPos(x,y+j-1)
        m.blit(table.concat(t),table.concat(f),table.concat(b))
    end
end
local function drawArt(x,y,aw,ah,active,power)
    if aw<1 or ah<1 then return end
    local p=art(active,power)
    local pw,ph=aw*2,ah*3
    local scale=math.min(pw/84,ph/78)
    local ox=(pw-84*scale)/2
    local oy=(ph-78*scale)/2
    local function sample(xx,yy)
        local sx=math.floor((xx-0.5-ox)/scale)+1
        local sy=math.floor((yy-0.5-oy)/scale)+1
        if sx>=1 and sx<=84 and sy>=1 and sy<=78 then return p[sy][sx] end
        return 0
    end
    for j=1,ah do
        local chars,fg,bg={},{},{}
        for i=1,aw do
            local a={}
            for dy=0,2 do
                for dx=0,1 do
                    a[#a+1]=sample((i-1)*2+dx+1,(j-1)*3+dy+1)
                end
            end
            chars[i],fg[i],bg[i]=encode(a)
        end
        local s,f,b=table.concat(chars),table.concat(fg),table.concat(bg)
        local key=s..f..b
        if key~=last[j] then
            m.setCursorPos(x,y+j-1); m.blit(s,f,b); last[j]=key
        end
    end
end
-- Same dedicated sender as Black Hole Control V4. Both rates are FE/t.
local BH_ID=13
local bh
local function receive()
    while true do
        local id,d,protocol=rednet.receive()
        if protocol=="QAE_BLACKHOLE" and id==BH_ID and type(d)=="table"
        and type(d.rate)=="number" and d.rate>=0 and d.rate<math.huge then
            bh={t=d.rate,at=os.clock()}
        elseif protocol=="QAE" and type(d)=="table" and type(d.t)=="number" and type(d.n)=="number"
        and d.t==d.t and d.n==d.n and math.abs(d.t)<math.huge and d.n>=0 and d.n<math.huge then
            nodes[id]={t=d.t,n=d.n,at=os.clock()}
        end
    end
end
local function display()
    local prev
    m.setBackgroundColor(1); m.clear()
    while true do
        local nw,nh=m.getSize()
        if nw~=w or nh~=h then
            w,h=nw,nh; last={}; prev=nil; m.clear()
        end
        local total,meters,senders=0,0,0
        local now=os.clock()
        if bh and now-bh.at>5 then bh=nil end
        local rate=bh and bh.t
        if bh then total,meters,senders=rate,1,1 end
        for id,v in pairs(nodes) do
            if now-v.at>5 then nodes[id]=nil
            elseif id~=BH_ID or not bh then total=total+v.t; meters=meters+v.n; senders=senders+1 end
        end
        if demo then total,meters,senders,rate=104467000,18,4,900000 end
        local power=total/1000000
        peak=math.max(peak,power)
        frame=frame+1
        local active=senders>0
        local accent=power>=100 and 13 or 14
        local status="ZEUS IS CHARGING"
        local sc=14
        if not active then status="NETWORK OFFLINE"; sc=10
        elseif power>=100 then status="GOD MODE ACTIVATED"; sc=13
        elseif power>=50 then status="THUNDER STORM"
        elseif power>=10 then status="FEEL THE THUNDER" end
        if not prev then center(1,1,w,"QAE / ZEUS V4",0,14) end
        if w>=20 then write(2,1,({"|","/","-","\\"})[1+frame%4],0,14) end
        local key=table.concat({power,senders,meters,peak},"/")
        if w>=38 and h>=16 then
            local split=math.floor(w*0.57)
            local tx=split+2
            local tw=w-tx+1
            local ah=h-4
            drawArt(1,3,split,ah,active,power)
            if not prev then for y=3,h-2 do fill(split+1,y,1,3) end end
            if prev~=key then
                local function p(y,s,c) center(tx,y,tw,s,c,0) end
                local ty=math.max(3,math.floor((h-18)/2))
                p(ty,"TOTAL INPUT",14)
                if h>=23 then
                    big(tx,ty+1,tw,string.format("%.3f",power),accent)
                    p(ty+5,"MFE/t",accent)
                    p(ty+7,active and "LIVE TELEMETRY" or "NO DATA",active and 4 or 10)
                    p(ty+9,"SENDERS: "..senders,15)
                    p(ty+10,"METERS:  "..meters,15)
                    p(ty+12,string.format("PEAK: %.2f",peak),12)
                    local bw=math.max(1,tw-4)
                    local bx=tx+math.floor((tw-bw)/2)
                    fill(bx,ty+14,bw,2)
                    fill(bx,ty+14,math.floor(math.max(0,math.min(1,power/100))*bw),accent)
                    p(ty+15,"THUNDER LEVEL",4)
                else
                    p(ty+2,string.format("%.3f MFE/t",power),accent)
                    p(ty+4,"SENDERS: "..senders,15)
                    p(ty+5,"METERS:  "..meters,15)
                    p(ty+7,string.format("PEAK: %.2f",peak),12)
                    local bw=math.max(1,tw-4)
                    local bx=tx+math.floor((tw-bw)/2)
                    fill(bx,ty+9,bw,2)
                    fill(bx,ty+9,math.floor(math.max(0,math.min(1,power/100))*bw),accent)
                end
            end
        else
            center(1,2,w,string.format("%.3f MFE/t",power),accent,0)
            drawArt(1,4,w,math.max(0,h-7),active,power)
            center(1,h-3,w,senders.." SENDERS / "..meters.." METERS",15,0)
        end
        center(1,h-1,w,status,sc,1)
        if demo or w<38 then center(1,h,w,demo and "DEMO - SIMULATED VALUES" or (active and "QAE NETWORK   /   LIVE" or "QAE NETWORK   /   OFFLINE"),4,0) end
        if not demo and w>=38 then
            local label=rate and string.format("BH %d  %.3f MFE/t",BH_ID,rate/1000000)
                or ("BH "..BH_ID.."  OFFLINE")
            center(1,h,w,(active and "LIVE  /  " or "OFFLINE  /  ")..label,rate and 14 or 12,0)
        end
        prev=key
        sleep(0.15)
    end
end
parallel.waitForAny(receive,display)
