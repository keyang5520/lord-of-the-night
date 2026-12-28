-- 몰락한 마을의 흔적 (영지 땅에 납작하게 놓임, 한 칸 16도트): 하루에 조금씩 치워져 사라짐 (scripts/territory/fallen_land.gd)
-- SRC2 = art/source/battle_ui/ (붓) · HERE = 이 폴더 · OUT3 = assets/pixel/td/fallen/
dofile(SRC2.."battle_kit.lua")
local WOOD, WOODL, WOODD, STONE = "8a5a48", "b07a58", "4e3234", "9a93a8"
local function out(name, w, h) local i = Image(w, h, ColorMode.RGB); for k, c in pairs(B.p) do local x, y = k % W, k // W; if x < w and y < h then i:drawPixel(x, y, c) end end
  local s = Sprite(w, h, ColorMode.RGB); s:newCel(s.layers[1], 1, i, Point(0, 0)); s:saveAs(HERE.."fallen_"..name..".aseprite"); i:saveAs(OUT3..name..".png"); s:close() end
local function weed(x, y, h, a, b) for k = -2, 2 do for j = 0, h - abs(k)*2 do px(x + k + floor(k*j/5), y - j, j > h*.6 and b or a) end end end
local function dirt(cx, cy, rx, ry) for y = floor(cy-ry), floor(cy+ry) do for x = floor(cx-rx), floor(cx+rx) do local u, v = (x+.5-cx)/rx, (y+.5-cy)/ry; if u*u+v*v + (hash(x, y, 4)-.5)*.35 < 1 then px(x, y, tone({"6e5444", "7c6050", "665040"}, noise(x/3, y/2, 5))) end end end end
local function plank(x0, y0, x1, y1, w) B:obj(INK, function(o) o:line(x0, y0, x1, y1, WOOD, w or 4) end); B:line(x0, y0-1, x1, y1-1, WOODL, 1) end
local function stone(x, y, w, h) B:obj(INK, function(o) o:rect(x, y, w, h, STONE); o:rect(x, y, w, 2, "c6c0d2"); o:rect(x+w-2, y+1, 2, h-1, "6e6880"); o:rect(x, y+h-1, w, 1, "6e6880") end) end

-- 헐린 집터: 주춧돌 네 줄 · 안쪽 마른 흙 · 쓰러진 기둥 (80×56)
start(3); dirt(40, 30, 34, 20)
for i = 0, 6 do if i ~= 3 then stone(6+i*10, 6 + (i*7)%3, 9, 6) end; if i ~= 1 and i ~= 4 then stone(6+i*10, 46 + (i*5)%3, 9, 7) end end
for i = 0, 3 do if i ~= 2 then stone(4, 14+i*9, 7, 8) end; stone(69, 14+i*9, 7, 8) end
plank(20, 38, 58, 22, 5); plank(26, 18, 40, 30, 4); plank(48, 40, 62, 38, 4); weed(16, 34, 9, "3f7a48", "7ab05a"); weed(62, 32, 11, "3f7a48", "7ab05a"); weed(36, 47, 8, "3f7a48", "7ab05a"); weed(66, 52, 7, "3f7a48", "7ab05a"); out("house", 80, 56)
-- 부서진 수레 (40×28)
start(5); dirt(20, 22, 17, 4); B:obj(INK, function(o) o:poly({{6, 8}, {32, 14}, {30, 22}, {4, 16}}, WOOD); o:line(7, 9, 31, 15, WOODL, 1); for k = 1, 3 do o:line(6+k*6, 10+k, 5+k*6, 17+k, WOODD, 1) end end)
B:obj(INK, function(o) o:ell(32, 20, 7, 6, WOODD); o:ell(32, 20, 4.5, 3.8, "7c6050"); o:line(26, 20, 38, 20, WOODL, 1); o:line(32, 15, 32, 25, WOODL, 1) end); plank(2, 24, 14, 26, 3); weed(10, 25, 7, "3f7a48", "7ab05a"); out("cart", 40, 28)
-- 넘어진 울타리 (48×20)
start(7); plank(2, 6, 28, 9, 3); plank(4, 13, 24, 13, 3); for _, x in ipairs{4, 14, 24} do B:obj(INK, function(o) o:rect(x, 3, 4, 14, WOOD); o:rect(x, 3, 1, 14, WOODL) end) end; plank(30, 16, 45, 9, 3); plank(34, 5, 40, 17, 3); weed(29, 17, 8, "3f7a48", "7ab05a"); weed(44, 18, 6, "3f7a48", "7ab05a"); out("fence", 48, 20)
-- 마른 우물 (32×32)
start(9); dirt(16, 25, 14, 5); B:obj(INK, function(o) o:ell(16, 20, 12, 7, "7c768c"); o:rect(4, 12, 24, 8, "8d879c"); o:ell(16, 12, 12, 6, "bcb6ca"); o:ell(16, 12, 8, 4, "1c1626") end); for k = 0, 3 do R(5+k*6, 14, 1, 8, "5e586e") end; for y = 6, 12 do for x = 20, 29 do if (x-20)+(12-y) > 5 then B.p[y*W+x] = nil end end end; stone(24, 24, 6, 5); weed(6, 28, 8, "3f7a48", "7ab05a"); plank(8, 9, 24, 14, 3); out("well", 32, 32)
-- 잡초 둘 · 흙바닥 (24×16) · 깨진 항아리와 버린 신발 (20×14)
start(13); weed(6, 14, 11, "35683e", "6a9c50"); weed(14, 15, 9, "3f7a48", "86b45e"); weed(20, 13, 7, "35683e", "6a9c50"); px(14, 5, "d8c85a"); px(6, 2, "c8b0d8"); out("weed1", 24, 16)
start(15); weed(5, 13, 8, "4a7a40", "9ab05a"); weed(12, 15, 12, "3f6a3a", "88a04c"); weed(19, 14, 9, "4a7a40", "9ab05a"); R(11, 2, 3, 2, "b0a060"); out("weed2", 24, 16)
start(17); B:obj(INK, function(o) o:ell(7, 8, 5, 4, "b0705a"); o:rect(4, 2, 7, 3, "c88a6c"); o:poly({{8, 3}, {13, 8}, {9, 9}}, "2a1a1c") end); B:obj(INK, function(o) o:rect(14, 9, 5, 3, "5a4450"); o:rect(14, 6, 2, 4, "5a4450") end); out("pot", 22, 14)
