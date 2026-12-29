extends SceneTree
## 상인 시세 · 납품 계약 화면 (C-187): 테스트 영지 6일 아침 → 결산 창 상인 줄 → 할 일 줄 → 상점 팔기 탭 띠 · 값 이유 · 순서 → 계약 카드 (받기 · 넘기기 · 포기 · 단골) → 결산 창 「상인 계약」 줄.
## 실제 클릭 (기본 창 1152×648).
## 실행: Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/ui_market_click.gd   (-- --shot=폴더 : 창을 띄워 돌리면 화면도 저장)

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


## 할 일 줄 「이름|값」 (C-208)
func _todo(id: String) -> String:
	var row: Control = _find(id)
	return "%s|%s" % [row.get_node("Row/Left").text, row.get_node("Row/Right").text] if row != null else "(없음)"


func _text(id: String) -> String:
	var node: Control = _find(id)
	return String(node.get("text")) if node != null else "(없음)"


func _action() -> Button:
	return _find("ShopAction") as Button


func _have() -> String:
	return (_find("ContractHave").get_node("Count") as Label).text


## 맨 아래 단추 줄이 창 안에 있고 스크롤 칸이 남아 있음
func _check_buttons(what: String) -> void:
	var window: Rect2 = _find("ShopWindow").get_global_rect()
	_check(window.encloses(_find("ShopButtons").get_global_rect()) and _find("ShopInfo").size.y > 100.0, "%s: 아래 단추 줄이 창 안" % what)


## [의뢰] 탭에서 할 일이 없을 때 Enter: 금화 · 자원 · 의뢰 그대로
func _enter_does_nothing(t: TerritoryLogic, what: String) -> void:
	var before: Array = [t.gold, t.wood, t.plank, t.brick, t.shop.market.contract.duplicate()]
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.physical_keycode = KEY_ENTER
		e.pressed = pressed
		root.push_input(e)
		await _frames(2)
	_check(before == [t.gold, t.wood, t.plank, t.brick, t.shop.market.contract] and not ConfirmBox.is_open() and _action().disabled, "%s: Enter를 눌러도 아무 일 없음" % what)


## 1막에서 꺼 둔 일을 이 테스트에서만 켬 (붙잡고 있어야 캐시가 안 풀림)
var _act_rules: TerritoryRules = load("res://data/territory/rules.tres")


func _run() -> void:
	_act_rules.act1_off = PackedStringArray(Array(_act_rules.act1_off).filter(func(id: String) -> bool: return not ["contract"].has(id)))
	root.size = Vector2i(1152, 648)
	var gs: Node = root.get_node("GameState")
	OpeningCutscene.skip_next = true
	gs.start_test_run("res://data/run/test_mid_day6.json")
	change_scene_to_file(gs.TERRITORY_SCENE)
	await _frames(12)
	_scene = current_scene
	var t: TerritoryLogic = _scene.terr
	var m: MarketLogic = t.shop.market
	t.gate.applicants.clear()
	print("[6일 아침 결산 창의 상인 줄]")
	_check(_text("LedgerMarket").begins_with("상인: 이번엔") and _text("LedgerMarket").contains("계약 제안"), "결산 창: %s" % _text("LedgerMarket"))
	_check(Rect2(0, 0, 1152, 648).encloses(_scene.report_box.get_global_rect()), "창이 화면 안 (%s)" % _scene.report_box.get_global_rect())
	await _shot("market_ledger")
	await _press("LedgerGo")
	await _quiet()
	_scene.report_box.visible = false
	# 무작위 시세 대신 정해진 값으로
	m.wanted.assign([{"id": "brick", "mult": 1.8}, {"id": "ore", "mult": 1.5}])
	m.glut = {"id": "wood", "mult": 0.6}
	m.fair_extra = {"id": "steel", "mult": 1.5, "day": t.day}
	m.contract = {"item": "plank", "qty": 30, "reward": 120, "deadline_day": 8, "state": "offered"}
	t.brick = 60
	t.plank = 20
	t.wood = 40
	_scene.set_pref("todo_more", true)
	_scene.refresh()
	await _frames(3)
	print("[할 일 줄 → 상점]")
	_check(_todo("ContractTodo") == "상인의 계약 제안|보기 ›", "할 일: 제안 줄")
	await _press("ContractTodo")
	var screen: ShopScreen = _scene.shop_screen
	_check(is_instance_valid(screen), "누르면 상점 화면")
	if not is_instance_valid(screen):
		quit(1)
		return
	_check(screen.tab == "deal" and _text("ContractTitle") == "상인의 의뢰" and _text("ContractText") == "사흘 안에 판자 30 → 금화 120", "[의뢰] 탭으로 열림 (%s)" % _text("ContractText"))
	_check(not _find("MarketBand").visible and not _find("ShopPrev").visible and not _find("ShopNext").visible and not _find("ShopName").visible, "[의뢰] 탭: 시세 띠 · ◀ ▶ · 물건 줄 없음")
	_check(_have() == "가진 수  20 / 30" and _text("ShopDealTab") == "의뢰 •" and _text("ShopAction") == "받기 (Enter)" and screen._bubble == ShopScreen.LINES.deal_offer, "제안: 가진 수 · 탭 점 · [받기] · 상인 말")
	var widths: Array = ["ShopDealTab", "ShopBuyTab", "ShopSellTab"].map(func(id: String) -> float: return _find(id).size.x)
	_check(absf(widths.max() - widths.min()) <= 1.0 and widths.min() > 90.0, "탭 셋이 같은 너비 (%s)" % [widths])
	_check_buttons("의뢰")
	await _shot("market_deal")
	await _press("ShopBuyTab")
	_check(screen.tab == "buy" and not _find("ShopDealBox").is_visible_in_tree() and _find("ShopPrev").visible and _find("ShopName").visible, "[사기] 탭: 의뢰 안 보임 · 물건 줄 다시 보임")
	_check(_text("ShopDealTab") == "의뢰 •", "다른 탭에서도 점")
	screen.index = maxi(screen.entries().find_custom(func(e: Dictionary) -> bool: return e.kind == "gear"), 0)
	t.gold = 0
	screen.refresh()
	await _frames(3)
	_check_buttons("무기")
	await _shot("market_buy")
	t.gold = 300
	await _press("ShopSellTab")
	_check(not _find("ShopDealBox").is_visible_in_tree(), "[팔기] 탭: 의뢰 안 보임")
	var band: RichTextLabel = _find("MarketBand") as RichTextLabel
	_check(band.visible and band.get_parsed_text() == "상인이 찾는 것: 벽돌 ×1.8 · 철광석 ×1.5 · 강철 ×1.5  │  넘쳐 나는 것: 나무 ×0.6  │  2일 남음", "팔기 탭 띠: %s" % band.get_parsed_text())
	var goods: Array = screen.entries().filter(func(e: Dictionary) -> bool: return e.kind == "resource")
	_check(goods.slice(0, 3).all(func(e: Dictionary) -> bool: return String(e.id) in ["brick", "ore", "steel"]) and goods[-1].id == "wood", "찾는 것 먼저 · 넘쳐 나는 것 끝")
	print("[같은 물건 세 번 팔기]")
	screen.index = screen.entries().find(goods.filter(func(e: Dictionary) -> bool: return e.id == "brick")[0])
	screen.refresh()
	_check(_text("ShopPrice").contains("금화 36") and _text("ShopPrice").contains("상인이 찾음 ×1.8"), "값 옆 이유 (%s)" % _text("ShopPrice"))
	await _shot("market_sell")
	for i in 2:
		await _press("ShopAction")
		await _click(ConfirmBox.current.yes_button.get_global_rect().get_center())
		await _frames(3)
	_check(_text("ShopPrice").contains("금화 26") and _text("ShopPrice").contains("오늘 많이 팖 ×0.7"), "세 번째 값 (%s)" % _text("ShopPrice"))
	await _shot("market_bulk")
	await _press("ShopAction")
	_check(ConfirmBox.is_open() and ConfirmBox.current.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.contains("금화 26")), "확인 창 값도 26")
	ConfirmBox.close_any()
	await _frames(3)
	print("[계약: 받기 → 넘기기]")
	await _press("ShopDealTab")
	_check(_find("ContractDecline").visible and not _find("ContractAbandon").visible, "제안: [거절]만")
	await _press("ShopAction")
	_check(screen.tab == "deal" and m.accepted() and _text("ContractTitle") == "받은 의뢰" and _action().disabled and _text("ShopAction") == "넘기기 (Enter)" and _find("ContractAbandon").visible and not _find("ContractDecline").visible, "받음 · 판자 20 / 30이라 [넘기기] 흐림 · [포기]만")
	_check(_text("ShopWarn") == "판자 10개가 모자랍니다" and _text("ShopDealTab") == "의뢰", "붉은 줄 · 모자라면 점 없음 (%s)" % _text("ShopWarn"))
	await _enter_does_nothing(t, "모자란 의뢰")
	_check(_todo("ContractTodo") == "상인 계약 · 판자|20/30 · 2일", "할 일: %s" % _todo("ContractTodo"))
	await _shot("market_accepted")
	t.plank = 35
	screen.refresh()
	await _frames(2)
	_check(_text("ShopDealTab") == "의뢰 •" and _text("ShopWarn") == "" and not _action().disabled, "다 모으면 점 · [넘기기] 켜짐")
	await _press("ShopBuyTab")
	await _press("ShopDealTab")
	_check(screen._bubble == ShopScreen.LINES.deal_ready, "다 모은 채 탭을 열면 상인 말")
	m.streak = 2
	var gold: int = t.gold
	await _press("ShopAction")
	_check(t.gold == gold + 120 and t.plank == 5 and m.regular and _text("ContractStreak") == "◆ 단골" and _find("ContractTodo") == null, "넘기기: 금화 +120 · 판자 −30 · 세 번째라 단골 · 할 일 줄 사라짐")
	_check(screen.tab == "deal" and _text("ShopDealTab") == "의뢰" and _text("ContractText") == "이번 의뢰는 없습니다. 상인이 3일 뒤 새로 제안합니다.", "넘긴 뒤: 의뢰 탭 그대로 · 점 없음 (%s)" % _text("ContractText"))
	await _enter_does_nothing(t, "빈 의뢰")
	await _shot("market_regular")
	print("[의뢰가 없는 까닭]")
	var kept: Array = t.buildings.duplicate()
	t.buildings.assign(kept.filter(func(b: Dictionary) -> bool: return not MarketLogic.MAKERS.values().has(b.id)))
	screen.refresh()
	_check(_text("ContractText").begins_with("상인은 만든 물건만 맡깁니다."), "만드는 건물이 없음: %s" % _text("ContractText"))
	await _enter_does_nothing(t, "만드는 건물 없음")
	_check_buttons("만드는 건물 없음")
	t.buildings.assign(kept)
	var start: int = m.start_day
	m.start_day = -1
	screen.refresh()
	_check(_text("ContractText") == "상인이 내일 아침부터 의뢰를 가져옵니다." and not _find("ContractStreak").visible, "시세가 아직 없음")
	await _enter_does_nothing(t, "시세 없음")
	m.start_day = start
	screen.refresh()
	print("[포기 · 거절]")
	m.contract = {"item": "plank", "qty": 30, "reward": 145, "deadline_day": 8, "state": "accepted"}
	screen.refresh()
	await _frames(2)
	await _press("ContractAbandon")
	_check(ConfirmBox.is_open(), "[포기]는 확인 창")
	await _click(ConfirmBox.current.yes_button.get_global_rect().get_center())
	await _frames(3)
	_check(m.contract.is_empty() and not m.regular and _text("ContractStreak") == "단골까지 0 / 3", "포기: 0 / 3 · 단골 풀림")
	m.contract = {"item": "plank", "qty": 30, "reward": 120, "deadline_day": 8, "state": "offered"}
	m.streak = 1
	screen.refresh()
	await _frames(2)
	await _press("ContractDecline")
	_check(m.contract.is_empty() and m.streak == 1, "거절: 아무 일 없음")
	screen.close()
	await _frames(3)
	print("[다음 장부의 「상인 계약」 줄]")
	t.wages.yesterday = t.wages.today
	t.wages.pending = true
	EveningFlow.after_dawn(_scene)
	await _frames(3)
	var row: Control = _find("RowContract")
	_check(row != null and (row.find_child("Amount", true, false) as Label).text == "+120", "결산 창 「상인 계약」 +120")
	_check(Rect2(0, 0, 1152, 648).encloses(_scene.report_box.get_global_rect()), "줄이 늘어도 화면 안 (%s)" % _scene.report_box.get_global_rect())
	await _shot("market_ledger2")
	print("\n결과: %s (실패 %d)" % ["통과" if _failures == 0 else "실패", _failures])
	quit(1 if _failures > 0 else 0)
