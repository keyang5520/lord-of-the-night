class_name MoonTheme
extends RefCounted
## 영지 UI 「달밤의 성채」 (C-180, 시안 art/source/ui_mockups/src/ui.css): 색과 상자 모양을 한곳에.
## 웹으로 치면 CSS 변수 묶음 (--parch · --gold …) + 자주 쓰는 클래스 (.win · .btn).

## 바탕: 짙은 자두색 · 그보다 어두운 안쪽 · 칸막이 줄
const PARCH := Color("1e1729")
const PARCH2 := Color("16111f")
const LINE := Color("3d3254")
## 글: 밝은 · 흐린 · 더 흐린
const INK := Color("ece6f5")
const INK2 := Color("b9aecb")
const INK3 := Color("8a7fa0")
## 테두리 · 강조: 달빛 은색 · 밝은 은색
const SILVER := Color("c9d3e6")
const SILVER_HI := Color("e9eef8")
## 피 빨강 (◆ 머리표 · 모자람 · 새로)
const BLOOD := Color("e0566a")
const BLOOD_HI := Color("ff7085")
## 끝난 것 (청록) · 진행 중 (보라)
const DONE := Color("5fb59a")
const DONE_BG := Color("1d3530")
const DOING := Color("9b7be0")
## 버튼 바탕 · 고른 버튼 바탕 · 버튼 아래 그림자 줄
const BUTTON := Color("241c30")
const BUTTON_ON := Color("3b2f5c")
const BUTTON_EDGE := Color("2c2340")
## 머리 띠 (창 맨 위): 핏빛 → 자두
const HEAD := Color("3a1020")


## 창 상자: 바탕 · 은색 테두리 2 · 각진 모서리 · 아래 그림자
static func window(alpha: float = 0.96, margin: float = 10.0) -> StyleBoxFlat:
	var s := box(Color(PARCH, alpha), SILVER, 2, margin)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s


## 지도 위에 떠 있는 작은 판 (자원 바 · 할 일 · 선택 창): 테두리 얇게
static func float_panel(alpha: float = 0.9, margin: float = 8.0) -> StyleBoxFlat:
	return box(Color(PARCH, alpha), Color(SILVER, 0.55), 1, margin)


## 상자 하나 (모서리 0 = 각짐)
static func box(bg: Color, border: Color, width: int, margin: float, radius: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


## 버튼 모양: 보통 · 올림 · 눌림(고름) · 못 누름. 고른 것 = 보라 바탕 + 은색 테두리
static func style_button(button: Button, margin: float = 6.0) -> void:
	button.add_theme_stylebox_override("normal", box(BUTTON, BUTTON_EDGE, 2, margin))
	button.add_theme_stylebox_override("hover", box(BUTTON.lightened(0.08), Color(SILVER, 0.7), 2, margin))
	button.add_theme_stylebox_override("pressed", box(BUTTON_ON, SILVER, 2, margin))
	button.add_theme_stylebox_override("hover_pressed", box(BUTTON_ON.lightened(0.06), SILVER_HI, 2, margin))
	button.add_theme_stylebox_override("disabled", box(Color(BUTTON, 0.6), Color(BUTTON_EDGE, 0.6), 2, margin))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", SILVER_HI)
	button.add_theme_color_override("font_pressed_color", SILVER_HI)
	button.add_theme_color_override("font_hover_pressed_color", SILVER_HI)
	button.add_theme_color_override("font_disabled_color", Color(INK3, 0.7))


## 묶음 머리 글 「◆ 살림」
static func head_label(text: String, size: int = 12) -> Label:
	var l := Label.new()
	l.text = "◆ " + text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", INK2)
	return l


static var _tip: Theme = null


## 밤 화면의 단추 하나에 거는 도움말 모양 (어두운 받침 + 은테). 단추 자체의 모양은 안 바꿈
static func tip_theme() -> Theme:
	if _tip == null:
		_tip = Theme.new()
		_tip.set_stylebox("panel", "TooltipPanel", box(Color(PARCH, 0.97), SILVER, 2, 8.0))
		_tip.set_color("font_color", "TooltipLabel", INK)
		_tip.set_font_size("font_size", "TooltipLabel", 15)
	return _tip


static var _theme: Theme = null


## 밤의 대화 상자: 낮의 종이 상자 (CozyTheme.window)와 같은 도트 모양, 색만 자두 · 달빛 은색. 모든 밤 대사 · 알림이 이것 하나
static func talk(margin: float = 16.0) -> StyleBoxTexture:
	return CozyTheme.patch(Color(0.02, 0.01, 0.03) if GameTheme.contrast() else PARCH, SILVER, Color("4a3e66"), 4, true, margin)


## 어두운 창 하나에 통째로 거는 기본 모양 (CozyTheme.theme()의 밤 짝): 글 · 버튼 · 툴팁
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("normal", "Button", box(BUTTON, BUTTON_EDGE, 2, 7.0))
	t.set_stylebox("hover", "Button", box(BUTTON.lightened(0.08), Color(SILVER, 0.7), 2, 7.0))
	t.set_stylebox("pressed", "Button", box(BUTTON_ON, SILVER, 2, 7.0))
	t.set_stylebox("disabled", "Button", box(Color(BUTTON, 0.6), Color(BUTTON_EDGE, 0.6), 2, 7.0))
	t.set_stylebox("focus", "Button", box(Color(BUTTON_ON, 0.0), SILVER, 2, 7.0))
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", SILVER_HI)
	t.set_color("font_focus_color", "Button", SILVER_HI)
	t.set_color("font_disabled_color", "Button", Color(INK3, 0.8))
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:  # 체크 칸: 밝은 네모 (바탕 상자 없이)
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	for icon: String in ["unchecked", "checked", "unchecked_disabled", "checked_disabled"]:
		t.set_icon(icon, "CheckBox", CozyTheme.theme().get_icon(icon, "CheckBox"))
	_theme = t
	return t
