extends SceneTree
## 밤 지도 「오늘 밤 갈 곳」: 접고 펴기 · 길 고르기 · 왼쪽 끌기로 옮겨 보기 · 마을 창이 아래 단추와 안 겹침
## 실행: python tests/run_tests.py ui_night_todo_click

var _failures: int = 0
var gs: Node
var scene: NightMapScene


func _initialize() -> void:
	_go.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  ok   " if cond else "  FAIL ", label)
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _mouse(at: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position = at
	e.global_position = at
	root.push_input(e)
	await _frames(1)


func _click(at: Vector2) -> void:
	await _mouse(at, true)
	await _mouse(at, false)
	await _frames(2)


func _drag(from: Vector2, by: Vector2) -> void:
	await _mouse(from, true)
	for i in 4:
		var e := InputEventMouseMotion.new()
		e.relative = by / 4.0
		e.position = from + by * (i + 1) / 4.0
		e.global_position = e.position
		e.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(e)
		await _frames(1)
	await _mouse(from + by, false)


func _open() -> void:
	if current_scene != null:
		current_scene.queue_free()
		await _frames(2)
	scene = (load(gs.NIGHT_MAP_SCENE) as PackedScene).instantiate()
	root.add_child(scene)
	current_scene = scene
	await _frames(30)
	if is_instance_valid(scene._story_layer):  # 돌아왔을 때 뜨는 글 장면은 여기서 안 봄
		scene._story_layer.free()
	scene._clear_pin_box()  # 선 자리에 핀이 있어 창이 떴으면 닫고 시작
	await _frames(2)


func _row(kind: String) -> Dictionary:
	for row: Dictionary in scene.quest_rows():
		if String(row.kind) == kind and String(row.at) != "":
			return row
	return {}


func _card(kind: String) -> Button:
	return scene.find_child("QuestRow%d" % scene.quest_rows().find(_row(kind)), true, false) as Button


func _settle() -> void:
	scene._peek_left = 0.0
	var until: int = Time.get_ticks_msec() + 5000
	while (scene._tour_on or scene._cam_off != Vector2.ZERO) and Time.get_ticks_msec() < until:
		scene._peek_left = 0.0
		await process_frame


func _go() -> void:
	root.size = Vector2i(1152, 648)
	gs = root.get_node("GameState")
	gs.guide_set_on(false)
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.run.night_index += 1
	NightTodo.fold = NightTodo.Fold.AUTO
	await _open()
	var night: NightMapLogic = gs.night_map
	night.rules = night.rules.duplicate()
	night.rules.small_chance = ""
	var panel: Control = scene.find_child("QuestPanel", true, false)
	var toggle: Button = scene.find_child("QuestButton", true, false)
	var home: Control = scene.find_child("Home", true, false)

	print("[길 고르기]")
	_check(panel.visible, "밤 시작에는 펴져 있음")
	_check(not panel.get_global_rect().intersects(home.get_global_rect()), "편 목록이 [귀환]을 안 덮음 (%s)" % panel.get_global_rect())
	var main_at: String = scene._goal_real
	_check(main_at != "" and main_at == String(_row("main").at) and scene._goal_text().begins_with("★ "), "처음에는 메인이 이끔 (%s · %s)" % [main_at, scene._goal_text()])
	var lane: String = String(_row("lane").at)
	_card("lane").pressed.emit()
	await _settle()
	_check(scene._goal_real == lane and not scene._guide.is_empty() and String((scene._guide.path as Array).back()) == lane, "옆길 카드 → 금빛 길 · 고리가 그리로 (%s)" % scene._goal_real)
	_check(not panel.visible and toggle.tooltip_text.contains(String(_row("lane").name)), "고르면 접히고 단추 설명에 고른 곳 (%s)" % toggle.tooltip_text)
	_check(scene._star_sites.has(main_at), "다른 길을 고르면 메인 자리에 작은 ★")
	await _open()
	panel = scene.find_child("QuestPanel", true, false)
	toggle = scene.find_child("QuestButton", true, false)
	_check(scene._goal_real == lane, "싸움에서 돌아와도 고른 길 그대로")
	NightTodo.fold = NightTodo.Fold.OPEN
	scene._refresh()
	_card("main").pressed.emit()
	await _settle()
	_check(scene._goal_real == main_at and NightTodo.picked(night) == "", "메인 카드 → 메인으로")
	NightTodo.pick(night, lane)
	var was: String = night.site
	night.site = lane
	scene._refresh()
	_check(NightTodo.picked(night) == "", "고른 곳에 닿으면 메인으로")
	night.site = was
	scene._refresh()

	print("[접고 펴기]")
	NightTodo.fold = NightTodo.Fold.AUTO
	NightTodo._seen_night = 0
	scene._refresh()
	_check(panel.visible, "아직 안 움직인 밤: 펴짐")
	scene._fly_to = "x"
	scene._sync_todo()
	_check(not panel.visible and toggle.tooltip_text.contains("칸"), "첫 이동에서 저절로 접힘 (%s)" % toggle.tooltip_text)
	_check(toggle.get_global_rect().end.x <= 1152.0 and toggle.size.x <= 40.0 and toggle.size.y <= 32.0, "작은 네모 단추 %s" % toggle.get_global_rect())
	scene._fly_to = ""
	scene._sync_todo()
	await _frames(3)
	await _click(toggle.get_global_rect().get_center())
	_check(not panel.visible, "단추로 접음")
	night.minutes = 60
	scene._refresh()
	await _click(toggle.get_global_rect().get_center())
	_check(panel.visible, "단추로 펴면 움직인 뒤에도 펴져 있음")
	await _click(toggle.get_global_rect().get_center())
	night.minutes = 0
	await _open()
	panel = scene.find_child("QuestPanel", true, false)
	toggle = scene.find_child("QuestButton", true, false)
	_check(not panel.visible, "직접 접었으면 다음에도 접힌 채")

	print("[왼쪽 끌기]")
	for step: int in [0, NightMapScene.ZOOMS.size() - 1]:
		scene._set_zoom(step)
		await _settle()
		var from: Vector2 = scene._origin()
		await _drag(Vector2(330, 480), Vector2(-120, -60))
		_check((scene._origin() - from).distance_to(Vector2(-120, -60)) < 3.0 and scene._fly_to == "", "%s: 끈 만큼 옮겨짐 · 이동은 안 함 (%s)" % [NightMapScene.ZOOM_NAMES[step], scene._origin() - from])
		_check((scene.find_child("ZoomHome", true, false) as Control).visible, "[내 자리]가 보임")
		var last: Vector2 = scene._origin()
		scene._look_home()
		_check(scene._origin().distance_to(last) < 3.0, "되돌아올 때 튀지 않음")
		await _settle()
		_check(scene._origin().distance_to(from) < 3.0, "제자리로")
	scene._set_zoom(1)
	scene._look_by(Vector2(-9000, 0))
	var edge_x: float = scene._map_to_screen(scene._land().position).x
	_check(edge_x > 200.0, "왼쪽 끝 땅을 상자 밖으로 꺼낼 수 있음 (%.0fpx)" % edge_x)
	scene._look_by(Vector2(18000, 0))
	edge_x = scene._map_to_screen(scene._land().end).x
	_check(edge_x < 1152.0 - 330.0, "오른쪽 끝 땅을 판 밖으로 꺼낼 수 있음 (%.0fpx)" % edge_x)
	scene._look_home()
	await _settle()
	scene._set_zoom(0)
	await _settle()
	var next: String = ""
	for id: String in night.movable_neighbors():
		var at: Vector2 = scene._site_pos(id)
		if Rect2(20, 130, 1100, 400).has_point(at):
			next = id
	_check(next != "", "누를 옆 칸 %s" % next)
	await _mouse(scene._site_pos(next), true)
	_check(scene._fly_to == "", "누르는 동안은 안 떠남")
	await _mouse(scene._site_pos(next), false)
	_check(scene._fly_to == next, "끌지 않고 떼면 이동")
	while scene._fly_to != "":
		await process_frame
	await _settle()

	print("[마을 창]")
	home = scene.find_child("Home", true, false)
	var pin: Control = scene.find_child("PinPanel", true, false)
	NightTodo.fold = NightTodo.Fold.OPEN
	for id: String in ["w_t7", "s_t7", "n_t7", "e_t7"]:
		for late: bool in [false, true]:
			night.site = id
			night.minutes = night.night_length - 30 if late else 0
			scene._lord_at = Vector2.INF
			scene._refresh()
			scene._show_pin()
			await _frames(6)
			var box: Rect2 = pin.get_global_rect()
			var hits: Array = [home, scene._menu_button, scene._log_button, toggle].filter(func(c: Control) -> bool: return c.get_global_rect().intersects(box))
			_check(pin.visible and hits.is_empty() and Rect2(0, 0, 1152, 648).encloses(box) and not panel.visible, "%s%s: 단추와 안 겹침 %s" % [id, " (늦은 밤)" if late else "", box])
	for id: String in ["w_t14", "s_t14", "n_t14", "e_t14", "p_ne", "p_es", "p_wn", "p_sw"]:  # 작은 마을: 고를 것이 안 잘림
		night.flags[Flags.BASE_OPEN + id] = true
		night.pins[id] = night.pins_maker.make_pin("base", id, [] as Array[NightEventData])
		night.site = id
		night.minutes = 0
		scene._lord_at = Vector2.INF
		scene._refresh()
		scene._show_pin()
		await _frames(6)
		var seen: Rect2 = scene._pin_scroll.get_global_rect().grow(1.0)
		var cut: Array = pin.find_children("Pin_*", "Button", true, false).filter(func(b: Button) -> bool: return not seen.encloses(b.get_global_rect()))
		_check(pin.visible and cut.is_empty(), "%s: 고를 것 %d개가 다 보임 (남는 높이 %d)" % [night.map.site(id).name, night.site_work.pin_options().size(), scene._side_room() - scene._pin_box.size.y])
	toggle = scene.find_child("QuestButton", true, false)
	await _click(toggle.get_global_rect().get_center())
	_check(panel.visible and not pin.visible, "마을 창 위에서 목록을 펴면 잠깐 바뀜")
	await _click(toggle.get_global_rect().get_center())
	_check(not panel.visible and pin.visible, "접으면 마을 창이 돌아옴")
	var fold: Button = scene.find_child("PinFold", true, false)
	var behind: Vector2 = pin.get_global_rect().get_center()
	_check(fold.visible and not fold.get_global_rect().intersects(toggle.get_global_rect()) and not fold.get_global_rect().intersects(pin.get_global_rect()), "[창 접기]가 창 위에 (%s)" % fold.get_global_rect())
	await _click(fold.get_global_rect().get_center())
	_check(not pin.visible and not panel.visible and toggle.size.x <= 40.0, "창을 접으면 오른쪽 위에 작은 단추만")
	var from: Vector2 = scene._origin()
	await _drag(behind, Vector2(-60, 30))
	_check(scene._origin() != from, "창이 있던 자리의 지도를 만질 수 있음")
	await _click(toggle.get_global_rect().get_center())
	await _click(toggle.get_global_rect().get_center())
	_check(not pin.visible and not panel.visible, "목록을 폈다 접어도 접은 창은 접힌 채")
	await _click(fold.get_global_rect().get_center())
	_check(pin.visible, "다시 누르면 창이 돌아옴")
	for i in 14:  # 아주 긴 창도 안에서 굴림
		scene._pin_box.add_child(scene._small_line("Long", "긴 줄", Color.WHITE))
	await _frames(4)
	_check(not pin.get_global_rect().intersects(home.get_global_rect()), "긴 창은 안에서 굴림 (%s)" % pin.get_global_rect())
	print("모두 통과" if _failures == 0 else "실패 %d개" % _failures)
	quit(1 if _failures > 0 else 0)
