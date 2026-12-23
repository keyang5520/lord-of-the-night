-- 손으로 찍은 글자 그림(rows)을 부위별 레이어로 넣는다. 레이어마다 자기 외곽선 색을 가진다.
DIR = DIR or app.params.src.."../"
CW, CH = 40, 42
local pc = app.pixelColor

function hex(s)
  return pc.rgba(tonumber(s:sub(2,3),16), tonumber(s:sub(4,5),16), tonumber(s:sub(6,7),16), 255)
end

function mirror(rows)
  local r = {}
  for i, s in ipairs(rows) do r[i] = s:reverse() end
  return r
end

-- parts: { {name, x, y, rows, outline}, ... } 아래 레이어부터
function build(name, legend, parts)
  local sp = Sprite(CW, CH, ColorMode.RGB)
  for i, p in ipairs(parts) do
    local layer = (i == 1) and sp.layers[1] or sp:newLayer()
    layer.name = p[1]
    local img = Image(CW, CH, ColorMode.RGB)
    local w = #p[4][1]
    for r, row in ipairs(p[4]) do
      if #row ~= w then print("WIDTH "..name.."/"..p[1].." row "..r.." = "..#row.." (want "..w..")") end
      for c = 1, #row do
        local ch = row:sub(c, c)
        if ch ~= "." then
          if legend[ch] then
            local x, y = p[2] + c - 1, p[3] + r - 1
            if x >= 0 and y >= 0 and x < CW and y < CH then img:drawPixel(x, y, hex(legend[ch])) end
          else print("LEGEND "..name.."/"..p[1].." '"..ch.."'") end
        end
      end
    end
    if p[5] then
      local src, ol = img:clone(), hex(p[5])
      local function on(x, y)
        return x >= 0 and y >= 0 and x < CW and y < CH and pc.rgbaA(src:getPixel(x, y)) > 0
      end
      for y = 0, CH-1 do for x = 0, CW-1 do
        if not on(x,y) and (on(x-1,y) or on(x+1,y) or on(x,y-1) or on(x,y+1)) then img:drawPixel(x, y, ol) end
      end end
    end
    sp:newCel(layer, 1, img, Point(0, 0))
  end
  sp:saveAs(DIR..name..".aseprite")
  sp:close()
end

function sheet(names, S, out)
  local im = Image(#names*(CW*S+8)+8, CH*S+16, ColorMode.RGB)
  im:clear(pc.rgba(30,44,48,255))
  for i, n in ipairs(names) do
    local sp = app.open(DIR..n..".aseprite")
    local f = Image(sp.spec); f:drawSprite(sp, 1)
    local ox = 8 + (i-1)*(CW*S+8)
    for y=0,CH-1 do for x=0,CW-1 do
      local c = f:getPixel(x,y)
      if pc.rgbaA(c) > 0 then
        for dy=0,S-1 do for dx=0,S-1 do im:drawPixel(ox+x*S+dx, 8+y*S+dy, c) end end
      end
    end end
    sp:close()
  end
  im:saveAs(out)
end

FACE = {
  ".SSSSSSSSSSSSSS.",
  "SSSSSSSSSSSSSSSS",
  "SSSSSSSSSSSSSSSS",
  "SSSSSSSSSSSSSSSS",
  "SSSSSSSSSSSSSSSS",
  "SSSSSSSSSSSSSSSS",
  "SSSSSSSSSSSSSSSS",
  "SSSSSSSSSSSSSSSS",
  "SbbSSSSSSSSSSbbS",
  "sSSSSSSSSSSSSSSs",
  ".sSSSSSSSSSSSSs.",
  "..ssSSSSSSSSss..",
}
LEGS = {
  ".PQPPPPPPPPPp.",
  ".PQPPp..PQPPp.",
  ".PQPPp..PQPPp.",
  ".PPPpp..PPPpp.",
  ".TUTTt..TUTTt.",
  ".TUTTt..TUTTt.",
  "TTUTTt..TUTTTt",
  "tttttt..tttttt",
}
