class_name DialogBox
## 연출 대화창 그리기 (C-154 · C-155 지도 연출 · C-167 전투 앞 연출이 같이 씀, 모양이 어긋나지 않게).
## 위아래 검은 띠 · 위 자막 · 아래 가운데 이름표 + 대사 (글자 한 자씩) · 말하는 사람 큰 초상 (미라벨 오른쪽 · 그 밖은 왼쪽, 그림이 없으면 도형).
## 웹으로 치면 캔버스에 그리는 공용 함수 모음 (노드가 아님): 그리는 쪽 Control의 _draw()에서 부름.

const BAR_H: float = 56.0
const NAMES: Dictionary = {"sebas": "세바스", "mirabel": "미라벨", "bram": "브람"}
## 대화창 초상 일러스트 높이 · 대화창이 초상 반대쪽으로 비켜 서는 거리 (C-155)
const PORTRAIT_H: float = 330.0
const BOX_SHIFT: float = 150.0


## 위아래 검은 띠. cover = 0 (걷힘) ~ 1 (다 덮음)
static func draw_bars(canvas: CanvasItem, view: Vector2, cover: float = 1.0) -> void:
	var h: float = BAR_H * clampf(cover, 0.0, 1.0)
	if h <= 0.0:
		return
	canvas.draw_rect(Rect2(0, 0, view.x, h), Color.BLACK)
	canvas.draw_rect(Rect2(0, view.y - h, view.x, h), Color.BLACK)


## 위 자막 (가운데)
static func draw_caption(canvas: CanvasItem, view: Vector2, text: String) -> void:
	if text == "":
		return
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	canvas.draw_string(font, Vector2((view.x - w) / 2.0, BAR_H + 34.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.85, 0.9, 1.0))


## 대사 한 줄: who ("" = 해설, 이름표 · 초상 없음) · face (Portraits 표정 id) · 보일 글자 수. 대화창 네모를 돌려줌 ([다음] 버튼 자리)
static func draw_say(canvas: CanvasItem, view: Vector2, who: String, face: String, text: String, shown: float) -> Rect2:
	var font: Font = ThemeDB.fallback_font
	var left: bool = Portraits.on_left(who)  # 세바스 · 그 밖은 왼쪽 · 미라벨 오른쪽 (C-155)
	var shift: float = 0.0
	if who != "":
		shift = BOX_SHIFT if left else -BOX_SHIFT
		var tex: Texture2D = Portraits.texture(face)
		if tex != null:  # 가슴 위 일러스트 (바탕 투명), 아래 검은 띠 위에 섬
			var ph: float = PORTRAIT_H
			var pw: float = ph * float(tex.get_width()) / float(tex.get_height())
			var px: float = 10.0 if left else view.x - pw - 10.0
			canvas.draw_texture_rect(tex, Rect2(Vector2(px, view.y - BAR_H - ph), Vector2(pw, ph)), false)
		else:  # 그림이 없으면 도형
			var portrait := Rect2(Vector2(40.0 if left else view.x - 220.0, view.y - BAR_H - 300.0), Vector2(180, 300))
			var body: Color = Color(0.35, 0.08, 0.14) if not left else Color(0.12, 0.12, 0.16)
			canvas.draw_rect(Rect2(portrait.position + Vector2(20, 110), Vector2(140, 190)), body)
			canvas.draw_circle(portrait.position + Vector2(90, 70), 52.0, Color(0.85, 0.82, 0.78))
	var box := Rect2(Vector2(view.x * 0.5 - 300.0 + shift, view.y - BAR_H - 150.0), Vector2(600, 130))
	canvas.draw_rect(box, Color(0.06, 0.05, 0.08, 0.95))
	canvas.draw_rect(box, Color(1.0, 0.82, 0.3), false, 1.0)
	var text_top: float = 30.0
	if who != "":
		canvas.draw_string(font, box.position + Vector2(16, 28), String(NAMES.get(who, who)), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 0.82, 0.3))
		text_top = 58.0
	var color: Color = Color(0.95, 0.93, 0.9) if who != "" else Color(0.82, 0.86, 0.95)
	canvas.draw_multiline_string(font, box.position + Vector2(16, text_top), text.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, box.size.x - 32.0, 16, -1, color)
	return box
