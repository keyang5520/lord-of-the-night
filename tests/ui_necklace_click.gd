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
	gs.start_new_run(gs.FIELD_PLAN, true)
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
	var bram: String = gs.run.add_hunter(RunState.rescue_data("h_bram").join_star, RunState.rescue_data("h_bram").job, "브람", "h_bram")
	gs.run.exclusives["h_bram"] = "core"
	scene._opening_said = "p_necklace"
	t.buildings.append({"uid": 9901, "id": "smithy", "pos": Vector2i(20, 26), "days_left": 0, "level": 1, "upgrading": false, "assigned": "", "build_min": 0})
	t.gain("wood", 20)
	await _close_dialogs(gs)
	for entry: Dictionary in (load("res://data/territory/guide.tres") as Resource).get("first"):  # 처음 안내는 다 본 것으로
		gs.guide_mark(String(entry.id))
	scene._focus_building(9901)
	scene._refresh()
	await _frames_n(4)
	await _close_dialogs(gs)  # 처음 건물 창을 연 안내
	scene._scroll_to_exclusives()
	await _frames_n(4)
	var craft: Button = scene.find_child("Craft_ex_bram", true, false) as Button
	_check(craft != null and not craft.disabled, "대장간에 목걸이 제작 단추 (%s)" % [craft.text if craft != null else "없음"])
	if craft != null:
		await _click(craft.get_global_rect().get_center())
	await create_timer(0.3).timeout
	await _snap("3_necklace")
	var status: StatusScreen = scene._lord_menu.status
	var own: Button = status.slot_buttons["armor"]
	_check(gs.run.exclusive_of(bram) != null and status.is_visible_in_tree() and status.unit_id == bram and own.text == "송곳니 목걸이" and own.icon != null, "만들면 브람의 상태창이 열리고 「전용」 칸에 목걸이 (%s)" % own.text)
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
