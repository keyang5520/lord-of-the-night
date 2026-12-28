class_name GameTheme
extends RefCounted
## 게임 전체가 같이 쓰는 글꼴과 기본 모양. 웹으로 치면 body에 거는 전역 CSS (글꼴 역할 · 최소 글자 크기 · 제목 클래스).
## 글꼴 역할 둘:
##   도트 글꼴 (갈무리) = 제목 · 이름표 · 큰 숫자 · 짧은 표시. 도트라서 정해진 크기에서만 또렷함 (pixel()이 크기에 맞는 파일을 고름)
##   본문 글꼴 (맑은 고딕, 엔진 기본 뒤에 이어 붙임) = 문장 · 설명 · 버튼
## 화면 뿌리 (get_tree().root.theme)에 한 번 걸고, 창마다의 색은 CozyTheme (낮) · MoonTheme (밤)이 덮음.
## 제목은 label.theme_type_variation = &"TitleLabel" (24) · &"HeadLabel" (20), 또는 GameTheme.title(label, 크기).

## 자주 보는 화면의 가장 작은 글자
## 자주 보는 화면의 가장 작은 글자
const MIN_SIZE: int = 13
const GOLD := Color("ffcf6b")
const BOLD: String = "res://assets/fonts/Galmuri11-Bold.ttf"
const THIN: String = "res://assets/fonts/Galmuri9.ttf"
const TALL: String = "res://assets/fonts/Galmuri14.ttf"

static var _fonts: Dictionary = {}
static var _theme: Theme = null


## 도트 글꼴: 12의 배수 = 갈무리11 굵게 · 10의 배수 = 갈무리9 · 그 밖 (15 · 30) = 갈무리14. 붙들고 있어야 글자 그림이 안 지워짐
static func pixel(size: int) -> Font:
	var path: String = BOLD if size % 12 == 0 else (THIN if size % 10 == 0 else TALL)
	if not _fonts.has(path):
		_fonts[path] = load(path) if ResourceLoader.exists(path) else ThemeDB.fallback_font
	return _fonts[path]


## 제목 글자로 (크기는 또렷한 값으로 맞춤: ~21 → 20 · ~29 → 24 · 그 위 → 36)
static func title(node: Control, size: int = 24) -> void:
	var px: int = 20 if size <= 21 else (24 if size <= 29 else 36)
	node.add_theme_font_override("font", pixel(px))
	node.add_theme_font_size_override("font_size", px)


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	for row: Array in [[&"TitleLabel", 24], [&"HeadLabel", 20]]:
		_theme.set_type_variation(row[0], &"Label")
		_theme.set_font("font", row[0], pixel(row[1]))
		_theme.set_font_size("font_size", row[0], row[1])
	_theme.set_font_size("font_size", "TooltipLabel", 14)
	return _theme


## 설정이 바뀐 뒤: 모든 화면에 걸리는 도움말 글자 크기
static func refresh() -> void:
	theme().set_font_size("font_size", "TooltipLabel", read_size(14))


## 게임이 켜질 때 한 번 (GameState)
static func apply(tree: SceneTree) -> void:
	tree.root.theme = theme()
	tree.node_added.connect(_on_node)


## 「글자 크게」: 창 안의 줄 바꿈이 되는 글 (설명 · 문장)도 3 크게. 자리가 정해진 짧은 글 · 버튼은 그대로 (넘침 방지)
static func _on_node(node: Node) -> void:
	if node is Label and _setting("big_text"):
		_grow.call_deferred(node)


static func _grow(node: Label) -> void:
	if not is_instance_valid(node) or node.autowrap_mode == TextServer.AUTOWRAP_OFF or node.has_meta("grown"):
		return
	var px: int = node.get_theme_font_size("font_size")
	if px >= 13 and px <= 18:
		node.set_meta("grown", true)
		node.add_theme_font_size_override("font_size", px + 3)


## 대사 · 도움말처럼 읽는 글의 크기: 설정 「글자 크게」면 4 더 큼
static func read_size(px: int) -> int:
	return px + 4 if _setting("big_text") else px


## 설정 「또렷한 글자」 (고대비): 읽는 글은 흰색, 바탕은 거의 검정
static func contrast() -> bool:
	return _setting("high_contrast")


static func _setting(key: String) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var gs: GameStore = GameStore.now
	return gs != null and bool(gs.get(key))


## 장면의 「건너뛰기」 버튼: 어디서나 오른쪽 위 같은 자리 · 같은 모양
static func skip_button(node_name: String, on_press: Callable, key: String = " (Esc)") -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = "건너뛰기" + key
	b.focus_mode = Control.FOCUS_NONE
	MoonTheme.style_button(b, 8.0)
	b.add_theme_font_size_override("font_size", 14)
	b.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	b.offset_left = -16.0
	b.offset_right = -16.0
	b.offset_top = 12.0
	b.offset_bottom = 12.0
	b.pressed.connect(on_press)
	return b
