-- 자애와 공포가 집에 남긴 것 (집 그림 위에 그대로 겹침): <집>_love 열린 덧창 · 꽃 상자, <집>_fear 닫힌 덧창 · 마늘 타래. 영주 집 문 앞의 들꽃 병과 작은 등 = gift
-- 창 자리는 td/lights/<집>.png (밤 창 불빛)에서 읽음. R0 = 저장소 맨 위
local OUT = R0.."assets/pixel/td/mood/"
local pc = app.pixelColor
local function C(h) return pc.rgba(tonumber(h:sub(1,2),16), tonumber(h:sub(3,4),16), tonumber(h:sub(5,6),16), 255) end
local K, W1, W2, W3 = C"1B1020", C"A8704A", C"7E4E36", C"523026"
local G1, G2 = C"6FA8B8", C"3F6E88"
-- 문 가운데 x · 문 위 y (2027-01-02 새 건물 그림)
local doors = {hovel = {16, 30}, hovel_2 = {14, 45}, hovel_3 = {14, 62}, house = {26, 64}, house_2 = {26, 83}, house_3 = {26, 107},
  house_b = {46, 64}, house_b_2 = {46, 83}, house_b_3 = {46, 107}, house_c = {26, 64}, house_c_2 = {26, 83}, house_c_3 = {26, 107},
  dormitory = {52, 84}, dormitory_2 = {52, 108}, dormitory_3 = {52, 136}, big_house = {49, 83}}
-- 한 장만 읽음 (app.open은 _2 · _3을 한 동작으로 묶어 크기가 커짐)
local function load(path) local i = Image{fromFile = path}; if i.colorMode == ColorMode.RGB then return i end; local s = Sprite{fromFile = path, oneFrame = true}; local o = Image(s.width, s.height, ColorMode.RGB); o:drawSprite(s, 1); s:close(); return o end
local function rows(im, x, y, list, key) for j, r in ipairs(list) do for i = 1, #r do local c = key[r:sub(i,i)]; if c and x+i-1 >= 0 and y+j-1 >= 0 and x+i-1 < im.width and y+j-1 < im.height then im:drawPixel(x+i-1, y+j-1, c) end end end end
local function windows(name, w, h)
  local list = {}; local f = io.open(R0.."assets/pixel/td/lights/"..name..".png", "rb"); if not f then return {{22, 34, 27, 40}} end; f:close()
  local im = load(R0.."assets/pixel/td/lights/"..name..".png"); local seen = {}
  for y = 0, h-1 do for x = 0, w-1 do if pc.rgbaA(im:getPixel(x, y)) > 0 and not seen[y*w+x] then
    local q, b = {{x, y}}, {x, y, x, y}; seen[y*w+x] = true
    while #q > 0 do local p = table.remove(q); b[1], b[2], b[3], b[4] = math.min(b[1], p[1]), math.min(b[2], p[2]), math.max(b[3], p[1]), math.max(b[4], p[2])
      for dy = -2, 2 do for dx = -2, 2 do local u, v = p[1]+dx, p[2]+dy; if u >= 0 and v >= 0 and u < w and v < h and not seen[v*w+u] and pc.rgbaA(im:getPixel(u, v)) > 0 then seen[v*w+u] = true; q[#q+1] = {u, v} end end end end
    if b[4] - b[2] >= 4 and b[3] - b[1] >= 4 then list[#list+1] = b end end end end
  return list end
for name, door in pairs(doors) do
  local base = load(R0.."assets/pixel/td/buildings/"..name..".png"); local w, h = base.width, base.height
  local win = windows(name, w, h); local spr = Sprite(w, h, ColorMode.RGB); spr.layers[1].name = "love"; local l2 = spr:newLayer(); l2.name = "fear"
  local love, fear = Image(w, h, ColorMode.RGB), Image(w, h, ColorMode.RGB)
  for _, b in ipairs(win) do local x0, y0, x1, y1 = b[1]-1, b[2]-1, b[3]+1, b[4]+1; local mid = (x0+x1)//2
    -- 공포: 두 짝 덧창이 닫히고 빗장이 걸림
    for y = y0, y1 do for x = x0, x1 do local c = (x == x0 or x == x1 or y == y0 or y == y1) and K or x == mid and W3 or (y - y0) % 3 == 0 and W3 or x < mid and W1 or W2; fear:drawPixel(x, y, c) end end
    local bar = (y0+y1)//2; for x = x0-1, x1+1 do if x >= 0 and x < w then fear:drawPixel(x, bar-1, K); fear:drawPixel(x, bar, C"8A84A0"); fear:drawPixel(x, bar+1, K) end end
    -- 자애: 덧창이 양옆으로 활짝 · 아래 꽃 상자
    -- (다락의 둥근 창 · 발코니 창은 그대로)
    if x1 - x0 >= 7 and y1 - y0 >= 8 or name == "hovel" then
    for _, s in ipairs{{x0-3, x0-1}, {x1+1, x1+3}} do for y = y0, y1 do for x = s[1], s[2] do if x >= 0 and x < w then love:drawPixel(x, y, (y == y0 or y == y1 or x == s[1] and s[1] < x0 or x == s[2] and s[2] > x1) and K or (y % 3 == 0) and G2 or G1) end end end end
    for x = x0-1, x1+1 do if x >= 0 and x < w then love:drawPixel(x, y1+1, (x % 3 == 0) and C"E0566A" or (x % 3 == 1) and C"FFD75E" or C"5AA858"); love:drawPixel(x, y1+2, C"2F6A40"); love:drawPixel(x, y1+3, W2); if y1+4 < h then love:drawPixel(x, y1+4, K) end end end end end
  -- 마늘 타래: 문 위에서 두 줄로 늘어짐
  rows(fear, door[1]-6, door[2]-2, {"kkkkkkkkkkkkk", "kWkWkWkWkWkWk", ".kgkgkgkgkgk.", ".kWk.....kWk.", ".kgk.....kgk.", ".kWk.....kWk.", ".kgk.....kgk.", "..k.......k.."}, {k = K, W = C"FBF4E2", g = C"D8C8A8"})
  spr:newCel(spr.layers[1], 1, love, Point(0, 0)); spr:newCel(l2, 1, fear, Point(0, 0)); spr:saveAs(R0.."art/source/ruins/mood_"..name..".aseprite")
  love:saveAs(OUT..name.."_love.png"); fear:saveAs(OUT..name.."_fear.png"); spr:close() end
-- 문 앞 선물: 들꽃 병 셋 · 작은 등 둘 (48×20)
local g = Image(48, 20, ColorMode.RGB); local key = {k = K, w = C"FFFFFF", b = C"8FC4E8", B = C"4F84B0", r = C"E0566A", y = C"FFD75E", p = C"C89AF0", g = C"5AA858", G = C"2F6A40", o = C"FFB43C", O = C"FFF0B0", s = C"6A6480", d = C"3A3348"}
local jar = {"..r.y..", ".ry.pr.", "p.grg.y", ".ggGgg.", "..gGg..", ".kkkkk.", ".kwbBk.", ".kbbBk.", ".kbbBk.", ".kkkkk."}
local jar2 = {".y..p..", "y.pr.y.", ".ggrgg.", "..gGg..", "..kkk..", ".kwbBk.", ".kbbBk.", ".kkkkk."}
local lamp = {"..kkk..", ".k...k.", ".kkkkk.", "kssssdk", ".kOOok.", ".kOook.", ".koook.", "kssssdk", "kkkkkkk"}
rows(g, 0, 9, lamp, key); rows(g, 9, 8, jar, key); rows(g, 17, 11, jar2, key); rows(g, 32, 9, jar, key); rows(g, 40, 10, lamp, key)
g:saveAs(OUT.."gift.png"); local s = Sprite(48, 20, ColorMode.RGB); s:newCel(s.layers[1], 1, g, Point(0, 0)); s:saveAs(R0.."art/source/ruins/mood_gift.aseprite"); s:close()
-- 확인용
local v = Image(1400, 360, ColorMode.RGB); v:clear(C"2C7048"); local x = 0
for _, n in ipairs{"hovel", "hovel_2", "hovel_3", "house", "house_2", "house_3", "house_b", "house_b_2", "house_b_3", "house_c", "house_c_2", "house_c_3", "dormitory", "dormitory_2", "dormitory_3", "big_house"} do local im = load(R0.."assets/pixel/td/buildings/"..n..".png")
  for i, m in ipairs{"love", "fear"} do local q = load(OUT..n.."_"..m..".png"); local c = im:clone(); c:drawImage(q, Point(0, 0)); v:drawImage(c, Point(x, (i-1)*180)) end; x = x + im.width + 2 end
v:drawImage(g, Point(0, 340)); local q = Sprite(1400, 360, ColorMode.RGB); q:newCel(q.layers[1], 1, v, Point(0, 0)); q:saveAs(CHECK); q:close()
