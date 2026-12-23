-- 사람도 늑대도 아닌 적: 거미 · 박쥐 떼 · 망령 · 포탑 · 석상 · 광산 골렘 · 광물 짐승
STONE = ramp("#B4B0A4","#827F78","#575551","#393839","#242428")
SLATE = ramp("#A2A4AC","#70737E","#4A4D58","#30323C","#1F2028")
ORE   = ramp("#E0FFFA","#7CCAD0","#42808E","#285260","#183440")
AMBER = ramp("#FFF4C0","#FFC858","#D0832C","#7C4820","#3E2618")
RUNE  = ramp("#F0FFF4","#9AE8C8","#4CA088","#2C5E56","#1C3A3A")
SHRD  = ramp("#BCDCDC","#73999E","#466670","#2C434E","#1B2A34")
CHIT  = ramp("#A08C90","#6A5A62","#3C333E","#28222C","#19161D")
BATC  = ramp("#A48C98","#6E5A68","#493C48","#30282F","#1E191F")
CR = {}
-- D: base 기본 자세, idle(p,s,ph), key 여섯 자세, step(p,t) 걷기, hurt, down 네 자세, fx(n), ranged, cast, extra
function creature_sequence(name)
  local D = CR[name]; local base, fr = P(D.base), {}
  local function add(p, t, f) fr[#fr+1] = {p, t, f} end
  for i=0,7 do local ph = i/8*2*pi; add(P(P(base,{ph=ph,w=sin(ph)*0.4}), D.idle(base,(1-cos(ph))*0.5,ph,i)),.14,D.aura and D.aura(i/8)) end
  local k = {}; for i=1,6 do k[i] = P(base, D.key[i]) end
  if D.ranged then local T = TIMEB
    add(lerp(base,k[1],0.55),T[1]); add(k[1],T[2]); add(lerp(k[1],k[2],0.6),T[3]); add(k[2],T[4]); add(k[3],T[5]); add(P(k[3],{shake=0.4}),T[6]); add(k[4],T[7],D.fx(1)); add(P(k[4],{shake=-0.3}),T[8],D.fx(2)); add(k[5],T[9],D.fx(3)); add(lerp(k[5],k[6],0.5),T[10]); add(k[6],T[11]); add(lerp(k[6],base,0.6),T[12])
  else local T = TIME.attack
    add(lerp(base,k[1],0.6),T[1]); add(k[1],T[2]); add(lerp(k[1],k[2],0.7),T[3]); add(k[2],T[4]); add(k[3],T[5],D.fx(1)); add(k[4],T[6],D.fx(2)); add(P(k[4],{shake=0.3}),T[7],D.fx(3)); add(lerp(k[4],k[5],0.6),T[8],D.fx(4)); add(k[5],T[9]); add(lerp(k[5],k[6],0.6),T[10]); add(k[6],T[11]); add(lerp(k[6],base,0.6),T[12]) end
  for i=9,20 do fr[i][1].ph = i*0.8 end
  for i=0,7 do local t = i/8*2*pi; add(P(P(base,{ph=t,w=1.2}), D.step(base,t,i)),.1,D.aura and D.aura(i/8)) end
  local h = P(base, D.hurt); h.blink = true
  local function chip(n) return fx(function() if D.chip then for i=1,9 do local a = i*2.4; ball(D.at[1]+cos(a)*(3+n*2.4),D.at[2]+sin(a)*(2+n)+n*n*0.6,1.2/n^0.5,1/n^0.5,D.chip,i%3) end else drops(D.at[1],D.at[2],8,n,D.goo or GOUT,5) end end) end
  add(h,.06,chip(1)); add(P(h,{shake=1}),.12,chip(2)); local z = lerp(h,base,0.6); z.blink = nil; add(z,.1,chip(3))
  for i=1,4 do add(P(base,D.down[i]),TIME.down[i],D.downfx and D.downfx(i)) end
  local tags = {}; for i, t in ipairs(BASE_TAGS) do tags[i] = t end; local function tag(n, c) tags[#tags+1] = {n,#fr-c+1,#fr} end
  if D.boss then for i=0,3 do add(P(k[2],{shake=(i%2==0) and 0.5 or -0.5,glow=1+i%2,ph=i*1.6}),.12,gather(i,D.gatherat,hex(D.mote[1]),hex(D.mote[2]),28)) end; tag("cast",4)
    add(k[3],.06,D.fx(1,true)); add(k[4],.08,D.fx(2,true)); add(P(k[4],{shake=0.4}),.16,D.fx(3,true)); add(k[5],.1); add(k[6],.1); add(lerp(k[6],base,0.6),.1); tag("strike",6) end
  if D.extra then D.extra(add,tag,base,k) end
  output(name, fr, tags, D.ranged and 15 or 13)
end
local function L4(...) return {...} end

-------------------------------- 돌덩이: 각진 면 셋 + 금
function rock(cx, cy, rx, ry, seed, rp, o) o = o or {}; local n, pts = o.n or 9, {}
  for i=0,n-1 do local a = i/n*360+(hash(seed,i)-0.5)*22+(o.rot or 0); local r = 0.86+hash(i,seed)*0.22; pts[i+1] = {cx+cos(rad(a))*rx*r, cy-sin(rad(a))*ry*r} end
  local k = o.k or 0; local function R(i) return rp[max(1,min(5,i+k))] end
  shape(pts, R(2)); local c = {cx-rx*0.12,cy-ry*0.16}
  for i=1,n do local a, b = pts[i], pts[i%n+1]; local mx, my = (a[1]+b[1])/2-cx, (a[2]+b[2])/2-cy; local l = (-0.6*mx/rx-0.8*my/ry); shape({mid(c,a,0.45),a,b,mid(c,b,0.45)}, R(l>0.5 and 1 or l>-0.15 and 2 or l>-0.6 and 3 or 4)) end
  if not o.plain then local q = {cx+(hash(seed,20)-0.5)*rx,cy-ry*0.5}; ribbon(q,{q[1]+rx*0.2,q[2]+ry*0.3},{q[1]-rx*0.1,q[2]+ry*0.6},{q[1]+rx*0.24,q[2]+ry},0.22,0.42,0.12,rp,{k=2+k,clip=true}) end end
function block(a, b, w0, w1, rp, k) local d = dir(a,b); local p1, p2, p3, p4 = polar(a,d+90,w0), polar(b,d+90,w1), polar(b,d-90,w1), polar(a,d-90,w0); shape({p1,p2,p3,p4}, rp[min(5,2+k)]); shape({mid(p1,p4,0.62),mid(p2,p3,0.62),p3,p4}, rp[min(5,3+k)]); local left = p1[1]<p4[1]; if left then shape({p1,p2,mid(p2,p3,0.2),mid(p1,p4,0.2)}, rp[1+k]) end; bar(p1,p4,0.3,0.35,0.3,rp,{k=2+k}); bar(p2,p3,0.3,0.35,0.3,rp,{k=2+k}) end
function crystal(q, a, len, w, rp, k) k = k or 0; local t, l, r = polar(q,a,len), polar(q,a+90,w), polar(q,a-90,w); local tl, tr = polar(polar(q,a,len*0.72),a+90,w*0.8), polar(polar(q,a,len*0.72),a-90,w*0.8); shape({l,tl,t,tr,r}, rp[2+k]); shape({q,polar(q,a,len*0.74),t,tr,r}, rp[3+k]); shape({l,tl,t,polar(q,a+20,len*0.6)}, rp[1+k]) end
function mossy(q, r, seed) for i=0,5 do local a, b = hash(seed,i)-0.5, hash(i,seed+3); ribbon({q[1]+a*r*2-1,q[2]},{q[1]+a*r*2,q[2]-0.6},{q[1]+a*r*2+0.8,q[2]+b},{q[1]+a*r*2+0.4,q[2]+1+b*2.4},0.8,0.9,0.15,MOSS,{k=i%2,clip=true}) end end

-------------------------------- 석상 · 골렘. nh/fh 주먹, b 낮춤, u 쏠림, pile = 무너진 더미
local GKEY = {{u=-2,nh={18,28},fh={40,18}},{u=-4,b=1,nh={17,12},fh={33,6},hd=-1,glow=1},{u=7,b=5,nh={49,36},fh={56,33},ff={48,58},hd=1,w=3},{u=8,b=8,nh={49,50},fh={57,48},ff={49,58},hd=1,w=2},{u=6,b=6,nh={46,49},fh={54,48},ff={47,58}},{u=3,b=3,nh={34,46},fh={50,44}}}
local GB = {b=0,u=1,hd=0,nh={19,46},fh={49,43},nf={22,58},ff={43,58},w=0}
local GDOWN = {{b=6,u=2,nh={20,52},fh={48,50}},{b=13,u=4,nh={18,56},fh={52,55},blink=true},{pile=0.6,blink=true},{pile=1,blink=true}}
local function gstep(p, t) return {nf={31+cos(t)*7,58-max(0,-sin(t))*4},ff={34-cos(t)*7,58-max(0,sin(t))*4},b=abs(cos(t))*1.6,u=1.6+sin(t)*1,nh=sh(p.nh,-cos(t)*3,-abs(sin(t))),fh=sh(p.fh,cos(t)*3,0)} end
local function slamfx(rp) return function(n, big) return fx(function() if n<4 then local s = big and 1.35 or 1
    if n<3 then for i=0,1 do crescent({54,60},(13+n*6)*s-i*3,168,12,(2.6-i)/n*s,rp) end end; dust(n,34-(s-1)*20,78+(s-1)*8,59); for i=0,6 do local a = 20+i*23; local r = (7+n*5)*s; ball(54+cos(rad(a))*r,58-sin(rad(a))*r*0.7+n*n*0.5,1.5/n^0.4,1.3/n^0.4,STONE,i%3) end; if big then for i=0,6 do local x = 40+i*6.4; bar({x,59.6},{x+(i%2),59.6-(12-abs(i-3)*2)/n},0.9/n,0.7/n,0.05,rp,{k=n-1}) end end end end) end end
local function frameG(p) local b, u = p.b or 0, p.u or 0; return function(x, y) local f = max(0,min(1,(44-y)/22)); return {x+u*f+(p.shake or 0), y+b} end end

FIG.ruin_golem = function(p) local S, R = frameG(p), STONE
  if p.pile then local h = 1-p.pile; return {{"rubble", brush(function() rock(18,54-h*8,7,5.4,1,R,{k=1}); rock(46,54-h*10,8,6,2,R,{k=1}); rock(31,53-h*12,9,7.6,3,R); mossy({30,48-h*12},4,3); rock(12,57,3.6,2.8,4,R); rock(56,56.6,4.4,3.4,5,R); rock(38,56,6,4,6,R); rock(24,57,4.6,3,7,R); block({40,47-h*14},{48,49-h*14},4.4,4,R,0); bar({42,45-h*14},{47,46-h*14},0.4,0.5,0.4,R,{k=3}); rock(63,58,2.2,1.8,8,R); block({6,57},{12,58},1.6,1.4,R,1) end)}} end
  local function leg(h, f, k) return brush(function() local kn = elbow(h,{f[1],f[2]-3},10,9,-1); block(h,kn,5,4.4,R,k); block({kn[1],kn[2]-1},{f[1],f[2]-2},4.2,4.8,R,k); shape({{f[1]-4.6,f[2]+1.8},{f[1]-4,f[2]-2.6},{f[1]+3.6,f[2]-2.6},{f[1]+6.4,f[2]+1.8}}, R[2+k]); shape({{f[1]+0.6,f[2]+1.8},{f[1]+1.4,f[2]-2.6},{f[1]+3.6,f[2]-2.6},{f[1]+6.4,f[2]+1.8}}, R[3+k]); rock(kn[1]+0.6,kn[2],3.4,3,11+k,R,{k=k,plain=true}) end) end
  local function armr(s, h, sign, k) return brush(function() local e = elbow(s,h,11,11,sign); block(s,e,4,3.6,R,k); block(e,h,4.2,5,R,k); local a = dir(e,h); for i=0,1 do local q = mid(e,h,0.35+i*0.3); bar(polar(q,a+90,4.4),polar(q,a-90,4.4),0.3,0.35,0.3,R,{k=2+k,clip=true}) end; rock(h[1],h[2],5.4,4.8,21+k,R,{k=k,n=7}); for i=-1,1 do bar(polar(polar(h,a,1),a+90,i*2),polar(polar(h,a,4.6),a+90,i*2),0.25,0.3,0.25,R,{k=3,clip=true}) end end) end
  local body = brush(function() block(S(32.6,35),S(32.4,43),7,8,R,1); shape({S(21.4,17),S(28,13.6),S(38,13.6),S(45,17),S(43.6,29),S(39,36),S(27,36),S(23,29)}, R[2]); shape({S(37,13.6),S(45,17),S(43.6,29),S(39,36),S(33.6,36),S(36,25)}, R[3]); shape({S(21.4,17),S(28,13.6),S(31,14),S(26.6,20),S(25.6,30),S(23,29)}, R[1]); bar(S(23,29),S(43.6,29),0.3,0.4,0.3,R,{k=2,clip=true}); bar(S(33,14),S(33.4,29),0.28,0.4,0.28,R,{k=2,clip=true})
    ribbon(S(38,15),S(40,19),S(38,23),S(41,28),0.25,0.5,0.15,R,{k=3,clip=true}); mossy(S(26,16),4,5); mossy(S(41,19),3,8); ribbon(S(24,15),S(22,21),S(24.4,27),S(22.4,33),0.35,0.45,0.2,MOSS,{k=1}); for i=0,3 do local q = S(23-(i%2)*1,18+i*4); ball(q[1]-1,q[2],0.9,0.6,MOSS,i%2) end
    -- 가슴의 룬
    local g = p.glow and 0 or 1; local c = S(33,22); for i=0,5 do bar(polar(c,i*60,3.6),polar(c,i*60+60,3.6),0.4,0.45,0.4,RUNE,{k=g}) end; bar({c[1],c[2]-2.4},{c[1],c[2]+2.4},0.4,0.5,0.4,RUNE,{k=g}); bar({c[1]-1.6,c[2]+0.8},{c[1]+1.6,c[2]-0.8},0.35,0.45,0.35,RUNE,{k=g}) end)
  local hd = S(36+(p.hd or 0),10.4)
  local head = brush(function() local function H(x,y) return {hd[1]+x,hd[2]+y} end; block(H(-1,3),H(-1,6),3,3.6,R,2); shape({H(-6,-6),H(-1,-9),H(4.4,-7),H(6,-1),H(4.6,4),H(-1,5.4),H(-5.6,3)}, R[2]); shape({H(1.6,-8),H(4.4,-7),H(6,-1),H(4.6,4),H(0.6,5),H(2.4,-1)}, R[3]); shape({H(-6,-6),H(-1,-9),H(0.4,-8.4),H(-3,-3),H(-4.6,2.6),H(-5.6,3)}, R[1]); shape({H(-2.4,-3),H(5.8,-2.6),H(5.6,-0.6),H(-2,-0.4)}, R[5]); bar(H(2,-3),H(2.4,3),0.6,0.7,0.6,R,{k=0}); bar(H(-0.6,2.4),H(4,2.6),0.25,0.35,0.25,R,{k=3}); ribbon(H(-4,-8),H(-2,-5),H(-4,-2),H(-2.6,1),0.2,0.4,0.1,R,{k=3,clip=true}); mossy(H(-3,-7),2.4,13)
    if not p.blink then for _, x in ipairs{0,4} do dot(H(x,-1.7)[1],H(x,-1.7)[2],0.75,RUNE,-1) end end end)
  local pd = brush(function() local q = S(22.6,18); rock(q[1],q[2],6.6,5.2,31,R,{n=8}); mossy({q[1]-0.6,q[2]-3},3.4,17) end)
  return {{"arm_far",armr(S(43,19),p.fh,1,1)},{"leg_far",leg({38+(p.shake or 0),41+(p.b or 0)},p.ff,1)},{"leg_near",leg({27+(p.shake or 0),41+(p.b or 0)},p.nf,0)},{"body",body},{"head",head},{"arm_near",armr(S(23,19),p.nh,-1,0)},{"shoulder",pd}} end
CR.ruin_golem = {base=GB, key=GKEY, at={36,28}, chip=STONE, idle=function(p,s) return {b=s*0.8,nh=sh(p.nh,0,s*1.2),fh=sh(p.fh,0,s)} end, step=gstep, hurt={u=-4,hd=-1,nh={16,42},fh={44,38},b=1}, down=GDOWN, fx=slamfx(PAL.pale), downfx=function(i) return i>1 and fx(function() dust(i-1,10,64) end) or nil end}

FIG.mine_golem = function(p) local S, R = frameG(p), SLATE; local gl = p.glow and -1 or 0
  if p.pile then local h = 1-p.pile; return {{"rubble", brush(function() bar({4,55-h*6},{34,58},1.5,1.5,1.5,WOOD,{k=1}); rock(16,53-h*8,8,6.6,1,R,{k=1}); rock(48,53-h*10,9,7,2,R,{k=1}); rock(32,51-h*12,10,8.6,3,R); ball(33,51-h*12,3.4,3.2,AMBER,1); rock(10,57,4,3,4,R); rock(60,56.4,5,3.6,5,R); rock(40,56,6.4,4,6,R); rock(24,57,5,3.2,7,R); crystal({20,48-h*8},70,6,1.6,AMBER,1); crystal({50,47-h*10},110,7,1.8,AMBER,1); bar({44,58},{66,55.6},1.3,1.3,1.3,WOOD); bar({56,57.6},{57.6,55.6},1.7,1.8,1.7,IRON) end)}} end
  local function leg(h, f, k) return brush(function() local kn = elbow(h,{f[1],f[2]-3},10,9,-1); rock((h[1]+kn[1])/2,(h[2]+kn[2])/2,6,6.4,41+k,R,{k=k}); rock((kn[1]+f[1])/2,(kn[2]+f[2])/2,5.4,6,43+k,R,{k=k}); rock(f[1]+0.8,f[2]-0.8,6.2,3.4,45+k,R,{k=k,plain=true}) end) end
  local function armr(s, h, sign, k) return brush(function() local e = elbow(s,h,11,11,sign); local a = dir(e,h); rock((s[1]+e[1])/2,(s[2]+e[2])/2,5,5.6,51+k,R,{k=k}); bar(polar(e,a+90,3.4),polar(h,a+90,3.6),1.2,1.3,1.2,WOOD,{k=k}); rock((e[1]+h[1])/2,(e[2]+h[2])/2,5.2,5.6,53+k,R,{k=k}); bar(polar(e,a-90,3),polar(h,a-90,3.4),1.2,1.3,1.2,WOOD,{k=k+1}); for i=0,1 do local q = mid(e,h,0.3+i*0.42); bar(polar(q,a+90,5),polar(q,a-90,5),0.8,0.9,0.8,IRON,{k=k}); dot(polar(q,a+90,2.6)[1],polar(q,a+90,2.6)[2],0.55,IRON,-1) end; rock(h[1],h[2],7,6.2,55+k,R,{k=k,n=8}); crystal(polar(h,100,4.4),100,4.6,1.3,AMBER,k); crystal(polar(h,60,4.6),62,3.4,1.1,AMBER,k) end) end
  local back = brush(function() for i,z in ipairs{{26,15,118,11,2.3},{31,11.6,98,13,2.6},{37,11,80,11,2.2},{41.6,13,60,8,1.8},{22.4,19,140,8,1.8}} do crystal(S(z[1],z[2]+3),z[3],z[4],z[5],AMBER,i%2) end end)
  local body = brush(function() local q = S(32.6,39); rock(q[1],q[2],8.4,6,61,R,{k=1}); q = S(33,24); rock(q[1],q[2],13,12.6,62,R,{n=10}); q = S(26,17.6); rock(q[1],q[2],7,5.6,63,R); q = S(41,18); rock(q[1],q[2],6.4,5.4,64,R,{k=1})
    bar(S(21.6,31),S(43.6,17.4),1.5,1.6,1.5,WOOD); bar(S(23.6,15),S(41.6,34),1.4,1.5,1.4,WOOD,{k=1}); for _, z in ipairs{{23.4,30},{41.6,18.6},{25,16.4},{40,32.4}} do local v = S(z[1],z[2]); ball(v[1],v[2],1.9,1.8,IRON); dot(v[1]-0.2,v[2]-0.2,0.5,IRON,-1) end
    -- 가슴의 광석 핵
    local c = S(33,24.6); ball(c[1],c[2],5.4,5.2,R,3); for i=0,7 do bar(polar(c,i*45,4),polar(c,i*45+hash(i,2)*24-12,6.4+hash(i,5)*4),0.5,0.4,0.08,AMBER,{k=1+i%2+gl}) end; ball(c[1],c[2],4.2,4,AMBER,1+gl); ball(c[1]-0.4,c[2]-0.4,2.6,2.5,{AMBER[1],AMBER[1],AMBER[2],AMBER[2],AMBER[3]},gl<0 and -1 or 0) end)
  local hd = S(38+(p.hd or 0),11)
  local head = brush(function() local function H(x,y) return {hd[1]+x,hd[2]+y} end; rock(hd[1],hd[2],6.4,5.6,71,R,{n=8}); rock(hd[1]+1.4,hd[2]+3.6,5,2.6,72,R,{k=1,plain=true}); shape({H(-2.6,-1.6),H(5.6,-1.2),H(5.2,0.8),H(-2.2,0.6)}, R[5]); bar(H(-3,-2.2),H(6,-1.8),0.8,0.9,0.7,R,{k=0}); if not p.blink then for _, x in ipairs{-0.4,3.6} do ball(hd[1]+x,hd[2]-0.3,0.95,0.8,AMBER,-1) end end
    -- 광부 등
    bar(H(-4.8,-3.6),H(4.6,-4.4),0.6,0.7,0.6,LEATH); ball(hd[1]+1,hd[2]-5.4,1.8,1.7,IRON); ball(hd[1]+1.4,hd[2]-5.4,1.1,1.1,AMBER,-1) end)
  return {{"ore",back},{"arm_far",armr(S(44,20),p.fh,1,1)},{"leg_far",leg({38.6+(p.shake or 0),42+(p.b or 0)},p.ff,1)},{"leg_near",leg({26.4+(p.shake or 0),42+(p.b or 0)},p.nf,0)},{"body",body},{"head",head},{"arm_near",armr(S(21.6,20),p.nh,-1,0)}} end
CR.mine_golem = {base=GB, key=GKEY, at={36,28}, chip=SLATE, boss=true, mote={"#FFE8A0","#D08830"}, gatherat={33,22}, idle=function(p,s,ph,i) return {b=s*0.8,nh=sh(p.nh,0,s*1.2),fh=sh(p.fh,0,s),glow=(i==4 or i==5) and 1 or nil} end, step=gstep, hurt={u=-4,hd=-1,nh={16,42},fh={44,38},b=1}, down=GDOWN, fx=slamfx(AMBER), downfx=function(i) return i>1 and fx(function() dust(i-1,6,68) end) or nil end}

-------------------------------- 광물 짐승
FIG.ore_beast = function(p) local A, B2, q0 = p.hip, p.sho, p.hd; local sx = p.shake or 0; A, B2 = {A[1]+sx,A[2]},{B2[1]+sx,B2[2]}
  local function leg(h, f, k) return brush(function() local kn = elbow(h,{f[1],f[2]-2},6.6,6,(f==p.nh or f==p.fh2) and -1 or 1); bar(h,kn,5,4.6,3.4,HIDE,{k=k}); bar(kn,{f[1],f[2]-1},3.4,3.1,3,HIDE,{k=k}); ribbon({f[1]-2.4,f[2]+0.2},{f[1],f[2]-0.8},{f[1]+2.4,f[2]-0.4},{f[1]+4.2,f[2]+0.8},2,2.2,1.4,SLATE,{k=k}); for i=0,2 do bar({f[1]+0.6+i*1.4,f[2]},{f[1]+1.6+i*1.5,f[2]+1.6},0.7,0.7,0.35,STONE,{k=k+(i%2)}) end; rock(kn[1]+0.4,kn[2]-1,3.2,2.8,81+k,SLATE,{k=k,plain=true}) end) end
  local function X(t, d) return {A[1]+(B2[1]-A[1])*t, A[2]+(B2[2]-A[2])*t-d} end
  local cr = brush(function() for i,z in ipairs{{-0.12,9,122,7,1.7},{0.1,11.4,106,10,2.2},{0.32,12.6,92,12,2.5},{0.52,12.6,82,10.6,2.2},{0.74,12,74,12,2.3},{0.96,10.6,62,8.4,1.9}} do crystal(X(z[1],z[2]-3),z[3]+(p.w or 0)*1.6,z[4],z[5],ORE,i%2) end end)
  local tail = brush(function() local t = X(-0.4,3); ribbon(t,{t[1]-5,t[2]+1},{t[1]-8,t[2]+5},{t[1]-9-(p.w or 0),t[2]+10},3,2.6,1,HIDE,{k=1}); for i=0,2 do rock(t[1]-3-i*2.4,t[2]+0.6+i*2.8,2.6-i*0.4,2.2-i*0.3,91+i,SLATE,{plain=true}) end end)
  local body = brush(function() local pts = {X(-0.5,0),X(-0.42,7),X(-0.1,11),X(0.3,12.4),X(0.7,12.6),X(1.1,10),X(1.4,3),X(1.3,-5),X(0.9,-8.6),X(0.4,-8),X(-0.1,-7.4),X(-0.42,-5)}
    spans(pts, function(x,y) local d = A[2]+(B2[2]-A[2])*((x-A[1])/(B2[1]-A[1]))-y+sin(x*1.3)*0.7; plot(x,y,HIDE[d>5 and 1 or d>-1 and 2 or d>-5 and 3 or 4]) end)
    for i=0,13 do local v = X(-0.4+hash(i,2)*1.6,-6+hash(i,5)*7); ribbon(v,{v[1]-0.6,v[2]+0.8},{v[1]-1,v[2]+1.6},{v[1]-2,v[2]+2.6},0.4,0.55,0.1,HIDE,{k=(i%3)-1,clip=true}) end
    for r=0,1 do for i=0,4 do local v = X(-0.28+i*0.33-r*0.1,8.6-r*5.4); rock(v[1],v[2],5.4-r*0.8,4.4-r*0.6,101+i+r*7,SLATE,{k=(i>3 or r==1) and 1 or 0}) end end; for i=0,5 do local v = X(-0.2+hash(i,9)*1.4,1+hash(i,4)*9); ball(v[1],v[2],0.9,0.8,ORE,i%2) end end)
  local head = brush(function() local ca, sa = cos(rad(p.ha or 0)), sin(rad(p.ha or 0)); local function h(x,y) return {q0[1]+sx+x*ca+y*sa, q0[2]-x*sa+y*ca} end
    local n0 = X(1.1,1); ribbon(n0,mid(n0,q0,0.3),mid(n0,q0,0.7),q0,8.4,7.6,6,HIDE,{k=1}); ribbon(h(-3,-1),h(1,-3),h(6,-1.6),h(11,2),6,6,3.4,HIDE); ribbon(h(0,4),h(4,6),h(7,6.4),h(10,4.6+(p.jaw or 0)*3),2.6,2.2,1.2,HIDE,{k=2}); if (p.jaw or 0)>0.3 then shape({h(4,3.6),h(11,3.6),h(10,5.4),h(5,5.6)}, hex("#3A1218")) end
    rock(h(2,-4)[1],h(2,-4)[2],5.4,3.4,121,SLATE,{}); rock(h(7.6,-1.6)[1],h(7.6,-1.6)[2],3.2,2.2,122,SLATE,{plain=true}); crystal(h(8,-3),72+(p.ha or 0),6.4,1.5,ORE); crystal(h(3.6,-6),96+(p.ha or 0),4.4,1.2,ORE,1)
    for _, z in ipairs{{7,3.6},{4,4.4}} do ribbon(h(z[1],z[2]),h(z[1]+2,z[2]+1),h(z[1]+3.4,z[2]-1),h(z[1]+3.2,z[2]-4),0.95,0.9,0.1,BONE) end; ball(h(12.6,1.8)[1],h(12.6,1.8)[2],1.4,1.6,HIDE,2); dot(h(13.2,1.4)[1],h(13.2,1.4)[2],0.4,HIDE,4)
    ribbon(h(-4,-3),h(-6,-5),h(-7.6,-4.6),h(-9,-2),1.4,1.6,0.3,HIDE,{k=0}); if p.blink then bar(h(3.6,-0.6),h(6,-0.2),0.4,0.4,0.4,HIDE,{k=4}) else ball(h(4.8,-0.6)[1],h(4.8,-0.6)[2],1.3,1.1,HIDE,4); ball(h(5,-0.7)[1],h(5,-0.7)[2],0.75,0.7,AMBER,-1) end end)
  return {{"tail",tail},{"ore",cr},{"leg_hind_far",leg(sh(A,3,2),p.fh2,1)},{"leg_fore_far",leg(sh(B2,3,2),p.ff,1)},{"body",body},{"leg_hind",leg(sh(A,-1,3),p.nh,0),0.7},{"leg_fore",leg(sh(B2,0,3),p.nf,0),0.7},{"head",head,0.8}} end
CR.ore_beast = {base={hip={19,42},sho={39,41},hd={52,42},ha=-6,nf={38,58.4},ff={45,58},nh={15,58.4},fh2={23,58}}, at={48,38}, chip=SLATE,
  idle=function(p,s) return {sho=sh(p.sho,0,s*0.9),hip=sh(p.hip,0,s*0.6),hd=sh(p.hd,0,s*1.4),ha=-6-s*2} end,
  key={{hip={17,42.6},sho={36,43},hd={47,46},ha=-22},{hip={15,43},sho={33,44},hd={43,48},ha=-32,jaw=0.4},{hip={25,41},sho={47,39},hd={62,38},ha=10,jaw=0.6,nf={50,57},ff={56,55},nh={18,58.4},fh2={26,58},w=1.6},{hip={27,41},sho={50,39.6},hd={65,35},ha=26,jaw=0.3,nf={54,58.4},ff={60,58},nh={20,58.4},fh2={28,58},w=2},{hip={24,42},sho={45,41},hd={59,40},ha=8,nf={48,58.4},ff={54,58}},{hip={21,42},sho={41,41.4},hd={55,42},ha=-4,nf={42,58.4},ff={48,58}}},
  step=function(p,t) local function f(u,q) return {q[1]+cos(u)*4.6,q[2]-max(0,-sin(u))*3} end; return {nf=f(t,{39,58.4}),fh2=f(t+0.4,{22,58}),ff=f(t+pi,{44,58}),nh=f(t+pi+0.4,{16,58.4}),hip=sh(p.hip,0,abs(cos(t))),sho=sh(p.sho,0,abs(sin(t))),hd=sh(p.hd,0,sin(t*2)*0.8)} end,
  hurt={hip={17,43},sho={35,42},hd={46,37},ha=20,jaw=0.6}, down={{hip={19,45},sho={39,47},hd={52,50},ha=-20,blink=true},{hip={19,49},sho={39,50},hd={53,53},ha=-14,blink=true,nf={46,58.4},ff={51,58},nh={12,58.4},fh2={26,58}},{hip={19,51},sho={39,51.4},hd={54,54},ha=-10,blink=true,nf={48,58.6},ff={53,58},nh={10,58.6},fh2={27,58}},{hip={19,51},sho={39,51.6},hd={54,54.4},ha=-10,blink=true,nf={48,58.6},ff={53,58},nh={10,58.6},fh2={27,58}}},
  fx=function(n) return fx(function() if n<3 then crescent({64,38},14,70,-60,2.6/n,PAL.ice) end; if n<4 then drops(76,38,9,n,GOUT,2); dust(n,30,62) end end) end}

-------------------------------- 거미
FIG.spider = function(p) local c, a = {p.c[1]+(p.shake or 0),p.c[2]}, p.a
  local function leg(i, far) local s = far and 1 or 0; local r = ({-4,-1.8,0.6,2.4})[i]; local h = {c[1]+r+s*1.2,c[2]+1-s*1.4}; local f = (far and p.fl or p.nl)[i]; local kx = h[1]+(f[1]-h[1])*0.56; local ky = min(h[2],f[2])-(({11,13,13,11})[i])*(p.fold and 0.3 or 1)*(far and 1.06 or 1)+(p.kd or 0); local kn = {kx,ky}; local an = {f[1]+(kx-f[1])*0.18,f[2]-6}
    if p.curl then kn = {c[1]-6+r*2.4+(i>2 and 6 or -3),c[2]-9+abs(r)*0.4}; f = {c[1]-5+r*0.9+i,c[2]-15+(i%2)*2+s}; an = mid(kn,f,0.6) end
    return brush(function() bar(h,kn,1.15,1.3,0.95,CHIT,{k=s}); bar(kn,an,1,0.9,0.65,CHIT,{k=s}); bar(an,f,0.75,0.6,0.15,CHIT,{k=s+1}); ball(kn[1],kn[2],1.35,1.25,CHIT,s); for _, t in ipairs{0.3,0.62} do local q = mid(h,kn,t); local d = dir(h,kn); bar(polar(q,d+90,1.4),polar(q,d-90,1.4),0.5,0.55,0.5,OCHB,{k=1+s}) end; for j=0,3 do local q = mid(kn,an,j*0.26); bar(q,{q[1]+(f[1]>h[1] and 1.8 or -1.8),q[2]-0.8},0.25,0.25,0.05,CHIT,{k=s+(j%2)}) end end) end
  local out = {}; for i=1,4 do out[#out+1] = {"leg_far"..i,leg(i,true)} end
  out[#out+1] = {"abdomen", brush(function() local rx, ry = 11.4, 9.4*(p.sq or 1); ball(a[1],a[2],rx,ry,CHIT); for i=0,15 do local z = i/15*300+20; local q = {a[1]+cos(rad(z))*rx*0.92,a[2]-sin(rad(z))*ry*0.92}; bar(q,{q[1]+cos(rad(z))*1.8-0.6,q[2]-sin(rad(z))*1.8+0.5},0.4,0.35,0.05,CHIT,{k=(z>200) and 2 or i%2}) end
    for i=0,3 do local x = a[1]+5.4-i*3.8; local r = (3.4-abs(i-1)*0.7); shape({{x+1.6,a[2]-ry*0.3-r},{x-1.6,a[2]-ry*0.24},{x+1.6,a[2]-ry*0.3+r},{x+0.2,a[2]-ry*0.24}}, OCHB[2]); bar({x+1.4,a[2]-ry*0.3-r+0.6},{x-1,a[2]-ry*0.26},0.25,0.3,0.1,OCHB,{k=-1}) end
    ribbon({a[1]-6,a[2]-6},{a[1]-3,a[2]-8},{a[1]+1,a[2]-8.6},{a[1]+4,a[2]-7.6},0.4,0.7,0.2,CHIT,{k=-1,clip=true}); bar({a[1]-rx*0.9,a[2]+3},{a[1]-rx*1.16,a[2]+4.6},1.3,1,0.5,CHIT,{k=1}) end)}
  out[#out+1] = {"body", brush(function() ball(c[1],c[2],6.6,5.4,CHIT); ribbon({c[1]-4,c[2]-3},{c[1]-1,c[2]-4.6},{c[1]+2,c[2]-4.4},{c[1]+4,c[2]-3},0.4,0.8,0.3,CHIT,{k=-1,clip=true}); bar({c[1]-3,c[2]-1},{c[1]+1,c[2]-0.6},0.3,0.4,0.1,CHIT,{k=2,clip=true}); end)}
  local headim = brush(function() local h = {c[1]+8+(p.hx or 0),c[2]+1.6+(p.hy or 0)}; ball(h[1],h[2],4.9,4.6,CHIT,-1); ribbon({h[1]-3,h[2]-2.6},{h[1]-1,h[2]-4.2},{h[1]+2,h[2]-4.2},{h[1]+4,h[2]-2.6},0.4,0.8,0.3,CHIT,{k=-1}); for i=0,1 do local o = i*2.6; local j = p.jaw or 0; bar({h[1]+0.6+o,h[2]+2.4},{h[1]+1.4+o+j,h[2]+5},1.3,1.2,0.8,CHIT,{k=1-i}); ribbon({h[1]+1.4+o+j,h[2]+4.8},{h[1]+2.2+o+j,h[2]+6.4},{h[1]+1.6+o,h[2]+7.6},{h[1]+0.6+o-j,h[2]+8.8},0.65,0.6,0.08,BONE,{k=1-i}) end end)
  local h = {c[1]+8+(p.hx or 0),c[2]+1.6+(p.hy or 0)}
  if not p.blink then local im = headim; for _, z in ipairs{{0.4,-1.6,1},{2.9,-1.4,1},{-1.4,-2.6},{1.6,-3},{3.8,-2.6},{-0.6,-0.2}} do local q = tp{h[1]+z[1],h[2]+z[2]}; pset(im,q[1],q[2],hex("#E8D25A")); if z[3] then pset(im,q[1]+1,q[2],hex("#FFF6B8")); pset(im,q[1],q[2]+1,hex("#A8862E")); pset(im,q[1]+1,q[2]+1,hex("#C8A840")) end end end
  for i=1,4 do out[#out+1] = {"leg_near"..i,leg(i,false)} end; out[#out+1] = {"head",headim}; return out end
OCHB = ramp("#D8B060","#9C7436","#644A2A","#40301F","#292019")
local SN, SF = {{12,59},{25,59.4},{47,59.4},{60,59}}, {{17,57},{29,57},{44,57},{55,57}}
CR.spider = {base={c={37,43},a={21,38},nl=SN,fl=SF}, at={40,40}, goo=ramp("#D8E08A","#98A444","#626C2E","#3E4422","#262A18"), ranged=true,
  idle=function(p,s,ph) return {c=sh(p.c,0,s*1.1),a=sh(p.a,0,s*1.5),sq=1+sin(ph)*0.03,jaw=(sin(ph*2)+1)*0.4} end,
  key={{c={35,41},a={20,40}},{c={33,36},a={19,42},nl={{12,59},{25,59.4},{48,40},{54,34}},fl={{17,57},{29,57},{46,36},{50,30}},hy=-1.4,jaw=1},{c={32,34},a={18,43},nl={{12,59},{25,59.4},{49,36},{54,29}},fl={{17,57},{29,57},{46,32},{50,25}},hy=-2,jaw=1.6},{c={41,42},a={25,36},nl={{13,59},{27,59.4},{52,59},{64,57}},fl={{18,57},{31,57},{49,57},{59,55}},jaw=1.8,hx=1},{c={40,43},a={24,37},jaw=1},{c={38,43},a={22,38}}},
  step=function(p,t) local function ft(q,u) return {q[1]+cos(u)*4,q[2]-max(0,-sin(u))*4} end; local a, b = {}, {}; for i=1,4 do a[i] = ft(SN[i],t+i*pi); b[i] = ft(SF[i],t+(i+1)*pi) end; return {nl=a,fl=b,c=sh(p.c,0,sin(t*2)*0.6),a=sh(p.a,0,cos(t*2)*0.8)} end,
  hurt={c={33,45},a={18,40},hy=-1,jaw=1.6,kd=2}, down={{c={36,48},a={21,43},kd=6},{c={36,51},a={22,47},kd=11,blink=true},{c={36,53},a={23,50.4},curl=true,blink=true,sq=0.94},{c={36,53.6},a={23,51},curl=true,blink=true,sq=0.9}},
  fx=function(n) return fx(function() if n<4 then local x0, y0 = 53, 47; local L = n==1 and 20 or 36; local W2 = ramp("#FFFFFF","#D8DCE0","#A0A4B0","#6A6C7A","#44444F"); for i=-3,3 do bar({x0+(n-1)*8,y0+i*0.4*n},{x0+L,y0-3+i*(1.6+n)},0.35,0.4/n^0.3,0.2,W2,{k=(i%2)+n-1}) end; for j=1,2 do local x = x0+L*(0.45+j*0.27); for i=-3,2 do local s = (x-x0)/L; bar({x,y0-3*s+i*(1.6+n)*s},{x+1.2,y0-3*s+(i+0.5)*(1.6+n)*s},0.3,0.3,0.3,W2,{k=n-1}); bar({x+1.2,y0-3*s+(i+0.5)*(1.6+n)*s},{x,y0-3*s+(i+1)*(1.6+n)*s},0.3,0.3,0.3,W2,{k=n-1}) end end; if n==1 then ball(x0+L,y0-3,2.4,2.2,W2) end end end) end}

-------------------------------- 박쥐 떼
local SWARM = {{22,33,0.8,0,1},{46,20,0.86,2.1,1},{33,42,0.92,4.2,1},{35,27,1.25,1.2,0},{50,35,1.02,3.4,0},{17,19,0.72,5.2,1}}
local function bat(q, s, f, k, p) local up = sin(f); local lie = p.lie
  local function wing(d, z) local t = lie and 0.25 or up; local a, b, c2 = {q[1]+d*1.6*s,q[2]-0.8*s},{q[1]+d*6.4*s,q[2]-(3.4*t+2)*s},{q[1]+d*12*s,q[2]-(6.4*t-0.6)*s}
    local w1, w2, w3 = {q[1]+d*9.4*s,q[2]+(3.4-3*t)*s},{q[1]+d*6*s,q[2]+(4-1.6*t)*s},{q[1]+d*3*s,q[2]+(4-0.4*t)*s}
    shape({a,b,c2,mid(c2,w1,0.5),w1,mid(w1,w2,0.5),w2,mid(w2,w3,0.5),w3,{q[1]+d*0.8*s,q[2]+2*s}}, BATC[2+z]); shape({b,c2,mid(c2,w1,0.5),w1,mid(w1,mid(a,b,0.5),0.4)}, BATC[3+z]); bar(a,b,0.8*s,0.8*s,0.6*s,BATC,{k=z}); bar(b,c2,0.6*s,0.55*s,0.2*s,BATC,{k=z}); bar(b,w1,0.25*s,0.3*s,0.15*s,BATC,{k=z}); bar(b,w2,0.25*s,0.3*s,0.15*s,BATC,{k=z}); ribbon(b,{b[1]-d*0.4,b[2]-1.4*s},{b[1]-d*0.2,b[2]-1.8*s},{b[1]+d*0.4,b[2]-2.4*s},0.4*s,0.3*s,0.05,BONE) end
  wing(-1,k); wing(1,min(2,k+1)); ball(q[1],q[2]+0.6*s,2.3*s,3*s,BATC,k); ball(q[1]+0.8*s,q[2]-2*s,2.2*s,2*s,BATC,k); for d=-1,1,2 do shape({{q[1]+(0.8+d*0.6)*s,q[2]-3.4*s},{q[1]+(0.8+d*2)*s,q[2]-6.2*s},{q[1]+(0.8+d*2.2)*s,q[2]-2.6*s}}, BATC[2+k]) end end
FIG.bat_swarm = function(p) local out = {}
  for i, z in ipairs(SWARM) do local d = p.d and p.d[i] or {0,0}; local q = {z[1]+(p.x or 0)+d[1]+sin((p.ph or 0)+z[4])*1.4, z[2]+(p.y or 0)+d[2]+cos((p.ph or 0)*2+z[4])*1.2}; local f = (p.ph or 0)*2+z[4]; local s = z[3]
    local im = brush(function() bat(q, s, p.fold and -1 or f, z[5], {lie=d[3]}) end)
    if not (p.blink or d[3]) then local e = tp{q[1]+0.6*s,q[2]-2.2*s}; pset(im,e[1],e[2],hex("#F0C850")); pset(im,e[1]+2,e[2],hex("#F0C850")) end; if p.bite then local e = tp{q[1]+1*s,q[2]-0.9*s}; pset(im,e[1],e[2],hex("#F4ECD8")); pset(im,e[1]+2,e[2],hex("#F4ECD8")); pset(im,e[1],e[2]+1,hex("#F4ECD8")) end
    out[#out+1] = {"bat"..i, im} end; return out end
local function D6(...) return {...} end
CR.bat_swarm = {base={x=0,y=0,d=D6({0,0},{0,0},{0,0},{0,0},{0,0},{0,0})}, at={36,30}, idle=function(p,s,ph) return {y=s*1.4} end,
  key={{x=-4,y=-3,d=D6({4,-1},{-6,3},{0,-4},{0,0},{-6,-2},{6,5})},{x=-7,y=-6,d=D6({8,-3},{-10,6},{0,-8},{0,0},{-10,-5},{12,9})},{x=24,y=6,d=D6({-14,2},{0,4},{2,-6},{8,2},{0,-4},{-16,10}),bite=true},{x=25,y=8,d=D6({-12,0},{2,6},{4,-8},{8,4},{0,-2},{-14,8}),bite=true},{x=20,y=2,d=D6({-10,2},{0,-4},{0,0},{4,-2},{0,2},{-10,2})},{x=8,y=-2}},
  step=function(p,t) return {x=2,y=sin(t)*1.6,ph=t} end, hurt={x=-4,d=D6({-6,-4},{4,-6},{-4,6},{0,0},{6,4},{-2,-4})},
  down={{y=6,d=D6({0,6},{0,8},{0,4},{0,2},{0,6},{0,10}),fold=true},{y=12,d=D6({0,10},{2,18},{0,2},{0,14},{0,6},{0,20}),fold=true,blink=true},{d=D6({0,24,1},{4,37,1},{0,15,1},{0,29,1},{6,22,1},{0,38,1}),blink=true},{d=D6({0,24.4,1},{4,37.4,1},{0,15,1},{0,29.6,1},{6,22,1},{0,38.6,1}),blink=true}},
  fx=function(n) return fx(function() if n<3 then for i=0,3 do local q = {60+i*4,30+(i%2)*9+i*1.4}; crescent({q[1]-3,q[2]},5,70,-60,1.3/n,ICE) end end; if n<4 then drops(68,38,11,n,GOUT,2) end end) end}

-------------------------------- 망령
FIG.wraith = function(p) local w, ph, b, u = p.w or 0, p.ph or 0, p.b or 0, p.u or 0; local sx = p.shake or 0
  if p.heap then return {{"cloth", brush(function() mass(join({{14,55},{22,50+p.heap},{32,47+p.heap*2},{42,50+p.heap},{52,55}}, rag({58,59.4},{8,59.4},8,1.6,3)), SHRD, {k=1}); fold({26,51},{22,55},{16,58},SHRD,0.6); fold({34,50},{36,54},{42,58},SHRD,0.6); fold({30,50},{30,55},{28,58},SHRD,0.5,true); ribbon({34,50},{38,46.6+p.heap*2},{44,48+p.heap*2},{45,53},2.2,2.6,1.6,SHRD); ball(41,52+p.heap,2.6,2,SHRD,3) end)}} end
  local function X(x, y) local f = max(0,min(1,(50-y)/30)); return {x+u*f+sx, y+b} end; local v = function(i) return sin(ph+i*1.1)*1.2 end
  local cloak = brush(function() mass(join({X(26,20),X(31,14),X(40,14),X(44,21),X(45,32),{44-w*0.4,42+b}}, {{43-w+v(0),50+b},{40-w*1.2,46+b},{38-w*1.6+v(1),55+b},{34-w*1.8,48+b},{30-w*2.4+v(2),57+b},{27-w*2.4,49+b},{21-w*3+v(3),55+b},{22-w*2,44+b},{16-w*2.6+v(4),47+b},{22-w,35+b}}), SHRD, {ph=ph})
    fold(X(30,22),{28-w,36+b},{22-w*2,48+b},SHRD,0.7); fold(X(36,24),{36-w*0.8,38+b},{32-w*2,52+b},SHRD,0.7); fold(X(41,24),{42-w*0.4,36+b},{40-w,46+b},SHRD,0.55,true); fold(X(27,24),{24-w,34+b},{18-w*2,44+b},SHRD,0.5,true)
    for i=0,3 do ribbon(X(34+i*1.4,27+i),X(35+i,30+i),X(34+i,33+i),{32+i*2-w,38+i+b},0.3,0.5,0.1,GHST,{k=i%2,clip=true}) end end)
  local function sleeve(s, h, k) local e = {(s[1]+h[1])/2+(k==0 and -1 or 1),(s[2]+h[2])/2+2}; return brush(function() ribbon(s,{e[1],e[2]-2},{h[1]-3,h[2]},{h[1]-0.6,h[2]+0.4},3.4,3.4,2.8,SHRD,{k=k}); for i=0,3 do local q = mid(e,h,0.3+i*0.2); ribbon(q,{q[1]-0.6,q[2]+2.6},{q[1]-1-w*0.4,q[2]+5},{q[1]-2-w*0.8+v(i)*0.6,q[2]+8-i},1.3,1.1,0.1,SHRD,{k=k+i%2}) end
      local a = p.ca or dir(s,h); for i=-1.5,1.5 do local q = polar(h,a+i*20,3); bar(h,q,0.75,0.6,0.5,GHST,{k=k}); bar(q,polar(q,a+i*12-14,3.8),0.5,0.42,0.08,GHST,{k=k-1}) end end) end
  local q = X(38+(p.hd or 0),15); local m = p.mouth or 0
  local head = brush(function() local function H(x,y) return {q[1]+x,q[2]+y} end; ribbon(H(-2,-9),H(-6,-10),H(-10-w,-8),H(-13-w*1.6,-3),2,1.8,0.2,SHRD); ball(q[1]-0.6,q[2]-0.6,8.4,9,SHRD); mass({H(-3,-5),H(1,-6.6),H(5.4,-4.6),H(6.6,1),H(4.6,6+m*1.6),H(1,8+m*2),H(-3,4)}, {SHRD[5],SHRD[5],SHRD[5],SHRD[5],SHRD[5]}); ribbon(H(-3,5),H(-6.4,0),H(-5,-6.6),H(1,-8),1.2,1.8,1.4,SHRD); ribbon(H(1,-8),H(6,-8),H(8.4,-2),H(6,6),1.4,1.6,1,SHRD,{k=1})
    -- 어둠 속의 얼굴
    ribbon(H(-0.8,-3.4),H(0.6,-4.4),H(3.6,-4.4),H(5.2,-3),0.8,1,0.6,GHST,{k=2}); ball(q[1]+2.4,q[2]+0.8,3.4,3.9,GHST,1); ball(q[1]+0.8,q[2]-1,1.4,1.5,SHRD,4); ball(q[1]+4,q[2]-1,1.3,1.5,SHRD,4); if m>0 then ball(q[1]+2.6,q[2]+3.6+m,1.6+m*0.4,1.4+m*1.6,SHRD,4) else bar(H(1.2,3),H(3.8,3),0.35,0.45,0.35,SHRD,{k=4}) end end)
  if not p.blink then for _, x in ipairs{0.8,4} do local e = tp{q[1]+x,q[2]-1}; for i=0,1 do for j=0,1 do pset(head,e[1]+i,e[2]+j,hex((i+j==0) and "#FFFFFF" or "#B8FFF0")) end end; pset(head,e[1]-1,e[2],hex("#4CB8A4")); pset(head,e[1]+2,e[2],hex("#4CB8A4")); pset(head,e[1],e[2]-1,hex("#4CB8A4")); pset(head,e[1]+1,e[2]+2,hex("#4CB8A4")) end end
  return {{"arm_far",sleeve(X(42,23),p.fh,1)},{"cloak",cloak},{"head",head},{"arm_near",sleeve(X(29,24),p.nh,0)}} end
POST = POST or {}
POST.wraith = function(im, p) local a = p.fade or 1; for y=0,H-1 do local k = max(0,(y-(FY0-58))/58); if p.heap then k = 0 end; for x=0,W-1 do local c = im:getPixel(x,y); if pc.rgbaA(c)>0 then im:drawPixel(x,y,pc.rgba(pc.rgbaR(c),pc.rgbaG(c),pc.rgbaB(c),floor((238-k*k*160)*a))) end end end end
local function wisps(n) local im = nothing(); for i=1,12 do local t = (n+hash(i,3))%1; local q = tp{18+hash(i,5)*30-t*6+sin((t+hash(i,2))*6.3)*2, 52-t*26}; pset(im,q[1],q[2],GHST[t<0.4 and 1 or t<0.7 and 2 or 3]); if i%3==0 then pset(im,q[1],q[2]+1,GHST[3]) end end; return im end
CR.wraith = {base={b=-1,u=1,nh={24,38},fh={52,32}}, at={38,26}, goo=GHST, ranged=true, aura=wisps,
  idle=function(p,s,ph) return {b=-1-s*2.4,nh=sh(p.nh,0,-s*2.6),fh=sh(p.fh,0,-s*1.8),blink=false} end,
  key={{b=-3,u=-1,nh={24,30},fh={48,27}},{b=-6,u=-3,nh={20,22},fh={46,17},hd=-1,mouth=0.4},{b=-7,u=-4,nh={16,18},fh={48,11},ca=80,hd=-1,mouth=0.8},{b=-3,u=6,nh={20,34},fh={58,30},hd=2,mouth=2.2,w=2},{b=-3,u=4,nh={22,36},fh={55,31},mouth=1.2,w=1.4},{b=-2,u=2,nh={24,37},fh={53,32}}},
  step=function(p,t) return {b=-2+sin(t)*1.4,u=4,w=2.2+sin(t)*0.6,nh={22,36+cos(t)*1.4},fh={55,31+sin(t)}} end, hurt={u=-6,b=-3,hd=-2,nh={18,32},fh={46,24},mouth=1.4,w=-1},
  down={{b=2,u=0,nh={24,44},fh={48,42},mouth=1.6,fade=0.85},{b=9,u=2,nh={26,50},fh={46,50},mouth=1,fade=0.7,blink=true},{heap=0,fade=0.85},{heap=1,fade=0.8}},
  downfx=function(i) return i>1 and wisps(i*0.24) or nil end,
  fx=function(n) return fx(function() if n<4 then for i=0,2 do local r = 6+i*8+n*4; if r<44 then crescent({50,18},r,38,-52,(2.2-i*0.3)/n^0.6,PAL.ghost) end end end end) end}

-------------------------------- 드워프 포탑: yaw = 빛이 향하는 각도 (0 = 오른쪽, 90 = 앞 (화면 아래), 게임의 beam_angle과 같은 방향)
FIG.turret = function(p) local yaw = p.yaw or 0; local dx, dy = cos(rad(yaw)), sin(rad(yaw)); local sx = p.shake or 0; local out = {}; local tilt = p.tilt or 0
  local c = {32+sx-dx*(p.rec or 0),27+(p.b or 0)-dy*(p.rec or 0)*0.4}
  out[#out+1] = {"tripod", brush(function() local t = {32+sx*0.5,38+(p.b or 0)}; for i, f in ipairs{{46,57,1},{33,55,2},{18,58.6,0},{40,59.4,0}} do local g = p.b and p.b>4 and {f[1]+(f[1]-32)*0.4,min(59,f[2]+1)} or f; if i~=2 or true then bar(t,g,1.6,1.4,1.2,i==2 and WOOD or IRON,{k=f[3]>1 and 2 or f[3]}); bar({g[1]-2,g[2]+0.6},{g[1]+2.4,g[2]+0.8},0.9,1,0.8,IRON,{k=f[3]>0 and 2 or 1}); local m = mid(t,g,0.55); ball(m[1],m[2],1.7,1.5,COPR,f[3]>0 and 1 or 0) end end; bar({24,49+(p.b or 0)*0.5},{41,50+(p.b or 0)*0.5},0.6,0.6,0.6,IRON,{k=1}) end)}
  out[#out+1] = {"mount", brush(function() local x, y = 32+sx, 36+(p.b or 0); ribbon({x-6.4,y+1.4},{x-2,y+2.4},{x+2,y+2.4},{x+6.4,y+1.4},2.2,2.6,2.2,IRON,{k=1}); ribbon({x-5.6,y-1},{x-2,y-0.2},{x+2,y-0.2},{x+5.6,y-1},1.2,1.4,1.2,COPR); for i=0,6 do local a = i/6*180; dot(x-5.4+i*1.8,y+2.6+sin(rad(a))*0.8,0.5,IRON,-1) end; bar({x,y-1},{c[1],c[2]+4},3,2.6,2.6,IRON,{k=1}) end)}
  local function at(d, s) return {c[1]+dx*d-0*(s or 0), c[2]+dy*d*0.5+tilt*d*0.12*(dx>=0 and 1 or -1)+(s or 0)} end
  local away = dy<-0.15
  local lens = brush(function() local q = at(13,-0.4); local rx, ry = 1.6+3.8*abs(dy), 5.4; ball(q[1],q[2],rx+0.9,ry+0.9,COPR,away and 2 or 0); if not away or abs(dx)>0.5 then local z = {q[1]+dx*0.8,q[2]+dy*0.3}; if p.off then ball(z[1],z[2],rx,ry,GREY,2); bar({z[1]-rx*0.5,z[2]-2},{z[1]+rx*0.4,z[2]+2},0.25,0.3,0.1,GREY,{k=-1}) elseif not away then ball(z[1],z[2],rx,ry,{FLAME[2],FLAME[2],FLAME[2],FLAME[3],FLAME[3]}); ball(z[1],z[2],rx*0.66,ry*0.66,{FLAME[1],FLAME[1],FLAME[1],FLAME[1],FLAME[1]}) else ball(z[1]+dx*0.6,z[2],rx*0.6,ry*0.8,{FLAME[2],FLAME[2],FLAME[2],FLAME[3],FLAME[3]}) end end
    bar({q[1]-dx*1-rx-1,q[2]-ry-1},{q[1]-dx+rx+1,q[2]-ry-1},0.7,0.8,0.7,IRON) end)
  local hous = brush(function() local a, b2 = at(-8,0), at(11,-0.2); bar(a,b2,5.4,5.8,5,IRON,{k=away and 1 or 0}); if abs(dx)<0.4 then ball(c[1],c[2]+dy*2,6.4,6,IRON,away and 1 or 0) end
    for _, t in ipairs{0.12,0.5,0.86} do local q = mid(a,b2,t); if abs(dx)>0.35 then bar({q[1]-dy*1.4,q[2]-5.6},{q[1]+dy*1.4,q[2]+5.6},0.9*max(0.5,abs(dx)),1,0.9*max(0.5,abs(dx)),COPR,{clip=true}); for i=-1,1 do dot(q[1],q[2]+i*3.6,0.4,GOLD,-1) end else bar({q[1]-5.6,q[2]-1},{q[1]+5.6,q[2]-1},0.5,0.6,0.5,COPR,{clip=true}) end end
    local r = at(-9.4,0); ball(r[1],r[2],2.6+2*abs(dy),4.2,COPR,dy>0.2 and 2 or 0); -- 뒤 뚜껑
    -- 위의 총열과 굴뚝
    local g0, g1 = at(-3,-7), at(17,-7.4); bar(g0,g1,1.5,1.4,1.5,IRON,{k=away and 2 or 1}); bar(at(15,-7.4),at(18.4,-7.4),1.9,2,2.1,COPR); if not away then dot(at(18.8,-7.4)[1],at(18.8,-7.4)[2],0.9,IRON,4) end; local s = at(-5,-6); bar(s,{s[1],s[2]-5},1.1,1.1,1.3,COPR); bar({s[1]-1.6,s[2]-5},{s[1]+1.6,s[2]-5},0.6,0.7,0.6,GOLD) end)
  if away then out[#out+1] = {"lens",lens}; out[#out+1] = {"housing",hous} else out[#out+1] = {"housing",hous}; out[#out+1] = {"lens",lens} end
  return out end
local function steam(n, k) return fx(function() for i=0,2 do local t = (n+i/3)%1; ball(27-t*3+sin(t*5+i)*1,15-t*9,(1+t*1.6)*(k or 1),(0.9+t*1.4)*(k or 1),GREY,1+floor(t*2.6)) end end) end
CR.turret = {base={yaw=0}, at={36,26}, chip=IRON, ranged=true, aura=function(n) return steam(n) end, idle=function(p,s,ph) return {shake=(s>0.4 and s<0.6) and 0.3 or 0} end,
  key={{rec=0},{rec=-1},{rec=-1.4},{rec=5},{rec=3},{rec=1}}, step=function(p,t) return {shake=sin(t*2)*0.4} end, hurt={shake=-1.4,rec=3},
  down={{b=3,tilt=1,shake=0.6},{b=8,tilt=3,off=true,shake=-0.6},{b=13,tilt=5,off=true},{b=14,tilt=5.4,off=true}}, downfx=function(i) return steam(i*0.3,1.7) end,
  fx=function(n) return fx(function() local q = {49,19}; if n==1 then burst(q,10,FLAME,1); bar({50,19},{78,18.6},0.8,0.45,0.05,FLAME,{k=-1}) elseif n<4 then for i=0,4 do local z = hash(i,3); ball(q[1]+i*2.4+n*1.4,q[2]-z*3-n*1.4,(2.8-i*0.2)/(n*0.5),(2.4-i*0.2)/(n*0.5),GREY,i%2+(n>2 and 1 or 0)) end end end) end,
  extra=function(add, tag, base) for i=0,15 do add(P(base,{yaw=i*22.5}),.14) end; tag("turn",16) end}
