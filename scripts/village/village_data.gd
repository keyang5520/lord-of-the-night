## 종족 마을 한 곳 (C-112 ⑤): 밤 지도의 마을 자리에서 들어가는 작은 쿼터뷰 지도. 데이터 `data/villages/<id>.tres`
class_name VillageData
extends Resource

## 밤 지도 자리 id (예: dwarf_village)
@export var id: String = ""
@export var display_name: String = ""
## 종족 (dwarf · were · goblin · wraith): 호감 · 분노 · 공물 규칙이 갈림
@export var race: String = ""
## 지도 크기 (칸). 마을마다 다름
@export var size: Vector2i = Vector2i(24, 16)
## 칸 지도 (C-322): . 땅 · = 길 · r 수레 길 (셋만 걸을 수 있음) · # 벽 · T 나무 · F 큰 모닥불 (2×2) · c 촛대 · g 무덤. 비면 모두 빈 땅
@export var rows: Array[String] = []
## 건물 [{id, name, cell: Vector2i, size: Vector2i, favor: int (열리는 호감), tip}]. 그림 = assets/pixel/village/<id>.png
@export var buildings: Array[Dictionary] = []
## 마을 사람 수
@export var people: int = 8
## 소품 [{art: 그림 이름 (cairn · sleeper · miner · plaque는 화면이 그림), cell, wide: 막는 칸 너비, when: 고른 부탁 결과 "a|b" ("" = 늘), say: 누르면 하는 말}] (C-322 「마을에 남는 것」)
@export var props: Array[Dictionary] = []
## 밤빛 (그림에 곱하는 색) · 불빛 색
@export var tint: Color = Color(0.5, 0.47, 0.58)
@export var glow: Color = Color(1.0, 0.69, 0.23)
## 호감 단계 이름 넷 (0 · 30 · 50 · 70부터)
@export var stage_names: Array[String] = []
## 처음 들어갔을 때 글 한 줄 · 세바스 한 줄 (런에 한 번)
@export var first_text: String = ""
@export var first_sebas: String = ""
## 놀이 id ("" = 없음): trail 냄새 쫓기 · cups 세 컵 · names 잃은 이름 찾기 · anvil 모루 박자. play_data = 놀이 글 (숫자는 FieldRules)
@export var play: String = ""
@export var play_data: Dictionary = {}
## 맞바꿈 [{give, n, get, times: 밤마다}] (금화를 안 받는 마을)
@export var barter: Array[Dictionary] = []
## 이야기 값 (망령): 들어 주면 재료를 받는 이야기들, 돌아가며
@export var stories: Array[String] = []
## 주문판 (드워프) [{res, gold}]: day % 수로 돌아감
@export var orders: Array[Dictionary] = []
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
## 의뢰 {site, kind, group, title} (마을마다 한 번): 받으면 그 자리에 전투 핀, 이기면 호감 +rules.favor_quest.
## choices가 있으면 (C-322) 도착해서 고름: [{id, label, fight: 전투로, cost: {자원: 수}, minutes, favor, text 끝난 글, note 일지 한 줄, talk 우두머리의 첫마디, gain: {자원: 수}, hint}] · after + after_scene = 이긴 자리에서 꼭 고르는 것 · dawn + dawn_scene = 다음 새벽 영지에서 고르는 것 (suspicion · items) · ask 부탁하는 말 · scene 도착한 자리의 글
@export var quest: Dictionary = {}
## 습격하면 얻는 것 (드워프 아닌 마을) {자원 id: 수}
@export var raid_loot: Dictionary = {}


const WALKABLE: String = ".=r"
const STAGE_FAVORS: Array[int] = [0, 30, 50, 70]
const FIRE: String = "bonfire"


func building(bid: String) -> Dictionary:
	for b in buildings:
		if String(b.id) == bid:
			return b
	return fire_spot() if bid == FIRE else {}


## 칸에 있는 건물 · 큰 모닥불 ({} = 없음)
func building_at(cell: Vector2i) -> Dictionary:
	for b in buildings:
		if Rect2i(b.cell, b.size).has_point(cell):
			return b
	return fire_spot() if tile_at(cell) == "F" else {}


## 가운데 큰 모닥불 (칸 지도의 F, 없으면 {}): 건물처럼 누름
func fire_spot() -> Dictionary:
	for y in rows.size():
		var x: int = rows[y].find("F")
		if x >= 0:
			return {"id": FIRE, "name": "큰 모닥불", "cell": Vector2i(x, y), "size": Vector2i(2, 2), "favor": 0, "tip": "달맞이"}
	return {}


func tile_at(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[cell.y].length():
		return "."
	return rows[cell.y][cell.x]


## 걸을 수 있는 칸인가 (칸 지도 · 건물)
func walkable(cell: Vector2i) -> bool:
	if not Rect2i(Vector2i.ZERO, size).has_point(cell) or not WALKABLE.contains(tile_at(cell)):
		return false
	return not buildings.any(func(b: Dictionary) -> bool: return Rect2i(b.cell, b.size).has_point(cell))


## 건물 문 앞 칸 (아래 가운데)
func door(b: Dictionary) -> Vector2i:
	return Vector2i(b.cell.x + b.size.x / 2, mini(b.cell.y + b.size.y, size.y - 1))


## 길 찾기 표 (대각선 없음). blocked = 더 막을 칸 (소품)
func grid(blocked: Array[Vector2i] = []) -> AStarGrid2D:
	var g := AStarGrid2D.new()
	g.region = Rect2i(Vector2i.ZERO, size)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	g.update()
	for y in size.y:
		for x in size.x:
			g.set_point_solid(Vector2i(x, y), not walkable(Vector2i(x, y)) or blocked.has(Vector2i(x, y)))
	return g


## 호감 단계 이름 (C-322)
func stage_name(favor: int) -> String:
	var out: String = ""
	for i in mini(stage_names.size(), STAGE_FAVORS.size()):
		if favor >= STAGE_FAVORS[i]:
			out = stage_names[i]
	return out


## 부탁에서 고른 것 ({} = 없음)
func quest_choice(choice: String) -> Dictionary:
	for key: String in ["choices", "after", "dawn"]:
		for c: Dictionary in quest.get(key, []):
			if String(c.id) == choice:
				return c
	return {}


## 부탁 결과에 따라 마을에 있는 소품
func props_for(result: String) -> Array[Dictionary]:
	return props.filter(func(p: Dictionary) -> bool: return String(p.get("when", "")) == "" or String(p.when).split("|").has(result))


static func prop_cells(list: Array[Dictionary]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p in list:
		for x in int(p.get("wide", 1)):
			out.append((p.cell as Vector2i) + Vector2i(x, 0))
	return out
