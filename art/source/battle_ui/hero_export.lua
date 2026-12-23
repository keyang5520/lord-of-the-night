-- hero_night 여섯 명을 게임용 그림으로 (C-225). 원본은 읽기만 하고, 사본을 모아 battle_hero.aseprite + assets/pixel/battle/hero/*.png 로 내보냄
-- 실행: Aseprite MCP run_lua_script 로 dofile("<프로젝트>/art/source/battle_ui/hero_export.lua")
-- 한 장 = 가로 7칸: 위 5줄 = 동작 35장 (hero_night 프레임 순서 그대로), 아래 5줄 = 같은 자세의 흰 실루엣 (맞을 때 번쩍임)
local ROOT = debug.getinfo(1, "S").source:gsub("^@", ""):gsub("\\", "/"):gsub("art/source/battle_ui/hero_export.lua$", "")
local SRC, OUT = ROOT.."art/source/battle_dot/hero_night/", ROOT.."assets/pixel/battle/hero/"
local N = {"mirabel","bram","bran","sera","kas","elin"}
local W, H, COLS, FRAMES = 144, 116, 7, 35
local pc = app.pixelColor
local white = pc.rgba(255, 244, 236, 255)
local all = Sprite(W*COLS, H*COLS//7*10, ColorMode.RGB)
for i, n in ipairs(N) do
  local s = app.open(SRC..n..".aseprite")
  assert(s.width == W and s.height == H and #s.frames == FRAMES, n.." 크기 · 장수가 다름")
  local sheet = Image(W*COLS, H*10, ColorMode.RGB)
  for f = 1, FRAMES do
    local im = Image(W, H, ColorMode.RGB); im:drawSprite(s, f)
    local x, y = (f-1)%COLS*W, (f-1)//COLS*H
    for b = 0, H-1 do for a = 0, W-1 do
      local c = im:getPixel(a, b)
      if pc.rgbaA(c) > 0 then
        sheet:drawPixel(x+a, y+b, c)
        if pc.rgbaA(c) > 127 then sheet:drawPixel(x+a, y+b+H*5, white) end
      end
    end end
  end
  s:close()
  sheet:saveAs(OUT..n..".png")
  if i > 1 then all:newEmptyFrame(i) end
  all:newCel(all.layers[1], i, sheet, Point(0, 0))
  local t = all:newTag(i, i); t.name = n
end
all.layers[1].name = "hero_night"
all:saveAs(ROOT.."art/source/battle_ui/battle_hero.aseprite"); all:close()
-- 발밑 그림자 (도트로 끊긴 타원)
local sh = Sprite(60, 16, ColorMode.RGB); local im = Image(60, 16, ColorMode.RGB)
for y = 0, 15 do for x = 0, 59 do
  local d = ((x-29.5)/30)^2 + ((y-7.5)/8)^2
  if d < 0.72 or (d < 1 and (x+y)%2 == 0) then im:drawPixel(x, y, pc.rgba(6, 4, 12, 150)) end
end end
sh.cels[1].image = im; sh:saveAs(ROOT.."art/source/battle_ui/battle_hero_shadow.aseprite"); im:saveAs(OUT.."shadow.png"); sh:close()
print("ok")
