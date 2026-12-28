class_name DarkGimmickView
extends Control
## 강한 몹의 장치 (DarkGimmick, C-260)를 화면에 보임: 어떻게 푸는지 한 줄 (위) · 해설 한 줄 · 머리 위 말 · 무대 표시 (종 · 금화 · 등 · 달빛 …).
## 규칙은 DarkGimmick에. 여기서는 marks() · hint()를 읽어 그리기만 한다. 표시 그림은 임시 (도형).

const TOLD_SECONDS: float = 2.6
const SAID_SECONDS: float = 2.4
const LINE_GAP: float = 2.7
const MOON := Color("cfe0ff")
const BONE := Color("d9d2bc")
const IRON := Color("8f8aa0")

var scene: DarkBattleScene
var gimmick: DarkGimmick
var _hint: Label
var _told: Label
var _told_left: float = 0.0
var _queue: Array[Dictionary] = []
var _busy: float = 0.0
## 장치가 막 바뀐 자리에서 퍼지는 고리: {pos, color, left}
var _waves: Array[Dictionary] = []


func _init(p_scene: DarkBattleScene) -> void:
	scene = p_scene
	gimmick = scene.battle.gimmick
	name = "GimmickView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint = _line("GimmickHint", DarkHud.INK, 82.0)
	_told = _line("GimmickTold", DarkBattleScene.GOLD, 122.0)
	_told.modulate.a = 0.0
	gimmick.said.connect(_say)
	gimmick.happened.connect(_happen)


func _line(node_name: String, color: Color, y: float) -> Label:
	var label: Label = scene.line_label(node_name, color)
	label.add_theme_stylebox_override("normal", scene.line_box(Color(DarkHud.SILVER, 0.7)))
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.position.y = y
	add_child(label)
	return label


## 위쪽 해설 줄이 떠 있나 (머리 위 말은 그 아래로)
func is_telling() -> bool:
	return _told_left > 0.0


## 큰 글이 뜨는 동안 다음 말을 미룸
func hold(seconds: float) -> void:
	_busy = maxf(_busy, seconds)


## 동료의 대답도 같은 줄에 세움
func answer(unit: DarkUnit, text: String) -> void:
	_say(unit, text)


func _say(unit: DarkUnit, text: String) -> void:
	if scene.quick:
		return
	_queue.append({"unit": unit, "text": text})


## 말은 한 번에 하나 (해설 줄 · 머리 위 말 · 「들켰다!」 띠가 겹치지 않게)
func _next_line() -> void:
	if _queue.is_empty() or _busy > 0.0 or scene.banner_left > 0.0:
		return
	var one: Dictionary = _queue.pop_front()
	var unit: DarkUnit = one.unit
	_busy = LINE_GAP
	if unit != null:
		if unit.on_stage():
			scene.skill_fx.append({"kind": "line", "unit": unit, "pos": unit.pos, "text": one.text, "life": SAID_SECONDS, "total": SAID_SECONDS})
		return
	_told.text = one.text
	_told_left = TOLD_SECONDS


func _happen(what: String, at: Vector2) -> void:
	if scene.quick:
		return
	var color: Color = DarkBattleScene.GOLD
	match what:
		"stop", "lamp_out":
			color = DarkHud.SILVER_HI
		"moon":
			color = MOON
		"bones":
			color = BONE
		"bell_break", "broke", "charge":
			color = DarkBattleScene.RED
	_waves.append({"pos": at, "color": color, "left": 0.7})
	if what.begins_with("lamp"):
		scene.stage_view.fx.shake(3.0 if what != "lamp_out" else 6.0)


func _process(delta: float) -> void:
	if scene.over:
		visible = false
		return
	_busy = maxf(_busy - delta, 0.0)
	_next_line()
	var line: String = gimmick.hint()
	if _hint.text != line:
		_hint.text = line
		_hint.reset_size()
		_hint.position.x = (size.x - _hint.size.x) / 2.0
	_told_left = maxf(_told_left - delta, 0.0)
	_told.modulate.a = clampf(_told_left / 0.4, 0.0, 1.0)
	_told.reset_size()
	_told.position.x = (size.x - _told.size.x) / 2.0
	for wave in _waves:
		wave.left = float(wave.left) - delta
	_waves = _waves.filter(func(w: Dictionary) -> bool: return float(w.left) > 0.0)


## 몸 아래 (바닥): 종 · 달빛 · 뼈 · 금화 · 고리
func draw_under(view: DarkStageView) -> void:
	var d: float = view.dot()
	for mark in gimmick.marks():
		var at: Vector2 = view.foot_at(view.seat(mark.unit as DarkUnit)) if mark.get("unit") != null else view.to_view(mark.pos)
		match String(mark.shape):
			"bell":
				_draw_bell(view, at, d, bool(mark.get("swing", false)))
			"broken_bell":
				view.draw_rect(Rect2(at + Vector2(-7, -3) * d, Vector2(6, 4) * d), IRON)
				view.draw_rect(Rect2(at + Vector2(1, -4) * d, Vector2(7, 5) * d), IRON.darkened(0.25))
			"moon":
				view.is_broken(at, float(mark.radius) * DarkStageView.K, Color(MOON, 0.7))
			"bones":
				for bone: Vector2 in [Vector2(-6, 0), Vector2(0, -3), Vector2(5, 1)]:
					view.draw_line(at + (bone + Vector2(-3, 1)) * d, at + (bone + Vector2(3, -1)) * d, BONE, 1.6 * d)
			"coins":
				for coin: Vector2 in [Vector2(-9, 2), Vector2(-3, 5), Vector2(4, 4), Vector2(10, 1), Vector2(0, -2)]:
					view.draw_circle(at + coin * d, 2.0 * d, DarkHud.DARK)
					view.draw_circle(at + coin * d, 1.4 * d, DarkBattleScene.GOLD)
				view.foot_ring(at_stage(view, mark), 19.0, DarkBattleScene.GOLD, 1.5, true)
			"oil":  # 날아오는 등 기름: 불이 될 자리
				var beat: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 60.0)
				view.draw_circle(at, float(mark.radius) * DarkStageView.K * d, Color(1.0, 0.45, 0.1, 0.12 + 0.12 * beat))
				view.is_broken(at, float(mark.radius) * DarkStageView.K, Color("ff7a2c"), 2.5)
			"ring", "pray":
				view.foot_ring(at_stage(view, mark), float(mark.get("radius", 19.0)), mark.get("color", Color("ffe9a0")), 1.5)


func at_stage(view: DarkStageView, mark: Dictionary) -> Vector2:
	return view.seat(mark.unit as DarkUnit)


## 몸 위: 남은 초 · 성문 등 · 기도 표시 · 퍼지는 고리
func draw_over(view: DarkStageView) -> void:
	var d: float = view.dot()
	for mark in gimmick.marks():
		var unit: DarkUnit = mark.get("unit") as DarkUnit
		var top: Vector2 = view.unit_top(unit) if unit != null else view.to_view(mark.pos) - Vector2(0, 14.0 * d)
		if String(mark.shape) == "lamp":
			_draw_lamp(view, top + Vector2(16, 14) * d, d, mark)
		elif String(mark.shape) == "candle":
			_draw_candle(view, top + Vector2(-15, 16) * d, d)
		elif String(mark.shape) == "pray":
			view.say(top - Vector2(0, 12.0 * d), "기도 중", Color("ffe9a0"))
		elif String(mark.get("text", "")) != "":
			view.say(top - Vector2(0, 12.0 * d), String(mark.text), DarkBattleScene.GOLD if String(mark.shape) != "moon" else MOON)
	for wave in _waves:
		var t: float = 1.0 - float(wave.left) / 0.7
		view.draw_ring(view.to_view(wave.pos), 10.0 + 50.0 * t, Color(wave.color as Color, 1.0 - t), 2.0)


func _draw_bell(view: DarkStageView, at: Vector2, d: float, swing: bool) -> void:
	var tilt: float = sin(Time.get_ticks_msec() / 90.0) * 2.0 if swing else 0.0
	view.draw_rect(Rect2(at + Vector2(-9, -26) * d, Vector2(2, 26) * d), Color("5a4334"))
	view.draw_rect(Rect2(at + Vector2(7, -26) * d, Vector2(2, 26) * d), Color("5a4334"))
	view.draw_rect(Rect2(at + Vector2(-10, -28) * d, Vector2(20, 3) * d), Color("6b5140"))
	var hang: Vector2 = at + Vector2(tilt, -24) * d
	view.draw_colored_polygon(PackedVector2Array([hang + Vector2(-2, 0) * d, hang + Vector2(2, 0) * d, hang + Vector2(5, 10) * d, hang + Vector2(-5, 10) * d]), Color("c79a3e"))
	view.draw_rect(Rect2(hang + Vector2(-1, 10) * d, Vector2(2, 3) * d), DarkHud.DARK)
	if swing:
		view.say(at - Vector2(0, 38.0 * d), "종으로 가는 중", DarkBattleScene.RED)


## 성문 등: 등불 + 남은 빛 칸 (아래 점)
func _draw_lamp(view: DarkStageView, at: Vector2, d: float, mark: Dictionary) -> void:
	var swing: bool = bool(mark.get("swing", false))
	at.x += (sin(Time.get_ticks_msec() / 60.0) * 2.0 if swing else 0.0) * d
	view.draw_circle(at, 9.0 * d, Color(1.0, 0.85, 0.45, 0.25))
	view.draw_rect(Rect2(at + Vector2(-4, -5) * d, Vector2(8, 10) * d), DarkHud.DARK)
	view.draw_rect(Rect2(at + Vector2(-2, -3) * d, Vector2(4, 6) * d), Color("ffe08a"))
	view.draw_rect(Rect2(at + Vector2(-5, -7) * d, Vector2(10, 2) * d), Color("a8843a"))
	for i in int(mark.most):
		var dot: Vector2 = at + Vector2(-8.0 + 4.0 * i, 9.0) * d
		view.draw_rect(Rect2(dot, Vector2(3, 3) * d), DarkBattleScene.GOLD if i < int(mark.steps) else Color("3a3346"))


## 촛불지기가 든 초 (임시 도형)
func _draw_candle(view: DarkStageView, at: Vector2, d: float) -> void:
	var flick: float = sin(Time.get_ticks_msec() / 80.0)
	view.draw_circle(at, 10.0 * d, Color(1.0, 0.85, 0.45, 0.22))
	view.draw_rect(Rect2(at + Vector2(-2, 0) * d, Vector2(4, 9) * d), Color("efe6cf"))
	view.draw_circle(at + Vector2(flick * 0.5, -3.0) * d, 2.6 * d, Color("ffb84a"))
	view.draw_circle(at + Vector2(flick * 0.5, -2.4) * d, 1.4 * d, Color("fff2b0"))
