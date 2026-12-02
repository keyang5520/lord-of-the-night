extends Control
## 전투 선택 메뉴 (battle.md 12장: 1단계 테스트용). 고르면 GameState에 담고 전투 씬으로 넘어간다.

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"


func _ready() -> void:
	var background := ColorRect.new()
	background.color = Color(0.07, 0.06, 0.1)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	var title := Label.new()
	title.text = "전투 선택 — 1단계 테스트"
	title.add_theme_font_size_override("font_size", 26)
	root.add_child(title)

	var hint := Label.new()
	hint.text = "아군과 적이 조금씩 늘어나요. 위에서부터 차례로 해보세요."
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	root.add_child(hint)

	var first: Button = null
	for encounter in GameState.list_encounters():
		var button := _make_entry(root, encounter)
		if first == null:
			first = button
	if first != null:
		first.grab_focus()


func _make_entry(parent: Container, encounter: EncounterData) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)

	var button := Button.new()
	button.text = encounter.title
	button.custom_minimum_size = Vector2(220, 64)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(_start.bind(encounter))
	row.add_child(button)

	var info := Label.new()
	info.text = "배울 것: %s\n아군: %s   vs   적: %s" % [encounter.lesson, _names(encounter.party), _names(encounter.enemies)]
	info.add_theme_font_size_override("font_size", 14)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	return button


func _start(encounter: EncounterData) -> void:
	GameState.selected_encounter = encounter
	get_tree().change_scene_to_file(BATTLE_SCENE)


func _names(list: Array[UnitData]) -> String:
	var names: PackedStringArray = []
	for unit in list:
		names.append(unit.display_name)
	return ", ".join(names)
