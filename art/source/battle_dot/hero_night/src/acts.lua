-- 자세표와 출력. night 의 자세를 hero 와 같은 35프레임 시트로 늘림
-- 실행: Aseprite.exe -b --script-param src=<이 폴더/> --script acts.lua   (이어서 show.lua)
-- 대기 1~8 · 공격 9~20 · 걷기 21~28 · 피격 29~31 · 쓰러짐 32~35
SRC = SRC or app.params.src
dofile(SRC.."brush.lua"); dofile(SRC.."puppet.lua"); dofile(SRC.."heads.lua"); dofile(SRC.."figures.lua")
local OUT = SRC.."../"
local PC = app.pixelColor
local floor, sin, cos, pi, abs, max = math.floor, math.sin, math.cos, math.pi, math.abs, math.max
local NAMES = {"mirabel","bram","bran","sera","kas","elin"}
if app.params.only then NAMES = {app.params.only} end
local function P(a, o) local r = {}; for k,v in pairs(a) do r[k]=v end; for k,v in pairs(o or {}) do r[k]=v end; return r end
local KEEP = {ns=true, fs=true}
local ZERO = {b=0,u=0,hd=0,w=0,sk=0,hy=0}
local function lerp(a, b, t)
  local r = P(t<0.5 and a or b)
  for k in pairs(P(a,b)) do local x, y = a[k], b[k]
    if ZERO[k] then x, y = x or 0, y or 0 end
    if KEEP[k] or x==nil or y==nil then r[k] = (t<0.5) and x or (t>=0.5 and y) or nil
    elseif type(x)=="number" then r[k] = x+(y-x)*t
    elseif type(x)=="table" then r[k] = {x[1]+(y[1]-x[1])*t, x[2]+(y[2]-x[2])*t} end end
  r.pull, r.arrow, r.shot, r.ne = nil, nil, nil, nil
  return r
end
local STAND = {nf={24,58}, ff={40,58}}
B = {
  mirabel = P(STAND,{nh={22,39}, ns=-1, fh={45,33}, na=-70, fa=35}),
  bram = P(STAND,{nh={24.5,37}, ns=1, fh={45.5,32}, ba=-12}),
  bran = P(STAND,{nh={36,40}, ns=1, fh={39,39}, sa=28}),
  sera = P(STAND,{nh={23.5,37.5}, ns=1, fh={46,32}, ba=-8}),
  kas = P(STAND,{nh={22.5,37}, ns=1, fh={46,32}, na=-35, fa=40, b=2, nf={21,58}, ff={42,58}}),
  elin = P(STAND,{nh={32,35}, ns=1, fh={45.5,30}, ca=-90}),
}
-- 공격 여섯 핵심 자세 (night)
local K = {
  mirabel = {
    {u=-2,hd=-1,nh={17,20},ns=-1,na=110,fh={42,36},w=-1,sk=1}, {u=-3,hd=-1,b=1,nh={15,15},ns=-1,na=120,fh={41,38},w=-1.5,sk=1},
    {u=5,hd=1,b=1,nh={50,33},ns=1,na=-20,fh={38,40},w=4,sk=-3}, {u=6,hd=1,b=2,nh={49,42},ns=1,na=-55,fh={36,40},w=5,sk=-3},
    {u=4,b=2,nh={44,44},ns=1,na=-70,fh={39,40},w=3,sk=-2}, {u=1,b=1,nh={28,41},ns=1,fh={43,36},w=1}},
  bram = {
    {u=-1,nh={21,20},ns=-1,fh={46,29},ba=0}, {u=0,nh={42,27},ns=1,fh={48,27},ba=0,pull=true,arrow=true},
    {u=-1,hd=1,nh={28.6,24.6},ne={18.6,25.6},ns=1,fh={50,25.4},ba=0,pull=true,arrow=true,nf={22,58},ff={42,58}}, {u=-2,nh={22,28},ns=1,fh={50,26},ba=0,shot=true,sk=-1,w=2,nf={22,58},ff={42,58}},
    {u=-1,nh={22,29},ns=1,fh={49,27},ba=-4,w=1}, {nh={24,34},ns=1,fh={47,30},ba=-8}},
  bran = {
    {u=-2,nh={22,22},ns=1,fh={27,24},sa=110}, {u=-3,hd=-1,b=1,nh={19,17},ns=1,fh={25,18},sa=138,w=-0.6},
    {u=4,hd=1,b=2,nh={44,33},ns=1,fh={47,34},sa=-8,sk=-2,ff={44,58},w=3}, {u=5,hd=1,b=3,nh={42,41},ns=1,fh={45,42},sa=-38,sk=-3,ff={45,58},w=3.6},
    {u=4,b=3,nh={40,42},ns=1,fh={43,42},sa=-36,sk=-1,ff={45,58},w=2}, {u=2,b=2,nh={38,41},ns=1,fh={41,40},sa=0,ff={43,58},w=0.8}},
  sera = {
    {u=-1,nh={20,34},ns=1,fh={46,29},ba=0,w=0.5}, {u=0,nh={42,26},ns=1,fh={49,26},ba=0,pull=true,arrow=true},
    {u=-1,hd=1,nh={28.4,24},ne={18.6,25},ns=1,fh={51,24.6},ba=0,pull=true,arrow=true,w=1,nf={22,58},ff={42,58}}, {u=-2,nh={21,27},ns=1,fh={51,25},ba=0,shot=true,w=3,nf={22,58},ff={42,58}},
    {u=-1,nh={21,28},ns=1,fh={49,26},ba=-3,w=2}, {nh={23,34},ns=1,fh={47,30},ba=-6,w=1}},
  kas = {
    {u=-2,b=4,nh={19,34},ns=1,na=170,fh={38,36},fa=60,w=0}, {u=-3,b=5,hd=-1,nh={17,32},ns=1,na=160,fh={34,38},fa=80,w=-1},
    {u=6,hd=1,b=4,nh={50,34},ns=1,na=-5,fh={49,40},fa=15,ff={47,58},w=4}, {u=7,hd=1,b=5,nh={48,42},ns=1,na=-35,fh={52,32},fa=45,ff={48,58},w=5},
    {u=5,b=4,nh={44,42},ns=1,na=-30,fh={50,33},fa=40,ff={47,58},w=3}, {u=2,b=3,nh={30,40},ns=1,fh={47,33},w=1.5}},
  elin = {
    {u=-1,nh={30,35},ns=1,fh={44,26},ca=-60}, {u=-3,hd=-1,nh={28,35},ns=1,fh={42,17},ca=115},
    {u=3,hd=1,b=1,nh={27,35},ns=1,fh={49,26},ca=20,cl=15,w=3,sk=-2,fx=true}, {u=4,hd=1,b=2,nh={26,36},ns=1,fh={50,32},ca=-35,cl=15,w=4,sk=-2,fx=true},
    {u=2,b=1,nh={28,35},ns=1,fh={47,32},ca=-115,w=2,cl=13}, {u=1,nh={31,35},ns=1,fh={46,31},ca=-80,w=1}},
}
---------------------------------------------------------------- 효과
local RED = ramp("#FFB0AC","#E8323E","#8A0E1C","#4A0817","#28040E")
local ICE = ramp("#F4F8FF","#A2B2CC","#4C5A78","#2A3248","#181C2C")
local VIO = ramp("#F2F2FC","#A8A0C4","#4C4468","#2A2540","#181526")
local FIR = ramp("#FFE8A8","#E08A34","#7A3420","#40181A","#200C10")
local function drops(x, y, n, step, rp, seed)
  for i=1,n do local a = (i*2.4+seed)%6.28; local r = (0.35+(i%3)*0.2)*(1.2-step*0.2)
    local X, Y = x+cos(a)*(1.6+i*0.55)+step*1.6, y+sin(a)*(2+i*0.5)+(step-1)^2*0.9
    if Y<60 and r>0.1 then ribbon({X,Y},{X,Y},{X-1.6,Y-0.8},{X-2.4,Y-1.4},r,r*0.8,0.1,rp,{k=1+i%2}) end end
end
local function fx(fn) clear(); body_space(); fn(); local im = resolve(); clear(); return im end
local FX = {
  mirabel = function(n) return fx(function() if n<3 then local a0,a1 = 75,-50; if n==2 then a0,a1 = 20,-72 end
      for i=0,3 do crescent({42,33+i*3.4}, 21-i, a0, a1, (n==1 and 2 or 1.1), RED) end end; drops(62,42,11,n,RED,1) end) end,
  bran = function(n) return fx(function() if n==1 then crescent({32,35},33,112,-12,5.4,ICE) elseif n==2 then crescent({32,35},32,42,-44,2.2,ICE) end; drops(63,46,9,n,RED,2) end) end,
  kas = function(n) return fx(function() if n==1 then crescent({45,34},22,68,-34,2.8,VIO); crescent({43,42},20,-66,32,2.6,RED) elseif n==2 then crescent({45,34},22,10,-62,1.3,VIO); crescent({43,42},20,0,56,1.2,RED) end; drops(66,40,10,n,RED,3) end) end,
  elin = function(n) return fx(function() if n==1 then crescent({45,27},19,122,8,4.6,FIR) elseif n==2 then crescent({46,31},19,44,-48,2.4,FIR) end; drops(65,38,11,n,FIR,4) end) end,
}
local function spurt(n) return fx(function() drops(35,28,8,n,RED,5) end) end
---------------------------------------------------------------- 프레임 목록: {자세, 시간, 효과}
local function sequence(name)
  local base, fr = B[name], {}
  local function add(p, t, f) fr[#fr+1] = {p, t, f} end
  local function sh(q, dx, dy) return {q[1]+dx, q[2]+dy} end
  for i=0,7 do local ph = i/8*2*pi; local s = (1-cos(ph))*0.5
    local p = P(base,{b=(base.b or 0)+s*1.1, hy=s*0.25, w=sin(ph)*0.35+s*0.5, ph=ph, blink=(i==6), nh=sh(base.nh,0,s*1.0), fh=sh(base.fh,-s*0.2,s*0.9)})
    if name=="elin" then p.ca = -90+sin(ph)*6 end; if name=="bran" then p.sa = base.sa-s*3 end; if name=="kas" then p.fa = base.fa+s*5 end
    if name=="mirabel" then p.fa = base.fa+s*5 end
    add(p, .14) end
  local k = {}; for i, o in ipairs(K[name]) do k[i] = P(base, o); if k[i].pull then k[i].pull = {k[i].nh[1]+0.4, k[i].nh[2]} end end
  local archer = name=="bram" or name=="sera"
  if archer then
    add(lerp(base,k[1],0.55),.08); add(k[1],.08); add(lerp(k[1],k[2],0.6),.07); add(k[2],.08); add(k[3],.12)
    add(P(k[3],{b=0.6,hy=0.2}),.18); add(k[4],.06); add(P(k[4],{shot=false,w=(k[4].w or 0)+0.8}),.08); add(k[5],.1); add(lerp(k[5],k[6],0.5),.08); add(k[6],.08); add(lerp(k[6],base,0.6),.1)
  else
    local f = FX[name]
    add(lerp(base,k[1],0.6),.07); add(k[1],.07); add(lerp(k[1],k[2],0.7),.07); add(k[2],.15)
    add(k[3],.05,f(1)); add(k[4],.07,f(2)); add(P(k[4],{w=(k[4].w or 0)*0.8}),.1,f(3)); add(lerp(k[4],k[5],0.6),.08,f(4)); add(k[5],.08)
    add(lerp(k[5],k[6],0.6),.08); add(k[6],.08); add(lerp(k[6],base,0.6),.1)
    for i=13,16 do fr[i][1].atk = true end
  end
  for i=9,20 do fr[i][1].ph = i*0.8 end
  if archer then fr[15][1].atk = true end
  -- 걷기: 발은 땅에서 뒤로 밀리고, 들어 올린 발이 앞으로
  for i=0,7 do local t = i/8*2*pi; local st = name=="kas" and 8 or 6.6
    local function foot(u, x) return {x+cos(u)*st, 58-max(0,-sin(u))*3.4} end
    local long = name=="mirabel" or name=="elin"
    local p = P(base,{b=(base.b or 0)+abs(cos(t))*1.1, u=1, w=1.5+sin(t*2)*0.35, ph=t, nf=foot(t,30.5), ff=foot(t+pi,32.5), sk=long and -1.4+sin(t)*0.9 or -1+sin(t)*0.4})
    p.nh = sh(base.nh, 0.6-cos(t)*1.5, 0); p.fh = sh(base.fh, 0.6+cos(t)*0.9, abs(sin(t))*0.5)
    if name=="elin" then p.ca = -96+sin(t)*9 end
    add(p, .1) end
  -- 피격
  local hurt = P(base,{u=-4,hd=-2,b=(base.b or 0)+2,ha=14,blink=true,w=-2,nh=sh(base.nh,-3,-3),fh=sh(base.fh,-4,3),nf={21,58},ff={39,58},sk=1})
  add(hurt,.06,spurt(1)); add(P(hurt,{u=-5,ha=17}),.12,spurt(2)); local z = lerp(hurt,base,0.6); z.blink=nil; add(z,.1,spurt(3))
  -- 쓰러짐: 한쪽 무릎을 꿇고 고개를 떨굼
  local D = P(base,{b=9.5,u=4,hd=2,hy=1.5,ha=-20,blink=true,w=0.4,nf={17,58},ff={43,58},kn={25,56.4},kf={42.6,48},sk=0,
    nh={37,49},ns=1,fh={44,46},fs=1})
  if name=="mirabel" then D.na, D.fa = -60, -40 elseif name=="bran" then D.nh, D.fh, D.sa = {42,44}, {43.5,42}, -78
  elseif name=="kas" then D.na, D.fa = -20, -50 elseif name=="elin" then D.ca, D.cl = -90, 9 elseif name=="bram" or name=="sera" then D.ba = -52; D.fh = {45,44} end
  local C = P(base,{b=5,u=-1,hd=0,ha=2,blink=true,w=-1,nf={19,58},ff={42,58},nh=sh(base.nh,0,4),fh=sh(base.fh,-1,7)})
  add(C,.1); local m = lerp(C,D,0.7); m.kn, m.kf = {23.6,54.6}, {42,47}; m.blink=true; add(m,.1); add(P(D,{b=10.3}),.12); add(D,.6)
  return fr
end
---------------------------------------------------------------- 출력
for _, name in ipairs(NAMES) do
  local fr = sequence(name)
  local sp, by, order = Sprite(W,H,ColorMode.RGB), {}, 0
  local strip, first = Image(W*#fr,H,ColorMode.RGB), nil
  local function cel(n, f, im) if not by[n] then by[n] = (order==0) and sp.layers[1] or sp:newLayer(); order=order+1; by[n].name=n end; sp:newCel(by[n], f, im, Point(0,0)) end
  for f, q in ipairs(fr) do
    if f>1 then sp:newEmptyFrame(f) end; sp.frames[f].duration = q[2]
    local L, streak, smoke = FIG[name](q[1])
    -- 땅(y 110) 아래로 내려간 천 · 칼끝은 자름
    for _, l in ipairs(L) do for y=111,H-1 do for x=0,W-1 do l[2]:drawPixel(x,y,0) end end end
    local raw = Image(W,H,ColorMode.RGB)
    for _, l in ipairs(L) do cel(l[1], f, l[2]); raw:drawImage(l[2]) end
    local lit = light(stack(L))
    local d = Image(W,H,ColorMode.RGB)
    for y=0,H-1 do for x=0,W-1 do local c = lit:getPixel(x,y); if c~=raw:getPixel(x,y) then d:drawPixel(x,y,c) end end end
    cel("light", f, d)
    local e
    for _, z in ipairs{smoke or false, streak or false, q[3] or false} do if z then e = e or Image(W,H,ColorMode.RGB); e:drawImage(z) end end
    if e then cel("fx", f, e); lit:drawImage(e) end
    strip:drawImage(lit, Point((f-1)*W,0)); first = first or lit
  end
  by["light"].stackIndex = #sp.layers; if by["fx"] then by["fx"].stackIndex = #sp.layers end
  for _, t in ipairs{{"idle",1,8},{"attack",9,20},{"walk",21,28},{"hit",29,31},{"down",32,35}} do local g = sp:newTag(t[2],t[3]); g.name = t[1] end
  sp:saveAs(OUT..name..".aseprite"); sp:close()
  strip:saveAs(OUT..name.."_sheet.png"); first:saveAs(OUT..name..".png")
  print(name.." "..#fr)
end
