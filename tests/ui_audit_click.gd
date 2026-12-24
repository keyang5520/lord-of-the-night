extends SceneTree
## 7일 제국 감찰 연출 (C-209): 18:00 등장 → 신분 확인 → 장부 → 영지 전체 둘러봄 → 밤 고르기 → 저녁 식사 → 새벽 → 8일 아침 등급 · 이름 → 떠남.
## 실행: Godot --path . --script res://tests/ui_audit_click.gd [-- --shot=<폴더>]

var _failures: int = 0
var _shot: String = ""


func _initialize() -> void:
	create_timer(150.0).timeout.connect(func() -> void:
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


## 초 단위 기다림 끝인가 (창이 가려지면 프레임이 아주 빨라져서 프레임 수로는 못 셈)
func _late(start: int, sec: float) -> bool:
	return Time.get_ticks_msec() - start > sec * 1000.0


func _snap(name: String) -> void:
	if _shot == "" or DisplayServer.get_name() == "headless":
		return
	await _frames(2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [_shot, name])


func _press(button: Button) -> void:
	await create_timer(0.15).timeout  # 창이 제자리에 놓인 뒤
	var at: Vector2 = button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		root.push_input(e)
		await process_frame


## 다음 고르기 · 창까지 대사를 넘김 (이름 = 버튼 이름)
func _until(cut: MapCutscene, name: String) -> Button:
	var s1: int = Time.get_ticks_msec()
	while not _late(s1, 25.0):
		if not is_instance_valid(cut) or cut._done:
			return null
		var b: Button = cut.find_child(name, true, false) as Button
		if b != null and not b.is_queued_for_deletion():
			await _frames(3)
			return b
		if not cut._say.is_empty() and not is_instance_valid(cut._box):
			cut._advance_say()
		await process_frame
	return null


## 진짜 키처럼 (글자 칸 + Input 눌림 상태 둘 다). C-291
func _hold_key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.unicode = String.chr(code).to_lower().unicode_at(0) if down else 0
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


## 떠 있는 사건 창에 답함 (무작위 낮 사건: 숨기기만 하면 다음 프레임에 또 뜸)
func _answer_box(scene: Node) -> void:
	var box: Container = scene._report_box
	if not box.visible:
		return
	var buttons: Array = box.find_children("*", "Button", true, false)
	buttons.reverse()  # 맨 아래 = 닫기 · 거절
	for b: Button in buttons:
		if not b.disabled and not b.is_queued_for_deletion():
			var first: Label = null
			for l: Label in box.find_children("*", "Label", true, false):
				if not l.is_queued_for_deletion():
					first = l
					break
			print("  (사건 창 「%s」 → %s)" % [first.text.left(30) if first != null else "", b.text.left(30)])
			b.pressed.emit()
			return
	box.visible = false


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot = a.trim_prefix("--shot=")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var t: TerritoryLogic = gs.run.territory
	gs.run.night_index += 1  # 6일 낮 저장을 7일로
	t.day = 7
	t.dusk_day = 6
	t.minute = 715
	t.first_days = true
	t.audit.ledger_told = true
	t.audit.result = {}
	t.audit.studied.clear()
	t.audit.taste = "tax"
	t.gate.applicants.clear()
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	var scene: Control = current_scene
	t = scene._t
	scene._report_box.visible = false
	if is_instance_valid(scene._talk):
		scene._talk.get_parent().queue_free()
		scene._talk = null
	print("[7일 18:00]")
	_check(not scene._grid.has_method("_draw_floor_overlays") and not t.audit.has_method("path_cells"), "노란 점 (감찰 길) 없음")
	var s2: int = Time.get_ticks_msec()
	while not _late(s2, 25.0):
		if is_instance_valid(scene._map_scene):
			break
		_answer_box(scene)
		await process_frame
	await _frames(3)
	var cut: MapCutscene = scene._map_scene
	if cut == null:
		print("  (막힌 것: 날 %d 분 %d · 황혼 %d · 창 %s · 대화 %s · 컷씬 %s · fx %s · 확인 %s · 상점 %s · 마녀 %s · 속도 %s · 안내 %s · 떠남 %s · 낮끝 %s · due %s)" % [t.day, t.minute, t.dusk_day, scene._windows_up(), scene._talk, scene._cutscene, scene._fx, scene._modal_up(), scene._shop_screen, scene._witch.visible, scene._speed, gs.guide_busy(), scene._leaving, scene._day_done, t.audit.due()])
	_check(cut != null and cut._actors.has("otto") and cut._actors.has("sebas") and not scene._report_box.visible, "18:00 → 감찰관이 지도 위 연출로 등장 (옛 글 창 없음)")
	if cut == null:
		quit(1)
		return
	var from: Vector2 = cut._actors.otto.cell
	var minute: int = t.minute
	await create_timer(0.9).timeout
	_check(cut._actors.otto.cell != from and t.minute == minute, "오토 · 루카가 걸어 들어옴 · 시계 멈춤")
	await _snap("audit_1_walk")
	var s3: int = Time.get_ticks_msec()
	while not _late(s3, 25.0):
		if String(cut._say.get("who", "")) == "otto":
			break
		cut._advance_say()
		await process_frame
	cut._shown = 999.0
	await _snap("audit_2_talk")
	var card: String = t.audit.identity_card()
	var answer: String = String(t.audit.STUDY[card].answer)
	var b: Button = await _until(cut, "Identity_" + answer)
	_check(b != null, "신분 확인 고르기")
	await _snap("audit_3_identity")
	cut.skip()
	_check(is_instance_valid(cut._box), "고르기는 건너뛰기로 못 넘김")
	await _press(b)
	_check(bool(t.audit.result.get("identity_ok", false)), "바른 답")
	b = await _until(cut, "PanelNext")
	_check(b != null, "장부 창 %d / 40" % int(t.audit.result.ledger_score))
	await _snap("audit_4_ledger")
	await _press(b)
	var marks: Array[String] = []
	var s4: int = Time.get_ticks_msec()
	while not _late(s4, 25.0):
		if is_instance_valid(cut._box):
			break
		if not cut._mark.is_empty() and not marks.has(String(cut._mark.text)):
			marks.append(String(cut._mark.text))
			await _snap("audit_5_tour%d" % marks.size())
		cut._advance_say()
		await process_frame
	_check(marks.size() >= 3, "영지 전체를 둘러봄: %s" % [marks])
	b = await _until(cut, "PanelNext")
	await _snap("audit_6_village")
	_check(int(t.audit.result.walk_score) < 40 and int(t.audit.result.seen.plus.get("빈자리 없는 집", 0)) > 3, "마을 점수 %d (%s)" % [t.audit.result.walk_score, t.audit.result.seen])
	await _press(b)
	b = await _until(cut, "NightDine")
	await _snap("audit_7_night")
	await _press(b)
	for i in 3:
		b = await _until(cut, "Answer")
		_check(b != null, "저녁 질문 %d" % (i + 1))
		if i == 0:
			await _snap("audit_8_dinner")
		await _press(b)
	var s5: int = Time.get_ticks_msec()
	while not _late(s5, 25.0):
		if not is_instance_valid(scene._map_scene):
			break
		if is_instance_valid(cut):
			cut._advance_say()
		await process_frame
	_check(not is_instance_valid(scene._map_scene) and String(t.audit.result.night) == "dine", "연출이 끝나고 새벽으로 넘어감 (밤 %d점)" % int(t.audit.result.night_score))
	var left: bool = false
	print("[8일 아침]")
	var s6: int = Time.get_ticks_msec()
	while not _late(s6, 25.0):
		if is_instance_valid(current_scene) and current_scene.get("_map_scene") != null and is_instance_valid(current_scene._map_scene):
			break
		if is_instance_valid(current_scene) and current_scene.get("_report_box") != null and Engine.get_process_frames() % 30 == 0:  # 새벽 창 (태업 · 면접)은 닫음
			_answer_box(current_scene)
		await process_frame
	scene = current_scene
	t = gs.run.territory
	if not is_instance_valid(scene._map_scene):
		await _snap("audit_stuck")
		print("  속도 %s 등급창 %s 결과 %s 떠남 %s 낮끝 %s 상점 %s 마녀 %s 안내 %s" % [scene._speed, scene._grade_shown, t.audit.result.get("done"), scene._leaving, scene._day_done, scene._shop_screen, scene._witch.visible, scene._guide.holds_clock()])
		print("  (막힌 것: 분 %d · 보고 %s · 창 %s · 대화 %s · 컷씬 %s · fx %s · 새벽까지 %s · 확인 %s)" % [t.minute, scene._report_box.visible, scene._windows_up(), scene._talk, scene._cutscene, scene._fx, scene._to_dawn, scene._modal_up()])
	_check(t.day == 8 and scene.get("_map_scene") != null, "8일 아침 → 결과도 연출로 (%d일)" % t.day)
	if scene.get("_map_scene") == null:
		quit(1)
		return
	cut = scene._map_scene
	b = await _until(cut, "PanelNext")
	await _snap("audit_9_grade")
	_check(b != null and String(t.audit.result.grade) != "", "등급 %s (%d점)" % [t.audit.result.grade, int(t.audit.result.total)])
	await _press(b)
	if String(t.audit.result.grade) == "C":
		b = await _until(cut, "BreakfastNo")
	else:
		b = await _until(cut, "EstateNameOk")
		await _snap("audit_10_name")
		var edit: LineEdit = cut.find_child("EstateName", true, false)
		_check(edit.has_focus() and edit.is_editing() and edit.text != "" and edit.get_selected_text() == edit.text, "이름 창: 커서가 있고 추천 이름이 통째로 골라짐 (%s)" % edit.text)
		var origin: Vector2 = scene._grid.origin
		_hold_key(KEY_A, true)
		await _frames(10)
		_check(Input.is_action_pressed("camera_left") and edit.text == "a" and scene._grid.origin == origin, "A를 누르고 있어도 글자만 적히고 지도는 그대로 (「%s」)" % edit.text)
		_hold_key(KEY_A, false)
	await _press(b)
	var s7: int = Time.get_ticks_msec()
	while not _late(s7, 25.0):
		if not is_instance_valid(scene._map_scene):
			break
		if is_instance_valid(cut):
			if not left and not cut._walk.is_empty():
				left = true
				await create_timer(0.8).timeout
				await _snap("audit_11_leave")
			cut._advance_say()
		await process_frame
	_check(not is_instance_valid(scene._map_scene) and scene._people.visible, "감찰관이 떠나고 연출 끝")
	_check(String(t.audit.result.grade) == "C" or t.secret.estate_name != "", "영지 이름 「%s」" % t.secret.estate_name)
	# 건너뛰기 · 영입 없이도 되는 C등급 갈래
	print("[C등급 · 건너뛰기]")
	scene._speed = 0  # 다른 사건 창이 끼어들지 않게
	await create_timer(0.3).timeout
	_check(t.day == 8, "보상 창은 감찰 결과 뒤 (떠 있나: %s)" % is_instance_valid(scene._quest_reward))
	scene._grade_shown = false  # 결과를 아직 안 본 아침 = 보상 창이 다시 안 뜸
	if is_instance_valid(scene._quest_reward):
		scene._quest_reward.closed.emit()
		await _frames(2)
	t.audit.result = {"day": 7, "ledger": {}, "ledger_score": 5, "walk_score": 10, "night": "rest", "night_score": 10, "total": 25, "grade": "C", "done": true, "dine": "pending", "walk": {"minus": {}, "plus": {}}}
	scene._first_ui.show_grade()
	await _frames(2)
	cut = scene._map_scene
	cut.skip()
	await _frames(2)
	_check(is_instance_valid(cut._box) and cut.find_child("PanelNext", true, false) != null, "건너뛰기 → 결과 창에서 멈춤")
	await _press(cut.find_child("PanelNext", true, false))
	b = await _until(cut, "BreakfastYes")
	if b == null:
		await _snap("audit_stuck")
		print("  (단계 %d/%d %s · 끝 %s · 창 %s · 바쁨 %s)" % [cut.step, cut.data.steps.size(), cut.data.steps[cut.step].do, cut._done, cut._box, cut._busy])
	await _snap("audit_12_breakfast")
	await _press(b)
	_check(String(t.audit.result.dine) == "yes", "C → 아침 식사에 모심")
	await _frames(3)
	cut.skip()
	await _frames(3)
	_check(not is_instance_valid(scene._map_scene), "건너뛰기 → 끝")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
