extends SceneTree
## C-308 화면: 자리 채우기 단추 · 철거 끄는 동안의 네모와 고른 수 · 도구 마우스 · 쫓기는 피난민 줄 · 밤 지도 할 일 접기와 자리 보여 주기.
##   Godot --headless --path . --script res://tests/ui_c308_click.gd  (화면 찍기: -- shot=폴더)

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	create_timer(60.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _snap(file: String) -> void:
	if _shot == "":
		return
	await _frames(4)
	root.get_texture().get_image().save_png(_shot.path_join(file + ".png"))


## 1막에서 꺼 둔 일을 이 테스트에서만 켬 (붙잡고 있어야 캐시가 안 풀림)
var _act_rules: TerritoryRules = load("res://data/territory/rules.tres")


func _run() -> void:
	_act_rules.act1_off = PackedStringArray(Array(_act_rules.act1_off).filter(func(id: String) -> bool: return not ["wanted_hide"].has(id)))
	await process_frame
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	var t: TerritoryLogic = run.territory
	t.first_days = true
	t.audit.result = {}
	t.audit.refugee_choice = ""
	t.audit.take_refugees("all")
	run.quests.update([] as Array[String])
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	var s: Control = current_scene
	t = s.terr
	s.day_speed = 0
	s.report_box.visible = false
	if is_instance_valid(s.talk):
		s.talk.get_parent().queue_free()
		s.talk = null
	print("[철거 끌기 · 마우스]")
	var grid: Control = s.grid_view
	var tree := Vector2i(-1, -1)
	for y in t.map.size().y:
		for x in t.map.size().x:
			if tree.x < 0 and x > 4 and y > 4 and t.ground(Vector2i(x, y)) == "F" and t.building_at(Vector2i(x, y)).is_empty():
				tree = Vector2i(x, y)
	s.pick_tool("demolish")
	grid.focus_cell(Vector2(tree))
	await _frames(2)
	s.hover_cell = tree
	grid.pick_hover = tree
	grid.tool_look()
	_check(grid.mouse_default_cursor_shape == ToolCursor.PICK, "나무 위: 곡괭이")
	s.box_from = tree
	s.hover_cell = tree + Vector2i(7, 5)
	grid.queue_redraw()
	var n: Dictionary = ClearWork.count_clear_box(t, tree, s.hover_cell)
	await _snap("c308_1_box")
	var want: int = 0
	for key: String in n:
		want += int(n[key])
	s.box_from = Vector2i(-1, -1)
	_check(want > 0 and ClearWork.mark_clear_box(t, tree, s.hover_cell) == want, "보여 준 수 %s = 실제로 표시된 수" % [n])
	_check(ClearWork.count_clear_box(t, tree, s.hover_cell).is_empty() and not ClearWork.count_clear_box(t, tree, s.hover_cell, true).is_empty(), "다시 끌면 취소할 수")
	s.set_mode(s.Mode.BUILD, "house")
	s.hover_cell = t.map.castle_rect().position if t.map.has_method("castle_rect") else Vector2i(t.castle_center())
	grid.tool_look()
	_check(grid.mouse_default_cursor_shape == ToolCursor.NO, "못 짓는 곳: 금지")
	s.pick_tool("select")
	_check(grid.mouse_default_cursor_shape == Control.CURSOR_ARROW, "도구를 놓으면 화살표")
	if DisplayServer.get_name() != "headless":
		var sheet: Image = Image.create_empty(34 * 3, 34, false, Image.FORMAT_RGBA8)
		for i in 3:
			sheet.blit_rect(ToolCursor.picture((load("res://assets/icons/%s.svg" % ToolCursor.LOOKS[i][1]) as Texture2D).get_image(), ToolCursor.LOOKS[i][2]), Rect2i(0, 0, 34, 34), Vector2i(34 * i, 0))
		sheet.save_png(_shot.path_join("c308_2_cursor.png"))
	print("[쫓기는 피난민]")
	s.refresh()
	await _frames(2)
	var row: Button = s.find_child("SideTodo_sq_refugees", true, false) as Button
	_check(row != null, "할 일 「쫓기는 피난민 숨기기」")
	if row != null:
		_check((row.find_child("Left", true, false) as Label).text == "쫓기는 피난민 4명 숨기기", (row.find_child("Left", true, false) as Label).text)
		row.pressed.emit()
	await _frames(3)
	_check(String(s.side_view).begins_with("resident:"), "누르면 그 사람 창 (%s)" % s.side_view)
	await _snap("c308_3_refugee")
	print("[자리 채우기]")
	s.open_residents("")
	await _frames(4)
	var fill: Button = root.find_child("AutoAll", true, false) as Button
	_check(fill != null and root.find_child("AutoFill", true, false) != null, "단추 둘")
	await _snap("c308_4_seats")
	fill.pressed.emit()
	await _frames(3)
	var box: Node = root.find_child("ConfirmBox", true, false)
	_check(box != null, "바꾸기 전에 물음")
	await _snap("c308_5_confirm")
	if box != null:
		(box.find_child("ConfirmYes", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(t.book.plan_seats(true).is_empty(), "예: 배치가 바뀜")
	print("[밤 지도]")
	t.guide_on = false
	run.quests.sides.clear()
	run.quests.update([] as Array[String])
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(12)
	var map: Control = current_scene
	var list: Node = map.find_child("QuestPanel", true, false)
	print("    ", String(map.quest_lines()).replace("\n", " / "))
	var lines: Callable = func() -> Array: return list.find_children("QuestRow*", "Button", true, false)
	var toggle: Button = map.find_child("QuestButton", true, false) as Button
	_check((list as Control).visible and list.find_child("GuideHead", true, false) != null, "밤 시작에는 「오늘 밤 갈 곳」이 펴져 있음")
	toggle.button_pressed = false
	await _frames(2)
	_check(not (list as Control).visible and toggle.tooltip_text.contains("★ "), "접으면 작은 단추만 (%s)" % toggle.tooltip_text)
	await _snap("c308_6_fold")
	toggle.button_pressed = true
	await _frames(2)
	_check(lines.call().size() == map.quest_rows().size() and lines.call().size() > 1, "펴면 모두 (%d줄)" % lines.call().size())
	await _snap("c308_7_open")
	var go: Button = null
	for b: Button in lines.call():
		if go == null and not b.disabled:
			go = b
	_check(go != null, "누를 수 있는 줄")
	if go != null:
		go.pressed.emit()
		await create_timer(1.2).timeout
		_check(map._tour_on and map._tour_marks.size() == 1, "지도가 그 자리로 (%s)" % [map._tour_marks])
		await _snap("c308_8_show")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		map._gui_input(click)
		await create_timer(1.3).timeout
		_check(not map._tour_on, "누르면 제자리로")
	print("FAIL %d" % _failures if _failures > 0 else "ALL OK")
	quit(1 if _failures > 0 else 0)
