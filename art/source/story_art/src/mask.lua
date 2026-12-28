-- 영주 초상 「가면」 셋 (38×38, 화면 2배): 1 태연 · 2 헛기침 · 3 송곳니. 앞은 병약한 소녀, 벽의 그림자만 본모습 (가면이 벗겨질수록 커짐)
local K = dofile(SRC.."kit.lua")
local N = 38
local spr = Sprite(N, N, ColorMode.RGB); spr.layers[1].name = "wall"
for f = 2, 3 do spr:newEmptyFrame(f) end
local names = {"calm", "cough", "fang"}
for f = 1, 3 do local t = spr:newTag(f, f); t.name = names[f] end
local girl = app.open(SRC.."../../../../assets/pixel/characters/lord.png")
local lord = Image(24, 32, ColorMode.RGB); lord:drawSprite(girl, 1); girl:close()
local lays = {wall = spr.layers[1]}
for _, n in ipairs{"shadow", "lord", "face"} do local l = spr:newLayer(); l.name = n; lays[n] = l end
local function put(n, f, b, a) local i = Image(N, N, ColorMode.RGB)
  for k, c in pairs(b.p) do local x, y = k % N, k // N; local u, v = x + .5 - 19, y + .5 - 19; if u*u + v*v <= 18.6*18.6 then i:drawPixel(x, y, c) end end
  spr:newCel(lays[n], f, i, Point(0, 0)) end
local WALL = {{"FFF0A8", "FFE08A", "F2C870"}, {"F6CFA0", "E8AE80", "CF8C6C"}, {"C8506A", "94305C", "5E1C44"}}
local SH = {"C99A5E", "8E5A58", "23101E"}
for f = 1, 3 do
  local b = K.new(N, N); b:rect(0, 0, N, N, WALL[f][2]); b:ell(13, 12, 17, 15, WALL[f][1]); b:rect(0, 31, N, 7, WALL[f][3]); put("wall", f, b)
  b = K.new(N, N)
  local grow = ({0, 1, 2})[f]
  for _, s in ipairs{-1, 1} do local function P(q) local o = {}; for i, p in ipairs(q) do o[i] = {19 + s*p[1], p[2]} end; b:poly(o, SH[f]) end
    if f == 1 then P{{6, 12}, {13, 6}, {17, 13}, {14, 13}, {14, 18}, {10, 16}, {8, 20}}   -- 접힌 날개 끝만
    else P{{5, 17}, {10, 6 - grow}, {12, 1}, {14, 5 - grow}, {19, 9}, {17, 13}, {18, 19}, {14, 18}, {13, 24}, {8, 21}} end
    if f == 3 then P{{3, 9}, {5, 0}, {8, 9}} elseif f == 2 then P{{4, 9}, {6, 4}, {8, 9}} end end
  put("shadow", f, b)
  b = K.new(N, N)
  for y = 0, 31 do for x = 0, 23 do local c = lord:getPixel(x, y); if app.pixelColor.rgbaA(c) > 0 then b:set(x + 7, y + 6, c) end end end
  put("lord", f, b)
end
for f = 1, 3 do spr:newCel(lays.face, f, Image(N, N, ColorMode.RGB), Point(0, 0)) end
spr:saveAs(SRC.."../mask.aseprite"); spr:close()
