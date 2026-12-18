class_name QuestRewards
extends RefCounted
## 퀘스트 난이도 💀1~4 기본 보상 (C-141 6-2, 숫자는 임시 · C-004). 고유 보상은 퀘스트마다 따로 더함.
## spoils: 0 없음 · 1 퀘스트 전리품 3장 중 1장 · 2 3장 중 1장 (금색 1장 보장)

const TABLE: Array[Dictionary] = [
	{"gold": 20, "res": {}, "exp": 0, "spoils": 0},
	{"gold": 40, "res": {"plank": 8, "brick": 8}, "exp": 30, "spoils": 0},
	{"gold": 70, "res": {"plank": 12, "brick": 12, "steel": 5}, "exp": 60, "spoils": 1},
	{"gold": 120, "res": {"plank": 15, "brick": 15, "steel": 10}, "exp": 100, "spoils": 2},
]
## 하위 단계 하나를 끝낼 때마다 (메인 · 서브)
const STEP_GOLD: int = 15
const NAMES: Array[String] = ["쉬움", "보통", "어려움", "매우 어려움"]


static func row(grade: int) -> Dictionary:
	return TABLE[clampi(grade, 1, 4) - 1]


## 「💀💀」
static func skulls(grade: int) -> String:
	return "💀".repeat(clampi(grade, 1, 4))


## 「💀2 보통」
static func grade_text(grade: int) -> String:
	return "💀%d %s" % [clampi(grade, 1, 4), NAMES[clampi(grade, 1, 4) - 1]]


## 기본 보상 미리 보기: 「금화 40 · 판자 8 · 벽돌 8 · 경험치 30 · 퀘스트 전리품」
static func text(grade: int) -> String:
	var r: Dictionary = row(grade)
	var parts: PackedStringArray = ["금화 %d" % int(r.gold)]
	for key: String in r.res:
		parts.append("%s %d" % [TerritoryLogic.resource_name(key), int(r.res[key])])
	if int(r.exp) > 0:
		parts.append("경험치 %d" % int(r.exp))
	if int(r.spoils) > 0:
		parts.append("퀘스트 전리품 3장%s" % (" (금색 1장)" if int(r.spoils) > 1 else ""))
	return " · ".join(parts)


## 금화 · 자원만 영지에 넣음 (경험치 · 전리품은 런이) → 문장 조각들
static func give_resources(t: TerritoryLogic, grade: int) -> PackedStringArray:
	var r: Dictionary = row(grade)
	var parts: PackedStringArray = []
	if t == null:
		return parts
	t.gain("gold", int(r.gold))
	parts.append("금화 +%d" % int(r.gold))
	for key: String in r.res:
		t.gain(key, int(r.res[key]))
		parts.append("%s +%d" % [TerritoryLogic.resource_name(key), int(r.res[key])])
	return parts
