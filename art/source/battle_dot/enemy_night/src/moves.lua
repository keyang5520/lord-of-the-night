-- 사람 모양 적의 자세 · 동작. MV = 동작 종류 (기본 자세 + 여섯 핵심 자세), MOVES[이름] = {kind=, base=고칠 것, ...}
local STAND = {nf={23,58}, ff={41,58}, b=1.6, u=1}
TIMEB = {.08,.08,.07,.08,.12,.18,.06,.08,.10,.08,.08,.10}
MV = {
  slash = {base=P(STAND,{nh={39,41},ns=1,fh={45,36},sa=34}),
    {u=-2,nh={20,27},ns=-1,fh={43,33},sa=118}, {u=-3,hd=-1,b=2.4,nh={17,19},ns=-1,fh={44,31},sa=142,w=-0.8},
    {u=5,hd=1,b=3,nh={47,32},ns=1,fh={34,38},sa=2,sk=-2,ff={46,58},w=3}, {u=6,hd=1,b=4,nh={45,43},ns=1,fh={32,40},sa=-44,sk=-3,ff={47,58},w=3.6},
    {u=5,b=3.6,nh={43,44},ns=1,fh={34,40},sa=-42,sk=-1,ff={46,58},w=2}, {u=2,b=2.4,nh={40,42},ns=1,fh={42,38},sa=4,ff={43,58},w=0.8}},
  chop = {base=P(STAND,{nh={31,42},ns=1,fs=1,sa=52,two=7,nf={22,58},ff={42,58}}),
    {u=-2,nh={24,32},ns=-1,sa=96}, {u=-4,hd=-1,b=2.6,nh={21,20},ns=-1,sa=128,w=-1},
    {u=6,hd=1,b=3.4,nh={43,29},ns=1,sa=18,sk=-2,ff={47,58},w=3.4}, {u=7,hd=1,b=5,nh={42,41},ns=1,sa=-34,sk=-3,ff={48,58},w=4},
    {u=6,b=4.6,nh={41,42},ns=1,sa=-32,sk=-1,ff={47,58},w=2}, {u=2,b=2.8,nh={34,43},ns=1,sa=18,ff={44,58},w=0.8}},
  thrust = {base=P(STAND,{nh={26,40},ns=1,fs=1,sa=30,two=10,nf={21,58},ff={42,58}}),
    {u=-2,nh={21,38},sa=12}, {u=-4,hd=-0.6,b=2.6,nh={15,36.4},sa=5,w=-1},
    {u=6,hd=1,b=3,nh={37,35},sa=0,sk=-2,ff={48,58},w=3.2}, {u=7,hd=1,b=3.6,nh={39.6,36},sa=-2,sk=-3,ff={49,58},w=3.6},
    {u=5,b=3,nh={34,37},sa=3,sk=-1,ff={46,58},w=2}, {u=2,b=2,nh={28,39},sa=20,ff={43,58},w=0.8}},
  bow = {ranged=true, base=P(STAND,{nh={24,38},ns=1,fh={46,33},ba=-10,nf={23,58},ff={40,58}}),
    {u=-1,nh={21,21},ns=-1,fh={46,29},ba=0}, {u=0,nh={42,27},fh={48,27},ba=0,pull=true,arrow=true},
    {u=-1,hd=1,nh={28.6,24.6},ne={18.6,25.6},fh={50,25.4},ba=0,pull=true,arrow=true,nf={21,58},ff={42,58}}, {u=-2,nh={22,28},fh={50,26},ba=0,shot=true,sk=-1,w=2,nf={21,58},ff={42,58}},
    {u=-1,nh={22,29},fh={49,27},ba=-4,w=1}, {nh={24,34},fh={47,30},ba=-8}},
  aim = {ranged=true, base=P(STAND,{nh={28,38},ns=1,fs=1,sa=-14,two=9,cocked=true}),
    {u=-1,nh={28,32},sa=-4}, {u=0,hd=1.4,hy=0.6,nh={29,26.6},ns=-1,sa=0},
    {u=1,hd=2,hy=1.2,ha=-4,b=2.4,nh={29.6,26.2},ns=-1,sa=0,nf={21,58},ff={43,58}}, {u=-3,hd=-0.4,b=2.2,nh={25.4,25},ns=-1,sa=9,shot=true,cocked=false,w=2,nf={20,58},ff={43,58}},
    {u=-1,nh={27,30},sa=2,cocked=false,w=1}, {nh={28,36},sa=-10,cocked=false}},
  throw = {ranged=true, base=P(STAND,{nh={39,39},ns=1,fh={45,37},na=70}),
    {u=-1,nh={26,36},ns=-1,fh={45,33},na=100}, {u=-4,hd=-0.6,b=2.8,nh={15,26},ns=-1,fh={46,29},na=128,w=-1},
    {u=-4.6,hd=-0.4,b=3.2,nh={13.6,23},ns=-1,fh={47,28},na=136,w=-1,nf={20,58},ff={43,58}}, {u=6,hd=1,b=2.4,nh={51,27},ns=1,fh={33,38},na=20,thrown=true,w=3,sk=-2,ff={47,58}},
    {u=5,b=3,nh={49,38},ns=1,fh={34,39},na=-20,thrown=true,w=2,ff={46,58}}, {u=2,nh={40,41},ns=1,fh={42,38},na=40,thrown=true,w=0.8}},
  claw = {base=P(STAND,{nh={30,43},ns=1,fh={47,37},fs=1,na=-30,fa=0,u=4,b=2.6}),
    {u=0,nh={20,24},ns=-1,fh={45,35},na=70}, {u=-1,hd=-1,b=4,nh={17,18},ns=-1,fh={43,36},na=95,w=-1},
    {u=8,hd=1,b=3.4,nh={52,30},ns=1,fh={38,42},na=-8,fa=-60,sk=-2,ff={47,58},w=3}, {u=9,hd=1,b=4.6,nh={50,44},ns=1,fh={34,42},na=-55,fa=-80,sk=-3,ff={48,58},w=3.6},
    {u=7,b=4.4,nh={45,46},ns=1,fh={42,40},na=-60,sk=-1,ff={46,58},w=2}, {u=5,b=3.4,nh={36,45},ns=1,fh={46,38},na=-40,w=0.8}},
  pray = {ranged=true, base=P(STAND,{nh={39,35},ns=1,fh={42,37},fs=1,b=0.4,u=0.4,sa=84}),
    {nh={40,32},fh={42,34}}, {u=-1,hd=-0.4,nh={41,26},fh={43,29},sa=88},
    {u=-1.6,hd=-0.4,ha=8,nh={42,20},fh={43.6,24},sa=90,glow=1}, {u=1,nh={46,18},fh={46,23},sa=80,glow=2,w=1.4},
    {u=0.6,nh={43,24},fh={44,28},sa=84,glow=1}, {nh={40,32},fh={42.6,35},sa=84}},
}
-- 한 손 찌르기 (다른 손은 따로)
MV.stab = {base=P(MV.thrust.base,{fh={46,32}})}; MV.stab.base.two = nil
for i=1,6 do MV.stab[i] = MV.thrust[i] end
MOVES = {}

PAL = {rust=RUST, ice=ICE, silver=ramp("#FFFFFF","#D4E0F0","#90A2BC","#4A5870","#2C3444"), gold=ramp("#FFF6C8","#F0C860","#B07A30","#5E3E20","#2E2016"), ghost=ramp("#E8FFF8","#8FE0D0","#4C9488","#285450","#183034"), pale=ramp("#F0E8D0","#C0B088","#80704E","#443A2E","#282220"), rot=ramp("#E4ECC0","#A8B87C","#64744A","#36402E","#202620")}
function dust(n, x0, x1, y) for i=0,9 do local x, z = x0+i*(x1-x0)/9, hash(i,6); local m = (x0+x1)/2; ball(x+(x-m)*0.08*n, (y or 59.4)-n*(0.6+z*1.5), (1.5+z)/n^0.5, (1+z*0.8)/n^0.5, RUST, 2+i%2) end end
-- 큰 기술을 모을 때 빨려 드는 빛 조각
function gather(i, q, c1, c2, n) local im = nothing()
  for j=1,(n or 18) do local a, t = hash(j,2)*6.28, 1-((i/4+hash(j,9))%1); local r = 4+t*20; local z = tp{q[1]+cos(a)*r, q[2]+sin(a)*r*0.8}
    if z[2]<FY0 then pset(im,z[1],z[2],t<0.5 and c1 or c2); if j%3==0 then pset(im,z[1]+cos(a)*1.4,z[2]+sin(a)*1.4,c2) end end end; return im end
function burst(q, r, rp, n) for i=0,7 do local a = i*45+n*12; bar(polar(q,a,r*0.35),polar(q,a,r*((i%2==0) and 1 or 0.62)),0.8/n,0.6/n,0.05,rp,{k=n-1}) end; ball(q[1],q[2],r*0.34/n,r*0.34/n,rp,n-2) end
-- 강한 몹 공용 「내려치기」 효과
function smashfx(n, F, dy, r, lights) return fx(function()
  if n==1 then for i=0,1 do crescent({36,35+dy},36+r-i*4,112,-34,4.4-i*1.8,F) end elseif n==2 then for i=0,1 do crescent({36,35+dy},36+r-i*4,24,-52,2-i*0.6,F) end end
  if n<4 then drops(66+r*0.6,45,12,n,GOUT,2); dust(n,40,86); if lights then for i=0,6 do local x = 48+i*6; bar({x,59},{x+(i%2),59-(9-abs(i-3)*1.6)/n},0.7/n,0.6/n,0.05,F,{k=n-1}) end end end end) end

function human_sequence(name)
  local M = MOVES[name]; local V, F = MV[M.kind], PAL[M.fx or "rust"]; local base, fr = P(V.base, M.base), {}
  local two, dy, reach = base.two, M.dy or 0, M.reach or 0
  local function add(p, t, f) if two and not p.lay then p.two = two end; fr[#fr+1] = {p, t, f} end
  local function still(p) p.shot, p.pull, p.arrow, p.thrown, p.glow = nil, nil, nil, nil, nil; return p end
  for i=0,7 do local ph = i/8*2*pi; local s = (1-cos(ph))*0.5
    add(P(base,{b=base.b+s*1.2,hy=(base.hy or 0)+s*0.25,w=sin(ph)*0.35+s*0.5,ph=ph,blink=(i==6),nh=sh(base.nh,0,s*1.1),fh=base.fh and sh(base.fh,-s*0.3,s*1.0),sa=(base.sa or 0)-s*(two and 2 or 4)}),.14) end
  local k = {}; for i=1,6 do k[i] = P(P(base, V[i]), M[i]); if k[i].pull then k[i].pull = {k[i].nh[1]+0.4,k[i].nh[2]} end end
  -- 맞는 효과
  local function hitfx(n) return fx(function()
    if M.kind=="slash" or M.kind=="chop" then local r = (M.kind=="chop" and 31 or 29)+reach
      if n==1 then crescent({33,36+dy},r,92,-14,M.thick or 3.6,F) elseif n==2 then crescent({33,36+dy},r-1,34,-48,2,F) end; drops(61+reach*0.6,46+dy*0.6,9,n,GOUT,2)
    elseif M.kind=="thrust" or M.kind=="stab" then if n<3 then for i=-1,1 do local y = 35+dy+i*2.6; local x = 58+reach+(i==0 and 6 or 0); bar({x-(n==1 and 22 or 9),y},{x+4,y},0.1,(i==0 and 0.9 or 0.5)/n,0.05,F,{k=n-1}) end end; drops(68+reach,37+dy,9,n,GOUT,2)
    elseif M.kind=="claw" then for i=-1,1 do local c = {38+i*3.4+reach*0.3,33+dy+i*2.4}; if n==1 then crescent(c,24,78,-30,1.9,F) elseif n==2 then crescent(c,24,16,-56,1,F) end end; drops(62,43+dy,9,n,GOUT,2) end end) end
  if V.ranged then
    local T = TIMEB
    local function shotfx(n) local p4 = k[4]
      if M.shotfx then return M.shotfx(n, p4) end
      if M.kind=="bow" then if n==1 then return streak(p4.fh[2]+dy, p4.fh[1]+4) end; return end
      if M.kind=="pray" then return fx(function() local q = {p4.nh[1]+1,p4.nh[2]-9+dy}; crescent(q,6+n*3.4,180,-180,1.7/n,PAL.gold); burst(q,9+n*2,PAL.gold,n) end) end
      if M.kind=="throw" then if n<4 then return M.missile and M.missile(n) end; return end
      local q = polar(p4.nh, 5, M.muzzle or 17); q = {q[1], q[2]+dy}
      if M.gun then return fx(function()
        if n==1 then burst({q[1]+3,q[2]-1},9,FLAME,1); bar({q[1]+4,q[2]-1},{q[1]+24,q[2]-2},0.7,0.4,0.05,FLAME,{k=-1})
        else for i=0,4 do local z = hash(i,3); ball(q[1]+2+i*2.2+n*1.4,q[2]-2-z*3-n*1.6,(2.6-i*0.2)/(n*0.5),(2.2-i*0.2)/(n*0.5),GREY,i%2+(n>2 and 1 or 0)) end end end) end
      if n==1 then return streak(q[2]-1, q[1]+3) end end
    add(still(lerp(base,k[1],0.55)),T[1]); add(k[1],T[2]); add(lerp(k[1],k[2],0.6),T[3]); add(k[2],T[4]); add(k[3],T[5]); add(P(k[3],{b=(k[3].b or 0)+0.6,hy=(k[3].hy or 0)+0.2}),T[6])
    add(k[4],T[7],shotfx(1)); add(P(k[4],{w=(k[4].w or 0)+0.8,shot=false}),T[8],shotfx(2)); add(k[5],T[9],shotfx(3)); add(lerp(k[5],k[6],0.5),T[10]); add(k[6],T[11]); add(still(lerp(k[6],base,0.6)),T[12])
    fr[11][1].pull, fr[11][1].arrow = nil, nil
    fr[15][1].atk = true; for i=9,20 do fr[i][1].ph = i*0.8 end
  else
    local T = TIME.attack
    add(lerp(base,k[1],0.6),T[1]); add(k[1],T[2]); add(lerp(k[1],k[2],0.7),T[3]); add(k[2],T[4])
    add(k[3],T[5],hitfx(1)); add(k[4],T[6],hitfx(2)); add(P(k[4],{w=2.8}),T[7],hitfx(3)); add(lerp(k[4],k[5],0.6),T[8],hitfx(4)); add(k[5],T[9])
    add(lerp(k[5],k[6],0.6),T[10]); add(k[6],T[11]); add(lerp(k[6],base,0.6),T[12])
    for i=12,15 do fr[i][1].atk = true end; for i=9,20 do fr[i][1].ph = i*0.8 end
  end
  local st, up = M.stride or 7.2, M.lift or 3.6
  for i=0,7 do local t = i/8*2*pi
    local function foot(q, x) return {x+cos(q)*st, 58-max(0,-sin(q))*up} end
    add(P(base,{b=base.b+abs(cos(t))*1.2,u=base.u+1.4,w=1.5+sin(t*2)*0.35,ph=t,nf=foot(t,30.5),ff=foot(t+pi,32.5),sk=-1+sin(t)*(M.robe and 0.9 or 0.4),nh=sh(base.nh,0.6-cos(t)*(two and 0.6 or 1.6),0),fh=base.fh and sh(base.fh,0.6+cos(t)*1.2,abs(sin(t))*0.5)}),.1) end
  local function spurt(n)
    if M.dry then return fx(function() for i=1,8 do local a = i*2.4; ball(35+cos(a)*(3+n*2),27+dy+sin(a)*(2+n)+n*n*0.6,1.1/n^0.5,0.9/n^0.5,M.dry,i%3) end end) end
    return fx(function() drops(35,28+dy,8,n,M.goo or GOUT,5) end) end
  local hurt = still(P(base,{u=-4,hd=-2,b=base.b+1.6,ha=14,blink=true,w=-2,nh=sh(base.nh,-3,-3),fh=base.fh and sh(base.fh,-4,3),nf={21,58},ff={39,58},sk=1}))
  add(hurt,TIME.hit[1],spurt(1)); add(P(hurt,{u=-5,ha=17}),TIME.hit[2],spurt(2)); local z = lerp(hurt,base,0.6); z.blink=nil; add(z,TIME.hit[3],spurt(3))
  -- 쓰러짐: 무릎이 풀리고 앞으로 엎어짐. ground = 무기는 땅에 떨어져 있음
  local C = still(P(base,{b=6,u=1,ha=-8,blink=true,w=-1,nf={20,58},ff={42,58},nh=sh(base.nh,-2,6),fh=base.fh and sh(base.fh,-3,8),sa=two and (base.sa-10) or -40}))
  local D = still(P(base,{b=9.5,u=4,hd=2,hy=1.5,ha=-20,blink=true,w=0.4,nf={17,58},ff={43,58},kn={25,56.4},kf={42.6,48},nh={34,47},ns=1,fh={42,46},fs=1,na=-70,fa=-70,sa=-60,ground=true,lay=true})); D.two = nil
  add(C,TIME.down[1]); add(D,TIME.down[2])
  local L = M.lie or {}
  local lie = still(P(base,{b=0,u=0,hd=1,ha=-6,blink=true,noface=true,w=0,nf={28,59},ff={36,58},nh={40,14},ns=1,fh={41,30},fs=1,na=80,fa=60,sa=80,sk=0,ground=true,lay=true})); lie.two = nil
  add(P(lie,{xf=topple(58,-26+(L.x or 0),-8+(L.y or 0)),nh={40,20}}),TIME.down[3]); add(P(lie,{xf=topple(87,-40+(L.x or 0),-13+(L.y or 0))}),TIME.down[4])
  local tags = {}; for i, t in ipairs(BASE_TAGS) do tags[i] = t end
  local function tag(n, c) tags[#tags+1] = {n, #fr-c+1, #fr} end
  if M.kneel~=false then -- 제압: 무릎 꿇고 두 손을 뒤로
    local K = P(D,{nh={24,43},ns=-1,fh={40,45},ha=-14}); local C2 = P(C,{ground=true,lay=true}); C2.two = nil
    add(C2,.1); add(P(K,{b=10.3}),.12); add(K,.6); tag("kneel",3) end
  if M.boss then
    local a, b2 = hex(M.mote and M.mote[1] or "#F0E0B8"), hex(M.mote and M.mote[2] or "#907850"); local W2 = P(k[2], M.cast)
    for i=0,3 do local t = (i%2==0) and 0.4 or -0.4; local q = polar(W2.nh, W2.sa or 90, M.tipat or 14)
      add(P(W2,{nh=sh(W2.nh,t*0.7,0),b=(W2.b or 0)+1+abs(t),u=(W2.u or 0)-0.6,w=-1.4-t,ph=i*1.6,atk=true,glow=1}),.12,gather(i,{q[1],q[2]+dy*0.6},a,b2,24)) end; tag("cast",4)
    add(P(k[3],{atk=true}),.06,smashfx(1,F,dy,reach,M.mote)); add(P(k[4],{atk=true,b=(k[4].b or 0)+0.8}),.08,smashfx(2,F,dy,reach,M.mote)); add(P(k[4],{atk=true,b=(k[4].b or 0)+1.2,w=2.4}),.16,smashfx(3,F,dy,reach,M.mote))
    add(k[5],.1); add(k[6],.1); add(lerp(k[6],base,0.6),.1); tag("strike",6)
  end
  if M.more then M.more(add, tag, base, k) end
  output(name, fr, tags, V.ranged and 15 or 13)
end
