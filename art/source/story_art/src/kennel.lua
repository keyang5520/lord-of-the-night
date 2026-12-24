-- 빈 개집 (C-261): 개 셋이 살던 긴 개집, 풀린 목줄, 빈 밥그릇. 오른쪽 22px은 브람이 앉을 자리
local K = dofile(SRC.."kit.lua")
local OUT = "1b1020"
local WALL, ROOF = {"a88462", "84614c", "5e4038", "3f2830"}, {"94808c", "716070", "4f4056", "382c40"}
local b = K.new(80, 48)
b:ell(31, 41, 31, 4, "1b102050"); b:ell(66, 41, 11, 4, "a08a5470")
b:obj(OUT, function(o) -- 벽: 세로 널빤지
  for x = 6, 55 do local n = (x-6)//5; local e = (x-6) % 5; local base = K.hash(n, 3) > 0.55 and 1 or 2
    for y = 21, 40 do local k = base; if e == 4 then k = 4 elseif e == 0 and base == 2 then k = 1 end
      if y < 25 then k = math.min(4, k+1) end; if K.hash(x, y//3, 9) > 0.93 then k = math.min(4, k+1) end
      if x > 50 then k = math.min(4, k+1) end; o:set(x, y, WALL[k]) end end
  o:rect(5, 39, 52, 2, WALL[3]); o:rect(5, 39, 52, 1, WALL[2]) end)
for i = 0, 2 do local cx = 15 + i*16 -- 빈 문 셋
  b:obj(WALL[1], function(o) o:rect(cx-5, 30, 10, 9, "2a1626"); o:ell(cx, 30, 5, 5, "2a1626") end)
  b:rect(cx-5, 37, 10, 2, "4a3038"); b:rect(cx-4, 37, 3, 1, "8a6a4a"); b:rect(cx+1, 38, 3, 1, "8a6a4a")
  b:rect(cx-5, 27, 1, 10, "160a18"); b:rect(cx-1, 26, 1, 1, "2a1626")
  b:rect(cx-7, 39, 14, 1, WALL[1]) end
b:obj(OUT, function(o) -- 지붕: 바랜 널
  for y = 5, 22 do local f = (y-5)/17; local x0, x1 = math.floor(9-7*f+0.5), math.floor(52+7*f+0.5); local row = (y-5)//4
    for x = x0, x1 do local e = (x + (row % 2)*4) % 8; local n = (x + (row % 2)*4)//8
      local k = K.hash(n, row, 2) > 0.7 and 1 or 2; if K.hash(n, row, 6) > 0.8 then k = 3 end
      if (y-5) % 4 == 3 then k = 4 elseif (y-5) % 4 == 0 then k = math.max(1, k-1) end; if e == 0 then k = 4 end
      if x > x1-4 then k = math.min(4, k+1) end; o:set(x, y, ROOF[k]) end end end)
b:obj(OUT, function(o) o:rect(7, 3, 48, 3, WALL[2]); o:rect(7, 3, 48, 1, WALL[1]) end)
b:obj(OUT, function(o) o:rect(1, 21, 60, 2, WALL[2]); o:rect(1, 21, 50, 1, WALL[1]) end)
b:rect(37, 13, 7, 3, "2a1626"); b:rect(37, 13, 7, 1, OUT)                    -- 빠진 널 하나
b:obj(OUT, function(o) o:poly({{15,10},{26,8},{26,12},{15,14}}, "b98d62"); o:rect(16, 11, 9, 1, "cfa678"); o:set(16,12,"3a3850"); o:set(24,10,"3a3850") end) -- 덧댄 널
for _, q in ipairs{{3,20,4},{8,20,2},{4,19,2},{50,4,3},{12,16,2}} do b:rect(q[1], q[2], q[3], 1, "3f7a4c") end
for _, q in ipairs{{4,40},{7,41},{55,40},{57,41},{22,41},{40,41}} do b:rect(q[1], q[2]-2, 1, 3, "2f8a4c"); b:set(q[1]+1, q[2]-1, "5fbe56") end
-- 풀린 목줄: 말뚝못 → 땅 → 열린 목걸이
b:rect(38, 27, 2, 2, "ccd0de"); b:set(39, 28, "5d5670")
local rope = {{38,29},{38,33},{39,37},{38,41},{36,43},{39,45},{44,45},{47,44}}
for i = 1, #rope-1 do b:line(rope[i][1], rope[i][2]+1, rope[i+1][1], rope[i+1][2]+1, OUT) end
for i = 1, #rope-1 do b:line(rope[i][1], rope[i][2], rope[i+1][1], rope[i+1][2], "d9b07c") end
b:obj(OUT, function(o) for a = 40, 330, 6 do local r = math.rad(a); o:rect(math.floor(52+math.cos(r)*4.6), math.floor(43+math.sin(r)*2.4), 2, 2, math.sin(r) < 0 and "a2583c" or "c97a4a") end; o:rect(56, 44, 2, 2, "ffd75e") end)
-- 빈 밥그릇
b:obj(OUT, function(o) o:poly({{17,42},{29,42},{27,47},{19,47}}, "8d86a0"); o:rect(19, 43, 3, 3, "b9b2c8"); o:ell(23, 42, 6, 2, "b9b2c8"); o:ell(23, 42.4, 4.6, 1.3, "3a3148") end)
local s = Sprite(80, 48, ColorMode.RGB); s.layers[1].name = "kennel"; s:newCel(s.layers[1], 1, b:image(), Point(0,0))
s:saveAs(SRC.."../kennel_empty.aseprite"); s:saveCopyAs(SRC.."../kennel_empty.png"); s:close(); print("kennel")
