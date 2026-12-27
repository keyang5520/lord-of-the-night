class_name DayMapWindow
extends "res://scripts/field/night_map_scene.gd"
## 낮에 보는 밤의 땅 지도 (C-222, screens.md 「낮 지도 창」): 시계 상자의 「지도 (M)」. 밤 지도 화면의 그리기를 그대로 쓰고 이동 · 행동만 뺀 것.
## 길 · 강한 몹 · 포탈 거점 · 흔적처럼 이미 정해진 것만 보임 (무작위 무리는 밤마다 새로). 런 · 영지는 아무것도 바꾸지 않음.
## 끌기 = 옮겨 보기 · 휠 = 확대 · M · Esc · ✕ = 닫기

signal closed

const ZOOM_NAMES: Array[String] = ["가까이", "둘레", "전체"]
const LEGEND: String = "♛ 강한 몹 (빨강 = 지금 싸울 수 있음 · 회색 = 잠김)   ⬢ 포탈 거점 (보라 = 열림)   ⬟ 핵심부   👣 흔적이 있는 쪽\n주황 점선 = 하룻밤에 다녀올 수 있는 끝   ·   보통 무리 · 보물은 밤마다 바뀌어 나가야 보입니다"
## 전체 지도가 들어갈 세로 자리 (px)
const FULL_TOP: float = 40.0
const FULL_BOTTOM: float = 592.0

## 18:00이 지났나 (지금 나갈 수 있음)
var _evening: bool = false
## 화면 가운데에 둔 곳 (지도 안 좌표)
var _cam := Vector2(0.5, 0.5)
var _dragging: bool = false
var _zoom_buttons: Array[Button] = []
## 찾는 재료 (C-308, 연구 창에서 누름): 그 재료가 나오는 쪽을 가운데에 두고 자리마다 금색 고리
var find_key: String = ""
const DIR_REALM: Dictionary = {"서": "west", "동": "east", "남": "south", "북": "north"}


func setup(run: RunState, evening: bool) -> void:
	_run = run
	_evening = evening
	_night = run.day_map()
	_view_only = true
	_zoom_step = 0 if _night.west_only else 1  # 서장엔 성 · 서쪽 다섯 칸뿐이라 가까이
	_cam = super._cam_at()


func _ready() -> void:
	name = "DayMapWindow"
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = map_rect.size
	clip_contents = true
	_build_ui()
	_update_visible()
	_show_material()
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


func _process(_delta: float) -> void:
	pass


## 그 재료가 나오는 자리 (성에서 가까운 두 띠 안, 길이 있는 곳)
func material_sites() -> Array[String]:
	var list: Array[String] = []
	var realm: String = String(DIR_REALM.get(String(_run.territory.rules.material_dir.get(find_key, "")), ""))
	if realm == "":
		return list
	for s: Dictionary in _night.map.sites:
		var id: String = String(s.id)
		if _night.site_realm(id) == realm and _night.band_of(id) == 1 and (_shown(id) or _night.site_marked(id)):
			list.append(id)
	return list


func _show_material() -> void:
	var list: Array[String] = material_sites()
	if find_key == "":
		return
	var dir: String = String(_run.territory.rules.material_dir.get(find_key, ""))
	(find_child("DayMapLine", true, false) as Label).text = "%s: %s쪽에서 싸우거나 뒤지면 나옵니다" % [TerritoryLogic.resource_name(find_key), dir]
	var pill: PanelContainer = find_child("DayMapLine", true, false).get_parent()
	pill.reset_size()
	pill.position.x = roundf((map_rect.size.x - pill.size.x) / 2.0)
	if list.is_empty():
		return
	var sum := Vector2.ZERO
	for id: String in list:
		sum += _spread_pos(id)
	_cam = sum / list.size()
	_set_zoom(0)


func _draw_map(c: Control) -> void:
	super(c)
	for id: String in material_sites():
		var at: Vector2 = _site_pos(id)
		c.draw_circle(at, 30.0, Color(1.0, 0.85, 0.35, 0.16))
		c.draw_arc(at, 30.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.35, 0.95), 3.0, true)


func _build_ui() -> void:
	theme = NightMapArt.theme()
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
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", MoonTheme.float_panel(0.94, 8.0))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pill)
	var line := Label.new()
	line.name = "DayMapLine"
	line.text = "지금 출정할 수 있음 — 마을 남쪽 갈림길로" if _evening else "18:00부터 출정"
	line.add_theme_font_size_override("font_size", 18)
	line.add_theme_color_override("font_color", MoonTheme.INK)
	pill.add_child(line)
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
	legend.text = LEGEND
	legend.add_theme_font_size_override("font_size", 12)
	legend.add_theme_color_override("font_color", MoonTheme.INK2)
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(legend)
	for i in ZOOM_NAMES.size():
		var b := _tool(ZOOM_NAMES[i], "휠로도 확대 · 축소, 끌면 옮겨 보기", _set_zoom.bind(i))
		b.name = "DayMapZoom_%d" % i
		b.toggle_mode = true
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(b)
		_zoom_buttons.append(b)
	bottom.size = Vector2(map_rect.size.x - 24, 0)
	bottom.position = Vector2(12, map_rect.end.y - 8 - bottom.get_combined_minimum_size().y)
	_set_zoom(_zoom_step)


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


func _set_zoom(step: int) -> void:
	_zoom_step = clampi(step, 0, ZOOMS.size() - 1)
	_cam = _clamped(_cam)
	for i in _zoom_buttons.size():
		_zoom_buttons[i].set_pressed_no_signal(i == _zoom_step)
	_redraw()


## 지도 끝에서 멈춤 (_map_to_screen과 같은 끝: 멈춘 뒤 거꾸로 끌 때 헛돌지 않게)
func _clamped(at: Vector2) -> Vector2:
	var half: Vector2 = map_rect.size / 2.0 / _span()
	return Vector2(clampf(at.x, half.x, 1.0 - half.x) if half.x < 0.5 else 0.5, clampf(at.y, half.y, 1.0 - half.y) if half.y < 0.5 else 0.5)


func _cam_at() -> Vector2:
	return _cam


## 전체로 볼 땐 위 한 줄 · 아래 설명에 안 가리게 그 사이에 맞춤
func _span() -> float:
	return FULL_BOTTOM - FULL_TOP if _full_map else super._span()


func _origin() -> Vector2:
	if not _full_map:
		return super._origin()
	return (Vector2(map_rect.get_center().x, (FULL_TOP + FULL_BOTTOM) / 2.0) - Vector2(0.5, 0.5) * _span()).round()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_map")):
		get_viewport().set_input_as_handled()
		close()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _dragging:
			_cam = _clamped(_cam - motion.relative / _span())
			_hover = ""
			_redraw()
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
			_set_zoom(_zoom_step - 1)
		elif click.pressed and click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_zoom_step + 1)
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
		if _night.danger(pin) > 0:
			head += " " + NightMapLogic.danger_text(_night.danger(pin))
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
	return lines
