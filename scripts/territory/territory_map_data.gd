class_name TerritoryMapData
extends Resource
## 영지 분지 지도 (territory.md 1장). data/territory/<분지>.tres. 글자 한 칸 = 한 칸.
## . 빈 땅   F 숲 (개간: 금화 5)   R 바위 (개간: 금화 10)   C 성 (처음부터, 4×4)
## H 약초밭   M 버섯 동굴 (채집 구역으로만 씀, day-play.md 3장 기둥 ②)
## P 포탈 (성 옆 2×2, 옮기기·철거 불가 → 사냥 맵, screens.md ⑱)

@export var id: String = ""
@export var display_name: String = ""
@export var rows: PackedStringArray = []
## 처음부터 있는 폐허 (day-play.md 9-1): [{id, name, building, x, y, repair_cost: {gold·wood·stone·iron: 수}, loot: [{보상 id: 수} …]}]
## building ""이면 수리 없이 뒤지기만 (성 지하 창고, x = -1). loot는 뒤질 때마다 하나씩 (gold·blood·wood·stone·iron·food·meat·아이템 id)
@export var ruins: Array[Dictionary] = []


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
	for y in rows.size():
		var x: int = rows[y].find("P")
		if x >= 0:
			var w: int = 1
			while x + w < rows[y].length() and rows[y][x + w] == "P":
				w += 1
			var h: int = 1
			while y + h < rows.size() and rows[y + h][x] == "P":
				h += 1
			return Rect2i(x, y, w, h)
	return Rect2i()
