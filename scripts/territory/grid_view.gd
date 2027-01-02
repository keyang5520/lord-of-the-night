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
const OVERVIEW_COLORS: Dictionary = {".": Color(0.4, 0.68, 0.33), "F": Color(0.16, 0.42, 0.27), "R": Color(0.46, 0.43, 0.54), "W": Color(0.2, 0.36, 0.7),
	"=": Color(0.6, 0.45, 0.25), "#": Color(0.05, 0.05, 0.08), "L": Color(0.42, 0.42, 0.46), "N": Color(0.04, 0.09, 0.08), "C": Color(0.55, 0.22, 0.62), "P": Color(0.8, 0.55, 1.0), "H": Color(0.5, 0.85, 0.3),
	"M": Color(0.85, 0.3, 0.6), "I": Color(0.35, 0.6, 1.0),
	"V": Color(0.36, 0.16, 0.43), "U": Color(0.5, 0.3, 0.55), "K": Color(0.55, 0.4, 0.3), "D": Color(0.8, 0.78, 0.85), "T": Color(0.45, 0.95, 0.4), "J": Color(0.3, 1.0, 0.35)}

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

## 키보드·가장자리 이동 속도 (픽셀/초)
const PAN_SPEED: float = 700.0
## 분지 밖에 깔 어두운 숲 칸 수 (가장자리 너머)
const OUTSIDE: int = 24
## 가려진 칸을 가리킬 때 앞 그림의 투명도
const SEE_THROUGH: float = 0.35
## 철거 표시 (모서리 · 팻말 막대)의 어두운 테
const MARK_DARK := Color("4a2f2a")
var scene: TerritoryScene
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
		scene.restore_camera()  # 끝낸 화면 그대로 (C-242)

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
		draw_string_outline(ThemeDB.fallback_font, c + Vector2(r * 0.45, r), str(orders.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color.BLACK)
		draw_string(ThemeDB.fallback_font, c + Vector2(r * 0.45, r), str(orders.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)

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
		parts.append(["%s %d" % [Goods.title(key), int(cost[key])], Color(1.0, 0.45, 0.4) if lack else Color(0.95, 0.92, 0.8)])
	if parts.is_empty():
		parts.append(["무료", Color(0.95, 0.92, 0.8)])
	if short:
		parts.append(["예비로 놓기", Color(1.0, 0.85, 0.45)])
	var gap: String = " · "
	var width: float = 0.0
	for i in parts.size():
		width += font.get_string_size(String(parts[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		if i > 0:
			width += font.get_string_size(gap, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	var at := Vector2(foot.get_center().x - width / 2.0, foot.end.y + 14.0)
	draw_rect(Rect2(at - Vector2(4, 14), Vector2(width + 8, 19)), Color(0.06, 0.05, 0.08, 0.8))
	for i in parts.size():
		if i > 0:
			draw_string(font, at, gap, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.7, 0.7, 0.7))
			at.x += font.get_string_size(gap, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, at, String(parts[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, parts[i][1])
		at.x += font.get_string_size(String(parts[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x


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
	var m: Vector2 = Vector2(scene.terr.map.size())
	_fitted = true
	if m.x > 40 or m.y > 40:
		_fit_px = start_zoom()
		zoom_px = _fit_px
		set_origin(size / 2.0 - MapGrid.to_screen(scene.lord_draw, zoom_px))
		return
	var avail: Vector2 = size - Vector2(80, 190)
	_fit_px = clampf(floorf(minf(avail.x / m.x, avail.y / m.y)), 8.0, 48.0)
	zoom_px = _fit_px
	origin = (size - m * zoom_px) / 2.0 + Vector2(0, 14)
	queue_redraw()

## 지도 한 장 그림 (한 칸 = 1픽셀, 땅 색) — 멀리 볼 때 (C-010).
## 처음 한 번만 통째로 (약 70ms), 그 뒤엔 바뀐 칸(TerritoryLogic.ground_changes)만 다시 칠함
func overview() -> ImageTexture:
	var t: TerritoryLogic = scene.terr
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
	if not levels.has(_fit_px) and scene.terr.map.size().x <= 40:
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
	origin = size / 2.0 - MapGrid.to_screen(cell, zoom_px)
	_clamp()

## 지도가 화면 밖으로 다 나가지 않게 (가장자리 120픽셀은 남김)
func _clamp() -> void:
	var m: Vector2 = Vector2(scene.terr.map.size()) * zoom_px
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
				pan(motion.relative)
		var cell: Vector2i = screen_to_cell(motion.position)
		var pick: Vector2i = demolish_pick(motion.position) if scene.tool_mode == TerritoryScene.Mode.DEMOLISH else Vector2i(-1, -1)
		var on_board: bool = scene.tool_mode == TerritoryScene.Mode.SELECT and board_rect(scene.terr).has_point(motion.position)
		if cell != scene.hover_cell or pick != pick_hover or on_board != board_hover:  # 같은 칸 안에서 움직이면 다시 그릴 필요 없음 (가리키는 나무가 바뀌면 다시)
			scene.hover_cell = cell
			pick_hover = pick
			board_hover = on_board
			if scene.tool_mode == TerritoryScene.Mode.MOVE:
				scene.prompt.text = scene.move_prompt(cell)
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
				scene.on_cell_clicked(screen_to_cell(click.position), MOUSE_BUTTON_RIGHT)
		accept_event()
		return
	# 치울 곳 끌기 (C-153): 누른 칸 → 뗀 칸 사각형. 같은 칸이면 그냥 클릭
	if click.button_index == MOUSE_BUTTON_LEFT and scene.tool_mode == TerritoryScene.Mode.DEMOLISH:
		var spot: Vector2i = screen_to_cell(click.position)
		var aim: Vector2i = demolish_pick(click.position)  # 클릭은 보이는 나무 · 돌 그림도 고름 (C-234). 끌기 사각형은 칸 기준
		if click.pressed:
			scene.box_from = aim
		elif scene.box_from.x >= 0:
			var start: Vector2i = scene.box_from
			scene.box_from = Vector2i(-1, -1)
			if start == aim or start == spot:
				scene.on_cell_clicked(start, MOUSE_BUTTON_LEFT)
			else:
				scene.clear_box(start, spot)
		queue_redraw()
		accept_event()
		return
	# 도로 (C-040): 누른 칸 → 뗀 칸 직선
	if click.button_index == MOUSE_BUTTON_LEFT and scene.tool_mode == TerritoryScene.Mode.ROAD:
		var at: Vector2i = screen_to_cell(click.position)
		if click.pressed:
			scene.box_from = at
		elif scene.box_from.x >= 0:
			var from: Vector2i = scene.box_from
			scene.box_from = Vector2i(-1, -1)
			scene.finish_road(from, at)
		queue_redraw()
		accept_event()
		return
	if click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var cell: Vector2i = screen_to_cell(click.position)
		if scene.tool_mode == TerritoryScene.Mode.SELECT and research_mark(scene.terr).has_point(click.position) and not _guide_points(global_position + click.position):  # 영주 집 위 느낌표 → 지하실 연구 창
			TownWindows.go_research(scene)
			accept_event()
			return
		# 보이는 사람이 먼저 (C-276): 건물 앞에서 일하는 사람도. 안내 고리가 가리키는 곳은 건물이 먼저
		var who: String = "" if _guide_points(global_position + click.position) else person_pick(click.position)
		if scene.press_day_scene(cell, who):  # 발자국 끝 · 숨어 살던 사람 (C-309)
			accept_event()
			return
		if who != "":
			scene.select_person(who)
			accept_event()
			return
		# 그다음 커서 아래 바닥 칸: 건물·폐허·성·포탈 칸이면 앞 그림이 덮고 있어도 그 칸 (C-008 2장)
		if scene.tool_mode == TerritoryScene.Mode.SELECT and board_rect(scene.terr).has_point(click.position):  # 그림 속 의뢰 게시판 → 의뢰 게시판 창 (C-336)
			scene.select_castle_quests()
			accept_event()
			return
		if scene.tool_mode == TerritoryScene.Mode.SELECT and is_bare(cell):
			# 빈 땅 위의 솟은 그림(지붕·벽, 투명한 곳 빼고)을 누르면 그 건물
			var hit: Vector2i = sprite_cell(click.position)
			if hit.x >= 0:
				cell = hit
		scene.on_cell_clicked(cell, MOUSE_BUTTON_LEFT)
		accept_event()

## 도로 그림 (C-040 · C-083): 한 칸 그림은 RoadArt (카드 그림 · 끄는 동안 그림자와 같음, C-089)
func _draw_roads(t: TerritoryLogic, view: Rect2i) -> void:
	var area: Rect2i = view.grow(1)
	var path: Dictionary = LandArt.trail(t.map, t.stage, t.map.open_sides) if not t.map.land.is_empty() else {}
	var fill := func(r: Rect2, col: Color) -> void: draw_rect(r, col)
	for key: String in t.roads:
		var c: Vector2i = TerritoryLogic.cell_of(key)
		if not area.has_point(c):
			continue
		var kind: String = ClearWork.road_kind(t, c)
		if kind == "dirt":  # 흙길: 영지 앞 오솔길과도 이어짐
			draw_texture_rect(TownGround.dirt(c, func(dir: Vector2i) -> bool: return ClearWork.road_kind(t, c + dir) == kind or path.has(c + dir)), cell_rect(Vector2(c)), false)
			continue
		RoadArt.paint(fill, cell_rect(Vector2(c)), kind, c, func(dir: Vector2i) -> bool: return ClearWork.road_kind(t, c + dir) == kind)

## 끄는 동안 그림자 (C-089): 깔릴 칸 = 고른 도로 반투명 · 못 까는 칸 · 재료 모자란 칸 = 빨강 · 지워질 칸 = 흐린 점선
func _draw_road_preview(t: TerritoryLogic) -> void:
	var cells: Array[Vector2i] = ClearWork.road_line(scene.box_from if scene.box_from.x >= 0 else scene.hover_cell, scene.hover_cell)
	var kind: String = TerritoryTabs.road_kind
	var plan: Dictionary = ClearWork.road_preview(t, cells, kind)
	var ghost := func(r: Rect2, col: Color) -> void: draw_rect(r, Color(col, 0.55))
	for c: Vector2i in cells:
		var rect: Rect2 = cell_rect(Vector2(c), Vector2.ONE)
		match String(plan.get(c, "blocked")):
			"lay":
				var joined := func(dir: Vector2i) -> bool: return cells.has(c + dir) and plan.get(c + dir, "") == "lay"
				if kind == "dirt":
					draw_texture_rect(TownGround.dirt(c, joined), rect, false, Color(1, 1, 1, 0.55))
				else:
					RoadArt.paint(ghost, rect, kind, c, joined)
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
	if scene.tool_mode != TerritoryScene.Mode.SELECT or scene.day_done:
		return ""
	var t: TerritoryLogic = scene.terr
	var cell: Vector2i = screen_to_cell(pos)
	if t.map.portal_rect().has_point(cell) or t.map.bell_rect().has_point(cell) or (t.map.sign_rect().has_point(cell) and t.building_at(cell).is_empty()):
		return ""
	return scene.people.hit(pos, not is_bare(cell) or sprite_cell(pos).x >= 0)  # 지붕 그림이 덮은 빈 땅도: 가려져 흐린 사람은 건물이 먼저

## 안내 고리가 가리키는 자리를 눌렀나 (C-276): 꼭 따라가기 고리 · 처음 안내 고리 (고리는 누르는 순간 먼저 지워져서 누른 프레임으로 봄)
func _guide_points(at: Vector2) -> bool:
	var first: FirstGuide = GameStore.now.first_guide
	return (scene.guide_flow != null and scene.guide_flow.hard_active() and scene.guide_flow.target.has_point(at)) or (first != null and first.pressed_frame == Engine.get_process_frames())

## 고를 것이 없는 땅 칸인가 (건물·폐허·성·포탈이 아님)
func is_bare(cell: Vector2i) -> bool:
	var t: TerritoryLogic = scene.terr
	return t.ground(cell) != "C" and t.building_at(cell).is_empty() and ClearWork.ruin_at(t, cell).is_empty() and not t.map.portal_rect().has_point(cell) and not t.map.bell_rect().has_point(cell)

## 쥔 도구와 가리키는 칸에 맞는 마우스 모양 (C-308)
func tool_look() -> void:
	ToolCursor.setup()
	var t: TerritoryLogic = scene.terr
	var at: Vector2i = scene.hover_cell
	var shape: Control.CursorShape = Control.CURSOR_ARROW
	match scene.tool_mode:
		TerritoryScene.Mode.BUILD:
			shape = ToolCursor.HAMMER if t.place_block_reason(scene.building_now, at) == "" else ToolCursor.NO
		TerritoryScene.Mode.MOVE:
			shape = ToolCursor.HAMMER if t.move_block_reason(scene.move_uid, at) == "" else ToolCursor.NO
		TerritoryScene.Mode.ROAD:
			shape = ToolCursor.SHOVEL if scene.box_from.x >= 0 or String(ClearWork.road_preview(t, [at] as Array[Vector2i], TerritoryTabs.road_kind).get(at, "blocked")) != "blocked" else ToolCursor.NO
		TerritoryScene.Mode.DEMOLISH:
			var aim: Vector2i = pick_hover if pick_hover.x >= 0 else at
			shape = ToolCursor.PICK if scene.box_from.x >= 0 or t.ground(aim) in ["F", "R"] or not t.building_at(aim).is_empty() or not ClearWork.ruin_at(t, aim).is_empty() or ClearWork.road_kind(t, aim) != "" else ToolCursor.NO
	if board_hover and scene.tool_mode == TerritoryScene.Mode.SELECT:  # 영주 집의 의뢰 게시판 (C-336)
		shape = Control.CURSOR_POINTING_HAND
	mouse_default_cursor_shape = shape

## 철거로 끄는 동안 (C-308): 옅은 크림 점선 + 네 모서리. 들어온 것은 저마다 모양대로 테두리 (ring_color), 고른 수는 사람보다 위라 사람 층이 적음. 시작 칸이 이미 치울 곳이면 취소라 회색
func _draw_clear_box() -> void:
	if not clear_box_on():
		return
	var box: Rect2i = box_rect(scene.box_from, scene.hover_cell)
	var r: Rect2 = cell_rect(Vector2(box.position), Vector2(box.size))
	var color: Color = Color(0.85, 0.85, 0.85) if clear_box_cancels() else ShapeRing.AIMED
	var dot: float = art_scale()
	draw_rect(r, Color(color, 0.1))
	for side: Array in [[r.position, Vector2(r.end.x, r.position.y)], [Vector2(r.end.x, r.position.y), r.end], [r.end, Vector2(r.position.x, r.end.y)], [Vector2(r.position.x, r.end.y), r.position]]:
		draw_dashed_line(side[0], side[1], Color(color, 0.75), dot, dot * 4.0)
	for rim: float in [dot, 0.0]:  # 모서리 넷: 어두운 테 먼저
		for c: Array in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
			var at: Vector2 = (c[0] as Vector2) - Vector2(c[1], c[2]) * dot
			for arm: Vector2 in [Vector2(10, 3), Vector2(3, 10)]:
				draw_rect(Rect2(at, arm * Vector2(c[1], c[2]) * dot).abs().grow(rim), MARK_DARK if rim > 0.0 else color)


## 지금 철거로 끄는 중인가 · 그 끌기가 「취소」인가
func clear_box_on() -> bool:
	return scene.tool_mode == TerritoryScene.Mode.DEMOLISH and scene.box_from.x >= 0 and scene.hover_cell.x >= 0 and scene.box_from != scene.hover_cell


func clear_box_cancels() -> bool:
	return not ClearWork.clear_job_at(scene.terr, scene.box_from).is_empty()


## 솟는 것 하나의 테두리 색 (ShapeRing): 고른 건물 · 영주 집 · 폐허 노랑, 철거로 가리키거나 끌어서 고른 것 크림, 치울 곳으로 표시한 것 노랑. 없으면 투명
func ring_color(t: TerritoryLogic, it: Dictionary) -> Color:
	match String(it.kind):
		"building":
			return ShapeRing.PICKED if int(it.b.uid) == scene.selected_uid else ShapeRing.NONE
		"castle":
			return ShapeRing.PICKED if scene.castle_selected else ShapeRing.NONE
		"object", "ruin":
			pass
		_:
			return ShapeRing.NONE
	if String(it.kind) == "ruin" and scene.selected_ruin == String(it.ruin.id):
		return ShapeRing.PICKED
	if scene.tool_mode != TerritoryScene.Mode.DEMOLISH and t.clear_jobs.is_empty():
		return ShapeRing.NONE
	var body := Rect2i(Vector2i(it.pos), Vector2i(it.size))
	var cell: Vector2i = body.position
	if String(it.kind) == "object":  # 반만 남은 나무: 남은 칸으로 봄 (C-234)
		for q: Vector2i in [cell, cell + Vector2i(1, 0), cell + Vector2i(0, 1), cell + Vector2i(1, 1)]:
			if t.ground(q) in ["F", "R"]:
				cell = q
				break
	var marked: bool = not ClearWork.clear_job_at(t, cell).is_empty()
	if scene.tool_mode == TerritoryScene.Mode.DEMOLISH:
		if clear_box_on():
			if marked == clear_box_cancels() and box_rect(scene.box_from, scene.hover_cell).intersects(body):
				return ShapeRing.AIMED
		elif body.has_point(pick_hover if pick_hover.x >= 0 else scene.hover_cell):
			return ShapeRing.AIMED
	return ShapeRing.MARKED if marked else ShapeRing.NONE


## 철거 도구가 고르는 칸 (C-234): 누른 칸에 치울 것 · 건물이 없으면 그 자리를 덮은 맨 앞 나무 · 돌 그림 (투명한 곳은 통과)
func demolish_pick(pos: Vector2) -> Vector2i:
	var cell: Vector2i = screen_to_cell(pos)
	var t: TerritoryLogic = scene.terr
	if t.ground(cell) in ["F", "R"] or not t.building_at(cell).is_empty() or not ClearWork.ruin_at(t, cell).is_empty():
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
	var path: Dictionary = LandArt.trail(t.map, t.stage, t.map.open_sides)
	var area: Rect2i = view.grow(1)
	for c: Vector2i in path:
		if area.has_point(c) and t.base_ground(c) in [".", "P"] and (fx.is_empty() or veil(t, c, fx) < 1.0):
			draw_texture_rect(TownGround.dirt(c, func(dir: Vector2i) -> bool: return path.has(c + dir) or ClearWork.road_kind(t, c + dir) == "dirt"), cell_rect(Vector2(c)), false)

func _draw_forest(t: TerritoryLogic) -> void:
	var tex: Texture2D = LandArt.forest(t.map, t.stage, t.map.open_sides)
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

## 이 연출에서 새로 열리는 칸인가 (승급 · 2막에 얻은 땅 쪽)
static func is_new(t: TerritoryLogic, cell: Vector2i, fx: Dictionary) -> bool:
	return t.map.opens(cell, t.stage) and not t.map.opens(cell, int(fx.from), fx.get("sides", []))

## 아직 숲으로 덮인 정도 (1 = 그대로 숲, 0 = 다 열림). 새로 열리는 칸만
static func veil(t: TerritoryLogic, cell: Vector2i, fx: Dictionary) -> float:
	if not is_new(t, cell, fx):
		return 0.0
	return 1.0 - clampf((wave_at(fx) - wave_distance(t, Vector2(cell))) / WAVE_SOFT, 0.0, 1.0)

## 승급 연출 (C-308): 옛 숲 바닥 — 새로 열리는 칸에 veil 투명도로 (솟는 그림들보다 먼저). 아직 안 열리는 바깥 숲은 옛 그림이 새 그림 위에서 서서히 사라짐
func _draw_old_forest(t: TerritoryLogic, fx: Dictionary, view: Rect2i) -> void:
	var floor_tex: Texture2D = fx.get("floor")
	var old: Texture2D = LandArt.forest(t.map, int(fx.from), fx.get("sides", []))
	var size_px := Vector2(LandArt.CELL, LandArt.CELL)
	var map_size: Vector2i = t.map.size()
	var fade: float = 1.0 - float(fx.t)
	for y in range(maxi(view.position.y, -LandArt.EDGE), mini(view.end.y, map_size.y + LandArt.EDGE)):
		for x in range(maxi(view.position.x, -LandArt.EDGE), mini(view.end.x, map_size.x + LandArt.EDGE)):
			var cell := Vector2i(x, y)
			var region := Rect2(Vector2(cell + Vector2i.ONE * LandArt.EDGE) * LandArt.CELL, size_px)
			if is_new(t, cell, fx):
				var v: float = veil(t, cell, fx)
				if v > 0.0 and floor_tex != null:
					draw_texture_rect_region(floor_tex, cell_rect(Vector2(cell)), region, Color(1, 1, 1, v))
			elif fade > 0.0 and old != null and not t.map.opens(cell, t.stage):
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
			if not is_new(t, cell, fx):
				continue
			var v: float = veil(t, cell, fx)
			if v > 0.0 and v < 1.0:
				draw_rect(cell_rect(Vector2(cell)), Color(1.0, 0.9, 0.6, 0.4 * sin(v * PI)))
	if bool(fx.get("ring", true)) and float(fx.t) > 0.0 and float(fx.t) < 1.0:
		var center: Vector2 = cell_to_screen(t.castle_center())
		var r: float = wave_at(fx) * zoom_px
		var ring: PackedVector2Array = []
		for i in 65:
			ring.append(center + Vector2(cos(TAU * i / 64.0) * WAVE_WIDE, sin(TAU * i / 64.0)) * r)
		draw_polyline(ring, Color(1.0, 0.88, 0.6, 0.8 * (1.0 - float(fx.t))), maxf(zoom_px * 0.25, 2.0), true)

## 건물 그림: 성의 포탈은 1레벨이면 부서짐 · 꺼짐 · 켜짐 (C-335), 다 지은 건물은 레벨마다 (C-329)
static func _building_tex(t: TerritoryLogic, b: Dictionary) -> Texture2D:
	var level: int = int(b.get("level", 1))
	if b.id == "portal" and t.old_gate and level == 1:
		return PixelArt.td_building(PortalSide.gate_art(t, b))
	return PixelArt.td_map(PixelArt.art_id(b), level) if b.days_left == 0 else PixelArt.td_of(b)

## 영주 집 그림: 1단계 큰 집 (manor) · 2단계 작은 돌성 (castle) · 3단계 밤의 성 (castle_3, C-308)
static func lord_house_art(t: TerritoryLogic, stage: int = 0) -> String:
	return HouseBuildFx.art(stage if stage > 0 else t.stage, t.quest_board.is_up())  # 게시판이 붙었으면 「_board」 (C-336)

## 영주 집 그림 속 의뢰 게시판의 화면 네모 (C-336, 없으면 빈 네모): 그림 도트 자리 × 지도 배율. 3단계 그림은 바닥보다 넓어 칸으로 재면 안 맞음
func board_rect(t: TerritoryLogic) -> Rect2:
	var art: String = lord_house_art(t)
	var tex: Texture2D = PixelArt.td_building(art)
	if tex == null or not HouseBuildFx.BOARD_BOX.has(art):
		return Rect2()
	var castle: Rect2i = t.map.castle_rect()
	var box: Rect2 = HouseBuildFx.BOARD_BOX[art]
	return Rect2(sprite_rect(tex, Vector2(castle.position), Vector2(castle.size)).position + box.position * art_scale(), box.size * art_scale())

## 영주 집 위 느낌표 자리 (연구대가 부를 때, 없으면 빈 네모): 그림은 PeopleLayer가 매 프레임 그림
func research_mark(t: TerritoryLogic) -> Rect2:
	if not t.research.calls(t) or scene.day_done or is_instance_valid(scene.map_scene):
		return Rect2()
	var tex: Texture2D = PixelArt.td_building(lord_house_art(t))
	var castle: Rect2i = t.map.castle_rect()
	var house: Rect2 = sprite_rect(tex, Vector2(castle.position), Vector2(castle.size)) if tex != null else cell_rect(Vector2(castle.position), Vector2(castle.size))
	var half: float = maxf(cell_size() * RESEARCH_MARK, 14.0)
	return Rect2(Vector2(house.get_center().x - half, house.position.y - half * 2.2), Vector2.ONE * half * 2.0)

## 그 느낌표의 반지름 (칸)
const RESEARCH_MARK: float = 0.7

## 마우스가 그 게시판 위에 있나 (고르기 도구일 때만)
var board_hover: bool = false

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
	var t: TerritoryLogic = scene.terr
	var map_size: Vector2i = t.map.size()
	var view: Rect2i = _visible_cells()
	var s: float = art_scale()
	sprites.clear()
	# 1. 땅: 분지 밖은 어두운 숲 바닥, 안은 16×16 타일 (그림이 없으면 색 네모)
	var dark: Texture2D = PixelArt.td("tiles", "forest_floor")
	var far: bool = zoom_px < OVERVIEW_BELOW
	_draw_ground(t, map_size, view, dark, far)
	# 1-1. 도로 (C-040): 흙길 + 이웃 도로 쪽은 테두리 없이 이어짐
	var fx: Dictionary = scene.land_fx
	_draw_road_tiles(t, view, far, fx)
	# 2. 솟는 것 목록 (아래 줄일수록 나중에)
	var items: Array[Dictionary] = []
	_gather_items(t, map_size, view, far, fx, items)
	var castle: Rect2i = t.map.castle_rect()
	# 그림 자리를 먼저 정해 두고 (가림 판정), 커서가 가리키는 칸(또는 지을 자리)을 덮는 앞 그림은 반투명
	for it in items:
		it.rect = _item_rect(it)
		if String(it.kind) in ["crossroad", "bell"] and not fx.is_empty():  # 위에서 내려와 쿵 섬
			it.rect.position.y -= (1.0 - Tween.interpolate_value(0.0, 1.0, float(fx.cross), 1.0, Tween.TRANS_BOUNCE, Tween.EASE_OUT)) * zoom_px * 6.0
	var focus := Rect2()
	var moving: Dictionary = t.by_uid(scene.move_uid) if scene.tool_mode == TerritoryScene.Mode.MOVE else {}
	if scene.tool_mode == TerritoryScene.Mode.BUILD and scene.hover_cell.x >= 0:
		focus = Rect2(Vector2(scene.hover_cell), Vector2(TerritoryLogic.building_data(scene.building_now).size))
	elif not moving.is_empty() and scene.hover_cell.x >= 0:
		focus = Rect2(Vector2(scene.hover_cell), Vector2(TerritoryLogic.building_data(moving.id).size))
	elif scene.hover_cell.x >= 0 and scene.hover_cell.y >= 0:
		focus = Rect2(Vector2(scene.hover_cell), Vector2.ONE)
	var focus_screen := cell_rect(focus.position, focus.size)
	var tags: Array[Array] = []
	if not far:
		_draw_shadows(t, items, fx)
	_draw_items(t, s, fx, items, focus, moving, focus_screen, tags)
	if not fx.is_empty() and not far:
		_draw_reveal(t, fx, view)
	_draw_picked(t)
	_draw_previews(t, moving)
	# 6. 글자 (맨 위)
	for tag in tags:
		_tag(tag[0], tag[1], tag[2])


## 솟은 것마다 그림자 (모두 같은 쪽으로): 그림들보다 먼저 한 번에 그려서 앞뒤 그림을 덮지 않음
func _draw_shadows(t: TerritoryLogic, items: Array[Dictionary], fx: Dictionary) -> void:
	var s: float = art_scale()
	for it: Dictionary in items:
		var kind: String = String(it.kind)
		var alpha: float = 1.0
		if kind == "sink" or (kind == "ruin" and bool((it.ruin as Dictionary).get("plot", false))):
			continue
		if kind == "building":
			if TownGround.FLAT.has(String(it.b.id)):
				continue
			alpha = 1.0 if int(it.b.days_left) == 0 else 0.4
		if not fx.is_empty():
			if kind in ["castle", "crossroad", "bell"]:
				continue
			alpha *= 1.0 - veil(t, Vector2i(it.pos), fx)
		TownGround.shadow(self, it.tex, it.rect, (4.0 if kind in ["object", "crossroad", "bell"] else 7.0) * s, alpha)


## 땅 칸: 멀리 보면 지도 한 장 그림, 가까우면 칸마다
func _draw_ground(t: TerritoryLogic, map_size: Vector2i, view: Rect2i, dark: Texture2D, far: bool) -> void:
	if far:  # 멀리: 지도 밖은 검게, 안은 지도 한 장 그림 (C-010)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.04, 0.05))
		draw_texture_rect(overview(), cell_rect(Vector2.ZERO, Vector2(map_size)), false)
	var grass: Texture2D = TownGround.grass()
	if grass != null and not far:
		var first := Vector2i((Vector2(view.position) / TownGround.PATCH).floor())
		var last := Vector2i((Vector2(view.end) / TownGround.PATCH).floor())
		for y in range(first.y, last.y + 1):
			for x in range(first.x, last.x + 1):
				draw_texture_rect(grass, cell_rect(Vector2(x, y) * TownGround.PATCH, Vector2.ONE * TownGround.PATCH), false)
	for y in range(maxi(view.position.y, -OUTSIDE), mini(view.end.y, map_size.y + OUTSIDE)) if not far else []:
		for x in range(maxi(view.position.x, -OUTSIDE), mini(view.end.x, map_size.x + OUTSIDE)):
			var cell := Vector2i(x, y)
			var rect := cell_rect(Vector2(cell))
			var ch: String = t.base_ground(cell) if x >= 0 and y >= 0 and x < map_size.x and y < map_size.y else "#"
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
			if grass != null and (not PixelArt.TD_GROUND.has(ch) or (ch in ["F", "R"] and not t.map.land.is_empty())):  # 풀밭은 위에서 한 장으로. 폐허 지도는 나무 · 돌 밑도 풀 (C-210)
				continue
			var tex: Texture2D = PixelArt.td_ground(ch, cell)
			if tex != null:
				draw_texture_rect(tex, rect, false, Color(0.75, 0.85, 1.0) if ch == "I" else Color.WHITE)
			else:
				draw_rect(rect, TerritoryScene.GROUND_COLORS.get(ch, Color.BLACK))


## 도로 (C-040): 흙길 · 나무길 · 돌길, 이웃 도로 쪽은 테두리 없이
func _draw_road_tiles(t: TerritoryLogic, view: Rect2i, far: bool, fx: Dictionary) -> void:
	if not far:
		for b: Dictionary in t.buildings:  # 문 앞 닳은 흙
			var wide: Vector2i = TerritoryLogic.building_data(b.id).size
			if b.days_left == 0 and not TownGround.FLAT.has(String(b.id)) and view.intersects(Rect2i(b.pos, wide + Vector2i.ONE)):
				var worn: Texture2D = TownGround.door(wide.x, int(b.uid))
				var half: Vector2 = Vector2(worn.get_size()) / TownGround.CELL / 2.0
				draw_texture_rect(worn, cell_rect(Vector2(b.pos.x + wide.x / 2.0, b.pos.y + wide.y) - half, half * 2.0), false)
		if not t.map.land.is_empty():
			_draw_trail(t, view, fx)
		_draw_roads(t, view)
		var yard: Texture2D = FallenLand.yard(t)  # 앞마당 (돌 광장)은 깐 도로보다 나중에: 도로가 광장 밑으로 들어감 (C-346)
		var yard_alpha: float = FallenLand.yard_alpha(fx)
		if yard != null and yard_alpha > 0.0:
			var home: Rect2i = t.map.castle_rect()
			draw_texture_rect(yard, cell_rect(Vector2(home.position.x + home.size.x / 2.0, home.end.y) - FallenLand.YARD_FOOT / FallenLand.CELL, yard.get_size() / FallenLand.CELL), false, Color(1, 1, 1, yard_alpha))
		for thing: Dictionary in FallenLand.things(t):  # 몰락한 마을의 흔적: 날마다 조금씩 치워짐
			if view.intersects(Rect2i(thing.cell, Vector2i((thing.size as Vector2).ceil()))):
				draw_texture_rect(thing.tex, cell_rect(Vector2(thing.cell), thing.size), false)
		if not t.map.land.is_empty():
			_draw_forest(t)
			if not fx.is_empty():
				_draw_old_forest(t, fx, view)


## 솟는 것 목록 (나무 · 바위 · 성 · 갈림길 · 폐허 · 건물)을 items에
func _gather_items(t: TerritoryLogic, map_size: Vector2i, view: Rect2i, far: bool, fx: Dictionary, items: Array[Dictionary]) -> void:
	if not fx.is_empty() and not far:  # 승급 연출 (C-308): 꺼지는 숲 나무도 줄 순서대로 (건물 · 진짜 나무와 앞뒤가 맞게)
		var near: Rect2i = view.grow(4)
		for tree: Dictionary in fx.get("sinks", []):
			var tcell: Vector2i = tree.cell
			if near.has_point(tcell):
				items.append({"key": MapGrid.sort_key(tcell.y + 2, tcell.x), "kind": "sink", "pos": Vector2(tcell), "size": Vector2(2, 2), "cell": Vector2i(-1, -1), "tree": tree, "tex": PixelArt.td_object(String(tree.tex))})
	for y in range(maxi(view.position.y - 1, 0), mini(view.end.y, map_size.y)) if not far else []:  # 한 칸 위 · 왼쪽까지 (2×2 나무가 화면 끝에서 갑자기 사라지지 않게)
		for x in range(maxi(view.position.x - 1, 0), mini(view.end.x, map_size.x)):
			var ch: String = t.base_ground(Vector2i(x, y))
			if (ch == "F" or ch == "R") and PeopleLayer.object_anchor(t, Vector2i(x, y), ch):  # C-178: 나무 · 바위 그림이 2배라 2×2 칸마다 하나
				var base := Vector2i(x - posmod(x, 2), y - posmod(y, 2))  # 그림 · 자리는 짝수 2×2칸 기준 (반만 남은 나무도 그대로, C-234)
				items.append({"key": MapGrid.sort_key(base.y + 2, base.x), "kind": "object", "pos": Vector2(base), "size": Vector2(2, 2), "cell": Vector2i(-1, -1), "thing": base,
					"tex": LandArt.rock_art(t.map, base) if ch != "F" else PixelArt.td_object(LandArt.tree_name(base)), "vein": ch == "I", "shrink": 1.0})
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
			"cell": bell.position, "tex": PixelArt.td_object("gate_bell_%d" % scene.bell.frame()), "fallback": Color(0.95, 0.75, 0.3)})
	elif portal.size != Vector2i.ZERO and not t.map.walled:  # 옛 성벽 지도는 성문이 포탈 (땅 그림, _wall_tile)
		items.append({"key": MapGrid.sort_key(portal.end.y, portal.position.x), "kind": "portal", "pos": Vector2(portal.position), "size": Vector2(portal.size),
			"cell": portal.position, "tex": PixelArt.td_building("portal_lit" if scene.gate_lit() else "portal"),
			"fallback": Color(0.55, 0.3, 0.85) if scene.gate_lit() else Color(0.35, 0.3, 0.4)})
	for r: Dictionary in t.map.ruins:
		if r.building == "" or t.cleared_ruins.has(r.id):
			continue
		var rsize: Vector2i = ClearWork.ruin_size(r)
		var rtex: Texture2D = PixelArt.texture("td/fallen", "house") if r.get("plot", false) else PixelArt.td_building(String(r.get("art", "ruin")))  # 헐린 집터 (C-343)
		items.append({"key": MapGrid.sort_key(r.y + rsize.y, r.x), "kind": "ruin", "ruin": r, "pos": Vector2(r.x, r.y), "size": Vector2(rsize),
			"cell": Vector2i(r.x, r.y), "tex": rtex, "fallback": Color(0.3, 0.27, 0.24)})
	for b in t.buildings:
		var bsize: Vector2i = TerritoryLogic.building_data(b.id).size
		items.append({"key": MapGrid.sort_key(b.pos.y + bsize.y, b.pos.x), "kind": "building", "b": b, "pos": Vector2(b.pos), "size": Vector2(bsize),
			"cell": b.pos, "tex": _building_tex(t, b), "fallback": Color(0.6, 0.45, 0.25) if b.days_left == 0 else Color(0.4, 0.35, 0.3, 0.7)})
	items.sort_custom(func(a: Dictionary, c: Dictionary) -> bool: return a.key < c.key)


## 솟는 것을 아래 줄일수록 나중에 그림. 가리는 앞 그림은 반투명, 글자는 tags에
func _draw_items(t: TerritoryLogic, s: float, fx: Dictionary, items: Array[Dictionary], focus: Rect2, moving: Dictionary, focus_screen: Rect2, tags: Array[Array]) -> void:
	for it in items:
		if String(it.kind) == "sink":  # 꺼지는 숲 나무 (C-308): 그림만, 누르는 것 아님
			_draw_sink(it, fx)
			continue
		var entry: Dictionary = {"rect": it.rect, "key": it.key, "foot": Rect2(it.pos, it.size), "cell": it.cell, "tex": it.tex, "thing": it.get("thing", Vector2i(-1, -1)), "solid": String(it.kind) != "building" or int(it.b.days_left) == 0, "open": String(it.kind) == "building" and String(it.b.id) == "training_yard"}
		var row: float = -1.0 if bool(entry.open) else (entry.foot as Rect2).end.y  # 뒤에 선 사람 둘레가 뚫리는 그림 (BodyHole). 바닥만 있는 마당은 아님
		var alpha: float = 1.0
		if focus.size != Vector2.ZERO and covers(entry, focus, focus_screen):
			alpha = SEE_THROUGH
		var hidden: float = veil(t, Vector2i(it.pos), fx) if not fx.is_empty() and String(it.kind) in ["object", "ruin"] else 0.0  # 승급 연출: 빛이 아직 안 닿은 정도
		ShapeRing.draw(self, it.tex, it.rect, ring_color(t, it), s)
		match String(it.kind):
			"object":
				if it.tex != null:
					if hidden > 0.0 and (it.thing as Vector2i).x >= 0 and t.base_ground(it.thing) == "F":  # 진짜 나무는 남음: 어두운 색 → 제 색 (C-308)
						var lit: float = lerpf(1.0, REAL_TREE_DARK, hidden)
						BodyHole.paint(self, it.tex, it.rect, Color(lit * 0.9, lit, minf(lit * 1.15, 1.0), alpha), row)
					else:  # 돌 · 무너진 담: 위의 숲 나무가 꺼지면서 드러남
						BodyHole.paint(self, it.tex, it.rect, Color(0.55, 0.75, 1.0, alpha * (1.0 - hidden)) if it.get("vein", false) else Color(1, 1, 1, alpha * (1.0 - hidden)), row)
			"building":
				var b: Dictionary = it.b
				var data: BuildingData = TerritoryLogic.building_data(b.id)
				if not moving.is_empty() and b.uid == moving.uid:
					alpha = minf(alpha, 0.4)  # 옮기는 중인 원래 건물은 반투명 (C-072)
				var tint := Color.WHITE
				tint.a = (1.0 if b.days_left == 0 else (0.3 if t.is_pending_site(b) else 0.5)) * alpha
				_draw_item(it, tint, row)  # 예비 현장은 더 흐리게 (C-081)
				if b.days_left == 0 and not scene.dark_homes.has(int(b.uid)):
					NightLights.draw(self, it.tex, it.rect, tint.a, row)  # 밤 창 불빛 (모두 잠든 집은 꺼짐)
				elif scene.shut_homes.has(int(b.uid)):
					NightLights.snuff(self, it.tex, it.rect, tint.a, row)
				if b.days_left == 0:
					VillageMood.home(self, RulePath.of(t), it.tex, it.rect, tint, row)  # 자애 열린 덧창 · 공포 마늘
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
				var selected: bool = b.uid == scene.selected_uid
				var hovered: bool = Rect2i(b.pos, data.size).has_point(scene.hover_cell)
				var label: String = t.home_name(b) if selected or hovered or it.tex == null else ""
				var badge: String = " (예비)" if t.is_pending_site(b) else " (%d초)" % t.build_minutes_left(b) if b.days_left > 0 else (" Lv%d" % b.get("level", 1) if data.max_level > 1 and b.get("level", 1) > 1 else "")
				if label + badge != "":
					tags.append([rect.position + Vector2(1, 1), (label + badge).strip_edges(), Color.WHITE])
				if b.id == "smithy" and not t.is_build_site(b) and not t.orders.is_empty():  # 대장간 제작 중 (C-273): 영주 집 위 연구 막대와 같은 모양
					_draw_order_badge(t.orders, _draw_work_bar(rect, SmithyWork.order_progress(t, scene.order_end())))
			"ruin":
				var r: Dictionary = it.ruin
				_draw_item(it, Color(1, 1, 1, alpha * (1.0 - hidden)), row)
				var plot: bool = r.get("plot", false)  # 헐린 집터는 뒤질 것이 없으니 「(빈)」도 없음 (C-343)
				var mark: String = "" if plot or ClearWork.searches_left(t, r.id) > 0 else " (빈)"
				if scene.selected_ruin == r.id or mark != "" or Rect2i(Vector2i(r.x, r.y), Vector2i(it.size)).has_point(scene.hover_cell):
					tags.append([(it.rect as Rect2).position + Vector2(1, 1), String(r.name) if plot else "폐허" + mark, Color(0.9, 0.85, 0.75)])
			"crossroad":
				if fx.is_empty() or float(fx.cross) > 0.0:
					var lit := Color(1, 1, 1, alpha)
					if it.size == TerritoryScene.SIGN_CELLS and scene.departure_shown():  # 나갈 시간: 이정표는 밤 색을 되돌려 제 색으로 (C-253)
						var sky: Color = modulate
						lit = Color(1.0 / maxf(sky.r, 0.2), 1.0 / maxf(sky.g, 0.2), 1.0 / maxf(sky.b, 0.2), alpha)
					_draw_item(it, lit, row)
				if it.tex != null and it.size.x > 2.0 and (t.map.portal_rect().has_point(scene.hover_cell) or (t.map.sign_rect().has_point(scene.hover_cell) and t.building_at(scene.hover_cell).is_empty())):
					tags.append([(it.rect as Rect2).position + Vector2(1, -12), "갈림길 → 밤 사냥", Color(1.0, 0.88, 0.6)])
			"bell":
				if fx.is_empty() or float(fx.cross) > 0.0:
					_draw_item(it, Color(1, 1, 1, alpha), row)
				if t.map.bell_rect().has_point(scene.hover_cell) and t.gate.waiting() == 0:  # 기다리는 사람이 있으면 사람 층이 이름표를 늘 띄움
					tags.append([(it.rect as Rect2).position + Vector2(1, -12), "면접 종 (기다리는 사람 없음)", Color(1.0, 0.88, 0.6)])
			"portal":
				_draw_item(it, Color(1, 1, 1, alpha), row)
				if Rect2(it.pos, it.size).has_point(Vector2(scene.hover_cell)):
					tags.append([(it.rect as Rect2).position + Vector2(1, 1), "포탈 → 사냥 맵", Color(0.85, 0.75, 1.0)])
			"castle":
				var build: float = float(fx.get("house", 1.0)) if not fx.is_empty() else 1.0
				if build > 0.0 and build < 1.0:  # 승급 연출 (C-308): 비계 → 헐기 → 쌓기. 짓는 동안 창 불빛 · 연구 막대는 숨김
					HouseBuildFx.draw(self, PixelArt.td_building(lord_house_art(t, int(fx.from))), it.tex, cell_rect(it.pos, it.size), s, build, alpha)
					if HouseBuildFx.lights_on(build):
						NightLights.draw(self, it.tex, it.rect, alpha)
					sprites.append(entry)
					continue
				_draw_item(it, Color(1, 1, 1, alpha), row)
				NightLights.draw(self, it.tex, it.rect, alpha, row)  # 밤 창 불빛
				if board_hover and scene.tool_mode == TerritoryScene.Mode.SELECT:  # 눌리는 표시 (C-336): 게시판 테두리 + 이름표
					var board: Rect2 = board_rect(t)
					draw_rect(board, Color(1.0, 0.85, 0.3, 0.9), false, 2.0)
					tags.append([board.position + Vector2(1, -15), "의뢰 게시판", Color(1.0, 0.88, 0.6)])
				if it.tex != null:
					VillageMood.gift(self, RulePath.of(t), it.rect, (it.rect as Rect2).size.x / (it.tex as Texture2D).get_width(), alpha)
				if t.research.current != "":  # 지하 연구 중 (C-154): 영주 집 위 작은 진행 막대
					_draw_research_badge(ResearchLogic.data(t.research.current), _draw_work_bar(it.rect, t.research.progress()))
		sprites.append(entry)


## 고른 것 테두리 (바닥 사각형, 그림 위에)
func _draw_picked(t: TerritoryLogic) -> void:
	if scene.storage_overlay_on():
		_draw_storage_overlay(t)


## 지을 자리 · 옮길 자리 · 철거 · 도로 줄의 그림자
func _draw_previews(t: TerritoryLogic, moving: Dictionary) -> void:
	# 5. 지을 자리 미리 보기: 바닥 (초록·빨강) + 반투명 건물
	if scene.tool_mode == TerritoryScene.Mode.BUILD and scene.hover_cell.x >= 0:
		var data: BuildingData = TerritoryLogic.building_data(scene.building_now)
		var ok: bool = t.place_block_reason(scene.building_now, scene.hover_cell) == ""
		draw_rect(cell_rect(Vector2(scene.hover_cell), Vector2(data.size)), Color(0.3, 1.0, 0.4, 0.35) if ok else Color(1.0, 0.3, 0.3, 0.45))
		var tex: Texture2D = PixelArt.td_building(data.id)
		if tex != null:
			draw_texture_rect(tex, sprite_rect(tex, Vector2(scene.hover_cell), Vector2(data.size)), false, Color(1, 1, 1, 0.55))
		if ok:
			_draw_cost_line(t, data, cell_rect(Vector2(scene.hover_cell), Vector2(data.size)))
	# 5-0. 옮길 자리 미리 보기 (C-072): 짓기와 같은 그림자 (초록 · 빨강)
	if not moving.is_empty() and scene.hover_cell.x >= 0:
		var mdata: BuildingData = TerritoryLogic.building_data(moving.id)
		var mok: bool = t.move_block_reason(int(moving.uid), scene.hover_cell) == ""
		draw_rect(cell_rect(Vector2(scene.hover_cell), Vector2(mdata.size)), Color(0.3, 1.0, 0.4, 0.35) if mok else Color(1.0, 0.3, 0.3, 0.45))
		var mtex: Texture2D = PixelArt.td_of(moving)  # 지금 단계 모습으로 (C-251)
		if mtex != null:
			draw_texture_rect(mtex, sprite_rect(mtex, Vector2(scene.hover_cell), Vector2(mdata.size)), false, Color(1, 1, 1, 0.55))
	_draw_clear_box()  # 5-1. 철거로 끄는 네모. 가리킨 것 · 고른 것 표시는 저마다의 테두리 (ring_color)
	# 5-2. 도로 줄 그림자 (C-040 · C-089)
	if scene.tool_mode == TerritoryScene.Mode.ROAD and scene.hover_cell.x >= 0:
		_draw_road_preview(t)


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
func _draw_item(it: Dictionary, tint: Color, row: float) -> void:
	if it.tex == null:
		draw_rect(it.rect, it.fallback * tint)  # 색 · 투명도 둘 다 곱함 (흰색이면 그대로)
	else:
		BodyHole.paint(self, it.tex, it.rect, tint, row)

## 그림 위에 읽히게: 검은 바탕 + 작은 글자
func _tag(pos: Vector2, text: String, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_rect(Rect2(pos, Vector2(w + 4, 17)), Color(0, 0, 0, 0.6))
	draw_string(font, pos + Vector2(2, 13), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, color)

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
			var text: String = {"full": "창고 가득", "input": "원료 없음", "held": "공사 몫 남김", "order": "다 채움" if lg.is_keep(b) and lg.keep_of(out_res) > 0 else "주문 끝"}.get(stop, "%s %d/%d" % [Goods.title(out_res), lg.stock(out_res), lg.capacity(out_res)])
			lines.append([out_res, text, Color(1.0, 0.65, 0.3) if stop != "" else Color.WHITE])
		if lines.is_empty():
			continue
		var top: Vector2 = cell_to_screen(Vector2(b.pos) + Vector2(float(data.size.x) / 2.0, 0.0))
		var w: float = 0.0
		for line: Array in lines:
			w = maxf(w, font.get_string_size(String(line[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
		var box := Rect2(top - Vector2((w + 24.0) / 2.0, 18.0 * lines.size() + 8.0), Vector2(w + 24.0, 18.0 * lines.size() + 4.0))
		draw_rect(box, Color(0.06, 0.05, 0.08, 0.85))
		draw_rect(box, Color(0.85, 0.7, 0.35, 0.8), false, 1.0)
		for i in lines.size():
			var y: float = box.position.y + 2.0 + 18.0 * i
			var tex: Texture2D = PixelArt.icon(String(lines[i][0])) if String(lines[i][0]) != "" else null
			if tex != null:
				draw_texture_rect(tex, Rect2(box.position.x + 3.0, y, 14.0, 14.0), false)
			draw_string(font, Vector2(box.position.x + 20.0, y + 13.0), String(lines[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, lines[i][2])


