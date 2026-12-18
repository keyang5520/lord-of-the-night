extends Control
## 1막 끝 화면 (C-119, story/act1.md 4장). RunState.act_over로 갈림:
##   "won:<영지>"       결전 승리 — 무릎 꿇은 영지의 상징 → 지도에 피의 깃발 → 남은 세 영지 · 제국 실루엣 → 「나라를 지으시죠」
##   "exposed"          교단의 진격을 못 막음 — 「들킨 영주」
##   "conquered:<영지>" 결전에서 지고 반격도 못 막음
## 글을 한 장씩 넘기고, 끝에 [메뉴로] (진 판은 저장을 지움 = 1막 처음부터 · 이긴 판의 저장은 그대로)

const MENU_SCENE: String = "res://scenes/battle/battle_select.tscn"

var _lines: PackedStringArray = []
var _index: int = 0
var _won: bool = false
var _title: Label
var _text: Label
var _next: Button


func _ready() -> void:
	var run: RunState = GameState.run
	var over: String = run.act_over if run != null else ""
	_won = over.begins_with("won")
	_lines = EndingText.lines_for(over, run.current_day() if run != null else 0)
	if not _won:  # 진 판: 1막 처음부터 (저장 · 중단 저장 · 새벽 저장을 지움)
		GameState.delete_save()
		for path: String in [GameState.SUSPEND_PATH, GameState.DAWN_PATH]:
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)
	_build_ui(over)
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
	box.add_child(_next)


func _show() -> void:
	_text.text = _lines[_index] if _index < _lines.size() else ""
	var last: bool = _index >= _lines.size() - 1
	_next.text = ("메뉴로" if _won else "메뉴로 (1막 처음부터)") if last else "▶"


func _advance() -> void:
	if _index >= _lines.size() - 1:
		GameState.night_map = null
		GameState.field_encounter = null
		GameState.hunters_battle = false
		if not _won:
			GameState.run = null
		get_tree().change_scene_to_file(MENU_SCENE)
		return
	_index += 1
	_show()
