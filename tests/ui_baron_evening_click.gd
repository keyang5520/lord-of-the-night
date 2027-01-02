extends SceneTree
## 새 이야기의 10일 준비 고르기 · 12일 마지막 저녁 · 엔딩 (C-260).
## 실행: Godot --path . --script res://tests/ui_baron_evening_click.gd [-- shot=<폴더>]

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	create_timer(150.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


## 준비 창 맨 아래의 고른 것 딱지들
func _sums(panel: BaronPrepPanel) -> Array[String]:
	var out: Array[String] = []
	for badge: Node in panel.find_child("PrepSummary", true, false).get_children():
		if badge is PanelContainer and not badge.is_queued_for_deletion():
			out.append((badge.get_child(0) as Label).text)
	return out


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _snap(name: String) -> void:
	if _shot == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shot, name])


## 글 장면을 끝까지 넘기며 글을 모음
func _read(story: StoryScene, snap_at: String, snap_name: String) -> String:
	var all: String = ""
	var from: int = Time.get_ticks_msec()
	while is_instance_valid(story) and not story._done and Time.get_ticks_msec() - from < 25000:
		var line: String = story._text.text
		if line != "" and not all.contains(line):
			all += "%s: %s\n" % [story._name.text, line]
			if line.contains(snap_at):
				story._shown = 999.0
				await create_timer(0.5).timeout
				await _snap(snap_name)
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = true
		e.position = Vector2(500, 300)
		root.push_input(e)
		await _frames(2)
	return all


var _picks: int = 0
var _lamp_out: bool = false


## 엔딩의 움직이는 장면 하나를 끝까지 넘기며 대사를 모음 (고르기는 감옥)
func _watch(ending: Control) -> String:
	var cut: EndingCutscene = ending._scene
	var all: String = ""
	Engine.time_scale = 14.0
	while is_instance_valid(cut) and not cut._done:
		_lamp_out = _lamp_out or cut._floor.has("lamp") and cut._floor.lamp.look == "out"
		var jail: Button = cut.find_child("EndingChoice_jailed", true, false) as Button
		if jail != null and is_instance_valid(cut._box):
			_picks += 1
			jail.pressed.emit()
			await _frames(2)
		elif not cut._say.is_empty():
			if not all.contains(String(cut._say.text)):
				all += String(cut._say.text) + "\n"
			cut._shown = 999.0
			cut._advance_say()
		await process_frame
	Engine.time_scale = 1.0
	await _frames(4)
	return all


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			_shot = a.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	run.opening.skip()
	run.night_index = 8  # 10일 밤 앞
	for named: String in ["h_bram", "h_kas", "h_sera"]:
		if not run.has_named(named):
			var data: RescueData = RescueData.of(named)
			run.add_hunter(2, data.job, data.display_name, named)
	var t: TerritoryLogic = run.territory
	t.day = 10
	t.minute = 700
	t.audit.result = {"done": true, "grade": "B", "day": 7}
	t.audit.envoy_choice = "polite"
	t.gate.applicants.clear()
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	var scene: Control = current_scene
	t = scene.terr
	scene.day_speed = 0
	scene.report_box.visible = false
	t.dusk_day = 10
	print("[10일 해 질 녘]")
	_check(BaronPlan.prep_due(run), "준비를 물을 때 (%d일 밤)" % run.next_night_day())
	scene.open_gate()
	await _frames(4)
	var panel: BaronPrepPanel = scene.cutscene as BaronPrepPanel
	_check(panel != null and scene.window_open(), "고르기 창 (시계 멈춤)")
	if panel == null:
		quit(1)
		return
	await _snap("evening_1_prep")
	_check(panel.find_child("Prep_powder", true, false) == null and panel.find_child("Prep_wolf", true, false) == null and panel.find_child("Prep_bond_h_kas", true, false) != null, "북쪽은 정해짐 · 고르는 것은 부탁 들을 동료뿐")
	_check(Rect2(Vector2.ZERO, panel.size).encloses((panel.find_child("Window", true, false) as Control).get_global_rect()), "창이 화면 안에 다 들어감 (%s / %s)" % [(panel.find_child("Window", true, false) as Control).size, panel.size])
	(panel.find_child("PrepLater", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(not is_instance_valid(scene.cutscene) and String(run.field_flags.get("prep10_pick", "")) == "powder" and not scene.dusk_busy, "부탁을 안 들어도 북쪽은 감, 횃불이 켜짐")
	run.field_flags.erase("prep10_pick")
	scene.prep_asked = 0
	t.gold = 1000
	scene.open_gate()
	await _frames(3)
	panel = scene.cutscene as BaronPrepPanel
	var blood: int = t.blood
	(panel.find_child("Prep_bond_h_sera", true, false) as Button).pressed.emit()
	(panel.find_child("Prep_bond_h_kas", true, false) as Button).pressed.emit()
	(panel.find_child("PrepGold_bribe", true, false) as Button).pressed.emit()
	(panel.find_child("PrepGold_blood", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(is_instance_valid(scene.cutscene) and not run.field_flags.has("prep10_pick") and t.gold == 1000, "고르기만 해서는 안 닫히고 금화도 안 나감")
	_check(_sums(panel) == ["북쪽 화약", "카스의 부탁", "지하 통"], "아래에 고른 것 (%s)" % [_sums(panel)])
	await _snap("evening_1b_prep_picked")
	(panel.find_child("PrepLater", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(t.gold == 1000 - BaronRules.kept().gold_blood_cost and t.blood > blood, "출발할 때 금고가 열림 (금화 %d · 피 %d → %d)" % [t.gold, blood, t.blood])
	_check(String(run.field_flags.get("prep10_pick", "")) == "bond:h_kas" and not is_instance_valid(scene.cutscene), "카스의 부탁을 고름")
	_check(String(FinalePlan.prep_pin(run.field_flags, "bond").get("title", "")) == "카스의 부탁", "오늘 밤 지도에 표시가 생김")
	print("[12일 저녁]")
	run.field_flags["gate:east"] = true
	scene.open_gate()
	await _frames(3)
	var story: StoryScene = scene.cutscene as StoryScene
	_check(story != null, "마지막 저녁 장면")
	var text: String = await _read(story, "하루 더 있어", "evening_2_supper")
	_check(text.contains("카스: 떠나도 된다길래") and text.contains("하겐: 숲에서") and text.contains("세라: ") and not text.contains("엘린"), "있는 동료만 한마디")
	await _frames(3)
	_check(not is_instance_valid(scene.cutscene) and run.field_flags.has("supper12") and not BaronPlan.supper_due(run), "한 번만")
	print("[엔딩]")
	run.act_over = "won:east"
	change_scene_to_file("res://scenes/ui/ending.tscn")
	await _frames(6)
	var ending: Control = current_scene
	_check(ending._scene is EndingCutscene and ending.find_child("EndingChoice_jailed", true, false) == null, "움직이는 장면부터, 고르기는 아직")
	text = await _watch(ending)
	_check(run.field_flags.has(Flags.ACT1_BARON + "jailed") and _picks == 1, "남작 처리는 한 번만 묻고 런에 남음")
	_check(_lamp_out, "맹세가 깨지며 등불이 꺼짐")
	text += ending._text.text + "\n"
	_check(EndingText.FIRE_END.values().has(ending._text.text) and ending.find_child("EndingNext", true, false).is_visible_in_tree(), "두 장면 사이 모닥불 한 장")
	(ending.find_child("EndingNext", true, false) as Button).pressed.emit()
	await _frames(3)
	text += await _watch(ending)
	var order: Array = ["살려 주시오", "안에서 열렸으니까", "한 줄도 빼지 말고", "찾아왔어", "걸면 돼", "나라를", "평범하군"].map(func(w: String) -> int: return text.find(w))
	var sorted: Array = order.duplicate()
	sorted.sort()
	_check(order == sorted and not order.has(-1), "장면 순서: 남작의 성 → 돌아온 마을 → 수도 기록청 %s" % [order])
	_check(run.field_flags.has("act1_ending_seen") and current_scene.scene_file_path == "res://scenes/ui/title.tscn", "끝나면 메뉴")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
