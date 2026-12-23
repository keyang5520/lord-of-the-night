-- 자세 섞기 · 효과 · 출력. 앞 35장은 동료와 같은 순서 (대기 8 · 공격 12 · 걷기 8 · 맞음 3 · 쓰러짐 4), 뒤에 적만의 동작을 붙임
function P(a, o) local r = {}; for k,v in pairs(a) do r[k]=v end; for k,v in pairs(o or {}) do r[k]=v end; return r end
local KEEP = {ns=true, fs=true, blink=true, atk=true}
function lerp(a, b, t)
  local r = {}
  for k in pairs(P(a,b)) do local x, y = a[k], b[k]; local ty = type(x or y)
    if KEEP[k] or ty=="boolean" or ty=="string" then if t<0.5 then r[k]=x else r[k]=y end
    elseif ty=="number" then x, y = x or 0, y or 0; r[k] = x+(y-x)*t
    elseif x==nil or y==nil then if t<0.5 then r[k]=x else r[k]=y end
    elseif type(x[1])=="table" then r[k] = {}; for i=1,#x do r[k][i] = {x[i][1]+(y[i][1]-x[i][1])*t, x[i][2]+(y[i][2]-x[i][2])*t} end
    else r[k] = {x[1]+(y[1]-x[1])*t, x[2]+(y[2]-x[2])*t} end end
  return r
end
function sh(q, dx, dy) return {q[1]+dx, q[2]+dy} end
GOUT = ramp("#FFB0AC","#D82834","#8A0E1C","#4A0817","#28040E")
ICE  = ramp("#E8EEF8","#96A4BC","#4C5A78","#2A3248","#181C2C")
RUST = ramp("#F0DCC0","#B0916E","#6A4C3A","#3A2A26","#1E1614")
function drops(x, y, n, step, rp, seed)
  for i=1,n do local a = (i*2.4+seed)%6.28; local r = (0.35+(i%3)*0.2)*(1.2-step*0.2)
    local X, Y = x+cos(a)*(1.6+i*0.55)+step*1.6, y+sin(a)*(2+i*0.5)+(step-1)^2*0.9
    if Y<60 and r>0.1 then ribbon({X,Y},{X,Y},{X-1.6,Y-0.8},{X-2.4,Y-1.4},r,r*0.8,0.1,rp,{k=1+i%2}) end end
end
function fx(fn) XF = nil; clear(); body_space(); fn(); local im = resolve(); clear(); return im end
TIME = {attack={.07,.07,.07,.15,.05,.07,.10,.08,.08,.08,.08,.10}, hit={.06,.12,.10}, down={.10,.10,.12,.60}}
-- 레이어 쌓기 + 접촉 그림자 (hero 의 stack 과 같은 규칙). l[3] = 그림자 세기 (털끼리 이어지는 곳은 옅게)
local pc = app.pixelColor
local function mixc(c, t, k) local function f(a,b) return floor(a+(b-a)*k+0.5) end
  return pc.rgba(f(pc.rgbaR(c),pc.rgbaR(t)), f(pc.rgbaG(c),pc.rgbaG(t)), f(pc.rgbaB(c),pc.rgbaB(t)), 255) end
function pile(layers)
  local im, dark = Image(W,H,ColorMode.RGB), hex("#0C0814")
  local function on(i,x,y) return x>=0 and y>=0 and x<W and y<H and pc.rgbaA(i:getPixel(x,y))>0 end
  for n, l in ipairs(layers) do local a, z = l[2], l[3] or 1
    if n>1 then local s = im:clone(); for y=0,H-1 do for x=0,W-1 do if on(s,x,y) and not on(a,x,y) then
      if on(a,x-1,y) or on(a,x,y-1) then im:drawPixel(x,y,mixc(s:getPixel(x,y),dark,0.86*z))
      elseif on(a,x+1,y) or on(a,x,y+1) then im:drawPixel(x,y,mixc(s:getPixel(x,y),dark,0.74*z*z))
      elseif on(a,x-1,y-1) or on(a,x,y-2) then im:drawPixel(x,y,mixc(s:getPixel(x,y),dark,0.28*z)) end end end end end
    im:drawImage(a) end
  return im
end
-- fr = { {자세, 초, 효과} ... } · tags = { {이름, 첫 장, 끝 장} ... }
function output(name, fr, tags, hit)
  local OUT = SRC.."../"
  local sp, by, order = Sprite(W,H,ColorMode.RGB), {}, 0
  local strip, first = Image(W*#fr,H,ColorMode.RGB), nil
  local function cel(n, f, im) if not by[n] then by[n] = (order==0) and sp.layers[1] or sp:newLayer(); order=order+1; by[n].name=n end; sp:newCel(by[n], f, im, Point(0,0)) end
  local cut = FY0+3
  for f, q in ipairs(fr) do
    if f>1 then sp:newEmptyFrame(f) end; sp.frames[f].duration = q[2]
    XF = q[1].xf
    local L = FIG[name](q[1]); XF = nil
    for _, l in ipairs(L) do for y=cut,H-1 do for x=0,W-1 do l[2]:drawPixel(x,y,0) end end end
    if POST and POST[name] then local lit = light(pile(L)); POST[name](lit, q[1]); cel("body", f, lit); if q[3] then cel("fx", f, q[3]); lit = lit:clone(); lit:drawImage(q[3]) end; strip:drawImage(lit, Point((f-1)*W,0)); first = first or lit
    else
    local raw = Image(W,H,ColorMode.RGB)
    for _, l in ipairs(L) do cel(l[1], f, l[2]); raw:drawImage(l[2]) end
    local lit = light(pile(L))
    local d = Image(W,H,ColorMode.RGB)
    for y=0,H-1 do for x=0,W-1 do local c = lit:getPixel(x,y); if c~=raw:getPixel(x,y) then d:drawPixel(x,y,c) end end end
    cel("light", f, d)
    if q[3] then cel("fx", f, q[3]); lit:drawImage(q[3]) end
    strip:drawImage(lit, Point((f-1)*W,0)); first = first or lit end
  end
  if by["light"] then by["light"].stackIndex = #sp.layers end; if by["fx"] then by["fx"].stackIndex = #sp.layers end
  for _, t in ipairs(tags) do local g = sp:newTag(t[2],t[3]); g.name = t[1] end
  sp:saveAs(OUT..name..".aseprite"); sp:close()
  strip:saveAs(OUT..name.."_sheet.png"); first:saveAs(OUT..name..".png")
  -- 게임에 연결할 때 읽을 표: 칸 · 발 자리 · 공격이 닿는 장 · 동작 (번호는 1부터) · 장마다 초
  local t, d = {}, {}; for i, q in ipairs(tags) do t[i] = ('"%s":[%d,%d]'):format(q[1],q[2],q[3]) end; for i, q in ipairs(fr) do d[i] = ("%.2f"):format(q[2]) end
  local h = io.open(OUT.."frames/"..name..".json","w"); h:write(('{"cell":[%d,%d],"foot":[%d,%d],"hit":%d,"tags":{%s},"times":[%s]}'):format(W,H,FX0,FY0,hit or 13,table.concat(t,","),table.concat(d,","))); h:close()
  print(name.." "..#fr)
end
BASE_TAGS = {{"idle",1,8},{"attack",9,20},{"walk",21,28},{"hit",29,31},{"down",32,35}}
