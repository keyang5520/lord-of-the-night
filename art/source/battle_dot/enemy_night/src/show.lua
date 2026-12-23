-- 만들어 둔 시트로 미리보기: preview.png (첫 장) · preview_*.gif (동작) · preview_battle_*.png (게임 배경 + 동료, 게임과 같은 크기의 2배)
-- 실행: Aseprite.exe -b --script-param src=<이 폴더/> --script show.lua
SRC = app.params.src
local OUT, ROOT = SRC.."../", SRC.."../../../../../"
local pc, floor = app.pixelColor, math.floor
local LIST, F, N = dofile(SRC.."list.lua"), {}, {}
local function load1(n, dir, big) local w, h = big and 212 or 144, big and 160 or 116; local s = Image{fromFile=dir..n.."_sheet.png"}
  F[n] = {fx=big and 92 or 54, fy=big and 150 or 108, n=s.width//w}; for f=1,s.width//w do F[n][f] = Image(s, Rectangle((f-1)*w,0,w,h)) end end
for _, e in ipairs(LIST) do if not e[1]:find("_off$") and not e[1]:find("^op_") then load1(e[1], OUT, e[3]); N[#N+1] = e[1] end end
for _, n in ipairs{"mirabel","bram","bran","sera","kas","elin"} do load1(n, SRC.."../../hero_night/", false) end
local function put(o, n, f, x, y, S, flip) local im, fr = F[n][f], F[n]
  for b=0,im.height-1 do for a=0,im.width-1 do local c = im:getPixel(a,b); local al = pc.rgbaA(c); if al>0 then
    local dx = flip and fr.fx-a-1 or a-fr.fx
    for j=0,S-1 do for i=0,S-1 do local X, Y = x+dx*S+i, y+(b-fr.fy)*S+j; if X>=0 and Y>=0 and X<o.width and Y<o.height then
      if al<255 then local d = o:getPixel(X,Y); local function m(g) return (g(c)*al+g(d)*(255-al))//255 end; o:drawPixel(X,Y,pc.rgba(m(pc.rgbaR),m(pc.rgbaG),m(pc.rgbaB),255)) else o:drawPixel(X,Y,c) end end end end end end end end
local CW, CH, S, COL = 148, 142, 2, 8; local ROWS = (#N+COL-1)//COL
local function board(pick) local o = Image(CW*COL*S, CH*ROWS*S, ColorMode.RGB); o:clear(pc.rgba(20,34,36,255))
  for i, n in ipairs(N) do put(o, n, pick(n), ((i-1)%COL*CW+66)*S, ((i-1)//COL*CH+134)*S, S) end; return o end
board(function() return 1 end):saveAs(OUT.."preview.png")
local function gif(out, frames) local g = Sprite(CW*COL*S, CH*ROWS*S, ColorMode.RGB)
  for k, q in ipairs(frames) do if k>1 then g:newEmptyFrame(k) end; g:newCel(g.layers[1], k, board(function() return q[1] end), Point(0,0)); g.frames[k].duration = q[2] end
  g:saveCopyAs(OUT..out); g:close() end
local function run(a, b, t) local r = {}; for f=a,b do r[#r+1] = {f, type(t)=="table" and t[f-a+1] or t} end; return r end
gif("preview_idle.gif", run(1,8,.14)); gif("preview_walk.gif", run(21,28,.1))
gif("preview_attack.gif", run(9,20,{.07,.07,.07,.12,.09,.12,.10,.08,.08,.08,.08,.45})); gif("preview_hit_down.gif", run(29,35,{.06,.12,.1,.1,.1,.12,.9}))
-- 전투 화면 (기본 창 1152x648 을 2배로)
local function battle(bgname, out, L) local bg = Image{fromFile=ROOT.."assets/pixel/battle/bg/"..bgname..".png"}; local Z = 2
  local o = Image(bg.width*2*Z, bg.height*2*Z, ColorMode.RGB)
  for y=0,o.height-1 do for x=0,o.width-1 do o:drawPixel(x,y,bg:getPixel(x//(2*Z),y//(2*Z))) end end
  table.sort(L, function(a,b) return a[4]<b[4] end)
  for _, q in ipairs(L) do local n, f, x, y, flip = table.unpack(q)
    for b=-6,6 do for a=-32,32 do if (a/32)^2+(b/6)^2<1 then for j=0,1 do for i=0,1 do local X,Y=(x+a)*Z+i,(y+b)*Z+j; local c=o:getPixel(X,Y); o:drawPixel(X,Y,pc.rgba(pc.rgbaR(c)*2//5,pc.rgbaG(c)*2//5,pc.rgbaB(c)*2//5,255)) end end end end end
    put(o, n, f, x*Z, y*Z, Z, flip) end
  o:saveAs(OUT..out) end
local A = {{"bram",1,230,270},{"sera",1,220,420},{"mirabel",13,470,330},{"bran",14,430,440},{"elin",1,150,350}}
local function with(L) local r = {}; for _, q in ipairs(A) do r[#r+1] = q end; for _, q in ipairs(L) do r[#r+1] = q end; return r end
battle("camp_lit","preview_battle_east.png",with{{"bandit",12,600,350,true},{"bandit_archer",1,760,240,true},{"bandit_raider",13,560,470,true},{"powder_bandit",12,860,400,true},{"gold_tooth_varg",1,760,340,true},{"road_patrol",1,640,250,true},{"baron",1,900,300,true},{"bandit_accountant",22,960,450},{"checkpoint_captain",1,720,480,true}})
battle("wood_lit","preview_battle_west.png",with{{"wolf",13,620,340,true},{"sigil_wolf",1,740,240,true},{"moon_wolf",1,850,340,true},{"spider",1,640,460,true},{"bat_swarm",1,560,250,true},{"were_scout",13,560,440,true},{"astra",1,780,480,true},{"wolf_alpha",22,930,440,true}})
battle("wood_lit","preview_battle_south.png",with{{"ghoul",13,580,350,true},{"wraith",1,700,250,true},{"ruin_skeleton",1,600,470,true},{"ruin_golem",1,720,360,true},{"abbot",1,860,300,true},{"bone_abbot",1,820,470,true},{"priest",40,960,400,true},{"silver_monk",1,560,250,true},{"axe_prior",1,720,490,true}})
battle("wood_lit","preview_battle_north.png",with{{"dwarf_shield",1,590,350,true},{"dwarf_gunner",13,720,240,true},{"turret",1,840,230,true},{"ore_beast",1,600,470,true},{"mine_golem",1,760,370,true},{"bron",1,890,340,true},{"dwarf_commander",1,790,490,true},{"hunter_knight",1,960,450,true},{"empire_scout",1,950,260,true},{"crossbowman",1,580,240,true}})
print("ok")
