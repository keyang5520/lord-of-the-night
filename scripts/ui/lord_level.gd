class_name LordLevel
extends Control
## 영주 레벨 패 (C-144, screens.md ② · ⑧-1): 「Lv 3」 (금색) + 얇은 경험치 막대. 영지 (영주 동그라미 오른쪽) · 밤 지도 (왼쪽 아래)에 늘.
## 웹으로 치면 작은 배지 컴포넌트 하나를 두 페이지에서 import해 쓰는 것. 마우스 = 툴팁, 누르면 pressed (영지는 상태창).
## 경험치가 오른 뒤 처음 보이면 막대가 0.4초 동안 차오르고, 레벨이 올랐으면 글자가 한 번 튐.

signal pressed

const GOLD: Color = Color(1.0, 0.82, 0.4)
const BAR_SIZE: Vector2 = Vector2(90, 6)
const FILL: Color = Color(0.75, 0.15, 0.2)  # 상태창 경험치 막대와 같은 색
const GROW_SECONDS: float = 0.4

## 마지막으로 그린 값 (화면이 바뀌어도 남게 static: 영지 ↔ 밤 지도 ↔ 전투는 씬이 새로 만들어짐)
static var _shown_level: int = 0
static var _shown_exp: int = 0

var level_label: Label
var bar: ProgressBar
var _tween: Tween


func _init() -> void:
	name = "LordLevel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	level_label = Label.new()
	level_label.name = "LevelText"
	level_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_label.add_theme_font_size_override("font_size", 16)
	level_label.add_theme_color_override("font_color", GOLD)
	level_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	level_label.add_theme_constant_override("outline_size", 3)
	box.add_child(level_label)
	bar = ProgressBar.new()
	bar.name = "LevelBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.show_percentage = false
	bar.custom_minimum_size = BAR_SIZE
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.6)
	back.border_color = Color(GOLD, 0.35)
	back.set_border_width_all(1)
	bar.add_theme_stylebox_override("background", back)
	var fill := StyleBoxFlat.new()
	fill.bg_color = FILL
	bar.add_theme_stylebox_override("fill", fill)
	box.add_child(bar)
	custom_minimum_size = Vector2(BAR_SIZE.x, 40)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()


## 지금 값으로 다시 그림. 값이 지난번에 그린 것보다 오르면 차오름 (레벨이 올랐으면 글자가 튐)
func show_run(run: RunState) -> void:
	if run == null:
		return
	var level: int = int(run.levels.get("lord", 1))
	var amount: int = int(run.exp.get("lord", 0))
	var max_level: int = (load("res://data/battle/rules.tres") as BattleRules).max_level
	var full: bool = level >= max_level
	var need: int = run.exp_to_next(level)
	level_label.text = "Lv %d" % level
	tooltip_text = "미라벨 Lv%d · 최대 레벨" % level if full else "미라벨 Lv%d · 경험치 %d / %d · 다음 레벨까지 %d" % [level, amount, need, maxi(need - amount, 0)]
	var target: float = 1.0 if full else clampf(float(amount) / maxf(need, 1), 0.0, 1.0)
	bar.max_value = 1.0
	bar.step = 0.0
	if level == _shown_level and amount == _shown_exp and _tween != null and _tween.is_running():
		return  # 같은 값으로 다시 불림: 차오르는 중이면 그대로
	if not is_inside_tree():  # 아직 화면에 없음: 지난 값은 남겨 두고 (붙은 뒤 다시 부르면 차오름)
		bar.value = target
		return
	var leveled: bool = _shown_level > 0 and level > _shown_level
	var grew: bool = _shown_level > 0 and (leveled or (level == _shown_level and amount > _shown_exp))
	var from: float = clampf(float(_shown_exp) / maxf(run.exp_to_next(_shown_level), 1), 0.0, 1.0) if grew else 0.0
	_shown_level = level
	_shown_exp = amount
	if _tween != null:
		_tween.kill()
	if not grew:
		bar.value = target
		return
	bar.value = from
	_tween = create_tween()
	if leveled:  # 지난 레벨 끝까지 채우고 → 새 레벨 0에서 다시
		_tween.tween_property(bar, "value", 1.0, GROW_SECONDS * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_tween.tween_callback(func() -> void: bar.value = 0.0)
		_tween.tween_property(bar, "value", target, GROW_SECONDS * 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_pop()
	else:
		_tween.tween_property(bar, "value", target, GROW_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## 「Lv n」 한 번 크게 튀었다 돌아옴
func _pop() -> void:
	level_label.pivot_offset = level_label.size / 2.0
	var pop := create_tween()
	pop.tween_property(level_label, "scale", Vector2(1.5, 1.5), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(level_label, "scale", Vector2.ONE, 0.2)
