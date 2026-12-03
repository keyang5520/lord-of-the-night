extends SceneTree
## 화면이 런 모드에서 오류 없이 열리는지만 보는 연기 테스트 (클릭은 못 함).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_run_ui.gd
## 주의: user://save.json을 새로 만들었다가 지운다.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game_state: Node = root.get_node("GameState")
	game_state.start_new_run()
	change_scene_to_file("res://scenes/battle/battle_select.tscn")
	await _frames(5)
	print("메뉴 열림")
	change_scene_to_file("res://scenes/battle/battle.tscn")
	await _frames(10)
	print("전투 화면 열림: ", game_state.run.progress_text())
	# 밤 전투를 다 끝낸 것으로 치고 귀환 보상 화면
	game_state.run.battle_index = game_state.run.night_encounter_ids().size()
	game_state.run.picks_left = 1
	change_scene_to_file("res://scenes/ui/reward.tscn")
	await _frames(10)
	print("보상 화면 열림")
	game_state.delete_save()
	quit(0)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
