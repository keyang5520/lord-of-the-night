extends SceneTree
## 금화 장부 화면 (C-186): 테스트 영지 6일 아침 → 결산 창 (줄 · 툴팁 · 웃돈 · Enter) → 모자라면 [외상] [피의 압박] → 07:00 태업 창 ·
## 징세소 세율 칩 · 선술집 구인 공고 · 금색 띠 계약 카드 · 품삯 요청 · 떠나보내기. 실제 클릭 · 키 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_ledger_click.gd   (-- --shot=폴더 : 창을 띄워 돌리면 화면도 저장)

var _failures: int = 0
var _scene: Control
var _shot_dir: String = ""


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_dir = arg.trim_prefix("--shot=")
	create_timer(40.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (40초)")
		quit(2))
	_run.call_deferred()


func _check(cond: bool, label: String) -> void:
	print("  %s %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(id: String) -> void:
	await _frames(3)
	if _shot_dir != "":
		root.get_texture().get_image().save_png("%s/%s.png" % [_shot_dir, id])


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


func _key(code: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = pressed
		root.push_input(e)
		await process_frame


func _find(id: String) -> Control:
	return _scene.find_child(id, true, false) as Control


## 처음 한 번 뜨는 세바스 말 (새 건물 · 의심 …)을 닫음
func _quiet() -> void:
	for i in 5:
		if is_instance_valid(_scene._talk):
			_scene._talk.get_parent().queue_free()
			_scene._talk = null
		await _frames(2)


## 이름으로 찾아 실제로 클릭. 화면 밖이면 실패
func _press(id: String) -> void:
	await _quiet()
	var node: Control = _find(id)
	if node == null or not node.is_visible_in_tree():
		_check(false, "버튼이 있음: " + id)
		return
	var parent: Node = node.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			(parent as ScrollContainer).ensure_control_visible(node)
			await _frames(3)
		parent = parent.get_parent()
	var rect: Rect2 = node.get_global_rect()
	_check(Rect2(0, 0, 1152, 648).encloses(rect), "%s가 화면 안 (%s)" % [id, rect])
	await _click(rect.get_center())
	await _frames(3)


func _amount(id: String) -> String:
	var row: Control = _find(id)
	return (row.find_child("Amount", true, false) as Label).text if row != null else "(없음)"


## 새벽부터 다시: 결산 창을 띄움
func _ledger() -> void:
	_scene._t.wages.pending = true
	_scene._after_dawn_report()
	await _frames(3)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_test_run("res://data/run/test_mid_day6.json")
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	_scene = current_scene
	var t: TerritoryLogic = _scene._t
	var w: WageLedger = t.wages
	t.gate.applicants.clear()  # 무작위 아침 면접 · 알현은 비우고 봄
	t.castle.make_petitions().clear()
	t.rules.gate_visit_chance = 0.0  # 07:00 나그네가 태업 창 앞에 끼지 않게
	print("[테스트 영지 6일 아침 → 결산 창]")
	_check(_scene._report_box.visible and _find("LedgerPage") != null, "켜자마자 결산 창")
	_check(_amount("RowTax") == "+26" and _amount("RowSale") == "+20" and _amount("RowIncome") == "+58" and _amount("RowSpent") == "-30", "어제 들어온 돈 · 쓴 돈 줄 (%s · %s · %s · %s)" % [_amount("RowTax"), _amount("RowSale"), _amount("RowIncome"), _amount("RowSpent")])
	_check(_amount("RowWages") == "-8" and _amount("RowSups") == "-6" and _amount("RowUpkeep") == "-6" and _amount("RowOut") == "-20" and _amount("RowNet") == "+38", "오늘 나갈 돈 8 · 6 · 6 = 20 · 수지 +38 (%s · %s)" % [_amount("RowOut"), _amount("RowNet")])
	_check(_find("RowUpkeep").tooltip_text.contains("제련소") and (_find("LedgerSebas") as Label).text.contains("아가씨") and _find("RowDebt") == null, "줄에 마우스: 내역 · 세바스 대사 「아가씨」 · 빚 줄 없음")
	var box: Rect2 = _scene._report_box.get_global_rect()
	_check(Rect2(0, 0, 1152, 648).encloses(box), "창이 화면 안 (%s)" % box)
	await _shot("ledger")
	var minute: int = t.minute
	await _frames(20)
	_check(t.minute == minute, "결산 창이 떠 있는 동안 시계 멈춤")
	var gold: int = t.gold
	await _press("LedgerBonus")
	_check(_amount("RowBonus") == "-7" and _amount("RowOut") == "-27", "웃돈 +50%% 체크 → 나갈 돈 27 (%s)" % _amount("RowOut"))
	await _key(KEY_ENTER)
	await _frames(3)
	_check(t.gold == gold - 27 and not w.pending, "Enter = 하루 시작 → 금화 −27 (%d → %d)" % [gold, t.gold])
	_scene._report_box.visible = false
	print("[금고가 모자람 → 외상]")
	t.gold = 1
	await _ledger()
	_check(_find("LedgerGo") == null and _find("LedgerDebt") != null and _find("LedgerSqueeze") != null, "버튼이 [외상] [피의 압박] 둘")
	await _shot("ledger_short")
	await _key(KEY_ENTER)
	await _frames(3)
	_check(w.pending and _scene._report_box.visible, "고르는 창에선 Enter가 안 먹음")
	await _press("LedgerDebt")
	_check(not w.pending and w.total_debt() > 0, "외상 → 빚 %d" % w.total_debt())
	_scene._report_box.visible = false
	print("[2일째 07:00 → 태업 창]")
	for p in w.paid_people():
		if int(p.debt) > 0:
			p.debt_since = t.day - 2
	t.minute = 60
	_check(w.strike_check() != "", "태업이 일어남")
	await _quiet()
	for i in 5:  # 07:00에 다른 사건 창이 먼저 뜨면 닫음 (태업 창은 그다음 차례)
		if _scene._report_box.visible and _find("StrikeRest") == null:
			print("  · 먼저 뜬 창: ", (_scene._report_box.get_child(0) as Label).text)
			t.gate.applicants.clear()
			_scene._report_box.visible = false
		await _quiet()
	_check(_scene._report_box.visible and _find("StrikeRest") != null and (_find("StrikePay") as Button).disabled, "태업 창 · 금고가 모자라 「다 준다」는 회색")
	await _shot("strike")
	var scale: int = t.rule_scale
	await _press("StrikeRest")
	_check(t.rule_scale > scale and not w.strike_due() and not _scene._report_box.visible, "하루 쉬게 한다 → 저울 오름 · 창 닫힘")
	await _shot("plaza")
	print("[징세소 세율]")
	t.gold = 200
	var office: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "tax_office")[0]
	_scene._selected_uid = int(office.uid)
	_scene._refresh()
	await _frames(3)
	_check(_find("Tax_heavy") != null and _find("Tax_heavy").tooltip_text.contains("하루 약 +"), "세율 칩 · 툴팁 (%s)" % (_find("Tax_heavy").tooltip_text if _find("Tax_heavy") != null else "없음"))
	await _shot("tax")
	await _press("Tax_heavy")
	_check(w.rate == "heavy" and (_find("Tax_heavy") as Button).disabled, "[무겁게] 누름")
	print("[선술집 구인 공고 → 금색 띠 카드]")
	t.buildings.append({"uid": t.next_uid, "id": "tavern", "pos": office.pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	var tavern: Dictionary = t.buildings[-1]
	for p in t.book.people:
		if not bool(p.get("paid", false)) and int(p.get("work", 0)) == 0:
			t.book.seat(p, int(tavern.uid))
			break
	_scene._selected_uid = int(tavern.uid)
	_scene._refresh()
	await _shot("tavern")
	if t.is_on(tavern):
		await _press("NoticePost")
		_check(t.gold == 190 and t.gate.notice_at > 0, "공고 → 금화 −10")
	else:
		_check((_find("NoticePost") as Button).disabled, "주인장이 없으면 공고 회색")
	t.gate.applicants.assign([t.gate._make_skilled("smith")])
	_scene._first_ui.show_gate(func() -> void: pass)
	await _frames(3)
	_check(_find("FeeStrip") != null and (_find("GateHire") as Button).text == "계약 (금화 30)", "금색 띠 · [계약 (금화 30)]")
	await _shot("gate")
	gold = t.gold
	var people: int = t.book.people.size()
	await _press("GateHire")
	_check(t.gold == gold - 30 and t.book.people.size() == people + 1 and bool(t.book.people[-1].paid), "계약 → 금화 −30 · 유급 영지민")
	_scene._report_box.visible = false
	print("[품삯 요청 · 떠나보내기]")
	var p: Dictionary = t.book.people[5]
	t.castle.petitions_day = t.day
	t.castle.petitions.assign([{"petition": "raise", "resident": p.id}])
	_scene._show_audience()
	await _frames(3)
	_check(_find("Petition_a") != null and _find("Petition_b") != null and _find("Petition_skip") == null, "품삯 요청: 들어준다 · 거절한다 둘")
	await _shot("raise")
	await _press("Petition_a")
	_check(bool(p.paid), "들어준다 → 유급")
	_scene._report_box.visible = false
	_scene._select_person("p:%d" % int(p.id))
	await _frames(4)
	_check(_find("PaidMark") != null and _find("SendAway") != null, "상태창: 💰 · [떠나보내기]")
	await _shot("resident")
	people = t.book.people.size()
	await _press("SendAway")
	_check(ConfirmBox.is_open(), "확인 창")
	await _shot("dismiss")
	await _click(ConfirmBox.current.yes_button.get_global_rect().get_center())
	await _frames(4)
	_check(t.book.people.size() == people - 1 and t.book.by_id(int(p.id)).is_empty(), "예 → 그 사람만 떠남")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
