extends "res://tests/support/town_test.gd"
## 집 · 잠자리 · 산책 · 돌봄


func _tests() -> void:
	_run("C-005: 집 직접 배정 · 기분 미리보기", _test_home_pref)
	_run("C-287: 사는 사람 바꾸기 (맞바꿈 · 노숙 · 모험가 · ♥)", _test_swap_home)
	_run("집마다 맞는 영지민 (혼자가 편함 · 둘만의 집 · 들어가는 순서)", _test_home_fit)
	_run("C-197: 일 없는 영지민의 산책", _test_stroll)
	_run("C-213: 손님 자리 (식당 · 선술집 · 치료소 · 병원) · 줄 서기", _test_guest_seats)
	_run("영지민: 사혈 정책·빼기·우선", _test_donation)
	_run("C-069: 치료소 사혈 치료 · 빈혈 치료", _test_clinic)
	_run("병원이 따로 있던 옛 저장 → 치료소 하나로", _test_old_hospital)
	_run("C-044: 복지 · 장식 · 기념물", _test_welfare)
	_run("피로", _test_fatigue)
	_run("C-160: 저울과 게임 연결 (늦은 근무 · 자발적 일손 · 공사 거들기 · 저장)", _test_scale_links)
	_run("C-242: 이어하기 = 끝낸 자리 그대로 (사람 자리 · 하던 일 저장)", _test_resume_spots)


func _test_home_pref() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	t.residents = 3  # 오두막 2채 = 정원 4 → 빈자리 하나
	_plain(t)
	_rich(t)
	_house_at(t, true)  # 성 가까이 (C-038: 폐허 수리 대신 새로)
	_house_at(t, false)
	_deliver(t)
	var houses: Array[Dictionary] = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "house")
	var near: int = houses[0].uid
	var far: int = houses[1].uid
	var p: Dictionary = t.book.people[0]
	var preview: Dictionary = t.book.home_mood_preview(p, far)
	_check(preview.has("mood") and preview.reasons is Array, "미리보기: 기분·공포 변화와 이유 (%s)" % [preview])
	_check(t.book.set_home(p, far) and p.home == far and p.home_pref == far, "집 직접 고르기")
	t.book.assign_homes()
	t.advance_day()
	_check(p.home == far, "새벽 자동 배정이 직접 고른 집을 덮어쓰지 않음")
	var q: Dictionary = t.book.people[1]
	_check(t.book.set_home(q, 0) and q.home == 0 and q.home_pref == -1, "내보내기 → 집 없음 (노숙)")
	t.book.assign_homes()
	_check(q.home == 0, "내보낸 영지민은 빈 집이 있어도 노숙 그대로")
	_check(t.book.place_text(near) != "", "자리 효과 한 줄: %s" % t.book.place_text(near))
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(copy.book.by_id(p.id).home_pref == far, "저장: 직접 고른 집")
	t.demolish(far)
	t.book.assign_homes()
	_check(p.home_pref == 0 and p.home != far, "고른 집이 없어지면 다시 자동")


func _test_swap_home() -> void:
	var t := _flat()
	t.residents = 5
	_plain(t)
	var one := _put_building(t, "house", Vector2i(0, 0))  # 오두막 = 2명
	var two := _put_building(t, "house", Vector2i(8, 0))
	var book: ResidentBook = t.book
	var a: Dictionary = book.people[0]
	var b: Dictionary = book.people[1]
	var c: Dictionary = book.people[2]
	var d: Dictionary = book.people[3]
	var e: Dictionary = book.people[4]
	var settle := func(homes: Array) -> void:
		for i in 5:
			book.people[i].home = int(homes[i])
			book.people[i].home_pref = 0
	settle.call([one.uid, one.uid, two.uid, two.uid, 0])
	_check(t.home_beds(one) == 2 and book.living_in(one.uid) == 2, "준비: 꽉 찬 오두막 둘 · 노숙 하나")
	var look: Dictionary = book.swap_home_preview(a, c, one.uid)
	_check(look.has("old_mood") and int(a.home) == one.uid and int(c.home) == two.uid, "미리 보기 뒤 두 사람의 집 그대로")
	_check(book.swap_home(a, c, one) and int(c.home) == one.uid and int(a.home) == two.uid and book.homeless().size() == 1 and int(a.home_pref) == two.uid, "집 있는 사람 → 둘이 맞바뀜 · 노숙 수 그대로")
	_check(not book.swap_home(a, d, one) and not book.swap_home(c, b, one) and int(a.home) == two.uid and int(d.home) == two.uid, "이 집에 안 사는 사람 · 이미 이 집 사람은 못 바꿈")
	settle.call([one.uid, one.uid, two.uid, two.uid, 0])
	_check(book.swap_home(a, e, one) and int(e.home) == one.uid and int(a.home) == 0 and int(a.home_pref) == 0, "노숙하는 사람 + 빈자리 없음 → 살던 사람이 노숙 (「내보내기」로는 안 침)")
	settle.call([one.uid, one.uid, two.uid, 0, 0])
	d.home_pref = -1  # 오늘 내보낸 사람: 자동으로 빈자리를 안 채움
	d.out_day = t.day
	_check(book.swap_home(a, e, one) and int(e.home) == one.uid and int(a.home) == two.uid, "다른 집에 빈자리가 있으면 살던 사람은 거기로")
	# 모험가 자리
	settle.call([one.uid, 0, two.uid, two.uid, 0])
	b.home_pref = -1
	b.out_day = t.day
	e.home_pref = -1
	e.out_day = t.day
	var h: Dictionary = {"id": "h1", "name": "가렛", "star": 2, "home": one.uid}
	t.hunters = [h] as Array[Dictionary]
	_check(int(book.swap_home_preview(h, c, one.uid).old_mood) == 0 and book.swap_home(h, c, one) and int(c.home) == one.uid and int(h.home) == two.uid, "모험가와 영지민도 맞바뀜")
	_check(book.swap_home(h, b, two) and int(b.home) == two.uid and int(h.home) == 0, "노숙하는 영지민이 오면 모험가는 빈자리 없이 노숙")
	t.hunters = [] as Array[Dictionary]
	# 서로 좋아하는 둘
	settle.call([one.uid, one.uid, two.uid, two.uid, 0])
	t.life.crushes = []
	t.life.couples = [[int(a.id), int(c.id)]]
	var with_a: String = "둘만의 집"
	_check((book.home_mood_preview(c, one.uid).reasons as Array).any(func(r: String) -> bool: return r.begins_with(with_a)) and not (book.swap_home_preview(a, c, one.uid).reasons as Array).any(func(r: String) -> bool: return r.begins_with(with_a)), "빈자리로 가면 「둘만의 집」, 그 사람과 바꾸면 없음")
	_check((book.swap_home_preview(b, c, one.uid).reasons as Array).any(func(r: String) -> bool: return r.begins_with(with_a)), "같은 집의 다른 사람과 바꾸면 「둘만의 집」")
	t.life.crushes = t.life.couples
	t.life.couples = []
	_check(book.swap_home(a, c, one) and t.life.couples.is_empty() and t.life.crushes.size() == 1, "좋아하는 둘을 맞바꿔도 연인이 안 됨")
	t.life.crushes = []


## 집마다 맞는 사람: 혼자가 편한 사람 = 움막 · 연인 · 부부 = 오두막 · 여관은 덤 없음
func _test_home_fit() -> void:
	var t := _flat()
	var book: ResidentBook = t.book
	book.people.clear()
	var solo: Array[Dictionary] = []
	var rest: Array[Dictionary] = []
	for i in 200:
		var p: Dictionary = book.make("migrant", "human", {"gender": "m" if i % 2 == 0 else "f", "skills": {"wood": 1}})
		(solo if book.solo_nature(p) else rest).append(p)
	_check(solo.size() >= 50 and solo.size() <= 70 and book.solo_nature(book.make("native", "human", {"name": "토빈"})) and not book.solo_nature({"id": "h1"}), "열에 셋은 혼자가 편함 (200명 중 %d) · 토빈은 늘 · 동료는 없음" % solo.size())
	var has := func(who: Dictionary, text: String) -> int:
		for x: Dictionary in book.place_reasons(who):
			if x.text == text:
				return int(x.value)
		return 0
	var hut := _put_building(t, "hovel", Vector2i(0, 0))
	var house := _put_building(t, "house", Vector2i(8, 0))
	var inn := _put_building(t, "dormitory", Vector2i(0, 8))
	var one: Dictionary = solo[0]
	var man: Dictionary = rest.filter(func(p: Dictionary) -> bool: return p.gender == "m")[0]
	var woman: Dictionary = rest.filter(func(p: Dictionary) -> bool: return p.gender == "f")[0]
	book.people.assign([one, man, woman])
	one.home = hut.uid
	_check(has.call(one, "혼자 사는 집") == 20 and book.mood_reasons(one).any(func(x: Dictionary) -> bool: return x.text == "혼자 사는 집"), "움막에 혼자 → 「혼자 사는 집 +20」")
	_check(has.call(one, "움막") == -3, "혼자가 편해도 「움막 −3」은 따로 붙음")
	man.home = hut.uid
	_check(has.call(man, "움막") == -3 and has.call(one, "움막") == -3, "누구든 움막에 살면 −3")
	var man_skills: Dictionary = man.skills
	man.skills = {"cook": 3}
	_check(has.call(man, "★3에겐 초라한 집") == -5 and has.call(man, "움막") == 0, "★3은 「초라한 집 −5」 한 줄만")
	man.skills = man_skills
	hut.level = 2
	_check(has.call(man, "움막") == 0 and has.call(man, "판자집") == 3, "판자집이 되면 −3이 사라지고 +3")
	hut.level = 1
	_check("".join(TerritoryLogic.building_data("hovel").tooltip).contains("기분 −3"), "움막 건설 툴팁에 「기분 −3」")
	_check(has.call(man, "혼자 사는 집") == 0 and has.call(one, "혼자 사는 집") == 0, "취향이 없으면 없음 · 둘이 살면 사라짐")
	one.home = inn.uid
	_check(has.call(one, "혼자 사는 집") == 0 and has.call(one, "여관") == -8, "여관은 혼자 있어도 없음")
	one.home = house.uid
	t.hunters = [{"id": "h1", "name": "가렛", "star": 2, "home": 0}] as Array[Dictionary]
	_check(has.call(one, "혼자 사는 집") == 20, "오두막에 혼자 살아도 받음")
	t.hunters[0].home = house.uid
	_check(has.call(one, "혼자 사는 집") == 0, "동료가 같이 살면 혼자가 아님")
	t.hunters = [] as Array[Dictionary]
	hut.level = 2
	one.home = hut.uid
	man.home = 0
	one.skills = {"cook": 3}
	man.skills = {"cook": 3}
	_check(has.call(one, "★3에겐 초라한 집") == 0, "혼자가 편한 ★3은 판자집도 괜찮음")
	one.home = 0
	man.home = hut.uid
	_check(has.call(man, "★3에겐 초라한 집") == -5, "다른 ★3은 −5 그대로")
	# 연인 · 부부
	t.life.couples = [[int(man.id), int(woman.id)]]
	man.home = house.uid
	woman.home = house.uid
	_check(has.call(man, "둘만의 집") == 20 and has.call(woman, "둘만의 집") == 20, "연인이 오두막에 → 둘 다 +20")
	man.home = inn.uid
	woman.home = inn.uid
	_check(has.call(man, "둘만의 집") == 0, "여관에 같이 살면 더해지는 기분 없음")
	t.life.couples = [[int(one.id), int(woman.id)]]
	_check(not book.likes_alone(one) and book.solo_nature(one), "연인이 되면 혼자 취향 대신 둘의 규칙")
	t.life.couples = []
	_check(book.likes_alone(one), "짝이 떠나면 원래 취향으로")
	# 자동 입주: 피로와 상관없이 맞는 사람 먼저, 맞는 사람이 없어도 빈자리는 참
	t.buildings.clear()
	for p: Dictionary in book.people:
		p.home = 0
		p.home_pref = 0
		p.fatigue = 90
	one.fatigue = 0
	hut = _put_building(t, "hovel", Vector2i(0, 0))
	book.assign_homes()
	_check(int(one.home) == int(hut.uid), "움막은 혼자가 편한 사람 먼저")
	one.home = 0
	man.fatigue = 0
	woman.fatigue = 0
	one.fatigue = 90
	t.life.crushes = [[int(man.id), int(woman.id)]]
	t.buildings.clear()
	house = _put_building(t, "house", Vector2i(8, 0))
	book.assign_homes()
	_check(int(man.home) == int(house.uid) and int(woman.home) == int(house.uid) and int(one.home) == 0, "오두막은 ♥인 둘 먼저")
	t.life.crushes = []
	t.buildings.clear()
	inn = _put_building(t, "dormitory", Vector2i(0, 8))
	hut = _put_building(t, "hovel", Vector2i(0, 0))
	for p: Dictionary in book.people:
		p.home = 0
	book.assign_homes()
	_check(int(man.home) == int(inn.uid) and int(woman.home) == int(inn.uid) and int(one.home) == int(hut.uid), "여관은 나머지 먼저, 혼자가 편한 사람은 비어 있는 움막")
	t.buildings.clear()
	hut = _put_building(t, "hovel", Vector2i(0, 0))
	book.people.assign([man])
	man.home = 0
	book.assign_homes()
	_check(int(man.home) == int(hut.uid), "맞는 사람이 없어도 빈자리는 참")


## 일 없는 영지민의 산책 (C-197)
func _test_stroll() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	t.residents = 3
	var yard := _hut(t, "lumber_yard", Vector2i(8, 8))
	var p: Dictionary = t.book.people[0]
	for q in t.book.people:
		q.fatigue = 0
		t.book.unseat(q)
	var seen: Dictionary = {}
	for i in 240:
		t.logistics.tick()
		seen[t.logistics.agents["p:%d" % int(p.id)].cell] = true
	var a: Dictionary = t.logistics.agents["p:%d" % int(p.id)]
	_check(a.kind == "stroll" and seen.size() >= 10 and t.idle_people().has(p), "일 없는 영지민은 마을을 돌아다님 (4시간에 %d칸)" % seen.size())
	_check(seen.keys().all(func(c: Vector2i) -> bool: return t.logistics.walkable(c)), "건물 · 나무를 뚫지 않음")
	p.satiety = 0
	for i in 120:
		t.logistics.tick()
		if int(p.satiety) > 0:
			break
	_check(int(p.satiety) > 0, "산책 중에도 배고프면 걸어가서 먹음")
	for i in 5:
		t.logistics.tick()
	var here: Vector2i = a.cell
	t.book.seat(p, int(yard.uid))
	t.logistics._sync_agents()
	_check(t.logistics.agents["p:%d" % int(p.id)].kind == "seat" and t.logistics.agents["p:%d" % int(p.id)].cell == here, "일을 맡기면 서 있던 자리에서 일하러")
	t.logistics.end_day()
	for i in 200:
		t.logistics.walk_tick()
	_check(t.logistics.agents.is_empty(), "근무가 끝나면 모두 집으로")


## 손님 자리 (C-213): 자리만큼만 앉고, 차면 온 순서대로 기다렸다가 앉음. 레벨이 오르면 자리가 늘어남
func _test_guest_seats() -> void:
	var t := _flat()
	_rich(t)
	t.rules = t.rules.duplicate(true)  # 다른 테스트와 같이 쓰는 규칙은 그대로
	t.rules.guest_seats["canteen"] = [2, 4, 6]
	while t.book.people.size() < 8:
		t.book.add(t.book.make("native"))
	var hall: Dictionary = _hut(t, "canteen", Vector2i(4, 28))
	var uid: int = int(hall.uid)
	t.kitchen.dishes.clear()
	t.kitchen.add_dish(uid, "porridge", 50)
	for p in t.book.people:
		t.book.unseat(p)
		p.fatigue = 0
		p.memories = []
		p.favorite = "canteen"
		p.satiety = 10
	_check(t.guest_seats_of(hall) == 2 and t.guest_seats("canteen", 3) == 6 and t.guest_seats("bakery", 1) == 0, "자리 수는 레벨별 · 표에 없는 건물은 제한 없음")
	var most: int = 0
	var line: int = 0
	var order: Array[int] = []
	var sat: Array[int] = []
	for i in 240:
		t.logistics.tick()
		most = maxi(most, t.logistics.guests_seated(uid))
		line = maxi(line, t.logistics.guests_waiting(uid))
		var here: Array = t.logistics.agents.values().filter(func(a: Dictionary) -> bool: return a.task.has("ticket"))
		here.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.task.ticket) < int(b.task.ticket))
		for a: Dictionary in here:
			if not order.has(int(a.task.ticket)):
				order.append(int(a.task.ticket))
			if a.task.stage == "eat" and not sat.has(int(a.task.ticket)):
				sat.append(int(a.task.ticket))
	_check(most == 2 and line >= 3, "2자리: 한 번에 2명까지만 앉고 나머지는 기다림 (앉음 %d · 줄 %d)" % [most, line])
	_check(sat == order, "온 순서대로 앉음 (%s)" % [sat])
	_check(t.kitchen.eaten >= 8 and t.book.people.all(func(p: Dictionary) -> bool: return int(p.satiety) > 10), "기다린 사람도 모두 먹음 (%d끼)" % t.kitchen.eaten)
	# 레벨이 오르면 동시에 더 앉음
	hall.level = 2
	for p in t.book.people:
		p.satiety = 10
	most = 0
	for i in 60:
		t.logistics.tick()
		most = maxi(most, t.logistics.guests_seated(uid))
	_check(most == 4, "2레벨 식당은 4명이 같이 앉음 (%d)" % most)
	# 기다리는 사이 음식이 떨어지면 줄이 풀림
	hall.level = 1
	for a: Dictionary in t.logistics.agents.values():
		t.logistics._clear_task(a)
	for p in t.book.people:
		p.satiety = 10
	for i in 60:
		t.logistics.tick()
		if t.logistics.guests_waiting(uid) > 0:
			break
	_check(t.logistics.guests_waiting(uid) > 0 and WorkReport.guest_text(t, hall).contains("기다림"), "줄 선 사람 수 표시 (%s)" % WorkReport.guest_text(t, hall))
	t.kitchen.dishes.clear()
	t.logistics.tick()
	_check(t.logistics.guests_waiting(uid) == 0, "음식이 떨어지면 줄이 풀림")
	# 지도에 없는 사람 (쉬는 근무)도 자리가 있어야 먹음
	t.logistics.agents.clear()
	t.kitchen.add_dish(uid, "porridge", 50)
	t.kitchen.eaten = 0
	for p in t.book.people:
		p.satiety = 10
	t.kitchen.feed_idle()
	_check(t.kitchen.eaten == 2 and t.logistics.guests_seated(uid) == 2, "feed_idle도 자리만큼만 (%d명)" % t.kitchen.eaten)
	# 식당이 둘이면 덜 붐비는 곳으로
	var hall2: Dictionary = _hut(t, "canteen", Vector2i(28, 28))
	t.kitchen.add_dish(int(hall2.uid), "porridge", 50)
	t.logistics._rebuild()
	var src: Dictionary = t.kitchen.best_source(t.logistics.door(uid), t.book.people[7])
	_check(int(src.uid) == int(hall2.uid), "앞 식당이 차 있으면 빈 식당으로")
	# 퇴근길: 치료소 1자리 · 선술집 4자리에 줄 서기
	var v := _flat()
	_rich(v)
	v.food = 999
	while v.book.people.size() < 14:
		v.book.add(v.book.make("native"))
	var clinic: Dictionary = _put_building(v, "herb_hut", Vector2i(2, 28))
	var bar: Dictionary = _put_building(v, "tavern", Vector2i(28, 28))
	for p in v.book.people:
		v.book.unseat(p)
		p.blood_vol = 100
		p.donated_today = false
		p.memories = []
	v.book.seat(v.book.people[0], int(clinic.uid))
	v.book.seat(v.book.people[1], int(bar.uid))
	_check(EveningVisits.tavern_quota(v, bar) == 12 and EveningVisits.clinic_quota(v, clinic) == 3, "선술집 1레벨 저녁 손님 = 4자리 × 3")
	v.logistics.start_visits(EveningVisits.visit_plan(v))
	var top: Dictionary = {"clinic": 0, "bar": 0, "wait": 0}
	for i in 400:
		v.logistics.walk_tick()
		top.clinic = maxi(top.clinic, v.logistics.guests_seated(int(clinic.uid)))
		top.bar = maxi(top.bar, v.logistics.guests_seated(int(bar.uid)))
		top.wait = maxi(top.wait, v.logistics.guests_waiting(int(bar.uid)))
	_check(top.clinic == 1 and top.bar == 4 and top.wait >= 2, "치료소 1명 · 선술집 4명까지 앉고 줄 섬 (%s)" % [top])
	var seat_of := func(id: String, lv: int) -> String:
		for r: Dictionary in BuildingLevels.level_rows(v, {"id": id, "level": lv}, lv):
			if r.key == "seats":
				return "%s %s" % [r.name, r.value]
		return ""
	_check(seat_of.call("canteen", 2) == "식탁 자리 10" and seat_of.call("herb_hut", 3) == "진료 자리 4", "건물 창 단계 줄에 자리 수 (C-255 level_rows)")


func _test_donation() -> void:
	var t := _flat()
	t.residents = 10
	_plain(t)
	var book: ResidentBook = t.book
	book.people[0].donate = "priority"
	book.people[0].blood_vol = 55
	book.people[1].donate = "exclude"
	book.people[2].taste = "rare"
	book.policy = "light"
	for i in range(3, 10):
		book.people[i].blood_vol = 70
	var result: Dictionary = book.donate(5)
	_check(book.people[0].donations == 1, "「우선」 영지민은 기준 아래여도 먼저")
	_check(book.people[1].donations == 0, "「빼기」 영지민은 안 뽑음")
	_check(result.count == 2 and book.people[2].donations == 1, "가볍게 (혈액량 80↑): 70인 영지민은 안 뽑음 → 2명")
	_check(result.blood == 2 or result.blood == 3, "피 = 1 × 피 맛(귀한 피 1.5) … (%d)" % result.blood)
	book.policy = "squeeze"
	book.donate(5)
	_check(book.people[3].donations == 1, "짜내기 (40↑): 70인 영지민도 뽑음")
	var ward: Dictionary = _put_building(t, "herb_hut", Vector2i(2, 28))
	ward.level = 2
	for q in book.people:
		q.blood_vol = 70
		q.donated_today = false
	book.seat(book.people[0], int(ward.uid))  # 빈혈이면 일을 못 하니 피를 채운 뒤에
	var sq0: int = t.rule_scale
	var sus0: int = t.suspicion
	var hard_lines: Array[String] = []
	EveningVisits.checkups(t, hard_lines)
	_check(t.checkups_today == 0, "짜내기 방침이면 「가볍게」 사혈은 없음")
	EveningVisits.hard_bleeding(t, ward, false, hard_lines)
	_check(t.checkups_today == 6 and t.suspicion == sus0 + t.secret.gain_of(6 * t.rules.suspicion_donation) and hard_lines[0].begins_with("병원: 영지민 6명"), "병원 짜내기: 6명 · 한 명마다 의심 + (%s)" % [hard_lines])
	_check(t.rule_scale == sq0 - t.rules.scale_squeeze_day, "짜내기로 뽑은 날 저울 −%d (C-157)" % t.rules.scale_squeeze_day)
	var worshipper: Dictionary = book.people[9]
	worshipper.traits = ["worshipper"]
	worshipper.blood_vol = 100
	book.donate(10)
	_check(worshipper.memories.any(func(m: Dictionary) -> bool: return m.key == "worship_donated" and m.value > 0), "뱀파이어 숭배자는 사혈을 받으면 기분 +")
	var p: Dictionary = book.people[4]
	p.blood_vol = 20
	_check(book.efficiency(p) == 0.0 and book.mood_reasons(p).any(func(r: Dictionary) -> bool: return r.text == "심한 빈혈"), "혈액량 25↓ 심한 빈혈: 일 못 함, 기분 −12")


## C-044: 건설 칩 · 장식 겹침 +6 · 영주의 동상 · 약초방 · 목욕탕 · 선술집
func _test_clinic() -> void:
	_check(TerritoryLogic.building_data("herb_hut").display_name == "치료소" and TerritoryLogic.building_data("herb_hut").max_level == 3, "약초방 → 치료소 (id herb_hut 그대로 · 최대 3레벨)")
	var t := _flat()
	_rich(t)
	for i in 6:
		t.book.add(t.book.make("native"))
	var clinic: Dictionary = _put_building(t, "herb_hut", Vector2i(2, 28))
	for p in t.book.people:
		p.blood_vol = 100
		p.donated_today = false
		p.memories = []
	t.book.people[0].blood_vol = 70  # 80 아래는 사혈 안 받음
	var lines: Array[String] = []
	EveningVisits.checkups(t, lines)
	_check(t.checkups_today == 0 and lines.is_empty() and not EveningVisits.clinic_staffed(t), "주인(약초사)이 없으면 사혈 0")
	t.book.set_job(t.book.people[1], "")
	t.book.set_job(t.book.people[2], "")
	_check(t.book.seat_best(clinic) and EveningVisits.clinic_staffed(t) and EveningVisits.clinic_slots(t) == 3, "주인이 앉으면 하루 사혈 3명")
	var blood0: int = t.blood
	var sus0: int = t.suspicion
	EveningVisits.checkups(t, lines)
	var checked: Array = t.book.people.filter(func(p: Dictionary) -> bool: return p.donated_today)
	_check(t.checkups_today == 3 and checked.size() == 3 and t.blood > blood0 and t.suspicion == sus0, "3명 사혈 · 피 +%d · 의심 그대로" % (t.blood - blood0))
	_check(checked.all(func(p: Dictionary) -> bool: return int(p.blood_vol) == 80 and int(p.donations) == 0 and str(t.book.mood_reasons(p).map(func(r: Dictionary) -> String: return String(r.text))).contains("영주님이 건강을 챙겨 주심")), "사혈: 혈액량 −20 · 사혈 횟수 안 셈 · 기분 「영주님이 건강을 챙겨 주심」")
	_check(not t.book.people[0].donated_today, "혈액량 80 아래는 안 받음")
	var donated: Dictionary = t.book.donate(10)
	_check(int(donated.count) == t.book.people.filter(func(p: Dictionary) -> bool: return int(p.donations) > 0).size() and checked.all(func(p: Dictionary) -> bool: return int(p.donations) == 0), "같은 날 사혈 받은 사람은 병원 사혈에서 안 뽑힘")
	t.book.policy = "squeeze"
	_check(EveningVisits.policy_of(t, clinic) == "light" and not EveningVisits.has_hospital(t) and t.wages.upkeep_of(clinic) == 0, "1레벨 치료소는 방침과 상관없이 늘 가볍게 · 유지비 없음")
	clinic.level = 2
	_check(EveningVisits.clinic_slots(t) == 6 and t.home_name(clinic) == "병원" and EveningVisits.policy_of(t, clinic) == "squeeze" and t.wages.upkeep_of(clinic) == 4, "2레벨 = 병원: 사혈 6명 · 방침을 고름 · 유지비 4")
	clinic.level = 3
	_check(EveningVisits.clinic_slots(t) == 10 and t.home_name(clinic) == "대병원", "3레벨 = 대병원: 사혈 10명")
	clinic.level = 2
	_check(BuildingLevels.upgrade_cost(t, {"id": "herb_hut", "level": 1}) == {"gold": 45, "wood": 19, "stone": 19, "plank": 15, "brick": 15} and BuildingLevels.upgrade_cost(t, clinic) == {"gold": 68, "wood": 29, "stone": 29, "plank": 23, "brick": 23}, "올리는 값: 병원은 옛 병원 건설비 → 대병원은 그 1.5배")
	t.book.policy = "light"
	for p in t.book.people:
		p.blood_vol = 100
		p.donated_today = false
	var light_sus: int = t.suspicion
	EveningVisits.checkups(t, lines)
	_check(t.checkups_today == 6 and t.suspicion == light_sus, "병원 「가볍게」: 6명 · 의심 그대로 (%d명)" % t.checkups_today)
	t.checkups_today = 3
	t.checkups_total = 3
	# 빈혈 치료: 혈액량 회복 2배
	var sick: Dictionary = t.book.people[0]
	sick.blood_vol = 40
	var other: Dictionary = t.book.people[1]
	other.blood_vol = 60
	t.book.daily_needs(false)
	var base: int = t.rules.blood_regen + (t.rules.blood_regen_trait if t.book.has_trait(sick, "sturdy") else (-t.rules.blood_regen_trait if t.book.has_trait(sick, "frail") else 0))
	_check(int(sick.blood_vol) == 40 + base + t.rules.blood_regen, "빈혈(50↓) 혈액량 회복 2배 (40 → %d)" % sick.blood_vol)
	_check(int(other.blood_vol) > 60 and int(other.blood_vol) <= 60 + t.rules.blood_regen + t.rules.blood_regen_trait, "빈혈 아니면 그대로 (60 → %d)" % other.blood_vol)
	var t2: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(t2.checkups_total == 3 and t2.checkups_today == 3, "사혈 수 저장")


## 병원이 따로 있던 옛 저장: 1레벨 → 치료소 2레벨 · 2레벨 → 3레벨 · 올리던 것 · 짓던 것 · 방침
func _test_old_hospital() -> void:
	var t := _flat()
	_rich(t)
	var spots: Array[Vector2i] = [Vector2i(2, 28), Vector2i(10, 28), Vector2i(18, 28), Vector2i(26, 28)]
	var uids: Array[int] = []
	for i in 4:
		uids.append(int(_put_building(t, "herb_hut", spots[i]).uid))
	t.book.unseat(t.book.people[0])
	t.book.seat(t.book.people[0], uids[0])
	t.book.policy = "squeeze"
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	d.erase("one_clinic")
	var olds: Array = (d.buildings as Array).filter(func(b: Dictionary) -> bool: return uids.has(int(b.uid)))
	for b: Dictionary in olds:
		b.id = "hospital"
	olds[1].level = 2
	olds[2].merge({"level": 2, "upgrading": true, "build_min": 100.0, "work_min": 20.0, "cost": {"gold": 30, "plank": 15}, "need": {"plank": 5}}, true)
	olds[3].merge({"days_left": 1, "build_min": 100.0, "work_min": 20.0, "cost": {"gold": 20}}, true)
	(d.unlocks.opened as Array).append("hospital")
	var gold0: int = t.gold
	var t2: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, d)
	var got: Array = uids.map(func(uid: int) -> Array: return [t2.by_uid(uid).id, t2.by_uid(uid).level, t2.by_uid(uid).pos, int(t2.by_uid(uid).days_left)])
	_check(got == [["herb_hut", 2, spots[0], 0], ["herb_hut", 3, spots[1], 0], ["herb_hut", 3, spots[2], 0], ["herb_hut", 2, spots[3], 1]], "옛 병원 → 같은 자리 병원 · 대병원 (%s)" % [got])
	_check(t2.book.seated(uids[0]).size() == 1 and t2.book.policy == "squeeze", "앉은 사람 · 사혈 방침 그대로")
	_check(not bool(t2.by_uid(uids[2]).upgrading) and t2.gold == gold0 + 30, "이미 3레벨이면 올리던 공사는 거두고 낸 것을 돌려줌 (금화 %d → %d)" % [gold0, t2.gold])
	var again: TerritoryLogic = TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t2.to_dict())))
	_check(again.book.policy == "squeeze" and int(again.by_uid(uids[0]).level) == 2, "다시 저장해도 그대로")
	for b: Dictionary in olds:
		b.id = "herb_hut"
	_check(TerritoryLogic.from_dict(t.map, t.rules, d).book.policy == "light", "병원이 없던 옛 저장은 방침 「가볍게」")


func _test_welfare() -> void:
	var ids: Array = TerritoryTabs.CHIPS.map(func(c: Array) -> String: return String(c[0]))
	_check(ids.has("welfare") and ids.has("decor") and ids.has("monument") and (TerritoryTabs.CHIPS[2][2] as Array).has("mine"), "건설 칩: 복지 · 장식 · 기념물 (재료에 광산)")
	_check(TerritoryLogic.building_data("hospital") == null and not TerritoryLogic.buildable_list(3).any(func(b: BuildingData) -> bool: return b.display_name == "병원") and TerritoryLogic.building_data("herb_hut").category == "welfare" and TerritoryLogic.building_data("flowerbed").category == "decor" and TerritoryLogic.building_data("plaza").category == "decor", "병원 카드 없음 · 치료소 → 복지 · 화단 · 광장 → 장식")
	var t := _flat()
	_rich(t)
	_plain(t)
	var home: Dictionary = _put_building(t, "dormitory", Vector2i(1, 1))
	var p: Dictionary = t.book.people.filter(func(x: Dictionary) -> bool: return int(x.home) == int(home.uid))[0]
	var base: int = t.book.mood(p)
	_put_building(t, "streetlamp", Vector2i(8, 2))
	_put_building(t, "statue", Vector2i(8, 4))
	_check(t.book.mood(p) == base, "가로등 · 조각상은 꾸미기: 기분 그대로 (C-109, %d → %d)" % [base, t.book.mood(p)])
	_put_building(t, "statue", Vector2i(8, 6))
	_put_building(t, "flowerbed", Vector2i(10, 2))
	_check(t.book.mood(p) == base and not TerritoryLogic.building_data("flowerbed").has_aura() and TerritoryLogic.building_data("statue").aura_radius == 0.0, "화단 · 조각상 여럿도 기분 그대로 · 반경 데이터 없음 (C-109)")
	# 분수대 (C-084): 효과 없는 장식 — 기분 · 공포 · 의심 그대로
	var fd: BuildingData = TerritoryLogic.building_data("fountain")
	_check(fd != null and fd.category == "decor" and fd.size == Vector2i(4, 4) and fd.cost_stone == 8 and fd.cost_brick == 4 and fd.unlock_stage == 1 and (TerritoryTabs.CHIPS.filter(func(ch: Array) -> bool: return ch[0] == "decor")[0][2] as Array).has("fountain"), "분수대: 장식 칩 · 2×2 · 돌 8 · 벽돌 4 · 1단계")
	var mood_before: int = t.book.mood(p)
	var fear_before: int = t.rule_scale
	var sus_before: int = t.suspicion
	var fountain: Dictionary = _put_building(t, "fountain", Vector2i(10, 6))
	t.secret.on_built(fountain, [] as Array[String])
	_check(t.book.mood(p) == mood_before and t.rule_scale == fear_before and t.suspicion == sus_before, "분수대는 기분 · 저울 · 의심을 안 바꿈")
	t.secret.add(30)
	var sus: int = t.suspicion
	var statue: Dictionary = _put_building(t, "lord_statue", Vector2i(28, 28))
	var report: Array[String] = []
	t.secret.on_built(statue, report)
	t.secret.on_built(statue, report)
	_check(t.suspicion == sus - 10 and report.size() == 1 and t.book.mood(p) == base + 8 - int(t.rules.suspicion_bands[0].mood), "영주의 동상: 의심 −10 (한 번만) · 영지 전체 기분 +8 (반경 아님, C-109에도 그대로)")
	t.stage = 2
	_check(t.place_block_reason("lord_statue", Vector2i(28, 2)).contains("1채만"), "동상은 1채만")

	# 목욕탕: 피로 높은 순 · 피로 −15 · 그날 사혈 표시
	for x in t.book.people:
		x.fatigue = 50
	_put_building(t, "bathhouse", Vector2i(28, 2))
	var lines: Array[String] = []
	EveningVisits.evening_visits(t, lines)
	_check(t.book.people.all(func(x: Dictionary) -> bool: return int(x.fatigue) == 35 and int(x.get("bath_day", -1)) == t.day) and lines.size() == 1, "목욕탕: 근무가 끝나면 피로 −15 · 오늘 사혈 +10%")
	# 선술집: 주인이 없으면 안 열림 → 주인이 있으면 기분 +4
	var bar: Dictionary = _put_building(t, "tavern", Vector2i(2, 8))
	t.book.set_job(t.book.people[0], "")  # 주인을 앉힐 쉬는 영지민
	lines.clear()
	EveningVisits.evening_visits(t, lines)
	_check(t.book.people.all(func(x: Dictionary) -> bool: return x.memories.all(func(m: Dictionary) -> bool: return m.key != "tavern")), "선술집: 주인이 없으면 손님 없음")
	t.book.seat_best(bar)
	EveningVisits.evening_visits(t, lines)
	_check(t.book.people.all(func(x: Dictionary) -> bool: return x.memories.any(func(m: Dictionary) -> bool: return m.key == "tavern" and int(m.value) == 4 and int(m.days) == 2)), "선술집: 주인이 있으면 들른 사람 기분 +4 (다음 날까지)")


func _test_fatigue() -> void:
	var t := _flat()
	t.food = 999
	var b := _built(t, "tax_office", Vector2i(0, 0))
	_built(t, "barracks_rest", Vector2i(8, 0))
	t.companions = {"tax_officer": {"level": 1, "fatigue": 50}, "hunter": {"level": 1, "fatigue": 50}}
	Foremen.assign(t, "tax_officer", b.uid)
	t.advance_day()
	_check(t.companions.tax_officer.fatigue == 65 and t.companions.hunter.fatigue == 0, "감독하면 피로 +15, 숙소에서 쉬면 −60 (C-052)")


## C-161: 이웃 영지 (밤 지도 · 공물 · 남 분노 · 남작군 ⚑)
## C-160: 저울과 게임 연결 1차 — 늦은 근무 (공포 −20↓) · 자발적 일손 · 공사 거들기 (자애 +50↑)
func _test_scale_links() -> void:
	var t := _flat()
	var book: ResidentBook = t.book
	var yard := _built(t, "lumber_yard", Vector2i(0, 0))
	var quarry := _built(t, "quarry", Vector2i(8, 0))
	var shop := _built(t, "carpenter", Vector2i(0, 8))
	book.people.clear()
	var a: Dictionary = book.add(book.make("migrant", "human", {"name": "가", "skills": {"wood": 3}}))
	var b: Dictionary = book.add(book.make("migrant", "human", {"name": "나", "skills": {"stone": 2}}))
	var c: Dictionary = book.add(book.make("migrant", "human", {"name": "다", "skills": {}}))
	for p in [a, b, c]:
		p.fatigue = 0
		book.seat(p, 0)
		p.erase("self_off_day")
	# 자발적 일손: 저울 +50 아래면 안 앉음
	t.rule_scale = 29
	_check(book.volunteer_hour().is_empty() and t.idle_people().size() == 3, "저울 +29: 노는 사람이 스스로 앉지 않음 (자동 배정 없음)")
	t.rule_scale = 60
	var first: Dictionary = book.volunteer_hour()
	_check(first == a and int(a.work_pref) == int(yard.uid), "저울 +60: 매 시각 1명 — 솜씨 ★가 가장 높은 칸 먼저 (가 벌목 ★3 → 벌목장)")
	_check(book.shout_queue.has(int(a.id)) and book.self_found.has(int(a.id)) and t.rules.volunteer_line == "제가 해 볼게요!", "머리 위 「제가 해 볼게요!」 · 새벽 소식에 셈")
	var second: Dictionary = book.volunteer_hour()
	_check(second == b and int(b.work_pref) == int(quarry.uid), "다음 시각: 나 채광 ★2 → 채석장")
	book.unseat(a)  # 영주가 뺌
	_check(int(a.get("self_off_day", -1)) == t.day, "영주가 칸에서 뺀 사람 = 그날 표시")
	var third: Dictionary = book.volunteer_hour()
	_check(third == c and int(c.work_pref) != int(shop.uid) and int(c.work_pref) != 0, "맞는 솜씨가 없으면 아무 빈 칸 (건축소 칸은 뺌) — 뺀 가는 그날 다시 안 앉음")
	_check(book.volunteer_hour().is_empty() and int(a.get("work_pref", 0)) == 0, "뺀 사람만 남으면 아무도 안 앉음")
	# 한 시간 돌리기 (work_hour → _end_hour): 다음 날이면 가도 다시 앉음
	a.self_off_day = t.day - 1
	_work_hour(t)
	_check(int(a.work_pref) != 0, "시계로 한 시간: 노는 영지민이 빈 칸에 앉음 (가 → %s)" % book.job_text(a))
	# 대성공 +5%p는 _close_work_day 확률에 (값만 확인)
	_check(t.volunteers_on() and is_equal_approx(t.rules.volunteer_crit, 0.05), "자애 +50↑: 대성공 +5%p")
	# 공사 거들기: 건축공이 도착해 짓는 현장마다 노는 1명
	book.seat(c, 0)
	c.erase("self_off_day")
	t.place("house", Vector2i(24, 0))
	var site: Dictionary = t.buildings[-1]
	site.days_left = 1
	book.assign_helpers()
	_check(not book.site_helped(int(site.uid)), "건축공이 없는 현장은 안 거듦")
	t.logistics.agents["p:test"] = {"key": "p:test", "task": {"type": "build", "uid": int(site.uid)}, "path": []}
	book.assign_helpers()
	_check(book.site_helped(int(site.uid)) and book.helping_site(c) == int(site.uid) and book.activity(c).contains("거드는"), "건축공이 짓는 현장: 노는 영지민 1명이 거듦 (공사 +%d%%, %s)" % [roundi(t.rules.helper_build_bonus * 100), book.activity(c)])
	t.rule_scale = 25
	book.assign_helpers()
	_check(not book.site_helped(int(site.uid)), "저울이 +30 아래로 내려가면 그만둠")
	t.logistics.agents.erase("p:test")
	# 새벽 소식 한 줄
	var report: Array[String] = t.advance_day()
	_check(report.any(func(l: String) -> bool: return l.begins_with("스스로 일을 찾은 영지민")) and book.self_found.is_empty(), "새벽 소식 「스스로 일을 찾은 영지민 n명」")
	# 공포의 길: 시키지 않아도 늦게까지 일함
	var h := _flat()
	var hy := _built(h, "lumber_yard", Vector2i(0, 0))
	h.rule_scale = -9
	_check(not h.works_late() and h.work_end() == h.work_hours * 60, "보통: 근무는 정한 시간까지")
	h.rule_scale = -20
	_check(h.works_late() and h.work_end() == mini(h.work_hours * 60 + h.rules.late_shift_minutes, h.rules.work_hours_max * 60), "공포의 길: 근무 +2시간 (%d분)" % h.work_end())
	h.book.people.clear()
	var w: Dictionary = h.book.add(h.book.make("migrant", "human", {"name": "라", "skills": {"wood": 1}}))
	w.fatigue = 10
	h.book.seat(w, int(hy.uid))
	h._close_work_day()
	_check(int(w.fatigue) == 10 + h.rules.late_shift_fatigue, "일한 사람 피로 하루 +6 (%d)" % int(w.fatigue))


func _test_resume_spots() -> void:
	var t := _flat()
	_rich(t)
	t.food = 999
	t.rules = t.rules.duplicate(true)
	t.rules.guest_seats["canteen"] = [1, 2, 3]  # 줄이 서게
	while t.book.people.size() < 10:
		t.book.add(t.book.make("native"))
	var yard := _hut(t, "lumber_yard", Vector2i(8, 8))
	var hall := _hut(t, "canteen", Vector2i(4, 28))
	var lodge := _hut(t, "hunting_lodge", Vector2i(28, 8))
	t.kitchen.dishes.clear()
	t.kitchen.add_dish(int(hall.uid), "porridge", 80)
	for p in t.book.people:
		t.book.unseat(p)
		p.fatigue = 0
		p.memories = []
		p.satiety = 80
	for i in 3:
		t.book.seat(t.book.people[i], int(yard.uid))
	for i in range(3, 8):
		t.book.people[i].satiety = 5  # 산책하다 배고파 식당으로 → 줄
	lodge.hunt_left = 17.5
	var kinds: Dictionary = {}
	var stages: Dictionary = {}
	for i in 90:
		t.logistics.tick()
		t.minute += 1
		var w: int = t.logistics.guests_waiting(int(hall.uid))
		if w > 0 and t.logistics.agents.values().any(func(a: Dictionary) -> bool: return a.kind == "seat" and float(a.work) > 0.0) \
				and t.logistics.agents.values().any(func(a: Dictionary) -> bool: return a.kind == "stroll" and not a.path.is_empty()):
			break
	for a: Dictionary in t.logistics.agents.values():
		kinds[a.kind] = true
		stages[String(a.task.get("type", "")) + ":" + String(a.task.get("stage", ""))] = true
	var u := _reload(t)
	var bad: Array[String] = _same_agents(t.logistics, u.logistics)
	_check(bad.is_empty() and u.logistics.agents.size() >= 8, "저장 → 불러오기: %d명 자리 · 길 · 하던 일 그대로 (%s · %s) %s" % [u.logistics.agents.size(), kinds.keys(), stages.keys(), bad])
	_check(t.logistics.guests_waiting(int(hall.uid)) > 0 and u.logistics.guests_waiting(int(hall.uid)) == t.logistics.guests_waiting(int(hall.uid))
		and u.logistics._ticket == t.logistics._ticket, "줄 선 사람 · 순서표 그대로 (%d명)" % t.logistics.guests_waiting(int(hall.uid)))
	_check(is_equal_approx(float(u.by_uid(int(lodge.uid)).get("hunt_left", 0.0)), 17.5), "사냥막 진행 그대로")
	var pk: String = "p:%d" % int(t.book.people[0].id)
	_check(is_same(u.logistics.agents[pk].who, u.book.by_id(int(t.book.people[0].id))), "되살린 사람은 영지민 명단과 같은 사전 (사본 아님)")
	u.book.by_id(int(t.book.people[0].id)).satiety = 33
	_check(int(u.logistics.agents[pk].who.satiety) == 33, "포만감을 바꾸면 지도 위 사람도 같이 바뀜")
	u.book.by_id(int(t.book.people[0].id)).satiety = t.book.people[0].satiety
	# 1분 뒤: 일하던 사람은 그 자리에서 일을 이어 감 (집에서 다시 안 나옴)
	var workers: Array = t.logistics.agents.keys().filter(func(k: String) -> bool: return t.logistics.agents[k].kind == "seat" and t.logistics.agents[k].path.is_empty())
	t.logistics.tick()
	u.logistics.tick()
	var same: bool = not workers.is_empty()
	for k: String in workers:
		same = same and u.logistics.agents.has(k) and u.logistics.agents[k].cell == t.logistics.agents[k].cell and u.logistics.agents[k].kind == "seat" \
			and absf(float(u.logistics.agents[k].work) - float(t.logistics.agents[k].work)) < 0.01
	_check(same, "1분 뒤: 일하던 %d명은 그대로 자리에서 일이 이어짐" % workers.size())
	var walkers: int = 0
	var near: bool = true
	for k: String in u.logistics.agents:
		var before: Vector2i = t.logistics.agents.get(k, {}).get("cell", Vector2i(-99, -99))
		if before.x < 0:
			continue
		walkers += 1
		near = near and Vector2(u.logistics.agents[k].cell).distance_to(Vector2(before)) <= 3.0
	_check(near and walkers > 0, "1분 뒤: 걷던 사람도 한 분치만 움직임 (집 문으로 순간이동 없음)")
	# 옛 저장 (자리 없음) · 없는 사람 · 없는 건물
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	(d.logistics as Dictionary).erase("agents")
	var old := TerritoryLogic.from_dict(t.map, t.rules, d)
	old.logistics.tick()
	_check(old.book.people.size() == t.book.people.size(), "자리 기록이 없는 옛 저장도 열림 (집 문에서 새로 나옴)")
	d = JSON.parse_string(JSON.stringify(t.to_dict()))
	var list: Array = d.logistics.agents
	list.append({"key": "p:99999", "kind": "stroll", "home": -1, "cell": [5, 5], "path": [], "task": {"type": "stroll"}})
	list.append({"key": pk, "kind": "seat", "home": 9999, "cell": [5, 5], "path": [], "task": {}})
	list.append({"key": "p:%d" % int(t.book.people[9].id), "kind": "stroll", "home": -1, "cell": [9999, 5], "path": [], "task": {"type": "stroll"}})
	var broken := TerritoryLogic.from_dict(t.map, t.rules, d)
	_check(not broken.logistics.agents.has("p:99999") and broken.logistics.agents.has(pk) and int(broken.logistics.agents[pk].home) == int(yard.uid), "없는 사람 · 없는 건물 · 지도 밖 칸은 버리고 나머지는 열림")
	broken.logistics.tick()
	# 저녁: 선술집에 앉아 있던 사람은 불러온 뒤에도 집으로 안 돌아섬 (_evening_day 저장)
	var v := _flat()
	_rich(v)
	v.food = 999
	while v.book.people.size() < 8:
		v.book.add(v.book.make("native"))
	var bar: Dictionary = _put_building(v, "tavern", Vector2i(28, 28))
	for p in v.book.people:
		v.book.unseat(p)
		p.blood_vol = 100
		p.memories = []
	v.book.seat(v.book.people[1], int(bar.uid))
	v.minute = v.work_end() + 1
	v.evening_day = v.day
	v.logistics.end_day()
	v.logistics.start_visits(EveningVisits.visit_plan(v))
	var guest: String = ""
	for i in 300:
		v.logistics.walk_tick()
		v.minute += 1
		for k: String in v.logistics.agents:
			var a: Dictionary = v.logistics.agents[k]
			if a.kind == "visit" and String(a.task.get("stage", "")) == "eat":
				guest = k
		if guest != "":
			break
	var vu := _reload(v)
	_check(guest != "" and vu.evening_day == v.day and vu.logistics.agents.has(guest), "저녁 저장: 퇴근 부른 날 · 선술집 손님 그대로 (%s)" % guest)
	vu.work_until(vu.minute + 1)
	_check(guest != "" and vu.logistics.agents.has(guest) and vu.logistics.agents[guest].kind == "visit", "1분 뒤에도 손님 (집으로 돌아서지 않음)")
	# 런: 이름 있는 동료 · 관리인 자리 (런이 목록을 채운 뒤 되살림, 그 전에 다시 저장해도 안 사라짐)
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	var rt: TerritoryLogic = run.territory
	_rich(rt)
	rt.food = 999
	var hid: String = run.add_hunter(2, "archer", "하겐", "h_bram")
	run.recruit("blacksmith")
	var shop := _hut(rt, "lumber_yard", Vector2i(rt.lord_at().x + 6, rt.lord_at().y + 6))
	run.sync_companions_to_territory()
	Foremen.assign(rt, "blacksmith", int(shop.uid))
	for i in 40:
		rt.logistics.tick()
		rt.minute += 1
	var hk: String = "h:" + hid
	var keys: Array = rt.logistics.agents.keys().filter(func(k: String) -> bool: return k.begins_with("h:") or k.begins_with("c:"))
	var copy := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(not copy.territory.logistics.agents.has(hk), "동료 목록을 채우기 전엔 아직 안 나옴")
	var copy2 := RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(copy.to_dict())))
	copy2.sync_companions_to_territory()
	var ok: bool = rt.logistics.agents.has(hk)
	for k: String in keys:
		ok = ok and copy2.territory.logistics.agents.has(k) and copy2.territory.logistics.agents[k].cell == rt.logistics.agents[k].cell \
			and copy2.territory.logistics.agents[k].kind == rt.logistics.agents[k].kind
	_check(ok, "동료 · 관리인 자리 그대로 (%s), 채우기 전에 다시 저장해도 안 사라짐" % [keys])
	_check(is_same(copy2.territory.logistics.agents[hk].who, copy2.territory.hunters.filter(func(h: Dictionary) -> bool: return String(h.id) == hid)[0]), "동료는 모험가 목록의 그 사전")
