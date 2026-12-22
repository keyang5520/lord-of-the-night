extends SceneTree
## AI 자동전투 (개발용 임시): 오른쪽 위 「🤖 AI 자동전투」를 누르면 그 자리에서 전투가 끝나 결과 창이 뜸.
## 보통 전투 · 보스 전투 ([자동]이 꺼진 채 시작) · 일시정지 중에 눌러도.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_ai_finish_click.gd

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"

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


func _open(encounter_path: String) -> Node:
	var game_state: Node = root.get_node("GameState")
	game_state.run = null
	game_state.field_encounter = null
	game_state.selected_encounter = load(encounter_path)
	change_scene_to_file(BATTLE_SCENE)
	await process_frame
	await process_frame
	return current_scene


func _finish_by_button(path: String, pause_first: bool) -> void:
	print(path, " (일시정지 중)" if pause_first else "")
	var scene: Node = await _open(path)
	var button: Button = scene.find_child("AiFinishButton", true, false)
	_check(button != null and button.is_visible_in_tree(), "오른쪽 위에 AI 자동전투 버튼")
	if button == null:
		return
	if pause_first:
		scene.call("_toggle_pause")
		await process_frame
	button.pressed.emit()
	await process_frame
	var logic: BattleLogic = scene.get("_logic")
	_check(logic.is_over(), "누르자마자 전투 끝 (전투 시간 %s, 결과 %s)" % [logic.time_text(), "승리" if logic.get_result() == BattleLogic.Result.VICTORY else "패배"])
	_check(scene.find_child("ResultTitle", true, false) != null, "결과 창이 뜸")
	_check(bool(scene.get("_over")) and not bool(scene.get("_paused")), "화면도 끝난 상태 · 일시정지 풀림")


func _run() -> void:
	await _finish_by_button("res://data/encounters/stage1_06.tres", false)
	await _finish_by_button("res://data/encounters/stage1_10.tres", false)
	await _finish_by_button("res://data/encounters/stage1_06.tres", true)
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
