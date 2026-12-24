-- 이야기 그림 (C-261) 붓: 픽셀 판 · 다각형 · 통나무 · 돌 · 쇠사슬. 부드럽게 하기 없음
local K = {}
local B = {}; B.__index = B
local floor, abs, max, min, pi = math.floor, math.abs, math.max, math.min, math.pi
local cache = {}
function K.c(hex)
  if type(hex) == "number" then return hex end
  local v = cache[hex]
  if not v then
    local r, g, b, a = tonumber(hex:sub(1,2),16), tonumber(hex:sub(3,4),16), tonumber(hex:sub(5,6),16), 255
    if #hex == 8 then a = tonumber(hex:sub(7,8),16) end
    v = app.pixelColor.rgba(r, g, b, a); cache[hex] = v
  end
  return v
end
function K.new(w, h) return setmetatable({w = w, h = h, p = {}}, B) end
function K.hash(x, y, s)
  local n = (x*374761393 + y*668265263 + (s or 0)*1442695041) & 0xffffffff
  n = ((n ~ (n >> 13)) * 1274126177) & 0xffffffff
  return ((n ~ (n >> 16)) & 0xffff) / 65536
end
function B:set(x, y, c) x, y = floor(x), floor(y)
  if x >= 0 and y >= 0 and x < self.w and y < self.h then self.p[y*self.w+x] = c and K.c(c) or nil end end
function B:get(x, y) if x >= 0 and y >= 0 and x < self.w and y < self.h then return self.p[y*self.w+x] end end
function B:rect(x, y, w, h, c) for j = y, y+h-1 do for i = x, x+w-1 do self:set(i, j, c) end end end
function B:poly(q, c)
  local y0, y1 = 1e9, -1e9
  for _, v in ipairs(q) do y0 = min(y0, v[2]); y1 = max(y1, v[2]) end
  for y = floor(y0), floor(y1) do
    local xs, cy = {}, y+0.5
    for i = 1, #q do local a, b = q[i], q[i % #q + 1]
      if (a[2] <= cy) ~= (b[2] <= cy) then xs[#xs+1] = a[1] + (cy-a[2])/(b[2]-a[2])*(b[1]-a[1]) end end
    table.sort(xs)
    for i = 1, #xs-1, 2 do for x = math.ceil(xs[i]-0.5), math.ceil(xs[i+1]-0.5)-1 do self:set(x, y, c) end end
  end
end
function B:ell(cx, cy, rx, ry, c)
  for y = floor(cy-ry), floor(cy+ry) do for x = floor(cx-rx), floor(cx+rx) do
    local u, v = (x+0.5-cx)/rx, (y+0.5-cy)/ry; if u*u+v*v <= 1 then self:set(x, y, c) end end end
end
function B:line(x0, y0, x1, y1, c, w) w = w or 1
  local n = max(abs(x1-x0), abs(y1-y0), 1)
  for i = 0, floor(n) do local x, y = floor(x0+(x1-x0)*i/n+0.5), floor(y0+(y1-y0)*i/n+0.5)
    if w == 1 then self:set(x, y, c) else self:rect(x-(w//2), y-(w//2), w, w, c) end end
end
function B:outline(c) local add = {}
  for y = 0, self.h-1 do for x = 0, self.w-1 do if not self.p[y*self.w+x] then
    if self:get(x-1,y) or self:get(x+1,y) or self:get(x,y-1) or self:get(x,y+1) then add[#add+1] = y*self.w+x end end end end
  c = K.c(c); for _, i in ipairs(add) do self.p[i] = c end; return self
end
function B:put(o, dx, dy) dx, dy = floor((dx or 0)+0.5), floor((dy or 0)+0.5)
  for i, c in pairs(o.p) do self:set(i % o.w + dx, i // o.w + dy, c) end; return self end
function B:obj(out, f) local o = K.new(self.w, self.h); f(o); if out then o:outline(out) end; return self:put(o) end
function B:spin(cx, cy, deg, dx, dy) -- 가까운 도트로 돌리기 (부서진 조각용)
  local o, a = K.new(self.w, self.h), math.rad(-deg); local ca, sa = math.cos(a), math.sin(a)
  for y = 0, self.h-1 do for x = 0, self.w-1 do
    local u, v = x+0.5-cx-(dx or 0), y+0.5-cy-(dy or 0)
    local c = self:get(floor(cx+u*ca-v*sa), floor(cy+u*sa+v*ca)); if c then o.p[y*self.w+x] = c end end end
  return o
end
function B:image() local im = Image(self.w, self.h, ColorMode.RGB); im:clear(0)
  for i, c in pairs(self.p) do im:drawPixel(i % self.w, i // self.w, c) end; return im end

-- 가로 통나무: 위가 밝고 아래가 어두움, 껍질 결, 오른쪽 자른 면
function K.log(b, x0, x1, cy, r, m, out, seed, cap)
  b:obj(out, function(o)
    for y = -r, r-1 do local f = (y+r)/(2*r-1)
      local k = f < 0.22 and 1 or f < 0.55 and 2 or f < 0.82 and 3 or 4
      for x = x0, x1-1 do local kk, g = k, K.hash((x+seed*31)//7, y, seed)
        if g > 0.80 and k < 4 then kk = k+1 elseif g < 0.10 and k > 1 then kk = k-1 end
        o:set(x, cy+y, m[kk]) end end
    if cap then local rx = max(2, r*0.55)
      for _, s in ipairs(cap) do local cx = s > 0 and x1 or x0
        o:ell(cx, cy, rx+1, r, m[4]); o:ell(cx, cy, rx, r-0.8, m[5]); if r > 3 then o:ell(cx, cy, rx*0.55, r*0.5, m[2]); o:ell(cx, cy, rx*0.3, r*0.28, m[5]) end end end
  end)
end
-- 앞뒤로 놓인 통나무 (화면에서 세로)
function K.post(b, cx, y0, y1, r, m, out, seed)
  b:obj(out, function(o) for x = -r, r-1 do local f = (x+r)/(2*r-1)
    local k = f < 0.2 and 1 or f < 0.55 and 2 or f < 0.8 and 3 or 4
    for y = y0, y1-1 do local kk, g = k, K.hash(x, (y+seed*17)//6, seed)
      if g > 0.82 and k < 4 then kk = k+1 end; o:set(cx+x, y, m[kk]) end end end)
end
function K.rope(b, x, y, w, h, m, out)
  b:obj(out, function(o) for j = 0, h-1 do for i = 0, w-1 do o:set(x+i, y+j, m[((i+j) % 3 == 0) and 3 or (j < h/2 and 1 or 2)]) end end end)
end
function K.stone(b, cx, cy, rx, ry, m, out, seed)
  b:obj(out, function(o)
    local q, n = {}, 10
    for i = 0, n-1 do local a, k = i/n*2*pi, 0.93+0.1*K.hash(i, seed, 5); q[#q+1] = {cx+max(-0.86, min(0.86, math.cos(a)))*rx*k*1.1, cy+max(-0.9, min(0.75, math.sin(a)))*ry*k*1.1} end
    o:poly(q, m[3])
    local hi, mid = {}, {}
    for i, v in ipairs(q) do mid[i] = {(v[1]-cx)*0.86+cx-rx*0.13, (v[2]-cy)*0.8+cy-ry*0.17}; hi[i] = {(v[1]-cx)*0.45+cx-rx*0.28, (v[2]-cy)*0.4+cy-ry*0.42} end
    o:poly(mid, m[2]); o:poly(hi, m[1])
  end)
end
-- 쇠사슬: 두 점 사이, 처짐 sag. 납작한 고리와 선 고리가 번갈아
function K.chain(b, x0, y0, x1, y1, sag, m, out, step)
  step = step or 6
  local len = math.sqrt((x1-x0)^2+(y1-y0)^2+sag*sag*2); local n = max(2, floor(len/step+0.5))
  b:obj(out, function(o) for i = 0, n do local t = i/n
    local x, y = floor(x0+(x1-x0)*t+0.5), floor(y0+(y1-y0)*t+4*sag*t*(1-t)+0.5)
    if i % 2 == 0 then
      if step >= 5 then o:rect(x-3,y-2,6,4,m[2]); o:rect(x-2,y-2,4,1,m[1]); o:rect(x-1,y-1,3,2,out or m[4]); o:rect(x-2,y+1,5,1,m[3]); o:set(x-3,y-2,nil); o:set(x+2,y-2,nil); o:set(x-3,y+1,nil); o:set(x+2,y+1,nil)
      else o:rect(x-1,y-1,3,2,m[2]); o:set(x-1,y-1,m[1]) end
    else if step >= 5 then o:rect(x-3,y-1,6,2,m[3]); o:rect(x-2,y-1,3,1,m[1]) else o:rect(x-1,y,3,1,m[3]) end end
  end end)
end
function K.puff(b, x, y, r, m) -- 흙먼지: 납작한 덩이 셋이 뭉친 모양
  if r < 0.8 then return end
  local s = floor(x*3+y*7)
  local q = {{-0.75, 0.25, 0.62}, {0.7, 0.3, 0.55}, {0.05+0.4*(K.hash(s,1)-0.5), -0.2, 0.8}}
  for _, v in ipairs(q) do b:ell(x+v[1]*r, y+v[2]*r, r*v[3], r*v[3]*0.72, m[3]) end
  for _, v in ipairs(q) do b:ell(x+v[1]*r-r*0.08, y+v[2]*r-r*0.16, r*v[3]*0.78, r*v[3]*0.5, m[2]) end
  if r > 3.5 then b:ell(x+q[3][1]*r-r*0.2, y-r*0.45, r*0.34, r*0.17, m[1]) end
end
function K.star(b, x, y, s, c) b:line(x-s, y, x+s, y, c); b:line(x, y-s, x, y+s, c); if s > 2 then b:rect(x-1, y-1, 3, 3, c) end end
return K
