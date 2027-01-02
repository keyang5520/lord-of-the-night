class_name GameTheme
extends RefCounted
## 게임 전체가 같이 쓰는 글꼴과 기본 모양. 웹으로 치면 body에 거는 전역 CSS (글꼴 역할 · 최소 글자 크기 · 제목 클래스).
## 글꼴은 게임 전체에 하나 (낮 · 밤 · 전투 · 컷씬 · 제목). 바꾸려면 아래 FONT_FILE · FONT_NAMES만 고침.
##   보통 모양 = 문장 · 버튼 · 작은 글, 굵은 모양 = 제목 · 큰 숫자 (20부터). face(크기)가 골라 줌
## 화면 뿌리 (get_tree().root.theme)에 한 번 걸고, 창마다의 색은 CozyTheme (낮) · MoonTheme (밤)이 덮음.
## 제목은 label.theme_type_variation = &"TitleLabel" (24) · &"HeadLabel" (20), 또는 GameTheme.title(label, 크기).

## 자주 보는 화면의 가장 작은 글자
const MIN_SIZE: int = 13
const GOLD := Color("ffcf6b")
## 글꼴 파일을 넣으면 그것으로 (res://...). 비우면 엔진 기본 글꼴 (영문 · 숫자) 뒤에 컴퓨터의 한글 글꼴을 이어 붙임
const FONT_FILE: String = ""
## 한글 글꼴 이름: 앞의 것이 없으면 다음 것 (윈도우 · 맥 · 리눅스)
const FONT_NAMES: Array[String] = ["Malgun Gothic", "Apple SD Gothic Neo", "Noto Sans CJK KR", "Noto Sans KR"]
const BOLD_FROM: int = 20

static var _body: Font = null
static var _faces: Dictionary = {}
static var _theme: Theme = null


## 보통 모양. 이름을 정해 둠 (C-233): 안 정하면 Godot이 한글 · 🔒 ★ 🩸가 든 글마다 컴퓨터 글꼴을 다시 찾아 창이 끊김
static func body() -> Font:
	if _body == null:
		_body = load(FONT_FILE) as Font if FONT_FILE != "" else ThemeDB.fallback_font
		_body.fallbacks = _fallbacks(400)
		ThemeDB.fallback_font = _body
	return _body


## 크기에 맞는 모양 (제목 · 밤 지도 · 전투): 20부터 굵게. 한글 글꼴은 줄의 위아래가 비어 있어, 글자 크기의 1.18배 높이로 좁힘 (판이 안 커지게)
static func face(size: int) -> Font:
	if not _faces.has(size):  # 붙들고 있어야 함: 놓으면 글자 그림이 지워져 흰 네모로 나옴
		var thick: bool = size >= BOLD_FROM
		var up: int = roundi(size * 0.93)
		var f := FontVariation.new()
		f.base_font = body()
		f.variation_embolden = 0.6 if thick else 0.0
		f.spacing_top = up - roundi(body().get_ascent(size))
		f.spacing_bottom = roundi(size * 1.18) - up - roundi(body().get_descent(size))
		var korean: Array[Font] = []
		for g: Font in _fallbacks(700 if thick else 400):  # 뒤에 이은 글꼴도 같은 높이로 (안 그러면 한글이 든 줄만 높음)
			var v := FontVariation.new()
			v.base_font = g
			v.spacing_top = mini(up - roundi(g.get_ascent(size)), 0)
			v.spacing_bottom = mini(roundi(size * 1.18) - up - roundi(g.get_descent(size)), 0)
			korean.append(v)
		f.fallbacks = korean
		_faces[size] = f
	return _faces[size]


static func _fallbacks(weight: int) -> Array[Font]:
	var list: Array[Font] = []
	for names: Array in [FONT_NAMES, ["Segoe UI Emoji"], ["Segoe UI Symbol"]]:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(names)
		f.font_weight = weight if names == FONT_NAMES else 400
		list.append(f)
	return list


## 제목 글자로 (크기는 셋으로 맞춤: ~21 → 20 · ~29 → 24 · 그 위 → 36)
static func title(node: Control, size: int = 24) -> void:
	var px: int = 20 if size <= 21 else (24 if size <= 29 else 36)
	node.add_theme_font_override("font", face(px))
	node.add_theme_font_size_override("font_size", px)


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font = body()
	for row: Array in [[&"TitleLabel", 24], [&"HeadLabel", 20]]:
		_theme.set_type_variation(row[0], &"Label")
		_theme.set_font("font", row[0], face(row[1]))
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
		_grow.call_deferred(node.get_instance_id())


static func _grow(id: int) -> void:
	var node := instance_from_id(id) as Label  # 그새 지워졌으면 null
	if node == null or node.autowrap_mode == TextServer.AUTOWRAP_OFF or node.has_meta("grown"):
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
	return bool(GameSettings.now.get(key))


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
