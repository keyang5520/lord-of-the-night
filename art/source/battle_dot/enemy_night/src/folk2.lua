-- 사람 적: 남쪽 교회 · 교단 · 추적자
local BUCK = {"MMMm","M..m","mmmm"}
HOLY = ramp("#FFFBE0","#FFE08A","#C89440","#6E4A24","#3A2818")
MONK = ramp("#A8927A","#7A6654","#54453A","#382E29","#241E1C")
ABB  = ramp("#D6DECF","#9FACA2","#68766F","#414E4C","#293334")
local CROSS = {".x.",".x.","xxx",".x.",".x.",".x."}
local BIGX = {"..xx..","..xx..","xxxxxx","xxxxxx","..xx..","..xx..","..xx..","..xx.."}
function robe(c, rp, trim, o) o = o or {}; local S, T = c.S, c.T; skirt(c,o.y or 60.6,o.fl or 5,o.n or 8,o.amp or 1.4,rp); torso2(c,rp); fold(S(28,25),S(28.8,31),S(28.4,37),rp,0.45); fold(S(36.4,26),S(35.8,31),S(36,37),rp,0.4,true)
  if trim then local a, b = T(26-(o.fl or 5)+c.sk,(o.y or 60.6)-2.2), T(38+(o.fl or 5)+c.sk,(o.y or 60.6)-2.6); ribbon(a,mid(a,b,0.33),mid(a,b,0.66),b,0.45,0.55,0.45,trim,{clip=true}) end end
function widesleeve(rp, hand, w) return {up=rp,low=nil,hand=hand,w=w or 1.12} end

---------------------------------------------------------------- 마을 사제: 상아색 제의 · 금빛 성물 · 서서 기도
local function monstrance(h, a, c) local g = c.p.glow; return brush(function() local V = function(t,d) return polar(polar(h,a,t),a-90,d) end
  bar(V(-5,0),V(6,0),0.65,0.75,0.65,GOLD); ball(V(1.8,0)[1],V(1.8,0)[2],1.1,1,GOLD); local q = V(9.4,0)
  for i=0,11 do local z = i*30; bar(polar(q,z,2.4),polar(q,z,(i%2==0) and (g and 6.6 or 5) or (g and 4.8 or 3.8)),0.7,0.6,0.1,g and HOLY or GOLD,{k=(i%2==0) and 0 or 1}) end
  ball(q[1],q[2],2.9,2.9,GOLD); ball(q[1],q[2],1.9,1.9,g and {HOLY[1],HOLY[1],HOLY[1],HOLY[2],HOLY[2]} or IVOR,0); bar({q[1],q[2]-1.2},{q[1],q[2]+1.2},0.3,0.3,0.3,GOLD,{k=1}); bar({q[1]-0.9,q[2]-0.3},{q[1]+0.9,q[2]-0.3},0.3,0.3,0.3,GOLD,{k=1}) end) end
MOVES.priest = {kind="pray", robe=true, stride=4.6, lift=1.6, more=function(add, tag, base, k)
  -- 기도 (되풀이): 성물을 높이 들고 빛을 냄
  for i=0,7 do local ph = i/8*2*pi; local s = (1-cos(ph))*0.5; local q = {k[3].nh[1]+0.2,k[3].nh[2]-9.6+s}
    add(P(k[3],{nh=sh(k[3].nh,0,s),fh=sh(k[3].fh,0,s),b=0.4+s*0.6,ph=ph,glow=1,blink=true}),.14, fx(function() for j=0,7 do local a = j*45+i*5.6; local r = 9+((j+i)%3)*1.6; bar(polar(q,a,r),polar(q,a,r+3.4+s*2),0.15,0.55,0.05,HOLY,{k=(j%2)}) end; crescent(q,13+s*2.4,180,-180,0.8,HOLY) end)) end; tag("pray",8) end}
person("priest", {nolegs=true, legs={pants=PANT,boot=LEATH}, arm=widesleeve(IVOR,PSKN), neck=IVOR,
  back=function(c) return cape2(c,MONK,57,{n=5,amp=1.2,x=-1.6}) end,
  coat=function(c) local S, T = c.S, c.T; robe(c,IVOR,GOLD)
    for i=-1,1,2 do ribbon(S(32.8+i*2.6,22),S(32.8+i*2.8,30),T(32.8+i*3,42),T(32.8+i*3.6+c.sk,55),1.0,1.2,1.4,MUST,{k=i>0 and 1 or 0}); for j=0,3 do local q = j<2 and S(32.8+i*2.8,27+j*5) or T(32.8+i*(3+(j-2)*0.2),43+(j-2)*7); ball(q[1],q[2],0.5,0.5,IVOR,0) end end
    belt(S(26.4,37),S(37.8,37),FUR,0.8); ribbon(S(30,37.4),T(29.4,43),T(29.8,47),T(29+c.sk*0.6,52),0.45,0.45,0.6,FUR); local q = T(24.6,42); shape({{q[1]-2,q[2]-2.4},{q[1]+2,q[2]-2.4},{q[1]+2,q[2]+2.6},{q[1]-2,q[2]+2.6}}, LEATH[2]); bar({q[1]-1.8,q[2]+2},{q[1]+1.8,q[2]+2},0.4,0.4,0.4,IVOR) end,
  after=function(im,c) local q = c.T(24.2,40.8); badge(im,q,{".x.","xxx",".x."},{x=GOLD[1]}); stain(im,c.T(38,54),1.6,4) end,
  collar=function(c) local S = c.S; return brush(function() mass({S(23.8,27),S(26.6,21.8),S(31,19.6),S(35.4,19.6),S(39,22),S(41,27),S(37,28.6),S(32.8,30.6),S(28,29)}, IVOR); ribbon(S(24,27),S(28,29.2),S(36.6,29.2),S(40.8,27),0.4,0.5,0.4,GOLD,{clip=true}); fold(S(29,21),S(27.4,24),S(27,27.6),IVOR,0.35,true); fold(S(35.8,21),S(37.4,24),S(37.6,27),IVOR,0.35,true) end) end,
  weapon=monstrance,
  head=function(E) local p, R = E.p, E.R; E.sidehair(GRYH,3,-3); E.bald(PSKN); E.face(PSKN); E.ear(PSKN); E.mouth(PSKN)
    for i=0,6 do local t=i/6; E.LK({-1+t*1,-19.8+t*0.4},{-5-t*3,-20+t*3},{-8.4-t*0.6,-16+t*3},{-8.8+t*2.4,-11+t*5},1.35,GRYH,{k=i%2}) end; for i=0,3 do E.LK({3+i*0.6,-20.6},{5+i,-20},{7.4+i*0.4,-18},{8.6,-15.4+i*1.4},0.9,GRYH,{k=i%2}) end
    R({-1.6,-1.4},{0,-0.8},{1.4,0.2},{2,1.8},0.6,0.8,0.2,GRYH); R({5.4,-1.6},{4.6,-0.6},{3.6,0.4},{2.6,1.8},0.6,0.8,0.2,GRYH)
    return facing("old",p), TN("#8C867E","#94A8B0","#56666E",{q="#B08870",s="#A07458"}) end})

---------------------------------------------------------------- 은도끼 수도사: 두건 · 은빛 도끼
MOVES.silver_monk = {kind="chop", fx="silver", thick=4.2}
person("silver_monk", {dim={tw=1.08,aw=1.08}, legs={pants=MONK,boot=LEATH,cuff=STEEL}, arm={up=MONK,low=STEEL,hand=DSKN}, neck=MONK,
  coat=function(c) local S, T = c.S, c.T; skirt(c,54,3,7,1.8,MONK); torso2(c,MONK); panel(c,28.8,37,23.4,55.4,IVOR,{n=3,amp=1.2}); ribbon(S(29.4,24),S(29.2,30),S(29.2,37),T(27.6,54),0.35,0.4,0.35,GOLD,{clip=true}); ribbon(S(36.6,24),S(36.6,30),S(36.6,37),T(38.6,54),0.35,0.4,0.35,GOLD,{k=1,clip=true}); belt(S(26,37),S(38,37),LEATH,1.1); ribbon(S(35,37.6),T(37,42),T(36.6,45),T(37.4,49),0.4,0.45,0.4,FUR); end,
  after=function(im,c) badge(im,c.S(31.2,27.6),BIGX,{x=hex("#6E5A38")}); badge(im,c.S(31,36),BUCK,BKR); stain(im,c.T(33,48),2.2,5); local q = c.T(37.2,49); badge(im,q,{".x.","xxx",".x."},{x=SILV[1]}) end,
  weapon=function(h,a) return axe2(h,a,9,18,1.05,SILV,WOOD,{gold=true}) end, pauld=function(c) return pauldron2(c,false,STEEL,2,3.5) end,
  head=function(E) local p = E.p; E.hoodback(IVOR); E.face(DSKN); E.beard(STUB,3,8); E.mouth(DSKN); E.shade(DSKN[3],-11.8); E.hoodrim(IVOR); return facing("angry",p), TN("#3A2C28","#AEBCC4","#5A6870") end})

---------------------------------------------------------------- 은도끼 수도사단장 (강한 몹): 은 갑옷 · 큰 양날 도끼
MOVES.axe_prior = {base={sa=30,nh={29,42}}, kind="chop", fx="silver", boss=true, reach=3, thick=5, mote={"#FFFFFF","#9FB4D0"}, tipat=20}
person("axe_prior", {dim={tw=1.24,hw=1.05,lw=1.16,aw=1.22}, legs={pants=STEEL,boot=STEEL,cuff=GOLD,knee=STEEL,style="plate",metal=STEEL}, arm={up=STEEL,low=STEEL,hand=GLOVE,style="plate"}, neck=STEEL, gx=38,
  cape=function(c) local im = cape2(c,IVOR,57,{n=6,amp=1.8}); return im end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,52,3,5,1.2,STEEL,{k=2}); torso2(c,STEEL); panel(c,27.6,38,22.6,55,IVOR,{n=4,amp=1.4}); for _, x in ipairs{28.2,37.4} do ribbon(S(x,23),S(x,30),S(x,37),T(x+(x<33 and -1.4 or 1.4),54),0.5,0.6,0.5,GOLD,{k=x>33 and 1 or 0,clip=true}) end; belt(S(25.8,37),S(38.4,37),LEATH,1.4); for i=0,4 do local q = S(27+i*2.6,37.4); dot(q[1],q[2],0.5,GOLD,-1) end end,
  after=function(im,c) local q = tp(c.S(32.8,30)); if not XF then for j=-8,9 do for i=-1,1 do pset(im,q[1]+i,q[2]+j,GOLD[i==1 and 3 or i==0 and 2 or 1]) end end; for i=-6,6 do for j=-1,1 do pset(im,q[1]+i,q[2]-2+j,GOLD[j==1 and 3 or j==0 and 2 or 1]) end end end; stain(im,c.T(35,47),2.4,2); stain(im,c.S(29,27),1.6,4) end,
  weapon=function(h,a) return axe2(h,a,10,20,1.12,SILV,WOOD,{double=true,gold=true}) end,
  pauld=function(c) local a = pauldron2(c,true,STEEL,3,4,GOLD); a:drawImage(pauldron2(c,false,STEEL,3,4.6,GOLD)); return a end,
  head=function(E) local p, R = E.p, E.R; E.sidehair(GRYH,4,1); E.bald(DSKN); E.face(DSKN); E.ear(DSKN); E.beard(GRYH,9,10,{taper=0.66}); E.mouth(DSKN)
    for i=0,6 do local t=i/6; E.LK({-1+t*1,-19.6+t*0.4},{-5-t*3,-20.4+t*3},{-9-t*0.6,-16+t*3},{-9.4+t*2.4,-11+t*6},1.5,GRYH,{k=i%2}) end; for i=0,3 do E.LK({3+i*0.6,-20.6},{5+i,-20.6},{8+i*0.4,-18},{9,-14.4+i*1.4},1,GRYH,{k=i%2}) end
    E.after = function(im, px) if XF then return end; for i=0,8 do px(-3.6+i*0.4,-15+i*1.1,hex("#E4B494")) end end
    return facing("angry",p), TN("#A8A29A","#C8D8E4","#60748A") end})

---------------------------------------------------------------- 망령 수도원장 오도 (강한 몹): 반쯤 망령이 된 성직자
function crozier(h, a, back, len, rp, glow, bell) return brush(function() local V = function(t,d) return polar(polar(h,a,t),a-90,d) end; shaft(h,a,back,len,rp==BONE and BONE or WOOD,0.75)
  bar(V(len-2,0),V(len+1,0),1.1,1.2,1.1,rp); ribbon(V(len+1,0),V(len+4,-0.4),V(len+8,0.6),V(len+7.6,3.6),0.9,1.0,0.9,rp); ribbon(V(len+7.6,3.6),V(len+7,6.4),V(len+3.2,6),V(len+3.6,3.4),0.9,0.85,0.5,rp,{k=1})
  if glow then ball(V(len+5.2,3.6)[1],V(len+5.2,3.6)[2],1.4,1.4,glow,-1) end
  if bell then local q = V(len+2,5.4); ribbon({q[1],q[2]},{q[1]-0.4,q[2]+1.4},{q[1]-0.2,q[2]+2.6},{q[1],q[2]+3.8},0.7,1.4,2,bell); dot(q[1],q[2]+4.4,0.6,bell,1) end end) end
function mitre(E, rp, trim, gem) local R = E.R; E.S({{-8,-16},{-9.4,-22},{-4.4,-31},{0.6,-35.4},{5.4,-30.4},{8.8,-22},{8.4,-16.6},{1,-18}}, rp[2]); E.S({{1.2,-34.8},{5.4,-30.4},{8.8,-22},{8.4,-16.6},{3.4,-17.6}}, rp[3]); E.S({{-7.4,-17.4},{-8.4,-22},{-4.4,-29.6},{-3.6,-18}}, rp[1])
  R({0.8,-35},{1.4,-30},{1.8,-24},{1.6,-18},0.7,0.8,0.7,trim); R({-8.4,-16.6},{-3,-18.8},{4,-19},{8.8,-17},1.1,1.3,1.1,trim); R({-9.2,-22},{-5,-30},{-2,-33},{0.6,-35.4},0.4,0.5,0.4,trim); R({8.8,-22},{5.6,-30},{3,-33.4},{0.6,-35.4},0.4,0.5,0.4,trim,{k=1}); E.B(1.4,-18.6,1.2,1.2,gem or TEAL,-1) end
MOVES.abbot = {kind="chop", fx="ghost", boss=true, robe=true, stride=4, lift=1, reach=3, thick=4.4, mote={"#C8FFF0","#5CB0A4"}, tipat=24, base={nh={39,40},sa=78,two=8}}
person("abbot", {dim={tw=1.1,aw=1.05}, nolegs=true, legs={pants=PANT,boot=LEATH}, arm=widesleeve(ABB,GHST,1.25), neck=GHST, gx=36,
  cape=function(c) return cape2(c,ABB,59,{n=7,amp=4.4,k=2,x=2}) end,
  coat=function(c) local S, T = c.S, c.T; robe(c,ABB,nil,{amp=5.4,n=9,y=61,fl=5}); for i=-1,1,2 do ribbon(S(32.8+i*2.8,22),S(32.8+i*3,30),T(32.8+i*3.2,42),T(32.8+i*4+c.sk,56),1.3,1.6,1.7,HOLY,{k=2}); for j=0,2 do local q = T(32.8+i*(3+j*0.3),41+j*5.4); ball(q[1],q[2],0.7,0.7,GHST,-1) end end; belt(S(26.2,37),S(38,37),GOLD,0.9)
    ribbon(S(28,24),S(30,31),S(35.6,31.6),S(37.6,24),0.35,0.45,0.35,GOLD,{clip=true}); local q = S(33,31.4); bar({q[1],q[2]-1},{q[1],q[2]+4},0.6,0.6,0.6,GOLD); bar({q[1]-1.8,q[2]+0.8},{q[1]+1.8,q[2]+0.8},0.6,0.6,0.6,GOLD) end,
  collar=function(c) local S = c.S; return brush(function() for i=0,1 do ribbon(S(24+i,24.6+i*2.4),S(28,28+i*2),S(36.6,28.2+i*2),S(41-i,24.6+i*2.4),1.7,1.9,1.4,ABB,{k=i}) end; ribbon(S(24,26),S(28,29.8),S(36.6,30),S(41,26),0.4,0.45,0.4,GOLD,{clip=true}) end) end,
  weapon=function(h,a) return crozier(h,a,14,22,GOLD,GHST,GOLD) end,
  head=function(E) local p, R = E.p, E.R; for i=0,4 do E.LK({-5,-14+i},{-9.6-E.fl*2,-10+i},{-10-E.fl*4,-3+i},{-11+i*1.6-E.fl*5+E.sw,4+i*1.4},1.5,GHST,{k=1+i%2}) end; E.B(-0.2,-13.6,8.8,8.8,GHST,2); E.face(GHST)
    E.S({{-3.8,-10.8},{-0.6,-10.8},{-0.4,-6.4},{-2.6,-5.8},{-4,-8}}, GHST[5]); E.S({{3.4,-10.8},{6.6,-10.8},{6.8,-7},{5,-5.8},{3.4,-7}}, GHST[5]); E.S({{-3.4,-4.4},{-0.6,-4.8},{0.4,-1.6},{-1,-1.8}}, GHST[3])
    for i=0,5 do R({-1.6+i*1.5,-2.4+abs(i-2.5)*0.3},{-1.4+i*1.4,1},{-0.6+i*1,5},{0.6+i*0.6-E.fl*3+E.sw*0.5,9.4-abs(i-2.5)*1.6},1,1.1,0.1,GHST,{k=i%2}) end
    if p.atk then E.S({{0.4,-3.4},{5.4,-3.6},{4.8,1.4},{1.6,1.4}}, hex("#0E2024")) else R({0.6,-2.2},{2.2,-1.7},{3.6,-1.7},{5.2,-2.4},0.3,0.4,0.3,GHST,{k=4}) end; mitre(E,ABB,GOLD,GHST)
    E.after = function(im, px) if p.blink or XF then return end; for _, o in ipairs{-2.4,4.8} do px(o,-8.4,hex("#EAFFF8")); px(o+1,-8.4,hex("#8FF0DC")); px(o,-7.4,hex("#8FF0DC")); px(o+1,-7.4,hex("#3E9C90")) end end end})
-- 아래로 갈수록 비쳐 보임
POST = POST or {}
POST.abbot = function(im, p) if p.xf then return end; for y=0,H-1 do local k = (y-(FY0-34*CK))/(34*CK); if k>0 then for x=0,W-1 do local c = im:getPixel(x,y); if pc.rgbaA(c)>0 then im:drawPixel(x,y,pc.rgba(floor(pc.rgbaR(c)*(1-k*0.25)),floor(min(255,pc.rgbaG(c)*(1+k*0.12))),floor(min(255,pc.rgbaB(c)*(1+k*0.12))),floor(255-k*150))) end end end end end

---------------------------------------------------------------- 자경단: 밀짚모자 · 쇠스랑 · 횃불
MOVES.vigilante = {kind="stab", fx="pale", reach=0, base={nh={27,41},fh={47,31},sa=24}}
for i=1,6 do MOVES.vigilante[i] = {fh=({{46,28},{44,26},{46,22},{47,23},{47,27},{47,30}})[i]} end
person("vigilante", {dim={tw=1.02}, legs={pants=PANT,boot=HIDE,cuff=RAGC}, arm={up=LINEN,hand=DSKN}, gx=36,
  coat=function(c) local S, T = c.S, c.T; skirt(c,48,2,5,1.4,CLOTH,{k=1}); torso2(c,LINEN); vest(c,CLOTH,2.2); panel(c,28.6,37,31,50,RAGC,{n=3,amp=1}); belt(S(26.4,36.6),S(37.8,36.6),FUR,0.8); for i=0,2 do bar(S(31.2,26+i*2.4),S(34.6,26.8+i*2.4),0.24,0.28,0.24,HIDE) end; bar(T(30,43),T(33,43.4),0.3,0.3,0.3,HIDE); bar(T(30,43),T(30.2,46),0.3,0.3,0.3,HIDE) end,
  after=function(im,c) for i=0,5 do local q = tp(c.T(29+hash(i,1)*8,41+hash(i,2)*8)); if not XF then pset(im,q[1],q[2],RAGC[4]) end end end,
  weapon=function(h,a) return spear2(h,a,13,20,IRNR,WOOD,{fork=true}) end, farhand=function(h,c) return torch2(h,74,c.ph,9) end,
  head=function(E) local p = E.p; E.sidehair(NUTB,4,0); E.B(-0.2,-13.4,9,9,NUTB,1); E.face(DSKN); E.ear(DSKN); for i=0,8 do E.R({-3+i*1.2,-3.4+abs(i-4)*-0.3},{-3+i*1.2,-2.8},{-2.8+i*1.2,-2.4},{-2.6+i*1.2,-1.8},0.4,0.4,0.1,NUTB,{k=1}) end; E.mouth(DSKN); E.shade(DSKN[3],-12); E.straw(STRAW,CLOTH)
    for i=0,3 do E.R({-12+i*0.8,-12.6},{-13+i,-11.6},{-14+i*1.2,-11},{-15+i*1.4,-9.6},0.4,0.4,0.1,STRAW,{k=i%2}) end
    return facing("angry",p), TN("#4A3426","#A89060","#4C3C26") end})

---------------------------------------------------------------- 로완 (2막 동료): 밀짚모자 · 짧은 수염 · 허리에 멘 붉은 북. 횃불은 안 듦
local DRUM = ramp("#E8707A","#B83444","#7C2030","#4C1622","#2C1018")
MOVES.h_rowan = MOVES.vigilante
person("h_rowan", {dim={tw=1.06}, legs={pants=MOSS,boot=LEATH,cuff=RAGC}, arm={up=LINEN,hand=DSKN}, gx=36,
  coat=function(c) local S, T = c.S, c.T; skirt(c,47,2,5,1,MOSS,{k=1}); torso2(c,LINEN); vest(c,LEATH,2.4); belt(S(26.4,36.6),S(37.8,36.6),HIDE,0.9); bar(S(26.4,22.6),S(38,35),0.9,0.9,0.9,DRUM,{clip=true}) end,
  weapon=function(h,a) return spear2(h,a,13,20,IRNR,WOOD,{fork=true}) end,
  top=function(c) return brush(function() local q = c.T(25.4,41.4); local x, y = q[1]-c.w*0.3, q[2]; mass({{x-5.6,y-3.4},{x+5.6,y-3.4},{x+5,y+5},{x-5,y+5}}, DRUM); ball(x,y+4.8,5,1.5,DRUM,2); for i=0,4 do bar({x-5+i*2.2,y-2.6},{x-3.9+i*2.2,y+4.6},0.28,0.3,0.28,GOLD); bar({x-3.9+i*2.2,y+4.6},{x-2.8+i*2.2,y-2.6},0.28,0.3,0.28,GOLD) end; ball(x,y-3.6,5.8,2.1,LEATH,1); ball(x,y-3.9,5,1.6,IVOR,0) end) end,
  head=function(E) local p = E.p; E.sidehair(NUTB,4,0); E.B(-0.2,-13.4,9,9,NUTB,1); E.face(DSKN); E.ear(DSKN); E.beard(NUTB,2.6,9); E.mouth(DSKN); E.shade(DSKN[3],-12); E.straw(STRAW,DRUM)
    return facing("calm",p), TN("#5A3E2C","#A8C090","#4C5C38") end})

---------------------------------------------------------------- 석궁병
MOVES.crossbowman = {kind="aim", muzzle=20, base={nh={28,39},sa=26}}
for i, q in ipairs{{30,33},{32,27.6},{33,27},{29,26},{30,31},{29,37}} do MOVES.crossbowman[i] = {nh=q} end
person("crossbowman", {dim={}, legs={pants=GREY,boot=LEATH,cuff=IRON,knee=LEATH}, arm={up=GREY,low=LEATH,hand=GLOVE}, neck=IRON, gx=40, wback=true, farfront=true,
  coat=function(c) local S, T = c.S, c.T; skirt(c,49,2.2,4,1,GREY); torso2(c,GREY); for i=0,3 do bar(S(27.6+i*3,22+abs(i-1.6)),S(27.4+i*3.1,36.6),0.24,0.3,0.24,GREY,{k=2,clip=true}) end; for i=0,2 do bar(S(25.6,26.4+i*3.6),S(38.6,26.8+i*3.6),0.2,0.24,0.2,GREY,{k=1,clip=true}) end; for i=0,2 do bar(T(25.6+i*4.6,40),T(24.6+i*5.4,48),0.24,0.3,0.24,GREY,{k=2,clip=true}) end; belt(S(26.2,37),S(37.8,37),LEATH,1); strap(S(26,24),S(37.6,35.6),LEATH) end,
  after=function(im,c) badge(im,c.S(31,36),BUCK,BKR); badge(im,c.S(34.4,27.4),CROSS,{x=SILV[2]}) end,
  top=function(c) local T = c.T; return brush(function() bar(T(24.4,38),T(22.6,46),1.9,2,1.8,LEATH); for i=0,2 do bar(T(23+i*1.1,37.6),T(23.4+i*1.1,34.6-i%2),0.3,0.3,0.3,WOOD); dot(T(23.4+i*1.1,34.2-i%2)[1],T(23.4+i*1.1,34.2-i%2)[2],0.6,SILV,-1) end; bar(T(22.6,39.6),T(26.2,40.2),0.4,0.45,0.4,IRON) end) end,
  weapon=function(h,a,c) return crossbow2(h,a,c.p.cocked and not c.p.ground) end, pauld=function(c) return pauldron2(c,false,IRON,2,3.4) end,
  head=function(E) local p = E.p; coif(E,IRON); E.face(DSKN); coif2(E,IRON); E.S({{-4.6,-6.4},{2,-7},{8.2,-6.6},{7.6,-3},{4.4,0.4},{2.4,0.8},{0.2,0},{-3.4,-3}}, IRON[3]); E.R({-4.4,-6.2},{0,-7},{4,-7},{8.2,-6.4},0.35,0.4,0.35,IRON,{k=-1}); E.shade(DSKN[3],-12); E.kettle(GREY,IRON); local f = facing("calm",p); return {f[1],f[2],f[3],f[4],f[5]}, TN("#3A2C28","#A8B4B8","#505C62") end})

---------------------------------------------------------------- 교단 심판관: 통투구 · 은 갑옷 · 성광탄
MOVES.hunter_knight = {[2]={sa=126,nh={20,18}}, kind="slash", fx="silver", thick=4, base={sa=30}, more=function(add, tag, base, k)
  -- 성광탄: 왼손을 치켜들어 빛을 쏘아 올림
  local A, B2 = P(base,{fh={44,24},u=-0.6}), P(base,{fh={45,13},u=0.6,ha=8})
  local function flare(n) return fx(function() local q = {45.8,5-n*2.4}; burst(q,6+n*2.6,HOLY,1); crescent(q,5+n*3.4,180,-180,1.4-n*0.3,HOLY); bar({45.4,11},{q[1],q[2]+3},0.2,0.7,0.6,HOLY,{k=0}) end) end
  add(lerp(base,A,0.7),.08); add(A,.12); add(B2,.08,flare(0)); add(B2,.1,flare(1)); add(B2,.12,flare(2)); add(lerp(B2,base,0.6),.1); tag("flare",6) end}
person("hunter_knight", {dim={tw=1.12,lw=1.06,aw=1.1}, legs={pants=STEEL,boot=STEEL,cuff=STEEL,knee=STEEL,style="plate",metal=STEEL}, arm={up=STEEL,low=STEEL,hand=STEEL,style="plate"}, neck=STEEL, gx=40,
  cape=function(c) return cape2(c,GREY,56,{n=5,amp=1.8}) end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,50,2.6,4,1,STEEL,{k=2}); torso2(c,STEEL); cuirass(c,STEEL); panel(c,28.6,37.2,27,53,IVOR,{n=3,amp=1.2}); belt(S(26,37),S(38,37),LEATH,1.1) end,
  after=function(im,c) badge(im,c.S(31.4,28.6),BIGX,{x=hex("#33303C")}); badge(im,c.S(31,36),BUCK,BKR); stain(im,c.T(35,47),2,3) end,
  weapon=function(h,a) return blade2(h,a,29,1.7,SILV,LEATH,STEEL,{g=1.2}) end,
  pauld=function(c) return pauldron2(c,false,STEEL,3,4) end,
  head=function(E) local R = E.R; E.S({{-8,-21},{-3,-23.6},{4,-23.6},{8.4,-21},{9,-10},{8,-2},{3.6,1.4},{-4,-0.6},{-8,-6}}, STEEL[2]); E.S({{4,-23.6},{8.4,-21},{9,-10},{8,-2},{3.6,1.4},{3.8,-11}}, STEEL[3]); E.S({{-7.4,-20.4},{-3.4,-22.8},{-2.6,-12},{-3.4,-1.6},{-7.4,-6}}, STEEL[1])
    R({-8,-21},{-3,-23.8},{4,-23.8},{8.4,-21},0.6,0.8,0.6,STEEL,{k=0}); R({3.6,-23},{4.2,-16},{4,-8},{3.6,1},0.55,0.7,0.5,GOLD); R({-6.4,-11.2},{-1,-11.8},{5,-11.8},{8.8,-11},0.55,0.65,0.55,GOLD); R({-6,-9.6},{-1,-10.2},{5,-10.2},{8.8,-9.6},0.7,0.85,0.7,STEEL,{k=4}); for i=0,5 do E.B(-2.8+(i%3)*1.9,-5.6+floor(i/3)*2,0.5,0.5,STEEL,4); if i%3<2 then E.B(5.4+(i%3)*1.5,-5.6+floor(i/3)*2,0.45,0.5,STEEL,4) end end
    R({-7.8,-7},{-8,-4},{-6,-1.6},{-3.6,-0.4},0.5,0.6,0.4,STEEL,{k=2}); for i=0,1 do E.B(-6.4,-17+i*9,0.6,0.6,STEEL,-1) end
    E.after = function(im, px) if E.p.blink or XF then return end; px(0,-9.8,hex("#FFF2C0")); px(6.4,-9.8,hex("#FFF2C0")) end end})

---------------------------------------------------------------- 제국 사냥꾼 정찰병: 챙 넓은 모자 · 긴 외투 · 횃불
local function torchfly(n) return fx(function() local q = {58+n*8,24+(n-1.4)^2*1.2}; local a = 40-n*70; bar(polar(q,a,-4),polar(q,a,4),0.8,0.85,0.8,WOOD); flame2(polar(q,a,4.6),n,0.95); for i=1,4 do dot(q[1]-i*3,q[2]-0.6+i*0.6,0.7-i*0.12,FLAME,1+i%3) end end) end
local function torchhand(h, a, c) local p = c.p; if p.thrown then return nothing() end; if p.ground then return brush(function() bar({40,58.4},{52,58.2},0.85,0.9,0.85,WOOD); bar({50,58.2},{53,58.2},1.3,1.4,1.2,RAGC,{k=2}) end) end; return torch2(h,p.na or 70,c.ph,9) end
MOVES.empire_scout = {kind="throw", missile=torchfly}
person("empire_scout", {dim={}, legs={pants=PANT,boot=LEATH,cuff=LEATH}, arm={up=MOSS,low=LEATH,hand=GLOVE}, neck=MOSS,
  back=function(c) local S = c.S; return brush(function() for i=0,2 do local a, d = S(20.4+i*1.8,15.4-i%2),S(25.6+i*1.2,33); bar(a,d,0.8,0.85,0.8,WOOD,{k=i%2}); bar(a,mid(a,d,0.16),1.3,1.4,1.2,RAGC,{k=1+i%2}) end; bar(S(21.6,22.6),S(27.6,21),0.6,0.7,0.6,LEATH) end) end,
  cape=function(c) return cape2(c,MOSS,56,{n=5,amp=1.6}) end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,54,3.4,4,1.2,MOSS); torso2(c,MOSS); panel(c,31.4,35.6,24,46,DARK,{n=2,amp=0.6}); fold(S(31.4,23),S(31,30),T(30,52),MOSS,0.5); fold(S(35.8,23),S(36,30),T(37.4,52),MOSS,0.5,true); for i=0,3 do for _, x in ipairs{29.8,37} do local q = S(x,26+i*3); dot(q[1],q[2],0.5,SILV,0) end end; strap(S(26,24),S(37.8,35.4),LEATH); belt(S(26,37),S(38,37),LEATH,1.1); pouchat2(c,36.6,41.6); pouchat2(c,26.4,41.8) end,
  after=function(im,c) badge(im,c.S(31,36),BUCK,BKR); badge(im,c.S(27.4,26.4),{"x.x",".x.","x.x"},{x=SILV[2]}) end,
  collar=function(c) local S = c.S; return brush(function() mass({S(25,26),S(27,18.6),S(31,20.6),S(36,20.6),S(39,18.6),S(40,26),S(33.4,28)}, MOSS); fold(S(33,21),S(33.2,24),S(33.2,27),MOSS,0.5) end) end,
  weapon=torchhand,
  head=function(E) local p, R = E.p, E.R; E.sidehair(BLKH,3,-1); E.B(-0.2,-13,8.8,8.6,BLKH,1); E.face(PSKN); E.S({{-5.6,-7},{2,-7.8},{8.4,-7.2},{8,-3},{4.6,0.6},{2.4,1.2},{0,0.4},{-4,-3}}, DARK[2]); R({-5.4,-7},{0,-8},{4,-8},{8.4,-7.2},0.4,0.45,0.4,DARK,{k=-1}); R({-3.4,-4.4},{0,-2.8},{3,-2.4},{7.6,-4},0.4,0.5,0.4,DARK,{k=2}); E.shade(PSKN[4],-11.8); E.hat(DARK,LEATH,{wide=1.4}); R({6.4,-17},{7,-18},{7.2,-18.6},{7.4,-19.4},0.9,0.9,0.7,SILV)
    local f = facing("calm",p); return {f[1],f[2],f[3],f[4],f[5]}, TN("#241C20","#C8D8E0","#5C7078") end})
function pouchat2(c, x, y) local q = c.T(x,y); ribbon({q[1]-1.8,q[2]},{q[1]-0.6,q[2]-0.6},{q[1]+1.2,q[2]-0.4},{q[1]+2,q[2]+0.4},2,2.2,1.8,LEATH); bar({q[1]-2,q[2]-0.8},{q[1]+2.2,q[2]-0.4},0.35,0.4,0.35,LEATH,{k=2}); dot(q[1],q[2]+0.2,0.4,GOLD,1) end

---------------------------------------------------------------- 현상금 사냥꾼: 긴 머리 · 수배서 · 은 단검
MOVES.bounty_hunter = {kind="throw", missile=torchfly, base={fa=30}}
person("bounty_hunter", {dim={tw=1.06,aw=1.04}, legs={pants=DARK,boot=HIDE,cuff=IRNR,knee=HIDE}, arm={up=HIDE,low=IRNR,hand=GLOVE},
  cape=function(c) return cape2(c,HIDE,55,{n=6,amp=2.6}) end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,53,3.6,5,1.6,HIDE); torso2(c,HIDE); mass({S(29.4,22),S(36.6,22),S(36.6,30),S(36,38),S(29.4,38),S(29,30)}, DARK); bar(S(25.6,24.4),S(38,35.6),1.2,1.2,1.2,LEATH,{clip=true}); fold(S(29.2,23),S(28.6,30),T(28,50),HIDE,0.5); belt(S(26,37),S(38,37),LEATH,1.2)
    local q = T(25.4,44); shape({{q[1]-2.4,q[2]-4},{q[1]+2.4,q[2]-4.4},{q[1]+2.8,q[2]+3.4},{q[1]-1,q[2]+3},{q[1]-2,q[2]+4}}, IVOR[2]); shape({{q[1]+0.6,q[2]-4.2},{q[1]+2.4,q[2]-4.4},{q[1]+2.8,q[2]+3.4},{q[1]+0.6,q[2]+3.2}}, IVOR[3]); ball(q[1],q[2]-0.8,1.3,1.5,HIDE,2); bar({q[1]-1.4,q[2]+1.8},{q[1]+1.6,q[2]+1.6},0.3,0.3,0.3,HIDE,{k=1}) end,
  after=function(im,c) if XF then return end; for i=0,3 do stamp(im,c.S(27.6+i*2.9,25.6+i*2.7),{"M","M","m","l"},{M=SILV[1],m=SILV[3],l=LEATH[1]}) end; stamp(im,c.S(31,36),BUCK,BKR); stain(im,c.T(37,48),1.8,3) end,
  collar=function(c) local S = c.S; return brush(function() for i=0,2 do ribbon(S(25.4+i*0.8,19.8+i*1.7),S(29,23.6+i*1.6),S(35,23.6+i*1.5),S(39.6-i*0.8,20+i*1.6),1.2,1.5,1,CLOTH,{k=(i%2==0) and 0 or 1}) end; for i=0,1 do ribbon(S(25.6,22),S(23-c.w*0.6,24+i*2),S(20-c.w*1.4,26+i*3),S(16.6-c.w*2,28+i*4),1.1,1.4,0.3,CLOTH,{k=i}) end end) end,
  weapon=torchhand, farhand=function(h,c) return dagger(h,c.p.fa or 30,1) end, pauld=function(c) return pauldron2(c,false,HIDE,2,3.7,IRNR) end,
  head=function(E) local p, R, LK = E.p, E.R, E.LK; for i=0,5 do LK({-4,-18+i},{-10,-15+i*1.4},{-11-E.fl*3,-7+i},{-12.6+i*1.5-E.fl*6+E.sw,2+i*0.8},1.8,GRYH,{k=i%2}) end; E.B(-0.4,-13.4,9.2,9.2,GRYH,1); E.face(DSKN); E.ear(DSKN); for i=0,8 do R({-3+i*1.2,-3.6-abs(i-4)*0.3},{-3+i*1.2,-3},{-2.8+i*1.2,-2.4},{-2.4+i*1.2,-1.4},0.5,0.5,0.1,GRYH,{k=1}) end; E.mouth(DSKN)
    E.crown(GRYH,{back=7,x=4,bang={{-6,-6,1.5},{-4,-10.6,1.2},{6.8,-12.4,1.1},{9,-7,1.4}}})
    E.after = function(im, px) if XF then return end; for i=0,9 do px(3.4+i*0.35,-14+i*1.05,hex("#E8BC9C")) end end
    return facing("angry",p), TN("#7A746C","#D8C070","#6A5428") end})

-- 불이 꺼진 그림: 순찰병 · 자경단 (횃불이 꺼짐) · 추적자 둘 (방금 던져서 빈 횃불)
for _, n in ipairs{"road_patrol","vigilante","empire_scout","bounty_hunter"} do local f = FIG[n]; MOVES[n.."_off"] = MOVES[n]
  FIG[n.."_off"] = function(p) FIREOUT = true; local r = f(p); FIREOUT = false; return r end end
