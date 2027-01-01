-- 2막 전투 장치의 소품: 종틀 · 종 · 백야등 (다섯 칸) · 냄새 (여섯 컷) · 기둥 · 거울 (온전 · 금 1 · 금 2)
-- Aseprite로 돌림 (run_lua_script). ROOT만 이 컴퓨터의 저장소 경로로. 원본 art/source/battle_fx/a2_*.aseprite → 게임 assets/pixel/battle/props/a2_*.png
local ROOT = ROOT or "G:/LordOfTheNight/lord-of-the-night/"

local function hex(h, a)
  return app.pixelColor.rgba(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16), a or 255)
end
local K = "0e0a14"

local function canvas(w, h)
  local s = Sprite(w, h, ColorMode.RGB)
  s.layers[1].name = "prop"
  local p = { s = s, img = Image(w, h, ColorMode.RGB), w = w, h = h }
  function p.dot(x, y, c, a) if x >= 0 and y >= 0 and x < w and y < h then p.img:drawPixel(x, y, hex(c, a)) end end
  function p.box(x0, y0, x1, y1, c, a) for y = y0, y1 do for x = x0, x1 do p.dot(x, y, c, a) end end end
  -- 좌우 대칭 덩어리: rows[i] = 가운데에서의 반폭. 왼쪽은 밝게 · 오른쪽은 어둡게 · 둘레는 검은 줄
  function p.turned(cx, y0, rows, lit, mid, dim)
    for i, half in ipairs(rows) do p.box(cx - half - 1, y0 + i - 1, cx + half + 1, y0 + i - 1, K) end
    p.box(cx - rows[1], y0 - 1, cx + rows[1], y0 - 1, K)
    p.box(cx - rows[#rows], y0 + #rows, cx + rows[#rows], y0 + #rows, K)
    for i, half in ipairs(rows) do
      local y = y0 + i - 1
      p.box(cx - half, y, cx + half, y, mid)
      p.box(cx - half, y, cx - half + math.max(0, math.floor(half * 0.45)), y, lit)
      p.box(cx + math.ceil(half * 0.45), y, cx + half, y, dim)
    end
  end
  function p.save(name)
    s:newCel(s.layers[1], 1, p.img, Point(0, 0))
    s:saveAs(ROOT .. "art/source/battle_fx/a2_" .. name .. ".aseprite")
    s:saveCopyAs(ROOT .. "assets/pixel/battle/props/a2_" .. name .. ".png")
    s:close()
  end
  return p
end

-- 종틀 48×46: 돌 받침 둘 · 기둥 둘 · 지붕 얹은 들보. 종이 걸리는 자리 (24, 9)
local p = canvas(48, 46)
for _, x in ipairs({ 5, 38 }) do
  p.box(x - 1, 8, x + 5, 41, K)
  p.box(x, 8, x + 4, 41, "6b4a36")
  p.box(x, 8, x + 1, 41, "916a4c")
  p.box(x + 4, 8, x + 4, 41, "46302a")
  for y = 14, 38, 7 do p.box(x + 2, y, x + 2, y + 3, "523a2e") end
  p.box(x - 3, 39, x + 7, 45, K)
  p.box(x - 2, 40, x + 6, 44, "7a7690")
  p.box(x - 2, 40, x + 6, 40, "b4b0c4")
  p.box(x + 4, 41, x + 6, 44, "545068")
end
for i = 0, 5 do -- 버팀목
  p.box(11 + i, 15 - i, 13 + i, 15 - i, K); p.box(34 - i, 15 - i, 36 - i, 15 - i, K)
  p.dot(12 + i, 15 - i, "916a4c"); p.dot(35 - i, 15 - i, "6b4a36")
end
p.box(2, 4, 45, 9, K); p.box(3, 5, 44, 8, "6b4a36"); p.box(3, 5, 44, 5, "a8805e"); p.box(3, 8, 44, 8, "46302a")
for i = 0, 3 do p.box(1 + i * 2, 3 - i, 46 - i * 2, 3 - i, i == 3 and "8c7aa8" or "4a3f64") end
p.box(0, 4, 47, 4, K)
p.box(22, 9, 26, 11, K); p.box(23, 9, 25, 10, "a3adc4")
p.save("bell_frame")

-- 종 28×30: 위 (14, 1)에 매달림
p = canvas(28, 30)
p.turned(13, 2, { 1, 2, 2, 4, 5, 6, 6, 7, 7, 7, 8, 8, 8, 8, 9, 9, 10, 11, 12 }, "ffe89a", "d9a23c", "96642a")
p.box(4, 15, 22, 15, "96642a"); p.box(6, 16, 20, 16, "ffe89a")
p.box(1, 20, 25, 20, "ffd76b"); p.box(1, 21, 25, 21, K)
p.box(8, 7, 9, 13, "fff6cc")
p.turned(13, 22, { 1, 2, 2, 1 }, "8a84a0", "5a546e", "3a3448")
p.save("bell")

-- 백야등 30×40 × 5칸: 은빛 등틀 · 뾰족지붕 · 고리. 칸이 늘수록 안의 불이 커지고 희어짐
p = canvas(150, 40)
for n = 0, 4 do
  local o = n * 30
  local glass = ({ "241f38", "3e3a5c", "8c86a0", "e8dcae", "fffbe6" })[n + 1]
  p.box(o + 13, 0, o + 17, 4, K); p.box(o + 14, 1, o + 16, 1, "e6ecf6"); p.box(o + 14, 1, o + 14, 3, "e6ecf6"); p.box(o + 16, 1, o + 16, 3, "a3adc4")
  p.turned(o + 15, 5, { 1, 2, 4, 5, 7, 9, 10 }, "ffffff", "b4bccc", "6e7690")
  p.box(o + 4, 13, o + 26, 33, K)
  p.box(o + 5, 14, o + 25, 32, glass)
  if n >= 1 then -- 불꽃
    local r = n + 1
    for y = -r * 2, r do
      local half = math.floor((y < 0) and (r * (1 + y / (r * 2 + 1))) or (r - y * 0.6))
      if half >= 0 then
        p.box(o + 15 - half, 26 + y, o + 15 + half, 26 + y, n >= 3 and "ffffff" or "ffd76b")
        if half >= 2 and n < 4 then p.box(o + 15 - half + 1, 26 + y, o + 15 + half - 1, 26 + y, "fff6cc") end
      end
    end
  else
    p.box(o + 14, 25, o + 16, 29, "4a4460")
  end
  for _, x in ipairs({ 5, 11, 19, 25 }) do -- 창살
    p.box(o + x, 14, o + x, 32, (x < 15) and "dfe6f2" or "8a94aa")
  end
  p.box(o + 4, 19, o + 26, 19, "b4bccc"); p.box(o + 4, 20, o + 26, 20, "5a6078")
  p.box(o + 15, 14, o + 15, 17, "ffd76b"); p.box(o + 13, 15, o + 17, 15, "ffd76b")
  p.turned(o + 15, 34, { 11, 12, 12, 9 }, "ffffff", "b4bccc", "6e7690")
end
p.save("white_lamp")

-- 냄새 40×40 × 6컷: 발자국 위로 말려 오르는 보랏빛 김 (안은 옅고 둘레는 짙음)
p = canvas(240, 40)
for f = 0, 5 do
  local o = f * 40
  for y = 32, 39 do -- 바닥에 고인 얼룩
    for x = o, o + 39 do
      local d = ((x - o - 20) / 17) ^ 2 + ((y - 35.5) / 3.6) ^ 2
      if d < 1 then p.dot(x, y, d < 0.45 and "b47cff" or "6a34a8", d < 0.45 and 190 or 200) end
    end
  end
  for k = -1, 1 do -- 말려 오르는 김 세 줄: 가운데가 통통하고 위로 가늘어짐
    local tall = (k == 0) and 33 or 25
    for i = 0, tall do
      local u = i / tall
      local mid = o + 20 + k * 11 + math.sin(u * 6.5 - f * math.pi / 3 + k * 1.3) * (1.5 + 3.0 * u)
      local half = 0.6 + 2.6 * math.sin(math.min(u + 0.12, 1.0) * math.pi)
      local a = math.floor(245 * (1.0 - u * 0.55))
      for x = math.floor(mid - half - 1), math.ceil(mid + half + 1) do
        local d = math.abs(x - mid)
        if d <= half then p.dot(x, 35 - i, (x - mid < -half * 0.2) and "f0d8ff" or "c48cf4", a)
        elseif d <= half + 1.2 then p.dot(x, 35 - i, "5c2a94", a) end
      end
    end
  end
end
p.save("scent")

-- 기둥 30×64: 수도원 무대의 기둥과 같은 돌. 발 (15, 60)
p = canvas(30, 64)
p.box(1, 0, 28, 7, K); p.box(2, 1, 27, 6, "9894ac"); p.box(2, 1, 27, 1, "d6d4e4"); p.box(2, 5, 27, 6, "6c687e")
p.box(6, 7, 23, 56, K)
p.box(7, 8, 22, 55, "8884a0"); p.box(7, 8, 9, 55, "c4c0d4"); p.box(10, 8, 11, 55, "a5a1b8"); p.box(18, 8, 22, 55, "625e78"); p.box(21, 8, 22, 55, "4c4860")
for _, y in ipairs({ 20, 34, 47 }) do p.box(7, y, 22, y, "5a566e"); p.box(7, y + 1, 12, y + 1, "d6d4e4") end
p.box(14, 24, 14, 27, "5a566e"); p.box(15, 27, 15, 30, "5a566e"); p.box(12, 50, 12, 53, "625e78")
p.box(2, 54, 27, 62, K); p.box(3, 55, 26, 61, "9894ac"); p.box(3, 55, 26, 55, "d6d4e4"); p.box(19, 56, 26, 61, "625e78")
p.save("pillar")

-- 거울 × 3 (온전 · 금 하나 · 금 둘): 금테를 두른 큰 거울 · 해 장식 · 발 둘. mirror 28×48 발 (14, 45) · mirror_big 36×66 발 (18, 63)
local function mirror(name, w, h)
  local p = canvas(w * 3, h)
  local mid = math.floor(w / 2)
  for n = 0, 2 do
    local o = n * w
    p.box(o + 4, h - 8, o + 11, h - 2, K); p.box(o + w - 12, h - 8, o + w - 5, h - 2, K)
    p.box(o + 5, h - 7, o + 10, h - 3, "a8863a"); p.box(o + w - 11, h - 7, o + w - 6, h - 3, "7a5a28"); p.box(o + 5, h - 6, o + 10, h - 6, "ffe89a")
    for y = 6, h - 7 do -- 위가 둥근 테
      local cut = (y < 13) and math.floor((13 - y) ^ 2 / 7) or 0
      p.box(o + 2 + cut, y, o + w - 3 - cut, y, K)
      if y > 6 and y < h - 7 then
        p.box(o + 3 + cut, y, o + w - 4 - cut, y, "c79a3e")
        p.box(o + 3 + cut, y, o + 3 + cut, y, "ffe89a"); p.box(o + w - 5 - cut, y, o + w - 4 - cut, y, "7a5a28")
      end
      if y > 8 and y < h - 10 then
        p.box(o + 5 + cut, y, o + w - 6 - cut, y, K)
        if y > 9 and y < h - 11 then
          for x = o + 6 + cut, o + w - 7 - cut do
            local t = (x - o) + y
            p.dot(x, y, (t % 46 < 9 or (t % 46 > 12 and t % 46 < 15)) and "f4faff" or ((y > h * 0.62) and "6f88ac" or "93aecb"))
          end
        end
      end
    end
    p.box(o + mid - 5, 1, o + mid + 4, 8, K); p.box(o + mid - 4, 2, o + mid + 3, 7, "ffd76b"); p.box(o + mid - 2, 3, o + mid + 1, 6, "fff6cc") -- 해 장식
    local function crack(pts)
      for i = 1, #pts - 1 do
        local a, b = pts[i], pts[i + 1]
        for t = 0, 20 do
          local x = math.floor((a[1] + (b[1] - a[1]) * t / 20) * (w - 14) + 7.5)
          local y = math.floor((a[2] + (b[2] - a[2]) * t / 20) * (h - 24) + 11.5)
          p.dot(o + x, y, "1b1020"); p.dot(o + x + 1, y, "ffffff")
        end
      end
    end
    if n >= 1 then crack({ { 0, 0.2 }, { 0.4, 0.38 }, { 0.3, 0.6 }, { 0.85, 0.8 } }); crack({ { 0.4, 0.38 }, { 0.95, 0.2 } }) end
    if n >= 2 then crack({ { 0.85, 0 }, { 0.55, 0.3 }, { 0.9, 0.52 } }); crack({ { 0.3, 0.6 }, { 0.02, 0.85 } }); crack({ { 0.6, 0.7 }, { 0.42, 1 } }) end
  end
  p.save(name)
end
mirror("mirror", 28, 48)
mirror("mirror_big", 36, 66)
print("ok")

-- 이웃의 등 셋 28×34 × 6컷 (땅 카드 · 지도): 켜짐 · 천으로 쌈 (훔쳐 둠) · 붉은 갓 (점령) · 금빛 매듭 (동맹) · 은빛 구름과 빈 고리 (빼앗김) · 꺼짐 (접음)
-- kind: moon = 초승달 모양 은등 · candle = 세 갈래 성촛대 · brazier = 드워프의 첫 화로
local function land_lamp(name, kind)
  local w, h = 28, 34
  local p = canvas(w * 6, h)
  for n = 0, 5 do
    local o = n * w
    local lit = (n == 0 or n == 2 or n == 3)
    local function flame(x, y, r, hot, mid, out)
      for dy = -r * 2, r do
        local half = (dy < 0) and r * (1 + dy / (r * 2 + 1)) or r - dy * 0.7
        half = math.floor(half)
        if half >= 0 then
          p.box(o + x - half, y + dy, o + x + half, y + dy, out)
          if half >= 1 then p.box(o + x - half + 1, y + dy, o + x + half - 1, y + dy, mid) end
          if half >= 2 and dy > -r then p.box(o + x - half + 2, y + dy, o + x + half - 2, y + dy, hot) end
        end
      end
    end
    if n == 4 then -- 빼앗김: 빈 걸이 + 은빛 구름
      p.box(o + 6, 3, o + 8, 30, K); p.box(o + 7, 4, o + 7, 30, "6b4a36"); p.box(o + 6, 3, o + 19, 5, K); p.box(o + 7, 4, o + 18, 4, "916a4c")
      p.box(o + 17, 5, o + 19, 9, K); p.box(o + 18, 5, o + 18, 9, "a3adc4"); p.box(o + 17, 9, o + 18, 10, "a3adc4")
      for _, c in ipairs({ { 7, 26, 6 }, { 14, 23, 7 }, { 21, 26, 6 }, { 14, 29, 7 } }) do
        for y = -c[3] - 1, c[3] + 1 do for x = -c[3] - 1, c[3] + 1 do local q = x * x + y * y
          if q <= (c[3] + 0.8) ^ 2 and c[2] + y < 33 then local old = p.img:getPixel(math.max(0, math.min(w * 6 - 1, o + c[1] + x)), c[2] + y); if old == 0 or q > c[3] ^ 2 then if old == 0 then p.dot(o + c[1] + x, c[2] + y, "4a5478") end end end end end
      end
      for _, c in ipairs({ { 7, 26, 5 }, { 14, 23, 6 }, { 21, 26, 5 }, { 14, 29, 6 } }) do
        for y = -c[3], c[3] do for x = -c[3], c[3] do local q = x * x + y * y
          if q <= c[3] ^ 2 and c[2] + y < 32 then p.dot(o + c[1] + x, c[2] + y, (x + y < -c[3] * 0.5) and "ffffff" or (x + y > c[3] * 0.7) and "9aa8c8" or "d4def0") end end end
      end
    else
      if kind == "moon" then
        p.box(o + 12, 1, o + 15, 4, K); p.box(o + 13, 2, o + 14, 3, "e6ecf6")
        for y = -11, 11 do for x = -11, 11 do
          local q = x * x + y * y; local r = (x - 4) ^ 2 + (y + 1) ^ 2
          local cx, cy = o + 13 + x, 16 + y
          if q <= 121 and r > 49 then p.dot(cx, cy, K) end
          if q <= 92 and r > 68 then p.dot(cx, cy, (x + y < -6) and "ffffff" or (y > 5) and "8494b8" or "c4d0e8") end
        end end
        p.box(o + 8, 27, o + 19, 31, K); p.box(o + 9, 28, o + 18, 30, "a3adc4"); p.box(o + 9, 28, o + 18, 28, "ffffff")
        if lit then
          for y = -5, 5 do for x = -5, 5 do local q = x * x + y * y; if q <= 26 then p.dot(o + 17 + x, 15 + y, q <= 8 and "ffffff" or q <= 17 and "d0f0ff" or "7cc8f0") end end end
        elseif n == 5 then p.box(o + 15, 13, o + 19, 18, "3a4460") end
      elseif kind == "candle" then
        p.box(o + 12, 14, o + 16, 29, K); p.box(o + 13, 14, o + 15, 29, "d9a23c"); p.box(o + 13, 14, o + 13, 29, "ffe89a")
        p.box(o + 3, 17, o + 25, 21, K); p.box(o + 4, 18, o + 24, 20, "d9a23c"); p.box(o + 4, 18, o + 24, 18, "ffe89a"); p.box(o + 17, 20, o + 24, 20, "96642a")
        p.box(o + 7, 28, o + 21, 32, K); p.box(o + 8, 29, o + 20, 31, "d9a23c"); p.box(o + 8, 29, o + 20, 29, "ffe89a")
        for _, q in ipairs({ { 5, 11 }, { 14, 8 }, { 23, 11 } }) do
          p.box(o + q[1] - 2, q[2], o + q[1] + 2, 17, K); p.box(o + q[1] - 1, q[2] + 1, o + q[1] + 1, 17, "fff4dc"); p.box(o + q[1] + 1, q[2] + 1, o + q[1] + 1, 17, "c8b0ae")
          if lit then flame(q[1], q[2] - 2, 2, "fffbe0", "ffd76b", "ff9a3c") end
        end
      else
        p.box(o + 3, 17, o + 25, 20, K); p.box(o + 4, 18, o + 24, 19, "8a94aa"); p.box(o + 4, 18, o + 14, 18, "dfe6f2")
        for i = 0, 6 do p.box(o + 4 + i, 20 + i, o + 24 - i, 20 + i, K); p.box(o + 5 + i, 20 + i, o + 23 - i, 20 + i, i < 5 and "5a6078" or "3e4458"); p.box(o + 5 + i, 20 + i, o + 8 + i, 20 + i, "a3adc4") end
        p.box(o + 9, 21, o + 19, 23, "b8683e"); p.box(o + 9, 21, o + 19, 21, "f0a070")
        p.box(o + 12, 26, o + 16, 29, K); p.box(o + 13, 26, o + 15, 29, "5a6078"); p.box(o + 7, 29, o + 21, 32, K); p.box(o + 8, 30, o + 20, 31, "8a94aa")
        if lit then flame(9, 13, 3, "fff0b0", "ffb347", "e8542a"); flame(19, 13, 3, "fff0b0", "ffb347", "e8542a"); flame(14, 12, 5, "fffbe0", "ffc24a", "f0662a")
        else for _, x in ipairs({ 8, 12, 17, 21 }) do p.box(o + x - 1, 15, o + x + 1, 16, "2c2832"); p.dot(o + x, 15, "4a4650") end end
      end
      if n == 1 then -- 훔쳐 둠: 천으로 쌈
        for y = 5, 31 do local half = math.floor((y < 9) and 3 + (y - 5) or math.min(12, 6 + (y - 9) * 0.45))
          p.box(o + 14 - half - 1, y, o + 14 + half, y, K); p.box(o + 14 - half, y, o + 13 + half, y, "6a5a80"); p.box(o + 14 - half, y, o + 14 - half + 3, y, "9a86b4"); p.box(o + 9 + half, y, o + 13 + half, y, "453a5c") end
        p.box(o + 9, 8, o + 18, 10, K); p.box(o + 10, 9, o + 17, 9, "d8b060"); p.box(o + 10, 2, o + 12, 6, "9a86b4"); p.box(o + 16, 2, o + 18, 6, "6a5a80")
        p.box(o + 8, 32, o + 19, 32, K)
      elseif n == 2 then -- 점령: 붉은 깃발 (초승달)
        p.box(o + 20, 12, o + 21, 33, K); p.box(o + 20, 13, o + 20, 33, "916a4c")
        p.box(o + 8, 20, o + 20, 31, K); p.box(o + 9, 21, o + 19, 30, "c42c42"); p.box(o + 9, 21, o + 19, 21, "ff7085"); p.box(o + 9, 29, o + 19, 30, "7e1a34")
        p.box(o + 13, 23, o + 16, 24, "fff0d0"); p.box(o + 12, 24, o + 13, 27, "fff0d0"); p.box(o + 13, 27, o + 16, 28, "fff0d0")
      elseif n == 3 then -- 동맹: 금빛 매듭 리본
        p.box(o + 6, 21, o + 22, 25, K); p.box(o + 7, 22, o + 21, 24, "5fb59a"); p.box(o + 7, 22, o + 21, 22, "b4f0d8")
        for _, s in ipairs({ -1, 1 }) do for i = 0, 4 do local x = o + 14 + s * (2 + i); p.box(x, 22 - i, x, 24 + i, (i == 4) and K or (s < 0) and "ffe89a" or "d9a23c"); if i < 4 then p.dot(x, 21 - i, K); p.dot(x, 25 + i, K) end end end
        p.box(o + 12, 21, o + 16, 25, K); p.box(o + 13, 22, o + 15, 24, "fff6cc")
        p.box(o + 10, 26, o + 12, 31, "d9a23c"); p.box(o + 16, 26, o + 18, 31, "96642a")
      end
    end
  end
  p.save(name)
end
land_lamp("lamp_west", "moon")
land_lamp("lamp_south", "candle")
land_lamp("lamp_north", "brazier")
print("lamps")

-- 땅 카드의 재료 그림 16×16 (아직 아이콘이 없는 것만): 강철 · 짐승 힘줄 · 빛바랜 경전 · 광물 껍질 · 영혼 재 · 곡식
local function good(name, rows, pal)
  local p = canvas(16, 16)
  for y, r in ipairs(rows) do for x = 1, #r do local ch = r:sub(x, x); if ch ~= "." then p.dot(x - 1, y - 1, ch == "K" and K or pal[ch]) end end end
  p.save("good_" .. name)
end
good("steel", { "................", "................", "................", ".....KKKKKKKKK..", "....KaaaaaabbK..", "...KaaaaaabbcK..", "..KbbbbbbbbccK..", "..KbbbbbbbccKKK.", ".KKKKKKKKKKKabK.", ".KaaaaaaabKabbK.", "KaaaaaaabbKbbcK.", "KbbbbbbbbccbccK.", "KbbbbbbbbcccKK..", "KKKKKKKKKKKK....", "................", "................" }, { a = "eef3fb", b = "a3adc4", c = "626b88" })
good("beast_sinew", { "................", "..KK........KK..", ".KaaK......KaaK.", ".KabaK....KabcK.", "..KabaK..KabcK..", "...KabaKKabcK...", "....KabaabcK....", ".....KabbcK.....", ".....KabbcK.....", "....KabccbcK....", "...KabcKKabcK...", "..KabcK..KabcK..", ".KabcK....KabcK.", ".KbcK......KbcK.", "..KK........KK..", "................" }, { a = "ffd8c8", b = "d88a7a", c = "96503e" })
good("faded_scripture", { "................", "................", "..KKKKK..KKKKK..", ".KaaaaaKKaaaaaK.", ".KaddaaaaaddabK.", ".KaaaaabbaaaabK.", ".KadddabbadddbK.", ".KaaaaabbaaaabK.", ".KaddaabbaddabK.", ".KaaaaabbaaaabK.", ".KadddabbadddbK.", ".KaaaaabbaaaabK.", ".KcccccKKcccccK.", "..KKKKK..KKKKK..", "................", "................" }, { a = "f2e4c4", b = "c8b088", c = "8a5838", d = "a08a6c" })
good("ore_husk", { "................", "................", "......KKKK......", "....KKaaabKK....", "...KaaaKKabbK...", "..KaaKKddKabbK..", "..KabKdeedKbcK..", ".KaabKdeeedKbcK.", ".KabbKddeddKbcK.", ".KabbbKddddKccK.", ".KbbbbbKKKKbccK.", "..KbbbbbbbbccK..", "..KKbbbbbcccKK..", "....KKKKKKKK....", "................", "................" }, { a = "b0a090", b = "7a6c64", c = "4c4248", d = "3f9cb8", e = "a8f0ff" })
good("soul_ash", { "................", ".......KK.......", "......KeeK......", ".....KeddK......", ".....KeddeK.....", "......KeddK.....", ".....KKKKKKK....", "....KaaaaaabK...", "...KKKKKKKKKKK..", "...KabbbbbbbcK..", "...KabbbbbbbcK..", "...KabbbbbbbcK..", "....KabbbbbcK...", "....KKbbbbcKK...", "......KKKKK.....", "................" }, { a = "c8c2d8", b = "8a84a0", c = "565070", d = "8fe8dc", e = "dffff8" })
good("grain", { "................", "......KK..KK....", ".....KaaKKaaK...", ".....KabaabcK...", "...KKKabbabcKKK.", "..KaaKKabbcKaaK.", "..KabaKabbKabcK.", "...KabcKabKabcK.", "...KKabcKbKbcK..", ".....KbcKbKcK...", "......KKddKK....", ".......KddK.....", ".......KddK.....", "......KddK......", "......KKK.......", "................" }, { a = "ffe89a", b = "e8b040", c = "a8702c", d = "8a8a3c" })
print("goods")

-- 막는 힘의 방패 16×16 · 영주를 쫓는 큰 거울 (붉은 테): mirror_big의 금테를 핏빛으로
good("shield", { "................", ".KKKKKKKKKKKKK..", ".KaaaaabbbbbcK..", ".KaddddbddddcK..", ".KaddddbddddcK..", ".KaddddbddddcK..", ".KaaaaabbbbbcK..", ".KaddddbddddcK..", ".KaddddbddddcK..", "..KadddbdddcK...", "..KaaddbddccK...", "...KaadbdccK....", "....KaabbcK.....", ".....KabcK......", "......KKK.......", "................" }, { a = "eef3fb", b = "a3adc4", c = "626b88", d = "3e5f9c" })
do
  local src = Image { fromFile = ROOT .. "assets/pixel/battle/props/a2_mirror_big.png" }
  local p = canvas(src.width, src.height)
  local swap = { ["ffe89a"] = "ff9aa0", ["c79a3e"] = "c8283c", ["7a5a28"] = "6a1426", ["ffd76b"] = "ff3b52", ["fff6cc"] = "ffe0e0", ["a8863a"] = "8a1c30" }
  for y = 0, src.height - 1 do for x = 0, src.width - 1 do
    local c = src:getPixel(x, y)
    if app.pixelColor.rgbaA(c) > 0 then
      local h = string.format("%02x%02x%02x", app.pixelColor.rgbaR(c), app.pixelColor.rgbaG(c), app.pixelColor.rgbaB(c))
      p.dot(x, y, swap[h] or h)
    end
  end end
  p.save("mirror_chase")
end
print("round3")
