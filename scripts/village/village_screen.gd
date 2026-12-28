## 종족 마을 화면 (C-112 ⑤ · C-322, screens.md ⑱-3): 지도 그림과 걷기 = VillageView, 여기는 오른쪽 창 · 기록 · 놀이 · 처음 글.
## 건물을 누르면 영주가 길을 찾아 걸어가 창을 엶.
## 밤 지도 위에 덮어 띄움 (밤 상태 그대로). [마을을 나간다] → closed
class_name VillageScreen
extends Control

signal closed

const MAP_AREA := Rect2(16, 56, 800, 560)
const PANEL_X: float = 832.0
const SCREEN_BOTTOM: float = 648.0

var logic: VillageLogic
var view: VillageView
var _play: PlayWindow
var _intro: Control
var _open_building: String = ""
var _rng := RandomNumberGenerator.new()
var _title: Label
var _status: Label
var _box: VBoxContainer
var _log: Label
var _leave_button: Button


func setup(night: NightMapLogic, data: VillageData) -> void:
	logic = VillageLogic.new(night, data)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.seed = hash(logic.data.id) + logic.night.day
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.05, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	view = VillageView.new()
	view.name = "VillageMap"
	view.setup(logic)
	view.place(MAP_AREA, SCREEN_BOTTOM)
	view.arrived.connect(_show_building)
	add_child(view)
	_title = _label(Vector2(16, 12), 20)
	_status = _label(Vector2(PANEL_X, 16), 14)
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
	_leave_button = leave
	logic.night.message.connect(_on_message)
	_show_hint()
	_refresh()
	_show_first()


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
	if is_instance_valid(_play):  # 놀이 중엔 못 나감
		return
	closed.emit()
	queue_free()


func _refresh() -> void:
	var state: String = "내 마을" if logic.occupied() else ("적대" if logic.hostile() else "우호")
	_title.text = "%s · %s · %s" % [logic.data.display_name, state, logic.night.clock_text(logic.night.minutes)]
	_status.text = "호감 %d · %s\n오늘 밤 모은 금화 %d" % [logic.favor(), logic.favor_name(), int(logic.night.loot.get("gold", 0))]
	view.open_building = _open_building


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
	view.open_building = bid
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
			if String(o.id) == "play":
				_start_play()
				return
			logic.act(bid, String(o.id))
			_show_building(bid)
			_refresh())
		_box.add_child(button)


## 놀이 (C-322): 지도 위에 덮음. 끝나면 그 건물 창으로
func _start_play() -> void:
	var play: VillagePlay = VillagePlay.make(logic)
	if play == null or not play.begin():
		return
	_play = PlayWindow.make(play)
	_play.name = "VillagePlayView"
	_play.position = Vector2(MAP_AREA.position.x, MAP_AREA.position.y)
	_play.size = MAP_AREA.size
	_play.done.connect(func() -> void:
		_play = null
		_leave_button.disabled = false
		_log.text = String(play.result.line)
		view.rebuild()
		_show_building(_open_building)
		_refresh())
	_leave_button.disabled = true
	_clear_box()
	add_child(_play)
	_refresh()


## 처음 들어간 마을 (런에 한 번): 글 한 줄 → 세바스 한 줄. 누르면 넘어감
func _show_first() -> void:
	var key: String = "seen:village:" + logic.data.id
	if logic.night.flags.has(key) or logic.data.first_text == "":
		return
	logic.night.flags[key] = true
	_intro = Control.new()
	_intro.name = "VillageFirst"
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_intro)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", PlayWindow.paper())
	panel.position = Vector2(MAP_AREA.position.x + 60, 480)
	panel.custom_minimum_size = Vector2(MAP_AREA.size.x - 120, 110)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(panel)
	var label := Label.new()
	label.name = "FirstText"
	label.text = logic.data.first_text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(MAP_AREA.size.x - 160, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	panel.add_child(label)
	var step: Array[int] = [0]
	_intro.gui_input.connect(func(event: InputEvent) -> void:
		if not (event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
			return
		_intro.accept_event()
		step[0] += 1
		if step[0] == 1 and logic.data.first_sebas != "":
			label.text = "세바스: 「%s」" % logic.data.first_sebas
		else:
			_intro.queue_free()
			_intro = null)


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		return
	var pos: Vector2 = (event as InputEventMouse).position - view.position
	if not Rect2(Vector2.ZERO, view.size).has_point(pos):
		return
	accept_event()
	click_at(pos)


## 지도 클릭 (view 안 좌표): 건물 → 문 앞으로 걸어가 창 · 사람 → 한마디 · 빈 땅 → 거기로 (못 가는 칸이면 가장 가까운 칸)
func click_at(pos: Vector2) -> void:
	var b: Dictionary = view.building_at_point(pos)
	if not b.is_empty():
		_clear_box()
		view.walk_to(logic.data.door(b), String(b.id))
		return
	for q in view.props_here():  # 부탁이 남긴 사람 (C-322)
		if q.has("say") and (view.to_view(Vector2(q.cell) + Vector2(0.5, 0.5)) + Vector2(0, -14)).distance_to(pos) < 28.0:
			_log.text = String(q.say)
			return
	for p in view.people:
		if (view.to_view(p.pos) + Vector2(0, -14)).distance_to(pos) < 26.0:
			_log.text = _people_line()
			return
	view.walk_to(view.to_cell(pos))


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
