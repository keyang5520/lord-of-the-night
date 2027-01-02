class_name ShopOrderBoard
extends Control
## 상점 [의뢰] 탭의 코르크 판 (merchant.md 5장): 상인의 납품 계약이 핀으로 꽂힌 주문서 한 장. 무엇을 몇 개 · 언제까지 · 보상 · 모은 수 막대. 단추는 계산대 쪽 (ShopScreen)
## 계산은 MarketLogic

const PAPER_SIZE: Vector2 = Vector2(430, 366)

var _paper: PanelContainer
var _title: Label
var _order: VBoxContainer
var _icon: TextureRect
var _item: Label
var _due: Label
var _reward: Label
var _have: HBoxContainer
var _text: Label
var _look: ShopLook


func _ready() -> void:
	name = "ShopDealBox"
	_look = ShopLook.of("deal", false, true)
	_paper = PanelContainer.new()
	_paper.name = "OrderPaper"
	_paper.theme = CozyTheme.theme()
	_paper.add_theme_stylebox_override("panel", CozyTheme.tile(Color("fff9e8"), Color("c9a070"), 24.0))
	_paper.position = ((size - PAPER_SIZE) * 0.5).round() + Vector2(0, 6)
	_paper.size = PAPER_SIZE
	add_child(_paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_paper.add_child(box)
	_title = _label(box, "ContractTitle", 24)
	GameTheme.title(_title, 24)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(HSeparator.new())
	_text = _label(box, "ContractText", 16)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.custom_minimum_size = Vector2(PAPER_SIZE.x - 50.0, 200)
	_order = VBoxContainer.new()
	_order.add_theme_constant_override("separation", 12)
	box.add_child(_order)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 18)
	_order.add_child(head)
	_icon = TextureRect.new()
	_icon.custom_minimum_size = Vector2(96, 96)
	_icon.stretch_mode = TextureRect.STRETCH_SCALE
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(_icon)
	_item = _label(head, "ContractItem", 24)
	GameTheme.title(_item, 36)
	_due = _row("언제까지", "ContractDue")
	_reward = _row("보상", "ContractReward", PixelArt.icon("gold"))
	_reward.add_theme_color_override("font_color", CozyTheme.WARN)
	GameTheme.title(_reward, 24)
	_have = HBoxContainer.new()
	_have.name = "ContractHave"
	_have.add_theme_constant_override("separation", 12)
	_order.add_child(_have)
	var count := _label(_have, "Count", 16)
	count.custom_minimum_size = Vector2(150, 0)
	var bar := ProgressBar.new()
	bar.name = "Bar"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 20)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_have.add_child(bar)
	var pins := Control.new()  # 핀은 종이 위에
	pins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pins.draw.connect(func() -> void:
		for x: float in [24.0, PAPER_SIZE.x - 24.0]:
			var at: Vector2 = _paper.position + Vector2(x, 12)
			pins.draw_rect(Rect2(at + Vector2(-5, 3), Vector2(14, 10)), Color(0, 0, 0, 0.22))
			pins.draw_circle(at, 8.0, ShopLook.EDGE)
			pins.draw_circle(at, 6.0, ShopLook.RED)
			pins.draw_rect(Rect2(at + Vector2(-3, -4), Vector2(3, 3)), Color(1, 1, 1, 0.7)))
	add_child(pins)


func _label(parent: Control, node_name: String, font: int) -> Label:
	var l := Label.new()
	l.name = node_name
	l.add_theme_font_size_override("font_size", font)
	parent.add_child(l)
	return l


## 「언제까지   모레 밤 10시」 한 줄
func _row(what: String, node_name: String, icon: Texture2D = null) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_order.add_child(row)
	var left := _label(row, node_name + "Name", 16)
	left.text = what
	left.add_theme_color_override("font_color", CozyTheme.INK2)
	left.custom_minimum_size = Vector2(150, 0)
	if icon != null:
		var pic := TextureRect.new()
		pic.texture = icon
		pic.custom_minimum_size = Vector2(32, 32)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		row.add_child(pic)
	return _label(row, node_name, 18)


func show_order(shop: ShopLogic) -> void:
	var m: MarketLogic = shop.market
	var live: bool = m.on() and not m.contract.is_empty()
	_title.text = "받은 의뢰" if live and m.accepted() else "상인의 의뢰"
	_order.visible = live
	_text.visible = not live
	if live:
		var id: String = String(m.contract.item)
		var need: int = int(m.contract.qty)
		var have: int = shop.have_of(id)
		_icon.texture = ShopScreen.goods_icon({"kind": "resource", "id": id})
		_item.text = "%s %d개" % [Goods.title(id), need]
		var days: int = m.contract_days_left()
		_due.text = ("오늘" if days == 0 else ("내일" if days == 1 else ("모레" if days == 2 else "%d일 뒤" % days))) + " 밤 10시까지"
		_reward.text = "%d" % int(m.contract.reward)
		(_have.get_node("Count") as Label).text = "모은 수  %d / %d" % [have, need]
		var bar: ProgressBar = _have.get_node("Bar")
		bar.max_value = need
		bar.value = mini(have, need)
		CozyTheme.style_bar(bar, CozyTheme.LEAF if have >= need else CozyTheme.HONEY)
	elif not m.on():
		_text.text = "상인이 내일 아침부터 의뢰를 가져옵니다."
	elif m.makeable().is_empty():
		_text.text = "상인은 만든 물건만 맡깁니다.\n제재소 · 벽돌 가마 · 제련소 · 방앗간 · 빵집 가운데 하나를 지으면 다음 의뢰부터 옵니다."
	else:
		_text.text = "이번 의뢰는 없습니다.\n상인이 %d일 뒤 새로 가져옵니다." % (m.days_left() + 1)
	_paper.set_deferred("size", PAPER_SIZE)  # 보이는 줄이 바뀌어도 종이 크기는 그대로


## 코르크 판: 점점이 · 뒤에 겹친 다른 쪽지들
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _look.back)
	for i in 260:
		var at := Vector2(float((i * 7919) % int(size.x)), float((i * 4421) % int(size.y)))
		draw_rect(Rect2(at, Vector2(4, 4)), Color(_look.shade, 0.55) if i % 3 != 0 else Color(1.0, 0.85, 0.6, 0.35))
	draw_rect(Rect2(0, 0, size.x, 8), _look.shade)
	for note: Array in [[Vector2(70, 120), 0.09, Color("f6dcae")], [Vector2(74, 330), -0.07, Color("ffe9e0")], [Vector2(size.x - 70, 140), -0.1, Color("e6eed8")], [Vector2(size.x - 66, 340), 0.08, Color("f6dcae")]]:
		draw_set_transform(note[0], note[1])
		draw_rect(Rect2(-47, -60, 100, 128), Color(0, 0, 0, 0.18))
		draw_rect(Rect2(-50, -64, 100, 128), note[2])
		for k in 5:
			draw_rect(Rect2(-36, -36 + k * 18, 72 if k % 2 == 0 else 52, 4), Color(0.45, 0.3, 0.2, 0.28))
		draw_circle(Vector2(0, -54), 5.0, Color("4a78b0"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(_paper.position + Vector2(6, 8), PAPER_SIZE), Color(0, 0, 0, 0.25))
