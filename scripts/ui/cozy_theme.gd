class_name CozyTheme
extends RefCounted
## 영지 늘 보이는 화면 (할 일 상자 · 자원 바 · 시계 · 건설 바)의 밝은 색과 도트 상자 모양 (C-211).
## 낮 영지에서 열리는 창도 모두 여기 (C-216 건물 창 · C-217 영지민 관리 · 영주 메뉴 · 결산 · 사건 · 일지 · 일시정지 · 대화창). 지하실 · 밤 · 전투는 MoonTheme (어두운 쪽).
## 웹으로 치면 밝은 테마의 CSS 변수 + border-image.
## 상자는 그림 파일 없이 코드로 그린 작은 도트 그림을 9조각으로 늘려 씀 (StyleBoxTexture).

## 바탕: 크림 종이 · 안쪽 조금 진한 종이 · 칸막이 줄
const PAPER := Color("fdf3da")
const PAPER2 := Color("f4e2bd")
const LINE := Color("dcc192")
## 이 창에서 가장 중요한 단추: 초록 바탕 + 크림 글 (업그레이드 · 승급 · 만들기 …)
const GO := Color("6fa04a")
const GO_EDGE := Color("35592c")
const GO_INK := Color("fffbe9")
## 창 머리 띠: 꿀색
const BAND := Color("ebc988")
const BAND_EDGE := Color("a87438")
## 글: 코코아색 · 흐린 · 더 흐린
const INK := Color("47291f")
const INK2 := Color("7a5743")
const INK3 := Color("b08d72")
## 테두리: 나무 갈색 (바깥) · 꿀색 (안쪽) · 못 누르는 것
const WOOD := Color("6b3f2a")
const HONEY := Color("d3a257")
const FADED := Color("cdb494")
## 칸과 단추 바탕은 크림 하나 (PEACH · SKY = PAPER2). 뜻이 있는 것만 색: 철거 · 나쁨 PINK, 좋음 MINT, 밤 · 이상한 것 LILAC, 고른 것 LEMON
const PINK := Color("efbfa6")
const PEACH := PAPER2
const MINT := Color("cfe0a8")
const LILAC := Color("d9d3e6")
const SKY := PAPER2
const LEMON := Color("ffdf7e")
## 크림 바탕에서 읽히는 글 색: 급함 · 하는 중 · 끝 · 좋음 · 보통 · 나쁨 · 가득 참
const ROSE := Color("c93a56")
const GRAPE := Color("8257c2")
const LEAF := Color("3f7a3a")
const GOOD := Color("2f7d33")
const WARN := Color("b3730c")
const BAD := Color("cf3a3a")
const FULL := Color("c8611a")

## 도트 한 칸 = 화면 2픽셀
const DOT: int = 2

static var _cache: Dictionary = {}
static var _theme: Theme = null


## 나무 액자의 두께 (화면 px)
const FRAME: float = 12.0


## 큰 상자 (할 일 · 건설 바 · 카드 창): 나무 널빤지 액자 + 모서리 쇠못 + 아래 그림자. 안쪽 여백은 window_margin
static func window(margin: float = 8.0) -> StyleBoxTexture:
	if not _cache.has("frame"):
		_cache["frame"] = _draw_frame()
	var s := StyleBoxTexture.new()
	s.texture = _cache["frame"]
	s.set_texture_margin_all(9 * DOT)
	s.texture_margin_bottom = 11 * DOT
	s.expand_margin_bottom = 2 * DOT  # 그림자는 상자 밖으로
	s.set_content_margin_all(window_margin(margin))
	return s


## window(margin)의 실제 안쪽 여백: 액자가 두꺼운 만큼 더함
static func window_margin(margin: float) -> float:
	return maxf(margin, 8.0) + FRAME / 2.0


## 액자 창 안에 놓이는 종이 (창고의 설명 · 대장간 칸 · 계산대): 얇은 테두리. 액자 안에 액자를 안 겹치게
static func sheet(margin: float = 8.0) -> StyleBoxTexture:
	return patch(PAPER, WOOD, HONEY, 4, true, margin)


## 액자 그림: 널빤지 테 · 쇠못 · 안쪽 종이
static func _draw_frame() -> Texture2D:
	var n: int = 22
	var img := Image.create(n, n + 2, false, Image.FORMAT_RGBA8)
	var ring: Array[Color] = [Color("38201f"), Color("cf9a5c"), Color("a5683a"), Color("8a5530"), Color("4a2a20"), Color("d9bd8a")]
	for y in n + 2:
		for x in n:
			if y >= 2 and _inside(x, y - 2, n, 2):
				img.set_pixel(x, y, Color("2a1820", 0.55))
	for y in n:
		for x in n:
			if not _inside(x, y, n, 2):
				continue
			var d: int = mini(mini(x, n - 1 - x), mini(y, n - 1 - y))
			if _on_edge(x, y, n, 2, 1):
				d = 0
			var c: Color = PAPER if d >= ring.size() else ring[d]
			if d in [1, 2, 3] and (y > n / 2 and n - 1 - y == d):  # 아래 널은 그늘
				c = c.darkened(0.14)
			img.set_pixel(x, y, c)
	for p: Vector2i in [Vector2i(3, 3), Vector2i(n - 4, 3), Vector2i(3, n - 4), Vector2i(n - 4, n - 4)]:
		for q: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
			img.set_pixelv(p + q, Color("4a2a20"))
		img.set_pixelv(p, Color("e6c98e"))
		img.set_pixelv(p + Vector2i(1, 0), Color("a08a72"))
		img.set_pixelv(p + Vector2i(0, 1), Color("a08a72"))
	img.resize(n * DOT, (n + 2) * DOT, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


## 지금 화면이 낮 영지인가: 밤 지도 · 시작 화면과 같이 쓰는 창 (일지 · 일시정지 · 동료 카드 · 칙령 제단)이 밝게 그릴지 정함
static func day() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	return tree != null and tree.current_scene != null and tree.current_scene.has_method("bright_windows")


## 낮 영지의 땅 위인가 (지하실에 내려가 있으면 거짓): 대화창 · 장면 연출은 지하실에서 어두운 쪽
static func above_ground() -> bool:
	return day() and bool((Engine.get_main_loop() as SceneTree).current_scene.call("bright_windows"))


## 같이 쓰는 창의 글 색: 낮 영지면 크림 바탕용으로 바꾸고, 아니면 그대로
static func day_ink(color: Color) -> Color:
	return ink(color) if day() else color


## 창에 통째로 걸 기본 모양: 낮 영지면 밝은 것, 아니면 없음 (엔진 기본)
static func day_theme() -> Theme:
	return theme() if day() else null


## 어두운 바탕에 맞춘 글 색 → 크림 바탕에서 읽히는 색. 흰색 · 회색은 흐린 만큼 코코아색 셋 중 하나, 색이 있으면 같은 빛깔로 진하게
static func ink(color: Color) -> Color:
	if color.a >= 0.9 and color.get_luminance() < 0.5:  # 이미 진한 색
		return color
	if color.s < 0.25:
		var power: float = color.a * color.v
		return INK if power > 0.78 else (INK2 if power > 0.45 else INK3)
	return Color.from_hsv(color.h, clampf(color.s * 1.2 + 0.25, 0.0, 0.95), minf(color.v, 0.58))


## 글 안에 박힌 색 ([color=#…])까지 크림 바탕용으로 (BBCode 툴팁)
static func ink_bbcode(text: String) -> String:
	var out: String = text
	var done: Dictionary = {}
	for part: String in text.split("[color=").slice(1):
		var code: String = part.get_slice("]", 0)
		if done.has(code) or not Color.html_is_valid(code) and Color.from_string(code, Color.TRANSPARENT) == Color.TRANSPARENT:
			continue
		done[code] = true
		out = out.replace("[color=%s]" % code, "[color=#%s]" % ink(Color.from_string(code, INK)).to_html(false))
	return out


## 작은 상자 (칩 · 버튼 · 줄): 둥근 도트 모서리 + 위쪽 밝은 줄
static func tile(bg: Color, border: Color, margin: float = 4.0) -> StyleBoxTexture:
	return patch(bg, border, bg.lightened(0.55), 2, false, margin)


## 파스텔 바탕에 어울리는 테두리: 회색으로 죽지 않게 더 진하고 조금 어둡게
static func edge(bg: Color) -> Color:
	if bg.is_equal_approx(PAPER2):
		return Color("b98a52")
	return Color.from_hsv(bg.h, minf(bg.s * 1.7 + 0.08, 1.0), bg.v * 0.82)


## 버튼: 바탕색을 정해 주면 보통 · 올림 · 눌림(고름) · 못 누름을 한 번에
static func style_button(button: Button, bg: Color = PAPER2, margin: float = 6.0) -> void:
	if bg == GO:
		_style_go(button, margin)
		return
	var line: Color = edge(bg)
	button.add_theme_stylebox_override("normal", tile(bg, line, margin))
	button.add_theme_stylebox_override("hover", tile(bg.lightened(0.4), WOOD, margin))
	button.add_theme_stylebox_override("pressed", tile(LEMON, WOOD, margin))
	button.add_theme_stylebox_override("hover_pressed", tile(LEMON.lightened(0.3), WOOD, margin))
	button.add_theme_stylebox_override("disabled", tile(bg.lerp(PAPER, 0.6), Color(FADED, 0.8), margin))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	ink_button(button)


static func _style_go(button: Button, margin: float) -> void:
	button.add_theme_stylebox_override("normal", tile(GO, GO_EDGE, margin))
	button.add_theme_stylebox_override("hover", tile(GO.lightened(0.15), GO_EDGE, margin))
	button.add_theme_stylebox_override("pressed", tile(GO.darkened(0.1), GO_EDGE, margin))
	button.add_theme_stylebox_override("hover_pressed", tile(GO, GO_EDGE, margin))
	button.add_theme_stylebox_override("disabled", tile(Color("e3d7b8"), Color(FADED, 0.9), margin))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, GO_INK)
	button.add_theme_color_override("font_disabled_color", INK3)


## 버튼 글 · 아이콘만 코코아색으로 (바탕 없는 버튼). icon = 흰 선 아이콘도 물들일지 (도트 그림은 false)
static func ink_button(button: Button, icon: bool = false) -> void:
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, INK)
	button.add_theme_color_override("font_disabled_color", INK3)
	if icon:
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
			button.add_theme_color_override(state, INK)
		button.add_theme_color_override("icon_disabled_color", INK3)


## 창 하나에 통째로 거는 기본 모양 (C-216): 색을 따로 안 정한 글 · 버튼 · 입력 칸 · 막대 · 고르기 목록 · 툴팁까지 밝게.
## 웹으로 치면 창에 붙이는 클래스 하나 (.cozy) — 안쪽 요소가 물려받음
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.set_color("font_color", "Label", INK)
	t.set_color("default_color", "RichTextLabel", INK)
	for type: String in ["Button", "OptionButton", "MenuButton"]:
		var line: Color = edge(PAPER2)
		t.set_stylebox("normal", type, tile(PAPER2, line, 5.0))
		t.set_stylebox("hover", type, tile(PAPER2.lightened(0.4), WOOD, 5.0))
		t.set_stylebox("pressed", type, tile(LEMON, WOOD, 5.0))
		t.set_stylebox("hover_pressed", type, tile(LEMON.lightened(0.3), WOOD, 5.0))
		t.set_stylebox("disabled", type, tile(PAPER2.lerp(PAPER, 0.6), Color(FADED, 0.8), 5.0))
		t.set_stylebox("focus", type, StyleBoxEmpty.new())
	for type: String in ["Button", "OptionButton", "MenuButton", "CheckBox"]:
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			t.set_color(state, type, INK)
		t.set_color("font_disabled_color", type, INK3)
	t.set_icon("arrow", "OptionButton", _dots(["#####", ".###.", "..#.."], WOOD))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	var blank: Array = ["#######", "#ooooo#", "#ooooo#", "#ooooo#", "#ooooo#", "#ooooo#", "#######"]
	var tick: Array = ["#######", "#oooox#", "#oooxx#", "#xoxxo#", "#xxxoo#", "#oxooo#", "#######"]
	t.set_icon("unchecked", "CheckBox", _dots(blank, WOOD))
	t.set_icon("checked", "CheckBox", _dots(tick, WOOD))
	t.set_icon("unchecked_disabled", "CheckBox", _dots(blank, FADED))
	t.set_icon("checked_disabled", "CheckBox", _dots(tick, FADED))
	t.set_stylebox("normal", "LineEdit", tile(PAPER.lightened(0.5), LINE, 5.0))
	t.set_stylebox("read_only", "LineEdit", tile(PAPER2, FADED, 5.0))
	t.set_stylebox("focus", "LineEdit", StyleBoxEmpty.new())
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_uneditable_color", "LineEdit", INK2)
	t.set_color("font_placeholder_color", "LineEdit", INK3)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_stylebox("background", "ProgressBar", _flat(LINE))
	t.set_stylebox("fill", "ProgressBar", _flat(LEAF))
	t.set_color("font_color", "ProgressBar", INK)
	for vertical: bool in [false, true]:
		var line := StyleBoxLine.new()
		line.color = LINE
		line.thickness = 2
		line.vertical = vertical
		t.set_stylebox("separator", "VSeparator" if vertical else "HSeparator", line)
	for type: String in ["VScrollBar", "HScrollBar"]:  # 8픽셀 자리에 5픽셀 막대: 글 끝과 틈을 둠
		t.set_stylebox("scroll", type, _bar_flat(Color(LINE, 0.5), type))
		t.set_stylebox("grabber", type, _bar_flat(HONEY, type))
		t.set_stylebox("grabber_highlight", type, _bar_flat(HONEY.darkened(0.1), type))
		t.set_stylebox("grabber_pressed", type, _bar_flat(WOOD, type))
	t.set_stylebox("panel", "PopupMenu", tile(PAPER, WOOD, 6.0))
	t.set_stylebox("hover", "PopupMenu", _flat(LEMON))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_color("font_disabled_color", "PopupMenu", INK3)
	var tip := tile(PAPER, WOOD, 7.0)  # 위아래는 얇게: 두꺼우면 화면 맨 아래 버튼에서 말풍선이 마우스를 덮어 클릭을 가로챔
	tip.content_margin_top = 3.0
	tip.content_margin_bottom = 3.0
	t.set_stylebox("panel", "TooltipPanel", tip)
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_color("font_shadow_color", "TooltipLabel", Color(0, 0, 0, 0))
	_theme = t
	return t


## 막대: 연한 바탕 + 정한 색 (피로 · 생산 · 창고)
static func style_bar(bar: ProgressBar, fill: Color) -> void:
	bar.add_theme_stylebox_override("background", _flat(LINE))
	bar.add_theme_stylebox_override("fill", _flat(fill))


static func _bar_flat(color: Color, type: String) -> StyleBoxFlat:
	var s: StyleBoxFlat = _flat(color, 4.0)
	if type == "VScrollBar":
		s.expand_margin_left = -3.0
	else:
		s.expand_margin_top = -3.0
	return s


static func _flat(color: Color, margin: float = 0.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(2)
	s.set_content_margin_all(margin)
	return s


## 도트 글자판 → 그림 (# = 정한 색 · o = 크림 · x = 초록). 체크 칸 · 화살표
static func _dots(rows: Array, color: Color) -> Texture2D:
	var img := Image.create(String(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in String(rows[y]).length():
			var dot: String = String(rows[y])[x]
			if dot != ".":
				img.set_pixel(x, y, PAPER.lightened(0.5) if dot == "o" else (LEAF if dot == "x" else color))
	img.resize(img.get_width() * DOT, img.get_height() * DOT, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


## 창 머리 띠: 꿀색 판
static func head_band(margin: float = 6.0) -> StyleBoxTexture:
	return tile(BAND, BAND_EDGE, margin)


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
static func patch(bg: Color, border: Color, inner: Color, radius: int, shadow: bool, margin: float) -> StyleBoxTexture:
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
			elif not shadow and border.is_equal_approx(LINE):  # 글 상자: 눌린 종이 (위가 그늘)
				if y == 1:
					color = bg.darkened(0.06)
			elif not shadow and y == 1:  # 단추 · 칸: 위는 밝게, 아래 한 도트는 진하게 (도톰하게)
				color = inner
			elif not shadow and y == n - 2:
				color = bg.darkened(0.16)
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
