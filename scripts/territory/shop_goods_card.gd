class_name ShopGoodsCard
extends Control
## 상점 선반의 한 칸 (merchant.md 5장): 큰 그림 · 이름 · 값표 · 수 · 딱지 (장날 · 희귀 · 찾는 물건) · 품절 도장. 글과 값은 화면 (ShopScreen)이 정해 주고 여기서는 그리기만.
## 웹으로 치면 상품 목록의 상품 카드 컴포넌트.

## 한 번 누름 = 고르기 · 두 번 누름 = 바로 사기 (팔기)
signal picked
signal used

## 아래 이름 · 값표 자리 높이
const FOOT: float = 60.0

## {name, icon, price, old, blood, poor, thirsty (피가 모자람), sold_out, off, count, count_color, mark, mark_color, note}. 빈 사전 = 빈 칸
var info: Dictionary = {}
## 빈 칸에 놓는 것: 칠판에 적은 줄 · 소품 그림 (통 · 상자)
var board: PackedStringArray = []
var prop: Texture2D = null
var look: ShopLook
var selected: bool = false
var _hover: bool = false
## 물건이 떠오른 높이 (고를 때 · 살 때 톡 튐)
var _lift: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(_hovering.bind(true))
	mouse_exited.connect(_hovering.bind(false))


func _hovering(on: bool) -> void:
	_hover = on
	queue_redraw()


func show_goods(next: Dictionary, next_look: ShopLook, is_selected: bool) -> void:
	info = next
	look = next_look
	mouse_filter = Control.MOUSE_FILTER_IGNORE if info.is_empty() else Control.MOUSE_FILTER_PASS  # 휠은 선반이 받음
	mouse_default_cursor_shape = Control.CURSOR_ARROW if info.is_empty() else Control.CURSOR_POINTING_HAND
	if is_selected and not selected:
		hop(7.0)
	selected = is_selected
	queue_redraw()


## 물건이 톡 튀어 오름
func hop(height: float) -> void:
	if not is_inside_tree():
		return
	var tween := create_tween()
	tween.tween_method(_raise, 0.0, height, 0.08).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_method(_raise, height, 0.0, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)


func _raise(value: float) -> void:
	_lift = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if click.double_click:
		used.emit()
	else:
		picked.emit()


## 물건 그림이 놓이는 네모 (이 칸 안의 자리): 16칸 그림이 또렷하게 떨어지는 배수, 그림 아랫줄이 선반에 닿게
func icon_box() -> Rect2:
	var room: Vector2 = Vector2(size.x - 20.0, size.y - FOOT - 28.0)
	var side: float = clampf(floorf(minf(room.x, room.y) / 16.0), 2.0, 7.0) * 16.0
	var gap: float = ShopLook.empty_rows(info.icon) * side / 16.0 if not info.is_empty() else 0.0
	return Rect2(Vector2(roundf((size.x - 4.0 - side) * 0.5), size.y - FOOT - side + gap - 3.0), Vector2(side, side))


func _draw() -> void:
	if look == null:
		return
	var w: float = size.x
	var top: float = size.y - FOOT
	var on: bool = selected and not info.is_empty()
	var wall: Color = look.back.lerp(look.lit, 0.75) if on else (look.back.lerp(look.lit, 0.3) if _hover else look.back)
	draw_rect(Rect2(0, 0, w, top), wall)
	draw_rect(Rect2(0, 0, w, 7), look.shade)
	draw_rect(Rect2(0, 7, 4, top - 7), wall.lerp(look.shade, 0.55))
	draw_rect(Rect2(w - 4, 0, 4, size.y), look.frame)  # 칸막이
	draw_rect(Rect2(0, top, w - 4, FOOT), look.plank)
	draw_rect(Rect2(0, top, w - 4, 3), look.plank_hi)
	draw_rect(Rect2(0, size.y - 4, w - 4, 4), look.frame)
	if info.is_empty():
		_draw_empty(w, top)
		return
	var off: bool = bool(info.get("sold_out", false)) or bool(info.get("off", false))
	var box: Rect2 = icon_box()
	draw_rect(Rect2(box.position.x + box.size.x * 0.12, top - 5, box.size.x * 0.76, 5), Color(look.shade.darkened(0.25), 0.7))  # 바닥 그림자
	var rim := Color(ShopLook.GOLD if bool(info.get("special", false)) else ShopLook.CREAM, 0.0 if off else 1.0)
	ShopLook.rimmed(self, info.icon, Rect2(box.position - Vector2(0, _lift), box.size), rim, Color(1, 1, 1, 0.38) if off else Color.WHITE)
	_draw_marks(w)
	_draw_foot(w, top, off)
	if bool(info.get("sold_out", false)):
		_draw_stamp(Vector2((w - 4) * 0.5, top * 0.55))
	if on:
		draw_rect(Rect2(1.5, 1.5, w - 7, size.y - 5), ShopLook.EDGE, false, 5.0)
		draw_rect(Rect2(2, 2, w - 8, size.y - 6), ShopLook.GOLD, false, 3.0)


## 빈 칸: 줄에 매단 칠판 (언제 새 물건이 오나) 또는 빈 통 · 상자
func _draw_empty(w: float, top: float) -> void:
	if not board.is_empty():
		var font: Font = ThemeDB.fallback_font
		var words: float = 0.0
		for line in board:
			words = maxf(words, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x)
		var box_size := Vector2(minf(words + 24.0, w - 16.0), board.size() * 20.0 + 16.0)
		var r := Rect2(Vector2(roundf((w - 4.0 - box_size.x) * 0.5), maxf(roundf((top - box_size.y) * 0.55), 14.0)), box_size)
		for x: float in [r.position.x + 12.0, r.end.x - 14.0]:
			draw_rect(Rect2(x, 0, 2, r.position.y), look.frame)
		draw_rect(r.grow(5.0), ShopLook.EDGE)
		draw_rect(r.grow(3.0), Color("b0744c"))
		draw_rect(r, Color("2c4038") if look.bright else Color("1c1428"))
		for i in board.size():
			draw_string(font, Vector2(r.position.x, r.position.y + 22.0 + i * 20.0), board[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, ShopLook.CREAM if i != 1 else ShopLook.GOLD)
	elif prop != null:
		var side: float = clampf(floorf(minf(w - 20.0, top - 30.0) / 16.0), 2.0, 5.0) * 16.0
		var at := Vector2(roundf((w - 4.0 - side) * 0.5), top - side + ShopLook.empty_rows(prop) * side / 16.0)
		draw_texture_rect(prop, Rect2(at, Vector2(side, side)), false, Color(1, 1, 1, 0.55) if look.bright else Color(0.55, 0.45, 0.8, 0.7))


## 왼쪽 위 딱지 · 오른쪽 위 수
func _draw_marks(w: float) -> void:
	var font: Font = ThemeDB.fallback_font
	var count: String = String(info.get("count", ""))
	var count_w: float = 0.0
	if count != "":
		count_w = font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 12.0
		var at := Vector2(w - 10.0 - count_w, 8)
		draw_rect(Rect2(at, Vector2(count_w, 20)), info.get("count_color", Color(ShopLook.EDGE, 0.78)))
		draw_string(font, at + Vector2(6, 15), count, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
	if String(info.get("mark", "")) != "":
		ShopLook.ribbon(self, Vector2(6, 8), String(info.mark), info.mark_color, w - 22.0 - count_w)


## 선반 판 위: 이름 · 값표
func _draw_foot(w: float, top: float, off: bool) -> void:
	var font: Font = ThemeDB.fallback_font
	var inner: float = w - 12.0
	var px: int = 15 if font.get_string_size(String(info.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x <= inner else 13
	draw_string(font, Vector2(4, top + 19), ShopLook.fit(font, String(info.name), inner, px), HORIZONTAL_ALIGNMENT_CENTER, inner, px, Color(look.plank_ink, 0.6) if off else look.plank_ink)
	var note: String = String(info.get("note", ""))  # 값 대신 한마디 (10개부터)
	var parts: Array[Array] = []  # [그림, 글, 글꼴, 크기, 색]
	var big: Font = GameTheme.pixel(24)
	if note != "":
		parts.append([null, note, font, 13, look.tag_ink])
	else:
		if int(info.get("old", 0)) > 0:
			parts.append([null, str(int(info.old)), font, 13, Color(look.tag_ink, 0.6)])
		parts.append([PixelArt.icon("gold"), str(int(info.price)), big, 24, look.tag_bad if bool(info.get("poor", false)) else look.tag_ink])
		if int(info.get("blood", 0)) > 0:
			parts.append([PixelArt.icon("blood"), str(int(info.blood)), big, 24, look.tag_bad if bool(info.get("thirsty", false)) else look.tag_ink])
	var width: float = 20.0
	for p: Array in parts:
		width += (18.0 if p[0] != null else 0.0) + (p[2] as Font).get_string_size(String(p[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(p[3])).x + 6.0
	var r := Rect2(roundf((w - 4.0 - width) * 0.5), top + 26.0, width, 28.0)
	_draw_tag(r, off)
	var x: float = r.position.x + 15.0
	for i in parts.size():
		var p: Array = parts[i]
		if p[0] != null:
			draw_texture_rect(p[0] as Texture2D, Rect2(x, r.position.y + 6, 16, 16), false, Color(1, 1, 1, 0.5) if off else Color.WHITE)
			x += 18.0
		var f: Font = p[2]
		var fs: int = p[3]
		var tw: float = f.get_string_size(String(p[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var base: float = r.position.y + (23.0 if fs == 24 else 19.0)
		draw_string(f, Vector2(x, base), String(p[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(p[4], 0.55) if off else p[4])
		if i == 0 and parts.size() > 1 and int(info.get("old", 0)) > 0:  # 깎이기 전 값에 줄
			draw_line(Vector2(x - 1, base - 5), Vector2(x + tw + 1, base - 5), look.tag_bad, 2.0)
		x += tw + 6.0


## 값표: 왼쪽이 뾰족하고 구멍이 뚫린 종이
func _draw_tag(r: Rect2, off: bool) -> void:
	var shape := func(grow: float) -> PackedVector2Array:
		var g: Rect2 = r.grow(grow)
		return PackedVector2Array([Vector2(g.position.x, g.get_center().y), Vector2(g.position.x + 9, g.position.y), Vector2(g.end.x, g.position.y), g.end, Vector2(g.position.x + 9, g.end.y)])
	draw_colored_polygon(shape.call(2.0), look.tag_edge)
	draw_colored_polygon(shape.call(0.0), look.tag.lerp(look.plank, 0.35) if off else look.tag)
	draw_rect(Rect2(r.position.x + 7, r.get_center().y - 2, 4, 4), look.tag_edge)


## 「품절」 도장 (비스듬히)
func _draw_stamp(at: Vector2) -> void:
	var font: Font = GameTheme.pixel(24)
	draw_set_transform(at, -0.18)
	draw_rect(Rect2(-38, -20, 76, 38), Color(ShopLook.CREAM, 0.95))
	draw_rect(Rect2(-35, -17, 70, 32), ShopLook.RED, false, 3.0)
	draw_string(font, Vector2(-38, 8), "품절", HORIZONTAL_ALIGNMENT_CENTER, 76, 24, ShopLook.RED)
	draw_set_transform(Vector2.ZERO)
