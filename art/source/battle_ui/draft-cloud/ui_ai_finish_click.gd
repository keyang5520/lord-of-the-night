extends SceneTree
## AI 자동전투 (개발용 임시): 오른쪽 위 「🤖 AI 자동전투」를 누르면 그 자리에서 전투가 끝나 결과 창이 뜸.
## 보통 전투 · 일시정지 중에 눌러도.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_ai_finish_click.gd

const DARK_BATTLE_SCENE: String = "res://scenes/battle/dark_battle.tscn"

var _failures: int = 0


func _initialize() -> void:
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (60초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


## 버튼을 진짜 클릭 (기본 창 1152 × 648 오른쪽 위)
func _finish_dark(encounter: EncounterData, label: String, pause_first: bool) -> void:
	print(label, " (일시정지 중)" if pause_first else "")
	var game_state: Node = root.get_node("GameState")
	game_state.run = null
	game_state.field_encounter = null
	game_state.selected_encounter = encounter
	change_scene_to_file(DARK_BATTLE_SCENE)
	await process_frame
	await process_frame
	await process_frame
	var scene: Node = current_scene
	var button: Button = scene.find_child("AiFinishButton", true, false)
	_check(button != null and button.is_visible_in_tree(), "AI 자동전투 버튼이 보임")
	if button == null:
		return
	var rect: Rect2 = button.get_global_rect()
	_check(rect.end.x <= 1152.5 and rect.end.x > 1130.0 and rect.position.y < 50.0, "오른쪽 위 끝 (목격자 칸 바로 아래 줄, C-215) (%s)" % rect)
	if pause_first:
		scene.call("_toggle_pause")
		await process_frame
	var from: int = Time.get_ticks_msec()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = rect.get_center()
		e.global_position = e.position
		root.push_input(e)
	await process_frame
	var logic: DarkBattleLogic = scene.get("_logic")
	_check(logic.is_over(), "누르자마자 전투 끝 (%s · 전투 시간 %s · 계산 %dms · 스킬 뒤 지닌 피 %d)" % [logic.result_title(), logic.time_text(), Time.get_ticks_msec() - from, logic.carried_blood])
	_check(scene.find_child("ResultTitle", true, false) != null, "결과 창이 뜸")
	_check(bool(scene.get("_over")) and not bool(scene.get("_paused")) and not bool(scene.get("_auto")), "화면도 끝난 상태 · 일시정지 풀림 · [자동]은 그대로 꺼짐")


func _run() -> void:
	root.size = Vector2i(1152, 648)
	for id: String in ["test_east_camp", "test_east_camp_easy"]:
		await _finish_dark(load("res://data/encounters/dark/%s.tres" % id), "새 전투 " + id, false)
	await _finish_dark(load("res://data/encounters/dark/test_east_camp.tres"), "새 전투 test_east_camp", true)
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
