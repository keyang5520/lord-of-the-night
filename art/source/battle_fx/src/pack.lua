-- 스킬 이펙트 (C-227): ① lord/ · party/ · party_big/의 이름.png (파이썬이 그린 가로 줄) → 이름.aseprite  ② .aseprite → 게임 그림 + 장 시간표
-- 실행: Aseprite.exe -b --script-param src=<이 폴더 전체 경로, /로 끝남> [--script-param only=export] --script pack.lua
--   only=export: .aseprite를 손으로 고친 뒤. ①을 건너뛰고 내보내기만 (안 붙이면 .aseprite를 PNG로 덮어씀)
local SRC = app.params.src
local ROOT = SRC:gsub("art/source/battle_fx/src/$", "")
local OUT = ROOT .. "assets/pixel/battle/fx/"
local gd = { "class_name DarkFxSheets", "extends RefCounted",
  "## 스킬 이펙트 시트 (C-227). art/source/battle_fx/src/pack.lua가 만드는 파일 — 직접 고치지 말 것.",
  "## 이름: [너비, 높이, 기준점 x, 기준점 y, [장마다 초]]. 그림은 assets/pixel/battle/fx/이름.png (가로 한 줄)", "",
  "const SHEETS: Dictionary = {" }
local count = 0
for _, folder in ipairs({ "lord", "party", "party_big" }) do
  local ART = SRC:gsub("src/$", "") .. folder .. "/"
  for line in io.lines(ART .. "frames.txt") do
    local v = {}
    for word in line:gmatch("%S+") do v[#v + 1] = tonumber(word) or word end
    local name, w, h, n = v[1], v[2], v[3], v[4]
    if app.params.only ~= "export" then
      local strip = Image{ fromFile = ART .. name .. ".png" }
      local s = Sprite(w, h, ColorMode.RGB)
      s.layers[1].name = name
      for i = 1, n do
        if i > 1 then s:newEmptyFrame(i) end
        local im = Image(w, h, ColorMode.RGB); im:drawImage(strip, Point(-(i - 1) * w, 0))
        for _, c in ipairs(s.cels) do if c.frameNumber == i then s:deleteCel(c) break end end
        s:newCel(s.layers[1], i, im, Point(0, 0)); s.frames[i].duration = v[6 + i] / 1000
      end
      s:newTag(1, n).name = name
      s:saveAs(ART .. name .. ".aseprite"); s:close()
    end
    local s = app.open(ART .. name .. ".aseprite")
    assert(s.width == w and s.height == h, name .. " 크기가 frames.txt와 다름")
    local strip, times = Image(s.width * #s.frames, s.height, ColorMode.RGB), {}
    for i = 1, #s.frames do
      strip:drawSprite(s, i, Point((i - 1) * s.width, 0)); times[i] = string.format("%.3f", s.frames[i].duration)
    end
    strip:saveAs(OUT .. name .. ".png"); s:close(); count = count + 1
    gd[#gd + 1] = string.format('	"%s": [%d, %d, %d, %d, [%s]],', name, w, h, v[5], v[6], table.concat(times, ", "))
  end
end
gd[#gd + 1] = "}"
local f = io.open(ROOT .. "scripts/battle/dark/dark_fx_sheets.gd", "wb"); f:write(table.concat(gd, "\n") .. "\n"); f:close()
print(count .. " sheets ok")
