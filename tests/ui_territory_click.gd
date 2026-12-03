extends SceneTree
## 영지 화면에 실제 마우스 클릭을 넣어 보는 UI 테스트 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_territory_click.gd
## 주의: user://save.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _click(pos: Vector2, button: int = MOUSE_BUTTON_LEFT) -> void:
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var grid: Control = scene._grid
	var bar: Control = scene._bar
	var cs: float = grid.cell_size()
	print("[영지 화면 클릭]  칸 %d픽셀, 건물 바 y %d~%d" % [cs, bar.global_position.y, bar.global_position.y + bar.size.y])
	_check(scene._report_box.visible, "0일 오프닝 창이 뜸")
	scene._report_box.visible = false
	_check(bar.global_position.y + bar.size.y <= 648, "건물 바가 화면 안에 보임")
	_check(grid.global_position.y + 20 * cs <= bar.global_position.y + 1, "지도가 건물 바를 덮지 않음")

	await _click(grid.global_position + Vector2(9.5, 9.5) * cs)
	_check(scene._castle_selected and scene._side.get_child_count() > 0, "성 클릭 → 성 정보 창")
	await _click(grid.global_position + Vector2(12.5, 7.5) * cs)
	_check(scene._prompt.text.begins_with("빈 땅"), "빈 땅 클릭 → 안내 문구 (%s)" % scene._prompt.text)

	# 건물 바의 첫 버튼(주거지)을 진짜로 클릭
	var house_button: Button = null
	for child in bar.get_children():
		if child is Button and child.text.begins_with("주거지"):
			house_button = child
	await _click(house_button.global_position + house_button.size / 2.0)
	_check(scene._mode == 1 and scene._build_id == "house", "건물 바 「주거지」 클릭 → 짓기 모드")
	await _click(grid.global_position + Vector2(12.5, 7.5) * cs)
	_check(scene._t.buildings.size() == 1, "빈 땅 클릭 → 주거지 건설 주문")
	await _click(grid.global_position + Vector2(9.5, 9.5) * cs, MOUSE_BUTTON_RIGHT)
	await _click(grid.global_position + Vector2(12.5, 7.5) * cs)
	_check(scene._selected_uid == scene._t.buildings[0].uid, "오른쪽 클릭으로 짓기 끝 → 지은 건물 클릭 → 선택")

	# 채집 구역: 버튼 → 숲 칸 클릭
	var gather_button: Button = null
	for child in bar.get_children():
		if child is Button and child.text.begins_with("채집 구역"):
			gather_button = child
	await _click(gather_button.global_position + gather_button.size / 2.0)
	var forest := Vector2i(-1, -1)
	for y in 20:
		for x in 20:
			if forest.x < 0 and scene._t.ground(Vector2i(x, y)) == "F":
				forest = Vector2i(x, y)
	await _click(grid.global_position + (Vector2(forest) + Vector2(0.5, 0.5)) * cs)
	_check(scene._t.gather_zones.size() == 1, "「채집 구역」 → 숲 클릭 → 채집 구역 1곳")
	await _click(grid.global_position + Vector2(9.5, 9.5) * cs, MOUSE_BUTTON_RIGHT)

	# 업그레이드 버튼: 사냥막을 지어 완공시킨 뒤 선택
	scene._t.gold += 100
	scene._t.material += 100
	scene._t.place("hunting_lodge", Vector2i(12, 10))
	scene._t.buildings[-1].days_left = 0
	scene._refresh()
	await _click(grid.global_position + Vector2(12.5, 10.5) * cs)
	await process_frame
	var up: Button = null
	for child in scene._side.get_children():
		if child is Button and child.text.begins_with("업그레이드"):
			up = child
	_check(up != null and up.disabled and up.text.contains("재료 부족"), "사냥막 선택 → 업그레이드 버튼 (가죽이 없어 잠김)")
	scene._t.items["hide"] = 3
	scene._refresh()
	await process_frame
	for child in scene._side.get_children():
		if child is Button and child.text.begins_with("업그레이드"):
			up = child
	await _click(up.global_position + up.size / 2.0)
	_check(scene._t.buildings[-1].upgrading, "가죽 3개 → 업그레이드 클릭 → 오늘 낮에 2레벨로")

	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
