extends SceneTree
## 경제 리포트 (테스트가 아니라 숫자 보기용, economy.md 7·8장 다시 계산). 실행:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/economy_report.gd
##
## 영지는 **실제 게임 로직** (TerritoryLogic: 영지민 한 명씩 · 식사 · 헌혈 · 낮밤 근무 · 건물 칸 일 · 건축공 · 장날)으로 1막 28일 (C-058)을 돌린다.
## 폐허 지도 (home_ruins) · C-059 운반 없는 생산: 칸 영지민이 바로 자원을 만들고, 나무 · 돌이 모자라면 나무 · 돌 칸을 철거 클릭 (하루 몇 칸).
## 밤(필드) 수입만 docs/sim/econ.py의 가정을 그대로 쓴다 (전투 수 × 적 수 × 적 1마리당 피·금화, 길 잃은 사람).
## 설계는 단순한 규칙 (아래 _design): 0일 튜토리얼대로 → 징세소 → 사냥막 → 식당 → 집은 자리가 모자랄 때.
## 사람은 이보다 잘하므로 "이 규칙으로도 되는가"를 보는 숫자.

const SEEDS: int = 5
## 28일은 1분씩 돌려서 느림 → 판 수를 따로
const LONG_SEEDS: int = 1
const SHOW_DAYS: Array[int] = [1, 2, 3, 4, 6, 7, 10, 14, 18, 21, 24, 28]
## 1막 날 수 (C-058)
const DAYS: int = 28
## 나무 · 돌이 이만큼 아래면 철거 클릭 (하루 이 칸 수까지)
const CLICK_BELOW: int = 25
const CLICKS_PER_DAY: int = 2  # C-234: 한 번에 나무 · 돌 4라 3 → 2 (하루 얻는 양을 비슷하게)

# ── 밤 수입 가정 (docs/sim/econ.py) ──
const BLOOD_PER: Dictionary = {1: 12, 2: 22, 3: 35}
const GOLD_PER: Dictionary = {1: 5, 2: 10, 3: 15}
const LOST_PEOPLE: Dictionary = {1: 2, 2: 4, 3: 1.5}

## 금화 장부 표 (C-186): 며칠까지 · 하루에 파는 가공품 묶음 (10개)
const LEDGER_DAYS: int = 12
const SELL_BUNDLES: int = 2

## 표 하나만: -- --only=long (28일) · ledger (금화 장부 6~12일) · first (처음 3일). 없으면 셋 다
var _only: String = ""
var _m: TerritoryMapData
var _rules: TerritoryRules


func _init() -> void:
	_m = load("res://data/territory/home_ruins.tres")  # 게임과 같은 성벽 지도 (2026-12-11, C-059)
	_rules = load("res://data/territory/rules.tres")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=")
	_stage_costs()
	if _only in ["", "long"]:
		_long_report()
	if _only in ["", "ledger"]:
		for sell: bool in [false, true]:
			_ledger_report(sell)
	if _only in ["", "first"]:
		_first_three_report()
	quit(0)


func _long_report() -> void:
	var rows: Dictionary = {}  # 날 → 여러 판의 행
	var ups: Array = []
	for s in LONG_SEEDS:
		var result: Dictionary = _run(s)
		for d: int in result.rows:
			if not rows.has(d):
				rows[d] = []
			rows[d].append(result.rows[d])
		ups.append(result.ups)
	print("")
	print("영지 %d일 (실제 로직, %d판 평균. 피는 상한까지, 음식은 남은 양)" % [DAYS, LONG_SEEDS])
	print("  날 단계 영지민/집  행복 저울 건축공  금화  나무  돌 강철  피/상한  음식 철광석  식사 못 함(누적)")
	for d: int in SHOW_DAYS:
		if not rows.has(d):
			continue
		var list: Array = rows[d]
		print("  %2d  %d  %5s  %4d %4d  %3d  %4d  %4d %4d %3d  %4d/%-4d %4d  %5d  %d" % [d, roundi(_avg(list, "stage")),
			"%d/%d" % [roundi(_avg(list, "residents")), roundi(_avg(list, "housing"))], roundi(_avg(list, "happiness")), roundi(_avg(list, "fear")),
			roundi(_avg(list, "workers")), roundi(_avg(list, "gold")), roundi(_avg(list, "wood")), roundi(_avg(list, "stone")), roundi(_avg(list, "steel")),
			roundi(_avg(list, "blood")), roundi(_avg(list, "cap")), roundi(_avg(list, "food")), roundi(_avg(list, "ore")), roundi(_avg(list, "hungry"))])
	print("")
	for s in LONG_SEEDS:
		print("  판 %d 승급: %s" % [s, ", ".join(ups[s]) if not ups[s].is_empty() else "못 함"])


## 금화 장부 6~12일 (C-186): 테스트 영지 (6일 아침, 영지민 28)에서 칸을 다 채우고 시작. 영지 살림만 봄 (밤 전리품 · 의뢰 없음).
## 새 건물은 안 짓고, 큰 건물은 6일 제련소 → 8일 대장간 · 선술집 → 10일 병원 · 마구간이 섰다고 침. 품삯 요청은 다 들어줌
func _ledger_report(sell: bool) -> void:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	run.territory.rng.seed = 7
	TestPreset.apply(run, TestPreset.read("res://data/run/test_mid_day6.json"))
	var t: TerritoryLogic = run.territory
	print("")
	print("금화 장부 6~%d일: %s" % [LEDGER_DAYS, "가공품을 하루 %d묶음까지 팖" % SELL_BUNDLES if sell else "세금만 (안 팖)"])
	print("  날 영지민 유급 |  세금  판 돈  계약 | 품삯 감독관 유지비 | 하루 수지 | 금화  빚  | 판자 벽돌 강철 빵 밀가루")
	for d in range(6, LEDGER_DAYS + 1):
		for id: String in {8: ["smithy", "tavern"], 10: ["hospital", "stable"]}.get(d, []):
			t.buildings.append({"uid": t.next_uid, "id": id, "pos": t.buildings[0].pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
				"build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
			t.next_uid += 1
			t.logistics.dirty = true
		if d == 6:
			t.wages.reset_flow()
			t.gold = 150
			t.wages.reset_flow()
		t.start_day()
		_interviews(t)
		var due: Dictionary = t.wages.dues()
		t.wages.auto_settle()
		while not t.castle.make_petitions().is_empty():
			t.castle.answer_petition(0, "a")
		_staff(t)
		if sell:
			t.shop.market.accept()  # 납품 계약 (C-187): 늘 받고 양이 모이면 넘김
			t.shop.market.deliver()
		t.work_until(t.rules.work_end_minute / 2)
		if sell:
			t.shop.market.deliver()
			_sell_goods(t)
		t.advance_day()
		t.night_work()
		var f: Dictionary = t.wages.today
		var up: int = due.upkeep
		print("  %2d  %4d  %3d  |  %4d  %4d  %4d  |  %3d   %3d   %3d  |  %+5d   | %5d %3d  | %4d %4d %4d %3d %4d" % [d, t.residents, t.wages.paid_people().size(), f.tax, f.sale, f.contract, due.wages, due.sups, up,
			int(f.tax) + int(f.sale) + int(f.contract) - int(due.wages) - int(due.sups) - up, t.gold, t.wages.total_debt(), t.amount_of("plank"), t.amount_of("brick"), t.amount_of("steel"), t.kitchen.total_kind("bread"), t.amount_of("flour")])


## 남는 가공품 팔기: 20개는 남기고 비싼 것부터 하루 SELL_BUNDLES묶음
func _sell_goods(t: TerritoryLogic) -> void:
	var left: int = SELL_BUNDLES
	for res: String in ["steel", "plank", "brick", "bread", "flour"]:
		var keep: int = int(t.shop.market.contract.qty) if t.shop.market.contract.get("item", "") == res else 0  # 계약 물건은 남겨 둠
		while left > 0 and t.shop.have_of(res) >= 30 + keep and t.shop.sell("resource", res).contains("팔았습니다"):
			left -= 1


## 1단계 건물 한 채씩 드는 나무·돌 (buildings.md 2-3, C-009 뒤 11종 "나무 133 · 돌 97")
func _stage_costs() -> void:
	var wood: int = 0
	var stone: int = 0
	var names: PackedStringArray = []
	for data in TerritoryLogic.buildable_list(1):
		wood += data.cost_wood
		stone += data.cost_stone
		names.append(data.display_name)
	print("1단계 건물 %d종 한 채씩: 나무 %d · 돌 %d (%s)" % [names.size(), wood, stone, ", ".join(names)])
	print("시작: 영지민 %d · 금화 %d · 나무 %d · 돌 %d · 강철 %d · 음식 %d · 피 %d" % [_rules.start_residents, _rules.start_gold, _rules.start_wood,
		_rules.start_stone, _rules.start_steel, _rules.start_bread, _rules.start_blood])


func _avg(list: Array, key: String) -> float:
	var total: float = 0.0
	for row: Dictionary in list:
		total += float(row[key])
	return total / list.size()
## 28일 (C-020 · C-058 · C-064): 새 게임처럼 1일 06:00 시작 → 1일 밤부터 매일 사냥. 날 번호 = 「N일 낮 → N일 밤」

## 28일 (C-020 · C-058): 새 게임처럼 1일 06:00 시작 → 1~3일 낮 경영(밤 사냥 없음) → 3일 밤부터 사냥. 날 번호 = 「N일 낮 → N일 밤」
func _run(seed_value: int) -> Dictionary:
	var t := _open(TerritoryLogic.new(_m, _rules_for()))
	t.rng.seed = seed_value
	t.first_days = true
	t.day = 1
	t.slept_day = 1
	t.gate.offers = {"blacksmith": 2, "cook": 3}
	var rows: Dictionary = {}
	var ups: Array[String] = []
	var hungry: int = 0
	for d in range(1, DAYS + 1):
		t.start_day()
		t.wages.auto_settle()
		while not t.castle.make_petitions().is_empty():  # 품삯 요청은 다 들어줌
			t.castle.answer_petition(0, "a")
		_interviews(t)
		if d <= 3:
			_first_design(t, true)
		else:
			_design(t)
		t.work_until(t.rules.work_end_minute / 2)
		if d <= 3:
			_first_design(t, true)  # 낮 중간에 한 번 더 (재료가 들어온 만큼)
		else:
			_design(t)
		t.advance_day()  # d일 낮 끝 → 날짜 d+1
		# d일 밤: 해 질 녘 식사 (영주 피 3), 사냥은 1일 밤부터 (C-064)
		if not t.castle.vampire_meal(0).lord_fed:
			hungry += 1
		if d >= 1:
			_night_income(t, d)
		t.night_work()  # 새벽: 영지민 밤 근무 · 수면
		# 승급 점검 (C-058: 단계 7 · 7 · 14일 → 7 · 14일)
		if d == 7 or d == 14:
			var cost: Dictionary = t.stage_up_cost()
			if not cost.is_empty() and t.residents >= int(cost.residents) and t.blood >= int(cost.blood) and t.gold >= int(cost.get("gold", 0)):
				t.blood -= int(cost.blood)
				t.gold -= int(cost.get("gold", 0))  # 재료 · 강적은 안 봄 (C-202)
				t.stage += 1
				ups.append("%d일 → %d단계" % [d, t.stage])
			else:
				ups.append("%d일 못 함 (영지민 %d/%d, 피 %d/%d, 금화 %d/%d)" % [d, t.residents, int(cost.residents), t.blood, int(cost.blood),
					t.gold, int(cost.get("gold", 0))])
		_staff(t)  # 밤에 온 영지민까지 일을 정한 뒤의 건축 영지민 수
		rows[d] = {"stage": t.stage, "residents": t.book.population(), "housing": t.housing(), "happiness": t.happiness, "fear": t.rule_scale,
			"workers": t.builders(), "gold": t.gold, "wood": t.wood, "stone": t.stone, "steel": t.steel, "blood": t.blood, "cap": t.blood_cap(),
			"food": t.food, "hungry": hungry, "ore": t.ore}
	return {"rows": rows, "ups": ups}


## 갈림길 면접: 1~3일은 다 받음 (노숙해도 옴), 4일부터는 빈 침대 + 2명까지 (집을 지어 따라감). 동료는 늘 받음
func _interviews(t: TerritoryLogic) -> void:
	var list: Array[Dictionary] = t.gate.open_today()
	while not list.is_empty():
		var a: Dictionary = list[0]
		if int(a.get("fee", 0)) > t.gold:  # 계약금이 모자람 (C-186)
			t.gate.reject(0)
		elif a.kind == "companion" or t.first_days and t.day <= 3 or t.residents < t.housing() + 2:
			t.gate.accept(0, t.gate.recommended_job(a), t.gate.default_home(a))
		else:
			t.gate.reject(0)
	t.gate.take_joined()


## econ.py의 하룻밤: 전투 수 × 적 수, 적 1마리당 피·금화·고기, 밤 채집 나무, 길 잃은 사람
func _night_income(t: TerritoryLogic, d: int) -> void:
	var r: int = 1 if d <= 7 else (2 if d <= 14 else 3)  # 단계 (C-058)
	var battles: int = 2 if d <= 3 else 6
	var per: float = 1.5 if d <= 3 else {1: 3.0, 2: 3.5, 3: 4.0}[r]
	var enemies: float = battles * per
	t.blood = mini(t.blood + roundi(enemies * BLOOD_PER[r]), t.blood_cap())
	t.gold += roundi(enemies * GOLD_PER[r]) + (30 if d > 3 else 10)
	t.food += roundi(enemies * (0.5 if r == 1 else 0.25)) * 3
	t.wood += 9 + (3 if r > 1 else 0)
	var people: int = roundi(LOST_PEOPLE[r]) if d % 2 == 0 or r != 3 else 1
	t.book.add_new(people, "rescued")  # 길 잃은 사람은 집이 없어도 옴 (C-020 ④)


# ── 설계 규칙 ──────────────────────────────────────────

func _design(t: TerritoryLogic) -> void:
	var book: ResidentBook = t.book
	if t.directive == "" and t.day >= 4:
		t.set_directive("strict")
	# 돌 · 나무가 모자라면 나무 · 돌 칸 철거 클릭 (C-059 3장: 바로 나무 4 · 돌 4, 무료, 하나 = 2×2칸 C-234). 하루 CLICKS_PER_DAY개까지
	for kind: Array in [["stone", "R"], ["wood", "F"]]:
		while t.amount_of(kind[0]) < CLICK_BELOW and t.clears_today < CLICKS_PER_DAY:
			var spot: Vector2i = _find_ground(t, kind[1])
			if spot.x < 0 or t.clear_cell_now(spot).begins_with("못 함"):
				break
	# 짓는 순서 (C-059: 벌목장 · 채석장 · 농장 1단계 처음, 시작 마을에 창고 · 건축소 · C-022: 2단계에 병원)
	var want: Array = [["lumber_yard", 1], ["quarry", 1], ["sawmill", 1], ["tax_office", 1], ["forager_hut", 1], ["canteen", 1], ["farm", 1]]
	if t.day >= 4:
		want.append_array([["storehouse", 2], ["brick_kiln", 1]])
	if t.stage >= 2:
		want.append_array([["hospital", 1], ["mill", 1], ["bakery", 1], ["mine", 1], ["smelter", 1], ["lumber_yard", 2], ["farm", 2]])
	if t.stage >= 3:
		want.append_array([["farm", 3], ["storehouse", 3]])
	if t.housing() - t.residents <= 4:
		var home: String = _home_id(t, "house")
		want.push_front([home, _count(t, home) + 1])
	if t.food < t.food_need() * 3:
		want.push_front(["forager_hut", _count(t, "forager_hut") + 1])
	for pair: Array in want:
		if _count(t, pair[0]) < pair[1]:
			_build(t, pair[0])
	# 창고가 가득 차 쉬는 건물 → 창고 한 채 더 (C-059)
	for w: Dictionary in t.warnings():
		if String(w.id) == "store_full":
			_build(t, "storehouse")
	# 넘침은 넘친 만큼 버림 (사람은 넘침 창에서 고름)
	for row: Dictionary in t.logistics.overflow_rows():
		t.logistics.discard(String(row.res), int(row.over))
	t.logistics.incoming.clear()
	# 새 건물 칸 채우기 (C-020: 자동 배정이 없으니 설계 규칙으로)
	_staff(t)


## 일 나누기: 건축소 칸을 먼저 (건축공만 지음, C-059), 나머지 노는 영지민으로 건물 칸을 채움 (식당 · 식량 먼저)
func _staff(t: TerritoryLogic) -> void:
	var book: ResidentBook = t.book
	for b in t.buildings:  # 가공 건물 (C-077): 설계 규칙은 「∞ 계속」 (새로 지으면 0개라 안 돌아감)
		if t.logistics.is_craft(b) and t.logistics.craft(b).mode == "count" and int(t.logistics.craft(b).goal) == 0:
			t.logistics.set_craft_loop(b, true)
	while book.builders().size() < maxi(t.under_construction(), 1) and book.add_builder():
		pass
	var order: Array[String] = ["canteen", "bakery", "forager_hut", "fishing_hut", "farm", "tax_office", "lumber_yard", "quarry"]
	var list: Array[Dictionary] = t.buildings.filter(func(b: Dictionary) -> bool: return b.days_left == 0 and b.id != "carpenter")
	list.sort_custom(func(a: Dictionary, c: Dictionary) -> bool:
		var ia: int = order.find(String(a.id))
		var ic: int = order.find(String(c.id))
		return (ia if ia >= 0 else 99) < (ic if ic >= 0 else 99))
	for b in list:
		while book.free_seats(b) > 0 and book.seat_best(b):
			pass
	book.assign_jobs()


func _count(t: TerritoryLogic, id: String) -> int:
	return t.buildings.filter(func(b: Dictionary) -> bool: return b.id == id).size()


func _first(t: TerritoryLogic, id: String) -> Dictionary:
	for b in t.buildings:
		if b.id == id:
			return b
	return {}


## 지을 자리: 영주 집 둘레를 안쪽 고리부터 (가까운 곳부터). 도로 연결(C-052 ②)은 이 리포트에선 끔 (_rules_for)
func _build(t: TerritoryLogic, id: String) -> bool:
	var center: Vector2i = Vector2i(t.castle_center())
	# 자리와 상관없는 이유(비용 · 단계 · 건축소)면 찾지도 않음 (칸마다 묻지 않게)
	var data: BuildingData = TerritoryLogic.building_data(id)
	if data == null or data.unlock_stage > t.stage or not t.can_pay(data.cost()) or t.count_built("carpenter") == 0:
		return false
	for r in RING_MAX:
		for pos: Vector2i in _ring(center, r):
			if posmod(pos.x - center.x, 4) != 0 or posmod(pos.y - center.y, 4) != 0:
				continue  # 4칸 간격 자리에만 (건물 사이에 길이 남게: 도로 규칙을 끈 대신)
			if t.place_block_reason(id, pos) == "":
				return t.place(id, pos)
	return false


## 성에서 가장 가까운 이 땅 칸 (나무 F · 돌 R, 아직 철거 안 한 것)
func _find_ground(t: TerritoryLogic, kind: String) -> Vector2i:
	var center := Vector2i(t.castle_center())
	for r in RING_MAX:
		for pos: Vector2i in _ring(center, r):
			if t.ground(pos) == kind:
				return pos
	return Vector2i(-1, -1)


const RING_MAX: int = 40


## center에서 체비쇼프 거리가 정확히 r인 칸들
func _ring(center: Vector2i, r: int) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	if r == 0:
		list.append(center)
		return list
	for i in range(-r, r + 1):
		list.append(center + Vector2i(i, -r))
		list.append(center + Vector2i(i, r))
	for i in range(-r + 1, r):
		list.append(center + Vector2i(-r, i))
		list.append(center + Vector2i(r, i))
	return list


# ── 처음 3일 (C-020 ⑪, day-play.md 12-4) ──────────────

## 처음 3일 인구 곡선: 잘했을 때(짝 맞춘 오두막 · 수상한 지원자 거름 · 갈림길 수리) vs 대충(받기만 하고 공동 숙소)
func _first_three_report() -> void:
	print("")
	print("처음 3일 (실제 로직, %d판). 영지민 = 어른 + 아이, 3일 18:00 인구" % SEEDS)
	print("  방식   1일 아침  2일 아침  3일 아침  3일 18:00")
	for careful: bool in [true, false]:
		var sums: Array[float] = [0.0, 0.0, 0.0, 0.0]
		for s in SEEDS:
			var r: Dictionary = _first_three(s, careful)
			for i in 4:
				sums[i] += float(r.values[i])
		print("  %s  %6.1f    %6.1f    %6.1f    %6.1f" % ["잘함" if careful else "대충", sums[0] / SEEDS, sums[1] / SEEDS, sums[2] / SEEDS, sums[3] / SEEDS])
	print("  목표: 잘하면 3일 26~30명 · 대충 해도 20명 근처 (day-play.md 12-4)")


func _first_three(seed_value: int, careful: bool) -> Dictionary:
	var t := _open(TerritoryLogic.new(_m, _rules_for()))
	t.rng.seed = seed_value
	t.first_days = true
	t.day = 1
	t.slept_day = 1
	t.gate.offers = {"blacksmith": 2, "cook": 3}
	var values: Array = []
	for d in [1, 2, 3]:
		t.start_day()
		values.append(t.book.population())
		var list: Array[Dictionary] = t.gate.open_today()
		while not list.is_empty():
			var a: Dictionary = list[0]
			if careful and a.kind == "suspicious" or int(a.get("fee", 0)) > t.gold:
				t.gate.reject(0)
			else:
				t.gate.accept(0, t.gate.recommended_job(a), t.gate.default_home(a))
		t.gate.take_joined()
		_first_design(t, careful)
		if d == 3:
			t.work_until(t.rules.inspection_minute)
			values.append(t.book.population())
			return {"values": values}
		t.work_until(t.rules.work_end_minute / 2)
		_first_design(t, careful)  # 낮 중간에 한 번 더 (재료가 들어온 만큼)
		t.advance_day()
	return {}


## 처음 3일 설계: 벌목장 · 채석장 (감찰 「가공 시작」) → 식당 → 농장 (C-059: 텃밭 대신) → 집 (잘함: 오두막으로 짝 맞추기 / 대충: 여관, C-188)
func _first_design(t: TerritoryLogic, careful: bool) -> void:
	# 지붕 먼저 (노숙하면 피로 · 기분), 그다음 벌목장 · 채석장 · 식당 · 농장 · 제재소 · 벽돌 가마 (감찰 「가공 시작」)
	var homeless: int = t.book.homeless().size()
	var guard: int = 0
	while homeless > 0 and guard < 12:
		guard += 1
		if not _build(t, _home_id(t, "house" if careful else "dormitory")):
			break
		homeless -= t.home_beds(t.buildings[-1])
	for id: String in ["lumber_yard", "quarry", "canteen", "farm", "sawmill", "brick_kiln"]:
		if _count(t, id) == 0:
			_build(t, id)
	_staff(t)


## 리포트용 규칙: 게임 규칙 그대로 + 도로 연결 건설 끔 (설계 규칙이 도로를 깔지 않음)
func _rules_for() -> TerritoryRules:
	var r: TerritoryRules = _rules.duplicate()
	return r


## 지을 집: 비용(판자 등)이 모자라면 움막 (C-021)
func _home_id(t: TerritoryLogic, want: String) -> String:
	return want if t.can_pay(TerritoryLogic.building_data(want).cost()) else "hovel"


## 규칙 테스트는 건물 잠금 없이 (C-148 열림 사슬은 _test_unlock_chain이 따로 봄)
func _open(t: TerritoryLogic) -> TerritoryLogic:
	t.unlocks.open_all()
	return t
