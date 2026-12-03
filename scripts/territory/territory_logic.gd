class_name TerritoryLogic
extends RefCounted
## 영지 규칙 (territory.md, buildings.md 7장, resources.md). 화면을 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
##
## 새벽(설계): clear(pos) 개간, place(id, pos) 건설 주문, demolish(uid), assign(unit_id, uid) 동료 배치
## 낮 진행: advance_day() → 완공·생산·식량·주민·행복·피로·대성공 → 집사 보고(문장 목록)
## 저장: to_dict() / from_dict()

const BUILDING_DIR: String = "res://data/buildings/"
## 성이 처음부터 품는 주민 수 (주거지가 없을 때도 시작 주민이 살 곳, 임시값)
const CASTLE_CAPACITY: int = 20

var map: TerritoryMapData
var rules: TerritoryRules
var day: int = 1
## 영지 단계 (1~3): 지을 수 있는 건물 (buildings.md 1장)
var stage: int = 1

var gold: int = 0
var material: int = 0
var food: int = 0
var blood: int = 0
var residents: int = 0
var happiness: int = 50
var fear: int = 0
## 재료 아이템 (가죽·약초·뼈 …): id → 수 (resources.md 3장)
var items: Dictionary = {}
## 지은 건물: [{uid, id, pos: Vector2i, days_left, assigned: 동료 id}] (days_left > 0이면 짓는 중)
var buildings: Array[Dictionary] = []
## 개간한 칸 "x,y"
var cleared: Dictionary = {}
## 공포를 이미 올린 교수대 uid (한 번만)
var fear_applied: Dictionary = {}
var hunger_days: int = 0
var next_uid: int = 1
## 동료 상태 (런이 넘겨줌): 동료 id → {aptitude, level, fatigue, injured}
var companions: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(p_map: TerritoryMapData, p_rules: TerritoryRules = null) -> void:
	map = p_map
	rules = p_rules if p_rules != null else TerritoryRules.new()
	gold = rules.start_gold
	material = rules.start_material
	food = rules.start_food
	blood = rules.start_blood
	residents = rules.start_residents
	happiness = rules.start_happiness
	fear = rules.start_fear


# ── 조회 ──────────────────────────────────────────────

static func building_data(id: String) -> BuildingData:
	return load(BUILDING_DIR + id + ".tres")


## 지금 단계에서 지을 수 있는 건물 (1단계 8종)
static func buildable_list(p_stage: int) -> Array[BuildingData]:
	var list: Array[BuildingData] = []
	for file_name in DirAccess.get_files_at(BUILDING_DIR):
		var path: String = BUILDING_DIR + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var data: BuildingData = load(path)
			if data.unlock_stage <= p_stage:
				list.append(data)
	list.sort_custom(func(a: BuildingData, b: BuildingData) -> bool: return a.unlock_stage < b.unlock_stage or (a.unlock_stage == b.unlock_stage and a.id < b.id))
	return list


## 칸의 땅: "." 빈 땅, "F" 숲, "R" 바위, "C" 성, "B" 건물
func ground(pos: Vector2i) -> String:
	if building_at(pos) != {}:
		return "B"
	var ch: String = map.tile(pos)
	if (ch == "F" or ch == "R") and cleared.has(_key(pos)):
		return "."
	return ch


func building_at(pos: Vector2i) -> Dictionary:
	for b in buildings:
		if Rect2i(b.pos, building_data(b.id).size).has_point(pos):
			return b
	return {}


func by_uid(uid: int) -> Dictionary:
	for b in buildings:
		if b.uid == uid:
			return b
	return {}


func workers() -> int:
	return maxi(residents / rules.residents_per_worker, rules.min_workers)


func under_construction() -> int:
	return buildings.filter(func(b: Dictionary) -> bool: return b.days_left > 0).size()


func count_built(id: String) -> int:
	return buildings.filter(func(b: Dictionary) -> bool: return b.id == id and b.days_left == 0).size()


func blood_cap() -> int:
	return rules.blood_cap_base + rules.blood_cap_per_bank * count_built("blood_vault")


## 주거지 수용량 (성 + 주거지 10씩)
func housing() -> int:
	return CASTLE_CAPACITY + 10 * count_built("house")


## 하루 식량 필요량 (식당이 줄여 줌)
func food_need() -> int:
	var need: float = residents * rules.food_per_resident + companions.size() * rules.food_per_companion
	return ceili(need * (1.0 - _canteen_saving()))


# ── 새벽: 설계 ────────────────────────────────────────

## 개간: 숲 금화 5 (자재 +3), 바위 금화 10 (자재 +5). 못 하면 이유
func clear(pos: Vector2i) -> String:
	var ch: String = ground(pos)
	if ch != "F" and ch != "R":
		return "개간할 숲·바위가 아니다"
	var cost: int = rules.clear_forest_gold if ch == "F" else rules.clear_rock_gold
	if gold < cost:
		return "금화 부족 (%d)" % cost
	gold -= cost
	material += rules.clear_forest_material if ch == "F" else rules.clear_rock_material
	cleared[_key(pos)] = true
	return ""


## 이 자리에 지을 수 없는 이유 (지을 수 있으면 "")
func place_block_reason(id: String, pos: Vector2i) -> String:
	var data: BuildingData = building_data(id)
	if data == null:
		return "없는 건물"
	if data.unlock_stage > stage:
		return "영지 %d단계부터" % data.unlock_stage
	if gold < data.cost_gold or material < data.cost_material or blood < data.cost_blood:
		return "비용 부족"
	for y in data.size.y:
		for x in data.size.x:
			if ground(pos + Vector2i(x, y)) != ".":
				return "빈 땅이 아님"
	if under_construction() >= workers():
		return "일꾼 부족 (%d명)" % workers()
	return ""


## 건설 주문: 비용을 내고 다음 낮부터 짓는다 (큰 건물은 2일)
func place(id: String, pos: Vector2i) -> bool:
	if place_block_reason(id, pos) != "":
		return false
	var data: BuildingData = building_data(id)
	gold -= data.cost_gold
	material -= data.cost_material
	blood -= data.cost_blood
	buildings.append({"uid": next_uid, "id": id, "pos": pos, "days_left": data.build_days, "assigned": ""})
	next_uid += 1
	return true


## 철거: 비용의 50% 돌려받음
func demolish(uid: int) -> bool:
	var b: Dictionary = by_uid(uid)
	if b.is_empty():
		return false
	var data: BuildingData = building_data(b.id)
	gold += floori(data.cost_gold * rules.demolish_refund)
	material += floori(data.cost_material * rules.demolish_refund)
	blood += floori(data.cost_blood * rules.demolish_refund)
	if b.id == "gallows" and fear_applied.has(uid):
		fear = maxi(fear - 10, 0)  # 철거하면 -10 (buildings.md)
	buildings.erase(b)
	return true


## 동료 배치 못 하는 이유 ("" = 가능)
func assign_block_reason(unit_id: String, uid: int) -> String:
	var b: Dictionary = by_uid(uid)
	if b.is_empty():
		return "건물이 없음"
	if not building_data(b.id).talent_slot:
		return "배치 칸이 없는 건물"
	var info: Dictionary = companions.get(unit_id, {})
	if info.is_empty():
		return "동료가 아님"
	if info.get("injured", false):
		return "부상"
	if info.get("fatigue", 0) >= rules.fatigue_no_work:
		return "탈진 (피로 %d)" % info.fatigue
	return ""


func assign(unit_id: String, uid: int) -> bool:
	if assign_block_reason(unit_id, uid) != "":
		return false
	unassign(unit_id)
	var b: Dictionary = by_uid(uid)
	b.assigned = unit_id
	return true


func unassign(unit_id: String) -> void:
	for b in buildings:
		if b.assigned == unit_id:
			b.assigned = ""


func assigned_building(unit_id: String) -> Dictionary:
	for b in buildings:
		if b.assigned == unit_id:
			return b
	return {}


## 건물 효율 (territory.md 4장): 100% + 아무나 20% / 맞는 동료 50% + 적성 + 레벨당 2%, × 피로
func efficiency(b: Dictionary) -> float:
	if b.days_left > 0:
		return 0.0
	var eff: float = 1.0
	var unit_id: String = b.assigned
	if unit_id == "":
		return eff
	var data: BuildingData = building_data(b.id)
	var info: Dictionary = companions.get(unit_id, {})
	var fit: bool = data.fit_job == unit_id
	eff += rules.eff_fit_job if fit else rules.eff_any_talent
	if fit:
		eff += rules.eff_aptitude.get(info.get("aptitude", "C"), 0.0)
	eff += rules.eff_per_level * (info.get("level", 1) - 1)
	var fatigue: int = info.get("fatigue", 0)
	var tired_mult: float = 1.0 if fatigue < rules.fatigue_tired else (0.7 if fatigue < rules.fatigue_exhausted else 0.4)
	# 피로는 동료가 더해 준 몫에만 (주민만으로도 100%는 돌아감)
	return 1.0 + (eff - 1.0) * tired_mult


# ── 낮 진행 ───────────────────────────────────────────

## 하루를 돌리고 집사 보고 문장을 돌려준다
func advance_day() -> Array[String]:
	var report: Array[String] = []
	# 1. 건설
	for b in buildings:
		if b.days_left > 0:
			b.days_left -= 1
			if b.days_left == 0:
				report.append("완공: %s" % building_data(b.id).display_name)
				if b.id == "gallows" and not fear_applied.has(b.uid):
					fear_applied[b.uid] = true
					fear = mini(fear + 10, 100)
					report.append("교수대가 섰습니다. 주민들이 갑자기 예의 바르게 굽니다. (공포 +10)")
	# 2. 생산
	var happy: float = 1.0 + (rules.happy_production_bonus if happiness >= rules.happy_bonus_threshold else 0.0)
	var fear_mult: float = 1.0 + fear / 100.0
	for b in buildings:
		var eff: float = efficiency(b)
		if eff <= 0.0:
			continue
		var crit: bool = rng.randf() < eff * rules.critical_per_efficiency
		match b.id:
			"tax_office":
				var tax: int = roundi(residents * 1 * eff * fear_mult * happy)
				gold += tax
				report.append("징세소: 금화 +%d" % tax)
				if crit:
					gold += 50
					report.append("대성공! 숨은 세금 발견 (금화 +50)")
			"hunting_lodge":
				var meat: int = roundi(10 * eff * happy)
				food += meat
				items["hide"] = items.get("hide", 0) + 1
				report.append("사냥막: 식량 +%d, 가죽 +1" % meat)
				if crit:
					food += 15
					items["hide"] = items.get("hide", 0) + 3
					report.append("대성공! 큰 사냥감 (식량 +15, 가죽 +3)")
			"blood_vault":
				var donated: int = roundi(residents / 10 * 2 * eff * fear_mult)
				var before: int = blood
				blood = mini(blood + donated, blood_cap())
				report.append("혈창고: 헌혈 피 +%d" % (blood - before))
				if crit:
					blood = mini(blood + 20, blood_cap())
					report.append("대성공! 희귀 혈액형 (피 +20)")
	# 3. 식량
	var need: int = food_need()
	if food >= need:
		food -= need
		hunger_days = 0
		report.append("식량 -%d (남은 식량 %d)" % [need, food])
	else:
		food = 0
		hunger_days += 1
		happiness = maxi(happiness - rules.hunger_happiness, 0)
		report.append("식량이 모자랍니다! 배고픈 주민들이 웅성거립니다. (행복 -%d)" % rules.hunger_happiness)
	# 4. 행복: 목표값으로 하루 5씩 다가감 (식당 범위 +5, 교수대 범위 -5)
	var target: int = rules.start_happiness + _happiness_bonus()
	if hunger_days == 0:
		happiness = clampi(happiness + clampi(target - happiness, -5, 5), 0, 100)
	# 5. 주민
	if hunger_days >= rules.hunger_leave_days or happiness <= rules.leave_happiness:
		var leaving: int = mini(rules.leave_per_day, residents)
		residents -= leaving
		report.append("주민 %d명이 떠났습니다." % leaving)
	elif happiness >= rules.migrate_happiness and residents < housing():
		var arriving: int = mini(rules.migrate_per_day, housing() - residents)
		residents += arriving
		report.append("새 주민 %d명이 찾아왔습니다." % arriving)
	elif residents >= housing():
		report.append("살 곳이 없어 이주민이 돌아갔습니다. (주거지가 필요합니다)")
	# 6. 피로
	var lodging_left: int = rules.lodging_capacity * count_built("barracks_rest")
	for unit_id: String in companions:
		var info: Dictionary = companions[unit_id]
		var change: int = rules.fatigue_work
		if assigned_building(unit_id).is_empty() and lodging_left > 0:
			change = rules.fatigue_lodging
			lodging_left -= 1
		info.fatigue = clampi(info.get("fatigue", 0) + change, 0, 100)
	day += 1
	return report


## 식당이 줄이는 식량 비율: 효율 10%마다 2% (최대 20%)
func _canteen_saving() -> float:
	var best: float = 0.0
	for b in buildings:
		if b.id == "canteen" and b.days_left == 0:
			best = maxf(best, clampf((efficiency(b) - 1.0) * 0.2, 0.0, 0.2))
	return best


## 식당 반경 8칸 안의 주거지 비율 × 5 (효율 150%↑ 8), 교수대 반경 6칸 주거지 비율 × -5
func _happiness_bonus() -> int:
	var houses: Array = buildings.filter(func(b: Dictionary) -> bool: return b.id == "house" and b.days_left == 0)
	if houses.is_empty():
		return 0
	var bonus: float = 0.0
	for other in buildings:
		if other.days_left > 0:
			continue
		var radius: int = 8 if other.id == "canteen" else (6 if other.id == "gallows" else 0)
		if radius == 0:
			continue
		var covered: int = houses.filter(func(h: Dictionary) -> bool: return _center(h).distance_to(_center(other)) <= radius).size()
		var size: float = (8.0 if efficiency(other) >= 1.5 else 5.0) if other.id == "canteen" else -5.0
		bonus += size * covered / houses.size()
	return roundi(bonus)


func _center(b: Dictionary) -> Vector2:
	return Vector2(b.pos) + Vector2(building_data(b.id).size) / 2.0


static func _key(pos: Vector2i) -> String:
	return "%d,%d" % [pos.x, pos.y]


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	var list: Array = []
	for b in buildings:
		list.append({"uid": b.uid, "id": b.id, "x": b.pos.x, "y": b.pos.y, "days_left": b.days_left, "assigned": b.assigned})
	return {
		"day": day, "stage": stage, "gold": gold, "material": material, "food": food, "blood": blood,
		"residents": residents, "happiness": happiness, "fear": fear, "items": items.duplicate(),
		"buildings": list, "cleared": cleared.keys(), "fear_applied": fear_applied.keys(),
		"hunger_days": hunger_days, "next_uid": next_uid,
	}


static func from_dict(p_map: TerritoryMapData, p_rules: TerritoryRules, d: Dictionary) -> TerritoryLogic:
	var t := TerritoryLogic.new(p_map, p_rules)
	for key in ["day", "stage", "gold", "material", "food", "blood", "residents", "happiness", "fear", "hunger_days", "next_uid"]:
		t.set(key, int(d.get(key, t.get(key))))
	for key: String in d.get("items", {}):
		t.items[key] = int(d.items[key])
	for b: Dictionary in d.get("buildings", []):
		t.buildings.append({"uid": int(b.uid), "id": b.id, "pos": Vector2i(int(b.x), int(b.y)), "days_left": int(b.days_left), "assigned": b.assigned})
	for key in d.get("cleared", []):
		t.cleared[String(key)] = true
	for key in d.get("fear_applied", []):
		t.fear_applied[int(key)] = true
	return t
