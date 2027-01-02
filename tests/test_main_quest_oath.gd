extends SceneTree
## 새 이야기의 메인 퀘스트 「꺼지지 않는 등불」 (C-321): 장 1~4 · ★ 한 줄 고르기 · 남은 일 · 보상 한 번씩 · 놓침 · 「큰길의 주인」 · 옛 저장. 화면 없이.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/test_main_quest_oath.gd

const ROWS: Dictionary = {"h_bram": [2, "archer", "하겐"], "h_brann": [3, "warrior", "브란"], "h_kas": [3, "assassin", "카스"], "h_sera": [3, "archer", "세라"], "h_elin": [3, "healer", "엘린"]}
var _failures: int = 0


func _init() -> void:
	_run("1장은 송곳니 뒤 첫 밤부터 (서장이 덜 끝나도)", _test_open)
	_run("날마다 ★ 한 줄", _test_days)
	_run("못 구한 사람은 남은 일로", _test_leftover)
	_run("밤길의 차례", _test_way)
	_run("하나도 못 해도 장은 넘어감", _test_fail_all)
	_run("남작의 상자", _test_box)
	_run("바르그를 일찍 이김", _test_early)
	_run("큰길의 주인", _test_east)
	_run("옛 저장 옮기기", _test_migrate)
	print("")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


func _run(test_name: String, test: Callable) -> void:
	print("[%s]" % test_name)
	test.call()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


## bran = 서장 (1일 밤 브란 · 2일 밤 하겐, C-320)에서 둘을 구한 것으로
func _story(day: int, skip: bool = true, bran: bool = true) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	if skip:
		TestPreset._skip_opening(run, run.territory)
		if bran:
			_join(run, "h_brann")
			_join(run, "h_bram")
	_at(run, day)
	run.quests.update([] as Array[String])
	return run


## 그날 낮
func _at(run: RunState, day: int) -> void:
	run.prologue = false
	run.night_index = day - 2
	run.night_done = true
	run.territory.day = day


## 그날 밤 (나간 뒤)
func _night(run: RunState, day: int) -> void:
	run.prologue = false
	run.night_index = day - 1
	run.night_done = false
	run.territory.day = day


func _join(run: RunState, named: String) -> void:
	if run.rescue_log.oath_done.has(named):
		return
	run.add_hunter(int(ROWS[named][0]), String(ROWS[named][1]), String(ROWS[named][2]), named, [])
	if not run.rescue_log.oath_done.has(named):
		run.rescue_log.oath_done.append(named)


func _star(run: RunState, at_night: bool = false, nf: Dictionary = {}) -> String:
	return String(run.quests.main_now(nf, at_night).id)


func _left(run: RunState, at_night: bool = false) -> Array:
	return run.quests.main_leftovers({}, at_night).map(func(l: Dictionary) -> String: return String(l.id))


func _update(run: RunState) -> Array[String]:
	var lines: Array[String] = []
	run.quests.update(lines)
	return lines


func _count(lines: Array[String], text: String) -> int:
	return lines.filter(func(l: String) -> bool: return l.contains(text)).size()


func _reload(run: RunState) -> RunState:
	return RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))


func _audit(run: RunState) -> void:
	run.territory.audit.result = {"grade": "B", "done": true, "day": 7}


func _test_open() -> void:
	var run: RunState = _story(2, false)
	_check(run.opening.active() and run.main_quest_stage() == 1, "서장 동안 1단계")
	_join(run, "h_brann")  # 1일 밤 서장에서 구함
	var gold: int = run.territory.gold
	_check(_count(_update(run), "거미줄의 용병") == 0 and run.territory.gold == gold and run.quests.main_done.has("c1a"), "서장에서 구한 브란: 줄 · 금화 없이 끝난 것으로")
	run.rescue_log.open_rescues(2)
	_check(not run.field_flags.has("main:open1"), "송곳니를 잡기 전 밤에는 안 적힘")
	run.field_flags["slain:" + OpeningQuest.FANG_SITE] = true
	_at(run, 3)
	_check(run.main_quest_stage() == 1, "잡은 다음 날 낮은 아직 서장")
	_night(run, 3)
	run.rescue_log.open_rescues(3)
	_check(run.main_quest_stage() == 2 and _star(run, true) == "c1b" and run.opening.active(), "3일 밤: ★ 새벽의 밧줄, 서장은 안 끝남")
	_check(run.quests.main_line({}, true) == "★ 새벽의 밧줄 — 동쪽 교수대에서 카스 구하기".trim_prefix("★ "), "밤 줄: %s" % run.quests.main_line({}, true))
	_check(_count(_update(run), "거미줄의 용병") == 0 and run.territory.gold == gold, "1장이 열려도 브란 완료 줄 · 금화는 안 뜸")
	_at(run, 4)
	var left: Array[Dictionary] = run.quests.main_leftovers()
	_check(not left.is_empty() and bool(left[0].opening), "4일 낮: 남은 일 맨 앞이 서장의 지금 단계")
	_check(String(run.quests.take_chapter().get("id", "")) == "c1" and run.quests.take_chapter().is_empty(), "장 제목 한 번")
	_check(_reload(run).quests.take_chapter().is_empty(), "저장 뒤에도 다시 안 뜸")


func _test_days() -> void:
	var run: RunState = _story(3)
	var audit: AuditLogic = run.territory.audit
	_check(run.quests.sub_label(run.quests.main_now().row) == "카스 구하기" and run.quests.sub_side(run.quests.main_now().row) == "동쪽", "「카스 구하기 · 동쪽」")
	_check(_star(run) == "c1b" and String(run.quests.main_now().goal).begins_with("해 질 녘부터 · "), "3일 낮: 밤 단계 (해 질 녘부터)")
	_check(run.quests.take_say().contains("장부를 훔쳐본 자") and run.quests.take_say() == "", "구출도 까닭 한 줄, 한 번만")
	_night(run, 3)
	_check(_star(run, true) == "c1b", "3일 밤 카스")
	_join(run, "h_kas")
	_check(run.quests.main_line({}, true) == "오늘 밤 할 일은 끝났다. 더 사냥하거나 성으로", "구하면 기다리는 글")
	var wait: String = run.quests.main_line({}, true)
	run.territory.blood = 4
	_check(run.quests.wait_line(wait, {"blood": 5}).begins_with("오늘 밤 할 일은 끝났다. 더 사냥하면: 승급까지 피 15"), "더 사냥할 까닭: 모자란 것 (%s)" % run.quests.wait_line(wait, {"blood": 5}))
	_check(run.quests.wait_line("오늘은 돌아가자") == "오늘은 돌아가자", "다른 기다림 글은 그대로")
	var gold: int = run.territory.gold
	run.night_done = true
	_check(_count(_update(run), "완료: 새벽의 밧줄") == 1 and run.territory.gold == gold, "새벽: 완료 줄 (금화는 장이 끝날 때)")
	_at(run, 4)
	_check(run.quests.take_say() != "" and run.quests.take_say() == "" and _reload(run).quests.take_say() == "", "세바스 한 줄은 한 번")
	audit.studied.assign(AuditLogic.STUDY_ORDER)
	audit.study_day = 6
	_check(_star(run) == "c1r" and run.quests.sub_state("c1p") == "later", "4일 낮: 부서진 포탈 고치기 (C-335) · 잇기는 아직")
	run.territory.gate_building().erase("broken")
	_check(run.quests.sub_state("c1p") == "open", "고치면 「꺼진 포탈 잇기」가 열림")
	_check(_star(run) == "c1l" and String(run.quests.main_now().tonight.id) == "c1c", "그다음 감찰 준비 · 오늘 밤 세라")
	for row: Array in [[4, "c1c", "h_sera"], [5, "c1g", ""], [6, "c1d", ""]]:  # 5일 밤은 검문소 대장 (C-325)
		_night(run, int(row[0]))
		_check(_star(run, true) == String(row[1]), "%d일 밤 %s" % [row[0], row[1]])
		if String(row[2]) != "":
			_join(run, String(row[2]))
		if String(row[1]) == "c1g":
			run.field_flags["slain:e_t5"] = true
	audit.trap = "cleared"
	_at(run, 7)
	_check(_star(run) == "c1e" and _left(run) == ["c1p", "c1l"], "7일: 등불을 든 손님 (남은 일 감찰 준비 %s)" % [_left(run)])
	_audit(run)
	_at(run, 8)
	var lines: Array[String] = _update(run)
	_check(_count(lines, "★ 끝: 1장") == 1 and _count(_update(run), "★ 끝") == 0, "1장 보상 한 번")
	var first: Dictionary = run.sup_list[-1] if not run.sup_list.is_empty() else {}
	_check(run.quests.recruits.is_empty() and run.sup_list.size() == 1 and int(first.star) == 3 and Array(first.fit) == ["lumber_yard"] and first.name == "숲에서 늙은 벌목장 고참"
		and run.sup_why[first.id] == "1장을 끝내고 찾아옴" and _count(lines, "숲에서 늙은 벌목장 고참") == 1, "1장 끝: 고르는 창 없이 ★3 벌목장 고참 %s" % [run.sup_list])
	run.defense.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
	_check(_star(run) == "c2a" and not String(run.quests.main_now().goal).contains("다른 군대"), "8일: 성 앞 방어전")
	run.defense.counter = {"day": 9, "realm": "north", "finale": false}
	_check(String(run.quests.main_now().goal).begins_with("다른 군대부터"), "다른 군대와 겹치면 글이 바뀜")
	run.defense.counter = {}
	run.field_flags["vanguard"] = "held"
	_at(run, 9)
	_check(_star(run) == "c2b", "9일 낮: 환자를 부르는 수녀")
	_night(run, 9)
	_check(_star(run, true) == "c2b", "9일 밤도")
	_join(run, "h_elin")
	_at(run, 10)
	_check(_star(run) == "c2c", "10일: 결전 준비")
	_night(run, 10)
	_check(_star(run, true) == "", "안 고른 밤에는 후보에서 빠짐")
	BaronPlan.pick_prep(run, "powder")
	_check(_star(run, true) == "c2c" and String(run.quests.main_now({}, true).goal) == "북쪽 고개 『남작의 화약 수레』에서 이기기", "북쪽 화약이 메인")
	_check(_star(run, true, {"prep10:powder": true}) == "", "끝낸 그 밤에 바로 넘어감")
	run.field_flags["prep10:powder"] = true
	run.field_flags["varg_road"] = true
	run.baron_front.baron_flag = {"k": 5, "base": 8, "day": 8}
	_at(run, 11)
	lines = _update(run)
	_check(run.quests.stage() == 4 and _star(run) == "c3a" and int(run.baron_front.baron_flag.k) == 5 and _count(lines, "⚑") == 0, "11일: 금니 바르그 · ⚑는 안 물림")
	_night(run, 11)
	var won: Dictionary = {"gate:east": true}
	_check(run.quests.stage(won) == 5 and run.quests.main_line(won, true).begins_with("오늘은 돌아가자") and run.quests.main_leftovers(won, true).is_empty(), "이긴 그 밤: 오늘은 돌아가자")
	run.field_flags["gate:east"] = true
	_at(run, 12)
	_update(run)
	_check(_star(run) == "c4a" and String(run.quests.main_now().tonight.id) == "c4b", "12일 낮: 마지막 저녁")
	run.field_flags["supper12"] = true
	_night(run, 12)
	_check(_star(run, true) == "c4b", "12일 밤: 성문 등을 되찾다")
	_update(run)
	var subs: int = run.quests.main_done.filter(func(id: String) -> bool: return not id.contains(":") and not run.quests.main_table().row(id).is_empty() and int(run.quests.main_table().row(id).sub) > 0).size()
	_check(subs == 14, "끝낸 하위 단계 14 (포탈 고치기까지 · 서장에서 구한 브란은 금화 없음, %d)" % subs)
	_check(run.quests.lamp_clues().size() == 3, "겪은 단서만 (%s)" % [run.quests.lamp_clues()])


func _test_leftover() -> void:
	var run: RunState = _story(3)
	_night(run, 3)
	_check(_star(run, true) == "c1b" and _left(run, true).is_empty(), "3일 밤: ★ 카스")
	run.baron_front.baron_flag = {"k": 4, "base": 8, "day": 8}
	if run.rescue_log.rescue_blocked(RescueData.of("h_kas")):
		_check(String(run.quests.main_now({}, true).goal).begins_with("검문소 앞"), "깃발이 막으면 글이 바뀜")
	else:
		_check(false, "깃발이 검문소 자리에 있어야 함")
	run.baron_front.baron_flag = {}
	_night(run, 4)
	_check(_star(run, true) == "c1c" and _left(run, true) == ["c1b"], "4일 밤: ★ 세라, 카스는 남은 일")
	_audit(run)
	run.field_flags["vanguard"] = "held"
	_at(run, 9)
	_update(run)
	_check(_left(run).has("c1b") and run.quests.stage() == 3, "2장에서도 남아 있음 %s" % [_left(run)])
	_join(run, "h_kas")
	var gold: int = run.territory.gold
	_check(_count(_update(run), "완료: 새벽의 밧줄") == 1 and not _left(run).has("c1b"), "9일에 구하면 그때 완료")
	var late: RunState = _story(4, false)  # 브란은 서장 몫: 못 구한 동안은 서장이 계속됨
	_night(late, 4)
	_check(late.opening.active() and not _left(late, true).has("c1a"), "못 구한 브란은 1장의 남은 일이 아니라 서장에")


## 오늘 새로 열린 것 → 지금 선 땅 → 성에서 가까운 것. 포탈 마을은 그 밤 메인과 같은 쪽
func _test_way() -> void:
	var run: RunState = _story(5)
	run.territory.gate_building().erase("broken")
	_night(run, 5)
	var night: NightMapLogic = run.make_night_map()
	var q: QuestLog = run.quests
	_check(_star(run, true) == "c1g" and _left(run, true) == ["c1b", "c1c", "c1p"], "5일 성: ★ 검문소 대장, 남은 일은 가까운 것부터 (%s)" % [_left(run, true)])
	_check(q.link_site() == "e_t7" and q.sub_goal(q.main_table().row("c1p"), {}, true).begins_with("동쪽 마을로 가서"), "포탈은 검문소 뒤 동쪽 마을 (%s)" % q.link_site())
	night.site = "w_t3"
	_check(_star(run, true) == "c1g" and _left(run, true)[0] == "c1c", "서쪽에 서도 오늘 것이 ★, 남은 일은 서쪽부터 (%s)" % [_left(run, true)])
	run.field_flags["slain:e_t5"] = true
	_check(_star(run, true) == "c1c" and q.main_site() == "w_t6", "다 하고 서쪽이면 세라")
	for at: String in ["e_t1", "e_t3", "e_t5", "e_t6"]:
		night.site = at
		_check(_star(run, true) == "c1b" and q.link_site() == "e_t7", "동쪽을 걷는 내내 카스 (%s)" % at)
	_join(run, "h_kas")
	_check(_star(run, true) == "c1p" and q.main_site() == "e_t7", "동쪽에서 카스까지 구하면 바로 뒤 마을의 포탈")
	night.returned = true
	_check(_star(run, true) == "c1c", "성에서는 가까운 세라부터")
	_night(run, 6)
	night = run.make_night_map()
	_check(_star(run, true) == "c1d" and String(night.map.site(q.main_site()).get("realm", "")) == "east", "6일: 동쪽 상자가 먼저 (%s)" % q.main_site())
	run.baron_front.baron_flag = {"k": 7, "base": 8, "day": 8}
	_check(q.link_site() == "w_t7", "남작군 깃발이 동쪽 마을까지 오면 서쪽")
	run.baron_front.baron_flag = {}
	run.territory.audit.trap = "cleared"
	_audit(run)
	run.field_flags["vanguard"] = "held"
	_at(run, 9)
	_update(run)
	_night(run, 9)
	_check(q.link_site() == "w_t7", "9일 남쪽: 길목의 수도사단이 서 있으면 서쪽 마을")
	run.field_flags["slain:s_t5"] = true
	_check(q.link_site() == "s_t7", "잡았으면 남쪽 마을")


func _test_fail_all() -> void:
	var run: RunState = _story(3)
	run.territory.audit.trap = "missed"
	_audit(run)
	_at(run, 8)
	_update(run)
	_check(run.quests.main_stage == 3 and run.quests.sub_state("c1s") == "closed" and run.quests.sub_state("c1d") == "closed", "감찰만 끝나면 2장 (공부 · 상자 놓침)")
	run.field_flags["vanguard"] = "lost"
	run.field_flags["prep10_pick"] = "none"
	run.field_flags["varg_road"] = true
	_at(run, 11)
	var gold: int = run.territory.gold
	var lines: Array[String] = _update(run)
	_check(run.quests.main_stage == 4 and run.quests.sub_state("c2a") == "closed" and run.quests.sub_state("c2c") == "closed" and _count(lines, "★ 완료") == 0, "3장 · 놓친 것은 금화 없음 (%d → %d)" % [gold, run.territory.gold])
	run.field_flags["gate:east"] = true
	_at(run, 12)
	lines = _update(run)
	_check(run.quests.main_stage == 5 and _count(lines, "★ 끝: 3장") == 1 and ["c1b", "c1c", "c2b"].all(func(id: String) -> bool: return _left(run).has(id)), "4장 · 셋은 남은 일")
	run.field_flags["act_won"] = "east"
	_check(run.quests.sub_state("c4a") == "closed" and run.quests.sub_state("c4b") == "done", "저녁을 안 먹고 이기면 저녁은 놓침")


func _test_box() -> void:
	var run: RunState = _story(6)
	_night(run, 6)
	_check(_star(run, true) == "c1d" and _star(run, true, {"main:box": true}) == "c1b", "치운 그 밤에 바로 넘어감")
	_check(not run.quests.sides.has("sq_baron_trap"), "옛 서브 「남작의 덫」은 시작 안 함")
	run.territory.audit.trap = "missed"
	run.night_done = true
	var gold: int = run.territory.gold
	_check(_count(_update(run), "남작의") == 0 and run.territory.gold == gold and run.quests.main_done.has("closed:c1d") and _star(run) != "c1d", "못 치우면 놓침 · 금화 없음")


func _test_early() -> void:
	var run: RunState = _story(5)
	run.field_flags["gate:east"] = true
	var lines: Array[String] = _update(run)
	_check(run.quests.main_stage == 5 and ["★ 끝: 1장", "★ 끝: 2장", "★ 끝: 3장"].all(func(t: String) -> bool: return _count(lines, t) == 1), "5단계 · 밀린 장 보상 한 번씩")
	var back: RunState = _reload(run)
	_check(_count(_update(back), "★ 끝") == 0, "저장 뒤에도 다시 안 줌")
	_check(String(run.quests.take_chapter().id) == "c4" and run.quests.take_chapter().is_empty(), "장 제목은 지금 장 하나만")
	_at(run, 9)
	_check(run.quests.sub_state("c2a") == "closed", "선발대가 안 오니 방어전은 닫힘")


func _test_east() -> void:
	var run: RunState = _story(8)
	_audit(run)
	run.baron_front.baron_flag = {"k": 6, "base": 8, "day": 8}
	_update(run)
	_check(String(run.quests.sides.get("sq_east", {}).get("status", "")) == "active" and String(run.quests.info("sq_east").progress) == "", "8일부터 「큰길의 주인」")
	run.field_flags["slain:e_t5"] = true
	var k: int = int(run.baron_front.baron_flag.k)
	var lines: Array[String] = _update(run)
	_check(String(run.quests.sides.sq_east.status) == "done" and int(run.baron_front.baron_flag.k) > k and _count(lines, "⚑") == 1, "검문소 대장을 이기면 끝 · ⚑ 뒤로 %s" % [lines])
	var other: RunState = _story(8)
	_audit(other)
	_update(other)
	other.field_flags["gate:east"] = true
	_update(other)
	_check(String(other.quests.sides.sq_east.status) == "passed", "바르그가 먼저면 지나침")


## 표 버전이 없는 저장 (새 이야기, 옛 단계표)
func _old_save(run: RunState, stage: int, done: Array) -> RunState:
	var d: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	d.quests.erase("main_ver")
	d.quests.main_stage = stage
	d.quests.main_done = done
	d.quests.sides = {}
	return RunState.from_dict(run.plan, d)


func _test_migrate() -> void:
	var run: RunState = _story(9)
	_audit(run)
	_join(run, "h_brann")
	_join(run, "h_kas")
	run.field_flags["vanguard"] = "held"
	for i in range(1, 4):
		run.field_flags["clue:east:%d" % i] = true
	run.field_flags["slain:e_t5"] = true
	var old: RunState = _old_save(run, 4, ["m2a", "m2b", "m2", "m3a", "m3b", "m3c", "m3", "new:4"])
	var gold: int = old.territory.gold
	var lines: Array[String] = _update(old)
	_check(old.quests.main_stage == 3 and old.territory.gold == gold and _count(lines, "★") == 0, "흔적으로 4단계였던 저장 → 3단계 · 보상 없음 %s" % [lines])
	_check(String(old.quests.take_chapter().id) == "c2" and old.quests.take_chapter().is_empty(), "장 제목은 지금 장 하나")
	old.field_flags["varg_road"] = true
	_check(_count(_update(old), "★ 끝") == 0, "이미 받은 2장 보상은 다시 안 줌")
	old.field_flags["gate:east"] = true
	_check(_count(_update(old), "★ 끝: 3장") == 1, "안 받은 3장 보상은 한 번")
	var early: RunState = _story(4, false)
	early.field_flags["slain:" + OpeningQuest.FANG_SITE] = true
	early = _old_save(early, 1, [])
	_check(early.opening.active() and early.main_quest_stage() == 2, "길드가 안 끝난 4일 저장도 1장으로")
	_check(_reload(old).quests.main_ver == QuestLog.MAIN_VER, "표 버전 저장")


