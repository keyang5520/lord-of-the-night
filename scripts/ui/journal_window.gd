class_name JournalWindow
extends Control
## 일지 창 (C-141 4장, screens.md): 탭 [메인] [서브] [끝낸 것] [숨은 자리]. J · 할 일 상자 「일지」 · ✦ 줄 클릭으로 엶, ✕ · Esc · J로 닫음.
## 메인 = 단계 1~5 (끝 ✓ · 지금 단계는 하위 단계까지 · 안 온 단계 ???), 서브 = 갈래 칩 7개 + 목록 + 오른쪽 자세히 (고정 · 포기), 끝낸 것 = 끝 · 포기 · 놓침 …, 숨은 자리 = 칸 6 (C-176) + 영지별 확보한 길 (C-174).
## 웹으로 치면 영지 · 밤 지도 위에 뜨는 모달 컴포넌트. 상태는 RunState.quests (QuestLog)가 원본이고, 창은 그리기만.

signal closed
## 고정 · 포기로 할 일 상자를 다시 그려야 할 때
signal changed

const GOLD: Color = Color(1.0, 0.82, 0.3)
const SILVER: Color = Color(0.85, 0.88, 0.95)
const GREY: Color = Color(1, 1, 1, 0.45)
const TABS: Array[String] = ["main", "sub", "done", "hidden"]
const TAB_NAMES: Dictionary = {"main": "메인", "sub": "서브", "done": "끝낸 것", "hidden": "숨은 자리"}

static var last_tab: String = "main"

var tab: String = "main"
## 서브 · 끝낸 것 탭의 갈래 칩 ("" = 전체)
var branch: String = ""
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
			close())
	add_child(dim)
	var view: Vector2 = size
	var box_size := Vector2(minf(720.0, view.x * 0.92), minf(500.0, view.y * 0.92))
	_panel = PanelContainer.new()
	_panel.name = "JournalPanel"
	_panel.position = (view - box_size) / 2.0
	_panel.size = box_size
	_panel.custom_minimum_size = box_size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.07, 0.09, 0.97)
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_content_margin_all(12)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	rebuild()


func _unhandled_key_input(event: InputEvent) -> void:
	if ConfirmBox.is_open():
		return
	if event.is_pressed() and not event.is_echo() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_journal")):
		get_viewport().set_input_as_handled()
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
	root.add_theme_constant_override("separation", 8)
	_panel.add_child(root)
	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.text = "일지"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var x := Button.new()
	x.name = "JournalClose"
	x.text = "✕"
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(close)
	head.add_child(x)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 4)
	root.add_child(_tabs)
	for id: String in TABS:
		var b := Button.new()
		b.name = "JournalTab_" + id
		b.text = TAB_NAMES[id] + (" (%d)" % _run.quests.active_ids().size() if id == "sub" else "")
		b.toggle_mode = true
		b.button_pressed = id == tab
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(show_tab.bind(id))
		_tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 4)
	scroll.add_child(_body)
	_note = Label.new()
	_note.name = "JournalNote"
	_note.add_theme_font_size_override("font_size", 12)
	_note.add_theme_color_override("font_color", Color(1.0, 0.65, 0.45))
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


func _label(text: String, size: int = 13, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


# ── 메인 ──────────────────────────────────────────────

func _build_main() -> void:
	var q: QuestLog = _run.quests
	var now: int = q.stage(_nf)
	var over: bool = now == 0
	for st in range(1, 6):
		var done: bool = over or st < now
		var row: Dictionary = q.stage_row(st)
		var name: String = String(row.get("title", "")) if st > 1 else String(RunState.MAIN_QUEST[0])
		if not done and st > now:
			_body.add_child(_label("%d. ???" % st, 14, GREY))
			continue
		var line := _label("%s %d. %s  %s" % ["✓" if done else "★", st, name, QuestRewards.skulls(int(row.get("grade", 0))) if int(row.get("grade", 0)) > 0 else ""], 14, GOLD if not done else Color(0.85, 0.75, 0.45))
		line.name = "JournalMain_%d" % st
		_body.add_child(line)
		if st == 1 and not done:  # 서장: 25단계 (지금 단계 ★)
			var cur: Dictionary = _run.opening.current(false)
			for s: Dictionary in OpeningQuest.steps():
				var mark: String = "✓" if _run.opening.is_done(String(s.id)) else ("★" if String(s.id) == String(cur.get("id", "")) else "·")
				_body.add_child(_label("    %s %s" % [mark, String(s.title)], 12, Color.WHITE if mark == "★" else GREY))
			continue
		if st == now and st > 1:
			_body.add_child(_label("    " + String(row.get("goal", "")), 12, Color(0.85, 0.8, 0.65)))
			var cur_sub: Dictionary = q.current_sub(_nf)
			for sub: Dictionary in q.subs_of(st):
				var ok: bool = q.sub_done(String(sub.id), _nf)
				var here: bool = String(sub.id) == String(cur_sub.get("id", ""))
				var prog: String = q.sub_progress(String(sub.id), _nf)
				var l := _label("    %s %s%s — %s" % ["✓" if ok else ("★" if here else "·"), String(sub.title), " " + prog if prog != "" and not ok else "", String(sub.goal)], 12, Color.WHITE if here else GREY)
				l.name = "JournalSub_" + String(sub.id)
				_body.add_child(l)
			if String(row.get("unique", "")) != "":
				_body.add_child(_label("    보상: %s + %s" % [QuestRewards.text(int(row.grade)), String(row.unique)], 12, Color(0.75, 0.9, 1.0)))


# ── 숨은 자리 (C-176) ─────────────────────────────────

## 칸 6개: 물음표 실루엣 → 단서를 얻으면 이름 · 띠 · 영지 (+ 여는 조건) → 깨면 금색
func _build_hidden() -> void:
	var all_flags: Dictionary = _run.field_flags.duplicate()
	all_flags.merge(_nf, true)
	var rows: Array[Dictionary] = NightMapLogic.hidden_rows(all_flags)
	var found: int = rows.filter(func(r: Dictionary) -> bool: return String(r.state) != "unknown").size()
	var held: Dictionary = NightMapLogic.held_counts(load(RunState.FRONTIER_MAP), all_flags)  # 확보한 길 (C-174 ④)
	var parts: PackedStringArray = []
	for realm: String in NightMapData.REALMS:
		var n: Array = held.get(realm, [0, 0])
		parts.append("%s %d / %d" % [String(NightMapData.REALMS[realm].short), int(n[0]), int(n[1])])
	var held_line := _label("불 꺼진 땅 — " + " · ".join(parts), 12, Color(0.75, 0.85, 0.75))
	held_line.name = "JournalHeld"
	_body.add_child(held_line)
	_body.add_child(_label("찾은 숨은 자리 %d / %d — 마을 소문 · 길 끝 · 길 잃은 사람 · 박쥐가 단서를 줍니다" % [found, rows.size()], 12, Color(0.85, 0.8, 0.65)))
	for row: Dictionary in rows:
		var text: String = "?  ???"
		var color: Color = GREY
		match String(row.state):
			"known":
				text = "?  %s · %d띠 · %s%s" % [row.name, int(row.band), String(NightMapData.REALMS.get(String(row.realm), {}).get("short", "")), "  — " + String(row.lock) if String(row.lock) != "" else ""]
				color = Color(0.8, 0.65, 1.0)
			"cleared":
				text = "✓  %s · %d띠 · %s" % [row.name, int(row.band), String(NightMapData.REALMS.get(String(row.realm), {}).get("short", ""))]
				color = GOLD
		var l := _label(text, 13, color)
		l.name = "JournalHidden_" + String(row.id)
		_body.add_child(l)


# ── 서브 · 끝낸 것 ────────────────────────────────────

func _build_sides(ended: bool) -> void:
	var q: QuestLog = _run.quests
	var ids: Array[String] = q.ended_ids() if ended else q.active_ids()
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 4)
	_body.add_child(chips)
	for id: String in [""] + QuestLog.BRANCHES:
		var n: int = ids.filter(func(s: String) -> bool: return id == "" or String(q.info(s).get("branch", "")) == id).size()
		var chip := Button.new()
		chip.name = "JournalChip_" + (id if id != "" else "all")
		chip.text = ("전체" if id == "" else "%s %s" % [QuestLog.BRANCH_ICONS[id], QuestLog.BRANCH_NAMES[id]]) + " %d" % n
		chip.toggle_mode = true
		chip.button_pressed = branch == id
		chip.focus_mode = Control.FOCUS_NONE
		chip.add_theme_font_size_override("font_size", 12)
		chip.pressed.connect(pick_branch.bind(id))
		chips.add_child(chip)
	var shown: Array[String] = ids.filter(func(s: String) -> bool: return branch == "" or String(q.info(s).get("branch", "")) == branch)
	if picked != "" and not shown.has(picked):
		picked = ""
	if picked == "" and not shown.is_empty() and not ended:
		picked = shown[0]
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 10)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(split)
	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(300, 0)
	list.add_theme_constant_override("separation", 2)
	split.add_child(list)
	if shown.is_empty():
		list.add_child(_label("아직 없어요." if not ended else "끝낸 이야기가 없어요.", 13, GREY))
	for id: String in shown:
		var i: Dictionary = q.info(id)
		var b := Button.new()
		b.name = "JournalSide_" + id
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		if ended:
			var st: String = String(i.status)
			b.text = "%s %s %s — %s %d일" % ["✓" if st == "done" else "·", QuestLog.BRANCH_ICONS.get(String(i.branch), ""), String(i.title), QuestLog.END_NAMES.get(st, st), int(i.end_day)]
			b.add_theme_color_override("font_color", GOLD if st == "done" else GREY)
		else:
			b.text = "%s%s %s%s" % ["📍" if bool(i.pinned) else "", QuestLog.BRANCH_ICONS.get(String(i.branch), ""), String(i.title), "  (%s)" % String(i.progress) if String(i.progress) != "" else ""]
			b.add_theme_color_override("font_color", SILVER if id != picked else GOLD)
		b.pressed.connect(pick.bind(id))
		list.add_child(b)
	if picked != "":
		split.add_child(_detail(picked, ended))
	if not ended:
		_build_stories()
	if not ended and not q.rumors.is_empty():
		_body.add_child(_label("소문: " + " · ".join(q.rumors), 12, Color(0.75, 0.7, 0.9)))


## 동료 사연 (C-203 4-3): ✦ 👤 「사연 · 이름」 줄 + 낮 준비 버튼 · ★3 사연의 갈래 고르기 (한 번 정하면 못 바꿈)
func _build_stories() -> void:
	if not _run.dark_growth():
		return
	var rows: Array[Dictionary] = _run.stories.journal()
	if rows.is_empty():
		return
	var box := VBoxContainer.new()
	box.name = "Stories"
	box.add_theme_constant_override("separation", 2)
	_body.add_child(box)
	for row: Dictionary in rows:
		var id: String = String(row.id)
		var story: StoryData = StoryQuests.find(id)
		var title: Label = _label("%s — %s" % [String(row.title), String(row.line)], 13, GOLD)
		title.name = "Story_" + id
		box.add_child(title)
		box.add_child(_label(String(row.tale), 12, GREY))
		match _run.stories.status(id):
			StoryQuests.OPEN:
				var prep := Button.new()
				prep.name = "StoryPrep_" + id
				prep.text = "준비한다: " + story.prep_text
				prep.focus_mode = Control.FOCUS_NONE
				prep.add_theme_font_size_override("font_size", 12)
				var block: String = _run.stories.prep_block(id)
				prep.disabled = block != ""
				prep.tooltip_text = block
				prep.pressed.connect(func() -> void:
					_run.stories.do_prep(id)
					rebuild())
				box.add_child(prep)
			StoryQuests.WON:
				for pick_id: String in ["a", "b"]:
					var choice := Button.new()
					choice.name = "StoryPick_%s_%s" % [id, pick_id]
					choice.text = "%s — %s" % [story.a_name if pick_id == "a" else story.b_name, story.a_text if pick_id == "a" else story.b_text]
					choice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					choice.alignment = HORIZONTAL_ALIGNMENT_LEFT
					choice.focus_mode = Control.FOCUS_NONE
					choice.add_theme_font_size_override("font_size", 12)
					choice.pressed.connect(func() -> void:
						_run.stories.choose(id, pick_id)
						rebuild())
					box.add_child(choice)


func _detail(id: String, ended: bool) -> Control:
	var q: QuestLog = _run.quests
	var i: Dictionary = q.info(id)
	var box := VBoxContainer.new()
	box.name = "JournalDetail"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	box.add_child(_label("%s %s  %s" % [QuestLog.BRANCH_ICONS.get(String(i.branch), ""), String(i.title), QuestRewards.skulls(int(i.get("grade", 1)))], 15, GOLD))
	if String(i.get("story", "")) != "":
		box.add_child(_label(String(i.story), 12, Color(0.85, 0.8, 0.7)))
	var steps: Array = i.get("steps", [])
	var now: int = int(i.step)
	for k in steps.size():
		var mark: String = "✓" if k < now or String(i.status) == "done" else ("★" if k == now else "·")
		var text: String = String(steps[k]) if k <= now or String(i.status) == "done" else "???"
		box.add_child(_label("%s %s" % [mark, text], 12, Color.WHITE if mark == "★" else GREY))
	if String(i.get("where", "")) != "":
		box.add_child(_label("어디서: " + String(i.where), 12, Color(0.75, 0.9, 1.0)))
	box.add_child(_label("보상: %s%s" % [QuestRewards.text(int(i.get("grade", 1))), " + " + String(i.unique) if String(i.get("unique", "")) != "" else ""], 12, Color(0.75, 0.9, 1.0)))
	if String(i.get("note", "")) != "":
		box.add_child(_label(String(i.note), 12, GREY))
	if ended:
		return box
	var row := HBoxContainer.new()
	box.add_child(row)
	var pin := Button.new()
	pin.name = "JournalPin"
	pin.text = "고정 풀기" if bool(i.pinned) else "할 일 상자에 고정"
	var full: bool = not bool(i.pinned) and q.pinned_ids().size() >= QuestLog.PIN_MAX
	pin.disabled = full
	pin.tooltip_text = "할 일 상자엔 %d개까지 고정할 수 있어요" % QuestLog.PIN_MAX if full else ""
	pin.pressed.connect(func() -> void:
		_note.text = q.pin(id, not bool(i.pinned))
		changed.emit()
		rebuild())
	row.add_child(pin)
	if String(i.branch) in ["board", "recruit"]:
		var give := Button.new()
		give.name = "JournalGiveUp"
		give.text = "포기"
		give.tooltip_text = "포기하면 그 쪽지는 다시 붙지 않아요" + (" · 그 사람은 떠나요" if String(i.branch) == "recruit" else "")
		give.pressed.connect(func() -> void:
			ConfirmBox.ask("「%s」를 포기할까요?" % String(i.title), [give.tooltip_text], func() -> void:
				_note.text = q.give_up(id)
				changed.emit()
				rebuild()))
		row.add_child(give)
	return box
