extends Control
## 1막 끝 화면 (C-119, story/act1.md 4장). RunState.act_over로 갈림:
##   "won:<영지>"       결전 승리 — 움직이는 장면 「남작의 성」 → 글 한 장 (모닥불) → 「돌아온 마을 · 수도 기록청」 (단계표 EndingPlay, 재생 EndingCutscene) → 「변경의 밤」 (TurnScene) → 다음 날 아침 (13일 영지)
##   "exposed"          교단의 진격을 못 막음 — 「들킨 영주」
##   "conquered:<영지>" 결전에서 지고 반격도 못 막음
## 2막이 이어지기 전에 1막을 끝낸 저장을 열면 (이어하기) 「1막 완료」 한 장: [엔딩 다시 보기] · [메뉴로] · [다음 이야기로]
## 진 판은 글을 한 장씩 넘기고, 끝에 [메뉴로]. 저장을 지우지 않고 마지막 장에서 「앞선 새벽으로」 되돌아감 (하루 앞 · 그날 새벽)

const MENU_SCENE: String = "res://scenes/ui/title.tscn"

var _lines: PackedStringArray = []
var _index: int = 0
var _won: bool = false
var _title: Label
var _text: Label
var _next: Button
## 움직이는 장면 (없으면 글 화면)
var _scene: EndingCutscene
## 이긴 판의 두 장면 사이 (모닥불 한 장)인가
var _between: bool = false
## 엔딩을 끝까지 봄 (field_flags, C-224)
const SEEN_FLAG: String = Flags.ACT1_ENDING_SEEN
var _again: Button
var _menu: Button
## 「1막 완료」에서 다시 보는 중: 끝나면 2막이 아니라 그 화면으로
var _rewatch: bool = false
## 이 화면을 이미 떠남 (두 번 넘어가지 않게)
var _left: bool = false
## 뒤에 깔린 도트 배경 (StoryArt) · 흐른 초 · 어둠에서 밝아지기
var _art: Control
var _done_card: ActDoneCard
var _panel: PanelContainer
var _place: String = ""
var _people: Array = []
## 붉은 등이 마을 문에 걸려 있나 (「1막 완료」 화면)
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
	if _won and run.field_flags.has(SEEN_FLAG) and _baron_choice() != "":  # 남작을 어떻게 할지 안 고른 옛 저장은 엔딩부터 (2막이 그 답을 씀)
		_show_done()
	elif _won:
		_play_hall()
	else:
		_show()


func _read_lines() -> void:
	var run: RunState = GameStore.now.run
	_lines = EndingText.lines_for(run.act_over if run != null else "", run.current_day() if run != null else 0, run)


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
	_title.text = "피의 깃발"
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
	_menu.visible = true
	_next.text = "다음 이야기로"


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
	_menu.visible = false
	_rewatch = true
	if is_instance_valid(_done_card):
		_done_card.queue_free()
	_title.visible = true
	_text.custom_minimum_size.y = 62
	_title.text = "피의 깃발"
	_hung = false
	_play_hall()


## 장면 1: 남작의 성. 이미 골랐으면 (보다가 끈 저장 · 다시 보기) 묻지 않고 고른 쪽
func _play_hall() -> void:
	_play(EndingPlay.hall(GameStore.now.run, _baron_choice(), _choose), func() -> void:
		_between = true
		_show())


func _play_home() -> void:
	_between = false
	_play(EndingPlay.home(GameStore.now.run), _show_done if _rewatch else _leave)


func _play(steps: CutsceneData, after: Callable) -> void:
	_panel.visible = false
	_scene = EndingCutscene.new()
	_scene.name = "EndingCutscene"
	_scene.play(steps)
	_scene.finished.connect(func() -> void:
		_scene.queue_free()
		_scene = null
		_panel.visible = true
		_dark = 1.0
		after.call(), CONNECT_ONE_SHOT)
	add_child(_scene)


func _build_ui(over: String) -> void:
	_art = Control.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.draw.connect(_draw_art)
	add_child(_art)
	_title = Label.new()
	_title.name = "EndingTitle"
	_title.text = "피의 깃발" if _won else ("들킨 영주" if over == "exposed" else "함락")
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
	_again = _done_button("EndingAgain", "엔딩 다시 보기", _watch_again)
	_menu = _done_button("EndingMenu", "메뉴로", _to_menu)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	buttons.add_child(_again)
	buttons.add_child(_menu)
	buttons.add_child(_next)
	box.add_child(buttons)


## 「1막 완료」 화면에서만 보이는 단추
func _done_button(id: String, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = id
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.custom_minimum_size = Vector2(200, 40)
	b.visible = false
	b.pressed.connect(on_press)
	MoonTheme.style_button(b, 8.0)
	return b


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
	var line: String = _lines[_index]
	_text.text = line
	var row: Array = EndingText.place_of(line)
	_people = row.slice(1)
	if not row.is_empty() and row[0] != _place:
		_place = row[0]
		_dark = 1.0
	var last: bool = _index >= _lines.size() - 1 and not _between
	_next.text = "메뉴로" if last else "▶"
	if _dawns != null:
		_dawns.visible = last


func _process(delta: float) -> void:
	_clock += delta
	_dark = move_toward(_dark, 0.0, delta / FADE_SECONDS)
	_art.queue_redraw()


func _draw_art() -> void:
	var lit: int = GameStore.now.run.rescue_log.oath_done.size() if GameStore.now.run != null else 0
	StoryArt.draw(_art, _art.size, _place, _clock, {"shadow": 0.9, "lit": lit, "hung": _hung})
	for i in _people.size():
		if String(_people[i]) != "":
			StoryArt.person(_art, _art.size, String(_people[i]).get_slice("/", 0), String(_people[i]).get_slice("/", 1) if String(_people[i]).contains("/") else "", i == 0, _panel.position.y + DialogBox.PORTRAIT_SINK, minf(300.0, _art.size.y * 0.46), true, 0.05)
	if _place == "":
		_art.draw_rect(Rect2(Vector2.ZERO, _art.size), Color("120a18"))
	if _dark > 0.0:
		_art.draw_rect(Rect2(Vector2.ZERO, _art.size), Color(0, 0, 0, _dark))


## 케일 남작 처리 (C-132): 고른 것을 런에 남김 (2막에 흔적)
func _choose(id: String) -> void:
	var run: RunState = GameStore.now.run
	for c: Dictionary in EndingText.BARON_CHOICES:
		run.field_flags.erase(Flags.ACT1_BARON + String(c.id))
	run.field_flags[Flags.ACT1_BARON + id] = true
	GameStore.now.save_run()


## 끝까지 봄 → 이긴 판은 2막의 첫 아침, 진 판은 메뉴. 저장은 한 번에 바뀜: 그 앞에 꺼지면 엔딩부터, 뒤에 꺼지면 13일 아침부터
func _leave() -> void:
	if not _won:
		_to_menu()
		return
	if _left:
		return
	_left = true
	_clear_night()
	GameStore.now.run.field_flags[SEEN_FLAG] = true
	GameStore.now.run.begin_act2()
	GameStore.now.save_dawn()
	_panel.visible = false
	if is_instance_valid(_done_card):
		_done_card.visible = false
	var turn: TurnScene = TurnScene.new().setup(GameStore.now.run.territory.day)
	turn.finished.connect(func() -> void: get_tree().change_scene_to_file(GameStore.now.run_scene()), CONNECT_ONE_SHOT)
	add_child(turn)


func _to_menu() -> void:
	if _left:
		return
	_left = true
	_clear_night()
	if not _won:
		GameStore.now.run = null
	get_tree().change_scene_to_file(MENU_SCENE)


func _clear_night() -> void:
	GameStore.now.night_map = null
	GameStore.now.field_encounter = null
	GameStore.now.hunters_battle = false


func _advance() -> void:
	if _between:
		_play_home()
		return
	if _won or _index >= _lines.size() - 1:
		_leave()
		return
	_index += 1
	_show()
