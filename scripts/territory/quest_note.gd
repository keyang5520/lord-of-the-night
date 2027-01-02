class_name QuestNote
extends RefCounted
## 의뢰 게시판 창의 종이 세 가지 (QuestWindow): 걸린 쪽지 · 영입 수배서 · 받은 의뢰 표. 모양만 만들고 누른 뒤의 일은 창이 맡음.
## 한 장에 글은 제목 · 수뿐, 나머지는 그림 (부탁 글 · 조건은 오른쪽 자세히)

const PAPERS: Array[Color] = [Color("fff9e8"), Color("fdeee0"), Color("f2f6e4"), Color("fbf0f0")]
const POSTER := Color("f0d6a4")
const POSTER_EDGE := Color("8a5a34")
## 아직 안 만난 사람의 얼굴: 그림자
const SHADE := Color(0.2, 0.14, 0.12)
const VERBS: Dictionary = {"fetch": "가져오기", "kill": "잡기", "build": "짓기", "rescue": "데려오기"}


## 종이 한 장의 바탕 단추. 고르면 노란 종이 + 진한 테두리
static func _sheet(node_name: String, size: Vector2, paper: Color, edge: Color, selected: bool, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.custom_minimum_size = size
	b.toggle_mode = true
	b.set_pressed_no_signal(selected)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var on: StyleBox = CozyTheme.patch(CozyTheme.LEMON, CozyTheme.WOOD, Color("ffd14d"), 2, true, 10.0)
	b.add_theme_stylebox_override("normal", CozyTheme.patch(paper, edge, paper.lightened(0.5), 2, true, 10.0))
	b.add_theme_stylebox_override("hover", CozyTheme.patch(paper.lightened(0.4), CozyTheme.WOOD, paper.lightened(0.5), 2, true, 10.0))
	for state: String in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, on)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(on_press)
	return b


static func _inside(b: Button, margin: float, gap: int) -> VBoxContainer:
	var box: VBoxContainer = DayKit.column(gap)
	b.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, roundi(margin))
	return box


## side = 얼굴과 제목을 안 가리게 오른쪽 모서리에
static func _pinned(b: Button, side: bool = false) -> void:
	var pin := Control.new()
	pin.name = "Pin"
	pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_child(pin)
	pin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pin.draw.connect(func() -> void: QuestLook.pin(pin, pin.size.x - 18.0 if side else pin.size.x / 2.0))


## 걸린 쪽지: 얼굴 · 제목 / 할 일 그림과 수 · 난이도 / 보상 그림
static func offer(q: Dictionary, face: Texture2D, size: Vector2, selected: bool, on_press: Callable) -> Button:
	var qd: QuestData = QuestBoard.data(String(q.id))
	var b: Button = _sheet("Note_%d" % int(q.uid), size, Color("ffe9a0") if qd.rare else PAPERS[int(q.uid) % PAPERS.size()], Color("c9a070"), selected, on_press)
	b.tooltip_text = "두 번 누르면 바로 받기"
	var box: VBoxContainer = _inside(b, 10.0, 4)
	var head: HBoxContainer = DayKit.row(8)
	box.add_child(head)
	head.add_child(DayKit.slot(QuestLook.bust(face), 44.0))
	var title: Label = QuestLook.words(("★ " if qd.rare else "") + qd.title, DayKit.BODY, CozyTheme.INK, size.x - 20.0 - 52.0 - 14.0)
	title.name = "NoteTitle"
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	var task: HBoxContainer = DayKit.row(8)
	task.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(task)
	task.add_child(DayKit.picture(QuestLook.task_icon(qd.kind, String(qd.need.keys()[0])), 48.0))
	var words: VBoxContainer = DayKit.column(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	task.add_child(words)
	var how: HBoxContainer = DayKit.row(6)
	words.add_child(how)
	var verb: Label = DayKit.text(VERBS.get(qd.kind, ""), DayKit.NOTE, CozyTheme.INK2)
	verb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	how.add_child(verb)
	how.add_child(QuestLook.skulls(qd.grade))
	words.add_child(DayKit.text(amount(qd), DayKit.BODY))
	var gifts: HBoxContainer = DayKit.row(10)
	gifts.name = "Gifts"
	box.add_child(gifts)
	var list: Array[Dictionary] = QuestLook.rewards(qd.grade, qd.reward)
	var room: float = size.x - 20.0
	var shown: int = 0
	for r: Dictionary in list:
		var chip: HBoxContainer = QuestLook.reward_chip(r, 24.0, DayKit.NOTE, CozyTheme.LEAF)
		var wide: float = chip.get_combined_minimum_size().x + 10.0
		if room - wide < (26.0 if shown < list.size() - 1 else -10.0):
			chip.free()
			break
		room -= wide
		shown += 1
		gifts.add_child(chip)
	if shown < list.size():
		gifts.add_child(DayKit.text("+%d" % (list.size() - shown), DayKit.NOTE, CozyTheme.INK2))
	DayKit.let_through(b)
	_pinned(b, true)
	return b


## 할 일의 수 「가죽 5개」 · 「늑대 3마리」 · 「1명」 · 「사냥막 2레벨」
static func amount(qd: QuestData) -> String:
	var n: int = int(qd.need.values()[0])
	var key: String = String(qd.need.keys()[0])
	match qd.kind:
		"fetch":
			return "%s %d개" % [Goods.title(key), n]
		"kill":
			return "%s %d마리" % [QuestBoard.foes_name(key), n]
		"rescue":
			return "길 잃은 %d명" % n
	var b: BuildingData = TerritoryLogic.building_data(key)
	return "%s%s" % [b.display_name if b != null else "", " %d레벨" % n if n > 1 else ""]


## 영입 쪽지: 수배서처럼 길쭉한 누런 종이. 큰 그림자 얼굴 · 이름 · ★ · 맡을 일
static func poster(person: String, face: Texture2D, star: int, role: String, size: Vector2, selected: bool, on_press: Callable) -> Button:
	var b: Button = _sheet("RecruitNote", size, POSTER, POSTER_EDGE, selected, on_press)
	var box: VBoxContainer = _inside(b, 12.0, 6)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var head := DayKit.text("성에 오고 싶은 사람", DayKit.NOTE, Color("7a2c2c"))
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var frame: PanelContainer = DayKit.slot(face, minf(size.x - 48.0, 128.0), Color("e0bd84"))
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(frame.get_child(0) as TextureRect).self_modulate = SHADE
	box.add_child(frame)
	for part: Array in [[person, DayKit.BODY, CozyTheme.INK], ["★".repeat(star), DayKit.BODY, CozyTheme.WARN], [role, DayKit.NOTE, CozyTheme.INK2]]:
		var line: Label = QuestLook.words(part[0], part[1], part[2], size.x - 28.0)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(line)
	DayKit.let_through(b)
	_pinned(b)
	return b


## 빈 자리: 옅은 칸
static func empty(words: String, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.3, 0.14, 0.06, 0.05)
	style.border_color = Color(0.3, 0.14, 0.06, 0.18)
	style.set_border_width_all(2)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	var label: Label = DayKit.text(words, DayKit.NOTE, CozyTheme.INK3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return panel


## 받은 의뢰 한 장: 그림 · 제목 · 막대와 수. 다 했으면 「끝남」 도장
static func ticket(node_name: String, title: String, art: Texture2D, have: int, want: int, state: String, ready: bool, size: Vector2, selected: bool, on_press: Callable) -> Button:
	var b: Button = _sheet(node_name, size, Color("cdebc0") if ready else Color("f4f8e8"), CozyTheme.edge(CozyTheme.MINT), selected, on_press)
	b.tooltip_text = title
	var line: HBoxContainer = DayKit.row(8)
	b.add_child(line)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	line.add_child(DayKit.picture(art, 48.0))
	var words: VBoxContainer = DayKit.column(3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	var now: Label = DayKit.text(state, DayKit.NOTE, CozyTheme.LEAF)
	now.name = "RecruitProgress" if node_name == "RecruitActive" else "Progress"
	for label: Label in [DayKit.text(title, DayKit.BODY), now]:
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(label)
	if want > 0 and not ready:
		var bar: ProgressBar = DayKit.bar(have, want, CozyTheme.LEAF, 8.0)
		words.add_child(bar)
		words.move_child(bar, 1)
	DayKit.let_through(b)
	if ready:
		var mark: Control = QuestLook.stamp("끝남")
		b.add_child(mark)
		mark.position = Vector2(size.x - 72.0, size.y - 42.0)
	return b
