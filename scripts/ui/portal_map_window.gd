class_name PortalMapWindow
extends DayMapWindow
## 포탈 지도 (C-335): 포탈을 누르면 뜨는 밤의 땅 전체 지도. 이은 마을만 보랏빛으로 빛나고, 누르면 그리로 감.
## 저녁에 성의 포탈 = 그 마을에서 밤 시작 · 밤에 마을의 포탈 = 다른 마을로 건너감 · 성 = 귀환. 웹으로 치면 목적지 고르기 모달.
## 여기서는 고르기만 하고 (picked), 실제로 옮기는 것은 부른 화면이 함. Esc · M · [그만두기] = 닫기

signal picked(site_id: String)

const VEIL: Color = Color(0.05, 0.03, 0.09, 0.32)
const VIOLET: Color = Color("b47cff")
const HERE: Color = Color("ffd36a")
const LIT: Texture2D = preload("res://assets/pixel/td/buildings/portal_lit.png")
const DARK: Texture2D = preload("res://assets/pixel/td/buildings/portal.png")
const GATE_SIZE: Vector2 = Vector2(32, 50)
const GATE_SMALL: Vector2 = Vector2(16, 25)
const NOTE_WIDTH: float = 330.0
## 누를 수 있는 반지름 (px)
const PICK_RADIUS: float = 28.0
## 고른 뒤 고리가 오므라들고 퍼지는 시간 (초). 테스트는 0으로
static var ring_seconds: float = 0.45

var here: String = ""
var _title_text: String = ""
var _note_text: String = ""
## 갈 수 있는 곳 {자리: 마우스를 댔을 때 줄들}
var _targets: Dictionary = {}
## 이었지만 지금은 못 가는 곳 {자리: 까닭}
var _blocked: Dictionary = {}
var _labels: Dictionary = {}  # 자리 → 이름표 사각형
var _tip: PanelContainer
var _tip_box: VBoxContainer
var _portals: MarkLayer
var _going: String = ""
## 고리 0 → 1 (오므라듦) → 2 (퍼짐)
var _ring_t: float = -1.0


func setup_portal(run: RunState, night: NightMapLogic, from: String, title: String, note: String, targets: Dictionary, blocked: Dictionary = {}) -> void:
	_run = run
	_night = night
	here = from
	_title_text = title
	_note_text = note
	_targets = targets
	_blocked = blocked
	_view_only = true
	_zoom_step = ZOOMS.size() - 1


func _ready() -> void:
	super._ready()
	name = "PortalMapWindow"
	_familiar.clear()  # 익숙해진 땅 표시는 뺌 (고르는 데 안 쓰임)


func _build_ui() -> void:
	theme = NightMapArt.theme()
	_build_map()
	_portals = _add_layer("Portals", _draw_portals)
	var head := PanelContainer.new()
	head.add_theme_stylebox_override("panel", MoonTheme.float_panel(0.96, 12.0))
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.position = Vector2(16, 14)
	add_child(head)
	var rows := VBoxContainer.new()
	head.add_child(rows)
	rows.add_child(_line("PortalMapTitle", _title_text, 24, MoonTheme.INK))
	var note: Label = _line("PortalMapNote", _note_text, 15, MoonTheme.INK2)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = NOTE_WIDTH
	rows.add_child(note)
	_tip = PanelContainer.new()
	_tip.name = "PortalMapTip"
	_tip.add_theme_stylebox_override("panel", MoonTheme.float_panel(0.96, 12.0))
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.visible = false
	add_child(_tip)
	_tip_box = VBoxContainer.new()
	_tip.add_child(_tip_box)
	var stop := _tool("그만두기", "닫기 [Esc]", close)
	stop.name = "PortalMapClose"
	stop.size = Vector2(110, 36)
	stop.position = Vector2(map_rect.end.x - 16 - 110, map_rect.end.y - 14 - 36)
	add_child(stop)
	_place_labels()
	_redraw()


func _line(node_name: String, text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	NightMapArt.set_font(l, font_size)
	l.add_theme_color_override("font_color", color)
	return l


# 위에 포탈을 따로 그리므로 밤 지도의 이름표 · 목표 · 영주는 안 그림
func _draw_name_tags(_c: Control) -> void:
	pass


func _draw_goal(_c: Control) -> void:
	pass


func _draw_first_step(_c: Control) -> void:
	pass


func _draw_footprints(_c: Control) -> void:
	pass


func _draw_baron_flag(_c: Control) -> void:
	pass


func _draw_lord(_c: Control) -> void:
	pass


func _draw_hover_box(_c: Control) -> void:
	pass


func _draw_range(_c: Control) -> void:
	pass


## 영지 규칙 줄도 안 그림
func rule_realm() -> String:
	return ""


func _draw_site(c: Control, s: Dictionary, near: Array[String]) -> void:
	if not _is_gate(s):
		super._draw_site(c, s, near)


func _draw_mark(c: Control, s: Dictionary, fade: float) -> void:
	if not _is_gate(s):
		super._draw_mark(c, s, fade)


func _is_gate(s: Dictionary) -> bool:
	return String(s.get("role", "")) == "base" or String(s.id) == _night.castle()


## 보랏빛으로 그릴 곳 (이은 마을 · 성)
func lit_sites() -> Array[String]:
	var list: Array[String] = [here]
	for id: String in _targets.keys() + _blocked.keys():
		if not list.has(id):
			list.append(id)
	return list


func _gate_rect(id: String) -> Rect2:
	var p: Vector2 = _site_pos(id)
	return Rect2((p - Vector2(GATE_SIZE.x / 2.0, GATE_SIZE.y * 0.54)).round(), GATE_SIZE)


func _label_name(id: String) -> String:
	return "성" if id == _night.castle() else String(_night.map.site(id).name)


func _label_note(id: String) -> String:
	if id == here:
		return "지금 여기"
	return "귀환" if id == _night.castle() else ""


## 이름표 자리: 아래 · 위 · 오른쪽 · 왼쪽 · 대각선 가운데 다른 포탈 · 이름표와 가장 덜 겹치는 곳. 뒤에 놓인 것 때문에 막힌 것이 비키게 몇 번 되풀이
func _place_labels() -> void:
	_labels.clear()
	var shining: Array[String] = lit_sites()
	for turn in 4:
		for id: String in shining:
			var taken: Array[Rect2] = []
			for other: String in shining:
				taken.append(_gate_rect(other))
				if other != id and _labels.has(other):
					taken.append((_labels[other] as Rect2).grow(1))
			_labels[id] = _best_label(id, taken)


func _best_label(id: String, taken: Array[Rect2]) -> Rect2:
	var gate: Rect2 = _gate_rect(id).grow(8.0 if id == here else 2.0)
	var note: String = _label_note(id)
	var w: float = maxf(NightMapArt.font(13).get_string_size(_label_name(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x, NightMapArt.font(13).get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x)
	var s: Vector2 = Vector2(w + 14.0, 20.0 if note == "" else 38.0).round()
	var mid: Vector2 = gate.get_center() - s / 2.0
	var left: float = gate.position.x - s.x
	var up: float = gate.position.y - s.y
	var spots: Array[Vector2] = [Vector2(mid.x, gate.end.y), Vector2(mid.x, up), Vector2(gate.end.x, mid.y), Vector2(left, mid.y)]
	for x: float in [gate.get_center().x, gate.get_center().x - s.x]:
		spots.append(Vector2(x, gate.end.y))
		spots.append(Vector2(x, up))
	for y: float in [gate.position.y, gate.end.y - s.y]:
		spots.append(Vector2(gate.end.x, y))
		spots.append(Vector2(left, y))
	var best: Rect2
	var best_hit: float = INF
	for at: Vector2 in spots:
		var box := Rect2(at.round(), s)
		var hit: float = 0.0
		for other: Rect2 in taken:
			hit += box.intersection(other).get_area()
		if hit < best_hit:
			best = box
			best_hit = hit
	return best


func _draw_portals(c: Control) -> void:
	c.draw_rect(map_rect, VEIL)
	var shining: Array[String] = lit_sites()
	for s in _night.map.sites:  # 아직 안 이은 마을: 작고 어두운 포탈
		if String(s.role) == "base" and _night.site_open(String(s.id)) and not shining.has(String(s.id)):
			c.draw_texture_rect(DARK, Rect2((_site_pos(String(s.id)) - GATE_SMALL / 2.0).round(), GATE_SMALL), false, Color(0.6, 0.57, 0.68, 0.85))
	var to: String = _going if _going != "" else _hover
	if _targets.has(to):
		c.draw_dashed_line(_site_pos(here), _site_pos(to), Color(VIOLET.lightened(0.2), 0.95), 3.0, 8.0)
	for id: String in shining:
		var p: Vector2 = _site_pos(id)
		var fade: float = 0.45 if _blocked.has(id) else 1.0
		_draw_glow(c, p, 44.0 if id == to else 32.0, Color(VIOLET, 0.95 * fade))
		c.draw_texture_rect(LIT, _gate_rect(id), false, Color(fade, fade, fade))
		if id == here or (id == to and _targets.has(id)):
			c.draw_arc(p, 31.0, 0, TAU, 48, HERE if id == here else Color.WHITE, 2.0)
	for id: String in shining:
		if id != to:
			_draw_label(c, id, false)
	if _labels.has(to):  # 마우스를 댄 이름표가 맨 위
		_draw_label(c, to, true)
	if _ring_t >= 0.0:
		var at: Vector2 = _site_pos(here if _ring_t < 1.0 else _going)
		var t: float = 1.0 - _ring_t if _ring_t < 1.0 else _ring_t - 1.0
		c.draw_arc(at, 8.0 + 60.0 * t, 0, TAU, 48, Color(VIOLET.lightened(0.3), 1.0 - 0.6 * t), 5.0)


func _draw_label(c: Control, id: String, over: bool) -> void:
	var box: Rect2 = _labels[id]
	var edge: Color = HERE if id == here else (Color.WHITE if over else VIOLET)
	c.draw_rect(box, Color(0.11, 0.08, 0.16, 0.96))
	c.draw_rect(box.grow(-1), Color(edge, 0.5 if _blocked.has(id) else 1.0), false, 2.0)
	c.draw_string(NightMapArt.font(13), box.position + Vector2(0, 15), _label_name(id), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, MoonTheme.INK3 if _blocked.has(id) else MoonTheme.INK)
	if _label_note(id) != "":
		c.draw_string(NightMapArt.font(13), box.position + Vector2(0, 32), _label_note(id), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 13, MoonTheme.INK2)


## 그 점의 이은 포탈 (그림 · 이름표). 겹치면 가까운 쪽
func gate_at(pos: Vector2) -> String:
	var best: String = ""
	var best_d: float = PICK_RADIUS
	for id: String in lit_sites():
		var d: float = _site_pos(id).distance_to(pos)
		if d < best_d:
			best = id
			best_d = d
	if best == "":
		for id: String in _labels:
			if (_labels[id] as Rect2).has_point(pos):
				return id
	return best


func _hover_to(id: String) -> void:
	if id == _hover:
		return
	_hover = id
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if _targets.has(id) else CURSOR_ARROW
	for child in _tip_box.get_children():
		_tip_box.remove_child(child)
		child.queue_free()
	var lines: PackedStringArray = _targets.get(id, PackedStringArray([String(_blocked[id])]) if _blocked.has(id) else PackedStringArray())
	_tip.visible = not lines.is_empty()
	if _tip.visible:
		_tip_box.add_child(_line("TipName", _label_name(id), 24, MoonTheme.INK))
		for text: String in lines:
			_tip_box.add_child(_line("TipLine", text, 15, MoonTheme.INK2))
		_tip.reset_size()
		_tip.position = Vector2(map_rect.end.x - 16 - _tip.size.x, map_rect.end.y - 62 - _tip.size.y).round()
	_portals.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	accept_event()
	if _going != "":
		return
	if event is InputEventMouseMotion:
		_hover_to(gate_at((event as InputEventMouseMotion).position))
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var id: String = gate_at((event as InputEventMouseButton).position)
		_hover_to(id)
		if _targets.has(id):
			_pick(id)


## 성으로 돌아가는 것은 부른 화면이 되묻고 연출도 있으므로 바로. 나머지는 여기 고리가 오므라들고 → 그 마을에서 퍼진 뒤
func _pick(id: String) -> void:
	if id != _night.castle():
		_going = id
		var tween: Tween = create_tween()
		tween.tween_method(func(t: float) -> void:
			_ring_t = t
			_portals.queue_redraw(), 0.0, 2.0, ring_seconds * 2.0)
		await tween.finished
	picked.emit(id)


func close() -> void:
	if _going == "":
		super.close()


## 지도가 떠 있는 동안 아래 화면의 단축키는 막음
func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if event is InputEventKey and is_inside_tree():
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	pass  # 늘 전체 지도: 옮겨 보기 없음


func _zoom_changed() -> void:
	pass
