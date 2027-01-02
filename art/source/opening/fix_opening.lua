-- 시작 컷씬 그림 고치기: 미라벨 (창백한 귀족 집 아이 · 머리에 거의 가려진 귀)과 어머니 (성의 안주인).
-- Aseprite에서 돌림. NN.aseprite의 original 레이어를 읽어 fix 레이어에 바뀐 점만 쓰고, 게임 그림과 전후 비교를 내보냄.
-- ROOT = 프로젝트 폴더 (끝에 /), ONLY = 고칠 장 목록 (없으면 모두)
local pc = app.pixelColor
local SRC, OUT = ROOT .. "art/source/opening/", ROOT .. "assets/cutscene/opening/"
local W, H, A, O

-- ── 도구 ─────────────────────────────────────────────
local function hex(s) return {tonumber(s:sub(1, 2), 16), tonumber(s:sub(3, 4), 16), tonumber(s:sub(5, 6), 16)} end
local function inside(x, y) return x >= 0 and y >= 0 and x < W and y < H end
local function get(x, y, from)
  x = math.max(0, math.min(W - 1, x)); y = math.max(0, math.min(H - 1, y))
  return (from or A)[y * W + x + 1]
end
local function put(x, y, c, k)
  if not inside(x, y) then return end
  local o = A[y * W + x + 1]
  k = k or 1
  A[y * W + x + 1] = {o[1] + (c[1] - o[1]) * k, o[2] + (c[2] - o[2]) * k, o[3] + (c[3] - o[3]) * k}
end
local function keep() local t = {}; for i = 1, #A do t[i] = A[i] end; return t end
local function lum(c) return c[1] * 0.3 + c[2] * 0.59 + c[3] * 0.11 end
local function in_poly(p, x, y)
  local hit, j = false, #p
  for i = 1, #p do
    local a, b = p[i], p[j]
    if (a[2] > y) ~= (b[2] > y) and x < (b[1] - a[1]) * (y - a[2]) / (b[2] - a[2]) + a[1] then hit = not hit end
    j = i
  end
  return hit
end
local function each(p, fn)
  local x0, y0, x1, y1 = 999, 999, -1, -1
  for _, q in ipairs(p) do x0 = math.min(x0, q[1]); x1 = math.max(x1, q[1]); y0 = math.min(y0, q[2]); y1 = math.max(y1, q[2]) end
  for y = math.floor(y0), math.ceil(y1) do for x = math.floor(x0), math.ceil(x1) do
    if inside(x, y) and in_poly(p, x + 0.01, y + 0.01) then fn(x, y) end
  end end
end
local function fill(p, col) col = hex(col); each(p, function(x, y) put(x, y, col) end) end
local function clone(p, dx, dy) local s = keep(); each(p, function(x, y) put(x, y, get(x + dx, y + dy, s)) end) end
-- 그림 속 머릿결을 옮겨 붙임: 가장자리 soft 점은 섞임
local function graft(p, dx, dy, soft)
  local s = keep()
  each(p, function(x, y)
    local near = 99
    local j = #p
    for i = 1, #p do
      local a, b = p[j], p[i]
      local vx, vy = b[1] - a[1], b[2] - a[2]
      local t = math.max(0, math.min(1, ((x - a[1]) * vx + (y - a[2]) * vy) / (vx * vx + vy * vy + 1e-6)))
      near = math.min(near, math.sqrt((x - a[1] - vx * t) ^ 2 + (y - a[2] - vy * t) ^ 2)); j = i
    end
    put(x, y, get(x + dx, y + dy, s), math.min(1, (near + 0.5) / (soft or 2.5)))
  end)
end
-- 부드럽게 이은 점들
local function curve(p)
  local out = {}
  for i = 1, #p - 1 do
    local a, b, c, d = p[math.max(i - 1, 1)], p[i], p[i + 1], p[math.min(i + 2, #p)]
    for s = 0, 7 do
      local t = s / 8
      local function f(k) return 0.5 * (2 * b[k] + (c[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * c[k] - d[k]) * t * t + (3 * b[k] - a[k] - 3 * c[k] + d[k]) * t ^ 3) end
      out[#out + 1] = {f(1), f(2)}
    end
  end
  out[#out + 1] = p[#p]
  return out
end
-- 굵기가 변하는 띠: paint(x, y, 가운데에서 거리 / 굵기, 왼쪽(-) 오른쪽(+), 길이 비율)
local function band(p, w0, w1, paint)
  p = curve(p)
  local x0, y0, x1, y1 = 999, 999, -1, -1
  for _, q in ipairs(p) do x0 = math.min(x0, q[1]); x1 = math.max(x1, q[1]); y0 = math.min(y0, q[2]); y1 = math.max(y1, q[2]) end
  local m = math.max(w0, w1) + 1
  for y = math.floor(y0 - m), math.ceil(y1 + m) do for x = math.floor(x0 - m), math.ceil(x1 + m) do
    local best, side, at = 999, 0, 0
    for i = 1, #p - 1 do
      local a, b = p[i], p[i + 1]
      local vx, vy = b[1] - a[1], b[2] - a[2]
      local t = math.max(0, math.min(1, ((x - a[1]) * vx + (y - a[2]) * vy) / (vx * vx + vy * vy + 1e-6)))
      local dx, dy = x - a[1] - vx * t, y - a[2] - vy * t
      local d = math.sqrt(dx * dx + dy * dy)
      if d < best then best = d; side = (vx * dy - vy * dx) > 0 and -1 or 1; at = (i - 1 + t) / (#p - 1) end
    end
    local r = w0 + (w1 - w0) * at
    if best <= r then paint(x, y, best / r, side, at, best, r) end
  end end
end
local function line(p, w, col, k) col = hex(col); band(p, w, w, function(x, y) put(x, y, col, k) end) end
-- 계단이 안 지는 선: 가장자리는 옆 색과 섞임. 둘레 외곽선에 맞출 때
local function rim(p, w, col, k)
  col = hex(col)
  band(p, w + 1, w + 1, function(x, y, _, side, at, far) put(x, y, col, math.max(0, math.min(1, w + 0.5 - far)) * (k or 1)) end)
end
-- 금실 테두리: 어두운 금이 바탕, 빛 받는 데만 밝고, 굵기가 흔들리며 군데군데 그늘에 묻힘. shine(at) = 0 ~ 1
local function gold(p, w, shine)
  local base, mid, hi, under = hex("4e3426"), hex("7c5a34"), hex("b48a4c"), hex("24101c")
  band(p, w + 2, w + 2, function(x, y, _, side, at, far)
    if side == -1 then put(x, y, under, math.max(0, math.min(1, w + 1.3 - far)) * 0.6) end
  end)
  band(p, w + 1, w + 1, function(x, y, _, side, at, far)
    local wob = 0.5 + 0.5 * math.sin(at * 23 + 1.3)
    local v = shine(at) * (0.45 + 0.55 * wob)
    put(x, y, v > 0.62 and hi or (v > 0.3 and mid or base), math.max(0, math.min(1, w * (0.7 + 0.5 * wob) + 0.5 - far)) * (0.55 + 0.45 * shine(at)))
  end)
end
-- 눈두덩의 보라 그늘을 살색으로 걷음
local function clear_lid(p, col, k)
  col = hex(col)
  each(p, function(x, y) local c = get(x, y); if lum(c) > 68 and c[1] > c[3] + 10 then put(x, y, col, k) end end)
end
-- 밀고 당기기: {cx, cy, rx, ry, dx, dy} 또는 {cx, cy, rx, ry, zoom = 배}
local function warp(list)
  local s = keep()
  local function at(x, y)
    local x0, y0 = math.floor(x), math.floor(y)
    local fx, fy = x - x0, y - y0
    local a, b, c, d = get(x0, y0, s), get(x0 + 1, y0, s), get(x0, y0 + 1, s), get(x0 + 1, y0 + 1, s)
    local out = {}
    for i = 1, 3 do out[i] = (a[i] * (1 - fx) + b[i] * fx) * (1 - fy) + (c[i] * (1 - fx) + d[i] * fx) * fy end
    return out
  end
  for y = 0, H - 1 do for x = 0, W - 1 do
    local sx, sy = x, y
    for _, w in ipairs(list) do
      local r = ((x - w[1]) / w[3]) ^ 2 + ((y - w[2]) / w[4]) ^ 2
      if r < 1 then
        local f = (1 - r) ^ 2
        if w.zoom then sx = sx - (x - w[1]) * (1 - 1 / w.zoom) * f; sy = sy - (y - w[2]) * (1 - 1 / w.zoom) * f
        else sx = sx + w[5] * f; sy = sy + w[6] * f end
      end
    end
    if sx ~= x or sy ~= y then A[y * W + x + 1] = at(sx, sy) end
  end end
end
-- 살갗만 조금 창백하게
local function pale(p, k)
  each(p, function(x, y)
    local c = get(x, y)
    if c[1] > 95 and c[1] > c[2] + 18 and c[2] >= c[3] - 6 and c[2] > 60 then
      local l = lum(c)
      put(x, y, {math.min(255, l * 1.13 + 6), l * 0.97 + 2, l * 0.95 + 2}, k or 0.4)
    end
  end)
end
-- 푸른 눈동자를 옅은 붉은 기로 (흰자 · 속눈썹은 그대로)
local function iris(p, k)
  each(p, function(x, y)
    local c = get(x, y); local l = lum(c)
    if l > 28 and l < 175 and c[3] >= c[1] - 8 then put(x, y, {l * 1.2 + 8, l * 0.76, l * 0.8}, k or 0.6) end
  end)
end
-- 옷감 물들이기: 밝기는 그대로, 불빛 테두리는 남김
local function dye(p, r, g, b, k, skip)
  each(p, function(x, y)
    local c = get(x, y)
    if c[1] - c[3] > 52 and c[1] > 118 and not skip then return end
    local l = lum(c)
    put(x, y, {l * r + 4, l * g, l * b + 2}, k or 1)
  end)
end
local function dots(x, y, rows, legend)
  for j, row in ipairs(rows) do for i = 1, #row do
    local c = legend[row:sub(i, i)]
    if c then put(x + i - 1, y + j - 1, hex(c)) end
  end end
end
local INK = "120c14"
local GEM = {K = INK, G = "a67c42", g = "6e4a2a", R = "a02a36", r = "661426", W = "d89a90"}
local EYE = {K = "20141a", P = "2c1a22", i = "523840", I = "7c5456", G = "cdbab6", W = "ddd2cc", w = "b09c9a", L = "b98672"}

-- ── 한 장씩 ──────────────────────────────────────────
local DO = {}
local function bow(x, y) dots(x, y, {"KRRRRRK", "KRWRRrK", "KrRRrrK", ".KrKrK.", ".KK.KK."}, {K = "3a1a28", R = "9a3038", W = "b8505a", r = "6a1e2e"}) end
-- 목의 흰 깃
local function frill(p, w)
  local dark, mid, lit = hex("5c4448"), hex("927c74"), hex("b8a490")
  band(p, w + 1, w + 1, function(x, y, k, side, at, far)
    local fold = math.sin(at * 19)
    local c = (side == -1 or fold < -0.55) and dark or ((fold > 0.25 and at > 0.15 and at < 0.75) and lit or mid)
    put(x, y, c, math.max(0, math.min(1, w + 0.5 - far)))
  end)
end

-- 01 평온한 독서
DO["01"] = function()
  clone({{328, 44}, {333, 44}, {333, 54}, {330, 54}}, 5, -6)
  graft({{316, 50}, {320, 44}, {325, 45}, {328, 52}, {330, 62}, {322, 66}, {317, 62}}, 7, 11, 2)
  fill({{326, 44}, {327, 44}, {331, 55}, {328, 55}}, "5f6272")
  line({{326, 42}, {328, 47}, {332, 56}}, 0.7, INK)
  warp({{303, 47, 12, 9, 0, -2.2}, {305, 74, 13, 9, 0, 1.6}, {309, 59, 7, 5, zoom = 1.2}, {300, 60, 6, 5, zoom = 1.15}})
  pale({{293, 44}, {318, 44}, {320, 84}, {300, 84}}, 0.3)
  put(308, 59, hex("7e3a3a"), 0.6); put(300, 60, hex("7e3a3a"), 0.5)
end

-- 02 카시안을 떠올리며 읽는 얼굴
DO["02"] = function()
  clone({{292, 27}, {303, 27}, {303, 58}, {299, 57}, {297, 46}, {294, 36}}, 10, -2)
  graft({{281, 36}, {286, 31}, {293, 31}, {297, 45}, {301, 59}, {292, 64}, {283, 70}}, 6, 28, 2)
  graft({{268, 44}, {276, 40}, {284, 34}, {289, 44}, {289, 62}, {281, 74}, {271, 74}, {268, 60}}, 14, 19, 3)
  rim({{291, 27}, {295, 39}, {298, 49}, {302, 59}}, 0.8, "14181d")
  warp({{222, 29, 28, 20, 0, -7}, {248, 40, 18, 14, 0, -3}, {237, 103, 30, 22, 0, 5}, {214, 88, 14, 17, 1.4, 0}, {258, 92, 12, 14, -1.5, 0}, {243, 61, 19, 13, zoom = 1.25}, {215, 64, 15, 12, zoom = 1.22}, {229, 80, 11, 8, zoom = 0.87}, {236, 91, 14, 8, zoom = 0.9}})
  pale({{200, 24}, {262, 24}, {270, 120}, {236, 128}, {205, 100}}, 0.28)
  clear_lid({{228, 53}, {236, 51}, {256, 51}, {257, 62}, {251, 64}, {230, 66}}, "dba98c", 0.6)
  clear_lid({{204, 56}, {218, 55}, {224, 64}, {222, 68}, {206, 64}}, "e0b092", 0.6)
  dots(236, 61, {".KKKKKKKKKKK.", ".wiPGPPiWWWw.", "..wIPPIIWWw..", "..LwIIIIwL...", "....LLLLL...."}, EYE)
  rim({{233.5, 63}, {238, 61}, {245, 60.5}, {250, 59.5}, {252.5, 58.5}}, 0.7, "20141a")
  rim({{236, 57.5}, {243, 56}, {250, 54.5}}, 0.2, "9a6658", 0.7)
  dots(209, 65, {"KKKKKKKKKKK.", ".wiPGPiWWw..", "..wIPPIWw...", "...LIIIL....", "....LLL....."}, EYE)
  rim({{206, 63.5}, {212, 64.5}, {218, 64.5}, {222, 63}}, 0.7, "20141a")
  frill({{235, 120}, {243, 126}, {254, 124.5}, {264, 117}}, 1.4)
  bow(262, 143)
end

-- 03 순진한 손 인사 (뒷모습)
DO["03"] = function()
  graft({{110, 40}, {116, 38}, {127, 47}, {126, 62}, {122, 70}, {116, 68}, {110, 54}}, -15, 4, 2.5)
  warp({{130, 72, 9, 9, 0, 1.6}, {132, 62, 6, 9, -0.8, 0}})
  pale({{126, 50}, {137, 50}, {137, 76}, {126, 76}}, 0.3)
  pale({{176, 55}, {212, 55}, {212, 102}, {176, 102}}, 0.25)
end

-- 04 불안: 숲길의 횃불을 봄
DO["04"] = function()
  graft({{104, 44}, {110, 41}, {124, 52}, {123, 66}, {121, 75}, {114, 72}, {107, 58}}, -16, 3, 2.5)
  warp({{131, 88, 11, 12, 0, 3}, {136, 76, 8, 10, -1.2, 0}})
  pale({{124, 50}, {142, 50}, {142, 92}, {124, 92}}, 0.3)
  pale({{164, 106}, {196, 106}, {196, 150}, {164, 150}}, 0.25)
end

-- 05 작별: 걱정을 감추는 어머니, 올려다보는 아이
DO["05"] = function()
  clone({{308, 48}, {317, 48}, {317, 67}, {312, 68}, {308, 57}}, 11, 4)
  graft({{289, 58}, {296, 54}, {307, 52}, {310, 62}, {312, 69}, {302, 78}, {291, 81}, {289, 70}}, 0, 18, 2.5)
  graft({{286, 54}, {304, 47}, {307, 57}, {292, 64}, {287, 62}}, -2, -12, 2.5)
  rim({{307, 48}, {309, 57}, {312, 67}, {314, 72}}, 0.7, "15151a")
  warp({{261, 39, 19, 15, 0, -5}, {278, 48, 12, 10, 0, -2}, {262, 95, 24, 17, 0, 4}, {247, 84, 11, 13, 1, 0}, {280, 82, 9, 12, -1, 0}, {271, 63, 14, 11, zoom = 1.22}, {251, 64, 12, 10, zoom = 1.22}, {257, 76, 8, 6, zoom = 0.87}})
  pale({{243, 36}, {286, 36}, {292, 120}, {262, 122}, {246, 90}}, 0.28)
  clear_lid({{264, 57}, {282, 57}, {283, 67}, {278, 66}, {264, 62}}, "dca98a", 0.6)
  clear_lid({{246, 57}, {257, 57}, {259, 68}, {255, 67}, {246, 61}}, "e2b292", 0.6)
  dots(266, 62, {"KIPPPIWWWWwK", "wIPGPIWWWWw.", "wIIPIIWWWww.", ".wIIIwWWww..", "..LIILwwL...", "...LLLLL...."}, EYE)
  rim({{265, 62.5}, {269, 60.5}, {274, 60.5}, {278.5, 63}}, 0.7, "20141a")
  dots(247, 62, {"KIPPIWWK", "wIPGPWWw", "wIPPIWWw", ".wIIIWw.", "..LLLL.."}, EYE)
  rim({{246, 62}, {250, 60.5}, {253, 60.5}, {256, 62.5}}, 0.65, "20141a")
  frill({{260, 107}, {268, 113}, {278, 117}, {289, 112}}, 1.3)
  bow(297, 132)
  -- 어머니: 포도주색 드레스
  dye({{104, 97}, {112, 91}, {124, 85}, {133, 77}, {141, 80}, {160, 101}, {172, 107}, {181, 100}, {190, 88}, {204, 90}, {212, 101}, {205, 110}, {200, 124}, {190, 131}, {190, 148}, {200, 157}, {102, 157}}, 1.25, 0.6, 0.78)
  dye({{165, 115}, {184, 115}, {186, 136}, {166, 143}}, 0.85, 0.48, 0.58, 1, true)
  dye({{148, 146}, {188, 130}, {194, 152}, {190, 157}, {148, 157}}, 0.95, 0.47, 0.58, 1, true)
  -- 높은 깃: 목을 감싸고 앞에서 브로치로 여밈
  local collar = {{145, 75}, {149, 69}, {157, 78}, {166, 87}, {174, 91}, {180, 88}, {183, 92}, {181, 102}, {173, 108}, {160, 102}, {142, 81}}
  local tone = {hex("260d1e"), hex("3c162b"), hex("55223a"), hex("70334a")}
  each(collar, function(x, y)
    local u = (x - 142) / 41
    local v = 3.4 - u * 2.1 + 0.8 * math.sin((x - y * 0.5) * 0.75) - (y < 78 + (x - 150) * 0.6 and 0 or 0.25)
    put(x, y, tone[math.max(1, math.min(4, math.floor(v + 0.5)))])
  end)
  rim({{142, 82}, {160, 103}, {173, 109}, {183, 102}}, 0.6, "1c0a16", 0.85)
  rim({{149, 69}, {157, 78}, {166, 87}, {174, 91}, {182, 88}}, 0.9, "1c0a14")
  gold({{147, 72}, {156, 81}, {165, 90}, {174, 94}, {182, 91}}, 0.6, function(at) return 1 - at * 0.9 end)
  -- 금 테두리
  gold({{113, 91}, {128, 92}, {146, 102}, {163, 113}, {174, 116}, {188, 109}, {192, 97}}, 0.45, function(at) return at < 0.72 and 0.85 - at * 0.5 or 0.1 end)
  rim({{190, 131}, {191, 140}, {194, 149}}, 0.8, "1c0a14")
  gold({{187.5, 132}, {188.5, 141}, {191.5, 150}}, 0.7, function(at) return 0.95 - at * 0.8 end)
  dots(170, 106, {"..KKKK..", ".KGGgGK.", "KGrRRrgK", "KGRWRrgK", "KgRRrrgK", "KgrrrrgK", ".KgGggK.", "..KKKK.."}, GEM)
  -- 은 머리핀: 머리를 꿰고 지나가 머리와 끝만 보임 · 귀걸이
  rim({{131, 41}, {139, 47}}, 0.9, "14101a"); rim({{131, 40}, {138, 45.5}}, 0.5, "8a8792"); rim({{131, 39.6}, {135, 42.5}}, 0.1, "c2bfc4")
  dots(127, 36, {".KKK.", "KsSsK", "KSRrK", "KsrsK", ".KKK."}, {K = "1a121c", S = "b4b0b6", s = "76727e", R = "a02a36", r = "661426"})
  rim({{147, 52}, {151, 55}}, 0.8, "14101a"); rim({{147, 51.5}, {150.5, 54}}, 0.35, "8a8792")
  dots(155, 58, {".Gg.", ".KK.", "KRrK", "KrrK", ".KK."}, GEM)
  -- 여윈 뺨의 그늘을 걷음
  each({{165, 55}, {171, 55}, {172, 74}, {167, 72}}, function(x, y) local c = get(x, y); if lum(c) > 90 then put(x, y, get(174, y), 0.75) end end)
  pale({{160, 24}, {206, 24}, {204, 84}, {180, 84}, {162, 66}}, 0.25)
  pale({{188, 100}, {250, 100}, {250, 124}, {215, 142}, {194, 150}}, 0.2)
end

-- 07 어머니가 막아서고 아이가 봄
DO["07"] = function()
  graft({{52, 68}, {57, 64}, {66, 67}, {75, 73}, {75, 84}, {71, 89}, {62, 82}, {54, 75}}, 2, -15, 2.5)
  each({{51, 63}, {69, 63}, {71, 74}, {52, 74}}, function(x, y)  -- 옮겨 온 불빛 결을 둘레 머릿결에 섞음
    local wave = math.sin((x + y * 0.3) * 1.15)
    put(x, y, hex(wave > 0.35 and "8d999e" or (wave < -0.5 and "5f6c79" or "76838d")), math.min(1, math.min(x - 50, 72 - x, y - 61, 75 - y) / 4) * 0.85)
  end)
  warp({{86, 94, 12, 12, 0, 3}, {90, 84, 7, 8, -0.8, 0}, {86, 73, 9, 7, zoom = 1.2}})
  pale({{77, 58}, {94, 58}, {94, 96}, {77, 96}}, 0.3)
  iris({{82, 68}, {89, 68}, {89, 79}, {82, 79}}, 0.5)
  -- 어머니: 05와 같은 포도주색 드레스
  local dress = {{94, 104}, {104, 98}, {120, 92}, {140, 77}, {157, 77}, {158, 90}, {166, 97}, {172, 106}, {179, 95}, {181, 88}, {192, 82}, {206, 86}, {226, 85}, {230, 98}, {222, 116}, {216, 105}, {190, 105}, {187, 118}, {176, 132}, {174, 142}, {182, 157}, {104, 157}, {122, 138}, {132, 132}, {126, 124}, {112, 120}, {100, 116}}
  local s = keep()
  each(dress, function(x, y)
    local c = get(x, y, s); local l = lum(c)
    local red, skin = c[1] > c[2] * 1.75 and c[1] > 95, c[1] > 128 and c[2] > 85
    if not red and not skin and l < 120 and not (x > 99 and x < 154 and y > 105 and y < 136 and c[1] > c[3] + 22 and c[1] > 90) then put(x, y, {l * 1.25 + 5, l * 0.6, l * 0.78 + 2}) end
  end)
  -- 풀어진 높은 깃
  for _, one in ipairs{{{{154, 80}, {157, 70}, {161, 76}, {164, 90}, {172, 106}, {164, 100}}, {{157, 70}, {161, 78}, {164, 90}, {172, 106}}}, {{{190, 84}, {186, 86}, {181, 92}, {173, 106}, {180, 101}, {188, 92}}, {{188, 83}, {181, 92}, {173, 106}}}} do
    each(one[1], function(x, y) put(x, y, hex(math.sin((x * 0.9 + y * 0.35) * 1.1) > 0.1 and "5e2a42" or "421a30")) end)
    rim(one[2], 1.1, "1c0a14"); gold(one[2], 0.5, function(at) return 0.9 - at * 0.45 end)
  end
  fill({{158, 91}, {162, 91}, {162, 95}, {158, 95}}, "4a2036")
  gold({{97, 103}, {100, 110}, {103, 117}}, 0.5, function(at) return 0.8 - at * 0.5 end); gold({{226, 87}, {229, 92}, {230, 98}}, 0.5, function(at) return 0.8 - at * 0.5 end)
  gold({{134, 139}, {150, 145}, {164, 145}, {175, 141}}, 0.4, function(at) return 0.3 + at * 0.45 end)
  dots(169, 103, {".KKKK.", "KGGGGK", "KRWRrK", "KRRrrK", "KGrrGK", ".KGGK.", "..KK.."}, GEM)
  dots(163, 65, {"Gg.", "KK.", "RrK", "rrK", ".K."}, GEM)
end

-- 08 안 떠나려는 아이
DO["08"] = function()
  graft({{162, 36}, {166, 32}, {172, 34}, {180, 42}, {179, 49}, {175, 53}, {169, 52}, {164, 44}}, 8, -10, 2.5)
  warp({{187, 65, 12, 11, 0, 2.4}, {190, 47, 9, 6, zoom = 1.2}})
  pale({{180, 38}, {199, 38}, {198, 68}, {180, 68}}, 0.3)
  put(190, 48, hex("6e2c30"), 0.5)
end

-- 09 슬픔: 관 속에서 눈을 감음
DO["09"] = function()
  clone({{278, 84}, {287, 84}, {287, 89}, {282, 93}, {278, 93}}, -8, 0)
  graft({{279, 95}, {283, 91}, {288, 87}, {293, 90}, {292, 99}, {286, 107}, {279, 108}}, 13, -3, 2)
  rim({{290, 86}, {285, 90}, {281.5, 94}}, 0.5, "14181d"); rim({{281.5, 94}, {280, 99}, {279, 105}}, 0.5, "2c323b", 0.9)
end

-- ── 읽고 쓰기 ────────────────────────────────────────
local function rgba(c) local function f(v) return math.max(0, math.min(255, math.floor(v + 0.5))) end return pc.rgba(f(c[1]), f(c[2]), f(c[3]), 255) end
for _, n in ipairs(ONLY or {"01", "02", "03", "04", "05", "07", "08", "09"}) do
  local spr = app.open(SRC .. n .. ".aseprite")
  local im = spr.layers[1]:cel(1).image
  W, H = spr.width, spr.height
  A = {}
  for y = 0, H - 1 do for x = 0, W - 1 do local v = im:getPixel(x, y); A[#A + 1] = {pc.rgbaR(v), pc.rgbaG(v), pc.rgbaB(v)} end end
  O = keep()
  DO[n]()
  local fix, all = Image(W, H, ColorMode.RGB), Image(W, H, ColorMode.RGB)
  local changed = 0
  for y = 0, H - 1 do for x = 0, W - 1 do
    local v = rgba(A[y * W + x + 1])
    all:putPixel(x, y, v)
    if v ~= rgba(O[y * W + x + 1]) then fix:putPixel(x, y, v); changed = changed + 1 end
  end end
  if spr.layers[2]:cel(1) then spr:deleteCel(spr.layers[2]:cel(1)) end
  spr:newCel(spr.layers[2], 1, fix, Point(0, 0))
  spr:saveAs(SRC .. n .. ".aseprite")
  all:saveAs(OUT .. n .. ".png")
  local two = Image(W, H * 2 + 4, ColorMode.RGB)  -- 위 = 전, 아래 = 후
  two:drawImage(im, Point(0, 0)); two:drawImage(all, Point(0, H + 4))
  two:resize(W * 3, (H * 2 + 4) * 3)
  app.fs.makeDirectory(SRC .. "compare")
  two:saveAs(SRC .. "compare/" .. n .. ".png")
  print(n, W, H, changed)
  spr:close()
end
