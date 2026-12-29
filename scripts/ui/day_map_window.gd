class_name DayMapWindow
extends "res://scripts/field/night_map_scene.gd"
## 낮에 보는 밤의 땅 지도 (C-222, screens.md 「낮 지도 창」): 시계 상자의 「지도 (M)」. 밤 지도 화면의 그리기를 그대로 쓰고 이동 · 행동만 뺀 것.
## 길 · 강한 몹 · 포탈 거점 · 흔적처럼 이미 정해진 것만 보임 (무작위 무리는 밤마다 새로). 런 · 영지는 아무것도 바꾸지 않음.
## 재료를 하나 받으면 (C-318, 연구 창의 빨간 재료) 그 재료를 얻는 칸에 청록 고리, 나머지 칸은 흐리게.
## 끌기 · WASD · 화살표 = 옮겨 보기 · 휠 = 확대 (마우스 자리 기준, 밤 지도와 같은 함수 C-309) · M · Esc · ✕ = 닫기

signal closed

const LEGEND: String = "♛ 강적 (빨강 = 지금 싸울 수 있음 · 회색 = 잠김)   ⬢ 포탈 거점 (보라 = 열림)   ⬟ 핵심부   👣 흔적이 있는 쪽\n주황 점선 = 하룻밤에 다녀올 수 있는 끝   ·   보통 무리 · 보물은 밤마다 바뀌어 나가야 보입니다"
## 1막 원일 때: 핵심부 · 흔적은 원 바깥이라 뺌
const RING_LEGEND: String = "♛ 강적 (빨강 = 지금 싸울 수 있음 · 회색 = 잠김)   ⬢ 포탈 거점 (보라 = 열림)\n주황 점선 = 하룻밤에 다녀올 수 있는 끝   ·   보통 무리 · 보물은 밤마다 바뀌어 나가야 보입니다"
## 재료 지도 (C-318)
const MARK_LEGEND: String = "◎ 잘 나오는 칸   ◌ 나올 수 있는 칸 (밤마다 바뀜)   ·   주황 점선 = 하룻밤에 다녀올 수 있는 끝"
const MARK_COLOR: Color = Color("5fb59a")
const DIM_ALPHA: float = 0.45
## 고리 반지름의 최소 (px)
const MARK_MIN_RADIUS: float = 6.0
## 처음 볼 때 위 한 줄 · 아래 설명에 가리지 않는 곳
const MARK_VIEW: Rect2 = Rect2(20, 70, 1112, 490)
const DIR_REALMS: Dictionary = {"서": "west", "동": "east", "남": "south", "북": "north"}
## 재료마다 아래 둘째 줄 (연구 재료 넷은 방향만 넣음)
const MATERIAL_LINES: Dictionary = {
	"moon_herb": "서쪽 숲의 채집 · 상점에서도 삼",
	"alch_oil": "도적 야영지를 이기면 · 상점에서도 삼",
	"mana_ore": "북쪽 갱도의 채집 · 장날 상점에서도 삼",
	"soul_ash": "남쪽 지하 묘소에서 싸워 이기면",
	"rune_stone": "북쪽 드워프와 싸워 이기면",
	"moon_fang": "늑대인간 정찰병이 떨어뜨림",
	"votive_wax": "사제 · 은도끼 수도사가 떨어뜨림",
	"shadow_silk": "거미 · 박쥐 떼가 떨어뜨림",
}
## 전체 지도가 들어갈 세로 자리 (px)
const FULL_TOP: float = 40.0
const FULL_BOTTOM: float = 592.0

## 18:00이 지났나 (지금 나갈 수 있음)
var _evening: bool = false
var _dragging: bool = false
var _zoom_buttons: Array[Button] = []
## 재료 지도 (C-318): 재료 id ("" = 보통 낮 지도) · 가진 수 · 드는 수 · 방향 글자 · 얻는 칸 {자리: "sure" / "maybe"}
var _mat: String = ""
var _have: int = 0
var _want: int = 0
var _dir: String = ""
var _marks: Dictionary = {}
## 얻는 칸이 없을 때 화살표를 둘 줄기 칸 ("" = 화살표 없음)
var _arrow_at: String = ""
## 흐린 칸 · 고리와 마우스 상자를 그리는 겹 (지도 겹 위에 차례로)
var _dim_layer: MarkLayer
var _mark_layer: MarkLayer


## 지도 위에 덧그리는 겹
class MarkLayer extends Control:
	var paint: Callable

	func _draw() -> void:
		paint.call(self)


func setup(run: RunState, evening: bool, p_material: String = "", have: int = 0, want: int = 0) -> void:
	_run = run
	_evening = evening
	_night = run.day_map()
	_view_only = true
	_zoom_step = 0 if _night.west_only else ZOOM_AROUND  # 서장엔 성 · 서쪽 다섯 칸뿐이라 가까이
	_look = _spread_pos(_night.site)  # 이 창은 늘 「옮겨 본 곳」을 봄 (영주를 따라가지 않음)
	_look_on = true
	_mat = p_material
	_have = have
	_want = want
	if _mat != "":
		_find_marks(String(run.territory.rules.material_dir.get(_mat, "")))


## 얻는 칸을 찾고 처음 볼 곳을 정함: 성 둘레, 거기 하나도 안 보이면 가장 가까운 칸 (잘 나오는 칸 먼저)
func _find_marks(dir: String) -> void:
	_dir = dir
	_marks = _night.material_sites(_mat)
	var castle: String = _night.castle()
	var realm: String = String(DIR_REALMS.get(dir, ""))
	_look = _clamped(_spread_pos(castle))
	if _marks.is_empty():
		_arrow_at = "" if _west_locked() or _all_lit() else _night.farthest_trunk(realm)
		if _arrow_at != "" and not MARK_VIEW.has_point(_site_pos(_arrow_at)):
			_look = _clamped(_spread_pos(_arrow_at))
		return
	if _marks.keys().any(func(id: String) -> bool: return MARK_VIEW.has_point(_site_pos(id))):
		return
	var best: String = ""
	var best_d: float = INF
	for id: String in _marks:
		var d: float = _spread_pos(id).distance_to(_spread_pos(castle)) + (0.0 if _marks[id] == "sure" else 10.0)  # 지도 한 변이 1이라 10이면 늘 뒤
		if d < best_d:
			best = id
			best_d = d
	_look = _clamped(_spread_pos(best))


## 서장이라 서쪽만 갈 수 있는데 다른 쪽 재료인가
func _west_locked() -> bool:
	return _night.west_only and _dir != "서"


## 그쪽 땅에서 갈 수 있는 칸을 다 밝혔나 (1막 원 안)
func _all_lit() -> bool:
	var realm: String = String(DIR_REALMS.get(_dir, ""))
	return _night.ringed and _night.map.sites.all(func(s: Dictionary) -> bool: return String(s.get("realm", "")) != realm or not _night.site_open(String(s.id)) or _night.site_visible(String(s.id)))


## 아래 둘째 줄
func _material_line() -> String:
	if _west_locked():
		return "아직은 서쪽 숲만 갈 수 있습니다."
	if _marks.is_empty() and _all_lit():
		return "%s쪽에는 남은 칸이 없습니다. 다른 방향 재료 2개를 1개로 바꿔 쓰세요." % _dir
	if _marks.is_empty():
		return "아직 밝힌 칸에는 없습니다. %s쪽 길을 더 밝혀 보세요." % _dir
	return String(MATERIAL_LINES.get(_mat, "%s쪽에서 싸워 이기면 나옵니다" % _dir))


func _ready() -> void:
	name = "DayMapWindow"
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = map_rect.size
	clip_contents = true
	_build_ui()
	_update_visible()
	_fit()
	get_viewport().size_changed.connect(_fit)


## 창이 1152×648보다 크면 비율대로 키워 가운데에 (남는 곳은 영지 화면이 깐 검은 바탕)
func _fit() -> void:
	if not is_inside_tree():
		return
	var view: Vector2 = get_viewport_rect().size
	var k: float = minf(view.x / map_rect.size.x, view.y / map_rect.size.y)
	scale = Vector2(k, k)
	position = ((view - map_rect.size * k) / 2.0).round()


func _process(delta: float) -> void:
	_pan_keys(delta)  # WASD · 화살표 (밤 지도의 이동 · 자동 사냥은 안 돎)


func _view_locked() -> bool:
	return _night == null


func _build_ui() -> void:
	theme = NightMapArt.theme()
	_build_map()
	if _mat != "":
		_dim_layer = _add_layer("DimSites", _draw_dim_sites)
		_dim_layer.modulate.a = DIM_ALPHA
		_mark_layer = _add_layer("MaterialMarks", _draw_marks)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", MoonTheme.float_panel(0.94, 8.0))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pill)
	var line := Label.new()
	line.name = "DayMapLine"
	line.text = "지금 출정할 수 있음 — 마을 남쪽 갈림길로" if _evening else "18:00부터 출정"
	line.add_theme_font_size_override("font_size", 18)
	line.add_theme_color_override("font_color", MoonTheme.INK)
	if _mat == "":
		pill.add_child(line)
	else:
		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 0)
		pill.add_child(rows)
		var need := Label.new()
		need.name = "MaterialLine"
		need.text = "%s %d / %d · %d개 모자람" % [Goods.title(_mat), _have, _want, maxi(_want - _have, 0)]
		need.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		need.add_theme_font_size_override("font_size", 18)
		need.add_theme_color_override("font_color", MoonTheme.INK)
		rows.add_child(need)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_font_size_override("font_size", 13)
		line.add_theme_color_override("font_color", MoonTheme.INK2)
		rows.add_child(line)
	pill.reset_size()
	pill.position = Vector2(roundf((map_rect.size.x - pill.size.x) / 2.0), 8)
	var x := _tool("✕", "닫기 [M · Esc]", close)
	x.name = "DayMapClose"
	x.position = Vector2(map_rect.end.x - 12 - 36, 8)
	x.size = Vector2(36, 32)
	add_child(x)
	var bottom := PanelContainer.new()
	bottom.name = "DayMapLegend"
	bottom.add_theme_stylebox_override("panel", MoonTheme.float_panel(0.9, 8.0))
	add_child(bottom)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	bottom.add_child(row)
	var legend := Label.new()
	legend.name = "LegendText"
	legend.text = (RING_LEGEND if _night.ringed else LEGEND) if _mat == "" else MARK_LEGEND + "\n" + _material_line()
	legend.add_theme_font_size_override("font_size", 13)
	legend.add_theme_color_override("font_color", MoonTheme.INK2)
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(legend)
	for i in ZOOM_NAMES.size():
		var b := _tool(ZOOM_NAMES[i], "휠로도 확대 · 축소, 끌거나 WASD로 옮겨 보기", func() -> void: _set_zoom(i))
		b.name = "DayMapZoom_%d" % i
		b.toggle_mode = true
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		_zoom_buttons.append(b)
	bottom.size = Vector2(map_rect.size.x - 24, 0)
	bottom.position = Vector2(12, map_rect.end.y - 8 - bottom.get_combined_minimum_size().y)
	_zoom_changed()


## 배경 그림 · 어둠 · 지도 겹 (포탈 지도 C-335도 같이 씀)
func _build_map() -> void:
	var bg := ColorRect.new()
	bg.color = NightMapArt.OUTSIDE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.show_behind_parent = true
	add_child(bg)
	_mask = NightMapArt.Mask.new()  # 밤 지도와 같은 배경 그림 + 어둠 (C-214)
	add_child(_mask)
	var ground_clip := Control.new()
	ground_clip.name = "GroundClip"
	ground_clip.size = map_rect.size
	ground_clip.clip_contents = true
	ground_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground_clip)
	_ground = NightMapArt.Ground.new(_mask.get_texture())
	ground_clip.add_child(_ground)
	_map_view = MapView.new()
	_map_view.name = "MapView"
	_map_view.scene = self
	_map_view.size = map_rect.size
	_map_view.clip_contents = true
	_map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_map_view)


func _add_layer(node_name: String, paint: Callable) -> MarkLayer:
	var layer := MarkLayer.new()
	layer.name = node_name
	layer.paint = paint
	layer.size = map_rect.size
	layer.clip_contents = true
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _redraw() -> void:
	super._redraw()
	for layer: MarkLayer in [_dim_layer, _mark_layer]:
		if layer != null:
			layer.queue_redraw()


## 흐리게 그릴 칸인가: 재료 지도에서 얻는 칸이 아닌 칸 (성은 그대로)
func _dimmed(id: String) -> bool:
	return _dim_layer != null and not _marks.has(id) and id != _night.castle()


func _draw_site(c: Control, s: Dictionary, near: Array[String]) -> void:
	if c == _dim_layer or not _dimmed(String(s.id)):
		super._draw_site(c, s, near)


func _draw_mark(c: Control, s: Dictionary, fade: float) -> void:
	if c == _dim_layer or not _dimmed(String(s.id)):
		super._draw_mark(c, s, fade)


## 마우스 상자는 고리보다 위 겹에
func _draw_hover_box(c: Control) -> void:
	if _mark_layer == null or c == _mark_layer:
		super._draw_hover_box(c)


func _draw_dim_sites(c: Control) -> void:
	for s in _night.map.sites:
		var id: String = String(s.id)
		if not _dimmed(id):
			continue
		if _shown(id):
			_draw_site(c, s, [])
		elif _night.site_marked(id) and _night.prologue_site(id):
			_draw_mark(c, s, 0.55)


func _draw_marks(c: Control) -> void:
	var r: float = maxf(_radius() + 3.0, MARK_MIN_RADIUS)
	for id: String in _marks:
		var pos: Vector2 = _site_pos(id)
		if _marks[id] == "sure":
			_draw_glow(c, pos, r * 2.2, Color(MARK_COLOR, 0.55))
			c.draw_arc(pos, r, 0, TAU, 32, MARK_COLOR, 3.0, true)
		else:
			for i in 8:
				c.draw_arc(pos, r, TAU * i / 8.0, TAU * (i + 0.6) / 8.0, 4, MARK_COLOR, 1.5, true)
	if _arrow_at != "":
		var at: Vector2 = _site_pos(_arrow_at)
		var out: Vector2 = (at - _site_pos(_night.castle())).normalized()
		var side: Vector2 = out.orthogonal()
		var tail: Vector2 = at + out * (r + 4.0)
		var neck: Vector2 = tail + out * 22.0
		c.draw_line(tail, neck, MARK_COLOR, 5.0, true)
		c.draw_colored_polygon(PackedVector2Array([neck + side * 10.0, neck + out * 16.0, neck - side * 10.0]), MARK_COLOR)
	_draw_hover_box(c)


func _tool(text: String, tip: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 13)
	MoonTheme.style_button(b)
	b.pressed.connect(on_press)
	return b


func close() -> void:
	closed.emit()
	queue_free()


## 단계가 바뀐 뒤 (밤 지도의 _set_zoom이 부름): 고른 버튼 표시
func _zoom_changed() -> void:
	_look_on = true
	_look = _clamped(_look)
	for i in _zoom_buttons.size():
		_zoom_buttons[i].set_pressed_no_signal(i == _zoom_step)
	_redraw()


## 전체로 볼 땐 위 한 줄 · 아래 설명에 안 가리게 그 사이에 맞춤
func _full_box() -> Rect2:
	return Rect2(map_rect.position.x, FULL_TOP, map_rect.size.x, FULL_BOTTOM - FULL_TOP)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_map")):
		get_viewport().set_input_as_handled()
		close()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _dragging:
			_look_by(-motion.relative)
			return
		var at: String = _site_at(motion.position)
		if at != _hover:
			_hover = at
			_redraw()
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_dragging = click.pressed
		elif click.pressed and click.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(_zoom_step - 1, click.position)
		elif click.pressed and click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_zoom_step + 1, click.position)
	accept_event()


## 마우스 상자: 「이름 · 적 ☠」 · 역할 · 여는 조건 · 출전 위치에서 걸리는 시간 (누르면 이동한다는 말은 없음)
func _hover_lines(id: String) -> PackedStringArray:
	var lines: PackedStringArray = []
	if _walls.has(id):
		lines.append("안개 — 아직 갈 수 없음")
		return lines
	var pin: Dictionary = _night.pin_at(id)
	var head: String = String(_night.map.site(id).get("name", id))
	if not pin.is_empty() and String(pin.kind) in ["boss", "core", "clue", "beast"]:
		head += " · " + String(pin.get("title", NightMapLogic.KIND_NAMES.get(pin.kind, pin.kind)))
		if _night.fight.danger(pin) > 0:
			head += " " + NightMapLogic.danger_text(_night.fight.danger(pin))
	lines.append(head)
	var role: String = _night.role_note(id)
	if role != "":
		lines.append(role)
	var lock: String = _night.strong_lock_reason(id) if _night.strong_state(id) == "locked" else ""
	if lock != "":
		lines.append("잠김 — " + lock)
	if id == _night.site:
		lines.append("오늘 밤 여기서 출발")
	elif not _night.site_visible(id):
		lines.append("안개 너머 — 가는 길을 아직 모름")
	else:
		var m: int = _night.travel_minutes(id)
		if m >= 0:
			lines.append("가는 데 %s%s" % [NightMapLogic.duration_text(m), "" if _night.reachable(id) else " · 🌅 다녀오면 해가 뜸 (전리품을 잃음)"])
	if _marks.has(id):
		lines.append("%s: %s" % [Goods.title(_mat), _night.material_note(_mat, id)])
	return lines
