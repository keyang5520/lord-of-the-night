extends SceneTree
## 영지민 도트 샘플 (16×24, 큰 머리 · 색 있는 테두리 · 왼쪽 위 빛). 시험 그림, 게임 파일과 무관.
## godot --headless --path . --script res://art/source/stardew_style/people.gd

const OUTDIR := "res://art/source/stardew_style/people/"

const BODY := [
	"................",
	"................",
	"................",
	"....KKKKKKKK....",
	"...KKKKKKKKKK...",
	"...KKKKKKKKKK...",
	"...KKKKKKKKKk...",
	"...KKEKKKKEKk...",
	"...KKEKKKKEKk...",
	"...KMKKKKKKMk...",
	"....KKKmKKKk....",
	".....kkkkkk.....",
	"....CCCCCCCc....",
	"...CCCCCCCCcc...",
	"..CCCCCCCCCCcc..",
	"..CCcCCCCCCcCc..",
	"..CCcCCCCCCcCc..",
	"..KKCAAAAAAckK..",
]
const PANTS := [
	"....PPPPPPpp....",
	"....PPP..Ppp....",
	"....PPP..Ppp....",
	"....Ppp..Ppp....",
	"...BBBB..BBBB...",
	"................",
]
const SKIRT := [
	"...CCCCCCCCcc...",
	"...CCCCCCCCcc...",
	"..CCCCCCCCCCcc..",
	"..cccccccccccc..",
	"....BBB..BBB....",
	"................",
]
const APRON := {13: "......WW........", 14: ".....WWWW.......", 15: ".....WWWWw......", 16: ".....WWWWw......", 17: ".....WWWWw......", 18: ".....WWWWw......", 19: ".....WWWWw......"}

const HAIR := {
	"short": [
		"................",
		".....hHHHHh.....",
		"...hHHlHHHHHh...",
		"..hHHllHHHHHHh..",
		"..HHlHHHHHHHHh..",
		"..HHHH.HHH.HHh..",
		"..HH........Hh..",
		"..H.........h...",
	],
	"long": [
		"................",
		".....hHHHHh.....",
		"...hHlHHHHHHh...",
		"..hHllHHHHHHHh..",
		"..HlHHHHHHHHHh..",
		"..HHH.HHHH.HHh..",
		"..HH........Hh..",
		"..HH........Hh..",
		"..HH........Hh..",
		"..HH........hh..",
		"..HH........hh..",
		"..Hh........hh..",
		"..Hh........hh..",
		"..hh........hh..",
		"..hh.........h..",
	],
	"bun": [
		"......hHHh......",
		".....hHlHHh.....",
		"....hHHHHHHh....",
		"...hHlHHHHHHh...",
		"..hHlHHHHHHHHh..",
		"..HHHHH.HHHHHh..",
		"..HH........Hh..",
		"...H........h...",
	],
	"bald": [
		"................",
		"................",
		"................",
		".....S..........",
		"....SS..........",
		"..HH........HH..",
		"..HH.h....h.HH..",
		"..HH........HH..",
		"..H..........h..",
		"...HHHHHHHHHh...",
		"...hHHHHHHHHh...",
		"....hHHHHHHh....",
		".....hHHHHh.....",
	],
	"spiky": [
		"...H..H..H......",
		"...HH.HH.HH.H...",
		"..hHHlHHHHHHHh..",
		"..hHllHHHHHHHh..",
		"..HHlHHHHHHHHh..",
		"..HH.HH.HH.HHh..",
		"..H..........h..",
	],
	"bob": [
		"................",
		".....hHHHHh.....",
		"...hHlHHHHHHh...",
		"..hHllHHHHHHHh..",
		"..HlHHHHHHHHHh..",
		"..HHHHHHHHHHHh..",
		"..HH........Hh..",
		"..HH........Hh..",
		"..HH........Hh..",
		"..HH........hh..",
		"..hh........hh..",
	],
	"scarf": [
		"................",
		"....tTTTTTt.....",
		"...tTTTTTTTt....",
		"..tTTTTTTTTTt...",
		"..TTTTTTTTTTt...",
		"..TTHHHHHHHTt...",
		"..TT........Tt..",
		"..T..........t..",
		".............t..",
		"...........tTt..",
		"............tt..",
	],
	"hat": [
		"................",
		".....yYYYYy.....",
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
		"K": k, "k": k.darkened(0.18), "S": k.lightened(0.35), "M": k.lerp(Color("ff7a7a"), 0.35), "m": k.darkened(0.35),
		"E": Color("2a1d24"), "H": h, "h": h.darkened(0.28), "l": h.lightened(0.28),
		"C": c, "c": c.darkened(0.25), "A": Color(accent), "P": p, "p": p.darkened(0.25), "B": Color(boots),
		"W": Color("fbf3e0"), "w": Color("d9cbb0"),
		"Y": Color("f2cf6e"), "y": Color("c9a046"), "R": Color("c84a3a"), "T": Color("d6503f"), "t": Color("a33433"),
	}
	d.merge(extra, true)
	return d


func draw(rows: Array, y0: int, img: Image, colors: Dictionary) -> void:
	for j in rows.size():
		var r: String = rows[j]
		for i in r.length():
			var ch: String = r[i]
			if ch == ".":
				continue
			img.set_pixel(i, y0 + j, colors[ch])


func person(hair: String, skirt: bool, apron: bool, colors: Dictionary) -> Image:
	var img := Image.create(16, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	draw(BODY, 0, img, colors)
	draw(SKIRT if skirt else PANTS, 18, img, colors)
	if apron:
		for y in APRON:
			draw([APRON[y]], y, img, colors)
	# 눈 반짝임: 눈 위 칸을 살짝 밝게 (윗눈꺼풀 대신 하이라이트 한 점)
	draw(HAIR[hair], 0, img, colors)
	img.set_pixel(5, 7, Color("4a3a46"))
	img.set_pixel(10, 7, Color("4a3a46"))
	return outlined(img)


func outlined(src: Image) -> Image:
	var img: Image = src.duplicate()
	var out := Color("3a2317")
	for y in 24:
		for x in 16:
			if src.get_pixel(x, y).a > 0.5:
				continue
			for d in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + d
				if q.x >= 0 and q.y >= 0 and q.x < 16 and q.y < 24 and src.get_pixel(q.x, q.y).a > 0.9:
					img.set_pixel(x, y, src.get_pixel(q.x, q.y).darkened(0.62).lerp(out, 0.55))
					break
	return img


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTDIR))
	var list: Array = [
		["farmer", person("hat", false, false, pal("f6c9a0", "7a4a2a", "6fae4a", "8a5a34", "5e3620", "4a2e20"))],
		["baker", person("bun", true, false, pal("f3c19a", "b0502c", "5a8fd0", "000000", "fbf3e0", "5e3a2a")) ],
		["elder", person("bald", false, false, pal("e8b48e", "e8e4dc", "9a6a3e", "4e4a5a", "3a2a20", "3a2a20"))],
		["girl", person("bob", true, false, pal("f8d0aa", "2e2530", "d6503f", "000000", "fbf3e0", "6a3a3a"))],
		["boy", person("spiky", false, false, pal("f6c9a0", "f2c94a", "e88a3a", "4f6fa8", "6a4428", "4a2e20"))],
		["weaver", person("long", true, false, pal("f3c8a8", "5a3a5a", "9a6ac0", "000000", "f2cf6e", "4e3050"))],
		["herbwife", person("scarf", true, true, pal("b97a52", "3a2520", "4e9a5a", "000000", "6a4428", "4a2e20"))],
		["smith", person("short", false, true, pal("9a6040", "c8502c", "4f6fa8", "5a4a40", "3a2a20", "2e2420", {"W": Color("8a6a4a"), "w": Color("6a4e36")}))],
	]
	var big := Image.create(16 * 10 + 8 * 2, 24 + 6, false, Image.FORMAT_RGBA8)
	for e in list:
		(e[1] as Image).save_png(ProjectSettings.globalize_path(OUTDIR + e[0] + ".png"))
	# 비교 시트: 지금 2명 | 새 8명, 풀밭 위 6배
	var K := 6
	var olds: Array = ["servant", "servant2"]
	var cells: Array = []
	for o in olds:
		var im := Image.load_from_file(ProjectSettings.globalize_path("res://assets/pixel/characters/%s.png" % o))
		im.convert(Image.FORMAT_RGBA8)
		cells.append(im)
	cells.append(null)
	for e in list:
		cells.append(e[1])
	var cw: int = 20 * K
	var sheet := Image.create(cw * cells.size(), 30 * K, false, Image.FORMAT_RGBA8)
	sheet.fill(Color("78c244"))
	for i in cells.size():
		if cells[i] == null:
			sheet.fill_rect(Rect2i(i * cw + cw / 2 - K, 0, K * 2, 30 * K), Color("2a2a30"))
			continue
		var im: Image = (cells[i] as Image).duplicate()
		im.resize(16 * K, 24 * K, Image.INTERPOLATE_NEAREST)
		# 그림자
		for x in range(i * cw + 3 * K, i * cw + 17 * K):
			for y in range(27 * K, 28 * K + K / 2):
				sheet.set_pixel(x, y, sheet.get_pixel(x, y).darkened(0.18))
		sheet.blend_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i * cw + 2 * K, 4 * K))
	sheet.save_png(ProjectSettings.globalize_path("res://art/source/stardew_style/people_compare.png"))
	print("ok")
	quit()
