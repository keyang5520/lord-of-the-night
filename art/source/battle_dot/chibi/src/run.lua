-- chibi 6명 다시 만들기 (이 폴더 바로 위에 .aseprite · png · 시트 · 미리보기를 덮어씀)
-- 실행: Aseprite.exe -b --script-param src=<이 폴더 전체 경로/> --script run.lua
local SRC = app.params.src
dofile(SRC.."chibi_lib.lua")
dofile(SRC.."chibi_a.lua"); dofile(SRC.."chibi_b.lua")   -- 부위 그림 (글자 = 픽셀)
dofile(SRC.."chibi_anim.lua")                             -- 대기 8 + 걷기 4
local N, F = {"mirabel","bram","bran","sera","kas","elin"}, {}
for _, n in ipairs(N) do F[n] = animate(n) end
sheet(N, 6, DIR.."preview.png")
lineup(N, F, 1, 8, 4, 0.17, DIR.."preview_idle.gif")
lineup(N, F, 9, 12, 4, 0.13, DIR.."preview_walk.gif")
