-- hero 의 붓에 night 의 면 칠하기를 더함.
-- 곡선 붓: 4배 크기로 칠하고, 픽셀마다 가장 많은 색을 골라 줄인다 (흐려지지 않음)
W, H, SS = 144, 116, 4
G, OX, OY = 1.5, 6, 18   -- 그리는 좌표(night 72x64) → 픽셀. 발 기준점 (32,60) → (54,108)
function body_space() G, OX, OY = 1.5, 6, 18 end
function px_space() G, OX, OY = 1, 0, 0 end
function tp(q) return {q[1]*1.5+6, q[2]*1.5+18} end
local WW, HH = W*SS, H*SS
local pc = app.pixelColor
local floor, max, min, sqrt, abs = math.floor, math.max, math.min, math.sqrt, math.abs
buf = {}
function clear() buf = {} end
function hex(s) return pc.rgba(tonumber(s:sub(2,3),16), tonumber(s:sub(4,5),16), tonumber(s:sub(6,7),16), 255) end
function ramp(...) local r = {}; for i, s in ipairs{...} do r[i] = hex(s) end; return r end
local clip = false
local function plot(x, y, c)
  local X, Y = floor((x*G+OX)*SS), floor((y*G+OY)*SS)
  if X>=0 and Y>=0 and X<WW and Y<HH then local i=Y*WW+X; if not clip or buf[i] then buf[i] = c end end
end
local LX, LY = -0.6, -0.8
local function level(l, k)
  local i = l>0.62 and 1 or l>-0.08 and 2 or l>-0.55 and 3 or l>-0.9 and 4 or 5
  return max(1, min(5, i + (k or 0)))
end
-- 가닥: 베지어 4점, 시작/중간/끝 반폭. o.k = 어둡게, o.shine = {t0,t1} 윤기 띠
function ribbon(a, b, c, d, w0, wm, w1, rp, o)
  o = o or {}; clip = o.clip
  local len = abs(b[1]-a[1])+abs(b[2]-a[2])+abs(c[1]-b[1])+abs(c[2]-b[2])+abs(d[1]-c[1])+abs(d[2]-c[2])
  local n = max(8, floor(len*SS*G*1.1))
  for i=0,n do
    local t = i/n; local u = 1-t
    local x = u*u*u*a[1]+3*u*u*t*b[1]+3*u*t*t*c[1]+t*t*t*d[1]
    local y = u*u*u*a[2]+3*u*u*t*b[2]+3*u*t*t*c[2]+t*t*t*d[2]
    local dx = 3*u*u*(b[1]-a[1])+6*u*t*(c[1]-b[1])+3*t*t*(d[1]-c[1])
    local dy = 3*u*u*(b[2]-a[2])+6*u*t*(c[2]-b[2])+3*t*t*(d[2]-c[2])
    local m = max(0.001, sqrt(dx*dx+dy*dy)); local nx, ny = -dy/m, dx/m
    local w = u*u*w0 + 2*u*t*(2*wm-(w0+w1)/2) + t*t*w1
    if o.off then x = x+nx*o.off*w; y = y+ny*o.off*w; w = w*(o.thin or 0.25) end
    if w > 0 then
      local st = 0.55/SS/G
      for s=-w,w,st do
        local v = s/w
        local l = (nx*LX+ny*LY)*v*1.05
        if o.soft then l = l*0.55+0.12 end
        local k = o.k or 0
        if o.shine and t>o.shine[1] and t<o.shine[2] and abs(v)<0.75 then k = k-1 end
        if o.fade and t>o.fade then k = k+1 end
        plot(x+nx*s, y+ny*s, rp[level(l, k)])
      end
    end
  end
  clip = false
end
-- 머리 한 묶음: 본 가닥 + 안쪽 밝은 결 · 어두운 결
function lock(a, b, c, d, w0, wm, w1, rp, o)
  o = o or {}; local k = o.k or 0
  ribbon(a,b,c,d,w0,wm,w1,rp,{k=k,shine=o.shine,fade=o.fade,soft=true})
  if wm > 0.9 then
    ribbon(a,b,c,d,w0,wm,w1,rp,{k=k+1,off=0.42,thin=0.2,soft=true})
    ribbon(a,b,c,d,w0,wm,w1,rp,{k=k-1,off=-0.38,thin=0.22,soft=true,shine=o.shine})
  end
end
-- 핏자국: 이미 칠한 곳 위에만 번지고 흘러내림
GORE = ramp("#E8303C","#B81624","#8A0E1C","#5E0A16","#3A060E")
function gore(x, y, r, seed)
  for i=0,5 do local a = seed*1.7+i*1.1; local q = r*(0.35+((i*3+seed)%4)*0.22)
    local px, py = x+math.cos(a)*q, y+math.sin(a)*q*0.8
    ribbon({px,py},{px,py},{px+math.cos(a)*0.8,py+0.5},{px+math.cos(a)*1.6,py+math.sin(a)},r*0.36,r*0.3,0.1,GORE,{clip=true,k=i%2}) end
  for i=0,2 do local px = x-r*0.5+i*r*0.5
    ribbon({px,y},{px,y+r},{px+0.2,y+r*1.6},{px,y+r*(1.6+((i+seed)%3)*0.9)},0.5,0.42,0.3,GORE,{clip=true,k=1}) end
end
function dot(x, y, r, rp, k) ribbon({x-0.01,y},{x,y},{x,y},{x+0.01,y},r,r,r,rp,{k=k}) end
function ball(cx, cy, rx, ry, rp, k)
  local q = SS*G
  for Y=floor((cy-ry)*q),floor((cy+ry)*q) do for X=floor((cx-rx)*q),floor((cx+rx)*q) do
    local u, v = ((X+0.5)/q-cx)/rx, ((Y+0.5)/q-cy)/ry
    if u*u+v*v<=1 then plot((X+0.5)/q, (Y+0.5)/q, rp[level(u*LX+v*LY, k)]) end
  end end
end
local function spans(pts, fn)
  local q = SS*G
  local y0, y1 = 1e9, -1e9
  for _, p in ipairs(pts) do y0, y1 = min(y0,p[2]), max(y1,p[2]) end
  for Y=floor(y0*q),floor(y1*q)+1 do local y, xs = (Y+0.5)/q, {}
    for i=1,#pts do local a, b = pts[i], pts[i%#pts+1]
      if (a[2]<=y and b[2]>y) or (b[2]<=y and a[2]>y) then xs[#xs+1] = a[1]+(y-a[2])*(b[1]-a[1])/(b[2]-a[2]) end end
    table.sort(xs)
    for i=1,#xs-1,2 do local l, r = xs[i], xs[i+1]
      for X=floor(l*q),floor(r*q) do local x=(X+0.5)/q; fn(x, y, (x-l)/max(0.01,r-l), r-l) end end
  end
end
function shape(pts, c) spans(pts, function(x,y) plot(x,y,c) end) end
-- 큰 면: night 처럼 왼쪽 위 달빛 기준으로 넓은 명암 띠 3~4개만
function mass(pts, rp, o)
  o = o or {}; clip = o.clip
  spans(pts, function(x, y, u, w)
    local v = u + 0.05*math.sin(y*0.55+(o.ph or 0))
    local i = (v<0.1 and w>3) and 1 or v<0.5 and 2 or v<0.82 and 3 or 4
    plot(x, y, rp[max(1,min(5,i+(o.k or 0)))]) end)
  clip = false
end
function resolve()
  local im = Image(W, H, ColorMode.RGB)
  for y=0,H-1 do for x=0,W-1 do
    local cnt, n, best, bn = {}, 0, nil, 0
    for j=0,SS-1 do for i=0,SS-1 do
      local c = buf[(y*SS+j)*WW + x*SS+i]
      if c then n = n+1; cnt[c] = (cnt[c] or 0)+1; if cnt[c]>bn then best, bn = c, cnt[c] end end
    end end
    if n >= 7 then im:drawPixel(x, y, best) end
  end end
  return im
end
local function mix(c, t, k)
  local function f(a, b) return floor(a+(b-a)*k+0.5) end
  return pc.rgba(f(pc.rgbaR(c),pc.rgbaR(t)), f(pc.rgbaG(c),pc.rgbaG(t)), f(pc.rgbaB(c),pc.rgbaB(t)), 255)
end
local function on(im,x,y) return x>=0 and y>=0 and x<W and y<H and pc.rgbaA(im:getPixel(x,y))>0 end
-- 전체 실루엣에만: 달빛(왼쪽 위) · 모닥불(오른쪽) 테두리 빛 + 짙은 외곽선, 아래는 어둠
MOON, INK = hex("#9FB0DC"), hex("#0A080D")
function light(im)
  local s = im:clone()
  for y=0,H-1 do for x=0,W-1 do if on(s,x,y) then
    local c = s:getPixel(x,y)
    if y > 70 then local k = 1-0.34*(y-70)/38; c = pc.rgba(floor(pc.rgbaR(c)*k),floor(pc.rgbaG(c)*k),floor(min(255,pc.rgbaB(c)*k*1.07)),255) end
    if not on(s,x-1,y) and on(s,x+1,y) and on(s,x+2,y) and y<84 then c = mix(c, MOON, 0.2) end
    im:drawPixel(x,y,c)
  end end end
  for y=0,H-1 do for x=0,W-1 do
    if not on(s,x,y) and (on(s,x-1,y) or on(s,x+1,y) or on(s,x,y-1) or on(s,x,y+1)) then im:drawPixel(x,y,INK) end
  end end
  return im
end
function rows(im, x, y, rs, lg)
  for r, s in ipairs(rs) do for c=1,#s do local ch = s:sub(c,c)
    if ch ~= "." and lg[ch] and x+c-1>=0 and x+c-1<W and y+r-1>=0 and y+r-1<H then im:drawPixel(x+c-1, y+r-1, lg[ch]) end end end
end
BG = pc.rgba(20,34,36,255)
function big(ims, cols, S, out)
  local n = floor((#ims+cols-1)/cols)
  local o = Image(cols*W*S, n*H*S, ColorMode.RGB); o:clear(BG)
  for i, im in ipairs(ims) do
    local ox, oy = ((i-1)%cols)*W*S, floor((i-1)/cols)*H*S
    for y=0,H-1 do for x=0,W-1 do local c = im:getPixel(x,y)
      if pc.rgbaA(c)>0 then for b=0,S-1 do for a=0,S-1 do o:drawPixel(ox+x*S+a, oy+y*S+b, c) end end end end end
  end
  if out then o:saveAs(out) end
  return o
end

-- 레이어를 쌓으면서 아래 레이어에 부드러운 접촉 그림자
function stack(layers)
  local im = Image(W, H, ColorMode.RGB)
  local dark = hex("#0C0814")
  for n, l in ipairs(layers) do
    local a = l[2]
    if n > 1 then
      local s = im:clone()
      for y=0,H-1 do for x=0,W-1 do
        if on(s,x,y) and not on(a,x,y) then
          if on(a,x-1,y) or on(a,x,y-1) then im:drawPixel(x,y,mix(s:getPixel(x,y),dark,0.86))
          elseif on(a,x+1,y) or on(a,x,y+1) then im:drawPixel(x,y,mix(s:getPixel(x,y),dark,0.74))
          elseif on(a,x-1,y-1) or on(a,x,y-2) then im:drawPixel(x,y,mix(s:getPixel(x,y),dark,0.28)) end
        end
      end end
    end
    im:drawImage(a)
  end
  return im
end