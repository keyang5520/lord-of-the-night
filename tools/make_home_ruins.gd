## 폐허 영지 96×60 한 장 (C-210, 성벽 지도 home_walled를 대신함). 한가운데 영주 집(C 8×8), 둘레는 어두운 숲.
## 땅은 영지 단계마다 한 겹씩 열림 (land "1" · "2" · "3"), 단계마다 흙길 끝 갈림길(crossroads 4×2 = 밤 사냥 출발)이 더 남쪽으로.
## 열린 땅 안에 나무 칸(F) · 돌 칸(R, 무너진 담 · 기둥 그림) · 잔해(폐허 4×4)를 흩어 놓음 (고정 씨앗, 2×2칸 덩어리 = 그림 하나).
## 헐린 집터 (5×4, C-343)는 자리가 정해져 있고 맨 뒤에 덧붙임 (먼저 놓으면 고정 씨앗의 나무 자리가 다 바뀜).
## 비워 두는 땅: 영주 집 · 시작 마을 자리 둘레, 영주 집 ↔ 갈림길 흙길, 갈림길 둘레.
## 실행: Godot --headless --path . --script res://tools/make_home_ruins.gd   → data/territory/home_ruins.tres
## 미리보기 그림도 같이: docs/art/preview/home-ruins.svg
extends SceneTree

const W: int = 96
const H: int = 60
const CASTLE := Rect2i(W / 2 - 4, H / 2 - 4, 8, 8)
## 시작 마을 (영주 집 기준 건축소 −7,+1, 4×4 — 영주 집과 3칸 띄움) + 그 오른쪽 빈 땅
const START := Rect2i(CASTLE.position.x - 7, CASTLE.position.y + 1, 26, 4)
const START_MARGIN: int = 4
const CASTLE_MARGIN: int = 6
const SEED: int = 20261222
## 단계마다 열린 땅의 반지름 (가로, 세로 칸) · 갈림길 맨 윗줄 (임시, C-004)
const RADIUS: Array[Vector2] = [Vector2(28.5, 18), Vector2(38, 24), Vector2(46.5, 29)]
const CROSS_Y: Array[int] = [45, 51, 55]
## 열린 땅 모양: 네모와 타원 사이 (2 = 타원) · 가장자리 들쭉날쭉한 칸 수
const ROUND: float = 2.6
const ROUGH: float = 3.0
## 단계마다 새로 열리는 땅의 양: 나무 칸 · 돌 칸 · 잔해 (임시, C-004)
const TREES: Array[int] = [160, 200, 240]
const ROCKS: Array[int] = [88, 100, 120]
const RUINS: Array[int] = [6, 5, 6]
const RUIN_GAP: float = 9.0
## 헐린 집터 (C-343): 왼쪽 위 칸, 모두 1단계 땅
const PLOTS: Array[Vector2i] = [Vector2i(57, 24), Vector2i(33, 36), Vector2i(56, 39), Vector2i(31, 23)]
const PLOT_SIZE := Vector2i(5, 4)
## 잔해 그림 (assets/pixel/td/buildings)
const RUIN_ART: Array[String] = ["ruin", "ruin_hall", "ruin_arch"]
## 잔해 보상 (day-play.md 9-1 값을 돌려 씀, 임시)
const RUIN_LOOT: Array = [
	{"gold": 10, "steel": 2}, {"potion_small": 1, "whetstone": 1}, {"gold": 15},
	{"steel": 3}, {"potion_small": 1, "gold": 5}, {"whetstone": 1, "steel": 1},
]

var _g: Array[Array] = []
var _land: Array[Array] = []
var _rng := RandomNumberGenerator.new()
var _ruin_cells: Dictionary = {}


func _init() -> void:
	_rng.seed = SEED
	_make_land()
	for y in H:
		var row: Array[String] = []
		for x in W:
			row.append("C" if CASTLE.has_point(Vector2i(x, y)) else ".")
		_g.append(row)
	var ruins: Array[Dictionary] = []
	for s in 3:
		_place_ruins(ruins, s)
	for s in 3:
		_scatter("F", TREES[s], s, 5)
		_scatter("R", ROCKS[s], s, 2)
	if not _add_plots(ruins):
		quit(1)
		return
	var m := TerritoryMapData.new()
	m.id = "home_ruins_96"
	m.display_name = "영지"
	m.rows = _joined(_g)
	m.land = _joined(_land)
	m.crossroads = [_cross(0), _cross(1), _cross(2)]
	m.ruins = ruins
	m.zones = []
	m.start_village = [{"id": "carpenter", "x": -7, "y": 1}]
	var err: int = ResourceSaver.save(m, "res://data/territory/home_ruins.tres")
	_save_preview(m)
	print("home_ruins.tres: %s (%d×%d) · 땅 %d → %d → %d칸 · 잔해 %d" % ["ok" if err == OK else "오류 %d" % err, W, H, m.land_cells(1), m.land_cells(2), m.land_cells(3), ruins.size()])
	quit()


func _joined(grid: Array[Array]) -> PackedStringArray:
	var out := PackedStringArray()
	for row in grid:
		out.append("".join(PackedStringArray(row)))
	return out


func _cross(s: int) -> Rect2i:
	return Rect2i(W / 2 - 2, CROSS_Y[s], 4, 2)


## 칸마다 열리는 단계. 2×2칸씩 정함 (숲 나무 그림 하나 = 2×2칸)
func _make_land() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = 0.09
	for y in H:
		var row: Array[String] = []
		for x in W:
			row.append(_stage_of(Vector2i(x - x % 2, y - y % 2), noise))
		_land.append(row)


func _stage_of(c: Vector2i, noise: FastNoiseLite) -> String:
	if c.x < 2 or c.y < 2 or c.x >= W - 2 or c.y >= H - 2:
		return "0"
	var at := Vector2(c) + Vector2.ONE
	var off: Vector2 = (at - Vector2(W, H) / 2.0).abs()
	for s in 3:
		var r: Vector2 = RADIUS[s]
		var d: float = pow(pow(off.x / r.x, ROUND) + pow(off.y / r.y, ROUND), 1.0 / ROUND)
		if (d - 1.0) * minf(r.x, r.y) + noise.get_noise_2dv(at) * ROUGH < 0.0:
			return str(s + 1)
		if Rect2i(_cross(s).position - Vector2i(4, 6), Vector2i(12, 8)).has_point(c):  # 갈림길 둘레는 늘 그 단계 땅
			return str(s + 1)
	return "0"


## 비워 둘 땅인가
func _reserved(c: Vector2i) -> bool:
	if START.grow(START_MARGIN).has_point(c) or CASTLE.grow(CASTLE_MARGIN).has_point(c):
		return true
	if absi(c.x * 2 + 1 - W) < 6 and c.y >= CASTLE.end.y:  # 흙길 폭 6칸
		return true
	for s in 3:
		if _cross(s).grow_individual(4, 4, 4, 2).has_point(c):
			return true
	return false


func _free(c: Vector2i, s: int) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < W and c.y < H and _land[c.y][c.x] == str(s + 1) and not _reserved(c) and _g[c.y][c.x] == "." and not _ruin_cells.has(c)


## 잔해 4×4: 그 단계 땅 안에만, 둘레 1칸은 빈 땅, 서로 떨어지게
func _place_ruins(list: Array[Dictionary], s: int) -> void:
	var placed: int = 0
	var tries: int = 0
	while placed < RUINS[s] and tries < 4000:
		tries += 1
		var pos := Vector2i(_rng.randi_range(2, W - 6), _rng.randi_range(2, H - 6))
		var ok: bool = true
		for y in range(pos.y - 1, pos.y + 5):
			for x in range(pos.x - 1, pos.x + 5):
				if not _free(Vector2i(x, y), s):
					ok = false
		for r in list:
			if Vector2(pos).distance_to(Vector2(int(r.x), int(r.y))) < RUIN_GAP:
				ok = false
		if not ok:
			continue
		var i: int = list.size()
		list.append({"id": "ruin_%d" % (i + 1), "name": "폐허", "building": "house", "art": RUIN_ART[i % RUIN_ART.size()], "x": pos.x, "y": pos.y,
			"loot": [RUIN_LOOT[i % RUIN_LOOT.size()]], "debris": {"wood": 4, "stone": 2}})
		placed += 1
		for y in range(pos.y - 1, pos.y + 5):
			for x in range(pos.x - 1, pos.x + 5):
				_ruin_cells[Vector2i(x, y)] = true


## 헐린 집터를 덧붙임. 한 칸이라도 1단계 빈 땅이 아니면 오류 (false)
func _add_plots(list: Array[Dictionary]) -> bool:
	for i in PLOTS.size():
		var pos: Vector2i = PLOTS[i]
		for y in range(pos.y, pos.y + PLOT_SIZE.y):
			for x in range(pos.x, pos.x + PLOT_SIZE.x):
				var on_ruin: bool = list.any(func(r: Dictionary) -> bool: return Rect2i(int(r.x), int(r.y), int(r.get("w", 4)), int(r.get("h", 4))).has_point(Vector2i(x, y)))
				if _g[y][x] != "." or _land[y][x] != "1" or on_ruin:
					push_error("헐린 집터 plot_%d: (%d, %d)가 빈 땅이 아님" % [i + 1, x, y])
					return false
		list.append({"id": "plot_%d" % (i + 1), "name": "헐린 집터", "building": "house", "plot": true, "w": PLOT_SIZE.x, "h": PLOT_SIZE.y, "x": pos.x, "y": pos.y,
			"loot": [], "debris": {"wood": 4, "stone": 2}})
	return true


## 덩어리로 흩기: 2×2칸 블록에서 이웃 블록으로 자라는 작은 덩어리 (clump 블록 안팎)
func _scatter(ch: String, total: int, s: int, clump: int) -> void:
	var placed: int = 0
	var tries: int = 0
	while placed < total and tries < 20000:
		tries += 1
		var blocks: Array[Vector2i] = [Vector2i(_rng.randi_range(1, W / 2 - 2) * 2, _rng.randi_range(1, H / 2 - 2) * 2)]
		if not _block_free(blocks[0], s):
			continue
		var want: int = mini(_rng.randi_range(maxi(clump - 1, 1), clump + 2), (total - placed) / 4)
		for i in 60:
			if blocks.size() >= want:
				break
			var next: Vector2i = blocks[_rng.randi_range(0, blocks.size() - 1)] + [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)][_rng.randi_range(0, 3)]
			if _block_free(next, s) and not blocks.has(next):
				blocks.append(next)
		for b in blocks:
			for off: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				_g[b.y + off.y][b.x + off.x] = ch
		placed += blocks.size() * 4


func _block_free(b: Vector2i, s: int) -> bool:
	return _free(b, s) and _free(b + Vector2i(1, 0), s) and _free(b + Vector2i(0, 1), s) and _free(b + Vector2i(1, 1), s)


## 미리보기 SVG (칸 10px): 바깥 겹일수록 어두움 · 붉은 네모 = 단계마다 갈림길
func _save_preview(m: TerritoryMapData) -> void:
	const S: int = 10
	var ground: Dictionary = {"0": "#10181a", "1": "#56683f", "2": "#435231", "3": "#323f26"}
	var tiles: Dictionary = {"C": "#5a2a3a", "F": "#1f5a24", "R": "#8a8a80"}
	var out: PackedStringArray = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">' % [W * S, H * S]]
	for y in H:
		for x in W:
			out.append('<rect x="%d" y="%d" width="%d" height="%d" fill="%s"/>' % [x * S, y * S, S, S, tiles.get(m.rows[y][x], ground[m.land[y][x]])])
	var start := Rect2i(CASTLE.position + Vector2i(-7, 1), Vector2i(4, 4))
	out.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#b08a4a"/>' % [start.position.x * S, start.position.y * S, start.size.x * S, start.size.y * S])
	for r in m.ruins:
		out.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#6b4a2a" stroke="#000"/>' % [int(r.x) * S, int(r.y) * S, int(r.get("w", 4)) * S, int(r.get("h", 4)) * S])
	for c in m.crossroads:
		out.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#a33"/>' % [c.position.x * S, c.position.y * S, c.size.x * S, c.size.y * S])
	out.append('<text x="4" y="%d" font-size="12" fill="#fff">폐허 지도 96×60 · 밝은 땅부터 1 · 2 · 3단계 · 초록 나무 · 회색 돌 · 갈색 잔해 · 빨강 갈림길</text>' % (H * S - 4))
	out.append("</svg>")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/art/preview"))
	var f := FileAccess.open("res://docs/art/preview/home-ruins.svg", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
