class_name TitleArt
extends Control
## 타이틀 화면 배경 (C-212): 폐허 저택 앞 도트 풍경이 낮 ↔ 밤으로 천천히 바뀜. 입력은 안 받고 그리기만 (웹으로 치면 배경 canvas).
## 낮 = 창이 꺼진 버려진 집 · 세바스가 양산을 받침 / 밤 = 붉은 달 · 창과 횃불이 켜짐 · 박쥐.
## 세로 216 도트를 화면 높이에 맞춰 키우고 (648 = 3배), 저택은 오른쪽 끝에 맞춤. 그림: assets/pixel/title/ (tools/make_title_art.py) + 게임 그림.

const ROWS: float = 216.0
## 하루 한 바퀴 (초). 밤부터 시작
const CYCLE: float = 44.0
const GROUND_Y: int = 150
## 다시 그리는 간격 (초): 도트 그림이라 1초 15장이면 충분
const FRAME: float = 1.0 / 15.0

const SKY_NIGHT: Array[Color] = [Color("0d0a1c"), Color("2c1636")]
const SKY_DAY: Array[Color] = [Color("5a9ccb"), Color("d3e7de")]
const SKY_WARM: Array[Color] = [Color("4a3a72"), Color("ee8a6a")]
const TINT_NIGHT := Color(0.42, 0.4, 0.68)
const TINT_WARM := Color(1.0, 0.8, 0.76)
const MOON := Color("d8384c")
const MOON_SPOT := Color("a92340")
const SUN := Color("fff0b0")
const HILL_FAR: Array[Color] = [Color("221a3a"), Color("86aeb4")]
const HILL_NEAR: Array[Color] = [Color("171329"), Color("5f8f86")]
const FIRE := Color("ffb13b")
const BATS: Array = [["#...#", "##.##", ".###."], [".....", "#####", "#.#.#"]]

## 흐른 시간 (초). 테스트 · 캡처가 바로 정할 수 있음 (0 = 한밤, CYCLE / 2 = 한낮)
var time: float = 0.0
var _wait: float = 0.0
var _stars: Array[Vector3] = []
var _tint: Color = Color.WHITE
var _shade: GradientTexture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_mode = Node.PROCESS_MODE_ALWAYS  # 환경설정 · 불러오기 창이 떠 있어도 흐름
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 90:
		_stars.append(Vector3(rng.randf(), rng.randf_range(0.0, 0.62), rng.randf()))
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.05, 0.03, 0.09, 0.8), Color(0.05, 0.03, 0.09, 0.55), Color(0.05, 0.03, 0.09, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	_shade = GradientTexture2D.new()
	_shade.gradient = g
	_shade.width = 256
	_shade.height = 4


func _process(delta: float) -> void:
	time += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = FRAME
		queue_redraw()


## −1 한밤 ~ 1 한낮
func _sun_height() -> float:
	return -cos(TAU * time / CYCLE)


## 0 밤 ~ 1 낮 (배경음도 이걸로 섞음)
func day_amount() -> float:
	return smoothstep(-0.4, 0.4, _sun_height())


## 노을 0 ~ 1 (해가 뜨고 질 때)
func _warm() -> float:
	return 1.0 - smoothstep(0.1, 0.65, absf(_sun_height()))


func _mix(pair: Array[Color], day: float) -> Color:
	return pair[0].lerp(pair[1], day)


func _draw() -> void:
	var s: float = size.y / ROWS
	if s <= 0.0:
		return
	var w: int = ceili(size.x / s)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, s))
	var day: float = day_amount()
	var warm: float = _warm()
	_tint = TINT_NIGHT.lerp(Color.WHITE, day).lerp(TINT_WARM, warm * 0.55)
	_draw_sky(w, day, warm)
	_draw_hills(w, day, warm)
	_draw_ground(w)
	_draw_yard(w, 1.0 - day)
	draw_texture_rect(_shade, Rect2(0, 0, 250, ROWS), false)


func _draw_sky(w: int, day: float, warm: float) -> void:
	var top: Color = SKY_NIGHT[0].lerp(SKY_DAY[0], day).lerp(SKY_WARM[0], warm * 0.8)
	var bottom: Color = SKY_NIGHT[1].lerp(SKY_DAY[1], day).lerp(SKY_WARM[1], warm)
	const BANDS: int = 15
	for i in BANDS:
		draw_rect(Rect2(0, i * 10, w, 10), top.lerp(bottom, float(i) / (BANDS - 1)))
	for star in _stars:
		var a: float = (1.0 - day) * (1.0 - warm) * (0.45 + 0.55 * absf(sin(time * 0.9 + star.z * TAU)))
		if a > 0.05:
			draw_rect(Rect2(floorf(star.x * w), floorf(star.y * GROUND_Y), 1, 1), Color(1, 0.95, 0.92, a))
	var h: float = _sun_height()
	var swing: float = sin(TAU * time / CYCLE) * 34.0
	if h < 0.35:  # 붉은 달
		var at := Vector2(w - 172 + swing, lerpf(178, 82, clampf(0.3 - h * 0.95, 0.0, 1.0))).floor()
		_disc(at, 30, Color(MOON, 0.10))
		_disc(at, 25, Color(MOON, 0.14))
		_disc(at, 20, MOON)
		for spot: Vector3 in [Vector3(-7, -6, 4), Vector3(6, 3, 5), Vector3(-4, 9, 3), Vector3(9, -9, 2)]:
			_disc(at + Vector2(spot.x, spot.y), int(spot.z), MOON_SPOT)
	if h > -0.35:  # 해
		var at := Vector2(w - 172 - swing, lerpf(178, 74, clampf(0.3 + h * 0.95, 0.0, 1.0))).floor()
		_disc(at, 17, Color(SUN, 0.25))
		_disc(at, 13, SUN)
	for i in 5:  # 구름
		var x: float = fposmod(i * 97.0 + time * (1.6 + i * 0.35), w + 80.0) - 60.0
		var y: float = 34.0 + (i * 37) % 62
		var cloud := Color(_tint.lightened(0.35), 0.12 + 0.5 * day)
		draw_rect(Rect2(floorf(x), y, 40, 4), cloud)
		draw_rect(Rect2(floorf(x) + 8, y - 4, 20, 4), cloud)
		draw_rect(Rect2(floorf(x) - 6, y + 4, 54, 3), cloud)


func _disc(at: Vector2, r: int, color: Color) -> void:
	for y in range(-r, r + 1):
		var half: int = int(sqrt(r * r + r * 0.6 - y * y)) if y * y <= r * r else 0
		draw_rect(Rect2(at.x - half, at.y + y, half * 2 + 1, 1), color)


func _draw_hills(w: int, day: float, warm: float) -> void:
	var far: Color = _mix(HILL_FAR, day).lerp(SKY_WARM[1], warm * 0.35)
	var near: Color = _mix(HILL_NEAR, day).lerp(SKY_WARM[0], warm * 0.4)
	for x in range(0, w, 2):
		var a: float = 118.0 + sin(x * 0.021) * 9.0 + sin(x * 0.063 + 2.0) * 4.0
		draw_rect(Rect2(x, floorf(a), 2, GROUND_Y - floorf(a)), far)
		var b: float = 134.0 + sin(x * 0.034 + 1.0) * 5.0 + sin(x * 0.11) * 2.0
		draw_rect(Rect2(x, floorf(b), 2, GROUND_Y - floorf(b)), near)
	var tree: Texture2D = PixelArt.td_object("tree2")
	if tree != null:  # 먼 숲: 어둡게 물들인 나무 줄
		for i in ceili(w / 17.0) + 1:
			var jump: int = (i * 7919) % 11
			draw_texture(tree, Vector2(i * 17 - 20 + jump % 5, GROUND_Y - 58 + jump), _tint * Color(0.42, 0.5, 0.56))


func _draw_ground(w: int) -> void:
	for y in range(GROUND_Y, int(ROWS), 16):
		for x in range(0, w, 16):
			var cell := Vector2i((w - x) / 16, y / 16)  # 오른쪽부터 세서 창 너비가 바뀌어도 저택 앞은 그대로
			_put(PixelArt.td_ground(".", cell), Vector2(x, y))
	for x in range(0, w, 3):  # 숲 그늘과 닿는 풀 가장자리
		draw_rect(Rect2(x, GROUND_Y - (x * 7) % 3, 2, 3), _tint * Color("3f8f56"))
	draw_rect(Rect2(0, GROUND_Y, w, 5), Color(0, 0, 0, 0.14))


func _put(tex: Texture2D, at: Vector2) -> void:
	if tex != null:
		draw_texture(tex, at.floor(), _tint)


## 발밑 (가운데 아래) 기준으로 놓기
func _stand(tex: Texture2D, foot: Vector2) -> void:
	if tex != null:
		_put(tex, foot - Vector2(tex.get_width() / 2.0, tex.get_height()))


func _draw_yard(w: int, night: float) -> void:
	var cx: int = w - 72  # 저택 가운데
	for y in range(188, int(ROWS), 16):  # 문 앞 흙길
		for x: int in [cx - 20, cx - 4]:
			_put(PixelArt.tile("dirt"), Vector2(x, y))
	for y in range(188, int(ROWS), 3):
		draw_rect(Rect2(cx - 21 - y % 2, y, 2, 2), _tint * Color("a9774f"))
		draw_rect(Rect2(cx + 11 + y % 2, y, 2, 2), _tint * Color("a9774f"))
	_stand(PixelArt.td_object("tree"), Vector2(cx - 92, 176))
	_stand(PixelArt.td_building("ruin_arch"), Vector2(cx - 116, 196))
	_stand(PixelArt.td_object("ruin_pillar"), Vector2(cx - 70, 184))
	# 저택 + 창 불빛
	var at := Vector2(cx - 64, 4)
	draw_rect(Rect2(cx - 62, 178, 124, 6), Color(0, 0, 0, 0.22))
	_put(PixelArt.texture("title", "manor"), at)
	var light: Texture2D = PixelArt.texture("title", "manor_light")
	if light != null and night > 0.02:
		_glow(Vector2(cx, 176), Vector2(150, 60), 0.30 * night)
		draw_texture(light, at, Color(1, 1, 1, night * (0.93 + 0.07 * sin(time * 5.0))))
	_stand(PixelArt.td_object("ruin_wall2"), Vector2(cx + 58, 204))
	_stand(PixelArt.td_object("ruin_rubble"), Vector2(cx + 38, 210))
	_stand(PixelArt.td_object("ruin_wall"), Vector2(cx - 66, 212))
	for side: int in [-1, 1]:  # 횃불
		var foot := Vector2(cx + side * 30 - 4, 206)
		var lit: bool = night > 0.45
		if lit:
			_glow(foot - Vector2(0, 40), Vector2(64, 64), 0.34 + 0.05 * sin(time * 9.0 + side))
		var torch: Texture2D = PixelArt.td_object("torch_%d" % (int(time * 8.0 + side) % 4) if lit else "torch_off")
		if torch != null:
			draw_texture(torch, (foot - Vector2(torch.get_width() / 2.0, torch.get_height())).floor(), Color.WHITE if lit else _tint)
	var sky: Color = _tint
	_tint = sky.lerp(Color(1.0, 0.86, 0.74), 0.55 * night)  # 횃불 곁이라 밤에도 얼굴이 보임
	_draw_people(Vector2(cx - 4, 210), night)
	_tint = sky
	if night > 0.5:
		for i in 4:
			_draw_bat(w, i, (night - 0.5) * 2.0)


func _glow(at: Vector2, area: Vector2, alpha: float) -> void:
	draw_texture_rect(LandArt.glow(), Rect2(at - area / 2.0, area), false, Color(FIRE, alpha))


## 세바스 (왼쪽) · 미라벨 (오른쪽): 숨 쉬듯 머리만 한 도트씩. 낮에는 세바스가 양산을 받침
func _draw_people(foot: Vector2, night: float) -> void:
	for x: int in [-13, 11]:
		draw_rect(Rect2(foot.x + x - 8, foot.y - 2, 16, 3), Color(0, 0, 0, 0.25))
	_breathe(PixelArt.character("sebas"), foot + Vector2(-13, 0), 0.0)
	var parasol: Texture2D = PixelArt.texture("title", "parasol")
	if parasol != null and night < 0.6:
		var up: float = floorf(clampf((0.6 - night) * 10.0, 0.0, 1.0) * 6.0)  # 펴 들 때 살짝 올라옴
		_put(parasol, foot + Vector2(-12, -40 - up))
	_breathe(PixelArt.character("lord"), foot + Vector2(11, 0), 0.7)


func _breathe(tex: Texture2D, foot: Vector2, offset: float) -> void:
	if tex == null:
		return
	var dim: Vector2 = tex.get_size()
	var at: Vector2 = (foot - Vector2(dim.x / 2.0, dim.y)).floor()
	var head: float = floorf(dim.y * 0.6)
	var dip: float = 1.0 if fposmod(time + offset, 2.2) > 1.3 else 0.0
	draw_texture_rect_region(tex, Rect2(at.x, at.y + head, dim.x, dim.y - head), Rect2(0, head, dim.x, dim.y - head), _tint)
	draw_texture_rect_region(tex, Rect2(at.x, at.y + dip, dim.x, head), Rect2(0, 0, dim.x, head), _tint)


func _draw_bat(w: int, i: int, alpha: float) -> void:
	var t: float = time * (0.35 + i * 0.06) + i * 1.9
	var at := Vector2(w - 172 + cos(t) * (30 + i * 9), 66 + i * 9 + sin(t * 2.0) * 10).floor()
	var rows: Array = BATS[int(time * 7.0 + i) % 2]
	for y in rows.size():
		for x in 5:
			if String(rows[y])[x] == "#":
				draw_rect(Rect2(at.x + x, at.y + y, 1, 1), Color(0.1, 0.04, 0.12, alpha))
