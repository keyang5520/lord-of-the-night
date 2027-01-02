extends SceneTree
## 2막의 공개 (docs/changes/act2-start.md): 두 땅 → 편지 → 공개 (말함 · 부인 · 거울) → 성 앞 방어전 → 빈자리. 횃불 던지기 · 떠나는 사람 · 의심의 끝 · 저장.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_reveal.gd   (-- fights = AI로 방어전 12판 재기)

var _failures: int = 0
var gs: GameStore


func _initialize() -> void:
	create_timer(500.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _go() -> void:
	await process_frame
	gs = root.get_node("GameState")
	if "fights" in OS.get_cmdline_user_args():
		_fights()
	else:
		_test_tale()
		_test_leave()
		_test_fire()
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)


## 남쪽 결판을 이긴 다음 날 낮 (편지가 오는 날)
func _after_lands() -> RunState:
	gs.start_act2_trial(false)
	var run: RunState = gs.run
	for realm: String in ["west", "south"]:
		Act2Plan.pick(run, realm)
		Act2Plan.stole(run.field_flags, realm)
		run.field_flags[Flags.ACT2_MET + realm] = true
		Act2Plan.meet(run, realm)
		Act2Plan.pick_branch(run, realm, "a")
		Act2Plan.choose(run.field_flags, realm, Act2Plan.OCCUPY)
	var notes: Array[String] = []
	Act2Plan.dawn(run, notes)
	run.field_flags[Flags.ACT2_TALE] = run.territory.day
	for i in 12:
		var id: String = Act2Plan.scene_due(run)
		if id in ["", "letter"]:
			break
		Act2Plan.take_scene(run, id)
	return run


func _night_off(run: RunState) -> void:
	run.run_day()
	run.leave_territory()
	run.rest_night()
	run.spoils.picks_left = 0
	run.territory.day = run.territory_day()


func _test_tale() -> void:
	print("[17일: 편지]")
	var run: RunState = _after_lands()
	_check(Act2Plan.scene_due(run) == "letter" and Act2Plan.step(run) == "letter", "카시안의 편지가 옴: %s" % run.quests.main_line())
	_check(JSON.stringify(Act2Plan.take_scene(run, "letter").pages).contains("숨어라"), "숨으라는 한 줄")
	_check(Act2Plan.scene_due(run) == "", "그날은 거기까지")
	_night_off(run)
	print("[18일: 공개]")
	_check(Act2Plan.scene_due(run) == "reveal" and Act2Plan.step(run) == "reveal", "다음 날 감찰관과 기사단")
	_check(JSON.stringify(Act2Plan.take_scene(run, "reveal").pages).contains("미끼랑 뭐가 다르지") and Act2Plan.reveal_due(run), "브란의 물음 뒤에 고름")
	run.field_flags[Flags.JONAS_END] = "dream"
	run.field_flags[Flags.ACT2_KEEP + "west"] = String(run.hunter_list[0].id)
	Act2Plan.reveal(run, "told")
	_check(Act2Plan.keepers(run).is_empty() and run.can_go_out(String(run.hunter_list[0].id)), "지킴이는 모두 불러들임")
	var said: String = JSON.stringify(Act2Plan.take_scene(run, Act2Plan.scene_due(run)).pages)
	_check(said.contains("칸이 있어서요") and said.contains("꿈이 아니었네요") and not said.contains("제 남편도요"), "1막에서 요나스를 어떻게 했는지에 따라 한 사람이 다름")
	run.territory.secret.add(50)
	_check(run.territory.suspicion == 0, "의심은 끝남")
	_check(run.defense.counter_tonight() and run.defense.counter_text().contains("이졸데") and Act2Plan.step(run) == "defend", "오늘 밤 방어전: %s" % run.defense.counter_text())
	var copy: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	copy.territory.secret.add(50)
	_check(copy.defense.counter_tonight() and bool(copy.defense.counter.reveal) and copy.territory.suspicion == 0, "저장하고 불러와도 그대로")
	print("[성 앞 방어전]")
	run.defense.hold_hunters()
	run.run_day()
	run.leave_territory()
	run.defense.start_hunters({})
	_check((run.defense.hunters.waves as Array).size() == 3 and run.defense.defense_title() == "이졸데의 기사단", "세 웨이브")
	var encounter: EncounterData = run.defense.hunters_encounter()
	var last: Callable = func(denied: bool, mirrored: bool) -> Array: return Act2Plan.reveal_waves({}, denied, mirrored)[2].enemies
	_check(last.call(false, false).has("hunter_knight") and last.call(true, false).has("hunter_knight") and not last.call(false, true).has("hunter_knight"), "거울이 말한 판만 마지막 웨이브의 기사가 안 옴")
	_check(Array(encounter.hands).has("revealed") and Array(encounter.hands).has("leash"), "공개 뒤 규칙 · 새 스킬 %s" % [encounter.hands])
	for i in 3:
		run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY)
	var people: int = run.territory.book.people.size()
	var lines: Array[String] = run.defense.finish_hunters()
	_check(run.act_over == "" and run.dawn_pending and "\n".join(lines).contains("등을 모아 와라"), "이겨도 이졸데는 같은 말을 남기고 물러남")
	_check(run.territory.book.people.size() < people and int(run.field_flags[Flags.ACT2_LEFT]) <= 3, "자애의 길 · 내 입으로 · 다 막음 → 한 집만 망설임")
	run.territory.day = run.territory_day()
	_check(Act2Plan.scene_due(run) == "empty" and Act2Plan.step(run) == "oath", "다음 새벽 빈자리: %s" % run.quests.main_line())


func _test_leave() -> void:
	print("[부인하고 진 판]")
	var run: RunState = _after_lands()
	run.territory.rule_scale = 0
	Act2Plan.reveal(run, "denied")
	var people: int = run.territory.book.people.size()
	run.defense.start_hunters({})
	run.defense.hunters_battle_done(BattleOutcome.Result.VICTORY)
	var lines: Array[String] = run.defense.finish_hunters()
	_check(run.act_over == "", "져도 게임 오버 없음")
	_check(people - run.territory.book.people.size() >= 6, "떠난 사람이 더 많음 (%d명)" % (people - run.territory.book.people.size()))
	_check("\n".join(lines).contains("1번 막았습니다") and not run.field_flags.has("act_over"), "결과 글: %s" % lines[0])


func _test_fire() -> void:
	print("[횃불 던지기]")
	var run: RunState = _after_lands()
	Act2Plan.reveal(run, "told")
	run.defense.start_hunters({})
	var logic: DarkBattleLogic = run.defense.dark_defense(run.defense.hunters_encounter(), 7)
	logic.start()
	for unit: DarkUnit in logic.stage_units:
		unit.frozen = 600.0
		unit.pos = Vector2(200, 440) if unit.is_ally() else Vector2(820, 60)
	var foes: Array = logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally())
	logic.lord_spot = Vector2(500, 250)
	logic._make_witnesses([foes[0]] as Array[DarkUnit])
	_check(logic.flares.is_empty() and not foes[0].fleeing, "첫 웨이브에는 안 던지고, 달아나지도 않음")
	logic.wave_index = 1
	foes[0].frozen = 0.0
	logic._make_witnesses([foes[0]] as Array[DarkUnit])
	_check(logic.flares.size() == 1 and not logic.is_lit(logic.flares[0].pos), "둘째 웨이브부터 가까운 어둠에 던짐")
	var at: Vector2 = logic.flares[0].pos
	logic._make_witnesses([foes[1]] as Array[DarkUnit])
	_check(logic.flares.size() == 1, "한 번에 하나")
	logic.run_for(2.6)
	_check(not logic.is_lit(at) and logic.torch_hand() == foes[0], "불빛 속 손이 돌아온 뒤 (2.5초)에도 아직 팔을 들고 있음")
	logic.run_for(1.2)
	_check(logic.is_lit(at), "3.5초 뒤 그 자리가 밝아짐")
	logic.flares.clear()
	logic._throw_wait = 0.0
	foes[0].frozen = 0.0
	logic._make_witnesses([foes[0]] as Array[DarkUnit])
	logic.freeze(foes[0], 2.0)
	logic.run_for(0.3)
	_check(logic.flares.is_empty(), "던지기 전에 붙들면 끊김")
	logic._throw_wait = 0.0
	foes[0].frozen = 0.0
	foes[0].data.max_hp = 99999
	foes[0].hp = 99999
	logic._make_witnesses([foes[0]] as Array[DarkUnit])
	logic.snatch_cd = 0.0
	_check(logic.torch_hand() == foes[0] and logic.snatch(foes[0]) and foes[0].on_stage() and logic.torch_hand() == null and logic.flares.is_empty(), "낚아채면 안 쓰러져도 횃불을 떨어뜨림")
	logic._torch_wave = -1
	logic._torch_wait = logic.dark.reveal_suspect
	logic._throw_wait = 0.0
	foes[0].frozen = 0.0
	logic.run_for(0.2)
	_check(logic.torch_hand() != null, "조심해서 안 들켜도 웨이브마다 한 번은 의심으로 던짐")


func _fights() -> void:
	var runs: int = _runs()
	var wins: int = 0
	var seconds: float = 0.0
	var hp: float = 0.0
	var fallen: int = 0
	var held: int = 0
	for i in runs:
		var run: RunState = _after_lands()
		run.rng.seed = i
		Act2Plan.reveal(run, "told")
		run.defense.start_hunters({})
		var logic: DarkBattleLogic = run.defense.dark_defense(run.defense.hunters_encounter(), 100 + i)
		logic.ai_policy = DarkTypes.Policy.CAREFUL
		for n in 12000:
			logic.step()
			if logic.is_over():
				break
		wins += 1 if logic.get_result() == BattleOutcome.Result.VICTORY else 0
		held += logic.wave_index
		seconds += logic.time / runs
		hp += maxf(logic.get_lord().hp_ratio(), 0.0) / runs
		fallen += logic.get_injured_companions().size()
	print("  -- 성 앞 방어전: 승 %d/%d · %.0f초 · 영주 HP %d%% · 쓰러진 동료 %d · 넘긴 웨이브 %d" % [wins, runs, seconds, roundi(hp * 100.0), fallen, held])


## -- fights … runs=6 이면 판 수를 바꿈 (값을 고치는 동안 빨리 볼 때. 적어 두는 값은 12판)
func _runs() -> int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("runs="):
			return maxi(int(arg.trim_prefix("runs=")), 1)
	return 12
