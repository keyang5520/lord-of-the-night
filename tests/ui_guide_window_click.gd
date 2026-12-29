extends SceneTree
## 안내 고리와 큰 창: 창을 열면 그 창의 고리는 끝나고, 다른 고리는 창 뒤에서 숨었다가 이어짐 · 꼭 따라가기와 안 겹침. 9일 아침 테스트 영지에서 진짜 키 · 클릭으로
## 실행: Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/ui_guide_window_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)

var _failures: int = 0
var s: Control


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(60.0).timeout.connect(func() -> void:
		print("  FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int = 3) -> void:
	for i in n:
		await process_frame


func _click(control: Control) -> void:
	var pos: Vector2 = control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame
	await _frames()


func _snap(id: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s.png" % [arg.trim_prefix("shot="), id])


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		await process_frame
	await _frames()


func _talk_done() -> void:
	for i in 12:
		if not GameStore.now.guide_busy():
			return
		await _click(s.prompt)


## 고리를 띄우고 대사를 닫음
func _ring(at: Variant) -> void:
	guide.say_ring(["시험"] as Array[String], at)
	await _talk_done()
	await create_timer(0.5).timeout


## 고리 · 둘레 어둠이 화면에 보이나
func _shown() -> bool:
	return guide.ringing() and not guide.covered() and guide.ring_rect().size != Vector2.ZERO


## 창이 밝은가: 고리도 둘레 어둠도 없음
func _bright() -> bool:
	return not _shown() and not guide._dim.visible


var guide: FirstGuide


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day9.json")
	var t: TerritoryLogic = gs.run.territory
	guide = gs.first_guide
	t.guide_on = true
	for e: Dictionary in guide.table.first:
		gs.guide_mark(String(e.id))
	for step: Dictionary in guide.table.oath_steps:
		gs.guide_mark(String(step.id))
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(10)
	s = current_scene
	s.report_box.visible = false
	s.hud.close_popup()
	s.day_speed = 0
	await _talk_done()
	guide.clear()
	print("[일지]")
	await _ring("JournalButton")
	_check(_shown() and guide._dim.visible, "「일지」 고리와 둘레 어둠이 뜸")
	await _snap("ring_before")
	await _key(KEY_J)
	_check(is_instance_valid(s.journal) and _bright() and not guide.ringing(), "J로 열면 바로 밝고 고리가 끝남")
	await _snap("ring_journal")
	s.journal.close()
	await _frames()
	_check(not guide.ringing(), "닫아도 다시 안 뜸")
	await _ring("JournalButton")
	(s.find_child("MainQuest", true, false) as Button).pressed.emit()
	await _frames()
	_check(is_instance_valid(s.journal) and not guide.ringing(), "✦ 줄로 열어도 같음")
	s.journal.close()
	await _frames()
	t.guide_done.erase("first_side_quest")
	s.the_run.quests.dot = false
	await _key(KEY_J)
	s.journal.close()
	s.the_run.quests.dot = true
	s.refresh()
	await _frames(5)
	_check(gs.guide.seen("first_side_quest") and not gs.guide_busy() and not guide.ringing() and not guide.waiting(), "먼저 열면 대사도 고리도 안 뜸")
	print("[영지민 창 · 다른 창]")
	await _ring("PeopleButton")
	await _key(KEY_2)
	_check(s.manager.visible and _bright() and not guide.ringing(), "「사람」 고리 + 2 → 창이 밝고 고리가 끝남")
	s.close_selection()
	await _frames()
	for row: Array in [["창고 (I)", KEY_I, "storage_screen"], ["일지 (J)", KEY_J, "journal"]]:
		await _ring("BuildChip_house")
		await _key(row[1])
		_check(is_instance_valid(s.get(row[2])) and _bright() and guide.ringing(), "다른 고리 + %s → 창이 밝음" % row[0])
		var left: float = guide._ring_left
		await create_timer(0.5).timeout
		_check(guide._ring_left == left, "남은 시간도 멈춤")
		s.get(row[2]).close()
		await _frames()
		_check(_shown() and guide._ring_left > left - 0.4, "닫으면 이어서 보임")
	guide.stop_ring()
	t.guide_done.erase("first_storage")
	await _key(KEY_I)
	await _talk_done()
	await create_timer(0.5).timeout
	_check(is_instance_valid(s.storage_screen) and _shown() and guide._dim.visible, "창고 [버리기] 탭 고리는 창 안에서 보임")
	await _snap("ring_drop")
	s.storage_screen.close()
	guide.stop_ring()
	await _frames()
	print("[농사 연구]")
	s.the_run.opening.done.assign(OpeningQuest.steps().map(func(e: Dictionary) -> String: return String(e.id)).filter(func(id: String) -> bool: return id != "p_farm"))
	t.research.open = true
	t.research.current = ""
	t.research.done.erase("farming")
	TownWindows.open_research(s)
	await _frames(5)
	guide.say_ring(["시험"] as Array[String], OpeningFlow.study_ring(s, "farming"), 60.0, true)  # 실제처럼 자리를 따라가는 고리
	await _talk_done()
	await create_timer(0.5).timeout
	_check(is_instance_valid(s.research_screen) and _shown() and s.research_screen.get_global_rect().encloses(guide.ring_rect()), "「농사」 고리는 연구 창 안에서 보임")
	await _snap("ring_farm")
	s.research_screen.close()
	guide.stop_ring()
	s.the_run.opening.done.append("p_farm")
	await _frames()
	print("[꼭 따라가기와 겹침]")
	for b: Dictionary in t.buildings.duplicate():
		if String(b.id) == "canteen":
			t.buildings.erase(b)
	t.gain("wood", maxi(t.logistics.capacity("wood") - t.logistics.stock("wood"), 0))  # 넘치면 「넘친 물건」 창이 막음
	t.guide_done.erase("h_canteen")
	await _frames(4)
	await _talk_done()
	var flow: TerritoryGuide = s.guide_flow
	_check(flow.hard_active() and String(flow.step.id) == "h_canteen", "식당 단계 시작 (%s)" % flow.step.get("id", ""))
	t.guide_done.erase("first_side_quest")
	gs.first("first_side_quest", "JournalButton")
	s.report_box.visible = true  # 가운데 창이 잠깐 뜸
	await _frames(5)
	_check(flow.step.is_empty() and not gs.guide_busy() and guide.waiting(), "가운데 창이 떠도 일지 안내는 기다림")
	s.report_box.visible = false
	await _frames(5)
	_check(flow.hard_active() and not gs.guide_busy() and not guide.ringing(), "닫아도 고리가 겹치지 않음")
	guide.hold = Callable()  # 이미 떠 있던 고리라면: 단계 동안 숨음
	guide._queue.clear()
	await _ring("JournalButton")
	_check(guide.ringing() and _bright(), "다른 고리는 단계 동안 숨음")
	t.guide_done.append("h_canteen")
	await _frames(4)
	_check(_shown(), "단계가 끝나면 이어서 보임")
	await _click(s.journal_button)
	_check(is_instance_valid(s.journal) and not guide.ringing(), "그때 누르면 일지가 열림")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
