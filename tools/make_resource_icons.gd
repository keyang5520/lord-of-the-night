## 자원 바 아이콘 (2026-12-08): 나무 · 돌 · 판자 · 벽돌 · 철 + 의심 · 피로 · 포만, 16×16 도트.
## 피 · 금화 · 음식은 이미 있음 (assets/pixel/icons/blood · gold · food). 실행:
##   Godot --headless --path . --script res://tools/make_resource_icons.gd
## → assets/pixel/icons/<id>.png (새 png는 --import 한 번)
extends SceneTree

const OUT: String = "res://assets/pixel/icons/%s.png"

## 글자 → 색 ("." = 투명)
const PALETTE: Dictionary = {
	"k": Color8(28, 20, 24),     # 테두리
	"b": Color8(120, 76, 40),    # 나무껍질
	"B": Color8(84, 52, 28),
	"r": Color8(222, 184, 126),  # 나이테
	"R": Color8(176, 132, 82),
	"s": Color8(150, 148, 156),  # 돌
	"S": Color8(108, 106, 116),
	"h": Color8(196, 194, 204),
	"p": Color8(214, 168, 104),  # 판자
	"P": Color8(170, 122, 66),
	"o": Color8(186, 84, 56),    # 벽돌
	"O": Color8(140, 56, 40),
	"m": Color8(214, 196, 170),  # 줄눈
	"i": Color8(140, 156, 176),  # 철
	"I": Color8(92, 104, 124),
	"w": Color8(230, 236, 244),
	"e": Color8(236, 228, 214),  # 눈 흰자
	"v": Color8(150, 70, 190),   # 눈동자 (의심 = 보라)
	"z": Color8(160, 190, 240),  # 잠
	"Z": Color8(110, 140, 210),
	"y": Color8(236, 214, 140),  # 달
	"Y": Color8(196, 168, 92),
	"c": Color8(150, 98, 60),    # 그릇
	"C": Color8(108, 66, 38),
	"f": Color8(240, 210, 140),  # 죽
	"t": Color8(220, 220, 230),  # 김
}

const ICONS: Dictionary = {
	"wood": [
		"................",
		"................",
		"...kkkkkkkkkk...",
		"..kbbbbbbbbbkrk.",
		"..kBBBBBBBBBkRrk",
		"..kbbbbbbbbbkrk.",
		"...kkkkkkkkkkk..",
		"................",
		".kkkkkkkkkk.....",
		"kbbbbbbbbbkrk...",
		"kBBBBBBBBBkRrk..",
		"kbbbbbbbbbkrk...",
		".kkkkkkkkkkk....",
		"................",
		"................",
		"................",
	],
	"stone": [
		"................",
		"................",
		"................",
		"......kkkk......",
		"....kkhhssk.....",
		"...khhssssskk...",
		"..khssssssSssk..",
		"..khssssSSsssk..",
		".khsssssssssSSk.",
		".ksssSssssssSSk.",
		".kssSSsssssSSSk.",
		".kSSSSSSSSSSSSk.",
		"..kkkkkkkkkkkk..",
		"................",
		"................",
		"................",
	],
	"plank": [
		"................",
		"................",
		"................",
		".kkkkkkkkkkkkkk.",
		".kppppPppppppPk.",
		".kPPPPPPPPPPPPk.",
		".kkkkkkkkkkkkkk.",
		".kpppppppPpppPk.",
		".kPPPPPPPPPPPPk.",
		".kkkkkkkkkkkkkk.",
		".kppPpppppppppk.",
		".kPPPPPPPPPPPPk.",
		".kkkkkkkkkkkkkk.",
		"................",
		"................",
		"................",
	],
	"brick": [
		"................",
		"................",
		"................",
		".kkkkkkkkkkkkkk.",
		".koooooomoooooOk",
		".kOOOOOOmOOOOOOk",
		".kmmmmmmmmmmmmmk",
		".kooomoooooomooOk",
		".kOOOmOOOOOOmOOk",
		".kmmmmmmmmmmmmmk",
		".koooooomoooooOk",
		".kOOOOOOmOOOOOOk",
		".kkkkkkkkkkkkkkk",
		"................",
		"................",
		"................",
	],
	"iron": [
		"................",
		"................",
		"................",
		"................",
		"....kkkkkkkk....",
		"...kwwiiiiiik...",
		"...kwiiiiiiik...",
		"..kiiiiiiiiiik..",
		"..kiiiiiiiiiik..",
		".kIIIIIIIIIIIIk.",
		".kIIIIIIIIIIIIk.",
		".kkkkkkkkkkkkkk.",
		"................",
		"................",
		"................",
		"................",
	],
	"suspicion": [
		"................",
		"................",
		"................",
		"................",
		".....kkkkkk.....",
		"...kkeeeeeekk...",
		"..keeeekkeeeek..",
		".keeeekvvkeeeek.",
		".keeeekvvkeeeek.",
		"..keeeekkeeeek..",
		"...kkeeeeeekk...",
		".....kkkkkk.....",
		"................",
		"................",
		"................",
		"................",
	],
	"fatigue": [
		"..........kkkk..",
		"..........kzzk..",
		"....kkkk...kk...",
		"...kyyyk..kzzk..",
		"..kyyyk...kkkk..",
		".kyyyk..........",
		".kyyk...........",
		"kyyyk...........",
		"kyyyk...........",
		"kyyyk.......k...",
		".kyyyk.....kk...",
		".kyyyykkkkkyk...",
		"..kYyyyyyyyk....",
		"...kkYYYYkk.....",
		".....kkkk.......",
		"................",
	],
	"satiety": [
		"................",
		"....t...t.......",
		".....t...t......",
		"....t...t.......",
		".....t...t......",
		"................",
		"..kkkkkkkkkkkk..",
		".kffffffffffffk.",
		".kccccccccccccCk",
		".kccccccccccccCk",
		"..kcccccccccCCk.",
		"...kcccccccCCk..",
		"....kkkkkkkkk...",
		"................",
		"................",
		"................",
	],
}


func _init() -> void:
	for id: String in ICONS:
		var rows: Array = ICONS[id]
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		for y in mini(rows.size(), 16):
			var row: String = rows[y]
			for x in mini(row.length(), 16):
				var ch: String = row[x]
				if PALETTE.has(ch):
					img.set_pixel(x, y, PALETTE[ch])
		var path: String = ProjectSettings.globalize_path(OUT % id)
		var err: int = img.save_png(path)
		print("%s → %s (%s)" % [id, path, "ok" if err == OK else "오류 %d" % err])
	quit()
