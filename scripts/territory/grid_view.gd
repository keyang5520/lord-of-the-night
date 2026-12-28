class_name GridView
extends Control
## 분지 지도 (창 전체 C-006, 네모 칸 3/4 시점 C-008): 땅 → 바닥 표시 → 솟는 것(나무·바위·건물·성)을 아래 줄일수록 나중에.
## 카메라 = 확대(zoom_px: 칸 한 변) + 이동(origin: 칸 (0, 0) 왼쪽 위의 화면 자리).
## 칸 ↔ 화면은 cell_to_screen / screen_to_cell 두 함수만 (MapGrid 공식).
## 가려진 뒤쪽: 커서 아래 바닥 칸이 먼저 골라지고, 그 칸을 덮은 앞 그림은 반투명 (C-008 2장)

## 확대 단계: 16×16 타일의 1 · 2 · 3 · 4배 (C-073, 정수 배율만). 처음 · Home은 영주 가운데 2배 (C-178: 건물 칸 2배라 3배면 화면이 꽉 참)
const ZOOMS: Array[float] = [16.0, 32.0, 48.0, 64.0]
const START_ZOOM: float = 32.0
## 이보다 작게 보면 칸 그림 대신 지도 한 장 그림 (65,536칸을 하나씩 안 그림)
const OVERVIEW_BELOW: float = 12.0
## 땅 색 (멀리 볼 때)
const OVERVIEW_COLORS: Dictionary = {".": Color(0.22, 0.52, 0.26), "F": Color(0.09, 0.3, 0.2), "R": Color(0.46, 0.43, 0.54), "W": Color(0.2, 0.36, 0.7),
	"=": Color(0.6, 0.45, 0.25), "#": Color(0.05, 0.05, 0.08), "L": Color(0.42, 0.42, 0.46), "N": Color(0.04, 0.09, 0.08), "C": Color(0.55, 0.22, 0.62), "P": Color(0.8, 0.55, 1.0), "H": Color(0.5, 0.85, 0.3),
	"M": Color(0.85, 0.3, 0.6), "I": Color(0.35, 0.6, 1.0),
	"V": Color(0.36, 0.16, 0.43), "U": Color(0.5, 0.3, 0.55), "K": Color(0.55, 0.4, 0.3), "D": Color(0.8, 0.78, 0.85), "T": Color(0.45, 0.95, 0.4), "J": Color(0.3, 1.0, 0.35)}
## 보라 늪 색 (C-018, B안 팔레트 안에서 보라만 튀게: #5b2a6e 계열 + 형광 초록)
const SWAMP_WATER := Color(0.42, 0.2, 0.52)
const SWAMP_MUD := Color(0.2, 0.13, 0.18)

## 늪 칸 하나 (지도 칸 그림 단계: 도형). 마녀의 집 칸은 진흙만 (집은 사람 층이 그림)
## 성벽 · 성문 한 칸 (도형, 옛 성벽 지도): 회색 돌 + 줄눈. 성문은 나무 문짝, 해 질 녘엔 문틈이 보라빛 (밤 사냥 출발)
func _wall_tile(gate: bool, rect: Rect2) -> void:
	var s: float = rect.size.x
	if gate:
		draw_rect(rect, Color(0.32, 0.22, 0.14))
		for k in 4:
			var x: float = rect.position.x + s * (0.12 + 0.25 * k)
			draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color(0.2, 0.13, 0.08), maxf(s * 0.05, 1.0))
		draw_rect(Rect2(rect.position + Vector2(0, s * 0.35), Vector2(s, s * 0.1)), Color(0.15, 0.15, 0.17))
		if scene.gate_lit():
			draw_rect(rect.grow(-s * 0.1), Color(0.7, 0.45, 1.0, 0.35 + 0.25 * sin(Time.get_ticks_msec() / 250.0)))
		return
	draw_rect(rect, Color(0.42, 0.42, 0.46))
	var line := Color(0.28, 0.28, 0.32)
	var w: float = maxf(s * 0.05, 1.0)
	draw_line(Vector2(rect.position.x, rect.position.y + s * 0.5), Vector2(rect.end.x, rect.position.y + s * 0.5), line, w)
	draw_line(Vector2(rect.position.x + s * 0.5, rect.position.y), Vector2(rect.position.x + s * 0.5, rect.position.y + s * 0.5), line, w)
	draw_line(Vector2(rect.position.x + s * 0.25, rect.position.y + s * 0.5), Vector2(rect.position.x + s * 0.25, rect.end.y), line, w)
	draw_line(Vector2(rect.position.x + s * 0.75, rect.position.y + s * 0.5), Vector2(rect.position.x + s * 0.75, rect.end.y), line, w)
	draw_rect(rect, Color(0.22, 0.22, 0.25), false, w)

func _swamp_tile(ch: String, cell: Vector2i, rect: Rect2) -> void:
	var shade: float = 0.92 + 0.08 * float((cell.x * 7 + cell.y * 13) % 5) / 4.0
	var mud: Color = SWAMP_MUD * shade
	mud.a = 1.0
	match ch:
		"V":
			var water: Color = SWAMP_WATER * shade
			water.a = 1.0
			draw_rect(rect, water)
			draw_line(rect.position + rect.size * Vector2(0.15, 0.35 + 0.3 * ((cell.x + cell.y) % 2)), rect.position + rect.size * Vector2(0.55, 0.35 + 0.3 * ((cell.x + cell.y) % 2)), Color(0.7, 0.5, 0.85, 0.6), maxf(1.0, rect.size.x / 16.0))
		"K":
			draw_rect(rect, mud)
			var plank := Color(0.45, 0.32, 0.22)
			for i in 3:
				var y: float = rect.position.y + rect.size.y * (0.18 + i * 0.3)
				draw_rect(Rect2(rect.position.x + rect.size.x * 0.08, y, rect.size.x * 0.84, rect.size.y * 0.22), plank)
		"D":
			draw_rect(rect, mud)
			var foot: Vector2 = rect.position + rect.size * Vector2(0.5, 0.95)
			var w: float = maxf(1.5, rect.size.x / 8.0)
			var bone := Color(0.85, 0.83, 0.88)
			draw_line(foot, foot - Vector2(0, rect.size.y * 0.9), bone, w)
			draw_line(foot - Vector2(0, rect.size.y * 0.55), foot + Vector2(rect.size.x * 0.3, -rect.size.y * 0.85), bone, w * 0.7)
			draw_line(foot - Vector2(0, rect.size.y * 0.4), foot + Vector2(-rect.size.x * 0.3, -rect.size.y * 0.7), bone, w * 0.7)
			draw_line(foot + Vector2(rect.size.x * 0.2, -rect.size.y * 0.75), foot + Vector2(rect.size.x * 0.2, -rect.size.y * 0.45), Color(0.4, 0.6, 0.35, 0.8), w * 0.5)  # 이끼 줄
		"T":
			draw_rect(rect, mud)
			for i in 3:
				var at: Vector2 = rect.position + rect.size * Vector2(0.25 + i * 0.25, 0.7 - (i % 2) * 0.2)
				draw_line(at, at + Vector2(0, rect.size.y * 0.15), Color(0.85, 0.85, 0.75), maxf(1.0, rect.size.x / 16.0))
				draw_circle(at, rect.size.x * 0.12, Color(0.6, 0.25, 0.75) if i != 1 else Color(0.45, 0.95, 0.4))
		_:
			draw_rect(rect, mud)
			if (cell.x * 5 + cell.y) % 6 == 0:  # 발자국 같은 얼룩
				draw_circle(rect.position + rect.size * 0.5, rect.size.x * 0.12, Color(0.2, 0.1, 0.22))
## 키보드·가장자리 이동 속도 (픽셀/초)
const PAN_SPEED: float = 700.0
## 분지 밖에 깔 어두운 숲 칸 수 (가장자리 너머)
const OUTSIDE: int = 24
## 가려진 칸을 가리킬 때 앞 그림의 투명도
const SEE_THROUGH: float = 0.35
const HOME_TINTS: Array[Color] = [Color.WHITE, Color(1.0, 0.8, 0.62), Color(0.74, 0.8, 0.95)]  # 집 1 · 2 · 3단계 벽 색 (C-188)
var scene: Node
var zoom_px: float = 32.0
var origin: Vector2 = Vector2.ZERO
## 연출의 화면 흔들림 (C-308, MapCutscene이 넣음). origin은 안 건드림 — 카메라 자리 저장 · _clamp · 사람 자리가 밀리지 않게
var shake: Vector2 = Vector2.ZERO
var _fit_px: float = 32.0
var _fitted: bool = false
## 오른쪽·휠 클릭 드래그 (이동). 5픽셀 안 움직이고 떼면 오른쪽 클릭
var _drag_button: int = 0
var _drag_moved: float = 0.0
## 이번에 그린 솟는 그림: [{rect, key, foot(바닥 칸 Rect2), cell(눌렀을 때 고를 칸, 없으면 (-1,-1)), tex}] — 영지민 가림·솟은 그림 클릭에 씀
var sprites: Array[Dictionary] = []
## 철거 도구가 가리키는 칸 (보이는 나무 그림까지, C-234). 다른 도구면 (-1, -1)
var pick_hover: Vector2i = Vector2i(-1, -1)
var _overview: ImageTexture = null
var _overview_img: Image = null
var _overview_of: TerritoryLogic = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not _fitted and size.x > 0:
		fit_view()
		scene._restore_camera()  # 끝낸 화면 그대로 (C-242)

## 칸 좌표(소수 가능, 모서리 기준) → 지도 Control 안 화면 자리
func cell_to_screen(cell: Vector2) -> Vector2:
	return origin + shake + MapGrid.to_screen(cell, zoom_px)

## 화면 자리 → 칸
func screen_to_cell(pos: Vector2) -> Vector2i:
	return MapGrid.to_cell(pos - origin - shake, zoom_px)

## 칸 한 변 (사람 그림·반경 배율)
func cell_size() -> float:
	return zoom_px

## 건물 위 작은 진행 막대 (지하 연구 · 대장간 제작). 돌려주는 값 = 막대 왼쪽 끝 (동그란 그림 자리)
func _draw_work_bar(top: Rect2, ratio: float) -> Vector2:
	var bar := Rect2(Vector2(top.get_center().x - top.size.x * 0.3, top.position.y - 8.0), Vector2(top.size.x * 0.6, 5.0))
	draw_rect(bar, Color(0.08, 0.08, 0.1, 0.85))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color(0.4, 0.85, 0.45))
	return Vector2(bar.position.x, bar.get_center().y)

const ORDER_ICONS: Dictionary = {"weapon": preload("res://assets/icons/sword.svg"), "tool": preload("res://assets/icons/hammer.svg")}

## 대장간에서 만드는 것 (C-273): 막대 왼쪽 끝의 동그란 그림 (무기 = 칼 · 도구 = 망치). 주문이 둘이면 오른쪽 아래에 「2」
func _draw_order_badge(orders: Array[Dictionary], at: Vector2) -> void:
	var r: float = clampf(cell_size() * 0.75, 13.0, 24.0)
	var c: Vector2 = at - Vector2(r + 3.0, 0)
	draw_circle(c, r, Color(0.08, 0.07, 0.11, 0.95))
	draw_arc(c, r, 0, TAU, 32, Color(0.4, 0.85, 0.45), 2.0, true)
	var side := Vector2(r, r) * 1.3
	draw_texture_rect(ORDER_ICONS["tool" if String(orders[0].id) == "tool" else "weapon"], Rect2(c - side / 2.0, side), false, MoonTheme.SILVER_HI)
	if orders.size() > 1:
		draw_string_outline(ThemeDB.fallback_font, c + Vector2(r * 0.45, r), str(orders.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color.BLACK)
		draw_string(ThemeDB.fallback_font, c + Vector2(r * 0.45, r), str(orders.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)

## 지금 하는 연구 (C-204): 진행 막대 왼쪽 끝의 동그란 그림 (연구 창의 칸과 같은 그림, C-286)
func _draw_research_badge(d: ResearchData, at: Vector2) -> void:
	if d == null:
		return
	var r: float = clampf(cell_size() * 0.75, 13.0, 24.0)
	var c: Vector2 = at - Vector2(r + 3.0, 0)
	draw_circle(c, r, Color(0.08, 0.07, 0.11, 0.95))
	draw_arc(c, r, 0, TAU, 32, Color(0.4, 0.85, 0.45), 2.0, true)
	var tex: Texture2D = PixelArt.research_art(d)
	if tex != null:
		var size: Vector2 = tex.get_size()
		size *= r * 1.35 / maxf(size.x, size.y)
		draw_texture_rect(tex, Rect2(c - size / 2.0, size), false)
		return
	var font: Font = ThemeDB.fallback_font
	var px: int = roundi(r * 1.1)
	var w: float = font.get_string_size(d.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string(font, c + Vector2(-w / 2.0, px * 0.36), d.glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, MoonTheme.SILVER_HI)

## 도트 그림 배율 (그림 16px → 화면 칸)
func art_scale() -> float:
	return zoom_px / MapGrid.ART_CELL

func cell_center(cell: Vector2) -> Vector2:
	return cell_to_screen(cell + Vector2(0.5, 0.5))

## 짓기 그림자 아래 비용 줄 (C-081): 「나무 6 · 돌 2」, 모자란 것만 빨강, 하나라도 모자라면 끝에 「· 예비로 놓기」
func _draw_cost_line(t: TerritoryLogic, data: BuildingData, foot: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font
	var cost: Dictionary = t.build_cost(data.id)
	var parts: Array[Array] = []
	var short: bool = false
	for key: String in cost:
		if int(cost[key]) <= 0:
			continue
		var lack: bool = t.available(key) < int(cost[key])
		short = short or lack
		parts.append(["%s %d" % [TerritoryLogic.resource_name(key), int(cost[key])], Color(1.0, 0.45, 0.4) if lack else Color(0.95, 0.92, 0.8)])
	if parts.is_empty():
		parts.append(["무료", Color(0.95, 0.92, 0.8)])
	if short:
		parts.append(["예비로 놓기", Color(1.0, 0.85, 0.45)])
	var gap: String = " · "
	var width: float = 0.0
	for i in parts.size():
		width += font.get_string_size(String(parts[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		if i > 0:
			width += font.get_string_size(gap, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	var at := Vector2(foot.get_center().x - width / 2.0, foot.end.y + 14.0)
	draw_rect(Rect2(at - Vector2(4, 12), Vector2(width + 8, 16)), Color(0.06, 0.05, 0.08, 0.8))
	for i in parts.size():
		if i > 0:
			draw_string(font, at, gap, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.7, 0.7, 0.7))
			at.x += font.get_string_size(gap, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, at, String(parts[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, parts[i][1])
		at.x += font.get_string_size(String(parts[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x


## 바닥 사각형 (칸 pos부터 cells칸)
func cell_rect(pos: Vector2, cells: Vector2 = Vector2.ONE) -> Rect2:
	return Rect2(cell_to_screen(pos), cells * zoom_px)

## 처음 확대: UI를 줄인 만큼 (C-182) 지도는 화면에서 전과 비슷한 크기가 되게 가장 가까운 단계
func start_zoom() -> float:
	var want: float = START_ZOOM / maxf(0.1, get_window().content_scale_factor)
	var best: float = START_ZOOM
	for z: float in ZOOMS:
		if absf(z - want) < absf(best - want):
			best = z
	return best

## 처음 · Home: 큰 지도면 영주 가운데 3배 (C-073), 작은 지도(옛 20×20)면 전체가 보이게
func fit_view() -> void:
	var m: Vector2 = Vector2(scene._t.map.size())
	_fitted = true
	if m.x > 40 or m.y > 40:
		_fit_px = start_zoom()
		zoom_px = _fit_px
		scene._look_free = false  # 처음엔 영주가 가운데 (C-017)
		set_origin(size / 2.0 - MapGrid.to_screen(scene._lord_draw, zoom_px))
		return
	var avail: Vector2 = size - Vector2(80, 190)
	_fit_px = clampf(floorf(minf(avail.x / m.x, avail.y / m.y)), 8.0, 48.0)
	zoom_px = _fit_px
	origin = (size - m * zoom_px) / 2.0 + Vector2(0, 14)
	queue_redraw()

## 지도 한 장 그림 (한 칸 = 1픽셀, 땅 색) — 멀리 볼 때 (C-010).
## 처음 한 번만 통째로 (약 70ms), 그 뒤엔 바뀐 칸(TerritoryLogic.ground_changes)만 다시 칠함
func overview() -> ImageTexture:
	var t: TerritoryLogic = scene._t
	if _overview == null or _overview_of != t or t.ground_rebuild:
		var m: Vector2i = t.map.size()
		_overview_img = Image.create_empty(m.x, m.y, false, Image.FORMAT_RGB8)
		for y in m.y:
			var row: String = t.map.rows[y]
			for x in m.x:
				var ch: String = row[x]
				if (ch == "F" or ch == "R") and t.base_ground(Vector2i(x, y)) == ".":
					ch = "."
				_overview_img.set_pixel(x, y, OVERVIEW_COLORS.get(ch, Color.BLACK))
		_overview = ImageTexture.create_from_image(_overview_img)
		_overview_of = t
		t.ground_rebuild = false
		t.ground_changes.clear()
	elif not t.ground_changes.is_empty():
		for c in t.ground_changes:
			_overview_img.set_pixelv(c, OVERVIEW_COLORS.get(t.base_ground(c), Color.BLACK))
		t.ground_changes.clear()
		_overview.update(_overview_img)
	return _overview

## 휠: 다음 확대 단계 (마우스 아래 칸이 그 자리에 남게)
func zoom_step(dir: int, at: Vector2) -> void:
	var levels: Array[float] = ZOOMS.duplicate()
	if not levels.has(_fit_px) and scene._t.map.size().x <= 40:
		levels.append(_fit_px)
	levels.sort()
	var i: int = 0
	for k in levels.size():
		if absf(levels[k] - zoom_px) < absf(levels[i] - zoom_px):
			i = k
	set_zoom(levels[clampi(i + dir, 0, levels.size() - 1)], at)

func set_zoom(px: float, at: Vector2) -> void:
	var cell: Vector2 = MapGrid.to_cell_f(at - origin, zoom_px)
	zoom_px = px
	origin = at - MapGrid.to_screen(cell, zoom_px)
	_clamp()

func pan(delta: Vector2) -> void:
	origin += delta
	_clamp()

## 카메라가 영주를 따라갈 때 (다른 데 보기로 치지 않음)
func set_origin(value: Vector2) -> void:
	origin = value
	_clamp()

## 이 칸이 화면 가운데에 오게
func focus_cell(cell: Vector2) -> void:
	scene._look_free = true  # 경고·건물 찾기: 잠깐 그쪽을 봄 (영주가 움직이면 돌아옴, C-017)
	origin = size / 2.0 - MapGrid.to_screen(cell, zoom_px)
	_clamp()

## 지도가 화면 밖으로 다 나가지 않게 (가장자리 120픽셀은 남김)
func _clamp() -> void:
	var m: Vector2 = Vector2(scene._t.map.size()) * zoom_px
	var keep: float = 120.0
	origin.x = clampf(origin.x, keep - m.x, size.x - keep)
	origin.y = clampf(origin.y, keep - m.y, size.y - keep)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		if _drag_button != 0:
			_drag_moved += motion.relative.length()
			if _drag_moved > 5.0:
				scene._look_free = true
				pan(motion.relative)
		var cell: Vector2i = screen_to_cell(motion.position)
		var pick: Vector2i = demolish_pick(motion.position) if scene._mode == TerritoryScene.Mode.DEMOLISH else Vector2i(-1, -1)
		if cell != scene._hover or pick != pick_hover:  # 같은 칸 안에서 움직이면 다시 그릴 필요 없음 (가리키는 나무가 바뀌면 다시)
			scene._hover = cell
			pick_hover = pick
			if scene._mode == TerritoryScene.Mode.MOVE:
				scene._prompt.text = scene._move_prompt(cell)
			tool_look()
			queue_redraw()
		return
	var click := event as InputEventMouseButton
	if click == null:
		return
	if click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_step(1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else -1, click.position)
		accept_event()
		return
	if click.button_index in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
		if click.pressed:
			_drag_button = click.button_index
			_drag_moved = 0.0
		else:
			var was_click: bool = _drag_moved <= 5.0 and click.button_index == MOUSE_BUTTON_RIGHT
			_drag_button = 0
			if was_click:
				scene._on_cell_clicked(screen_to_cell(click.position), MOUSE_BUTTON_RIGHT)
		accept_event()
		return
	# 치울 곳 끌기 (C-153): 누른 칸 → 뗀 칸 사각형. 같은 칸이면 그냥 클릭
	if click.button_index == MOUSE_BUTTON_LEFT and scene._mode == TerritoryScene.Mode.DEMOLISH:
		var spot: Vector2i = screen_to_cell(click.position)
		var aim: Vector2i = demolish_pick(click.position)  # 클릭은 보이는 나무 · 돌 그림도 고름 (C-234). 끌기 사각형은 칸 기준
		if click.pressed:
			scene._box_from = aim
		elif scene._box_from.x >= 0:
			var start: Vector2i = scene._box_from
			scene._box_from = Vector2i(-1, -1)
			if start == aim or start == spot:
				scene._on_cell_clicked(start, MOUSE_BUTTON_LEFT)
			else:
				scene._clear_box(start, spot)
		queue_redraw()
		accept_event()
		return
	# 도로 (C-040): 누른 칸 → 뗀 칸 직선
	if click.button_index == MOUSE_BUTTON_LEFT and scene._mode == TerritoryScene.Mode.ROAD:
		var at: Vector2i = screen_to_cell(click.position)
		if click.pressed:
			scene._box_from = at
		elif scene._box_from.x >= 0:
			var from: Vector2i = scene._box_from
			scene._box_from = Vector2i(-1, -1)
			scene._finish_road(from, at)
		queue_redraw()
		accept_event()
		return
	if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var cell: Vector2i = screen_to_cell(click.position)
		# 보이는 사람이 먼저 (C-276): 건물 앞에서 일하는 사람도. 안내 고리가 가리키는 곳은 건물이 먼저
		var who: String = "" if _guide_points(global_position + click.position) else person_pick(click.position)
		if scene.press_day_scene(cell, who):  # 발자국 끝 · 숨어 살던 사람 (C-309)
			accept_event()
			return
		if who != "":
			scene._select_person(who)
			accept_event()
			return
		# 그다음 커서 아래 바닥 칸: 건물·폐허·성·포탈 칸이면 앞 그림이 덮고 있어도 그 칸 (C-008 2장)
		if scene._mode == TerritoryScene.Mode.SELECT and is_bare(cell):
			# 빈 땅 위의 솟은 그림(지붕·벽, 투명한 곳 빼고)을 누르면 그 건물
			var hit: Vector2i = sprite_cell(click.position)
			if hit.x >= 0:
				cell = hit
		scene._on_cell_clicked(cell, MOUSE_BUTTON_LEFT)
		accept_event()

## 도로 그림 (C-040 · C-083): 한 칸 그림은 RoadArt (카드 그림 · 끄는 동안 그림자와 같음, C-089)
func _draw_roads(t: TerritoryLogic, view: Rect2i) -> void:
	var area: Rect2i = view.grow(1)
	var fill := func(r: Rect2, col: Color) -> void: draw_rect(r, col)
	for key: String in t.roads:
		var c: Vector2i = TerritoryLogic.cell_of(key)
		if not area.has_point(c):
			continue
		var kind: String = t.road_kind(c)
		RoadArt.paint(fill, cell_rect(Vector2(c)), kind, c, func(dir: Vector2i) -> bool: return t.road_kind(c + dir) == kind)

## 끄는 동안 그림자 (C-089): 깔릴 칸 = 고른 도로 반투명 · 못 까는 칸 · 재료 모자란 칸 = 빨강 · 지워질 칸 = 흐린 점선
func _draw_road_preview(t: TerritoryLogic) -> void:
	var cells: Array[Vector2i] = TerritoryLogic.road_line(scene._box_from if scene._box_from.x >= 0 else scene._hover, scene._hover)
	var kind: String = TerritoryTabs.road_kind
	var plan: Dictionary = t.road_preview(cells, kind)
	var ghost := func(r: Rect2, col: Color) -> void: draw_rect(r, Color(col, 0.55))
	for c: Vector2i in cells:
		var rect: Rect2 = cell_rect(Vector2(c), Vector2.ONE)
		match String(plan.get(c, "blocked")):
			"lay":
				RoadArt.paint(ghost, rect, kind, c, func(dir: Vector2i) -> bool: return cells.has(c + dir) and plan.get(c + dir, "") == "lay")
			"remove":
				var dash: float = rect.size.x / 4.0
				for i in 4:
					if i % 2 == 0:
						var off := Vector2(i * dash, 0)
						draw_line(rect.position + off, rect.position + off + Vector2(dash, 0), Color(1, 1, 1, 0.5), 1.0)
						draw_line(rect.position + Vector2(0, rect.size.y) + off, rect.position + Vector2(0, rect.size.y) + off + Vector2(dash, 0), Color(1, 1, 1, 0.5), 1.0)
						var offy := Vector2(0, i * dash)
						draw_line(rect.position + offy, rect.position + offy + Vector2(0, dash), Color(1, 1, 1, 0.5), 1.0)
						draw_line(rect.position + Vector2(rect.size.x, 0) + offy, rect.position + Vector2(rect.size.x, 0) + offy + Vector2(0, dash), Color(1, 1, 1, 0.5), 1.0)
			_:  # blocked · short
				draw_rect(rect, Color(1.0, 0.3, 0.3, 0.35))

## 두 칸을 모서리로 하는 네모 (두 칸 포함)
static func box_rect(a: Vector2i, b: Vector2i) -> Rect2i:
	var lo: Vector2i = Vector2i(mini(a.x, b.x), mini(a.y, b.y))
	return Rect2i(lo, Vector2i(absi(a.x - b.x) + 1, absi(a.y - b.y) + 1))

## 이 자리에서 눌리는 사람 (C-276, "" = 없음): 클릭과 툴팁이 같이 씀. 이정표 · 갈림길 · 면접 종 칸은 사람보다 먼저
func person_pick(pos: Vector2) -> String:
	if scene._mode != TerritoryScene.Mode.SELECT or scene._day_done:
		return ""
	var t: TerritoryLogic = scene._t
	var cell: Vector2i = screen_to_cell(pos)
	if t.map.portal_rect().has_point(cell) or t.map.bell_rect().has_point(cell) or (t.map.sign_rect().has_point(cell) and t.building_at(cell).is_empty()):
		return ""
	return scene._people.hit(pos, not is_bare(cell) or sprite_cell(pos).x >= 0)  # 지붕 그림이 덮은 빈 땅도: 가려져 흐린 사람은 건물이 먼저

## 안내 고리가 가리키는 자리를 눌렀나 (C-276): 꼭 따라가기 고리 · 처음 안내 고리 (고리는 누르는 순간 먼저 지워져서 누른 프레임으로 봄)
func _guide_points(at: Vector2) -> bool:
	var first: FirstGuide = GameState.first_guide
	return (scene._guide != null and scene._guide.hard_active() and scene._guide.target.has_point(at)) or (first != null and first.pressed_frame == Engine.get_process_frames())

## 고를 것이 없는 땅 칸인가 (건물·폐허·성·포탈이 아님)
func is_bare(cell: Vector2i) -> bool:
	var t: TerritoryLogic = scene._t
	return t.ground(cell) != "C" and t.building_at(cell).is_empty() and t.ruin_at(cell).is_empty() and not t.map.portal_rect().has_point(cell) and not t.map.bell_rect().has_point(cell)

## 나무 · 돌 하나의 화면 네모 (C-234): 짝수 2×2칸 (반만 남은 나무도 2×2칸). 나무 · 돌이 아니면 그 한 칸
func thing_rect(t: TerritoryLogic, cell: Vector2i) -> Rect2:
	if not t.ground(cell) in ["F", "R"]:
		return cell_rect(Vector2(cell), Vector2.ONE)
	return cell_rect(Vector2(cell.x - posmod(cell.x, 2), cell.y - posmod(cell.y, 2)), Vector2(2, 2))

## 쥔 도구와 가리키는 칸에 맞는 마우스 모양 (C-308)
func tool_look() -> void:
	ToolCursor.setup()
	var t: TerritoryLogic = scene._t
	var at: Vector2i = scene._hover
	var shape: Control.CursorShape = Control.CURSOR_ARROW
	match scene._mode:
		TerritoryScene.Mode.BUILD:
			shape = ToolCursor.HAMMER if t.place_block_reason(scene._build_id, at) == "" else ToolCursor.NO
		TerritoryScene.Mode.MOVE:
			shape = ToolCursor.HAMMER if t.move_block_reason(scene._move_uid, at) == "" else ToolCursor.NO
		TerritoryScene.Mode.ROAD:
			shape = ToolCursor.SHOVEL if scene._box_from.x >= 0 or String(t.road_preview([at] as Array[Vector2i], TerritoryTabs.road_kind).get(at, "blocked")) != "blocked" else ToolCursor.NO
		TerritoryScene.Mode.DEMOLISH:
			var aim: Vector2i = pick_hover if pick_hover.x >= 0 else at
			shape = ToolCursor.PICK if scene._box_from.x >= 0 or t.ground(aim) in ["F", "R"] or not t.building_at(aim).is_empty() or not t.ruin_at(aim).is_empty() or t.road_kind(aim) != "" else ToolCursor.NO
	mouse_default_cursor_shape = shape

## 철거로 끄는 동안 (C-308): 붉은 점선 네모 + 고른 수. 시작 칸이 이미 치울 곳이면 취소라 회색
func _draw_clear_box(t: TerritoryLogic) -> void:
	var from: Vector2i = scene._box_from
	if from == scene._hover or scene._hover.x < 0:
		return
	var cancel: bool = not t.clear_job_at(from).is_empty()
	var box: Rect2i = box_rect(from, scene._hover)
	var r: Rect2 = cell_rect(Vector2(box.position), Vector2(box.size))
	var color := Color(1.0, 0.3, 0.28) if not cancel else Color(0.85, 0.85, 0.85)
	draw_rect(r, Color(color, 0.16))
	for side: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
		draw_dashed_line(side[0], side[1], color, 3.0, 9.0)
	var n: Dictionary = t.count_clear_box(from, scene._hover, cancel)
	var parts: PackedStringArray = []
	for entry: Array in [["F", "나무"], ["R", "돌"], ["ruin", "잔해"]]:
		if int(n.get(entry[0], 0)) > 0:
			parts.append("%s %d" % [entry[1], int(n[entry[0]])])
	var text: String = ("취소: " if cancel else "") + (", ".join(parts) if not parts.is_empty() else "치울 것 없음")
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 14.0
	var tag := Rect2(Vector2(clampf(r.get_center().x - w / 2.0, 4.0, maxf(size.x - w - 4.0, 4.0)), maxf(r.position.y - 30.0, 60.0)), Vector2(w, 24))
	draw_rect(tag, Color(0.12, 0.06, 0.06, 0.88))
	draw_string(font, tag.position + Vector2(7, 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("ffe9cf"))

## 철거 도구가 고르는 칸 (C-234): 누른 칸에 치울 것 · 건물이 없으면 그 자리를 덮은 맨 앞 나무 · 돌 그림 (투명한 곳은 통과)
func demolish_pick(pos: Vector2) -> Vector2i:
	var cell: Vector2i = screen_to_cell(pos)
	var t: TerritoryLogic = scene._t
	if t.ground(cell) in ["F", "R"] or not t.building_at(cell).is_empty() or not t.ruin_at(cell).is_empty():
		return cell
	var best: Dictionary = {}
	for s in sprites:
		var thing: Vector2i = s.get("thing", Vector2i(-1, -1))
		if thing.x < 0 or not (s.rect as Rect2).has_point(pos):
			continue
		if s.tex != null and not PixelArt.opaque_at(s.tex, (pos - (s.rect as Rect2).position) / art_scale()):
			continue
		if best.is_empty() or s.key > best.key:
			best = s
	if best.is_empty():
		return cell
	var base: Vector2i = best.thing
	for q: Vector2i in [base, base + Vector2i(1, 0), base + Vector2i(0, 1), base + Vector2i(1, 1)]:
		if t.ground(q) in ["F", "R"]:
			return q
	return cell

## 이 화면 자리를 덮은 솟는 그림(건물·성·포탈·폐허)의 칸 — 맨 앞 그림, 그림의 투명한 곳은 통과. 없으면 (-1, -1)
func sprite_cell(pos: Vector2) -> Vector2i:
	var best: Dictionary = {}
	for s in sprites:
		if s.cell.x < 0 or not (s.rect as Rect2).has_point(pos):
			continue
		var rect: Rect2 = s.rect
		if s.tex != null and not PixelArt.opaque_at(s.tex, (pos - rect.position) / art_scale()):
			continue
		if best.is_empty() or s.key > best.key:
			best = s
	return best.cell if not best.is_empty() else Vector2i(-1, -1)

## 흙길 (C-210, 꾸미기): 영주 집 앞 → 갈림길. 건물 · 깐 도로 · 나무가 있는 칸은 그쪽이 덮음. 숲속 길은 숲 그림에 있음
func _draw_trail(t: TerritoryLogic, view: Rect2i, fx: Dictionary) -> void:
	var path: Dictionary = LandArt.trail(t.map, t.stage)
	var fill := func(r: Rect2, col: Color) -> void: draw_rect(r, col)
	var area: Rect2i = view.grow(1)
	for c: Vector2i in path:
		if area.has_point(c) and t.base_ground(c) in [".", "P"] and (fx.is_empty() or veil(t, c, fx) < 1.0):
			RoadArt.paint(fill, cell_rect(Vector2(c)), "dirt", c, func(dir: Vector2i) -> bool: return path.has(c + dir))

func _draw_forest(t: TerritoryLogic) -> void:
	var tex: Texture2D = LandArt.forest(t.map, t.stage)
	if tex != null:
		draw_texture_rect(tex, cell_rect(-Vector2.ONE * LandArt.EDGE, Vector2(tex.get_size()) / LandArt.CELL), false)

## 승급 연출의 빛 테두리가 지금 있는 거리 · 칸까지의 거리 (가로로 긴 타원, 칸)
const WAVE_WIDE: float = 1.6
const WAVE_SOFT: float = 4.0
## 꺼지는 나무 한 그루 (C-308, 초): 물결이 닿기 이만큼 전 + 나무마다 0 ~ SINK_JITTER 다르게 시작 → 떨기 → 꺼지기
const SINK_EARLY: float = 0.2
const SINK_JITTER: float = 0.25
const SINK_TREMBLE: float = 0.35
const SINK_DOWN: float = 0.5
const SINK_DIRT: Color = Color(0.42, 0.3, 0.2)
## 빛이 닿기 전 진짜 나무의 밝기
const REAL_TREE_DARK: float = 0.38

## 빛 물결이 지금 있는 거리 (칸): 옛 경계 (d0)에서 바로 출발해 새 경계 너머 (d1 + WAVE_SOFT)까지
static func wave_at(fx: Dictionary) -> float:
	return lerpf(float(fx.get("d0", 0.0)), float(fx.get("d1", 38.0)) + WAVE_SOFT, float(fx.t))

static func wave_distance(t: TerritoryLogic, cell: Vector2) -> float:
	var off: Vector2 = cell + Vector2(0.5, 0.5) - t.castle_center()
	return Vector2(off.x / WAVE_WIDE, off.y).length()

## 아직 숲으로 덮인 정도 (1 = 그대로 숲, 0 = 다 열림). 새로 열리는 칸만
static func veil(t: TerritoryLogic, cell: Vector2i, fx: Dictionary) -> float:
	if t.map.land_stage(cell) <= int(fx.from):
		return 0.0
	return 1.0 - clampf((wave_at(fx) - wave_distance(t, Vector2(cell))) / WAVE_SOFT, 0.0, 1.0)

## 승급 연출 (C-308): 옛 숲 바닥 — 새로 열리는 칸에 veil 투명도로 (솟는 그림들보다 먼저). 아직 안 열리는 바깥 숲은 옛 그림이 새 그림 위에서 서서히 사라짐
func _draw_old_forest(t: TerritoryLogic, fx: Dictionary, view: Rect2i) -> void:
	var floor_tex: Texture2D = fx.get("floor")
	var old: Texture2D = LandArt.forest(t.map, int(fx.from))
	var size_px := Vector2(LandArt.CELL, LandArt.CELL)
	var map_size: Vector2i = t.map.size()
	var fade: float = 1.0 - float(fx.t)
	for y in range(maxi(view.position.y, -LandArt.EDGE), mini(view.end.y, map_size.y + LandArt.EDGE)):
		for x in range(maxi(view.position.x, -LandArt.EDGE), mini(view.end.x, map_size.x + LandArt.EDGE)):
			var cell := Vector2i(x, y)
			var at: int = t.map.land_stage(cell)
			var region := Rect2(Vector2(cell + Vector2i.ONE * LandArt.EDGE) * LandArt.CELL, size_px)
			if at == t.stage:
				var v: float = veil(t, cell, fx)
				if v > 0.0 and floor_tex != null:
					draw_texture_rect_region(floor_tex, cell_rect(Vector2(cell)), region, Color(1, 1, 1, v))
			elif (at <= 0 or at > t.stage) and fade > 0.0 and old != null:
				draw_texture_rect_region(old, cell_rect(Vector2(cell)), region, Color(1, 1, 1, fade))

## 꺼지는 나무 한 그루 (C-308): 떨다가 (좌우 1도트) 아래부터 잘려 땅속으로 (좌우 2도트) + 발밑 흙먼지 5개
func _draw_sink(it: Dictionary, fx: Dictionary) -> void:
	var tree: Dictionary = it.tree
	var tex: Texture2D = it.tex
	if tex == null:
		return
	var s: float = art_scale()
	var span: float = maxf(float(fx.get("d1", 38.0)) + WAVE_SOFT - float(fx.get("d0", 0.0)), 0.01)
	var start: float = (float(tree.dist) - float(fx.get("d0", 0.0))) / span * float(fx.get("sec", 4.2)) - SINK_EARLY + SINK_JITTER * float(int(tree.h) % 100) / 100.0
	var age: float = float(fx.t) * float(fx.get("sec", 4.2)) - start
	if age >= SINK_TREMBLE + SINK_DOWN or float(fx.t) >= 1.0:
		return
	var foot: Vector2 = cell_to_screen(LandArt.px_to_cell(Vector2(tree.foot as Vector2i)))
	var size_px: Vector2 = Vector2(tex.get_size()) * s
	var tint: Color = LandArt.tree_tint(float(tree.light))
	var q: float = clampf((age - SINK_TREMBLE) / SINK_DOWN, 0.0, 1.0)
	var sway: float = 0.0
	if age > 0.0:
		sway = (2.0 if q > 0.0 else 1.0) * s * (1.0 if floori(age / 0.06) % 2 == 0 else -1.0)
	var keep: float = floorf(tex.get_height() * (1.0 - q))  # 위쪽 이만큼만 남음 (아래부터 땅속으로)
	if keep > 0.0:
		draw_texture_rect_region(tex, Rect2(foot.x - size_px.x / 2.0 + sway, foot.y - keep * s, size_px.x, keep * s), Rect2(0, 0, tex.get_width(), keep), tint)
	if q > 0.0:
		for i in 5:
			var side: float = float(i - 2)
			var up: float = sin(PI * q) * (3.0 + float((int(tree.h) / (i + 1)) % 4)) * s
			draw_rect(Rect2(foot + Vector2(side * 3.0 * s * (0.6 + q), -up - s), Vector2(2.0, 2.0) * s), Color(SINK_DIRT, 1.0 - q * 0.5))

## 승급 연출 (C-210 · C-308): 빛 테두리가 지나가는 칸의 금빛 + 테두리 고리 (맨 위)
func _draw_reveal(t: TerritoryLogic, fx: Dictionary, view: Rect2i) -> void:
	for y in range(maxi(view.position.y, 0), mini(view.end.y, t.map.size().y)):
		for x in range(maxi(view.position.x, 0), mini(view.end.x, t.map.size().x)):
			var cell := Vector2i(x, y)
			if t.map.land_stage(cell) != t.stage:
				continue
			var v: float = veil(t, cell, fx)
			if v > 0.0 and v < 1.0:
				draw_rect(cell_rect(Vector2(cell)), Color(1.0, 0.9, 0.6, 0.4 * sin(v * PI)))
	if float(fx.t) > 0.0 and float(fx.t) < 1.0:
		var center: Vector2 = cell_to_screen(t.castle_center())
		var r: float = wave_at(fx) * zoom_px
		var ring: PackedVector2Array = []
		for i in 65:
			ring.append(center + Vector2(cos(TAU * i / 64.0) * WAVE_WIDE, sin(TAU * i / 64.0)) * r)
		draw_polyline(ring, Color(1.0, 0.88, 0.6, 0.8 * (1.0 - float(fx.t))), maxf(zoom_px * 0.25, 2.0), true)

## 영주 집 그림: 1단계 큰 집 (manor) · 2단계 작은 돌성 (castle) · 3단계 밤의 성 (castle_3, C-308)
static func lord_house_art(t: TerritoryLogic, stage: int = 0) -> String:
	return HouseBuildFx.art(stage if stage > 0 else t.stage)

## 그림을 바닥(칸 pos, cells칸)의 왼쪽 아래에 맞춘 화면 사각형 (그림 아래 끝 = 바닥 아래 끝, 위로 솟음)
func sprite_rect(tex: Texture2D, pos: Vector2, cells: Vector2) -> Rect2:
	var bottom_left: Vector2 = cell_to_screen(Vector2(pos.x, pos.y + cells.y))
	var size_px: Vector2 = Vector2(tex.get_size()) * art_scale()
	return Rect2(Vector2(bottom_left.x + (cells.x * zoom_px - size_px.x) / 2.0, bottom_left.y - size_px.y), size_px)

## 앞 그림이 이 칸들(바닥 Rect2)을 가리나: 그림이 칸 위를 덮고, 칸이 그 그림 바닥보다 위 줄(뒤)에 있음
static func covers(sprite: Dictionary, area: Rect2, area_screen: Rect2) -> bool:
	var foot: Rect2 = sprite.foot
	return area.end.y <= foot.end.y and not foot.encloses(area) and (sprite.rect as Rect2).intersects(area_screen)

## 이 칸 자리(at, 발)가 이 그림 뒤에 있나 (영지민 가림): 발이 그 바닥 아래 끝보다 위 줄
static func is_behind(at: Vector2, sprite: Dictionary) -> bool:
	return at.y < (sprite.foot as Rect2).end.y

## 보이는 칸 범위 (지도 밖 포함)
func _visible_cells() -> Rect2i:
	var a: Vector2i = screen_to_cell(Vector2.ZERO)
	var b: Vector2i = screen_to_cell(size)
	return Rect2i(a - Vector2i.ONE, b - a + Vector2i(3, 4))  # 아래 줄 그림이 위로 솟으니 한두 줄 더

func _draw() -> void:
	var t: TerritoryLogic = scene._t
	var map_size: Vector2i = t.map.size()
	var view: Rect2i = _visible_cells()
	var s: float = art_scale()
	sprites.clear()
	# 1. 땅: 분지 밖은 어두운 숲 바닥, 안은 16×16 타일 (그림이 없으면 색 네모)
	var dark: Texture2D = PixelArt.td("tiles", "forest_floor")
	var far: bool = zoom_px < OVERVIEW_BELOW
	if far:  # 멀리: 지도 밖은 검게, 안은 지도 한 장 그림 (C-010)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.05))
		draw_texture_rect(overview(), cell_rect(Vector2.ZERO, Vector2(map_size)), false)
	for y in range(maxi(view.position.y, -OUTSIDE), mini(view.end.y, map_size.y + OUTSIDE)) if not far else []:
		for x in range(maxi(view.position.x, -OUTSIDE), mini(view.end.x, map_size.x + OUTSIDE)):
			var cell := Vector2i(x, y)
			var rect := cell_rect(Vector2(cell))
			var ch: String = t.base_ground(cell) if x >= 0 and y >= 0 and x < map_size.x and y < map_size.y else "#"
			if TerritoryMapData.SWAMP.contains(ch):  # 보라 늪 (C-018, 도형)
				_swamp_tile(ch, cell, rect)
				continue
			if ch == "L" or (ch == "P" and t.map.walled):  # 옛 성벽 지도 · 성문 (2026-12-11, 도형)
				_wall_tile(ch == "P", rect)
				continue
			if ch == "N" or (ch == "#" and not t.map.land.is_empty()):  # 어두운 숲 (C-210): 아래에서 한 장 그림으로
				draw_rect(rect, LandArt.NIGHT_BLUE)
				continue
			if ch == "#":  # 절벽 · 지도 밖: 어두운 숲 바닥
				if dark != null:
					draw_texture_rect(dark, rect, false, Color(0.4, 0.4, 0.5))
				else:
					draw_rect(rect, Color(0.04, 0.08, 0.05))
				continue
			if ch == "Y":  # 과일 덤불 (C-020, 도형): 풀 바닥 + 둥근 덤불, 열렸으면 붉은 열매
				draw_rect(rect, TerritoryScene.GROUND_COLORS["."])
				draw_circle(rect.get_center() + Vector2(rect.size.x * 0.06, rect.size.y * 0.06), rect.size.x * 0.42, Color("1c5546"))
				draw_circle(rect.get_center(), rect.size.x * 0.4, Color("2f864c"))
				draw_circle(rect.get_center() - Vector2(rect.size.x * 0.1, rect.size.y * 0.12), rect.size.x * 0.24, Color("7ad05c"))
				if t.day >= int(t.bush_ripe_day.get("%d,%d" % [cell.x, cell.y], -1)):
					for k in 4:
						draw_circle(rect.get_center() + Vector2(cos(k * 1.7), sin(k * 1.7)) * rect.size.x * 0.22, maxf(rect.size.x * 0.07, 1.0), Color(0.85, 0.2, 0.25))
				continue
			var tex: Texture2D = PixelArt.td_ground("." if ch in ["F", "R"] and not t.map.land.is_empty() else ch, cell)  # 폐허 지도: 나무 · 돌 밑도 풀 (C-210)
			if tex != null:
				draw_texture_rect(tex, rect, false, Color(0.75, 0.85, 1.0) if ch == "I" else Color.WHITE)
			else:
				draw_rect(rect, TerritoryScene.GROUND_COLORS.get(ch, Color.BLACK))
	# 1-1. 도로 (C-040): 흙길 + 이웃 도로 쪽은 테두리 없이 이어짐
	var fx: Dictionary = scene._land_fx
	if not far:
		if not t.map.land.is_empty():
			_draw_trail(t, view, fx)
		for thing: Dictionary in FallenLand.things(t):  # 몰락한 마을의 흔적: 날마다 조금씩 치워짐
			if view.intersects(Rect2i(thing.cell, Vector2i((thing.size as Vector2).ceil()))):
				draw_texture_rect(thing.tex, cell_rect(Vector2(thing.cell), thing.size), false)
		_draw_roads(t, view)
		if not t.map.land.is_empty():
			_draw_forest(t)
			if not fx.is_empty():
				_draw_old_forest(t, fx, view)
	# 2. 솟는 것 목록 (아래 줄일수록 나중에)
	var items: Array[Dictionary] = []
	if not fx.is_empty() and not far:  # 승급 연출 (C-308): 꺼지는 숲 나무도 줄 순서대로 (건물 · 진짜 나무와 앞뒤가 맞게)
		var near: Rect2i = view.grow(4)
		for tree: Dictionary in fx.get("sinks", []):
			var tcell: Vector2i = tree.cell
			if near.has_point(tcell):
				items.append({"key": MapGrid.sort_key(tcell.y + 2, tcell.x), "kind": "sink", "pos": Vector2(tcell), "size": Vector2(2, 2), "cell": Vector2i(-1, -1), "tree": tree, "tex": PixelArt.td_object(String(tree.tex))})
	for y in range(maxi(view.position.y - 1, 0), mini(view.end.y, map_size.y)) if not far else []:  # 한 칸 위 · 왼쪽까지 (2×2 나무가 화면 끝에서 갑자기 사라지지 않게)
		for x in range(maxi(view.position.x - 1, 0), mini(view.end.x, map_size.x)):
			var ch: String = t.base_ground(Vector2i(x, y))
			if (ch == "F" or ch == "R") and PeopleLayer._object_anchor(t, Vector2i(x, y), ch):  # C-178: 나무 · 바위 그림이 2배라 2×2 칸마다 하나
				var base := Vector2i(x - posmod(x, 2), y - posmod(y, 2))  # 그림 · 자리는 짝수 2×2칸 기준 (반만 남은 나무도 그대로, C-234)
				items.append({"key": MapGrid.sort_key(base.y + 2, base.x), "kind": "object", "pos": Vector2(base), "size": Vector2(2, 2), "cell": Vector2i(-1, -1), "thing": base,
					"tex": LandArt.rock_art(t.map, base) if ch != "F" else PixelArt.td_object("tree2" if (base.x * 3 + base.y) % 4 == 0 else "tree"), "vein": ch == "I", "shrink": 1.0})
	var castle: Rect2i = t.map.castle_rect()
	items.append({"key": MapGrid.sort_key(castle.end.y, castle.position.x), "kind": "castle", "pos": Vector2(castle.position), "size": Vector2(castle.size),
		"cell": castle.position + Vector2i.ONE, "tex": PixelArt.td_building(lord_house_art(t) if fx.is_empty() or float(fx.get("house", 1.0)) > 0.0 else lord_house_art(t, int(fx.from))), "fallback": Color(0.35, 0.18, 0.4)})
	var portal: Rect2i = t.map.portal_rect()
	if not t.map.crossroads.is_empty():  # 갈림길: 이정표 + 횃불 둘 (C-210). 켜진 불은 사람 층이 그림
		for part: Array in [["signpost", TerritoryScene.SIGN_POS, TerritoryScene.SIGN_CELLS], ["torch_off", Vector2(-3.2, 0.0), Vector2(1.0, 2.0)], ["torch_off", Vector2(6.4, 0.0), Vector2(1.0, 2.0)]]:  # 이정표와 종이 가로로 같은 선 (C-247)
			var at: Vector2 = Vector2(portal.position) + (part[1] as Vector2)
			items.append({"key": MapGrid.sort_key(floori(at.y + part[2].y), floori(at.x)), "kind": "crossroad", "pos": at, "size": part[2],
				"cell": portal.position, "tex": PixelArt.td_object(String(part[0])), "fallback": Color(0.5, 0.32, 0.18)})
		var bell: Rect2i = t.map.bell_rect()  # 면접 종 (C-220)
		items.append({"key": MapGrid.sort_key(bell.end.y, bell.position.x), "kind": "bell", "pos": Vector2(bell.position), "size": Vector2(bell.size),
			"cell": bell.position, "tex": PixelArt.td_object("gate_bell_%d" % scene._bell.frame()), "fallback": Color(0.95, 0.75, 0.3)})
	elif portal.size != Vector2i.ZERO and not t.map.walled:  # 옛 성벽 지도는 성문이 포탈 (땅 그림, _wall_tile)
		items.append({"key": MapGrid.sort_key(portal.end.y, portal.position.x), "kind": "portal", "pos": Vector2(portal.position), "size": Vector2(portal.size),
			"cell": portal.position, "tex": PixelArt.td_building("portal_lit" if scene.gate_lit() else "portal"),
			"fallback": Color(0.55, 0.3, 0.85) if scene.gate_lit() else Color(0.35, 0.3, 0.4)})
	for r: Dictionary in t.map.ruins:
		if r.building == "" or t.cleared_ruins.has(r.id):
			continue
		var rsize: Vector2i = TerritoryLogic.building_data(r.building).size
		items.append({"key": MapGrid.sort_key(r.y + rsize.y, r.x), "kind": "ruin", "ruin": r, "pos": Vector2(r.x, r.y), "size": Vector2(rsize),
			"cell": Vector2i(r.x, r.y), "tex": PixelArt.td_building(String(r.get("art", "ruin"))), "fallback": Color(0.3, 0.27, 0.24)})
	for b in t.buildings:
		var bsize: Vector2i = TerritoryLogic.building_data(b.id).size
		items.append({"key": MapGrid.sort_key(b.pos.y + bsize.y, b.pos.x), "kind": "building", "b": b, "pos": Vector2(b.pos), "size": Vector2(bsize),
			"cell": b.pos, "tex": PixelArt.td_building("mill_body") if b.id == "mill" and b.days_left == 0 and PixelArt.td_building("mill_body") != null else PixelArt.td_level(b.id, int(b.get("level", 1))), "fallback": Color(0.6, 0.45, 0.25) if b.days_left == 0 else Color(0.4, 0.35, 0.3, 0.7)})
	items.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return a.key < c.key)
	# 그림 자리를 먼저 정해 두고 (가림 판정), 커서가 가리키는 칸(또는 지을 자리)을 덮는 앞 그림은 반투명
	for it in items:
		it.rect = _item_rect(it)
		if String(it.kind) in ["crossroad", "bell"] and not fx.is_empty():  # 위에서 내려와 쿵 섬
			it.rect.position.y -= (1.0 - Tween.interpolate_value(0.0, 1.0, float(fx.cross), 1.0, Tween.TRANS_BOUNCE, Tween.EASE_OUT)) * zoom_px * 6.0
	var focus := Rect2()
	var moving: Dictionary = t.by_uid(scene._move_uid) if scene._mode == TerritoryScene.Mode.MOVE else {}
	if scene._mode == TerritoryScene.Mode.BUILD and scene._hover.x >= 0:
		focus = Rect2(Vector2(scene._hover), Vector2(TerritoryLogic.building_data(scene._build_id).size))
	elif not moving.is_empty() and scene._hover.x >= 0:
		focus = Rect2(Vector2(scene._hover), Vector2(TerritoryLogic.building_data(moving.id).size))
	elif scene._hover.x >= 0 and scene._hover.y >= 0:
		focus = Rect2(Vector2(scene._hover), Vector2.ONE)
	var focus_screen := cell_rect(focus.position, focus.size)
	var tags: Array[Array] = []
	for it in items:
		if String(it.kind) == "sink":  # 꺼지는 숲 나무 (C-308): 그림만, 누르는 것 아님
			_draw_sink(it, fx)
			continue
		var entry: Dictionary = {"rect": it.rect, "key": it.key, "foot": Rect2(it.pos, it.size), "cell": it.cell, "tex": it.tex, "thing": it.get("thing", Vector2i(-1, -1)), "open": String(it.kind) == "building" and String(it.b.id) == "training_yard"}
		var alpha: float = 1.0
		if focus.size != Vector2.ZERO and covers(entry, focus, focus_screen):
			alpha = SEE_THROUGH
		var hidden: float = veil(t, Vector2i(it.pos), fx) if not fx.is_empty() and String(it.kind) in ["object", "ruin"] else 0.0  # 승급 연출: 빛이 아직 안 닿은 정도
		match String(it.kind):
			"object":
				if it.tex != null:
					if hidden > 0.0 and (it.thing as Vector2i).x >= 0 and t.base_ground(it.thing) == "F":  # 진짜 나무는 남음: 어두운 색 → 제 색 (C-308)
						var lit: float = lerpf(1.0, REAL_TREE_DARK, hidden)
						draw_texture_rect(it.tex, it.rect, false, Color(lit * 0.9, lit, minf(lit * 1.15, 1.0), alpha))
					else:  # 돌 · 무너진 담: 위의 숲 나무가 꺼지면서 드러남
						draw_texture_rect(it.tex, it.rect, false, Color(0.55, 0.75, 1.0, alpha * (1.0 - hidden)) if it.get("vein", false) else Color(1, 1, 1, alpha * (1.0 - hidden)))
			"building":
				var b: Dictionary = it.b
				var data: BuildingData = TerritoryLogic.building_data(b.id)
				if not moving.is_empty() and b.uid == moving.uid:
					alpha = minf(alpha, 0.4)  # 옮기는 중인 원래 건물은 반투명 (C-072)
				var tint: Color = HOME_TINTS[clampi(int(b.get("level", 1)), 1, 3) - 1] if t.rules.home_tiers.has(String(b.id)) and not PixelArt.has_level_art(String(b.id), int(b.get("level", 1))) else Color.WHITE  # 집 단계 (C-188): 단계 그림이 없을 때만 벽 색 (C-251)
				tint.a = (1.0 if b.days_left == 0 else (0.3 if t.is_pending_site(b) else 0.5)) * alpha
				_draw_item(it, tint)  # 예비 현장은 더 흐리게 (C-081)
				if b.days_left == 0 and not scene._dark_homes.has(int(b.uid)):
					NightLights.draw(self, it.tex, it.rect, tint.a)  # 밤 창 불빛 (모두 잠든 집은 꺼짐)
				var rect: Rect2 = it.rect
				if b.id == "fountain" and it.tex == null:  # 분수대 (C-084, 도형): 회색 돌 네모 + 가운데 파란 물 (솟는 물은 사람 층 _draw_props)
					draw_rect(rect, Color(0.5, 0.5, 0.52, alpha))
					draw_rect(rect.grow(-rect.size.x * 0.12), Color(0.62, 0.62, 0.64, alpha))
					draw_circle(rect.get_center(), rect.size.x * 0.28, Color(0.25, 0.5, 0.9, alpha))
				if b.id == "shop" and it.tex == null and b.days_left == 0:  # 상점 (C-086, 도형): 갈색 네모 + 빨강 · 크림 차양 + 금화 간판, 장날엔 금색 깃발
					draw_rect(rect, Color(0.36, 0.22, 0.12, alpha))
					if t.shop.is_open():
						draw_rect(Rect2(rect.position + rect.size * Vector2(0.3, 0.55), rect.size * Vector2(0.4, 0.2)), Color(1.0, 0.85, 0.4, alpha))
					for k in 6:
						draw_rect(Rect2(rect.position + Vector2(rect.size.x * k / 6.0, rect.size.y * 0.3), Vector2(rect.size.x / 6.0, rect.size.y * 0.15)), Color(0.8, 0.2, 0.2, alpha) if k % 2 == 0 else Color(0.95, 0.9, 0.75, alpha))
					draw_circle(rect.position + rect.size * Vector2(0.5, 0.15), rect.size.x * 0.1, Color(1.0, 0.82, 0.3, alpha))
					if t.shop.festival_today():
						var pole: Vector2 = rect.position + rect.size * Vector2(0.85, 0.05)
						draw_line(pole, pole + Vector2(0, rect.size.y * 0.3), Color(0.3, 0.2, 0.1, alpha), maxf(1.0, s))
						draw_colored_polygon(PackedVector2Array([pole, pole + Vector2(rect.size.x * 0.12, rect.size.y * 0.06), pole + Vector2(0, rect.size.y * 0.12)]), Color(1.0, 0.82, 0.3, alpha))
				var selected: bool = b.uid == scene._selected_uid
				var hovered: bool = Rect2i(b.pos, data.size).has_point(scene._hover)
				var label: String = t.home_name(b) if selected or hovered or it.tex == null else ""
				var badge: String = " (예비)" if t.is_pending_site(b) else " (%d초)" % t.build_minutes_left(b) if b.days_left > 0 else (" Lv%d" % b.get("level", 1) if data.max_level > 1 and b.get("level", 1) > 1 else "")
				if label + badge != "":
					tags.append([rect.position + Vector2(1, 1), (label + badge).strip_edges(), Color.WHITE])
				if b.id == "smithy" and not t.is_build_site(b) and not t.orders.is_empty():  # 대장간 제작 중 (C-273): 영주 집 위 연구 막대와 같은 모양
					_draw_order_badge(t.orders, _draw_work_bar(rect, t.order_progress(scene.order_end())))
			"ruin":
				var r: Dictionary = it.ruin
				_draw_item(it, Color(1, 1, 1, alpha * (1.0 - hidden)))
				var mark: String = "" if t.searches_left(r.id) > 0 else " (빈)"
				if scene._selected_ruin == r.id or mark != "" or Rect2i(Vector2i(r.x, r.y), Vector2i(it.size)).has_point(scene._hover):
					tags.append([(it.rect as Rect2).position + Vector2(1, 1), "폐허" + mark, Color(0.9, 0.85, 0.75)])
			"crossroad":
				if fx.is_empty() or float(fx.cross) > 0.0:
					var lit := Color(1, 1, 1, alpha)
					if it.size == TerritoryScene.SIGN_CELLS and scene.departure_shown():  # 나갈 시간: 이정표는 밤 색을 되돌려 제 색으로 (C-253)
						var sky: Color = modulate
						lit = Color(1.0 / maxf(sky.r, 0.2), 1.0 / maxf(sky.g, 0.2), 1.0 / maxf(sky.b, 0.2), alpha)
					_draw_item(it, lit)
				if it.tex != null and it.size.x > 2.0 and (t.map.portal_rect().has_point(scene._hover) or (t.map.sign_rect().has_point(scene._hover) and t.building_at(scene._hover).is_empty())):
					tags.append([(it.rect as Rect2).position + Vector2(1, -12), "갈림길 → 밤 사냥", Color(1.0, 0.88, 0.6)])
			"bell":
				if fx.is_empty() or float(fx.cross) > 0.0:
					_draw_item(it, Color(1, 1, 1, alpha))
				if t.map.bell_rect().has_point(scene._hover) and t.gate.waiting() == 0:  # 기다리는 사람이 있으면 사람 층이 이름표를 늘 띄움
					tags.append([(it.rect as Rect2).position + Vector2(1, -12), "면접 종 (기다리는 사람 없음)", Color(1.0, 0.88, 0.6)])
			"portal":
				_draw_item(it, Color(1, 1, 1, alpha))
				if Rect2(it.pos, it.size).has_point(Vector2(scene._hover)):
					tags.append([(it.rect as Rect2).position + Vector2(1, 1), "포탈 → 사냥 맵", Color(0.85, 0.75, 1.0)])
			"castle":
				var build: float = float(fx.get("house", 1.0)) if not fx.is_empty() else 1.0
				if build > 0.0 and build < 1.0:  # 승급 연출 (C-308): 비계 → 헐기 → 쌓기. 짓는 동안 창 불빛 · 연구 막대는 숨김
					HouseBuildFx.draw(self, PixelArt.td_building(lord_house_art(t, int(fx.from))), it.tex, cell_rect(it.pos, it.size), s, build, alpha)
					if HouseBuildFx.lights_on(build):
						NightLights.draw(self, it.tex, it.rect, alpha)
					sprites.append(entry)
					continue
				_draw_item(it, Color(1, 1, 1, alpha))
				NightLights.draw(self, it.tex, it.rect, alpha)  # 밤 창 불빛
				if t.research.current != "":  # 지하 연구 중 (C-154): 영주 집 위 작은 진행 막대
					_draw_research_badge(ResearchLogic.data(t.research.current), _draw_work_bar(it.rect, t.research.progress()))
		sprites.append(entry)
	if not fx.is_empty() and not far:
		_draw_reveal(t, fx, view)
	# 4. 고른 것 테두리 (바닥 사각형, 그림 위에)
	var gold := Color(1.0, 0.85, 0.3)
	if scene._castle_selected:
		draw_rect(cell_rect(Vector2(castle.position), Vector2(castle.size)), gold, false, 3.0)
	var sel: Dictionary = t.by_uid(scene._selected_uid)
	if not sel.is_empty():
		draw_rect(cell_rect(Vector2(sel.pos), Vector2(TerritoryLogic.building_data(sel.id).size)), gold, false, 3.0)
	if scene._selected_ruin != "":
		var r: Dictionary = t.map.ruin(scene._selected_ruin)
		if not r.is_empty():
			draw_rect(cell_rect(Vector2(r.x, r.y), Vector2(TerritoryLogic.building_data(r.building).size)), gold, false, 3.0)
	if scene.storage_overlay_on():
		_draw_storage_overlay(t)
	# 5. 지을 자리 미리 보기: 바닥 (초록·빨강) + 반투명 건물
	if scene._mode == TerritoryScene.Mode.BUILD and scene._hover.x >= 0:
		var data: BuildingData = TerritoryLogic.building_data(scene._build_id)
		var ok: bool = t.place_block_reason(scene._build_id, scene._hover) == ""
		draw_rect(cell_rect(Vector2(scene._hover), Vector2(data.size)), Color(0.3, 1.0, 0.4, 0.35) if ok else Color(1.0, 0.3, 0.3, 0.45))
		var tex: Texture2D = PixelArt.td_building(data.id)
		if tex != null:
			draw_texture_rect(tex, sprite_rect(tex, Vector2(scene._hover), Vector2(data.size)), false, Color(1, 1, 1, 0.55))
		if ok:
			_draw_cost_line(t, data, cell_rect(Vector2(scene._hover), Vector2(data.size)))
	# 5-0. 옮길 자리 미리 보기 (C-072): 짓기와 같은 그림자 (초록 · 빨강)
	if not moving.is_empty() and scene._hover.x >= 0:
		var mdata: BuildingData = TerritoryLogic.building_data(moving.id)
		var mok: bool = t.move_block_reason(int(moving.uid), scene._hover) == ""
		draw_rect(cell_rect(Vector2(scene._hover), Vector2(mdata.size)), Color(0.3, 1.0, 0.4, 0.35) if mok else Color(1.0, 0.3, 0.3, 0.45))
		var mtex: Texture2D = PixelArt.td_level(mdata.id, int(moving.get("level", 1)))  # 지금 단계 모습으로 (C-251)
		if mtex != null:
			draw_texture_rect(mtex, sprite_rect(mtex, Vector2(scene._hover), Vector2(mdata.size)), false, Color(1, 1, 1, 0.55))
	# 5-1. 철거 (C-059): 커서 아래 나무 · 돌 칸 · 잔해를 밝게 (누르면 바로 치움)
	var aim: Vector2i = pick_hover if pick_hover.x >= 0 else scene._hover  # 밝은 것 = 눌리는 것 (보이는 나무 그림을 가리켜도, C-234)
	if scene._mode == TerritoryScene.Mode.DEMOLISH and aim.x >= 0 and t.building_at(aim).is_empty():
		var ruin: Dictionary = t.ruin_at(aim)
		if not ruin.is_empty():
			var rr: Rect2i = t.ruin_rect(ruin)
			draw_rect(cell_rect(Vector2(rr.position), Vector2(rr.size)), Color(1.0, 0.6, 0.4, 0.35))
		elif t.ground(aim) in ["F", "R"]:
			draw_rect(thing_rect(t, aim), Color(0.55, 1.0, 0.45, 0.45) if t.ground(aim) == "F" else Color(1.0, 0.85, 0.45, 0.45))
	if scene._mode == TerritoryScene.Mode.DEMOLISH and scene._box_from.x >= 0:
		_draw_clear_box(t)
	# 5-2. 도로 줄 그림자 (C-040 · C-089)
	if scene._mode == TerritoryScene.Mode.ROAD and scene._hover.x >= 0:
		_draw_road_preview(t)
	# 6. 글자 (맨 위)
	for tag in tags:
		_tag(tag[0], tag[1], tag[2])

## 솟는 것 하나의 화면 사각형: 건물류는 바닥 왼쪽 아래 기준, 나무·바위는 2×2칸 가운데 아래
func _item_rect(it: Dictionary) -> Rect2:
	var tex: Texture2D = it.tex
	if tex == null:
		var foot: Rect2 = cell_rect(it.pos, it.size)
		return Rect2(foot.position - Vector2(0, zoom_px * 0.5), foot.size + Vector2(0, zoom_px * 0.5))
	if String(it.kind) == "object":
		var size_px: Vector2 = Vector2(tex.get_size()) * art_scale() * float(it.get("shrink", 1.0))  # 캐는 중인 칸은 작아짐 (C-025)
		var foot: Rect2 = cell_rect(it.pos, it.size)  # 2×2칸 가운데 아래 (C-234)
		return Rect2(Vector2(foot.get_center().x - size_px.x / 2.0, foot.position.y + zoom_px * 1.9 - size_px.y), size_px)
	return sprite_rect(tex, it.pos, it.size)

## 바닥 w×h칸에 서는 그림 하나 (없으면 색 상자)
func _draw_item(it: Dictionary, tint: Color) -> void:
	if it.tex == null:
		draw_rect(it.rect, it.fallback * tint)  # 색 · 투명도 둘 다 곱함 (흰색이면 그대로)
	else:
		draw_texture_rect(it.tex, it.rect, false, tint)

## 그림 위에 읽히게: 검은 바탕 + 작은 글자
func _tag(pos: Vector2, text: String, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_rect(Rect2(pos, Vector2(w + 4, 14)), Color(0, 0, 0, 0.6))
	draw_string(font, pos + Vector2(2, 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, color)

## Tab 현황 (C-042 · C-059): 생산 건물은 만드는 것 + 「창고 가득」 · 「원료 없음」(주황), 식당 · 빵집은 음식 n/n
func _draw_storage_overlay(t: TerritoryLogic) -> void:
	var lg: Logistics = t.logistics
	var font: Font = ThemeDB.fallback_font
	for b in t.buildings:
		if b.days_left != 0:
			continue
		var data: BuildingData = TerritoryLogic.building_data(b.id)
		var lines: Array[Array] = []  # [아이콘 id, 글, 색]
		if Kitchen.is_kitchen(b):  # 음식 n/목표 (C-130)
			var dish_goal: int = t.kitchen.target(b)
			var dish_n: int = t.kitchen.store_total(int(b.uid))
			lines.append(["food", "음식 %d/%d" % [dish_n, dish_goal], Color(1.0, 0.65, 0.3) if dish_goal == 0 else Color.WHITE])
		var out_res: String = lg.produce_res(b)
		if out_res != "":
			var stop: String = lg.stop_reason(b)
			var text: String = {"full": "창고 가득", "input": "원료 없음", "held": "공사 몫 남김", "order": "다 채움" if lg.is_keep(b) and lg.keep_of(out_res) > 0 else "주문 끝"}.get(stop, "%s %d/%d" % [TerritoryLogic.resource_name(out_res), lg.stock(out_res), lg.capacity(out_res)])
			lines.append([out_res, text, Color(1.0, 0.65, 0.3) if stop != "" else Color.WHITE])
		if lines.is_empty():
			continue
		var top: Vector2 = cell_to_screen(Vector2(b.pos) + Vector2(float(data.size.x) / 2.0, 0.0))
		var w: float = 0.0
		for line: Array in lines:
			w = maxf(w, font.get_string_size(String(line[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x)
		var box := Rect2(top - Vector2((w + 24.0) / 2.0, 16.0 * lines.size() + 8.0), Vector2(w + 24.0, 16.0 * lines.size() + 4.0))
		draw_rect(box, Color(0.06, 0.05, 0.08, 0.85))
		draw_rect(box, Color(0.85, 0.7, 0.35, 0.8), false, 1.0)
		for i in lines.size():
			var y: float = box.position.y + 2.0 + 16.0 * i
			var tex: Texture2D = PixelArt.icon(String(lines[i][0])) if String(lines[i][0]) != "" else null
			if tex != null:
				draw_texture_rect(tex, Rect2(box.position.x + 3.0, y, 14.0, 14.0), false)
			draw_string(font, Vector2(box.position.x + 20.0, y + 12.0), String(lines[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, lines[i][2])
