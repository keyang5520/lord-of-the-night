class_name GateLampArt
extends Control
## 붉은달 성문 등 (C-260): 7일에 남작이 들고 온 등 · 11일 장부의 문장 · 1막 끝의 빼앗은 등 · 잿불 마을 문에 건 등. 그림과 움직임은 StoryArt.gate_lamp.
## look: "gold" 켜짐 (긁힌 자국) · "crest" 긁힌 자국 아래로 붉은 달이 비침 · "out" 불이 꺼지고 달이 드러남 · "red" 우리 문에 건 붉은 불

const DOT: float = 2.0

var look: String = "gold"
## 1막 끝 화면의 큰 등 (208×244칸)
var big: bool = false
## 창 안에 놓을 때의 어두운 바탕
var framed: bool = true
var _t: float = 0.0


func _init(p_look: String = "gold", p_big: bool = false, p_framed: bool = true) -> void:
	look = p_look
	big = p_big
	framed = p_framed
	custom_minimum_size = Vector2(416, 488) if big else Vector2(220, 236)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var cell: Vector2 = Vector2(208, 244) if big else StoryArt.LAMP_SIZE
	if framed:
		draw_rect(Rect2(Vector2.ZERO, size), Color("171321"))
	draw_set_transform(((size - cell * DOT) / 2.0).round(), 0.0, Vector2(DOT, DOT))
	var mid: Vector2 = cell * Vector2(0.5, 0.52)
	var reach: float = cell.y * (0.5 if framed else 0.95)
	if look in ["gold", "crest"] or (look == "out" and _t < 1.1):
		StoryArt.glow(self, mid, reach, StoryArt.GOLD, 0.5)
	elif look == "red" and _t > 0.95:
		StoryArt.glow(self, mid, reach * (1.0 + 0.02 * sin(_t * 6.0)), StoryArt.EMBER, clampf(_t - 0.95, 0.0, 0.6))
	StoryArt.gate_lamp(self, "lampbig" if big else "lamp", Vector2.ZERO, look, _t)
	if look == "out" and _t > 1.6:  # 드러난 달의 옅은 빛
		StoryArt.glow(self, cell * Vector2(0.5, 0.86), cell.x * 0.3, StoryArt.EMBER, clampf((_t - 1.6) / 1.5, 0.0, 0.45) * (0.85 + 0.15 * sin(_t * 2.0)))
	draw_set_transform(Vector2.ZERO)
