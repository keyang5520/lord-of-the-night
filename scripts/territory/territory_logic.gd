class_name TerritoryLogic
extends RefCounted
## 영지 규칙 (territory.md, buildings.md 7장, resources.md). 화면을 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
##
## 새벽(설계): clear(pos) 개간, place(id, pos) 건설 주문, demolish(uid), assign(unit_id, uid) 동료 배치
## 낮 진행: advance_day() → 완공·생산·식량·주민·행복·피로·대성공 → 집사 보고(문장 목록)
## 저장: to_dict() / from_dict()

const BUILDING_DIR: String = "res://data/buildings/"
## 밤 보너스 설명 (화면용, day-play.md 3장 기둥 ①). (구현 전)은 아직 효과 없음
const BONUS_TEXT: Dictionary = {
	"weapon_atk_1": "파티 공격력 +1",
	"element_dmg_15": "무기 속성 피해 +15% (구현 전)",
	"drain_plus_10": "영주 흡혈 +10%",
	"hp_cost_minus_1": "영주 스킬 HP 소모 -1%p",
	"max_hp_10": "출정 시 파티 최대 HP +10%",
	"post_heal_5": "전투 후 HP 5% 회복",
	"companion_heal_5": "전투 후 동료 HP 5% 회복",
	"companion_heal_10": "전투 후 동료 HP 10% 회복",
	"sight_minus_10": "적 시야 -10% (선제 쉬움)",
	"first_turn_ap_1": "선제 전투 첫 턴 행동력 +1",
	"depart_fatigue_15": "출정 피로 +20 → +15",
	"battle_fatigue_5": "전투 피로 +10 → +5",
	"weaken_one": "전투 시작 시 적 1명 약화",
	"weaken_all": "전투 시작 시 적 전원 약화",
	"loyalty_1": "동료 충성 매일 +1 (구현 전)",
	"pair_bonus_15": "좋은 궁합 보너스 +15% (구현 전)",
	"max_mp_10": "동료 최대 MP +10%",
	"mp_regen_12": "매 턴 MP 회복 12%",
	"def_plus_1": "파티 방어력 +1",
	"counter_dmg_20": "반격 피해 +20% (구현 전)",
	"exp_10": "경험치 +10%",
	"exp_20": "경험치 +20%",
	"research_2days": "연구 2일 (구현 전)",
	"research_gold_20": "연구 금색 확률 +20% (구현 전)",
}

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
## 지은 건물: [{uid, id, pos: Vector2i, days_left, assigned: 동료 id, level, upgrading}]
## days_left > 0이면 짓는 중, upgrading이면 오늘 낮에 레벨이 오름 (그동안도 원래 레벨로 일함)
var buildings: Array[Dictionary] = []
## 개간한 칸 "x,y"
var cleared: Dictionary = {}
## 채집 구역으로 정한 칸 "x,y" (정한 순서대로 일꾼이 감)
var gather_zones: Array[String] = []
## 오늘 대장간 주문: [{id, grade}] → 낮이 끝나면 finished_gear로
var orders: Array[Dictionary] = []
## 완성된 장비 (런이 가져감): [{id, grade, label}]
var finished_gear: Array[Dictionary] = []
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
	items = rules.start_items.duplicate()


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


## 칸의 땅: "." 빈 땅, "F" 숲, "R" 바위, "C" 성, "B" 건물, "H" 약초밭, "M" 버섯 동굴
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


## 오늘 일꾼을 쓰는 공사 수 (새로 짓기 + 업그레이드)
func under_construction() -> int:
	return buildings.filter(func(b: Dictionary) -> bool: return b.days_left > 0 or b.get("upgrading", false)).size()


## 오늘 채집에 갈 일꾼 수 (공사에 쓰고 남은 일꾼)
func gather_workers() -> int:
	return clampi(workers() - under_construction(), 0, gather_zones.size())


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
	buildings.append({"uid": next_uid, "id": id, "pos": pos, "days_left": data.build_days, "assigned": "", "level": 1, "upgrading": false})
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


## 업그레이드 비용: {gold, material, blood, items: {id: 수}}. 더 못 올리면 {}
func upgrade_cost(b: Dictionary) -> Dictionary:
	var data: BuildingData = building_data(b.id)
	var level: int = b.get("level", 1)
	if level >= data.max_level:
		return {}
	var mult: float = rules.upgrade_cost_mult[level - 1]
	return {"gold": ceili(data.cost_gold * mult), "material": ceili(data.cost_material * mult),
		"blood": ceili(data.cost_blood * mult), "items": data.upgrade_items[level - 1]}


func upgrade_block_reason(uid: int) -> String:
	var b: Dictionary = by_uid(uid)
	if b.is_empty():
		return "건물이 없음"
	if b.days_left > 0:
		return "짓는 중"
	if b.get("upgrading", false):
		return "오늘 올리는 중"
	var cost: Dictionary = upgrade_cost(b)
	if cost.is_empty():
		return "최고 레벨" if building_data(b.id).max_level > 1 else "업그레이드 없음"
	if b.get("level", 1) + 1 >= 3 and stage < rules.level3_stage:
		return "3레벨은 영지 %d단계부터" % rules.level3_stage
	if gold < cost.gold or material < cost.material or blood < cost.blood:
		return "비용 부족"
	for item: String in cost["items"]:
		if items.get(item, 0) < cost["items"][item]:
			return "재료 부족 (%s %d개)" % [item, cost["items"][item]]
	if under_construction() >= workers():
		return "일꾼 부족 (%d명)" % workers()
	return ""


## 업그레이드 주문: 비용·재료를 내고 오늘 낮에 레벨이 오름 (일꾼 1명)
func upgrade(uid: int) -> bool:
	if upgrade_block_reason(uid) != "":
		return false
	var b: Dictionary = by_uid(uid)
	var cost: Dictionary = upgrade_cost(b)
	gold -= cost.gold
	material -= cost.material
	blood -= cost.blood
	for item: String in cost["items"]:
		items[item] -= cost["items"][item]
	b.upgrading = true
	return true


## 지금 건물 레벨로 켜진 밤 보너스 id 목록 (day-play.md 3장 기둥 ①)
func night_bonuses() -> Array[String]:
	var list: Array[String] = []
	for b in buildings:
		var data: BuildingData = building_data(b.id)
		if b.days_left > 0 or data.night_bonuses.is_empty():
			continue
		for lv in range(2, b.get("level", 1) + 1):
			var id: String = data.night_bonuses[lv - 2]
			if id != "" and not list.has(id):
				list.append(id)
	return list


# ── 대장간 (equipment.md 6장, buildings.md 7-2) ───────

## 완공된 대장간 (없으면 {})
func smithy() -> Dictionary:
	for b in buildings:
		if b.id == "smithy" and b.days_left == 0:
			return b
	return {}


func smithy_efficiency() -> float:
	var b: Dictionary = smithy()
	return efficiency(b) if not b.is_empty() else 0.0


## 지금 만들 수 있는 장비 (대장간 제작, 재질 단계 ≤ 영지 단계)
func craft_recipes() -> Array[EquipmentData]:
	var list: Array[EquipmentData] = []
	for file_name in DirAccess.get_files_at("res://data/equipment/"):
		var path: String = "res://data/equipment/" + file_name.trim_suffix(".remap")
		if path.ends_with(".tres"):
			var data: EquipmentData = load(path)
			if data.source == "smithy" and data.tier <= stage:
				list.append(data)
	list.sort_custom(func(a: EquipmentData, b: EquipmentData) -> bool: return a.tier < b.tier or (a.tier == b.tier and a.id < b.id))
	return list


## 제작 등급: 볼크(대장장이)가 대장간에 있으면 고급, 8레벨↑이면 희귀 (equipment.md 4장)
func craft_grade() -> BattleTypes.Grade:
	var b: Dictionary = smithy()
	if b.is_empty() or b.assigned != "blacksmith":
		return BattleTypes.Grade.COMMON
	return BattleTypes.Grade.RARE if companions.get("blacksmith", {}).get("level", 1) >= rules.smithy_rare_level else BattleTypes.Grade.UNCOMMON


func craft_cost(data: EquipmentData) -> Dictionary:
	var discount: float = 0.9 if smithy_efficiency() >= rules.smithy_bonus_eff[1] else 1.0
	var materials: Dictionary = {}
	for item: String in data.cost_materials:
		materials[item] = ceili(data.cost_materials[item] * discount)
	return {"gold": data.cost_gold, "items": materials}


func max_orders() -> int:
	return 2 if smithy_efficiency() >= rules.smithy_bonus_eff[1] else 1


func craft_block_reason(data: EquipmentData) -> String:
	if smithy().is_empty():
		return "대장간이 필요"
	if orders.size() >= max_orders():
		return "오늘 주문은 %d개까지" % max_orders()
	var cost: Dictionary = craft_cost(data)
	if gold < cost.gold:
		return "금화 부족"
	for item: String in cost["items"]:
		if items.get(item, 0) < cost["items"][item]:
			return "재료 부족 (%s)" % item
	return ""


## 제작 주문: 비용을 내고 오늘 낮이 끝나면 완성
func order_craft(data: EquipmentData) -> bool:
	if craft_block_reason(data) != "":
		return false
	var cost: Dictionary = craft_cost(data)
	gold -= cost.gold
	for item: String in cost["items"]:
		items[item] -= cost["items"][item]
	orders.append({"id": data.id, "grade": craft_grade()})
	return true


## 채집 구역으로 정하기/풀기. 숲·바위·약초밭·버섯 동굴만. 바꿨으면 ""
func toggle_gather_zone(pos: Vector2i) -> String:
	var key: String = _key(pos)
	if gather_zones.has(key):
		gather_zones.erase(key)
		return ""
	if not ground(pos) in ["F", "R", "H", "M"]:
		return "숲·바위·약초밭·버섯 동굴만 채집 구역이 됨"
	gather_zones.append(key)
	return ""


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
	# 오늘 채집에 갈 일꾼은 공사가 끝나기 전에 정함 (공사하던 일꾼이 채집까지 하지 않게)
	var gatherers: int = gather_workers()
	# 1. 건설 (업그레이드는 낮이 끝날 때: 오늘은 원래 레벨로 일함)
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
		eff *= 1.0 + rules.production_per_level * (b.get("level", 1) - 1)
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
	# 2-1. 채집 구역: 공사에 쓰고 남은 일꾼이 정한 순서대로
	for i in gatherers:
		var key: String = gather_zones[i]
		var pos := Vector2i(int(key.get_slice(",", 0)), int(key.get_slice(",", 1)))
		match ground(pos):
			"F":
				material += rules.gather_forest_material
				report.append("채집(숲): 자재 +%d" % rules.gather_forest_material)
			"R":
				material += rules.gather_rock_material
				var ore: bool = rng.randf() < rules.gather_rock_ore_chance
				if ore:
					items["iron_ore"] = items.get("iron_ore", 0) + 1
				report.append("채집(바위): 자재 +%d%s" % [rules.gather_rock_material, ", 철광석 +1" if ore else ""])
			"H":
				items["herb"] = items.get("herb", 0) + rules.gather_herb
				report.append("채집(약초밭): 약초 +%d" % rules.gather_herb)
			"M":
				items["mushroom"] = items.get("mushroom", 0) + rules.gather_mushroom
				var blood_mushroom: bool = fear >= rules.blood_mushroom_fear
				if blood_mushroom:
					blood = mini(blood + 2, blood_cap())
				report.append("채집(버섯 동굴): 버섯 +%d%s" % [rules.gather_mushroom, ", 피버섯 (피 +2)" if blood_mushroom else ""])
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
	# 6-1. 대장간 주문 완성 (주문마다 대성공: 한 등급 위 "명품")
	var smithy_eff: float = smithy_efficiency()
	for order in orders:
		var grade: int = order.grade
		var label: String = ""
		if rng.randf() < smithy_eff * rules.critical_per_efficiency and grade < BattleTypes.Grade.RARE:
			grade += 1
			label = "명품"
			report.append("대성공! 볼크가 오늘은 망치를 사랑스럽게 내려쳤습니다. (명품)")
		finished_gear.append({"id": order.id, "grade": grade, "label": label})
		var data: EquipmentData = load("res://data/equipment/%s.tres" % order.id)
		report.append("대장간: %s%s 완성" % ["명품 " if label != "" else "", data.display_name])
	orders.clear()
	# 7. 업그레이드 완료
	for b in buildings:
		if b.get("upgrading", false):
			b.upgrading = false
			b.level = b.get("level", 1) + 1
			var data: BuildingData = building_data(b.id)
			report.append("%s %d레벨! 밤 보너스: %s" % [data.display_name, b.level, BONUS_TEXT.get(data.night_bonuses[b.level - 2], "")])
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
		list.append({"uid": b.uid, "id": b.id, "x": b.pos.x, "y": b.pos.y, "days_left": b.days_left, "assigned": b.assigned,
			"level": b.get("level", 1), "upgrading": b.get("upgrading", false)})
	return {
		"day": day, "stage": stage, "gold": gold, "material": material, "food": food, "blood": blood,
		"residents": residents, "happiness": happiness, "fear": fear, "items": items.duplicate(),
		"buildings": list, "cleared": cleared.keys(), "fear_applied": fear_applied.keys(),
		"hunger_days": hunger_days, "next_uid": next_uid, "gather_zones": gather_zones.duplicate(),
		"orders": orders.duplicate(true),
	}


static func from_dict(p_map: TerritoryMapData, p_rules: TerritoryRules, d: Dictionary) -> TerritoryLogic:
	var t := TerritoryLogic.new(p_map, p_rules)
	for key in ["day", "stage", "gold", "material", "food", "blood", "residents", "happiness", "fear", "hunger_days", "next_uid"]:
		t.set(key, int(d.get(key, t.get(key))))
	for key: String in d.get("items", {}):
		t.items[key] = int(d.items[key])
	for b: Dictionary in d.get("buildings", []):
		t.buildings.append({"uid": int(b.uid), "id": b.id, "pos": Vector2i(int(b.x), int(b.y)), "days_left": int(b.days_left), "assigned": b.assigned,
			"level": int(b.get("level", 1)), "upgrading": bool(b.get("upgrading", false))})
	for key in d.get("cleared", []):
		t.cleared[String(key)] = true
	t.items.clear()
	for key: String in d.get("items", {}):
		t.items[key] = int(d.items[key])
	for order: Dictionary in d.get("orders", []):
		t.orders.append({"id": order.id, "grade": int(order.grade)})
	for key in d.get("gather_zones", []):
		t.gather_zones.append(String(key))
	for key in d.get("fear_applied", []):
		t.fear_applied[int(key)] = true
	return t
