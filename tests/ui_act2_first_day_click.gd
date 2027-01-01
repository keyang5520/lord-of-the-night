extends SceneTree
## 2막의 첫날 화면 (docs/changes/act2-start.md): 집들이 장면 → 「변경 (M)」 → 땅 카드 [오늘 밤 간다] (진짜 마우스) → 확대하면 접힘 → 밤 지도에 등 → 다음 날 아스트라.
## 실행: Godot 콘솔 exe --headless --path . --script res://tests/ui_act2_first_day_click.gd   (그림으로 볼 때: --headless 없이 끝에 -- shot=폴더)
## 주의: DayMapWindow 이름을 쓰지 않음 (오토로드보다 먼저 컴파일돼 GameState를 못 찾음)

var _failures: int = 0


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(120.0).timeout.connect(func() -> void:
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


func _press(button: Control) -> void:
	var pos: Vector2 = button.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame
	await _frames(3)


func _find(node_name: String) -> Node:
	return root.find_child(node_name, true, false)


func _shot(file: String) -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			await create_timer(0.8).timeout
			root.get_texture().get_image().save_png(a.trim_prefix("shot=").path_join(file))


## 새벽 결산의 「하루 시작」을 누르고 장면을 기다림
func _wait_story() -> Node:
	await _frames(20)
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text == "하루 시작" and b.is_visible_in_tree():
			_check(_find("StoryScene") == null, "결산 창이 떠 있는 동안에는 장면이 안 뜸")
			await _press(b)
			break
	for i in 200:  # 화면 없이 돌면 프레임이 빨라서 시간으로
		await create_timer(0.1).timeout
		if _find("StoryScene") != null:
			return _find("StoryScene")
	return null


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	print("[13일 아침]")
	gs.start_act2_trial(false)
	change_scene_to_file(gs.TERRITORY_SCENE)
	var story: Node = await _wait_story()
	_check(story != null and story.script_data.id == "act2_house", "집들이 장면이 저절로 뜸")
	if story == null:
		var now: Control = current_scene
		print("  due=%s calm=%s modal=%s windows=%s busy=%s wages=%s dawn=%s dusk=%s talk=%s" % [Act2Plan.scene_due(gs.run), now.calm(), now.modal_up(), now.windows_up(), gs.guide_busy(), now.terr.wages.pending, gs.run.dawn_pending, now.terr.dusk_day, is_instance_valid(now.talk)])
		await _shot("0_stuck.png")
		quit(1)
		return
	for i in 4:
		story.advance()
		await _frames(2)
	await _shot("1_house.png")
	story.skip()
	await _frames(6)
	var scene: Control = current_scene
	_check(_find("StoryScene") == null, "건너뛰면 영지로")
	var button: Button = _find("MapButton") as Button
	_check(button.visible and button.text == "변경 (M)", "시계 상자의 단추 이름이 「변경 (M)」")
	await _shot("2_morning.png")
	print("[땅 카드]")
	await _press(button)
	_check(is_instance_valid(scene.day_map) and _find("FrontierCards") != null, "지도 양옆에 땅 카드")
	var view := Rect2(0, 0, 1152, 648)
	for realm: String in ["west", "south", "north"]:
		var card: Control = _find("Frontier_" + realm) as Control
		_check(card != null and view.encloses(card.get_global_rect()), "%s 카드가 화면 안에 (%s)" % [realm, card.get_global_rect()])
	var legend: Control = _find("DayMapLegend") as Control
	_check(not (_find("Frontier_south") as Control).get_global_rect().intersects(legend.get_global_rect()) and not (_find("Frontier_west") as Control).get_global_rect().intersects((_find("Frontier_south") as Control).get_global_rect()), "카드끼리 · 아래 설명과 안 겹침")
	_check(_find("Frontier_north").find_child("Act_pick", true, false) == null, "북쪽은 아직 못 고름")
	await _shot("3_cards.png")
	await _press(_find("Frontier_west").find_child("Act_pick", true, false) as Control)
	_check(gs.run.field_flags.get("act2_road:west", "") == "road" and _find("Frontier_west").find_child("Act_pick", true, false) == null, "[오늘 밤 간다]를 누르면 서쪽으로 정해짐")
	var lamp_at: Vector2 = scene.day_map._site_pos("w_t14")
	_check(lamp_at.x > 262.0 and lamp_at.x < 890.0, "갈 곳이 카드에 안 가림 (%s)" % lamp_at)
	await _shot("4_picked.png")
	await _press(_find("DayMapZoom_1") as Control)
	_check((_find("Frontier_west") as Control).size.y < 60.0, "확대하면 카드는 이름만 남음 (높이 %d)" % (_find("Frontier_west") as Control).size.y)
	await _shot("5_zoomed.png")
	await _press(_find("DayMapZoom_3") as Control)
	_check((_find("Frontier_west") as Control).size.y > 100.0, "전체로 보면 다시 펼침")
	await _press(_find("DayMapClose") as Control)
	_check(not is_instance_valid(scene.day_map) and gs.run.quests.main_line().contains("달등 훔치기"), "닫으면 할 일이 바뀜")
	await _shot("6_todo.png")
	print("[밤 지도]")
	var run: Object = gs.run
	run.run_day()
	run.leave_territory()
	gs.night_map = run.make_night_map()
	change_scene_to_file("res://scenes/field/night_map.tscn")
	await _frames(20)
	_check(gs.night_map.site == "w_t11" and String(gs.night_map.pin_at("w_t14").get("kind", "")) == "lamp", "마차가 내려 준 11칸에서 시작하고 14칸에 등이 있음")
	_check(_find("HowlScene") == null, "1막에서 본 울음소리 장면이 또 안 나옴")
	await create_timer(2.0).timeout
	await _shot("7_night.png")
	print("[다음 날 아침]")
	gs.night_map.returned = true
	run.end_night_map(gs.night_map)
	gs.night_map = null
	run.dawn_pending = false
	run.spoils.picks_left = 0
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(5)
	story = await _wait_story()
	_check(story != null and story.script_data.id == "act2_west_missed", "못 훔친 다음 날 아스트라가 찾아옴")
	if story != null:
		for i in 2:
			story.advance()
			await _frames(2)
		await _shot("8_astra.png")
		story.skip()
		await _frames(5)
	print("실패 %d개" % _failures if _failures > 0 else "모두 통과")
	quit(1 if _failures > 0 else 0)
