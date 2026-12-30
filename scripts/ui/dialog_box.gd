class_name DialogBox
## 연출 대화창 그리기 (C-154 · C-155 지도 연출 · C-167 전투 앞 연출이 같이 씀, 모양이 어긋나지 않게).
## 위아래 검은 띠 · 위 자막 · 아래 넓은 대사 상자 + 말하는 사람 도트 초상 (상자 위로 섬, 이름표는 초상 아래 · 미라벨 오른쪽 · 그 밖은 왼쪽, 그림이 없으면 도형).
## 웹으로 치면 캔버스에 그리는 공용 함수 모음 (노드가 아님): 그리는 쪽 Control의 _draw()에서 부름.

const BAR_H: float = 56.0
const NAMES: Dictionary = {"sebas": "세바스", "mirabel": "미라벨", "bram": "하겐", "otto": "감찰관 오토", "luka": "서기 루카", "baron": "케일 남작",
	"h_bram": "하겐", "h_brann": "브란", "h_kas": "카스", "h_sera": "세라", "h_elin": "엘린", "finch": "핀치", "martha": "마르타", "tobin": "토빈", "hanna": "한나", "liese": "리제", "jonas": "요나스", "varg": "바르그", "niko": "어린 병사", "envoy": "남작의 사자"}
## 초상 그림이 없는 사람: 이름은 상자 안 위에
const FACELESS: Array[String] = ["envoy"]
## 대화창 (도트 초상, 달밤의 성채 색): 아래 넓은 상자 · 초상이 상자 위로 섬 · 이름표는 초상 아래
const BOX_H: float = 132.0
const BOX_MARGIN: float = 56.0  # 상자 왼 · 오른 여백
const BOX_BOTTOM: float = 22.0  # 화면 아래에서 상자 아래까지
## 초상 높이 (화면 높이에 맞춰 줄어듦) · 상자 아래로 내려 겹치는 양
const PORTRAIT_H: float = 360.0
const PORTRAIT_SINK: float = 8.0
const NAME_W: float = 150.0
const NAME_H: float = 30.0


## 위아래 검은 띠. cover = 0 (걷힘) ~ 1 (다 덮음)
static func draw_bars(canvas: CanvasItem, view: Vector2, cover: float = 1.0) -> void:
	var h: float = BAR_H * clampf(cover, 0.0, 1.0)
	if h <= 0.0:
		return
	canvas.draw_rect(Rect2(0, 0, view.x, h), Color.BLACK)
	canvas.draw_rect(Rect2(0, view.y - h, view.x, h), Color.BLACK)


## 위 자막 (가운데)
static func draw_caption(canvas: CanvasItem, view: Vector2, text: String, y: float = BAR_H + 34.0) -> void:
	if text == "":
		return
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	canvas.draw_string_outline(font, Vector2((view.x - w) / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0, 0, 0, 0.8))
	canvas.draw_string(font, Vector2((view.x - w) / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.9, 1.0))


## 대사 한 줄: who ("" = 해설, 이름표 · 초상 없음) · face (Portraits 표정 id) · 보일 글자 수.
## 글 칸 네모를 돌려줌 (끝 = [다음] 버튼 자리, 초상에 가리지 않는 쪽)
## 읽는 글의 색 (고대비면 흰색 · 검정)
static func ink(who: String, bright: bool) -> Color:
	if GameTheme.contrast():
		return Color.BLACK if bright else Color.WHITE
	if bright:
		return CozyTheme.INK if who != "" else CozyTheme.INK2
	return MoonTheme.INK if who != "" else MoonTheme.INK2


static func draw_say(canvas: CanvasItem, view: Vector2, who: String, face: String, text: String, shown: float) -> Rect2:
	var font: Font = ThemeDB.fallback_font
	var box := Rect2(Vector2(BOX_MARGIN, view.y - BOX_BOTTOM - BOX_H), Vector2(view.x - BOX_MARGIN * 2.0, BOX_H))
	draw_panel(canvas, box)
	var text_rect := Rect2(box.position + Vector2(28, 0), Vector2(box.size.x - 56, box.size.y))
	if FACELESS.has(who):
		canvas.draw_string(GameTheme.pixel(20), box.position + Vector2(28, 32), String(NAMES[who]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CozyTheme.WOOD if CozyTheme.above_ground() else GameTheme.GOLD)
		text_rect = Rect2(box.position + Vector2(28, 26), Vector2(box.size.x - 56, box.size.y - 26))
	elif who != "":
		var left: bool = Portraits.on_left(who)  # 세바스 · 그 밖은 왼쪽 · 미라벨 오른쪽
		var pr: Rect2 = draw_portrait(canvas, view, box, left, Portraits.texture(face), who)
		draw_name_plate(canvas, Vector2(pr.get_center().x, box.end.y - NAME_H * 0.5), String(NAMES.get(who, who)))
		if left:
			text_rect = Rect2(Vector2(pr.end.x + 20.0, box.position.y), Vector2(box.end.x - 28.0 - pr.end.x - 20.0, box.size.y))
		else:
			text_rect = Rect2(Vector2(box.position.x + 28.0, box.position.y), Vector2(pr.position.x - 20.0 - box.position.x - 28.0, box.size.y))
	canvas.draw_multiline_string(font, text_rect.position + Vector2(0, 40), text.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, text_rect.size.x, GameTheme.read_size(18), -1, ink(who, CozyTheme.above_ground()))
	return text_rect


## 아래 넓은 상자의 자리
static func box_rect(view: Vector2) -> Rect2:
	return Rect2(Vector2(BOX_MARGIN, view.y - BOX_BOTTOM - BOX_H), Vector2(view.x - BOX_MARGIN * 2.0, BOX_H))


## 초상 없이 상자 폭을 다 쓰는 대사 (식탁: 두 얼굴은 상자 위에 따로 섬). 이름은 상자 안 위, 글은 그 아래. 상자를 돌려줌
static func draw_wide_say(canvas: CanvasItem, view: Vector2, who: String, text: String, shown: float) -> Rect2:
	var box: Rect2 = box_rect(view)
	canvas.draw_style_box(MoonTheme.talk(), box)
	if who != "":
		canvas.draw_string(GameTheme.pixel(20), box.position + Vector2(28, 32), String(NAMES.get(who, who)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, GameTheme.GOLD)
	canvas.draw_multiline_string(ThemeDB.fallback_font, box.position + Vector2(28, 62 if who != "" else 44), text.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 56.0, GameTheme.read_size(18), -1, ink(who, false))
	return box


## 대사 상자 (자두색 바탕 · 달빛 은색 테두리 · 안쪽 가는 줄). 낮 영지의 땅 위에서는 밝은 종이 (C-217)
static func draw_panel(canvas: CanvasItem, box: Rect2) -> void:
	if CozyTheme.above_ground():
		canvas.draw_style_box(CozyTheme.window(), box)
		return
	canvas.draw_style_box(MoonTheme.talk(), box)


## 초상: 상자 위로 서서 아래가 상자에 살짝 겹침. 그린 네모를 돌려줌 (그림이 없으면 도형)
static func draw_portrait(canvas: CanvasItem, view: Vector2, box: Rect2, left: bool, tex: Texture2D, who: String = "") -> Rect2:
	var ph: float = minf(PORTRAIT_H, view.y * 0.56)
	var pw: float = ph * 0.82
	if tex != null:
		pw = ph * float(tex.get_width()) / float(tex.get_height())
	var px: float = box.position.x + 12.0 if left else box.end.x - pw - 12.0
	var rect := Rect2(Vector2(px, box.end.y - PORTRAIT_SINK - ph), Vector2(pw, ph))
	if tex != null:
		canvas.draw_texture_rect(tex, rect, false)
	else:  # 그림이 없으면 도형 (머리 · 몸)
		var body: Color = Color(0.35, 0.08, 0.14) if who == "mirabel" else Color(0.16, 0.14, 0.2)
		canvas.draw_rect(Rect2(rect.position + Vector2(pw * 0.15, ph * 0.38), Vector2(pw * 0.7, ph * 0.6)), body)
		canvas.draw_circle(rect.position + Vector2(pw * 0.5, ph * 0.24), pw * 0.24, Color(0.85, 0.82, 0.78))
	return rect


## 이름표: 가운데 · 피 빨강 테두리 · 양옆 작은 장식
static func draw_name_plate(canvas: CanvasItem, center: Vector2, name: String) -> void:
	var font: Font = ThemeDB.fallback_font
	var r := Rect2(center - Vector2(NAME_W, NAME_H) * 0.5, Vector2(NAME_W, NAME_H))
	if CozyTheme.above_ground():
		canvas.draw_style_box(CozyTheme.tile(CozyTheme.PINK, CozyTheme.WOOD), r)
		var width: float = font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		canvas.draw_string(font, Vector2(center.x - width * 0.5, center.y + 6.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, CozyTheme.INK)
		return
	canvas.draw_rect(r, MoonTheme.BUTTON_ON)
	canvas.draw_rect(r, MoonTheme.BLOOD, false, 2.0)
	canvas.draw_rect(Rect2(Vector2(r.position.x - 6.0, center.y - 5.0), Vector2(6, 10)), MoonTheme.BLOOD)
	canvas.draw_rect(Rect2(Vector2(r.end.x, center.y - 5.0), Vector2(6, 10)), MoonTheme.BLOOD)
	var w: float = font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	canvas.draw_string(font, Vector2(center.x - w * 0.5, center.y + 6.0), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, MoonTheme.SILVER_HI)
