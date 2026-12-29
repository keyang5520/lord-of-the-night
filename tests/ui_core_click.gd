extends SceneTree
## 전용 재료의 자리 (CoreHunt): 밤에 옆 칸에 서면 「!!」 · 일지 「숨은 자리」 · 밤의 땅 지도 · 대장간의 전용 스킬 줄.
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
	_check(s.find_child("CoreTodo", true, false) == null, "낮에는 아무도 자리를 알려 주지 않음")
	run.field_flags["heard:fang_den"] = true  # 밤에 옆길을 찾음 (화면은 아래 [밤 지도])
	var town: GDScript = load("res://scripts/territory/town_windows.gd")
	town.open_journal(s, "hidden")
	await _frames(4)
	_check(s.find_child("JournalHidden_fang_den", true, false) != null and s.find_child("JournalHidden_rope_barn", true, false) == null, "일지: 찾은 곳만 이름이 나옴")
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
	print("[밤 지도]")
	run.gear_rack.exclusives.clear()
	run.field_flags.erase("heard:fang_den")
	gs.night_map = run.make_night_map()
	var night: NightMapLogic = gs.night_map
	night.pins.erase("w_t6")
	night.site = "w_t5"
	night.pins.erase("w_t5")
	change_scene_to_file(gs.NIGHT_MAP_SCENE)
	await _frames(20)
	gs.first_guide.clear()
	var map: Control = current_scene
	_check(map._core_line == "" and not night.site_visible("h_fang_den"), "강적 칸에서는 아직 모름")
	night.move_to("w_t6")
	map._after_action()
	await _frames(4)
	_check(map._core_line != "" and night.site_visible("h_fang_den") and night.pins.has("h_fang_den"), "한 칸 더 가면 !! · 옆길 (%s)" % map._core_line)
	await _snap("core_7_night")
	map._fly_begin("w_t5", ["w_t5"])
	_check(map._core_line == "", "다시 떠나면 사라짐")
	print("실패 %d개" % _failures)
	quit(1 if _failures > 0 else 0)
