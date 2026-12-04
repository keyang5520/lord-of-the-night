class_name FieldMapData
extends Resource
## 지역 지도 하나 (field-map-01~03.md). data/field/<지역>.tres. 글자 한 칸 = 지도 한 칸.
## 지금은 tools/make_black_forest.py로 만들고, 손으로 고쳐도 된다.
##
## 칸 글자: . 길·땅   " 수풀(랜덤 구역: 걸으면 조우)   T 나무   # 벽·건물   ~ 물   = 다리
## 구역(zones): 사각형마다 이름·적 레벨·열리는 날·수풀 조우 목록
## 지점(points): 채집·떨어진 물건·길 잃은 사람·성 입구 …
## 보스(bosses): 정해진 자리에 서 있는 적 무리 (2026-12-04 순찰 적은 없앰, 일반 적은 수풀 조우로만)

@export var id: String = ""
@export var display_name: String = ""
@export var rows: PackedStringArray = []
## 영주가 시작하는 칸 (성 입구 앞)
@export var start: Vector2i = Vector2i.ZERO
## [{id, name, rect: Rect2i, enemy_level, unlock_day, encounters: "wolf|wolf;wolf"}]
## encounters: 수풀 조우 후보 (";"로 후보 구분, "|"로 한 무리의 적). 비우면 조우 없음
@export var zones: Array[Dictionary] = []
## [{id, kind, pos: Vector2i, item, amount, minutes, once}]
## kind: gather(채집, 매 밤) / drop(떨어진 물건, 1막에 한 번) / lost(길 잃은 사람) / exit(성 입구)
##       hidden(숨은 물건: 피 냄새·멀리 보기로 보여야 주움) / bat(박쥐 변신 지점, to = 날아갈 칸)
##       tower(박쥐 탑) / ability(동료 능력: companion, label, effect = open·loot·scout·none, tiles, bonus, text)
@export var points: Array[Dictionary] = []
## [{id, group: "wolf|ash_fang|wolf", pos: Vector2i, zone, days?, level?}]  앞에서 조사하면 전투
## days: 이 날들에만 나옴 (보름달 보스), level: 구역 대신 이 적 레벨
@export var bosses: Array[Dictionary] = []


func size() -> Vector2i:
	return Vector2i(rows[0].length() if not rows.is_empty() else 0, rows.size())


func tile(pos: Vector2i) -> String:
	if pos.y < 0 or pos.y >= rows.size() or pos.x < 0 or pos.x >= rows[pos.y].length():
		return "T"
	return rows[pos.y][pos.x]


## 이 칸이 속한 구역 (없으면 {})
func zone_at(pos: Vector2i) -> Dictionary:
	for zone in zones:
		if (zone.rect as Rect2i).has_point(pos):
			return zone
	return {}
