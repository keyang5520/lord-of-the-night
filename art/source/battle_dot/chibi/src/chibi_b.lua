local EYES = {".EEE......EEE.",".EwI......wIE.",".EII......IIE."}
local function legs(from, to)
  local r = {}
  for i, s in ipairs(LEGS) do r[i] = s:gsub(from, to) end
  return r
end
local OL = "#1E1614"

-- 브란: 투구 · 어깨 철갑 · 파란 외투 · 사슬 갑옷 · 어깨에 걸친 장검 · 허리 칼집
local sword = {}
do -- 대각선 칼날 (손 → 머리 뒤 → 오른쪽 위)
  local g = {}
  for y=1,28 do g[y] = {}; for x=1,39 do g[y][x] = "." end end
  for i=0,30 do
    local x, y = 8+i, 25 - math.floor(i*0.72)
    if y >= 1 and x <= 38 then
      g[y][x] = "N"
      if i < 29 and g[y+1] then g[y+1][x] = "M" end
      if i < 27 and g[y+2] then g[y+2][x] = "m" end
    end
  end
  for y=1,28 do sword[y] = table.concat(g[y]) end
end
build("bran", {
  M="#A9B0BC", N="#E6EBF2", m="#737B8A", o="#4E5562", x="#8E6A50",
  H="#6E4C34", h="#8C6547", j="#4A3224", S="#EDBB94", s="#C68D68", b="#E2A07C",
  E="#241A1A", I="#6A5A4C", w="#FFFFFF", k="#A05F4C", n="#C9946F",
  U="#466AA8", u="#2F4A80", W="#6C90CC", C="#9A9FA8", c="#5E636E", V="#7C5138", l="#5F3A26", L="#9A6540",
  y="#D8AE58", R="#7A5238", r="#573826", G="#B8A98A",
  P="#4A423C", Q="#625850", p="#352E2A", T="#5E4230", t="#3E2A1E",
}, {
  {"sword", 0, 0, sword, OL},
  {"scabbard", 26, 30, {
    "Mm.......","VVm......",".VVl.....","..VVl....","...VVl...","....VVl..",".....VVl.","......Mm.",".......m."}, OL},
  {"legs", 13, 32, legs("U", "V"), OL},
  {"body", 12, 21, {
    ".UURCcCcCcCRUUU.",
    "UWURcCcCcCcRUUUU",
    "UuULLCcCcCVVuUUu",
    "UuUVLLVVVVVVuUuU",
    "UuUVVLLVyyVVuUuU",
    "UuUVVVLLVVVVuUuU",
    "UuUVyyVLLVVVuUuU",
    "UuLLLLMNMLLLLLuU",
    "UuUllLMyMLlllUuU",
    "UuUVVVVllVVVVuUU",
    "UuUcCcVllVcCcuUU",
    "UuUCcCcccCcCCuUU",
    "UuUcC.c..c.CcuUU",
    "UUuU........UuUU",
    "WUuu........UuUu",
    ".u.U........u.U."}, OL},
  {"arm_l", 5, 24, {
    "..SSL..",
    ".SSsLL.",
    "ySsRRCc",
    "..rRRRC",
    "...rRRr",
    "....rr."}, OL},
  {"arm_r", 26, 28, {
    ".GGr",
    "RRRr",
    "RRRr",
    "SRr.",
    "SS.."}, OL},
  {"pauldron_l", 8, 21, {
    ".NNM.","NMMMm","mmmmm","MMMm."}, OL},
  {"guard", 6, 20, {
    "NM...",".MM..","..MM.","...Mm","...mm"}, OL},
  {"pauldron_r", 26, 21, {
    ".NNMm..","NNMMMm.","NMMxMMm","mmmmmmm","NMMMMm.","mmmmmm.",".MMMm.."}, OL},
  {"face", 12, 10, FACE, "#4A2E22"},
  {"stubble", 13, 18, {
    "n............n",
    "nn...kkkk...nn",
    ".nn...nn...nn.",
    "...nnnnnnnn..."}, nil},
  {"hair", 10, 11, {
    "HHHHHHHHHHHHHHHHHHHH",
    "HHhHHjHHH.HHjHHHHhHH",
    "HHhHj..Hj..j..HjHhHH",
    "HHj..............jHh",
    "HHj..............jHh",
    "HHj..............jHh",
    "HHj..............jHh",
    "hHH..............HHh",
    ".hH..............Hj.",
    ".h.H............H.j."}, "#38241A"},
  {"helmet", 9, 2, {
    ".......MMMMMMMM.......",
    ".....MMNNMMmMMMMM.....",
    "....MNNNMMMmMMMMmm....",
    "...MNNMMMMMmMMMMMmm...",
    "...MNMMMMMMmMMxMMmm...",
    "..MMMMMMMMMmMMMMMMmm..",
    "..mmmmmmmmmmmmmmmmmm..",
    ".NNMMNNNMMMMMMMMMMMmm.",
    "NMMoMMMMMMxMMMMMMoMmmm",
    "mmmmmmmmmmmmmmmmmmmmmm"}, "#22242C"},
  {"eyes", 13, 14, EYES, nil},
})

-- 세라: 앞으로 내린 땋은 머리 · 청록 망토 · 가죽 조끼 · 장궁
build("sera", {
  H="#DDB876", h="#B58E52", j="#8E6A3C", W="#F6DDA4", S="#FAD3B6", s="#DBA084", b="#F2AF98",
  E="#2C1E1A", I="#86684E", w="#FFFFFF", k="#B8705E",
  Q="#318682", q="#1F5C5C", T="#4FA8A0", L="#9A6540", V="#80543A", l="#5F3A26", M="#C9CED6",
  R="#E6DAC0", r="#B4A588", O="#D8C08A", A="#F2EAD8", a="#D8D0C0",
  P="#6B634C", U="#827960", p="#4C4636", B="#6A4630", D="#8A6042", t="#46301F",
}, {
  {"cloak_back", 7, 22, {
    "...QQQQQQQQQQQQQQQQQQQQ...",
    "...QQQQQQQQQQQQQQQQQQQQ...",
    "...QQQqqqqqqqqqqqqqqqQQ...",
    "..QQQQqqqqqqqqqqqqqqqQQq..",
    "..QTQQqqqqqqqqqqqqqqqQQq..",
    "..QTQQqqqqqqqqqqqqqqqQQq..",
    "..QTQQqqqqqqqqqqqqqqqQQq..",
    "..QTQQqqqqqqqqqqqqqqqQTq..",
    ".QQTQQqqqqqqqqqqqqqqqQTQq.",
    ".QTQQQqqqqqqqqqqqqqqqQTQq.",
    ".QTQQQqqqqqqqqqqqqqqqQTQq.",
    ".QTQQqqqqqqqqqqqqqqqqqQQq.",
    ".QTQQqqqqqqqqqqqqqqqqqQQq.",
    "QQTQQqqqq......qqqqqqqQQQq",
    "QTQQQqqq........qqqqqqQQQq",
    "QqQ.Qq............qq.QQ.qq",
    "q....q.............q..q..."}, "#12302F"},
  {"legs", 13, 32, (function() local r = {}
    for i, s in ipairs(LEGS) do
      if i >= 5 then s = s:gsub("U","D"):gsub("T","B") else s = s:gsub("Q","U") end
      r[i] = s
    end return r end)(), OL},
  {"body", 14, 21, {
    "..RRRSSRRR..",
    ".VVRRRRRRVV.",
    "VLLVVRRVVLLV",
    "VLLLVllVLLLV",
    "VVLVllllVLVV",
    ".VVVVllVVVV.",
    ".VVVllllVVV.",
    ".LLLLMMLLLL.",
    "VllllMMllllV",
    "VLVVVVVVVVLV",
    "VLLVVllVVLLV",
    ".VVl.PP.lVV."}, OL},
  {"quiver", 9, 28, {
    ".....A.A.",
    "....AaAaA",
    "....aAaA.",
    "...LLLL..",
    "..lVVVl..",
    ".lVVVl...",
    ".VVVl....",
    ".lll....."}, OL},
  {"arm_l", 11, 25, {
    "RRr","RRr","VLl","VLl","VLl","SSs",".S."}, OL},
  {"bow", 29, 5, {
    ".....LL...", ".....aL...", ".....a.L..", "....a..L..", "....a...L.", "....a...L.",
    "...a....Ll", "...a....Ll", "...a....Ll", "..a.....Ll", "..a.....Ll", "..a.....Ll",
    "..a.....Ll", "..a.....Ll", "..a.....Ll", "..a.....Ll", "..a.....Ll", "..a.....OO",
    "..a.....OO", "..a.....OO", "..a.....OO", "..a.....Ll", "..a.....Ll", "..a.....Ll",
    "..a.....Ll", "...a....Ll", "...a...Ll.", "...a...L..", "....a..L..", "....a.L...",
    "....aLL...", "....LL...."}, nil},
  {"arm_r", 25, 24, {
    "RRr.........",
    "RRRRVLLl.SS.",
    "rRRRVLLLSSSS",
    ".rrrVLLlSSSs",
    ".........Ss."}, OL},
  {"cloak_front", 10, 21, {
    "..QQQQQ......QQQQQ..",
    ".QTQQQQQqOOqQQQQTQq.",
    "QTQQQQqq....qqQQQTQq",
    "QTQQQq........qQQTQq",
    "QTQQq..........qQTq.",
    "QTQq............qq..",
    "QTq.................",
    "QQq................."}, "#12302F"},
  {"face", 12, 10, FACE, "#5A3828"},
  {"hair", 10, 3, {
    "......HHHHHHHH......",
    "....HWWHHHHHHHHH....",
    "...HWWHHHHHjHHHHHh..",
    "..HWWHHHHHjjHHHHHHh.",
    ".HHWHHHHHjHhjHHHWHhh",
    ".HHHHHHHjHHhhjHHWHhh",
    "HHHHHHHjHHh..hjHHHhh",
    "HHHHHHjHHh....hjHHhh",
    "HHHHHjHHh......hjHhh",
    "HHHHjHh.........hjhh",
    "HHHjHh...........jhh",
    "HHHjh............jhh",
    "HHh..............jhh",
    "HHh..............jh.",
    "HHh..............jh.",
    "hHH..............h..",
    ".hHH................"}, "#5C3F22"},
  {"braid", 11, 19, {
    ".HHj.","HWHhj","jHHhj","hWHHj",".hHj.","HWHhj","jHHhj",".hHj.",".LLl.",".HWh.",".hHh.","..h.."}, "#5C3F22"},
  {"eyes", 13, 14, {".EEE......EEE.",".EwI......wIE.",".EII......IIE.","..............","..............","......kk......"}, nil},
})

-- 카스: 뾰족한 두건 · 복면 · 웃는 눈 · 밧줄 자국 · 투척 단검 · 쌍단검
local blade_l = {"......y","....yly","....My.","...NMy.","..NMm..","..NM...",".NMm...",".NM....","NM.....","N......"}
build("kas", {
  H="#4A3528", O="#4B4657", o="#343040", q="#262330", W="#686278", S="#EDBB94", s="#C68D68", b="#E2A07C",
  E="#241A1A", N="#EEF2F8", M="#B4BAC6", m="#7C8494", K="#2A2833", k="#3C3947",
  V="#474456", v="#32303E", U="#5E5A70", L="#9A6540", l="#6A432C", y="#8E94A2", G="#C9A46A", Z="#D8C8A0", z="#A8946A",
  R="#6E5644", r="#4C3A2E", P="#3E3B48", Q="#524E5E", p="#2B2934", T="#4C3C34", D="#645044", t="#2E2420",
}, {
  {"coat_tail", 9, 30, {
    ".VVVVVVVVVVVVVVVVVVVV.",
    ".VUVvvvvvvvvvvvvvvVVv.",
    "VUVVvvvvvvvvvvvvvvVVVv",
    "VUVvvv..........vvVUVv",
    "VVv.v............v.VVv",
    "v.v.................vv"}, "#141218"},
  {"legs", 13, 32, (function() local r = {}
    for i, s in ipairs(LEGS) do
      if i >= 5 then s = s:gsub("U","D") elseif i == 3 then s = ".LLLll..PQPPp." end
      r[i] = s
    end return r end)(), "#141218"},
  {"body", 13, 21, {
    "OOOooooooooOOO",
    "OWOOoooooOOOOo",
    "VLLOOOOOOOOLLv",
    "VVLLVOOOOVLLVv",
    "VUVLLVVVVLLVVv",
    "VUVVLLMMLLVVVv",
    "VVVVVLLLLNVNVv",
    "VVVVLLVVLMVMVv",
    "VvVLLVVVVLLLLv",
    "LLLLLLNNLLLLLL",
    "llllllNNllllll",
    "VUVVVvVVvVVVVv"}, "#141218"},
  {"papers", 23, 31, {
    "ZZZZ.","RzRRr","RzRRr","GGGGG","RzRRr"}, "#141218"},
  {"blade_l", 2, 28, blade_l, "#141218"},
  {"blade_r", 31, 28, mirror(blade_l), "#141218"},
  {"arm_l", 7, 23, {
    "..OOO","..VVV",".VUVv",".LLLl",".RRr.","RRRr.","SRr..","SSs.."}, "#141218"},
  {"arm_r", 28, 23, mirror({
    "..OOO","..VVV",".VUVv",".LLLl",".RRr.","RRRr.","SRr..","SSs.."}), "#141218"},
  {"face", 12, 10, FACE, "#2A1C1A"},
  {"mask", 12, 17, {
    "KkKKKKKKKKKKKKKK",
    "KkkKKKKKKKKKKKKK",
    "KKkkKKkkkkKKKKKK",
    ".KKkKKKKKKKKKKK.",
    "..KKKKKKKKKKKK..",
    "...GzGzGzGzGz..."}, nil},
  {"bangs", 12, 10, {
    "HHHHHHHHHHHHHHHH",
    "HHHHHHHHHHHHHHHH",
    "H..HH...HH..HH.H"}, nil},
  {"hood", 9, 1, {
    "............OOOOO.....",
    ".......OOOOOOOOOOOo...",
    ".....OOWWOOOOOOOOoo...",
    "....OWWWOOOOoOOOOOoo..",
    "...OWWOOOOOOoOOOOOoo..",
    "..OWWOOOOOOOoOOOOOOoo.",
    "..OWOOOOOOOOOOOOOOOoo.",
    ".OOWOOOooooooooOOOOoo.",
    ".OOOOoooqqqqqqoooOOoo.",
    "OOWOoqq........qqoOooo",
    "OOWOoq..........qoOooo",
    "OOOOoq..........qoOooo",
    "OOOoq............qoOoo",
    "OOOoq............qoOoo",
    "OOOoq............qoOoo",
    ".OOoq............qoOo.",
    ".OOOoq..........qoOoo.",
    "..OOoq..........qoOo..",
    "..OOOoq........qoOoo..",
    "...OOOoq......qoOoo..."}, "#141218"},
  {"eyes", 13, 14, {
    "..............",
    "..EE......EE..",
    ".E..E....E..E."}, nil},
})

-- 엘린: 수녀 베일 · 흰 앞치마 · 금 십자가 · 붕대 감은 손 · 사슬 향로 · 연기
build("elin", {
  X="#3C3A58", x="#292740", z="#565478", I="#F6F0E6", i="#D2C8BA", J="#B4A796", S="#FCDCC8", s="#E2AC98", b="#F5AFA2",
  E="#2C2028", R="#77727E", w="#FFFFFF", k="#B4505A", y="#DDB254", Y="#F6DC90", g="#94702E",
  L="#9A6540", l="#6A432C", B="#EADCC4", n="#C09A84", f="#8C8478", v="#7FA0A0", V="#C98A3C",
  C="#A9A4B8", c="#6E6A84", T="#3A2C34",
}, {
  {"veil_back", 8, 14, {
    ".XXXXXXXXXXXXXXXXXXXXXX.",
    ".XXXXXXXXXXXXXXXXXXXXXX.",
    ".XXXXXXXXXXXXXXXXXXXXXX.",
    ".XXXXXXXXXXXXXXXXXXXXXx.",
    ".XzXXXXXXXXXXXXXXXXXXXx.",
    ".XzXXXXXXXXXXXXXXXXXXXx.",
    "XXzXxxxxxxxxxxxxxxxxXXXx",
    "XzXXxxxxxxxxxxxxxxxxXXXx",
    "XzXXxxxxxxxxxxxxxxxxXXXx",
    "XzXXxxxxxxxxxxxxxxxxXXXx",
    "XzXxxxxxxxxxxxxxxxxxxXXx",
    "XXXxxxxxxxxxxxxxxxxxxXXx",
    ".xx..................xx."}, "#15131F"},
  {"body", 10, 21, {
    "....IIIIIIIIIIII....",
    "...IIIIIiIIiIIIII...",
    "..XXIIIIIyyIIIIXXx..",
    "..XzXIIIyYYyIIXXXx..",
    "..XzXXIIIyyIIXXXXx..",
    "..XzXIIIIyyIIIXXXx..",
    "...XXIIIIIIIIIIXx...",
    "...XLLLLLLLLLLLLx...",
    "...XlllLYYLlllLlx...",
    "..XXIIIIIIIIIIIIXx..",
    "..XzIIIIiIIIiIIIXx..",
    "..XzIIIIiIIIiIIiXx..",
    ".XXzIIIIiIIIiIIiXXx.",
    ".XzXIIJIiIIIiIIiXXx.",
    ".XzXIIIIiIIIiIJiXXx.",
    ".XzXIIIIiIIIiIIiXXx.",
    "XXzXXiIi.iIi.iiXXXXx",
    "XxXXxXXxXXxXXxXXxXXx",
    "....TTT......TTT...."}, "#15131F"},
  {"pouch", 25, 28, {"LLLL","LLLl","lYll","LLLl","llll"}, "#1E1614"},
  {"vials", 12, 28, {"L.L","v.v","V.V","V.V"}, "#1E1614"},
  {"arm_r", 21, 24, {
    "......XXx",
    ".....XXXx",
    "SSBBIiXx.",
    "SBnBIIx..",
    ".BB.ii..."}, "#1E1822"},
  {"censer", 1, 28, {
    "...f...",
    "..f.f..",
    "..f.f..",
    ".f...f.",
    ".f.y.f.",
    ".fyYyf.",
    ".yYTyg.",
    "yYyyyyg",
    "gTyTyTg",
    ".gyyyg.",
    "..ggg..",
    "..yyg.."}, "#241A14"},
  {"arm_l", 4, 24, {
    "....XXX","..XXXXx","SSIIXx.","SSsIi.."}, "#1E1822"},
  {"smoke", 1, 16, {
    "..C..",
    ".C...",
    ".Cc..",
    "..C..",
    "...C.",
    "..cC.",
    "..C..",
    ".C..."}, nil},
  {"face", 12, 10, FACE, "#6A4640"},
  {"coif", 11, 7, {
    "...IIIIIIIIIIII...",
    ".IIIIIIIIIIIIIIIi.",
    "IIIIIIIIIIIIIIIIii",
    "IIIIIIIIIIIIIIIIii",
    "IIiiiiiiiiiiiiiiii",
    "II..............ii",
    "II..............ii",
    "II..............ii",
    "II..............ii",
    "II..............ii",
    "II..............ii",
    "II..............ii",
    "II..............ii",
    ".II............ii.",
    "..III........iii..",
    "....IIIIIIIIii...."}, nil},
  {"veil", 9, 2, {
    ".......XXXXXXXX.......",
    ".....XXzzzXXXXXXX.....",
    "....XzzzXXXXXXXXXx....",
    "...XzzXXXXXXXXXXXXx...",
    "..XzzXXXXXXXXXXXXXXx..",
    "..XzXXx........xXXXx..",
    ".XXzXx..........xXXxx.",
    ".XzXx............xXXx.",
    ".XzX..............XXx.",
    ".XzX..............XXx.",
    ".XzX..............XXx.",
    ".XzX..............XXx.",
    ".XzX..............XXx.",
    ".XzX..............XXx.",
    ".XzX..............XXx.",
    ".XzX..............XXx.",
    ".XzX..............XXx.",
    "XXzX..............XXXx",
    "XzXX..............XXXx",
    "XzXXx............xXXXx",
    "XXXx..............xXXx"}, "#15131F"},
  {"eyes", 13, 14, {
    ".EEE......EEE.",
    ".EwR......wRE.",
    ".ERR......RRE.",
    "..............",
    ".....k..k.....",
    "......kk......"}, nil},
})
