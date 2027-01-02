class_name NightTodo
extends PanelContainer
## 밤 지도 오른쪽 위 「오늘 밤 갈 곳」 판 (screens.md 「밤 지도」): 카드 목록과 접힘 · 고른 길의 기억.
## 카드에 적을 글은 밤 지도 화면이 정하고, 여기는 묶어서 보여 주고 누른 것을 알리기만 함

## 카드를 누름 (자리가 있는 것만)
signal chosen(card: Dictionary)

enum Fold { AUTO, OPEN, CLOSED }

const WIDTH: float = 306.0
## 묶음 차례와 이름 [이름, 카드 kind들]
const GROUPS: Array[Array] = [["메인", ["main", "left"]], ["옆길 · 의뢰", ["rescue", "prep", "lane", "errand", "side"]], ["알아 둘 것", ["know"]]]
## kind → [왼쪽 띠 색, 그림 (NightMapArt.glyph)]
const LOOKS: Dictionary = {
	"main": [Color("ffd24a"), "crown"], "left": [Color("c9a24a"), "crown"], "rescue": [Color("e58aa0"), "people"], "prep": [Color("e8944a"), "hammer"],
	"lane": [Color("7fa8e0"), "treasure"], "errand": [Color("7fb36a"), "scroll"], "side": [Color("a58ad6"), "side"], "know": [Color("8d86a3"), "book"],
}
const TITLE_COLOR: Color = Color("f3e3b8")
const DIM: Color = Color("b3abc6")

## 직접 접거나 편 것 (다음 밤에도 그대로). AUTO = 밤 시작에 펴지고 첫 이동에서 접힘
static var fold: Fold = Fold.AUTO
## 고른 길: 자리와 그것을 고른 밤 (그 밤 지도의 인스턴스 번호. 싸움에서 돌아와도 이어지고 다음 밤엔 메인부터)
static var _picked: String = ""
static var _picked_night: int = 0
## 카드를 눌러 본 밤 (고르고 나면 목록은 접힘)
static var _seen_night: int = 0

var _list: VBoxContainer
var _scroll: ScrollContainer
## 판의 가장 큰 높이 (px). 넘치면 안에서 굴림
var _tallest: float = 400.0


## 지금 펴져 있어야 하나. still = 아직 한 칸도 안 움직임
static func wants_open(night: NightMapLogic, still: bool) -> bool:
	return still and _seen_night != night.get_instance_id() if fold == Fold.AUTO else fold == Fold.OPEN


static func picked(night: NightMapLogic) -> String:
	return _picked if _picked_night == night.get_instance_id() else ""


static func pick(night: NightMapLogic, at: String) -> void:
	_picked = at
	_picked_night = night.get_instance_id()


static func see(night: NightMapLogic) -> void:
	_seen_night = night.get_instance_id()


func _init() -> void:
	name = "QuestPanel"
	visible = false
	var style: StyleBoxFlat = MoonTheme.window(0.94, 8)
	style.content_margin_left = 10
	style.content_margin_right = 10
	style.shadow_size = 0
	add_theme_stylebox_override("panel", style)
	_scroll = ScrollContainer.new()
	_scroll.name = "QuestScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.name = "NightQuests"
	_list.custom_minimum_size = Vector2(WIDTH, 0)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	_list.minimum_size_changed.connect(_fit)
	_scroll.add_child(_list)


func set_tallest(height: float) -> void:
	_tallest = height
	_fit()


func _fit() -> void:
	fit_scroll(_scroll, _list, _tallest)


## 내용이 높이를 넘을 때만 굴리는 칸으로 (넘지 않으면 내용만큼)
static func fit_scroll(scroll: ScrollContainer, inside: Control, tallest: float) -> void:
	var over: bool = inside.get_combined_minimum_size().y > tallest
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO if over else ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = tallest if over else 0.0


## cards: [{index, kind, title, lines: [[노드 이름, 글, 색]…], at, on (지금 길), tip}]
func show_cards(cards: Array[Dictionary]) -> void:
	for c: Node in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_list.add_child(_line("GuideHead", "오늘 밤 갈 곳 — 누르면 길이 이어집니다", NightMapArt.GUIDE))
	for group: Array in GROUPS:
		var mine: Array[Dictionary] = cards.filter(func(card: Dictionary) -> bool: return (group[1] as Array).has(String(card.kind)))
		if mine.is_empty():
			continue
		_list.add_child(_line("QuestGroup", String(group[0]), DIM))
		for card: Dictionary in mine:
			_list.add_child(_card(card))


func _card(card: Dictionary) -> PanelContainer:
	var look: Array = LOOKS[String(card.kind)]
	var on: bool = bool(card.on)
	var box := PanelContainer.new()
	box.name = "QuestCard%d" % int(card.index)
	var style: StyleBoxFlat = MoonTheme.box(Color(NightMapArt.GUIDE, 0.14) if on else Color(1, 1, 1, 0.05), NightMapArt.GUIDE if on else Color(look[0], 0.9), 1 if on else 0, 5.0)
	style.border_width_left = 4
	style.content_margin_left = 10.0
	box.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	icon.texture = NightMapArt.glyph(String(look[1]))
	icon.custom_minimum_size = Vector2(20, 20)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 1)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(_line("QuestTitle", String(card.title), TITLE_COLOR))
	for line: Array in card.lines:
		words.add_child(_line(String(line[0]), String(line[1]), line[2]))
	row.add_child(words)
	box.add_child(row)
	var b := Button.new()  # 카드 전체가 단추
	b.name = "QuestRow%d" % int(card.index)
	b.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, MoonTheme.box(Color(1, 1, 1, 0.1 if state == "hover" else 0.0), Color(0, 0, 0, 0), 0, 0.0))
	if String(card.at) == "":
		b.disabled = true
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	else:
		b.tooltip_text = String(card.tip)
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.pressed.connect(func() -> void: chosen.emit(card))
	box.add_child(b)
	return box


func _line(node_name: String, text: String, color: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	NightMapArt.set_font(l, 15)
	l.add_theme_color_override("font_color", color)
	return l
