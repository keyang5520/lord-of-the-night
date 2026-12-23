-- 일러스트 관절 인형: 원본 그림을 부위(다각형)로 떼어 회전 · 확대한 뒤 도트로 줄인다
local pc = app.pixelColor
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local Q = 4  -- 원본을 1/4 로 줄여 둔 표본
local function inside(poly, x, y)
  local r, j = false, #poly
  for i=1,#poly do local a, b = poly[i], poly[j]
    if (a[2]>y) ~= (b[2]>y) and x < (b[1]-a[1])*(y-a[2])/(b[2]-a[2])+a[1] then r = not r end
    j = i end
  return r
end
function loadart(path, drop)
  local im = Image{fromFile=path}; local w, h = im.width, im.height
  local bg, st = {}, {}
  local R, Gr, B = {}, {}, {}
  for y=0,h-1 do for x=0,w-1 do local c, i = im:getPixel(x,y), y*w+x; R[i]=pc.rgbaR(c); Gr[i]=pc.rgbaG(c); B[i]=pc.rgbaB(c) end end
  local function lt(i, t) return R[i]>=t and Gr[i]>=t and B[i]>=t end
  local function push(x,y) if x>=0 and y>=0 and x<w and y<h then local i=y*w+x; if not bg[i] and lt(i,232) then bg[i]=true; st[#st+1]=i end end end
  for x=0,w-1 do push(x,0); push(x,h-1) end
  for y=0,h-1 do push(0,y); push(w-1,y) end
  while #st>0 do local i=st[#st]; st[#st]=nil; local x,y=i%w,i//w; push(x+1,y); push(x-1,y); push(x,y+1); push(x,y-1) end
  for i=0,w*h-1 do if lt(i,251) then bg[i]=true end end
  local A = {w=w//Q, h=h//Q, r={}, g={}, b={}, a={}, src=im}
  for Y=0,A.h-1 do for X=0,A.w-1 do
    local r,g,b,n = 0,0,0,0
    for y=Y*Q,Y*Q+Q-1 do for x=X*Q,X*Q+Q-1 do local i=y*w+x
      if not bg[i] and not (bg[i+1] or bg[i-1] or bg[i+w] or bg[i-w]) then r=r+R[i]; g=g+Gr[i]; b=b+B[i]; n=n+1 end end end
    local k = Y*A.w+X
    if n>=6 and not (drop and drop(X*Q, Y*Q, r/n, g/n, b/n)) then A.r[k],A.g[k],A.b[k],A.a[k] = r/n,g/n,b/n,1 end
  end end
  return A
end
-- 부위 나누기: 먼저 적힌 부위가 픽셀을 가져간다. 다각형 없는 부위 = 나머지
function cut(A, parts)
  local own = {}
  for Y=0,A.h-1 do for X=0,A.w-1 do local k=Y*A.w+X
    if A.a[k] then for _, p in ipairs(parts) do
      if (not p.poly or inside(p.poly, X*Q+2, Y*Q+2)) and (not p.when or p.when(X*Q,Y*Q,A.r[k],A.g[k],A.b[k])) then own[k]=p.name; break end end end
  end end
  A.own = own
end
-- 부위 그리기. at = 원본 pivot 이 놓일 픽셀 좌표, s = 배율, deg = 회전(반시계 +), flip
function piece(im, A, name, pivot, at, s, deg, flip, o)
  o = o or {}
  local a = math.rad(deg or 0); local ca, sa = math.cos(a), math.sin(a)
  local sx, sy = s*(o.sx or 1), s*(o.sy or 1)
  local names = type(name)=="table" and name or {[name]=true}
  local x0,y0,x1,y1 = o.x0 or 0, o.y0 or 0, W-1, H-1
  local tmp = {}
  for y=y0,y1 do for x=x0,x1 do
    local r,g,b,n = 0,0,0,0
    for j=0,3 do for i=0,3 do
      local X, Y = x+(i+0.5)/4-at[1], y+(j+0.5)/4-at[2]
      if o.warp then X, Y = o.warp(X, Y) end
      local u, v = X*ca-Y*sa, X*sa+Y*ca
      if flip then u = -u end
      local px, py = pivot[1]+u/sx, pivot[2]+v/sy
      local k = floor(py/Q)*A.w+floor(px/Q)
      if px>=0 and py>=0 and px<A.w*Q and names[A.own[k]] then r=r+A.r[k]; g=g+A.g[k]; b=b+A.b[k]; n=n+1 end
    end end
    if n>=(o.min or 8) then tmp[y*W+x]={r/n,g/n,b/n} end
  end end
  local K, sat, gam = o.sharp or 0.75, o.sat or 1.18, o.gam or 0.92
  for k, c in pairs(tmp) do
    local m, q = {0,0,0}, 0
    for _, d in ipairs{1,-1,W,-W} do local e=tmp[k+d]; if e then m[1]=m[1]+e[1]; m[2]=m[2]+e[2]; m[3]=m[3]+e[3]; q=q+1 end end
    local v = {}
    for i=1,3 do v[i] = q>0 and c[i]+(c[i]-m[i]/q)*K or c[i] end
    if o.zone then local r,g,b = c[1],c[2],c[3]; local L=(r+g+b)/3; local z
      if b>=r*0.98 and b>=g*0.98 then z={0.80,0.92,1.34} elseif g>=r*0.97 and g>b*1.02 then z = b>r and {0.66,1.12,1.12} or {0.76,1.12,0.66}
      elseif r>b*1.35 and L<140 then z={1.18,0.92,0.68} elseif L>120 then z={1.06,1.05,1.04} end
      if z then for i=1,3 do v[i]=v[i]*z[i] end end end
    local gray = (v[1]*3+v[2]*6+v[3])/10
    for i=1,3 do local z = max(0, gray+(v[i]-gray)*sat); z = 255*(z/255)^gam; z = 100+(z-100)*(o.con or 1.12); v[i]=floor(max(0,min(255,z))+0.5) end
    im:drawPixel(k%W, k//W, pc.rgba(v[1],v[2],v[3],255))
  end
  return im
end
-- 부위 위의 점이 옮겨 간 자리 (관절 잇기)
function follow(pivot, at, s, deg, flip, q)
  local a = math.rad(deg or 0); local u, v = (q[1]-pivot[1])*s, (q[2]-pivot[2])*s
  if flip then u = -u end
  return {at[1]+u*math.cos(a)+v*math.sin(a), at[2]-u*math.sin(a)+v*math.cos(a)}
end
-- 캐릭터마다 색을 n 개로 정리
function palette(ims, n)
  local cnt, list = {}, {}
  for _, im in ipairs(ims) do for y=0,H-1 do for x=0,W-1 do local c=im:getPixel(x,y); if pc.rgbaA(c)>0 then cnt[c]=(cnt[c] or 0)+1 end end end end
  for c, k in pairs(cnt) do list[#list+1]={pc.rgbaR(c),pc.rgbaG(c),pc.rgbaB(c),k^0.6} end
  table.sort(list, function(a,b) return a[1]*3+a[2]*6+a[3] < b[1]*3+b[2]*6+b[3] end)
  local C = {}
  for i=1,n do local q=list[max(1,floor((i-0.5)/n*#list)+1)]; C[i]={q[1],q[2],q[3]} end
  for it=1,9 do
    local S = {}; for i=1,n do S[i]={0,0,0,0} end
    for _, q in ipairs(list) do local bi, bd = 1, 1e9
      for i, c in ipairs(C) do local d=2*(q[1]-c[1])^2+4*(q[2]-c[2])^2+3*(q[3]-c[3])^2; if d<bd then bi,bd=i,d end end
      local s=S[bi]; s[1]=s[1]+q[1]*q[4]; s[2]=s[2]+q[2]*q[4]; s[3]=s[3]+q[3]*q[4]; s[4]=s[4]+q[4] end
    for i=1,n do if S[i][4]>0 then C[i]={S[i][1]/S[i][4],S[i][2]/S[i][4],S[i][3]/S[i][4]} end end
  end
  return C
end
function apply(im, C, memo)
  for y=0,H-1 do for x=0,W-1 do local c=im:getPixel(x,y)
    if pc.rgbaA(c)>0 then
      if not memo[c] then local bi, bd = 1, 1e9; local r,g,b=pc.rgbaR(c),pc.rgbaG(c),pc.rgbaB(c)
        for i, q in ipairs(C) do local d=2*(r-q[1])^2+4*(g-q[2])^2+3*(b-q[3])^2; if d<bd then bi,bd=i,d end end
        memo[c]=pc.rgba(floor(C[bi][1]+0.5),floor(C[bi][2]+0.5),floor(C[bi][3]+0.5),255) end
      im:drawPixel(x,y,memo[c]) end end end
  return im
end

-- 외톨이 픽셀을 이웃 색 덩어리에 합쳐 면을 또렷하게
function cluster(im, C, memo, passes)
  apply(im, C, memo)
  for _=1,passes or 2 do local s = im:clone()
    for y=1,H-2 do for x=1,W-2 do local c = s:getPixel(x,y)
      if pc.rgbaA(c)>0 then local cnt, best, bn, same = {}, nil, 0, 0
        for j=-1,1 do for i=-1,1 do if i~=0 or j~=0 then local q=s:getPixel(x+i,y+j)
          if q==c then same=same+1 elseif pc.rgbaA(q)>0 then cnt[q]=(cnt[q] or 0)+1; if cnt[q]>bn then best,bn=q,cnt[q] end end end end end
        if same<=1 and bn>=3 then im:drawPixel(x,y,best) end end end end end
  return im
end