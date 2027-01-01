extends SceneTree
## 8일 선발대 방어전의 화면 (DarkDefenseView): 물결 글자 · 문 쿵 · 이긴 장면 · 진 장면 → 끝 화면 → 앞선 새벽.
## 실행: Godot --path . --script res://tests/ui_defense_click.gd [-- shot=<폴더>]

var _failures: int = 0
var _shot: String = ""
var gs: Node


func _initialize() -> void:
	create_timer(80.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _snap(name: String) -> void:
	if _shot == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shot, name])


## 8일 새벽을 저장하고 → 18:00 준비 창 → [성을 지킨다]
func _fight(first: bool) -> DarkDefenseView:
	if first:
		gs.start_test_run("res://data/run/test_mid_day6.json")
		var run: RunState = gs.run
		run.opening.skip()
		run.night_index = 6
		run.territory.day = 8
		run.territory.audit.result = {"done": true, "grade": "B", "day": 7}
		run.defense.counter = {"day": 8, "realm": "east", "finale": false, "vanguard": true}
		run.field_flags[Flags.LATE + "varg"] = "calm"
		gs.save_dawn()
	change_scene_to_file(gs.DUSK_SCENE)
	await _frames(8)
	(current_scene.find_child("Defend", true, false) as Button).pressed.emit()
	await _frames(8)
	return current_scene.get("defense_view") as DarkDefenseView


func _foes(logic: DarkBattleLogic) -> Array:
	return logic.stage_units.filter(func(u: DarkUnit) -> bool: return not u.is_ally() and u.on_stage())


func _until(seconds: float, done: Callable) -> void:
	var from: int = Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - from < seconds * 1000.0:
		await process_frame


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			_shot = a.trim_prefix("shot=")
	gs = root.get_node("GameState")

	print("[지면 끝]")
	var view: DarkDefenseView = await _fight(true)
	_check(view != null and view.title == "첫 번째 물결" and view.waiting() == DarkDefenseView.REAR + DarkDefenseView.PER_WAVE, "선발대: 「첫 번째 물결」 · 다음 물결이 어둠에서 기다림")
	await create_timer(0.5).timeout
	await _snap("def_wave")
	var logic: DarkBattleLogic = view.battle
	var sfx: Sfx = view.scene.stage_view.fx.sfx
	var foe: DarkUnit = _foes(logic)[0]
	for u: DarkUnit in logic.stage_units:  # 막는 동료가 없는 문 앞
		if u.is_ally():
			u.pos = Vector2(700, 60)
	foe.pos = logic.door
	view.since = 99.0
	logic._march_to_door(foe, 0.05)
	await _frames(2)
	_check(int(sfx.played.get("boom", 0)) >= 1 and view.knock_red > 0.3, "문을 두드리면 쿵 + 화면 왼쪽이 붉어짐")
	await _snap("def_knock")
	view.since = 99.0
	logic.door_hits = logic.door_limit()
	logic.check_over()
	await _until(3.0, func() -> bool: return view.end_t >= 0.0)
	_check(view.end_t >= 0.0 and not view.won and int(sfx.played.get("door_break", 0)) >= 1 and current_scene.find_child("ResultTitle", true, false) == null, "못 막음: 문 부서지는 소리 → 까만 화면이 먼저")
	await _until(5.0, func() -> bool: return view.end_t > 3.6)
	await _snap("def_lost")
	await _until(5.0, func() -> bool: return current_scene.find_child("ResultOk", true, false) != null)
	_check(gs.run.act_over == "conquered:east", "선발대에게 지면 1막이 끝남")
	await _snap("def_lost_result")
	(current_scene.find_child("ResultOk", true, false) as Button).pressed.emit()
	await _frames(10)
	_check(current_scene.scene_file_path == gs.ENDING_SCENE, "→ 끝 화면")
	var dawns: Array = gs.rewind_dawns()
	_check(dawns.any(func(d: Dictionary) -> bool: return int(d.day) == 8), "앞선 새벽 = 8일 새벽 (%s)" % str(dawns.map(func(d: Dictionary) -> int: return int(d.day))))
	_check(gs.rewind_to(String(dawns[-1].path)) and gs.run.act_over == "" and gs.run.defense.vanguard_tonight() and gs.run.territory.day == 8, "되돌아가면 오늘 밤 다시 선발대가 옴")

	print("[막음]")
	view = await _fight(false)
	logic = view.battle
	for wave in 2:
		for u: DarkUnit in _foes(logic):
			logic.damage(u, 99999, null, {})
		if wave == 0:
			logic.run_for(5.4)
			await _frames(3)
			_check(view.title == "마지막 물결" and view.waiting() == DarkDefenseView.REAR, "「마지막 물결」 · 뒷줄만 남음")
			await create_timer(0.4).timeout
			await _snap("def_last")
	await _until(3.0, func() -> bool: return view.end_t >= 0.0)
	await _until(2.0, func() -> bool: return view.end_t > 0.5)
	await _snap("def_won_run")
	_check(view.won and gs.music.mix.is_empty(), "막음: 북도 곡도 뚝 끊김")
	await _until(4.0, func() -> bool: return view.end_t > 3.1)
	await _snap("def_won_lights")
	view.skip_end()
	await _frames(4)
	_check(gs.run.act_over == "" and gs.run.field_flags.get("vanguard") == "held" and gs.run.field_flags.has("base_open:e_t7"), "상은 전과 같음 · 이야기가 이어짐")
	await _snap("def_won_result")
	gs.run.territory.day = 9
	_check(LateDays.due(gs.run) == "after", "9일 낮 = 남겨진 어린 병사")
	gs.end_run()
	gs.delete_save()
	print("\n결과: 실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
