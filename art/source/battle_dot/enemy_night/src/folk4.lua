-- 시작 전투 「붉은달 성의 밤」 (C-226): 은서약 군대 넷 (적) · 노크스의 서약기사 넷 (아군)
-- 은서약 = 상아빛 서코트에 검은 십자 + 은빛 쇠. 서약기사 = 검은 갑옷 + 짙은 포도주색 (선명한 빨강은 미라벨에게만)
local BUCK = {"MMMm","M..m","mmmm"}
local XX = {"..xx..","..xx..","xxxxxx","xxxxxx","..xx..","..xx..","..xx..","..xx.."}
WINE = ramp("#A24656","#6E2836","#491A26","#2F111B","#1E0B13")
VSKN = ramp("#F0E2E0","#CDB6BA","#9A828E","#6A5666","#463A48")
local INKX = {x=hex("#2E2A36")}

local function surcoat(c, y) local S, T = c.S, c.T; panel(c,27.4,37.6,23,y or 51,IVOR,{amp=0.9,n=2}); for _, x in ipairs{28,37.2} do ribbon(S(x,23.4),S(x-0.2,30),S(x,37),T(x+(x<33 and -1.4 or 1.4),(y or 51)-1),0.3,0.36,0.3,SILV,{k=2,clip=true}) end; belt(S(26.2,37),S(38,37),LEATH,1) end
local function kite(q, k) return brush(function() local function R(x,y) return {q[1]+x*5.4,q[2]+y*8} end
  mass({R(-1,-0.8),R(-0.4,-1),R(0.5,-1),R(1,-0.8),R(0.94,0),R(0.5,0.8),R(0,1.24),R(-0.5,0.8),R(-0.94,0)}, IVOR, {k=k}); local e = {R(-1,-0.8),R(-0.4,-1),R(0.5,-1),R(1,-0.8),R(0.94,0),R(0.5,0.8),R(0,1.24),R(-0.5,0.8),R(-0.94,0)}; for i=1,#e do bar(e[i],e[i%#e+1],0.65,0.7,0.65,STEEL,{k=(i>=3 and i<=6) and 1 or 0}) end
  bar(R(0,-0.8),R(0,0.86),0.75,0.8,0.6,DARK); bar(R(-0.7,-0.2),R(0.7,-0.2),0.7,0.75,0.7,DARK) end) end

---------------------------------------------------------------- 은서약 병사: 연꼴 방패 · 한손검
MOVES.op_soldier = {kind="slash", fx="silver", thick=3, kneel=false, base={sa=36,nh={36,41},fh={45,37}}}
for i, q in ipairs{{46,34},{45,33},{39,37},{38,38},{41,37},{45,37}} do MOVES.op_soldier[i] = {fh=q} end
person("op_soldier", {dim={}, legs={pants=GREY,boot=LEATH,cuff=STEEL,knee=STEEL}, arm={up=GREY,low=STEEL,hand=GLOVE}, neck=STEEL, gx=42,
  coat=function(c) skirt(c,49,2,4,1,GREY,{k=1}); torso2(c,GREY) end,
  after=function(im,c) local S = c.S; chainmail(im,c,25,21,39.4,25,STEEL); mailskirt(im,c,43.6,50,STEEL); im:drawImage(brush(function() surcoat(c,49) end)); badge(im,S(29.4,27),XX,INKX); badge(im,S(31,36),BUCK,BKR) end,
  farover=function(h,c) return kite({h[1]+1.4,h[2]+0.6},0) end,
  weapon=function(h,a) return blade2(h,a,21,1.35,SILV,LEATH,STEEL) end, pauld=function(c) return pauldron2(c,false,STEEL,2,3.4) end,
  head=function(E) local p, R = E.p, E.R; coif(E,STEEL); E.face(DSKN); coif2(E,STEEL); E.mouth(DSKN); E.shade(DSKN[3],-12); E.B(-0.2,-17,9.2,7.2,STEEL,0); R({-9.2,-13.2},{-3,-15},{4,-15.2},{9.6,-13.6},0.9,1.1,0.9,STEEL,{k=1}); R({4.6,-15},{5.4,-12},{5.4,-9.4},{5,-7.4},0.8,0.9,0.6,STEEL,{k=0}); R({1.4,-24},{3.4,-21},{3.8,-18},{3.6,-15},0.4,0.5,0.4,STEEL,{k=-1}); return facing("angry",p), TN("#4A3A34","#A8B8C8","#56687A") end})

---------------------------------------------------------------- 은서약 횃불병: 철퇴 · 치켜든 횃불
local function mace(h, a) return brush(function() local function V(t,d) return polar(polar(h,a,t),a-90,d) end; shaft(h,a,3.4,12,WOOD,0.75); local q = V(13.4,0); for i=0,5 do bar(polar(q,i*60+a,1),polar(q,i*60+a,4),1.1,0.9,0.4,STEEL,{k=(i==0 or i>3) and 1 or 0}) end; ball(q[1],q[2],2.3,2.3,STEEL); bar(V(10,0),V(11.4,0),1.1,1.2,1.1,GOLD) end) end
MOVES.op_torch = {kind="slash", fx="pale", thick=3, kneel=false, base={sa=40,nh={35,41},fh={46,29}}}
for i, q in ipairs{{46,28},{44,27},{47,24},{47,25},{47,27},{46,29}} do MOVES.op_torch[i] = {fh=q} end
person("op_torch", {dim={tw=1.02}, legs={pants=GREY,boot=LEATH,cuff=LEATH}, arm={up=LINEN,low=LEATH,hand=GLOVE}, gx=42,
  coat=function(c) skirt(c,50,2.2,5,1.2,GREY,{k=1}); torso2(c,GREY); surcoat(c,50); strap(c.S(26,24),c.S(37.6,35.6),LEATH) end,
  after=function(im,c) badge(im,c.S(29.6,27),XX,INKX); badge(im,c.S(31,36),BUCK,BKR) end,
  farhand=function(h,c) return torch2(h,76,c.ph,10) end, weapon=function(h,a) return mace(h,a) end, pauld=function(c) return pauldron2(c,false,LEATH,2,3.4) end,
  head=function(E) local p = E.p; E.hoodback(IVOR); E.face(DSKN); E.beard(STUB,1.6,8); E.mouth(DSKN); E.shade(DSKN[3],-11.8); E.hoodrim(IVOR); return facing("angry",p), TN("#3A2C28","#B0A080","#5A4C34") end})

---------------------------------------------------------------- 은서약 석궁병
MOVES.op_archer = {kind="aim", muzzle=20, kneel=false, base={nh={28,39},sa=26}}
for i, q in ipairs{{30,33},{32,27.6},{33,27},{29,26},{30,31},{29,37}} do MOVES.op_archer[i] = {nh=q} end
person("op_archer", {dim={tw=0.98}, legs={pants=GREY,boot=LEATH,cuff=STEEL}, arm={up=GREY,low=LEATH,hand=GLOVE}, neck=STEEL, gx=40, wback=true, farfront=true,
  coat=function(c) skirt(c,48,2,4,1,GREY); torso2(c,GREY); surcoat(c,48); strap(c.S(26,24),c.S(37.6,35.6),LEATH) end,
  after=function(im,c) badge(im,c.S(29.8,27),XX,INKX); badge(im,c.S(31,36),BUCK,BKR) end,
  top=function(c) local T = c.T; return brush(function() bar(T(24.4,38),T(22.6,46),1.9,2,1.8,LEATH); for i=0,2 do local q = T(23.4+i*1.1,34.4-i%2); bar(T(23+i*1.1,37.6),q,0.3,0.3,0.3,WOOD); dot(q[1],q[2],0.6,SILV,-1) end; bar(T(22.6,39.6),T(26.2,40.2),0.4,0.45,0.4,STEEL) end) end,
  weapon=function(h,a,c) return crossbow2(h,a,c.p.cocked and not c.p.ground) end, pauld=function(c) return pauldron2(c,false,STEEL,2,3.4) end,
  head=function(E) local p = E.p; coif(E,STEEL); E.face(DSKN); coif2(E,STEEL); E.S({{-4.6,-6.4},{2,-7},{8.2,-6.6},{7.6,-3},{4.4,0.4},{2.4,0.8},{0.2,0},{-3.4,-3}}, IVOR[3]); E.R({-4.4,-6.2},{0,-7},{4,-7},{8.2,-6.4},0.35,0.4,0.35,IVOR,{k=0}); E.shade(DSKN[3],-12); E.kettle(STEEL,IVOR); local f = facing("calm",p); return {f[1],f[2],f[3],f[4],f[5]}, TN("#3A2C28","#A8B8C8","#56687A") end})

---------------------------------------------------------------- 심판관 (큰 칸): 금테 통투구 · 두 손 대검
MOVES.op_judge = {kind="chop", fx="silver", boss=true, reach=6, thick=5.4, kneel=false, mote={"#FFFFFF","#BCD0EC"}, tipat=24, base={nh={29,42},sa=30,two=5}}
person("op_judge", {dim={tw=1.22,hw=1.04,lw=1.14,aw=1.2}, legs={pants=STEEL,boot=STEEL,cuff=GOLD,knee=STEEL,style="plate",metal=STEEL}, arm={up=STEEL,low=STEEL,hand=STEEL,style="plate"}, neck=STEEL, gx=36,
  cape=function(c) return cape2(c,IVOR,58,{n=6,amp=1.6,x=1.6}) end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,52,3,5,1,STEEL,{k=2}); torso2(c,STEEL); cuirass(c,STEEL,GOLD); tassets(c,STEEL); panel(c,28.6,37.4,29,55,IVOR,{n=3,amp=1}); for _, x in ipairs{29.2,36.8} do ribbon(S(x,29.4),S(x,34),S(x,37),T(x+(x<33 and -1.2 or 1.2),54),0.4,0.45,0.4,GOLD,{clip=true}) end; belt(S(25.8,37),S(38.4,37),LEATH,1.4) end,
  after=function(im,c) local q = tp(c.T(33,45)); if not XF then for j=-6,8 do for i=-1,1 do pset(im,q[1]+i,q[2]+j,DARK[i==1 and 4 or 3]) end end; for i=-5,5 do for j=-1,1 do pset(im,q[1]+i,q[2]-2+j,DARK[j==1 and 4 or 3]) end end end; badge(im,c.S(31,36),BUCK,GBK) end,
  weapon=function(h,a) return blade2(h,a,34,2.1,SILV,LEATH,GOLD,{g=1.5,clean=true}) end,
  pauld=function(c) local a = pauldron2(c,true,STEEL,3,4,GOLD); a:drawImage(pauldron2(c,false,STEEL,3,4.6,GOLD)); return a end,
  head=function(E) local R = E.R
    R({0.6,-22},{0.8,-26},{0.8,-29},{0.8,-32.6},0.9,0.9,0.7,GOLD); R({-3.4,-28.6},{-1,-28.8},{2.4,-28.8},{5,-28.6},0.7,0.9,0.7,GOLD); E.B(0.8,-23.6,2,1.4,GOLD,1)   -- 금 십자 장식
    E.S({{-8,-21},{-3,-23.8},{4,-23.8},{8.6,-21},{9.2,-10},{8.2,-2},{3.8,1.6},{-4,-0.4},{-8.2,-6}}, STEEL[2]); E.S({{4,-23.8},{8.6,-21},{9.2,-10},{8.2,-2},{3.8,1.6},{4,-11}}, STEEL[3]); E.S({{-7.4,-20.4},{-3.4,-23},{-2.4,-12},{-3.4,-1.6},{-7.6,-6}}, STEEL[1])
    R({-8.2,-20.6},{-3,-23.4},{4,-23.4},{8.8,-20.6},0.8,1,0.8,GOLD); R({3.8,-23},{4.4,-16},{4.2,-8},{3.8,1.2},0.7,0.85,0.6,GOLD); R({-6.6,-11.6},{-1,-12.2},{5,-12.2},{9,-11.4},0.65,0.75,0.65,GOLD); R({-6,-9.8},{-1,-10.4},{5,-10.4},{9,-9.8},0.75,0.9,0.75,STEEL,{k=4}); for i=0,8 do E.B(-3.2+(i%3)*1.9,-6+floor(i/3)*1.9,0.5,0.5,STEEL,4) end; for i=0,5 do E.B(5.6+(i%2)*1.6,-6+floor(i/2)*1.9,0.45,0.5,STEEL,4) end
    E.after = function(im, px) if E.p.blink or XF then return end; for _, x in ipairs{-0.4,0.6,6.2,7.2} do px(x,-10,hex("#EAF4FF")) end end end})

---------------------------------------------------------------- 이졸데 (2막, 큰 칸): 투구를 벗은 부단장. 땋아 올린 잿빛 금발 · 은빛 망토 · 금빛 해
local ASHH = ramp("#FBF0CC","#DCC48C","#A08454","#64503A","#3E3228")
local FAIR = ramp("#F4D2B8","#CCA088","#946C5C","#5E443C","#3A2C2C")
local SNOW = ramp("#FFFFFF","#D4DEF0","#94A4C4","#5A6890","#363F60")
MOVES.isolde = {kind="chop", fx="silver", boss=true, reach=6, thick=5.4, kneel=false, mote={"#FFFFFF","#FFF0B0"}, tipat=24, base={nh={29,42},sa=30,two=5}}
person("isolde", {dim={tw=1.1,hw=1,lw=1.04,aw=1.06}, legs={pants=STEEL,boot=STEEL,cuff=GOLD,knee=STEEL,style="plate",metal=STEEL}, arm={up=STEEL,low=STEEL,hand=STEEL,style="plate"}, neck=FAIR, gx=36,
  cape=function(c) return cape2(c,SNOW,60,{n=3,amp=1,x=3.6}) end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,51,2.6,5,1,STEEL,{k=2}); torso2(c,STEEL); cuirass(c,STEEL,GOLD); tassets(c,STEEL); panel(c,28.8,37.2,31,56,SNOW,{n=2,amp=1}); for _, x in ipairs{29.4,36.6} do ribbon(S(x,31.4),S(x,34),S(x,37),T(x+(x<33 and -1.2 or 1.2),55),0.4,0.45,0.4,GOLD,{clip=true}) end; belt(S(25.8,37),S(38.4,37),LEATH,1.2); local q = T(33,45); ball(q[1],q[2],2.6,2.6,GOLD,0); for i=0,7 do local a = i*0.785; bar({q[1]+cos(a)*3.3,q[2]+sin(a)*3.3},{q[1]+cos(a)*4.9,q[2]+sin(a)*4.9},0.5,0.45,0.2,GOLD) end end,
  after=function(im,c) badge(im,c.S(31,36),BUCK,GBK) end,
  collar=function(c) local S = c.S; return brush(function() ribbon(S(27,24.6),S(30,27),S(35.4,27),S(38.4,24),1.5,1.7,1.4,STEEL,{k=-1}); ribbon(S(27,25.6),S(30,28.2),S(35.4,28.2),S(38.4,25),0.35,0.4,0.35,GOLD) end) end,
  weapon=function(h,a) return blade2(h,a,34,1.8,SILV,LEATH,GOLD,{g=1.5,clean=true}) end,
  pauld=function(c) local a = pauldron2(c,true,STEEL,3,3.4,GOLD); a:drawImage(pauldron2(c,false,STEEL,3,4,GOLD)); return a end,
  head=function(E) local p, R, LK = E.p, E.R, E.LK
    E.B(-8.6,-14,4.4,4.6,ASHH,1); for i=0,2 do R({-11.6+i*0.8,-16+i*2.2},{-9.6,-17+i*2.2},{-7,-15.6+i*2},{-5.6,-13+i*1.6},0.5,0.7,0.3,ASHH,{k=i%2==0 and -1 or 2}) end   -- 땋아 올린 머리
    E.sidehair(ASHH,2,-5); E.B(-0.4,-13.6,9,9.2,ASHH,1); E.face(FAIR); E.ear(FAIR); R({1,-2},{2.4,-1.7},{3.6,-1.7},{4.8,-2.1},0.3,0.4,0.3,FAIR,{k=3})
    E.crown(ASHH,{back=2,bang={{-5.6,-11.6,1.5},{-4,-14.6,1.3},{7.6,-15,1.1},{8.8,-12.4,1.1}}})
    for i=0,3 do LK({2.6-i*0.6,-21.6},{5-i*3.4,-21.4+i*0.5},{-1-i*1.8,-18.6+i*0.8},{-6.4-i*0.5,-15+i*1.2},1,ASHH,{k=i%2==0 and -1 or 1}) end
    E.after = function(im, px) if p.blink or XF then return end; for i=0,4 do px(5.6+i*0.35,-14.4+i*1.1,hex("#A8544C")) end end
    local f = facing("angry",p); return f, TN("#8A6A40","#8FD0F4","#3E6E98",{q="#A87C6A",s="#8C4C48"}) end})

---------------------------------------------------------------- 서약기사 공용: 창백한 얼굴 · 검은 갑옷
local function knightcoat(c, o) o = o or {}; local S = c.S; skirt(c,o.y or 50,2.6,5,1.8,WINE,{k=1}); torso2(c,NOIR); if not o.light then cuirass(c,NOIR,GOLD); tassets(c,NOIR) end; belt(S(26,37),S(38,37),LEATH,1.1) end
local function moon(im, q) badge(im,q,{".rrr.","rr...","r....","rr..r",".rrr."},{r=hex("#C8505E")}) end
local function pale(E, kind) return facing(kind,E.p), TN("#3A2C38","#E08A70","#8A3038",{W="#FFF4F0",q="#A88A98",s="#927486",x="#E8C8C8"}) end
-- 첫째: 박쥐 날개 투구 · 장검
MOVES.op_knight1 = {kind="slash", fx="ice", thick=3.6, kneel=false, base={sa=28}, [2]={sa=126,nh={20,18}}}
person("op_knight1", {dim={tw=1.12,lw=1.06,aw=1.1}, legs={pants=NOIR,boot=NOIR,cuff=GOLD,knee=NOIR,style="plate",metal=NOIR}, arm={up=NOIR,low=NOIR,hand=NOIR,style="plate"}, neck=NOIR, gx=40,
  cape=function(c) return cape2(c,WINE,57,{n=5,amp=2}) end, coat=function(c) knightcoat(c) end, after=function(im,c) moon(im,c.S(29.4,28)); badge(im,c.S(31,36),BUCK,GBK) end,
  weapon=function(h,a) return blade2(h,a,28,1.6,IRON,LEATH,GOLD,{g=1.15,gem=WINE}) end, pauld=function(c) return pauldron2(c,false,NOIR,3,4,GOLD) end,
  head=function(E) local p, R = E.p, E.R; for s=0,1 do local x, d = s==0 and -7 or 7.4, s==0 and -1 or 1; E.S({{x,-19},{x+d*3,-25},{x+d*7.6-E.fl,-29},{x+d*7,-24.6},{x+d*9,-22},{x+d*6,-20.6},{x+d*5.6,-17.6}}, NOIR[s==0 and 2 or 3]); R({x,-19},{x+d*3,-25},{x+d*5,-27},{x+d*7.6-E.fl,-29},0.5,0.55,0.2,GOLD) end
    E.B(-0.2,-13.6,9,9.4,NOIR,1); E.face(VSKN); E.mouth(VSKN); E.B(-0.2,-17,9.2,7,NOIR,0); R({-9.2,-14.2},{-3,-16},{4,-16.2},{9.2,-14.6},0.8,0.95,0.8,GOLD); R({-8.8,-13},{-9.8,-8},{-8,-4},{-4.6,-1.6},1.8,2,0.8,NOIR,{k=1}); R({1.4,-24},{3.4,-21},{3.8,-18},{3.6,-9},0.8,0.9,0.7,NOIR,{k=0}); return pale(E,"angry") end})
-- 둘째: 긴 검은 머리 · 쌍검
MOVES.op_knight2 = {kind="slash", fx="ice", thick=3, kneel=false, base={sa=20,nh={36,42},fh={46,33},fa=46,b=2.4}}
person("op_knight2", {dim={tw=0.98}, legs={pants=NOIR,boot=NOIR,cuff=GOLD}, arm={up=WINE,low=NOIR,hand=GLOVE}, neck=VSKN, gx=42,
  cape=function(c) return cape2(c,NOIR,53,{n=6,amp=3}) end, coat=function(c) local S = c.S; knightcoat(c,{light=true,y=48}); vest(c,NOIR,1.4); mass({S(30.6,20.6),S(35,20.6),S(33.4,25.6)}, VSKN); for i=0,3 do bar(S(31.6,27+i*2.2),S(34.8,27.4+i*2.2),0.26,0.3,0.26,GOLD) end end, after=function(im,c) badge(im,c.S(31,36),BUCK,GBK) end,
  farhand=function(h,c) return blade2(h,c.p.fa or 46,17,1.05,IRON,LEATH,GOLD) end, weapon=function(h,a) return blade2(h,a,19,1.15,IRON,LEATH,GOLD) end, pauld=function(c) return pauldron2(c,false,NOIR,2,3.4,GOLD) end,
  collar=function(c) local S = c.S; return brush(function() for i=0,1 do ribbon(S(25.4+i,21+i*1.7),S(29,24.4+i*1.5),S(35,24.4+i*1.4),S(39.4-i,21+i*1.6),1.2,1.4,1,WINE,{k=i}) end end) end,
  head=function(E) local LK = E.LK; for i=0,5 do LK({-4,-18+i},{-10,-15+i*1.4},{-11-E.fl*3,-6+i},{-12.4+i*1.5-E.fl*6+E.sw,5+i*0.8},1.9,BLKH,{k=i%2,shine={0.3,0.5}}) end; E.B(-0.4,-13.4,9.2,9.2,BLKH,1); E.face(VSKN); E.ear(VSKN); E.mouth(VSKN); E.crown(BLKH,{back=8,x=4,bang={{-6,-6,1.5},{-3.6,-10.6,1.2},{0.6,-12.6,1.1},{7,-12.4,1.1},{9,-6.6,1.4}}}); return pale(E,"calm") end})
-- 셋째: 은빛 땋은 머리 · 검은 활
MOVES.op_knight3 = {kind="bow", kneel=false}
person("op_knight3", {dim={tw=0.94,aw=0.94}, legs={pants=NOIR,boot=LEATH,cuff=GOLD}, arm={up=WINE,low=NOIR,hand=VSKN}, neck=VSKN, farfront=true, wback=true,
  back=function(c) local S = c.S; local q = cape2(c,WINE,52,{n=5,amp=2.4}); q:drawImage(brush(function() bar(S(21,15.6),S(26.6,31),2,2.1,1.8,NOIR); for i=0,1 do local z = mid(S(21,15.6),S(26.6,31),0.05+i*0.5); bar({z[1]-2,z[2]+0.8},{z[1]+2,z[2]-0.8},0.4,0.45,0.4,GOLD) end end)); for i=0,2 do badge(q,S(17.6+i*1.7,11-(i%2)),{"F.F","FFF","fFf",".f.",".w.",".w."},{F=WINE[1],f=WINE[3],w=LEATH[3]}) end; return q end,
  coat=function(c) local S = c.S; knightcoat(c,{light=true,y=47}); vest(c,NOIR,0.8); strap(S(25.6,24),S(37.4,36),LEATH) end, after=function(im,c) moon(im,c.S(33.6,27)); badge(im,c.S(31,36),BUCK,GBK) end,
  weapon=function(h,a,c) local p = c.p; if p.ground then return brush(function() bar({30,58.6},{58,58.4},0.6,0.9,0.5,NOIR) end) end; local bw = bow(p.fh, p.ba or 0, 16, p.pull); if p.arrow then arrow(bw, p.nh, p.fh) end; return bw end,
  head=function(E) local LK, R = E.LK, E.R; E.B(-0.6,-13.4,9.4,9.4,HAIR,1); for i=0,3 do LK({-5,-14+i},{-9.6,-10+i},{-9.6,-4+i},{-8.4+i*1.2,0+i},1.6,HAIR,{k=i%2}) end; E.face(VSKN); E.ear(VSKN); E.mouth(VSKN); E.crown(HAIR,{back=7,bang={{-6.4,-5.4,1.4},{-4,-9.6,1.2},{-0.6,-12.4,1.1},{6.4,-12.8,1},{9,-7,1.3}}})
    for i=0,6 do local x, y = -7+sin(i*0.5)*1.6-E.fl*i, -1+i*2.6; R({x-2,y-0.6},{x-1.4,y+1},{x+0.6,y+1.8},{x+1.6,y+2.2},1.1,1.7,0.6,HAIR,{k=0}); R({x+2,y},{x+1.4,y+1.4},{x,y+2.2},{x-0.8,y+2.4},0.9,1.4,0.5,HAIR,{k=1}) end; R({-9-E.fl*7,17},{-8-E.fl*7,17.6},{-6-E.fl*7,17.6},{-5-E.fl*7,17},0.7,0.8,0.7,WINE); return pale(E,"calm") end})
-- 넷째: 두건 쓴 낫의 기사
local function scythe(h, a) return brush(function() local function V(t,d) return polar(polar(h,a,t),a-90,d) end; shaft(h,a,12,22,NOIR,0.8); bar(V(20,0),V(23,0),1.1,1.2,1.1,GOLD); shape({V(22.6,-0.6),V(24.6,2),V(23.6,7),V(20.4,12),V(15.6,16),V(18.6,11),V(20.2,6),V(20.4,1)}, IRON[2]); shape({V(21.4,1),V(21.4,6),V(19.4,11),V(15.6,16),V(18.6,11),V(20.2,6),V(20.4,1)}, SILV[1]); ribbon(V(23.6,1.6),V(23.4,6),V(21,11),V(16.4,15.4),0.2,0.4,0.1,IRON,{k=1,clip=true}); for i=0,2 do bar(V(-2+i*6,-0.8),V(-1.6+i*6,0.8),0.35,0.4,0.35,GOLD) end end) end
local HEX = ramp("#FFE0E0","#E07884","#A03446","#5C1A2A","#2E0F18")
MOVES.op_knight4 = {kind="pray", kneel=false, robe=true, stride=4.4, lift=1.2, base={nh={40,38},fh={42.6,42},sa=86}, shotfx=function(n, k) return fx(function()   -- 낫 끝에서 피빛 초승달이 날아감
  local q = {k.nh[1]+3,k.nh[2]-14}; if n==1 then burst(q,8,HEX,1) end; for i=0,1 do crescent({48+n*9+i*5,27},9-i*2,62,-62,(2.4-i*0.8)/n^0.4,HEX) end; for i=1,6 do dot(50+n*9-i*3,27+sin(i*2)*3,0.6-i*0.06,HEX,i%3) end end) end}
person("op_knight4", {dim={tw=1}, nolegs=true, legs={pants=NOIR,boot=NOIR}, arm=widesleeve(NOIR,VSKN,1.14), neck=VSKN, gx=36,
  cape=function(c) return cape2(c,WINE,58,{n=6,amp=3}) end,
  coat=function(c) local S, T = c.S, c.T; robe(c,NOIR,nil,{amp=3,n=8}); panel(c,30,36,24,55,WINE,{n=2,amp=2}); for _, x in ipairs{30.4,35.6} do ribbon(S(x,24.4),S(x,30),S(x,37),T(x+(x<33 and -1 or 1),54),0.3,0.36,0.3,GOLD,{clip=true}) end; belt(S(26.4,37),S(37.8,37),GOLD,0.8) end, after=function(im,c) moon(im,c.S(31,28)) end,
  weapon=scythe, pauld=function(c) return pauldron2(c,false,NOIR,2,3.6,GOLD) end,
  head=function(E) E.hoodback(NOIR); E.face(VSKN); E.mouth(VSKN); for i=0,2 do E.LK({2+i,-17},{0+i*2,-15},{-3.4+i*2.6,-13},{-4+i*3.4,-9.6+i*0.4},1.1,HAIR,{k=i%2}) end; E.shade(VSKN[4],-12.6); E.hoodrim(NOIR); E.R({-4.6,-17},{0,-20.4},{6,-19.2},{8.2,-14},0.35,0.45,0.35,GOLD); return pale(E,"calm") end})
