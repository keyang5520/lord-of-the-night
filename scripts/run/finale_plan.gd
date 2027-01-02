class_name FinalePlan
extends RefCounted
## 10일 준비와 12일 결전의 구성: 깃발만 보고 셈 (밤 지도가 부름). 런에 묻는 것은 BaronPlan

const PREPS: PackedStringArray = ["powder", "wolf", "love", "fear", "bond"]
## 옆길 하나는 다스리는 길마다 다름 (Flags.ROAD10): 보통 wolf · 자애 love · 공포 fear
const ROADS: PackedStringArray = ["wolf", "love", "fear"]
## 10일 준비 (C-325: 북쪽 화약은 정해진 메인, 나머지 둘은 옆길): 이름 · 하는 일 · 결전에서 · 밤 지도 핀 제목 · 이겼을 때
static var PREP_TEXT: Dictionary = GameText.dict("baron_plan", "PREP_TEXT")
## 부탁을 마치고 나란히 서서 하는 말 (PREP_TEXT.bond.won 대신)
static var BOND_WON: Dictionary = GameText.dict("baron_plan", "BOND_WON")
const WALK_KEY: String = "baron_walk"
## 금고를 엶 (10일, 하나만): blood 피를 통째로 삼 · bribe 횃불지기 매수 (결전 첫 · 둘째 전투에서 적 하나씩 빠짐)
const GOLD_KEY: String = "prep10:gold"


## 이 판의 준비 셋: 북쪽 화약 · 길의 옆길 · 동료의 부탁
static func kinds(road: String) -> PackedStringArray:
	return PackedStringArray(["powder", road if ROADS.has(road) else "wolf", "bond"])


static func road_of(flags: Dictionary) -> String:
	return String(flags.get(Flags.ROAD10, "wolf"))


static func road_rules() -> Dictionary:
	return (load("res://data/territory/rules.tres") as TerritoryRules).road10


## 이긴 옆길에서 고를 것 [{id, label}] (늑대는 고를 것 없음)
static func road_after(kind: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var after: Dictionary = (road_rules().get(kind, {}) as Dictionary).get("after", {})
	for id: String in after:
		var fx: Dictionary = after[id]
		var parts: PackedStringArray = []
		if fx.has("blood"):
			parts.append("피 +%d" % int(fx.blood))
		if fx.has("suspicion"):
			parts.append("의심 %+d" % int(fx.suspicion))
		if fx.has("baron"):
			parts.append("결전 셋째 판 적 HP −%d%%" % roundi((1.0 - float(fx.baron)) * 100.0))
		out.append({"id": id, "label": "%s (%s)" % [String(PREP_TEXT[kind].after[id][0]), " · ".join(parts)]})
	return out


## 옆길에서 고른 것이 결전 판의 적 HP에 거는 배율
static func road_soft(flags: Dictionary, index: int) -> float:
	var after: Dictionary = (road_rules().get(road_of(flags), {}) as Dictionary).get("after", {})
	return float((after.get(String(flags.get(Flags.ROAD10_END, "")), {}) as Dictionary).get("baron", 1.0)) if index == 2 else 1.0


## 오늘 밤 지도에 놓을 준비 핀 모두 (C-325): 북쪽 화약 (메인)이 맨 앞, 옆길 둘 (길의 옆길 · 동료의 부탁)은 뒤. 끝낸 것은 빠짐
static func prep_pins(flags: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind: String in PREPS:
		var pin: Dictionary = prep_pin(flags, kind)
		if not pin.is_empty():
			out.append(pin)
	return out


## 준비 하나의 핀 ({} = 없음). 해 질 녘에 준비 이야기를 들은 뒤부터
static func prep_pin(flags: Dictionary, kind: String = "powder") -> Dictionary:
	var pick: String = String(flags.get(Flags.PREP10_PICK, ""))
	if not PREPS.has(pick.get_slice(":", 0)) or flags.has(Flags.PREP10 + kind) or flags.has(Flags.ACT_WON) or (ROADS.has(kind) and (kind != road_of(flags) or flags.has(Flags.ROAD10_END))) or (kind == "bond" and pick.get_slice(":", 0) != "bond"):
		return {}
	var row: Dictionary = road_rules()[kind] if road_rules().has(kind) else BaronRules.kept().preps.get(kind, {})
	if row.is_empty():
		return {}
	var who: String = pick.get_slice(":", 1) if kind == "bond" else ""
	var name: String = String(Vows.NAMES.get(who, ""))
	var text: Dictionary = PREP_TEXT[kind]
	var pin: Dictionary = row.duplicate(true)
	if kind == "bond":
		var spot: Array = BaronRules.kept().bond_spots.get(who, [])
		if spot.size() < 2:
			return {}
		pin.site = spot[0]
		pin.enemies = spot[1]
	pin.merge({"id": kind, "who": who, "title": String(text.pin) % name if kind == "bond" else String(text.pin),
		"won": String(BOND_WON.get(who, String(text.won) % BattleTypes.josa(name, "이", "가"))) if kind == "bond" else String(text.won)}, true)
	return pin


## 준비를 끝냄 (밤 지도에서 그 핀을 이김) → 깃발
static func prep_done(flags: Dictionary, kind: String) -> void:
	if PREPS.has(kind):
		flags[Flags.PREP10 + kind] = String(flags.get(Flags.PREP10_PICK, "")).get_slice(":", 1) if kind == "bond" else true


static func finale_battles(flags: Dictionary) -> Array:
	var out: Array = Array(BaronRules.kept().finale_battles)
	if flags.has(Flags.PREP10 + "powder"):
		out[1] = "|".join(PackedStringArray(Array(String(out[1]).split("|", false)).filter(func(id: String) -> bool: return id != "powder_bandit")))
	var walked: int = int(flags.get(WALK_KEY, 1))  # 남작군 깃발이 바르그를 이길 때까지 걸어온 칸
	if walked <= 0:
		out[0] = _drop_last(String(out[0]))
	if String(flags.get(Flags.LATE + "eyes", "")) == "scare":  # 10일 의사가 퍼뜨린 이야기에 병사 하나가 달아남 (LateDays)
		out[0] = _drop_last(String(out[0]))
	for i in 2:
		if walked >= int(BaronRules.kept().walk_extra[i]):
			out[i] = "%s|%s" % [out[i], BaronRules.kept().finale_extra]
		if String(flags.get(GOLD_KEY, "")) == "bribe":
			out[i] = _drop_last(String(out[i]))
		for n in ErrandEffects.finale_less(flags, i):
			out[i] = _drop_last(String(out[i]))
	return out


## 결전 한 판에서 맨 뒤 적 하나를 뺌 (finale_least는 남김: 준비를 다 겹쳐도 싸움은 싸움)
static func _drop_last(line: String) -> String:
	var list: PackedStringArray = line.split("|", false)
	return "|".join(list.slice(0, maxi(list.size() - 1, mini(list.size(), BaronRules.kept().finale_least))))


## 깃발이 출발 칸에서 걸어온 칸을 적어 둠 (바르그를 이기면 그 자리에서 굳음)
static func note_walk(flags: Dictionary, walked: int) -> void:
	flags[WALK_KEY] = maxi(walked, 0)


## 「결전 적 +1」: 깃발이 지금 자리에서 멈추면 결전이 어떻게 되나 ("" = 그대로)
static func walk_text(flags: Dictionary) -> String:
	if not flags.has(WALK_KEY):
		return ""
	var walked: int = int(flags[WALK_KEY])
	if walked <= 0:
		return "결전 적 −1"
	var more: int = 0
	for n: int in BaronRules.kept().walk_extra:
		more += int(walked >= n)
	return "결전 적 +%d" % more if more > 0 else ""
