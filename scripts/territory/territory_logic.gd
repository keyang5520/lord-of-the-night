class_name TerritoryLogic
extends RefCounted
## 영지 규칙 (territory.md, buildings.md 7장, resources.md). 화면을 모르기 때문에 테스트에서 그대로 돌릴 수 있다.
##
## 새벽(설계): clear(pos) 개간, place(id, pos) 건설 주문, demolish(uid), assign(unit_id, uid) 동료 배치,
##   repair(ruin_id) 폐허 수리, order_search(ruin_id) 잔해 뒤지기 (day-play.md 9-1)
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

## 집사 지침 (day-events.md 1장): id → 이름. 낮 사건을 집사가 이 경향대로 판단
const DIRECTIVES: Dictionary = {"mercy": "자비롭게", "strict": "엄격하게", "practical": "실리 우선", "defense": "방어 우선"}
const TODO_PATH: String = "res://data/territory/todos.tres"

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
## 고친 폐허 id (day-play.md 9-1)
var repaired_ruins: Dictionary = {}
## 폐허마다 뒤진 횟수: ruin id → 수
var ruin_searches: Dictionary = {}
## 오늘 낮에 뒤질 폐허 id (일꾼 1명씩)
var search_orders: Array[String] = []
## 집사 지침 id ("" = 아직 안 고름)와 고른 날
var directive: String = ""
var directive_day: int = -1
## 오늘 개간한 칸 수 (할 일 "개간 3칸")
var clears_today: int = 0
## 끝낸 할 일 id (day-play.md 9-2)
var todos_done: Dictionary = {}
var _todo_list: TodoList = null
## 칸 → 폐허 (ruin_at 캐시)
var _ruin_cells: Dictionary = {}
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

## 건물 데이터 캐시: id → BuildingData. 지도를 그릴 때 칸마다 불리므로 load()는 처음 한 번만
## (load()도 캐시를 쓰지만 경로 확인 비용이 커서, 칸 400개 × 건물 수만큼 부르면 한 번 그리기에 0.4초 걸렸음)
static var _data_cache: Dictionary = {}
static var _all_cache: Array[BuildingData] = []


static func building_data(id: String) -> BuildingData:
	var data: BuildingData = _data_cache.get(id)
	if data == null:
		data = load(BUILDING_DIR + id + ".tres")
		_data_cache[id] = data
	return data


## 지금 단계에서 지을 수 있는 건물 (1단계 8종)
static func buildable_list(p_stage: int) -> Array[BuildingData]:
	if _all_cache.is_empty():
		for file_name in DirAccess.get_files_at(BUILDING_DIR):
			var path: String = BUILDING_DIR + file_name.trim_suffix(".remap")
			if path.ends_with(".tres"):
				_all_cache.append(building_data(path.get_file().trim_suffix(".tres")))
	var list: Array[BuildingData] = []
	for data in _all_cache:
		if data.unlock_stage <= p_stage and not data.ruin_only:
			list.append(data)
	list.sort_custom(func(a: BuildingData, b: BuildingData) -> bool: return a.unlock_stage < b.unlock_stage or (a.unlock_stage == b.unlock_stage and a.id < b.id))
	return list


## 칸의 땅: "." 빈 땅, "F" 숲, "R" 바위, "C" 성, "B" 건물, "H" 약초밭, "M" 버섯 동굴, "X" 폐허
func ground(pos: Vector2i) -> String:
	if building_at(pos) != {}:
		return "B"
	if not ruin_at(pos).is_empty():
		return "X"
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


## 오늘 일꾼을 쓰는 일 수 (새로 짓기 + 수리 + 업그레이드 + 잔해 뒤지기)
func under_construction() -> int:
	return buildings.filter(func(b: Dictionary) -> bool: return b.days_left > 0 or b.get("upgrading", false)).size() + search_orders.size()


## 오늘 채집에 갈 일꾼 수 (공사·뒤지기에 쓰고 남은 일꾼)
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


# ── 폐허 (day-play.md 9-1) ────────────────────────────

## 이 칸의 아직 안 고친 폐허 (없으면 {}). 지도를 그릴 때 칸마다 불리므로 칸 → 폐허를 한 번만 계산해 둔다
func ruin_at(pos: Vector2i) -> Dictionary:
	if _ruin_cells.is_empty() and not map.ruins.is_empty():
		for r: Dictionary in map.ruins:
			if r.building == "":
				continue
			var size: Vector2i = building_data(r.building).size
			for y in size.y:
				for x in size.x:
					_ruin_cells[Vector2i(r.x + x, r.y + y)] = r
	var r: Dictionary = _ruin_cells.get(pos, {})
	return {} if r.is_empty() or repaired_ruins.has(r.id) else r


## 남은 뒤지기 횟수
func searches_left(ruin_id: String) -> int:
	var r: Dictionary = map.ruin(ruin_id)
	if r.is_empty() or repaired_ruins.has(ruin_id):
		return 0
	return r.loot.size() - ruin_searches.get(ruin_id, 0)


func repair_block_reason(ruin_id: String) -> String:
	var r: Dictionary = map.ruin(ruin_id)
	if r.is_empty() or r.building == "":
		return "고칠 수 없음"
	if repaired_ruins.has(ruin_id):
		return "이미 고침"
	if search_orders.has(ruin_id):
		return "오늘 뒤지는 중"
	if gold < r.repair_gold or material < r.repair_material:
		return "비용 부족 (금화 %d / 자재 %d)" % [r.repair_gold, r.repair_material]
	if under_construction() >= workers():
		return "일꾼 부족 (%d명)" % workers()
	return ""


## 수리: 새로 짓는 값의 약 40%, 일꾼 1명, 오늘 낮에 끝남 (큰 건물도 1일). 그 자리에 건물이 섬
func repair(ruin_id: String) -> bool:
	if repair_block_reason(ruin_id) != "":
		return false
	var r: Dictionary = map.ruin(ruin_id)
	gold -= r.repair_gold
	material -= r.repair_material
	repaired_ruins[ruin_id] = true
	buildings.append({"uid": next_uid, "id": r.building, "pos": Vector2i(r.x, r.y), "days_left": 1, "assigned": "", "level": 1,
		"upgrading": false, "ruin": ruin_id})
	next_uid += 1
	return true


func search_block_reason(ruin_id: String) -> String:
	if search_orders.has(ruin_id):
		return "오늘 뒤지는 중"
	if searches_left(ruin_id) <= 0:
		return "더 나올 게 없음"
	if under_construction() >= workers():
		return "일꾼 부족 (%d명)" % workers()
	return ""


## 잔해 뒤지기 주문: 일꾼 1명이 오늘 낮에 뒤짐 (보상은 집사 보고에)
func order_search(ruin_id: String) -> bool:
	if search_block_reason(ruin_id) != "":
		return false
	search_orders.append(ruin_id)
	return true


func cancel_search(ruin_id: String) -> void:
	search_orders.erase(ruin_id)


## 보상 하나 받기: gold·blood·material·food·meat(식량으로) 또는 재료·소모품 아이템 (소모품은 런이 소지품으로 옮김)
func gain(key: String, amount: int) -> void:
	match key:
		"gold":
			gold += amount
		"blood":
			blood = mini(blood + amount, blood_cap())
		"material":
			material += amount
		"food":
			food += amount
		"meat":
			food += amount * rules.food_per_meat
		_:
			items[key] = items.get(key, 0) + amount


## 보상 묶음 → 보고용 문장 ("금화 +30, 피 주머니 +1")
func loot_text(loot: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in loot:
		var label: String = {"gold": "금화", "blood": "피", "material": "자재", "food": "식량", "meat": "고기"}.get(key, "")
		if label == "":
			var path: String = "res://data/items/%s.tres" % key
			label = (load(path) as ItemData).display_name if ResourceLoader.exists(path) else key
		parts.append("%s +%d" % [label, loot[key]])
	return ", ".join(parts)


# ── 집사 지침 · 세바스의 할 일 (day-events.md 1장, day-play.md 9-2) ──

func set_directive(id: String) -> void:
	if DIRECTIVES.has(id):
		directive = id
		directive_day = day


## 오늘의 할 일 (0~4일만, 5일부터는 의뢰 게시판)
func todos_today() -> Array[Dictionary]:
	if _todo_list == null:
		_todo_list = load(TODO_PATH)
	return _todo_list.for_day(day)


func todo_met(todo: Dictionary) -> bool:
	var arg: String = String(todo.get("arg", ""))
	match String(todo.check):
		"repair":
			for r: Dictionary in map.ruins:
				if repaired_ruins.has(r.id) and (r.id == arg or r.building == arg):
					return true
			return false
		"build":
			return buildings.any(func(b: Dictionary) -> bool: return b.id == arg)
		"directive":
			return directive_day == day
		"gather":
			return not gather_zones.is_empty()
		"search":
			return ruin_searches.get(arg, 0) > 0 or search_orders.has(arg)
		"assign":
			var b: Dictionary = assigned_building(arg.get_slice(":", 0))
			var allowed: PackedStringArray = arg.get_slice(":", 1).split("|", false)
			return not b.is_empty() and (allowed.is_empty() or allowed.has(b.id))
		"upgrade":
			return buildings.any(func(b: Dictionary) -> bool: return b.get("level", 1) >= 2 or b.get("upgrading", false))
		"clear":
			return clears_today >= int(arg)
		"blood":
			return blood >= int(arg)
	return false


## 조건을 채운 할 일을 끝내고 보상. 새로 끝낸 것의 문장 목록 (설계 중 행동할 때마다 부름)
func check_todos() -> Array[String]:
	var done: Array[String] = []
	for todo in todos_today():
		if not todos_done.has(todo.id) and todo_met(todo):
			done.append(_finish_todo(todo, todo.reward))
	return done


## 조건 대신 고르는 버튼 ("교수대를 짓지 않는다")
func choose_todo(todo_id: String) -> String:
	for todo in todos_today():
		if todo.id == todo_id and not todos_done.has(todo_id) and String(todo.get("choice", "")) != "":
			return _finish_todo(todo, todo.choice_reward)
	return ""


func _finish_todo(todo: Dictionary, reward: Dictionary) -> String:
	todos_done[todo.id] = true
	var parts: Array[String] = []
	for key: String in reward:
		var amount: int = int(reward[key])
		if key.begins_with("loyalty:"):
			var unit_id: String = key.get_slice(":", 1)
			if companions.has(unit_id):
				companions[unit_id]["loyalty"] = clampi(companions[unit_id].get("loyalty", 50) + amount, 0, 100)
			parts.append("충성 +%d" % amount)
		elif key == "happiness":
			happiness = clampi(happiness + amount, 0, 100)
			parts.append("행복 +%d" % amount)
		elif key == "fear":
			fear = clampi(fear + amount, 0, 100)
			parts.append("공포 +%d" % amount)
		else:
			gain(key, amount)
			parts.append(loot_text({key: amount}))
	return "할 일 완료: %s%s" % [todo.text, " (%s)" % ", ".join(parts) if not parts.is_empty() else ""]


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
	if ch == "R" and rng.randf() < rules.clear_rock_ore_chance:
		items["iron_ore"] = items.get("iron_ore", 0) + 1
	cleared[_key(pos)] = true
	clears_today += 1
	return ""


## 이 자리에 지을 수 없는 이유 (지을 수 있으면 "")
func place_block_reason(id: String, pos: Vector2i) -> String:
	var data: BuildingData = building_data(id)
	if data == null:
		return "없는 건물"
	if data.ruin_only:
		return "폐허 수리로만"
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
	var ruin: Dictionary = map.ruin(b.get("ruin", ""))
	if not ruin.is_empty():  # 고친 폐허는 수리비의 50%
		gold += floori(ruin.repair_gold * rules.demolish_refund)
		material += floori(ruin.repair_material * rules.demolish_refund)
	else:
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
	var base: float = 1.0 + _well_bonus(b)
	var eff: float = 1.0
	var unit_id: String = b.assigned
	if unit_id == "":
		return base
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
	return base + (eff - 1.0) * tired_mult


## 우물 반경 안의 식당 효율 +10% (buildings.md 2-2)
func _well_bonus(b: Dictionary) -> float:
	if b.id != "canteen":
		return 0.0
	for other in buildings:
		if other.id == "well" and other.days_left == 0 and _center(other).distance_to(_center(b)) <= rules.well_radius:
			return rules.well_canteen_bonus
	return 0.0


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
	# 2-2. 잔해 뒤지기 (day-play.md 9-1)
	for ruin_id in search_orders:
		var r: Dictionary = map.ruin(ruin_id)
		var n: int = ruin_searches.get(ruin_id, 0)
		if r.is_empty() or n >= r.loot.size():
			continue
		var loot: Dictionary = r.loot[n]
		for key: String in loot:
			gain(key, int(loot[key]))
		ruin_searches[ruin_id] = n + 1
		report.append("잔해 뒤지기(%s): %s" % [r.name, loot_text(loot)])
	search_orders.clear()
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
	clears_today = 0
	return report


## 식당이 줄이는 식량 비율: 효율 10%마다 2% (최대 20%)
func _canteen_saving() -> float:
	var best: float = 0.0
	for b in buildings:
		if b.id == "canteen" and b.days_left == 0:
			best = maxf(best, clampf((efficiency(b) - 1.0) * 0.2, 0.0, 0.2))
	return best


## 식당 반경 8칸 안의 주거지 비율 × 5 (효율 150%↑ 8), 교수대 반경 6칸 주거지 비율 × -5, 우물 +5
func _happiness_bonus() -> int:
	var bonus: float = rules.well_happiness * count_built("well")
	var houses: Array = buildings.filter(func(b: Dictionary) -> bool: return b.id == "house" and b.days_left == 0)
	if houses.is_empty():
		return roundi(bonus)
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
			"level": b.get("level", 1), "upgrading": b.get("upgrading", false), "ruin": b.get("ruin", "")})
	return {
		"day": day, "stage": stage, "gold": gold, "material": material, "food": food, "blood": blood,
		"residents": residents, "happiness": happiness, "fear": fear, "items": items.duplicate(),
		"buildings": list, "cleared": cleared.keys(), "fear_applied": fear_applied.keys(),
		"hunger_days": hunger_days, "next_uid": next_uid, "gather_zones": gather_zones.duplicate(),
		"orders": orders.duplicate(true),
		"directive": directive, "directive_day": directive_day, "clears_today": clears_today, "todos_done": todos_done.keys(),
		"repaired_ruins": repaired_ruins.keys(), "ruin_searches": ruin_searches.duplicate(), "search_orders": search_orders.duplicate(),
	}


static func from_dict(p_map: TerritoryMapData, p_rules: TerritoryRules, d: Dictionary) -> TerritoryLogic:
	var t := TerritoryLogic.new(p_map, p_rules)
	for key in ["day", "stage", "gold", "material", "food", "blood", "residents", "happiness", "fear", "hunger_days", "next_uid"]:
		t.set(key, int(d.get(key, t.get(key))))
	for key: String in d.get("items", {}):
		t.items[key] = int(d.items[key])
	for b: Dictionary in d.get("buildings", []):
		t.buildings.append({"uid": int(b.uid), "id": b.id, "pos": Vector2i(int(b.x), int(b.y)), "days_left": int(b.days_left), "assigned": b.assigned,
			"level": int(b.get("level", 1)), "upgrading": bool(b.get("upgrading", false)), "ruin": String(b.get("ruin", ""))})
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
	t.directive = String(d.get("directive", ""))
	t.directive_day = int(d.get("directive_day", -1))
	t.clears_today = int(d.get("clears_today", 0))
	for key in d.get("todos_done", []):
		t.todos_done[String(key)] = true
	for key in d.get("repaired_ruins", []):
		t.repaired_ruins[String(key)] = true
	for key: String in d.get("ruin_searches", {}):
		t.ruin_searches[key] = int(d.ruin_searches[key])
	for key in d.get("search_orders", []):
		t.search_orders.append(String(key))
	return t
