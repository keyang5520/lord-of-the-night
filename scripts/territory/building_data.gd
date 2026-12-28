class_name BuildingData
extends Resource
## 영지 건물 하나 (buildings.md). data/buildings/*.tres는 tools/csv_to_tres.gd가 docs/data/buildings.csv에서 만든다.
## 효과(effect_text)는 아직 문장 그대로 — 영지 구현(통합 체크리스트 2) 때 부품으로 나눈다.

@export var id: String = ""
@export var display_name: String = ""
## 차지하는 칸 (2x2 → (2, 2))
@export var size: Vector2i = Vector2i.ONE
@export var cost_gold: int = 0
## 건설 재료 (buildings.md 2-3, C-059: 철 → 강철)
@export var cost_wood: int = 0
@export var cost_stone: int = 0
@export var cost_steel: int = 0
@export var cost_blood: int = 0
## 판자 · 벽돌 (C-021: 4일부터 여는 건물 · 집 일부)
@export var cost_plank: int = 0
@export var cost_brick: int = 0
## 마법 재료 비용 (C-112): {mana_ore: 1, …}
@export var cost_magic: Dictionary = {}
## 건설 시간 (buildings.md 2-0, C-059): 건축공 1명 (건축 ★1) 기준 게임 분 (= 실제 초). 1단계 10 · 2단계 20 · 3단계 40 · 큰 특수 60
@export var build_seconds: int = 10
## 영지 단계 몇부터 지을 수 있나 (1~3)
@export var unlock_stage: int = 1
## 열림 사슬 (C-148, buildings.md 1장): 조건 종류 ("" = 사슬 밖 · unlock_stage만) · 값.
## start · first_res (자원 id) · res_peak (자원:수) · built (건물 id) · first_cook · night_return · residents (수) · first_prisoner · companions (수) · fang · stage (단계) · level (건물 id:레벨)
@export var unlock_by: String = ""
@export var unlock_arg: String = ""
## 동료(인재) 배치 칸이 있나 (건물당 1명)
@export var talent_slot: bool = false
## 잘 맞는 동료 id(companions.csv, cook = 마르타) 또는 2막 인재 직업(farmer …) / 동료 이름 (배치 효율 +50%·대성공)
@export var fit_job: String = ""
@export var fit_companion: String = ""
@export_multiline var effect_text: String = ""
## 쓰는 마력 용량 (resources.md)
@export var needs_mana: int = 0
## 3단계(영지) 프로토타입에 들어가는가
@export var proto: bool = false
## 건설 목록에 안 나오는 건물 (지금은 없음. C-038 전엔 폐허에서만 생기던 건물)
@export var ruin_only: bool = false
## 도구 바 건물 묶음 (screens.md ⑧-1 ⑥): housing · food · material · blood · gold · craft · support · fear · special
@export var category: String = ""
## 보관 (logistics.md, C-059): 자원 → 레벨별 상한 [1레벨, 2레벨, …] (창고 {wood: [60, 120, 180]} = 영지 상한에 더함, 식당 · 빵집 {dish: [60, 120, 200]} = 건물 안 음식)
@export var storage: Dictionary = {}
## 성 안 시설 (심문실, C-011): 지도에 안 놓고 성 창에서 지음
@export var castle_part: bool = false

@export_group("뱀파이어 건물 (C-011)")
## 매일 06:00 피 유지비 (모자라면 그날 꺼짐). upkeep_kin = 혈족 1명당 더 (혈족 회랑)
@export var upkeep_blood: int = 0
## 하루 유지비 금화 (06:00, C-186)
@export var upkeep_gold: int = 0
@export var upkeep_kin: int = 0
## 주변 영지민 기분 (aura_text가 있을 때만). 반경 0 = 영지 전체 영지민 (공포는 통치 저울 하나, C-157)
@export var aura_radius: float = 0.0
@export var aura_mood: int = 0
@export var aura_text: String = ""
## 1레벨부터 켜진 밤 보너스 id (관 안치소 lord_max_hp_10 …)
@export var night_bonus: String = ""
## 칸 (residents.md 7-1, C-020 · C-059): 주인 (주인이 없으면 멈춤) · 채집 (벌목장 · 채석장 · 광산 · 채집꾼 오두막 …) · 식량 (농장 · 낚시터 · 사냥막 · 빵집 …) · 건축공 (건축소)
@export var slots_owner: int = 0
@export var slots_gather: int = 0
@export var slots_food: int = 0
@export var slots_build: int = 0
## 레벨마다 칸 +N (건축소 2 → 3 → 4, C-059)
@export var slots_per_level: int = 0
## 레벨로 늘어나는 칸의 끝 (0 = 끝 없음, C-194: 1명짜리 생산 건물은 1 · 2 · 2)
@export var slots_max: int = 0
## 칸에 앉은 사람을 부르는 이름 (건물 창 「요리사 1/1」, 임시 이름)
@export var worker: String = ""
## 집 (residents.md 8장, C-020 · C-062): 정원 · 방 수. beds > 0이면 집
@export var beds: int = 0
@export var rooms: int = 0
## 용도 한 줄 (C-061, 20자 안팎 「~함」 체): 짓기 목록 · 툴팁 · 건물 창에 늘 보임
@export var purpose: String = ""
## 툴팁 기능 줄 (screens.md ⑧-1 건물 툴팁, 2~4줄)
@export var tooltip: PackedStringArray = []
## 영지에 지을 수 있는 수 (0 = 제한 없음, C-014 피의 목욕탕 1채)
@export var max_count: int = 0
## 설계도가 있어야 지을 수 있는 건물 (C-054 · C-057)
@export var blueprint: bool = false

@export_group("업그레이드 (day-play.md 3장 기둥 ①)")
## 1이면 업그레이드 없음, 주요 건물 12개는 3
@export var max_level: int = 1
## 레벨별 밤 재료: [2레벨 {item: 수}, 3레벨 {…}]. 금화·나무·돌·철·피는 건설비 × 2 / × 3.5 (rules.upgrade_cost_mult, C-334)
@export var upgrade_items: Array[Dictionary] = []
## 레벨별 밤 보너스 id: [2레벨, 3레벨] (weapon_atk_1, drain_plus_10 …)
@export var night_bonuses: PackedStringArray = []
## 레벨별 업그레이드 조건 (C-184): [2레벨, 3레벨], 한 칸 = "종류:값|종류:값" (built:id · level:id:n · residents:n · companions:n · research:id · stage:n)
@export var upgrade_reqs: PackedStringArray = []


## 건설비: {gold, wood, stone, steel, blood, plank, brick} (0인 것도 포함) + 마법 재료 (C-112)
func cost() -> Dictionary:
	var all: Dictionary = {"gold": cost_gold, "wood": cost_wood, "stone": cost_stone, "steel": cost_steel, "blood": cost_blood, "plank": cost_plank, "brick": cost_brick}
	for key: String in cost_magic:
		all[key] = int(cost_magic[key])
	return all


func has_aura() -> bool:
	return aura_text != ""


## 이 레벨에서 이 자원을 몇 칸 보관하나 (0 = 보관 안 함). 레벨이 표보다 높으면 마지막 값
func storage_cap(res: String, level: int = 1) -> int:
	var caps: Array = storage.get(res, [])
	return int(caps[clampi(level - 1, 0, caps.size() - 1)]) if not caps.is_empty() else 0


## 주인 칸의 일 (2026-12-09: 건물마다 따로 — 식당 = 요리, 징세소 = 세금, 나머지는 따로 정할 때까지 주인)
const OWNER_JOB: Dictionary = {"canteen": "cook", "bakery": "cook", "tax_office": "tax"}


func owner_job() -> String:
	return String(OWNER_JOB.get(id, "owner"))


## 칸 수 (kind: "cook" · "tax" · "owner" · "gather" · "food" · "build"). level을 주면 레벨마다 칸 +slots_per_level (건축소)
func slots(kind: String, level: int = 1) -> int:
	var base: int = 0
	match kind:
		"cook", "tax", "owner":
			base = slots_owner if kind == owner_job() else 0
		"gather":
			base = slots_gather
		"food":
			base = slots_food
		"build":
			base = slots_build
	var n: int = base + (slots_per_level * maxi(level - 1, 0) if base > 0 else 0)
	return mini(n, maxi(slots_max, base)) if slots_max > 0 else n


## 칸이 있는 일 (owner_job() · "gather" · "food" · "build" 중 하나, 없으면 "")
func slot_kind() -> String:
	if slots_owner > 0:
		return owner_job()
	if slots_gather > 0:
		return "gather"
	if slots_food > 0:
		return "food"
	if slots_build > 0:
		return "build"
	return ""
