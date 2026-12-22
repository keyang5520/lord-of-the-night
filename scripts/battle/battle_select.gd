extends Control
## 시작 메뉴: 새 게임(1단계 런: 밤마다 전투 → 귀환 카드 보상) / 이어하기 / 테스트 전투 선택.
## 테스트 전투는 battle.md 12장 + 밤별 고정 구성 (party_cards로 카드 고정).

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
## 새 전투 「어둠 속의 손」 (C-203): 스위치 dark_kinds에 "test"가 있을 때만 메뉴에 나옴. 전투 구성은 data/encounters/dark/
const DARK_BATTLE_SCENE: String = "res://scenes/battle/dark_battle.tscn"
const DARK_ENCOUNTER_DIR: String = "res://data/encounters/dark/"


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
	title.text = "Lord of the Night — 1단계 프로토타입"
	title.add_theme_font_size_override("font_size", 26)
	root.add_child(title)

	var run_row := HBoxContainer.new()
	run_row.add_theme_constant_override("separation", 12)
	root.add_child(run_row)
	var new_game := Button.new()
	new_game.text = "새 게임 ▶ 1~8일 밤 (검은 숲)"
	new_game.tooltip_text = "밤마다 검은 숲을 돌아다니며 싸우고, 성으로 귀환하면 스킬 카드를 1장 골라 배운다 (보스 밤은 2장)"
	new_game.custom_minimum_size = Vector2(220, 56)
	new_game.pressed.connect(_new_game)
	run_row.add_child(new_game)
	var quick := Button.new()
	quick.text = "전투만 런 (고정 전투 10개)"
	quick.tooltip_text = "필드 없이 밤별 전투만 차례로 (빠른 확인용)"
	quick.custom_minimum_size = Vector2(220, 56)
	quick.pressed.connect(_battle_only_run)
	run_row.add_child(quick)
	if GameState.has_save():
		var resume := Button.new()
		resume.text = "이어하기 (밤 출발 저장)"
		resume.custom_minimum_size = Vector2(220, 56)
		resume.pressed.connect(_continue)
		run_row.add_child(resume)
	new_game.grab_focus()

	var hint := Label.new()
	hint.text = "테스트 전투 — 밤별 고정 파티·카드로 바로 시작 (저장·보상 없음)"
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	root.add_child(hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	root = list

	for preset: Dictionary in TestPreset.list():  # 테스트 영지 (C-145): 맨 위, 파일마다 한 줄
		_make_preset_entry(root, preset)
	if DarkBattleLogic.switched("test"):  # 새 전투 (C-203 단계 1): 옛 테스트 전투 위에
		for encounter in _dark_encounters():
			var button: Button = _make_entry(root, encounter, true)
			button.name = "DarkBattle_" + encounter.resource_path.get_file().get_basename()
	for encounter in GameState.list_encounters():
		_make_entry(root, encounter)


## 새 전투 테스트 구성 (data/encounters/dark/*.tres, 파일 이름 순)
func _dark_encounters() -> Array[EncounterData]:
	var list: Array[EncounterData] = []
	var names: PackedStringArray = DirAccess.get_files_at(DARK_ENCOUNTER_DIR)
	names.sort()
	for file_name in names:
		var path: String = DARK_ENCOUNTER_DIR + file_name.trim_suffix(".remap")  # 내보낸 게임에서는 .tres.remap
		if path.ends_with(".tres"):
			var encounter: EncounterData = load(path) as EncounterData
			if encounter != null:
				list.append(encounter)
	return list


func _make_entry(parent: Container, encounter: EncounterData, dark: bool = false) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)

	var button := Button.new()
	button.text = encounter.title
	button.custom_minimum_size = Vector2(220, 64)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(_start.bind(encounter, dark))
	row.add_child(button)

	var info := Label.new()
	info.text = "배울 것: %s\n아군: %s   vs   적: %s" % [encounter.lesson, _names(encounter.party), _names(encounter.enemies)]
	if dark:  # 새 전투: 영주는 무대에 없으니 동료만
		info.text = "%s\n동료: %s   vs   적: %s" % [encounter.lesson, _names(_companions(encounter)), _names(encounter.enemies)]
	info.add_theme_font_size_override("font_size", 14)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	return button


## 테스트 영지 줄 (C-145): 테스트 전투 줄과 같은 틀. 설명 두 줄 = JSON info
func _make_preset_entry(parent: Container, preset: Dictionary) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var button := Button.new()
	button.name = "TestPreset_" + String(preset.path).get_file().get_basename()
	button.text = String(preset.get("title", "테스트 영지"))
	button.custom_minimum_size = Vector2(220, 64)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(_test_preset.bind(String(preset.path)))
	row.add_child(button)
	var info := Label.new()
	info.text = "\n".join(PackedStringArray(preset.get("info", [])))
	info.add_theme_font_size_override("font_size", 14)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info)
	return button


func _test_preset(path: String) -> void:
	if GameState.has_save():  # 저장이 있으면 확인 창 (C-071 ⑨와 같은 말)
		ConfirmBox.ask("테스트 영지로 시작하시겠습니까?", ["지금 저장은 지워집니다"], _start_test_preset.bind(path))
		return
	_start_test_preset(path)


func _start_test_preset(path: String) -> void:
	GameState.start_test_run(path)
	get_tree().change_scene_to_file(GameState.run_scene())


func _new_game() -> void:
	if GameState.has_save():  # 저장이 있으면 확인 창 (C-071 ⑨)
		ConfirmBox.ask("새 게임을 시작하시겠습니까?", ["지금 저장은 지워집니다"], _start_new_game)
		return
	_start_new_game()


func _start_new_game() -> void:
	GameState.start_new_run()
	get_tree().change_scene_to_file(GameState.run_scene())


func _battle_only_run() -> void:
	GameState.start_new_run(GameState.RUN_PLAN)
	get_tree().change_scene_to_file(GameState.run_scene())


func _continue() -> void:
	if GameState.load_run():
		get_tree().change_scene_to_file(GameState.run_scene())


func _start(encounter: EncounterData, dark: bool = false) -> void:
	GameState.end_run()
	GameState.selected_encounter = encounter
	get_tree().change_scene_to_file(DARK_BATTLE_SCENE if dark else BATTLE_SCENE)


func _companions(encounter: EncounterData) -> Array[UnitData]:
	var list: Array[UnitData] = []
	for unit in encounter.party:
		if not unit.is_lord:
			list.append(unit)
	return list


func _names(list: Array[UnitData]) -> String:
	var names: PackedStringArray = []
	for unit in list:
		names.append(unit.display_name)
	return ", ".join(names)
