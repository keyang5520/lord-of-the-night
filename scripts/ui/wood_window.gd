class_name WoodWindow
extends RefCounted
## 널빤지 벽 창의 겉틀 (창고 · 금고, screens.md 「낮 창의 공통 모양」): 어두운 뒤 배경 · 나무 테두리 · 상점과 같은 널빤지 벽. 안은 세로 상자 하나.
## 웹으로 치면 모달의 바깥 껍데기 컴포넌트. 안의 부품은 DayKit


## host (화면을 덮는 창)에 겉틀을 붙이고 안쪽 상자를 돌려줌. 창 밖 클릭 = on_close
static func open(host: Control, node_name: String, most: Vector2, on_close: Callable) -> VBoxContainer:
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if host.size == Vector2.ZERO:
		host.size = host.get_viewport_rect().size
	host.mouse_filter = Control.MOUSE_FILTER_STOP
	host.theme = CozyTheme.theme()
	host.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			UiSounds.cue("cancel")
			on_close.call())
	host.add_child(dim)
	var box := Vector2(minf(most.x, host.size.x - 40.0), minf(most.y, host.size.y - 28.0))
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.position = ((host.size - box) / 2.0).round()
	panel.size = box
	panel.custom_minimum_size = box
	panel.add_theme_stylebox_override("panel", CozyTheme.window(6.0))
	host.add_child(panel)
	var wall := MarginContainer.new()
	wall.clip_contents = true
	for side: String in ["left", "right", "top", "bottom"]:
		wall.add_theme_constant_override("margin_" + side, 10)
	wall.draw.connect(func() -> void: ShopLook.wall(wall, wall.size, 4.0, false))
	panel.add_child(wall)
	var inside := DayKit.column()
	wall.add_child(inside)
	return inside


## 벽에 붙은 종이 한 장 (오른쪽 설명 · 장부). 안쪽 세로 상자를 돌려줌 (종이 자체는 .get_parent())
static func paper(margin: float = 12.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.window(margin))
	var box := DayKit.column(6)
	panel.add_child(box)
	return box


## 어두운 나무판 (큰 금화 수가 놓이는 자리): 상점의 금화 주머니와 같은 색
static func plaque(margin: float = 12.0) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.patch(Color("3b2230"), ShopLook.EDGE, ShopLook.GOLD, 4, true, margin))
	return panel


## 금화 궤짝 그림 (48×40칸): 금화가 많을수록 수북함
static func chest(gold: int, scale: float = 2.0) -> TextureRect:
	var pic := DayKit.picture(PixelArt.texture("vault", "chest_%d" % (0 if gold < 50 else (1 if gold < 300 else 2))), 0.0)
	pic.custom_minimum_size = Vector2(48, 40) * scale
	return pic


## 큰 수 (픽셀 글꼴)
static func number(words: String, px: int, color: Color) -> Label:
	var l := DayKit.text(words, px, color)
	GameTheme.title(l, px)
	l.add_theme_color_override("font_color", color)
	return l
