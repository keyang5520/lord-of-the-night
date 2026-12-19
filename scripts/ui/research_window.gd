class_name ResearchWindow
extends Control
## 연구 창 (C-154, screens.md 「연구 창」): 지하실 연구대 (또는 세바스)를 누르면 가운데 큰 창. 열린 동안 영지 시계 멈춤 (territory_scene이 봄).
## 왼쪽 약 65% = 연구 나무 (research.csv row · col, 칸끼리 점선, 휠 스크롤) · 오른쪽 약 35% = 고른 칸 (연다 · 요구 · 재료 · 시간) + 「연구하기」 하나.
## 어디서 재료가 나오는지 · 「한 번에 하나」 같은 규칙 글은 쓰지 않음. 웹으로 치면 영지 페이지 위 모달 (트리 + 상세 패널).

signal closed
## 연구를 시작했을 때 (영지 화면이 자원 바 · 배지를 다시 그림)
signal changed

const GOLD: Color = Color(1.0, 0.82, 0.3)
const ORANGE: Color = Color(1.0, 0.6, 0.2)
const GREEN: Color = Color(0.3, 0.75, 0.35)
const RED: Color = Color(1.0, 0.4, 0.35)
const NODE_SIZE: Vector2 = Vector2(150, 92)
const ROW_GAP: float = 120.0

var _t: TerritoryLogic
var selected: String = ""
var _panel: PanelContainer
var _tree: Control
var _detail: VBoxContainer
var _top_box: HBoxContainer
## 칸 버튼: id → Button (테스트가 누름)
var node_buttons: Dictionary = {}
var start_button: Button


func setup(territory: TerritoryLogic) -> void:
	_t = territory
	var r: ResearchLogic = _t.research
	if r.current != "":
		selected = r.current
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
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var view: Vector2 = size
	var box_size := Vector2(minf(1060.0, view.x * 0.94), minf(600.0, view.y * 0.92))
	_panel = PanelContainer.new()
	_panel.name = "ResearchPanel"
	_panel.position = (view - box_size) / 2.0
	_panel.size = box_size
	_panel.custom_minimum_size = box_size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.08, 0.98)
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_panel.add_child(col)
	_top_box = HBoxContainer.new()
	_top_box.add_theme_constant_override("separation", 12)
	col.add_child(_top_box)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	col.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.name = "TreeScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_stretch_ratio = 1.85
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_tree = Control.new()
	_tree.name = "ResearchTree"
	_tree.draw.connect(_draw_lines)
	scroll.add_child(_tree)
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color(0.11, 0.1, 0.13)
	rs.set_content_margin_all(12)
	right.add_theme_stylebox_override("panel", rs)
	body.add_child(right)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 8)
	right.add_child(_detail)
	# 나무 칸 자리: 폭은 스크롤 칸 폭 (첫 프레임 뒤에 정해지므로 상자 폭에서 어림)
	var tree_w: float = (box_size.x - 36.0) * 1.85 / 2.85 - 14.0
	var rows: int = 0
	for id: String in ResearchLogic.order():
		rows = maxi(rows, ResearchLogic.data(id).row)
	_tree.custom_minimum_size = Vector2(tree_w, rows * ROW_GAP - (ROW_GAP - NODE_SIZE.y) + 16.0)
	for id: String in ResearchLogic.order():
		var d: ResearchData = ResearchLogic.data(id)
		var b := Button.new()
		b.name = "Node_" + id
		b.focus_mode = Control.FOCUS_NONE
		b.position = Vector2(d.col * (tree_w - NODE_SIZE.x), (d.row - 1) * ROW_GAP + 8.0)
		b.size = NODE_SIZE
		b.custom_minimum_size = NODE_SIZE
		b.clip_text = true
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_font_size_override("font_size", 11)
		b.pressed.connect(func() -> void:
			selected = id
			rebuild())
		_tree.add_child(b)
		node_buttons[id] = b
	rebuild()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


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
	# 맨 위: ← 지하 연구실 · 지금 연구 상자
	for c in _top_box.get_children():
		c.queue_free()
	var back := Button.new()
	back.name = "ResearchBack"
	back.text = "← 지하 연구실"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(close)
	_top_box.add_child(back)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_top_box.add_child(fill)
	if r.current != "":
		var now := Label.new()
		now.name = "ResearchNow"
		now.text = "지금 연구: %s · 남은 %d시간" % [ResearchLogic.data(r.current).display_name, r.hours_left()]
		_top_box.add_child(now)
		_top_box.add_child(_bar(r.progress(), 140.0))
	# 나무 칸
	for id: String in node_buttons:
		var b: Button = node_buttons[id]
		var d: ResearchData = ResearchLogic.data(id)
		var st: String = state_of(id)
		var lines: PackedStringArray = ["%s%s" % [d.display_name, "  ✓" if st == "done" else ""],
			"[%s] %s" % [d.glyph, ResearchLogic.opens_text(id)], _cost_short(d), "%dh" % d.hours]
		if st == "available":
			lines[0] = "%s  · 연구 가능" % d.display_name
		elif st == "locked" and d.lab_level > r.level:
			lines[0] = "🔒 " + d.display_name
		b.text = "\n".join(lines)
		var box := StyleBoxFlat.new()
		box.bg_color = {"done": Color(0.22, 0.24, 0.2), "current": Color(0.16, 0.2, 0.26), "available": Color(0.17, 0.14, 0.11), "locked": Color(0.09, 0.09, 0.1)}[st]
		box.border_color = ORANGE if id == selected or st == "available" else Color(0.3, 0.3, 0.33)
		box.set_border_width_all(4 if id == selected else (2 if st == "available" else 1))
		box.set_corner_radius_all(4)
		for key: String in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(key, box)
		b.add_theme_color_override("font_color", Color(0.55, 0.55, 0.58) if st == "locked" else Color(0.95, 0.93, 0.88))
		for c in b.get_children():
			c.queue_free()
		if st == "current":
			var bar: Control = _bar(r.progress(), NODE_SIZE.x - 16.0)
			bar.position = Vector2(8, 4)
			b.add_child(bar)
	_tree.queue_redraw()
	_rebuild_detail()


func _rebuild_detail() -> void:
	for c in _detail.get_children():
		c.queue_free()
	var r: ResearchLogic = _t.research
	var d: ResearchData = ResearchLogic.data(selected)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_detail.add_child(head)
	var icon := Label.new()
	icon.text = d.glyph
	icon.add_theme_font_size_override("font_size", 34)
	icon.add_theme_color_override("font_color", GOLD)
	head.add_child(icon)
	var title := Label.new()
	title.name = "ResearchTitle"
	title.text = d.display_name
	title.add_theme_font_size_override("font_size", 22)
	head.add_child(title)
	_row("연다", [[ResearchLogic.opens_text(selected), Color(0.92, 0.9, 0.85)]])
	var need: Array = []
	if not d.parents.is_empty():
		var names: PackedStringArray = []
		for p in d.parents:
			names.append("%s%s" % [ResearchLogic.data(String(p)).display_name, " ✓" if r.done.has(String(p)) else ""])
		need.append([" 또는 ".join(names), Color(0.92, 0.9, 0.85) if r.parents_done(selected) else RED])
	if d.lab_level > r.level:
		need.append(["무너진 벽을 치워야 함", RED])
	if need.is_empty():
		need.append(["—", Color(0.7, 0.7, 0.72)])
	_row("요구", need)
	var mats: Array = []
	for key: String in d.cost:
		var have: int = _t.amount_of(key)
		var want: int = int(d.cost[key])
		mats.append(["%s %d / %d %s" % [TerritoryLogic.resource_name(key), have, want, "✓" if have >= want else "✗"], Color(0.6, 0.9, 0.6) if have >= want else RED])
	_row("재료", mats)
	_row("시간", [["%d시간" % d.hours, Color(0.92, 0.9, 0.85)]])
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.add_child(gap)
	var st: String = state_of(selected)
	start_button = null
	if st == "done":
		var end := Label.new()
		end.name = "ResearchDone"
		end.text = "연구 끝"
		end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_detail.add_child(end)
		return
	if st == "current":
		_detail.add_child(_bar(r.progress(), 260.0))
		return
	start_button = Button.new()
	start_button.name = "ResearchStart"
	start_button.text = "연구하기"
	start_button.focus_mode = Control.FOCUS_NONE
	start_button.custom_minimum_size = Vector2(0, 44)
	start_button.disabled = not r.can_start(_t, selected)
	var green := StyleBoxFlat.new()
	green.bg_color = GREEN
	green.set_corner_radius_all(4)
	var gray := StyleBoxFlat.new()
	gray.bg_color = Color(0.3, 0.3, 0.32)
	gray.set_corner_radius_all(4)
	for key: String in ["normal", "hover", "pressed"]:
		start_button.add_theme_stylebox_override(key, green)
	start_button.add_theme_stylebox_override("disabled", gray)
	start_button.pressed.connect(func() -> void:
		if _t.research.start(_t, selected):
			changed.emit()
			rebuild())
	_detail.add_child(start_button)


## 줄 하나: 왼쪽 이름표 + 오른쪽 글 줄들 ([글, 색])
func _row(label: String, lines: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_detail.add_child(row)
	var name_label := Label.new()
	name_label.text = label
	name_label.custom_minimum_size = Vector2(40, 0)
	name_label.add_theme_color_override("font_color", Color(0.65, 0.6, 0.7))
	row.add_child(name_label)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	for l: Array in lines:
		var text := Label.new()
		text.text = String(l[0])
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_theme_color_override("font_color", l[1] as Color)
		col.add_child(text)


func _cost_short(d: ResearchData) -> String:
	var parts: PackedStringArray = []
	for key: String in d.cost:
		parts.append("%s %d" % [TerritoryLogic.resource_name(key), int(d.cost[key])])
	return " · ".join(parts)


func _bar(ratio: float, width: float) -> Control:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(width, 10)
	bar.size = Vector2(width, 10)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.value = ratio
	return bar


## 칸끼리 점선: 앞 칸이 끝났으면 밝게
func _draw_lines() -> void:
	for id: String in node_buttons:
		var d: ResearchData = ResearchLogic.data(id)
		var to: Button = node_buttons[id]
		for p in d.parents:
			var from: Button = node_buttons[String(p)]
			var a: Vector2 = from.position + Vector2(NODE_SIZE.x / 2.0, NODE_SIZE.y)
			var b: Vector2 = to.position + Vector2(NODE_SIZE.x / 2.0, 0)
			var lit: bool = _t.research.done.has(String(p))
			_tree.draw_dashed_line(a, b, Color(0.95, 0.8, 0.5) if lit else Color(0.35, 0.33, 0.38), 2.0, 6.0)
