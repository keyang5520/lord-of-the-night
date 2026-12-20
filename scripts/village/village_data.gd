## 종족 마을 한 곳 (C-112 ⑤): 밤 지도의 마을 자리에서 들어가는 작은 쿼터뷰 지도. 데이터 `data/villages/<id>.tres`
class_name VillageData
extends Resource

## 밤 지도 자리 id (예: dwarf_village)
@export var id: String = ""
@export var display_name: String = ""
## 종족 (dwarf · were · goblin · wraith): 호감 · 분노 · 공물 규칙이 갈림
@export var race: String = ""
## 지도 크기 (칸). 마을마다 다름 (임시)
@export var size: Vector2i = Vector2i(24, 16)
@export var ground_color: Color = Color(0.25, 0.22, 0.2)
## 건물 [{id, name, cell: Vector2i, size: Vector2i, favor: int (열리는 호감), color: Color, tip}]
@export var buildings: Array[Dictionary] = []
## 걸어 다니는 마을 사람 수 (점)
@export var people: int = 8
@export var people_color: Color = Color(0.8, 0.7, 0.55)
## 영주가 들어서는 칸
@export var entry: Vector2i = Vector2i(12, 15)
## 점령 전투 3 (경비 → 경비 정예 → 마을 우두머리)
@export var occupy_battles: Array[String] = []
## 습격 전투 (적대 마을 · 「힘으로」)
@export var raid_battle: String = ""
## 점령한 마을의 매일 새벽 공물 {자원 id: 수}
@export var tribute: Dictionary = {}
## 주점 소문 (밤마다 하나)
@export var rumors: Array[String] = []
## 소문을 들으면 남는 표시 (숨은 자리 단서, C-112 ⑦ · C-176). ","로 여럿이면 아직 안 들은 첫 것부터 · heard:<숨은 자리>면 지도에 숨은 칸이 드러남. "" = 없음
@export var rumor_flag: String = ""
## 처음 듣는 소문 (단서, rumor_flag가 없을 때 이것부터)
@export var clue_rumor: String = ""
## 시장 {자원 id: [사는 값, 파는 값]} (0 = 그쪽은 안 함, 그 밤 모은 금화로)
@export var market: Dictionary = {}
## 선물 {자원 id: 수} → 호감 +rules.favor_gift (밤마다 1번). 드워프는 드워프 호감 규칙 (금화 50 · 강철 10)
@export var gifts: Dictionary = {}
## 의뢰 {site, kind, group, title} (3일마다): 받으면 그 자리에 전투 핀, 이기면 호감 +rules.favor_quest
@export var quest: Dictionary = {}
## 습격하면 얻는 것 (드워프 아닌 마을) {자원 id: 수}
@export var raid_loot: Dictionary = {}


func building(bid: String) -> Dictionary:
	for b in buildings:
		if String(b.id) == bid:
			return b
	return {}


## 칸에 있는 건물 ({} = 없음)
func building_at(cell: Vector2i) -> Dictionary:
	for b in buildings:
		if Rect2i(b.cell, b.size).has_point(cell):
			return b
	return {}
