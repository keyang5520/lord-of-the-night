## 종족 마을 한 곳 (C-112 ⑤): 밤 지도의 마을 자리에서 들어가는 전체 화면 풍경 (C-337). 규칙 = `data/villages/<id>.tres` · 그림 자리 = `data/villages/<id>_land.json` (도트 576×324)
class_name VillageData
extends Resource

## 밤 지도 자리 id (예: dwarf_village)
@export var id: String = ""
@export var display_name: String = ""
## 종족 (dwarf · were · goblin · wraith): 호감 · 분노 · 공물 규칙이 갈림
@export var race: String = ""
## 건물 [{id, name, favor: int (열리는 호감), tip}]. 그림 = assets/pixel/village/<id>.png · 자리는 자리표 `buildings`
@export var buildings: Array[Dictionary] = []
## 마을 사람 수 (옛 칸 지도 때의 값. 지금은 자리표 `people`이 정함)
@export var people: int = 8
## 소품 [{art: 그림 이름 (cairn · sleeper · miner · plaque는 화면이 그림), when: 고른 부탁 결과 "a|b" ("" = 늘), say: 누르면 하는 말}] (C-322 「마을에 남는 것」). 자리는 자리표 `props` (같은 art · 같은 순서)
@export var props: Array[Dictionary] = []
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
## 점령 전투 3 (경비 → 경비 정예 → 마을 우두머리)
@export var occupy_battles: Array[String] = []
## 습격 전투 (적대 마을 · 「힘으로」)
@export var raid_battle: String = ""
## 점령한 마을의 매일 새벽 공물 {자원 id: 수}
@export var tribute: Dictionary = {}
## 주점 소문 (밤마다 하나)
@export var rumors: Array[String] = []
## 1막 (far_land)에 듣는 소문: 원 바깥 땅 · 숨은 자리 이야기가 없는 것만
@export var near_rumors: Array[String] = []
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


const STAGE_FAVORS: Array[int] = [0, 30, 50, 70]
const FIRE: String = "bonfire"
const GATE: String = "old_gate"  # 마을의 포탈 (C-335)
const LAND_FILE: String = "res://data/villages/%s_land.json"

var _land: Dictionary = {}


func building(bid: String) -> Dictionary:
	for b in buildings:
		if String(b.id) == bid:
			return b
	return fire_spot() if bid == FIRE else {}


## 자리표 (C-337): 건물 · 꾸밈 · 불빛 · 사람 · 길의 자리 (도트). 열쇠는 docs/systems/field-play.md 15장
func land_data() -> Dictionary:
	if _land.is_empty():
		var path: String = LAND_FILE % id
		if FileAccess.file_exists(path):
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
			if parsed is Dictionary:
				_land = parsed
	return _land


## 건물 · 큰 모닥불 · 포탈이 선 자리 (도트, 그림의 아래 가운데). 자리표에 없으면 INF
func spot(bid: String) -> Vector2:
	var at: Array = (land_data().get("buildings", {}) as Dictionary).get(bid, [])
	return Vector2(float(at[0]), float(at[1])) if at.size() >= 2 else Vector2.INF


## 눌리는 것 모두: 자리표에 자리가 있는 건물 + 큰 모닥불
func clickables() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in buildings:
		if spot(String(b.id)).is_finite():
			out.append(b)
	var fire: Dictionary = fire_spot()
	if not fire.is_empty():
		out.append(fire)
	return out


## 가운데 큰 모닥불 (자리표 buildings의 bonfire, 없으면 {}): 건물처럼 누름
func fire_spot() -> Dictionary:
	if not (land_data().get("buildings", {}) as Dictionary).has(FIRE):
		return {}
	return {"id": FIRE, "name": "큰 모닥불", "favor": 0, "tip": "달맞이"}


## 밤빛 (그림에 곱하는 색) · 기본 불빛 색
func tint() -> Color:
	return _color(land_data().get("tint", []), Color(0.5, 0.47, 0.58))


func glow() -> Color:
	return _color(land_data().get("glow", []), Color(1.0, 0.69, 0.23))


static func _color(raw: Array, fallback: Color) -> Color:
	return Color(float(raw[0]), float(raw[1]), float(raw[2])) if raw.size() >= 3 else fallback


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


## 부탁 결과에 따라 마을에 있는 소품 [{art, at: Vector2 (도트), when, say}]: 자리는 자리표, 말은 .tres의 같은 art · 같은 순서
func props_for(result: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var nth: Dictionary = {}
	for row: Dictionary in land_data().get("props", []):
		var kind: String = String(row.art)
		var same: Array[Dictionary] = props.filter(func(p: Dictionary) -> bool: return String(p.art) == kind)
		var index: int = int(nth.get(kind, 0))
		nth[kind] = index + 1
		var when: String = String(row.get("when", ""))
		if when != "" and not when.split("|").has(result):
			continue
		var at: Array = row.at
		out.append({"art": kind, "at": Vector2(float(at[0]), float(at[1])), "when": when, "say": String(same[index].get("say", "")) if index < same.size() else ""})
	return out
