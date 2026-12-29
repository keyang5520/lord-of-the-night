extends SceneTree
## 짓기 취소의 말과 공사 줄 (건물 창 · 확인 창 · 건축소): 짓는 중 = 「취소」, 다 지은 건물 = 「철거」, 공사 줄 단추는 [맨 위로] 하나
## 실행: 콘솔 exe --headless --path . --script res://tests/ui_build_words_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)

var _failures: int = 0
var _shot: String = ""
var s: TerritoryScene
var t: TerritoryLogic


func _initialize() -> void:
	create_timer(60.0, true, false, true).timeout.connect(func() -> void:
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


func _snap(id: String) -> void:
	if _shot != "":
		await _frames()
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot, id])


## 진짜 마우스 클릭 (굴리는 칸 안이면 보이는 자리로 먼저)
func _press(node: Control) -> void:
	if node == null:
		_check(false, "누를 것이 없음")
		return
	var box: Node = node.get_parent()
	while box != null and not box is ScrollContainer:
		box = box.get_parent()
	if box != null:
		(box as ScrollContainer).ensure_control_visible(node)
		await _frames(2)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = node.get_global_rect().get_center()
		e.global_position = e.position
		root.push_input(e)
		await process_frame
	await _frames()


func _box_text() -> String:
	if not ConfirmBox.is_open():
		return ""
	return " / ".join(ConfirmBox.current.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text))


func _open(uid: int) -> void:
	s.focus_building(uid)
	s.refresh()
	await _frames(4)


func _site(uid: int, x: int, need: Dictionary) -> Dictionary:
	return {"uid": uid, "id": "house", "pos": Vector2i(x, 4), "days_left": 1, "assigned": "", "level": 1, "upgrading": false, "cost": {"wood": 4},
		"need": need, "order": uid, "build_min": 60.0, "work_min": 0.0}


func _run() -> void:
	root.size = Vector2i(1152, 648)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	t = gs.run.territory
	t.guide_on = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	s = current_scene
	s.report_box.visible = false
	s.hud.close_popup()
	s.day_speed = 0

	print("[짓는 중 = 취소]")
	var site: Dictionary = _site(990001, 4, {})
	t.buildings.append(site)
	await _open(990001)
	var button: Button = s.find_child("DemolishButton", true, false)
	_check(button != null and button.text == "취소", "건물 창 단추 「취소」 (%s)" % (button.text if button != null else "없음"))
	await _press(button)
	_check(_box_text().contains("공사를 취소하시겠습니까") and _box_text().contains("나무 4") and not _box_text().contains("철거"), "확인 창 (%s)" % _box_text())
	await _snap("cancel_ask")
	var wood: int = t.available("wood")
	await _press(ConfirmBox.current.yes_button)
	_check(t.by_uid(990001).is_empty() and t.available("wood") == wood + 4, "[예] → 현장이 없어지고 낸 나무 4가 돌아옴 (%d → %d)" % [wood, t.available("wood")])
	_check(s.prompt.text.contains("공사 취소") and not s.prompt.text.contains("철거"), "소식 글 (%s)" % s.prompt.text)
	site = _site(990002, 4, {"wood": 4})
	t.buildings.append(site)
	s.ask_demolish(site)
	_check(_box_text().contains("아직 낸 비용이 없어"), "재료를 기다리는 현장 (%s)" % _box_text())
	ConfirmBox.close_any()
	t.buildings.erase(site)

	print("[다 지은 건물 = 철거]")
	var done: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "house" and int(b.days_left) == 0)[0]
	await _open(int(done.uid))
	button = s.find_child("DemolishButton", true, false)
	_check(button != null and button.text == "철거", "건물 창 단추 「철거」")
	await _press(button)
	_check(_box_text().contains("철거하시겠습니까") and not _box_text().contains("취소"), "확인 창 (%s)" % _box_text())
	ConfirmBox.close_any()

	print("[올리는 중 = 업그레이드만 취소]")
	done.upgrading = true
	done.cost = {"wood": 5}
	done.build_min = 60.0
	await _open(int(done.uid))
	button = s.find_child("CancelUpgradeButton", true, false)
	_check(button != null and s.find_child("UpgradeButton", true, false) == null, "업그레이드 자리에 [업그레이드 취소]")
	await _snap("cancel_upgrade_panel")
	wood = t.available("wood")
	await _press(button)
	_check(_box_text().contains("업그레이드를 취소하시겠습니까") and _box_text().contains("그대로 남습니다") and _box_text().contains("나무 5"), "확인 창 (%s)" % _box_text())
	await _snap("cancel_upgrade")
	await _press(ConfirmBox.current.yes_button)
	_check(t.by_uid(int(done.uid)) == done and not done.upgrading and t.available("wood") == wood + 5, "[예] → 건물은 남고 나무 5가 돌아옴")

	print("[공사 줄: 맨 위로]")
	var yard: Array = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "carpenter")
	var yard_uid: int = int(yard[0].uid) if not yard.is_empty() else 990010
	if yard.is_empty():
		t.buildings.append({"uid": yard_uid, "id": "carpenter", "pos": Vector2i(8, 4), "days_left": 0, "level": 1, "upgrading": false, "assigned": "", "build_min": 0})
	for i in 3:
		t.buildings.append(_site(990020 + i, 4 + i * 3, {}))
	await _open(yard_uid)
	var rows: Array[Node] = s.side_box.find_child("WorkQueue", true, false).get_children()
	_check(rows.size() >= 3 and rows[0].find_child("First", true, false) == null, "맨 윗줄에는 단추가 없음 (줄 %d개)" % rows.size())
	var texts: Array = s.side_box.find_child("WorkQueue", true, false).find_children("*", "Button", true, false).map(func(b: Node) -> String: return (b as Button).text)
	_check(not texts.has("▲") and not texts.has("▼") and texts.has("맨 위로"), "한 칸씩 옮기는 ▲▼는 없음")
	s.select_scroll.ensure_control_visible(rows.back())
	await _snap("queue")
	var last: Dictionary = t.work_queue().back()
	await _press(rows.back().find_child("First", true, false))
	_check(ClearWork.work_key(t.work_queue()[0]) == ClearWork.work_key(last), "[맨 위로] 한 번 → 마지막 일이 첫 줄로")
	done.upgrading = true
	done.cost = {}
	done.build_min = 60.0
	s.refresh()
	await _frames()
	var crosses: Array = s.side_box.find_child("WorkQueue", true, false).find_children("Cancel", "Button", true, false).filter(func(x: Button) -> bool: return x.tooltip_text.begins_with("업그레이드 취소"))
	_check(crosses.size() == 1, "공사 줄 ✕ 툴팁도 업그레이드 취소")
	if crosses.size() == 1:
		await _press(crosses[0])
		await _press(ConfirmBox.current.yes_button)
		_check(t.by_uid(int(done.uid)) == done and not done.upgrading, "공사 줄 ✕ → 건물은 그대로")
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
