-- 전투 배경 여덟 곳 (576×324, 밤 · 불빛 두 장씩). 무대가 놓이는 칸은 x 54~522 · y 16~276.
-- gate 붉은달 성문 안 · cloister 수도원 뜰 · crypt 납골당 · keep 남작 성 안뜰 · hall 영주의 방 · post 큰길 검문소 · snow 쇠뿔 고개 · village 우리 마을 앞마당
-- 어느 무대가 어느 그림을 쓰는지는 docs/data/stages.csv의 backdrop 열. ONLY = {"hall"} 처럼 정하면 그것만
dofile(SRC2.."battle_kit.lua")
local P = {}

function P.gate() start(11) -- 불타는 성의 문 안: 열린 문 밖으로 붉은 하늘, 무너진 들보, 붉은달 깃발
  slabs(0, 78, W, H, 34, 19, {"8a7a80", "94848a", "80717a", "9a8a8c"}, 3, "3a3038")
  relief(78, 1.1, 5, 70, 46); cast(78, 20, false)
  for y = 86, 172 do for x = 340, 560 do for _, q in ipairs{{421, 106, 62, 24}, {496, 128, 60, 24}} do local a, b = (x-q[1])/q[3], (y-q[2])/q[4]; local ray = noise(math.atan(b, a)*5, 2, 9)*.55; local d = math.sqrt(a*a+b*b) + ray; if d < .62 then shadeAt(x, y, .45) elseif d < .82 then shadeAt(x, y, .66) elseif d < 1 and (x+y) % 2 == 0 then shadeAt(x, y, .78) end end end end
  for k = 0, 3 do for i = 0, 150 do local x = 330 - i; local y = floor(196 + k*3 + sin(i/26)*5 + noise(i/7, k, 4)*3); local w = i < 26 and 4 or 2; if noise(i/6, k+9, 5) > .26 + i/520 then R(x, y, 2, w, k % 2 == 0 and "7a1c28" or "94283a") end end end; for _, q in ipairs{{334, 200, 17, 6}, {326, 204, 10, 4}} do for y = -8, 8 do for x = -20, 20 do if (x/q[3])^2 + (y/q[4])^2 < .8 + hash(x+30, y+30, 3)*.3 then px(q[1]+x, q[2]+y, (x+y < -6) and "a83444" or "7a1c28") end end end end
  wall(0, W, 14, 78, {"7d6f80", "857687", "746678", "8d7e8c"}, 5); cap(0, W, 14, "8d7e8c", false); foot(78, 12)
  arch(288, 78, 86, 72, "a08e96", "2a0f16")
  for y = 6, 77 do for x = 244, 332 do if B:get(x, y) == C("2a0f16") then local k = (y-6)/72 + (hash(x, y, 1)-.5)*.08
    local c = k < .3 and "7a1c24" or k < .55 and "b8322a" or k < .78 and "e8662e" or "ffb04a"; px(x, y, c); lamp(x, y, c) end end end
  for _, h in ipairs{{258, 16}, {272, 9}, {300, 19}, {318, 12}} do for y = 78-h[2]-4, 77 do for x = h[1]-8, h[1]+8 do if abs(x-h[1]) < min(8, (y-(78-h[2]-5))*1.2) then px(x, y, "1c0c12"); lamp(x, y, "1c0c12") end end end end
  for x = 252, 324, 12 do for y = 9, 33 do for a = x, x+2 do px(a, y, a == x and "4a3a44" or "2a2028"); E[y*W+a] = nil end end; for a = 0, 2 do R(x+a, 34+a, 3-a, 1, "4a3a44") end end
  obj(function(o) o:poly({{240, 20}, {222, 30}, {222, 98}, {240, 82}}, "6a4430"); o:line(228, 30, 228, 92, "4a2c22", 1); o:line(234, 26, 234, 86, "4a2c22", 1); o:rect(222, 44, 18, 3, "5a546e"); o:rect(222, 74, 18, 3, "5a546e") end)
  obj(function(o) o:poly({{336, 20}, {354, 30}, {354, 98}, {336, 82}}, "5a3828"); o:line(347, 30, 347, 92, "3a221c", 1); o:line(341, 26, 341, 86, "3a221c", 1); o:rect(336, 44, 18, 3, "5a546e"); o:rect(336, 74, 18, 3, "5a546e") end)
  for y = 78, 156 do local w = 40 + (y-78)*.8; for x = floor(288-w), floor(288+w) do local i = y*W+x; if (abs(x-288) < w*.75 or (x+y) % 2 == 0) and not E[i] then E[i] = -(.46 - (y-78)*.005) end end end
  banner(150, 20, 30, 44, "a01c30", "moon"); banner(426, 20, 30, 38, "8a182a", "moon"); banner(66, 20, 26, 42, "a01c30", "moon"); banner(512, 20, 26, 44, "a01c30", "moon")
  sconce(196, 48); sconce(384, 48); sides("7d6f80", 34)
  beam(470, 132, 520, 118, true); beam(398, 112, 446, 96, true); glow(420, 100, 70, 40); glow(496, 124, 60, 40)
  rubble(456, 92, 7, "8d7e8c"); rubble(70, 118, 6, "8d7e8c"); rubble(500, 250, 8, "857687"); crate(92, 250, 18); crate(112, 258, 15); barrel(66, 246); rubble(196, 268, 4, "857687")
  obj(function(o) o:poly({{160, 260}, {206, 252}, {214, 262}, {170, 272}}, "8a182a"); o:line(158, 262, 172, 274, "c98a34", 2) end); B:ell(190, 262, 5, 4, "ffe6c8"); B:ell(192, 261, 4, 3, "8a182a")
  front("7d6f80", true); save("gate") end

function P.cloister() start(23) -- 수도원 뜰: 회랑 · 색유리 · 무덤 · 돌 샘
  slabs(0, 70, W, H, 30, 17, {"9a958e", "a39e96", "918c88", "aaa49a"}, 6, "5a5a4a")
  for y = 70, H-1 do for x = 0, W-1 do local u, v = (x-300)/205, (y-176)/80; if u*u + v*v + (fbm(x/14, y/10, 6)-.5)*1.5 > 1 then px(x, y, tone({"3c5a36", "486a3c", "557842", "638548"}, (fbm(x/22, y/13, 4) + (hash(x, y, 3)-.5)*.13 - .18)/.64)) end end end
  relief(70, 1.5, 9, 60, 36); cast(72, 18, false)
  tufts(120, 30, 84, W-30, 110, "33502e", "567c40", "86a852"); tufts(150, 30, 236, W-30, 286, "33502e", "567c40", "86a852"); tufts(60, 34, 110, 100, 240, "33502e", "567c40", "86a852"); tufts(60, 480, 110, 540, 240, "33502e", "567c40", "86a852"); pebbles(40, 60, 100, 520, 270, "c8c2b4", "8a857c")
  wall(0, W, 6, 72, {"8d889c", "9690a4", "847f94", "a09aac"}, 7, 22, 10); foot(72, 12)
  for i = 0, 5 do if i ~= 3 then local x = 58 + i*92; arch(x, 72, 44, 52, "b0aabb", "2a2636"); R(x-22, 66, 44, 6, "4a4658"); R(x-22, 66, 44, 1, "6a667a"); for k = 0, 2 do R(x-14+k*11, 40, 6, 26, "34304a") end end end
  lancet(334, 66, 34, 58, {"c43a4e", "4a6ac0", "e8b84a", "6a4a9a", "3f9c98"}); glow(334, 92, 50, 40)
  for _, x in ipairs{104, 196, 288, 380, 472} do column(x, 84, 64, "b0aabb") end; sconce(242, 36); sconce(426, 36)
  for y = 0, H-1 do for x = 0, 46 do local a, b = 24 + noise(y/12, 1, 4)*16, 24 + noise(y/12, 5, 4)*16
    if x < a then px(x, y, x > a-3 and "1c3222" or tone({"2c4a30", "355638", "406640", "588048"}, noise(x/4, y/3, 9))) end
    if x < b then px(W-1-x, y, x > b-3 and "182c1e" or tone({"26402c", "2f4c34", "3a5c3c", "4e7244"}, noise(x/4, y/3, 19))) end end end
  for _, g in ipairs{{78, 122}, {108, 132, true}, {74, 168}, {506, 128, true}, {484, 262}, {512, 246}, {92, 262, true}, {126, 270}} do grave(g[1], g[2], "a39eb0", g[3]) end
  shadow(304, 270, 38, 9, .6); obj(function(o) o:ell(300, 262, 30, 11, "8d889c"); o:ell(300, 256, 30, 11, "b8b2c2"); o:ell(300, 256, 24, 8, "3a5a80"); o:ell(294, 254, 14, 3, "6a90b8"); o:rect(296, 234, 9, 20, "9a94a8"); o:rect(296, 234, 2, 20, "c8c2d0"); o:ell(300, 234, 11, 4, "c8c2d0"); o:ell(300, 234, 7, 2, "3a5a80") end)
  bush(60, 214, 15, "2f5a38", "3c6c40", "6a9850"); bush(524, 194, 16, "2f5a38", "3c6c40", "6a9850"); bush(438, 274, 12, "2f5a38", "3c6c40", "6a9850")
  front("8d889c", false); save("cloister") end

function P.crypt() start(37) -- 납골당: 벽감마다 해골과 촛불 · 돌관 · 바닥의 마른 피
  tiles(74, 38, 24, "6a657a", "575268", 8, "2a2734"); relief(74, 1.0, 5, 66, 42); wall(0, W, 4, 74, {"5f5a70", "686378", "575268"}, 7, 24, 11); foot(74, 14); cast(74, 18, false)
  for i = 0, 6 do local x = 52 + i*79; arch(x, 66, 48, 46, "7f7a92", "16131e"); obj(function(o) o:rect(x-21, 54, 42, 12, "8d88a0"); o:rect(x-21, 54, 42, 3, "aaa4b8") end)
    if i % 2 == 0 then for k = -1, 1 do skull(x + k*13, 53) end
    else for k = 0, 2 do local h = 13 + (k*5) % 8; R(x-13+k*10, 54-h, 5, h, "e8dcc0"); R(x-13+k*10, 54-h, 1, h, "fff4dc"); R(x-13+k*10+4, 54-h, 1, h, "b8a884"); flame(x-10.5+k*10, 54-h, .55) end; glow(x, 42, 48, 40) end end
  for _, x in ipairs{91, 249, 328, 486} do column(x, 92, 80, "7f7a92") end; sides("5f5a70", 30)
  for _, g in ipairs{{76, 176}, {500, 214}} do local x, y = g[1], g[2]; shadow(x+4, y+2, 38, 9, .5); obj(function(o) o:rect(x-30, y-14, 60, 16, "6a6580"); o:rect(x-30, y-26, 60, 13, "9a95ac"); o:rect(x-30, y-26, 60, 2, "bcb6ca"); o:rect(x-23, y-22, 46, 5, "857f98"); o:rect(x-3, y-24, 5, 9, "857f98"); for k = -2, 2 do o:rect(x+k*12-3, y-10, 5, 9, "4a465e"); o:rect(x+k*12-3, y-10, 5, 1, "8d88a0") end end) end
  for _, r in ipairs{{104, 48}, {96, 44}, {58, 27}} do for i = 0, 719 do local a = i/360*pi; if (i // 40) % 6 ~= 5 or r[1] < 60 then px(floor(340 + cos(a)*r[1]), floor(184 + sin(a)*r[2]), "9a4254"); px(floor(340 + cos(a)*r[1]), floor(185 + sin(a)*r[2]), "5a2836") end end end
  for i = 0, 4 do local a, b = -pi/2 + i*4*pi/5, -pi/2 + (i+1)*4*pi/5; B:line(340 + cos(a)*96, 184 + sin(a)*44, 340 + cos(b)*96, 184 + sin(b)*44, "9a4254", 2) end; for i = 0, 9 do local a = -pi/2 + i*pi/5; local x, y = floor(340 + cos(a)*104), floor(184 + sin(a)*48); if i % 2 == 0 then R(x-2, y-7, 5, 8, "e8dcc0"); R(x-2, y-7, 1, 8, "fff4dc"); flame(x, y-7, .55); glow(x, y-2, 24, 14) end end
  -- 큰 해골 무더기
  shadow(196, 250, 62, 14, .5); for r = 0, 5 do for k = 0, 9 - r*2 do skull(floor(150 + r*10 + k*10 + (r%2)*2 + hash(k, r, 3)*4), floor(258 - r*8 + hash(k, r, 5)*3), 1.08 - r*.02 - k*.045) end end
  rubble(436, 264, 6, "787386"); for _ = 1, 30 do local x, y = ri(50, 520), ri(100, 276); R(x, y, ri(3, 7), 2, "d8d0c0"); px(x-1, y-1, "f0e8d8"); shadeAt(x+2, y+2, .7) end
  front("5f5a70", false); save("crypt") end

function P.keep() start(41) -- 남작 성 안뜰: 닫힌 쇠살문 · 태양 깃발 · 창 걸이 · 우물
  cobbles(76, 15, 10, {"8a7f70", "9a8e7c", "7e7466", "a89a86", "928470"}, 3, "3e372e"); relief(76, 1.4, 5, 74, 44)
  local cx, cy = 300, 186; for y = cy-70, cy+70 do for x = cx-142, cx+142 do local u, v = (x-cx)/2, y-cy; local d = math.sqrt(u*u+v*v); local a = (math.atan(v, u)/pi*8) % 1; local ray = d > 32 and d < 32 + (1-abs(a*2-1))*30; local on = d < 24 or d > 26 and d < 29 or ray or d > 64 and d < 68
    if on then local c = d < 24 and "d2a04a" or ray and "c08a3a" or "a8763a"; local f = .9 + hash(x//5, y//4, 6)*.22 - (u+v)*.0024; if x % 5 == 0 or y % 4 == 0 then f = f*.78 end; px(x, y, mul(c, f)) elseif d < 68 then local c = B:get(x, y); px(x, y, mul(c, .72, .68, .68)) end end end
  for _, o in ipairs{0, 26} do for y = 78, 180 do local x = floor(420 + o - 13 + (y-78)*.5 + sin(y/20)*4); if hash(y//4, o, 3) > .2 then shadeAt(x, y, .6); shadeAt(x+1, y, .66) end end end
  wall(0, W, 16, 76, {"8c7f78", "958880", "82756e", "a09288"}, 5, 24, 11); cap(0, W, 16, "a09288", true); foot(76, 13); cast(76, 20, true)
  arch(420, 76, 60, 58, "b0a294", "1c1620"); for x = 394, 446, 9 do R(x, 26, 3, 50, "5a5464"); R(x, 26, 1, 50, "8a84a0") end; for y = 34, 74, 12 do R(391, y, 58, 2, "6a647a") end
  for _, x in ipairs{76, 206, 334, 504} do banner(x, 24, 28, 40, "7a2030", "sun") end; sconce(140, 48); sconce(270, 48); sides("8c7f78", 32)
  for _, q in ipairs{{76, 116, 20}, {98, 122, 16}, {82, 136, 14}, {504, 118, 18}, {486, 126, 14}} do crate(q[1], q[2], q[3]) end; barrel(512, 268); barrel(494, 274); barrel(70, 264)
  shadow(292, 116, 34, 6, .6); obj(function(o) o:rect(262, 96, 60, 5, "7a4e30"); o:rect(266, 100, 4, 16, "5a3822"); o:rect(314, 100, 4, 16, "5a3822"); for i = 0, 4 do o:line(271+i*11, 112, 267+i*11, 72, "8a5a38", 2); o:poly({{262+i*11, 74}, {266+i*11, 61}, {271+i*11, 74}}, "d2cfe6") end end)
  shadow(124, 274, 36, 8, .6); obj(function(o) o:ell(120, 262, 26, 10, "82756e"); o:rect(94, 250, 52, 12, "8c7f78"); for k = 0, 5 do o:rect(94+k*9, 251, 1, 13, "5e544e") end; o:ell(120, 250, 26, 10, "b0a294"); o:ell(120, 250, 19, 7, "1c2636"); o:rect(98, 214, 4, 36, "6a4430"); o:rect(138, 214, 4, 36, "6a4430"); o:poly({{86, 219}, {120, 200}, {154, 219}}, "7a2030"); o:poly({{86, 219}, {120, 200}, {122, 203}, {98, 219}}, "a03044"); o:rect(100, 224, 40, 3, "8a5a38"); o:rect(119, 226, 2, 18, "c8b898") end)
  front("8c7f78", true); save("keep") end

function P.hall() start(53) -- 케일 성 영주의 방: 태양 벽걸이 아래 옥좌 · 융단 · 달빛 창 · 책장 · 갑옷
  for y = 0, H-1 do for x = 0, W-1 do local r = y // 11; local off = (r*37) % 90; local plank = (x + off) // 90; local v = y % 11
    px(x, y, mul(tone({"7a4c34", "84543a", "70442e", "8c5c40"}, hash(plank, r, 3)), (v == 10 or (x+off) % 90 == 0) and .5 or (.92 + noise(x/26, y/2, 5)*.18) * (v == 0 and 1.18 or 1))) end end
  wall(0, W, 0, 50, {"6a4a50", "735258", "614248"}, 5, 26, 12); R(0, 50, W, 22, "5a3428"); for x = 0, W, 22 do R(x, 52, 19, 18, "6e4432"); R(x, 52, 19, 1, "9a6444"); R(x+2, 55, 15, 12, "5e3828"); R(x+2, 66, 15, 1, "7e5038") end; R(0, 48, W, 3, "a87048")
  for y = 84, 280 do local w = 118 + (y-84)*.32; for x = floor(300-w), floor(300+w) do local e = min(x - (300-w), (300+w) - x, y-84, 280-y); local c = (e < 2 or e >= 7 and e < 9) and "d6a13c" or e < 7 and "5a1424"
    if not c then local d = abs((x-300) % 44 - 22) + abs((y-84) % 30 - 15)*1.3; c = d < 4 and "e0a84a" or d < 8 and "5a1424" or d < 10 and "c8505a" or tone({"82203a", "8a2238", "942840"}, noise(x/4, y/3, 6)) end; px(x, y, c) end end
  relief(72, .8, 6, 90, 60); foot(72, 14); cast(72, 18, false)
  for _, x in ipairs{96, 504} do obj(function(o) o:ell(x, 18, 20, 20, "8d86a0"); o:rect(x-20, 16, 40, 34, "8d86a0") end); for y = 0, 47 do for a = x-16, x+16 do if (a-x)^2 + (y-18)^2 < 256 or y > 18 then local lead = (a-x) % 11 == 0 or y % 13 == 0; local c = lead and "2a2436" or (y < 26 and "24305c" or "3a4c84"); px(a, y, c); if not lead then lamp(a, y, c) end end end end end
  B:ell(100, 14, 5, 5, "ffe6c8"); for y = 9, 19 do for x = 95, 105 do if (x-100)^2 + (y-14)^2 < 25 then lamp(x, y, "ffe6c8") end end end
  banner(300, -4, 78, 64, "7a1c30", ""); R(260, 0, 80, 44, "7a1c30"); for i = 0, 15 do local a = i/8*pi; B:line(300 + cos(a)*11, 20 + sin(a)*11, 300 + cos(a)*(i % 2 == 0 and 20 or 16), 20 + sin(a)*(i % 2 == 0 and 20 or 16), "e8b84a", 2) end; B:ell(300, 20, 11, 11, "ffd76b"); B:ell(300, 20, 7, 7, "c98a34"); B:ell(298, 18, 4, 4, "ffe9a8")
  for _, x in ipairs{160, 226, 374, 440} do column(x, 90, 88, "9a7a74") end; sconce(192, 32); sconce(408, 32)
  shadow(304, 102, 38, 8, .5); obj(function(o) o:rect(268, 86, 64, 15, "8d86a0"); o:rect(268, 86, 64, 4, "b8b2c8"); o:rect(281, 46, 38, 42, "9a6a2c"); o:rect(281, 46, 3, 42, "d6a13c"); o:rect(286, 51, 28, 26, "8a2238"); o:rect(286, 51, 28, 2, "5a1424"); o:rect(286, 76, 28, 10, "a83048"); o:rect(277, 68, 7, 20, "c98a34"); o:rect(316, 68, 7, 20, "a87428"); o:poly({{281, 47}, {286, 34}, {291, 44}, {300, 29}, {309, 44}, {314, 34}, {319, 47}}, "e8b84a") end)
  for _, q in ipairs{{40, 106}, {544, 106}} do obj(function(o) o:rect(q[1]-28, q[2]-68, 56, 68, "5c3828"); o:rect(q[1]-28, q[2]-68, 56, 2, "8a5a3c"); for r = 0, 3 do o:rect(q[1]-25, q[2]-64+r*16, 50, 13, "20141a"); local x = q[1]-24; while x < q[1]+21 do local w, h = ri(3, 5), ri(8, 12); local c = tone({"7a3040", "3c5080", "8a7040", "4a6a50", "6a4a7a"}, rnd(0, .99)); o:rect(x, q[2]-51+r*16-h, w, h, c); o:rect(x, q[2]-51+r*16-h, 1, h, mul(c, 1.4)); x = x + w + 1 end end end) end
  shadow(90, 218, 48, 11, .55); obj(function(o) o:rect(46, 176, 80, 26, "9a6238"); o:rect(46, 176, 80, 3, "c08a54"); o:rect(46, 202, 80, 5, "6a4024"); o:rect(50, 207, 6, 11, "5a3420"); o:rect(116, 207, 6, 11, "5a3420"); o:poly({{58, 182}, {90, 180}, {94, 196}, {62, 198}}, "e8dcc0"); o:line(66, 186, 86, 184, "8a6a4a", 1); o:line(67, 190, 88, 188, "8a6a4a", 1); o:rect(104, 182, 5, 12, "f0e0c0"); o:rect(100, 194, 13, 2, "c98a34") end); flame(106.5, 181, .7); glow(106, 184, 56, 36)
  for _, q in ipairs{{522, 186}, {522, 262}, {60, 276}} do armor(q[1], q[2]) end
  front("6a4a50", false); save("hall") end

function P.post() start(61) -- 큰길 검문소: 바퀴 자국 난 길 · 초소 · 말뚝 울타리
  ground({"4a5c30", "576a36", "64783e", "728646"}, 5); for y = 0, H-1 do for x = 0, W-1 do local d = abs(y - 178 - sin(x/70)*12) - 46 - fbm(x/18, y/18, 4)*20; if d < 0 then px(x, y, tone({"7c5e3c", "8a6a44", "967650", "a2825a"}, (fbm(x/13, y/5, 8)-.2)/.6)) elseif d < 5 and (x+y) % 2 == 0 then px(x, y, "7c6a40") end end end
  for _, o in ipairs{-16, 14} do for x = 0, W-1 do if hash(x//5, o+40, 2) > .2 then local y = floor(178 + sin(x/70)*12 + o + noise(x/9, o+40, 3)*3); R(x, y, 1, 3, "6e5236"); px(x, y+3, "b49468") end end end
  tufts(150, 20, 74, W-20, 122, "3a4c28", "6a8040", "9ab058"); tufts(190, 20, 236, W-20, 300, "3a4c28", "6a8040", "9ab058"); pebbles(60, 40, 130, 540, 232, "c0a680", "7a6040")
  for x = -6, W+10, 26 do pine(x + ri(-6, 6), 60 + ri(-6, 12), 62 + ri(-8, 14), "24462c", "2e5636", "4a7844") end; foot(72, 10); relief(72, 1.7, 9, 58, 34)
  shadow(482, 124, 56, 14, .55); obj(function(o) o:rect(436, 62, 74, 58, "8a5a38"); for y = 66, 116, 8 do o:rect(436, y, 74, 2, "6a4228") end; o:rect(436, 62, 4, 58, "a87048"); o:poly({{422, 67}, {473, 26}, {524, 67}}, "7a2a34"); o:poly({{422, 67}, {473, 26}, {477, 31}, {438, 67}}, "a03a44"); for k = 1, 4 do o:line(473-k*10, 26+k*8, 473+k*10, 26+k*8, "5a1c26", 1) end; o:rect(422, 67, 102, 4, "4a1a24"); o:rect(460, 82, 24, 38, "2a1a18"); o:rect(488, 78, 17, 14, "ffcf6b") end)
  for y = 78, 91 do for x = 488, 504 do if x == 496 or y == 84 then px(x, y, "6a4228") else lamp(x, y, "ffcf6b") end end end; glow(496, 92, 54, 42)
  obj(function(o) o:rect(399, 62, 3, 70, "7a5234") end); banner(414, 68, 24, 40, "7a2030", "sun")
  for _, q in ipairs{{352, 128}, {352, 240}} do shadow(q[1]+6, q[2]+2, 40, 6, .6); obj(function(o) o:rect(q[1]-32, q[2]-12, 68, 6, "7a4e30"); o:rect(q[1]-32, q[2]-12, 68, 2, "a87048"); for i = 0, 5 do o:line(q[1]-28+i*12, q[2]+2, q[1]-18+i*12, q[2]-24, "9a6840", 3); o:line(q[1]-18+i*12, q[2]+2, q[1]-28+i*12, q[2]-24, "6a4228", 3) end end) end
  crate(530, 144, 18); crate(514, 152, 14); barrel(546, 160); barrel(430, 268); crate(80, 118, 16)
  shadow(114, 266, 46, 8, .6); obj(function(o) o:rect(78, 234, 68, 18, "8a5a38"); o:rect(78, 234, 68, 3, "b07848"); for i = 0, 5 do o:rect(80+i*11, 238, 1, 13, "5a3822") end; for _, x in ipairs{92, 132} do o:ell(x, 256, 11, 11, "4a2c1c"); o:ell(x, 256, 8, 8, "8a5a38"); o:line(x-7, 256, x+7, 256, "4a2c1c", 2); o:line(x, 249, x, 263, "4a2c1c", 2) end; o:rect(84, 218, 26, 16, "c8b898"); o:rect(84, 218, 26, 3, "e8dcc0"); o:rect(112, 224, 24, 10, "a89878") end)
  for _, y in ipairs{102, 252, 292} do pine(14, y, 66, "24462c", "2e5636", "4a7844"); pine(566, y+10, 66, "24462c", "2e5636", "4a7844") end; for x = -4, W+10, 30 do bush(x + ri(-5, 5), 320 + ri(-4, 4), 20, "1f3c28", "284a30", "3f6a3c") end; save("post") end

function P.snow() start(71) -- 쇠뿔 고개: 눈밭 · 갱도 문 · 용광로
  ground({"b4c0d8", "c4cee2", "d4dcec", "e4eaf4"}, 6, 34, 14); for y = 0, H-1 do for x = 0, W-1 do if fbm(x/50, y/9, 15) > .58 and (x + y*2) % 3 == 0 then px(x, y, "a4b0cc") end end end
  for y = 78, H-1 do for x = 0, W-1 do local c1 = 300 - (y-78)*.55 + sin(y/22)*10; local d = min(abs(x-c1)/(26 + (y-78)*.12), y < 170 and x > 280 and x < 500 and abs(y - (128 + (500-x)*.12))/13 or 9) + (fbm(x/9, y/6, 5)-.5)*.5
    if d < .72 then px(x, y, tone({"8a8698", "9a96a8", "7c788a", "a6a2b2"}, fbm(x/6, y/4, 3))) elseif d < .95 then px(x, y, "a4aec8") end end end; relief(76, 2.0, 5, 64, 34); pebbles(26, 240, 100, 340, 270, "c4c0cc", "5a5464")
  for y = 0, 90 do for x = 0, W-1 do local r = 34 + fbm(x/40, 2, 4)*56; if y < r then px(x, y, y > r-4 and "3a3a50" or y < r*.35 + noise(x/9, y/9, 3)*14 and tone({"c4cee2", "dfe6f2", "f0f4fa"}, noise(x/5, y/4, 2)) or tone({"4a4a62", "565670", "64647e", "74748c"}, (fbm(x/10 + y/16, y/7, 8)-.2)/.6)) end end end; foot(76, 12)
  arch(300, 80, 74, 64, "8d92ac", "17141f"); for i = 0, 6 do R(265+i*10, 20, 5, 60, i % 2 == 0 and "5a546e" or "6a647e"); R(265+i*10, 20, 1, 60, "8a84a0") end; for _, y in ipairs{38, 60} do R(263, y, 74, 4, "8a84a0"); for k = 0, 5 do R(268+k*13, y+1, 2, 2, "d2cfe6") end end
  obj(function(o) o:poly({{256, 26}, {234, 22}, {224, 8}, {238, 14}, {260, 16}}, "e8dcc0"); o:poly({{344, 26}, {366, 22}, {376, 8}, {362, 14}, {340, 16}}, "e8dcc0") end); sconce(230, 54); sconce(370, 54)
  shadow(480, 130, 48, 10, .7); obj(function(o) o:rect(442, 88, 64, 38, "7a747e"); for k = 0, 3 do o:rect(442, 96+k*8, 64, 1, "56505a") end; o:rect(442, 88, 64, 4, "a8a4b0"); o:rect(456, 54, 26, 36, "6a646e"); o:rect(456, 54, 4, 36, "8a8490"); o:ell(469, 112, 17, 14, "2a1a1c"); o:rect(452, 112, 34, 14, "2a1a1c") end)
  for y = 100, 125 do for x = 453, 485 do if B:get(x, y) == C("2a1a1c") and noise(x/3, y/4, 6) + (y-104)/18 > .7 then local c = y > 117 and "ffd98a" or y > 110 and "ff8a2e" or "c8432a"; px(x, y, c); lamp(x, y, c) end end end; glow(469, 124, 82, 50)
  shadow(412, 138, 18, 5, .7); obj(function(o) o:poly({{390, 118}, {430, 118}, {422, 126}, {402, 126}}, "8a84a0"); o:rect(406, 126, 12, 10, "5a546e"); o:rect(390, 118, 40, 2, "d2cfe6"); o:rect(402, 134, 20, 3, "6a647e") end)
  for _, q in ipairs{{20, 96}, {556, 104}, {60, 124}, {546, 178}, {30, 194}, {70, 272}, {522, 282}} do pine(q[1], q[2], 70, "2c4a4c", "38585a", "e4eaf4") end
  for _, q in ipairs{{126, 112, 5}, {500, 236, 6}, {200, 268, 5}, {110, 216, 4}} do rubble(q[1], q[2], q[3], "7c7a90"); R(q[1]-8, q[2]-8, 16, 3, "f0f4fa") end; crate(522, 142, 16); barrel(540, 150)
  for x = -4, W+12, 34 do B:ell(x + ri(-6, 6), 322, 28, 18 + ri(-4, 4), "8f9cba") end; for x = -4, W+12, 30 do B:ell(x + ri(-6, 6), 328, 26, 18, "b4c0d8"); B:ell(x + ri(-6, 6), 330, 20, 16, "d4dcec") end; save("snow") end

local function house(x, y, w, h, roof) shadow(x+6, y+2, w*.6, 9, .55); obj(function(o) o:rect(x-w/2, y-h, w, h, "d8bc94"); o:rect(x-w/2, y-14, w, 14, "8a84a0"); o:rect(x-w/2, y-14, w, 2, "b0aabb"); for k = 0, 3 do o:rect(x-w/2 + k*(w-4)/3, y-h, 4, h, "6a4430") end; o:rect(x-w/2, y-h/2-4, w, 3, "6a4430")
    o:poly({{x-w/2-9, y-h+4}, {x-w/2+10, y-h-32}, {x+w/2-10, y-h-32}, {x+w/2+9, y-h+4}}, roof); o:rect(x-w/2+10, y-h-32, w-20, 3, mul(roof, 1.4)); o:rect(x+w/4, y-h-46, 12, 20, "7a7490"); o:rect(x+w/4, y-h-46, 12, 3, "b0aabb") end)
  for r = 0, 5 do for a = floor(x-w/2-4), floor(x+w/2+4), 9 do local yy = y-h-26+r*6; if B:get(a, floor(yy)) == C(roof) then R(a + (r%2)*4, yy, 7, 1, mul(roof, .62)) end end end; obj(function(o) o:rect(x-7, y-24, 14, 24, "5a3422"); o:rect(x-7, y-24, 2, 24, "8a5a38"); o:rect(x+3, y-12, 2, 2, "ffcf6b") end)
  for s = -1, 1, 2 do local a, b = floor(x + s*w*.3 - 5), floor(y-h+9); obj(function(o) o:rect(a, b, 11, 11, "ffd06a") end); for yy = b, b+10 do for xx = a, a+10 do if xx == a+5 or yy == b+5 then px(xx, yy, "6a4430") else lamp(xx, yy, "ffc85a") end end end; glow(a+5, b+14, 30, 26) end end
function P.village() start(83) -- 우리 마을: 영주 집 앞마당
  ground({"3f6a38", "4b783e", "588646", "68964e"}, 5); for y = 96, H-1 do for x = 0, W-1 do local w = 15 + (y-96)*.1; local d = min(abs(x - 292 - sin(y/30)*8)/w, y < 215 and abs(x - (104 + (y-100)*1.7))/15 or 9, y < 215 and abs(x - (474 - (y-102)*1.6))/15 or 9, abs(y - 206 - sin(x/46)*9)/22) + (fbm(x/10, y/7, 4)-.5)*.7
    if d < .74 then px(x, y, tone({"947048", "a07a50", "ac8658", "b89464"}, (fbm(x/9, y/5, 8)-.2)/.6)) elseif d < .92 and (x+y) % 2 == 0 then px(x, y, "7c8044") end end end; relief(58, 1.7, 9, 58, 34); tufts(110, 24, 100, W-24, 128, "33582e", "62924a", "96bc5e"); tufts(170, 24, 246, W-24, 300, "33582e", "62924a", "96bc5e"); pebbles(50, 110, 140, 480, 240, "d0b488", "86663f")
  for x = -8, W+10, 28 do pine(x + ri(-6, 6), 50 + ri(-6, 8), 58, "24502e", "306038", "4f8848") end; foot(58, 8)
  house(292, 96, 104, 50, "7a3f8a"); house(104, 100, 72, 38, "a8323e"); house(474, 102, 78, 40, "3f7a50")
  for x = 34, 180, 17 do obj(function(o) o:rect(x-1, 257, 19, 3, "a87048"); o:rect(x-1, 265, 19, 3, "7a4e30"); o:rect(x, 252, 4, 20, "8a5a38") end) end
  crate(400, 114, 16); barrel(420, 118); barrel(180, 114); shadow(474, 256, 30, 7, .6); obj(function(o) o:ell(470, 246, 22, 9, "7a7490"); o:rect(448, 234, 44, 12, "8d86a0"); for k = 0, 4 do o:rect(448+k*9, 236, 1, 14, "5a5470") end; o:ell(470, 234, 22, 9, "b8b2c8"); o:ell(470, 234, 16, 6, "24304c") end)
  for _, q in ipairs{{530, 152, 13}, {40, 162, 14}, {520, 274, 14}, {210, 276, 11}} do bush(q[1], q[2], q[3], "2f5a38", "3c6c40", "6a9850") end; for x = -4, W+12, 30 do bush(x + ri(-5, 5), 322 + ri(-4, 4), 20, "24482c", "2e5834", "4a7c40") end; save("village") end

for _, n in ipairs(ONLY or {"gate", "cloister", "crypt", "keep", "hall", "post", "snow", "village"}) do print(n, pcall(P[n])) end
