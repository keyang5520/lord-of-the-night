extends SceneTree
## 처음 3일 창 (C-020): 오프닝 → ⑲ 갈림길 면접 → 첫 결정 / 감찰 D-n · 장부 / 의심 사건 / ⑳ 감찰. 실제 클릭 (기본 창 1152×648).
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


## 면접 종 (C-220): 카메라를 종으로 옮겨 그림을 실제로 클릭
func _press_bell(scene: Control) -> void:
	scene.focus_bell()
	await process_frame
	await _click(scene.bell_rect().get_center())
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


func _esc() -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = pressed
		root.push_input(e)
		await process_frame


## C-296: 면접 창을 닫고 다른 창을 보다가 다시 열기 · 24시간 뒤 떠남 · 알림
func _close_and_wait(scene: Control) -> void:
	print("[면접 창 닫기 · 24시간 (C-296)]")
	var t: TerritoryLogic = scene.terr
	var box: VBoxContainer = scene.report_box
	scene.day_speed = 0
	t.day_started = true
	t.minute = 240  # 10:00
	t.hour = 4
	scene.minute = float(TerritoryHud.DAY_START + 240)
	t.gate.applicants.clear()
	t.gate.total_today = 0
	for gender: String in ["m", "f"]:
		t.gate.applicants.append(t.gate._make_normal(gender))
	t.gate.total_today = 2
	t.gate._stamp()
	var due: int = t.day * 1440 + 240 + 1440
	_check(t.gate.applicants.size() == 2 and t.gate.applicants.all(func(a: Dictionary) -> bool: return int(a.until) == due), "나그네 둘: 떠나는 때 = 온 때 + 24시간")
	for i in 3:
		await process_frame
	var rings: int = scene.bell.rings
	var name1: String = t.gate.applicants[0].person.name
	var name2: String = t.gate.applicants[1].person.name
	var people: int = t.residents
	await _press_bell(scene)
	var x: Button = box.find_child("GateClose", true, false)
	_check(x != null and _has_text(box, "내일 10:00까지 기다립니다") and x.tooltip_text.contains("내일 10:00까지"), "카드 아래 · [✕] 툴팁에 언제까지 기다리나")
	await _press(x)
	_check(not box.visible and t.gate.applicants.size() == 2 and t.residents == people and scene.bell.rings == rings and scene.prompt.text.contains("2명 기다립니다"), "[✕] → 닫힘 · 아무도 안 정함 · 종은 다시 안 울림 (%s)" % scene.prompt.text)
	scene.day_speed = 1
	var before: float = scene.minute
	for i in 5:
		await process_frame
	_check(scene.minute > before, "닫은 동안 시계는 흐름")
	scene.day_speed = 0
	scene._toggle_people("residents")
	await process_frame
	scene._toggle_people("residents")
	await process_frame
	await _press_bell(scene)
	_check(box.visible and _has_text(box, name1) and _has_text(box, "면접 · 1/2"), "다른 창을 보고 와서 종 → 같은 사람 (%s)" % name1)
	await _press(box.find_child("GateAccept", true, false))
	_check(_has_text(box, name2) and _has_text(box, "면접 · 2/2"), "받기 → 다음 사람 2/2")
	await _esc()
	_check(not box.visible and t.gate.applicants.size() == 1 and t.residents == people + 1 and not paused and root.find_child("PauseMenu", true, false) == null, "한 명 받고 Esc → 한 명만 남음 · 일시정지 메뉴는 안 열림")
	# 저장 · 불러오기
	var saved: Dictionary = JSON.parse_string(JSON.stringify(t.gate.to_dict()))
	t.gate.load_dict(saved)
	_check(int(t.gate.applicants[0].until) == due and typeof(t.gate.applicants[0].until) == TYPE_INT and t.gate.applicants[0].person.name == name2, "저장 · 불러오기: 같은 사람 · 떠나는 때 그대로")
	saved.applicants[0].erase("until")
	t.gate.load_dict(saved)
	_check(int(t.gate.applicants[0].until) == t.gate.clock() + 1440, "옛 저장: 불러온 때부터 24시간")
	t.gate.applicants[0].until = due
	scene.bell.told = 0  # 불러온 화면은 새 종
	for i in 3:
		await process_frame
	_check(scene.bell.rings == rings + 1, "이어 하면 종이 한 번 울림")
	# 다음 날: 나중에 온 사람은 남음
	t.day += 1
	t.minute = 0
	t.hour = 0
	t.gate.open_today()
	t.gate.add_late()
	var late: String = t.gate.applicants[1].person.name
	_check(t.gate.leaving_soon().is_empty(), "06:00: 아직 알림 없음 (4시간 전)")
	t.minute = 60
	scene.refresh()
	for i in 3:
		await process_frame
	rings = scene.bell.rings
	var soon: Dictionary = t.gate.leaving_soon()
	_check(int(soon.get("people", 0)) == 1 and int(soon.until) == due and scene.tabs.urgent_items().any(func(it: Dictionary) -> bool: return String(it.text) == "면접 볼 사람 2명 · 1명이 10:00에 떠납니다"), "3시간 전: 급한 일 줄에 1명이 10:00에 떠남")
	await _press_bell(scene)
	var waits: Array[Node] = box.find_children("GateWait*", "Label", true, false)  # 지워지는 중인 앞 라벨이 있으면 이름 뒤에 숫자가 붙음
	var wait: Label = waits[-1] if not waits.is_empty() else null
	_check(wait != null and wait.text == "오늘 10:00까지 기다립니다" and wait.get_theme_color("font_color") == CozyTheme.ink(CozyTheme.BAD), "알림 때는 붉은 글 「오늘 10:00까지」")
	await _esc()
	_check(scene.bell.rings == rings, "알림 때 종은 안 울림")
	var sus: int = t.suspicion
	t.minute = 230
	_check(t.gate.leave_tick().is_empty() and t.gate.applicants.size() == 2, "23시간 50분: 아직 있음")
	t.minute = 239
	t.hour = 3
	scene.minute = float(TerritoryHud.DAY_START + 240)
	scene._run_hours()
	await process_frame
	_check(t.gate.applicants.size() == 1 and t.gate.applicants[0].person.name == late and scene.event_lines.any(func(l: String) -> bool: return l.contains(BattleTypes.josa(name2, "이", "가") + " 기다리다 떠났습니다.")) and t.suspicion == sus, "24시간: 먼저 온 사람만 떠남 · 사건 기록 한 줄 · 의심 그대로")
	_check(scene.bell.told == 1, "떠나면 종이 센 수도 줄어 다음 사람은 다시 울림")
	await _press_bell(scene)
	_check(_has_text(box, late) and _has_text(box, "면접 · 1/1"), "남은 사람 카드 번호 1/1")
	await _press(box.find_child("GateClose", true, false))
	# 저녁에 온 사람은 다음 날 15:00부터 알림 · 부부 카드 · 떠돌이
	t.gate.applicants.clear()
	t.gate.applicants.append(t.gate._make_normal("m"))
	t.gate.applicants.append(t.gate._make_normal("f"))
	GateLogic.couple_up(t.gate.applicants[0], t.gate.applicants[1])
	t.minute = 840  # 20:00
	t.gate.leave_tick()
	var pair: Dictionary = t.gate.applicants[0]
	var both: Array[String] = []
	for a: Dictionary in t.gate.applicants:
		both.append(BattleTypes.josa(String(a.person.name), "이", "가") + " 기다리다 떠났습니다.")
	t.day += 1
	t.minute = 539
	var early: bool = t.gate.leaving(pair)
	t.minute = 540
	_check(not early and t.gate.leaving(pair) and int(t.gate.leaving_soon().people) == 2, "20:00에 온 사람은 다음 날 15:00부터 알림")
	t.minute = 840
	t.gate.applicants.append(t.gate._make_wanderer(t.book.wanderer_specials()[0]))
	_check(t.gate.leave_tick() == both, "부부도 한 사람에 한 줄 (%s)" % [both])
	t.day += 5
	_check(t.gate.leave_tick().is_empty() and t.gate.applicants.size() == 1, "1일 떠돌이는 안 떠남")
	t.gate.applicants.clear()
	# 영주가 없는 저녁에 떠난 사람도 다음 새벽 사건 기록에
	t.gate.applicants.append(t.gate._make_normal("m"))
	t.gate.applicants[0].until = t.day * 1440 + 900
	var gone: String = BattleTypes.josa(String(t.gate.applicants[0].person.name), "이", "가") + " 기다리다 떠났습니다."
	t.minute = 840
	t.hour = 14
	t.advance_day()
	_check(t.gate.applicants.is_empty() and t.start_day().has(gone), "밤 사냥 중에 떠난 사람 → 새벽 사건 기록")
	scene.minute = float(TerritoryHud.DAY_START)
	t.gate.applicants.clear()
	scene.refresh()
	await process_frame


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true  # 컷씬은 ui_territory_click에서 봄
	gs.start_new_run()
	change_scene_to_file(gs.run_scene())
	for i in 10:
		await process_frame
	var scene: Control = current_scene
	var box: VBoxContainer = scene.report_box
	var t: TerritoryLogic = scene.terr
	t.rules.suspicious_chance = 0.0
	gs.run.field_flags["first_meal_told"] = true  # 서장 첫 식사 안내는 시계 따라 떠서 다른 창을 가림 → 이 테스트에선 안 봄
	t.research.open_cellar(t)  # 2일 「관과 책상」 연출 (C-188)은 여기서 안 봄
	scene.set_pref("todo_open", true)
	scene.refresh()
	await process_frame
	print("[오프닝 → 갈림길 면접]")
	var talk: SebasDialog = scene.talk
	_check(is_instance_valid(talk) and scene.SEBAS_OPENING.size() == 2 and not scene.SEBAS_OPENING.any(func(l: String) -> bool: return l.contains("감찰관")), "1일 오프닝: 세바스 대화창 한두 마디 · 감찰 얘기 없음 (C-150)")
	talk.skip_to_end()
	await process_frame
	_check(not scene.todo_badge.text.contains("감찰") and not _has_text(scene.todo_box, "예비 점검") and not _has_text(scene.todo_box, "감찰 · 영지민"), "할 일 머리에 감찰 D-n 없음 (장부 대화 전, C-150) · 점검표 · 장부 없음 (C-087)")
	_check(_find_button(talk, "안내 받기") != null and _find_button(talk, "혼자 하기") != null, "오프닝: 세바스의 안내를 받을지 (C-027)")
	await _press(_find_button(talk, "혼자 하기"))  # 안내 없이 → 바로 영지 (C-076: 떠돌이는 첫 완공 또는 10:00)
	await process_frame
	_check(not box.visible and t.gate.applicants.is_empty() and t.gate.wanderers_waiting and t.residents == 1, "혼자 하기 → 면접 없이 바로 영지, 갈림길은 아직 비어 있음 (C-076)")
	t.minute = t.rules.wanderers_minute
	scene.minute = float(t.minute)
	for i in 3:
		await process_frame
	var line: Label = root.find_child("SebasText", true, false)
	_check(gs.guide_busy() and line != null and String(line.text).contains("떠돌이가 셋"), "10:00 → 세바스 「갈림길 종이 울렸습니다. 떠돌이가 셋…」 (%s)" % (line.text if line != null else ""))
	for i in 10:
		if not gs.guide_busy():
			break
		await _click(Vector2(576, 560))
		await process_frame
	await process_frame
	_check(not box.visible and scene.bell.rings == 1 and scene.bell.told == 3 and scene.event_lines.any(func(l: String) -> bool: return l.contains("종이 울립니다")), "대화창을 닫아도 면접 창은 안 뜸 · 종이 한 번 울림 (면접 3명, C-220)")
	_check(scene.tabs.urgent_items().any(func(it: Dictionary) -> bool: return it.get("bell", false)), "「가장 급한 일」에 면접 볼 사람 3명")
	var clock: float = scene.minute
	for i in 5:
		await process_frame
	_check(scene.minute > clock and scene.bell.rings == 1, "종이 울려도 시계는 흐름 · 되풀이해 울리지 않음")
	scene.on_cell_clicked(t.map.portal_rect().position, MOUSE_BUTTON_LEFT)
	await process_frame
	_check(not box.visible and ConfirmBox.is_open(), "갈림길을 누르면 면접이 아니라 밤 사냥 확인 창 (C-220)")
	ConfirmBox.close_any()
	await process_frame
	await _press_bell(scene)
	for i in 10:
		if not gs.guide_busy():
			break
		await _click(Vector2(576, 560))
		await process_frame
	var go: Button = box.find_child("WandererGo", true, false)
	_check(box.visible and t.residents == 1 and _has_text(box, "떠돌이 셋") and box.find_children("WandererBack_*", "Button", true, false).size() == 3 and go != null and go.disabled,
		"종을 누르면 갈림길 면접: 영지민은 토빈 1명 · 뒤집힌 카드 3장 · 「함께 영지로」는 아직 잠김 (받기 · 돌려보내기 · 모두 받기 없음)")
	await _esc()
	_check(box.visible and box.find_child("GateClose", true, false) == null, "떠돌이 창엔 [✕]가 없고 Esc로도 안 닫힘 (C-296)")
	var minute: float = scene.minute
	await process_frame
	_check(scene.minute == minute, "면접 창이 떠 있는 동안 시계 멈춤")
	for i in 3:
		var back: Button = box.find_child("WandererBack_%d" % i, true, false)
		await _press(back)
		await create_timer(0.5).timeout  # 뒤집는 연출 (0.16초 × 2)
		_check(box.find_child("WandererBack_%d" % i, true, false) == null and go.disabled == (i < 2), "카드 %d 클릭 → 뒤집혀 얼굴 · 솜씨 · 특성" % (i + 1))
	_check(_has_text(box, "한스") and _has_text(box, "그레타") and _has_text(box, "엘시"), "앞면: 한스 · 그레타 · 엘시")
	await _press(go)
	_check(t.residents == 4 and not t.gate.pending(), "「함께 영지로」 → 셋 다 영지민 (일 없음 · 노숙), 토빈까지 4명 (C-063)")
	_check(not box.visible and not is_instance_valid(scene.talk) and not t.audit.ledger_told and not scene.todo_badge.text.contains("감찰"), "1일: 면접 창이 닫혀도 장부 이야기는 아직 (3일에)")
	_check(not box.visible and not t.gate.pending(), "오늘 면접은 끝")

	print("[3일 12:00 「장부에 오르기」]")
	gs.run.opening.done.append("p_canteen")  # 식당까지 했고 대장간은 아직인 판
	t.day = 3
	t.minute = OpeningFlow.LEDGER_LATEST_MINUTE - 1
	_check(not OpeningFlow.ledger_due(gs.run.opening, t), "3일 11:59: 대장간을 안 놓았으면 아직")
	t.minute = OpeningFlow.LEDGER_LATEST_MINUTE
	scene.minute = float(TerritoryHud.DAY_START + t.minute)
	scene.opening_check()
	await process_frame
	_check(is_instance_valid(scene.talk) and scene.talk.name == "LedgerTalk" and scene.SEBAS_LEDGER.any(func(l: String) -> bool: return l.contains("감찰관")), "3일 12:00: 「장부에 오르기」 대화창 ([혼자 하기]도)")
	if is_instance_valid(scene.talk):
		scene.talk.skip_to_end()
		await _click(Vector2(576, 560))
		await process_frame
	_check(not is_instance_valid(scene.talk) and t.audit.ledger_told and scene.todo_badge.text.contains("감찰 D-4") and scene.tool_mode == scene.Mode.SELECT, "장부 대화 뒤: 할 일 머리 「감찰 D-4」 · 영지로 (%s)" % scene.todo_badge.text)

	gs.run.opening.skipped = true  # 서장 밤에는 축제를 안 물음 → 서장이 끝난 판으로
	t.day = 2
	t.gate.offers = {}
	scene.day_speed = 1
	print("[18:00 광장 축제 (C-068): 오픈 연출 → 세바스 질문 → 열어 준다]")
	t.buildings.append({"uid": t.next_uid, "id": "plaza", "pos": Vector2i(4, 4), "days_left": 0, "assigned": "", "level": 1, "upgrading": false})
	t.next_uid += 1
	t.rules.festival_chance = 1.0
	t.life.wish = {}
	t.life.next_wish = 999999999  # 바람 카드는 위에서 봄
	t.gate.applicants.clear()
	box.visible = false
	t.work_until(t.rules.dusk_minute - 10)
	scene.minute = TerritoryHud.DAY_START + t.rules.dusk_minute + 5
	for i in 3:
		await process_frame
	_check(is_instance_valid(scene._fx) and t.dusk_day == t.day and not scene.day_done, "2일 18:00: 광장이 있으면 축제 오픈 연출 (시계 멈춤)")
	var m_fx: float = scene.minute
	await process_frame
	_check(scene.minute == m_fx, "연출 중 시계 멈춤")
	_check(not scene.departure_shown(), "축제 연출 중엔 이정표 빛 · 「출정 가능 ›」 없음 (C-253)")
	await _click(Vector2(500, 300))  # 클릭 = 건너뛰기
	for i in 3:
		await process_frame
	_check(is_instance_valid(scene.talk) and scene.talk.find_child("FestivalYes", true, false) != null, "세바스 「마을 사람들이 광장에서 축제를 열고 싶어 합니다.」 [열어 준다] / [오늘은 안 된다]")
	_check(not scene.departure_shown(), "축제 질문 중에도 아직 없음 (C-253)")
	if is_instance_valid(scene.talk):
		scene.talk._finish("FestivalYes")
	for i in 3:
		await process_frame
	_check(not scene.departure_shown() and not scene.hud.depart_button.visible, "[열어 준다] 뒤: 횃불 · 이정표 빛 · 「출정 가능 ›」 없음")
	_check(t.life.festival_today() and t.life.evening() and not scene.gate_lit() and not scene.dusk_busy and not box.visible, "열어 준다 → 축제 (모두 광장) · 오늘 밤은 못 나감 · 창 없음")
	PortalSide.show_portal(scene)
	_check(ConfirmBox.is_open() and ConfirmBox.current.find_child("PortalYes", true, false) == null and _has_text(ConfirmBox.current, "오늘 밤은 축제입니다"), "축제 밤에 갈림길 → 까닭 한 줄, [예] 없음")
	ConfirmBox.close_any()
	_check(EveningFlow.can_skip_to_dawn(scene), "축제 밤에도 [새벽까지 ▶▶]")
	t.rules.festival_chance = 0.2
	ConfirmBox.close_any()  # 「출발을 준비할까요?」 (C-306)는 ui_portal_click에서 봄
	scene.day_done = false  # 아래는 날을 바꿔 낮 장면을 이어 봄
	t.life.wish = {}
	t.life.festival_day = -1

	print("[3일 16:00 예비 점검 없음 · 7일 감찰 (C-030 · C-087)]")
	t.day = 3
	t.minute = 600
	scene.minute = TerritoryHud.DAY_START + t.minute
	for i in 3:
		await process_frame
	_check(not (box.visible and _has_text(box, "예비 점검")), "3일 16:00: 루카 창이 안 뜸 (C-087)")
	t.day = 4
	t.audit.envoy_choice = "polite"  # C-136: 4일 남작의 사자는 따로 확인 (이 테스트는 감찰 장부)
	scene.refresh()
	await process_frame
	_check(scene.todo_badge.text == "감찰 D-3" and scene.find_child("TaxButton", true, false) == null, "4일: 할 일 머리 「감찰 D-3」 (%s) · 세금 납부는 없음" % scene.todo_badge.text)
	print("[C-136 남작의 사자 · 에버른 가 공부]")
	t.audit.envoy_choice = ""
	for i in 3:
		await process_frame
	_check(is_instance_valid(scene.map_scene), "4일: 남작의 사자 (지도 위 연출, 자세한 것은 ui_envoy_click)")
	if is_instance_valid(scene.map_scene):
		scene.map_scene.skip()
		for i in 60:
			await process_frame
	_check(t.audit.envoy_choice == "polite", "사자가 다녀감")
	_check(scene.find_child("StudyTodo", true, false) == null, "4일: 식탁 연습은 아직 없음 (감찰 전날에)")
	var tight: bool = scene.hud.dusk_button.visible or scene.hud.dawn_button.visible or scene.hud.depart_button.visible  # 넘기기 단추가 보이면 날짜만
	_check(t.audit.place_name() == "잿불 마을" and scene.hud._day_label.text == ("4일" if tight else "4일 · 잿불 마을"), "영지 이름 「잿불 마을」 · 시계 칸은 %s (%s)" % ["단추가 있어 날짜만" if tight else "날짜와 이름", scene.hud._day_label.text])
	print("[C-138 우물 옆 기침]")
	scene.first_ui.show_cough()
	await process_frame
	_check(box.visible and _has_text(box, "우물 옆 기침") and box.find_child("Cough_clinic", true, false) != null, "기침 창 (고르기 셋)")
	await _press(box.find_child("Cough_clinic", true, false))
	await process_frame
	_check(not box.visible and t.reasons.cough == "clinic" and scene.tabs.active == "build" and scene.tabs.chip == "welfare", "치료소를 서두른다 → 건설 창 복지")
	scene.tabs.toggle("")
	scene.tabs.toggle("")

	print("[낮에 온 사람]")
	_check(not t.gate.pending(), "4일 아침: 아무도 안 옴 (동료 날이 아니면)")
	var rung: int = scene.bell.rings
	t.gate.applicants.append(t.gate._make_normal("m"))
	t.gate.total_today = 1
	t.gate._stamp()
	for i in 3:
		await process_frame
	_check(not box.visible and scene.bell.rings == rung + 1, "사람이 오면 창 없이 종만 울림 (C-220)")
	await _press_bell(scene)
	_check(box.visible and _has_text(box, "갈림길 면접 · 1/1"), "종을 누름 → 면접 창 (1명)")
	await _press(_find_button(box, "받기"))
	_check(_has_text(box, "오늘 1명을 받았습니다"), "받기 → 오늘 1명")
	await _press(_find_button(box, "영지로"))
	_check(not box.visible, "「영지로」 → 창 닫힘 (알현으로 안 넘어감)")
	await _press_bell(scene)
	_check(not box.visible and scene.prompt.text.contains("면접 볼 사람이 없습니다"), "아무도 없을 때 종 → 창 없이 안내 한 줄")
	t.gate.applicants.append(t.gate._make_normal("m"))
	var next_day: int = t.day + 1
	t.day = next_day
	t.gate.open_today()
	_check(t.gate.waiting() == 1 and t.gate.total_today >= 1, "종을 안 누르고 날이 바뀌어도 아직 기다림 (C-220 · C-296: 온 때부터 24시간)")
	await _close_and_wait(scene)
	var bell_cell: Vector2i = t.map.bell_rect().position
	_check(t.place_block_reason("hovel", bell_cell) == TerritoryLogic.BELL_SPOT and not t.place("hovel", bell_cell), "종 자리엔 건물을 못 지음")
	_check(not ClearWork.can_road(t, bell_cell) and t.map.portal_rect().intersection(t.map.bell_rect()).size == Vector2i.ZERO, "종 자리엔 도로를 못 깖 · 갈림길 칸과 안 겹침")
	# C-247: 종은 갈림길에서 (4, −1), 이정표와 가로로 같은 선 · 단계마다 갈림길 칸과 안 겹침
	var stages_ok: bool = not t.map.crossroads.is_empty()
	for i in t.map.crossroads.size():
		var cross: Rect2i = t.map.crossroads[i]
		var bell := Rect2i(cross.position + TerritoryMapData.BELL_AT, Vector2i(2, 2))
		stages_ok = stages_ok and TerritoryMapData.BELL_AT == Vector2i(4, -1) and cross.intersection(bell).size == Vector2i.ZERO
	_check(stages_ok and t.map.bell_rect().position == t.map.crossroad_at(t.map.open_stage).position + Vector2i(4, -1), "종 = 갈림길에서 (4, −1), 1 · 2 · 3단계 모두 갈림길 칸과 안 겹침 (C-247, 종 %s)" % t.map.bell_rect())
	var sign_cell: Vector2i = t.map.crossroad_at(t.map.open_stage).position + Vector2i(-1, -1)
	_check(t.map.sign_rect().has_point(sign_cell) and not t.map.portal_rect().has_point(sign_cell) and t.building_at(sign_cell).is_empty(), "이정표 판자 칸 %s은 갈림길 칸 밖" % sign_cell)
	ConfirmBox.close_any()
	await process_frame
	scene.on_cell_clicked(t.map.portal_rect().position, MOUSE_BUTTON_LEFT)
	await process_frame
	var by_cross: String = ConfirmBox.current.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)[0] if ConfirmBox.is_open() else ""
	ConfirmBox.close_any()
	await process_frame
	scene.on_cell_clicked(sign_cell, MOUSE_BUTTON_LEFT)
	await process_frame
	var by_sign: String = ConfirmBox.current.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)[0] if ConfirmBox.is_open() else ""
	ConfirmBox.close_any()
	_check(by_cross != "" and by_sign == by_cross, "이정표 판자를 누르면 갈림길을 누른 것과 같은 창 (%s / %s)" % [by_cross.left(20), by_sign.left(20)])
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
