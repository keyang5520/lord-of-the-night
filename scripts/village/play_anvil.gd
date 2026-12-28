## 모루 박자 화면 (C-322): 달군 쇠 위로 표시가 오감. 스페이스 · 마우스 왼쪽 (village_strike)으로 세 번 내려침
class_name PlayAnvil
extends PlayWindow

const BAR := Rect2(40, 60, 560, 40)
const RESULT_WORDS: Array[String] = ["빗나감", "좋소", "정확하오!"]

var _iron: Control
var _hint: Label
## 이번 치기가 시작된 뒤 초 (음수 = 아직 입력을 안 받음) · 친 뒤 멈춰 보여 주는 남은 초
var clock: float = 0.0
var _hold: float = 0.0
var _hit_at: float = -1.0
var _running: bool = false


func _show_start() -> void:
	_clear()
	_text("모루 박자", 20, GOLD)
	_text("표시가 금빛에 오면 스페이스나 마우스 왼쪽으로 내려치세요. 세 번입니다.", 14, INK_DIM)
	_iron = Control.new()
	_iron.name = "Iron"
	_iron.custom_minimum_size = Vector2(640, 190)
	_iron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_iron.draw.connect(_draw_iron)
	_box.add_child(_iron)
	_hint = _text("쇠가 달궈지는 중…", 16)
	_button("AnvilQuit", "그만둔다", func() -> void:
		_running = false
		_game().quit()
		_finish())
	clock = -_game().village.night.rules.anvil_wait.x  # 들어오며 누른 클릭을 안 받게
	_running = true


func _process(delta: float) -> void:
	if not _running:
		return
	if _hold > 0.0:
		_hold -= delta
		if _hold <= 0.0:
			if _game().over:
				_running = false
				_finish()
				return
			clock = 0.0
			_hit_at = -1.0
			_hint.text = "%d번째 (점수 %d)" % [_game().points.size() + 1, _game().total()]
	else:
		var was: float = clock
		clock += delta
		if was < 0.0 and clock >= 0.0:
			_hint.text = "지금부터 칠 수 있습니다."
		if clock >= _game().village.night.rules.anvil_wait.y:
			_strike(-1.0)
	_iron.queue_redraw()


func _input(event: InputEvent) -> void:
	if not _running or not event.is_action_pressed("village_strike") or event.is_echo():
		return
	if event is InputEventMouseButton:  # [그만둔다] 위에서는 버튼이 먼저
		var quit_button: Control = _box.get_node_or_null("AnvilQuit") as Control
		if quit_button != null and quit_button.get_global_rect().has_point((event as InputEventMouse).position):
			return
	get_viewport().set_input_as_handled()
	if clock >= 0.0 and _hold <= 0.0:
		_strike(_game().marker(clock))


func _strike(pos: float) -> void:
	_hit_at = pos
	var got: int = _game().strike(pos)
	_hint.text = "%s (+%d)" % [RESULT_WORDS[got], got]
	_hold = 0.7


func _finish() -> void:
	_show_result("모루 박자 — %d점 / %d" % [_game().total(), VillageAnvil.STRIKES * 2], "망치를 내려놓는다")


func _draw_iron() -> void:
	var c: Control = _iron
	var r: FieldRules = _game().village.night.rules
	# 모루
	c.draw_rect(Rect2(200, 120, 240, 20), Color("2a2440"))
	c.draw_rect(Rect2(204, 120, 232, 14), Color("7f8cab"))
	c.draw_rect(Rect2(270, 138, 100, 26), Color("4a5478"))
	c.draw_rect(Rect2(240, 162, 160, 18), Color("5e6a92"))
	# 달군 쇠 + 구간
	c.draw_rect(BAR.grow(4), Color("2a1520"))
	c.draw_rect(BAR, Color("5a3038"))
	c.draw_rect(Rect2(BAR.position, Vector2(BAR.size.x, 6)), Color("7c4448"))
	var i: int = _game().points.size() - (1 if _hold > 0.0 else 0)
	if i < _game().zones.size():
		for part: Array in [[r.anvil_red_zone, "d8452e"], [r.anvil_gold_zone, "ffd45c"]]:
			c.draw_rect(Rect2(BAR.position.x + (_game().zones[i] - float(part[0]) / 2.0) * BAR.size.x, BAR.position.y, float(part[0]) * BAR.size.x, BAR.size.y), Color(String(part[1])))
	var pos: float = _hit_at if _hold > 0.0 else (_game().marker(clock) if clock >= 0.0 else 0.0)
	if pos >= 0.0:
		var x: float = roundf(BAR.position.x + pos * BAR.size.x)
		var lift: float = 0.0 if _hold > 0.0 else -10.0
		c.draw_rect(Rect2(x - 2, BAR.position.y - 6, 4, BAR.size.y + 12), Color("fff4dc"))
		c.draw_rect(Rect2(x - 16, BAR.position.y - 34 + lift, 32, 22), Color("2a2440"))
		c.draw_rect(Rect2(x - 13, BAR.position.y - 31 + lift, 26, 16), Color("b9c4da"))
		c.draw_rect(Rect2(x - 3, BAR.position.y - 54 + lift, 6, 22), Color("9a6238"))
		if _hold > 0.4 and _game().points[-1] > 0:
			for k in 6:
				c.draw_rect(Rect2(x - 40 + k * 16, BAR.position.y - 8 - (k % 3) * 10, 5, 5), Color("ffd45c"))
	for k in VillageAnvil.STRIKES:  # 친 점수
		c.draw_rect(Rect2(470 + k * 34, 150, 24, 24), Color("2a2440"))
		if k < _game().points.size():
			c.draw_rect(Rect2(473 + k * 34, 153, 18, 18), [Color("5a5468"), Color("d8452e"), Color("ffd45c")][_game().points[k]])


func _game() -> VillageAnvil:
	return play as VillageAnvil
