class_name FrontierCards
extends Control
## 낮 지도 양옆의 땅 카드 셋 (2막 시험판, screens.md 「변경 카드」): 왼쪽 위 서 · 오른쪽 위 북 · 오른쪽 아래 남 (늘 같은 귀퉁이). 길어지면 카드 안에서 넘겨 봄.
## 카드 = 땅 이름 · 주인과 등 · 지금 상태 한 줄 · 단추 (Act2Plan.card_actions, 지킴이는 [지킴이 세우기]를 눌러야 이름이 펼쳐짐). 지도를 확대하면 이름만 남고 접힘.
## 낮에 여는 창이라 할 일 상자와 같은 크림 종이 (CozyTheme) · 본문 글꼴 16. 한 줄로 안 끝나는 설명은 도움말에.

signal acted(realm: String, id: String)
## 카드의 자리와 크기가 정해짐 (지도가 이름표를 비켜 그리게)
signal settled

const CARD_WIDTH: float = 264.0
## 카드가 차지하는 양옆 폭 (지도는 그 사이에)
const SIDE: float = 284.0
const SPOTS: Dictionary = {"west": Vector2(12, 48), "south": Vector2(876, 320), "north": Vector2(876, 48)}
## 카드가 내려갈 수 있는 끝 (아래 설명 위) · 카드 사이
const BOTTOM: float = 580.0
const GAP: float = 8.0
## 카드의 으뜸 단추 (한 카드에 하나, 먼저 나온 것) · 물러나 있는 단추
const MAIN: Array[String] = ["pick", "demand", "go"]  # 오늘 놓치면 잃는 것만: 등 · 결판 · 행렬
const QUIET: Array[String] = ["fold", "call", "unpick"]
## 땅마다의 등 그림 (달등 · 성촛대 · 첫 화로), 가로 여섯 컷: 켜짐 · 천으로 쌈 · 붉은 깃발 (점령) · 금빛 매듭 (동맹) · 빈 걸이와 은빛 구름 (빼앗김) · 꺼짐 (접음)
const LAMP_ART: String = "res://assets/pixel/battle/props/a2_lamp_%s.png"
const LAMP_CELL := Vector2(28, 34)
const LAMP_SCALE: float = 2.0
## 단추와 재료 줄에 그림으로 나오는 재료. 2막에서 처음 쓰는 것은 props/a2_good_*
const SOFT: Color = CozyTheme.INK2
## 본문 글자 크기
const TEXT: int = 16
const GOODS: Array[String] = ["gold", "steel", "wood", "stone", "plank", "brick", "grain", "meat", "beast_sinew", "faded_scripture", "ore_husk", "soul_ash"]

var _run: RunState
var _bodies: Array[Control] = []
var _open: bool = true
## 오늘 밤 가장 급한 땅 ("" = 없음): 그 카드만 붉은 단추를 크게, 나머지는 낮게
var _urgent: String = ""
## 지킴이 목록을 펼친 땅
var _picking: String = ""


func setup(run: RunState) -> void:
	_run = run
	name = "FrontierCards"
	theme = CozyTheme.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	refresh()


func refresh() -> void:
	_bodies.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_urgent = _find_urgent()
	for realm: String in SPOTS:
		_card(realm)
	_stack.call_deferred()
	get_tree().process_frame.connect(_stack, CONNECT_ONE_SHOT)  # 글 줄 수가 정해진 뒤 높이를 다시 맞춤 (빈칸이 안 남게)


## 오늘 밤 막는 힘이 모자란 땅. 둘이면 더 많이 모자란 쪽. 이미 나설 곳을 정했으면 없음
func _find_urgent() -> String:
	var worst: String = ""
	var gap: int = 0
	if String(_run.field_flags.get(Flags.ACT2_GO, "")) != "":
		return ""
	for realm: String in SPOTS:
		var line: String = Act2Plan.march_line(_run, realm)
		if not line.contains("모자람") or not line.begins_with(String(Act2Plan.MARCH.tonight)):
			continue
		var counts: PackedStringArray = line.substr(line.rfind(" (") + 2).trim_suffix(")").split(" / ")
		var less: int = counts[1].to_int() - counts[0].to_int() if counts.size() == 2 else 1
		if less > gap:
			gap = less
			worst = realm
	return worst


## 이 땅의 등 그림 한 컷 (지도의 등 표시도 씀)
static func lamp_art(realm: String, cell: int = 0) -> Texture2D:
	var art := AtlasTexture.new()
	art.atlas = DarkHud.tex(LAMP_ART % realm)
	art.region = Rect2(Vector2(LAMP_CELL.x * cell, 0), LAMP_CELL)
	return art


## 땅의 상태 → 등 그림의 몇째 컷
func _lamp_cell(realm: String, state: String) -> int:
	match state:
		Act2Plan.OCCUPY:
			return 2
		Act2Plan.ALLY:
			return 3
		"taken":
			return 4
		Act2Plan.FOLDED:
			return 5
	return 1 if Act2Plan.lamp_of(_run.field_flags, realm) == Act2Plan.STOLEN else 0


## 재료 그림 (없으면 null)
static func good_art(key: String) -> Texture2D:
	var own: Texture2D = DarkHud.tex("props/a2_good_" + key)
	return own if own != null else PixelArt.icon(key)


## 「강철 8 · 금화 70」 → {steel: 8, gold: 70}. 모르는 재료가 있으면 빈 표 (글로 남김)
static func read_cost(line: String) -> Dictionary:
	var out: Dictionary = {}
	for part: String in line.split(" · ", false):
		var cut: int = part.rfind(" ")
		var key: String = ""
		for one in GOODS:
			if cut > 0 and Goods.title(one) == part.left(cut):
				key = one
		if key == "" or good_art(key) == null:
			return {}
		out[key] = part.substr(cut + 1).to_int()
	return out


## 재료 그림 + 수 한 줄. need = 값이면 모자란 것만 빨강
func _goods_row(goods: Dictionary, need: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 2)
	for key: String in goods:
		var pic := TextureRect.new()
		pic.texture = good_art(key)
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pic)
		var n := Label.new()
		n.text = str(goods[key])
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_font(n, TEXT)
		n.add_theme_color_override("font_color", CozyTheme.ROSE if need and _run.territory.amount_of(key) < int(goods[key]) else CozyTheme.INK)
		row.add_child(n)
		var gap := Control.new()
		gap.custom_minimum_size.x = 5.0
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(gap)
	return row


## 확인 창이 뜨기 전에 떠 있던 도움말을 끔 (닫히면 refresh가 되돌림)
func hush() -> void:
	for b: Button in find_children("Act_*", "Button", true, false):
		b.tooltip_text = ""


## 남쪽은 오른쪽 아래 귀퉁이에 붙음. 자리가 모자라면 (단추가 늘어도) 카드 안을 굴려 봄: 북쪽은 오른쪽의 절반까지, 남쪽은 그 나머지
func _stack() -> void:
	var top: float = (SPOTS.north as Vector2).y
	var room: float = BOTTOM - top
	_fit("west", room)
	_fit("north", maxf(room - GAP - _wish("south"), (room - GAP) / 2.0))
	var north: Control = _panel("north")
	_fit("south", room - GAP - (north.size.y if north != null else 0.0))
	var south: Control = _panel("south")
	if south != null:
		south.position.y = BOTTOM - south.size.y
	settled.emit()


func _panel(realm: String) -> Control:
	return get_node_or_null("Frontier_" + realm) as Control


## 안 굴리고 다 보일 때의 카드 높이
func _wish(realm: String) -> float:
	var panel: Control = _panel(realm)
	if panel == null:
		return 0.0
	var scroll: ScrollContainer = panel.get_meta("scroll")
	return panel.get_combined_minimum_size().y - (scroll.custom_minimum_size.y if scroll.visible else 0.0) + (_body_height(scroll) if scroll.visible else 0.0)


func _body_height(scroll: ScrollContainer) -> float:
	return (scroll.get_child(0) as Control).get_combined_minimum_size().y


func _fit(realm: String, most: float) -> void:
	var panel: Control = _panel(realm)
	if panel == null:
		return
	var scroll: ScrollContainer = panel.get_meta("scroll")
	var over: float = _wish(realm) - most
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if over > 0.0 else ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = _body_height(scroll) - maxf(over, 0.0)
	panel.reset_size()


## 지금 카드가 덮는 자리들 (이 창의 좌표)
func covers() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for realm: String in SPOTS:
		var panel: Control = _panel(realm)
		if panel != null:
			out.append(Rect2(panel.position, panel.size))
	return out


## 전체로 볼 때만 펼침
func set_open(on: bool) -> void:
	_open = on
	for body in _bodies:
		body.visible = on
	_stack.call_deferred()


func _card(realm: String) -> void:
	var land: Dictionary = Act2Plan.land(realm)
	var state: String = Act2Plan.card_state(_run, realm)
	var panel := PanelContainer.new()
	panel.name = "Frontier_" + realm
	panel.add_theme_stylebox_override("panel", CozyTheme.window(10.0))
	panel.custom_minimum_size.x = CARD_WIDTH
	panel.position = SPOTS[realm]
	add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	panel.add_child(rows)
	rows.add_child(_label("Name", String(land.name), 20, CozyTheme.INK))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.visible = _open
	rows.add_child(scroll)
	scroll.add_child(body)
	panel.set_meta("scroll", scroll)
	_bodies.append(scroll)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	body.add_child(top)
	var lamp := TextureRect.new()
	lamp.texture = lamp_art(realm, _lamp_cell(realm, state))
	lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lamp.custom_minimum_size = LAMP_CELL * LAMP_SCALE
	lamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lamp.tooltip_text = String(land.lamp)
	if state == "later":
		lamp.modulate = Color(0.55, 0.53, 0.66)
	top.add_child(lamp)
	var words := VBoxContainer.new()  # 등 옆에 주인과 상태 두 줄
	words.add_theme_constant_override("separation", 2)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(words)
	words.add_child(_label("Lord", String(land.lord), TEXT, SOFT))
	var full: String = Act2Plan.state_text(_run, realm)
	var said: Label = _label("State", full.get_slice(" · ", 0) if state == Act2Plan.OCCUPY else full, TEXT, CozyTheme.INK if state != "later" else CozyTheme.INK3)
	said.mouse_filter = Control.MOUSE_FILTER_PASS
	said.tooltip_text = full
	words.add_child(said)
	for line: Label in words.get_children():
		line.custom_minimum_size.x = CARD_WIDTH - 30.0 - LAMP_CELL.x * LAMP_SCALE - 10.0
	if Act2Plan.march_line(_run, realm) != "":
		_march(body, Act2Plan.march_line(_run, realm))
	if state in ["hostile", "tonight"]:  # 고르는 데 쓰는 것만: 그 땅에서 얻는 손과 동료
		var got: Label = _label("Reward", String(Act2Plan.CARD.reward) % String(land.reward), TEXT, SOFT)
		got.mouse_filter = Control.MOUSE_FILTER_PASS
		got.tooltip_text = String(land.gift)
		body.add_child(got)
	elif state in [Act2Plan.OCCUPY, Act2Plan.ALLY] and _picking != realm and (_urgent == "" or _urgent == realm) and not Act2Plan.touched(_run.field_flags, Act2Plan.date(_run)).has(realm):
		_goods(body, realm, state)
	_buttons(body, realm)


## 행렬 줄. 「(a / b)」가 붙어 있으면 막는 힘이라 방패와 막대로 그림
func _march(body: VBoxContainer, line: String) -> void:
	var short: bool = line.contains("모자람")
	var tint: Color = CozyTheme.ROSE if short else CozyTheme.LEAF
	var cut: int = line.rfind(" (")
	var said: Label = _label("March", line if cut < 0 else line.left(cut), TEXT, tint)
	said.autowrap_mode = TextServer.AUTOWRAP_OFF  # 「힘 / 모자람」으로 안 갈라지게 한 줄에: 길면 글자를 줄임
	var px: int = TEXT
	while px > 13 and ThemeDB.fallback_font.get_string_size(said.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > said.custom_minimum_size.x - 12.0:
		px -= 1
	_set_font(said, px)
	body.add_child(said)
	if cut < 0:
		return
	var counts: PackedStringArray = line.substr(cut + 2).trim_suffix(")").split(" / ")
	if counts.size() != 2:
		return
	var have: int = counts[0].to_int()
	var need: int = maxi(counts[1].to_int(), 1)
	var bar := Control.new()
	bar.name = "Guard"
	bar.custom_minimum_size = Vector2(0, 22)
	bar.tooltip_text = "막는 힘 %d / %d" % [have, need]
	bar.draw.connect(func() -> void:
		bar.draw_texture(good_art("shield"), Vector2(0, 3))
		var box := Rect2(22, 5, bar.size.x - 76.0, 12)
		bar.draw_rect(box.grow(1.0), CozyTheme.WOOD if not short else CozyTheme.ROSE)
		bar.draw_rect(box, CozyTheme.LINE)
		bar.draw_rect(Rect2(box.position, Vector2(box.size.x * minf(float(have) / need, 1.0), box.size.y)), CozyTheme.ROSE if short else CozyTheme.LEAF)
		if need <= 12:  # 칸이 보일 만큼이면 금을 그음
			for i in range(1, need):
				var x: float = roundf(box.position.x + box.size.x * i / need)
				bar.draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y), CozyTheme.PAPER, 2.0)
		bar.draw_string(ThemeDB.fallback_font, Vector2(box.end.x + 6.0, 17), "%d / %d" % [have, need], HORIZONTAL_ALIGNMENT_RIGHT, bar.size.x - box.end.x - 6.0, TEXT, tint))
	body.add_child(bar)


## 새벽마다 오는 재료 (그림 + 수). 점령한 땅에 지킴이가 없으면 「지킴이 ×3」
func _goods(body: VBoxContainer, realm: String, state: String) -> void:
	var goods: Dictionary = Act2Plan.goods_now(_run, realm)
	var half: bool = state == Act2Plan.OCCUPY and Act2Plan.keeper_of(_run.field_flags, realm) == ""
	var row: HBoxContainer = _goods_row(goods, false)
	row.name = "Goods"
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.tooltip_text = Act2Plan.goods_line(_run, realm)
	var head: Label = _label("Dawn", "새벽", TEXT, SOFT)
	head.custom_minimum_size.x = 0.0
	head.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	row.add_child(head)
	row.move_child(head, 0)
	if half:
		var more: Label = _label("Twice", "지킴이 ×3", TEXT, SOFT)
		more.custom_minimum_size.x = 0.0
		more.autowrap_mode = TextServer.AUTOWRAP_OFF
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(more)
	body.add_child(row)
	if Act2Plan.prepped(_run.field_flags, realm):
		body.add_child(_label("Prep", "요새 준비: %s" % String(Act2Plan.FORT.prep[realm].short), TEXT, SOFT))


func _buttons(body: VBoxContainer, realm: String) -> void:
	var list: Array[Dictionary] = Act2Plan.card_actions(_run, realm)
	var keep: Array[Dictionary] = list.filter(func(a: Dictionary) -> bool: return String(a.id).begins_with("keep:"))
	var main: Dictionary = {}  # 으뜸 단추 하나는 맨 위에 한 줄로
	var safe: bool = not Act2Plan.march_line(_run, realm).contains("모자람") and not Act2Plan.card_state(_run, realm) == "taken"
	for act in list:
		if String(act.id).begins_with("go:") and safe:  # 이미 막히는 행렬: 직접 나설 까닭이 없어 보통 단추
			continue
		if String(act.id).begins_with("go:") and _urgent != "" and _urgent != realm:  # 더 급한 땅이 있음
			continue
		if main.is_empty() and bool(act.enabled) and String(act.id) != "go:" and String(act.id).get_slice(":", 0) in MAIN:
			main = act
	var small: Array[Dictionary] = list.filter(func(a: Dictionary) -> bool: return a != main and not keep.has(a) and not String(a.text).contains("\n") and String(a.id).get_slice(":", 0) in ["go", "post", "call"])
	var beside: bool = not main.is_empty() and _urgent != realm and not String(main.text).contains("\n") and small.size() + (0 if keep.is_empty() else 1) == 1
	var pair := GridContainer.new()  # 값이 없는 단추는 둘씩. 하나뿐이면 으뜸 단추 옆에
	pair.columns = 2
	if not main.is_empty() and _picking != realm:
		_button(pair if beside else body, realm, main).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(pair)
	for act in list:
		if act == main or keep.has(act) or (_picking == realm and not String(act.id).begins_with("call:")):
			continue
		if String(act.text).contains("\n") or not String(act.id).get_slice(":", 0) in ["go", "post", "call"]:
			_button(body, realm, act)
		else:
			_button(pair, realm, act).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_looks(body, main)
	pair.visible = pair.get_child_count() > 0 or (not keep.is_empty() and _picking != realm)  # 빈 묶음이 자리를 안 먹게
	if keep.is_empty():
		return
	if _picking != realm:
		var more: Button = _button(pair, realm, {"id": "keepers", "text": "지킴이 세우기", "tip": "동료 하나가 이 땅을 지켜요 (막는 힘은 그 동료의 ★만큼). 그 동료는 불러들일 때까지 밤에 못 나가요", "enabled": true})
		more.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		more.pressed.connect(func() -> void:
			_picking = realm
			refresh())
		return
	var head := HBoxContainer.new()  # 제목과 접기
	body.add_child(head)
	var ask: Label = _label("KeepAsk", "누구를 세울까", TEXT, CozyTheme.INK)
	ask.custom_minimum_size.x = 0.0
	head.add_child(ask)
	var back: Button = _button(head, realm, {"id": "unpick", "text": "접기", "tip": "", "enabled": true})
	back.custom_minimum_size.y = 24
	back.pressed.connect(func() -> void:
		_picking = ""
		refresh())
	var grid := GridContainer.new()
	grid.columns = 2  # 「그림발트 +4」까지 들어가게
	body.add_child(grid)
	for act in keep:
		var one: Dictionary = act.duplicate()
		one.text = String(act.text).trim_prefix("지킴이 · ")
		var face: Button = _button(grid, realm, one)
		face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		face.icon = _small_face(String(act.id).trim_prefix("keep:"))
		face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## 지킴이 단추의 작은 얼굴: 영지를 걷는 그림의 머리 (없으면 null)
func _small_face(id: String) -> Texture2D:
	var body: Texture2D = PixelArt.hunter(_run.hunter(id))
	if body == null:
		return null
	var head := AtlasTexture.new()
	head.atlas = body
	head.region = Rect2(8, 13, 24, 18)
	return head


## 단추의 무게: 으뜸은 분홍 바탕, 물러나는 것 (접어 두기 · 불러들이기 · 가지 않기)은 테 없이 흐리게
func _looks(body: VBoxContainer, main: Dictionary) -> void:
	for b: Button in body.find_children("Act_*", "Button", true, false):
		var id: String = b.get_meta("act")
		if not main.is_empty() and id == String(main.id):
			b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 40.0 if id.begins_with("go:") else 34.0)
			b.add_theme_font_size_override("font_size", 18 if id.begins_with("go:") else 17)
			CozyTheme.style_button(b, CozyTheme.PINK, 6.0)
		elif id == "go:" or id.get_slice(":", 0) in QUIET:
			b.add_theme_stylebox_override("normal", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.LINE, 4.0))
			b.add_theme_color_override("font_color", CozyTheme.INK2)


func _button(box: Container, realm: String, act: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Act_" + String(act.id).replace(":", "_")
	b.set_meta("act", String(act.id))
	b.text = String(act.text)
	b.tooltip_text = String(act.tip)
	b.disabled = not bool(act.enabled)
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 26
	var cost: Dictionary = read_cost(String(act.text).get_slice("\n", 1)) if String(act.text).contains("\n") else {}
	if not cost.is_empty():  # 이름 아래에 재료 그림 + 수
		b.text = ""
		var tight: bool = cost.size() <= 2  # 값이 한두 가지면 이름 옆에, 더 많으면 아래 줄에
		b.custom_minimum_size.y = 30 if tight else 52
		var inside: BoxContainer = HBoxContainer.new() if tight else VBoxContainer.new()
		inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inside.alignment = BoxContainer.ALIGNMENT_CENTER
		inside.add_theme_constant_override("separation", 8 if tight else 0)
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.modulate.a = 1.0 if bool(act.enabled) else 0.6
		b.add_child(inside)
		var title: Label = _label("Title", String(act.text).get_slice("\n", 0), TEXT, CozyTheme.INK)
		title.custom_minimum_size.x = 0.0
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		if tight:
			title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(title)
		var row: HBoxContainer = _goods_row(cost, true)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		inside.add_child(row)
	var long: bool = b.text.length() > 26  # 값이 긴 단추가 카드를 안 넓히게
	b.add_theme_font_size_override("font_size", 14 if long else TEXT)
	b.add_theme_font_override("font", ThemeDB.fallback_font)
	CozyTheme.style_button(b, CozyTheme.PAPER2, 3.0 if long else 5.0)
	b.clip_text = long
	if not String(act.id) in ["keepers", "unpick"]:
		b.pressed.connect(func() -> void:
			_picking = ""
			acted.emit(realm, String(act.id)))
	box.add_child(b)
	return b


func _label(node_name: String, text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = CARD_WIDTH - 28.0 # 폭을 먼저 알아야 줄 수를 맞게 셈
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_set_font(l, font_size)
	l.add_theme_color_override("font_color", color)
	return l


## 20은 제목 글꼴 (도트), 나머지는 낮 창과 같은 본문 글꼴
static func _set_font(node: Control, font_size: int) -> void:
	node.add_theme_font_override("font", GameTheme.pixel(20) if font_size == 20 else ThemeDB.fallback_font)
	node.add_theme_font_size_override("font_size", font_size)
