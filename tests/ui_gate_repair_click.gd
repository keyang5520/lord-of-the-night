extends "res://tests/ui_guide_click.gd"
## 성의 부서진 포탈 고치기 화면 테스트 (C-335): 서장엔 못 고침 → 누르면 확인 창 → [고친다] → 건축공이 와서 고침 → 꺼진 포탈 → 켜진 그림
## 실행: Godot --headless --path . --script res://tests/ui_gate_repair_click.gd
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.


func _shot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/repair_%s.png" % name)


func _texts() -> String:
	var out: String = ""
	if ConfirmBox.is_open():
		for l: Node in ConfirmBox.current.find_children("*", "Label", true, false):
			out += (l as Label).text + " / "
	return out


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	gs.run.opening.skip()
	change_scene_to_file(gs.run_scene())
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var t: TerritoryLogic = scene.terr
	if is_instance_valid(scene.talk):
		scene.talk.skip_to_end()
		await process_frame
		var alone: Button = _find_button(scene.talk, "혼자 하기")
		if alone != null:
			await _click(alone.global_position + alone.size / 2.0)
	for i in 10:
		await process_frame
	await _close_dialogs(gs)
	var b: Dictionary = t.gate_building()
	var spot: Vector2 = scene.grid_view.global_position + scene.grid_view.cell_to_screen(Vector2(b.pos) + Vector2(3, 3))
	_check(Rect2(0, 0, 1152, 520).has_point(spot) and PortalSide.gate_art(t, b) == "portal_broken", "처음 화면에 부서진 포탈이 보임")
	t.gate.opening = true
	PortalSide.show_portal_pick(scene)
	await process_frame
	_check(_texts().contains("지붕부터") and not _texts().contains("고친다"), "서장 동안: 못 고침 (%s)" % _texts())
	ConfirmBox.close_any()
	t.gate.opening = false
	await _click(spot)
	for i in 4:
		await process_frame
	_check(_texts().contains("부서진 포탈을 고치") and _texts().contains("돌"), "누르면 확인 창 (%s)" % _texts())
	await _shot("1")
	if not ConfirmBox.is_open():
		_done(gs)
		return
	var stone: int = t.stone
	ConfirmBox.current.close(true)
	for i in 4:
		await process_frame
	_check(t.is_build_site(b) and t.stone == stone - 20, "[고친다] → 공사 시작 (돌 %d → %d)" % [stone, t.stone])
	_check(scene.selected_uid == 0, "건물 창은 안 뜸 (작은 창만)")
	await _shot("2")
	await _click(spot)
	for i in 4:
		await process_frame
	_check(_texts().contains("고치는 중") and _texts().contains("남은 공사"), "고치는 동안 누르면 남은 시간 (%s)" % _texts())
	ConfirmBox.close_any()
	for i in 900:
		if t.gate_whole():
			break
		t.advance(1.0) if t.has_method("advance") else t.add_build_work(b, 1.0)
	_check(t.gate_whole() and PortalSide.gate_art(t, b) == "portal", "다 고치면 꺼진 포탈")
	scene.refresh()
	await _shot("3")
	gs.run.field_flags["base_open:w_t7"] = true
	gs.run.sync_portal()
	scene.refresh()
	_check(PortalSide.gate_art(t, b) == "portal_lit", "마을과 이으면 켜짐")
	await _shot("4")
	_done(gs)


func _done(gs: Node) -> void:
	gs.delete_save()
	gs.clear_suspend()
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
