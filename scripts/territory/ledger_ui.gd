class_name LedgerUi
extends RefCounted
## 금화 장부 화면 (C-186, screens.md 「새벽 결산 창」): 새벽 결산 창 · 태업 사건 창 · 징세소 세율 칩 · 선술집 구인 공고.
## 계산은 WageLedger · GateLogic. 창은 영지 화면의 보고 창(_report_box)을 빌려 씀 (떠 있는 동안 시계가 멈춤).

const SEBAS_RICH: String = "간밤의 사냥과 낮의 땀방울이 꽤 짭짤했습니다, 아가씨. 햇빛만 피하신다면 완벽한 아침이군요."
const SEBAS_THIN: String = "금고가 조금 홀쭉해졌습니다만, 아직 영지민들의 목덜미만큼 바싹 마르진 않았습니다."
const SEBAS_SHORT: String = "불길한 소식입니다, 아가씨. 금고 바닥에서 쥐들이 굶어 죽는 소리가 들립니다."

const SEBAS_COUNT: Array[String] = ["", "한", "두", "세", "네", "다섯"]

## 창 너비: 결산 창 (왼쪽 챙길 일 · 오른쪽 금고) · 그 밖의 창
const LEDGER_WIDTH: float = 920.0
const SAFE_WIDTH: float = 320.0
const BOX_WIDTH: float = 520.0

var scene: Node
var _t: TerritoryLogic
## 결산 창의 「하루 시작」 (고르는 버튼 둘일 땐 null → ui_accept가 안 먹음)
var _go: Button = null
var _notice_skill: String = ""
## 어젯밤 문장 (C-203): 챙길 일 카드 (DawnAlerts) · 의심 내역 한 줄 · 저울 내역 한 줄
var alerts: Array[Dictionary] = []
## 왼쪽이 「돈 내역」인가 (챙길 일이 없으면 늘) · 결산 창이 떠 있나 · 어두운 뒤 배경 · 하루를 시작한 뒤 갈 곳
var _detail_open: bool = false
var _open: bool = false
var _dim: ColorRect = null
var _goto: Callable = Callable()
var _sus_line: String = ""
var _scale_line: String = ""


func _init(p_scene: Node, territory: TerritoryLogic) -> void:
	scene = p_scene
	_t = territory


func _box() -> VBoxContainer:
	var box: VBoxContainer = scene._report_box
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	box.custom_minimum_size.x = BOX_WIDTH
	box.visible = true
	return box


func _label(box: Container, text: String, size: int = 13, color: Color = CozyTheme.INK) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	box.add_child(label)
	return label


func _button(box: Container, id: String, text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	CozyTheme.style_button(button)
	button.pressed.connect(on_press)
	box.add_child(button)
	return button


func _said(text: String) -> void:
	if text != "":
		scene._log(text)
		scene._prompt.text = text


# ── 새벽 결산 창 ──────────────────────────────────────

## 장부 한 줄: 「• 이름 ······ ±금화」. 0이면 흐리게, 마우스를 올리면 내역
func _row(box: Container, id: String, text: String, amount: int, list: Array = [], total: bool = false) -> void:
	var row := HBoxContainer.new()
	row.name = id
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = tip_of(list)
	var color: Color = CozyTheme.INK3 if amount == 0 else CozyTheme.INK
	var left := Label.new()
	left.text = text
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var right := Label.new()
	right.name = "Amount"
	right.text = "%+d" % amount if amount != 0 else "0"
	for label: Label in [left, right]:
		label.add_theme_font_size_override("font_size", 17 if total else 16)
		label.add_theme_color_override("font_color", color)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)
	if amount != 0:
		right.add_theme_color_override("font_color", CozyTheme.LEAF if amount > 0 else CozyTheme.ROSE)
	box.add_child(row)


## 내역 툴팁: [이름, 금화] 한 줄씩. 셋째 글이 있으면 그대로 (★별 품삯 「★1 9명 × 1 = 9」, C-317)
static func tip_of(list: Array) -> String:
	var tips: PackedStringArray = []
	for item: Array in list:
		tips.append(String(item[2]) if item.size() > 2 else "%s  %d" % [item[0], int(item[1])])
	return "\n".join(tips) if not tips.is_empty() else "없음"


static func _detail(flow: Dictionary, line: String) -> Array:
	var list: Array = []
	var d: Dictionary = flow.detail.get(line, {})
	for why: String in d:
		list.append([why, d[why]])
	return list


## 어젯밤 문장에서 챙길 일만 고름 (나머지는 사건 기록에만)
func set_news(lines: Array[String]) -> void:
	alerts = DawnAlerts.pick(lines)
	if not _t.defense_ready():  # 손볼 시설이 없으면 함정 말로 (C-305)
		for a: Dictionary in alerts:
			if String(a.go) == "defense" and String(a.sub).begins_with("방어 시설"):
				a.sub = "함정 재료를 챙길 것"
	_detail_open = false
	_sus_line = ""
	_scale_line = ""
	for line in lines:
		if _sus_line == "" and line.begins_with(_t.secret.gauge_name() + " ") and line.contains("→"):
			_sus_line = line
		elif _scale_line == "" and line.begins_with("저울 ") and line.contains("→"):
			_scale_line = line


## 매 프레임 (영지 화면): 뒤 배경 어둡게 · 「하루 시작」 뒤 면접 · 알현까지 끝나면 카드에서 고른 곳으로
func tick() -> void:
	if _open and not scene._report_box.visible:
		_close_look()
	if _goto.is_valid() and not scene._report_box.visible and not scene._modal_up() and not is_instance_valid(scene._talk):
		var go: Callable = _goto
		_goto = Callable()
		go.call()


## 결산 창 모양 (넓게 · 안 비치게 · 뒤는 어둡게) ↔ 다른 보고 창 모양
func _open_look() -> void:
	_open = true
	scene._report_panel.add_theme_stylebox_override("panel", CozyTheme.window(6.0))
	scene._report_box.custom_minimum_size.x = LEDGER_WIDTH
	if _dim == null:
		_dim = ColorRect.new()
		_dim.name = "LedgerDim"
		_dim.color = Color(0.04, 0.03, 0.07, 0.72)
		_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scene._report_panel.add_sibling(_dim)
		scene._report_panel.get_parent().move_child(_dim, scene._report_panel.get_index())
	_dim.visible = true


func _close_look() -> void:
	_open = false
	if _dim != null:
		_dim.visible = false
	scene._report_panel.add_theme_stylebox_override("panel", CozyTheme.window(12.0))
	scene._report_box.custom_minimum_size.x = BOX_WIDTH


## 카드의 바로가기 [글, 툴팁, 하루를 시작하고 가나, 할 일]. 없으면 빈 배열
func _shortcut(a: Dictionary) -> Array:
	var run: RunState = scene._run
	match String(a.go):
		"deploy":  # 포위된 거점: 출전 위치를 그 자리에서 정함 (창은 그대로)
			var site: String = String(run.siege.get("site", "")) if run != null else ""
			if site == "":
				return []
			if run.deploy_site == site:
				return ["✓ 출전 위치", "오늘 밤 이 거점에서 출전합니다. 바꾸려면 갈림길 → 출발 준비", false, Callable()]
			return ["거기서 출전", "오늘 밤 출전 위치를 이 거점으로 정합니다", false, func() -> void:
				run.set_deploy(site)
				_said("오늘 밤 출전 위치: %s" % String((load(RunState.FRONTIER_MAP) as NightMapData).site(run.deploy_site).get("name", "성")))]
		"defense":
			if not _t.defense_ready():
				return []
			return ["방어 준비", "방어 시설 짓기 목록으로", true, func() -> void: scene.open_build_chip("village")]
		"home":
			return ["집 짓기", "집 짓기 목록으로", true, func() -> void: scene.open_build_chip("house")]
		"lower":
			return ["의심 낮추기", "영주 집 서재로 (헌금 · 마녀 재판 …)", true, func() -> void: scene._tabs.open("library")]
		"envoy":
			return ["통행료 보기", "영주 집 서재로", true, func() -> void: scene._tabs.open("library")]
		"person":
			for p in _t.book.people:
				if String(p.name) == String(a.name):
					var id: int = int(p.id)
					return ["만나 보기", "%s의 상태창으로" % p.name, true, func() -> void: scene._select_person("p:%d" % id)]
		"repair":
			for b in _t.buildings:
				if String(b.get("damaged", "")) != "":
					var uid: int = int(b.uid)
					return ["고치러 가기", "부서진 건물로", true, func() -> void: scene._focus_building(uid)]
		"prison", "oath":
			var view: String = String(a.go)
			return ["감옥 보기" if view == "prison" else "서약하기", "", true, func() -> void: scene._open_view(view)]
		"companions", "party":
			var page: String = String(a.go)
			if page == "companions":  # 큰 창 동료 탭 (C-238)
				return ["동료 보기", "", true, func() -> void: scene._open_people("hunter")]
			return ["파티 보기", "", true, func() -> void: scene._lord_menu.open(page)]
	return []


## 왼쪽: 챙길 일 카드 (앞의 몇 개만, 나머지는 툴팁 · 사건 기록)
func _news(box: Container, short: bool, then: Callable) -> void:
	_label(box, "오늘 챙길 일", 17, CozyTheme.INK2)
	var most: int = _t.rules.ledger_alert_lines
	for a: Dictionary in alerts.slice(0, most):
		var card := PanelContainer.new()
		card.name = "LedgerAlert"
		var style: StyleBoxTexture = CozyTheme.tile(CozyTheme.PINK.lerp(CozyTheme.PAPER, 0.4), CozyTheme.edge(CozyTheme.PINK), 10.0)
		style.content_margin_left = 18
		style.content_margin_right = 14
		card.add_theme_stylebox_override("panel", style)
		card.tooltip_text = a.line
		box.add_child(card)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(row)
		var texts := VBoxContainer.new()
		texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		texts.add_theme_constant_override("separation", 0)
		row.add_child(texts)
		_label(texts, a.tag, 15, CozyTheme.ROSE)
		_label(texts, a.title, 19, CozyTheme.INK)
		if String(a.sub) != "":
			_label(texts, a.sub, 14, CozyTheme.INK2)
		var cut: Array = _shortcut(a)
		if cut.is_empty():
			continue
		var button: Button = _button(row, "Go_" + String(a.go), String(cut[0]), func() -> void:
			if bool(cut[2]):
				_goto = cut[3]
				_settle("pay", then)
			else:
				(cut[3] as Callable).call()
				show_ledger(then))
		button.custom_minimum_size = Vector2(112, 36)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.tooltip_text = String(cut[1]) + ("\n(하루를 시작하고 갑니다)" if bool(cut[2]) else "")
		button.disabled = not (cut[3] as Callable).is_valid() or (bool(cut[2]) and short)
		if bool(cut[2]) and short:
			button.tooltip_text = "품삯을 어떻게 할지 먼저 골라 주세요 (아래 버튼)"
	if alerts.size() > most:
		var more: Label = _label(box, "그 밖에 %d가지 (사건 기록)" % (alerts.size() - most), 14, CozyTheme.INK2)
		more.name = "LedgerMore"
		more.mouse_filter = Control.MOUSE_FILTER_STOP
		more.tooltip_text = "\n".join(alerts.slice(most).map(func(a: Dictionary) -> String: return "· " + String(a.title)))


## 왼쪽: 돈 내역 (줄에 마우스 = 누구 · 얼마)
func _money(box: Container, y: Dictionary, d: Dictionary, extra: int) -> void:
	_label(box, "어제", 17, CozyTheme.INK2)
	_row(box, "RowTax", "장부소에서 판 돈 (%s)" % _t.wages.rate_names()[_t.wages.rate] if _t.realm_money else "장부소 세금 (%d명 · %s)" % [_t.book.people.size(), WageLedger.RATE_NAMES[_t.wages.rate]], int(y.tax), _detail(y, "tax"))
	_row(box, "RowSale", "상점에 판 돈 (장날 포함)", int(y.sale), _detail(y, "sale"))
	if int(y.contract) > 0:  # 납품 계약 (C-187)
		_row(box, "RowContract", "상인 계약", int(y.contract), _detail(y, "contract"))
	_row(box, "RowOther", "의뢰 · 몸값 · 밤 전리품", int(y.other), _detail(y, "other"))
	_row(box, "RowSpentAll", "건설 · 연구 · 산 것 · 헌금 · 공고", -int(y.spent), _detail(y, "spent"))
	box.add_child(HSeparator.new())
	_label(box, "오늘 나갈 돈", 17, CozyTheme.INK2)
	_row(box, "RowWages", "영지민 품삯 (%d명)" % int(d.wage_count), -int(d.wages), d.wage_list)
	_row(box, "RowSups", "관리인 품삯 (%d명)" % d.sup_list.size(), -int(d.sups), d.sup_list)
	_row(box, "RowUpkeep", "큰 건물 유지비 (%d채)" % d.upkeep_list.size(), -int(d.upkeep), d.upkeep_list)
	if int(d.empire) > 0:  # C-308
		_row(box, "RowEmpire", "제국 세금 (%d명)" % _t.book.people.size(), -int(d.empire), [["영지민 한 명당 하루 금화 %d" % _t.rules.empire_tax_per_resident, d.empire]])
	if int(d.empire_debt) > 0:
		_row(box, "RowEmpireDebt", "밀린 제국 세금", -int(d.empire_debt), [["내일 새벽에도 남으면 창고에서 물건으로", d.empire_debt]])
	if int(d.debt) > 0:
		_row(box, "RowDebt", "밀린 품삯", -int(d.debt), d.debt_list)
	if extra > 0:
		_row(box, "RowBonus", "웃돈 +50%", -extra, [["품삯에 얹는 돈", extra]])


## 오른쪽 상태 줄: 「의심 ···· 47 ▲5」
func _state(box: Container, id: String, title: String, value: String, note: String, color: Color, tip: String) -> void:
	var row := HBoxContainer.new()
	row.name = id
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = tip
	box.add_child(row)
	for part: Array in [[title, CozyTheme.INK], [value, CozyTheme.INK], [note, color]]:
		if String(part[0]) == "":
			continue
		var label := Label.new()
		label.text = String(part[0])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_color_override("font_color", part[1])
		if row.get_child_count() == 0:
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)


## 내역 줄 「의심 42 → 47 …」의 바뀐 만큼
static func _change(line: String) -> int:
	var hit: RegExMatch = RegEx.create_from_string("([+-]?\\d+) → ([+-]?\\d+)").search(line)
	return int(hit.get_string(2)) - int(hit.get_string(1)) if hit != null else 0


static func _arrow(change: int) -> String:
	return "" if change == 0 else "%s%d" % ["▲" if change > 0 else "▼", absi(change)]


static func _pad(child: Control, x: int, y: int) -> MarginContainer:
	var m := MarginContainer.new()
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, x)
	for side: String in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, y)
	m.add_child(child)
	return m


## 06:00, 귀환 정산 다음에 바로 (면접 · 알현보다 먼저, C-203). 낼 것도 챙길 일도 없으면 바로 then
## 왼쪽 = 챙길 일 카드 (없으면 돈 내역) · 오른쪽 = 금고 요약 · 의심 · 저울 · 식량
func show_ledger(then: Callable) -> void:
	_go = null
	if not _t.wages.pending and alerts.is_empty():
		then.call()
		return
	var w: WageLedger = _t.wages
	var y: Dictionary = w.yesterday
	var d: Dictionary = w.dues()
	var income: int = WageLedger.income(y)
	var extra: int = w.extra_of(d, _t.gold)
	var out: int = int(d.total) + extra
	var short: bool = _t.gold < int(d.total)
	var box: VBoxContainer = _box()
	_open_look()
	var head := PanelContainer.new()
	var band: StyleBoxTexture = CozyTheme.head_band(10.0)
	band.content_margin_left = 20
	band.content_margin_right = 20
	head.add_theme_stylebox_override("panel", band)
	box.add_child(head)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 24)
	head.add_child(top)
	var title: Label = _label(top, "%d일 새벽" % _t.day, 22, CozyTheme.INK)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	var words: String = SEBAS_SHORT if short else (SEBAS_RICH if income >= out else SEBAS_THIN)
	if not short and not alerts.is_empty():
		words = "오늘은 %s 가지만 보시면 됩니다, 아가씨." % SEBAS_COUNT[mini(alerts.size(), _t.rules.ledger_alert_lines)]
	var sebas: Label = _label(top, "세바스: 「%s」" % words, 15, FirstDaysUi.SEBAS)
	sebas.name = "LedgerSebas"
	sebas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sebas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sebas.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var body := HBoxContainer.new()
	body.name = "LedgerPage"
	body.add_theme_constant_override("separation", 20)
	box.add_child(_pad(body, 20, 10))
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)
	var details: bool = _detail_open or alerts.is_empty()
	if details:
		left.add_theme_constant_override("separation", 3)
		_money(left, y, d, extra)
	else:
		_news(left, short, then)
	var safe_panel := PanelContainer.new()
	safe_panel.custom_minimum_size.x = SAFE_WIDTH
	safe_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	safe_panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.edge(CozyTheme.PAPER2), 14.0))
	body.add_child(safe_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	safe_panel.add_child(col)
	_label(col, "금고", 17, CozyTheme.INK2)
	var safe: Label = _label(col, "%d → %d" % [_t.gold, _t.gold - out] if not short else "%d · %d 모자람" % [_t.gold, out - _t.gold], 30, CozyTheme.ROSE if short else CozyTheme.INK)
	safe.name = "LedgerSafe"
	_row(col, "RowIncome", "어제 번 돈", income, [], true)
	_row(col, "RowSpent", "어제 쓴 돈", -int(y.spent), _detail(y, "spent"), true)
	_row(col, "RowOut", "오늘 나갈 돈" if not _t.realm_money else "오늘 살림", -out, [], true)
	if not alerts.is_empty():
		var more: Button = _button(col, "LedgerDetail", "◂ 챙길 일 보기" if details else "내역 펼치기", func() -> void:
			_detail_open = not _detail_open
			show_ledger(then))
		more.size_flags_horizontal = Control.SIZE_SHRINK_END
	col.add_child(HSeparator.new())
	var sus: int = _change(_sus_line)
	_state(col, "LedgerSuspicion", _t.secret.gauge_name(), str(_t.suspicion), _arrow(sus), CozyTheme.ROSE if sus > 0 else CozyTheme.LEAF, _sus_line if _sus_line != "" else _t.secret.stage_name())
	_state(col, "LedgerScale", "통치 저울", "%+d" % _t.rule_scale, _arrow(_change(_scale_line)), CozyTheme.INK2, _scale_line if _scale_line != "" else _t.secret.scale_name())
	var need: int = _t.food_need()
	_state(col, "LedgerFood", "식량", str(_t.food), "/ %d" % need, CozyTheme.ROSE if _t.food < need else CozyTheme.INK2, "오늘 먹을 양 약 %d" % need)
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	var under: MarginContainer = _pad(foot, 20, 0)
	under.add_theme_constant_override("margin_bottom", 16)
	box.add_child(under)
	if _t.shop.market.news() != "":  # 시세가 바뀐 날 · 장날 (C-187)
		_label(foot, _t.shop.market.news(), 15, CozyTheme.INK2).name = "LedgerMarket"
	var row := HBoxContainer.new()  # 품삯 지침 (왼쪽, C-205) · 하루 시작 (오른쪽)은 한 줄에
	row.add_theme_constant_override("separation", 6)
	foot.add_child(row)
	if not _t.realm_money:
		var said: Label = _label(row, "품삯", 15, CozyTheme.INK2)
		said.autowrap_mode = TextServer.AUTOWRAP_OFF
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for key: String in WageLedger.PAY_NAMES if not _t.realm_money else {}:  # 새 이야기: 새벽엔 「오늘 살림 −n」 한 줄만, 품삯 지침은 금고 창에서
		var on: bool = w.pay_rule == key
		var chip: Button = _button(row, "LedgerPay_" + key, ("✓ " if on else "") + String(WageLedger.PAY_NAMES[key]), func() -> void:
			w.pay_rule = key
			show_ledger(then))
		chip.tooltip_text = pay_tip(_t, key)
		if on:
			chip.add_theme_stylebox_override("normal", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 6.0))
	if not short and w.pay_rule == "bonus" and extra <= 0 and w.bonus_cost(d) > 0:
		var poor: Label = _label(row, "금고가 모자라 오늘은 정액", 13, CozyTheme.ROSE)
		poor.name = "LedgerPoor"
		poor.autowrap_mode = TextServer.AUTOWRAP_OFF
		poor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	if not short:
		_go = _button(row, "LedgerGo", "하루 시작", func() -> void: _settle("pay", then))
		_go.custom_minimum_size = Vector2(180, 42)
		_go.add_theme_font_size_override("font_size", 18)
		CozyTheme.style_button(_go, CozyTheme.MINT)
		return
	var debt: Button = _button(row, "LedgerDebt", "외상" if int(d.empire) + int(d.empire_debt) == 0 else "품삯 먼저", func() -> void: _settle("debt", then))
	debt.tooltip_text = "낼 수 있는 만큼 내고 (유지비 먼저) 나머지는 빚으로. 못 받은 사람 기분 %d · 의심 +%d\n빚이 생긴 지 %d일째 새벽에도 남아 있으면 태업" % [_t.rules.wage_unpaid_mood, _t.rules.wage_unpaid_suspicion, _t.rules.strike_after_days]
	if int(d.empire) + int(d.empire_debt) > 0:  # 제국 세금도 있는 날 (C-308): 무엇부터 낼지
		debt.tooltip_text = "유지비와 품삯을 먼저 주고 제국 세금은 남는 만큼만.\n세금이 밀리면 의심 +%d, 내일 새벽에도 남으면 세리가 창고에서 물건으로 가져감 (먹을 것은 빼고)" % _t.rules.empire_short_suspicion
	if int(d.empire) + int(d.empire_debt) > 0 and not _t.realm_money:
		var tax: Button = _button(row, "LedgerEmpire", "세금 먼저", func() -> void: _settle("empire", then))
		tax.custom_minimum_size = Vector2(150, 42)
		tax.tooltip_text = "유지비와 제국 세금을 먼저 내고 품삯은 남는 만큼만.\n못 받은 사람 기분 %d · 의심 +%d, 빚이 생긴 지 %d일째 새벽에도 남아 있으면 태업" % [_t.rules.wage_unpaid_mood, _t.rules.wage_unpaid_suspicion, _t.rules.strike_after_days]
	var squeeze: Button = _button(row, "LedgerSqueeze", "피의 압박", func() -> void: _settle("squeeze", then))
	squeeze.tooltip_text = "「…품삯 얘기를 꺼낸 자는 영주님 침실로 오라 하셨습니다.」\n오늘 품삯과 빚을 없앰 · 저울 %d · 품삯 받는 영지민 기분 %d (3일). 유지비는 낼 수 있는 만큼" % [_t.rules.wage_squeeze_scale, _t.rules.wage_squeeze_mood]
	for b: Button in [debt, squeeze]:
		b.custom_minimum_size = Vector2(150, 42)


## 품삯 지침 칩의 툴팁 (결산 창 · 금고 창)
static func pay_tip(t: TerritoryLogic, key: String, on_day: int = -1) -> String:
	var r: TerritoryRules = t.rules
	return "하루 품삯 %d (한 번 정하면 이어짐)" % t.wages.pay_total(key, on_day) + String({
		"cut": "\n품삯 받는 영지민 기분 %d (★1은 그대로) · 관리인 충성 %d" % [r.wage_cut_mood, r.wage_cut_mood],
		"bonus": "\n품삯 받는 영지민 기분 +%d · 관리인 충성 +%d · %d일 이어질 때마다 저울 %+d\n금고가 모자란 날은 정액만" % [r.wage_bonus_mood, r.wage_bonus_mood, r.wage_bonus_days, r.wage_bonus_scale]}.get(key, ""))


func _settle(choice: String, then: Callable) -> void:
	_go = null
	for line in _t.wages.settle(choice):
		_said(line)
	alerts.clear()
	_close_look()
	scene._report_box.visible = false
	scene._refresh()
	then.call()


## ui_accept (Enter · Space): 「하루 시작」. 눌렀으면 true
func accept() -> bool:
	if not is_instance_valid(_go) or not _go.is_visible_in_tree():
		return false
	_go.pressed.emit()
	return true


# ── 태업 사건 창 ──────────────────────────────────────

func show_strike() -> void:
	var w: WageLedger = _t.wages
	var leader: Dictionary = _t.book.by_id(int(w.strike.leader))
	var names: Array = w.strikers().map(func(p: Dictionary) -> String: return String(p.name))
	var debt: int = w.total_debt()
	var box: VBoxContainer = _box()
	_label(box, "낮 사건 · 태업 ✊", 20, FirstDaysUi.PURPLE)
	_label(box, "%s %s에 모여 섰습니다. (%s)\n%s: 「손은 둘인데 품삯은 이틀째 하나도 없습니다.」" % ["일을 멈춘 영지민이", "광장" if not scene._plaza().is_empty() else "영주 집 앞", " · ".join(names), leader.get("name", "앞장선 사람")], 14)
	var pay: Button = _button(box, "StrikePay", "밀린 품삯을 다 준다  (금화 %d · 모인 사람 기분 +%d)" % [debt, _t.rules.strike_pay_mood], _answer.bind("pay"))
	pay.disabled = _t.gold < debt
	if pay.disabled:
		pay.tooltip_text = "금화가 모자랍니다"
	_button(box, "StrikeRest", "하루 쉬게 한다  (오늘 일 안 함 · 빚은 그대로 · 저울 +%d)" % _t.rules.strike_rest_scale, _answer.bind("rest"))
	var gallows: bool = _t.count_built("gallows") > 0
	_button(box, "StrikeShow", "%s  (바로 일터로 · 저울 %d · 모인 사람 기분 %d)" % ["교수대 구경" if gallows else "본보기로 꾸짖는다", _t.rules.strike_gallows_scale if gallows else _t.rules.strike_scold_scale, _t.rules.strike_gallows_mood], _answer.bind("show"))


func _answer(choice: String) -> void:
	_said(_t.wages.answer_strike(choice))
	scene._report_box.visible = false
	scene._refresh()


# ── 건물 창: 징세소 세율 · 선술집 구인 공고 ───────────

func tax_section() -> Control:
	var w: WageLedger = _t.wages
	var r: TerritoryRules = _t.rules
	var col := VBoxContainer.new()
	col.name = "TaxRate"
	_label(col, "세율" if not _t.realm_money else "내다 파는 양", 14, CozyTheme.INK)
	var row := HFlowContainer.new()
	col.add_child(row)
	var keep: String = w.rate
	for key: String in w.rate_names():
		var per_day: float = w.tax_per_day(key)
		var chip: Button = _button(row, "Tax_" + key, String(w.rate_names()[key]), func() -> void:
			w.rate = key
			scene._refresh())
		CozyTheme.style_button(chip, CozyTheme.PEACH, 5.0)
		chip.disabled = keep == key or scene._day_done
		chip.tooltip_text = ("일하는 사람 %d명 · 하루 약 +%d" % [_t.book.people.filter(func(p: Dictionary) -> bool: return String(p.job) != "idle").size(), roundi(per_day)] if _t.realm_money else "영지민 %d명 · 하루 약 +%d" % [_t.book.people.size(), roundi(per_day)]) + String({"light": "\n%d일 이어지면 저울 +%d" % [r.tax_light_days, r.tax_light_scale],
			"heavy": "\n매일 저울 %d · 영지민 모두 기분 %d 「%s」" % [r.tax_heavy_scale, r.tax_heavy_mood, "쓸 것까지 내다 팖" if _t.realm_money else "세금이 무거움"]}.get(key, ""))
		if keep == key:
			chip.text = "✓ " + chip.text
			chip.add_theme_stylebox_override("disabled", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 5.0))
			chip.add_theme_color_override("font_disabled_color", CozyTheme.INK)
	return col


func notice_section() -> Control:
	var gate: GateLogic = _t.gate
	var r: TerritoryRules = _t.rules
	var col := VBoxContainer.new()
	col.name = "HireNotice"
	_label(col, "구인 공고 (하루 한 번)" if gate.notice_limit() == 1 else "구인 공고 (오늘 %d / %d번)" % [gate.notices_today(), gate.notice_limit()], 14, CozyTheme.INK)
	var pick := OptionButton.new()
	pick.name = "NoticeSkill"
	pick.focus_mode = Control.FOCUS_NONE
	pick.add_item("솜씨 안 고름")
	var ids: Array[String] = [""]
	for id: String in ResidentBook.SKILL_IDS:
		pick.add_item("%s ★2 이상 한 명 (+%d)" % [_t.book.table.skills.get(id, id), r.hire_notice_skill_cost])
		ids.append(id)
	pick.select(maxi(ids.find(_notice_skill), 0))
	pick.item_selected.connect(func(i: int) -> void:
		_notice_skill = ids[i]
		scene._refresh())
	col.add_child(pick)
	var why: String = gate.notice_block(_notice_skill)
	var post: Button = _button(col, "NoticePost", "구인 공고 (금화 %d)" % gate.notice_cost(_notice_skill), func() -> void:
		_said(gate.post_notice(_notice_skill))
		scene._refresh())
	CozyTheme.style_button(post, CozyTheme.PEACH)
	post.disabled = why != "" or scene._day_done
	var people: Array[int] = gate.notice_people(gate.notices_today())
	post.tooltip_text = why if why != "" else "%d시간 안에 갈림길에 지원자 %d~%d명. %d%%는 숙련 지원자 (계약금 %d)" % [r.hire_notice_hours, people[0], people[1], roundi(gate.notice_skilled() * 100), r.skilled_signing_fee]
	if gate.notice_at >= 0 and gate.notice_day == _t.day:
		_label(col, "공고를 붙였습니다. 곧 갈림길에 사람이 옵니다.", 13, CozyTheme.INK2)
	return col
