class_name TerritoryMapData
extends Resource
## 영지 지도 (territory.md 1장). data/territory/<지도>.tres. 글자 한 칸 = 한 칸.
## 게임은 256×256 한 장 (home_256.tres, tools/make_home_256.gd, C-010). 로직 테스트는 옛 20×20 본 분지(home_basin.tres)도 씀.
## . 빈 땅   F 나무 칸   R 돌 칸 (C-059: 못 지나감 · 못 지음, 철거 클릭 → 나무 2 · 돌 2, 빈 땅)   C 성 (처음부터, 4×4)
## H 약초밭   M 버섯 동굴 (옛 지도 그림만)
## Y 과일 덤불 (옛 지도 그림만, 못 지나감)
## P 포탈 (성 옆 2×2, 옮기기·철거 불가 → 사냥 맵, screens.md ⑱)
## L 성벽 (2026-12-11 성벽 지도 home_walled: 둘레, 못 지나감·못 지음. P는 아래 가운데 성문 = 밤 사냥 출발)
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
## 성벽 지도인가 (2026-12-11: 성문 P를 성벽처럼 그림, 포탈 그림 없음)
@export var walled: bool = false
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

var _portal: Rect2i = Rect2i(-1, -1, 0, 0)
var _castle: Rect2i = Rect2i(-1, -1, 0, 0)
var _witch: Rect2i = Rect2i(-1, -1, 0, 0)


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
