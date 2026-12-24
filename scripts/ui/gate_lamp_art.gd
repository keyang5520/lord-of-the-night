class_name GateLampArt
extends Control
## 성문 등 그림 (C-260, 최종 그림은 C-261이 넣음): 7일에 남작이 들고 온 등 · 엔딩의 빼앗은 등 · 잿불 마을 문에 건 등.
## look: "gold" 켜짐 (긁힌 자국) · "crest" 긁힌 자국을 가까이서 (붉은 달이 비침) · "out" 불이 꺼짐 (붉은 달이 드러남) · "red" 우리 문에 건 붉은 불

var look: String = "gold"


func _init(p_look: String = "gold") -> void:
	look = p_look
	custom_minimum_size = Vector2(220, 200)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if is_visible_in_tree() and look == "red":  # 남작의 불은 흔들리지 않고, 우리 불은 살아 있음
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size / 2.0 + Vector2(0, 8)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.05, 0.1))
	var flame: Color = {"gold": Color(1.0, 0.8, 0.35), "crest": Color(1.0, 0.8, 0.35), "red": Color(0.95, 0.22, 0.25)}.get(look, Color(0, 0, 0, 0))
	if flame.a > 0.0:
		for i in 6:
			draw_circle(c, 96.0 - i * 13.0, Color(flame, 0.07))
	var iron := Color(0.28, 0.25, 0.32)
	draw_arc(c + Vector2(0, -70), 13.0, PI, TAU, 16, iron, 5.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-36, -48), c + Vector2(-14, -70), c + Vector2(14, -70), c + Vector2(36, -48)]), iron)
	draw_rect(Rect2(c + Vector2(-30, -48), Vector2(60, 84)), Color(flame, 0.32) if flame.a > 0.0 else Color(0.13, 0.11, 0.17))
	for x: float in [-30.0, 26.0]:
		draw_rect(Rect2(c + Vector2(x, -48), Vector2(4, 84)), iron)
	draw_rect(Rect2(c + Vector2(-38, 36), Vector2(76, 14)), iron)
	if flame.a > 0.0:
		var sway: float = sin(Time.get_ticks_msec() / 260.0) * 3.0 if look == "red" else 0.0
		draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 26), c + Vector2(-11, 8), c + Vector2(sway, -26), c + Vector2(11, 8), c + Vector2(9, 26)]), flame)
		draw_circle(c + Vector2(0, 14), 6.0, Color(1, 1, 1, 0.75))
	if look != "gold":  # 붉은 달: 긁힌 자리 아래
		var moon := Color(0.78, 0.1, 0.16, 0.55 if look == "crest" else 1.0)
		var at: Vector2 = c + Vector2(0, 43)
		draw_circle(at, 13.0, Color(0.16, 0.13, 0.19))
		draw_circle(at, 10.0, moon)
		draw_circle(at + Vector2(4, -3), 8.0, Color(0.16, 0.13, 0.19))
	if look != "red":
		for i in 5:
			draw_line(c + Vector2(-16 + i * 6, 34), c + Vector2(-8 + i * 6, 52), Color(0.72, 0.7, 0.76, 0.85), 2.0)
