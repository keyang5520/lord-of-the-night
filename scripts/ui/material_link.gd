class_name MaterialLink
extends RefCounted
## 모자란 재료 = 누르면 공급처 창 (resources.md 2-4). 비용이 나오는 모든 화면이 같이 씀.
## 그림 칸 (tile: 연구 · 대장간)과 글자 (cell: 좁은 줄) 두 모양. 창은 공용 확인 창 (ConfirmBox)이라 어느 창 위에서나 뜨고 Esc로 그 창만 닫힘


## 재료 그림 칸: [그림] 이름 / 가진 수 / 드는 수. 모자라면 붉은 단추 (누르면 얻는 곳), 넉넉하면 초록 칸. bright = 낮의 종이 위 · tex = 따로 줄 그림
static func tile(t: TerritoryLogic, key: String, have: int, want: int, bright: bool = true, more: String = "", tex: Texture2D = null) -> Control:
	var short: bool = have < want
	var words: String = key if more != "" else MaterialSources.title(key)
	var panel: Control
	var look: StyleBox
	if bright:
		var tint: Color = CozyTheme.PINK if short else CozyTheme.MINT
		look = CozyTheme.tile(tint, CozyTheme.edge(tint), 5.0)
	else:
		look = MoonTheme.box(Color("3a1a28") if short else Color("1d3530"), MoonTheme.BLOOD if short else Color(MoonTheme.DONE, 0.6), 2, 5.0)
	if short:
		var b := Button.new()
		b.name = "Mat_" + key
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = "누르면 얻는 곳"
		b.pressed.connect(func() -> void: ask(t, key, have, want, more))
		var lit: StyleBox = CozyTheme.tile(CozyTheme.PINK.lightened(0.4), CozyTheme.WOOD, 5.0) if bright else MoonTheme.box(Color("5a2438"), MoonTheme.BLOOD_HI, 2, 5.0)
		for state: String in ["normal", "pressed", "focus"]:
			b.add_theme_stylebox_override(state, look)
		b.add_theme_stylebox_override("hover", lit)
		panel = b
	else:
		panel = PanelContainer.new()
		panel.add_theme_stylebox_override("panel", look)
		panel.tooltip_text = "%s %d개 필요 (가진 수 %d)" % [words, want, have]
	panel.custom_minimum_size = Vector2(132, 46)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := DayKit.row(6)
	if short:
		line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 5)
	panel.add_child(line)
	line.add_child(DayKit.picture(tex if tex != null else DayKit.goods(key), 32.0))
	var col := DayKit.column(-3)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(col)
	var title := DayKit.text(words, DayKit.NOTE, CozyTheme.INK if bright else MoonTheme.INK)
	title.name = "Title"
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(title)
	var bad: Color = CozyTheme.BAD if bright else MoonTheme.BLOOD_HI
	var count := DayKit.text("%d / %d" % [have, want], DayKit.BODY, bad if short else (CozyTheme.INK2 if bright else MoonTheme.INK2))
	count.name = "Count"
	col.add_child(count)
	DayKit.let_through(panel)
	return panel


## 재료 글자 한 칸: 모자라면 밑줄 친 빨간 단추, 넉넉하면 그냥 글자. more = 표에 없는 공급처 글 (전용 아이템의 핵심 재료)
static func cell(t: TerritoryLogic, key: String, text: String, have: int, want: int, size: int, fine: Color, bad: Color, more: String = "") -> Control:
	if have >= want:
		var label := Label.new()
		label.text = text
		label.add_theme_font_size_override("font_size", size)
		label.add_theme_color_override("font_color", fine)
		return label
	var b := LinkButton.new()
	b.name = "Mat_" + key
	b.text = text
	b.underline = LinkButton.UNDERLINE_MODE_ALWAYS
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "누르면 얻는 곳"
	b.add_theme_font_size_override("font_size", size)
	for state: String in ["font_color", "font_pressed_color"]:
		b.add_theme_color_override(state, bad)
	for state: String in ["font_hover_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, bad.lightened(0.25))
	b.pressed.connect(func() -> void: ask(t, key, have, want, more))
	return b


## 공급처 창: 큰 그림과 모은 막대 · 얻는 곳 모두 (해 = 낮 · 달 = 밤) · 밤 재료면 [밤 지도에서 보기]
static func ask(t: TerritoryLogic, key: String, have: int, want: int, more: String = "") -> void:
	var scene: TerritoryScene = (Engine.get_main_loop() as SceneTree).current_scene as TerritoryScene
	var bright: bool = scene != null and scene.bright_windows()
	var name: String = key if more != "" else MaterialSources.title(key)
	var top := DayKit.row(12)
	if more == "" and not MaterialSources.OTHER_TITLES.has(key):
		top.add_child(DayKit.picture(DayKit.goods(key), 48.0))
	var words := DayKit.column(4)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(words)
	words.add_child(DayKit.text("%d개 더 있어야 합니다" % (want - have) if have < want else "충분합니다", DayKit.NOTE, (CozyTheme.BAD if bright else MoonTheme.BLOOD_HI) if have < want else (CozyTheme.GOOD if bright else MoonTheme.DONE)))
	words.add_child(DayKit.bar(have, want, CozyTheme.LEAF if bright else MoonTheme.DONE))
	var list := DayKit.column(8)
	list.name = "MaterialSources"
	var rows: Array[Array] = [["밤", more, true]] as Array[Array] if more != "" else MaterialSources.lines(t, key)
	for r: Array in rows:
		list.add_child(source_row(r, bright, 360.0))
	var opts: Dictionary = {"extra": [top, list], "width": 440, "no_text": "닫기", "yes_text": "밤 지도에서 보기", "yes_name": "MaterialMap"}
	opts["no_only"] = more != "" or not _on_map(scene, t, key)
	ConfirmBox.ask("%s %d / %d · 얻는 곳" % [name, have, want], [], func() -> void: TownWindows.open_material_map(scene, key, want), Callable(), opts)


## 얻는 곳 한 줄 (MaterialSources.lines의 줄): 해 · 달 그림 + 글. 아직 못 쓰는 길은 흐리게
static func source_row(r: Array, bright: bool, width: float) -> Control:
	var row := DayKit.row(8)
	if String(r[0]) != "":
		var pic := DayKit.picture(PixelArt.texture("vault", "moon" if r[0] == "밤" else "sun"), 16.0)
		pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		pic.custom_minimum_size.y = 20.0
		row.add_child(pic)
	var open: bool = r[2]
	var ink: Color = (CozyTheme.INK if open else CozyTheme.INK2) if bright else (MoonTheme.INK if open else MoonTheme.INK2)
	row.add_child(DayKit.text(String(r[1]), DayKit.NOTE, ink, width))
	return row


## 밤 지도에 보일 것이 있나: 연구 재료처럼 방향이 정해진 것은 늘 (아직이면 갈 쪽을 화살표로), 나머지는 밝힌 칸에 자리가 있을 때만
static func _on_map(scene: TerritoryScene, t: TerritoryLogic, key: String) -> bool:
	if scene == null or scene.the_run == null or not scene.the_run.day_map_open() or is_instance_valid(scene.day_map):
		return false
	if not MaterialSources.from_night(key) or MaterialSources.later_act(key) or MaterialSources.OTHER_TITLES.has(key):
		return false
	return t.rules.material_dir.has(key) or not scene.the_run.day_map().material_sites(key).is_empty()
