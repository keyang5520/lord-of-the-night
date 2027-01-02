class_name ShopScreen
extends Control
## 상점 화면 (merchant.md 5장, C-086): 영지 위에 뜨는 창 (창고 창과 같은 크기). 창 전체 = 가게 그림 (진열장 · 상인 · 카운터 위 물건 · ◀ 점 ▶), 그 위 오른쪽 = 물건 정보 칸.
## 정보 칸 위 = 이름, 그 아래 탭 셋 [의뢰] [사기] [팔기] (Tab, C-298). 맨 아래 한 줄 = [그 탭의 일 (Enter)] [나가기 (Esc)]. 창 밖 클릭 = 닫기. 사기는 바로, 팔기 · 의뢰 포기는 공용 확인 창.
## 의뢰 = 상인의 납품 계약 (MarketLogic, C-187). 의뢰 게시판 건물과는 다름
## 사고파는 계산은 ShopLogic (화면 없이 테스트). 열려 있는 동안 영지 시계는 멈춤 (territory_scene이 봄)
## 웹으로 치면 영지 페이지 위에 뜨는 전체 화면 모달 컴포넌트.

signal closed
## 사거나 팔았을 때 (영지 화면이 숫자를 다시 그림)
signal traded
## 사건 기록에 남길 한 줄 (납품 계약, C-187)
signal said(text: String)

## 창 최대 크기 (창고 창과 같음) · 테두리 두께 · 정보 칸 너비 · 정보 칸 글 너비 · 정보 칸이 시작하는 높이 (그림 높이의 비율, 말풍선 아래)
const WINDOW: Vector2 = Vector2(1080, 600)
const FRAME: float = 6.0
const SIDE_W: float = 330.0
const TEXT_W: float = 298.0
const SIDE_TOP: float = 0.21
const GOLD_COLOR: Color = Color(1.0, 0.82, 0.3)
const GRADE_COLORS: Array[Color] = [Color.WHITE, Color(0.55, 0.95, 0.55), Color(0.5, 0.7, 1.0), Color(0.8, 0.55, 1.0)]
## 밝은 바탕 위 등급 색 (C-216)
const GRADE_INKS: Array[Color] = [CozyTheme.INK, CozyTheme.LEAF, Color("2f6fb3"), CozyTheme.GRAPE]
const DOTS_MAX: int = 12
## 탭 순서 (Tab 키도 이 순서, C-298)
const TABS: Array[String] = ["deal", "buy", "sell"]
## 그림 세로 칸 수 (이만큼이 창 높이에 꽉 차게 늘어남) · 뒷벽 그림 가로 칸 수 · 상인 그림 칸 수 · 카운터 그림에서 윗면 위로 비운 줄 (저울 · 금화 자리)
const STAGE_ROWS: float = 117.0
const WALL_COLS: float = 280.0
const FACE_DOTS: Vector2 = Vector2(56, 60)
const COUNTER_HEAD: float = 24.0
## 카운터 위 물건: 한 변 · 카운터 윗면보다 아래로 (도트 칸). 물건 테두리 · 장날 테두리 · 점 줄 뒤 띠와 화살표의 색
const GOODS_DOTS: float = 32.0
const GOODS_DOWN: float = 21.0
const RIM: Color = Color("fff8e6")
const RIM_FESTIVAL: Color = Color("ffd14d")
const STRIP: Color = Color("3b1f45")
const STRIP_EDGE: Color = Color("1b1020")
## 상인 말 (임시, 최종은 writer)
static var LINES: Dictionary = GameText.dict("shop_screen", "LINES")

var tab: String = "buy"
## 어둠의 상인 화면 (C-099 9장)
var dark: bool = false
## 밝은 종이로 그릴까 (낮 영지 상점, C-216). 어둠의 상인 · 밤에 여는 수레는 어두운 쪽 그대로. 띄우기 전에 정함
var bright: bool = false
var index: int = 0
var _t: TerritoryLogic
var _shop: ShopLogic
var _stage: Control
var _tabs: HBoxContainer
var _deal_tab: Button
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
## [의뢰] 탭 (C-298): 글 · 가진 수 막대 / 단골 줄 / [거절] · [포기]. 가진 금화 · 붉은 줄은 다른 탭과 같이 씀
var _deal: VBoxContainer
var _deal_title: Label
var _deal_text: Label
var _deal_have: HBoxContainer
var _streak: Label
var _decline: Button
var _abandon: Button
## 물건 탭에서만 보이는 것 (이름 · 막대 · 값 · 점 줄 · ◀ ▶ …)
var _goods_only: Array[Control] = []
var _action: Button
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
	if bright:
		theme = CozyTheme.theme()
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.0, 0.09, 0.6) if dark else Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:  # 창 밖 클릭 = 닫기
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			UiSounds.cue("cancel")
			close())
	add_child(dim)
	var box_size := Vector2(minf(WINDOW.x, size.x - 40.0), minf(WINDOW.y, size.y - 28.0))
	var frame := Panel.new()
	frame.name = "ShopWindow"
	frame.position = ((size - box_size) / 2.0).round()
	frame.size = box_size
	frame.add_theme_stylebox_override("panel", CozyTheme.window(FRAME) if bright else MoonTheme.box(MoonTheme.PARCH, MoonTheme.SILVER, 2, FRAME))
	add_child(frame)
	_build_stage(box_size, frame)
	# 그림 위 오른쪽: 정보 칸
	var side := PanelContainer.new()
	side.name = "ShopSide"
	side.position = Vector2(_stage.size.x - SIDE_W - 12.0, roundf(_stage.size.y * SIDE_TOP))
	side.size = Vector2(SIDE_W, _stage.size.y - side.position.y - 12.0)
	side.add_theme_stylebox_override("panel", CozyTheme.window(14.0) if bright else MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 1, 14))
	_stage.add_child(side)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	side.add_child(outer)
	var title := Label.new()
	title.text = "어둠의 상인 「검은 마차」" if dark else "상점" + (" · 장날" if _shop.festival_today() else "")
	GameTheme.title(title, 20)
	outer.add_child(title)
	_tabs = HBoxContainer.new()  # 이름 아래 탭 셋, 같은 너비 (C-298)
	_tabs.name = "ShopTabs"
	_tabs.add_theme_constant_override("separation", 6)
	outer.add_child(_tabs)
	_deal_tab = _tab_button("ShopDealTab", "의뢰", "deal")
	_deal_tab.visible = not TerritoryRules.act_off("contract") or not _shop.market.contract.is_empty()
	_buy_tab = _tab_button("ShopBuyTab", "사기", "buy")
	_sell_tab = _tab_button("ShopSellTab", "팔기", "sell")
	var scroll := ScrollContainer.new()  # 글이 길어도 아래 단추는 늘 보임
	scroll.name = "ShopInfo"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 5)
	scroll.add_child(box)
	_band = RichTextLabel.new()  # 시세 띠 (팔기 탭, C-187)
	_band.name = "MarketBand"
	_band.bbcode_enabled = true
	_band.fit_content = true
	_band.scroll_active = false
	_band.custom_minimum_size = Vector2(TEXT_W, 0)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_theme_font_size_override("normal_font_size", 13)
	box.add_child(_band)
	box.add_child(HSeparator.new())
	_build_deal_box(box)
	_name = _label(box, "ShopName", 18)
	_bars = VBoxContainer.new()
	_bars.name = "ShopBars"
	box.add_child(_bars)
	_effect = _label(box, "ShopEffect", 13)
	_desc = _label(box, "ShopDesc", 12)
	if bright:
		_desc.add_theme_color_override("font_color", CozyTheme.INK2)
	else:
		_desc.modulate = Color(0.8, 0.8, 0.8)
	var line := HSeparator.new()
	box.add_child(line)
	_price = _label(box, "ShopPrice", 15)
	_gold = _label(box, "ShopGold", 15)
	_left = _label(box, "ShopLeft", 15)
	_streak = _label(box, "ContractStreak", 13)
	_warn = _label(box, "ShopWarn", 14)
	_warn.add_theme_color_override("font_color", CozyTheme.ROSE if bright else Color(1.0, 0.45, 0.4))
	_decline = _button("ContractDecline", "거절", func() -> void:
		_shop.market.decline()
		_deal_done("", LINES.no_deal))
	_abandon = _button("ContractAbandon", "포기", func() -> void:
		ConfirmBox.ask("상인과의 계약을 포기하시겠습니까?", ["이어서 지킨 계약 수가 0이 됩니다" + (" · 단골이 풀립니다" if _shop.market.regular else "")], func() -> void: _deal_done(_shop.market.abandon(), LINES.broken)))
	for b: Button in [_decline, _abandon]:
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b.custom_minimum_size = Vector2(80, 0)
		box.add_child(b)
	_goods_only.append_array([_name, _bars, _effect, _desc, line, _price, _left, _dots, _count] as Array[Control])
	_build_buttons(outer)
	_bubble = _greeting()
	if dark:  # 사기만 (팔기 없음). 어두운 그림은 따로 (cart_wall · cart_counter)
		_tabs.visible = false
		_buy_tab.visible = false
		_sell_tab.visible = false
	refresh()


## 정보 칸 맨 아래: 단추 한 줄
func _build_buttons(outer: VBoxContainer) -> void:
	# 정보 칸 맨 아래: 단추 한 줄
	var row := HBoxContainer.new()
	row.name = "ShopButtons"
	row.add_theme_constant_override("separation", 8)
	outer.add_child(row)
	_action = _button("ShopAction", "", act)
	_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var leave := _button("ShopExit", "나가기 (Esc)", close)
	for b: Button in [_action, leave]:
		b.custom_minimum_size = Vector2(0, 40)
		row.add_child(b)


## 창 전체: 가게 그림 (선반 · 상인 · 카운터 · 물건) · 점 줄
func _build_stage(box_size: Vector2, frame: Panel) -> void:
	# 창 전체: 가게 그림 (선반 · 상인 · 카운터 · 물건)
	_stage = Control.new()
	_stage.name = "ShopStage"
	_stage.position = Vector2(FRAME, FRAME)
	_stage.size = box_size - Vector2(FRAME, FRAME) * 2.0
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.clip_contents = true
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.draw.connect(_draw_stage)
	_stage.gui_input.connect(_stage_input)
	frame.add_child(_stage)
	var strip := Panel.new()  # 점 줄 뒤의 보라 띠 (◀부터 ▶까지)
	strip.name = "ShopStrip"
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_theme_stylebox_override("panel", _flat(STRIP, 2))
	_stage.add_child(strip)
	_goods_only.append(strip)
	_dots = HBoxContainer.new()
	_dots.name = "ShopDots"
	_dots.add_theme_constant_override("separation", 6)
	_dots.position = Vector2(_stage.size.x / 2.0 - 120, roundf(_stage.size.y * 0.72 + 26.0 * _dot()) - 12.0)  # 깔개와 바닥 사이
	_dots.custom_minimum_size = Vector2(240, 24)
	_dots.alignment = BoxContainer.ALIGNMENT_CENTER
	_stage.add_child(_dots)
	strip.position = Vector2(_stage.size.x / 2.0 - 154.0, _dots.position.y - 5.0)
	strip.size = Vector2(308, 34)
	for arrow: Array in [["ShopPrev", "◀", -1, -154.0], ["ShopNext", "▶", 1, 120.0]]:  # 점 줄 양옆
		var delta: int = arrow[2]
		var turn := _button(arrow[0], arrow[1], func() -> void: step(delta))
		turn.position = Vector2(_stage.size.x / 2.0 + float(arrow[3]), _dots.position.y - 5.0)
		turn.custom_minimum_size = Vector2(34, 34)
		for state: String in ["normal", "hover", "pressed"]:
			turn.add_theme_stylebox_override(state, _flat(RIM_FESTIVAL if state != "hover" else RIM_FESTIVAL.lightened(0.35), 2))
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			turn.add_theme_color_override(state, STRIP)
		_stage.add_child(turn)
		_goods_only.append(turn)
	_count = Label.new()
	_count.name = "ShopCount"
	_count.position = _dots.position + Vector2(0, -2)
	_count.custom_minimum_size = Vector2(240, 0)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.add_theme_color_override("font_color", RIM)
	_stage.add_child(_count)


## 어두운 테를 두른 한 색 판 (띠 · 화살표)
static func _flat(color: Color, edge: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = STRIP_EDGE
	box.set_border_width_all(edge)
	return box


## 의뢰 칸: 제목 · 글 · 가진 수 막대
func _build_deal_box(box: VBoxContainer) -> void:
	_deal = VBoxContainer.new()
	_deal.name = "ShopDealBox"
	_deal.add_theme_constant_override("separation", 6)
	box.add_child(_deal)
	_deal_title = _label(_deal, "ContractTitle", 18)
	_deal_text = _label(_deal, "ContractText", 15)
	_deal_have = HBoxContainer.new()
	_deal_have.name = "ContractHave"
	_deal.add_child(_deal_have)
	var have := Label.new()
	have.name = "Count"
	have.custom_minimum_size = Vector2(130, 0)
	_deal_have.add_child(have)
	var gauge := ProgressBar.new()
	gauge.name = "Bar"
	gauge.show_percentage = false
	gauge.custom_minimum_size = Vector2(TEXT_W - 140.0, 14)
	gauge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_deal_have.add_child(gauge)


func _tab_button(node_name: String, text: String, which: String) -> Button:
	var b := _button(node_name, text, func() -> void: set_tab(which))
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 34)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.add_child(b)
	return b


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
	l.custom_minimum_size = Vector2(TEXT_W, 0)
	l.add_theme_font_size_override("font_size", font)
	parent.add_child(l)
	return l


## 이 탭의 물건 ([의뢰] 탭은 물건이 없음)
func entries() -> Array[Dictionary]:
	if tab == "deal":
		return []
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
	_bubble = _greeting()
	refresh()


## 탭을 열 때 상인 말: 의뢰는 그때 형편대로, 사기 · 팔기는 인사 (장날이면 장날 인사)
func _greeting() -> String:
	if dark:
		return LINES.dark_hello
	if tab == "deal":
		var m: MarketLogic = _shop.market
		if m.on() and m.offered():
			return LINES.deal_offer
		if m.on() and m.accepted():
			return LINES.deal_ready if m.deliver_block() == "" else LINES.deal_wait
		return LINES.deal_none
	if tab == "sell" and not entries().any(func(e: Dictionary) -> bool: return bool(e.enabled)):
		return LINES.empty
	return LINES.festival if _shop.festival_today() else LINES.hello


## Enter 단추: 의뢰 받기 · 넘기기 / 사기 (바로) / 팔기 (확인 창)
func act() -> void:
	if tab == "deal":
		var m: MarketLogic = _shop.market
		if m.on() and m.offered():
			_accept_deal()
		elif m.on() and m.deliver_block() == "":
			_deliver_deal()
		return
	var e: Dictionary = current()
	if e.is_empty():
		return
	if tab == "buy":
		var block: String = _shop.buy_block(e)
		if block != "":
			UiSounds.cue("denied")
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
		UiSounds.cue("denied")
		_bubble = "%d개부터 받습니다." % int(e.amount)
		refresh()
		return
	var what: String = _shop.sell_name(e)
	ConfirmBox.ask("%s%s 금화 %d에 파시겠습니까?" % [what, ConfirmBox.obj(what), int(e.price)], [], func() -> void:
		sell_now(String(e.kind), String(e.id)))


## 사기 (확인 창 [예] 다음 · 테스트도 씀)
func buy_now(e: Dictionary) -> void:
	_shop.buy(e)
	UiSounds.cue("trade")
	_bubble = LINES.dark_bought if dark else LINES.bought
	_bubble_lord = false
	_flash_gold()
	traded.emit()
	refresh()

## 확인 창 [예] 다음 (테스트도 씀)
func sell_now(kind: String, id: String) -> void:
	_shop.sell(kind, id)
	UiSounds.cue("trade")
	_bubble = LINES.sold
	_bubble_lord = false
	_flash_gold()
	traded.emit()
	refresh()


func close() -> void:
	closed.emit()
	queue_free()


# ── 시세 띠 · [의뢰] 탭 (C-187 · C-298) ──────────────────

func _refresh_market() -> void:
	var m: MarketLogic = _shop.market
	_band.visible = tab == "sell" and m.on()
	_deal_tab.text = "의뢰 •" if m.on() and (m.offered() or m.deliver_block() == "") else "의뢰"  # 제안이 왔거나 지금 넘길 수 있음
	if not m.on():
		return
	var names: PackedStringArray = []
	for w: Dictionary in m.wanted_now():
		var one: String = "%s %s" % [Goods.title(w.id), MarketLogic.mult_text(w.mult)]
		names.append("[color=#%s]%s[/color]" % [_gold_ink().to_html(false), one] if w.fair else one)
	_band.text = "상인이 찾는 것: %s  │  넘쳐 나는 것: %s %s  │  %s" % [" · ".join(names), Goods.title(m.glut.id), MarketLogic.mult_text(m.glut.mult),
		"%d일 남음" % m.days_left() if m.days_left() > 0 else "오늘까지"]


## [의뢰] 탭 (C-298): 제안 · 받은 의뢰 · 없을 때 까닭. 다른 탭이면 감춤
func _refresh_deal() -> void:
	var m: MarketLogic = _shop.market
	var here: bool = tab == "deal"
	var live: bool = m.on() and not m.contract.is_empty()
	_deal.visible = here
	_deal_have.visible = live
	_streak.visible = here and m.on()
	_decline.visible = here and m.on() and m.offered()
	_abandon.visible = here and m.on() and m.accepted()
	if not here:
		return
	_deal_title.text = "받은 의뢰" if live and m.accepted() else "상인의 의뢰"
	if live:
		_deal_text.text = m.contract_text()
		var have: int = _shop.have_of(m.contract.item)
		(_deal_have.get_node("Count") as Label).text = "가진 수  %d / %d" % [have, int(m.contract.qty)]
		var gauge: ProgressBar = _deal_have.get_node("Bar")
		gauge.max_value = int(m.contract.qty)
		gauge.value = mini(have, int(m.contract.qty))
	elif not m.on():
		_deal_text.text = "상인이 내일 아침부터 의뢰를 가져옵니다."
	elif m.makeable().is_empty():
		_deal_text.text = "상인은 만든 물건만 맡깁니다. 제재소 · 벽돌 가마 · 제련소 · 방앗간 · 빵집 가운데 하나를 지으면 다음 제안부터 옵니다."
	else:
		_deal_text.text = "이번 의뢰는 없습니다. 상인이 %d일 뒤 새로 제안합니다." % (m.days_left() + 1)
	_streak.text = "◆ 단골" if m.regular else "단골까지 %d / %d" % [m.streak, _t.rules.regular_streak]
	_streak.add_theme_color_override("font_color", _gold_ink() if m.regular else (CozyTheme.INK2 if bright else MoonTheme.INK2))
	_warn.text = m.deliver_block() if m.on() and m.accepted() else ""
	_action.text = "받기 (Enter)" if live and m.offered() else "넘기기 (Enter)"
	_action.disabled = not live or (m.accepted() and m.deliver_block() != "")


func _accept_deal() -> void:
	_deal_done(_shop.market.accept(), LINES.deal)


func _deliver_deal() -> void:
	var was: bool = _shop.market.regular
	var lines: Array[String] = _shop.market.deliver()
	if lines.is_empty():
		refresh()
		return
	UiSounds.cue("trade")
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


## 금색 글: 밝은 바탕에서는 진한 꿀색
func _gold_ink() -> Color:
	return CozyTheme.WARN if bright else GOLD_COLOR


func _flash_gold() -> void:
	_gold.modulate = Color(1.0, 0.9, 0.2)
	var tween := create_tween()
	tween.tween_property(_gold, "modulate", Color.WHITE, 0.4)


func refresh() -> void:
	if _name == null:
		return
	var list: Array[Dictionary] = entries()
	var e: Dictionary = current()
	_deal_tab.button_pressed = tab == "deal"
	_buy_tab.button_pressed = tab == "buy"
	_sell_tab.button_pressed = tab == "sell"
	_action.text = "사기 (Enter)" if tab == "buy" else "팔기 (Enter)"
	_gold.text = "가진 금화      금화 %d" % _t.gold
	_refresh_market()
	for child in _bars.get_children():
		child.queue_free()
	for child in _dots.get_children():
		child.queue_free()
	_warn.text = ""
	for node: Control in _goods_only:
		node.visible = tab != "deal"
	_refresh_deal()
	if tab == "deal":
		_stage.queue_redraw()
		return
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
	var plain: Color = CozyTheme.INK if bright else Color.WHITE
	_name.add_theme_color_override("font_color", _gold_ink() if bool(e.get("festival", false)) else ((GRADE_INKS if bright else GRADE_COLORS)[clampi(int(e.get("grade", 0)), 0, 3)] if String(e.kind) == "gear" else plain))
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
			dot.add_theme_font_size_override("font_size", 20 if i == index else 14)
			for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
				dot.add_theme_color_override(state, RIM_FESTIVAL if bool(list[i].get("festival", false)) else RIM)
			var at: int = i
			dot.pressed.connect(func() -> void:
				index = at
				refresh())
			_dots.add_child(dot)
	_stage.queue_redraw()


func _effect_text(e: Dictionary) -> String:
	match String(e.kind):
		"deal":
			return _shop.deal_effect(String(e.id))
		"slave":
			return "영지민 (공포 60 · 기분 30에서 시작)"
		"contract":
			return "★5 감독이 새벽에 성으로 (그 건물만 감독)"
		"person":
			return "새벽에 성으로 옴 (%s)" % (("맞는 건물: %s" % TerritoryLogic.building_data(String(e.fit)).display_name if String(e.get("fit", "")) != "" else "관리인: 건물 하나를 감독") if String(e.id) == "sup" else "동료: 밤 사냥에 데려감 · 길드 자리 1")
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
	if String(e.kind) == "deal":
		return "%s\n다음에는 금화 %d" % [String(ShopLogic.DEAL_TEXT[String(e.id)][2]), _shop.deal_next_price(String(e.id))]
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
		bar.custom_minimum_size = Vector2(TEXT_W - 100.0, 14)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(bar)
		_bars.add_child(line)


func _input(event: InputEvent) -> void:
	if ConfirmBox.is_open() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel"):
		UiSounds.cue("cancel")
		close()
	elif event.is_action_pressed("shop_tab") and not dark:
		set_tab(TABS[(TABS.find(tab) + 1) % TABS.size()])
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


## 도트 한 칸 크기: 그림이 창 높이에 꽉 차게 (기본 창 5), 아주 넓은 창이면 가로에 맞춤. 실제 화면 픽셀로 떨어지게 반올림
func _dot() -> float:
	var s: Vector2 = _stage.size
	var k: float = maxf(get_viewport().get_stretch_transform().get_scale().x, 0.01)
	return maxf(roundf(s.y / STAGE_ROWS * k), ceilf(s.x / WALL_COLS * k)) / k


## 도트 그림: 뒷벽 · 진열장 → 상인 → 카운터 → 카운터 위 물건 → 말풍선 (tools/building_art/shop_art.py · talk_people.py)
func _draw_stage() -> void:
	var s: Vector2 = _stage.size
	var mid: float = roundf(s.x * 0.5)
	var dot: float = _dot()
	var cy: float = roundf(s.y * 0.72)  # 카운터 윗면이 시작하는 높이
	_stage.draw_rect(Rect2(Vector2.ZERO, s), Color("2a1c40") if dark else Color("a8743f"))
	var wall: Texture2D = PixelArt.texture("shop", "cart_wall" if dark else "wall")
	if wall != null:
		var ws: Vector2 = wall.get_size() * dot
		_stage.draw_texture_rect(wall, Rect2(Vector2(mid - ws.x * 0.5, cy - ws.y), ws), false)
	var awning: Texture2D = PixelArt.texture("shop", "cart_awning" if dark else "awning")  # 차양은 늘 맨 위
	if awning != null:
		var a_size: Vector2 = awning.get_size() * dot
		_stage.draw_texture_rect(awning, Rect2(Vector2(mid - a_size.x * 0.5, 0), a_size), false)
	var face: Texture2D = Portraits.texture(("cart" if dark else "merchant") + _mood())
	if face != null:
		var fs: Vector2 = FACE_DOTS * dot
		_stage.draw_texture_rect(face, Rect2(Vector2(mid - fs.x * 0.5, cy - fs.y), fs), false)
	var counter: Texture2D = PixelArt.texture("shop", "cart_counter" if dark else "counter")
	if counter != null:
		var cs: Vector2 = counter.get_size() * dot
		_stage.draw_texture_rect(counter, Rect2(Vector2(mid - cs.x * 0.5, cy - COUNTER_HEAD * dot), cs), false)
	_draw_goods(Vector2(mid + _slide, cy + GOODS_DOWN * dot), dot)
	_draw_bubble(s, mid, dot)


## 상인 표정: 사고팔거나 계약이 되면 웃음, 돈이 모자라거나 계약이 깨지면 곤란한 얼굴 (어둠의 상인은 웃음만)
func _mood() -> String:
	if _bubble in [LINES.bought, LINES.sold, LINES.deal, LINES.delivered, LINES.regular, LINES.dark_bought]:
		return "_happy"
	if not dark and _bubble in [LINES.poor, LINES.empty, LINES.no_deal, LINES.broken]:
		return "_sorry"
	return ""


## 카운터 위 물건 (foot = 물건 아래 가운데). 물건 모양을 따라 밝은 테두리 한 칸 (장날 물건은 금색), 다 팔리면 흐리게 + 「다 팔림」
func _draw_goods(foot: Vector2, dot: float) -> void:
	var e: Dictionary = current()
	if tab == "deal" and _shop.market.on() and not _shop.market.contract.is_empty():  # 의뢰 물건
		e = {"kind": "resource", "id": String(_shop.market.contract.item)}
	if e.is_empty():
		return
	var tex: Texture2D = goods_icon(e)
	var side: float = GOODS_DOTS * dot
	var box := Rect2(foot - Vector2(side * 0.5, side), Vector2(side, side))
	var sold_out: bool = tab == "buy" and int(e.get("left", 1)) <= 0
	var shape: Texture2D = _shape_of(tex)
	if shape != null:
		for x in [-dot, 0.0, dot]:
			for y in [-dot, 0.0, dot]:
				if x != 0.0 or y != 0.0:
					_stage.draw_texture_rect(shape, Rect2(box.position + Vector2(x, y), box.size), false, RIM_FESTIVAL if bool(e.get("festival", false)) else RIM)
	if tex != null:
		_stage.draw_texture_rect(tex, box, false, Color(1, 1, 1, 0.45) if sold_out else Color.WHITE)
	if sold_out:
		var font: Font = ThemeDB.fallback_font
		var at := Vector2(box.position.x, box.get_center().y + 13.0)
		_stage.draw_string_outline(font, at, "다 팔림", HORIZONTAL_ALIGNMENT_CENTER, side, 36, 10, Color("fff4dc"))
		_stage.draw_string(font, at, "다 팔림", HORIZONTAL_ALIGNMENT_CENTER, side, 36, Color("b03048"))


## 물건 그림의 모양만 흰색으로 채운 그림 (테두리용, 한 번 만들어 기억). 색을 곱하는 것으로는 어두운 물건이 안 밝아짐
static var _shapes: Dictionary = {}


static func _shape_of(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if _shapes.has(tex):
		return _shapes[tex]
	var out: Texture2D = null
	var image: Image = tex.get_image()
	if image != null and not image.is_empty():
		image = image.duplicate() as Image
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		for y in image.get_height():
			for x in image.get_width():
				image.set_pixel(x, y, Color.WHITE if image.get_pixel(x, y).a > 0.5 else Color(1, 1, 1, 0))
		out = ImageTexture.create_from_image(image)
	_shapes[tex] = out
	return out


## 물건 그림 (16×16): 무기 = 상점 그림, 장신구 = 공통 그림, 사람 · 계약서, 나머지는 창고 창과 같은 자원 · 아이템 아이콘
static func goods_icon(e: Dictionary) -> Texture2D:
	var id: String = String(e.id)
	match String(e.kind):
		"deal":
			return PixelArt.icon(String({"deal_blood": "blood", "deal_hired": "companion", "deal_flag": "orders"}.get(id, "gold")))
		"gear":
			var tex: Texture2D = PixelArt.texture("shop", id)
			return tex if tex != null else PixelArt.icon("accessory")
		"slave", "person":
			return PixelArt.icon("servants")
		"contract":
			return PixelArt.icon("orders")
	return BuildingPanel.res_icon("food" if id == "bread" else id)


## 말풍선: 상인은 머리 오른쪽 위 (꼬리는 상인 쪽), 미라벨 (은 조각)은 왼쪽 아래
func _draw_bubble(s: Vector2, mid: float, dot: float) -> void:
	if _bubble == "":
		return
	var font: Font = ThemeDB.fallback_font
	var fs: int = clampi(roundi(14.0 * dot / 5.0), 14, 20)  # 큰 창에선 글자도 크게
	var width: float = minf(font.get_string_size(_bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 28.0, s.x - mid - 13.0 * dot - 12.0)
	var text: Vector2 = font.get_multiline_string_size(_bubble, HORIZONTAL_ALIGNMENT_LEFT, width - 24.0, fs)
	var h: float = text.y + 16.0
	var edge: Color = Color("1b1020")
	var fill: Color = Color("fff8e6")
	var ink: Color = Color("553427")
	var at := Vector2(mid + 13.0 * dot, maxf(minf(s.y * 0.72 - 60.0 * dot, s.y * SIDE_TOP + 4.0) - h - 8.0, 12.0))
	if _bubble_lord:
		fill = Color("8e2238")
		ink = Color.WHITE
		at = Vector2(20.0, s.y - h - 12.0)
	var r := Rect2(at.round(), Vector2(width, h).round())
	_stage.draw_rect(r.grow_individual(4, 0, 4, 0), edge)  # 도트 모서리 상자
	_stage.draw_rect(r.grow_individual(0, 4, 0, 4), edge)
	_stage.draw_rect(r, fill)
	if not _bubble_lord:
		for i in 3:  # 꼬리 (계단 모양)
			var w: float = 20.0 - i * 6.0
			var p := Vector2(r.position.x + 12.0, r.end.y + i * 5.0)
			_stage.draw_rect(Rect2(p - Vector2(4, 0), Vector2(w + 8.0, 9)), edge)
		for i in 3:
			_stage.draw_rect(Rect2(Vector2(r.position.x + 12.0, r.end.y + i * 5.0), Vector2(20.0 - i * 6.0, 5)), fill)
	_stage.draw_multiline_string(font, r.position + Vector2(12, 8.0 + font.get_ascent(fs)), _bubble, HORIZONTAL_ALIGNMENT_LEFT, width - 24.0, fs, -1, ink)
