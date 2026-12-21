extends SceneTree
## 스타듀 느낌 영지 샘플 (시험 그림, 게임 파일과 무관).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://art/source/stardew_style/make_scene.gd
## 결과: art/source/stardew_style/ 의 new_scene.png · new_scene_x4.png · old_scene.png · compare_x3.png

const DIR := "res://art/source/stardew_style/"
const TS := 16
const MW := 22
const MH := 14

const G := [Color("a3dc5c"), Color("78c244"), Color("5aa636"), Color("418529"), Color("2f6620")]
const D := [Color("ecc088"), Color("d9a467"), Color("bb854d"), Color("926036")]
const SOIL := [Color("a76c3e"), Color("88542f"), Color("663c22")]
const WOOD := [Color("e0a062"), Color("bf7c43"), Color("955a30"), Color("6a3d21")]
const PLAS := [Color("fbf1da"), Color("eedcb6"), Color("d2b98f")]
const STONE := [Color("d3cab8"), Color("aca291"), Color("837a6c"), Color("5e564b")]
const PLUM := [Color("c4688c"), Color("a24b74"), Color("7d3459"), Color("57223f")]
const SLATE := [Color("7eaad2"), Color("5a87b4"), Color("41678f"), Color("2e4a6c")]
const THATCH := [Color("f6d777"), Color("dfb44f"), Color("b98d38"), Color("88672a")]
const WATER := [Color("b4ecf7"), Color("62bde3"), Color("4597cc"), Color("336fa6")]
const LEAF := [Color("a6e05e"), Color("6dbb40"), Color("4a962f"), Color("326e25")]
const PINE := [Color("6fbf68"), Color("479a50"), Color("2f7840"), Color("215632")]
const TRUNK := [Color("b77a44"), Color("8c5631"), Color("643b20")]
const GL := [Color("c9eefa"), Color("77a9d4"), Color("4c6fa3")]
const RED := [Color("f47c63"), Color("d6503f"), Color("a33433")]
const LAMP := [Color("fff4b8"), Color("ffd46a")]
const IRON := Color("3d3640")
const CREAM := Color("fdf6e2")
const GOLD := [Color("ffe27a"), Color("f0b43c")]
const SHADOW := Color(0.08, 0.2, 0.05, 0.3)
const SMOKE := Color(1, 1, 1, 0.5)

const GV := [Color("88cd4d"), Color("6cb43e")]
const TERRA := [Color("e08a5a"), Color("c0653f"), Color("8e452d")]

var tmap: Array = []


class Cv:
	const OUTC := Color("3a2317")
	var img: Image
	var w: int
	var h: int

	func _init(w_: int, h_: int) -> void:
		w = w_
		h = h_
		img = Image.create(w, h, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))

	func has(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < w and y < h and img.get_pixel(x, y).a > 0.0

	func get_c(x: int, y: int) -> Color:
		if x < 0 or y < 0 or x >= w or y >= h:
			return Color(0, 0, 0, 0)
		return img.get_pixel(x, y)

	func px(x: int, y: int, c: Color) -> void:
		if x < 0 or y < 0 or x >= w or y >= h:
			return
		if c.a < 1.0:
			var o: Color = img.get_pixel(x, y)
			img.set_pixel(x, y, o.blend(c) if o.a > 0.0 else c)
		else:
			img.set_pixel(x, y, c)

	func rect(x: int, y: int, rw: int, rh: int, c: Color) -> void:
		for j in rh:
			for i in rw:
				px(x + i, y + j, c)

	func hline(x: int, y: int, n: int, c: Color) -> void:
		rect(x, y, n, 1, c)

	func vline(x: int, y: int, n: int, c: Color) -> void:
		rect(x, y, 1, n, c)

	func ellipse(cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
		for y in range(int(floor(cy - ry)) - 1, int(ceil(cy + ry)) + 1):
			for x in range(int(floor(cx - rx)) - 1, int(ceil(cx + rx)) + 1):
				var dx: float = (x + 0.5 - cx) / rx
				var dy: float = (y + 0.5 - cy) / ry
				if dx * dx + dy * dy <= 1.0:
					px(x, y, c)

	func line(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
		var dx: int = absi(x1 - x0)
		var dy: int = -absi(y1 - y0)
		var sx: int = 1 if x0 < x1 else -1
		var sy: int = 1 if y0 < y1 else -1
		var err: int = dx + dy
		while true:
			px(x0, y0, c)
			if x0 == x1 and y0 == y1:
				break
			var e2: int = 2 * err
			if e2 >= dy:
				err += dy
				x0 += sx
			if e2 <= dx:
				err += dx
				y0 += sy

	func poly(pts: PackedVector2Array, c: Color) -> void:
		var r := Rect2(pts[0], Vector2.ZERO)
		for p in pts:
			r = r.expand(p)
		for y in range(int(r.position.y), int(r.end.y) + 1):
			for x in range(int(r.position.x), int(r.end.x) + 1):
				if Geometry2D.is_point_in_polygon(Vector2(x + 0.5, y + 0.5), pts):
					px(x, y, c)

	## 바깥 테두리: 옆 색을 어둡게 (색이 있는 테두리)
	func outline() -> void:
		var src: Image = img.duplicate()
		for y in h:
			for x in w:
				if src.get_pixel(x, y).a > 0.0:
					continue
				for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
					var q: Vector2i = Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < w and q.y < h:
						var cc: Color = src.get_pixel(q.x, q.y)
						if cc.a >= 0.99:
							img.set_pixel(x, y, cc.darkened(0.62).lerp(OUTC, 0.55))
							break


func hsh(x: int, y: int, s: int = 0) -> int:
	var n: int = x * 374761393 + y * 668265263 + s * 1442695041
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return n & 0x7fffffff


# ───────────── 땅 ─────────────

func build_map() -> void:
	tmap.clear()
	for ty in MH:
		var row: Array = []
		for tx in MW:
			row.append("g")
		tmap.append(row)
	for tx in MW:
		tmap[7][tx] = "p"
	tmap[6][5] = "p"
	tmap[6][16] = "p"
	for ty in range(8, MH):
		tmap[ty][10] = "p"
	tmap[12][11] = "p"
	tmap[12][12] = "p"
	for ty in range(9, 12):
		for tx in range(2, 9):
			tmap[ty][tx] = "s"


func ttype(x: int, y: int) -> String:
	var ex: float = (x + 0.5 - 281.0) / 42.0
	var ey: float = (y + 0.5 - 176.0) / 27.0
	var wob: float = 0.06 * sin(x * 0.35) + 0.05 * cos(y * 0.5)
	if ex * ex + ey * ey <= 1.0 + wob:
		return "w"
	var tx: int = clampi(x, 0, MW * TS - 1) / TS
	var ty: int = clampi(y, 0, MH * TS - 1) / TS
	return tmap[ty][tx]


func gdist(x: int, y: int, dx: int, dy: int) -> int:
	for k in range(1, 6):
		if ttype(x + dx * k, y + dy * k) == "g":
			return k
	return 99


func grass_base(n2: float) -> Color:
	if n2 > 0.3:
		return GV[0]
	if n2 < -0.3:
		return GV[1]
	return G[1]


func is_grass_base(c: Color) -> bool:
	return c == G[1] or c == GV[0] or c == GV[1]


func water_r(x: int, y: int) -> float:
	var ex: float = (x + 0.5 - 281.0) / 42.0
	var ey: float = (y + 0.5 - 176.0) / 27.0
	return ex * ex + ey * ey


func make_ground() -> Cv:
	var g := Cv.new(MW * TS, MH * TS)
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.07
	var noise2 := FastNoiseLite.new()
	noise2.seed = 3
	noise2.frequency = 0.022
	for y in g.h:
		for x in g.w:
			var t: String = ttype(x, y)
			var gb: Color = grass_base(noise2.get_noise_2d(x, y))
			if t == "g":
				g.px(x, y, gb)
				continue
			var du: int = gdist(x, y, 0, -1)
			var dd: int = gdist(x, y, 0, 1)
			var dl: int = gdist(x, y, -1, 0)
			var dr: int = gdist(x, y, 1, 0)
			var ou: int = 1 + hsh(x >> 1, 0, 3) % 2
			var od: int = hsh(x >> 1, 0, 5) % 2
			var ol: int = 1 + hsh(0, y >> 1, 4) % 2
			var orr: int = 1 + hsh(0, y >> 1, 6) % 2
			if du <= ou or dd <= od or dl <= ol or dr <= orr:
				g.px(x, y, G[2] if du == ou else gb)
				continue
			var n: float = noise.get_noise_2d(x, y)
			var c: Color
			if t == "p":
				c = D[1]
				if n > 0.3:
					c = D[0]
				elif n < -0.45:
					c = D[2] if hsh(x, y, 15) % 2 == 0 else D[1]
				if hsh(x, y, 8) % 19 == 0:
					c = D[2]
				if du == ou + 1:
					c = G[2] if hsh(x, 0, 7) % 6 == 0 else D[3]
				elif du == ou + 2 or dl == ol + 1 or dr == orr + 1:
					c = D[2]
				elif dd == od + 1:
					c = D[0]
			elif t == "s":
				var r: int = y % 8
				c = SOIL[1]
				if r == 0 and hsh(x >> 1, y, 9) % 3 != 0:
					c = SOIL[0]
				elif r == 1 and hsh(x, y, 16) % 4 == 0:
					c = SOIL[0]
				elif r == 6 or r == 7:
					c = SOIL[2]
				if hsh(x, y, 10) % 23 == 0:
					c = SOIL[2]
				if du == ou + 1 or du == ou + 2:
					c = SOIL[2]
			else:
				var wr: float = water_r(x, y)
				c = WATER[1]
				if wr < 0.42 + n * 0.25:
					c = WATER[2]
				if du <= ou + 3:
					c = WATER[3]
				elif du <= ou + 5 or dl == ol + 1 or dr == orr + 1:
					c = WATER[2]
				elif dd == od + 1 or dd == od + 2:
					c = WATER[0] if dd == od + 1 else D[0]
				elif hsh(x >> 2, y, 12) % 29 == 0 and x % 4 != 3:
					c = WATER[0] if c == WATER[1] else WATER[1]
			g.px(x, y, c)
	decorate_ground(g)
	return g


const TUFTS := [
	[".l..l", "ld.ld", "d..d."],
	["l.l", "d.d"],
	[".l.", "ldl"],
	["d.d.d", ".d.d."],
]


func decorate_ground(g: Cv) -> void:
	for ty in MH:
		for tx in MW:
			var t: String = tmap[ty][tx]
			var seed: int = hsh(tx, ty, 1)
			if t == "g":
				var n: int = 4 + seed % 3
				for k in n:
					var s: int = hsh(tx, ty, 100 + k)
					var pat: Array = TUFTS[s % TUFTS.size()]
					var x0: int = tx * TS + (s >> 3) % 12
					var y0: int = ty * TS + (s >> 7) % 13
					for j in pat.size():
						var rowstr: String = pat[j]
						for i in rowstr.length():
							var ch: String = rowstr[i]
							if ch == ".":
								continue
							var xx: int = x0 + i
							var yy: int = y0 + j
							if ttype(xx, yy) != "g" or not is_grass_base(g.get_c(xx, yy)):
								continue
							g.px(xx, yy, G[0] if ch == "l" else G[2])
				# 작은 꽃
				if seed % 6 == 0:
					var fx: int = tx * TS + 3 + (seed >> 4) % 10
					var fy: int = ty * TS + 3 + (seed >> 9) % 10
					if ttype(fx, fy) == "g":
						var pc: Color = [CREAM, Color("ffd2e6"), Color("c8b6ff"), GOLD[0]][(seed >> 12) % 4]
						for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
							g.px(fx + d.x, fy + d.y, pc)
						g.px(fx, fy, GOLD[1] if pc == GOLD[0] else GOLD[0])
						g.px(fx, fy + 2, G[3])
						g.px(fx + 1, fy + 2, G[2])
				# 클로버
				elif seed % 6 == 1:
					var fx: int = tx * TS + 4 + (seed >> 4) % 8
					var fy: int = ty * TS + 4 + (seed >> 9) % 8
					if ttype(fx, fy) == "g":
						for d in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(3, 1)]:
							g.px(fx + d.x, fy + d.y, G[3] if d.y == 1 else G[0])
			elif t == "p":
				for k in 3:
					var s: int = hsh(tx, ty, 200 + k)
					var x0: int = tx * TS + 2 + s % 11
					var y0: int = ty * TS + 3 + (s >> 5) % 10
					var a: Color = g.get_c(x0, y0)
					if a == D[1] or a == D[0]:
						if k == 0:
							g.hline(x0, y0, 3, STONE[0])
							g.hline(x0, y0 + 1, 3, STONE[2])
							g.px(x0 + 3, y0 + 1, D[3])
						else:
							g.px(x0, y0, D[0])
							g.px(x0, y0 + 1, D[3])
	# 물 반짝임
	for p in [Vector2i(256, 176), Vector2i(298, 162), Vector2i(270, 192), Vector2i(310, 186)]:
		if ttype(p.x, p.y) == "w":
			g.px(p.x, p.y, CREAM)
			for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				g.px(p.x + d.x, p.y + d.y, WATER[0])
	# 연잎 (물 위 그림자 + 잎)
	for p in [Vector3(262, 168, 1), Vector3(292, 186, 0), Vector3(279, 157, 0), Vector3(305, 172, 1), Vector3(250, 182, 0)]:
		g.ellipse(p.x + 1, p.y + 1, 4, 2.6, WATER[3])
		g.ellipse(p.x, p.y, 4, 2.6, LEAF[3])
		g.ellipse(p.x - 0.5, p.y - 0.4, 3.2, 1.9, LEAF[1])
		g.ellipse(p.x - 1.2, p.y - 0.8, 1.4, 0.8, LEAF[0])
		g.px(int(p.x) + 1, int(p.y) - 1, WATER[2])
		g.px(int(p.x) + 2, int(p.y) - 1, WATER[2])
		g.px(int(p.x) + 1, int(p.y), LEAF[2])
		if p.z > 0:
			g.px(int(p.x) - 1, int(p.y) - 2, Color("ffb3cf"))
			g.px(int(p.x), int(p.y) - 3, Color("ffe3ef"))
			g.px(int(p.x) - 2, int(p.y) - 3, Color("ffe3ef"))
			g.px(int(p.x) - 1, int(p.y) - 3, Color("ff8fb8"))
			g.px(int(p.x) - 1, int(p.y) - 4, Color("ffe3ef"))


# ───────────── 나무 · 풀 덤불 ─────────────

func foliage(c: Cv, circles: Array, pal: Array, seed: int, fruit: bool) -> void:
	var m := Cv.new(c.w, c.h)
	for e in circles:
		m.ellipse(e[0], e[1], e[2], e[3], Color.WHITE)
	var layers: Array = [[0.0, 0.0, 1.0, pal[3]], [-1.0, -2.0, 0.84, pal[2]], [-2.0, -4.0, 0.62, pal[1]], [-3.0, -5.5, 0.3, pal[0]]]
	for L in layers:
		for e in circles:
			var cx: float = e[0] + L[0]
			var cy: float = e[1] + L[1]
			var rx: float = e[2] * L[2]
			var ry: float = e[3] * L[2]
			for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
				for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
					var dx: float = (x + 0.5 - cx) / rx
					var dy: float = (y + 0.5 - cy) / ry
					if dx * dx + dy * dy <= 1.0 and m.has(x, y):
						c.px(x, y, L[3])
	# 잎 결 (작은 잎 모양)
	for k in 48:
		var s: int = hsh(seed, k, 40)
		var x: int = s % c.w
		var y: int = (s >> 8) % c.h
		var here: Color = c.get_c(x, y)
		if here == pal[1] and c.get_c(x + 1, y + 1) == pal[1] and c.get_c(x - 1, y + 1) == pal[1]:
			c.px(x - 1, y + 1, pal[2])
			c.px(x, y + 1, pal[2])
			c.px(x + 1, y + 1, pal[2])
			c.px(x, y, pal[0])
		elif here == pal[2] and c.get_c(x + 1, y) == pal[2]:
			c.px(x, y, pal[3])
			c.px(x + 1, y, pal[1])
		elif here == pal[0]:
			c.px(x, y, pal[1])
	# 들쭉날쭉한 가장자리 (잎 끝)
	var src: Image = c.img.duplicate()
	for y in range(1, c.h - 1):
		for x in range(1, c.w - 1):
			if not m.has(x, y):
				continue
			var s: int = hsh(x, y, seed + 300) % 6
			if s == 0 and not m.has(x, y - 1) and src.get_pixel(x, y - 1).a == 0.0:
				c.px(x, y - 1, src.get_pixel(x, y))
			elif s == 1 and not m.has(x - 1, y) and src.get_pixel(x - 1, y).a == 0.0:
				c.px(x - 1, y, src.get_pixel(x, y))
			elif s == 2 and not m.has(x + 1, y) and src.get_pixel(x + 1, y).a == 0.0:
				c.px(x + 1, y, pal[3])
			elif s == 3 and not m.has(x, y + 1) and src.get_pixel(x, y + 1).a == 0.0:
				c.px(x, y + 1, pal[3])
	if fruit:
		var placed: int = 0
		for k in 80:
			if placed >= 9:
				break
			var s: int = hsh(seed, k, 41)
			var x: int = 2 + s % (c.w - 4)
			var y: int = 2 + (s >> 8) % (c.h - 4)
			if (c.get_c(x, y) == pal[1] or c.get_c(x, y) == pal[2]) and m.has(x + 1, y + 1) and m.has(x - 1, y + 2) and m.has(x + 2, y + 2):
				c.px(x, y, RED[0])
				c.px(x + 1, y, RED[1])
				c.px(x, y + 1, RED[1])
				c.px(x + 1, y + 1, RED[2])
				c.px(x, y - 1, TRUNK[2])
				placed += 1


func tree_round(seed: int, fruit: bool) -> Cv:
	var c := Cv.new(40, 52)
	c.rect(16, 32, 8, 16, TRUNK[1])
	c.vline(16, 32, 16, TRUNK[0])
	c.vline(17, 36, 10, TRUNK[0])
	c.vline(22, 32, 16, TRUNK[2])
	c.vline(23, 32, 16, TRUNK[2])
	c.vline(19, 38, 5, TRUNK[2])
	c.vline(18, 43, 3, TRUNK[2])
	c.px(20, 41, TRUNK[2])
	c.px(21, 40, TRUNK[0])
	c.rect(13, 46, 4, 3, TRUNK[1])
	c.px(13, 46, Color(0, 0, 0, 0))
	c.px(14, 46, TRUNK[0])
	c.rect(23, 46, 4, 3, TRUNK[2])
	c.px(26, 46, Color(0, 0, 0, 0))
	c.rect(16, 47, 8, 2, TRUNK[1])
	c.hline(12, 48, 16, TRUNK[2])
	var circles: Array = [[20, 21, 15, 12], [9, 24, 7, 6], [31, 24, 7, 6], [13, 12, 8, 7], [27, 12, 8, 7], [20, 8, 8, 6], [11, 32, 7, 5], [29, 32, 7, 5], [20, 33, 10, 5]]
	foliage(c, circles, LEAF, seed, fruit)
	# 잎 그늘이 줄기에
	for x in range(15, 25):
		var top: int = -1
		for y in range(30, 46):
			var col: Color = c.get_c(x, y)
			if col == TRUNK[0] or col == TRUNK[1] or col == TRUNK[2]:
				top = y
				break
		if top > 0:
			for y in range(top, top + 3):
				var col2: Color = c.get_c(x, y)
				if col2 == TRUNK[0] or col2 == TRUNK[1] or col2 == TRUNK[2]:
					c.img.set_pixel(x, y, col2.darkened(0.35 - (y - top) * 0.1))
	# 밑동 풀
	for p in [Vector2i(11, 48), Vector2i(12, 47), Vector2i(15, 48), Vector2i(24, 48), Vector2i(27, 47), Vector2i(28, 48)]:
		c.px(p.x, p.y, G[2])
	c.px(12, 46, G[1])
	c.px(27, 46, G[1])
	return c


func tree_pine(seed: int) -> Cv:
	var c := Cv.new(32, 52)
	c.rect(14, 40, 5, 10, TRUNK[1])
	c.vline(14, 40, 10, TRUNK[0])
	c.vline(18, 40, 10, TRUNK[2])
	c.hline(13, 49, 7, TRUNK[2])
	var tiers: Array = [[20, 42, 14], [11, 31, 11], [3, 20, 8]]
	for t in tiers:
		var ay: int = t[0]
		var by: int = t[1]
		var hw: int = t[2]
		c.poly(PackedVector2Array([Vector2(16, ay), Vector2(16 + hw + 0.5, by), Vector2(16 - hw - 0.5, by)]), PINE[2])
		for y in range(ay, by + 1):
			for x in range(0, 16):
				if c.get_c(x, y) == PINE[2]:
					c.px(x, y, PINE[1])
		# 왼쪽 가장자리 밝게 · 오른쪽 어둡게
		for y in range(ay, by + 1):
			for x in range(0, 32):
				if c.get_c(x, y).a > 0 and c.get_c(x - 1, y).a == 0:
					c.px(x, y, PINE[0])
					break
			for x in range(31, -1, -1):
				if c.get_c(x, y).a > 0 and c.get_c(x + 1, y).a == 0:
					c.px(x, y, PINE[3])
					break
		# 아래 톱니
		for i in range(-hw, hw + 1):
			if (i + hw) % 3 == 1:
				c.px(16 + i, by + 1, PINE[3])
				c.px(16 + i, by, PINE[3])
		# 잎 결
		for k in 6:
			var s: int = hsh(seed, k + ay, 50)
			var x: int = 16 - hw / 2 + s % maxi(hw, 1)
			var y: int = ay + 4 + (s >> 6) % maxi(by - ay - 5, 1)
			if c.get_c(x, y) == PINE[1] or c.get_c(x, y) == PINE[2]:
				c.px(x, y, PINE[3])
				c.px(x - 1, y - 1, PINE[3])
	c.px(16, 2, PINE[0])
	return c


func bush(seed: int, berry: bool) -> Cv:
	var c := Cv.new(22, 15)
	foliage(c, [[11, 9, 9, 5], [6, 9, 5, 4], [16, 9, 5, 4], [11, 6, 6, 4]], LEAF, seed, false)
	if berry:
		for k in 7:
			var s: int = hsh(seed, k, 60)
			var x: int = 4 + s % 14
			var y: int = 4 + (s >> 5) % 8
			if c.get_c(x, y).a > 0 and c.get_c(x, y + 1).a > 0:
				c.px(x, y, Color("8f6ae0"))
				c.px(x, y + 1, Color("5f43a8"))
	return c


func rock() -> Cv:
	var c := Cv.new(16, 11)
	c.ellipse(8, 6.5, 6.5, 4, STONE[2])
	c.ellipse(7.5, 5.5, 5.5, 3.2, STONE[1])
	c.ellipse(6.5, 4.5, 3, 1.6, STONE[0])
	c.px(10, 5, STONE[2])
	c.px(11, 6, STONE[2])
	return c


func stump() -> Cv:
	var c := Cv.new(16, 13)
	c.rect(3, 4, 10, 7, TRUNK[1])
	c.vline(3, 4, 7, TRUNK[0])
	c.vline(12, 4, 7, TRUNK[2])
	c.rect(1, 10, 3, 2, TRUNK[1])
	c.rect(12, 10, 3, 2, TRUNK[2])
	c.ellipse(8, 4, 5, 2.4, D[0])
	c.ellipse(8, 4, 3, 1.3, D[1])
	c.px(8, 4, D[2])
	return c


# ───────────── 집 부품 ─────────────

func roof_shingle(c: Cv, x: int, y: int, w: int, h: int, pal: Array, inset: int, moss: bool = false) -> void:
	for j in h:
		var t: float = float(j) / float(maxi(h - 1, 1))
		var ins: int = int(round(inset * (1.0 - t)))
		var x0: int = x + ins
		var x1: int = x + w - ins
		var row: int = j / 4
		var r: int = j % 4
		for i in range(x0, x1):
			var sx: int = i - x + (row % 2) * 4
			var k: int = sx % 8
			var sid: int = hsh(sx / 8, row, 140 + x)
			var b: int = 1
			if sid % 9 == 0:
				b = 0
			elif sid % 9 == 1:
				b = 2
			var col: Color = pal[b]
			if r == 0 and k >= 2 and k <= 4 and b != 0:
				col = pal[0]
			if r == 3 or (r == 2 and (k == 0 or k == 7)):
				col = pal[3] if b == 2 else pal[2]
			if k == 0 and r == 1:
				col = pal[2]
			if moss and sid % 11 == 3 and r >= 1 and r <= 2 and k >= 2 and k <= 5:
				col = LEAF[2] if r == 2 else LEAF[1]
			if i < x0 + 1:
				col = pal[0]
			if i >= x1 - 1:
				col = pal[3]
			if j < 3:
				col = [pal[0], pal[2], pal[3]][j]
			if j >= h - 3:
				col = [WOOD[0], WOOD[2], WOOD[3]][j - (h - 3)]
			c.px(i, y + j, col)


func roof_thatch(c: Cv, x: int, y: int, w: int, h: int, inset: int) -> void:
	for j in h:
		var t: float = float(j) / float(maxi(h - 1, 1))
		var ins: int = int(round(inset * (1.0 - t)))
		for i in range(x + ins, x + w - ins):
			var col: Color = THATCH[1]
			var k: int = hsh(i, j / 3, 11) % 6
			if k == 0:
				col = THATCH[0]
			elif k == 1:
				col = THATCH[2]
			if j % 6 == 5 and hsh(i >> 1, j, 12) % 3 != 0:
				col = THATCH[2]
			if i == x + ins:
				col = THATCH[0]
			if j < 2:
				col = THATCH[2] if j == 0 else THATCH[3]
			if j >= h - 2:
				col = THATCH[3] if j == h - 1 else THATCH[2]
			c.px(i, y + j, col)
	for i in range(x, x + w):
		if hsh(i, 0, 13) % 3 == 0:
			c.px(i, y + h, THATCH[3])


func wall_planks(c: Cv, x: int, y: int, w: int, h: int, pal: Array) -> void:
	for j in h:
		var r: int = j % 4
		var row: int = j / 4
		var off: int = hsh(row, 0, 21) % 11
		for i in range(x, x + w):
			var col: Color = pal[1]
			if r == 0:
				col = pal[0]
			elif r == 3:
				col = pal[2]
			if (i - x + off) % 11 == 0 and r != 3:
				col = pal[2]
			c.px(i, y + j, col)
	for k in 5:
		var s: int = hsh(x, k, 22)
		var kx: int = x + 2 + s % maxi(w - 4, 1)
		var ky: int = y + ((s >> 6) % maxi(h / 4, 1)) * 4 + 1
		c.px(kx, ky, pal[2])


func wall_plaster(c: Cv, x: int, y: int, w: int, h: int, beams: Array) -> void:
	c.rect(x, y, w, h, PLAS[1])
	for j in h:
		for i in w:
			var s: int = hsh(x + i, y + j, 31) % 29
			if s == 0:
				c.px(x + i, y + j, PLAS[2])
			elif (s == 1 or s == 2) and j < h - 6:
				c.px(x + i, y + j, PLAS[0])
			elif j >= h - 4 and s < 7 + (j - h + 4) * 4:
				c.px(x + i, y + j, PLAS[2])
	for bx in beams:
		c.rect(bx, y, 2, h, WOOD[2])
		c.vline(bx, y, h, WOOD[1])
	c.rect(x, y, w, 2, WOOD[2])
	c.hline(x, y, w, WOOD[1])


func stone_base(c: Cv, x: int, y: int, w: int, h: int) -> void:
	for j in h:
		var row: int = j / 3
		var r: int = j % 3
		var off: int = (row % 2) * 3 + 1
		for i in range(x, x + w):
			var col: Color = [STONE[0], STONE[1], STONE[2]][r]
			if (i - x + off) % 7 == 0:
				col = STONE[3]
			c.px(i, y + j, col)
	c.hline(x, y + h - 1, w, STONE[3])


func darken_rows(c: Cv, x: int, y: int, w: int, n: int, amt: float) -> void:
	for j in n:
		var a: float = amt * (1.0 - float(j) / float(n + 1)) if n > 1 else amt
		for i in range(x, x + w):
			var o: Color = c.get_c(i, y + j)
			if o.a > 0:
				c.img.set_pixel(i, y + j, o.darkened(a))


func ivy(c: Cv, x: int, yb: int, h: int, w: int, seed: int) -> void:
	for j in range(0, h, 2):
		var ww: int = int(w * (1.0 - float(j) / float(h) * 0.7))
		for i in range(0, ww, 2):
			var s: int = hsh(x + i, yb - j, seed)
			if s % 10 < 2 + j * 7 / h:
				continue
			var col: Color = [LEAF[1], LEAF[2], LEAF[2], LEAF[3]][s % 4]
			c.px(x + i, yb - j, col)
			c.px(x + i + 1, yb - j, col.darkened(0.15))
			c.px(x + i, yb - j - 1, LEAF[0] if s % 5 == 0 else col)
			c.px(x + i + 1, yb - j - 1, col)


func pot_plant(c: Cv, x: int, yb: int) -> void:
	c.rect(x, yb - 4, 6, 4, TERRA[1])
	c.hline(x - 1, yb - 5, 8, TERRA[0])
	c.vline(x, yb - 4, 4, TERRA[0])
	c.vline(x + 5, yb - 4, 4, TERRA[2])
	c.ellipse(x + 3, yb - 8, 4, 3.2, LEAF[2])
	c.ellipse(x + 2.4, yb - 8.6, 2.6, 2, LEAF[1])
	c.px(x + 1, yb - 10, LEAF[0])
	c.px(x + 3, yb - 9, RED[0])
	c.px(x + 5, yb - 8, RED[0])
	c.px(x + 2, yb - 7, RED[1])


func dormer(c: Cv, x: int, y: int, pal: Array) -> void:
	c.rect(x, y + 5, 11, 8, PLAS[1])
	c.vline(x, y + 5, 8, WOOD[2])
	c.vline(x + 10, y + 5, 8, WOOD[2])
	c.rect(x + 3, y + 7, 5, 5, WOOD[3])
	c.rect(x + 4, y + 8, 3, 3, GL[1])
	c.hline(x + 4, y + 8, 3, GL[2])
	c.px(x + 4, y + 10, GL[0])
	c.hline(x + 2, y + 12, 7, WOOD[0])
	c.poly(PackedVector2Array([Vector2(x - 2, y + 6), Vector2(x + 13, y + 6), Vector2(x + 5.5, y - 1)]), pal[1])
	c.line(x - 2, y + 6, x + 5, y - 1, pal[0])
	c.line(x - 1, y + 6, x + 5, y, pal[0])
	c.line(x + 12, y + 6, x + 6, y, pal[3])
	c.hline(x - 2, y + 6, 15, pal[3])
	c.hline(x, y + 7, 11, PLAS[2])
	c.hline(x - 1, y + 13, 13, pal[3])


func window(c: Cv, x: int, y: int, w: int, h: int, curtain: bool, box: bool) -> void:
	c.rect(x - 2, y - 3, w + 4, 2, WOOD[2])
	c.hline(x - 2, y - 3, w + 4, WOOD[1])
	c.rect(x - 1, y - 1, w + 2, h + 2, WOOD[3])
	c.rect(x, y, w, h, GL[1])
	c.hline(x, y, w, GL[2])
	c.vline(x, y, h, GL[2])
	if curtain:
		c.rect(x, y, 2, h, RED[1])
		c.vline(x, y, h, RED[0])
		c.rect(x + w - 2, y, 2, h, RED[1])
		c.vline(x + w - 1, y, h, RED[2])
		c.hline(x, y, w, RED[2])
		c.px(x + 1, y + h / 2 + 2, GOLD[0])
		c.px(x + w - 2, y + h / 2 + 2, GOLD[0])
	for k in 3:
		c.px(x + 2 + k, y + h - 2 - k, GL[0])
	c.px(x + 2, y + h - 6, GL[0])
	c.px(x + 3, y + h - 7, GL[0])
	c.vline(x + w / 2, y, h, WOOD[2])
	c.hline(x, y + h / 2, w, WOOD[2])
	c.hline(x - 2, y + h + 1, w + 4, WOOD[0])
	c.hline(x - 2, y + h + 2, w + 4, WOOD[2])
	if box:
		c.rect(x - 1, y + h + 3, w + 2, 3, WOOD[2])
		c.hline(x - 1, y + h + 3, w + 2, WOOD[1])
		c.hline(x - 1, y + h + 5, w + 2, WOOD[3])
		var cols: Array = [RED[0], Color("ffd2e6"), GOLD[0], Color("c8b6ff")]
		for i in range(x - 1, x + w + 1):
			if (i - x) % 2 == 0:
				c.px(i, y + h + 1, cols[(i - x) / 2 % cols.size()])
				c.px(i, y + h + 2, LEAF[2])
				c.px(i, y + h, cols[(i - x) / 2 % cols.size()].lightened(0.3) if (i - x) % 4 == 0 else GL[1])
			else:
				c.px(i, y + h + 2, LEAF[1])
				c.px(i, y + h + 1, LEAF[2])


func in_arch(i: int, j: int, w: int) -> bool:
	var r: float = w / 2.0
	if j >= r:
		return true
	var dx: float = i + 0.5 - r
	var dy: float = j + 0.5 - r
	return dx * dx + dy * dy <= r * r


func door_arch(c: Cv, x: int, y: int, w: int, h: int, double: bool) -> void:
	for j in h + 2:
		for i in w + 4:
			if in_arch(i, j, w + 4):
				c.px(x - 2 + i, y - 2 + j, STONE[1] if j > 1 and i > 0 else STONE[0])
	for j in h:
		for i in w:
			if in_arch(i, j, w):
				var col: Color = WOOD[2]
				if i % 3 == 2:
					col = WOOD[3]
				if i == 0:
					col = WOOD[1]
				c.px(x + i, y + j, col)
	for by in [y + h / 3 + 1, y + (2 * h) / 3]:
		for i in w:
			if in_arch(i, by - y, w):
				c.px(x + i, by, IRON)
	if double:
		c.vline(x + w / 2, y + 1, h - 1, WOOD[3])
		c.px(x + w / 2 - 2, y + h / 2 + 1, GOLD[0])
		c.px(x + w / 2 + 1, y + h / 2 + 1, GOLD[0])
	else:
		c.px(x + w - 3, y + h / 2 + 1, GOLD[0])
	c.rect(x + w / 2 - 1, y - 3, 3, 2, STONE[0])


func door_plain(c: Cv, x: int, y: int, w: int, h: int) -> void:
	c.rect(x - 1, y - 1, w + 2, h + 1, WOOD[3])
	for j in h:
		for i in w:
			var col: Color = WOOD[1] if i % 3 != 2 else WOOD[2]
			if i == 0:
				col = WOOD[0]
			c.px(x + i, y + j, col)
	c.rect(x + 2, y + 2, w - 4, 4, GL[1])
	c.hline(x + 2, y + 2, w - 4, GL[2])
	c.px(x + 3, y + 4, GL[0])
	c.vline(x + w / 2, y + 2, 4, WOOD[2])
	c.px(x + w - 2, y + h / 2 + 2, GOLD[0])


func lantern(c: Cv, x: int, y: int) -> void:
	c.px(x, y - 1, IRON)
	c.hline(x - 1, y, 3, IRON)
	c.rect(x - 1, y + 1, 3, 3, LAMP[1])
	c.px(x, y + 2, LAMP[0])
	c.hline(x - 1, y + 4, 3, IRON)


func chimney(c: Cv, x: int, y: int, w: int, h: int) -> void:
	stone_base(c, x, y + 2, w, h - 2)
	c.rect(x - 1, y, w + 2, 2, STONE[2])
	c.hline(x - 1, y, w + 2, STONE[0])


# ───────────── 건물 ─────────────

## 영주 집 (96×88, 문 가운데 x=48, 땅 y=87)
func manor() -> Cv:
	var c := Cv.new(96, 88)
	chimney(c, 11, 6, 8, 18)
	chimney(c, 78, 4, 8, 20)
	roof_shingle(c, 2, 14, 92, 33, PLUM, 6, true)
	dormer(c, 19, 23, PLUM)
	dormer(c, 66, 23, PLUM)
	# 가운데 박공
	c.poly(PackedVector2Array([Vector2(32, 47), Vector2(64, 47), Vector2(48, 21)]), PLAS[1])
	for j in range(21, 47):
		for i in range(32, 64):
			if c.get_c(i, j) == PLAS[1] and hsh(i, j, 33) % 17 == 0:
				c.px(i, j, PLAS[2])
	# 박공 무늬 (나무 판)
	for i in range(36, 61, 4):
		for j in range(21, 47):
			if c.get_c(i, j) == PLAS[1] or c.get_c(i, j) == PLAS[2]:
				if j > 41:
					c.px(i, j, WOOD[2])
	c.hline(34, 41, 28, WOOD[2])
	for k in 3:
		var col: Color = [WOOD[1], WOOD[2], WOOD[3]][k]
		c.line(28, 46 + k, 48, 17 + k, col)
		c.line(68, 46 + k, 48, 17 + k, col)
	c.line(29, 45, 48, 17, WOOD[0])
	c.ellipse(48, 33, 5.5, 5.5, WOOD[3])
	c.ellipse(48, 33, 4.2, 4.2, GL[1])
	c.ellipse(47, 32, 2.2, 2.2, GL[0])
	c.ellipse(49.5, 34.5, 1.6, 1.6, GL[2])
	c.vline(48, 28, 10, WOOD[3])
	c.hline(43, 33, 10, WOOD[3])
	# 박쥐 바람개비
	c.vline(48, 11, 7, IRON)
	var bat: Array = ["x.....x", "xx.x.xx", ".xxxxx.", "..x.x.."]
	for j in bat.size():
		for i in 7:
			if bat[j][i] == "x":
				c.px(45 + i, 6 + j, IRON)
	c.px(47, 7, RED[1])
	c.px(49, 7, RED[1])
	# 벽
	wall_plaster(c, 6, 47, 84, 31, [6, 22, 37, 57, 72, 88])
	darken_rows(c, 6, 47, 84, 4, 0.3)
	stone_base(c, 4, 77, 88, 7)
	for wx in [11, 26, 61, 76]:
		window(c, wx, 54, 9, 10, true, true)
	ivy(c, 4, 82, 28, 8, 5)
	ivy(c, 84, 82, 18, 6, 6)
	door_arch(c, 41, 58, 14, 19, true)
	# 현관 기둥 · 지붕
	for pxx in [37, 57]:
		c.rect(pxx, 55, 2, 22, WOOD[1])
		c.vline(pxx, 55, 22, WOOD[0])
		c.px(pxx + 1, 76, WOOD[2])
		c.rect(pxx - 1, 75, 4, 2, STONE[1])
	roof_shingle(c, 33, 47, 30, 10, PLUM, 2)
	darken_rows(c, 39, 57, 18, 2, 0.3)
	lantern(c, 48, 57)
	# 계단 · 화분
	c.rect(39, 77, 18, 2, STONE[0])
	c.rect(39, 79, 18, 2, STONE[2])
	c.rect(37, 81, 22, 2, STONE[0])
	c.rect(37, 83, 22, 2, STONE[2])
	c.hline(37, 85, 22, STONE[3])
	c.rect(43, 81, 10, 2, Color("a94f4f"))
	c.hline(43, 81, 10, Color("c76a5e"))
	pot_plant(c, 30, 86)
	pot_plant(c, 60, 86)
	c.outline()
	return c


func shop() -> Cv:
	var c := Cv.new(64, 70)
	chimney(c, 47, 3, 7, 16)
	roof_shingle(c, 2, 11, 60, 25, SLATE, 4)
	wall_planks(c, 5, 36, 54, 27, WOOD)
	c.rect(5, 36, 2, 27, WOOD[3])
	c.vline(6, 36, 27, WOOD[2])
	c.rect(57, 36, 2, 27, WOOD[3])
	stone_base(c, 3, 62, 58, 6)
	# 진열창
	c.rect(9, 44, 21, 13, WOOD[3])
	c.rect(10, 45, 19, 11, GL[1])
	c.hline(10, 45, 19, GL[2])
	c.vline(10, 45, 11, GL[2])
	c.hline(10, 50, 19, WOOD[2])
	c.hline(10, 51, 19, WOOD[3])
	var jar: Array = [RED[1], LEAF[1], GOLD[1], Color("8f6ae0"), RED[1]]
	for k in jar.size():
		c.rect(11 + k * 4, 47, 2, 3, jar[k])
		c.px(11 + k * 4, 47, jar[k].lightened(0.45))
		c.px(11 + k * 4, 46, WOOD[3])
		c.px(12 + k * 4, 49, jar[k].darkened(0.3))
	for k in 3:
		c.rect(11 + k * 6, 53, 5, 2, THATCH[1])
		c.hline(12 + k * 6, 52, 3, THATCH[0])
		c.px(11 + k * 6, 54, THATCH[2])
	c.px(27, 46, GL[0])
	c.px(26, 47, GL[0])
	c.px(28, 53, GL[0])
	c.hline(8, 57, 23, WOOD[0])
	c.rect(8, 58, 23, 3, WOOD[2])
	c.hline(8, 60, 23, WOOD[3])
	for i in range(8, 31):
		if i % 2 == 0:
			c.px(i, 57, [RED[0], GOLD[0], CREAM, Color("ffd2e6")][(i / 2) % 4])
			c.px(i, 56, LEAF[1] if i % 4 == 0 else GL[1])
		else:
			c.px(i, 57, LEAF[2])
	door_plain(c, 37, 45, 10, 17)
	lantern(c, 51, 46)
	# 줄무늬 차양
	for j in range(37, 43):
		for i in range(6, 58):
			var stripe: bool = ((i - 6) / 4) % 2 == 0
			var col: Color = RED[1] if stripe else CREAM
			if j == 37:
				col = RED[2] if stripe else PLAS[2]
			elif j == 38:
				col = RED[0] if stripe else Color.WHITE
			c.px(i, j, col)
	for i in range(6, 58):
		var k: int = (i - 6) % 4
		if k == 1 or k == 2:
			c.px(i, 43, RED[2] if ((i - 6) / 4) % 2 == 0 else PLAS[2])
	darken_rows(c, 7, 44, 50, 2, 0.32)
	# 간판
	c.rect(21, 27, 22, 9, WOOD[3])
	c.rect(22, 28, 20, 7, WOOD[1])
	c.hline(22, 28, 20, WOOD[0])
	c.hline(22, 34, 20, WOOD[2])
	c.ellipse(28, 31.5, 2.6, 2.6, GOLD[1])
	c.px(27, 30, GOLD[0])
	c.px(28, 31, Color("c98a24"))
	c.rect(35, 30, 3, 4, RED[1])
	c.px(36, 29, CREAM)
	c.px(35, 31, RED[0])
	c.px(23, 29, GOLD[0])
	c.px(40, 29, GOLD[0])
	c.outline()
	return c


func shed() -> Cv:
	var c := Cv.new(52, 46)
	roof_thatch(c, 1, 4, 50, 20, 4)
	var BARN: Array = [Color("e08a6a"), Color("c0624a"), Color("94443a"), Color("6a2e2a")]
	wall_planks(c, 5, 24, 42, 17, BARN)
	c.rect(5, 24, 2, 17, WOOD[3])
	c.rect(45, 24, 2, 17, WOOD[3])
	darken_rows(c, 5, 24, 42, 3, 0.35)
	stone_base(c, 3, 40, 46, 5)
	# 큰 문 (조금 열림)
	c.rect(17, 27, 18, 14, CREAM)
	c.rect(18, 28, 16, 12, WOOD[2])
	c.rect(26, 28, 3, 12, Color("2e2220"))
	c.rect(26, 36, 3, 4, THATCH[2])
	c.px(27, 35, THATCH[1])
	c.vline(25, 28, 12, CREAM)
	c.vline(29, 28, 12, CREAM)
	c.line(18, 28, 24, 39, WOOD[0])
	c.line(24, 28, 18, 39, WOOD[0])
	c.line(30, 28, 33, 39, WOOD[0])
	c.line(33, 28, 30, 39, WOOD[0])
	window(c, 38, 30, 5, 5, false, false)
	# 쇠스랑
	c.line(12, 40, 11, 27, WOOD[1])
	c.hline(9, 27, 5, IRON)
	c.vline(9, 24, 3, IRON)
	c.vline(11, 24, 3, IRON)
	c.vline(13, 24, 3, IRON)
	c.outline()
	return c


# ───────────── 작은 것들 ─────────────

func crop(kind: int) -> Cv:
	var c := Cv.new(16, 16)
	match kind:
		0:  # 양배추
			c.ellipse(8, 11, 6, 3.8, LEAF[2])
			c.ellipse(8, 10, 4.2, 3, Color("bde47e"))
			c.ellipse(7, 9, 2, 1.5, Color("e2f6a8"))
			c.px(4, 11, LEAF[3])
			c.px(12, 11, LEAF[3])
		1:  # 호박
			c.ellipse(5, 10, 3, 2, LEAF[2])
			c.ellipse(11, 9, 3, 2, LEAF[1])
			c.ellipse(8, 11.5, 5.5, 3.6, Color("f08a2e"))
			c.vline(6, 9, 6, Color("c4621e"))
			c.vline(10, 9, 6, Color("c4621e"))
			c.px(5, 10, Color("ffbd66"))
			c.px(4, 11, Color("ffbd66"))
			c.rect(8, 6, 1, 3, TRUNK[1])
		2:  # 밀
			for k in 5:
				var x: int = 4 + k * 2
				var top: int = 3 + (k % 2) * 2
				c.vline(x, top + 3, 13 - top - 3, THATCH[2])
				c.rect(x, top, 1, 3, THATCH[0])
				c.px(x, top + 2, THATCH[1])
		_:  # 새싹
			c.vline(8, 10, 4, LEAF[2])
			c.ellipse(6, 10, 2, 1.2, LEAF[1])
			c.ellipse(10, 9, 2, 1.2, LEAF[0])
	c.outline()
	return c


func fence_h(len_px: int) -> Cv:
	var c := Cv.new(len_px + 2, 14)
	c.rect(1, 4, len_px, 2, WOOD[1])
	c.hline(1, 4, len_px, WOOD[0])
	c.rect(1, 8, len_px, 2, WOOD[1])
	c.hline(1, 9, len_px, WOOD[2])
	for x in range(1, len_px, 12):
		fence_post(c, x, 1)
	fence_post(c, len_px - 3, 1)
	c.outline()
	return c


func fence_post(c: Cv, x: int, y: int) -> void:
	c.rect(x, y + 1, 3, 11, WOOD[1])
	c.vline(x, y + 1, 11, WOOD[0])
	c.vline(x + 2, y + 1, 11, WOOD[2])
	c.px(x + 1, y, WOOD[0])


func post() -> Cv:
	var c := Cv.new(5, 14)
	fence_post(c, 1, 1)
	c.outline()
	return c


func scarecrow() -> Cv:
	var c := Cv.new(18, 28)
	c.vline(9, 9, 18, WOOD[2])
	c.vline(8, 9, 18, WOOD[1])
	c.hline(2, 12, 14, WOOD[2])
	c.rect(5, 11, 8, 8, Color("5b8fd0"))
	c.rect(5, 11, 3, 8, Color("79a9e6"))
	c.rect(9, 14, 3, 3, RED[1])
	c.px(10, 15, RED[0])
	c.ellipse(9, 7, 3.6, 3.4, THATCH[0])
	c.px(8, 7, IRON)
	c.px(10, 7, IRON)
	c.hline(8, 9, 3, TRUNK[2])
	c.rect(4, 3, 10, 2, TRUNK[2])
	c.rect(6, 1, 6, 2, TRUNK[1])
	c.px(2, 13, THATCH[0])
	c.px(15, 13, THATCH[0])
	c.outline()
	return c


func lamp_post() -> Cv:
	var c := Cv.new(9, 28)
	c.rect(3, 9, 3, 17, IRON)
	c.vline(3, 9, 17, Color("5a5260"))
	c.rect(2, 25, 5, 2, IRON)
	c.rect(1, 1, 7, 2, IRON)
	c.rect(2, 3, 5, 5, LAMP[1])
	c.rect(3, 4, 2, 2, LAMP[0])
	c.hline(2, 8, 5, IRON)
	c.outline()
	return c


func signpost() -> Cv:
	var c := Cv.new(20, 22)
	c.rect(9, 4, 2, 17, WOOD[2])
	c.vline(9, 4, 17, WOOD[1])
	c.poly(PackedVector2Array([Vector2(2, 4), Vector2(15, 4), Vector2(18, 6.5), Vector2(15, 9), Vector2(2, 9)]), WOOD[1])
	c.hline(2, 4, 13, WOOD[0])
	c.hline(4, 6, 8, WOOD[3])
	c.poly(PackedVector2Array([Vector2(4, 11), Vector2(17, 11), Vector2(17, 16), Vector2(4, 16), Vector2(1, 13.5)]), WOOD[1])
	c.hline(5, 11, 12, WOOD[0])
	c.hline(6, 13, 8, WOOD[3])
	c.outline()
	return c


func barrel() -> Cv:
	var c := Cv.new(13, 15)
	c.rect(2, 3, 9, 10, WOOD[1])
	c.vline(2, 3, 10, WOOD[0])
	c.vline(10, 3, 10, WOOD[2])
	c.vline(5, 3, 10, WOOD[2])
	c.vline(8, 3, 10, WOOD[2])
	c.hline(2, 5, 9, IRON)
	c.hline(2, 10, 9, IRON)
	c.ellipse(6.5, 3, 4.5, 1.8, WOOD[2])
	c.ellipse(6.5, 3, 3, 1, WOOD[3])
	c.outline()
	return c


func crate() -> Cv:
	var c := Cv.new(13, 13)
	c.rect(1, 1, 11, 11, WOOD[1])
	c.hline(1, 1, 11, WOOD[0])
	c.rect(1, 1, 11, 2, WOOD[2])
	c.rect(1, 10, 11, 2, WOOD[2])
	c.line(2, 3, 10, 9, WOOD[2])
	c.line(2, 9, 10, 3, WOOD[0])
	c.outline()
	return c


func hay() -> Cv:
	var c := Cv.new(18, 13)
	c.rect(1, 2, 16, 10, THATCH[1])
	c.hline(1, 2, 16, THATCH[0])
	for i in range(1, 17):
		if hsh(i, 0, 70) % 3 == 0:
			c.vline(i, 3, 8, THATCH[2])
		elif hsh(i, 0, 70) % 3 == 1:
			c.vline(i, 4, 3, THATCH[0])
	c.vline(5, 2, 10, TRUNK[2])
	c.vline(12, 2, 10, TRUNK[2])
	c.hline(1, 11, 16, THATCH[3])
	c.outline()
	return c


func flowerbed(w: int, seed: int) -> Cv:
	var c := Cv.new(w + 2, 11)
	c.rect(1, 6, w, 4, SOIL[1])
	c.hline(1, 6, w, SOIL[0])
	var cols: Array = [RED[0], Color("ffd2e6"), GOLD[0], Color("c8b6ff"), CREAM]
	for i in range(2, w, 3):
		var s: int = hsh(i, seed, 80)
		var y: int = 2 + s % 2
		var pc: Color = cols[(s >> 4) % cols.size()]
		c.vline(i, y + 2, 5 - y, LEAF[2])
		c.px(i - 1, y + 3, LEAF[1])
		c.px(i, y, pc)
		c.px(i - 1, y + 1, pc)
		c.px(i + 1, y + 1, pc)
		c.px(i, y + 1, GOLD[0])
	c.outline()
	return c


# ───────────── 장면 ─────────────

var objs: Array = []


func add(c: Cv, x: int, base: int, kind: String = "") -> void:
	objs.append({"c": c, "x": x, "y": base - c.h, "base": base, "kind": kind})


func add_c(c: Cv, xc: int, base: int, kind: String = "") -> void:
	add(c, xc - c.w / 2, base, kind)


func compose(ground: Cv) -> Image:
	for o in objs:
		var c: Cv = o.c
		if o.kind == "tree":
			ground.ellipse(o.x + c.w / 2.0 + 3.0, o.base - 2.5, c.w * 0.38, 3.6, SHADOW)
			ground.ellipse(o.x + c.w / 2.0 + 1.0, o.base - 1.5, 6, 2, SHADOW)
			continue
		var sx: int = 4 if o.kind == "bld" else 2
		var sy: int = 2 if o.kind == "bld" else 1
		var from_j: float = c.h * 0.4 if o.kind == "bld" else 0.0
		for j in c.h:
			if j < from_j:
				continue
			for i in c.w:
				if c.has(i, j) and not c.has(i + sx, j + sy):
					ground.px(o.x + i + sx, o.y + j + sy, SHADOW)
		# 닿는 곳 그늘
		for i in c.w:
			for j in range(c.h - 1, -1, -1):
				if c.has(i, j):
					ground.px(o.x + i, o.y + j + 1, Color(0.06, 0.15, 0.04, 0.25))
					break
	objs.sort_custom(func(a, b): return a.base < b.base)
	var img: Image = ground.img.duplicate()
	for o in objs:
		var c: Cv = o.c
		img.blend_rect(c.img, Rect2i(0, 0, c.w, c.h), Vector2i(o.x, o.y))
	return img


func chicken(flip: bool, brown: bool) -> Cv:
	var c := Cv.new(12, 11)
	var body: Color = Color("c98a52") if brown else CREAM
	var dark: Color = Color("9e6236") if brown else PLAS[2]
	c.ellipse(6.5, 6, 3.6, 2.7, body)
	c.ellipse(4, 3.5, 1.9, 1.9, body)
	c.px(9, 3, body)
	c.px(10, 4, body)
	c.px(10, 3, dark)
	c.hline(5, 7, 3, dark)
	c.px(8, 6, dark)
	c.px(4, 1, RED[1])
	c.px(3, 1, RED[1])
	c.px(2, 4, GOLD[1])
	c.px(3, 3, IRON)
	c.px(4, 5, RED[1])
	c.px(5, 9, GOLD[1])
	c.px(7, 9, GOLD[1])
	c.px(5, 3, Color.WHITE if not brown else Color("e0a870"))
	if flip:
		c.img.flip_x()
	c.outline()
	return c


func reeds() -> Cv:
	var c := Cv.new(12, 16)
	for p in [Vector3(3, 4, 1), Vector3(6, 2, 1), Vector3(8, 5, 0), Vector3(5, 7, 0), Vector3(9, 8, 0)]:
		c.vline(int(p.x), int(p.y), 14 - int(p.y), LEAF[1] if p.z > 0 else LEAF[0])
		if p.z > 0:
			c.rect(int(p.x), int(p.y) - 3, 1, 3, TRUNK[1])
			c.px(int(p.x), int(p.y) - 3, TRUNK[0])
			c.px(int(p.x), int(p.y) - 4, LEAF[2])
	c.line(2, 14, 0, 9, LEAF[1])
	c.line(9, 14, 11, 10, LEAF[2])
	c.outline()
	return c


func apple_crate() -> Cv:
	var c := crate()
	for i in range(2, 11, 2):
		c.px(i, 1, RED[1])
		c.px(i + 1, 1, RED[2])
		c.px(i, 0, RED[0])
	c.outline()
	return c


func chalkboard() -> Cv:
	var c := Cv.new(12, 15)
	c.line(2, 13, 4, 1, WOOD[2])
	c.line(9, 13, 7, 1, WOOD[2])
	c.rect(3, 2, 6, 8, WOOD[2])
	c.rect(4, 3, 4, 6, Color("3b4a42"))
	c.hline(4, 4, 3, CREAM)
	c.hline(5, 6, 2, CREAM)
	c.px(6, 7, RED[0])
	c.outline()
	return c


func butterfly(img: Image, x: int, y: int, col: Color) -> void:
	img.set_pixel(x, y, col)
	img.set_pixel(x + 2, y, col)
	img.set_pixel(x, y + 1, col.darkened(0.25))
	img.set_pixel(x + 2, y + 1, col.darkened(0.25))
	img.set_pixel(x + 1, y + 1, IRON)


func warm_light(img: Image) -> void:
	var W: int = img.get_width()
	var H: int = img.get_height()
	for y in H:
		for x in W:
			var t: float = 1.0 - float(x + y) / float(W + H)
			var o: Color = img.get_pixel(x, y)
			img.set_pixel(x, y, o.blend(Color(1.0, 0.93, 0.72, 0.09 * t)))


func smoke(img: Image, x: int, y: int) -> void:
	var c := Cv.new(img.get_width(), img.get_height())
	c.img = img
	c.ellipse(x, y - 3, 2.5, 2, SMOKE)
	c.ellipse(x + 2, y - 8, 3.2, 2.6, Color(1, 1, 1, 0.38))
	c.ellipse(x + 1, y - 14, 3.8, 3, Color(1, 1, 1, 0.25))


func new_scene() -> Image:
	objs.clear()
	var ground := make_ground()
	add_c(manor(), 88, 104, "bld")
	add(shop(), 222, 104, "bld")
	add(shed(), 174, 192, "bld")
	# 밭
	var kinds: Array = [0, 1, 2]
	for ty in range(9, 12):
		for tx in range(2, 9):
			if tx == 5 and ty == 10:
				continue
			var k: int = kinds[ty - 9]
			if hsh(tx, ty, 90) % 6 == 0:
				k = 3
			add_c(crop(k), tx * TS + 8, ty * TS + 15)
	add_c(scarecrow(), 88, 175, "small")
	add(fence_h(122), 22, 146)
	add(fence_h(122), 22, 198)
	for y in range(156, 198, 10):
		add_c(post(), 24, y)
		add_c(post(), 143, y)
	# 나무
	add_c(tree_pine(1), 18, 58, "tree")
	add_c(tree_round(2, false), 14, 102, "tree")
	add_c(tree_pine(3), 146, 62, "tree")
	add_c(tree_pine(4), 207, 70, "tree")
	add_c(tree_round(5, true), 177, 97, "tree")
	add_c(tree_pine(6), 302, 38, "tree")
	add_c(tree_pine(7), 342, 58, "tree")
	add_c(tree_round(8, false), 326, 108, "tree")
	add_c(tree_round(9, false), 16, 224, "tree")
	add_c(bush(5, true), 112, 222, "small")
	add_c(tree_round(11, false), 340, 222, "tree")
	# 덤불 · 꽃 · 돌 · 소품
	add_c(bush(1, false), 131, 110, "small")
	add_c(bush(2, false), 206, 108, "small")
	add_c(bush(3, true), 252, 224, "small")
	add_c(bush(4, false), 230, 164, "small")
	add_c(flowerbed(24, 1), 62, 110)
	add_c(flowerbed(24, 2), 114, 110)
	add_c(lamp_post(), 150, 111, "small")
	add_c(lamp_post(), 236, 141, "small")
	add_c(signpost(), 152, 143, "small")
	add_c(chalkboard(), 250, 108, "small")
	add_c(barrel(), 292, 104, "small")
	add_c(apple_crate(), 304, 105, "small")
	add_c(crate(), 298, 110, "small")
	add_c(hay(), 238, 196, "small")
	add_c(rock(), 58, 214, "small")
	add_c(rock(), 334, 142, "small")
	add_c(stump(), 96, 214, "small")
	add_c(reeds(), 244, 186, "small")
	add_c(reeds(), 318, 184, "small")
	add_c(chicken(false, false), 192, 217, "small")
	add_c(chicken(true, true), 210, 213, "small")
	add_c(chicken(true, false), 226, 221, "small")
	var img: Image = compose(ground)
	smoke(img, 40 + 15, 16 + 6)
	smoke(img, 222 + 50, 34 + 3)
	butterfly(img, 196, 150, Color("ffd2e6"))
	butterfly(img, 60, 128, CREAM)
	butterfly(img, 120, 204, GOLD[0])
	warm_light(img)
	return img


# ───────────── 지금 그림 (같은 배치) ─────────────

func load_png(path: String) -> Image:
	var im := Image.load_from_file(ProjectSettings.globalize_path(path))
	im.convert(Image.FORMAT_RGBA8)
	return im


func old_scene() -> Image:
	var img := Image.create(MW * TS, MH * TS, false, Image.FORMAT_RGBA8)
	var tiles: Dictionary = {
		"g": load_png("res://assets/pixel/tiles/grass.png"),
		"g2": load_png("res://assets/pixel/tiles/grass2.png"),
		"p": load_png("res://assets/pixel/tiles/path.png"),
		"s": load_png("res://assets/pixel/tiles/dirt.png"),
		"w": load_png("res://assets/pixel/tiles/water.png"),
	}
	for ty in MH:
		for tx in MW:
			var t: String = ttype(tx * TS + 8, ty * TS + 8)
			if t == "g" and hsh(tx, ty, 2) % 3 == 0:
				t = "g2"
			img.blit_rect(tiles[t], Rect2i(0, 0, 16, 16), Vector2i(tx * TS, ty * TS))
	var list: Array = [
		["td/buildings/lord_hall", 88, 104], ["td/buildings/shop", 264, 104], ["td/buildings/farm", 200, 192],
		["td/objects/tree2", 18, 58], ["td/objects/tree", 14, 102], ["td/objects/tree2", 146, 62],
		["td/objects/tree2", 207, 70], ["td/objects/tree", 177, 97], ["td/objects/tree2", 302, 38],
		["td/objects/tree2", 342, 58], ["td/objects/tree", 326, 108], ["td/objects/tree", 16, 224],
		["td/objects/tree", 128, 226], ["td/objects/tree", 340, 222],
		["td/objects/rock", 58, 214], ["td/objects/rock", 334, 142],
	]
	list.sort_custom(func(a, b): return a[2] < b[2])
	for e in list:
		var im: Image = load_png("res://assets/pixel/" + e[0] + ".png")
		img.blend_rect(im, Rect2i(0, 0, im.get_width(), im.get_height()), Vector2i(e[1] - im.get_width() / 2, e[2] - im.get_height()))
	return img


func scaled(im: Image, k: int) -> Image:
	var r: Image = im.duplicate()
	r.resize(im.get_width() * k, im.get_height() * k, Image.INTERPOLATE_NEAREST)
	return r


func _init() -> void:
	build_map()
	var nw: Image = new_scene()
	var od: Image = old_scene()
	var out: String = ProjectSettings.globalize_path(DIR)
	nw.save_png(out + "new_scene.png")
	var v1: Image = Image.load_from_file(out + "v1_scene.png")
	v1.convert(Image.FORMAT_RGBA8)
	var c1: Image = scaled(v1, 3)
	var c2: Image = scaled(nw, 3)
	var cmp2 := Image.create(c1.get_width() * 2 + 72, c1.get_height() + 48, false, Image.FORMAT_RGBA8)
	cmp2.fill(Color("1c1820"))
	cmp2.blit_rect(c1, Rect2i(Vector2i.ZERO, c1.get_size()), Vector2i(24, 24))
	cmp2.blit_rect(c2, Rect2i(Vector2i.ZERO, c2.get_size()), Vector2i(48 + c1.get_width(), 24))
	cmp2.save_png(out + "compare_v1_v2_x3.png")
	scaled(nw, 4).save_png(out + "new_scene_x4.png")
	od.save_png(out + "old_scene.png")
	var k: int = 3
	var a: Image = scaled(od, k)
	var b: Image = scaled(nw, k)
	var gap: int = 24
	var cmp := Image.create(a.get_width() * 2 + gap * 3, a.get_height() + gap * 2, false, Image.FORMAT_RGBA8)
	cmp.fill(Color("1c1820"))
	cmp.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i(gap, gap))
	cmp.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(gap * 2 + a.get_width(), gap))
	cmp.save_png(out + "compare_x3.png")
	print("ok")
	quit()
