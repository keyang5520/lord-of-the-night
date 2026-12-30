extends "res://tests/support/town_test.gd"
## 영지민 부상 (residents.md 7-2-1): 다침 · 치료소 줄 · 약초사 지능 · 저절로 나음 · 저장


func _tests() -> void:
	_run("다침: 피로 60부터 · 네 일터만 · 하루 한 명 · 서장 뒤", _test_roll)
	_run("치료: 걸어가 들어가고 나와서 일터로 · 줄 · 자리", _test_treat)
	_run("약초사 지능: 치료 시간만 바뀜", _test_star)
	_run("치료소가 없으면 집에서 30시간 · 문 닫은 뒤", _test_rest)
	_run("저장 · 사혈 · 기분 · 배치", _test_rest_rules)


## 벌목장 n채에 한 명씩 (지치지도 배고프지도 않게), 다칠 수 있는 날
func _town(chance: float = 1.0) -> TerritoryLogic:
	var t := _flat()
	_rich(t)
	t.rules.hurt_chance = chance
	t.food = 999
	while t.book.people.size() < 6:
		t.book.add(t.book.make("native"))
	_plain(t)
	t.day = 5
	t.book.hurt_from = 5
	t.start_day()
	for p in t.book.people:
		t.book.unseat(p)
		p.satiety = 100
		p.fatigue = 0
		p.blood_vol = 100
		p.skills = {}
	return t


func _yard(t: TerritoryLogic, who: Array, id: String = "lumber_yard", pos: Vector2i = Vector2i(2, 28)) -> Dictionary:
	return _hut(t, id, pos, who)


func _hurt_count(t: TerritoryLogic) -> int:
	return t.book.people.filter(t.book.is_hurt).size()


func _agent(t: TerritoryLogic, p: Dictionary) -> Dictionary:
	return t.logistics.agents.get("p:%d" % int(p.id), {})


func _test_roll() -> void:
	var t := _town()
	var a: Dictionary = t.book.people[0]
	var b: Dictionary = t.book.people[1]
	_yard(t, [a])
	_yard(t, [b], "quarry", Vector2i(28, 28))
	a.fatigue = 50
	b.fatigue = 50
	t.work_until(120)
	_check(_hurt_count(t) == 0, "피로 60 아래면 안 다침 (%d · %d)" % [a.fatigue, b.fatigue])
	a.fatigue = 60
	b.fatigue = 60
	var lines: Array[String] = t.work_until(180)
	_check(_hurt_count(t) == 1 and lines.any(func(l: String) -> bool: return l.contains("다쳤습니다. 너무 지쳐 있었습니다.")), "피로 60 → 한 명만 다침 + 사건 한 줄 (%s)" % [lines])
	var fine: Dictionary = b if t.book.is_hurt(a) else a
	fine.fatigue = 60
	t.work_until(300)
	_check(_hurt_count(t) == 1, "하루에 한 명까지")
	var safe := _town()
	var farmer: Dictionary = safe.book.people[0]
	_yard(safe, [farmer], "farm")
	farmer.fatigue = 65
	safe.work_until(180)
	_check(_hurt_count(safe) == 0, "농장에서는 안 다침")
	var early := _town()
	early.book.hurt_from = -1
	_yard(early, [early.book.people[0]])
	early.book.people[0].fatigue = 65
	early.work_until(180)
	_check(_hurt_count(early) == 0, "서장 중에는 안 다침")
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.start()
	run.sync_unlocks()
	var before: int = run.territory.book.hurt_from
	run.opening.skip()
	run.sync_unlocks()
	_check(before == -1 and run.territory.book.hurt_from == run.territory.day + 1, "서장이 끝난 다음 날부터")


func _test_treat() -> void:
	var t := _town(0.0)
	var worker: Dictionary = t.book.people[0]
	var other: Dictionary = t.book.people[1]
	var healer: Dictionary = t.book.people[2]
	var yard := _yard(t, [worker])
	var yard2 := _yard(t, [other], "quarry", Vector2i(28, 28))
	var clinic := _hut(t, "herb_hut", Vector2i(28, 2), [healer])
	var uid: int = int(clinic.uid)
	t.work_until(120)
	Injuries.hurt(t, worker, yard)
	t.work_until(121)
	_check(t.logistics.to_clinic(int(worker.id)) and t.book.activity(worker) == "다침 · 치료소로 가는 중", "치료소로 걸어감 (%s)" % t.book.activity(worker))
	var m: int = 121
	while not Injuries.in_treatment(t, worker) and m < 300:
		m += 1
		t.work_until(m)
	var inside: int = m
	_check(t.logistics.guests_seated(uid) == 1 and _agent(t, worker).cell == t.logistics.door(uid) and t.book.activity(worker).contains("치료받는 중"), "문 앞에 닿아 안으로 (%s)" % t.book.activity(worker))
	_check(t.book.head_icon(worker) == "hurt" and WorkReport.resident_warnings(t).hurt == 1, "머리 위 붕대 · 경고 「다침 1」")
	Injuries.hurt(t, other, yard2)
	while m < inside + 118:
		m += 1
		t.work_until(m)
	_check(t.logistics.guests_waiting(uid) == 1 and t.book.activity(other) == "다침 · 줄 서는 중" and t.book.is_hurt(worker), "자리가 하나라 줄을 섬 (줄 %d · %s · 근무 %d분째 · 배 %d)" % [t.logistics.guests_waiting(uid), t.book.activity(other), m, other.satiety])
	var donor: Dictionary = t.book.people[3]
	t.logistics.agents["p:%d" % int(donor.id)] = {"key": "p:%d" % int(donor.id), "kind": "visit", "who": donor, "home": 0, "cell": t.logistics.door(uid), "path": [] as Array[Vector2i],
		"step": 0.0, "step_cost": 0.0, "task": {"type": "visit", "stage": "wait", "uid": uid, "ticket": 0}, "work": 0.0, "wait": 0, "eff": 1.0, "visits": []}
	_check(t.logistics.queue_rank(_agent(t, other)) == 0 and t.logistics.queue_rank(_agent(t, donor)) == 1, "늦게 와도 사혈 받을 사람보다 앞")
	t.logistics.agents.erase("p:%d" % int(donor.id))
	t.work_until(inside + 121)
	_check(not t.book.is_hurt(worker) and _agent(t, worker).get("kind", "") == "seat" and int(_agent(t, worker).home) == int(yard.uid), "2시간 뒤 다 나아 일터로 돌아감")
	_check(Injuries.in_treatment(t, other), "다음 사람이 들어감")
	# 안에 있는 동안 옮기기 · 헐기
	var old_door: Vector2i = t.logistics.door(uid)
	t.move_building(uid, _move_spot(t, uid, clinic.pos, 4.0))
	_check(t.logistics.door(uid) != old_door and _agent(t, other).cell == t.logistics.door(uid) and Injuries.in_treatment(t, other), "치료소를 옮기면 안에 있는 채로 같이")
	t.buildings.erase(clinic)
	t.logistics.dirty = true
	t.work_until(inside + 125)
	_check(t.book.is_hurt(other) and not Injuries.in_treatment(t, other) and not t.logistics.to_clinic(int(other.id)), "치료소가 헐리면 집으로 (%s)" % t.book.activity(other))


func _test_star() -> void:
	var t := _town(0.0)
	var healer: Dictionary = t.book.people[0]
	var clinic := _hut(t, "herb_hut", Vector2i(28, 2))
	_check(Injuries.clinic_line(t, clinic).contains("약초사가 없어"), "약초사가 없음")
	t.book.seat(healer, int(clinic.uid))
	_check(Injuries.clinic_line(t, clinic) == "부상 치료 2시간 (약초사 지능 없음)", Injuries.clinic_line(t, clinic))
	var quota: int = EveningVisits.clinic_quota(t, clinic)
	var got: Array = []
	for level in [1, 2, 3]:
		clinic.level = level
		for star in [1, 2, 3, 4, 5]:
			healer.skills = {"int": star}
			got.append(Injuries.treat_minutes(t, clinic))
	_check(got == [120, 80, 60, 48, 40, 60, 40, 30, 24, 20, 30, 20, 15, 12, 10], "★ · 레벨마다 치료 시간 (%s)" % [got])
	clinic.level = 2
	healer.skills = {"int": 3}
	_check(Injuries.clinic_line(t, clinic) == "부상 치료 30분 (약초사 지능 ★3)", Injuries.clinic_line(t, clinic))
	clinic.level = 1
	_check(EveningVisits.clinic_quota(t, clinic) == quota and is_equal_approx(t.efficiency(clinic), 1.0), "사혈 수 · 건물 효율은 그대로")
	var blood: Array = []
	for star in [0, 5]:
		healer.skills = {"int": star} if star > 0 else {}
		t.blood = 0
		for p in t.book.people:
			p.blood_vol = 100
			p.donated_today = false
			p.memories = []
		var lines: Array[String] = []
		EveningVisits.checkups(t, lines)
		blood.append(t.blood)
	_check(blood[0] == blood[1] and blood[0] > 0, "★이 달라도 피는 같음 (%s)" % [blood])
	var smart: Dictionary = t.book.people[4]
	smart.skills = {"int": 4}
	t.book.unseat(healer)
	_check(int(t.book.pick_list(clinic)[0].id) == int(healer.id) or int(t.book.pick_list(clinic)[0].id) == int(smart.id), "칸 목록")
	healer.skills = {}
	_check(int(t.book.pick_list(clinic)[0].id) == int(smart.id), "능률순이면 지능 ★이 높은 사람이 위")
	t.book.apply_seats(t.book.plan_seats(false))
	_check(t.book.seated(int(clinic.uid)).any(func(p: Dictionary) -> bool: return int(p.id) == int(smart.id)), "빈자리 채우기도 지능 ★을 찾음")


func _test_rest() -> void:
	var t := _town(0.0)
	var worker: Dictionary = t.book.people[0]
	var yard := _yard(t, [worker])
	t.work_until(600)  # 16:00
	Injuries.hurt(t, worker, yard)
	worker.fatigue = 70
	t.work_until(720)
	_check(t.book.activity(worker) == "다침 · 집에서 쉼" and int(worker.fatigue) < 70 and int(worker.work) == int(yard.uid), "집에서 쉼 · 피로가 풀림 · 칸은 그대로 (%s · 피로 %d)" % [t.book.activity(worker), worker.fatigue])
	t.day = 6
	t.minute = 959
	_check(t.book.is_hurt(worker), "다음 날 21:59에는 아직")
	t.minute = 960
	_check(not t.book.is_hurt(worker), "30시간 (다음 날 22:00) 뒤 저절로 나음")
	# 쉬는 동안 치료소가 열리면 그때 감 · 근무가 끝나면 줄은 집으로, 안은 마저
	var n := _town(0.0)
	var a: Dictionary = n.book.people[0]
	var b: Dictionary = n.book.people[1]
	var y := _yard(n, [a, b])
	Injuries.hurt(n, a, y)
	Injuries.hurt(n, b, y)
	n.work_until(60)
	_check(not n.logistics.to_clinic(int(a.id)), "치료소가 없으면 안 감")
	var clinic := _hut(n, "herb_hut", Vector2i(28, 2), [n.book.people[2]])
	n.work_until(61)
	_check(n.logistics.to_clinic(int(a.id)) and n.logistics.to_clinic(int(b.id)), "치료소가 열리면 그때 감")
	var m: int = 61
	while n.logistics.guests_waiting(int(clinic.uid)) == 0 and m < 250:
		m += 1
		n.work_until(m)
	var first: Dictionary = a if Injuries.in_treatment(n, a) else b
	var second: Dictionary = b if first == a else a
	n.logistics.end_day()
	_check(n.logistics.to_clinic(int(first.id)) and not n.logistics.to_clinic(int(second.id)), "근무가 끝나면 안에 있던 사람만 남음")
	n.minute += 120
	n.logistics.walk_tick()
	_check(int(first.hurt_at) == -1 and _agent(n, first).get("kind", "home") == "home", "저녁에 다 나으면 집으로")


func _test_rest_rules() -> void:
	var t := _town(0.0)
	var worker: Dictionary = t.book.people[0]
	var yard := _yard(t, [worker])
	var clinic := _hut(t, "herb_hut", Vector2i(28, 2), [t.book.people[2]])
	t.work_until(60)
	var mood: int = t.book.mood(worker)
	Injuries.hurt(t, worker, yard)
	_check(t.book.mood(worker) == mood - 5, "다쳐 있는 동안 기분 −5")
	_check(not t.book.donor_list().has(worker) and not t.book.checkup_list().has(worker) and not EveningVisits.tavern_guests(t, 99).has(worker), "사혈 · 선술집에서 빠짐")
	_check(t.book.plan_seats(true).filter(func(e: Dictionary) -> bool: return int(e.id) == int(worker.id)).is_empty() and t.book.pick_block_reason(worker) != "", "모두 다시 배치해도 칸을 지킴")
	var m: int = 60
	while not Injuries.in_treatment(t, worker) and m < 300:
		m += 1
		t.work_until(m)
	t.work_until(m + 30)
	var back := _reload(t)
	var same: Dictionary = back.book.by_id(int(worker.id))
	_check(_same_agents(t.logistics, back.logistics).is_empty() and Injuries.in_treatment(back, same) and int(same.treat_until) == int(worker.treat_until) and back.book.activity(same) == t.book.activity(worker), "저장: 치료받는 중 · 남은 시간 그대로 (%s)" % back.book.activity(same))
	back.work_until(m + 121)
	_check(not back.book.is_hurt(same) and _agent(back, same).get("kind", "") == "seat", "불러온 뒤에도 때맞춰 나아 일터로")
	var old: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	for p: Dictionary in old.book.people if old.has("book") else []:
		for key: String in ["hurt_at", "treat_until", "treat_uid"]:
			p.erase(key)
	if old.has("book"):
		old.book.erase("hurt_day")
		old.book.erase("hurt_from")
		var was := TerritoryLogic.from_dict(t.map, t.rules, old)
		_check(_hurt_count(was) == 0, "옛 저장은 모두 안 다친 상태")
	else:
		_check(false, "저장에 book이 있음 (%s)" % [old.keys()])
	_check(int(clinic.uid) > 0, "끝")
