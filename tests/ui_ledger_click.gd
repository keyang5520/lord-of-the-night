extends SceneTree
## 금화 장부 화면 (C-186): 테스트 영지 6일 아침 → 결산 창 (줄 · 툴팁 · 자세히 · Enter) → 모자라면 [외상] [피의 압박] → 07:00 태업 창 ·
## 징세소 세율 칩 · 선술집 구인 공고 · 금색 띠 계약 카드 · 일터가 없어도 같은 품삯 · 떠나보내기. 실제 클릭 · 키 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_ledger_click.gd   (-- --shot=폴더 : 창을 띄워 돌리면 화면도 저장)

var _failures: int = 0
var _scene: Control
var _shot_dir: String = ""


func _initialize() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 3600.0)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_dir = arg.trim_prefix("--shot=")
	create_timer(90.0).timeout.connect(func() -> void:
		print("FAIL 시간 초과 (90초)")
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
		if is_instance_valid(_scene.talk):
			_scene.talk.get_parent().queue_free()
			_scene.talk = null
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
	_scene.terr.wages.pending = true
	EveningFlow.after_dawn(_scene)
	await _frames(3)


## 사냥에서 돌아온 새벽 (C-203): 세바스의 보고 창 없이 바로 결산 창, 왼쪽 챙길 일 카드 · 바로가기
func _dawn_news() -> void:
	print("[사냥 뒤 새벽 → 결산 창만]")
	var run: RunState = _scene.the_run
	var before: int = _scene.event_lines.size()
	var map: NightMapData = load(RunState.FRONTIER_MAP)
	var siege: String = map.sites_by_role("base", "south")[0]
	var place: String = String(map.site(siege).name)
	run.last_night = {"rested": false, "gained": {"gold": 12}, "dawn_loss": false, "prisoners": [], "joined": [],
		"notes": ["여행자가 노래를 흥얼거렸습니다.", "세바스: 수도원 군대가 %s 쪽으로 모이고 있습니다. **오늘 밤** 거점이 포위됩니다. 거기서 출전하면 막을 수 있습니다." % place],
		"night_work": ["의심 42 → 47 (소문) · 성장 +3 · 나그네 +8 · 하루 −6", "공포 −5 → −3 (보통) · 하루 +2", "⚠ 그레타가 짐을 싸고 있습니다. 이대로면 내일 떠납니다. (기분 10가 2일째)",
			"세바스: 순이 ★★ 궁수 (구출) 동료가 되었습니다.", "잘 곳이 없어 3명이 바닥에서 잤습니다. (기분 -3 · 피로가 덜 풀림)"]}
	run.dawn_pending = true
	run.baron_front.siege = {"day": run.next_night_day(), "site": siege}
	run.field_flags["base_open:" + siege] = true
	if NightMapLogic.new(map, null, 6).village_id(siege) != "":
		run.field_flags["occupied:" + NightMapLogic.new(map, null, 6).village_id(siege)] = true
	var greta: Dictionary = _scene.terr.book.people.filter(func(q: Dictionary) -> bool: return q.name == "그레타")[0]
	_scene.terr.wages.pending = true
	var paid: Dictionary = _scene.terr.book.people[0]
	paid["debt"] = 4  # 줄이 가장 많은 날: 밀린 품삯 · 상인 계약까지
	paid["debt_since"] = _scene.terr.day
	_scene.terr.wages.yesterday.contract = 160
	EveningFlow.start_dawn(_scene)
	await _frames(3)
	var all: String = ""
	for l in _scene.report_box.find_children("*", "Label", true, false):
		all += (l as Label).text + "\n"
	_check(_find("LedgerPage") != null and not all.contains("세바스의 보고"), "보고 창 없이 바로 결산 장부")
	_check(all.contains(place + " 거점이 포위됩니다") and all.contains("그레타가 떠나려 합니다") and all.contains("3명이 바닥에서 잤습니다") and not all.contains("여행자"), "카드: 포위 · 떠날 사람 · 잠자리만 (보통 소식은 없음)")
	_check(_find("LedgerMore") != null and (_find("LedgerMore") as Label).text.begins_with("그 밖에 ") and _find("LedgerMore").tooltip_text.contains("순이"), "넷째부터는 「그 밖에 n가지」 툴팁")
	_check((_find("LedgerSuspicion").find_child("Change", true, false) as Label).text == "▲5" and _find("LedgerSuspicion").tooltip_text.contains("나그네 +8") and _find("LedgerScale").tooltip_text.begins_with("공포 −5") and (_find("LedgerScale").find_child("Change", true, false) as Label).text == "▲2", "의심 ▲5 · 내역은 툴팁")
	_check(_scene.event_lines.size() - before >= 8 and _scene.event_lines.any(func(l: String) -> bool: return l.contains("여행자")), "문장은 모두 사건 기록에")
	_check(Rect2(0, 0, 1152, 648).encloses(_scene.report_panel.get_global_rect()), "소식이 가득해도 창이 화면 안 (%s)" % _scene.report_panel.get_global_rect())
	await _shot("dawn")
	await _press("Go_deploy")
	_check(run.deploy_site == siege and _find("LedgerPage") != null and (_find("Go_deploy") as Button).disabled, "[거기서 출전] → 출전 위치가 그 거점 · 창은 그대로")
	await _press("LedgerDetail")
	_check(_find("RowDebt") != null and _find("RowContract") != null and _find("Go_person") == null, "[자세히] → 돈 내역 (밀린 품삯 · 상인 계약까지)")
	_check(Rect2(0, 0, 1152, 648).encloses(_scene.report_panel.get_global_rect()), "내역도 창이 화면 안 (%s)" % _scene.report_panel.get_global_rect())
	await _shot("dawn_detail")
	await _press("LedgerDetail")
	await _press("Go_person")
	await _frames(3)
	_check(not _scene.terr.wages.pending and not _scene.report_box.visible and _scene.side_view == "resident:%d" % int(greta.id), "[만나 보기] → 하루 시작 · 그레타 상태창 (%s)" % _scene.side_view)
	_check(not _scene.ledger_ui._dim.visible, "뒤 배경도 다시 밝게")
	_scene.side_view = ""
	run.baron_front.siege = {}
	run.deploy_site = "castle"
	_scene.terr.gold = 1  # 금고가 모자란 날: 하루를 시작하는 바로가기는 품삯을 고른 뒤에
	paid["debt"] = 4
	run.dawn_pending = true
	_scene.terr.wages.pending = true
	EveningFlow.start_dawn(_scene)
	await _frames(3)
	_check((_find("Go_person") as Button).disabled and _find("LedgerDebt") != null, "모자란 날: 바로가기 회색 · [외상] [피의 압박]")
	await _shot("dawn_short")
	_scene.terr.gold = 200
	paid["debt"] = 0
	EveningFlow.start_dawn(_scene)
	await _frames(3)
	await _press("LedgerGo")
	_check(not run.dawn_pending and not (_find("LedgerPage") != null and _find("LedgerPage").is_visible_in_tree()), "「하루 시작」 → 새벽 끝")
	_scene.ledger_ui.set_news(["여행자가 노래를 흥얼거렸습니다."] as Array[String])
	EveningFlow.after_dawn(_scene)
	await _frames(2)
	_check(not (_find("LedgerPage") != null and _find("LedgerPage").is_visible_in_tree()), "낼 것도 꼭 볼 것도 없으면 창 없음")
	_scene.report_box.visible = false


## 테스트 영지 6일에는 장부소가 없어서 하나 놓음
func _add_office() -> void:
	var t: TerritoryLogic = _scene.terr
	if t.count_built("tax_office") > 0:
		return
	t.buildings.append({"uid": t.next_uid, "id": "tax_office", "pos": t.buildings[0].pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1


## 금고 창 (C-205): 금화 칸 → 창 · 시계 멈춤 · 세율과 지침 칩 · 닫기
func _vault() -> void:
	print("[금화 칸 → 금고 창]")
	var t: TerritoryLogic = _scene.terr
	var w: WageLedger = t.wages
	t.gold = 150
	_add_office()
	w.history.assign([{"day": 1, "net": 21}, {"day": 2, "net": -12}, {"day": 3, "net": 34}, {"day": 4, "net": 45}, {"day": 5, "net": -30}])
	await _press("ResGroup_gold")
	_check(is_instance_valid(_scene.vault_screen) and Rect2(0, 0, 1152, 648).encloses(_find("VaultPanel").get_global_rect()), "금화 칸을 누르면 금고 창 · 화면 안")
	_check(_find("VaultPanel").size.y <= _find("VaultPanel").custom_minimum_size.y + 1.0, "내용이 창 높이 안 (%s)" % _find("VaultPanel").size)
	var minute: int = t.minute
	await _frames(20)
	_check(t.minute == minute, "금고 창이 떠 있는 동안 시계 멈춤")
	var with_bonus: int = int(w.forecast().out)
	_check(_find("VaultWages").tooltip_text != "", "금고 창 품삯 내역 툴팁 (%s)" % _find("VaultWages").tooltip_text.replace("\n", " / "))
	_check(w.pay_rule == "bonus" and _amount("VaultOutSum") == "−%d" % int(w.forecast().out), "웃돈 지침: 합계 (%s · %s)" % [_amount("VaultWages"), _amount("VaultOutSum")])
	await _shot("vault")
	await _press("VaultPay_cut")
	_check(w.pay_rule == "cut" and _amount("VaultOutSum") == "−%d" % int(w.forecast().out) and int(w.forecast().out) < with_bonus, "[줄인다 70%%] → 나갈 돈이 바로 줄어듦 (%s)" % _amount("VaultOutSum"))
	await _press("VaultPay_normal")
	_check(_amount("VaultOutSum") == "−%d" % int(w.forecast().out) and _amount("VaultTomorrow") == str(w.forecast().tomorrow), "[정액] · 내일 아침 %s" % _amount("VaultTomorrow"))
	var before: int = w.forecast().tax_left
	await _press("VaultRate_heavy")
	_check(w.rate == "heavy" and w.forecast().tax_left >= before, "[무겁게] → 더 들어올 세금이 줄지 않음")
	await _press("VaultRate_normal")
	await _key(KEY_ESCAPE)
	await _frames(3)
	_check(not is_instance_valid(_scene.vault_screen), "Esc로 닫힘")
	await _press("ResGroup_gold")
	await _press("VaultClose")
	_check(not is_instance_valid(_scene.vault_screen), "✕로 닫힘")


func _run() -> void:
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_test_run("res://data/run/test_mid_day6.json")
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	_scene = current_scene
	var t: TerritoryLogic = _scene.terr
	var w: WageLedger = t.wages
	t.gate.applicants.clear()  # 무작위 아침 면접 · 알현은 비우고 봄
	print("[테스트 영지 6일 아침 → 결산 창]")
	_check(_scene.report_box.visible and _find("LedgerPage") != null, "켜자마자 결산 창")
	await _press("LedgerDetail")
	_check(_amount("RowTax") == "+26" and _amount("RowSale") == "+20" and _amount("RowIncome") == "+58" and _amount("RowSpent") == "−30", "어제 들어온 돈 · 쓴 돈 줄 (%s · %s · %s · %s)" % [_amount("RowTax"), _amount("RowSale"), _amount("RowIncome"), _amount("RowSpent")])
	for b: Dictionary in t.buildings:  # 테스트 영지는 거의 다 노는 사람 → 칸을 채우고 다시 봄 (C-317)
		if int(b.days_left) == 0:
			while t.book.free_seats(b) > 0 and t.book.seat_best(b):
				pass
	await _ledger()
	var d: Dictionary = w.dues()
	var out: int = int(d.total)
	_check(out > 0 and _amount("RowWages") == "−%d" % int(d.wages) and _amount("RowSups") == "−%d" % int(d.sups) and _amount("RowUpkeep") == "−%d" % int(d.upkeep) and _amount("RowOut") == "−%d" % out, "오늘 나갈 돈 %d · %d · %d (%s)" % [d.wages, d.sups, d.upkeep, _amount("RowOut")])
	_check((_find("LedgerSafe") as Label).text == "%d → %d" % [t.gold, t.gold - out], "큰 수 하나: %s" % (_find("LedgerSafe") as Label).text)
	_check(_find("RowUpkeep").tooltip_text.contains("제련소") and (_find("LedgerSebas") as Label).text.contains("아가씨") and _find("RowDebt") == null, "줄에 마우스: 내역 · 세바스 대사 「아가씨」 · 빚 줄 없음")
	var box: Rect2 = _scene.report_box.get_global_rect()
	_check(Rect2(0, 0, 1152, 648).encloses(box), "창이 화면 안 (%s)" % box)
	await _shot("ledger")
	var minute: int = t.minute
	await _frames(20)
	_check(t.minute == minute, "결산 창이 떠 있는 동안 시계 멈춤")
	var gold: int = t.gold
	w.pay_rule = "bonus"  # 고르는 곳은 금고 창
	await _ledger()
	var bonus: int = w.extra_of(w.dues(), t.gold)
	_check(bonus > 0 and _amount("RowBonus") == "−%d" % bonus and _amount("RowOut") == "−%d" % (out + bonus), "웃돈 지침 → 나갈 돈 %d (%s)" % [out + bonus, _amount("RowOut")])
	await _press("LedgerDetail")
	await _key(KEY_ENTER)
	await _frames(3)
	_check(t.gold == gold - out - bonus and not w.pending, "Enter = 하루 시작 → 금화 −%d (%d → %d)" % [out + bonus, gold, t.gold])
	await _dawn_news()
	_scene.report_box.visible = false
	await _vault()
	print("[금고가 모자람 → 외상]")
	t.gold = 1
	await _ledger()
	_check(_find("LedgerGo") == null and _find("LedgerDebt") != null and _find("LedgerSqueeze") != null, "버튼이 [외상] [피의 압박] 둘")
	await _shot("ledger_short")
	await _key(KEY_ENTER)
	await _frames(3)
	_check(w.pending and _scene.report_box.visible, "고르는 창에선 Enter가 안 먹음")
	await _press("LedgerDebt")
	_check(not w.pending and w.total_debt() > 0, "외상 → 빚 %d" % w.total_debt())
	_scene.report_box.visible = false
	print("[2일째 07:00 → 태업 창]")
	for p in w.paid_people():
		if int(p.get("debt", 0)) > 0:
			p.debt_since = t.day - 2
	t.minute = 60
	_check(w.strike_check() != "", "태업이 일어남")
	await _quiet()
	for i in 5:  # 07:00에 다른 사건 창이 먼저 뜨면 닫음 (태업 창은 그다음 차례)
		if _scene.report_box.visible and _find("StrikeRest") == null:
			print("  · 먼저 뜬 창: ", (_scene.report_box.get_child(0) as Label).text)
			t.gate.applicants.clear()
			_scene.report_box.visible = false
		await _quiet()
	_check(_scene.report_box.visible and _find("StrikeRest") != null and (_find("StrikePay") as Button).disabled, "태업 창 · 금고가 모자라 「다 준다」는 회색")
	await _shot("strike")
	var scale: int = t.rule_scale
	await _press("StrikeRest")
	_check(t.rule_scale > scale and not w.strike_due() and not _scene.report_box.visible, "하루 쉬게 한다 → 저울 오름 · 창 닫힘")
	await _shot("plaza")
	print("[징세소 세율]")
	t.gold = 200
	var office: Dictionary = t.buildings.filter(func(b: Dictionary) -> bool: return b.id == "tax_office")[0]
	_scene.selected_uid = int(office.uid)
	_scene.refresh()
	await _frames(3)
	_check(_find("Tax_heavy") != null and _find("Tax_heavy").tooltip_text.contains("하루 약 +"), "세율 칩 · 툴팁 (%s)" % (_find("Tax_heavy").tooltip_text if _find("Tax_heavy") != null else "없음"))
	await _shot("tax")
	await _press("Tax_heavy")
	_check(w.rate == "heavy" and (_find("Tax_heavy") as Button).disabled, "[무겁게] 누름")
	t.gate.applicants.assign([t.gate._make_normal("m")])  # 보통 지원자 (C-317)
	var audit_was: int = t.rules.audit_day
	t.rules.audit_day = mini(audit_was, t.day - 2)  # 품삯 글은 품삯이 시작된 뒤에만 (C-317): 테스트 날은 그 전이라 당김
	_check(w.started(), "품삯이 시작된 날")
	_scene.first_ui.show_gate(func() -> void: pass)
	await _frames(3)
	_check(_find("GateWage") != null and (_find("GateWage") as Label).text == "일하면 품삯 하루 %d" % w.star_wage(t.gate.applicants[0].person) and _find("FeeStrip") == null, "보통 지원자 카드: 일하면 품삯 하루 n")
	_check(Rect2(0, 0, 1152, 648).encloses(_scene.report_panel.get_global_rect()), "면접 창이 화면 안")
	await _shot("gate_normal")
	t.rules.audit_day = audit_was
	t.gate.applicants.clear()
	_scene.report_box.visible = false
	print("[선술집 구인 공고 → 금색 띠 카드]")
	t.buildings.append({"uid": t.next_uid, "id": "tavern", "pos": office.pos, "days_left": 0, "assigned": "", "level": 1, "upgrading": false, "build_min": 0.0, "work_min": 0.0, "need": {}, "cost": {}})
	t.next_uid += 1
	var tavern: Dictionary = t.buildings[-1]
	for p in t.book.people:
		if not bool(p.get("paid", false)) and int(p.get("work", 0)) == 0:
			t.book.seat(p, int(tavern.uid))
			break
	_scene.selected_uid = int(tavern.uid)
	_scene.refresh()
	await _shot("tavern")
	if t.is_on(tavern):
		await _press("NoticePost")
		_check(t.gold == 190 and t.gate.notice_at > 0, "공고 → 금화 −10")
	else:
		_check((_find("NoticePost") as Button).disabled, "주인장이 없으면 공고 회색")
	t.gate.applicants.assign([t.gate._make_skilled("smith")])
	_scene.first_ui.show_gate(func() -> void: pass)
	await _frames(3)
	_check(_find("FeeStrip") != null and (_find("GateHire") as Button).text == "계약 (금화 30)", "금색 띠 · [계약 (금화 30)]")
	await _shot("gate")
	gold = t.gold
	var people: int = t.book.people.size()
	await _press("GateHire")
	_check(t.gold == gold - 30 and t.book.people.size() == people + 1 and bool(t.book.people[-1].paid), "계약 → 금화 −30")
	_check(t.book.people[-1].job == "idle" and int(t.book.people[-1].work_pref) == 0, "계약한 사람도 노는 영지민 (일은 영주가 정함, C-241)")
	_scene.report_box.visible = false
	print("[상태창 품삯 (C-317) · 떠나보내기]")
	await _frames(2)
	_check(not _scene.report_box.visible, "품삯을 달라는 알현 창은 안 뜸")
	var p: Dictionary = t.book.people[5]
	p.skills = {"farm": 2}
	p.grade = ""
	var seat: int = int(p.work_pref)
	if seat == 0:
		for b: Dictionary in t.buildings:
			if int(b.days_left) == 0 and t.book.seat(p, int(b.uid)):
				seat = int(b.uid)
				break
	t.book.seat(p, 0)
	_scene.select_person("p:%d" % int(p.id))
	await _frames(4)
	var idle_mark: String = (_find("RankMark") as Label).text if _find("RankMark") != null else ""
	_check(not idle_mark.contains("품삯 없음"), "일터가 없어도 「품삯 없음」이 아님 (%s)" % idle_mark)
	_check(seat != 0 and t.book.seat(p, seat), "칸에 앉힘")
	_scene.refresh()
	await _frames(4)
	_check(_find("RankMark") != null and (_find("RankMark") as Label).text == idle_mark and _find("SendAway") != null, "일터에 앉혀도 품삯 글은 같음 · [떠나보내기]")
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
