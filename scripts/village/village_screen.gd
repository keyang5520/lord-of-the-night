## 종족 마을 화면 (C-112 ⑤ · C-322 · C-337, screens.md ⑱-3): 화면 전체가 풍경 (VillageView), 여기는 그 위의 제목 상자 · 건물 창 · 기록 글 · 놀이 · 처음 글.
## 건물을 누르면 그 건물 반대쪽에 창이 뜸 (미라벨은 안 보임, C-333). 빈 땅 · Esc로 창을 닫음.
## 밤 지도 위에 덮어 띄움 (밤 상태 그대로). [마을을 나간다] → closed
class_name VillageScreen
extends Control

signal closed
## 이미 이은 포탈을 누름 (C-335): 밤 지도 화면이 포탈 지도를 띄움
signal portal_pressed

const SCREEN := Vector2(1152, 648)  # 기본 창. 아래 자리는 이 창에서 잰 것이고, 창이 커지면 창 끝 · 가운데에서 같은 거리로 옮김 (_place_ui)
const TITLE_BOX := Rect2(12, 10, 332, 52)
const PANEL_Y: float = 74.0
const PANEL_W: float = 332.0  # 제목 상자와 같은 너비
const PANEL_MAX_H: float = 528.0
const PANEL_RIGHT_X: float = 808.0  # 누른 건물이 화면 왼쪽 반에 있을 때
const PANEL_LEFT_X: float = 12.0  # 오른쪽 반에 있을 때
const LOG_BOX := Rect2(296, 596, 560, 40)
const LOG_SECONDS: float = 5.0  # 기록 글이 보이는 시간
const LEAVE_BOX := Rect2(1000, 608, 142, 34)
const PLAY_BOX := Rect2(176, 44, 800, 560)
const PLAY_DIM: float = 0.45  # 놀이 뒤 풍경을 덮는 검정
const PAPER_W: float = 680.0  # 처음 글 · 세바스 한마디 종이 (가로 가운데)
const PAPER_LOW_Y: float = 480.0  # 처음 글
const PAPER_HIGH_Y: float = 64.0  # 세바스 한마디: 위쪽, 빛나는 포탈을 안 가리게
const HINT: String = "건물이나 마을 사람을 누르세요."

var logic: VillageLogic
var view: VillageView
var _play: PlayWindow
var _play_dim: ColorRect
var _intro: Control
var _open_building: String = ""
var _said: String = ""  # 이 건물에서 방금 들은 말 · 한 일: 창을 닫을 때까지 창 안에 (C-348)
var _rng := RandomNumberGenerator.new()
var _title: Label
var _status: Label
var _panel: PanelContainer
var _scroll: ScrollContainer
var _box: VBoxContainer
var _log_box: PanelContainer
var _log: Label
var _log_left: float = 0.0
var _leave_button: Button
var _paper: PanelContainer  # 처음 글 · 세바스 한마디 종이
var _paper_low: bool = false  # 창 아래에서 잰 자리 (처음 글)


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
	add_child(view)
	var head := PanelContainer.new()
	head.name = "VillageTitle"
	head.add_theme_stylebox_override("panel", MoonTheme.window(0.92, 8.0))
	head.position = TITLE_BOX.position
	head.custom_minimum_size = TITLE_BOX.size
	head.size = TITLE_BOX.size
	head.mouse_filter = Control.MOUSE_FILTER_STOP
	head.mouse_entered.connect(_off_map)
	add_child(head)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 0)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(lines)
	_title = _label(lines, 15)
	_status = _label(lines, 13)
	_status.add_theme_color_override("font_color", MoonTheme.INK2)
	_panel = PanelContainer.new()
	_panel.name = "VillagePanel"
	_panel.add_theme_stylebox_override("panel", MoonTheme.window(0.96, 10.0))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.mouse_entered.connect(_off_map)
	_panel.visible = false
	add_child(_panel)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(PANEL_W - 20.0, 0)
	_panel.add_child(_scroll)
	_box = VBoxContainer.new()
	_box.name = "VillageActions"
	_box.custom_minimum_size = Vector2(PANEL_W - 28.0, 0)
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 4)
	_scroll.add_child(_box)
	_box.minimum_size_changed.connect(_fit_panel)  # 「글자 크게」는 글을 놓은 뒤에 커짐
	_log_box = PanelContainer.new()
	_log_box.name = "VillageLog"
	_log_box.add_theme_stylebox_override("panel", MoonTheme.float_panel(0.9, 6.0))
	_log_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_box.visible = false
	add_child(_log_box)
	_log = _label(_log_box, 13)
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log.max_lines_visible = 3
	_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var leave := Button.new()
	leave.name = "LeaveVillage"
	leave.text = "마을을 나간다"
	leave.focus_mode = Control.FOCUS_NONE
	leave.custom_minimum_size = LEAVE_BOX.size
	leave.size = LEAVE_BOX.size
	MoonTheme.style_button(leave)
	leave.pressed.connect(_leave)
	leave.mouse_entered.connect(_off_map)
	add_child(leave)
	_leave_button = leave
	logic.night.message.connect(_on_message)
	_refresh()
	_note.call_deferred(HINT)  # 「○○로 들어갔다」 기록 글 다음에: 처음 5초는 안내 글
	_show_first()
	_place_ui()
	get_viewport().size_changed.connect(_place_ui)


## 기본 창보다 넓고 높은 만큼
func _extra() -> Vector2:
	return get_viewport_rect().size - SCREEN


## 창 크기에 맞춰 풍경과 그 위의 것을 다시 놓음 (밤 지도 _place_ui와 같은 방식)
func _place_ui() -> void:
	if not is_inside_tree():
		return
	var extra: Vector2 = _extra()
	view.fit(get_viewport_rect().size)
	_off_map()
	_leave_button.position = LEAVE_BOX.position + extra
	if _panel.visible:
		_place_panel(_open_building)
	if is_instance_valid(_play):
		_play.position = PLAY_BOX.position + (extra / 2.0).round()
	if is_instance_valid(_paper):
		_paper.position = Vector2(roundf((SCREEN.x + extra.x - PAPER_W) / 2.0), PAPER_LOW_Y + extra.y if _paper_low else PAPER_HIGH_Y)
	_place_log()


func _exit_tree() -> void:
	if logic != null and logic.night.message.is_connected(_on_message):
		logic.night.message.disconnect(_on_message)


func _label(parent: Control, font: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", MoonTheme.INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _on_message(text: String) -> void:
	_note(text)


## 기록 글 한 줄: 5초 보이고 사라짐. 건물 창이 열려 있으면 그 창 아래쪽에
func _note(text: String) -> void:
	_log.text = text
	_log_left = LOG_SECONDS if text != "" else 0.0
	_place_log()


func _place_log() -> void:
	_log_box.visible = _log_left > 0.0 and _log.text != ""
	if not _log_box.visible:
		return
	var extra: Vector2 = _extra()
	var box := Rect2(LOG_BOX.position + Vector2(roundf(extra.x / 2.0), extra.y), LOG_BOX.size)
	if _panel.visible:
		box = Rect2(_panel.position.x, minf(_panel.position.y + _panel.size.y + 6.0, box.position.y), PANEL_W, LOG_BOX.size.y)
	_log.custom_minimum_size = Vector2(box.size.x - 12.0, 0)
	_log_box.position = box.position
	_log_box.size = Vector2(box.size.x, 0)


func _process(delta: float) -> void:
	if _log_left > 0.0:
		_log_left -= delta
	_place_log()


## 마우스가 창 · 단추 위에 있으면 뒤 건물이 안 밝아지고 안 눌림
func _off_map() -> void:
	if view != null:
		view.point_at(Vector2.INF)
	mouse_default_cursor_shape = CURSOR_ARROW


func _leave() -> void:
	if is_instance_valid(_play):  # 놀이 중엔 못 나감
		return
	if logic.night.take_link_reminder(logic.night.village_site(logic.data.id)):  # 포탈을 안 잇고 나가려 함 (C-335): 한 번만 붙잡음
		_say("포탈이 아직 빛나고 있습니다. 눌러 두시면 돌아가실 때 걷지 않으셔도 됩니다.")
		return
	closed.emit()
	queue_free()


## 지도 위쪽 종이에 세바스 한마디. 누르면 닫힘
func _say(text: String) -> void:
	if is_instance_valid(_intro):
		_intro.queue_free()
	_intro = Control.new()
	_intro.name = "VillageSay"
	_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_intro)
	_paper_label("세바스: 「%s」" % text, false)
	_intro.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_intro.accept_event()
			_intro.queue_free()
			_intro = null)


func _refresh() -> void:
	var state: String = "내 마을" if logic.occupied() else ("적대" if logic.hostile() else "우호")
	_title.text = "%s · %s · %s" % [logic.data.display_name, state, logic.night.clock_text(logic.night.minutes)]
	_status.text = "호감 %d · %s / 오늘 밤 금화 %d" % [logic.favor(), logic.favor_name(), int(logic.night.loot.get("gold", 0))]
	view.open_building = _open_building


## 건물 창을 닫음 (빈 땅 · Esc)
func close_panel() -> void:
	_said = ""
	_open_building = ""
	view.open_building = ""
	_clear_box()
	_panel.visible = false
	_place_log()


func panel_open() -> bool:
	return _panel.visible


func _clear_box() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()


## 건물 창: 할 수 있는 일 버튼 (잠긴 것은 이유)
func _show_building(bid: String) -> void:
	if bid != _open_building:
		_said = ""
	_open_building = bid
	view.open_building = bid
	_clear_box()
	var b: Dictionary = logic.data.building(bid)
	var width: float = PANEL_W - 28.0
	_box.add_child(VillageChoice.wrapped(String(b.name), 17, MoonTheme.INK, width))
	if String(b.get("tip", "")) != "":
		_box.add_child(VillageChoice.wrapped(String(b.tip), 13, MoonTheme.INK2, width))
	if _said != "":
		var said: Label = VillageChoice.wrapped(_said, 14, MoonTheme.SILVER_HI, width - 20.0)
		said.name = "VillageSaid"
		var paper := PanelContainer.new()
		paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
		paper.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.DOING, 1, 10.0))
		paper.add_child(said)
		_box.add_child(paper)
	for o in logic.options(bid):
		var button: VillageChoice = VillageChoice.make(o, width)
		button.pressed.connect(func() -> void:
			if String(o.id) == "play":
				_start_play()
				return
			_log.text = ""
			logic.act(bid, String(o.id))
			_said = _log.text  # 기록 글 상자 (5초) 대신 창 안에
			_log_left = 0.0
			_show_building(bid)
			_refresh())
		_box.add_child(button)
	_place_panel(bid)


func _fit_panel() -> void:
	_scroll.custom_minimum_size.y = minf(_box.get_combined_minimum_size().y, PANEL_MAX_H - 20.0)
	if _panel.visible:
		_panel.set_deferred("size", Vector2(PANEL_W, 0))
		_place_log.call_deferred()


## 창은 누른 건물의 반대쪽에 (건물이 풍경 가운데보다 왼쪽이면 오른쪽). 내용만큼 길어지고 528을 넘으면 안에서 스크롤
func _place_panel(bid: String) -> void:
	_panel.visible = true
	_fit_panel()
	_panel.position = Vector2(PANEL_RIGHT_X + _extra().x if view.spot(bid).x < VillageView.LAND.x / 2.0 else PANEL_LEFT_X, PANEL_Y)
	_panel.size = Vector2(PANEL_W, 0)
	_place_log()


## 놀이 (C-322): 지도 위에 덮음. 끝나면 그 건물 창으로
func _start_play() -> void:
	var play: VillagePlay = VillagePlay.make(logic)
	if play == null or not play.begin():
		return
	_play = PlayWindow.make(play)
	_play.name = "VillagePlayView"
	_play.position = PLAY_BOX.position + (_extra() / 2.0).round()
	_play.size = PLAY_BOX.size
	var bid: String = _open_building
	_play_dim = ColorRect.new()  # 뒤 풍경은 어둡게 (화면 전체) · 풍경이 안 눌리게
	_play_dim.name = "VillagePlayDim"
	_play_dim.color = Color(0, 0, 0, PLAY_DIM)
	_play_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_play.done.connect(func() -> void:
		_play = null
		_play_dim.queue_free()
		_leave_button.disabled = false
		view.rebuild()
		_show_building(bid)
		_note(String(play.result.line))
		_refresh())
	_leave_button.disabled = true
	_clear_box()
	_panel.visible = false
	_off_map()
	add_child(_play_dim)
	add_child(_play)
	_play.backdrop.color.a = 0.0
	_refresh()


## _intro 위 종이 한 장 + 글
func _paper_label(text: String, low: bool) -> Label:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", PlayWindow.paper())
	panel.custom_minimum_size = Vector2(PAPER_W, 110)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro.add_child(panel)
	var label := Label.new()
	label.name = "FirstText"
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(PAPER_W - 40.0, 0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	panel.add_child(label)
	_paper = panel
	_paper_low = low
	_place_ui()
	return label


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
	var label: Label = _paper_label(logic.data.first_text, true)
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


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and view != null:
		view.point_at(Vector2.INF)


## Esc: 건물 창이 열려 있으면 그것만 닫음. 없을 때는 지금처럼 (밤 지도 화면이 받음)
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and panel_open() and not is_instance_valid(_play) and not is_instance_valid(_intro):
		get_viewport().set_input_as_handled()
		UiSounds.cue("cancel")
		close_panel()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape = CURSOR_POINTING_HAND if view.point_at((event as InputEventMouseMotion).position - view.position) else CURSOR_ARROW
		return
	if not (event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
		return
	var pos: Vector2 = (event as InputEventMouse).position - view.position
	if not Rect2(Vector2.ZERO, view.size).has_point(pos):
		return
	accept_event()
	click_at(pos)


## 풍경 클릭 (view 안 좌표): 건물 → 바로 창 · 사람 → 한마디 · 빈 땅 → 열린 창을 닫음
func click_at(pos: Vector2) -> void:
	var b: Dictionary = view.building_at_point(pos)
	if not b.is_empty():
		if String(b.id) == VillageData.GATE:
			var base: String = logic.night.village_site(logic.data.id)
			if logic.night.base_open(base):  # 이미 이은 포탈 (C-335): 포탈 지도
				_show_building(VillageData.GATE)
				portal_pressed.emit()
				return
			logic.night.link_base(base)  # 누르는 순간 성과 이어짐 (C-335)
		_show_building(String(b.id))
		return
	var left: Dictionary = view.prop_at_point(pos)
	if not left.is_empty():
		_note(String(left.say))
	elif not view.person_at_point(pos).is_empty():
		_note(_people_line())
	else:
		close_panel()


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
