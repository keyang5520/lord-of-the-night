extends SceneTree
## 새 이야기의 10일 준비 고르기 · 12일 마지막 저녁 · 금니의 장부 · 엔딩 (C-260).
## 실행: Godot --path . --script res://tests/ui_baron_evening_click.gd [-- shot=<폴더>]

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	create_timer(100.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과")
		quit(2))
	_run.call_deferred()


func _check(ok: bool, text: String) -> void:
	print("  %s %s" % ["ok  " if ok else "FAIL", text])
	if not ok:
		_failures += 1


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


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shot="):
			_shot = a.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	run.oath_story = true
	run.opening.skip()
	run.night_index = 8  # 10일 밤 앞
	for named: String in ["h_bram", "h_kas", "h_sera"]:
		if not BaronScenes.has_named(run, named):
			var data: RescueData = RunState.rescue_data(named)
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
	t = scene._t
	scene._speed = 0
	scene._report_box.visible = false
	t.dusk_day = 10
	print("[10일 해 질 녘]")
	_check(BaronPlan.prep_due(run), "준비를 물을 때 (%d일 밤)" % run.next_night_day())
	scene._open_gate()
	await _frames(4)
	var panel: BaronPrepPanel = scene._cutscene as BaronPrepPanel
	_check(panel != null and scene._window_open(), "고르기 창 (시계 멈춤)")
	if panel == null:
		quit(1)
		return
	await _snap("evening_1_prep")
	_check(panel.find_child("Prep_powder", true, false) == null and panel.find_child("Prep_wolf", true, false) == null and panel.find_child("Prep_bond_h_kas", true, false) != null, "북쪽은 정해짐 · 고르는 것은 부탁 들을 동료뿐")
	(panel.find_child("PrepLater", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(not is_instance_valid(scene._cutscene) and String(run.field_flags.get("prep10_pick", "")) == "powder" and not scene._dusk_busy, "부탁을 안 들어도 북쪽은 감, 횃불이 켜짐")
	run.field_flags.erase("prep10_pick")
	scene._prep_asked = 0
	scene._open_gate()
	await _frames(3)
	((scene._cutscene as BaronPrepPanel).find_child("Prep_bond_h_kas", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(String(run.field_flags.get("prep10_pick", "")) == "bond:h_kas" and not is_instance_valid(scene._cutscene), "카스의 부탁을 고름")
	_check(String(BaronPlan.prep_pin(run.field_flags, "bond").get("title", "")) == "카스의 부탁", "오늘 밤 지도에 표시가 생김")
	print("[12일 저녁]")
	run.field_flags["gate:east"] = true
	scene._open_gate()
	await _frames(3)
	var story: StoryScene = scene._cutscene as StoryScene
	_check(story != null, "마지막 저녁 장면")
	var text: String = await _read(story, "하루 더 있어", "evening_2_supper")
	_check(text.contains("카스: 떠나도 된다길래") and text.contains("브람: 숲에서") and text.contains("세라: ") and not text.contains("엘린"), "있는 동료만 한마디")
	await _frames(3)
	_check(not is_instance_valid(scene._cutscene) and run.field_flags.has("supper12") and not BaronPlan.supper_due(run), "한 번만")
	print("[금니의 장부]")
	run.field_flags["audit7:asked"] = true
	var layer := CanvasLayer.new()
	root.add_child(layer)
	story = StoryScene.new()
	story.setup(BaronScenes.varg_ledger(run))
	layer.add_child(story)
	text = await _read(story, "지금 간다", "evening_3_ledger")
	_check(text.contains("덤으로 성문 등 하나") and text.contains("또 오백이네") and text.contains("잔을 내려놓더라") and text.contains("이번엔 같이"), "새 줄이 모두 나옴")
	layer.queue_free()
	print("[엔딩]")
	run.act_over = "won:east"
	change_scene_to_file("res://scenes/ui/ending.tscn")
	await _frames(6)
	var ending: Control = current_scene
	text = ""
	for i in 20:
		text += ending._text.text + "\n"
		if ending._choices.visible:
			(ending.find_child("EndingChoice_jailed", true, false) as Button).pressed.emit()
			await _frames(2)
			text += ending._text.text + "\n"
		if ending._text.text.contains("찾았다"):
			_check(ending._lamp != null and ending._lamp.look == "out", "빼앗은 등 그림")
			await _snap("evening_4_lamp")
		if ending._text.text.contains("다시 켜면"):
			await _snap("evening_5_hung")
		if ending._index >= ending._lines.size() - 1:
			break
		ending._advance()
		await _frames(1)
	var order: Array = ["찾았다", "무릎을 꿇고", "지하 감옥", "다시 켜면", "세바스가 지도를", "나라를 지으시죠", "문을 맡긴다", "1막 끝"].map(func(w: String) -> int: return text.find(w))
	var sorted: Array = order.duplicate()
	sorted.sort()
	_check(order == sorted and not order.has(-1), "장면 순서 %s" % [order])
	_check(EndingText.lines_for("won:east", 12).size() == 9 and EndingText.lines_for("won:east", 12, true).size() == 12, "옛 이야기의 엔딩은 그대로")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
