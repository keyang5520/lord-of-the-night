class_name StoryScene
extends Control
## 글 장면 창 (C-075, screens.md): 배경 1장 + 인물 좌 · 우 최대 2명 + 아래 대사 상자 + 오른쪽 위 「건너뛰기 ▶▶」.
## 웹으로 치면 전체 화면 비주얼 노벨 컴포넌트. 데이터는 StoryScript (data/scenes/*.tres), 오프닝 · 엔딩 · 감찰관 등에 다시 씀.
## 넘기기: 클릭 · ui_accept (Space · Enter · 패드 A). 글이 찍히는 중이면 한 번에 다 보이고, 다시 누르면 다음 대사.
## 「건너뛰기」 · ui_cancel(Esc) = 바로 끝. 끝나면 finished. 보는 동안 영지 시계는 멈춤 (영지 화면이 이 창을 창으로 셈).
## 인물: 미라벨 · 세바스는 도트 초상 (표정 = Portraits), 그 밖은 색 동그라미 + 이름표 (표정은 이름표 아래 작은 글)

signal finished

const TYPE_SPEED: float = 30.0  # 초당 글자
const FADE: float = 0.35
const DIM: float = 0.45  # 말하지 않는 사람 밝기
## 인물: 이름 · 색 (도형 단계)
const PEOPLE: Dictionary = {
	"mirabel": ["미라벨", Color(0.62, 0.16, 0.28)],
	"sebas": ["세바스", Color(0.42, 0.42, 0.48)],
	"tobin": ["토빈", Color(0.6, 0.44, 0.26)],
	"finch": ["핀치", Color(0.35, 0.45, 0.62)],
	"martha": ["마르타", Color(0.66, 0.36, 0.26)],
	"h_bram": ["브람", Color(0.45, 0.36, 0.26)],
	"h_brann": ["브란", Color(0.5, 0.3, 0.26)],
	"h_kas": ["카스", Color(0.3, 0.32, 0.4)],
	"h_sera": ["세라", Color(0.3, 0.46, 0.32)],
	"h_elin": ["엘린", Color(0.6, 0.56, 0.44)],
}
## 표정 이름 → 이름표 아래 작은 글
const FACES: Dictionary = {"fang": "송곳니", "smug": "흥", "cry": "울먹임", "weak": "기진맥진", "cough": "헛기침", "happy": "웃음"}
## 배경 (도형): 하늘 · 땅 색
const BACKS: Dictionary = {
	"village_night": [Color(0.06, 0.07, 0.14), Color(0.12, 0.11, 0.1)],
	"cellar": [Color(0.07, 0.05, 0.04), Color(0.13, 0.1, 0.08)],
	"bandit_camp": [Color(0.08, 0.05, 0.03), Color(0.16, 0.11, 0.07)],
	"supper": [Color(0.2, 0.12, 0.08), Color(0.3, 0.19, 0.11)],
	"workshop_dawn": [Color(0.55, 0.42, 0.45), Color(0.3, 0.25, 0.18)],
}
const TEXT_COLOR: Color = Color(0.94, 0.9, 0.82)
const THOUGHT_COLOR: Color = Color(0.95, 0.35, 0.35)
const NARR_COLOR: Color = Color(0.78, 0.76, 0.84)

var script_data: StoryScript
var _page: int = -1
var _line: int = -1
var _seen: int = 0  # 지금까지 보인 대사 수 (▼ n / 전체)
var _total: int = 0
var _left: String = ""
var _right: String = ""
var _speaker: String = ""  # 말하는 인물 id ("" = 해설)
var _kind: String = "say"
var _bg: String = ""
var _shown: float = 0.0
var _fade: float = 1.0
var _fade_to: float = 0.0
var _after_fade: Callable = Callable()
var _done: bool = false

var _art: Control
var _over: Control
var _black: ColorRect
var _box: PanelContainer
var _name: Label
var _text: Label
var _hint: Label
var _say_style: StyleBoxFlat
var _whisper_style: StyleBoxFlat
var skip_button: Button
var _lamp: GateLampArt


func setup(p_script: StoryScript) -> void:
	script_data = p_script


func _ready() -> void:
	name = "StoryScene"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_art = Control.new()
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_art)
	add_child(_art)
	_say_style = StyleBoxFlat.new()
	_say_style.bg_color = Color(MoonTheme.PARCH, 0.95)
	_say_style.border_color = MoonTheme.SILVER
	_say_style.border_width_top = 2
	_say_style.set_content_margin_all(14)
	_say_style.content_margin_left = 28
	_say_style.content_margin_right = 28
	_whisper_style = _say_style.duplicate()
	_whisper_style.bg_color = Color(0.08, 0.07, 0.1, 0.8)
	_whisper_style.border_width_top = 0  # 점선 말풍선은 _over가 그림
	_box = PanelContainer.new()
	_box.name = "StoryBox"
	_box.add_theme_stylebox_override("panel", _say_style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.custom_minimum_size = Vector2(0, 124)
	add_child(_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(col)
	_name = Label.new()
	_name.name = "StoryName"
	_name.add_theme_font_size_override("font_size", 15)
	_name.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
	col.add_child(_name)
	_text = Label.new()
	_text.name = "StoryText"
	_text.add_theme_font_size_override("font_size", 18)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_text)
	_hint = Label.new()
	_hint.name = "StoryCount"
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(_hint)
	_over = Control.new()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	add_child(_over)
	skip_button = Button.new()
	skip_button.name = "StorySkip"
	skip_button.text = "건너뛰기 ▶▶"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.tooltip_text = "장면 건너뛰기 (Esc)"
	skip_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip_button.position = Vector2(-140, 16)
	skip_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip_button.pressed.connect(skip)
	add_child(skip_button)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	move_child(_black, 1)  # 그림 위, 대사 상자 · 버튼 아래
	if script_data == null or script_data.pages.is_empty():
		_finish.call_deferred()
		return
	_total = script_data.line_count()
	_next()


func _process(delta: float) -> void:
	if _done:
		return
	_fade = move_toward(_fade, _fade_to, delta / FADE)
	if _fade == _fade_to and _after_fade.is_valid():
		var call: Callable = _after_fade
		_after_fade = Callable()
		call.call()
	_black.color.a = _fade
	if _fade_to == 0.0 and _shown < _text.text.length():
		_shown += delta * TYPE_SPEED
		_text.visible_characters = int(_shown)
	_hint.text = "%s%d / %d" % ["▼ · " if typing_done() else "", _seen, _total]
	_art.queue_redraw()
	_over.queue_redraw()


## 입력은 여기서 다 받음 (영지 단축키 · 지도 클릭보다 먼저)
func _input(event: InputEvent) -> void:
	if _done or not is_visible_in_tree():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if skip_button.get_global_rect().has_point(event.position):
			skip()
		else:
			advance()
	elif event.is_action_pressed("ui_cancel"):
		skip()
	elif event.is_action_pressed("ui_accept"):
		advance()
	elif not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()


func typing_done() -> bool:
	return _shown >= _text.text.length()


## 다음 (글이 찍히는 중이면 끝까지 보여 주기만)
func advance() -> void:
	if _done or _after_fade.is_valid():
		return
	if not typing_done():
		_shown = _text.text.length()
		_text.visible_characters = -1
		return
	_next()


## 건너뛰기: 바로 장면 끝
func skip() -> void:
	_finish()


## 지금 대사 종류 · 말하는 사람 (테스트 · 화면용)
func current_kind() -> String:
	return _kind


func current_speaker() -> String:
	return _speaker


func _next() -> void:
	var lines: Array = script_data.pages[_page].get("lines", []) if _page >= 0 else []
	if _page >= 0 and _line + 1 < lines.size():
		_line += 1
		_show_line(lines[_line])
		return
	if _page + 1 >= script_data.pages.size():
		_fade_to = 1.0
		_after_fade = _finish
		return
	var first: bool = _page < 0
	_show_blank()
	_fade_to = 1.0
	_after_fade = func() -> void:
		_page += 1
		_line = 0
		var page: Dictionary = script_data.pages[_page]
		_bg = String(page.get("bg", ""))
		_left = String(page.get("left", ""))
		_right = String(page.get("right", ""))
		_show_lamp(String(page.get("lamp", "")))
		_fade_to = 0.0
		var page_lines: Array = page.get("lines", [])
		if page_lines.is_empty():
			_show_blank()
		else:
			_show_line(page_lines[0])
	if first:
		_fade = 1.0
		_after_fade.call()
		_after_fade = Callable()


## 이 장에 성문 등 그림을 가운데 띄움 ("" = 없음, C-260)
func _show_lamp(look: String) -> void:
	if is_instance_valid(_lamp):
		_lamp.queue_free()
	_lamp = null
	if look == "":
		return
	_lamp = GateLampArt.new(look)
	add_child(_lamp)
	move_child(_lamp, _art.get_index() + 1)
	_lamp.size = _lamp.custom_minimum_size
	_lamp.position = Vector2((size.x - _lamp.size.x) / 2.0, size.y * 0.16)


func _show_blank() -> void:
	_name.text = ""
	_text.text = ""
	_shown = 0.0


func _show_line(line: Dictionary) -> void:
	_seen += 1
	if line.has("left"):
		_left = String(line.left)
	if line.has("right"):
		_right = String(line.right)
	_speaker = String(line.get("who", ""))
	_kind = String(line.get("kind", "say" if _speaker != "" else "narr"))
	if line.has("face") and _speaker != "":  # 말하는 쪽 그림의 표정을 바꿈
		if _who(_left) == _speaker:
			_left = String(line.face)
		elif _who(_right) == _speaker:
			_right = String(line.face)
	var person: String = String(PEOPLE.get(_speaker, [_speaker])[0]) if _speaker != "" else ""
	match _kind:
		"thought":
			_name.text = "%s (속마음)" % person
		"whisper":
			_name.text = "%s (속삭임)" % person
		"small":
			_name.text = "%s (작게)" % person
		_:
			_name.text = person
	_name.visible = _name.text != ""
	_text.text = String(line.get("text", ""))
	var size_px: int = 14 if _kind in ["whisper", "small"] else 18
	_text.add_theme_font_size_override("font_size", size_px)
	_text.add_theme_color_override("font_color", THOUGHT_COLOR if _kind == "thought" else (NARR_COLOR if _kind == "narr" else TEXT_COLOR))
	_box.add_theme_stylebox_override("panel", _whisper_style if _kind == "whisper" else _say_style)
	_shown = 0.0
	_text.visible_characters = 0


## "tobin/cry" → "tobin"
static func _who(slot: String) -> String:
	return slot.get_slice("/", 0)


static func _face(slot: String) -> String:
	return slot.get_slice("/", 1) if slot.contains("/") else ""


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()


# ── 그림 (도형) ─────────────────────────────────────

func _draw_art() -> void:
	var view: Vector2 = _art.size
	var colors: Array = BACKS.get(_bg, [Color(0.05, 0.05, 0.07), Color(0.1, 0.1, 0.1)])
	_art.draw_rect(Rect2(Vector2.ZERO, view), colors[0])
	_art.draw_rect(Rect2(Vector2(0, view.y * 0.62), Vector2(view.x, view.y * 0.38)), colors[1])
	match _bg:
		"village_night":  # 빈 집 지붕 몇 채 · 달
			_art.draw_circle(Vector2(view.x * 0.82, view.y * 0.16), 26, Color(0.9, 0.88, 0.78, 0.8))
			for i in 4:
				var x: float = view.x * (0.08 + i * 0.24)
				_art.draw_rect(Rect2(x, view.y * 0.44, 110, 80), Color(0.1, 0.09, 0.1))
				_art.draw_colored_polygon(PackedVector2Array([Vector2(x - 10, view.y * 0.44), Vector2(x + 55, view.y * 0.34), Vector2(x + 120, view.y * 0.44)]), Color(0.16, 0.08, 0.08))
		"cellar":  # 돌벽 · 등불 하나 · 사슬
			for y in 5:
				for x in 10:
					_art.draw_rect(Rect2(x * view.x / 10.0 + (20 if y % 2 else 0), y * view.y * 0.12, view.x / 10.0 - 4, view.y * 0.12 - 4), Color(0.12, 0.09, 0.07))
			var lamp := Vector2(view.x * 0.5, view.y * 0.2)
			_art.draw_circle(lamp, 120, Color(1.0, 0.7, 0.3, 0.08))
			_art.draw_circle(lamp, 10, Color(1.0, 0.8, 0.4))
			for i in 6:
				_art.draw_circle(Vector2(view.x * 0.62 + i * 10, view.y * 0.3 + i * 14), 4, Color(0.45, 0.45, 0.5))
		"supper":  # 식당 (C-260): 걸린 등 셋 · 긴 식탁
			for i in 3:
				var hang := Vector2(view.x * (0.3 + i * 0.2), view.y * 0.14)
				_art.draw_line(Vector2(hang.x, 0), hang, Color(0.12, 0.08, 0.05), 3)
				_art.draw_circle(hang, 90, Color(1.0, 0.7, 0.3, 0.07))
				_art.draw_circle(hang, 9, Color(1.0, 0.82, 0.45))
			_art.draw_rect(Rect2(view.x * 0.16, view.y * 0.56, view.x * 0.68, view.y * 0.07), Color(0.42, 0.27, 0.15))
			for i in 7:
				_art.draw_circle(Vector2(view.x * (0.22 + i * 0.093), view.y * 0.58), 11, Color(0.85, 0.8, 0.7))
		"workshop_dawn":  # 다 쓰러진 작업장 · 해
			_art.draw_circle(Vector2(view.x * 0.15, view.y * 0.3), 34, Color(1.0, 0.75, 0.5, 0.8))
			_art.draw_rect(Rect2(view.x * 0.55, view.y * 0.4, 220, 110), Color(0.35, 0.27, 0.2))
			_art.draw_line(Vector2(view.x * 0.55, view.y * 0.4), Vector2(view.x * 0.55 + 220, view.y * 0.48), Color(0.2, 0.15, 0.1), 6)
	_draw_person(_left, Vector2(view.x * 0.26, view.y * 0.48), true)
	_draw_person(_right, Vector2(view.x * 0.74, view.y * 0.48), false)


func _draw_person(slot: String, at: Vector2, left: bool) -> void:
	var who: String = _who(slot)
	if who == "" or not PEOPLE.has(who):
		return
	var info: Array = PEOPLE[who]
	var lit: bool = _speaker == "" or _speaker == who
	var shade: float = 1.0 if lit else DIM
	var tex: Texture2D = Portraits.texture(Portraits.face_of(who, _face(slot))) if who in ["mirabel", "sebas"] or who.begins_with("h_") else null
	if tex != null:  # 도트 초상: 대사 상자 위에 섬 (말하지 않는 쪽은 어둡게)
		var view: Vector2 = _art.size
		var box_top: float = view.y - maxf(_box.size.y, 124.0)
		var ph: float = minf(DialogBox.PORTRAIT_H, view.y * 0.62)
		var pw: float = ph * float(tex.get_width()) / float(tex.get_height())
		var px: float = view.x * 0.06 if left else view.x * 0.94 - pw
		_art.draw_texture_rect(tex, Rect2(Vector2(px, box_top + DialogBox.PORTRAIT_SINK - ph), Vector2(pw, ph)), false, Color(shade, shade, shade, 1.0))
		return
	var color: Color = (info[1] as Color) * Color(shade, shade, shade, 1.0)
	_art.draw_circle(at, 72, color)
	_art.draw_arc(at, 72, 0, TAU, 48, Color(1, 1, 1, 0.25 * shade), 2)
	var font: Font = ThemeDB.fallback_font
	var tag: String = String(info[0])
	_art.draw_string(font, at + Vector2(-40, 100), tag, HORIZONTAL_ALIGNMENT_CENTER, 80, 18, Color(1, 1, 1, shade))
	var face: String = String(FACES.get(_face(slot), _face(slot)))
	if face != "":
		_art.draw_string(font, at + Vector2(-50, 120), "(%s)" % face, HORIZONTAL_ALIGNMENT_CENTER, 100, 12, Color(1, 1, 1, 0.6 * shade))


## 속삭임: 대사 상자 둘레 점선 말풍선
func _draw_over() -> void:
	if _kind != "whisper" or _done:
		return
	var r: Rect2 = Rect2(_box.global_position - global_position, _box.size).grow(-6)
	var dash: float = 10.0
	var color := Color(1, 1, 1, 0.55)
	for edge: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
		var a: Vector2 = edge[0]
		var b: Vector2 = edge[1]
		var length: float = a.distance_to(b)
		var t: float = 0.0
		while t < length:
			_over.draw_line(a.lerp(b, t / length), a.lerp(b, minf(t + dash, length) / length), color, 1.5)
			t += dash * 2.0
