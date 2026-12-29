extends SceneTree
## 창이 다른 창 밑에 깔리지 않는지: 저절로 뜨는 것 앞에는 자리를 비우고 (TownWindows.make_room), 답을 기다리는 창은 잃지 않음 (answer_up). 6일 아침 테스트 영지
## 실행: Godot --headless --path . --script res://tests/ui_windows_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)

var _failures: int = 0
var _shot: String = ""
var s: TerritoryScene
var t: TerritoryLogic
var run: RunState
var gs: Node


func _initialize() -> void:
	create_timer(100.0, true, false, true).timeout.connect(func() -> void:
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


func _click(pos: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _snap(id: String) -> void:
	if _shot != "":
		await _frames()
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot, id])


## 플레이어가 열어 둔 창이 남아 있나
func _browsing() -> bool:
	return is_instance_valid(s.storage_screen) or is_instance_valid(s.vault_screen) or is_instance_valid(s.journal) or is_instance_valid(s.research_screen) or is_instance_valid(s.smithy_screen) \
		or is_instance_valid(s.shop_screen) or is_instance_valid(s.day_map) or s.lord_menu.is_open() or s.selection_open() or s.tabs.active != ""


func _load_town() -> void:
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	s = current_scene as TerritoryScene


func _run() -> void:
	root.size = Vector2i(1152, 648)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	gs = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	run = gs.run
	t = run.territory
	t.guide_on = false
	await _load_town()
	s.report_box.visible = false
	s.day_speed = 0
	s.set_process(false)  # 저절로 뜨는 다른 사건이 끼지 않게: 여기서 직접 띄움
	t.research.open = true
	if SmithyWork.smithy(t).is_empty():
		t.buildings.append({"uid": 9901, "id": "smithy", "pos": Vector2i(20, 26), "days_left": 0, "level": 1, "upgrading": false, "assigned": "", "build_min": 0})

	print("[열어 둔 창 × 새로 뜨는 것]")
	var opens: Dictionary = {
		"창고": func() -> void: TownWindows.open_storage(s), "금고": func() -> void: TownWindows.open_vault(s),
		"일지": func() -> void: TownWindows.open_journal(s), "연구": func() -> void: TownWindows.open_research(s),
		"대장간": func() -> void: TownWindows.open_smithy(s), "상점": func() -> void: TownWindows.open_shop(s),
		"밤의 땅 지도": func() -> void: TownWindows.open_day_map(s), "영주 메뉴": func() -> void: s.lord_menu.open("edicts"),
		"상태창": func() -> void: s.lord_menu.show_status("lord"), "영지민 관리창": func() -> void: s.open_people("residents"),
		"영주 집 창": func() -> void: s.select_castle(), "짓기 목록": func() -> void: s.tabs.toggle("build"),
	}
	var events: Dictionary = {
		"낮 사건": [func() -> void: s.first_ui.show_cough(), func() -> bool: return s.report_box.visible, func() -> void: s.report_box.visible = false],
		"넘친 물건": [func() -> void: s.show_overflow(), func() -> bool: return s.portal_box.visible, func() -> void:
			s.portal_box.visible = false
			s.modal_kind = ""],
		"장부 대화": [func() -> void: s._show_ledger(func() -> void: pass), func() -> bool: return is_instance_valid(s.talk), func() -> void: s.talk.chosen.emit("")],
		"장 제목": [func() -> void: OpeningFlow.show_chapter(s, "시험"), func() -> bool: return is_instance_valid(s.cutscene), func() -> void: s.cutscene.finished.emit()],
	}
	for window: String in opens:
		for event: String in events:
			(opens[window] as Callable).call()
			await _frames(1)
			var was: bool = _browsing()
			(events[event][0] as Callable).call()
			await _frames(2)
			_check(was and not _browsing() and bool((events[event][1] as Callable).call()), "%s이(가) 열린 채 「%s」 → 앞의 창은 닫히고 새것만" % [window, event])
			(events[event][2] as Callable).call()
			await _frames(2)

	print("[답을 기다리는 창은 그대로]")
	s.set_process(true)
	s.first_ui.show_cough()
	await _frames(2)
	await _click(s.lord_menu.lord_button.get_global_rect().get_center())
	await _click(s.journal_button.get_global_rect().get_center())
	_check(s.report_box.visible and not _browsing(), "사건 창이 떠 있으면 뒤의 단추로 다른 창이 안 열림")
	await _snap("cough")
	for e: Dictionary in gs.first_guide.table.first:  # 처음 안내 · 꼭 따라가기는 다 본 것으로
		gs.guide_mark(String(e.id))
	t.guide_on = true
	for step: Dictionary in guide_steps():
		if not t.guide_done.has(String(step.id)):
			t.guide_done.append(String(step.id))
	run.opening.skipped = false
	run.opening.end_shown = false
	for step: Dictionary in OpeningQuest.steps():
		if not run.opening.done.has(String(step.id)):
			run.opening.done.append(String(step.id))
	await create_timer(0.8).timeout
	_check(s.report_box.visible and not run.opening.end_shown and not is_instance_valid(s.cutscene), "「서장 끝」은 사건 창을 닫을 때까지 기다림")
	s.report_box.visible = false
	for i in 30:
		await create_timer(0.1).timeout
		if run.opening.end_shown and is_instance_valid(s.cutscene):
			break
	_check(run.opening.end_shown and is_instance_valid(s.cutscene), "닫으면 기다리던 것이 뜸")
	run.opening.skipped = true
	s.set_process(false)
	if is_instance_valid(s.cutscene):
		s.cutscene.finished.emit()
	if is_instance_valid(s.talk):
		s.talk.chosen.emit("")
	await _frames(3)

	print("[세바스 말은 겹치지 않고 차례대로]")
	var fg: FirstGuide = gs.first_guide
	fg.clear()
	var said: Array[String] = []
	fg.say(["첫 말"] as Array[String], func() -> void: said.append("첫 일"))
	fg.say(["다음 말"] as Array[String], func() -> void: said.append("다음 일"))
	_check(fg._dialog._lines[0] == "첫 말", "앞의 말을 지우지 않음")
	fg._dialog.chosen.emit("")
	await _frames(3)
	_check(said == (["첫 일"] as Array[String]) and gs.guide_busy() and fg._dialog._lines[0] == "다음 말", "앞의 말이 끝나면 하려던 일 → 다음 말 (%s)" % [said])
	fg._dialog.chosen.emit("")
	await _frames(3)
	_check(said.size() == 2 and not gs.guide_busy(), "둘 다 끝남")

	print("[아침 결산과 「일지」 안내]")
	t.guide_done.erase("first_side_quest")
	run.quests.dot = true
	run.dawn_pending = true
	t.wages.pending = true
	await _load_town()
	s.day_speed = 0
	await create_timer(1.0).timeout
	_check(s.report_box.visible and not gs.guide_busy() and not t.guide_done.has("first_side_quest"), "결산 창이 떠 있는 동안 일지 말은 안 뜸")
	await _snap("dawn")
	s.ledger_ui.accept()
	if s.report_box.visible:
		s.ledger_ui._settle("pay", func() -> void: pass)
	for i in 1200:
		await process_frame
		if gs.guide_busy():
			break
		if is_instance_valid(s.cutscene):
			s.cutscene.finished.emit()
		if is_instance_valid(s.talk):
			s.talk.chosen.emit("")
		if is_instance_valid(s.quest_reward):
			run.spoils.spoils_queue.clear()
			s.quest_reward.closed.emit()
	_check(gs.guide_busy() and String(fg._dialog._lines[0]).contains("일지") and not s.report_box.visible and not _browsing(), "결산을 마치고 화면이 비면 일지 말")
	if gs.guide_busy():
		fg._dialog.chosen.emit("")
	await _frames(4)
	_check(fg.ringing() and fg.ring_rect().has_point(s.journal_button.get_global_rect().get_center()) and s.journal_button.is_visible_in_tree(), "고리 = 보이는 「일지」 단추")
	await _snap("journal")
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)


func guide_steps() -> Array[Dictionary]:
	return s.guide_flow.table.oath_steps
