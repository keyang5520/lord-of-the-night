extends SceneTree
## 낮 사건 셋의 화면 (C-309): 내기 걸기 · 새참 / 발자국 따라가기 · 받아 주기 / 동료 옆에 붙이기. 진짜 클릭.
##   Godot --headless --path . --script res://tests/ui_day_scenes_click.gd  (화면 찍기: -- shot=폴더)

var _failures: int = 0
var _shot: String = ""
var s: Control


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	create_timer(90.0).timeout.connect(func() -> void:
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
	await _frames(6)
	root.get_texture().get_image().save_png(_shot.path_join(file + ".png"))


func _click(pos: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _press(node_name: String) -> bool:
	var b: Button = s.find_child(node_name, true, false)
	if b == null or not b.is_visible_in_tree() or b.disabled:
		return false
	await _click(b.get_global_rect().get_center())
	await _frames(2)
	return true


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	var t: TerritoryLogic = run.territory
	t.first_days = false
	t.kitchen.add_dish(0, "bread", 30)
	t.day_scenes.rng.seed = 5
	for h: Dictionary in run.hunter_list:
		if String(h.named) == "h_brann":
			t.day_scenes.note_fought([h.id])
	var yard: Dictionary = {}
	for b: Dictionary in t.buildings:
		if b.id == "lumber_yard" and yard.is_empty():
			yard = b
			for p: Dictionary in t.book.people:
				if t.book.free_seats(b) > 0 and int(p.get("work_pref", 0)) != int(b.uid):
					t.book.seat_by_hand(p, int(b.uid))
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	s = current_scene
	t = s.terr
	var d: DayScenes = t.day_scenes
	s.day_speed = 0
	s.report_box.visible = false
	if is_instance_valid(s.talk):
		s.talk.get_parent().queue_free()
		s.talk = null
	print("[동료의 낮] %s" % [d.mate])
	t.work_until(170)
	s.minute = TerritoryHud.DAY_START + t.minute
	s.set_pref("todo_more", true)
	s.refresh()
	await _frames(4)
	_check(await _press("MateTodo") and s.side_view.begins_with("hunter:"), "할 일 줄을 누르면 그 동료를 봄")
	await _snap("c309_1_mate")
	var id: int = int(d.helpers()[0].id) if not d.helpers().is_empty() else 0
	_check(await _press("MatePick_%d" % id) and int(d.mate.pick) == id, "옆에 붙일 사람을 고름")
	await _snap("c309_2_mate_done")
	s.close_selection()  # 선택 창이 열려 있으면 할 일이 숨음
	await _frames(3)
	print("[일 내기] %s" % [d.bet])
	_check(await _press("BetTodo") and s.side_view.begins_with("resident:"), "할 일 줄을 누르면 겨루는 사람을 봄")
	await _snap("c309_3_bet")
	_check(await _press("BetPick") and int(d.bet.pick) != 0, "이 사람에게 걺")
	_check(await _press("BetSnack") and int(d.bet.snack) >= 0, "새참을 줌")
	await _snap("c309_4_bet_done")
	s.close_selection()
	await _frames(2)
	print("[줄어드는 빵] 발자국 %d칸" % (d.bread.path.size() if not d.bread.is_empty() else 0))
	_check(await _press("BreadTodo"), "할 일 줄을 누르면 발자국을 봄")
	await _snap("c309_5_trail")
	for i in 3:
		s.grid_view.focus_cell(Vector2(d.trail_end()))
		await _frames(2)
		await _click(s.grid_view.global_position + preload("res://tests/support/town_help.gd").cell_center(s.grid_view, Vector2(d.trail_end())))
		await _frames(2)
		if i == 0:
			await _snap("c309_6_trail_more")
	_check(bool(d.bread.get("found", false)) and s.side_view == "hider", "발자국 끝을 세 번 눌러 찾음")
	await _snap("c309_7_found")
	var n: int = t.book.people.size()
	_check(await _press("HiderIn") and t.book.people.size() == n + 1 and d.bread.is_empty(), "받아 줌")
	print("FAIL %d" % _failures if _failures > 0 else "ALL OK")
	quit(1 if _failures > 0 else 0)
