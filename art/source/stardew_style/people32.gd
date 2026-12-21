extends SceneTree
## 영지민 도트 샘플 16×32 (머리 약 12px · 색 있는 테두리 · 왼쪽 위 빛). 시험 그림, 게임 파일과 무관.
## godot --headless --path . --script res://art/source/stardew_style/people32.gd

const OUTDIR := "res://art/source/stardew_style/people32/"
const W := 16
const H := 32

const HEAD := [
	"................",
	"................",
	"................",
	".....KKKKKK.....",
	"....KKKKKKKK....",
	"...KKKKKKKKKK...",
	"...KKKKKKKKKK...",
	"...KKKKKKKKKk...",
	"...KKKKKKKKKk...",
	"...KKeKKKKeKk...",
	"...KKEKKKKEKk...",
	"...KMKKKKKKMk...",
	"....KKKKmKKk....",
	".....kKKKKk.....",
	"......kkkk......",
]
const TORSO := [
	"....CCCCCCCc....",
	"...CCCCCCCCCc...",
	"..CCCCCCCCCCcc..",
	"..CCcCCCCCCcCc..",
	"..CCcCCCCCCcCc..",
	"..CCcCCCCCCcCc..",
	"..CCcCCCCCCcCc..",
	"..KkAAAAAAAAkK..",
	"....CCCCCCcc....",
]
const PANTS := [
	"....PPPPPPpp....",
	"....PPPP.Ppp....",
	"....PPP..Ppp....",
	"....PPP..Ppp....",
	"....PPp..Ppp....",
	"...BBBB..BBBB...",
	"...BBBb..BBBb...",
	"................",
]
const SKIRT := [
	"...CCCCCCCCcc...",
	"...CCCCCCCCcc...",
	"..CCCCCCCCCCcc..",
	"..cccccccccccc..",
	"....KK...Kk.....",
	"....BBB..BBB....",
	"....BBb..BBb....",
	"................",
]
const COLLAR := {15: ".....WWWWWw.....", 16: "......WWWw......"}
const APRON := {17: "......WWWw......", 18: ".....WWWWWw.....", 19: ".....WWWWWw.....", 20: ".....WWWWWw.....", 21: ".....WWWWWw.....", 23: ".....WWWWWw.....", 24: ".....WWWWWw.....", 25: ".....WWWWWw....."}
const VEST := {16: "...VV.....Vv....", 17: "..VVV.....Vvv...", 18: "..VVV.....Vvv...", 19: "..VVV.....Vvv...", 20: "..VVV.....Vvv...", 21: "..VVV.....Vvv..."}

const HAIR := {
	"short": [
		"................",
		".....hHHHHh.....",
		"....hHlHHHHh....",
		"...hHllHHHHHh...",
		"..hHHlHHHHHHHh..",
		"..HHlHHHHHHHHh..",
		"..HHHHHHHHHHHh..",
		"..HHH.HHHH.HHh..",
		"..HH........Hh..",
		"..H.........h...",
		"..H.........h...",
	],
	"long": [
		"................",
		".....hHHHHh.....",
		"....hHlHHHHh....",
		"...hHllHHHHHh...",
		"..hHHlHHHHHHHh..",
		"..HHlHHHHHHHHh..",
		"..HlHHHHHHHHHh..",
		"..HHH.HHHH.HHh..",
		"..HH........Hh..",
		"..HH........Hh..",
		"..HH........Hh..",
		"..HH........hh..",
		"..HH........hh..",
		"..Hh........hh..",
		"..Hh........hh..",
		"..Hh........hh..",
		"..hh........hh..",
		"..hh........hh..",
		"..hh.........h..",
		"..h..........h..",
	],
	"bun": [
		"......hHHh......",
		".....hHlHHh.....",
		"......hHHh......",
		"....hHHHHHHh....",
		"...hHlHHHHHHh...",
		"..hHllHHHHHHHh..",
		"..HHlHHHHHHHHh..",
		"..HHHHH.HHHHHh..",
		"..HH........Hh..",
		"...H........h...",
		"...H........h...",
	],
	"bald": [
		"................",
		"................",
		"................",
		"................",
		"....SS..........",
		"...SS...........",
		"..HH........HH..",
		"..HH........HH..",
		"..HHhh....hhHH..",
		"..HH........HH..",
		"..H..........h..",
		"...HH.....HHh...",
		"...HHHHHHHHHh...",
		"...hHHHHHHHHh...",
		"....hHHHHHHh....",
		".....hHHHHh.....",
		"......hHh.......",
	],
	"spiky": [
		"...H...H...H....",
		"...HH.HHh.HH.H..",
		"..hHHHHHHHHHHh..",
		"..hHlHHHHHHHHh..",
		"..hHllHHHHHHHh..",
		"..HHlHHHHHHHHh..",
		"..HHHHHHHHHHHh..",
		"..HH.HH.HH.HHh..",
		"..H..........h..",
		"..H..........h..",
	],
	"bob": [
		"................",
		".....hHHHHh.....",
		"....hHlHHHHh....",
		"...hHllHHHHHh...",
		"..hHHlHHHHHHHh..",
		"..HHlHHHHHHHHh..",
		"..HHHHHHHHHHHh..",
		"..HHHHHHHHHHHh..",
		"..HH........Hh..",
		"..HH........Hh..",
		"..HH........Hh..",
		"..HH........hh..",
		"..hh........hh..",
		"..hh........hh..",
	],
	"pony": [
		"................",
		".....hHHHHh.....",
		"....hHlHHHHhH...",
		"...hHllHHHHHhHH.",
		"..hHHlHHHHHHHhHh",
		"..HHlHHHHHHHHhHh",
		"..HHHHHHHHHHHh.h",
		"..HHH.HHH.HHHh.h",
		"..HH........Hh.h",
		"..H.........h...",
	],
	"scarf": [
		"................",
		".....tTTTTt.....",
		"....tTTTTTTt....",
		"...tTTTTTTTTt...",
		"..tTTTTTTTTTTt..",
		"..TTTTTTTTTTTt..",
		"..TTTTTTTTTTTt..",
		"..TTHHHHHHHHTt..",
		"..TT........Tt..",
		"..TT........Tt..",
		"..T..........t..",
		".............tt.",
		"............tTt.",
		"............tt..",
	],
	"hat": [
		"................",
		"................",
		".....yYYYYy.....",
		"....yYYYYYYy....",
		"....yYYYYYYy....",
		"....RRRRRRRR....",
		".yYYYYYYYYYYYYy.",
		"..yyyyyyyyyyyy..",
		"..HH........Hh..",
		"..H..........h..",
	],
}


func pal(skin: String, hair: String, cloth: String, pants: String, accent: String, boots: String, extra: Dictionary = {}) -> Dictionary:
	var k := Color(skin)
	var h := Color(hair)
	var c := Color(cloth)
	var p := Color(pants)
	var d: Dictionary = {
		"K": k, "k": k.darkened(0.18), "S": k.lightened(0.35), "M": k.lerp(Color("ff7a7a"), 0.35), "m": k.darkened(0.3),
		"E": Color("2a1d24"), "e": Color("4a3a52"), "H": h, "h": h.darkened(0.28), "l": h.lightened(0.3),
		"C": c, "c": c.darkened(0.25), "A": Color(accent), "P": p, "p": p.darkened(0.25), "B": Color(boots), "b": Color(boots).darkened(0.3),
		"W": Color("fbf3e0"), "w": Color("d9cbb0"), "V": Color("6a4428"), "v": Color("4e301c"),
		"Y": Color("f2cf6e"), "y": Color("c9a046"), "R": Color("c84a3a"), "T": Color("d6503f"), "t": Color("a33433"),
	}
	d.merge(extra, true)
	return d


func draw(rows: Array, y0: int, img: Image, colors: Dictionary) -> void:
	for j in rows.size():
		var r: String = rows[j]
		for i in r.length():
			if r[i] == ".":
				continue
			img.set_pixel(i, y0 + j, colors[r[i]])


func overlay(d: Dictionary, img: Image, colors: Dictionary) -> void:
	for y in d:
		draw([d[y]], y, img, colors)


func person(hair: String, skirt: bool, extras: Array, colors: Dictionary) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	draw(HEAD, 0, img, colors)
	draw(TORSO, 15, img, colors)
	draw(SKIRT if skirt else PANTS, 24, img, colors)
	for e in extras:
		overlay(e, img, colors)
	draw(HAIR[hair], 0, img, colors)
	return outlined(img)


func outlined(src: Image) -> Image:
	var img: Image = src.duplicate()
	var out := Color("3a2317")
	for y in H:
		for x in W:
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < W and q.y < H and src.get_pixel(q.x, q.y).a > 0.9:
					img.set_pixel(x, y, src.get_pixel(q.x, q.y).darkened(0.62).lerp(out, 0.55))
					break
	return img


func L(p: String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path(p))
	im.convert(Image.FORMAT_RGBA8)
	return im


func up(im: Image, k: int) -> Image:
	var r: Image = im.duplicate()
	r.resize(im.get_width() * k, im.get_height() * k, Image.INTERPOLATE_NEAREST)
	return r


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTDIR))
	var list: Array = [
		["farmer", person("hat", false, [COLLAR], pal("f6c9a0", "7a4a2a", "6fae4a", "8a5a34", "5e3620", "4a2e20"))],
		["baker", person("bun", true, [APRON], pal("f3c19a", "b0502c", "5a8fd0", "000000", "fbf3e0", "5e3a2a"))],
		["elder", person("bald", false, [VEST], pal("e8b48e", "e8e4dc", "cfc6b0", "4e4a5a", "3a2a20", "3a2a20"))],
		["girl", person("bob", true, [COLLAR], pal("f8d0aa", "2e2530", "d6503f", "000000", "fbf3e0", "6a3a3a"))],
		["boy", person("spiky", false, [], pal("f6c9a0", "f2c94a", "e88a3a", "4f6fa8", "6a4428", "4a2e20"))],
		["weaver", person("long", true, [COLLAR], pal("f3c8a8", "5a3a5a", "9a6ac0", "000000", "f2cf6e", "4e3050"))],
		["herbwife", person("scarf", true, [APRON], pal("b97a52", "3a2520", "4e9a5a", "000000", "6a4428", "4a2e20"))],
		["smith", person("short", false, [APRON], pal("9a6040", "c8502c", "4f6fa8", "5a4a40", "3a2a20", "2e2420", {"W": Color("8a6a4a"), "w": Color("6a4e36")}))],
		["maid", person("pony", true, [APRON, COLLAR], pal("f8d6b4", "d98a3a", "3d3a4a", "000000", "fbf3e0", "2e2420"))],
		["guard", person("short", false, [VEST], pal("d9a07a", "4a3a30", "a33433", "4e4a5a", "c9a046", "3a2a20", {"V": Color("a29eaa"), "v": Color("78737f")}))],
	]
	for e in list:
		(e[1] as Image).save_png(ProjectSettings.globalize_path(OUTDIR + e[0] + ".png"))
	var K := 5
	# ① 사람 비교: 지금 16×24 둘 | 새 16×32 열 (같은 바닥 줄)
	var cells: Array = [L("res://assets/pixel/characters/servant.png"), L("res://assets/pixel/characters/servant2.png"), null]
	for e in list:
		cells.append(e[1])
	var cw: int = 19 * K
	var sheet := Image.create(cw * cells.size(), 38 * K, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("78c244"))
	for i in cells.size():
		if cells[i] == null:
			sheet.fill_rect(Rect2i(i * cw + cw / 2 - K, 0, K * 2, 38 * K), Color("2a2a30"))
			continue
		var im: Image = up(cells[i], K)
		sheet.fill_rect(Rect2i(i * cw + 3 * K, 34 * K, 13 * K, K), Color("5aa636"))
		sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i * cw + (cw - im.get_width()) / 2, 35 * K - im.get_height()))
	sheet.save_png(ProjectSettings.globalize_path("res://art/source/stardew_style/people32_compare.png"))
	# ② 2배 건물 옆 (마을 한 장면 느낌): 오두막 2배 · 샘플 영주 집 · 상점 + 사람
	var nw := L("res://art/source/stardew_style/new_scene.png")
	var scene := Image.create(330, 140, false, Image.FORMAT_RGBA8)
	scene.fill(Color("78c244"))
	var base := 130
	var house: Image = up(L("res://assets/pixel/td/buildings/house.png"), 2)
	scene.blend_rect(house, Rect2i(Vector2i.ZERO, house.get_size()), Vector2i(4, base - house.get_height()))
	var manor: Image = nw.get_region(Rect2i(40, 16, 96, 88))
	scene.blend_rect(manor, Rect2i(Vector2i.ZERO, manor.get_size()), Vector2i(98, base - 88 + 2))
	var shop: Image = nw.get_region(Rect2i(222, 34, 64, 70))
	scene.blend_rect(shop, Rect2i(Vector2i.ZERO, shop.get_size()), Vector2i(222, base - 70 + 1))
	var spots: Array = [[70, 0], [82, 3], [140, 1], [190, 4], [206, 6], [290, 7], [305, 8], [52, 9]]
	for s in spots:
		var im: Image = list[s[1]][1]
		scene.blend_rect(im, Rect2i(0, 0, W, H), Vector2i(s[0], base + 2 - H))
	up(scene, 4).save_png(ProjectSettings.globalize_path("res://art/source/stardew_style/people32_scene.png"))
	print("ok")
	quit()
