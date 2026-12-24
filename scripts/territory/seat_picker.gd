class_name SeatPicker
extends PanelContainer
## 칸 「+」 목록 (C-065): 건물 창 옆에 붙어 뜨는 영지민 · 동료 목록. 줄을 누르면 그 칸에 앉음.
## kind "hands" = 영지민 칸 (빈 칸이 남으면 열린 채, swap_id가 있으면 그 사람과 바꾸고 닫힘 C-282) · "home" = 집 빈자리 (C-204, 같은 방식) · "supervise" = 감독 칸 (동료만, 고르면 닫힘)
## 웹으로 치면 드롭다운 대신 옆에 붙는 사이드 시트. 시계는 멈추지 않음 (건물 창과 같음)

const WIDTH: float = 240.0  # 제목 「누구를 앉힐까요? (빈 칸 n)」이 한 줄에 들어감
const SWAP_WIDTH: float = 276.0  # 바꾸기 제목 「누구를 앉힐까요? (그레타 대신)」 (C-282)
const GAP: float = 6.0
const ROW_HEIGHT: float = 30.0
## 피로 4단계 색 (쌩쌩 · 지침 · 녹초 · 쓰러지기 직전)
const FATIGUE_COLORS: Array[Color] = [Color("5fae52"), Color("e0a52a"), Color("ec7f30"), Color("d23c3c")]
const FATIGUE_TEXT: Array[String] = ["쌩쌩", "지침", "녹초", "쓰러지기 직전"]
const DIM: Color = CozyTheme.INK2
## 쉬는 사람 (앉은 칸 없음) 꼬리표 · 줄 바탕 (C-116)
const REST_COLOR: Color = CozyTheme.LEAF
const REST_BG: Color = CozyTheme.MINT

var scene: Node
var uid: int = 0
var kind: String = ""
## 바꿀 사람 id (0 = 빈 칸 앉히기, C-282)
var swap_id: int = 0
## 「지금: 한스」 줄 (바꾸기일 때만). PickerRows 밖: 안내 고리가 PickerRows의 줄을 고를 수 있는 사람으로 셈
var _current: HBoxContainer
var _rows: VBoxContainer
var _title: Label
var _sort: MenuButton
var _scroll: ScrollContainer


## 지금 그려 둔 목록의 내용 (같으면 다시 안 그림)
var _drawn: String = ""


func _init(p_scene: Node) -> void:
	scene = p_scene
	name = "SeatPicker"
	top_level = true  # 건물 창 옆 자리를 직접 정함 (컨테이너 배치 밖)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = CozyTheme.theme()  # 건물 창과 같은 밝은 종이 (C-216)
	add_theme_stylebox_override("panel", CozyTheme.window(6.0))
	var inner := VBoxContainer.new()
	add_child(inner)
	var head := HBoxContainer.new()
	inner.add_child(head)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS  # 한 줄로 (줄바꿈이면 처음 열 때 높이를 크게 잘못 잼)
	_title.add_theme_font_size_override("font_size", 13)
	head.add_child(_title)
	_sort = MenuButton.new()
	_sort.name = "SortButton"
	_sort.icon = load("res://assets/icons/arrows-sort.svg")
	_sort.expand_icon = true
	_sort.custom_minimum_size = Vector2(24, 24)
	_sort.flat = true
	_sort.focus_mode = Control.FOCUS_NONE
	CozyTheme.ink_button(_sort, true)
	head.add_child(_sort)
	var popup: PopupMenu = _sort.get_popup()
	for i in ResidentBook.PICK_SORTS.size():
		popup.add_radio_check_item(String(ResidentBook.PICK_SORT_TEXT[ResidentBook.PICK_SORTS[i]]), i)
	popup.id_pressed.connect(func(id: int) -> void: set_sort(ResidentBook.PICK_SORTS[id]))
	var close := Button.new()
	close.name = "PickerClose"
	close.text = "✕"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = "닫기 (Esc)"
	close.pressed.connect(func() -> void: hide_list())
	head.add_child(close)
	_current = HBoxContainer.new()
	_current.name = "CurrentRow"
	_current.visible = false
	inner.add_child(_current)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL  # 창 아래까지 채움
	inner.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.name = "PickerRows"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 2)
	_scroll.add_child(_rows)


func is_open() -> bool:
	return visible and uid != 0


func open(p_uid: int, p_kind: String, p_swap_id: int = 0) -> void:
	uid = p_uid
	kind = p_kind
	swap_id = p_swap_id
	visible = true
	_drawn = ""
	rebuild()


func hide_list() -> void:
	uid = 0
	kind = ""
	swap_id = 0
	visible = false


## 정렬 바꾸기 (기억 · 저장: TerritoryLogic.pick_sort)
func set_sort(sort: String) -> void:
	scene._t.pick_sort = sort
	rebuild()


## 건물 창이 바뀌었으면 닫고, 아니면 다시 그림 (scene._refresh마다)
func rebuild() -> void:
	var t: TerritoryLogic = scene._t
	var b: Dictionary = t.by_uid(uid)
	if b.is_empty() or int(scene._selected_uid) != uid or bool(scene._day_done):
		hide_list()
		return
	_sort.visible = kind != "home"  # 집은 노숙하는 사람 → 기분이 많이 오르는 순
	var popup: PopupMenu = _sort.get_popup()
	for i in ResidentBook.PICK_SORTS.size():
		popup.set_item_checked(i, ResidentBook.PICK_SORTS[i] == t.pick_sort)
	_sort.tooltip_text = "정렬: %s" % ResidentBook.PICK_SORT_TEXT.get(t.pick_sort, "")
	var now: String = _signature(b)
	if now != "" and now == _drawn:  # 내용이 그대로면 줄을 다시 안 만듦: 누르는 중에 줄이 바뀌면 클릭이 사라짐
		_place.call_deferred()
		return
	_drawn = now
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	_current.visible = false
	if kind == "supervise":
		_fill_supervise(b)
	elif kind == "home":
		_fill_home(b)
	else:
		_fill_hands(b)
	_place.call_deferred()


## 지금 목록에 보일 내용 한 줄 ("" = 늘 다시 그림: 감독 목록)
func _signature(b: Dictionary) -> String:
	if kind == "supervise":
		return ""
	var t: TerritoryLogic = scene._t
	if kind == "home":
		var homes: Array = [uid, kind, t.home_beds(b) - t.book.living_in(uid)]
		for e in _home_list(b):
			homes.append([int(e.person.id), int(e.person.home), int(e.person.fatigue), int(e.mood)])
		return str(homes)
	var parts: Array = [uid, kind, t.pick_sort, t.book.free_seats(b), swap_id, int(t.book.by_id(swap_id).get("fatigue", -1)) if swap_id != 0 else -1]
	for p in t.book.pick_list(b, t.pick_sort):
		parts.append([int(p.id), int(p.get("work_pref", 0)), int(p.fatigue), t.book.pick_block_reason(p), roundi(t.book.work_power(p, b) * 100)])
	return str(parts)


func _fill_hands(b: Dictionary) -> void:
	var t: TerritoryLogic = scene._t
	var book: ResidentBook = t.book
	var old_p: Dictionary = book.by_id(swap_id) if swap_id != 0 else {}
	if swap_id != 0:  # 바꾸기 (C-282): 꽉 찬 칸에서도 열림
		if old_p.is_empty() or int(old_p.get("work_pref", 0)) != int(b.uid):
			hide_list()
			return
		_title.text = "누구를 앉힐까요? (%s 대신)" % old_p.name
		_fill_current(old_p, b)
	else:
		var free: int = book.free_seats(b)
		if free <= 0:  # 칸이 다 차면 닫힘
			hide_list()
			return
		_title.text = "누구를 앉힐까요? (빈 칸 %d)" % free
	var skill: String = String(ResidentBook.SKILL_FOR.get(b.id, ""))
	var list: Array[Dictionary] = book.pick_list(b, t.pick_sort)
	if list.is_empty():
		_empty("앉힐 사람이 없어요")
		return
	for p in list:
		var stars: int = int(p.skills.get(skill, 0)) if skill != "" else 0
		var where: String = ""
		if int(p.get("work_pref", 0)) != 0:
			var at: Dictionary = t.by_uid(int(p.get("work_pref", 0)))
			where = TerritoryLogic.building_data(at.id).display_name if not at.is_empty() else book.job_text(p)
		var reason: String = book.pick_block_reason(p)
		var tip: String = "피로 %d (%s) · 이 건물 효율 %d%%" % [int(p.fatigue), FATIGUE_TEXT[t.rules.fatigue_stage(int(p.fatigue))],
			roundi(book.work_power(p, b) * 100)]
		var resting: bool = int(p.get("work_pref", 0)) == 0  # 노는 사람 = 맨 위 (pick_list), 초록 「쉬는 중」 (C-116)
		var skill_name: String = String(book.table.skills.get(skill, skill)) if skill != "" else ""  # 이 건물 일 솜씨 이름 + 별 (C-258: 이름 옆 별과 헷갈리지 않게)
		var mark: String = ("%s %s" % [skill_name, "★".repeat(stars) if stars > 0 else "—"]).strip_edges()
		var rank: String = book.rank_label(p)
		var row: Button = _row("Pick_%d" % int(p.id), String(p.name), where, mark, int(p.fatigue),
			tip + ("\n" + reason if reason != "" else "") + ("\n%s: %s" % [rank, book.rank_tip(p)] if rank != "" else ""), reason != "", resting, "쉬는 중", rank)
		row.pressed.connect(func() -> void:
			if not old_p.is_empty():
				if book.swap_seat(old_p, p, b):
					scene._prompt.text = "%s: %s 대신 %s에 앉았어요." % [p.name, old_p.name, TerritoryLogic.building_data(b.id).display_name]
					hide_list()
			elif book.seat_from_list(p, b):
				scene._prompt.text = "%s: %s에 앉았어요." % [p.name, TerritoryLogic.building_data(b.id).display_name]
			scene._refresh())


## 바꾸기 목록 맨 위 (C-282): 「지금: 한스 ●」 [상태창] [빼기]
func _fill_current(p: Dictionary, b: Dictionary) -> void:
	for child in _current.get_children():
		_current.remove_child(child)
		child.queue_free()
	var who: Label = _text("지금: %s" % p.name, 12, CozyTheme.INK)
	who.clip_text = true
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_current.add_child(who)
	_current.add_child(_text("●", 12, FATIGUE_COLORS[scene._t.rules.fatigue_stage(int(p.fatigue))]))
	var status := _current_button("PickerStatus", "상태창")
	status.pressed.connect(func() -> void:
		hide_list()
		scene._select_person("p:%d" % int(p.id)))
	var out := _current_button("PickerUnseat", "빼기")
	out.pressed.connect(func() -> void:
		hide_list()
		scene.unseat_hand(p, b))
	_current.visible = true


func _current_button(node_name: String, text: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 11)
	_current.add_child(button)
	return button


## 이 집에 들일 수 있는 영지민 (C-204): 노숙하는 사람 먼저, 그다음 기분이 많이 오르는 순. [{person, mood, reasons}]
func _home_list(b: Dictionary) -> Array[Dictionary]:
	var book: ResidentBook = scene._t.book
	var list: Array[Dictionary] = []
	for p in book.people:
		if int(p.home) == int(b.uid):
			continue
		var preview: Dictionary = book.home_mood_preview(p, int(b.uid))
		list.append({"person": p, "mood": int(preview.mood), "reasons": preview.reasons})
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var out_x: bool = int(x.person.home) == 0
		var out_y: bool = int(y.person.home) == 0
		if out_x != out_y:
			return out_x
		return int(x.mood) > int(y.mood) if int(x.mood) != int(y.mood) else int(x.person.id) < int(y.person.id))
	return list


func _fill_home(b: Dictionary) -> void:
	var t: TerritoryLogic = scene._t
	var free: int = t.home_beds(b) - t.book.living_in(int(b.uid))
	if free <= 0:  # 다 차면 닫힘
		hide_list()
		return
	_title.text = "누구를 들일까요? (빈자리 %d)" % free
	var list: Array[Dictionary] = _home_list(b)
	if list.is_empty():
		_empty("들일 사람이 없어요")
		return
	for e in list:
		var p: Dictionary = e.person
		var homeless: bool = int(p.home) == 0
		var tip: String = "피로 %d (%s) · 이 집으로 오면 기분 %+d" % [int(p.fatigue), FATIGUE_TEXT[t.rules.fatigue_stage(int(p.fatigue))], int(e.mood)]
		if not (e.reasons as Array).is_empty():
			tip += "\n" + ", ".join(e.reasons)
		var rank: String = t.book.rank_label(p)
		var row: Button = _row("Pick_%d" % int(p.id), String(p.name), "" if homeless else t.home_name(t.by_uid(int(p.home))), "기분 %+d" % int(e.mood), int(p.fatigue),
			tip + ("\n%s: %s" % [rank, t.book.rank_tip(p)] if rank != "" else ""), false, homeless, "노숙 중", rank)
		row.pressed.connect(func() -> void:
			if t.book.set_home(p, int(b.uid)):
				scene._prompt.text = "%s: %s에 들어갔어요." % [p.name, t.home_name(b)]
				for line in t.life.take_notes():  # ♥ 둘이 같은 집이 됨 (C-256)
					scene._log(line)
			scene._refresh())


func _fill_supervise(b: Dictionary) -> void:
	var t: TerritoryLogic = scene._t
	_title.text = "누가 감독할까요?"
	var roster: Dictionary = scene._run.companion_roster()
	var names: Dictionary = {}
	for unit_id: String in t.companions:
		names[unit_id] = roster[unit_id].display_name if roster.has(unit_id) else unit_id
	var ids: Array[String] = t.supervise_list(b, t.pick_sort, names)
	if ids.is_empty():
		_empty("감독할 동료가 없어요")
		return
	for unit_id in ids:
		var info: Dictionary = t.companions[unit_id]
		if t.sup_star(unit_id) >= 5 and not t.sup_fits(unit_id, String(b.id)):
			continue  # ★5는 그 건물 전용: 다른 건물 목록엔 안 뜸 (C-099)
		var at: Dictionary = t.supervising(unit_id)
		var reason: String = t.assign_block_reason(unit_id, int(b.uid))
		var fatigue: int = int(info.get("fatigue", 0))
		var fits: bool = t.sup_fits(unit_id, String(b.id))
		var star: int = clampi(t.sup_star(unit_id), 1, 5)
		var bonus: float = t.rules.sup_fit_bonus[star - 1] if fits else t.rules.sup_other_bonus[star - 1]
		var traits: String = t.sup_trait_names(unit_id)
		var tip: String = "★%d · 피로 %d (%s) · %s효율 +%d%%%s" % [star, fatigue, FATIGUE_TEXT[t.rules.fatigue_stage(fatigue)], "맞는 건물: " if fits else "",
			roundi(bonus * 100), ("\n특성: " + traits) if traits != "" else ""]
		var row: Button = _row("Sup_" + unit_id, "%s %s" % [names[unit_id], "★".repeat(star)], "%s 감독 중 → 옮김" % TerritoryLogic.building_data(at.id).display_name if not at.is_empty() else "",
			"◎" if fits else "", fatigue, tip + ("\n" + reason if reason != "" else ""), reason != "")
		row.pressed.connect(func() -> void:
			if t.assign_block_reason(unit_id, int(b.uid)) == "":
				var from: Dictionary = t.supervising(unit_id)  # 한 동료 = 한 건물: 원래 건물에서 빠짐 (C-074 안내)
				var here: String = TerritoryLogic.building_data(b.id).display_name
				t.assign(unit_id, int(b.uid))
				scene._prompt.text = "%s: %s → %s 감독으로 옮겼어요" % [names[unit_id], TerritoryLogic.building_data(from.id).display_name, here] \
					if not from.is_empty() else "%s: %s 감독을 시작해요" % [names[unit_id], here]
				hide_list()  # 감독은 1명: 고르면 닫힘
			scene._refresh())


## 줄 하나: 이름 (+ 작은 회색 일터 · 초록 「쉬는 중」) · 솜씨 ★ (또는 ◎) · 피로 색 점. blocked면 흐리고 못 누름. resting이면 옅은 초록 바탕
func _row(row_name: String, who: String, where: String, mark: String, fatigue: int, tip: String, blocked: bool, resting: bool = false, rest_text: String = "쉬는 중", rank: String = "") -> Button:
	var t: TerritoryLogic = scene._t
	var button := Button.new()
	button.name = row_name
	button.custom_minimum_size = Vector2(0, ROW_HEIGHT)
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = tip
	button.disabled = blocked
	if blocked:
		button.modulate = Color(1, 1, 1, 0.45)
	var line := HBoxContainer.new()
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(line)
	var name_box := HBoxContainer.new()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(name_box)
	name_box.add_child(_text(who, 13, CozyTheme.INK))
	if rank != "":  # 이름 옆 「★3 숙련공」 (C-258): 안 자름
		var rank_mark: Label = _text(rank, 11, CozyTheme.WARN)
		rank_mark.name = "PickRank"
		name_box.add_child(rank_mark)
	if where != "":  # 있는 곳은 모자라면 말줄임
		var at: Label = _text(where, 10, DIM)
		at.clip_text = true
		at.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		at.custom_minimum_size.x = 12
		name_box.add_child(at)
	if resting:
		var tag: Label = _text(rest_text, 10, REST_COLOR)
		tag.name = "RestTag"
		name_box.add_child(tag)
		CozyTheme.style_button(button, REST_BG, 5.0)
	line.add_child(_text(mark, 12, CozyTheme.WARN))
	line.add_child(_text("●", 12, FATIGUE_COLORS[t.rules.fatigue_stage(fatigue)]))
	_rows.add_child(button)
	return button


func _text(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label


func _empty(text: String) -> void:
	_rows.add_child(_text(text, 12, DIM))


## 건물 창 오른쪽에 붙임 (자리가 모자라면 왼쪽). 높이는 건물 창과 같게, 줄이 많으면 스크롤
func _place() -> void:
	if not visible:
		return
	var width: float = SWAP_WIDTH if swap_id != 0 else WIDTH
	var panel: Control = scene._select_panel
	var rect: Rect2 = panel.get_global_rect()
	var screen: Vector2 = get_viewport_rect().size
	var x: float = rect.end.x + GAP
	if x + width > screen.x:
		x = rect.position.x - GAP - width
	var height: float = rect.size.y
	var dock: Control = scene._tabs.dock_panel if scene._tabs != null else null
	if dock != null and dock.is_visible_in_tree():  # 아래 건설 바 위까지만 (바와 옆으로 겹칠 때)
		var dock_r: Rect2 = dock.get_global_rect()
		if x < dock_r.end.x + GAP and x + width > dock_r.position.x - GAP:
			height = minf(height, screen.y - scene._tabs.bottom_space() - rect.position.y)
	var head_h: float = get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	_scroll.custom_minimum_size = Vector2(width - 12, maxf(height - head_h, ROW_HEIGHT * 2))
	global_position = Vector2(x, rect.position.y)
	size = Vector2(width, height)


## 목록 밖을 누르면 닫힘 (건물 창 다른 칸 「+」를 누르면 그 칸으로 다시 열림)
func _input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and not get_global_rect().has_point((event as InputEventMouseButton).position):
		hide_list()
