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
## danger (되돌릴 수 없는 「예」: 분홍) · locked (버튼으로만 닫힘: Esc · 창 밖 클릭은 아무 일 없음)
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
	var title := Label.new()
	title.name = "ConfirmQuestion"
	title.text = question
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 18)
	box.add_child(title)
	for note in notes:
		if String(note) == "":
			continue
		var line := Label.new()
		line.text = String(note)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 13)
		line.add_theme_color_override("font_color", CozyTheme.INK2 if _bright else Color(0.78, 0.75, 0.85))
		box.add_child(line)
	for extra: Control in opts.get("extra", []):
		box.add_child(extra)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 24)
	box.add_child(buttons)
	if not opts.get("no_only", false):
		yes_button = _button(String(opts.get("yes_text", "예")), String(opts.get("yes_name", "ConfirmYes")))
		if _bright:
			CozyTheme.style_button(yes_button, CozyTheme.PINK if opts.get("danger", false) else CozyTheme.MINT)
			if opts.get("danger", false):
				yes_button.add_theme_color_override("font_color", CozyTheme.ROSE)
		UiSounds.tag(yes_button, "confirm")
		yes_button.pressed.connect(func() -> void: close(true))
		buttons.add_child(yes_button)
	no_button = _button(String(opts.get("no_text", "아니오")), String(opts.get("no_name", "ConfirmNo")))
	UiSounds.tag(no_button, "confirm" if opts.get("no_only", false) and not no_button.text.begins_with("닫기") else "cancel")  # 버튼이 하나면 「확인」
	no_button.pressed.connect(func() -> void: close(false))
	buttons.add_child(no_button)
	for after: Control in opts.get("after", []):
		box.add_child(after)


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
