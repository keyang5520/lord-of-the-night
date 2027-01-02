class_name BodyHole
extends RefCounted
## 건물 · 나무 뒤에 선 사람 둘레만 앞 그림을 뚫어 보임 (screens.md 「건물 · 나무 뒤의 사람」).
## 웹으로 치면 앞 그림에 거는 mask. 땅과 건물이 GridView 한 노드에서 그려지므로, 뚫릴 그림만 paint()로 그려 바닥 줄을 표로 달고
## body_hole.gdshader가 그 그림에서만 지움. 사람이 걸을 때는 구멍 자리 (셰이더 값)만 바뀌고 지도는 다시 안 그림.

const SHADER: Shader = preload("res://scripts/territory/body_hole.gdshader")
const MARK: float = 1024.0
const MOST: int = 48
## 줄을 1/4칸까지 적음 · 지도 위쪽 밖 (갈림길)도 0보다 크게
const ROW_STEPS: float = 4.0
const ROW_UP: float = 32.0
## 구멍 가운데 = 발에서 위로 (도트)
const CENTER_UP: float = 12.0


static func material() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	return mat


static func row_code(y: float) -> float:
	return maxf((y + ROW_UP) * ROW_STEPS, 0.0)


## 뚫릴 수 있는 그림 하나. row = 바닥 아래 끝의 칸 y (음수 = 안 뚫음)
static func paint(ci: CanvasItem, tex: Texture2D, rect: Rect2, tint: Color, row: float) -> void:
	if row < 0.0:
		ci.draw_texture_rect(tex, rect, false, tint)
		return
	var size: Vector2 = tex.get_size()
	ci.draw_texture_rect_region(tex, rect, Rect2(Vector2((MARK + 2.0 * roundf(row_code(row))) * size.x, 0.0), size), tint, false, false)


## holes: [{foot 발 (지도 화면 px), row 사람의 칸 y, open 0 ~ 1}] · dot = 도트 하나의 화면 크기
static func show(mat: ShaderMaterial, holes: Array[Dictionary], dot: float) -> void:
	var list: PackedVector4Array = []
	for h: Dictionary in holes:
		if list.size() < MOST:
			var foot: Vector2 = h.foot
			list.append(Vector4(foot.x, foot.y - CENTER_UP * dot, row_code(h.row), h.open))
	mat.set_shader_parameter("hole_count", list.size())
	mat.set_shader_parameter("dot_px", dot)
	if not list.is_empty():
		list.resize(MOST)
		mat.set_shader_parameter("holes", list)
