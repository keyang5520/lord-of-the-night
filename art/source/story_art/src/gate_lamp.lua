-- 붉은달 성문 등 (C-260 · C-261): 부품마다 레이어. 작은 것 (96×112, 창 안) · 큰 것 (208×244, 1막 끝 화면)
-- body 몸통 · glass_<gold|red> 켜진 유리 · flame_<gold|red> 불 (6장, 금빛은 흔들리지 않음) · bars 앞 살 · moon 문장 · scratch 칼로 긁은 자국
local K = dofile(SRC.."kit.lua")
local HI, MID, LOW, DEEP, INK = "8A84A0", "5A546E", "3A3348", "221D2C", "0A080D"
local function make(name, W, H, s)
  local spr = Sprite(W, H, ColorMode.RGB); spr.layers[1].name = "body"
  for f = 2, 6 do spr:newEmptyFrame(f) end
  local cx, t = W // 2, math.max(1, math.floor(s + .5))
  local function P(q) local o = {}; for i, p in ipairs(q) do o[i] = {cx + p[1]*s, p[2]*s} end; return o end
  local function layer(n, f, b) local l; for _, x in ipairs(spr.layers) do if x.name == n then l = x end end
    if not l then l = spr:newLayer(); l.name = n end
    local i = Image(W, H, ColorMode.RGB); for k, c in pairs(b.p) do i:drawPixel(k % W, k // W, c) end; spr:newCel(l, f, i, Point(0, 0)) end
  local function line(b, x0, y0, x1, y1, c, w) b:line(cx + x0*s, y0*s, cx + x1*s, y1*s, c, w or t) end
  local glass = {{-18, 35}, {18, 35}, {22, 60}, {18, 84}, {-18, 84}, {-22, 60}}
  local b = K.new(W, H)
  b:obj(INK, function(o) -- 고리
    o:ell(cx, 11*s, 10*s, 10*s, MID); o:ell(cx, 11*s, 6.5*s, 6.5*s, nil)
    for y = 0, H-1 do for x = 0, W-1 do local u, v = x + .5 - cx, y + .5 - 11*s; if u*u + v*v < (6.5*s)^2 then o:set(x, y, nil) elseif o:get(x, y) and u < 0 and v < 2*s then o:set(x, y, HI) end end end
  end)
  b:obj(INK, function(o) -- 지붕: 배부른 고깔 + 처마 갈고리
    o:poly(P{{-6, 18}, {6, 18}, {9, 23}, {17, 28}, {27, 32}, {27, 37}, {-27, 37}, {-27, 32}, {-17, 28}, {-9, 23}}, MID)
    o:poly(P{{-6, 18}, {-1, 18}, {-4, 28}, {-12, 34}, {-27, 34}, {-27, 32}, {-17, 28}, {-9, 23}}, HI)
    o:poly(P{{3, 18}, {6, 18}, {9, 23}, {17, 28}, {27, 32}, {27, 37}, {9, 37}, {8, 28}}, LOW)
    o:rect(cx - 27*s, 35.5*s, 54*s, 1.6*s, DEEP)
    for _, g in ipairs{-1, 1} do o:poly({{cx + g*26*s, 32*s}, {cx + g*31*s, 27*s}, {cx + g*31*s, 34*s}, {cx + g*27*s, 37*s}}, g < 0 and HI or LOW) end
  end)
  b:obj(INK, function(o) -- 유리 (꺼짐)
    o:poly(P(glass), "262432"); o:poly(P{{-16, 37}, {-9, 37}, {-13, 60}, {-10, 82}, {-16, 82}, {-20, 60}}, "343244")
    line(o, -13, 40, -17, 58, "6A6E88"); line(o, -17, 62, -14, 74, "4A4A60")
    o:rect(cx - 6*s, 78*s, 12*s, 6*s, DEEP); o:rect(cx - 1*s, 72*s, 2*s, 7*s, "FFB49A")
  end)
  b:obj(INK, function(o) -- 받침
    o:poly(P{{-20, 84}, {20, 84}, {27, 89}, {27, 95}, {16, 101}, {8, 107}, {-8, 107}, {-16, 101}, {-27, 95}, {-27, 89}}, MID)
    o:poly(P{{-20, 84}, {20, 84}, {27, 89}, {-27, 89}}, HI)
    o:poly(P{{12, 89}, {27, 89}, {27, 95}, {16, 101}, {8, 107}, {4, 107}}, LOW)
    line(o, -26, 95, -15, 100, LOW); line(o, -15, 100, -8, 105, LOW)
  end)
  layer("body", 1, b)
  -- 켜진 유리 · 불
  for _, k in ipairs{{"gold", "7A4A22", "C98A34", "FFD98A", "FFB43C"}, {"red", "86182E", "C42A44", "FF8A7A", "FF4A5E"}} do
    b = K.new(W, H); b:poly(P(glass), k[2])
    local m = K.new(W, H); m:poly(P(glass), k[2])
    for _, r in ipairs{{21, 26, k[3]}, {13, 17, k[4]}} do local e = K.new(W, H); e:ell(cx, 63*s, r[1]*s, r[2]*s, r[3]); for i, c in pairs(e.p) do if m.p[i] then b.p[i] = c end end end
    layer("glass_"..k[1], 1, b)
    for f = 1, 6 do local g = k[1] == "gold"; local sw, tall = g and 0 or ({0, 2, 3, 1, -2, -3})[f], g and 0 or ({0, 2, -1, 3, 0, -2})[f]
      b = K.new(W, H)
      for _, z in ipairs{{1, k[5]}, {.64, "FFD9C0"}, {.34, "FFF6E6"}} do local q = z[1]
        b:poly(P{{-6*q, 78}, {-9*q, 78 - 9*q}, {-7*q + sw*q*.3, 78 - 17*q}, {-2*q + sw*q*.7, 78 - 24*q}, {sw*q, 78 - (33 + tall)*q}, {4*q + sw*q*.5, 78 - 22*q}, {8*q, 78 - 14*q}, {9*q, 78 - 7*q}, {5*q, 78}}, z[2]) end
      layer("flame_"..k[1], f, b) end
  end
  b = K.new(W, H) -- 앞 살
  for _, q in ipairs{{-18, -22, -18}, {-6, -7.5, -6}, {6, 7.5, 6}, {18, 22, 18}} do
    for _, w in ipairs{{4*s, INK}, {2*s, q[1] < 0 and MID or LOW}} do local n = math.max(1, math.floor(w[1])); line(b, q[1], 35, q[2], 60, w[2], n); line(b, q[2], 60, q[3], 84, w[2], n) end
    line(b, q[1] - .5, 36, q[2] - .5, 60, q[1] < 0 and HI or MID, t) end
  line(b, -22, 60, 22, 60, INK, math.floor(3.4*s)); line(b, -22, 60, 22, 60, MID, t)
  layer("bars", 1, b)
  -- 문장: 받침 앞 둥근 판
  local function plate(o, face) o:ell(cx, 96*s, 13*s, 13*s, INK); o:ell(cx, 96*s, 12*s, 12*s, HI); o:ell(cx + .8*s, 96.8*s, 11*s, 11*s, LOW); o:ell(cx, 96*s, 10.4*s, 10.4*s, face) end
  b = K.new(W, H); plate(b, "171321")
  local moon, bite = K.new(W, H), K.new(W, H)
  moon:ell(cx, 96*s, 8.6*s, 8.6*s, "FF4A5E"); bite:ell(cx + 4.4*s, 93.6*s, 7*s, 7*s, INK)
  local lit = K.new(W, H); lit:ell(cx + 1.4*s, 97*s, 8.2*s, 8.2*s, INK)
  for i, c in pairs(moon.p) do if not bite.p[i] then b.p[i] = lit.p[i] and c or K.c("FF8A7A") end end
  layer("moon", 1, b)
  b = K.new(W, H); plate(b, MID)
  local n = s > 1.5 and 15 or 8
  for i = 0, n do local k = i / n; local x, y = -9 + k*13, 87 + (K.hash(i, 3, 5) * 4)
    local len = math.sqrt(math.max(0, 1 - ((x + 3)/10)^2)) * 16
    line(b, x + .8, y + .8, x + 5, y + len + .8, DEEP); line(b, x, y, x + 4.5, y + len, i % 3 == 0 and "D2CFE6" or HI) end
  local keep = K.new(W, H); keep:ell(cx, 96*s, 13*s, 13*s, INK); for i in pairs(b.p) do if not keep.p[i] then b.p[i] = nil end end
  layer("scratch", 1, b)
  spr:saveAs(SRC.."../"..name..".aseprite")
  for _, l in ipairs(spr.layers) do local o = Image(W * (l.name:find("flame") and 6 or 1), H, ColorMode.RGB)
    for f = 1, o.width // W do local c = l:cel(f); if c then o:drawImage(c.image, Point(W*(f-1) + c.position.x, c.position.y)) end end
    o:saveAs(OUT..name.."_"..l.name..".png") end
  spr:close()
end
make("lamp", 96, 112, 1); make("lampbig", 208, 244, 2.2)
