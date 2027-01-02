class_name NightLights
extends RefCounted
## 밤 창 불빛 (2026-12-22 새 그림 느낌): 해가 지면 건물 창 · 등불 · 불만 밝게 남고, 건물 앞 땅이 노랗게 밝아짐.
## 불빛 그림 = assets/pixel/td/lights/<건물>.png (건물 그림에서 빛나는 색만 남긴 것, tools/building_art/buildings.gd가 같이 만듦. 없으면 안 그림).
## 영지 지도는 하늘빛을 지도 전체에 곱하므로 (modulate), 불빛은 그 색을 나눠서 원래 밝기로 그림.

const GLOW := Color("ffb13b")
const LIGHT_DIR: String = "res://assets/pixel/td/lights/%s.png"

static var _lights: Dictionary = {}
static var _pool: ImageTexture


## 하늘빛 → 불빛 세기 0~1 (한낮 0 · 해 질 녘부터 켜짐 · 밤 1)
static func amount(sky: Color) -> float:
	return smoothstep(0.2, 0.5, 1.0 - sky.get_luminance())


## 건물 그림의 불빛 그림 (없으면 null)
static func light_of(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if not _lights.has(tex):
		var path: String = LIGHT_DIR % tex.resource_path.get_file().get_basename()
		_lights[tex] = load(path) if ResourceLoader.exists(path) else null
	return _lights[tex]


## 건물 하나의 불빛: 건물 그림 바로 뒤에 부름 (앞 건물이 뒤 건물 불빛을 가리게). row = 그 건물의 바닥 줄 (사람 둘레를 같이 뚫음, BodyHole)
static func draw(ci: CanvasItem, tex: Texture2D, rect: Rect2, alpha: float = 1.0, row: float = -1.0) -> void:
	var k: float = amount(ci.modulate) * alpha
	var light: Texture2D = light_of(tex) if k > 0.01 else null
	if light == null:
		return
	var sky: Color = ci.modulate
	var undo := Color(1.0 / maxf(sky.r, 0.05), 1.0 / maxf(sky.g, 0.05), 1.0 / maxf(sky.b, 0.05))
	var pool_h: float = rect.size.x * 0.34
	ci.draw_texture_rect(_pool_texture(), Rect2(rect.position.x - rect.size.x * 0.12, rect.end.y - 1.0, rect.size.x * 1.24, pool_h), false,
		Color(GLOW.r * undo.r, GLOW.g * undo.g, GLOW.b * undo.b, 0.42 * k))
	BodyHole.paint(ci, light, rect, Color(undo.r, undo.g, undo.b, k), row)


## 숨죽인 집의 꺼진 창문 (RaidEve): 건물 그림의 노란 창을 어둡게 덮음. 낮에도 꺼진 티가 남
static func snuff(ci: CanvasItem, tex: Texture2D, rect: Rect2, alpha: float = 1.0, row: float = -1.0) -> void:
	var light: Texture2D = light_of(tex)
	if light != null:
		BodyHole.paint(ci, light, rect, Color(0.2, 0.17, 0.3, alpha), row)


## 하늘빛이 눈에 띄게 바뀌었으면 지도를 다시 그림 (불빛 세기가 따라가게)
static func follow(grid: CanvasItem) -> void:
	var k: float = snappedf(amount(grid.modulate), 0.05)
	if float(grid.get_meta("night_light", 0.0)) != k:
		grid.set_meta("night_light", k)
		grid.queue_redraw()


## 집 앞 땅의 빛 웅덩이: 아래 반쪽 타원, 4단 계단 (도트 느낌)
static func _pool_texture() -> ImageTexture:
	if _pool == null:
		var img := Image.create(80, 22, false, Image.FORMAT_RGBA8)
		for y in 22:
			for x in 80:
				var dx: float = (x + 0.5 - 40.0) / 40.0
				var dy: float = (y + 0.5) / 22.0
				var v: float = 1.0 - (dx * dx + dy * dy)
				img.set_pixel(x, y, Color(1, 1, 1, ceilf(v * 4.0) / 4.0 if v > 0.0 else 0.0))
		_pool = ImageTexture.create_from_image(img)
	return _pool
