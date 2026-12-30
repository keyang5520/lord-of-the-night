extends SceneTree
## 「거짓말 한 줄기」 화면 (LieUi · LieScenes): 1일 저녁 핑계 창 → 2일 토빈을 눌러 대답 → 5일 문 앞의 가족.
##   Godot --path . --script res://tests/ui_lie_click.gd  (화면 찍기: -- shot=폴더)

var _failures: int = 0
var _shot: String = ""
var s: Control
## 자동 로드 (GameState)를 쓰는 스크립트라 켜진 뒤에 읽음
var ui: GDScript


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	create_timer(200.0).timeout.connect(func() -> void:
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
	await _frames(6)
	root.get_texture().get_image().save_png(_shot.path_join(file + ".png"))


## 고르기 · 창이 뜰 때까지 대사를 넘김
func _until(node_name: String) -> Button:
	for i in 900:
		var cut: MapCutscene = s.map_scene
		if not is_instance_valid(cut) or cut._done:
			return null
		var b: Button = cut.find_child(node_name, true, false) as Button
		if b != null and not b.is_queued_for_deletion():
			cut._advance_say()  # 물음이 다 찍혀야 단추가 보임
			await _frames(30)
			_check(b.is_visible_in_tree() and Rect2(Vector2.ZERO, s.size).encloses((b.get_parent() as Control).get_global_rect()), "단추가 화면 안에 다 보임 (%s)" % node_name)
			return b
		if not cut._say.is_empty() and not is_instance_valid(cut._box):
			cut._advance_say()
		await process_frame
	return null


func _run() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	run.territory.day = 2
	run.territory.minute = 300
	run.territory.audit.ledger_told = true
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	s = current_scene
	ui = load("res://scripts/territory/lie_ui.gd")
	var t: TerritoryLogic = s.terr
	s.day_speed = 0
	s.report_box.visible = false
	if is_instance_valid(s.talk):
		s.talk.get_parent().queue_free()
		s.talk = null
	ConfirmBox.close_any()
	await _frames(3)
	var left: Array = []
	_check(ui.ask_alibi(s, func() -> void: left.append(true)), "저녁: 핑계 창이 뜸")
	await _frames(2)
	await _snap("lie_1_alibi")
	(ConfirmBox.current.find_child("Alibi_sick", true, false) as Button).pressed.emit()
	await _frames(2)
	_check(run.field_flags.alibi == "sick" and left.size() == 1 and not ConfirmBox.is_open(), "고르면 바로 출발")
	t.minute = 300
	run.field_flags.erase("lie:day")  # 실제로는 1일에 고르고 다음 날 정해짐
	s.refresh()
	await _frames(4)
	_check(s.find_child("LieTodo", true, false) != null, "할 일에 오늘의 사람")
	var key: String = ui.key_of(ui.now())
	_check(ui.press(s, key), "그 사람을 누르면 장면 (%s)" % key)
	var b: Button = await _until("Lie_sick")
	_check(b != null, "대답 셋")
	await _snap("lie_2_talk")
	b.pressed.emit()
	await _until("없음")
	await _frames(3)
	_check(run.field_flags.get("lie:said:window", "") == "sick" and not is_instance_valid(s.map_scene), "대답이 남고 장면이 끝남")
	gs.first_guide.clear()
	if is_instance_valid(s.talk):
		s.talk.get_parent().queue_free()
		s.talk = null
	t.day = 5
	run.field_flags.merge({"jonas": "drank", "jonas_day": 4}, true)
	s.refresh()
	s.grid_view.focus_cell(Vector2(t.logistics.door(Logistics.CASTLE)))
	await _frames(4)
	await _snap("lie_3_door")
	_check(s.people._bodies.has("visit"), "문 앞에 가족이 서 있음")
	gs.first_guide.clear()
	if is_instance_valid(s.talk):
		s.talk.get_parent().queue_free()
		s.talk = null
	_check(ui.press(s, "visit"), "누르면 장면")
	b = await _until("Refugee_all")
	await _snap("lie_3_march")
	b.pressed.emit()
	b = await _until("PanelNext")
	await _snap("lie_4_glove")
	b.pressed.emit()
	b = await _until("Visit_truth")
	await _snap("lie_5_ask")
	b.pressed.emit()
	await _until("없음")
	await _frames(3)
	_check(run.field_flags.get("jonas_end", "") == "truth" and t.audit.refugee_choice == "all", "5일 한 장면: 행렬과 가족")
	t.day = 6  # 감찰 전날: 식탁 연습
	t.audit.study_day = -1
	t.audit.studied.clear()
	gs.first_guide.clear()
	if is_instance_valid(s.talk):
		s.talk.get_parent().queue_free()
		s.talk = null
	await _frames(2)
	s.refresh()
	_check((load("res://scripts/territory/town_windows.gd") as GDScript).open_study(s), "식탁 연습이 열림")
	for i in 3:
		b = await _until("Study_0")
		if i == 0:
			await _snap("lie_6_study")
		b.pressed.emit()
		await _frames(3)
	await _until("없음")
	await _frames(3)
	_check(t.audit.study_day == 6 and not is_instance_valid(s.map_scene), "셋을 묻고 끝남 (%d개 외움)" % t.audit.studied.size())
	for name: String in ["varg", "after", "eyes"]:  # 감찰 뒤 문 앞의 사람들
		run.field_flags.merge({"lie:day": t.day, "lie:scene": "late:" + name, "lie:open": true}, true)
		s.refresh()
		await _frames(2)
		_check(ui.open(s), "장면: " + name)
		if name == "varg":  # 긴 장면: 끝까지 보기는 ui_varg_visit_click
			s.map_scene.skip()
		b = await _until({"varg": "Late_asked", "after": "Late_stay", "eyes": "Late_cover"}[name])
		await _snap("lie_late_" + name)
		b.pressed.emit()
		if name == "varg":
			await _frames(2)
			s.map_scene.skip()
		await _until("없음")
		await _frames(3)
		_check(run.field_flags.has("late:" + name), "끝맺음: " + name)
	t.day = 6  # 넷 가운데 하나: 거울 · 어젯밤 반응
	for id: String in ["mirror", "witness:0"]:
		run.field_flags.merge({"alibi": "sick", "lie:day": t.day, "lie:scene": id, "lie:who": int(t.book.people[0].id), "lie:open": true}, true)
		s.refresh()
		await _frames(2)
		_check(ui.open(s), "장면: " + id)
		b = await _until("Lie_buy" if id == "mirror" else "React_take")
		await _snap("lie_ask_" + id.get_slice(":", 0))
		b.pressed.emit()
		await _until("없음")
		await _frames(3)
	t.day = 4  # 세바스의 심부름
	t.minute = 420
	(load("res://scripts/territory/errand_scene.gd") as GDScript).open(s)
	b = await _until("Errand_b")
	_check(b != null and b.text.contains("얻음") and b.text.contains("의심"), "심부름: 얻고 잃는 것이 단추에")
	await _snap("lie_errand")
	b.pressed.emit()
	await _until("없음")
	_check(run.field_flags.get("errand:d4", "") == "b", "시킨 일이 남음")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
