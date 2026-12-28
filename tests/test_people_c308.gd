extends SceneTree
## 새 이야기의 사람 (C-308): 아침 도착표 · 빈 침대 · 칙령 칸 · 8일과 10일의 관리인 · 자동 배치.
##   Godot --headless --path . --script res://tests/test_people_c308.gd

var _fails: int = 0


func _init() -> void:
	_arrivals()
	_managers()
	_auto_seats()
	_star4_joins()
	_sleep_places()
	print("FAIL %d" % _fails if _fails > 0 else "ALL OK")
	quit(1 if _fails > 0 else 0)


func _check(ok: bool, text: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + text)
	if not ok:
		_fails += 1


func _new_run() -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 5
	run.start()
	run.territory.rng.seed = 5
	return run


func _add(t: TerritoryLogic, id: String) -> Dictionary:
	t.buildings.append({"uid": t.next_uid, "id": id, "pos": Vector2i(2, 2), "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	t.logistics.dirty = true
	return t.buildings[-1]


func _arrivals() -> void:
	print("[아침 도착표]")
	var run: RunState = _new_run()
	var t: TerritoryLogic = run.territory
	for i in 12:
		_add(t, "house")
	var came: Array[int] = []
	for day in range(2, 13):
		t.day = day
		t.gate.applicants.clear()
		var line: String = t.gate.morning_plan()
		var n: int = 0
		for a in t.gate.applicants:
			n += GateLogic.card_people(a) if a.kind == "normal" else 0
		came.append(n)
		if day == 3:
			_check(t.gate.applicants[0].family.size() == 1 and line.contains("2명"), "3일은 부부 한 쌍 (%s)" % line)
	_check(came == [1, 2, 1, 0, 1, 0, 2, 2, 3, 2, 0], "2~12일에 오는 사람 %s" % [came])
	t.buildings = t.buildings.filter(func(b: Dictionary) -> bool: return b.id != "house")
	t.gate.applicants.clear()
	t.day = 9
	var full: String = t.gate.morning_plan()
	_check(t.gate.applicants.is_empty() and t.gate.turned_away == 2 and full.contains("침대"), "빈 침대가 없으면 다음 날로 (%s)" % full)
	var one: Array[String] = [t.gate.full_line()]
	var cards: Array[Dictionary] = DawnAlerts.pick(one)
	_check(t.gate.full_line() == full and cards.size() == 1 and cards[0].title == "2명이 잘 곳이 없어 돌아갔습니다" and cards[0].go == "home", "새벽 결산 창 「챙길 일」 카드 (%s)" % [cards])
	var again := GateLogic.new(t)
	again.load_dict(t.gate.to_dict())
	_check(again.full_line() == full, "불러온 뒤에도 같은 문장")
	for i in 3:
		_add(t, "house")
	t.day = 11
	t.gate.morning_plan()
	_check(t.gate.applicants.size() >= 4 and t.gate.turned_away == 0, "집을 지으면 밀린 사람까지 (%d명)" % t.gate.applicants.size())
	_check(t.gate.full_line() == "", "다 받은 날은 문장 없음")


func _managers() -> void:
	print("[칙령 칸 · 관리인]")
	var run: RunState = _new_run()
	var t: TerritoryLogic = run.territory
	t.day = 4
	var before: int = run.spoils.edict_slots()
	t.day = 5
	_check(before == 2 and run.spoils.edict_slots() == 3, "칙령 칸 2칸, 5일부터 3칸")
	t.stage = 2
	_check(run.spoils.edict_slots() == 4, "승급하면 4칸")
	var picks: Array[String] = run.quests._recruit_picks({"stage": 2, "recruit_pick": ["rc_tax_officer", "rc_cook", "rc_h_sera"]})
	_check(picks == ["rc_tax_officer", "rc_cook"], "8일: 핀치와 마르타 중 하나 %s" % [picks])
	run.rescue_log.rescue_done.append("tax_officer")
	t.day = 10
	var notes: Array[String] = []
	run._story_dawn(notes)
	_check(run.quests.recruits.size() == 1 and run.quests.recruits[0].picks == ["rc_cook"], "10일 장날: 남은 한 명")
	run._story_dawn(notes)
	_check(run.quests.recruits.size() == 1, "한 번만")
	for i in 60:
		if run.spoils._random_visitor().begins_with("visitor:sup"):
			_check(false, "전리품에 무작위 관리인이 나옴")
			return
	_check(true, "전리품에 무작위 관리인이 안 나옴")


func _auto_seats() -> void:
	print("[자동 배치]")
	var run: RunState = _new_run()
	var t: TerritoryLogic = run.territory
	t.unlocks.open_all()
	var canteen: Dictionary = _add(t, "canteen")
	var lumber: Dictionary = _add(t, "lumber_yard")
	t.residents = 5
	for p in t.book.people:
		p.skills = {}
		t.book.set_job(p, "", 0)
	var cook: Dictionary = t.book.people[3]
	cook.skills = {"cook": 3}
	var hand: Dictionary = t.book.people[0]
	var moves: Array[Dictionary] = t.book.plan_seats(false)
	_check(int(moves[0].id) == int(cook.id) and int(moves[0].to) == int(canteen.uid) and int(cook.work_pref) == 0, "식당에 요리 솜씨 먼저, 고르기 전엔 안 바뀜")
	t.book.apply_seats(moves)
	_check(int(cook.work_pref) == int(canteen.uid) and t.book.plan_seats(false).is_empty() or t.idle_people().is_empty() or t.buildings.all(func(b: Dictionary) -> bool: return t.book.free_seats(b) == 0), "빈칸이 다 참")
	t.book.set_job(cook, "", 0)
	for p in t.book.people:
		t.book.set_job(p, "", 0)
	_check(t.book.seat_by_hand(hand, int(canteen.uid)) and t.book.locked_people().size() == 1, "직접 앉히면 자물쇠")
	t.book.apply_seats(t.book.plan_seats(true))
	_check(int(hand.work_pref) == int(canteen.uid), "모두 다시 배치해도 직접 앉힌 사람은 그대로")
	hand.seat_lock = false
	t.book.apply_seats(t.book.plan_seats(true))
	_check(int(cook.work_pref) == int(canteen.uid), "자물쇠를 풀면 솜씨 좋은 사람으로")
	_check(t.book.plan_seats(true).is_empty(), "한 번 더 눌러도 안 바뀜")
	_check(int(lumber.uid) > 0, "벌목장")


## C-328: 찾아온 ★4 관리인은 숙소 · 4명 제한 없이 바로 합류, 기다리던 사람도 합류
func _star4_joins() -> void:
	print("[찾아온 ★4 바로 합류]")
	var run: RunState = _new_run()
	var t: TerritoryLogic = run.territory
	run.quests.recruits.append({"title": "찾아온 사람들", "picks": ["rc_tax_officer", "rc_cook"]})
	var said: String = run.quests.take_recruit("rc_tax_officer")
	_check(t.companions.has("tax_officer") and run.quests.waiting.is_empty() and t.quest_board.recruit_done.has("rc_tax_officer"), "숙소 없이 핀치 → 바로 관리인, 기다리는 사람 없음")
	_check(said.contains("관리인 숙소가 없어") and said.contains("영주 집에서 잡니다") and said.contains("절반만"), "결과 글에 잠자리 (%s)" % said)
	for i in 4:
		run.add_supervisor(2, "관리인%d" % i)
	_check(run.rescue_log.recruit_room("sup") != "", "게시판 영입 쪽지는 여전히 막힘 (%s)" % run.rescue_log.recruit_room("sup"))
	_check(run.rescue_log.recruit_note("sup").size() == 1 and run.rescue_log.recruit_note("hunter") == ["자리가 없으면 손님방에서 기다려요"], "확인 창 글: 관리인은 잠자리 · 밤 동료는 그대로")
	# 옛 저장: 기다리는 마르타가 일지에 「떠남」으로 적힘
	run.quests.waiting.append("rc_cook")
	t.quest_board.recruit_gone.append("rc_cook")
	run.quests._start("sq_rc_rc_cook", [])
	run.quests.sides["sq_rc_rc_cook"].status = "left"
	var before: int = t.companions.size()
	run.quests.update([] as Array[String])
	_check(t.companions.size() == before + 1 and run.quests.waiting.is_empty() and String(run.quests.sides["sq_rc_rc_cook"].status) == "done", "관리인이 5명이어도 기다리던 마르타가 합류 · 일지 「끝」 (%s)" % String(run.quests.sides["sq_rc_rc_cook"].status))
	run.quests.update([] as Array[String])
	_check(t.companions.size() == before + 1, "두 번 불러도 한 명")


## C-328: 잠자리 = 숙소 침대 → 맞는 건물 → 식당 → 영주 집, 침대가 아니면 쉴 때 피로가 절반만
func _sleep_places() -> void:
	print("[관리인 잠자리]")
	var run: RunState = _new_run()
	var t: TerritoryLogic = run.territory
	t.food = 999
	t.companions = {"tax_officer": {"level": 1, "fatigue": 80}}
	_check(Foremen.sleep_building(t, "tax_officer").is_empty() and Foremen.sleep_name(t, "tax_officer") == "영주 집", "아무 건물도 없음 → 영주 집")
	var canteen: Dictionary = _add(t, "canteen")
	canteen.days_left = 1
	_check(Foremen.sleep_building(t, "tax_officer").is_empty(), "짓는 중인 식당은 안 씀")
	canteen.days_left = 0
	_check(int(Foremen.sleep_building(t, "tax_officer").uid) == int(canteen.uid), "식당")
	var office: Dictionary = _add(t, "tax_office")
	_check(int(Foremen.sleep_building(t, "tax_officer").uid) == int(office.uid) and not Foremen.sleep_bed(t, "tax_officer"), "맞는 건물 (징세소)이 식당보다 먼저")
	t.advance_day()
	_check(int(t.companions.tax_officer.fatigue) == 50, "숙소 없이 쉼: 80 → 50 (%d)" % int(t.companions.tax_officer.fatigue))
	_add(t, "barracks_rest")
	t.companions = {}
	for i in 5:
		t.companions["m%d" % i] = {"level": 1, "fatigue": 80}
	_check(Foremen.sleep_bed(t, "m3") and not Foremen.sleep_bed(t, "m4") and Foremen.sleep_name(t, "m0") == "관리인 숙소", "숙소 한 채: 넷은 침대 · 다섯째는 다른 건물")
	t.companions.m0.fatigue = 0  # 피로 80이면 감독을 못 함
	Foremen.assign(t, "m0", office.uid)  # 감독 중인 사람은 침대 차례가 뒤
	_check(Foremen.sleep_bed(t, "m4") and not Foremen.sleep_bed(t, "m0"), "쉬는 사람이 침대 먼저")
	Foremen.unassign(t, "m0")
	t.companions.m0.fatigue = 80
	t.advance_day()
	var left: Array = range(5).map(func(i: int) -> int: return int(t.companions["m%d" % i].fatigue))
	_check(left == [20, 20, 20, 20, 50], "쉬는 다섯: 넷 −60 · 하나 −30 %s" % [left])
