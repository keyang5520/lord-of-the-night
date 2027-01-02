class_name ConfirmBox
extends CanvasLayer
## 공용 확인 창 (C-071, screens.md 「공용 확인 창」): 화면 가운데 네모 + 뒤는 살짝 어둡게.
## 큰 글씨 질문 한 줄 + 작은 글씨 결과 줄 0~3개 + [예] [아니오]. Enter = 예 · Esc = 아니오 · 창 밖 클릭 = 아니오.
## 버튼으로만 닫히는 창 (opts locked): Esc · 창 밖 클릭은 먹기만 하고 아무 일도 없음 (18:00 「사냥을 나가실 시간」).
## 웹으로 치면 어디서나 부르는 공용 confirm() 모달 컴포넌트. 한 번에 하나만 뜸.
##   ConfirmBox.ask("식당을 철거하시겠습니까?", ["나무 15를 돌려받습니다"], func(): ...)
## 떠 있는 동안 영지 시계는 멈춤 (territory_scene이 is_open()을 봄). 아래 화면 클릭 · 단축키는 막힘.


## 지금 떠 있는 창 (없으면 null)
static var current: ConfirmBox = null

var panel: PanelContainer
var box: VBoxContainer
var yes_button: Button
var no_button: Button
var when_yes: Callable
var when_no: Callable
var closed: bool = false
## 버튼으로만 닫힘 (Esc · 창 밖 클릭은 먹기만). 다른 창이 밀어내면 아무것도 안 부르고 닫힘
var locked: bool = false
## 창을 띄운 화면: 화면이 바뀌면 (밤 지도 → 영지 …) 아무것도 안 하고 닫힘
var _scene: Node = null
## 밝은 종이로 그릴까 (낮 영지 위에서만, C-216): 띄운 화면의 bright_windows()가 정함. 밤 · 시작 화면은 어두운 쪽
var _bright: bool = false


## 목적격 조사만 (을 / 를): 한글은 받침, 숫자는 읽는 소리 (7 = 칠 → 을), 그 밖엔 를
static func obj(word: String) -> String:
	if word.is_empty():
		return "를"
	var code: int = word.unicode_at(word.length() - 1)
	if code >= 0xAC00 and code <= 0xD7A3:
		return "을" if (code - 0xAC00) % 28 != 0 else "를"
	if code >= 0x30 and code <= 0x39:
		return "을" if (code - 0x30) in [0, 1, 3, 6, 7, 8] else "를"
	return "를"


static func is_open() -> bool:
	return current != null and is_instance_valid(current) and not current.closed


## 창을 띄움. opts: yes_text · no_text · yes_name · no_name · no_only (버튼 하나 = 「아니오」 자리, 글은 no_text) ·
## extra (질문 아래 · 버튼 위에 붙일 Control 배열) · after (버튼 아래에 붙일 Control 배열) · width ·
## icon (질문 위 그림) · danger (되돌릴 수 없는 「예」: 분홍. 안 주면 물음 글로 알아봄) · locked (버튼으로만 닫힘: Esc · 창 밖 클릭은 아무 일 없음)
static func ask(question: String, notes: Array = [], on_yes: Callable = Callable(), on_no: Callable = Callable(), opts: Dictionary = {}) -> ConfirmBox:
	close_any()
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var c := ConfirmBox.new()
	c.name = "ConfirmBox"
	c.when_yes = on_yes
	c.when_no = on_no
	c.locked = bool(opts.get("locked", false))
	c._bright = tree.current_scene != null and tree.current_scene.has_method("bright_windows") and bool(tree.current_scene.call("bright_windows"))
	c._build(question, notes, opts)
	c._scene = tree.current_scene
	tree.root.add_child(c)
	current = c
	return c


## 떠 있는 창을 밀어냄 (= 아니오). 버튼으로만 닫히는 창은 아무것도 안 부르고 닫힘
static func close_any() -> void:
	if not is_open():
		return
	if current.locked:
		current.when_no = Callable()
	current.close(false)


func _build(question: String, notes: Array, opts: Dictionary) -> void:
	layer = 90
	var shade := ColorRect.new()  # 뒤는 살짝 어둡게 · 창 밖 클릭 = 아니오
	shade.name = "ConfirmShade"
	shade.color = Color(0, 0, 0, 0.35)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and not locked:
			UiSounds.cue("cancel")
			close(false))
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	panel = PanelContainer.new()
	panel.name = "ConfirmPanel"
	panel.add_theme_stylebox_override("panel", CozyTheme.window(18.0) if _bright else MoonTheme.window(0.98, 18.0))
	panel.theme = CozyTheme.theme() if _bright else MoonTheme.theme()
	panel.custom_minimum_size = Vector2(float(opts.get("width", 400)), 0)
	center.add_child(panel)
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var icon: Texture2D = opts.get("icon") as Texture2D
	if icon != null:
		var pic: TextureRect = DayKit.picture(icon, 64.0)
		pic.name = "ConfirmIcon"
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(pic)
	var title := Label.new()
	title.name = "ConfirmQuestion"
	title.text = question
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 17)
	box.add_child(title)
	for note in notes:
		if String(note) != "":
			box.add_child(_note_line(String(note)))
	for extra: Control in opts.get("extra", []):
		box.add_child(extra)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	box.add_child(buttons)
	if not opts.get("no_only", false):
		yes_button = _button(String(opts.get("yes_text", "예")), String(opts.get("yes_name", "ConfirmYes")))
		var danger: bool = bool(opts.get("danger", cannot_undo(question)))
		if _bright:
			CozyTheme.style_button(yes_button, CozyTheme.PINK if danger else CozyTheme.MINT)
			if danger:
				yes_button.add_theme_color_override("font_color", CozyTheme.ROSE)
		elif danger:
			yes_button.add_theme_color_override("font_color", MoonTheme.BLOOD_HI)
		yes_button.set_meta("danger", danger)
		UiSounds.tag(yes_button, "confirm")
		yes_button.pressed.connect(func() -> void: close(true))
		buttons.add_child(yes_button)
	no_button = _button(String(opts.get("no_text", "아니오")), String(opts.get("no_name", "ConfirmNo")))
	UiSounds.tag(no_button, "confirm" if opts.get("no_only", false) and not no_button.text.begins_with("닫기") else "cancel")  # 버튼이 하나면 「확인」
	no_button.pressed.connect(func() -> void: close(false))
	buttons.add_child(no_button)
	for after: Control in opts.get("after", []):
		box.add_child(after)


## 결과 줄의 성격: 1 = 좋은 것 (초록) · −1 = 잃는 것 (분홍) · 0 = 그냥 알림. 글로만 가르니 새 낱말은 여기에
const LOSS_WORDS: Array[String] = ["잃습니다", "줄어듭니다", "의심 +", "기분 −", "빠집니다", "떠나", "다시 오지 않", "돌아갈 수 없", "질 가능성", "풀립니다", "0이 됩니다", "죽습니다"]
const GAIN_WORDS: Array[String] = ["돌려받습니다", "그대로 남습니다", "벌칙은 없습니다", "이어집니다", "의심 −", "바로 성에 갑니다"]


static func tone(note: String) -> int:
	if note.begins_with("세바스:") or note.contains("돌려받는 것이 없"):
		return 0
	if LOSS_WORDS.any(func(w: String) -> bool: return note.contains(w)) or (note.begins_with("유지비") and note.contains("→")):
		return -1
	if GAIN_WORDS.any(func(w: String) -> bool: return note.contains(w)) or (note.contains(" → ") and not note.contains("드는 것")):
		return 1
	return 0


## 되돌릴 수 없는 물음인가 (「예」를 분홍으로). opts danger를 주면 그것이 이김
static func cannot_undo(question: String) -> bool:
	return ["철거하시", "버리시", "떠나보낼", "내보낼", "포기", "돌아갈 수 없", "처형", "지우시", "삭제"].any(func(w: String) -> bool: return question.contains(w))


## 결과 한 줄 (박스의 바로 아래 Label): 좋은 것 · 잃는 것은 색 바탕 + 앞 표, 「세바스: …」는 얼굴과 함께
func _note_line(note: String) -> Label:
	var line := Label.new()
	line.text = note
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", 13)
	line.add_theme_color_override("font_color", CozyTheme.INK2 if _bright else MoonTheme.INK2)
	var feel: int = tone(note)
	if feel != 0:
		line.add_theme_stylebox_override("normal", _tone_box(feel))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if _bright:
			line.add_theme_color_override("font_color", CozyTheme.INK)
		var sign: Label = DayKit.text("＋" if feel > 0 else "−", 15, (CozyTheme.LEAF if feel > 0 else CozyTheme.ROSE) if _bright else (MoonTheme.DONE if feel > 0 else MoonTheme.BLOOD_HI))
		sign.name = "Tone"
		sign.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		sign.offset_left = 9
		line.add_child(sign)
	elif note.begins_with("세바스:"):
		var bare := StyleBoxEmpty.new()
		bare.content_margin_left = 52
		bare.content_margin_top = 4
		bare.content_margin_bottom = 4
		line.add_theme_stylebox_override("normal", bare)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.custom_minimum_size.y = 46
		var face: TextureRect = DayKit.picture(PixelArt.character("sebas"), 42.0)
		face.name = "Speaker"
		line.add_child(face)
		face.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		face.offset_left = 2
		face.offset_right = 44
		face.offset_top = -21
		face.offset_bottom = 21
	return line


func _tone_box(feel: int) -> StyleBox:
	var look: StyleBox
	if _bright:
		var tint: Color = (CozyTheme.MINT if feel > 0 else CozyTheme.PINK).lerp(CozyTheme.PAPER, 0.35)
		look = CozyTheme.tile(tint, CozyTheme.edge(tint), 6.0).duplicate()
	else:
		look = MoonTheme.box(MoonTheme.DONE_BG if feel > 0 else MoonTheme.HEAD, Color(MoonTheme.DONE if feel > 0 else MoonTheme.BLOOD, 0.6), 1, 6.0)
	look.content_margin_left = 30.0
	return look


static func _button(text: String, button_name: String) -> Button:
	var button := Button.new()
	button.name = button_name
	button.text = text
	button.custom_minimum_size = Vector2(110, 36)
	button.focus_mode = Control.FOCUS_NONE
	return button


## 닫고 고른 쪽을 부름 (yes = 예). 창을 먼저 없앤 뒤 부름 (「예」가 화면을 바꿔도 안전)
func close(yes: bool) -> void:
	if closed:
		return
	closed = true
	if current == self:
		current = null
	var picked: Callable = when_yes if yes and yes_button != null else when_no
	queue_free()
	if picked.is_valid():
		picked.call()


func _process(_delta: float) -> void:
	if not closed and get_tree().current_scene != _scene:
		closed = true
		if current == self:
			current = null
		queue_free()


## 키: Enter = 예 (Space는 일시정지 키라 안 받음) · Esc = 아니오. 그 밖의 키는 아래 화면으로 안 감
func _input(event: InputEvent) -> void:
	if closed or event.is_echo():
		return
	if event is InputEventKey or event is InputEventJoypadButton:
		if event.is_action_pressed("ui_accept") and not event.is_action_pressed("time_pause") and yes_button != null and not yes_button.disabled:
			get_viewport().set_input_as_handled()
			UiSounds.cue("confirm")
			close(true)
		elif event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			if not locked:
				UiSounds.cue("cancel")
				close(false)
		elif event.is_pressed():
			get_viewport().set_input_as_handled()
