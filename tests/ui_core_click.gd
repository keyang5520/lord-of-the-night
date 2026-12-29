extends SceneTree
## 전용 재료의 자리 (CoreHunt): 할 일 줄 → 동료의 짧은 대화 → 일지 「숨은 자리」 · 밤의 땅 지도 · 대장간의 전용 스킬 줄.
##   Godot --path . --script res://tests/ui_core_click.gd  (화면 찍기: -- shot=폴더)

var _failures: int = 0
var _shot: String = ""
var s: Control


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	create_timer(100.0).timeout.connect(func() -> void:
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
	await _frames(20)
	root.get_texture().get_image().save_png(_shot.path_join(file + ".png"))


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	run.territory.minute = 300
	run.territory.audit.ledger_told = true
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	s = current_scene
	gs.first_guide.clear()
	if is_instance_valid(s.talk):
		s.talk.get_parent().queue_free()
		s.talk = null
	ConfirmBox.close_any()
	s.refresh()
	await _frames(4)
	var row: Button = s.find_child("CoreTodo", true, false) as Button
	_check(row != null and row.is_visible_in_tree(), "할 일에 하겐의 말")
	await _snap("core_1_todo")
	row.pressed.emit()
	await _frames(5)
	_check(is_instance_valid(s.map_scene), "누르면 짧은 대화")
	await _snap("core_2_talk")
	for i in 900:
		if not is_instance_valid(s.map_scene) or s.map_scene._done:
			break
		if not s.map_scene._say.is_empty():
			s.map_scene._advance_say()
		await process_frame
	await _frames(6)
	_check(run.field_flags.has("heard:fang_den") and not is_instance_valid(s.map_scene), "끝나면 자리를 앎")
	var next: Button = s.find_child("CoreTodo", true, false) as Button
	_check(next != null and next != row, "다음 동료의 줄")
	var town: GDScript = load("res://scripts/territory/town_windows.gd")
	town.open_journal(s, "hidden")
	await _frames(4)
	_check(s.find_child("JournalHidden_fang_den", true, false) != null and s.find_child("JournalHidden_rope_barn", true, false) == null, "일지: 들은 곳만 이름이 나옴")
	(s.find_child("JournalHidden_fang_den", true, false) as Control).get_parent().get_parent().get_parent().set("scroll_vertical", 9999)
	await _snap("core_3_journal")
	s.journal.closed.emit()
	await _frames(4)
	town.open_day_map(s)
	await _frames(6)
	await _snap("core_4_map")
	if is_instance_valid(s.day_map):
		s.day_map.closed.emit()
	await _frames(4)
	run.territory.buildings.append({"uid": 9901, "id": "smithy", "pos": Vector2i(20, 26), "days_left": 0, "level": 1, "upgrading": false, "assigned": "", "build_min": 0})
	run.gear_rack.exclusives["h_bram"] = "core"
	town.open_smithy(s, "exclusive")
	await _frames(6)
	var line: Label = s.find_child("ExclusiveSkill", true, false) as Label
	_check(line != null and line.is_visible_in_tree() and line.text.contains("대장 냄새"), "대장간: 전용 스킬 한 줄")
	var act: Button = s.find_child("SmithyAction", true, false) as Button
	_check(act != null and Rect2(Vector2.ZERO, s.size).encloses(act.get_global_rect()), "만들기 단추가 화면 안")
	await _snap("core_5_smithy")
	s.smithy_screen.closed.emit()
	await _frames(4)
	run.gear_rack.exclusives["h_bram"] = "made"
	s.refresh()
	var id: String = String((run.hunter_list[0] as Dictionary).id)
	s.lord_menu.show_status(id, "armor")
	await _frames(6)
	await _frames(4)
	var own: Label = s.find_child("OwnSkill", true, false) as Label
	_check(own != null and own.is_visible_in_tree(), "상태창 「전용」 칸: 전용 스킬 한 줄")
	await _snap("core_6_status")
	print("실패 %d개" % _failures)
	quit(1 if _failures > 0 else 0)
