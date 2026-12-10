extends SceneTree
## 개발용: 새 게임을 만들고 조용한 날을 빨리 넘겨 3일 밤 지도 화면을 바로 띄운다 (창을 닫을 때까지 그대로).
## 실행: Godot_v4.7.2-stable_win64.exe --path . --script res://tools/preview_night_map.gd


func _initialize() -> void:
	_go.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _go() -> void:
	var game_state: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	game_state.start_new_run()
	change_scene_to_file(game_state.run_scene())
	await _frames(10)
	while game_state.run.is_quiet_day():
		current_scene._report_box.visible = false
		current_scene._minute = current_scene.bed_minute()
		current_scene._go_to_bed()
		await _frames(5)
		current_scene._sleep_quiet()
		await _frames(10)
	current_scene._report_box.visible = false
	current_scene._minute = current_scene.bed_minute()
	current_scene._go_to_bed()
	await _frames(5)
	current_scene._depart()  # → 해 질 녘
	await _frames(10)
	current_scene._depart()  # → 밤 지도
	await _frames(10)
	print("밤 지도: ", current_scene.name, " ", game_state.run.progress_text(), " ", game_state.night_map.clock_text())
