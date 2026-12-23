-- 네발짐승. 좌표는 동료와 같은 72x64 뼈대 (발 기준점 (32,60)), 오른쪽을 봄
-- 자세 p: hip/sho 엉덩이 · 어깨 자리, nf/ff 가까운 · 먼 앞발, nh/fh 가까운 · 먼 뒷발, hd 머리 자리, ha 머리 각도 (+ = 듦),
--         jaw 입 벌림 0~1, ear 귀 눕힘 0~1, tl 꼬리 든 높이, w 털 날림, flat 누움
local WOLF = {
  wolf = {fur=ramp("#A39A90","#756D68","#4E4949","#322F34","#1E1C22"), pale=ramp("#CFC4B2","#A2978A","#726A64","#4A4546","#2C2A2E"),
    eye="#E8B83C", ribs=true, mane=0.75, bulk=0.9},
  -- 우두머리: 살집 있고 갈기가 은회색, 눈 위에 묵은 흉터
  wolf_alpha = {fur=ramp("#A2A6B2","#70747F","#4A4D58","#30323C","#1D1E26"), pale=ramp("#DCDCE0","#A9ABB4","#74767F","#4A4C56","#2B2C34"), mfur=ramp("#D2D4DA","#9A9DA8","#666975","#40424D","#25262E"),
    eye="#F0A030", mane=1.45, bulk=1.08, head=1.1, scar=true},
  -- 인장 늑대 (정예): 짙은 털 · 어깨와 이마에 빛나는 인장
  sigil_wolf = {fur=ramp("#7E7886","#565160","#393642","#27252E","#18171D"), pale=ramp("#B0A8B4","#80798A","#565060","#38343F","#232128"), eye="#E0B8FF", mane=1.2, bulk=1.0, head=1.04,
    mark={at={-2,-3}, rows={"...xxx...","..x.X.x..",".x..X..x.","x.XXXXX.x","x...X...x","x..X.X..x",".xX...Xx.","..x...x..","...xxx..."}, lg={x="#B888E8",X="#F0D8FF"}, brow={"X.X",".x.","X.X"}}},
  -- 달의 늑대 (강한 몹): 흰 털 · 달빛 무늬
  moon_wolf = {fur=ramp("#F2F5FA","#BCC6D6","#8490A6","#566078","#363D50"), pale=ramp("#FFFFFF","#DEE4EE","#A8B2C4","#6E788E","#454C60"), mfur=ramp("#FFFFFF","#CFDDF0","#92A6C6","#5E7094","#3B4662"), eye="#8FD8FF", mane=1.9, bulk=1.12, head=1.1, boss=true, mote="moon",
    mark={at={-1,-3}, rows={"...XXXX...","..XX......",".XX.......",".XX.......",".XX......X",".XXX....XX","..XXXXXXX.","...XXXXX.."}, lg={x="#6FB8F0",X="#A8E0FF"}, brow={".XX","X..",".XX"}, streak=true}},
  -- 잿빛 송곳니 (강한 몹): 재처럼 바랜 털 · 숯빛 갈기 · 부러진 송곳니 · 먼 눈 · 날리는 재
  ash_fang = {fur=ramp("#C2BCB4","#8E8884","#5E5A5C","#3C3A40","#232228"), pale=ramp("#E8E2D6","#BDB5AA","#857E78","#565256","#323036"), mfur=ramp("#8A8486","#5A5659","#3C393F","#28262C","#18171C"),
    eye="#F4D27A", mane=1.9, bulk=1.16, head=1.12, scar=true, blind=true, broken=true, torn=true, ash=true, boss=true},
}
local INKK, NOSE, MAW, TOOTH = hex("#17131A"), hex("#1E1A20"), hex("#5A1420"), hex("#E8E0CC")

function wolfhead(C, p, hd)
    local F, L = C.fur, C.pale
    -- 머리 (작은 좌표 = 픽셀 크기, 앞 = +x)
    local ca, sa = cos(rad(p.ha or 0)), sin(rad(p.ha or 0)); local q = 1/1.5*(C.head or 1)
    local function h(x, y) return {hd[1]+(x*ca+y*sa)*q, hd[2]+(-x*sa+y*ca)*q} end
    local function R(a,b,c,d,w0,w1,w2,rp,o) ribbon(h(a[1],a[2]),h(b[1],b[2]),h(c[1],c[2]),h(d[1],d[2]),w0*q,w1*q,w2*q,rp,o) end
    local function T(pts, c) local r={}; for i,z in ipairs(pts) do r[i]=h(z[1],z[2]) end; shape(r,c) end
    local j, ear = p.jaw or 0, p.ear or 0; local jx, jy = 14.4-j*3, 6.2+j*7.4
    local head = brush(function()
      -- 먼 귀
      local ex, ey = -4*ear, 6*ear
      T({{0,-5},{2.4+ex*0.6,-14+ey},{5,-5}}, F[4])
      -- 아래턱

      if j>0.12 then T({{4,3},{17.4,4.4},{jx,jy},{4,7}}, MAW); T({{5,4},{12,5},{jx-3,jy-1},{6,6.6}}, INKK) end
      R({1,5},{5,7+j*2},{9,6.8+j*5},{jx,jy},3.2,2.2,1.1,L,{k=1})
      -- 머리통 · 주둥이
      R({-7,0},{-3,-2.4},{2,-2.4},{7,0.4},6.4,7.2,4.4,F,{k=0,soft=true})
      R({4,-0.4},{9,0.4},{13,1.2},{17.6,2.2},4.4,3.5,2.3,F,{k=0})
      R({6,2.6},{10,3.2},{13,3.8},{17,4},1.9,1.7,1.1,L,{k=0})
      R({3,-3.4},{8,-2.2},{12,-1.2},{16.4,0},0.6,0.8,0.4,F,{k=-1})
      T({{16.4,-0.4},{19,-0.4},{19.8,1.6},{18.4,3.2},{17,2.4}}, NOSE)
      -- 볼 털
      for i=0,5 do local t=i/5; R({1-t*3,-1+t*3},{-2-t*3,2+t*2.4},{-5-t*2,5+t*2-0.6},{-8-t*1.4+i%2*2,8-t*2.4+(i%2)*2.6},1.8,2.0,0.1,(i%3==1) and L or F,{k=i%2,soft=true}) end
      -- 콧잔등 주름 · 눈두덩
      for i=C.boss and 1 or 0,2 do R({8+i*2,-1.6+i*0.4},{8.6+i*2,-0.6+i*0.4},{8.8+i*2,0+i*0.4},{8.4+i*2,1+i*0.4},0.3,0.42,0.2,F,{k=2,clip=true}) end
      T({{0.6,-3.6},{7.6,-1.6},{7.4,1},{3,1}}, F[4])
      R({-0.4,-5},{2,-4.8},{5,-3.4},{8,-1.8},0.8,1.1,0.4,F,{k=-1})
      -- 가까운 귀
      T({{-6.6,-4},{-6+ex*1.6,-15.6+ey*1.1},{0.6,-6}}, F[2]); T({{-4.8,-5},{-5+ex*1.4,-12.6+ey},{-1,-6}}, F[4]); R({-6.6,-4},{-6.6+ex*0.8,-9+ey*0.5},{-6.4+ex*1.4,-13+ey},{-6+ex*1.6,-15.6+ey*1.1},0.5,0.5,0.2,F,{k=-1}) end)
    local function px(x, y, c) local z = tp(h(x,y)); local X, Y = floor(z[1]+0.5), floor(z[2]+0.5); if X>=0 and Y>=0 and X<W and Y<H then head:drawPixel(X,Y,c) end; return X, Y end
    if p.blink then for i=3,6 do px(i,-0.6+(i-3)*0.3,INKK) end
    else local X, Y = px(4.6,-0.8,hex(C.eye)); head:drawPixel(X-1,Y,hex(C.eye)); head:drawPixel(X+1,Y,hex("#FFF0B0")); head:drawPixel(X-2,Y-1,INKK); head:drawPixel(X-1,Y-1,INKK); head:drawPixel(X,Y-1,INKK); head:drawPixel(X+1,Y-1,INKK); head:drawPixel(X+2,Y,INKK) end
    if C.boss and not p.blink then for x=3,7 do px(x,-1.9+(x-3)*0.25,INKK) end; for x=6,12 do px(x/2,0.6,F[5]) end end
    if C.scar then for i=0,11 do local z = i/11; if z<0.36 or z>0.56 or C.blind then px(2.6+z*4,-6.4+z*11, i%4==3 and L[3] or L[1]) end end end
    if C.blind and not p.blink then local X, Y = px(4.6,-0.8,hex("#F4F6F8")); head:drawPixel(X-1,Y,hex("#D0D4DA")); head:drawPixel(X+1,Y,hex("#A8ACB4")); head:drawPixel(X,Y+1,hex("#A8ACB4")); head:drawPixel(X-1,Y+1,hex("#8A8E98")) end
    if C.torn then local z = tp(h(-6.6-3*ear,-10.6+5*ear)); for a=0,2 do for b=-1,1 do local X, Y = floor(z[1])+a, floor(z[2])+b; if X>=0 and Y>=0 and X<W and Y<H and a<2-abs(b) then head:drawPixel(X,Y,0) end end end end
    if j>0.12 then
      for _, z in ipairs{{16.2,5},{16.2,C.broken and 5 or 6},{16.2,C.broken and 5 or 7},{13.4,C.broken and 6 or 5},{13.4,C.broken and 7 or 5},{13.4,5},{11,5},{8.6,5}} do px(z[1],z[2],TOOTH) end
      for _, z in ipairs{{-0.6,-1.4},{-0.6,-2.6},{-3.2,-1.6},{-5.4,-2}} do px(jx+z[1],jy+z[2]-(z[1]*-0.14),TOOTH) end
    else -- 다문 입: 으르렁 (이빨 몇 개)
      for x=14,34 do px(x/2,5+(17-x/2)*0.05,INKK) end
      if not p.calm then px(15.4,5,TOOTH); if not C.broken then px(15.4,6,TOOTH) else for i=5,8 do px(13.6,i,TOOTH) end end; px(12.6,5,TOOTH); px(10,5,TOOTH) end end
    return head
end

local function wolf(name)
  local C = WOLF[name]; local F, L, bulk = C.fur, C.pale, C.bulk
  return function(p)
    local A, S, w = p.hip, p.sho, p.w or 0
    local dx, dy = S[1]-A[1], S[2]-A[2]; local n = sqrt(dx*dx+dy*dy); local ux, uy = dx/n, dy/n
    local function B(t, d) return {A[1]+ux*24*t+(dx-ux*24)*max(0,min(1,t))+uy*d, A[2]+uy*24*t+(dy-uy*24)*max(0,min(1,t))-ux*d} end
    local function depth(x, y) return (x-A[1])*uy-(y-A[2])*ux end
    local function paw(f, k)
      ribbon({f[1]-1.2,f[2]-0.4},{f[1]+0.6,f[2]-1.2},{f[1]+2.4,f[2]-0.6},{f[1]+3.8,f[2]+0.7},1.5,1.7,0.9,F,{k=k})
      bar({f[1]-1.4,f[2]+1},{f[1]+4.2,f[2]+1},0.5,0.5,0.4,F,{k=3})
      for i=0,1 do bar({f[1]+1.7+i*1.3,f[2]-0.4},{f[1]+2.1+i*1.3,f[2]+0.7},0.26,0.26,0.2,F,{k=3,clip=true}) end
    end
    local function hind(h, f, k) return brush(function()
      local hock = p.flat and {f[1]-7,f[2]-0.6} or {f[1]-3.4, f[2]-7.6}; local kn = elbow(h, hock, 9.6, 9.2, -1)
      bar(hock, f, 1.5, 1.35, 1.4, F, {k=k+1}); paw(f, k)
      bar(kn, hock, 3.0, 2.0, 1.4, F, {k=k}); bar(h, kn, 5.4*bulk, 5.0*bulk, 3.0, F, {k=k}); ball(h[1]+0.2,h[2],5.3*bulk,5*bulk,F,k)
      if k==0 then for i=0,4 do local q = mid(h, kn, i*0.22); ribbon({q[1]-2+i*0.5,q[2]-1},{q[1]-2.4+i*0.5,q[2]+0.6},{q[1]-2.8,q[2]+2},{q[1]-3.6,q[2]+3},0.5,0.55,0.1,F,{k=(i%2==0) and 1 or -1,clip=true}) end end
      ribbon({hock[1]-1,hock[2]-2},{hock[1]-1.8,hock[2]-1},{hock[1]-2,hock[2]},{hock[1]-2.4,hock[2]+1},0.7,0.6,0.1,F,{k=k+1}) end) end
    local function fore(s, f, k) return brush(function()
      local wr = p.flat and {f[1]-6,f[2]-0.4} or {f[1]-0.6-(p.lift or 0), f[2]-6}; local e = elbow(s, wr, 8.8, 8.4, 1)
      bar(wr, f, 1.35, 1.3, 1.35, F, {k=k}); paw(f, k)
      bar(e, wr, 2.3, 1.8, 1.35, F, {k=k}); bar(s, e, 4.4*bulk, 3.8*bulk, 2.3, F, {k=k}); ball(s[1],s[2],4.3*bulk,4.4*bulk,F,k)
      ribbon({e[1]-1,e[2]-1},{e[1]-2.2,e[2]+0.6},{e[1]-2.6,e[2]+1.6},{e[1]-3.2,e[2]+3},0.8,0.7,0.1,F,{k=k+1}) end) end
    -- 꼬리
    local t0, tl = B(-0.34, 4.5), p.tl or 0
    local tail = brush(function()
      local c1, c2, c3 = {t0[1]-3.6,t0[2]+0.4-tl*0.4}, {t0[1]-6.4,t0[2]+7-tl}, {max(-1.4,t0[1]-6-w-tl*0.3),min(57.6,t0[2]+16-tl*1.4)}
      ribbon(t0,c1,c2,c3,1.7,3.6,0.2,F,{k=0,soft=true})
      ribbon(t0,c1,c2,c3,1.7,3.6,0.2,F,{k=2,off=0.45,thin=0.3,soft=true})
      for i=0,4 do local u=0.35+i*0.13; local x,y=t0[1]+(c3[1]-t0[1])*u-2,t0[2]+(c3[2]-t0[2])*u+0.6; ribbon({x+1.4,y-1.6},{x,y},{x-0.8-w*0.2,y+1.4},{max(-1.6,x-1.8-w*0.5),y+3},0.9,0.8,0.1,F,{k=i%2}) end end)
    -- 몸통: 등은 밝고 배는 어둡게. 굶주린 늑대는 배가 홀쭉하고 갈비가 보임
    local body = brush(function()
      local tuck = C.ribs and 0 or -2.4
      local pts = {B(-0.36,1),B(-0.3,5.4),B(-0.12,7.6),B(0.12,7.2),B(0.4,5.8),B(0.66,7),B(0.92,9.6),B(1.16,8.6),B(1.34,4),B(1.32,-2),B(1.14,-7),B(0.9,-8.6*bulk),B(0.64,-6.6+tuck*0.4),B(0.38,-2.6+tuck),B(0.16,-1.6+tuck),B(-0.1,-3.4),B(-0.3,-3)}
      spans(pts, function(x, y) local d = depth(x,y)+sin(x*1.7)*0.5+sin(x*0.6+1)*0.5
        plot(x, y, F[d>6 and 1 or d>1.6 and 2 or d>-3.6 and 3 or 4]) end)
      local function tuft(t, d, l, k, wd) local q = B(t,d); ribbon(q,{q[1]-l*0.4,q[2]+0.2},{q[1]-l*0.8,q[2]+0.8},{q[1]-l,q[2]+1.8},(wd or 0.6)*0.6,wd or 0.6,0.1,F,{k=k,clip=true}) end
      for i=0,21 do local a, c = hash(i,3), hash(i,8); tuft(-0.2+a*1.4, -5+c*12, 2.4+hash(i,5)*2, (i%3==0) and 1 or (i%3==1) and -1 or 0) end
      if C.ribs then for i=0,4 do local t = 0.46+i*0.105; local a, m, z = B(t+0.03,3.6-i*0.1), B(t-0.05,0), B(t+0.02,-4.4-i*0.4)
          ribbon(a,m,m,z,0.2,0.62,0.2,F,{k=2,clip=true}); local r = 0.03; ribbon(B(t+0.03+r,3),B(t-0.05+r,0),B(t-0.05+r,0),B(t+0.02+r,-3.6),0.1,0.36,0.1,F,{k=-1,clip=true}) end
        ribbon(B(-0.16,5.6),B(-0.08,4),B(0,2.4),B(0.02,0),0.3,0.7,0.2,F,{k=-1,clip=true}); ribbon(B(0.06,5),B(0.12,3),B(0.12,1),B(0.06,-1),0.2,0.7,0.2,F,{k=1,clip=true}) end
      if C.ribs then for i=0,3 do local q = B(0.1+i*0.16,(-2.4+tuck)-i*1.1); ribbon({q[1]+1,q[2]-1},{q[1],q[2]},{q[1]-0.8,q[2]+0.8},{q[1]-1.8,q[2]+1.8},0.7,0.6,0.1,F,{k=1+i%2}) end
      else for i=0,8 do local q = B(0.02+i*0.09,-3-i*0.72-(i%2)*0.3); ribbon({q[1]+1.6,q[2]-1.4},{q[1]+0.4,q[2]-0.2},{q[1]-1,q[2]+0.5},{q[1]-2.6,q[2]+0.9},1.1,1,0.1,F,{k=1+i%2}) end end end)
    -- 목 · 갈기
    local hd = p.hd; local nb = B(1.02,1.6)
    local neck = brush(function()
      local m = mid(nb, hd, 0.5)
      ribbon(nb,{m[1],m[2]-1},{m[1],m[2]-0.6},{hd[1]-1,hd[2]+0.8},7.4*bulk,6.2*bulk,4.6,F,{k=0,soft=true})
      ribbon(nb,{m[1],m[2]-1},{m[1],m[2]-0.6},{hd[1]-1,hd[2]+0.8},7.4*bulk,6.2*bulk,4.6,F,{k=2,off=0.62,thin=0.34,soft=true})
      -- 가슴 옅은 털
      for i=0,3 do local q = mid(nb, hd, 0.12+i*0.2); ribbon({q[1]+1.4,q[2]+3},{q[1]+1.2,q[2]+5},{q[1]+0.4,q[2]+6.6},{q[1]-0.8,q[2]+8.4-i*0.6},1.1,1.2,0.1,L,{k=1+i%2}) end
      -- 털 한 가닥씩: 등줄기에서 뒤로 눕고 끝이 삐죽함
      local M = C.mane
      for r=2,0,-1 do for i=(C.ribs and r==2) and 7 or 0,12 do local t = i/12; local q = mid(B(0.5,6.8), {hd[1]-3.4,hd[2]-3.6}, t); local z = hash(i+r*7,4)
        q = {q[1]+r*1.1+z, q[2]-sin(t*3.14)*1.8+r*(2.5+M*0.6)+z*0.6}; local l, up = (3.2+z*2.6)*(0.55+M*0.6), (r==0) and (1.6+(p.bristle or 0)*(0.5+z*1.5))*M or (p.bristle or 0)*(1-r*0.4)*M
        ribbon({q[1]+1.6,q[2]+0.9},{q[1]-l*0.2,q[2]-up*0.7},{q[1]-l*0.65-w*0.4,q[2]-up+r*0.5},{q[1]-l-w*0.7,q[2]-up*0.5+1+r*0.9},0.8,0.95+M*0.25,0.08,C.mfur or F,{k=(z<0.3 and 1 or z>0.78 and -1 or 0)+(r==2 and 1 or 0),soft=true}) end end end)
    local head = wolfhead(C, p, hd)
    -- 빛나는 무늬
    local mark = nothing()
    if C.mark then local M = C.mark; local lg = LGD(M.lg); stamp(mark, sh(S,M.at[1]*1.4-3,M.at[2]*1.4-2), M.rows, lg)
      if M.streak then for i=0,2 do local a, z = B(0.02+i*0.17,3.4-i*0.6), B(-0.1+i*0.17,-2.4-i*0.6); native(mark,a,mid(a,z,0.55),lg.X); native(mark,mid(a,z,0.55),z,lg.x) end end
      local cb, sb = cos(rad(p.ha or 0)), sin(rad(p.ha or 0)); if not p.flat then stamp(head, {hd[1]+(-0.4*cb-5*sb)*0.67,hd[2]+(0.4*sb-5*cb)*0.67}, M.brow, lg) end end
    return {{"leg_hind_far",hind(sh(A,2.6,0.4),p.fh,1)},{"leg_fore_far",fore(sh(S,2.4,0.6),p.ff,1)},{"tail",tail},{"body",body,0.8},{"leg_hind",hind(sh(A,0,0.6),p.nh,0),0.55},{"leg_fore",fore(sh(S,0.4,1),p.nf,0),0.6},{"mane",neck,0.4},{"mark",mark,0},{"head",head,0.45}}
  end
end

local STAND = {hip={17,37}, sho={40,36.4}, nf={41,58.6}, ff={48,58}, nh={13,58.6}, fh={21,58}, hd={56,29}, ha=-10, jaw=0, ear=0.15, tl=0, w=0}
local ATTACK = {
  {hip={15,38.6},sho={36.4,41},hd={51,38},ha=-4,ear=0.8,tl=2},
  {hip={14,40},sho={34.4,43.4},hd={48,40},ha=2,ear=1,jaw=0.25,tl=4,w=-0.4},
  {hip={23,35},sho={48,30},hd={65,24},ha=6,ear=1,jaw=1,nf={57,46},ff={62,44},nh={13,58.6},fh={20,58},tl=8,w=2.6,lift=2},
  {hip={25,36},sho={50.6,33.4},hd={67.4,31},ha=-16,ear=1,jaw=0.1,nf={59,54},ff={64,52.6},nh={14,58.4},fh={21,57.6},tl=9,w=3,lift=1},
  {hip={23,37.6},sho={46.6,38.6},hd={62,36},ha=-20,ear=0.8,jaw=0.1,nf={51,58.6},ff={57,58},nh={16,58.6},fh={23,58},tl=5,w=1.6},
  {hip={19.4,37.6},sho={42.6,37.6},hd={58,31},ha=-12,ear=0.4,tl=2,w=0.4}}
-- 털에서 날리는 재 (강한 몹). n = 되풀이 자리 0~1
local ASHC = {hex("#C8C0B4"), hex("#8E8884"), hex("#5E5A5C")}
local function flakes(n, much) local im = Image(W,H,ColorMode.RGB)
  for i=1,much do local a, c = hash(i,3), hash(i,11); local t = (n+c)%1; local q = tp{12+a*44-t*9+sin((t+a)*6.3)*1.6, 38-hash(i,7)*12-t*20}
    local X, Y = floor(q[1]), floor(q[2]); if X>=0 and Y>=0 and X<W-1 and Y<H and t<0.92 then im:drawPixel(X,Y,ASHC[t<0.4 and 1 or t<0.7 and 2 or 3]); if i%3==0 and t<0.6 then im:drawPixel(X+1,Y,ASHC[3]) end end end
  return im end
function wolf_sequence(name)
  local ash = WOLF[name].ash
  local B0, fr = P(STAND, WOLF[name].pose), {}
  local function add(p, t, f) fr[#fr+1] = {p, t, f} end
  for i=0,7 do local ph = i/8*2*pi; local s = (1-cos(ph))*0.5
    add(P(B0,{sho=sh(B0.sho,0,s*1.1),hip=sh(B0.hip,0,s*0.7),hd=sh(B0.hd,-s*0.3,s*1.7),ha=B0.ha-s*2,tl=B0.tl+sin(ph)*0.9,w=sin(ph)*0.5,blink=(i==6)}),.14,ash and flakes(i/8,16)) end
  local k = {}; for i, o in ipairs(ATTACK) do k[i] = P(B0, o) end
  local T = TIME.attack
  local function bite(n) return fx(function()
    if n==1 then crescent({70,31},13,72,-20,2.2,ICE); crescent({70,25},13,-72,20,1.8,ICE) elseif n==2 then crescent({72,30},12,40,-30,1,ICE) end; drops(78,31,9,n,GOUT,2) end) end
  add(lerp(B0,k[1],0.6),T[1]); add(k[1],T[2]); add(lerp(k[1],k[2],0.7),T[3]); add(k[2],T[4])
  add(k[3],T[5],bite(1)); add(k[4],T[6],bite(2)); add(P(k[4],{hd=sh(k[4].hd,-0.6,1.4),ha=-22,w=2}),T[7],bite(3)); add(lerp(k[4],k[5],0.6),T[8]); add(k[5],T[9])
  add(lerp(k[5],k[6],0.6),T[10]); add(k[6],T[11]); add(lerp(k[6],B0,0.6),T[12])
  for i=0,7 do local t = i/8*2*pi
    local function foot(u, q) return {q[1]+cos(u)*6.4, q[2]-max(0,-sin(u))*4.6} end
    add(P(B0,{nf=foot(t,{42,58.6}),fh=foot(t+0.35,{19,58}),ff=foot(t+pi,{46,58}),nh=foot(t+pi+0.35,{15,58.6}),
      hip=sh(B0.hip,0.6,abs(cos(t))*1.0),sho=sh(B0.sho,0.6,abs(sin(t))*1.0),hd=sh(B0.hd,1.6,0.6+sin(t*2)*0.7),tl=3+sin(t)*1.2,w=1.3+sin(t*2)*0.4,ear=0.35}),.1,ash and flakes(i/8,16)) end
  local hurt = P(B0,{hip={15,39.6},sho={35,38.6},hd={47,27},ha=26,jaw=0.7,ear=1,tl=-1,w=-1.6,blink=true,nf={39,58.6},ff={46,57}})
  local function spurt(n) return fx(function() drops(46,33,8,n,GOUT,5) end) end
  add(hurt,.06,spurt(1)); add(P(hurt,{sho={34,39.4},ha=30}),.12,spurt(2)); local z = lerp(hurt,B0,0.6); z.blink=nil; add(z,.1,spurt(3))
  -- 쓰러짐: 앞다리가 꺾이고 옆으로 무너짐
  local D = P(B0,{hip={18,51.4},sho={41,51},hd={56,54},ha=-8,jaw=0.3,ear=0.8,tl=-4,blink=true,flat=true,nf={54,58.6},ff={57,56.6},nh={33,58.6},fh={36,56.8},w=0,down=true})
  add(P(B0,{hip={17,40},sho={40,43},hd={53,41},ha=-24,jaw=0.4,ear=1,blink=true,nf={45,58.6},ff={50,58}}),.1)
  add(P(B0,{hip={17,45},sho={41,49.6},hd={56,50},ha=-16,jaw=0.3,ear=1,blink=true,nf={50,58.6},ff={54,57.4},nh={20,58.6},fh={27,58},tl=2}),.1)
  add(P(D,{hip={18,50.6},hd={56,53.2},w=-0.6,tl=0}),.12); add(D,.6)
  local tags = {}; for i, t in ipairs(BASE_TAGS) do tags[i] = t end
  if WOLF[name].boss then
    -- 큰 기술: 모으기 (cast 4장 되풀이, 털을 곤두세우고 몸을 떪) → 내려치기 (strike 6장, 첫 장에 닿음)
    for i=0,3 do local t = (i%2==0) and 0.5 or -0.5
      add(P(k[2],{hip={14,40.6},sho={34+t,44},hd={47.4+t,39+(i%2)},ha=6,jaw=0.45,bristle=1+(i%2)*0.35,w=-1-t,tl=8+i%2}),.12,ash and flakes(i/4,34) or gather(i,{40,30},hex("#E8F6FF"),hex("#7FB8E8"),34)) end
    local function smash(n) return fx(function()
      if n==1 then for i=0,2 do crescent({60,36+i*4},30-i*2,62,-46,3-i*0.7,ICE) end elseif n==2 then for i=0,2 do crescent({58,37+i*4},30-i*2,20,-58,1.3,ICE) end end
      if n<4 then drops(72,45,11,n,GOUT,2); for i=0,9 do local x, z = 48+i*4, hash(i,6); ball(x+(x-68)*0.08*n, 59.4-n*(0.6+z*1.5), (1.5+z)/n^0.5, (1+z*0.8)/n^0.5, RUST, 2+i%2) end end end) end
    add(P(k[3],{hip={25,33},sho={50,27.6},hd={67,24},ha=10,bristle=1}),.06,smash(1)); add(P(k[4],{sho={51,38},hd={67,40},ha=-24,nf={59,58.6},ff={65,58},bristle=0.8}),.08,smash(2))
    add(P(k[4],{sho={50.4,40},hd={66,42},ha=-26,nf={59,58.6},ff={65,58},bristle=0.5}),.16,smash(3)); add(k[5],.1); add(k[6],.1); add(lerp(k[6],B0,0.6),.1)
    tags[6], tags[7] = {"cast",36,39}, {"strike",40,45} end
  output(name, fr, tags)
end
for n in pairs(WOLF) do FIG[n] = wolf(n) end
