class_name DayKit
extends RefCounted
## 낮 창들이 같이 쓰는 부품 (screens.md 「낮 창의 공통 모양」): 간판 머리 · 탭 · 카드 · 그림 칸 · 숫자 칸 · 재료 칸 · 막대 · 딱지 · 단추 셋 · 빈 자리.
## 낮에 뜨는 창은 글 줄을 손으로 만들지 않고 여기 것을 씀 → 어느 창이든 같은 것은 같은 모양 · 같은 자리.
## 웹으로 치면 디자인 시스템의 컴포넌트 모음 (Header · Tabs · Card · Stat · Badge · Button).

## 글 크기는 이 넷만: 창 이름 · 묶음 제목과 카드 이름 · 본문 · 덧붙임. 이보다 작은 글은 쓰지 않음
const TITLE: int = 22
const HEAD: int = 17
const BODY: int = 15
const NOTE: int = 13
## 간격: 창 안쪽 · 묶음 사이 · 카드 사이 · 카드 안
const PAD: float = 12.0
const GAP: int = 8
const TIGHT: int = 4


# ── 창 ────────────────────────────────────────────────

## 창 머리 (모든 낮 창이 같은 높이 46): [그림] 이름 · 한 줄 설명 … 오른쪽 것 · ✕. 창의 성격은 바탕색 하나로만 가름
static func header(title: String, icon: Texture2D, tint: Color, close_name: String = "", on_close: Callable = Callable(), note: String = "") -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "Header"
	panel.custom_minimum_size.y = 46.0
	panel.add_theme_stylebox_override("panel", CozyTheme.head_band(6.0) if tint == CozyTheme.PAPER2 else CozyTheme.tile(tint, CozyTheme.edge(tint), 6.0))
	var line := row(GAP)
	line.name = "HeaderRow"
	panel.add_child(line)
	if icon != null:
		line.add_child(picture(icon, 32.0))
	var name_label := text(title, TITLE)
	name_label.name = "Title"
	line.add_child(name_label)
	var said := text(note, NOTE, CozyTheme.INK2)
	said.name = "Note"
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.clip_text = true
	line.add_child(said)
	if on_close.is_valid():
		var shut := button("✕", "plain", on_close, close_name)
		shut.custom_minimum_size = Vector2(34, 34)
		shut.tooltip_text = "닫기 (Esc)"
		line.add_child(shut)
	return panel


## 탭 줄. tabs = [{id, name, icon (없어도 됨), badge (없어도 됨), node (단추 이름), off (못 누르는 까닭)}]. 고른 탭은 노란 바탕
static func tabs(list: Array, current: String, on_pick: Callable) -> HBoxContainer:
	var line := row(TIGHT)
	line.name = "Tabs"
	for tab: Dictionary in list:
		var badge_text: String = String(tab.get("badge", ""))
		var b := button(String(tab.name) + (" " + badge_text if badge_text != "" else ""), "tab", on_pick.bind(String(tab.id)), String(tab.get("node", "")))
		b.toggle_mode = true
		b.set_pressed_no_signal(String(tab.id) == current)
		b.icon = tab.get("icon") as Texture2D
		b.custom_minimum_size = Vector2(96, 36)
		b.disabled = String(tab.get("off", "")) != ""
		b.tooltip_text = String(tab.get("off", ""))
		line.add_child(b)
	return line


# ── 카드와 묶음 ───────────────────────────────────────

## 카드 바탕: 안에 넣을 상자 (세로)를 돌려줌. 카드 자체는 .get_parent()
static func card(tint: Color = CozyTheme.PAPER, margin: float = 10.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(tint, CozyTheme.HONEY if tint == CozyTheme.PAPER else CozyTheme.edge(tint), margin))
	var box := column(TIGHT)
	panel.add_child(box)
	return box


## 눌러서 고르는 카드 (단추). 고르면 노란 바탕 + 진한 테두리. 안에 넣은 것은 마우스를 막지 않아야 함 (let_through)
static func pick_card(selected: bool, on_press: Callable, node_name: String = "", tint: Color = CozyTheme.PAPER) -> Button:
	var b := Button.new()
	if node_name != "":
		b.name = node_name
	b.toggle_mode = true
	b.set_pressed_no_signal(selected)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	CozyTheme.style_button(b, tint, 8.0)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


## 카드 안의 것들이 클릭과 휠을 카드에 넘기게
static func let_through(node: Node) -> void:
	for child: Node in node.find_children("*", "Control", true, false):
		if not child is BaseButton:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


## 묶음 제목 한 줄: 이름 · 수 … 오른쪽 덧붙임
static func section(title: String, count: String = "", note: String = "") -> HBoxContainer:
	var line := row(TIGHT + 2)
	line.add_child(CozyTheme.mark_rect("star", CozyTheme.HONEY))
	line.add_child(text(title, HEAD))
	if count != "":
		line.add_child(badge(count, CozyTheme.LEMON))
	var said := text(note, NOTE, CozyTheme.INK2)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(said)
	return line


## 아무것도 없을 때: 그림 + 무엇을 하면 생기는지 한 줄
static func empty(words: String, icon: Texture2D = null) -> VBoxContainer:
	var box := column(GAP)
	box.name = "Empty"
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	if icon != null:
		var pic := picture(icon, 48.0)
		pic.modulate.a = 0.45
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(pic)
	var label := text(words, BODY, CozyTheme.INK2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return box


# ── 그림 · 숫자 · 딱지 ────────────────────────────────

## 자원 · 재료 · 아이템 그림 하나 (상점 선반과 같은 그림)
static func goods(id: String) -> Texture2D:
	return ShopScreen.goods_icon({"kind": "resource", "id": id})


static func picture(tex: Texture2D, side: float) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = tex
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(side, side)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pic


## 테두리가 있는 그림 칸 (얼굴 · 건물 · 물건)
static func slot(tex: Texture2D, side: float, tint: Color = CozyTheme.PAPER2) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(tint, CozyTheme.edge(tint), 4.0))
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(picture(tex, side - 8.0))
	return panel


## 숫자 칸: [그림] 작은 이름 / 큰 값. 창 위쪽 요약은 모두 이것
static func stat(icon: Texture2D, caption: String, value: String, color: Color = CozyTheme.INK, tint: Color = CozyTheme.PAPER2, node_name: String = "") -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(tint, CozyTheme.edge(tint), 8.0))
	var line := row(GAP)
	panel.add_child(line)
	if icon != null:
		line.add_child(picture(icon, 32.0))
	var words := column(0)
	line.add_child(words)
	words.add_child(text(caption, NOTE, CozyTheme.INK2))
	var big := text(value, TITLE, color)
	if node_name != "":
		big.name = node_name
	words.add_child(big)
	return panel


## 드는 재료 한 칸: 그림 · 「가진 수 / 드는 수」. 모자라면 붉게
static func need(id: String, have: int, want: int) -> PanelContainer:
	var short: bool = have < want
	var tint: Color = CozyTheme.PINK if short else CozyTheme.MINT
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(tint, CozyTheme.edge(tint), 4.0))
	panel.tooltip_text = "%s %d개 필요 (가진 수 %d)" % [Goods.title(id), want, have]
	var line := row(TIGHT)
	panel.add_child(line)
	line.add_child(picture(goods(id), 24.0))
	line.add_child(text("%d / %d" % [have, want], BODY, CozyTheme.BAD if short else CozyTheme.INK))
	return panel


## 짧은 딱지 (상태 · 등급 · 수)
static func badge(words: String, tint: Color = CozyTheme.PAPER2, color: Color = CozyTheme.INK) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var look := CozyTheme.tile(tint, CozyTheme.edge(tint), 3.0)
	look.content_margin_left = 7.0
	look.content_margin_right = 7.0
	panel.add_theme_stylebox_override("panel", look)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(text(words, NOTE, color))
	return panel


## 모은 만큼 차는 막대 (글은 막대 밖에)
static func bar(value: float, most: float, color: Color = CozyTheme.LEAF, height: float = 12.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.max_value = maxf(most, 0.001)
	b.value = value
	b.custom_minimum_size = Vector2(60, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	CozyTheme.style_bar(b, color)
	return b


## 늘고 주는 수의 색: + 초록 · − 빨강 · 0 흐림
static func change_color(value: float) -> Color:
	return CozyTheme.GOOD if value > 0.0 else (CozyTheme.BAD if value < 0.0 else CozyTheme.INK3)


# ── 단추 · 글 · 줄 ────────────────────────────────────

## kind: main = 이 창에서 가장 중요한 일 (초록 · 큼, 늘 오른쪽 아래) · plain = 보통 · danger = 되돌릴 수 없는 일 (분홍) · tab
static func button(words: String, kind: String, on_press: Callable, node_name: String = "") -> Button:
	var b := Button.new()
	if node_name != "":
		b.name = node_name
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", HEAD if kind == "main" else BODY)
	b.custom_minimum_size = Vector2(120, 42) if kind == "main" else Vector2(0, 34)
	CozyTheme.style_button(b, {"main": CozyTheme.GO, "danger": CozyTheme.PINK, "tab": CozyTheme.PAPER2}.get(kind, CozyTheme.PEACH), 7.0)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	return b


## 못 누르는 단추: 까닭을 단추 가까이에 붉은 글로도 보임 (툴팁에만 두지 않음). 까닭이 없으면 null
static func block(b: Button, why: String) -> Label:
	b.disabled = why != ""
	if why == "":
		return null
	b.tooltip_text = why
	var label := text(why, NOTE, CozyTheme.BAD)
	label.name = "Why"
	return label


static func text(words: String, size: int = BODY, color: Color = CozyTheme.INK, width: float = 0.0) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if width > 0.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = width
	return label


static func row(gap: int = GAP) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", gap)
	return line


static func column(gap: int = GAP) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", gap)
	return box


## 안에서 굴리는 자리 (가로 스크롤 없음)
static func scroll(inside: Control) -> ScrollContainer:
	var area := ScrollContainer.new()
	area.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	area.add_child(inside)
	return area
