class_name ScaleBar
extends Control
## 공포 막대 (C-157, screens.md 영지 화면): 가운데 0에서 양쪽으로 참. 오른쪽 ☠ 빨강 (공포 +) · 왼쪽 ♥ 초록 (자애 −).
## 값만 받아 그림 (규칙은 TerritoryLogic.rule_scale · SecretLogic).

const FEAR_COLOR: Color = Color(0.85, 0.25, 0.25)
const KIND_COLOR: Color = Color(0.35, 0.8, 0.4)

## 바탕 · 눈금 색 (밝은 영지 화면에서는 갈색으로)
var back: Color = Color(1, 1, 1, 0.12)
var line: Color = Color.WHITE
## 단계 표 (rules.scale_stages): 경계마다 눈금
var stages: Array[Dictionary] = []

## 안쪽 값 −100 (공포) ~ +100 (자애). 그릴 때만 뒤집음 (FearText)
var value: int = 0:
	set(v):
		value = clampi(v, -100, 100)
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(96, 8)
	mouse_filter = Control.MOUSE_FILTER_PASS


func show_town(t: TerritoryLogic) -> void:
	stages = t.rules.scale_stages
	value = t.rule_scale


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var mid: float = w * 0.5
	draw_rect(Rect2(0, 0, w, h), back)
	var right: int = FearText.shown(value)
	var fill: float = mid * absf(right) / 100.0
	if right > 0:
		draw_rect(Rect2(mid, 0, fill, h), FEAR_COLOR)
	elif right < 0:
		draw_rect(Rect2(mid - fill, 0, fill, h), KIND_COLOR)
	for i in range(1, stages.size()):
		var x: float = roundf(mid + mid * FearText.shown(int(stages[i].min)) / 100.0)
		draw_line(Vector2(x, 0), Vector2(x, h), Color(line, line.a * 0.3), 1.0)
	draw_line(Vector2(mid, -1), Vector2(mid, h + 1), line, 1.0)
