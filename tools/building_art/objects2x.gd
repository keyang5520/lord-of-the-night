extends SceneTree
## 영지 나무 · 바위 2배 해상도 (C-178: 건물 · 영지민이 2배라 나무 · 바위도 2배로, 2026-12-21).
## 둥근 나무 44×64 · 뾰족한 나무 44×64 · 바위 32×28. 칸 16px 그대로라 그림이 칸 2×2쯤을 덮음 → 지도에선 2칸마다 하나만 그림.
## godot --headless --path . --script res://tools/building_art/objects2x.gd -- <td/objects 폴더>

var P: GDScript

const LEAF := [Color("b4e86a"), Color("86cc4a"), Color("5fa938"), Color("427f2a"), Color("2c5a20")]
const PINE := [Color("7fcd72"), Color("55a95a"), Color("3a8648"), Color("276638"), Color("1b4a2a")]
const TRUNK := [Color("c48a50"), Color("9c6338"), Color("744627"), Color("52301b")]
const STONE := [Color("e2d9c6"), Color("bdb29e"), Color("968b79"), Color("6f665a"), Color("50493f")]
const MOSS := [Color("8fc456"), Color("5f9a3a")]
const SHADOW := Color(0.12, 0.22, 0.08, 0.35)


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


## 나뭇잎 덩어리: 공 여러 개 → 빛(왼쪽 위)에 따라 4단 음영 + 잎 무늬(작은 반달) + 반짝이
func canopy(p, balls: Array, pal: Array, seed: int) -> void:
	var mask := {}
	for y in p.H:
		for x in p.W:
			for b in balls:
				if inside(b[0], b[1], b[2], b[3], x, y):
					mask[Vector2i(x, y)] = true
					break
	# 공마다 빛 방향으로 밀린 밝은 부분
	for cell in mask:
		var x: int = cell.x
		var y: int = cell.y
		var lvl: int = 3
		for b in balls:
			if inside(b[0] - b[2] * 0.18, b[1] - b[3] * 0.22, b[2] * 0.86, b[3] * 0.86, x, y):
				lvl = mini(lvl, 2)
			if inside(b[0] - b[2] * 0.3, b[1] - b[3] * 0.38, b[2] * 0.6, b[3] * 0.58, x, y):
				lvl = mini(lvl, 1)
			if inside(b[0] - b[2] * 0.38, b[1] - b[3] * 0.48, b[2] * 0.3, b[3] * 0.28, x, y):
				lvl = 0
		p.img.set_pixel(x, y, pal[lvl + 1] if lvl < 3 else pal[4] if not mask.has(cell + Vector2i(0, 2)) else pal[3])
	# 잎 무늬: 작은 반달 (위는 밝게, 아래 테두리는 어둡게) 를 고르게 흩음
	for k in 90:
		var s: int = hsh(seed, k, 71)
		var x: int = 2 + s % (p.W - 4)
		var y: int = 2 + (s >> 7) % (p.H - 4)
		var c: Vector2i = Vector2i(x, y)
		if not (mask.has(c) and mask.has(c + Vector2i(2, 1)) and mask.has(c + Vector2i(-2, 1))):
			continue
		var base: Color = p.img.get_pixel(x, y)
		var i: int = pal.find(base)
		if i < 0:
			continue
		var dark: Color = pal[mini(i + 1, 4)]
		p.img.set_pixel(x - 2, y, dark); p.img.set_pixel(x + 2, y, dark)
		p.img.set_pixel(x - 1, y + 1, dark); p.img.set_pixel(x, y + 1, dark); p.img.set_pixel(x + 1, y + 1, dark)
		if i > 1:
			p.img.set_pixel(x, y - 1, pal[i - 1])
			p.img.set_pixel(x - 1, y, pal[i - 1])
	# 반짝이 (가장 밝은 곳에 점)
	for k in 14:
		var s: int = hsh(seed, k, 93)
		var c := Vector2i(2 + s % (p.W - 4), 2 + (s >> 7) % (p.H - 4))
		if mask.has(c) and p.img.get_pixel(c.x, c.y) == pal[1]:
			p.img.set_pixel(c.x, c.y, pal[0])
			if mask.has(c + Vector2i(1, 0)):
				p.img.set_pixel(c.x + 1, c.y, pal[0])
	# 가장자리 들쭉날쭉 (잎이 삐져나옴)
	var src: Image = p.img.duplicate()
	for cell in mask:
		var s: int = hsh(cell.x, cell.y, seed + 300) % 9
		var up: Vector2i = cell + Vector2i(0, -1)
		if s == 0 and not mask.has(up) and up.y >= 0:
			p.img.set_pixel(up.x, up.y, src.get_pixel(cell.x, cell.y))
		var side: Vector2i = cell + Vector2i(-1 if s == 1 else 1, 0)
		if s <= 2 and s >= 1 and not mask.has(side) and side.x >= 0 and side.x < p.W:
			p.img.set_pixel(side.x, side.y, src.get_pixel(cell.x, cell.y))


func bark(p, x0: int, y0: int, w: int, h: int) -> void:
	for y in range(y0, y0 + h):
		for x in range(x0, x0 + w):
			var t: float = float(x - x0) / float(w - 1)
			var c: Color = TRUNK[0] if t < 0.25 else TRUNK[1] if t < 0.7 else TRUNK[2]
			if (x - x0) % 3 == 2 and hsh(x, y / 3, 12) % 3 != 0:
				c = TRUNK[2] if t < 0.7 else TRUNK[3]
			p.img.set_pixel(x, y, c)


## 둥근 나무 44×64
func tree_round(seed: int) -> Image:
	var p = P.new(44, 64, 1)
	bark(p, 18, 38, 9, 20)
	# 뿌리
	for r in [[14, 56, 5], [26, 56, 5], [17, 54, 3], [24, 54, 3]]:
		for x in range(r[0], r[0] + r[2]):
			p.img.set_pixel(x, r[1], TRUNK[2]); p.img.set_pixel(x, r[1] + 1, TRUNK[3])
	p.n_rect(16, 55, 13, 2, TRUNK[2])
	p.n_rect(15, 57, 15, 1, TRUNK[3])
	# 옹이
	p.img.set_pixel(21, 46, TRUNK[3]); p.img.set_pixel(22, 46, TRUNK[3]); p.img.set_pixel(21, 47, TRUNK[2])
	canopy(p, [[22, 22, 17, 15], [10, 28, 8, 8], [34, 28, 8, 8], [15, 13, 10, 9], [29, 13, 10, 9], [22, 34, 13, 7], [22, 8, 9, 7]], LEAF, seed)
	# 잎 아래 줄기에 그림자
	for x in range(18, 27):
		for y in range(38, 44):
			if p.img.get_pixel(x, y) in TRUNK:
				p.img.set_pixel(x, y, TRUNK[3] if y < 41 else TRUNK[2])
	# 열매 몇 개
	for q in [Vector2i(12, 24), Vector2i(31, 19), Vector2i(26, 31), Vector2i(17, 15)]:
		p.img.set_pixel(q.x, q.y, Color("e8513f")); p.img.set_pixel(q.x + 1, q.y, Color("b83430"))
		p.img.set_pixel(q.x, q.y - 1, Color("ff9a7c"))
	p.outline()
	shadow(p, 22.5, 59, 16, 4)
	return p.img


## 뾰족한 나무 44×64
func tree_pine(seed: int) -> Image:
	var p = P.new(44, 64, 1)
	bark(p, 19, 48, 7, 10)
	p.n_rect(17, 57, 11, 1, TRUNK[3])
	var tiers: Array = [[30, 54, 21], [17, 42, 16], [5, 29, 11]]
	for t in tiers:
		var ay: int = t[0]
		var by: int = t[1]
		var hw: int = t[2]
		for y in range(ay, by + 1):
			var f: float = float(y - ay) / float(by - ay)
			var half: float = 2.0 + f * (hw - 2.0)
			# 아래 가장자리는 물결 (가지 끝)
			if y >= by - 2:
				half -= float((y - (by - 2)))
			for x in range(int(22 - half), int(22 + half) + 1):
				var u: float = (x + 0.5 - 22.0) / half
				var lvl: int = 2
				if u < -0.55:
					lvl = 1
				if u < -0.82 or (u < -0.3 and y - ay < 4):
					lvl = 0
				if u > 0.35:
					lvl = 3
				if u > 0.75 or y >= by - 1:
					lvl = 4
				p.img.set_pixel(x, y, PINE[lvl])
		# 가지 결: 층 안에 아래로 처진 짧은 금
		for k in 7:
			var s: int = hsh(seed, k + ay, 55)
			var x: int = 22 - hw / 2 + s % maxi(hw, 1)
			var y: int = ay + 5 + (s >> 6) % maxi(by - ay - 7, 1)
			var c: Color = p.img.get_pixel(x, y)
			var i: int = PINE.find(c)
			if i >= 1 and i <= 3:
				var d: Color = PINE[i + 1]
				p.img.set_pixel(x, y, d); p.img.set_pixel(x - 1, y - 1, d); p.img.set_pixel(x + 1, y - 1, d)
				if p.img.get_pixel(x - 2, y - 2).a > 0:
					p.img.set_pixel(x - 2, y - 2, d)
		# 층 밑 물결 톱니
		for x in range(22 - hw, 22 + hw + 1):
			if (x + hw) % 4 == 0 and p.img.get_pixel(x, by - 2).a > 0:
				p.img.set_pixel(x, by - 1, PINE[3])
				p.img.set_pixel(x, by, PINE[4])
	p.img.set_pixel(22, 4, PINE[0]); p.img.set_pixel(22, 3, PINE[0])
	p.outline()
	shadow(p, 22.5, 59, 15, 3.5)
	return p.img


## 바위 32×28
func rock() -> Image:
	var p = P.new(32, 28, 1)
	var big := [16.0, 15.0, 13.0, 10.0]
	var mask := {}
	for y in p.H:
		for x in p.W:
			if inside(big[0], big[1], big[2], big[3], x, y) or inside(25.5, 21, 5, 4, x, y):
				mask[Vector2i(x, y)] = true
	for c in mask:
		var x: int = c.x
		var y: int = c.y
		var lvl: int = 2
		if inside(13, 11, 9, 6.5, x, y):
			lvl = 1
		if inside(11, 9, 5, 3.5, x, y):
			lvl = 0
		if x + y * 0.6 > 32 or y > 21:
			lvl = 3
		if y > 23 or (x > 26 and y > 15):
			lvl = 4
		if inside(25.5, 21, 5, 4, x, y):
			lvl = 2 if inside(24.5, 20, 3, 2.2, x, y) else 3
		p.img.set_pixel(x, y, STONE[lvl])
	# 금 (갈라진 면)
	for q in [Vector2i(18, 8), Vector2i(19, 9), Vector2i(19, 10), Vector2i(20, 11), Vector2i(20, 12), Vector2i(21, 13), Vector2i(8, 15), Vector2i(9, 16), Vector2i(10, 16), Vector2i(11, 17)]:
		p.img.set_pixel(q.x, q.y, STONE[4])
		p.img.set_pixel(q.x - 1, q.y, STONE[3])
	# 이끼
	for q in [Vector2i(9, 6), Vector2i(10, 6), Vector2i(11, 5), Vector2i(12, 5), Vector2i(13, 5), Vector2i(14, 6), Vector2i(8, 7), Vector2i(15, 6)]:
		if mask.has(q):
			p.img.set_pixel(q.x, q.y, MOSS[0])
			if mask.has(q + Vector2i(0, 1)):
				p.img.set_pixel(q.x, q.y + 1, MOSS[1])
	# 반짝이 점
	for q in [Vector2i(10, 9), Vector2i(14, 10), Vector2i(23, 19)]:
		p.img.set_pixel(q.x, q.y, Color("f4eedf"))
	# 아래 풀포기
	for q in [Vector2i(4, 22), Vector2i(5, 21), Vector2i(29, 25), Vector2i(30, 24)]:
		p.img.set_pixel(q.x, q.y, MOSS[0]); p.img.set_pixel(q.x, q.y + 1, MOSS[1])
	p.outline()
	shadow(p, 16, 25.5, 14, 2.5)
	return p.img
