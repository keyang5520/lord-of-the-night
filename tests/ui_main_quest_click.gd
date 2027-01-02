extends SceneTree
## 새 이야기의 메인 퀘스트 「꺼지지 않는 등불」 화면 (C-321): 할 일 상자 (★ · 오늘 밤 · 남은 일) → 일지 → 장 제목 큰 글 → 밤 지도의 줄.
## 저장 파일은 안 건드림 (GameState.trial). 기본 창 1152 × 648.
## 실행: Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/ui_main_quest_click.gd  (화면 찍기: --headless 빼고 -- shot=폴더)

var _failures: int = 0
var _shot: String = ""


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


func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func _until(cond: Callable, seconds: float = 8.0) -> bool:
	var left: float = seconds
	while left > 0.0 and not cond.call():
		await _wait(0.05)
		left -= 0.05
	return cond.call()


func _find(node_name: String) -> Node:
	return root.find_child(node_name, true, false)


func _left_text(node_name: String) -> String:
	var b: Node = _find(node_name)
	return (b.find_child("Left", true, false) as Label).text + " | " + (b.find_child("Right", true, false) as Label).text if b != null else ""


func _snap(file: String) -> void:
	if _shot == "" or DisplayServer.get_name() == "headless":
		return
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_shot.path_join(file + ".png"))


func _all_text(node: Node) -> String:
	var out: String = (node as Label).text + "\n" if node is Label else ""
	for c in node.get_children():
		out += _all_text(c)
	return out


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day9.json")
	var run: RunState = gs.run
	print("[9일 아침 · 할 일 상자]")
	var day: Control = (load("res://scenes/territory/territory.tscn") as PackedScene).instantiate()
	root.add_child(day)
	current_scene = day
	await _wait(1.5)
	_check(_left_text("MainQuest").begins_with("환자를 부르는 수녀"), "★ 환자를 부르는 수녀 (%s)" % _left_text("MainQuest"))
	_check(_find("MainGoal") != null and (_find("MainGoal") as Label).text.begins_with("해 질 녘부터"), "끝 조건 「해 질 녘부터」")
	_check(_find("ChapterBanner") == null, "테스트 영지는 장 제목을 본 것으로")
	await _snap("1_day9_todo")
	print("[일지 · 메인]")
	(_find("MainQuest") as Button).pressed.emit()
	await _wait(0.4)
	_check(_find("JournalMain_3") != null and _all_text(_find("JournalPage")).contains("남작의 등불을 어떻게 이기나") and _all_text(_find("JournalPage")).contains("앞으로 1가지") and _find("JournalNow") != null, "2장이 펼쳐져 있음: 질문 · 지금 할 일 · 남은 수")
	day.journal._choose("st:2")
	await _wait(0.1)
	_check(_all_text(_find("JournalPage")).contains("우리 집 성문에 걸려 있던 등불"), "끝낸 1장: 답")
	_check(_find("JournalLamp") != null, "등불의 단서")
	await _snap("2_journal")
	day.journal.queue_free()
	day.journal.get_parent().queue_free()
	day.journal = null
	print("[못 구한 사람 · 장 제목]")
	for named: String in ["h_brann", "h_kas", "h_sera"]:
		run.rescue_log.oath_done.erase(named)
		run.hunter_list = run.hunter_list.filter(func(h: Dictionary) -> bool: return String(h.named) != named)
	run.sync_companions_to_territory()
	run.quests.main_done.erase("title:3")
	for list: Array in [gs.first_guide.table.first, gs.first_guide.table.steps, gs.first_guide.table.oath_steps]:  # 테스트 영지에서 안내만 켠 것: 처음 안내 · 1일 꼭 따라가기는 끝난 것으로
		for e: Dictionary in list:
			run.territory.guide_done.append(String(e.id))
	run.territory.guide_on = true
	day.report_box.visible = false
	day.refresh()
	_check(_left_text("MainLeft_0") == "남은 일 · 브란 구하기 | 서쪽" and _left_text("MainLeft_1").begins_with("남은 일 3개"), "남은 일 두 줄 (%s / %s)" % [_left_text("MainLeft_0"), _left_text("MainLeft_1")])
	var banner: bool = await _until(func() -> bool:
		return _find("ChapterBanner") != null, 4.0)
	_check(banner and (_find("ChapterTitle") as Label).text == "2장 · 꺼지지 않는 등불", "장 제목 큰 글")
	await _snap("3_chapter")
	await _until(func() -> bool: return _find("ChapterBanner") == null, 4.0)
	await _wait(1.2)
	_check(_find("ChapterBanner") == null, "한 번만")
	await _snap("4_left")
	print("[낮 단계]")
	run.territory.audit.result = {}
	run.night_index = 3
	run.territory.day = 5
	run.territory.audit.studied.assign(AuditLogic.STUDY_ORDER)
	run.field_flags.erase("vanguard")
	day.refresh()
	_check(_left_text("MainQuest").begins_with("감찰 준비 | ✔") and _find("MainTonight") != null and (_find("MainTonight") as Label).text == "오늘 밤: 종지기 대장", "감찰 준비 · 오늘 밤 검문소 대장")
	await _snap("5_day5")
	day.queue_free()
	await _wait(0.3)
	print("[밤 지도]")
	run.night_index = 4
	run.night_done = false
	run.quests.main_done.erase("title:2")
	run.quests.main_done.erase("title:3")
	var night: Control = (load("res://scenes/field/night_map.tscn") as PackedScene).instantiate()
	root.add_child(night)
	current_scene = night
	banner = await _until(func() -> bool: return _find("ChapterBanner") != null, 4.0)
	_check(banner and (_find("ChapterTitle") as Label).text == "1장 · 이름을 빌린 영애", "밤 지도의 장 제목")
	await _until(func() -> bool: return _find("ChapterBanner") == null, 4.0)
	var lines: String = night.quest_lines()
	_check(lines.begins_with("★ 종지기 대장 — 동쪽 검문소 대장 쓰러뜨리기") and lines.contains("♥ 세라") and lines.contains("♥ 브란") and lines.contains("♥ 카스"), "5일 밤 ★은 검문소 대장, 못 구한 셋은 ♥\n%s" % lines)
	await _wait(0.5)
	await _snap("6_night")
	print("결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
