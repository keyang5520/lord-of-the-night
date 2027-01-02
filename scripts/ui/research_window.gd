class_name ResearchWindow
extends Control
## 연구 창 (C-154 · C-180 「달밤의 성채」, screens.md 「연구 창」): 지하실 연구대 (또는 세바스)를 누르면 가운데 큰 창. 열린 동안 영지 시계 멈춤 (territory_scene이 봄).
## 가운데 = 갈래 5줄 가로 나무 (재료 · 쇠 / 살림 · 돌봄 / 먹거리 · 사냥 / 주거 / 피 · 지하실, research.csv lane · lane_row · step), 승급마다 세로 칸막이. 나무가 창보다 넓어 옆 · 아래로 넘김.
## 아래 띠 = 고른 칸: 왼쪽 그림과 끝나면 좋아지는 것 · 가운데 재료 그림 칸 · 오른쪽 시간과 큰 「연구하기」 (못 하면 까닭). 웹으로 치면 영지 페이지 위 모달 (가로 스윔레인 트리 + 하단 상세 바).

signal closed
## 연구를 시작했을 때 (영지 화면이 자원 바 · 배지를 다시 그림)
signal changed

## 갈래: id → [이름, 아이콘 (assets/pixel/icons), 갈래 안 줄 수]
const LANES: Array[Array] = [
	["material", "재료 · 쇠", "iron", 4],
	["life", "살림 · 돌봄", "servants", 3],
	["food", "먹거리 · 사냥", "food", 3],
	["home", "주거", "house", 2],
	["blood", "피 · 지하실", "blood", 3],
]
const LABEL_W: float = 140.0
const GATE_W: float = 40.0
## 칸 하나의 가장 좁은 폭 (칸 + 틈)
const MIN_PITCH: float = 184.0
const NODE_H: float = 54.0
const ROW_PITCH: float = 62.0
const COL_HEAD_H: float = 26.0
const STEPS: int = 8
## 갈래마다 줄 수
var _rows: Dictionary = {}
## 승급 칸막이: 그 앞에 서는 칸 → 필요한 영지 단계 (2 = 1승급)
const GATES: Dictionary = {5: 2, 7: 3, 8: 4}
const RANK_HEADS: Dictionary = {1: "승급 전", 5: "1승급", 7: "2승급", 8: "3승급"}
## 칸 상태 다섯 (C-307): 상태 → [이름, 테두리 · 글 색, 바탕]. 색만으로 나누지 않게 칸마다 ✓ · 막대 · 시간 · 재료 그림 · 🔒도 붙음
const LOOKS: Dictionary = {
	"done": ["✓ 완료", MoonTheme.DONE, MoonTheme.DONE_BG],
	"current": ["▶ 연구 중", MoonTheme.DOING, MoonTheme.BUTTON_ON],
	"available": ["◆ 지금 가능", Color("ffd76a"), Color("5a431c")],
	"short": ["✕ 재료 부족", Color(MoonTheme.BLOOD, 0.75), MoonTheme.PARCH2],
	"locked": ["🔒 잠김", MoonTheme.INK3, MoonTheme.PARCH2],
}

## 마지막에 본 칸 (게임이 켜 있는 동안만 기억)
static var last: String = ""

var _t: TerritoryLogic
var selected: String = ""
var _panel: PanelContainer
var _tree: Control
var _detail: HBoxContainer
var _scroll: ScrollContainer
var _top_box: HBoxContainer
var _level_label: Label
## 칸 버튼: id → Button (테스트가 누름) · 칸 안 글: id → [이름 Label, 아래 Label, 그림 Control, 모자란 재료 그림 TextureRect, 연구 중 막대 ProgressBar]
var node_buttons: Dictionary = {}
var _node_parts: Dictionary = {}
## 갈래 이름 칸의 「n / m칸」 · 갈래 위쪽 y · 높이
var _lane_counts: Dictionary = {}
var _lane_y: Dictionary = {}
## 칸막이 글: 갈래마다 하나씩 [Label, 필요한 영지 단계]
var _gate_notes: Array[Array] = []
var _node_w: float = 118.0
var _pitch: float = 130.0
var start_button: Button
## 첫 연구를 끝내기 전: 나무 전체 (잠긴 칸 20여 개) 대신 지금 할 수 있는 것만 이름 · 하는 일로 한 줄씩
var _first: bool = false
const FIRST_STUDY: String = "farming"
const FIRST_ROW_H: float = 70.0
const FIRST_NOTE: String = "연구를 하나 끝내면 다음 칸들이 나무로 펼쳐집니다."


func setup(territory: TerritoryLogic) -> void:
	_t = territory
	var r: ResearchLogic = _t.research
	_first = r.done.is_empty()
	if r.current != "":
		selected = r.current
	elif _first and r.available(FIRST_STUDY):
		selected = FIRST_STUDY
	elif not _first and last != "" and r.shown(last) and not r.done.has(last):
		selected = last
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
	var box_size := Vector2(minf(1180.0, view.x - 16.0), minf(664.0, view.y - 16.0))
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
	_scroll = scroll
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
	_detail.custom_minimum_size = Vector2(0, 124)
	_detail.add_theme_constant_override("separation", 20)
	bottom.add_child(_detail)
	_layout_tree(box_size.x - 4.0)
	rebuild()
	await get_tree().process_frame
	if node_buttons.has(selected):  # 고른 칸이 아래 갈래 (주거 · 피)면 보이게 굴림
		scroll.ensure_control_visible(node_buttons[selected])


## 머리 띠: 세바스 · 「지하 연구실 · 연구 나무」 | 연구대 n레벨 · ✕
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
	sebas.custom_minimum_size = Vector2(32, 32)
	sebas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(sebas)
	var title := Label.new()
	title.text = "지하 연구실 · 연구 나무"
	title.add_theme_font_size_override("font_size", DayKit.TITLE)
	title.add_theme_color_override("font_color", MoonTheme.INK)
	head.add_child(title)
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
	back.custom_minimum_size = Vector2(34, 34)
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


## 나무 칸 자리: 갈래 이름 칸 + 8칸 (승급마다 칸막이)
func _layout_tree(width: float) -> void:
	if _first:
		_layout_first(width)
		return
	for id: String in ResearchLogic.order().filter(_t.research.shown):
		var shown: ResearchData = ResearchLogic.data(id)
		_rows[shown.lane] = maxi(int(_rows.get(shown.lane, 1)), shown.lane_row + 1)
	_pitch = maxf((width - LABEL_W - GATE_W * GATES.size() - 12.0) / STEPS, MIN_PITCH)
	_node_w = minf(_pitch - 12.0, 176.0)
	width = _col_x(STEPS) + _pitch + 4.0
	var y: float = COL_HEAD_H
	for lane: Array in LANES:
		_lane_y[lane[0]] = Vector2(y, _lane_h(_rows_of(lane)))
		y += _lane_h(_rows_of(lane))
	_tree.custom_minimum_size = Vector2(width, y + 6.0)
	# 칸 머리 · 칸막이 글
	for step: int in RANK_HEADS:
		var last: int = STEPS + 1
		for next: int in GATES:
			if next > step:
				last = mini(last, next)
		_add_label(_tree, RANK_HEADS[step], Rect2(_col_x(step), 2, (last - step) * _pitch, COL_HEAD_H - 4), Color("f0c75e"), 13)
	for step: int in GATES:
		for lane: Array in LANES:
			var ly: Vector2 = _lane_y[lane[0]]
			_gate_notes.append([_add_label(_tree, "", Rect2(_gate_x(step), ly.x, GATE_W, ly.y), MoonTheme.INK2, 13), int(GATES[step])])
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
		ic.custom_minimum_size = Vector2(32, 32)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		box.add_child(ic)
		var names := VBoxContainer.new()
		names.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		names.add_theme_constant_override("separation", 0)
		box.add_child(names)
		var n := Label.new()
		n.text = String(lane[1])
		n.add_theme_font_size_override("font_size", 15 if n.text.length() < 7 else 13)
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
	_node_w = 176.0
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
	var note: Label = _add_label(_tree, FIRST_NOTE, Rect2(40.0, y + 8.0, width - 80.0, 28.0), MoonTheme.INK2, 15)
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
	return 78.0 if rows == 1 else 14.0 + rows * ROW_PITCH


## 칸 왼쪽 x (앞에 선 칸막이 폭만큼 오른쪽)
func _col_x(step: int) -> float:
	return LABEL_W + 8.0 + (step - 1) * _pitch + GATE_W * GATES.keys().filter(func(gate: int) -> bool: return gate <= step).size()


func _gate_x(step: int) -> float:
	return _col_x(step) - GATE_W


## 칸막이 글 (세로): 「1승급 뒤」 → 승급했는데 벽이 남았으면 「무너진 벽」 → 「열림」
func _gate_text(need_stage: int) -> String:
	if _t.stage < need_stage:
		return ResearchLogic.rank_text(need_stage)
	return "무너진 벽" if need_stage == 2 and _t.research.level < 2 else "열림"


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
	pic.custom_minimum_size = Vector2(40, 40)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var texts := VBoxContainer.new()
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var name_label := Label.new()
	name_label.text = title
	name_label.clip_text = true
	name_label.add_theme_font_size_override("font_size", 15 if ThemeDB.fallback_font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x <= _node_w - 60.0 else 13)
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
	lack.custom_minimum_size = Vector2(16, 16)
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


## Esc = 닫기 · 방향키 = 옆 칸 · Enter = 연구하기
func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or ConfirmBox.is_open():
		return
	var way: Vector2 = Vector2.ZERO
	for action: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if event.is_action_pressed(action[0], true):
			way = action[1]
	if way != Vector2.ZERO:
		get_viewport().set_input_as_handled()
		_step(way)
	elif event.is_echo():
		return
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		UiSounds.cue("cancel")
		close()
	elif event.is_action_pressed("ui_accept") and not event.is_action_pressed("time_pause") and is_instance_valid(start_button) and not start_button.disabled:
		get_viewport().set_input_as_handled()
		start_button.pressed.emit()


## 그쪽에서 가장 가까운 칸 (옆길로 벗어난 만큼 멀게 셈)
func _step(way: Vector2) -> void:
	var from: Vector2 = (node_buttons[selected] as Control).position
	var best: String = ""
	var best_far: float = INF
	for id: String in node_buttons:
		var gap: Vector2 = (node_buttons[id] as Control).position - from
		var ahead: float = gap.dot(way)
		if id == selected or ahead < 8.0:
			continue
		var far: float = ahead + absf(gap.dot(way.orthogonal())) * 3.0
		if far < best_far:
			best_far = far
			best = id
	if best != "":
		selected = best
		rebuild()
		_scroll.ensure_control_visible(node_buttons[best])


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
			if ResearchLogic.data(id).lane == lane[0] and r.shown(id) and (not ResearchLogic.put_off(id) or r.done.has(id)):
				n_all += 1
				n_done += 1 if r.done.has(id) else 0
		(_lane_counts[lane[0]] as Label).text = "%d / %d칸" % [n_done, n_all]
	for note: Array in _gate_notes:
		var gate: String = _gate_text(int(note[1]))
		(note[0] as Label).text = "\n".join(gate.replace(" ", "").split(""))
		(note[0] as Label).add_theme_color_override("font_color", MoonTheme.DONE if gate == "열림" else MoonTheme.INK2)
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
				sub.text = "지금 가능 · %d시간" % d.hours
				width = 3
			"short":
				var key: String = _short_key(d)
				(parts[3] as TextureRect).texture = DayKit.goods(key)
				sub.text = "%s %d/%d" % [_t.material_label(key).get_slice(" (", 0), _t.amount_of(key), int(d.cost[key])]
				if ThemeDB.fallback_font.get_string_size(sub.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x > _node_w - 80.0:  # 이름이 길면 그림과 수만
					sub.text = sub.text.get_slice(" ", sub.text.get_slice_count(" ") - 1)
				sub_color = MoonTheme.BLOOD_HI
			_:
				sub.text = "🔒 " + r.lock_text(id)
				border = MoonTheme.LINE
				width = 1
		if id == selected:  # 고른 칸: 상태 색 (금 · 빨강)과 안 헷갈리게 흰 달빛 테두리
			border = MoonTheme.SILVER_HI
			width = 3
		sub.add_theme_color_override("font_color", sub_color)
		(parts[0] as Label).add_theme_color_override("font_color", Color("fff1c4") if look == "available" else (MoonTheme.INK if st != "locked" else MoonTheme.INK3))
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
		if not _seen(id) or ResearchLogic.put_off(id):
			continue
		for key: String in ResearchLogic.data(id).cost:
			if not key in ["wood", "stone", "gold", "plank", "brick"]:  # 자원 바에 있는 것은 빼고 연구 재료만
				have[key] = true
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_box.add_child(gap)
	if have.is_empty():
		_top_box.add_child(DayKit.text("지금 할 수 있는 연구", DayKit.NOTE, MoonTheme.INK2))
	for key: String in have:  # 연구 재료: 그림과 가진 수 (마우스 = 이름 · 얻는 방향)
		var one := DayKit.row(3)
		one.mouse_filter = Control.MOUSE_FILTER_STOP
		one.tooltip_text = "%s %d" % [_t.material_label(key), _t.amount_of(key)]
		one.add_child(DayKit.picture(DayKit.goods(key), 24.0))
		one.add_child(DayKit.text(str(_t.amount_of(key)), DayKit.BODY, MoonTheme.INK if _t.amount_of(key) > 0 else MoonTheme.INK3))
		_top_box.add_child(one)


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
	last = selected
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var r: ResearchLogic = _t.research
	var d: ResearchData = ResearchLogic.data(selected)
	_build_words(r, d)
	if not ResearchLogic.put_off(selected) or r.done.has(selected):  # 2 · 3승급 칸은 이름과 여는 것만
		_build_costs(r, d)
	else:
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_detail.add_child(gap)
	_build_start(r, d)


## 왼쪽: 큰 그림 · 이름 · 끝나면 무엇이 좋아지나 · 앞 연구
func _build_words(r: ResearchLogic, d: ResearchData) -> void:
	var left := DayKit.row(12)
	left.custom_minimum_size.x = 320.0
	_detail.add_child(left)
	var pic := PanelContainer.new()
	pic.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.BUTTON, LOOKS[look_of(selected)][1], 2, 4.0))
	pic.custom_minimum_size = Vector2(92, 92)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_child(pic)
	var art: Texture2D = PixelArt.research_art(d)
	if art != null:
		pic.add_child(DayKit.picture(art, 80.0))
	else:
		var g := DayKit.text(d.glyph, 32, MoonTheme.SILVER)
		g.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pic.add_child(g)
	var words := DayKit.column(2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(words)
	var title := Label.new()
	title.name = "ResearchTitle"
	title.text = d.display_name
	title.add_theme_font_size_override("font_size", DayKit.TITLE)
	title.add_theme_color_override("font_color", MoonTheme.INK)
	words.add_child(title)
	if not r.done.has(selected):
		words.add_child(DayKit.text("끝나면", DayKit.NOTE, MoonTheme.INK3))
	words.add_child(DayKit.text(ResearchLogic.opens_text(selected), DayKit.BODY, MoonTheme.INK, 222.0))


## 가운데: 재료 그림 칸 (모자란 붉은 칸을 누르면 얻는 곳) · 바꿔 쓰기 (C-320)
func _build_costs(r: ResearchLogic, d: ResearchData) -> void:
	var col := DayKit.column(6)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_child(col)
	var head := DayKit.row(10)
	col.add_child(head)
	var paid: bool = state_of(selected) in ["done", "current"]
	head.add_child(DayKit.text("재료", DayKit.NOTE, MoonTheme.INK3))
	if paid:
		head.add_child(DayKit.text("이미 냈습니다", DayKit.NOTE, MoonTheme.DONE))
	elif _short_key(d) != "":
		head.add_child(DayKit.text("붉은 칸을 누르면 얻는 곳", DayKit.NOTE, MoonTheme.BLOOD_HI))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	col.add_child(flow)
	for key: String in d.cost:
		var want: int = int(d.cost[key])
		var tile: Control = MaterialLink.tile(_t, key, want if paid else _t.amount_of(key), want, false)
		tile.size_flags_horizontal = Control.SIZE_FILL
		tile.custom_minimum_size.x = 124.0  # 좁은 화면에서도 넷씩
		tile.modulate.a = 0.5 if paid else 1.0
		flow.add_child(tile)
	var offer: Dictionary = r.swap_offer(_t, selected) if state_of(selected) in ["short", "available"] else {}
	if not offer.is_empty():  # 다른 방향 재료 2 → 모자란 재료 1 (C-320)
		var swap := Button.new()
		swap.name = "ResearchSwap"
		swap.text = "%s → %s 1" % [TerritoryLogic.cost_text(offer.pay), Goods.title(String(offer.want))]
		swap.tooltip_text = "다른 방향의 재료 %d개를 모자란 재료 하나로 바꿉니다" % ResearchLogic.SWAP_COST
		swap.focus_mode = Control.FOCUS_NONE
		MoonTheme.style_button(swap)
		swap.add_theme_font_size_override("font_size", DayKit.NOTE)
		swap.pressed.connect(func() -> void:
			if _t.research.swap(_t, selected):
				changed.emit()
				rebuild())
		head.add_child(swap)


## 못 하는 까닭 한 줄 ("" = 할 수 있음)
func why_not(id: String) -> String:
	var r: ResearchLogic = _t.research
	var d: ResearchData = ResearchLogic.data(id)
	if r.useless(id):
		return SecretLogic.NO_NEED
	if d.need_stage > _t.stage:
		return "%s에 할 수 있습니다" % ResearchLogic.rank_text(d.need_stage)
	if d.lab_level > r.level:
		return "지하실의 무너진 벽을 먼저 치워야 합니다"
	if not r.parents_done(id):
		var names: Array = Array(d.parents).map(func(p: Variant) -> String: return ResearchLogic.data(String(p)).display_name)
		return "「%s」부터 끝내야 합니다" % "」 또는 「".join(names)
	if r.current != "":
		return "「%s」 연구가 끝나야 합니다" % ResearchLogic.data(r.current).display_name
	return "재료가 모자랍니다" if _short_key(d) != "" else ""


## 오른쪽: 걸리는 시간 · 까닭 · 큰 [연구하기]
func _build_start(r: ResearchLogic, d: ResearchData) -> void:
	var box := DayKit.column(6)
	box.custom_minimum_size.x = 210.0
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	_detail.add_child(box)
	start_button = null
	match state_of(selected):
		"done":
			var end := DayKit.text("✓ 연구 끝", DayKit.HEAD, MoonTheme.DONE)
			end.name = "ResearchDone"
			end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(end)
			return
		"current":
			var left := DayKit.text("연구 중 · %d시간 남음" % r.hours_left(), DayKit.BODY, Color("d9c8ff"))
			left.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(left)
			box.add_child(_bar(r.progress(), 200.0))
			return
	if not ResearchLogic.put_off(selected):
		var hours := DayKit.text("%d시간 걸립니다" % d.hours, DayKit.BODY, MoonTheme.INK)
		hours.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(hours)
	start_button = Button.new()
	start_button.name = "ResearchStart"
	start_button.text = "연구하기"
	start_button.focus_mode = Control.FOCUS_NONE
	start_button.custom_minimum_size = Vector2(0, 46)
	start_button.disabled = not r.can_start(_t, selected)
	MoonTheme.style_button(start_button, 8.0)
	start_button.add_theme_font_size_override("font_size", DayKit.HEAD)
	for key: String in ["normal", "hover", "pressed"]:  # 누를 수 있으면 청록
		start_button.add_theme_stylebox_override(key, MoonTheme.box(MoonTheme.DONE_BG.lightened(0.16 if key == "hover" else 0.08), MoonTheme.DONE, 2, 8.0))
	start_button.pressed.connect(func() -> void:
		if _t.research.start(_t, selected):
			changed.emit()
			rebuild())
	box.add_child(start_button)
	var why: String = why_not(selected)
	if why != "":
		var words := DayKit.text(why, DayKit.NOTE, MoonTheme.BLOOD_HI, 210.0)
		words.name = "ResearchWhy"
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(words)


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
	for step: int in GATES:
		var gx: float = _gate_x(step)
		var shut: bool = _gate_text(int(GATES[step])) != "열림"
		_tree.draw_rect(Rect2(gx, 0, GATE_W, _tree.size.y), Color(MoonTheme.DOING, 0.16 if shut else 0.06))
		for x: float in [gx, gx + GATE_W]:
			_tree.draw_line(Vector2(x, 0), Vector2(x, _tree.size.y), Color(MoonTheme.DOING, 0.6), 1.5)
	for id: String in node_buttons:
		var d: ResearchData = ResearchLogic.data(id)
		var to: Control = node_buttons[id]
		for p in d.parents:
			if not node_buttons.has(String(p)):
				continue
			_elbow(node_buttons[String(p)], to, _t.research.done.has(String(p)))


func _elbow(from: Control, to: Control, lit: bool) -> void:
	if to.position.x <= from.position.x:  # 바로 아래 칸 (대장간 불 피우기 → 장비 강화, C-280): 곧은 세로줄
		var top: Vector2 = from.position + Vector2(from.size.x / 2.0, from.size.y)
		_tree.draw_line(top, Vector2(top.x, to.position.y), MoonTheme.DONE if lit else MoonTheme.LINE.lightened(0.15), 2.0)
		return
	var a: Vector2 = from.position + Vector2(from.size.x, from.size.y / 2.0)
	var b: Vector2 = to.position + Vector2(0, to.size.y / 2.0)
	var mx: float = b.x - 10.0
	var color: Color = MoonTheme.DONE if lit else MoonTheme.LINE.lightened(0.15)
	_tree.draw_polyline(PackedVector2Array([a, Vector2(mx, a.y), Vector2(mx, b.y), b]), color, 2.0)
