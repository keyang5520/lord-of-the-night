-- 의뢰 게시판 · 일지 · 할 일 판에서 같이 쓰는 작은 도트 표시 (QuestLook). 글자 한 칸 = 도트 한 칸, '.' = 비침.
-- Aseprite MCP run_lua_script: OUT = "<프로젝트>/assets/pixel/quest/"; dofile("<프로젝트>/tools/building_art/quest_art.lua")
local out = OUT or "assets/pixel/quest/"
local K = "2a1620"
local ITEMS = {
skull = {{k=K, w="fff6e6", s="d8c0b0", r="c8344e"}, [[
..kkkkkkk..
.kwwwwwwwk.
kwwwwwwwwsk
kwwwwwwwwsk
kwkkwwkkwsk
kwkrwwkrwsk
kwwwkkwwssk
.kwwwwwwsk.
..kwkwkwk..
..kskwksk..
...kkkkk...]]},
pin = {{k=K, r="d8445c", h="ffb0b4", d="a02c46", g="d8dce8"}, [[
..kkkk..
.krrrrk.
krhhrrrk
krhrrrdk
krrrrrdk
krrrrddk
.kddddk.
..kggk..
...gk...
...gk...]]},
place = {{k=K, r="d8445c", h="ffb0b4", d="a02c46", w="fff6e6"}, [[
...kkkkkk...
..krrrrrrk..
.krhrrrrrdk.
krhrwwwwrrdk
krrrwwwwrrdk
krrrwwwwrrdk
krrrwwwwrrdk
.krrrrrrrdk.
..krrrrrdk..
...krrrdk...
....krdk....
.....kk.....]]},
exp = {{k=K, y="ffd14d", h="fff2b0", d="d68f2a"}, [[
.....kk.....
....kyyk....
....khyk....
.kkkkhyykkkk
khhhhhyyyydk
.kyyyyyyydk.
..kyyyyydk..
..kyyyyydk..
.kyyyddyyydk
.kyddkkkddk.
.kkk....kkk.]]},
cards = {{k=K, p="8a5ac8", l="c8a4f0", y="ffd14d", w="fff6e6", s="d8c0b0"}, [[
...kkkkkkkk.
..kwwwwwwsk.
.kkkkkkkksk.
kppppppppkk.
kplllllpkkk.
kplyyylpksk.
kpyyyyypksk.
kplyyylpksk.
kplllllpksk.
kppppppppkk.
.kkkkkkkk...]]},
heart = {{k=K, r="e0506a", h="ffc0c4", d="a83450"}, [[
.kkk...kkk.
krrrk.krrrk
krhhrkrrrdk
krhrrrrrrdk
krrrrrrrrdk
.krrrrrrdk.
..krrrrdk..
...krrdk...
....kdk....
.....k.....]]},
lock = {{k=K, g="c8a878", h="ecd4a8", d="947048", s="8c8496"}, [[
...kkkkk...
..ksssssk..
.kskkkkksk.
.ksk...ksk.
kkkkkkkkkkk
khhhhhhhhgk
kggggkggggk
kgggkkkggdk
kggggkgggdk
kgddddddddk
.kkkkkkkkk.]]},
sun = {{k=K, y="ffd14d", h="fff2b0", o="f0923c"}, [[
.....yy.....
..y......y..
....kkkk....
...khhyyk...
..khhyyyyk..
y.khyyyyyk.y
..kyyyyyok..
kkkkkkkkkkkk
.oooooooooo.
...oooooo...
.....oo.....]]},
tick = {{k=K, g="58b868", h="b8f0b0", d="2f8048"}, [[
.........kk.
........khgk
.......khggk
kk....khggk.
khgk.khggk..
kgggkhggk...
.kggggdk....
..kggdk.....
...kdk......
....k.......]]},
sword = {{k=K, w="f0f4ff", s="a8b4d0", y="ffd14d", b="7c4a30"}, [[
.........kkk
........kwsk
.......kwsk.
......kwsk..
.....kwsk...
.kk.kwsk....
kyykwsk.....
.kyysk......
..kyyk......
.kbkyyk.....
kbk.kyk.....
kk...k......]]},
hammer = {{k=K, s="a8b4d0", w="f0f4ff", d="707c98", b="a8703c", c="7c4a30"}, [[
..kkkkkkk...
.kwwwwwssk..
.kssssssdk..
.kddddddkk..
..kkkbckk...
....kbck....
....kbck....
....kbck....
....kbck....
....kbck....
.....kk.....]]},
quill = {{k=K, w="fff6e6", s="c8b4d8", p="8a5ac8", y="d6943a"}, [[
.........kkk
.......kkwwk
......kwwwsk
.....kwwwsk.
....kwwpsk..
...kwwpssk..
...kwpssk...
..kwpskk....
..kpkk......
.kyk........
kyk.........
kk..........]]},
}
for name, it in pairs(ITEMS) do
  local pal, text = it[1], it[2]
  local rows = {}
  for line in text:gmatch("[^\n]+") do rows[#rows + 1] = line end
  local w = 0
  for _, r in ipairs(rows) do w = math.max(w, #r) end
  local img = Image(w, #rows, ColorMode.RGB)
  for y, r in ipairs(rows) do
    for x = 1, #r do
      local c = pal[r:sub(x, x)]
      if c then img:drawPixel(x - 1, y - 1, Color{r=tonumber(c:sub(1,2),16), g=tonumber(c:sub(3,4),16), b=tonumber(c:sub(5,6),16)}) end
    end
  end
  img:saveAs(out .. name .. ".png")
end
-- 검수용 한 장 (SHEET를 주면): 모두 나란히
if SHEET then
  local img = Image(16 * 12, 16, ColorMode.RGB)
  local i = 0
  for name, _ in pairs(ITEMS) do
    img:drawImage(Image{fromFile = out .. name .. ".png"}, Point(i * 16 + 1, 2)); i = i + 1
  end
  img:saveAs(SHEET)
end
