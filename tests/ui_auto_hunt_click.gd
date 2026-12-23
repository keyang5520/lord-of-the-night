extends SceneTree
## 테스트 전용 자동 사냥 키 F9 (C-177): 밤 지도에서 F9 → 혼자 전투 핀으로 가서 [자동] + 3배로 싸우고 결과 창을 넘겨 밤 지도로 돌아옴.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_auto_hunt_click.gd

var _fails: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	if cond:
		print("  ok   " + label)
	else:
		_fails += 1
		print("  FAIL " + label)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _f9() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F9
	event.keycode = KEY_F9
	event.pressed = true
	root.push_input(event)
	await process_frame
	event = event.duplicate()
	event.pressed = false
	root.push_input(event)
	await process_frame


## 조건이 맞을 때까지 프레임을 넘김 (최대 n). 맞으면 true
func _until(cond: Callable, n: int) -> bool:
	for i in n:
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


func _run() -> void:
	root.size = Vector2i(1152, 648)
	DarkBattleLogic.kinds_override = PackedStringArray()  # 이 테스트는 옛 전투 화면의 🧪 [자동]을 봄. 새 전투 화면도 F9 자동 사냥을 받지만 (dark_battle_scene.gd) 화면 테스트는 아직 없음 (C-203 단계 2)
	Engine.time_scale = 6.0  # 이동 연출 · 전투 시계를 빨리
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	gs.run.opening.skip()
	gs.run.prologue = false
	gs.run.recruit("blacksmith")
	gs.run.recruit("cook")
	change_scene_to_file(gs.field_scene())
	await _frames(10)
	print("[테스트 자동 사냥 F9 · C-177]")
	_check(current_scene.scene_file_path == gs.NIGHT_MAP_SCENE and not gs.test_auto, "밤 지도 · 자동 사냥 꺼짐")
	await _f9()
	_check(gs.test_auto and gs.battle_speed == 3, "F9 → 자동 사냥 켬 · 전투 속도 3배")
	var line: Label = current_scene.find_child("TestAutoLine", true, false)
	_check(line != null and line.visible, "화면 위 한 줄 「🧪 자동 사냥 중」")
	var reached: bool = await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == "res://scenes/battle/battle.tscn", 1500)
	_check(reached, "혼자 전투 핀으로 가서 전투 화면")
	if reached:
		await _frames(5)
		var battle: Node = current_scene
		_check(battle._logic.auto_lord and battle._auto_button.text.begins_with("🧪"), "전투: [자동] 켜짐 (🧪)")
		var back: bool = await _until(func() -> bool: return current_scene != null and current_scene.scene_file_path == gs.NIGHT_MAP_SCENE, 6000)
		_check(back, "결과 창을 혼자 넘기고 밤 지도로 돌아옴")
		if back:
			await _frames(10)
			_check(gs.test_auto or gs.night_map == null or gs.night_map.returned, "돌아와도 자동 사냥은 켜진 채 (끝났으면 귀환)")
	if gs.test_auto and current_scene.scene_file_path == gs.NIGHT_MAP_SCENE:
		await _f9()
		_check(not gs.test_auto, "F9 다시 → 끔")
	gs.set_test_auto(false)
	Engine.time_scale = 1.0
	print("결과: %s (실패 %d)" % ["통과" if _fails == 0 else "실패", _fails])
	quit(1 if _fails > 0 else 0)
