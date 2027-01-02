class_name VaultWindow
extends Control
## 금고 창 (C-205, screens.md 「금고 창」): 자원 바의 금화 칸을 누르면 열리는 가운데 창.
## 위 = 궤짝과 「지금 → 내일 아침」 · 7일 막대 / 가운데 = 오늘 번 돈 | 내일 새벽 나갈 돈 (0인 줄은 숨김) / 아래 = 내다 파는 양 · 품삯을 그림 단추로. 계산은 WageLedger.
## 열려 있는 동안 영지 시계는 멈춤 (territory_scene이 봄).

signal closed
## 세율 · 지침을 바꿈 (영지 화면이 숫자를 다시 그림)
signal changed

const WINDOW: Vector2 = Vector2(1080, 560)
## 어두운 판 위의 더함 · 뺌
const PLUS: Color = Color("9be08a")
const MINUS: Color = Color("ff9aa6")

var _t: TerritoryLogic
## 하루가 끝난 뒤엔 세율을 못 바꿈 (장부소 창과 같음)
var _tax_locked: bool = false
var _root: VBoxContainer


func setup(territory: TerritoryLogic, tax_locked: bool = false) -> void:
	_t = territory
	_tax_locked = tax_locked


func _ready() -> void:
	_root = WoodWindow.open(self, "VaultPanel", WINDOW, close)
	rebuild()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		UiSounds.cue("cancel")
		close()


func close() -> void:
	closed.emit()
	queue_free()


func rebuild() -> void:
	for child in _root.get_children():
		_root.remove_child(child)
		child.queue_free()
	var f: Dictionary = _t.wages.forecast()
	_root.add_child(DayKit.header("금고", PixelArt.icon("gold"), CozyTheme.LEMON, "VaultClose", close, "품삯과 유지비는 새벽 6시에 한꺼번에 나갑니다"))
	_root.add_child(_top(f))
	_root.add_child(_flows(f))
	_root.add_child(_policies())


## 부호 붙은 금화 「+71」 「−20」 「0」
static func signed(n: int) -> String:
	return "0" if n == 0 else ("+%d" if n > 0 else "−%d") % absi(n)


static func tone(n: int) -> Color:
	return CozyTheme.INK3 if n == 0 else (CozyTheme.GOOD if n > 0 else CozyTheme.BAD)


## 어두운 판: 궤짝 · 지금 금화 → 내일 아침 · 최근 7일 막대
func _top(f: Dictionary) -> Control:
	var panel: PanelContainer = WoodWindow.plaque(12.0)
	var line := DayKit.row(18)
	panel.add_child(line)
	line.add_child(WoodWindow.chest(_t.gold, 3.0))
	var tomorrow: int = f.tomorrow
	line.add_child(_amount("VaultNow", "지금 금고", str(_t.gold), ShopLook.GOLD, 48))
	var arrow := DayKit.text("▶", DayKit.TITLE, ShopLook.CREAM)
	arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(arrow)
	var next: Control = _amount("VaultTomorrow", "내일 아침", str(tomorrow) if tomorrow >= 0 else "%d 모자람" % -tomorrow, ShopLook.CREAM if tomorrow >= 0 else MINUS, 32)
	next.tooltip_text = "오늘 더 들어올 장부소 금화 %s\n내일 새벽 나갈 돈 %s" % [signed(int(f.tax_left)), signed(-int(f.out))]
	next.mouse_filter = Control.MOUSE_FILTER_STOP
	line.add_child(next)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	line.add_child(_week(f))
	return panel


func _amount(id: String, title: String, words: String, color: Color, px: int) -> Control:
	var col := DayKit.column(0)
	col.name = id
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(DayKit.text(title, DayKit.NOTE, Color("e8d0b8")))
	var n: Label = WoodWindow.number(words, px, color)
	n.name = "Amount"
	col.add_child(n)
	return col


## 최근 7일 수지 (오늘은 예상)
func _week(f: Dictionary) -> Control:
	var days: Array[Dictionary] = _t.wages.history.duplicate()
	days.append({"day": _t.day, "net": int(f.net), "today": true})
	var sum: int = 0
	for e in days:
		sum += int(e.net)
	var col := DayKit.column(2)
	col.name = "VaultWeek"
	col.custom_minimum_size.x = 440.0
	var head := DayKit.row(6)
	head.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(head)
	head.add_child(DayKit.text("최근 %d일 남긴 돈" % days.size(), DayKit.NOTE, Color("e8d0b8")))
	var total := DayKit.text(signed(sum), DayKit.BODY, PLUS if sum > 0 else (MINUS if sum < 0 else ShopLook.CREAM))
	total.name = "VaultWeekSum"
	head.add_child(total)
	var bars := Bars.new()
	bars.name = "VaultBars"
	bars.days = days
	bars.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bars)
	return col


# ── 들어올 것 · 나갈 것 ───────────────────────────────

## 종이 한 장: 제목 … 합계 / [그림] 이름 · 막대 · 금화 (0인 줄은 숨김, 마우스 = 내역)
func _flow_card(id: String, title: String, lines: Array[Array], sum: int, none: String, note: String = "") -> Control:
	var col: VBoxContainer = WoodWindow.paper(14.0)
	var page := col.get_parent() as Control
	page.name = id
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var head := DayKit.row()
	head.name = id + "Sum"
	col.add_child(head)
	var name_label := DayKit.text(title, DayKit.HEAD)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	var total := DayKit.text(signed(sum), DayKit.HEAD, tone(sum))
	total.name = "Amount"
	head.add_child(total)
	col.add_child(HSeparator.new())
	var most: int = 1
	for l: Array in lines:
		most = maxi(most, absi(int(l[3])))
	for l: Array in lines:
		var n: int = l[3]
		if n == 0:
			continue
		var row := DayKit.row()
		row.name = l[0]
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.tooltip_text = LedgerUi.tip_of(l[4])
		row.add_child(DayKit.picture(PixelArt.icon(l[1]), 24.0))
		var words := DayKit.text(l[2], DayKit.BODY)
		words.custom_minimum_size.x = 168.0
		row.add_child(words)
		var bar := DayKit.bar(absi(n), most, Color("6fae62") if n > 0 else Color("d9707c"), 10.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		var amount := DayKit.text(signed(n), DayKit.BODY, tone(n))
		amount.name = "Amount"
		amount.custom_minimum_size.x = 48.0
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(amount)
		col.add_child(row)
	if col.get_child_count() == 2:
		col.add_child(DayKit.text(none, DayKit.BODY, CozyTheme.INK2))
	if note != "":
		var extra := DayKit.text(note, DayKit.NOTE, CozyTheme.INK2)
		extra.name = id + "Note"
		col.add_child(extra)
	return page


func _flows(f: Dictionary) -> Control:
	var w: WageLedger = _t.wages
	var d: Dictionary = f.dues
	var row := DayKit.row(10)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var got: Array[Array] = []
	for l: Array in [["VaultTax", "iron", "장부소에서 판 돈", "tax"], ["VaultSale", "gold", "상점에 판 돈", "sale"], ["VaultContract", "orders", "상인 계약", "contract"], ["VaultOther", "special", "의뢰 · 밤 전리품", "other"]]:
		got.append([l[0], l[1], l[2], int(w.today[l[3]]), LedgerUi.detail(w.today, l[3])])
	var notes: PackedStringArray = []
	if int(f.tax_left) > 0:
		notes.append("장부소에서 %s 더 들어옵니다" % signed(f.tax_left))
	if int(w.today.spent) > 0:
		notes.append("오늘 쓴 돈 %s" % signed(-int(w.today.spent)))
	row.add_child(_flow_card("VaultIn", "오늘 번 돈", got, WageLedger.income(w.today), "아직 들어온 돈이 없습니다", " · ".join(notes)))
	var wages: Array = (d.wage_list as Array).duplicate()
	if int(f.extra) > 0:
		wages.append(["웃돈 (관리인 몫까지)", f.extra])
	var owed: int = int(d.empire_debt)
	var out: Array[Array] = [
		["VaultWages", "servants", "영지민 품삯 (%d명)" % int(d.wage_count), -int(d.wages) - int(f.extra), wages],
		["VaultSups", "companion", "관리인 품삯 (%d명)" % (d.sup_list as Array).size(), -int(d.sups), d.sup_list],
		["VaultUpkeep", "house", "큰 건물 유지비", -int(d.upkeep), d.upkeep_list],
		["VaultEmpire", "royal_medal", "제국 세금", -int(d.empire) - owed, [["영지민 한 명당 하루 금화 %d" % _t.rules.empire_tax_per_resident, int(d.empire)]] + ([["밀린 세금", owed]] if owed > 0 else [])],  # C-308
		["VaultDebt", "fear", "밀린 품삯 (%d명)" % (d.debt_list as Array).size(), -int(d.debt), d.debt_list]]
	row.add_child(_flow_card("VaultOut", "내일 새벽 나갈 돈", out, -int(f.out), "나갈 돈이 없습니다", "" if int(d.empire) + owed > 0 else "제국 세금은 %d일 새벽부터 냅니다" % (w.realm_day() + 1)))
	return row


# ── 고르기 ────────────────────────────────────────────

## 내다 파는 양 · 품삯: 그림 단추 셋씩 (누르면 바로 바뀌고 내일 아침 금화가 따라 바뀜)
func _policies() -> Control:
	var w: WageLedger = _t.wages
	var r: TerritoryRules = _t.rules
	var row := DayKit.row(10)
	var no_office: bool = _t.count_built("tax_office") == 0
	var why: String = "장부소를 지으면 고를 수 있습니다" if no_office else ("오늘 일이 끝나 내일 바꿀 수 있습니다" if _tax_locked else "")
	var tax: Array[Array] = []
	for key: String in w.rate_names():
		tax.append([key, w.rate_names()[key], "" if no_office else "하루 %s" % signed(roundi(w.tax_per_day(key))), {
			"light": "%d일마다 %s" % [r.tax_light_days, FearText.gauge(r.tax_light_scale)],
			"heavy": "%s · 기분 %s" % [FearText.gauge(r.tax_heavy_scale), signed(r.tax_heavy_mood)]}.get(key, "그대로"), ""])
	row.add_child(_choices("내다 파는 양", why, "VaultRate_", DayKit.goods("wood"), tax, w.rate, why != "", func(key: String) -> void: w.rate = key))
	var pay: Array[Array] = []
	for key: String in WageLedger.PAY_NAMES:
		pay.append([key, WageLedger.PAY_NAMES[key], "하루 %s" % signed(-w.pay_total(key, _t.day + 1)), {
			"cut": "기분 %s" % signed(r.wage_cut_mood),
			"bonus": "기분 %s" % signed(r.wage_bonus_mood)}.get(key, "그대로"), LedgerUi.pay_tip(_t, key, _t.day + 1)])
	row.add_child(_choices("품삯", "", "VaultPay_", PixelArt.icon("gold"), pay, w.pay_rule, false, func(key: String) -> void: w.pay_rule = key))
	return row


func _choices(title: String, why: String, prefix: String, tex: Texture2D, items: Array[Array], now: String, locked: bool, pick: Callable) -> Control:
	var col: VBoxContainer = WoodWindow.paper(10.0)
	var page := col.get_parent() as Control
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := DayKit.row()
	head.add_child(DayKit.text(title, DayKit.BODY))
	if why != "":
		head.add_child(DayKit.text(why, DayKit.NOTE, CozyTheme.BAD))
	col.add_child(head)
	var row := DayKit.row(6)
	col.add_child(row)
	for i in items.size():
		var item: Array = items[i]
		var key: String = item[0]
		var b: Button = DayKit.pick_card(key == now, func() -> void:
			pick.call(key)
			changed.emit()
			rebuild(), prefix + key)
		b.disabled = locked
		b.tooltip_text = why if why != "" else String(item[4])
		b.custom_minimum_size = Vector2(0, 74)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var line := DayKit.row(6)
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		b.add_child(line)
		var heap := Heap.new()
		heap.tex = tex
		heap.count = i + 1
		heap.custom_minimum_size = Vector2(40, 48)
		heap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(heap)
		var words := DayKit.column(-2)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(words)
		words.add_child(DayKit.text(item[1], DayKit.BODY))
		if String(item[2]) != "":
			words.add_child(DayKit.text(item[2], DayKit.NOTE, CozyTheme.INK))
		words.add_child(DayKit.text(item[3], DayKit.NOTE, CozyTheme.INK2))
		DayKit.let_through(b)
		if locked:
			line.modulate = Color(1, 1, 1, 0.55)
		row.add_child(b)
	return page


## 많고 적음을 쌓은 수로: 하나 · 둘 · 셋
class Heap:
	extends Control
	var tex: Texture2D
	var count: int = 1

	func _draw() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for i in count:
			draw_texture_rect(tex, Rect2(4, (size.y - 32.0) * 0.5 + (count - 1) * 6.0 - 12.0 * i, 32, 32), false)


## 하루 수지 막대 7칸: 흑자는 줄 위로, 적자는 빨갛게 아래로. 오늘은 맨 오른쪽 테두리 막대
class Bars:
	extends Control
	var days: Array[Dictionary] = []

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		var up: float = 0.0
		var down: float = 0.0
		for e in days:
			up = maxf(up, float(e.net))
			down = maxf(down, -float(e.net))
		var room: float = size.y - 18.0 - 17.0 - (3.0 if down > 0.0 else 0.0)  # 아래 날짜 · 위 숫자
		var unit: float = room / maxf(up + down, 1.0)
		var zero: float = 17.0 + up * unit
		var step: float = size.x / WageLedger.HISTORY_DAYS
		draw_line(Vector2(0, zero), Vector2(size.x, zero), Color(ShopLook.CREAM, 0.35), 2.0)
		var first: int = WageLedger.HISTORY_DAYS - days.size()
		for i in first:  # 아직 없던 날
			draw_rect(Rect2(step * (i + 0.5) - 3.0, zero - 2.0, 6, 5), Color(ShopLook.CREAM, 0.35))
		for i in days.size():
			var e: Dictionary = days[i]
			var net: int = e.net
			var cx: float = step * (first + i + 0.5)
			var h: float = maxf(absf(net) * unit, 2.0)
			var r := Rect2(cx - 16.0, zero - h if net >= 0 else zero, 32.0, h)
			if e.has("today"):
				var c: Color = ShopLook.GOLD if net >= 0 else VaultWindow.MINUS
				draw_rect(r, Color(c, 0.35))
				draw_rect(r, c, false, 2.0)
			else:
				draw_rect(r, Color("6fae62") if net >= 0 else Color("d9707c"))
			_text(font, cx, r.position.y - 5.0, VaultWindow.signed(net), ShopLook.CREAM if net >= 0 else VaultWindow.MINUS)
			_text(font, cx, size.y - 2.0, "오늘" if e.has("today") else "%d일" % int(e.day), ShopLook.GOLD if e.has("today") else Color("c8a898"))

	func _text(font: Font, cx: float, y: float, text: String, color: Color) -> void:
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, Vector2(roundf(cx - w / 2.0), y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)
