extends SceneTree
## 1막 밤 지도의 순서 (C-325): 땅은 다 열림 · 메인 전투에서 지면 이야기 날짜가 하루 밀림 · 저장 · 옛 이야기는 그대로.
## 실행: Godot --headless --path . --script res://tests/test_act1_order.gd

var _failures: int = 0


func _init() -> void:
	_test_open()
	_test_delay()
	_test_no_delay()
	print("\n실패 %d개" % _failures if _failures > 0 else "\n모두 통과")
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, label: String) -> void:
	if not cond:
		_failures += 1
	print("  ok   " if cond else "  FAIL ", label)


func _run_at(day: int) -> RunState:
	var plan: RunPlan = load("res://data/run/stage1_field.tres")
	var run := RunState.new(plan)
	run.rng.seed = 5
	run.start()
	run.opening.skip()
	run.field_flags["slain:w_t5"] = true
	run.prologue = false
	run.night_index = day - 1
	run.rescue_log.oath_done.append_array(["h_brann", "h_bram"])
	run.rescue_log.oath_scenes.clear()
	return run


func _night(run: RunState) -> NightMapLogic:
	run.departed = true
	run.night_done = false
	return run.make_night_map()


func _lose(run: RunState, at: String) -> Array:
	var night: NightMapLogic = _night(run)
	night.site = at
	night.fight.request_pin_battle(night.pin_at(at))
	night.fight.battle["dark_kind"] = "night"
	night.fight.resolve_battle(BattleOutcome.Result.DEFEAT)
	var saved: NightMapLogic = NightMapLogic.from_dict(JSON.parse_string(JSON.stringify(night.to_dict())), load("res://data/field/rules.tres"))
	_check(night.returned and saved.main_lost, "%s에서 지고 돌아옴 (저장해도 남음)" % at)
	run.end_night_map(saved)
	return run.last_night.notes


func _test_open() -> void:
	print("[열린 땅]")
	var night: NightMapLogic = _night(_run_at(3))
	_check(night.map.sites.all(func(s: Dictionary) -> bool: return night.site_open(String(s.id)) or String(s.kind) == "hidden" or night.band_of(String(s.id)) > 1), "첫날부터 1막 원 안의 자리가 다 열림")


func _test_delay() -> void:
	print("[지면 하루 미룸]")
	var run: RunState = _run_at(4)
	var base: TerritoryRules = load("res://data/territory/rules.tres")
	var notes: Array = _lose(run, "w_t6")
	_check(run.rescue_log.story_delays == [5] and notes.any(func(n: String) -> bool: return n.contains("하루 밀림")), "4일 세라에게서 지면 5일부터 하루 밀림")
	_check(run.territory.rules.audit_day == base.audit_day + 1 and base.audit_day == 7 and run.territory.rules.audit_trap_day == base.audit_trap_day + 1, "감찰 8일 · 상자 7일, 원본 규칙은 그대로")
	_check(run.rescue_log.story_date(4) == 4 and run.rescue_log.story_date(5) == 6 and run.rescue_log.story_date(10) == 11 and run.rescue_log.story_night(5) == 4 and run.rescue_log.story_night(6) == 5, "지난 날은 그대로, 앞날만")
	_check(run.rescue_log.story_text("감찰 장부 채우기 (7일 18:00까지) 10일 밤") == "감찰 장부 채우기 (8일 18:00까지) 11일 밤", "글의 날짜도")
	run.night_index = 4
	_night(run)
	_check(String(run.quests.main_now({}, true).id) != "c1g", "5일 밤은 아직 4일 이야기 (%s)" % run.quests.main_now({}, true).id)
	var copy: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.rescue_log.story_delays == [5] and copy.territory.rules.audit_day == base.audit_day + 1, "저장 · 불러오기")
	notes = _lose(run, "w_t6")
	_check(run.rescue_log.story_delays == [5, 6] and run.territory.rules.audit_day == base.audit_day + 2 and run.rescue_log.story_night(6) == 4, "또 지면 또 하루")


func _test_no_delay() -> void:
	print("[안 미루는 밤]")
	var run: RunState = _run_at(4)
	run.rescue_log.oath_done.append("h_sera")
	_lose(run, "w_t3")
	_check(run.rescue_log.story_delays.is_empty(), "메인을 이긴 뒤 다른 데서 지면 그대로")
	run = _run_at(4)
	run.end_night_map(_night(run))
	_check(run.rescue_log.story_delays.is_empty(), "스스로 돌아온 밤은 그대로")
	run = _run_at(6)
	_lose(run, "w_t3")
	_check(run.rescue_log.story_delays.is_empty(), "전투가 없는 6일은 그대로")
