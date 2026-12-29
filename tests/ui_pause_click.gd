extends SceneTree
## 일시정지 메뉴 · 낮 저장 (C-207): 영지 Esc → 메뉴 (게임 멈춤) → 저장 → 진행 → 불러오기 → 그 시각 그대로 / 설정 · 도움말 · 확인 창 / 밤 지도 저장 / 전투 저장 막힘.
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_pause_click.gd   (-- --shot=폴더)

var _failures: int = 0
var _shot_dir: String = ""
var gs: Node


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_dir = arg.trim_prefix("--shot=")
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


func _shot(id: String) -> void:
	await _frames(3)
	if _shot_dir != "":
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot_dir, id])


func _esc() -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_ESCAPE
		e.keycode = KEY_ESCAPE
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _find(id: String) -> Node:
	return root.find_child(id, true, false)


func _press(id: String) -> void:
	var b: Button = _find(id)
	if b == null or b.disabled or not b.is_visible_in_tree():
		_check(false, "버튼 없음: " + id)
		return
	var pos: Vector2 = b.get_global_transform_with_canvas() * (b.size / 2.0)
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame
	await _frames(2)


func _snapshot() -> String:
	return JSON.stringify(gs.run.to_dict())


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	gs = root.get_node("GameState")
	await _guide_toggle()
	gs.start_test_run("res://data/run/test_mid_day6.json")
	gs.run = RunState.from_dict(gs.run.plan, JSON.parse_string(JSON.stringify(gs.run.to_dict())))  # 테스트 영지의 옛 값 (브란 ★1 …)은 불러올 때 지금 규칙으로 바뀌므로 먼저 한 번 거침
	gs.run.territory.guide_on = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(6)
	var scene: Node = current_scene
	print("[영지]")
	scene.day_speed = 0  # 무작위 낮 사건 창이 끼어들지 않게
	scene.report_box.visible = false
	gs.run.dawn_pending = false
	gs.run.territory.wages.settle("normal")
	while scene.minute < 360 + 200:  # 낮 09:20까지
		scene.minute += 10
		scene._run_hours()
	scene.report_box.visible = false
	await _frames(3)
	scene.hud.close_popup()
	scene.close_selection()
	await _esc()
	_check(root.find_child("PausePanel", true, false) != null and paused, "Esc → 일시정지 메뉴 · 게임 멈춤")
	var shown: float = scene.minute
	await _frames(20)
	_check(scene.minute == shown, "메뉴가 떠 있는 동안 시계 멈춤")
	_check(_find("PauseWhen").text.begins_with("제 6일차 · 09:"), "머리: %s" % _find("PauseWhen").text)
	await _shot("pause_main")
	await _press("PauseResume")  # 카메라를 옮기고 확대한 채 저장 (C-242): 불러오면 가운데 칸 · 확대 · 배속이 같음
	scene.grid_view.zoom_px = 48.0
	scene.grid_view.focus_cell(Vector2(scene.terr.lord_at()) + Vector2(7.5, -4.25))
	scene.day_speed = 0
	var view: Dictionary = scene.day_view_now()
	await _esc()
	await _press("PauseSave")
	_check(FileAccess.file_exists(gs.manual_path) and _find("PauseNote").text.begins_with("저장했어요"), "낮 저장 → 「%s」" % _find("PauseNote").text)
	await _shot("pause_saved")
	gs.run.quests.update([] as Array[String])  # 불러오면 할 일을 한 번 다시 셈
	var before: Dictionary = JSON.parse_string(_snapshot())
	await _press("PauseSettings")
	_check(_find("SetVolume") != null and _find("StorageToggle") != null, "환경설정")
	var shake: bool = GameSettings.now.fx_shake
	await _press("SetShake")
	_check(GameSettings.now.fx_shake != shake, "화면 흔들림 바뀜")
	await _press("SetShake")
	await _shot("pause_settings")
	await _esc()
	_check(_find("PauseSave") != null, "Esc → 메뉴 첫 화면으로")
	await _press("PauseHelp")
	await _shot("pause_help")
	await _press("PauseBack")
	await _press("PauseTitle")
	_check(ConfirmBox.is_open(), "타이틀 → 확인 창")
	await _esc()
	_check(root.find_child("ConfirmPanel", true, false) == null and root.find_child("PausePanel", true, false) != null, "Esc → 확인 창만 닫힘")
	await _press("PauseResume")
	_check(root.find_child("PausePanel", true, false) == null and not paused, "돌아가기 → 게임 흐름")
	while scene.minute < 360 + 300:
		scene.minute += 10
		scene._run_hours()
	gs.run.territory.gold += 777
	scene.report_box.visible = false
	await _esc()
	await _press("PauseLoad")
	_check(_find("Load_manual") != null and _find("Load_manual").text.contains("제 6일차 · 09:"), "불러오기 목록: %s" % _find("Load_manual").text.replace("\n", " / "))
	await _shot("pause_load")
	await _press("Load_manual")
	await _press("ConfirmYes")
	var after: Dictionary = JSON.parse_string(JSON.stringify(gs.run.to_dict()))
	await _frames(6)
	var diff: Array = []
	for d: Dictionary in [before, after]:
		d.quests.main_done = (d.quests.main_done as Array).filter(func(k: String) -> bool: return not k.contains(":"))  # 세바스가 이미 말했나 (said: · title:)는 새 화면이 뜨며 채움
		d.territory.erase("guide")  # 안내 끔이면 새 화면이 뜨자마자 「본 것」으로 채움
	_diff(before, after, "", diff)
	_check(current_scene != scene and not paused and current_scene.scene_file_path == gs.TERRITORY_SCENE, "불러오기 → 영지 새로 뜸")
	_check(diff.is_empty(), "저장한 그대로 돌아옴 (다른 곳 %d: %s)" % [diff.size(), str(diff.slice(0, 12))])
	scene = current_scene
	_check(int(scene.minute) == int(shown) or absf(scene.minute - shown) < 3.0, "시계도 그 시각 (%d → %d)" % [shown, scene.minute])
	var back: Dictionary = scene.day_view_now()
	_check(is_equal_approx(float(back.zoom), 48.0) and absf(float(back.center[0]) - float(view.center[0])) < 0.05 and absf(float(back.center[1]) - float(view.center[1])) < 0.05
		and int(back.speed) == 0 and is_equal_approx(scene.minute, float(view.minute)), "카메라 · 확대 · 배속 · 시계 소수까지 그대로 (%s → %s)" % [view, back])
	_check(not gs.run.dawn_pending and not gs.run.territory.wages.pending, "낮에 불러오면 새벽 창이 다시 안 뜸")
	var gold: int = gs.run.territory.gold
	await _frames(30)
	_check(gs.run.territory.gold == gold or absi(gs.run.territory.gold - gold) < 30, "아침 정산이 두 번 안 됨 (금화 %d → %d)" % [gold, gs.run.territory.gold])

	print("[나갈 때 저장 (C-242)]")
	var manual_md5: String = FileAccess.get_md5(gs.manual_path)
	scene.day_speed = 1
	while scene.minute < 360 + 330:
		scene.minute += 10
		scene._run_hours()
	scene.report_box.visible = false
	await _frames(3)
	var spots: Dictionary = {}
	for k: String in gs.run.territory.logistics.agents:
		spots[k] = [gs.run.territory.logistics.agents[k].cell, gs.run.territory.logistics.agents[k].kind]
	var mark: String = gs.progress_mark()
	await _esc()
	await _press("PauseTitle")
	var notes: String = ""
	for l in root.find_child("ConfirmPanel", true, false).find_children("*", "Label", true, false):
		notes += (l as Label).text + " / "
	_check(notes.contains("지금 모습 그대로 저장하고 나갑니다"), "확인 창: %s" % notes)
	await _press("ConfirmYes")
	await _frames(4)
	_check(current_scene.scene_file_path.ends_with("title.tscn"), "타이틀로 나감")
	_check(FileAccess.get_md5(gs.manual_path) == manual_md5, "「직접 저장」 파일은 안 바뀜")
	await _press("TitleContinue")
	await _frames(6)
	scene = current_scene
	var moved: Array = []
	for k: String in spots:
		var a: Dictionary = gs.run.territory.logistics.agents.get(k, {})
		if a.is_empty() or a.cell != spots[k][0] or a.kind != spots[k][1]:
			moved.append(k)
	_check(scene.scene_file_path == gs.TERRITORY_SCENE and gs.progress_mark() == mark and not spots.is_empty() and moved.is_empty(),
		"[이어하기] → 같은 날 · 분 (%s → %s) · %d명 자리 그대로 %s" % [mark, gs.progress_mark(), spots.size(), moved])

	print("[밤 지도]")
	gs.run.leave_territory()
	gs.depart_to_field(gs.run.departure_region(gs.run.current_day()).id)
	await _frames(8)
	_check(current_scene.scene_file_path == gs.NIGHT_MAP_SCENE, "밤 지도")
	await _press("PauseButton")
	_check(root.find_child("PausePanel", true, false) != null and _find("PauseWhen").text.contains("밤"), "[메뉴] → 일시정지 메뉴 (%s)" % (_find("PauseWhen").text if _find("PauseWhen") != null else ""))
	await _press("PauseSave")
	_check(FileAccess.file_exists(gs.suspend_path), "밤 저장 = 지금 자리")
	await _shot("pause_night")
	await _press("PauseLoad")
	_check(_find("Load_auto") != null and _find("Load_auto").text.contains("밤 출발"), "자동 저장 줄: %s" % _find("Load_auto").text.replace("\n", " / "))
	await _press("Load_manual")
	await _press("ConfirmYes")
	await _frames(6)
	_check(current_scene.scene_file_path == gs.TERRITORY_SCENE and not FileAccess.file_exists(gs.suspend_path) and gs.night_map == null, "밤에 낮 저장을 불러옴 → 영지, 밤 저장은 지움")

	print("[전투]")
	gs.end_run()
	gs.selected_encounter = load("res://tests/fixtures/dark_east_camp.tres")
	change_scene_to_file(gs.BATTLE_SCENE)
	await _frames(8)
	await _esc()
	_check(root.find_child("PausePanel", true, false) != null and _find("PauseSave").disabled, "전투: 메뉴는 열리고 저장은 막힘")
	await _shot("pause_battle")
	await _press("PauseSettings")
	_check(_find("SetInstant") != null and _find("SetTurnStop") == null and _find("SetStalk") == null, "환경설정: 옛 전투 설정은 없음")
	await _press("PauseBack")
	await _press("PauseResume")
	_check(not paused and current_scene.scene_file_path == gs.BATTLE_SCENE, "돌아가기 → 전투 이어짐")
	await _esc()
	await _press("PauseTitle")
	await _press("ConfirmYes")
	await _frames(4)
	_check(current_scene.scene_file_path.ends_with("title.tscn") and not paused, "타이틀로")
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _diff(a: Variant, b: Variant, path: String, out: Array) -> void:
	if a is Dictionary and b is Dictionary:
		for k: Variant in a:
			if not b.has(k):
				out.append(path + "/" + str(k) + " 없음")
			else:
				_diff(a[k], b[k], path + "/" + str(k), out)
	elif a is Array and b is Array:
		if a.size() != b.size():
			out.append("%s 길이 %d→%d" % [path, a.size(), b.size()])
			return
		for i in a.size():
			_diff(a[i], b[i], "%s[%d]" % [path, i], out)
	elif str(a) != str(b):
		out.append("%s %s→%s" % [path, str(a).left(40), str(b).left(40)])


## 새 게임 1일 [혼자 하기] → 환경설정에서 「세바스의 안내」를 켜면 메뉴가 닫히고 안내가 바로 시작 (C-272)
func _guide_toggle() -> void:
	print("[세바스의 안내 켜기 (C-272)]")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	await _frames(10)
	var scene: Node = current_scene
	scene.talk.skip_to_end()
	await _frames(2)
	for b in scene.talk.find_children("*", "Button", true, false):
		if (b as Button).text.begins_with("혼자"):
			b.name = "AloneButton"
	await _press("AloneButton")
	await _frames(3)
	_check(not scene.terr.guide_on and not gs.guide_busy() and not paused, "혼자 하기 → 안내 꺼짐")
	_check((scene.tabs._dock_buttons["demolish"] as Button).is_visible_in_tree(), "혼자 하기 → 1일 처음부터 [철거]")
	await _esc()
	await _press("PauseSettings")
	await _press("GuideToggle")
	_check(not PauseMenu.is_open() and _find("PausePanel") == null, "안내 켬 → 메뉴가 통째로 닫힘")
	_check(gs.guide_busy() and paused and scene.guide_flow.step.get("id", "") == "h_builder", "안내 켬 → 첫 단계 대화창 · 게임 멈춤 (%s)" % scene.guide_flow.step.get("id", ""))
	for i in 40:
		if not gs.guide_busy():
			break
		for pressed in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = pressed
			e.position = Vector2(576, 560)
			e.global_position = e.position
			root.push_input(e)
			await process_frame
	await _frames(2)
	_check(not gs.guide_busy() and not paused and not PauseMenu.is_open(), "대사를 다 넘김 → 멈춤 풀림 · 메뉴 없음")
	_check(scene.guide_flow.target.size != Vector2.ZERO, "건축소에 고리")
	await _esc()
	await _press("PauseSettings")
	await _press("GuideToggle")
	_check(PauseMenu.is_open() and _find("GuideToggle") != null and paused and not scene.terr.guide_on, "안내 끔 → 환경설정 창은 그대로 · 게임 멈춤")
	await _press("PauseBack")
	await _press("PauseResume")
	_check(not PauseMenu.is_open() and not paused, "돌아가기 → 게임 흐름")
