## 아이템 아이콘 (C-095): data/items/ 40개 + 장신구 · 칙령 공통 그림 2개, 16×16 도트. 칸 안에서 3배 (Nearest).
## 글자 지도로 그리고, 그림 바로 바깥 투명 칸에 어두운 테두리를 자동으로 둘러요 (docs/art/source/make_icons.py와 같은 방식).
## 파이썬이 없어도 돌게 Godot 스크립트로 (make_resource_icons.gd와 같은 자리). 실행:
##   Godot --headless --path . --script res://tools/make_item_icons.gd
## → assets/pixel/icons/<id>.png (새 png는 --import 한 번)
extends SceneTree

const OUT: String = "res://assets/pixel/icons/%s.png"
const OUTLINE: Color = Color8(32, 22, 26)

## 글자 → 색 ("." = 투명). make_icons.py 팔레트 + 몇 개
const PAL: Dictionary = {
	"n": Color8(90, 58, 34), "w": Color8(139, 90, 43), "W": Color8(192, 138, 75), "y": Color8(240, 208, 138),
	"d": Color8(93, 102, 112), "m": Color8(154, 163, 173), "M": Color8(214, 221, 226),
	"r": Color8(150, 44, 44), "R": Color8(214, 76, 66), "k": Color8(240, 140, 120), "c": Color8(96, 14, 28),
	"g": Color8(62, 112, 50), "G": Color8(120, 180, 80), "L": Color8(190, 230, 140),
	"o": Color8(196, 136, 36), "O": Color8(246, 214, 106), "e": Color8(255, 236, 150),
	"s": Color8(110, 106, 100), "S": Color8(160, 156, 146),
	"p": Color8(110, 70, 160), "P": Color8(190, 150, 230),
	"b": Color8(239, 230, 210), "B": Color8(200, 186, 160),
	"x": Color8(44, 32, 50), "X": Color8(84, 66, 96),
	"u": Color8(90, 150, 220), "U": Color8(186, 216, 240),
	"f": Color8(240, 130, 40),
}

const ICONS: Dictionary = {
	# ── 마석 등불 (C-112) ──
	"mana_lantern": [
		"......dddd",
		".....d....d",
		"......dddd",
		".....mmmmmm",
		"....mUUUUUUm",
		"....mUuPPuUm",
		"....mUPppPUm",
		"....mUPppPUm",
		"....mUuPPuUm",
		"....mUUUUUUm",
		".....mmmmmm",
		"....dddddddd",
	],
	# ── 짐승 재료 ──
	"hide": [
		"", "",
		"...wwwwwwwww",
		"..wWWWWWWWWWw",
		"..wWWyWWWWWWWw",
		"..wWWWWWWWWWWw",
		"...wWWWWWWWWw",
		"...wWWWWWWWWw",
		"..wWWWWWWWyWWw",
		"..wWWWWWWWWWWw",
		"..wnnnnnnnnnnw",
		"...wwwwwwwwwww",
	],
	"meat": [
		"", "",
		".....RRRRR",
		"...RRRRRRRRR",
		"..RRkkRRRRRRR",
		"..RRkRRRRRRRRr",
		"..RRRRRRRRRRRr",
		"..rRRRRRRRRRr",
		"...rRRRRRRRr",
		"....rrrRRrbb",
		".........bbbbb",
		"........bbb.bb",
		".........b",
	],
	"wolf_fang": [
		"", "",
		"....bbbbbbbB",
		"....bbbbbbbB",
		".....bbbbbbB",
		".....bbbbbB",
		"......bbbbB",
		"......bbbB",
		".......bbB",
		".......bB",
		"........B",
	],
	"ash_fur": [
		"", "",
		".......m..m",
		"....m.mMm.Mm",
		"...mMmMMmMMm",
		"..mMMMMMMMMMm",
		"..mMMmMMMmMMm",
		".mMMMMMMMMMMMm",
		".mmMMmMMMMmMMm",
		"..mmMMMMMMMMm",
		"...mmmmmmmmm",
	],
	"bone": [
		"", "", "", "",
		"..bb........bb",
		".bbbb......bbbb",
		"..bbbbbbbbbbbb",
		"..bBBBBBBBBBBb",
		".bbbb......bbbb",
		"..BB........BB",
	],
	"arrowhead": [
		"", "",
		".......M",
		"......MMm",
		".....MMMmm",
		"....MMMMmmm",
		"...MMMMMmmmm",
		"..MMMMMMmmmmm",
		".......ww",
		".......ww",
		".......ww",
		".......ww",
		"......wwww",
	],
	# ── 풀 · 숲 ──
	"herb": [
		"", "",
		"....G....G",
		"...GLG..GLG",
		"...GLG..GLG..G",
		"...gGG.gGGg.GLG",
		"....gG..gG.gGLG",
		".....g..g..gGg",
		"......g.g.g.g",
		".......ggg",
		"......yWWy",
		".......gg",
		".......g.g",
	],
	"mushroom": [
		"", "", "",
		".....RRRRR",
		"...RRbRRRRbR",
		"..RRRRRRbRRRR",
		"..RbRRRRRRRbR",
		"..rrrrrrrrrrr",
		"......bbB",
		"......bbB",
		"......bbB",
		".....bbbbB",
	],
	"black_rose": [
		"",
		".....xXXx",
		"....xXxXXx",
		"...xXXxXxXx",
		"...xXxXXXxX",
		"....xXXxXx",
		".....xXXx",
		".......g",
		".....g.g",
		"....GgGg",
		".......g..g",
		".......gGG",
		".......g",
		".......g",
	],
	"antidote_herb": [
		"", "",
		"...........u",
		"..........uUu",
		"..L.......uUu",
		".LLL.L.....uu",
		".LGLLLL",
		"..LGGLLL",
		"...LGGGL",
		"....LgGG",
		".....gg",
		"......g",
	],
	# ── 광물 · 금속 ──
	"silver_shard": [
		"", "",
		"........M",
		".......MMm",
		"......MMMm",
		".....MMMmmm",
		"....MMMMmmd",
		"....MMMmmmd",
		"...MMMmmmd",
		"...MMmmmd",
		"....Mmmd",
		".....md",
	],
	"dwarf_ingot": [
		"", "", "", "", "",
		"....PPPPPPPP",
		"...PPPPPPPPPP",
		"..pppppppppppp",
		"..ppPpppppppppp",
		"..pppppppppppp",
		"..XXXXXXXXXXXX",
	],
	"ember_core": [
		"", "", "",
		".....rrrr",
		"....rRRRRr",
		"...rRRkkRRr",
		"..rRRkeekRRr",
		"..rRkeeeekRr",
		"..rRRkeekRRr",
		"...rRRkkRRr",
		"....rRRRRr",
		".....rrrr",
	],
	"temper_stone": [
		"", "", "", "", "",
		"...SSSSSSSSSS",
		"..SSSSSSSSSSSs",
		"..sSSSSSSSSSss",
		"..ssssssssssss",
		"..ssssssssssss",
		"..dddddddddddd",
	],
	"whetstone": [
		"", "",
		"............SS",
		"...........SSs",
		"..........SSs",
		".........SSs",
		"........SSs",
		".......SSs",
		"......SSs",
		".....SSs",
		"....SSs",
		"...SSs",
		"..Ss",
	],
	"powder": [
		"", "",
		"......xx",
		".....xXXx",
		"......nn",
		".....wWWw",
		"....wWWWWw",
		"...wWWWWWWw",
		"..wWWWWWWWWw",
		"..wWWWWWWWWw",
		"..wwWWWWWWww",
		"...wwwwwwww",
		".xxXx",
	],
	# ── 피 ──
	"blood_pouch": [
		"", "",
		"......nn",
		".....nWWn",
		"......nn",
		"....RRRRRR",
		"...RRkRRRRR",
		"..RRkRRRRRRR",
		"..RRRRRRRRRR",
		"..RRRRRRRRRR",
		"..rRRRRRRRRr",
		"...rRRRRRRr",
		"....rrrrrr",
	],
	"bloodlust_draught": [
		"", "",
		"...OOOOOOOOOO",
		"...ORRRRRRRRO",
		"...ORRkRRRRRO",
		"....ORRRRRRO",
		".....OOOOOO",
		".......OO",
		".......OO",
		".......OO",
		".....oOOOOo",
		"....oooooooo",
	],
	# ── 쓰는 물건 ──
	"smoke_bomb": [
		"",
		"...........e",
		"..........eO",
		".........n",
		"........n",
		".....sssss",
		"....sSSssss",
		"...sSSsssssss",
		"...sSsssssssd",
		"...ssssssssdd",
		"...sssssssddd",
		"....sssssddd",
		".....dddddd",
	],
	"fog_incense": [
		"",
		"....PP.PP",
		".....PPP.P",
		"......PP",
		".......P",
		".......e",
		".......p",
		".......p",
		".......p",
		".......p",
		".......p",
		".....wwpww",
		"....wWWWWWw",
		"....wwwwwww",
	],
	"revive_incense": [
		"",
		"....MM.MM",
		".....MMM.M",
		"......MM",
		".......M",
		".......e",
		".......b",
		".......b",
		".......b",
		".......b",
		".......b",
		".....oobOo",
		"....oOOOOOo",
		"....ooooooo",
	],
	"wolf_bait": [
		"",
		"........m",
		"........m",
		"........m",
		"......RRmRR",
		".....RRRmRRR",
		"....RRkRRRRRR",
		"....RRRRRRRRr",
		".....rRRRRRr",
		"......rrmrr",
		"........m",
		"...m....m",
		"...mm..mm",
		"....mmmm",
	],
	"bat_whistle": [
		"", "", "", "",
		".x....x..x....x",
		".xx...xxxx...xx",
		".xXx..xXXx..xXx",
		".xXXxxXXXXxxXXx",
		"..xXXXXXXXXXXx",
		"...xXXXXXXXXx",
		"....xx.XX.xx",
		".......OO",
		".......OO",
		"......oOOo",
	],
	"lunchbox": [
		"", "",
		"......R..R",
		".......RR",
		"..RRRRRRRRRRRR",
		"..RkRRRRRRRRRR",
		"..wwwwwwwwwwww",
		"..wWWWWWWWWWWw",
		"..wWWWWWWWWWWw",
		"..wWWWWWWWWWWw",
		"..wWWWWWWWWWWw",
		"..wwwwwwwwwwww",
	],
	# ── 귀중품 ──
	"gold_ring": [
		"", "",
		"......MuuM",
		".......MM",
		".....OOOOOO",
		"....OO....OO",
		"...OO......OO",
		"...O........O",
		"...O........O",
		"...OO......OO",
		"....OO....OO",
		".....oooooo",
	],
	"gold_tooth_shard": [
		"", "", "", "",
		"....OOOOOOO",
		"...OOeOOOOOO",
		"...OeOOOOOOOo",
		"...OOOOOOOOOo",
		"....OOOOOOOo",
		"....OOo..OOo",
		"....OO....Oo",
		".....O....o",
	],
	"royal_medal": [
		"",
		"....RR....uu",
		".....RR..uu",
		"......RRuu",
		".......Ru",
		"......OOOO",
		".....OOeeOO",
		"....OOeOOOoO",
		"....OOOrOOoO",
		"....OOOOOOoO",
		".....OooooO",
		"......OOOO",
	],
	"steel_beard": [
		"", "",
		".....mmmmmm",
		"....mMMMMMMm",
		"...mMMMMMMMMm",
		"...mMdMMMMdMm",
		"...mMddddddMm",
		"...mMddddddMm",
		"...mMMddddMMm",
		"...mMMddddMMm",
		"....mMMddMMm",
		".....mmmmmm",
	],
	"old_map_piece": [
		"", "",
		"...yyyyyyy.y",
		"..yyyyyyyyyyy",
		"..yynyyyyyyyy",
		"..yyynnyyyyyyy",
		"..yyyyynnyRyRy",
		"...yyyyyynyRyy",
		"..yyyyyyyyRyRy",
		"..yyyyyyyyyyyy",
		"..yyWyyyyyyyy",
		"...yyy.yyyyy",
	],
	# ── 공통 그림 (장신구 · 칙령) ──
	"accessory": [
		"", "",
		"...O........O",
		"...O........O",
		"....O......O",
		".....O....O",
		"......OOOO",
		".....OPPPPO",
		".....OPePPO",
		".....OPPPpO",
		"......OppO",
		".......OO",
	],
	"edict": [
		"", "", "",
		"..WyyyyyyyyyW",
		"..wyyyyyyyyyw",
		"...yyyyyyyyy",
		"...ynnnnnny",
		"...yyyyyyyyRR",
		"...ynnnnnnyRkR",
		"...yyyyyyyyRRR",
		"...yyyyyyyy.R",
		"..WyyyyyyyyyW",
		"..wwwwwwwwwww",
	],
}

## 병 모양 (id → [모양, 액체, 빛, 덧그림]). 모양: small 작고 둥근 · medium 크고 둥근 · flask 목이 긴 병
const BOTTLES: Dictionary = {
	"potion_small": ["small", "R", "k", ""],
	"potion_medium": ["medium", "R", "k", ""],
	"thick_blood": ["flask", "c", "r", ""],
	"rose_potion": ["flask", "k", "b", "rose"],
	"witch_heal": ["flask", "G", "L", ""],
	"marta_flask": ["flask", "w", "W", ""],
	"fire_flask": ["flask", "f", "O", "flame"],
	"poison_flask": ["flask", "p", "P", "bubble"],
	"holy_water": ["flask", "U", "b", "cross"],
	"silver_antidote": ["flask", "m", "M", ""],
	"stimulant": ["flask", "O", "e", ""],
}
## 병 모양: 줄마다 [종류, 너비]. c = 마개 · n = 유리 목 · b = 액체 몸통
const SHAPES: Dictionary = {
	"small": [["", 0], ["", 0], ["", 0], ["", 0], ["c", 2], ["n", 2], ["b", 4], ["b", 6], ["b", 8], ["b", 8], ["b", 8], ["b", 6], ["b", 4]],
	"medium": [["", 0], ["c", 2], ["c", 2], ["n", 2], ["n", 4], ["b", 6], ["b", 8], ["b", 10], ["b", 10], ["b", 10], ["b", 10], ["b", 8], ["b", 6]],
	"flask": [["", 0], ["c", 2], ["n", 2], ["n", 2], ["n", 2], ["b", 4], ["b", 6], ["b", 8], ["b", 8], ["b", 8], ["b", 8], ["b", 8], ["b", 6]],
}


func _init() -> void:
	var made: int = 0
	for id: String in ICONS:
		_save(id, ICONS[id])
		made += 1
	for id: String in BOTTLES:
		_save(id, _bottle(BOTTLES[id]))
		made += 1
	print("아이콘 %d개" % made)
	quit()


## 병 글자 지도 만들기 (가운데 = 7과 8 사이)
func _bottle(spec: Array) -> Array:
	var rows: Array = []
	var shape: Array = SHAPES[spec[0]]
	var liquid: String = spec[1]
	var shine: String = spec[2]
	var body_row: int = 0
	for entry: Array in shape:
		var width: int = entry[1]
		var line: Array = []
		line.resize(16)
		line.fill(".")
		var start: int = 8 - width / 2
		for x in width:
			match String(entry[0]):
				"c":
					line[start + x] = "w"
				"n":
					line[start + x] = "U"
				"b":
					line[start + x] = shine if (x == 1 and body_row >= 1 and body_row <= 3) else liquid
		if String(entry[0]) == "b":
			body_row += 1
		rows.append("".join(line))
	match String(spec[3]):
		"cross":
			rows[8] = _put(rows[8], 7, "OO")
			rows[9] = _put(rows[9], 6, "OOOO")
			rows[10] = _put(rows[10], 7, "OO")
		"rose":
			rows[9] = _put(rows[9], 7, "RR")
			rows[10] = _put(rows[10], 7, "rR")
		"flame":
			rows[0] = _put(rows[0], 7, "fO")
		"bubble":
			rows[8] = _put(rows[8], 9, "P")
			rows[10] = _put(rows[10], 6, "P")
	return rows


func _put(row: String, at: int, text: String) -> String:
	return row.substr(0, at) + text + row.substr(at + text.length())


func _save(id: String, art: Array) -> void:
	var rows: Array[String] = []
	for i in 16:
		var row: String = String(art[i]) if i < art.size() else ""
		rows.append((row + "................").substr(0, 16))
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var ch: String = rows[y][x]
			if PAL.has(ch):
				img.set_pixel(x, y, PAL[ch])
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x >= 0 and n.x < 16 and n.y >= 0 and n.y < 16 and PAL.has(rows[n.y][n.x]):
					img.set_pixel(x, y, OUTLINE)
					break
	var path: String = ProjectSettings.globalize_path(OUT % id)
	if img.save_png(path) != OK:
		push_error("저장 실패: " + path)
