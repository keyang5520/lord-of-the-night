class_name FestivalFx
extends Control
## 광장 축제 연출 (C-068 ③): 오픈 (등불 · 폭죽 · 꽃가루 · 「광장 축제」 글자) · 등불이 꺼지며 떨어짐 · 고백 컷인 (띠 둘 · 말풍선 · 하트).
## 그림은 도형 (나중에 그림만 바꿈). 클릭하면 바로 끝. 영지 화면이 떠 있는 동안 시계를 멈춤 (scene이 is_instance_valid로 봄).

signal finished

const LANTERN := Color(1.0, 0.62, 0.25)
const FIRE_COLORS: Array[Color] = [Color(1.0, 0.9, 0.35), Color(1.0, 0.5, 0.75), Color(0.5, 0.85, 1.0)]
const GOLD := Color(1.0, 0.82, 0.4)

var _mode: String = ""
var _time: float = 0.0
var _dur: float = 1.0
var _short: bool = false
var _done: bool = false
## 광장 (화면 좌표) · 등불 수 · 폭죽 수
var _anchor: Vector2 = Vector2.ZERO
var _lanterns: int = 10
var _fireworks: int = 3
var _petals: Array[Dictionary] = []
## 고백: 왼쪽 · 오른쪽 {name, gender, line}
var _left: Dictionary = {}
var _right: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


## 오픈: 긴 버전 (등불 하나씩 · 폭죽 · 꽃가루 · 글자) / 짧은 버전 (등불 + 글자)
func play_open(anchor: Vector2, lanterns: int, fireworks: int, seconds: float, short: bool) -> void:
	_mode = "open"
	_anchor = anchor
	_lanterns = lanterns
	_fireworks = 0 if short else fireworks
	_dur = seconds
	_short = short
	var rng := RandomNumberGenerator.new()
	rng.seed = 68
	_petals.clear()
	if not short:
		for i in 26:
			_petals.append({"x": rng.randf(), "speed": rng.randf_range(40.0, 80.0), "sway": rng.randf_range(0.5, 2.0), "phase": rng.randf() * TAU,
				"color": FIRE_COLORS[i % FIRE_COLORS.size()].lerp(Color.WHITE, 0.3)})


## [오늘은 안 된다]: 걸린 등불이 꺼지며 떨어짐 (0.5초)
func play_fall(anchor: Vector2, lanterns: int) -> void:
	_mode = "fall"
	_anchor = anchor
	_lanterns = lanterns
	_dur = 0.5


## 고백 컷인: 긴 버전 3초 (띠 → 말풍선 둘 → 하트 → 빠짐) / 짧은 버전 1초 (띠 + 하트)
func play_confess(left: Dictionary, right: Dictionary, seconds: float, short: bool) -> void:
	_mode = "confess"
	_left = left
	_right = right
	_dur = seconds
	_short = short


func _process(delta: float) -> void:
	if _mode == "":
		return
	_time += delta
	queue_redraw()
	if _time >= _dur:
		_finish()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		accept_event()
		_finish()


## 바로 끝 (건너뛰기)
func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	queue_free()


func _draw() -> void:
	match _mode:
		"open":
			_draw_open()
		"fall":
			_draw_fall()
		"confess":
			_draw_confess()


# ── 오픈 ─────────────────────────────────────────────

## 등불이 걸리는 자리 (광장 위 줄, 가운데가 처짐)
func _lantern_spot(i: int) -> Vector2:
	var mid: float = (_lanterns - 1) / 2.0
	var x: float = (i - mid) * 22.0
	var sag: float = 14.0 * (1.0 - pow((i - mid) / maxf(mid, 1.0), 2.0))
	return _anchor + Vector2(x, -70.0 + sag)


func _draw_lantern(pos: Vector2, glow: float) -> void:
	draw_circle(pos, 13.0, Color(LANTERN.r, LANTERN.g, LANTERN.b, 0.18 * glow))
	draw_circle(pos, 8.0, Color(LANTERN.r, LANTERN.g, LANTERN.b, 0.35 * glow))
	draw_circle(pos, 4.5, LANTERN.lerp(Color(1, 0.95, 0.7), 0.4 * glow))


func _draw_open() -> void:
	var k: float = _dur / (1.0 if _short else 2.0)  # 길이를 바꿔도 순서는 그대로
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.35 * clampf(_time / (0.3 * k), 0.0, 1.0)))
	# 등불 줄 + 등불 (긴 버전은 0.1초 간격으로 하나씩 떠오름)
	var first: Vector2 = _lantern_spot(0)
	var last: Vector2 = _lantern_spot(_lanterns - 1)
	var line_alpha: float = clampf(_time / (0.3 * k), 0.0, 1.0)
	var points := PackedVector2Array()
	for i in _lanterns:
		points.append(_lantern_spot(i) - Vector2(0, 6))
	if points.size() >= 2:
		draw_polyline(points, Color(0.3, 0.2, 0.12, 0.8 * line_alpha), 1.5)
	draw_line(first - Vector2(20, 10), first - Vector2(0, 6), Color(0.3, 0.2, 0.12, 0.8 * line_alpha), 1.5)
	draw_line(last + Vector2(20, -10), last - Vector2(0, 6), Color(0.3, 0.2, 0.12, 0.8 * line_alpha), 1.5)
	for i in _lanterns:
		var start: float = (0.0 if _short else 0.3 + 0.1 * i) * k
		var u: float = clampf((_time - start) / (0.3 * k), 0.0, 1.0)
		if u <= 0.0:
			continue
		var spot: Vector2 = _lantern_spot(i)
		_draw_lantern((_anchor + Vector2(0, 20)).lerp(spot, ease(u, 0.4)), u * (0.8 + 0.2 * sin(_time * 6.0 + i)))
	# 폭죽 (높이 다르게 노랑 · 분홍 · 하늘)
	for f in _fireworks:
		var at: float = (0.5 + 0.3 * f) * k
		var u: float = (_time - at) / (0.7 * k)
		if u < 0.0 or u > 1.0:
			continue
		var center: Vector2 = _anchor + Vector2([-70.0, 60.0, 0.0][f % 3], [-150.0, -180.0, -125.0][f % 3])
		var color: Color = FIRE_COLORS[f % FIRE_COLORS.size()]
		color.a = 1.0 - u
		for j in 16:
			var ang: float = j * TAU / 16.0
			var p: Vector2 = center + Vector2(cos(ang), sin(ang)) * 55.0 * ease(u, 0.4) + Vector2(0, 30.0 * u * u)
			draw_circle(p, 2.5, color)
	# 꽃가루
	for petal: Dictionary in _petals:
		var y: float = -10.0 + _time * float(petal.speed) * 1.6
		var x: float = float(petal.x) * size.x + sin(_time * float(petal.sway) + float(petal.phase)) * 18.0
		var c: Color = petal.color
		c.a = clampf(1.0 - _time / _dur, 0.0, 1.0) * 0.9
		draw_rect(Rect2(Vector2(x, y), Vector2(4, 4)), c)
	# 「광장 축제」 글자: 통통 (0 → 1.2 → 1) · 뒤에 금색 띠
	var t0: float = (0.1 if _short else 0.4) * k
	var u2: float = clampf((_time - t0) / (0.4 * k), 0.0, 1.0)
	if u2 > 0.0:
		var s: float = lerpf(0.0, 1.2, u2 / 0.6) if u2 < 0.6 else lerpf(1.2, 1.0, (u2 - 0.6) / 0.4)
		_title("광장 축제", Vector2(size.x / 2.0, 90.0), s, GOLD)


func _title(text: String, center: Vector2, scale_k: float, band: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var font_size: int = 34
	var w: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	draw_set_transform(center, 0.0, Vector2.ONE * maxf(scale_k, 0.01))
	draw_rect(Rect2(Vector2(-w.x / 2.0 - 40, -w.y / 2.0 - 6), Vector2(w.x + 80, w.y + 12)), Color(band.r * 0.5, band.g * 0.35, band.b * 0.1, 0.85))
	draw_rect(Rect2(Vector2(-w.x / 2.0 - 40, -w.y / 2.0 - 6), Vector2(w.x + 80, w.y + 12)), band, false, 2.0)
	draw_string(font, Vector2(-w.x / 2.0, w.y / 4.0 + 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 0.97, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_fall() -> void:
	var u: float = clampf(_time / _dur, 0.0, 1.0)
	for i in _lanterns:
		var pos: Vector2 = _lantern_spot(i) + Vector2(0, 90.0 * u * u * (0.8 + 0.05 * i))
		var c := Color(0.45, 0.35, 0.3, 1.0 - u)
		draw_circle(pos, 4.5, c)


# ── 고백 컷인 ─────────────────────────────────────────

func _draw_confess() -> void:
	var k: float = _dur / (1.0 if _short else 3.0)
	var t: float = _time / k  # 긴 버전 기준 초
	var dim: float = clampf(t / 0.2, 0.0, 1.0) * (1.0 - clampf((t - (0.8 if _short else 2.7)) / 0.3, 0.0, 1.0))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.0, 0.05, 0.55 * dim))
	var slide_in: float = clampf((t - 0.05) / (0.15 if _short else 0.3), 0.0, 1.0)
	var out_start: float = 0.8 if _short else 2.4
	var slide_out: float = clampf((t - out_start) / 0.3, 0.0, 1.0)
	var mid_y: float = size.y * 0.45
	var band_w: float = size.x * 0.46
	var off: float = (1.0 - ease(slide_in, 0.4)) * size.x * 0.6 + ease(slide_out, 2.0) * size.x * 0.6
	_band(Vector2(size.x * 0.27 - off, mid_y - 70), band_w, _left, Color(0.55, 0.2, 0.35), true)
	_band(Vector2(size.x * 0.73 + off, mid_y + 70), band_w, _right, Color(0.25, 0.2, 0.5), false)
	if not _short:  # 말풍선 둘
		if t >= 0.5 and t < out_start:
			_bubble(Vector2(size.x * 0.27 - off, mid_y - 150), String(_left.get("line", "")))
		if t >= 1.3 and t < out_start:
			_bubble(Vector2(size.x * 0.73 + off, mid_y - 10), String(_right.get("line", "")))
	# 하트: 커지며 터짐 + 「고백!」
	var h0: float = 0.25 if _short else 1.9
	var hu: float = clampf((t - h0) / 0.5, 0.0, 1.0)
	if hu > 0.0 and slide_out < 1.0:
		var center := Vector2(size.x / 2.0, mid_y)
		_heart(center, 46.0 * (ease(minf(hu * 1.4, 1.0), 0.5)), Color(1.0, 0.35, 0.5, 1.0 - slide_out))
		for j in 10:
			var ang: float = j * TAU / 10.0
			_heart(center + Vector2(cos(ang), sin(ang)) * 90.0 * hu, 7.0, Color(1.0, 0.55, 0.7, (1.0 - hu) * 0.9))
		_title("고백!", center + Vector2(0, 80), clampf(hu * 1.5, 0.0, 1.0), Color(1.0, 0.45, 0.6))


## 비스듬한 띠 하나: 도형 초상 (동그라미) + 이름
func _band(center: Vector2, w: float, who: Dictionary, color: Color, left: bool) -> void:
	var h: float = 64.0
	var skew: float = 24.0
	var pts := PackedVector2Array([center + Vector2(-w / 2.0 + skew, -h / 2.0), center + Vector2(w / 2.0 + skew, -h / 2.0),
		center + Vector2(w / 2.0 - skew, h / 2.0), center + Vector2(-w / 2.0 - skew, h / 2.0)])
	draw_colored_polygon(pts, color)
	draw_polyline(pts + PackedVector2Array([pts[0]]), GOLD, 2.0)
	var face: Vector2 = center + Vector2(-w / 2.0 + 60.0 if left else w / 2.0 - 60.0, 0)
	draw_circle(face, 22.0, Color(0.98, 0.88, 0.75))
	draw_circle(face + Vector2(-7, -3), 2.5, Color(0.2, 0.1, 0.1))
	draw_circle(face + Vector2(7, -3), 2.5, Color(0.2, 0.1, 0.1))
	draw_arc(face + Vector2(0, 5), 7.0, 0.3, PI - 0.3, 8, Color(0.6, 0.2, 0.25), 2.0)
	var mark: String = {"m": "♂", "f": "♀"}.get(String(who.get("gender", "")), "")
	var font: Font = ThemeDB.fallback_font
	var name_pos: Vector2 = face + Vector2(36.0, 8.0) if left else face + Vector2(-36.0 - font.get_string_size(String(who.get("name", "")) + " " + mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x, 8.0)
	draw_string(font, name_pos, "%s %s" % [String(who.get("name", "")), mark], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)


func _bubble(tip: Vector2, text: String) -> void:
	if text == "":
		return
	var font: Font = ThemeDB.fallback_font
	var ts: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	var box := Rect2(tip + Vector2(-ts.x / 2.0 - 12, -ts.y - 14), Vector2(ts.x + 24, ts.y + 12))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 0.98, 0.93)
	style.border_color = Color(0.25, 0.15, 0.15)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	draw_style_box(style, box)
	draw_colored_polygon(PackedVector2Array([Vector2(tip.x - 7, box.end.y - 1), Vector2(tip.x + 7, box.end.y - 1), Vector2(tip.x, box.end.y + 10)]), Color(1.0, 0.98, 0.93))
	draw_string(font, Vector2(box.position.x + 12, box.end.y - 9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.2, 0.1, 0.1))


func _heart(center: Vector2, r: float, color: Color) -> void:
	if r <= 0.5 or color.a <= 0.0:
		return
	var pts := PackedVector2Array()
	for i in 24:
		var a: float = i * TAU / 24.0
		var x: float = 16.0 * pow(sin(a), 3.0)
		var y: float = -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))
		pts.append(center + Vector2(x, y) * r / 16.0)
	draw_colored_polygon(pts, color)
