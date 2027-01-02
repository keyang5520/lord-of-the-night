extends SceneTree
## 타이틀 「2막 시작 (시험판)」 (docs/changes/act2-start.md): 1막 평균치 · 엔딩부터 / 다음 날 아침부터 · 저장이 본편과 따로 · 하루를 보내고 밤에 나감.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/test_act2_start.gd

var _failures: int = 0
var gs: GameStore


func _initialize() -> void:
	create_timer(150.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _go() -> void:
	await process_frame
	gs = root.get_node("GameState")
	root.size = Vector2i(1152, 648)
	gs.start_new_run()
	gs.run.territory.gold = 4321
	gs.save_run()
	var main_path: String = gs.save_path
	var before: String = FileAccess.get_md5(main_path)
	print("[시작 상태]")
	var warn: Array[String] = gs.start_act2_trial(true)
	_check(warn.is_empty(), "빠짐없이 채워짐 %s" % [warn])
	var run: RunState = gs.run
	var t: TerritoryLogic = run.territory
	_check(int(run.levels.lord) == 9 and run.hunter_list.size() == 5 and t.book.people.size() == 37 and t.stage == 2, "영주 Lv%d · 동료 %d · 영지민 %d · 승급 %d" % [run.levels.lord, run.hunter_list.size(), t.book.people.size(), t.stage])
	_check(t.gold == 285 and t.blood == 138 and t.available("steel") == 16 and t.available("plank") == 44 and t.suspicion == 24, "자원 · 의심이 평균치 (금화 %d · 피 %d · 강철 %d · 판자 %d · 의심 %d)" % [t.gold, t.blood, t.available("steel"), t.available("plank"), t.suspicion])
	_check(run.training.lord_known().size() == 5, "서약 스킬 다섯: %s" % [run.training.lord_known().map(func(s: SkillData) -> String: return s.display_name)])
	var homeless: int = t.book.people.filter(func(p: Dictionary) -> bool: return int(p.get("home", -1)) < 0).size()
	_check(homeless == 0, "모두 집이 있음 (없는 사람 %d)" % homeless)
	_check(gs.run_scene() == gs.ENDING_SCENE and run.act_over == "won:east" and run.current_day() == 12, "1막 엔딩부터 열림 (12일)")
	_check(gs.save_path != main_path and FileAccess.get_md5(main_path) == before, "본편 저장은 그대로")
	print("[엔딩 → 2막]")
	change_scene_to_file(gs.run_scene())
	await _frames(6)
	_check(current_scene.find_child("EndingCutscene", true, false) != null, "엔딩 장면이 뜸")
	current_scene._choose("jailed")
	current_scene._leave()
	await _frames(2)
	(current_scene.find_child("TurnScene", true, false) as TurnScene).skip()  # 「변경의 밤」
	await _frames(12)
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and gs.run.in_act2() and gs.run.act_over == "" and gs.run.territory.day == 13, "엔딩이 끝나면 13일 아침 영지로 (%s)" % current_scene.scene_file_path.get_file())
	_check(gs.run.field_flags.has(Flags.ACT1_BARON + "jailed"), "남작을 어떻게 했는지 이어짐")
	_check(gs.run.territory.gold == 285, "아침 정산 앞에 금화가 안 늘어남 (%d)" % gs.run.territory.gold)
	_check(gs.run.quests.spoils.is_empty() and gs.run.quests.recruits.is_empty() and gs.run.quests.waiting.is_empty(), "1막 퀘스트 보상 창이 남아 있지 않음")
	_check(gs.run.territory.secret.watch_line() == "", "남작의 눈이 사라짐")
	_check(RulePath.of(gs.run.territory) == "love", "자애의 길")
	_check(gs.run.quests.main_line().begins_with("이웃의 등") and gs.run.quests.threat().is_empty(), "할 일 줄이 2막 · 남은 위협 없음 %s" % gs.run.quests.threat())
	print("[아침부터 · 이어하기]")
	gs.start_act2_trial(false)
	_check(gs.run_scene() == gs.TERRITORY_SCENE and gs.run.territory.day == 13 and gs.run.night_done, "다음 날 아침부터도 13일 영지")
	gs.run.territory.gold = 777
	gs.save_run()
	gs.use_saves("")
	_check(gs.has_act2_trial() and gs.load_run() and gs.run.territory.gold == 4321, "타이틀의 이어하기는 본편")
	_check(gs.continue_act2_trial() and gs.run.territory.gold == 777 and gs.run.in_act2(), "「하던 곳부터」는 시험판")
	print("[하루를 보내고 밤으로]")
	run = gs.run
	for i in 3:
		var day: int = run.territory.day
		run.run_day()
		run.leave_territory()
		var night: NightMapLogic = run.make_night_map()
		_check(run.current_day() == day and night.day == day and not night.flags.is_empty(), "%d일 낮 → 밤 지도" % day)
		night.returned = true
		run.end_night_map(night)
		_check(run.act_over == "" and run.quests.threat().get("kind", "") not in ["counter", "baron"], "%d일 밤 → 새벽: 남작 쪽 위협 없음 · 1막 끝으로 안 튕김" % day)
		run.night_done = true
		run.spoils.picks_left = 0
	var copy: RunState = RunState.from_dict(run.plan, JSON.parse_string(JSON.stringify(run.to_dict())))
	_check(copy.territory.secret.watch_line() == "" and copy.in_act2() and Act2Plan.step(copy) == Act2Plan.step(run), "저장하고 불러와도 2막")
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
