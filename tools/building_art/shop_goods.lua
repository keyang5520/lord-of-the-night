-- 상점 진열 물건 그림 (16×16): 창고 아이콘이 서로 같거나 (철광석 = 강철, 곡식 = 생선 …) 없는 자원 · 마법 재료.
-- 글자 한 칸 = 도트 한 칸, '.' = 비침. 바깥 테두리 (1b1020)는 저절로 한 칸 두름. 상점 화면만 씀 (ShopScreen.goods_icon이 assets/pixel/shop/를 먼저 봄).
-- Aseprite MCP run_lua_script: OUT = "<프로젝트>/assets/pixel/shop/"; dofile("<프로젝트>/tools/building_art/shop_goods.lua")
local out = OUT or "assets/pixel/shop/"
local LINE = "1b1020"
local ITEMS = {
grain = {{y="ffd75e", Y="d6943a", r="d0404a", R="9c2c3e"}, [[
.y...y...y.
yYy.yYy.yYy
yYy.yYy.yYy
.yYyyYyyYy.
.yyYyYyYyy.
..yYyYyYy..
...yYYYy...
...rrrrR...
....yYy....
...yYyYy...
..yY.y.Yy..
..y..y..y..]]},
flour = {{c="e8c898", s="c09a68", w="fffaf0", r="a87444", y="ffcf5c"}, [[
...wwww....
..wwwwww...
...rrrr....
..cccccs...
.ccccccss..
.cccycccs..
cccyyyccss.
cccyyyccss.
ccccycccss.
cccccccsss.
.ccccccss..]]},
fish = {{b="7aa8e8", B="4a68b0", w="e8f4ff", k="1b1020", f="4a68b0"}, [[
.....ff.......
...bbbbbb...f.
..bbbbbbbb.ff.
.bkbbBbbBbbfB.
bbbbBbbBbbbBB.
bbbbbbBbbBbfB.
.wwwwbbbbb.ff.
..wwwwwbb...f.
....wBB.......]]},
fruit = {{r="e8505a", R="a83048", w="ffc9c0", g="7cc46c", G="4a8a48", k="7a4634"}, [[
....k.gg..
....kgGg..
.rrrkrrr..
rrwrrrrrr.
rwwrrrrrR.
rwrrrrrrR.
rrrrrrrrR.
rrrrrrrRR.
.rrrrrRR..
..rrRRR...]]},
bread = {{o="e8a850", O="b0703a", y="ffe0a0", b="8a5230"}, [[
...ooooooo...
.ooyoooyoooo.
ooyoooyoooyoO
oyoooyoooyoOO
ooooooooooOOO
oOOOOOOOOOOOO
.bbbbbbbbbbb.]]},
ore = {{s="a89cae", S="6c6078", l="d0c6d4", o="e8804a", O="a84a30"}, [[
.....sss.....
...lssssss...
..lsoossssS..
..lsooOsssSS.
.lsssOssooSS.
.lssssssooOSS
lsooosssssOSS
lsoooOssssSSS
sssOOsssoSSSS
.SSSSSSSSSSS.]]},
steel = {{w="f2f8ff", l="b8c8dc", b="7c90b0", B="4e5f80"}, [[
....wwwwww....
...wllllbB....
..wllllbBB....
..bbbbbbB.....
.wwwwww.wwwwww
wllllbBwllllbB
llllbBBllllbBB
bbbbbB.bbbbbB.]]},
beast_sinew = {{p="f0b8a0", q="c87868", r="8e4848"}, [[
..ppppppp...
.pqqqqqqqp..
pqr.....pqr.
pq..ppp..pqr
pq.pqqqp.pqr
pq.pqrpq.pqr
pqrpq.pq.pqr
.pqqppqrpqr.
..rqqqqqqr..
.....ppqr...
......ppqr..
........pqr.]]},
ledger_scrap = {{c="fbe8c4", C="d8b88c", k="8a5a48", r="d0404a"}, [[
ccccccccc..
ccccccccCc.
ckkkkkkcCCc
cccccccccCc
ckkkkkkkcCc
ccccccccccc
ckkkkccrrcc
cccccc.rrrc
ckkkcccrrcc
ccccccccccc
cc.ccc.cc.c
.c..c...c..]]},
faded_scripture = {{v="9c6a7c", V="7a4a60", g="e8c878", c="fbe8c4", C="c8a888"}, [[
vvvvvvvvvv.
vVVVVVVVVvc
vVVVggVVVvC
vVVVggVVVvc
vVggggggVvC
vVggggggVvc
vVVVggVVVvC
vVVVggVVVvc
vVVVggVVVvC
vVVVVVVVVvc
vvvvvvvvvvC
.cccccccccc]]},
ore_husk = {{s="b09880", S="786050", t="e0a050", T="ffe08a", k="5a3428"}, [[
...ssss......
..ssssssS....
.sstttsssS...
.stTTTtssS...
sstTkkTtsS...
sstTkkTtsS.ss
ssstTTtsSSsts
.sssttssSsTts
..SsssSS.stsS
...SSSS...SS.]]},
moon_herb = {{w="ffffff", b="a8d0ff", B="6a98e0", y="fff0a0", g="6cc48c", G="3a8868"}, [[
....bb.....
..bb.bbb...
..bwbbwb...
.bbbyybbB..
.bwbyybwB..
..bbbbbB...
..bwB.bB...
.....g.....
.gg..g..gg.
.ggG.g.ggG.
..ggGgggG..
....GgG....]]},
shadow_silk = {{p="a884d8", P="6a4aa0", q="d8c0ff", d="46307a"}, [[
..pppppppp..
.pqqqqqqqqp.
pPPPPPPPPPPp
pPdPPPPPPdPp
.pppppppppp.
.PPPqPPPPPd.
.PqPPPPPqPd.
.PPPPqPPPPd.
.PPPPPPPPPd.
.PPqPPPqPPd.
.P.PPP.PP.d.]]},
moon_fang = {{g="ffd75e", G="c08a30", w="fffaf0", b="c8c0dc", B="8a80b0"}, [[
.ggggggg..
.gGGGGGg..
..wwwwbb..
..wwwwbB..
..wwwwbB..
..wwwwbB..
...wwwbB..
...wwwbB..
....wwbB..
....wwb...
.....wb...
......b...]]},
soul_ash = {{b="8ad8f0", w="ffffff", a="d8d0dc", A="a89cb0", g="c89a5c", G="8a5a38"}, [[
......b.....
.....bb.....
....bwb.b...
....bwwbb...
.....bbb....
....aaaa....
..aaaaaaAA..
.aaaaaaaaAA.
gggggggggggG
.gggggggggG.
..ggggggGG..
....gGGG....]]},
votive_wax = {{f="ff9a3c", y="ffe89a", w="fff4dc", v="d8c0a4", k="5a3428"}, [[
.....f.....
....fyf....
....fyf....
.....k.....
...wwwwv...
...wwwwv...
..wwwwwvv..
..wwwwvvv..
..wwwwwvv..
.wwwwwwvvv.
wwwwwwwvvvv]]},
mana_ore = {{c="a8fff0", C="48c8d0", D="2a8098", s="8c8498", S="5c5468"}, [[
......c......
.....ccC.....
..c..ccC..c..
.ccC.ccCDccC.
.ccCcccCDccC.
.ccCDccCDccC.
sccCDccCDcCDs
ssssssssssssS
ssssssssssSSS
.SSSSSSSSSSS.]]},
rune_stone = {{s="a8a0b8", S="6c6480", l="d0c8dc", c="7af0ff"}, [[
..llllll..
.lsssssSS.
lsssscssSS
lsscsccsSS
lsscscsssS
lssccsssSS
lsscscssSS
lssscsccSS
lsssscssSS
lsssssssSS
.SSSSSSSS.]]},
alch_oil = {{k="b0744c", w="e8f4f0", y="ffc84a", Y="fff0a8", O="d08020"}, [[
...kkkk...
....ww....
....ww....
....ww....
...wyyw...
..wyyyyw..
.wyYyyyyw.
.wYyyyyOw.
.wyyyyOOw.
.wyyyOOOw.
..wwwwww..]]},
mana_stone = {{w="ffffff", c="8af0ff", C="40b0e0", D="2870b0"}, [[
...wwcccC...
..wwccccCC..
.wwcccccCCC.
wwccccccCCCD
ccccccccCCDD
.cCcccccCDD.
..cCccccDD..
...cCccDD...
....cCDD....
.....CD.....]]},
-- 빈 칸 소품
prop_barrel = {{w="d89a60", b="b0744c", B="8a5230", g="a0b0c0", G="607080"}, [[
..wwwwwwbb..
.wwbwwbwwbb.
.gggggggggG.
wwwbwwwbwwbB
wwwbwwwbwwbB
wwwbwwwbwwbB
wwwbwwwbwwbB
wwwbwwwbwwbB
.gggggggggG.
.wwbwwbwwbb.
..wbwwbwwB..]]},
prop_crate = {{w="e0a870", b="b0744c", B="7a4634"}, [[
wwwwwwwwwwwwww
bbbbbbbbbbbbbb
wbBBBBBBBBBBwb
wbwBBBBBBBBBwb
wbbwBBBBBBBBwb
wbBbwBBBBBBBwb
wbBBbwwBBBBBwb
wbBBBBbwwBBBwb
wbBBBBBBbwwBwb
wwwwwwwwwwwwww
bbbbbbbbbbbbbb]]},
arcane_ink = {{f="ffffff", F="b8c0e0", k="7a4634", g="ffd75e", w="d8c8f0", p="9a70e0", P="5a3aa0", q="c8a8ff"}, [[
.........ff
........fF.
.......fF..
......fF...
...kkkF....
...gggg....
..wwwwww...
.wpppppPw..
.wqpppPPw..
.wqpppPPw..
.wppPPPPw..
..wwwwww...]]},
}
local function hex(h) return app.pixelColor.rgba(tonumber(h:sub(1,2),16), tonumber(h:sub(3,4),16), tonumber(h:sub(5,6),16), 255) end
local n = 0
for name, it in pairs(ITEMS) do
  local rows, wide = {}, 0
  for r in it[2]:gmatch("[^\n]+") do rows[#rows+1] = r; wide = math.max(wide, #r) end
  local x0, y0 = math.floor((16 - wide) / 2), 15 - #rows
  local img = Image(16, 16, ColorMode.RGB)
  local on = {}
  for j, r in ipairs(rows) do for i = 1, #r do
    local ch = r:sub(i, i)
    if ch ~= "." then
      assert(it[1][ch], name .. " 모르는 글자 " .. ch)
      on[(x0+i-1) .. "," .. (y0+j-1)] = true
      img:drawPixel(x0+i-1, y0+j-1, hex(it[1][ch]))
    end
  end end
  for y = 0, 15 do for x = 0, 15 do
    if not on[x .. "," .. y] and (on[(x-1)..","..y] or on[(x+1)..","..y] or on[x..","..(y-1)] or on[x..","..(y+1)]) then img:drawPixel(x, y, hex(LINE)) end
  end end
  local spr = Sprite(16, 16, ColorMode.RGB)
  spr.cels[1].image = img
  spr:saveCopyAs(out .. name .. ".png")
  spr:close()
  n = n + 1
end
print("그림 " .. n)
