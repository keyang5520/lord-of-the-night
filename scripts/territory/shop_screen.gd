class_name ShopScreen
extends Control
## 상점 화면 (merchant.md 5장): 영지 위에 뜨는 가게. 왼쪽 = 차양 · 간판 아래 진열 선반 (모든 물건이 격자로 한꺼번에), 오른쪽 = 상인과 계산대 (고른 물건 · 수량 · 값 · 단추), 오른쪽 위 = 늘 같은 자리의 금화.
## 탭 셋 [의뢰] [사기] [팔기]은 선반 색이 서로 다름. 어둠의 상인 (dark)은 같은 틀의 보랏빛 · 촛불, 사기만. 사기는 바로, 팔기 · 의뢰 포기는 공용 확인 창.
## 의뢰 = 상인의 납품 계약 (MarketLogic, 주문서는 ShopOrderBoard). 의뢰 게시판 건물과는 다름
## 사고파는 계산은 ShopLogic (화면 없이 테스트). 선반 한 칸은 ShopGoodsCard, 색은 ShopLook. 열려 있는 동안 영지 시계는 멈춤 (territory_scene이 봄)
## 웹으로 치면 왼쪽 상품 목록 + 오른쪽 장바구니로 된 쇼핑몰 모달.

signal closed
## 사거나 팔았을 때 (영지 화면이 숫자를 다시 그림)
signal traded
## 사건 기록에 남길 한 줄 (납품 계약, C-187)
signal said(text: String)

## 창 최대 크기 (창고 창과 같음) · 테두리 두께
const WINDOW: Vector2 = Vector2(1080, 600)
const FRAME: float = 6.0
## 차양 높이 (도트 4픽셀 × 14줄) · 탭 줄 높이 · 오른쪽 칸 너비 · 가장자리 틈
const AWNING: float = 56.0
const TAB_H: float = 36.0
const SIDE_W: float = 336.0
const GAP: float = 14.0
## 상인 자리 높이 · 상인 그림 (56×60칸을 3배)
const BOOTH_H: float = 158.0
const FACE: Vector2 = Vector2(168, 180)
## 탭 순서 (Tab 키도 이 순서, C-298)
const TABS: Array[String] = ["deal", "buy", "sell"]
## 상인 말 · 물건 쓰임새 · 탭 옆 안내 (임시, 최종은 writer)
static var LINES: Dictionary = GameText.dict("shop_screen", "LINES")
static var USES: Dictionary = GameText.dict("shop_screen", "USES")
static var HINTS: Dictionary = GameText.dict("shop_screen", "HINTS")
## 지난번에 보던 탭 (낮 상점을 그냥 열면 이 탭부터)
static var last_tab: String = "buy"

var tab: String = "buy"
## 어둠의 상인 화면 (C-099 9장)
var dark: bool = false
## 밝은 종이로 그릴까 (낮 영지 상점, C-216). 어둠의 상인은 어두운 쪽. 띄우기 전에 정함
var bright: bool = false
var index: int = 0
## 한 번에 사거나 팔 묶음 수
var amount: int = 1
## 상인이 지금 하는 말 · 미라벨의 말인가
var bubble: String = ""
var _bubble_lord: bool = false
var _mood: String = ""
var _t: TerritoryLogic
var _shop: ShopLogic
var _look: ShopLook
var _stage: Control
var _shelf: Panel
var _tabs: HBoxContainer
var _deal_tab: Button
var _buy_tab: Button
var _sell_tab: Button
var _hint: Label
var _band: RichTextLabel
var _scroll: ScrollContainer
var _grid: GridContainer
var _cards: Array[ShopGoodsCard] = []
var _shelf_key: String = ""
var _board: ShopOrderBoard
var _booth: Control
var _face_hop: float = 0.0
var _gold: Label
var _shown_gold: int = -1
var _gold_tween: Tween
## 계산대
var _icon: TextureRect
var _name: Label
var _left: Label
var _bars: VBoxContainer
var _effect: Label
var _desc: Label
var _many: HBoxContainer
var _price_name: Label
var _price: Label
var _after: Label
var _stamps: HBoxContainer
var _streak: Label
var _warn: Label
var _decline: Button
var _abandon: Button
var _action: Button
var _picked_key: String = ""
## 팔기 선반의 순서 (탭을 열 때 한 번 정함: 팔아서 수가 줄어도 칸이 안 움직임)
var _sell_order: PackedStringArray = []
## 모두 품절 · 팔 것이 없을 때 선반 앞에 걸리는 나무 판
var _notice: PanelContainer
var _notice_text: Label
## 무기를 쥘 사람을 보여 주려고 읽기만 (없으면 안 보임)
var _run: RunState
var _sounds: SceneSounds


## dark_shop: 어둠의 상인 (C-099) — 사기만 · 어두운 색 · 사람 · 노예는 확인 창
func setup(territory: TerritoryLogic, start_tab: String = "buy", dark_shop: ShopLogic = null) -> void:
	_t = territory
	_shop = dark_shop if dark_shop != null else territory.shop
	dark = dark_shop != null
	tab = last_tab if start_tab == "buy" and not dark else start_tab
	if tab == "deal" and TerritoryRules.act_off("contract") and territory.shop.market.contract.is_empty():
		tab = "buy"
	_run = GameStore.now.run if GameStore.now != null and GameStore.now.run != null and GameStore.now.run.territory == territory else null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = CozyTheme.theme() if bright else MoonTheme.theme()
	_look = ShopLook.of(tab, dark, bright)
	_sounds = SceneSounds.new()
	add_child(_sounds)
	var dim := ColorRect.new()
	dim.color = Color(0.06, 0.0, 0.09, 0.66) if dark else Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:  # 창 밖 클릭 = 닫기
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(dim)
	var box_size := Vector2(minf(WINDOW.x, size.x - 40.0), minf(WINDOW.y, size.y - 28.0))
	var frame := Panel.new()
	frame.name = "ShopWindow"
	frame.position = ((size - box_size) / 2.0).round()
	frame.size = box_size
	frame.add_theme_stylebox_override("panel", CozyTheme.window(FRAME) if bright else MoonTheme.box(MoonTheme.PARCH, MoonTheme.SILVER, 2, FRAME))
	add_child(frame)
	_stage = Control.new()
	_stage.name = "ShopStage"
	_stage.position = Vector2(FRAME, FRAME)
	_stage.size = box_size - Vector2(FRAME, FRAME) * 2.0
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.clip_contents = true
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.draw.connect(func() -> void: ShopLook.wall(_stage, _stage.size, 4.0, dark))
	frame.add_child(_stage)
	var side_x: float = _stage.size.x - SIDE_W - GAP
	_build_booth(Rect2(side_x, AWNING - 4.0, SIDE_W, BOOTH_H + 4.0))
	_build_tabs(side_x - GAP * 2.0)
	_build_shelf(Rect2(GAP, AWNING + 8.0 + TAB_H, side_x - GAP * 2.0, _stage.size.y - AWNING - 8.0 - TAB_H - GAP))
	_build_counter(Rect2(side_x, AWNING + BOOTH_H, SIDE_W, _stage.size.y - AWNING - BOOTH_H - GAP))
	_build_top(side_x)
	_open_tab()
	refresh()


# ── 만들기 ────────────────────────────────────────────

## 맨 위: 차양 · 간판 · 금화 주머니 (장날엔 깃발 줄)
func _build_top(side_x: float) -> void:
	var fair: bool = not dark and _shop.festival_today()
	var top := Control.new()
	top.name = "ShopAwning"
	top.size = Vector2(_stage.size.x, AWNING + 20.0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(func() -> void:
		ShopLook.awning(top, top.size.x, 4.0, dark)
		if fair:
			ShopLook.bunting(top, top.size.x, AWNING - 1.0))
	_stage.add_child(top)
	var sign_board := PanelContainer.new()
	sign_board.name = "ShopSign"
	sign_board.add_theme_stylebox_override("panel", CozyTheme.patch(_look.plank if dark else Color("7c4a30"), ShopLook.EDGE, ShopLook.GOLD if not dark else Color("b08ae0"), 4, true, 10.0))
	sign_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(sign_board)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	sign_board.add_child(row)
	row.add_child(_pic(PixelArt.icon("gold" if not dark else "mana_lantern"), 32.0))
	var title := Label.new()
	title.text = "어둠의 상인 「검은 마차」" if dark else ("상점 · 오늘은 장날!" if fair else "상점")
	GameTheme.title(title, 24)
	title.add_theme_color_override("font_color", ShopLook.GOLD if fair else ShopLook.CREAM)
	row.add_child(title)
	row.add_child(_pic(PixelArt.icon("gold" if not dark else "mana_lantern"), 32.0))
	sign_board.reset_size()
	sign_board.position = Vector2(roundf((side_x - sign_board.size.x) * 0.5), 3.0)
	var purse := PanelContainer.new()
	purse.name = "ShopPurse"
	purse.add_theme_stylebox_override("panel", CozyTheme.patch(Color("3b2230"), ShopLook.EDGE, ShopLook.GOLD, 4, true, 8.0))
	purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	purse.custom_minimum_size = Vector2(206, 48)
	purse.position = Vector2(_stage.size.x - 206.0 - GAP - 46.0, 3.0)
	_stage.add_child(purse)
	var money := HBoxContainer.new()
	money.add_theme_constant_override("separation", 8)
	purse.add_child(money)
	money.add_child(_pic(PixelArt.icon("gold"), 32.0))
	var words := _label(money, "ShopGoldName", 13)
	words.text = "내 금화"
	words.add_theme_color_override("font_color", Color("e8d0b8"))
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gold = _label(money, "ShopGold", 24)
	GameTheme.title(_gold, 24)
	_gold.add_theme_color_override("font_color", ShopLook.GOLD)
	_gold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gold.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_gold.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var leave := _button("ShopExit", "✕", close)  # 다른 낮 창처럼 오른쪽 위
	leave.tooltip_text = "닫기 (Esc)"
	leave.position = Vector2(_stage.size.x - GAP - 38.0, 8.0)
	leave.custom_minimum_size = Vector2(38, 38)
	leave.add_theme_font_size_override("font_size", 17)
	_look.style_button(leave, CozyTheme.PEACH, 4.0)
	_stage.add_child(leave)


## 선반 위: 탭 셋 (같은 너비) · 안내 한 줄
func _build_tabs(width: float) -> void:
	_tabs = HBoxContainer.new()
	_tabs.name = "ShopTabs"
	_tabs.add_theme_constant_override("separation", 6)
	_tabs.position = Vector2(GAP, AWNING + 8.0)
	_stage.add_child(_tabs)
	_deal_tab = _tab_button("ShopDealTab", "의뢰", "deal", "orders")
	_deal_tab.visible = not TerritoryRules.act_off("contract") or not _shop.market.contract.is_empty()
	_buy_tab = _tab_button("ShopBuyTab", "사기", "buy", "potion_small")
	_sell_tab = _tab_button("ShopSellTab", "팔기", "sell", "gold")
	_hint = _label(_stage, "ShopHint", 14)
	_hint.position = Vector2(GAP, AWNING + 14.0)
	_hint.size = Vector2(width, 24)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if not dark else HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_color", CozyTheme.INK if not dark else MoonTheme.INK)
	if dark:  # 사기만 (팔기 없음). 탭 자리에 촛불
		_tabs.visible = false
		_buy_tab.visible = false
		_sell_tab.visible = false
		for x: float in [GAP + 20.0, GAP + 76.0, GAP + width - 100.0, GAP + width - 44.0]:
			_stage.add_child(_candle(Vector2(x, AWNING + 8.0 + TAB_H)))


## 촛대 하나: 일렁이는 불꽃 (그림 둘을 번갈아) + 둥근 불빛
func _candle(foot: Vector2) -> Control:
	var c := Control.new()
	c.position = foot
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var beat: int = int(Time.get_ticks_msec() / 180.0 + foot.x)
		for ring: Array in [[46.0, 0.05], [32.0, 0.07], [20.0, 0.1]]:
			c.draw_circle(Vector2(9, -26), float(ring[0]) + float(beat % 2) * 2.0, Color(1.0, 0.72, 0.35, float(ring[1])))
		c.draw_rect(Rect2(2, -16, 14, 16), Color("efe2d0"))
		c.draw_rect(Rect2(12, -16, 4, 16), Color("bda890"))
		c.draw_rect(Rect2(2, -16, 4, 7), Color("fff8ea"))
		c.draw_rect(Rect2(8, -19, 2, 3), ShopLook.EDGE)
		var flame: Texture2D = load("res://assets/ui/altar/flame_%d.png" % (beat % 2))
		c.draw_texture_rect(flame, Rect2(4, -33, 9, 15), false, Color(1.0, 0.72, 0.3)))
	var timer := Timer.new()
	timer.wait_time = 0.18
	timer.autostart = true
	timer.timeout.connect(c.queue_redraw)
	c.add_child(timer)
	return c


## 진열 선반: 시세 띠 (팔기) · 물건 격자 · 주문서 판 (의뢰)
func _build_shelf(area: Rect2) -> void:
	_shelf = Panel.new()
	_shelf.name = "ShopShelf"
	_shelf.position = area.position
	_shelf.size = area.size
	_stage.add_child(_shelf)
	_band = RichTextLabel.new()  # 시세 띠 (팔기 탭, C-187)
	_band.name = "MarketBand"
	_band.bbcode_enabled = true
	_band.scroll_active = false
	_band.autowrap_mode = TextServer.AUTOWRAP_OFF
	_band.position = Vector2(14, 9)
	_band.size = Vector2(area.size.x - 28.0, 22)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.add_theme_font_size_override("normal_font_size", 14)
	_band.add_theme_color_override("default_color", ShopLook.CREAM)
	_shelf.add_child(_band)
	_scroll = ScrollContainer.new()
	_scroll.name = "ShopGrid"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = false
	_shelf.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.add_theme_constant_override("h_separation", 0)
	_grid.add_theme_constant_override("v_separation", 0)
	_scroll.add_child(_grid)
	_notice = PanelContainer.new()
	_notice.name = "ShopNotice"
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.add_theme_stylebox_override("panel", CozyTheme.patch(Color("7c4a30") if not dark else Color("21142f"), ShopLook.EDGE, ShopLook.GOLD if not dark else Color("b08ae0"), 4, true, 18.0))
	_shelf.add_child(_notice)
	_notice_text = _label(_notice, "NoticeText", 17)
	_notice_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice_text.add_theme_color_override("font_color", ShopLook.CREAM)
	_board = ShopOrderBoard.new()
	_board.position = Vector2(8, 8)
	_board.size = area.size - Vector2(16, 16)
	_board.clip_contents = true
	_shelf.add_child(_board)


## 오른쪽 위: 진열장 앞에 선 상인과 말풍선
func _build_booth(area: Rect2) -> void:
	_booth = Control.new()
	_booth.name = "ShopBooth"
	_booth.position = area.position
	_booth.size = area.size
	_booth.clip_contents = true
	_booth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_booth.draw.connect(_draw_booth)
	_stage.add_child(_booth)


## 계산대: 고른 물건 (그림 · 이름 · 가진 수) → 설명 → 수량 → 값 · 남는 금화 → 단추 한 줄
func _build_counter(area: Rect2) -> void:
	var panel := PanelContainer.new()
	panel.name = "ShopSide"
	panel.position = area.position
	panel.size = area.size
	panel.add_theme_stylebox_override("panel", _look.paper(14.0))
	_stage.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	panel.add_child(outer)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	outer.add_child(head)
	var stand := PanelContainer.new()
	stand.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.edge(CozyTheme.PAPER2), 6.0) if bright else MoonTheme.box(Color("3a2c56"), Color("7a5aa8"), 2, 6.0))
	head.add_child(stand)
	_icon = _pic(null, 64.0)
	stand.add_child(_icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_child(words)
	_name = _label(words, "ShopName", 20)
	GameTheme.title(_name, 20)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_left = _label(words, "ShopLeft", 14)
	_left.add_theme_color_override("font_color", _look.ink2)
	var scroll := ScrollContainer.new()  # 글이 길어도 아래 단추는 늘 보임
	scroll.name = "ShopInfo"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	scroll.add_child(box)
	_bars = VBoxContainer.new()
	_bars.name = "ShopBars"
	box.add_child(_bars)
	_effect = _label(box, "ShopEffect", 15)
	_desc = _label(box, "ShopDesc", 14)
	_desc.add_theme_color_override("font_color", _look.ink2)
	for l: Label in [_effect, _desc]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_many = HBoxContainer.new()
	_many.name = "ShopMany"
	_many.add_theme_constant_override("separation", 6)
	outer.add_child(_many)
	var many_name := _label(_many, "ManyName", 15)
	many_name.text = "몇 개"
	many_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for row: Array in [["ShopLess", "−", -1], ["", "", 0], ["ShopMore", "+", 1], ["ShopMax", "최대", 999]]:
		if String(row[0]) == "":
			var n := _label(_many, "ManyCount", 20)
			GameTheme.title(n, 20)
			n.custom_minimum_size = Vector2(44, 0)
			n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			continue
		var delta: int = row[2]
		var b := _button(row[0], row[1], func() -> void: add_amount(delta))
		b.custom_minimum_size = Vector2(56 if delta == 999 else 36, 32)
		_look.style_button(b, CozyTheme.PAPER2, 4.0)
		_many.add_child(b)
	outer.add_child(HSeparator.new())
	_stamps = HBoxContainer.new()
	_stamps.name = "ShopStamps"
	_stamps.add_theme_constant_override("separation", 8)
	outer.add_child(_stamps)
	_streak = _label(_stamps, "ContractStreak", 15)
	_streak.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pay := HBoxContainer.new()
	outer.add_child(pay)
	_price_name = _label(pay, "ShopPriceName", 15)
	_price_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_price = _label(pay, "ShopPrice", 20)
	GameTheme.title(_price, 20)
	_after = _label(outer, "ShopAfter", 14)
	_after.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_after.add_theme_color_override("font_color", _look.ink2)
	_warn = _label(outer, "ShopWarn", 15)
	_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_warn.add_theme_color_override("font_color", _look.bad)
	var row := HBoxContainer.new()  # 맨 아래 단추 한 줄
	row.name = "ShopButtons"
	row.add_theme_constant_override("separation", 8)
	outer.add_child(row)
	_action = _button("ShopAction", "", act)
	_action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_action.add_theme_font_size_override("font_size", 18)
	_action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_decline = _button("ContractDecline", "거절", func() -> void:
		_sounds.play("ui_cancel", -4.0)
		_shop.market.decline()
		_deal_done("", LINES.no_deal, "_sorry"))
	_abandon = _button("ContractAbandon", "포기", func() -> void:
		ConfirmBox.ask("상인과의 계약을 포기하시겠습니까?", ["이어서 지킨 계약 수가 0이 됩니다" + (" · 단골이 풀립니다" if _shop.market.regular else "")], func() -> void: _deal_done(_shop.market.abandon(), LINES.broken, "_sorry")))
	for b: Button in [_decline, _abandon, _action]:  # 가장 중요한 단추는 늘 오른쪽 아래
		b.custom_minimum_size = Vector2(0, 46)
		row.add_child(b)
	for b: Button in [_decline, _abandon]:
		b.custom_minimum_size.x = 84.0
		_look.style_button(b, CozyTheme.PINK, 6.0)


func _tab_button(node_name: String, text: String, which: String, icon: String) -> Button:
	var b := _button(node_name, text, func() -> void: set_tab(which))
	b.toggle_mode = true
	b.icon = PixelArt.icon(icon)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_font_size_override("font_size", 17)
	b.custom_minimum_size = Vector2(118, TAB_H)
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
	l.add_theme_font_size_override("font_size", font)
	parent.add_child(l)
	return l


func _pic(tex: Texture2D, side: float) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = tex
	pic.custom_minimum_size = Vector2(side, side)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


# ── 고르기 ────────────────────────────────────────────

## 이 탭의 물건 ([의뢰] 탭은 물건이 없음). 팔기는 하나라도 가진 것만
func entries() -> Array[Dictionary]:
	if tab == "deal":
		return []
	if tab == "buy":
		return _shop.buy_entries()
	var list: Array[Dictionary] = _shop.sell_entries().filter(func(e: Dictionary) -> bool: return int(e.have) > 0)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _place(a) < _place(b))
	return list


func _place(e: Dictionary) -> int:
	var at: int = _sell_order.find("%s %s" % [e.kind, e.id])
	return at if at >= 0 else 999


## 팔기 순서: 상인이 비싸게 사는 것 → 귀중품 → 남는 수가 많은 것 → 넘쳐 나는 것 → 10개가 안 되는 것
func _sort_sell() -> void:
	var rows: Array[Array] = []
	for e: Dictionary in _shop.sell_entries():
		var resource: bool = String(e.kind) == "resource"
		var rank: int = _shop.market.rank(String(e.id)) if resource else 1
		var group: int = 4 if not bool(e.enabled) else (3 if rank == 2 else (0 if rank == 0 else (1 if String(e.kind) == "valuable" else 2)))
		var spare: int = int(e.have) - int(ShopAdvice.keep(_t, String(e.id)).get("want", 0))
		rows.append([group, -spare, rows.size(), "%s %s" % [e.kind, e.id]])
	rows.sort()
	_sell_order.clear()
	for row in rows:
		_sell_order.append(String(row[3]))


## 탭을 열 때: 팔기 순서를 정하고, 살 (팔) 수 있는 첫 물건을 고름
func _open_tab() -> void:
	index = 0
	if tab == "sell":
		_sort_sell()
	if tab != "deal":
		var list: Array[Dictionary] = entries()
		index = maxi(list.find_custom(func(e: Dictionary) -> bool: return bool(e.enabled) if tab == "sell" else _shop.buy_block(e) == ""), 0)
	_greet()


func current() -> Dictionary:
	var list: Array[Dictionary] = entries()
	if list.is_empty():
		return {}
	index = clampi(index, 0, list.size() - 1)
	return list[index]


func pick(at: int) -> void:
	index = at
	_greet()
	refresh()
	_sounds.play("ui_click", -8.0)


## 옆으로 고르기 (끝에서 넘기면 처음으로)
func step(delta: int) -> void:
	var n: int = entries().size()
	if n > 0:
		pick(posmod(index + delta, n))


## 위아래 줄로 고르기 (끝 줄에서는 그대로)
func step_row(delta: int) -> void:
	var at: int = index + delta * _grid.columns
	if at >= 0 and at < entries().size():
		pick(at)


## 살 (팔) 묶음 수 바꾸기
func add_amount(delta: int) -> void:
	amount = clampi(amount + delta, 1, maxi(_most(current()), 1))
	_sounds.play("ui_click", -12.0)
	refresh()


func _most(e: Dictionary) -> int:
	if e.is_empty() or tab == "deal" or bool(e.get("confirm", false)):
		return 0
	return _shop.most_buy(e) if tab == "buy" else _shop.most_sell(e)


func set_tab(which: String) -> void:
	tab = which
	if not dark:
		last_tab = which
	_scroll.scroll_vertical = 0
	_open_tab()
	_sounds.play("ui_click", -6.0)
	refresh()


func _say(text: String, mood: String = "") -> void:
	bubble = text
	_bubble_lord = false
	_mood = mood


func _greet() -> void:
	var line: String = _greeting()
	_say(line, "_sorry" if line == LINES.empty else "")


## 탭을 열 때 상인 말: 의뢰는 그때 형편대로, 사기 · 팔기는 인사 (장날이면 장날 인사)
func _greeting() -> String:
	if tab == "buy" and _sold_all():
		return LINES.dark_sold_all if dark else LINES.sold_all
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


## 놓인 물건이 모두 품절인가
func _sold_all() -> bool:
	var list: Array[Dictionary] = _shop.buy_entries()
	return not list.is_empty() and list.all(func(e: Dictionary) -> bool: return int(e.left) <= 0)


# ── 사고팔기 ──────────────────────────────────────────

## Enter 단추: 의뢰 받기 · 넘기기 / 사기 (바로) / 팔기 (확인 창)
func act() -> void:
	if tab == "deal":
		var m: MarketLogic = _shop.market
		if m.on() and m.offered():
			_sounds.play("ui_confirm", -4.0)
			_deal_done(m.accept(), LINES.deal, "_happy")
		elif m.on() and m.deliver_block() == "":
			_deliver_deal()
		return
	var e: Dictionary = current()
	if e.is_empty():
		return
	if tab == "buy":
		var block: String = _shop.buy_block(e)
		if block != "":
			_say(LINES.poor if int(e.left) > 0 and _t.gold < _shop.price_of(e) else block + ".", "" if dark else "_sorry")
			_sounds.play("ui_cancel", -4.0)
			refresh()
			return
		if bool(e.get("confirm", false)):  # 사람 · 노예 (어둠의 상인, C-071 확인 창)
			var who: String = _shop.entry_name(e)
			ConfirmBox.ask("%s%s 사시겠습니까?" % [who, ConfirmBox.obj(who)], ["금화 %d%s" % [_shop.price_of(e), " · 피 %d" % int(e.blood) if int(e.get("blood", 0)) > 0 else ""], "의심 +%d" % _t.rules.dark_people_suspicion if String(e.kind) != "contract" else ""], func() -> void: buy_now(e))
			return
		buy_now(e, amount)
		return
	if not bool(e.enabled):
		_say("%d개부터 받습니다." % int(e.amount), "_sorry")
		_sounds.play("ui_cancel", -4.0)
		refresh()
		return
	var n: int = amount
	var what: String = _sell_words(e, n)
	ConfirmBox.ask("%s%s 금화 %d에 파시겠습니까?" % [what, ConfirmBox.obj(what), _shop.sell_total(e, n)], [_keep_note(e, n)], func() -> void:
		sell_now(String(e.kind), String(e.id), n))


## 「나무 30개」 · 「녹슨 금반지」 · 「녹슨 금반지 2개」
func _sell_words(e: Dictionary, n: int) -> String:
	if String(e.kind) == "resource":
		return "%s %d개" % [Goods.title(String(e.id)), int(e.amount) * n]
	return _shop.sell_name(e) + (" %d개" % n if n > 1 else "")


## 팔면 드는 수보다 적게 남을 때 한 줄 (막지는 않음)
func _keep_note(e: Dictionary, n: int) -> String:
	var need: Dictionary = ShopAdvice.keep(_t, String(e.id))
	if need.is_empty() or int(e.have) - int(e.amount) * n >= int(need.want):
		return ""
	return "팔면 모자랍니다: %s에 %d개" % [need.why, int(need.want)]


## 사기 (확인 창 [예] 다음 · 테스트도 씀). n묶음이면 한 번씩 n번
func buy_now(e: Dictionary, n: int = 1) -> void:
	var gold: int = _t.gold
	var useful: bool = _useful(e)
	for i in n:
		if _shop.buy_block(e) != "":
			break
		_shop.buy(e)
	if _t.gold == gold:
		refresh()
		return
	_say(String(LINES.sold_all if not dark else LINES.dark_sold_all) if _sold_all() else String(LINES.dark_bought if dark else (LINES.useful if useful else LINES.bought)), "_happy")
	_sounds.play("coin")
	_pay_fx(true)
	traded.emit()
	refresh()


## 지금 쓸모가 있나: 모자라던 재료 · 누군가 더 세지는 무기
func _useful(e: Dictionary) -> bool:
	if String(e.kind) in ["item", "bundle"]:
		return not ShopAdvice.short_of(_t, String(e.id)).is_empty()
	return _gain(e) > 0


## 이 무기로 가장 많이 세지는 사람의 오르는 공격 (없으면 0)
func _gain(e: Dictionary) -> int:
	var who: Array[Dictionary] = ShopAdvice.wielders(_run, e)
	return int(who[0].next) - int(who[0].now) if not who.is_empty() else 0


## 확인 창 [예] 다음 (테스트도 씀)
func sell_now(kind: String, id: String, n: int = 1) -> void:
	_pay_fx(false)
	for i in n:
		_shop.sell(kind, id)
	_say(LINES.sold, "_happy")
	_sounds.play("coin")
	traded.emit()
	refresh()


## 손맛: 살 때 = 동전이 주머니에서 계산대로, 물건은 선반에서 톡 튀어 계산대로. 팔 때 = 거꾸로
func _pay_fx(buying: bool) -> void:
	var purse: Vector2 = _gold.get_global_rect().get_center()
	var desk: Vector2 = _icon.get_global_rect().get_center()
	for i in 5:
		_fly(PixelArt.icon("gold"), purse if buying else desk, desk if buying else purse, 24.0, i * 0.05)
	if index < _cards.size() and tab != "deal":
		var card: ShopGoodsCard = _cards[index]
		card.hop(18.0)
		var box: Rect2 = card.icon_box()
		if buying and not card.info.is_empty():
			_fly(card.info.icon, card.global_position + box.get_center(), desk, box.size.x, 0.0)
	var tween := create_tween()
	tween.tween_method(_hop_face, 0.0, 8.0, 0.1)
	tween.tween_method(_hop_face, 8.0, 0.0, 0.18).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _hop_face(value: float) -> void:
	_face_hop = value
	_booth.queue_redraw()


## 그림 하나가 포물선으로 날아가 사라짐 (눌림을 안 막음)
func _fly(tex: Texture2D, from: Vector2, to: Vector2, side: float, wait: float) -> void:
	var pic := _pic(tex, side)
	pic.size = Vector2(side, side)
	pic.visible = false
	add_child(pic)
	var tween := pic.create_tween()
	tween.tween_interval(maxf(wait, 0.001))
	tween.tween_callback(pic.show)
	tween.tween_method(func(k: float) -> void:
		pic.global_position = from.lerp(to, k) - Vector2(side, side) * 0.5 - Vector2(0, sin(k * PI) * 46.0), 0.0, 1.0, 0.34)
	tween.tween_callback(pic.queue_free)


func close() -> void:
	closed.emit()
	queue_free()


func _deliver_deal() -> void:
	var was: bool = _shop.market.regular
	var lines: Array[String] = _shop.market.deliver()
	if lines.is_empty():
		refresh()
		return
	_sounds.play("coin")
	_pay_fx(false)
	for line in lines.slice(1):
		said.emit(line)
	_deal_done(lines[0], LINES.regular if _shop.market.regular and not was else LINES.delivered, "_happy")


func _deal_done(line: String, words: String, mood: String) -> void:
	if line != "":
		said.emit(line)
	_say(words, mood)
	traded.emit()
	refresh()


# ── 다시 그리기 ───────────────────────────────────────

func refresh() -> void:
	if _name == null or _gold == null:
		return
	var list: Array[Dictionary] = entries()
	var e: Dictionary = current()
	var key: String = "%s %s %s" % [tab, e.get("kind", ""), e.get("id", "")]
	if key != _picked_key:
		_picked_key = key
		amount = 1
	amount = clampi(amount, 1, maxi(_most(e), 1))
	_look = ShopLook.of(tab, dark, bright)
	_refresh_tabs()
	_refresh_market()
	_show_gold()
	if tab == "sell" and String(e.get("id", "")) == "silver_shard":
		bubble = LINES.silver
		_bubble_lord = true
	_booth.queue_redraw()
	_shelf.add_theme_stylebox_override("panel", MoonTheme.box(_look.frame, ShopLook.EDGE if not dark else Color("7a5aa8"), 3, 0.0))
	_board.visible = tab == "deal"
	_scroll.visible = tab != "deal"
	_fill_shelf(list)
	if tab == "deal":
		_board.show_order(_shop)
		_deal_counter()
	else:
		_goods_counter(e)


func _refresh_tabs() -> void:
	for row: Array in [[_deal_tab, "deal", CozyTheme.LILAC], [_buy_tab, "buy", CozyTheme.PEACH], [_sell_tab, "sell", CozyTheme.MINT]]:
		var b: Button = row[0]
		var color: Color = row[2]
		var on: bool = tab == String(row[1])
		b.button_pressed = on
		if not bright:
			MoonTheme.style_button(b, 6.0)
			continue
		CozyTheme.style_button(b, color if on else color.lerp(Color("b98e62"), 0.45), 6.0)
		for state: String in ["pressed", "hover_pressed"]:  # 고른 탭도 제 색 그대로, 테두리만 진하게
			b.add_theme_stylebox_override(state, CozyTheme.tile(color, CozyTheme.WOOD, 6.0))
	_hint.text = String(HINTS["dark" if dark else tab])


## 금화 숫자가 새 값까지 주르륵
func _show_gold() -> void:
	if _shown_gold == _t.gold:
		return
	if _gold_tween != null:
		_gold_tween.kill()
	if _shown_gold < 0:
		_set_gold(_t.gold)
		return
	_gold.modulate = Color(1.0, 1.0, 1.0) * 1.35 if _t.gold > _shown_gold else Color(1.0, 0.6, 0.5)
	_gold_tween = create_tween()
	_gold_tween.tween_method(_set_gold, _shown_gold, _t.gold, 0.45)
	_gold_tween.parallel().tween_property(_gold, "modulate", Color.WHITE, 0.6)


func _set_gold(value: int) -> void:
	_shown_gold = value
	_gold.text = str(value)


## 선반: 수에 맞춰 칸 크기를 정함 (6개까지 3×2 · 8개까지 4×2 · 12개까지 4×3 · 15개까지 5×3 · 그 위 사기 6×3, 팔기 5칸씩. 세 줄이 넘으면 휠). 남는 칸은 빈 선반
func _fill_shelf(list: Array[Dictionary]) -> void:
	var n: int = list.size()
	var cols: int = 3 if n <= 6 else (4 if n <= 12 else (5 if n <= 15 or tab == "sell" else 6))
	var rows: int = 2 if n <= 8 else 3
	var top: float = 36.0 if _band.visible else 8.0
	_scroll.position = Vector2(8, top)
	_scroll.size = Vector2(_shelf.size.x - 16.0, _shelf.size.y - top - 8.0)
	var total: int = maxi(ceili(n / float(cols)), rows) * cols if tab != "deal" else 0
	var key: String = "%s %d %d %.0f" % [tab, cols, total, top]
	if key != _shelf_key:
		_shelf_key = key
		for card in _cards:
			_grid.remove_child(card)
			card.queue_free()
		_cards.clear()
		_grid.columns = cols
		var room: float = _scroll.size.x - (10.0 if total > cols * rows else 0.0)
		for i in total:
			var card := ShopGoodsCard.new()
			card.name = "Goods%d" % i
			card.custom_minimum_size = Vector2(floorf(room / cols), floorf(_scroll.size.y / rows))
			card.picked.connect(pick.bind(i))
			card.used.connect(func() -> void:
				index = i
				refresh()
				act())
			_grid.add_child(card)
			_cards.append(card)
	_notice.visible = tab != "deal" and (n == 0 or (tab == "buy" and _sold_all()))
	_notice_text.text = "팔 물건이 없습니다\n자원 10개를 모으면 여기 놓입니다" if tab == "sell" else ("마차가 텅 비었습니다" if dark else "오늘 물건은 다 팔렸습니다\n내일 아침 6시에 새로 들어옵니다")
	_notice.reset_size()
	_notice.position = ((_shelf.size - _notice.size) * 0.5).round()
	var props: Array[Texture2D] = [PixelArt.texture("shop", "prop_barrel"), PixelArt.texture("shop", "prop_crate")]
	for i in _cards.size():
		_cards[i].board = _next_goods() if i == n and tab == "buy" and not _notice.visible else PackedStringArray()
		_cards[i].prop = props[i % 2] if i >= n else null
		_cards[i].show_goods(_card_info(list[i]) if i < n else {}, _look, i == index and i < n)
	if index < _cards.size():
		_scroll.ensure_control_visible.call_deferred(_cards[index])


## 첫 빈 칸의 칠판: 물건이 언제 바뀌나 · 다음 장날
func _next_goods() -> PackedStringArray:
	if dark:
		return ["오늘 밤만", "새벽이면 떠남"]
	var lines: PackedStringArray = ["새 물건은", "내일 아침"]
	var fair: int = ShopAdvice.next_fair(_t)
	if fair > 0:
		lines.append("장날은 %d일" % fair)
	return lines


## 선반 한 칸에 적을 것
func _card_info(e: Dictionary) -> Dictionary:
	var mark: Array = _mark_of(e)
	var info: Dictionary = {"name": _short_name(e), "icon": goods_icon(e), "special": bool(e.get("festival", false)), "mark": mark[0], "mark_color": mark[1]}
	if tab == "buy":
		var price: int = _shop.price_of(e)
		info.merge({"price": price, "old": int(e.price) if price < int(e.price) else 0, "blood": int(e.get("blood", 0)), "poor": _t.gold < price, "thirsty": _t.blood < int(e.get("blood", 0)),
			"sold_out": int(e.left) <= 0, "count": "%d개" % int(e.left) if int(e.left) > 0 and int(e.count) > 1 else ""})
		var gain: int = _gain(e)
		if gain > 0 and int(e.left) > 0:  # 지금 쥔 것보다 센 무기
			info.merge({"count": "공격 ▲%d" % gain if _grid.columns <= 4 else "▲%d" % gain, "count_color": Color("2f7d4a")}, true)
	else:
		info.merge({"price": int(e.price), "count": "%d개 있음" % int(e.have) if _grid.columns <= 4 else "%d개" % int(e.have), "off": not bool(e.enabled), "note": "" if bool(e.enabled) else "%d개부터" % int(e.amount)})
	return info


## 이름에서 괄호 안을 뺀 것 (「노예 한스 (인간 · 벌목 ★★)」 → 「노예 한스」)
func _short_name(e: Dictionary) -> String:
	return _shop.entry_name(e).get_slice(" (", 0) if tab == "buy" else _shop.sell_name(e)


## 눈에 띄는 딱지 [글, 색]
func _mark_of(e: Dictionary) -> Array:
	if tab == "sell":
		if String(e.kind) == "valuable":
			return ["귀중품", ShopLook.GOLD]
		var m: float = _shop.market.mult_of(String(e.id)) if String(e.kind) == "resource" else 1.0
		if String(e.kind) == "resource" and _shop.market.bulk(String(e.id)):
			return ["▼ " + MarketLogic.mult_text(m * _t.rules.market_bulk_mult), Color("6e5a50")]
		if m > 1.0:
			return ["▲ " + MarketLogic.mult_text(m), ShopLook.RED]
		return ["▼ " + MarketLogic.mult_text(m), Color("6e5a50")] if m < 1.0 else ["", Color.WHITE]
	var grade: int = clampi(int(e.get("grade", 0)), 0, 4)
	match String(e.kind):
		"deal":
			return ["특별한 거래", Color("8257c2")]
		"slave":
			return [_shop.entry_name(e).get_slice(" (", 1).trim_suffix(")"), Color("6a4a8a")]
		"person":
			return ["관리인", Color("6a4a8a")]
		"contract":
			return ["명인", ShopLook.GOLD]
		"gear":
			if grade >= BattleTypes.Grade.UNCOMMON:
				return [("장날 · " if bool(e.festival) else "") + ShopLook.GRADES[grade], ShopLook.GRADE_MARKS[grade]]
			return ["장날", ShopLook.GOLD] if bool(e.festival) else ["장비" if dark else ("오늘의 무기" if _grid.columns <= 4 else "무기"), Color("2f6fb3")]
	if String(e.kind) in ["item", "bundle"]:  # 지금 모자란 재료
		var lack: Dictionary = ShopAdvice.short_of(_t, String(e.id))
		if not lack.is_empty():
			return ["%d개 모자람" % int(lack.short), ShopLook.RED]
	return ["장날", ShopLook.GOLD] if bool(e.festival) else ["", Color.WHITE]


# ── 계산대 ────────────────────────────────────────────

func _goods_counter(e: Dictionary) -> void:
	for child in _bars.get_children():
		child.queue_free()
	_stamps.visible = false
	_decline.visible = false
	_abandon.visible = false
	_price_name.get_parent_control().visible = not e.is_empty()
	_icon.texture = goods_icon(e) if not e.is_empty() else PixelArt.icon("clear")
	_look.style_button(_action, CozyTheme.MINT, 6.0, true)
	_action.text = "사기 (Enter)" if tab == "buy" else "팔기 (Enter)"
	_warn.text = ""
	_effect.text = ""
	_desc.text = ""
	_after.text = ""
	_left.text = ""
	_many.visible = _most(e) > 1
	if e.is_empty():
		_name.text = "팔 물건이 없습니다" if tab == "sell" else "오늘 물건이 없습니다"
		_action.disabled = true
		_warn.visible = false
		return
	_wrap(_name, _shop.entry_name(e) if tab == "buy" else _sell_words(e, 1), SIDE_W - 130.0)
	var festival: bool = bool(e.get("festival", false))
	_name.add_theme_color_override("font_color", _look.gold_ink if festival else _look.ink)
	_wrap(_effect, _effect_text(e))
	_wrap(_desc, _desc_text(e))
	_desc.add_theme_color_override("font_color", _look.ink2)
	_desc.visible = _desc.text != ""
	_effect.visible = _effect.text != ""
	(_many.get_node("ManyCount") as Label).text = str(amount)
	(_many.get_node("ManyName") as Label).text = "몇 개" if tab == "buy" or String(e.kind) != "resource" else "%d개씩" % int(e.amount)
	(_many.get_node("ShopLess") as Button).disabled = amount <= 1
	(_many.get_node("ShopMore") as Button).disabled = amount >= _most(e)
	(_many.get_node("ShopMax") as Button).disabled = amount >= _most(e)
	if tab == "buy":
		_goods_to_buy(e)
	else:
		var total: int = _shop.sell_total(e, amount)
		_left.text = "지금 가진 수 %d" % int(e.have)
		_price_name.text = "받는 금화"
		_price.text = "금화 %d" % total
		_price.add_theme_color_override("font_color", _look.good)
		var why: PackedStringArray = PackedStringArray(e.get("reasons", []))
		if not why.is_empty():
			_desc.visible = true
			_wrap(_desc, " · ".join(why))
		var keep_note: String = _keep_note(e, amount)
		if keep_note != "":  # 팔면 드는 수보다 적게 남음
			_desc.visible = true
			_wrap(_desc, (_desc.text + "\n" if _desc.text != "" else "") + keep_note)
			_desc.add_theme_color_override("font_color", _look.gold_ink)
		_warn.text = "" if bool(e.enabled) else "%d개부터 팔 수 있습니다" % int(e.amount)
		_after.text = "팔고 나면  %d → %d" % [_t.gold, _t.gold + total] if bool(e.enabled) else ""
		_action.disabled = not bool(e.enabled)
	_after.visible = _after.text != ""
	_warn.visible = _warn.text != ""


func _goods_to_buy(e: Dictionary) -> void:
	var price: int = _shop.price_of(e) * amount
	var blood: int = int(e.get("blood", 0))
	var block: String = _shop.buy_block(e)
	_left.text = "가게에 남은 수 %d" % int(e.left)
	if String(e.kind) in ["item", "bundle"]:
		_left.text += "\n지금 가진 수 %d" % _shop.have_of(String(e.id))
	_price_name.text = "값"
	_price.text = "금화 %d%s" % [price, " · 피 %d" % blood if blood > 0 else ""]
	_price.add_theme_color_override("font_color", _look.bad if _t.gold < price else _look.gold_ink)
	var why: Array[String] = _shop.price_reasons()
	if not why.is_empty():
		_price_name.text = "값 (%s)" % " · ".join(why)
	if block == "":
		_after.text = "사고 나면  %d → %d" % [_t.gold, _t.gold - price]
	_warn.text = "오늘은 다 팔렸습니다" if int(e.left) <= 0 else block
	_action.disabled = block != ""
	if String(e.kind) == "gear":
		_who_row(e)
	elif String(e.kind) in ["item", "bundle"]:
		var lack: Dictionary = ShopAdvice.short_of(_t, String(e.id))
		if not lack.is_empty():
			_desc.visible = true
			_wrap(_desc, "%s에 %d개 모자랍니다" % [lack.why, int(lack.short)])
			_desc.add_theme_color_override("font_color", _look.bad)


## 계산대 글: 낱말 단위로 줄을 바꿔 넣음
func _wrap(label: Label, text: String, width: float = SIDE_W - 42.0) -> void:
	label.text = ShopLook.wrap_words(label.get_theme_font("font"), text, width, label.get_theme_font_size("font_size"))


## [의뢰] 탭의 계산대: 마치면 받는 금화 · 단골 도장 · 받기 / 넘기기 · 거절 / 포기
func _deal_counter() -> void:
	var m: MarketLogic = _shop.market
	var live: bool = m.on() and not m.contract.is_empty()
	for child in _bars.get_children():
		child.queue_free()
	_icon.texture = goods_icon({"kind": "resource", "id": String(m.contract.item)}) if live else PixelArt.icon("orders")
	_name.text = ("%s %d개" % [Goods.title(String(m.contract.item)), int(m.contract.qty)]) if live else "상인의 의뢰"
	_name.add_theme_color_override("font_color", _look.ink)
	_left.text = ("받은 의뢰" if m.accepted() else "새 의뢰") if live else "지금은 없음"
	_effect.visible = true
	_desc.visible = true
	_wrap(_effect, ("다 모으면 한 번에 넘깁니다." if m.accepted() else "받아 두고 기한 안에 모아 오면 됩니다.") if live else "다음 의뢰를 기다려 주세요.")
	_wrap(_desc, "%d번 이어서 지키면 단골: 무기가 하나 더 놓이고 보상이 늘어납니다." % _t.rules.regular_streak if not m.regular else "단골: 무기가 하나 더 놓이고 보상이 더 많습니다.")
	_many.visible = false
	_stamps.visible = m.on()
	_streak.text = "◆ 단골" if m.regular else "단골까지 %d / %d" % [m.streak, _t.rules.regular_streak]
	_streak.add_theme_color_override("font_color", _look.gold_ink if m.regular else _look.ink2)
	for child in _stamps.get_children():
		if child != _streak:
			child.queue_free()
	for i in _t.rules.regular_streak:
		_stamps.add_child(CozyTheme.mark_rect("crown", CozyTheme.ROSE if m.regular or i < m.streak else CozyTheme.FADED))
	_price_name.get_parent_control().visible = live
	_price_name.text = "마치면 받는 금화"
	_price.text = "금화 %d" % int(m.contract.get("reward", 0))
	_price.add_theme_color_override("font_color", _look.good)
	_after.visible = false
	_warn.text = m.deliver_block() if m.on() and m.accepted() else ""
	_warn.visible = _warn.text != ""
	_decline.visible = live and m.offered()
	_abandon.visible = live and m.accepted()
	_look.style_button(_action, CozyTheme.MINT, 6.0, true)
	_action.text = "넘기기 (Enter)" if live and m.accepted() else "받기 (Enter)"
	_action.disabled = not live or (m.accepted() and m.deliver_block() != "")


func _refresh_market() -> void:
	var m: MarketLogic = _shop.market
	_band.visible = tab == "sell" and m.on()
	_deal_tab.text = "의뢰 •" if m.on() and (m.offered() or m.deliver_block() == "") else "의뢰"  # 제안이 왔거나 지금 넘길 수 있음
	if not m.on():
		return
	var names: PackedStringArray = []
	for w: Dictionary in m.wanted_now():
		var one: String = "%s %s" % [Goods.title(w.id), MarketLogic.mult_text(w.mult)]
		names.append("[color=#%s]%s[/color]" % [ShopLook.GOLD.to_html(false), one] if w.fair else one)
	_band.text = "상인이 찾는 것: %s  │  넘쳐 나는 것: %s %s  │  %s" % [" · ".join(names), Goods.title(m.glut.id), MarketLogic.mult_text(m.glut.mult),
		"%d일 남음" % m.days_left() if m.days_left() > 0 else "오늘까지"]


func _effect_text(e: Dictionary) -> String:
	match String(e.kind):
		"deal":
			return _shop.deal_effect(String(e.id))
		"slave":
			return "사면 바로 영지민이 됩니다. 처음엔 겁에 질려 있습니다."
		"contract":
			return "뛰어난 관리인이 새벽에 성으로 옵니다."
		"person":
			return "새벽에 성으로 옵니다. " + ("%s 일을 잘합니다." % TerritoryLogic.building_data(String(e.fit)).display_name if String(e.get("fit", "")) != "" else "건물 하나를 맡아 돌봅니다.")
		"gear":
			var option: String = (load("res://data/equipment/%s.tres" % e.id) as EquipmentData).option
			return String(RunState.TRINKET_TEXT.get(option, option)) if option != "" else "동료에게 쥐여 줄 무기입니다."
	var path: String = "res://data/items/%s.tres" % e.id
	if ResourceLoader.exists(path):
		var item: ItemData = load(path)
		if item.heal > 0:
			return "동료 한 명의 HP를 %d 채웁니다." % item.heal
		if item.kind == ItemData.Kind.VALUABLE:
			return "쓸 데는 없지만 상인이 비싸게 사 갑니다."
		if not USES.has(String(e.id)):
			return item.description.get_slice(" (", 0)
	return String(USES.get(String(e.id), ""))


func _desc_text(e: Dictionary) -> String:
	match String(e.kind):
		"deal":
			return "%s\n다음에는 금화 %d" % [String(ShopLogic.DEAL_TEXT[String(e.id)][2]), _shop.deal_next_price(String(e.id))]
		"gear":
			return "산 장비는 가방으로 갑니다."
		"item":
			return "밤 사냥에 챙겨 갑니다." if int((load("res://data/items/%s.tres" % e.id) as ItemData).heal) > 0 else ""
		"slave", "person":
			return "사람을 사면 의심이 %d 오릅니다." % _t.rules.dark_people_suspicion
	return ""


## 무기: 쥘 수 있는 사람의 얼굴과 공격이 얼마나 달라지나 (「하겐 3 → 6 ▲」). 많이 세지는 세 사람까지
func _who_row(e: Dictionary) -> void:
	var who: Array[Dictionary] = ShopAdvice.wielders(_run, e)
	if (load("res://data/equipment/%s.tres" % e.id) as EquipmentData).slot != EquipmentData.Slot.WEAPON:
		return
	if who.is_empty():
		_effect.text = "지금은 쥘 수 있는 동료가 없습니다."
		return
	_effect.visible = false  # 아래 줄이 곧 쓰임새
	_desc.visible = who.size() < 3
	for w: Dictionary in who.slice(0, 3):
		var line := DayKit.row(6)
		line.name = "Who_%s" % w.id
		_bars.add_child(line)
		var tex: Texture2D = ShopAdvice.face(_run, String(w.id))
		var pic := DayKit.picture(tex, 30.0)
		pic.texture_filter = PortraitArt.filter_for(tex)
		line.add_child(pic)
		var name_label := _label(line, "Name", 15)
		name_label.text = String(w.name)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		var gain: int = int(w.next) - int(w.now)
		var change := _label(line, "Change", 15)
		change.text = "공격 %d → %d %s" % [int(w.now), int(w.next), "▲" if gain > 0 else ("▼" if gain < 0 else "＝")]
		change.add_theme_color_override("font_color", _look.good if gain > 0 else (_look.bad if gain < 0 else _look.ink2))


## 물건 그림 (16×16): 상점에 놓는 그림이 따로 있으면 그것 (무기 · 자원 · 마법 재료), 장신구는 전리품 카드와 같은 그림, 나머지는 창고와 같은 아이콘
static func goods_icon(e: Dictionary) -> Texture2D:
	var id: String = String(e.id)
	match String(e.kind):
		"deal":
			return PixelArt.icon(String({"deal_blood": "blood", "deal_hired": "companion", "deal_flag": "orders"}.get(id, "gold")))
		"gear":
			var tex: Texture2D = PixelArt.texture("shop", id)
			return tex if tex != null else PixelArt.icon(String(SpoilCard.TRINKET_ICONS.get(id, "accessory")))
		"slave", "person":
			return PixelArt.icon("servants")
		"contract":
			return PixelArt.icon("orders")
	var own: Texture2D = PixelArt.texture("shop", id)
	return own if own != null else BuildingPanel.res_icon(id)


# ── 키 ────────────────────────────────────────────────

func _input(event: InputEvent) -> void:
	var view: Viewport = get_viewport()  # 닫으면서 트리에서 빠지면 나중에는 null
	if ConfirmBox.is_open():
		return
	if event.is_action_pressed("ui_left", true):
		step(-1)
	elif event.is_action_pressed("ui_right", true):
		step(1)
	elif event.is_action_pressed("ui_up", true):
		step_row(-1)
	elif event.is_action_pressed("ui_down", true):
		step_row(1)
	elif event.is_action_pressed("ui_page_up", true):
		add_amount(1)
	elif event.is_action_pressed("ui_page_down", true):
		add_amount(-1)
	elif event.is_echo():
		return
	elif event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("shop_tab") and not dark:
		_next_tab()
	elif event.is_action_pressed("ui_accept"):
		act()
	else:
		return
	view.set_input_as_handled()


## 다음 탭 (지금 막에서 안 보이는 의뢰 탭은 건너뜀)
func _next_tab() -> void:
	var at: int = TABS.find(tab)
	for i in TABS.size():
		at = (at + 1) % TABS.size()
		if TABS[at] != "deal" or _deal_tab.visible:
			break
	set_tab(TABS[at])


# ── 상인 ──────────────────────────────────────────────

func _draw_booth() -> void:
	var s: Vector2 = _booth.size
	var mid: float = 88.0
	var wall: Texture2D = PixelArt.texture("shop", "cart_wall" if dark else "wall")
	if wall != null:
		var ws: Vector2 = wall.get_size() * 3.0
		_booth.draw_texture_rect(wall, Rect2(Vector2(mid - ws.x * 0.5, s.y - ws.y + 40.0), ws), false)
	_booth.draw_rect(Rect2(Vector2.ZERO, s), Color(0.1, 0.02, 0.15, 0.35) if dark else Color(0.35, 0.16, 0.05, 0.22))
	var face: Texture2D = Portraits.texture(("cart" if dark else "merchant") + ("" if dark and _mood == "_sorry" else _mood))
	if face != null:
		_booth.draw_texture_rect(face, Rect2(Vector2(mid - FACE.x * 0.5, s.y - FACE.y + 14.0 - _face_hop), FACE), false)
	_draw_bubble(s)


## 말풍선: 상인 오른쪽 (꼬리는 상인 쪽). 미라벨의 말 (은 조각)은 붉은 상자
func _draw_bubble(s: Vector2) -> void:
	if bubble == "":
		return
	var font: Font = ThemeDB.fallback_font
	var left: float = 178.0
	var width: float = s.x - left - 4.0
	var words: String = ("미라벨: " if _bubble_lord else "") + bubble
	var fs: int = 15 if font.get_multiline_string_size(ShopLook.wrap_words(font, words, width - 20.0, 15), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).y < s.y - 40.0 else 13
	words = ShopLook.wrap_words(font, words, width - 20.0, fs)
	var text: Vector2 = font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var r := Rect2(left, maxf(roundf((s.y - text.y) * 0.5) - 6.0, 10.0), width, text.y + 16.0)
	var fill: Color = Color("8e2238") if _bubble_lord else Color("fff8e6")
	_booth.draw_rect(r.grow_individual(4, 0, 4, 0), ShopLook.EDGE)  # 도트 모서리 상자
	_booth.draw_rect(r.grow_individual(0, 4, 0, 4), ShopLook.EDGE)
	_booth.draw_rect(r, fill)
	if not _bubble_lord:
		for i in 3:  # 꼬리 (계단 모양, 왼쪽)
			_booth.draw_rect(Rect2(r.position.x - 5.0 - i * 5.0, r.get_center().y - 9.0 + i * 3.0, 9, 18.0 - i * 6.0), ShopLook.EDGE)
		for i in 2:
			_booth.draw_rect(Rect2(r.position.x - 4.0 - i * 5.0, r.get_center().y - 5.0 + i * 2.0, 6, 10.0 - i * 5.0), fill)
	_booth.draw_multiline_string(font, r.position + Vector2(10, 8.0 + font.get_ascent(fs)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, -1, Color.WHITE if _bubble_lord else Color("553427"))
