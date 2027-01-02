## 작은 마을 여덟의 핀 창 그림 (C-322 ⑥ · ⑦): 있는 도트로 밤 한 장면. 로직 없음
class_name SmallVillageView
extends Control

const SIZE := Vector2(268, 140)
const GROUND: float = 116.0
## 고를 것이 많을 때의 낮은 그림: 하늘을 잘라 단추 자리를 냄
const LOW: float = 92.0
## 장면마다 [그림, 가로, 앞뒤 (아래로 몇 점), 뒤집기]. b: 건물 · o: 자연물 · v: 마을 그림
const SCENES: Dictionary = {
	"kiln": [["o:tree", 30, 0], ["o:tree2", 238, 0], ["b:brick_kiln", 128, 6], ["b:hovel", 196, 2], ["o:torch_0", 74, 10]],
	"mill": [["o:tree", 26, 0], ["b:mill", 122, 6], ["b:hovel", 212, 4], ["o:signpost", 58, 12]],
	"graves": [["o:tree2", 30, 0], ["v:name_graves", 126, 4], ["b:hovel", 208, -2], ["v:grave", 62, 12], ["v:grave", 186, 14], ["v:candle_stand", 84, 16], ["o:tree", 252, 0]],
	"mine": [["o:rock", 40, 6], ["b:mine", 128, 4], ["v:mine_cart", 206, 12], ["o:rock", 244, 2]],
	"inn": [["o:tree", 28, 0], ["b:tavern", 130, 4], ["o:signpost", 210, 10], ["o:tree2", 246, 0]],
	"tavern": [["b:hovel", 48, 0], ["b:tavern", 148, 4], ["o:torch_0", 90, 10], ["o:torch_0", 222, 10]],
	"well": [["o:tree2", 38, 0], ["o:tree", 226, 0], ["b:well", 134, 8], ["o:rock", 180, 12]],
	"trapper": [["o:tree", 34, 0], ["b:hunting_lodge", 132, 4], ["o:rock", 206, 12], ["o:tree2", 240, 0]],
}

var scene: String = ""


func _init(low: bool = false) -> void:
	custom_minimum_size = Vector2(SIZE.x, LOW) if low else SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	clip_contents = true


static func tex_of(key: String) -> Texture2D:
	var file: String = key.substr(2)
	match key[0]:
		"b":
			return PixelArt.td_building(file)
		"o":
			return PixelArt.td_object(file)
	return VillageView.art(file)


func _draw() -> void:
	var cut: float = SIZE.y - custom_minimum_size.y
	draw_set_transform(Vector2(0, -cut))
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color("1c1a3a"))
	for i in 14:  # 별
		draw_rect(Rect2((i * 71) % 262, (i * 37) % 46, 2, 2), Color(1, 0.96, 0.85, 0.35 + 0.1 * (i % 4)))
	for part: Rect2 in [Rect2(224, 12, 8, 16), Rect2(220, 16, 16, 8), Rect2(222, 14, 12, 12)]:  # 달
		draw_rect(part, Color("fff0c8"))
	draw_rect(Rect2(0, GROUND - 14, SIZE.x, SIZE.y), Color("2c3a48"))
	draw_rect(Rect2(0, GROUND, SIZE.x, SIZE.y), Color("38483c"))
	var list: Array = (SCENES.get(scene, []) as Array).duplicate()
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	for it: Array in list:
		var tex: Texture2D = tex_of(String(it[0]))
		if tex == null:
			continue
		var s: Vector2 = tex.get_size()
		var spot := Rect2(Vector2(roundf(it[1] - s.x / 2.0), GROUND + it[2] - s.y), s)
		draw_texture_rect(tex, spot, false, Color(0.72, 0.72, 0.92))
		var light: Texture2D = NightLights.light_of(tex) if String(it[0]).begins_with("b:") else null
		if light != null:  # 밤이라 창에 불빛
			draw_texture_rect(light, spot, false)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ONE, custom_minimum_size - Vector2(2, 2)), Color("c98c4a"), false, 2.0)
