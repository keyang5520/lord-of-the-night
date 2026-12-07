extends SceneTree
## 처음 3일 창 (C-020): 오프닝 → ⑲ 성문 면접 → 첫 결정 / 감찰 체크리스트 / 의심 사건 / ⑳ 감찰. 실제 클릭 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_gate_click.gd
## 주의: user://save.json을 새로 만든다 (새 게임).

var _failures: int = 0


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (90초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _click(pos: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	root.push_input(move)
	await process_frame
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = pos
		e.global_position = pos
		root.push_input(e)
		await process_frame


func _press(button: Button) -> void:
	await process_frame
	await _click(button.global_position + button.size / 2.0)
	await process_frame


func _find_button(parent: Node, prefix: String) -> Button:
	for child in parent.get_children():
		if child is Button and not child.is_queued_for_deletion() and (child as Button).text.begins_with(prefix):
			return child
		var found: Button = _find_button(child, prefix)
		if found != null:
			return found
	return null


func _has_text(parent: Node, part: String) -> bool:
	for child in parent.get_children():
		if child.is_queued_for_deletion():
			continue
		if (child is Label and (child as Label).text.contains(part)) or (child is Button and (child as Button).text.contains(part)):
			return true
		if _has_text(child, part):
			return true
	return false


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var box: VBoxContainer = scene._report_box
	var t: TerritoryLogic = scene._t
	t.rules.suspicious_chance = 0.0
	scene._set_pref("todo_open", true)
	scene._refresh()
	await process_frame
	print("[오프닝 → 성문 면접]")
	_check(box.visible and _has_text(box, "감찰관"), "1일 오프닝: 감찰 소식")
	_check(_has_text(scene._todo_box, "제국 감찰 D-2") and _has_text(scene._todo_box, "사람이 사는 영지"), "할 일 칸 맨 위에 감찰 체크리스트 (D-2 · 6칸)")
	_check(_find_button(box, "예 — 안내") != null and _find_button(box, "아니요") != null, "오프닝: 세바스의 안내를 받을지 (C-027)")
	await _press(_find_button(box, "아니요"))  # 안내 없이 → 성문 면접
	_check(box.visible and _has_text(box, "성문 면접 · 1/4") and _find_button(box, "받기") != null, "면접 창: 1/4, 받기 · 돌려보내기")
	var minute: float = scene._minute
	await process_frame
	_check(scene._minute == minute, "면접 창이 떠 있는 동안 시계 멈춤")
	await _press(_find_button(box, "받기"))
	_check(t.residents == 6 and _has_text(box, "2/4"), "받기 → 영지민 6명 (시작 5, C-022), 다음 지원자 2/4")
	await _press(_find_button(box, "돌려보내기"))
	_check(t.residents == 6 and _has_text(box, "3/4"), "돌려보내기 → 그대로, 3/4")
	await _press(_find_button(box, "나머지 돌려보내기"))
	_check(_has_text(box, "오늘 1명을 받았습니다"), "다 끝남: 오늘 1명")
	await _press(_find_button(box, "영지로"))
	_check(box.visible and _find_button(box, "텃밭") != null, "1일: 면접 다음 첫 결정 (텃밭 / 벌목장 / 낚시터)")
	await _press(_find_button(box, "먼저 둘러본다"))
	_check(not box.visible and not t.gate.pending(), "창이 닫히고 오늘 면접은 끝")

	print("[의심 사건]")
	t.day = 2
	t.secret.event = {"id": "window", "minute": t.minute, "person": 0, "done": false}
	t.secret.event_day = 2
	t.suspicion = 0
	scene._speed = 1
	for i in 3:
		await process_frame
	_check(box.visible and _has_text(box, "창백한 얼굴"), "시각이 되면 낮 사건 창 (창문의 그림자)")
	await _press(_find_button(box, "세바스에게 맡긴다"))
	_check(t.suspicion == 5 and not box.visible, "세바스에게 맡긴다 → 의심 +5, 창 닫힘")

	print("[제국 감찰]")
	t.day = 3
	t.minute = t.rules.inspection_minute
	scene._minute = TerritoryHud.DAY_START + t.minute
	for i in 3:
		await process_frame
	_check(box.visible and _has_text(box, "오토 서기관"), "3일 18:00: 감찰관 도착 창")
	await _press(_find_button(box, "맞이한다"))
	for i in 3:
		_check(_has_text(box, "질문 %d/3" % (i + 1)), "질문 %d/3" % (i + 1))
		var answer: Button = null
		for child in box.get_children():
			if child is Button and not child.is_queued_for_deletion():
				answer = child
		await _press(answer)
	_check(_has_text(box, "감찰 결과") and not t.secret.inspection.is_empty(), "결과 창: 체크리스트 6줄")
	if bool(t.secret.inspection.passed):
		await _press(_find_button(box, "이 이름으로"))
		_check(t.secret.estate_name != "", "통과 → 영지 이름")
	else:
		var blood: int = t.blood
		await _press(_find_button(box, "예"))
		_check(t.secret.inspection.dine == "yes" and t.blood > blood, "실패 → 저녁 식사 예: 피 +20")
	_check(_has_text(box, "손님도 가셨으니"), "세바스: 손님도 가셨으니 …")
	await _press(_find_button(box, "닫기"))
	_check(not box.visible and not _has_text(scene._todo_box, "제국 감찰"), "창 닫힘 · 체크리스트 사라짐")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
