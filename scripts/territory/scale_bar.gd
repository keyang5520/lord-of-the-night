class_name ScaleBar
extends Control
## 통치 저울 막대 (C-157, screens.md 영지 화면): 가운데 0에서 양쪽으로 참. 왼쪽 ☠ 빨강 (공포) · 오른쪽 ♥ 초록 (자애).
## 값만 받아 그림 (규칙은 TerritoryLogic.rule_scale · SecretLogic).

const FEAR_COLOR: Color = Color(0.85, 0.25, 0.25)
const KIND_COLOR: Color = Color(0.35, 0.8, 0.4)
const BACK_COLOR: Color = Color(1, 1, 1, 0.12)
## 단계 경계 눈금 (−80 · −50 · −20 · 20 · 50 · 80)
const TICKS: Array[int] = [-80, -50, -20, 20, 50, 80]

## −100 ~ +100
var value: int = 0:
	set(v):
		value = clampi(v, -100, 100)
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(96, 8)
	mouse_filter = Control.MOUSE_FILTER_PASS


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var mid: float = w * 0.5
	draw_rect(Rect2(0, 0, w, h), BACK_COLOR)
	var fill: float = mid * absf(value) / 100.0
	if value < 0:
		draw_rect(Rect2(mid - fill, 0, fill, h), FEAR_COLOR)
	elif value > 0:
		draw_rect(Rect2(mid, 0, fill, h), KIND_COLOR)
	for t: int in TICKS:
		var x: float = mid + mid * t / 100.0
		draw_line(Vector2(x, 0), Vector2(x, h), Color(1, 1, 1, 0.3), 1.0)
	draw_line(Vector2(mid, -1), Vector2(mid, h + 1), Color.WHITE, 1.0)
