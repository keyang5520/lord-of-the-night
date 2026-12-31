extends "res://tests/support/town_test.gd"
## 영지민: 태어남 · 관계 · 태도 · 혼잣말


func _tests() -> void:
	_rules_keep.act1_off = PackedStringArray()  # 광장 축제 · 바람은 2막 몫: 여기서만 켬
	_run("영지민: 한 명씩·기분 이유·평균·일자리·떠남", _test_residents)
	_run("아이 없음: ♥ 짝은 남음 · 옛 저장 아이 → 어른 (C-062)", _test_children)
	_run("솜씨는 한 사람에 하나: 새 영지민 · 구인 공고 · 옛 저장", _test_one_skill)
	_run("♥ 관계: 서로 좋아함 · 연인 · 부부 (C-256)", _test_bonds)
	_run("면접에 온 부부: 한 명씩 · 갈라지면 −30 · 떠나보내기 · 옛 저장", _test_couple_cards)
	_run("영지민 혼잣말 말풍선", _test_chatter)
	_run("C-034 · C-068: 빈 시간 채우기 (광장 축제 · 고백 → 같은 방 바람 · 눈빛 · 서재)", _test_life)
	_run("C-158: 영지민 태도 7종 (경계 · 특성 4 · 효과 · 떠날 마음 예고 · 머리 위 아이콘 · 막대 단계)", _test_attitude)
	_run("C-307: 영지민 숫자 나이 (그림 범위 · 정해진 네 사람 · 옛 저장)", _test_resident_years)


func _test_one_skill() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, _rules2()))
	for race: String in ["human", "dwarf", "werewolf"]:
		var counts: Dictionary = {}
		var racial: bool = true
		for i in 300:
			var p: Dictionary = t.book.make("migrant", race)
			counts[(p.skills as Dictionary).size()] = true
			racial = racial and (race == "human" or (ResidentBook.RACE_SKILLS.get(race, ResidentBook.SKILL_IDS).has(p.skills.keys()[0]) and int(p.skills.values()[0]) >= 2))
		_check(counts.keys() == [1] and racial, "%s 300명: 모두 솜씨 1개 (다른 종족은 종족 솜씨 ★2부터)" % race)
	var gate: GateLogic = t.gate
	var fine: bool = true
	for i in 60:
		gate.applicants.clear()
		gate.notice_skill = "cook"
		gate.notice_day = t.day
		gate.notice_at = t.minute
		gate.notice_count = 1
		gate.notice_tick()
		var a: Dictionary = gate.applicants[0]
		fine = fine and a.person.skills.keys() == ["cook"] and int(a.person.skills.cook) >= 2 and Array(gate.table.quotes.cook).has(a.quote)
	_check(fine, "「요리」 공고 60번: 첫 지원자는 늘 요리 ★2 이상 하나 · 한마디도 요리")
	t.book.people[0].skills = {"wood": 1, "cook": 2}
	t.book.people[1].skills = {"mine": 2, "farm": 2}
	gate.applicants[0].person.skills = {"wood": 1, "cook": 2}
	var back: TerritoryLogic = TerritoryLogic.from_dict(m, t.rules, t.to_dict())
	_check(back.book.people[0].skills == {"cook": 2} and back.book.people[1].skills == {"mine": 2} and back.gate.applicants[0].person.skills == {"cook": 2}, "옛 저장: ★이 높은 하나만, 같으면 먼저 적힌 것 (지원자도)")
	var again: TerritoryLogic = TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(back.to_dict())))
	_check(again.book.people[0].skills == {"cook": 2} and again.gate.applicants[0].person.skills == {"cook": 2}, "다시 저장하고 열어도 같음")


func _test_residents() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var start := _open(TerritoryLogic.new(m, load("res://data/territory/rules.tres")))
	start.gate.arrive_wanderers()  # 1일 떠돌이는 불러야 옴 (C-076)
	start.gate.accept_wanderers()
	var first: Array[Dictionary] = start.book.people
	_check(first.all(func(p: Dictionary) -> bool: return p.job_pref == "" and p.job == "idle"), "떠돌이 3명은 일 없음 — 영주가 정해야 일함 (2026-12-09)")
	_check(first.size() == 3 and first[0].name == "한스" and first[1].name == "그레타" and first[2].name == "엘시", "1일 떠돌이: 한스 · 그레타 · 엘시")
	_check(is_equal_approx(start.book.star_speed({"skills": {"cook": 1}}, "cook"), 1.0) and is_equal_approx(start.book.star_speed({"skills": {"cook": 2}}, "cook"), 1.5) and is_equal_approx(start.book.star_speed({"skills": {"cook": 5}}, "cook"), 3.0) and is_equal_approx(start.book.star_speed({"skills": {"wood": 3}}, "cook"), 1.0),
		"솜씨 ★ 속도: ★1 ×1 · ★2 ×1.5 · ★5 ×3, 안 맞는 솜씨 ×1")
	_check(TerritoryLogic.building_data("canteen").slots("cook") == 2 and TerritoryLogic.building_data("canteen").slots("owner") == 0 and TerritoryLogic.building_data("tax_office").slot_kind() == "tax" and TerritoryLogic.building_data("smithy").slot_kind() == "owner", "식당 요리 칸 2 · 징세소 = 세금 · 대장간은 주인 (2026-12-09)")
	_check(ResidentBook.SKILL_FOR.get("tax_office") == "int", "징세소 솜씨 = 지능")
	_check(book_names_ok(start.book), "이름은 성별에 맞게 (남자 목록 / 여자 목록)")
	var rules: TerritoryRules = _rules2()
	rules.start_residents = 14  # 아래는 영지민이 많을 때를 봄
	rules.start_village = []  # 집 없는 경우를 봄 (시작 움막은 _test_start)
	var t := _open(TerritoryLogic.new(m, rules))
	t.rng.seed = 11
	var book: ResidentBook = t.book
	_check(book.people.all(func(p: Dictionary) -> bool: return p.traits.size() == 2 and not p.skills.is_empty() and p.origin in ["native", "prisoner"]),
		"영지민마다 특성 2개·솜씨·출신")
	_check(book.people.all(func(p: Dictionary) -> bool: return not book.table.conflicts(p.traits[0], p.traits[1])), "같이 못 가지는 특성은 안 겹침 (부지런함·게으름 …)")
	_check(book.people.any(func(p: Dictionary) -> bool: return not p.family.is_empty()), "가족이 있는 영지민이 있음")
	var total: int = 0
	for p in book.people:
		total += book.mood(p)
	_check(t.happiness == roundi(float(total) / 14), "영지 행복 = 영지민 기분 평균 (%d)" % t.happiness)
	_check(book.people.all(func(p: Dictionary) -> bool: return not p.has("fear")), "영지민마다 공포 없음 (통치 저울 하나, C-157)")
	book.assign_jobs()
	_check(book.people.all(func(p: Dictionary) -> bool: return p.job == p.job_pref or (p.job == "idle" and p.work == 0)), "자동 배정 없음: 고른 일 그대로, 앉을 칸이 없으면 쉼 (C-020)")
	# 떠남: 기분 15↓가 3일
	var sad: Dictionary = book.people[5]
	sad.memories.append({"key": "test", "text": "시험", "value": -80, "days": 99})
	var report: Array[String] = []
	for i in 3:
		book.end_of_day(report)
	_check(book.by_id(sad.id).is_empty() and report.any(func(l: String) -> bool: return l.contains("떠났습니다")), "기분 15↓ 3일 연속 → 그 영지민이 떠남")
	var scared: Dictionary = book.people[6]
	scared.memories.append({"key": "test", "text": "시험", "value": -80, "days": 99})
	t.rule_scale = -60
	for i in 4:
		book.end_of_day(report)
	_check(not book.by_id(scared.id).is_empty(), "저울 −50↓ (공포의 길)이면 못 떠남 (야반도주 후보)")
	t.rule_scale = 0
	# 이사·저장
	t.buildings.append({"uid": t.next_uid, "id": "house", "pos": Vector2i(1, 1), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	for p in book.people:
		p.home = 0
	var mover: Dictionary = book.people[0]
	var copy := TerritoryLogic.from_dict(m, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	var again: Dictionary = copy.book.by_id(mover.id)
	_check(copy.residents == t.residents and again.name == mover.name and again.home == mover.home and again.traits == mover.traits,
		"저장 → 불러오기: 영지민 한 명씩 (이름·집·특성)")


## 아이 없음 (C-062): ♥ 짝은 남고 아이는 안 생김 · 옛 저장의 아이는 어른으로
func _test_children() -> void:
	var t := _flat()
	_plain(t)
	t.day = 0
	t.food = 99
	var hans: Dictionary = t.book.people[0]
	var greta: Dictionary = t.book.people[1]
	var cottage := _put_building(t, "house", Vector2i(0, 0))
	t.book.assign_homes()
	_check(hans.home == cottage.uid and greta.home == cottage.uid and t.life.bond_of(int(hans.id)).get("kind", "") == "spouse" and int(t.life.bond_of(int(greta.id)).get("id", 0)) == int(hans.id),
		"오두막에 한스(남) · 그레타(여) 부부 (C-256)")
	for i in 3:
		t.advance_day()
		t.start_day()
	_check(t.book.population() == 2 and t.residents == 2, "짝이 맞아도 아이가 안 생김 (영지민 %d)" % t.book.population())
	_check(is_equal_approx(t.food_need_exact(), 4.4), "하루 음식 (대충): 영지민 2 × 2.2 = 4.4인분")
	# 옛 저장 (C-062 전): 아이 → 바로 어른 영지민
	var d: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	d.book["children"] = [{"id": 99, "name": "꼬마", "gender": "f", "mother": int(greta.id), "father": int(hans.id), "born_day": 1, "satiety": 60}]
	var copy := TerritoryLogic.from_dict(t.map, t.rules, d)
	var kid: Dictionary = copy.book.by_id(99)
	_check(not kid.is_empty() and kid.name == "꼬마" and copy.book.population() == 3 and kid.family.has(int(hans.id)) and copy.book.next_id > 99,
		"옛 저장의 아이 → 어른 영지민 (가족 = 부모, 영지민 %d)" % copy.book.population())
	_check(not JSON.stringify(copy.to_dict()).contains("\"children\""), "저장에 아이 목록 없음")


## C-256: ♥ 관계 세 가지 (서로 좋아함 · 연인 · 부부) · 같은 집에서 3일이면 연인 · 5일 더 살면 부부 · 떠나면 지움
func _test_bonds() -> void:
	# 부부: 떠돌이 한스 · 그레타
	var w := _open(TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres")))
	w.gate.arrive_wanderers()
	w.gate.accept_wanderers()
	var hans: Dictionary = w.book.people[0]
	var greta: Dictionary = w.book.people[1]
	_check(w.life.bond_of(int(hans.id)).get("kind", "") == "spouse" and w.life.bond_text(hans) == "♥ 그레타와 부부" and not w.life._single(hans),
		"떠돌이 부부 → 「♥ 그레타와 부부」 · 고백에 안 뽑힘 (%s)" % w.life.bond_text(hans))
	var said: Array = ChatterLogic.new(w).topics(greta).filter(func(x: Dictionary) -> bool: return x.key == "crush")
	_check(not said.is_empty() and String(said[0].name) == "한스", "혼잣말에 진짜 상대 이름 (%s)" % [said])
	# 부부 카드
	var husband: Dictionary = w.gate._make_normal("m")
	var wife: Dictionary = w.gate._make_normal("f")
	GateLogic.couple_up(husband, wife)
	w.gate.applicants.assign([husband, wife])
	w.gate.accept(0, GateLogic.AUTO_HOME)
	w.gate.accept(0, GateLogic.AUTO_HOME)
	var hb: Dictionary = w.book.people[-2]
	_check(w.life.bond_of(int(hb.id)).get("kind", "") == "spouse" and int(w.life.bond_of(int(hb.id)).id) == int(w.book.people[-1].id) and not w.life._single(hb), "부부 카드 → 부부 · 고백에 안 뽑힘")
	# 옛 저장: spouse가 없고 서로 family 한 명뿐 · 성별이 다르면 부부로 되살림
	var old: Dictionary = w.to_dict()
	for raw: Dictionary in old.book.people:
		raw.erase("spouse")
	var back := TerritoryLogic.from_dict(w.map, w.rules, old)
	_check(back.life.bond_of(int(hans.id)).get("kind", "") == "spouse", "옛 저장의 부부도 되살림")
	# 서로 좋아함 → 같은 집 → 연인
	var t := _flat()
	t.book.people.clear()
	var mk := func(gender: String, fatigue: int) -> Dictionary:
		var p: Dictionary = t.book.make("migrant", "human", {"gender": gender})
		t.book.next_id += 1
		p.fatigue = fatigue
		t.book.people.append(p)
		return p
	var a: Dictionary = mk.call("m", 10)
	var b: Dictionary = mk.call("f", 10)
	var c: Dictionary = mk.call("m", 10)
	var d: Dictionary = mk.call("f", 10)
	t.life.crushes = [[int(a.id), int(b.id)]]
	_check(t.life.bond_of(int(a.id)).get("kind", "") == "crush" and int(t.life.bond_of(int(b.id)).id) == int(a.id) and t.life.bond_text(a) == "♥ %s 서로 좋아함" % BattleTypes.josa(String(b.name), "과", "와"),
		"고백한 둘 → 서로 좋아함 (%s)" % t.life.bond_text(a))
	said = ChatterLogic.new(t).topics(a).filter(func(x: Dictionary) -> bool: return x.key == "crush")
	_check(not said.is_empty() and String(said[0].name) == String(b.name), "첫 쌍의 혼잣말에도 진짜 상대 이름")
	t.buildings.append({"uid": 9201, "id": "house", "pos": Vector2i(0, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.buildings.append({"uid": 9202, "id": "house", "pos": Vector2i(8, 0), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.buildings.append({"uid": 9203, "id": "dormitory", "pos": Vector2i(0, 8), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.book.set_home(a, 9201)
	_check(t.life.bond_of(int(a.id)).kind == "crush" and t.life.take_notes().is_empty(), "한 사람만 들어가면 아직 서로 좋아함")
	t.book.set_home(b, 9201)
	t.life.grow_bonds()
	t.life.grow_bonds()
	_check(t.life.bond_of(int(a.id)).kind == "crush" and t.life.take_notes().is_empty(), "같은 집 2일: 아직 서로 좋아함")
	t.book.set_home(a, 9203)
	t.life.grow_bonds()
	t.book.set_home(a, 9201)
	t.life.grow_bonds()
	t.life.grow_bonds()
	_check(t.life.bond_of(int(a.id)).kind == "crush", "하루라도 갈라지면 다시 셈")
	var saved := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(t.to_dict())))
	_check(saved.life.bond_days == t.life.bond_days and saved.life.bond_days.values().has(2), "저장해도 함께 지낸 날수 그대로 (%s)" % saved.life.bond_days)
	t.life.grow_bonds()
	var together := func(who: Dictionary) -> int:
		return who.memories.filter(func(m: Dictionary) -> bool: return m.key == "together").size()
	var notes: Array[String] = t.life.take_notes()
	_check(t.life.bond_of(int(a.id)).kind == "couple" and t.life.bond_text(b).ends_with("연인") and together.call(a) == 1 and together.call(b) == 1 and notes.size() == 1 and notes[0].ends_with("연인이 됐습니다. ♥"),
		"같은 집에서 3일을 이어 살면 연인 · 기분 +5 한 번 · 문장 한 줄 (%s)" % [notes])
	t.book.set_home(a, 9203)
	t.book.set_home(a, 9201)
	_check(together.call(a) == 1 and t.life.bond_of(int(a.id)).kind == "couple", "나갔다 다시 들어와도 +5는 한 번 · 따로 살아도 연인")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.life.bond_of(int(a.id)).get("kind", "") == "couple", "저장하고 불러와도 연인")
	_grow_up(t, a, b)
	# 둘만의 집
	var plus := func(who: Dictionary) -> bool:
		return t.book.place_reasons(who).any(func(x: Dictionary) -> bool: return x.text == "둘만의 집" and int(x.value) == t.rules.home_couple_mood)
	_check(plus.call(a) and plus.call(b), "오두막에 같이 살면 둘 다 「둘만의 집」")
	t.book.set_home(a, 9203)
	t.book.set_home(b, 9203)
	_check(not plus.call(a) and not plus.call(b), "여관이면 없음")
	# 한집에 사는 남남이 고백하면 서로 좋아함부터 · 같은 방 바람 없음
	t.book.set_home(c, 9202)
	t.book.set_home(d, 9202)
	_check(not plus.call(c) and t.life.bond_of(int(c.id)).is_empty(), "남남인 남녀가 같은 집: ♥ 없음")
	t.life.festival_day = t.day
	t.life.festival_rolled_day = t.day
	for q in [c, d]:
		q.festival_day = t.day
	var lines: Array[String] = t.life.confess()
	_check(t.life.bond_of(int(c.id)).get("kind", "") == "crush" and t.life.together_queue.is_empty() and lines.size() == 1 and lines[0].ends_with("서로 좋아하게 됐습니다. ♥"),
		"한집의 남남이 고백 → 서로 좋아함부터 (%s)" % [lines])
	# 떠나보내면 상대의 관계가 비고 다시 고백 대상
	t.book.dismiss([d] as Array[Dictionary])
	_check(t.life.bond_of(int(c.id)).is_empty() and t.life._single(c) and c.memories.any(func(m: Dictionary) -> bool: return m.text == "짝을 떠나보냄") and not t.life.couples.any(func(x: Array) -> bool: return x.has(int(d.id))),
		"한쪽을 떠나보내면 관계가 지워지고 다시 고백할 수 있음")
	# 노숙하는 연인은 새 집에 같이 · 나머지는 피로 순
	for q in t.book.people:
		q.home = 0
		q.home_pref = 0
	a.fatigue = 5
	b.fatigue = 5
	c.fatigue = 90
	t.buildings = t.buildings.filter(func(x: Dictionary) -> bool: return int(x.uid) != 9202 and int(x.uid) != 9203)
	t.book.assign_homes()
	_check(int(a.home) == 9201 and int(b.home) == 9201 and int(c.home) == 0, "노숙하는 연인이 먼저 같이 들어감 (피로 높은 혼자보다)")


## 연인 → 부부 (5일 더 이어 산 뒤 확률) · 남남 → 서로 좋아함 (4일 · 하루 한 쌍 · 혼자가 편한 사람과 가족은 빼고)
func _grow_up(t: TerritoryLogic, a: Dictionary, b: Dictionary) -> void:
	var u := TerritoryLogic.from_dict(t.map, t.rules.duplicate(true), t.to_dict())
	u.rules.bond_marry_chance = 1.0
	u.rules.bond_near_chance = 1.0
	u.rules.solo_percent = 0
	var life: VillageLife = u.life
	life.bond_days.clear()
	for i in 4:
		life.grow_bonds()
	_check(life.bond_of(int(a.id)).kind == "couple", "연인은 5일을 더 살기 전에는 부부가 안 됨")
	life.take_notes()
	life.grow_bonds()
	var said: Array[String] = life.take_notes()
	_check(life.bond_of(int(a.id)).kind == "spouse" and int(u.book.by_id(int(b.id)).spouse) == int(a.id) and life.couples.is_empty() and said.any(func(l: String) -> bool: return l.ends_with("부부가 됐습니다. ♥")), "5일째 새벽 → 부부 (%s)" % [said])
	# 남남: 같은 일터 4일
	u.book.people.clear()
	life.crushes.clear()
	for g: String in ["m", "f", "m", "f"]:
		var p: Dictionary = u.book.make("migrant", "human", {"gender": g})
		p.work = 9203
		p.job = "gather"
		u.book.people.append(p)
	for i in 3:
		life.grow_bonds()
	_check(life.crushes.is_empty(), "같은 일터 3일: 아직")
	life.grow_bonds()
	_check(life.crushes.size() == 1 and life.take_notes().size() == 1, "4일째 새벽 → 한 쌍만 서로 좋아함")
	life.crushes.clear()
	u.rules.solo_percent = 100
	life.grow_bonds()
	_check(life.crushes.is_empty(), "혼자가 편한 사람은 정이 안 듦")
	u.rules.solo_percent = 0
	life.bond_days.clear()
	for p: Dictionary in u.book.people:
		p.family = u.book.people.map(func(q: Dictionary) -> int: return int(q.id))
	for i in 6:
		life.grow_bonds()
	_check(life.crushes.is_empty(), "가족끼리도 안 됨")
	for p: Dictionary in u.book.people:
		p.family = []
		p.work = 0
		p.job = "idle"
	for i in 6:
		life.grow_bonds()
	_check(life.crushes.is_empty(), "노는 사람끼리는 같은 일터가 아님")


func _test_chatter() -> void:
	var t := _open(TerritoryLogic.new(load("res://data/territory/home_basin.tres"), load("res://data/territory/rules.tres")))
	t.gate.arrive_wanderers()  # 1일 떠돌이는 불러야 옴 (C-076)
	t.gate.accept_wanderers()
	var chat := ChatterLogic.new(t)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var p: Dictionary = t.book.people[0]
	var keys: Array = chat.topics(p).map(func(x: Dictionary) -> String: return x.key)
	_check(keys.has("homeless") and keys.has("idle"), "집 없음 · 일 없음 → 「지붕 밑에서 자고 싶어」 같은 말 (%s)" % [keys])
	_check(keys.has("family"), "부부는 서로 이름을 부름 (%s)" % [keys])
	t.suspicion = 85
	keys = chat.topics(p).map(func(x: Dictionary) -> String: return x.key)
	_check(keys.has("sus3") and not keys.has("sus1"), "의심 85 → 가장 센 의심 말만 (%s)" % [keys])
	var lines_ok: bool = true
	for k: String in ["homeless", "sus1", "sus2", "sus3", "mood_good", "mood_mid", "mood_bad", "crush", "family", "building", "hungry", "starving", "tired", "anemic", "idle"]:
		lines_ok = lines_ok and not (chat.table.lines.get(k, []) as Array).is_empty()
	_check(lines_ok, "대사 표에 열쇠가 다 있음")
	var said: Dictionary = chat.pick(rng)
	_check(not said.is_empty() and String(said.text) != "" and not String(said.text).contains("%s"), "한 명이 한마디 (%s)" % [said])
	var who: int = int(said.get("pid", -1))
	_check(not chat.ready(who), "말한 사람은 2시간 조용")
	t.minute += ChatterLogic.COOLDOWN_MIN
	_check(chat.ready(who), "2시간 뒤 다시 말함")
	var all_busy: Array = t.book.people.map(func(q: Dictionary) -> int: return int(q.id))
	_check(chat.pick(rng, all_busy).is_empty(), "모두 말풍선이 떠 있으면 아무도 안 함")


## C-068: 광장 축제 (광장 · 20% · 감찰 날 X) · 모이기 · 고백 → ♥? → 「같은 방」 바람 → 같은 집 · 22:00 해산 · 바람 · 창가의 눈빛 · 일기
func _test_life() -> void:
	var t := _flat()
	t.first_days = true
	t.day = 1
	t.food = 999
	t.book.people.clear()
	for g: String in ["m", "f", "m", "f", "m", "f", "m", "f"]:
		t.book.add(t.book.make("native", "human", {"gender": g}))
	var life: VillageLife = t.life
	# ① 광장이 없으면 축제 없음 · 근무 끝 뒤에도 시계는 새벽까지 (C-068)
	t.rules.festival_chance = 1.0
	t.work_until(t.rules.dusk_minute)
	_check(not life.roll_festival(), "광장이 없으면 축제를 안 굴림")
	t.work_until(1000)
	_check(t.minute == 1000 and not life.evening() and life.crushes.is_empty(), "축제가 없으면 근무 끝 (22:00) 뒤에도 시계가 흐름 · ♥? 없음")
	t.advance_day()
	t.start_day()
	# ② 광장 · 확률 1 → 18:00 굴림 → 열기: 휴식 중인 사람은 집에 · 기분 「축제」 · 의심 −5 · 공포 −3
	var _plaza := _put_building(t, "plaza", Vector2i(12, 12))
	t.work_until(t.rules.dusk_minute)
	_check(life.roll_festival() and not life.roll_festival(), "광장이 있으면 18:00에 굴림 (하루 한 번)")
	var tired_one: Dictionary = t.book.people[7]
	tired_one.fatigue = 90
	t.suspicion = 30
	var fear_before: int = t.rule_scale
	life.open_festival()
	_check(life.festival_today() and life.evening() and t.work_end() == t.rules.dusk_minute and t.sleep_minute() == 960, "축제 날: 18:00에 일이 끝나고 22:00에 잠")
	_check(not life.attending(tired_one) and t.book.people.slice(0, 7).all(func(p: Dictionary) -> bool: return life.attending(p) and p.memories.any(func(m: Dictionary) -> bool: return m.key == "festival" and int(m.value) >= t.rules.festival_mood)),
		"휴식 중 (피로 80↑)은 집에 · 모인 7명 기분 +%d 「축제」" % t.rules.festival_mood)
	_check(t.suspicion == 30 + t.rules.festival_suspicion and t.rule_scale == fear_before + t.rules.scale_festival, "의심 %d · 저울 +%d" % [t.rules.festival_suspicion, t.rules.scale_festival])
	# ③ 20:00 고백: 짝 없는 어른 7명 → 1 + 7/6 = 2쌍 · 기분 「고백」 · ♥? · 22:00 해산 피로 −20
	var fat_before: int = int(t.book.people[0].fatigue)
	t.work_until(900)
	_check(life.confessed.size() == 2 and life.crushes.size() == 2 and life.together_queue.size() == 2, "고백 2쌍 → ♥? 2쌍 (%d)" % life.confessed.size())
	var lover: Dictionary = t.book.by_id(int(life.confessed[0][0]))
	_check(lover.memories.any(func(m: Dictionary) -> bool: return m.key == "confess" and int(m.value) == t.rules.confession_mood), "고백한 사람 기분 +%d 「고백」" % t.rules.confession_mood)
	t.work_until(960)
	_check(int(t.book.people[0].fatigue) <= maxi(fat_before + t.rules.festival_fatigue, 0) + 1 and not life.evening(), "22:00 해산: 모인 사람 피로 %d" % t.rules.festival_fatigue)
	var report: Array[String] = t.advance_day()
	_check(report.filter(func(l: String) -> bool: return l.begins_with("어젯밤 광장 축제: ") and l.ends_with("서로 좋아하게 됐습니다. ♥")).size() == 2, "영주가 없던 축제의 고백은 아침 보고에 쌍마다 한 줄")
	var morning: Array[String] = t.start_day()
	_check(not morning.any(func(l: String) -> bool: return l.contains("울음소리")), "축제 다음 날도 아이 없음 (C-062)")
	# ④ 다음 날 07:00 첫 바람 = 「같은 방을 쓰고 싶어요」 → 같은 집 → ♥
	t.work_until(t.rules.together_wish_minute)
	_check(life.wish.get("kind", "") == "together" and life.wish_text().contains("같은 방을 쓰고 싶어요"), "07:00 첫 바람: 「%s」" % life.wish_text())
	var pair: Array = life.crushes[0]
	_put_building(t, "house", Vector2i(0, 0))
	for p in t.book.people:  # C-078: 노숙하는 사람이 생기면 ♥? 둘이 먼저 같은 집에 (place_together 없이)
		p.home = 0
		p.home_pref = 0
	life.crushes = [pair]
	life.couples = []
	t.book.assign_homes()
	var lovers: Dictionary = t.book.by_id(int(pair[0]))
	_check(int(lovers.home) != 0 and int(lovers.home) == int(t.book.by_id(int(pair[1])).home) and life.crushes.has(pair), "서로 좋아하는 쌍은 빈 집에 먼저 같이 들어감")
	var copy := TerritoryLogic.from_dict(t.map, t.rules, t.to_dict())
	_check(copy.life.festival_day == life.festival_day and copy.life.festival_count == 1 and copy.life.crushes.size() == life.crushes.size() and copy.life.couples == life.couples and copy.dusk_day == t.dusk_day, "축제 · ♥ 저장")
	# 감찰 날 · 28일은 굴리지 않음
	t.day = t.rules.audit_day
	_check(not life.roll_festival(), "감찰 날은 축제 없음")
	t.day = t.rules.festival_last_day
	_check(not life.roll_festival(), "1막 마지막 날은 축제 없음")
	t.day = 2
	# ② 바람: 들어주면 기분 +5 · 무시해도 하루 끝에 그냥 사라짐
	var tired: Dictionary = t.book.people[2]
	tired.fatigue = 80
	life.wish = {"person": int(tired.id), "kind": "tired", "day": t.day}
	tired.fatigue = 10
	var lines: Array[String] = []
	life.tick(lines)
	_check(life.wish.is_empty() and tired.memories.any(func(m: Dictionary) -> bool: return m.key == "wish" and int(m.value) == t.rules.wish_mood), "바람을 들어주면 기분 +%d" % t.rules.wish_mood)
	life.wish = {"person": int(tired.id), "kind": "flowers", "day": t.day}
	t.advance_day()
	t.start_day()
	_check(life.wish.is_empty(), "못 들어준 바람은 하루 끝에 사라짐 (불이익 없음)")
	# ⑥ 창가의 눈빛: 하루 3번 · 의심 +3 · 목마른 영주면 ×2
	var lucky: Dictionary = t.book.people[5]
	for i in [4, 5, 6, 7]:
		t.book.people[i].home = 0  # 영주 집 문 앞 = 창가 반경 안
	t.suspicion = 0
	t.lord_hunger_days = 0
	life.gaze(lucky)
	_check(life.charmed(lucky) and t.suspicion == _up(t, t.rules.gaze_suspicion), "눈빛: 매혹 · 의심 +%d" % t.rules.gaze_suspicion)
	t.lord_hunger_days = 2
	life.gaze(t.book.people[6])
	_check(t.suspicion == _up(t, t.rules.gaze_suspicion) + _up(t, t.rules.gaze_suspicion * 2), "목마른 영주면 눈빛 의심 ×2 (%d, 보통 −10%%)" % t.suspicion)
	life.gaze(t.book.people[7])
	_check(life.gaze_left() == 0 and life.gaze_block(t.book.people[4]) != "", "하루 3번까지")
	# ⑧ 일기: 하루 끝마다 한 장 · 새 쪽 표시
	life.unread = false
	var pages_before: int = life.diary.size()
	t.advance_day()
	_check(life.diary.size() == pages_before + 1 and life.unread, "하루 끝에 영주의 일기 한 장 · 안 읽음 표시")


## C-158: 영지민 태도 7종 (residents.md 4-1장)
func _test_attitude() -> void:
	var t := _flat()
	t.book.add_new(6, "migrant")
	_plain(t)
	var book: ResidentBook = t.book
	var p: Dictionary = book.people[0]
	# 경계: [저울, 기분, low_days, 태도]
	var love: int = t.rules.attitude_adore_scale
	var wary: int = t.rules.attitude_wary_scale
	var fear: int = t.rules.attitude_fear_scale
	var cases: Array = [[0, 50, 0, "follow"], [love, 70, 0, "adore"], [love - 1, 70, 0, "follow"], [love, 69, 0, "follow"],
		[wary, 40, 0, "wary"], [wary + 1, 40, 0, "follow"], [wary, 41, 0, "follow"], [fear + 1, 20, 0, "wary"],
		[fear, 31, 0, "scared"], [fear, 30, 0, "grudge"], [-90, 10, 0, "grudge"], [fear + 1, 41, 0, "follow"],
		[0, 15, 2, "leaving"], [0, 15, 1, "follow"], [0, 16, 2, "follow"], [wary, 10, 2, "leaving"], [fear, 10, 5, "grudge"]]
	var wrong: Array = []
	for c: Array in cases:
		t.rule_scale = int(c[0])
		_set_mood(t, p, int(c[1]))
		p.low_days = int(c[2])
		if book.attitude(p) != String(c[3]):
			wrong.append("%s → %s" % [c, book.attitude(p)])
	_check(wrong.is_empty(), "태도 경계 (경애 %d · 눈치 %d · 겁먹음 %d), 틀린 것 %s" % [love, wary, fear, wrong])
	p.low_days = 0
	p.traits = ["worshipper"]
	t.rule_scale = -90
	_check(book.attitude(p) == "worship", "뱀파이어 숭배자 = 숭배 (저울 · 기분과 상관없음)")
	# 특성 4
	var trait_cases: Array = [["coward", t.rules.attitude_fear_scale_coward, 50, "scared"], ["coward", t.rules.attitude_fear_scale_coward + 1, 50, "follow"], ["pious", t.rules.attitude_adore_scale_pious - 1, 75, "follow"], ["pious", t.rules.attitude_adore_scale_pious, 75, "adore"],
		["stubborn", -60, 50, "grudge"], ["chatty", wary, 35, "follow"], ["", wary, 35, "wary"]]
	wrong.clear()
	for c: Array in trait_cases:
		p.traits = [String(c[0])] if String(c[0]) != "" else []
		t.rule_scale = int(c[1])
		_set_mood(t, p, int(c[2]))
		if book.attitude(p) != String(c[3]):
			wrong.append("%s → %s" % [c, book.attitude(p)])
	_check(wrong.is_empty(), "특성: 겁쟁이 −20↓ 겁먹음 · 신앙심 깊음 경애는 +80↑ · 고집쟁이 겁먹음 대신 원망 · 수다쟁이 눈치 대신 따름, 틀린 것 %s" % [wrong])
	p.traits = []
	_check(book.attitude_reason(p).contains(FearText.gauge(wary)) and book.attitude_reason(p).ends_with("→ 눈치"), "이유 한 줄: %s" % book.attitude_reason(p))
	# 효과: 밀고는 원망만 · 경애는 의심 사건에 안 낌
	var a: Dictionary = book.people[1]
	var b: Dictionary = book.people[2]
	t.rule_scale = -60
	for q in book.people:
		_set_mood(t, q, 50)
	_set_mood(t, a, 25)
	_check(book.attitude(a) == "grudge" and book.attitude(b) == "scared" and t.secret.informant_at_gate(), "저울 −60 · 기분 25 = 원망 (기분 50 = 겁먹음) → 밀고자")
	var chance: float = t.rules.informant_chance
	t.rules.informant_chance = 1.0
	var report: Array[String] = []
	var before: int = book.people.size()
	t.secret.daily(report)
	t.rules.informant_chance = chance
	_check(book.by_id(a.id).is_empty() and book.people.size() == before - 1, "밀고: 원망인 사람만 일러바치고 떠남 (%d → %d명)" % [before, book.people.size()])
	_check(book.with_attitude("grudge").is_empty() and not t.secret.informant_at_gate(), "원망이 없으면 진격 밀고자도 없음")
	# 효율: 겁먹음만 공포의 길 +10% · 경애 +5%
	var eff_scared: float = book.efficiency(b)
	var path_eff: float = RulePath.eff(t)
	t.rule_scale = 0
	var eff_plain: float = book.efficiency(b)
	_check(path_eff > 0.0 and is_equal_approx(eff_scared - eff_plain, path_eff), "공포의 길 효율은 일하는 영지민이 받음 (%.2f → %.2f)" % [eff_plain, eff_scared])
	t.rule_scale = 60
	_set_mood(t, b, 75)
	var adore_eff: float = book.efficiency(b)
	_set_mood(t, b, 69)
	_check(book.attitude(b) == "follow" and is_equal_approx(adore_eff - book.efficiency(b), t.rules.attitude_adore_eff), "경애 효율 +5%")
	# 민병 = 경애 수까지
	t.rule_scale = 60
	for q in book.people:
		_set_mood(t, q, 50)
	_set_mood(t, book.people[0], 80)
	_check(t.secret.militia_count() == 1, "자애의 길 민병 2칸이라도 경애 1명이면 1칸 (%d)" % t.secret.militia_count())
	# 떠날 마음: 기분 15↓ 이틀째 ⚠ → 다음 날 떠남
	t.rule_scale = 0
	var sad: Dictionary = book.people[0]
	_set_mood(t, sad, 5)
	sad.low_days = 0
	var lines: Array[String] = []
	book.end_of_day(lines)
	_check(book.attitude(sad) != "leaving", "기분 15↓ 첫날: 아직 떠날 마음 아님")
	lines.clear()
	book.end_of_day(lines)
	_check(book.attitude(sad) == "leaving" and lines.any(func(l: String) -> bool: return l.begins_with("⚠ %s" % sad.name)) and book.head_icon(sad) == "leaving", "이틀째: 떠날 마음 · 새벽 소식 ⚠ · 머리 위 ⚠ (%s)" % [lines])
	book.end_of_day(lines)
	_check(book.by_id(sad.id).is_empty(), "다음 날 떠남")
	# 머리 위 아이콘 우선순위 (하나만)
	t.food = 999  # 하루치가 모자라면 모두 「배고픔」 (C-307)
	var h: Dictionary = book.people[0]
	_set_mood(t, h, 50)
	h.low_days = 0
	h.satiety = 100
	h.blood_vol = 100
	h.fatigue = 0
	h.down = false
	t.rule_scale = 0
	_check(book.head_icon(h) == "", "아무 일 없으면 아이콘 없음")
	t.rule_scale = 60
	_set_mood(t, h, 80)
	_check(book.head_icon(h) == "adore", "경애 ♥")
	h.blood_vol = 40
	_check(book.head_icon(h) == "anemia", "빈혈 > 경애")
	h.satiety = 20
	_check(book.head_icon(h) == "hungry", "배고픔 > 빈혈")
	t.rule_scale = -60
	_set_mood(t, h, 20)
	_check(book.head_icon(h) == "grudge", "원망 > 배고픔")
	h.fatigue = 100
	_check(book.head_icon(h) == "down", "쓰러짐 > 원망")
	h.blood_vol = 10
	_check(book.head_icon(h) == "severe_anemia", "심한 빈혈 > 쓰러짐")
	h.satiety = 0
	_check(book.head_icon(h) == "starving", "굶주림 > 심한 빈혈")
	t.rule_scale = 0
	_set_mood(t, h, 5)
	h.low_days = 2
	_check(book.head_icon(h) == "leaving", "떠날 마음 > 굶주림")
	# 막대 단계 이름 (값 경계는 그대로)
	var bars: Array = [["mood", 80, "신남"], ["mood", 79, ""], ["mood", 30, "우울"], ["mood", 15, "절망"], ["satiety", 70, "배부름"], ["satiety", 29, "배고픔"], ["satiety", 9, "굶주림"],
		["fatigue", 10, "개운함"], ["fatigue", 30, "지침"], ["fatigue", 60, "녹초"], ["fatigue", 80, "쓰러짐"], ["blood_vol", 80, "넉넉함"], ["blood_vol", 50, "빈혈"], ["blood_vol", 25, "심한 빈혈"]]
	wrong.clear()
	for c: Array in bars:
		if book.bar_stage_text(String(c[0]), int(c[1])) != String(c[2]):
			wrong.append(c)
	_check(wrong.is_empty(), "막대 단계 이름 (기분 · 포만 · 피로 · 혈액량), 틀린 것 %s" % [wrong])
	# 혼잣말: 태도 말 · 겁먹음은 말 없음
	var talk := ChatterLogic.new(t)
	t.rule_scale = 60
	_set_mood(t, h, 80)
	h.low_days = 0
	h.satiety = 100
	h.blood_vol = 100
	h.fatigue = 0
	_check(talk.topics(h).any(func(x: Dictionary) -> bool: return x.key == "att_adore"), "경애 혼잣말 「영주님 기침이…」")
	t.rule_scale = -60
	_set_mood(t, h, 50)
	_check(not talk.topics(h).any(func(x: Dictionary) -> bool: return String(x.group) == "mood"), "겁먹음은 말 없음 (떨림 아이콘만)")


## C-307: 숫자 나이 — 그림에 맞는 범위에서 번호로 고정 · 정해진 네 사람 · 나이대는 숫자에서 · 옛 저장
func _test_resident_years() -> void:
	var m: TerritoryMapData = load("res://data/territory/home_basin.tres")
	var t := _open(TerritoryLogic.new(m, load("res://data/territory/rules.tres")))
	var book: ResidentBook = t.book
	var bad: Array[String] = []
	for id in range(1, 61):
		for gender: String in ["m", "f"]:
			var years: int = book.years_for(id, gender)
			var r: Array[int] = book.table.age_range(PixelArt.servant_art(id, gender))
			if years < 18 or years > 74 or years < r[0] or years > r[1] or years != book.years_for(id, gender) or not book.table.age_ranges.has(PixelArt.servant_art(id, gender)):
				bad.append("%d%s=%d" % [id, gender, years])
	_check(bad.is_empty(), "1 ~ 60번 남녀: 18 ~ 74세 · 자기 그림 범위 안 · 같은 번호는 같은 나이 %s" % [bad.slice(0, 5)])
	_check(book.table.age_ranges.size() == PixelArt.RESIDENTS_M.size() + PixelArt.RESIDENTS_F.size() + 1, "영지민 그림 열 가지와 토빈 모두 나이 범위가 있음")
	_check(book.table.age_band(34) == "young" and book.table.age_band(35) == "middle" and book.table.age_band(54) == "middle" and book.table.age_band(55) == "old", "나이대 경계: 34 젊음 · 35 · 54 중년 · 55 노년")
	t.gate.arrive_wanderers()
	t.gate.accept_wanderers()
	var ages: Dictionary = {}
	for p: Dictionary in book.people:
		ages[p.name] = int(p.years)
	_check(int(ages.get("한스", 0)) == 45 and int(ages.get("그레타", 0)) == 43 and int(ages.get("엘시", 0)) == 22, "한스 45 · 그레타 43 · 엘시 22 (%s)" % [ages])
	var tobin: Dictionary = book.make("native", "human", book.table.special.filter(func(s: Dictionary) -> bool: return s.name == "토빈")[0])
	_check(int(tobin.years) == 42 and tobin.age == "middle" and book.years_text(tobin) == "42세", "토빈 42세 (그림과 상관없이) · 화면 글 「42세」")
	var plain: Dictionary = book.make("migrant")
	_check(int(plain.years) == book.years_for(int(plain.id), String(plain.gender)) and plain.age == book.table.age_band(int(plain.years)), "보통 영지민: 그림 범위의 나이 · 나이대는 숫자에서 (%d세 %s)" % [int(plain.years), plain.age])
	book.people.append(plain)
	# 저장 → 불러오기 · 옛 저장 (years 없음)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var copy := TerritoryLogic.from_dict(t.map, t.rules, saved)
	var years_of := func(b: ResidentBook) -> Array: return b.people.map(func(p: Dictionary) -> int: return int(p.years))
	_check(years_of.call(copy.book) == years_of.call(book), "저장 → 불러오기: 같은 나이 %s" % [years_of.call(copy.book)])
	var old_save: Dictionary = JSON.parse_string(JSON.stringify(t.to_dict()))
	var stripped: int = _strip_years(old_save)
	var old := TerritoryLogic.from_dict(t.map, t.rules, old_save)
	var again := TerritoryLogic.from_dict(t.map, t.rules, JSON.parse_string(JSON.stringify(old.to_dict())))
	_check(stripped >= 4 and years_of.call(old.book) == years_of.call(book) and years_of.call(again.book) == years_of.call(book), "옛 저장 (나이 없음 %d명): 나이가 생기고 두 번 불러와도 같음 %s" % [stripped, years_of.call(old.book)])

## 부부 카드 두 장을 갈림길에 세움
func _couple(t: TerritoryLogic) -> Array[Dictionary]:
	var a: Dictionary = t.gate._make_normal("m")
	var b: Dictionary = t.gate._make_normal("f")
	GateLogic.couple_up(a, b)
	t.gate.applicants.assign([a, b])
	t.gate._stamp()
	return [a, b] as Array[Dictionary]


func _split(p: Dictionary) -> Array:
	return p.memories.filter(func(m: Dictionary) -> bool: return m.key == "couple_split").map(func(m: Dictionary) -> int: return int(m.value))


func _test_couple_cards() -> void:
	var t := _flat()
	var gate: GateLogic = t.gate
	t.book.people.clear()
	t.buildings.clear()
	_put_building(t, "house", Vector2i(0, 0)).level = 1
	var big := _put_building(t, "hovel", Vector2i(8, 0))
	big.level = 3  # 잠은 석조 주택이 더 좋지만 침대가 하나
	var pair: Array[Dictionary] = _couple(t)
	_check(gate.couple_text(pair[0]) == "♥ %s 부부" % BattleTypes.josa(String(pair[1].person.name), "과", "와") and gate.couple_text(pair[1]).contains(String(pair[0].person.name)) and gate.waiting() == 2, "두 장 모두 짝 줄 (%s)" % gate.couple_text(pair[0]))
	gate.accept(0)
	var a: Dictionary = t.book.people[0]
	_check(t.book.people.size() == 1 and int(a.home) != int(big.uid) and int(a.spouse) == 0, "한 명만 늘고 침대가 둘 빈 집을 고름")
	_check(gate.couple_text(pair[1]).begins_with("♥ ") and gate.reject_text(pair[1]) == "%s 기분 −30 (10일)" % a.name, "둘째 카드: 짝 줄 그대로 · 돌려보내기 값 (%s)" % gate.reject_text(pair[1]))
	gate.accept(0)
	var b: Dictionary = t.book.people[1]
	_check(int(a.spouse) == int(b.id) and int(b.spouse) == int(a.id) and a.home == b.home and _split(a) == [] and _split(b) == [], "둘 다 받으면 부부 · 같은 집 · 벌 없음")
	# 떠나보내기: 따로 살아도 −30, 같은 집 사람이 쫓겨나도 그대로
	b.home = 0
	_check(t.book.dismiss_cost([b] as Array[Dictionary]).spouses == [a], "노숙하는 부부를 보내도 남는 짝에 셈")
	_check(t.book.dismiss_cost([a, b] as Array[Dictionary]).spouses.is_empty(), "둘을 함께 보내면 없음")
	t.book.dismiss([b] as Array[Dictionary])
	_check(_split(a) == [-30], "부부 한 명을 떠나보내면 남은 짝 −30")
	var mate: Dictionary = t.book.add(t.book.make("migrant"))
	mate.home = a.home
	t.book.dismiss([mate] as Array[Dictionary])
	_check(_split(a) == [-30] and a.memories.any(func(m: Dictionary) -> bool: return m.key == "sent_away" and int(m.value) == -5), "같은 집 사람이 쫓겨나도 −30은 남음")
	# 첫째를 받고 둘째를 돌려보냄 / 기다리다 떠남 / 나머지 돌려보내기
	for way: String in ["reject", "leave", "rest"]:
		pair = _couple(t)
		gate.accept(0)
		var p: Dictionary = t.book.people[-1]
		if way == "reject":
			gate.reject(0)
		elif way == "rest":
			gate.reject_rest()
		else:
			pair[1].until = gate.clock()
			gate.leave_tick()
		_check(gate.applicants.is_empty() and _split(p) == [-30] and int(p.memories.filter(func(m: Dictionary) -> bool: return m.key == "couple_split")[0].days) == 10, "받고 → 짝이 %s: −30, 10일" % way)
	# 첫째를 돌려보냄 / 떠남 → 저장 → 둘째를 [모두 받기]
	for way: String in ["reject", "leave"]:
		pair = _couple(t)
		if way == "reject":
			gate.reject(0)
		else:
			pair[0].until = gate.clock()
			_check(gate.leave_tick().size() == 1, "떠나면 한 사람에 한 줄")
		_reload_gate(t)
		_check(gate.couple_text(gate.applicants[0]) == "짝과 헤어짐 · 받으면 기분 −30 (10일)", "남은 카드의 줄 (저장 뒤에도)")
		gate.accept_all()
		_check(_split(t.book.people[-1]) == [-30], "짝이 %s → 받으면 −30" % way)
	# 둘 다 안 받음 · 둘 다 [모두 받기] · 받은 짝이 그 사이 떠남
	var count: int = t.book.people.size()
	_couple(t)
	gate.reject_rest()
	_check(gate.applicants.is_empty() and t.book.people.size() == count, "둘 다 돌려보내면 아무 일 없음")
	_couple(t)
	gate.accept_all()
	_check(int(t.book.people[-1].spouse) == int(t.book.people[-2].id) and _split(t.book.people[-1]) == [] and _split(t.book.people[-2]) == [], "[모두 받기]: 부부 · 벌 없음")
	pair = _couple(t)
	gate.accept(0)
	_reload_gate(t)
	_check(gate.couple_text(gate.applicants[0]).begins_with("♥ "), "첫째를 받고 저장해도 짝 줄이 남음")
	t.book.remove(t.book.people[-1])
	_check(gate.couple_text(gate.applicants[0]) == "" and gate.reject_text(gate.applicants[0]) == "", "받은 짝이 영지를 떠나면 보통 사람")
	gate.accept(0)
	_check(_split(t.book.people[-1]) == [] and int(t.book.people[-1].spouse) == 0, "보통 사람으로 받음")
	# 옛 저장: 한 장 → 두 장
	var one: Dictionary = gate._make_normal("m")
	var two: Dictionary = gate._make_normal("f")
	one.family = [two.person]
	one.until = 5000
	gate.applicants.assign([one])
	gate.total_today = 1
	_reload_gate(t)
	_check(gate.applicants.size() == 2 and gate.total_today == 2 and int(gate.applicants[0].until) == 5000 and int(gate.applicants[1].until) == 5000 and gate.applicants.all(func(x: Dictionary) -> bool: return gate.couple_text(x).begins_with("♥ ") and not x.has("family")), "옛 저장의 부부 카드는 두 장 · 떠나는 때는 같음")
	gate.accept_all()
	_check(int(t.book.people[-1].spouse) == int(t.book.people[-2].id), "옛 저장 카드도 둘 다 받으면 부부")


## 갈림길만 JSON으로 저장했다가 다시 읽음
func _reload_gate(t: TerritoryLogic) -> void:
	var raw: Dictionary = JSON.parse_string(JSON.stringify(t.gate.to_dict()))
	t.gate.load_dict(raw)
