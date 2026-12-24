-- 첫 저녁 식사: 식당 배경 · 식탁 · 그릇 · 불 · 창밖. 화면 576×324 (2배). 글 상자는 y 249부터라 그 아래는 비움
local DIR = SRC:gsub("src/$", "")
local K = dofile(SRC.."kit.lua")
local W, H, FLOOR, OUT = 576, 324, 200, "120b10"
local floor, abs, max, min, sin, sqrt, hash = math.floor, math.abs, math.max, math.min, math.sin, math.sqrt, K.hash
local PL = {"15101a","221a26","32252f","47333a","5f4442","7b574a","986d53","b58860","cfa472"}   -- 회벽
local WD = {"130c12","20151a","311f20","472c25","5f3c2b","794e34","94643f","af7e4e","ca9c64"}   -- 나무
local ST = {"15111a","231d26","352c34","4a3d43","635153","7e6760","9a8170","b69c83","d0b999"}   -- 화덕 돌
local function pick(r, l) return r[max(1, min(9, floor(l+0.5)))] end
local WX, WY, WW, WH = 136, 60, 70, 80     -- 창 (안쪽 유리 자리)
local HX = 528                              -- 화덕 가운데
-- 빛: 화덕 (오른쪽) + 식탁 촛불 + 창가 노을. 왼쪽 끝 (미라벨 쪽)은 가장 어두움
local function lightat(x, y)
  local a = sqrt(((x-HX)/330)^2+((y-172)/190)^2); local c = sqrt(((x-352)/170)^2+((y-176)/110)^2); local w = sqrt(((x-(WX+35))/70)^2+((y-110)/75)^2)
  local l = 4.6*max(0,1-a)^0.9 + 2.9*max(0,1-c) + 1.5*max(0,1-w); if x < 130 then l = l-0.9*(130-x)/130 end; return l end
local b = K.new(W, H)
local function L(x, y, r, base) b:set(x, y, pick(r, base+lightat(x, y)+(hash(x//3, y//2, 5)-0.5)*0.35)) end
local function fill(x, y, w, h, r, base, f) for j = y, y+h-1 do for i = x, x+w-1 do if i >= 0 and i < W then L(i, j, r, base+(f and f(i-x, j-y) or 0)) end end end end
-- 1. 회벽 + 아래 판자벽
fill(0, 0, W, FLOOR, PL, 2.7, function(x, y) local h = hash(x//13, y//7, 3); return (h > 0.86 and 0.5 or h < 0.1 and -0.5 or 0) - max(0, (60-y)/34) end)
fill(0, 150, W, 50, WD, 2.8, function(x, y) local k = (x+4)%16; local n = (x+4)//16; local v = (hash(n, 0, 9)-0.5)*0.9; if k == 0 then return -1.6 elseif k == 1 then return v+0.6 end; if hash(x//2, (y+n*5)//9, 4) > 0.9 then v = v-0.6 end; return v end)
fill(0, 146, W, 5, WD, 3.4, function(x, y) return y == 0 and 1 or y == 4 and -1.8 or 0 end); fill(0, 194, W, 6, WD, 2.4, function(x, y) return y == 0 and 0.9 or 0 end)
-- 2. 기둥 · 들보 (갓 깎은 새 나무라 벽보다 밝음)
local function postv(x, w) fill(x, 30, w, 170, WD, 3.7, function(k, y) if k == 0 or k == w-1 then return -2.4 elseif k == 1 then return 0.7 elseif k > w-4 then return -0.8 end; return hash(k//2, y//14, x) > 0.82 and -0.6 or 0 end) end
for _, x in ipairs{2, 122, 212, 462} do postv(x, 11) end
fill(0, 0, W, 24, WD, 1.0, function(x, y) return (y%8 == 0) and -1 or 0 end)
fill(0, 24, W, 13, WD, 3.0, function(x, y) return y == 0 and 1 or y > 10 and -1.8 or hash(x//17, y//3, 6) > 0.8 and -0.6 or 0 end)
for _, x in ipairs{64, 167, 270, 337, 404, 520} do fill(x, 6, 12, 26, WD, 2.7, function(k, y) return (k == 0 or k == 11 or y == 25) and -1.6 or k == 1 and 0.8 or 0 end) end
for _, x in ipairs{217, 467} do for i = 0, 15 do local s = 1; fill(x+6+i, 52-i, 5, 6, WD, 3.4, function(k, y) return y == 5 and -1.4 or 0 end) end end   -- 버팀목
-- 3. 바닥: 널빤지. 아래로 갈수록 어두워 글 자리가 됨
for y = FLOOR, H-1 do local t = (y-FLOOR)/(H-FLOOR); for x = 0, W-1 do local u = (x-288)/(0.55+t*1.5); local n = floor(u/17); local e = (u/17-n)*17*(0.55+t*1.5)
  local l = 3.0-4.2*t+lightat(x, min(y, 214))*0.75*(1-t*1.2)+(hash(n, 0, 8)-0.5)*0.8; if e < 1 then l = l-1.3 elseif e < 2 then l = l+0.4 end; if hash(n, y//(6+floor(t*14)), 2) > 0.93 then l = l-0.7 end
  if y > 244 then l = min(l, 2.2) end; if y > 262 then l = min(l, 1.4) end; b:set(x, y, pick(WD, l)) end end
-- 4. 물건
local function thing(f) b:obj(OUT, f) end
-- 선반: 접시 · 항아리 · 양념 / 매달린 양파 · 마늘 · 국자
local function shelf(x, y, w) thing(function(o) o:rect(x, y, w, 4, WD[6]); o:rect(x, y, w, 1, WD[8]); o:rect(x, y+3, w, 1, WD[4]); for _, k in ipairs{5, w-9} do o:poly({{x+k,y+4},{x+k+4,y+4},{x+k+4,y+7},{x+k+2,y+10},{x+k,y+10}}, WD[5]) end end) end
local function pot(x, y, w, h, m) thing(function(o) o:ell(x, y-h*0.45, w, h*0.5, m[2]); o:ell(x+w*0.35, y-h*0.45, w*0.55, h*0.42, m[1]); o:ell(x-w*0.6, y-h*0.4, w*0.35, h*0.4, m[3]); o:rect(floor(x-w*0.6), y-h, floor(w*1.2), 2, m[1]); o:rect(floor(x-w*0.7), y-1, floor(w*1.4), 1, m[3]) end) end
local function dish(x, y, r, m) thing(function(o) o:ell(x, y-r, r, r, m[2]); o:ell(x+0.6, y-r-0.4, r-1.4, r-1.4, m[1]); o:ell(x, y-r, r-3, r-3, m[2]) end) end
local CLAY, BLU, CRM, GRN = {"c07a4c","8e5236","5a3226"}, {"8a92a8","5c647c","3a4056"}, {"d8c4a0","a68e70","6e5a4a"}, {"8a8c58","5e6240","3c402e"}
shelf(236, 100, 96); pot(248, 99, 7, 13, CLAY); pot(264, 99, 6, 10, GRN); dish(283, 99, 8, CRM); dish(297, 99, 8, CRM); pot(317, 99, 8, 15, BLU)
shelf(350, 88, 96); dish(362, 87, 7, CRM); pot(379, 87, 7, 12, BLU); pot(396, 87, 5, 9, CLAY); pot(409, 87, 5, 9, CLAY); thing(function(o) o:rect(422, 78, 16, 9, "8e5236"); o:rect(422, 78, 16, 2, "c07a4c"); o:rect(424, 74, 12, 4, "a68e70"); o:rect(424, 74, 12, 1, "d8c4a0") end)
for _, q in ipairs{{358,3},{372,2},{428,4}} do for k = 0, q[2] do thing(function(o) local y = 104+k*6; o:ell(q[1]+(k%2)*3-1, y, 3.6, 3.4, k%2 == 0 and "b8743c" or "c88a4c"); o:rect(q[1]+(k%2)*3-3, y-2, 2, 2, "e0ac68") end) end end
for i, x in ipairs{388, 398, 408} do thing(function(o) o:rect(x, 98, 1, 14, "7e8490"); if i == 1 then o:ell(x+0.5, 115, 3.5, 3, "7e8490"); o:ell(x+1, 114, 2, 1.4, "3a4056") elseif i == 2 then o:rect(x-2, 111, 5, 7, "7e8490"); o:rect(x-1, 112, 1, 5, "3a4056"); o:rect(x+1, 112, 1, 5, "3a4056") else o:rect(x-1, 111, 3, 9, "a8683f") end end) end
-- 벽 고리에 걸린 토빈의 연장: 갓 지었다는 표시 (망치 · 먹줄)
thing(function(o) o:rect(245, 118, 2, 18, WD[6]); o:rect(240, 117, 12, 5, "7e8490"); o:rect(240, 117, 12, 1, "c2c6ce") end); thing(function(o) for k = 0, 9 do o:rect(262+k, 119+k, 2, 2, WD[7]); o:rect(262-0, 119+k, 2, 1, WD[6]) end; o:rect(262, 128, 12, 2, WD[7]) end)
-- 5. 미라벨의 등 높은 의자: 다른 사람은 긴 걸상, 여기만 의자
thing(function(o) o:rect(87, 126, 48, 62, "2a1a20"); o:rect(87, 126, 4, 62, "4a2f2c"); o:rect(131, 126, 4, 62, "1e1318"); o:poly({{87,127},{94,121},{111,117},{128,121},{135,127}}, "3c2628"); o:poly({{91,125},{96,122},{111,119},{124,121},{111,121}}, "5f3c2b"); o:rect(94, 130, 34, 56, "43131f"); o:rect(94, 130, 34, 2, "6a1e2c"); o:rect(94, 130, 2, 56, "571a27"); for j = 0, 3 do for i = 0, 2 do o:set(102+i*9, 137+j*11, "7a2a36"); o:set(102+i*9, 138+j*11, "2c0c16") end end; for _, x in ipairs{87, 131} do o:rect(x, 120, 4, 6, "4a2f2c"); o:rect(x, 120, 4, 1, "794e34") end end)
-- 6. 화덕: 돌 테두리 · 굴뚝 · 걸린 솥
fill(486, 0, 90, 96, ST, 1.4, function(x, y) local r = y//11; local k = (x+(r%2)*10)%20; return (y%11 == 0 or k == 0) and -1.4 or (y%11 == 1) and 0.5 or (hash((x+(r%2)*10)//20, r, 7)-0.5) end)
fill(474, 92, 102, 9, WD, 3.0, function(x, y) return y == 0 and 1.4 or y == 8 and -2 or 0 end)
fill(480, 101, 96, 99, ST, 1.7, function(x, y) local r = y//10; local k = (x+(r%2)*9)%18; return (y%10 == 0 or k == 0) and -1.5 or (y%10 == 1) and 0.6 or (hash((x+(r%2)*9)//18, r, 11)-0.5)*1.2 end)
for y = 124, 199 do for x = 496, 560 do local dx = abs(x+0.5-HX)/32; local top = 124+dx*dx*15; if y >= top then local e = y-top < 3 or dx > 0.93
  local d = sqrt(((x-HX)/34)^2+((y-192)/44)^2); b:set(x, y, e and "2a1416" or d < 0.45 and "b0482a" or d < 0.7 and "7c2c20" or d < 0.95 and "4e1c1c" or "2a1218") end end end
thing(function(o) o:line(HX, 126, HX, 142, "3a4056"); o:rect(HX-13, 142, 26, 3, "5c5a66"); o:rect(HX-13, 142, 26, 1, "8a7a78"); o:ell(HX, 151, 14, 9, "2c2a34"); o:ell(HX+2, 155, 10, 4, "6a3428"); o:rect(HX-12, 144, 4, 5, "4a4856") end)
for _, q in ipairs{{510,197,"5f3c2b"},{526,198,"472c25"}} do thing(function(o) o:rect(q[1], q[2]-5, 26, 5, q[3]); o:rect(q[1], q[2]-1, 26, 1, "e8702a"); o:rect(q[1]+4, q[2]-3, 5, 1, "c24a22") end) end
thing(function(o) o:rect(486, 198, 90, 6, ST[6]); o:rect(486, 198, 90, 1, ST[8]); o:rect(486, 203, 90, 1, ST[3]) end)
for k = 0, 2 do thing(function(o) o:ell(478+k%2*7, 196-k*6, 4.4, 3.8, WD[6]); o:ell(478+k%2*7, 196-k*6, 2.4, 2, WD[8]) end) end
-- 7. 창: t 0 노을 → 1 밤. 창밖 언덕에 빈 개집 (kennel_empty를 창 크기로 다시 그림)
local function hx(c) return tonumber(c:sub(1,2),16), tonumber(c:sub(3,4),16), tonumber(c:sub(5,6),16) end
local function mix(a, z, t) local r,g,q = hx(a); local r2,g2,q2 = hx(z); return ("%02x%02x%02x"):format(floor(r+(r2-r)*t+0.5), floor(g+(g2-g)*t+0.5), floor(q+(q2-q)*t+0.5)) end
local SKY = {{"6a4a78","10142c"},{"8c4f78","151b38"},{"b85c68","1b2344"},{"dc7450","232c50"},{"f0954c","2b355a"},{"f8bc62","344064"}}
local function window(o, t, ox, oy) local x0, y0 = WX-ox, WY-oy
  local function m(a, z) return mix(a, z, t) end
  for y = 0, WH-1 do for x = 0, WW-1 do local k = (y+sin(x*0.16)*1.2)/50*6; local c = SKY[max(1, min(6, floor(k)+1))]; o:set(x0+x, y0+y, m(c[1], c[2])) end end
  if t < 0.5 then o:rect(x0+4, y0+27, 20, 1, m("f8bc62","344064")); o:rect(x0+38, y0+22, 26, 2, m("f0954c","2b355a")); o:rect(x0+44, y0+21, 14, 1, m("f8bc62","2b355a"))
  else o:ell(x0+54, y0+14, 5, 5, mix("2b355a","dfe6f2",(t-0.5)*2)); o:ell(x0+52.4, y0+13, 4.2, 4.2, m("6a4a78","151b38")); for _, q in ipairs{{8,8},{22,4},{31,16},{12,20},{40,7}} do o:set(x0+q[1], y0+q[2], mix("1b2344","b8c4e0",(t-0.5)*2)) end end
  for i = 0, 12 do local cx, hh = i*6-1, 13+floor(hash(i, 1, 3)*11); for y = 0, hh do local w = floor(1+y*0.30+(y%4)*0.5); o:rect(max(x0, x0+cx-w), y0+51-hh+y, min(w*2+1, x0+WW-(x0+cx-w)), 1, m("5a3048","0c1226")) end end   -- 먼 숲
  for i = 0, 8 do local cx, hh = i*9+2, 12+floor(hash(i, 2, 9)*8); for y = 0, hh do local w = floor(1+y*0.34+(y%4)*0.6); for x = max(0, cx-w), min(WW-1, cx+w) do o:set(x0+x, y0+54-hh+y, m("38203a","080c1c")) end end end
  for y = 50, WH-1 do for x = 0, WW-1 do local g = 54-3*sin(x/WW*3.14); if y >= g then local c = y < g+1.5 and {"c87a48","3a4868"} or hash(x//4, y//2, 4) > 0.8 and {"6e4440","18203a"} or {"583840","121830"}; o:set(x0+x, y0+y, m(c[1], c[2])) end end end
  -- 빈 개집: 지붕 · 캄캄한 문 셋
  o:obj(m("1c1018","05070f"), function(k) local x, y = x0+13, y0+41
    k:poly({{x+3,y+2},{x+41,y+2},{x+45,y+11},{x-1,y+11}}, m("6e4a58","2a3452")); k:rect(x+3, y, 38, 2, m("e09a5c","6a7a9c")); k:rect(x-1, y+11, 46, 2, m("a8683f","46547a")); for i = 0, 5 do k:rect(x+4+i*6+(i%2), y+5, 4, 1, m("8a6068","36426a")) end; for i = 0, 6 do k:rect(x+1+i*6, y+8, 4, 1, m("4e3444","1e2742")) end
    k:rect(x+2, y+13, 40, 12, m("7c4e38","2c3654")); for i = 0, 2 do k:rect(x+5+i*12, y+15, 9, 10, m("1a0e16","04060e")); k:rect(x+6+i*12, y+14, 7, 1, m("1a0e16","04060e")); k:rect(x+4+i*12, y+14, 1, 11, m("b87a4a","4a5880")) end end)
  for i = 0, 2 do local x, y = x0+17+i*12, y0+70; o:rect(x, y, 7, 3, m("241418","070a14")); o:rect(x, y, 7, 1, m("d08a58","5a6a90")) end   -- 빈 그릇 셋
  -- 창틀
  local f = function(l) return pick(WD, l) end
  o:rect(x0-6, y0-6, WW+12, 6, f(6)); o:rect(x0-6, y0-6, WW+12, 1, f(7)); o:rect(x0-6, y0-1, WW+12, 1, f(2)); for _, x in ipairs{x0-6, x0+WW} do o:rect(x, y0, 6, WH, f(5)); o:rect(x, y0, 1, WH, f(7)); o:rect(x+5, y0, 1, WH, f(2)) end
  o:rect(x0, y0, 1, WH, OUT); o:rect(x0+WW-1, y0, 1, WH, m("a8563c","1c2440"))
  o:rect(x0, y0+26, WW, 2, f(4)); o:rect(x0, y0+26, WW, 1, f(6)); o:rect(x0+34, y0, 2, 26, f(4)); o:rect(x0+34, y0, 1, 26, f(6))
  o:rect(x0-9, y0+WH, WW+18, 6, f(6)); o:rect(x0-9, y0+WH, WW+18, 1, m(WD[9], WD[6])); o:rect(x0-9, y0+WH+5, WW+18, 1, OUT)
  o:rect(x0+4, y0+WH, WW-12, 2, m("f8bc62","5a6a90"))   -- 창턱에 걸린 빛
end
window(b, 0, 0, 0)
local function save(name, frames, w, h, tags, layer) local s = Sprite(w, h, ColorMode.RGB); s.layers[1].name = layer or name; local strip = Image(w*#frames, h, ColorMode.RGB)
  for i, q in ipairs(frames) do if i > 1 then s:newEmptyFrame() end; s.frames[i].duration = q[2]/1000; local im = q[1]:image(); s:newCel(s.layers[1], i, im, Point(0,0)); strip:drawImage(im, Point((i-1)*w, 0)) end
  for _, t in ipairs(tags or {}) do local g = s:newTag(t[2], t[3]); g.name = t[1] end
  s:saveAs(DIR.."dinner_"..name..".aseprite"); s:close(); strip:saveAs(DIR.."dinner_"..name..(#frames > 1 and "_sheet" or "")..".png"); print(name, #frames) end
save("room", {{b, 100}}, W, H)
do local fr = {}; for i = 0, 5 do local o = K.new(94, 98); window(o, i/5, WX-12, WY-8); fr[i+1] = {o, i == 0 and 400 or i == 5 and 800 or 220} end; save("dusk", fr, 94, 98, {{"sunset",1,1},{"darken",2,5},{"night",6,6}}) end
-- 8. 식탁: 윗면 (y 186~205) · 앞판 · 다리 · 앞쪽 긴 걸상
local t = K.new(W, H); local TX0, TX1 = 70, 468
local function TL(x, y, base) t:set(x, y, pick(WD, base+lightat(x, y)*0.72+(hash(x//5, y, 6) > 0.9 and -0.5 or 0))) end
t:obj(OUT, function() end)
for y = 186, 205 do local k = (y-186)/19; for x = floor(TX0+6-6*k), floor(TX1-6+6*k) do local n = (y-186)//5; local j = (y-186)%5; TL(x, y, 4.2+(hash(n, (x+n*61)//150, 3)-0.5)*0.8+(j == 0 and -1.1 or j == 1 and 0.35 or 0)+(((x+n*61)%150 == 0) and -1.2 or 0)) end end
for x = TX0, TX1 do TL(x, 205, 5.4); for y = 206, 212 do TL(x, y, 3.0-(y == 212 and 1.4 or 0)) end end
for x = TX0+4, TX1-4 do for y = 213, 217 do TL(x, y, 1.2) end end
for _, x in ipairs{TX0+8, 264, TX1-18} do for y = 213, 245 do for k = 0, 9 do TL(x+k, y, 2.8+(k == 0 and 0.8 or k > 7 and -1.4 or 0)) end end end
-- 식탁 밑 그늘: 뒤쪽 바닥과 다리들
for y = 218, 238 do for x = TX0+18, TX1-20 do if not t:get(x, y) then t:set(x, y, y < 230 and "150d12" or "1b1116") end end end
for _, q in ipairs{{104, 190}, {200, 330}, {340, 446}} do local a, z = q[1], q[2]; for x = a, z do TL(x, 226, 4.6); for y = 227, 230 do TL(x, y, 3.0-(y == 230 and 1.4 or 0)) end end; for _, x in ipairs{a+8, z-14} do for y = 231, 245 do for k = 0, 5 do TL(x+k, y, 2.4+(k == 0 and 0.6 or k == 5 and -1 or 0)) end end end end
for x = TX0, TX1 do if not t:get(x, 246) and hash(x//3, 1, 1) < 0.9 then t:set(x, 246, "100a0e") end end
t:outline(OUT); save("table", {{t, 100}}, W, H)
-- 9. 그릇: 사람 앞에 놓임 (사람보다 앞). 미라벨 접시만 희고 가득하고 가지런함
local d = K.new(W, H)
local function wooden(x, y, food) d:obj(OUT, function(o) o:ell(x, y+1, 8, 3.6, "5f3c2b"); o:ell(x, y-1, 8, 2.8, "af7e4e"); o:ell(x, y-1, 6.4, 1.9, food and "8a4a28" or "472c25"); if food then o:rect(x-3, y-2, 2, 1, "d88a3c"); o:rect(x+1, y-1, 2, 1, "c8b070"); o:set(x+3, y-2, "7a8a48") end end) end
wooden(233, 199, true); wooden(287, 200, true); wooden(330, 199, true); wooden(382, 199, true); wooden(440, 199, false)
d:obj(OUT, function(o) o:ell(309, 196, 11, 4, "794e34"); o:ell(309, 195, 11, 3.4, "94643f"); o:ell(302, 193, 6.5, 3.6, "b8743c"); o:ell(301, 192, 4.6, 2.2, "dca055"); o:rect(299, 191, 1, 3, "8e5236"); o:rect(303, 191, 1, 3, "8e5236"); o:rect(310, 192, 4, 4, "e8cc92"); o:rect(310, 192, 1, 4, "b8743c") end)
d:obj(OUT, function(o) o:rect(406, 188, 11, 12, "7e6760"); o:rect(406, 188, 3, 12, "9a8170"); o:rect(414, 188, 3, 12, "4a3d43"); o:rect(407, 186, 9, 2, "b69c83"); o:rect(417, 190, 3, 1, "7e6760"); o:rect(419, 191, 1, 5, "7e6760"); o:rect(417, 196, 3, 1, "7e6760") end)
-- 미라벨: 흰 접시 · 고기와 채소 그대로 · 나란한 은식기 · 가득 찬 잔
d:obj(OUT, function(o) o:ell(111, 200, 17, 5.2, "9a93a4"); o:ell(111, 199, 17, 5, "f4eee6"); o:ell(111, 199, 12.6, 3.4, "d4ccd0"); o:ell(107, 196, 7, 4, "8a4428"); o:ell(106, 195, 5.4, 2.8, "b8643a"); o:rect(102, 193, 4, 1, "e8a868"); o:ell(118, 197, 3, 2.4, "e08a3a"); o:ell(121, 199, 2.6, 2, "d8c070"); o:rect(114, 200, 4, 1, "7a8a48"); o:rect(115, 199, 2, 1, "9aaa58") end)
d:obj(OUT, function(o) o:rect(89, 194, 1, 9, "d8dce4"); o:rect(88, 194, 3, 3, "d8dce4"); o:set(89, 194, "7e8490") end); d:obj(OUT, function(o) o:rect(132, 194, 1, 9, "d8dce4"); o:rect(133, 194, 1, 5, "9aa0ac") end)
d:obj(OUT, function(o) o:rect(80, 188, 8, 4, "b8bec8"); o:rect(80, 187, 8, 1, "7c1e2a"); o:rect(81, 192, 6, 1, "7e8490"); o:rect(83, 193, 2, 4, "9aa0ac"); o:rect(81, 197, 6, 1, "b8bec8"); o:rect(80, 188, 2, 3, "e8ecf2") end)
for _, q in ipairs{{160, 200}, {267, 204}, {358, 198}} do d:obj(OUT, function(o) o:ell(q[1], q[2], 6, 2.2, "7a5a34"); o:ell(q[1], q[2]-1, 6, 1.8, "b98e40"); o:rect(q[1]-2, q[2]-13, 4, 12, "e8d8b8"); o:rect(q[1]-2, q[2]-13, 1, 12, "b8a488"); o:rect(q[1]+1, q[2]-10, 1, 4, "fff2d4") end) end
save("dishes", {{d, 100}}, W, H)
-- 접시 하나만 크게 보일 때 · 다른 자리에 놓을 때 쓰는 낱개: 개 밥그릇 셋
do local fr = {}; for i = 1, 3 do local o = K.new(24, 14); local m = i == 2 and {"c2c6ce","7e8490","4e5460"} or i == 1 and {"e0a070","a8683f","6c422e"} or {"b0a088","7c6a58","4e4038"}
  o:obj(OUT, function(p) p:poly({{5,4},{19,4},{22,12},{2,12}}, m[2]); p:poly({{16,4},{19,4},{22,12},{17,12}}, m[3]); p:ell(12, 4, 8, 2.4, m[1]); p:ell(12, 4.4, 6.4, 1.5, "2a1a1a"); p:rect(9, 8, 6, 1, "eee4ce"); p:rect(8, 7, 2, 3, "eee4ce"); p:rect(14, 7, 2, 3, "eee4ce"); p:rect(3, 11, 8, 1, m[1]); if i == 3 then p:rect(17, 3, 2, 3, "2a1a1a") end end); fr[i] = {o, 300} end; save("dogbowl", fr, 24, 14) end
-- 10. 불: 화덕 64×56 (놓는 자리 496,142) · 촛불 40×40 (심지 (20, 30))
local FL = {"c23c1e","ec6a24","fca63a","ffe28a","fff8dc"}
local function tongue(o, x, y, w, h, lean, c) o:poly({{x-w,y},{x-w*0.9,y-h*0.35},{x-w*0.35+lean*0.4,y-h*0.7},{x+lean,y-h},{x+w*0.45+lean*0.5,y-h*0.62},{x+w,y-h*0.3},{x+w,y}}, c) end
do local fr = {}; for f = 0, 7 do local a = f*0.785; local o = K.new(64, 56)
  for i, q in ipairs{{20,9,26},{33,11,34},{45,8,24}} do local s = sin(a*(i == 2 and 1 or 2)+i*2); tongue(o, q[1], 53, q[2], q[3]+s*4, sin(a+i)*4, FL[1]) end
  for i, q in ipairs{{21,7,18},{33,8.5,26},{44,6,17}} do local s = sin(a*2+i*2+0.5); tongue(o, q[1], 53, q[2], q[3]+s*3, sin(a+i)*3, FL[2]) end
  for i, q in ipairs{{22,4.6,11},{33,6,18},{43,4,11}} do local s = sin(a*2+i*2+1); tongue(o, q[1], 53, q[2], q[3]+s*2.4, sin(a+i)*2, FL[3]) end
  tongue(o, 33, 53, 3.8, 11+sin(a*2)*1.6, sin(a), FL[4]); tongue(o, 23, 53, 2.6, 6, 0, FL[4])
  for i = 0, 2 do local k = (f+i*3)%8; if k < 6 then o:rect(22+i*10+floor(sin(k+i)*3), 24-k*4+i*2, 1, 1, FL[k < 3 and 4 or 3]) end end; fr[f+1] = {o, 110} end; save("fire", fr, 64, 56, {{"burn",1,8}}) end
do local fr = {}; for f = 0, 7 do local a = f*0.785; local o = K.new(40, 40); for _, q in ipairs{{17+sin(a*2)*0.8,"ffb45a16"},{11,"ffc46a22"},{6.4,"ffd88a30"}} do o:ell(20, 25, q[1], q[1], q[2]) end
  tongue(o, 20, 30, 2.4, 9+sin(a*2)*1.2, sin(a)*1.4, FL[3]); tongue(o, 20, 30, 1.4, 5.4, sin(a)*0.6, FL[5]); fr[f+1] = {o, 120} end; save("candle", fr, 40, 40, {{"burn",1,8}}) end
-- 11. 노을 한 줄기 (창에서 식탁까지. 미라벨 접시에는 닿지 않음) · 어두워지는 그늘. 투명도로 켜고 끔
do local o = K.new(W, H); for y = 146, 205 do local k = (y-146)/60; if y >= 187 or y < 150 then for x = floor(146-14*k), floor(198-12*k) do local e = min(x-(146-14*k), 198-12*k-x); o:set(x, y, e < 3 and "ff9a5a18" or e < 7 and "ff9a5a30" or "ff9a5a46") end end end; save("sunbeam", {{o, 100}}, W, H) end
do local o = K.new(W, H); for y = 0, H-1 do for x = 0, W-1 do local j = (hash(x//4, y//4, 2)-0.5)*0.05; local h1 = sqrt(((x-HX)/250)^2+((y-176)/150)^2)+j; local c = 9; for _, q in ipairs{160, 267, 358} do c = min(c, sqrt(((x-q)/64)^2+((y-184)/46)^2)+j) end
  local win = x >= WX and x < WX+WW and y >= WY and y < WY+WH; local v = min(h1, c+0.25); if not win then local a = v > 1.15 and 126 or v > 0.9 and 100 or v > 0.68 and 72 or v > 0.48 and 42 or v > 0.3 and 20 or 0; if a > 0 then o:set(x, y, ("0a0c22%02x"):format(a)) end end end end; save("shade", {{o, 100}}, W, H) end
