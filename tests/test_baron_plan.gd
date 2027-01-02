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
	_run("광장 축제: 묻는 밤 · 안 묻는 밤", _test_festival)
	_run("결전 구성 · 원군 · 못 온 동료", _test_finale)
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
func _story(day: int, mates: Array = ["h_bram", "h_brann"]) -> RunState:
	var run := RunState.new(load("res://data/run/stage1_field.tres"))
	run.rng.seed = 7
	run.start()
	TestPreset._skip_opening(run, run.territory)
	run.night_index = day - 1
	run.territory.day = day
	run.levels["lord"] = 6
	run.territory.buildings.append({"id": "hunters_guild", "days_left": 0, "level": 3, "uid": 9001, "pos": Vector2i(0, 0), "assigned": ""})
	for named: String in mates:
		var row: Dictionary = {"h_bram": [2, "archer", "하겐"], "h_brann": [3, "warrior", "브란"], "h_kas": [3, "assassin", "카스"], "h_sera": [3, "archer", "세라"], "h_elin": [3, "healer", "엘린"]}
		run.add_hunter(int(row[named][0]), String(row[named][1]), String(row[named][2]), named, [])
		if not run.rescue_log.oath_done.has(named):
			run.rescue_log.oath_done.append(named)
	return run


func _dawn(run: RunState, day: int, expanded: bool = false) -> Array[String]:
	var notes: Array[String] = []
	run.baron_front.baron_dawn(day, expanded, notes)
	return notes


func _test_festival() -> void:
	var ask: Callable = func(day: int, late: bool, change: Callable) -> bool:
		var run: RunState = _story(day)
		if late:
			run.rescue_log.delay_story(3)
		var t: TerritoryLogic = run.territory
		t.rules = t.rules.duplicate()
		t.rules.festival_chance = 0.0
		t.buildings.append({"id": "plaza", "days_left": 0, "level": 1, "uid": 9002, "pos": Vector2i(4, 4), "assigned": ""})
		change.call(run)
		return t.life.roll_festival(BaronPlan.must_go_out(run))
	var as_is: Callable = func(_run: RunState) -> void: pass
	var sure: Callable = func(run: RunState) -> void: run.territory.rules.festival_chance = 1.0
	_check(ask.call(9, false, as_is), "9일: 주사위 없이 반드시")
	_check(not ask.call(9, true, as_is) and ask.call(10, true, as_is), "하루 밀린 판: 9일이 아니라 10일")
	_check(not ask.call(9, false, func(run: RunState) -> void: run.territory.buildings.pop_back()), "광장이 없으면 9일에도 안 물음")
	_check(not ask.call(9, false, func(run: RunState) -> void: run.territory.secret.hunters_tonight = true), "9일에 성을 지키는 밤이 겹치면 안 물음")
	_check(not ask.call(5, false, as_is) and ask.call(5, false, sure), "다른 날은 확률대로")
	for day: int in [6, 7, 10]:
		_check(not ask.call(day, false, sure), "%d일: 안 물음" % day)
		_check(not ask.call(day + 1, true, sure), "하루 밀린 판의 %d일: 안 물음" % (day + 1))
	_check(not ask.call(5, false, func(run: RunState) -> void:
		sure.call(run)
		run.opening.skipped = false
		run.opening.done.clear()), "서장 중: 안 물음")
	_check(not ask.call(11, false, func(run: RunState) -> void:
		sure.call(run)
		run.field_flags[Flags.VARG_ROAD] = true), "바르그가 내려온 뒤: 안 물음")
	_check(ask.call(13, false, func(run: RunState) -> void:
		sure.call(run)
		run.field_flags[Flags.VARG_ROAD] = true
		run.field_flags[Flags.ACT_WON] = true), "1막이 끝난 뒤: 다시 물음")


func _test_flag() -> void:
	var run: RunState = _story(8)
	run.territory.audit.result = {"grade": "A", "done": true, "day": 7}
	_check(_dawn(run, 7).is_empty() and run.baron_front.baron_flag.is_empty(), "7일까지는 깃발 없음")
	var notes: Array[String] = _dawn(run, 8)
	_check(int(run.baron_front.baron_flag.get("k", 0)) == 8 and "".join(notes).contains("창을 보냈군요"), "감찰 A여도 8일 새벽에 8칸")
	_check(_card(notes) == ["오늘 밤", "남작의 선발대가 성 앞까지 옵니다", "defense"] and String(DawnAlerts.pick(notes)[0].sub).contains("땅을 되찾으러"), "8일 결산 창 카드: 까닭까지")
	_check(bool(run.defense.counter.get("vanguard", false)) and int(run.defense.counter.day) == 8 and run.territory.reasons.defense_advice == "due", "오늘 밤 선발대 · 방어 시설 권유")
	run.field_flags["vanguard"] = "held"
	run.defense.counter = {}
	_check(_card(_dawn(run, 9)).is_empty(), "막은 뒤 새벽엔 카드 없음")
	_check(int(run.baron_front.baron_flag.k) == 8, "9일 새벽: 깃발이 서 있음")
	_dawn(run, 10)
	_check(int(run.baron_front.baron_flag.k) < 8, "10일 새벽부터 걸어옴 (%d칸)" % int(run.baron_front.baron_flag.k))
	var low: RunState = _story(8)
	low.territory.audit.result = {"grade": "C", "done": true, "day": 7}
	low.defense.counter = {"day": 9, "realm": "north", "finale": false}
	var wait: Array[String] = _dawn(low, 8)
	_check("".join(wait).contains("그다음 밤에") and not "".join(wait).contains("오늘 밤") and _card(wait).is_empty(), "겹친 날: 「그다음 밤에」 · 카드 없음")
	_check(int(low.baron_front.baron_flag.k) == 7 and not bool(low.defense.counter.get("vanguard", false)), "C면 7칸 · 다른 반격이 잡혀 있으면 미룸")
	low.defense.counter = {}
	_check(_card(_dawn(low, 9)).size() == 3, "정말 오는 날 새벽에 카드")
	_check(bool(low.defense.counter.get("vanguard", false)) and int(low.defense.counter.day) == 9, "빈 밤에 다시 잡힘")
	var church: RunState = _story(8)  # 교단의 진격이 그날 밤이면 선발대는 다음 밤
	church.territory.audit.result = {"grade": "B", "done": true, "day": 7}
	church.territory.secret.crusade_day = 8
	var both: Array[String] = _dawn(church, 8)
	_check("".join(both).contains("그다음 밤에") and _card(both).is_empty(), "교단과 겹친 날도 「그다음 밤에」")
	church.territory.secret.crusade_day = -1
	_check(_card(_dawn(church, 9)).size() == 3, "교단이 지나간 새벽에 카드")


## 선발대 카드의 [꼬리표, 제목, 갈 곳] (없으면 [])
func _card(notes: Array[String]) -> Array:
	for a: Dictionary in DawnAlerts.pick(notes):
		if String(a.title).contains("선발대"):
			return [a.tag, a.title, a.go]
	return []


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
	run.defense.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
	run.night_index = 6
	_check(run.defense.vanguard_tonight() and run.defense.defense_wave_count() == 2 and run.defense.counter_text().contains("선발대"), "오늘 밤 = 선발대, 두 웨이브 (%s)" % run.defense.counter_text())
	run.defense.start_hunters({})
	_check((run.defense.hunters.waves as Array).size() == 2 and bool(run.defense.hunters.prep.get("trap", false)), "두 웨이브 · 화약 자국을 봤으면 덫이 깔림")
	var enc: EncounterData = run.defense.hunters_encounter()
	var logic: DarkBattleLogic = run.defense.dark_defense(enc, 5)
	_check(enc.title.contains("남작의 선발대") and logic.door_limit() == 2 and logic.waves_total() == 2, "문에 둘이 닿으면 짐 (%s)" % enc.title)
	logic.start()
	logic.door_hits = 2
	logic.step()
	_check(logic.get_result() == BattleOutcome.Result.DEFEAT, "둘이 닿음 = 못 막음")


func _finish(held: int) -> RunState:
	var run: RunState = _story(8)
	run.territory.audit.result = {"grade": "B", "done": true, "day": 7}
	run.night_index = 6
	run.defense.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
	run.defense.start_hunters({})
	for i in held:
		run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY)
	run.defense.finish_hunters()
	return run


## 이야기가 거점을 열어 주면 성의 부서진 포탈도 같이 고쳐져 켜짐 (C-335)
func _test_portal_offer() -> void:
	var run: RunState = _finish(2)
	_check(run.territory.gate_whole() and run.territory.gate_lit, "선발대를 이기면 성의 포탈이 켜짐")
	_check(run.deploy_options().size() == 2 and run.base_start_text("e_t7", "").begins_with("이제 "), "차지한 거점에서 출발 · 글도 그렇게")


func _test_results() -> void:
	var won: RunState = _finish(2)
	_check(won.field_flags.get("vanguard") == "held" and won.field_flags.has("base_open:e_t7") and won.act_over == "" and won.defense.counter.is_empty(), "둘 다 막음: 7칸 거점이 열림")
	_check("".join(won.last_night.notes).contains("이틀이면 본대가 온다"), "달아나던 병사의 한마디")
	for held: int in [1, 0]:
		var lost: RunState = _finish(held)
		_check(lost.field_flags.get("vanguard") == "lost" and lost.act_over == "conquered:east" and not lost.field_flags.has("base_open:e_t7") and not "".join(lost.last_night.notes).contains("이틀이면"), "%d웨이브만 막음: 1막 끝 (함락) · 거점은 안 열림" % held)
	var away: RunState = _story(8)
	away.defense.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
	away.defense.finish_counter(0, {})
	_check(away.field_flags.get("vanguard") == "lost" and away.act_over == "conquered:east", "하나도 못 막으면 끝")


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
		_check(FinalePlan.prep_pins(night.flags)[0].site == "n_t4" and FinalePlan.prep_pins(night.flags).size() == (3 if id.begins_with("bond") else 2), "북쪽 화약이 늘 맨 앞, 옆길은 늑대%s" % (" · 부탁" if id.begins_with("bond") else ""))
		var info: Dictionary = FinalePlan.prep_pin(night.flags, id.get_slice(":", 0))
		if id == "wolf":  # 서 8칸은 1막 원 바깥: 안쪽의 가장 가까운 칸으로
			for at: String in night.pins:
				if String((night.pins[at] as Dictionary).get("prep", "")) == "wolf":
					info.site = at
		var pin: Dictionary = night.pin_at(String(info.site))
		_check(String(pin.get("prep", "")) == id.get_slice(":", 0) and night.is_battle_pin(pin) and pin.level > 0, "%s → %s에 「%s」" % [id, info.site, pin.get("title", "")])
		night.site = String(info.site)
		night.fight.request_pin_battle(pin)
		_check(night.fight.battle.size() > 0 and (night.fight.battle.dark_mult as Array).size() == 2, "전투가 열림")
		night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
		_check(night.flags.has("prep10:" + id.get_slice(":", 0)) and FinalePlan.prep_pin(night.flags, id.get_slice(":", 0)).is_empty(), "이기면 준비가 끝남")
	_test_road()
	BaronPlan.pick_prep(run, "none")
	_check(FinalePlan.prep_pin(run.field_flags).is_empty(), "안 골라도 됨")


## 자애 · 공포의 10일 옆길: 늑대 대신 그 길의 일, 이긴 자리에서 하나를 고름, 이틀을 넘기면 뒤탈
func _test_road() -> void:
	for road: String in ["love", "fear"]:
		for id: String in TerritoryRules.new().road10[road].after:
			var run: RunState = _story(10)
			run.night_index = 9
			run.territory.rule_scale = 40 if road == "love" else -40
			BaronPlan.pick_prep(run, "powder")
			run.field_flags["held:" + String(TerritoryRules.new().road10[road].site)] = true  # 이미 지나간 칸이라도 섬
			run.territory.rule_scale = 0  # 그 뒤 저울이 바뀌어도 그대로
			var night: NightMapLogic = run.make_night_map()
			var pins: Array[Dictionary] = FinalePlan.prep_pins(night.flags)
			_check(pins.size() == 2 and pins[1].id == road, "%s: 화약과 그 길의 옆길" % road)
			night.site = String(pins[1].site)
			night.fight.request_pin_battle(night.pin_at(night.site))
			night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
			var row: Dictionary = night.site_work.pin_options().filter(func(o: Dictionary) -> bool: return o.id == "road:" + id)[0]
			_check(night.choice_asking() and night.site_work.act("leave") == "" and night.site_work.pin_options().size() == 2, "이긴 뒤 꼭 하나를 고름: %s" % row.label)
			var before: int = night.suspicion - night.suspicion_cut
			var fx: Dictionary = run.territory.rules.road10[road].after[id]
			_check(night.site_work.act("road:" + id) != "" and not night.choice_asking() and night.suspicion - night.suspicion_cut - before == int(fx.get("suspicion", 0)), "%s:%s 의심 %+d" % [road, id, int(fx.get("suspicion", 0))])
			_check(is_equal_approx(FinalePlan.road_soft(night.flags, 2), float(fx.get("baron", 1.0))) and FinalePlan.road_soft(night.flags, 1) == 1.0, "결전 셋째 판 HP 배율")
			run.field_flags.merge(night.flags, true)
			_check(BaronPlan.road_dawn(run, 12).is_empty(), "해냈으면 뒤탈 없음")
		var late: RunState = _story(10)
		late.night_index = 8  # 10일 해 질 녘
		late.territory.rule_scale = 40 if road == "love" else -40
		BaronPlan.pick_prep(late, "powder")
		var people: int = late.territory.book.people.size()
		_check(BaronPlan.road_dawn(late, 11).is_empty(), "하룻밤은 기다려 줌")
		var said: Array[String] = BaronPlan.road_dawn(late, 12)
		_check(said.size() == 1 and late.territory.suspicion > 0 and late.territory.book.people.size() == people - (1 if road == "love" and people > 1 else 0) and FinalePlan.prep_pin(late.field_flags, road).is_empty(), "%s: 이틀을 넘기면 %s" % [road, said])


func _test_varg() -> void:
	var run: RunState = _story(11)
	run.baron_front.baron_flag = {"k": 8, "base": 8, "day": 8}
	run.field_flags["vanguard"] = "lost"
	_check(not "".join(_dawn(run, 10, true)).contains("바르그"), "10일 새벽엔 아직")
	_check("".join(_dawn(run, 11, true)).contains("바르그가 제 성을 비우고") and run.field_flags.has("base_open:e_t14"), "10일 밤이 지나면 14칸 거점이 열림")
	_check(run.base_start_text("e_t14", "").begins_with("이제 ") and run.territory.gate_lit, "바르그가 내려온 길: 성의 포탈이 켜져 거기서 출발 (C-325 · C-335)")
	run.night_index = 10
	var night: NightMapLogic = run.make_night_map()
	_check(night.strong_lock_reason("e_t17") == "" and night.home_targets().has("e_t14"), "흔적 없이도 바르그에게 · 14칸에서 출발")
	var pin: Dictionary = night.pin_at("e_t17")
	_check(int(pin.level) == BaronRules.kept().varg_level, "바르그 레벨 %d" % int(pin.get("level", 0)))
	_check(night.strong_lock_reason("n_t17") != "", "다른 문지기는 그대로 잠김")


func _test_finale() -> void:
	var run: RunState = _story(12, ["h_bram", "h_brann", "h_kas"])
	run.night_index = 11
	run.field_flags["gate:east"] = true
	_check(BaronPlan.supper_due(run), "12일 저녁: 결전에 나가기 전 마지막 저녁")
	run.field_flags["prep10:powder"] = true
	run.field_flags["prep10:wolf"] = true
	run.field_flags["prep10:bond"] = "h_kas"
	var night: NightMapLogic = run.make_night_map()
	var core: String = night.map.sites_by_role("core", "east")[0]
	night.site = core
	var pin: Dictionary = night.pin_at(core)
	var plan: PackedStringArray = BaronRules.kept().finale_battles
	_check(pin.battles[0] == plan[0] and pin.battles[2] == plan[2] and not String(pin.battles[1]).contains("powder_bandit") and plan[1].contains("powder_bandit"), "세 판 구성 (화약병이 빠짐) %s" % str(pin.battles))
	_check(range(2).all(func(i: int) -> bool: return plan[i].split("|").size() >= 7), "성벽 · 안뜰은 적이 많음")
	var bare: Dictionary = {"prep10:powder": true, "baron_walk": 0, "late:eyes": "scare", "prep10:gold": "bribe"}
	var least: Array = FinalePlan.finale_battles(bare)
	_check(String(least[0]).split("|").size() == plan[0].split("|").size() - 3, "깃발 · 소문 · 매수가 하나씩 빠짐 (%s)" % str(least[0]))
	var one: String = plan[0]
	for i in 12:
		one = FinalePlan._drop_last(one)
	_check(one.split("|").size() == BaronRules.kept().finale_least, "다 겹쳐도 %d은 남음" % BaronRules.kept().finale_least)
	_check(String(FinalePlan.finale_battles({"baron_walk": 6})[1]).split("|").size() == plan[1].split("|").size() + 1, "깃발이 많이 걸어오면 안뜰 적 +1")
	var asked: Array = []
	night.battle_requested.connect(func(r: Dictionary) -> void: asked.append(r))
	night.site_work.act("finale")
	_check(asked.size() == 1 and asked[0].dark_stage == "finale_1" and not (asked[0].reserves as Array).has("were_scout"), "1판: 바깥뜰 · 늑대는 아직 (%s)" % [asked])
	_check(int(asked[0].rounds) == 2, "성벽과 안뜰은 한 전투의 두 웨이브")
	var enc: EncounterData = run.night_encounter(asked[0])
	_check(enc.exp_mult == BaronRules.kept().finale_loot and enc.guards.is_empty(), "성벽 · 안뜰: 적이 는 만큼 경험을 줄임")
	var logic: DarkBattleLogic = run.dark_battle(enc, 3)
	logic.start()
	logic.witness_escaped = 1
	logic._result = BattleOutcome.Result.VICTORY
	night.fight.add_battle_loot(logic)
	_check(String(night.pin_at(core).battles[2]).ends_with("|road_patrol"), "안뜰의 목격자를 놓치면 마지막 판 적 +1")
	night.fight.resolve_battle(BattleOutcome.Result.VICTORY)
	if asked.size() < 2:
		night.fight.request_pin_battle(night.pin_at(core))
	_check(asked[-1].dark_stage == "finale_lamp" and asked[-1].reserves == ["were_scout"], "마지막 판: 성문 등 무대 · 늑대인간 원군")
	enc = run.night_encounter(asked[-1])
	_check(enc.enemy_unit_mult.has("road_patrol") and not enc.enemy_unit_mult.has("baron") and enc.exp_mult == 1.0, "호위만 약하게 · 남작 판의 경험은 그대로")
	_check(enc.gimmicks and enc.bond == "h_kas", "장치 켜짐 · 부탁을 들어 준 동료 = 카스")
	logic = run.dark_battle(enc, 3)
	logic.start()
	_check(logic.gimmick is GimmickLamp and logic.stage_units.any(func(u: DarkUnit) -> bool: return u.is_ally() and u.data.id == GuestIds.RESERVE), "원군이 실제로 우리 편에 섬")
	var here: int = enc.party.filter(func(u: UnitData) -> bool: return run.named_of(u.id) != "").size()
	_check(here + enc.absent.size() == 3, "나온 동료 %d + 못 온 동료 %d = 셋" % [here, enc.absent.size()])
	for u: DarkUnit in logic.stage_units:
		if u.is_ally() and u.data.id != GuestIds.RESERVE:
			_check(Vows.VOWS.has(run.named_of(u.data.id)) and GimmickLamp.named(u) == run.named_of(u.data.id), "%s: 제 약속" % u.get_display_name())


func _test_dawn() -> void:
	var run: RunState = _story(4, ["h_bram"])
	_check("".join(BaronPlan.dawn_lines(run, 3)).contains("하나 매단답니다") and BaronPlan.dawn_lines(run, 3).is_empty(), "3일: 교수형 소문 한 번")
	run.add_hunter(3, "assassin", "카스", "h_kas", [])
	run.add_hunter(3, "archer", "세라", "h_sera", [])
	var first: Array[String] = BaronPlan.dawn_lines(run, 6)
	var second: Array[String] = BaronPlan.dawn_lines(run, 7)
	_check(first.size() == 1 and first[0].contains("큰돈이 들어왔어") and second.size() == 1 and second[0].contains("서명 꼬리"), "카스의 장부 이야기 둘은 하루에 하나씩")
	run.field_flags["gate:east"] = true
	run.field_flags.erase("clue:east:1")
	_check(run.main_quest_stage() == 5, "바르그 뒤 = 마지막 목표")
	run.field_flags.erase("gate:east")
	run.territory.audit.result = {"done": true, "grade": "B", "day": 7}
	run.field_flags["varg_road"] = true
	_check(run.main_quest_stage() == 4, "바르그가 내려오면 흔적 없이도 「금니의 장부」")


func _test_save() -> void:
	var run: RunState = _story(8)
	run.defense.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
	run.territory.reasons.vanguard = "wait"
	run.field_flags["prep10_pick"] = "bond:h_brann"
	var copy: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(bool(copy.defense.counter.vanguard) and copy.territory.reasons.vanguard == "wait" and copy.field_flags.prep10_pick == "bond:h_brann", "선발대 · 준비가 저장됨")
