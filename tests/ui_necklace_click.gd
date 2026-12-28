extends "res://tests/ui_new_story_click.gd"
## 송곳니 목걸이를 만들면 브람의 상태창이 「전용」 칸으로 열리는지 (C-264). 3일 낮, 대장간이 선 뒤부터.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_necklace_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.


func _run() -> void:
	create_timer(60.0, true, false, true).timeout.connect(func() -> void: quit(2))
	root.size = Vector2i(1152, 648)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	for s: Dictionary in OpeningQuest.steps():
		if String(s.id) == "p_necklace":
			break
		gs.run.opening.done.append(String(s.id))
	gs.run.opening.chapter_shown = 5
	gs.run.dawn_pending = false
	gs.run.territory.day = 3
	gs.run.territory.guide_on = true  # [안내 받기]
	gs.run.territory.audit.ledger_told = true  # 「장부에 오르기」는 이미 봄
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames_n(20)
	var scene: Control = current_scene
	for i in 40:  # 오프닝 창은 [안내 받기]로 넘김
		if is_instance_valid(scene._talk):
			break
		await create_timer(0.2).timeout
	if is_instance_valid(scene._talk):
		scene._talk.skip_to_end()
		await _frames_n(3)
		_find_button(scene._talk, "안내 받기").pressed.emit()
		await _frames_n(3)
	for step: Dictionary in scene._guide._steps():  # 1일 꼭 따라가기는 끝난 것으로
		scene._t.guide_done.append(String(step.id))
	await _frames_n(5)
	var t: TerritoryLogic = scene._t
	print("[3일 낮: 송곳니 목걸이]")
	var bram: String = gs.run.add_hunter(RescueLog.rescue_data("h_bram").join_star, RescueLog.rescue_data("h_bram").job, "브람", "h_bram")
	gs.run.gear_rack.exclusives["h_bram"] = "core"
	scene._opening_said = "p_necklace"
	t.buildings.append({"uid": 9901, "id": "smithy", "pos": Vector2i(20, 26), "days_left": 1, "level": 1, "upgrading": false, "assigned": "", "build_min": 0})
	t.gain("wood", 20)
	await _close_dialogs(gs)
	for entry: Dictionary in (load("res://data/territory/guide.tres") as Resource).get("first"):  # 처음 안내는 다 본 것으로
		gs.guide_mark(String(entry.id))
	scene._refresh()
	await _frames_n(4)
	# 대장간이 아직 짓는 중이면 할 일 줄 → 그 공사 터 + 세바스 한 줄 (말없이 넘기지 않음)
	var rising_row: Button = scene.find_child("MainQuest", true, false) as Button
	_check(rising_row != null and rising_row.tooltip_text.contains("다 지어지면"), "공사 중: 할 일 줄 툴팁이 완공을 기다리라고 함")
	await _click_goal(scene)
	_check(not is_instance_valid(scene._smithy_screen) and scene._selected_uid == 9901 and gs.guide_busy(), "공사 중: 할 일 줄 → 짓는 대장간 + 세바스 「아직 짓는 중」")
	await _close_dialogs(gs)
	scene._close_selection()
	t.by_uid(9901)["days_left"] = 0
	scene._refresh()
	await _frames_n(4)
	if t.book.people.is_empty():
		t.book.add_new(1, "migrant")
	# 주인이 없으면 할 일 줄 → 건물 창 + 주인 칸 고리 (C-281)
	await _click_goal(scene)
	_check(not is_instance_valid(scene._smithy_screen) and scene._selected_uid == 9901, "주인이 없으면 할 일 줄 → 대장간 건물 창")
	_check(gs.guide_busy(), "세바스가 먼저 앉히라고 말함")
	await _close_dialogs(gs)
	await _frames_n(3)
	var slot: Control = scene.find_child("OwnerSlot", true, false)
	var ring: Rect2 = scene._guide.ring_seat(9901, "OwnerSlot").call()
	_check(slot != null and gs.first_guide.ringing() and ring.has_point(slot.get_global_rect().get_center()), "고리 = 빈 주인 칸")
	await _snap("3_seat")
	t.book.seat(t.book.people[0], 9901)
	gs.first_guide.stop_ring()
	scene._close_selection()
	scene._refresh()
	await _frames_n(3)
	await _click_goal(scene)
	var tab: Button = scene.find_child("SmithyTab_exclusive", true, false) as Button
	_check(tab != null and tab.is_visible_in_tree() and tab.button_pressed, "앉힌 뒤 할 일 줄 → 대장간 창 [동료 전용] 탭 (C-278)")
	var craft: Button = scene.find_child("SmithyAction", true, false) as Button
	_check(craft != null and not craft.disabled and scene.find_child("SmithyRow_ex_bram", true, false) != null, "송곳니 목걸이를 만들 수 있음 (%s)" % [craft.text if craft != null else "없음"])
	if craft != null:
		await _click(craft.get_global_rect().get_center())
	var until: int = Time.get_ticks_msec() + 25000  # 벼리는 장면 3.2초 (화면 없이 돌리면 프레임이 훨씬 빠름)
	while Time.get_ticks_msec() < until:
		await process_frame
		if scene.find_child("ForgeShow", true, false) != null:
			break
	await _frames_n(3)
	var show: Button = scene.find_child("ForgeShow", true, false) as Button
	_check(show != null, "벼리는 장면 뒤 완성 카드 · [착용 모습 보기] (C-306)")
	await _click(show.get_global_rect().get_center())
	await create_timer(0.3).timeout
	_check(not is_instance_valid(scene._smithy_screen), "[착용 모습 보기] → 대장간 창은 닫힘")
	await _snap("3_necklace")
	var status: StatusScreen = scene._lord_menu.status
	var own: Button = status.slot_buttons["armor"]
	_check(gs.run.gear_rack.exclusive_of(bram) != null and status.is_visible_in_tree() and status.unit_id == bram and own.text == "송곳니 목걸이" and own.icon != null, "만들면 브람의 상태창이 열리고 「전용」 칸에 목걸이 (%s)" % own.text)
	await create_timer(2.0).timeout
	_check(status.is_visible_in_tree() and not gs.guide_busy() and not gs.run.opening.is_done("p_necklace"), "보는 동안엔 다음 안내가 안 끼어듦")
	scene._lord_menu.close()
	for i in 300:
		await process_frame
		if gs.run.opening.is_done("p_necklace") and gs.guide_busy():
			break
	_check(gs.run.opening.is_done("p_necklace") and gs.guide_busy(), "닫으면 단계 끝 · 다음 안내 (%s)" % String(gs.run.opening.current(false).get("id", "-")))
	await _snap("3_necklace_next")
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)


## 할 일 상자의 서장 줄을 누름
func _click_goal(scene: Control) -> void:
	var row: Button = scene.find_child("MainQuest", true, false) as Button
	_check(row != null, "할 일 줄 「송곳니 목걸이」")
	if row != null:
		await _click(row.get_global_rect().get_center())
	await _frames_n(4)
