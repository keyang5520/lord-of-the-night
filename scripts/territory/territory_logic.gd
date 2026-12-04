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
## 영지 자원 6종 (resources.md 1장, 2026-12-04): 변수 이름 → 화면 이름
const RESOURCE_NAMES: Dictionary = {"blood": "피", "gold": "금화", "wood": "나무", "stone": "돌", "iron": "철", "food": "식량"}

## 성이 처음부터 품는 하인 수 (주거지가 없을 때도 시작 하인이 살 곳, 임시값). 주거지 1채 10명
const CASTLE_CAPACITY: int = 20
const HOUSE_CAPACITY: int = 10

var map: TerritoryMapData
var rules: TerritoryRules
var day: int = 1
## 영지 단계 (1~3): 지을 수 있는 건물 (buildings.md 1장)
var stage: int = 1

var gold: int = 0
## 건설 재료 (2026-12-04 자재 → 나무·돌·철, resources.md)
var wood: int = 0
var stone: int = 0
var iron: int = 0
var food: int = 0
var blood: int = 0
## 하인 한 명씩 + 구울 (residents.md, thralls.md)
var book: ResidentBook
## 성의 일: 지하 감옥 · 알현 · 장날 · 피의 서약 (dungeon.md, audience.md, merchant.md, thralls.md)
var castle: CastleLogic
## 하인 수 (설정하면 이주민을 만들거나 기분 나쁜 순으로 내보냄 — 테스트·밤 구출용)
var residents: int:
	get:
		return book.people.size()
	set(value):
		if value > book.people.size():
			book.add_new(value - book.people.size(), "migrant")
		elif value < book.people.size():
			book.leave_unhappiest(book.people.size() - value)
		book.assign_jobs()  # 일꾼 = 실제 사람 (C-005)
## 영지 행복 = 하인 기분 평균, 영지 공포 = 하인 공포 평균 (residents.md 2장). 직접 바꾸지 말고 book으로
var happiness: int:
	get:
		return book.average_mood()
var fear: int:
	get:
		return book.average_fear()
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
## 밤 근무를 처리한 날 (그 날 새벽 전의 밤). 같은 밤을 두 번 하지 않게 (residents.md 7-1)
var slept_day: int = 0
var hunger_days: int = 0
var next_uid: int = 1
## 동료 상태 (런이 넘겨줌): 동료 id → {aptitude, level, fatigue, injured}
var companions: Dictionary = {}
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _castle_center: Vector2 = Vector2(-1, -1)
## 자원 바 증감 (screens.md ⑧-1 ②): 마지막 낮이 시작될 때 가진 양 · 그 낮 동안 바뀐 양 (자원 6종 + 재료 아이템)
var prev_amounts: Dictionary = {}
var day_delta: Dictionary = {}
## 자원 바 고정 칸 2개: 재료 아이템 id ("" = 없음)
var pinned: Array[String] = ["", ""]
## 오늘 낮이 몇 시간 지났나 (0 ~ HOURS, 06:00부터). 낮 시계가 한 시간마다 work_hour를 부름 (R-09)
var hour: int = 0
## 오늘 06:00 정리(start_day)를 했나
var day_started: bool = false
## 시각별 자원 (i번째 = 06:00 + i시간, amounts()). 어제 것과 비교해 자원 바 ▲▼ (어제 이맘때보다)
var today_snaps: Array = []
var yesterday_snaps: Array = []
## 오늘 낮 동안 모인 보고 문장 · 하루치를 나눠 쌓는 소수 (열쇠 → 남은 소수) · 오늘 받은 양 (열쇠 → 정수). 낮 도중 저장에도 들어감
var _day_report: Array[String] = []
## 화면 사건 기록에 아직 안 옮긴 문장 (바로 완공) · 방금 바로 완공된 건물 uid (화면이 그 건물 창을 엶, 0 = 없음)
var events: Array[String] = []
var just_completed: int = 0
## 일꾼 목표 보정 (일자리 목록 「일꾼」 [−][+], C-006 3장). 저장됨
var worker_extra: int = 0
var _acc: Dictionary = {}
var _got: Dictionary = {}


func _init(p_map: TerritoryMapData, p_rules: TerritoryRules = null) -> void:
	map = p_map
	rules = p_rules if p_rules != null else TerritoryRules.new()
	gold = rules.start_gold
	wood = rules.start_wood
	stone = rules.start_stone
	iron = rules.start_iron
	food = rules.start_food
	blood = rules.start_blood
	items = rules.start_items.duplicate()
	book = ResidentBook.new(self)
	castle = CastleLogic.new(self)
	book.start_population(rules.start_residents)
	book.assign_jobs()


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


## 칸의 땅: "." 빈 땅, "F" 숲, "R" 바위, "C" 성, "B" 건물, "H" 약초밭, "M" 버섯 동굴, "X" 폐허 , "P" 포탈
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


## 낮 일꾼 = 실제로 「일꾼」을 맡아 낮에 일하는 하인 (낮·연속 근무, 쓰러지지 않음) + 오늘 일할 수 있는 구울 (C-005, thralls.md 4장).
## 일손·밤 근무 하인은 안 셈. 하인의 일은 book.assign_jobs()가 정함
func workers() -> int:
	return day_worker_people() + book.working_ghouls()


func day_worker_people() -> int:
	return book.people.filter(func(p: Dictionary) -> bool: return p.job == "worker" and book.works_in(p, "day")).size()


## 자동으로 일꾼에 넣는 목표: 하인 3명당 1, 최소 2 (C-005) + 일자리 목록 [−][+]로 바꾼 만큼 (C-006). 일할 수 있는 사람이 모자라면 그만큼만 (assign_jobs)
func worker_target() -> int:
	return maxi(maxi(residents / rules.residents_per_worker, rules.min_workers) + worker_extra, 0)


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
	return CASTLE_CAPACITY + HOUSE_CAPACITY * count_built("house")


## 하루 식량 필요량: 하인 0.5 (대식가 ×1.5) · 인간 동료 1 · 포로 0.5. 혈족·구울은 피를 먹음. 식당이 줄여 줌
func food_need() -> int:
	var humans: int = companions.keys().filter(func(id: String) -> bool: return not companions[id].get("kin", false)).size()
	var need: float = book.food_need() + humans * rules.food_per_companion + castle.prisoners.size() * rules.food_per_prisoner
	return ceili(need * (1.0 - _canteen_saving()))


## 이 자리에서 반경 안의 완공된 건물 하나 (없으면 {})
func nearest_built(id: String, pos: Vector2, radius: float) -> Dictionary:
	for b in buildings:
		if b.id == id and b.days_left == 0 and center_of(b).distance_to(pos) <= radius:
			return b
	return {}


func center_of(b: Dictionary) -> Vector2:
	return Vector2(b.pos) + Vector2(building_data(b.id).size) / 2.0


## 성 가운데 (지도의 C 칸들)
func castle_center() -> Vector2:
	if _castle_center.x < 0:
		var total := Vector2.ZERO
		var count: int = 0
		for y in map.rows.size():
			for x in map.rows[y].length():
				if map.rows[y][x] == "C":
					total += Vector2(x, y) + Vector2(0.5, 0.5)
					count += 1
		_castle_center = total / count if count > 0 else Vector2(map.size()) / 2.0
	return _castle_center


## 일꾼이 가는 자리 (짓는 건물·채집 구역): 지도 위 하인 걷기용
func work_sites() -> Array[Vector2]:
	var sites: Array[Vector2] = []
	for b in buildings:
		if b.days_left > 0 or b.get("upgrading", false):
			sites.append(center_of(b))
	for key in gather_zones:
		sites.append(Vector2(int(key.get_slice(",", 0)), int(key.get_slice(",", 1))) + Vector2(0.5, 0.5))
	return sites


## 보름 (8 · 16 · 24 · 32일, day-cycle.md 4장)
func is_full_moon() -> bool:
	return day > 0 and day % rules.full_moon_every == 0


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
	if not can_pay(r.repair_cost):
		return "비용 부족 (%s)" % cost_text(r.repair_cost)
	if not is_instant(r.building) and under_construction() >= workers():
		return "일꾼 부족 (%d명)" % workers()
	return ""


## 수리: 새로 짓는 값의 약 40%. 기본 건물(build_days 0)은 바로 완공·일꾼 안 씀, 나머지는 일꾼 1명이 12시간 (큰 건물도 1일). 그 자리에 건물이 섬
func repair(ruin_id: String) -> bool:
	if repair_block_reason(ruin_id) != "":
		return false
	var r: Dictionary = map.ruin(ruin_id)
	pay(r.repair_cost)
	repaired_ruins[ruin_id] = true
	var instant: bool = is_instant(r.building)
	buildings.append({"uid": next_uid, "id": r.building, "pos": Vector2i(r.x, r.y), "days_left": 0 if instant else 1, "assigned": "", "level": 1,
		"upgrading": false, "ruin": ruin_id})
	next_uid += 1
	if instant:
		_complete_now(buildings[-1], "수리 완료")
	return true


## 바로 완공되는 기본 건물인가 (build_days 0, C-005: 주거지·식당·사냥막·징세소·벌목장·교수대·우물)
static func is_instant(id: String) -> bool:
	var data: BuildingData = building_data(id)
	return data != null and data.build_days == 0


## 바로 완공: 완공 문장은 오늘 보고와 화면 사건 기록(take_events)에, 집·일자리 다시 정함
func _complete_now(b: Dictionary, label: String) -> void:
	var lines: Array[String] = []
	_on_completed(b, label, lines)
	_day_report.append_array(lines)
	events.append_array(lines)
	book.assign_homes()
	book.assign_jobs()
	just_completed = b.uid


## 화면이 사건 기록에 옮길 문장 (바로 완공 등). 가져가면 비움
func take_events() -> Array[String]:
	var list: Array[String] = events.duplicate()
	events.clear()
	return list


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


## 보상 하나 받기: 자원(gold·blood·wood·stone·iron·food)·meat(식량으로) 또는 재료·소모품 아이템 (소모품은 런이 소지품으로 옮김)
func gain(key: String, amount: int) -> void:
	match key:
		"blood":
			blood = clampi(blood + amount, 0, maxi(blood_cap(), blood))
		"meat":
			food += amount * rules.food_per_meat
		_:
			if RESOURCE_NAMES.has(key):
				set(key, int(get(key)) + amount)
			else:
				items[key] = items.get(key, 0) + amount


## 자원이나 재료 아이템을 얼마나 가졌나
func amount_of(key: String) -> int:
	return int(get(key)) if RESOURCE_NAMES.has(key) else int(items.get(key, 0))


## 비용 사전 {gold·wood·stone·iron·blood·food·아이템 id: 수}을 낼 수 있나
func can_pay(cost: Dictionary) -> bool:
	for key: String in cost:
		if amount_of(key) < int(cost[key]):
			return false
	return true


func pay(cost: Dictionary) -> void:
	for key: String in cost:
		var amount: int = int(cost[key])
		if RESOURCE_NAMES.has(key):
			set(key, int(get(key)) - amount)
		elif amount > 0:
			items[key] = items.get(key, 0) - amount


## 비용의 ratio만큼 돌려받기 (철거 50%)
func refund(cost: Dictionary, ratio: float) -> void:
	for key: String in cost:
		var amount: int = floori(int(cost[key]) * ratio)
		if amount > 0:
			gain(key, amount)


## 이름 (자원·아이템): "나무", "가죽"
static func resource_name(key: String) -> String:
	if RESOURCE_NAMES.has(key):
		return RESOURCE_NAMES[key]
	if key == "meat":
		return "고기"
	var path: String = "res://data/items/%s.tres" % key
	return (load(path) as ItemData).display_name if ResourceLoader.exists(path) else key


## 비용 → "금화 10 · 나무 20 · 돌 10" (0은 뺌)
static func cost_text(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in cost:
		if int(cost[key]) > 0:
			parts.append("%s %d" % [resource_name(key), int(cost[key])])
	return " · ".join(parts) if not parts.is_empty() else "무료"


## 보상 묶음 → 보고용 문장 ("금화 +30, 피 주머니 +1")
func loot_text(loot: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in loot:
		parts.append("%s +%d" % [resource_name(key), loot[key]])
	return ", ".join(parts)


# ── 집사 지침 · 세바스의 할 일 (day-events.md 1장, day-play.md 9-2) ──

func set_directive(id: String) -> void:
	if DIRECTIVES.has(id):
		directive = id
		directive_day = day


## 오늘의 할 일 (0~4일만, 5일부터는 의뢰 게시판). 1일에는 0일에 못 한 할 일이 앞에 붙음 (포탈로 일찍 나가도 사라지지 않게, R-13)
func todos_today() -> Array[Dictionary]:
	if _todo_list == null:
		_todo_list = load(TODO_PATH)
	var list: Array[Dictionary] = []
	if day == 1:
		list.assign(_todo_list.for_day(0).filter(func(todo: Dictionary) -> bool: return not todos_done.has(todo.id)))
	list.append_array(_todo_list.for_day(day))
	return list



## 짓는 건물의 남은 일 시간 (작은 건물 12시간 = build_days 1, R-09)
func build_hours_left(b: Dictionary) -> int:
	return maxi(int(b.days_left) * HOURS - int(b.get("work_hours", 0)), 0)


## 오늘 아직 안 끝낸 할 일 수
func todos_left() -> int:
	return todos_today().filter(func(todo: Dictionary) -> bool: return not todos_done.has(todo.id)).size()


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
		"shift":  # 이 근무인 하인이 있음 (연속 근무도 밤에 일함)
			return book.people.any(func(p: Dictionary) -> bool: return p.get("shift", "day") == arg or (arg == "night" and p.get("shift", "day") == "both"))
		"hand":  # 이 건물에 하인을 보냈음 (짓는 중이어도, residents.md 7장)
			return buildings.any(func(b: Dictionary) -> bool: return b.id == arg and (not book.hands_of(b.uid).is_empty()
				or book.people.any(func(p: Dictionary) -> bool: return p.job_pref == "hand" and int(p.get("work_pref", 0)) == b.uid)))
		"directive":
			return directive_day == day
		"gather":
			return not gather_zones.is_empty()
		"home":  # 주거지에 직접 들인 하인이 있음 (C-005 4장)
			return book.people.any(func(p: Dictionary) -> bool: return int(p.get("home_pref", 0)) > 0)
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
		elif key == "happiness":  # 하인 모두 기분 +N (며칠짜리 기억)
			book.add_memory_all("todo", amount)
			parts.append("하인 기분 +%d" % amount)
		elif key == "fear":
			book.add_fear_all(amount)
			parts.append("하인 공포 +%d" % amount)
		else:
			gain(key, amount)
			parts.append(loot_text({key: amount}))
	return "할 일 완료: %s%s" % [todo.text, " (%s)" % ", ".join(parts) if not parts.is_empty() else ""]


# ── 새벽: 설계 ────────────────────────────────────────

## 개간: 숲 금화 5 (나무 +3), 바위 금화 10 (돌 +5, 철 20%). 못 하면 이유 (day-play.md 9-3)
func clear(pos: Vector2i) -> String:
	var ch: String = ground(pos)
	if ch != "F" and ch != "R":
		return "개간할 숲·바위가 아니다"
	var cost: int = rules.clear_forest_gold if ch == "F" else rules.clear_rock_gold
	if gold < cost:
		return "금화 부족 (%d)" % cost
	gold -= cost
	if ch == "F":
		wood += rules.clear_forest_wood
	else:
		stone += rules.clear_rock_stone
		if rng.randf() < rules.clear_rock_iron_chance:
			iron += 1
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
	if not can_pay(data.cost()):
		return "비용 부족 (%s)" % cost_text(data.cost())
	for y in data.size.y:
		for x in data.size.x:
			if ground(pos + Vector2i(x, y)) != ".":
				return "빈 땅이 아님"
	if data.build_days > 0 and under_construction() >= workers():
		return "일꾼 부족 (%d명)" % workers()
	return ""


## 건설 주문: 비용을 내고 짓는다. 기본 건물(build_days 0)은 바로 완공 (C-005), 나머지는 일꾼이 build_days × 12시간
func place(id: String, pos: Vector2i) -> bool:
	if place_block_reason(id, pos) != "":
		return false
	var data: BuildingData = building_data(id)
	pay(data.cost())
	buildings.append({"uid": next_uid, "id": id, "pos": pos, "days_left": data.build_days, "assigned": "", "level": 1, "upgrading": false})
	next_uid += 1
	if data.build_days == 0:
		_complete_now(buildings[-1], "완공")
	return true


## 철거: 비용의 50% 돌려받음 (고친 폐허는 수리비의 50%)
func demolish(uid: int) -> bool:
	var b: Dictionary = by_uid(uid)
	if b.is_empty():
		return false
	var ruin: Dictionary = map.ruin(b.get("ruin", ""))
	refund(ruin.repair_cost if not ruin.is_empty() else building_data(b.id).cost(), rules.demolish_refund)
	if b.id == "gallows" and fear_applied.has(uid):
		_on_gallows_removed()
	buildings.erase(b)
	return true


## 교수대 철거: 올렸던 공포를 되돌림 (buildings.md: 철거하면 -10)
func _on_gallows_removed() -> void:
	book.add_fear_all(-10)


## 업그레이드 비용: {gold·wood·stone·iron·blood·재료 id: 수} (건설비 × 1.5 / × 2.5 + 밤 재료). 더 못 올리면 {}
func upgrade_cost(b: Dictionary) -> Dictionary:
	var data: BuildingData = building_data(b.id)
	var level: int = b.get("level", 1)
	if level >= data.max_level:
		return {}
	var mult: float = rules.upgrade_cost_mult[level - 1]
	var cost: Dictionary = {}
	var base: Dictionary = data.cost()
	for key: String in base:
		if base[key] > 0:
			cost[key] = ceili(base[key] * mult)
	var extra: Dictionary = data.upgrade_items[level - 1]
	for key: String in extra:
		cost[key] = cost.get(key, 0) + int(extra[key])
	return cost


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
	for key: String in cost:
		if amount_of(key) < int(cost[key]):
			return "%s 부족 (%d 필요)" % [resource_name(key), cost[key]]
	if under_construction() >= workers():
		return "일꾼 부족 (%d명)" % workers()
	return ""


## 업그레이드 주문: 비용·재료를 내고 오늘 낮에 레벨이 오름 (일꾼 1명)
func upgrade(uid: int) -> bool:
	if upgrade_block_reason(uid) != "":
		return false
	var b: Dictionary = by_uid(uid)
	pay(upgrade_cost(b))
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


## 제작비: {gold, iron·재료 id: 수} (대장간 효율 150%↑ 재료 -10%)
func craft_cost(data: EquipmentData) -> Dictionary:
	var discount: float = 0.9 if smithy_efficiency() >= rules.smithy_bonus_eff[1] else 1.0
	var cost: Dictionary = {"gold": data.cost_gold}
	for item: String in data.cost_materials:
		cost[item] = ceili(data.cost_materials[item] * discount)
	return cost


func max_orders() -> int:
	return 2 if smithy_efficiency() >= rules.smithy_bonus_eff[1] else 1


func craft_block_reason(data: EquipmentData) -> String:
	if smithy().is_empty():
		return "대장간이 필요"
	if orders.size() >= max_orders():
		return "오늘 주문은 %d개까지" % max_orders()
	var cost: Dictionary = craft_cost(data)
	for key: String in cost:
		if amount_of(key) < int(cost[key]):
			return "%s 부족" % resource_name(key)
	return ""


## 제작 주문: 비용을 내고 오늘 낮이 끝나면 완성
func order_craft(data: EquipmentData) -> bool:
	if craft_block_reason(data) != "":
		return false
	pay(craft_cost(data))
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
		if other.id == "well" and other.days_left == 0 and center_of(other).distance_to(center_of(b)) <= rules.well_radius:
			return rules.well_canteen_bonus
	return 0.0


# ── 낮 진행 ───────────────────────────────────────────

## 낮 근무 시간 수 (06:00 ~ 18:00, day-cycle.md 0장). 하루 산출을 1시간마다 1/12씩
const HOURS: int = 12

## 하루를 돌리고 집사 보고 문장을 돌려준다. 낮 시계가 이미 돌린 시간(work_hour)은 건너뛰고 남은 시간만 빨리 감음
func advance_day() -> Array[String]:
	while hour < HOURS:
		work_hour()
	var report: Array[String] = _day_report.duplicate()
	report.append_array(castle.take_lines())  # 낮 도중 새벽 창(알현·감옥·장터)에서 생긴 문장
	_day_report.clear()
	# 2-2. 잔해 뒤지기 (day-play.md 9-1): 일꾼 1명이 하루 종일 → 낮이 끝날 때 찾은 것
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
	# 3. 식량 → 하인 포만감·잠·혈액량·건강
	var need: int = food_need()
	var fed: bool = food >= need
	if fed:
		food -= need
		hunger_days = 0
		report.append("식량 -%d (남은 식량 %d)" % [need, food])
	else:
		food = 0
		hunger_days += 1
		report.append("식량이 모자랍니다! 굶은 하인들이 웅성거립니다. (하인 기분 %d)" % rules.mood_values.starving)
	book.daily_needs(fed)
	castle.daily(fed, report)
	# 4. 하인: 다툼·떠남·쓰러짐, 그다음 이주 (행복 = 기분 평균)
	book.end_of_day(report)
	if hunger_days >= rules.hunger_leave_days:
		var names: Array[String] = book.leave_unhappiest(mini(rules.leave_per_day, residents))
		if not names.is_empty():
			report.append("굶주림을 못 견딘 %s가 떠났습니다." % ", ".join(names))
	elif happiness >= rules.migrate_happiness and residents < housing():
		var arriving: int = mini(rules.migrate_per_day, housing() - residents)
		var list: Array[Dictionary] = book.add_new(arriving, "migrant")
		report.append("이주민 %s 찾아왔습니다." % BattleTypes.josa(", ".join(list.map(func(p: Dictionary) -> String: return p.name)), "이", "가"))
	elif residents >= housing():
		report.append("살 곳이 없어 이주민이 돌아갔습니다. (주거지가 필요합니다)")
	book.assign_homes()
	report.append("하인 %d명 · 행복 %d · 공포 %d" % [residents, happiness, fear])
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
	hour = 0
	day_started = false
	yesterday_snaps = today_snaps
	today_snaps = []
	clears_today = 0
	day_delta.clear()
	var after: Dictionary = amounts()
	for key: String in after:
		if int(after[key]) != int(prev_amounts.get(key, 0)):
			day_delta[key] = int(after[key]) - int(prev_amounts.get(key, 0))
	return report


## 지금 가진 자원 6종 + 재료 아이템 (자원 바 증감용)
func amounts() -> Dictionary:
	var d: Dictionary = {"blood": blood, "gold": gold, "wood": wood, "stone": stone, "iron": iron, "food": food}
	for key: String in items:
		d[key] = int(items[key])
	return d


## 어제 이맘때보다 얼마나 늘었나 (자원 바 ▲▼, screens.md ⑧-1 ②). 어제 같은 시각(06:00 + hour)의 자원과 비교.
## 어제 기록이 없으면 (0일 · 옛 저장) 0
func change_since_yesterday(key: String) -> int:
	if yesterday_snaps.is_empty():
		return 0
	var snap: Dictionary = yesterday_snaps[clampi(hour, 0, yesterday_snaps.size() - 1)]
	return amount_of(key) - int(snap.get(key, 0))


## 하인 패널 경고 (screens.md ⑧-1 ①): 굶주림 · 빈혈 · 수면 부족 하인 수
func resident_warnings() -> Dictionary:
	var d: Dictionary = {"hungry": 0, "anemia": 0, "tired": 0}
	for p in book.people:
		if p.satiety <= 0:
			d.hungry += 1
		if p.blood_vol <= rules.anemia_threshold:
			d.anemia += 1
		if p.sleep <= rules.tired_threshold:
			d.tired += 1
	return d


## 다음 큰 일까지 남은 날 (screens.md ⑧-1 ③): [{text, days}] 가까운 순. 보름(피의 서약) · 장날
func upcoming_events() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var every: int = rules.full_moon_every
	var moon: int = 0 if is_full_moon() else every - day % every
	list.append({"text": "보름 (피의 서약)", "days": moon})
	for d in rules.market_days:
		if d >= day:
			list.append({"text": "장날", "days": d - day})
			break
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.days < b.days)
	return list




## 낮 한 시간 (06:00부터 hour번째, R-09): 공사 1시간 · 생산 1/12 · 채집 1/12 · 하인 수면 1/12.
## 첫 시간에 새벽 정리 (지난밤 근무·새벽 사건·일자리), 마지막 시간에 하루 한 번 일 (대성공·헌혈·철 줍기 …) + 보고 줄.
## 이 시간에 생긴 일 (완공 등) 문장을 돌려줌 — 낮 시계가 사건 기록에 씀. 하루 보고는 advance_day가 모아서
func work_hour() -> Array[String]:
	if hour >= HOURS:
		return []
	var morning: Array[String] = start_day()  # 화면이 06:00에 이미 불렀으면 빈 배열 (하루 보고에는 start_day가 넣음)
	var lines: Array[String] = []
	var last: bool = hour == HOURS - 1
	# 1. 건설: 짓는 건물마다 일꾼이 1시간 (작은 건물 12시간 = build_days 1, 큰 건물 24시간). 업그레이드는 낮이 끝날 때
	var done: bool = false
	for b in buildings:
		if b.days_left > 0:
			b.work_hours = int(b.get("work_hours", 0)) + 1
			if b.work_hours >= HOURS:
				b.work_hours = 0
				b.days_left -= 1
				if b.days_left == 0:
					_on_completed(b, "완공", lines)
					done = true
	if done:  # 다 지은 건물에 보내 둔 일손이 다음 시간부터 일함
		book.assign_jobs()
	# 2. 생산: 건물 효율 × 일손 하인 효율 (residents.md 7장), 1/12씩. 대성공은 마지막 시간에 하루 한 번
	for b in buildings:
		var eff: float = efficiency(b)
		if eff <= 0.0:
			continue
		var crit: bool = last and rng.randf() < eff * rules.critical_per_efficiency
		_produce(b, eff, "day", crit, lines, 1.0 / HOURS, last)
	# 2-1. 채집 구역: 이 시간에 공사·뒤지기에 안 쓰는 일꾼이 정한 순서대로 (낮 도중 정한 구역도 다음 시간부터)
	for i in gather_workers():
		_gather_hour(gather_zones[i], lines, last)
	# 3. 하인 수면 (근무 중 −40/12, 쉬면 +50/12)
	book.sleep_hour("day", hour)
	hour += 1
	today_snaps.append(amounts())  # hour시 (06:00 + hour) 자원 → 내일 같은 시각과 비교
	_day_report.append_array(lines)
	morning.append_array(lines)
	return morning


## 낮 시작 (06:00, 하루 한 번): 지난밤 근무·새벽 사건 문장, 집·일자리, 근무 시작, 아침 자원 기록.
## 영지 화면이 들어오자마자 부름 (06:00). 안 불렀으면 첫 work_hour가 부름. 이미 했으면 빈 배열
func start_day() -> Array[String]:
	var lines: Array[String] = []
	if day_started or hour > 0:
		return lines
	day_started = true
	_acc.clear()
	_got.clear()
	# 지난밤 근무·수면이 아직이면 먼저 (런이 새벽에 이미 했으면 건너뜀)
	if day > 0:
		lines.append_array(night_work())
	_acc.clear()
	_got.clear()
	# 새벽에 있었던 일 (알현·감옥·장날·서약 결과)
	lines.append_array(castle.take_lines())
	book.assign_homes()
	book.assign_jobs()
	book.start_shift("day")
	# 아침 자원 (어제 낮 증감 day_delta의 기준) · 06:00 칸 (어제 이맘때 비교)
	prev_amounts = amounts()
	today_snaps = [prev_amounts.duplicate()]
	_day_report.append_array(lines)
	return lines


## 채집 구역 한 곳의 한 시간 (하루치 / 12). 철·피버섯은 마지막 시간에 하루 한 번
func _gather_hour(key: String, lines: Array[String], last: bool) -> void:
	var pos := Vector2i(int(key.get_slice(",", 0)), int(key.get_slice(",", 1)))
	var per_day: Dictionary = {}
	var label: String = ""
	match ground(pos):
		"F":
			per_day = {"wood": rules.gather_forest_wood}
			label = "숲"
		"R":
			per_day = {"stone": rules.gather_rock_stone}
			label = "바위"
		"H":
			per_day = {"herb": rules.gather_herb}
			label = "약초밭"
		"M":
			per_day = {"mushroom": rules.gather_mushroom}
			label = "버섯 동굴"
	for res: String in per_day:
		_accrue("zone:%s:%s" % [key, res], res, per_day[res] / float(HOURS))
	if not last or label == "":
		return
	var got: Dictionary = {}
	for res: String in per_day:
		got[res] = int(_got.get("zone:%s:%s" % [key, res], 0))
	var extra: String = ""
	match label:
		"바위":
			if rng.randf() < rules.gather_rock_iron_chance:
				iron += 1
				extra = ", 철 +1"
		"버섯 동굴":
			if fear >= rules.blood_mushroom_fear:
				blood = mini(blood + 2, blood_cap())
				extra = ", 피버섯 (피 +2)"
	var res0: String = per_day.keys()[0]
	lines.append("채집(%s): %s +%d%s" % [label, resource_name(res0), got[res0], extra])


## 하루치를 나눠 쌓다가 정수가 되면 받음. 0.5에서 시작해 하루 합이 반올림과 같음 (key: 어느 건물·구역의 무엇)
func _accrue(key: String, res: String, amount: float) -> int:
	var acc: float = float(_acc.get(key, 0.5)) + amount
	var n: int = floori(acc)
	_acc[key] = acc - n
	if n > 0:
		gain(res, n)
		_got[key] = int(_got.get(key, 0)) + n
	return n
## 식당이 줄이는 식량 비율: 효율 10%마다 2% (최대 20%)
func _canteen_saving() -> float:
	var best: float = 0.0
	for b in buildings:
		if b.id == "canteen" and b.days_left == 0:
			best = maxf(best, clampf((efficiency(b) - 1.0) * 0.2, 0.0, 0.2))
	return best


static func _key(pos: Vector2i) -> String:
	return "%d,%d" % [pos.x, pos.y]


# ── 저장 ──────────────────────────────────────────────

func to_dict() -> Dictionary:
	var list: Array = []
	for b in buildings:
		list.append({"uid": b.uid, "id": b.id, "x": b.pos.x, "y": b.pos.y, "days_left": b.days_left, "assigned": b.assigned,
			"level": b.get("level", 1), "upgrading": b.get("upgrading", false), "ruin": b.get("ruin", ""), "night_half": b.get("night_half", 0), "work_hours": b.get("work_hours", 0),
			"hand_cap": b.get("hand_cap", rules.hands_per_building)})
	return {
		"day": day, "stage": stage, "gold": gold, "wood": wood, "stone": stone, "iron": iron, "food": food, "blood": blood,
		"book": book.to_dict(), "castle": castle.to_dict(), "items": items.duplicate(),
		"buildings": list, "cleared": cleared.keys(), "fear_applied": fear_applied.keys(), "slept_day": slept_day,
		"hunger_days": hunger_days, "next_uid": next_uid, "gather_zones": gather_zones.duplicate(),
		"orders": orders.duplicate(true),
		"directive": directive, "directive_day": directive_day, "clears_today": clears_today, "todos_done": todos_done.keys(),
		"repaired_ruins": repaired_ruins.keys(), "ruin_searches": ruin_searches.duplicate(), "search_orders": search_orders.duplicate(),
		"prev_amounts": prev_amounts.duplicate(), "day_delta": day_delta.duplicate(), "pinned": pinned.duplicate(), "hour": hour,
		"day_started": day_started, "worker_extra": worker_extra, "today_snaps": today_snaps.duplicate(true), "yesterday_snaps": yesterday_snaps.duplicate(true),
		"day_report": _day_report.duplicate(), "acc": _acc.duplicate(), "got": _got.duplicate(),
	}


static func from_dict(p_map: TerritoryMapData, p_rules: TerritoryRules, d: Dictionary) -> TerritoryLogic:
	var t := TerritoryLogic.new(p_map, p_rules)
	for key in ["day", "stage", "gold", "wood", "stone", "iron", "food", "blood", "hunger_days", "next_uid", "hour"]:
		t.set(key, int(d.get(key, t.get(key))))
	if d.has("book"):
		t.book.load_dict(d.book)
	else:  # 2026-12-04 이전 저장: 하인 수만 있음 → 그 수만큼 새로 만듦
		t.book.people.clear()
		t.book.start_population(int(d.get("residents", t.rules.start_residents)))
	t.castle.load_dict(d.get("castle", {}))
	for b: Dictionary in d.get("buildings", []):
		t.buildings.append({"uid": int(b.uid), "id": b.id, "pos": Vector2i(int(b.x), int(b.y)), "days_left": int(b.days_left), "assigned": b.assigned,
			"level": int(b.get("level", 1)), "upgrading": bool(b.get("upgrading", false)), "ruin": String(b.get("ruin", "")), "night_half": int(b.get("night_half", 0)), "work_hours": int(b.get("work_hours", 0)),
			"hand_cap": int(b.get("hand_cap", t.rules.hands_per_building))})
	for key in d.get("cleared", []):
		t.cleared[String(key)] = true
	t.items.clear()
	for key: String in d.get("items", {}):
		t.items[key] = int(d.items[key])
	# 2026-12-04 이전 저장: 자재 → 나무, 철광석 아이템 → 철
	if d.has("material") and not d.has("wood"):
		t.wood = int(d.material)
		t.stone = 0
	t.iron += int(t.items.get("iron_ore", 0))
	t.items.erase("iron_ore")
	for order: Dictionary in d.get("orders", []):
		t.orders.append({"id": order.id, "grade": int(order.grade)})
	for key in d.get("gather_zones", []):
		t.gather_zones.append(String(key))
	for key in d.get("fear_applied", []):
		t.fear_applied[int(key)] = true
	t.slept_day = int(d.get("slept_day", t.day))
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
	for key: String in d.get("prev_amounts", {}):
		t.prev_amounts[key] = int(d.prev_amounts[key])
	for key: String in d.get("day_delta", {}):
		t.day_delta[key] = int(d.day_delta[key])
	var pins: Array = d.get("pinned", [])
	for i in mini(pins.size(), t.pinned.size()):
		t.pinned[i] = String(pins[i])
	# 낮 도중 상태 (낮 도중 저장해도 남은 시간 채집·생산·보고가 이어지게)
	t.day_started = bool(d.get("day_started", t.hour > 0))
	t.worker_extra = int(d.get("worker_extra", 0))
	for key: String in ["today_snaps", "yesterday_snaps"]:
		var list: Array = t.get(key)
		for snap: Dictionary in d.get(key, []):
			var clean: Dictionary = {}
			for res: String in snap:
				clean[res] = int(snap[res])
			list.append(clean)
	for line in d.get("day_report", []):
		t._day_report.append(String(line))
	for key: String in d.get("acc", {}):
		t._acc[key] = float(d.acc[key])
	for key: String in d.get("got", {}):
		t._got[key] = int(d.got[key])
	return t


## 다음 단계 승급 조건 (buildings.md 3장). 없으면 {} (1막 마지막 단계)
func stage_up_cost() -> Dictionary:
	var index: int = stage - 1
	return rules.stage_up[index] if index >= 0 and index < rules.stage_up.size() else {}


## 승급 조건 안내 문장 ("하인 20 + 피 100 + 보스")
func stage_up_text() -> String:
	var cost: Dictionary = stage_up_cost()
	if cost.is_empty():
		return "더 오를 단계 없음"
	var parts: PackedStringArray = ["하인 %d" % int(cost.residents), "피 %d" % int(cost.blood)]
	if int(cost.get("gold", 0)) > 0:
		parts.append("금화 %d" % int(cost.gold))
	if cost.get("boss", false):
		parts.append("보스")
	return "%d단계: %s" % [stage + 1, " + ".join(parts)]


## 건물 둘레(바로 옆 칸)에 이 땅이 있는가 ("F" 숲 → 벌목장 보너스)
func next_to_ground(b: Dictionary, kind: String) -> bool:
	var size: Vector2i = building_data(b.id).size
	for y in range(b.pos.y - 1, b.pos.y + size.y + 1):
		for x in range(b.pos.x - 1, b.pos.x + size.x + 1):
			var inside: bool = x >= b.pos.x and x < b.pos.x + size.x and y >= b.pos.y and y < b.pos.y + size.y
			if not inside and ground(Vector2i(x, y)) == kind:
				return true
	return false


## 하루 산출 예상 (건물 창 산출 한 줄, C-006 3장): {자원: 하루 양}. 산출이 있는 건물이 아니면 {} (헌혈은 하인 수에 따라라 빠짐)
func daily_yield(b: Dictionary) -> Dictionary:
	if b.days_left > 0:
		return {}
	var eff: float = efficiency(b) * (1.0 + rules.production_per_level * (b.get("level", 1) - 1))
	var rate: Dictionary = _rate(b, eff, book.labor_mult(b.uid, "day"))
	if b.id == "lumber_yard" and book.hands_of(b.uid, "day").is_empty():
		rate.wood = 0.0
	return rate


## 오늘 낮에 이 건물에서 받은 양
func got_today(b: Dictionary, res: String) -> int:
	return int(_got.get("b:%d:day:%s" % [b.uid, res], 0))


## 산출 공식 한 곳 (낮·밤·예상이 같이 씀): {자원: 하루 양} — eff는 레벨까지 곱한 효율
func _rate(b: Dictionary, eff: float, labor: float) -> Dictionary:
	match b.id:
		"tax_office":
			# 하인 1명당 1 × (1 + 그 하인 공포%) (residents.md 5장)
			var total: float = 0.0
			for p in book.people:
				total += 1.0 + book.fear_of(p) / 100.0
			return {"gold": total * eff * labor}
		"hunting_lodge":
			return {"food": 10 * eff * labor}
		"lumber_yard":
			var forest: float = 1.0 + (rules.lumber_forest_bonus if next_to_ground(b, "F") else 0.0)
			return {"wood": rules.lumber_yard_wood * forest * eff * labor}
		"quarry":
			return {"stone": rules.quarry_stone * eff * labor}
	return {}


## 건물 하나의 산출 (낮 생산·밤 근무가 같이 씀). phase "day" · "night" (밤은 일손 하인만, residents.md 7-1)
## share: 하루치 중 이번에 받는 몫 (낮 한 시간 = 1/12, 밤 근무 = 1). final: 그날 마지막 몫 → 하루 한 번 일 (대성공·헌혈·철·가죽) + 보고 줄
func _produce(b: Dictionary, eff: float, phase: String, crit: bool, report: Array[String], share: float = 1.0, final: bool = true) -> void:
	eff *= 1.0 + rules.production_per_level * (b.get("level", 1) - 1)
	var labor: float = book.labor_mult(b.uid, phase)
	var tag: String = "밤 근무 " if phase == "night" else ""
	var key: String = "b:%d:%s:" % [b.uid, phase]
	match b.id:
		"tax_office":
			_accrue(key + "gold", "gold", _rate(b, eff, labor).gold * share)
			if final:
				report.append("%s징세소: 금화 +%d" % [tag, int(_got.get(key + "gold", 0))])
				if crit:
					gold += 50
					report.append("대성공! 숨은 세금 발견 (금화 +50)")
		"hunting_lodge":
			_accrue(key + "food", "food", _rate(b, eff, labor).food * share)
			if final:
				items["hide"] = items.get("hide", 0) + 1
				report.append("%s사냥막: 식량 +%d, 가죽 +1" % [tag, int(_got.get(key + "food", 0))])
				if crit:
					food += 15
					items["hide"] = items.get("hide", 0) + 3
					report.append("대성공! 큰 사냥감 (식량 +15, 가죽 +3)")
		"blood_vault":
			if phase == "night" or not final:
				return  # 헌혈은 하루 한 번 (낮이 끝날 때)
			# 헌혈 자리 5명 × 효율, 하인 한 명씩 (residents.md 5장)
			var result: Dictionary = book.donate(roundi(rules.donation_slots * eff))
			var before: int = blood
			blood = mini(blood + result.blood, blood_cap())
			report.append("혈창고: 하인 %d명 헌혈, 피 +%d" % [result.count, blood - before])
			if crit:
				blood = mini(blood + 20, blood_cap())
				report.append("대성공! 희귀 혈액형 (피 +20)")
		"lumber_yard":
			# 하인 1명 이상이 일해야 돌아감 (buildings.md 2장, 2026-12-04)
			if book.hands_of(b.uid, phase).is_empty():
				if final and phase == "day" and book.hands_of(b.uid, "night").is_empty() and int(_got.get(key + "wood", 0)) == 0:
					report.append("벌목장: 일하는 하인이 없어 멈춰 있습니다. (벌목장을 눌러 하인을 보내세요)")
			else:
				var forest: float = 1.0 + (rules.lumber_forest_bonus if next_to_ground(b, "F") else 0.0)
				_accrue(key + "wood", "wood", _rate(b, eff, labor).wood * share)
				if final:
					report.append("%s벌목장: 나무 +%d%s" % [tag, int(_got.get(key + "wood", 0)), " (숲 옆 +20%)" if forest > 1.0 else ""])
		"quarry":
			_accrue(key + "stone", "stone", _rate(b, eff, labor).stone * share)
			if final:
				var ore: bool = rng.randf() < rules.quarry_iron_chance
				if ore:
					iron += 1
				report.append("%s채석장: 돌 +%d%s" % [tag, int(_got.get(key + "stone", 0)), ", 철 +1" if ore else ""])


## 다 지어졌을 때 (낮·밤 공통): 보고 + 교수대 공포
func _on_completed(b: Dictionary, label: String, report: Array[String]) -> void:
	report.append("%s: %s" % [label, building_data(b.id).display_name])
	if b.id == "gallows" and not fear_applied.has(b.uid):
		fear_applied[b.uid] = true
		book.add_fear_all(10)
		for p in book.people:
			book.write_log(p, "gallows")
		report.append("교수대가 섰습니다. 하인들이 갑자기 예의 바르게 굽니다. (하인 공포 +10)")


## 밤 근무 (residents.md 7-1): 영주가 사냥하는 동안 밤 근무 하인이 낮 산출의 절반을 효율 −10%로.
## 일손 → 그 건물 산출, 일꾼(+ 배부른 구울) → 짓는 건물 반나절씩, 남으면 채집 구역 절반. 그다음 수면. 보고 문장
func night_work() -> Array[String]:
	var lines: Array[String] = []
	if slept_day == day:
		return lines
	slept_day = day
	var scale: float = rules.night_output * (1.0 + rules.night_eff)
	for b in buildings:
		if b.days_left == 0 and not book.hands_of(b.uid, "night").is_empty():
			_produce(b, efficiency(b) * scale, "night", false, lines)
	var crew: int = book.night_workers()
	if crew > 0:
		for b in buildings:
			if crew <= 0:
				break
			if b.days_left > 0:
				crew -= 1
				b.night_half = int(b.get("night_half", 0)) + 1
				if b.night_half >= 2:  # 밤 두 번 = 하루 공사
					b.night_half = 0
					b.days_left -= 1
					if b.days_left == 0:
						_on_completed(b, "밤 근무로 완공", lines)
					else:
						lines.append("밤 근무: %s 공사 하루치 진행" % building_data(b.id).display_name)
				else:
					lines.append("밤 근무: %s 공사 반나절 진행" % building_data(b.id).display_name)
		for key in gather_zones:
			if crew <= 0:
				break
			crew -= 1
			var pos := Vector2i(int(key.get_slice(",", 0)), int(key.get_slice(",", 1)))
			var got: Dictionary = {}
			match ground(pos):
				"F":
					got = {"wood": maxi(roundi(rules.gather_forest_wood * scale), 1)}
				"R":
					got = {"stone": maxi(roundi(rules.gather_rock_stone * scale), 1)}
				"H":
					got = {"herb": maxi(roundi(rules.gather_herb * scale), 1)}
				"M":
					got = {"mushroom": maxi(roundi(rules.gather_mushroom * scale), 1)}
			for k: String in got:
				gain(k, got[k])
			if not got.is_empty():
				lines.append("밤 근무 채집: %s" % loot_text(got))
	for p in book.people:
		if book.works_in(p, "night"):
			book.write_log(p, "night_shift")
	book.night_sleep()
	var down: Array = book.people.filter(func(p: Dictionary) -> bool: return p.sleep == 0)
	if not down.is_empty():
		lines.append("밤새 일한 %s 쓰러져 잠들었습니다. 다음 근무는 못 합니다." % BattleTypes.josa(", ".join(down.map(func(p: Dictionary) -> String: return p.name)), "이", "가"))
	return lines


## 0일 세바스 안내 (act1-tutorial.md 0일 낮): 아직 안 한 첫 단계의 대사. 0일이 아니면 ""
func tutorial_hint() -> String:
	if day != 0:
		return ""
	if _todo_list == null:
		_todo_list = load(TODO_PATH)
	for step in _todo_list.tutorial:
		if not todo_met(step):
			return String(step.text)
	return _todo_list.tutorial_done


# ── 오늘의 목표 (C-005 5장) ───────────────────────────

## 얻는 곳 (막힌 곳 안내): 모자란 자원 → 문장
const SOURCES: Dictionary = {
	"wood": "숲 개간(금화 5 → 나무 3) · 숲 채집 · 벌목장",
	"stone": "바위 개간(금화 10 → 돌 5) 또는 바위 채집",
	"gold": "잔해 뒤지기 · 징세소",
}


## 그날 목표 한 줄 (todos.tres goals, 0~4일). 없으면 ""
func goal_today() -> String:
	if _todo_list == null:
		_todo_list = load(TODO_PATH)
	return _todo_list.goal_for(day)


## 막힌 곳 안내 문장 = 경고 묶음의 맨 위 하나 (C-006 4장). 없으면 ""
func goal_hint() -> String:
	return String(goal_hint_info().get("text", ""))


func goal_hint_info() -> Dictionary:
	var list: Array[Dictionary] = warnings()
	return list[0] if not list.is_empty() else {}


## 경고 묶음 (C-006 4장): [{id, text, count, targets: [{kind, ...}]}], 위 순서가 우선, 최대 5개.
## targets kind: jobs(일자리 목록) · building(uid) · tool(gather·clear) · residents(filter) · resident(id). 같은 경고를 다시 누르면 다음 대상
func warnings() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var no_job: Array[Dictionary] = book.people.filter(func(p: Dictionary) -> bool: return book.idle_reason(p) == "no_job")
	if not no_job.is_empty():
		list.append({"id": "no_job", "text": "일자리 없는 하인 → 일꾼으로 돌리거나 일하는 건물 짓기", "count": no_job.size(), "targets": [{"kind": "jobs"}]})
	# 일손 빈자리: 일자리 없는 하인이 있는데 [−]로 줄여 둔 일손 칸 (자동 배정이 열린 칸은 늘 채우므로)
	var spare: int = no_job.size()
	var empty: Array[Dictionary] = []
	var empty_count: int = 0
	var dead: Array[Dictionary] = []
	for b in buildings:
		if b.days_left > 0 or not ResidentBook.WORK_BUILDINGS.has(b.id):
			continue
		var free: int = rules.hands_per_building - maxi(book.sent_hands(b.uid).size(), book.hand_cap(b))
		if free > 0:
			empty.append({"kind": "building", "uid": b.uid})
			empty_count += free
		var y: Dictionary = daily_yield(b)
		if not y.is_empty() and y.values().all(func(v: float) -> bool: return v <= 0.0):
			dead.append({"kind": "building", "uid": b.uid})
	if spare > 0 and not empty.is_empty():
		list.append({"id": "empty_slot", "text": "일손 빈자리 → 건물 창 [+]로 하인 보내기", "count": empty_count, "targets": empty})
	if not dead.is_empty():
		list.append({"id": "no_hands", "text": "일손 없는 건물 (산출 0)", "count": dead.size(), "targets": dead})
	var idle_workers: int = workers() - under_construction() - gather_zones.size()
	if idle_workers > 0:
		list.append({"id": "idle_worker", "text": "노는 일꾼 → 숲·바위를 채집 구역으로, 또는 폐허 잔해 뒤지기", "count": idle_workers, "targets": [{"kind": "tool", "tool": "gather"}]})
	var cost: Dictionary = _short_cost()
	if not cost.is_empty():
		list.append(cost)
	var short: Dictionary = _short_workers()
	if not short.is_empty():
		list.append(short)
	var homeless: Array[Dictionary] = book.homeless()
	if not homeless.is_empty():
		list.append({"id": "homeless", "text": "집 없는 하인 → 주거지 짓기", "count": homeless.size(), "targets": [{"kind": "residents", "filter": "homeless"}]})
	var neighbors: Array = book.people.filter(func(p: Dictionary) -> bool:
		return p.home_pref >= 0 and book.near_castle(p) and book.home_options(p).any(func(uid: int) -> bool: return uid != p.home))
	if not neighbors.is_empty():
		list.append({"id": "castle_neighbor", "text": "성 옆에서 잠 못 자는 하인 → 다른 집으로", "count": neighbors.size(),
			"targets": neighbors.map(func(p: Dictionary) -> Dictionary: return {"kind": "resident", "id": p.id})})
	for pair: Array in [["hungry", "굶는 하인", func(p: Dictionary) -> bool: return p.satiety <= 0],
			["anemia", "빈혈 하인", func(p: Dictionary) -> bool: return p.blood_vol <= rules.anemia_threshold],
			["tired", "쓰러진 하인", func(p: Dictionary) -> bool: return p.sleep <= 0]]:
		var n: int = book.people.filter(pair[2]).size()
		if n > 0:
			list.append({"id": pair[0], "text": pair[1], "count": n, "targets": [{"kind": "residents", "filter": pair[0]}]})
	if count_built("blood_vault") > 0 and blood >= blood_cap() * 0.9:
		var vault: Dictionary = buildings.filter(func(b: Dictionary) -> bool: return b.id == "blood_vault" and b.days_left == 0)[0]
		list.append({"id": "blood_full", "text": "혈창고가 넘칩니다 (피 %d/%d)" % [blood, blood_cap()], "count": 0, "targets": [{"kind": "building", "uid": vault.uid}]})
	return list.slice(0, 5)


## 이 하인이 경고 필터에 맞나 (하인 목록 거르기: hungry · anemia · tired)
func resident_matches(p: Dictionary, filter: String) -> bool:
	match filter:
		"hungry":
			return p.satiety <= 0
		"anemia":
			return p.blood_vol <= rules.anemia_threshold
		"tired":
			return p.sleep <= 0
	return true


## 할 일이 일꾼 부족으로 막힘 (C-005 5장 ②) → 경고 하나. 없으면 {}
func _short_workers() -> Dictionary:
	for todo in todos_today():
		if todos_done.has(todo.id):
			continue
		var target: Dictionary = _todo_target(todo)
		var needs_worker: bool = (not target.is_empty() and not target.instant) or (String(todo.check) == "search" and searches_left(String(todo.get("arg", ""))) > 0)
		if needs_worker and under_construction() >= workers():
			return {"id": "short_workers", "text": "일꾼이 모자랍니다 (낮 일꾼 %d명) → 하인 상태창에서 「일꾼으로」, 또는 일손 한 명 빼기" % workers(), "count": 1, "targets": [{"kind": "jobs"}]}
	return {}


## 재료 부족 (C-005 5장 ①): 남은 건설·수리 할 일의 비용을 차례로 더해서, 처음 모자라게 되는 할 일. 없으면 {}
func _short_cost() -> Dictionary:
	var open: Array[Dictionary] = todos_today().filter(func(todo: Dictionary) -> bool: return not todos_done.has(todo.id))
	# 3일 식당 돌 10 + 우물 돌 10처럼 하나씩은 되지만 합치면 모자람
	var total: Dictionary = {}
	var before: PackedStringArray = []
	for todo in open:
		var target: Dictionary = _todo_target(todo)
		if target.is_empty():
			continue
		for key: String in target.cost:
			total[key] = int(total.get(key, 0)) + int(target.cost[key])
		if can_pay(total):
			before.append(target.name)
			continue
		var parts: PackedStringArray = []
		var ways: PackedStringArray = []
		for key: String in total:
			var short: int = int(total[key]) - amount_of(key)
			if short > 0:
				parts.append("%s %d" % [resource_name(key), short])
				if SOURCES.has(key):
					ways.append(SOURCES[key])
		var name: String = target.name if before.is_empty() else "%s (%s 합쳐)" % [target.name, BattleTypes.josa("·".join(before), "과", "와")]
		var blocked: int = 0
		for todo2 in open:
			var t2: Dictionary = _todo_target(todo2)
			if not t2.is_empty() and not can_pay(t2.cost):
				blocked += 1
		return {"id": "short_cost", "text": "재료 부족: %s: %s%s" % [name, " · ".join(parts), (" → " + " / ".join(ways)) if not ways.is_empty() else ""],
			"count": maxi(blocked, 1), "targets": [{"kind": "tool", "tool": "clear"}]}
	return {}


## 할 일이 짓거나 고칠 건물: {name, cost, instant}. 이미 했거나 건설·수리가 아니면 {}
func _todo_target(todo: Dictionary) -> Dictionary:
	var arg: String = String(todo.get("arg", ""))
	match String(todo.check):
		"build":
			if buildings.any(func(b: Dictionary) -> bool: return b.id == arg):
				return {}
			var data: BuildingData = building_data(arg)
			return {"name": data.display_name, "cost": data.cost(), "instant": data.build_days == 0} if data != null else {}
		"repair":
			for r: Dictionary in map.ruins:
				if not repaired_ruins.has(r.id) and r.building != "" and (r.id == arg or r.building == arg):
					return {"name": r.name, "cost": r.repair_cost, "instant": is_instant(r.building)}
	return {}
