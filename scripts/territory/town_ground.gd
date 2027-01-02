class_name TownGround
extends RefCounted
## 낮 영지의 땅: 얼룩진 풀밭 · 가장자리가 구불한 흙길 · 문 앞 닳은 흙 · 그림자.
## 풀밭은 48칸마다 되풀이되는 그림 한 장 (tools/building_art/day_ground.gd). 흙길은 이웃 여덟 칸을 보고 칸 그림을 만들어 담아 둠
## (같은 이웃 · 같은 자리 무늬면 다시 씀). 그림자는 그림을 눕혀 어둡게 그린 것이라 건물 · 나무가 바뀌면 바로 따라감.

const CELL: int = 16
## 풀밭 그림 한 변 (칸)
const PATCH: int = 48
## 흙길 무늬가 되풀이되는 칸
const WAVE: int = 4
const DIRT: Array[Color] = [Color("7a5238"), Color("98693f"), Color("b88650"), Color("cfa265"), Color("e0b97d"), Color("f0d5a0")]
const GRASS_EDGE: Color = Color("41864a")
const AROUND: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1)]
## 그림자: 해는 왼쪽 앞. 그림을 오른쪽 뒤로 눕힘 (높이 1에 가로 · 세로)
const LEAN := Vector2(0.42, 0.26)
const SHADOW: Color = Color(0.05, 0.1, 0.22, 0.32)
## 바닥에 깔린 건물 (그림자 · 문 앞 흙 없음)
const FLAT: Array[String] = ["farm", "training_yard", "fishing_hut", "flowerbed", "plaza"]

static var _waves: Array[PackedFloat32Array] = []
static var _cells: Dictionary = {}
static var _textures: Dictionary = {}
static var _doors: Dictionary = {}


static func grass() -> Texture2D:
	return PixelArt.td("tiles", "day_grass")


## 풀밭 그림에서 이 칸의 자리 (픽셀)
static func grass_at(cell: Vector2i) -> Rect2i:
	return Rect2i(Vector2i(posmod(cell.x, PATCH), posmod(cell.y, PATCH)) * CELL, Vector2i(CELL, CELL))


## 흙길 한 칸 (풀이 파고든 곳은 투명). same(방향) = 그 쪽도 흙길인가
static func dirt_image(cell: Vector2i, same: Callable) -> Image:
	return _dirt(_key(cell, same))


static func dirt(cell: Vector2i, same: Callable) -> Texture2D:
	var key: int = _key(cell, same)
	if not _textures.has(key):
		_textures[key] = ImageTexture.create_from_image(_dirt(key))
	return _textures[key]


static func _key(cell: Vector2i, same: Callable) -> int:
	var sides: int = 0
	for i in AROUND.size():
		if same.call(AROUND[i]):
			sides |= 1 << i
	for i in 4:  # 모서리는 양옆이 다 길일 때만 뜻이 있음
		if not (sides & (1 << i) and sides & (1 << ((i + 1) % 4))):
			sides &= ~(1 << (4 + i))
	return sides * WAVE * WAVE + posmod(cell.y, WAVE) * WAVE + posmod(cell.x, WAVE)


static func _dirt(key: int) -> Image:
	if _cells.has(key):
		return _cells[key]
	var sides: int = key / (WAVE * WAVE)
	var from := Vector2i(key % WAVE, (key / WAVE) % WAVE) * CELL
	var img := Image.create_empty(CELL, CELL, false, Image.FORMAT_RGBA8)
	for y in CELL:
		for x in CELL:
			var at: int = (from.y + y) * CELL * WAVE + from.x + x
			var bite: float = 0.4 + _wave(0)[at] * 4.2  # 풀이 파고드는 깊이
			var deep: float = _depth(sides, x + 0.5, y + 0.5)
			if deep < bite:
				continue
			if deep < bite + 1.0:
				img.set_pixel(x, y, GRASS_EDGE.lerp(DIRT[1], 0.5))
			elif deep < bite + 2.0 and not sides & 1 and y < CELL / 2:
				img.set_pixel(x, y, DIRT[1])
			else:
				img.set_pixel(x, y, DIRT[clampi(roundi(2.9 + (_wave(1)[at] - 0.5) * 2.3 + (_wave(2)[at] - 0.5) * 1.1), 1, 4)])
	_cells[key] = img
	return img


## 길 가장자리에서 얼마나 안쪽인가 (점). 바깥 모서리는 둥글게
static func _depth(sides: int, x: float, y: float) -> float:
	var near: Array[float] = [y, CELL - x, CELL - y, x]
	var deep: float = 99.0
	for i in 4:
		if not sides & (1 << i):
			deep = minf(deep, near[i])
	for i in 4:
		var a: float = near[i]
		var b: float = near[(i + 1) % 4]
		var open_a: bool = not sides & (1 << i)
		var open_b: bool = not sides & (1 << ((i + 1) % 4))
		if open_a and open_b and a < 7.0 and b < 7.0:
			deep = minf(deep, 7.0 - Vector2(7.0 - a, 7.0 - b).length())
		elif not open_a and not open_b and not sides & (1 << (4 + i)):
			deep = minf(deep, Vector2(a, b).length())
	return deep


## 되풀이되는 얼룩 셋: 0 가장자리 · 1 큰 얼룩 · 2 잔 얼룩
static func _wave(i: int) -> PackedFloat32Array:
	if _waves.is_empty():
		for knots: int in [9, 6, 16]:
			_waves.append(_noise(CELL * WAVE, knots, knots * 7))
	return _waves[i]


static func _noise(side: int, knots: int, salt: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var g := PackedFloat32Array()
	for i in knots * knots:
		g.append(rng.randf())
	var out := PackedFloat32Array()
	out.resize(side * side)
	for y in side:
		var gy: float = float(y) * knots / side
		var y0: int = int(gy)
		for x in side:
			var gx: float = float(x) * knots / side
			var x0: int = int(gx)
			var fx: float = smoothstep(0.0, 1.0, gx - x0)
			var x1: int = (x0 + 1) % knots
			var up: float = lerpf(g[y0 * knots + x0], g[y0 * knots + x1], fx)
			var down: float = lerpf(g[(y0 + 1) % knots * knots + x0], g[(y0 + 1) % knots * knots + x1], fx)
			out[y * side + x] = lerpf(up, down, smoothstep(0.0, 1.0, gy - y0))
	return out


## 문 앞 닳은 흙 (건물 폭 wide칸): 그림 한가운데 = 건물 아래 가운데
static func door(wide: int, uid: int) -> Texture2D:
	var key: int = wide * 4 + posmod(uid, 4)
	if not _doors.has(key):
		var side: int = CELL * WAVE
		var size := Vector2i(wide * CELL + 8, 36)
		var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
		for y in size.y:
			for x in size.x:
				var at: int = (y + posmod(uid, 4) * 13) % side * side + (x + posmod(uid, 4) * 29) % side
				var worn: float = 1.05 - Vector2((x - size.x / 2.0) / (wide * 8.0), (y - size.y / 2.0 + 2.0) / 15.0).length() * 0.8 + (_wave(0)[at] - 0.5) * 0.5
				if worn > 0.5:
					img.set_pixel(x, y, DIRT[clampi(roundi(2.9 + (_wave(1)[at] - 0.5) * 2.3 + (_wave(2)[at] - 0.5) * 1.1), 1, 4)])
				elif worn > 0.42:
					img.set_pixel(x, y, GRASS_EDGE.lerp(DIRT[1], 0.5))
		_doors[key] = ImageTexture.create_from_image(img)
	return _doors[key]


## 그림자 하나: 그림을 발밑에서 오른쪽 뒤로 눕혀 그림. lift = 발밑에서 위로 얼마 (화면 점)
static func shadow(ci: CanvasItem, tex: Texture2D, rect: Rect2, lift: float, alpha: float = 1.0) -> void:
	if tex == null or alpha <= 0.0:
		return
	var down := Vector2(-LEAN.x, LEAN.y)
	ci.draw_set_transform_matrix(Transform2D(Vector2.RIGHT, down, Vector2(rect.position.x, rect.end.y - lift) - down * rect.size.y))
	ci.draw_texture_rect(tex, Rect2(Vector2.ZERO, rect.size), false, Color(SHADOW, SHADOW.a * alpha))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
