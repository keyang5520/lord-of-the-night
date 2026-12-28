-- 구출 전투의 물건 (밤 색, 투명 바탕): hut 사냥꾼 오두막 (120×112, 발밑 가운데 = (60, 104)) · graves 무덤 셋 (128×48, 발밑 = (64, 40))
-- SRC2 · OUT3 (assets/pixel/battle/props/)를 정하고 dofile
dofile(SRC2.."battle_kit.lua")
local function out(name, w, h) local i = Image(w, h, ColorMode.RGB); for k, c in pairs(B.p) do local x, y = k % W, k // W; if x < w and y < h then
    local e = E[k]; if not e or e < 0 then local r, g, b = pc.rgbaR(c), pc.rgbaG(c), pc.rgbaB(c); local l = r*.35 + g*.5 + b*.15; local g2 = e and -e or 0
      c = pc.rgba(min(255, floor((r*.6+l*.4)*.46 + 8 + r*g2*.7)), min(255, floor((g*.6+l*.4)*.46 + 9 + g*g2*.45)), min(255, floor((b*.55+l*.45)*.62 + 20 + b*g2*.2)), 255) end
    i:drawPixel(x, y, c) end end
  local s = Sprite(w, h, ColorMode.RGB); s:newCel(s.layers[1], 1, i, Point(0, 0)); s:saveAs(SRC2.."battle_"..name..".aseprite"); i:saveAs(OUT3..name..".png"); s:close() end

start(5)
obj(function(o) -- 통나무 벽: 둥근 통나무 여섯 단 · 양 끝에 나이테
  for r = 0, 6 do local y = 52 + r*7; for k = 0, 6 do o:rect(18, y+k, 84, 1, mul("8a5a38", ({1.28, 1.15, 1.02, .92, .8, .66, .48})[k+1])) end
    for _, x in ipairs{15, 98} do o:ell(x+3.5, y+3.5, 4.5, 3.6, "b98a58"); o:ell(x+3.5, y+3.5, 2.4, 1.8, "7a5030") end end end)
for _ = 1, 26 do local x, y = ri(24, 94), 52 + ri(0, 6)*7 + ri(2, 4); R(x, y, ri(3, 8), 1, mul("8a5a38", .62)) end
obj(function(o) o:rect(46, 62, 28, 40, "4a2e20"); o:rect(49, 65, 22, 37, "120c14") end)                            -- 문간 (안에 사람이 섬)
obj(function(o) o:poly({{74, 64}, {88, 68}, {88, 103}, {74, 101}}, "7a4c30"); o:line(79, 67, 79, 101, "5a3622", 1); o:line(84, 68, 84, 102, "5a3622", 1); o:rect(75, 74, 13, 2, "5a546e"); o:rect(75, 92, 13, 2, "5a546e") end) -- 열린 문짝
obj(function(o) o:rect(24, 66, 15, 13, "ffc85a"); o:rect(31, 66, 1, 13, "4a2e20"); o:rect(24, 72, 15, 1, "4a2e20") end); for y = 66, 78 do for x = 24, 38 do if x ~= 31 and y ~= 72 then lamp(x, y, "ffc05a") end end end; glow(31, 82, 26, 26)
obj(function(o) -- 지붕: 짚 · 이끼 · 처마 그림자
  o:poly({{2, 58}, {34, 14}, {86, 14}, {118, 58}, {110, 62}, {10, 62}}, "a07c46") end)
for r = 0, 7 do local y = 16 + r*6; for x = 0, 119 do local z = y + (x*7 % 5 < 2 and 1 or 0); for k = 0, 5 do local c = B:get(x, z+k); if c and z+k < 61 and (z+k) < 62 then local f = k == 5 and .55 or k == 4 and .78 or 1.16 - k*.05 - x*.0024; if hash(x//2, r, 4) > .72 then f = f*.86 end; if y < 58 and abs(x-60) < 26 + (z+k-14)*.76 + 2 then px(x, z+k, mul("a07c46", f)) end end end end end
for _, q in ipairs{{24, 46, 9}, {88, 30, 8}, {70, 52, 11}, {44, 24, 6}} do for y = -4, 4 do for x = -q[3], q[3] do if (x/q[3])^2 + (y/4)^2 + (hash(x+20, y+q[1], 5)-.5) < .8 then px(q[1]+x, q[2]+y, tone({"3c5a34", "4e7040", "6a8c4c"}, hash(x+30, y+20, 7))) end end end end
R(18, 62, 84, 2, mul("8a5a38", .4)); obj(function(o) o:rect(84, 2, 12, 22, "7a7490"); o:rect(82, 0, 16, 4, "9a94ac") end); for y = 6, 20, 6 do R(84, y, 12, 1, "56506a") end
obj(function(o) o:line(16, 100, 4, 78, "8a5a38", 2); o:line(4, 78, 8, 74, "8a5a38", 2); for k = 0, 3 do o:rect(99, 96-k*6, 16, 5, k % 2 == 0 and "7a4c30" or "8f5e3a"); o:ell(100, 98.5-k*6, 3, 2.8, "c09460") end end) -- 기댄 활대 · 장작
for x = 14, 106, 5 do for _, q in ipairs{{0, 0}, {1, -1}, {-1, -2}, {2, -3}} do px(x + q[1], 104 + q[2], "4e7040") end end
out("hut", 120, 112)

start(9); foot_y = nil
for _, g in ipairs{{24, 34}, {98, 28, true}, {116, 40}} do grave(g[1], g[2], "a39eb0", g[3]) end
out("graves", 128, 48)
