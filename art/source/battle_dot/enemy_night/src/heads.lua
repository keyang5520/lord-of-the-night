-- 적 머리. 좌표: 턱 끝 (0,0), 위가 -, 오른쪽을 비스듬히 봄 (얼굴 x -6~8, 이마 -15, 정수리 -24)
EHEAD = {}; HSC = 1
function head(name, p, y) HSC = 1; return headart(name, tp0{34+(p.u or 0)+(p.hd or 0), (y or 21)+(p.b or 0)+(p.hy or 0)}, p.ha or -(p.u or 0)*1.6-(p.hd or 0)*2, p, p.ph or 0, (p.w or 0)*0.14) end
function headart(name, chin, deg, p, ph, fl)
  px_space(); local ca, sa = cos(rad(deg)), sin(rad(deg)); local HS = 0.92*CK*HSC
  local E = {p=p, fl=fl, ph=ph, sw=sin(ph)*0.7}
  function E.h(x, y) x, y = x*HS, y*HS; return {chin[1]+x*ca+y*sa, chin[2]-x*sa+y*ca} end
  local h = E.h
  function E.R(a,b,c,d,w0,w1,w2,rp,o) ribbon(h(a[1],a[2]),h(b[1],b[2]),h(c[1],c[2]),h(d[1],d[2]),w0*HS,w1*HS,w2*HS,rp,o) end
  function E.B(x,y,rx,ry,rp,k) local q=h(x,y); ball(q[1],q[2],rx*HS,ry*HS,rp,k) end
  function E.S(pts,c) local r={}; for i,q in ipairs(pts) do r[i]=h(q[1],q[2]) end; shape(r,c) end
  function E.LK(a,b,c,d,w,rp,o) o=o or {}; E.R(a,b,c,d,w*0.8,w*1.08,0.15,rp,{k=o.k,shine=o.shine,soft=true}) end
  local R, B, SS, LK = E.R, E.B, E.S, E.LK
  function E.face(sk)
    SS({{-6,-15.6},{7.8,-15.6},{8.4,-9},{7.9,-5},{6.6,-2},{4.4,0},{2.2,0.4},{0,-0.4},{-3.4,-3},{-5.6,-6.6},{-6.2,-10}}, sk[3])
    SS({{-5.2,-15.6},{7.8,-15.6},{8.4,-9},{7.8,-5},{6.2,-2.2},{4,-0.6},{2,-0.5},{-1.6,-3.6},{-4,-7},{-4.8,-10}}, sk[2])
    SS({{-2.8,-13},{7.4,-13},{7.8,-9},{7,-5.4},{5.2,-3},{2.6,-2.6},{-0.6,-5},{-2.4,-8}}, sk[1])
    SS({{-5.8,-15.6},{7.6,-15.6},{8.2,-12.8},{5,-12},{1,-12.4},{-3,-11.8},{-6,-12.2}}, sk[2]) end
  function E.ear(sk) R({-6.8,-9.6},{-8.4,-9.4},{-8,-6.6},{-6.2,-6},0.9,1.4,0.7,sk,{k=1}) end
  function E.bald(sk) B(0,-14,8.6,8.4,sk,0); R({-6,-18},{-3.4,-21},{0,-21.8},{2,-21.6},0.5,1,0.3,sk,{k=-1}) end
  -- 수염: len 길이, w 폭
  function E.beard(rp, len, n, o) o = o or {}; n = n or 8
    for i=0,n do local t = i/n; local x = -5.4+13.2*t; local y = -5.2+sin(t*3.14)*3.2; local L = (len or 2.8)*(0.35+0.75*sin(t*3.14))+(i%2)*1.1
      R({x,y-(i<2 and 3 or i>n-1 and 2 or 0.2)},{x+0.1,y+L*0.3},{x*0.86+0.5,y+L*0.65},{x*(o.taper or 0.8)+0.7-fl*len*0.3,y+L},1.25,1.4,0.2,rp,{k=(i%3==1) and -1 or (i%3==2) and 1 or 0,soft=true}) end
    if not o.nomus then R({-0.6,-3},{1.2,-4.6},{2.6,-4.6},{3,-4},0.5,0.95,0.6,rp,{k=-1}); R({6.8,-2.8},{5.4,-4.6},{4,-4.6},{3.2,-4},0.5,0.85,0.6,rp,{k=0}) end end
  function E.mouth(sk) if p.atk then SS({{0.6,-2.8},{5.6,-3},{5,-0.4},{1.8,-0.2}}, hex("#3A1218")); SS({{1.2,-2.9},{5,-3},{4.8,-2.1},{1.6,-2}}, hex("#D8CCA8")) else R({1,-2},{2.4,-1.5},{3.6,-1.6},{5,-2.2},0.3,0.4,0.3,sk,{k=4}) end end
  function E.sidehair(rp, n, l) for i=0,(n or 3) do LK({-5,-13+i*0.6},{-8.8,-10+i},{-8.8+i*0.8,-5},{-9+i*1.5-fl*3+sin(ph)*0.3,(l or 0)+i*0.6},1.7,rp,{k=i%2}) end end
  function E.crown(rp, o) o = o or {}; local cr = {o.x or 3,-21.4}   -- 정수리에서 넘긴 머리
    for i=0,6 do local t=i/6; LK({cr[1]-t*1.4,cr[2]+t*0.4},{-2-t*3.4,-24.4+t*3.4},{-9-t*0.8,-19+t*4.4},{-9.4+t*3.2,-11+t*(o.back or 5)},1.75,rp,{k=(i%3==2) and 1 or 0,shine={0.3,0.5}}) end
    for i,q in ipairs(o.bang or {{-5,-10,1.3},{-2.4,-13,1.1},{1,-14.4,1},{5.6,-14,1},{8.4,-10.6,1.2}}) do LK(cr,{3+q[1]*0.35,-22.4},{q[1]*1.1+0.4,-18},{q[1],q[2]},q[3],rp,{k=i%2,shine={0.26,0.46}}) end end
  function E.hoodback(rp) B(-0.6,-12.4,11.2,12,rp,1); R({0,-22.4},{-5,-24.4},{-9,-23},{-12-fl*2,-18.6},2.6,2.2,0.3,rp,{k=0}); SS({{-7,-15.4},{-3,-18.4},{5,-18.2},{9,-14.6},{9.4,-7},{7,-1},{2,1.4},{-4,-1.6},{-7.4,-7}}, rp[5]) end
  function E.hoodrim(rp) R({-3,2},{-10,-3},{-11,-13},{-5,-19},1.8,2.7,2.2,rp,{k=0}); R({-5,-19},{0,-22.6},{7,-21},{9.6,-14},2.3,2.6,1.9,rp,{k=0}); R({9.6,-14},{11.6,-8},{9.4,-1},{4.6,2.4},1.9,2,1.3,rp,{k=1})
    R({-4.6,-16.6},{0,-20},{6,-18.8},{8,-14},0.4,0.5,0.4,rp,{k=3}); R({-4,0},{-8.6,-4},{-8.8,-12},{-4.6,-16.6},0.4,0.5,0.4,rp,{k=3}); for i=0,2 do R({-3-i*2.4,-22+i*1.4},{-7-i*1.6,-19+i*2},{-10-i*0.5,-13+i*3},{-9.6+i*0.6,-6+i*3},0.5,0.6,0.3,rp,{k=i%2==0 and -1 or 2}) end end
  function E.shade(c, y) SS({{-5.8,-15.6},{8,-15.6},{8.2,y or -11.6},{2,(y or -11.6)-0.6},{-5.8,y or -11.6}}, c) end
  -- 챙 달린 쇠모자 (kettle)
  function E.kettle(rp, trim) B(0,-16.4,8.6,7.4,rp,0); R({1.6,-23.6},{3.4,-21},{4,-18},{3.8,-15},0.5,0.6,0.5,rp,{k=-1}); R({-11.4,-13.4},{-4,-15.6},{5,-15.6},{12,-13.8},1.3,2.1,1.2,rp,{k=0}); R({-11,-12.4},{-4,-13.8},{5,-13.8},{11.6,-12.8},0.5,0.6,0.5,rp,{k=3}); R({-10.6,-14.6},{-4,-16.8},{4,-16.8},{10,-15},0.35,0.4,0.3,rp,{k=-1}); R({-6,-20},{-4,-22},{-2,-22.6},{0,-22.6},0.5,0.8,0.3,rp,{k=-2}); if trim then R({-8.4,-17},{-3,-18.2},{4,-18.2},{8.6,-17},0.5,0.6,0.5,trim) end end
  -- 넓은 챙 모자
  function E.hat(rp, band, o) o = o or {}; SS({{-6.4,-16},{-5.6,-23},{-2,-25.4},{1.4,-24.2},{4.8,-25.2},{7.2,-22},{7.8,-16}}, rp[2]); SS({{2.4,-24.4},{4.8,-25.2},{7.2,-22},{7.8,-16},{3.4,-16}}, rp[3]); SS({{-5.8,-17},{-5.2,-22},{-2.6,-24.4},{-2.6,-17}}, rp[1]); R({1.2,-24.2},{0.8,-22},{1.2,-20},{1,-18},0.4,0.6,0.2,rp,{k=2})
    R({-6.6,-17},{-2,-16},{4,-16},{8,-17},0.9,1.1,0.9,band,{k=0}); R({-14-(o.wide or 0),-12.6-fl},{-6,-17.4},{6,-17.4},{15+(o.wide or 0),-12.4},0.7,1.7,0.6,rp,{k=0}); R({-13,-12},{-6,-15.6},{6,-15.6},{14,-12},0.4,0.8,0.4,rp,{k=2}) end
  -- 둥근 밀짚모자
  function E.straw(rp, band) R({-13.6,-12.4-fl},{-6,-16.6},{6,-16.6},{14.4,-12.6},0.7,1.9,0.6,rp,{k=0}); B(0.4,-17.4,7,5.6,rp,0); R({-6.6,-16.4},{-2,-15.2},{4,-15.2},{7.6,-16.4},0.9,1.1,0.9,band,{k=1}); for i=0,4 do R({-11+i*5,-14.6},{-10+i*5,-14.4},{-9+i*4.6,-14.8},{-8+i*4.4,-15.2},0.2,0.3,0.1,rp,{k=2}) end; for i=0,3 do R({-4.6+i*3,-21.4+abs(i-1.5)},{-4+i*2.8,-20},{-3.8+i*2.8,-19},{-3.6+i*2.8,-18},0.2,0.3,0.1,rp,{k=2,clip=true}) end end
  clear(); local rs, lg, ax, ay = EHEAD[name](E); local im = resolve(); clear(); body_space()
  if rs and not p.noface then local q = h(ax or -4.6, ay or -13.2); if XF then q = {XF(q[1],q[2])} end; rows(im, floor(q[1]+0.5), floor(q[2]+0.5), rs, lg) end
  if E.after and not p.noface then E.after(im, function(x, y, c) local q = h(x,y); if XF then q = {XF(q[1],q[2])} end; pset(im,q[1],q[2],c) end) end
  return im
end
-------------------------------- 표정. 눈 감기 · 공격은 여기서 바꿔 줌
local FC = {
  angry={".............",".bbb.....bbb.","...bbb.bbb...",".EEE....EE...",".WiH....iH...","..qq....qq...",".......qq.x..","......sss.x.."},
  calm ={".............",".bbb.....bb..","...bb..bb....",".EEE....EE...",".WiH....iH...","..q.....q....",".......q.....","......ss....."},
  old  ={"..q..q..q....",".bbb.....bbb.","...bb..bbb...",".EEE....EE...",".WiH....iH...",".qqq....qqq..","..q....q..q..","......ss..q.."},
  fear ={"...bb...bb...",".bb.......bb.",".............",".EEE....EEE..",".WiW....WiW..",".WWW....WWW..","..qq...q.q...","......ss....."}}
function facing(kind, p) local f = FC[kind]; if p.blink then f = {f[1],f[2],f[3],".............",".EEE....EE...",f[6],f[7],f[8]} elseif p.atk and kind~="fear" then f = {".bb.......bb.",".bbbb...bbb..","...bbb.bbb...",f[4],f[5],f[6],f[7],f[8]} end; return f end
function TN(b, i, H, o) local t = {b=b,E="#201414",i=i,H=H,W="#E8DCC8",q="#8E5E46",s="#6E4434",x="#D8A088"}; for k,v in pairs(o or {}) do t[k]=v end; return LGD(t) end
