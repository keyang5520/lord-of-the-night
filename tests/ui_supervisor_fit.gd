extends "res://tests/ui_new_story_click.gd"
## 감독 목록: 맞는 건물과 별이 오른쪽에 · 감독 카드의 ◎ 와 % (맞는 건물이 따로 적힌 무작위 관리인 · ★5 명인 포함).
## 실행: <콘솔 exe> --headless --path . --script res://tests/ui_supervisor_fit.gd   (화면 찍기: -- shot=폴더, --headless 없이)
## 주의: user://save.json · suspend.json을 새로 만들었다가 지운다.


func _run() -> void:
	create_timer(60.0, true, false, true).timeout.connect(func() -> void: quit(2))
	root.size = Vector2i(1152, 648)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_new_run()
	for s: Dictionary in OpeningQuest.steps():
		gs.run.opening.done.append(String(s.id))
	gs.run.opening.chapter_shown = 5
	gs.run.dawn_pending = false
	var t: TerritoryLogic = gs.run.territory
	t.day = 6
	for id: String in ["cook", "blacksmith"]:
		gs.run.recruited.append(id)
	gs.run.add_supervisor(2, "한스", "canteen")
	gs.run.add_supervisor(1, "", "mill", [], "3일 밤 숲길에서 데려옴")  # 가장 긴 이름
	gs.run.add_supervisor(3, "", "brick_kiln")
	gs.run.add_supervisor(3, "막시밀리안", "brick_kiln")
	gs.run.add_supervisor(5, "명인 요리사", "canteen")
	gs.run.add_supervisor(5, "명인 화덕장", "smelter")
	gs.run.sync_companions_to_territory()
	var ids: Dictionary = {}
	for id: String in t.companions:
		ids[Foremen.companion_name(t, id)] = id
	t.companions["nofit"] = {"star": 2, "fatigue": 0, "level": 1, "name": "떠돌이", "fit": [], "traits": []}
	var canteen: int = _put(t, "canteen", Vector2i(30, 30))
	var kiln: int = _put(t, "brick_kiln", Vector2i(40, 30))
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames_n(30)
	var scene: Control = current_scene
	if is_instance_valid(scene.talk):
		scene.talk.skip_to_end()
		await _frames_n(3)
	if is_instance_valid(scene.talk):
		var alone: Button = _find_button(scene.talk, "혼자 하기")
		if alone != null:
			alone.pressed.emit()
		await _frames_n(3)
	for i in 20:
		if not gs.guide_busy():
			break
		await _close_dialogs(gs)
	t = scene.terr
	_check(Foremen.assign(t, ids["막시밀리안"], kiln), "긴 이름 관리인이 벽돌 가마 감독 중")
	scene.selected_uid = canteen
	scene.refresh()
	await _frames_n(20)
	for i in 20:
		if not gs.guide_busy():
			break
		await _close_dialogs(gs)
	scene.selected_uid = canteen
	scene.refresh()
	await _frames_n(6)
	scene.picker.open(canteen, "supervise")
	await _frames_n(4)
	print("[감독 목록 · 식당]")
	for id: String in t.companions:
		var row: Button = scene.picker.find_child("Sup_" + id, true, false)
		if row != null:
			print("    %s | %s" % [Foremen.companion_name(t, id), _mark(scene, id).text])
	_look(scene, "cook", "◎ 식당 ★★★★", true)
	_look(scene, "blacksmith", "대장간 ★★★★", false)
	_look(scene, ids["한스"], "◎ 식당 ★★", true)
	_look(scene, ids["막시밀리안"], "벽돌 가마 ★★★", false)
	_look(scene, ids["명인 요리사"], "◎ 식당 ★★★★★", true)
	_check(scene.picker.find_child("Sup_" + ids["명인 화덕장"], true, false) == null, "★5는 맞는 건물 목록에만")
	if scene.picker.find_child("Sup_nofit", true, false) != null:
		_look(scene, "nofit", "★★", false)
	var order: Array = scene.picker._rows.get_children().map(func(r: Node) -> bool: return _mark(scene, String(r.name).trim_prefix("Sup_")).text.begins_with("◎"))
	_check(order.count(true) == 3 and order.slice(0, 3) == [true, true, true], "맞는 사람 셋이 맨 앞 (%s)" % [order])
	var box: Rect2 = scene.picker.get_global_rect()
	_check(absf(box.size.x - SeatPicker.SUPERVISE_WIDTH) < 1.5 and Rect2(0, 0, 1152, 648).encloses(box), "목록 폭 340 · 화면 안 (%s)" % box)
	for r: Node in scene.picker._rows.get_children():
		var mark: Label = r.find_child("PickMark", true, false)
		var at: Rect2 = mark.get_global_rect()  # 줄이 많으면 세로로 스크롤되니 가로만 봄
		_check(at.position.x >= box.position.x and at.end.x <= box.end.x and mark.get_combined_minimum_size().x <= mark.size.x + 0.5, "별이 안 잘림 (%s)" % mark.text)
	var mill: String = ids["밀가루 뒤집어쓴 방앗간 견습"]
	var pick_name: Label = scene.picker.find_child("Sup_" + mill, true, false).find_child("PickName", true, false)
	_check(_text_width(pick_name) <= pick_name.size.x + 0.5, "감독 목록: 긴 이름이 안 잘림 (%s)" % pick_name.text)
	await _snap("sup_list")
	scene.picker.hide_list()
	scene.open_people("sup", mill)
	await _frames_n(6)
	for id: String in t.companions:
		var cell: Label = scene.manager.find_child("RowName_" + id, true, false)
		_check(cell != null and _text_width(cell) <= cell.size.x + 0.5, "관리인 표: 이름이 안 잘림 (%s)" % (cell.text if cell != null else id))
	var why: Label = scene.manager.find_child("DetailWhy", true, false)
	_check(why != null and why.text == "온 까닭: 3일 밤 숲길에서 데려옴", "상세에 온 까닭")
	await _snap("sup_table")
	scene.close_selection()
	scene.selected_uid = canteen
	scene.refresh()
	await _frames_n(3)
	var pct: Dictionary = {"한스": "◎ 맞는 건물 +20%", "명인 요리사": "◎ 맞는 건물 +100%"}
	for who: String in pct:
		scene.picker.open(canteen, "supervise")
		await _frames_n(2)
		(scene.picker.find_child("Sup_" + ids[who], true, false) as Button).pressed.emit()
		await _frames_n(4)
		var card: Node = scene.side_box.find_child("SuperviseWho", true, false)
		var bonus: String = (card.get_child(1) as Label).text if card != null else "없음"
		_check(bonus == pct[who], "%s 감독 카드 「%s」" % [who, bonus])
	var scroll: Node = scene.side_box.find_child("SupervisePart", true, false)
	while scroll != null and not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	if scroll != null:
		(scroll as ScrollContainer).ensure_control_visible(scene.side_box.find_child("SuperviseOut", true, false))
	await _frames_n(3)
	await _snap("sup_card")
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _put(t: TerritoryLogic, id: String, pos: Vector2i) -> int:
	t.buildings.append({"uid": t.next_uid, "id": id, "pos": pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false,
		"build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	t.logistics.dirty = true
	return int(t.buildings[-1].uid)


func _text_width(label: Label) -> float:
	return label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x


func _mark(scene: Control, id: String) -> Label:
	return (scene.picker.find_child("Sup_" + id, true, false) as Node).find_child("PickMark", true, false) as Label


func _look(scene: Control, id: String, want: String, gold: bool) -> void:
	var mark: Label = _mark(scene, id)
	_check(mark.text == want and mark.get_theme_color("font_color") == (CozyTheme.WARN if gold else CozyTheme.INK2), "%s 「%s」 %s" % [id, mark.text, "금색" if gold else "회색"])
