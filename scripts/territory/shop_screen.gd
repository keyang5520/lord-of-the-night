class_name ShopScreen
extends Control
## 상점 화면 (merchant.md 5장, C-086): 영지 위에 꽉 찬 창. 왼쪽 = 선반 · 상인 · 카운터 위 물건 (◀ ▶ · 점), 오른쪽 = 물건 정보 · 값.
## 아래 = [사기 / 팔기 (Enter)] [팔기로 / 사기로 (Tab)] [나가기 (Esc)]. 사기는 바로, 팔기는 공용 확인 창.
## 사고파는 계산은 ShopLogic (화면 없이 테스트). 열려 있는 동안 영지 시계는 멈춤 (territory_scene이 봄)
## 웹으로 치면 영지 페이지 위에 뜨는 전체 화면 모달 컴포넌트.

signal closed
## 사거나 팔았을 때 (영지 화면이 숫자를 다시 그림)
signal traded
## 사건 기록에 남길 한 줄 (납품 계약, C-187)
signal said(text: String)

const LEFT_RATIO: float = 0.6
const GOLD_COLOR: Color = Color(1.0, 0.82, 0.3)
const GRADE_COLORS: Array[Color] = [Color.WHITE, Color(0.55, 0.95, 0.55), Color(0.5, 0.7, 1.0), Color(0.8, 0.55, 1.0)]
const DOTS_MAX: int = 12
## 상인 말 (임시, 최종은 writer)
const LINES: Dictionary = {
	"hello": "어서 오십시오, 영주님. 오늘 물건 좋습니다.",
	"festival": "장날입니다! 오늘만 들여온 물건이 있지요.",
	"bought": "좋은 선택이십니다.",
	"sold": "흠, 쓸 만하군요. 받아 두겠습니다.",
	"poor": "외상은 안 받습니다, 영주님.",
	"empty": "팔 물건이 없으시군요.",
	"deal": "계약 성립입니다. 기한만 지켜 주십시오.",
	"no_deal": "아쉽군요. 다음 기회에 하지요.",
	"delivered": "수량도 날짜도 딱 맞는군요. 약속한 금화입니다.",
	"regular": "이쯤 되면 단골이시지요. 좋은 무기를 하나 더 빼 두겠습니다.",
	"broken": "흠. 장사는 신용인데 말입니다.",
	"silver": "……손대지 않고 보기만 하겠어.",
	"dark_hello": "……어서 오시지요, 밤의 영애. 오늘 밤만 파는 물건입니다.",
	"dark_bought": "현명하십니다. 이 거래는 없던 일로 하지요.",
}

var tab: String = "buy"
## 어둠의 상인 화면 (C-099 9장)
var dark: bool = false
var index: int = 0
var _t: TerritoryLogic
var _shop: ShopLogic
var _stage: Control
var _buy_tab: Button
var _sell_tab: Button
var _name: Label
var _bars: VBoxContainer
var _effect: Label
var _desc: Label
var _price: Label
var _gold: Label
var _left: Label
var _warn: Label
var _band: RichTextLabel
var _deal: PanelContainer
var _action: Button
var _swap: Button
var _dots: HBoxContainer
var _count: Label
var _bubble: String = ""
var _bubble_lord: bool = false
var _slide: float = 0.0


## dark_shop: 어둠의 상인 (C-099) — 사기만 · 어두운 색 · 사람 · 노예는 확인 창
func setup(territory: TerritoryLogic, start_tab: String = "buy", dark_shop: ShopLogic = null) -> void:
	_t = territory
	_shop = dark_shop if dark_shop != null else territory.shop
	dark = dark_shop != null
	tab = start_tab


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.0, 0.09, 0.88) if dark else Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var w: float = size.x
	var h: float = size.y
	var bottom: float = 64.0
	# 왼쪽: 그림 (선반 · 상인 · 카운터 · 물건)
	_stage = Control.new()
	_stage.name = "ShopStage"
	_stage.position = Vector2.ZERO
	_stage.size = Vector2(w * LEFT_RATIO, h - bottom)
	_stage.mouse_filter = Control.MOUSE_FILTER_PASS
	_stage.draw.connect(_draw_stage)
	_stage.gui_input.connect(_stage_input)
	add_child(_stage)
	var prev := _button("ShopPrev", "◀", func() -> void: step(-1))
	prev.position = Vector2(16, _stage.size.y * 0.62)
	prev.custom_minimum_size = Vector2(44, 44)
	_stage.add_child(prev)
	var next := _button("ShopNext", "▶", func() -> void: step(1))
	next.position = Vector2(_stage.size.x - 60, _stage.size.y * 0.62)
	next.custom_minimum_size = Vector2(44, 44)
	_stage.add_child(next)
	_dots = HBoxContainer.new()
	_dots.name = "ShopDots"
	_dots.add_theme_constant_override("separation", 6)
	_dots.position = Vector2(_stage.size.x / 2.0 - 120, _stage.size.y - 40)
	_dots.custom_minimum_size = Vector2(240, 24)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_stage.add_child(_dots)
	_count = Label.new()
	_count.name = "ShopCount"
	_count.position = _dots.position + Vector2(0, -2)
	_count.custom_minimum_size = Vector2(240, 0)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage.add_child(_count)
	_deal = PanelContainer.new()  # 납품 계약 카드 (두 탭 모두, C-187)
	_deal.name = "ContractCard"
	_deal.position = Vector2(16, 10)
	_deal.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 1, 8))
	_stage.add_child(_deal)
	# 오른쪽: 정보
	var side := PanelContainer.new()
	side.name = "ShopSide"
	side.position = Vector2(w * LEFT_RATIO, 0)
	side.size = Vector2(w * (1.0 - LEFT_RATIO), h - bottom)
	add_child(side)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	side.add_child(box)
	var title := Label.new()
	title.text = "어둠의 상인 「검은 마차」" if dark else "상점" + ("  ·  장날" if _shop.festival_today() else "")
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	_buy_tab = _button("ShopBuyTab", "사기", func() -> void: set_tab("buy"))
	_buy_tab.toggle_mode = true
	tabs.add_child(_buy_tab)
	_sell_tab = _button("ShopSellTab", "팔기", func() -> void: set_tab("sell"))
	_sell_tab.toggle_mode = true
	tabs.add_child(_sell_tab)
	_band = RichTextLabel.new()  # 시세 띠 (팔기 탭, C-187)
	_band.name = "MarketBand"
	_band.bbcode_enabled = true
	_band.fit_content = true
	_band.scroll_active = false
	_band.custom_minimum_size = Vector2(380, 0)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_theme_font_size_override("normal_font_size", 13)
	box.add_child(_band)
	box.add_child(HSeparator.new())
	_name = _label(box, "ShopName", 18)
	_bars = VBoxContainer.new()
	_bars.name = "ShopBars"
	box.add_child(_bars)
	_effect = _label(box, "ShopEffect", 13)
	_desc = _label(box, "ShopDesc", 12)
	_desc.modulate = Color(0.8, 0.8, 0.8)
	box.add_child(HSeparator.new())
	_price = _label(box, "ShopPrice", 15)
	_gold = _label(box, "ShopGold", 15)
	_left = _label(box, "ShopLeft", 15)
	_warn = _label(box, "ShopWarn", 14)
	_warn.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	# 아래 버튼 줄
	var row := HBoxContainer.new()
	row.name = "ShopButtons"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	row.position = Vector2(0, h - bottom + 12)
	row.size = Vector2(w, 40)
	add_child(row)
	_action = _button("ShopAction", "", act)
	_action.custom_minimum_size = Vector2(160, 40)
	row.add_child(_action)
	_swap = _button("ShopSwap", "", func() -> void: set_tab("sell" if tab == "buy" else "buy"))
	_swap.custom_minimum_size = Vector2(160, 40)
	row.add_child(_swap)
	var leave := _button("ShopExit", "나가기 (Esc)", close)
	leave.custom_minimum_size = Vector2(160, 40)
	row.add_child(leave)
	_bubble = LINES.dark_hello if dark else (LINES.festival if _shop.festival_today() else LINES.hello)
	if dark:  # 사기만 (팔기 없음) · 보라빛
		_sell_tab.visible = false
		_swap.visible = false
		_stage.modulate = Color(0.75, 0.6, 0.9)
	refresh()


func _button(node_name: String, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


func _label(parent: Control, node_name: String, font: int) -> Label:
	var l := Label.new()
	l.name = node_name
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(380, 0)
	l.add_theme_font_size_override("font_size", font)
	parent.add_child(l)
	return l


func entries() -> Array[Dictionary]:
	return _shop.buy_entries() if tab == "buy" else _shop.sell_entries()


func current() -> Dictionary:
	var list: Array[Dictionary] = entries()
	if list.is_empty():
		return {}
	index = clampi(index, 0, list.size() - 1)
	return list[index]


## 물건 넘기기 (끝에서 넘기면 처음으로)
func step(delta: int) -> void:
	var n: int = entries().size()
	if n == 0:
		return
	index = posmod(index + delta, n)
	var tween := create_tween()  # 옆에서 미끄러져 들어옴 (0.15초)
	tween.tween_method(func(v: float) -> void:
		_slide = v
		_stage.queue_redraw(), signf(delta) * 60.0, 0.0, 0.15)
	_bubble_lord = false
	refresh()


func set_tab(which: String) -> void:
	tab = which
	index = 0
	_bubble_lord = false
	if tab == "sell" and entries().filter(func(e: Dictionary) -> bool: return bool(e.enabled)).is_empty():
		_bubble = LINES.empty
	refresh()


## 사기 (바로) · 팔기 (확인 창)
func act() -> void:
	var e: Dictionary = current()
	if e.is_empty():
		return
	if tab == "buy":
		var block: String = _shop.buy_block(e)
		if block != "":
			_bubble = LINES.poor if _t.gold < _shop.price_of(e) else block
			_bubble_lord = false
			refresh()
			return
		if bool(e.get("confirm", false)):  # 사람 · 노예 (어둠의 상인, C-071 확인 창)
			var what: String = _shop.entry_name(e)
			ConfirmBox.ask("%s%s 사시겠습니까?" % [what, ConfirmBox.obj(what)], ["금화 %d%s" % [_shop.price_of(e), " · 피 %d" % int(e.blood) if int(e.get("blood", 0)) > 0 else ""], "의심 +3"], func() -> void: buy_now(e))
			return
		buy_now(e)
		return
	if not bool(e.enabled):
		_bubble = "%d개부터 받습니다." % int(e.amount)
		refresh()
		return
	var what: String = _shop.sell_name(e)
	ConfirmBox.ask("%s%s 금화 %d에 파시겠습니까?" % [what, ConfirmBox.obj(what), int(e.price)], [], func() -> void:
		sell_now(String(e.kind), String(e.id)))


## 사기 (확인 창 [예] 다음 · 테스트도 씀)
func buy_now(e: Dictionary) -> void:
	_shop.buy(e)
	_bubble = LINES.dark_bought if dark else LINES.bought
	_bubble_lord = false
	_flash_gold()
	traded.emit()
	refresh()

## 확인 창 [예] 다음 (테스트도 씀)
func sell_now(kind: String, id: String) -> void:
	_shop.sell(kind, id)
	_bubble = LINES.sold
	_bubble_lord = false
	_flash_gold()
	traded.emit()
	refresh()


func close() -> void:
	closed.emit()
	queue_free()


# ── 시세 띠 · 납품 계약 카드 (C-187) ──────────────────

func _refresh_market() -> void:
	var m: MarketLogic = _shop.market
	_band.visible = tab == "sell" and m.on()
	_deal.visible = m.on()
	if not m.on():
		return
	var names: PackedStringArray = []
	for w: Dictionary in m.wanted_now():
		var one: String = "%s %s" % [TerritoryLogic.resource_name(w.id), MarketLogic.mult_text(w.mult)]
		names.append("[color=#%s]%s[/color]" % [GOLD_COLOR.to_html(false), one] if w.fair else one)
	_band.text = "상인이 찾는 것: %s  │  넘쳐 나는 것: %s %s  │  %s" % [" · ".join(names), TerritoryLogic.resource_name(m.glut.id), MarketLogic.mult_text(m.glut.mult),
		"%d일 남음" % m.days_left() if m.days_left() > 0 else "오늘까지"]
	for child in _deal.get_children():
		_deal.remove_child(child)
		child.queue_free()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_deal.add_child(col)
	var text: String = "이번 계약은 없습니다. 상인이 %d일 뒤 새로 제안합니다." % (m.days_left() + 1)
	if m.offered():
		text = "상인의 제안: " + m.contract_text()
	elif m.accepted():
		text = "계약: %s  (가진 수 %d)" % [m.contract_text(), _shop.have_of(m.contract.item)]
	_deal_label(col, "ContractText", text, 14, MoonTheme.INK)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if m.offered():
		row.add_child(_button("ContractAccept", "받기", _accept_deal))
		row.add_child(_button("ContractDecline", "거절", func() -> void:
			m.decline()
			_deal_done("", LINES.no_deal)))
	elif m.accepted():
		var give := _button("ContractDeliver", "넘기기 (%s %d)" % [TerritoryLogic.resource_name(m.contract.item), int(m.contract.qty)], _deliver_deal)
		give.disabled = m.deliver_block() != ""
		give.tooltip_text = m.deliver_block()
		row.add_child(give)
		row.add_child(_button("ContractAbandon", "포기", func() -> void:
			ConfirmBox.ask("상인과의 계약을 포기하시겠습니까?", ["이어서 지킨 계약 수가 0이 됩니다" + (" · 단골이 풀립니다" if m.regular else "")], func() -> void: _deal_done(m.abandon(), LINES.broken))))
	if row.get_child_count() > 0:
		col.add_child(row)
	else:
		row.free()
	_deal_label(col, "ContractStreak", "◆ 단골" if m.regular else "단골까지 %d / %d" % [m.streak, _t.rules.regular_streak], 12, GOLD_COLOR if m.regular else MoonTheme.INK2)
	_deal.reset_size()


func _deal_label(col: Container, id: String, text: String, font: int, color: Color) -> void:
	var l := Label.new()
	l.name = id
	l.text = text
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	col.add_child(l)


func _accept_deal() -> void:
	_deal_done(_shop.market.accept(), LINES.deal)


func _deliver_deal() -> void:
	var was: bool = _shop.market.regular
	var lines: Array[String] = _shop.market.deliver()
	if lines.is_empty():
		refresh()
		return
	_flash_gold()
	for line in lines.slice(1):
		said.emit(line)
	_deal_done(lines[0], LINES.regular if _shop.market.regular and not was else LINES.delivered)


func _deal_done(line: String, bubble: String) -> void:
	if line != "":
		said.emit(line)
	_bubble = bubble
	_bubble_lord = false
	traded.emit()
	refresh()


func _flash_gold() -> void:
	_gold.modulate = Color(1.0, 0.9, 0.2)
	var tween := create_tween()
	tween.tween_property(_gold, "modulate", Color.WHITE, 0.4)


func refresh() -> void:
	if _name == null:
		return
	var list: Array[Dictionary] = entries()
	var e: Dictionary = current()
	_buy_tab.button_pressed = tab == "buy"
	_sell_tab.button_pressed = tab == "sell"
	_action.text = "사기 (Enter)" if tab == "buy" else "팔기 (Enter)"
	_swap.text = "팔기로 (Tab)" if tab == "buy" else "사기로 (Tab)"
	_gold.text = "가진 금화      금화 %d" % _t.gold
	_refresh_market()
	for child in _bars.get_children():
		child.queue_free()
	for child in _dots.get_children():
		child.queue_free()
	_warn.text = ""
	if e.is_empty():
		_name.text = "팔 물건이 없습니다" if tab == "sell" else "오늘 물건이 없습니다"
		_effect.text = ""
		_desc.text = ""
		_price.text = ""
		_left.text = ""
		_action.disabled = true
		_count.text = ""
		_stage.queue_redraw()
		return
	if tab == "sell" and String(e.id) == "silver_shard":
		_bubble = LINES.silver
		_bubble_lord = true
	_name.text = (_shop.entry_name(e) if tab == "buy" else _shop.sell_name(e)) + ("  · 장날" if bool(e.get("festival", false)) else "")
	_name.add_theme_color_override("font_color", GOLD_COLOR if bool(e.get("festival", false)) else (GRADE_COLORS[clampi(int(e.get("grade", 0)), 0, 3)] if String(e.kind) == "gear" else Color.WHITE))
	_effect.text = _effect_text(e)
	_desc.text = _desc_text(e)
	if tab == "buy":
		var price: int = _shop.price_of(e)
		var why: Array[String] = _shop.price_reasons()
		_price.text = "값            금화 %d%s%s" % [price, " · 피 %d" % int(e.blood) if int(e.get("blood", 0)) > 0 else "", ("  (" + " · ".join(why) + ")") if not why.is_empty() else ""]
		_left.text = "남은 수        %d / %d" % [int(e.left), int(e.count)]
		var block: String = _shop.buy_block(e)
		_warn.text = block if block != "" and block != "다 팔림" else ""
		_action.disabled = block != ""
		if String(e.kind) == "gear":
			_stat_bars(String(e.id))
	else:
		var sell_why: Array = e.get("reasons", [])
		_price.text = "받는 금화      금화 %d%s" % [int(e.price), ("  (" + " · ".join(PackedStringArray(sell_why)) + ")") if not sell_why.is_empty() else ""]
		_left.text = "가진 수        %d" % int(e.have)
		_warn.text = "" if bool(e.enabled) else "%d개부터 팔 수 있습니다" % int(e.amount)
		_action.disabled = not bool(e.enabled)
	# 점 줄
	if list.size() > DOTS_MAX:
		_count.text = "%d / %d" % [index + 1, list.size()]
	else:
		_count.text = ""
		for i in list.size():
			var dot := Button.new()
			dot.name = "Dot%d" % i
			dot.flat = true
			dot.focus_mode = Control.FOCUS_NONE
			dot.text = "●" if i == index else "○"
			dot.add_theme_color_override("font_color", GOLD_COLOR if bool(list[i].get("festival", false)) else Color.WHITE)
			var at: int = i
			dot.pressed.connect(func() -> void:
				index = at
				refresh())
			_dots.add_child(dot)
	_stage.queue_redraw()


func _effect_text(e: Dictionary) -> String:
	match String(e.kind):
		"slave":
			return "영지민 (공포 60 · 기분 30에서 시작)"
		"contract":
			return "★5 감독이 새벽에 성으로 (그 건물만 감독)"
		"person":
			return "새벽에 성으로 옴 (%s)" % ("감독관: 건물 하나를 감독" if String(e.id) == "sup" else "동료: 밤 사냥에 데려감 · 길드 자리 1")
		"gear":
			return "장비 (산 것은 가방으로)"
		"bundle", "resource":
			return "건설 · 제작 재료" if tab == "buy" else "남는 자원을 금화로"
		"valuable":
			return "팔아서 금화"
		"material":
			return "대장간 · 제작 재료"
	var path: String = "res://data/items/%s.tres" % e.id
	if ResourceLoader.exists(path):
		var item: ItemData = load(path)
		if item.heal > 0:
			return "HP %d 회복" % item.heal
	return ""


func _desc_text(e: Dictionary) -> String:
	if String(e.kind) in ["bundle", "resource", "gear"]:
		return ""
	var path: String = "res://data/items/%s.tres" % e.id
	return (load(path) as ItemData).description if ResourceLoader.exists(path) else ""


## 공격력 · HP · 방어력 막대 (막대 끝 = 지금 단계 장비 중 가장 큰 값)
func _stat_bars(id: String) -> void:
	var data: EquipmentData = load("res://data/equipment/%s.tres" % id)
	if data == null:
		return
	var top: Vector3i = Vector3i.ONE
	for file_name in DirAccess.get_files_at("res://data/equipment/"):
		if not file_name.trim_suffix(".remap").ends_with(".tres"):
			continue
		var other: EquipmentData = load("res://data/equipment/" + file_name.trim_suffix(".remap"))
		if other.tier == data.tier:
			top = Vector3i(maxi(top.x, other.attack), maxi(top.y, other.hp), maxi(top.z, other.defense))
	for row: Array in [["공격력", data.attack, top.x], ["HP", data.hp, top.y], ["방어력", data.defense, top.z]]:
		var line := HBoxContainer.new()
		var label := Label.new()
		label.text = "%s %d" % [row[0], row[1]]
		label.custom_minimum_size = Vector2(90, 0)
		line.add_child(label)
		var bar := ProgressBar.new()
		bar.max_value = row[2]
		bar.value = row[1]
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(240, 14)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bar)
		_bars.add_child(line)


func _input(event: InputEvent) -> void:
	if ConfirmBox.is_open() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("shop_tab") and not dark:
		set_tab("sell" if tab == "buy" else "buy")
	elif event.is_action_pressed("ui_left"):
		step(-1)
	elif event.is_action_pressed("ui_right"):
		step(1)
	elif event.is_action_pressed("ui_accept"):
		act()
	else:
		return
	get_viewport().set_input_as_handled()


func _stage_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed:
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			step(-1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step(1)


## 도형 그림: 선반 · 양초 · 상인 · 카운터 · 카운터 위 물건 · 말풍선
func _draw_stage() -> void:
	var s: Vector2 = _stage.size
	var font: Font = ThemeDB.fallback_font
	_stage.draw_rect(Rect2(Vector2.ZERO, s), Color(0.16, 0.1, 0.07))
	for k in 3:  # 선반 세 줄 + 약병 · 양초
		var y: float = s.y * (0.12 + 0.13 * k)
		_stage.draw_rect(Rect2(Vector2(30, y), Vector2(s.x - 60, 8)), Color(0.36, 0.22, 0.12))
		for j in 9:
			var x: float = 50 + j * (s.x - 100) / 9.0
			if (j + k) % 3 == 0:
				_stage.draw_circle(Vector2(x, y - 8), 4, Color(1.0, 0.85, 0.3))
			else:
				_stage.draw_rect(Rect2(Vector2(x - 5, y - 16), Vector2(10, 16)), Color(0.3 + 0.1 * (j % 3), 0.35, 0.5, 0.9))
	# 상인 (모자 + 동그라미 머리 + 몸)
	var mc: Vector2 = Vector2(s.x * 0.5, s.y * 0.42)
	_stage.draw_rect(Rect2(mc + Vector2(-40, 10), Vector2(80, 70)), Color(0.45, 0.3, 0.18))
	_stage.draw_circle(mc, 26, Color(0.9, 0.75, 0.6))
	_stage.draw_rect(Rect2(mc + Vector2(-34, -30), Vector2(68, 8)), Color(0.2, 0.14, 0.1))
	_stage.draw_rect(Rect2(mc + Vector2(-20, -50), Vector2(40, 22)), Color(0.2, 0.14, 0.1))
	# 말풍선
	if _bubble != "":
		var at: Vector2 = Vector2(s.x * 0.58, s.y * 0.22) if not _bubble_lord else Vector2(20, s.y * 0.86)
		var width: float = minf(font.get_string_size(_bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 20, s.x * 0.4)
		_stage.draw_rect(Rect2(at, Vector2(width, 44)), Color(0.95, 0.92, 0.85) if not _bubble_lord else Color(0.55, 0.15, 0.25))
		_stage.draw_multiline_string(font, at + Vector2(10, 18), _bubble, HORIZONTAL_ALIGNMENT_LEFT, width - 20, 14, 2, Color(0.15, 0.1, 0.1) if not _bubble_lord else Color.WHITE)
	# 카운터
	var cy: float = s.y * 0.72
	_stage.draw_rect(Rect2(Vector2(0, cy), Vector2(s.x, 26)), Color(0.42, 0.26, 0.14))
	_stage.draw_rect(Rect2(Vector2(0, cy), Vector2(s.x, 4)), Color(0.6, 0.4, 0.22))
	# 카운터 위 물건 (종류별 색 네모 + 글자)
	var e: Dictionary = current()
	if e.is_empty():
		return
	var c: Vector2 = Vector2(s.x * 0.5 + _slide, cy - 34)
	var color: Color = Color(0.6, 0.6, 0.65)
	var mark: String = "?"
	match String(e.kind):
		"gear":
			color = Color(0.7, 0.72, 0.78)
			mark = "검"
		"bundle", "resource":
			color = Color(0.55, 0.4, 0.25)
			mark = TerritoryLogic.resource_name(String(e.id)).left(1)
		"valuable":
			color = GOLD_COLOR
			mark = "금"
		_:
			color = Color(0.85, 0.25, 0.25) if String(e.id).begins_with("potion") else Color(0.5, 0.6, 0.75)
			mark = (_shop.entry_name(e) if tab == "buy" else _shop.sell_name(e)).left(1)
	_stage.draw_rect(Rect2(c - Vector2(30, 30), Vector2(60, 60)), color)
	if bool(e.get("festival", false)):
		_stage.draw_rect(Rect2(c - Vector2(34, 34), Vector2(68, 68)), GOLD_COLOR, false, 3.0)
	_stage.draw_string(font, c + Vector2(-10, 8), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.BLACK)
	if tab == "buy" and int(e.get("left", 1)) <= 0:
		_stage.draw_string(font, c + Vector2(-34, 4), "다 팔림", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.3, 0.3))
