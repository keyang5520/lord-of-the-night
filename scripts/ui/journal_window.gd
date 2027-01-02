class_name JournalWindow
extends Control
## 일지 창 (C-141 4장, screens.md 「일지 창」): 펼친 책. 왼쪽 쪽 = 목록 (장 · 이야기), 오른쪽 쪽 = 고른 것 (지금 할 일 · 지난 일 · 보상 그림).
## 탭 [메인] [서브] [끝낸 것] [숨은 자리]. J · 할 일 판 「일지」 · 이야기 줄로 엶, ✕ · Esc · J · 창 밖 클릭으로 닫음. 위아래 = 고르기, Tab = 다음 탭.
## 웹으로 치면 왼쪽 목록 + 오른쪽 상세 패널로 된 모달. 상태는 RunState.quests (QuestLog)가 원본이고, 창은 그리기만. 밤 지도에서도 씀 (달밤 색).

signal closed
## 고정 · 포기로 할 일 상자를 다시 그려야 할 때
signal changed
## [게시판에서 보기] (낮 영지에서만): 그 의뢰를 고른 채 의뢰 게시판으로
signal board_wanted(id: String)

## 글 크기 (C-221): 그 쪽의 이름 하나만 크고, 나머지는 본문 · 꼬리표
const BIG: int = 19
const BODY: int = 15
const TAG: int = 13
const WINDOW: Vector2 = Vector2(1080, 600)
const LIST_W: float = 392.0
const SPINE: float = 28.0
const TABS: Array[String] = ["main", "sub", "done", "hidden"]
const TAB_NAMES: Dictionary = {"main": "메인", "sub": "서브", "done": "끝낸 것", "hidden": "숨은 자리"}

static var last_tab: String = "main"

var tab: String = "main"
## 서브 · 끝낸 것 탭의 갈래 칩 ("" = 전체)
var branch: String = ""
## 서브 · 끝낸 것 탭에서 고른 것: 서브 id · "story:<id>" · "rumors"
var picked: String = ""
## 메인 · 숨은 자리 탭에서 고른 것: "act2" · "st:<n>" · "left" · "lost" · "said" · "lamp" · "held" · "spot:<id>"
var page: String = ""
var _run: RunState
## 밤 지도에서 열면 이 밤의 깃발 (읽기만)
var _nf: Dictionary = {}
var _panel: PanelContainer
var _tabs: HBoxContainer
var _note: Label
## 왼쪽 쪽의 줄들 (위에서 아래로): 방향키로 고를 차례
var _list: VBoxContainer
var _list_scroll: ScrollContainer
var _order: Array[String] = []
## 오른쪽 쪽의 글 · 맨 아래 단추 줄
var _page: VBoxContainer
var _foot: HBoxContainer
var _page_w: float = 560.0


## start: 서브 id면 서브 탭에서 그것을 고른 채, "main" · "sub" · "done"이면 그 탭 ("" = 마지막 탭)
func setup(run: RunState, night_flags: Dictionary = {}, start: String = "") -> void:
	_run = run
	_nf = night_flags
	tab = last_tab
	if tab == "hidden" and not _hidden_on():
		tab = "main"
	if start in TABS:
		tab = start
	elif start != "":
		tab = "sub"
		picked = start
	if _run.quests != null:
		_run.quests.dot = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "JournalDim"
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(event: InputEvent) -> void:  # 창 밖 클릭 = 닫기
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			UiSounds.cue("cancel")
			close())
	add_child(dim)
	var box_size := Vector2(minf(WINDOW.x, size.x - 40.0), minf(WINDOW.y, size.y - 28.0))
	_page_w = box_size.x - 20.0 - LIST_W - SPINE - 68.0
	_panel = PanelContainer.new()
	_panel.name = "JournalPanel"
	_panel.position = ((size - box_size) / 2.0).round()
	_panel.size = box_size
	_panel.theme = CozyTheme.day_theme()  # 낮 영지에서 열면 밝은 종이 (C-217), 밤 지도에서는 달밤 색
	_panel.add_theme_stylebox_override("panel", CozyTheme.window(10.0) if CozyTheme.day() else MoonTheme.window(0.98, 10.0))
	add_child(_panel)
	rebuild()


func _input(event: InputEvent) -> void:
	if ConfirmBox.is_open() or not event.is_pressed() or event is InputEventMouse:
		return
	var step: int = int(event.is_action_pressed("ui_down", true)) - int(event.is_action_pressed("ui_up", true))
	if step != 0:
		get_viewport().set_input_as_handled()
		var at: int = _order.find(_current())
		if not _order.is_empty():
			_choose(_order[clampi(at + step, 0, _order.size() - 1)])
	elif event.is_action_pressed("ui_focus_next"):
		get_viewport().set_input_as_handled()
		var ids: Array[String] = TABS.filter(func(id: String) -> bool: return id != "hidden" or _hidden_on())
		show_tab(ids[(ids.find(tab) + 1) % ids.size()])


func _unhandled_key_input(event: InputEvent) -> void:
	if ConfirmBox.is_open():
		return
	if event.is_pressed() and not event.is_echo() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_journal")):
		get_viewport().set_input_as_handled()
		UiSounds.cue("cancel")
		close()


func close() -> void:
	last_tab = tab
	closed.emit()
	queue_free()


func show_tab(id: String) -> void:
	if tab != id:
		page = ""
		_list_scroll = null
	tab = id
	last_tab = id
	rebuild()


func pick_branch(id: String) -> void:
	branch = id
	_list_scroll = null
	rebuild()


func pick(id: String) -> void:
	picked = id
	rebuild()


func _current() -> String:
	return picked if tab in ["sub", "done"] else page


func _choose(id: String) -> void:
	if tab in ["sub", "done"]:
		picked = id
	else:
		page = id
	rebuild()


func rebuild() -> void:
	var rolled: int = _list_scroll.scroll_vertical if is_instance_valid(_list_scroll) else 0
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	_order.clear()
	var root: VBoxContainer = DayKit.column(8)
	_panel.add_child(root)
	root.add_child(_header())
	_tabs = DayKit.row(DayKit.TIGHT)
	root.add_child(_tabs)
	for id: String in TABS:
		if id == "hidden" and not _hidden_on():
			continue
		var b := Button.new()
		b.name = "JournalTab_" + id
		b.text = TAB_NAMES[id] + (" %d" % _run.quests.active_ids().size() if id == "sub" else "")
		b.toggle_mode = true
		b.button_pressed = id == tab
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(96, 34)
		b.add_theme_font_size_override("font_size", BODY)
		_style_button(b, CozyTheme.PAPER2)
		b.pressed.connect(show_tab.bind(id))
		_tabs.add_child(b)
	_note = _label("", TAG, "warn")  # 고정 · 포기 결과 한 줄
	_note.name = "JournalNote"
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tabs.add_child(_note)
	var book := MarginContainer.new()
	book.name = "JournalBook"
	book.size_flags_vertical = Control.SIZE_EXPAND_FILL
	book.draw.connect(_draw_book.bind(book))
	for side: Array in [["left", 20], ["right", 20], ["top", 18], ["bottom", 18]]:
		book.add_theme_constant_override("margin_" + String(side[0]), int(side[1]))
	root.add_child(book)
	var pages: HBoxContainer = DayKit.row(int(SPINE))
	book.add_child(pages)
	var left: VBoxContainer = DayKit.column(8)
	left.custom_minimum_size.x = LIST_W
	pages.add_child(left)
	_list = DayKit.column(3)
	if tab in ["sub", "done"]:
		_chips(left)
	_list_scroll = DayKit.scroll(_list)
	left.add_child(_list_scroll)
	var right: VBoxContainer = DayKit.column(8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pages.add_child(right)
	_page = DayKit.column(10)
	_page.name = "JournalPage"
	right.add_child(DayKit.scroll(_page))
	_foot = DayKit.row(8)
	_foot.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(_foot)
	match tab:
		"main":
			_build_main()
		"sub":
			_build_sides(false)
		"done":
			_build_sides(true)
		"hidden":
			_build_hidden()
	_foot.visible = _foot.get_child_count() > 0
	if rolled > 0:
		(func() -> void:
			if is_instance_valid(_list_scroll):
				_list_scroll.scroll_vertical = rolled).call_deferred()


func _header() -> Control:
	var tex: Texture2D = NightMapArt.glyph("book")
	if CozyTheme.day():
		return DayKit.header("일지", tex, CozyTheme.LILAC, "JournalClose", close)
	var band := PanelContainer.new()
	band.custom_minimum_size.y = 46.0
	band.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.HEAD, MoonTheme.HEAD, 0, 6.0))
	var line: HBoxContainer = DayKit.row(8)
	band.add_child(line)
	line.add_child(DayKit.picture(tex, 32.0))
	var title: Label = _label("일지", DayKit.TITLE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(title)
	var x := Button.new()
	x.name = "JournalClose"
	x.text = "✕"
	x.tooltip_text = "닫기 (Esc)"
	x.focus_mode = Control.FOCUS_NONE
	x.custom_minimum_size = Vector2(34, 34)
	_style_button(x)
	x.pressed.connect(close)
	line.add_child(x)
	return band


## 펼친 책: 가죽 표지 · 겹친 종이 · 가운데 책등 그늘 · 리본
func _draw_book(book: Control) -> void:
	var day: bool = CozyTheme.day()
	var area := Rect2(Vector2.ZERO, book.size)
	var paper: Color = Color("fff8e6") if day else Color("231b30")
	var edge: Color = Color("e3c9a0") if day else Color("43385a")
	book.draw_rect(area, Color("4a2430") if day else Color("0f0b16"))
	book.draw_rect(area.grow(-2.0), Color("8a4a4a") if day else Color("3a2440"))
	for k in 3:  # 겹친 종이의 가장자리
		book.draw_rect(Rect2(4.0 + k * 2.0, 6.0 + k, area.size.x - 8.0 - k * 4.0, area.size.y - 12.0), edge.darkened(0.08 * (2 - k)))
	var inner := Rect2(10, 8, area.size.x - 20.0, area.size.y - 16.0)
	book.draw_rect(inner, paper)
	var mid: float = 20.0 + LIST_W + SPINE / 2.0
	for k in 7:
		var shade := Color(edge.darkened(0.25), 0.5 - k * 0.07)
		for way: int in [-1, 1]:
			book.draw_rect(Rect2(mid + way * k * 2.0 - 1.0, inner.position.y, 2, inner.size.y), shade)
	book.draw_rect(Rect2(mid - 1.0, inner.position.y, 2, inner.size.y), edge.darkened(0.45))


## 고정 · 포기 결과 한 줄 (창을 다시 그린 뒤에 넣어야 지워지지 않음)
func _say(text: String) -> void:
	_note.text = text


# ── 부품 ──────────────────────────────────────────────

## 글 색: 낮 영지는 크림 종이용, 밤 지도는 어두운 바탕용. ink 본문 · soft 덜 중요한 글 · good 끝남 · warn 알림 · star 지금
func _tone(id: String) -> Color:
	var bright: bool = CozyTheme.day()
	match id:
		"soft":
			return CozyTheme.INK2 if bright else MoonTheme.INK2
		"good":
			return CozyTheme.LEAF if bright else MoonTheme.DONE
		"warn":
			return CozyTheme.BAD if bright else MoonTheme.BLOOD_HI
		"star":
			return CozyTheme.ROSE if bright else MoonTheme.BLOOD_HI
		"grape":
			return CozyTheme.GRAPE if bright else MoonTheme.DOING.lightened(0.3)
	return CozyTheme.INK if bright else MoonTheme.INK


func _label(text: String, size: int = BODY, tone: String = "ink") -> Label:
	return DayKit.text(text, size, _tone(tone))


## 오른쪽 쪽의 글: 낱말 단위로 줄을 바꿈. less = 왼쪽 · 오른쪽에 이미 쓴 너비
func _words(text: String, size: int = BODY, tone: String = "ink", less: float = 0.0) -> Label:
	return QuestLook.words(text, size, _tone(tone), _page_w - less)


func _style_button(b: Button, tint: Color = CozyTheme.PEACH) -> void:
	if CozyTheme.day():
		CozyTheme.style_button(b, tint)
	else:
		MoonTheme.style_button(b)


## 왼쪽 쪽 한 줄: [그림] 이름 … 오른쪽 짧은 값. 고른 줄만 바탕이 있음 (칸이 겹겹이 안 보이게)
func _item(id: String, node_name: String, art: Texture2D, title: String, right: String = "", soft: bool = false, right_tone: String = "soft") -> Button:
	_order.append(id)
	var b := Button.new()
	b.name = node_name
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.button_pressed = id == _current()
	b.custom_minimum_size = Vector2(0, 34)
	b.tooltip_text = title
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_style_button(b, CozyTheme.PAPER)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.pressed.connect(_choose.bind(id))
	var row: HBoxContainer = DayKit.row(8)
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8.0
	row.offset_right = -8.0
	var pic: TextureRect = DayKit.picture(art, 26.0)
	pic.name = "SideArt"
	pic.modulate.a = 0.55 if soft else 1.0
	row.add_child(pic)
	var name_label: Label = _label(title, BODY, "soft" if soft else "ink")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name_label)
	if right != "":
		row.add_child(_label(right, TAG, right_tone))
	DayKit.let_through(b)
	_list.add_child(b)
	return b


## 왼쪽 쪽의 작은 묶음 이름
func _group(text: String) -> void:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_top", 0 if _list.get_child_count() == 0 else 8)
	pad.add_child(_label(text, TAG, "soft"))
	_list.add_child(pad)


## 오른쪽 쪽의 이름 줄: 가장 큰 글 하나 + 난이도
func _title(text: String, grade: int = 0) -> void:
	var line: HBoxContainer = DayKit.row(8)
	_page.add_child(line)
	var l: Label = _words(text, BIG, "ink", 100.0)
	l.name = "PageTitle"
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(l)
	if grade > 0:
		line.add_child(QuestLook.skulls(grade))


## 지금 할 일: 이 쪽에서 하나뿐인 노란 칸. [등불] 글 / 덧붙임 … 진행
func _now_card(text: String, more: String = "", progress: String = "", node_name: String = "JournalNow") -> void:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.HONEY.darkened(0.1), 10.0) if CozyTheme.day() else MoonTheme.box(MoonTheme.BUTTON_ON, MoonTheme.SILVER, 1, 10.0))
	_page.add_child(panel)
	var line: HBoxContainer = DayKit.row(10)
	panel.add_child(line)
	line.add_child(DayKit.picture(load(TodoCard.LAMP), 48.0))
	var words: VBoxContainer = DayKit.column(2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	words.add_child(_label("지금 할 일", TAG, "soft"))
	words.add_child(_words(text, DayKit.HEAD, "ink", 170.0))
	if more != "":
		words.add_child(_words(more, TAG, "soft", 170.0))
	if progress != "":
		line.add_child(_label(progress, BODY, "star"))


## 단계 한 줄: [체크 · 점 · 자물쇠] 글 … 오른쪽 값
func _step(art: Texture2D, text: String, right: String = "", tone: String = "ink", size: int = BODY) -> void:
	var line: HBoxContainer = DayKit.row(8)
	_page.add_child(line)
	var pic: TextureRect = DayKit.picture(art, 24.0)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	line.add_child(pic)
	var l: Label = _words(text, size, tone, 130.0 if right != "" else 40.0)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(l)
	if right != "":
		line.add_child(_label(right, TAG, "soft"))


## 보상: 그림과 수. more = 그림으로 안 되는 고유 보상 글
func _rewards(list: Array[Dictionary], more: String = "") -> void:
	_page.add_child(_label("보상", TAG, "soft"))
	if not list.is_empty():
		_page.add_child(QuestLook.reward_row(list, 32.0, BODY, _tone("ink")))
	if more != "":
		_page.add_child(_words(more, BODY, "good"))


func _foot_button(words: String, node_name: String, on_press: Callable, tint: Color = CozyTheme.PEACH) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_font_size_override("font_size", BODY)
	_style_button(b, tint)
	b.pressed.connect(on_press)
	_foot.add_child(b)
	return b


# ── 메인 ──────────────────────────────────────────────

## 왼쪽: 장 (지난 장 체크 · 지금 장 별 · 남은 수 자물쇠) → 모아 둔 것 (남은 일 · 잃은 것 · 내가 한 말 · 등불의 단서)
func _build_main() -> void:
	var q: QuestLog = _run.quests
	var now: int = q.stage(_nf)
	var at_night: bool = not _nf.is_empty()
	var act2: bool = _run.in_act2()
	if page == "" or (page == "act2" and not act2):
		page = "act2" if act2 else ("st:%d" % now if now > 0 else "lost")
	_group("이야기")
	if act2:
		_item("act2", "JournalAct2", CozyTheme.mark("star", CozyTheme.ROSE), q.main_line(_nf, at_night).get_slice(" — ", 0), "지금", false, "star")
	var unseen: int = 0
	for st in range(1, 6):
		if now != 0 and st > now:
			unseen += 1
			continue
		var past: bool = now == 0 or st < now
		_item("st:%d" % st, "JournalMain_%d" % st, QuestLook.icon("tick") if past else CozyTheme.mark("star", CozyTheme.ROSE), String(q.stage_row(st).get("title", "")), "끝" if past else "지금", past, "soft" if past else "star")
	if unseen > 0:
		_locked("다음 이야기 %d개" % unseen)
	_group("모아 둔 것")
	var left: Array[Dictionary] = q.main_leftovers(_nf, at_night)
	if not left.is_empty():
		_item("left", "JournalLeft", PixelArt.icon("orders"), "남은 일", "%d" % left.size())
	var slots: Array[Dictionary] = LostPowers.lost(_run)
	var back: int = slots.filter(func(s: Dictionary) -> bool: return bool(s.lit)).size()
	_item("lost", "JournalLost", PixelArt.texture("ui", "lamp_mark"), "그날 밤 잃은 것", "%d / %d" % [back, slots.size()])
	var said: Array[String] = LieThread.journal(_run)
	if not said.is_empty():
		_item("said", "JournalSaid", QuestLook.icon("quill"), "내가 한 말", "%d" % said.size())
	var clues: Array[String] = q.lamp_clues(_nf)
	if not clues.is_empty():
		_item("lamp", "JournalLamp", PixelArt.icon("mana_lantern"), "등불의 단서", "%d" % clues.size())
	if not _order.has(page):  # 밤사이 없어진 줄
		page = _order[0]
		return rebuild()
	match page.get_slice(":", 0):
		"act2":
			_title(q.main_line(_nf, at_night).get_slice(" — ", 0))
			_now_card(q.main_goal(_nf))
		"st":
			_chapter(q, int(page.get_slice(":", 1)), now, at_night)
		"left":
			_title("남은 일")
			for l: Dictionary in left:
				_step(PixelArt.icon("orders"), String(l.title), String(l.progress))
				_page.add_child(_indent(String(l.goal)))
		"lost":
			_lost(slots)
		"said":
			_notes("내가 한 말", QuestLook.icon("quill"), said)
		"lamp":
			_notes("등불의 단서", PixelArt.icon("mana_lantern"), clues)


## 아직 모르는 것은 줄마다 되풀이하지 않고 자물쇠 한 줄로
func _locked(text: String) -> void:
	var line: HBoxContainer = DayKit.row(8)
	line.custom_minimum_size.y = 30.0
	var gap := Control.new()
	line.add_child(gap)
	line.add_child(DayKit.picture(QuestLook.icon("lock"), 24.0))
	line.add_child(_label(text, TAG, "soft"))
	_list.add_child(line)


func _indent(text: String) -> Control:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 32)
	pad.add_theme_constant_override("margin_top", -6)
	pad.add_child(_words(text, TAG, "soft", 40.0))
	return pad


func _notes(title: String, art: Texture2D, lines: Array[String]) -> void:
	_title(title)
	for text: String in lines:
		_step(art, text)


## 장 하나 (C-321): 질문 → 지금 할 일 → 단계 (체크 끝 · 점 열림 · ✕ 놓침) → 앞으로 남은 수 → 보상. 지난 장은 답 한 줄
func _chapter(q: QuestLog, st: int, now: int, at_night: bool) -> void:
	var row: Dictionary = q.stage_row(st)
	var past: bool = now == 0 or st < now
	_title(String(row.get("title", "")), 0 if past else int(row.grade))
	if past:
		if String(row.answer) != "":
			_page.add_child(_words(String(row.question), BODY, "soft"))
			_step(QuestLook.icon("tick"), String(row.answer))
		else:
			_step(QuestLook.icon("tick"), "끝난 이야기입니다", "", "soft")
		return
	if st == 1:
		_opening()
		return
	_page.add_child(_words(String(row.question), BODY, "soft"))
	var star: Dictionary = q.main_now(_nf, at_night)
	if String(star.goal) != "":
		_now_card(String(star.title), String(star.goal), String(star.progress))
	var unknown: int = 0
	for sub: Dictionary in q.subs_of(st):
		var id: String = String(sub.id)
		var state: String = q.sub_state(id, _nf)
		if state == "later":
			unknown += 1
		elif id != String(star.id):
			_step(QuestLook.icon("tick") if state == "done" else CozyTheme.mark("star", CozyTheme.INK3), String(sub.title), {"done": "끝", "closed": "놓침"}.get(state, q.sub_progress(id, _nf)), "soft" if state != "open" else "ink")
			if state == "open":
				_page.add_child(_indent(q.sub_goal(sub, _nf, at_night)))
	if unknown > 0:
		_step(QuestLook.icon("lock"), "앞으로 %d가지가 더 있습니다" % unknown, "", "soft", TAG)
	if String(row.unique) != "":
		_rewards(QuestLook.rewards(int(row.grade)) if int(row.grade) > 0 else ([] as Array[Dictionary]), String(row.unique))


## 서장: 지금 할 일 → 장마다 막대 → 지금 장의 단계
func _opening() -> void:
	var cur: Dictionary = _run.opening.current(false)
	if not cur.is_empty():
		_now_card(String(cur.goal), "받는 것  " + String(cur.reward_text) if String(cur.get("reward_text", "")) != "" else "")
	var steps: Array[Dictionary] = OpeningQuest.steps()
	for chapter in range(1, OpeningQuest.table().chapters.size() + 1):
		var all: Array[Dictionary] = steps.filter(func(s: Dictionary) -> bool: return int(s.chapter) == chapter)
		var ends: int = all.filter(func(s: Dictionary) -> bool: return _run.opening.is_done(String(s.id))).size()
		var here: bool = int(cur.get("chapter", 0)) == chapter
		var line: HBoxContainer = DayKit.row(10)
		_page.add_child(line)
		var l: Label = _label(OpeningQuest.chapter_title(chapter), BODY, "ink" if here else "soft")
		l.custom_minimum_size.x = 230.0
		line.add_child(l)
		line.add_child(DayKit.bar(ends, all.size(), CozyTheme.LEAF, 8.0))
		line.add_child(_label("%d / %d" % [ends, all.size()], TAG, "soft"))
		if not here:
			continue
		var grid := GridContainer.new()  # 짧은 제목들이라 두 줄로 나란히
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 4)
		_page.add_child(grid)
		for s: Dictionary in all:
			var ok: bool = _run.opening.is_done(String(s.id))
			var mine: bool = String(s.id) == String(cur.get("id", ""))
			var cell: HBoxContainer = DayKit.row(6)
			cell.custom_minimum_size.x = floorf((_page_w - 30.0) / 2.0)
			cell.add_child(DayKit.picture(QuestLook.icon("tick") if ok else CozyTheme.mark("star", CozyTheme.ROSE if mine else CozyTheme.INK3), 20.0))
			cell.add_child(_label(String(s.title), TAG, "ink" if mine else "soft"))
			grid.add_child(cell)


## 「그날 밤 잃은 것」 네 칸 (BloodReturn): 되찾은 것은 켜진 등 · 준 이, 아직인 것은 꺼진 등
func _lost(slots: Array[Dictionary]) -> void:
	_title("그날 밤 잃은 것")
	_page.add_child(_words("약속은 힘을 돌려주고, 강적의 심장은 힘을 바꾼다.", BODY, "soft"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	_page.add_child(grid)
	var wide: float = floorf((_page_w - 32.0) / 2.0)
	for s: Dictionary in slots:
		var cell: HBoxContainer = DayKit.row(10)
		cell.name = "JournalLost_" + String(s.at)
		cell.custom_minimum_size.x = wide
		grid.add_child(cell)
		cell.add_child(DayKit.picture(PixelArt.texture("ui", "lamp_mark") if bool(s.lit) else PixelArt.texture("battle/ui", "lamp_dead"), 64.0))
		var words: VBoxContainer = DayKit.column(2)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		cell.add_child(words)
		words.add_child(QuestLook.words(String(s.name), BODY, _tone("ink" if bool(s.lit) else "soft"), wide - 78.0))
		words.add_child(QuestLook.words(String(s.from) if bool(s.lit) else "아직 꺼져 있다", TAG, _tone("good" if bool(s.lit) else "soft"), wide - 78.0))


# ── 숨은 자리 (C-176) ─────────────────────────────────

## 칸 6개 (+ 옆길로 찾은 전용 재료 자리): 물음표 실루엣 → 단서를 얻으면 이름 · 띠 · 영지 (+ 여는 조건) → 깨면 금색
## 「숨은 자리」 탭이 있나: 1막 (far_land)에는 전용 재료의 옆길을 하나라도 찾은 뒤에만
func _hidden_on() -> bool:
	return not TerritoryRules.act_off("far_land") or not _hidden_rows().is_empty()


## 보여 줄 숨은 자리. 전용 재료 자리는 옆길을 찾은 뒤에, 나머지 여섯은 1막 원 바깥이라 2막에만
func _hidden_rows() -> Array[Dictionary]:
	var all_flags: Dictionary = _run.field_flags.duplicate()
	all_flags.merge(_nf, true)
	var near: bool = TerritoryRules.act_off("far_land")
	return NightMapLogic.hidden_rows(all_flags).filter(func(r: Dictionary) -> bool: return not near if String(r.core) == "" else String(r.state) != "unknown")


func _build_hidden() -> void:
	var all_flags: Dictionary = _run.field_flags.duplicate()
	all_flags.merge(_nf, true)
	var rows: Array[Dictionary] = _hidden_rows()
	var near: bool = TerritoryRules.act_off("far_land")
	var known: Array[Dictionary] = rows.filter(func(r: Dictionary) -> bool: return String(r.state) != "unknown")
	if page == "":
		page = "spot:" + String(known[0].id) if not known.is_empty() else ("" if near else "held")
	_group("찾은 곳 %d / %d" % [known.size(), rows.size()])
	for r: Dictionary in known:
		var done: bool = String(r.state) == "cleared"
		_item("spot:" + String(r.id), "JournalHidden_" + String(r.id), QuestLook.icon("tick") if done else QuestLook.icon("place"), String(r.name), _spot_place(r), done)
	if rows.size() > known.size():
		_locked("아직 모르는 곳 %d" % (rows.size() - known.size()))
	if not near:
		_item("held", "JournalHeld", PixelArt.icon("dispatch"), "확보한 길")
	if page == "held":
		_title("확보한 길")
		var held: Dictionary = NightMapLogic.held_counts(load(RunState.FRONTIER_MAP), all_flags)  # C-174 ④
		for realm: String in NightMapData.REALMS:
			var n: Array = held.get(realm, [0, 0])
			var line: HBoxContainer = DayKit.row(10)
			_page.add_child(line)
			var l: Label = _label(String(NightMapData.REALMS[realm].short))
			l.custom_minimum_size.x = 120.0
			line.add_child(l)
			line.add_child(DayKit.bar(int(n[0]), int(n[1]), CozyTheme.LEAF, 10.0))
			line.add_child(_label("%d / %d" % [int(n[0]), int(n[1])], TAG, "soft"))
		return
	for r: Dictionary in known:
		if page != "spot:" + String(r.id):
			continue
		_title(String(r.name))
		_step(QuestLook.icon("place"), _spot_place(r))
		if String(r.state) == "cleared":
			_step(QuestLook.icon("tick"), "다 열었습니다", "", "good")
		elif String(r.lock) != "":
			_step(QuestLook.icon("lock"), String(r.lock))
		else:
			_step(QuestLook.icon("sword"), "밤에 그 자리로 가면 열 수 있습니다")
	if not near:
		_page.add_child(_words("마을 소문 · 길 끝 · 길 잃은 사람 · 박쥐 · 동료가 단서를 줍니다", TAG, "soft"))


func _spot_place(r: Dictionary) -> String:
	return "%s · %d띠" % [String(((NightMapData.REALMS as Dictionary).get(String(r.realm), {}) as Dictionary).get("short", "")), int(r.band)]


# ── 서브 · 끝낸 것 ────────────────────────────────────

## 갈래 그림 (C-239): 밤 조우 = 밤 지도의 사냥 메달 (24×26, 늘이지 않음). 그림이 없는 갈래는 null (글자 아이콘)
static func branch_art(id: String) -> Texture2D:
	return NightMapArt.medal("battle") if id == "night" else null


static func _branch_icon(id: String) -> Texture2D:
	var art: Texture2D = branch_art(id)
	return art if art != null else PixelArt.icon(String(QuestLook.BRANCH_ART.get(id, "orders")))


## 갈래 칩: 그림 + 수 (이름은 마우스를 올리면). 빈 갈래는 없음
func _chips(left: VBoxContainer) -> void:
	var q: QuestLog = _run.quests
	var ids: Array[String] = q.ended_ids() if tab == "done" else q.active_ids()
	if ids.is_empty():
		return
	var chips: HBoxContainer = DayKit.row(DayKit.TIGHT)
	chips.name = "JournalChips"
	left.add_child(chips)
	for id: String in [""] + QuestLog.BRANCHES:
		var n: int = ids.filter(func(s: String) -> bool: return id == "" or String(q.info(s).get("branch", "")) == id).size()
		if n == 0 and id != branch:
			continue
		var chip := Button.new()
		chip.name = "JournalChip_" + (id if id != "" else "all")
		chip.text = "전체 %d" % n if id == "" else "%d" % n
		chip.icon = null if id == "" else _branch_icon(id)
		chip.add_theme_constant_override("icon_max_width", 24)
		chip.tooltip_text = "모두 보기" if id == "" else String(QuestLog.BRANCH_NAMES[id])
		chip.toggle_mode = true
		chip.button_pressed = branch == id
		chip.focus_mode = Control.FOCUS_NONE
		chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chip.custom_minimum_size = Vector2(44, 38)
		chip.add_theme_font_size_override("font_size", TAG)
		_style_button(chip, CozyTheme.PAPER2)
		chip.pressed.connect(pick_branch.bind(id))
		chips.add_child(chip)


func _build_sides(ended: bool) -> void:
	var q: QuestLog = _run.quests
	var ids: Array[String] = q.ended_ids() if ended else q.active_ids()
	var shown: Array[String] = ids.filter(func(s: String) -> bool: return branch == "" or String(q.info(s).get("branch", "")) == branch)
	var stories: Array[Dictionary] = [] as Array[Dictionary] if ended or branch != "" else _run.stories.journal()
	var can: Array[String] = shown.duplicate()
	for row: Dictionary in stories:
		can.append("story:" + String(row.id))
	var rumors: bool = not ended and branch == "" and not q.rumors.is_empty()
	if rumors:
		can.append("rumors")
	if not can.has(picked):
		picked = can[0] if not can.is_empty() else ""
	for id: String in shown:
		_side_item(q.info(id), ended)
	if not stories.is_empty():
		_group("동료 사연")
		for row: Dictionary in stories:
			_item("story:" + String(row.id), "JournalStory_" + String(row.id), PixelArt.icon("servants"), _story_title(row))
	if rumors:
		_group("들은 말")
		_item("rumors", "JournalRumors", PixelArt.icon("servants"), "소문", "%d" % q.rumors.size())
	if can.is_empty():
		var none: VBoxContainer = DayKit.empty("아직 끝낸 이야기가 없습니다" if ended else "지금은 맡은 이야기가 없습니다.\n의뢰 게시판이나 밤 지도에서 생깁니다.", PixelArt.icon("orders"))
		(none.get_child(1) as Label).add_theme_color_override("font_color", _tone("soft"))
		none.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_page.add_child(none)
	elif picked == "rumors":
		var heard: Array[String] = []
		for rumor in q.rumors:
			heard.append(String(rumor))
		_notes("소문", PixelArt.icon("servants"), heard)
	elif picked.begins_with("story:"):
		for row: Dictionary in stories:
			if picked == "story:" + String(row.id):
				_story(row)
	else:
		_detail(picked, ended)


## 왼쪽 목록 한 줄: 갈래 그림 · 이름 · 오른쪽 진행 (끝낸 것은 끝난 까닭과 날, 고정한 것은 핀)
func _side_item(i: Dictionary, ended: bool) -> void:
	var st: String = String(i.status)
	var right: String = "%s · %d일" % [QuestLog.END_NAMES.get(st, st), int(i.end_day)] if ended else ("보상 받기" if String(i.progress).begins_with("다 했") else String(i.progress))
	var b: Button = _item(String(i.id), "JournalSide_" + String(i.id), _branch_icon(String(i.branch)), String(i.title), right, ended and st != "done", "good" if ended and st == "done" else "soft")
	if bool(i.pinned) and not ended:
		var pin: TextureRect = QuestLook.dot(QuestLook.icon("pin"), 1)
		pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.get_child(0).add_child(pin)
		b.tooltip_text += "\n할 일 판에 고정함"


static func _story_title(row: Dictionary) -> String:
	return String(row.title).trim_prefix("✦ 👤 사연 · ")


## 동료 사연 (C-203 4-3): 낮 준비 단추 · ★3 사연의 갈래 고르기 (한 번 정하면 못 바꿈)
func _story(row: Dictionary) -> void:
	var id: String = String(row.id)
	var story: StoryData = StoryQuests.find(id)
	_title(_story_title(row))
	_page.get_child(-1).name = "Story_" + id
	_page.add_child(_words(String(row.tale), BODY, "soft"))
	_now_card(String(row.line))
	match _run.stories.status(id):
		StoryQuests.OPEN:
			var block: String = _run.stories.prep_block(id)
			if block != "":
				_page.add_child(_words(block, TAG, "warn"))
			var prep: Button = _foot_button("준비한다", "StoryPrep_" + id, func() -> void:
				_run.stories.do_prep(id)
				rebuild(), CozyTheme.MINT)
			prep.disabled = block != ""
			prep.tooltip_text = block
		StoryQuests.WON:
			_page.add_child(_label("하나를 고릅니다. 나중에 바꿀 수 없습니다.", TAG, "warn"))
			for pick_id: String in ["a", "b"]:
				var choice := Button.new()
				choice.name = "StoryPick_%s_%s" % [id, pick_id]
				choice.text = ShopLook.wrap_words(ThemeDB.fallback_font, "%s\n%s" % [story.a_name if pick_id == "a" else story.b_name, story.a_text if pick_id == "a" else story.b_text], _page_w - 40.0, BODY)
				choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
				choice.focus_mode = Control.FOCUS_NONE
				choice.add_theme_font_size_override("font_size", BODY)
				_style_button(choice, CozyTheme.PAPER2)
				choice.pressed.connect(func() -> void:
					_run.stories.choose(id, pick_id)
					rebuild())
				_page.add_child(choice)


## 서브 하나: 사연 → 지금 할 일 (어디서) → 지난 단계 · 남은 수 → 보상. 맨 아래에 [포기] [고정] [게시판에서 보기]
func _detail(id: String, ended: bool) -> void:
	var q: QuestLog = _run.quests
	var i: Dictionary = q.info(id)
	_title(String(i.title), int(i.get("grade", 1)))
	if String(i.get("story", "")) != "":
		_page.add_child(_words(String(i.story), BODY, "soft"))
	var steps: Array = i.get("steps", [])
	var now: int = int(i.step)
	var finished: bool = String(i.status) == "done"
	var count: String = String(i.progress).get_slice(" ", String(i.progress).get_slice_count(" ") - 1)  # 「흔적 1/3」 → 「1/3」
	var where: String = String(i.get("where", ""))
	var past: Array[String] = []
	var unseen: int = 0
	for k in steps.size():
		if k < now or finished:
			past.append(String(steps[k]).replace("n/3", "3/3"))
		elif k > now:
			unseen += 1
		elif ended:
			_step(CozyTheme.mark("star", CozyTheme.INK3), String(steps[k]), "", "soft")
		else:
			_now_card(String(steps[k]).replace("n/3", count) if count.ends_with("/3") else String(steps[k]), "어디서: " + where if where != "" else "", String(i.progress))
	for text: String in past:
		_step(QuestLook.icon("tick"), text, "", "soft")
	if unseen > 0 and not ended:
		_step(QuestLook.icon("lock"), "그다음 %d단계는 아직 모릅니다" % unseen, "", "soft", TAG)
	if String(i.get("note", "")) != "":
		_step(QuestLook.icon("quill"), String(i.note), "", "soft")
	var qd: QuestData = QuestBoard.data(id.trim_prefix("sq_b_")) if id.begins_with("sq_b_") else null
	_rewards(QuestLook.rewards(int(i.get("grade", 1)), qd.reward if qd != null else {}), "" if qd != null else String(i.get("unique", "")))
	if ended:
		return
	var recruit: bool = String(i.branch) == "recruit"
	if recruit or String(i.branch) == "board":
		var words: String = "포기하면 그 쪽지는 다시 붙지 않습니다" + (". 그 사람은 떠납니다" if recruit else "")
		_foot_button("포기", "JournalGiveUp", func() -> void:
			ConfirmBox.ask("%s 포기할까요?" % BattleTypes.josa("「%s」" % String(i.title), "을", "를"), [words], func() -> void:
				var said: String = q.give_up(id)
				changed.emit()
				rebuild()
				_say(said)), CozyTheme.PINK).tooltip_text = words
	var full: bool = not bool(i.pinned) and q.pinned_ids().size() >= QuestLog.PIN_MAX
	var pin: Button = _foot_button("고정 풀기" if bool(i.pinned) else "할 일 판에 고정", "JournalPin", func() -> void:
		var said: String = q.pin(id, not bool(i.pinned))
		changed.emit()
		rebuild()
		_say(said))
	pin.disabled = full
	pin.tooltip_text = "할 일 판에는 %d개까지 고정할 수 있습니다" % QuestLog.PIN_MAX if full else ""
	if not board_wanted.get_connections().is_empty() and (recruit or String(i.branch) == "board"):
		_foot_button("게시판에서 보기", "JournalBoard", func() -> void: board_wanted.emit(id), CozyTheme.MINT)
