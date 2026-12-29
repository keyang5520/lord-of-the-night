class_name MaterialLink
extends RefCounted
## 모자란 재료 글자 = 누르면 공급처 창 (resources.md 2-4). 비용이 나오는 모든 화면이 같이 씀.
## 창은 공용 확인 창 (ConfirmBox)이라 어느 창 위에서나 뜨고 Esc로 그 창만 닫힘


## 재료 한 칸: 모자라면 밑줄 친 빨간 단추, 넉넉하면 그냥 글자. more = 표에 없는 공급처 글 (전용 아이템의 핵심 재료)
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


## 공급처 창: 「나무 3 / 12」 · 얻는 곳 모두 · 밤 재료면 [밤 지도에서 보기]
static func ask(t: TerritoryLogic, key: String, have: int, want: int, more: String = "") -> void:
	var scene: TerritoryScene = (Engine.get_main_loop() as SceneTree).current_scene as TerritoryScene
	var bright: bool = scene != null and scene.bright_windows()
	var list := VBoxContainer.new()
	list.name = "MaterialSources"
	list.add_theme_constant_override("separation", 6)
	var rows: Array[Array] = [["밤", more, true]] as Array[Array] if more != "" else MaterialSources.lines(t, key)
	var ink: Color = CozyTheme.INK if bright else MoonTheme.INK
	var pale: Color = CozyTheme.INK2 if bright else MoonTheme.INK2
	for r: Array in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		if String(r[0]) != "":
			var color: Color = (CozyTheme.GRAPE if bright else MoonTheme.SILVER_HI) if r[0] == "밤" else (CozyTheme.LEAF if bright else MoonTheme.DONE)
			row.add_child(_line(String(r[0]), color, 20.0))
		row.add_child(_line(String(r[1]), ink if r[2] else pale, 370.0))
		list.add_child(row)
	var opts: Dictionary = {"extra": [list], "width": 440, "no_text": "닫기", "yes_text": "밤 지도에서 보기", "yes_name": "MaterialMap"}
	opts["no_only"] = more != "" or not _on_map(scene, t, key)
	var name: String = key if more != "" else MaterialSources.title(key)
	ConfirmBox.ask("%s %d / %d · 얻는 곳" % [name, have, want], [], func() -> void: TownWindows.open_material_map(scene, key, want), Callable(), opts)


static func _line(text: String, color: Color, width: float) -> Label:
	var line := Label.new()
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(width, 0)
	line.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_theme_font_size_override("font_size", 14)
	line.add_theme_color_override("font_color", color)
	return line


## 밤 지도에 보일 것이 있나: 연구 재료처럼 방향이 정해진 것은 늘 (아직이면 갈 쪽을 화살표로), 나머지는 밝힌 칸에 자리가 있을 때만
static func _on_map(scene: TerritoryScene, t: TerritoryLogic, key: String) -> bool:
	if scene == null or scene.the_run == null or not scene.the_run.day_map_open() or is_instance_valid(scene.day_map):
		return false
	if not MaterialSources.from_night(key) or MaterialSources.later_act(key) or MaterialSources.OTHER_TITLES.has(key):
		return false
	return t.rules.material_dir.has(key) or not scene.the_run.day_map().material_sites(key).is_empty()
