-- 벽에 진 본모습 그림자 (300×280, 8장 200ms): 초상과 같은 뾰족 귀 · 삐친 머리에 날개 · 뿔. 눈은 따로 (eyes)
local K = dofile(SRC.."kit.lua")
local W, H, N = 300, 280, 8
local spr = Sprite(W, H, ColorMode.RGB); spr.layers[1].name = "shadow"
for f = 2, N do spr:newEmptyFrame(f) end
local eyes = spr:newLayer(); eyes.name = "eyes"
local cx = 150
for f = 1, N do
  spr.frames[f].duration = .2
  local up = math.floor(math.sin((f-1) / N * 2 * math.pi) * 4 + .5) * 2
  local b, web = K.new(W, H), K.new(W, H)
  local C = "140812"
  local function on(o, q) for _, s in ipairs{-1, 1} do local r = {}; for i, p in ipairs(q) do r[i] = {cx + s*p[1], p[2]} end; o:poly(r, C) end end
  local function both(q) on(b, q) end
  -- 날개: 팔 (어깨 → 팔꿈치 → 팔목 발톱) + 뼈 셋 + 막. 막 아래는 안으로 휘고 몸과 떨어짐
  local wx, wy = 92, 36 - up
  local tip = {{147, 82 - up*2}, {132, 150 - up}, {92, 184 - up//2}}
  local function arc(a, c, sx, sy) local o = {} for i = 0, 12 do local t = i/12; local k = math.sin(t*math.pi); o[#o+1] = {a[1] + (c[1]-a[1])*t - k*sx, a[2] + (c[2]-a[2])*t - k*sy} end return o end
  local mem = {{20, 122}, {52, 92}, {wx, wy}}
  for _, z in ipairs{{tip[1], tip[2], 24, 10}, {tip[2], tip[3], 14, 22}, {tip[3], {26, 142}, 4, 30}} do for _, p in ipairs(arc(z[1], z[2], z[3], z[4])) do mem[#mem+1] = p end end
  on(web, mem)
  both{{wx - 5, wy + 8}, {wx - 10, wy - 20}, {wx + 7, wy + 4}}
  both{{16, 118}, {50, 84}, {wx - 4, wy - 2}, {wx + 5, wy + 5}, {56, 98}, {22, 138}}
  for i = 1, 3 do local t = tip[i]; both{{wx - 4, wy + 1}, {wx + 4, wy}, {t[1] + 2, t[2] + 6}, {t[1] - 2, t[2] + 2}} end
  -- 몸: 가는 목 · 어깨 · 종 모양으로 퍼지는 머리칼
  both{{0, 96}, {16, 98}, {24, 116}, {30, 150}, {44, 210}, {62, H}, {0, H}}
  both{{0, 84}, {33, 80}, {36, 104}, {28, 118}, {0, 120}}
  b:ell(cx, 72, 34, 35, C)
  both{{29, 68}, {50, 56}, {33, 86}}                                      -- 귀
  both{{12, 44}, {20, 30}, {24, 10 + up//4}, {31, 30}, {27, 54}}           -- 뿔
  b:line(cx, 40, cx + 2, 32, C, 3); b:line(cx + 2, 32, cx + 10, 30, C, 3); b:line(cx + 10, 30, cx + 12, 34, C, 3)
  -- 2칸 도트로 맞추고 가장자리만 옅게
  local im = Image(W, H, ColorMode.RGB)
  local function solid(x, y) return b:get(x - x % 2, y - y % 2) ~= nil end
  local function has(x, y) return solid(x, y) or web:get(x - x % 2, y - y % 2) ~= nil end
  for y = 0, H-1 do for x = 0, W-1 do if has(x, y) then
    local edge = not (has(x-2, y) and has(x+2, y) and has(x, y-2) and has(x, y+2)) and y < H-2
    im:drawPixel(x, y, app.pixelColor.rgba(20, 8, 18, solid(x, y) and 222 or edge and 110 or 160)) end end end
  spr:newCel(spr.layers[1], f, im, Point(0, 0))
  local e = K.new(W, H)
  for _, s in ipairs{-1, 1} do e:poly({{cx + s*7, 76}, {cx + s*22, 68}, {cx + s*21, 74}, {cx + s*12, 80}}, "D8243C"); e:rect(cx + s*14 - 1, 72, 3, 3, "FF8A7A") end
  local ei = Image(W, H, ColorMode.RGB); for k, c in pairs(e.p) do ei:drawPixel(k % W, k // W, c) end
  spr:newCel(eyes, f, ei, Point(0, 0))
end
spr:saveAs(SRC.."../shadow.aseprite")
for i, n in ipairs{"shadow", "shadow_eyes"} do local o = Image(W * (i == 1 and N or 1), H, ColorMode.RGB)
  for f = 1, o.width // W do local c = spr.layers[i]:cel(f); o:drawImage(c.image, Point(W*(f-1) + c.position.x, c.position.y)) end
  o:saveAs(OUT..n..".png") end
spr:close()
