class_name ShopLook
extends RefCounted
## 상점 화면의 색 한 벌과 같이 쓰는 그리기 (merchant.md 5장): 사기 = 나무 선반 · 팔기 = 초록 창고 선반 · 의뢰 = 코르크 판 · 어둠의 상인 = 보랏빛 선반.
## 웹으로 치면 탭마다 바뀌는 CSS 변수 묶음.

const EDGE := Color("2a1620")
const CREAM := Color("fff8e6")
const GOLD := Color("ffd14d")
const RED := Color("c8344e")

## 선반 안쪽 벽 · 그늘 · 고른 칸 · 선반 판 · 판 위 밝은 줄 · 판 위 글 · 선반 틀
var back := Color("dcae74")
var shade := Color("b9844f")
var lit := Color("fff0b0")
var plank := Color("7c4a30")
var plank_hi := Color("f0c088")
var plank_ink := Color("fff4dc")
var frame := Color("5a3428")
## 값표 바탕 · 테두리 · 글
var tag := Color("fff6e0")
var tag_edge := Color("7a4a34")
var tag_ink := Color("553427")
var tag_bad := Color("cf3a3a")
## 종이 (계산대 · 말풍선) 위 글: 보통 · 흐림 · 금색 · 좋음 · 나쁨
var ink := CozyTheme.INK
var ink2 := CozyTheme.INK2
var gold_ink := CozyTheme.WARN
var good := CozyTheme.GOOD
var bad := CozyTheme.BAD
## 탭 색 (사기 · 팔기 · 의뢰가 서로 다름)
var accent := CozyTheme.PEACH
var bright: bool = true


static func of(tab: String, dark: bool, bright_paper: bool) -> ShopLook:
	var look := ShopLook.new()
	look.bright = bright_paper
	if not bright_paper:
		look.ink = MoonTheme.INK
		look.ink2 = MoonTheme.INK2
		look.gold_ink = GOLD
		look.good = MoonTheme.DONE
		look.bad = MoonTheme.BLOOD_HI
	if dark:
		look.back = Color("4c3a6c")
		look.shade = Color("2f2248")
		look.lit = Color("8a6cc4")
		look.plank = Color("21142f")
		look.plank_hi = Color("7a5aa8")
		look.plank_ink = Color("ece6f5")
		look.frame = Color("150d20")
		look.tag = Color("2c1c42")
		look.tag_edge = Color("b08ae0")
		look.tag_ink = GOLD
		look.tag_bad = Color("ff7085")
		look.accent = Color("3b2f5c")
	elif tab == "sell":
		look.back = Color("a8cdb0")
		look.shade = Color("7ba68a")
		look.plank = Color("3f6b56")
		look.plank_hi = Color("d2ecd4")
		look.plank_ink = Color("f4fff0")
		look.frame = Color("2c4a3e")
		look.accent = CozyTheme.MINT
	elif tab == "deal":
		look.back = Color("d2a06c")
		look.shade = Color("b07c4a")
		look.accent = CozyTheme.LILAC
	return look


## 종이 상자 (계산대)
func paper(margin: float) -> StyleBox:
	return CozyTheme.window(margin) if bright else MoonTheme.talk(margin)


## 단추 모양: 낮은 파스텔, 밤은 보라. main = 사기 · 팔기처럼 가장 중요한 단추 (밤에도 눈에 띄게)
func style_button(button: Button, color: Color, margin: float = 6.0, main: bool = false) -> void:
	if bright:
		CozyTheme.style_button(button, color, margin)
		return
	MoonTheme.style_button(button, margin)
	if main:
		button.add_theme_stylebox_override("normal", MoonTheme.box(Color("6446a0"), Color("b08ae0"), 2, margin))
		button.add_theme_stylebox_override("hover", MoonTheme.box(Color("7a58bc"), GOLD, 2, margin))


## 등급 이름과 색 (대장간과 같은 이름)
const GRADES: Array[String] = ["", "일반", "고급", "희귀", "유니크"]
const GRADE_MARKS: Array[Color] = [Color("6a4a3a"), Color("6a4a3a"), Color("2f7d4a"), Color("2f6fb3"), Color("8257c2")]


# ── 그리기 ────────────────────────────────────────────

## 물건 그림의 모양만 흰색으로 채운 그림 (테두리용, 한 번 만들어 기억)
static var _shapes: Dictionary = {}
## 그림 아래쪽에 비어 있는 줄 수 (선반에 떠 보이지 않게 내려 놓는 만큼)
static var _gaps: Dictionary = {}


static func shape_of(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if _shapes.has(tex):
		return _shapes[tex]
	var out: Texture2D = null
	var image: Image = tex.get_image()
	if image != null and not image.is_empty():
		image = image.duplicate() as Image
		if image.is_compressed():
			image.decompress()
		image.convert(Image.FORMAT_RGBA8)
		_gaps[tex] = image.get_height() - image.get_used_rect().end.y
		for y in image.get_height():
			for x in image.get_width():
				image.set_pixel(x, y, Color.WHITE if image.get_pixel(x, y).a > 0.5 else Color(1, 1, 1, 0))
		out = ImageTexture.create_from_image(image)
	_shapes[tex] = out
	return out


static func empty_rows(tex: Texture2D) -> int:
	shape_of(tex)
	return int(_gaps.get(tex, 0))


## 물건 그림 + 모양을 따라 두른 테두리 (굵기는 늘 3픽셀)
static func rimmed(ci: CanvasItem, tex: Texture2D, box: Rect2, rim: Color, tint: Color = Color.WHITE) -> void:
	if tex == null:
		return
	var shape: Texture2D = shape_of(tex)
	if shape != null and rim.a > 0.0:
		for step: Vector2 in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, -3), Vector2(0, 3), Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2)]:
			ci.draw_texture_rect(shape, Rect2(box.position + step, box.size), false, rim)
	ci.draw_texture_rect(tex, box, false, tint)


## 칸 너비에 맞춰 글을 줄임 (끝에 …)
static func fit(font: Font, text: String, width: float, px: int) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= width:
		return text
	var cut: String = text
	while cut.length() > 1 and font.get_string_size(cut + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		cut = cut.left(-1)
	return cut.strip_edges() + "…"


## 낱말 단위로 줄을 바꿈 (엔진은 한글을 낱말 중간에서 끊음)
static func wrap_words(font: Font, text: String, width: float, px: int) -> String:
	var out: PackedStringArray = []
	for line: String in text.split("\n"):
		var now: String = ""
		for word: String in line.split(" "):
			var longer: String = word if now == "" else now + " " + word
			if now != "" and font.get_string_size(longer, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
				out.append(now)
				now = word
			else:
				now = longer
		out.append(now)
	return "\n".join(out)


## 색 띠 딱지 (장날 · 희귀 · 찾는 물건). 그린 너비를 돌려줌
static func ribbon(ci: CanvasItem, at: Vector2, text: String, color: Color, max_width: float) -> float:
	var font: Font = ThemeDB.fallback_font
	var words: String = fit(font, text, max_width - 14.0, 13)
	var w: float = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14.0
	ci.draw_rect(Rect2(at + Vector2(0, 2), Vector2(w, 20)), Color(EDGE, 0.55))
	ci.draw_rect(Rect2(at, Vector2(w, 20)), color)
	ci.draw_rect(Rect2(at, Vector2(w, 2)), color.lightened(0.35))
	ci.draw_string(font, at + Vector2(7, 15), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, EDGE if color.get_luminance() > 0.5 else Color.WHITE)
	return w


## 위에 걸린 차양: 그림을 가로로 이어 붙임
static func awning(ci: CanvasItem, width: float, dot: float, dark: bool) -> void:
	_tile_row(ci, PixelArt.texture("shop", "cart_awning" if dark else "awning"), width, 0.0, dot, 14.0)


## 널빤지 벽 (벽 그림의 진열장 위쪽 민무늬만)
static func wall(ci: CanvasItem, size: Vector2, dot: float, dark: bool) -> void:
	var y: float = 0.0
	while y < size.y:
		_tile_row(ci, PixelArt.texture("shop", "cart_wall" if dark else "wall"), size.x, y, dot, 56.0)
		y += 56.0 * dot


static func _tile_row(ci: CanvasItem, tex: Texture2D, width: float, y: float, dot: float, rows: float) -> void:
	if tex == null:
		return
	var x: float = 0.0
	while x < width:
		ci.draw_texture_rect_region(tex, Rect2(x, y, tex.get_width() * dot, rows * dot), Rect2(0, 0, tex.get_width(), rows))
		x += tex.get_width() * dot


## 장날 깃발 줄
static func bunting(ci: CanvasItem, width: float, y: float) -> void:
	var colors: Array[Color] = [GOLD, Color("e8606a"), Color("7cc48c"), Color("7aa8e8")]
	var i: int = 0
	var x: float = 6.0
	while x < width:
		var sag: float = 4.0 * sin(x / 90.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, y + sag), Vector2(x + 18, y + sag), Vector2(x + 9, y + 15 + sag)]), colors[i % 4])
		x += 26.0
		i += 1
