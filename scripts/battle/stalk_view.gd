class_name StalkView
extends Control
## 사냥 접근 화면 (C-165): 전투 화면 위 어두운 덮개 + 위 들킴 바 · 거리 발자국 + 아래 차례 패널 (C-164 TurnPanel 틀에 버튼 5) + 적 머리 위 말풍선.
## 웹으로 치면 모달 오버레이 컴포넌트: 규칙은 모름 (StalkLogic을 읽어 그리기만), 누르면 이벤트(시그널)만 냄. 무대 클릭은 그대로 아래로 통과.

## 차례 버튼 (approach · hide · stone · pounce · bite)
signal action_pressed(id: String)
## 인간형 물기: 제압 / 흡혈 고름 ("" = 취소)
signal bite_mode_chosen(mode: String)

const ACTIONS: Array[String] = ["approach", "hide", "stone", "pounce", "bite"]
const RED: Color = Color(1.0, 0.3, 0.3)

## 적 머리 위 화면 좌표를 주는 함수 (전투 화면 _head_of)
var head_of: Callable
var turn_panel: TurnPanel
var _shade: ColorRect
var _bar: AlertBar
var _prompt: Label
var _choice: HBoxContainer
var _bubbles: Dictionary = {}  # BattleUnit → Label


func setup(stalk: StalkLogic, p_head_of: Callable) -> void:
	name = "StalkView"
	head_of = p_head_of
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade = ColorRect.new()
	_shade.name = "StalkShade"
	_shade.color = Color(0.0, 0.0, 0.05, 0.45)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	_bar = AlertBar.new()
	_bar.name = "StalkBar"
	_bar.stalk = stalk
	_bar.anchor_left = 0.5
	_bar.anchor_right = 0.5
	_bar.offset_left = -280
	_bar.offset_right = 280
	_bar.offset_top = 20
	_bar.offset_bottom = 84
	add_child(_bar)
	_prompt = Label.new()
	_prompt.name = "StalkPrompt"
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 14)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 4)
	_prompt.anchor_left = 0.5
	_prompt.anchor_right = 0.5
	_prompt.anchor_top = 1.0
	_prompt.anchor_bottom = 1.0
	_prompt.offset_left = -360
	_prompt.offset_right = 360
	_prompt.offset_top = -120
	_prompt.offset_bottom = -96
	add_child(_prompt)
	turn_panel = TurnPanel.new()
	turn_panel.name = "StalkPanel"
	turn_panel.anchor_left = 0.5
	turn_panel.anchor_right = 0.5
	turn_panel.anchor_top = 1.0
	turn_panel.anchor_bottom = 1.0
	turn_panel.offset_left = -360
	turn_panel.offset_right = 360
	turn_panel.offset_top = -90
	turn_panel.offset_bottom = -54
	turn_panel.add_action("approach", "1 다가가기", "")
	turn_panel.add_action("hide", "2 그림자에 숨기", "")
	turn_panel.add_action("stone", "3 돌 던지기", "")
	turn_panel.add_action("pounce", "4 덮친다", "")
	turn_panel.add_action("bite", "5 몰래 문다", "")
	turn_panel.action_pressed.connect(func(id: String) -> void: action_pressed.emit(id))
	add_child(turn_panel)
	_choice = HBoxContainer.new()
	_choice.name = "BiteChoice"
	_choice.alignment = BoxContainer.ALIGNMENT_CENTER
	_choice.add_theme_constant_override("separation", 8)
	_choice.anchor_left = 0.5
	_choice.anchor_right = 0.5
	_choice.anchor_top = 1.0
	_choice.anchor_bottom = 1.0
	_choice.offset_left = -200
	_choice.offset_right = 200
	_choice.offset_top = -50
	_choice.offset_bottom = -18
	_choice.visible = false
	for entry: Array in [["subdue", "제압 (포로)"], ["drain", "흡혈"], ["", "취소 Esc"]]:
		var button := Button.new()
		button.name = "Bite_" + (entry[0] if entry[0] != "" else "cancel")
		button.text = entry[1]
		button.focus_mode = Control.FOCUS_NONE
		var mode: String = entry[0]
		button.pressed.connect(func() -> void: bite_mode_chosen.emit(mode))
		_choice.add_child(button)
	add_child(_choice)


## 인간형 적을 골랐을 때 [제압] / [흡혈] (끄면 숨김)
func show_bite_choice(on: bool, who: String = "") -> void:
	_choice.visible = on
	if on:
		_prompt.text = "%s — 제압해 포로로 끌고 갈까, 그 자리에서 마실까?" % who


func set_prompt(text: String) -> void:
	_prompt.text = text


## 매 프레임: 버튼 켬/끔 + 이유 · 말풍선 · 바
func refresh(stalk: StalkLogic) -> void:
	_bar.stalk = stalk
	_bar.queue_redraw()
	turn_panel.set_turn(not stalk.over, "그림자 차례 %d" % stalk.turn)
	var rise: Vector2i = stalk.rise_range()
	var tips: Dictionary = {
		"approach": "거리 −1. 들킴 바 +%d ~ %d%% [1]" % [rise.x, rise.y],
		"hide": "거리 그대로. 들킴 바 −%d%% (연속 %d번까지) [2]" % [stalk.rules.stalk_hide, stalk.rules.stalk_hide_streak],
		"stone": "적들이 딴 곳을 봄: 이 접근 동안 들킴 바 오름 절반 (한 번) [3]",
		"pounce": "접근을 끝내고 바로 싸움. 거리 0이면 선제, 아니면 먼저 공격 [4]",
		"bite": "거리 0에서 보통 적 하나를 골라 문다 → 선제. 사람이면 제압 / 흡혈 [5]",
	}
	for id: String in ACTIONS:
		var button: Button = turn_panel.action(id)
		var reason: String = stalk.block_reason(id)
		button.disabled = stalk.over or reason != ""
		button.tooltip_text = tips[id] + ("\n못 함: " + reason if reason != "" else "")
	_refresh_bubbles(stalk)


## 적 머리 위 「…」 「?」 「!」 (들킴 바 40% · 70%부터)
func _refresh_bubbles(stalk: StalkLogic) -> void:
	var mark: String = "…"
	if stalk.result == "exposed" or stalk.alert >= 70.0:
		mark = "!"
	elif stalk.alert >= 40.0:
		mark = "?"
	for unit: BattleUnit in stalk.enemies:
		var label: Label = _bubbles.get(unit)
		if label == null:
			label = Label.new()
			label.name = "Bubble_%d" % unit.slot
			label.add_theme_font_size_override("font_size", 20)
			label.add_theme_color_override("font_outline_color", Color.BLACK)
			label.add_theme_constant_override("outline_size", 5)
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(label)
			_bubbles[unit] = label
		label.visible = unit.is_active()
		if not label.visible:
			continue
		label.text = mark + (" 👁" if unit.witness > 0 else "")
		label.add_theme_color_override("font_color", RED if mark == "!" else Color(1, 1, 1, 0.9))
		var at: Vector2 = head_of.call(unit) if head_of.is_valid() else Vector2.ZERO
		label.position = at + Vector2(-12, -44)


## 위 가운데: 👁 들킴 바 (70%부터 붉게 깜빡) + 거리 발자국 (영주 ▸ · · · 적)
class AlertBar extends Control:
	var stalk: StalkLogic

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if stalk != null and stalk.alert >= 70.0:
			queue_redraw()  # 깜빡임

	func _draw() -> void:
		if stalk == null:
			return
		var font: Font = get_theme_default_font()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.6))
		var title: String = "👁 들킴 %d%%  · 거리 %d" % [roundi(stalk.alert), stalk.distance]
		if stalk.stone_used:
			title += " · 돌 (오름 절반)"
		if stalk.shadow:
			title += " · 그림자 걸음 (안 오름)"
		draw_string(font, Vector2(10, 18), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 20, 14, Color.WHITE)
		var bar := Rect2(10, 24, size.x - 20, 12)
		draw_rect(bar, Color(0.15, 0.1, 0.12))
		var hot: bool = stalk.alert >= 70.0
		var blink: bool = hot and int(Time.get_ticks_msec() / 250) % 2 == 0
		var fill: Color = Color(1.0, 0.15, 0.15) if blink else (Color(0.85, 0.2, 0.2) if hot else Color(0.95, 0.75, 0.3))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(stalk.alert / 100.0, 0.0, 1.0), bar.size.y)), fill)
		# 거리 발자국: 영주 (왼쪽) → 적 (오른쪽). 남은 거리만큼 빈 발자국
		var steps: int = stalk.rules.stalk_distance
		var y: float = 52.0
		draw_string(font, Vector2(10, y + 5), "영주", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.82, 0.35))
		draw_string(font, Vector2(size.x - 34, y + 5), "적", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RED)
		var left: float = 54.0
		var right: float = size.x - 54.0
		for i in steps + 1:
			var x: float = left + (right - left) * i / maxf(steps, 1)
			var walked: int = steps - stalk.distance
			if i == walked:
				draw_circle(Vector2(x, y), 7.0, Color(1.0, 0.82, 0.35))
			elif i < walked:
				draw_circle(Vector2(x, y), 4.0, Color(1, 1, 1, 0.7))
			else:
				draw_arc(Vector2(x, y), 4.0, 0.0, TAU, 12, Color(1, 1, 1, 0.4), 1.5)
