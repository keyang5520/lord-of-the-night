-- 지하의 등 (C-261): 배경 cellar_bg (등 없음) · 벽에 번지는 빛 cellar_light 5장 · 등 oath_lamp
local K = dofile(SRC.."kit.lua"); local DIR = SRC.."../"
local floor, abs, min, max, sin, cos, sqrt = math.floor, math.abs, math.min, math.max, math.sin, math.cos, math.sqrt
local W, H, HORIZON = 576, 324, 226
local LX = {115, 202, 288, 374, 461}; local LY = 136
local OUT = "0a080d"
local ramp = {"0a080d", "100d17", "171321", "1f1a2c", "292238", "342c46", "423956", "544a6a", "6c6284"}
local LIT  = {"1c070d", "3a0c18", "5c1424", "7f1d30", "a52a3c", "c8414a", "e0665c", "f09478", "ffc8a4"}
local b, lum, bid = K.new(W, H), {}, {} -- lum: 색 단계 1~9 (빛 그림이 다시 읽음), bid: 돌 가운데
local function px(x, y, l, cx, cy) if x < 0 or y < 0 or x >= W or y >= H then return end
  x, y = floor(x), floor(y); l = max(1, min(9, floor(l+0.5))); local i = y*W+x; b.p[i] = K.c(ramp[l]); lum[i] = l; bid[i] = {cx or x, cy or y} end
-- 왼쪽 위 달빛 (작은 창) + 위아래 어둠
local function amb(x, y) local d = sqrt(((x-40)/330)^2 + ((y-70)/230)^2); local v = 1.5*max(0, 1-d) - 0.9*max(0, abs(x-288)/288-0.55)*2
  if y < 46 then v = v - (46-y)/26 end; return v end
local function brick(x, y, bw, bh, seed) local r = y//bh; local o = (r % 2)*(bw//2); local c = (x+o)//bw; local ex, ey = (x+o) % bw, y % bh
  local h = K.hash(c, r, seed); return ex, ey, h, c*bw-o+bw//2, r*bh+bh//2 end
-- 1. 벽: 큰 돌
for y = 0, HORIZON-1 do for x = 0, W-1 do local ex, ey, h, cx, cy = brick(x, y, 26, 12, 1)
  local l = 4 + amb(cx, cy); if h > 0.78 then l = l+0.7 elseif h < 0.2 then l = l-0.7 end
  if ex == 0 or ey == 0 then l = l-1.9 elseif ey == 1 or ex == 1 then l = l+0.8 elseif ey == 11 then l = l-0.6 end
  px(x, y, l, cx, cy) end end
-- 2. 뾰족 아치 다섯: 안쪽 벽은 한 겹 들어감
local PIER = {72, 158, 245, 331, 418, 504}
local SPR = 96
local function arch(x, y, cx, half) -- 아치 안이면 가장자리까지 거리
  local dx = abs(x+0.5-cx); if y >= SPR then return half-dx end
  local R = half*2.0; local ox = R-half; return R - sqrt((dx+ox)^2 + ((SPR-y)*1.12)^2) end
for i = 1, 5 do local cx, half = LX[i], 34
  for y = 24, HORIZON-1 do for x = cx-46, cx+46 do local d = arch(x, y, cx, half)
    if d > 0 then local ex, ey, h, bx, by = brick(x+i*5, y, 18, 9, 7+i); bx = bx-i*5
      local l = 3.3 + amb(bx, by); if h > 0.75 then l = l+0.7 elseif h < 0.25 then l = l-0.6 end
      if ex == 0 or ey == 0 then l = l-1.4 elseif ey == 1 then l = l+0.6 end
      if d < 7 then local left = x < cx; l = left and 1.6 or l+0.5; if y < SPR then l = min(l, 1.8+(left and 0 or 1)) end end -- 왼쪽 위 빛 → 왼쪽 안벽이 그늘
      px(x, y, l, bx, by)
    elseif d > -9 then -- 아치 테두리 돌
      local a = y < SPR and floor(math.atan(SPR-y, x-cx)*9.5) or floor(y/12); local key = (a % 2 == 0)
      local l = 5.2 + amb(x, y) + (key and 0.6 or 0) + (x < cx and 0.4 or -0.5); local e = -d
      if e < 1.4 then l = 1.5 elseif e < 3 then l = l+1.4 elseif e > 7.6 then l = 1.5 elseif e > 5 then l = l-1 end
      if y >= SPR and floor(y) % 12 == 0 then l = 2 elseif y < SPR and floor(math.atan(SPR-y, x-cx)*38) % 8 == 0 then l = 2 end
      px(x, y, l, x, y) end end end end
-- 3. 기둥
for i, cx in ipairs(PIER) do
  local prof = {-0.6, 1.4, 2.2, 1.2, 0.5, 0.2, 0, -0.4, -0.7, -1.1, -1.5, -1.9, -2.2, -2.6}
  for y = SPR-4, HORIZON+3 do for k = 0, 13 do local l = 4.6 + amb(cx, y) + prof[k+1]
    if (y-SPR) % 30 == 0 then l = l-1.6 elseif (y-SPR) % 30 == 1 then l = l+0.7 end; if k == 0 or k == 13 then l = 1 end; px(cx-7+k, y, l, cx, y) end end
  local function block(y0, h, w, up) for y = y0, y0+h-1 do for x = cx-w, cx+w-1 do local l = 5 + amb(cx, y) + (x < cx-2 and 0.8 or -0.4)
    if y == y0 then l = l+1.6 elseif y == y0+h-1 or x == cx-w or x == cx+w-1 then l = 1 end; px(x, y, l, cx, y) end end end
  block(SPR-12, 5, 12); block(SPR-7, 4, 10); block(HORIZON-8, 6, 10); block(HORIZON-3, 8, 13)
  -- 천장으로 올라가는 갈비뼈
  for y = 0, SPR-13 do local s = (SPR-13-y)/80; for k = -4, 3 do local l = 4.6+amb(cx, y) + (k < -1 and 1.2 or k < 1 and 0 or -1.4); if k == -4 or k == 3 then l = 1 end; px(cx+k, y, l, cx, y) end end
end
-- 천장 들보 그늘
for y = 0, 17 do for x = 0, W-1 do local l = 2.2 + ((y == 12 or y == 3) and 1.2 or 0); if y == 17 or y == 11 then l = 1 end; if (x+y//12*40) % 96 < 2 then l = 1 end; px(x, y, l, x, y) end end
-- 4. 바닥: 판돌, 아래로 갈수록 어두움 (글 자리)
for y = HORIZON, H-1 do local t = (y-HORIZON)/(H-HORIZON)
  local z = 1/(t*0.9+0.16); local row = floor(z*2.6); local zn = 1/(((y+1-HORIZON)/(H-HORIZON))*0.9+0.16); local seam = floor(zn*2.6) ~= row
  for x = 0, W-1 do local u = (x-288)*z*0.0115*1.6 + (row % 2)*0.5; local c = floor(u); local e = (u-c)/(z*0.0115*1.6)
    local l = 4.3 - 5.2*t + 0.9*max(0, 1-abs(x-230)/300); local h = K.hash(c, row, 21); l = l + (h > 0.7 and 0.6 or h < 0.25 and -0.6 or 0)
    if seam or e < 1 then l = l-1.3 elseif e < 2 then l = l+0.5 end
    if y > 254 then l = min(l, 2.4) end; if y > 262 then l = min(l, 2) end; px(x, y, l, x, y) end end
-- 물건: 자기 색으로 그리고, 빛 그림이 쓰도록 단계도 적음
local function thing(f, lv) local o = K.new(W, H); f(o); o:outline(OUT); for i, c in pairs(o.p) do b.p[i] = c
    local r = app.pixelColor.rgbaR(c)+app.pixelColor.rgbaG(c)+app.pixelColor.rgbaB(c); lum[i] = max(1, min(8, floor(r/38+0.8))); bid[i] = {i % W, i // W} end end
-- 5. 작은 쇠창살 창과 달빛
thing(function(o) o:rect(24, 60, 30, 32, "342c46"); o:rect(24, 60, 30, 2, "544a6a"); o:rect(24, 60, 2, 32, "544a6a"); o:rect(28, 64, 22, 24, "3f5878"); o:rect(28, 64, 9, 12, "7f9cc0"); o:rect(30, 66, 5, 6, "c4d8ec")
  for k = 0, 2 do o:rect(33+k*6, 64, 2, 24, "171321") end; o:rect(28, 75, 22, 2, "171321"); o:rect(22, 90, 34, 4, "423956"); o:rect(22, 90, 34, 1, "6c6284") end)
do local cols = {["171321"]=1} -- 창에서 비스듬히 내려오는 빛 (한 단계 푸르게)
  for y = 92, 250 do local a = 30+(y-92)*0.62; local z = 50+(y-92)*0.78; for x = floor(a), floor(z) do local i = y*W+x; local l = lum[i]
    if l and l > 1 and not (y > 244) then local c = ({"0a080d","131624","1a2133","232c42","2d3954","394866","4a5b7c","5f7294","7f94b4"})[min(9, l + (y < 200 and 0 or 0))]; b.p[i] = K.c(c) end end end end
-- 6. 가운데 관: 돌단 위에 닫힌 관 (지하실의 관과 같은 자주 + 금테)
thing(function(o)
  o:poly({{196,236},{204,226},{372,226},{380,236}}, "423956"); o:rect(196, 236, 184, 9, "292238"); o:rect(196, 236, 184, 1, "6c6284"); for k = 0, 6 do o:rect(210+k*26, 237, 1, 8, "171321") end; o:rect(300, 237, 80, 8, "1f1a2c"); for k = 4, 6 do o:rect(210+k*26, 237, 1, 8, "100d17") end end)
thing(function(o) -- 관: 옆모습, 머리 쪽 (왼쪽)이 넓음
  o:poly({{216,212},{234,205},{356,208},{364,212},{358,230},{222,230}}, "3a1428")
  o:poly({{216,212},{364,212},{363,215},{217,216}}, "8a6a34"); o:rect(217, 212, 90, 1, "c09a50")
  o:poly({{218,211},{240,199},{350,203},{363,211}}, "5c2038"); o:poly({{224,208},{242,200},{318,202},{300,205}}, "7c3048"); o:poly({{241,199},{350,203},{350,204},{241,201}}, "a07a40")
  o:rect(222, 227, 137, 2, "6a5028"); for k = 0, 3 do local x = 240+k*32; o:rect(x, 219, 8, 2, "8a6a34"); o:rect(x, 219, 1, 4, "8a6a34"); o:rect(x+7, 219, 1, 4, "6a5028"); o:rect(x+1, 222, 6, 1, "c09a50") end end)
-- 꺼진 초 · 거미줄 · 양옆 돌관
for _, q in ipairs{{204,14},{211,9},{370,8},{376,13}} do thing(function(o) o:rect(q[1]-2, 236-q[2], 5, q[2], "6c6284"); o:rect(q[1]-2, 236-q[2], 2, q[2], "9a90ac"); o:rect(q[1]-3, 234, 7, 2, "544a6a"); o:rect(q[1], 234-q[2], 1, 2, "171321") end) end
for _, cx in ipairs{115, 461} do thing(function(o)
  o:rect(cx-30, 206, 60, 20, "342c46"); o:rect(cx-30, 206, 3, 20, "423956"); o:rect(cx+22, 206, 8, 20, "292238"); for k = 0, 3 do o:rect(cx-24+k*13, 210, 9, 12, "292238"); o:rect(cx-24+k*13, 221, 9, 1, "544a6a"); o:rect(cx-24+k*13, 210, 2, 2, "342c46"); o:rect(cx-17+k*13, 210, 2, 2, "342c46"); o:rect(cx-24+k*13, 212, 1, 9, "1f1a2c") end end)
  thing(function(o) o:poly({{cx-35,206},{cx-29,199},{cx+29,199},{cx+35,206}}, "544a6a"); o:poly({{cx-31,205},{cx-27,200},{cx+6,200},{cx-2,205}}, "6c6284"); o:rect(cx-35, 204, 70, 3, "423956"); o:rect(cx-35, 204, 50, 1, "6c6284") end) end
local function web(x, y, s) for k = 0, 3 do local a = k*0.5; b:line(x, y, x+s*floor(22*cos(a)), y+floor(20*sin(a)), "544a6a") end
  for r = 7, 17, 5 do for k = 0, 2 do local a, z = k*0.5, (k+1)*0.5; b:line(x+s*floor(r*cos(a)), y+floor(r*0.9*sin(a)), x+s*floor(r*cos(z)), y+floor(r*0.9*sin(z)), "423956") end end end
web(80, 104, 1); web(496, 104, -1)

local s = Sprite(W, H, ColorMode.RGB); s.layers[1].name = "cellar"; s:newCel(s.layers[1], 1, b:image(), Point(0,0))
s:saveAs(DIR.."cellar_bg.aseprite"); s:saveCopyAs(DIR.."cellar_bg.png"); s:close()

-- 7. 벽에 번지는 빛: 등 하나마다 한 장. 돌 단위로 끊어지는 5단계, 색은 배경의 명암을 따름
local s = Sprite(W, H, ColorMode.RGB); s.layers[1].name = "light"; for i = 2, 5 do s:newEmptyFrame() end
local sheet = Image(W*5, H, ColorMode.RGB); sheet:clear(0)
local step = {{0.80, 235, 3.2}, {0.60, 205, 2.4}, {0.42, 165, 1.7}, {0.26, 115, 1.0}, {0.12, 62, 0.5}}
for n = 1, 5 do local im = Image(W, H, ColorMode.RGB); im:clear(0)
  for y = 14, 262 do for x = max(0, LX[n]-150), min(W-1, LX[n]+150) do local i = y*W+x; local l = lum[i]
    if l then local q = bid[i]; local mx, my = q[1]*0.6+x*0.4, q[2]*0.6+y*0.4
      local dy = my-LY; local d = sqrt(((mx-LX[n])/118)^2 + (dy/(dy > 0 and 122 or 104))^2); local v = 1-d
      if y > 246 then v = v-(y-246)*0.02 end
      for _, q in ipairs(step) do if v > q[1] then local c = K.c(LIT[max(1, min(9, floor(l*0.8+q[3]*0.8+0.3)))]); local pc = app.pixelColor
        im:drawPixel(x, y, pc.rgba(pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c), q[2])); break end end end end end
  s:newCel(s.layers[1], n, im, Point(0,0)); sheet:drawImage(im, Point((n-1)*W, 0)); s.frames[n].duration = 0.5 end
s:saveAs(DIR.."cellar_light.aseprite"); sheet:saveAs(DIR.."cellar_light_sheet.png"); s:close()

-- 8. 등: 칸 72×136, 매단 자리 (36, 2) → 배경 (등 x, LY-100). 등 가운데 = (36, 102)
local CW, CH = 72, 136
local IRON = {"8a84a0", "5a546e", "3a3348", "221d2c"}
local GL_OFF, GL = {"4a4a60", "343244", "262432"}, {"ffd9c0", "ff8a7a", "ff4a5e", "c42a44", "86182e"}
local function lamp(L, sway, st) -- st: 0 꺼짐 ~ 1 켜짐 (1.3 = 확 타오름), fl: 불꽃 모양 번호
  local x = 36+sway; local lit, fl = st.lit, st.fl
  if lit > 0 then for k, q in ipairs{{26,26},{20,50},{14,86}} do local r = q[1]*(0.45+0.55*lit); L.halo:ell(x, 103, r, r, ("ff4a5e%02x"):format(floor(q[2]*min(1.2, lit)))) end end
  K.chain(L.lamp, 36, 4, x, 74, 0, IRON, OUT, 5)
  L.lamp:obj(OUT, function(o) o:rect(33, 0, 6, 3, IRON[2]); o:rect(33, 0, 5, 1, IRON[1]) end)
  L.lamp:obj(OUT, function(o) o:ell(x, 78, 4, 4, IRON[2]); o:ell(x, 78, 2, 2, nil); o:set(x-3, 76, IRON[1]) end)
  L.lamp:obj(OUT, function(o) -- 고깔 지붕
    for y = 82, 92 do local w = floor(2+(y-82)*0.95); for k = -w, w-1 do o:set(x+k, y, k < -w*0.35 and IRON[1] or k < w*0.3 and IRON[2] or IRON[3]) end end
    o:rect(x-13, 92, 26, 3, IRON[3]); o:rect(x-13, 92, 20, 1, IRON[1]); for _, k in ipairs{-13, 11} do o:rect(x+k, 89, 2, 3, IRON[2]) end end)
  L.lamp:obj(OUT, function(o) -- 유리
    for y = 95, 113 do local w = floor(10-(y-95)*0.14); for k = -w, w-1 do local c
      if lit <= 0.05 then c = (k < -w*0.4) and GL_OFF[1] or (k < w*0.4) and GL_OFF[2] or GL_OFF[3]
        if k < -w*0.6 and y > 97 and y < 104 then c = "6a6e88" end
      else local d = sqrt((k/11)^2+((y-105)/12)^2)/(0.35+lit*0.75); c = d < 0.45 and GL[2] or d < 0.8 and GL[3] or d < 1.15 and GL[4] or d < 1.5 and GL[5] or GL_OFF[3] end
      o:set(x+k, y, c) end end
    if lit <= 0.05 then o:rect(x-2, 107, 4, 6, "5d5870"); o:rect(x-2, 107, 1, 6, "8a84a0"); o:rect(x, 105, 1, 2, "171321")
    else o:rect(x-2, 109, 4, 4, "ffb49a") end end)
  if fl then local h = fl[1]; local lean = fl[2]; L.fire:poly({{x-3.2,110},{x-2.6+lean*0.4,110-h*0.5},{x+lean,110-h},{x+2.8+lean*0.4,110-h*0.45},{x+3.2,110}}, "ffd9c0"); if h > 7 then L.fire:rect(floor(x-1), 105, 2, 5, "fff6e6") end end
  L.bars:obj(nil, function(o) for _, k in ipairs{-10, -4, 3, 9} do local w = k*(1); o:line(x+k, 95, x+floor(k*0.82+0.5), 113, k == -10 and IRON[2] or OUT) end; o:rect(x-9, 104, 18, 1, OUT) end)
  L.lamp2:obj(OUT, function(o) o:rect(x-11, 114, 22, 3, IRON[3]); o:rect(x-11, 114, 17, 1, IRON[1]); o:rect(x-8, 117, 16, 2, IRON[4]); o:poly({{x-3,119},{x+3,119},{x,125}}, IRON[2]) end)
end
local seq = {{"off", 400, 0, {lit=0}},
  {"ignite", 120, 0, {lit=0.10, fl={3,0}}}, {"ignite", 110, 0, {lit=0.06, fl={2,1}}}, {"ignite", 100, 0, {lit=0.35, fl={6,-1}}}, {"ignite", 90, 0, {lit=0.22, fl={4,1}}},
  {"ignite", 110, 0, {lit=0.8, fl={11,0}}}, {"ignite", 170, 0, {lit=1.35, fl={15,0}}}, {"ignite", 200, 0, {lit=1.1, fl={12,1}}},
  {"burn", 140, 0, {lit=1, fl={10,0}}}, {"burn", 140, 1, {lit=1.05, fl={11,-1}}}, {"burn", 140, 2, {lit=1, fl={10,-2}}}, {"burn", 140, 1, {lit=0.94, fl={9,0}}},
  {"burn", 140, 0, {lit=1, fl={10,1}}}, {"burn", 140, -1, {lit=1.06, fl={12,1}}}, {"burn", 140, -2, {lit=1, fl={10,2}}}, {"burn", 140, -1, {lit=0.95, fl={9,0}}}}
local names = {"halo", "lamp", "fire", "bars", "lamp2"}
local s = Sprite(CW, CH, ColorMode.RGB); s.layers[1].name = "halo"; for i = 2, 5 do s:newLayer().name = names[i] end
for i = 2, #seq do s:newEmptyFrame() end
local sheet = Image(CW*#seq, CH, ColorMode.RGB); sheet:clear(0)
local tag
for i, q in ipairs(seq) do local L = {}; for _, n in ipairs(names) do L[n] = K.new(CW, CH) end; lamp(L, q[3], q[4]); s.frames[i].duration = q[2]/1000
  for j, n in ipairs(names) do local im = L[n]:image(); s:newCel(s.layers[j], i, im, Point(0,0)); sheet:drawImage(im, Point((i-1)*CW, 0)) end
  if tag and tag.name == q[1] then tag.toFrame = s.frames[i] else tag = s:newTag(i, i); tag.name = q[1] end end
s:saveAs(DIR.."oath_lamp.aseprite"); sheet:saveAs(DIR.."oath_lamp_sheet.png"); s:close(); print("cellar", #seq)
