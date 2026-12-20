class_name CommandBar
extends HBoxContainer
## 동료 지휘 줄 (C-156): [표적 T] [몰아쳐라 F1] [지켜라 F2] [끊어라 F3] [지명 ◔].
## 웹으로 치면 따로 떼어 둔 툴바 컴포넌트: 누르면 이벤트(시그널)만 내고, 규칙은 전투 화면 → BattleLogic이 처리.
## 지금은 카드 줄 왼쪽 위에 붙고, 영주 차례 멈춤 (C-164)이 들어오면 같은 줄을 차례 패널에 붙임.

signal target_pressed
signal command_pressed(stance: int)
signal appoint_pressed

const GOLD: Color = Color(1.0, 0.82, 0.35)
## 명령 버튼 순서: 성향 값 · 키 이름 · 툴팁
const COMMANDS: Array[Array] = [
	[BattleTypes.Stance.AGGRESSIVE, "F1", "동료 전원 「공격」: HP가 가장 적은 적 · 피해 스킬 먼저 · 웅크림 안 함. 다시 누르면 풀기"],
	[BattleTypes.Stance.PROTECT, "F2", "동료 전원 「보호」: 영주를 치려는 적 · 수호 · 회복 · 도발 먼저 · HP 40% 이하면 웅크림. 다시 누르면 풀기"],
	[BattleTypes.Stance.INTERRUPT, "F3", "동료 전원 「끊기」: 예고 바 · 도망 바를 띄운 적 먼저, 기절 · 늦추기 스킬은 그때만 씀. 다시 누르면 풀기"],
]

var target_button: Button
var appoint_button: Button
var command_buttons: Dictionary = {}  # Stance → Button
var _appoint_ring: AppointRing


func _init() -> void:
	name = "CommandBar"
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_button = _button("CmdTarget", "표적 T", "표적 고르기: 누른 뒤 적을 클릭 (적 오른쪽 클릭도 같음). T를 다시 누르면 다음 적 (앞줄 → 뒷줄), 같은 적 다시 = 끔. 동료 · 영주 기본 공격이 그 적부터 [T]")
	target_button.pressed.connect(func() -> void: target_pressed.emit())
	add_child(target_button)
	for entry: Array in COMMANDS:
		var stance: int = entry[0]
		var button: Button = _button("Cmd_%d" % stance, "%s %s" % [BattleTypes.COMMAND_NAMES[stance], entry[1]], "%s [%s]" % [entry[2], entry[1]])
		button.pressed.connect(func() -> void: command_pressed.emit(stance))
		command_buttons[stance] = button
		add_child(button)
	appoint_button = _button("CmdAppoint", "지명 ◔", "지명: 동료를 왼쪽 클릭 → 스킬 → (대상). 그 동료가 바로 그 스킬을 씀. 동료 전체 재사용 6초. 목록이 떠 있는 동안 전투가 멈춤")
	appoint_button.pressed.connect(func() -> void: appoint_pressed.emit())
	add_child(appoint_button)
	_appoint_ring = AppointRing.new()
	_appoint_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	appoint_button.add_child(_appoint_ring)


## 무엇을 보일지 (열리는 때, C-156): 표적은 늘, 전체 명령 = 동료 2명 이상, 지명 = 사냥 길드 2레벨
func setup(show_commands: bool, show_appoint: bool) -> void:
	for button: Button in command_buttons.values():
		button.visible = show_commands
	appoint_button.visible = show_appoint


## 매 프레임: 표적 고르는 중 · 켜진 명령 (금색 테) · 지명 재사용 (0~1, 1 = 가득 참)
func refresh(picking_target: bool, has_target: bool, command: int, appoint_ready: float, appoint_text: String) -> void:
	_mark(target_button, picking_target or has_target)
	target_button.text = "표적 고르는 중" if picking_target else "표적 T"
	for stance: int in command_buttons:
		_mark(command_buttons[stance], stance == command)
	appoint_button.text = "지명 " + appoint_text
	appoint_button.disabled = appoint_ready < 1.0
	if not is_equal_approx(_appoint_ring.ratio, appoint_ready):
		_appoint_ring.ratio = appoint_ready
		_appoint_ring.queue_redraw()


func _mark(button: Button, on: bool) -> void:
	if button.has_meta("on") and bool(button.get_meta("on")) == on:
		return
	button.set_meta("on", on)
	if on:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.2, 0.14, 0.05, 0.95)
		style.border_color = GOLD
		style.set_border_width_all(2)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(4)
		button.add_theme_stylebox_override("normal", style)
		button.add_theme_stylebox_override("hover", style)
		button.add_theme_color_override("font_color", GOLD)
		button.add_theme_color_override("font_hover_color", GOLD)
	else:
		button.remove_theme_stylebox_override("normal")
		button.remove_theme_stylebox_override("hover")
		button.remove_theme_color_override("font_color")
		button.remove_theme_color_override("font_hover_color")


func _button(node_name: String, text: String, tooltip: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 30)
	button.add_theme_font_size_override("font_size", 12)
	return button


## 지명 버튼 위 재사용 원 (6초): 차오르는 호
class AppointRing extends Control:
	var ratio: float = 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if ratio >= 1.0:
			return
		var c := Vector2(size.x - 10.0, size.y / 2.0)
		draw_arc(c, 6.0, 0.0, TAU, 20, Color(0, 0, 0, 0.6), 3.0)
		draw_arc(c, 6.0, -PI / 2.0, -PI / 2.0 + TAU * ratio, 20, Color(1.0, 0.82, 0.35), 3.0)
