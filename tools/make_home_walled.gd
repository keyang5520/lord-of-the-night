## 성벽 영지 96×60 한 장 (2026-12-11, C-073: 64×40 → 48×30, C-178: 건물 칸 2배라 지도도 2배). 성벽(L)이 둘레를 두르고, 한가운데 영주 집(C 8×8, C-178), 아래 가운데 성문(P 4칸, 밤 사냥 출발).
## 성벽 안에 나무 칸(F) · 돌 칸(R) · 잔해(폐허 4×4, C-178)를 흩어 놓음 (C-059 3장, 고정 씨앗): 못 지나감 · 못 지음, 철거 클릭 → 나무 2 · 돌 2 · 잔해 보상.
## 비워 두는 땅: 영주 집 · 시작 마을 자리(건축소 · 그 오른쪽 옛 창고 자리) 둘레 4칸, 성문 안쪽 3칸, 성문 ↔ 영주 집 가운데 길 폭 2칸.
## 실행: Godot --headless --path . --script res://tools/make_home_walled.gd   → data/territory/home_walled.tres
## 미리보기 그림도 같이: docs/art/preview/home-walled.svg
extends SceneTree

const W: int = 96
const H: int = 60
## 영주 집 = 한가운데 8×8, 성문 = 아래 가운데 4칸 (W · H에서 계산, C-178: 건물 칸 2배)
const CASTLE := Rect2i(W / 2 - 4, H / 2 - 4, 8, 8)
const GATE := Rect2i(W / 2 - 2, H - 1, 4, 1)
## 시작 마을 (이 지도의 start_village: 영주 집 기준 건축소 −7,+1, 4×4 — 영주 집과 3칸 띄움. C-063: 오른쪽 옛 창고 자리도 빈 땅으로 비워 둠)
const START := Rect2i(CASTLE.position.x - 7, CASTLE.position.y + 1, 26, 4)
const MARGIN: int = 8
const SEED: int = 20261211
## 양 (임시, C-059 3장)
const TREES: int = 140
const ROCKS: int = 88
const RUINS: int = 6
const RUIN_GAP: float = 14.0
## 잔해 보상 (day-play.md 9-1 값을 돌려 씀, 임시)
const RUIN_LOOT: Array = [
	{"gold": 10, "steel": 2}, {"potion_small": 1, "whetstone": 1}, {"gold": 15},
	{"steel": 3}, {"potion_small": 1, "gold": 5}, {"whetstone": 1, "steel": 1},
]

var _g: Array[Array] = []
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = SEED
	for y in H:
		var row: Array[String] = []
		for x in W:
			var c := Vector2i(x, y)
			if GATE.has_point(c):
				row.append("P")
			elif x == 0 or y == 0 or x == W - 1 or y == H - 1:
				row.append("L")
			elif CASTLE.has_point(c):
				row.append("C")
			else:
				row.append(".")
		_g.append(row)
	var ruins: Array[Dictionary] = _place_ruins()
	var trees: int = _scatter("F", TREES, 10)
	var rocks: int = _scatter("R", ROCKS, 8)
	var rows := PackedStringArray()
	for row in _g:
		rows.append("".join(PackedStringArray(row)))
	var m := TerritoryMapData.new()
	m.id = "home_walled_48"
	m.display_name = "영지"
	m.rows = rows
	m.ruins = ruins
	m.zones = []
	m.walled = true
	m.start_village = [{"id": "carpenter", "x": -7, "y": 1}]  # C-063: 창고 없음 (오른쪽 자리는 빈 땅으로 비워 둠)
	var err: int = ResourceSaver.save(m, "res://data/territory/home_walled.tres")
	_save_preview(rows, ruins)
	print("home_walled.tres: %s (%d×%d) · 나무 %d · 돌 %d · 잔해 %d" % ["ok" if err == OK else "오류 %d" % err, W, H, trees, rocks, ruins.size()])
	quit()


## 비워 둘 땅인가 (1일에 바로 지을 땅 + 길)
func _reserved(c: Vector2i) -> bool:
	if c.x < 1 or c.y < 1 or c.x > W - 2 or c.y > H - 2:
		return true
	if START.grow(MARGIN).has_point(c) or CASTLE.grow(MARGIN).has_point(c):
		return true
	if c.y >= H - 8 and c.x >= GATE.position.x - 6 and c.x < GATE.end.x + 6:  # 성문 안쪽 6칸 (성문 양옆 조금 더)
		return true
	if c.x >= GATE.position.x and c.x < GATE.end.x and c.y >= CASTLE.end.y:  # 성문 ↔ 영주 집 가운데 길 폭 4칸
		return true
	return false


func _free(c: Vector2i) -> bool:
	return not _reserved(c) and _g[c.y][c.x] == "."


## 잔해 4×4 (C-178): 서로 7칸 넘게 떨어지게, 둘레 1칸은 빈 땅
func _place_ruins() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var tries: int = 0
	while list.size() < RUINS and tries < 2000:
		tries += 1
		var pos := Vector2i(_rng.randi_range(2, W - 6), _rng.randi_range(2, H - 6))
		var ok: bool = true
		for y in range(pos.y - 1, pos.y + 5):
			for x in range(pos.x - 1, pos.x + 5):
				if not _free(Vector2i(x, y)):
					ok = false
		for r in list:
			if Vector2(pos).distance_to(Vector2(int(r.x), int(r.y))) < RUIN_GAP:
				ok = false
		if not ok:
			continue
		var i: int = list.size()
		list.append({"id": "ruin_%d" % (i + 1), "name": "폐허", "building": "house", "x": pos.x, "y": pos.y,
			"loot": [RUIN_LOOT[i % RUIN_LOOT.size()]], "debris": {"wood": 4, "stone": 2}})
	# 잔해 자리는 나무 · 돌이 안 덮게: _scatter가 잔해 칸을 피함
	_ruin_cells.clear()
	for r in list:
		for y in range(int(r.y) - 1, int(r.y) + 5):
			for x in range(int(r.x) - 1, int(r.x) + 5):
				_ruin_cells[Vector2i(x, y)] = true
	return list


var _ruin_cells: Dictionary = {}


## 덩어리로 흩기: 씨앗 칸에서 이웃으로 자라는 작은 덩어리 (size 칸 안팎)
func _scatter(ch: String, total: int, clump: int) -> int:
	var placed: int = 0
	var tries: int = 0
	while placed < total and tries < 5000:
		tries += 1
		var seed_cell := Vector2i(_rng.randi_range(1, W - 2), _rng.randi_range(1, H - 2))
		if not _free(seed_cell) or _ruin_cells.has(seed_cell):
			continue
		var cells: Array[Vector2i] = [seed_cell]
		var want: int = mini(_rng.randi_range(clump - 2, clump + 2), total - placed)
		var grow_tries: int = 0
		while cells.size() < want and grow_tries < 80:
			grow_tries += 1
			var from: Vector2i = cells[_rng.randi_range(0, cells.size() - 1)]
			var next: Vector2i = from + [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN][_rng.randi_range(0, 3)]
			if _free(next) and not _ruin_cells.has(next) and not cells.has(next):
				cells.append(next)
		for c in cells:
			_g[c.y][c.x] = ch
		placed += cells.size()
	return placed


## 미리보기 SVG (칸 10px): 빈 땅 · 성벽 · 영주 집 · 시작 마을 · 나무 · 돌 · 잔해
func _save_preview(rows: PackedStringArray, ruins: Array[Dictionary]) -> void:
	const S: int = 10
	var colors: Dictionary = {".": "#3d4a2f", "L": "#555", "P": "#a33", "C": "#5a2a3a", "F": "#1f5a24", "R": "#8a8a80"}
	var out: PackedStringArray = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">' % [W * S, H * S]]
	for y in H:
		for x in W:
			out.append('<rect x="%d" y="%d" width="%d" height="%d" fill="%s"/>' % [x * S, y * S, S, S, colors.get(rows[y][x], "#000")])
	for b in [Rect2i(CASTLE.position + Vector2i(-7, 1), Vector2i(4, 4))]:  # 건축소만 (C-063)
		out.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#b08a4a"/>' % [b.position.x * S, b.position.y * S, b.size.x * S, b.size.y * S])
	for r in ruins:
		out.append('<rect x="%d" y="%d" width="%d" height="%d" fill="#6b4a2a" stroke="#000"/>' % [int(r.x) * S, int(r.y) * S, 4 * S, 4 * S])
	out.append('<text x="4" y="%d" font-size="12" fill="#fff">성벽 지도 96×60 · 초록 나무 · 회색 돌 · 갈색 잔해 · 노랑 건축소</text>' % (H * S - 4))
	out.append("</svg>")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/art/preview"))
	var f := FileAccess.open("res://docs/art/preview/home-walled.svg", FileAccess.WRITE)
	f.store_string("\n".join(out))
	f.close()
