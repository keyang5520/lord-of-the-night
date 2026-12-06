extends SceneTree
## 경제 리포트 (테스트가 아니라 숫자 보기용, economy.md 7·8장 다시 계산). 실행:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/economy_report.gd
##
## 영지는 **실제 게임 로직** (TerritoryLogic: 하인 한 명씩·식사·헌혈·낮밤 근무·일 4종(건축 · 채집 · 식량 · 주인)·장날)으로 0~32일을 돌린다.
## 밤(필드) 수입만 docs/sim/econ.py의 가정을 그대로 쓴다 (전투 수 × 적 수 × 적 1마리당 피·금화, 길 잃은 사람).
## 설계는 단순한 규칙 (아래 _design): 0일 튜토리얼대로 → 혈창고 → 징세소 → 사냥막 → 하인 급식소 → 집은 자리가 모자랄 때.
## 사람은 이보다 잘하므로 "이 규칙으로도 되는가"를 보는 숫자.

const SEEDS: int = 5
## 32일은 1분씩 돌려서 느림 → 판 수를 따로
const LONG_SEEDS: int = 1
const SHOW_DAYS: Array[int] = [1, 2, 3, 4, 6, 8, 10, 12, 14, 16, 20, 24, 28, 32]

# ── 밤 수입 가정 (docs/sim/econ.py) ──
const BLOOD_PER: Dictionary = {1: 12, 2: 22, 3: 35}
const GOLD_PER: Dictionary = {1: 5, 2: 10, 3: 15}
const LOST_PEOPLE: Dictionary = {1: 2, 2: 4, 3: 1.5}

var _m: TerritoryMapData
var _rules: TerritoryRules


func _init() -> void:
	_m = load("res://data/territory/home_256.tres")  # 게임과 같은 256 지도 (C-010)
	_rules = load("res://data/territory/rules.tres")
	_stage_costs()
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
	print("영지 32일 (실제 로직, %d판 평균. 피는 상한까지, 식량은 남은 양)" % LONG_SEEDS)
	print("  날 단계 하인/집  행복 공포 건축  금화  나무  돌  철   피/상한  식량  땅더미  식사 못 함(누적)")
	for d: int in SHOW_DAYS:
		if not rows.has(d):
			continue
		var list: Array = rows[d]
		print("  %2d  %d  %5s  %4d %4d  %3d  %4d  %4d %4d %3d  %4d/%-4d %4d  %5d  %d" % [d, roundi(_avg(list, "stage")),
			"%d/%d" % [roundi(_avg(list, "residents")), roundi(_avg(list, "housing"))], roundi(_avg(list, "happiness")), roundi(_avg(list, "fear")),
			roundi(_avg(list, "workers")), roundi(_avg(list, "gold")), roundi(_avg(list, "wood")), roundi(_avg(list, "stone")), roundi(_avg(list, "iron")),
			roundi(_avg(list, "blood")), roundi(_avg(list, "cap")), roundi(_avg(list, "food")), roundi(_avg(list, "piled")), roundi(_avg(list, "hungry"))])
	print("")
	for s in LONG_SEEDS:
		print("  판 %d 승급: %s" % [s, ", ".join(ups[s]) if not ups[s].is_empty() else "못 함"])
	_first_three_report()
	quit(0)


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
	print("시작: 하인 %d · 금화 %d · 나무 %d · 돌 %d · 철 %d · 식량 %d · 피 %d" % [_rules.start_residents, _rules.start_gold, _rules.start_wood,
		_rules.start_stone, _rules.start_iron, _rules.start_food, _rules.start_blood])


func _avg(list: Array, key: String) -> float:
	var total: float = 0.0
	for row: Dictionary in list:
		total += float(row[key])
	return total / list.size()


## 32일 (C-020): 새 게임처럼 1일 06:00 시작 → 1~3일 낮 경영(밤 사냥 없음) → 3일 밤부터 사냥. 날 번호 = 「N일 낮 → N일 밤」
func _run(seed_value: int) -> Dictionary:
	var t := TerritoryLogic.new(_m, _rules.duplicate())
	t.rng.seed = seed_value
	t.first_days = true
	t.day = 1
	t.slept_day = 1
	t.gate.offers = {"blacksmith": 2, "cook": 3}
	var rows: Dictionary = {}
	var ups: Array[String] = []
	var hungry: int = 0
	for d in range(1, 33):
		t.start_day()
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
		# d일 밤: 해 질 녘 식사 (영주 피 3), 사냥은 3일 밤부터
		if not t.castle.vampire_meal(0).lord_fed:
			hungry += 1
		if d >= 3:
			_night_income(t, d)
		t.night_work()  # 새벽: 하인 밤 근무 · 수면
		# 승급 점검 (economy.md 3장: 8 · 16일)
		if d == 8 or d == 16:
			var cost: Dictionary = t.stage_up_cost()
			if not cost.is_empty() and t.residents >= int(cost.residents) and t.blood >= int(cost.blood) and t.gold >= int(cost.get("gold", 0)):
				t.blood -= int(cost.blood)
				t.gold -= int(cost.get("gold", 0))
				t.stage += 1
				ups.append("%d일 → %d단계" % [d, t.stage])
			else:
				ups.append("%d일 못 함 (하인 %d/%d, 피 %d/%d, 금화 %d/%d)" % [d, t.residents, int(cost.residents), t.blood, int(cost.blood),
					t.gold, int(cost.get("gold", 0))])
		_staff(t)  # 밤에 온 하인까지 일을 정한 뒤의 건축 하인 수
		rows[d] = {"stage": t.stage, "residents": t.book.population(), "housing": t.housing(), "happiness": t.happiness, "fear": t.fear,
			"workers": t.builders(), "gold": t.gold, "wood": t.wood, "stone": t.stone, "iron": t.iron, "blood": t.blood, "cap": t.blood_cap(),
			"food": t.food, "hungry": hungry,
			"piled": t.logistics.piles.reduce(func(s: int, p: Dictionary) -> int: return s + int(p.n), 0)}
	return {"rows": rows, "ups": ups}


## 성문 면접: 1~3일은 다 받음 (노숙해도 옴), 4일부터는 빈 침대 + 2명까지 (집을 지어 따라감). 동료는 늘 받음
func _interviews(t: TerritoryLogic) -> void:
	var list: Array[Dictionary] = t.gate.open_today()
	while not list.is_empty():
		var a: Dictionary = list[0]
		if a.kind == "companion" or t.first_days and t.day <= 3 or t.residents < t.housing() + 2:
			t.gate.accept(0, t.gate.recommended_job(a), t.gate.default_home(a))
		else:
			t.gate.reject(0)
	t.gate.take_joined()


## econ.py의 하룻밤: 전투 수 × 적 수, 적 1마리당 피·금화·고기, 밤 채집 나무, 길 잃은 사람
func _night_income(t: TerritoryLogic, d: int) -> void:
	var r: int = 1 if d <= 8 else (2 if d <= 16 else 3)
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
	# 장날: 노예 (금화가 넉넉하고 살 곳이 있으면)
	if t.castle.is_market_day():
		var market: Array[Dictionary] = t.castle.open_market()
		for i in market.size():
			if market[i].kind == "slave" and not market[i].sold and t.residents < t.housing() and t.gold >= t.castle.price_of(market[i]) + 40:
				t.castle.buy(i)
	# 돌 · 나무가 모자라면 채석 · 벌목 주문 (무료, 채집 하인이 캐서 돌 5 · 나무 3), 주문은 3칸까지 (C-009 · C-021)
	for kind: Array in [["stone", "R"], ["wood", "F"]]:
		while t.available(kind[0]) < 25 and t.clear_orders.size() < 3:
			var spot: Vector2i = _find_ground(t, kind[1])
			if spot.x < 0 or t.clear(spot) != "":
				break
	# 짓는 순서 (C-021: 처음 마을에 창고 1채, 4일부터 창고 하나 더)
	var want: Array = [["blood_vault", 1], ["tax_office", 1], ["hunting_lodge", 1], ["canteen", 1]]
	if t.day >= 4:
		want.append(["storehouse", 2])
		want.append(["blood_vault", 2])  # 8일 승급 피 100 > 혈창고 1채 상한 50
	if t.stage >= 2:
		want.append_array([["quarry", 1], ["farm", 1], ["blood_vault", 2], ["lumber_yard", 2], ["farm", 2]])
	if t.stage >= 3:
		want.append_array([["blood_vault", 3], ["farm", 3]])
	if t.housing() - t.residents <= 4:
		want.push_front(["house", _count(t, "house") + 1])
	# 식량 = 보관 + 땅에 쌓인 것 (급식소가 차면 땅에 쌓이니, 보관 양만 보면 사냥막을 끝없이 지음)
	var food_ground: int = t.logistics.piles.reduce(func(s: int, p: Dictionary) -> int: return s + (int(p.n) if p.res == "food" else 0), 0)
	if t.food + food_ground < t.food_need() * 3:
		want.push_front(["hunting_lodge", _count(t, "hunting_lodge") + 1])
	for pair: Array in want:
		if _count(t, pair[0]) < pair[1]:
			_build(t, pair[0])
	# 보관 칸이 꽉 찼다는 경고 → 그 창고를 한 채 더 (C-009)
	for w: Dictionary in t.warnings():
		if String(w.id).begins_with("full_") and not w.targets.is_empty():
			_build(t, String(w.targets[0].id))
	# 새 건물 칸 채우기 (C-020: 자동 배정이 없으니 설계 규칙으로)
	_staff(t)


## 일 나누기 (예전 자동 배정을 흉내): 하인 3명당 1명(최소 2) 건축, 나머지로 주인 칸 → 식량 칸 → 채집 칸을 채우고, 남으면 칸 없는 채집
func _staff(t: TerritoryLogic) -> void:
	var book: ResidentBook = t.book
	var keep: int = maxi(book.people.size() / 3, 2)
	var spare: Array[Dictionary] = book.people.filter(func(p: Dictionary) -> bool: return p.job_pref == "" or (p.job_pref in ["build", "gather"] and int(p.work_pref) == 0))
	var builders: Array[Dictionary] = spare.filter(func(p: Dictionary) -> bool: return p.job_pref == "build")
	spare = spare.filter(func(p: Dictionary) -> bool: return p.job_pref != "build").duplicate()
	spare.append_array(builders.slice(keep))
	for kind: String in ["owner", "food", "gather"]:
		for b in t.buildings:
			if TerritoryLogic.building_data(b.id).slots(kind) <= 0:
				continue
			while book.free_seats(b) > 0 and not spare.is_empty():
				book.set_job(spare.pop_front(), kind, b.uid)
	var have: int = mini(builders.size(), keep)
	for p in spare:
		book.set_job(p, "build" if have < keep else "gather")
		have += 1 if p.job_pref == "build" else 0
	book.assign_jobs()


func _count(t: TerritoryLogic, id: String) -> int:
	return t.buildings.filter(func(b: Dictionary) -> bool: return b.id == id).size()


func _first(t: TerritoryLogic, id: String) -> Dictionary:
	for b in t.buildings:
		if b.id == id:
			return b
	return {}


## 지을 자리: 영주 집 둘레를 안쪽 고리부터 (256 지도에서 가까운 곳부터, C-010).
## 벌목장은 숲 옆 자리 먼저 (반경 안에 없으면 아무 데나)
func _build(t: TerritoryLogic, id: String) -> bool:
	var center: Vector2i = Vector2i(t.castle_center())
	# 자리와 상관없는 이유(비용·단계·건축 하인)면 찾지도 않음 (256 지도에서 칸마다 묻지 않게)
	var data: BuildingData = TerritoryLogic.building_data(id)
	if data.unlock_stage > t.stage or not t.can_pay(data.cost()) or t.builders() == 0:
		return false
	var any := Vector2i(-1, -1)
	for r in RING_MAX:
		for pos: Vector2i in _ring(center, r):
			if t.place_block_reason(id, pos) != "":
				continue
			if id != "lumber_yard" or t.next_to_ground({"id": id, "pos": pos}, "F"):
				return t.place(id, pos)
			if any.x < 0:
				any = pos
	return any.x >= 0 and t.place(id, any)


## 성에서 가장 가까운, 아직 주문 안 한 이 땅 칸
func _find_ground(t: TerritoryLogic, kind: String) -> Vector2i:
	var center := Vector2i(t.castle_center())
	for r in RING_MAX:
		for pos: Vector2i in _ring(center, r):
			if t.ground(pos) == kind and not t.clear_orders.has("%d,%d" % [pos.x, pos.y]):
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

## 처음 3일 인구 곡선: 잘했을 때(짝 맞춘 오두막 · 수상한 지원자 거름 · 성문 수리) vs 대충(받기만 하고 공동 숙소)
func _first_three_report() -> void:
	print("")
	print("처음 3일 (실제 로직, %d판). 영지민 = 어른 + 아이, 감찰 = 3일 18:00 체크리스트" % SEEDS)
	print("  방식   1일 아침  2일 아침  3일 아침  3일 18:00   감찰 칸  못 채운 칸")
	for careful: bool in [true, false]:
		var sums: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
		var misses: Dictionary = {}
		for s in SEEDS:
			var r: Dictionary = _first_three(s, careful)
			for i in 5:
				sums[i] += float(r.values[i])
			for id: String in r.missed:
				misses[id] = int(misses.get(id, 0)) + 1
		var miss_text: PackedStringArray = []
		for id: String in misses:
			miss_text.append("%s %d판" % [id, misses[id]])
		print("  %s  %6.1f    %6.1f    %6.1f    %6.1f      %4.1f/6   %s" % ["잘함" if careful else "대충", sums[0] / SEEDS, sums[1] / SEEDS, sums[2] / SEEDS,
			sums[3] / SEEDS, sums[4] / SEEDS, ", ".join(miss_text) if not miss_text.is_empty() else "없음"])
	print("  목표: 잘하면 3일 26~30명 · 대충 해도 20명 근처 (day-play.md 12-4)")


func _first_three(seed_value: int, careful: bool) -> Dictionary:
	var t := TerritoryLogic.new(_m, _rules.duplicate())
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
			if careful and a.kind == "suspicious":
				t.gate.reject(0)
			else:
				t.gate.accept(0, t.gate.recommended_job(a), t.gate.default_home(a))
		t.gate.take_joined()
		_first_design(t, careful)
		if d == 3:
			t.work_until(t.rules.inspection_minute)
			values.append(t.book.population())
			var result: Dictionary = t.secret.inspect()
			values.append(int(result.score))
			var missed: Array[String] = []
			for id: String in result.results:
				if not result.results[id]:
					missed.append(id)
			return {"values": values, "missed": missed}
		t.work_until(t.rules.work_end_minute / 2)
		_first_design(t, careful)  # 낮 중간에 한 번 더 (재료가 들어온 만큼)
		t.advance_day()
	return {}


## 처음 3일 설계: 벌목장 · 채석장 (감찰 「가공 시작」) → 폐허 오두막 수리 → 하인 급식소 → 집 (잘함: 오두막으로 짝 맞추기 / 대충: 공동 숙소)
func _first_design(t: TerritoryLogic, careful: bool) -> void:
	if _count(t, "lumber_yard") == 0:
		_build(t, "lumber_yard")
	if _count(t, "quarry") == 0:
		_build(t, "quarry")
	for r: Dictionary in t.map.ruins:
		if r.building == "house" and not t.repaired_ruins.has(r.id) and t.can_pay(r.repair_cost):
			t.repair(r.id)
	if _count(t, "canteen") == 0:
		_build(t, "canteen")
	if _count(t, "garden") == 0:
		_build(t, "garden")
	var homeless: int = t.book.homeless().size()
	var guard: int = 0
	while homeless > 0 and guard < 8:
		guard += 1
		if not _build(t, "house" if careful else "dormitory"):
			break
		homeless -= 2 if careful else 8
	_staff(t)
	# 주인 칸 · 짝: 잘하면 홀로 사는 사람 옆에 반대 성별을 옮겨 줌
	if careful:
		var book: ResidentBook = t.book
		for p in book.homeless():
			for b in t.buildings:
				if t.is_home(b) and b.days_left == 0 and TerritoryLogic.building_data(b.id).cribs > 0:
					var living: Array[Dictionary] = book.residents_of(b.uid)
					if living.size() == 1 and String(living[0].gender) != String(p.gender) and book.set_home(p, b.uid):
						break
