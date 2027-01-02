class_name StorageCell
extends Button
## 창고 선반의 한 칸: 쌓인 만큼 늘어나는 물건 더미 · 이름 · 「가진 수 / 상한」이 적힌 막대 · 딱지 (가득 · 곧 가득) · 오늘 늘고 준 수.
## 상점 선반 칸 (ShopGoodsCard)과 같은 나무 색 (ShopLook). 웹으로 치면 재고 카드 컴포넌트

const FOOT: float = 50.0
const BAR_H: float = 18.0

## "" = 빈 칸
var res: String = ""
var _title: String = ""
var _picture: Texture2D
var _have: int = 0
var _cap: int = 1
var _today: int = 0
## 왼쪽 위 딱지 [글, 색] (없으면 빈 배열)
var _mark: Array = []
var _look: ShopLook = ShopLook.of("buy", false, true)


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	toggle_mode = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_filter = Control.MOUSE_FILTER_PASS  # 휠은 선반이 받음


func show_goods(id: String, have: int, cap: int, today: int, mark: Array) -> void:
	res = id
	name = "Cell_" + id
	_title = Goods.title(id)
	_picture = DayKit.goods(id)
	_have = have
	_cap = maxi(cap, 1)
	_today = today
	_mark = mark
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var top: float = size.y - FOOT
	var on: bool = button_pressed and res != ""
	var back: Color = _look.back.lerp(_look.lit, 0.75) if on else (_look.back.lerp(_look.lit, 0.3) if is_hovered() and res != "" else _look.back)
	draw_rect(Rect2(0, 0, w, top), back)
	draw_rect(Rect2(0, 0, w, 7), _look.shade)
	draw_rect(Rect2(0, 7, 4, top - 7), back.lerp(_look.shade, 0.55))
	draw_rect(Rect2(w - 4, 0, 4, size.y), _look.frame)
	draw_rect(Rect2(0, top, w - 4, FOOT), _look.plank)
	draw_rect(Rect2(0, top, w - 4, 3), _look.plank_hi)
	draw_rect(Rect2(0, size.y - 4, w - 4, 4), _look.frame)
	if res == "":
		return
	_draw_pile(w, top)
	_draw_marks(w)
	_draw_foot(w, top)
	if on:
		draw_rect(Rect2(1.5, 1.5, w - 7, size.y - 5), ShopLook.EDGE, false, 5.0)
		draw_rect(Rect2(2, 2, w - 8, size.y - 6), ShopLook.GOLD, false, 3.0)


## 물건 더미: 조금 = 하나 · 셋 중 하나를 넘으면 둘 · 셋 중 둘을 넘으면 셋
func _draw_pile(w: float, top: float) -> void:
	var side: float = 64.0
	var ratio: float = float(_have) / _cap
	var order: Array = [0] if ratio < 0.34 else ([1, 0] if ratio < 0.67 else [0, 2, 1])
	var drop: float = ShopLook.empty_rows(_picture) * side / 16.0
	var step: float = 28.0
	var wide: float = side + step * (order.size() - 1)
	var left: float = roundf((w - 4.0 - wide) * 0.5)
	draw_rect(Rect2(left + 4, top - 5, wide - 8, 5), Color(_look.shade.darkened(0.25), 0.7))
	for i: int in order:
		var at := Vector2(left + step * i, top - side + drop - 3.0)
		ShopLook.rimmed(self, _picture, Rect2(at, Vector2(side, side)), Color(ShopLook.CREAM, 1.0 if _have > 0 else 0.0), Color.WHITE if _have > 0 else Color(1, 1, 1, 0.3))


func _draw_marks(w: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var words: String = "" if _today == 0 else ("+%d" if _today > 0 else "−%d") % absi(_today)
	var wide: float = 0.0
	if words != "":  # 오늘 늘고 준 수
		wide = font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0
		var at := Vector2(w - 10.0 - wide, 9)
		draw_rect(Rect2(at, Vector2(wide, 20)), Color("2c5a3c") if _today > 0 else Color("7a2a3a"))
		draw_string(font, at + Vector2(6, 15), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	if not _mark.is_empty():
		ShopLook.ribbon(self, Vector2(6, 9), String(_mark[0]), _mark[1], w - 22.0 - wide)


func _draw_foot(w: float, top: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var inner: float = w - 12.0
	draw_string(font, Vector2(4, top + 19), ShopLook.fit(font, _title, inner, 15), HORIZONTAL_ALIGNMENT_CENTER, inner, 15, _look.plank_ink if _have > 0 else Color(_look.plank_ink, 0.6))
	var bar := Rect2(8, top + 26, w - 20, BAR_H)
	var ratio: float = clampf(float(_have) / _cap, 0.0, 1.0)
	draw_rect(bar.grow(2), ShopLook.EDGE)
	draw_rect(bar, Color("4a2c22"))
	var fill: Color = ShopLook.RED if ratio >= 1.0 else (Color("d07a22") if ratio >= StorageWindow.NEAR_FULL else Color("4f8f4a"))
	draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * ratio), BAR_H)), fill)
	draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * ratio), 3)), fill.lightened(0.3))
	var words: String = "%d / %d" % [_have, _cap]
	var at := Vector2(bar.position.x, bar.position.y + 14)
	draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 13, 4, ShopLook.EDGE)
	draw_string(font, at, words, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 13, Color.WHITE)
