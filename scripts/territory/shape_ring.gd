class_name ShapeRing
extends RefCounted
## 그림의 모양대로 두른 테두리 (screens.md 「철거와 고른 것 표시」): 네모 대신 건물 · 나무 · 폐허의 윤곽을 따라 2도트.
## 속이 빈 그림이라, 뒤가 비치는 나무 밑에 깔아도 색이 물들지 않음. 웹으로 치면 drop-shadow로 만든 outline.

## 고른 것 · 치울 곳으로 표시한 것 · 지금 가리키거나 끌어서 고른 것
const PICKED := Color("ffd257")
const MARKED := Color("ffc24a")
const AIMED := Color("fff6d8")
const NONE := Color(0, 0, 0, 0)
const DOTS: int = 2
const SOLID: int = 229  # 이보다 비치는 도트 (그림자)는 모양으로 안 침
const AROUND: Array[Vector2i] = [Vector2i(0, 2), Vector2i(4, 2), Vector2i(2, 0), Vector2i(2, 4), Vector2i(1, 1), Vector2i(3, 1), Vector2i(1, 3), Vector2i(3, 3)]

static var _rings: Dictionary = {}


## 테두리 그림 (원래 그림보다 사방 2도트 큼, 한 번 만들어 기억)
static func of(tex: Texture2D) -> Texture2D:
	if not _rings.has(tex):
		_rings[tex] = _make(tex)
	return _rings[tex]


## 그림 rect 둘레에 그림. 그 그림보다 먼저 부름
static func draw(ci: CanvasItem, tex: Texture2D, rect: Rect2, color: Color, dot: float) -> void:
	if tex != null and color.a > 0.0:
		ci.draw_texture_rect(of(tex), rect.grow(DOTS * dot), false, color)


static func _make(tex: Texture2D) -> Texture2D:
	var src: Image = tex.get_image().duplicate()
	if src.is_compressed():
		src.decompress()
	src.clear_mipmaps()
	src.convert(Image.FORMAT_RGBA8)
	var bytes: PackedByteArray = src.get_data()
	for i in range(3, bytes.size(), 4):
		bytes[i] = 255 if bytes[i] > SOLID else 0
	var size: Vector2i = src.get_size()
	var mask := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, bytes)
	var white := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	white.fill(Color.WHITE)
	var out := Image.create_empty(size.x + DOTS * 2, size.y + DOTS * 2, false, Image.FORMAT_RGBA8)
	var all := Rect2i(Vector2i.ZERO, size)
	for to: Vector2i in AROUND:
		out.blit_rect_mask(white, mask, all, to)
	white.fill(NONE)
	out.blit_rect_mask(white, mask, all, Vector2i(DOTS, DOTS))
	return ImageTexture.create_from_image(out)
