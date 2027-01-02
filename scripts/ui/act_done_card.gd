class_name ActDoneCard
extends PanelContainer
## 「1막 완료」의 그림 줄: 서약한 동료의 얼굴과 켜진 등 · 내가 한 말 · 요나스. 글은 LieThread · EndingText가 만든 것을 그대로 씀, 보이기만.

const FACE := Vector2(92, 92)
const MATES: Array[String] = ["h_bram", "h_brann", "h_kas", "h_sera", "h_elin"]


## fate = 남작의 끝 (없으면 "") · lines = [내가 한 말, 마신 나그네 …, 요나스의 끝 (있으면)]
func setup(run: RunState, head: String, fate: String, lines: PackedStringArray) -> ActDoneCard:
	name = "ActDoneCard"
	theme = MoonTheme.theme()
	add_theme_stylebox_override("panel", MoonTheme.talk(18.0))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var title: Label = _words("피의 깃발", GameTheme.GOLD, 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	GameTheme.title(title, 24)
	box.add_child(title)
	var sub: Label = _words(head, MoonTheme.INK2, 15)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	var wide := HBoxContainer.new()
	wide.add_theme_constant_override("separation", 22)
	box.add_child(wide)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	wide.add_child(left)
	var mates := HBoxContainer.new()
	mates.add_theme_constant_override("separation", 8)
	left.add_child(mates)
	var lit: int = 0
	for named: String in MATES:
		var on: bool = run.rescue_log.oath_done.has(named)
		lit += int(on)
		mates.add_child(_mate(named, on))
	var count: Label = _words("켠 등 %d / %d" % [lit, MATES.size()], Color("ff8a7a"), 15)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(count)
	wide.add_child(VSeparator.new())
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 10)
	wide.add_child(right)
	if not lines.is_empty():
		right.add_child(_row(Portraits.texture("cough"), lines[0], lines[1] if lines.size() > 1 else ""))
	if lines.size() > 2:
		right.add_child(_row(Portraits.texture("jonas"), lines[2], ""))
	if fate != "":
		right.add_child(_row(Portraits.texture("baron"), "케일 남작", fate))
	return self


## 동료 하나: 등 (켜짐 · 꺼짐) + 얼굴. 서약하지 않았으면 그림자로
func _mate(named: String, on: bool) -> Control:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	var pic := Control.new()
	pic.custom_minimum_size = FACE + Vector2(0, 40)
	var born: int = Time.get_ticks_msec()
	pic.draw.connect(func() -> void:
		var lamp: Texture2D = PixelArt.texture("story", "oath_lamp")
		var t: float = (Time.get_ticks_msec() - born) / 1000.0
		if on:
			StoryArt.glow(pic, Vector2(FACE.x / 2.0, 20), 40.0, StoryArt.EMBER, 0.6)
		if lamp != null:
			var frame: int = 8 + int(t / 0.14) % 8 if on else 0
			pic.draw_texture_rect_region(lamp, Rect2(FACE.x / 2.0 - 36.0, -14, 72, 60), Rect2(frame * 72, 72, 72, 60))
		var face: Texture2D = Portraits.texture(named)
		if face != null:
			pic.draw_texture_rect_region(face, Rect2(Vector2(0, 40), FACE), Rect2(12, 0, 312, 312), Color.WHITE if on else Color(0.12, 0.09, 0.17)))
	if on:
		pic.set_process(true)
		var tick := Timer.new()
		tick.wait_time = 0.14
		tick.autostart = true
		tick.timeout.connect(pic.queue_redraw)
		pic.add_child(tick)
	col.add_child(pic)
	var label: Label = _words(String(DialogBox.NAMES.get(named, "")) if on else "못 만남", MoonTheme.INK if on else MoonTheme.INK3, 14)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(label)
	return col


func _row(face: Texture2D, big: String, small: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	if face != null:
		var pic := TextureRect.new()
		var cut := AtlasTexture.new()
		cut.atlas = face
		cut.region = Rect2(12, 0, 312, 312)
		pic.texture = cut
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.custom_minimum_size = Vector2(52, 52)
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		row.add_child(pic)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 1)
	words.add_child(_words(big, MoonTheme.INK, 17))
	if small != "":
		words.add_child(_words(small, MoonTheme.INK2, 14))
	row.add_child(words)
	return row


func _words(text: String, color: Color, px: int) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", GameTheme.read_size(px))
	l.add_theme_color_override("font_color", Color.WHITE if GameTheme.contrast() else color)
	return l
