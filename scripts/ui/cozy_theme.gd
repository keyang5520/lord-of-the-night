class_name CozyTheme
extends RefCounted
## 영지 늘 보이는 화면 (할 일 상자 · 자원 바 · 시계 · 건설 바)의 밝은 색과 도트 상자 모양 (C-211).
## 웹으로 치면 밝은 테마의 CSS 변수 + border-image. 건물 창 · 창고 · 연구 같은 큰 창은 아직 MoonTheme (어두운 쪽).
## 상자는 그림 파일 없이 코드로 그린 작은 도트 그림을 9조각으로 늘려 씀 (StyleBoxTexture).

## 바탕: 크림 종이 · 안쪽 조금 진한 종이 · 칸막이 줄
const PAPER := Color("fff6e0")
const PAPER2 := Color("fbe8c4")
const LINE := Color("e6c596")
## 글: 코코아색 · 흐린 · 더 흐린
const INK := Color("553427")
const INK2 := Color("86614c")
const INK3 := Color("b08d72")
## 테두리: 나무 갈색 (바깥) · 꿀색 (안쪽) · 못 누르는 것
const WOOD := Color("7a4a34")
const HONEY := Color("eebb6a")
const FADED := Color("cdb494")
## 파스텔 바탕 (묶음마다 다르게)
const PINK := Color("ffc9cd")
const PEACH := Color("ffdcae")
const MINT := Color("cdebc0")
const LILAC := Color("e2d4f7")
const SKY := Color("cfe6f7")
const LEMON := Color("fff0a8")
## 크림 바탕에서 읽히는 글 색: 급함 · 하는 중 · 끝 · 좋음 · 보통 · 나쁨 · 가득 참
const ROSE := Color("c93a56")
const GRAPE := Color("8257c2")
const LEAF := Color("2f8560")
const GOOD := Color("2f7d33")
const WARN := Color("b3730c")
const BAD := Color("cf3a3a")
const FULL := Color("c8611a")

## 도트 한 칸 = 화면 2픽셀
const DOT: int = 2

static var _cache: Dictionary = {}


## 큰 상자 (할 일 · 건설 바 · 카드 창): 나무 테두리 + 꿀색 안쪽 테 + 아래 그림자
static func window(margin: float = 8.0) -> StyleBoxTexture:
	return _patch(PAPER, WOOD, HONEY, 4, true, margin)


## 작은 상자 (칩 · 버튼 · 줄): 둥근 도트 모서리 + 위쪽 밝은 줄
static func tile(bg: Color, border: Color, margin: float = 4.0) -> StyleBoxTexture:
	return _patch(bg, border, bg.lightened(0.55), 2, false, margin)


## 파스텔 바탕에 어울리는 테두리: 회색으로 죽지 않게 더 진하고 조금 어둡게
static func edge(bg: Color) -> Color:
	return Color.from_hsv(bg.h, minf(bg.s * 1.7 + 0.08, 1.0), bg.v * 0.82)


## 버튼: 바탕색을 정해 주면 보통 · 올림 · 눌림(고름) · 못 누름을 한 번에
static func style_button(button: Button, bg: Color = PAPER2, margin: float = 6.0) -> void:
	var line: Color = edge(bg)
	button.add_theme_stylebox_override("normal", tile(bg, line, margin))
	button.add_theme_stylebox_override("hover", tile(bg.lightened(0.4), WOOD, margin))
	button.add_theme_stylebox_override("pressed", tile(LEMON, WOOD, margin))
	button.add_theme_stylebox_override("hover_pressed", tile(LEMON.lightened(0.3), WOOD, margin))
	button.add_theme_stylebox_override("disabled", tile(bg.lerp(PAPER, 0.6), Color(FADED, 0.8), margin))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	ink_button(button)


## 버튼 글 · 아이콘만 코코아색으로 (바탕 없는 버튼). icon = 흰 선 아이콘도 물들일지 (도트 그림은 false)
static func ink_button(button: Button, icon: bool = false) -> void:
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, INK)
	button.add_theme_color_override("font_disabled_color", INK3)
	if icon:
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
			button.add_theme_color_override(state, INK)
		button.add_theme_color_override("icon_disabled_color", INK3)


## 세로 칸막이 색
static func style_separator(sep: Separator, vertical: bool = true) -> void:
	var line := StyleBoxLine.new()
	line.color = LINE
	line.thickness = 2
	line.vertical = vertical
	sep.add_theme_stylebox_override("separator", line)


## 작은 도트 표시: heart · star · leaf · house · crown · tool (머리글 앞, 7×7 도트)
const MARKS: Dictionary = {
	"heart": [".##.##.", "#o##x##", "#o#####", "#######", ".#####.", "..###..", "...#..."],
	"star": ["...#...", "...#...", "#######", ".##o##.", "..###..", ".##.##.", ".#...#."],
	"leaf": [".....##", "..####.", ".##o##.", ".#o###.", ".####..", "#......", "#......"],
	"house": ["...#...", "..###..", ".#####.", "#######", ".#oo##.", ".#oo##.", ".#oo##."],
	"crown": [".......", "#..#..#", "##.#.##", "#######", "#o###o#", "#######", "......."],
	"tool": [".#####.", ".##o##.", ".#####.", "...x...", "...x...", "...x...", "...x..."],
}


static func mark(id: String, color: Color) -> Texture2D:
	var key: String = "mark %s %s" % [id, color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = MARKS[id]
	var img := Image.create(7, 7, false, Image.FORMAT_RGBA8)
	for y in 7:
		for x in 7:
			var dot: String = String(rows[y])[x]
			if dot != ".":
				img.set_pixel(x, y, color.lightened(0.55) if dot == "o" else (color.darkened(0.25) if dot == "x" else color))
	img.resize(7 * DOT, 7 * DOT, Image.INTERPOLATE_NEAREST)
	_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key]


## 표시 하나를 줄에 넣을 그림 칸으로
static func mark_rect(id: String, color: Color) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = mark(id, color)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


## 도트 상자 그림 → 9조각 상자. radius = 모서리 도트 수, shadow = 아래 그림자 한 도트
static func _patch(bg: Color, border: Color, inner: Color, radius: int, shadow: bool, margin: float) -> StyleBoxTexture:
	var key: String = "%s %s %s %d %s" % [bg.to_html(), border.to_html(), inner.to_html(), radius, shadow]
	if not _cache.has(key):
		_cache[key] = _draw_patch(bg, border, inner, radius, shadow)
	var s := StyleBoxTexture.new()
	s.texture = _cache[key]
	s.set_texture_margin_all((radius + 1) * DOT)
	if shadow:
		s.texture_margin_bottom = (radius + 2) * DOT
		s.expand_margin_bottom = DOT  # 그림자는 상자 밖으로: 안쪽 배치는 그대로
	s.set_content_margin_all(margin)
	return s


static func _draw_patch(bg: Color, border: Color, inner: Color, radius: int, shadow: bool) -> Texture2D:
	var n: int = radius * 2 + 4
	var img := Image.create(n, n + (1 if shadow else 0), false, Image.FORMAT_RGBA8)
	if shadow:
		for x in n:
			for y in n:
				if _inside(x, y, n, radius):
					img.set_pixel(x, y + 1, border.darkened(0.45))
	for x in n:
		for y in n:
			if not _inside(x, y, n, radius):
				continue
			var color: Color = bg
			if _on_edge(x, y, n, radius, 1):
				color = border
			elif shadow and _on_edge(x, y, n, radius, 2):  # 큰 상자: 안쪽 꿀색 테 한 바퀴
				color = inner
			elif not shadow and y == 1:  # 작은 상자: 위쪽만 밝게
				color = inner
			img.set_pixel(x, y, color)
	img.resize(img.get_width() * DOT, img.get_height() * DOT, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


## 둥근 네모 안인가 (도트 좌표)
static func _inside(x: int, y: int, n: int, radius: int) -> bool:
	if x < 0 or y < 0 or x >= n or y >= n:
		return false
	var dx: float = maxf(maxf(radius - 0.5 - x, x - (n - radius - 0.5)), 0.0)
	var dy: float = maxf(maxf(radius - 0.5 - y, y - (n - radius - 0.5)), 0.0)
	return dx * dx + dy * dy <= (radius - 0.3) * (radius - 0.3)


## 가장자리에서 depth 도트 안쪽까지인가
static func _on_edge(x: int, y: int, n: int, radius: int, depth: int) -> bool:
	for d: Vector2i in [Vector2i(depth, 0), Vector2i(-depth, 0), Vector2i(0, depth), Vector2i(0, -depth)]:
		if not _inside(x + d.x, y + d.y, n, radius):
			return true
	return false
