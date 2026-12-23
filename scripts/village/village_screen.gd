## 종족 마을 화면 (C-112 ⑤, screens.md ⑱-3): 영지처럼 위에서 본 작은 지도. 건물 · 사람을 누르면 영주가 걸어가 창을 엶.
## 밤 지도 위에 덮어 띄움 (밤 상태 그대로). [마을을 나간다] → closed
class_name VillageScreen
extends Control

signal closed

const MAP_AREA := Rect2(16, 56, 800, 560)
const PANEL_X: float = 832.0
const WALK_SPEED: float = 6.0  # 칸/초
const LORD_COLOR := Color(0.8, 0.12, 0.25)

var logic: VillageLogic
var _cell: float = 32.0
var _origin: Vector2 = Vector2.ZERO
var _lord: Vector2 = Vector2.ZERO
var _lord_target: Vector2 = Vector2.ZERO
var _going_to: String = ""  # 걸어가는 중인 건물 id
var _open_building: String = ""
var _people: Array[Dictionary] = []  # {pos, target, wait}
var _rng := RandomNumberGenerator.new()
var _title: Label
var _status: Label
var _box: VBoxContainer
var _log: Label
var _canvas: Control


func setup(night: NightMapLogic, data: VillageData) -> void:
	logic = VillageLogic.new(night, data)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.seed = hash(logic.data.id) + logic.night.day
	var size_v: Vector2 = Vector2(logic.data.size)
	_cell = floorf(minf(MAP_AREA.size.x / size_v.x, MAP_AREA.size.y / size_v.y))
	_origin = MAP_AREA.position + (MAP_AREA.size - size_v * _cell) / 2.0
	_lord = Vector2(logic.data.entry) + Vector2(0.5, 0.5)
	_lord_target = _lord
	for i in logic.data.people:
		var p: Vector2 = _random_open_cell()
		_people.append({"pos": p, "target": p, "wait": _rng.randf_range(0.0, 2.0)})
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.05, 0.08, 0.97)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_canvas = Control.new()
	_canvas.name = "VillageMap"
	_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_map)
	add_child(_canvas)
	_title = _label(Vector2(16, 12), 20)
	_status = _label(Vector2(PANEL_X, 16), 13)
	_box = VBoxContainer.new()
	_box.name = "VillageActions"
	_box.position = Vector2(PANEL_X, 70)
	_box.custom_minimum_size = Vector2(300, 0)
	_box.add_theme_constant_override("separation", 4)
	add_child(_box)
	_log = _label(Vector2(PANEL_X, 400), 12)
	_log.custom_minimum_size = Vector2(300, 0)
	_log.size = Vector2(300, 160)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var leave := Button.new()
	leave.name = "LeaveVillage"
	leave.text = "마을을 나간다"
	leave.focus_mode = Control.FOCUS_NONE
	leave.position = Vector2(PANEL_X, 590)
	leave.custom_minimum_size = Vector2(300, 36)
	leave.pressed.connect(_leave)
	add_child(leave)
	logic.night.message.connect(_on_message)
	_show_hint()
	_refresh()


func _exit_tree() -> void:
	if logic != null and logic.night.message.is_connected(_on_message):
		logic.night.message.disconnect(_on_message)


func _label(pos: Vector2, font: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _on_message(text: String) -> void:
	_log.text = text


func _leave() -> void:
	closed.emit()
	queue_free()


func _refresh() -> void:
	var state: String = "내 마을" if logic.occupied() else ("적대" if logic.hostile() else "우호")
	_title.text = "%s · %s · %s" % [logic.data.display_name, state, logic.night.clock_text(logic.night.minutes)]
	_status.text = "호감 %d · 오늘 밤 모은 금화 %d" % [logic.favor(), int(logic.night.loot.get("gold", 0))]
	_canvas.queue_redraw()


func _show_hint() -> void:
	_clear_box()
	var hint := Label.new()
	hint.text = "건물이나 사람을 누르면 영주가 걸어가요."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(300, 0)
	_box.add_child(hint)


func _clear_box() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()


## 건물 창: 할 수 있는 일 버튼 (잠긴 것은 이유)
func _show_building(bid: String) -> void:
	_open_building = bid
	_clear_box()
	var b: Dictionary = logic.data.building(bid)
	var head := Label.new()
	head.text = "%s — %s" % [String(b.name), String(b.get("tip", ""))]
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(300, 0)
	_box.add_child(head)
	for o in logic.options(bid):
		var button := Button.new()
		button.name = "Act_" + String(o.id).replace(":", "_")
		button.text = String(o.label) if bool(o.enabled) or o.id == "closed" else "%s — %s" % [o.label, o.reason]
		button.disabled = not bool(o.enabled)
		button.focus_mode = Control.FOCUS_NONE
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(300, 0)
		button.pressed.connect(func() -> void:
			logic.act(bid, String(o.id))
			_show_building(bid)
			_refresh())
		_box.add_child(button)


## 칸 좌표 (가운데 = +0.5) → 화면
func _to_screen(cell: Vector2) -> Vector2:
	return _origin + cell * _cell


func _to_cell(pos: Vector2) -> Vector2i:
	var c: Vector2 = (pos - _origin) / _cell
	return Vector2i(floori(c.x), floori(c.y))


func _inside(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, logic.data.size).has_point(cell)


func _random_open_cell() -> Vector2:
	for _i in 30:
		var c := Vector2i(_rng.randi_range(0, logic.data.size.x - 1), _rng.randi_range(0, logic.data.size.y - 1))
		if logic.data.building_at(c).is_empty():
			return Vector2(c) + Vector2(0.5, 0.5)
	return Vector2(logic.data.entry) + Vector2(0.5, 0.5)


## 건물 문 앞 (아래 가운데 한 칸 밑)
func _door(b: Dictionary) -> Vector2:
	var cell: Vector2i = b.cell
	var size_v: Vector2i = b.size
	return Vector2(cell.x + size_v.x / 2.0, minf(cell.y + size_v.y + 0.5, logic.data.size.y - 0.5))


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var cell: Vector2i = _to_cell(event.position)
	if not _inside(cell):
		return
	accept_event()
	click_cell(cell)


## 칸 클릭 (화면 테스트도 이걸 씀): 건물 → 문 앞으로 걸어가 창 · 사람 → 한마디 · 빈 땅 → 거기로 걸어감
func click_cell(cell: Vector2i) -> void:
	var b: Dictionary = logic.data.building_at(cell)
	if not b.is_empty():
		_going_to = String(b.id)
		_lord_target = _door(b)
		_clear_box()
		return
	for p in _people:
		if (p.pos as Vector2).distance_to(Vector2(cell) + Vector2(0.5, 0.5)) < 1.0:
			_log.text = _people_line()
			return
	_going_to = ""
	_lord_target = Vector2(cell) + Vector2(0.5, 0.5)


func _people_line() -> String:
	if logic.hostile():
		return "마을 사람이 문을 쾅 닫는다."
	if logic.occupied():
		return "마을 사람이 눈을 내리깔고 비켜선다."
	var by_race: Dictionary = {
		"dwarf": ["「밤에 인간이 다 오네.」", "「갱도 교대 시간이야, 비켜.」", "「얼굴이 창백하구먼. 맥주 한잔 하겠소?」"],
		"were": ["킁킁 냄새를 맡더니 한 걸음 물러난다.", "「달이 차오르면 다시 와.」", "「족장님 천막은 저쪽이다.」"],
		"goblin": ["「살 거야? 안 살 거야?」", "주머니를 뒤지려던 손이 영주의 눈빛에 얼어붙는다.", "「땅굴에선 위를 조심해. 아래도.」"],
		"wraith": ["망령이 스르르 벽 속으로 사라진다.", "「…기도 시간이 지났소.」", "촛불 하나가 영주를 따라 고개를 돌린다."],
	}
	var lines: Array = by_race.get(logic.data.race, by_race.dwarf)
	return String(lines[_rng.randi_range(0, lines.size() - 1)])


## 영주가 건물 문 앞에 바로 서게 (화면 테스트용)
func arrive_now() -> void:
	_lord = _lord_target
	_arrived()


func _arrived() -> void:
	if _going_to != "":
		var bid: String = _going_to
		_going_to = ""
		_show_building(bid)


func _process(delta: float) -> void:
	if _lord.distance_to(_lord_target) > 0.01:
		_lord = _lord.move_toward(_lord_target, WALK_SPEED * delta)
		if _lord.distance_to(_lord_target) <= 0.01:
			_arrived()
	for p in _people:
		if (p.pos as Vector2).distance_to(p.target) > 0.01:
			p.pos = (p.pos as Vector2).move_toward(p.target, 1.5 * delta)
		else:
			p.wait = float(p.wait) - delta
			if float(p.wait) <= 0.0:
				p.target = _random_open_cell()
				p.wait = _rng.randf_range(1.0, 4.0)
	_canvas.queue_redraw()


func _draw_map() -> void:
	var c: Control = _canvas
	var size_v: Vector2 = Vector2(logic.data.size)
	c.draw_rect(Rect2(_origin, size_v * _cell), logic.data.ground_color)
	for x in logic.data.size.x + 1:
		c.draw_line(_to_screen(Vector2(x, 0)), _to_screen(Vector2(x, size_v.y)), Color(1, 1, 1, 0.04))
	for y in logic.data.size.y + 1:
		c.draw_line(_to_screen(Vector2(0, y)), _to_screen(Vector2(size_v.x, y)), Color(1, 1, 1, 0.04))
	for b in logic.data.buildings:
		var rect := Rect2(_to_screen(Vector2(b.cell)), Vector2(b.size) * _cell)
		var open: bool = logic.is_open(b)
		c.draw_rect(rect.grow(-2), Color(b.color, 1.0 if open else 0.45))
		c.draw_rect(rect.grow(-2), Color(1.0, 0.85, 0.4) if String(b.id) == _open_building else Color(0, 0, 0, 0.6), false, 2.0)
		c.draw_string(ThemeDB.fallback_font, rect.position + Vector2(4, 16), String(b.name), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 8, 12, Color(1, 1, 1, 0.95 if open else 0.5))
		if not open:
			c.draw_string(ThemeDB.fallback_font, rect.position + Vector2(4, 32), "🔒 호감 %d" % int(b.get("favor", 0)) if not logic.hostile() else "🔒 적대", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 8, 11, Color(1, 0.7, 0.6))
	for p in _people:
		c.draw_circle(_to_screen(p.pos), _cell * 0.28, logic.data.people_color)
	var lord: Vector2 = _to_screen(_lord)
	var tex: Texture2D = PixelArt.character("lord")
	if tex != null:
		c.draw_texture_rect(tex, Rect2(lord + Vector2(-13.5, -34), Vector2(27, 36)), false)
	else:
		c.draw_rect(Rect2(lord + Vector2(-8, -16), Vector2(16, 16)), LORD_COLOR)
