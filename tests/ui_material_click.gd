extends SceneTree
## 모자란 재료를 누르면 공급처 창 (resources.md 2-4): 건물 업그레이드 · 승급 · 예비 현장 · 가공 · 식당 · 대장간 · 전용 아이템에서 진짜 클릭으로
## 실행: 콘솔 exe --headless --path . --script res://tests/ui_material_click.gd   (화면 찍기: -- shot=폴더, --headless 없이)

var _failures: int = 0
var _shot: String = ""
var s: TerritoryScene
var t: TerritoryLogic


func _initialize() -> void:
	create_timer(90.0, true, false, true).timeout.connect(func() -> void:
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


func _press(node: Control) -> void:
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


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
		await process_frame
	await _frames()


func _box_text() -> String:
	if not ConfirmBox.is_open():
		return "창 없음"
	return " / ".join(ConfirmBox.current.find_children("*", "Label", true, false).map(func(l: Node) -> String: return (l as Label).text))


## 화면 안의 「Mat_재료」를 눌러 창 글에 words가 있는지 보고 Esc로 닫음
func _short(where: String, from: Node, id: String, words: String) -> void:
	var node: Control = from.find_child(id, true, false) as Control
	if node == null or not node is BaseButton:  # 글자 줄 (LinkButton) · 그림 칸 (Button)
		_check(false, "%s: 누를 재료 %s 없음" % [where, id])
		return
	await _press(node)
	_check(_box_text().contains("얻는 곳") and _box_text().contains(words), "%s (%s)" % [where, _box_text()])
	await _snap(where.replace(" ", "_"))
	await _key(KEY_ESCAPE)
	_check(not ConfirmBox.is_open() and is_instance_valid(node), "%s: Esc → 공급처 창만 닫힘" % where)


func _open(uid: int) -> void:
	s.focus_building(uid)
	s.refresh()
	await _frames(4)


func _add(uid: int, id: String, x: int) -> Dictionary:
	var b: Dictionary = {"uid": uid, "id": id, "pos": Vector2i(x, 4), "days_left": 0, "level": 1, "upgrading": false, "assigned": "", "build_min": 0}
	t.buildings.append(b)
	return b


func _empty() -> void:
	for key: String in ["wood", "stone", "plank", "brick", "ore", "steel", "gold", "meat", "fish", "grain", "fruit", "flour"]:
		t.gain(key, -t.available(key))


func _run() -> void:
	root.size = Vector2i(1152, 648)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shot="):
			_shot = arg.trim_prefix("shot=")
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day6.json")
	var run: RunState = gs.run
	t = run.territory
	t.guide_on = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	s = current_scene
	s.report_box.visible = false
	s.hud.close_popup()
	s.day_speed = 0
	t.orders.clear()
	_empty()

	print("[건물 창]")
	var hut: Dictionary = _add(990001, "lumber_yard", 4)
	await _open(int(hut.uid))
	var short: Array = s.side_box.find_children("Mat_*", "LinkButton", true, false)
	_check(not short.is_empty(), "업그레이드에 모자란 재료가 단추 (%d개)" % short.size())
	if not short.is_empty():
		await _short("업그레이드", s.side_box, String(short[0].name), "·")
	var saw: Dictionary = _add(990002, "sawmill", 10)
	await _open(int(saw.uid))
	await _short("가공", s.side_box.find_child("ShortRow", true, false), "Mat_wood", "벌목장")
	var site: Dictionary = {"uid": 990003, "id": "house", "pos": Vector2i(16, 4), "days_left": 1, "assigned": "", "level": 1, "upgrading": false, "cost": {"wood": 4}, "need": {"wood": 4}, "order": 990003, "build_min": 60.0, "work_min": 0.0}
	t.buildings.append(site)
	await _open(990003)
	await _short("예비 현장", s.side_box, "Need_wood", "벌목장")
	var kitchen: Array = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "canteen" and int(b.days_left) == 0)
	await _open(int(kitchen[0].uid) if not kitchen.is_empty() else int(_add(990004, "canteen", 22).uid))
	var row: Node = s.side_box.find_child("ShortRow", true, false)
	_check(row != null, "식당: 모자란 재료 줄")
	if row != null:
		var first: Node = row.find_children("Mat_*", "LinkButton", true, false)[0]
		await _short("식당", row, String(first.name), "·")

	print("[대장간 창]")
	var smithy: Dictionary = SmithyWork.smithy(t)
	if smithy.is_empty():
		smithy = _add(990005, "smithy", 28)
	run.gear_rack.exclusives.clear()
	run.gear_rack.exclusives["h_bram"] = "core"
	TownWindows.open_smithy(s, "gear")
	await _frames(4)
	short = s.smithy_screen.find_children("Mat_*", "Button", true, false)
	_check(not short.is_empty(), "장비 제작: 모자란 재료가 단추 (%d개)" % short.size())
	if not short.is_empty():
		await _short("장비 제작", s.smithy_screen, String(short[0].name), "·")
	_check(is_instance_valid(s.smithy_screen), "대장간 창은 그대로")
	s.smithy_screen.set_tab("exclusive")
	await _frames(3)
	await _short("전용 아이템", s.smithy_screen, "Mat_wood", "벌목장")
	t.items["hide"] = 0
	MaterialLink.ask(t, "hide", 0, 3)
	await _frames(2)
	_check(ConfirmBox.current.yes_button != null and _box_text().contains("늑대") and _box_text().contains("사냥막"), "가죽: 밤과 낮 모두 (%s)" % _box_text())
	await _snap("hide")
	await _press(ConfirmBox.current.yes_button)
	_check(is_instance_valid(s.day_map) and not s.day_map._marks.is_empty(), "[밤 지도에서 보기] → 얻는 칸 %d곳" % (s.day_map._marks.size() if is_instance_valid(s.day_map) else 0))
	await _snap("hide_map")
	await _key(KEY_ESCAPE)
	_check(not is_instance_valid(s.day_map) and is_instance_valid(s.smithy_screen), "Esc → 지도만 닫히고 대장간 창은 그대로")
	s.smithy_screen.closed.emit()
	await _frames(3)

	print("[연구 창 · 승급]")
	t.research.open = true
	t.research.current = ""
	t.logistics.remove("beast_sinew", t.available("beast_sinew"))
	TownWindows.open_research(s)
	await _frames(3)
	s.research_screen.selected = "millstone"
	s.research_screen.rebuild()
	await _frames(2)
	await _press(s.research_screen.find_child("Mat_beast_sinew", true, false) as Control)
	_check(_box_text().contains("짐승 힘줄 0 / ") and _box_text().contains("서쪽 길에서 싸워 이기면") and _box_text().contains("거미"), "연구: 얻는 곳 모두 (%s)" % _box_text())
	await _snap("research")
	await _press(ConfirmBox.current.yes_button)
	_check(is_instance_valid(s.day_map) and not s.day_map._marks.is_empty(), "연구 → 밤 지도")
	await _key(KEY_ESCAPE)
	_check(not is_instance_valid(s.day_map) and is_instance_valid(s.research_screen) and s.research_screen.selected == "millstone", "Esc → 연구 창은 맷돌 그대로")
	await _key(KEY_ESCAPE)
	_check(not is_instance_valid(s.research_screen), "Esc 한 번 더 → 연구 창 닫힘 (키가 돌아옴)")
	for key: String in ["residents", "strong", "gate"]:
		MaterialLink.ask(t, key, 0, 1)
		_check(not _box_text().contains("Mat") and ConfirmBox.current.find_child("MaterialSources", true, false).get_child_count() > 0 and ConfirmBox.current.yes_button == null, "승급 조건 %s" % _box_text())
	ConfirmBox.close_any()
	gs.end_run()
	print("실패 %d" % _failures)
	quit(1 if _failures > 0 else 0)
