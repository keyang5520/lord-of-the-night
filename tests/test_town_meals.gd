extends "res://tests/support/town_test.gd"
## 근무 시간 · 잠 · 식사 · 음식


func _tests() -> void:
	_run("C-039: 근무 시간", _test_work_hours)
	_run("영지민 기분이 내려가는 일: 긴 근무 · 배고픔 · 같은 음식 · 음식 양", _test_mood_down)
	_run("버그: 근무 끝이 18:00 (12시간)이면 퇴근을 안 함", _test_work_end_dusk)
	_run("C-116: 식사 기준 (영주 지침) · 즉시 취침 · 칸 빼기", _test_meal_line_sleep_now)
	_run("C-307: 근무 중 식사 · 음식 경고 두 가지 · 목표 단추", _test_c307_food)
	_run("C-024: 식당과 조리 · 날것 · 배탈 · 상함 · 식재창고", _test_kitchen)
	_run("음식·행복·주민", _test_food_and_people)
	_run("새 건물: 텃밭 · 낚시터 · 과일 덤불 (C-020 ⑦)", _test_new_food)
	_run("C-067: 식량 = 음식 + 과일 (채집꾼 오두막)", _test_edible)
	_run("낮 시계: 한 시간마다 생산·공사·수면 (R-09)", _test_hours)
	_run("영지민 낮·밤 근무·수면", _test_shifts)
	_run("C-015: 배고픔 표정", _test_hunger_faces)
	_run("C-032: 와인 9병 · 영주 굶주림 단계 · 참지 못한 밤", _test_lord_hunger)
	_run("C-020: 1~3일 할 일을 모두 끝낼 수 있음", _test_early_days)
	_run("C-027: 1일 첫 텃밭 4시간 · 지붕 · 늦은 지원자 · 처음 빈 땅", _test_first_minutes)
	_run("하루 흐름: 새벽 소식·쉬기", _test_day_flow)
	_run("할 일 목록 없앰 · 처음 3일 잠금", _test_todos)


## C-039: 근무 시간 2~20시간 (기본 16 = 22:00), 오늘부터 바로 · 지금보다 짧게는 못 줄임 · 짧게 일하면 오래 자서 피로가 더 풀림 · 저장
func _test_mood_down() -> void:
	var t := _flat()
	_plain(t)
	_check([12 * 60, 12 * 60 + 1, 14 * 60, 14 * 60 + 1, 16 * 60, 16 * 60 + 1, 20 * 60].map(func(m: int) -> int: return t.long_work_mood(m)) == [0, -3, -3, -6, -6, -10, -10], "12시간까지 0 · 14까지 −3 · 16까지 −6 · 넘으면 −10")
	t.residents = 4
	var hut: Dictionary = _put_building(t, "forager_hut", Vector2i(0, 0))
	var hand: Dictionary = t.book.people[0]
	var idle: Dictionary = t.book.people[1]
	_plain(t)
	t.book.set_job(hand, "gather", int(hut.uid))
	idle.job_pref = "idle"
	idle.shift = "rest"
	t.food = 300
	var why: Callable = func(p: Dictionary) -> Array: return t.book.mood_reasons(p).map(func(r: Dictionary) -> String: return "%s %d" % [r.text, r.value])
	var one_day: Callable = func() -> void:
		for p: Dictionary in t.book.people:
			p.fatigue = 0
		t.advance_day()
	one_day.call()
	_check((why.call(hand) as Array).has("어제 16시간 일함 -6") and not (why.call(idle) as Array).any(func(x: String) -> bool: return x.begins_with("어제")), "16시간 → 「어제 16시간 일함 −6」, 쉬는 사람은 없음 (%s | %s)" % [why.call(hand), why.call(idle)])
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.has_long_work(), "저장해도 남음")
	t.set_work_hours(12)
	one_day.call()
	_check(not t.book.has_long_work(), "12시간으로 줄인 다음 날에는 사라짐")
	t.set_work_hours(16)
	t.work_until(720)
	_check(t.sleep_now(), "18:00 즉시 취침")
	one_day.call()
	_check(not t.book.has_long_work(), "[즉시 취침]으로 18:00에 끝낸 다음 날에도 없음")
	t.work_until(720)
	hand.fatigue = 90
	t.advance_day()
	_check((why.call(hand) as Array).has("어제 16시간 일함 -6"), "일하다 지쳐 (80↑) 멈춘 사람도 받음")
	hand.shift = "both"
	one_day.call()
	_check((why.call(hand) as Array).has("어제 낮밤을 이어 일함 -10"), "낮밤 연속은 −10")
	# 배고픔: 그 사람의 포만감만
	for want: Array in [[30, ""], [29, "배고픔 -8"], [10, "배고픔 -8"], [9, "굶주림 -15"], [0, "굶주림 -15"]]:
		hand.satiety = want[0]
		var hungry: Array = (why.call(hand) as Array).filter(func(x: String) -> bool: return x.begins_with("배고픔") or x.begins_with("굶주림"))
		_check(hungry == ([] if want[1] == "" else [want[1]]), "포만감 %d → %s" % [want[0], hungry])
	t.food = 0
	for res: String in Kitchen.INGREDIENTS:
		t.logistics.stock_of[res] = 0
	hand.satiety = 40
	_check(t.food_short() and t.hunger_stage(hand) == 1 and not (why.call(hand) as Array).has("배고픔 -8"), "음식 경고만으로는 기분이 안 깎임")
	_check(t.rules.monotony_mood == -5 and t.rules.satiety_awake_hour == 3 and t.rules.satiety_sleep_hour == 1, "같은 음식 −5 · 깨어 있으면 −3 · 자면 −1")
	var many := _flat()
	many.residents = 20
	_check(many.kitchen.day_dishes() == 60, "영지민 20명의 1일치 = 60인분")
	# 세바스의 말은 한 판에 한 번
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.territory = t
	t.food = 300
	var said: int = 0
	for i in 3:
		for p: Dictionary in t.book.people:
			p.fatigue = 0
		said += run.run_day().filter(func(l: String) -> bool: return l.contains("열두 시간")).size()
	_check(said == 1, "세바스의 말은 한 번만 (%d)" % said)


func _test_work_hours() -> void:
	var t := _flat()
	_check(t.work_hours == 16 and t.work_end() == 960, "기본 16시간 = 22:00까지")
	_check(not t.set_work_hours(1) and not t.set_work_hours(21) and t.set_work_hours(20) and t.work_end() == 1200, "2~20시간만 (20 = 02:00)")
	t.set_work_hours(16)
	t.work_until(300)  # 11:00
	_check(not t.set_work_hours(5) and t.set_work_hours(6) and t.work_hours == 6, "지금(11:00)보다 짧게는 못 줄임, 12:00까지는 됨")
	t.work_until(2000)
	_check(t.minute == TerritoryLogic.NIGHT_END and t.hour == 6, "근무 끝(12:00) 뒤에는 일 없이 시계만 새벽까지 (모두 잠, C-068)")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.work_hours == 6, "근무 시간은 저장되고 다음 날로 이어짐")
	# 짧은 하루 = 오래 잠 = 피로가 더 풀림
	var long := _flat()
	var short := _flat()
	short.set_work_hours(2)
	for x: TerritoryLogic in [long, short]:
		for p in x.book.people:
			p.fatigue = 60
		x.advance_day()
	var avg := func(x: TerritoryLogic) -> float:
		return x.book.people.reduce(func(s: float, p: Dictionary) -> float: return s + float(p.fatigue), 0.0) / x.book.people.size()
	_check(avg.call(short) < avg.call(long), "2시간 근무가 16시간보다 피로가 더 풀림 (%.1f < %.1f)" % [avg.call(short), avg.call(long)])
	_check(short.bed_minute == 120 and long.bed_minute == 960, "잔 시각 = 근무 끝 (08:00 · 22:00)")


## 버그 (2026-12-15): 근무 끝이 정확히 18:00 (12시간)이면 낮 시계가 18:00에서 멈추고 (영주 18:00 순서 전),
## work_until(720)이 퇴근 (logistics.end_day)을 안 불러 일터에 서 있었음
func _test_work_end_dusk() -> void:
	var t := _flat()
	t.food = 999
	var p: Dictionary = t.book.people[0]
	var yard: Dictionary = _put_building(t, "lumber_yard", Vector2i(28, 4))
	t.book.set_job(p, "gather", yard.uid)
	t.set_work_hours(12)
	t.work_until(600)  # 16:00
	var key: String = "p:%d" % int(p.id)
	_check(t.logistics.agents.has(key) and String(t.logistics.agents[key].kind) == "seat", "16:00: 벌목장 칸에서 일함")
	t.work_until(t.rules.dusk_minute)  # 낮 화면은 영주 18:00 순서 전엔 18:00 (720)에서 멈춤
	_check(t.minute == 720 and not (t.logistics.agents.has(key) and String(t.logistics.agents[key].kind) == "seat"),
		"근무 끝 18:00에 딱 멈춰도 퇴근 (%s)" % [t.logistics.agents.get(key, {}).get("kind", "없음")])


## C-116 ③ 식사 기준 = 영주 지침 (30~80, 저장) · ④ 즉시 취침 (오늘 근무 끝 = 지금, 내일은 원래대로) · ② 칸 빼기
func _test_meal_line_sleep_now() -> void:
	var t := _flat()
	t.food = 999
	_check(t.meal_line == t.rules.eat_below and t.meal_line == 50, "식사 기준 처음 50")
	_check(not t.set_meal_line(20) and not t.set_meal_line(90) and t.set_meal_line(80) and t.meal_line == 80, "30~80만")
	t.set_meal_line(30)
	var p: Dictionary = t.book.people[0]
	var yard: Dictionary = _put_building(t, "lumber_yard", Vector2i(28, 4))
	t.book.set_job(p, "gather", yard.uid)
	var key: String = "p:%d" % int(p.id)
	for i in 30:
		t.logistics.tick()
	_check(t.logistics.agents.has(key) and String(t.logistics.agents[key].kind) == "seat", "칸에서 일함")
	p.satiety = 40
	for i in 30:
		t.logistics.tick()
	_check(String(t.logistics.agents[key].task.get("type", "")) != "eat", "식사 기준 30: 포만감 40이면 계속 일함")
	t.set_meal_line(50)
	for i in 120:
		t.logistics.tick()
		if String(t.logistics.agents[key].task.get("type", "")) == "eat":
			break
	_check(String(t.logistics.agents[key].task.get("type", "")) == "eat", "식사 기준 50: 포만감 40이면 밥 먹으러 (%s)" % [t.logistics.agents[key].task])
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.meal_line == 50, "식사 기준 저장")
	# ④ 즉시 취침
	var u := _flat()
	u.food = 999
	var q: Dictionary = u.book.people[0]
	var yard2: Dictionary = _put_building(u, "lumber_yard", Vector2i(28, 4))
	u.book.set_job(q, "gather", yard2.uid)
	u.work_until(300)  # 11:00
	var key2: String = "p:%d" % int(q.id)
	_check(u.can_sleep_now() and u.sleep_now() and u.work_end() == 300 and u.sleep_minute() == 300, "11:00 즉시 취침 → 오늘 근무 끝 11:00")
	u.work_until(u.minute)
	_check(not (u.logistics.agents.has(key2) and String(u.logistics.agents[key2].kind) == "seat"), "그 자리에서 퇴근")
	var wood: int = u.wood
	u.work_until(600)
	_check(u.wood == wood and u.minute == 600, "자는 동안 생산 없음 · 시계는 흐름 (18:00 순서 그대로)")
	_check(not u.can_sleep_now() and not u.sleep_now(), "근무가 끝나면 다시 못 누름")
	var copy2 := TerritoryLogic.from_dict(u.map, u.rules, JSON.parse_string(JSON.stringify(u.to_dict())))
	_check(copy2.work_end() == 300, "즉시 취침 저장 (그날)")
	u.advance_day()
	_check(u.work_end() == u.work_hours * 60 and u.sleep_now_day != u.day, "다음 날은 원래 근무 시간 (%d)" % u.work_end())
	# ② 칸 빼기 (오른쪽 클릭 · 상태창 버튼이 부름)
	u.book.set_job(q, "gather", yard2.uid)
	u.book.unseat(q)
	_check(int(q.work_pref) == 0 and u.book.sent_to(yard2.uid).is_empty(), "칸에서 빼면 노는 영지민")
	_check(u.book.pick_list(yard2)[0].id == q.id or int(u.book.pick_list(yard2)[0].get("work_pref", 0)) == 0, "「+」 목록 맨 위 = 노는 사람")


## C-307: 징세소 · 병원 · 대장간 · 건축소 사람도 배고프면 먹으러 감 · 재료가 없는지 만들 사람이 없는지 나눠 말함 · 목표 1일치 / 2일치 / 최대
func _test_c307_food() -> void:
	for id: String in ["tax_office", "herb_hut", "smithy", "carpenter"]:
		var t := _flat()
		t.food = 999
		var p: Dictionary = t.book.people[0]
		p.satiety = 100
		var b: Dictionary = _put_building(t, id, Vector2i(28, 4))
		t.book.set_job(p, "gather" if id != "carpenter" else "build", b.uid)
		var key: String = "p:%d" % int(p.id)
		for i in 40:
			t.logistics.tick()
		var seated: bool = t.logistics.agents.has(key) and String(t.logistics.agents[key].kind) == "seat"
		p.satiety = 20
		var ate: bool = false
		for i in 240:
			t.logistics.tick()
			ate = ate or (t.logistics.agents.has(key) and String(t.logistics.agents[key].task.get("type", "")) == "eat")
			if ate and int(p.satiety) > 20:
				break
		_check(seated and ate and int(p.satiety) > 20, "%s 근무 중에도 먹으러 감 (포만감 20 → %d)" % [b.id, int(p.satiety)])
	# 음식 경고
	var w := _flat()
	w.food = 999
	_check(w.kitchen.shortage() == "" and WorkReport.food_short_text(w) == "", "음식 넉넉 → 경고 없음")
	w.food = 0
	for res: String in Kitchen.INGREDIENTS:
		w.logistics.stock_of[res] = 0
	_check(w.kitchen.shortage() == "food" and WorkReport.food_short_text(w).begins_with("식량이 모자랍니다"), "재료도 없음 → 「식량이 모자랍니다」")
	w.logistics.stock_of["grain"] = 200
	_check(w.kitchen.makeable() > 0 and w.kitchen.shortage() == "cook" and WorkReport.food_short_text(w).begins_with("식당이 모자랍니다"), "재료는 있고 식당이 없음 → 「식당이 모자랍니다」 (%d인분)" % w.kitchen.makeable())
	var hall: Dictionary = _put_building(w, "canteen", Vector2i(28, 4))
	_check(WorkReport.food_short_text(w).begins_with("요리사가 모자랍니다"), "식당은 있고 만든 음식 0 → 「요리사가 모자랍니다」")
	# 목표 단추
	var k: Kitchen = w.kitchen
	w.book.add_new(20, "migrant")
	var day: int = ceili(w.book.people.size() * w.rules.dish_day_per_person)
	_check(k.target_mode(hall) == "day1" and k.target(hall) == mini(maxi(day, w.rules.dish_target_min), k.cap(hall)), "처음 목표 1일치 = 사람 %d × 3 (%d)" % [w.book.people.size(), k.target(hall)])
	var was: int = k.target(hall)
	w.book.add_new(4, "migrant")
	_check(k.target(hall) == mini(was + 12, k.cap(hall)), "사람이 늘면 목표도 따라 오름 (%d → %d)" % [was, k.target(hall)])
	k.set_target_mode(hall, "max")
	_check(k.target(hall) == k.cap(hall), "최대 = 보관 상한 (%d)" % k.cap(hall))
	var copy := TerritoryLogic.from_dict(w.map, w.rules, JSON.parse_string(JSON.stringify(w.to_dict())))
	_check(copy.kitchen.target_mode(copy.by_uid(int(hall.uid))) == "max", "목표 단추 저장")
	k.set_target(hall, 25)
	_check(k.target(hall) == 25 and k.target_mode(hall) == "", "숫자를 직접 정하면 그 숫자 그대로")


## C-024: 식당과 조리 · 날것 · 배탈 · 상함 · 식재창고
func _test_kitchen() -> void:
	var r: TerritoryRules = _rules2()
	var t := _flat()
	t.residents = 4
	_plain(t)
	var k: Kitchen = t.kitchen
	_check(t.book.add_new(1, "rescued")[0].satiety == t.rules.new_arrival_satiety, "새로 온 사람은 포만감 %d로 옴 (먼 길을 왔음)" % t.rules.new_arrival_satiety)
	# 날것: 음식이 없으면 과일 먼저 (탈 없음), 그다음 날생선 (배탈)
	t.food = 0
	t.logistics.add("fruit", 2)
	t.logistics.add("fish", 20)
	t.rules.raw_food = {"fruit": {"satiety": 15}, "fish": {"satiety": 20, "sick": 1.0}, "grain": {"satiety": 5}, "meat": {"satiety": 20, "sick": 1.0}}
	for p in t.book.people:
		p.satiety = 40
	t.work_until(t.minute + 60)
	_check(t.logistics.stock("fruit") == 0 and k.raw_eaten > 0 and k.sick_today > 0, "음식이 없으면 과일 → 날생선 (과일 %d · 날것 %d번 · 배탈 %d명)" % [t.logistics.stock("fruit"), k.raw_eaten, k.sick_today])
	var sick: Array = t.book.people.filter(func(p: Dictionary) -> bool: return t.book.is_sick(p))
	_check(not sick.is_empty() and not t.book.works_in(sick[0], "day") and sick[0].memories.any(func(m: Dictionary) -> bool: return m.text == "배탈" and m.value == -5),
		"배탈: 4시간 일 못 함 · 기분 −5 「배탈」")
	t.logistics.remove("fish", t.logistics.stock("fish"))  # 남은 날생선을 또 먹고 다시 배탈 나지 않게 (C-059: 재고가 하나라 곧바로 다시 먹음)
	t.work_until(t.minute + t.rules.sick_minutes + 10)
	_check(not t.book.is_sick(sick[0]), "4시간 지나면 다시 일함")
	# 시작 음식 (C-130): 세바스의 빵 8 (영주 집) + 곡식 15 → 1일 식당 + 요리사면 바로 귀리죽
	var ng := _flat()
	_check(ng.logistics.stock("grain") == 15 and int(ng.kitchen.dishes.get(Logistics.CASTLE, {}).get("sebas_bread", 0)) == 8, "새 게임: 곡식 15 · 영주 집 세바스의 빵 8 (곡식 %d · %s)" % [ng.logistics.stock("grain"), ng.kitchen.dishes_text()])
	var first_hall := _built(ng, "canteen", Vector2i(0, 0))
	ng.residents = 4
	_plain(ng)
	ng.book.set_job(ng.book.people[0], "owner", first_hall.uid)
	for q in ng.book.people:
		q.satiety = 95
	ng.work_until(ng.minute + 90)
	_check(ng.kitchen.made_ever.has("porridge") and ng.logistics.stock("grain") < 15, "1일 식당 + 요리사 → 시작 곡식으로 귀리죽 (곡식 %d 남음)" % ng.logistics.stock("grain"))
	# 조리: 식당 + 요리사 → 생선을 가져와 구운 생선
	var c := _flat()
	var hall := _built(c, "canteen", Vector2i(0, 0))
	c.residents = 4  # _built이 50명으로 늘림 → 4명으로
	_plain(c)
	c.food = 0
	var cook: Dictionary = c.book.people[0]
	c.book.set_job(cook, "owner", hall.uid)
	for q in c.book.people:
		q.satiety = 95  # 날생선을 먹지 않게 (요리가 먼저)
	c.logistics.add("fish", 10)
	c.work_until(c.minute + 150)
	_check(c.kitchen.made_ever.has("grilled_fish") and c.logistics.stock("fish") < 10 and c.kitchen.store_total(int(hall.uid)) >= 1, "요리사가 창고에서 생선을 가져와 구운 생선을 만듦 (생선 %d 남음, 음식 %s)" % [c.logistics.stock("fish"), c.kitchen.dishes_text()])
	# 고르기: 2레벨이면 생선 스튜 (포만감 35)가 먼저, 한 음식이 절반을 넘으면 다음 것, 넉넉하면 쉼
	hall.level = 2
	c.kitchen.dishes.clear()
	c.logistics.add("grain", 10)
	_check(String(c.kitchen.choose_recipe(hall).get("id", "")) == "fish_stew", "2레벨: 만들 수 있는 것 중 포만감이 가장 큰 생선 스튜")
	c.kitchen.dishes[int(hall.uid)] = {"fish_stew": 4}
	_check(String(c.kitchen.choose_recipe(hall).get("id", "")) != "fish_stew", "한 음식이 절반을 넘으면 다음 음식")
	# 목표량 (C-130): 이 건물 음식이 목표에 닿으면 쉼 · 상한보다 크게 못 정함 · 새로 지으면 30
	var kc: Kitchen = c.kitchen
	_check(kc.target_mode(hall) == "day1" and kc.target(hall) == maxi(c.book.people.size() * 3, c.rules.dish_target_min) and kc.menu(hall).size() == 9 and kc.unlocked(hall).size() == 9, "식당: 새로 지으면 목표 1일치 (사람 × 3, C-307) · 메뉴 9가지 (2레벨이면 다 열림)")
	hall.erase("cooking")  # 앞 조리가 남아 있으면 「만드는 중」
	kc.set_target(hall, 10)
	kc.dishes[int(hall.uid)] = {"porridge": 10}
	_check(kc.choose_recipe(hall).is_empty() and kc.status_line(hall) == "목표에 닿아 쉼" and kc.badge(hall) == "✓", "목표 10 → 10인분에서 쉼 · 머리 ✓")
	kc.dishes[int(hall.uid)] = {"porridge": 4}
	_check(not kc.choose_recipe(hall).is_empty() and kc.badge(hall) == "4/10", "목표보다 적으면 다시 만듦 · 머리 「4/10」")
	kc.set_target(hall, 999)
	_check(kc.target(hall) == kc.cap(hall) and kc.cap(hall) == 120, "목표를 상한보다 크게 → 상한 (2레벨 120)으로 잘림")
	kc.set_target(hall, 30)
	kc.dishes.clear()
	kc.toggle_menu(hall, "fish_stew")
	_check(String(kc.choose_recipe(hall).get("id", "")) not in ["fish_stew", ""] and not Kitchen.menu_on(hall, "fish_stew"), "메뉴 끄기 → 생선 스튜를 안 만듦")
	kc.toggle_menu(hall, "fish_stew")
	# 2레벨 새 메뉴: 고기 · 곡식 → 고기 스튜 / 고기 · 과일만 → 과일 소스 고기
	c.logistics.remove("fish", c.logistics.stock("fish"))
	c.logistics.add("meat", 5)
	_check(String(kc.choose_recipe(hall).get("id", "")) == "meat_stew", "2레벨 고기 · 곡식 → 고기 스튜 (%s)" % kc.choose_recipe(hall).get("id", ""))
	c.logistics.remove("grain", c.logistics.stock("grain"))
	c.logistics.add("fruit", 5)
	_check(String(kc.choose_recipe(hall).get("id", "")) == "fruit_glazed_meat", "2레벨 고기 · 과일만 → 과일 소스 고기")
	var stew: Dictionary = kc.menu(hall).filter(func(rec: Dictionary) -> bool: return rec.id == "meat_stew")[0]
	_check(kc.lacking(stew) == "곡식", "재료가 없는 메뉴는 「(곡식 없음)」")
	hall.level = 1
	c.logistics.remove("meat", c.logistics.stock("meat"))
	_check(String(kc.choose_recipe(hall).get("id", "")) == "fruit_compote" and kc.unlocked(hall).size() == 5, "1레벨 과일만 → 과일 졸임 (1레벨 메뉴 5가지)")
	hall.level = 2
	# 빵집 메뉴: 1레벨 빵 · 과일 빵, 2레벨 생선 파이 · 고기 파이 (60분)
	var oven: Dictionary = {"uid": c.next_uid, "id": "bakery", "pos": Vector2i(4, 4), "days_left": 0, "assigned": "", "level": 1, "upgrading": false}
	c.next_uid += 1
	c.buildings.append(oven)
	c.logistics.add("flour", 4)
	kc.dishes.clear()
	_check(kc.unlocked(oven).size() == 2 and String(kc.choose_recipe(oven).get("id", "")) == "fruit_bread", "빵집 1레벨 밀가루 + 과일 → 과일 빵 (빵과 포만감 같음, 기분 큰 쪽)")
	c.logistics.remove("fruit", c.logistics.stock("fruit"))
	_check(String(kc.choose_recipe(oven).get("id", "")) == "bread" and int(kc.dish("bread").satiety) == 30 and int(kc.dish("bread").get("mood", 0)) == 0, "밀가루만 → 빵 (포만감 +30 · 기분 없음)")
	oven.level = 2
	c.logistics.add("meat", 2)
	var pie: Dictionary = kc.choose_recipe(oven)
	_check(String(pie.get("id", "")) == "meat_pie" and int(pie.get("minutes", 0)) == 60, "빵집 2레벨 밀가루 + 고기 → 고기 파이 60분")
	c.logistics.remove("meat", c.logistics.stock("meat"))
	c.buildings.erase(oven)
	c.logistics.add("grain", 10)
	# 같은 음식 3번 연속 → 「또 귀리죽이야」
	var p: Dictionary = c.book.people[1]
	c.kitchen.dishes[int(hall.uid)] = {"porridge": 10}
	for i in 3:
		p.satiety = 10
		c.kitchen.eat(p, {"kind": "dish", "uid": int(hall.uid)})
	_check(p.memories.any(func(m: Dictionary) -> bool: return m.text == "또 귀리죽이야" and m.value == -5), "같은 음식 3번 연속 → 「또 귀리죽이야 −5」")
	c.kitchen.dishes[int(hall.uid)] = {"fish_stew": 1}
	c.kitchen.eat(p, {"kind": "dish", "uid": int(hall.uid)})
	_check(p.memories.any(func(m: Dictionary) -> bool: return m.text == "따뜻한 스튜" and m.value == 3), "생선 스튜 → 기분 +3 「따뜻한 스튜」 (하루)")
	# 상함 (C-059: 식재창고 없음): 생선은 하루 지나면 상함
	var s := _flat()
	s.food = 999
	s.logistics.add("fish", 5)
	_check(s.kitchen.spoil_check().is_empty(), "새벽에 장부에 올림 (어제 들어온 것), 아직 안 상함")
	s.day += 1
	var lines: Array[String] = s.kitchen.spoil_check()
	_check(s.logistics.stock("fish") == 0 and not lines.is_empty() and lines[0].contains("상했습니다"), "생선 5는 하루 지나면 상함 (%s)" % [lines])
	s.logistics.add("fish", 5)  # 아침 문장엔 한 번만 (하루 보고에는 다시 안 넣음: 다음 새벽에 또 나오지 않게)
	s.kitchen.spoil_check()
	s.day += 1
	var morning: Array[String] = s.start_day()
	_check(morning.filter(func(l: String) -> bool: return l.contains("상했습니다")).size() == 1 and not s.day_report.any(func(l: String) -> bool: return l.contains("상했습니다")), "상한 음식 줄은 아침 문장에 한 번만 (하루 보고에는 없음)")
	# 저장 · 불러오기
	c.kitchen.dishes[int(hall.uid)] = {"roast": 3}
	hall.cooking = {"dish": "porridge", "left": 12.0}
	var copy := TerritoryLogic.from_dict(c.map, c.rules, JSON.parse_string(JSON.stringify(c.to_dict())))
	_check(copy.kitchen.store_total(int(hall.uid)) == 3 and copy.by_uid(hall.uid).get("cooking", {}).get("dish", "") == "porridge" and copy.kitchen.made_ever.has("grilled_fish"),
		"저장: 음식 · 조리 중 · 만든 적 있는 음식")
	# 저장: 목표 · 끈 메뉴 (C-130) / 옛 저장: 빵집 빵 → 빵, 빵집 주문은 버리고 목표 30
	kc.set_target(hall, 15)
	kc.toggle_menu(hall, "porridge")
	var oven2 := _put_building(c, "bakery", Vector2i(12, 12))
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c.to_dict()))
	for b: Dictionary in saved.buildings:
		if int(b.uid) == int(oven2.uid):
			b["craft"] = {"mode": "count", "goal": 3, "done": 0, "told": true}
	saved.kitchen.dishes[str(oven2.uid)] = {"bakery_bread": 4}
	var copy2 := TerritoryLogic.from_dict(c.map, c.rules, saved)
	var hall2: Dictionary = copy2.by_uid(hall.uid)
	var oven3: Dictionary = copy2.by_uid(oven2.uid)
	_check(copy2.kitchen.target(hall2) == 15 and not Kitchen.menu_on(hall2, "porridge") and Kitchen.menu_on(hall2, "roast"), "저장 → 불러오기: 목표 15 · 끈 메뉴")
	_check(int(copy2.kitchen.dishes.get(int(oven2.uid), {}).get("bread", 0)) == 4 and not oven3.has("craft") and copy2.kitchen.target_mode(oven3) == "day1",
		"옛 저장: 빵집 빵 → 빵 4 · 빵집 주문은 버림 · 목표 1일치")
	r = r


func _test_food_and_people() -> void:
	var t := _flat()
	var hall := _built(t, "canteen", Vector2i(0, 0))
	t.residents = 14
	for x in [4, 12, 20, 28]:  # 여관 4채 = 정원 16
		_put_building(t, "dormitory", Vector2i(x, 0))
	_plain(t)
	t.book.set_job(t.book.people[-1], "owner", hall.uid)
	t.food = 100
	var report: Array[String] = t.advance_day()
	var eaten: int = 100 - t.food
	_check(eaten >= 14 and eaten <= 40 and t.hunger_days == 0, "배고프면 (포만감 50↓) 알아서 먹음: 14명이 하루 %d인분 (07:00 · 18:00 끼니 없음, C-024)" % eaten)
	_check(report.any(func(l: String) -> bool: return l.begins_with("음식 −")), "보고: 음식 −n인분")
	_check(t.book.people.all(func(p: Dictionary) -> bool: return int(p.satiety) >= 25), "다들 포만감 25↑로 하루를 마침")
	_check(t.residents == 14 and t.happiness >= 40, "행복(기분 평균) %d · 이주민이 저절로 안 옴 (사람은 갈림길 면접으로만, C-020 ⑥)" % t.happiness)
	t.food = 0
	t.logistics.remove("grain", t.logistics.stock("grain"))  # 시작 곡식 (C-130)도 치움
	report = t.advance_day()
	_check(t.hunger_days == 1 and report.any(func(l: String) -> bool: return l.contains("끼니를 걸렀습니다")), "음식 · 재료가 없음: 끼니를 거름")
	t.advance_day()
	t.advance_day()
	_check(t.book.people.all(func(p: Dictionary) -> bool: return p.satiety == 0), "사흘 굶으면 포만감 0")
	_check(t.book.mood_reasons(t.book.people[0]).any(func(r: Dictionary) -> bool: return r.text == "굶주림" and r.value == -15), "상태창 이유에 「굶주림 −15」")
	_check(t.residents < 16 + 2, "3일 연속 굶으면 영지민이 떠남 (%d)" % t.residents)
	var full := _flat()
	full.residents = 20
	full.food = 100
	full.advance_day()
	_check(full.residents == 20, "수용량(20)이 차면 더 안 옴")


## 농장 · 빵집 · 낚시터 · 좋아하는 음식 (buildings.md 2장, C-059 5 · 6장)
func _test_new_food() -> void:
	var t := _flat()
	_rich(t)
	var farm := _put_building(t, "farm", Vector2i(0, 0))
	var g: Dictionary = t.book.people[0]
	t.book.set_job(g, "food", farm.uid)
	t.food = 999
	var grain: int = t.logistics.stock("grain")
	t.work_until(t.minute + 6 * 60)
	_check(t.logistics.stock("grain") > grain, "농장: 칸 영지민이 곡식을 만들면 바로 자원에 (%d → %d)" % [grain, t.logistics.stock("grain")])
	# 빵집 (C-130): 식당과 같은 조리 고리. 밀가루 1 → 빵 3인분, 빵집 안 음식 보관
	var bakery := _put_building(t, "bakery", Vector2i(8, 0))
	t.book.set_job(t.book.people[1], "food", bakery.uid)
	t.logistics.put_item("flour", 2)
	t.work_until(t.minute + 3 * 60)
	var baked: int = int(t.kitchen.made.get("bread", 0))
	_check(t.logistics.stock("flour") == 0 and baked == 6 and not t.logistics.is_craft(bakery) and t.logistics.produce_res(bakery) == "", "빵집: 밀가루 1 → 빵 3 (빵집 안, 구운 빵 %d) · 가공 주문 아님" % baked)
	_check(t.kitchen.status_line(bakery) == "재료가 없어 쉼", "밀가루가 없으면 「재료가 없어 쉼」 (%s)" % t.kitchen.status_line(bakery))
	# 낚시터: 아무 데나 (C-059)
	var w := _flat()
	_rich(w)
	_check(w.place_block_reason("fishing_hut", Vector2i(4, 4)) == "", "낚시터: 물 없이 아무 데나")
	_check(w.logistics.produce_res(_put_building(w, "fishing_hut", Vector2i(0, 1))) == "fish", "낚시터 = 생선 (재료, C-024)")
	# 좋아하는 음식 (C-059 6장)
	var f := _flat()
	var hans: Dictionary = f.book.people[0]
	hans.favorite = "bread"
	hans.memories = []
	var bk := _put_building(f, "bakery", Vector2i(0, 0))
	f.kitchen.add_dish(int(bk.uid), "bread", 3)
	var src: Dictionary = f.kitchen.best_source(Vector2i(0, 10), hans)
	_check(not src.is_empty() and int(src.get("uid", -1)) == int(bk.uid), "빵을 좋아하면 빵집부터 (%s)" % [src])
	f.kitchen.eat(hans, src)
	_check(hans.memories.any(func(m: Dictionary) -> bool: return m.key == "favorite" and int(m.value) == f.rules.favorite_food_mood), "좋아하는 음식을 먹으면 기분 +%d" % f.rules.favorite_food_mood)
	_check(f.book.people.all(func(p: Dictionary) -> bool: return String(p.get("favorite", "")) in ["bread", "canteen"]), "영지민마다 좋아하는 음식 (빵 · 식당)")


func _test_edible() -> void:
	var t := _flat()
	var book: ResidentBook = t.book
	var hut := _built(t, "forager_hut", Vector2i(0, 0))
	_real_cellar(t)  # 과일 상한 (영주 집 기본, _built 뒤에)
	book.people.clear()  # _built가 채운 50명은 빼고 (먹어 버리지 않게)
	var p: Dictionary = book.add(book.make("migrant", "human", {"name": "과일꾼", "skills": {}}))
	p.fatigue = 0
	p.satiety = 100  # 이 사이에 먹지 않게
	_check(book.seat(p, hut.uid), "채집꾼 오두막에 1명")
	t.kitchen.dishes[0] = {"bread": 5}  # 영주 집 세바스의 빵 5인분
	t.logistics.stock_of["fruit"] = 0
	var food_before: int = t.food
	var edible_before: int = t.edible()
	t.work_until(t.minute + 90)  # 걸어가서 60분마다 과일 1 (C-196)
	_check(t.edible() > edible_before and t.edible() - edible_before <= 2 and t.food == food_before, "과일을 따면 식량(먹을 것)이 늘어남 · 음식 인분은 그대로 (%d → %d, 인분 %d → %d)" % [edible_before, t.edible(), food_before, t.food])
	_check(t.edible() == t.kitchen.total() + t.logistics.stock("fruit"), "식량 = 음식 인분 + 과일")
	# 과일만 있고 요리 0: 숫자 > 0, 영지민 수보다 넉넉하면 노랑 아님 (노랑과 같은 기준)
	for uid: int in t.kitchen.dishes.keys():
		t.kitchen.dishes[uid] = {}
	t.logistics.stock_of["fruit"] = 20
	_check(t.edible() == 20 and not t.food_short(), "과일 20 · 요리 0 · 영지민 1: 식량 20, 노랑 아님 (영지민 %d)" % book.people.size())
	t.logistics.stock_of["fruit"] = 0
	_check(t.edible() == 0 and t.food_short(), "다 비면 0 · 노랑")
	var cap: int = t.logistics.capacity("fruit")
	t.logistics.stock_of["fruit"] = cap
	p.satiety = 100
	t.work_until(t.minute + 41)
	_check(t.logistics.stock("fruit") == cap, "과일이 상한이면 오두막은 쉼 (%d / %d)" % [t.logistics.stock("fruit"), cap])


func _test_hours() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	t.rules.critical_per_efficiency = 0.0
	t.food = 99
	t.day = 0
	t.buildings.append({"uid": t.next_uid, "id": "sawmill", "pos": Vector2i(30, 2), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	var yard: Dictionary = t.buildings[-1]
	var hans: Dictionary = t.book.people[0]
	t.book.set_job(hans, "gather", yard.uid)
	hans.fatigue = 0
	var wood: int = t.wood  # 시작 창고 나무 40 (C-021: 제재소은 나무 → 판자)
	var plank: int = t.plank
	for i in 6:
		_work_hour(t)
	var half: int = t.plank - plank
	_check(t.hour == 6 and t.minute == 360 and half >= 3 and half <= 12 and t.wood < wood, "6시간 (12:00): 한스가 만든 판자를 창고로 날라 옴 (+%d, 나무 %d → %d)" % [half, wood, t.wood])
	_check(hans.fatigue == 18, "일하는 한스 6시간: 피로 +3 × 6 = 18 (실제 %d)" % hans.fatigue)
	var report: Array[String] = t.advance_day()
	var line: String = ""
	for l in report:
		if l.begins_with("제재소: 판자 +"):
			line = l
	_check(t.hour == 0 and t.day == 1, "18:00 보고: 남은 6시간을 빨리 감고 다음 날로")
	var made: int = int(line.get_slice("+", 1).get_slice(" ", 0))
	_check(made >= t.plank - plank and made >= 10, "보고 줄은 하루에 만든 판자 합 (%s, 창고에 들어온 판자 +%d)" % [line, t.plank - plank])
	_check(hans.fatigue == 48, "16시간 근무 (06:00~22:00): 피로 +48 (실제 %d)" % hans.fatigue)
	# 공사: 징세소 120분 (C-153) — 저장해도 진행이 남음
	_rich(t)
	t.book.set_job(t.book.people[1], "build")  # 그레타가 지음
	t.place("tax_office", Vector2i(24, 14))
	var house: Dictionary = t.buildings[-1]
	_deliver(t, false)
	var before: int = t.build_minutes_left(house)
	var guard: int = 0
	while t.logistics.crew_on(house.uid, false) == 0 and guard < 120:
		t.work_until(t.minute + 1)
		guard += 1
	t.work_until(t.minute + 4)
	var left: int = t.build_minutes_left(house)
	_check(before == 120 and left >= 115 and left <= 117, "공사: 건축 영지민이 붙어 4분 → 남은 시간 %d → %d분" % [before, left])
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.minute == t.minute and copy.build_minutes_left(copy.buildings[-1]) == left, "저장: 낮 시각 · 공사 진행")
	t.work_until(t.minute + 120)
	_check(house.days_left == 0, "120분이 차면 완공")
	# 06:00 정리는 하루 한 번 (화면이 들어오자마자 부름)
	var g := _open(TerritoryLogic.new(m, t.rules))
	g.day = 0
	var g_yard := _put_building(g, "lumber_yard", _spot(g, "lumber_yard"))
	g.book.set_job(g.book.people[0], "gather", g_yard.uid)
	g.book.people[0].shift = "day"
	g.wood = 0
	g.food = 99
	g.start_day()
	_check(g.day_started and g.start_day().is_empty(), "06:00 정리는 한 번만 (두 번째는 빈 배열)")
	# 낮 도중 저장 → 불러와도 채집·보고가 이어짐
	var wood0: int = g.wood
	for i in 6:
		_work_hour(g)
	var g2 := TerritoryLogic.from_dict(m, g.rules, JSON.parse_string(JSON.stringify(g.to_dict())))
	var gather_line: String = ""
	for l in g2.advance_day():
		if l.begins_with("벌목장"):
			gather_line = l
	var got: int = g2.wood - wood0
	_check(got >= 3 and gather_line.contains("나무 +%d" % got),
		"낮 도중 저장 → 불러오기: 벌목장 나무가 바로 자원에, 보고는 하루 합 (나무 +%d, %s)" % [got, gather_line])
	# 어제 이맘때와 비교: 다음 날 06:00은 어제 06:00, 3시간 뒤는 어제 09:00과
	g2.start_day()
	for i in 3:
		_work_hour(g2)
	var yesterday_9: int = int(g2.yesterday_snaps[3].wood)


func _test_shifts() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var shift_rules: TerritoryRules = _rules2()
	shift_rules.start_village = []  # 노숙 계산 그대로 (시작 움막은 _test_start)
	var t := _open(TerritoryLogic.new(m, shift_rules))
	_real_cellar(t)
	t.rules.critical_per_efficiency = 0.0
	t.food = 99
	t.day = 0  # 0일 낮부터 (아직 밤이 없었음)
	t.buildings.append({"uid": t.next_uid, "id": "sawmill", "pos": Vector2i(30, 2), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	var yard: Dictionary = t.buildings[-1]
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	t.book.set_job(hans, "gather", yard.uid)
	hans.shift = "night"
	hans.fatigue = 50
	t.wood = 0
	var wood: int = t.wood
	var report: Array[String] = t.advance_day()
	_check(t.wood == wood and not report.any(func(l: String) -> bool: return l.contains("제재소")), "밤 근무 한스: 낮엔 제재소 산출 없음 (멈춤 경고도 없음)")
	_check(hans.fatigue == 26, "밤 근무 한스는 06:00~14:00 낮잠 (집 없이 노숙 −3 × 8 → 피로 50 → 26, 실제 %d)" % hans.fatigue)
	t.wood = 20  # 밤 가공 원료 (C-021)
	wood = t.wood
	var plank0: int = t.plank
	var night: Array[String] = t.night_work()
	var made: int = t.plank - plank0
	_check(made >= 3 and t.wood == wood - made * 2 and night.any(func(l: String) -> bool: return l.begins_with("밤 근무 제재소: 판자 +")),
		"밤 근무: 제재소 가공 절반 × 효율 −10%% → 나무 2개씩 써서 판자 바로 (%d개, %s)" % [made, ", ".join(night)])
	_check(hans.fatigue == 50, "밤새 일함 (22:00~06:00): 피로 +3 × 8 → 50 (실제 %d)" % hans.fatigue)
	_check(t.night_work().is_empty(), "같은 밤은 한 번만")
	# 연속 근무: 낮 +48 · 밤 +24 → 다음 날 80에서 멈춤
	greta.shift = "both"
	greta.fatigue = 0
	t.advance_day()  # 이미 밤을 했으니 바로 낮
	_check(greta.fatigue == 48, "연속 근무 낮 (06:00~22:00): 피로 0 → 48 (실제 %d)" % greta.fatigue)
	t.night_work()
	_check(greta.fatigue == 72, "연속 근무 밤: 48 → 72 (실제 %d)" % greta.fatigue)
	t.advance_day()
	_check(greta.fatigue == 81 and t.book.efficiency(greta) == 0.0 and not t.book.works_in(greta, "day"), "피로 80↑: 일 안 함 (81에서 멈춤, 실제 %d)" % greta.fatigue)
	_check(t.book.mood_reasons(greta).any(func(r: Dictionary) -> bool: return r.text == "너무 지침" and r.value == -8), "피로 80↑: 기분 −8 「너무 지침」")
	t.night_work()
	_check(greta.fatigue == 57, "너무 지친 영지민은 밤 근무 대신 잠 (노숙 −3 × 8 → 57, 실제 %d)" % greta.fatigue)
	greta.fatigue = 60
	var tired_eff: float = t.book.efficiency(greta)
	greta.fatigue = 0
	_check(is_equal_approx(t.book.efficiency(greta) - tired_eff, 0.3), "피로 60↑ 녹초: 효율 −30%")
	greta.fatigue = 35
	_check(is_equal_approx(t.book.efficiency(greta) - tired_eff, 0.2), "피로 30↑ 지침: 효율 −10%")
	greta.fatigue = 0
	# 밤 근무로 피로 100 → 쓰러짐, 다음 날 오전 일 못 함
	greta.shift = "night"
	greta.fatigue = 79
	t.advance_day()
	greta.fatigue = 79  # 낮잠 회복은 빼고
	var down_lines: Array[String] = t.night_work()
	_check(greta.fatigue == 100 and int(greta.late_day) == t.day and not t.book.can_rest_work(greta, "day") and down_lines.any(func(l: String) -> bool: return l.contains("쓰러져")),
		"밤 근무로 피로 100: 쓰러져 다음 날 오전 일 못 함")
	greta.shift = "day"
	greta.fatigue = 0
	greta.late_day = -1
	# 밤 근무 일꾼: 짓는 건물 반나절씩
	_shop(t, Vector2i(1, 1))  # 건축 칸 (C-059)
	t.book.set_job(hans, "build")
	hans.fatigue = 0
	_rich(t)
	t.book.set_job(greta, "build")  # 낮에 짓는 사람이 있어야 주문할 수 있음
	t.place("tax_office", Vector2i(24, 14))
	var house: Dictionary = t.buildings[-1]
	t.slept_day = -1
	t.book.assign_jobs()
	t.slept_day = -1
	var lines: Array[String] = t.night_work()
	_check(house.days_left == 0 and lines.any(func(l: String) -> bool: return l.begins_with("밤사이 완공: ")), "밤 근무 건축 영지민: 밤새 현장 하나를 다 지음 (공사 10초 ≪ 8시간)")
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.by_id(hans.id).shift == "night" and copy.slept_day == t.slept_day, "저장: 근무·밤 처리한 날")


## C-014: 피의 목욕탕 (2단계, 영지에 1채) — 새벽 06:00에 쿨타임이 끝난 혈족만 알아서 목욕 → 기분 +10 (24시간), 쿨타임 24시간
## C-015: 배고픔 단계 — 인간은 포만감 30/10 + 식량 예고, 혈족은 오늘 먹음 / 피 모자람 / 어제 굶음
func _test_hunger_faces() -> void:
	var t := _flat()
	var p: Dictionary = t.book.people[0]
	t.food = 9999
	p.satiety = 75
	_check(t.hunger_stage(p) == 0, "포만감 75 · 식량 넉넉: 괜찮음")
	t.food = 0
	_check(t.hunger_stage(p) == 1 and WorkReport.hunger_tip(t, p).begins_with("배고픔"), "식량이 저녁 끼니에 모자람 → 배고픔 (%s)" % WorkReport.hunger_tip(t, p))
	t.food = 9999
	p.satiety = 20
	_check(t.hunger_stage(p) == 1, "포만감 20: 배고픔")
	p.satiety = 0
	_check(t.hunger_stage(p) == 2 and WorkReport.hunger_tip(t, p).begins_with("굶주림"), "포만감 0: 굶주림")
	_check(WorkReport.resident_warnings(t).hungry == 1 and WorkReport.resident_matches(t, p, "hungry"), "경고 묶음·목록 거르기: 굶주림 1")
	# 인간 동료: 급식소 규칙 그대로
	t.companions = {"hunter": {"kin": false}, "cook": {"kin": true}}
	t.hunger_days = 0
	_check(t.companion_hunger_stage("hunter") == 0, "인간 동료: 식량 넉넉하면 괜찮음")
	t.food = 0
	_check(t.companion_hunger_stage("hunter") == 1, "인간 동료: 식량 예고가 모자라면 배고픔")
	t.hunger_days = 1
	_check(t.companion_hunger_stage("hunter") == 2, "인간 동료: 어제 식량이 모자랐으면 굶주림")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	# 그림이 만들어지는지 (표정 3 × 인간/혈족, 아이콘)
	var ok: bool = true
	for s in 3:
		ok = ok and HungerFace.face(s).get_width() == 12
	ok = ok and HungerFace.icon(0) == null and HungerFace.icon(2).get_width() == 8


## C-032: 와인 9병 · 영주 굶주림 단계 · 참지 못한 밤
func _test_lord_hunger() -> void:
	var real: TerritoryRules = load("res://data/territory/rules.tres")
	_check(real.start_blood == 9, "시작 피(와인) 9: 하루 3 → 3일 18:00 마지막 3을 먹고 0")
	var t := _flat()
	t.blood = 0
	_check(t.hunger_pct() == 0 and t.next_hunger_pct() == 15, "안 굶은 날: 새벽 글 없음 · 해 질 녘 글 −15%")
	_check(t.lord_meal_result(false) == 15 and t.lord_hunger_days == 1, "1일째 굶음: 그 밤 −15%")
	_check(t.hunger_pct() == 15 and t.next_hunger_pct() == 30, "1일 굶은 뒤 글: 새벽 −15% · 해 질 녘 −30%")
	_check(t.lord_meal_result(false) == 30 and t.lord_thirsty(), "이틀 연속: −30% · 목마른 영주")
	_check(t.hunger_pct() == 30 and t.next_hunger_pct() == 45 and t.hunger_pct(9) == 45, "이틀 굶은 뒤 글: 새벽 −30% · 해 질 녘 −45% (그 뒤로도 −45%)")
	_check(t.lord_meal_result(true) == 0 and t.lord_hunger_days == 0, "먹으면 0일로")
	t.lord_hunger_days = 2
	t.minute = t.rules.hunger_event_minute
	var lines: Array[String] = []
	t._hunger_check(lines)
	_check(t.hunger_pending() and not lines.is_empty(), "사흘째 굶을 날 14:00: 「참지 못한 밤」 (%s)" % [lines])
	var sus: int = t.suspicion
	t.answer_hunger("resist")
	_check(t.suspicion == sus + 5 and t.lord_meal_result(false) == 45, "참는다: 의심 +5 · 그 밤 −45%")
	var b := _flat()
	b.blood = 0
	b.lord_hunger_days = 2
	b.minute = b.rules.hunger_event_minute
	b._hunger_check(lines)
	var victim: Dictionary = b.book.by_id(int(b.hunger_event.person))
	var fat: int = int(victim.fatigue)
	b.answer_hunger("bite")
	_check(b.blood == 10 and b.suspicion == _up(b, 20) and int(victim.fatigue) == mini(fat + 40, 100) and victim.memories.any(func(m: Dictionary) -> bool: return m.text == "영주님이…" and m.value == -15),
		"문다: 피 +10 · 의심 +20 · 그 사람 피로 +40 · 기분 −15 「영주님이…」")
	_check(not b.hunger_pending() and b.answer_hunger("bite") == "", "하루 한 번")
	var copy := TerritoryLogic.from_dict(b.map, b.rules, JSON.parse_string(JSON.stringify(b.to_dict())))
	_check(copy.lord_hunger_days == 2 and String(copy.hunger_event.choice) == "bite", "저장: 굶은 날 · 오늘 사건")


## 1~3일 할 일 (day-play.md 9-2, C-020)을 실제 자원 · 운반으로 다 끝낼 수 있나 (본 분지, 성 지하 창고 40칸)
func _test_early_days() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var r: TerritoryRules = _rules2()
	var real: TerritoryRules = load("res://data/territory/rules.tres")
	r.start_gold = real.start_gold  # 게임 시작 자원 그대로 (C-023: 금화 40 · 나무 35 · 돌 20)
	r.start_wood = real.start_wood
	r.start_stone = real.start_stone
	var t := _open(TerritoryLogic.new(m, r))
	t.rng.seed = 7
	t.day = 1
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	t.book.set_job(greta, "build")  # 그레타가 건축공
	# 1일: 첫 결정 벌목장 (한스 채집 칸) · 움막 2채 · 식당 + 주인
	_check(t.place("lumber_yard", _spot(t, "lumber_yard")), "1일: 벌목장 주문 (나무 · 돌을 바로 냄)")
	var yard: Dictionary = t.buildings[-1]
	t.book.set_job(hans, "gather", yard.uid)
	_check(t.builders() == 1 and t.book.sent_to(yard.uid) == [hans], "한스를 채집 칸에 보내면 건축공 1 (그레타) · 한스는 벌목장이 서면 앉음")
	var took: int = 0
	while yard.days_left > 0 and took < 6:
		_work_hour(t)
		took += 1
	_check(yard.days_left == 0 and hans.job == "gather" and hans.work == yard.uid, "그레타 혼자 공사 → %d시간 만에 완공, 한스가 채집 칸에" % took)
	_check(t.place("hovel", _spot(t, "hovel")) and t.place("hovel", _spot(t, "hovel")), "1일: 움막 2채 (C-038)")
	t.wood += maxi(35 - t.available("wood"), 0)  # 나무 칸 철거 몫 (철거 자체는 _test_clear)
	_check(t.place("canteen", _spot(t, "canteen")), "1일: 식당 (돌 %d · 나무 %d)" % [t.available("stone"), t.available("wood")])
	var hall: Dictionary = t.buildings[-1]
	t.residents = 4  # 1일 면접 (⑥ 전까지는 직접)
	t.book.set_job(t.book.people[2], "owner", hall.uid)
	_hours(t, 6)
	t.advance_day()
	# 2일: 집 2채 더 (움막 2) · 채석장 · 우물
	t.residents = 6
	t.start_day()
	t.wood += 30  # 나무 칸 철거 몫
	_check(t.place("hovel", _spot(t, "hovel")) and t.place("hovel", _spot(t, "hovel")), "2일: 움막 2채 (나무 %d)" % t.available("wood"))
	_check(t.place("quarry", _spot(t, "quarry")) and t.place("farm", _spot(t, "farm")), "2일: 채석장 · 농장 (C-059, 돌 %d)" % t.available("stone"))
	t.advance_day()
	# 3일: 판자 10 · 벽돌 5 (C-021) · 공동 숙소 · 식단 2종 (사냥꾼 오두막 → 고기). 돌이 모자라면 바위 개간
	t.residents = 8
	t.start_day()
	t.wood += 30  # 나무 칸 철거 몫
	t.stone = maxi(t.stone, 6)  # 돌 칸 철거 몫 (철거 자체는 _test_clear)
	_check(t.place("dormitory", _spot(t, "dormitory")), "3일: 공동 숙소 (나무 %d 판자 %d 돌 %d)" % [t.available("wood"), t.available("plank"), t.available("stone")])
	t.wood += 10  # 나무 칸 철거 몫
	t.wood += 15
	_check(t.place("hunting_lodge", _spot(t, "hunting_lodge")), "3일: 사냥막")
	_deliver(t)
	var lodge: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "hunting_lodge")[0]
	t.book.set_job(t.book.people[-2], "food", lodge.uid)
	_hours(t, 4)
	t.plank = maxi(t.plank, 10)  # 가공 자체는 _test_lumber · _test_hours에서
	t.kitchen.made_ever["porridge"] = true  # 조리 자체는 _test_kitchen에서 (C-024: 3일 「음식 2가지 이상 만들기」)
	t.kitchen.made_ever["roast"] = true
	t.brick = maxi(t.brick, 5)


# ── C-011 뱀파이어 건물 ───────────────────────────────


## C-027: 1일 첫 텃밭 4시간 · 10:00 「지붕」 · 14:00 늦은 지원자 · 처음 빈 땅
func _test_first_minutes() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	_rich(t)
	t.food = 999
	var grain: int = t.logistics.stock("grain")
	t.place("farm", Vector2i(0, 0))
	_deliver(t)
	_check(t.logistics.stock("grain") == grain, "1일 첫 농장 완공: 곡식 자루 없음 (C-130: 시작 곡식으로)")
	var grain2: int = t.logistics.stock("grain")
	t.place("farm", Vector2i(8, 0))
	_deliver(t)
	_check(t.logistics.stock("grain") == grain2, "두 번째 농장은 곡식 없음")
	# 10:00 노숙자 「지붕」 (_flat은 집이 없어 모두 노숙)
	var lines: Array[String] = t.work_until(t.rules.roof_minute + 10)
	_check(t.roof_wish > 0 and lines.any(func(l: String) -> bool: return l.contains("지붕 밑에서 자고 싶어요")), "10:00 노숙자 한 명이 「지붕 밑에서 자고 싶어요」")
	var who: Dictionary = t.book.by_id(t.roof_wish)
	var hut := _put_building(t, "hovel", Vector2i(16, 0))
	t.book.set_home(who, hut.uid)
	t.work_until(t.minute + 20)
	_check(t.roof_wish == -1 and who.memories.any(func(m: Dictionary) -> bool: return m.text == "지붕이 생김" and m.value == t.rules.roof_mood), "집이 생기면 「고맙습니다」 · 기분 +5 「지붕이 생김」")
	# 14:00 늦은 지원자: 어른이 더 많은 성별의 반대 · 벌목 솜씨
	var men: int = t.book.people.filter(func(p: Dictionary) -> bool: return p.gender == "m").size()
	t.work_until(t.rules.late_applicant_minute + 10)
	var late: Dictionary = t.gate.applicants[-1] if not t.gate.applicants.is_empty() else {}
	_check(t.late_done and not late.is_empty() and late.person.gender == ("f" if men * 2 > t.book.people.size() else "m") and late.person.skills.has("wood"),
		"14:00 늦게 도착한 지원자 (성별 %s · 벌목 솜씨)" % [late.get("person", {}).get("gender", "?")])
	# 처음 빈 땅: 세바스 한 줄
	t.map.rows[10] = "F" + t.map.rows[10].substr(1)
	ClearWork.clear_cell_now(t, Vector2i(0, 10))
	var got: Array[String] = t.take_events()
	_check(t.first_clear_done and got.any(func(l: String) -> bool: return l.contains("땅이 생겼습니다")), "처음 빈 땅 → 「땅이 생겼습니다」 (반짝임 없음, C-250)")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.late_done and copy.first_clear_done and copy.roof_wish == -1, "저장: 1일 장면 끝난 표시")


func _test_day_flow() -> void:
	var run := _field_run()
	var mate: String = run.add_hunter(2, "archer", "하겐", "h_bram")  # 피로는 싸우는 동료만 (관리인은 없음)
	run.fatigue[mate] = 45
	run.rest_night()
	_check(run.night_done and int(run.fatigue.get(mate, -1)) == 0 and run.spoils.picks_left == 0, "쉬기: 밤 끝, 피로 0, 귀환 보상 없음")
	_check(run.dawn_pending and run.last_night.rested, "쉬기 뒤 새벽 소식 대기")
	var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	var loaded := RunState.from_dict(run.plan, d)
	_check(loaded.dawn_pending and loaded.night_done and loaded.last_night.get("rested", false), "저장: 새벽 소식·쉬기 상태")
	var day: int = run.current_day()
	run.leave_territory()
	_check(run.current_day() == day + 1 and not run.night_done, "쉬어도 하루가 지나 다음 밤으로")
	var field: NightMapLogic = run.make_night_map()
	field.loot = {"gold": 10}
	run.end_night_map(field)
	_check(run.last_night.gained.get("gold", 0) == 10 and not run.last_night.rested and run.dawn_pending, "귀환: 어젯밤 얻은 것 기록")


func _test_todos() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	var list: TodoList = load(TerritoryLogic.TODO_PATH)
	_check(not "todos" in list and not "goals" in list and not list.tutorial.is_empty(), "1~5일 날마다 할 일 · 그날 목표 줄 없음 (C-141), 0일 안내만")
	_check(not t.has_method("todos_today") and not t.has_method("goal_today"), "할 일 · 목표 함수 없음 (C-141)")
	# 처음 3일 잠금 (C-020): 필드 런 새 게임만. 건물은 날짜로 안 잠김 (C-148 열림 사슬)
	var lock := _open(TerritoryLogic.new(m, t.rules))
	lock.first_days = true
	lock.day = 1
	_rich(lock)
	_check(lock.place_block_reason("tax_office", Vector2i(26, 14)) == "" and lock.place_block_reason("farm", _spot(lock, "farm")) == "",
		"1~3일: 열린 건물은 날짜와 상관없이 지을 수 있음 (C-148)")
	_check(lock.feature_lock() != "", "1~3일: 밤 근무 · 지침 잠김")
	lock.day = 4
	_check(lock.build_lock("smithy") == "" and lock.feature_lock() == "", "4일: 기능 잠금이 풀림")
