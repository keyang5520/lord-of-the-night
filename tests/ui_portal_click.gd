extends SceneTree
## 영지 포탈 → 사냥 맵 확인 창 (screens.md ⑱, R-12). 실제 클릭·키 입력 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_portal_click.gd
## 주의: user://save.json을 새로 만들었다가 지운다.

var _failures: int = 0


func _initialize() -> void:
	RunState.hunt_on = true  # C-037: 포탈 → 사냥 맵까지 확인
	# 마우스를 가만히 두면 툴팁 창이 떠서 다음 클릭을 가로챌 수 있음 → 테스트에선 툴팁 끔
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(120.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (120초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()  # 진짜 마우스처럼 먼저 올려 둠 (hover 상태)
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _portal_point(scene: Control) -> Vector2:
	var r: Rect2i = scene._t.map.portal_rect()
	scene._grid.focus_cell(Vector2(r.position) + Vector2(r.size) / 2.0)  # 성벽 지도: 성문은 아래 끝 (2026-12-11)
	return scene._grid.global_position + scene._grid.cell_to_screen(Vector2(r.position) + Vector2(r.size) / 2.0)


func _find_button(parent: Node, prefix: String) -> Button:
	for child in parent.get_children():
		if child is Button and (child as Button).text.begins_with(prefix):
			return child
		var found: Button = _find_button(child, prefix)
		if found != null:
			return found
	return null


func _all_text(node: Node) -> String:
	var text: String = (node as Label).text if node is Label else ""
	for child in node.get_children():
		text += " " + _all_text(child)
	return text


## 조용한 날을 22:00 재우기 → 잠들기로 넘겨 마지막 조용한 날 아침 화면을 돌려줌
func _skip_quiet_days(scene: Control) -> Control:
	var gs: Node = root.get_node("GameState")
	while gs.run.is_quiet_day():
		scene._report_box.visible = false
		scene._minute = scene.bed_minute()
		var day: int = gs.run.territory_day()
		scene._go_to_bed()  # 하루 끝 보고 창 없이 바로 잠들기 → 다음 날 (2026-12-09)
		await _frames(10)
		_check(current_scene != scene and gs.run.territory_day() == day + 1, "%d일 재움 → 보고 창 없이 %d일 새벽" % [day, gs.run.territory_day()])
		scene = current_scene
	scene._report_box.visible = false
	scene._run.dawn_pending = false
	return scene


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true  # 컷씬은 ui_territory_click에서 봄
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	await _frames(10)
	var scene: Control = current_scene
	if is_instance_valid(scene._talk):  # 세바스 대화창은 ui_territory_click에서 봄
		scene._talk.get_parent().queue_free()
		scene._talk = null
	scene._report_box.visible = false
	print("[0일: 포탈]")
	_check(scene._t.map.portal_rect().size == Vector2i(2, 1) and scene._t.map.portal_rect().end.y == scene._t.map.size().y, "성벽 아래 가운데 성문 2칸 = 밤 사냥 출발 (%s)" % scene._t.map.portal_rect())
	_check(scene._t.place_block_reason("house", scene._t.map.portal_rect().position) != "", "성문 자리에는 못 지음")
	print("[조용한 날: 꺼진 돌문 (C-020)]")
	await _click(_portal_point(scene))
	var text0: String = _all_text(scene._portal_box)
	_check(scene._portal_box.visible and text0.contains("꺼진 돌문") and text0.contains("조용히 지내시죠"), "0일 포탈 → 꺼진 돌문 (%s)" % text0.strip_edges())
	await _click(_find_button(scene._portal_box, "닫기").global_position + Vector2(10, 10))
	_check(not scene._portal_box.visible and not scene._day_done, "「닫기」 → 낮 계속")
	scene = await _skip_quiet_days(scene)
	print("[%d일 (마지막 조용한 날)]" % gs.run.territory_day())
	await _click(_portal_point(scene))
	_check(_all_text(scene._portal_box).contains("재우고 나면 문이 열립니다"), "마지막 조용한 날도 재우기 전엔 잠김")
	await _key(KEY_ESCAPE)
	scene._minute = scene.bed_minute()
	scene.show_day_report = true  # 보고 창을 띄워 두고 버튼을 직접 누름
	scene._go_to_bed()
	await _frames(5)
	_check(scene._day_done and _all_text(scene._report_box).contains("저 문이 오늘 처음 빛납니다"), "재우면 보고 + 세바스 포탈 안내")
	scene._report_box.visible = false
	await _click(_portal_point(scene))
	_check(scene._portal_box.visible and _all_text(scene._portal_box).contains("사냥 맵으로 이동하시겠습니까?"), "보고 뒤 포탈 → 「이동하시겠습니까?」")
	_check(_all_text(scene._portal_box).contains("미라벨") and not _all_text(scene._portal_box).contains("볼크"), "첫 밤은 영주 혼자")
	await _key(KEY_ENTER)
	await _frames(10)
	_check(current_scene.scene_file_path == gs.NIGHT_MAP_SCENE and gs.run.current_day() == 3 and not gs.run.prologue, "→ 3일 밤 지도 (%s)" % current_scene.scene_file_path)

	# 새 런: 조용한 날 → 첫 사냥 해 질 녘 → 쉬기 → 다음 낮 (프롤로그가 아닌 낮)
	OpeningCutscene.skip_next = true  # 컷씬은 ui_territory_click에서 봄
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	await _frames(10)
	scene = await _skip_quiet_days(current_scene)
	scene._report_box.visible = false
	scene._minute = scene.bed_minute()
	scene.show_day_report = true  # 보고 창을 띄워 두고 버튼을 직접 누름
	scene._go_to_bed()
	await _frames(3)
	scene._depart()
	await _frames(10)
	current_scene._rest()
	await _frames(10)
	scene = current_scene
	print("[%d일 낮: 포탈]" % scene._t.day)
	scene._report_box.visible = false
	scene._run.dawn_pending = false
	await _click(_portal_point(scene))
	_check(scene._portal_box.visible and _all_text(scene._portal_box).contains("아직 해가 떠 있습니다"), "낮 포탈 클릭 → 낮 문구")
	_check(_all_text(scene._portal_box).contains("검은 숲"), "창에 갈 지역 (%s)" % _all_text(scene._portal_box).strip_edges())
	var minute: float = scene._minute
	await _frames(3)
	_check(scene._minute == minute, "창이 떠 있는 동안 낮 시계 멈춤")
	await _key(KEY_ESCAPE)
	_check(not scene._portal_box.visible and not scene._day_done, "Esc → 아니오 (낮 계속)")
	await _click(_portal_point(scene))
	await _click(_find_button(scene._portal_box, "아니오").global_position + Vector2(10, 10))
	_check(not scene._portal_box.visible and not scene._day_done, "「아니오」 클릭 → 아무 일 없음")
	await _click(_portal_point(scene))
	var night_before: int = gs.run.night_index
	await _key(KEY_ENTER)
	await _frames(10)
	_check(current_scene.scene_file_path == gs.NIGHT_MAP_SCENE, "Enter → 남은 낮 빨리 감기 → 보고 창 없이 밤 지도 (%s)" % current_scene.scene_file_path)
	_check(gs.run.night_index == night_before + 1 and gs.field_region_chosen and gs.has_save(), "다음 밤 · 지역 고름 · 자동 저장")

	gs.delete_save()
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
