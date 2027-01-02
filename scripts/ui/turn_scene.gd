class_name TurnScene
extends Control
## 엔딩과 다음 날 아침 사이의 짧은 장면: 남작의 등이 꺼지고 → 멀리 세 땅의 등이 켜지고 → 「변경의 밤」 → 그날 아침.
## 이야기의 판이 커졌음을 그림으로 보임. 「1막 · 2막」 같은 말은 쓰지 않음. 아무 키나 누르면 넘어감. 저장은 이 장면 앞에서 이미 끝남 (EndingScene._leave).

signal finished

const VIEW := Vector2i(320, 180)
## 때 (초): 등이 꺼짐 · 세 등이 켜짐 · 제목 · 동이 틈 · 끝
const OUT_AT: float = 1.6
const LIGHT_AT: Array[float] = [3.6, 4.3, 5.0]
const TITLE_AT: float = 6.4
const DAWN_AT: float = 9.2
const END_AT: float = 12.0
const FADE: float = 0.8
## 등 자리 (그림 도트)와 색: 서쪽 숲 · 남쪽 수도원 · 북쪽 요새, 그리고 동쪽 남작의 성
const LAMPS: Array = [[Vector2(46, 98), Color("cfe0ff")], [Vector2(118, 84), Color("ffd75e")], [Vector2(196, 78), Color("fff6e0")]]
const BARON: Array = [Vector2(276, 92), Color("ffb13b")]
const HOME := Vector2(160, 151)
const LINES: Array = [[0.8, 3.2, "변경의 등불 하나가 꺼졌다."], [3.5, 6.1, "그러자 어둠 너머에서, 남은 셋이 이쪽을 돌아보았다."]]
const TITLE: String = "변경의 밤"
const SUB: String = "이제는 숨기만 하지 않는다. 불을 끄러 간다."

var _clock: float = 0.0
var _day: int = 1
var _done: bool = false
var _rung: int = 0
var _night: Texture2D
var _dawn: Texture2D
var _land: Texture2D
var _title: Label
var _line: Label
var _sounds: SceneSounds


func setup(day: int) -> TurnScene:
	name = "TurnScene"
	_day = day
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_night = _sky(Color("120c26"), Color("3a2450"), true)
	_dawn = _sky(Color("5a6aa8"), Color("ffc890"), false)
	_land = _lands()
	_sounds = SceneSounds.new()
	add_child(_sounds)
	_title = _label("TurnTitle", 56, 0.24)
	GameTheme.title(_title, 56)
	_title.add_theme_color_override("font_color", GameTheme.GOLD)
	_line = _label("TurnLine", GameTheme.read_size(22), 0.68)
	add_child(GameTheme.skip_button("TurnSkip", skip))


func _label(id: String, size_px: int, at: float) -> Label:
	var l := Label.new()
	l.name = id
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.anchor_right = 1.0
	l.anchor_top = at - 0.08
	l.anchor_bottom = at + 0.08
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", Color("fff4dc"))
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.06, 0.9))
	l.add_theme_constant_override("outline_size", 8)
	l.modulate.a = 0.0
	add_child(l)
	return l


func _process(delta: float) -> void:
	if _done:
		return
	_clock += delta
	var bells: Array[float] = [OUT_AT, LIGHT_AT[0], LIGHT_AT[1], LIGHT_AT[2], TITLE_AT]
	while _rung < bells.size() and _clock >= bells[_rung]:
		_sounds.play(["c_lampdie", "c_window_one", "c_window_one", "c_window_one", "c_gust"][_rung])
		_rung += 1
	_words()
	queue_redraw()
	if _clock >= END_AT:
		skip()


## 지금 보일 글: 두 줄 → 제목과 한 줄 → 「n일 아침」
func _words() -> void:
	_title.text = TITLE if _clock < DAWN_AT else "%d일 아침" % _day
	_title.modulate.a = _in_out(TITLE_AT, DAWN_AT) if _clock < DAWN_AT else _in_out(DAWN_AT + 0.5, END_AT)
	_line.modulate.a = 0.0
	for row: Array in LINES + [[TITLE_AT + 0.7, DAWN_AT, SUB]]:
		if _clock >= float(row[0]) and _clock < float(row[1]):
			_line.text = String(row[2])
			_line.modulate.a = _in_out(float(row[0]), float(row[1]))


func _in_out(from: float, to: float) -> float:
	return clampf(minf(_clock - from, to - _clock) / 0.5, 0.0, 1.0)


func skip() -> void:
	if _done:
		return
	_done = true
	finished.emit()


func _input(event: InputEvent) -> void:
	if _done or _clock < 0.3:  # 엔딩을 넘기던 키가 여기까지 넘기지 않게
		return
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		skip()


# ── 그림 ─────────────────────────────────────────

func _draw() -> void:
	var k: float = maxf(size.x / VIEW.x, size.y / VIEW.y)
	var org: Vector2 = (size - Vector2(VIEW) * k) / 2.0
	var all := Rect2(org, Vector2(VIEW) * k)
	var day: float = smoothstep(DAWN_AT, DAWN_AT + 1.6, _clock)
	draw_texture_rect(_night, all, false)
	draw_texture_rect(_dawn, all, false, Color(1, 1, 1, day))
	draw_texture_rect(_land, all, false, Color.WHITE.lerp(Color("c8a0a8"), day))
	draw_set_transform(org, 0.0, Vector2(k, k))
	_lamp(HOME, Color("ff5a5a"), 0.8 * (1.0 - day * 0.6), 9.0)
	var flick: float = 1.0 if int(_clock * 14.0) % 3 != 0 or _clock < OUT_AT - 0.7 else 0.35
	_lamp(BARON[0], BARON[1], flick if _clock < OUT_AT else maxf(0.0, 1.0 - (_clock - OUT_AT) * 5.0), 16.0)
	for i in LAMPS.size():
		var on: float = smoothstep(LIGHT_AT[i], LIGHT_AT[i] + 0.35, _clock) * (1.0 - day * 0.8)
		_lamp(LAMPS[i][0], LAMPS[i][1], on * (0.92 + 0.08 * sin(_clock * 5.0 + i)), 20.0)
	draw_set_transform(Vector2.ZERO)
	var dark: float = maxf(1.0 - _clock / FADE, 1.0 - (END_AT - _clock) / FADE)
	if dark > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, clampf(dark, 0.0, 1.0)))


## 먼 등 하나: 번지는 빛 세 겹 + 밝은 심
func _lamp(at: Vector2, color: Color, on: float, reach: float) -> void:
	if on <= 0.0:
		return
	for i in 4:
		draw_circle(at, reach * (1.0 - i * 0.24), Color(color, 0.11 * on))
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 5)), Color(color, on))
	draw_rect(Rect2(at - Vector2(1, 1), Vector2(2, 3)), Color(1, 1, 1, on))


static func _sky(top: Color, low: Color, stars: bool) -> Texture2D:
	var img: Image = Image.create(VIEW.x, VIEW.y, false, Image.FORMAT_RGBA8)
	for y in VIEW.y:
		img.fill_rect(Rect2i(0, y, VIEW.x, 1), top.lerp(low, floorf(clampf(y / 120.0, 0.0, 1.0) * 9.0) / 9.0))
	if stars:
		for i in 70:
			img.set_pixel((i * 97 + 13) % VIEW.x, (i * 53 + 7) % 80, Color(1, 0.95, 0.9, 0.3 + 0.1 * (i % 6)))
	return ImageTexture.create_from_image(img)


## 땅의 그림자: 먼 산 → 네 땅의 건물 → 앞 언덕과 우리 마을
static func _lands() -> Texture2D:
	var img: Image = Image.create(VIEW.x, VIEW.y, false, Image.FORMAT_RGBA8)
	_hill(img, 92.0, 9.0, 0.021, 0.0, Color("2a1c40"))
	var dark := Color("1c122e")
	_hill(img, 110.0, 7.0, 0.035, 2.0, dark)
	for i in 9:  # 서쪽: 뾰족한 숲
		_spike(img, 12 + i * 9, 120, 9, 24 + (i * 7) % 13, dark)
	img.fill_rect(Rect2i(106, 92, 34, 28), dark)  # 남쪽: 첨탑이 있는 수도원
	img.fill_rect(Rect2i(113, 78, 10, 24), dark)
	_spike(img, 118, 79, 12, 20, dark)
	for i in 3:  # 북쪽: 요새의 탑 셋
		img.fill_rect(Rect2i(180 + i * 13, 88 - (i % 2) * 18, 8, 50), dark)
		for n in 3:
			img.fill_rect(Rect2i(179 + i * 13 + n * 4, 85 - (i % 2) * 18, 2, 3), dark)
	img.fill_rect(Rect2i(180, 96, 34, 26), dark)
	img.fill_rect(Rect2i(258, 98, 38, 24), dark)  # 동쪽: 남작의 성
	img.fill_rect(Rect2i(270, 86, 13, 30), dark)
	_spike(img, 276, 87, 17, 13, dark)
	var near := Color("0c0716")
	_hill(img, 150.0, 6.0, 0.019, 4.0, near)
	for i in 7:  # 우리 마을: 낮은 지붕들
		var x: int = 126 + i * 11
		img.fill_rect(Rect2i(x - 3, 145, 7, 12), near)
		_spike(img, x, 146, 11, 6, near)
	return ImageTexture.create_from_image(img)


static func _hill(img: Image, base: float, high: float, wave: float, shift: float, color: Color) -> void:
	for x in VIEW.x:
		var y: int = int(base - sin(x * wave + shift) * high - sin(x * wave * 2.7 + shift) * high * 0.35)
		img.fill_rect(Rect2i(x, y, 1, VIEW.y - y), color)


## 세모 하나: 꼭대기 가운데 x, 아래 끝 y, 폭 w, 높이 h
static func _spike(img: Image, x: int, y: int, w: int, h: int, color: Color) -> void:
	for j in h:
		var half: int = int(w * 0.5 * (j + 1) / h)
		img.fill_rect(Rect2i(x - half, y - h + j, half * 2 + 1, 1), color)
