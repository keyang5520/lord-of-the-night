class_name TurnPanel
extends HBoxContainer
## 차례 패널 (C-164): 카드 줄 위 한 줄 — 「영주 차례」 제목 + 행동 버튼 ([공격 Space] [기다리기 W]) + 붙인 줄 (지휘 줄 C-156).
## 웹으로 치면 툴바 틀 컴포넌트: 버튼은 add_action으로 꽂고, 누르면 이벤트(시그널)만 냄. 규칙은 전투 화면 → BattleLogic.
## 다른 「차례」 (C-165 그림자 차례 등)도 같은 틀에 다른 버튼을 꽂아 씀.

## 행동 버튼을 누름 (add_action의 id)
signal action_pressed(id: String)
## 마우스가 행동 버튼 위에 올라감 / 나감 ("") — 순서 띠 미리보기용
signal action_hovered(id: String)

const GOLD: Color = Color(1.0, 0.82, 0.35)
const DIM: Color = Color(1, 1, 1, 0.45)

var title_label: Label
var _actions_box: HBoxContainer
var _actions: Dictionary = {}  # id → Button
var _open: bool = false


func _init() -> void:
	name = "TurnPanel"
	add_theme_constant_override("separation", 6)
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label = Label.new()
	title_label.name = "TurnTitle"
	title_label.add_theme_font_size_override("font_size", 14)
	title_label.custom_minimum_size = Vector2(76, 0)
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(title_label)
	_actions_box = HBoxContainer.new()
	_actions_box.name = "TurnActions"
	_actions_box.add_theme_constant_override("separation", 4)
	_actions_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_actions_box)


## 행동 버튼 하나를 꽂음. 누르면 action_pressed(id)
func add_action(id: String, text: String, tooltip: String) -> Button:
	var button := Button.new()
	button.name = "Turn_" + id
	button.text = text
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 30)
	button.add_theme_font_size_override("font_size", 12)
	button.pressed.connect(func() -> void: action_pressed.emit(id))
	button.mouse_entered.connect(func() -> void: action_hovered.emit(id))
	button.mouse_exited.connect(func() -> void: action_hovered.emit(""))
	_actions_box.add_child(button)
	_actions[id] = button
	return button


func action(id: String) -> Button:
	return _actions.get(id)


## 패널 오른쪽에 다른 줄을 붙임 (지휘 줄 등). 차례가 아닐 때도 그 줄은 그대로 누를 수 있음
func attach(control: Control) -> void:
	var gap := VSeparator.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gap)
	add_child(control)


## 차례 부분 (제목 · 행동 버튼)을 보일지. 끄면 붙인 줄만 남음 (실시간 설정 · [자동])
func show_turn(on: bool) -> void:
	title_label.visible = on
	_actions_box.visible = on
	for child in get_children():
		if child is VSeparator:
			(child as VSeparator).visible = on


## 매 프레임: 차례가 열렸나 (금색 제목 · 버튼 켬) · 제목 글
func set_turn(open: bool, title: String) -> void:
	title_label.text = title
	if open != _open or not title_label.has_theme_color_override("font_color"):
		_open = open
		title_label.add_theme_color_override("font_color", GOLD if open else DIM)
		for button: Button in _actions.values():
			button.disabled = not open
