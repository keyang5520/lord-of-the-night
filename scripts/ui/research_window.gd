class_name ResearchWindow
extends Control
## 연구 창 (C-154 · C-180 「달밤의 성채」, screens.md 「연구 창」): 지하실 연구대 (또는 세바스)를 누르면 가운데 큰 창. 열린 동안 영지 시계 멈춤 (territory_scene이 봄).
## 가운데 = 갈래 5줄 가로 나무 (재료 · 쇠 / 살림 · 돌봄 / 먹거리 · 사냥 / 주거 / 피 · 지하실, research.csv lane · lane_row · step), 4칸과 5칸 사이 「지하실 2레벨」 칸막이.
## 아래 띠 = 고른 칸 (연다 · 앞 연구 · 재료 · 시간) + 「연구하기」 하나. 웹으로 치면 영지 페이지 위 모달 (가로 스윔레인 트리 + 하단 상세 바).

signal closed
## 연구를 시작했을 때 (영지 화면이 자원 바 · 배지를 다시 그림)
signal changed
## 빨간 밤 재료를 누름 → 영지 화면이 얻는 칸 지도를 엶 (C-318)
signal map_wanted(material: String, want: int)

## 영지에서 만드는 재료가 모자랄 때 설명 한 줄 (C-318, 지도는 안 엶)
const HOME_HINTS: Dictionary = {"wood": "벌목장에서", "stone": "채석장에서", "plank": "제재소에서", "brick": "벽돌 가마에서", "steel": "제련소에서", "gold": "장부소 · 상점에 팔기", "herb": "밤 서쪽 숲의 채집 · 상점에서도 팖"}
## 갈래: id → [이름, 아이콘 (assets/pixel/icons), 갈래 안 줄 수]
const LANES: Array[Array] = [
	["material", "재료 · 쇠", "iron", 3],
	["life", "살림 · 돌봄", "servants", 3],
	["food", "먹거리 · 사냥", "food", 2],
	["home", "주거", "house", 2],
	["blood", "피 · 지하실", "blood", 3],
]
const LABEL_W: float = 132.0
const GATE_W: float = 92.0
const NODE_H: float = 44.0
const ROW_PITCH: float = 52.0
const COL_HEAD_H: float = 26.0
const STEPS: int = 7
## 지금 보이는 칸 수 · 갈래마다 줄 수: 2막으로 미룬 칸을 빼고 남은 만큼만 그림
var _steps: int = STEPS
var _rows: Dictionary = {}
## 지하실 2레벨 칸이 시작되는 칸
const GATE_STEP: int = 5
## 칸 상태 다섯 (C-307): 상태 → [이름, 테두리 · 글 색, 바탕]. 색만으로 나누지 않게 칸마다 ✓ · 막대 · 시간 · 재료 그림 · 🔒도 붙음
const LOOKS: Dictionary = {
	"done": ["✓ 완료", MoonTheme.DONE, MoonTheme.DONE_BG],
	"current": ["▶ 연구 중", MoonTheme.DOING, MoonTheme.BUTTON_ON],
	"available": ["◆ 지금 가능", Color("f0c75e"), Color("332a1c")],
	"short": ["✕ 재료 부족", MoonTheme.BLOOD, MoonTheme.PARCH2],
	"locked": ["🔒 잠김", MoonTheme.INK3, MoonTheme.PARCH2],
}

var _t: TerritoryLogic
var selected: String = ""
var _panel: PanelContainer
var _tree: Control
var _detail: HBoxContainer
var _top_box: HBoxContainer
var _level_label: Label
## 칸 버튼: id → Button (테스트가 누름) · 칸 안 글: id → [이름 Label, 아래 Label, 그림 Control, 모자란 재료 그림 TextureRect, 연구 중 막대 ProgressBar]
var node_buttons: Dictionary = {}
var _node_parts: Dictionary = {}
## 갈래 이름 칸의 「n / m칸」 · 갈래 위쪽 y · 높이
var _lane_counts: Dictionary = {}
var _lane_y: Dictionary = {}
var _gate_note: Label
var _node_w: float = 118.0
var _pitch: float = 130.0
var start_button: Button
## 첫 연구를 끝내기 전: 나무 전체 (잠긴 칸 20여 개) 대신 지금 할 수 있는 것만 이름 · 하는 일로 한 줄씩
var _first: bool = false
const FIRST_STUDY: String = "farming"
const FIRST_ROW_H: float = 64.0
const FIRST_NOTE: String = "연구를 하나 끝내면 다음 칸들이 나무로 펼쳐집니다."
## 낮 지도를 열 수 있나 (첫 밤을 다녀온 뒤)
var _map_ok: bool = false


func setup(territory: TerritoryLogic, map_ok: bool = false) -> void:
	_t = territory
	_map_ok = map_ok
	var r: ResearchLogic = _t.research
	_first = r.done.is_empty()
	if r.current != "":
		selected = r.current
	elif _first and r.available(FIRST_STUDY):
		selected = FIRST_STUDY
	else:
		for id: String in ResearchLogic.order():
			if r.available(id):
				selected = id
				break
	if selected == "":
		selected = ResearchLogic.order()[0]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var view: Vector2 = size
	var box_size := Vector2(minf(1136.0, view.x - 16.0), minf(632.0, view.y - 16.0))
	_panel = PanelContainer.new()
	_panel.name = "ResearchPanel"
	_panel.position = (view - box_size) / 2.0
	_panel.size = box_size
	_panel.custom_minimum_size = box_size
	_panel.add_theme_stylebox_override("panel", MoonTheme.window(0.98, 0.0))
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	_panel.add_child(col)
	col.add_child(_build_head())
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", _strip_style(8.0))
	col.add_child(top_panel)
	_top_box = HBoxContainer.new()
	_top_box.add_theme_constant_override("separation", 14)
	top_panel.add_child(_top_box)
	var scroll := ScrollContainer.new()
	scroll.name = "TreeScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	_tree = Control.new()
	_tree.name = "ResearchTree"
	_tree.draw.connect(_draw_tree)
	scroll.add_child(_tree)
	var bottom := PanelContainer.new()
	bottom.add_theme_stylebox_override("panel", _strip_style(10.0))
	col.add_child(bottom)
	_detail = HBoxContainer.new()
	_detail.name = "ResearchDetail"
	_detail.custom_minimum_size = Vector2(0, 62)
	_detail.add_theme_constant_override("separation", 18)
	bottom.add_child(_detail)
	_layout_tree(box_size.x - 4.0)
	rebuild()
	await get_tree().process_frame
	if node_buttons.has(selected):  # 고른 칸이 아래 갈래 (주거 · 피)면 보이게 굴림
		scroll.ensure_control_visible(node_buttons[selected])


## 머리 띠: 세바스 · 「지하 연구실 · 연구 나무」 · 영지 시계 멈춤 | 연구대 n레벨 · ✕
func _build_head() -> PanelContainer:
	var head_panel := PanelContainer.new()
	var st := MoonTheme.box(MoonTheme.HEAD, Color(MoonTheme.BLOOD, 0.6), 0, 8.0)
	st.border_width_bottom = 2
	head_panel.add_theme_stylebox_override("panel", st)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head_panel.add_child(head)
	var sebas := TextureRect.new()
	sebas.texture = PixelArt.texture("characters", "sebas")
	sebas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sebas.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sebas.custom_minimum_size = Vector2(26, 26)
	sebas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(sebas)
	var title := Label.new()
	title.text = "지하 연구실 · 연구 나무"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", MoonTheme.INK)
	head.add_child(title)
	var pause := Label.new()
	pause.text = " 영지 시계 멈춤 "
	pause.add_theme_font_size_override("font_size", 13)
	pause.add_theme_color_override("font_color", MoonTheme.SILVER)
	pause.add_theme_stylebox_override("normal", MoonTheme.box(Color(MoonTheme.DOING, 0.25), Color(MoonTheme.DOING, 0.8), 1, 2.0))
	pause.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(pause)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(fill)
	_level_label = Label.new()
	_level_label.add_theme_font_size_override("font_size", 13)
	_level_label.add_theme_color_override("font_color", MoonTheme.INK2)
	_level_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_level_label)
	var back := Button.new()
	back.name = "ResearchBack"
	back.text = "✕"
	back.tooltip_text = "지하 연구실로 (Esc)"
	back.focus_mode = Control.FOCUS_NONE
	back.custom_minimum_size = Vector2(30, 28)
	MoonTheme.style_button(back, 4.0)
	back.pressed.connect(close)
	head.add_child(back)
	return head_panel


func _strip_style(margin: float) -> StyleBoxFlat:
	var st := MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 0, margin)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.border_width_bottom = 1
	st.border_width_top = 1
	return st


## 나무 칸 자리: 갈래 이름 칸 + 7칸 (4 · 5 사이 칸막이)
func _layout_tree(width: float) -> void:
	if _first:
		_layout_first(width)
		return
	_steps = GATE_STEP
	for id: String in ResearchLogic.order().filter(_t.research.shown):
		var shown: ResearchData = ResearchLogic.data(id)
		_steps = maxi(_steps, shown.step)
		_rows[shown.lane] = maxi(int(_rows.get(shown.lane, 1)), shown.lane_row + 1)
	_pitch = (width - LABEL_W - GATE_W - 12.0) / float(_steps)
	_node_w = minf(_pitch - 12.0, 158.0)
	var y: float = COL_HEAD_H
	for lane: Array in LANES:
		_lane_y[lane[0]] = Vector2(y, _lane_h(_rows_of(lane)))
		y += _lane_h(_rows_of(lane))
	_tree.custom_minimum_size = Vector2(width, y + 6.0)
	# 칸 머리 · 칸막이 글
	_add_label(_tree, "② 다듬기 · 판자 · 벽돌 · 쇠", Rect2(LABEL_W, 2, _col_x(GATE_STEP) - GATE_W - LABEL_W, COL_HEAD_H - 4), MoonTheme.INK2, 12)
	_add_label(_tree, "지하실 2레벨", Rect2(_gate_x(), 2, GATE_W, COL_HEAD_H - 4), Color("d9c8ff"), 12)
	_add_label(_tree, "③ 돌의 성 · 강철", Rect2(_col_x(GATE_STEP), 2, width - _col_x(GATE_STEP), COL_HEAD_H - 4), MoonTheme.INK2, 12)
	_gate_note = _add_label(_tree, "", Rect2(_gate_x() + 4, COL_HEAD_H + 40, GATE_W - 8, 120), MoonTheme.INK, 12)
	_gate_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# 갈래 이름 칸
	for lane: Array in LANES:
		var ly: Vector2 = _lane_y[lane[0]]
		var box := HBoxContainer.new()
		box.position = Vector2(10, ly.x)
		box.size = Vector2(LABEL_W - 14, ly.y)
		box.add_theme_constant_override("separation", 8)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tree.add_child(box)
		var ic := TextureRect.new()
		ic.texture = PixelArt.icon(String(lane[2]))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(26, 26)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		box.add_child(ic)
		var names := VBoxContainer.new()
		names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		names.add_theme_constant_override("separation", 0)
		box.add_child(names)
		var n := Label.new()
		n.text = String(lane[1])
		n.add_theme_font_size_override("font_size", 13)
		n.add_theme_color_override("font_color", MoonTheme.INK)
		names.add_child(n)
		var c := Label.new()
		c.add_theme_font_size_override("font_size", 13)
		c.add_theme_color_override("font_color", MoonTheme.INK3)
		names.add_child(c)
		_lane_counts[lane[0]] = c
	# 연구 칸
	for id: String in ResearchLogic.order().filter(_t.research.shown):
		var d: ResearchData = ResearchLogic.data(id)
		_add_node(id, d, _node_pos(d.lane, d.lane_row, d.step))


## 지금 보일 칸인가 (첫 연구 전에는 할 수 있는 것 · 하는 중인 것만)
func _seen(id: String) -> bool:
	return _t.research.shown(id) and (not _first or state_of(id) != "locked")


func _layout_first(width: float) -> void:
	_node_w = 158.0
	var ids: Array = ResearchLogic.order().filter(_seen)
	if ids.has(FIRST_STUDY):  # 세바스가 시키는 것이 맨 위
		ids.erase(FIRST_STUDY)
		ids.push_front(FIRST_STUDY)
	var y: float = 24.0
	for id: String in ids:
		var d: ResearchData = ResearchLogic.data(id)
		var b := _add_node(id, d, Vector2(40.0, y))
		var words: Label = _add_label(_tree, ("" if d.opens_building.is_empty() else "새 건물: ") + ResearchLogic.opens_text(id), Rect2(b.position.x + _node_w + 24.0, y, width - _node_w - 104.0, NODE_H), MoonTheme.INK, 15)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		y += FIRST_ROW_H
	var note: Label = _add_label(_tree, FIRST_NOTE, Rect2(40.0, y + 8.0, width - 80.0, 28.0), MoonTheme.INK2, 14)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_tree.custom_minimum_size = Vector2(width, y + 44.0)


func _add_node(id: String, d: ResearchData, at: Vector2) -> Button:
	var b := Button.new()
	b.name = "Node_" + id
	b.focus_mode = Control.FOCUS_NONE
	b.position = at
	b.size = Vector2(_node_w, NODE_H)
	b.custom_minimum_size = b.size
	b.pressed.connect(func() -> void:
		selected = id
		rebuild())
	_tree.add_child(b)
	node_buttons[id] = b
	_node_parts[id] = _fill_node(b, PixelArt.research_art(d), d.glyph, d.display_name, "", MoonTheme.INK2)
	return b


func _rows_of(lane: Array) -> int:
	return int(_rows.get(lane[0], lane[3]))


func _lane_h(rows: int) -> float:
	return 68.0 if rows == 1 else 14.0 + rows * ROW_PITCH


## 칸 왼쪽 x (칸막이 뒤 칸은 칸막이 폭만큼 오른쪽)
func _col_x(step: int) -> float:
	return LABEL_W + 8.0 + (step - 1) * _pitch + (GATE_W if step >= GATE_STEP else 0.0)


func _gate_x() -> float:
	return LABEL_W + 8.0 + (GATE_STEP - 1) * _pitch


func _node_pos(lane: String, row: int, step: int) -> Vector2:
	var ly: Vector2 = _lane_y.get(lane, Vector2.ZERO)
	var rows: int = 1
	for l: Array in LANES:
		if l[0] == lane:
			rows = _rows_of(l)
	var y: float = ly.x + ((ly.y - NODE_H) / 2.0 if rows == 1 else 11.0 + row * ROW_PITCH)
	return Vector2(_col_x(step) + (_pitch - _node_w) / 2.0, y)


## 칸 안: 왼쪽 그림 (없으면 글자 하나) · 오른쪽 이름 + 아래 한 줄 (모자란 재료 그림 + 글) · 맨 아래 연구 중 막대. [이름, 아래 글, 그림, 재료 그림, 막대] 돌려줌
func _fill_node(parent: Control, tex: Texture2D, glyph: String, title: String, sub: String, sub_color: Color) -> Array:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(6, 3)
	row.size = Vector2(_node_w - 12, NODE_H - 6)
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var pic: Control
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic = tr
	else:
		var g := Label.new()
		g.text = glyph
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		g.add_theme_font_size_override("font_size", 20)
		g.add_theme_color_override("font_color", MoonTheme.SILVER)
		pic = g
	pic.custom_minimum_size = Vector2(32, 36)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", -2)
	row.add_child(texts)
	var name_label := Label.new()
	name_label.text = title
	name_label.clip_text = true
	name_label.add_theme_font_size_override("font_size", 13 if title.length() < 6 else 12)
	name_label.add_theme_color_override("font_color", MoonTheme.INK)
	texts.add_child(name_label)
	var sub_label := Label.new()
	sub_label.text = sub
	sub_label.clip_text = true
	sub_label.add_theme_font_size_override("font_size", 13)
	sub_label.add_theme_color_override("font_color", sub_color)
	sub_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sub_row := HBoxContainer.new()
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_theme_constant_override("separation", 3)
	texts.add_child(sub_row)
	var lack := TextureRect.new()
	lack.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lack.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lack.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lack.custom_minimum_size = Vector2(14, 14)
	lack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lack.visible = false
	sub_row.add_child(lack)
	sub_row.add_child(sub_label)
	var bar: ProgressBar = _bar(0.0, _node_w - 8.0)
	bar.add_theme_font_size_override("font_size", 1)  # 글이 없어도 글꼴 높이만큼 커져서
	bar.custom_minimum_size.y = 4.0
	bar.position = Vector2(4, NODE_H - 7.0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.visible = false
	parent.add_child(bar)
	bar.set_deferred("size", Vector2(_node_w - 8.0, 4.0))
	return [name_label, sub_label, pic, lack, bar]


func _add_label(parent: Control, text: String, rect: Rect2, color: Color, font: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


## 화면에 보이는 상태 (LOOKS): 가능하지만 재료가 모자라면 short
func look_of(id: String) -> String:
	var st: String = state_of(id)
	return "short" if st == "available" and _short_key(ResearchLogic.data(id)) != "" else st


## 칸 상태: done · current · available · locked
func state_of(id: String) -> String:
	var r: ResearchLogic = _t.research
	if r.done.has(id):
		return "done"
	if r.current == id:
		return "current"
	if r.available(id):
		return "available"
	return "locked"


func rebuild() -> void:
	var r: ResearchLogic = _t.research
	_level_label.text = "연구자 세바스 · 연구대 %d레벨" % r.level
	_rebuild_top()
	# 갈래마다 끝낸 수
	for lane: Array in LANES if not _first else [] as Array[Array]:
		var n_all: int = 0
		var n_done: int = 0
		for id: String in ResearchLogic.order():
			if ResearchLogic.data(id).lane == lane[0] and r.shown(id):
				n_all += 1
				n_done += 1 if r.done.has(id) else 0
		(_lane_counts[lane[0]] as Label).text = "%d / %d칸" % [n_done, n_all]
	if _gate_note != null:
		_gate_note.text = "열림" if r.level >= 2 else "영지 %d단계에 ③이 열려요" % _t.rules.cellar_wall_stage
		_gate_note.add_theme_color_override("font_color", MoonTheme.DONE if r.level >= 2 else MoonTheme.INK2)
	for id: String in node_buttons:
		var b: Button = node_buttons[id]
		var d: ResearchData = ResearchLogic.data(id)
		b.tooltip_text = "%s — %s%s" % [d.display_name, ResearchLogic.opens_text(id), "\n모자란 재료: " + _short_of(d) if look_of(id) == "short" else ""]
		var st: String = state_of(id)
		var parts: Array = _node_parts[id]
		var sub: Label = parts[1]
		var look: String = look_of(id)
		var sub_color: Color = LOOKS[look][1]
		var border: Color = LOOKS[look][1]
		var bg: Color = LOOKS[look][2]
		var width: int = 2
		(parts[3] as TextureRect).visible = look == "short"
		(parts[4] as ProgressBar).visible = look == "current"
		match look:
			"done":
				sub.text = "✓ 완료"
			"current":
				sub.text = "%d시간 남음" % r.hours_left()
				sub_color = Color("c9b4ff")
				width = 3
				(parts[4] as ProgressBar).value = r.progress()
			"available":
				sub.text = "가능 %d시간" % d.hours
			"short":
				var key: String = _short_key(d)
				(parts[3] as TextureRect).texture = BuildingPanel.res_icon(key)
				sub.text = "%d/%d 부족" % [_t.amount_of(key), int(d.cost[key])]
				sub_color = MoonTheme.BLOOD_HI
			_:
				sub.text = "🔒 %d단계" % d.need_stage if d.need_stage > _t.stage else ("🔒 %d레벨" % d.lab_level if d.lab_level > r.level else "🔒 앞 연구")
				border = MoonTheme.LINE
				width = 1
		if id == selected:  # 고른 칸: 상태 색 (금 · 빨강)과 안 헷갈리게 흰 달빛 테두리
			border = MoonTheme.SILVER_HI
			width = 3
		sub.add_theme_color_override("font_color", sub_color)
		(parts[0] as Label).add_theme_color_override("font_color", MoonTheme.INK if st != "locked" else MoonTheme.INK3)
		(parts[2] as Control).modulate = Color(1, 1, 1, 0.45) if st == "locked" else Color.WHITE
		var box := MoonTheme.box(bg, border, width, 0.0)
		var hover := MoonTheme.box(bg.lightened(0.06), MoonTheme.SILVER if id != selected else border, width, 0.0)
		for key: String in ["normal", "pressed", "focus"]:
			b.add_theme_stylebox_override(key, box)
		b.add_theme_stylebox_override("hover", hover)
	_tree.queue_redraw()
	_rebuild_detail()


## 맨 위 줄: 표시 뜻 · 지금 연구 · 가진 연구 재료
func _rebuild_top() -> void:
	var r: ResearchLogic = _t.research
	for c in _top_box.get_children():
		c.queue_free()
	for look: String in LOOKS if not _first else {}:
		var l := Label.new()
		l.text = String(LOOKS[look][0])
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", LOOKS[look][1] as Color)
		_top_box.add_child(l)
	if r.current != "":
		var now := Label.new()
		now.name = "ResearchNow"
		now.text = "▶ %s %d%% · 남은 %d시간" % [ResearchLogic.data(r.current).display_name, int(round(r.progress() * 100.0)), r.hours_left()]
		now.add_theme_font_size_override("font_size", 13)
		now.add_theme_color_override("font_color", Color("d9c8ff"))
		_top_box.add_child(now)
		var bar: Control = _bar(r.progress(), 120.0)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_top_box.add_child(bar)
	var have: Dictionary = {}
	for id: String in ResearchLogic.order():
		if r.done.has(id):
			continue  # 남은 연구에 드는 재료만
		if not _seen(id):
			continue
		for key: String in ResearchLogic.data(id).cost:
			if not key in ["wood", "stone", "gold", "plank", "brick"]:  # 자원 바에 있는 것은 빼고 연구 재료만
				have[key] = true
	var parts: PackedStringArray = []
	for key: String in have:
		parts.append("%s %d" % [_t.material_label(key), _t.amount_of(key)])
	var mats := Label.new()
	mats.text = "연구 재료  " + "  ".join(parts) if not parts.is_empty() else "지금 할 수 있는 연구"
	mats.clip_text = true  # 길면 잘림 (창 폭을 밀어내지 않게)
	mats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mats.tooltip_text = mats.text
	mats.mouse_filter = Control.MOUSE_FILTER_PASS
	mats.add_theme_font_size_override("font_size", 13)
	mats.add_theme_color_override("font_color", MoonTheme.INK2)
	_top_box.add_child(mats)


## 모자란 첫 재료 ("" = 다 있음)
func _short_key(d: ResearchData) -> String:
	for key: String in d.cost:
		if _t.amount_of(key) < int(d.cost[key]):
			return key
	return ""


## 「짐승 힘줄 1/3」 ("" = 다 있음)
func _short_of(d: ResearchData) -> String:
	var key: String = _short_key(d)
	return "%s %d/%d" % [_t.material_label(key), _t.amount_of(key), int(d.cost[key])] if key != "" else ""


func _rebuild_detail() -> void:
	for c in _detail.get_children():
		c.queue_free()
	var r: ResearchLogic = _t.research
	var d: ResearchData = ResearchLogic.data(selected)
	var pic := PanelContainer.new()
	pic.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.BUTTON, MoonTheme.BLOOD_HI, 2, 4.0))
	pic.custom_minimum_size = Vector2(56, 56)
	_detail.add_child(pic)
	var art: Texture2D = PixelArt.research_art(d)
	if art != null:
		var tr := TextureRect.new()
		tr.texture = art
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.add_child(tr)
	else:
		var g := Label.new()
		g.text = d.glyph
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		g.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		g.add_theme_font_size_override("font_size", 28)
		g.add_theme_color_override("font_color", MoonTheme.SILVER)
		pic.add_child(g)
	_build_words(d)
	var need: Array = []
	if not d.parents.is_empty():
		var names: PackedStringArray = []
		for p in d.parents:
			names.append("%s%s" % [ResearchLogic.data(String(p)).display_name, " ✓" if r.done.has(String(p)) else ""])
		need.append([" 또는 ".join(names), MoonTheme.INK if r.parents_done(selected) else MoonTheme.BLOOD_HI])
	if d.lab_level > r.level:
		need.append(["영지 %d단계 (승급 의식)" % maxi(d.need_stage, _t.rules.cellar_wall_stage), MoonTheme.BLOOD_HI])  # C-200 · C-202
	elif d.need_stage > _t.stage:  # C-201
		need.append(["영지 %d단계 (승급 의식)" % d.need_stage, MoonTheme.BLOOD_HI])
	if need.is_empty():
		need.append(["—", MoonTheme.INK3])
	_column("앞 연구", need)
	_build_costs(r, d)
	_column("시간", [["%d시간" % d.hours, MoonTheme.INK]])
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_child(gap)
	var st: String = state_of(selected)
	start_button = null
	if st == "done":
		var end := Label.new()
		end.name = "ResearchDone"
		end.text = "연구 끝"
		end.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		end.add_theme_color_override("font_color", MoonTheme.DONE)
		_detail.add_child(end)
		return
	if st == "current":
		var bar: Control = _bar(r.progress(), 200.0)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_detail.add_child(bar)
		return
	start_button = Button.new()
	start_button.name = "ResearchStart"
	start_button.text = "연구하기"
	start_button.focus_mode = Control.FOCUS_NONE
	start_button.custom_minimum_size = Vector2(130, 44)
	start_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	start_button.add_theme_font_size_override("font_size", 15)
	start_button.disabled = not r.can_start(_t, selected)
	MoonTheme.style_button(start_button, 8.0)
	for key: String in ["normal", "hover", "pressed"]:  # 누를 수 있으면 청록
		start_button.add_theme_stylebox_override(key, MoonTheme.box(MoonTheme.DONE_BG.lightened(0.08 if key == "hover" else 0.0), MoonTheme.DONE, 2, 8.0))
	start_button.pressed.connect(func() -> void:
		if _t.research.start(_t, selected):
			changed.emit()
			rebuild())
	_detail.add_child(start_button)


## 이름과 여는 것 한 줄
func _build_words(d: ResearchData) -> void:
	var name_col := VBoxContainer.new()
	name_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_col.custom_minimum_size = Vector2(250, 0)
	_detail.add_child(name_col)
	var title := Label.new()
	title.name = "ResearchTitle"
	title.text = d.display_name
	GameTheme.title(title, 20)
	title.add_theme_color_override("font_color", MoonTheme.INK)
	name_col.add_child(title)
	var opens := Label.new()
	opens.text = ResearchLogic.opens_text(selected)
	opens.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	opens.add_theme_font_size_override("font_size", 13)
	opens.add_theme_color_override("font_color", MoonTheme.INK2)
	name_col.add_child(opens)


## 재료 · 바꿔 쓰기 (C-320)
func _build_costs(r: ResearchLogic, d: ResearchData) -> void:
	var mats: Array = []
	var paid: bool = state_of(selected) in ["done", "current"]  # 이미 낸 재료: 흐린 글자
	for key: String in d.cost:
		var have: int = _t.amount_of(key)
		var want: int = int(d.cost[key])
		var line: String = "%s %d / %d" % [_t.material_label(key), have, want] + (" · 밤의 강적에게서" if key == "realm_mark" else "")
		if paid:
			mats.append([line, MoonTheme.INK3])
		elif have >= want:
			mats.append([line, MoonTheme.INK])
		else:
			mats.append(_short_line(key, line, want))
	_column("재료", mats)
	var offer: Dictionary = r.swap_offer(_t, selected) if state_of(selected) in ["short", "available"] else {}
	if not offer.is_empty():  # 다른 방향 재료 2 → 모자란 재료 1 (C-320)
		var swap := Button.new()
		swap.name = "ResearchSwap"
		swap.text = "%s\n바꿔서 %s 1" % [TerritoryLogic.cost_text(offer.pay), Goods.title(String(offer.want))]
		swap.tooltip_text = "다른 방향의 재료 %d개를 모자란 재료 하나로 바꿉니다" % ResearchLogic.SWAP_COST
		swap.focus_mode = Control.FOCUS_NONE
		swap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		MoonTheme.style_button(swap)
		swap.add_theme_font_size_override("font_size", 13)
		swap.pressed.connect(func() -> void:
			if _t.research.swap(_t, selected):
				changed.emit()
				rebuild())
		_detail.add_child(swap)


## 모자란 재료 한 줄 (C-318): 밤 재료 = 누르면 얻는 칸 지도 · 영지 재료 = 누르면 어디서 만드는지 한 줄. 누를 것이 없으면 빨간 글자
func _short_line(key: String, line: String, want: int) -> Variant:
	var from_night: bool = _t.rules.material_dir.has(key)
	if (from_night and not _map_ok) or (not from_night and not HOME_HINTS.has(key)):
		return [line, MoonTheme.BLOOD_HI]
	var b := LinkButton.new()
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", MoonTheme.BLOOD_HI)
	b.add_theme_color_override("font_pressed_color", MoonTheme.BLOOD_HI)
	for state: String in ["font_hover_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, MoonTheme.BLOOD_HI.lightened(0.35))
	if from_night:
		b.name = "MatMap_" + key
		b.text = "🗺 " + line
		b.underline = LinkButton.UNDERLINE_MODE_ALWAYS
		b.tooltip_text = "밤 지도에서 얻는 칸 보기"
		b.pressed.connect(func() -> void: map_wanted.emit(key, want))
	else:
		b.name = "MatHint_" + key
		b.text = line
		b.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
		b.tooltip_text = String(HOME_HINTS[key])
		b.pressed.connect(func() -> void: b.text = "%s — %s" % [line, HOME_HINTS[key]])
	return b


## 아래 띠 한 칸: 위 작은 이름표 + 아래 글 줄들 ([글, 색] 또는 버튼)
func _column(label: String, lines: Array) -> void:
	var col := VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_theme_constant_override("separation", 0)
	_detail.add_child(col)
	var name_label := Label.new()
	name_label.text = label
	name_label.add_theme_font_size_override("font_size", 13)
	name_label.add_theme_color_override("font_color", MoonTheme.INK3)
	col.add_child(name_label)
	for l: Variant in lines:
		if l is Control:
			col.add_child(l)
			continue
		var text := Label.new()
		text.text = String(l[0])
		text.add_theme_font_size_override("font_size", 14)
		text.add_theme_color_override("font_color", l[1] as Color)
		col.add_child(text)


func _bar(ratio: float, width: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(width, 10)
	bar.size = Vector2(width, 10)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.value = ratio
	bar.add_theme_stylebox_override("background", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 1, 0.0))
	bar.add_theme_stylebox_override("fill", MoonTheme.box(MoonTheme.DOING, MoonTheme.DOING, 0, 0.0))
	return bar


## 갈래 띠 · 칸막이 · 칸끼리 꺾인 줄 (앞 칸이 끝났으면 청록)
func _draw_tree() -> void:
	if _first:
		return
	var w: float = _tree.size.x
	for lane: Array in LANES:
		var ly: Vector2 = _lane_y[lane[0]]
		_tree.draw_rect(Rect2(0, ly.x, LABEL_W, ly.y), Color(1, 1, 1, 0.02))
		_tree.draw_line(Vector2(0, ly.x + ly.y), Vector2(w, ly.x + ly.y), MoonTheme.LINE, 1.5)
		_tree.draw_line(Vector2(LABEL_W, ly.x), Vector2(LABEL_W, ly.x + ly.y), MoonTheme.LINE, 1.5)
	_tree.draw_line(Vector2(0, COL_HEAD_H), Vector2(w, COL_HEAD_H), MoonTheme.LINE, 1.5)
	var gx: float = _gate_x()
	var gate_bg: Color = Color(MoonTheme.DOING, 0.16 if _t.research.level < 2 else 0.06)
	_tree.draw_rect(Rect2(gx, 0, GATE_W, _tree.size.y), gate_bg)
	_tree.draw_rect(Rect2(gx, 0, GATE_W, COL_HEAD_H), Color(MoonTheme.DOING, 0.35))
	_tree.draw_dashed_line(Vector2(gx, COL_HEAD_H), Vector2(gx, _tree.size.y), Color(1, 1, 1, 0.7), 1.5, 5.0)
	_tree.draw_dashed_line(Vector2(gx + GATE_W, COL_HEAD_H), Vector2(gx + GATE_W, _tree.size.y), Color(1, 1, 1, 0.7), 1.5, 5.0)
	for id: String in node_buttons:
		var d: ResearchData = ResearchLogic.data(id)
		var to: Control = node_buttons[id]
		for p in d.parents:
			if not node_buttons.has(String(p)):
				continue
			_elbow(node_buttons[String(p)], to, _t.research.done.has(String(p)))


func _elbow(from: Control, to: Control, lit: bool) -> void:
	if to.position.x <= from.position.x:  # 바로 아래 칸 (풀무 → 담금질, C-280): 곧은 세로줄
		var top: Vector2 = from.position + Vector2(from.size.x / 2.0, from.size.y)
		_tree.draw_line(top, Vector2(top.x, to.position.y), MoonTheme.DONE if lit else MoonTheme.LINE.lightened(0.15), 2.0)
		return
	var a: Vector2 = from.position + Vector2(from.size.x, from.size.y / 2.0)
	var b: Vector2 = to.position + Vector2(0, to.size.y / 2.0)
	var mx: float = b.x - 10.0
	var color: Color = MoonTheme.DONE if lit else MoonTheme.LINE.lightened(0.15)
	_tree.draw_polyline(PackedVector2Array([a, Vector2(mx, a.y), Vector2(mx, b.y), b]), color, 2.0)
