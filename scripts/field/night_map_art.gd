class_name NightMapArt
extends RefCounted
## 밤 지도 그림 (C-214): 배경 · 메달 · 글꼴 · 구름 마스크를 한 곳에. 규칙은 모르고 그리는 재료만.
## 웹으로 치면 화면 하나가 쓰는 에셋 · 스타일 모듈. 그림 원본: art/source/night_map/*.aseprite (프레임 태그 = 아이콘 이름)

## 배경 그림 한 변 (px) = 지도 0~1
const ART_SIZE: float = 3840.0
## 성 그림 · 마을이 차지하는 칸 (배경 px, 성 자리 기준): 길은 이 밖에서 시작
const CASTLE_BOX: Rect2 = Rect2(-84, -146, 168, 214)
## 구름이 걷히는 반지름 (배경 px) · 마스크 한 변
const LIGHT_RADIUS: float = 140.0
const CASTLE_LIGHT: float = 270.0
const MASK_SIZE: int = 960
## 지도 밖 바탕 (배경 모서리 색에 어둠을 입힌 값)
const OUTSIDE: Color = Color(0.06, 0.0685, 0.1345)
## 색: 지나온 길 · 아직 안 간 길 · 윤곽 · 금색 고리
const ROAD_GOLD: Color = Color("e8b04a")
const ROAD_SAND: Color = Color("a8946f")
const INK: Color = Color("150f22")
## 방금 열린 길 · 해 뜨기 전에 못 돌아오는 자리 · 길 안내
const ROAD_FRESH: Color = Color("fff6cf")
const LATE: Color = Color("ff8a4c")
const GUIDE: Color = Color("ffd24a")
const RING: Color = Color("ffe08a")

static var _glow: GradientTexture2D
static var _light: GradientTexture2D
static var _cone: GradientTexture2D


static func medal(file: String) -> Texture2D:
	return PixelArt.texture("night_map/icons", "medal_" + file)


static func glyph(file: String) -> Texture2D:
	return PixelArt.texture("night_map/icons", "glyph_" + file)


static func background() -> Texture2D:
	return PixelArt.texture("night_map", "bg")


## 도트 글꼴 (GameTheme.pixel): 정해진 크기에서만 또렷함 — 10 · 20 · 12 · 24 · 15 · 30
static func font(size: int) -> Font:
	return GameTheme.pixel(size)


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


## 핀 → 메달 이름 (C-320: 전투 · 강적 · 채집 · 사건 · 사람 다섯 가지만)
static func pin_medal(kind: String, battle: bool) -> String:
	var group: String = NightMapLogic.PIN_GROUPS.get(kind, "mystery")
	if group in ["elite", "people"]:
		return group
	if battle:
		return "battle"
	return "gather" if group == "rest" else "mystery"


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


## 가운데에서 끝까지 고르게 옅어지는 빛 (오늘 갈 만한 땅의 경계를 두 자리의 가운데에 두려고)
static func cone() -> Texture2D:
	if _cone == null:
		_cone = _radial([0.0, 1.0], [1.0, 0.0])
	return _cone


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


## 네 땅의 주인이 켜 둔 등의 빛 (1막 원 바깥, 가안): 서 푸른 달빛 · 북 붉은 화로 · 남 흰 촛불 · 동 금빛
const LAMP_COLORS: Dictionary = {"west": Color(0.36, 0.62, 1.0), "north": Color(1.0, 0.3, 0.16), "south": Color(1.0, 0.98, 0.92), "east": Color(1.0, 0.76, 0.2)}


## 바닥 한 장: 배경 그림을 셰이더로 (어둠은 mask). 자리 · 크기는 장면이 place()로
class Ground extends Control:
	## 1막 원이면 지도 끝 바깥도 안개로 이어 그리는 폭 (지도 한 변의 몇 배)
	const FOG_PAD: float = 0.3
	var pad: float = FOG_PAD
	var _mat: ShaderMaterial
	var _ring: float = 0.0

	func _init(mask: Texture2D, opening: Texture2D = null) -> void:
		name = "NightGround"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/field/night_ground.gdshader")
		_mat.set_shader_parameter("mask", mask)
		_mat.set_shader_parameter("opening", opening)
		_mat.set_shader_parameter("clouds", PixelArt.texture("night_map", "clouds"))
		_mat.set_shader_parameter("art", ART_SIZE)
		material = _mat

	## 1막 원: 이 원 바깥은 안개 (radius 0 = 원 없음). 마스크의 초록 칸은 안개가 걷힌 큰길
	func set_ring(center: Vector2, radius: float) -> void:
		_mat.set_shader_parameter("ring_center", center)
		_mat.set_shader_parameter("ring", radius)
		if _ring != radius:
			_ring = radius
			queue_redraw()

	## 오늘 밤 갈 만한 땅 (RangeMask) · 해 뜬 뒤에 돌아오는 자리가 보이나
	func set_range(range_mask: Texture2D, on: bool) -> void:
		_mat.set_shader_parameter("range_mask", range_mask)
		_mat.set_shader_parameter("ranged", on)

	## 걷히는 연출의 지금 모습 (NightClouds.wave 셋) · 큰길이 성에서 어디까지 열렸나 (지도 0~1)
	func set_waves(waves: Array[Vector4], moving: bool, road_front: float) -> void:
		_mat.set_shader_parameter("waves", waves)
		_mat.set_shader_parameter("moving", moving)
		_mat.set_shader_parameter("road_front", road_front)

	## 안개 너머 주인들의 불빛: [[지도 자리 (0~1), 색]…] (4개까지)
	func set_lamps(lamps: Array[Array]) -> void:
		var at := PackedVector2Array()
		var colors := PackedColorArray()
		for lamp: Array in lamps:
			at.append(lamp[0])
			colors.append(lamp[1])
		_mat.set_shader_parameter("lamps", lamps.size())
		_mat.set_shader_parameter("lamp_at", at)
		_mat.set_shader_parameter("lamp_color", colors)

	## origin = 지도 (0, 0)의 화면 자리, span = 지도 한 변의 화면 길이. 1배로 볼 때만 Nearest, 줄여 볼 땐 뭉개지지 않게
	func place(origin: Vector2, span: float) -> void:
		var side := Vector2(span, span)
		if position == origin and size == side:
			return
		position = origin
		size = side
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if span >= ART_SIZE else CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_mat.set_shader_parameter("grain", _grain(span / ART_SIZE))
		queue_redraw()

	## 구름 한 도트가 배경 몇 px인가: 가까이는 배경 도트와 같게, 멀리는 화면에서 자글거리지 않게 두 배씩 크게
	func _grain(scale_now: float) -> float:
		var grain: float = 1.0
		while grain * scale_now < 1.3:
			grain *= 2.0
		return grain

	func _draw() -> void:
		var tex: Texture2D = NightMapArt.background()
		if tex == null:
			return
		if _ring <= 0.0:
			draw_texture_rect(tex, Rect2(Vector2.ZERO, size), false)
			return
		var part: Vector2 = tex.get_size()
		draw_texture_rect_region(tex, Rect2(-size * pad, size * (1.0 + pad * 2.0)), Rect2(-part * pad, part * (1.0 + pad * 2.0)), Color.WHITE, false, false)


## 구름 마스크: 보이는 자리마다 둥근 빛을 찍은 작은 그림 (바뀔 때만 한 번 다시 그림)
class Mask extends SubViewport:
	var _spots: Array[Vector3] = []
	var _clear: Array[Vector3] = []
	var _third: Array[Vector3] = []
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
		var add := CanvasItemMaterial.new()  # 빨강 칸과 초록 칸이 서로 안 지우게
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_canvas.material = add
		_canvas.draw.connect(_paint)
		add_child(_canvas)

	## spots: 밝은 곳 (빨강 칸) · clear: 1막 원 바깥의 안개가 걷힌 곳 (초록 칸). (지도 x, 지도 y, 반지름 배경 px). 걷히는 연출용 마스크는 세 칸을 연출 셋의 새 자리로 씀
	func show_spots(spots: Array[Vector3], clear: Array[Vector3] = [], third: Array[Vector3] = []) -> void:
		if spots == _spots and clear == _clear and third == _third:
			return
		_spots = spots
		_clear = clear
		_third = third
		_canvas.queue_redraw()
		render_target_update_mode = SubViewport.UPDATE_ONCE

	func _paint() -> void:
		for s: Vector3 in _spots:
			_stamp(s, Color.RED)
		for s: Vector3 in _clear:
			_stamp(s, Color.GREEN)
		for s: Vector3 in _third:
			_stamp(s, Color.BLUE)

	func _stamp(s: Vector3, color: Color) -> void:
		var r: float = s.z / ART_SIZE * MASK_SIZE
		_canvas.draw_texture_rect(NightMapArt.light(), Rect2(Vector2(s.x, s.y) * MASK_SIZE - Vector2(r, r), Vector2(r, r) * 2.0), false, color)


## 오늘 밤 갈 만한 땅: 다녀올 수 있는 자리 (빨강)와 늦는 자리 (초록)의 세기가 같은 곳이 경계
class RangeMask extends Mask:
	const REACH: float = 300.0

	func _stamp(s: Vector3, color: Color) -> void:
		var r: float = REACH / ART_SIZE * MASK_SIZE
		_canvas.draw_texture_rect(NightMapArt.cone(), Rect2(Vector2(s.x, s.y) * MASK_SIZE - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(color, s.z))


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
