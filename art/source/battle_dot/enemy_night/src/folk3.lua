-- 망자 · 드워프 · 늑대인간
local BUCK = {"MMMm","M..m","mmmm"}
VIOL = ramp("#8A7C92","#5F5268","#433A4C","#2C2633","#1C1822")
AGED = ramp("#CFC6A4","#9C9274","#6C644F","#454034","#2B2824")

---------------------------------------------------------------- 구울: 굽은 등 · 긴 팔 · 찢어진 턱
local function ghoulhead(E, F, eye, o) o = o or {}; local p, R = E.p, E.R
  R({-6,-9},{-10,-12},{-14,-13},{-17,-16.6},1.6,1.9,0.1,F,{k=1}); R({-6.6,-9},{-10,-11.4},{-13,-12.4},{-15.6,-15.4},0.5,0.9,0.1,F,{k=3})
  E.B(-0.6,-14,8.8,8.2,F,0); E.S({{-6,-15.6},{7.8,-15.6},{8.6,-10},{7,-7},{8.4,-4.6},{5,-3},{-1,-4.4},{-5,-8}}, F[2]); E.S({{-2.8,-14},{7.4,-14},{8,-10},{5,-7.6},{-1,-8}}, F[1])
  R({-7.4,-18},{-4,-21},{0,-21.8},{3,-21},0.5,0.9,0.3,F,{k=-1}); for i=0,2 do R({-6+i*2.6,-20.4-i*0.4},{-5+i*2.6,-19},{-4.6+i*2.4,-18},{-4+i*2.2,-16.6},0.2,0.35,0.1,F,{k=2,clip=true}) end
  -- 퀭한 눈 · 뭉개진 코
  E.S({{-3.8,-12.2},{0,-12.6},{0.6,-9.4},{-1.4,-8},{-3.8,-9}}, F[5]); E.S({{3.2,-12.6},{7,-12.4},{7,-9},{4.8,-8},{3,-9.6}}, F[5]); R({-4.4,-12.8},{-2,-13.8},{0,-13.4},{1,-12},0.6,0.8,0.5,F,{k=0}); R({2.4,-12},{4,-13.8},{6,-13.6},{7.8,-12.4},0.6,0.8,0.5,F,{k=0}); E.S({{1.6,-7.6},{2.8,-8.2},{3.6,-7.4},{3.2,-6.4},{2,-6.6}}, F[5])
  -- 턱
  local j = p.atk and 5.4 or p.blink and 1 or 2.4
  E.S({{-2.6,-5.6},{7.8,-5},{7,-2.6+j},{4,0.2+j},{0.6,-0.8+j},{-2,-3}}, hex("#2A1014")); R({-3.8,-6.6},{-2.8,-2+j*0.6},{1,0.4+j},{4,0.8+j},1.3,1.4,1.1,F,{k=1}); R({4,0.8+j},{6,0.4+j},{7.4,-1.6+j},{7.8,-3.6+j*0.5},1.1,1.1,0.6,F,{k=2}); R({-2.4,-5.8},{1,-5.6},{5,-5.4},{8,-5.4},0.7,0.8,0.6,F,{k=0})
  E.after = function(im, px) local t = hex("#D8CDA4"); for i=0,4 do px(-1+i*1.8,-4.4,t); if i%2==0 then px(-1+i*1.8,-3.4,t) end; px(0.4+i*1.4,-1.4+j,hex("#A89C78")) end
    if p.blink or XF then return end; for _, x in ipairs{-1.8,5} do px(x,-10.4,hex(eye)); px(x+1,-10.4,hex("#FFF6C8")); end end
end
local function ribs(c, F, n) local S = c.S; for i=0,(n or 4) do local y = 25.4+i*2.3; ribbon(S(33,y-0.4),S(30.4,y-0.2),S(28,y+0.8),S(26.8,y+2.4),0.2,0.45,0.2,F,{k=2,clip=true}); ribbon(S(33.8,y-0.4),S(36,y-0.2),S(37.4,y+0.6),S(38,y+2),0.2,0.4,0.2,F,{k=2,clip=true}); ribbon(S(33,y+0.5),S(30.4,y+0.7),S(28.2,y+1.6),S(27.2,y+3),0.1,0.3,0.1,F,{k=-1,clip=true}) end; bar(S(33.4,23.6),S(33.2,33),0.25,0.4,0.2,F,{k=2,clip=true}) end
local function hunch(c, F) local S = c.S; return brush(function() ribbon(S(24.6,30),S(22.6,24),S(25.6,18),S(33,19.4),2.6,4,2.2,F,{k=0}); for i=0,4 do local q = S(23.4+i*1.5,26.6-i*2.1); ball(q[1]-0.8,q[2]-0.8,0.8,0.7,F,-1) end end) end
local GH = {tw=0.92,sy=27,hy=41,hw=1.06,lw=0.84,aw=0.82,al=9.6,hx=3.4,hdy=1.4}
MOVES.ghoul = {kind="claw", fx="rot", kneel=false, goo=ramp("#8A9A50","#5E6C34","#3E4824","#282E1A","#181C12"), dy=5, lie={y=1}}
person("ghoul", {dim=GH, neck=false, legs={pants=ROT,style="bare"}, arm={up=ROT,hand=ROT,claw=7.4},
  back=function(c) return hunch(c,ROT) end,
  coat=function(c) local S = c.S; skirt(c,49,1.6,5,3.4,RAGC,{k=1}); torso2(c,ROT); ribs(c,ROT,4); mass({S(26.6,23),S(29,21.4),S(30.6,27),S(30,33),S(27,36),S(26,30)}, RAGC, {k=1}); fold(S(28.4,23),S(28.6,29),S(28,34),RAGC,0.4); belt(S(26.6,37.4),S(37.6,37.4),FUR,0.8) end,
  after=function(im,c) stain(im,c.S(35,29),1.8,3); stain(im,c.T(33,44),1.8,6) end,
  collar=function(c) local S = c.S; return brush(function() bar(S(31,21),S(35,18.6),2.2,2.1,2,ROT,{k=1}); for i=0,1 do bar(S(31+i*1.6,21.6),S(34+i*1.4,18.6),0.25,0.3,0.2,ROT,{k=2,clip=true}) end end) end,
  head=function(E) return ghoulhead(E,ROT,"#D8E060") end})

---------------------------------------------------------------- 굶주린 구울 (영지 사건): 더 마르고 창백, 해진 셔츠
MOVES.starving_ghoul = {kind="claw", fx="pale", kneel=true, dy=6, base={b=3.4}, lie={y=1}}
person("starving_ghoul", {dim=P(GH,{tw=0.82,sy=28.4,lw=0.7,aw=0.68,hs=0.98}), neck=false, legs={pants=ROTP,style="bare"}, arm={up=ROTP,hand=ROTP,claw=6.4},
  back=function(c) return hunch(c,ROTP) end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,50,1.4,4,3,BROWN,{k=1}); torso2(c,ROTP); ribs(c,ROTP,5); mass(join({S(26,23),S(30,21.4),S(32,24),S(30.6,29)}, {S(31.4,34),S(29.6,33),S(29,37.6),S(27,35.6),S(25.4,38)}), LINEN, {k=1}); mass(join({S(35.6,21.4),S(38.6,23.6),S(39,30)}, {S(38,35.4),S(37,33),S(36.2,36),S(35.4,30)}), LINEN, {k=2}); belt(S(26.6,37.6),S(37.6,37.6),FUR,0.7) end,
  collar=function(c) local S = c.S; return brush(function() bar(S(31,21),S(35,18.6),1.9,1.8,1.8,ROTP,{k=1}); for i=0,2 do bar(S(30.6+i*1.4,21.6),S(33.8+i*1.2,18.6),0.25,0.3,0.2,ROTP,{k=2,clip=true}) end end) end,
  head=function(E) ghoulhead(E,ROTP,"#E8A848"); for i=0,4 do E.LK({-3+i*0.6,-20.6},{-8,-18+i*1.4},{-9.4-E.fl*2,-11+i*1.6},{-9.8+i*1.2-E.fl*4+E.sw,-4+i*1.8},0.75,GRYH,{k=i%2}) end end})

---------------------------------------------------------------- 유적 해골: 녹슨 투구 · 이 빠진 칼 · 깨진 방패
function skull(E, F, eye) local p, R = E.p, E.R
  E.B(-0.6,-14.6,9,8,F,0); E.S({{-6,-14},{7.6,-15},{8.4,-10},{7,-6.4},{5.6,-3.6},{-0.6,-4},{-4,-7.6}}, F[2]); E.S({{-2,-13.6},{7,-14},{7.6,-10},{5,-7},{0,-7}}, F[1]); R({-6,-19},{-3.4,-21.8},{0,-22.4},{3,-21.8},0.5,1,0.3,F,{k=-1})
  E.S({{-3.6,-12.6},{0.2,-13},{0.8,-9.4},{-1.2,-7.8},{-3.8,-9}}, hex("#14101A")); E.S({{3.2,-13},{7,-12.8},{7,-9.2},{5,-8},{3,-9.6}}, hex("#14101A")); E.S({{1.6,-8},{2.6,-9},{3.4,-7.8},{3,-6.4},{2,-6.4}}, hex("#1E1820")); R({-4.8,-7.8},{-3,-6.6},{-1,-6.4},{0.4,-5.6},0.6,0.8,0.4,F,{k=1})
  local j = p.atk and 3 or 0.6
  E.S({{-1.6,-4.4},{6,-4.2},{5.6,-2.6+j},{0,-2.6+j}}, hex("#1A141C")); R({-4.4,-7},{-3.8,-3+j},{-1,-0.6+j},{3,0+j},1,1.2,1.1,F,{k=1}); R({3,0+j},{5,-0.2+j},{6.2,-1.6+j},{6.6,-3.6+j*0.6},1.1,1,0.5,F,{k=2})
  local function a(im, px) for i=0,4 do px(-0.8+i*1.5,-4.4,F[1]); px(-0.8+i*1.5,-3.6,F[2]); px(-0.4+i*1.4,-2.2+j,F[2]) end; if p.blink or XF then return end; for _, x in ipairs{-2,4.8} do px(x,-10.4,hex(eye)); px(x+1,-10.4,hex(eye)); px(x+1,-11.2,hex("#FFFFFF")) end end
  E.after = a; return a end
function bonetorso(c) local S = c.S; bar(S(32.4,20),S(32,40),1.0,1.1,1.1,BONE,{k=2}); for i=0,7 do bar(S(31.2,21+i*2.5),S(33.6,21+i*2.5),0.45,0.5,0.45,BONE,{k=1}) end
  for i=0,5 do local y, z = 23+i*2.1, 1-abs(i-2)*0.09; ribbon(S(33.2,y),S(28-z,y-1.4),S(26.2-z*0.4,y+1.6),S(29.6,y+3.4),0.5,0.85,0.45,BONE,{k=i>3 and 1 or 0}); ribbon(S(33.6,y),S(37.6+z,y-1.2),S(39+z*0.3,y+1.4),S(36,y+3.2),0.45,0.75,0.4,BONE,{k=1+(i>3 and 1 or 0)}) end
  bar(S(33.4,22),S(33.4,31),0.8,0.9,0.6,BONE); ribbon(S(25.6,22.6),S(29,21),S(36,21),S(39,22.8),0.8,0.8,0.7,BONE); ribbon(S(27.6,38),S(29,41.4),S(35,41.6),S(37,38),1.4,1.8,1.2,BONE,{k=1}) end
MOVES.ruin_skeleton = {kind="slash", fx="pale", thick=3, kneel=false, dry=BONE, base={sa=30}}
person("ruin_skeleton", {dim={tw=0.94}, legs={style="bone"}, arm={style="bone",hand=BONE}, neck=false, gx=42,
  back=function(c) return cape2(c,VIOL,46,{n=5,amp=5,k=2}) end,
  coat=function(c) local S, T = c.S, c.T; bonetorso(c); mass(join({S(27,38),S(37.4,38),T(38,42)}, rag(T(38,48),T(27,49),4,4,3), {T(26.4,42)}), VIOL, {k=1}); belt(S(26.8,38),S(37.4,38),LEATH,0.9); bar(S(26,23.6),S(37,36),0.7,0.7,0.7,LEATH) end,
  farover=function(h,c) return brush(function() local q = {h[1]+1.4,h[2]+1.6}; ball(q[1],q[2],6,6.4,WOOD,1); for i=-1,1 do bar({q[1]+i*2.6,q[2]-6},{q[1]+i*2.6,q[2]+6},0.25,0.3,0.25,WOOD,{k=3,clip=true}) end; for i=0,11 do local a = i*30; if i~=2 and i~=3 then bar(polar(q,a,5.8),polar(q,a+30,5.8),0.75,0.8,0.75,IRNR,{k=(a>200 or a<40) and 1 or 0}) end end; ball(q[1],q[2],2,2,IRNR); shape({{q[1]+1,q[2]-7},{q[1]+6.6,q[2]-5},{q[1]+3,q[2]-2.4},{q[1]+2.4,q[2]-4.4}}, 0) end) end,
  weapon=function(h,a) return brush(function() local function V(t,d) return polar(polar(h,a,t),a-90,d) end; bar(V(-4,0),V(1.8,0),0.6,0.65,0.6,LEATH); ball(V(-4.6,0)[1],V(-4.6,0)[2],1,1,RST); shape({V(2.4,-1.4),V(20,-1.3),V(24.6,0.4),V(21,1.4),V(16,1.5),V(15,0.5),V(14,1.5),V(9,1.5),V(8.2,0.7),V(7.4,1.5),V(2.4,1.4)}, IRNR[2]); shape({V(2.4,0),V(24,0.3),V(21,1.4),V(16,1.5),V(15,0.5),V(14,1.5),V(9,1.5),V(8.2,0.7),V(7.4,1.5),V(2.4,1.4)}, IRNR[3]); for i=0,5 do local q = V(4+i*3.2,(i%3-1)*0.6); ball(q[1],q[2],0.9,0.7,RST,i%2) end; bar(V(2.4,-3.4),V(2.4,3.4),0.55,0.75,0.55,RST) end) end,
  head=function(E) local R = E.R; local a = skull(E,BONE,"#7FE0C8"); E.B(-0.6,-17,9.6,7.2,IRNR,0); E.S({{-10.4,-15.4},{-6,-16.8},{4,-17.2},{9.4,-16},{9.6,-14},{4,-15},{-5,-14.6},{-10.2,-13}}, IRNR[2]); R({-10,-13.2},{-5,-14.6},{4,-15},{9.4,-14.2},0.35,0.4,0.35,IRNR,{k=3}); R({1.4,-24.2},{3.6,-21},{4,-17},{3.6,-9},0.8,0.95,0.8,IRNR,{k=0}); R({-9.4,-14},{-10.4,-10},{-9,-6.6},{-6.6,-5},1.5,1.7,0.6,IRNR,{k=1}); for i=0,6 do E.B(-8+hash(i,2)*15,-22+hash(i,5)*6.6,1.1,0.8,RST,i%3) end; R({-3,-23},{-2,-20},{-3.4,-18},{-2.4,-16},0.2,0.35,0.1,IRNR,{k=4,clip=true}); E.after = a end})

---------------------------------------------------------------- 뼈 수도원장 (강한 몹)
MOVES.bone_abbot = {kind="chop", fx="rot", boss=true, robe=true, stride=4, lift=1, reach=3, thick=4.6, kneel=false, dry=BONE, mote={"#C8F09A","#6E9A4C"}, tipat=24, base={nh={39,40},sa=78,two=8}}
person("bone_abbot", {dim={tw=1.14,hw=1.02}, nolegs=true, legs={style="bone"}, arm={style="bone",hand=BONE,len=1.02}, neck=false, gx=36,
  cape=function(c) return cape2(c,VIOL,59,{n=7,amp=4.6,k=1,x=1.6}) end,
  coat=function(c) local S, T = c.S, c.T; robe(c,VIOL,nil,{amp=4.8,n=9,y=61}); mass({S(29,21),S(37,21),S(37.4,28),S(35.4,34),S(30,34),S(28,28)}, {VIOL[5],VIOL[5],VIOL[5],VIOL[5],VIOL[5]}); for i=0,4 do local y = 22.6+i*2.3; ribbon(S(33.2,y),S(29,y-1),S(28.6,y+1.2),S(30.4,y+2.6),0.5,0.75,0.4,BONE,{k=i>2 and 1 or 0}); ribbon(S(33.4,y),S(36.4,y-1),S(37,y+1),S(35.4,y+2.4),0.45,0.65,0.4,BONE,{k=1}) end; bar(S(33.2,21.4),S(33.2,33),0.8,0.8,0.6,BONE)
    for i=-1,1,2 do ribbon(S(32.8+i*4.6,22),S(32.8+i*4.4,30),T(32.8+i*4,42),T(32.8+i*4.8+c.sk,56),1.5,1.8,2,IVOR,{k=i>0 and 1 or 0}); ribbon(S(32.8+i*4.6,22),S(32.8+i*4.4,30),T(32.8+i*4,42),T(32.8+i*4.8+c.sk,55),0.2,0.35,0.3,GOLD); for j=0,2 do local q = T(32.8+i*(4.1+j*0.2),42+j*5); ball(q[1],q[2],0.9,0.9,GOLD,0) end end; belt(S(26,37.4),S(38.4,37.4),GOLD,0.9); local q = T(33,43); ball(q[1],q[2],2,1.9,BONE); dot(q[1]-0.7,q[2],0.5,BONE,4); dot(q[1]+0.7,q[2],0.5,BONE,4); bar(S(33,38),{q[1],q[2]-1.4},0.4,0.4,0.4,GOLD) end,
  collar=function(c) local S = c.S; return brush(function() bar(S(32.6,17),S(32.6,23),1.1,1,1.1,BONE,{k=1}); for i=0,1 do ribbon(S(23.6+i,25+i*2),S(26.6,21.4+i*2),S(29,20.6+i),S(30.4,19.6+i),1.9,2.2,1.3,VIOL,{k=i}); ribbon(S(41.4-i,25+i*2),S(39,21.4+i*2),S(36.6,20.6+i),S(35.2,19.6+i),1.8,2,1.2,VIOL,{k=1+i}) end; ribbon(S(23.4,27),S(26.4,23.4),S(28.8,22.4),S(30.2,21),0.4,0.45,0.4,GOLD); ribbon(S(41.4,27),S(39.2,23.4),S(36.8,22.4),S(35.4,21),0.4,0.45,0.4,GOLD) end) end,
  pauld=function(c) local S = c.S; return brush(function() ribbon(S(22.6,31.6),S(22,26),S(25.6,22.6),S(29,23.6),2.4,3.4,1.6,VIOL); ribbon(S(20.6,33),S(21.4,31),S(24,30.6),S(26.4,32),0.5,0.55,0.4,GOLD) end) end,
  weapon=function(h,a) return crozier(h,a,14,22,BONE,ramp("#F0FFD0","#B8E880","#6E9A4C","#3E5A30","#26361F"),nil) end,
  head=function(E) local a = skull(E,BONE,"#C8F060"); mitre(E,VIOL,GOLD,ramp("#F0FFD0","#B8E880","#6E9A4C","#3E5A30","#26361F")); E.R({-8,-12},{-9.4,-6},{-10-E.fl*2,0},{-11-E.fl*4+E.sw,7},1.2,1.5,1.3,VIOL,{k=1}); E.after = a end})

---------------------------------------------------------------- 드워프 공용
local DW = {tw=1.34,sy=33,hy=47,hw=1.1,lw=1.24,aw=1.22,al=6.6,hs=1.1,hx=0.2,hdy=1}
local function dwarfhelm(E, rp, trim) local R = E.R; E.B(-0.2,-17,9.4,7.4,rp,0); E.S({{-9.8,-15},{-5,-16.8},{4,-17.2},{9.6,-15.6},{9.6,-12.6},{4,-14},{-5,-13.8},{-9.8,-12}}, trim[2]); R({-9.6,-14.8},{-5,-16.6},{4,-17},{9.4,-15.4},0.35,0.4,0.35,trim,{k=-1}); R({-9.6,-12.2},{-5,-13.8},{4,-14},{9.4,-12.8},0.35,0.4,0.35,trim,{k=2}); R({1.6,-24.6},{3.8,-22},{4.4,-18},{4,-8.6},0.9,1.1,0.9,trim,{k=0}); for i=0,3 do E.B(-7+i*4.6,-14.4-(i==1 and 0.6 or i==2 and 0.6 or 0),0.7,0.7,rp,-1) end; R({-6,-21},{-4,-23},{-2,-23.6},{0,-23.6},0.5,0.8,0.3,rp,{k=-2}) end
local function braid(E, rp, x, y, n, tie, w) for i=0,n-1 do local X, Y = x+sin(i*0.7)*0.5-E.fl*i*0.9, y+i*2.2; E.R({X-1.6*w,Y},{X-1*w,Y+1.2},{X+0.6*w,Y+1.8},{X+1.4*w,Y+1.6},0.7*w,1.2*w,0.5*w,rp,{k=0}); E.R({X+1.6*w,Y+0.6},{X+1*w,Y+1.8},{X-0.4*w,Y+2.4},{X-1*w,Y+2.4},0.6*w,1*w,0.4*w,rp,{k=1}) end; E.B(x-E.fl*n*0.9,y+n*2.2+0.6,1.7*w,1.1,tie,0); for i=-1,1 do E.R({x+i*0.7-E.fl*n*0.9,y+n*2.2+1.4},{x+i-E.fl*n,y+n*2.2+2.6},{x+i*1.2-E.fl*n,y+n*2.2+3.4},{x+i*0.6-E.fl*n*1.1,y+n*2.2+4.6},0.7,0.7,0.1,rp,{k=i%2}) end end
local DSK2 = ramp("#DCA080","#B2765A","#824F40","#54332C","#352221")

---------------------------------------------------------------- 드워프 방패병
MOVES.dwarf_shield = {kind="slash", fx="ice", thick=4, dy=7, reach=-1, stride=5.6, lift=2.6, base={nh={21,38},ns=-1,fh={46,36},sa=98}, lie={y=-3}}
for i, q in ipairs{{46,34},{45,33},{40,37},{39,38},{41,37},{45,36}} do MOVES.dwarf_shield[i] = {fh=q} end
person("dwarf_shield", {dim=DW, legs={pants=GREY,boot=IRON,cuff=COPR,knee=IRON}, arm={up=IRON,low=LEATH,hand=GLOVE,style="plate"}, neck=false, gx=46,
  coat=function(c) local S = c.S; skirt(c,51,2,4,0.8,IRON,{k=1}); torso2(c,IRON); cuirass(c,IRON,COPR); belt(S(25.8,37),S(38.4,37),LEATH,1.6); end,
  after=function(im,c) mailskirt(im,c,42.6,53,IRON); badge(im,c.S(31,36),{"MMMMm","M...m","mmmmm"},GBK) end,
  farover=function(h,c) return shield2({h[1]+1.6,h[2]+0.6}, 7.2, 11.6, IRON, COPR, GOLD) end,
  weapon=function(h,a) return hammer2(h,a,3.4,11,0.78,IRON,WOOD,COPR) end, pauld=function(c) return pauldron2(c,false,IRON,3,3.8,COPR) end,
  head=function(E) local p = E.p; E.B(-0.6,-11,8.8,9.4,IRON,2); E.face(DSK2); E.beard(GING,9.4,10,{taper=0.86}); E.mouth(DSK2); braid(E,GING,-1.4,3.4,2,COPR,0.9); braid(E,GING,4.4,3.4,2,COPR,0.9); E.B(6.8,-6.6,1.7,1.5,DSK2,-1); dwarfhelm(E,IRON,COPR); return facing("angry",p), TN("#8A4C28","#A8C0C8","#4C5E68") end})

---------------------------------------------------------------- 그림발트 (2막 동료): 둥근 방패 · 배까지 오는 주황 수염 · 구리 사슬
MOVES.h_hargan = MOVES.dwarf_shield
local PINE = ramp("#6CB0A4","#3A7C78","#245456","#183A40","#10262C")
person("h_hargan", {dim=P(DW,{tw=1.42}), legs={pants=HIDE,boot=LEATH,cuff=COPR,knee=COPR}, arm={up=PINE,low=LEATH,hand=GLOVE}, neck=false, gx=46,
  cape=function(c) return cape2(c,PINE,57,{n=4,amp=1.4,x=1.2}) end,
  coat=function(c) local S = c.S; skirt(c,52,2.4,4,1,PINE,{k=1}); torso2(c,PINE); panel(c,28.4,37.4,30,53,HIDE,{n=2,amp=0.6}); belt(S(25.8,37),S(38.4,37),LEATH,1.8) end,
  after=function(im,c) badge(im,c.S(31,36),{"MMMMm","M...m","mmmmm"},GBK) end,
  collar=function(c) return furcollar(c,FUR,1,0.9) end,
  farover=function(h,c) return brush(function() local x, y = h[1]+1.6, h[2]+0.6; ball(x,y,10.4,10.4,COPR,0); ball(x,y,8.7,8.7,PINE,0)
    -- 문장: 열린 문 (문을 연 죄로 갇혔던 사람)
    mass({{x-3.4,y+5},{x-3.4,y-2.6},{x-1.8,y-4.8},{x+1.8,y-4.8},{x+3.4,y-2.6},{x+3.4,y+5}}, IVOR); mass({{x-1.8,y+5},{x-1.8,y-1.8},{x+1.8,y-3},{x+1.8,y+5}}, FLAME); bar({x-1.8,y-1.8},{x-1.8,y+5},0.6,0.6,0.6,COPR,{k=2})
    for i=0,7 do local a = i*0.785+0.39; ball(x+cos(a)*9.5,y+sin(a)*9.5,0.75,0.75,GOLD,0) end end) end,
  weapon=function(h,a) return hammer2(h,a,3.4,11,0.78,IRON,WOOD,COPR) end, pauld=function(c) return pauldron2(c,false,COPR,2,3.6,GOLD) end,
  beardover=function(c) return brush(function() local S = c.S; for s=-1,1,2 do for i=0,5 do local y = 21.6+i*2.9; local x = 32.8+s*(3.3-i*0.12)-c.w*i*0.05; ball(S(x,y)[1],S(x,y)[2],2.5-i*0.16,1.9,GING,(i+(s>0 and 1 or 0))%2) end; bar(S(32.8+s*2.9-1.3,37.6),S(32.8+s*2.9+1.3,37.6),0.9,1,0.9,GOLD) end
    for i=0,2 do ribbon(S(31+i*1.8,19.6),S(31+i*1.8,23),S(31.4+i*1.4,26),S(32.8,29.6),1.5,1.5,0.3,GING,{k=i-1,soft=true}) end end) end,
  head=function(E) local p = E.p; E.B(-0.6,-11,9.4,9.8,GING,2); E.face(DSK2); E.beard(GING,9.4,10,{taper=0.9}); E.mouth(DSK2); E.B(6.8,-6.6,1.7,1.5,DSK2,-1)
    E.B(-0.2,-17,9.2,6.8,LEATH,0); for i=0,8 do E.R({-9.4+i*2.4,-13.4},{-9.6+i*2.4,-15},{-8.8+i*2.4,-16.4},{-8+i*2.3,-17.4},1.5,1.6,0.3,FUR,{k=i%2}) end   -- 털모자
    return facing("old",p), TN("#C86A30","#7CC0E0","#3C6A88") end})

---------------------------------------------------------------- 드워프 화약병
MOVES.dwarf_gunner = {{nh={30,33}},{nh={32,27.6}},{nh={33,27}},{nh={29,26}},{nh={30,31}},{nh={29,37}}, kind="aim", gun=true, muzzle=22, dy=7, stride=5.6, lift=2.6, lie={y=-3}, base={nh={26,38},sa=24}}
person("dwarf_gunner", {dim=P(DW,{tw=1.28}), legs={pants=PANT,boot=LEATH,cuff=COPR}, arm={up=RAGC,low=HIDE,hand=GLOVE}, neck=false, gx=38, farfront=true, wback=true,
  coat=function(c) local S, T = c.S, c.T; skirt(c,51,2,4,1,HIDE,{k=1}); torso2(c,RAGC); panel(c,27.8,37.2,24,53,HIDE,{n=2,amp=0.6}); bar(S(25.4,24.6),S(38,34.8),1.1,1.1,1.1,LEATH,{clip=true}); belt(S(25.8,37),S(38.4,37),LEATH,1.4); local q = T(25.4,43); ribbon({q[1]+2.4,q[2]-2.6},{q[1]-1,q[2]-2.4},{q[1]-2.6,q[2]},{q[1]-2,q[2]+3.4},1.7,1.6,0.4,BONE); bar({q[1]+1.8,q[2]-3.4},{q[1]+3,q[2]-1.6},0.7,0.7,0.7,COPR) end,
  after=function(im,c) if XF then return end; for i=0,3 do stamp(im,c.S(27.4+i*2.6,25.4+i*2.3),{"Cc","cc","cd","dd"},{C=COPR[1],c=COPR[2],d=COPR[3]}) end; stamp(im,c.S(31,36),{"MMMMm","M...m","mmmmm"},BKR) end,
  weapon=function(h,a) return gun2(h,a,IRON) end, pauld=function(c) return pauldron2(c,false,HIDE,2,3.4,COPR) end,
  head=function(E) local p, R = E.p, E.R; E.sidehair(BLKH,3,0); E.B(-0.6,-12,8.8,9,BLKH,1); E.face(DSK2); E.beard(BLKH,7,10,{taper=0.9}); E.mouth(DSK2); E.B(6.8,-6.6,1.7,1.5,DSK2,-1); E.B(-0.2,-17,9.4,7.2,HIDE,0); R({-9.4,-14},{-4,-15.8},{4,-16},{9.4,-14.6},1.2,1.4,1.1,LEATH); R({-8.8,-13},{-9.6,-9},{-8,-5},{-6,-3},1.6,1.8,0.7,HIDE,{k=1}); R({1.4,-24},{3,-21},{3.4,-19},{3.2,-16.6},0.4,0.5,0.4,HIDE,{k=2})
    for _, z in ipairs{{-1.6,-15.6},{5.6,-15.8}} do E.B(z[1],z[2],3.3,3,COPR,0); E.B(z[1]+0.1,z[2]+0.1,2.1,1.9,ramp("#FFE8B0","#D8A050","#8A5A30","#50341F","#2E2016"),0) end
    return facing("angry",p), TN("#2A2024","#C8B070","#5A4828") end})

---------------------------------------------------------------- 드워프 국경 사령관 (강한 몹)
MOVES.dwarf_commander = {kind="chop", fx="ice", boss=true, reach=-1, dy=6, thick=5, stride=5.8, lift=2.6, mote={"#FFE0A0","#D08848"}, tipat=17, lie={y=-3}, base={sa=22,nh={29,42}}}
person("dwarf_commander", {dim=P(DW,{tw=1.4}), legs={pants=IRON,boot=IRON,cuff=GOLD,knee=IRON,style="plate"}, arm={up=IRON,low=IRON,hand=GLOVE,style="plate"}, neck=false, gx=42,
  cape=function(c) return cape2(c,TEAL,58,{n=5,amp=1.6}) end,
  coat=function(c) local S = c.S; skirt(c,53,2.6,4,1,TEAL,{k=1}); torso2(c,IRON); cuirass(c,IRON,GOLD); tassets(c,IRON); belt(S(25.8,37),S(38.6,37),LEATH,1.8); local q = S(33,30); ribbon(S(29.6,27),S(31,31),S(35,31),S(37,27),0.5,0.6,0.5,GOLD); ball(q[1],q[2],1.7,1.7,GOLD) end,
  after=function(im,c) badge(im,c.S(30.6,35.8),{"MMMMMm","M....m","M.gg.m","mmmmmm"},GBK) end,
  collar=function(c) return furcollar(c,FUR,1,1.1) end,
  weapon=function(h,a) return hammer2(h,a,8,16,1.02,IRON,WOOD,GOLD) end,
  pauld=function(c) local a = pauldron2(c,true,IRON,3,3.8,GOLD); a:drawImage(pauldron2(c,false,IRON,3,4.2,GOLD)); return a end,
  head=function(E) local p, R = E.p, E.R; for s=0,1 do for i=0,3 do local x = s==0 and -8 or 8; local d = s==0 and -1 or 1; R({x,-17},{x+d*(3+i*0.6),-19-i*1.4},{x+d*(5+i*0.4),-23-i*1.6},{x+d*(5.4-i*0.6)-E.fl,-27-i*1.6+(s*1.4)},1.3,1.3,0.1,GOLD,{k=(i%2)+s}) end end
    E.B(-0.6,-11,8.8,9.4,IRON,2); E.face(DSK2); E.beard(GRYH,10,11,{taper=0.86}); E.mouth(DSK2); braid(E,GRYH,1.6,4.4,4,GOLD,1.25); E.B(6.8,-6.6,1.7,1.5,DSK2,-1); dwarfhelm(E,IRON,GOLD); E.B(4,-16.8,1.5,1.5,TEAL,-1); return facing("angry",p), TN("#B0AAA2","#A8C8D0","#4C646C") end})

---------------------------------------------------------------- 강철수염 브론 (강한 몹)
MOVES.bron = {kind="chop", fx="rust", boss=true, reach=0, dy=5, thick=6, stride=5.8, lift=2.6, mote={"#FFD890","#E07A38"}, tipat=18, lie={y=-3}, base={sa=-36,nh={32,40}}}
person("bron", {dim=P(DW,{tw=1.54,sy=31,hy=46.4,lw=1.4,aw=1.46,al=7.2,hs=1.16,hdy=1.4}), legs={pants=DARK,boot=IRON,cuff=COPR,knee=COPR}, arm={up=DSK2,low=IRON,hand=DSK2}, neck=false, gx=40,
  cape=function(c) return cape2(c,HIDE,58,{n=6,amp=2.2}) end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,54,2.4,5,1.2,HIDE); torso2(c,HIDE); cuirass(c,COPR,GOLD); for i=0,2 do ribbon(S(28.6,26+i*3),S(31,27.6+i*3),S(35,27.6+i*3),S(37.6,26+i*3),0.3,0.4,0.3,IRON,{clip=true}) end; panel(c,29.4,36.4,38,55,LEATH,{n=2,amp=0.8}); belt(S(25.4,37),S(38.8,37),IRON,2.2); for i=0,4 do local q = S(26.6+i*2.8,37.6); dot(q[1],q[2],0.7,GOLD,-1) end end,
  after=function(im,c) badge(im,c.S(30,35.4),{".MMMMMm.","MM.gg.mm","M.gMMg.m","MM.gg.mm",".mmmmmm."},GBK) end,
  collar=function(c) return furcollar(c,FUR,2,1.5) end,
  weapon=function(h,a) return hammer2(h,a,8,17,1.32,IRON,WOOD,COPR) end, pauld=function(c) return pauldron2(c,false,IRON,3,4.2,COPR) end,
  head=function(E) local p, R = E.p, E.R; for i=0,4 do E.LK({-5,-15+i},{-10.4,-12+i},{-11-E.fl*2,-4+i},{-11+i*1.4-E.fl*3+E.sw,3+i},2,IRON,{k=i%2}) end; E.bald(DSK2); E.face(DSK2); E.ear(DSK2); E.beard(STEEL,12,12,{taper=0.98}); E.mouth(DSK2); braid(E,STEEL,-3,5,3,COPR,1.15); braid(E,STEEL,2.4,7.4,4,GOLD,1.35); braid(E,STEEL,7.2,4.4,3,COPR,1.05); E.B(7,-6.6,1.9,1.7,DSK2,-1)
    -- 구리 왕관
    E.S({{-9,-14},{-9.8,-21},{-6.4,-18.6},{-4,-24},{-0.6,-19.6},{2.4,-25.4},{5,-19.8},{8.4,-22.6},{9.2,-14.6},{3,-16},{-4,-15.8}}, COPR[2]); E.S({{2.6,-25},{5,-19.8},{8.4,-22.6},{9.2,-14.6},{4.6,-15.6}}, COPR[3]); R({-9,-14.4},{-4,-16},{3,-16.2},{9.2,-15},0.6,0.7,0.6,GOLD); for i=0,2 do E.B(-5.4+i*5.4,-17.4-(i==1 and 0.6 or 0),1,1,i==1 and FLAME or TEAL,-1) end
    return facing("angry",p), TN("#8A93A0","#E8B060","#7A4A28") end})

---------------------------------------------------------------- 늑대인간
local WERE = {
  were_scout = {fur=ramp("#9A8878","#6C5C52","#483E3A","#2F292A","#1D1A1E"), pale=ramp("#C8B69E","#9A8874","#6C5E54","#463E3A","#2A2628"), eye="#F0C040", mane=1, bulk=1, head=1.02},
  astra = {fur=ramp("#E4E8F0","#ABB3C4","#737B90","#495064","#2B303F"), pale=ramp("#FFFFFF","#D6DCE6","#9CA4B6","#646C80","#3A4152"), mfur=ramp("#FFFFFF","#C6D2E6","#8A98B4","#566280","#323A52"), eye="#9FE0FF", mane=2, bulk=1.1, head=1.12, boss=true},
}
local function werewolf(name, dim, D)
  FIG[name] = function(p0) local C = WERE[name]; local F, L = C.fur, C.pale; local c = bodyframe(p0, dim); local p, S, w = c.p, c.S, c.w; local out = {}
    local function put(n, im, k) if im then out[#out+1] = {n, im, k} end end
    local function hind(h, f, k) return brush(function()
      local hock = {f[1]-3.6,f[2]-8}; local kn = elbow(h, hock, 9.4, 8.8, -1); local z = dim.lw or 1
      bar(hock,f,1.6*z,1.4*z,1.4*z,F,{k=k+1}); ribbon({f[1]-1.4,f[2]-0.4},{f[1]+0.6,f[2]-1.4},{f[1]+2.8,f[2]-0.6},{f[1]+4.6,f[2]+0.8},1.6,1.9,0.9,F,{k=k}); for i=0,2 do bar({f[1]+3+i*0.8,f[2]+0.1+i*0.4},{f[1]+5.6+i*0.5,f[2]+1.4},0.45,0.4,0.1,BONE,{k=1}) end; bar({f[1]-1.6,f[2]+1.4},{f[1]+4.6,f[2]+1.4},0.4,0.4,0.3,F,{k=3})
      bar(kn,hock,3.1*z,2.2*z,1.6*z,F,{k=k}); bar(h,kn,4.4*z,4.4*z,3.1*z,F,{k=k}); for i=0,4 do local q = mid(h,kn,0.1+i*0.2); ribbon({q[1]-2,q[2]-1},{q[1]-2.4,q[2]+0.6},{q[1]-2.8,q[2]+2},{q[1]-3.8,q[2]+3},0.6,0.65,0.1,F,{k=(i%2==0) and 1 or -1}) end end) end
    local hx = p.hx or 0
    if D.cape then put("cape", D.cape(c)) end
    local tb = {28+hx,dim.hy+c.b}; put("tail", brush(function() local a, b2, d = {tb[1]-6,tb[2]+1},{tb[1]-9-w,tb[2]+7},{tb[1]-10-w*1.6,min(57,tb[2]+13)}; ribbon(tb,a,b2,d,1.4,3.4,0.2,F,{k=1,soft=true}); ribbon(tb,a,b2,d,1.4,3.4,0.2,F,{k=2,off=0.45,thin=0.3,soft=true}); for i=0,3 do local q = mid(b2,d,i*0.25); ribbon({q[1]+1,q[2]-1},{q[1]-1,q[2]},{q[1]-1.6,q[2]+1.4},{q[1]-2.6,q[2]+3},0.8,0.8,0.1,F,{k=i%2}) end end))
    put("arm_far", arm2f(c,S(38.6,25.4),p.fh,p.fs or 1,F,1,"fa",D.claw)); put("leg_far", hind({32+2.4*dim.tw+hx,dim.hy+c.b},{p.ff[1],58.4},1)); put("leg_near", hind({32-2.6*dim.tw+hx,dim.hy+c.b},{p.nf[1],58.4},0))
    local im = brush(function() torso2(c,F); mass({S(31,23),S(36.6,23),S(37,30),S(35.4,39),S(31.4,39),S(30,30)}, L, {k=1})
      for i=0,17 do local a, b2 = hash(i,3), hash(i,8); local q = S(25.4+a*13,22+b2*17); ribbon(q,{q[1]-0.5,q[2]+0.8},{q[1]-0.9,q[2]+1.8},{q[1]-1.8,q[2]+3},0.4,0.55,0.1,(q[1]>S(30.6,28)[1] and L or F),{k=(i%3==0) and 1 or (i%3==1) and -1 or 0,clip=true}) end
      if D.coat then D.coat(c) end end); if D.after then D.after(im,c) end; put("body", im, 0.8)
    -- 갈기 · 목
    local q = {32+2*dim.tw+c.u+(p.hd or 0)+dim.hx, dim.sy+c.b+(p.hy or 0)+dim.hdy}
    put("mane", brush(function() local M = C.mfur or F; local a = S(30,25); ribbon(a,{a[1]+1,a[2]-5},{q[1]-5,q[2]+3},{q[1]-1,q[2]+1},7,6,4.4,F,{soft=true})
      for r=2,0,-1 do for i=0,10 do local t = i/10; local z = hash(i+r*7,4); local g = mid(S(23.4+r*2.4,31+r*2),{q[1]-3+r*1.4,q[2]-3+r*2.6},t); local l = (3.4+z*2.6)*(0.6+C.mane*0.45)
        ribbon({g[1]+1.6,g[2]-0.4},{g[1]-l*0.3,g[2]-0.6*C.mane},{g[1]-l*0.7-w*0.4,g[2]+0.6},{g[1]-l-w*0.7,g[2]+2.4+z*1.6},0.9,1.1+C.mane*0.25,0.08,M,{k=(z<0.3 and 1 or z>0.78 and -1 or 0)+(r==2 and 1 or 0),soft=true}) end end
      for i=0,5 do local g = S(31+i*1.5,22+abs(i-2.5)*0.4); ribbon({g[1],g[2]-1},{g[1]-0.2,g[2]+1.6},{g[1]-0.5,g[2]+3},{g[1]-1.2,g[2]+(4+(i*3%4))*(0.7+C.mane*0.25)},1.1,1.3,0.1,L,{k=i%2,soft=true}) end end), 0.5)
    if D.collar then put("collar", D.collar(c)) end
    put("head", wolfhead(C, P(p,{ha=(p.ha or -(c.u-4)*1.2)-2,jaw=p.atk and 1 or p.blink and 0 or 0.22,ear=p.atk and 0.9 or 0.15}), q), 0.6)
    put("arm_near", arm2f(c,S(26,26),p.nh,p.ns or -1,F,0,"na",D.claw), 0.8); if D.top then put("top", D.top(c)) end
    return out end end
function arm2f(c, s, h, sign, F, k, ang, cl) local im, e = arm2(c, s, h, sign, {up=F,hand=F,claw=cl or 6.4,ang=ang,w=1.06}, k)
  im:drawImage(brush(function() for i=0,4 do local q = mid(s,e,0.15+i*0.18); ribbon({q[1]-1.4,q[2]-0.6},{q[1]-1.9,q[2]+0.6},{q[1]-2.2,q[2]+1.6},{q[1]-2.8,q[2]+2.8},0.55,0.7,0.1,F,{k=k+(i%2==0 and 1 or -1)}) end; for i=0,3 do local q = mid(e,h,0.05+i*0.2); ribbon({q[1]-1.2,q[2]},{q[1]-1.8,q[2]+1},{q[1]-2,q[2]+2},{q[1]-2.8,q[2]+3.2},0.6,0.75,0.1,F,{k=k+i%2}) end; ball(s[1],s[2],3*c.m.aw,2.8*c.m.aw,F,k) end)); return im end
MOVES.were_scout = {kind="claw", fx="pale", kneel=false, dy=2, reach=2, stride=8.4, lift=5, lie={y=0}}
werewolf("were_scout", {tw=1.12,sy=25,hy=40,hw=1.08,lw=0.98,aw=1.08,al=9.6,hs=1,hx=4,hdy=-2.6}, {claw=7,
  coat=function(c) local S, T = c.S, c.T; skirt(c,48,1.4,5,2.6,HIDE,{k=1}); belt(S(26.4,37.6),S(37.8,37.6),LEATH,1.1); bar(S(26,24),S(38,35),0.9,0.9,0.9,LEATH,{clip=true}) end,
  after=function(im,c) badge(im,c.S(31,36.6),BUCK,BKR); stain(im,c.S(35,30),1.4,3) end,
  collar=function(c) local S = c.S; return brush(function() for i=0,6 do local t = i/6; local q = S(28.6+t*9,24.6+sin(t*3.14)*4.4); bar({q[1],q[2]-0.6},{q[1]-0.2,q[2]+1.8},0.7,0.6,0.1,BONE,{k=i%2}) end end) end})
-- 그레이 (2막 동료): 해진 초록 목도리 · 재 묻은 갈색 털
WERE.h_grey = {fur=ramp("#B4A294","#84726A","#584A48","#393234","#231E22"), pale=ramp("#E8DACA","#BAA694","#86766A","#564A46","#322C2E"), eye="#FFD060", mane=1.2, bulk=1, head=1.02}
MOVES.h_grey = MOVES.were_scout
local GSC = ramp("#A8C0A0","#66836C","#3C5248","#283830","#1A2420")
werewolf("h_grey", {tw=1.12,sy=25,hy=40,hw=1.08,lw=0.98,aw=1.08,al=9.6,hs=1,hx=4,hdy=-2.6}, {claw=7,
  coat=function(c) local S, T = c.S, c.T; skirt(c,48,1.4,5,2.6,DARK,{k=1}); belt(S(26.4,37.6),S(37.8,37.6),LEATH,1.1) end,
  after=function(im,c) badge(im,c.S(31,36.6),BUCK,BKR) end,
  collar=function(c) local S = c.S; return brush(function() ribbon(S(29,31),{S(26,34)[1],S(26,34)[2]},{S(23,36)[1]-c.w*0.4,S(23,36)[2]},{S(19,40)[1]-c.w,S(19,40)[2]},2,2.3,1.6,GSC,{k=1}); for i=2,0,-1 do ribbon(S(25.4,24.6+i*1.8),S(29,29+i*1.9),S(37,29.4+i*1.8),S(41,23.6+i*1.6),1.7,2.1,1.5,GSC,{k=i%2}) end; for i=0,3 do bar(S(28+i*3,28.6+i%2),S(28.8+i*3,31.4+i%2),0.25,0.3,0.25,GSC,{k=2,clip=true}) end end) end})
MOVES.astra = {kind="claw", fx="silver", boss=true, dy=1, reach=4, stride=8, lift=4.4, mote={"#E8F6FF","#7FB8E8"}, tipat=4, lie={y=0}}
werewolf("astra", {tw=1.26,sy=23,hy=40,hw=1.08,lw=1.1,aw=1.24,al=9.8,hs=1,hx=3.4,hdy=-3}, {claw=8,
  cape=function(c) return cape2(c,ramp("#5C6C94","#3C4A70","#29334F","#1A2136","#111624"),57,{n=6,amp=3,x=1.6}) end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,50,2,5,2,ramp("#5C6C94","#3C4A70","#29334F","#1A2136","#111624")); panel(c,30.4,35.6,38,53,IVOR,{n=2,amp=1.6}); belt(S(26,37.4),S(38.2,37.4),LEATH,1.6); for i=0,4 do local q = S(27+i*2.6,38); dot(q[1],q[2],0.7,SILV,-1) end end,
  after=function(im,c) badge(im,c.S(30.8,36),{".MMM..","MM....","M.....","MM...m",".MMMm."},{M=SILV[1],m=SILV[3]}) end,
  collar=function(c) local S = c.S; return brush(function() ribbon(S(26.6,24),S(29,31),S(36,31.4),S(39.4,24),0.5,0.55,0.5,GOLD); for i=0,6 do local t = i/6; local q = S(27.8+t*10.4,26+sin(t*3.14)*4); bar({q[1],q[2]-0.4},{q[1]-0.2,q[2]+(i==3 and 3.6 or 2.2)},i==3 and 1.1 or 0.75,0.7,0.1,i==3 and SILV or BONE,{k=i%2}) end end) end,
  top=function(c) return brush(function() local h, e = c.p.nh, nil; local S = c.S; local q = S(23.6,27.6); for i=0,1 do ribbon({q[1]-2.6,q[2]+i*1.8},{q[1]-1,q[2]+1+i*1.8},{q[1]+1.6,q[2]+1+i*1.8},{q[1]+3.4,q[2]+i*1.8},0.5,0.65,0.5,GOLD,{k=i}) end end) end})
