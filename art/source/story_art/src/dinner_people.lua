-- 첫 저녁 식사: 앉은 사람 여섯 + 선 세바스. 밤 전투 그림 (hero_night · enemy_night)의 붓과 부품을 읽어서만 씀 (그쪽 파일은 안 고침)
-- 칸 80×64, 기준점 (40, 50) = 식탁 먼 쪽 모서리. 몸은 그 줄에서 잘려 있고 팔만 식탁 위로 내려옴 → 식탁보다 뒤에 그리면 안 되고 앞에 그림
local DIR = SRC:gsub("src/$", "")
local ME = SRC
SRC = ME.."../../battle_dot/enemy_night/src/"; BIG = false
for _, f in ipairs{"kit","anim","parts","heads","moves","beasts","people","folk","folk2","folk3","folk4","creatures"} do dofile(SRC..f..".lua") end
SRC = ME
local HERO = ME.."../../battle_dot/hero_night/"
local CUT = 70               -- 144×116 칸에서 식탁 모서리
local px = app.pixelColor
local floor, abs, min, max, sin = math.floor, math.abs, math.min, math.max, math.sin
-------------------------------- 색 (주민 그림의 색을 차분하게)
local BLOND = ramp("#E2BC6C","#B98C44","#875F30","#583C24","#382619")
local ORANG = ramp("#C98048","#A05C32","#724025","#4A2B1E","#2D1C17")
local APRON = ramp("#9C7450","#765438","#543A2A","#38271F","#241A17")
local CAPB  = ramp("#8E9CB8","#66748F","#475169","#2F364A","#1F2434")
local REDT  = ramp("#A84A42","#803230","#5A2326","#3C191E","#271318")
local PURH  = ramp("#80588E","#5E3E6C","#432C50","#2D1F38","#1E1626")
local PURD  = ramp("#8E66A8","#6A4884","#4A335F","#322442","#211A2C")
local CARR  = ramp("#E08C44","#B4622C","#824321","#552D1B","#361E16")
local WSKN  = ramp("#EEC8A6","#CC9C7A","#9A6E58","#664840","#40302E")
local WHITE = ramp("#EEE8DC","#CEC4B8","#9C928E","#686068","#443E48")
local COATB = ramp("#5C5868","#3A3644","#26232E","#18161E","#100E14")
local REDV  = ramp("#A83440","#7C1E2A","#54141F","#360E17","#220A11")
local SILVH = ramp("#ECEAEC","#C4C2C8","#94929C","#65636F","#42404B")
local function T2(b,i,H,o) return TN(b,i,H,o) end
local LADY = {idle={"..bb....bb...",".b........b..",".............",".EEEE...EEE..","..WiH...iH...","..wiH...iH...","...q.........",".pp....s..p..",".............","......mm....."},
  blink={"..bb....bb...",".b........b..",".............",".............",".............",".EEEE...EEE..","...q.........",".pp....s..p..",".............","......mm....."}}
local function lady(E, sk) local S = E.S
  S({{-5.8,-15.6},{7.6,-15.6},{8.2,-9.4},{7.8,-6},{6.2,-3},{4,-0.8},{2.6,-0.2},{1,-0.7},{-3,-3.8},{-5.4,-7},{-6,-10}}, sk[3])
  S({{-5.2,-15.6},{7.6,-15.6},{8.2,-9.4},{7.7,-6},{6,-3.2},{3.8,-1.2},{2.4,-0.9},{-1.6,-4},{-4.4,-7.4},{-5,-10}}, sk[2])
  S({{-3.8,-13},{7.2,-13},{7.8,-9.4},{7.2,-6.2},{5.4,-3.6},{3.2,-1.9},{1.8,-2},{-1.8,-5},{-3.4,-8}}, sk[1])
  S({{-5.8,-15.6},{7.6,-15.6},{8.2,-12.8},{5,-12},{1,-12.4},{-3,-11.8},{-6,-12.2}}, sk[2]) end
local LT = {p="#DC9A80",m="#B4604E",w="#CDB6A4"}
-------------------------------- 머리
function EHEAD.tobin(E) local p, R = E.p, E.R
  E.sidehair(BLOND,3,-3); E.B(-0.4,-13.6,9,9,BLOND,1); E.face(DSKN); E.ear(DSKN); E.beard(BLOND,1.9,9)
  E.crown(BLOND,{back=6,bang={{-6,-9,1.3},{-3.4,-12.6,1.2},{-0.4,-13.4,1.2},{3,-14,1.1},{6.2,-13.4,1.1},{8.8,-11,1.2}}})
  for i=0,3 do R({-4+i*2.8,-20.6},{-5.4+i*2.8,-22.4},{-6.4+i*3,-23.6},{-8.4+i*3.6,-24.4-(i%2)*1.2+(i==0 and 2 or 0)},1.3,1.0,0.1,BLOND,{k=i%2}) end
  return facing("calm",p), T2("#8A6430","#8A7A54","#3E3224") end
function EHEAD.hans(E) local p, R = E.p, E.R
  E.sidehair(NUTB,3,-3); E.B(-0.4,-13.4,8.8,8.8,NUTB,1); E.face(DSKN); E.ear(DSKN); E.mouth(DSKN)
  for i=0,6 do local x = -4+i*1.9; R({x,-2.4-abs(i-3)*0.5},{x+0.2,-1.6},{x+0.3,-1},{x+0.6,0-abs(i-3)*0.4},0.5,0.5,0.1,NUTB,{k=i%2}) end
  for i,z in ipairs{{-4.4,-10.4},{-1,-12},{3.4,-12.4},{7.4,-11.4}} do E.LK({z[1],-15},{z[1],-14},{z[1]+0.3,-12.6},{z[1]+0.8,z[2]},1,NUTB,{k=i%2}) end
  E.B(-0.4,-16.8,9.4,6.4,CAPB,0); R({-9,-12},{-10.8-E.fl,-12},{-11,-9},{-10,-7},1.4,1.6,0.4,CAPB,{k=1}); R({-9,-13.4},{-3,-15.2},{4,-15.2},{9,-13.8},1.2,1.4,1.2,MUST,{k=1}); R({-6,-20},{-4,-22},{-1,-22.6},{1,-22.6},0.4,0.6,0.2,CAPB,{k=-1})
  return facing("calm",p), T2("#4A3426","#7C6A48","#33281E") end
function EHEAD.greta(E) local p = E.p
  E.B(-0.8,-13.4,9.6,9.6,PURH,1)
  for i=0,5 do E.LK({-4,-19+i},{-10.4,-15+i*1.4},{-10.8,-6+i},{-9.6+i*1.2,5+i*0.8+E.sw*0.4},1.9,PURH,{k=i%2,shine={0.25,0.42}}) end
  lady(E,WSKN)
  E.crown(PURH,{back=8,bang={{-7,-3,1.5},{-5,-8.4,1.3},{-2.6,-11.4,1.2},{0.2,-12.8,1.1},{5.6,-13,1},{7.8,-9.8,1.2},{9.4,-4,1.3}}})
  return p.blink and LADY.blink or LADY.idle, T2("#4C3458","#7A5C8C","#3A2846",LT), -4.6, -12.2 end
function EHEAD.elsie(E) local p, R = E.p, E.R
  E.B(-0.8,-13.4,9.2,9.4,CARR,1); E.sidehair(CARR,4,-1)
  E.B(-9.6,-13,3.4,3.4,CARR,0); R({-12,-13},{-10,-11.6},{-8.6,-12},{-7.6,-14},0.3,0.4,0.3,CARR,{k=2})   -- 뒤로 묶은 머리
  lady(E,WSKN)
  E.crown(CARR,{back=7,bang={{-6.8,-5,1.4},{-4.6,-9.6,1.3},{-2,-12.2,1.2},{1,-13,1.1},{5.4,-13.4,1},{8.2,-9.6,1.2}}})
  R({-8.8,-15},{-4,-20.6},{3,-21.4},{8.6,-17},0.7,0.9,0.7,WHITE,{k=0})
  return p.blink and LADY.blink or LADY.idle, T2("#9A5428","#7E9050","#3A4426",LT), -4.6, -12.2 end
function EHEAD.sebas(E) local p, R = E.p, E.R
  E.sidehair(SILVH,3,-4); E.B(-0.6,-13.8,8.8,8.8,SILVH,1); E.face(PSKN); R({-6.4,-9.4},{-8.4,-10.4},{-9.4,-11.6},{-10.4,-13.2},1,1.2,0.2,PSKN,{k=1})
  E.crown(SILVH,{back=5,x=4.4,bang={{-5.8,-12.4,1.3},{-3.4,-15,1.1},{8.6,-13.4,1.1}}})
  R({3.2,-4},{1.8,-4.8},{0.6,-4.6},{-1.2,-3.6},0.6,0.95,0.15,SILVH); R({3.6,-4},{5,-4.8},{6,-4.4},{7.4,-3.4},0.6,0.85,0.15,SILVH); R({1.8,-1.8},{2.6,-1.6},{3.6,-1.6},{4.4,-1.9},0.25,0.3,0.25,PSKN,{k=3})
  E.after = function(im, P) local g = hex("#C89A48"); for _, q in ipairs{{-3.4,-7},{-2.4,-6.4},{-1.4,-6.4},{-0.4,-7},{0.6,-8},{4,-8},{4.6,-6.8},{5.6,-6.4},{6.6,-6.8},{-4.4,-8.2},{-5.8,-8.6}} do P(q[1],q[2],g) end end
  return facing("old",p), T2("#A8A4A8","#8A94A0","#444C58",{q="#B08870",s="#A07458"}) end
-------------------------------- 몸
local function lineneck(c, rp) return brush(function() bar(c.S(32.6,17.5),c.S(32.4,23),1.9,1.9,2.3,rp,{k=1}) end) end
local function mug(q) return brush(function() local x, y = q[1], q[2]; ribbon({x+1.6,y-1.4},{x+3.8,y-1.6},{x+3.8,y+1},{x+1.6,y+0.9},0.35,0.4,0.35,IRON); mass({{x-1.8,y-2.4},{x+1.8,y-2.4},{x+1.7,y+1.8},{x-1.7,y+1.8}},WOOD); bar({x-1.9,y-1.3},{x+1.9,y-1.3},0.3,0.35,0.3,IRON,{k=0}); bar({x-1.8,y+1},{x+1.8,y+1},0.3,0.35,0.3,IRON,{k=1}); ribbon({x-1.6,y-2.6},{x-0.6,y-3.2},{x+0.6,y-3.2},{x+1.6,y-2.6},0.5,0.5,0.5,WHITE) end) end
local function spoon(h, a) return brush(function() bar(polar(h,a+180,2),polar(h,a,4),0.32,0.32,0.32,WOOD); ball(polar(h,a,5)[1],polar(h,a,5)[2],1.1,0.9,WOOD,0) end) end
local function bread(q) return brush(function() ribbon({q[1]-2.6,q[2]},{q[1]-1.4,q[2]-1},{q[1]+1.4,q[2]-1},{q[1]+2.8,q[2]},1.1,1.7,1,MUST,{k=-1}); for i=-1,1 do bar({q[1]+i*1.6-0.4,q[2]-1.8},{q[1]+i*1.6+0.4,q[2]-0.4},0.24,0.3,0.24,MUST,{k=2,clip=true}) end end) end
local PEOPLE = {
  tobin = {skin=DSKN, arm={up=ORANG,hand=DSKN,w=1.1}, dim={tw=1.08}, nh={31.4,36.6}, fh={41.6,36.8}, coat=function(c) local S=c.S; torso2(c,ORANG); mass({S(30.6,20.6),S(35,20.6),S(33.4,24.6)},DSKN)
      mass({S(28.4,26.4),S(36.6,26.4),S(37.4,42),S(27.6,42)},APRON); bar(S(28.6,26.6),S(27.4,21.6),0.6,0.6,0.6,APRON); bar(S(36.4,26.6),S(36.8,21.6),0.6,0.6,0.6,APRON,{k=1}); bar(S(28.6,26.8),S(36.4,26.8),0.35,0.4,0.35,APRON,{k=-1,clip=true}); fold(S(31,28),S(31.6,33),S(31,40),APRON,0.4) end,
    item=function(c) return mug({43,34.6}) end, over=true},
  hans = {skin=DSKN, arm={up=REDT,hand=DSKN}, dim={}, nh={30.6,36.4}, fh={42.4,35.4}, coat=function(c) local S=c.S; torso2(c,REDT); mass({S(30.4,20.6),S(35.2,20.6),S(33.2,26.6)},LINEN); for i=0,1 do bar(S(31.6,23+i*1.7),S(34.6,23.2+i*1.7),0.25,0.28,0.25,HIDE,{clip=true}) end; fold(S(28.4,24),S(29,30),S(28.4,37),REDT,0.45); strap(S(26,24.4),S(37.2,35),LEATH) end,
    item=function(c) return spoon({42.4,35.4},70) end},
  greta = {skin=WSKN, arm={up=PURD,low=WHITE,hand=WSKN,w=0.88}, dim={tw=0.9}, nh={33.4,36.6}, fh={38.6,36.8}, coat=function(c) local S=c.S; torso2(c,PURD); mass({S(29,21),S(36,21),S(33,26.4)},WHITE); mass({S(30.8,20.6),S(35,20.6),S(33,24)},WSKN); fold(S(28.4,25),S(29.6,31),S(28.6,37),PURD,0.45); fold(S(36.6,25),S(35.8,31),S(36.4,37),PURD,0.4,true); belt(S(26.6,35),S(37.6,35),MUST,0.6) end},
  elsie = {skin=WSKN, arm={up=CAPB,low=WHITE,hand=WSKN,w=0.88}, dim={tw=0.9}, nh={34,36.4}, fh={43,36}, coat=function(c) local S=c.S; torso2(c,CAPB); mass({S(28.6,24.6),S(36.6,24.6),S(37.4,42),S(27.4,42)},WHITE); bar(S(28.8,25),S(28,21.6),0.7,0.7,0.7,WHITE); bar(S(36.4,25),S(36.4,21.6),0.7,0.7,0.7,WHITE,{k=1}); fold(S(31,26),S(31.6,32),S(30.8,40),WHITE,0.4); mass({S(30.8,20.6),S(35,20.6),S(33,24)},WSKN) end,
    item=function(c) return bread({39,35}) end, over=true},
}
local function cut(im) for y=CUT,H-1 do for x=0,W-1 do im:drawPixel(x,y,0) end end; return im end
local function wipe(im, f) for y=0,H-1 do for x=0,W-1 do if f(x,y) then im:drawPixel(x,y,0) end end end; return im end
local function seated(name, p) local D = PEOPLE[name]; p = P({nh=D.nh,fh=D.fh}, p); local c = bodyframe(p, D.dim); local S = c.S
  local body = {{"body", cut(brush(function() D.coat(c) end))}, {"neck", lineneck(c, D.skin)}, {"head", headat(name, c)}}
  local fa = arm2(c, S(38.2,25.4), p.fh, -1, D.arm, 1); local na = arm2(c, S(26.2,26), p.nh, 1, D.arm, 0)
  local L = {}; for _, l in ipairs(body) do L[#L+1] = l end
  if D.item and not D.over then L[#L+1] = {"item", D.item(c)} end
  L[#L+1] = {"arm_far", fa}; if D.over then L[#L+1] = {"item", D.item(c)} end; L[#L+1] = {"arm_near", na}
  return L end
-------------------------------- 브람: 얼굴 · 털깃은 hero_night 그림의 도트를 그대로, 몸과 팔만 다시
local BRAM = Image{fromFile=HERO.."bram.png"}
local GREEN = ramp("#54704C","#3C5638","#283C29","#1A271D","#111915")
local BSKN = ramp("#F0CCA6","#D8A078","#A87058","#6C463A","#402C28")
local function bramhead(dx, dy, gaze)
  local im = Image(W,H,ColorMode.RGB); local EDGE = {[46]=43,[47]=42,[48]=41,[49]=39}
  local function src(x,y) if x<0 or y<0 or x>=W or y>60 then return 0 end
    if x < (y<44 and 45 or y<46 and 44 or EDGE[y] or y>=55 and 39 or 38) or x>69 or (x==69 and y>56) then return 0 end
    local c = BRAM:getPixel(x,y); if px.rgbaA(c)==0 then return 0 end
    if y>=56 then local r,g,b = px.rgbaR(c),px.rgbaG(c),px.rgbaB(c); if max(r,g,b)-min(r,g,b)>26 or r+g+b<250 then return 0 end end
    return c end
  local function head(x,y) return y<50 and x>=43 and x<=67 and (y<46 or x>=48+(y-46)*1.5 and x<=66-(y-46)*1.5) end
  for y=0,H-1 do for x=0,W-1 do local c = src(x,y); if px.rgbaA(c)>0 then im:drawPixel(x,y+dy,c) end end end
  if gaze then local o = im:clone()   -- 고개 숙임: 머리만 한 칸 아래 · 앞, 눈꺼풀을 내림
    for y=20,49 do for x=40,69 do if head(x,y) then im:drawPixel(x+dx,y+dy,0) end end end
    for y=0,H-1 do for x=0,W-1 do if y>=46 and not head(x,y) and px.rgbaA(src(x,y))>0 then im:drawPixel(x,y+dy,src(x,y)) end end end
    for y=0,52 do for x=40,69 do if head(x,y) and px.rgbaA(src(x,y))>0 then im:drawPixel(x+1,y+dy+2,src(x,y)) end end end end
  return im end
-- 개 밥그릇 셋을 포갬: 바닥이 넓고 나지막한 그릇 (맨 앞 것에 뼈다귀 표시). 빛깔은 빈 개집 앞 그릇과 같음
local BOWLS = {"..hhhhhhhhh..",".hkkkkkkkkkm.",".mhmmmmmmmdd.","..ooooooooo..",".HHHHHHHHHHN.",".NHNNNNNNNnn.","..ooooooooo..",".hhhhhhhhhhm.",".mhmBmmmBmmd.","mhmmBBBBBmmdd","mmmmBmmmBmddd",".ooooooooooo."}
local BWL = LGD{h="#D4D8E0",m="#8E96A4",d="#565E6E",k="#2E1C1A",o="#1A1012",H="#EAA874",N="#B26C40",n="#6C422E",B="#33303C"}
local function bowls(q) local im = nothing(); local z = tp(q); rows(im, floor(z[1]+0.5)-6, floor(z[2]+0.5)-9, BOWLS, BWL); return im end
local function bram(p) p = P({nh={31,36.4},fh={41.4,36.6}}, p); local c = bodyframe(p, {tw=1.12,aw=1.05}); local S = c.S
  local A = {up=GREEN,low=LEATH,hand=BSKN,w=1.12}
  local body = cut(brush(function() torso2(c,GREEN); strap(S(27,23),S(37,34),LEATH); strap(S(37.6,23),S(28,34),LEATH) end))
  stamp(body,S(31.2,28),{"MMm","M.m","mmm"},BKR)
  local L = {{"body",body},{"arm_far",(arm2(c,S(38,26),p.fh,-1,A,1))}}
  L[#L+1] = {"arm_near",(arm2(c,S(26.4,26.6),p.nh,1,A,0))}
  if p.bowl then L[#L+1] = {"bowl",bowls(p.bowl)} end
  L[#L+1] = {"head",bramhead(0,floor((p.b or 0)*1.5+0.5),p.gaze)}
  return L end
-------------------------------- 미라벨: hero_night 대기 8장의 도트 그대로. 든 손만 빼고 (손은 무릎 위 = 식탁 아래)
local MIRA = Image{fromFile=HERO.."mirabel_sheet.png"}
local function mirabel(f) local im = Image(W,H,ColorMode.RGB)
  for y=0,CUT-1 do for x=0,69 do local c = MIRA:getPixel(x+(f-1)*W,y); if px.rgbaA(c)>0 then if x==69 and y>52 then c = INK end; if x>=56 and x<=60 and y>=49 and y<=53 and px.rgbaR(c)>px.rgbaG(c)+45 then c = hex(y<=50 and "#B98C90" or "#2A2030") end; im:drawPixel(x,y,c) end end end; return im end
-------------------------------- 세바스: 서서 두 손을 앞에 모음, 팔에 흰 수건
local function sebas(p) p = P({nh={32.6,37.2},fh={36,36.8},nf={28.4,58},ff={35.6,58}}, p); local c = bodyframe(p, {tw=0.96,aw=0.92}); local S = c.S
  local lf, ln = legs2(c, {pants=COATB,boot=COATB,cuff=COATB})
  local tail = brush(function() mass({S(26,34),S(30,36),c.T(28.6,50),c.T(24.4,51)},COATB,{k=1}) end)
  local coat = brush(function() torso2(c,COATB); mass({S(30,21),S(36.4,21),S(37,30),S(36,37.6),S(33,39.4),S(30,37.6),S(29.6,30)},REDV); mass({S(31,20.6),S(35.8,20.6),S(33.4,27)},WHITE); ribbon(S(33.2,21.4),S(33,23),S(33.6,25),S(33.2,27.4),0.8,1.1,0.4,COATB,{k=0})
    for i=0,2 do local q=S(33.4,29.4+i*2.6); dot(q[1],q[2],0.4,GOLD,-1) end; ribbon(S(30.4,31),S(31.4,33.4),S(32.6,33.4),S(33.4,32),0.2,0.24,0.2,GOLD,{clip=true}); fold(S(29.4,21.6),S(29.2,30),S(29.6,38),COATB,0.4) end)
  local col = brush(function() for i=-1,1,2 do ribbon(S(33.2,21.4),S(33.2+i*1.4,20.6),S(33.2+i*2.4,20.4),S(33.2+i*3,21.6),0.6,0.9,0.4,WHITE,{k=i>0 and 1 or 0}) end end)
  local A = {up=COATB,hand=WHITE}
  local towel = brush(function() mass({{27,34},{31,34.6},{31.2,43},{26.8,42.6}},WHITE); fold({29,35},{29.2,39},{28.8,42.4},WHITE,0.35) end)
  return {{"tail",tail},{"leg_far",lf},{"leg_near",ln},{"body",coat},{"neck",lineneck(c,PSKN)},{"collar",col},{"head",headat("sebas",c)},{"arm_far",(arm2(c,S(38.2,25.4),p.fh,-1,A,1))},{"arm_near",(arm2(c,S(26.2,26),p.nh,1,A,0))},{"towel",towel}} end
-------------------------------- 빛: 오른쪽 화덕 (따뜻한 테두리), 왼쪽 끝은 차고 어둡게. flip 뒤에 비춤
local function A(im,x,y) return x>=0 and y>=0 and x<im.width and y<im.height and px.rgbaA(im:getPixel(x,y))>0 end
local function flip(im) local o = Image(im.width,im.height,ColorMode.RGB); for y=0,im.height-1 do for x=0,im.width-1 do o:drawPixel(im.width-1-x,y,im:getPixel(x,y)) end end; return o end
local function relight(im, m, rim, amt, ready) local s, o = im:clone(), im:clone(); local ink = hex("#120B0F")
  for y=0,im.height-1 do for x=0,im.width-1 do if A(s,x,y) then local c = s:getPixel(x,y); local r,g,b = px.rgbaR(c)*m[1],px.rgbaG(c)*m[2],px.rgbaB(c)*m[3]
      local lum = r+g+b; local edge = false
      if ready then edge = lum>100 and A(s,x-1,y) and (not A(s,x+2,y)) else edge = not A(s,x+1,y) and A(s,x-1,y) end
      if edge then r,g,b = r+(rim[1]-r)*amt, g+(rim[2]-g)*amt, b+(rim[3]-b)*amt end
      o:drawPixel(x,y,px.rgba(floor(min(255,r)),floor(min(255,g)),floor(min(255,b)),255)) end end end
  if not ready then for y=0,im.height-1 do for x=0,im.width-1 do if not A(s,x,y) and (A(s,x-1,y) or A(s,x+1,y) or A(s,x,y-1) or A(s,x,y+1)) then o:drawPixel(x,y,ink) end end end end
  return o end
-------------------------------- 내보내기
local B8 = {0,0,0.7,0.7,0.7,0.7,0,0}
local function crop(im, x0, y0, w, h) local o = Image(w,h,ColorMode.RGB); o:drawImage(im, Point(-x0,-y0)); return o end
local function export(name, frames, tags, o)   -- frames = {{그림, ms}}
  local w, h = o.w or 80, o.h or 64
  local sp = Sprite(w,h,ColorMode.RGB); sp.layers[1].name = "body"; local strip = Image(w*#frames,h,ColorMode.RGB); local shl
  for f, q in ipairs(frames) do if f>1 then sp:newEmptyFrame(f) end; sp.frames[f].duration = q[2]/1000
    local im = q[1]; if o.flip then im = flip(im) end; im = relight(im, o.m, o.rim, o.amt, o.ready)
    im = crop(im, o.x or 14, o.y or 20, w, h); if o.x==nil and o.flip then im = crop(flip(crop(relight(q[1],{1,1,1},{0,0,0},0,true),14,20,w,h)),0,0,w,h); im = relight(im,o.m,o.rim,o.amt,o.ready) end
    sp:newCel(sp.layers[1], f, im, Point(0,0)); strip:drawImage(im, Point((f-1)*w,0)) end
  for _, t in ipairs(tags) do local g = sp:newTag(t[2],t[3]); g.name = t[1] end
  sp:saveAs(DIR.."dinner_"..name..".aseprite"); sp:close(); strip:saveAs(DIR.."dinner_"..name.."_sheet.png"); print(name, #frames) end
local WARM, RIM = {1.04,0.95,0.86}, {255,176,96}
local function idle(fn) local r = {}; for f=1,8 do r[f] = {pile(fn({b=B8[f],ph=f*0.785,blink=(f==7)})), 180} end; return r end
local only = ONLY
local function go(n) return not only or only[n] end
for _, n in ipairs{"tobin","hans","greta","elsie"} do if go(n) then
  local left = n=="greta" or n=="elsie"; export(n, idle(function(p) return seated(n,p) end), {{"idle",1,8}}, {m=WARM,rim=RIM,amt=0.42,flip=left}) end end
if go("bram") then local fr = idle(bram)
  local up = {{nh={37,37.6},fh={45.6,37.6}},{nh={37,36.4},fh={46.2,36.4},bowl={41.6,36.8},b=0.3},{nh={37,35},fh={46.2,35},bowl={41.6,35},gaze=true}}
  for i, q in ipairs(up) do fr[#fr+1] = {pile(bram(q)), i==3 and 200 or 130} end
  for f=1,8 do local d = (f>=3 and f<=6) and 0.7 or 0; fr[#fr+1] = {pile(bram{b=d,nh={37,35+d*0.5},fh={46.2,35+d*0.5},bowl={41.6,35+d*0.5},gaze=true}), 260} end
  export("bram", fr, {{"idle",1,8},{"lift",9,11},{"hold",12,19}}, {m=WARM,rim=RIM,amt=0.42,flip=true}) end
if go("mirabel") then local fr = {}; for f=1,8 do fr[f] = {mirabel(f), 200} end
  export("mirabel", fr, {{"idle",1,8}}, {m={0.88,0.81,0.93},rim={214,112,110},amt=0.22,ready=true}) end
if go("sebas") then export("sebas", idle(sebas), {{"idle",1,8}}, {m={0.86,0.80,0.86},rim={230,140,100},amt=0.12,x=24,y=20,w=64,h=96}) end
