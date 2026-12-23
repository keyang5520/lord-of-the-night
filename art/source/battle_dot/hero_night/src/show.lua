-- 만들어 둔 시트로 GIF 합성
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
-- preview.png · preview_battle.png는 preview_now.py가 만듦 (변신 후 모습 · 새 적 그림까지, 2026-12-23)
