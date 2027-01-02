class_name BaronPrepPanel
extends Control
## 10일 해 질 녘: 결전 준비 (C-260 5장 · C-325). 위에 할 일 카드 셋 (오늘 밤 북쪽 화약 · 길의 옆길 · 동료의 부탁), 아래에 금고 카드 둘, 맨 아래에 고른 것과 출발 단추.
## 얼굴과 금고는 고르기만 하고 (다시 누르면 내려놓음), 출발 단추를 눌러야 금고를 열고 done("bond:<동료>") 또는 done("powder")

signal done(pick: String)
signal told(line: String)

const WIDE: float = 984.0
const CARD: float = 306.0
## 준비 → [그림 장면, 땅, 바탕]
const LOOK: Dictionary = {
	"powder": ["abandoned_wagon", "north", CozyTheme.LEMON],
	"wolf": ["wolf_carcass", "west", CozyTheme.PAPER],
	"love": ["convoy", "east", CozyTheme.PAPER],
	"fear": ["church_patrol", "south", CozyTheme.PAPER],
	"bond": ["breath", "west", CozyTheme.PAPER],
}

var _bonds: Array[String] = []
var _run: RunState
var _chosen: bool = false
var _bond: String = ""  # 부탁을 들을 동료 ("" = 안 들음)
var _gold: String = ""  # 금고로 할 것 ("" = 안 엶)
var _faces: Dictionary = {}  # 동료 → 얼굴 단추
var _vaults: Dictionary = {}  # blood · bribe → 카드
var _ask: Label
var _sum: HBoxContainer


func setup(bonds: Array[String], run: RunState = null) -> void:
	_bonds = bonds
	_run = run


func _ready() -> void:
	name = "BaronPrepPanel"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = CozyTheme.theme()
	var dim := ColorRect.new()
	dim.color = Color(0.05, 0.03, 0.1, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Window"
	panel.add_theme_stylebox_override("panel", CozyTheme.window(14.0))
	center.add_child(panel)
	var box := DayKit.column(8)
	box.custom_minimum_size.x = WIDE
	panel.add_child(box)
	box.add_child(DayKit.header("결전 준비", QuestLook.icon("sword"), CozyTheme.PEACH, "", Callable(), "세바스: 「화약 수레가 고개를 넘기 전에, 오늘 밤은 북쪽입니다.」"))
	var row := DayKit.row(10)
	box.add_child(row)
	for id: String in FinalePlan.kinds(BaronPlan.road_now(_run) if _run != null else "wolf"):
		_card(row, id)
	if _run != null:
		_vault(box)
	_foot(box)
	_refresh()


## 준비 하나: 그림 위에 딱지 · 이름 · 할 일 · 결전에서 좋아지는 점
func _card(row: Container, id: String) -> void:
	var info: Dictionary = FinalePlan.PREP_TEXT[id]
	var look: Array = LOOK[id]
	var box: VBoxContainer = DayKit.card(look[2], 9.0)
	var card: Control = box.get_parent()
	card.name = "PrepCard_" + id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	var pic := PinPicture.new(look[0], look[1], false)
	pic.custom_minimum_size = Vector2(CARD - 20.0, 92 if id == "bond" else 148)  # 글이 적은 카드는 그림을 크게
	box.add_child(pic)
	var tag: PanelContainer = DayKit.badge("오늘 밤", CozyTheme.HONEY) if id == "powder" else DayKit.badge("옆길 · 내일 밤까지", CozyTheme.PAPER2)
	tag.position = Vector2(6, 6)
	pic.add_child(tag)
	box.add_child(DayKit.text(String(info.title), DayKit.HEAD))
	if id == "bond":
		_bond_row(box)
	else:
		box.add_child(QuestLook.words(String(info.do), DayKit.BODY, CozyTheme.INK2, CARD - 24.0))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)
	var good := DayKit.row(6)
	good.add_child(DayKit.picture(QuestLook.icon("sword"), 18.0))
	good.add_child(QuestLook.words(String(info.gain), DayKit.BODY, CozyTheme.GOOD, CARD - 48.0))
	box.add_child(good)
	if info.has("due"):
		box.add_child(QuestLook.words(String(info.due), DayKit.NOTE, CozyTheme.BAD, CARD - 24.0))


## 부탁을 들을 동료를 얼굴로 고름. 고른 동료의 한마디가 아래에
func _bond_row(box: VBoxContainer) -> void:
	if _bonds.is_empty():
		box.add_child(DayKit.text("곁에 있는 동료가 없습니다", DayKit.BODY, CozyTheme.INK2))
		return
	var line := DayKit.row(6)
	box.add_child(line)
	for named: String in _bonds:
		var called: String = String(Vows.NAMES.get(named, named))
		var col := DayKit.column(0)
		line.add_child(col)
		var b: Button = LordLook.face_button(PortraitArt.hunter(named, named, RescueData.of(named).job), 50.0, false, "Prep_bond_" + named, "%s: 「%s」" % [called, String(BaronPlan.BOND_ASK.get(named, ""))], _toggle_bond.bind(named))
		col.add_child(b)
		_faces[named] = b
		var who := DayKit.text(called, DayKit.NOTE)
		who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(who)
	_ask = DayKit.text("", DayKit.NOTE, CozyTheme.INK2, CARD - 24.0)
	_ask.name = "PrepAsk"
	_ask.custom_minimum_size.y = 38.0
	_ask.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	box.add_child(_ask)


## 금고를 엶: 모아 둔 금화를 피나 결전으로 바꿈 (하나만, 안 열어도 됨)
func _vault(box: VBoxContainer) -> void:
	var r: BaronRules = BaronRules.kept()
	var col := DayKit.column(6)
	col.name = "PrepVault"
	box.add_child(col)
	col.add_child(DayKit.section("금고를 연다", "", "하나만 · 안 열어도 됩니다 · 가진 금화 %d" % _run.territory.gold))
	var row := DayKit.row(10)
	col.add_child(row)
	for it: Array in [["blood", "blood", "장의사의 지하 통", "피 +%d" % r.gold_blood, r.gold_blood_cost], ["bribe", "fire_flask", "횃불지기 매수", "결전 첫 · 둘째 전투 적 하나씩 빠짐", r.gold_bribe_cost]]:
		var id: String = it[0]
		var b: Button = DayKit.pick_card(false, _toggle_gold.bind(id), "PrepGold_" + id)
		b.custom_minimum_size = Vector2(0, 62)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inside := DayKit.row(10)
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
		b.add_child(inside)
		inside.add_child(DayKit.picture(PixelArt.icon(it[1]), 36.0))
		var words := DayKit.column(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		inside.add_child(words)
		words.add_child(DayKit.text(String(it[2]), DayKit.BODY))
		words.add_child(DayKit.text(String(it[3]), DayKit.NOTE, CozyTheme.GOOD))
		var why: String = BaronPlan.gold_block(_run, id)
		inside.add_child(DayKit.picture(PixelArt.icon("gold"), 24.0))
		inside.add_child(DayKit.text(str(int(it[4])), DayKit.HEAD, CozyTheme.INK if why == "" else CozyTheme.BAD))
		DayKit.let_through(b)
		b.disabled = why != ""
		b.tooltip_text = why
		if why != "":
			inside.modulate.a = 0.55
		row.add_child(b)
		_vaults[id] = b


## 맨 아래: 고른 것 딱지들 + 출발
func _foot(box: VBoxContainer) -> void:
	var line := DayKit.row(10)
	box.add_child(line)
	_sum = DayKit.row(6)
	_sum.name = "PrepSummary"
	_sum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_sum)
	var go: Button = DayKit.button("이대로 떠난다", "main", _go, "PrepLater")
	go.custom_minimum_size = Vector2(220, 46)
	line.add_child(go)


func _toggle_bond(named: String) -> void:
	_bond = "" if _bond == named else named
	_refresh()


func _toggle_gold(id: String) -> void:
	_gold = "" if _gold == id else id
	_refresh()


func _refresh() -> void:
	for named: String in _faces:
		(_faces[named] as Button).set_pressed_no_signal(named == _bond)
	for id: String in _vaults:
		(_vaults[id] as Button).set_pressed_no_signal(id == _gold)
	if _ask != null:
		_ask.text = "얼굴을 눌러 한 사람을 고릅니다. 안 골라도 됩니다." if _bond == "" else "「%s」" % String(BaronPlan.BOND_ASK.get(_bond, ""))
	for c: Node in _sum.get_children():
		c.queue_free()
	_sum.add_child(DayKit.text("오늘 고른 것", DayKit.NOTE, CozyTheme.INK2))
	_sum.add_child(DayKit.badge("북쪽 화약", CozyTheme.HONEY))
	_sum.add_child(DayKit.badge("부탁: 없음" if _bond == "" else "%s의 부탁" % String(Vows.NAMES.get(_bond, _bond)), CozyTheme.PAPER2 if _bond == "" else CozyTheme.LEMON))
	if not _vaults.is_empty():
		_sum.add_child(DayKit.badge(String({"": "금고: 그대로", "blood": "지하 통", "bribe": "횃불지기 매수"}[_gold]), CozyTheme.PAPER2 if _gold == "" else CozyTheme.LEMON))


func _go() -> void:
	if _chosen:
		return
	_chosen = true
	if _gold != "":
		var line: String = BaronPlan.open_vault(_run, _gold)
		if line != "":
			told.emit(line)
	done.emit("powder" if _bond == "" else "bond:" + _bond)
