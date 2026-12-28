extends SceneTree
## 화면이 런 모드에서 오류 없이 열리는지만 보는 연기 테스트 (클릭은 못 함).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_run_ui.gd
## 흐름: 메뉴 → 1~3일 낮 → 3일 밤 지도 → 숲길 핀 전투 → 결과 「확인」(Enter) → 지도 → 귀환 → 보상 화면
## 주의: user://save.json을 새로 만들었다가 지운다.


func _initialize() -> void:
	RunState.default_story = false  # 옛 이야기의 규칙을 검사함 (새 이야기로 옮기면 이 줄을 지움)
	RunState.hunt_on = true  # C-037: 포탈 → 사냥 맵까지 확인
	_run.call_deferred()


func _run() -> void:
	var game_state: Node = root.get_node("GameState")
	root.size = Vector2i(1152, 648)  # headless 기본 창은 64×64 (expand면 1152×1152로 잡힘) → 기본 창 크기로
	change_scene_to_file("res://scenes/ui/title.tscn")
	await _frames(5)
	print("메뉴 열림")

	OpeningCutscene.skip_next = true  # 컷씬은 ui_territory_click에서 봄
	game_state.start_new_run()
	change_scene_to_file(game_state.run_scene())
	await _frames(10)
	print("새 게임 → ", current_scene.name, " (1일 낮, 오프닝 ", current_scene._report_box.visible, ")")
	# 첫 사냥 전 조용한 날 (C-020): 근무 끝 (자동으로 잠) → 보고 → 잠들기 → 다음 날 새벽 … 마지막 날은 보고 뒤 해 질 녘
	while game_state.run.is_quiet_day():
		current_scene._report_box.visible = false
		current_scene._minute = current_scene.bed_minute()
		current_scene.show_day_report = true  # 보고 창을 띄워 두고 버튼을 직접 누름
		current_scene._go_to_bed()
		await _frames(5)
		print("%d일 취침 → 보고 버튼: %s" % [game_state.run.territory_day(), (current_scene._report_box.get_child(-1) as Button).text])
		current_scene._sleep_quiet()
		await _frames(10)
		print("  → ", current_scene.name, " %d일 새벽 소식 %s · 영지민 피로 평균 %d" % [game_state.run.territory_day(), current_scene._report_box.visible, game_state.run.territory.book.average_fatigue()])
	current_scene._report_box.visible = false
	current_scene._minute = current_scene.bed_minute()
	current_scene.show_day_report = true  # 보고 창을 띄워 두고 버튼을 직접 누름
	current_scene._go_to_bed()
	await _frames(5)
	print("%d일 (마지막 조용한 날) 취침 → 보고 버튼: %s" % [game_state.run.territory_day(), (current_scene._report_box.get_child(-1) as Button).text])
	current_scene._depart()
	await _frames(10)
	print("해 질 녘 화면: ", current_scene.name, " ", game_state.run.current_day(), "일, 지역 ", current_scene._region)
	current_scene._depart()
	await _frames(10)
	var night: NightMapLogic = game_state.night_map
	print("밤 지도 열림: ", current_scene.name, " ", game_state.run.progress_text(), " ", night.clock_text(), " 핀 ", night.pins.keys())

	# 숲길 핀 → 도착하면 바로 전투 화면 (C-085)
	night.move_to("w_t1")
	await create_timer(0.8).timeout
	await _frames(10)
	print("전투 화면: ", current_scene.name, " 적 ", game_state.field_encounter.enemies if game_state.field_encounter else "?")

	# 전투를 끝냄 → 결과 창이 화면 안에 제목 · 버튼을 보이는지
	var battle: Node = current_scene
	battle._ai_finish()  # 서장 첫 전투는 첫 낚아채기까지 시간이 멈춰 있어 AI로 끝냄
	await _frames(10)
	var ok_button: Button = battle.find_child("ResultOk", true, false)
	if ok_button == null:
		print("오류: 결과 창이 안 뜸")
		quit(1)
		return
	_check_result_panel(battle, ok_button)
	var enter := InputEventKey.new()  # 결과 창 버튼 = Enter
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)
	await _frames(10)
	print("Enter → 지도로 돌아옴: ", current_scene.name, " ", night.clock_text(), " · ", "통과" if current_scene != battle else "실패")

	# 귀환 → 보상 화면
	night.go_home()
	current_scene._after_action()
	await create_timer(1.5).timeout
	await _frames(10)
	print("귀환 후 화면: ", current_scene.name, " 남은 고르기 ", game_state.run.picks_left)

	# 칙령은 건너뛰고 새벽 영지로 (새벽 소식) → 주거지 짓기 → 낮 시작 → 하루 닫기 → 나가지 않고 새벽 (쉰 밤, C-068)
	game_state.run.skip_edict()
	change_scene_to_file(game_state.TERRITORY_SCENE)
	await _frames(10)
	var t: TerritoryLogic = game_state.run.territory
	print("새벽 소식: ", current_scene._report_box.visible)
	print("영지 화면: ", current_scene.name, " 주민 ", t.residents, " 금화 ", t.gold, " 나무 ", t.wood, " 돌 ", t.stone)
	var built: bool = false
	for y in 20:
		for x in 20:
			if not built and t.place("house", t.map.legacy_offset + Vector2i(x, y)):
				built = true
	current_scene.show_day_report = true  # 보고 창을 띄워 두고 버튼을 직접 누름
	current_scene._start_day()
	await _frames(5)
	print("낮 보고: ", " / ".join(game_state.run.last_report))
	print("집사 보고 창: ", current_scene._report_box.visible)
	current_scene._rest_at_home()
	await _frames(10)
	print("쉬기 → ", current_scene.name, " 새벽 소식 ", current_scene._report_box.visible, " (", game_state.run.territory_day(), "일), 이어하기 화면 ", game_state.run_scene().get_file())

	game_state.delete_save()
	quit(0)


## 결과 창이 화면 안에 다 들어오고, 제목 · 버튼이 보이는지
func _check_result_panel(battle: Control, button: Button) -> void:
	var screen := Rect2(Vector2.ZERO, battle.size)
	var panel: Control = battle.find_child("ResultPanel", true, false)
	var title: Label = battle.find_child("ResultTitle", true, false)
	var ok: bool = title != null and screen.encloses(panel.get_global_rect()) and panel.get_global_rect().encloses(button.get_global_rect())
	print("결과 창 「%s」 %s (화면 %s): %s" % [title.text if title != null else "", panel.get_global_rect(), screen.size, "통과" if ok else "실패"])


func _frames(count: int) -> void:
	for i in count:
		await process_frame
