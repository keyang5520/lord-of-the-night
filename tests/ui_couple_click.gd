extends "res://tests/ui_territory_click.gd"
## 면접에 온 부부를 한 명씩: 1/2 → 2/2, 짝 줄, [돌려보내기] 옆 값 (기본 창 1152×648)
## 실행: Godot_v4.8-stable_win64_console.exe --headless --path . --script res://tests/ui_couple_click.gd


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_test_run("res://data/run/test_mid_day9.json")
	gs.run.territory.guide_on = false
	change_scene_to_file(gs.TERRITORY_SCENE)
	for i in 10:
		await process_frame
	var s: Control = current_scene
	var t: TerritoryLogic = s.terr
	var gate: GateLogic = t.gate
	s.day_speed = 0
	s.report_box.visible = false
	s.hud.close_popup()
	gate.open_today()
	gate.applicants.assign([gate._make_normal("m"), gate._make_normal("f")])
	GateLogic.couple_up(gate.applicants[0], gate.applicants[1])
	gate.total_today = 2
	gate._stamp()
	var one: String = gate.applicants[0].person.name
	var two: String = gate.applicants[1].person.name
	var people: int = t.book.people.size()
	s.report_box.visible = true
	s.first_ui.show_gate(func() -> void: pass)
	await _wait()
	var box: Control = s.report_box
	_check(_texts(box).has("갈림길 면접 · 1/2") and _texts(box).has("♥ %s 부부" % BattleTypes.josa(two, "과", "와")), "첫 카드 1/2 · 짝 줄 (%s)" % [_texts(box)])
	_check(box.find_child("GateRejectPrice", true, false) == null, "첫 카드엔 값이 없음")
	(box.find_child("GateAccept", true, false) as Button).pressed.emit()
	await _wait()
	_check(t.book.people.size() == people + 1 and _texts(box).has("갈림길 면접 · 2/2") and _texts(box).has("♥ %s 부부" % BattleTypes.josa(one, "과", "와")), "받으면 한 명만 늘고 둘째 카드 2/2")
	var price: Label = box.find_child("GateRejectPrice", true, false)
	_check(price != null and price.text == "%s 기분 −30 (10일)" % one and price.size.x > 60 and Rect2(0, 0, 1152, 648).encloses(price.get_global_rect()), "[돌려보내기] 옆 값이 화면 안에 한 줄")
	(box.find_child("GateReject", true, false) as Button).pressed.emit()
	await _wait()
	var who: Dictionary = t.book.people[-1]
	_check(t.book.mood_reasons(who).any(func(r: Dictionary) -> bool: return String(r.text).begins_with("짝과 헤어짐") and int(r.value) == -30), "상태창 기분에 「짝과 헤어짐 −30」")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)


func _wait() -> void:
	for i in 4:
		await process_frame


func _texts(box: Node) -> Array:
	return box.find_children("*", "Label", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).map(func(n: Label) -> String: return n.text)
