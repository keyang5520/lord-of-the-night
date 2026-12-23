-- 사람 적 틀 + 동쪽 (도적 · 남작령). person(이름, 그림 정의)
function person(name, D)
  FIG[name] = function(p0)
    local c = bodyframe(p0, D.dim); local p, S = c.p, c.S; local out = {}
    local function put(n, im, k) if im then out[#out+1] = {n, im, k} end end
    local lf, ln = legs2(c, D.legs)
    local function weapon() if not D.weapon then return end
      if p.ground then local x = XF; XF = nil; local im = D.weapon({D.gx or 42,58.4},D.ga or 1,c); XF = x; return im end; return D.weapon(p.nh, p.sa or 0, c) end
    if p.ground then put("weapon", weapon()) end
    if D.cape then put("cape", D.cape(c)) end; if D.back then put("back", D.back(c)) end
    local af = p.fh and arm2(c, S(38.2,25.4), p.fh, p.fs or 1, P(D.armF or D.arm,{ang="fa"}), 1)
    if not D.farfront then put("arm_far", af) end
    if D.farhand and not p.ground then put("far_item", D.farhand(p.fh, c)) end
    if not D.nolegs then put("leg_far", lf); put("leg_near", ln) end
    local im = brush(function() D.coat(c) end); if D.after then D.after(im, c) end; put("coat", im)
    if D.neck~=false then put("neck", brush(function() bar(S(32.6,17.5),S(32.4,23),1.9,1.9,2.3,D.neck or DSKN,{k=1}) end)) end
    if D.collar then put("collar", D.collar(c)) end
    if D.wback and not p.ground then put("weapon", weapon()); if D.farfront then put("arm_far", af) end end
    put("head", headat(name, c)); if D.beardover then put("beard", D.beardover(c)) end
    if not D.wback and not p.ground then put("weapon", weapon()); if D.farfront then put("arm_far", af) end end
    if D.farover and not p.ground then put("shield", D.farover(p.fh, c)) end
    put("arm_near", (arm2(c, S(26.2,26), p.nh, p.ns or -1, P(D.arm,{ang="na",e=p.ne}), 0)))
    if D.pauld then put("pauldron", D.pauld(c)) end; if D.top then put("top", D.top(c)) end
    return out
  end
  if D.head then EHEAD[name] = D.head end
end
function vest(c, rp, open) local S = c.S; mass({S(25.4,23.8),S(28,21.6),S(30.8,21.4),S(33-open,28.4),S(32.6-open,37),S(26.8,37),S(26.8,31)}, rp); mass({S(35.2,21.2),S(38,22.4),S(39.2,25),S(38,31),S(37,37),S(33.6+open*0.4,37),S(34+open*0.4,28.4)}, rp, {k=1}); fold(S(28.6,24),S(29.4,30),S(28.8,36),rp,0.4) end
function badge(im, q, rs, lg) if not XF then stamp(im, q, rs, lg) end end
STRAW = ramp("#D8BC7C","#A88A50","#745C38","#483A28","#2C2520")
NOIR = ramp("#7C7A8C","#4A4856","#2E2C38","#1C1A24","#100F16")
local BUCK = {"MMMm","M..m","mmmm"}
local TOWER = {"x.x.x","xxxxx",".xxx.",".x.x.",".xxx.","xxxxx"}

---------------------------------------------------------------- 도적 궁수: 안대 · 더벅머리
MOVES.bandit_archer = {kind="bow"}
person("bandit_archer", {dim={tw=0.96}, legs={pants=MOSS,boot=HIDE,cuff=RAGC}, arm={up=RAGC,low=HIDE,hand=DSKN}, farfront=true, wback=true,
  back=function(c) local S = c.S
    local q = brush(function() bar(S(21,15.6),S(26.6,31),2.1,2.2,1.9,HIDE); for i=0,2 do local z = mid(S(21,15.6),S(26.6,31),0.05+i*0.3); bar({z[1]-2,z[2]+0.8},{z[1]+2,z[2]-0.8},0.35,0.4,0.35,RST,{k=i==0 and -1 or 2}) end end)
    for i=0,2 do badge(q,S(17.6+i*1.7,11-(i%2)),{"F.F","FFF","fFf",".f.",".w.",".w."},{F=MOSS[1],f=MOSS[3],w=LEATH[3]}) end; return q end,
  coat=function(c) local S = c.S; skirt(c,47,2,5,2.4,MOSS,{k=1}); torso2(c,MOSS); vest(c,HIDE,1.6); strap(S(25.6,24),S(37.4,36),LEATH); belt(S(26.4,37),S(37.6,37),LEATH,1); belt(S(25.8,39.4),S(38.2,38.4),HIDE,0.7) end,
  after=function(im,c) badge(im,c.S(31,36),BUCK,BKR); stain(im,c.S(35,32),1.4,4) end,
  collar=function(c) local S = c.S; return brush(function() for i=0,2 do ribbon(S(25.4+i*0.8,20.6+i*1.6),S(29,24+i*1.5),S(35,24+i*1.4),S(39.4-i*0.8,20.8+i*1.5),1.1,1.35,0.9,CLOTH,{k=(i%2==0) and 0 or 1}) end; ribbon(S(27,23),S(25,27),S(24-c.w*0.6,30),S(23-c.w,34),1.2,1.4,0.3,CLOTH,{k=1}) end) end,
  weapon=function(h,a,c) local p = c.p; if p.ground then return brush(function() bar({30,58.6},{58,58.4},0.6,0.9,0.5,WOOD) end) end; local bw = bow(p.fh, p.ba or 0, 14.5, p.pull); if p.arrow then arrow(bw, p.nh, p.fh) end; return bw end,
  head=function(E) local p, R = E.p, E.R
    E.sidehair(STUB,4,1); E.B(-0.4,-13.4,9.2,9.2,STUB,1); E.face(DSKN); E.ear(DSKN)
    for i=0,6 do local x = -4+i*1.9; R({x,-2.6-abs(i-3)*0.5},{x+0.2,-1.6},{x+0.3,-1},{x+0.6,0.2-abs(i-3)*0.4},0.7,0.7,0.1,STUB,{k=i%2}) end; E.mouth(DSKN)
    E.crown(STUB,{back=8,bang={{-6,-7.4,1.4},{-3.6,-11.2,1.2},{-0.4,-12.2,1.2},{3,-12.6,1.1},{6.2,-12,1.1},{8.8,-8.4,1.3}}})
    R({-8.8,-14.4},{-3,-17},{4,-17},{9,-15},0.8,1,0.8,HIDE,{k=0}); R({-8.8,-13.4},{-3,-16},{4,-16},{9,-14},0.3,0.4,0.3,HIDE,{k=3})
    E.after = function(im, px) if XF then return end; for x=-6,8 do px(x,-11.6-x*0.22,hex("#1A1214")) end; for y=0,3 do for x=0,3 do if not((x==0 or x==3) and y==3) then px(-3.4+x,-10+y,hex(y==0 and "#3A2A28" or "#1E1618")) end end end end
    return facing("calm",p), TN("#2E2220","#B0A070","#54482C") end})

---------------------------------------------------------------- 도적 회계: 장부 · 안경 · 돈주머니
MOVES.bandit_accountant = {kind="slash", fx="pale", thick=1.6, base={nh={37,34},fh={43,38},sa=60,b=0.8}}
person("bandit_accountant", {dim={tw=1.04,aw=0.94}, legs={pants=PANT,boot=LEATH,cuff=GREY}, arm={up=BROWN,low=IVOR,hand=PSKN}, neck=PSKN, gx=40,
  cape=function(c) return cape2(c,BROWN,50,{amp=1,n=4}) end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,49,2.4,4,1.2,BROWN); torso2(c,BROWN); mass({S(29,22),S(36.6,22),S(37,30),S(36,38.6),S(32.8,40.4),S(29,38.6),S(28.6,30)}, MUST)
    for i=0,3 do local q = S(33.2,26+i*3); dot(q[1],q[2],0.45,GOLD,-1) end; fold(S(30.6,24),S(31,30),S(30.4,37),MUST,0.4); ribbon(S(29.6,31),S(31,33.4),S(33.6,33.6),S(35.6,31.4),0.22,0.26,0.22,GOLD,{clip=true}); fold(S(28.4,22),S(28,30),S(28,38),BROWN,0.5)
    for _, z in ipairs{{38.4,42,2.8},{24.4,43,2.4}} do local q = T(z[1],z[2]); ball(q[1],q[2],z[3],z[3]*1.08,LEATH,0); bar({q[1]-1.6,q[2]-2.4},{q[1]+1.6,q[2]-2.4},0.5,0.6,0.5,GOLD) end end,
  collar=function(c) local S = c.S; return brush(function() for i=-1,1,2 do ribbon(S(32.6,22),S(32.6+i*2,21.6),S(32.8+i*3,23),S(32.6+i*2.4,25),0.7,1.2,0.5,IVOR,{k=i>0 and 1 or 0}) end; ribbon(S(32.6,22),S(32.4,24),S(33,26),S(32.4,28),1,1.2,0.6,IVOR) end) end,
  weapon=function(h,a,c) return brush(function() local function V(t,d) return polar(polar(h,a,t),a-90,d) end
    shape({V(-1.6,-3.6),V(8.6,-3.6),V(8.6,3.6),V(-1.6,3.6)}, HIDE[2]); shape({V(-1.2,2.4),V(8.2,2.4),V(8.2,3.4),V(-1.2,3.4)}, IVOR[1]); bar(V(-1.4,2.9),V(8.4,2.9),0.2,0.2,0.2,IVOR,{k=2}); bar(V(-1.6,-3.2),V(8.6,-3.2),0.4,0.4,0.4,HIDE,{k=-1})
    bar(V(1,-3.6),V(1,2.2),0.35,0.35,0.35,GOLD); bar(V(6.2,-3.6),V(6.2,2.2),0.35,0.35,0.35,GOLD); local q = V(3.6,-0.4); ball(q[1],q[2],1.2,1.2,GOLD) end) end,
  head=function(E) local p, R = E.p, E.R; E.sidehair(GRYH,3,-3); E.bald(PSKN); E.face(PSKN); E.ear(PSKN); for i=0,3 do E.LK({-5.6,-13+i},{-8.6,-13+i*1.6},{-9.4,-9+i},{-8+i,-4.6+i*0.6},1.2,GRYH,{k=i%2}) end
    R({3,-4.2},{1.6,-4.6},{0.2,-4},{-1,-2.6},0.6,0.7,0.15,GRYH); R({3.4,-4.2},{4.8,-4.6},{6,-4},{7.2,-2.8},0.6,0.7,0.15,GRYH)
    E.after = function(im, px) if XF then return end; local g = hex("#E0BC60"); for _, o in ipairs{-3.8,3.8} do for i=0,4 do px(o+i,-10.6,g); px(o+i,-6.4,g) end; for j=0,3 do px(o-0.6,-10+j,g); px(o+4.6,-10+j,g) end end; px(1.6,-9.4,g); px(2.6,-9.4,g); px(-3,-9.6,hex("#FFFFFF")) end
    return facing("fear",p), TN("#8A8078","#6A5A48","#3E342C",{q="#B08468",s="#A07458"}) end})

---------------------------------------------------------------- 화약 도적: 고글 · 화약통 · 불붙인 폭탄
function bomb(q, ph, s) s = s or 1; ball(q[1],q[2],2.9*s,2.8*s,DARK,1); ribbon({q[1]-1.4*s,q[2]-1.6*s},{q[1]-0.8*s,q[2]-2.1*s},{q[1],q[2]-2.2*s},{q[1]+0.6*s,q[2]-2*s},0.35,0.5,0.2,GREY,{k=-1}); bar({q[1]+1*s,q[2]-2.4*s},{q[1]+2.2*s,q[2]-4.4*s},0.8,0.7,0.35,RAGC); flame2({q[1]+2.4*s,q[2]-4.6*s},ph,0.42) end
MOVES.powder_bandit = {kind="throw", base={nh={40,38}}, missile=function(n) return fx(function() local x = 58+n*8; bomb({x,23+(n-1.4)^2},n*1.3); for i=1,5 do dot(x-i*2.4,24+i*0.5+(n%2)*0.6,0.55-i*0.08,GREY,i%2) end end) end}
person("powder_bandit", {dim={tw=1.06}, legs={pants=PANT,boot=HIDE,cuff=HIDE}, arm={up=RAGC,low=HIDE,hand=GLOVE},
  back=function(c) local S = c.S; return brush(function() local a, d = S(19.6,19),S(22.4,37); ribbon(a,mid(a,d,0.33),mid(a,d,0.67),d,3.9,5.6,3.9,WOOD)
    for i,t in ipairs{0.1,0.36,0.64,0.9} do local q = mid(a,d,t); local z = (i==1 or i==4) and 4.2 or 4.9; bar({q[1]-z,q[2]+0.7},{q[1]+z,q[2]-0.7},0.6,0.65,0.6,IRNR,{k=1}) end; ribbon({a[1]-1,a[2]-0.4},{a[1]-2.4,a[2]-3},{a[1]-0.6,a[2]-5},{a[1]-2.4,a[2]-7.4},0.4,0.4,0.3,RAGC) end) end,
  coat=function(c) local S = c.S; skirt(c,49,2.2,5,1.6,HIDE,{k=1}); torso2(c,RAGC); panel(c,28.6,36.8,26,51,HIDE,{n=3,amp=1}); strap(S(26.6,23.6),S(29,27),LEATH); strap(S(37.4,23),S(36.4,27),LEATH); bar(S(25.4,25.6),S(37.8,35.6),1.1,1.1,1.1,LEATH,{clip=true}); belt(S(26,37.6),S(38,37.4),LEATH,1) end,
  after=function(im,c) local S = c.S; if XF then return end; for i=0,4 do stamp(im,S(26.6+i*2.5,26.4+i*2.05),{"Mc","cc","cd"},{M=COPR[1],c=COPR[2],d=COPR[4]}) end; stamp(im,S(31,36.4),BUCK,BKR); for i=0,14 do local q = tp(c.T(28+hash(i,1)*9,40+hash(i,2)*9)); pset(im,q[1],q[2],HIDE[4]) end end,
  weapon=function(h,a,c) local p = c.p; if p.thrown or p.ground then return nothing() end; return brush(function() bomb(polar(h,p.na or 70,2.6),c.ph) end) end,
  head=function(E) local p, R = E.p, E.R; E.sidehair(STUB,4,1); E.B(-0.2,-13.6,9.2,9.2,STUB,1); E.face(DSKN); E.ear(DSKN); E.beard(STUB,3.4,9); E.mouth(DSKN)
    E.S({{-9,-10},{-9.6,-15.6},{-7,-21.4},{-2,-23.8},{4,-23},{8,-19.4},{9,-14.4},{8.4,-13},{2,-14.2},{-4,-13.6},{-6.4,-9.4}}, HIDE[2]); E.S({{-8.4,-14},{-7,-19.4},{-3.4,-22.4},{0.4,-22.8},{-2.6,-19},{-4.4,-14}}, HIDE[1]); E.S({{4,-22.6},{8,-19.2},{9,-14.4},{8.4,-13.2},{5.2,-13.8},{5.6,-18}}, HIDE[3])
    R({-0.6,-23.4},{1.4,-21},{1.8,-18},{1.6,-14.6},0.3,0.45,0.3,HIDE,{k=2}); R({-8.8,-11},{-9.4,-8},{-7.6,-5},{-6,-3.4},1.6,1.8,0.7,HIDE,{k=1}); R({-9.2,-15.4},{-3,-16.8},{4,-17},{9.2,-15.6},0.8,0.9,0.8,LEATH,{k=2})
    for _, z in ipairs{{-1.8,-16.6},{5.4,-16.8}} do E.B(z[1],z[2],3.2,2.9,COPR,0); E.B(z[1]+0.1,z[2]+0.1,2.1,1.9,ramp("#CFE8E0","#6E9A98","#3E5E62","#263C42","#1A262C"),0) end
    E.after = function(im, px) if XF then return end; for i=0,16 do if i%2==0 then px(-3+hash(i,4)*10,-8+hash(i,7)*4.4,hex("#5A3E34")) end end end
    return facing("angry",p), TN("#2E2220","#B09060","#5A4024") end})

---------------------------------------------------------------- 도적단 돌격대: 맨몸 거구 · 큰 도끼
MOVES.bandit_raider = {kind="chop", fx="rust", thick=4.6, reach=1, lie={y=-3}}
person("bandit_raider", {dim={tw=1.3,hw=1.08,lw=1.25,aw=1.42,al=8.4,hs=0.98,hx=0.6,hdy=-0.4}, legs={pants=PANT,boot=HIDE,cuff=FUR,knee=IRNR}, arm={up=DSKN,low=HIDE,hand=DSKN},
  coat=function(c) local S = c.S; skirt(c,48,2,5,2.2,HIDE); torso2(c,DSKN)
    ribbon(S(28,25),S(30,28.6),S(31.6,28.8),S(32.8,27.8),0.3,0.6,0.2,DSKN,{k=2,clip=true}); ribbon(S(33.4,27.8),S(35,28.8),S(36.6,28.2),S(38,25.6),0.3,0.5,0.2,DSKN,{k=2,clip=true}); bar(S(33,24),S(32.8,35),0.22,0.4,0.2,DSKN,{k=2,clip=true})
    for i=0,1 do ribbon(S(29.6,31+i*2.4),S(31,31.8+i*2.4),S(34.6,31.8+i*2.4),S(36.4,31+i*2.4),0.2,0.34,0.2,DSKN,{k=1,clip=true}) end; ribbon(S(29,30),S(31,31),S(33.6,33),S(35,35.6),0.3,0.45,0.2,PSKN,{k=-1,clip=true})
    strap(S(26,23.6),S(37.6,34),LEATH); strap(S(38.6,23.6),S(27,34),LEATH); belt(S(26,37),S(38,37),LEATH,1.5); belt(S(25.8,39.8),S(38.2,39.6),FUR,0.7) end,
  after=function(im,c) badge(im,c.S(31.2,27.6),{".MMM.","MmmmM","Mm.mM","MmmmM",".MMM."},BKR); badge(im,c.S(31,35.8),{"MMMMm","M...m","M...m","mmmmm"},BKR); stain(im,c.S(29,33),2,3); stain(im,c.T(28,45),2,6) end,
  collar=function(c) return furcollar(c,FUR,1,1.3) end,
  weapon=function(h,a) return axe2(h,a,9,17,1.12,IRNR,WOOD) end, pauld=function(c) return pauldron2(c,false,IRNR,2,4.4) end,
  head=function(E) local p, R = E.p, E.R; E.bald(DSKN); E.face(DSKN); E.ear(DSKN); E.beard(GING,6.4,9,{taper=0.62}); E.mouth(DSKN); R({2,1.6},{2,2.6},{2.4,3.4},{2.2,4.4},1.2,1.3,1,GOLD)
    for i=0,5 do E.LK({-1.6+i*0.6,-21.6+i*0.3},{-4-i*0.6,-25+i*0.8},{-8-i*0.7,-23+i*2},{-10.6+i*0.3-E.fl*4,-17+i*2.4},1.3,GING,{k=i%2}) end
    E.after = function(im, px) if XF then return end; local d = hex("#4A3A44"); for i=0,8 do px(-4+i*1.4,-7-(i%2)*0.2,d); if i>4 then px(-4+i*1.4,-6,d) end end; for i=0,6 do px(3.6+i*0.5,-15.6+i*1.1,hex("#E0B090")) end end
    return facing("angry",p), TN("#7A4428","#C0B070","#54482C") end})

---------------------------------------------------------------- 금니 바르그 (강한 몹): 털외투 · 금목걸이 · 큰 고기칼
local function cleaver(h, a, len) return brush(function() local function V(t,d) return polar(polar(h,a,t),a-90,d) end
  bar(V(-4.4,0),V(1.8,0),0.9,0.95,0.9,LEATH); local e = V(-5.2,0); ball(e[1],e[2],1.3,1.3,GOLD); bar(V(2.2,-2.8),V(2.2,3),0.6,0.8,0.6,GOLD)
  shape({V(2.6,-1.4),V(len*0.9,-2),V(len,-0.6),V(len+1.6,3.4),V(len*0.92,5.2),V(len*0.6,4.2),V(len*0.56,3.2),V(len*0.5,3.8),V(len*0.25,2.4),V(2.6,1.5)}, IRON[2]); shape({V(2.6,-1.4),V(len*0.9,-2),V(len,-0.6),V(len*0.96,1),V(len*0.5,0.4),V(2.6,0)}, IRON[3])
  bar(V(3,-1.2),V(len*0.9,-1.8),0.25,0.32,0.25,IRON,{k=-1,clip=true}); ribbon(V(3,1.2),V(len*0.4,2.8),V(len*0.7,4.6),V(len+1,4),0.3,0.5,0.3,IRON,{k=-2,clip=true}); for i=0,2 do local q = V(len*0.3+i*4.6,-0.8); ball(q[1],q[2],0.7,0.7,IRON,3) end
  for i=0,3 do local x = len*(0.58+i*0.11); ribbon(V(x,3.9),V(x,3.9),V(x,2.4),V(x-0.3,0.8),1,0.7,0.15,BLOOD,{clip=true,k=1+i%2}) end end) end
MOVES.gold_tooth_varg = {kind="slash", fx="gold", boss=true, thick=5, reach=2, mote={"#FFE28A","#B07A30"}, tipat=20}
person("gold_tooth_varg", {dim={tw=1.34,hw=1.08,lw=1.2,aw=1.3,al=8.4,hs=1,hx=0.6}, legs={pants=DARK,boot=LEATH,cuff=GOLD}, arm={up=BROWN,low=FUR,hand=DSKN},
  cape=function(c) return cape2(c,BROWN,54,{n=6,amp=2}) end,
  coat=function(c) local S, T = c.S, c.T; skirt(c,54,3.6,6,1.8,BROWN); panel(c,29.4,36.4,24,46,CLOTH,{amp=1}); torso2(c,BROWN); mass({S(29,21),S(37.4,21),S(37,30),S(36.4,38),S(29.4,38),S(28.6,30)}, CLOTH); fold(S(31,25),S(31.6,31),S(31,36),CLOTH,0.4); mass({S(30.4,20.6),S(36,20.6),S(33.4,27)}, DSKN); belt(S(25.6,37),S(38.4,37),LEATH,1.8)
    for i=-1,1,2 do ribbon(S(32.6+i*4,22),S(32.6+i*4.6,28),S(32.6+i*4.2,34),T(32.6+i*5,52),1.2,1.7,1.5,FUR,{k=i>0 and 1 or 0}); for j=0,9 do local y = 23+j*2.9; local q = y<38 and S(32.6+i*4.3,y) or T(32.6+i*(4.3+(y-38)*0.05),y); ribbon(q,{q[1]-0.6,q[2]+0.8},{q[1]-1.2*i,q[2]+1.4},{q[1]-1.8*i,q[2]+2.6},0.9,0.8,0.1,FUR,{k=j%2+(i>0 and 1 or 0)}) end end
    ribbon(S(29.4,22),S(30,28),S(35.6,28.6),S(36.8,22),0.6,0.75,0.6,GOLD,{clip=true}); local q = S(33,28); ball(q[1],q[2],1.8,1.8,GOLD) end,
  after=function(im,c) badge(im,c.S(30.6,35.4),{"MMMMMm","M....m","M.gg.m","M....m","mmmmmm"},GBK); stain(im,c.T(38,48),2.2,3) end,
  collar=function(c) return furcollar(c,FUR,2,1.5) end, weapon=function(h,a) return cleaver(h,a,25) end,
  head=function(E) local p, R, LK = E.p, E.R, E.LK; for i=0,3 do LK({-6,-16+i},{-11-E.fl*2,-14+i*1.4},{-12-E.fl*4,-7+i},{-13+i*1.4-E.fl*6+E.sw,1+i},1.6,BLKH,{k=i%2}) end
    E.B(-0.2,-13.8,9.2,9,BLKH,1); E.face(DSKN); E.ear(DSKN); R({-7.4,-5.6},{-8.4,-4.6},{-7.6,-3.4},{-6.8,-4.4},0.35,0.4,0.35,GOLD); E.beard(BLKH,4.2,9,{taper=0.7,nomus=true}); R({2.8,-4.4},{0.6,-5.6},{-1.6,-4.4},{-3.4,-1.8},0.7,1.1,0.15,BLKH,{k=-1}); R({3.4,-4.4},{5.4,-5.6},{7.4,-4.4},{9,-2.2},0.7,1,0.15,BLKH)
    E.crown(BLKH,{back=3,bang={{-6,-13,1.2},{8.6,-13.4,1.1}}}); R({-7,-16},{-6,-17.4},{-5,-18},{-4.4,-19},0.6,0.8,0.6,GOLD)
    E.after = function(im, px) if XF then return end
      if p.atk then E.p = p; for x=1,5 do px(x,-2.6,hex("#E8DCC0")); px(x,-1.6,hex("#3A1218")) end; px(2,-2.6,hex("#FFD75A")); px(3,-2.6,hex("#FFE07A"))
      else for x=0,5 do px(x,-2.2,hex("#3A1218")) end; px(4,-2.2,hex("#E8DCC0")); px(3,-2.2,hex("#FFE07A")); px(2,-2.2,hex("#FFD75A")) end; for i=0,6 do px(-4+i*0.3,-14+i*1.2,hex("#E8BC9C")) end end
    return facing("angry",p), TN("#241A1E","#D0A850","#5A4024") end})

---------------------------------------------------------------- 순찰병: 겨자색 서코트 · 쇠모자 · 창 · 허리 등불
function mailskirt(im, c, y0, y1, rp) if XF then return end; local A, B = tp(c.T(21,y0)), tp(c.T(44,y1)); for y=floor(A[2]),floor(B[2]) do for x=max(0,floor(A[1])),min(W-1,floor(B[1])) do if y<H and pc.rgbaA(im:getPixel(x,y))>0 then im:drawPixel(x,y,((x+y)%2==0) and rp[x>(A[1]+B[1])/2 and 4 or 3] or rp[5]) end end end end
function coif(E, rp) E.B(-0.6,-10.6,8.8,10.4,rp,2) end
function coif2(E, rp) E.R({-6,-14},{-7.4,-8},{-5,-2},{1.6,1.6},1.7,1.9,1.4,rp,{k=1}); E.R({8.4,-13},{9.4,-8},{7.4,-2},{2,1.8},0.9,1,1.2,rp,{k=2}) end
MOVES.road_patrol = {kind="thrust", fx="ice", reach=6}
person("road_patrol", {dim={}, legs={pants=PANT,boot=LEATH,cuff=IRON,knee=IRON}, arm={up=GREY,low=LEATH,hand=GLOVE}, gx=38,
  coat=function(c) skirt(c,48,2,4,1,GREY,{k=1}); torso2(c,GREY) end,
  after=function(im,c) local S, T = c.S, c.T; chainmail(im,c,25,21,39.4,25,IRON); mailskirt(im,c,43,49.4,IRON)
    im:drawImage(brush(function() panel(c,27.4,37.4,23,50,MUST,{amp=0.8,n=2}); for _, x in ipairs{28,37} do ribbon(S(x,23),S(x-0.3,29),S(x,35),T(x*1.36-11.7,48),0.4,0.45,0.4,DARK,{k=1,clip=true}) end; belt(S(26.4,37),S(37.8,37),LEATH,1) end))
    badge(im,S(30.6,27),TOWER,{x=DARK[4]}); badge(im,S(31,36),BUCK,BKR); stain(im,T(35,45),1.5,2) end,
  weapon=function(h,a) return spear2(h,a,13,25,IRON,WOOD,{tassel=MUST}) end, pauld=function(c) return pauldron2(c,false,IRON,2,3.4) end,
  top=function(c) if XF then return end; local q = c.T(23.4,42.6); return lantern2({q[1]-c.w*0.4,q[2]},c.ph) end,
  head=function(E) local p, R = E.p, E.R; coif(E,IRON); E.face(DSKN); coif2(E,IRON); E.mouth(DSKN); E.shade(DSKN[3],-12); E.kettle(IRON); return facing("calm",p), TN("#4A3428","#9AA6A0","#4C5654") end})

---------------------------------------------------------------- 검문소 대장 (강한 몹): 깃 달린 투구 · 미늘창
MOVES.checkpoint_captain = {kind="chop", fx="ice", boss=true, reach=6, thick=4.6, mote={"#FFE9A8","#B08A40"}, tipat=22, base={nh={27,41},sa=38,two=10}}
person("checkpoint_captain", {dim={tw=1.16,lw=1.1,aw=1.15}, legs={pants=IRON,boot=IRON,cuff=GOLD,knee=IRON,style="plate"}, arm={up=IRON,low=LEATH,hand=GLOVE,style="plate"}, neck=IRON, gx=36,
  cape=function(c) return cape2(c,MUST,55,{n=5,amp=1.6}) end,
  coat=function(c) local S = c.S; skirt(c,49,2.4,4,1.2,MUST,{k=1}); torso2(c,IRON); cuirass(c,IRON,GOLD); tassets(c,IRON); bar(S(26,23.4),S(38,36),1.5,1.7,1.5,MUST,{clip=true}); bar(S(26,24.8),S(37.2,36.6),0.3,0.3,0.3,MUST,{clip=true,k=2}); belt(S(26,37),S(38,37),LEATH,1.1) end,
  after=function(im,c) badge(im,c.S(31,36),BUCK,GBK); badge(im,c.S(29,30.4),TOWER,{x=GOLD[2]}); stain(im,c.S(35,33),1.6,2) end,
  weapon=function(h,a) return spear2(h,a,12,26,IRON,WOOD,{halberd=1.35,tip=8,tassel=MUST}) end,
  pauld=function(c) local a = pauldron2(c,true,IRON,3,4,GOLD); a:drawImage(pauldron2(c,false,IRON,3,4.4,GOLD)); return a end,
  head=function(E) local p, R = E.p, E.R
    for i=0,6 do local t = i/6; R({1-t*2,-23.6},{-3-t*3,-29+t*2},{-10-t*3-E.fl*3,-28+t*5},{-14+t*3-E.fl*6+E.sw,-20+t*7},1.4,2,0.2,MUST,{k=i%3==1 and -1 or i%2}) end
    coif(E,IRON); E.face(DSKN); coif2(E,IRON); E.mouth(DSKN); R({3,-4.2},{0.8,-5.4},{-1.6,-4},{-3.6,-3.2},0.8,1.2,0.15,GRYH,{k=0}); R({3.4,-4.2},{5.4,-5.2},{7.2,-4},{8.8,-3.2},0.8,1.1,0.15,GRYH,{k=1}); E.shade(DSKN[3],-12); E.kettle(IRON,GOLD); R({1.6,-24.4},{3,-22},{3.6,-19},{3.4,-15.6},0.7,0.8,0.6,GOLD)
    return facing("angry",p), TN("#8A847E","#9AB0B8","#4C5A64") end})

---------------------------------------------------------------- 베르톨트 케일 (강한 몹): 검은 귀족 갑옷 · 장검
MOVES.baron = {kind="slash", fx="silver", boss=true, reach=5, thick=4, mote={"#FFE9A8","#C09040"}, tipat=22, base={sa=26}}
person("baron", {dim={tw=1.1,lw=1.04,aw=1.08}, legs={pants=NOIR,boot=NOIR,cuff=GOLD,knee=NOIR,style="plate",metal=NOIR}, arm={up=NOIR,low=NOIR,hand=NOIR,style="plate"}, neck=PSKN, gx=40,
  cape=function(c) return cape2(c,MUST,57,{n=4,amp=1.2,x=1.6}) end,
  coat=function(c) local S = c.S; skirt(c,50,2.6,4,1,MUST,{k=1}); torso2(c,NOIR); cuirass(c,NOIR,GOLD); tassets(c,NOIR); for i=0,2 do ribbon(S(29.4,26+i*3),S(31.4,24.8+i*3),S(34,27.2+i*3),S(36.6,25.6+i*3),0.24,0.4,0.24,GOLD,{clip=true}) end; local q = S(33.6,25); ball(q[1],q[2],1.5,1.6,GOLD); ball(q[1],q[2],0.8,0.9,TEAL,-1); belt(S(26,37),S(38,37),LEATH,1) end,
  after=function(im,c) badge(im,c.S(31,36),BUCK,GBK) end,
  collar=function(c) return furcollar(c,IVOR,1,1.2) end, weapon=function(h,a) return blade2(h,a,31,1.7,SILV,LEATH,GOLD,{g=1.25,gem=TEAL}) end,
  pauld=function(c) return pauldron2(c,false,NOIR,3,4,GOLD) end,
  head=function(E) local p, R = E.p, E.R; E.sidehair(GRYH,4,1.6); E.B(-0.2,-13.6,9,9,GRYH,1); E.face(PSKN); E.ear(PSKN); R({3,-4.2},{1.2,-4.8},{0,-3.8},{-0.8,-2.4},0.6,0.8,0.1,GRYH); R({3.4,-4.2},{5,-4.8},{6.2,-3.8},{7,-2.6},0.6,0.7,0.1,GRYH); for i=0,3 do R({1.4+i*0.8,-1},{1.6+i*0.7,0.4},{1.8+i*0.4,2},{2.2+i*0.1,4.2-abs(i-1.5)},0.8,0.9,0.1,GRYH,{k=i%2}) end; E.mouth(PSKN)
    E.crown(GRYH,{back=7,x=4.6,bang={{-5.6,-12.4,1.4},{-3,-14.6,1.1},{8.8,-12.4,1.2}}}); R({-8.6,-14.8},{-3,-17.4},{4,-17.4},{9,-15.4},0.7,0.85,0.7,GOLD); E.B(4,-17,1.3,1.3,GOLD,-1); E.B(4,-17,0.7,0.7,TEAL,-1)
    return facing("old",p), TN("#7E7872","#C8D4D8","#6A7C86",{q="#A07862",s="#92684E"}) end})

---------------------------------------------------------------- 남작의 끄나풀: 납작모자 · 감춘 편지
MOVES.baron_spy = {kind="stab", fx="pale", base={nh={34,40},fh={42,34},sa=20,b=2.2,u=2}, reach=-8}
person("baron_spy", {dim={tw=0.95,aw=0.95}, legs={pants=PANT,boot=LEATH}, arm={up=GREY,hand=PSKN}, neck=PSKN,
  cape=function(c) return cape2(c,GREY,51,{n=5,amp=1.4}) end,
  coat=function(c) local S = c.S; skirt(c,49,2,4,1.2,GREY,{k=1}); torso2(c,GREY); vest(c,BROWN,1); fold(S(33,23),S(33.2,30),S(33,37),RAGC,0.4); belt(S(26.4,37),S(37.6,37),LEATH,0.9); mass({S(24.6,24),S(27,21),S(31,20.4),S(29.4,26),S(26.8,33),S(24.8,37),S(23.6,31)}, GREY)
    shape({S(33.4,28.4),S(37,27.4),S(37.8,31.4),S(34.2,32.4)}, IVOR[1]); bar(S(34,30),S(37,29.2),0.2,0.2,0.2,IVOR,{k=2}); local q = S(35.8,30.8); ball(q[1],q[2],0.75,0.75,MUST) end,
  collar=function(c) local S = c.S; return brush(function() for i=0,1 do ribbon(S(26,20.4+i*1.8),S(29,24+i*1.6),S(35,24+i*1.4),S(39,20.6+i*1.7),1.3,1.5,1,MUST,{k=1+i}) end end) end,
  weapon=function(h,a) return dagger(h,a,0.8) end,
  head=function(E) local p, R = E.p, E.R; E.sidehair(STUB,3,-1); E.B(-0.2,-13.4,8.8,9,STUB,1); E.face(PSKN); E.ear(PSKN); E.mouth(PSKN); R({3,-4},{1.8,-4.4},{0.8,-4},{0,-3.2},0.4,0.5,0.1,STUB); R({3.4,-4},{4.6,-4.4},{5.4,-4},{6.2,-3.2},0.4,0.5,0.1,STUB)
    E.S({{-10,-13.6},{-12.4,-17},{-9,-21.4},{0,-22.6},{7,-20.8},{9.6,-17},{9.4,-14.8},{4,-15.4},{-4,-14.6}}, BROWN[2]); E.S({{-9.4,-15},{-9,-18.6},{-5,-21.8},{0,-22.8},{-3,-18}}, BROWN[1]); E.S({{5,-22},{8,-20},{10,-16.6},{10,-14.4},{5.6,-15.2}}, BROWN[3])
    R({-7,-19},{-11,-22},{-13-E.fl*3,-26},{-17-E.fl*5,-27+E.sw},0.4,1.5,0.2,RAGC); R({-9.8,-14},{-3,-15},{4,-15.6},{10,-14.6},0.5,0.6,0.5,BROWN,{k=3}); R({0,-23.6},{0.4,-21},{0.6,-18},{0.4,-15.6},0.3,0.4,0.3,BROWN,{k=2})
    return facing("fear",p), TN("#3A2A24","#8A9A70","#46502E",{q="#A07862",s="#92684E"}) end})
