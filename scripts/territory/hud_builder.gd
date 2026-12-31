class_name HudBuilder
extends RefCounted
## 영지 화면의 판을 처음 한 번 만듦


static func build_ui(scene: TerritoryScene) -> void:
	scene.prefs.load(scene.prefs_path)
	var background := ColorRect.new()
	background.color = Color(0.04, 0.05, 0.06)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.add_child(background)
	_map_layers(scene)
	# 그 위에 떠 있는 UI 층 (빈 곳은 IGNORE라 클릭이 지도로)
	var layer := CanvasLayer.new()
	layer.layer = 2
	scene.add_child(layer)
	scene.ui_root = Control.new()
	scene.ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(scene.ui_root)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	scene.ui_root.add_child(margin)
	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 6)
	margin.add_child(root)
	# 위: ① 영지민 패널 · ② 자원 바 · ③ 날짜·시간 · ⑤ 성 문장 (screens.md ⑧-1)
	scene.hud = TerritoryHud.new(scene)
	scene.hud.build_top(root)
	# 가운데: 왼쪽 ⑧ 할 일 · ⑨ 경고 | (지도가 보이는 빈 곳) | 오른쪽 ⑦ 선택 창
	var middle := HBoxContainer.new()
	scene.middle = middle
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 8)
	root.add_child(middle)
	# 왼쪽 줄은 길어져도 아래 도구 바를 밀지 않게 잘라 냄 (넘치면 아래가 가려짐, 휠은 지도로)
	var left_clip := ScrollContainer.new()
	left_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_clip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_clip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	left_clip.custom_minimum_size = Vector2(320, 0)
	left_clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_child(left_clip)
	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.custom_minimum_size = Vector2(320, 0)
	left.add_theme_constant_override("separation", 6)
	left_clip.add_child(left)
	_todo_panel(scene)
	scene.warn_box = VBoxContainer.new()
	scene.warn_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.warn_box.add_theme_constant_override("separation", 3)
	scene.warn_box.visible = false  # 경고 묶음은 화면에 안 보임 (2026-12-08: 「지금 가장 급한 일」 한 줄로), 바로 가기 계산용으로만 둠
	left.add_child(scene.warn_box)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	middle.add_child(gap)
	# 오른쪽 줄: 할 일 (위) · 선택 창 (아래)
	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_theme_constant_override("separation", 6)
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	middle.add_child(right)
	right.add_child(scene.todo_panel)
	_select_panel(scene, right)
	_notices(scene)
	scene.bar_now = scene.hud.build_bottom(root)
	# C-028: 왼쪽 위 대분류 탭 + 패널 하나 (할 일 칸 · 경고 · 영지민 패널 · 도구 바를 탭 안으로), 아래 도구 바 · 영주 집 문장은 숨김
	scene.tabs = TerritoryTabs.new(scene, scene.hud)
	scene.tabs.build(left)
	(scene.bar_now.get_parent().get_parent() as CanvasItem).visible = false
	scene.hud.crest.visible = false
	scene.tabs.build_urgent(scene.ui_root)
	scene.tabs.build_dock(scene.ui_root)  # 아래 가운데: 둥근 아이콘 줄 + 건설 카드 창 (2026-12-08)
	scene.shade_now = ColorRect.new()  # 가운데 창이 열리면 뒤의 지도 · 할 일 상자를 어둡게 (누르는 것은 안 막음)
	scene.shade_now.name = "WindowShade"
	scene.shade_now.color = Color(0.05, 0.02, 0.1, 0.0)
	scene.shade_now.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.shade_now.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.ui_root.add_child(scene.shade_now)
	scene.lord_menu = LordMenu.new(scene)  # 왼쪽 위 「영주」 탭 (C-092 · C-218)
	scene.ui_root.add_child(scene.lord_menu)
	scene.tabs.refresh()
	var guide_layer := CanvasLayer.new()
	guide_layer.layer = 10
	scene.add_child(guide_layer)
	scene.guide_flow = TerritoryGuide.new()
	guide_layer.add_child(scene.guide_flow)
	scene.guide_flow.setup(scene)
	_center_windows(scene)
	_tip(scene)
	scene.set_mode(TerritoryScene.Mode.SELECT)


## 할 일 상자: 분홍 머리 (접기 · 배지 · 일지) + 줄이 들어갈 칸
static func _todo_panel(scene: TerritoryScene) -> void:
	scene.todo_panel = TerritoryScene.overlay_panel()
	scene.todo_panel.name = "TodoPanel"
	scene.todo_panel.add_theme_stylebox_override("panel", CozyTheme.window(8.0))  # 밝은 종이 상자 (C-211)
	scene.todo_panel.size_flags_horizontal = Control.SIZE_SHRINK_END  # 오른쪽 위 시계 아래 (2026-12-08, 예전 계획 탭)
	var todo_inner := VBoxContainer.new()
	todo_inner.custom_minimum_size = Vector2(TerritoryHud.SIDE_INNER, 0)  # 위 시계 상자와 같은 너비
	scene.todo_panel.add_child(todo_inner)
	scene.todo_toggle = Button.new()
	scene.todo_toggle.flat = true
	scene.todo_toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
	scene.todo_toggle.focus_mode = Control.FOCUS_NONE
	scene.todo_toggle.add_theme_font_size_override("font_size", 14)
	CozyTheme.ink_button(scene.todo_toggle)
	scene.todo_toggle.tooltip_text = "누르면 접기 · 펼치기"
	scene.todo_toggle.pressed.connect(func() -> void:
		scene.set_pref("todo_open", not scene.pref("todo_open", true))
		TodoSide.refresh_todos(scene))
	var todo_head := HBoxContainer.new()
	var head_panel := PanelContainer.new()  # 머리 띠: 분홍 (C-211). 머리를 누르면 상자가 머리 한 줄로 접힘
	head_panel.name = "TodoHead"
	var head_style: StyleBoxTexture = CozyTheme.tile(CozyTheme.PINK, CozyTheme.edge(CozyTheme.PINK), 2.0)
	head_style.content_margin_left = 8
	head_panel.add_theme_stylebox_override("panel", head_style)
	head_panel.add_child(todo_head)
	todo_inner.add_child(head_panel)
	todo_head.add_theme_constant_override("separation", 6)
	todo_head.add_child(CozyTheme.mark_rect("heart", CozyTheme.ROSE))
	todo_head.add_child(scene.todo_toggle)
	var badge := PanelContainer.new()  # 「감찰 D-2」 「✦ 3」 (C-208)
	badge.name = "TodoBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var badge_style: StyleBoxTexture = CozyTheme.tile(CozyTheme.PAPER, CozyTheme.ROSE, 1.0)
	badge_style.content_margin_left = 7
	badge_style.content_margin_right = 7
	badge.add_theme_stylebox_override("panel", badge_style)
	scene.todo_badge = Label.new()
	scene.todo_badge.add_theme_font_size_override("font_size", 13)
	scene.todo_badge.add_theme_color_override("font_color", CozyTheme.ROSE)
	badge.add_child(scene.todo_badge)
	todo_head.add_child(badge)
	var head_gap := Control.new()
	head_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	todo_head.add_child(head_gap)
	scene.journal_button = Button.new()  # 일지 창 (C-141): 새 서브가 생기면 점
	scene.journal_button.name = "JournalButton"
	scene.journal_button.text = "일지"
	scene.journal_button.flat = true
	scene.journal_button.focus_mode = Control.FOCUS_NONE
	scene.journal_button.tooltip_text = "일지 (J) — 메인 · 서브 퀘스트"
	scene.journal_button.add_theme_font_size_override("font_size", 13)
	CozyTheme.ink_button(scene.journal_button)
	scene.journal_button.pressed.connect((func() -> void: TownWindows.open_journal(scene)))
	todo_head.add_child(scene.journal_button)
	scene.todo_box = VBoxContainer.new()
	scene.todo_box.add_theme_constant_override("separation", 3)
	todo_inner.add_child(scene.todo_box)


## 선택 창: 닫기 · 스크롤 되는 내용 · 아래 고정 줄, 그리고 칸 「+」 목록
static func _select_panel(scene: TerritoryScene, right: Control) -> void:
	scene.select_panel = TerritoryScene.overlay_panel()
	scene.style_select_panel()
	scene.select_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	scene.select_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	scene.select_panel.visible = false
	right.add_child(scene.select_panel)
	scene.picker = SeatPicker.new(scene)
	scene.add_child(scene.picker)
	var select_inner := VBoxContainer.new()
	scene.select_panel.add_child(select_inner)
	var close := Button.new()
	close.text = "✕"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	close.tooltip_text = "닫기 (Esc · 빈 땅 클릭)"
	close.pressed.connect(scene.close_selection)
	select_inner.add_child(close)
	scene.select_close = close
	scene.select_scroll = ScrollContainer.new()
	scene.select_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scene.select_scroll.custom_minimum_size = Vector2(340, 0)
	select_inner.add_child(scene.select_scroll)
	scene.side_box = VBoxContainer.new()
	scene.side_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scene.side_box.add_theme_constant_override("separation", 6)
	scene.select_scroll.add_child(scene.side_box)
	scene.select_foot = HBoxContainer.new()  # 건물 창 맨 아래 고정: 이동 · 업그레이드 · 철거 (C-181, 스크롤 밖)
	scene.select_foot.name = "SelectFoot"
	scene.select_foot.add_theme_constant_override("separation", 6)
	scene.select_foot.visible = false
	select_inner.add_child(scene.select_foot)


## 도구 바 위에 떠 있는 안내 한 줄 · 새 건물이 열렸다는 세바스 말풍선
static func _notices(scene: TerritoryScene) -> void:
	# 아래: 안내 한 줄 (몇 초 뒤 사라짐) · ④ 사건 기록 · ⑥ 도구 바
	scene.prompt_panel = TerritoryScene.overlay_panel()
	scene.prompt_panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.WOOD, 6.0))
	scene.prompt_panel.visible = false
	scene.prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.ui_root.add_child(scene.prompt_panel)  # 줄 배치 밖: 도구 바 바로 위에 떠 있음 (생겼다 사라져도 배치가 안 흔들리게)
	scene.prompt = Label.new()
	scene.prompt.add_theme_font_size_override("font_size", 13)
	scene.prompt.add_theme_color_override("font_color", CozyTheme.INK)
	scene.prompt_panel.add_child(scene.prompt)
	scene.unlock_bubble = TerritoryScene.overlay_panel()  # 열림 사슬 세바스 한 줄 (C-148): 쌓기 줄에 올라감
	scene.unlock_bubble.name = "UnlockBubble"
	scene.unlock_bubble.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 6.0))
	scene.unlock_bubble.visible = false
	scene.unlock_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.ui_root.add_child(scene.unlock_bubble)
	var bubble_text := Label.new()
	bubble_text.add_theme_font_size_override("font_size", 13)
	bubble_text.add_theme_color_override("font_color", CozyTheme.INK)
	scene.unlock_bubble.add_child(bubble_text)
	scene.dock_extras.append(scene.unlock_bubble)


## 가운데 창: 보고 · 면접 · 결산, 포탈, 사람 목록
static func _center_windows(scene: TerritoryScene) -> void:
	# 가운데 큰 창: 보고 · 포탈
	scene.report_veil = Control.new()
	scene.report_veil.name = "ReportVeil"
	scene.report_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.report_veil.visible = false
	scene.ui_root.add_child(scene.report_veil)
	scene.report_panel = PanelContainer.new()  # 보고 · 사건 · 면접 · 결산 창: 밝은 종이 (C-217)
	scene.report_panel.theme = CozyTheme.theme()
	scene.report_panel.add_theme_stylebox_override("panel", CozyTheme.window(12.0))
	scene.report_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	scene.report_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	scene.report_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	scene.report_panel.visible = false
	scene.report_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 버튼만 받음. 뒤를 누르는 것은 ReportVeil이 막음
	scene.ui_root.add_child(scene.report_panel)
	scene.report_box = VBoxContainer.new()
	scene.report_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.report_box.custom_minimum_size = Vector2(520, 0)
	scene.report_box.visible = false
	scene.report_panel.add_child(scene.report_box)
	scene.portal_box = PanelContainer.new()
	scene.portal_box.theme = CozyTheme.theme()  # 넘친 물건 · 동료 고르기 창도 밝은 종이 (C-216)
	scene.portal_box.add_theme_stylebox_override("panel", CozyTheme.window(18.0))
	scene.portal_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	scene.portal_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	scene.portal_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	scene.portal_box.custom_minimum_size = Vector2(400, 0)
	scene.portal_box.z_index = 20
	scene.portal_box.visible = false
	scene.ui_root.add_child(scene.portal_box)
	scene.manager = ResidentManager.new(scene)  # 영지민 관리창 (C-107): 가운데 큰 창
	scene.ui_root.add_child(scene.manager)


## 마우스를 댄 것의 설명 상자: 맨 위, 마우스를 막지 않음
static func _tip(scene: TerritoryScene) -> void:
	# 건물 툴팁 (C-011): 맨 위, 마우스를 막지 않음
	scene.tip_now = TerritoryScene.overlay_panel(0.94)
	scene.tip_now.theme = CozyTheme.theme()  # 밝은 종이 (C-217): 글 속 색은 ink_bbcode가 바꿈
	scene.tip_now.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.WOOD, 8.0))
	scene.tip_now.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.tip_now.z_index = 30
	scene.tip_now.visible = false
	scene.tip_label = RichTextLabel.new()
	scene.tip_label.bbcode_enabled = true
	scene.tip_label.fit_content = true
	scene.tip_label.scroll_active = false
	scene.tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scene.tip_label.custom_minimum_size = Vector2(320, 0)
	scene.tip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.tip_label.add_theme_font_size_override("normal_font_size", 12)
	scene.tip_label.add_theme_font_size_override("bold_font_size", 14)
	scene.tip_now.add_child(scene.tip_label)
	scene.ui_root.add_child(scene.tip_now)


## 지도 세 겹: 땅 · 지하실 · 사람
static func _map_layers(scene: TerritoryScene) -> void:
	# 지도: 창 전체 (C-006)
	scene.grid_view = GridView.new()
	scene.grid_view.scene = scene
	scene.grid_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.add_child(scene.grid_view)
	scene.cellar = CellarView.new()  # 지하실 지도 (C-154): 영지 지도와 같은 자리, 들어갈 때만 보임
	scene.cellar.name = "CellarView"
	scene.cellar.setup(scene.terr.research, scene.terr.castle)
	scene.cellar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.cellar.visible = false
	scene.cellar.object_pressed.connect(scene.on_cellar_object)
	scene.add_child(scene.cellar)
	scene.people = PeopleLayer.new()
	scene.people.scene = scene
	scene.people.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.people.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.grid_view.add_child(scene.people)
	scene.eve = RaidEve.new(scene)
	scene.add_child(scene.eve)
	scene.add_child(scene.building_sounds)
