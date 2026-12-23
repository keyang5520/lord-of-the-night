class_name TerritoryMapData
extends Resource
## 영지 지도 (territory.md 1장). data/territory/<지도>.tres. 글자 한 칸 = 한 칸.
## 게임은 256×256 한 장 (home_256.tres, tools/make_home_256.gd, C-010). 로직 테스트는 옛 20×20 본 분지(home_basin.tres)도 씀.
## . 빈 땅   F 나무 칸   R 돌 칸 (C-059: 못 지나감 · 못 지음, 짝수 2×2칸이 나무 · 돌 하나, 철거 → 나무 4 · 돌 4, 빈 땅 (C-234))   C 성 (처음부터, 4×4)
## H 약초밭   M 버섯 동굴 (옛 지도 그림만)
## Y 과일 덤불 (옛 지도 그림만, 못 지나감)
## P 포탈 (성 옆 2×2, 옮기기·철거 불가 → 사냥 맵, screens.md ⑱)
## L 성벽 (옛 성벽 지도 home_walled만)
## N 어두운 숲 (C-210, 폐허 지도 home_ruins): 아직 안 열린 땅. 못 지나감 · 못 지음 · 못 치움, 승급하면 열림. 이 지도의 P는 흙길 끝 갈림길 (밤 사냥 출발)
## W 물 (못 지나감·못 지음)   = 다리 (지나감, 못 지음)   # 절벽·지도 밖 (못 지나감)
## 보라 늪 (C-018, 마녀의 집 둘레, 짓기·개간 안 됨, 영지민·구울은 안 들어감):
## V 늪물 (못 지나감)   U 진흙 (영주만, 걸음 1.5배 느림)   K 늪 오솔길 (영주만)   D 죽은 나무 (못 지나감)   T 독버섯 (영주만)   J 마녀의 집 (3×3, 문은 아래 가운데)

@export var id: String = ""
@export var display_name: String = ""
@export var rows: PackedStringArray = []
## 처음부터 있는 폐허 = 잔해 (day-play.md 9-1): [{id, name, building (크기·그림만), x, y, loot: [{보상 id: 수} …], debris: {재료}}]
## 철거 클릭 한 번에 loot 전부 + debris가 바로 자원에, 폐허는 치워짐 (C-059). (gold·blood·wood·stone·steel·food·meat·아이템 id)
@export var ruins: Array[Dictionary] = []
## 구역 (C-010): [{id, name, x, y, w, h, bonus: {건물 id: 효율 +비율}}]. 앞에 있는 것이 먼저 (본 분지가 맨 앞)
@export var zones: Array[Dictionary] = []
## 옛 성벽 지도인가 (성문 P를 성벽처럼 그림, 포탈 그림 없음)
@export var walled: bool = false
## 땅이 열리는 영지 단계 (C-210): rows와 같은 크기의 숫자 글자 "1" · "2" · "3" ("0" = 끝까지 숲). 비면 처음부터 다 열린 지도
@export var land: PackedStringArray = []
## 단계마다 갈림길 자리 (C-210): 승급하면 더 남쪽으로. P 글자는 rows에 없고 open_land가 이 자리에 넣음
@export var crossroads: Array[Rect2i] = []
## 시작 마을 자리 (영주 집 기준 칸, 비면 rules.start_village). 성벽 지도는 영주 집과 3칸 띄움 (2026-12-12)
@export var start_village: Array[Dictionary] = []
## 옛 20×20 본 분지 저장을 이 지도로 옮길 때 더하는 칸 (옛 분지를 이 자리에 그대로 놓음)
@export var legacy_offset: Vector2i = Vector2i.ZERO
## 보라 늪 반경 (마녀의 집 가운데부터, C-018). 0이면 늪 없음
@export var swamp_radius: float = 0.0

## 늪 글자 (짓기·개간 안 됨, 영지민 길 아님)
const SWAMP: String = "VUKDTJ"
## 늪 안에서 영주만 걸을 수 있는 글자
const SWAMP_WALK: String = "UKT"

## 지금 열린 단계 (0 = 단계 없는 지도이거나 아직 안 엶)
var open_stage: int = 0
## 면접 종이 서는 곳: 갈림길 왼쪽 위 칸에서 (흙길 오른쪽, 왼쪽 이정표와 가로로 같은 선, C-220 · C-247)
const BELL_AT := Vector2i(4, -1)
## 이정표 그림이 덮는 칸: 갈림길 왼쪽 위 칸에서 (C-247: 판자를 눌러도 갈림길)
const SIGN_AT := Vector2i(-2, -2)
const SIGN_SIZE := Vector2i(3, 3)
## 원본 땅 · 폐허 (rows · ruins는 지금 열린 만큼만 보이는 것)
var _full_rows: PackedStringArray = []
var _full_ruins: Array[Dictionary] = []

var _portal: Rect2i = Rect2i(-1, -1, 0, 0)
var _castle: Rect2i = Rect2i(-1, -1, 0, 0)
var _witch: Rect2i = Rect2i(-1, -1, 0, 0)


## 영지 하나가 쓸 지도: 단계로 열리는 지도면 사본 (영지마다 열린 만큼이 달라서), 아니면 그대로
func for_play() -> TerritoryMapData:
	if land.is_empty():
		return self
	var m: TerritoryMapData = duplicate()
	m._full_rows = _full_rows if not _full_rows.is_empty() else rows
	m._full_ruins = _full_ruins if not _full_ruins.is_empty() else ruins
	return m


## 영지 단계만큼 땅을 엶 (C-210): 안 열린 칸은 N, 갈림길은 그 단계 자리에 P. 바뀌었으면 true
func open_land(stage: int) -> bool:
	if _full_rows.is_empty() or stage == open_stage:
		return false
	open_stage = stage
	var cross: Rect2i = crossroad_at(stage)
	var out: PackedStringArray = []
	for y in _full_rows.size():
		var row: String = ""
		for x in _full_rows[y].length():
			if cross.has_point(Vector2i(x, y)):
				row += "P"
			else:
				row += _full_rows[y][x] if _opens_at(x, y, stage) else "N"
		out.append(row)
	rows = out
	var seen: Array[Dictionary] = []
	for r: Dictionary in _full_ruins:
		if _opens_at(int(r.x), int(r.y), stage):  # 지도를 만들 때 폐허 하나는 한 단계 땅 안에만 놓음
			seen.append(r)
	ruins = seen
	_portal = Rect2i(-1, -1, 0, 0)
	return true


## 이 단계의 갈림길 자리
func crossroad_at(stage: int) -> Rect2i:
	return crossroads[clampi(stage, 1, crossroads.size()) - 1] if not crossroads.is_empty() else Rect2i()


## 이 칸이 열리는 단계 (0 = 안 열림 · 지도 밖, 단계 없는 지도는 1)
func land_stage(pos: Vector2i) -> int:
	if land.is_empty():
		return 1
	if pos.y < 0 or pos.y >= land.size() or pos.x < 0 or pos.x >= land[pos.y].length():
		return 0
	return int(land[pos.y][pos.x])


func _opens_at(x: int, y: int, stage: int) -> bool:
	var at: int = land_stage(Vector2i(x, y))
	return at > 0 and at <= stage


## 이 단계까지 열리는 땅 칸 수
func land_cells(stage: int) -> int:
	var n: int = 0
	for y in land.size():
		for x in land[y].length():
			if _opens_at(x, y, stage):
				n += 1
	return n


func size() -> Vector2i:
	return Vector2i(rows[0].length() if not rows.is_empty() else 0, rows.size())


func ruin(ruin_id: String) -> Dictionary:
	for r in ruins:
		if r.id == ruin_id:
			return r
	return {}


func tile(pos: Vector2i) -> String:
	if pos.y < 0 or pos.y >= rows.size() or pos.x < 0 or pos.x >= rows[pos.y].length():
		return "#"
	return rows[pos.y][pos.x]


## 포탈 자리 (지도 글자 P, 성 옆 2×2, screens.md ⑱). 없으면 크기 0
func portal_rect() -> Rect2i:
	if _portal.position.x == -1:
		_portal = _rect_of("P")
	return _portal


## 갈림길 오른쪽 면접 종 자리 (2×2, C-220). 갈림길을 따라 옮겨 감. 갈림길이 없는 옛 지도면 크기 0
func bell_rect() -> Rect2i:
	return Rect2i(crossroad_at(open_stage).position + BELL_AT, Vector2i(2, 2)) if not crossroads.is_empty() else Rect2i()


## 이정표 그림이 덮는 칸 (3×3, C-247): 누르면 갈림길. 갈림길이 없는 옛 지도면 크기 0
func sign_rect() -> Rect2i:
	return Rect2i(crossroad_at(open_stage).position + SIGN_AT, SIGN_SIZE) if not crossroads.is_empty() else Rect2i()


## 종이 서 있거나 승급하면 옮겨 올 칸인가 (건물 · 도로를 못 놓음, C-220)
func keeps_for_bell(c: Vector2i) -> bool:
	for i in range(maxi(open_stage, 1) - 1, crossroads.size()):
		if Rect2i(crossroads[i].position + BELL_AT, Vector2i(2, 2)).has_point(c):
			return true
	return false


## 마녀의 집 자리 (지도 글자 J, 3×3, C-018). 없으면 크기 0
func witch_rect() -> Rect2i:
	if _witch.position.x == -1:
		_witch = _rect_of("J")
	return _witch


## 마녀의 집 문 앞 칸 (아래 가운데). 집이 없으면 (-1, -1)
func witch_door() -> Vector2i:
	var r: Rect2i = witch_rect()
	if r.size == Vector2i.ZERO:
		return Vector2i(-1, -1)
	return Vector2i(r.position.x + r.size.x / 2, r.end.y)


## 늪 가운데 (마녀의 집 가운데)
func swamp_center() -> Vector2:
	var r: Rect2i = witch_rect()
	return Vector2(r.position) + Vector2(r.size) / 2.0


## 늪 범위 안인가 (보라 안개 · 그늘)
func in_swamp(pos: Vector2) -> bool:
	return swamp_radius > 0.0 and witch_rect().size != Vector2i.ZERO and pos.distance_to(swamp_center()) <= swamp_radius


## 성 자리 (지도 글자 C, 4×4). 없으면 크기 0
func castle_rect() -> Rect2i:
	if _castle.position.x == -1:
		_castle = _rect_of("C")
	return _castle


func _rect_of(ch: String) -> Rect2i:
	for y in rows.size():
		var x: int = rows[y].find(ch)
		if x >= 0:
			var w: int = 1
			while x + w < rows[y].length() and rows[y][x + w] == ch:
				w += 1
			var h: int = 1
			while y + h < rows.size() and rows[y + h][x] == ch:
				h += 1
			return Rect2i(x, y, w, h)
	return Rect2i()


## 이 칸의 구역 ({} = 구역 없음)
func zone_at(pos: Vector2i) -> Dictionary:
	for z: Dictionary in zones:
		if Rect2i(int(z.x), int(z.y), int(z.w), int(z.h)).has_point(pos):
			return z
	return {}
