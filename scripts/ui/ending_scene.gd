extends Control
## 1막 끝 화면 (C-119, story/act1.md 4장). RunState.act_over로 갈림:
##   "won:<영지>"       결전 승리 — 케일 남작령이면 7장면 (반지 · 남작 처리 고르기 · 깃발 · 명령서 · 카시안 · 은빛 행렬 · 「나라를 지으시죠」, C-132)
##   "exposed"          교단의 진격을 못 막음 — 「들킨 영주」
##   "conquered:<영지>" 결전에서 지고 반격도 못 막음
## 이긴 판을 끝까지 본 저장을 다시 열면 (이어하기) 「1막 완료」 한 장: [엔딩 다시 보기] · [메뉴로] (C-224)
## 글을 한 장씩 넘기고, 끝에 [메뉴로]. 진 판은 저장을 지우지 않고 마지막 장에서 「앞선 새벽으로」 되돌아감 (하루 앞 · 그날 새벽)

const MENU_SCENE: String = "res://scenes/ui/title.tscn"

var _lines: PackedStringArray = []
var _index: int = 0
var _won: bool = false
var _title: Label
var _text: Label
var _next: Button
## 케일 남작 처리 고르기 버튼 줄 (C-132, 고르기 줄에서만 보임)
var _choices: HBoxContainer
## 엔딩을 끝까지 봄 (field_flags, C-224)
const SEEN_FLAG: String = "act1_ending_seen"
var _again: Button
var _lamp: GateLampArt
## 뒤에 깔린 도트 배경 (StoryArt) · 흐른 초 · 어둠에서 밝아지기
var _art: Control
var _done_card: ActDoneCard
var _panel: PanelContainer
var _place: String = ""
var _people: Array = []
## 붉은 등을 마을 문에 건 뒤인가 (그다음부터 문이 나오면 늘 켜져 있음)
var _hung: bool = false
var _clock: float = 0.0
var _dark: float = 1.0
const FADE_SECONDS: float = 0.6
## 진 판의 되돌아가기 버튼들 (마지막 장에서만 보임)
var _dawns: VBoxContainer


func _ready() -> void:
	var run: RunState = GameStore.now.run
	var over: String = run.act_over if run != null else ""
	_won = over.begins_with("won")
	_read_lines()
	_build_ui(over)
	if not _won:
		_build_dawns()
	if _won and run.field_flags.has(SEEN_FLAG):
		_show_done()
	else:
		_show()


## 넘겨 볼 글. 남작 처리를 이미 골랐으면 (보다가 끈 저장) 다시 묻지 않음
func _read_lines() -> void:
	var run: RunState = GameStore.now.run
	_lines = EndingText.lines_for(run.act_over if run != null else "", run.current_day() if run != null else 0, run)
	var chosen: String = _baron_choice()
	if chosen != "":
		_lines = EndingText.with_choice(_lines, chosen)


## 고른 남작 처리 id (아직이면 "")
func _baron_choice() -> String:
	if GameStore.now.run != null:
		for c: Dictionary in EndingText.BARON_CHOICES:
			if GameStore.now.run.field_flags.has(Flags.ACT1_BARON + String(c.id)):
				return String(c.id)
	return ""


## 「1막 완료」 화면: 이 판의 결과 한 장
func _show_done() -> void:
	var run: RunState = GameStore.now.run
	_title.text = "1막 완료"
	_place = "gate_home"
	_hung = true
	_people = []
	var full: PackedStringArray = EndingText.done_text(run.territory.audit.place_name() if run.territory != null else "", run.current_day(),
		int(run.levels.get("lord", 1)), run.territory.residents if run.territory != null else 0, _baron_choice(), run).split("\n")
	_text.text = full[-1]
	_title.visible = false
	_done_card = ActDoneCard.new().setup(run, full[0] + "\n" + full[1].get_slice(" · 케일 남작", 0), full[1].get_slice("케일 남작: ", 1) if full[1].contains("케일 남작: ") else "", LieThread.summary(run))
	_done_card.custom_minimum_size.x = 1040
	add_child(_done_card)
	_place_done()
	_again.visible = true
	_choices.visible = false
	_next.visible = true
	_next.text = "메뉴로"
	_index = _lines.size() - 1


## 결과 카드: 글 상자 위 빈자리 가운데
func _place_done() -> void:
	if not is_instance_valid(_done_card):
		return
	_text.custom_minimum_size.y = 0
	for i in 2:  # 줄 바꿈이 자리 잡은 뒤
		await get_tree().process_frame
	if not is_instance_valid(_done_card):
		return
	_panel.offset_top = _panel.offset_bottom - _panel.get_combined_minimum_size().y
	_done_card.reset_size()
	var free: float = size.y - DialogBox.BOX_BOTTOM - _panel.get_combined_minimum_size().y
	_done_card.position = Vector2(size.x - _done_card.size.x, maxf(free - _done_card.size.y, 0.0)) / 2.0


func _watch_again() -> void:
	_again.visible = false
	if is_instance_valid(_done_card):
		_done_card.queue_free()
	_title.visible = true
	_text.custom_minimum_size.y = 62
	_title.text = "1막 · 피의 깃발"
	_index = 0
	_show()


func _build_ui(over: String) -> void:
	_art = Control.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_art)
	add_child(_art)
	_title = Label.new()
	_title.name = "EndingTitle"
	_title.text = "1막 · 피의 깃발" if _won else ("들킨 영주" if over == "exposed" else "함락")
	GameTheme.title(_title, 24)
	_title.add_theme_color_override("font_color", GameTheme.GOLD if _won else MoonTheme.BLOOD_HI)
	_title.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.06, 0.9))
	_title.add_theme_constant_override("outline_size", 8)
	_panel = PanelContainer.new()  # 아래 글 상자: 글 장면 (StoryScene)과 같은 자리 · 같은 모양
	_panel.add_theme_stylebox_override("panel", MoonTheme.talk(16.0))
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.offset_left = DialogBox.BOX_MARGIN
	_panel.offset_right = -DialogBox.BOX_MARGIN
	_panel.offset_bottom = -DialogBox.BOX_BOTTOM
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_panel.add_child(box)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER  # 글 상자 안 맨 위: 그림 (들보 · 깃발)을 안 가림
	box.add_child(_title)
	_text = Label.new()
	_text.name = "EndingText"
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(960, 62)
	_text.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.add_theme_font_size_override("font_size", GameTheme.read_size(21))
	box.add_child(_text)
	_next = Button.new()
	_next.name = "EndingNext"
	_next.focus_mode = Control.FOCUS_NONE
	_next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_next.custom_minimum_size = Vector2(200, 40)
	_next.pressed.connect(_advance)
	MoonTheme.style_button(_next, 8.0)
	_again = Button.new()
	_again.name = "EndingAgain"
	_again.text = "엔딩 다시 보기"
	_again.focus_mode = Control.FOCUS_NONE
	_again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_again.custom_minimum_size = Vector2(200, 40)
	_again.visible = false
	_again.pressed.connect(_watch_again)
	MoonTheme.style_button(_again, 8.0)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	buttons.add_child(_again)
	buttons.add_child(_next)
	box.add_child(buttons)
	_choices = HBoxContainer.new()
	_choices.name = "EndingChoices"
	_choices.alignment = BoxContainer.ALIGNMENT_CENTER
	_choices.add_theme_constant_override("separation", 16)
	_choices.visible = false
	box.add_child(_choices)
	for c: Dictionary in EndingText.BARON_CHOICES:
		var pick := Button.new()
		pick.name = "EndingChoice_" + String(c.id)
		pick.text = "%s (%s)" % [c.label, c.path]
		pick.focus_mode = Control.FOCUS_NONE
		pick.custom_minimum_size = Vector2(220, 40)
		pick.pressed.connect(_choose.bind(String(c.id)))
		MoonTheme.style_button(pick, 8.0)
		_choices.add_child(pick)


## 되돌아갈 새벽 버튼 (GameState.rewind_dawns): 하루 앞 새벽부터. 하나라도 있으면 끝에 세바스의 한 장을 더함
func _build_dawns() -> void:
	_dawns = VBoxContainer.new()
	_dawns.name = "EndingDawns"
	_dawns.add_theme_constant_override("separation", 8)
	_dawns.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dawns.visible = false
	var column: Node = _next.get_parent().get_parent()
	column.add_child(_dawns)
	column.move_child(_dawns, _next.get_parent().get_index())
	var list: Array[Dictionary] = GameStore.now.rewind_dawns()
	for i in list.size():
		var back := Button.new()
		back.name = "EndingDawn_%d" % int(list[i].day)
		back.text = "%s 새벽으로 (%d일)" % ["앞선" if i == 0 and list.size() > 1 else "마지막", int(list[i].day)]
		back.focus_mode = Control.FOCUS_NONE
		back.custom_minimum_size = Vector2(280, 40)
		back.pressed.connect(_rewind.bind(String(list[i].path)))
		MoonTheme.style_button(back, 8.0)
		_dawns.add_child(back)
	if not list.is_empty():
		_lines.append(EndingText.REWIND)


func _rewind(path: String) -> void:
	if GameStore.now.rewind_to(path):
		get_tree().change_scene_to_file(GameStore.now.run_scene())


func _show() -> void:
	var line: String = _lines[_index] if _index < _lines.size() else ""
	var choosing: bool = line == EndingText.CHOICE
	_text.text = EndingText.CHOICE_PROMPT if choosing else line
	_show_lamp(EndingText.lamp_of(line))
	var row: Array = EndingText.place_of(line)
	_people = row.slice(1)
	_hung = _hung or _lines.find(EndingText.LAMP_HUNG) in range(0, _index)
	if not row.is_empty() and row[0] != _place:
		_place = row[0]
		_dark = 1.0
	_choices.visible = choosing
	_next.visible = not choosing
	var last: bool = _index >= _lines.size() - 1
	_next.text = "메뉴로" if last else "▶"
	if _dawns != null:
		_dawns.visible = last


## 성문 등 그림 (C-260): 빼앗은 등은 화면 가운데 크게 (불이 꺼지고 문장이 드러남), 다시 켠 등은 마을 문 들보에
func _show_lamp(look: String) -> void:
	if is_instance_valid(_lamp):
		_lamp.queue_free()
	_lamp = null
	if look == "":
		return
	_lamp = GateLampArt.new(look, look != "red", false)
	add_child(_lamp)
	move_child(_lamp, _art.get_index() + 1)
	_lamp.size = _lamp.custom_minimum_size
	_lamp.position = Vector2((size.x - _lamp.size.x) / 2.0, 82.0 if look == "red" else 6.0)


func _process(delta: float) -> void:
	_clock += delta
	_dark = move_toward(_dark, 0.0, delta / FADE_SECONDS)
	_art.queue_redraw()


func _draw_art() -> void:
	var lit: int = GameStore.now.run.rescue_log.oath_done.size() if GameStore.now.run != null else 0
	StoryArt.draw(_art, _art.size, _place, _clock, {"shadow": 0.9, "lit": lit, "hung": _hung and _lamp == null})
	for i in _people.size():
		if String(_people[i]) != "":
			StoryArt.person(_art, _art.size, String(_people[i]).get_slice("/", 0), String(_people[i]).get_slice("/", 1) if String(_people[i]).contains("/") else "", i == 0, _panel.position.y + DialogBox.PORTRAIT_SINK, minf(300.0, _art.size.y * 0.46), true, 0.05)
	if _place == "":
		_art.draw_rect(Rect2(Vector2.ZERO, _art.size), Color("120a18"))
	if _dark > 0.0:
		_art.draw_rect(Rect2(Vector2.ZERO, _art.size), Color(0, 0, 0, _dark))


## 케일 남작 처리 (C-132): 고른 것을 런에 남기고 (2막에 흔적) 그 뒷글로 바꿔 보임
func _choose(id: String) -> void:
	var run: RunState = GameStore.now.run
	if run != null:
		for c: Dictionary in EndingText.BARON_CHOICES:
			run.field_flags.erase(Flags.ACT1_BARON + String(c.id))
		run.field_flags[Flags.ACT1_BARON + id] = true
		GameStore.now.save_run()
	_lines = EndingText.with_choice(_lines, id)
	_show()


func _advance() -> void:
	if _index >= _lines.size() - 1:
		if _won and not GameStore.now.run.field_flags.has(SEEN_FLAG):
			GameStore.now.run.field_flags[SEEN_FLAG] = true
			GameStore.now.save_run()
		GameStore.now.night_map = null
		GameStore.now.field_encounter = null
		GameStore.now.hunters_battle = false
		if not _won:
			GameStore.now.run = null
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	_index += 1
	_show()
