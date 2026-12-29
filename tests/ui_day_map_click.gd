extends SceneTree
## 낮에 보는 지도 (C-222): 시계 상자 「지도 (M)」 버튼 (첫 밤을 다녀온 뒤부터) · M 키 → 보기만 되는 밤의 땅 지도. 실제 클릭 · 키 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_day_map_click.gd
## (화면 그림으로 볼 때: --headless 없이 끝에 -- shot=폴더)

## 주의: 여기서 DayMapWindow 이름을 쓰지 않음 (오토로드보다 먼저 컴파일돼 GameState를 못 찾음)

var _failures: int = 0


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (60초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _click(pos: Vector2, button_index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button_index
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _press(button: Control, button_index: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	await _click(button.global_position + button.size / 2.0, button_index)
	await _frames(2)


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _find(parent: Node, node_name: String) -> Node:
	return parent.find_child(node_name, true, false)


func _shot(file: String) -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			await _frames(3)
			root.get_texture().get_image().save_png(a.trim_prefix("shot=").path_join(file))


func _map_button(scene: Control) -> Button:
	return _find(scene, "MapButton") as Button


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	print("[첫 밤 전: 버튼 없음]")
	gs.start_test_run("res://data/run/test_solo_day1.json")
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(10)
	var scene: Control = current_scene
	_check(_map_button(scene) != null and not _map_button(scene).visible, "1일 낮: 「지도 (M)」 숨김")
	await _key(KEY_M)
	_check(not is_instance_valid(scene.day_map), "1일 낮: M을 눌러도 안 열림")
	await _shot("1_day1.png")
	gs.run.territory.unlocks.note("night_return")
	gs.run.field_flags["seen:w_t1"] = true
	scene.refresh()
	await _frames(2)
	_check(_map_button(scene).visible, "첫 밤을 다녀온 뒤: 버튼 보임")
	await _key(KEY_M)
	await _frames(3)
	_check(is_instance_valid(scene.day_map) and scene.day_map._night.west_only and scene.day_map._night.pins.keys().all(func(id: String) -> bool: return scene.day_map._night.prologue_site(id)), "서장 동안: 서쪽 다섯 칸만")
	await _shot("2_prologue.png")
	await _key(KEY_M)

	print("[6일 낮: 버튼 · 보기만]")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	gs.first_guide.clear()
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(10)
	scene = current_scene
	gs.first_guide.clear()
	scene.report_box.visible = false
	for box: Node in [scene.talk, scene.map_scene, scene.cutscene]:
		if is_instance_valid(box):
			box.queue_free()
	await _frames(3)
	var run: RunState = gs.run
	run.field_flags["seen:w_t6"] = true
	run.field_flags["seen:e_t3"] = true
	var button: Button = _map_button(scene)
	var day: Control = scene.hud._countdown
	_check(button.visible and button.get_global_rect().position.x >= day.get_global_rect().end.x - 1.0 and absf(button.get_global_rect().get_center().y - day.get_global_rect().get_center().y) < 6.0, "「달력」 바로 옆 (%s · %s)" % [day.get_global_rect(), button.get_global_rect()])
	_check(scene.hud.time_panel.size.x <= TerritoryHud.SIDE_INNER + TerritoryHud.SIDE_MARGIN * 2.0 + 6.0 and scene.hud.time_panel.get_global_rect().encloses(button.get_global_rect()), "시계 상자 너비 그대로, 버튼이 안에 들어감 (%s)" % scene.hud.time_panel.size)
	await _shot("3_day6.png")
	var before: String = JSON.stringify(run.to_dict())
	var dice: int = run.rng.state
	run.day_map()
	_check(JSON.stringify(run.to_dict()) == before and run.rng.state == dice, "봐도 아무것도 안 바뀜 (저장 내용 · 주사위)")
	await _press(button)
	var w: Control = scene.day_map
	_check(is_instance_valid(w), "버튼 → 지도")
	if not is_instance_valid(w):
		quit(1)
		return
	await _frames(3)
	_check((_find(w, "DayMapLine") as Label).text == "18:00부터 출정", "위에 「18:00부터 출정」")
	_check(w._marks.is_empty() and w._arrow_at == "" and _find(w, "MaterialMarks") == null and (_find(w, "LegendText") as Label).text == w.RING_LEGEND, "「지도 (M)」로 열면 재료 고리 없음 (C-318)")
	var minute: float = scene.minute
	await _frames(10)
	_check(scene.minute == minute, "보는 동안 시계 멈춤")
	_check(w._night.pins.values().all(func(p: Dictionary) -> bool: return String(p.kind) in ["boss", "core", "clue", "base", "abduct", "rescue", "prep"]), "정해진 것만 (무작위 무리 없음)")
	await _shot("4_map_mid.png")
	await _click(w.get_global_transform() * w._site_pos("w_t1"))
	await _frames(20)
	_check(w._night.site == run.day_map().site and w._night.minutes == 0 and gs.night_map == null, "자리를 눌러도 이동 안 함")
	_check(w._hover == "w_t1" and not w._hover_lines("w_t1").is_empty(), "마우스 상자: %s" % [w._hover_lines("w_t1")])
	await _shot("5_hover.png")
	_check(w._zoom_step == w.ZOOM_AROUND, "열면 「둘레」")
	for i in 4:
		await _press(_find(w, "DayMapZoom_%d" % i))
		_check(w._zoom_step == i and (_find(w, "DayMapZoom_%d" % i) as Button).text == w.ZOOM_NAMES[i], "확대 %d단계 「%s」" % [i, w.ZOOM_NAMES[i]])
		await _shot("6_zoom_%d.png" % i)
	_check(_find(w, "DayMapZoom_4") == null and _find(w, "ZoomIn") == null, "버튼은 넷 · 밤 지도의 [-] [+]는 없음")
	var legend: Control = _find(w, "DayMapLegend")
	var last: Control = _find(w, "DayMapZoom_3")
	_check(legend.get_global_rect().grow(1.0).encloses(last.get_global_rect()), "버튼 넷이 아래 설명 판 안에 다 들어감")
	w._set_zoom(0)
	# D를 누르면 이 지도만 옮겨지고 뒤의 영지 카메라는 그대로 (C-309)
	var land_origin: Vector2 = scene.grid_view.origin
	var look: Vector2 = w._look
	Input.action_press("camera_right")
	await _frames(12)
	Input.action_release("camera_right")
	await _frames(1)
	_check(w._look.x > look.x and scene.grid_view.origin == land_origin, "D → 지도만 오른쪽으로 · 영지 카메라는 그대로")
	# 휠: 마우스 아래 점이 그 자리에
	var mouse: Vector2 = w.map_rect.get_center() + Vector2(-90, 40)
	var under: Vector2 = (mouse - w._origin()) / w._span()
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = w.get_global_transform() * mouse
	wheel.global_position = wheel.position
	root.push_input(wheel)
	await _frames(2)
	var off: float = (w._origin() + under * w._span()).distance_to(mouse)
	var edge: bool = w._clamped(w._look + Vector2(0.01, 0.0)).is_equal_approx(w._clamped(w._look)) or w._clamped(w._look + Vector2(0.0, 0.01)).is_equal_approx(w._clamped(w._look))  # 원 끝에서는 땅 안에 멈춤
	_check(w._zoom_step == 1 and (off <= 2.0 or edge), "휠 아래 → 조금 멀리 · 마우스 아래 점이 그 자리에 (%.1fpx)" % off)
	w._set_zoom(0)
	var cam: Vector2 = w._look
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(500, 300)
	press.global_position = press.position
	root.push_input(press)
	var drag := InputEventMouseMotion.new()
	drag.position = Vector2(700, 300)
	drag.global_position = drag.position
	drag.relative = Vector2(200, 0)
	root.push_input(drag)
	press = press.duplicate()
	press.pressed = false
	press.position = Vector2(700, 300)
	root.push_input(press)
	await _frames(2)
	_check(w._look.x < cam.x and not w._dragging, "끌면 옮겨 봄")
	await _key(KEY_ESCAPE)
	await _frames(2)
	_check(not is_instance_valid(scene.day_map) and _find(root, "PauseMenu") == null, "Esc → 지도만 닫힘")
	await _key(KEY_M)
	await _frames(2)
	_check(is_instance_valid(scene.day_map), "M → 열림")
	await _press(_find(scene.day_map, "DayMapClose"))
	_check(not is_instance_valid(scene.day_map), "✕ → 닫힘")

	print("[18:00 뒤 · 큰 창]")
	scene.terr.dusk_day = scene.terr.day
	root.size = Vector2i(1920, 1080)
	await _frames(4)
	TownWindows.open_day_map(scene)
	await _frames(3)
	w = scene.day_map
	_check((_find(w, "DayMapLine") as Label).text.begins_with("지금 출정할 수 있음"), "18:00 뒤엔 「지금 출정할 수 있음」")
	var view: Vector2 = w.get_viewport_rect().size
	_check(absf(w.get_global_rect().size.x * 1.0 - view.x) < 2.0 or absf(w.get_global_rect().size.y - view.y) < 2.0, "큰 창에서도 화면에 꽉 참 (%s / %s)" % [w.get_global_rect(), view])
	await _click(root.get_final_transform() * (w.get_global_transform() * w._site_pos("w_t1")))
	_check(w._hover == "w_t1", "큰 창에서도 마우스 자리가 맞음")
	await _shot("7_big_evening.png")
	print("%s (실패 %d)" % ["모두 통과" if _failures == 0 else "실패 있음", _failures])
	quit(1 if _failures > 0 else 0)
