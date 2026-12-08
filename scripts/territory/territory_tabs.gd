class_name TerritoryTabs
extends RefCounted
## 영지 화면 대분류 탭 (screens.md ⑧-1, C-028). 웹으로 치면 왼쪽 위 탭 메뉴 + 탭마다 한 개씩 펼쳐지는 사이드 패널.
## 건설만 아래 가운데 (2026-12-08): 둥근 아이콘 줄 (build_dock) + 건설을 누르면 위로 건물 카드 창.
## 늘 보이는 건 자원 바 · 시계 · 「지금 가장 급한 일」 한 줄 · 미니맵뿐이고, 나머지(짓기 · 영지민 · 먹거리 · 계획 · 영주 집 · 동료)는 탭 안에.
## 예전 위젯(영지민 패널 · 할 일 칸 · 경고 묶음)은 버리지 않고 탭 패널 안으로 옮겨 씀 (TerritoryHud의 함수 · 버튼 그대로).

## 탭: id → [이름, 아이콘, 단축키 액션]
const TABS: Array[Array] = [
	["build", "건설", "hammer", "tab_build"],
	["people", "영지민", "users", "tab_people"],
	["food", "먹거리", "meat", "tab_food"],
	["plan", "계획", "clipboard-list", "tab_plan"],
	["lord", "영주 집", "building-castle", "tab_lord"],
	["companions", "동료", "sword", "tab_companions"],
]
## 건설 탭 하위 칩 (C-028 2-1장): id → [이름, 건물 id 목록]. "ruin" = 남은 폐허 (잔해 뒤지기, C-038)
const CHIPS: Array[Array] = [
	["house", "집", ["hovel", "house", "dormitory", "big_house"]],
	["food", "먹거리", ["canteen", "garden", "fishing_hut", "hunting_lodge", "pantry", "mill", "smokehouse", "farm"]],
	["material", "재료", ["lumber_yard", "quarry", "storehouse"]],
	["village", "마을", ["well", "flowerbed", "tax_office", "smithy", "barracks_rest", "gallows", "hospital", "school", "plaza", "mana_plant", "military"]],
	["ruin", "잔해", []],
]
## 칩마다 보여 줄 잠긴 건물 수 (전부 다 보이지 않게)
const LOCKED_SHOWN: int = 2

var scene: Node
var hud: TerritoryHud
var _t: TerritoryLogic

## 탭 버튼: id → Button (이름 Tab_<id>, C-027 안내 고리 대상)
var tab_buttons: Dictionary = {}
## 건설 탭 칩: id → Button (이름 BuildChip_<id>)
var chip_buttons: Dictionary = {}
## 지금 열린 탭 ("" = 닫힘) · 건설 탭에서 고른 칩
var active: String = ""
var chip: String = "house"
var panel: PanelContainer
var _scroll: ScrollContainer
var _title: Label
var _content: VBoxContainer
## 탭마다 늘 있는 상자 (옮겨 온 위젯이 들어 있음) · 다시 채우는 상자
var _pages: Dictionary = {}
var _dynamic: Dictionary = {}
## 「지금 가장 급한 일」 한 줄 (이름 UrgentLine)
var urgent: Button
var _urgent_item: Dictionary = {}


func _init(p_scene: Node, p_hud: TerritoryHud) -> void:
	scene = p_scene
	hud = p_hud
	_t = scene._t


# ── 만들기 ────────────────────────────────────────────

## 왼쪽 줄 맨 위: 탭 줄 + 패널 하나 (parent = 왼쪽 VBox)
func build(parent: Container) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 2)
	bar.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(bar)
	for i in TABS.size():
		var entry: Array = TABS[i]
		var id: String = entry[0]
		if id == "build":
			continue  # 건설은 아래 가운데 둥근 버튼 (build_dock)
		var button := Button.new()
		button.name = "Tab_" + id
		button.icon = TerritoryHud.icon(entry[2])
		button.text = entry[1]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 12)
		button.add_theme_constant_override("icon_max_width", 16)
		button.tooltip_text = "%s (%d)" % [entry[1], i + 1]
		button.pressed.connect(func() -> void: toggle(id))
		bar.add_child(button)
		tab_buttons[id] = button
	panel = scene.overlay_panel()
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.visible = false
	parent.add_child(panel)
	var inner := VBoxContainer.new()
	inner.custom_minimum_size = Vector2(304, 0)
	panel.add_child(inner)
	var head := HBoxContainer.new()
	inner.add_child(head)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 15)
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var close := Button.new()
	close.text = "✕"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "닫기 (같은 탭 · Esc)"
	close.pressed.connect(func() -> void: toggle(""))
	head.add_child(close)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(304, 0)
	inner.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 4)
	_content.minimum_size_changed.connect(_fit_scroll)
	_scroll.add_child(_content)
	for entry: Array in TABS + [["library", "서재", "book", ""]]:
		if entry[0] == "build":
			continue  # 건설은 아래 카드 줄 (build_dock)
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 4)
		page.visible = false
		_content.add_child(page)
		_pages[entry[0]] = page
		var dyn := VBoxContainer.new()
		dyn.add_theme_constant_override("separation", 2)
		page.add_child(dyn)
		_dynamic[entry[0]] = dyn
	_build_static()


## 건설 (아래 가운데, 2026-12-08): 둥근 아이콘 줄 (선택 · 벌목 · 채석 · [건설] · 철거 · 채집 구역 · 도로) + 건설을 누르면 위로 카드 줄.
## 웹으로 치면 화면 아래 고정 툴바 + 그 위에 펼쳐지는 가로 스크롤 카드 목록. parent = UI 층
const DOCK_TOOLS: Array[Array] = [
	["select", "pointer", "선택", "건물 · 영지민 · 영주 집 고르기 (오른쪽 클릭: 언제나 선택으로)"],
	["fell", "axe", "벌목", "벌목: 지도를 드래그하면 네모 안의 숲을 채집 영지민이 베어 냄 (40분 → 나무 3, 칸마다 남은 양). 주문된 칸만 다시 드래그 = 취소"],
	["mine", "pick", "채석", "채석: 지도를 드래그하면 네모 안의 바위를 채집 영지민이 깸 (60분 → 돌 3 · 철 20%). 주문된 칸만 다시 드래그 = 취소"],
	["build", "hammer", "건설", "건설 (1): 집 · 먹거리 · 재료 · 마을 건물 카드"],
	["demolish", "bulldozer", "철거", "건물 철거: 비용 50% 돌려받음"],
	["gather", "shovel", "채집 구역", "채집 구역: 숲 · 바위 · 약초밭 · 버섯 동굴을 정하면 칸 없는 채집 영지민이 캐 옴"],
	["road", "route", "도로", "도로 (무료 · 바로): 지도를 끌면 가로 · 세로로 곧게 깔림, 빈 땅만. 다 깔린 줄을 다시 끌면 지움 · 도로 칸 오른쪽 클릭 = 그 칸 지움. 모양만 (걷는 속도는 그대로)"],
]
const DOCK_SIZE: float = 44.0
const DOCK_BIG: float = 58.0
const CARD_SIZE: Vector2 = Vector2(92, 104)
const DOCK_MARGIN: float = 8.0

## 아래 둥근 아이콘 줄 · 건설 카드 창 (이름 BuildPanel)
var dock: HBoxContainer
var build_panel: PanelContainer
var _cards: HBoxContainer
var _cards_scroll: ScrollContainer


func build_dock(parent: Control) -> void:
	dock = HBoxContainer.new()
	dock.name = "BuildDock"
	dock.add_theme_constant_override("separation", 10)
	dock.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	parent.add_child(dock)
	for entry: Array in DOCK_TOOLS:
		var id: String = entry[0]
		var big: bool = id == "build"
		var button := Button.new()
		button.name = "Tab_build" if big else "ToolButton_" + id
		button.icon = TerritoryHud.icon(entry[1])
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.tooltip_text = "%s — %s" % [entry[2], entry[3]] if not big else entry[3]
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var s: float = DOCK_BIG if big else DOCK_SIZE
		button.custom_minimum_size = Vector2(s, s)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_round_style(button, s, big)
		dock.add_child(button)
		if big:
			button.pressed.connect(func() -> void: toggle("build"))
			tab_buttons["build"] = button
		else:
			button.pressed.connect(func() -> void:
				if active == "build":
					toggle("")  # 도구를 고르면 카드 창은 접힘
				scene._pick_tool(id))
			hud._tool_buttons[id] = button  # 눌림 표시는 hud._refresh_tools가
	dock.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, DOCK_MARGIN)
	dock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dock.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# 카드 창: 위 칩 줄 (집 · 먹거리 · 재료 · 마을 · 잔해 | 범위 보기 · ✕) + 가로 카드 줄
	build_panel = PanelContainer.new()
	build_panel.name = "BuildPanel"
	build_panel.visible = false
	build_panel.add_theme_stylebox_override("panel", _box(TerritoryHud.CLOCK_BG, TerritoryHud.CLOCK_GOLD, 2, 8, 10))
	parent.add_child(build_panel)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	build_panel.add_child(inner)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 2)
	inner.add_child(head)
	for entry: Array in CHIPS:
		var id: String = entry[0]
		var button := Button.new()
		button.name = "BuildChip_" + id
		button.text = entry[1]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 13)
		button.custom_minimum_size = Vector2(72, 0)
		_chip_style(button)
		button.pressed.connect(func() -> void:
			chip = id
			refresh())
		head.add_child(button)
		chip_buttons[id] = button
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var range := CheckButton.new()
	range.text = "범위 보기"
	range.tooltip_text = "식당 · 광장 · 교수대 · 우물의 반경을 지도에 표시"
	range.focus_mode = Control.FOCUS_NONE
	range.add_theme_font_size_override("font_size", 11)
	range.add_theme_color_override("font_color", TerritoryHud.CLOCK_CREAM)
	range.toggled.connect(func(on: bool) -> void:
		scene._overlays["range"] = on
		scene._grid.queue_redraw())
	head.add_child(range)
	var close := Button.new()
	close.text = "✕"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "닫기 (건설 · Esc)"
	close.add_theme_color_override("font_color", TerritoryHud.CLOCK_CREAM)
	close.pressed.connect(func() -> void: toggle(""))
	head.add_child(close)
	var line := ColorRect.new()
	line.color = Color(TerritoryHud.CLOCK_GOLD, 0.45)
	line.custom_minimum_size = Vector2(0, 1)
	inner.add_child(line)
	_cards_scroll = ScrollContainer.new()
	_cards_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards_scroll.custom_minimum_size = Vector2(0, CARD_SIZE.y + 14)  # 아래 가로 스크롤 막대 자리
	inner.add_child(_cards_scroll)
	_cards = HBoxContainer.new()
	_cards.add_theme_constant_override("separation", 8)
	_cards.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # 건물 그림은 도트 그대로
	_cards_scroll.add_child(_cards)
	_dynamic["build"] = _cards
	build_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, DOCK_MARGIN)
	build_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	build_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN


## 아래 줄 · 카드 창 자리: 화면 크기에 맞춰 (카드 창은 아이콘 줄 바로 위, 가로는 화면 − 양옆 200까지)
func _layout_bottom() -> void:
	if dock == null:
		return
	var view: Vector2 = scene.get_viewport_rect().size
	var dock_h: float = dock.get_combined_minimum_size().y
	dock.offset_bottom = -DOCK_MARGIN
	dock.offset_top = -DOCK_MARGIN - dock_h
	var width: float = clampf(view.x - 400.0, 420.0, 900.0)
	build_panel.custom_minimum_size.x = width
	build_panel.offset_left = -width / 2.0
	build_panel.offset_right = width / 2.0
	var panel_h: float = build_panel.get_combined_minimum_size().y
	build_panel.offset_bottom = -DOCK_MARGIN - dock_h - 8.0
	build_panel.offset_top = build_panel.offset_bottom - panel_h


## 아래에서 비워 둘 높이 (안내 한 줄 · 급한 일 한 줄이 아이콘 줄 · 카드 창 위에 뜨게)
func bottom_space() -> float:
	if dock == null:
		return 10.0
	var h: float = DOCK_MARGIN + dock.get_combined_minimum_size().y + 8.0
	if build_panel.visible:
		h += build_panel.get_combined_minimum_size().y + 8.0
	return h


static func _box(bg: Color, border: Color, width: int, radius: float, margin: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(int(radius))
	style.set_content_margin_all(margin)
	style.anti_aliasing = true
	return style


## 둥근 버튼: 남색 바탕 + 금색 테두리, 누른 것 = 밝은 금색 테두리 · 조금 밝은 바탕
static func _round_style(button: Button, s: float, big: bool) -> void:
	var pad: float = s * (0.24 if big else 0.26)
	var border: int = 3 if big else 2
	var bg: Color = TerritoryHud.CLOCK_BG
	button.add_theme_stylebox_override("normal", _box(bg, Color(TerritoryHud.CLOCK_GOLD, 0.75), border, s / 2.0, pad))
	button.add_theme_stylebox_override("hover", _box(bg.lightened(0.12), TerritoryHud.CLOCK_GOLD, border, s / 2.0, pad))
	button.add_theme_stylebox_override("pressed", _box(bg.lightened(0.22), TerritoryHud.CLOCK_ON, border + 1, s / 2.0, pad))
	button.add_theme_stylebox_override("hover_pressed", _box(bg.lightened(0.28), TerritoryHud.CLOCK_ON, border + 1, s / 2.0, pad))
	button.add_theme_stylebox_override("disabled", _box(Color(bg, 0.7), Color(TerritoryHud.CLOCK_GOLD, 0.3), border, s / 2.0, pad))
	button.add_theme_color_override("icon_normal_color", TerritoryHud.CLOCK_CREAM)
	button.add_theme_color_override("icon_hover_color", Color.WHITE)
	button.add_theme_color_override("icon_pressed_color", TerritoryHud.CLOCK_ON)
	button.add_theme_color_override("icon_hover_pressed_color", TerritoryHud.CLOCK_ON)
	button.add_theme_color_override("icon_disabled_color", Color(TerritoryHud.CLOCK_CREAM, 0.35))


## 칩 (집 · 먹거리 …): 글자만, 고른 것은 금색 글자 + 아래 금색 줄
static func _chip_style(button: Button) -> void:
	var off := _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, 4)
	var on := _box(Color(1, 1, 1, 0.06), TerritoryHud.CLOCK_ON, 0, 3, 4)
	on.border_width_bottom = 2
	button.add_theme_stylebox_override("normal", off)
	button.add_theme_stylebox_override("hover", _box(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0), 0, 3, 4))
	button.add_theme_stylebox_override("pressed", on)
	button.add_theme_stylebox_override("hover_pressed", on)
	button.add_theme_color_override("font_color", Color(TerritoryHud.CLOCK_CREAM, 0.7))
	button.add_theme_color_override("font_hover_color", TerritoryHud.CLOCK_CREAM)
	button.add_theme_color_override("font_pressed_color", TerritoryHud.CLOCK_ON)
	button.add_theme_color_override("font_hover_pressed_color", TerritoryHud.CLOCK_ON)


## 건물 카드 하나: 위 그림 · 아래 이름 (비용 · 설명은 마우스를 올리면 툴팁). 잠긴 건 흐리게 + 자물쇠
func _card(box: Container, title: String, tex: Texture2D, fallback: String, locked: bool, disabled: bool, on_press: Callable) -> Button:
	var card := Button.new()
	card.text = title
	card.icon = tex if tex != null else TerritoryHud.icon(fallback)
	card.expand_icon = true
	card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	card.custom_minimum_size = CARD_SIZE
	card.focus_mode = Control.FOCUS_NONE
	card.disabled = disabled
	card.clip_text = true
	card.add_theme_font_size_override("font_size", 12)
	var bg := Color(0.24, 0.15, 0.22, 0.95)
	card.add_theme_stylebox_override("normal", _box(bg, Color(TerritoryHud.CLOCK_GOLD, 0.35), 1, 6, 8))
	card.add_theme_stylebox_override("hover", _box(bg.lightened(0.1), TerritoryHud.CLOCK_GOLD, 2, 6, 8))
	card.add_theme_stylebox_override("pressed", _box(bg.lightened(0.18), TerritoryHud.CLOCK_ON, 2, 6, 8))
	card.add_theme_stylebox_override("disabled", _box(Color(bg, 0.6), Color(TerritoryHud.CLOCK_GOLD, 0.15), 1, 6, 8))
	card.add_theme_color_override("font_color", TerritoryHud.CLOCK_CREAM)
	card.add_theme_color_override("font_hover_color", Color.WHITE)
	card.add_theme_color_override("font_disabled_color", Color(TerritoryHud.CLOCK_CREAM, 0.4))
	card.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.3))
	if tex == null:
		card.add_theme_color_override("icon_normal_color", TerritoryHud.CLOCK_CREAM)
	card.pressed.connect(on_press)
	box.add_child(card)
	if locked:
		var lock := TextureRect.new()
		lock.texture = TerritoryHud.icon("lock")
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.size = Vector2(16, 16)
		lock.position = Vector2(CARD_SIZE.x - 20, 4)
		lock.modulate = TerritoryHud.CLOCK_GOLD
		lock.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(lock)
	return card


## 그림이 아직 없는 건물 (움막 · 텃밭 …)의 카드 그림: 작은 도트 집 하나, 지붕 색은 칩마다 (지도에선 갈색 상자)
static var _fallback_cache: Dictionary = {}
const FALLBACK_ROOF: Dictionary = {"house": Color(0.62, 0.27, 0.22), "food": Color(0.42, 0.55, 0.25), "material": Color(0.5, 0.5, 0.52), "village": Color(0.3, 0.4, 0.62)}


static func fallback_art(chip_id: String) -> Texture2D:
	if _fallback_cache.has(chip_id):
		return _fallback_cache[chip_id]
	var roof: Color = FALLBACK_ROOF.get(chip_id, Color(0.55, 0.4, 0.3))
	var wall := Color(0.72, 0.55, 0.34)
	var dark := Color(0.2, 0.13, 0.1)
	var img := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	for y in range(3, 12):  # 지붕 (삼각형 + 테두리)
		var half: int = y - 1
		for x in range(12 - half, 12 + half):
			if x >= 1 and x < 23:
				img.set_pixel(x, y, dark if x == 12 - half or x == 11 + half or y == 11 else (roof.darkened(0.15) if (x + y) % 4 == 0 else roof))
	for y in range(12, 22):  # 벽
		for x in range(4, 20):
			img.set_pixel(x, y, dark if x == 4 or x == 19 or y == 21 else (wall.darkened(0.12) if y % 3 == 0 else wall))
	for y in range(15, 21):  # 문
		for x in range(10, 14):
			img.set_pixel(x, y, dark.lightened(0.15))
	for p: Vector2i in [Vector2i(6, 14), Vector2i(7, 14), Vector2i(6, 15), Vector2i(7, 15), Vector2i(16, 14), Vector2i(17, 14), Vector2i(16, 15), Vector2i(17, 15)]:  # 창
		img.set_pixel(p.x, p.y, Color(1.0, 0.85, 0.45))
	var tex := ImageTexture.create_from_image(img)
	_fallback_cache[chip_id] = tex
	return tex


## 탭 안에 늘 있는 것: 영지민 탭 (예전 영지민 패널), 계획 탭 (할 일 칸 · 경고 묶음)
func _build_static() -> void:
	# 영지민: 예전 영지민 패널 (3줄 · 경고 · 일 현황)을 옮김 + 명단 · 기분 지도
	var people_box: Control = hud._people_rows[0].get_parent()
	var old_panel: Control = people_box.get_parent()
	old_panel.remove_child(people_box)
	old_panel.queue_free()
	_pages.people.add_child(people_box)
	_pages.people.move_child(people_box, 0)
	var people_row := HBoxContainer.new()
	_pages.people.add_child(people_row)
	var list := Button.new()
	list.text = "영지민 명단 (정렬 · 거르기)"
	list.focus_mode = Control.FOCUS_NONE
	list.pressed.connect(func() -> void: scene._open_residents(""))
	people_row.add_child(list)
	var mood := CheckButton.new()
	mood.text = "기분 지도"
	mood.focus_mode = Control.FOCUS_NONE
	mood.toggled.connect(func(on: bool) -> void:
		scene._overlays["mood"] = on
		scene._grid.queue_redraw())
	people_row.add_child(mood)
	# 계획: 할 일 칸 (감찰 체크리스트 · 오늘 할 일) · 경고 묶음을 옮김 + 사건 기록 · 지침
	for node: Control in [scene._todo_panel, scene._warn_box]:
		node.get_parent().remove_child(node)
		_pages.plan.add_child(node)
	var plan_row := HBoxContainer.new()
	_pages.plan.add_child(plan_row)
	var log_all := Button.new()
	log_all.text = "사건 기록 전체"
	log_all.focus_mode = Control.FOCUS_NONE
	log_all.pressed.connect(func() -> void: hud.toggle_popup("log", log_all, false, hud._log_popup))
	plan_row.add_child(log_all)
	var directive := Button.new()
	directive.name = "DirectiveButton"
	directive.text = "집사 지침"
	directive.focus_mode = Control.FOCUS_NONE
	directive.pressed.connect(func() -> void: hud.toggle_popup("directive", directive, false, hud._directive_popup))
	plan_row.add_child(directive)
	hud._tool_buttons["directive"] = directive


## 패널 높이 = 내용 높이 (화면의 70%까지, 넘치면 패널 안에서 스크롤)
func _fit_scroll() -> void:
	var limit: float = scene.get_viewport_rect().size.y * 0.7
	_scroll.custom_minimum_size.y = minf(_content.get_combined_minimum_size().y, limit)


## 아래 가운데 「지금 가장 급한 일」 한 줄 (parent = UI 층)
func build_urgent(parent: Control) -> void:
	urgent = Button.new()
	urgent.name = "UrgentLine"
	urgent.focus_mode = Control.FOCUS_NONE
	urgent.add_theme_font_size_override("font_size", 13)
	urgent.visible = false
	urgent.pressed.connect(_on_urgent)
	parent.add_child(urgent)


# ── 열기 · 닫기 ───────────────────────────────────────

## 탭을 엶 (같은 탭이면 닫음, "" = 닫기). 잠긴 탭은 이유만 안내
func toggle(id: String) -> void:
	if id != "" and id == active:
		id = ""
	if id != "" and lock_reason(id) != "":
		scene._prompt.text = "%s — %s" % [_tab_name(id), lock_reason(id)]
		(tab_buttons[id] as Button).set_pressed_no_signal(false)
		return
	active = id
	hud.close_popup()
	refresh()


func open(id: String) -> void:
	if active != id:
		toggle(id)


## 잠긴 탭: 영주 집은 감찰 뒤 (4일), 동료는 동료가 생긴 뒤. 열 수 있으면 ""
func lock_reason(id: String) -> String:
	match id:
		"lord":
			return _t.feature_lock()
		"companions":
			return "" if not scene._run.recruited.is_empty() else "아직 동료가 없습니다"
	return ""


func _tab_name(id: String) -> String:
	if id == "library":
		return "영주의 서재"
	for entry: Array in TABS:
		if entry[0] == id:
			return entry[1]
	return id


# ── 채우기 ────────────────────────────────────────────

func refresh() -> void:
	if panel == null:
		return
	for entry: Array in TABS:
		var id: String = entry[0]
		var button: Button = tab_buttons[id]
		button.set_pressed_no_signal(id == active)
		var badge: String = _badge(id)
		if id == "build":  # 아래 둥근 버튼: 글자 없이 아이콘, 배지는 툴팁에
			button.tooltip_text = "%s%s" % [DOCK_TOOLS[3][3], " — 재료를 기다리는 현장 " + badge if badge != "" else ""]
			continue
		button.text = entry[1] + (" " + badge if badge != "" else "")
		button.visible = id != "companions" or lock_reason(id) == ""  # 동료 탭은 동료가 생기면 나타남 (C-026: 3일 22:00)
		button.icon = TerritoryHud.icon("lock") if lock_reason(id) != "" else TerritoryHud.icon(entry[2])
		button.tooltip_text = "%s (%d)%s" % [entry[1], TABS.find(entry) + 1, " — " + lock_reason(id) if lock_reason(id) != "" else ""]
	panel.visible = active != "" and active != "build"
	if build_panel != null:
		build_panel.visible = active == "build"
	for id: String in _pages:
		(_pages[id] as Control).visible = id == active
	if active == "":
		_layout_bottom()
		_refresh_urgent()
		return
	_title.text = _tab_name(active)
	_fit_scroll.call_deferred()
	var dyn: Container = _dynamic[active]
	for child in dyn.get_children():
		dyn.remove_child(child)
		child.queue_free()
	match active:
		"build":
			_fill_build(dyn)
		"food":
			_fill_food(dyn)
		"lord":
			hud._castle_popup(dyn)
			hud._popup_button(dyn, "영주 · 동료 장비 창", func() -> void: scene._open_view("companions"))
		"companions":
			_fill_companions(dyn)
		"plan":
			_fill_plan(dyn)
		"people":
			_fill_crushes(dyn)
		"library":
			_fill_library(dyn)
	_layout_bottom()
	_refresh_urgent()


## 탭 위 배지 (C-028 2장 표)
func _badge(id: String) -> String:
	match id:
		"build":
			var waiting: int = _t.logistics.sites().size()
			return "(%d)" % waiting if waiting > 0 else ""
		"people":
			var n: int = _t.book.homeless().size() + _t.book.people.filter(func(p: Dictionary) -> bool: return _t.book.idle_reason(p) in ["none", "no_seat"]).size()
			return "(%d)" % n if n > 0 else ""
		"food":
			var people: int = maxi(_t.book.people.size() + _t.book.children.size(), 1)
			if _t.food < ceili(people * 0.5):
				return "!!"
			return "!" if _t.food < people else ""
		"plan":
			if _t.first_days and _t.day <= _t.rules.inspection_day and _t.secret.inspection.is_empty():  # C-030: 예비 점검 n/5
				var list: Array[Dictionary] = _t.secret.checklist()
				return "점검 %d/%d" % [list.filter(func(r: Dictionary) -> bool: return r.ok).size(), list.size()]
			if _t.audit.days_left() >= 0 and _t.day > _t.rules.inspection_day:
				return "감찰 D-%d" % _t.audit.days_left()
			var left: int = _t.todos_left()
			return "(%d)" % left if left > 0 else ""
		"lord":
			return "장날" if _t.castle.is_market_day() and lock_reason(id) == "" else ""
	return ""


## 건설: 고른 칩의 건물 목록 (한 줄 쓸모 · 비용, 잠긴 건 칩마다 1~2개만) 또는 남은 폐허
func _fill_build(box: Container) -> void:
	for entry: Array in CHIPS:
		var id: String = entry[0]
		var button: Button = chip_buttons[id]
		button.set_pressed_no_signal(id == chip)
		if id == "ruin":
			var left: int = hud._ruins_left().size()
			button.text = "잔해 %d" % left
			button.visible = left > 0
	if chip == "ruin":
		if hud._ruins_left().is_empty():
			chip = "house"
		else:
			for r in hud._ruins_left():
				var ruin_id: String = r.id
				var b := _card(box, String(r.name), PixelArt.td_building("ruin"), "shovel", false, scene._day_done, func() -> void: scene._select_ruin(ruin_id))
				b.tooltip_text = "누르면 지도에서 이 폐허를 고름 (잔해 뒤지기 → 치워짐)"
				b.name = "BuildItem_ruin_" + ruin_id
			return
	var ids: Array = []
	for entry: Array in CHIPS:
		if entry[0] == chip:
			ids = entry[2]
	var locked_shown: int = 0
	for id: String in ids:
		var data: BuildingData = TerritoryLogic.building_data(id)
		if data == null:
			continue
		var lock: String = _t.build_lock(id)
		var locked: bool = data.unlock_stage > _t.stage or lock != ""
		if locked:
			if locked_shown >= LOCKED_SHOWN:
				continue
			locked_shown += 1
		var button := _card(box, data.display_name, _art(id), "building-castle", locked, locked or scene._day_done, func() -> void: scene._start_build(id))
		button.name = "BuildItem_" + id
		scene.tip_on(button, "build:" + id, BuildingTip.for_build.bind(_t, data))  # ë¹ì© Â· ì¸ëª¨ Â· ì ê¸´ ì´ì ë í´íì


## 먹거리: 음식 · 며칠 버팀 · 식당 (만드는 것 · 레시피) · 재료
func _fill_food(box: VBoxContainer) -> void:
	hud._resource_popup(box, "food")
	var need: int = maxi(_t.food_need(), 1)
	hud._popup_line(box, "버팀: 약 %.1f일 (하루 약 %d인분)" % [float(_t.food) / need, need], hud.DOWN_COLOR if _t.food < need else Color.WHITE)
	for b in _t.buildings:
		if b.id == "canteen" and b.days_left == 0:
			hud._popup_title(box, "식당")
			for line: String in _t.kitchen.canteen_lines(b):
				hud._popup_line(box, line)
			var uid: int = b.uid
			hud._popup_button(box, "식당 창 열기 (요리사 칸)", func() -> void:
				scene._selected_uid = uid
				scene._castle_selected = false
				scene._side_view = ""
				scene._refresh())
	var empty: Array = _t.work_status().filter(func(w: Dictionary) -> bool: return w.id == "empty_food")
	if not empty.is_empty():
		hud._popup_button(box, "식량 칸이 빈 건물 %d곳 → 차례로" % int(empty[0].count), scene._on_warning.bind(empty[0]))


func _fill_companions(box: VBoxContainer) -> void:
	for unit_id: String in scene._run.recruited:
		var data: UnitData = load("res://data/units/%s.tres" % unit_id)
		var info: Dictionary = _t.companions.get(unit_id, {})
		hud._popup_line(box, "%s · 피로 %d" % [data.display_name if data != null else unit_id, int(info.get("fatigue", 0))])
	hud._popup_button(box, "동료 · 장비 창", func() -> void: scene._open_view("companions"))


## 영지민 탭 맨 아래: ♥? 쌍 → 같은 집에 (C-031 ①)
func _fill_crushes(box: VBoxContainer) -> void:
	var life: VillageLife = _t.life
	if life.crushes.is_empty():
		return
	hud._popup_title(box, "♥? %d쌍" % life.crushes.size())
	for i in life.crushes.size():
		var a: Dictionary = _t.book.by_id(int(life.crushes[i][0]))
		var b: Dictionary = _t.book.by_id(int(life.crushes[i][1]))
		var index: int = i
		hud._popup_button(box, "%s ♥? %s → 같은 집에" % [a.get("name", "?"), b.get("name", "?")], func() -> void:
			scene._log(life.place_together(index))
			scene._refresh())


## 영주의 서재 (C-031 ⑧): 일기 (최근부터) · 책장. 시계는 안 멈춤
func _fill_library(box: VBoxContainer) -> void:
	var life: VillageLife = _t.life
	life.unread = false
	hud._popup_title(box, "영주의 일기")
	if life.diary.is_empty():
		hud._popup_line(box, "아직 비어 있다. 밤이 지나면 한 장씩.", hud.DIM)
	for i in range(life.diary.size() - 1, maxi(life.diary.size() - 6, 0) - 1, -1):
		var e: Dictionary = life.diary[i]
		hud._popup_line(box, "%d일: %s" % [int(e.day), String(e.text)])
	hud._popup_title(box, "책장 (%d쪽)" % life.pages.size())
	for id: String in life.pages:
		var page: Dictionary = life.page(id)
		hud._popup_line(box, "「%s」" % String(page.get("title", id)), hud.WARN)
		hud._popup_line(box, String(page.get("text", "")))


## 계획: 맨 위에 최근 사건 3줄 (할 일 칸 · 경고 묶음은 옮겨 온 그대로 아래에)
func _fill_plan(box: VBoxContainer) -> void:
	var events: Array = scene._events
	for line: String in events.slice(maxi(events.size() - 3, 0)):
		hud._popup_line(box, line, hud.DIM)


# ── 「지금 가장 급한 일」 ─────────────────────────────

## 가장 급한 것 하나 + 나머지 수 (C-028 3장 순서). 없으면 {}
func urgent_items() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var book: ResidentBook = _t.book
	var starving: int = book.people.filter(func(p: Dictionary) -> bool: return _t.hunger_stage(p) == 2).size()
	if starving > 0 or _t.food_short():
		list.append({"text": "음식이 모자랍니다 (음식 %d인분%s)" % [_t.food, " · 굶주림 %d명" % starving if starving > 0 else ""], "tab": "food"})
	var homeless: int = book.homeless().size()
	if homeless > 0 and _t.minute >= 900:
		list.append({"text": "노숙 %d명 · 오늘 밤 지붕이 필요해요" % homeless, "tab": "people", "filter": "homeless"})
	for w: Dictionary in _t.work_status():
		if w.id in ["no_owner", "idle", "waiting"]:
			list.append({"text": "%s %d" % [w.text, int(w.count)], "tab": "build" if w.id == "waiting" else "people", "warning": w})
	for w: Dictionary in _t.warnings():
		if String(w.id).begins_with("full_"):
			list.append({"text": String(w.text), "tab": "build", "warning": w})
	if homeless > 0 and _t.minute < 900:
		list.append({"text": "노숙 %d명 · 오늘 밤 지붕이 필요해요" % homeless, "tab": "people", "filter": "homeless"})
	for todo: Dictionary in _t.todos_today():
		if not _t.todos_done.has(todo.id):
			list.append({"text": "할 일: %s" % todo.text, "tab": "plan"})
			break
	return list


func _refresh_urgent() -> void:
	if urgent == null:
		return
	var list: Array[Dictionary] = urgent_items()
	urgent.visible = not list.is_empty() and not scene._day_done and not scene._prompt_panel.visible
	if list.is_empty():
		_urgent_item = {}
		return
	_urgent_item = list[0]
	urgent.text = "⚠ %s%s" % [list[0].text, "  +%d" % (list.size() - 1) if list.size() > 1 else ""]
	var size: Vector2 = urgent.get_combined_minimum_size()
	var view: Vector2 = scene.get_viewport_rect().size
	urgent.position = Vector2((view.x - size.x) / 2.0, view.y - size.y - bottom_space())
	urgent.size = size


## 급한 일을 누름: 관련 탭을 열고 그곳으로 (경고와 같은 바로 가기)
func _on_urgent() -> void:
	if _urgent_item.is_empty():
		return
	open(String(_urgent_item.get("tab", "")))
	if _urgent_item.has("warning"):
		scene._on_warning(_urgent_item.warning)
	elif _urgent_item.has("filter"):
		scene._open_residents(String(_urgent_item.filter))


## 카드 그림: 도트 그림이 있으면 그것, 없으면 칩 색 작은 집
func _art(id: String) -> Texture2D:
	var tex: Texture2D = PixelArt.td_building(id)
	return tex if tex != null else fallback_art(chip)
