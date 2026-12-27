class_name NightMapArt
extends RefCounted
## 밤 지도 그림 (C-214): 배경 · 메달 · 글꼴 · 성 둘레 벌리기 · 어둠 마스크를 한 곳에. 규칙은 모르고 그리는 재료만.
## 웹으로 치면 화면 하나가 쓰는 에셋 · 스타일 모듈. 그림 원본: art/source/night_map/*.aseprite (프레임 태그 = 아이콘 이름)

## 배경 그림 한 변 (px) = 지도 0~1
const ART_SIZE: float = 2560.0
## 성 그림 · 마을이 차지하는 칸 (배경 px, 성 자리 기준): 길은 이 밖에서 시작
const CASTLE_BOX: Rect2 = Rect2(-84, -146, 168, 214)
## 성 둘레 벌리기 (배경 px): r' = r + (PUSH + PUSH_UP × 위쪽²) × (1 − r / PUSH_RANGE)
const PUSH: float = 125.0
const PUSH_UP: float = 75.0
const PUSH_RANGE: float = 330.0
## 어둠이 걷히는 반지름 (배경 px) · 마스크 한 변
const LIGHT_RADIUS: float = 118.0
const CASTLE_LIGHT: float = 270.0
const MASK_SIZE: int = 640
## 지도 밖 바탕 (배경 모서리 색에 어둠을 입힌 값)
const OUTSIDE: Color = Color(0.06, 0.0685, 0.1345)
## 색: 지나온 길 · 아직 안 간 길 · 윤곽 · 금색 고리
const ROAD_GOLD: Color = Color("e8b04a")
const ROAD_SAND: Color = Color("a8946f")
const INK: Color = Color("150f22")
const RING: Color = Color("ffe08a")

static var _glow: GradientTexture2D
static var _light: GradientTexture2D


static func medal(file: String) -> Texture2D:
	return PixelArt.texture("night_map/icons", "medal_" + file)


static func glyph(file: String) -> Texture2D:
	return PixelArt.texture("night_map/icons", "glyph_" + file)


## 핀 위 위험도 표시 (C-266): 작은 해골 · 느낌표. 글자 = 칸 색 (# 테두리 · o 채움 · w 흰색 · . 없음)
const SKULL_ROWS: Array[String] = [".#######.", "#ooooooo#", "#ooooooo#", "#o##o##o#", "#o##o##o#", "#ooo#ooo#", ".#ooooo#.", ".#o#o#o#.", "..#####.."]
const ALERT_ROWS: Array[String] = [".#######.", "#ooowooo#", "#ooowooo#", "#ooowooo#", "#ooowooo#", "#ooooooo#", "#ooowooo#", "#ooooooo#", ".#######."]
## 해골 1 · 2 · 3 · 위험의 색
const DANGER_COLORS: Array[Color] = [Color("e9e2cf"), Color("f2b04a"), Color("ff6a4d"), Color("ff3b46")]
static var _danger_marks: Dictionary = {}


static func danger_mark(level: int) -> Texture2D:
	if not _danger_marks.has(level):
		var rows: Array[String] = ALERT_ROWS if level >= NightMapLogic.DANGER_LEVEL else SKULL_ROWS
		var image := Image.create_empty(rows[0].length(), rows.size(), false, Image.FORMAT_RGBA8)
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] != ".":
					image.set_pixel(x, y, {"#": INK, "w": Color.WHITE}.get(rows[y][x], DANGER_COLORS[clampi(level, 1, DANGER_COLORS.size()) - 1]))
		_danger_marks[level] = ImageTexture.create_from_image(image)
	return _danger_marks[level]


static func background() -> Texture2D:
	return PixelArt.texture("night_map", "bg")


## 불러온 글꼴을 들고 있음: 그리는 함수에서만 쓰고 놓으면 글꼴이 바로 지워져 글자가 네모로 나옴 (낮 지도 창)
static var _fonts: Dictionary = {}


## 갈무리는 도트 글꼴이라 정해진 크기의 배수에서만 또렷함: 9 → 10 · 20, 11 굵게 → 12 · 24, 14 → 15 · 30
static func font(size: int) -> Font:
	var file: String = "Galmuri9" if size % 10 == 0 else ("Galmuri11-Bold" if size % 12 == 0 else "Galmuri14")
	var path: String = "res://assets/fonts/%s.ttf" % file
	if not _fonts.has(path):
		_fonts[path] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[path]


static func set_font(node: Control, size: int) -> void:
	node.add_theme_font_override("font", font(size))
	node.add_theme_font_size_override("font_size", size)


## 밤 지도 화면의 글꼴 · 버튼 · 판 (색은 MoonTheme). 화면 뿌리에 한 번 걸면 아래로 다 내려감
static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font(15)
	t.default_font_size = 15
	t.set_stylebox("normal", "Button", MoonTheme.box(MoonTheme.BUTTON, MoonTheme.BUTTON_EDGE, 2, 6))
	t.set_stylebox("hover", "Button", MoonTheme.box(MoonTheme.BUTTON.lightened(0.08), Color(MoonTheme.SILVER, 0.7), 2, 6))
	t.set_stylebox("pressed", "Button", MoonTheme.box(MoonTheme.BUTTON_ON, MoonTheme.SILVER, 2, 6))
	t.set_stylebox("hover_pressed", "Button", MoonTheme.box(MoonTheme.BUTTON_ON.lightened(0.06), MoonTheme.SILVER_HI, 2, 6))
	t.set_stylebox("disabled", "Button", MoonTheme.box(Color(MoonTheme.BUTTON, 0.6), Color(MoonTheme.BUTTON_EDGE, 0.6), 2, 6))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", MoonTheme.INK)
	t.set_color("font_hover_color", "Button", MoonTheme.SILVER_HI)
	t.set_color("font_disabled_color", "Button", Color(MoonTheme.INK3, 0.8))
	t.set_color("font_color", "Label", MoonTheme.INK)
	return t


## 성 둘레 자리를 바깥으로 벌림 (그릴 때만, 0~1 → 0~1). 성 자신은 그대로
static func spread(p: Vector2, castle: Vector2) -> Vector2:
	var d: Vector2 = (p - castle) * ART_SIZE
	var r: float = d.length()
	if r < 0.5 or r >= PUSH_RANGE:
		return p
	var up: float = maxf(0.0, -d.y / r)
	return castle + d * ((r + (PUSH + PUSH_UP * up * up) * (1.0 - r / PUSH_RANGE)) / r) / ART_SIZE


## 핀 → 메달 이름
static func pin_medal(kind: String, battle: bool) -> String:
	var group: String = NightMapLogic.PIN_GROUPS.get(kind, "mystery")
	if kind in ["patrol", "church", "ruin", "gather", "treasure"]:
		return kind
	if kind == "grave":
		return "ruin"
	if group == "side" or group == "elite":
		return group
	if battle:
		return "battle"
	return group if group in ["people", "rest"] else "mystery"


## 둥근 빛 (고리 · 강한 몹 · 영주 발밑)
static func glow() -> Texture2D:
	if _glow == null:
		_glow = _radial([0.0, 0.45, 1.0], [0.55, 0.3, 0.0])
	return _glow


## 어둠을 걷는 빛 (마스크용): 안쪽 절반은 다 밝고 가장자리만 흐림
static func light() -> Texture2D:
	if _light == null:
		_light = _radial([0.0, 0.5, 1.0], [1.0, 1.0, 0.0])
	return _light


static func _radial(offsets: Array[float], alphas: Array[float]) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(offsets)
	var colors := PackedColorArray()
	for a: float in alphas:
		colors.append(Color(1, 1, 1, a))
	g.colors = colors
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


## 바닥 한 장: 배경 그림을 셰이더로 (어둠은 mask). 자리 · 크기는 장면이 place()로
class Ground extends Control:
	var _mat: ShaderMaterial

	func _init(mask: Texture2D) -> void:
		name = "NightGround"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/field/night_ground.gdshader")
		_mat.set_shader_parameter("mask", mask)
		material = _mat

	## origin = 지도 (0, 0)의 화면 자리, span = 지도 한 변의 화면 길이. 1배로 볼 때만 Nearest, 줄여 볼 땐 뭉개지지 않게
	func place(origin: Vector2, span: float) -> void:
		var side := Vector2(span, span)
		if position == origin and size == side:
			return
		position = origin
		size = side
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if span >= ART_SIZE else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mat.set_shader_parameter("cells", span)
		queue_redraw()

	func _draw() -> void:
		var tex: Texture2D = NightMapArt.background()
		if tex != null:
			draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)


## 어둠 마스크: 보이는 자리마다 둥근 빛을 찍은 작은 그림 (바뀔 때만 한 번 다시 그림)
class Mask extends SubViewport:
	var _spots: Array[Vector3] = []
	var _canvas: Node2D

	func _init() -> void:
		name = "NightMask"
		size = Vector2i(MASK_SIZE, MASK_SIZE)
		disable_3d = true
		transparent_bg = false
		render_target_update_mode = SubViewport.UPDATE_ONCE
		var back := ColorRect.new()
		back.color = Color.BLACK
		back.size = Vector2(MASK_SIZE, MASK_SIZE)
		add_child(back)
		_canvas = Node2D.new()
		_canvas.draw.connect(_paint)
		add_child(_canvas)

	## spots: (지도 x, 지도 y, 반지름 배경 px)
	func show_spots(spots: Array[Vector3]) -> void:
		if spots == _spots:
			return
		_spots = spots
		_canvas.queue_redraw()
		render_target_update_mode = SubViewport.UPDATE_ONCE

	func _paint() -> void:
		for s: Vector3 in _spots:
			var r: float = s.z / ART_SIZE * MASK_SIZE
			_canvas.draw_texture_rect(NightMapArt.light(), Rect2(Vector2(s.x, s.y) * MASK_SIZE - Vector2(r, r), Vector2(r, r) * 2.0), false)


## 영주 초상 동그라미 + 레벨 숫자
class Portrait extends Control:
	var level: int = 1:
		set(value):
			level = value
			_badge.queue_redraw()
	var _badge := Control.new()

	func _init() -> void:
		name = "LordPortrait"
		custom_minimum_size = Vector2(64, 60)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var face := TextureRect.new()
		face.texture = load("res://assets/portraits/mirabel_smug.png") if ResourceLoader.exists("res://assets/portraits/mirabel_smug.png") else null
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		face.position = Vector2(3, 4)
		face.size = Vector2(52, 52)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cut := Shader.new()  # 동그라미 밖은 투명
		cut.code = "shader_type canvas_item;\nvarying vec2 at;\nvoid vertex() { at = VERTEX - vec2(26.0); }\nvoid fragment() { COLOR.a *= step(length(at), 26.0); }"
		var mat := ShaderMaterial.new()
		mat.shader = cut
		face.material = mat
		add_child(face)
		_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_badge.draw.connect(_draw_badge)
		add_child(_badge)

	func _draw() -> void:
		var mid := Vector2(29, 30)
		draw_circle(mid, 28.0, MoonTheme.PARCH2)
		draw_arc(mid, 27.0, 0, TAU, 48, MoonTheme.SILVER, 2.0)

	func _draw_badge() -> void:
		var badge := Vector2(52, 50)
		_badge.draw_circle(badge, 9.0, MoonTheme.PARCH2)
		_badge.draw_arc(badge, 9.0, 0, TAU, 24, MoonTheme.SILVER, 1.5)
		_badge.draw_string(NightMapArt.font(12), badge + Vector2(-9, 5), str(level), HORIZONTAL_ALIGNMENT_CENTER, 18, 12, MoonTheme.SILVER_HI)


## 해 뜰 때까지 시간 칸 (한 칸 = 1시간): 지난 칸 어둡게 · 지금 칸 금색 · 남은 칸 보라, 끝에 해 + 새벽 시각
class HourBar extends Control:
	var hours: int = 12
	var passed: int = 0
	var dawn: String = "06:00"

	func _init() -> void:
		name = "HourBar"
		custom_minimum_size = Vector2(220, 16)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_time(minutes: int, length: int, dawn_text: String) -> void:
		hours = maxi(ceili(length / 60.0), 1)
		passed = floori(minutes / 60.0)
		dawn = dawn_text
		queue_redraw()

	func _draw() -> void:
		var room: float = size.x - 56.0
		var step: float = room / hours
		for i in hours:
			var col: Color = Color(MoonTheme.LINE, 0.9) if i < passed else (NightMapArt.RING if i == passed else MoonTheme.DOING)
			draw_rect(Rect2(roundf(i * step), 6, maxf(roundf(step) - 3.0, 2.0), 4), col)
		var sun: Texture2D = NightMapArt.glyph("sunrise")
		if sun != null:
			draw_texture(sun, Vector2(room + 2, 0))
		draw_string(NightMapArt.font(10), Vector2(room + 22, 12), dawn, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, NightMapArt.RING)
