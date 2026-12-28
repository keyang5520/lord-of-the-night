class_name JoinCard
extends Control
## 전투 결과 창의 「동료 합류」 (가장 큰 순간): 왼쪽에 큰 초상이 등불 빛살 속에서 걸어 나오고, 오른쪽에 이름 · 한마디. 규칙 없음, 보이기만.

const TALL: float = 240.0
const IN_SECONDS: float = 0.4

var _who: String
var _name: String
var _job: String
var _quote: String
var _t: float = 0.0


## named = h_bram … · job = 직업 이름 · quote = 한마디 (없으면 빈 글)
func _init(named: String, display: String, job: String, quote: String) -> void:
	name = "JoinCard"
	_who = named
	_name = display
	_job = job
	_quote = quote
	custom_minimum_size = Vector2(600, TALL)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	theme = NightMapArt.theme()
	var words := VBoxContainer.new()
	words.position = Vector2(272, 34)
	words.custom_minimum_size = Vector2(312, 0)
	words.add_theme_constant_override("separation", 8)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(words)
	var top: Label = _line(words, "새 동료", MoonTheme.BLOOD_HI)
	GameTheme.title(top, 20)
	var big: Label = _line(words, _name, GameTheme.GOLD)
	GameTheme.title(big, 36)
	big.name = "JoinName"
	_line(words, _job, MoonTheme.INK2).add_theme_font_size_override("font_size", 15)
	if _quote != "":
		var said: Label = _line(words, "「%s」" % _quote, MoonTheme.INK)
		said.add_theme_font_size_override("font_size", 15)


func _line(box: Container, text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("171321"))
	var mid := Vector2(132, TALL * 0.5)
	var on: float = clampf(_t / IN_SECONDS, 0.0, 1.0)
	for i in 12:  # 등불 빛살
		var a: float = i / 12.0 * TAU + _t * 0.12
		var far: float = 320.0 * on
		draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a - 0.11) * far, mid + Vector2.from_angle(a + 0.11) * far]), Color(StoryArt.EMBER, 0.13))
	StoryArt.glow(self, mid, 190.0 * on, StoryArt.EMBER, 0.75)
	var tex: Texture2D = Portraits.texture(Portraits.face_of(_who)) if Portraits.paths().has(_who) else null
	if tex != null:
		var wide: float = TALL * tex.get_width() / tex.get_height()
		var step: float = ease(on, 0.3)
		draw_texture_rect(tex, Rect2(Vector2(20.0 - (1.0 - step) * 90.0, 6.0).round(), Vector2(wide, TALL)), false, Color(1, 1, 1, on))
	draw_rect(Rect2(Vector2.ZERO, size), GameTheme.GOLD, false, 2.0)
	if _t < 0.35:  # 불이 켜지는 순간
		draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.86, 0.8, 0.6 * (1.0 - _t / 0.35)))
