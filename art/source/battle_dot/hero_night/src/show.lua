-- 만들어 둔 시트로 GIF · 전투 화면 합성
-- 실행: Aseprite.exe -b --script-param src=<이 폴더/> --script show.lua
SRC = SRC or app.params.src; DRAFT = DRAFT or SRC.."battle_bg.png"
dofile(SRC.."brush.lua")
local OUT = SRC.."../"; local pc = app.pixelColor
local N = {"mirabel","bram","bran","sera","kas","elin"}
local F = {}
for _, n in ipairs(N) do local s = Image{fromFile=OUT..n.."_sheet.png"}; F[n]={}; for f=1,35 do F[n][f]=Image(s, Rectangle((f-1)*W,0,W,H)) end end
local function gif(a, b, dur, out)
  local g = Sprite(3*W*3, 2*H*3, ColorMode.RGB)
  for f=a,b do local k=f-a+1; if k>1 then g:newEmptyFrame(k) end; local L={}; for _,n in ipairs(N) do L[#L+1]=F[n][f] end
    g:newCel(g.layers[1],k,big(L,3,3),Point(0,0)); g.frames[k].duration=dur[k] end
  g:saveCopyAs(OUT..out); g:close()
end
gif(1,8,{.14,.14,.14,.14,.14,.14,.14,.14},"preview_idle.gif")
gif(9,20,{.08,.08,.17,.1,.05,.06,.11,.1,.08,.08,.08,.45},"preview_attack.gif")
gif(21,28,{.1,.1,.1,.1,.1,.1,.1,.1},"preview_walk.gif"); gif(29,35,{.06,.12,.1,.1,.1,.12,.8},"preview_hit_down.gif")
local L={}; for _,n in ipairs(N) do L[#L+1]=F[n][1] end; big(L,3,5,OUT.."preview.png")
local bg = Image{fromFile=DRAFT}
local lab = {bram=Rectangle(748,466,64,34),elin=Rectangle(462,606,62,34),bran=Rectangle(1074,594,62,34),sera=Rectangle(608,766,62,34)}
local bar = Image(bg, Rectangle(738,310,84,20)); local T = {}; for n,r in pairs(lab) do T[n]=Image(bg,r) end
local foe = Image(bg, Rectangle(1176,416,90,166))
local function patch(x0,y0,w,h) for y=0,h-1 do for x=0,w-1 do bg:drawPixel(x0+x,y0+y,bg:getPixel(850+x%170,480+(y0-480+y)%128)) end end end
patch(735,308,92,196); patch(448,448,90,196); patch(1060,436,106,196); patch(595,608,92,196); patch(1090,360,72,28)
local function shadow(x,y,rx) for b=-9,9 do for a=-rx,rx do if (a/rx)^2+(b/9)^2<1 then local X,Y=x+a,y+b; local c=bg:getPixel(X,Y); bg:drawPixel(X,Y,pc.rgba(pc.rgbaR(c)*2//5,pc.rgbaG(c)*2//5,pc.rgbaB(c)*2//5,255)) end end end end
local function put(n,f,x,y,o) o=o or {}
  shadow(x+(o.dx or 0),y+2,46)
  local im=F[n][f]
  for b=0,H-1 do for a=0,W-1 do local c=im:getPixel(a,b); if pc.rgbaA(c)>0 then for j=0,1 do for i=0,1 do local X,Y=x+(a-54)*2+i,y+(b-108)*2+j; if X>=0 and Y>=0 and X<bg.width and Y<bg.height then bg:drawPixel(X,Y,c) end end end end end end
  if T[n] then bg:drawImage(bar,Point(x-42,y-204)); bg:drawImage(T[n],Point(x-32,y+12)) end
end
put("bram",13,690,420); put("elin",1,390,600); put("mirabel",13,1050,470,{dx=26}); put("sera",12,560,810); put("bran",14,1010,740,{dx=26}); put("kas",1,820,640)
bg:saveAs(OUT.."preview_battle.png")