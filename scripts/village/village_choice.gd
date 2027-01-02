## 마을 건물 창의 할 일 한 줄 (C-348): 할 일은 왼쪽 큰 글, 시간 · 값은 오른쪽 (길면 아랫줄), 못 하면 까닭이 아랫줄.
## 줄바꿈 높이를 글꼴로 바로 재서, 놓이기 전에도 창 높이가 맞음
class_name VillageChoice
extends Button

const PAD := Vector2(10, 5)
const GAP: float = 10.0
const MAIN_FONT: int = 15
const SUB_FONT: int = 13

var main_text: String = ""
var detail: String = ""  # 「+10분」 「금화 10」
var why: String = ""  # 못 하는 까닭


static func make(option: Dictionary, width: float) -> VillageChoice:
	var c := VillageChoice.new()
	c.name = "Act_" + String(option.id).replace(":", "_")
	c.disabled = not bool(option.enabled)
	c.focus_mode = Control.FOCUS_NONE
	MoonTheme.style_button(c)
	# 못 누르는 줄: 바탕은 가라앉히고 글은 또렷하게
	c.add_theme_stylebox_override("disabled", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 1, 6.0))
	c._split(String(option.label))
	if c.disabled and String(option.id) != "closed":
		c.why = String(option.reason)
	c._build(width)
	return c


## 끝의 괄호 (또는 「 — 」 뒤)를 떼어 오른쪽 글로: 「소문을 듣는다 (+10분)」 → 「소문을 듣는다」 · 「+10분」
func _split(label: String) -> void:
	var at: int = label.rfind(" (")
	if at > 0 and label.ends_with(")"):
		main_text = label.left(at)
		detail = label.substr(at + 2, label.length() - at - 3)
	elif label.contains(" — "):  # 「룬 돌 깎아 달란다 — 고블린이 웃고 있다」
		main_text = label.get_slice(" — ", 0)
		detail = label.substr(main_text.length() + 3)
	else:
		main_text = label


func _build(width: float) -> void:
	var inner: float = width - PAD.x * 2.0
	var font: Font = get_theme_default_font()
	var main_w: float = font.get_string_size(main_text, HORIZONTAL_ALIGNMENT_LEFT, -1, MAIN_FONT).x
	var detail_w: float = font.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, SUB_FONT).x
	var same_line: bool = detail != "" and main_w + GAP + detail_w <= inner
	var y: float = PAD.y
	var why_done: bool = false
	var main_h: float = _line(main_text, MAIN_FONT, MoonTheme.INK2 if disabled else MoonTheme.INK, Rect2(PAD.x, y, inner, 0))
	if same_line:
		_line(detail, SUB_FONT, MoonTheme.INK2, Rect2(PAD.x, y, inner, main_h), HORIZONTAL_ALIGNMENT_RIGHT)
	y += main_h
	if detail != "" and not same_line:
		var sub_h: float = _line(detail, SUB_FONT, MoonTheme.INK2, Rect2(PAD.x, y, inner, 0))
		if why != "" and detail_w + GAP + font.get_string_size(why, HORIZONTAL_ALIGNMENT_LEFT, -1, SUB_FONT).x <= inner:
			_line(why, SUB_FONT, MoonTheme.BLOOD_HI, Rect2(PAD.x, y, inner, sub_h), HORIZONTAL_ALIGNMENT_RIGHT)  # 짧으면 같은 줄 오른쪽
			why_done = true
		y += sub_h
	if why != "" and not why_done:
		y += _line(why, SUB_FONT, MoonTheme.BLOOD_HI, Rect2(PAD.x, y, inner, 0))
	custom_minimum_size = Vector2(width, ceilf(y + PAD.y))


func _line(text_: String, font_size: int, color: Color, box: Rect2, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> float:
	var l: Label = wrapped(text_, font_size, color, box.size.x)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = box.position
	l.size = Vector2(box.size.x, maxf(box.size.y, l.custom_minimum_size.y))
	add_child(l)
	return l.size.y


## 너비가 정해진 줄바꿈 글: 높이를 글꼴로 바로 잼 (놓이기 전엔 Label이 높이를 모름)
static func wrapped(text_: String, font_size: int, color: Color, width: float) -> Label:
	var l := Label.new()
	l.text = text_
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", 0)
	var flags: int = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	var high: float = l.get_theme_default_font().get_multiline_string_size(text_, HORIZONTAL_ALIGNMENT_LEFT, width, font_size, -1, flags).y
	l.custom_minimum_size = Vector2(width, ceilf(high))
	return l
