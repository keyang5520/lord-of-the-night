extends SceneTree
## 땅 타일 16×16 · 솟는 것(나무 · 바위 · 벽) 도트 그림 (2026-12-21 스타듀 느낌).
## godot --headless --path . --script res://tools/building_art/tiles.gd -- <tiles 폴더> <td/tiles 폴더> <td/objects 폴더>
## 타일은 이어 붙여도 이음매가 안 보이게 (좌표를 16으로 감아서) 그림.

var P: GDScript

## 2026-12-22 새 느낌: 바탕은 한 색으로 조용하게, 무늬는 몇 개만 크게
const G := [Color("5fbe56"), Color("3f9a48"), Color("48a64c"), Color("2c7a46"), Color("24604a")]
const D := [Color("cf9a70"), Color("b57f5c"), Color("96634e"), Color("7c4e44")]
const SOIL := [Color("8a5444"), Color("6e3f3a"), Color("52292e")]
const WATER := [Color("8fe0f0"), Color("3f9ad8"), Color("3487c6"), Color("2a5fa8")]
const FOREST := [Color("2f7a46"), Color("256a40"), Color("1c5546"), Color("17443c")]
const ROCKF := [Color("8d86a0"), Color("756e8a"), Color("666079"), Color("4c4660")]
const STONE := [Color("b9b2c8"), Color("8d86a0"), Color("5d5670"), Color("3a3148")]
const WOOD := [Color("c07a48"), Color("95583b"), Color("6b3a2e"), Color("44222a")]
const LEAF := [Color("6cc858"), Color("3fa050"), Color("2a7a4a"), Color("1c5546")]
const TRUNK := [Color("95583b"), Color("6b3a2e"), Color("44222a")]
const RED := [Color("f06a5c"), Color("d0404a"), Color("8e2238")]
const CREAM := Color("fff4dc")
const GOLD := Color("ffd75e")
const OUTL := Color("1b1020")


func _init() -> void:
	P = load(get_script().resource_path.get_base_dir() + "/paint.gd")
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var tiles_dir: String = a[0]
	var td_tiles: String = a[1]
	var td_obj: String = a[2]
	var out: Dictionary = {
		tiles_dir + "/grass.png": grass(1, false), tiles_dir + "/grass2.png": grass(2, true), tiles_dir + "/grass3.png": grass(3, false),
		tiles_dir + "/path.png": path(), tiles_dir + "/dirt.png": dirt(), tiles_dir + "/water.png": water(),
		tiles_dir + "/bridge.png": bridge(), tiles_dir + "/brush.png": brush(), tiles_dir + "/herb.png": herb(),
		tiles_dir + "/mushroom.png": mushroom(), tiles_dir + "/castle_ground.png": castle_ground(),
		tiles_dir + "/forest.png": forest(true), tiles_dir + "/rock.png": rock_tile(true),
		tiles_dir + "/ruin.png": ruin_tile(), tiles_dir + "/wall.png": wall_tile(),
		td_tiles + "/forest_floor.png": forest(false), td_tiles + "/rock_floor.png": rock_tile(false),
		td_obj + "/wall.png": wall_obj(),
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


func wrect(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for j in h:
		for i in w:
			wp(im, x + i, y + j, c)


## 둥근 얼룩 (모서리 깎은 네모)
func blob(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	wrect(im, x + 1, y, w - 2, h, c); wrect(im, x, y + 1, w, h - 2, c)


func tuft(im: Image, x: int, y: int, c: Color) -> void:
	wrect(im, x, y, 1, 2, c); wrect(im, x + 2, y - 1, 1, 3, c)


## 풀: 1 = 민무늬 · 2 = 꽃 한 송이 + 풀포기 · 3 = 밝은 얼룩 + 풀포기
func grass(kind: int, _flowers: bool) -> Image:
	var im := new_tile(G[1])
	match kind:
		2:
			tuft(im, 3, 11, G[3])
			wrect(im, 10, 5, 3, 1, CREAM); wrect(im, 11, 4, 1, 3, CREAM); wp(im, 11, 5, GOLD); wp(im, 11, 7, G[3])
		3:
			blob(im, 2, 3, 11, 5, G[2])
			tuft(im, 10, 11, G[3])
	return im


func path() -> Image:
	var im := new_tile(D[1])
	blob(im, 2, 3, 5, 3, D[2]); blob(im, 9, 10, 4, 3, D[2])
	wrect(im, 11, 4, 2, 1, D[0]); wrect(im, 3, 12, 2, 1, D[0])
	return im


func dirt() -> Image:
	var im := new_tile(SOIL[1])
	for y in [0, 8]:
		wrect(im, 0, y, 16, 2, SOIL[0]); wrect(im, 0, y + 6, 16, 2, SOIL[2])
	return im


func water() -> Image:
	var im := new_tile(WATER[1])
	wrect(im, 2, 4, 5, 1, WATER[0]); wrect(im, 10, 11, 4, 1, WATER[0])
	wrect(im, 9, 3, 4, 1, WATER[2]); wrect(im, 1, 12, 5, 1, WATER[2])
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
	var im := grass(1, false)
	for k in 5:
		var x: int = 1 + k * 3
		var top: int = 4 + hsh(k, 0, 13) % 4
		wrect(im, x, top, 2, 15 - top, G[3]); wrect(im, x, top, 1, 3, G[0])
	return im


func herb() -> Image:
	var im := grass(1, false)
	for p in [Vector2i(4, 5), Vector2i(11, 3), Vector2i(8, 11)]:
		wrect(im, p.x, p.y + 2, 1, 3, G[4]); wrect(im, p.x - 1, p.y + 3, 3, 1, G[3])
		wrect(im, p.x - 1, p.y, 3, 2, Color("8f5ad8")); wp(im, p.x, p.y - 1, Color("c69bff")); wp(im, p.x - 1, p.y, Color("c69bff"))
	return im


func forest(saplings: bool) -> Image:
	var im := new_tile(FOREST[1])
	blob(im, 1, 2, 7, 4, FOREST[2]); blob(im, 9, 9, 6, 4, FOREST[2])
	tuft(im, 11, 4, FOREST[3]); tuft(im, 3, 12, FOREST[0])
	if saplings:
		for p in [Vector2i(5, 6), Vector2i(11, 12)]:
			wrect(im, p.x, p.y + 1, 1, 2, TRUNK[1])
			blob(im, p.x - 2, p.y - 3, 5, 4, LEAF[2]); wrect(im, p.x - 1, p.y - 3, 2, 2, LEAF[1])
	return im


func mushroom() -> Image:
	var im := forest(false)
	for p in [Vector2i(4, 5), Vector2i(11, 9), Vector2i(6, 12)]:
		wrect(im, p.x, p.y + 1, 1, 2, CREAM)
		wrect(im, p.x - 1, p.y, 3, 1, RED[1]); wp(im, p.x, p.y - 1, RED[0]); wp(im, p.x + 1, p.y, RED[2])
	return im


func rock_tile(stones: bool) -> Image:
	var im := new_tile(ROCKF[1])
	blob(im, 2, 9, 7, 4, ROCKF[2]); wrect(im, 10, 3, 3, 1, ROCKF[0]); wrect(im, 9, 4, 2, 1, ROCKF[3])
	if stones:
		blob(im, 3, 3, 6, 5, STONE[2]); blob(im, 3, 3, 5, 3, STONE[0])
		blob(im, 10, 9, 5, 4, STONE[2]); blob(im, 10, 9, 4, 3, STONE[0])
	return im


func ruin_tile() -> Image:
	var im := path()
	for p in [Vector2i(3, 2), Vector2i(10, 6), Vector2i(4, 11)]:
		blob(im, p.x, p.y, 5, 4, STONE[2]); blob(im, p.x, p.y, 4, 3, STONE[1])
	return im


## 영주 집 앞마당: 큰 돌 판석
func castle_ground() -> Image:
	var im := new_tile(STONE[1])
	for row in 2:
		var off: int = row * 4
		wrect(im, 0, row * 8 + 7, 16, 1, STONE[2])
		for k in 2:
			wrect(im, off + k * 8 + 7, row * 8, 1, 8, STONE[2])
			wrect(im, off + k * 8, row * 8, 6, 1, STONE[1].lerp(STONE[0], 0.5))
	return im


func wall_tile() -> Image:
	var im := new_tile(STONE[1])
	for row in 2:
		wrect(im, 0, row * 8, 16, 1, STONE[0]); wrect(im, 0, row * 8 + 7, 16, 1, STONE[3])
		for k in 2:
			wrect(im, row * 4 + k * 8 + 7, row * 8, 1, 8, STONE[3])
	return im


# ── 솟는 것 ──

## 벽 16×26 (위 돌 덮개 + 앞면 돌)
func wall_obj() -> Image:
	var p = P.new(16, 26, 1)
	p.rect(1, 2, 14, 7, STONE[0]); p.hline(1, 2, 14, STONE[0].lightened(0.2)); p.vline(8, 2, 7, STONE[1])
	p.hline(1, 9, 14, STONE[3])
	p.wall_stone(1, 10, 14, 15, [STONE[0], STONE[1], STONE[2]])
	p.outline()
	return p.img
