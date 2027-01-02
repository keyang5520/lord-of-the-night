class_name JournalWindow
extends Control
## 일지 창 (C-141 4장, screens.md): 탭 [메인] [서브] [끝낸 것] [숨은 자리]. J · 할 일 상자 「일지」 · ✦ 줄 클릭으로 엶, ✕ · Esc · J로 닫음.
## 메인 = 단계 1~5 (끝 ✓ · 지금 단계는 하위 단계까지 · 안 온 단계 ???), 서브 = 갈래 칩 7개 + 목록 + 오른쪽 자세히 (고정 · 포기), 끝낸 것 = 끝 · 포기 · 놓침 …, 숨은 자리 = 칸 6 (C-176) + 영지별 확보한 길 (C-174).
## 웹으로 치면 영지 · 밤 지도 위에 뜨는 모달 컴포넌트. 상태는 RunState.quests (QuestLog)가 원본이고, 창은 그리기만.

signal closed
## 고정 · 포기로 할 일 상자를 다시 그려야 할 때
signal changed

## 글 크기 (C-221): 큰 제목 · 줄 제목 · 본문 · 꼬리표. 본문은 14 아래로 줄이지 않음
const BIG: int = 17
const ROW: int = 15
const BODY: int = 14
const TAG: int = 13
const TABS: Array[String] = ["main", "sub", "done", "hidden"]
const TAB_NAMES: Dictionary = {"main": "메인", "sub": "서브", "done": "끝낸 것", "hidden": "숨은 자리"}

static var last_tab: String = "main"

var tab: String = "main"
## 서브 · 끝낸 것 탭의 갈래 칩 ("" = 전체)
var branch: String = ""
## 끝낸 서장 단계를 펼쳤나
var show_past: bool = false
## 고른 서브 id
var picked: String = ""
var _run: RunState
## 밤 지도에서 열면 이 밤의 깃발 (읽기만)
var _nf: Dictionary = {}
var _panel: PanelContainer
var _body: VBoxContainer
var _tabs: HBoxContainer
var _note: Label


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
	var view: Vector2 = size
	var box_size := Vector2(minf(800.0, view.x * 0.92), minf(570.0, view.y * 0.92))
	_panel = PanelContainer.new()
	_panel.name = "JournalPanel"
	_panel.position = (view - box_size) / 2.0
	_panel.size = box_size
	_panel.custom_minimum_size = box_size
	_panel.theme = CozyTheme.day_theme()  # 낮 영지에서 열면 밝은 종이 (C-217), 밤 지도에서는 달밤 색
	_panel.add_theme_stylebox_override("panel", CozyTheme.window(12.0) if CozyTheme.day() else MoonTheme.window(0.98, 12.0))
	add_child(_panel)
	rebuild()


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
	tab = id
	last_tab = id
	rebuild()


func pick_branch(id: String) -> void:
	branch = id
	rebuild()


func pick(id: String) -> void:
	picked = id
	rebuild()


func rebuild() -> void:
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_panel.add_child(root)
	var band := PanelContainer.new()  # 창 머리 띠 (창고 · 금고와 같은 모양)
	band.add_theme_stylebox_override("panel", CozyTheme.head_band() if CozyTheme.day() else MoonTheme.box(MoonTheme.HEAD, MoonTheme.HEAD, 0, 6.0))
	root.add_child(band)
	var head := HBoxContainer.new()
	band.add_child(head)
	var title := _label(" 일지", 18)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title)
	var x := Button.new()
	x.name = "JournalClose"
	x.text = "✕"
	x.focus_mode = Control.FOCUS_NONE
	x.custom_minimum_size = Vector2(30, 0)
	_style_button(x)
	x.pressed.connect(close)
	head.add_child(x)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 6)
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
		b.custom_minimum_size = Vector2(104, 34)
		b.add_theme_font_size_override("font_size", ROW)
		_style_button(b)
		b.pressed.connect(show_tab.bind(id))
		_tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var pad := MarginContainer.new()  # 글 끝과 스크롤 막대 사이 틈
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_right", 6)
	scroll.add_child(pad)
	_body = _column(8)
	pad.add_child(_body)
	_note = Label.new()
	_note.name = "JournalNote"
	_note.add_theme_font_size_override("font_size", BODY)
	_note.add_theme_color_override("font_color", _tone("warn"))
	_note.visible = false  # 알릴 말이 있을 때만 자리를 차지함
	root.add_child(_note)
	match tab:
		"main":
			_build_main()
		"sub":
			_build_sides(false)
		"done":
			_build_sides(true)
		"hidden":
			_build_hidden()


## 고정 · 포기 결과 한 줄 (창을 다시 그린 뒤에 넣어야 지워지지 않음)
func _say(text: String) -> void:
	_note.text = text
	_note.visible = text != ""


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
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", _tone(tone))
	return l


## 줄바꿈 없이 제 너비만 차지하는 짧은 글 (표시 · 진행 수)
func _short(text: String, size: int = BODY, tone: String = "ink") -> Label:
	var l: Label = _label(text, size, tone)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_horizontal = Control.SIZE_FILL
	return l


func _column(gap: int) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", gap)
	return box


## 상자 바탕. now = 지금 할 일 (노란 칸)
func _box_style(now: bool, margin: float) -> StyleBox:
	if CozyTheme.day():
		return CozyTheme.tile(CozyTheme.LEMON, CozyTheme.HONEY.darkened(0.1), margin) if now else CozyTheme.tile(CozyTheme.PAPER.lightened(0.35), CozyTheme.LINE, margin)
	return MoonTheme.box(MoonTheme.BUTTON_ON, MoonTheme.SILVER, 1, margin) if now else MoonTheme.box(MoonTheme.BUTTON, MoonTheme.LINE, 1, margin)


## 상자를 parent에 넣고, 안에 쌓을 세로 칸을 돌려줌 (상자 이름 = node_name)
func _card(parent: Control, now: bool = false, node_name: String = "", margin: float = 10.0) -> VBoxContainer:
	var panel := PanelContainer.new()
	if node_name != "":
		panel.name = node_name
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _box_style(now, margin))
	parent.add_child(panel)
	var inside: VBoxContainer = _column(6)
	panel.add_child(inside)
	return inside


## 한 줄: 왼쪽 표시 (폭 고정) · 가운데 글 · 오른쪽 짧은 값
func _line(mark: String, text: String, right: String = "", size: int = BODY, tone: String = "ink", mark_tone: String = "") -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 6)
	if mark != "":
		var m: Label = _short(mark, size, mark_tone if mark_tone != "" else tone)
		m.custom_minimum_size = Vector2(18, 0)
		m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(m)
	row.add_child(_label(text, size, tone))
	if right != "":
		var r: Label = _short(right, size, tone)
		r.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(r)
	return row


## 묶음 이름 + 본문 (「어디서」 · 「보상」): 이름은 왼쪽 같은 폭으로 줄을 맞춤
func _field(title: String, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var name_label: Label = _short(title, BODY, "soft")
	name_label.custom_minimum_size = Vector2(50, 0)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(name_label)
	row.add_child(_label(text))
	return row


func _style_button(b: Button) -> void:
	if CozyTheme.day():
		CozyTheme.style_button(b)
	else:
		MoonTheme.style_button(b)


# ── 메인 ──────────────────────────────────────────────

func _build_main() -> void:
	var q: QuestLog = _run.quests
	var now: int = q.stage(_nf)
	_build_oath_main(q, now)
	return


## 새 이야기의 메인 (C-321): 끝낸 장 = 답 한 줄 · 지금 장 = 질문 + 단계 (✓ 끝 · ★ 지금 · · 열림 · ✕ 놓침 · 안 온 것은 ???) → 남은 일 → 등불의 단서
func _build_oath_main(q: QuestLog, now: int) -> void:
	var at_night: bool = not _nf.is_empty()
	var over: bool = now == 0
	var hidden_stages: int = 0
	for st in range(1, 6):
		var row: Dictionary = q.stage_row(st)
		var title: String = String(row.get("title", ""))
		if over or st < now:
			var past: VBoxContainer = _column(2)
			past.name = "JournalMain_%d" % st
			past.add_child(_line("✓", title, "끝", ROW, "soft", "good"))
			if String(row.answer) != "":
				past.add_child(_line(" ", String(row.answer), "", BODY, "soft"))
			_body.add_child(past)
			continue
		if st > now:
			hidden_stages += 1
			continue
		var card: VBoxContainer = _card(_body, false, "JournalMain_%d" % st)
		var grade: int = int(row.grade)
		card.add_child(_line("★", title, QuestRewards.skulls(grade) if grade > 0 else "", BIG, "ink", "star"))
		if st == 1:
			_build_opening(card)
			continue
		card.add_child(_label(String(row.question), ROW))
		var star: Dictionary = q.main_now(_nf, at_night)
		if bool(star.wait):
			card.add_child(_line("★", String(star.goal), "", BODY, "ink", "star"))
		var unknown: int = 0
		for sub: Dictionary in q.subs_of(st):
			var id: String = String(sub.id)
			var state: String = q.sub_state(id, _nf)
			if state == "later":
				unknown += 1
				continue
			var here: bool = id == String(star.id)
			var item: VBoxContainer = _card(card, here, "JournalSub_" + id, 8.0)
			item.add_theme_constant_override("separation", 2)
			item.add_child(_line({"done": "✓", "closed": "✕"}.get(state, "★" if here else "·"), String(sub.title), {"done": "끝", "closed": "놓침"}.get(state, q.sub_progress(id, _nf)),
				ROW, "ink" if here else "soft", "good" if state == "done" else ("star" if here else "soft")))
			if state == "open":
				item.add_child(_line(" ", q.sub_goal(sub, _nf, at_night), "", BODY, "ink" if here else "soft"))
		if unknown > 0:
			card.add_child(_line("·", "아직 ??? %d개" % unknown, "", BODY, "soft"))
		if String(row.unique) != "":
			card.add_child(_field("보상", "%s\n%s" % [QuestRewards.text(grade), String(row.unique)]))
	if hidden_stages > 0:
		_body.add_child(_line("·", "다음 이야기 %d개는 아직 ???" % hidden_stages, "", BODY, "soft"))
	var left: Array[Dictionary] = q.main_leftovers(_nf, at_night)
	if not left.is_empty():
		var box: VBoxContainer = _card(_body, false, "JournalLeft")
		box.add_child(_label("남은 일", ROW))
		for l: Dictionary in left:
			box.add_child(_line("·", String(l.title), String(l.progress), BODY))
			box.add_child(_line(" ", String(l.goal), "", BODY, "soft"))
	_build_lost()
	var words: Array[String] = LieThread.journal(_run)
	if not words.is_empty():
		var said: VBoxContainer = _card(_body, false, "JournalSaid")
		said.add_child(_label("내가 한 말", ROW))
		for text: String in words:
			said.add_child(_line("·", text, "", BODY))
	var clues: Array[String] = q.lamp_clues(_nf)
	if not clues.is_empty():
		var lamp: VBoxContainer = _card(_body, false, "JournalLamp")
		lamp.add_child(_label("등불의 단서", ROW))
		for text: String in clues:
			lamp.add_child(_line("·", text, "", BODY))


## 「그날 밤 잃은 것」 네 칸 (BloodReturn): 되찾은 것은 켜진 등 · 준 이, 아직인 것은 꺼진 등
func _build_lost() -> void:
	var slots: Array[Dictionary] = LostPowers.lost(_run)
	var back: int = slots.filter(func(s: Dictionary) -> bool: return bool(s.lit)).size()
	var card: VBoxContainer = _card(_body, false, "JournalLost")
	card.add_child(_line("", "그날 밤 잃은 것", "%d / %d" % [back, slots.size()], ROW))
	card.add_child(_label("약속은 힘을 돌려주고, 강적의 심장은 힘을 바꾼다.", BODY, "soft"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	for s: Dictionary in slots:
		var box: VBoxContainer = _card(row, bool(s.lit), "JournalLost_" + String(s.at), 8.0)
		var lamp := TextureRect.new()
		lamp.texture = PixelArt.texture("ui", "lamp_mark") if bool(s.lit) else PixelArt.texture("battle/ui", "lamp_dead")
		lamp.custom_minimum_size = Vector2(0, 44)
		lamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lamp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lamp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		box.add_child(lamp)
		for part: Array in [[String(s.name), ROW, "ink" if bool(s.lit) else "soft"], [String(s.from) if bool(s.lit) else "아직 꺼져 있다", TAG, "soft"]]:
			var l: Label = _label(part[0], part[1], part[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(l)


## 서장 (지금 단계를 맨 위에 크게 → 장마다 남은 단계). 끝낸 단계는 접어 두고 버튼으로 펼침
func _build_opening(card: VBoxContainer) -> void:
	var cur: Dictionary = _run.opening.current(false)
	if not cur.is_empty():
		var now_box: VBoxContainer = _card(card, true, "JournalNow")
		now_box.add_theme_constant_override("separation", 2)
		now_box.add_child(_short("지금 할 일", TAG, "soft"))
		now_box.add_child(_label(String(cur.goal), BIG))
		if String(cur.get("reward_text", "")) != "":
			now_box.add_child(_label("보상  " + String(cur.reward_text), BODY, "soft"))
	var steps: Array[Dictionary] = OpeningQuest.steps()
	var past_total: int = steps.filter(func(s: Dictionary) -> bool: return _run.opening.is_done(String(s.id))).size()
	if past_total > 0:
		var fold := Button.new()
		fold.name = "JournalPast"
		fold.text = "끝낸 단계 접기" if show_past else "끝낸 단계 %d개 보기" % past_total
		fold.focus_mode = Control.FOCUS_NONE
		fold.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		fold.add_theme_font_size_override("font_size", TAG)
		_style_button(fold)
		fold.pressed.connect(func() -> void:
			show_past = not show_past
			rebuild())
		card.add_child(fold)
	for chapter in range(1, OpeningQuest.table().chapters.size() + 1):
		var all: Array[Dictionary] = steps.filter(func(s: Dictionary) -> bool: return int(s.chapter) == chapter)
		var ends: int = all.filter(func(s: Dictionary) -> bool: return _run.opening.is_done(String(s.id))).size()
		card.add_child(HSeparator.new())
		card.add_child(_line("", OpeningQuest.chapter_title(chapter), "%d / %d" % [ends, all.size()], ROW))
		var grid := GridContainer.new()  # 짧은 제목들이라 두 줄로 나란히
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 4)
		card.add_child(grid)
		for s: Dictionary in all:
			var ok: bool = _run.opening.is_done(String(s.id))
			if ok and not show_past:
				continue
			var here: bool = String(s.id) == String(cur.get("id", ""))
			grid.add_child(_line("✓" if ok else ("★" if here else "·"), String(s.title), "", BODY, "ink" if here else "soft", "good" if ok else ("star" if here else "soft")))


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
	var found: int = rows.filter(func(r: Dictionary) -> bool: return String(r.state) != "unknown").size()
	var held: Dictionary = NightMapLogic.held_counts(load(RunState.FRONTIER_MAP), all_flags)  # 확보한 길 (C-174 ④)
	var road: VBoxContainer = _card(_body, false, "JournalHeld")
	(road.get_parent() as Control).visible = not near
	road.add_child(_label("확보한 길", BIG))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 6)
	road.add_child(grid)
	for realm: String in NightMapData.REALMS:
		var n: Array = held.get(realm, [0, 0])
		grid.add_child(_line("", String(NightMapData.REALMS[realm].short), "%d / %d" % [int(n[0]), int(n[1])]))
	var card: VBoxContainer = _card(_body)
	card.add_child(_line("", "숨은 자리", "%d / %d 찾음" % [found, rows.size()], BIG))
	if not near:
		card.add_child(_label("마을 소문 · 길 끝 · 길 잃은 사람 · 박쥐 · 동료가 단서를 줍니다", BODY, "soft"))
	for row: Dictionary in rows:
		var item: VBoxContainer = _column(2)
		item.name = "JournalHidden_" + String(row.id)
		var state: String = String(row.state)
		if state == "unknown":
			item.add_child(_line("?", "아직 모르는 곳", "", ROW, "soft"))
		else:
			var place: String = "%s · %d띠" % [String(((NightMapData.REALMS as Dictionary).get(String(row.realm), {}) as Dictionary).get("short", "")), int(row.band)]
			item.add_child(_line("✓" if state == "cleared" else "?", String(row.name), place, ROW, "ink", "good" if state == "cleared" else "grape"))
			if state == "known" and String(row.lock) != "":
				item.add_child(_line(" ", String(row.lock), "", BODY, "soft"))
		card.add_child(HSeparator.new())
		card.add_child(item)


# ── 서브 · 끝낸 것 ────────────────────────────────────

## 갈래 그림 (C-239): 밤 조우 = 밤 지도의 사냥 메달 (24×26, 늘이지 않음). 그림이 없는 갈래는 null (글자 아이콘)
static func branch_art(id: String) -> Texture2D:
	return NightMapArt.medal("battle") if id == "night" else null


func _build_sides(ended: bool) -> void:
	var q: QuestLog = _run.quests
	var ids: Array[String] = q.ended_ids() if ended else q.active_ids()
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 4)
	chips.add_theme_constant_override("v_separation", 4)
	_body.add_child(chips)
	for id: String in [""] + QuestLog.BRANCHES:
		var n: int = ids.filter(func(s: String) -> bool: return id == "" or String(q.info(s).get("branch", "")) == id).size()
		var chip := Button.new()
		chip.name = "JournalChip_" + (id if id != "" else "all")
		var art: Texture2D = branch_art(id)
		chip.text = ("전체" if id == "" else (QuestLog.BRANCH_NAMES[id] if art != null else "%s %s" % [QuestLog.BRANCH_ICONS[id], QuestLog.BRANCH_NAMES[id]])) + " %d" % n
		if art != null:
			chip.icon = art
			chip.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.45))
		chip.toggle_mode = true
		chip.button_pressed = branch == id
		chip.focus_mode = Control.FOCUS_NONE
		chip.disabled = n == 0 and id != "" and id != branch  # 빈 갈래는 흐리게
		chip.add_theme_font_size_override("font_size", TAG)
		_style_button(chip)
		chip.pressed.connect(pick_branch.bind(id))
		chips.add_child(chip)
	var tall: float = 0.0  # 그림이 든 칩이 조금 높음 → 칩 높이를 모두 같게
	for chip: Control in chips.get_children():
		tall = maxf(tall, chip.get_combined_minimum_size().y)
	for chip: Control in chips.get_children():
		chip.custom_minimum_size.y = tall
	var shown: Array[String] = ids.filter(func(s: String) -> bool: return branch == "" or String(q.info(s).get("branch", "")) == branch)
	if picked != "" and not shown.has(picked):
		picked = ""
	if picked == "" and not shown.is_empty() and not ended:
		picked = shown[0]
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 12)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	var list: VBoxContainer = _column(4)
	list.size_flags_horizontal = Control.SIZE_FILL
	list.custom_minimum_size = Vector2(290, 0)
	split.add_child(list)
	if shown.is_empty():
		list.add_child(_label("아직 없어요." if not ended else "끝낸 이야기가 없어요.", BODY, "soft"))
	for id: String in shown:
		list.add_child(_side_row(q.info(id), ended))
	if picked != "":
		split.add_child(_detail(picked, ended))
	elif not shown.is_empty():
		var hint: Label = _label("왼쪽에서 하나를 누르면 자세히 볼 수 있어요.", BODY, "soft")
		hint.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		split.add_child(hint)
	if not ended:
		_build_stories()
	if not ended and not q.rumors.is_empty():
		var talk: VBoxContainer = _card(_body, false, "JournalRumors")
		talk.add_child(_label("소문", ROW))
		for rumor in q.rumors:
			talk.add_child(_line("·", String(rumor)))


## 왼쪽 목록 한 줄: 갈래 아이콘 · 이름 · 오른쪽 진행 (끝낸 것은 끝난 까닭과 날). 고른 줄 = 노란 칸
func _side_row(i: Dictionary, ended: bool) -> Button:
	var id: String = String(i.id)
	var st: String = String(i.status)
	var b := Button.new()
	b.name = "JournalSide_" + id
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.button_pressed = id == picked
	b.custom_minimum_size = Vector2(0, 34)
	b.tooltip_text = String(i.title)
	_style_button(b)
	b.pressed.connect(pick.bind(id))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8.0
	row.offset_right = -8.0
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	var art: Texture2D = branch_art(String(i.branch))
	if art != null:  # 사냥 메달 (C-239)
		var pic := TextureRect.new()
		pic.name = "SideArt"
		pic.texture = art
		pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.modulate.a = 1.0 if not ended or st == "done" else 0.6
		row.add_child(pic)
	var title: Label = _short(String(i.title) if art != null else "%s %s" % [QuestLog.BRANCH_ICONS.get(String(i.branch), ""), String(i.title)], ROW, "ink" if not ended or st == "done" else "soft")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(title)
	var right: String = ("📍 " if bool(i.pinned) else "") + String(i.progress)
	if ended:
		right = "%s · %d일" % [QuestLog.END_NAMES.get(st, st), int(i.end_day)]
	if right != "":
		row.add_child(_short(right, TAG, "good" if ended and st == "done" else "soft"))
	return b


## 동료 사연 (C-203 4-3): ✦ 👤 「사연 · 이름」 줄 + 낮 준비 버튼 · ★3 사연의 갈래 고르기 (한 번 정하면 못 바꿈)
func _build_stories() -> void:
	var rows: Array[Dictionary] = _run.stories.journal()
	if rows.is_empty():
		return
	var box: VBoxContainer = _column(8)
	box.name = "Stories"
	_body.add_child(box)
	for row: Dictionary in rows:
		var id: String = String(row.id)
		var story: StoryData = StoryQuests.find(id)
		var card: VBoxContainer = _card(box)
		var title: Label = _label(String(row.title), ROW)
		title.name = "Story_" + id
		card.add_child(title)
		card.add_child(_label(String(row.line)))
		card.add_child(_label(String(row.tale), BODY, "soft"))
		match _run.stories.status(id):
			StoryQuests.OPEN:
				var prep := Button.new()
				prep.name = "StoryPrep_" + id
				prep.text = "준비한다: " + story.prep_text
				prep.focus_mode = Control.FOCUS_NONE
				prep.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				prep.add_theme_font_size_override("font_size", BODY)
				_style_button(prep)
				var block: String = _run.stories.prep_block(id)
				prep.disabled = block != ""
				prep.tooltip_text = block
				prep.pressed.connect(func() -> void:
					_run.stories.do_prep(id)
					rebuild())
				card.add_child(prep)
			StoryQuests.WON:
				for pick_id: String in ["a", "b"]:
					var choice := Button.new()
					choice.name = "StoryPick_%s_%s" % [id, pick_id]
					choice.text = "%s — %s" % [story.a_name if pick_id == "a" else story.b_name, story.a_text if pick_id == "a" else story.b_text]
					choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
					choice.focus_mode = Control.FOCUS_NONE
					choice.add_theme_font_size_override("font_size", BODY)
					_style_button(choice)
					choice.pressed.connect(func() -> void:
						_run.stories.choose(id, pick_id)
						rebuild())
					card.add_child(choice)


func _detail(id: String, ended: bool) -> Control:
	var q: QuestLog = _run.quests
	var i: Dictionary = q.info(id)
	var panel := PanelContainer.new()
	panel.name = "JournalDetail"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	panel.add_theme_stylebox_override("panel", _box_style(false, 12.0))
	var box: VBoxContainer = _column(8)
	panel.add_child(box)
	box.add_child(_line("", String(i.title), QuestRewards.skulls(int(i.get("grade", 1))), BIG))
	if String(i.get("story", "")) != "":
		box.add_child(_label(String(i.story), BODY, "soft"))
	box.add_child(HSeparator.new())
	var steps: Array = i.get("steps", [])
	var now: int = int(i.step)
	var finished: bool = String(i.status) == "done"
	var count: String = String(i.progress).get_slice(" ", String(i.progress).get_slice_count(" ") - 1)  # 「흔적 1/3」 → 「1/3」
	for k in steps.size():
		if k > now and not finished:
			box.add_child(_line("·", "???", "", BODY, "soft"))
			continue
		var past: bool = k < now or finished
		var text: String = String(steps[k])
		if past:
			text = text.replace("n/3", "3/3")
		elif count.ends_with("/3"):  # 단계 글의 n 자리에 지금 수
			text = text.replace("n/3", count)
		if past or ended:
			box.add_child(_line("✓" if past else "·", text, "", BODY, "soft", "good" if past else "soft"))
		else:
			_card(box, true, "", 8.0).add_child(_line("★", text, "", ROW, "ink", "star"))
	box.add_child(HSeparator.new())
	if String(i.get("where", "")) != "":
		box.add_child(_field("어디서", String(i.where)))
	box.add_child(_field("보상", QuestRewards.text(int(i.get("grade", 1))) + ("\n" + String(i.unique) if String(i.get("unique", "")) != "" else "")))
	if String(i.get("note", "")) != "":
		box.add_child(_field("남은 말", String(i.note)))
	if ended:
		return panel
	var row := HBoxContainer.new()
	box.add_child(row)
	var pin := Button.new()
	pin.name = "JournalPin"
	pin.text = "고정 풀기" if bool(i.pinned) else "할 일 상자에 고정"
	var full: bool = not bool(i.pinned) and q.pinned_ids().size() >= QuestLog.PIN_MAX
	pin.disabled = full
	pin.tooltip_text = "할 일 상자엔 %d개까지 고정할 수 있어요" % QuestLog.PIN_MAX if full else ""
	pin.pressed.connect(func() -> void:
		var said: String = q.pin(id, not bool(i.pinned))
		changed.emit()
		rebuild()
		_say(said))
	pin.add_theme_font_size_override("font_size", BODY)
	_style_button(pin)
	row.add_child(pin)
	if String(i.branch) in ["board", "recruit"]:
		var give := Button.new()
		give.name = "JournalGiveUp"
		give.text = "포기"
		give.tooltip_text = "포기하면 그 쪽지는 다시 붙지 않아요" + (" · 그 사람은 떠나요" if String(i.branch) == "recruit" else "")
		give.pressed.connect(func() -> void:
			ConfirmBox.ask("%s 포기할까요?" % BattleTypes.josa("「%s」" % String(i.title), "을", "를"), [give.tooltip_text], func() -> void:
				var said: String = q.give_up(id)
				changed.emit()
				rebuild()
				_say(said)))
		give.add_theme_font_size_override("font_size", BODY)
		_style_button(give)
		row.add_child(give)
	return panel
