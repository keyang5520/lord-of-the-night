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
## 진 판의 되돌아가기 버튼들 (마지막 장에서만 보임)
var _dawns: VBoxContainer


func _ready() -> void:
	var run: RunState = GameState.run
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
	var run: RunState = GameState.run
	_lines = EndingText.lines_for(run.act_over if run != null else "", run.current_day() if run != null else 0, run != null and run.oath_story)
	var chosen: String = _baron_choice()
	var at: int = _lines.find(EndingText.CHOICE)
	if at >= 0 and chosen != "":
		_lines[at] = EndingText.choice_text(chosen)


## 고른 남작 처리 id (아직이면 "")
func _baron_choice() -> String:
	if GameState.run != null:
		for c: Dictionary in EndingText.BARON_CHOICES:
			if GameState.run.field_flags.has("act1_baron:" + String(c.id)):
				return String(c.id)
	return ""


## 「1막 완료」 화면: 이 판의 결과 한 장
func _show_done() -> void:
	var run: RunState = GameState.run
	_title.text = "1막 완료"
	_text.text = EndingText.done_text(run.territory.audit.place_name() if run.territory != null else "", run.current_day(),
		int(run.levels.get("lord", 1)), run.territory.residents if run.territory != null else 0, _baron_choice())
	_again.visible = true
	_choices.visible = false
	_next.visible = true
	_next.text = "메뉴로"
	_index = _lines.size() - 1


func _watch_again() -> void:
	_again.visible = false
	_title.text = "1막 · 피의 깃발"
	_index = 0
	_show()


func _build_ui(over: String) -> void:
	var back := ColorRect.new()
	back.color = Color(0.05, 0.03, 0.07) if _won else Color(0.08, 0.02, 0.02)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.custom_minimum_size = Vector2(720, 320)
	box.position = Vector2(-360, -160)
	box.add_theme_constant_override("separation", 24)
	add_child(box)
	_title = Label.new()
	_title.name = "EndingTitle"
	_title.text = "1막 · 피의 깃발" if _won else ("들킨 영주" if over == "exposed" else "함락")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 28)
	_title.add_theme_color_override("font_color", Color("f1c40f") if _won else Color(0.9, 0.3, 0.3))
	box.add_child(_title)
	_text = Label.new()
	_text.name = "EndingText"
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(720, 160)
	_text.add_theme_font_size_override("font_size", 18)
	box.add_child(_text)
	_next = Button.new()
	_next.name = "EndingNext"
	_next.focus_mode = Control.FOCUS_NONE
	_next.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_next.custom_minimum_size = Vector2(200, 40)
	_next.pressed.connect(_advance)
	_again = Button.new()
	_again.name = "EndingAgain"
	_again.text = "엔딩 다시 보기"
	_again.focus_mode = Control.FOCUS_NONE
	_again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_again.custom_minimum_size = Vector2(200, 40)
	_again.visible = false
	_again.pressed.connect(_watch_again)
	box.add_child(_again)
	box.add_child(_next)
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
		_choices.add_child(pick)


## 되돌아갈 새벽 버튼 (GameState.rewind_dawns): 하루 앞 새벽부터. 하나라도 있으면 끝에 세바스의 한 장을 더함
func _build_dawns() -> void:
	_dawns = VBoxContainer.new()
	_dawns.name = "EndingDawns"
	_dawns.add_theme_constant_override("separation", 8)
	_dawns.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dawns.visible = false
	_next.get_parent().add_child(_dawns)
	_next.get_parent().move_child(_dawns, _next.get_index())
	var list: Array[Dictionary] = GameState.rewind_dawns()
	for i in list.size():
		var back := Button.new()
		back.name = "EndingDawn_%d" % int(list[i].day)
		back.text = "%s 새벽으로 (%d일)" % ["앞선" if i == 0 and list.size() > 1 else "마지막", int(list[i].day)]
		back.focus_mode = Control.FOCUS_NONE
		back.custom_minimum_size = Vector2(280, 40)
		back.pressed.connect(_rewind.bind(String(list[i].path)))
		_dawns.add_child(back)
	if not list.is_empty():
		_lines.append(EndingText.REWIND)


func _rewind(path: String) -> void:
	if GameState.rewind_to(path):
		get_tree().change_scene_to_file(GameState.run_scene())


func _show() -> void:
	var line: String = _lines[_index] if _index < _lines.size() else ""
	var choosing: bool = line == EndingText.CHOICE
	_text.text = EndingText.CHOICE_PROMPT if choosing else line
	_show_lamp(EndingText.lamp_of(line))
	_choices.visible = choosing
	_next.visible = not choosing
	var last: bool = _index >= _lines.size() - 1
	_next.text = "메뉴로" if last else "▶"
	if _dawns != null:
		_dawns.visible = last


## 성문 등 그림 (C-260): 제목과 글 사이
func _show_lamp(look: String) -> void:
	if is_instance_valid(_lamp):
		_lamp.queue_free()
	_lamp = null
	_text.custom_minimum_size.y = 160.0 if look == "" else 70.0  # 그림이 있으면 글 칸을 줄여 버튼이 화면 안에 남게
	if look == "":
		return
	_lamp = GateLampArt.new(look)
	_lamp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_text.get_parent().add_child(_lamp)
	_text.get_parent().move_child(_lamp, _text.get_index())


## 케일 남작 처리 (C-132): 고른 것을 런에 남기고 (2막에 흔적) 그 뒷글로 바꿔 보임
func _choose(id: String) -> void:
	var run: RunState = GameState.run
	if run != null:
		for c: Dictionary in EndingText.BARON_CHOICES:
			run.field_flags.erase("act1_baron:" + String(c.id))
		run.field_flags["act1_baron:" + id] = true
		GameState.save_run()
	_lines[_index] = EndingText.choice_text(id)
	_show()


func _advance() -> void:
	if _index >= _lines.size() - 1:
		if _won and not GameState.run.field_flags.has(SEEN_FLAG):
			GameState.run.field_flags[SEEN_FLAG] = true
			GameState.save_run()
		GameState.night_map = null
		GameState.field_encounter = null
		GameState.hunters_battle = false
		if not _won:
			GameState.run = null
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	_index += 1
	_show()
