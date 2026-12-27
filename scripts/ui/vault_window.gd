class_name VaultWindow
extends Control
## 금고 창 (C-205, screens.md 「금고 창」): 자원 바의 금화 칸을 누르면 열리는 가운데 창.
## 지금 금고 · 내일 아침 예상 · 오늘 수지 / 오늘 들어온 돈 · 내일 나갈 돈 / 세율 · 품삯 지침 칩 / 최근 7일 막대. 계산은 WageLedger.
## 열려 있는 동안 영지 시계는 멈춤 (territory_scene이 봄).

signal closed
## 세율 · 지침을 바꿈 (영지 화면이 숫자를 다시 그림)
signal changed

const BOX: Vector2 = Vector2(900, 582)

var _t: TerritoryLogic
## 하루가 끝난 뒤엔 세율을 못 바꿈 (징세소 창과 같음)
var _tax_locked: bool = false
var _panel: PanelContainer


func setup(territory: TerritoryLogic, tax_locked: bool = false) -> void:
	_t = territory
	_tax_locked = tax_locked


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "VaultDim"
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:  # 창 밖 클릭 = 닫기
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(dim)
	_panel = PanelContainer.new()
	_panel.name = "VaultPanel"
	_panel.custom_minimum_size = BOX
	_panel.size = BOX
	_panel.position = ((size - BOX) / 2.0).round()
	_panel.theme = CozyTheme.theme()  # 밝은 종이 창 (C-216)
	_panel.add_theme_stylebox_override("panel", CozyTheme.window(8.0))
	add_child(_panel)
	rebuild()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


func rebuild() -> void:
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	var f: Dictionary = _t.wages.forecast()
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 0)
	_panel.add_child(root)
	root.add_child(_head())
	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	var pad: MarginContainer = LedgerUi._pad(body, 18, 12)
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(pad)
	body.add_child(_tiles(f))
	body.add_child(_flows(f))
	body.add_child(_policies())
	body.add_child(_week(f))


func _label(text: String, px: int, color: Color = CozyTheme.INK) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	return l


## 부호 붙은 금화 「+71」 「−20」 「0」
static func signed(n: int) -> String:
	return "0" if n == 0 else ("+%d" if n > 0 else "−%d") % absi(n)


static func tone(n: int) -> Color:
	return CozyTheme.INK3 if n == 0 else (CozyTheme.LEAF if n > 0 else CozyTheme.ROSE)


func _card(id: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = id
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style: StyleBoxTexture = CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.LINE, 12)
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", style)
	return p


func _head() -> Control:
	var band := PanelContainer.new()
	var style: StyleBoxTexture = CozyTheme.head_band(7.0)
	style.content_margin_left = 16
	style.content_margin_right = 12
	band.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	band.add_child(row)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(28, 28)
	pic.texture = PixelArt.icon("gold")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(pic)
	var title: Label = _label("금고", 20, CozyTheme.INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	var x := Button.new()
	x.name = "VaultClose"
	x.text = "✕"
	x.custom_minimum_size = Vector2(30, 30)
	x.focus_mode = Control.FOCUS_NONE
	CozyTheme.style_button(x, CozyTheme.PAPER2, 3.0)
	x.pressed.connect(close)
	row.add_child(x)
	return band


## 요약 셋: 지금 금고 · 내일 아침 예상 · 오늘 수지
func _tiles(f: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var tomorrow: int = f.tomorrow
	var spent: int = int(_t.wages.today.spent)
	var tiles: Array[Array] = [
		["VaultNow", "지금 금고", str(_t.gold), CozyTheme.INK, ""],
		["VaultTomorrow", "내일 아침 예상", str(tomorrow) if tomorrow >= 0 else "%d 모자람" % -tomorrow, CozyTheme.INK if tomorrow >= 0 else CozyTheme.ROSE,
			("장부소 +%d 더 들어오고 " % f.tax_left if int(f.tax_left) > 0 else "") + ("%s 나감" % signed(-int(f.out)) if int(f.out) > 0 else "나갈 돈 없음")],
		["VaultNet", "오늘 수지", signed(f.net), tone(f.net), "건설 · 구입 %s 빼고" % BattleTypes.josa(String(signed(-spent)), "은", "는") if spent > 0 else ""]]
	for t: Array in tiles:
		var card: PanelContainer = _card(t[0])
		row.add_child(card)
		card.size_flags_stretch_ratio = 1.0
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		card.add_child(col)
		col.add_child(_label(t[1], 13, CozyTheme.INK2))
		var line := HBoxContainer.new()
		col.add_child(line)
		var n: Label = _label(t[2], 24, t[3])
		n.name = "Amount"
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(n)
		var note: Label = _label(t[4], 11, CozyTheme.INK2)
		note.size_flags_vertical = Control.SIZE_SHRINK_END
		line.add_child(note)
	(row.get_child(2) as Control).tooltip_text = "오늘 들어온 돈 + 더 들어올 장부소 금화 − 내일 품삯 · 유지비\n건설 · 연구 · 산 것과 밀린 품삯은 빼고 셈"
	return row


## [이름, 덧붙임, 금화, 내역] 줄 넷 + 합계
func _flow_card(id: String, title: String, lines: Array[Array], sum: int) -> Control:
	var card: PanelContainer = _card(id)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	card.add_child(col)
	col.add_child(_label(title, 15, CozyTheme.INK))
	for l: Array in lines:
		var row := HBoxContainer.new()
		row.name = l[0]
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		var tips: PackedStringArray = []
		for item: Array in l[4]:
			tips.append("%s  %d" % [item[0], int(item[1])])
		row.tooltip_text = "\n".join(tips) if not tips.is_empty() else "없음"
		col.add_child(row)
		var n: int = l[3]
		var name_l: Label = _label(l[1], 14, CozyTheme.INK if n != 0 else CozyTheme.INK3)
		name_l.custom_minimum_size.x = 90
		row.add_child(name_l)
		var more: Label = _label(l[2], 12, CozyTheme.INK2)
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.clip_text = true
		more.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(more)
		var amount: Label = _label(signed(n) if n != 0 else "없음", 14, tone(n))
		amount.name = "Amount"
		row.add_child(amount)
	col.add_child(HSeparator.new())
	var foot := HBoxContainer.new()
	foot.name = id + "Sum"
	var word: Label = _label("합계", 14, CozyTheme.INK2)
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(word)
	var total: Label = _label(signed(sum), 17, tone(sum))
	total.name = "Amount"
	foot.add_child(total)
	col.add_child(foot)
	return card


## 내역 이름들을 한 줄로 (넘치면 … 으로 잘림)
static func _names(list: Array) -> String:
	return " · ".join(list.map(func(e: Array) -> String: return String(e[0])).filter(func(s: String) -> bool: return s != "그 밖에"))


func _flows(f: Dictionary) -> Control:
	var w: WageLedger = _t.wages
	var d: Dictionary = f.dues
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var got: Array[Array] = [["VaultTax", "장부소", "물건을 판 돈" if _t.realm_money else "영지민 %d명" % _t.book.people.size(), int(w.today.tax), LedgerUi._detail(w.today, "tax")]]
	for l: Array in [["VaultSale", "판 돈", "sale"], ["VaultContract", "상인 계약", "contract"], ["VaultOther", "그 밖", "other"]]:
		var list: Array = LedgerUi._detail(w.today, l[2])
		got.append([l[0], l[1], _names(list), int(w.today[l[2]]), list])
	row.add_child(_flow_card("VaultIn", "오늘 들어온 돈", got, WageLedger.income(w.today)))
	var wage_note: String = "영지민 %d명" % d.wage_n if not d.wage_list.is_empty() else ""
	var wages: Array = d.wage_list.duplicate()
	if int(f.extra) > 0:
		wage_note = "%s웃돈 %d" % [wage_note + " · " if wage_note != "" else "", f.extra]
		wages.append(["웃돈 (관리인 몫까지)", f.extra])
	var out: Array[Array] = [
		["VaultWages", "품삯", wage_note, -int(d.wages) - int(f.extra), wages],
		["VaultSups", "관리인", "%d명" % d.sup_list.size() if not d.sup_list.is_empty() else "", -int(d.sups), d.sup_list],
		["VaultUpkeep", "유지비", _names(d.upkeep_list), -int(d.upkeep), d.upkeep_list],
		["VaultDebt", "밀린 품삯", "%d명" % d.debt_list.size() if not d.debt_list.is_empty() else "", -int(d.debt), d.debt_list]]
	if _t.realm_money:  # C-308
		out.insert(3, ["VaultEmpire", "제국 세금", "밀린 %d 더해서" % d.empire_debt if int(d.empire_debt) > 0 else ("영지민 %d명" % _t.book.people.size() if int(d.empire) > 0 else "%d일 새벽부터" % (w.realm_day() + 1)),
			-int(d.empire) - int(d.empire_debt), [["영지민 한 명당 하루 금화 %d" % _t.rules.empire_tax_per_resident, int(d.empire)]]])
	row.add_child(_flow_card("VaultOut", "내일 06:00에 나갈 돈", out, -int(f.out)))
	return row


## 정책 칩 두 줄: 세율 · 품삯 지침 (바꾸면 바로)
func _policies() -> Control:
	var w: WageLedger = _t.wages
	var r: TerritoryRules = _t.rules
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	var no_office: bool = _t.count_built("tax_office") == 0
	var tax: Array[Array] = []
	for key: String in w.rate_names():
		tax.append([key, w.rate_names()[key], "장부소가 있어야 함" if no_office else "하루 %s" % signed(roundi(w.tax_per_day(key))) + String({
			"light": " · %d일마다 저울 %s" % [r.tax_light_days, signed(r.tax_light_scale)],
			"heavy": " · 저울 %s · 기분 %s" % [signed(r.tax_heavy_scale), signed(r.tax_heavy_mood)]}.get(key, ""))])
	col.add_child(_chips("세율" if not _t.realm_money else "내다 파는 양", "VaultRate_", tax, w.rate, no_office or _tax_locked, func(key: String) -> void: w.rate = key))
	var pay: Array[Array] = []
	for key: String in WageLedger.PAY_NAMES:
		pay.append([key, WageLedger.PAY_NAMES[key], "하루 %s" % signed(-w.pay_total(key)) + String({
			"cut": " · 기분 %s" % signed(r.wage_cut_mood),
			"bonus": " · 기분 %s · %d일마다 저울 %s" % [signed(r.wage_bonus_mood), r.wage_bonus_days, signed(r.wage_bonus_scale)]}.get(key, ""))])
	var row: Control = _chips("품삯 지침", "VaultPay_", pay, w.pay_rule, false, func(key: String) -> void: w.pay_rule = key)
	for key: String in WageLedger.PAY_NAMES:
		(row.find_child("VaultPay_" + key, false, false) as Control).tooltip_text = LedgerUi.pay_tip(_t, key)
	col.add_child(row)
	return col


func _chips(title: String, prefix: String, items: Array[Array], now: String, locked: bool, pick: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var name_l: Label = _label(title, 15, CozyTheme.INK)
	name_l.custom_minimum_size.x = 78
	row.add_child(name_l)
	for item: Array in items:
		var key: String = item[0]
		var on: bool = key == now
		var b := Button.new()
		b.name = prefix + key
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		CozyTheme.style_button(b, CozyTheme.PAPER2, 4.0)
		if on:
			for state: String in ["normal", "hover", "disabled"]:
				b.add_theme_stylebox_override(state, CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 4))
		b.disabled = locked
		b.pressed.connect(func() -> void:
			pick.call(key)
			changed.emit()
			rebuild())
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", -2)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		b.add_child(col)
		for part: Array in [[("✓ " if on else "") + String(item[1]), 14, CozyTheme.INK if on else CozyTheme.INK], [item[2], 11, CozyTheme.INK2 if on else CozyTheme.INK3]]:
			var l: Label = _label(part[0], part[1], part[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			col.add_child(l)
		if locked and not on:
			col.modulate = Color(1, 1, 1, 0.55)
		row.add_child(b)
	return row


## 최근 7일 수지 (오늘은 예상)
func _week(f: Dictionary) -> Control:
	var days: Array[Dictionary] = _t.wages.history.duplicate()
	days.append({"day": _t.day, "net": int(f.net), "today": true})
	var sum: int = 0
	for e in days:
		sum += int(e.net)
	var card: PanelContainer = _card("VaultWeek")
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	card.add_child(row)
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 130
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	col.add_child(_label("최근 7일 수지", 15, CozyTheme.INK))
	col.add_child(_label("%d일 합계" % days.size(), 12, CozyTheme.INK2))
	var total: Label = _label(signed(sum), 20, tone(sum))
	total.name = "VaultWeekSum"
	col.add_child(total)
	var bars := Bars.new()
	bars.name = "VaultBars"
	bars.days = days
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bars)
	return card


## 하루 수지 막대 7칸: 흑자는 줄 위로, 적자는 빨갛게 아래로. 오늘은 맨 오른쪽 테두리 막대
class Bars:
	extends Control
	var days: Array[Dictionary] = []

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var up: float = 0.0
		var down: float = 0.0
		for e in days:
			up = maxf(up, float(e.net))
			down = maxf(down, -float(e.net))
		var room: float = size.y - 18.0 - 17.0 - (3.0 if down > 0.0 else 0.0)  # 아래 날짜 · 위 숫자
		var unit: float = room / maxf(up + down, 1.0)
		var zero: float = 17.0 + up * unit
		var step: float = size.x / WageLedger.HISTORY_DAYS
		draw_line(Vector2(0, zero), Vector2(size.x, zero), CozyTheme.LINE, 1.0)
		var first: int = WageLedger.HISTORY_DAYS - days.size()
		for i in days.size():
			var e: Dictionary = days[i]
			var net: int = e.net
			var cx: float = step * (first + i + 0.5)
			var h: float = maxf(absf(net) * unit, 2.0)
			var r := Rect2(cx - 20.0, zero - h if net >= 0 else zero, 40.0, h)
			if e.has("today"):
				var c: Color = CozyTheme.LEAF if net >= 0 else CozyTheme.ROSE
				draw_rect(r, Color(c, 0.35))
				draw_rect(r, c, false, 2.0)
			else:
				draw_rect(r, Color(CozyTheme.INK2, 0.85) if net >= 0 else Color(CozyTheme.ROSE, 0.8))
			_text(font, cx, r.position.y - 5.0, VaultWindow.signed(net), CozyTheme.INK if net >= 0 else CozyTheme.ROSE)
			_text(font, cx, size.y - 2.0, "오늘 (예상)" if e.has("today") else "%d일" % int(e.day), CozyTheme.INK if e.has("today") else CozyTheme.INK2)

	func _text(font: Font, cx: float, y: float, text: String, color: Color) -> void:
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(font, Vector2(roundf(cx - w / 2.0), y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, color)
