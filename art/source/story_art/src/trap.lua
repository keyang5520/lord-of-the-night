-- 큰 덫 (C-261): 낮 한 장 trap_big_day · 밤 동작 trap_big. 같은 틀을 크기 · 색만 바꿔 그림
local SRC = SRC or error("SRC")
local K = dofile(SRC.."kit.lua")
local OUTDIR = SRC.."../"
local rad, sin, cos, floor, max, min = math.rad, math.sin, math.cos, math.floor, math.max, math.min
local NIGHT = {
  w = 176, h = 120, cx = 88, cy = 88, out = "0a080d", R = 41, k = 0.36, up = 0.84, band = 8, thick = 6, tooth = 12, half = 3, n = 9,
  log = 6, wide = 56, back = -23, front = 22, side = 48, plate = 11,
  iron = {"a3adbd", "6d778a", "444c5e", "272b38"}, teeth = {"e6ebf0", "a9b3c1", "687184"},
  wood = {"8d6c4c", "694c37", "493329", "2c1f1e", "a98a62"}, rope = {"b29a6c", "85704e", "54452f"},
  stone = {"8b8d9a", "5f6270", "3f414e"}, rust = "7d4a34", step = 6}
local DAY = {
  w = 64, h = 44, cx = 32, cy = 26, out = "1b1020", R = 17, k = 0.5, up = 0.84, band = 4, thick = 3, tooth = 5, half = 1.8, n = 6,
  log = 4, wide = 25, back = -13, front = 12, side = 22, plate = 5,
  iron = {"c9cfe0", "9098b0", "5f6580", "3a3850"}, teeth = {"fff4dc", "ccd0de", "7d7692"},
  wood = {"c07a48", "95583b", "7d4632", "44222a", "e0b078"}, rope = {"f0d9ac", "dcb989", "a5795f"},
  stone = {"b9b2c8", "8d86a0", "5d5670"}, rust = "a2583c", step = 4}

-- 턱 하나. side: 1 = 앞턱 · -1 = 뒤턱, th: 0 = 땅에 누움 · 90 = 곧게 섬
local function jaw(P, side, th, bite)
  local b, s, c = K.new(P.w, P.h), sin(rad(th)), cos(rad(th))
  local nx, ny = 0, -side*s*P.k - c            -- 턱의 등에서 이빨 쪽
  local function at(t, r, lift) local d = r*sin(t); return P.cx + r*cos(t), P.cy + side*d*c*P.k - d*s*P.up + ny*lift end
  local steps = 44
  local function strip(r0, r1, l0, l1, shade)
    for i = 0, steps-1 do local a, z = i/steps*math.pi, (i+1)/steps*math.pi + 0.02
      local x1,y1 = at(a,r0,l0); local x2,y2 = at(z,r0,l0); local x3,y3 = at(z,r1,l1); local x4,y4 = at(a,r1,l1)
      b:poly({{x1,y1},{x2,y2},{x3,y3},{x4,y4}}, P.iron[shade(a)]) end end
  -- 옆면 (두께) → 윗면 (띠)
  strip(P.R, P.R, 0, P.thick, function(a) return a > 1.9 and 2 or a > 0.9 and 3 or 4 end)
  strip(P.R-P.band, P.R-P.band, 0, P.thick, function() return 4 end)
  strip(P.R, P.R-P.band, P.thick, P.thick, function(a) return a > 1.75 and 1 or a > 0.8 and 2 or 3 end)
  b:outline(P.out)
  -- 이빨: 누웠을 때 위로, 다물면 안쪽으로
  local T = K.new(P.w, P.h)
  for i = 0, P.n-1 do
    local t = rad(17 + (i + (side > 0 and 0.5 or 0.05))*(146/P.n)); if side < 0 then t = rad(22 + i*(136/(P.n-1))) end
    local r = P.R - P.band*0.5
    local dt = P.half/r
    local x1,y1 = at(t+dt, r, P.thick); local x2,y2 = at(t-dt, r, P.thick)
    local L = P.tooth*(1 + 0.18*((i % 2)))
    L = L*(1 + 0.45*s*s)   -- 다물면 더 깊이 박힘
    local bx, by = at(t, r - L*0.95*s, P.thick + L*(c*0.95+0.12))
    if math.abs(x1-x2) < 3 then x1 = x1-1.6; x2 = x2+1.6 end
    T:obj(P.out, function(o) o:poly({{x1,y1+1},{x2,y2+1},{bx,by}}, P.teeth[3]); o:poly({{x1,y1+1},{x1*0.35+x2*0.65,y2+1},{bx,by}}, P.teeth[2])
      o:line(x1, y1, bx, by, P.teeth[1]); if bite and i % 2 == 0 then o:set(bx, by, "8e1f2c") end end)
  end
  b:put(T); return b
end

local function hinge(P, b) -- 양 끝 용수철과 볼트
  for _, s in ipairs{-1, 1} do local x = P.cx + s*(P.R+1); local w, h = P.log+2, P.log
    b:obj(P.out, function(o)
      o:rect(floor(x-w), P.cy-h+1, 2*w, 2*h-1, P.iron[3]); o:rect(floor(x-w), P.cy-h+1, 2*w, 1, P.iron[1])
      for i = 0, 2*w-1 do if i % 3 == 2 then o:rect(floor(x-w)+i, P.cy-h+2, 1, 2*h-3, P.iron[4]) elseif i % 3 == 0 then o:rect(floor(x-w)+i, P.cy-h+1, 1, h, P.iron[1]) end end
      o:rect(floor(x-w), P.cy+h-2, 2*w, 1, P.iron[4]) end)
    b:obj(P.out, function(o) local r = P.log*0.55; o:ell(x+s*w*0.55, P.cy, r+0.6, r+0.6, P.iron[2]); o:set(x+s*w*0.55-1, P.cy-1, P.iron[1]) end)
  end
end
local function frame_back(P, b)
  K.log(b, P.cx-P.wide, P.cx+P.wide, P.cy+P.back, P.log, P.wood, P.out, 1, {-1, 1})
  for _, s in ipairs{-1, 1} do K.post(b, P.cx+s*P.side, P.cy+P.back-1, P.cy+P.front, P.log, P.wood, P.out, 3+s) end
  -- 발판을 받치는 쇠막대 + 발판
  b:obj(P.out, function(o) o:rect(P.cx-P.R, P.cy-1, 2*P.R, 2, P.iron[3]); o:rect(P.cx-P.R, P.cy-1, 2*P.R, 1, P.iron[2]) end)
  b:obj(P.out, function(o) local r = P.plate; o:ell(P.cx, P.cy+1, r, r*P.k+1, P.iron[4]); o:ell(P.cx, P.cy, r, r*P.k+1, P.iron[3]); o:ell(P.cx-1, P.cy-0.5, r-2, r*P.k-0.5, P.iron[2]); o:ell(P.cx, P.cy, r*0.35, r*P.k*0.45, P.rust) end)
  local q = P.log
  K.rope(b, P.cx-P.side-q-1, P.cy+P.back-q, 2*q+2, q, P.rope, P.out); K.rope(b, P.cx+P.side-q-1, P.cy+P.back-q, 2*q+2, q, P.rope, P.out)
end
local function frame_front(P, b)
  K.log(b, P.cx-P.wide-1, P.cx+P.wide+1, P.cy+P.front, P.log+(P == NIGHT and 1 or 0), P.wood, P.out, 2, {-1, 1})
  local q = P.log
  for _, s in ipairs{-1, 1} do K.rope(b, P.cx+s*P.side-q//2-1, P.cy+P.front-q-1, q+2, 2*q+1, P.rope, P.out) end
  b:obj(P.out, function(o) for _, x in ipairs{-0.42, 0, 0.42} do local X = floor(P.cx + x*P.wide); o:rect(X, P.cy+P.front-q+1, 3, 3, P.iron[2]); o:set(X, P.cy+P.front-q+1, P.iron[1]) end end)
end
local function stakes(P, b, tug)
  for _, s in ipairs{-1, 1} do local x, y = P.cx+s*78, P.cy+4
    b:obj(P.out, function(o) o:rect(x-2, y-15, 5, 19, P.iron[3]); o:rect(x-2, y-15, 2, 18, P.iron[2]); o:rect(x-4, y-17, 9, 4, P.iron[2]); o:rect(x-4, y-17, 8, 1, P.iron[1]) end)
    K.chain(b, x, y-7, P.cx+s*(P.R+13), P.cy+1, tug, P.iron, P.out, P.step)
  end
end

----------------------------------------------------------------- 낮
do local P, b = DAY, K.new(DAY.w, DAY.h)
  b:ell(P.cx, P.cy+13, 30, 4, "1b102050")                    -- 바닥 그림자
  local t = K.new(P.w, P.h)
  frame_back(P, t)
  K.stone(t, P.cx-24, P.cy-16, 6, 5, P.stone, P.out, 1); K.stone(t, P.cx+23, P.cy-17, 7, 6, P.stone, P.out, 4)
  t:put(jaw(P, -1, 8)); hinge(P, t); t:put(jaw(P, 1, 8)); frame_front(P, t)
  for i = 0, 8 do local x, y = P.cx-13+i*3, P.cy+P.front-1+floor(4*(1-((i-4)/4)^2)+0.5)  -- 앞 통나무에 늘어진 쇠사슬
    if i % 2 == 0 then t:rect(x-1, y-1, 4, 4, P.out); t:rect(x-1, y, 4, 2, P.iron[2]); t:rect(x, y-1, 2, 4, P.iron[2]); t:rect(x, y, 2, 2, P.out); t:set(x, y-1, P.teeth[1]); t:set(x-1, y, P.iron[1])
    else t:rect(x-1, y, 4, 2, P.iron[1]); t:rect(x-1, y+1, 4, 1, P.iron[3]) end end
  b:put(t)
  local s = Sprite(P.w, P.h, ColorMode.RGB); s.layers[1].name = "trap_big_day"; s:newCel(s.layers[1], 1, b:image(), Point(0,0))
  s:saveAs(OUTDIR.."trap_big_day.aseprite"); s:saveCopyAs(OUTDIR.."trap_big_day.png"); s:close()
end

----------------------------------------------------------------- 밤
local P = NIGHT
local DUST = {"75685a", "584c40", "3d342e"}
local names = {"back", "jaw_back", "fx_back", "jaw_front", "front", "chain", "fx"}
local frames, tags = {}, {}
local function add(tag, ms, f) local L = {}; for _, n in ipairs(names) do L[n] = K.new(P.w, P.h) end
  f(L); frames[#frames+1] = {ms = ms, L = L}
  if #tags == 0 or tags[#tags].n ~= tag then tags[#tags+1] = {n = tag, a = #frames, z = #frames} else tags[#tags].z = #frames end end
local base = {}
do base.back = K.new(P.w,P.h); frame_back(P, base.back); K.stone(base.back, P.cx-52, P.cy-27, 12, 8, P.stone, P.out, 1); K.stone(base.back, P.cx+51, P.cy-28, 13, 9, P.stone, P.out, 4); K.stone(base.back, P.cx+38, P.cy-26, 7, 5, P.stone, P.out, 7)
  base.front = K.new(P.w,P.h); hinge(P, base.front); base.log = K.new(P.w,P.h); frame_front(P, base.log) end
-- 한 장: th 턱 각도 · dx dy 흔들림 · tug 사슬 처짐 (nil = 사슬 없음)
local function pose(L, th, dx, dy, tug, o) o = o or {}
  if not o.air then L.back:ell(P.cx, P.cy+5, 66, 25, "05040a70") end
  L.back:put(base.back, dx, dy)
  L.jaw_back:put(jaw(P, -1, o.thb or th, o.bite), dx, dy); L.jaw_front:put(jaw(P, 1, th, o.bite), dx, dy)
  L.front:put(base.front, dx, dy); L.front:put(base.log, dx, dy)
  if tug then stakes(P, L.chain, tug) end end
local function ring(b, r, size, seed, half) -- 땅을 따라 퍼지는 먼지. half: 1 = 앞쪽만 · -1 = 뒤쪽만
  for i = 0, 19 do local a = i/20*2*math.pi + 0.1*seed; local s = sin(a)
    if (half > 0) == (s >= 0) then K.puff(b, P.cx+cos(a)*r, P.cy+4+s*r*0.36 - size*0.4, size*(0.6+0.6*K.hash(i, seed, 1)), DUST) end end end
local function chips(b, t, seed, n, cols) for i = 1, n do local a = rad(200 + 140*K.hash(i, seed, 2)); local v = 26+46*K.hash(i, seed, 3)
    local x, y = P.cx+cos(a)*v*t*1.5, P.cy-14+sin(a)*v*t*1.6+70*t*t; if y < P.cy+20 then local c = cols[1 + i % #cols]; local s = (i % 3 == 0) and 3 or 2; b:rect(floor(x), floor(y), s, 2, c) end end end
local function burst(b, x, y, r0, r1, n, c, seed) for i = 1, n do local a = rad(180 + 180*(i-0.5)/n) + (K.hash(i,seed,4)-0.5)*0.2; local r = r1*(0.6+0.4*K.hash(i,seed,5)); local w = 0.085
    b:poly({{x+cos(a-w)*r0,y+sin(a-w)*r0*0.8},{x+cos(a)*r,y+sin(a)*r*0.8},{x+cos(a+w)*r0,y+sin(a+w)*r0*0.8}}, c) end end

-- 놓기
add("set", 60, function(L) pose(L, 84, 0, -26, nil, {air = true}) end)
add("set", 45, function(L) L.back:ell(P.cx, P.cy+5, 50, 18, "05040a50"); pose(L, 84, 0, -11, nil, {air = true}) end)
add("set", 60, function(L) pose(L, 80, 0, 2, 0); ring(L.fx_back, 58, 6, 1, -1); ring(L.fx, 60, 7, 2, 1) end)
add("set", 70, function(L) pose(L, 84, 0, 0, 3); ring(L.fx_back, 68, 5, 1, -1); ring(L.fx, 70, 5, 2, 1) end)
add("set", 90, function(L) pose(L, 62, 0, 0, 3); ring(L.fx, 76, 3, 2, 1) end)
add("set", 90, function(L) pose(L, 34, 0, 0, 3); ring(L.fx, 80, 1.6, 2, 1) end)
add("set", 60, function(L) pose(L, 3, 0, 1, 3) end)
add("set", 100, function(L) pose(L, 8, 0, 0, 3); K.star(L.fx, P.cx-24, P.cy-20, 5, "f4f8ff"); K.star(L.fx, P.cx+22, P.cy-1, 3, "f4f8ff") end)
-- 벌린 채 기다림
local glint = {{-33,-14,2},{-20,-21,4},{2,-25,5},{22,-20,3}}
for i = 1, 8 do add("wait", 150, function(L) pose(L, (i == 5 or i == 6) and 10 or 8, 0, 0, 3); local g = glint[i]; if g then K.star(L.fx, P.cx+g[1], P.cy+g[2], g[3], "f4f8ff") end end) end
-- 물림
add("snap", 40, function(L) pose(L, 0, 0, 2, 3) end)
add("snap", 35, function(L) pose(L, 48, 0, -1, 2); burst(L.fx_back, P.cx, P.cy-14, 10, 40, 9, "c9d4e2", 1) end)
add("snap", 60, function(L) pose(L, 82, 0, 3, -2, {bite = true}); burst(L.fx_back, P.cx, P.cy-18, 26, 86, 15, "fff6e0", 2); burst(L.fx, P.cx, P.cy-20, 6, 30, 7, "ffffff", 3); ring(L.fx, 52, 7, 3, 1) end)
add("snap", 60, function(L) pose(L, 74, 2, -2, 0, {bite = true}); burst(L.fx_back, P.cx, P.cy-18, 44, 88, 13, "a9b8d0", 2); ring(L.fx_back, 62, 7, 4, -1); ring(L.fx, 62, 8, 3, 1); chips(L.fx, 0.35, 1, 16, {"fff6e0", "8e1f2c", "694c37", "a9b3c1"}) end)
add("snap", 60, function(L) pose(L, 78, -2, 1, 0, {bite = true}); ring(L.fx_back, 71, 6, 4, -1); ring(L.fx, 72, 6, 3, 1); chips(L.fx, 0.6, 1, 16, {"e6ebf0", "8e1f2c", "694c37", "687184"}) end)
add("snap", 70, function(L) pose(L, 74, 1, 0, 1, {bite = true}); ring(L.fx, 79, 4, 3, 1); chips(L.fx, 0.85, 1, 16, {"a9b3c1", "8e1f2c", "493329"}) end)
add("snap", 80, function(L) pose(L, 75, 0, 0, 1, {bite = true}); ring(L.fx, 83, 2, 3, 1) end)
-- 묶고 있음: 놈이 끌면 틀이 들썩이고 사슬이 팽팽해짐
local tugs = {{0,0,1,75},{1,-1,-1,72},{2,-1,-1,71},{1,0,0,74},{-1,0,0,76},{-1,-1,1,74}}
for i, q in ipairs(tugs) do add("hold", 120, function(L) pose(L, q[4], q[1], q[2], q[3], {bite = true})
  if i == 2 or i == 3 then for _, j in ipairs{-1, 1} do K.puff(L.fx, P.cx+j*(58+i*3), P.cy+25, 7-i, DUST); K.puff(L.fx, P.cx+j*(50+i*5), P.cy+29, 5-i, DUST) end end
  if i == 3 then K.star(L.fx, P.cx+54, P.cy-2, 3, "ffe9b0") end end) end
-- 풀림: 앞턱이 튕겨 나가고 앞 통나무가 두 동강
local jf, jb = jaw(P, 1, 75, true), jaw(P, -1, 75, true)
local function half(src, s) local o = K.new(P.w,P.h); for i, c in pairs(src.p) do local x, y = i % P.w, i // P.w; local cut = P.cx + ((y//2) % 2 == 0 and 2 or -2)
    if (s < 0) == (x < cut) then o.p[i] = c end end; return o end
local lh, rh = half(base.log, -1), half(base.log, 1)
local function wreck(L, k) -- k 0..1 부서진 정도
  L.back:ell(P.cx, P.cy+5, 66, 25, "05040a70"); L.back:put(base.back)
  L.jaw_back:put(jaw(P, -1, 75-70*k)); L.front:put(base.front)
  L.front:put(lh:spin(P.cx-P.wide, P.cy+P.front, 7*k)); L.front:put(rh:spin(P.cx+P.wide, P.cy+P.front, -9*k, 3*k, 0))
end
add("break", 90, function(L) pose(L, 66, 0, -3, -2, {bite = true}); K.star(L.fx, P.cx-40, P.cy-3, 5, "fff6e0"); K.star(L.fx, P.cx+42, P.cy-3, 5, "fff6e0") end)
add("break", 50, function(L) wreck(L, 0.3); stakes(P, L.chain, 6); L.jaw_front:put(jf:spin(P.cx, P.cy-15, 16, 4, -20)); burst(L.fx_back, P.cx, P.cy-10, 20, 80, 13, "fff6e0", 6); chips(L.fx, 0.25, 6, 22, {"a98a62", "694c37", "a9b3c1"}) end)
add("break", 60, function(L) wreck(L, 0.65); stakes(P, L.chain, 8); L.jaw_front:put(jf:spin(P.cx, P.cy-15, 50, 16, -32)); ring(L.fx_back, 60, 6, 5, -1); ring(L.fx, 62, 6, 6, 1); chips(L.fx, 0.5, 6, 22, {"a98a62", "694c37", "687184"}) end)
add("break", 70, function(L) wreck(L, 0.9); stakes(P, L.chain, 9); L.jaw_front:put(jf:spin(P.cx, P.cy-15, 95, 30, -22)); ring(L.fx, 72, 5, 6, 1); chips(L.fx, 0.75, 6, 22, {"8d6c4c", "493329", "687184"}) end)
add("break", 70, function(L) wreck(L, 1); stakes(P, L.chain, 10); L.jaw_front:put(jf:spin(P.cx, P.cy-15, 150, 40, 6)); ring(L.fx, 80, 3, 6, 1); chips(L.fx, 0.95, 6, 22, {"8d6c4c", "493329"}) end)
add("break", 90, function(L) wreck(L, 1); stakes(P, L.chain, 10); L.jaw_front:put(jf:spin(P.cx, P.cy-15, 172, 42, 14)); for j = 1, 3 do K.puff(L.fx, P.cx+20+j*14, P.cy+24, 4, DUST) end end)
add("break", 600, function(L) wreck(L, 1); stakes(P, L.chain, 10); L.jaw_front:put(jf:spin(P.cx, P.cy-15, 172, 42, 15)) end)

local s = Sprite(P.w, P.h, ColorMode.RGB); s.filename = OUTDIR.."trap_big.aseprite"
s.layers[1].name = names[1]; for i = 2, #names do s:newLayer().name = names[i] end
for i = 2, #frames do s:newEmptyFrame() end
for i, f in ipairs(frames) do s.frames[i].duration = f.ms/1000; for j, n in ipairs(names) do s:newCel(s.layers[j], i, f.L[n]:image(), Point(0,0)) end end
for _, t in ipairs(tags) do local g = s:newTag(t.a, t.z); g.name = t.n end
s:saveAs(OUTDIR.."trap_big.aseprite")
-- 시트 둘: 몸 뒤 (back · jaw_back · fx_back) / 몸 앞 (jaw_front · front · chain · fx)
for part, set in pairs{back = {1,2,3}, front = {4,5,6,7}} do local im = Image(P.w*#frames, P.h, ColorMode.RGB); im:clear(0)
  for i = 1, #frames do for _, j in ipairs(set) do local c = s.layers[j]:cel(i); if c then im:drawImage(c.image, Point((i-1)*P.w+c.position.x, c.position.y)) end end end
  im:saveAs(OUTDIR.."trap_big_"..part.."_sheet.png") end
s:close(); print("trap", #frames); for _, t in ipairs(tags) do print(t.n, t.a, t.z) end
