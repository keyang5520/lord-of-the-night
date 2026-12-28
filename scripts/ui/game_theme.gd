class_name GameTheme
extends RefCounted
## 게임 전체가 같이 쓰는 글꼴과 기본 모양. 웹으로 치면 body에 거는 전역 CSS (글꼴 역할 · 최소 글자 크기 · 제목 클래스).
## 글꼴 역할 둘:
##   도트 글꼴 (갈무리) = 제목 · 이름표 · 큰 숫자 · 짧은 표시. 도트라서 정해진 크기에서만 또렷함 (pixel()이 크기에 맞는 파일을 고름)
##   본문 글꼴 (맑은 고딕, 엔진 기본 뒤에 이어 붙임) = 문장 · 설명 · 버튼
## 화면 뿌리 (get_tree().root.theme)에 한 번 걸고, 창마다의 색은 CozyTheme (낮) · MoonTheme (밤)이 덮음.
## 제목은 label.theme_type_variation = &"TitleLabel" (24) · &"HeadLabel" (20), 또는 GameTheme.title(label, 크기).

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


## 게임이 켜질 때 한 번 (GameState)
static func apply(tree: SceneTree) -> void:
	tree.root.theme = theme()
