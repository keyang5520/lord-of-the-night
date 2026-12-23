-- 부위 레이어로 대기 8프레임 + 걷기 4프레임. 발은 바닥선(y=39)에 고정.
local pc = app.pixelColor
local function set(s) local t = {}; for w in s:gmatch("%S+") do t[w] = true end; return t end
local HEAD = set"face ears hair hair_front ahoge eyes beard stubble helmet mask bangs hood coif veil"
local BACK = set"hair_back cloak_back coat_tail veil_back smoke"
local LEFT = set"arm_l trap blade_l censer"
local RIGHT = set"arm_r bow blade_r"
local SKIRT = {mirabel=true, elin=true}
local LASH = {mirabel="#4A1A28", bram="#241A1A", bran="#241A1A", sera="#2C1E1A", elin="#2C2028"}

--            1 2 3 4 5 6 7 8 | 걷기
local IH  = { 0,1,1,0,0,1,1,0 }
local IB  = { 0,0,1,1,0,0,1,1 }
local IK  = { 1,0,0,1,1,0,0,1 }
local WALK = { {b=0,l=1,r=0,lift="L",sway=-1}, {b=1,l=0,r=0,sway=0}, {b=0,l=0,r=1,lift="R",sway=1}, {b=1,l=0,r=0,sway=0} }

local function shift(src, dx, dy, test)
  local o = Image(CW, CH, ColorMode.RGB)
  for y=0,CH-1 do for x=0,CW-1 do
    local c = src:getPixel(x, y)
    if pc.rgbaA(c) > 0 then
      local ax, ay = dx, dy
      if test then ax, ay = test(x, y) end
      local X, Y = x+ax, y+ay
      if X>=0 and Y>=0 and X<CW and Y<CH then o:drawPixel(X, Y, c) end
    end
  end end
  return o
end

function animate(name)
  local sp = app.open(DIR..name..".aseprite")
  local base = {}
  for _, l in ipairs(sp.layers) do
    local im = Image(CW, CH, ColorMode.RGB)
    local c = l:cel(1); im:drawImage(c.image, c.position)
    base[l.name] = im
  end
  for i=2,12 do sp:newEmptyFrame(i) end
  for f=1,12 do
    sp.frames[f].duration = (f <= 8) and 0.17 or 0.13
    for _, l in ipairs(sp.layers) do
      local n, src, out = l.name, base[l.name], nil
      if f <= 8 then
        if n == "legs" then out = src:clone()
        elseif HEAD[n] then out = shift(src, 0, IH[f])
        elseif BACK[n] then out = shift(src, 0, IK[f])
        elseif n == "body" and SKIRT[name] then -- 치맛단은 바닥에 고정
          out = shift(src, 0, 0, function(x, y) return 0, (y >= 36) and 0 or IB[f] end)
        else out = shift(src, 0, IB[f]) end
        if f == 8 and n == "eyes" and LASH[name] then -- 깜빡임
          for y=IH[f]+14, IH[f]+17 do for x=0,CW-1 do out:drawPixel(x, y, 0) end end
          for _, x in ipairs{14,15,16,23,24,25} do out:drawPixel(x, IH[f]+16, hex(LASH[name])) end
        end
      else
        local w = WALK[f-8]
        if n == "legs" then
          out = shift(src, 0, 0, function(x, y)
            local left = x < CW/2
            if (w.lift == "L" and left) or (w.lift == "R" and not left) then return 0, -2 end
            return 0, 0
          end)
        elseif HEAD[n] then out = shift(src, 0, w.b)
        elseif BACK[n] then
          out = shift(src, 0, 0, function(x, y) return (y >= 28) and w.sway or 0, w.b end)
        elseif LEFT[n] then out = shift(src, 0, w.b + w.l)
        elseif RIGHT[n] then out = shift(src, 0, w.b + w.r)
        elseif n == "body" and SKIRT[name] then
          out = shift(src, 0, 0, function(x, y)
            if y >= 39 then -- 신발: 드는 쪽은 1px 위로
              local left = x < CW/2
              local up = (w.lift == "L" and left) or (w.lift == "R" and not left)
              return 0, up and -1 or 0
            end
            return (y >= 34) and w.sway or 0, (y >= 36) and 0 or w.b
          end)
        else out = shift(src, 0, w.b) end
      end
      local old = l:cel(f); if old then sp:deleteCel(old) end
      sp:newCel(l, f, out, Point(0, 0))
    end
  end
  local t1 = sp:newTag(1, 8); t1.name = "idle"
  local t2 = sp:newTag(9, 12); t2.name = "walk"
  sp:saveAs(DIR..name..".aseprite")
  -- PNG 1장 + 가로 시트 (40x42 x 12)
  local strip = Image(CW*12, CH, ColorMode.RGB)
  local fr = {}
  for f=1,12 do
    local im = Image(CW, CH, ColorMode.RGB); im:drawSprite(sp, f)
    fr[f] = im
    strip:drawImage(im, Point((f-1)*CW, 0))
  end
  fr[1]:saveAs(DIR..name..".png")
  strip:saveAs(DIR..name.."_sheet.png")
  sp:close()
  return fr
end

local function blit(dst, im, ox, oy, S)
  for y=0,CH-1 do for x=0,CW-1 do
    local c = im:getPixel(x, y)
    if pc.rgbaA(c) > 0 then
      for dy=0,S-1 do for dx=0,S-1 do dst:drawPixel(ox+x*S+dx, oy+y*S+dy, c) end end
    end
  end end
end

function lineup(names, frames, from, to, S, dur, out)
  local sp = Sprite(#names*CW*S, CH*S, ColorMode.RGB)
  for i=2,to-from+1 do sp:newEmptyFrame(i) end
  for f=from,to do
    local im = Image(#names*CW*S, CH*S, ColorMode.RGB)
    im:clear(pc.rgba(30,44,48,255))
    for i, n in ipairs(names) do blit(im, frames[n][f], (i-1)*CW*S, 0, S) end
    sp:newCel(sp.layers[1], f-from+1, im, Point(0,0))
    sp.frames[f-from+1].duration = dur
  end
  sp:saveCopyAs(out)
  sp:close()
end

-- 확인용: 캐릭터마다 한 줄에 12프레임
function contact(names, frames, S, out)
  local im = Image(12*CW*S, #names*CH*S, ColorMode.RGB)
  im:clear(pc.rgba(30,44,48,255))
  for r, n in ipairs(names) do for f=1,12 do blit(im, frames[n][f], (f-1)*CW*S, (r-1)*CH*S, S) end end
  im:saveAs(out)
end
