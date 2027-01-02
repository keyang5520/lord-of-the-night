-- 남작 성 앞 (결전 장면 창, scripts/field/finale_gate.gd). Aseprite에서 돌리면 finale_gate.aseprite와 assets/pixel/finale/*.png를 다시 만듦
-- ROOT = 저장소 폴더 (부르는 쪽이 정함). 576×324 (화면의 절반 도트)
local W, H = 576, 324
math.randomseed(12)
local function hex(s, a) return app.pixelColor.rgba(tonumber(s:sub(1,2),16), tonumber(s:sub(3,4),16), tonumber(s:sub(5,6),16), a or 255) end
local STONE = {hex"13152a", hex"1d2140", hex"272c52", hex"323963", hex"424b7a", hex"5a6594"}
local img
local function px(x, y, c) if x >= 0 and y >= 0 and x < img.width and y < img.height then img:drawPixel(x, y, c) end end
local function rect(x, y, w, h, c) for j = y, y + h - 1 do for i = x, x + w - 1 do px(i, j, c) end end end
-- 벽돌 벽. shade(x) = 그 세로줄의 밝기 (-1 ~ 1)
local function bricks(x, y, w, h, shade, hole)
  local row = 0
  local j = y
  while j < y + h do
    local bh = 8
    local i = x - ((row % 2 == 0) and 0 or 8)
    while i < x + w do
      local bw = 14 + math.random(0, 4)
      local tone = math.random() < 0.22 and 1 or (math.random() < 0.2 and -1 or 0)
      for yy = j, math.min(j + bh - 1, y + h - 1) do
        for xx = math.max(i, x), math.min(i + bw - 1, x + w - 1) do
          if not (hole and hole(xx, yy)) then
            local lv = 3 + tone * 0 + math.floor(shade(xx) + 0.5)
            if tone ~= 0 and (xx - i) > 1 and (xx - i) < bw - 2 then lv = lv + (tone > 0 and 1 or 0) - (tone < 0 and 1 or 0) end
            if yy == j + bh - 1 or xx == i + bw - 1 then lv = 1 + math.max(0, math.floor(shade(xx)))
            elseif yy == j then lv = lv + 1 end
            px(xx, yy, STONE[math.max(1, math.min(6, lv))])
          end
        end
      end
      i = i + bw
    end
    j = j + bh
    row = row + 1
  end
end
local function flat() return 0 end
local function merlons(x0, x1, top, h, wide, gap, lift)
  local x = x0
  while x < x1 do
    local w = math.min(wide, x1 - x)
    rect(x, top, w, h, STONE[3 + lift])
    rect(x, top, w, 2, STONE[5 + lift > 6 and 6 or 5 + lift])
    rect(x, top, 1, h, STONE[4 + lift])
    rect(x + w - 2, top + 2, 2, h - 2, STONE[2])
    x = x + wide + gap
  end
end
local spr = Sprite(W, H, ColorMode.RGB)
local function layer(name, draw)
  local l = (#spr.layers == 1 and spr.layers[1].name == "Layer 1") and spr.layers[1] or spr:newLayer()
  l.name = name
  img = Image(W, H, ColorMode.RGB)
  draw()
  spr:newCel(l, 1, img, Point(0, 0))
  img:saveAs(ROOT .. "/assets/pixel/finale/" .. name .. ".png")
end

-- 하늘 · 달 · 먼 성채 · 성문 안 안뜰
layer("back", function()
  local sky = {hex"0a0a1c", hex"0e0d25", hex"13112f", hex"1a1539", hex"241a42", hex"312049", hex"45274d"}
  for y = 0, H - 1 do
    local f = math.min(y / 110, 0.999) * (#sky - 1)
    local a = math.floor(f); local part = f - a
    for x = 0, W - 1 do
      local lim = ((x % 2) * 2 + (y % 2) * (3 - 2 * (x % 2)) + 0.5) / 4  -- 2×2 디더
      px(x, y, sky[a + 1 + (part > lim and 1 or 0)])
    end
  end
  for i = 1, 90 do
    local x, y = math.random(0, W - 1), math.random(0, 70)
    px(x, y, math.random() < 0.25 and hex"dfe6ff" or hex"6f78ad")
  end
  local mx, my = 308, 32
  for y = -17, 17 do for x = -17, 17 do
    local d = x * x + y * y
    if d <= 289 then px(mx + x, my + y, (x + 5) ^ 2 + (y + 5) ^ 2 < 190 and hex"f2f0dc" or hex"cfcbbd") end
  end end
  for _, c in ipairs({{-5, -3, 3}, {5, 4, 4}, {-3, 8, 2}, {7, -6, 2}}) do
    for y = -c[3], c[3] do for x = -c[3], c[3] do if x * x + y * y <= c[3] ^ 2 then px(mx + c[1] + x, my + c[2] + y, hex"b5b2ab") end end end
  end
  -- 먼 성채
  local far, edge = hex"120f26", hex"1f1a3a"
  for _, t in ipairs({{300, 44, 22}, {330, 26, 16}, {408, 14, 46}, {520, 38, 20}, {548, 52, 28}, {200, 62, 18}}) do
    rect(t[1], t[2], t[3], 120, far); rect(t[1], t[2], 1, 120, edge)
    for k = 0, t[3] - 1, 6 do rect(t[1] + k, t[2] - 3, 3, 3, far) end
  end
  for k = 0, 15 do rect(330 + k // 2, 26 - 4 - k, 16 - k, 1, far) end
  for _, w in ipairs({{337, 40}, {424, 30}, {438, 30}, {424, 48}, {528, 52}, {309, 58}}) do rect(w[1], w[2], 3, 5, hex"d98a3a"); rect(w[1], w[2], 3, 1, hex"ffc46a") end
  rect(0, 92, W, 130, far)
  -- 성문 안: 안뜰의 불빛
  for y = 110, 196 do for x = 396, 470 do
    local d = math.sqrt((x - 432) ^ 2 + ((y - 196) * 0.8) ^ 2)
    local c = d < 18 and hex"e79a45" or d < 30 and hex"b0602f" or d < 44 and hex"733529" or d < 58 and hex"43202a" or hex"24142a"
    px(x, y, c)
  end end
  rect(396, 172, 74, 2, hex"3a1d24")
  for _, s in ipairs({{412, 26}, {450, 24}}) do rect(s[1] - 4, 188 - s[2], 8, s[2], hex"1a0f1e"); rect(s[1] - 3, 188 - s[2] - 6, 6, 7, hex"1a0f1e"); rect(s[1] + 5, 188 - s[2] - 12, 1, s[2] + 12, hex"1a0f1e") end
end)

-- 성벽 · 성문탑 · 바닥 (성문 구멍은 비어 있음)
local GX0, GX1, GTOP, BASE = 404, 459, 122, 190
local function hole(x, y)
  if x < GX0 or x > GX1 or y > BASE then return false end
  local cx = (GX0 + GX1) / 2; local r = (GX1 - GX0 + 1) / 2
  if y >= GTOP + r * 0.8 then return true end
  return ((x - cx) / r) ^ 2 + ((y - (GTOP + r * 0.8)) / (r * 0.8)) ^ 2 <= 1
end
layer("wall", function()
  -- 바닥
  local G = {hex"0d1020", hex"141a2c", hex"1b2438", hex"243046"}
  for y = BASE, H - 1 do for x = 0, W - 1 do
    px(x, y, y < BASE + 3 and G[1] or G[2])
  end end
  for i = 1, 900 do local x, y = math.random(0, W - 1), math.random(BASE + 4, H - 2); px(x, y, G[3]); px(x, y + 1, G[1]); if math.random() < 0.3 then px(x, y - 1, G[4]) end end
  -- 성문으로 난 길 (왼쪽 아래로 넓어짐)
  local R = {hex"232844", hex"2f3658", hex"3c456c", hex"4c5780"}
  for y = BASE, H - 1 do
    local k = (y - BASE) / (H - BASE)
    local a, b = math.floor(402 - 250 * k ^ 0.9), math.floor(462 + 20 * k)
    for x = a, b do
      local u = x + math.floor(k * 90)
      local rh = 5 + math.floor(k * 5)
      local row = math.floor((y - BASE) / rh)
      local bw = 9 + math.floor(k * 9)
      local off = (row % 2) * math.floor(bw / 2) + (row * 7) % 5
      local cell = math.floor((u + off) / bw)
      local n = (cell * 7 + row * 13) % 5
      local c = n == 0 and R[3] or R[2]
      if (y - BASE) % rh == 0 then c = n < 2 and R[4] or R[3] end
      if (u + off) % bw == 0 or (y - BASE) % rh == rh - 1 then c = R[1] end
      if x <= a + 1 + (row * 5) % 4 or x >= b - 1 - (row * 3) % 4 then c = n < 3 and R[1] or G[2] end
      px(x, y, c)
    end
  end
  -- 성벽: 왼쪽 · 오른쪽
  bricks(0, 98, 356, BASE - 98, flat); bricks(508, 98, 68, BASE - 98, flat)
  for _, s in ipairs({{0, 356}, {508, W}}) do
    rect(s[1], 96, s[2] - s[1], 2, STONE[6]); rect(s[1], 98, s[2] - s[1], 3, STONE[4]); rect(s[1], 101, s[2] - s[1], 2, STONE[1])
    rect(s[1], BASE - 6, s[2] - s[1], 6, STONE[2]); rect(s[1], BASE - 6, s[2] - s[1], 1, STONE[4])
    merlons(s[1] + 4, s[2], 84, 12, 16, 14, 0)
  end
  for _, x in ipairs({48, 118, 262, 330}) do rect(x, 146, 3, 16, STONE[1]); rect(x - 1, 150, 5, 3, STONE[1]); rect(x + 3, 146, 1, 16, STONE[5]) end
  -- 문 위 벽
  bricks(388, 78, 88, BASE - 78, flat, hole)
  rect(388, 74, 88, 2, STONE[6]); rect(388, 76, 88, 3, STONE[4]); rect(388, 79, 88, 2, STONE[1])
  merlons(392, 476, 62, 12, 14, 10, 0)
  -- 아치 테
  for y = GTOP - 6, BASE - 1 do for x = GX0 - 6, GX1 + 6 do
    if not hole(x, y) then
      local near = hole(math.max(GX0, math.min(GX1, x)), y) and (x >= GX0 - 5 and x <= GX1 + 5)
      local cx = (GX0 + GX1) / 2
      local r = (GX1 - GX0 + 1) / 2
      local cy = GTOP + r * 0.8
      local ring = y < cy and ((x - cx) / (r + 5)) ^ 2 + ((y - cy) / (r * 0.8 + 5)) ^ 2 <= 1
      if ring or (near and y >= cy) then
        local seg = y >= cy and math.floor(y / 7) or math.floor((math.atan(y - cy, x - cx) + 4) * 4)
        px(x, y, (y >= cy and y % 7 == 0) and STONE[1] or STONE[seg % 2 == 0 and 5 or 4])
      end
    end
  end end
  for y = GTOP - 1, BASE - 1 do for x = GX0 - 1, GX1 + 1 do if not hole(x, y) and (hole(x + 1, y) or hole(x - 1, y) or hole(x, y + 1)) then px(x, y, STONE[1]) end end end
  -- 성문탑 둘
  for _, tx in ipairs({350, 472}) do
    local tw = 42
    local function round(x) local u = (x - tx) / tw; return u < 0.12 and 0 or u < 0.42 and 1 or u < 0.72 and 0 or u < 0.88 and -1 or -2 end
    bricks(tx, 46, tw, BASE - 46, round)
    rect(tx - 4, 38, tw + 8, 8, STONE[3]); rect(tx - 4, 38, tw + 8, 1, STONE[6]); rect(tx - 4, 45, tw + 8, 2, STONE[1]); rect(tx + tw - 4, 39, 8, 6, STONE[2])
    for k = 0, 5 do rect(tx - 2 + k * 8, 47, 4, 4, STONE[2]); rect(tx - 2 + k * 8, 47, 4, 1, STONE[4]) end
    merlons(tx - 4, tx + tw + 4, 27, 11, 11, 8, 0)
    rect(tx - 2, BASE - 8, tw + 4, 8, STONE[3]); rect(tx - 2, BASE - 8, tw + 4, 1, STONE[5]); rect(tx + tw - 6, BASE - 7, 8, 7, STONE[2])
    rect(tx + 18, 66, 5, 13, STONE[1]); rect(tx + 19, 67, 3, 11, hex"e08a3c"); rect(tx + 19, 67, 3, 3, hex"ffd07a"); rect(tx + 23, 66, 1, 13, STONE[6])
    rect(tx + 19, 118, 3, 14, STONE[1]); rect(tx + 17, 122, 7, 3, STONE[1])
    rect(tx, 47, 1, BASE - 55, STONE[2]); rect(tx + tw - 1, 47, 1, BASE - 55, STONE[1])
  end
  -- 이끼 · 금
  for i = 1, 26 do local x = math.random(0, 340); local n = math.random(4, 12); for k = 0, n do px(x + k, BASE - 7 - math.random(0, 3), hex"26413f") end end
end)
spr:saveAs(ROOT .. "/art/source/finale_gate/finale_gate.aseprite")

-- 쇠살문 (성문 구멍 폭 56 × 70): 코드가 위로 올림
do
  local s = Sprite(56, 70, ColorMode.RGB); img = Image(56, 70, ColorMode.RGB)
  local I = {hex"0b0c18", hex"2a2c3c", hex"4a4e62", hex"7b819a"}
  for x = 2, 52, 10 do rect(x - 1, 0, 6, 66, I[1]); rect(x, 0, 4, 65, I[2]); rect(x, 0, 1, 65, I[4]); rect(x + 1, 0, 1, 65, I[3]); rect(x, 65, 4, 1, I[3]); rect(x + 1, 66, 2, 3, I[3]); px(x + 1, 69, I[4]) end
  for y = 4, 58, 12 do rect(0, y - 1, 56, 6, I[1]); rect(0, y, 56, 4, I[2]); rect(0, y, 56, 1, I[4]); rect(0, y + 1, 56, 1, I[3]); for x = 3, 53, 10 do rect(x, y + 1, 2, 2, I[4]) end end
  s:newCel(s.layers[1], 1, img, Point(0, 0)); img:saveAs(ROOT .. "/assets/pixel/finale/grate.png"); s:saveAs(ROOT .. "/art/source/finale_gate/grate.aseprite")
end

-- 남작 깃발: 4장 (30 × 50씩 가로로), 황토색 바탕에 검은 탑
do
  local s = Sprite(120, 50, ColorMode.RGB); img = Image(120, 50, ColorMode.RGB)
  local O = {hex"1a120c", hex"5a3d18", hex"82591f", hex"a97a2c", hex"cf9f45"}
  for f = 0, 3 do
    local ox = f * 30
    rect(ox + 1, 1, 28, 3, O[1]); rect(ox + 2, 1, 26, 1, hex"8a8fa8")
    for x = 3, 26 do
      local wave = math.sin(x * 0.42 + f * math.pi / 2)
      local low = 40 + math.floor(wave * 1.5 + 0.5) - math.floor(math.abs(x - 14.5) * -0.45)
      if low > 47 then low = 47 end
      for y = 4, low do
        local lv = wave > 0.45 and 5 or wave > -0.35 and 4 or 3
        if y < 6 then lv = 2 end
        if x <= 4 or x >= 25 or y >= low - 1 then lv = lv - 2 end
        if x == 3 or x == 26 or y == low then lv = 1 end
        px(ox + x, y, O[math.max(1, lv)])
      end
    end
    -- 탑 문장
    local d = math.max(0, math.floor(math.sin(f * math.pi / 2) + 0.5))
    for _, r in ipairs({{11, 14, 2, 3}, {14, 14, 2, 3}, {17, 14, 2, 3}, {11, 17, 8, 3}, {12, 20, 6, 9}, {10, 29, 10, 3}}) do rect(ox + r[1], r[2] + (r[1] > 14 and d or 0), r[3], r[4], O[1]) end
    rect(ox + 14, 23, 2, 4, O[5])
  end
  s:newCel(s.layers[1], 1, img, Point(0, 0)); img:saveAs(ROOT .. "/assets/pixel/finale/banner.png"); s:saveAs(ROOT .. "/art/source/finale_gate/banner.aseprite")
end
print("ok")
