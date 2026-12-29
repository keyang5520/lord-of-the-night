extends SceneTree
## 피로 동료 치료 · 저녁 파티 창 · 연구 완료 알림 · 관리인 칸 (C-306). 6일 아침 테스트 영지
## 실행: Godot --headless --path . --script res://tests/ui_day_feedback_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)

var _failures: int = 0
var _shot: String = ""
var s: Control
var t: TerritoryLogic
var run: RunState


func _initialize() -> void:
	create_timer(100.0, true, false, true).timeout.connect(func() -> void:
		print("  FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _click(pos: Vector2, double: bool = false) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.double_click = double and down
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		await process_frame
	await _frames()


func _frames(n: int = 3) -> void:
	for i in n:
		await process_frame


func _find(id: String) -> Control:
	return s.find_child(id, true, false) as Control


func _press(id: String, double: bool = false) -> void:
	var node: Control = _find(id)
	if node == null:
		_check(false, "%s 없음" % id)
		return
	var box: Node = node.get_parent()  # 굴리는 칸 안이면 보이는 자리로
	while box != null and not box is ScrollContainer:
		box = box.get_parent()
	if box != null:
		(box as ScrollContainer).ensure_control_visible(node)
		await _frames(2)
	await _click(node.get_global_rect().get_center(), double)
	await _frames()


func _snap(id: String) -> void:
	if _shot != "":
		await _frames()
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot, id])


func _run() -> void:
	root.size = Vector2i(1152, 648)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	run = gs.run
	t = run.territory
	t.guide_on = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	s = current_scene
	s.report_box.visible = false
	s.hud.close_popup()
	s.day_speed = 1
	run.gear_rack.exclusives.clear()
	t.orders.clear()
	print("[피로 치료]")
	var id: String = String(run.hunter_list[0].id)
	run.injury_days[id] = 2
	run.injured.append(id)
	t.blood = 20
	_check(run.blood_heal_cost(id) == 2 * t.rules.blood_heal_per_day and not run.blood_heal(id) and t.blood == 20, "피가 모자라면 못 고침 (값 %d)" % run.blood_heal_cost(id))
	t.blood = 80
	s.refresh()
	s.lord_menu.open("party")
	await _frames(6)
	await _snap("party_injured")
	_check(_find("BloodHeal") != null, "파티 창 카드에 [피로 치료]")
	await _click(_find("BloodHeal").get_global_rect().get_center())
	await _frames()
	_check(not run.injury_days.has(id) and not run.injured.has(id) and t.blood == 80 - 2 * t.rules.blood_heal_per_day and run.blood_heal_cost(id) == 0, "바로 나음 · 피 %d" % t.blood)
	run.wounds[id] = 50
	_check(run.blood_heal_cost(id) == t.rules.blood_heal_wound and run.blood_heal(id) and run.wound_start_pct(id) == 100, "다친 채 돌아온 동료도 (피 %d)" % t.rules.blood_heal_wound)
	s.lord_menu.close()
	print("[칙령 창 · 서랍 값]")
	s.lord_menu.open("edicts")
	await _frames(6)
	await _snap("edicts")
	s.lord_menu.close()
	print("[관리인은 일꾼과 따로]")
	var yard: Dictionary = {}
	for b: Dictionary in t.buildings:
		if b.id == "lumber_yard" and int(b.days_left) == 0:
			yard = b
	if not yard.is_empty():
		s.focus_building(int(yard.uid))
		s.refresh()
		await _frames(4)
		_check(_find("SupervisePart") != null and not _find("WorkCards").is_ancestor_of(_find("SuperviseSlot")), "관리인은 가로줄 아래 따로")
		await _snap("lumber")
		s.close_selection()
	print("[연구 끝 알림]")
	t.research.unseen = true
	t.research.announce.append("farming")
	await create_timer(1.2).timeout
	_check(_find("ResearchDone") != null and (_find("ResearchDone") as Button).text.contains("농장"), "농사 연구가 끝나면 큰 알림 (%s)" % ((_find("ResearchDone") as Button).text if _find("ResearchDone") != null else ""))
	_check(t.research.unseen and s.grid_view.research_mark(t).size != Vector2.ZERO, "아직 안 봤으면 영주 집 위에 느낌표")
	await _snap("research")
	await _press("ResearchDone")
	_check(s.in_cellar and is_instance_valid(s.research_screen), "알림을 누르면 지하실로 내려가 연구 창이 열림")
	_check(not t.research.unseen, "연구 창을 열면 본 것으로")
	await _snap("research_open")
	s.research_screen.close()
	await _frames()
	await _snap("research_cellar")
	s.leave_cellar()
	await _frames()
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
