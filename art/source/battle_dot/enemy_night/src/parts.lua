-- 두 발로 서는 적의 공용 부품: 체격 (dim) · 다리 · 팔 · 옷 · 갑옷 · 무기.
-- 옷 좌표는 동료와 같은 몸 틀 (어깨 y21 · 허리 y37 · 골반 y39 · 땅 y58)로 쓰고, S/T 가 체격에 맞게 옮겨 줌
-------------------------------- 색
DSKN = ramp("#D29C78","#A87454","#784E3C","#4C3028","#30201E")
PSKN = ramp("#E2BC9E","#B98E76","#87614F","#573E36","#362726")
RAGC = ramp("#A89878","#7C6E58","#564C40","#38322E","#221F20")
HIDE = ramp("#80604A","#5A4234","#3E2E28","#28201E","#191416")
PANT = ramp("#6C6252","#4C453C","#34302C","#22201F","#161416")
IRNR = ramp("#C4BCB0","#8E8880","#5E5A58","#3C383A","#262428")
RST  = ramp("#A8683C","#7C4628","#54301F","#38211A","#241614")
STUB = ramp("#5E4A3C","#443530","#322726","#241C1D","#181315")
CLOTH= ramp("#A06C58","#74483C","#50312C","#352221","#20171A")
MOSS = ramp("#8A8A58","#62643E","#44462E","#2D2F23","#1C1D19")
MUST = ramp("#CCA84E","#957432","#634A25","#3E2E1D","#261D17")
DARK = ramp("#5C5A66","#403E49","#2C2A34","#1D1C24","#121118")
IVOR = ramp("#EEE4CE","#C4B79E","#8E8270","#5C5249","#393330")
BROWN= ramp("#8C6A4C","#644A38","#46342A","#2E2320","#1C1716")
BONE = ramp("#E2D8BA","#B2A586","#7B705B","#4C453A","#2C2826")
ROT  = ramp("#A9AE8C","#7A8064","#525846","#343931","#212422")
ROTP = ramp("#C2BCAC","#928C80","#666159","#423E3C","#292728")
COPR = ramp("#DE9E6A","#A46842","#6C422E","#422A21","#271B18")
IRON = ramp("#A8AEB8","#747B88","#4E5460","#33373F","#202329")
GREY = ramp("#8A8894","#605E6A","#42404B","#2B2A33","#1A1920")
SILV = ramp("#F6F9FF","#C0CCDC","#7E8BA0","#4A5468","#2C3240")
NUTB = ramp("#9A7250","#6E4C34","#4C3426","#33231C","#201713")
GRYH = ramp("#CEC8C0","#9A948E","#6C6765","#474345","#2C2A2D")
BLKH = ramp("#5A5058","#3C343C","#29242B","#1C181E","#121014")
GING = ramp("#C8824A","#965632","#663824","#43261C","#291914")
FLAME= ramp("#FFF2B8","#FFC24A","#E8762A","#9A3A1C","#4A1C14")
GHST = ramp("#D8F4EC","#8FC4BC","#558884","#335558","#1E3438")
BKR  = {M=STEEL[1], m=STEEL[3], o=hex("#1A1214")}
GBK  = {M=GOLD[1], m=GOLD[2], o=GOLD[4], g=GOLD[3]}
function LGD(t) local r = {}; for k, v in pairs(t) do r[k] = hex(v) end; return r end
function pset(im, X, Y, c) X, Y = floor(X+0.5), floor(Y+0.5); if X>=0 and Y>=0 and X<W and Y<H then im:drawPixel(X,Y,c) end end
function nothing() return Image(W,H,ColorMode.RGB) end

-------------------------------- 체격
function bodyframe(p0, m)
  m = P({tw=1,sy=21,hy=39,hw=1,lw=1,aw=1,al=8,hs=1,hx=0,hdy=0}, m)
  local ky, kh = (m.hy-m.sy)/18, (58-m.hy)/19; local plain = m.hy==39 and m.tw<1.15
  local function hand(q) if not q then return end; local y = q[2]
    if y<21 then y = m.sy+(y-21) elseif y<39 then y = m.sy+(y-21)*ky else y = m.hy+(y-39)*kh end; return {32+(q[1]-32)*m.hw, y} end
  local p = P(p0, {nh=hand(p0.nh), fh=hand(p0.fh)}); if not plain then p.kn, p.kf = nil, nil; p.b = (p.b or 0)*min(1,kh+0.12) end
  if p.two then p.fh = polar(p.nh, p.sa or 0, p.two*min(1,m.hw)) end
  local b, u = p.b or 0, p.u or 0; local c = {p=p, m=m, b=b, u=u, w=p.w or 0, sk=p.sk or 0, ph=p.ph or 0}
  function c.S(x, y) local f = max(0,min(1,(38-y)/15)); return {32+(x-32)*m.tw+u*f, m.sy+(y-21)*ky+b} end
  function c.T(x, y) return {32+(x-32)*m.tw, m.hy+(y-39)*kh+b*max(0,1-(y-39)/19)} end
  return c
end
function headat(name, c) local p, m = c.p, c.m; HSC = m.hs
  return headart(name, tp0{32+2*m.tw+c.u+(p.hd or 0)+m.hx, m.sy+c.b+(p.hy or 0)+m.hdy}, p.ha or -c.u*1.6-(p.hd or 0)*2, p, c.ph, c.w*0.14) end

-------------------------------- 다리. L = {pants, boot, cuff, knee, style = boot/bare/bone/plate}
function legs2(c, L)
  local p, m = c.p, c.m; local len = (58-m.hy)*0.553*(L.len or 1); local w = m.lw
  local function leg(h, f, k, kk) k = k or elbow(h, f, len, len, -1)
    local st = L.style
    return brush(function()
      if st=="bone" then
        bar(h,k,1.0,0.75,0.95,BONE,{k=kk}); ball(k[1],k[2],1.5,1.4,BONE,kk); ball(h[1],h[2],1.6,1.5,BONE,kk)
        bar(k,{f[1],f[2]-0.8},0.95,0.7,0.8,BONE,{k=kk}); bar({k[1]-0.9,k[2]+1},{f[1]-1,f[2]-1},0.35,0.35,0.35,BONE,{k=kk+1})
        ball(f[1],f[2]-0.6,1.3,1.1,BONE,kk); for i=0,2 do bar({f[1]+0.6,f[2]-0.2+i*0.5},{f[1]+4-i*0.8,f[2]+0.5+i*0.5},0.5,0.45,0.35,BONE,{k=kk+i%2}) end; bar({f[1]-1.6,f[2]+1.2},{f[1]+3.4,f[2]+1.4},0.4,0.4,0.3,BONE,{k=3}); return end
      if st=="bare" then
        bar(h,k,3.2*w,3.0*w,1.9*w,L.pants,{k=kk}); bar(k,{f[1],f[2]-0.8},1.9*w,1.7*w,1.15*w,L.pants,{k=kk}); ball(k[1]+0.3,k[2],1.7*w,1.6*w,L.pants,kk-1)
        fold({k[1]-1.2,k[2]+2},mid(k,f,0.5),{f[1]-0.6,f[2]-2.6},L.pants,0.35,true)
        ribbon({f[1]-1.6,f[2]},{f[1]+0.4,f[2]-0.9},{f[1]+2.2,f[2]-0.4},{f[1]+4,f[2]+0.8},1.4,1.5,0.8,L.pants,{k=kk})
        for i=0,2 do bar({f[1]+2.4+i*0.8,f[2]+0.2+i*0.3},{f[1]+4.8+i*0.5,f[2]+1.2},0.42,0.4,0.12,BONE,{k=1}) end; bar({f[1]-1.8,f[2]+1.5},{f[1]+4,f[2]+1.5},0.35,0.4,0.3,L.pants,{k=3}); return end
      local P1 = st=="plate" and (L.metal or IRON) or L.pants
      bar(h,k,3.5*w,3.4*w,2.6*w,P1,{k=kk}); bar(k,mid(k,f,0.6),2.6*w,2.4*w,2.0*w,P1,{k=kk})
      if st=="plate" then for i=1,2 do local q, a = mid(h,k,i*0.3+0.1), dir(h,k); bar(polar(q,a+90,3*w),polar(q,a-90,3*w),0.3,0.34,0.3,P1,{clip=true,k=2}) end
      else fold({k[1]-2.2,k[2]-1.6},{k[1],k[2]-0.4},{k[1]+2.2,k[2]-1.4},P1,0.35,true); fold({h[1]+0.5,h[2]+2},mid(h,k,0.5),{k[1]-1,k[2]-2},P1,0.4,true) end
      local t = mid(k,f,0.3); local a = dir(t,f); local B1 = L.boot
      bar(t,{f[1],f[2]-0.6},2.75*w,2.35*w,2.0*w,B1,{k=kk})
      ribbon({f[1]-1.3,f[2]-0.3},{f[1]+0.6,f[2]-0.8},{f[1]+2.4,f[2]-0.2},{f[1]+4.4,f[2]+0.8},1.8*w^0.5,1.8*w^0.5,0.9,B1,{k=kk})
      bar({f[1]-2.6,f[2]+1.7},{f[1]+4.8,f[2]+1.7},0.4,0.4,0.35,B1,{k=3})
      bar(polar(t,a+90,2.8*w),polar(t,a-90,2.8*w),0.75,0.85,0.75,L.cuff or B1,{k=kk})
      for i=1,2 do local q = mid(t,f,0.28*i+0.05); bar(polar(q,a+90,2.3*w),polar(q,a-90,2.3*w),0.32,0.34,0.32,B1,{clip=true,k=(i==1) and 2 or -1}) end
      if st=="plate" then ribbon({t[1]+1.2*w,t[2]+1},mid(t,f,0.4),mid(t,f,0.7),{f[1]+0.8,f[2]-1.6},0.3,0.45,0.2,B1,{clip=true,k=-2}) end
      if L.knee then ball(k[1]+0.4,k[2]+0.2,2.3*w,2.4*w,L.knee,kk); bar({k[1]-1.6*w,k[2]+0.4},{k[1]+2.4*w,k[2]+0.4},0.3,0.3,0.3,L.knee,{clip=true,k=2}) end end) end
  local x = p.hx or 0
  return leg({32+2*m.tw+x,m.hy+c.b}, p.ff, p.kf, 1), leg({32-3*m.tw+x,m.hy+c.b}, p.nf, p.kn, 0)
end

-------------------------------- 팔. A = {up, low, hand, w, style = nil/bone/plate, claw, e}
function arm2(c, s, h, sign, A, k)
  local m = c.m; local L, w = m.al*(A.len or 1), (A.w or 1)*m.aw; local e = A.e or elbow(s, h, L, L, sign or -1); local a, z = dir(e,h), dir(s,e)
  return brush(function()
    if A.style=="bone" then
      bar(s,e,0.95,0.7,0.85,BONE,{k=k}); ball(s[1],s[2],1.5,1.5,BONE,k); ball(e[1],e[2],1.25,1.2,BONE,k); bar(e,h,0.75,0.6,0.7,BONE,{k=k}); bar(polar(e,a+90,0.9),polar(h,a+90,0.7),0.32,0.32,0.32,BONE,{k=k+1})
    else
      bar(s,e,2.7*w,2.5*w,2.0*w,A.up,{k=k}); fold(polar(mid(s,e,0.5),z+90,1.4),mid(s,e,0.6),polar(mid(s,e,0.75),z-90,1.2),A.up,0.32,true)
      bar(e,h,2.0*w,1.9*w,1.4*w,A.up,{k=k}); fold(polar(e,z+90,1.6),e,polar(e,z-90,1.6),A.up,0.35,true)
      if A.low then local c0, c1 = mid(e,h,0.3), mid(e,h,0.9)
        bar(c0,c1,2.0*w,1.75*w,1.4*w,A.low,{k=k}); bar(polar(c0,a+90,1.9*w),polar(c0,a-90,1.9*w),0.4,0.45,0.4,A.low,{k=k-1})
        for i=1,2 do local q = mid(c0,c1,i*0.36); bar(polar(q,a+90,1.6*w),polar(q,a-90,1.6*w),0.28,0.28,0.28,A.low,{clip=true,k=2}) end
      else fold(polar(mid(e,h,0.3),a+90,0.8),mid(e,h,0.6),polar(h,a+90,0.4),A.up,0.35,true) end
      if A.style=="plate" then ball(e[1],e[2],2.1*w,2*w,A.up,k); bar(polar(e,z+90,1.6*w),polar(e,z-90,1.6*w),0.28,0.3,0.28,A.up,{clip=true,k=2}) end end
    local f = A.style=="bone" and 0.8 or 1
    if A.claw then local t = c.p[A.ang or "na"] or a
      ball(h[1],h[2],1.7*w*f,1.6*w*f,A.hand,k)
      for i=-1.5,1.5 do local q = polar(polar(h,t,0.8),t+i*20,1); local r = polar(h,t+i*17,A.claw*0.62); bar(q,r,0.62*w*f,0.56*w*f,0.42*w*f,A.hand,{k=k+(i<0 and 0 or 1)}); bar(r,polar(r,t+i*10-16,A.claw*0.5),0.46,0.4,0.08,A.nail or BONE,{k=(i<0) and -1 or 0}) end
    else ball(h[1],h[2],1.65*w*f,1.6*w*f,A.hand,k); for i=0,1 do local q = polar(polar(h,a,0.9),a+90,0.7-i*1.3); dot(q[1],q[2],0.32,A.hand,2) end end
  end), e
end

-------------------------------- 옷 · 갑옷
function torso2(c, rp, o) local S = c.S; mass({S(25,24),S(27.5,21.8),S(31,20.6),S(35,20.8),S(38,22.4),S(39.4,25),S(38,31),S(36.6,36),S(37,41),S(27,41),S(27,36),S(25.6,31)}, rp, o) end
-- 치맛자락: y1 = 끝단 높이 (60 = 땅), fl = 퍼짐
function skirt(c, y1, fl, n, amp, rp, o) o = o or {}; local S, T, sk, w = c.S, c.T, c.sk, c.w; local k = max(0,(y1-44)/16)
  mass(join({S(26,36),S(38,36),T(39+fl*0.5,(39+y1)/2)}, rag(T(39+fl+sk,y1),T(25-fl+sk-w*0.4,y1+0.4),n,amp,o.seed or 2), {T(25-fl*0.5-w*0.2,(39+y1)/2)}), rp, {k=o.k,ph=c.ph})
  fold(S(28,38),T(26-fl*0.3,(39+y1)/2),T(25-fl*0.6+sk,y1-1),rp,0.5); fold(S(36,38),T(37.4+fl*0.3,(39+y1)/2),T(38+fl*0.6+sk,y1-1),rp,0.5)
  if not o.plain then fold(S(32,40),T(32,(40+y1)/2),T(31.6+sk,y1-1),rp,0.45,true); if k>0.6 then fold(S(30,40),T(28.6,50),T(28+sk,y1-1),rp,0.5); fold(S(34.6,40),T(35.4,50),T(36+sk,y1-1),rp,0.5,true) end end
end
-- 앞자락 (서코트 · 앞치마)
function panel(c, x0, x1, y0, y1, rp, o) o = o or {}; local S, T, sk = c.S, c.T, c.sk
  mass(join({S(x0,y0),S(x1,y0),S(x1+0.2,37)}, rag(T(x1+1.6+sk,y1),T(x0-1.4+sk,y1+0.4),o.n or 3,o.amp or 1.4,o.seed or 2), {S(x0-0.2,37)}), rp, {k=o.k})
  fold(S(x0+1.6,40),T(x0+1,(40+y1)/2),T(x0+0.6+sk,y1-1),rp,0.4); fold(S(x1-1.6,40),T(x1-1,(40+y1)/2),T(x1-0.4+sk,y1-1),rp,0.4,true) end
-- 망토: len = 끝 높이
function cape2(c, rp, len, o) o = o or {}; local S, T, w = c.S, c.T, c.w; local ox = o.x or 0
  return brush(function() mass(join({S(25.4,22),S(37.6,22.4),T(37,40)}, rag(T(33-w*0.6,len),T(15-ox-w*2,len-1-w*0.5),o.n or 5,o.amp or 2.4,o.seed or 3), {S(20-ox*0.6-w*0.6,34)}), rp, {k=o.k or 1,ph=c.ph})
    fold(S(25,27),T(22-w-ox*0.5,40),T(18-w*2-ox*0.8,len-2),rp,0.6); fold(S(27,30),T(26-w*0.8,41),T(23.6-w*1.5,len-1),rp,0.6); fold(S(23.6,29),T(18.6-w-ox*0.6,40),T(15.6-w*2-ox,len-4),rp,0.5,true) end) end
function chainmail(im, c, x0, y0, x1, y1, rp) rp = rp or STEEL; local A, B = tp(c.S(x0,y0)), tp(c.S(x1,y1)); if XF then return end
  for y=floor(A[2]),floor(B[2]) do for x=floor(A[1]),floor(B[1]) do if x>=0 and y>=0 and x<W and y<H and pc.rgbaA(im:getPixel(x,y))>0 then local d = (x-A[1])/(B[1]-A[1])>0.62; im:drawPixel(x,y,((x+y)%2==0) and rp[d and 3 or 2] or rp[d and 5 or 4]) end end end end
-- 가슴판: 배 쪽으로 꺾인 능선 + 테두리
function cuirass(c, rp, trim) local S = c.S
  mass({S(26,24),S(29,22),S(35.4,22),S(38.6,24.4),S(38.4,30),S(36.8,35.4),S(32.6,37),S(27.6,35.6),S(26,30)}, rp)
  shape({S(33.6,22.4),S(38.4,24.6),S(38.2,30),S(36.6,35),S(33.4,36.4),S(34.4,30)}, rp[3]); ribbon(S(33.4,22.6),S(34.6,28),S(34.2,32),S(32.8,36.6),0.3,0.42,0.3,rp,{k=-2,clip=true})
  ribbon(S(27.4,24.6),S(27,28),S(27.4,31),S(28.6,34.6),0.4,0.7,0.2,rp,{k=-2,clip=true}); bar(S(26.4,32.6),S(37.8,32.8),0.28,0.34,0.28,rp,{k=2,clip=true})
  if trim then bar(S(29,22.4),S(35.6,22.4),0.5,0.6,0.5,trim); ribbon(S(27.4,35.6),S(30,37.2),S(35,37.2),S(37,35.4),0.4,0.5,0.4,trim) end end
-- 허리 아래 갑옷 자락
function tassets(c, rp) local S, T = c.S, c.T; for i=0,2 do local x = 26+i*4; ribbon(S(x+0.4,37.5),T(x,41),T(x-0.4,44),T(x-0.6+i*0.4,47.4),2.1,2.3,1.3,rp,{k=i>1 and 1 or 0}); for j=0,1 do bar(T(x-1.8,41+j*2.8),T(x+2,41.4+j*2.8),0.26,0.3,0.26,rp,{k=2,clip=true}) end end end
function pauldron2(c, far, rp, n, r, trim) local S = c.S; r = (r or 3.8)*c.m.aw^0.5; local x, z, k = far and 39 or 25, far and 0.78 or 1, far and 1 or 0
  return brush(function() for i=n-1,0,-1 do local q = S(x+(far and 0.45 or -0.55)*i,23.8+i*2.1); ball(q[1],q[2],(r-i*0.3)*z,r*0.68*z,rp,k)
    ribbon({q[1]-r*0.8*z,q[2]+r*0.3},{q[1]-1.2,q[2]+r*0.62*z},{q[1]+1.2,q[2]+r*0.62*z},{q[1]+r*0.8*z,q[2]+r*0.28},0.3,0.36,0.3,trim or rp,{k=trim and 0 or 2}) end end) end
function furcollar(c, rp, r, len) local S = c.S; r = r or 1; len = len or 1
  return brush(function() for q=0,r do for i=0,11 do local t = i/11; local x, y = 22.6+19.6*t, 21+abs(t-0.5)*5+q*2; local o = (t-0.5)*4
    ribbon(S(32+(x-32)*0.6,y-1.6),S(x,y-1),S(x+o*0.4,y+0.8*len),S(x+o*0.7,y+(2.6+((i*7)%3)*0.7)*len),1.1,1.4,0.12,rp,{k=((i+q)%3==1 and 1 or 0)+(t>0.66 and 1 or 0)}) end end end) end
function buckle(im, q, gold) stamp(im, q, {"MMMm","M..m","mmmm"}, gold and GBK or BKR) end
function patch2(rp, a, b2, w1) bar(a,b2,w1,w1,w1,rp,{clip=true}) end

-------------------------------- 무기 (h 손 · a 각도 · len 길이). V(t,d): 자루를 따라 t, 칼날 쪽 (아래) d
local function ax(h, a) return function(t, d) return polar(polar(h,a,t),a-90,d) end end
function gorestreak(h, a, len, n) for i=0,(n or 2) do local z = ax(h,a)(len*(0.62+i*0.13),0.6); ribbon(z,z,polar(z,a-90,0.7),polar(polar(z,a-90,0.6),a,2),0.7,0.55,0.15,BLOOD,{clip=true,k=1+i%2}) end end
function blade2(h, a, len, w0, rp, grip, guard, o) o = o or {}
  return brush(function() local V = ax(h,a); bar(V(-4.4,0),V(1.8,0),0.7,0.72,0.7,grip); ball(V(-5,0)[1],V(-5,0)[2],1.15,1.15,guard)
    shape({V(2.6,-w0),V(len*0.82,-w0*0.86),V(len,0),V(len*0.82,w0*0.86),V(2.6,w0)}, rp[2]); shape({V(2.6,0),V(len*0.98,0),V(len*0.82,w0*0.86),V(2.6,w0)}, rp[3])
    bar(V(2.6,-w0*0.72),V(len*0.84,-w0*0.6),0.25,0.32,0.2,rp,{k=-2,clip=true}); if w0>1.2 then bar(V(3,0),V(len*0.6,0),0.4,0.4,0.2,rp,{k=2,clip=true}) end
    bar(V(2.4,-3.6*(o.g or 1)),V(2.4,3.6*(o.g or 1)),0.6,0.85,0.6,guard); if o.gem then dot(V(2.4,0)[1],V(2.4,0)[2],0.8,o.gem) end
    if not o.clean then gorestreak(h,a,len) end end) end
function shaft(h, a, back, len, rp, w) bar(polar(h,a,-back),polar(h,a,len),w or 0.72,w or 0.72,w or 0.72,rp) end
function axe2(h, a, back, len, sz, rp, wood, o) o = o or {}
  return brush(function() local V = ax(h,a); shaft(h,a,back,len+1.4*sz,wood,0.8); for i=0,2 do bar(V(-1+i*1.3,-0.7),V(-0.6+i*1.3,0.8),0.35,0.35,0.35,LEATH,{k=2}) end
    for s=1,(o.double and -1 or 1),-2 do local function Q(t,d) return V(len+t*sz,d*sz*s) end
      shape({Q(-1.6,0.6),Q(-2.4,2.6),Q(-4.6,5.4),Q(-2.6,6.9),Q(0,7.4),Q(2.6,6.9),Q(4.4,5.2),Q(2.4,2.6),Q(1.6,0.6)}, rp[s>0 and 2 or 3]); shape({Q(-1.6,0.6),Q(-2.2,2.4),Q(-3.4,4.4),Q(0,5.2),Q(3.2,4.2),Q(2.2,2.4),Q(1.6,0.6)}, rp[s>0 and 3 or 4])
      ribbon(Q(-4.4,5.5),Q(-2,7.2),Q(2,7.2),Q(4.2,5.3),0.25,0.42,0.25,rp,{k=-2,clip=true}); if o.gold then ribbon(Q(-1.8,3),Q(-0.6,3.8),Q(0.6,3.8),Q(1.8,3),0.3,0.4,0.3,GOLD,{clip=true}) end
      if s>0 and not o.clean then for i=0,2 do local z = Q(-2.4+i*2.2,6.2); ribbon(z,z,Q(-2+i*2.2,5),Q(-1.6+i*2.2,3.8),0.8,0.6,0.15,BLOOD,{clip=true,k=1+i%2}) end end end
    if not o.double then shape({V(len-1.2*sz,-0.5),V(len,-3.4*sz),V(len+1.2*sz,-0.5)}, rp[3]) end; bar(V(len-1.7*sz,0),V(len+1.7*sz,0),1.15*sz,1.2*sz,1.15*sz,rp,{k=1}) end) end
function hammer2(h, a, back, len, sz, rp, wood, trim) return brush(function() local V = ax(h,a); shaft(h,a,back,len,wood,0.85); for i=0,2 do bar(V(-1+i*1.3,-0.7),V(-0.6+i*1.3,0.8),0.35,0.35,0.35,LEATH,{k=2}) end
    local function Q(t,d) return V(len+t*sz,d*sz) end
    shape({Q(-2.6,-4.6),Q(2.6,-4.6),Q(2.8,4.6),Q(-2.8,4.6)}, rp[2]); shape({Q(-2.6,0),Q(-2.6,4.6),Q(2.8,4.6),Q(2.8,1)}, rp[3]); shape({Q(-3.2,4),Q(3.2,4),Q(3.2,5.8),Q(-3.2,5.8)}, rp[2]); shape({Q(-3.2,-4),Q(3.2,-4),Q(3.2,-5.6),Q(-3.2,-5.6)}, rp[1])
    bar(Q(2.3,-4.4),Q(2.4,4.4),0.3,0.35,0.3,rp,{k=-2,clip=true}); if trim then bar(Q(-2.8,1.4),Q(2.8,1.4),0.5,0.55,0.5,trim); bar(Q(-2.8,-1.4),Q(2.8,-1.4),0.5,0.55,0.5,trim) end
    for i=0,1 do local z = Q(-1+i*2,5); ribbon(z,z,Q(-0.8+i*2,4),Q(-0.4+i*2,3),0.7,0.5,0.15,BLOOD,{clip=true,k=1+i}) end end) end
function spear2(h, a, back, len, rp, wood, o) o = o or {}
  return brush(function() local V = ax(h,a); shaft(h,a,back,len,wood); if not o.fork then
      if o.halberd then local z = o.halberd; shape({V(len-5*z,0.4),V(len-6.4*z,5*z),V(len-3.4*z,6*z),V(len-0.6*z,5*z),V(len-1.6*z,0.4)}, rp[2]); shape({V(len-5*z,0.4),V(len-5.4*z,3*z),V(len-3.4*z,3.8*z),V(len-1.4*z,3*z),V(len-1.6*z,0.4)}, rp[3]); ribbon(V(len-6.2*z,5*z),V(len-4.4*z,6*z),V(len-2.4*z,6*z),V(len-0.8*z,5*z),0.2,0.36,0.2,rp,{k=-2,clip=true}); shape({V(len-4.6*z,-0.4),V(len-3*z,-4*z),V(len-2.2*z,-0.4)}, rp[3]) end
      local L = o.tip or 7; shape({V(len-0.4,-0.8),V(len+L*0.4,-1.7),V(len+L,0),V(len+L*0.4,1.7),V(len-0.4,0.8)}, rp[2]); shape({V(len-0.4,0),V(len+L,0),V(len+L*0.4,1.7),V(len-0.4,0.8)}, rp[3]); bar(V(len,-0.5),V(len+L*0.6,-1),0.2,0.3,0.1,rp,{k=-2,clip=true}); bar(V(len-1.6,0),V(len,0),1.05,1.1,1,rp,{k=1})
      if o.tassel then for i=-1,1 do ribbon(V(len-1.6,0),V(len-2.4,i),{V(len-2.6,i)[1],V(len-2.6,i)[2]+2},{V(len-3,i)[1]+i,V(len-3,i)[2]+4.6},0.7,0.7,0.2,o.tassel,{k=i==1 and 1 or 0}) end end
      if not o.clean then gorestreak(h,a,len+L*0.4,1) end
    else bar(V(len,-3),V(len,3),0.55,0.65,0.55,rp,{k=1}); for i=-1,1 do ribbon(V(len,i*2.9),V(len+2.4,i*3.3),V(len+4.6,i*3),V(len+7.4,i*2.5),0.5,0.5,0.1,rp,{k=i>0 and 1 or 0}) end end end) end
FIREOUT = false   -- 든 불이 꺼진 그림 (이름_off)
function flame2(q, ph, s) if FIREOUT then return end; s = s or 1; for i=0,2 do local sw = sin(ph*2+i*1.9)*0.9*s; ribbon({q[1]+(i-1)*1.0*s,q[2]+0.6},{q[1]+(i-1)*1.9*s,q[2]-1.6*s},{q[1]+(i-1)*1.1*s+sw,q[2]-3.8*s},{q[1]+(i-1)*0.4*s+sw*1.5,q[2]-(i==1 and 8 or 5.4)*s},1.2*s,1.5*s,0.1,{FLAME[3],FLAME[3],FLAME[3],FLAME[4],FLAME[4]}) end
  ribbon({q[1],q[2]+0.6},{q[1]+0.3*s,q[2]-1.4*s},{q[1]-0.2*s,q[2]-2.8*s},{q[1]+sin(ph*2)*0.8*s,q[2]-5.6*s},1.3*s,1.3*s,0.1,{FLAME[2],FLAME[2],FLAME[2],FLAME[2],FLAME[2]}); ribbon({q[1],q[2]+0.6},{q[1],q[2]-0.6*s},{q[1],q[2]-1.6*s},{q[1]+sin(ph*2)*0.3*s,q[2]-3*s},0.8*s,0.8*s,0.1,{FLAME[1],FLAME[1],FLAME[1],FLAME[1],FLAME[1]}) end
function torch2(h, a, ph, len) len = len or 10; return brush(function() shaft(h,a,4,len,WOOD,0.85); local t = polar(h,a,len); bar(polar(h,a,len-2.6),t,1.3,1.5,1.3,RAGC,{k=2}); flame2(t, ph, 1) end) end
function lantern2(q, ph) return brush(function() bar({q[1],q[2]-2.6},{q[1],q[2]-1.4},0.35,0.35,0.35,IRON); bar({q[1]-2,q[2]-1},{q[1]+2,q[2]-1},0.6,0.8,0.6,IRON); shape({{q[1]-1.8,q[2]-0.6},{q[1]+1.8,q[2]-0.6},{q[1]+1.6,q[2]+3.6},{q[1]-1.6,q[2]+3.6}}, FIREOUT and GREY[4] or FLAME[2]); if not FIREOUT then ribbon({q[1],q[2]+3},{q[1],q[2]+2},{q[1]+sin(ph*2)*0.4,q[2]+1},{q[1],q[2]},0.9,0.8,0.2,{FLAME[1],FLAME[1],FLAME[1],FLAME[1],FLAME[1]}) end; for i=-1,1,2 do bar({q[1]+i*1.8,q[2]-0.6},{q[1]+i*1.6,q[2]+3.6},0.3,0.3,0.3,IRON,{k=1}) end; bar({q[1]-1.9,q[2]+3.9},{q[1]+1.9,q[2]+3.9},0.5,0.6,0.5,IRON,{k=1}) end) end
function crossbow2(h, a, cocked) local V = ax(h,a)
  local im = brush(function() bar(V(-6,0.8),V(-1,0.2),1.5,1.2,0.9,WOOD); bar(V(-1,0.2),V(18,0),1.0,0.95,0.9,WOOD); bar(V(0,-0.6),V(17,-0.7),0.3,0.3,0.3,WOOD,{k=-1}); bar(V(0,0.8),V(1.4,2.6),0.35,0.35,0.3,IRON); for s=-1,1,2 do ribbon(V(17,0),V(17.4,s*2.8),V(16,s*5.4),V(13,s*(s<0 and 8 or 7)),0.95,0.8,0.35,IRON,{k=s>0 and 1 or 0}) end; bar(V(16.6,-1),V(16.6,1),0.8,0.8,0.8,LEATH) end)
  local n = V(cocked and 5 or 13.6,0); native(im,V(13,-8),n,hex("#C8C2B0")); native(im,n,V(13,7),hex("#C8C2B0")); if cocked then native(im,V(5,-0.7),V(20,-0.7),SILV[2]); native(im,V(18.6,-0.7),V(21.6,-0.7),SILV[1]) end; return im end
function gun2(h, a, rp) local V = ax(h,a); return brush(function() ribbon(V(-8,3),V(-6,1.8),V(-3,0.8),V(0,0.2),2.1,1.6,1.0,WOOD); bar(V(0,0.2),V(13,0),1.3,1.2,1.1,WOOD); bar(V(1,-0.9),V(20,-0.9),1.1,1.1,1.15,rp); bar(V(19,-0.9),V(22,-0.9),1.3,1.6,1.9,rp,{k=0}); for i=0,2 do bar(V(4+i*4.4,-2),V(4+i*4.4,1),0.45,0.5,0.45,COPR) end; ball(V(1.4,-1.8)[1],V(1.4,-1.8)[2],1.2,1.1,COPR); bar(V(0,0.8),V(1.6,2.4),0.35,0.35,0.3,rp) end) end
function shield2(q, rx, ry, rp, rim, boss) return brush(function() local function R(x,y) return {q[1]+x*rx,q[2]+y*ry} end
    mass({R(-0.75,-1),R(0.7,-1),R(1,-0.7),R(1,0.5),R(0.6,0.86),R(0,1.04),R(-0.7,0.84),R(-1,0.5),R(-1,-0.7)}, rp)
    local e = {R(-0.75,-1),R(0.7,-1),R(1,-0.7),R(1,0.5),R(0.6,0.86),R(0,1.04),R(-0.7,0.84),R(-1,0.5),R(-1,-0.7)}; for i=1,#e do bar(e[i],e[i%#e+1],0.8,0.85,0.8,rim,{k=(i>=3 and i<=6) and 1 or 0}) end
    bar(R(0,-0.9),R(0,0.9),0.6,0.7,0.6,rim); bar(R(-0.9,-0.1),R(0.9,-0.1),0.6,0.7,0.6,rim); ball(q[1],q[2]-ry*0.1,rx*0.42,rx*0.42,boss or rim,0); for _, z in ipairs{{-0.6,-0.6},{0.6,-0.6},{-0.6,0.4},{0.6,0.4}} do dot(R(z[1],z[2])[1],R(z[1],z[2])[2],0.55,boss or rim,-1) end
    ribbon(R(-0.6,-0.4),R(-0.2,-0.5),R(0.1,-0.3),R(0.4,-0.5),0.2,0.35,0.1,rp,{k=2,clip=true}) end) end
