extends SceneTree
## 땅 타일 16×16 · 솟는 것(나무 · 바위 · 벽) 도트 그림 (2026-12-21 스타듀 느낌).
## godot --headless --path . --script res://tools/building_art/tiles.gd -- <tiles 폴더> <td/tiles 폴더> <td/objects 폴더>
## 타일은 이어 붙여도 이음매가 안 보이게 (좌표를 16으로 감아서) 그림.

var P: GDScript

const G := [Color("a3dc5c"), Color("78c244"), Color("5aa636"), Color("418529"), Color("2f6620")]
const GV := [Color("86cb4c"), Color("6cb43e")]
const D := [Color("ecc088"), Color("d9a467"), Color("bb854d"), Color("926036")]
const SOIL := [Color("a76c3e"), Color("88542f"), Color("663c22")]
const WATER := [Color("b4ecf7"), Color("62bde3"), Color("4597cc"), Color("336fa6")]
const FOREST := [Color("4f8a3a"), Color("3d7330"), Color("2d5a26"), Color("21451d")]
const ROCKF := [Color("b9b2a6"), Color("a29a8d"), Color("8a8276"), Color("6e675d")]
const STONE := [Color("d6cdbb"), Color("aaa08f"), Color("776f63"), Color("5a534a")]
const PLUMF := [Color("8e5a86"), Color("74456e"), Color("5a3356"), Color("432540")]
const WOOD := [Color("e0a062"), Color("bb7a42"), Color("87502b"), Color("5e3620")]
const LEAF := [Color("a6e05e"), Color("6dbb40"), Color("4a962f"), Color("326e25")]
const PINE := [Color("6fbf68"), Color("479a50"), Color("2f7840"), Color("215632")]
const TRUNK := [Color("b77a44"), Color("8c5631"), Color("643b20")]
const RED := [Color("f47c63"), Color("d6503f"), Color("a33433")]
const CREAM := Color("fdf6e2")
const GOLD := Color("ffe27a")


func _init() -> void:
	P = load(get_script().resource_path.get_base_dir() + "/paint.gd")
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var tiles_dir: String = a[0]
	var td_tiles: String = a[1]
	var td_obj: String = a[2]
	var out: Dictionary = {
		tiles_dir + "/grass.png": grass(1, false), tiles_dir + "/grass2.png": grass(2, true),
		tiles_dir + "/path.png": path(), tiles_dir + "/dirt.png": dirt(), tiles_dir + "/water.png": water(),
		tiles_dir + "/bridge.png": bridge(), tiles_dir + "/brush.png": brush(), tiles_dir + "/herb.png": herb(),
		tiles_dir + "/mushroom.png": mushroom(), tiles_dir + "/castle_ground.png": castle_ground(),
		tiles_dir + "/forest.png": forest(true), tiles_dir + "/rock.png": rock_tile(true),
		tiles_dir + "/ruin.png": ruin_tile(), tiles_dir + "/wall.png": wall_tile(),
		td_tiles + "/forest_floor.png": forest(false), td_tiles + "/rock_floor.png": rock_tile(false),
		td_obj + "/tree.png": tree_round(3), td_obj + "/tree2.png": tree_pine(5),
		td_obj + "/rock.png": rock_obj(), td_obj + "/wall.png": wall_obj(),
	}
	for path_ in out:
		var im: Image = out[path_]
		im.save_png(path_)
		print(path_.get_file(), " ", im.get_width(), "x", im.get_height())
	quit()


func hsh(x: int, y: int, s: int = 0) -> int:
	return P.hsh(x, y, s)


func new_tile(c: Color) -> Image:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	im.fill(c)
	return im


## 감아서 찍기 (이음매 없게)
func wp(im: Image, x: int, y: int, c: Color) -> void:
	im.set_pixel(posmod(x, 16), posmod(y, 16), c)


func wget(im: Image, x: int, y: int) -> Color:
	return im.get_pixel(posmod(x, 16), posmod(y, 16))


const TUFTS := [
	[".l..l", "ld.ld", "d..d."],
	["l.l", "d.d"],
	[".l.", "ldl"],
	["d.d.d", ".d.d."],
]


func tufts(im: Image, seed: int, n: int, light: Color, dark: Color, base: Color) -> void:
	for k in n:
		var s: int = hsh(seed, k, 100)
		var pat: Array = TUFTS[s % TUFTS.size()]
		var x0: int = (s >> 3) % 16
		var y0: int = (s >> 8) % 16
		for j in pat.size():
			var row: String = pat[j]
			for i in row.length():
				if row[i] == ".":
					continue
				if wget(im, x0 + i, y0 + j) != base:
					continue
				wp(im, x0 + i, y0 + j, light if row[i] == "l" else dark)


func flower(im: Image, x: int, y: int, c: Color) -> void:
	for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		wp(im, x + d.x, y + d.y, c)
	wp(im, x, y, GOLD if c != GOLD else Color("f0b43c"))
	wp(im, x, y + 2, G[3])


func grass(seed: int, flowers: bool) -> Image:
	var im := new_tile(G[1])
	tufts(im, seed, 10, G[0], G[2], G[1])
	if flowers:
		flower(im, 9, 9, CREAM)
		wp(im, 3, 4, Color("c8b6ff"))
	else:
		for d in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(3, 1)]:
			wp(im, 10 + d.x, 4 + d.y, G[3] if d.y == 1 else G[0])
	return im


func path() -> Image:
	var im := new_tile(D[1])
	for y in 16:
		for x in 16:
			var s: int = hsh(x, y, 7) % 19
			if s == 0:
				im.set_pixel(x, y, D[2])
			elif s < 3:
				im.set_pixel(x, y, D[0])
	for p in [Vector2i(3, 4), Vector2i(10, 9), Vector2i(6, 13)]:
		wp(im, p.x, p.y, STONE[0]); wp(im, p.x + 1, p.y, STONE[0])
		wp(im, p.x, p.y + 1, STONE[2]); wp(im, p.x + 1, p.y + 1, STONE[2]); wp(im, p.x + 2, p.y + 1, D[3])
	wp(im, 13, 2, D[0]); wp(im, 13, 3, D[3])
	return im


func dirt() -> Image:
	var im := new_tile(SOIL[1])
	for y in 16:
		for x in 16:
			var r: int = y % 8
			var c: Color = SOIL[1]
			if r == 0 and hsh(x >> 1, y, 9) % 3 != 0:
				c = SOIL[0]
			elif r == 6 or r == 7:
				c = SOIL[2]
			if hsh(x, y, 10) % 23 == 0:
				c = SOIL[2]
			im.set_pixel(x, y, c)
	return im


func water() -> Image:
	var im := new_tile(WATER[1])
	for y in 16:
		for x in 16:
			if hsh(x / 3, y, 12) % 7 == 0:
				im.set_pixel(x, y, WATER[2])
	for p in [Vector2i(2, 3), Vector2i(9, 7), Vector2i(4, 12), Vector2i(12, 13)]:
		for i in 3:
			wp(im, p.x + i, p.y, WATER[0] if i < 2 else WATER[1])
		wp(im, p.x + 1, p.y + 1, WATER[2])
	wp(im, 13, 3, CREAM)
	return im


func bridge() -> Image:
	var im := new_tile(WOOD[1])
	for y in 16:
		var r: int = y % 4
		for x in 16:
			var c: Color = WOOD[1]
			if r == 0:
				c = WOOD[0]
			elif r == 3:
				c = WOOD[3]
			elif (x + (y / 4) * 5) % 9 == 0:
				c = WOOD[2]
			im.set_pixel(x, y, c)
	for y in [1, 5, 9, 13]:
		im.set_pixel(2, y, Color("4a4048")); im.set_pixel(13, y, Color("4a4048"))
	return im


func brush() -> Image:
	var im := grass(4, false)
	for k in 7:
		var x: int = 1 + k * 2
		var top: int = 3 + hsh(k, 0, 13) % 5
		for y in range(top, 15):
			im.set_pixel(x, y, G[2] if y > top + 1 else G[0])
		im.set_pixel(x, 15, G[3])
		im.set_pixel(x + 1, 14, G[3])
	return im


func herb() -> Image:
	var im := grass(6, false)
	for p in [Vector2i(4, 6), Vector2i(11, 4), Vector2i(8, 12)]:
		wp(im, p.x, p.y + 1, G[3]); wp(im, p.x - 1, p.y + 2, G[2]); wp(im, p.x + 1, p.y + 2, G[2])
		wp(im, p.x, p.y + 2, G[3])
		wp(im, p.x, p.y, Color("b98cf0")); wp(im, p.x - 1, p.y, Color("8f6ae0")); wp(im, p.x + 1, p.y, Color("8f6ae0"))
		wp(im, p.x, p.y - 1, Color("d9c4ff"))
	return im


func forest(saplings: bool) -> Image:
	var im := new_tile(FOREST[1])
	for y in 16:
		for x in 16:
			var s: int = hsh(x, y, 14) % 13
			if s == 0:
				im.set_pixel(x, y, FOREST[2])
			elif s == 1:
				im.set_pixel(x, y, FOREST[0])
	tufts(im, 9, 5, FOREST[0], FOREST[3], FOREST[1])
	# 낙엽 · 작은 풀
	wp(im, 3, 11, Color("c98a3a")); wp(im, 4, 11, Color("a86a2a"))
	wp(im, 12, 6, Color("b5733a"))
	if saplings:
		for p in [Vector2i(5, 6), Vector2i(11, 12)]:
			wp(im, p.x, p.y + 1, TRUNK[1])
			for d in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(0, -2), Vector2i(-1, 0), Vector2i(1, 0)]:
				wp(im, p.x + d.x, p.y + d.y, LEAF[2] if d.y == 0 else LEAF[1])
			wp(im, p.x - 1, p.y - 2, LEAF[0])
	return im


func mushroom() -> Image:
	var im := forest(false)
	for p in [Vector2i(4, 5), Vector2i(11, 9), Vector2i(6, 12)]:
		wp(im, p.x, p.y + 1, CREAM); wp(im, p.x, p.y + 2, Color("d9ccb0"))
		for i in range(-1, 2):
			wp(im, p.x + i, p.y, RED[1])
		wp(im, p.x - 1, p.y, RED[0])
		wp(im, p.x, p.y - 1, RED[1]); wp(im, p.x + 1, p.y, RED[2])
		wp(im, p.x, p.y, CREAM)
	return im


func rock_tile(stones: bool) -> Image:
	var im := new_tile(ROCKF[1])
	for y in 16:
		for x in 16:
			var s: int = hsh(x, y, 15) % 11
			if s == 0:
				im.set_pixel(x, y, ROCKF[2])
			elif s == 1:
				im.set_pixel(x, y, ROCKF[0])
	# 금 · 작은 풀
	for k in 4:
		wp(im, 2 + k, 9 + k / 2, ROCKF[3])
	wp(im, 12, 3, G[2]); wp(im, 13, 3, G[1]); wp(im, 12, 2, G[1])
	if stones:
		for p in [Vector3(5, 5, 2.4), Vector3(11, 11, 1.8)]:
			for y in range(-3, 4):
				for x in range(-3, 4):
					var dx: float = (x + 0.5) / p.z
					var dy: float = (y + 0.5) / (p.z * 0.7)
					if dx * dx + dy * dy <= 1.0:
						wp(im, int(p.x) + x, int(p.y) + y, STONE[1] if y >= 0 else STONE[0])
			wp(im, int(p.x) - 1, int(p.y) + 2, STONE[3]); wp(im, int(p.x), int(p.y) + 2, STONE[3]); wp(im, int(p.x) + 1, int(p.y) + 2, STONE[3])
	return im


func ruin_tile() -> Image:
	var im := path()
	for p in [Vector2i(3, 3), Vector2i(10, 6), Vector2i(5, 11), Vector2i(12, 12)]:
		wp(im, p.x, p.y, STONE[0]); wp(im, p.x + 1, p.y, STONE[1])
		wp(im, p.x, p.y + 1, STONE[1]); wp(im, p.x + 1, p.y + 1, STONE[2]); wp(im, p.x + 2, p.y + 1, D[3])
	wp(im, 8, 2, G[2]); wp(im, 9, 2, G[1]); wp(im, 1, 8, G[2])
	return im


## 영주 집 앞마당: 따뜻한 돌 판석 + 틈에 풀
func castle_ground() -> Image:
	var im := new_tile(STONE[1])
	for y in 16:
		var row: int = y / 8
		var r: int = y % 8
		var off: int = (row % 2) * 4
		for x in 16:
			var c: Color = STONE[1]
			if r == 7 or (x + off) % 8 == 7:
				c = STONE[3]
			elif r == 0 or (x + off) % 8 == 0:
				c = STONE[0]
			elif r == 6 or (x + off) % 8 == 6:
				c = STONE[2]
			elif hsh(x, y, 16) % 19 == 0:
				c = STONE[2]
			im.set_pixel(x, y, c)
	wp(im, 7, 7, G[2]); wp(im, 15, 3, G[1]); wp(im, 3, 15, G[2])
	return im


func wall_tile() -> Image:
	var im := new_tile(STONE[1])
	for y in 16:
		var row: int = y / 4
		var r: int = y % 4
		var off: int = (row % 2) * 3
		for x in 16:
			var c: Color = [STONE[0], STONE[1], STONE[1], STONE[3]][r]
			if (x + off) % 6 == 0 and r != 3:
				c = STONE[3]
			elif r == 2 and hsh((x + off) / 6, row, 17) % 3 == 0:
				c = STONE[2]
			im.set_pixel(x, y, c)
	return im


# ── 솟는 것 ──

func foliage(p, circles: Array, pal: Array, seed: int) -> void:
	var m = P.new(p.W, p.H)
	for e in circles:
		m.circle(e[0], e[1], e[2], Color.WHITE, e[3])
	var layers: Array = [[0.0, 0.0, 1.0, pal[3]], [-0.6, -1.2, 0.82, pal[2]], [-1.2, -2.4, 0.6, pal[1]], [-1.8, -3.2, 0.3, pal[0]]]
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
					if dx * dx + dy * dy <= 1.0 and m.get_c(x, y).a > 0:
						p.px(x, y, L[3])
	for k in 22:
		var s: int = hsh(seed, k, 40)
		var x: int = s % p.W
		var y: int = (s >> 8) % p.H
		var here: Color = p.get_c(x, y)
		if here == pal[1] and p.get_c(x + 1, y + 1) == pal[1] and p.get_c(x - 1, y + 1) == pal[1]:
			p.px(x - 1, y + 1, pal[2]); p.px(x, y + 1, pal[2]); p.px(x + 1, y + 1, pal[2])
		elif here == pal[2] and p.get_c(x + 1, y) == pal[2]:
			p.px(x, y, pal[3])
	var src: Image = p.img.duplicate()
	for y in range(1, p.H - 1):
		for x in range(1, p.W - 1):
			if m.get_c(x, y).a == 0:
				continue
			var s: int = hsh(x, y, seed + 300) % 6
			if s == 0 and m.get_c(x, y - 1).a == 0 and src.get_pixel(x, y - 1).a == 0.0:
				p.px(x, y - 1, src.get_pixel(x, y))
			elif s == 1 and m.get_c(x - 1, y).a == 0 and src.get_pixel(x - 1, y).a == 0.0:
				p.px(x - 1, y, src.get_pixel(x, y))
			elif s == 2 and m.get_c(x + 1, y).a == 0 and src.get_pixel(x + 1, y).a == 0.0:
				p.px(x + 1, y, pal[3])


## 둥근 나무 22×32
func tree_round(seed: int) -> Image:
	var p = P.new(22, 32)
	p.rect(9, 20, 5, 10, TRUNK[1])
	p.vline(9, 20, 10, TRUNK[0])
	p.vline(13, 20, 10, TRUNK[2])
	p.px(11, 25, TRUNK[2]); p.px(11, 26, TRUNK[2])
	p.rect(7, 29, 3, 2, TRUNK[1]); p.rect(13, 29, 3, 2, TRUNK[2])
	p.hline(7, 30, 9, TRUNK[2])
	foliage(p, [[11, 12, 9, 8], [5, 14, 4, 4], [17, 14, 4, 4], [8, 7, 5, 4], [14, 7, 5, 4], [11, 19, 6, 3.5]], LEAF, seed)
	for x in range(8, 15):
		for y in range(18, 24):
			var c: Color = p.get_c(x, y)
			if c == TRUNK[0] or c == TRUNK[1] or c == TRUNK[2]:
				p.img.set_pixel(x, y, c.darkened(0.3))
				break
	for q in [Vector2i(6, 30), Vector2i(16, 30), Vector2i(7, 29)]:
		p.px(q.x, q.y, G[2])
	p.outline()
	return p.img


## 뾰족한 나무 22×32
func tree_pine(seed: int) -> Image:
	var p = P.new(22, 32)
	p.rect(9, 25, 4, 6, TRUNK[1]); p.vline(9, 25, 6, TRUNK[0]); p.vline(12, 25, 6, TRUNK[2])
	for t in [[13, 27, 10], [7, 20, 8], [2, 13, 5]]:
		var ay: int = t[0]
		var by: int = t[1]
		var hw: int = t[2]
		p.poly([Vector2(11, ay), Vector2(11 + hw + 0.5, by), Vector2(11 - hw - 0.5, by)], PINE[2])
		for y in range(ay, by + 1):
			for x in range(0, 11):
				if p.get_c(x, y) == PINE[2]:
					p.px(x, y, PINE[1])
		for y in range(ay, by + 1):
			for x in range(0, 22):
				if p.get_c(x, y).a > 0 and p.get_c(x - 1, y).a == 0:
					p.px(x, y, PINE[0])
					break
			for x in range(21, -1, -1):
				if p.get_c(x, y).a > 0 and p.get_c(x + 1, y).a == 0:
					p.px(x, y, PINE[3])
					break
		for i in range(-hw, hw + 1):
			if (i + hw) % 3 == 1:
				p.px(11 + i, by, PINE[3])
		for k in 3:
			var s: int = hsh(seed, k + ay, 50)
			var x: int = 11 - hw / 2 + s % maxi(hw, 1)
			var y: int = ay + 3 + (s >> 6) % maxi(by - ay - 4, 1)
			if p.get_c(x, y) == PINE[1] or p.get_c(x, y) == PINE[2]:
				p.px(x, y, PINE[3]); p.px(x - 1, y - 1, PINE[3])
	p.px(11, 1, PINE[0])
	p.outline()
	return p.img


## 바위 16×14
func rock_obj() -> Image:
	var p = P.new(16, 14)
	p.circle(8, 8.5, 6.5, STONE[2], 4.5)
	p.circle(7.5, 7.5, 5.6, STONE[1], 3.8)
	p.circle(6.5, 6.2, 3.2, STONE[0], 2.0)
	p.px(10, 7, STONE[2]); p.px(11, 8, STONE[2]); p.px(10, 9, STONE[3])
	p.hline(4, 12, 9, STONE[3])
	p.px(3, 11, G[2]); p.px(13, 11, G[1]); p.px(12, 12, G[2])
	p.circle(13, 11.5, 1.6, STONE[1], 1.2); p.px(12, 11, STONE[0])
	p.outline()
	return p.img


## 벽 16×26 (위 돌 덮개 + 앞면 돌)
func wall_obj() -> Image:
	var p = P.new(16, 26)
	p.rect(1, 2, 14, 8, STONE[0])
	for j in range(2, 10):
		for i in range(1, 15):
			if hsh(i / 3, j / 2, 60) % 4 == 0:
				p.px(i, j, STONE[1])
	p.hline(1, 9, 14, STONE[2])
	p.wall_stone(1, 10, 14, 15, [STONE[0], STONE[1], STONE[2]])
	p.px(3, 12, G[1]); p.px(4, 12, G[2]); p.px(12, 20, G[1]); p.px(11, 21, G[2])
	p.outline()
	return p.img
