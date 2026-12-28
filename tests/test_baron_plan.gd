extends SceneTree
## 새 이야기의 남작 사건 (C-260, 7 ~ 12일) 규칙: 선발대 방어전 · ⚑ 기다림 · 장날 · 준비 핀 · 바르그가 내려옴 · 결전 구성 · 원군. 화면 없이.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_baron_plan.gd

var _failures: int = 0


func _init() -> void:
	_run("8일 새벽: 깃발과 선발대", _test_flag)
	_run("선발대 방어전: 적 수 · 두 웨이브 · 문", _test_vanguard)
	_run("선발대 결과 셋", _test_results)
	_run("거점이 열린 새벽: 포탈 설계도 · 안내", _test_portal_offer)
	_run("장날 10일", _test_market)
	_run("10일 준비 핀", _test_prep)
	_run("바르그가 내려옴", _test_varg)
	_run("결전 구성 · 원군 · 못 온 동료", _test_finale)
	_run("기존 새 게임은 그대로", _test_old)
	_run("저장", _test_save)
	_run("새벽 소식", _test_dawn)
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


## 서장이 끝난 새 이야기의 n일
func _story(day: int, story: bool = true, mates: Array = ["h_bram", "h_brann"]) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	run.oath_story = story
	TestPreset._skip_opening(run, run.territory)
	run.night_index = day - 1
	run.territory.day = day
	run.levels["lord"] = 6
	run.territory.buildings.append({"id": "hunters_guild", "days_left": 0, "level": 3, "uid": 9001, "pos": Vector2i(0, 0), "assigned": ""})
	for named: String in mates:
		var row: Dictionary = {"h_bram": [2, "archer", "브람"], "h_brann": [3, "warrior", "브란"], "h_kas": [3, "assassin", "카스"], "h_sera": [3, "archer", "세라"], "h_elin": [3, "healer", "엘린"]}
		run.add_hunter(int(row[named][0]), String(row[named][1]), String(row[named][2]), named, [])
		if not run.oath_done.has(named):
			run.oath_done.append(named)
	return run


func _dawn(run: RunState, day: int, expanded: bool = false) -> Array[String]:
	var notes: Array[String] = []
	run._baron_dawn(day, expanded, notes)
	return notes


func _test_flag() -> void:
	var run: RunState = _story(8)
	run.territory.audit.result = {"grade": "A", "done": true, "day": 7}
	_check(_dawn(run, 7).is_empty() and run.baron_flag.is_empty(), "7일까지는 깃발 없음")
	var notes: Array[String] = _dawn(run, 8)
	_check(int(run.baron_flag.get("k", 0)) == 8 and "".join(notes).contains("창을 보냈군요"), "감찰 A여도 8일 새벽에 8칸")
	_check(bool(run.counter.get("vanguard", false)) and int(run.counter.day) == 8 and run.territory.reasons.defense_advice == "due", "오늘 밤 선발대 · 방어 시설 권유")
	_dawn(run, 9)
	_check(int(run.baron_flag.k) == 8, "9일 새벽: 깃발이 서 있음")
	_dawn(run, 10)
	_check(int(run.baron_flag.k) < 8, "10일 새벽부터 걸어옴 (%d칸)" % int(run.baron_flag.k))
	var low: RunState = _story(8)
	low.territory.audit.result = {"grade": "C", "done": true, "day": 7}
	low.counter = {"day": 9, "realm": "north", "finale": false}
	_dawn(low, 8)
	_check(int(low.baron_flag.k) == 7 and not bool(low.counter.get("vanguard", false)), "C면 7칸 · 다른 반격이 잡혀 있으면 미룸")
	low.counter = {}
	_dawn(low, 9)
	_check(bool(low.counter.get("vanguard", false)) and int(low.counter.day) == 9, "빈 밤에 다시 잡힘")


func _test_vanguard() -> void:
	var run: RunState = _story(8)
	var size: Callable = func(grade: String, orders: bool) -> int:
		run.territory.audit.result = {"grade": grade, "done": true, "day": 7}
		run.field_flags.erase("audit7:orders")
		if orders:
			run.field_flags["audit7:orders"] = true
		return BaronPlan.vanguard_count(run)
	_check(size.call("B", false) == 3 and size.call("A", false) == 2 and size.call("C", false) == 4 and size.call("B", true) == 2 and size.call("S", true) == 2 and size.call("C", true) == 3, "적 수: B 3 · A 2 · C 4 · 명령서 −1 · 가장 적어도 2")
	size.call("B", false)
	run.field_flags["audit7:powder"] = true
	run.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
	run.night_index = 6
	_check(run.vanguard_tonight() and run.defense_wave_count() == 2 and run.counter_text().contains("선발대"), "오늘 밤 = 선발대, 두 웨이브 (%s)" % run.counter_text())
	run.start_hunters({})
	_check((run.hunters.waves as Array).size() == 2 and bool(run.hunters.prep.get("trap", false)), "두 웨이브 · 화약 자국을 봤으면 덫이 깔림")
	var enc: EncounterData = run.hunters_encounter()
	var logic: DarkBattleLogic = run.dark_defense(enc, 5)
	_check(enc.title.contains("남작의 선발대") and logic.door_limit() == 2 and logic.waves_total() == 2, "문에 둘이 닿으면 짐 (%s)" % enc.title)
	logic.start()
	logic.door_hits = 2
	logic.step()
	_check(logic.get_result() == BattleOutcome.Result.DEFEAT, "둘이 닿음 = 못 막음")


func _finish(held: int) -> RunState:
	var run: RunState = _story(8)
	run.territory.audit.result = {"grade": "B", "done": true, "day": 7}
	run.night_index = 6
	run.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
	run.start_hunters({})
	for i in held:
		run.hunters_battle_done(BattleOutcome.Result.VICTORY)
	run.finish_hunters()
	return run


## 거점이 새로 열린 새벽: 포탈 설계도 · 안내 글은 실제 출발할 수 있는지에 맞춤 (C-320)
func _test_portal_offer() -> void:
	var run: RunState = _finish(2)
	_check(run.territory.blueprints.has("portal"), "선발대를 이기면 포탈 설계도")
	_check(run.deploy_options().size() == 1 and run._base_start_text("e_t14", "").begins_with("성의 포탈을 고치면"), "포탈이 없으면 성에서만 출발 · 글도 그렇게")
	run.territory.buildings.append({"id": "portal", "uid": 9901, "level": 1, "days_left": 0, "assigned": "", "cell": Vector2i(1, 1)})
	_check(run.deploy_options().size() > 1 and run._base_start_text("e_t14", "").begins_with("이제 "), "포탈을 고치면 거점에서 출발")


func _test_results() -> void:
	var won: RunState = _finish(2)
	_check(won.field_flags.get("vanguard") == "held" and won.field_flags.has("base_open:e_t7") and won.act_over == "" and won.counter.is_empty(), "둘 다 막음: 7칸 거점이 열림")
	_check("".join(won.last_night.notes).contains("이틀이면 본대가 온다"), "달아나던 병사의 한마디")
	for held: int in [1, 0]:
		var lost: RunState = _finish(held)
		_check(lost.field_flags.get("vanguard") == "lost" and lost.act_over == "" and not lost.field_flags.has("base_open:e_t7"), "%d웨이브만 막음: 게임 오버 아님 · 거점은 안 열림" % held)
	var away: RunState = _story(8)
	away.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
	away._finish_counter(0, {})
	_check(away.field_flags.get("vanguard") == "lost" and away.act_over == "", "사냥을 나가도 이야기는 이어짐")


func _test_market() -> void:
	var run: RunState = _story(10)
	var rs: ReasonEvents = run.territory.reasons
	_check(rs.market_days().has(10) and not rs.market_days().has(11), "둘째 장날 = 10일")
	for how: String in ["held", "lost"]:
		var t: TerritoryLogic = _story(10).territory
		if not t.shop.built():
			var warn: Array[String] = []
			TestPreset._build(t, {"id": "shop", "count": 1}, warn)
		t.reasons.baron_seen = true
		t.reasons.vanguard = how
		var lines: Array[String] = []
		t.reasons.start_day(10, lines)
		_check(t.reasons.market_blocked(10) == (how == "lost" and t.shop.built()), "선발대 %s → 10일 장날 %s" % [how, "막힘" if t.reasons.market_blocked(10) else "섬"])


func _test_prep() -> void:
	var run: RunState = _story(10)
	run.night_index = 9
	_check(BaronPlan.prep_due(run), "10일 해 질 녘에 물음")
	for id: String in ["powder", "wolf", "bond:h_brann"]:
		run.field_flags.erase("prep10_pick")
		BaronPlan.pick_prep(run, id)
		_check(not BaronPlan.prep_due(run), "한 번만 고름 (%s)" % id)
		var night: NightMapLogic = run.make_night_map()
		_check(BaronPlan.prep_pins(night.flags)[0].site == "n_t4" and BaronPlan.prep_pins(night.flags).size() == (3 if id.begins_with("bond") else 2), "북쪽 화약이 늘 맨 앞, 옆길은 늑대%s" % (" · 부탁" if id.begins_with("bond") else ""))
		var info: Dictionary = BaronPlan.prep_pin(night.flags, id.get_slice(":", 0))
		var pin: Dictionary = night.pin_at(String(info.site))
		_check(String(pin.get("prep", "")) == id.get_slice(":", 0) and night.is_battle_pin(pin) and pin.level > 0, "%s → %s에 「%s」" % [id, info.site, pin.get("title", "")])
		night.site = String(info.site)
		night._request_pin_battle(pin)
		_check(night._battle.size() > 0 and (night._battle.dark_mult as Array).size() == 2, "전투가 열림")
		night.resolve_battle(BattleOutcome.Result.VICTORY)
		_check(night.flags.has("prep10:" + id.get_slice(":", 0)) and BaronPlan.prep_pin(night.flags, id.get_slice(":", 0)).is_empty(), "이기면 준비가 끝남")
	BaronPlan.pick_prep(run, "none")
	_check(BaronPlan.prep_pin(run.field_flags).is_empty(), "안 골라도 됨")


func _test_varg() -> void:
	var run: RunState = _story(11)
	run.baron_flag = {"k": 8, "base": 8, "day": 8}
	run.field_flags["vanguard"] = "lost"
	_check(not "".join(_dawn(run, 10, true)).contains("바르그"), "10일 새벽엔 아직")
	_check("".join(_dawn(run, 11, true)).contains("바르그가 제 성을 비우고") and run.field_flags.has("base_open:e_t14"), "10일 밤이 지나면 14칸 거점이 열림")
	_check(run._base_start_text("e_t14", "").begins_with("이제 ") and run.territory.blueprints.has("portal"), "바르그가 내려온 길은 포탈 없이도 출발 (C-325) · 글도 그렇게")
	run.night_index = 10
	var night: NightMapLogic = run.make_night_map()
	_check(night.strong_lock_reason("e_t17") == "" and night.home_targets().has("e_t14"), "흔적 없이도 바르그에게 · 14칸에서 출발")
	var pin: Dictionary = night.pin_at("e_t17")
	_check(int(pin.level) == BaronPlan.rules().varg_level, "바르그 레벨 %d" % int(pin.get("level", 0)))
	_check(night.strong_lock_reason("n_t17") != "", "다른 문지기는 그대로 잠김")


func _test_finale() -> void:
	var run: RunState = _story(12, true, ["h_bram", "h_brann", "h_kas"])
	run.night_index = 11
	run.realm_rage = {"west": 80, "south": 80, "north": 80, "east": 80}
	run.field_flags["gate:east"] = true
	_check(BaronPlan.supper_due(run), "12일 저녁: 결전에 나가기 전 마지막 저녁")
	run.field_flags["prep10:powder"] = true
	run.field_flags["prep10:wolf"] = true
	run.field_flags["prep10:bond"] = "h_kas"
	var night: NightMapLogic = run.make_night_map()
	var core: String = night.map.sites_by_role("core", "east")[0]
	night.site = core
	var pin: Dictionary = night.pin_at(core)
	_check(pin.battles == ["empire_scout|road_patrol|crossbowman", "bandit_raider|road_patrol", "baron|crossbowman"], "세 판 구성 (화약병이 빠짐) %s" % str(pin.battles))
	var asked: Array = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	night.act("finale")
	_check(asked.size() == 1 and asked[0].dark_stage == "finale_1" and not (asked[0].reserves as Array).has("were_scout"), "1판: 바깥뜰 · 늑대는 아직 (%s)" % [asked])
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	if asked.size() < 2:
		night._request_pin_battle(night.pin_at(core))
	var enc: EncounterData = run.night_encounter(asked[-1])
	var logic: DarkBattleLogic = run.dark_battle(enc, 3)
	logic.start()
	logic.witness_escaped = 1
	logic._result = BattleOutcome.Result.VICTORY
	night.add_battle_loot(logic)
	_check(String(night.pin_at(core).battles[2]).ends_with("|road_patrol"), "안뜰의 목격자를 놓치면 마지막 판 적 +1")
	night.resolve_battle(BattleOutcome.Result.VICTORY)
	if asked.size() < 3:
		night._request_pin_battle(night.pin_at(core))
	_check(asked[-1].dark_stage == "finale_lamp" and asked[-1].reserves == ["were_scout"], "3판: 성문 등 무대 · 늑대인간 원군")
	enc = run.night_encounter(asked[-1])
	_check(enc.gimmicks and enc.bond == "h_kas", "장치 켜짐 · 부탁을 들어 준 동료 = 카스")
	logic = run.dark_battle(enc, 3)
	logic.start()
	_check(logic.gimmick is GimmickLamp and logic.stage_units.any(func(u: DarkUnit) -> bool: return u.is_ally() and u.data.id == RunState.RESERVE_GUEST_ID), "원군이 실제로 우리 편에 섬")
	var here: int = enc.party.filter(func(u: UnitData) -> bool: return run.named_of(u.id) != "").size()
	_check(here + enc.absent.size() == 3, "나온 동료 %d + 못 온 동료 %d = 셋" % [here, enc.absent.size()])
	for u: DarkUnit in logic.stage_units:
		if u.is_ally() and u.data.id != RunState.RESERVE_GUEST_ID:
			_check(GimmickLamp.VOWS.has(run.named_of(u.data.id)) and GimmickLamp.named(u) == run.named_of(u.data.id), "%s: 제 약속" % u.get_display_name())


func _test_old() -> void:
	var run: RunState = _story(8, false)
	run.territory.audit.result = {"grade": "A", "done": true, "day": 7}
	_dawn(run, 8)
	_check(run.baron_flag.is_empty() and run.counter.is_empty(), "옛 이야기: 감찰 A면 10일 · 선발대 없음")
	_check(run.territory.reasons.market_days().has(11), "옛 이야기: 장날 11일")
	run.field_flags["gate:east"] = true
	run.night_index = 11
	var night: NightMapLogic = run.make_night_map()
	var pin: Dictionary = night.pin_at(night.map.sites_by_role("core", "east")[0])
	_check(int(pin.level) == 12 and String(pin.battles[2]) == "road_patrol|baron|crossbowman", "옛 이야기: 결전 그대로")
	_check(not BaronPlan.prep_due(run) and not BaronPlan.supper_due(run), "준비 · 저녁 없음")


func _test_dawn() -> void:
	var run: RunState = _story(4, true, ["h_bram"])
	_check("".join(BaronPlan.dawn_lines(run, 3)).contains("하나 매단답니다") and BaronPlan.dawn_lines(run, 3).is_empty(), "3일: 교수형 소문 한 번")
	run.add_hunter(3, "assassin", "카스", "h_kas", [])
	run.add_hunter(3, "archer", "세라", "h_sera", [])
	var said: String = "".join(BaronPlan.dawn_lines(run, 6))
	_check(said.contains("받는 사람 칸만 긁혀") and said.contains("태양 도장") and said.contains("마차가 두 대"), "카스의 장부 · 세라의 수배서 · 마차 두 대")
	_check("".join(BaronPlan.dawn_lines(run, 10)).contains("북쪽 고개"), "10일: 화약 수레 소문")
	var notes: Array = []
	var old: RunState = _story(4, false)
	old._rescue_dawn(4, notes)
	_check(notes.is_empty(), "옛 이야기에는 없음")
	run.field_flags["gate:east"] = true
	run.field_flags.erase("clue:east:1")
	_check(run.main_quest_stage() == 5, "바르그 뒤 = 마지막 목표")
	run.field_flags.erase("gate:east")
	run.territory.audit.result = {"done": true, "grade": "B", "day": 7}
	run.field_flags["varg_road"] = true
	_check(run.main_quest_stage() == 4, "바르그가 내려오면 흔적 없이도 「금니의 장부」")


func _test_save() -> void:
	var run: RunState = _story(8)
	run.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
	run.territory.reasons.vanguard = "wait"
	run.field_flags["prep10_pick"] = "bond:h_brann"
	var copy: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(bool(copy.counter.vanguard) and copy.territory.reasons.vanguard == "wait" and copy.field_flags.prep10_pick == "bond:h_brann", "선발대 · 준비가 저장됨")
