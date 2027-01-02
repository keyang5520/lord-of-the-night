extends "res://tests/support/town_test.gd"
## 생산 · 채집 · 제작 주문 · 저장소


func _tests() -> void:
	_run("생산: 징세소·사냥막·병원", _test_production)
	_run("C-059: 생산 바로 자원 · 상한 멈춤 · 넘침 · 저장 · 옛 저장", _test_logistics)
	_run("C-059: 건축공 동시 공사 (현장 하나에 한 명)", _test_hauling_hands)
	_run("C-059: 광산 → 제련소", _test_mine)
	_run("C-077: 가공 건물은 정한 수만큼만", _test_craft_count)
	_run("C-303: 판자 · 벽돌은 늘 30개까지 채움", _test_keep_filled)
	_run("C-112 ②: 마법 재료 · 연마소 · 연금 공방 · 건물 재료", _test_magic_materials)
	_run("C-006: 일손·일꾼 [−][+] · 산출 예상", _test_job_buttons)
	_run("C-006: 경고 묶음 · 일 현황", _test_goal_hint)
	_run("C-078: 집이 완공되면 알아서 들어가 살기", _test_auto_move_in)
	_run("C-079: 자원 바 묶음 칸 · 숨김 · 오늘 + / −", _test_resource_bar_groups)
	_run("C-140 창고 창: 버리기 (넘친 물건 창과 같은 함수)", _test_storage_drop)


func _test_production() -> void:
	var t := _flat()
	t.rng.seed = 99
	t.residents = 20
	var tax := _built(t, "tax_office", Vector2i(0, 0))
	t.residents = 20
	_plain(t)
	t.gold = 0
	t.food = 999
	t.rules.critical_per_efficiency = 0.0
	_check(t.efficiency(tax) == 0.0 and WorkReport.work_status(t).any(func(x: Dictionary) -> bool: return x.id == "no_owner" and x.red) and WorkReport.empty_chair(t, tax) == "red",
		"주인 없는 징세소: 멈춤 (효율 0) · 「일 현황」 주인 없음 (빨강) · 지도 빨간 빈 의자")
	_check(t.book.set_job(t.book.people[0], "owner", tax.uid) and t.has_owner(tax) and t.efficiency(tax) == 1.0, "주인 칸에 영지민 → 돌아감")
	var work_hour: int = t.rules.rest_work_hour
	t.rules.rest_work_hour = 0  # 피로 30↑ 효율 −10% (C-052)를 빼고 세금만 셈
	t.advance_day()
	t.rules.rest_work_hour = work_hour
	var working: int = t.book.people.filter(func(p: Dictionary) -> bool: return String(p.job) != "idle").size() * t.rules.office_gold_per_worker
	_check(t.gold == working, "장부소: 일한 사람 × 2 = %d (C-308, 실제 %d)" % [working, t.gold])
	t.rule_scale = -60  # 통치 저울 공포의 길 (−50↓): 세금 +10% (C-157)
	for p in t.book.people:
		p.fatigue = 0  # 저녁에 피로 50을 넘으면 징세소 일하는 영지민 효율 −20% (C-020)
	t.gold = 0
	t.advance_day()
	_check(t.secret.scale_stage() == -2 and t.gold >= working and t.gold <= ceili(working * 1.2), "공포의 길 → 장부소 +10%% (%d → %d)" % [working, t.gold])

	var lodge := _flat()
	lodge.rules.critical_per_efficiency = 0.0
	var lodge_b := _built(lodge, "hunting_lodge", Vector2i(0, 0))
	lodge.residents = 10  # _built이 50명으로 늘림
	_plain(lodge)
	lodge.hunters = [{"id": "h", "star": 1, "doing": "lodge", "post": lodge_b.uid}] as Array[Dictionary]  # 모험가만 (C-195)
	lodge.food = 100  # 고기를 날로 먹지 않게 (빵이 넉넉)
	var report: Array[String] = lodge.advance_day()
	var made: int = lodge.logistics.stock("meat")
	_check(made >= 13 and made <= 15,
		"사냥막 ★1 모험가 1명: 100분 ÷ 1.5마다 고기 1 × 16시간 → 하루 14쯤 (영지민일 때 6~10), 바로 자원에 (C-059, 만든 것 %d)" % made)
	_check(report.any(func(l: String) -> bool: return l.begins_with("사냥막: 고기 +")), "보고: 사냥막 만든 양")

	var vault := _flat()
	vault.rules.critical_per_efficiency = 0.0
	vault.stage = 2  # 병원은 2단계 (C-022: 사혈은 병원)
	var vault_b := _built(vault, "herb_hut", Vector2i(0, 0))
	vault_b.level = 2
	vault.book.policy = "normal"
	vault.residents = 30
	_plain(vault)
	vault.book.set_job(vault.book.people[-1], "owner", vault_b.uid)
	vault.blood = 0
	vault.food = 999
	_check(vault.blood_cap() == 200, "피 상한 = 영주 집 2레벨 200 (C-022)")
	vault.advance_day()
	var donors: Array = vault.book.people.filter(func(p: Dictionary) -> bool: return p.donations == 1)
	_check(vault.blood == 6 and donors.size() == 6, "병원 「보통」 사혈: 자리 6명 × 피 1 → 피 6 (실제 %d, %d명)" % [vault.blood, donors.size()])
	_check(donors.all(func(p: Dictionary) -> bool: return p.blood_vol == 80 and p.memories.any(func(m: Dictionary) -> bool: return m.key == "donated")),
		"사혈을 받은 영지민: 혈액량 100 → 70 → 하루 회복 +10 = 80, \"어제 사혈을 받음\" 기억")


## C-059: 생산은 바로 자원 · 상한이면 멈춤 · 넘침 · 저장 · 옛 저장 옮기기
func _test_logistics() -> void:
	var t := _flat()
	_real_cellar(t)
	t.rules.critical_per_efficiency = 0.0
	t.food = 999
	t.plank = 0  # _flat의 판자 · 벽돌 200 (상한 밖)
	t.brick = 0
	var lg: Logistics = t.logistics
	_check(lg.capacity("wood") == 150 and lg.capacity("stone") == 120 and lg.capacity("plank") == 40 and lg.capacity("ore") == 20 and lg.capacity("steel") == 20 and lg.capacity("grain") == 60,
		"영주 집 기본 상한: 나무 150 · 돌 120 · 판자 40 · 철광석 · 강철 20 · 곡식 60")
	var store := _put_building(t, "storehouse", Vector2i(0, 20))
	_check(lg.capacity("wood") == 210 and lg.capacity("plank") == 70 and lg.capacity("ore") == 40 and lg.capacity("grain") == 90, "창고 1채: 나무 +60 · 판자 +30 · 철광석 +20 · 곡식 +30")
	store.level = 2
	_check(lg.capacity("wood") == 300 and lg.capacity("plank") == 115 and t.home_name(store) == "중형 창고", "중형 창고: 나무 +150 · 판자 +75 (C-190, %d · %d)" % [lg.capacity("wood"), lg.capacity("plank")])
	store.level = 3
	_check(lg.capacity("wood") == 390 and t.home_name(store) == "대형 창고" and t.home_name(store, 1) == "창고", "대형 창고: 나무 +240 (%d)" % lg.capacity("wood"))
	store.level = 2
	store.level = 1
	# 생산 → 바로 자원
	var yard := _put_building(t, "lumber_yard", Vector2i(0, 0))
	t.book.set_job(t.book.people[0], "gather", yard.uid)
	t.wood = 0
	_hours(t, 2)
	_check(t.wood >= 1 and lg.deposits.any(func(d: Dictionary) -> bool: return d.res == "wood"), "벌목장: 45분마다 나무 1이 바로 자원에 (나무 %d, 「+1 나무」 알림)" % t.wood)
	# 상한이면 멈춤
	t.wood = lg.capacity("wood")
	_hours(t, 2)
	_check(t.wood == lg.capacity("wood") and lg.stop_reason(yard) == "full" and lg.action(lg.agents.get("p:%d" % t.book.people[0].id, {})).is_empty(), "나무가 상한이면 벌목장은 멈춤 (그 자리에서 쉼)")
	_check(WorkReport.warnings(t).any(func(w: Dictionary) -> bool: return w.id == "store_full" and w.targets[0].id == "storehouse"), "경고: 창고가 가득 차 쉬는 건물 → 창고")
	# 넘침: 한꺼번에 들어온 것은 다 들어오고 창
	t.gain("wood", 10)
	var rows: Array[Dictionary] = lg.overflow_rows()
	_check(t.wood == lg.capacity("wood") + 10 and lg.overflowing() and rows.size() == 1 and rows[0].res == "wood" and int(rows[0].over) == 10 and int(rows[0].incoming) == 10,
		"상한 위로 들어옴 → 넘침 (%s)" % [rows])
	lg.discard("wood", 10)
	_check(not lg.overflowing() and lg.incoming.is_empty(), "버리면 넘침이 풀림")
	t.demolish(store.uid)
	_check(lg.capacity("wood") == 150 and lg.overflowing(), "창고를 철거하면 상한이 줄어 넘침")
	lg.discard("wood", t.wood - 150)
	# 원료 없음
	var mill := _put_building(t, "sawmill", Vector2i(8, 0))
	t.wood = 1
	_check(lg.stop_reason(mill) == "input", "제재소: 나무 2가 없으면 「원료 없음」")
	# 저장
	t.plank = 7
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.wood == t.wood and copy.plank == 7, "저장 → 불러오기: 자원")


## C-059 4장: 건축공은 현장 하나에 한 명 · 동시에 짓는 수 = 건축공 수 · 주문 순서
func _test_hauling_hands() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	t.book.set_job(t.book.people[0], "build")
	t.book.set_job(t.book.people[1], "build")
	var lg: Logistics = t.logistics
	t.place("house", Vector2i(0, 0))
	t.place("house", Vector2i(6, 0))
	t.place("house", Vector2i(12, 0))
	var most: int = 0
	var double: bool = false
	for i in 400:
		t.work_until(t.minute + 1)
		var busy: int = 0
		for b in t.buildings:
			var n: int = lg.crew_on(int(b.uid))
			busy += 1 if n > 0 else 0
			double = double or n > 1
		most = maxi(most, busy)
	_check(most == 2 and not double, "건축공 2명: 현장 둘을 동시에, 한 현장엔 한 명만 (가장 많을 때 %d곳)" % most)
	_check(t.under_construction() == 0, "현장 셋을 다 지음")


## C-059 5장: 광산 → 제련소 (철광석 2 → 강철 1), 1단계부터 아무 데나
func _test_mine() -> void:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	t.food = 999
	_check(t.place_block_reason("mine", Vector2i(0, 0)) == "", "광산: 1단계 · 빈 땅 아무 데나")
	var mine := _put_building(t, "mine", Vector2i(0, 0))
	var smelter := _put_building(t, "smelter", Vector2i(8, 0))
	t.ore = 0
	t.steel = 0
	_check(t.logistics.produce_res(mine) == "ore" and t.logistics.produce_res(smelter) == "steel" and t.logistics.stop_reason(smelter) == "input", "광산 = 철광석 · 제련소 = 강철 (철광석이 없으면 원료 없음)")
	t.book.set_job(t.book.people[0], "gather", mine.uid)
	t.book.set_job(t.book.people[1], "gather", smelter.uid)
	_hours(t, 8)
	_check(t.steel >= 1, "8시간: 광산 철광석 → 제련소 강철 %d (철광석 %d)" % [t.steel, t.ore])


## C-077: 가공 건물은 정한 수만큼만 (새로 지으면 0개 · n개 만들기 · ∞ 계속 · 원료 모자라면 쉬고 이어짐 · 칸 2 · 저장 · 옛 저장)
func _test_craft_count() -> void:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	t.rules.produce_minutes = t.rules.produce_minutes.merged({"smelter": 30}, true)
	var saw := _built(t, "smelter", Vector2i(8, 0))
	t.logistics.put_item("ore", 100)
	t.food = 999
	var lg: Logistics = t.logistics
	var p: Dictionary = t.book.people[0]
	t.book.set_job(p, "gather", saw.uid)
	_check(lg.is_craft(saw) and lg.craft(saw).mode == "count" and int(lg.craft(saw).goal) == 0 and lg.stop_reason(saw) == "order", "새로 지은 제련소: 0개 · 「주문 끝」으로 쉼")
	_check(lg.is_craft(_put_building(t, "smokehouse", Vector2i(28, 0))) and not lg.is_craft(_put_building(t, "lumber_yard", Vector2i(28, 8))), "훈제막도 주문 · 벌목장은 그대로")
	var ore: int = t.ore
	var steel: int = t.steel
	p.fatigue = 10
	_hours(t, 2)
	_check(t.ore == ore and t.steel == steel and int(p.fatigue) <= 10, "0개: 앉아도 철광석이 안 줄고 피로도 안 쌓임 (피로 %d)" % int(p.fatigue))
	lg.set_craft_goal(saw, 3)
	_hours(t, 4)
	_check(t.steel == steel + 3 and t.ore == ore - 6 and lg.stop_reason(saw) == "order", "3개 주문 → 강철 3 (철광석 −6) 뒤 멈춤 (강철 +%d)" % (t.steel - steel))
	_check(WorkReport.warnings(t).any(func(w: Dictionary) -> bool: return String(w.id) == "craft_done:%d" % saw.uid and String(w.text) == "제련소: 강철 3개를 다 만들었습니다"), "다 만들면 알림 「제련소: 강철 3개를 다 만들었습니다」")
	lg.set_craft_goal(saw, 5)
	_check(not WorkReport.warnings(t).any(func(w: Dictionary) -> bool: return String(w.id).begins_with("craft_done")) and lg.craft_left(saw) == 2, "수를 올리면 알림이 지워지고 남은 2개")
	_hours(t, 3)
	_check(t.steel == steel + 5 and lg.craft_left(saw) == 0, "이어서 2개 더 → 강철 +5")
	lg.set_craft_loop(saw, true)
	_hours(t, 2)
	_check(t.steel > steel + 5 and lg.craft_left(saw) == -1, "∞ 계속: 원료가 있는 한 (강철 +%d)" % (t.steel - steel))
	lg.set_craft_loop(saw, false)
	_check(lg.craft(saw).mode == "count" and int(lg.craft(saw).goal) == 5 and lg.craft_left(saw) == 5, "∞를 끄면 마지막 수 5로 새 주문")
	# 원료가 모자라면 쉬고 (주문은 그대로) 원료가 오면 이어짐
	lg.set_craft_goal(saw, 4)
	lg.craft(saw).done = 0
	t.ore = 2
	steel = t.steel
	_hours(t, 2)
	_check(t.steel == steel + 1 and lg.stop_reason(saw) == "input" and lg.craft_left(saw) == 3, "철광석 2뿐: 1개 만들고 「원료 없음」, 남은 3")
	t.ore = 100
	_hours(t, 3)
	_check(t.steel == steel + 4 and lg.craft_left(saw) == 0, "철광석이 오면 이어서 4개까지")
	# 빵집 (칸 2, C-130): 가공 주문이 아니라 목표량. 두 사람이 한 판을 같이 구움 → 목표 6이면 두 판 (빵 6인분) 뒤 쉼
	var f := _flat()
	f.rules.critical_per_efficiency = 0.0
	f.food = 999
	var bakery := _put_building(f, "bakery", Vector2i(0, 8))
	f.logistics.new_craft(bakery)
	_check(not bakery.has("craft") and f.logistics.craft_badge(bakery) == "", "빵집: 가공 주문 없음 (「만들 수」 · ∞ 없음)")
	f.book.set_job(f.book.people[0], "food", bakery.uid)
	f.book.set_job(f.book.people[1], "food", bakery.uid)
	for q in f.book.people:
		q.satiety = 100  # 구운 빵을 먹지 않게
	f.logistics.put_item("flour", 20)
	f.kitchen.set_target(bakery, 6)
	var flour: int = f.logistics.stock("flour")
	_hours(f, 4)
	_check(flour - f.logistics.stock("flour") == 2 and int(f.kitchen.made.get("bread", 0)) == 6 and f.kitchen.status_line(bakery) == "목표에 닿아 쉼",
		"빵집 목표 6 (칸 2명) → 밀가루 2 · 두 판 (빵 6인분) 뒤 쉼 (밀가루 −%d · 만든 빵 %d · %s)" % [flour - f.logistics.stock("flour"), int(f.kitchen.made.get("bread", 0)), f.kitchen.status_line(bakery)])
	# 저장 · 옛 저장
	lg.set_craft_goal(saw, 7)
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var copy := TerritoryLogic.from_dict(t.map, t.rules, d)
	var saw2: Dictionary = copy.by_uid(saw.uid)
	_check(copy.logistics.craft(saw2).mode == "count" and int(copy.logistics.craft(saw2).goal) == 7, "저장 → 불러오기: 모드 · 만들 수")
	for b: Dictionary in d.buildings:
		b.erase("craft")
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(old.logistics.craft_left(old.by_uid(saw.uid)) == -1 and old.logistics.craft_left(old.by_uid(saw.uid + 1)) == -1, "옛 저장: 가공 건물은 「∞ 계속」")


## C-303: 제재소 · 벽돌 가마는 채울 수 (처음 30)까지 저절로 · 두 채가 숫자 하나 · 상한 · 현장 몫 · 저장 · 옛 저장
func _test_keep_filled() -> void:
	var t := _flat()
	t.rules.critical_per_efficiency = 0.0
	var saw := _built(t, "sawmill", Vector2i(8, 0))
	t.food = 999
	var lg: Logistics = t.logistics
	var p: Dictionary = t.book.people[0]
	t.book.set_job(p, "gather", saw.uid)
	t.wood = 200
	t.plank = 28
	_check(lg.is_keep(saw) and lg.craft(saw).is_empty() and not saw.has("craft") and lg.keep_of("plank") == 30 and lg.keep_of("brick") == 30 and lg.stop_reason(saw) == "" and lg.craft_badge(saw) == "28/30", "새 제재소: 정하지 않아도 30까지 (머리 %s)" % lg.craft_badge(saw))
	_hours(t, 3)
	_check(t.plank == 30 and t.wood == 196 and lg.stop_reason(saw) == "order" and lg.craft_badge(saw) == "✓" and lg.craft_status(saw) == "판자 30 / 30 · 쓰면 다시 채움", "28 → 30에서 멈춤 (%d · %s)" % [t.plank, lg.craft_status(saw)])
	_check(WorkReport.craft_notices(t).is_empty(), "「다 만들었습니다」 알림 없음")
	p.fatigue = 10
	_hours(t, 1)
	_check(int(p.fatigue) <= 10, "다 차서 쉬는 동안 피로 안 쌓임 (%d)" % int(p.fatigue))
	t = _keep_yard(1)
	t.plank = 25
	_hours(t, 4)
	_check(t.plank == 30, "5개 쓰면 저절로 다시 30 (%d)" % t.plank)
	t = _keep_yard(2)
	lg = t.logistics
	t.plank = 27
	_hours(t, 5)
	_check(t.plank == 30, "제재소 두 채도 30을 안 넘김 (%d)" % t.plank)
	var first: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "sawmill")[0]
	var second: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "sawmill")[1]
	lg.set_craft_goal(first, 40)
	_check(lg.craft_badge(second) == "30/40" and lg.keep_of("brick") == 30, "숫자 하나를 같이 씀 (다른 제재소 %s) · 벽돌은 따로" % lg.craft_badge(second))
	t.plank = 45
	_check(lg.stop_reason(first) == "order" and t.plank == 45, "보상으로 넘으면 그대로 두고 쉼")
	lg.set_craft_loop(first, true)
	_check(lg.craft_left(second) == -1 and lg.craft_badge(second) == "∞" and lg.stop_reason(second) == "" and lg.craft_status(second).begins_with("∞ 계속 · 오늘 판자 "), "∞ 계속 (%s)" % lg.craft_status(second))
	lg.set_craft_loop(first, false)
	_check(lg.keep_of("plank") == 30, "∞를 끄면 30으로")
	lg.set_craft_goal(first, 0)
	_check(lg.stop_reason(first) == "order" and lg.craft_badge(first) == "0" and lg.craft_status(first) == "채울 수 0 — 정해야 일합니다", "0 = 안 만듦")
	# 방앗간도 같음: 새로 지으면 30, 옛 저장의 주문은 버리고 30
	t = _flat()
	lg = t.logistics
	var mill := _built(t, "mill", Vector2i(8, 0))
	lg.new_craft(mill)
	t.book.set_job(t.book.people[0], "gather", mill.uid)
	t.food = 999
	t.gain("grain", 20)
	t.gain("flour", 29)
	_check(lg.is_keep(mill) and not mill.has("craft") and lg.keep_of("flour") == 30 and lg.craft_badge(mill) == "29/30" and lg.stop_reason(mill) == "", "새 방앗간: 정하지 않아도 30까지 (%s)" % lg.craft_badge(mill))
	_hours(t, 3)
	_check(t.amount_of("flour") == 30 and lg.stop_reason(mill) == "order", "29 → 30에서 멈춤 (%d)" % t.amount_of("flour"))
	for craft: Dictionary in [{"mode": "count", "goal": 0, "done": 0}, {"mode": "loop", "goal": 0, "done": 3}]:
		var old: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
		for b: Dictionary in old.buildings:
			b["craft"] = craft
		var back := TerritoryLogic.from_dict(t.map, t.rules, old)
		var again: Dictionary = back.buildings.filter(func(b: Dictionary) -> bool: return b.id == "mill")[0]
		_check(back.logistics.keep_of("flour") == 30 and not again.has("craft") and back.logistics.craft_badge(again) == "✓", "옛 저장 (주문 %s %d)도 30" % [craft.mode, craft.goal])
	# 상한이 30보다 작음
	t = _keep_yard(1)
	lg = t.logistics
	saw = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "sawmill")[0]
	t.rules.cellar_storage = t.rules.cellar_storage.merged({"plank": 20}, true)
	t.plank = 19
	_hours(t, 2)
	_check(t.plank == 20 and lg.stop_reason(saw) == "full" and lg.craft_status(saw) == "판자 20 / 30 · 창고가 가득 참 (상한 20)", "창고 상한 20이면 20에서 멈춤 (%s)" % lg.craft_status(saw))
	# 맨 앞 현장이 기다리는 나무는 남겨 둠
	t = _keep_yard(1)
	lg = t.logistics
	saw = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "sawmill")[0]
	t.plank = 10
	t.place("hovel", Vector2i(30, 30))
	var site: Dictionary = t.buildings[-1]
	site.need = {"wood": 15, "stone": 5}
	t.stone = 0
	t.wood = 16
	_check(lg.raw_held("wood") == 15 and lg.stop_reason(saw) == "held" and lg.craft_status(saw) == "판자 10 / 30 · 공사에 쓸 나무 15를 남겨 둠", "나무 16 (현장 몫 15): 쉼 (%s)" % lg.craft_status(saw))
	_hours(t, 2)
	_check(t.wood == 16 and t.plank == 10, "현장 몫은 안 씀")
	t.wood = 17
	_check(lg.stop_reason(saw) == "", "나무 17: 일함")
	_hours(t, 2)
	_check(t.wood == 15 and t.plank == 11, "남는 2만 씀 (나무 %d · 판자 %d)" % [t.wood, t.plank])
	t.wood = 1
	_check(lg.stop_reason(saw) == "input" and lg.craft_status(saw) == "판자 11 / 30 · 나무 모자람", "아예 없으면 「나무 모자람」")
	t.rules.cellar_storage = t.rules.cellar_storage.merged({"wood": 10}, true)
	_check(lg.raw_held("wood") == 0, "상한보다 많이 드는 현장 몫은 안 남김")
	# 밤 근무도 채울 수까지 · 저장 · 옛 저장
	t = _keep_yard(1)
	lg = t.logistics
	saw = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "sawmill")[0]
	for q in t.book.seated(int(saw.uid), "day"):
		q.shift = "night"
	t.plank = 29
	t.slept_day = -1
	t.night_work()
	_check(t.plank == 30, "밤 근무도 30까지만 (%d)" % t.plank)
	lg.set_craft_goal(saw, 12)
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var copy := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(copy.logistics.keep_of("plank") == 12 and typeof(copy.logistics.keep_goal.plank) == TYPE_INT, "저장 → 불러오기")
	d.logistics.erase("keep_goal")
	for b: Dictionary in d.buildings:
		if b.id == "sawmill":
			b["craft"] = {"mode": "loop", "goal": 7, "done": 3, "told": false}
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(old.logistics.keep_of("plank") == 30 and not old.by_uid(int(saw.uid)).has("craft") and WorkReport.craft_notices(old).is_empty(), "옛 저장: 전에 정한 수는 버리고 30")


## C-112 ②: 마법 재료 8 + 가공 2 = 상한 있는 재고 자원 · 「마법」 묶음 · 연마소 · 연금 공방 · 건물 재료 · 상점
func _test_magic_materials() -> void:
	var t := _flat()
	_real_cellar(t)
	t.rules.critical_per_efficiency = 0.0
	_check(t.logistics.capacity("mana_ore") == 20 and Goods.title("mana_ore") == "마석 원석" and t.logistics.group_of("arcane_ink") == "magic" and Logistics.BAR_GROUPS.has("magic"), "마석 원석: 상한 20 (영주 집) · 「마법」 묶음 · 이름")
	_put_building(t, "storehouse", Vector2i(16, 0))
	_check(t.logistics.capacity("moon_herb") == 40, "창고 1레벨: 마법 재료 상한 +20 (%d)" % t.logistics.capacity("moon_herb"))
	t.gain("mana_ore", 6)
	_check(t.logistics.stock("mana_ore") == 6 and t.items.get("mana_ore", 0) == 0 and t.logistics.group_rows("magic") == ["mana_ore"], "밤에 얻은 마석 원석은 창고로 (펼침 목록에 그 줄만)")
	var grinder := _put_building(t, "mana_grinder", Vector2i(0, 0))
	var lab := _put_building(t, "alchemy_lab", Vector2i(8, 0))
	_check(t.logistics.produce_res(grinder) == "mana_stone" and t.logistics.produce_res(lab) == "arcane_ink" and t.logistics.is_craft(grinder), "연마소 = 마석 · 연금 공방 = 마법 잉크 (주문 수만큼)")
	t.logistics.set_total("mana_ore", 6)
	t.logistics.set_craft_goal(grinder, 1)
	t.logistics.use_input(grinder)
	t.logistics.produce_one(grinder, "day")
	_check(t.logistics.stock("mana_stone") == 1 and t.logistics.stock("mana_ore") == 4, "마석 원석 2 → 마석 1")
	t.gain("moon_herb", 1)
	t.gain("soul_ash", 1)
	t.logistics.set_craft_goal(lab, 1)
	t.logistics.use_input(lab)
	t.logistics.produce_one(lab, "day")
	_check(t.logistics.stock("arcane_ink") == 1 and t.logistics.stock("moon_herb") == 0 and t.logistics.stock("soul_ash") == 0, "월광초 1 + 영혼 재 1 → 마법 잉크 1")
	var lamp: Dictionary = TerritoryLogic.building_data("streetlamp").cost()
	_check(int(lamp.get("mana_ore", 0)) == 1 and int(TerritoryLogic.building_data("mana_plant").cost().get("mana_stone", 0)) == 3 and int(TerritoryLogic.building_data("mana_grinder").cost().get("mana_ore", 0)) == 4, "건물 재료: 가로등 마석 원석 1 · 마력 발전소 마석 3 · 연마소 마석 원석 4")
	t.logistics.set_total("mana_ore", 0)
	_check(not t.can_pay(lamp), "마석 원석이 없으면 가로등을 못 지음")
	t.gain("mana_ore", 1)
	_check(t.can_pay(lamp), "마석 원석 1이 있으면 지음")
	_check(t.rules.shop_stock.any(func(s: Dictionary) -> bool: return s.id == "moon_herb") and t.rules.shop_stock.any(func(s: Dictionary) -> bool: return s.id == "alch_oil") and t.rules.shop_festival_bundles.any(func(s: Dictionary) -> bool: return s.key == "mana_ore"), "상점: 월광초 · 연금 기름 늘 · 장날 마석 원석 묶음")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var before: int = run.territory.logistics.stock("soul_ash")
	run._deposit("soul_ash", 3)
	_check(run.territory.logistics.stock("soul_ash") == before + 3 and run.territory.items.get("soul_ash", 0) == 0, "밤 전리품 영혼 재 → 영지 창고 (아이템 칸이 아니라)")


## 건물 칸 [−][+] · 건축 [−][+] (residents.md 7-1, C-020)
func _test_job_buttons() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	t.residents = 6
	_plain(t)
	_rich(t)
	_shop(t)  # 건축 칸 (C-059: 건축공은 건축소 칸에 앉아야 함)
	t.place("lumber_yard", Vector2i(30, 2))
	var yard: Dictionary = t.buildings[-1]
	_deliver(t)
	var book: ResidentBook = t.book
	_check(book.sent_to(yard.uid).is_empty() and book.free_seats(yard) == 2, "새 벌목장: 채집 칸 0/2 (자동으로 안 채움)")
	_check(WorkReport.work_status(t).any(func(x: Dictionary) -> bool: return x.id == "empty_gather" and x.count == 2) and WorkReport.empty_chair(t, yard) == "yellow", "「일 현황」 채집 칸 빔 (2) · 지도 노란 빈 의자")
	var lazy: Dictionary = book.people[-1]
	book.set_job(lazy, "")
	lazy.skills = {"wood": 2}
	_check(book.seat_best(yard) and book.sent_to(yard.uid) == [lazy] and lazy.job == "gather", "[+] → 쉬는 영지민 중 벌목 솜씨가 높은 사람부터 채집 칸에")
	_check(book.set_job(book.people[2], "gather", yard.uid) and book.free_seats(yard) == 0, "상태창에서 채집 · 벌목장 칸 고르기 → 2/2")
	_check(not book.set_job(book.people[3], "gather", yard.uid), "꽉 찬 칸은 못 고름")
	_check(not book.seat_best(yard), "꽉 찬 칸은 [+]도 못 함")
	var y: Dictionary = t.daily_yield(yard)
	_check(y.has("wood") and y.wood > 0.0, "산출 예상: 나무 %.1f/일 (2026-12-11 벌목장 = 나무)" % y.get("wood", 0.0))
	var out: Dictionary = book.unseat_last(yard.uid)
	_check(not out.is_empty() and out.job == "idle" and out.job_pref == "" and book.free_seats(yard) == 1, "[−] → 칸에서 뺀 영지민은 일 없음 (C-059: 칸 없는 채집은 없음)")
	var builders: int = t.builders()
	book.unseat_last(yard.uid)
	_check(float(t.daily_yield(yard).get("plank", 0.0)) == 0.0, "벌목장 칸 0 → 산출 0")
	book.set_job(book.people[1], "gather", yard.uid)
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.by_id(book.people[1].id).work_pref == yard.uid and copy.book.by_id(book.people[1].id).job == "gather", "저장: 고른 일 · 칸")


func _test_goal_hint() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	# 칸 없는 채집 영지민 (그레타, C-059: 칸 없는 채집은 없음) → 쉬는 중
	_check(t.book.idle_reason(t.book.people[1]) == "no_seat" and WorkReport.work_status(t).any(func(x: Dictionary) -> bool: return x.id == "idle"), "칸 없는 채집 영지민 → 쉬는 중 (칸 없음)")
	# 「일 현황」 (screens.md ⑧-1, C-059): 건축공을 기다리는 현장 · 건축공이 없으면 빨강 + 「건축공 1명 더?」
	t.day = 1
	t.stone = 40
	t.book.set_job(t.book.people[0], "")
	t.book.set_job(t.book.people[1], "")
	t.wood += 20
	_check(t.place("hovel", _spot(t, "hovel")), "움막 주문 (비용은 바로)")
	var waiting: Array = WorkReport.work_status(t).filter(func(x: Dictionary) -> bool: return x.id == "waiting")
	_check(not waiting.is_empty() and waiting[0].red and waiting[0].builder_plus and WorkReport.work_status(t)[0].id == "idle",
		"건축공을 기다리는 현장 + 건축공 0 → 「건축공을 기다림」 빨강 · 「건축공 1명 더?」, 쉬는 영지민이 맨 위")
	HELP.add_builder(t)
	HELP.add_builder(t)
	_check(WorkReport.work_status(t).all(func(x: Dictionary) -> bool: return x.id != "idle"), "「건축공 1명 더?」 → 쉬는 영지민이 건축 칸으로")
	_deliver(t)
	# 쉬는 영지민 (주인인데 앉을 칸 없음)
	t.day = 5
	var greta: Dictionary = t.book.people[1]
	_check(not t.book.set_job(greta, "owner") and t.book.seat(greta, 0), "칸 없는 일은 못 고름 (C-052: 일 = 건물 칸)")
	_check(t.book.idle_reason(greta) == "none" and WorkReport.work_status(t).any(func(x: Dictionary) -> bool: return x.id == "idle" and x.count == 1), "칸에서 뺀 영지민 → 「일 현황」 노는 영지민 1")
	# 쓰러진 영지민 · 성 옆 영지민
	t.book.set_job(greta, "build")
	greta.fatigue = 85
	t.book.assign_jobs()
	_check(t.book.idle_reason(greta) == "rest" and WorkReport.warnings(t).any(func(x: Dictionary) -> bool: return x.id == "tired" and x.count == 1), "너무 지친 영지민 (1) → 쉬는 중")
	greta.fatigue = 0
	_rich(t)
	_house_at(t, true)  # 성 6칸 안
	var far := Vector2i(-1, -1)
	for y in m.rows.size():
		for x in m.rows[y].length():
			var pos := Vector2i(x, y)
			if far.x < 0 and t.place_block_reason("house", pos) == "" and (Vector2(pos) + Vector2.ONE).distance_to(t.castle_center()) > 8.0:
				far = pos
	_deliver(t)
	t.book.set_home(t.book.people[0], t.buildings[0].uid)
	t.place("house", far)
	_deliver(t)
	_check(not WorkReport.warnings(t).any(func(x: Dictionary) -> bool: return x.id == "castle_neighbor"), "C-022: 「성 옆에서 잠 못 자는 영지민」 경고 없음")
	# 피 보관이 거의 참 (C-022: 영주 집)
	t.buildings.append({"uid": t.next_uid, "id": "tax_office", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	t.book.set_job(t.book.people[0], "owner", t.buildings[-1].uid)  # 징세소 주인 (주인 없는 건물 경고가 안 뜨게)
	t.blood = t.blood_cap()
	_check(WorkReport.warnings(t).size() <= 5, "경고는 최대 5개")
	var full: Array = WorkReport.warnings(t).filter(func(x: Dictionary) -> bool: return x.id == "blood_full")
	_check(not full.is_empty() and full[0].targets.is_empty(), "영주 집 피 보관이 거의 참 (C-022: 승급하면 늘어남)")
	t.blood = 0
	var far_uid: int = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "house")[-1].uid
	t.book.set_home(t.book.people[0], far_uid)
	t.book.set_home(greta, far_uid)
	_check(WorkReport.warnings(t).is_empty(), "막힌 곳이 없으면 경고 없음 (숨김): %s" % [WorkReport.warnings(t).map(func(x: Dictionary) -> String: return x.id)])


## C-078: 집이 완공되면 노숙하던 사람이 바로 들어감 (♥? → 남녀 쌍 → 피로 순) · 자동 이사 없음 · 내보낸 날만 제외 · 걸어가기 · 퇴근 걷기
func _test_auto_move_in() -> void:
	var t := _flat()
	t.book.people.clear()
	var mk := func(gender: String, fatigue: int) -> Dictionary:
		var p: Dictionary = t.book.make("migrant", "human", {"gender": gender})
		t.book.next_id += 1
		p.fatigue = fatigue
		t.book.people.append(p)
		return p
	var a: Dictionary = mk.call("m", 60)
	var b: Dictionary = mk.call("f", 20)
	var c: Dictionary = mk.call("m", 90)
	var d: Dictionary = mk.call("f", 10)
	t.life.crushes = [[int(a.id), int(d.id)]]
	var build := func(id: String, pos: Vector2i) -> Dictionary:
		t.buildings.append({"uid": t.next_uid, "id": id, "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
		t.next_uid += 1
		t.logistics.dirty = true
		t._complete_now(t.buildings[-1], "완공")
		return t.buildings[-1]
	var hovel: Dictionary = build.call("house", Vector2i(4, 4))
	_check(int(a.home) == int(hovel.uid) and int(d.home) == int(hovel.uid) and t.life.crushes.size() == 1,
		"오두막 완공 → ♥ 둘(피로와 상관없이)이 먼저 같이 들어감 · 연인은 며칠 뒤")
	_check(t.move_in_text == "오두막 완공: %s 외 1명이 들어가 삽니다" % [a.name if t.book.people.find(a) < t.book.people.find(d) else d.name] or t.move_in_text.begins_with("오두막 완공: ") and t.move_in_text.ends_with("외 1명이 들어가 삽니다"),
		"알림 한 줄 (%s)" % t.move_in_text)
	var e: Dictionary = mk.call("m", 95)
	var house: Dictionary = build.call("house", Vector2i(12, 4))
	_check(int(e.home) == int(house.uid) and int(c.home) == int(house.uid) and int(b.home) == 0 and t.life.bond_of(int(e.id)).is_empty(),
		"오두막 완공 → 성별과 상관없이 피로 높은 %s · %s, %s는 노숙 · ♥ 없음 (C-256)" % [e.name, c.name, b.name])
	_check(t.logistics.agents.has("p:%d" % int(e.id)) and t.logistics.agents["p:%d" % int(e.id)].kind == "home", "노는 사람은 갈림길에서 새 집으로 걸어감")
	for i in 60:
		t.logistics.tick()
	_check(not t.logistics.agents.has("p:%d" % int(e.id)), "집 문에 닿으면 들어감 (걷기 끝)")
	var dorm: Dictionary = build.call("dormitory", Vector2i(4, 24))
	_check(int(b.home) == int(dorm.uid) and int(a.home) == int(hovel.uid) and int(e.home) == int(house.uid), "여관 완공: 노숙하던 사람만 · 집이 있는 사람은 안 옮김")
	t.book.assign_homes()
	_check(int(a.home) == int(hovel.uid) and int(c.home) == int(house.uid), "새벽 정리에도 안 옮김")
	# 내보내기: 그날만 빠짐 → 다음 날 다시 자동
	t.book.set_home(c, 0)
	t.book.assign_homes()
	_check(int(c.home) == 0 and int(c.home_pref) == -1, "내보낸 날: 빈자리가 있어도 노숙")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	var c2: Dictionary = copy.book.by_id(int(c.id))
	_check(int(c2.home) == 0 and int(c2.out_day) == t.day, "저장 → 불러오기: 내보낸 날")
	t.day += 1
	t.book.assign_homes()
	_check(int(c.home) != 0 and int(c.home_pref) == 0, "다음 날 아침: 다시 자동으로 빈자리에 (%d)" % int(c.home))
	# 퇴근 걷기: 일하던 사람은 근무가 끝나면 일터에서 집 문까지 걸어감
	var yard: Dictionary = _put_building(t, "lumber_yard", Vector2i(28, 4))
	t.book.set_job(b, "gather", yard.uid)
	for i in 30:
		t.logistics.tick()
	var key: String = "p:%d" % int(b.id)
	_check(t.logistics.agents.has(key) and t.logistics.agents[key].kind == "seat", "근무 중: 벌목장 칸에서 일함")
	t.logistics.end_day()
	_check(t.logistics.agents.has(key) and t.logistics.agents[key].kind == "home" and not t.logistics.agents[key].path.is_empty(), "근무 끝 → 집으로 걷기 시작")
	for i in 60:
		t.logistics.walk_tick()
	_check(not t.logistics.agents.has(key), "저녁 동안 걸어 집에 들어감")


## C-079: 묶음 합계 (나무류 = 나무 + 판자 …) · 한 번도 생긴 적 없는 자원은 숨김 · 오늘 들어온 / 나간 양 (06:00에 0) · 저장
func _test_resource_bar_groups() -> void:
	var t := _flat()
	var lg: Logistics = t.logistics
	_check(Logistics.BAR_GROUPS == ["blood", "gold", "wood", "stone", "metal", "food", "magic"], "묶음 칸 7개 순서 (C-112 마법)")
	_check(lg.group_of("plank") == "wood" and lg.group_of("brick") == "stone" and lg.group_of("ore") == "metal" and lg.group_of("grain") == "food" and lg.group_of("fruit") == "food", "판자 → 나무류 · 벽돌 → 돌류 · 철광석 → 금속류 · 곡식 · 과일 → 식량")
	lg.stock_of.clear()
	lg.seen.clear()
	lg.add("wood", 22)
	lg.add("plank", 5)
	lg.add("stone", 3)
	_check(lg.group_total("wood") == 27 and lg.group_total("stone") == 3, "묶음 합계: 나무류 27 · 돌류 3 (%d · %d)" % [lg.group_total("wood"), lg.group_total("stone")])
	_check(lg.group_total("blood") == t.blood and lg.group_total("gold") == t.gold and lg.group_total("food") == t.edible(), "피 · 금화 · 식량 칸은 그대로")
	_check(lg.group_rows("stone") == ["stone"], "벽돌은 한 번도 없어서 숨김 (%s)" % [lg.group_rows("stone")])
	_check(lg.group_empty("metal") and not lg.group_empty("wood"), "금속류는 전부 숨김 → 흐린 칸")
	lg.add("ore", 1)
	lg.remove("ore", 1)
	_check(lg.group_rows("metal") == ["ore"] and not lg.group_empty("metal"), "한 번 생겼던 철광석은 0이어도 줄이 남음")
	lg.start_day()
	lg.add("wood", 14)
	lg.remove("wood", 6)
	_check(lg.row_tip("wood") == "나무 30 / %d · 오늘 +14 · −6" % lg.capacity("wood"), "줄 툴팁 (%s)" % lg.row_tip("wood"))
	var d: Dictionary = lg.to_dict()
	var u := _flat()
	u.logistics.load_dict(JSON.parse_string(JSON.stringify(d)))
	_check(u.logistics.row_tip("wood") == lg.row_tip("wood") and u.logistics.seen.has("ore"), "저장 · 불러오기: 오늘 + / − · 생긴 적 있는 자원")
	lg.start_day()
	_check(lg.row_tip("wood").ends_with("오늘 +0 · −0"), "06:00이면 오늘 + / − 다시 0")
	_check(lg.producers("wood") == [] or lg.producers("wood").all(func(uid: int) -> bool: return t.by_uid(uid).id == "lumber_yard"), "나무를 만드는 건물 = 벌목장")


## C-140: 창고 창 버리기 = Logistics.discard (넘친 물건 창과 같음) — 줄어듦 · 0 아래로 안 감 · 상한 표시는 그대로
func _test_storage_drop() -> void:
	var run := _field_run()
	var lg: Logistics = run.territory.logistics
	lg.set_total("stone", 25)
	var cap: int = lg.capacity("stone")
	lg.discard("stone", 10)
	_check(lg.stock("stone") == 15 and lg.capacity("stone") == cap, "버리기 10 → 15 (상한 그대로)")
	lg.discard("stone", 99)
	_check(lg.stock("stone") == 0 and lg.seen.has("stone"), "많이 버려도 0에서 멈춤 · 얻은 적 있는 자원은 칸이 남음 (흐린 칸)")
