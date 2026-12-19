class_name CellarView
extends Control
## 지하실 지도 (C-154, territory.md 「지하실 지도」): 영주 집 아래 16 × 10칸 탑뷰. 영지 지도 (GridView)와 같은 공식 (MapGrid) ·
## 휠 확대 · 오른쪽 / 가운데 끌기 이동. 짓기 없음 · 영지민 없음. 놓인 것: 계단 (영지로) · 감옥 · 연구대 + 세바스 · 무너진 벽 (넓히면 서가 · 작업대).
## 웹에 빗대면: 영지 지도와 같은 페이지 안에서 바꿔 끼우는 다른 「뷰 컴포넌트」 (상태는 같은 스토어 = TerritoryLogic).
## 그림은 도형 (프로토타입). 연출 (MapCutscene)이 쓰는 배우 · 소품 칸도 여기서 그림.

## 누른 시설: "stairs" · "jail" · "desk" · "wall"
signal object_pressed(id: String)

const W: int = 16
const H: int = 10
const ZOOMS: Array[float] = [32.0, 48.0, 64.0]
## 시설 자리 (칸 사각형, 고정). wall = 무너진 벽 (옆방과 막힌 칸) · shelf · bench = 2레벨 가구
const SPOTS: Dictionary = {
	"stairs": Rect2i(1, 1, 2, 2), "jail": Rect2i(1, 5, 3, 4), "desk": Rect2i(5, 3, 3, 2),
	"wall": Rect2i(10, 4, 1, 2), "shelf": Rect2i(11, 1, 4, 1), "bench": Rect2i(12, 5, 2, 2),
}
## 세바스 자리 (연구대 앞)
const SEBAS_CELL: Vector2 = Vector2(6.5, 5.6)
## 가운데 방과 옆방 사이 벽 줄 (x)
const SPLIT_X: int = 10
const TORCHES: Array[int] = [4, 8, 13]

var research: ResearchLogic
var castle: CastleLogic
var zoom_px: float = 48.0
var origin: Vector2 = Vector2.ZERO
## 고른 시설 (노란 외곽선이 남음, 예: 감옥 창이 열린 동안)
var selected: String = ""
var _hover: String = ""
var _drag_button: int = 0
var _fitted: bool = false
## 연출 (MapCutscene)용: 연구대를 그리나 (연출 전엔 빈 자리) · 연구대 세바스를 그리나 · 화면 톤 · 배우 · 소품
var show_desk: bool = true
var show_sebas: bool = true
var tone: Color = Color(0, 0, 0, 0)
## 배우: id → {cell: Vector2, carry: bool}. sebas · mirabel
var actors: Dictionary = {}
## 소품: "coffin" → 칸 (관 몸통) · lid_t (뚜껑이 책상으로 0 → 1)
var props: Dictionary = {}
## 처음 나타난 가구 반짝임 (초)
var _glow: Dictionary = {}


func setup(p_research: ResearchLogic, p_castle: CastleLogic) -> void:
	research = p_research
	castle = p_castle
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and size.x > 0 and not _fitted:
		_fitted = true
		center()


## 지도 가운데가 화면 가운데에
func center() -> void:
	origin = size / 2.0 - Vector2(W, H) * zoom_px / 2.0
	queue_redraw()


## 칸 → 화면 (영지 GridView와 같은 이름)
func cell_to_screen(cell: Vector2) -> Vector2:
	return origin + MapGrid.to_screen(cell, zoom_px)


func screen_to_cell(pos: Vector2) -> Vector2i:
	return MapGrid.to_cell(pos - origin, zoom_px)


func cell_size() -> float:
	return zoom_px


## 그 칸 · 자리에 있는 시설 (없으면 "")
func spot_at(cell: Vector2i) -> String:
	for id: String in ["stairs", "jail", "desk", "wall"]:
		if not _spot_on(id):
			continue
		if (SPOTS[id] as Rect2i).has_point(cell):
			return id
	if show_desk and show_sebas and Rect2(SEBAS_CELL - Vector2(0.5, 0.8), Vector2(1, 1.2)).has_point(Vector2(cell) + Vector2(0.5, 0.5)):
		return "desk"  # 세바스를 눌러도 연구 창
	return ""


## 시설이 지금 지도에 있나 (연구대는 연출 뒤 · 무너진 벽은 2레벨 전)
func _spot_on(id: String) -> bool:
	match id:
		"desk":
			return show_desk
		"wall":
			return research == null or research.level < 2
	return true


## 배지 자리 (화면): 시설 위 가운데
func badge_rect(id: String) -> Rect2:
	var r: Rect2i = SPOTS[id]
	var top: Vector2 = cell_to_screen(Vector2(r.position.x + r.size.x / 2.0, r.position.y))
	var text: String = badge_text(id)
	var w: float = ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 14.0
	return Rect2(top + Vector2(-w / 2.0, -26), Vector2(w, 20))


func badge_text(id: String) -> String:
	match id:
		"jail":
			return "지하 감옥 %d/%d" % [castle.prisoners.size(), castle.prison_cells()] if castle != null else "지하 감옥"
		"desk":
			if research == null or research.current == "":
				return "연구 · 쉼"
			return "연구 · %s %dh" % [ResearchLogic.data(research.current).display_name, research.hours_left()]
	return ""


## 새로 놓인 가구를 잠깐 반짝임 (연출 「먼지 · 횃불」 대신)
func glow(id: String) -> void:
	_glow[id] = 1.5


func _process(delta: float) -> void:
	if not visible:
		return
	for k: String in _glow.keys():
		_glow[k] = float(_glow[k]) - delta
		if float(_glow[k]) <= 0.0:
			_glow.erase(k)
	queue_redraw()  # 세바스 움직임 · 진행 막대 · 횃불 흔들림


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _drag_button != 0:
			origin += motion.relative
			queue_redraw()
		_hover = _press_target(motion.position)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hover != "" else Control.CURSOR_ARROW
		return
	var click := event as InputEventMouseButton
	if click == null:
		return
	if click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_step(1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -1, click.position)
		accept_event()
		return
	if click.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		_drag_button = click.button_index if click.pressed else 0
		accept_event()
		return
	if click.button_index == MOUSE_BUTTON_LEFT and click.pressed:
		var id: String = _press_target(click.position)
		if id != "":
			object_pressed.emit(id)
		accept_event()


## 누른 자리의 시설: 배지를 눌러도 그 시설
func _press_target(pos: Vector2) -> String:
	for id: String in ["jail", "desk"]:
		if _spot_on(id) and badge_rect(id).has_point(pos):
			return id
	return spot_at(screen_to_cell(pos))


func zoom_step(dir: int, at: Vector2) -> void:
	var i: int = clampi(ZOOMS.find(zoom_px) + dir, 0, ZOOMS.size() - 1)
	var cell: Vector2 = (at - origin) / zoom_px
	zoom_px = ZOOMS[i]
	origin = at - cell * zoom_px
	queue_redraw()


# ── 그리기 (도형) ─────────────────────────────────────

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.04))
	var opened: bool = research != null and research.level >= 2
	for y in H:
		for x in W:
			var rect := Rect2(cell_to_screen(Vector2(x, y)), Vector2(zoom_px, zoom_px))
			if _is_wall(x, y):
				_wall(rect)
			elif x > SPLIT_X and not opened:
				draw_rect(rect, Color(0.05, 0.04, 0.06))  # 무너진 벽 너머 (아직 못 들어감)
			else:
				var shade: float = 0.9 + 0.1 * float((x * 7 + y * 3) % 4) / 3.0
				draw_rect(rect, Color(0.2, 0.19, 0.22) * shade)
				draw_rect(rect, Color(0.13, 0.12, 0.15), false, 1.0)
	for tx: int in TORCHES:
		if tx > SPLIT_X and not opened:
			continue
		var at: Vector2 = cell_to_screen(Vector2(tx + 0.5, 0.75))
		var flick: float = 0.85 + 0.15 * sin(Time.get_ticks_msec() / 120.0 + tx)
		draw_circle(at, zoom_px * 0.55, Color(1.0, 0.6, 0.2, 0.08 * flick))
		draw_circle(at, zoom_px * 0.12, Color(1.0, 0.7, 0.3) * flick)
	_stairs()
	_jail()
	if not opened:
		_rubble()
	else:
		_shelf()
		_bench()
	if show_desk:
		_desk(1.0)
	elif props.has("lid_t"):
		_desk(float(props.lid_t))
	if props.has("coffin"):
		_coffin(props.coffin as Vector2, props.has("lid_t"))
	if show_desk and show_sebas:
		_sebas_at_desk()
	for id: String in actors:
		var a: Dictionary = actors[id]
		_actor(id, a.cell as Vector2, bool(a.get("carry", false)))
	for id: String in ["stairs", "jail", "desk", "wall"]:
		if not _spot_on(id):
			continue
		var r: Rect2 = Rect2(cell_to_screen(Vector2((SPOTS[id] as Rect2i).position)), Vector2((SPOTS[id] as Rect2i).size) * zoom_px)
		if id == selected:
			draw_rect(r.grow(2), Color(1.0, 0.85, 0.2), false, 3.0)
		elif id == _hover:
			draw_rect(r.grow(1), Color(1, 1, 1, 0.5), false, 2.0)
		if _glow.has(id):
			draw_rect(r.grow(3), Color(1.0, 0.8, 0.4, clampf(float(_glow[id]), 0.0, 1.0)), false, 4.0)
	for id: String in ["jail", "desk"]:
		if _spot_on(id) and actors.is_empty():
			_badge(id)
	if tone.a > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), tone)


## 벽 칸: 가장자리 + 가운데 방 / 옆방 사이 줄 (무너진 벽 자리는 빼고: 돌무더기 · 치우면 바닥)
func _is_wall(x: int, y: int) -> bool:
	if x == 0 or y == 0 or x == W - 1 or y == H - 1:
		return true
	return x == SPLIT_X and not (SPOTS.wall as Rect2i).has_point(Vector2i(x, y))


func _wall(rect: Rect2) -> void:
	draw_rect(rect, Color(0.3, 0.29, 0.33))
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y * 0.7), Vector2(rect.size.x, rect.size.y * 0.3)), Color(0.4, 0.38, 0.43))  # 앞면 (3/4 시점)
	draw_rect(rect, Color(0.18, 0.17, 0.2), false, 1.0)


func _rect(id: String) -> Rect2:
	var r: Rect2i = SPOTS[id]
	return Rect2(cell_to_screen(Vector2(r.position)), Vector2(r.size) * zoom_px)


func _stairs() -> void:
	var r: Rect2 = _rect("stairs")
	for i in 5:
		var h: float = r.size.y / 5.0
		draw_rect(Rect2(r.position + Vector2(0, h * i), Vector2(r.size.x, h - 2)), Color(0.42, 0.4, 0.45).darkened(i * 0.12))
	_text(r.get_center() + Vector2(0, 5), "계단", 12, Color(0.9, 0.88, 0.95))


func _jail() -> void:
	var r: Rect2 = _rect("jail")
	draw_rect(r, Color(0.12, 0.1, 0.12))
	var n: int = castle.prisoners.size() if castle != null else 0
	for i in mini(n, 3):  # 갇힌 사람 (도형)
		draw_circle(r.position + Vector2(r.size.x * (0.25 + 0.25 * i), r.size.y * 0.6), zoom_px * 0.22, Color(0.6, 0.55, 0.5))
	var bars: int = 9
	for i in bars + 1:
		var x: float = r.position.x + r.size.x * i / bars
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0.55, 0.55, 0.6), maxf(2.0, zoom_px / 16.0))
	draw_rect(r, Color(0.6, 0.6, 0.66), false, 3.0)
	draw_line(r.position + r.size * Vector2(0.1, 0.15), r.position + r.size * Vector2(0.3, 0.35), Color(0.5, 0.45, 0.4), 2.0)  # 빈 사슬


func _rubble() -> void:
	var r: Rect2 = _rect("wall")
	draw_rect(r, Color(0.22, 0.2, 0.2))
	for i in 6:
		var at: Vector2 = r.position + r.size * Vector2(0.2 + 0.6 * float(i % 2), 0.12 + 0.16 * i)
		draw_circle(at, zoom_px * (0.18 + 0.05 * float(i % 3)), Color(0.45, 0.42, 0.4))
	draw_line(r.position + Vector2(r.size.x * 0.1, 0), r.position + Vector2(r.size.x * 0.9, r.size.y), Color(0.12, 0.1, 0.1), 2.0)


func _shelf() -> void:
	var r: Rect2 = _rect("shelf")
	draw_rect(r, Color(0.36, 0.24, 0.14))
	for i in 10:
		draw_rect(Rect2(r.position + Vector2(r.size.x * (0.04 + 0.095 * i), r.size.y * 0.15), Vector2(r.size.x * 0.06, r.size.y * 0.7)), Color.from_hsv(0.05 * i, 0.5, 0.55))


func _bench() -> void:
	var r: Rect2 = _rect("bench")
	draw_rect(r.grow(-zoom_px * 0.15), Color(0.4, 0.28, 0.17))
	draw_circle(r.get_center() + Vector2(-zoom_px * 0.3, -zoom_px * 0.1), zoom_px * 0.15, Color(0.4, 0.8, 0.6, 0.8))  # 플라스크


## 연구대 = 관 뚜껑 책상. t < 1이면 연출 중 (뚜껑이 다리 위로 올라가는 중)
func _desk(t: float) -> void:
	var r: Rect2 = _rect("desk")
	var rise: float = (1.0 - t) * zoom_px * 0.8
	var c: Vector2 = r.get_center() + Vector2(0, rise)
	var w: float = r.size.x * 0.48
	var h: float = r.size.y * 0.36
	if t >= 1.0:
		for leg: Vector2 in [Vector2(-0.8, 0.9), Vector2(0.8, 0.9)]:  # 다리
			draw_line(c + Vector2(w * leg.x, h * 0.6), c + Vector2(w * leg.x, h * 1.3), Color(0.3, 0.2, 0.12), maxf(2.0, zoom_px / 10.0))
	var lid := PackedVector2Array([c + Vector2(-w, -h * 0.4), c + Vector2(-w * 0.6, -h), c + Vector2(w * 0.6, -h), c + Vector2(w, -h * 0.4),
		c + Vector2(w * 0.8, h), c + Vector2(-w * 0.8, h)])  # 관 뚜껑 (여섯모)
	draw_colored_polygon(lid, Color(0.3, 0.12, 0.14))
	lid.append(lid[0])
	draw_polyline(lid, Color(0.6, 0.45, 0.2), 2.0)
	if t >= 1.0:
		draw_circle(c + Vector2(w * 0.55, -h * 0.4), zoom_px * 0.08, Color(1.0, 0.85, 0.4))  # 촛불
		draw_rect(Rect2(c + Vector2(-w * 0.4, -h * 0.3), Vector2(w * 0.5, h * 0.6)), Color(0.85, 0.8, 0.65))  # 펼친 책


func _coffin(cell: Vector2, open_lid: bool) -> void:
	var c: Vector2 = cell_to_screen(cell)
	var w: float = zoom_px * 0.9
	var h: float = zoom_px * 0.4
	draw_rect(Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h)), Color(0.2, 0.08, 0.1) if open_lid else Color(0.3, 0.12, 0.14))


func _sebas_at_desk() -> void:
	var busy: bool = research != null and research.current != ""
	var bob: float = sin(Time.get_ticks_msec() / (250.0 if busy else 900.0)) * zoom_px * (0.05 if busy else 0.02)
	var at: Vector2 = cell_to_screen(SEBAS_CELL) + Vector2(0, bob)
	_figure(at, Color(0.12, 0.12, 0.16), Color(0.85, 0.82, 0.78))
	if busy:
		var bar := Rect2(at + Vector2(-zoom_px * 0.45, -zoom_px * 1.05), Vector2(zoom_px * 0.9, 6))
		draw_rect(bar, Color(0.1, 0.1, 0.1))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * research.progress(), bar.size.y)), Color(0.4, 0.85, 0.45))
	else:
		_text(at + Vector2(zoom_px * 0.4, -zoom_px * 0.6), "z", 14, Color(0.8, 0.8, 1.0))


## 연출 배우 (세바스 · 미라벨). carry = 천에 싼 관을 멤
func _actor(id: String, cell: Vector2, carry: bool) -> void:
	var at: Vector2 = cell_to_screen(cell)
	if id == "mirabel":
		_figure(at, Color(0.35, 0.08, 0.14), Color(0.95, 0.9, 0.92))
	else:
		_figure(at, Color(0.12, 0.12, 0.16), Color(0.85, 0.82, 0.78))
	if carry:
		draw_rect(Rect2(at + Vector2(-zoom_px * 0.5, -zoom_px * 0.95), Vector2(zoom_px, zoom_px * 0.3)), Color(0.55, 0.52, 0.48))


## 사람 도형: 몸 (네모) + 머리 (동그라미)
func _figure(at: Vector2, body: Color, head: Color) -> void:
	draw_rect(Rect2(at + Vector2(-zoom_px * 0.2, -zoom_px * 0.45), Vector2(zoom_px * 0.4, zoom_px * 0.5)), body)
	draw_circle(at + Vector2(0, -zoom_px * 0.6), zoom_px * 0.16, head)


func _badge(id: String) -> void:
	var r: Rect2 = badge_rect(id)
	draw_rect(r, Color(0.08, 0.07, 0.1, 0.9))
	draw_rect(r, Color(0.8, 0.65, 0.35), false, 1.0)
	_text(r.get_center() + Vector2(0, 5), badge_text(id), 13, Color(1.0, 0.92, 0.75))


func _text(at: Vector2, text: String, font_size: int, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, at - Vector2(w / 2.0, 0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
