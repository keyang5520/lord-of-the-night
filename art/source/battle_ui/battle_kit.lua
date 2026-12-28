-- 전투 배경 붓 (battle_places.lua가 씀): 바닥 · 벽 · 소품. 불빛 그림 (한낮 색)을 그리고, 밤 그림은 같은 그림을 푸르게 눌러 만듦 (E = 밤에도 스스로 빛나는 도트)
-- SRC2 = 이 폴더, OUT2 = assets/pixel/battle/bg/
local K = dofile(SRC2.."../story_art/src/kit.lua")
W, H = 576, 324
floor, sin, cos, abs, max, min, pi = math.floor, math.sin, math.cos, math.abs, math.max, math.min, math.pi
pc = app.pixelColor
INK = "14101a"
local seed
function rnd(a, b) seed = (seed * 1103515245 + 12345) & 0x7fffffff; return a + (b - a) * seed / 0x7fffffff end
function ri(a, b) return min(b, floor(rnd(a, b + .999))) end
function hash(x, y, s) return K.hash(floor(x), floor(y), s) end
function C(c) return K.c(c) end
function mul(c, r, g, b) c = K.c(c); return pc.rgba(min(255, floor(pc.rgbaR(c)*r)), min(255, floor(pc.rgbaG(c)*(g or r))), min(255, floor(pc.rgbaB(c)*(b or r))), 255) end
function noise(x, y, s) local xi, yi = floor(x), floor(y); local u, v = x-xi, y-yi; u, v = u*u*(3-2*u), v*v*(3-2*v)
  local a, b, c, d = K.hash(xi, yi, s), K.hash(xi+1, yi, s), K.hash(xi, yi+1, s), K.hash(xi+1, yi+1, s); return (a+(b-a)*u)*(1-v) + (c+(d-c)*u)*v end
function fbm(x, y, s) return noise(x, y, s)*.6 + noise(x*2.1, y*2.1, s+7)*.28 + noise(x*4.3, y*4.3, s+13)*.12 end
function tone(cols, k) return cols[max(1, min(#cols, 1 + floor(k * #cols)))] end
function px(x, y, c) B:set(x, y, c) end
function R(x, y, w, h, c) B:rect(floor(x), floor(y), floor(w), floor(h), c) end
function new() return K.new(W, H) end
function start(s) B = K.new(W, H); E = {}; seed = s end
function lamp(x, y, c) E[floor(y)*W + floor(x)] = K.c(c) end
function shadeAt(x, y, f) x, y = floor(x), floor(y); local c = B:get(x, y); if c then B.p[y*W+x] = mul(c, f, f, min(1, f*1.12)) end end
local foot_y
function shadow(cx, cy, rx, ry, f) foot_y = cy; for y = floor(cy-ry), floor(cy+ry) do for x = floor(cx-rx), floor(cx+rx) do local u, v = (x+.5-cx)/rx, (y+.5-cy)/ry; local d = u*u+v*v
  if d < .55 or d < 1 and (x+y)%2 == 0 then shadeAt(x, y, f or .62) end end end end
-- 물건 하나: 왼쪽 위 빛 → 발밑에서 오른쪽 아래로 누운 그림자 + 왼쪽 위 모서리 밝게 · 오른쪽 아래 어둡게
function obj(f, flat) local o = new(); f(o); local fy = foot_y; foot_y = nil
  if fy then local cast = {}; for i in pairs(o.p) do local x, y = i % W, i // W; local h = fy - y; if h > 0 then local sx, sy = floor(x + h*.62), floor(fy + h*.20); cast[sy*W+sx] = true; cast[sy*W+sx+1] = true end end
    for i in pairs(cast) do local x, y = i % W, i // W; if y < H and not o.p[i] then shadeAt(x, y, .56) end end end
  if not flat then local s = {}; for i, c in pairs(o.p) do local x = i % W; local up, dn = o.p[i-W], o.p[i+W]; if not up and x > 0 then s[i] = mul(c, 1.28) elseif x > 0 and not o.p[i-1] then s[i] = mul(c, 1.14) elseif x < W-1 and not o.p[i+1] then s[i] = mul(c, .72) elseif not dn then s[i] = mul(c, .7) end end; for i, c in pairs(s) do o.p[i] = c end end
  o:outline(INK); B:put(o) end
-- 벽이 바닥에 드리운 그림자 (톱니 모양) · 바닥의 완만한 높낮이 · 방 전체의 빛 (왼쪽 위 밝음)
function cast(y, deep, teeth) for x = 0, W-1 do local n = deep + (teeth and ((x - 14) % 30 < 17 and 9 or 0) or 0); for k = 0, n-1 do if k < n-2 or (x+k) % 2 == 0 then shadeAt(x, y+k, .55 + .12*k/n) end end end end
function relief(y0, k, s, sx, sy) for y = y0, H-1 do for x = 0, W-1 do local d = fbm((x+5)/sx, (y+4)/sy, s) - fbm((x-5)/sx, (y-4)/sy, s)
  local f = 1 + max(-.24, min(.24, d*k)) + .13 - .26*((x/W)*.6 + ((y-y0)/(H-y0))*.4); f = floor(f*14 + (hash(x, y, 77)-.5)*.7 + .5)/14; local c = B:get(x, y); if c then B.p[y*W+x] = mul(c, f, f, min(1.2, f*.4+.6)) end end end end
-- 둥근 자갈 (칸마다 흔든 점의 보로노이, 돌 하나마다 왼쪽 위 밝고 오른쪽 아래 어두움)
function cobbles(y0, w, h, cols, s, gap) for y = y0, H-1 do for x = 0, W-1 do local gx, gy = x//w, y//h; local a, b, ax, ay, id = 9e9, 9e9, 0, 0, 0
  for j = gy-1, gy+1 do for i = gx-1, gx+1 do local cx, cy = (i + .2 + hash(i+50, j, s)*.6 + (j%2)*.5)*w, (j + .25 + hash(i+50, j, s+1)*.5)*h; local d = ((x-cx)/w)^2 + ((y-cy)/h)^2; if d < a then b = a; a = d; ax, ay, id = x-cx, y-cy, hash(i+50, j, s+2) elseif d < b then b = d end end end
  local e = math.sqrt(b) - math.sqrt(a); if e < .13 then px(x, y, gap) else local f = 1.02 - (ax/w + ay/h)*.42 + (e < .24 and (ax+ay < 0 and .12 or -.2) or 0); px(x, y, mul(tone(cols, id), f)) end end end end
-- 마름모 돌판
function tiles(y0, w, h, c1, c2, s, gap) for y = y0, H-1 do for x = 0, W-1 do local u, v = x/w + y/h, x/w - y/h; local iu, iv = floor(u), floor(v); local fu, fv = u-iu, v-iv; local c = ((iu+iv) % 2 == 0) and c1 or c2
  if fu < .05 or fv < .05 then px(x, y, gap) else local f = .92 + hash(iu+40, iv+40, s)*.16 + fbm(x/9, y/7, s)*.12; if fu < .12 then f = f*1.2 elseif fu > .93 then f = f*.8 end; if fv > .93 then f = f*1.08 end; px(x, y, mul(c, f)) end end end end
-- draw_rows로 그린 소품 (battle_props.aseprite): 갑옷 · 해골. (x = 왼쪽, y = 발밑)
local props = app.open(SRC2.."battle_props.aseprite"); local pimg = Image(props.width, props.height, ColorMode.RGB); pimg:drawSprite(props, 1); props:close()
function stamp(sx, sy, w, h, x, y, f) for j = 0, h-1 do for i = 0, w-1 do local c = pimg:getPixel(sx+i, sy+j); if pc.rgbaA(c) > 0 then px(x+i, y-h+1+j, f and mul(c, f) or c) end end end end
function armor(x, y) shadow(x+2, y, 13, 4, .55); foot_y = nil; for j = 0, 38 do for i = 0, 23 do if pc.rgbaA(pimg:getPixel(i, j)) > 0 then local h = 38-j; if h > 1 then shadeAt(x-9+i + h*.62, y + h*.2, .72) end end end end; stamp(0, 0, 24, 39, x-9, y) end
function skull(x, y, f) stamp(28, 0, 12, 10, x-6, y, f) end
function glow(cx, cy, rx, ry) for y = max(0, floor(cy-ry)), floor(cy+ry) do for x = max(0, floor(cx-rx)), min(W-1, floor(cx+rx)) do local d = math.sqrt(((x-cx)/rx)^2 + ((y-cy)/ry)^2) + (hash(x, y, 2)-.5)*.06
  local k = d < .4 and .5 or d < .7 and .3 or d < 1 and .14 or 0; local i = y*W + x; local old = E[i]; if k > 0 and (not old or old < 0 and old > -k) then E[i] = -k end end end end

-- ── 바닥 ──
function slabs(x0, y0, x1, y1, w, h, cols, s, groove)
  local row, y = 0, y0
  while y < y1 do local x = x0 - (row % 2) * floor(w/2) - ri(0, 5); local hh = h + ri(-1, 1)
    while x < x1 do local ww = w + ri(-7, 7); local col = cols[ri(1, #cols)]
      for j = y, min(y1, y+hh)-1 do for i = max(x, x0), min(x1, x+ww)-1 do local u, v = i-x, j-y
        if u == ww-1 or v == hh-1 or (u < 2 and v == 0) or (u == 0 and v < 2) then px(i, j, groove)
        else local f = .94 + fbm(i/9, j/9, s)*.16; if v == 0 or u == 0 then f = f*1.13 elseif v == hh-2 or u == ww-2 then f = f*.86 end; px(i, j, mul(col, f)) end end end
      if ri(1, 7) == 1 then local a = x + ri(4, max(5, ww-8)); for k = 1, hh-3 do px(a, y+k, groove); if ri(1, 3) == 1 then a = a + (ri(0, 1)*2-1); px(a, y+k, groove) end end end
      x = x + ww end
    y = y + hh; row = row + 1 end end
function patch(cx, cy, rx, ry, cols, s) for y = max(0, floor(cy-ry*1.3)), min(H-1, floor(cy+ry*1.3)) do for x = max(0, floor(cx-rx*1.3)), min(W-1, floor(cx+rx*1.3)) do local u, v = (x-cx)/rx, (y-cy)/ry
  if u*u + v*v + (fbm(x/14, y/10, s) - .5)*1.3 + (hash(x, y, s) - .5)*.12 < 1 then px(x, y, tone(cols, fbm(x/7, y/5, s+3))) end end end end
function ground(cols, s, sx, sy) for y = 0, H-1 do for x = 0, W-1 do px(x, y, tone(cols, (fbm(x/(sx or 22), y/(sy or 13), s) + (hash(x, y, s)-.5)*.13 - .18)/.64)) end end end
function tufts(n, x0, y0, x1, y1, dark, mid, lite) for _ = 1, n do local x, y = ri(x0, x1), ri(y0, y1)
  for _, q in ipairs{{-1,0,dark},{1,0,dark},{-1,-1,dark},{0,0,mid},{0,-1,mid},{0,-2,lite},{-2,-1,mid},{-3,-2,lite},{2,-1,mid},{3,-2,lite},{1,-1,mid},{0,-3,lite}} do px(x+q[1], y+q[2], q[3]) end end end
function pebbles(n, x0, y0, x1, y1, a, b) for _ = 1, n do local x, y = ri(x0, x1), ri(y0, y1); R(x, y, ri(2, 4), 2, b); R(x, y, ri(1, 2), 1, a); shadeAt(x+1, y+2, .7) end end

-- ── 벽 ──
function wall(x0, x1, yt, yb, cols, s, bw, bh) bw, bh = bw or 20, bh or 9
  for r = 0, floor((yb-yt)/bh) do local y = yt + r*bh; local x = x0 - (r%2)*floor(bw/2)
    while x < x1 do local ww = bw + ri(-3, 3); local col = cols[ri(1, #cols)]
      for j = y, min(yb, y+bh)-1 do for i = max(x, x0), min(x1, x+ww)-1 do local u, v = i-x, j-y
        local f = .93 + noise(i/5, j/5, s)*.15
        if v == bh-1 or u == ww-1 then f = .5 elseif v == 0 then f = f*1.2 elseif v == bh-2 then f = f*.8 end; px(i, j, mul(col, f)) end end
      x = x + ww end end end
function cap(x0, x1, y, col, crenel) -- 벽 윗면 (위에서 본 두께) · 톱니
  R(x0, y-9, x1-x0, 9, mul(col, 1.18)); R(x0, y-9, x1-x0, 1, mul(col, 1.45)); R(x0, y-1, x1-x0, 2, mul(col, .45))
  for x = x0, x1, 23 do R(x, y-8, 1, 7, mul(col, .8)) end
  if crenel then for x = x0+4, x1-14, 30 do obj(function(o) o:rect(x, y-19, 17, 7, mul(col, 1.3)); o:rect(x, y-12, 17, 10, mul(col, .92)); o:rect(x, y-19, 17, 1, mul(col, 1.6)) end) end end end
function foot(y, n) for k = 0, n-1 do for x = 0, W-1 do if k < n*.5 or (x+k)%2 == 0 then shadeAt(x, y+k, .55 + .4*k/n) end end end end
function front(col, crenel) -- 화면 맨 아래: 무대를 감싸는 어두운 난간
  for y = 280, 291 do for x = 0, W-1 do if (x+y)%2 == 0 or y > 285 then shadeAt(x, y, .72) end end end
  R(0, 292, W, 32, mul(col, .5)); wall(0, W, 300, H, {mul(col, .55), mul(col, .5), mul(col, .6)}, 9); cap(0, W, 300, mul(col, .72), crenel) end
function sides(col, w) for s = 0, 1 do local x0 = s == 0 and 0 or W-w; R(x0, 0, w, H, mul(col, .62))
  for y = 0, H, 13 do for i = 0, w-1, 17 do local c = mul(col, rnd(.55, .75)); R(x0+i, y, min(16, w-i), 12, c); R(x0+i, y, min(16, w-i), 1, mul(c, 1.3)) end end
  local e = s == 0 and w or W-w; R(e - (s == 0 and 4 or 0), 0, 4, H, mul(col, s == 0 and 1.15 or .4))
  for x = 0, 13 do for y = 60, H-1 do if x < 7 or (x+y)%2 == 0 then shadeAt(s == 0 and e+x or e-1-x, y, .6 + .025*x) end end end end end

-- ── 소품 (x = 가운데, y = 발밑) ──
function flame(x, y, k) for _, q in ipairs{{4, 9, "f07a2e"}, {3, 7, "ffb43c"}, {1.6, 4, "fff0b0"}} do local w, h = q[1]*k, q[2]*k; local f = new()
  f:poly({{x-w, y}, {x-w*.7, y-h*.6}, {x, y-1-h}, {x+w*.9, y-h*.5}, {x+w, y}}, q[3]); for i, c in pairs(f.p) do B.p[i] = c; E[i] = c end end end
function sconce(x, y) obj(function(o) o:rect(x-1, y-2, 3, 8, "5a4a44"); o:rect(x-4, y-4, 9, 3, "8a7060"); o:rect(x-3, y-5, 7, 2, "3a2c2c") end); flame(x, y-5, 1); glow(x, y-3, 40, 30) end
function banner(x, y, w, h, col, sign) obj(function(o)
    o:rect(x-w/2-3, y-3, w+6, 3, "7a5a3a"); o:poly({{x-w/2, y}, {x+w/2, y}, {x+w/2, y+h}, {x+w/4, y+h-6}, {x, y+h+5}, {x-w/4, y+h-6}, {x-w/2, y+h}}, col)
    o:rect(x-w/2, y, 2, h-2, mul(col, 1.35)); o:rect(x+w/2-3, y, 3, h-2, mul(col, .7)); o:rect(x-w/2, y+3, w, 1, "d6a13c") end)
  local m = y + h/2 - 2
  if sign == "sun" then for i = 0, 11 do local a = i/6*pi; B:line(x + cos(a)*5, m + sin(a)*5, x + cos(a)*9, m + sin(a)*9, "e8b84a", 1) end; B:ell(x, m, 5, 5, "ffd76b"); B:ell(x, m, 2.6, 2.6, "c98a34")
  else B:ell(x, m, 7, 7, "ffe6c8"); B:ell(x+3.4, m-1.6, 5.8, 5.8, mul(col, .95)) end end
function column(x, y, h, col) shadow(x+5, y, 17, 6, .55); obj(function(o)
    o:rect(x-11, y-7, 22, 8, col); o:rect(x-11, y-7, 22, 2, mul(col, 1.35)); o:rect(x-11, y-1, 22, 2, mul(col, .6))
    for i = -8, 7 do o:rect(x+i, y-h, 1, h-7, mul(col, max(.45, 1.35 - abs(i+4)*.085))) end
    o:rect(x-11, y-h-6, 22, 7, mul(col, 1.1)); o:rect(x-11, y-h-6, 22, 2, mul(col, 1.5)) end)
  for _ = 1, 4 do local a, b = x + ri(-6, 5), y - ri(12, h-6); B:line(a, b, a + ri(-2, 2), b + ri(3, 7), mul(col, .5), 1) end end
function crate(x, y, s, col) col = col or "8a5a38"; shadow(x+3, y, s*.75, 4, .55); obj(function(o) o:rect(x-s/2, y-s-5, s, 6, mul(col, 1.3)); o:rect(x-s/2, y-s+1, s, s, C(col)); o:rect(x-s/2, y-s+1, s, 2, mul(col, .7)); o:rect(x-s/2, y-2, s, 2, mul(col, .65))
    o:rect(x-s/2, y-s+1, 2, s, mul(col, 1.15)); o:rect(x+s/2-3, y-s+1, 3, s, mul(col, .7)); o:line(x-s/2+2, y-3, x+s/2-4, y-s+4, mul(col, .72), 2) end) end
function barrel(x, y) shadow(x+3, y, 11, 4, .55); obj(function(o) for i = -7, 6 do local d = abs(i) > 5 and 1 or 0; o:rect(x+i, y-18+d, 1, 18-d*2, mul("9a6238", max(.5, 1.25 - abs(i+3)*.09))) end
    o:ell(x, y-18, 7, 3, "c08a54"); o:ell(x, y-18, 5, 2, "7a4a2c"); o:rect(x-7, y-14, 14, 2, "6a6478"); o:rect(x-7, y-6, 14, 2, "6a6478") end) end
function grave(x, y, col, cross) shadow(x+4, y, 12, 4, .6); obj(function(o) local L, D = mul(col, 1.3), mul(col, .65)
    if cross then o:rect(x-2, y-26, 5, 26, col); o:rect(x-8, y-20, 17, 5, col); o:rect(x-2, y-26, 1, 25, L); o:rect(x-8, y-20, 17, 1, L); o:rect(x+2, y-26, 1, 26, D)
    else o:ell(x, y-15, 8, 7, col); o:rect(x-8, y-15, 16, 15, col); o:rect(x-8, y-15, 2, 14, L); o:rect(x+5, y-15, 3, 15, D); o:rect(x-4, y-13, 8, 1, D); o:rect(x-3, y-10, 6, 1, D) end end); tufts(3, x-9, y-1, x+9, y+3, "2e4a2c", "4a7038", "7aa04a") end
function bush(x, y, s, a, b, c) shadow(x+2, y, s*1.1, s*.35, .6); obj(function(o) for i = 1, 9 do local t = i*2.4; o:ell(x + cos(t)*s*.55, y - s*.45 + sin(t)*s*.3, s*.45, s*.38, i % 3 == 0 and b or a) end end)
  for _ = 1, s*2 do local u, v = floor(x + rnd(-s*.8, s*.8)), floor(y - s*.5 + rnd(-s*.6, s*.3)); local g = B:get(u, v); if g == C(a) or g == C(b) then R(u, v, 3, 1, c); px(u+1, v-1, c) end end end
function pine(x, y, h, a, b, c) shadow(x+4, y, h*.3, 6, .55); obj(function(o) o:rect(x-3, y-9, 6, 10, "5a3a2a"); for k = 0, 3 do local yy = y - 7 - k*h*.2; local w = h*.32*(1 - k*.2)
    o:poly({{x-w, yy}, {x+w, yy}, {x + w*.2, yy - h*.34}, {x, yy - h*.4}, {x - w*.2, yy - h*.34}}, k % 2 == 0 and a or b); o:poly({{x-w, yy}, {x-w*.45, yy}, {x-w*.05, yy-h*.36}, {x-w*.2, yy-h*.3}}, c) end end) end
function rubble(x, y, n, col) shadow(x, y, n*4, n*1.4, .65); for _ = 1, n do local a, b, s = x + rnd(-n*3.2, n*3.2), y + rnd(-n, n*.4), ri(4, 9); obj(function(o) o:rect(a, b-s*.7, s, s*.7, mul(col, rnd(.8, 1.1))); o:rect(a, b-s*.7, s, 1, mul(col, 1.45)); o:rect(a+s-2, b-s*.7, 2, s*.7, mul(col, .65)) end) end end
function beam(x0, y0, x1, y1, burn) shadow((x0+x1)/2, (y0+y1)/2+5, abs(x1-x0)/2, 6, .6); obj(function(o) o:line(x0, y0, x1, y1, "4a2c22", 9); o:line(x0, y0-3, x1, y1-3, "7a4a30", 3) end)
  if burn then for i = 0, 5 do flame(x0 + (x1-x0)*i/5, y0 + (y1-y0)*i/5 - 3, 1.3 + .5*sin(i*2.1)) end end end
function arch(cx, yb, w, h, ring, inner) local t = yb - h + w/2; obj(function(o) o:ell(cx, t, w/2+8, w/2+8, ring); o:rect(cx-w/2-8, t, w+16, H, nil); o:rect(cx-w/2-8, t, w+16, h-w/2, ring) end)
  for i = 0, 10 do local a = pi + pi*i/10; B:line(cx + cos(a)*(w/2), t + sin(a)*(w/2), cx + cos(a)*(w/2+7), t + sin(a)*(w/2+7), mul(ring, .5), 1) end
  for y = t, yb-4, 11 do R(cx-w/2-7, y, 7, 1, mul(ring, .5)); R(cx+w/2, y, 7, 1, mul(ring, .5)) end
  local f = new(); f:ell(cx, t, w/2, w/2, inner); f:rect(floor(cx-w/2), floor(t), w, H, nil); f:rect(floor(cx-w/2), floor(t), w, floor(h-w/2), inner); B:put(f) end
function lancet(cx, yb, w, h, glass) obj(function(o) o:poly({{cx-w/2-4, yb+3}, {cx-w/2-4, yb-h+w*.6}, {cx, yb-h-6}, {cx+w/2+4, yb-h+w*.6}, {cx+w/2+4, yb+3}}, "8d86a0") end)
  local f = new(); f:poly({{cx-w/2, yb}, {cx-w/2, yb-h+w*.6}, {cx, yb-h}, {cx+w/2, yb-h+w*.6}, {cx+w/2, yb}}, INK)
  for i in pairs(f.p) do local x, y = i % W, i // W; local v = (y + abs(x-cx)//2); if (x-cx) % 7 == 0 or v % 10 == 0 then B.p[i] = C("1a1622") else local c = C(glass[1 + (floor((x-cx)/7) + floor(v/10)) % #glass]); B.p[i] = c; E[i] = mul(c, .7, .7, .95) end end end

function save(name)
  local spr = Sprite(W, H, ColorMode.RGB); spr.layers[1].name = "lit"
  local lit, night = Image(W, H, ColorMode.RGB), Image(W, H, ColorMode.RGB)
  for i = 0, W*H-1 do local c = B.p[i] or C("000000"); local x, y = i % W, i // W; lit:drawPixel(x, y, c)
    local r, g, b = pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c); local l = r*.35 + g*.5 + b*.15
    local k = l/255; k = .8 + k*.45; local nr, ng, nb = (r*.66 + l*.34)*.27*k + 4, (g*.66 + l*.34)*.31*k + 6, (b*.6 + l*.4)*.44*k + 15
    local e = E[i]; if e and e < 0 then nr, ng, nb = nr - r*e*.75, ng - g*e*.5, nb - b*e*.2 elseif e then nr, ng, nb = pc.rgbaR(e)*.92, pc.rgbaG(e)*.88, pc.rgbaB(e)*.88 end
    night:drawPixel(x, y, pc.rgba(min(255, floor(nr)), min(255, floor(ng)), min(255, floor(nb)), 255)) end
  spr:newCel(spr.layers[1], 1, lit, Point(0, 0)); local n = spr:newLayer(); n.name = "night"; spr:newCel(n, 1, night, Point(0, 0))
  spr:saveAs(SRC2.."battle_bg_"..name..".aseprite"); spr = spr; lit:saveAs(OUT2..name.."_lit.png"); night:saveAs(OUT2..name.."_night.png"); spr:close() end
