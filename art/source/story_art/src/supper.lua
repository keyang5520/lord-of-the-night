-- 7일 식탁 · 12일 저녁의 식당 (dinner_* 시안을 다시 씀): 좌우로 뒤집어 화덕을 왼쪽에, 창을 가운데로 → 미라벨의 그림자가 오른쪽 벽에 짐
-- SRC = "…/art/source/story_art/src/" 를 먼저 정하고 dofile
local K = dofile(SRC.."kit.lua")
local ART = SRC.."../"
local W, H = 576, 324
local function img(n) return app.open(ART..n..".aseprite") end
local function flat(n, f) local s = img(n); local i = Image(s.width, s.height, ColorMode.RGB); i:drawSprite(s, f or 1); s:close(); return i end
local function cut(i, x, y, w, h) return Image(i, Rectangle(x, y, w, h)) end
local function flip(i) local o = i:clone(); o:flip(FlipType.HORIZONTAL); return o end
local room = flat("dinner_room")
room:drawImage(flat("dinner_dusk", 6), Point(124, 52))
local window, wall = cut(room, 124, 50, 94, 100), cut(room, 14, 50, 70, 100)
room:drawImage(wall, Point(131, 50)); room:drawImage(flip(cut(wall, 53, 0, 17, 100)), Point(201, 50))
for y = 140, 147 do for x = 126, 130 do room:drawPixel(x, y, room:getPixel(x - 1 - (x + y) % 3 - 90, y)) end end -- 창턱 끝
room = flip(room); room:drawImage(cut(room, 342, 76, 13, 74), Point(330, 76)); room:drawImage(flip(window), Point(241, 50))
-- 오른쪽 벽에 촛불 빛을 계단 네 단으로: 그림자가 또렷이 지게
do local pc = app.pixelColor
  for y = 36, 184 do for x = 332, 575 do local d = math.sqrt(((x-452)/132)^2 + ((y-104)/96)^2)
    local k = d < .55 and 2.5 or d < .75 and 2.15 or d < .92 and 1.75 or d < 1.05 and 1.35 or 1
    if k > 1 then local c = room:getPixel(x, y); room:drawPixel(x, y, pc.rgba(math.min(235, math.floor(pc.rgbaR(c)*k*1.08)), math.min(190, math.floor(pc.rgbaG(c)*k*.92)), math.min(150, math.floor(pc.rgbaB(c)*k*.66)), 255)) end end end end
local spr = Sprite(W, H, ColorMode.RGB)
local function lay(name, image) local l = spr.layers[1].name == "Layer 1" and spr.layers[1] or spr:newLayer(); l.name = name; spr:newCel(l, 1, image, Point(0, 0)); return l end
lay("room", room)
local function layk(name, b) local i = Image(W, H, ColorMode.RGB); for k, c in pairs(b.p) do i:drawPixel(k % W, k // W, c) end; return lay(name, i) end
-- 쇠 등걸이
local b = K.new(W, H)
for y = 0, 24, 4 do b:rect(286, y, 4, 4, "0A080D"); b:rect(287, y, 2, 3, y % 8 == 0 and "5A546E" or "3A3348") end
for _, s in ipairs{-1, 1} do b:line(288, 24, 288 + s*56, 42, "0A080D", 4); b:line(288, 24, 288 + s*56, 42, s < 0 and "5F4442" or "3A3348", 2) end
for x = -64, 64 do local y = math.floor(math.sqrt(1 - (x/65)^2) * 6 + .5)
  b:rect(288 + x, 41 - y, 1, 3, "221D2C"); b:rect(288 + x, 41 + y - 1, 1, 5, "0A080D"); b:rect(288 + x, 41 + y, 1, 2, x < 10 and "A46F50" or "5F4442"); b:rect(288 + x, 41 + y + 2, 1, 1, "3A3348") end
for _, p in ipairs{{230, 32}, {259, 37}, {288, 38}, {317, 37}, {346, 32}} do
  b:rect(p[1]-4, p[2]+8, 9, 3, "0A080D"); b:rect(p[1]-3, p[2]+8, 7, 1, "8A84A0")
  b:rect(p[1]-3, p[2]-1, 6, 9, "0A080D"); b:rect(p[1]-2, p[2], 4, 8, "FFD9C0"); b:rect(p[1]+1, p[2]+1, 1, 7, "AF7E4E") end
layk("chandelier", b)
lay("table", flip(flat("dinner_table")))
-- 식탁 위를 채움: 술병 · 은잔 · 통구이
lay("dishes", flip(flat("dinner_dishes")))
b = K.new(W, H)
local function bottle(x, y) b:obj("0A080D", function(o) o:rect(x-1, y-19, 3, 7, "1E3A34"); o:rect(x-4, y-12, 9, 13, "1E3A34"); o:rect(x-3, y-11, 2, 10, "4F8A72"); o:rect(x-3, y-7, 7, 5, "BB9872"); o:rect(x-1, y-21, 3, 2, "86182E") end) end
local function goblet(x, y) b:obj("0A080D", function(o) o:rect(x-3, y-10, 7, 5, "8A84A0"); o:rect(x-3, y-10, 7, 1, "86182E"); o:rect(x-3, y-9, 2, 3, "FFF6E6"); o:rect(x-2, y-5, 5, 1, "5A546E"); o:rect(x, y-4, 1, 3, "5A546E"); o:rect(x-2, y-1, 5, 1, "8A84A0") end) end
b:obj("0A080D", function(o) o:ell(341, 197, 22, 5, "8A84A0"); o:ell(341, 195, 20, 4, "D2CFE6"); o:ell(338, 188, 14, 8, "794E34"); o:ell(336, 186, 11, 5, "A46F50"); o:rect(328, 183, 7, 2, "D89A60"); o:rect(351, 187, 7, 3, "794E34"); o:rect(358, 186, 3, 4, "FFF6E6")
  for _, x in ipairs{324, 330, 350, 356} do o:rect(x, 194, 4, 2, "2F6A44") end end)
bottle(232, 194); bottle(396, 196); goblet(208, 200); goblet(306, 201); goblet(420, 201); goblet(376, 192)
layk("feast", b)
spr:saveAs(ART.."supper.aseprite")
spr:saveCopyAs(OUT.."supper.png"); spr:close()
-- 불 (뒤집은 화덕) · 촛불은 그대로
for _, n in ipairs{"fire", "candle"} do local s = img("dinner_"..n); local w = s.width
  local o = Image(w * #s.frames, s.height, ColorMode.RGB)
  for f = 1, #s.frames do local i = Image(w, s.height, ColorMode.RGB); i:drawSprite(s, f); if n == "fire" then i:flip(FlipType.HORIZONTAL) end; o:drawImage(i, Point(w * (f-1), 0)) end
  o:saveAs(OUT.."supper_"..n..".png"); s:close() end
