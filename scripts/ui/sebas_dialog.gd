class_name SebasDialog
extends Control
## 세바스 대화창 (2026-12-09): 화면 아래 긴 글 상자 + 왼쪽에 상자 위로 선 세바스 도트 초상 + 오른쪽 아래 ▶.
## 클릭(또는 Enter · Space) = 다음 말 (글이 나오는 중이면 끝까지 보여 주기만). 마지막 말에서 고를 버튼이 나오면 버튼으로만 넘어감.
## 쓰는 법: setup(대사 목록, [{name, text}]) → 버튼을 누르면 chosen(name), 버튼이 없으면 마지막 말 다음 클릭에 chosen("")
## corner_text를 주면 글 상자 오른쪽 위에 작은 글씨 버튼 (처음 안내의 「안내 그만 보기」, C-061) → chosen("corner")

signal chosen(name: String)

var corner_text: String = ""
## 말 아래 · 단추 위의 작은 글 (고르면 무엇이 달라지는지 한 줄). 비우면 없음
var note_text: String = ""
## 뒤 화면을 어둡게 누르지 않음 (지도 훑어보기처럼 뒤를 보여 주며 말할 때, C-267)
var see_through: bool = false:
	set(value):
		see_through = value
		if has_node("Dim"):
			(get_node("Dim") as CanvasItem).visible = not value
var _corner: Button

const TYPE_SPEED: float = 40.0  # 초당 글자
const BOX_HEIGHT: float = 150.0
## 카드가 비켜 주는 초상 쪽 폭
const CARDS_SIDE: float = 390.0
const PORTRAIT: float = 300.0  # 도트 초상 높이 (상자 위로 섬)
## 세바스 자리 (왼쪽)에 서는 다른 사람: 이름 줄 → 초상 id
const OTHERS: Dictionary = {"상인": "merchant", "그레이": "h_grey", "로완": "rowan", "그림발트": "h_hargan"}

var _lines: Array[String] = []
var _choices: Array[Dictionary] = []
var _index: int = 0
var _shown: float = 0.0
var _time: float = 0.0
var _done: bool = false
var _text: Label
## 이름 줄 (줄 앞 「[토빈] 」이 있으면 그 줄만 그 사람 이름, C-076)
var _who: Label
## 도트 초상: 세바스 왼쪽 · 「[미라벨] 」 줄은 미라벨 오른쪽. 이름 다음 「{smile} 」이 있으면 그 표정 (Portraits.face_of), 상인은 왼쪽 (OTHERS), 그 밖의 사람 줄이면 초상 없음
var _face: TextureRect
var _face_r: TextureRect
## 글 상자 모양 (초상이 서는 쪽 안쪽 여백을 넓힘)
var _style: StyleBox
## 낮 영지의 땅 위면 밝은 종이 (C-217), 지하실 · 밤은 어두운 쪽
var _bright: bool = false
var _hint: Label
var _buttons: HBoxContainer
## 무거운 물음의 그림 카드 (2막, 상자 위). 보통 물음이면 null
var _cards: ChoiceCards


func setup(lines: Array[String], choices: Array = []) -> void:
	_lines = lines
	_choices.assign(choices)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:  # CanvasLayer 밑: 화면 크기로
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.visible = not see_through
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	# 아래 띠: [얼굴][글 상자]
	var band := HBoxContainer.new()
	band.name = "SebasBand"
	band.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	band.offset_left = 80
	band.offset_right = -80
	band.offset_top = -BOX_HEIGHT - 24
	band.offset_bottom = -24
	band.add_theme_constant_override("separation", 0)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(band)
	_build_faces()
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bright = CozyTheme.above_ground()
	if _bright:
		panel.theme = CozyTheme.theme()
	_style = CozyTheme.window(22.0) if _bright else MoonTheme.talk(22.0)
	_style.content_margin_top = 12
	_style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", _style)
	band.add_child(panel)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(col)
	_who = Label.new()
	_who.name = "SebasName"
	var who: Label = _who
	who.text = "세바스"
	who.add_theme_color_override("font_color", CozyTheme.ROSE if _bright else GameTheme.GOLD)
	GameTheme.title(who, 20)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who)
	if corner_text != "":
		_corner = Button.new()
		_corner.name = "GuideStop"
		_corner.text = corner_text
		_corner.flat = true
		_corner.focus_mode = Control.FOCUS_NONE
		_corner.add_theme_font_size_override("font_size", 13)
		_corner.add_theme_color_override("font_color", CozyTheme.INK2 if _bright else Color(0.8, 0.75, 0.9, 0.8))
		_corner.pressed.connect(func() -> void: _finish("corner"))
		head.add_child(_corner)
	_text = Label.new()
	_text.name = "SebasText"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.add_theme_font_size_override("font_size", GameTheme.read_size(19))
	_text.add_theme_color_override("font_color", CozyTheme.INK if _bright else Color(0.95, 0.92, 1.0))
	col.add_child(_text)
	if note_text != "":
		var note := Label.new()
		note.name = "SebasNote"
		note.text = note_text
		note.add_theme_font_size_override("font_size", 13)
		note.add_theme_color_override("font_color", CozyTheme.INK2 if _bright else Color(0.8, 0.75, 0.9, 0.8))
		note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(note)
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bottom)
	_buttons = HBoxContainer.new()
	_buttons.name = "SebasChoices"
	_buttons.add_theme_constant_override("separation", 12)
	_buttons.visible = false
	bottom.add_child(_buttons)
	var as_cards: bool = ChoiceCards.fits(_choices)
	var rest: Array[Button] = []
	for c: Dictionary in _choices:
		if as_cards and not ChoiceCards.card_of(c).is_empty():
			continue
		var b := Button.new()
		b.name = String(c.name)
		b.text = String(c.text)
		if c.get("main", false):
			b.add_theme_color_override("font_color", CozyTheme.WARN if _bright else Color(1.0, 0.85, 0.5))
		var n: String = String(c.name)
		b.pressed.connect(func() -> void: _finish(n))
		_buttons.add_child(b)
		rest.append(b)
	if as_cards:
		_buttons.add_child(DayKit.text(String(Act2Plan.CARD.ask_keys), 13, CozyTheme.INK2 if _bright else MoonTheme.INK2))
		_cards = ChoiceCards.new()
		_cards.theme = CozyTheme.theme() if _bright else MoonTheme.theme()
		_cards.setup(_choices, size.x - CARDS_SIDE - 24.0, _bright, rest)
		_cards.picked.connect(_finish)
		_cards.visible = false
		_cards.minimum_size_changed.connect(_place_cards)
		add_child(_cards)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(spacer)
	_hint = Label.new()
	_hint.name = "SebasNext"
	_hint.text = "▶"
	_hint.add_theme_color_override("font_color", CozyTheme.ROSE if _bright else MoonTheme.BLOOD)
	bottom.add_child(_hint)
	_show_line()


## 카드 자리: 상자 바로 위, 초상이 선 쪽을 비우고 나머지의 가운데
func _place_cards() -> void:
	var box: Vector2 = _cards.get_combined_minimum_size()
	var from: float = 24.0 if _face_r.visible else CARDS_SIDE
	_cards.size = box
	_cards.position = Vector2(from + (size.x - CARDS_SIDE - 24.0 - box.x) / 2.0, maxf(size.y - BOX_HEIGHT - 36.0 - box.y, 8.0)).round()


## 양쪽 얼굴: 세바스 (왼쪽) · 미라벨 (오른쪽)
func _build_faces() -> void:
	_face = TextureRect.new()
	_face.name = "SebasFace"
	_face.texture = Portraits.texture("sebas")
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_face.offset_left = 90
	_face.offset_right = 90 + PORTRAIT * 0.98
	_face.offset_top = -24 - 6 - PORTRAIT
	_face.offset_bottom = -24 - 6
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_face_r = TextureRect.new()  # 미라벨 (오른쪽, 「[미라벨] 」 줄)
	_face_r.name = "MirabelFace"
	_face_r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face_r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face_r.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_face_r.offset_left = -90 - PORTRAIT * 0.98
	_face_r.offset_right = -90
	_face_r.offset_top = -24 - 6 - PORTRAIT
	_face_r.offset_bottom = -24 - 6
	_face_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face_r.visible = false
	add_child(_face_r)


func _process(delta: float) -> void:
	_time += delta
	if _shown < _text.text.length():
		_shown += delta * TYPE_SPEED
		_text.visible_characters = int(_shown)
	var full: bool = _shown >= _text.text.length()
	var last_with_choices: bool = _is_last() and not _choices.is_empty()
	_buttons.visible = full and last_with_choices
	if _cards != null and _cards.visible != _buttons.visible:
		_cards.visible = _buttons.visible
		_place_cards()
	_hint.visible = full and not last_with_choices
	_hint.modulate.a = 0.4 + 0.6 * absf(sin(_time * 3.0))


func _show_line() -> void:
	var line: String = _lines[_index] if _index < _lines.size() else ""
	_who.text = "세바스"
	if line.begins_with("[") and line.contains("] "):
		_who.text = line.get_slice("]", 0).substr(1)
		line = line.substr(line.find("] ") + 2)
	var face: String = ""
	if line.begins_with("{") and line.contains("} "):
		face = line.get_slice("}", 0).substr(1)
		line = line.substr(line.find("} ") + 2)
	var mirabel: bool = _who.text == "미라벨"
	_face.visible = _who.text == "세바스" or OTHERS.has(_who.text)
	_face.texture = Portraits.texture(Portraits.face_of(String(OTHERS.get(_who.text, "sebas")), face))
	_face_r.visible = mirabel
	_face_r.texture = Portraits.texture(Portraits.face_of("mirabel", face)) if mirabel else null
	var portrait: bool = _face.visible or mirabel
	_style.content_margin_left = PORTRAIT * 0.98 + 24.0 if portrait and not mirabel else 22.0
	_style.content_margin_right = PORTRAIT * 0.98 + 24.0 if mirabel else 22.0
	_text.text = line
	_shown = 0.0
	_text.visible_characters = 0


func _is_last() -> bool:
	return _index >= _lines.size() - 1


## 다음 말 (글이 나오는 중이면 끝까지 보여 주기만). 마지막 말에 고를 버튼이 있으면 넘어가지 않음
func advance() -> void:
	if _done:
		return
	if _shown < _text.text.length():
		_shown = _text.text.length()
		_text.visible_characters = -1
		return
	if _is_last():
		if _choices.is_empty():
			_finish("")
		return
	_index += 1
	_show_line()


## 테스트 · 건너뛰기: 마지막 말을 다 보여 줌 (버튼이 있으면 버튼이 보임)
func skip_to_end() -> void:
	_index = maxi(_lines.size() - 1, 0)
	_show_line()
	_shown = _text.text.length()
	_text.visible_characters = -1
	_process(0.0)


func _finish(name: String) -> void:
	if _done:
		return
	_done = true
	chosen.emit(name)


## 입력은 여기서 먼저 받음 (영지 단축키 · 지도 클릭은 막음). 고를 버튼 위 클릭은 버튼이 받게 둠
func _input(event: InputEvent) -> void:
	var view: Viewport = get_viewport()  # 닫으면서 트리에서 빠지면 나중에는 null
	if _done or not is_visible_in_tree():
		return
	if event is InputEventMouse and _buttons.visible and _buttons.get_global_rect().has_point((event as InputEventMouse).position):
		return  # 고를 버튼 위 (누름 · 뗌 · 움직임)는 버튼이 받음
	if _cards != null and _cards.visible:
		if event is InputEventMouse and _cards.get_global_rect().has_point((event as InputEventMouse).position):
			return  # 그림 카드도 버튼
		if not event.is_echo() and _cards.use_key(event):
			view.set_input_as_handled()
			return
	if event is InputEventMouse and _corner != null and _corner.get_global_rect().has_point((event as InputEventMouse).position):
		return  # 「안내 그만 보기」도 버튼이 받음
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		advance()
	elif event.is_action_pressed("ui_accept"):
		advance()
	elif not (event is InputEventKey or event is InputEventMouseButton):
		return
	view.set_input_as_handled()
