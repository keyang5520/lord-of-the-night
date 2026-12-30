extends "res://tests/support/town_test.gd"
## 기분이 나쁜 영지민이 밥을 먹고 분수대 · 동상에 들름 (residents.md 7-3-1)


func _tests() -> void:
	_run("밥 → 분수대 → 기분 +3 → 일터", _test_visit)
	_run("안 가는 사람 · 하루 한 번", _test_who)
	_run("어디로: 가까운 곳 · 자리 · 태도", _test_where)
	_run("끊김: 일자리 · 옮기기 · 헐기", _test_cut)
	_run("저장 · 말 · 글", _test_rest)


## 배고프고 기분이 나쁜 농부 한 명 (식당에 음식)
func _town(place: String = "fountain", at: Vector2i = Vector2i(10, 30)) -> TerritoryLogic:
	var t := _flat()
	_rich(t)
	while t.book.people.size() < 6:
		t.book.add(t.book.make("native"))
	_plain(t)
	t.day = 5
	t.food = 999
	t.start_day()
	for p in t.book.people:
		t.book.unseat(p)
		p.satiety = 100
		p.fatigue = 0
		p.blood_vol = 100
	_hut(t, "farm", Vector2i(2, 30), [t.book.people[0]])
	if place != "":
		_hut(t, place, at)
	return t


func _agent(t: TerritoryLogic, p: Dictionary) -> Dictionary:
	return t.logistics.agents.get("p:%d" % int(p.id), {})


## 기분을 n쯤으로 두고 배고프게 함
func _sad(t: TerritoryLogic, p: Dictionary, n: int = 30) -> void:
	p.satiety = 40
	_set_mood(t, p, n)


## 될 때까지 1분씩 (최대 n분). 됐으면 true
func _until(t: TerritoryLogic, n: int, ok: Callable) -> bool:
	for i in n:
		if ok.call():
			return true
		t.work_until(t.minute + 1)
	return ok.call()


func _looks(t: TerritoryLogic, p: Dictionary) -> bool:
	return ComfortVisits.looking(_agent(t, p))


func _been(p: Dictionary) -> bool:
	return (p.memories as Array).any(func(m: Dictionary) -> bool: return String(m.key).begins_with("look:"))


func _test_visit() -> void:
	var t := _town()
	var p: Dictionary = t.book.people[0]
	_sad(t, p)
	_check(_until(t, 200, func() -> bool: return ComfortVisits.is_look(_agent(t, p))), "밥을 먹고 바로 분수대로 (배 %d · 기분 %d)" % [p.satiety, t.book.mood(p)])
	_check(int(p.satiety) >= t.meal_line and t.book.activity(p) == "분수대를 보러 가는 중", t.book.activity(p))
	_check(_until(t, 60, _looks.bind(t, p)) and t.book.activity(p) == "분수대를 바라보는 중", t.book.activity(p))
	_check(t.logistics.look_lines.size() == 1 and t.logistics.look_lines[0].key == "look_fountain", "말풍선 한 번 (%s)" % [t.logistics.look_lines])
	var before: int = t.book.mood(p)
	var gold: int = t.gold
	t.work_until(t.minute + 9)
	_check(_looks(t, p) and not _been(p), "9분째는 아직")
	t.work_until(t.minute + 1)
	_check(t.book.mood(p) == before + 3 and t.logistics.look_pops.size() == 1 and t.gold == gold, "10분 뒤 기분 +3 (%d → %d) · 금화 그대로" % [before, t.book.mood(p)])
	_check(t.book.mood_reasons(p).any(func(r: Dictionary) -> bool: return String(r.text).begins_with("분수대를 보고 옴") and int(r.value) == 3), "이유 「분수대를 보고 옴」 +3 (%s)" % [t.book.mood_reasons(p)])
	_check(_until(t, 60, func() -> bool: return String(_agent(t, p).task.get("type", "")) == "produce" and String(_agent(t, p).task.get("stage", "")) == "work"), "일터로 돌아가 일함")
	p.satiety = 40
	_check(not _until(t, 150, func() -> bool: return ComfortVisits.is_look(_agent(t, p))) and int(p.satiety) > 40, "같은 날 두 번째 밥 뒤에는 안 감")
	_set_mood(t, p, 90)  # 다음 날 또 가지 않게
	t.advance_day()
	_check(_been(p), "다음 날까지 남음")
	t.start_day()
	t.advance_day()
	_check(not _been(p), "그다음 날에는 사라짐")


func _test_who() -> void:
	var t := _town()
	var p: Dictionary = t.book.people[0]
	_sad(t, p, 50)
	p.satiety = t.meal_line
	_set_mood(t, p, 50)
	_check(not ComfortVisits.wants(t, p), "기분 50은 안 감")
	_set_mood(t, p, 49)
	_check(ComfortVisits.wants(t, p), "49는 감")
	for e: Array in [["satiety", t.meal_line - 1], ["fatigue", 80], ["blood_vol", 20], ["sick_until", t.day * 1440 + 1439], ["look_day", t.day], ["hurt_at", t.day * 1440]]:
		var was: Variant = p.get(e[0], -1)
		p[e[0]] = e[1]
		_set_mood(t, p, 20)
		if e[0] != "sick_until" or t.book.is_sick(p):
			_check(not ComfortVisits.wants(t, p), "안 감: %s %s" % e)
		p[e[0]] = was
	var idle: Dictionary = t.book.people[1]
	_sad(t, idle)
	_check(_until(t, 300, _been.bind(idle)) and String(_agent(t, idle).task.type) == "stroll", "노는 사람도 들렀다가 다시 산책")
	var none := _town("")
	var q: Dictionary = none.book.people[0]
	_sad(none, q)
	none.work_until(200)
	_check(int(q.satiety) > 40 and int(q.get("look_day", -1)) != none.day, "갈 곳이 없으면 지금과 같음")


func _test_where() -> void:
	var t := _town("statue", Vector2i(4, 4))
	var near := _hut(t, "statue", Vector2i(10, 30))
	var people: Array[Dictionary] = t.book.people
	t.work_until(1)
	var from := Vector2i(8, 34)
	_check(int(ComfortVisits.choose(t, people[0], from).uid) == int(near.uid), "가까운 조각상")
	for i in 2:
		var place: Dictionary = ComfortVisits.choose(t, people[i], from)
		t.logistics.agents["p:%d" % int(people[i].id)] = {"key": "p:%d" % int(people[i].id), "kind": "stroll", "who": people[i], "home": -1, "cell": place.spot, "path": [] as Array[Vector2i],
			"step": 0.0, "step_cost": 0.0, "task": {"type": "look", "stage": "look", "uid": int(place.uid)}, "work": 9.0, "wait": 0, "eff": 1.0}
	_check(_agent(t, people[0]).cell != _agent(t, people[1]).cell and int(ComfortVisits.choose(t, people[2], from).uid) != int(near.uid), "자리 둘이 차면 다음으로 가까운 곳")
	# 태도
	var s := _town("lord_statue", Vector2i(10, 28))
	var lord: Dictionary = s.buildings[-1]
	var p: Dictionary = s.book.people[0]
	var far: Dictionary = _hut(s, "statue", Vector2i(36, 2))
	s.work_until(1)
	s.rule_scale = 30
	_set_mood(s, p, 40)
	var fear: int = s.rule_scale
	for scale: int in [-30, 30]:
		s.rule_scale = scale
		_set_mood(s, p, 40)
		if s.book.attitude(p) == "scared":
			fear = scale
	s.rule_scale = fear
	_set_mood(s, p, 40)
	_check(s.book.attitude(p) == "scared" and int(ComfortVisits.choose(s, p, from).uid) == int(far.uid), "겁먹은 사람은 멀어도 조각상으로")
	_check(ComfortVisits.minutes(s, p, lord) == 5 and ComfortVisits.line_key(s, p, lord) == "" and not ComfortVisits.finish(s, p, lord) and not _been(p), "영주의 동상에서는 5분 · 말 없음 · 기분 안 오름")
	_set_mood(s, p, 20)
	_check(s.book.attitude(p) == "grudge" and ComfortVisits.line_key(s, p, lord) == "look_lord_grudge" and not ComfortVisits.finish(s, p, lord), "원망도 안 오름")
	s.buildings.erase(far)
	s.logistics.dirty = true
	_check(int(ComfortVisits.choose(s, p, from).uid) == int(lord.uid), "다른 데가 없으면 영주의 동상으로")
	s.rule_scale = 0
	_set_mood(s, p, 40)
	_check(int(ComfortVisits.choose(s, p, from).uid) == int(lord.uid) and ComfortVisits.line_key(s, p, lord) == "look_lord" and ComfortVisits.finish(s, p, lord), "보통은 영주의 동상에서도 +3")
	p.traits = ["worshipper"]
	_check(ComfortVisits.line_key(s, p, lord) == "look_lord_worship", "숭배는 다른 말")


func _test_cut() -> void:
	for how: String in ["job", "move", "gone", "end"]:
		var t := _town()
		var spot: Dictionary = t.buildings[-1]
		var p: Dictionary = t.book.people[0]
		_sad(t, p)
		_until(t, 300, _looks.bind(t, p))
		var was: bool = _looks(t, p)
		t.work_until(t.minute + 3)
		match how:
			"job":
				var other := _hut(t, "farm", Vector2i(28, 30))
				t.book.set_job(p, "food", int(other.uid))
			"move":
				t.move_building(int(spot.uid), _move_spot(t, int(spot.uid), spot.pos, 6.0))
			"gone":
				t.buildings.erase(spot)
				t.logistics.dirty = true
			"end":
				t.logistics.end_day()
		if how == "end":
			_check(was and String(_agent(t, p).get("kind", "home")) == "home" and not _been(p), "퇴근하면 집으로, 기분 그대로")
			continue
		var back: bool = _until(t, 90, func() -> bool: return String(_agent(t, p).get("task", {}).get("stage", "")) == "work")
		_check(was and back and not _been(p), "%s: 멈추지 않고 일하러 감 · 기분은 안 오름" % how)


func _test_rest() -> void:
	var t := _town()
	var p: Dictionary = t.book.people[0]
	_sad(t, p)
	_until(t, 300, _looks.bind(t, p))
	t.work_until(t.minute + 4)
	var back := _reload(t)
	var q: Dictionary = back.book.by_id(int(p.id))
	_check(_same_agents(t.logistics, back.logistics).is_empty() and _looks(back, q) and back.logistics.look_lines.is_empty(), "보는 중에 저장 → 그 자리에서 이어짐")
	back.work_until(back.minute + 6)
	_check(_been(q), "남은 6분 뒤 기분 +3")
	var chat := ChatterLogic.new(t)
	for key: String in ["look_fountain", "look_statue", "look_lord", "look_lord_worship", "look_lord_grudge"]:
		_check(chat.look_line(key, t.rng) != "", "말 %s" % key)
	t.rule_scale = 100
	var frozen: bool = bool(t.secret.scale_effect("no_chatter", false))
	t.rule_scale = t.rule_scale if frozen else -100
	_check(bool(t.secret.scale_effect("no_chatter", false)) and chat.look_line("look_fountain", t.rng) == "", "얼어붙은 마을에서는 말 없음")
	for id: String in ["fountain", "statue"]:
		var d: BuildingData = TerritoryLogic.building_data(id)
		_check(not (d.effect_text + "".join(d.tooltip)).contains("효과 없음") and "".join(d.tooltip).contains("기분 +3"), "%s 글" % id)
