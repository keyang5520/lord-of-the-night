extends SceneTree
## 영지 나무 · 바위 2배 해상도 (C-178: 건물 · 영지민이 2배라 나무 · 바위도 2배로, 2026-12-21).
## 둥근 나무 44×64 · 뾰족한 나무 44×64 · 바위 32×28. 칸 16px 그대로라 그림이 칸 2×2쯤을 덮음 → 지도에선 2칸마다 하나만 그림.
## godot --headless --path . --script res://tools/building_art/objects2x.gd -- <td/objects 폴더>

var P: GDScript

const LEAF := [Color("7ad05c"), Color("46a852"), Color("2f864c"), Color("1f6148"), Color("174a40")]
const PINE := [Color("4fae62"), Color("2f8a56"), Color("226e50"), Color("1a5448"), Color("143f3c")]
const TRUNK := [Color("95583b"), Color("7a4632"), Color("5a2c28"), Color("44222a")]
const STONE := [Color("cbc4d8"), Color("a29bb4"), Color("7d7692"), Color("5d5670"), Color("3a3148")]
const SHADOW := Color(0.08, 0.12, 0.2, 0.35)


func _init() -> void:
	P = load(get_script().resource_path.get_base_dir() + "/paint.gd")
	var dir: String = OS.get_cmdline_user_args()[0]
	var out: Dictionary = {"tree": tree_round(3), "tree2": tree_pine(5), "rock": rock()}
	for k in out:
		var im: Image = out[k]
		im.save_png(dir + "/" + k + ".png")
		print(k, " ", im.get_width(), "x", im.get_height())
	quit()


func hsh(x: int, y: int, s: int = 0) -> int:
	return P.hsh(x, y, s)


func inside(cx: float, cy: float, rx: float, ry: float, x: int, y: int) -> bool:
	var dx: float = (x + 0.5 - cx) / rx
	var dy: float = (y + 0.5 - cy) / ry
	return dx * dx + dy * dy <= 1.0


## 바닥 그림자 (테두리 뒤에 찍음)
func shadow(p, cx: float, cy: float, rx: float, ry: float) -> void:
	for y in p.H:
		for x in p.W:
			if inside(cx, cy, rx, ry, x, y) and p.img.get_pixel(x, y).a == 0.0:
				p.img.set_pixel(x, y, SHADOW)


## 나뭇잎 덩어리: 공 여러 개, 공마다 4단 (잔무늬 없이 큰 덩어리)
func canopy(p, balls: Array, pal: Array) -> void:
	for b in balls:   # 뒤 → 앞 순서. 공 사이는 어두운 선으로 갈라짐
		for y in p.H:
			for x in p.W:
				if not inside(b[0], b[1], b[2], b[3], x, y):
					continue
				var lvl: int = 4
				if inside(b[0] - 0.5, b[1] - 1.5, b[2] - 0.8, b[3] - 1.4, x, y):
					lvl = 3
				if inside(b[0] - b[2] * 0.08, b[1] - b[3] * 0.18, b[2] * 0.84, b[3] * 0.76, x, y):
					lvl = 2
				if inside(b[0] - b[2] * 0.2, b[1] - b[3] * 0.34, b[2] * 0.6, b[3] * 0.5, x, y):
					lvl = 1
				if inside(b[0] - b[2] * 0.34, b[1] - b[3] * 0.52, b[2] * 0.26, b[3] * 0.18, x, y):
					lvl = 0
				p.img.set_pixel(x, y, pal[lvl])


func bark(p, x0: int, y0: int, w: int, h: int) -> void:
	p.n_rect(x0, y0, w, h, TRUNK[1]); p.n_rect(x0, y0, 2, h, TRUNK[0]); p.n_rect(x0 + w - 3, y0, 3, h, TRUNK[2])
	p.n_rect(x0, y0, w, 4, TRUNK[3])


## 둥근 나무 44×64
func tree_round(_seed: int) -> Image:
	var p = P.new(44, 64, 1)
	bark(p, 18, 42, 9, 16)
	p.n_rect(15, 55, 4, 3, TRUNK[1]); p.n_rect(26, 55, 4, 3, TRUNK[2]); p.n_rect(15, 57, 15, 1, TRUNK[3])
	canopy(p, [[22, 14, 13, 12], [11, 26, 10, 10], [33, 26, 10, 10], [22, 33, 15, 12]], LEAF)
	for q in [Vector2i(12, 24), Vector2i(31, 29), Vector2i(24, 13), Vector2i(20, 36)]:   # 열매
		p.n_rect(q.x, q.y, 3, 3, Color("a82a3e")); p.n_rect(q.x, q.y, 2, 2, Color("f06a5c"))
	p.outline()
	shadow(p, 22.5, 59, 16, 4)
	return p.img


## 뾰족한 나무 44×64: 층 넷, 층마다 아래가 톱니
func tree_pine(_seed: int) -> Image:
	var p = P.new(44, 64, 1)
	bark(p, 18, 50, 8, 8)
	p.n_rect(16, 56, 12, 2, TRUNK[2])
	for t in [[34, 53, 19], [23, 43, 16], [12, 32, 13], [3, 21, 9]]:
		var ay: int = t[0]
		var by: int = t[1]
		var hw: int = t[2]
		for y in range(ay, by + 1):
			var half: float = 1.5 + float(y - ay) / float(by - ay) * (hw - 1.5)
			for x in range(int(ceil(22 - half)), int(22 + half) + 1):
				var tooth: int = (x + 60 - 22 + 2) % 5
				if y > by - 2 and (tooth == 0 or tooth == 4) and absi(x - 22) < hw - 1:
					continue
				var u: float = (x - 22.0) / half
				var lvl: int = 2
				if u < -0.45:
					lvl = 1
				elif u > 0.4:
					lvl = 3
				if y >= by - 3:
					lvl = mini(lvl + 1, 4)
				elif u < -0.3 and u > -0.75 and y > ay + 5 and y < by - 6:
					lvl = 0
				p.img.set_pixel(x, y, PINE[lvl])
	p.outline()
	shadow(p, 22.5, 59, 15, 3.5)
	return p.img


## 바위 32×28: 각진 큰 면 셋
func rock() -> Image:
	var p = P.new(32, 28, 1)
	p.n_poly([Vector2(3, 24), Vector2(3, 14), Vector2(8, 6), Vector2(18, 3), Vector2(26, 9), Vector2(29, 17), Vector2(29, 24)], STONE[2])
	p.n_poly([Vector2(3, 15), Vector2(8, 6), Vector2(18, 3), Vector2(24, 8), Vector2(17, 13), Vector2(8, 15)], STONE[1])
	p.n_poly([Vector2(8, 8), Vector2(17, 4), Vector2(20, 7), Vector2(12, 11)], STONE[0])
	p.n_poly([Vector2(17, 13), Vector2(24, 8), Vector2(29, 17), Vector2(29, 24), Vector2(20, 24)], STONE[3])
	p.n_rect(3, 22, 27, 2, STONE[4].lerp(STONE[3], 0.4))
	p.n_line(11, 16, 13, 20, STONE[4])
	p.n_rect(4, 13, 5, 2, LEAF[2]); p.n_rect(5, 12, 3, 1, LEAF[1])
	p.outline()
	shadow(p, 16, 25, 14, 2.5)
	return p.img
