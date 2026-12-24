class_name DarkTestSetup
extends Control
## 5인 테스트 전투 셋팅 화면 (개발용): 단계 · 영주 스킬 15개 중 4칸 · 동료 4명과 재주 갈래 · 시험용 스위치를 고르고 시작.
## 개발자 테스트 목록 (DevTestList)과 전투 화면 (위쪽 「셋팅」 · 결과 창)에서 위에 덮어 엶. 고른 값은 DarkTestPlan이 들고 있음.

signal closed

var _stage_buttons: Array[Button] = []
var _skill_buttons: Dictionary = {}
var _mate_buttons: Dictionary = {}
var _branch_buttons: Dictionary = {}
var _cheat_buttons: Dictionary = {}
var _stage_info: Label
var _skill_title: Label
var _mate_title: Label
var _help: Label
var _start: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = Color(0.07, 0.06, 0.1)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 7)
	margin.add_child(root)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	root.add_child(top)
	var back: Button = _button(top, "SetupBack", "‹ 닫기", Vector2(100, 42))
	back.pressed.connect(func() -> void: closed.emit())
	var title := Label.new()
	title.text = "5인 전투 셋팅"
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_start = _button(top, "SetupStart", "", Vector2(220, 42))
	_start.pressed.connect(_go)

	_heading(root, "단계 (뒤로 갈수록 어려움)")
	var stages := _grid(root, 4)
	for i in DarkTestPlan.stage_paths().size():
		var b: Button = _button(stages, "Stage_%d" % (i + 1), DarkTestPlan.stage_data(i).title.trim_prefix("5인 전투 "), Vector2(274, 32), true)
		b.pressed.connect(func() -> void:
			DarkTestPlan.stage = i
			_refresh())
		_stage_buttons.append(b)
	_stage_info = _note(root)

	_skill_title = _heading(root, "")
	var skills := _grid(root, 5)
	for id: String in DarkBattleLogic.load_rules().lord_skill_ids:
		var skill: SkillData = load("res://data/skills/%s.tres" % id)
		var b: Button = _button(skills, "Pick_" + id, "", Vector2(218, 46), true)
		b.icon = DarkHud.tex("skills/" + id)
		b.expand_icon = true
		b.pressed.connect(func() -> void:
			var ok: bool = DarkTestPlan.toggle_skill(id)
			_refresh()
			_help.text = _skill_help(skill) if ok else "칸이 다 찼어요. 고른 스킬을 하나 눌러 빼고 다시 고르세요.")
		b.mouse_entered.connect(func() -> void: _help.text = _skill_help(skill))
		b.set_meta("skill", skill)
		_skill_buttons[id] = b
	_help = _note(root)
	_help.custom_minimum_size = Vector2(0, 40)
	_help.text = "스킬에 마우스를 올리면 설명이 나와요. 고른 순서대로 1 ~ 4번 칸에 들어가요."

	_mate_title = _heading(root, "")
	var mates := _grid(root, 5)
	for id in DarkTestPlan.MATES:
		var unit: UnitData = DarkTestPlan.mate(id)
		var b: Button = _button(mates, "Mate_" + id, "%s · %s" % [unit.display_name, DarkTypes.TALENT_NAMES[unit.talent]], Vector2(218, 32), true)
		b.tooltip_text = String(DarkHud.TALENT_HELP.get(unit.talent, ""))
		b.pressed.connect(func() -> void:
			DarkTestPlan.toggle_mate(id)
			_refresh())
		_mate_buttons[id] = b
	for id in DarkTestPlan.MATES:  # 바로 아래 줄: 그 동료의 재주 갈래 (누를 때마다 없음 → 가 → 나)
		var b: Button = _button(mates, "Branch_" + id, "", Vector2(218, 28))
		b.pressed.connect(func() -> void:
			var order: Array = ["", "a", "b"]
			DarkTestPlan.branches[id] = order[(order.find(DarkTestPlan.branches.get(id, "")) + 1) % 3]
			_refresh())
		_branch_buttons[id] = b

	_heading(root, "시험용 스위치")
	var cheats := _grid(root, DarkTestPlan.CHEATS.size())
	for id: String in DarkTestPlan.CHEATS:
		var b: Button = _button(cheats, "Cheat_" + id, "", Vector2(153, 32), true)
		b.tooltip_text = DarkTestPlan.CHEATS[id][1]
		b.pressed.connect(func() -> void:
			DarkTestPlan.cheats[id] = not DarkTestPlan.on(id)
			_refresh())
		_cheat_buttons[id] = b
	_refresh()
	_start.grab_focus()


func _button(parent: Node, node_name: String, text: String, least: Vector2, toggle: bool = false) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.custom_minimum_size = least
	b.toggle_mode = toggle
	b.clip_text = true
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_pressed_color", DarkHud.GOLD)
	b.add_theme_color_override("font_hover_pressed_color", DarkHud.GOLD)
	parent.add_child(b)
	return b


func _grid(parent: Node, columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	parent.add_child(grid)
	return grid


func _heading(parent: Node, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", DarkHud.GOLD)
	parent.add_child(label)
	return label


func _note(parent: Node) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", DarkHud.SUB)
	parent.add_child(label)
	return label


func _skill_help(skill: SkillData) -> String:
	return "%s (재사용 %s초): %s" % [skill.display_name, BattleOutcome._sec(skill.cooldown_sec), skill.description]


func _refresh() -> void:
	for i in _stage_buttons.size():
		_stage_buttons[i].set_pressed_no_signal(i == DarkTestPlan.stage)
	var now: EncounterData = DarkTestPlan.stage_data(DarkTestPlan.stage)
	var counts: Dictionary = {}
	for foe in now.enemies:
		counts[foe.display_name] = int(counts.get(foe.display_name, 0)) + 1
	var foes: PackedStringArray = []
	for foe_name: String in counts:
		foes.append(foe_name + (" ×%d" % counts[foe_name] if counts[foe_name] > 1 else ""))
	_stage_info.text = "적 Lv%d: %s\n%s" % [now.enemy_level, ", ".join(foes), now.lesson]
	_skill_title.text = "영주 스킬 (%d / %d칸)" % [DarkTestPlan.skills.size(), DarkTestPlan.SKILL_COUNT]
	for id: String in _skill_buttons:
		var b: Button = _skill_buttons[id]
		var at: int = DarkTestPlan.skills.find(id)
		var skill: SkillData = b.get_meta("skill")
		b.set_pressed_no_signal(at >= 0)
		b.text = "%s%s · 피 %d" % ["[%d] " % (at + 1) if at >= 0 else "", skill.display_name, skill.cost]
	_mate_title.text = "동료 (%d / %d명) · 아래 줄 = 재주 갈래" % [DarkTestPlan.mates.size(), DarkTestPlan.MATE_COUNT]
	for id: String in _mate_buttons:
		var branch: String = String(DarkTestPlan.branches.get(id, ""))
		(_mate_buttons[id] as Button).set_pressed_no_signal(DarkTestPlan.mates.has(id))
		(_branch_buttons[id] as Button).text = "갈래: " + (DarkTypes.branch_name(DarkTestPlan.mate(id).talent, branch) if branch != "" else "없음")
	for id: String in _cheat_buttons:
		var b: Button = _cheat_buttons[id]
		b.set_pressed_no_signal(DarkTestPlan.on(id))
		b.text = "%s: %s" % [DarkTestPlan.CHEATS[id][0], "켬" if DarkTestPlan.on(id) else "끔"]
	var block: String = "스킬을 고르세요" if DarkTestPlan.skills.is_empty() else ("동료를 고르세요" if DarkTestPlan.mates.is_empty() else "")
	_start.disabled = block != ""
	_start.text = block if block != "" else "%d단계 시작 ▶" % (DarkTestPlan.stage + 1)


func _go() -> void:
	start_battle(get_tree())


## 지금 셋팅으로 전투를 처음부터
static func start_battle(tree: SceneTree) -> void:
	var state: Node = tree.root.get_node("GameState")
	state.end_run()
	state.selected_encounter = DarkTestPlan.build()
	tree.change_scene_to_file(state.BATTLE_SCENE)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
