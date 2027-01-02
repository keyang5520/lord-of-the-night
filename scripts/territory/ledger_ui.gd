class_name LedgerUi
extends RefCounted
## 금화 장부 화면 (C-186, screens.md 「새벽 결산 창」): 새벽 결산 창 · 태업 사건 창 · 징세소 세율 칩 · 선술집 구인 공고.
## 계산은 WageLedger · GateLogic. 창은 영지 화면의 보고 창(_report_box)을 빌려 씀 (떠 있는 동안 시계가 멈춤).

const SEBAS_RICH: String = "간밤의 사냥과 낮의 땀방울이 꽤 짭짤했습니다, 아가씨. 햇빛만 피하신다면 완벽한 아침이군요."
const SEBAS_THIN: String = "금고가 조금 홀쭉해졌습니다만, 아직 영지민들의 목덜미만큼 바싹 마르진 않았습니다."
const SEBAS_SHORT: String = "불길한 소식입니다, 아가씨. 금고 바닥에서 쥐들이 굶어 죽는 소리가 들립니다."

## 창 너비: 결산 창 · 그 밖의 창
const LEDGER_WIDTH: float = 760.0
const BOX_WIDTH: float = 520.0
## 소식 줄의 그림: 바로가기 종류 → icons (없으면 쪽지)
const NEWS_ICONS: Dictionary = {"defense": "arrowhead", "deploy": "arrowhead", "lower": "suspicion", "person": "servants", "home": "house", "repair": "repair", "prison": "servants",
	"oath": "blood", "companions": "companion", "party": "companion", "shut": "fear", "gate": "servants", "market": "gold"}

var scene: TerritoryScene
var _t: TerritoryLogic
## 결산 창의 「하루 시작」 (고르는 버튼 둘일 땐 null → ui_accept가 안 먹음)
var _go: Button = null
var _notice_skill: String = ""
## 어젯밤 문장 (C-203): 챙길 일 카드 (DawnAlerts) · 의심 내역 한 줄 · 저울 내역 한 줄
var alerts: Array[Dictionary] = []
## [자세히]를 펼쳤나 (소식 자리에 돈 내역) · 결산 창이 떠 있나 · 어두운 뒤 배경 · 하루를 시작한 뒤 갈 곳
var _detail_open: bool = false
var _open: bool = false
var _dim: ColorRect = null
var _goto: Callable = Callable()
var _sus_line: String = ""
var _scale_line: String = ""


func _init(p_scene: TerritoryScene, territory: TerritoryLogic) -> void:
	scene = p_scene
	_t = territory


func _box() -> VBoxContainer:
	TownWindows.make_room(scene)
	var box: VBoxContainer = scene.report_box
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	box.custom_minimum_size.x = BOX_WIDTH
	box.visible = true
	scene.report_panel.set_anchors_and_offsets_preset.call_deferred(Control.PRESET_CENTER)  # 떠 있는 채 다시 채우면 옛 크기 · 자리에 남아서, 새 내용 크기로 다시 가운데에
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
		scene.add_event(text)
		scene.prompt.text = text


# ── 새벽 결산 창 ──────────────────────────────────────

## 장부 한 줄: [그림] 이름 … ±금화. 0인 줄은 안 그림. 마우스를 올리면 내역
func _row(box: Container, id: String, icon: String, text: String, amount: int, list: Array = [], color: Color = CozyTheme.INK) -> void:
	var row := DayKit.row(6)
	row.name = id
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = tip_of(list) if not list.is_empty() else ""
	row.add_child(DayKit.picture(PixelArt.icon(icon), 16.0))
	var left := DayKit.text(text, DayKit.NOTE, color)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var right := DayKit.text(VaultWindow.signed(amount), DayKit.BODY, DayKit.change_color(amount) if color != ShopLook.CREAM else (VaultWindow.PLUS if amount > 0 else (VaultWindow.MINUS if amount < 0 else color)))  # 어두운 판 위면 밝은 초록 · 분홍
	right.name = "Amount"
	row.add_child(right)
	box.add_child(row)


## 내역 툴팁: [이름, 금화] 한 줄씩. 셋째 글이 있으면 그대로 (★별 품삯 「★1 9명 × 1 = 9」, C-317)
static func tip_of(list: Array) -> String:
	var tips: PackedStringArray = []
	for item: Array in list:
		tips.append(String(item[2]) if item.size() > 2 else "%s  %d" % [item[0], int(item[1])])
	return "\n".join(tips) if not tips.is_empty() else "없음"


static func detail(flow: Dictionary, line: String) -> Array:
	var list: Array = []
	var d: Dictionary = (flow.detail as Dictionary).get(line, {})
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
		elif _scale_line == "" and line.begins_with(FearText.LINE_HEAD) and line.contains("→"):
			_scale_line = line


## 매 프레임 (영지 화면): 뒤 배경 어둡게 · 「하루 시작」 뒤 면접 · 알현까지 끝나면 카드에서 고른 곳으로
func tick() -> void:
	if _open and not scene.report_box.visible:
		_close_look()
	if _goto.is_valid() and not scene.report_box.visible and not scene.modal_up() and not is_instance_valid(scene.talk):
		var go: Callable = _goto
		_goto = Callable()
		go.call()


## 결산 창 모양 (넓게 · 안 비치게 · 뒤는 어둡게) ↔ 다른 보고 창 모양
func _open_look() -> void:
	_open = true
	scene.report_panel.add_theme_stylebox_override("panel", CozyTheme.window(6.0))
	scene.report_box.custom_minimum_size.x = LEDGER_WIDTH
	if _dim == null:
		_dim = ColorRect.new()
		_dim.name = "LedgerDim"
		_dim.color = Color(0.04, 0.03, 0.07, 0.72)
		_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scene.report_panel.add_sibling(_dim)
		scene.report_panel.get_parent().move_child(_dim, scene.report_panel.get_index())
	_dim.visible = true


func _close_look() -> void:
	_open = false
	if _dim != null:
		_dim.visible = false
	scene.report_panel.add_theme_stylebox_override("panel", CozyTheme.window(12.0))
	scene.report_box.custom_minimum_size.x = BOX_WIDTH


## 카드의 바로가기 [글, 툴팁, 하루를 시작하고 가나, 할 일]. 없으면 빈 배열
func _shortcut(a: Dictionary) -> Array:
	var run: RunState = scene.the_run
	match String(a.go):
		"deploy":  # 포위된 거점: 출전 위치를 그 자리에서 정함 (창은 그대로)
			var site: String = String(run.baron_front.siege.get("site", "")) if run != null else ""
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
			return ["의심 낮추기", "영주 집 서재로 (헌금 · 마녀 재판 …)", true, func() -> void: scene.tabs.open("library")]
		"person":
			for p in _t.book.people:
				if String(p.name) == String(a.name):
					var id: int = int(p.id)
					return ["만나 보기", "%s의 상태창으로" % p.name, true, func() -> void: scene.select_person("p:%d" % id)]
		"repair":
			for b in _t.buildings:
				if String(b.get("damaged", "")) != "":
					var uid: int = int(b.uid)
					return ["고치러 가기", "부서진 건물로", true, func() -> void: scene.focus_building(uid)]
		"prison", "oath":
			var view: String = String(a.go)
			return ["감옥 보기" if view == "prison" else "서약하기", "", true, func() -> void: scene.open_view(view)]
		"companions", "party":
			var page: String = String(a.go)
			if page == "companions":  # 큰 창 동료 탭 (C-238)
				return ["동료 보기", "", true, func() -> void: scene.open_people("hunter")]
			return ["파티 보기", "", true, func() -> void: scene.lord_menu.open(page)]
	return []


## 오늘 알 것 모두, 급한 것부터: 어젯밤 문장에서 고른 일 → 겁에 질린 사람 → 면접 온 사람 → 상인이 찾는 것. [{title, sub, tag, go, line}]
func _all_news() -> Array[Dictionary]:
	var list: Array[Dictionary] = alerts.duplicate()
	var shut: int = _t.secret.shut_count()
	if shut > 0:
		list.append({"title": "%d명이 겁에 질려 오늘 쉽니다" % shut, "sub": "%s을 낮추면 줄어듦" % _t.secret.gauge_name(), "go": "shut"})
	var gate: GateLogic = _t.gate  # 면접을 여기서 열지는 않음: 창을 닫을 때 그대로 (after_dawn)
	var guests: int = gate.waiting() + gate.offers.keys().filter(func(id: String) -> bool: return gate.gate_day != _t.day and gate.companion_due(id)).size()
	if _t.day > 1 and guests > 0:
		list.append({"title": "갈림길에 %d명이 찾아왔습니다" % guests, "sub": "종을 누르면 면접", "go": "gate"})
	var market: MarketLogic = _t.shop.market
	if market.news() != "":  # 시세가 바뀐 날 · 장날 (C-187)
		var fresh: bool = market.start_day == _t.day
		var wanted: String = BattleTypes.josa(Goods.title(String(market.wanted[0].id)), "과", "와") + " " + BattleTypes.josa(Goods.title(String(market.wanted[1].id)), "을", "를") if fresh else BattleTypes.josa(Goods.title(String(market.fair_extra.id)), "을", "를")
		var notes: PackedStringArray = []
		if int(market.fair_extra.get("day", -1)) == _t.day:
			notes.append("오늘은 장날")
		if String(market.contract.get("state", "")) == "offered":
			notes.append("계약 제안 있음")
		list.append({"title": "상인이 %s 찾습니다" % wanted, "sub": " · ".join(notes), "go": "market", "line": market.news()})
	return list


## 소식 줄: 그림 · 무슨 일 · 덧붙임 … 바로가기. 셋까지, 나머지는 툴팁 · 사건 기록
func _news(box: Container, list: Array[Dictionary], short: bool, then: Callable) -> void:
	var most: int = _t.rules.ledger_alert_lines
	for a: Dictionary in list.slice(0, most):
		var row := DayKit.row(10)
		row.name = "LedgerMarket" if String(a.go) == "market" else "LedgerAlert"
		row.custom_minimum_size.y = 34.0
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.tooltip_text = String(a.get("line", ""))
		box.add_child(row)
		row.add_child(DayKit.picture(PixelArt.icon(String(NEWS_ICONS.get(String(a.go), "orders"))), 24.0))
		if String(a.get("tag", "")) != "":
			row.add_child(DayKit.badge(a.tag, CozyTheme.PINK, CozyTheme.ROSE))
		var title := DayKit.text(a.title, DayKit.BODY)
		title.name = "Text"
		row.add_child(title)
		var sub := DayKit.text(a.sub, DayKit.NOTE, CozyTheme.INK2)
		sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sub.clip_text = true
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(sub)
		var cut: Array = _shortcut(a)
		if cut.is_empty():
			continue
		var button: Button = DayKit.button(String(cut[0]), "plain", func() -> void:
			if bool(cut[2]):
				_goto = cut[3]
				_settle("pay", then)
			else:
				(cut[3] as Callable).call()
				show_ledger(then), "Go_" + String(a.go))
		button.add_theme_font_size_override("font_size", DayKit.NOTE)
		button.custom_minimum_size = Vector2(96, 30)
		button.tooltip_text = String(cut[1]) + ("\n(하루를 시작하고 갑니다)" if bool(cut[2]) else "")
		button.disabled = not (cut[3] as Callable).is_valid() or (bool(cut[2]) and short)
		if bool(cut[2]) and short:
			button.tooltip_text = "품삯을 어떻게 할지 먼저 골라 주세요 (아래 단추)"
		row.add_child(button)
	if list.size() > most:
		var more := DayKit.text("그 밖에 %d가지" % (list.size() - most), DayKit.NOTE, CozyTheme.INK2)
		more.name = "LedgerMore"
		more.mouse_filter = Control.MOUSE_FILTER_STOP
		more.tooltip_text = "\n".join(list.slice(most).map(func(a: Dictionary) -> String: return "· " + String(a.title)))
		box.add_child(more)


## [자세히]: 어제 | 오늘 나갈 돈, 두 쪽으로 (줄에 마우스 = 누구 · 얼마). 0인 줄은 숨김
func _money(box: Container, y: Dictionary, d: Dictionary, extra: int) -> void:
	var pages := DayKit.row(28)
	box.add_child(pages)
	var lists: Array[Array] = [
		["어제", [
			["RowTax", "iron", "장부소에서 판 돈", int(y.tax), detail(y, "tax")],
			["RowSale", "gold", "상점에 판 돈", int(y.sale), detail(y, "sale")],
			["RowContract", "orders", "상인 계약", int(y.contract), detail(y, "contract")],  # C-187
			["RowOther", "special", "의뢰 · 밤 전리품", int(y.other), detail(y, "other")],
			["RowSpentAll", "craft", "짓기 · 연구 · 산 것", -int(y.spent), detail(y, "spent")]]],
		["오늘 나갈 돈", [
			["RowWages", "servants", "영지민 품삯 (%d명)" % int(d.wage_count), -int(d.wages), d.wage_list],
			["RowSups", "companion", "관리인 품삯 (%d명)" % (d.sup_list as Array).size(), -int(d.sups), d.sup_list],
			["RowUpkeep", "house", "큰 건물 유지비 (%d채)" % (d.upkeep_list as Array).size(), -int(d.upkeep), d.upkeep_list],
			["RowEmpire", "royal_medal", "제국 세금 (%d명)" % _t.book.people.size(), -int(d.empire), [["영지민 한 명당 하루 금화 %d" % _t.rules.empire_tax_per_resident, d.empire]]],  # C-308
			["RowEmpireDebt", "royal_medal", "밀린 제국 세금", -int(d.empire_debt), [["내일 새벽에도 남으면 창고에서 물건으로", d.empire_debt]]],
			["RowDebt", "orders", "밀린 품삯", -int(d.debt), d.debt_list],
			["RowBonus", "gold", "웃돈 +50%", -extra, [["품삯에 얹는 돈", extra]]]]]]
	for page: Array in lists:
		var col := DayKit.column(3)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages.add_child(col)
		col.add_child(DayKit.text(page[0], DayKit.BODY, CozyTheme.INK2))
		for r: Array in page[1]:
			if int(r[3]) != 0:
				_row(col, r[0], r[1], r[2], r[3], r[4])
		if col.get_child_count() == 1:
			col.add_child(DayKit.text("없음", DayKit.NOTE, CozyTheme.INK3))


## 작은 게이지 하나: [그림] 이름 값 ▲바뀐 만큼 / 막대
func _gauge(box: Container, id: String, icon: String, title: String, value: String, change: Array, ratio: float, color: Color, tip: String) -> void:
	var col := DayKit.column(3)
	col.name = id
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.mouse_filter = Control.MOUSE_FILTER_STOP
	col.tooltip_text = tip
	box.add_child(col)
	var line := DayKit.row(5)
	col.add_child(line)
	line.add_child(DayKit.picture(PixelArt.icon(icon), 16.0))
	var name_label := DayKit.text(title, DayKit.NOTE, CozyTheme.INK2)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name_label)
	var now := DayKit.text(value, DayKit.NOTE)
	now.name = "Value"
	line.add_child(now)
	var moved := DayKit.text(change[0], DayKit.NOTE, change[1])
	moved.name = "Change"
	moved.visible = moved.text != ""
	line.add_child(moved)
	col.add_child(DayKit.bar(clampf(ratio, 0.0, 1.0), 1.0, color, 8.0))


func _gauges(box: Container) -> void:
	var line := DayKit.row(28)
	box.add_child(line)
	var sus: int = _change(_sus_line)
	_gauge(line, "LedgerSuspicion", "suspicion", _t.secret.gauge_name(), str(_t.suspicion), [_arrow(sus), CozyTheme.ROSE if sus > 0 else CozyTheme.LEAF], _t.suspicion / 100.0, CozyTheme.ROSE, _sus_line if _sus_line != "" else _t.secret.stage_name())
	var fear: int = FearText.shown(_t.rule_scale)
	_gauge(line, "LedgerScale", "fear", "공포", FearText.num(_t.rule_scale), [_arrow(_change(_scale_line)), CozyTheme.INK2], absf(fear) / 100.0, CozyTheme.GRAPE if fear >= 0 else CozyTheme.LEAF, _scale_line if _scale_line != "" else _t.secret.scale_name())
	var need: int = _t.food_need()
	_gauge(line, "LedgerFood", "food", "식량", "%d / %d" % [_t.food, need], ["모자람" if _t.food < need else "", CozyTheme.BAD], float(_t.food) / maxf(need, 1.0), CozyTheme.ROSE if _t.food < need else CozyTheme.LEAF, "오늘 먹을 양 약 %d" % need)


## 내역 줄 「의심 42 → 47 …」의 바뀐 만큼
static func _change(line: String) -> int:
	var hit: RegExMatch = RegEx.create_from_string("([+-]?\\d+) → ([+-]?\\d+)").search(line.replace("−", "-"))
	return int(hit.get_string(2)) - int(hit.get_string(1)) if hit != null else 0


static func _arrow(change: int) -> String:
	return "" if change == 0 else "%s%d" % ["▲" if change > 0 else "▼", absi(change)]


static func pad(child: Control, x: int, y: int) -> MarginContainer:
	var m := MarginContainer.new()
	for side: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, x)
	for side: String in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, y)
	m.add_child(child)
	return m


## 06:00, 귀환 정산 다음에 바로 (면접 · 알현보다 먼저, C-203). 낼 것도 챙길 일도 없으면 바로 then
## 위 = 큰 수 하나 「금고 220 → 137」과 돈 줄 셋 · 가운데 = 오늘 알 것 셋 ([자세히]면 돈 내역) · 그 아래 작은 게이지 셋 · 맨 아래 = 하루 시작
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
	var words: String = SEBAS_SHORT if short else (SEBAS_RICH if income >= out else SEBAS_THIN)
	var head: PanelContainer = DayKit.header("%d일 새벽" % _t.day, PixelArt.character("sebas"), CozyTheme.PINK, "", Callable(), "「%s」" % words)
	var said := head.find_child("Note", true, false) as Label
	said.name = "LedgerSebas"
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(head)
	var page := DayKit.column(12)
	page.name = "LedgerPage"
	box.add_child(pad(page, 16, 10))
	page.add_child(_safe(income, int(y.spent), out, short))
	var middle := DayKit.column(6)
	page.add_child(middle)
	var news: Array[Dictionary] = _all_news()
	if _detail_open:
		_money(middle, y, d, extra)
	elif not news.is_empty():
		_news(middle, news, short, then)
	page.add_child(HSeparator.new())
	_gauges(page)
	page.add_child(_foot(d, extra, short, then))


## 큰 수 하나: 궤짝 · 「220 → 137」 · 오른쪽에 번 돈 · 쓴 돈 · 나갈 돈
func _safe(income: int, spent: int, out: int, short: bool) -> Control:
	var panel: PanelContainer = WoodWindow.plaque(10.0)
	var line := DayKit.row(16)
	panel.add_child(line)
	line.add_child(WoodWindow.chest(_t.gold - out))
	var words := DayKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	words.add_child(DayKit.text("금고가 모자랍니다" if short else "오늘 나갈 돈을 내고 나면", DayKit.NOTE, Color("e8d0b8")))
	var safe: Label = WoodWindow.number("%d → %d" % [_t.gold, _t.gold - out] if not short else "%d 모자람" % (out - _t.gold), 48, Color("ff8a98") if short else ShopLook.GOLD)
	safe.name = "LedgerSafe"
	words.add_child(safe)
	var rows := DayKit.column(5)
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.custom_minimum_size.x = 210.0
	line.add_child(rows)
	_row(rows, "RowIncome", "gold", "어제 번 돈", income, [], ShopLook.CREAM)
	_row(rows, "RowSpent", "craft", "어제 쓴 돈", -spent, detail(_t.wages.yesterday, "spent"), ShopLook.CREAM)
	_row(rows, "RowOut", "servants", "오늘 나갈 돈", -out, [], ShopLook.CREAM)
	return panel


## 맨 아래: [자세히] … [하루 시작]. 모자란 날은 고르기 둘, 누르면 어떻게 되는지 단추 위에 한 줄씩
func _foot(d: Dictionary, extra: int, short: bool, then: Callable) -> Control:
	var w: WageLedger = _t.wages
	var box := DayKit.column(4)
	var row := DayKit.row()
	var more := DayKit.button("접기 ▴" if _detail_open else "자세히 ▾", "plain", func() -> void:
		_detail_open = not _detail_open
		show_ledger(then), "LedgerDetail")
	more.size_flags_vertical = Control.SIZE_SHRINK_END
	more.add_theme_font_size_override("font_size", DayKit.NOTE)
	row.add_child(more)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	box.add_child(row)
	if not short:
		if w.pay_rule == "bonus" and extra <= 0 and w.bonus_cost(d) > 0:
			var poor := DayKit.text("금고가 모자라 오늘은 정액", DayKit.NOTE, CozyTheme.BAD)
			poor.name = "LedgerPoor"
			row.add_child(poor)
		_go = DayKit.button("하루 시작", "main", func() -> void: _settle("pay", then), "LedgerGo")
		_go.tooltip_text = "Enter · Space"
		_go.custom_minimum_size.x = 190.0
		row.add_child(_go)
		return box
	var taxed: bool = int(d.empire) + int(d.empire_debt) > 0  # 제국 세금도 있는 날 (C-308): 무엇부터 낼지
	var choices: Array[Array] = [
		["LedgerDebt", "품삯 먼저" if taxed else "외상", "세금이 밀리면 의심 +%d" % _t.rules.empire_short_suspicion if taxed else "못 받은 사람 기분 %d · 의심 +%d" % [_t.rules.wage_unpaid_mood, _t.rules.wage_unpaid_suspicion], "debt",
			"유지비와 품삯을 먼저 주고 제국 세금은 남는 만큼만.\n내일 새벽에도 밀려 있으면 세리가 창고에서 물건으로 가져감 (먹을 것은 빼고)" if taxed
			else "낼 수 있는 만큼 내고 (유지비 먼저) 나머지는 빚으로.\n빚이 생긴 지 %d일째 새벽에도 남아 있으면 태업" % _t.rules.strike_after_days],
		["LedgerSqueeze", "피의 압박", "%s · 영지민 기분 %d (3일)" % [FearText.gauge(_t.rules.wage_squeeze_scale), _t.rules.wage_squeeze_mood], "squeeze",
			"「…품삯 얘기를 꺼낸 자는 영주님 침실로 오라 하셨습니다.」\n오늘 품삯과 빚을 없앰. 유지비는 낼 수 있는 만큼"]]
	for c: Array in choices:
		var col := DayKit.column(2)
		var note := DayKit.text(c[2], DayKit.NOTE, CozyTheme.INK2)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(note)
		var choice: String = c[3]
		var b := DayKit.button(c[1], "main" if choice == "debt" else "danger", func() -> void: _settle(choice, then), c[0])
		b.add_theme_font_size_override("font_size", DayKit.HEAD)
		b.custom_minimum_size = Vector2(190, 42)
		b.size_flags_horizontal = Control.SIZE_FILL
		b.tooltip_text = c[4]
		col.add_child(b)
		row.add_child(col)
	return box


## 품삯 지침 칩의 툴팁 (결산 창 · 금고 창)
static func pay_tip(t: TerritoryLogic, key: String, on_day: int = -1) -> String:
	var r: TerritoryRules = t.rules
	return "하루 품삯 %d (한 번 정하면 이어짐)" % t.wages.pay_total(key, on_day) + String({
		"cut": "\n품삯 받는 영지민 기분 %d (★1은 그대로) · 관리인 충성 %d" % [r.wage_cut_mood, r.wage_cut_mood],
		"bonus": "\n품삯 받는 영지민 기분 +%d · 관리인 충성 +%d · %d일 이어질 때마다 %s\n금고가 모자란 날은 정액만" % [r.wage_bonus_mood, r.wage_bonus_mood, r.wage_bonus_days, FearText.gauge(r.wage_bonus_scale)]}.get(key, ""))


func _settle(choice: String, then: Callable) -> void:
	_go = null
	for line in _t.wages.settle(choice):
		_said(line)
	alerts.clear()
	_close_look()
	scene.report_box.visible = false
	scene.refresh()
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
	var r: TerritoryRules = _t.rules
	var leader: Dictionary = _t.book.by_id(int(w.strike.leader))
	var names: Array = w.strikers().map(func(p: Dictionary) -> String: return String(p.name))
	var debt: int = w.total_debt()
	var box: VBoxContainer = _box()
	var place: String = "광장" if not scene.plaza_cell().is_empty() else "영주 집 앞"
	box.add_child(DayKit.header("태업", PixelArt.icon("fear"), CozyTheme.PINK, "", Callable(), "일을 멈춘 영지민이 %s에 모여 섰습니다" % place))
	var page := DayKit.column()
	box.add_child(pad(page, 12, 8))
	var who := DayKit.row(10)
	page.add_child(who)
	who.add_child(DayKit.slot(PixelArt.servant(int(leader.get("id", 0)), String(leader.get("gender", ""))), 64.0))
	var words := DayKit.column(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_child(words)
	words.add_child(DayKit.text("%s: 「손은 둘인데 품삯은 이틀째 하나도 없습니다.」" % leader.get("name", "앞장선 사람"), DayKit.BODY, CozyTheme.INK, BOX_WIDTH - 110.0))
	words.add_child(DayKit.text("모인 사람: " + " · ".join(names), DayKit.NOTE, CozyTheme.INK2, BOX_WIDTH - 110.0))
	var poor: bool = _t.gold < debt
	_choice(page, "StrikePay", "gold", "밀린 품삯 %d을 다 준다" % debt, "금화가 모자랍니다 (지금 %d)" % _t.gold if poor else "모인 사람 기분 +%d" % r.strike_pay_mood, "pay", poor)
	_choice(page, "StrikeRest", "fatigue", "하루 쉬게 한다", "오늘 일 안 함 · 빚은 그대로 · %s" % FearText.gauge(r.strike_rest_scale), "rest")
	var gallows: bool = _t.count_built("gallows") > 0
	_choice(page, "StrikeShow", "fear", "교수대를 구경시킨다" if gallows else "본보기로 꾸짖는다", "바로 일터로 · %s · 모인 사람 기분 %d" % [FearText.gauge(r.strike_gallows_scale if gallows else r.strike_scold_scale), r.strike_gallows_mood], "show")


## 고르기 한 줄: 그림 · 할 일 · 그러면 어떻게 되는지 (못 고르면 까닭을 붉게)
func _choice(box: Container, id: String, icon: String, title: String, effect: String, answer: String, off: bool = false) -> void:
	var b: Button = DayKit.pick_card(false, _answer.bind(answer), id, CozyTheme.PAPER2)
	b.toggle_mode = false
	b.disabled = off
	b.custom_minimum_size.y = 56.0
	var line := DayKit.row(12)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
	b.add_child(line)
	line.add_child(DayKit.picture(PixelArt.icon(icon), 32.0))
	var words := DayKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	words.add_child(DayKit.text(title, DayKit.BODY, CozyTheme.INK3 if off else CozyTheme.INK))
	words.add_child(DayKit.text(effect, DayKit.NOTE, CozyTheme.BAD if off else CozyTheme.INK2))
	DayKit.let_through(b)
	box.add_child(b)


func _answer(choice: String) -> void:
	_said(_t.wages.answer_strike(choice))
	scene.report_box.visible = false
	scene.refresh()


# ── 건물 창: 징세소 세율 · 선술집 구인 공고 ───────────

func tax_section() -> Control:
	var w: WageLedger = _t.wages
	var r: TerritoryRules = _t.rules
	var col: VBoxContainer = DayKit.column(5)
	col.name = "TaxRate"
	col.add_child(PersonLook.rule())
	col.add_child(WorkSide.head_row("내다 파는 양", "하루 약 금화 +%d" % roundi(w.tax_per_day(w.rate))))
	var list: Array[Dictionary] = []
	for key: String in w.rate_names():
		list.append({"id": key, "text": String(w.rate_names()[key]), "tip": ("일하는 사람 %d명 · 하루 약 +%d" % [_t.book.people.filter(func(p: Dictionary) -> bool: return String(p.job) != "idle").size(), roundi(w.tax_per_day(key))]) + String({"light": "\n%d일 이어지면 %s" % [r.tax_light_days, FearText.gauge(r.tax_light_scale)],
			"heavy": "\n매일 %s · 영지민 모두 기분 %d 「%s」" % [FearText.gauge(r.tax_heavy_scale), r.tax_heavy_mood, "쓸 것까지 내다 팖"]}.get(key, ""))})
	col.add_child(WorkSide.pick_row(list, w.rate, "Tax_", scene.day_done, func(key: String) -> void:
		w.rate = key
		scene.refresh()))
	return col


func notice_section() -> Control:
	var gate: GateLogic = _t.gate
	var r: TerritoryRules = _t.rules
	var col: VBoxContainer = DayKit.column(5)
	col.name = "HireNotice"
	col.add_child(PersonLook.rule())
	col.add_child(WorkSide.head_row("구인 공고", "오늘 %d / %d번" % [gate.notices_today(), gate.notice_limit()]))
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
		scene.refresh())
	pick.add_theme_font_size_override("font_size", 13)
	col.add_child(pick)
	var why: String = gate.notice_block(_notice_skill)
	var post: Button = _button(col, "NoticePost", "공고 붙이기 (금화 %d)" % gate.notice_cost(_notice_skill), func() -> void:
		_said(gate.post_notice(_notice_skill))
		scene.refresh())
	CozyTheme.style_button(post, CozyTheme.PEACH)
	post.add_theme_font_size_override("font_size", 13)
	post.disabled = why != "" or scene.day_done
	var people: Array[int] = gate.notice_people(gate.notices_today())
	post.tooltip_text = why if why != "" else "%d시간 안에 갈림길에 지원자 %d~%d명. %d%%는 숙련 지원자 (계약금 %d)" % [r.hire_notice_hours, people[0], people[1], roundi(gate.notice_skilled() * 100), r.skilled_signing_fee]
	if gate.notice_at >= 0 and gate.notice_day == _t.day:
		_label(col, "공고를 붙였습니다. 곧 갈림길에 사람이 옵니다.", 12, CozyTheme.GOOD)
	elif why != "":
		_label(col, why, 12, CozyTheme.INK2)
	return col
