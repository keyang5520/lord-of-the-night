-- 영주 집 앞마당 (272×208, 한 칸 16도트, 영주 집이 가운데에 올라앉음): 돌 광장 · 붉은 달 모자이크 · 장미 화단 · 가로등 · 깃대. 납작하게 땅에 그림
-- SRC2 = art/source/battle_ui/ (붓) · HERE = 이 폴더 · OUT3 = assets/pixel/td/fallen/
dofile(SRC2.."battle_kit.lua")
start(19)
local cx, cy, rx, ry = 136, 122, 130, 80
local cols = {"8f86a0", "9a91ab", "877e97", "a49bb3"}
for y = 30, 206 do for x = 0, 271 do local u, v = (x-cx)/rx, (y-cy)/ry; local d = math.sqrt(u*u + v*v)
  if d < 1 then
    local ring = floor(d*9); local a = math.atan(v, u)/pi*(6 + ring*4) + ring*.5; local fa = a - floor(a); local fr = d*9 - ring
    local seam = fa < .07 or fr < .12; local c = tone(cols, hash(floor(a)+60, ring, 3)); local f = .92 + noise(x/5, y/4, 4)*.16 - (u+v)*.07
    if fr > .86 then f = f*.84 elseif fr < .24 then f = f*1.12 end
    px(x, y, seam and "5c5470" or mul(c, f))
    if d > .955 then px(x, y, (floor(a*2) % 2 == 0) and "b7aec4" or "a198b2") end; if d > .985 then px(x, y, "4c4560") end
  elseif d < 1.03 and (x+y) % 2 == 0 then px(x, y, "2f4a3c") end end end
-- 문 앞 붉은 달 모자이크
for y = 158, 196 do for x = cx-34, cx+34 do local u, v = (x-cx)/32, (y-177)/17; local d = u*u + v*v; if d < 1 then local m = (x-cx+9)^2/ (30*30) + (y-174)^2/(15*15); local moon = d < .78 and m > .62
  local c = d > .82 and "c9a15a" or moon and "d0485a" or "4a3450"; local f = .9 + hash(x//4, y//3, 5)*.2; if x % 4 == 0 or y % 3 == 0 then f = f*.82 end; px(x, y, mul(c, f)) end end end
-- 장미 화단 넷
for _, q in ipairs{{40, 108}, {232, 108}, {62, 166}, {210, 166}} do local x, y = q[1], q[2]
  obj(function(o) o:ell(x, y, 20, 10, "6e6480"); o:ell(x, y-1, 17, 8, "4a3430") end)
  for i = 1, 46 do local a, r = rnd(0, 2*pi), math.sqrt(rnd(0, 1)); local p, s = x + cos(a)*r*15, y - 3 + sin(a)*r*6; R(p, s, 3, 2, i % 3 == 0 and "3f7a48" or "2f5e3c"); if i % 3 == 0 then R(p, s-1, 2, 2, "e0566a"); px(p, s-1, "ff9aa4") elseif i % 7 == 0 then R(p, s-1, 2, 2, "c93a56") end end end
-- 가로등 넷 · 깃대 둘
for _, q in ipairs{{24, 142}, {248, 142}, {92, 200}, {180, 200}} do local x, y = q[1], q[2]; shadow(x+2, y, 7, 2, .6); obj(function(o) o:rect(x-1, y-30, 3, 30, "4a4258"); o:rect(x-4, y-3, 9, 3, "5c5470"); o:rect(x-4, y-39, 9, 10, "ffcf6b"); o:rect(x-5, y-41, 11, 2, "4a4258"); o:rect(x-1, y-39, 1, 10, "4a4258"); o:rect(x-3, y-43, 7, 2, "4a4258") end) end
for _, q in ipairs{{70, 96}, {202, 96}} do local x, y = q[1], q[2]; shadow(x+2, y, 6, 2, .6); obj(function(o) o:rect(x-1, y-62, 3, 62, "7a5a3a"); o:rect(x-3, y-3, 7, 3, "5c5470"); o:ell(x+.5, y-64, 2.5, 2.5, "ffd76b") end); banner(x + 12, y-56, 18, 30, "a01c30", "moon") end
local w, h = 272, 208; local i = Image(w, h, ColorMode.RGB); for k, c in pairs(B.p) do local x, y = k % W, k // W; if x < w and y < h then i:drawPixel(x, y, c) end end
local s = Sprite(w, h, ColorMode.RGB); s:newCel(s.layers[1], 1, i, Point(0, 0)); s:saveAs(HERE.."lord_yard.aseprite"); i:saveAs(OUT3.."lord_yard.png"); s:close()
