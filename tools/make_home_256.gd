## 영지 지도 256×256 한 장 (C-010). 고정 씨앗이라 돌릴 때마다 같은 지도.
## 실행: Godot --headless --path . --script res://tools/make_home_256.gd   → data/territory/home_256.tres
##
## 구역 (territory.md 1장):
##   가운데 본 분지 (88~167) · 북쪽 숲 · 서쪽 바위 지대 (철광맥) · 동쪽 강가 지대 (강 · 다리 2 · 호수) · 남쪽 언덕 (버섯 동굴)
##   가장자리 5칸 = 절벽(#). 가운데 40×40은 손으로 만든 본 분지(home_basin.tres)를 그대로 (C-178: 옛 20×20을 2배, 성 124~129, 포탈 · 폐허 5곳 · 약초밭 · 버섯 동굴)
## 글자: . 빈 땅  F 숲  R 바위  H 약초밭  M 버섯 동굴  I 철광맥  Y 과일 덤불 (C-020)  W 물  = 다리  # 절벽  C 성  P 포탈
##   보라 늪 (C-018, 북서쪽 북쪽 숲과 바위 지대 사이): V 늪물  U 진흙  K 늪 오솔길  D 죽은 나무  T 독버섯  J 마녀의 집 (6×6, C-178)
extends SceneTree

const SIZE: int = 256
const SEED: int = 20261205
const EDGE: int = 5
## 옛 본 분지를 놓는 자리 (= 옛 저장 좌표를 옮기는 만큼, TerritoryMapData.legacy_offset)
const HOME_AT := Vector2i(108, 108)  # C-178: 본 분지 40×40 (옛 20×20을 2배)
const MAIN := Rect2i(88, 88, 80, 80)
## 마녀의 집 가운데 (C-018): 본 분지 가운데(128, 128)에서 약 60칸 북서쪽 · 보라 늪 반경
const WITCH_AT := Vector2i(85, 85)
const SWAMP_RADIUS: float = 12.0
## C-025: 영주 집 가운데 · 마을 터 (숲 · 바위 없음) · 첫 채집 띠 (방향별 덩어리만)
const LORD := Vector2(127.0, 127.0)  # C-178: 성 6×6 (124~129)
const CLEAR_RADIUS: float = 14.0
const BAND_RADIUS: float = 28.0
const BUSHES: Array[Vector2i] = [Vector2i(112, 124), Vector2i(113, 133), Vector2i(142, 122), Vector2i(128, 112), Vector2i(122, 142), Vector2i(136, 113)]
## 동남쪽 작은 연못 (물 6×4, 영주 집에서 18~22칸)
const POND := Rect2i(139, 140, 6, 4)
## 첫 채집 띠: 북 · 북동 잡목림 3덩어리, 서 · 남서 바위 무더기 2덩어리 — 영주 집에서 약 15칸 (2026-12-07, 예전 23~25칸)
const GROVES: Array[Vector2i] = [Vector2i(124, 113), Vector2i(131, 113), Vector2i(138, 117)]
const ROCK_HEAPS: Array[Vector2i] = [Vector2i(113, 128), Vector2i(116, 137)]
## 폐허 자리 (C-038): 영주 집에서 9~12칸. 폐허는 2곳뿐, 이름 없이 「폐허」 (2026-12-07). 없는 id는 옛 자리 + HOME_AT
const RUIN_AT: Dictionary = {"ruin_house_a": Vector2i(113, 119), "ruin_house_b": Vector2i(136, 136)}  # C-178: 폐허 4×4

var _g: Array[PackedByteArray] = []
var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _noise2 := FastNoiseLite.new()


func _init() -> void:
	_rng.seed = SEED
	_noise.seed = SEED
	_noise.frequency = 0.06
	_noise2.seed = SEED + 7
	_noise2.frequency = 0.035
	for y in SIZE:
		var row := PackedByteArray()
		row.resize(SIZE)
		row.fill(".".unicode_at(0))
		_g.append(row)
	_terrain()
	_river_and_lake()
	_features()
	_witch_swamp()
	var home: TerritoryMapData = load("res://data/territory/home_basin.tres")
	_stamp(home)
	_village_ring()
	_border()
	var m := TerritoryMapData.new()
	m.id = "home_256"
	m.display_name = "영지"
	m.legacy_offset = HOME_AT
	m.swamp_radius = SWAMP_RADIUS
	var rows := PackedStringArray()
	for y in SIZE:
		rows.append(_g[y].get_string_from_ascii())
	m.rows = rows
	m.ruins = []
	for r: Dictionary in home.ruins:
		var moved: Dictionary = r.duplicate(true)
		if RUIN_AT.has(moved.id):
			moved.x = RUIN_AT[moved.id].x
			moved.y = RUIN_AT[moved.id].y
		elif int(moved.x) >= 0:
			moved.x = int(moved.x) + HOME_AT.x
			moved.y = int(moved.y) + HOME_AT.y
		m.ruins.append(moved)
	m.zones = _zones()
	var err: int = ResourceSaver.save(m, "res://data/territory/home_256.tres")
	print("home_256.tres: %s · %s" % ["ok" if err == OK else "오류 %d" % err, _count_text()])
	quit()


func _put(x: int, y: int, ch: String) -> void:
	if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
		_g[y][x] = ch.unicode_at(0)


func _at(x: int, y: int) -> String:
	return char(_g[y][x])


## 구역별 숲·바위 비율 (노이즈로 덩어리지게). 구역 경계는 휘게 (warp 노이즈 ±14칸)
## 비율은 노이즈 값의 실제 분포(분위수)로 맞춤: 숲 30%면 노이즈 낮은 30% 자리가 숲
func _terrain() -> void:
	var warp := FastNoiseLite.new()
	warp.seed = SEED + 13
	warp.frequency = 0.02
	var nf := PackedFloat32Array()
	var nr := PackedFloat32Array()
	nf.resize(SIZE * SIZE)
	nr.resize(SIZE * SIZE)
	for y in SIZE:
		for x in SIZE:
			nf[y * SIZE + x] = _noise.get_noise_2d(x, y) + _rng.randf_range(-0.06, 0.06)
			nr[y * SIZE + x] = _noise2.get_noise_2d(x, y) + _rng.randf_range(-0.06, 0.06)
	var sf: PackedFloat32Array = nf.duplicate()
	var sr: PackedFloat32Array = nr.duplicate()
	sf.sort()
	sr.sort()
	for y in SIZE:
		for x in SIZE:
			var wx: float = x + warp.get_noise_2d(x, y) * 14.0
			var wy: float = y + warp.get_noise_2d(x + 500, y + 500) * 14.0
			var ratio: Vector2 = _ratio_at(wx, wy)  # (숲, 바위)
			var i: int = y * SIZE + x
			if ratio.y > 0.0 and nr[i] >= sr[clampi(int((1.0 - ratio.y) * sr.size()), 0, sr.size() - 1)]:
				_put(x, y, "R")
			elif ratio.x > 0.0 and nf[i] <= sf[clampi(int(ratio.x * sf.size()), 0, sf.size() - 1)]:
				_put(x, y, "F")


## 이 자리(휜 좌표)의 (숲 비율, 바위 비율)
func _ratio_at(x: float, y: float) -> Vector2:
	if MAIN.has_point(Vector2i(int(x), int(y))):
		return Vector2(0.30, 0.10)
	if y < MAIN.position.y and x >= MAIN.position.x - 20 and x < MAIN.end.x + 20:
		return Vector2(0.72, 0.03)  # 북쪽 숲
	if x < MAIN.position.x:
		return Vector2(0.18, 0.48)  # 서쪽 바위 지대
	if x >= MAIN.end.x:
		return Vector2(0.10, 0.03)  # 동쪽 강가 지대 (넓은 평지)
	return Vector2(0.25, 0.10)  # 남쪽 언덕 (성긴 숲)


## 동쪽 강 (남북, 구불구불) + 다리 2곳 + 호수
func _river_and_lake() -> void:
	var bridges: Array[int] = [112, 152]
	for y in SIZE:
		var cx: int = 196 + roundi(sin(y * 0.045) * 6.0 + sin(y * 0.13) * 2.0)
		var w: int = 3 + (1 if (y / 23) % 2 == 0 else 0)
		for x in range(cx - w / 2, cx - w / 2 + w):
			var on_bridge: bool = bridges.any(func(b: int) -> bool: return absi(y - b) <= 1)
			_put(x, y, "=" if on_bridge else "W")
		# 강가 한두 칸은 빈 땅 (물가 평지)
		for x in [cx - w / 2 - 1, cx - w / 2 + w]:
			if _at(clampi(x, 0, SIZE - 1), y) != "W":
				_put(x, y, ".")
	# 호수 (남동쪽)
	var lake := Vector2(220, 196)
	for y in range(180, 214):
		for x in range(200, 242):
			var d: float = Vector2(x, y).distance_to(lake) + _noise.get_noise_2d(x * 3, y * 3) * 3.0
			if d < 12.0:
				_put(x, y, "W")
			elif d < 13.5 and _at(x, y) != "W":
				_put(x, y, ".")


## 철광맥 · 약초밭 · 버섯 동굴
func _features() -> void:
	# 서쪽 바위 지대 철광맥 5곳 (바위 속, 둘레 한 칸은 바위)
	for p: Vector2i in [Vector2i(30, 100), Vector2i(52, 140), Vector2i(24, 170), Vector2i(64, 112), Vector2i(44, 70)]:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				_put(p.x + dx, p.y + dy, "R")
		_put(p.x, p.y, "I")
		_put(p.x + 1, p.y + 2, ".")  # 캐러 설 자리
	# 본 분지 약초밭 3곳 (2×2), 가운데 옛 분지 밖
	for p: Vector2i in [Vector2i(98, 104), Vector2i(150, 96), Vector2i(104, 156)]:
		for dy in 2:
			for dx in 2:
				_put(p.x + dx, p.y + dy, "H")
		for dy in range(-1, 3):  # 둘레 빈 땅
			for dx in range(-1, 3):
				if _at(p.x + dx, p.y + dy) != "H":
					_put(p.x + dx, p.y + dy, ".")
	# 본 분지 과일 덤불 6곳 (C-020: 칸 없는 식량 영지민이 땀, 2일마다 다시 열림), C-025: 영주 집에서 13~17칸, 둘레 빈 땅 (동남쪽은 연못)
	for p: Vector2i in BUSHES:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				_put(p.x + dx, p.y + dy, ".")
		_put(p.x, p.y, "Y")
	# 남쪽 언덕 버섯 동굴 3곳 (바위 사이, 앞 한 칸은 빈 땅)
	for p: Vector2i in [Vector2i(110, 200), Vector2i(150, 214), Vector2i(76, 226)]:
		for dx in range(-2, 3):
			_put(p.x + dx, p.y - 1, "R")
		_put(p.x - 1, p.y, "R")
		_put(p.x + 1, p.y, "R")
		_put(p.x, p.y, "M")
		_put(p.x, p.y + 1, ".")


## 보라 늪 + 마녀의 집 (C-018): 반경 약 12칸 둥근 늪 (가장자리 들쭉날쭉). 진흙 바탕에 늪물 덩어리 · 죽은 나무 · 독버섯,
## 남동쪽(성 쪽) 입구에서 집 문 앞까지 구불구불한 판자 오솔길. 집 둘레 2칸은 진흙 (늪물 없음)
func _witch_swamp() -> void:
	var c := Vector2(WITCH_AT)
	var water := FastNoiseLite.new()
	water.seed = SEED + 31
	water.frequency = 0.18
	var r: int = ceili(SWAMP_RADIUS) + 3
	for y in range(WITCH_AT.y - r, WITCH_AT.y + r + 1):
		for x in range(WITCH_AT.x - r, WITCH_AT.x + r + 1):
			var p := Vector2(x, y)
			var edge: float = SWAMP_RADIUS + _noise.get_noise_2d(x * 4, y * 4) * 2.0
			var d: float = p.distance_to(c)
			if d > edge:
				continue
			var ch: String = "U"
			if d > 4.5 and water.get_noise_2d(x, y) > 0.12:
				ch = "V"
			elif d > 4.5 and _rng.randf() < 0.05:
				ch = "D"
			elif _rng.randf() < 0.06:
				ch = "T"
			_put(x, y, ch)
	# 마녀의 집 6×6 (C-178, WITCH_AT은 가운데 왼쪽 위 칸), 문은 아래 가운데
	for dy in range(-2, 4):
		for dx in range(-2, 4):
			_put(WITCH_AT.x + dx, WITCH_AT.y + dy, "J")
	# 오솔길: 문 앞 → 남동쪽 입구 (한 칸씩 가로·세로로, 가끔 꺾임)
	var at := Vector2i(WITCH_AT.x + 1, WITCH_AT.y + 4)
	var goal := Vector2i(WITCH_AT.x + 10, WITCH_AT.y + 10)
	_put(at.x, at.y, "K")
	var step: int = 0
	while at != goal:
		var horizontal: bool = (step / 3) % 2 == 0
		if at.x == goal.x:
			horizontal = false
		elif at.y == goal.y:
			horizontal = true
		at += Vector2i(1, 0) if horizontal else Vector2i(0, 1)
		_put(at.x, at.y, "K")
		step += 1
	# 입구 밖 두 칸은 빈 땅 (숲·바위에 막히지 않게)
	for i in range(1, 4):
		_put(goal.x + i, goal.y, ".")
		_put(goal.x, goal.y + i, ".")


## 본 분지 40×40을 가운데에 그대로 + 둘레 2칸을 빈 땅 섞인 숲으로 이어 붙임
func _stamp(home: TerritoryMapData) -> void:
	var s: Vector2i = home.size()
	for y in s.y:
		for x in s.x:
			_put(HOME_AT.x + x, HOME_AT.y + y, home.rows[y][x])


## C-025: 영주 집 둘레 14칸은 숲 · 바위를 비움 (마을 터), 14~28칸은 방향별 덩어리만 (북 · 북동 잡목림 · 서 · 남서 바위), 동남쪽 연못
func _village_ring() -> void:
	for y in range(int(LORD.y - BAND_RADIUS) - 1, int(LORD.y + BAND_RADIUS) + 2):
		for x in range(int(LORD.x - BAND_RADIUS) - 1, int(LORD.x + BAND_RADIUS) + 2):
			var ch: String = _at(x, y)
			if (ch == "F" or ch == "R") and Vector2(x, y).distance_to(LORD) <= BAND_RADIUS:
				_put(x, y, ".")
	for c: Vector2i in GROVES:
		_blob(c, 1.8, "F")
	for c: Vector2i in ROCK_HEAPS:
		_blob(c, 2.0, "R")
	for p: Vector2i in BUSHES:  # C-178: 본 분지(40×40)가 덮으므로 덤불은 여기서 다시
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				_put(p.x + dx, p.y + dy, ".")
		_put(p.x, p.y, "Y")
	for y in range(POND.position.y - 2, POND.end.y + 2):
		for x in range(POND.position.x - 2, POND.end.x + 2):
			_put(x, y, "W" if POND.has_point(Vector2i(x, y)) else ".")


## 덩어리 하나 (빈 땅에만 놓음: 폐허 · 약초밭 · 덤불을 안 덮음)
func _blob(c: Vector2i, r: float, ch: String) -> void:
	for y in range(c.y - 3, c.y + 4):
		for x in range(c.x - 3, c.x + 4):
			if Vector2(x, y).distance_to(Vector2(c)) <= r and _at(x, y) == ".":
				_put(x, y, ch)


func _border() -> void:
	for y in SIZE:
		for x in SIZE:
			if x < EDGE or y < EDGE or x >= SIZE - EDGE or y >= SIZE - EDGE:
				_put(x, y, "#")


## 구역 (territory.md 1장, buildings.md 4장 보너스)
func _zones() -> Array[Dictionary]:
	return [
		{"id": "main", "name": "본 분지", "x": MAIN.position.x, "y": MAIN.position.y, "w": MAIN.size.x, "h": MAIN.size.y, "bonus": {}},
		{"id": "river", "name": "강가 지대", "x": MAIN.end.x, "y": EDGE, "w": SIZE - EDGE - MAIN.end.x, "h": SIZE - EDGE * 2, "bonus": {"farm": 0.2}},
		{"id": "rock", "name": "바위 지대", "x": EDGE, "y": EDGE, "w": MAIN.position.x - EDGE, "h": SIZE - EDGE * 2, "bonus": {"quarry": 0.3, "smithy": 0.1}},
		{"id": "north", "name": "북쪽 숲", "x": MAIN.position.x, "y": EDGE, "w": MAIN.size.x, "h": MAIN.position.y - EDGE, "bonus": {}},
		{"id": "south", "name": "남쪽 언덕", "x": MAIN.position.x, "y": MAIN.end.y, "w": MAIN.size.x, "h": SIZE - EDGE - MAIN.end.y, "bonus": {}},
	]


func _count_text() -> String:
	var counts: Dictionary = {}
	for y in SIZE:
		for x in SIZE:
			var ch: String = _at(x, y)
			counts[ch] = int(counts.get(ch, 0)) + 1
	var parts: PackedStringArray = []
	for ch: String in counts:
		parts.append("%s %d" % [ch, counts[ch]])
	return ", ".join(parts)
