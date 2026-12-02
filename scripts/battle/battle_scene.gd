extends Control
## 전투 화면. 규칙은 BattleLogic에 맡기고, 여기서는 보여주기와 입력만 한다.
## UI 노드는 전부 코드로 만든다 (도형 프로토타입 단계).

const LORD_DATA: UnitData = preload("res://data/units/lord.tres")
const ENEMY_DATA: UnitData = preload("res://data/enemies/ghoul.tres")
const ENEMY_TURN_DELAY: float = 0.7

var _logic: BattleLogic
var _lord: BattleUnit
var _enemy: BattleUnit

var _turn_label: Label
var _lord_view: Dictionary
var _enemy_view: Dictionary
var _attack_button: Button
var _restart_button: Button
var _log: RichTextLabel


func _ready() -> void:
	_lord = BattleUnit.new(LORD_DATA, BattleUnit.Team.PLAYER)
	_enemy = BattleUnit.new(ENEMY_DATA, BattleUnit.Team.ENEMY)
	var units: Array[BattleUnit] = [_lord, _enemy]
	_logic = BattleLogic.new(units)
	_logic.message.connect(_add_log)
	_build_ui()
	_advance()


## 다음 차례로 넘긴다. 적 차례면 잠깐 기다렸다가 자동으로 행동한다.
func _advance() -> void:
	_refresh_units()
	var actor: BattleUnit = _logic.next_turn()
	if actor == null:
		_show_result()
		return
	_turn_label.text = "%d라운드 — %s의 차례" % [_logic.round_number, actor.get_display_name()]
	if actor.team == BattleUnit.Team.PLAYER:
		_attack_button.disabled = false
		_attack_button.grab_focus()
	else:
		_attack_button.disabled = true
		await get_tree().create_timer(ENEMY_TURN_DELAY).timeout
		_logic.attack(actor, _logic.choose_enemy_target(actor))
		_advance()


func _on_attack_pressed() -> void:
	_attack_button.disabled = true
	_logic.attack(_lord, _enemy)
	_advance()


func _show_result() -> void:
	_attack_button.disabled = true
	if _logic.get_winner() == BattleUnit.Team.PLAYER:
		_turn_label.text = "승리!"
	else:
		_turn_label.text = "패배… (게임 오버)"
	_restart_button.visible = true
	_restart_button.grab_focus()


func _add_log(text: String) -> void:
	_log.append_text(text + "\n")


func _refresh_units() -> void:
	_update_unit_view(_lord_view, _lord)
	_update_unit_view(_enemy_view, _enemy)


func _update_unit_view(view: Dictionary, unit: BattleUnit) -> void:
	var bar: ProgressBar = view["bar"]
	var hp_label: Label = view["hp_label"]
	var body: ColorRect = view["body"]
	bar.value = unit.hp
	hp_label.text = "HP %d / %d" % [unit.hp, unit.data.max_hp]
	body.modulate.a = 1.0 if unit.is_alive() else 0.25


# ── UI 만들기 ─────────────────────────────────────────

func _build_ui() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	_turn_label = Label.new()
	_turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_label.add_theme_font_size_override("font_size", 24)
	root.add_child(_turn_label)

	var field := HBoxContainer.new()
	field.alignment = BoxContainer.ALIGNMENT_CENTER
	field.add_theme_constant_override("separation", 160)
	root.add_child(field)
	_lord_view = _make_unit_view(field, _lord, Color(0.6, 0.1, 0.25))
	_enemy_view = _make_unit_view(field, _enemy, Color(0.35, 0.5, 0.3))

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(buttons)

	_attack_button = Button.new()
	_attack_button.text = "공격"
	_attack_button.custom_minimum_size = Vector2(160, 48)
	_attack_button.disabled = true
	_attack_button.pressed.connect(_on_attack_pressed)
	buttons.add_child(_attack_button)

	_restart_button = Button.new()
	_restart_button.text = "다시 하기"
	_restart_button.custom_minimum_size = Vector2(160, 48)
	_restart_button.visible = false
	_restart_button.pressed.connect(func() -> void: get_tree().reload_current_scene())
	buttons.add_child(_restart_button)

	_log = RichTextLabel.new()
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.scroll_following = true
	root.add_child(_log)


func _make_unit_view(parent: Container, unit: BattleUnit, color: Color) -> Dictionary:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(160, 0)
	parent.add_child(box)

	var name_label := Label.new()
	name_label.text = unit.get_display_name()
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)

	var body := ColorRect.new()
	body.color = color
	body.custom_minimum_size = Vector2(96, 96)
	body.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(body)

	var bar := ProgressBar.new()
	bar.max_value = unit.data.max_hp
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	box.add_child(bar)

	var hp_label := Label.new()
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hp_label)

	return {"body": body, "bar": bar, "hp_label": hp_label}
