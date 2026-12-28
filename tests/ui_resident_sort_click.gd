extends SceneTree
## 영지민 창 「솜씨」 머리글: 같은 솜씨끼리 묶이는가 (C-340). 9일 아침 테스트 영지에서 진짜 마우스 클릭으로
## 실행: Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/ui_resident_sort_click.gd

var _failures: int = 0
var s: Control


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(60.0).timeout.connect(func() -> void:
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


func _click(control: Control) -> void:
	var pos: Vector2 = control.get_global_rect().get_center()
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame
	await _frames()


## 표에 보이는 순서대로 [솜씨 id ("" = 없음), 별, 이름, 노는 사람인가]
func _shown() -> Array:
	var idle: Array = s.terr.idle_people()
	var list: Array = []
	for row: Node in s.manager.rows.get_children():
		var p: Dictionary = s.terr.book.by_id(int(String(row.name).get_slice("_", 1)))
		var top: String = GateLogic.top_skill(p)
		var stars: int = int(p.skills[top]) if top != "" else 0
		list.append([top if stars > 0 else "", stars, String(p.name), idle.has(p)])
	return list


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.run.territory.guide_on = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(10)
	s = current_scene
	s.report_box.visible = false
	s.hud.close_popup()
	s.day_speed = 0
	var book: ResidentBook = s.terr.book
	var kinds: Array = book.table.skills.keys()
	# 별이 섞이게 하고, 솜씨 있는 사람 하나는 놀게 · 하나는 솜씨 없게
	for i in book.people.size():
		var p: Dictionary = book.people[i]
		var top: String = GateLogic.top_skill(p)
		if top != "":
			p.skills = {top: 1 + i % 3}
	book.people[0].skills = {}
	var idle_p: Dictionary = book.people[-1]
	idle_p.skills = {"farm": 1}
	book.set_job(idle_p, "")
	s.open_residents("")
	await _frames()
	print("[영지민 창 「솜씨」 C-340]")
	for rev: bool in [false, true]:
		await _click(s.manager.find_child("SortHead_skill", true, false))
		var list: Array = _shown()
		print("    " + " / ".join(list.map(func(e: Array) -> String: return "%s%s%s" % [book.table.skills.get(e[0], "—"), "★%d" % e[1] if e[1] > 0 else "", "(노는)" if e[3] else ""])))
		var grouped: bool = list.size() == book.people.size()
		var stars_ok: bool = true
		for i in range(1, list.size()):
			var a: Array = list[i - 1]
			var b: Array = list[i]
			if a[0] == "":
				grouped = grouped and b[0] == ""
			elif b[0] != "":
				grouped = grouped and kinds.find(a[0]) <= kinds.find(b[0])
				if a[0] == b[0]:
					stars_ok = stars_ok and (a[1] <= b[1] if rev else a[1] >= b[1])
		_check(s.manager.sort_key == "skill" and s.manager.sort_rev == rev, "머리글 %s 누름" % ["한 번", "다시"][int(rev)])
		_check(grouped, "같은 솜씨끼리 한 덩어리 (노는 사람도 제 덩어리 안) · 「—」 맨 아래")
		_check(stars_ok, "덩어리 안은 별 %s 순" % ["많은", "적은"][int(rev)])
	await _click(s.manager.find_child("SortHead_name", true, false))
	_check(_shown()[0][3], "이름순에서는 노는 사람이 그대로 맨 위")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
