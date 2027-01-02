class_name LandChoice
extends Control
## 2막 결판 뒤 「점령 / 동맹」을 고르는 큰 화면 (밤 지도 위): 위에 무릎 꿇은 주인, 아래에 카드 둘. 같은 줄에 같은 것을 적어 나란히 견줌.
## 규칙은 모름: 고를 것과 까닭은 Act2Plan.after_options, 수는 land().goods · MARCH, 글은 act2_plan.json의 CARD.choose.
## 카드를 누르면 고른 것이 되고 (←→도 됨), 아래 단추 · Enter · 같은 카드를 한 번 더 누르면 정함. 되돌릴 수 없어서 두 번에 나눔.

signal picked(id: String)

const CARD_WIDTH: float = 496.0
const PICTURE := Vector2(476, 128)
const CAPTION: float = 76.0
const TEXT: int = 15

var _realm: String = ""
var _options: Array[Dictionary] = []
var _cards: Array[Button] = []
var _at: int = -1
var _go: Button
var _done: bool = false


func setup(realm: String, options: Array[Dictionary]) -> void:
	_realm = realm
	_options = options
	name = "LandChoice"


func _ready() -> void:
	theme = MoonTheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.06, 0.82)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var page := DayKit.column(10)
	center.add_child(page)
	page.add_child(_head())
	var pair := DayKit.row(16)
	pair.name = "LandCards"
	page.add_child(pair)
	for i in _options.size():
		var card: Button = _card(i)
		_cards.append(card)
		pair.add_child(card)
	page.add_child(_foot())


func _word(key: String) -> String:
	return String(Act2Plan.CARD.choose[key]).format(Act2Plan.land(_realm))


## 주인의 얼굴 · 물음
func _head() -> Control:
	var line := DayKit.row(14)
	var face := PanelContainer.new()
	face.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.SILVER, 2, 2))
	face.add_child(DayKit.picture(_lord_face(), 76.0))
	line.add_child(face)
	var words := DayKit.column(4)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(words)
	var title := Label.new()
	title.name = "LandChoiceTitle"
	title.text = _word("title")
	GameTheme.title(title, 30)
	title.add_theme_color_override("font_color", MoonTheme.SILVER_HI)
	words.add_child(title)
	words.add_child(_text(_word("said"), 16, MoonTheme.INK2))
	return line


func _foot() -> Control:
	var line := DayKit.row(16)
	var note: Label = _text(_word("once"), TEXT, MoonTheme.INK2)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(note)
	_go = Button.new()
	_go.name = "LandGo"
	_go.focus_mode = Control.FOCUS_NONE
	_go.disabled = true
	_go.text = _word("ask")
	_go.custom_minimum_size = Vector2(260, 44)
	_go.add_theme_font_override("font", ThemeDB.fallback_font)
	_go.add_theme_font_size_override("font_size", 18)
	MoonTheme.style_button(_go)
	_go.pressed.connect(_decide)
	line.add_child(_go)
	return line


## 카드 하나: 그림 → 이름 → 한 줄로 무엇인지 → 같은 차례의 줄들
func _card(i: int) -> Button:
	var option: Dictionary = _options[i]
	var how: String = _how(i)
	var on: bool = bool(option.enabled)
	var tint: Color = _tint(how)
	var card := Button.new()
	card.name = "Pin_" + String(option.id).replace(":", "_")
	card.toggle_mode = true
	card.focus_mode = Control.FOCUS_NONE
	card.disabled = not on
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
	card.add_theme_stylebox_override("normal", MoonTheme.box(MoonTheme.PARCH, MoonTheme.LINE, 2, 0))
	card.add_theme_stylebox_override("hover", MoonTheme.box(MoonTheme.PARCH.lightened(0.05), Color(tint, 0.7), 2, 0))
	for state: String in ["pressed", "hover_pressed"]:
		card.add_theme_stylebox_override(state, MoonTheme.box(MoonTheme.BUTTON_ON, tint, 4, 0))
	card.add_theme_stylebox_override("disabled", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 2, 0))
	card.pressed.connect(_press.bind(i))
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	card.add_child(pad)
	var box := DayKit.column(6)
	pad.add_child(box)
	box.add_child(_picture(how, on))
	var label: String = String(option.label)
	var title := Label.new()
	title.text = label.get_slice(" — ", 0)
	GameTheme.title(title, 22)
	title.add_theme_color_override("font_color", tint)
	box.add_child(title)
	if on:
		var lead: Label = _text(label.get_slice(" — ", 1) if label.contains(" — ") else "", TEXT, MoonTheme.INK, PICTURE.x)
		lead.custom_minimum_size.y = 46.0
		box.add_child(lead)
	else:  # 못 고르는 까닭이 그 자리에
		var why: Label = _text(String(option.reason), 16, MoonTheme.BLOOD_HI, PICTURE.x)
		why.name = "Why"
		why.custom_minimum_size.y = 46.0
		box.add_child(why)
	_rows(box, how)
	DayKit.let_through(card)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not on:
		pad.modulate = Color(1, 1, 1, 0.75)
	var fit := func() -> void: card.custom_minimum_size = Vector2(CARD_WIDTH, pad.get_combined_minimum_size().y)
	pad.minimum_size_changed.connect(fit)
	fit.call()
	return card


func _how(i: int) -> String:
	return String(_options[i].id).get_slice(":", 1)


func _tint(how: String) -> Color:
	return MoonTheme.BLOOD_HI if how == Act2Plan.OCCUPY else GameTheme.GOLD


## 나란히 견주는 줄: 새벽마다 · 막는 힘 · 대신
func _rows(box: VBoxContainer, how: String) -> void:
	var words: Dictionary = Act2Plan.CARD.choose
	var goods: Dictionary = Act2Plan.land(_realm).goods
	var mine: Dictionary = words[how]
	var nums: Dictionary = {"occupy_power": int(Act2Plan.MARCH.occupy_power), "ally_power": int(Act2Plan.MARCH.ally_power), "asks": (Act2Plan.land(_realm).asks as Array).size()}
	var wealth := DayKit.column(0)
	wealth.add_child(_goods(goods[how], String(mine.goods)))
	if how == Act2Plan.OCCUPY:
		wealth.add_child(_goods(goods[Act2Plan.ALLY], String(mine.goods_bare), true))
	_row(box, String(words.dawn), wealth, MoonTheme.DONE)
	var wide: float = PICTURE.x - CAPTION - 8.0
	if _realm != Act2Plan.LATE:  # 북쪽에는 은빛 행렬이 안 옴
		_row(box, String(words.power), _text(String(mine.power).format(nums), TEXT, MoonTheme.INK, wide), MoonTheme.DONE)
	_row(box, String(words.cost), _text(String(mine.cost).format(nums), TEXT, MoonTheme.INK, wide), MoonTheme.BLOOD_HI)


func _row(box: VBoxContainer, caption: String, inside: Control, tint: Color) -> void:
	var rule := ColorRect.new()
	rule.color = MoonTheme.LINE
	rule.custom_minimum_size.y = 1.0
	box.add_child(rule)
	var line := DayKit.row(8)
	line.custom_minimum_size.y = 46.0
	line.add_child(_text(caption, TEXT, tint, CAPTION))
	inside.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(inside)
	box.add_child(line)


func _goods(goods: Dictionary, note: String, faint: bool = false) -> HBoxContainer:
	var line := DayKit.row(3)
	for key: String in goods:
		line.add_child(DayKit.picture(FrontierCards.good_art(key), 20.0))
		var n: Label = _text(str(int(goods[key])), TEXT if faint else 17, MoonTheme.INK2 if faint else MoonTheme.SILVER_HI)
		n.custom_minimum_size.x = 26.0
		line.add_child(n)
	line.add_child(_text(note, 13, MoonTheme.INK2))
	return line


## 그림: 그 땅의 밤에 등과 두 사람. 점령 = 붉은 등 앞에 주인이 낮게 · 동맹 = 금빛 매듭의 등을 사이에 두고 나란히
func _picture(how: String, lit: bool) -> Control:
	var art := Control.new()
	art.custom_minimum_size = PICTURE
	art.clip_contents = true
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var low: bool = how == Act2Plan.OCCUPY
	var lord: Texture2D = _lord_face()
	var mine: Texture2D = Portraits.texture("fang" if low else "laugh")
	var lamp: Texture2D = FrontierCards.lamp_art(_realm, 2 if low else 3)
	art.draw.connect(func() -> void:
		PinPicture.backdrop(art, _realm, PICTURE)
		var glow: Color = Color(MoonTheme.BLOOD, 0.15) if low else Color(GameTheme.GOLD, 0.12)
		for r: float in [130.0, 90.0, 54.0]:
			art.draw_circle(Vector2(PICTURE.x / 2.0, 66), r, glow)
		if mine != null:
			art.draw_texture_rect(mine, Rect2(20, 0, 150, 150), false)
		if lord != null:
			art.draw_texture_rect(lord, Rect2(PICTURE.x - 170, 40 if low else 0, 150, 150), false, Color(0.55, 0.5, 0.64) if low else Color.WHITE)
		var px: Vector2 = FrontierCards.LAMP_CELL * 3.0
		art.draw_texture_rect(lamp, Rect2(((PICTURE - px) / 2.0).round(), px), false)
		if not lit:
			art.draw_rect(Rect2(Vector2.ZERO, PICTURE), Color(0.06, 0.05, 0.1, 0.55))
		art.draw_rect(Rect2(Vector2.ZERO, PICTURE), MoonTheme.LINE, false, 2.0))
	return art


func _lord_face() -> Texture2D:
	return Portraits.texture(String(Act2Plan.CARD.choose.faces[_realm]))


func _text(words: String, font_size: int, color: Color, width: float = 0.0) -> Label:
	var label: Label = DayKit.text(words, font_size, color, width)
	label.add_theme_font_override("font", ThemeDB.fallback_font)
	return label


func _press(i: int) -> void:
	if i == _at:
		_cards[i].set_pressed_no_signal(true)
		_decide()
	else:
		_choose(i)


func _choose(i: int) -> void:
	_at = i
	for n in _cards.size():
		_cards[n].set_pressed_no_signal(n == i)
	var tint: Color = _tint(_how(i))
	_go.disabled = false
	_go.text = String(_options[i].label).get_slice(" — ", 0)
	for key: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_go.add_theme_color_override(key, tint)
	_go.add_theme_stylebox_override("normal", MoonTheme.box(MoonTheme.BUTTON_ON, tint, 2, 6))


func _decide() -> void:
	if _done or _at < 0:
		return
	_done = true
	picked.emit(String(_options[_at].id))


func _unhandled_input(event: InputEvent) -> void:
	if _done or event.is_echo() or ConfirmBox.is_open() or not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		var step: int = 1 if event.is_action_pressed("ui_right") else -1
		var to: int = _at if _at >= 0 else (-1 if step > 0 else 0)
		for n in _options.size():
			to = posmod(to + step, _options.size())
			if bool(_options[to].enabled):
				_choose(to)
				return
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_decide()
