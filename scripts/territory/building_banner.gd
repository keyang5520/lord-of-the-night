class_name BuildingBanner
extends Control
## 건물 창 맨 위의 그림 머리 (screens.md 「건물 창」): 하늘 · 언덕 · 풀밭 위에 선 그 건물의 지금 단계 모습.
## 이름 간판 · 상태 · ✕는 BuildingPanel이 위에 얹음. 웹으로 치면 카드 맨 위의 배너 그림.

const HEIGHT: float = 122.0
const TALL: float = 176.0
const PLANK := Color("8a5530")
const PLANK_EDGE := Color("38201f")
const SIGN_INK := Color("fff3d2")
const SIGN_INK2 := Color("ecc88a")
const SKY: Array[Color] = [Color("8fcbe0"), Color("a5d7e4"), Color("bfe3e6"), Color("dcefe0")]
const GROUND_H: float = 36.0

var _tex: Texture2D
static var _used: Dictionary = {}


func setup(tex: Texture2D, tall: bool) -> void:
	_tex = tex
	custom_minimum_size.y = TALL if tall else HEIGHT
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func art() -> Texture2D:
	return _tex


## 그림에서 비어 있지 않은 자리 (한 번 재어 기억)
static func used_rect(tex: Texture2D) -> Rect2:
	if not _used.has(tex):
		var img: Image = tex.get_image()
		_used[tex] = Rect2(img.get_used_rect()) if img != null else Rect2(Vector2.ZERO, tex.get_size())
	return _used[tex]


## 2도트 눈금에 맞춘 네모
func _dots(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(roundf(x / 2.0) * 2.0, roundf(y / 2.0) * 2.0, w, h), color)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 8.0:
		return
	var ground: float = h - GROUND_H
	for i in SKY.size():
		_dots(0, ground * i / SKY.size(), w, ground / SKY.size() + 2.0, SKY[i])
	for cloud: Vector3 in [Vector3(w * 0.62, 26, 1.0), Vector3(w * 0.30, 74, 0.8)]:
		_dots(cloud.x, cloud.y, 44 * cloud.z, 8, Color("f7fbef"))
		_dots(cloud.x + 8, cloud.y - 6, 22 * cloud.z, 6, Color("f7fbef"))
	for x in range(0, int(w), 2):
		var far: float = ground - 16 - sin(x * 0.021 + 1.0) * 11 - sin(x * 0.05) * 4
		_dots(x, far, 2, ground - far, Color("7fb98a"))
		var near: float = ground - 7 - sin(x * 0.033 + 3.5) * 6
		_dots(x, near, 2, ground - near, Color("5f9f66"))
	_dots(0, ground, w, h - ground, Color("6bb257"))
	_dots(0, ground, w, 4, Color("8cca5c"))
	for i in 40:
		_dots((i * 97) % int(w), ground + 8 + (i * 53) % 32, 2, 4, Color("4f9a4c") if i % 3 != 0 else Color("b6dd72"))
	if _tex != null:
		_draw_building(w, h)
	for edge: Rect2 in [Rect2(0, 0, w, 2), Rect2(0, h - 2, w, 2), Rect2(0, 0, 2, h), Rect2(w - 2, 0, 2, h)]:
		draw_rect(edge, PLANK_EDGE)


## 도트가 안 깨지게 2배나 1배로만. 1배로도 넘치는 키 큰 건물은 위쪽이 보이고 아래가 잘림
func _draw_building(w: float, h: float) -> void:
	var use: Rect2 = used_rect(_tex)
	var times: float = 2.0 if use.size.y * 2.0 <= h - 4.0 and use.size.x * 2.0 <= w * 0.62 else 1.0
	var box: Vector2 = use.size * times
	var at := Vector2(roundf((w * 0.66 - box.x / 2.0) / 2.0) * 2.0, h - 10.0 - box.y)
	at.x = minf(at.x, w - box.x - 12.0)
	at.y = maxf(at.y, 6.0)
	draw_set_transform(Vector2(at.x + box.x * 0.55, h - 12.0), 0.0, Vector2(1.0, 0.16))
	draw_circle(Vector2.ZERO, box.x * 0.56, Color(0.10, 0.22, 0.25, 0.35))
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(_tex, Rect2(at, box), use)
