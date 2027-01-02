class_name ChoiceCards
extends GridContainer
## 세바스 대화창의 무거운 물음에 쓰는 그림 카드 (2막: 공개 · ★4 · ★5 · 떠난 사람 · 새 동료의 갈래). 대화 상자 위에 나란히 섬.
## 단추 이름을 보고 그림을 고르고 (card_of), 글은 단추와 데이터에 적힌 것을 그대로 씀. 모르는 단추면 빈 표 → 대화창의 보통 단추.
## 한 번 누르면 바로 정함. 키보드는 ←→↑↓로 고른 뒤 Enter (고르기 전의 Enter는 아무 일 없음).

signal picked(choice: String)

const TEXT: int = 15
## 그림이 정해진 단추 → 초상 ("" = 등 그림)
const FACES: Dictionary = {"RevealTell": "resolve", "RevealDeny": "cough", "SorrySay": "down", "SorryLamp": ""}

var _nav: Array[Button] = []
var _at: int = -1


## 단추 하나 → {face, title, sub, notes: [글]}. 카드로 그릴 것이 아니면 {}
static func card_of(choice: Dictionary) -> Dictionary:
	var id: String = String(choice.name)
	var words: PackedStringArray = String(choice.text).split("\n")
	var notes: PackedStringArray = words[1].split(" · ", false) if words.size() > 1 else PackedStringArray()
	if FACES.has(id):
		return {"face": FACES[id], "title": words[0], "sub": "", "notes": notes}
	var run: RunState = GameStore.now.run if GameStore.now != null else null
	if run == null:
		return {}
	if id in ["BranchA", "BranchB"] and Act2Plan.branch_due(run) != "":
		var mate: Dictionary = Act2Plan.land(Act2Plan.branch_due(run)).mate
		var said: String = String(mate.branches["a" if id == "BranchA" else "b"].said)  # 끝의 (괄호)가 효과
		var cut: int = said.rfind("(")
		var effect := PackedStringArray([said.substr(cut + 1).trim_suffix(")")] if cut >= 0 else [])
		return {"face": _mate_face(String(mate.named)), "title": words[0].get_slice(" · ", 0), "sub": words[0].get_slice(" · ", 1) if words[0].contains(" · ") else "", "notes": effect}
	for prefix: String in ["Four_", "Five_"]:
		var h: Dictionary = run.hunter(id.trim_prefix(prefix)) if id.begins_with(prefix) else {}
		if not h.is_empty():
			return {"face": _mate_face(String(h.get("named", ""))), "title": words[0], "sub": "★".repeat(4 if prefix == "Four_" else 5), "notes": notes}
	return {}


static func _mate_face(named: String) -> String:
	return named if Portraits.paths().has(named) else named.trim_prefix("h_")


static func fits(choices: Array[Dictionary]) -> bool:
	return choices.any(func(c: Dictionary) -> bool: return not card_of(c).is_empty())


## wide = 쓸 수 있는 가로. rest = 대화창이 그린 나머지 단추 (그만 · 오늘은 안 간다): 키보드 차례에만 넣음
func setup(choices: Array[Dictionary], wide: float, bright: bool, rest: Array[Button]) -> void:
	name = "ChoiceCards"
	add_theme_constant_override("h_separation", 10)
	add_theme_constant_override("v_separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var list: Array[Dictionary] = choices.filter(func(c: Dictionary) -> bool: return not card_of(c).is_empty())
	columns = list.size() if list.size() <= 5 else ceili(list.size() / 2.0)
	var width: float = minf((wide - 10.0 * (columns - 1)) / columns, 290.0)
	for c: Dictionary in list:
		var card: Button = _card(c, width, list.size() > columns, bright)
		_nav.append(card)
		add_child(card)
	for b: Button in rest:
		b.toggle_mode = true
		_nav.append(b)


func _card(choice: Dictionary, width: float, short: bool, bright: bool) -> Button:
	var look: Dictionary = card_of(choice)
	var card: Button = DayKit.pick_card(false, func() -> void: picked.emit(String(choice.name)), String(choice.name))
	if not bright:
		MoonTheme.style_button(card, 8.0)
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	card.add_child(pad)
	var box := DayKit.column(4)
	pad.add_child(box)
	var face: String = String(look.face)
	var pic: TextureRect = DayKit.picture(Portraits.texture(face) if face != "" else FrontierCards.lamp_art("west"), 64.0 if short else 118.0)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(pic)
	var inner: float = width - 24.0
	box.add_child(_line(String(look.title), DayKit.HEAD, CozyTheme.INK if bright else MoonTheme.INK, inner))
	if String(look.sub) != "":
		box.add_child(_line(String(look.sub), TEXT, CozyTheme.WARN if bright else GameTheme.GOLD, inner))
	for note: String in look.notes:
		var bad: bool = (Act2Plan.CARD.losses as Array).any(func(w: String) -> bool: return note.contains(w))
		var tint: Color = (CozyTheme.BAD if bad else CozyTheme.GOOD) if bright else (MoonTheme.BLOOD_HI if bad else MoonTheme.DONE)
		box.add_child(_line(("" if String(look.sub) != "" else ("− " if bad else "＋ ")) + note, TEXT, tint, inner))
	DayKit.let_through(card)
	var fit := func() -> void: card.custom_minimum_size = Vector2(width, pad.get_combined_minimum_size().y)
	pad.minimum_size_changed.connect(fit)
	fit.call()
	return card


func _line(words: String, font_size: int, color: Color, width: float) -> Label:
	var label: Label = DayKit.text(words, font_size, color, width)
	label.add_theme_font_override("font", ThemeDB.fallback_font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


## 키를 썼으면 true (대화창이 부름)
func use_key(event: InputEvent) -> bool:
	var step: int = 0
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_down"):
		step = 1
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_up"):
		step = -1
	if step != 0:
		_at = posmod(_at + step, _nav.size()) if _at >= 0 else (0 if step > 0 else _nav.size() - 1)
		for i in _nav.size():
			_nav[i].set_pressed_no_signal(i == _at)
		return true
	if event.is_action_pressed("ui_accept") and _at >= 0:
		_nav[_at].pressed.emit()
		return true
	return false
