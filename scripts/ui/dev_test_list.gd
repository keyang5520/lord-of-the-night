class_name DevTestList
extends Control
## 개발자 테스트 목록 (타이틀 「개발자 테스트 영지」, C-212): 테스트 영지 · 테스트 전투. 타이틀 화면 위에 덮이고 Esc · [뒤로]로 닫힘.
## 테스트 전투 구성은 data/encounters/dark/test_*.tres (「어둠 속의 손」, C-203).

signal closed

const ENCOUNTER_DIR: String = "res://data/encounters/dark/"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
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

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	root.add_child(top)
	var back := Button.new()
	back.name = "TestBack"
	back.text = "‹ 타이틀로"
	back.custom_minimum_size = Vector2(120, 44)
	back.pressed.connect(func() -> void: closed.emit())
	top.add_child(back)
	var title := Label.new()
	title.text = "개발자 테스트 목록"
	title.add_theme_font_size_override("font_size", 24)
	top.add_child(title)
	back.grab_focus()

	var hint := Label.new()
	hint.text = "테스트 영지는 지금 저장을 덮어씀 · 테스트 전투는 바로 시작 (저장 · 보상 없음)"
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	root.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	for preset: Dictionary in TestPreset.list():  # 테스트 영지 (C-145): 파일마다 한 줄
		var path: String = String(preset.path)
		_add_row(list, "TestPreset_" + path.get_file().get_basename(), String(preset.get("title", "테스트 영지")),
				"\n".join(PackedStringArray(preset.get("info", []))), _test_preset.bind(path))
	for encounter in _encounters():
		var companions: Array[UnitData] = []
		companions.assign(encounter.party.filter(func(u: UnitData) -> bool: return not u.is_lord))  # 영주는 무대에 없음
		if encounter.lord_stands:  # 5인 전투: 단계 · 스킬 · 동료를 고르는 셋팅 화면으로
			_add_row(list, "DarkBattle_" + encounter.resource_path.get_file().get_basename(), "5인 전투 · 스킬 셋팅",
					"단계 %d개 (점점 어려워지고 적이 바뀜) · 영주 스킬 15개 중 4칸 · 동료 다섯 중 넷\n시험용 스위치: 지닌 피 무한 · 재사용 없음 · 무적 …" % DarkTestPlan.stage_paths().size(), _open_setup)
			continue
		_add_row(list, "DarkBattle_" + encounter.resource_path.get_file().get_basename(), encounter.title,
				"%s\n동료: %s   vs   적: %s" % [encounter.lesson, _names(companions), _names(encounter.enemies)], _start.bind(encounter))


## 테스트 전투 구성 (test_*.tres, 파일 이름 순). 시작 전투 opening.tres는 타이틀 「초기 전투」로 들어가서 여기엔 없음
func _encounters() -> Array[EncounterData]:
	var list: Array[EncounterData] = []
	var names: PackedStringArray = DirAccess.get_files_at(ENCOUNTER_DIR)
	names.sort()
	for file_name in names:
		var path: String = ENCOUNTER_DIR + file_name.trim_suffix(".remap")  # 내보낸 게임에서는 .tres.remap
		if file_name.begins_with("test_") and path.ends_with(".tres"):
			var encounter: EncounterData = load(path) as EncounterData
			if encounter != null:
				list.append(encounter)
	return list


## 한 줄: 왼쪽 버튼 + 오른쪽 설명 두 줄
func _add_row(parent: Container, node_name: String, text: String, info_text: String, on_press: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.custom_minimum_size = Vector2(220, 64)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(on_press)
	row.add_child(button)
	var info := Label.new()
	info.text = info_text
	info.add_theme_font_size_override("font_size", 14)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)


func _test_preset(path: String) -> void:
	if GameStore.now.has_save():  # 저장이 있으면 확인 창 (C-071 ⑨와 같은 말)
		ConfirmBox.ask("테스트 영지로 시작하시겠습니까?", ["지금 저장은 지워집니다"], _start_test_preset.bind(path))
		return
	_start_test_preset(path)


func _start_test_preset(path: String) -> void:
	GameStore.now.start_test_run(path)
	get_tree().change_scene_to_file(GameStore.now.run_scene())


func _open_setup() -> void:
	var setup := DarkTestSetup.new()
	setup.name = "TestSetup"
	setup.closed.connect(setup.queue_free)
	add_child(setup)


func _start(encounter: EncounterData) -> void:
	GameStore.now.end_run()
	GameStore.now.selected_encounter = encounter
	get_tree().change_scene_to_file(GameStore.BATTLE_SCENE)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not ConfirmBox.is_open():
		get_viewport().set_input_as_handled()
		UiSounds.cue("cancel")
		closed.emit()


func _names(list: Array[UnitData]) -> String:
	var names: PackedStringArray = []
	for unit in list:
		names.append(unit.display_name)
	return ", ".join(names)
