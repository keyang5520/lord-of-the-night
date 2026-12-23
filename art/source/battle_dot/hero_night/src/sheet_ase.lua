-- heroes.py가 만든 시트 → 이름.aseprite (35프레임 · 태그 · 시간). 층: body (인물) · fx (베기 · 피 · 화살). 실행: Aseprite.exe -b --script-param src=<이 폴더/> --script sheet_ase.lua
local SRC = app.params.src; local pc = app.pixelColor
local MELEE = {.07,.07,.07,.15,.05,.07,.1,.08,.08,.08,.08,.1}; local BOW = {.08,.08,.07,.08,.12,.18,.06,.08,.1,.08,.08,.1}
for _, n in ipairs{"mirabel","bram","bran","sera","kas","elin"} do
  local s, x = Image{fromFile=SRC.."../"..n.."_sheet.png"}, Image{fromFile=SRC.."fx_"..n..".png"}
  local sp = Sprite(144, 116, ColorMode.RGB); local body = sp.layers[1]; body.name = "body"; local fx = sp:newLayer(); fx.name = "fx"
  local T = {}; for i=1,8 do T[i]=.14 end; for i=1,12 do T[8+i] = ((n=="bram" or n=="sera") and BOW or MELEE)[i] end; for i=21,28 do T[i]=.1 end
  for i, t in ipairs{.06,.12,.1,.1,.1,.12,.6} do T[28+i]=t end
  for f=1,35 do if f>1 then sp:newEmptyFrame(f) end; sp.frames[f].duration = T[f]
    local a, b = Image(s, Rectangle((f-1)*144,0,144,116)), Image(144,116,ColorMode.RGB)
    if (f>=13 and f<=20) or (f>=29 and f<=31) then local z = Image(x, Rectangle((f-1)*144,0,144,116))
      for q in z:pixels() do if pc.rgbaA(q())>0 then b:drawPixel(q.x,q.y,q()) end end; sp:newCel(fx, f, b, Point(0,0)) end
    sp:newCel(body, f, a, Point(0,0)) end
  for _, t in ipairs{{"idle",1,8},{"attack",9,20},{"walk",21,28},{"hit",29,31},{"down",32,35}} do sp:newTag(t[2],t[3]).name = t[1] end
  sp:saveAs(SRC.."../"..n..".aseprite"); sp:close(); print(n)
end
