class_name TrialEnd
extends Control
## 새 이야기 시험판의 끝 (C-228): 1일 밤 귀환 정산 뒤 2일 새벽 두 줄 + [1일 밤 다시] · [시작 화면으로]. 2일 낮을 이어 붙이면 지움

const TITLE_SCENE: String = "res://scenes/ui/title.tscn"


func _ready() -> void:
	name = "TrialEnd"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = DarkHud.DARK
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	center.add_child(box)
	box.add_child(_line("2일 새벽", 28, DarkHud.GOLD))
	for text: String in OathTrial.end_lines(GameState.run):
		box.add_child(_line(text, 18, DarkHud.INK))
	box.add_child(_line("여기까지가 「새 이야기 · 1일 밤」입니다. 2일 낮은 아직 만드는 중이에요.", 15, DarkHud.SUB))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	row.add_child(_button("1일 밤 다시", "TrialAgain", func() -> void:
		GameState.start_oath_trial()
		get_tree().change_scene_to_file(GameState.NIGHT_MAP_SCENE)))
	var out: Button = _button("시작 화면으로", "TrialTitle", func() -> void:
		GameState.end_run()
		get_tree().change_scene_to_file(TITLE_SCENE))
	row.add_child(out)
	out.grab_focus()


func _line(text: String, px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, node_name: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.custom_minimum_size = Vector2(180, 44)
	b.pressed.connect(on_press)
	return b
