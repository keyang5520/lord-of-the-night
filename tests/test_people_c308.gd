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
	_names()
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


## 이름이 안 겹침: 백 명을 받아도, 동료 · 관리인과도, 등장인물과도. 옛 저장의 겹친 이름은 뒤쪽만 바뀜
func _names() -> void:
	print("[이름]")
	var run: RunState = _new_run()
	var t: TerritoryLogic = run.territory
	var table: ResidentTable = t.book.table
	for i in 100:
		t.book.add(t.book.make("interview"))
	for i in 6:
		run.add_or_wait_hunter(2)
		run.add_supervisor(2)
	var seen: Array[String] = []
	for who: Dictionary in t.book.people + run.hunter_list + run.hunter_waiting + run.sup_list:
		seen.append(String(who.name))
	var unique: Dictionary = {}
	for n: String in seen:
		unique[n] = true
	_check(seen.size() >= 112 and unique.size() == seen.size(), "%d명 이름이 모두 다름 (%d)" % [seen.size(), unique.size()])
	_check(run.hunter_list.size() + run.hunter_waiting.size() == 6 and not seen.slice(t.book.people.size() - 100).any(func(n: String) -> bool: return table.reserved.has(n)), "무작위로 뽑은 이름에 등장인물이 없음")
	var missing: Array = RescueData.all().filter(func(rd: RescueData) -> bool: return not rd.id.begins_with("m_")).map(func(rd: RescueData) -> String: return rd.display_name).filter(func(n: String) -> bool: return not table.reserved.has(n))
	_check(missing.is_empty(), "구하는 사람 이름은 모두 등장인물 목록에 (빠짐 %s)" % [missing])
	var d: Dictionary = t.book.to_dict()
	var ids: Array = (d.people as Array).map(func(p: Dictionary) -> int: return int(p.id))
	d.people[5].name = "에밀"
	d.people[9].name = "에밀"
	d.people[12].name = "에밀"
	for i in d.people.size():
		if String(d.people[i].name) == "에밀" and not i in [5, 9, 12]:
			d.people[i].name = "옛 이름"
	t.book.load_dict(d)
	var now: Array = t.book.people.map(func(p: Dictionary) -> String: return String(p.name))
	_check(now[5] == "에밀" and now[9] != "에밀" and now[12] != "에밀" and now[9] != now[12], "옛 저장: 먼저 온 에밀은 그대로, 뒤는 %s · %s" % [now[9], now[12]])
	_check(t.book.people.map(func(p: Dictionary) -> int: return int(p.id)) == ids, "사람 번호는 그대로")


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
	t.buildings = t.buildings.filter(func(b: Dictionary) -> bool: return not t.is_home(b))
	t.gate.applicants.clear()
	t.day = 9
	var line_9: String = t.gate.morning_plan()
	_check(t.free_adult_beds() == 0 and t.gate.waiting() == 2 and line_9.contains("2명") and not line_9.contains("침대"), "집이 하나도 없어도 그대로 옴 (%s)" % line_9)
	var card: Dictionary = t.gate.applicants[0]
	_check(t.gate.rough_text(card).contains("바닥에서"), "카드 한 줄: %s" % t.gate.rough_text(card))
	var name_9: String = String(card.person.name)
	t.gate.accept(0)
	var guest: Dictionary = t.book.people[-1]
	_check(String(guest.name) == name_9 and int(guest.home) == 0 and int(guest.get("home_pref", 0)) == 0, "받으면 노숙 · 집이 생기면 알아서 들어갈 사람")
	_add(t, "hovel")
	var pair: Dictionary = {"kind": "normal", "person": card.person, "family": [card.person]}
	_check(t.gate.rough_text(pair).contains("한 명은"), "부부인데 침대 하나: %s" % t.gate.rough_text(pair))
	_add(t, "hovel")
	_check(t.gate.rough_text(pair) == "" and t.gate.rough_text(t.gate.applicants[0]) == "", "빈 침대가 생기면 그 줄은 없음")
	t.book.assign_homes()
	_check(int(guest.home) != 0, "집이 생기면 들어감")
	var saved: Dictionary = t.gate.to_dict()
	_check(not saved.has("turned_away"), "미룬 사람 수는 더 저장 안 함")
	saved.turned_away = 2
	t.gate.applicants.clear()
	saved.applicants = []
	t.gate.load_dict(saved)
	t.day = 11
	t.gate.morning_plan()
	var first: int = t.gate.waiting()
	t.gate.applicants.clear()
	t.day = 12
	t.gate.morning_plan()
	_check(first >= 4 and t.gate.applicants.is_empty(), "옛 저장에 밀린 2명은 다음 아침에 한 번만 더 옴 (%d명)" % first)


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
	# C-342: 자물쇠는 「지금 직접 앉힌 자리」에만. 칸에서 빼면 풀리고, 저절로 앉은 사람은 안 잠김
	for p in t.book.people:
		t.book.unseat(p)
	t.book.seat_by_hand(hand, int(canteen.uid))
	t.book.unseat(hand)
	_check(not bool(hand.get("seat_lock", false)), "칸에서 빼면 자물쇠도 풀림")
	t.book.apply_seats(t.book.plan_seats(false))
	_check(int(hand.work_pref) != 0 and t.book.locked_people().is_empty(), "뺀 사람을 「빈자리 채우기」로 앉혀도 안 잠김")
	t.book.unseat(hand)
	hand["seat_lock"] = true  # 옛 저장: 빼 둔 사람에게 자물쇠가 남아 있음
	t.book.seat(hand, int(canteen.uid) if t.book.free_seats(canteen) > 0 else int(lumber.uid))
	_check(int(hand.work_pref) != 0 and t.book.locked_people().is_empty(), "옛 저장에 남은 자물쇠도 저절로 앉으면 풀림")
	t.book.unseat(hand)
	t.book.seat_by_hand(hand, int(canteen.uid) if t.book.free_seats(canteen) > 0 else int(lumber.uid))
	var at: Dictionary = t.by_uid(int(hand.work_pref))
	var other: Dictionary = t.book.people.filter(func(p: Dictionary) -> bool: return int(p.work_pref) != int(at.uid))[0]
	_check(t.book.swap_seat(hand, other, at) and not bool(hand.seat_lock) and bool(other.seat_lock), "바꿔 앉히면 새 사람만 잠김")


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
	_check(run.rescue_log.recruit_room("sup").contains("가득"), "게시판 영입 쪽지는 4명 제한만 봄 (%s)" % run.rescue_log.recruit_room("sup"))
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
