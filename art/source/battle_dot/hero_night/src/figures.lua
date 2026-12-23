-- 여섯 명 그리기. 좌표는 night 의 72x64 뼈대, 디테일은 hero.
-- 자세 p: b 몸 낮춤, u 어깨 쏠림, hd 머리 쏠림, w 천 날림, nh/fh 가까운·먼 손, ns/fs 팔꿈치 방향, nf/ff 발, kn/kf 무릎
local sin, cos, rad, floor, sqrt, max, min = math.sin, math.cos, math.rad, math.floor, math.sqrt, math.max, math.min
local pc = app.pixelColor
SKN   = ramp("#E8BC9A","#C99672","#946450","#613E36","#3E2726")
PALE  = ramp("#F8E8E4","#E2C8C6","#B0909A","#76596A","#4A3648")
FAIR  = ramp("#F2D2BE","#D8AE9A","#A87C70","#70504E","#463236")
STEEL = ramp("#EAF0F8","#A9B3C2","#667082","#3A4150","#242833")
LEATH = ramp("#AE7A50","#7F5338","#543526","#342119","#211512")
BOOT  = ramp("#7A5640","#503729","#35241D","#221816","#161011")
GLOVE = ramp("#866046","#5C4333","#3E2C25","#281C19","#1A1312")
FUR   = ramp("#DCD0B6","#A3937A","#6E6252","#443C34","#2A2522")
COAT  = ramp("#667856","#465440","#2E3A2A","#1D241C","#131813")
VEST  = ramp("#875E42","#603F2E","#412A21","#2A1B17","#1B1211")
BLUE  = ramp("#5E7EAE","#3A5586","#253960","#17233C","#0F1728")
TEAL  = ramp("#46908A","#265E5B","#173F3D","#0E2827","#091A1A")
BLACK = ramp("#625B76","#3C364A","#262130","#17131E","#0F0C14")
HABIT = ramp("#524E70","#302C48","#1F1C2E","#130F1C","#0C0A13")
LINEN = ramp("#E4DAC8","#B8AC9A","#837970","#544C48","#352F2F")
GOLD  = ramp("#F2D488","#B98E40","#735324","#402D16","#28190E")
HAIR  = ramp("#F2EFF0","#CFC9CC","#A29AA2","#6C6470","#443E4A")
DRESS = ramp("#645466","#3D3040","#28202B","#181119","#0F0A10")
SHAWL = ramp("#CC3042","#921828","#5E0D1C","#360812","#20050B")
BLOOD = ramp("#F04450","#B81826","#7C0E1A","#4C0812","#2C050A")
WOOD  = ramp("#A8744A","#6E4830","#482E20","#2C1C15","#1B110E")
local STR = hex("#A8A498")

function polar(p, a, r) return {p[1]+cos(rad(a))*r, p[2]-sin(rad(a))*r} end
function mid(a, b, t) return {a[1]+(b[1]-a[1])*t, a[2]+(b[2]-a[2])*t} end
function dir(a, b) return math.deg(math.atan(-(b[2]-a[2]), b[1]-a[1])) end
local function bar(a, b, w0, w1, w2, rp, o) ribbon(a, mid(a,b,0.33), mid(a,b,0.67), b, w0, w1, w2, rp, o) end
local function brush(fn) clear(); fn(); local im = resolve(); clear(); return im end
local function native(im, a, b, c)
  a, b = tp(a), tp(b); local n = max(math.abs(b[1]-a[1]), math.abs(b[2]-a[2]), 1)
  for i=0,floor(n+0.5) do local x, y = floor(a[1]+(b[1]-a[1])*i/n+0.5), floor(a[2]+(b[2]-a[2])*i/n+0.5)
    if x>=0 and y>=0 and x<W and y<H then im:drawPixel(x,y,c) end end
end
local function stamp(im, q, rs, lg) q = tp(q); rows(im, floor(q[1]+0.5), floor(q[2]+0.5), rs, lg) end
local BK = {M=STEEL[1], m=STEEL[3], o=hex("#1A1214")}
local FL = {F=FUR[1], f=FUR[3], w=LEATH[3]}

-- 옷 주름: 면 위에 얹는 어두운 골 + 옆 밝은 결
local function fold(a, m, b, rp, w, soft) w = w or 0.55
  ribbon(a, m, m, b, w*0.5, w, w*0.7, rp, {clip=true, k=2})
  if not soft then ribbon({a[1]-w*1.3,a[2]},{m[1]-w*1.3,m[2]},{m[1]-w*1.3,m[2]},{b[1]-w*1.3,b[2]}, 0.1, w*0.6, 0.15, rp, {clip=true, k=-1}) end
end
-- 해진 끝단
local function rag(a, b, n, amp, seed)
  local r = {}
  for i=0,n*2 do local t = i/(n*2); local q = mid(a,b,t)
    r[#r+1] = {q[1], q[2] + ((i%2==0) and 0 or -amp*(0.55+((i*7+seed*3)%5)*0.16)) + ((i*3+seed)%4)*0.25} end
  return r
end
local function join(...) local r = {}; for _, l in ipairs{...} do for _, q in ipairs(l) do r[#r+1] = q end end; return r end

local function elbow(s, h, a, b, sign)
  local dx, dy = h[1]-s[1], h[2]-s[2]; local d = max(0.1, sqrt(dx*dx+dy*dy)); local dd = min(d, a+b-0.1)
  local k = (a*a-b*b+dd*dd)/(2*dd); local hh = sqrt(max(0, a*a-k*k))
  return {s[1]+dx/d*k-dy/d*hh*sign, s[2]+dy/d*k+dx/d*hh*sign}
end
-- 핏자국: 옷 명암이 비치게
local function hash(a, b) local v = sin(a*12.9898+b*78.233)*43758.5453; return v-floor(v) end
local function stain(im, q, r, seed)
  q = tp(q); local qx, qy = floor(q[1]+0.5), floor(q[2]+0.5)
  local function tint(x, y, k)
    if x<0 or y<0 or x>=W or y>=H then return end
    local c = im:getPixel(x,y); if pc.rgbaA(c)==0 then return end
    local L = (pc.rgbaR(c)*3+pc.rgbaG(c)*6+pc.rgbaB(c))/2550; L = (0.5+L*0.6)*k
    im:drawPixel(x,y,pc.rgba(floor(min(190,190*L)),floor(20*L),floor(30*L),255))
  end
  local low
  for j=1,4 do local cx, cy = (hash(seed,j)-0.5)*r*2.6, (hash(j,seed)-0.5)*r*1.8; local rr = r*(0.32+0.38*hash(seed+j,2))
    if not low or cy+rr>low[2] then low = {cx,cy+rr} end
    for y=floor(cy-rr),floor(cy+rr+1) do for x=floor(cx-rr),floor(cx+rr+1) do local d=sqrt((x-cx)^2+(y-cy)^2)
      if d<=rr then tint(qx+x,qy+y,d>rr*0.7 and 0.72 or 1) end end end end
  for y=0,floor(r*(1+hash(seed,9)*1.6)) do tint(floor(qx+low[1]+0.5), floor(qy+low[2]+y), 0.82) end
end

local function legs(p, pants, boot, cuff, knee)
  local b, x = p.b or 0, p.hx or 0
  local nf, ff = p.nf or {24,58}, p.ff or {40,58}
  local function leg(h, f, k, kk)
    k = k or elbow(h, f, 10.5, 10.5, -1)
    return brush(function()
      bar(h, k, 3.5, 3.4, 2.6, pants, {k=kk}); bar(k, mid(k,f,0.6), 2.6, 2.4, 2.0, pants, {k=kk})
      fold({k[1]-2.2,k[2]-1.6},{k[1],k[2]-0.4},{k[1]+2.2,k[2]-1.4}, pants, 0.35, true)
      fold({h[1]+0.5,h[2]+2},mid(h,k,0.5),{k[1]-1,k[2]-2}, pants, 0.4, true)
      local t = mid(k, f, 0.3); local a = dir(t, f)
      bar(t, {f[1],f[2]-0.6}, 2.75, 2.35, 2.0, boot, {k=kk})
      ribbon({f[1]-1.3,f[2]-0.3},{f[1]+0.6,f[2]-0.8},{f[1]+2.4,f[2]-0.2},{f[1]+4.4,f[2]+0.8}, 1.8, 1.8, 0.9, boot, {k=kk})
      bar({f[1]-2.6,f[2]+1.7},{f[1]+4.8,f[2]+1.7}, 0.4, 0.4, 0.35, boot, {k=3})
      bar(polar(t,a+90,2.8), polar(t,a-90,2.8), 0.75, 0.85, 0.75, cuff, {k=kk})
      for i=1,2 do local q = mid(t,f,0.28*i+0.05); bar(polar(q,a+90,2.3), polar(q,a-90,2.3), 0.32,0.34,0.32, boot, {clip=true,k=(i==1) and 2 or -1}) end
      if knee then ball(k[1]+0.4,k[2]+0.2,2.2,2.4,knee,kk); bar({k[1]-1.6,k[2]+0.4},{k[1]+2.4,k[2]+0.4},0.3,0.3,0.3,knee,{clip=true,k=2}) end
    end)
  end
  return leg({34+x,39+b}, ff, p.kf, 1), leg({29+x,39+b}, nf, p.kn, 0)
end
local function arm(s, h, sign, up, low, hand, o)
  o = o or {}
  local e = o.e or elbow(s, h, 8, 8, sign or -1); local a, w = dir(e, h), o.w or 1
  return brush(function()
    bar(s, e, 2.7*w, 2.5*w, 2.0*w, up, {k=o.k})
    local z = dir(s,e)
    fold(polar(mid(s,e,0.5),z+90,1.4), mid(s,e,0.6), polar(mid(s,e,0.75),z-90,1.2), up, 0.32, true)
    bar(e, h, 2.0*w, 1.9*w, 1.4, up, {k=o.k})
    fold(polar(e,z+90,1.6), e, polar(e,z-90,1.6), up, 0.35, true)
    local c0, c1 = mid(e,h,0.3), mid(e,h,0.9)
    bar(c0, c1, 2.0*w, 1.75*w, 1.4*w, low, {k=o.k})
    bar(polar(c0,a+90,1.9*w), polar(c0,a-90,1.9*w), 0.4,0.45,0.4, low, {k=(o.k or 0)-1})
    for i=1,2 do local q = mid(c0,c1,i*0.36); bar(polar(q,a+90,1.6), polar(q,a-90,1.6), 0.28,0.28,0.28, low, {clip=true,k=2}) end
    if not o.nohand then
      ball(h[1],h[2],1.65,1.6,hand,o.k); for i=0,1 do local q = polar(polar(h,a,0.9),a+90,0.7-i*1.3); dot(q[1],q[2],0.32,hand,2) end
      if o.open then for i=-1,1 do local f=a+i*18; bar(polar(h,f,1),polar(h,f,3.2),0.55,0.5,0.35,hand,{k=i<0 and 1 or 0}) end end
    end
  end), e
end
local function claw(s, h, sign, fa, spread, k)
  local im0, e = arm(s, h, sign, DRESS, DRESS, PALE, {k=k, nohand=true, w=0.92})
  local a = dir(e, h)
  local im = brush(function()
    for i=-2,2 do local q=polar(polar(h,a,-1.6),a+90,i*0.6); bar(q, polar(polar(h,a,0.8),a+90,i*0.95), 0.5,0.6,0.4, DRESS, {k=(i%2==0) and -1 or 2}) end
    local pm = polar(h, fa, 1.2); bar(h, polar(pm,fa,1), 1.0, 1.35, 1.1, PALE)
    for i=-2,2 do local f=fa+i*spread; local L=(math.abs(i)==2) and 3.6 or 5; local m=polar(polar(pm,f,L*0.5),f+90,0.6); local t=polar(pm,f-5,L)
      ribbon(polar(pm,f,0.6),m,m,t,0.6,0.52,0.36,PALE,{k=i<0 and 1 or 0}); bar(polar(pm,f-4,L*0.82),polar(t,f-20,1.7),0.52,0.42,0.1,BLOOD,{k=-1}) end
  end)
  im0:drawImage(im); return im0
end

local function sword(h, a, len)
  return brush(function()
    bar(polar(h,a,-4),polar(h,a,2),0.65,0.65,0.65,LEATH); local q=polar(h,a,-4.8); dot(q[1],q[2],1.05,STEEL)
    local g, t = polar(h,a,3), polar(h,a,len)
    bar(g,t,1.45,1.5,0.1,STEEL,{k=1}); bar(g,t,1.45,1.5,0.1,STEEL,{off=-0.5,thin=0.42,k=-1}); bar(g,polar(h,a,len-7),1.4,1.4,1,STEEL,{off=0.05,thin=0.16,k=2})
    bar(polar(g,a+90,3.5),polar(g,a-90,3.5),0.5,0.75,0.5,STEEL,{k=0})
    for i=0,5 do local z=polar(h,a,len*(0.42+i*0.095)); ribbon(z,z,polar(z,a-90,0.7),polar(polar(z,a-90,0.6),a,2),0.7,0.55,0.15,BLOOD,{clip=true,k=i%2}) end
  end)
end
local function dagger(h, a, curve)
  return brush(function()
    bar(polar(h,a,-2.6),polar(h,a,1),0.6,0.6,0.6,LEATH); bar(polar(polar(h,a,1.6),a+90,1.7),polar(polar(h,a,1.6),a-90,1.7),0.4,0.55,0.4,STEEL)
    local A,B,C,D = polar(h,a,1.6), polar(polar(h,a,6),a+90,curve*0.6), polar(polar(h,a,10),a+90,curve*0.7), polar(polar(h,a,15.5),a+90,-curve*0.5)
    ribbon(A,B,C,D,1.05,1.3,0.12,STEEL,{k=1}); ribbon(A,B,C,D,1.05,1.3,0.12,STEEL,{off=-0.45,thin=0.45,k=-1})
    for i=0,3 do local q=polar(h,a,8+i*1.7); bar(q,polar(polar(q,a,1.2),a-90,0.4),0.55,0.5,0.15,BLOOD,{clip=true,k=i%2}) end
  end)
end
local function bow(h, a, half, pull)
  local bend = pull and 7 or 4
  local U, D = polar(polar(h,a+90,half*(pull and 0.92 or 1)),a,-bend), polar(polar(h,a-90,half*(pull and 0.92 or 1)),a,-bend)
  local im = brush(function() for s=1,-1,-2 do local t = s==1 and U or D
      ribbon(h, polar(polar(h,a+90*s,half*0.4),a,1.2), polar(polar(h,a+90*s,half*0.76),a,-bend*0.25), t, 0.85,0.8,0.4, WOOD, {k=s==1 and 0 or 1})
      bar(t, polar(t,a+50*s,1.5), 0.42,0.42,0.2, WOOD, {k=-1}) end
    bar(polar(h,a+90,1.9),polar(h,a-90,1.9),1.0,1.05,1.0,LEATH) end)
  local m = pull or mid(U,D,0.5); native(im,U,m,STR); native(im,m,D,STR); return im
end
local function arrow(im, t, h) local a = dir(t,h); native(im, t, polar(h,a,4), hex("#A08A6C"))
  im:drawImage(brush(function() bar(polar(h,a,3.4),polar(h,a,6.6),1.0,0.6,0.05,STEEL,{k=-1}); for s=-1,1,2 do bar(polar(t,a+90*s,0.8),polar(t,a,3.2),0.35,0.4,0.1,FUR,{k=s>0 and 0 or 1}) end end)) end
local function streak(y, x0) local im = Image(W,H,ColorMode.RGB); local Y = floor(tp{0,y}[2]+0.5); x0 = floor(tp{x0,0}[1])
  for x=x0,W-3 do local t=(x-x0)/(W-x0); if t>0.12 or x%2==0 then im:drawPixel(x,Y,hex(t>0.6 and "#EAF0F8" or t>0.3 and "#9FB0C8" or "#56657C")) end; if t>0.55 then im:drawPixel(x,Y+1,hex("#5C6C86")) end end
  rows(im,W-5,Y-1,{"M..","MMM","M.."},{M=STEEL[1]}); return im end

local function belt(L, R, rp, w) ribbon(L,{L[1]*0.6+R[1]*0.4,L[2]*0.6+R[2]*0.4+0.7},{L[1]*0.3+R[1]*0.7,L[2]*0.3+R[2]*0.7+0.7},R,w or 0.85,w or 0.85,w or 0.85,rp) end
local function strap(a, b, rp) bar(a,b,0.8,0.8,0.8,rp,{clip=true}); bar(a,b,0.8,0.8,0.8,rp,{clip=true,off=0.75,thin=0.3,k=2}) end

local function frame(p)
  local b, u = p.b or 0, p.u or 0
  local function S(x, y) local f = max(0,min(1,(38-y)/15)); return {x+u*f, y+b} end
  local function torso(rp, o) mass({S(25,24),S(27.5,21.8),S(31,20.6),S(35,20.8),S(38,22.4),S(39.4,25),S(38,31),S(36.6,36),S(37,41),S(27,41),S(27,36),S(25.6,31)}, rp, o) end
  return b, u, S, torso
end
local function neck(S, rp) return brush(function() bar(S(32.6,17.5),S(32.4,23),1.9,1.9,2.3,rp,{k=1}) end) end
local function head(name, p, y) local q = tp{34+(p.u or 0)+(p.hd or 0), (y or 21)+(p.b or 0)+(p.hy or 0)}; return headart(name, q, p.ha or -(p.u or 0)*1.6-(p.hd or 0)*2, p, p.ph or 0, (p.w or 0)*0.14) end

FIG = {}
---------------------------------------------------------------- 브람
function FIG.bram(p)
  local b, u, S, torso = frame(p); local w, sk = p.w or 0, p.sk or 0
  local lf, ln = legs(p, ramp("#5A524E","#403938","#2B2625","#1B1818","#121011"), BOOT, FUR)
  local q = brush(function() bar(S(20.6,16),S(26.5,31),2.2,2.3,2.0,LEATH); for i=0,2 do local z=mid(S(20.6,16),S(26.5,31),0.04+i*0.3); bar({z[1]-2,z[2]+0.8},{z[1]+2,z[2]-0.8},0.35,0.4,0.35,LEATH,{k=i==0 and -1 or 2}) end end)
  for i=0,2 do stamp(q,S(17+i*1.7,11.4-(i%2)),{"F.F","FFF","fFf",".f.",".w.",".w."},FL) end
  local back = brush(function() mass(join({S(25,30),S(38,34),{40,46+b}}, rag({41-w,52+b},{17-w*1.4,53+b},5,2.4,2), {{21-w*0.5,43+b}}), COAT, {k=2}) end)
  local c = brush(function()
    mass(join({{26,36+b},{38,36+b},{40.5,45+b}}, rag({43+sk,52+b*0.3},{37.5+sk,52.5+b*0.3},2,1.8,1), {{34,42+b},{32,43+b}}, rag({28.5+sk,53.5+b*0.3},{20+sk,53+b*0.3},3,2,4), {{23,45+b}}), COAT)
    fold({28,39+b},{26,46+b},{24.5+sk,52+b*0.3},COAT); fold({36.5,39+b},{38,45+b},{40+sk,51+b*0.3},COAT)
    torso(COAT); mass({S(30,21.5),S(35,21.5),S(36,29),S(35.6,37),S(29,37),S(29,29)}, VEST)
    fold(S(30,22),S(28.8,29),S(29.2,36),COAT,0.5); fold(S(35.2,22),S(36.4,29),S(35.6,36),COAT,0.5,true); fold(S(32.6,23),S(32.6,30),S(32.4,36),VEST,0.3,true)
    strap(S(25.6,24),S(37.4,36),LEATH); strap(S(38.6,24),S(27.4,35),LEATH); belt(S(26.4,37),S(37.6,37),LEATH,1); belt(S(25.8,39.8),S(38,39.4),VEST,0.7) end)
  stamp(c,S(31,29),{"MMm","M.m","mmm"},BK); stamp(c,S(31,36),{"MMMm","M..m","mmmm"},BK)
  stain(c,S(34.5,33),2,1); stain(c,{26,47+b},2.2,3); stain(c,{40,47+b},1.6,5)
  local tr = brush(function() bar(S(25,39),{22.6,42+b},0.5,0.5,0.4,GOLD,{k=1}) end)
  stamp(tr,{18.4,41+b},{"...x.x.x...",".x.MMMMM.x.","..MMoooMM..","xMMo.x.oMMx",".Mo.xrx.oM.","xMoxrMrxoMx",".Mo.xrx.oM.","xMMo.x.oMMx","..mMoooMm..",".x.mmmmm.x.","...x.x.x..."},{M=STEEL[2],m=STEEL[3],x=STEEL[1],o=STEEL[5],r=BLOOD[3]})
  local bw = bow(p.fh, p.ba or 0, 14, p.pull); if p.arrow then arrow(bw, p.nh, p.fh) end
  local af = arm(S(37.6,25), p.fh, p.fs or 1, COAT, LEATH, GLOVE, {k=1})
  local f = brush(function() for r=0,1 do for i=0,10 do local t=i/10; local x=23+19*t; local y=21.4+math.abs(t-0.5)*5+r*2; local o=(t-0.5)*4
      ribbon(S(32+(x-32)*0.6,y-1.6),S(x,y-1),S(x+o*0.4,y+0.8),S(x+o*0.7,y+2.6+((i*7)%3)*0.7),1.1,1.35,0.12,FUR,{k=((i+r)%3==1 and 1 or 0)+(t>0.66 and 1 or 0)}) end end end)
  local an = arm(S(26.4,26), p.nh, p.ns or -1, COAT, LEATH, GLOVE, {e=p.ne})
  return {{"cloth_back",back},{"quiver",q},{"leg_far",lf},{"leg_near",ln},{"coat",c},{"trap",tr},{"bow",bw},{"arm_far",af},{"neck",neck(S,SKN)},{"fur",f},{"head",head("bram",p)},{"arm_near",an}}, p.shot and streak(p.fh[2],p.fh[1]+4)
end
---------------------------------------------------------------- 브란
function FIG.bran(p)
  local b, u, S, torso = frame(p); local w, sk = p.w or 0, p.sk or 0
  local lf, ln = legs(p, ramp("#5E544C","#433B38","#2D2726","#1B1818","#121011"), BOOT, STEEL, STEEL)
  local cp = brush(function() mass(join({S(26,22.5),S(37,23),{37,38+b}}, rag({33-w*0.6,50+b},{14-w*2,49+b-w*0.5},5,2.6,3), {S(20-w*0.6,34)}), BLUE, {k=1,ph=p.ph})
    fold(S(25,27),{22-w,38+b},{17-w*2,48+b},BLUE,0.6); fold(S(27,30),{26-w*0.8,41+b},{23-w*1.5,49+b},BLUE,0.6); fold(S(23.6,29),{18-w,38+b},{14.6-w*2,45+b},BLUE,0.5,true) end)
  local sc = brush(function() local a,d={28,39+b},{14.5,49.5+b}; bar(a,d,1.25,1.2,1.0,LEATH); bar(mid(a,d,0.88),d,1.15,1.1,0.5,STEEL); bar(mid(a,d,0.3),mid(a,d,0.36),1.4,1.4,1.4,STEEL,{k=1}) end)
  local c = brush(function()
    mass(join({{26,36+b},{38,36+b},{41.5,45+b}}, rag({43+sk,50.5+b*0.4},{37.5+sk,51+b*0.4},2,1.7,2), {{34,42+b},{32,43+b}}, rag({28.5+sk,52+b*0.4},{20+sk,51+b*0.4},3,1.8,1), {{23,45+b}}), BLUE)
    fold({28,39+b},{26,45+b},{24+sk,50+b*0.4},BLUE); fold({37,39+b},{38.6,45+b},{40.4+sk,49.6+b*0.4},BLUE)
    torso(BLUE); mass({S(29,24),S(36,24),S(36.4,30),S(36,37),S(28.6,37),S(28.4,30)}, VEST) end)
  local function mail(x0,y0,x1,y1) local A,B=tp(S(x0,y0)),tp(S(x1,y1)); for y=floor(A[2]),floor(B[2]) do for x=floor(A[1]),floor(B[1]) do if pc.rgbaA(c:getPixel(x,y))>0 then local d=(x-A[1])/(B[1]-A[1])>0.62; c:drawPixel(x,y,((x+y)%2==0) and STEEL[d and 3 or 2] or STEEL[d and 5 or 4]) end end end end
  mail(28.6,21,36.4,24.6); mail(29,41,36.4,46)
  c:drawImage(brush(function() bar(S(27,24),S(37,35.4),0.8,0.8,0.8,LEATH); belt(S(26.4,37),S(37.6,37),LEATH,1); belt(S(26,39.8),S(38,39.4),VEST,0.7) end))
  stamp(c,S(31,29),{"MMm","M.m","mmm"},BK); stamp(c,S(31,36),{"MMMm","M..m","mmmm"},BK); stain(c,S(34,31.5),1.8,2); stain(c,{38.6,46+b},2,6); stain(c,{25,45+b},1.8,4)
  local af = arm(S(38.4,26), p.fh, p.fs or 1, STEEL, LEATH, GLOVE, {k=1})
  local an = arm(S(26,26), p.nh, p.ns or -1, STEEL, LEATH, GLOVE)
  local pd = brush(function() for _, z in ipairs{{25,1,0},{39,0.78,1}} do for i=2,0,-1 do local q=S(z[1]+(z[1]<32 and -0.55 or 0.45)*i,24+i*2.1); ball(q[1],q[2],(3.8-i*0.3)*z[2],2.6*z[2],STEEL,z[3])
      ribbon({q[1]-3.1*z[2],q[2]+1.2},{q[1]-1.2,q[2]+2.4*z[2]},{q[1]+1.2,q[2]+2.4*z[2]},{q[1]+3.1*z[2],q[2]+1.1},0.3,0.34,0.3,STEEL,{k=2}) end end end)
  stain(pd,S(24,23.6),1.7,2)
  return {{"cape",cp},{"scabbard",sc},{"leg_far",lf},{"leg_near",ln},{"arm_far",af},{"coat",c},{"neck",neck(S,SKN)},{"head",head("bran",p)},{"sword",sword(p.nh,p.sa,31)},{"arm_near",an},{"pauldron",pd}}
end
---------------------------------------------------------------- 세라
function FIG.sera(p)
  local b, u, S, torso = frame(p); local w = p.w or 0
  local lf, ln = legs(p, ramp("#787058","#544D3E","#38332B","#22201D","#161413"), LEATH, VEST)
  local ck = brush(function() mass(join({S(25,22),S(37,22),{38,36+b},{35,47+b}}, rag({30-w*0.5,50+b},{12.5-w*2,54+b-w*0.6},6,2.8,2), {{17-w,42+b},S(21,30)}), TEAL, {ph=p.ph})
    fold(S(24,27),{21-w,40+b},{16-w*1.8,52+b},TEAL,0.65); fold(S(26,29),{25.6-w*0.7,41+b},{22.6-w*1.2,52+b},TEAL,0.6); fold(S(22,30),{17.6-w,41+b},{13.6-w*2,51+b},TEAL,0.45,true); fold({30,40+b},{29-w*0.5,45+b},{27.6-w*0.7,50+b},TEAL,0.5,true) end)
  stain(ck,{19-w,48+b},2,5)
  local c = brush(function()
    mass(join({{26.6,37+b},{37.4,37+b}}, rag({39,45+b},{25,45.6+b},4,2,1)), VEST); torso(LEATH)
    fold(S(27.6,26),S(29.6,29.4),S(32.4,28.6),LEATH,0.4,true); fold(S(33,28.6),S(35.4,29.4),S(37.6,26.6),LEATH,0.4,true); fold(S(28.6,31),S(28.8,34),S(28.4,37),LEATH,0.35); fold(S(35.4,31),S(35.2,34),S(35.4,37),LEATH,0.35,true)
    strap(S(26.6,24),S(37,34),VEST); belt(S(26.4,37),S(37.6,37),VEST,1); belt(S(25.8,39.6),S(38,39),LEATH,0.7) end)
  for i=0,3 do stamp(c,S(31.6,29+i*1.9),{"o.o",".o."},{o=LEATH[5]}) end
  stamp(c,S(32,36),{"MMMm","M..m","mmmm"},BK); stain(c,S(35,30.5),1.7,2)
  local q = brush(function() bar(S(26,37.6),{17.6,46.5+b},2.0,2.0,1.7,LEATH); local z=mid(S(26,37.6),{17.6,46.5+b},0.1); bar({z[1]-1.2,z[2]-1.7},{z[1]+1.4,z[2]+1.5},0.45,0.5,0.45,LEATH,{k=-1}) end)
  for i=0,2 do stamp(q,{25+i*1.4,31.4+b+(i%2)},{"F.F","FFf","fF.",".w.",".w."},FL) end
  local bw = bow(p.fh, p.ba or 0, 17.5, p.pull); if p.arrow then arrow(bw, p.nh, p.fh) end
  local af = arm(S(37.6,25), p.fh, p.fs or 1, LINEN, LEATH, FAIR, {k=1,w=0.9})
  local cf = brush(function() mass({S(22.4,27.5),S(24.6,22.6),S(28.6,19.6),S(35.4,19.6),S(39.4,22.6),S(41,27),S(37.6,26.4),S(34.6,24.4),S(31,26.6),S(27,28.4),S(24.4,31.4),S(23.6,28.8)}, TEAL)
    fold(S(29,20.6),S(26.6,24),S(25,29),TEAL,0.45); fold(S(30.4,21.4),S(29.4,24),S(28.4,27),TEAL,0.4,true); fold(S(35.4,20.6),S(37.4,22.6),S(38.6,26),TEAL,0.4,true) end)
  stamp(cf,S(33.2,23),{"Yy","yg"},{Y=GOLD[1],y=GOLD[2],g=GOLD[3]})
  local an = arm(S(26.6,26), p.nh, p.ns or -1, LINEN, LEATH, FAIR, {w=0.9,e=p.ne})
  return {{"cloak_back",ck},{"leg_far",lf},{"leg_near",ln},{"torso",c},{"quiver",q},{"bow",bw},{"arm_far",af},{"neck",neck(S,FAIR)},{"cloak_front",cf},{"head",head("sera",p)},{"arm_near",an}}, p.shot and streak(p.fh[2],p.fh[1]+4)
end
---------------------------------------------------------------- 카스
function FIG.kas(p)
  local b, u, S, torso = frame(p); local w = p.w or 0
  local lf, ln = legs(p, ramp("#524C60","#363142","#24202E","#16131C","#0E0C12"), ramp("#5E4C42","#40322D","#2A201E","#1A1415","#110D0E"), VEST)
  local t = brush(function() mass(join({S(26,30),{37,36+b},{37,43+b},{32,45+b}}, rag({27-w*0.5,49+b},{12-w*2.2,53+b-w*0.8},5,2.8,1), {{18-w,43+b}}), BLACK, {k=1,ph=p.ph})
    fold({26,38+b},{22-w,45+b},{16-w*1.8,51+b},BLACK,0.6); fold({29,40+b},{27-w*0.5,45+b},{23-w,50+b},BLACK,0.5) end)
  local c = brush(function() mass(join({{26.6,36+b},{37.4,36+b}}, rag({39.4,44+b},{24.4,44.6+b},4,2,3)), BLACK, {k=1}); torso(BLACK)
    fold(S(28,27),S(29,31),S(28.4,36),BLACK,0.4); fold(S(36,27),S(35.4,31),S(35.4,36),BLACK,0.4,true)
    strap(S(26.4,24),S(37,35.6),LEATH); strap(S(38,24.4),S(27.4,34.6),LEATH); belt(S(26.4,37),S(37.6,37),LEATH,1); belt(S(25.8,39.6),S(38,39.2),VEST,0.7) end)
  for i=0,2 do stamp(c,S(32.6+i*1.9,27.6+i*1.4),{"m","M","M","M","m"},BK) end
  stamp(c,S(31,36),{"MMMm","M..m","mmmm"},BK); stain(c,S(29.6,30),1.8,4); stain(c,{35,41+b},1.7,3)
  local pp = brush(function() ribbon({21.4,41.6+b},{23,41+b},{25,41+b},{26.6,41.6+b},2.1,2.2,2.1,LEATH); bar({21,40.6+b},{27,40.6+b},0.35,0.4,0.35,LEATH,{k=2}) end); stamp(pp,{20.6,37.6+b},{"ZZZZZZZ.","zZZZZZZZ"},{Z=LINEN[1],z=LINEN[3]}); stamp(pp,{23.4,40.8+b},{"Mm"},BK)
  local af = arm(S(38,25.4), p.fh, p.fs or 1, BLACK, LEATH, GLOVE, {k=1}); local bf = dagger(p.fh, p.fa, 1.6)
  local sc = brush(function() for i=0,2 do ribbon(S(25.4+i*0.8,20.4+i*1.8),S(29,24+i*1.7),S(35,24+i*1.5),S(39.4-i*0.8,20.6+i*1.7),1.1,1.35,0.9,BLACK,{k=(i%2==0) and 0 or 1}) end end)
  local an = arm(S(26,26), p.nh, p.ns or -1, BLACK, LEATH, GLOVE)
  return {{"tail",t},{"arm_far",af},{"dagger_far",bf},{"leg_far",lf},{"leg_near",ln},{"torso",c},{"pouch",pp},{"scarf",sc},{"head",head("kas",p,20.6)},{"dagger_near",dagger(p.nh,p.na,-1.6)},{"arm_near",an}}
end
---------------------------------------------------------------- 엘린
local CEN = {"....Y....","...YYg...","...yyg...","..YyggG..",".YyRyRgG.","YYyyyyggG","yRyRyRyRG","YyyyyyggG",".gRgRgGG.","..gyygG..","...ggG...","...Yyg..."}
function FIG.elin(p)
  local b, u, S, torso = frame(p); local w, sk = p.w or 0, p.sk or 0
  local vb = brush(function() mass(join({S(27,13),S(37,13),S(39.6,25),{36,35+b}}, rag({30-w*0.4,40+b},{17-w*1.6,43+b-w*0.4},4,2.4,2), {S(21-w*0.5,28)}), HABIT, {ph=p.ph})
    fold(S(26,20),{23-w*0.6,31+b},{19.6-w*1.4,41+b},HABIT,0.55); fold(S(27,24),{26-w*0.4,33+b},{24-w,40+b},HABIT,0.5) end)
  local d = brush(function()
    mass(join({{27,36+b},{37,36+b},{40.4,46+b}}, rag({44+sk,61},{20+sk,61},8,1.6,3), {{23.6,46+b}}), HABIT, {ph=p.ph}); torso(HABIT)
    fold({28,40+b},{25.6,49+b*0.6},{23.4+sk,60},HABIT,0.6); fold({38,42+b},{40,50+b*0.5},{41+sk,60},HABIT,0.55); fold({26.6,43+b},{24,51+b*0.5},{21.6+sk,59},HABIT,0.45,true)
    mass(join({S(29.4,25),S(35.8,25),S(36.4,31),S(36,37),{37.4,45+b}}, rag({39.6+sk,54.5},{28+sk,55.4},4,1.4,2), {{28,45+b},S(28.4,37),S(28.6,31)}), LINEN)
    fold({31,40+b},{30.4,46+b*0.7},{30.4+sk,54},LINEN,0.45); fold({34.4,40+b},{35,46+b*0.7},{36+sk,54},LINEN,0.45); fold(S(32.4,28),S(32.2,32),S(32,36),LINEN,0.35,true)
    belt(S(26.6,36.8),S(37.4,36.8),LEATH,1) end)
  stain(d,{33,43+b},2.6,1); stain(d,{35.6,49+b*0.5},2.2,4); stain(d,{29.6,50},1.8,7); stain(d,S(34.4,31),1.5,3)
  for i=0,2 do stamp(d,S(26.6+i*2,37.6),{"ll","vv","rr","rr"},{l=LEATH[1],v=hex("#8AA6A6"),r=hex(({"#8E1A26","#B07830","#4E7A68"})[i+1])}) end
  stamp(d,S(31.4,35.8),{"YYYy","Y..y","yyyy"},{Y=GOLD[1],y=GOLD[3]})
  local cl = brush(function() mass({S(24.8,25),S(27,21.4),S(31,19.4),S(35,19.4),S(38.4,21.4),S(40,24.8),S(37,27.2),S(33,28.4),S(28.6,27.6)}, LINEN); fold(S(29,21),S(27.6,24),S(27.4,26.6),LINEN,0.35,true); fold(S(35.6,21),S(36.8,23.6),S(36.6,26.4),LINEN,0.35,true) end)
  stamp(cl,S(31.8,23),{"..Y..","..Y..","YYyYy","..y..","..y..","..g.."},{Y=GOLD[1],y=GOLD[2],g=GOLD[3]}); stain(cl,S(28.6,24.6),1.4,3)
  local af = arm(S(37.8,25.4), p.fh, p.fs or 1, HABIT, LINEN, FAIR, {k=1})
  local e = polar(p.fh, p.ca, p.cl or 12); local ce = Image(W,H,ColorMode.RGB); local n = polar({0,0}, p.ca+90, 1.5)
  for s=-1,1 do native(ce, p.fh, {e[1]+n[1]*s,e[2]+n[2]*s}, s==0 and GOLD[2] or STEEL[3]) end
  stamp(ce,{e[1]-3,e[2]-1},CEN,{Y=GOLD[1],y=GOLD[2],g=GOLD[3],G=GOLD[4],R=hex(p.fx and "#FFD060" or "#E87028")})
  local sm = Image(W,H,ColorMode.RGB); local z = tp(e)
  for i=0,22 do local t=i/22; local x,y=floor(z[1]+4+sin((p.ph or 0)+i*0.36)*(0.6+t*2.6)-w*t*3+0.5),floor(z[2]-3-i); if i%6~=5 and x>=0 and x<W and y>=0 and y<H then sm:drawPixel(x,y,hex(t<0.35 and "#8E8AA6" or t<0.7 and "#686482" or "#4A4660")) end end
  local an = arm(S(26.2,26), p.nh, p.ns or -1, HABIT, LINEN, FAIR, {open=true})
  return {{"veil_back",vb},{"dress",d},{"collar",cl},{"arm_far",af},{"head",head("elin",p,21.4)},{"censer",ce},{"arm_near",an}}, nil, sm
end
---------------------------------------------------------------- 미라벨 (얼굴은 일러스트에서)
local MA
local MHEAD = {{270,70},{620,70},{620,420},{520,425},{520,560},{480,560},{470,500},{455,425},{370,425},{360,500},{300,560},{280,540},{290,470},{270,420}}
function FIG.mirabel(p)
  if not MA then MA = loadart(SRC.."../../../mirabel_reference.jpg"); cut(MA, {{name="head",poly=MHEAD,when=function(x,y,r,g,b) return y<425 or ((r+g+b)/3>120 and r-b<30) end},{name="body"}}) end
  local b, u, S, torso = frame(p); local w, sk, ph = p.w or 0, p.sk or 0, p.ph or 0
  local hx, hy = 34+u+(p.hd or 0), 21+b+(p.hy or 0)
  local hb = brush(function()
    -- night 처럼 한 덩어리로 흘러내리고 끝만 갈라지는 머리. 결은 몇 줄만
    local v = function(i) return sin(ph+i*0.9)*0.5 end
    mass({{hx+3,hy-11},{hx-7,hy-9},{hx-11,hy-2},{hx-13-w*0.4,hy+6},{16-w*1.1,34+b},{12-w*1.7+v(0),41+b-w*0.4},{9-w*2.1+v(1),45.5+b-w*1.1},{13.4-w*1.8,45+b-w*0.7},{12.6-w*1.8+v(2),51+b-w},{17.4-w*1.5,47.4+b-w*0.5},{18-w*1.5+v(3),54+b-w*0.7},{21.6-w*1.2,48.6+b-w*0.4},{24-w*1.1+v(4),52+b-w*0.5},{26-w*0.8,44+b},{28-w*0.3,36+b},{hx-2,hy+5},{hx+3,hy-2}}, HAIR, {ph=ph})
    local function lk(x0,y0,x1,y1,x2,y2,x3,y3,wd,k) ribbon({x0,y0},{x1,y1},{x2,y2},{x3,y3},wd*0.5,wd,0.12,HAIR,{k=k,clip=true,soft=true}) end
    lk(hx-6,hy-7, hx-12,hy+4, 21-w,34+b, 14.6-w*1.7+v(2),48+b-w, 0.6,2); lk(hx-5,hy-3, hx-9,hy+8, 25-w*0.7,36+b, 19.4-w*1.4+v(3),50+b-w*0.6, 0.65,2)
    lk(hx-3,hy, hx-6,hy+11, 27-w*0.5,38+b, 24-w*1.1+v(4),49+b-w*0.4, 0.55,2); lk(hx-7,hy-5, hx-13,hy+6, 17-w*1.2,34+b, 11.6-w*1.9+v(1),44+b-w, 0.45,1)
    lk(hx-6,hy-5, hx-11,hy+6, 23-w*0.8,35+b, 17.4-w*1.5+v(3),47+b-w*0.5, 0.7,-1); lk(hx-4,hy-1, hx-7.4,hy+10, 26.4-w*0.6,37+b, 22-w*1.2+v(4),47+b-w*0.4, 0.55,-1)
    -- 가는 결과 끝에서 갈라져 나온 가닥
    for i=0,5 do local t=i/5; lk(hx-7+t*3,hy-8+t*7, hx-12.4+t*5,hy+3+t*5, 16.6+t*9-w*(1.2-t*0.6),33+t*4+b, 11+t*12-w*(2-t)+v(i),43+t*6+b-w*(1-t*0.6), 0.34,(i%2==0) and 2 or 1) end
    for i=0,3 do local x, y = 12+i*4-w*(1.8-i*0.2), 40+i*2.2+b-w*0.4; ribbon({x+2.6,y-6},{x+1,y-2},{x-1.6+v(i),y+3},{x-3+(i%2)*3.4+v(i+1),y+7.4},0.5,0.75,0.1,HAIR,{k=i%2,soft=true}) end end)
  local af = claw(S(37.4,25), p.fh, p.fs or 1, p.fa or 0, 24, 1)
  local d = brush(function()
    mass(join({{27.4,37+b},{36.6,37+b},{40,46+b}}, rag({45+sk,61},{19+sk,61},9,1.7,2), {{23.6,46+b}}), DRESS, {ph=ph})
    for i,z in ipairs{{29,24,21.6},{30.4,27.4,26.4},{32,31.4,31.4},{34,36,37},{35.6,39.4,41.6}} do fold({z[1],39+b},{z[2],49+b*0.5},{z[3]+sk,60},DRESS,0.55,i==5) end
    ribbon({33,40+b},{34.4,47+b*0.6},{35.6+sk*0.5,53},{36.6+sk,60.4},0.15,0.7,1.3,SHAWL,{k=1,clip=true})
    torso(DRESS); mass({S(29.2,21),S(35.8,21),S(35.4,24),S(33,25.8),S(30.2,24.6)}, PALE)
    for i=0,6 do local t=i/6; local x,y=28.6+8*t,23.6+sin(t*3.14)*2.6; bar(S(x-0.4,y-0.4),S(x+0.4,y+0.9),0.5,0.6,0.25,DRESS,{k=(i%2==0) and -1 or 1}) end
    fold(S(29,28),S(29.6,32),S(29,37),DRESS,0.4); fold(S(35.6,28),S(35,32),S(35.4,37),DRESS,0.4,true)
    for i=0,3 do bar(S(31,28.4+i*2),S(33.4,29.2+i*2),0.24,0.3,0.24,SHAWL,{k=0}) end
    belt(S(27,37),S(37,37),SHAWL,0.9); ribbon({31.4,38+b},{30.4,42+b},{31.6-w*0.4,46+b},{29.6-w*0.8+sin(ph)*0.5,51+b},0.6,0.65,0.2,SHAWL) end)
  stain(d,{33,47+b*0.6},2.4,2); stain(d,{27,53},2,5); stamp(d,S(31.6,24.6),{".r.","rRr",".r."},{r=GOLD[2],R=BLOOD[1]})
  local sh = brush(function()
    mass(join({S(23.4,25),S(27.6,21.8),S(27.6,29),{26,38+b}}, rag({23.4-w*0.8,51+b},{15.4-w*1.6,49+b},3,2.2,1), {{19.6-w*0.6,37+b}}), SHAWL, {ph=ph})
    mass(join({S(36,21.8),S(40.6,25),{41.6,36+b}}, rag({45.4-w*0.7,50+b},{40.6-w*0.7,52+b},2,2,3), {{38.6,40+b},S(36.6,29)}), SHAWL, {k=1})
    fold(S(26,25),{23.6-w*0.3,37+b},{20.4-w,49+b},SHAWL,0.55); fold(S(39,26),{40.4,37+b},{42.6-w*0.7,49+b},SHAWL,0.45,true)
    ribbon(S(23.8,26),{20.4-w*0.4,34+b},{19.4-w*0.6,39+b},{16.4-w*1.5,47.6+b},0.32,0.36,0.3,GOLD,{clip=true}); ribbon(S(40,26),{41.2,34+b},{42.4-w*0.3,40+b},{44.6-w*0.7,48.6+b},0.3,0.32,0.3,GOLD,{clip=true,k=1}) end)
  local chin, deg = tp{hx-0.4, hy+0.6}, p.ha or -u*1.6-(p.hd or 0)*2
  local h = piece(Image(W,H,ColorMode.RGB), MA, "head", {430,415}, chin, .073, deg, true, {gam=0.96,con=1.12,sat=1.15,sharp=0.7})
  HEADPAL = HEADPAL or palette({h}, 18); HEADMEMO = HEADMEMO or {}; cluster(h, HEADPAL, HEADMEMO, 1)
  for i, e in ipairs{{468,304},{378,318}} do local q = follow({430,415},chin,.073,deg,true,e); local x,y=floor(q[1]),floor(q[2]); local function P(a,c,z) h:drawPixel(x+a,y+c,hex(z)) end
    for a=-1,1 do P(a,-2,"#3A1020") end
    if p.blink then for a=-1,1 do P(a,0,"#3A1020"); P(a,-1,"#EBD6D6"); P(a,1,"#EBD6D6") end
    else P(-1,-1,"#FFF0F0"); P(0,-1,"#FF7A74"); P(1,-1,"#D81830"); P(-1,0,"#E6C6CA"); P(0,0,"#FF3344"); P(1,0,"#A80E24"); P(0,1,"#7A1022"); P(1,1,"#7A1022") end end
  local m = follow({430,415},chin,.073,deg,true,{424,376}); local x,y=floor(m[1]+0.5),floor(m[2]+0.5)
  for a=-1,2 do h:drawPixel(x+a,y,hex("#7A1826")) end; h:drawPixel(x+1,y+1,hex(p.atk and "#FFFFFF" or "#C01A2A")); h:drawPixel(x+1,y+2,hex("#C01A2A")); if p.atk then h:drawPixel(x-1,y+1,hex("#FFFFFF")); h:drawPixel(x,y+1,hex("#5A0A1A")); h:drawPixel(x,y+2,hex("#5A0A1A")) else h:drawPixel(x+1,y+3,hex("#7C0E1A")) end
  local an = claw(S(26.4,26), p.nh, p.ns or -1, p.na or 0, 24, 0)
  return {{"hair_back",hb},{"arm_far",af},{"dress",d},{"shawl",sh},{"neck",neck(S,PALE)},{"head",h},{"arm_near",an}}
end

-- 참격: 겹친 초승달
function crescent(c, r, a0, a1, th, rp)
  local n = 14
  for j=0,2 do for i=0,n-1 do local t0, t1 = i/n, (i+1)/n
    local w0, w1 = th*sin((t0*0.9+0.05)*3.14)*(1-j*0.3)*0.5, th*sin((t1*0.9+0.05)*3.14)*(1-j*0.3)*0.5
    local A, B = polar(c,a0+(a1-a0)*t0,r-w0-j*0.1), polar(c,a0+(a1-a0)*t1,r-w1-j*0.1)
    local z = rp[3-j]; bar(A,B,max(0.1,w0),max(0.1,(w0+w1)/2),max(0.1,w1),{z,z,z,z,z}) end end
end
