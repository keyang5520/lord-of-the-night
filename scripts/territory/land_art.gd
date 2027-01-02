class_name LandArt
extends RefCounted
## 폐허 지도의 어두운 숲 · 흙길 그림 (C-210). 안 열린 땅은 단계마다 지도 한 장 그림으로 한 번만 구워 두고 (칸 16px), 화면은 그것을 펼쳐 그림.
## 흙길 = 영주 집 앞 → 갈림길 → 숲속 (꾸미기, 걷는 속도는 그대로). 갈림길에서 좌우로도 갈라져 숲으로 사라짐.

const CELL: int = 16
## 지도 밖까지 그리는 숲 (칸)
const EDGE: int = 24
## 갈림길에서 숲속으로 보이는 길 (칸): 남쪽 · 좌우
const SOUTH: int = 14
const SIDE: int = 11
## 열린 땅에서 멀수록 어두워지는 칸 수 · 바닥과 나무의 밝기 (가까움 → 멂)
const FADE: float = 11.0
const FLOOR_DARK: Vector2 = Vector2(0.3, 0.93)
## 열린 땅에 붙은 이 칸까지는 풀 바닥 (경계가 네모나게 끊겨 보이지 않게)
const GRASS_RIM: int = 3
const TREE_LIGHT: Array[float] = [0.62, 0.48, 0.36, 0.25, 0.16]
const NIGHT_BLUE: Color = Color(0.03, 0.06, 0.09)

## 담아 두는 숲 그림 수 (한 장이 커서)
const KEEP: int = 3

static var _forests: Dictionary = {}
static var _trails: Dictionary = {}


## 이 단계의 흙길 칸 {칸: true}
static func trail(map: TerritoryMapData, stage: int, sides: Array) -> Dictionary:
	var key: String = "%s:%d:%s" % [map.id, stage, ",".join(sides)]
	if _trails.has(key):
		return _trails[key]
	var out: Dictionary = {}
	var cross: Rect2i = map.crossroad_at(stage, sides)
	var x0: int = cross.position.x + 1
	for y in range(map.castle_rect().end.y, cross.end.y + SOUTH):
		var sway: int = roundi(sin(y * 0.55) * 0.8) if y > cross.end.y + 1 else 0
		for x in range(x0 + sway, x0 + sway + 2):
			out[Vector2i(x, y)] = true
	for y in range(cross.position.y, cross.end.y):
		for x in range(cross.position.x, cross.end.x):
			out[Vector2i(x, y)] = true
	for d in range(1, SIDE):
		out[Vector2i(cross.position.x - d, cross.position.y + 1)] = true
		out[Vector2i(cross.end.x - 1 + d, cross.position.y + 1)] = true
	_trails[key] = out
	return out


## 안 열린 땅 그림 (열린 칸은 투명, 나무 꼭대기만 걸침). 그림 (0, 0) = 칸 (−EDGE, −EDGE). 그림을 못 읽으면 null
static func forest(map: TerritoryMapData, stage: int, sides: Array) -> Texture2D:
	var key: String = "%s:%d:%s" % [map.id, stage, ",".join(sides)]
	if not _forests.has(key):
		while _forests.size() >= KEEP:
			_forests.erase(_forests.keys()[0])
		var img: Image = _bake(map, stage, sides)
		_forests[key] = ImageTexture.create_from_image(img) if img != null else null
	return _forests[key]


## 나무 없는 숲 바닥 그림 (풀 · 흙길 · 어둠, C-308): 승급 연출에서 나무를 하나씩 따로 그릴 때만 굽고, 담아 두지 않음 (연출이 끝나면 놓아줌)
static func forest_floor(map: TerritoryMapData, stage: int, sides: Array) -> Texture2D:
	var img: Image = _bake(map, stage, sides, false)
	return ImageTexture.create_from_image(img) if img != null else null


## 어두운 숲의 나무 목록 (C-308, 위 줄부터): 2×2칸마다 하나, 길 위는 비움.
## {cell: 2×2칸 왼쪽 위 칸, tex: "tree" | "tree2", light: 밝기, foot: 발 자리 (구운 그림의 픽셀), h: 나무마다 다른 수}. _bake도 이 목록으로 그림
static func forest_trees(map: TerritoryMapData, stage: int, sides: Array) -> Array[Dictionary]:
	var size: Vector2i = map.size() + Vector2i(EDGE, EDGE) * 2
	var depth: PackedInt32Array = _depths(map, stage, sides, size)
	var path: Dictionary = trail(map, stage, sides)
	var out: Array[Dictionary] = []
	for y in range(0, size.y - 1, 2):
		for x in range(0, size.x - 1, 2):
			var d: int = depth[y * size.x + x]
			var cell := Vector2i(x, y) - Vector2i(EDGE, EDGE)
			if d == 0 or path.has(cell) or path.has(cell + Vector2i(1, 0)) or path.has(cell + Vector2i(0, 1)) or path.has(cell + Vector2i(1, 1)):
				continue
			var h: int = absi(cell.x * 7349 + cell.y * 9151)
			var jitter := Vector2i(h % 9 - 4, (h / 11) % 7 - 3)
			out.append({"cell": cell, "tex": "tree" if h % 4 != 0 else "tree2", "light": TREE_LIGHT[mini((d - 1) / 2, TREE_LIGHT.size() - 1)],
				"shade": mini((d - 1) / 2, TREE_LIGHT.size() - 1), "foot": Vector2i(x + 1, y + 2) * CELL + jitter, "h": h})
	return out


## 구운 그림의 픽셀 자리 → 칸 (소수)
static func px_to_cell(px: Vector2) -> Vector2:
	return px / float(CELL) - Vector2(EDGE, EDGE)


static func _bake(map: TerritoryMapData, stage: int, sides: Array, with_trees: bool = true) -> Image:
	var floor_img: Image = _image(PixelArt.td("tiles", "forest_floor"))
	var grass_img: Image = _image(PixelArt.tile("grass"))
	var trees: Array[Image] = [_image(PixelArt.td_object("tree")), _image(PixelArt.td_object("tree2"))]
	if floor_img == null or grass_img == null or trees.has(null):
		return null
	var size: Vector2i = map.size() + Vector2i(EDGE, EDGE) * 2
	var out := Image.create_empty(size.x * CELL, size.y * CELL, false, Image.FORMAT_RGBA8)
	var depth: PackedInt32Array = _depths(map, stage, sides, size)
	var path: Dictionary = trail(map, stage, sides)
	var paint := func(r: Rect2, col: Color) -> void: out.fill_rect(Rect2i(r), col)
	for y in size.y:
		for x in size.x:
			var d: int = depth[y * size.x + x]
			if d == 0:
				continue
			var at := Vector2i(x, y) * CELL
			var cell := Vector2i(x, y) - Vector2i(EDGE, EDGE)
			if path.has(cell):
				RoadArt.paint(paint, Rect2(at, Vector2(CELL, CELL)), "dirt", cell, func(dir: Vector2i) -> bool: return path.has(cell + dir))
			else:
				out.blit_rect(grass_img if d <= GRASS_RIM else floor_img, Rect2i(0, 0, CELL, CELL), at)
	# 어둠: 열린 땅에서 멀수록 짙게 (칸마다 반투명 네모 한 장)
	var shades: Array[Image] = []
	for d in int(FADE) + 1:
		var shade := Image.create_empty(CELL, CELL, false, Image.FORMAT_RGBA8)
		shade.fill(Color(NIGHT_BLUE, lerpf(FLOOR_DARK.x, FLOOR_DARK.y, d / FADE)))
		shades.append(shade)
	for y in size.y:
		for x in size.x:
			var d: int = depth[y * size.x + x]
			if d > 0:
				out.blend_rect(shades[mini(d - 1, shades.size() - 1)], Rect2i(0, 0, CELL, CELL), Vector2i(x, y) * CELL)
	if not with_trees:
		return out
	# 나무: 2×2칸마다 하나, 위 줄부터. 길 위는 비움 (forest_trees)
	var tinted: Array[Array] = []
	for light: float in TREE_LIGHT:
		tinted.append(trees.map(func(t: Image) -> Image: return _darker(t, light)))
	for entry: Dictionary in forest_trees(map, stage, sides):
		var tree: Image = tinted[int(entry.shade)][0 if String(entry.tex) == "tree" else 1]
		out.blend_rect(tree, Rect2i(Vector2i.ZERO, tree.get_size()), (entry.foot as Vector2i) - Vector2i(tree.get_width() / 2, tree.get_height()))
	return out


## 숲 나무의 색 (밝기 → 곱할 색, _darker와 같은 식)
static func tree_tint(light: float, alpha: float = 1.0) -> Color:
	return Color(light * 0.9, light, minf(light * 1.15, 1.0), alpha)


## 열린 땅까지 몇 칸 (0 = 열린 땅)
static func _depths(map: TerritoryMapData, stage: int, sides: Array, size: Vector2i) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(size.x * size.y)
	out.fill(-1)
	var line: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			if map.opens(Vector2i(x, y) - Vector2i(EDGE, EDGE), stage, sides):
				out[y * size.x + x] = 0
				line.append(Vector2i(x, y))
	var i: int = 0
	while i < line.size():
		var c: Vector2i = line[i]
		i += 1
		for dir: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + dir
			if n.x >= 0 and n.y >= 0 and n.x < size.x and n.y < size.y and out[n.y * size.x + n.x] < 0:
				out[n.y * size.x + n.x] = out[c.y * size.x + c.x] + 1
				line.append(n)
	return out


static func _image(tex: Texture2D) -> Image:
	var img: Image = tex.get_image() if tex != null else null
	if img == null:
		return null
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	return img


static func _darker(img: Image, light: float) -> Image:
	var out: Image = img.duplicate()
	for y in out.get_height():
		for x in out.get_width():
			var c: Color = out.get_pixel(x, y)
			out.set_pixel(x, y, Color(c.r * light * 0.9, c.g * light, c.b * minf(light * 1.15, 1.0), c.a))
	return out


## 돌 칸 그림 (폐허 지도: 바위 대신 무너진 담 · 기둥 · 돌무더기가 섞임)
static func rock_art(map: TerritoryMapData, cell: Vector2i) -> Texture2D:
	if map.land.is_empty():
		return PixelArt.td_object("rock")
	var pick: Array[String] = ["ruin_wall", "rock", "ruin_pillar", "ruin_wall2", "ruin_rubble"]
	return PixelArt.td_object(pick[absi(cell.x * 13 + cell.y * 29) % pick.size()])


static var _glow: GradientTexture2D = null


## 불빛 번짐 (가운데 밝고 둘레로 사라지는 동그라미)
static func glow() -> Texture2D:
	if _glow == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow
