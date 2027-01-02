class_name TerritoryTabs
extends RefCounted
## 영지 화면 대분류 탭 (screens.md ⑧-1, C-028). 웹으로 치면 왼쪽 위 탭 메뉴 + 탭마다 한 개씩 펼쳐지는 사이드 패널.
## 건설만 아래 가운데 (2026-12-08): 둥근 아이콘 줄 (build_dock) + 건설을 누르면 위로 건물 카드 창.
## 늘 보이는 건 자원 바 · 시계 · 「지금 가장 급한 일」 한 줄뿐이고, 나머지(짓기 · 영지민 · 먹거리 · 계획 · 영주 집 · 동료)는 탭 안에.
## 예전 위젯(영지민 패널 · 할 일 칸 · 경고 묶음)은 버리지 않고 탭 패널 안으로 옮겨 씀 (TerritoryHud의 함수 · 버튼 그대로).

## 탭: id → [이름, 아이콘, 단축키 액션]. 영지민 · 먹거리 · 영주 집 탭은 없음 (2026-12-08): 영지민은 자원 바 사람 칸, 영주 집은 지도에서
const TABS: Array[Array] = [
	["build", "건설", "hammer", "tab_build"],
]  # 동료는 왼쪽 위 영주 메뉴로 (C-092)
## 건설 탭 하위 칩 (C-028 2-1장): id → [이름, 건물 id 목록]. 잔해는 칩 없이 철거 도구로 (C-082)
const CHIPS: Array[Array] = [
	["house", "집", ["hovel", "house", "dormitory", "big_house"]],
	["food", "먹거리", ["canteen", "farm", "forager_hut", "fishing_hut", "hunting_lodge", "smokehouse", "mill", "bakery"]],
	["material", "재료", ["carpenter", "lumber_yard", "quarry", "sawmill", "brick_kiln", "mine", "smelter", "mana_grinder", "alchemy_lab", "storehouse"]],
	["village", "마을", ["shop", "well", "tax_office", "smithy", "gallows", "school", "mana_plant", "military",
		"castle_gate"]],  # 방어 시설 (바리케이드, 2막)은 마을 끝에 (C-180: 방어 칩 없앰)
	["hunt", "모험", ["hunters_guild", "training_yard", "stable"]],  # C-104: 모험가 건물 (C-099). 사냥막은 먹거리 · 마구간 (C-112)
	["welfare", "복지", ["herb_hut", "tavern", "bathhouse", "graveyard"]],
	["decor", "장식", ["flowerbed", "streetlamp", "statue", "fountain", "plaza"]],
	["blueprint", "설계도", ["blast_furnace", "donor_fountain", "artisan_workshop", "lord_hall", "portal"]],
	["monument", "기념물", ["lord_statue"]],
]
## 칩마다 보여 줄 잠긴 건물 수 (전부 다 보이지 않게)
const LOCKED_SHOWN: int = 2

var scene: TerritoryScene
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
var _urgent_red: bool = false
## 급한 일 줄 오른쪽의 「+n」 (나머지 알림 목록)
var _urgent_more: Button
const MORE_W: float = 34.0


func _init(p_scene: TerritoryScene, p_hud: TerritoryHud) -> void:
	scene = p_scene
	hud = p_hud
	_t = scene.terr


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
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_constant_override("icon_max_width", 16)
		button.tooltip_text = String(entry[1])
		button.pressed.connect(func() -> void: toggle(id))
		bar.add_child(button)
		tab_buttons[id] = button
	panel = PanelContainer.new()  # 영주의 서재: 밝은 종이 (C-217)
	panel.theme = CozyTheme.theme()
	panel.add_theme_stylebox_override("panel", CozyTheme.window(10.0))
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.visible = false
	parent.add_child(panel)
	var inner := VBoxContainer.new()
	inner.custom_minimum_size = Vector2(LibraryPage.WIDE, 0)
	panel.add_child(inner)
	inner.add_theme_constant_override("separation", DayKit.GAP)
	var head: PanelContainer = DayKit.header("", PixelArt.texture("cellar", "shelf"), CozyTheme.LILAC, "LibraryClose", func() -> void: toggle(""))
	_title = head.find_child("Title", true, false) as Label
	inner.add_child(head)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(LibraryPage.WIDE + 12.0, 0)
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


## 건설 (아래 가운데, C-180 달밤의 성채): 한 판에 묶음 머리 + 그림 버튼 — 도구 (철거) · 살림 · 마을 (도로도 여기, C-198) · 성의 위엄.
## 그림 버튼 = 건설 칩: 누르면 바로 그 칩의 카드 창 (위로), 같은 칩을 다시 누르면 닫힘. 선택 도구 버튼은 없음 (늘 기본: 쥔 도구를 다시 누르거나 오른쪽 클릭 · Esc).
## 웹으로 치면 화면 아래 고정 툴바 (버튼 = 카테고리 필터) + 그 위에 펼쳐지는 가로 스크롤 카드 목록. parent = UI 층
## [묶음 이름, [도구 id 또는 칩 id …]]
const DOCK_GROUPS: Array[Array] = [
	["도구", ["demolish"]],
	["살림", ["house", "food", "material"]],
	["마을", ["village", "hunt", "welfare", "decor", "road"]],
	["성의 위엄", ["blueprint", "monument"]],
]
## 묶음 머리 표시 · 색과 칸 바탕 (C-211): DOCK_GROUPS 순서대로 [표시, 표시 색, 칸 바탕]
const DOCK_LOOKS: Array[Array] = [
	["tool", Color("c9573f"), CozyTheme.PAPER2],
	["house", Color("c98634"), CozyTheme.PAPER2],
	["leaf", Color("5f9a45"), CozyTheme.PAPER2],
	["crown", Color("7a4f9a"), CozyTheme.PAPER2],
]
## 도구 버튼: id → [아이콘, 이름]
const DOCK_TOOLS: Dictionary = {"road": ["route", "도로"], "demolish": ["bulldozer", "철거"]}
## 칩 버튼 그림 = 대표 건물
const CHIP_ART: Dictionary = {"house": "house", "food": "farm", "material": "lumber_yard", "village": "well", "hunt": "hunters_guild",
	"welfare": "herb_hut", "decor": "fountain", "blueprint": "portal", "monument": "lord_statue"}
const DOCK_BUTTON: Vector2 = Vector2(62, 74)
## 건물 창이 열렸을 때 좁힌 칸 (C-181) · 아래 바 왼쪽 끝 (영주 탭이 왼쪽 위로 가서 화면 끝까지, C-218)
const DOCK_BUTTON_NARROW: Vector2 = Vector2(44, 74)
const DOCK_LEFT_MIN: float = 8.0
const CARD_SIZE: Vector2 = Vector2(116, 112)
## 카드 아래 값 칸 높이 (재료 그림과 수 한 줄 · 두 줄 · 못 짓는 까닭 세 줄)
const CARD_FOOT: float = 20.0
const CARD_FOOT_TWO: float = 38.0
const CARD_FOOT_LOCKED: float = 54.0
const DOCK_MARGIN: float = 8.0

## 아래 바 판 (이름 BuildDock) · 안쪽 줄 · 건설 칩 묶음 (이름 Tab_build: 처음 안내 고리 대상)
var dock_panel: PanelContainer
var dock: HBoxContainer
var _dock_buttons: Dictionary = {}
var build_panel: PanelContainer
var _cards: HBoxContainer
var _cards_scroll: ScrollContainer
## 카드 창 머리: 칩 그림 · 이름 · 「n채 중 m채 지을 수 있음」
var _panel_icon: TextureRect
var _panel_title: Label
var _panel_note: Label
## 도로 도구 칩 줄 (C-083): 흙 · 나무 · 돌 + 「나무 모자람」. 도로 도구를 쥐었을 때만 아래 바 위에
var road_bar: PanelContainer
var road_buttons: Dictionary = {}
## 마지막에 고른 도로 종류 (저장 안 함, 켤 때마다 흙길)
static var road_kind: String = "dirt"


func build_dock(parent: Control) -> void:
	dock_panel = PanelContainer.new()
	dock_panel.name = "BuildDock"
	dock_panel.add_theme_stylebox_override("panel", CozyTheme.window(8.0))
	dock_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # 건물 그림은 도트 그대로
	parent.add_child(dock_panel)
	dock = HBoxContainer.new()
	dock.add_theme_constant_override("separation", 0)
	dock_panel.add_child(dock)
	var chips_box := HBoxContainer.new()  # 건설 칩 묶음 셋 (살림 · 마을 · 성의 위엄)
	chips_box.name = "Tab_build"
	chips_box.add_theme_constant_override("separation", 0)
	for gi in DOCK_GROUPS.size():
		var entry: Array = DOCK_GROUPS[gi]
		var holder: HBoxContainer = dock if gi == 0 else chips_box
		if gi > 0:
			var sep := VSeparator.new()
			sep.add_theme_constant_override("separation", 16)
			CozyTheme.style_separator(sep)
			holder.add_child(sep)
		var column := VBoxContainer.new()
		column.name = "DockGroup_%d" % gi
		column.add_theme_constant_override("separation", 3)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 5)
		title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_row.add_child(CozyTheme.mark_rect(DOCK_LOOKS[gi][0], DOCK_LOOKS[gi][1]))
		var title := Label.new()
		title.text = String(entry[0])
		title.add_theme_font_size_override("font_size", 13)
		title.add_theme_color_override("font_color", CozyTheme.INK)
		title_row.add_child(title)
		column.add_child(title_row)
		_dock_heads.append(title_row)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		column.add_child(row)
		holder.add_child(column)
		for id: String in entry[1]:
			var tool: bool = DOCK_TOOLS.has(id)
			var button := Button.new()
			button.name = ("ToolButton_" if tool else "BuildChip_") + id
			button.text = String(DOCK_TOOLS[id][1]) if tool else _chip_name(id)
			button.icon = TerritoryHud.icon(DOCK_TOOLS[id][0]) if tool else _art_of(String(CHIP_ART[id]))
			button.toggle_mode = true
			button.focus_mode = Control.FOCUS_NONE
			button.expand_icon = true
			button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			button.custom_minimum_size = DOCK_BUTTON
			button.add_theme_font_size_override("font_size", 13)
			button.add_theme_constant_override("icon_max_width", 48)
			CozyTheme.style_button(button, DOCK_LOOKS[gi][2], 5.0)
			row.add_child(button)
			button.set_meta("label", button.text)
			_dock_buttons[id] = button
			if tool:  # 도구: 다시 누르면 선택으로
				if id == "road":  # 도로 = 마을 묶음의 다른 칩과 같은 모양 (C-198)
					button.icon = RoadArt.card_texture("dirt")
				else:  # 철거 = 도트 그림 (흰 선 아이콘은 밝은 바탕에 안 보임)
					button.icon = PixelArt.icon("demolish")
					button.add_theme_color_override("font_color", CozyTheme.ROSE)
				button.pressed.connect(func() -> void:
					var on: bool = button.button_pressed  # 카드 창을 접으며 눌림 표시가 다시 그려지기 전에 읽음
					if active == "build":
						toggle("")  # 도구를 고르면 카드 창은 접힘
					scene.pick_tool(id if on else "select"))
				hud.tool_buttons[id] = button  # 눌림 표시는 hud._refresh_tools가
			else:
				button.pressed.connect(open_chip.bind(id))
				chip_buttons[id] = button
		if gi == 0:
			dock.add_child(chips_box)
	tab_buttons["build"] = chip_buttons["house"]  # 「건설」을 여는 버튼 = 첫 칩 (집)
	dock_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, int(DOCK_MARGIN))
	dock_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dock_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_build_card_window(parent)
	_build_road_bar(parent)


## 카드 창: 머리 (칩 그림 · 이름 · 지을 수 있는 수 | ✕) + 카드 한 줄
func _build_card_window(parent: Control) -> void:
	# 카드 창: 머리 (칩 그림 · 이름 · 지을 수 있는 수 | ✕) + 카드 한 줄 (가로 스크롤, C-080)
	build_panel = PanelContainer.new()
	build_panel.name = "BuildPanel"
	build_panel.visible = false
	var build_style: StyleBoxTexture = CozyTheme.window(10.0)
	build_style.content_margin_top = CozyTheme.FRAME  # 카드 창이 지도를 덜 가리게 위아래는 얇게
	build_style.content_margin_bottom = CozyTheme.FRAME
	build_panel.add_theme_stylebox_override("panel", build_style)
	parent.add_child(build_panel)
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 6)
	build_panel.add_child(inner)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	inner.add_child(head)
	_panel_icon = TextureRect.new()
	_panel_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_panel_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_panel_icon.custom_minimum_size = Vector2(24, 24)
	_panel_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(_panel_icon)
	_panel_title = Label.new()
	_panel_title.name = "BuildPanelTitle"
	_panel_title.add_theme_font_size_override("font_size", 15)
	_panel_title.add_theme_color_override("font_color", CozyTheme.INK)
	head.add_child(_panel_title)
	_panel_note = Label.new()
	_panel_note.add_theme_font_size_override("font_size", 13)
	_panel_note.add_theme_color_override("font_color", CozyTheme.INK2)
	head.add_child(_panel_note)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	var close := Button.new()
	close.text = "✕"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "닫기 (같은 칩 · Esc)"
	CozyTheme.ink_button(close)
	close.pressed.connect(func() -> void: toggle(""))
	head.add_child(close)
	var line := ColorRect.new()
	line.color = CozyTheme.LINE
	line.custom_minimum_size = Vector2(0, 2)
	inner.add_child(line)
	_cards_scroll = ScrollContainer.new()
	_cards_scroll.name = "BuildCardsScroll"
	_cards_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO  # 가로만, 넘칠 때 스크롤바 (C-080)
	_cards_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards_scroll.custom_minimum_size = Vector2(0, card_row_height())  # 카드 한 줄 높이
	_cards_scroll.gui_input.connect(_on_cards_wheel)
	inner.add_child(_cards_scroll)
	_cards = HBoxContainer.new()
	_cards.name = "BuildCards"
	_cards.add_theme_constant_override("separation", 8)
	_cards.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # 건물 그림은 도트 그대로
	_cards_scroll.add_child(_cards)
	_dynamic["build"] = _cards
	build_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, int(DOCK_MARGIN))
	build_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	build_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN


## 도로 카드 3장 (C-083 · C-089)
func _build_road_bar(parent: Control) -> void:
	# 도로 카드 3장 (C-083 · C-089): 흙길 · 나무길 · 돌길, 건설 카드와 같은 틀 · 그림, 도로 도구를 든 동안만
	road_bar = PanelContainer.new()
	road_bar.name = "RoadBar"
	road_bar.visible = false
	road_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # 도로 그림은 도트 그대로
	road_bar.add_theme_stylebox_override("panel", CozyTheme.window(10.0))
	parent.add_child(road_bar)
	var road_row := HBoxContainer.new()
	road_row.add_theme_constant_override("separation", 6)
	road_bar.add_child(road_row)
	for kind: String in scene.terr.rules.road_kinds:
		var card: Button = _card(road_row, String(scene.terr.rules.road_kind_names.get(kind, kind)), RoadArt.card_texture(kind), "route", false, false, func() -> void:
			road_kind = kind
			_sync_road_bar())
		card.name = "RoadCard_" + kind
		card.toggle_mode = true
		_card_look(card, CozyTheme.PAPER2, CARD_FOOT)
		for state: String in ["pressed", "hover_pressed"]:  # 고른 카드 = 노란 바탕 + 장밋빛 테 (C-211)
			card.add_theme_stylebox_override(state, CozyTheme.tile(CozyTheme.LEMON, CozyTheme.ROSE, 7.0))
			_keep_foot(card, state, CARD_FOOT)
		scene.tip_on(card, "road:" + kind, _road_tip.bind(kind))
		road_buttons[kind] = card
	road_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, int(DOCK_MARGIN))
	road_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	road_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN


## 카드 창 높이 = 가장 큰 카드 (아래 줄 있는 카드) + 가로 스크롤바 + 여백 (C-080, 화면 크기와 상관없음)
func card_row_height() -> float:
	var bar_h: float = 0.0
	if _cards_scroll != null:
		bar_h = _cards_scroll.get_h_scroll_bar().get_combined_minimum_size().y
	return CARD_SIZE.y + maxf(bar_h, 8.0) + 4.0


## 카드 창 위 휠: 위 = 왼쪽, 아래 = 오른쪽 (카드 약 1장씩). 지도 확대/축소로 새지 않게 여기서 처리 (C-080)
const WHEEL_STEP: float = 100.0


func _on_cards_wheel(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb == null or not mb.pressed:
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		var dir: float = -1.0 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0
		_cards_scroll.scroll_horizontal = int(_cards_scroll.scroll_horizontal + dir * WHEEL_STEP)
		_cards_scroll.accept_event()


## 마을이 자리를 잡으면 (SLIM_FROM_DAY) 건설 띠를 얇게: 묶음 머리 없이 그림 + 이름만. 카드 창을 열거나 마우스를 올리면 다시 펴짐
const SLIM_FROM_DAY: int = 5
const DOCK_SLIM := Vector2(50, 60)
var _dock_heads: Array[Control] = []
var _dock_near: bool = false


func slim() -> bool:
	return _t.day >= SLIM_FROM_DAY and active != "build" and not _dock_near


## 매 프레임: 마우스가 띠 위에 있나 (접히는 동안 깜빡이지 않게 조금 넉넉히)
func tick_dock() -> void:
	if dock_panel == null or not dock_panel.is_visible_in_tree():
		return
	var near: bool = dock_panel.get_global_rect().grow(6.0).has_point(dock_panel.get_global_mouse_position())
	if near != _dock_near:
		_dock_near = near
		layout_bottom()


## 아래 줄 · 카드 창 자리: 화면 크기에 맞춰 (카드 창은 아이콘 줄 바로 위, 가로는 화면 − 양옆 200까지)
func layout_bottom() -> void:
	if dock_panel == null:
		return
	var view: Vector2 = scene.get_viewport_rect().size
	# 오른쪽 건물 창이 열리면 (C-181) 아래 바를 조금 좁혀 그 왼쪽으로 비킴 → 건물 창은 화면 아래까지
	var side: Control = scene.select_panel
	var side_open: bool = side != null and side.visible
	var narrow: bool = false
	var side_left: float = view.x
	var left_min: float = DOCK_LEFT_MIN
	if side_open:
		side_left = view.x - DOCK_MARGIN - maxf(side.size.x, side.get_combined_minimum_size().x)
		narrow = true
	var full: Vector2 = DOCK_SLIM if slim() else DOCK_BUTTON
	for id: String in _dock_buttons:
		var button: Button = _dock_buttons[id]
		button.custom_minimum_size = full
		button.text = String(button.get_meta("label"))
		button.tooltip_text = String(button.get_meta("label"))
	for head: Control in _dock_heads:
		head.visible = not slim()
	dock_panel.reset_size()
	var dock_w: float = dock_panel.get_combined_minimum_size().x
	if narrow and (view.x - dock_w) / 2.0 + dock_w > side_left - 6.0:  # 칸 폭을 줄여 화면 왼쪽 끝과 건물 창 사이에 맞춤 (44 ~ 62)
		var count: int = _dock_buttons.values().filter(func(b: Button) -> bool: return b.visible).size()
		var fixed: float = dock_w - full.x * count
		var w: float = clampf(floorf((side_left - 6.0 - left_min - fixed) / count), minf(DOCK_BUTTON_NARROW.x, full.x), full.x)
		for button: Button in _dock_buttons.values():
			button.custom_minimum_size = Vector2(w, full.y)
		dock_panel.reset_size()
		dock_w = dock_panel.get_combined_minimum_size().x
	var left: float = (view.x - dock_w) / 2.0
	if side_open and left + dock_w > side_left - 6.0:
		left = maxf(left_min, side_left - 6.0 - dock_w)
	dock_panel.offset_left = left - view.x / 2.0
	dock_panel.offset_right = dock_panel.offset_left + dock_w
	var dock_h: float = dock_panel.get_combined_minimum_size().y
	dock_panel.offset_bottom = -DOCK_MARGIN
	dock_panel.offset_top = -DOCK_MARGIN - dock_h
	var cards_w: float = _cards.get_child_count() * (CARD_SIZE.x + 8.0) + 24.0
	var width: float = clampf(cards_w, 420.0, clampf(view.x - 530.0, 420.0, 900.0))  # 카드 수만큼만 (마을 · 오른쪽 할 일 판을 덜 가리게)
	build_panel.custom_minimum_size.x = width
	build_panel.offset_left = -width / 2.0
	build_panel.offset_right = width / 2.0
	_cards_scroll.custom_minimum_size.y = card_row_height()  # 카드 한 줄 높이 (C-080)
	var panel_h: float = build_panel.get_combined_minimum_size().y
	build_panel.offset_bottom = -DOCK_MARGIN - dock_h - 8.0
	build_panel.offset_top = build_panel.offset_bottom - panel_h
	_sync_road_bar()
	var dock_h2: float = dock_panel.get_combined_minimum_size().y
	var bar_h: float = road_bar.get_combined_minimum_size().y
	road_bar.offset_bottom = -DOCK_MARGIN - dock_h2 - 8.0
	road_bar.offset_top = road_bar.offset_bottom - bar_h


## 도로 카드: 도로 도구일 때만 보임, 고른 카드 노란 바탕, 한 칸 값이 모자라면 흐리게 (글 없음, C-089)
func _sync_road_bar() -> void:
	if road_bar == null:
		return
	road_bar.visible = scene.tool_mode == scene.Mode.ROAD
	for kind: String in road_buttons:
		var card: Button = road_buttons[kind]
		card.set_pressed_no_signal(kind == road_kind)
		card.disabled = road_short(kind)
		var old: Node = card.get_node_or_null("CardFoot")
		if old != null:  # 모자라면 값이 붉게 바뀌게 다시 그림
			card.remove_child(old)
			old.queue_free()
		_card_foot(card, _cost_flow(ClearWork.road_cost(scene.terr, kind)), CARD_FOOT)
	road_bar.reset_size()


## 이 도로 한 칸 값이 모자란가
func road_short(kind: String) -> bool:
	var cost: Dictionary = ClearWork.road_cost(scene.terr, kind)
	for key: String in cost:
		if scene.terr.available(key) < int(cost[key]):
			return true
	return false


## 도로 카드 툴팁 한 줄 (C-089): 「나무길 · 칸마다 나무 1」, 모자라면 비용 빨강
func _road_tip(kind: String) -> String:
	var cost: Dictionary = ClearWork.road_cost(scene.terr, kind)
	var price: String = "칸마다 " + TerritoryLogic.cost_text(cost) if not cost.is_empty() else "무료"
	if road_short(kind):
		price = "[color=#ff7060]%s[/color]" % price
	return "%s · %s" % [String(scene.terr.rules.road_kind_names.get(kind, kind)), price]


## 아래에서 비워 둘 높이 (안내 한 줄 · 급한 일 한 줄이 아이콘 줄 · 카드 창 위에 뜨게)
func bottom_space() -> float:
	if dock_panel == null:
		return 10.0
	var h: float = DOCK_MARGIN + dock_panel.get_combined_minimum_size().y + 8.0
	if build_panel.visible:
		h += build_panel.get_combined_minimum_size().y + 8.0
	if road_bar != null and road_bar.visible:
		h += road_bar.get_combined_minimum_size().y + 8.0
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
static func round_style(button: Button, s: float, big: bool) -> void:
	var pad: float = s * (0.24 if big else 0.26)
	var border: int = 3 if big else 2
	var bg: Color = CozyTheme.PAPER  # 밝은 종이 (C-217)
	button.add_theme_stylebox_override("normal", _box(bg, CozyTheme.WOOD, border, s / 2.0, pad))
	button.add_theme_stylebox_override("hover", _box(bg.lightened(0.5), CozyTheme.HONEY, border, s / 2.0, pad))
	button.add_theme_stylebox_override("pressed", _box(CozyTheme.LEMON, CozyTheme.WOOD, border + 1, s / 2.0, pad))
	button.add_theme_stylebox_override("hover_pressed", _box(CozyTheme.LEMON.lightened(0.3), CozyTheme.WOOD, border + 1, s / 2.0, pad))
	button.add_theme_stylebox_override("disabled", _box(Color(bg, 0.7), CozyTheme.FADED, border, s / 2.0, pad))
	if not big:  # 흰 선 아이콘은 코코아색으로. 큰 동그라미 (영주 얼굴)는 도트 그림이라 그대로
		CozyTheme.ink_button(button, true)


## 지금 고른 칩이 든 묶음의 바탕색
func _chip_tint() -> Color:
	for gi in DOCK_GROUPS.size():
		if (DOCK_GROUPS[gi][1] as Array).has(chip):
			return DOCK_LOOKS[gi][2]
	return CozyTheme.PAPER2


## 건물 카드 하나: 위 그림 · 이름 · 아래 드는 재료. 잠긴 건 흐린 그림 + 자물쇠 + 무엇을 하면 열리는지 (툴팁 없이도 보임)
func _card(box: Container, title: String, tex: Texture2D, fallback: String, locked: bool, disabled: bool, on_press: Callable, foot: float = CARD_FOOT) -> Button:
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
	card.add_theme_font_size_override("font_size", 13)
	card.add_theme_constant_override("v_separation", 2)
	card.add_theme_constant_override("h_separation", 2)
	_card_look(card, _chip_tint(), foot)  # 밝은 카드 (C-211): 바탕 = 지금 칩의 묶음 색
	card.add_theme_color_override("font_disabled_color", CozyTheme.INK2)
	card.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.4 if locked else 0.7))
	if tex == null:
		card.add_theme_color_override("icon_normal_color", CozyTheme.INK)
	card.pressed.connect(on_press)
	box.add_child(card)
	if locked:
		var lock: TextureRect = DayKit.picture(TerritoryHud.icon("lock"), 18.0)
		lock.size = Vector2(18, 18)
		lock.position = Vector2(CARD_SIZE.x - 24, 6)
		lock.modulate = CozyTheme.INK
		lock.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		card.add_child(lock)
	return card


## 카드 바탕: 단추의 그림 · 이름이 아래 칸을 비워 두게 아래 여백을 키움 (같이 쓰는 상자라 복사해서)
static func _card_look(card: Button, tint: Color, foot: float) -> void:
	CozyTheme.style_button(card, tint, 7.0)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		_keep_foot(card, state, foot)


static func _keep_foot(card: Button, state: String, foot: float) -> void:
	var look: StyleBox = card.get_theme_stylebox(state).duplicate()
	look.content_margin_bottom = foot + 6.0
	card.add_theme_stylebox_override(state, look)


## 카드 아래 칸에 붙임 (그림 · 이름은 단추가, 값 · 까닭은 여기)
static func _card_foot(card: Button, inside: Control, height: float) -> void:
	inside.name = "CardFoot"
	card.add_child(inside)
	inside.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	inside.offset_left = 5
	inside.offset_right = -5
	inside.offset_bottom = -6
	inside.offset_top = -6 - height
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	DayKit.let_through(card)


## 드는 재료: 작은 그림 + 수, 모자란 것만 붉게. 공짜면 「무료」
func _cost_flow(cost: Dictionary) -> Control:
	var flow := HFlowContainer.new()
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", 5)
	flow.add_theme_constant_override("v_separation", 0)
	for key: String in cost:
		var n: int = int(cost[key])
		if n <= 0:
			continue
		var cell: HBoxContainer = DayKit.row(1)
		cell.add_child(DayKit.picture(DayKit.goods(key), 16.0))
		cell.add_child(DayKit.text(str(n), 13, CozyTheme.BAD if _t.available(key) < n else CozyTheme.INK))
		flow.add_child(cell)
	if flow.get_child_count() == 0:
		flow.add_child(DayKit.text("무료", 13, CozyTheme.LEAF))
	return flow


## 무엇을 하면 열리는지 (세 줄까지)
static func _lock_words(why: String) -> Label:
	var words: Label = DayKit.text(why.replace(" 열립니다", " 열림"), 13, CozyTheme.INK2, 20.0)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	words.max_lines_visible = 3
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	words.add_theme_constant_override("line_spacing", -2)
	return words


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


## 예전 영지민 패널 (3줄 · 일 현황): 패널에서 떼어 영지민 명단 맨 위로
func _build_static() -> void:
	var people_box: Control = hud.people_rows[0].get_parent()
	var old_panel: Control = people_box.get_parent()
	old_panel.remove_child(people_box)
	old_panel.queue_free()
	scene.people_box = people_box  # 영지민 명단(오른쪽 창) 맨 위에 붙임 (2026-12-08: 영지민 탭 없앰)


## 패널 높이 = 내용 높이 (화면의 70%까지 · 아래 바 위까지, 넘치면 패널 안에서 스크롤)
func _fit_scroll() -> void:
	var limit: float = scene.get_viewport_rect().size.y * 0.7
	limit = minf(limit, scene.get_viewport_rect().size.y - bottom_space() - _scroll.global_position.y - 14.0)  # 건설 바와 안 겹치게 (C-217)
	_scroll.custom_minimum_size.y = minf(_content.get_combined_minimum_size().y, maxf(limit, 120.0))
	panel.reset_size()
	scene.layout_dock_stack.call_deferred()


## 아래 가운데 「지금 가장 급한 일」 한 줄 (parent = UI 층)
func build_urgent(parent: Control) -> void:
	urgent = Button.new()
	urgent.name = "UrgentLine"
	urgent.focus_mode = Control.FOCUS_NONE
	urgent.add_theme_font_size_override("font_size", 13)
	urgent.add_theme_constant_override("icon_max_width", 20)
	urgent.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	urgent.visible = false
	urgent.pressed.connect(_on_urgent)
	parent.add_child(urgent)
	_urgent_more = Button.new()  # 나머지 알림: 「+3」을 누르면 모두 보고 하나를 골라 감
	_urgent_more.name = "UrgentMore"
	_urgent_more.focus_mode = Control.FOCUS_NONE
	_urgent_more.add_theme_font_size_override("font_size", 13)
	_urgent_more.tooltip_text = "알림 모두 보기"
	CozyTheme.style_button(_urgent_more, CozyTheme.PEACH, 2.0)
	_urgent_more.pressed.connect(func() -> void: scene.hud.toggle_popup("alerts", urgent, true, _alerts_popup))
	urgent.add_child(_urgent_more)
	_urgent_more.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	_urgent_more.offset_left = -MORE_W - 4.0
	_urgent_more.offset_right = -4.0
	_urgent_more.offset_top = 4.0
	_urgent_more.offset_bottom = -4.0
	_style_urgent(false, false)


## 아래 바 칩 버튼을 누름 (C-180): 그 칩의 카드 창을 엶, 같은 칩이 열려 있으면 닫음
## 그 건물이 있는 칩을 열어 둠 (C-307, 설계도 알림 카드). 이미 열려 있으면 그대로
func show_building(id: String) -> void:
	for entry: Array in CHIPS:
		if (entry[2] as Array).has(id):
			if active != "build" or chip != entry[0]:
				open_chip(String(entry[0]))
			return


func open_chip(id: String) -> void:
	if active == "build" and chip == id:
		toggle("")
		return
	chip = id
	if active != "build":
		toggle("build")
	else:
		refresh()
	if _cards_scroll != null:
		_cards_scroll.scroll_horizontal = 0  # 칩을 바꾸면 맨 왼쪽부터 (C-080)


## 이 날부터 보임: 첫날엔 집 · 먹거리 · 재료만 (그 밖은 열린 건물이 생긴 날)
const CHIP_FROM: Dictionary = {"road": 2, "demolish": 2, "decor": 3, "blueprint": 3, "monument": 3}
var _chips_open: Dictionary = {}


## 아직 지을 것이 없는 묶음은 숨김. 처음 열리면 한 번 반짝이고, 한 번 보인 것은 계속 보임
func _open_chips() -> void:
	for id: String in _dock_buttons:
		if _chips_open.get(id, false):
			continue
		var on: bool = id in ["house", "food", "material"]
		if not on and (_t.day >= int(CHIP_FROM.get(id, 1)) or (id == "demolish" and (_t.count_built("lumber_yard") > 0 or (not _t.guide_on and not scene.opening_due())))):  # 철거는 첫 벌목장이 서면 (「폐허 철거」 안내), 「혼자 하기」는 처음부터
			on = DOCK_TOOLS.has(id)
			for entry: Array in CHIPS:
				if entry[0] == id:
					on = (entry[2] as Array).any(func(b: String) -> bool:
						var data: BuildingData = TerritoryLogic.building_data(b)
						return data != null and not _t.hides(b) and _t.stage_ok(data) and _t.unlocks.is_open(b) and (not data.blueprint or _t.blueprints.has(b)))
		var button: Button = _dock_buttons[id]
		if on and _chips_open.has(id) and button.is_inside_tree():
			button.modulate = Color(1.7, 1.6, 1.1)
			button.create_tween().tween_property(button, "modulate", Color.WHITE, 1.0)
		_chips_open[id] = on
		button.visible = on
	for gi in DOCK_GROUPS.size():
		var column: Control = dock_panel.find_child("DockGroup_%d" % gi, true, false)
		var any: bool = (DOCK_GROUPS[gi][1] as Array).any(func(id: String) -> bool: return bool(_chips_open.get(id, false)))
		column.visible = any
		if column.get_index() > 0 and column.get_parent().get_child(column.get_index() - 1) is VSeparator:  # 묶음 앞 칸막이도 같이
			(column.get_parent().get_child(column.get_index() - 1) as Control).visible = any and (gi > 1 or bool(_chips_open.get("demolish", false)))


## 칩 버튼 눌림 = 카드 창이 열린 그 칩 · 카드 창 머리 (그림 · 이름 · 지을 수 있는 수)
func _sync_chips() -> void:
	_open_chips()
	for id: String in chip_buttons:
		(chip_buttons[id] as Button).set_pressed_no_signal(active == "build" and id == chip)
	if _panel_title == null or active != "build":
		return
	_panel_icon.texture = _art_of(String(CHIP_ART.get(chip, "house")))
	_panel_title.text = _chip_name(chip)
	var open_n: int = 0
	var all_n: int = 0
	for entry: Array in CHIPS:
		if entry[0] != chip:
			continue
		for b: String in entry[2]:
			var data: BuildingData = TerritoryLogic.building_data(b)
			if data == null or _t.hides(b) or (_t.old_gate and b == "portal") or (data.blueprint and chip != "blueprint" and not _t.blueprints.has(b)):
				continue
			if not _t.unlocks.is_open(b) and not _t.unlocks.is_next(data, _t):
				continue  # 카드 줄에 안 보이는 건물은 세지 않음
			all_n += 1
			if _t.stage_ok(data) and _t.build_lock(b) == "":
				open_n += 1
	_panel_note.text = "지을 수 있는 것 %d / %d" % [open_n, all_n]


func _chip_name(id: String) -> String:
	for entry: Array in CHIPS:
		if entry[0] == id:
			return String(entry[1])
	return id


## 건물 그림 (없으면 칩 지붕 도트)
func _art_of(building_id: String) -> Texture2D:
	var tex: Texture2D = PixelArt.td_building(building_id)
	return tex if tex != null else fallback_art("house")


# ── 열기 · 닫기 ───────────────────────────────────────

## 탭을 엶 (같은 탭이면 닫음, "" = 닫기). 잠긴 탭은 이유만 안내
func toggle(id: String) -> void:
	if id != "" and scene.in_cellar:  # 지하실 지도엔 짓기 · 탭 없음 (C-154)
		return
	if id != "" and id == active:
		id = ""
	if id != "" and lock_reason(id) != "":
		scene.prompt.text = "%s — %s" % [_tab_name(id), lock_reason(id)]
		(tab_buttons[id] as Button).set_pressed_no_signal(false)
		return
	active = id
	if id == "build":
		if scene.tool_mode != scene.Mode.SELECT and scene.tool_mode != scene.Mode.BUILD:
			scene.pick_tool("select")  # 도로 · 철거 도구를 쥔 채 건설 → 도구를 놓음 (아래 줄은 한 번에 하나만)
		scene.call_deferred("guide_first", "first_build")  # 처음 건설 (C-061)
	hud.close_popup()
	refresh()


func open(id: String) -> void:
	if id == "todo":  # 할 일은 탭이 아니라 오른쪽 위 상자 (2026-12-08): 펼침
		TodoSide.open_todos(scene)
		return
	if id == "residents":  # 영지민 명단 (오른쪽 창)
		scene.open_residents("")
		return
	if id == "canteen":  # 음식 부족 → 식당 창 (없으면 건설 카드)
		for b in _t.buildings:
			if b.id == "canteen":
				scene.focus_building(int(b.uid))
				return
		toggle("build")
		return
	if active != id:
		toggle(id)


## 잠긴 탭: 지금은 없음 (동료는 영주 메뉴, C-092). 열 수 있으면 ""
func lock_reason(_id: String) -> String:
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
		if id == "build":  # 건설은 아래 바 칩 버튼 (C-180): 눌림 표시는 _sync_chips
			continue
		var button: Button = tab_buttons[id]
		button.set_pressed_no_signal(id == active)
		var badge: String = _badge(id)
		button.text = entry[1] + (" " + badge if badge != "" else "")
		button.icon = TerritoryHud.icon("lock") if lock_reason(id) != "" else TerritoryHud.icon(entry[2])
		button.tooltip_text = "%s%s" % [entry[1], " — " + lock_reason(id) if lock_reason(id) != "" else ""]
	panel.visible = active != "" and active != "build"
	if build_panel != null:
		build_panel.visible = active == "build"
		_sync_chips()
	for id: String in _pages:
		(_pages[id] as Control).visible = id == active
	if active == "":
		layout_bottom()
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
		"library":
			LibraryPage.new(scene, refresh).fill(dyn as VBoxContainer)
	layout_bottom()
	_refresh_urgent()


## 탭 위 배지 (C-028 2장 표)
func _badge(id: String) -> String:
	match id:
		"build":
			var waiting: int = _t.build_queue().size()
			return "(%d)" % waiting if waiting > 0 else ""
	return ""


## 건설: 고른 칩의 건물 목록 (한 줄 쓸모 · 비용, 잠긴 건 칩마다 1~2개만). 열린 것 먼저, 잠긴 것은 오른쪽 · 무리 안은 CHIPS 순서 (C-304)
func _fill_build(box: Container) -> void:
	var ids: Array = []
	for entry: Array in CHIPS:
		if entry[0] == chip:
			ids = entry[2]
	var open_ids: Array[String] = []
	var locked_ids: Array[String] = []
	for id: String in ids:
		var data: BuildingData = TerritoryLogic.building_data(id)
		if data == null or _t.hides(id) or (_t.old_gate and id == "portal"):  # 지도 능력을 꺼 둔 동안 (C-205) 박쥐 둥지는 목록에 없음
			continue
		if not _t.unlocks.is_open(id) and not _t.unlocks.is_next(data, _t):
			continue  # 열림 사슬 (C-148): 회색 칸은 「다음 고리」만
		if data.blueprint and chip != "blueprint" and not _t.blueprints.has(id):
			continue  # 설계도 칩 밖 설계도 건물 (상점): 설계도가 들어오기 전엔 회색 칸도 없음 (C-177)
		if _t.stage_ok(data) and _t.build_lock(id) == "":
			open_ids.append(id)
		elif locked_ids.size() < LOCKED_SHOWN:
			locked_ids.append(id)
	var foot: float = CARD_FOOT_TWO if open_ids.any(func(id: String) -> bool: return TerritoryLogic.building_data(id).cost().size() > 3) else CARD_FOOT  # 한 줄 안에서는 그림 · 이름 높이가 같게
	for id: String in open_ids + locked_ids:
		var data: BuildingData = TerritoryLogic.building_data(id)
		var locked: bool = locked_ids.has(id)
		var button := _card(box, data.display_name, _art(id), "building-castle", locked, locked or scene.day_done, func() -> void:
			_t.unlocks.fresh.erase(id)  # 새로 열린 기록만 지움 (카드에는 이름만 나옴)
			toggle("")  # 고르면 카드 창은 접힘, 지도엔 미리 보기만 (C-070)
			scene.start_build(id), CARD_FOOT_LOCKED if locked else foot)
		button.name = "BuildItem_" + id
		if locked:
			var why: String = _t.build_lock(id)
			_card_foot(button, _lock_words(why if why != "" else "영지 %d단계에 열림" % data.unlock_stage), CARD_FOOT_LOCKED)
		else:
			_card_foot(button, _cost_flow(data.cost()), foot)
			_card_marks(button, id)
		scene.tip_on(button, "build:" + id, BuildingTip.for_build.bind(_t, data))  # 비용 · 쓸모 · 잠긴 이유는 툴팁에


## 카드 위 작은 표: 왼쪽 지은 수 「×2」 · 오른쪽 새로 열린 것 「새」
func _card_marks(card: Button, id: String) -> void:
	var have: int = _t.buildings.filter(func(b: Dictionary) -> bool: return b.id == id).size()
	if have > 0:
		var count: Label = DayKit.text("×%d" % have, 13, CozyTheme.INK2)
		count.name = "BuiltCount"
		count.position = Vector2(7, 4)
		card.add_child(count)
	if _t.unlocks.fresh.has(id):
		var fresh: PanelContainer = DayKit.badge("새", CozyTheme.LEMON, CozyTheme.ROSE)
		fresh.name = "FreshMark"
		card.add_child(fresh)
		fresh.position = Vector2(CARD_SIZE.x - 32, 4)
	DayKit.let_through(card)


## 계획: 맨 위에 최근 사건 3줄 (할 일 칸 · 경고 묶음은 옮겨 온 그대로 아래에)
# ── 「지금 가장 급한 일」 ─────────────────────────────

## 가장 급한 것 하나 + 나머지 수 (C-028 3장 순서). 없으면 {}
func urgent_items() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var book: ResidentBook = _t.book
	var starving: int = book.people.filter(func(p: Dictionary) -> bool: return _t.hunger_stage(p) == 2).size()
	if starving > 0 or _t.food_short():  # 재료까지 센 까닭 (C-307)
		var why: PackedStringArray = [WorkReport.food_short_text(_t)] if _t.food_short() else []
		if starving > 0:
			why.append("굶주림 %d명" % starving)
		list.append({"text": " · ".join(why), "tab": "canteen"})
	var eve: String = RaidEve.line(scene.the_run)
	if eve != "":  # 오늘 저녁 남작의 선발대: 무엇보다 먼저
		list.push_front({"text": eve, "tab": "build" if _t.defense_ready() else "", "raid": true})
	var left: int = _t.secret.crusade_minutes_left()
	if left >= 0:  # 교단의 진격 예고 (C-057)
		list.append({"text": "교단 도착까지 %d시간%s" % [ceili(left / 60.0), " · 방어 시설을 손보세요" if _t.defense_ready() else ""], "tab": "build" if _t.defense_ready() else ""})
	var callers: int = _t.gate.waiting()
	if callers > 0:  # 면접 종 (C-220): 누르면 카메라가 종으로
		var soon: Dictionary = _t.gate.leaving_soon()  # 곧 떠날 사람 (C-296)
		var what: String = "갈림길 종을 누르세요" if soon.is_empty() else "%d명이 %s에 떠납니다" % [int(soon.people), TerritoryLogic.clock_text(int(soon.until) % 1440)]
		list.append({"text": "면접 볼 사람 %d명 · %s" % [callers, what], "tab": "", "bell": true})
	var homeless: int = book.homeless().size()
	if homeless > 0 and _t.minute >= 900:
		list.append({"text": "노숙 %d명 · 오늘 밤 지붕이 필요해요" % homeless, "tab": "", "filter": "homeless"})
	for w: Dictionary in WorkReport.work_status(_t):
		if w.id in ["no_owner", "idle", "waiting"]:
			list.append({"text": "%s %d" % [w.text, int(w.count)], "tab": "build" if w.id == "waiting" else "residents", "warning": w})
	for w: Dictionary in WorkReport.warnings(_t):
		if String(w.id).begins_with("full_"):
			list.append({"text": String(w.text), "tab": "build", "warning": w})
	for w: Dictionary in WorkReport.craft_notices(_t):  # 가공 주문 끝 알림 (C-077): ✓, 누르면 그 건물
		list.append({"text": String(w.text), "tab": "", "warning": w, "notice": true})
	if homeless > 0 and _t.minute < 900:
		list.append({"text": "노숙 %d명 · 오늘 밤 지붕이 필요해요" % homeless, "tab": "", "filter": "homeless"})
	if _t.quest_board.fresh and _t.quest_board.is_up() and not TerritoryRules.act_off("board_news"):  # 새 쪽지 (C-336): 누르면 의뢰 게시판 창
		list.append({"text": QuestBoard.NEW_LINE, "tab": "", "quests": true, "plain": true})
	if _t.research.any_startable(_t):  # 지하 연구 (C-154): 연구가 없고 「연구하기」가 초록인 칸이 있으면
		list.append({"text": "세바스가 지하에서 놀고 있어요", "tab": "", "research": true})
	var rise: String = stage_progress()
	if rise != "":  # 승급 진행 (C-148): 대장간을 처음 지은 뒤 맨 아래, 누르면 영주 집
		list.append({"text": rise, "tab": "", "castle": true, "progress": true})
	return list


## 알림의 그림: 무슨 일인지 글을 읽기 전에 보이게
static func alert_icon(item: Dictionary) -> Texture2D:
	if item.has("raid") or String(item.text).begins_with("교단"):
		return QuestLook.icon("sword")
	if item.get("notice", false):
		return QuestLook.icon("tick")
	for pair: Array in [["bell", "servants"], ["quests", "orders"], ["research", "mana_lantern"], ["castle", "royal_medal"]]:
		if item.has(pair[0]):
			return PixelArt.icon(pair[1])
	match String(item.get("tab", "")):
		"canteen":
			return PixelArt.icon("food")
		"residents":
			return PixelArt.icon("servants")
		"build":
			return PixelArt.icon("material" if String((item.get("warning", {}) as Dictionary).get("id", "")).begins_with("full_") else "repair")
	return PixelArt.icon("house" if String(item.get("filter", "")) == "homeless" else "orders")


## 「+n」을 누르면 뜨는 알림 목록: 그림 · 한 줄, 누르면 그곳으로
func _alerts_popup(box: VBoxContainer) -> void:
	scene.hud.popup_title(box, "알림")
	for item: Dictionary in urgent_items():
		var b: Button = DayKit.button(String(item.text), "plain", func() -> void:
			scene.hud.close_popup()
			_go(item))
		b.icon = alert_icon(item)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_constant_override("icon_max_width", 20)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.custom_minimum_size = Vector2(260, 30)
		b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		(b.get_theme_stylebox("normal") as StyleBox).set_content_margin_all(7.0)
		box.add_child(b)


## 선발대는 빨간 줄. more = 오른쪽에 「+n」 자리를 비움
func _style_urgent(red: bool, more: bool) -> void:
	_urgent_red = red
	CozyTheme.style_button(urgent, CozyTheme.BAD if red else CozyTheme.LEMON, 7.0)
	if red:
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			urgent.add_theme_color_override(state, CozyTheme.PAPER)
	if more:
		for state: String in ["normal", "hover", "pressed"]:
			var look: StyleBox = urgent.get_theme_stylebox(state).duplicate()
			look.content_margin_right = MORE_W + 12.0
			urgent.add_theme_stylebox_override(state, look)
	_urgent_more.visible = more


## 승급 진행 한 줄 「승급: 영지민 12/20 · 피 40/100 · 경계 강적 0/1」 (모자란 것만) (C-148, 대장간 첫 완공 뒤 · 더 오를 단계가 있을 때). 아니면 ""
func stage_progress() -> String:
	var cost: Dictionary = BuildingLevels.stage_up_cost(_t)
	if not _t.unlocks.stage_line or cost.is_empty():
		return ""
	var parts: PackedStringArray = []
	for n: Dictionary in BuildingLevels.stage_up_needs(_t):  # 모자란 것만 (C-202: 조건이 늘어 줄이 길어짐)
		if not n.ok:
			parts.append("%s %d/%d" % [n.name, n.have, n.want])
	if parts.is_empty():
		return "승급할 수 있어요"
	return "승급: " + " · ".join(parts)


func _refresh_urgent() -> void:
	if urgent == null:
		return
	var list: Array[Dictionary] = urgent_items()
	urgent.visible = not list.is_empty() and not scene.day_done and not scene.in_cellar  # 안내 한 줄과 같이 떠도 쌓기 줄에서 따로 (C-102) · 지하실엔 없음
	if list.is_empty():
		_urgent_item = {}
		return
	if _urgent_red != list[0].has("raid") or _urgent_more.visible != (list.size() > 1):
		_style_urgent(list[0].has("raid"), list.size() > 1)
	_urgent_more.text = "+%d" % (list.size() - 1)
	_urgent_item = list[0]
	urgent.icon = alert_icon(list[0])
	urgent.text = String(list[0].text)
	scene.layout_dock_stack()  # 자리는 쌓기 줄이 정함 (C-102)


## 급한 일을 누름: 관련 탭을 열고 그곳으로 (경고와 같은 바로 가기)
func _on_urgent() -> void:
	if not _urgent_item.is_empty():
		_go(_urgent_item)


func _go(item: Dictionary) -> void:
	open(String(item.get("tab", "")))
	if item.has("research"):
		scene.enter_cellar(true)
	elif item.has("bell"):
		scene.focus_bell()
	elif item.has("quests"):
		scene.select_castle_quests()
	elif item.has("castle"):
		scene.select_castle()
	elif item.has("warning"):
		scene.on_warning(item.warning)
	elif item.has("filter"):
		scene.open_residents(String(item.filter))


## 카드 그림: 도트 그림이 있으면 그것, 없으면 칩 색 작은 집
func _art(id: String) -> Texture2D:
	var tex: Texture2D = PixelArt.td_building(id)
	return tex if tex != null else fallback_art(chip)
