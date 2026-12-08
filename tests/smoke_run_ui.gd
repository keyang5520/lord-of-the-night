extends SceneTree
## 화면이 런 모드에서 오류 없이 열리는지만 보는 연기 테스트 (클릭은 못 함).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_run_ui.gd
## 흐름: 메뉴 → 필드(1일 밤) → 숲길 수풀에서 조우 → 전투 화면 → 필드로 → 귀환 → 보상 화면, 그리고 전투만 런
## 주의: user://save.json을 새로 만들었다가 지운다.


func _initialize() -> void:
	RunState.hunt_on = true  # C-037: 포탈 → 사냥 맵까지 확인
	_run.call_deferred()


func _run() -> void:
	var game_state: Node = root.get_node("GameState")
	change_scene_to_file("res://scenes/battle/battle_select.tscn")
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
		current_scene._go_to_bed()
		await _frames(5)
		print("%d일 취침 → 보고 버튼: %s" % [game_state.run.territory_day(), (current_scene._report_box.get_child(-1) as Button).text])
		current_scene._sleep_quiet()
		await _frames(10)
		print("  → ", current_scene.name, " %d일 새벽 보고 %s · 영지민 피로 평균 %d" % [game_state.run.territory_day(), current_scene._report_box.visible, game_state.run.territory.book.average_fatigue()])
	current_scene._report_box.visible = false
	current_scene._minute = current_scene.bed_minute()
	current_scene._go_to_bed()
	await _frames(5)
	print("%d일 (마지막 조용한 날) 취침 → 보고 버튼: %s" % [game_state.run.territory_day(), (current_scene._report_box.get_child(-1) as Button).text])
	current_scene._depart()
	await _frames(10)
	print("해 질 녘 화면: ", current_scene.name, " ", game_state.run.current_day(), "일, 지역 ", current_scene._region)
	current_scene._depart()
	await _frames(10)
	var field: FieldLogic = game_state.field
	print("필드 열림: ", game_state.run.progress_text(), " ", field.clock_text(), " 보이는 적 ", field.enemies.size(), "무리")

	# 숲길 북쪽 수풀(30, 35~36)을 오가며 조우 → 전투 화면으로
	field.player = Vector2i(30, 36)
	var steps: int = 0
	while not field.is_waiting_battle() and steps < 200:
		field.try_move(Vector2i(0, -1) if field.player.y == 36 else Vector2i(0, 1))
		steps += 1
	await create_timer(1.0).timeout
	await _frames(10)
	print("전투 화면: ", current_scene.name, " (수풀 %d칸째) 적 " % steps, game_state.field_encounter.enemies if game_state.field_encounter else "?")

	# 전투를 이긴 것으로 치고 필드로
	game_state.run.record_battle(BattleLogic.from_encounter(game_state.field_encounter, game_state.run), game_state.field_encounter)
	field.resolve_battle(BattleLogic.Result.VICTORY)
	game_state.field_encounter = null
	change_scene_to_file(game_state.FIELD_SCENE)
	await _frames(10)
	print("필드로 돌아옴: ", field.clock_text())

	# 성 입구에서 귀환 → 보상 화면
	field.player = Vector2i(30, 51)
	field.interact()
	await create_timer(1.5).timeout
	await _frames(10)
	print("귀환 후 화면: ", current_scene.name, " 남은 고르기 ", game_state.run.picks_left)

	# 카드는 건너뛰고 새벽 영지로 (새벽 보고) → 주거지 짓기 → 낮 시작 → 해 질 녘 → 쉬기
	game_state.run.skip_pick()
	change_scene_to_file(game_state.TERRITORY_SCENE)
	await _frames(10)
	var t: TerritoryLogic = game_state.run.territory
	print("새벽 보고: ", current_scene._report_box.visible)
	print("영지 화면: ", current_scene.name, " 주민 ", t.residents, " 금화 ", t.gold, " 나무 ", t.wood, " 돌 ", t.stone)
	var built: bool = false
	for y in 20:
		for x in 20:
			if not built and t.place("house", t.map.legacy_offset + Vector2i(x, y)):
				built = true
	current_scene._start_day()
	await _frames(5)
	print("낮 보고: ", " / ".join(game_state.run.last_report))
	print("집사 보고 창: ", current_scene._report_box.visible)
	current_scene._depart()
	await _frames(10)
	print("다음 해 질 녘: ", current_scene.name, " ", game_state.run.progress_text(), " 파티 ", game_state.run.tonight_party().size(), "명")
	current_scene._rest()
	await _frames(10)
	print("쉬기 → ", current_scene.name, " 새벽 보고 ", current_scene._report_box.visible, " (", game_state.run.territory_day(), "일), 이어하기 화면 ", game_state.run_scene().get_file())

	game_state.start_new_run(game_state.RUN_PLAN)
	change_scene_to_file(game_state.run_scene())
	await _frames(10)
	print("전투만 런 열림: ", game_state.run.progress_text())
	game_state.delete_save()
	quit(0)


func _frames(count: int) -> void:
	for i in count:
		await process_frame
