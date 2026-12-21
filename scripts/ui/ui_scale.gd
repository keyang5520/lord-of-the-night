class_name UiScale
extends RefCounted
## 큰 창에서 영지 UI가 너무 커지지 않게 (C-182).
## 지금 창은 기본 1152×648을 창 크기만큼 그대로 키움 (canvas_items): 1440 화면이면 글자 14px가 30px.
## 영지 화면에 있는 동안만 Window.content_scale_factor를 줄여, 화면 배율이 「세로 1000px마다 1배」를 넘지 않게 함.
## (웹으로 치면 브라우저 확대 배율을 낮춰 같은 화면에 더 많이 보이게 하는 것.) 1152×648 창 · 테스트에서는 1배 그대로.

## 이 세로 크기(px)마다 화면 배율 1배 (글자 14px → 1440 화면에서 약 19px)
const HEIGHT_PER_SCALE: float = 1000.0
const WIDTH_PER_SCALE: float = 1600.0
## 끄기 (전후 비교 캡처용)
static var disabled: bool = false


## 지금 창 크기에서 쓸 배율 (0.5 ~ 1)
static func factor_for(win_size: Vector2) -> float:
	if disabled or win_size.x <= 0.0 or win_size.y <= 0.0:
		return 1.0
	var base_scale: float = minf(win_size.x / 1152.0, win_size.y / 648.0)  # canvas_items가 그냥 키우는 배율
	var want: float = maxf(1.0, minf(win_size.x / WIDTH_PER_SCALE, win_size.y / HEIGHT_PER_SCALE))
	return clampf(want / base_scale, 0.5, 1.0)


static func apply(win: Window) -> void:
	var f: float = factor_for(Vector2(win.size))
	if not is_equal_approx(win.content_scale_factor, f):
		win.content_scale_factor = f


static func reset(win: Window) -> void:
	if win != null and not is_equal_approx(win.content_scale_factor, 1.0):
		win.content_scale_factor = 1.0
