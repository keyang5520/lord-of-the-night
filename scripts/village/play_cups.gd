## 세 컵 화면 (C-322): 금화를 넣는 컵을 보여 줌 → 섞기 → 고르기 → [가져간다] / [한 판 더]. 셋째 판엔 속임수와 [손목을 잡는다]
class_name PlayCups
extends PlayWindow

const TABLE := Vector2(620, 230)
const CUP_X: Array[float] = [130.0, 310.0, 490.0]
const CUP_Y: float = 176.0
const PX: float = 4.0

var _table: Control
var _hint: Label
var _buttons: HBoxContainer
## 컵마다 지금 자리 (칸 0 ~ 2 사이의 수) · 들린 높이 (0 ~ 1)
var _at: Array[float] = [0.0, 1.0, 2.0]
var _lift: Array[float] = [0.0, 0.0, 0.0]
## 앞으로 지나는 컵 (겹칠 때 아래로) · 그 정도
var _front: int = -1
var _arc: float = 0.0
var _coin_seen: bool = false
var _coin_at: float = 0.0
## 고블린 손이 두 컵 사이를 스침 (-1 = 없음, 0 ~ 1)
var _hand: float = -1.0
var _hand_from: int = 0
var _can_pick: bool = false
var _token: int = 0


func _show_start() -> void:
	_round()


func _round() -> void:
	_clear()
	_token += 1
	_at = [0.0, 1.0, 2.0]
	_lift = [0.0, 0.0, 0.0]
	_can_pick = false
	_coin_seen = false
	_hand = -1.0
	_text("세 컵 — %d번째 판 (맞히면 금화 +%d)" % [_game().step + 1, _game().village.night.rules.cup_wins[_game().step]], 20, GOLD)
	_table = Control.new()
	_table.name = "CupTable"
	_table.custom_minimum_size = TABLE
	_table.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_table.draw.connect(_draw_table)
	_table.gui_input.connect(_on_table)
	_box.add_child(_table)
	_hint = _text("금화가 든 컵을 보세요.", 15, INK_DIM)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 12)
	_buttons.custom_minimum_size = Vector2(0, 40)
	_box.add_child(_buttons)
	_run_round()


## 보여 주기 → 섞기 → (셋째 판) 속임수 → 고르기
func _run_round() -> void:
	var token: int = _token
	var r: FieldRules = _game().village.night.rules
	_coin_at = _game().start
	_coin_seen = true
	await _move(func(t: float) -> void: _lift[_game().start] = t, 0.3)
	await _wait(0.6)
	await _move(func(t: float) -> void: _lift[_game().start] = 1.0 - t, 0.3)
	if token != _token:
		return
	_coin_seen = false
	_hint.text = "섞습니다…"
	var cup_in: Array[int] = [0, 1, 2]  # 자리 → 컵
	for pair: Vector2i in _game().swaps:
		var a: int = cup_in[pair.x]
		var b: int = cup_in[pair.y]
		_front = a
		await _move(func(t: float) -> void:
			_at[a] = lerpf(pair.x, pair.y, t)
			_at[b] = lerpf(pair.y, pair.x, t)
			_arc = sin(t * PI), r.cup_seconds[_game().step])
		if token != _token:
			return
		cup_in[pair.x] = b
		cup_in[pair.y] = a
	_front = -1
	var before: int = _game().coin
	if _game().step >= VillageCups.ROUNDS - 1:
		await _wait(r.cup_trick_seconds[0])
		if token != _token:
			return
		var to: int = _game().trick()
		_hand_from = before
		_coin_at = to
		await _move(func(t: float) -> void: _hand = t, r.cup_trick_seconds[1])
		if token != _token:
			return
		_hand = -1.0
		_hint.text = "고블린의 손이 스쳤습니다!"
		var grab: Button = _row_button("CupCatch", "손목을 잡는다", _catch)
		await _wait(r.cup_trick_seconds[2])
		if token != _token:
			return
		grab.queue_free()
	_can_pick = true
	_hint.text = "금화가 든 컵을 고르세요."
	_row_button("CupQuit", "그만둔다 (판돈을 잃음)", func() -> void:
		_token += 1
		_game().quit()
		_finish())


func _catch() -> void:
	if _game().catch_hand():
		_token += 1
		_finish()


func _on_table(event: InputEvent) -> void:
	if not _can_pick or not (event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		return
	for i in 3:
		if absf((event as InputEventMouse).position.x - CUP_X[i]) < 60.0:
			_table.accept_event()
			choose(i)
			return


## 자리 i의 컵을 엶
func choose(i: int) -> void:
	if not _can_pick:
		return
	_can_pick = false
	_token += 1
	var token: int = _token
	_empty_row()
	_coin_at = _game().coin
	_coin_seen = true
	var right: bool = _game().pick(i)
	await _move(func(t: float) -> void: _lift_slot(i, t), 0.25)
	if not right:
		await _wait(0.35)
		await _move(func(t: float) -> void: _lift_slot(_game().coin, t), 0.25)
	await _wait(0.7)
	if token != _token:
		return
	if _game().over:
		_finish()
		return
	_hint.text = "맞혔습니다!"
	_row_button("CupTake", "가져간다 (금화 +%d)" % _game().village.night.rules.cup_wins[_game().step], func() -> void:
		_game().take()
		_finish())
	_row_button("CupAgain", "한 판 더 (맞히면 금화 +%d)" % _game().village.night.rules.cup_wins[_game().step + 1], func() -> void:
		_game().again()
		_round())


func _finish() -> void:
	_show_result("세 컵", "판에서 일어선다")


func _lift_slot(slot: int, t: float) -> void:
	for c in 3:
		if roundi(_at[c]) == slot:
			_lift[c] = t


func _empty_row() -> void:
	for child in _buttons.get_children():
		child.queue_free()


func _row_button(node_name: String, text: String, act: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(190, 38)
	b.pressed.connect(act)
	_buttons.add_child(b)
	return b


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _move(step: Callable, seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_method(func(t: float) -> void:
		step.call(t)
		if is_instance_valid(_table):
			_table.queue_redraw(), 0.0, 1.0, seconds)
	await tween.finished


func _slot_x(at: float) -> float:
	return CUP_X[0] + at * (CUP_X[1] - CUP_X[0])


func _draw_table() -> void:
	var c: Control = _table
	c.draw_rect(Rect2(20, 120, 580, 96), Color("4a1f3c"))
	c.draw_rect(Rect2(28, 128, 564, 80), Color("8c2f45"))
	c.draw_rect(Rect2(28, 128, 564, 8), Color("b04a58"))
	c.draw_rect(Rect2(20, 208, 580, 12), Color("6e3f34"))
	if _coin_seen:
		_coin(Vector2(_slot_x(_coin_at), CUP_Y + 8))
	var order: Array[int] = [0, 1, 2]
	if _front >= 0:  # 앞으로 지나는 컵을 나중에
		order.erase(_front)
		order.append(_front)
	for i in order:
		var y: float = CUP_Y - _lift[i] * 64.0
		if _front >= 0 and _at[i] != roundf(_at[i]):
			y += (18.0 if i == _front else -14.0) * _arc
		_cup(Vector2(_slot_x(_at[i]), y))
	if _hand >= 0.0:
		var x: float = lerpf(_slot_x(_hand_from), _slot_x(_coin_at), _hand)
		_coin(Vector2(x, CUP_Y + 6))
		_hand_at(Vector2(x, CUP_Y - 10))


## 도트 컵 (뒤집은 나무 컵): p = 아래 가운데
func _cup(p: Vector2) -> void:
	var rows: Array = [[6, "f0c06a"], [7, "e0a04c"], [7, "c98138"], [8, "c98138"], [8, "8a5230"], [9, "c98138"], [9, "c98138"], [10, "b06c30"], [10, "8a5230"], [11, "6e3f34"]]
	for r in rows.size():
		var w: float = float(rows[r][0])
		var y: float = p.y + (r - rows.size()) * PX * 1.6
		_table.draw_rect(Rect2(p.x - (w / 2.0 + 0.8) * PX, y, (w + 1.6) * PX, PX * 1.6 + 1), Color("2b1524"))
		_table.draw_rect(Rect2(p.x - w / 2.0 * PX, y, w * PX, PX * 1.6), Color(String(rows[r][1])))
		_table.draw_rect(Rect2(p.x - w / 2.0 * PX + PX, y, PX, PX * 1.6), Color(1, 1, 1, 0.18))


func _coin(p: Vector2) -> void:
	_table.draw_rect(Rect2(p.x - 14, p.y - 12, 28, 12), Color("2b1524"))
	_table.draw_rect(Rect2(p.x - 10, p.y - 12, 20, 12), Color("ffce4a"))
	_table.draw_rect(Rect2(p.x - 14, p.y - 8, 28, 4), Color("ffce4a"))
	_table.draw_rect(Rect2(p.x - 6, p.y - 10, 4, 4), Color("fff2b8"))


func _hand_at(p: Vector2) -> void:
	_table.draw_rect(Rect2(p.x - 18, p.y - 74, 28, 60), Color("2b1524"))
	_table.draw_rect(Rect2(p.x - 14, p.y - 74, 20, 58), Color("7da04a"))
	for i in 4:
		_table.draw_rect(Rect2(p.x - 20 + i * 10, p.y - 18, 8, 20 - (i % 2) * 4), Color("2b1524"))
		_table.draw_rect(Rect2(p.x - 18 + i * 10, p.y - 20, 5, 18 - (i % 2) * 4), Color("9cc25c"))


func _game() -> VillageCups:
	return play as VillageCups
