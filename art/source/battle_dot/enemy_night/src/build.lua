-- 적 그림 만들기. 실행: Aseprite.exe -b --script-param src=<이 폴더/> [--script-param only=wolf,bandit] --script build.lua
SRC = app.params.src
LIST = dofile(SRC.."list.lua")   -- {이름, 뼈대, 큰 칸 (강한 몹)?}
local only = app.params.only and ","..app.params.only..","
for _, e in ipairs(LIST) do if not only or only:find(","..e[1]..",",1,true) then
  BIG = e[3]; for _, f in ipairs{"kit","anim","parts","heads","moves","beasts","people","folk","folk2","folk3","folk4","creatures"} do dofile(SRC..f..".lua") end   -- 칸 크기가 바뀌므로 매번 다시 읽음
  _G[e[2].."_sequence"](e[1]) end end
