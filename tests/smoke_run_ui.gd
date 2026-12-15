extends SceneTree
## 화면이 런 모드에서 오류 없이 열리는지만 보는 연기 테스트 (클릭은 못 함).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/smoke_run_ui.gd
## 흐름: 메뉴 → 1~3일 낮 → 3일 밤 지도 → 숲길 핀 전투 → 결과 「확인」(Enter) → 지도 → 귀환 → 보상 화면, 그리고 전투만 런
## 주의: user://save.json을 새로 만들었다가 지운다.


func _initialize() -> void:
	RunState.hunt_on = true  # C-037: 포탈 → 사냥 맵까지 확인
	_run.call_deferred()


func _run() -> void:
	var game_state: Node = root.get_node("GameState")
	root.size = Vector2i(1152, 648)  # headless 기본 창은 64×64 (expand면 1152×1152로 잡힘) → 기본 창 크기로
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
		current_scene.show_day_report = true  # 보고 창을 띄워 두고 버튼을 직접 누름
		current_scene._go_to_bed()
		await _frames(5)
		print("%d일 취침 → 보고 버튼: %s" % [game_state.run.territory_day(), (current_scene._report_box.get_child(-1) as Button).text])
		current_scene._sleep_quiet()
		await _frames(10)
		print("  → ", current_scene.name, " %d일 새벽 보고 %s · 영지민 피로 평균 %d" % [game_state.run.territory_day(), current_scene._report_box.visible, game_state.run.territory.book.average_fatigue()])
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
	night.move_to("forest_path")
	await create_timer(0.8).timeout
	await _frames(10)
	print("전투 화면: ", current_scene.name, " 적 ", game_state.field_encounter.enemies if game_state.field_encounter else "?")

	# 늑대를 다 쓰러뜨려 이김 → 결과 창이 화면 가운데에 「전투 승리」 · 전리품 칸 · 「지도로 ▶」를 보이는지
	var battle: Node = current_scene
	for unit: BattleUnit in battle._logic.units:
		if unit.team == BattleUnit.Team.ENEMY:
			unit.hp = 0
	await _frames(10)
	_check_result_panel(battle)
	await _check_long_result(battle)
	var ok_button: Button = battle._menu.get_node_or_null("ResultOk")
	if ok_button == null or ok_button.text != "확인":
		print("오류: 결과 창에 「확인」 버튼이 없음")
		quit(1)
		return
	# C-103: 「확인」 하나 · 가운데 (너비 160) · 결과 글도 가운데 · 「이긴 이유」 · 「(참가자 전원)」 없음
	var text: String = battle._prompt_label.text
	var centered: bool = absf(ok_button.get_global_rect().get_center().x - battle._menu.get_global_rect().get_center().x) < 2.0
	print("C-103 결과 창: 버튼 「%s」 너비 %d · 가운데 %s · 글 가운데 %s · 이긴 이유 없음 %s · 참가자 전원 없음 %s" % [ok_button.text, ok_button.size.x,
		centered, battle._prompt_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER, not text.contains("이긴 이유"), not text.contains("참가자 전원")])
	var enter := InputEventKey.new()  # 「확인」 = Enter
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)
	await _frames(10)
	print("C-103 Enter → 지도로 돌아옴: ", current_scene.name, " ", night.clock_text(), " · ", "통과" if current_scene != battle else "실패")

	# 귀환 → 보상 화면
	night.go_home()
	current_scene._after_action()
	await create_timer(1.5).timeout
	await _frames(10)
	print("귀환 후 화면: ", current_scene.name, " 남은 고르기 ", game_state.run.picks_left)

	# 칙령은 건너뛰고 새벽 영지로 (새벽 보고) → 주거지 짓기 → 낮 시작 → 하루 닫기 → 나가지 않고 새벽 (쉰 밤, C-068)
	game_state.run.skip_edict()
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
	current_scene.show_day_report = true  # 보고 창을 띄워 두고 버튼을 직접 누름
	current_scene._start_day()
	await _frames(5)
	print("낮 보고: ", " / ".join(game_state.run.last_report))
	print("집사 보고 창: ", current_scene._report_box.visible)
	current_scene._rest_at_home()
	await _frames(10)
	print("쉬기 → ", current_scene.name, " 새벽 보고 ", current_scene._report_box.visible, " (", game_state.run.territory_day(), "일), 이어하기 화면 ", game_state.run_scene().get_file())

	game_state.start_new_run(game_state.RUN_PLAN)
	change_scene_to_file(game_state.run_scene())
	await _frames(10)
	print("전투만 런 열림: ", game_state.run.progress_text())
	game_state.delete_save()
	quit(0)


## 결과 창이 화면 안에 다 들어오고, 제목 · 전리품 칸 · 버튼이 화면 안에 보이는지
func _check_result_panel(battle: Node) -> void:
	var screen: Rect2 = Rect2(Vector2.ZERO, battle.size)
	var panel: Control = battle._center_panel
	var scroll: ScrollContainer = battle._center_scroll
	var view: Rect2 = scroll.get_global_rect()
	var title: Label = battle._result_head.get_node_or_null("ResultTitle")
	var grid: Control = null
	for child in battle._result_head.get_children():
		if child is HFlowContainer:
			grid = child
	var button: Control = battle._menu.get_child(0) if battle._menu.get_child_count() > 0 else null
	print("결과 창: 보임 %s · %s (화면 %s) · 스크롤 높이 %d / 내용 %d" % [panel.visible, panel.get_global_rect(), screen.size, scroll.size.y, battle._center_box.size.y])
	var ok: bool = panel.visible and screen.encloses(panel.get_global_rect())
	for pair: Array in [["「전투 승리」", title], ["전리품 칸", grid], ["「확인」", button]]:
		var node: Control = pair[1]
		var inside: bool = node != null and node.is_visible_in_tree() and view.encloses(node.get_global_rect())
		print("  %s: %s" % [pair[0], ("보임 " + str(node.get_global_rect())) if inside else "안 보임"])
		ok = ok and inside
	print("  창 가운데: 가로 %d (화면 가운데 %d)" % [panel.get_global_rect().get_center().x, screen.get_center().x])
	print("결과 창 확인: ", "통과" if ok else "실패")


## 결과 글이 아주 길 때: 창은 화면 안에 머물고, 안이 스크롤되며, 끝까지 내리면 버튼이 보이는지
func _check_long_result(battle: Node) -> void:
	var lines: PackedStringArray = []
	for i in 40:
		lines.append("레벨 업! 긴 결과 시험 줄 %d — 줄바꿈이 되도록 조금 더 길게 써 둔 문장입니다. 영주님은 아침잠이 많으시대." % (i + 1))
	battle._prompt_label.text = "\n".join(lines)
	battle._layout_center()
	await _frames(5)
	var screen: Rect2 = Rect2(Vector2.ZERO, battle.size)
	var panel: Control = battle._center_panel
	var scroll: ScrollContainer = battle._center_scroll
	var button: Control = battle._menu.get_child(0)
	var view: Rect2 = scroll.get_global_rect()
	print("긴 결과 창: %s (화면 %s) · 스크롤 높이 %d / 내용 %d" % [panel.get_global_rect(), screen.size, scroll.size.y, battle._center_box.size.y])
	var in_screen: bool = screen.encloses(panel.get_global_rect())
	var scrolls: bool = battle._center_box.size.y > scroll.size.y
	var hidden_before: bool = not view.encloses(button.get_global_rect())
	print("  창이 화면 안: %s · 내용이 창보다 길어 스크롤: %s · 처음엔 버튼이 아래에 숨음: %s" % [in_screen, scrolls, hidden_before])
	scroll.scroll_vertical = int(battle._center_box.size.y)
	await _frames(3)
	var shown_after: bool = view.encloses(button.get_global_rect())
	print("  끝까지 내리면 「%s」 보임: %s (스크롤 %d)" % [(button as Button).text, shown_after, scroll.scroll_vertical])
	print("긴 결과 스크롤 확인: ", "통과" if in_screen and scrolls and hidden_before and shown_after else "실패")


func _frames(count: int) -> void:
	for i in count:
		await process_frame
