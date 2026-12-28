## 마을 놀이 화면의 바탕 (C-322): 지도 위를 어둡게 덮고 가운데 금테 창 하나. 놀이마다 _show_start()부터 이어 씀. 규칙은 VillagePlay
class_name PlayWindow
extends Control

signal done

const INK := Color("f4e7cf")
const INK_DIM := Color("b7a8b8")
const GOLD := Color("ffce7a")
## 놀이마다 [화면 스크립트, 끝낸 뒤 버튼]
const VIEWS: Dictionary = {"trail": "play_trail", "cups": "play_cups", "names": "play_names", "anvil": "play_anvil"}

var play: VillagePlay
var _box: VBoxContainer
var backdrop: ColorRect  # 창 뒤를 덮는 어둠 (부르는 쪽이 색을 바꿀 수 있음)


static func make(p_play: VillagePlay) -> PlayWindow:
	var view: PlayWindow = (load("res://scripts/village/%s.gd" % VIEWS[p_play.village.data.play]) as GDScript).new()
	view.setup(p_play)
	return view


func setup(p_play: VillagePlay) -> void:
	play = p_play


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.07, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	backdrop = dim
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "PlayPanel"
	panel.add_theme_stylebox_override("panel", paper())
	center.add_child(panel)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 14)
	panel.add_child(_box)
	_show_start()


## 밤 마을 창 바탕 (마을 놀이 · 처음 글이 같이 씀)
static func paper() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color("241a2b")
	s.border_color = Color("c98f4e")
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(18)
	return s


func _clear() -> void:
	for child in _box.get_children():
		_box.remove_child(child)
		child.queue_free()


func _text(text: String, font: int, color: Color = INK) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(620, 0)
	_box.add_child(l)
	return l


func _button(node_name: String, text: String, act: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(180, 38)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(act)
	_box.add_child(b)
	return b


func _show_start() -> void:
	pass


## 결과: 한 줄 · 얻은 것 · 닫기
func _show_result(title: String, close_text: String) -> void:
	_clear()
	var r: Dictionary = play.result
	_text(title, 20, GOLD)
	_text(String(r.line), 18)
	var parts: PackedStringArray = []
	var loot_text: String = play.village.night._loot_text(r.loot)
	if loot_text != "":
		parts.append(loot_text)
	if int(r.favor) > 0:
		parts.append("호감 +%d" % int(r.favor))
	_text("얻은 것: " + " · ".join(parts) if not parts.is_empty() else "얻은 것 없음", 14, INK_DIM)
	_button("PlayDone", close_text, func() -> void:
		done.emit()
		queue_free())
