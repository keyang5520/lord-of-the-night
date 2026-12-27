class_name ToolCursor
extends RefCounted
## 영지 도구의 마우스 모양 (C-308): 건축 = 망치, 철거 = 곡괭이, 도로 = 삽, 못 하는 곳 = 금지 표시.
## 그림은 assets/icons의 것에 어두운 테두리를 둘러 씀. 안 쓰는 기본 모양 셋의 자리에 넣어, 지도 밖에서는 보통 화살표

const HAMMER: Control.CursorShape = Control.CURSOR_HELP
const PICK: Control.CursorShape = Control.CURSOR_VSPLIT
const SHOVEL: Control.CursorShape = Control.CURSOR_HSPLIT
const NO: Control.CursorShape = Control.CURSOR_FORBIDDEN
## [모양, 그림, 좌우 뒤집기, 누르는 점 (그림 안 0~1)]
const LOOKS: Array[Array] = [[HAMMER, "hammer", true, Vector2(0.3, 0.3)], [PICK, "pick", true, Vector2(0.2, 0.2)], [SHOVEL, "shovel", false, Vector2(0.18, 0.82)]]
const SIZE: int = 34

static var _ready: bool = false


## 한 번만: 모양 셋을 등록
static func setup() -> void:
	if _ready or DisplayServer.get_name() == "headless":
		return
	_ready = true
	for look: Array in LOOKS:
		var tex: Texture2D = load("res://assets/icons/%s.svg" % look[1]) as Texture2D
		if tex != null:
			Input.set_custom_mouse_cursor(ImageTexture.create_from_image(picture(tex.get_image(), look[2])), int(look[0]) as Input.CursorShape, (look[3] as Vector2) * SIZE)


## 흰 선 그림 → 크림색 선 + 어두운 테두리 (밝은 땅 · 어두운 숲 어디서나 보이게)
static func picture(src: Image, flip: bool) -> Image:
	src = src.duplicate() as Image
	if src.is_compressed():
		src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	if flip:
		src.flip_x()
	src.resize(SIZE - 4, SIZE - 4, Image.INTERPOLATE_BILINEAR)
	var out: Image = Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for y in SIZE:
		for x in SIZE:
			var near: float = 0.0
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					near = maxf(near, _alpha(src, x - 2 + dx, y - 2 + dy))
			var line: float = _alpha(src, x - 2, y - 2)
			out.set_pixel(x, y, Color(Color("3a2418").lerp(Color("fff1cf"), line), maxf(near, line)))
	return out


static func _alpha(img: Image, x: int, y: int) -> float:
	return img.get_pixel(x, y).a if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height() else 0.0
