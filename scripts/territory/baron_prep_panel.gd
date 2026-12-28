class_name BaronPrepPanel
extends Control
## 10일 해 질 녘: 결전 준비 (C-260 5장 · C-325). 북쪽 화약은 오늘 갈 길로 정해져 있고, 다스리는 길마다 다른 일 하나 (보통은 늑대 거래)와 동료의 부탁은 옆길.
## 부탁을 들을 동료를 누르면 done("bond:<동료>"), 안 들으면 done("powder")

signal done(pick: String)
signal told(line: String)

var _bonds: Array[String] = []
var _run: RunState
var _chosen: bool = false


func setup(bonds: Array[String], run: RunState = null) -> void:
	_bonds = bonds
	_run = run


func _ready() -> void:
	name = "BaronPrepPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = CozyTheme.theme()
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.1, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.window(18.0))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	_text(box, "결전 준비", 22, CozyTheme.INK)
	_text(box, "세바스: 「오늘 밤은 북쪽입니다. 화약 수레가 고개를 넘기 전에요. 힘이 남으시면 옆길도 둘 있습니다.」", 15, CozyTheme.INK2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	for id: String in FinalePlan.kinds(BaronPlan.road_now(_run) if _run != null else "wolf"):
		_card(row, id)
	if _run != null:
		_vault(box)
	var later := Button.new()
	later.name = "PrepLater"
	later.text = "북쪽으로 간다 (동료의 부탁은 듣지 않음)"
	later.focus_mode = Control.FOCUS_NONE
	CozyTheme.style_button(later, CozyTheme.PAPER2, 8.0)
	later.pressed.connect(_pick.bind("powder"))
	box.add_child(later)


## 금고를 엶: 모아 둔 금화를 피나 결전으로 바꿈 (하나만). 고른 뒤에도 갈 길은 따로 고름
func _vault(box: VBoxContainer) -> void:
	var r: BaronRules = BaronRules.kept()
	var card := PanelContainer.new()
	card.name = "PrepVault"
	card.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 12.0))
	box.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	_text(col, "금고를 연다 (하나만) · 가진 금화 %d" % _run.territory.gold, 18, CozyTheme.INK)
	_text(col, "세바스: 「금화는 베고 자기엔 딱딱합니다. 모레까지 쓰지 않으시면 남작의 것이 될 수도 있고요.」", 14, CozyTheme.INK2, 780.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	for pair: Array in [["blood", "장의사의 지하 통을 산다 (금화 %d → 피 %d)" % [r.gold_blood_cost, r.gold_blood]], ["bribe", "남작의 횃불지기를 매수한다 (금화 %d → 결전 첫 · 둘째 전투 적 하나씩 빠짐)" % r.gold_bribe_cost]]:
		var id: String = pair[0]
		var b: Button = _button(row, "PrepGold_" + id, pair[1], func() -> void:
			var line: String = BaronPlan.open_vault(_run, id)
			if line == "":
				return
			told.emit(line)
			for c: Node in col.get_children():
				c.queue_free()
			_text(col, line, 15, CozyTheme.INK, 780.0))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var why: String = BaronPlan.gold_block(_run, id)
		b.disabled = why != ""
		b.tooltip_text = why


func _text(box: Container, text: String, px: int, color: Color, wide: float = 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	if wide > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wide
	box.add_child(l)
	return l


func _card(row: Container, id: String) -> void:
	var info: Dictionary = FinalePlan.PREP_TEXT[id]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.WOOD, 12.0))
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	_text(box, String(info.title), 18, CozyTheme.INK, 250.0)
	_text(box, ("오늘 밤: " if id == "powder" else "옆길: ") + String(info.do), 14, CozyTheme.INK2, 250.0)
	_text(box, "결전: " + String(info.gain), 14, CozyTheme.GOOD, 250.0).size_flags_vertical = Control.SIZE_EXPAND_FILL
	if id != "bond":
		_text(box, "정해진 길" if id == "powder" else String(info.get("due", "안 가도 됩니다")), 14, CozyTheme.INK2, 250.0)
		return
	if _bonds.is_empty():
		_button(box, "Prep_bond", "곁에 있는 동료가 없습니다", Callable()).disabled = true
	var grid := GridContainer.new()  # 다섯이면 세로로 길어 아래 단추가 화면 밖으로 나감
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	box.add_child(grid)
	for named: String in _bonds:
		var b: Button = _button(grid, "Prep_bond_" + named, "%s의 부탁" % String(Vows.NAMES.get(named, named)), _pick.bind("bond:" + named))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "%s: 「%s」" % [String(Vows.NAMES.get(named, named)), String(BaronPlan.BOND_ASK.get(named, ""))]


func _button(box: Container, id: String, text: String, then: Callable) -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 34)
	CozyTheme.style_button(b, CozyTheme.PAPER, 6.0)
	if then.is_valid():
		b.pressed.connect(then)
	box.add_child(b)
	return b


func _pick(id: String) -> void:
	if _chosen:
		return
	_chosen = true
	done.emit(id)
