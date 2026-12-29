extends SceneTree
## 문 앞의 사람들 누르기 (C-344): 5일 피난민 · 요나스의 가족을 한 사람씩, 그리고 느낌표를 실제 마우스로 누름.
##   Godot --path . --script res://tests/ui_lie_door_click.gd

var _failures: int = 0
var s: Control


func _initialize() -> void:
	create_timer(150.0).timeout.connect(func() -> void:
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


## 창 · 안내를 치우고 그 자리를 왼쪽 클릭. 장면이 열렸나 (열렸으면 닫음)
func _opens(cell: Vector2, up: float) -> bool:
	root.get_node("GameState").first_guide.clear()
	if is_instance_valid(s.talk):
		s.talk.get_parent().queue_free()
		s.talk = null
	ConfirmBox.close_any()
	s.report_box.visible = false
	s.side_view = ""
	await _frames(3)
	var grid: Control = s.grid_view
	var at: Vector2 = grid.global_position + grid.cell_to_screen(cell) - Vector2(0, grid.cell_size() * up)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		root.push_input(e, true)
	await _frames(2)
	var opened: bool = is_instance_valid(s.map_scene)
	if opened:
		s.map_scene.queue_free()
		s.map_scene = null
		await _frames(3)
	return opened


func _run() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	var t: TerritoryLogic = run.territory
	t.day = 5
	t.minute = 300
	t.audit.ledger_told = true
	run.field_flags["alibi"] = "sick"
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	s = current_scene
	t = s.terr
	s.day_speed = 0
	var ui: GDScript = load("res://scripts/territory/lie_ui.gd")
	for jonas: String in ["spared", "drank", ""]:  # 가족 셋 · 가족 둘 · 행렬만
		run.field_flags.erase("jonas")
		run.field_flags.erase("jonas_end")
		run.field_flags.erase("lie:day")
		run.field_flags.erase("lie:open")  # 남아 있으면 「어제 안 만난 사람」으로 끝맺음
		t.audit.refugee_choice = ""
		t.day = 5  # 시험 영지는 6일 아침
		if jonas != "":
			run.field_flags.merge({"jonas": jonas, "jonas_day": 4}, true)
		t.audit.refugee_choice = ""  # 시험 영지는 6일이라 이미 받은 뒤
		s.refresh()
		s.grid_view.focus_cell(Vector2(t.logistics.door(Logistics.CASTLE)))
		await _frames(4)
		var people: Array = ui.visitors(t)
		var label: String = {"spared": "가족 셋 + 행렬", "drank": "가족 둘 + 행렬", "": "행렬만"}[jonas]
		_check(people.size() == {"spared": 7, "drank": 6, "": 4}[jonas], "%s: %d명" % [label, people.size()])
		for i in people.size():
			_check(await _opens(people[i].cell, 0.9), "%s: %d번째 사람을 누르면 장면" % [label, i + 1])
		var marks: Array = people.filter(func(v: Dictionary) -> bool: return bool(v.get("mark", v.tex == PixelArt.character("hanna"))))
		_check(marks.size() == 1, "%s: 느낌표는 하나" % label)
		if marks.size() == 1:
			_check(await _opens(marks[0].cell, 2.55), "%s: 느낌표를 누르면 장면" % label)
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
