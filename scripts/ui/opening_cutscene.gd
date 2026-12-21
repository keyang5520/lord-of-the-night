class_name OpeningCutscene
extends Control
## 새 게임 오프닝 컷씬 (act1-tutorial.md 0장, 2026-12-08). 웹으로 치면 전체 화면 슬라이드쇼 컴포넌트:
## 장면 4개 (불타는 성 · 도망치는 마차 · 안개 숲 · 새벽의 옛 마을)를 도형으로 그리고, 아래 자막이 한 글자씩 나옴.
## 클릭 · Space · Enter = 다음 (글이 나오는 중이면 한 번에 다 보임), Esc · 「건너뛰기」 = 끝. 끝나면 finished 시그널.
## 대사는 데이터 (RunPlan.opening_lines · opening_scenes, stage1_field.tres) — 미확정.

signal finished

## 테스트용: 다음 한 번은 컷씬 없이 바로 끝 (ui 테스트가 오프닝 창부터 보려고)
static var skip_next: bool = false

## 그림 좌표계 (도트 느낌: 320×180을 화면에 맞춰 키움)
const VIEW: Vector2 = Vector2(320, 180)
const TYPE_SPEED: float = 28.0  # 초당 글자
const FADE: float = 0.45
## 장면 도트 그림 (pixelcore로 만든 320×180, 원본은 art/source/opening/pc/<장면>/make_brief.py)
const PICTURE_PATH: String = "res://assets/cutscene/opening_%d.png"
const PICTURE_COUNT: int = 4

var _pictures: Dictionary = {}

var lines: PackedStringArray = []
var scenes: PackedInt32Array = []
var _index: int = -1
var _scene: int = 0
var _time: float = 0.0
var _shown: float = 0.0
var _fade: float = 1.0  # 0 = 장면이 보임, 1 = 검정
var _fade_to: float = 0.0
var _after_fade: Callable = Callable()
var _done: bool = false

var _art: Control
var _black: ColorRect
var _box: PanelContainer
var _name: Label
var _text: Label
var _hint: Label
var skip_button: Button


func setup(p_lines: PackedStringArray, p_scenes: PackedInt32Array) -> void:
	lines = p_lines
	scenes = p_scenes


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_art = Control.new()
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_art)
	add_child(_art)
	# 자막 상자 (아래)
	_box = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.03, 0.06, 0.82)
	style.border_color = Color(0.85, 0.68, 0.32, 0.7)
	style.border_width_top = 2
	style.set_content_margin_all(14)
	style.content_margin_left = 28
	style.content_margin_right = 28
	_box.add_theme_stylebox_override("panel", style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_box.custom_minimum_size = Vector2(0, 112)
	add_child(_box)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(col)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 15)
	_name.add_theme_color_override("font_color", Color(1.0, 0.8, 0.35))
	col.add_child(_name)
	_text = Label.new()
	_text.name = "CutsceneText"
	_text.add_theme_font_size_override("font_size", 18)
	_text.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_text)
	_hint = Label.new()
	_hint.text = "클릭 · Space ▶"
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(_hint)
	skip_button = Button.new()
	skip_button.name = "CutsceneSkip"
	skip_button.text = "건너뛰기 ▶▶"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.tooltip_text = "오프닝 건너뛰기 (Esc)"
	skip_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip_button.position = Vector2(-140, 16)
	skip_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip_button.pressed.connect(skip)
	add_child(skip_button)
	# 장면 사이 검정 (맨 위, 자막 · 버튼보다는 아래)
	_black = ColorRect.new()
	_black.color = Color.BLACK
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	move_child(_black, 1)
	if skip_next or lines.is_empty():
		skip_next = false
		_finish.call_deferred()
		return
	_next()


func _process(delta: float) -> void:
	if _done:
		return
	_time += delta
	_fade = move_toward(_fade, _fade_to, delta / FADE)
	if _fade == _fade_to and _after_fade.is_valid():
		var call: Callable = _after_fade
		_after_fade = Callable()
		call.call()
	_black.color.a = _fade
	if _fade_to == 0.0 and _index >= 0 and _shown < _text.text.length():
		_shown += delta * TYPE_SPEED
		_text.visible_characters = int(_shown)
	_hint.visible = _shown >= _text.text.length()
	_art.queue_redraw()


## 입력은 여기서 다 받음 (영지 화면의 단축키 · 지도 클릭보다 먼저): 왼쪽 클릭 = 다음 (「건너뛰기」 버튼 위면 건너뛰기)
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
	elif not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()  # 컷씬 동안 영지 단축키 · 지도 클릭은 막음


## 다음 (글이 나오는 중이면 끝까지 보여 주기만)
func advance() -> void:
	if _done or _after_fade.is_valid():
		return
	if _shown < _text.text.length():
		_shown = _text.text.length()
		_text.visible_characters = -1
		return
	_next()


## 건너뛰기: 바로 끝 (영지 화면이 곧장 나옴)
func skip() -> void:
	_finish()


func _next() -> void:
	_index += 1
	if _index >= lines.size():
		_fade_to = 1.0
		_after_fade = _finish
		return
	var want: int = scenes[_index] if _index < scenes.size() else _scene
	if _index == 0 or want != _scene:
		_show_line("")
		_fade_to = 1.0
		_after_fade = func() -> void:
			_scene = want
			_time = 0.0
			_fade_to = 0.0
			_show_line(lines[_index])
		if _index == 0:
			_fade = 1.0
			_after_fade.call()
			_after_fade = Callable()
		return
	_show_line(lines[_index])


## 「세바스: "…"」 → 이름표 + 대사, 나머지는 해설 (기울임 대신 흐린 색)
func _show_line(line: String) -> void:
	var speaker: String = ""
	var body: String = line
	var colon: int = line.find(": ")
	if colon > 0 and colon <= 6:
		speaker = line.left(colon)
		body = line.substr(colon + 2)
	_name.text = speaker
	_name.visible = speaker != ""
	_text.text = body
	_text.add_theme_color_override("font_color", Color(0.94, 0.9, 0.82) if speaker != "" else Color(0.8, 0.78, 0.85))
	_shown = 0.0
	_text.visible_characters = 0


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	queue_free()


# ── 그림 (320×180 좌표, 화면을 덮도록 키움) ─────────────

func _draw_art() -> void:
	var size_px: Vector2 = _art.size
	var avail: Vector2 = Vector2(size_px.x, size_px.y - _box.size.y)  # 자막 상자 위만 그림 (땅이 안 가리게)
	var k: float = maxf(avail.x / VIEW.x, avail.y / VIEW.y)
	var off: Vector2 = Vector2((avail.x - VIEW.x * k) / 2.0, avail.y - VIEW.y * k)  # 넘치면 하늘(위)을 자름
	_art.draw_rect(Rect2(Vector2.ZERO, size_px), Color.BLACK)
	_art.draw_set_transform(off, 0.0, Vector2(k, k))
	var pic: Texture2D = _picture(_scene)
	if pic != null:
		_art.draw_texture_rect(pic, Rect2(Vector2.ZERO, VIEW), false)
		_draw_overlay(_scene)
		_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	match _scene:
		0:
			_draw_castle_fire()
		1:
			_draw_carriage()
		2:
			_draw_forest()
		_:
			_draw_village()
	_art.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 장면 도트 그림 (assets/cutscene/opening_N.png, 320×180). 없으면 null → 아래 도형 그림을 씀
func _picture(index: int) -> Texture2D:
	var i: int = clampi(index, 0, PICTURE_COUNT - 1)
	if not _pictures.has(i):
		var path: String = PICTURE_PATH % i
		var tex: Texture2D = null
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
		elif FileAccess.file_exists(path):  # 아직 가져오기 전 (.import 없음): 그림 파일을 바로 읽음
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
		_pictures[i] = tex
	return _pictures[i]


## 그림 위에 얹는 가벼운 움직임 (그림은 멈춰 있으니 불티 · 안개 · 새벽빛만)
func _draw_overlay(index: int) -> void:
	match index:
		0:  # 불티가 위로 날림 + 불빛 일렁임
			for e in 22:
				var ex: float = 70 + fmod(e * 37.0, 190.0) + sin(_time * 2.0 + e) * 6.0
				var ey: float = 150.0 - fmod(_time * 25.0 + e * 23.0, 140.0)
				_r(floorf(ex), floorf(ey), 1, 1, Color(1.0, 0.7, 0.3, 0.9))
			_r(0, 0, VIEW.x, VIEW.y, Color(1.0, 0.45, 0.1, 0.05 + 0.04 * sin(_time * 7.0)))
		1:  # 길 먼지가 뒤로 흐름 (달리는 느낌)
			for d in 14:
				var dx: float = fmod(d * 29.0 - _time * 110.0, 360.0)
				if dx < 0:
					dx += 360.0
				_r(floorf(dx - 20.0), 160 + fmod(d * 7.0, 14.0), 10, 1, Color(0.75, 0.65, 0.55, 0.25))
		2:  # 안개 띠가 천천히 흔들림
			for row in 3:
				var fx: float = sin(_time * 0.4 + row) * 30.0
				for f in 6:
					_r(fx - 40, 100.0 + row * 18.0 + f * 3.0, 420, 3, Color(0.75, 0.8, 0.82, 0.03 * (6 - absi(f - 3))))
		_:  # 새벽: 처음엔 어둡다가 8초에 걸쳐 밝아짐
			var dawn: float = clampf(_time / 8.0, 0.0, 1.0)
			_r(0, 0, VIEW.x, VIEW.y, Color(0.05, 0.05, 0.15, 0.45 * (1.0 - dawn)))


func _sky(top: Color, bottom: Color, from: float = 0.0, to: float = 180.0) -> void:
	var steps: int = 12
	for i in steps:
		var y0: float = lerpf(from, to, float(i) / steps)
		var y1: float = lerpf(from, to, float(i + 1) / steps)
		_art.draw_rect(Rect2(0, y0, VIEW.x, y1 - y0 + 1), top.lerp(bottom, float(i) / (steps - 1)))


func _r(x: float, y: float, w: float, h: float, c: Color) -> void:
	_art.draw_rect(Rect2(x, y, w, h), c)


func _flame(x: float, y: float, s: float, seed_v: float) -> void:
	var h: float = s * (1.0 + 0.35 * sin(_time * 9.0 + seed_v * 3.1) + 0.2 * sin(_time * 15.0 + seed_v))
	var sway: float = sin(_time * 5.0 + seed_v) * s * 0.25
	_art.draw_colored_polygon(PackedVector2Array([Vector2(x - s * 0.6, y), Vector2(x + s * 0.6, y), Vector2(x + sway, y - h * 1.6)]), Color(0.95, 0.35, 0.1, 0.9))
	_art.draw_colored_polygon(PackedVector2Array([Vector2(x - s * 0.35, y), Vector2(x + s * 0.35, y), Vector2(x + sway * 0.6, y - h)]), Color(1.0, 0.8, 0.3, 0.95))


## 0. 불타는 옛 성 + 은빛 사냥꾼 기사단
func _draw_castle_fire() -> void:
	_sky(Color(0.06, 0.02, 0.06), Color(0.42, 0.1, 0.05), 0, 150)
	for i in 7:  # 연기
		var px: float = fmod(40.0 * i + _time * 6.0, 360.0) - 20.0
		var py: float = 60.0 - fmod(_time * 8.0 + i * 13.0, 60.0)
		_art.draw_circle(Vector2(px, py), 18 + i % 3 * 6, Color(0.12, 0.08, 0.09, 0.55))
	var stone := Color(0.1, 0.07, 0.09)
	_r(118, 62, 84, 90, stone)  # 성채
	_r(96, 78, 24, 74, stone)
	_r(200, 78, 24, 74, stone)
	_r(146, 36, 28, 30, stone)  # 가운데 탑
	for x in range(96, 226, 8):  # 성가퀴
		_r(x, 74, 5, 5, stone)
	for x in range(146, 176, 7):
		_r(x, 32, 4, 5, stone)
	for w: Vector2 in [Vector2(130, 80), Vector2(150, 80), Vector2(170, 80), Vector2(186, 80), Vector2(104, 96), Vector2(210, 96), Vector2(157, 46)]:
		var glow: float = 0.6 + 0.4 * sin(_time * 7.0 + w.x)
		_r(w.x, w.y, 6, 9, Color(1.0, 0.55, 0.15).lerp(Color(1.0, 0.85, 0.4), glow))
	_r(150, 118, 20, 34, Color(0.02, 0.01, 0.02))  # 부서진 성문
	var i: int = 0
	for f: Vector2 in [Vector2(108, 78), Vector2(212, 78), Vector2(160, 36), Vector2(126, 62), Vector2(194, 62), Vector2(140, 64)]:
		_flame(f.x, f.y, 6.0 + i % 3 * 2.0, float(i))
		i += 1
	for e in 14:  # 불티
		var ex: float = 90 + fmod(e * 37.0, 140.0) + sin(_time * 2.0 + e) * 6.0
		var ey: float = 150.0 - fmod(_time * 25.0 + e * 23.0, 130.0)
		_r(ex, ey, 1, 1, Color(1.0, 0.7, 0.3, 0.9))
	_r(0, 150, 320, 30, Color(0.05, 0.03, 0.04))  # 땅
	for n in 6:  # 기사단: 은빛 갑옷 · 창
		var kx: float = 236 + n * 13 - (n % 2) * 4
		var ky: float = 150 + (n % 2) * 6 + sin(_time * 3.0 + n) * 0.6
		var silver := Color(0.72, 0.76, 0.84)
		_r(kx, ky - 16, 8, 12, silver)
		_r(kx + 1, ky - 22, 6, 6, silver.lightened(0.15))
		_r(kx + 1, ky - 19, 6, 1, Color(0.1, 0.1, 0.15))  # 투구 틈
		_r(kx + 1, ky - 4, 2, 6, silver.darkened(0.3))
		_r(kx + 5, ky - 4, 2, 6, silver.darkened(0.3))
		_art.draw_line(Vector2(kx - 2, ky + 2), Vector2(kx - 6, ky - 34), Color(0.55, 0.45, 0.35), 1.0)
		_r(kx - 7, ky - 37, 2, 4, silver.lightened(0.3))
	# 성문 안쪽에서 문을 연 은빛 기사 (뒷모습, 망토 · 은창, C-132 「끝내자, 영애.」)
	var back := Color(0.8, 0.83, 0.9)
	_r(156, 128, 8, 14, back)
	_r(157, 121, 6, 7, back.lightened(0.1))
	_r(155, 130, 10, 18, Color(0.55, 0.1, 0.12, 0.85))  # 망토
	_art.draw_line(Vector2(166, 150), Vector2(170, 112), Color(0.85, 0.88, 0.95), 1.5)
	# 성 뒷길의 길잡이: 등불을 든 사냥꾼 실루엣 하나 (얼굴 없음, C-132)
	var guide := Color(0.03, 0.02, 0.03)
	_r(64, 132, 6, 12, guide)
	_r(65, 127, 4, 5, guide)
	_r(65, 144, 2, 6, guide)
	_r(68, 144, 2, 6, guide)
	var lamp: float = 0.75 + 0.25 * sin(_time * 6.0)
	_art.draw_circle(Vector2(73, 140), 7, Color(1.0, 0.7, 0.3, 0.18 * lamp))
	_r(72, 138, 3, 4, Color(1.0, 0.75, 0.35, lamp))


## 1. 밤길을 달리는 마차 (뒤쪽 하늘이 불빛)
func _draw_carriage() -> void:
	_sky(Color(0.03, 0.04, 0.1), Color(0.12, 0.1, 0.2), 0, 140)
	_art.draw_circle(Vector2(36, 112), 60, Color(0.6, 0.2, 0.08, 0.25))  # 멀리 불빛
	_art.draw_circle(Vector2(262, 34), 12, Color(0.92, 0.9, 0.8))  # 달
	_art.draw_circle(Vector2(267, 31), 11, Color(0.03, 0.04, 0.1).lerp(Color(0.12, 0.1, 0.2), 0.2))
	for s in 18:
		_r(fmod(s * 53.0, 320.0), fmod(s * 29.0, 90.0), 1, 1, Color(1, 1, 1, 0.4 + 0.3 * sin(_time * 2.0 + s)))
	var hill := Color(0.05, 0.05, 0.09)
	for h in 5:  # 언덕 (천천히 흐름)
		var hx: float = fmod(h * 90.0 - _time * 8.0, 450.0) - 60.0
		_art.draw_circle(Vector2(hx, 150), 55, hill)
	for tr in 9:  # 길가 나무 (빨리 흐름)
		var tx: float = fmod(tr * 44.0 - _time * 70.0, 400.0)
		if tx < 0:
			tx += 400.0
		tx -= 40.0
		_r(tx, 112, 4, 30, Color(0.03, 0.02, 0.04))
		_art.draw_colored_polygon(PackedVector2Array([Vector2(tx - 12, 122), Vector2(tx + 16, 122), Vector2(tx + 2, 88)]), Color(0.03, 0.03, 0.05))
	_r(0, 142, 320, 38, Color(0.08, 0.06, 0.06))
	for d in 12:  # 길 줄무늬
		_r(fmod(d * 30.0 - _time * 90.0, 360.0) - 20.0, 152, 12, 1, Color(0.2, 0.15, 0.12))
	var bob: float = absf(sin(_time * 12.0)) * 1.5
	var cx: float = 150.0
	var body := Color(0.16, 0.08, 0.08)
	_r(cx, 116 - bob, 46, 22, body)  # 마차
	_r(cx - 2, 112 - bob, 50, 4, Color(0.08, 0.04, 0.05))
	_r(cx + 6, 120 - bob, 10, 8, Color(1.0, 0.75, 0.35))  # 등불 창
	_r(cx + 28, 120 - bob, 10, 8, Color(0.25, 0.18, 0.2))
	_r(cx + 47, 112 - bob, 6, 4, Color(0.1, 0.06, 0.06))  # 마부 자리
	_r(cx + 47, 102 - bob, 5, 10, Color(0.05, 0.04, 0.05))  # 세바스 (마부)
	_r(cx + 48, 99 - bob, 3, 3, Color(0.85, 0.82, 0.78))
	for wx: float in [cx + 8, cx + 38]:  # 바퀴
		_art.draw_circle(Vector2(wx, 140), 7, Color(0.1, 0.07, 0.05))
		var a: float = -_time * 12.0
		for sp in 3:
			var dir := Vector2(cos(a + sp * PI / 3.0), sin(a + sp * PI / 3.0)) * 6.0
			_art.draw_line(Vector2(wx, 140) - dir, Vector2(wx, 140) + dir, Color(0.35, 0.25, 0.15), 1.0)
	for hn in 2:  # 말
		var hx: float = cx + 64 + hn * 22
		var leg: float = sin(_time * 14.0 + hn) * 3.0
		var horse := Color(0.06, 0.05, 0.06)
		_r(hx, 122 - bob, 18, 9, horse)
		_r(hx + 15, 114 - bob, 6, 10, horse)
		_r(hx + 18, 112 - bob, 6, 5, horse)
		_art.draw_line(Vector2(hx + 2, 131), Vector2(hx + 2 + leg, 142), horse, 2.0)
		_art.draw_line(Vector2(hx + 15, 131), Vector2(hx + 15 - leg, 142), horse, 2.0)


## 2. 국경 너머 안개 낀 숲 (등불 하나가 지나감)
func _draw_forest() -> void:
	_sky(Color(0.08, 0.1, 0.12), Color(0.2, 0.23, 0.24))
	for row in 3:
		var shade: float = 0.18 - row * 0.05
		var c := Color(shade * 0.7, shade, shade * 0.85)
		for n in 14:
			var x: float = n * 26.0 + row * 11.0 + sin(n * 7.0) * 6.0
			var h: float = 90.0 + row * 25.0 + fmod(n * 13.0, 20.0)
			var base: float = 140.0 + row * 14.0
			_r(x, base - h, 5 + row * 2, h, c)
			_art.draw_colored_polygon(PackedVector2Array([Vector2(x - 12 - row * 3, base - h * 0.45), Vector2(x + 17 + row * 3, base - h * 0.45), Vector2(x + 2, base - h - 12)]), c)
		var fx: float = sin(_time * 0.4 + row) * 30.0  # 안개 (줄마다 한 겹, 천천히 흔들림)
		for f in 6:
			_r(fx - 40, 104.0 + row * 16.0 + f * 3.0, 420, 3, Color(0.75, 0.8, 0.82, 0.035 * (6 - absi(f - 3))))
	var lx: float = fmod(_time * 18.0, 380.0) - 30.0  # 마차 등불
	_art.draw_circle(Vector2(lx, 156), 10, Color(1.0, 0.75, 0.35, 0.15))
	_art.draw_circle(Vector2(lx, 156), 2, Color(1.0, 0.85, 0.5))
	_r(0, 166, 320, 14, Color(0.06, 0.07, 0.07))


## 3. 새벽의 옛 마을: 주인 없는 영주 집 (문이 열려 있음) · 움막 · 우물 · 창고
func _draw_village() -> void:
	var dawn: float = clampf(_time / 8.0, 0.0, 1.0)
	_sky(Color(0.12, 0.14, 0.3).lerp(Color(0.35, 0.45, 0.7), dawn), Color(0.85, 0.45, 0.35).lerp(Color(1.0, 0.75, 0.5), dawn), 0, 132)
	_art.draw_circle(Vector2(268, 134 - dawn * 14.0), 16, Color(1.0, 0.85, 0.5, 0.9))  # 해
	_r(0, 128, 320, 52, Color(0.2, 0.26, 0.16).lerp(Color(0.3, 0.38, 0.2), dawn))
	var wall := Color(0.4, 0.33, 0.28)
	var roof := Color(0.32, 0.12, 0.12)
	_r(120, 84, 80, 50, wall)  # 영주 집
	_art.draw_colored_polygon(PackedVector2Array([Vector2(112, 86), Vector2(208, 86), Vector2(160, 52)]), roof)
	_r(176, 56, 8, 18, Color(0.3, 0.26, 0.24))  # 굴뚝
	_r(152, 108, 16, 26, Color(0.06, 0.04, 0.05))  # 열린 문
	_r(168, 108, 3, 26, Color(0.35, 0.24, 0.16))
	for wx: float in [130, 182]:
		_r(wx, 96, 10, 10, Color(0.12, 0.1, 0.12))
		_r(wx + 4, 96, 1, 10, wall.darkened(0.3))
	for hv: Vector2 in [Vector2(48, 112), Vector2(232, 114), Vector2(76, 122)]:  # 움막
		_r(hv.x, hv.y, 26, 18, Color(0.45, 0.36, 0.25))
		_art.draw_colored_polygon(PackedVector2Array([Vector2(hv.x - 4, hv.y + 1), Vector2(hv.x + 30, hv.y + 1), Vector2(hv.x + 13, hv.y - 12)]), Color(0.62, 0.52, 0.3))
		_r(hv.x + 10, hv.y + 8, 6, 10, Color(0.1, 0.07, 0.06))
	_r(214, 140, 14, 8, Color(0.45, 0.45, 0.48))  # 우물
	_r(214, 130, 2, 10, Color(0.3, 0.2, 0.12))
	_r(226, 130, 2, 10, Color(0.3, 0.2, 0.12))
	_r(212, 128, 18, 3, Color(0.35, 0.15, 0.12))
	_r(20, 136, 30, 20, Color(0.38, 0.3, 0.2))  # 창고
	_r(18, 132, 34, 4, Color(0.3, 0.22, 0.15))
	for d in 10:  # 먼지 · 안개
		var dx: float = fmod(d * 41.0 + _time * 4.0, 340.0) - 10.0
		_r(dx, 120 + fmod(d * 17.0, 30.0), 22, 2, Color(1, 1, 1, 0.08 * (1.0 - dawn * 0.5)))
	# 세바스: 문 앞에 선 키 큰 그림자 + 흰 깃
	_r(140, 116, 7, 18, Color(0.05, 0.04, 0.06))
	_r(141, 110, 5, 6, Color(0.85, 0.8, 0.75))
	_r(141, 116, 5, 2, Color(0.95, 0.95, 0.95))
	# 마차 (오른쪽 아래, 멈춰 있음)
	_r(258, 146, 36, 16, Color(0.16, 0.08, 0.08))
	_art.draw_circle(Vector2(264, 163), 5, Color(0.1, 0.07, 0.05))
	_art.draw_circle(Vector2(288, 163), 5, Color(0.1, 0.07, 0.05))
