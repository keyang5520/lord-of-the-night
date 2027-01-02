extends SceneTree
## 1막 엔딩을 키보드 (Esc · Space)로만 끝까지 넘김: 마지막 장면을 닫으면서 화면이 바뀌어도 오류가 없어야 함 (남작의 피를 마신 뒤 나던 null 오류).
## 실행: python tests/run_tests.py ui_ending_keys_click

var _failures: int = 0


func _initialize() -> void:
	_go.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		await process_frame


func _watch(gs: Node, flags: Dictionary, goal: String, key: Key) -> void:
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.run.act_over = "won:east"
	gs.run.field_flags.merge(flags, true)
	change_scene_to_file(gs.ENDING_SCENE)
	for i in 6:
		await process_frame
	var ending: Node = current_scene
	Engine.time_scale = 10.0
	var until: int = Time.get_ticks_msec() + 60000
	while current_scene == ending and Time.get_ticks_msec() < until:
		var pick: Button = ending.find_child("EndingChoice_*", true, false) as Button
		var next: Button = ending.find_child("EndingNext", true, false) as Button
		if pick != null and pick.is_visible_in_tree():
			pick.pressed.emit()
		elif next != null and next.is_visible_in_tree():
			next.pressed.emit()
		else:
			await _key(key)
		await process_frame
	Engine.time_scale = 1.0
	for i in 6:
		await process_frame
	_check(current_scene != null and current_scene.scene_file_path == goal, "%s (지금 %s)" % [goal, current_scene.scene_file_path if current_scene != null else "-"])


func _go() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.guide_set_on(false)
	print("[엔딩 → 2막 아침]")
	await _watch(gs, {Flags.ACT2_TRIAL: true}, gs.TERRITORY_SCENE, KEY_ESCAPE)
	print("[엔딩 → 메뉴]")
	await _watch(gs, {}, "res://scenes/ui/title.tscn", KEY_SPACE)
	print("모두 통과" if _failures == 0 else "실패 %d개" % _failures)
	quit(1 if _failures > 0 else 0)
