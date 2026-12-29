class_name SeatPicker
extends PanelContainer
## 칸 「+」 목록 (C-065): 건물 창 옆에 붙어 뜨는 영지민 · 동료 목록. 줄을 누르면 그 칸에 앉음.
## kind "hands" = 영지민 칸 (빈 칸이 남으면 열린 채, swap_id가 있으면 그 사람과 바꾸고 닫힘 C-282) · "home" = 집 빈자리 (C-204, 같은 방식 · 바꾸기는 C-287) · "supervise" = 감독 칸 (동료만, 고르면 닫힘)
## 웹으로 치면 드롭다운 대신 옆에 붙는 사이드 시트. 시계는 멈추지 않음 (건물 창과 같음)

const WIDTH: float = 240.0  # 제목 「누구를 앉힐까요? (빈 칸 n)」이 한 줄에 들어감
const SWAP_WIDTH: float = 276.0  # 바꾸기 제목 「누구를 앉힐까요? (그레타 대신)」 (C-282)
const HOME_WIDTH: float = 300.0  # 집 목록 (「+」 · 바꾸기): 「한스 ♂ ♥ 그레타 ★3 노숙 중 기분 +5」 (C-301)
const SUPERVISE_WIDTH: float = 300.0  # 감독 목록: 「마르타 농장 감독 중 → 옮김 ◎ 식당 ★★★★」
const GAP: float = 6.0
const ROW_HEIGHT: float = 30.0
## 피로 4단계 색 (쌩쌩 · 지침 · 녹초 · 쓰러지기 직전)
const FATIGUE_COLORS: Array[Color] = [Color("5fae52"), Color("e0a52a"), Color("ec7f30"), Color("d23c3c")]
const FATIGUE_TEXT: Array[String] = ["쌩쌩", "지침", "녹초", "쓰러지기 직전"]
const DIM: Color = CozyTheme.INK2
## 쉬는 사람 (앉은 칸 없음) 꼬리표 · 줄 바탕 (C-116)
const REST_COLOR: Color = CozyTheme.LEAF
const REST_BG: Color = CozyTheme.MINT

var scene: TerritoryScene
var uid: int = 0
var kind: String = ""
## 바꿀 영지민 id (0 = 빈 칸 앉히기, C-282) · 바꿀 모험가 id (집에서만, C-287)
var swap_id: int = 0
var swap_hunter: String = ""
## 「지금: 한스」 줄 (바꾸기일 때만). PickerRows 밖: 안내 고리가 PickerRows의 줄을 고를 수 있는 사람으로 셈
var _current: HBoxContainer
var _rows: VBoxContainer
var _title: Label
var _sort: MenuButton
var _scroll: ScrollContainer


## 지금 그려 둔 목록의 내용 (같으면 다시 안 그림)
var _drawn: String = ""


func _init(p_scene: TerritoryScene) -> void:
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


## 바꾸기 목록인가 (빈 칸 「+」로 연 것이 아님)
func is_swap() -> bool:
	return swap_id != 0 or swap_hunter != ""


## 창 폭: 집 목록 · 감독 목록 · 일터 바꾸기 · 빈 칸 앉히기
func _width() -> float:
	if kind == "home":
		return HOME_WIDTH
	if kind == "supervise":
		return SUPERVISE_WIDTH
	return SWAP_WIDTH if is_swap() else WIDTH


## 바꿀 사람 (영지민 · 모험가). 없으면 {}
func _swap_who() -> Dictionary:
	if swap_hunter != "":
		for h: Dictionary in scene.terr.hunters:
			if String(h.id) == swap_hunter:
				return h
		return {}
	return scene.terr.book.by_id(swap_id) if swap_id != 0 else {}


func _fatigue_of(who: Dictionary) -> int:
	return int(scene.the_run.fatigue.get(String(who.id), 0)) if ResidentBook.is_hunter(who) else int(who.get("fatigue", 0))


func open(p_uid: int, p_kind: String, p_swap_id: int = 0, p_swap_hunter: String = "") -> void:
	uid = p_uid
	kind = p_kind
	swap_id = p_swap_id
	swap_hunter = p_swap_hunter
	visible = true
	_drawn = ""
	rebuild()


func hide_list() -> void:
	uid = 0
	kind = ""
	swap_id = 0
	swap_hunter = ""
	visible = false


## 정렬 바꾸기 (기억 · 저장: TerritoryLogic.pick_sort)
func set_sort(sort: String) -> void:
	scene.terr.pick_sort = sort
	rebuild()


## 건물 창이 바뀌었으면 닫고, 아니면 다시 그림 (scene._refresh마다)
func rebuild() -> void:
	var t: TerritoryLogic = scene.terr
	var b: Dictionary = t.by_uid(uid)
	if b.is_empty() or int(scene.selected_uid) != uid or bool(scene.day_done):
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
	var t: TerritoryLogic = scene.terr
	if kind == "home":
		var who: Dictionary = _swap_who()
		var homes: Array = [uid, kind, t.home_beds(b) - t.book.living_in(uid), swap_id, swap_hunter, _fatigue_of(who) if not who.is_empty() else -1, _home_mark(who), _bond_tip(who, uid)]
		for e in _home_list(b):
			homes.append([int(e.person.id), int(e.person.home), int(e.person.fatigue), int(e.mood), _heart(e.person, b), _bond_tip(e.person, uid)])
		return str(homes)
	var now_p: Dictionary = t.book.by_id(swap_id) if swap_id != 0 else {}
	var parts: Array = [uid, kind, t.pick_sort, t.book.free_seats(b), swap_id, int(now_p.get("fatigue", -1)), t.book.skill_mark(now_p, String(ResidentBook.SKILL_FOR.get(b.id, ""))) if not now_p.is_empty() else ""]
	for p in t.book.pick_list(b, t.pick_sort):
		parts.append([int(p.id), int(p.get("work_pref", 0)), int(p.fatigue), t.book.pick_block_reason(p), roundi(t.book.work_power(p, b) * 100)])
	return str(parts)


func _fill_hands(b: Dictionary) -> void:
	var t: TerritoryLogic = scene.terr
	var book: ResidentBook = t.book
	var old_p: Dictionary = book.by_id(swap_id) if swap_id != 0 else {}
	if swap_id != 0:  # 바꾸기 (C-282): 꽉 찬 칸에서도 열림
		if old_p.is_empty() or int(old_p.get("work_pref", 0)) != int(b.uid):
			hide_list()
			return
		_title.text = "누구를 앉힐까요? (%s 대신)" % old_p.name
		var power: String = " · 이 건물 효율 %d%%" % roundi(book.work_power(old_p, b) * 100)
		_fill_current(old_p, book.skill_mark(old_p, String(ResidentBook.SKILL_FOR.get(b.id, ""))), _current_tip(old_p, power), "PickerUnseat", "빼기", func() -> void: scene.unseat_hand(old_p, b))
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
		var stars: int = int((p.skills as Dictionary).get(skill, 0)) if skill != "" else 0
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
		if String(b.id) == "canteen" and book.has_trait(p, "chatty"):  # 빈 접시를 세어 말하는 요리사 (SecretLogic.cook_talk)
			mark += " · 수다쟁이"
		var rank: String = book.rank_label(p)
		var row: Button = _row("Pick_%d" % int(p.id), String(p.name), where, mark, int(p.fatigue),
			tip + ("\n" + reason if reason != "" else "") + ("\n%s: %s" % [rank, book.rank_tip(p)] if rank != "" else ""), reason != "", resting, "쉬는 중", rank)
		row.pressed.connect(func() -> void:
			if not old_p.is_empty():
				if book.swap_seat(old_p, p, b):
					scene.prompt.text = "%s: %s 대신 %s에 앉았어요." % [p.name, old_p.name, TerritoryLogic.building_data(b.id).display_name]
					hide_list()
			elif book.seat_from_list(p, b):
				scene.prompt.text = "%s: %s에 앉았어요." % [p.name, TerritoryLogic.building_data(b.id).display_name]
			scene.refresh())


## 집 「지금」 줄의 별 (C-300): 가장 높은 솜씨 「벌목 ★3」, 모험가는 모험가 별 「★2」
func _home_mark(who: Dictionary) -> String:
	if who.is_empty():
		return ""
	return "★%d" % int(who.get("star", 1)) if ResidentBook.is_hunter(who) else scene.terr.book.skill_mark(who)


## 「지금」 줄 이름 · 별의 툴팁 (C-300): 피로 + (일하는 칸) 효율, 솜씨가 있으면 품삯 줄
func _current_tip(who: Dictionary, more: String = "") -> String:
	var fatigue: int = _fatigue_of(who)
	var tip: String = "피로 %d (%s)%s" % [fatigue, FATIGUE_TEXT[scene.terr.rules.fatigue_stage(fatigue)], more]
	if not ResidentBook.is_hunter(who):
		var rank: String = scene.terr.book.rank_label(who)
		if rank != "":
			tip += "\n%s: %s" % [rank, scene.terr.book.rank_tip(who)]
	return tip


## 이 사람의 ♥ 상대 (C-256). 관계가 없거나 모험가면 {}
func _partner(who: Dictionary) -> Dictionary:
	var t: TerritoryLogic = scene.terr
	if t.life == null or who.is_empty() or ResidentBook.is_hunter(who):
		return {}
	var bond: Dictionary = t.life.bond_of(int(who.id))
	return t.book.by_id(int(bond.id)) if not bond.is_empty() else {}


## 이 집에 들이면 ♥ 상대와 같이 살게 되나: 상대가 이 집에 살고, 바꾸기로 밀려날 사람이 아님
func _joins_partner(p: Dictionary, b: Dictionary) -> bool:
	var other: Dictionary = _partner(p)
	if other.is_empty() or int(other.home) != int(b.uid):
		return false
	return swap_id == 0 or int(other.id) != swap_id


## 집 목록 줄의 하트 (C-301): 같이 살게 되면 「♥ 그레타」 · 상대가 다른 곳에 살면 「♥」 · 관계가 없으면 ""
func _heart(p: Dictionary, b: Dictionary) -> String:
	var other: Dictionary = _partner(p)
	if other.is_empty():
		return ""
	return "♥ %s" % other.name if _joins_partner(p, b) else "♥"


## 관계 한 줄 (C-301): 「♥ 그레타와 서로 좋아함 · 움막에 삶」. home_uid = 지금 보는 집. 관계가 없으면 ""
func _bond_tip(who: Dictionary, home_uid: int) -> String:
	var other: Dictionary = _partner(who)
	if other.is_empty():
		return ""
	var at: String = "노숙 중"
	if int(other.home) == home_uid:
		at = "이 집에 삶"
	elif int(other.home) != 0:
		at = "%s에 삶" % scene.terr.home_name(scene.terr.by_uid(int(other.home)))
	return "%s · %s" % [scene.terr.life.bond_text(who), at]


## 바꾸기 목록 맨 위 (C-282 · C-287 · C-300): 「지금: 한스 · 벌목 ★3 ●」 [상태창] + 둘째 버튼 ([빼기] · [내보내기]). out_text가 비면 [상태창]만 (모험가)
## 자리가 모자라면 이름만 말줄임. gender = 이름 뒤 「♂」 · 「♀」, heart = 그 뒤 「♥」 (집에서만, C-301)
func _fill_current(who: Dictionary, star: String, tip: String, out_name: String, out_text: String, on_out: Callable, heart: String = "", gender: String = "") -> void:
	for child in _current.get_children():
		_current.remove_child(child)
		child.queue_free()
	var label: Label = _text("지금: %s" % who.name, 13, CozyTheme.INK)
	label.name = "CurrentName"
	_current.add_child(label)
	var want: float = _elide(label)
	var sex: Label = _text(gender, 13, CozyTheme.INK)
	sex.name = "CurrentGender"
	sex.visible = gender != ""
	_current.add_child(sex)
	var love: Label = _text(heart, 13, CozyTheme.ROSE)
	love.name = "CurrentHeart"
	love.visible = heart != ""
	_current.add_child(love)
	var mark: Label = _text("· " + star if star != "" else "", 13, CozyTheme.WARN)
	mark.name = "CurrentStar"
	mark.visible = star != ""
	_current.add_child(mark)
	for l: Label in [label, sex, love, mark]:  # 툴팁이 뜨게
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.tooltip_text = tip
	_current.add_child(_text("●", 12, FATIGUE_COLORS[scene.terr.rules.fatigue_stage(_fatigue_of(who))]))
	var gap := Control.new()  # 남는 자리: 버튼을 오른쪽 끝으로
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_current.add_child(gap)
	var status := _current_button("PickerStatus", "상태창")
	status.pressed.connect(func() -> void:
		hide_list()
		if ResidentBook.is_hunter(who):
			scene.lord_menu.show_status(String(who.id))
		else:
			scene.select_person("p:%d" % int(who.id)))
	if out_text != "":
		var out := _current_button(out_name, out_text)
		out.pressed.connect(func() -> void:
			hide_list()
			on_out.call())
	_current.visible = true
	var room: float = _width() - 12.0 - _current.get_combined_minimum_size().x  # 이름 말고 남은 너비
	label.custom_minimum_size.x = clampf(want, 0.0, maxf(room, 0.0))


## 말줄임 라벨로 바꾸고, 다 보일 때의 너비를 돌려줌 (트리에 넣은 뒤에 부를 것)
func _elide(label: Label) -> float:
	var want: float = ceilf(label.get_minimum_size().x) + 1.0
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return want


## 영지민의 「♂」 · 「♀」. 성별 값이 없으면 (모험가) ""
func _gender(who: Dictionary) -> String:
	return String({"m": "♂", "f": "♀"}.get(who.get("gender", ""), ""))


func _current_button(node_name: String, text: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 13)
	_current.add_child(button)
	return button


## 이 집에 들일 수 있는 영지민 (C-204): 노숙하는 사람 먼저, 그다음 기분이 많이 오르는 순. [{person, mood, reasons, old_mood}]
## 바꾸기 (C-287)면 둘 다 옮긴 뒤의 기분으로 잼
func _home_list(b: Dictionary) -> Array[Dictionary]:
	var book: ResidentBook = scene.terr.book
	var who: Dictionary = _swap_who()
	var list: Array[Dictionary] = []
	for p in book.people:
		if int(p.home) == int(b.uid):
			continue
		var preview: Dictionary = book.home_mood_preview(p, int(b.uid)) if who.is_empty() else book.swap_home_preview(who, p, int(b.uid))
		list.append({"person": p, "mood": int(preview.mood), "reasons": preview.reasons, "old_mood": int(preview.get("old_mood", 0))})
	list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var out_x: bool = int(x.person.home) == 0
		var out_y: bool = int(y.person.home) == 0
		if out_x != out_y:
			return out_x
		return int(x.mood) > int(y.mood) if int(x.mood) != int(y.mood) else int(x.person.id) < int(y.person.id))
	return list


func _fill_home(b: Dictionary) -> void:
	var t: TerritoryLogic = scene.terr
	var who: Dictionary = _swap_who()
	if is_swap():  # 바꾸기 (C-287): 꽉 찬 집에서도 열림
		if who.is_empty() or int(who.get("home", 0)) != int(b.uid):
			hide_list()
			return
		_title.text = "누구를 들일까요? (%s 대신)" % who.name
		var bond_line: String = _bond_tip(who, int(b.uid))  # 짝을 떼어 놓는 것을 알 수 있게 (C-301)
		_fill_current(who, _home_mark(who), (bond_line + "\n" if bond_line != "" else "") + _current_tip(who), "PickerMoveOut", "" if ResidentBook.is_hunter(who) else "내보내기",
			func() -> void: scene.move_out(who, b), "♥" if bond_line != "" else "", _gender(who))
	else:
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
		var bond: String = _bond_tip(p, int(b.uid))
		if bond != "":  # 맨 앞에 ♥ 관계 (C-301)
			if _joins_partner(p, b) and t.life.bond_of(int(p.id)).kind == "crush":
				bond += "\n같은 집에서 %d일을 이어 살면 연인이 됨 (둘 다 기분 +%d, %d일)" % [t.rules.bond_lover_days, t.rules.confession_mood, t.rules.confession_mood_days]
			tip = bond + "\n" + tip
		var rank: String = t.book.rank_label(p)
		if rank != "":
			tip += "\n%s: %s" % [rank, t.book.rank_tip(p)]
		if not who.is_empty():  # 밀려나는 사람이 가는 곳
			var name_is: String = BattleTypes.josa(String(who.name), "은", "는")
			if homeless:
				tip += "\n%s 다른 빈자리로, 없으면 노숙" % name_is
			else:
				tip += "\n%s %s" % [name_is, BattleTypes.josa(t.home_name(t.by_uid(int(p.home))), "으로", "로")]
				if not ResidentBook.is_hunter(who):
					tip += " · 기분 %+d" % int(e.old_mood)
		var row: Button = _row("Pick_%d" % int(p.id), String(p.name), "" if homeless else t.home_name(t.by_uid(int(p.home))), "기분 %+d" % int(e.mood), int(p.fatigue),
			tip, false, homeless, "노숙 중", rank, _heart(p, b), CozyTheme.WARN, _gender(p))
		row.pressed.connect(func() -> void:
			if not who.is_empty():
				_swap_home(who, p, b)
			elif t.book.set_home(p, int(b.uid)):
				scene.prompt.text = "%s: %s에 들어갔어요." % [p.name, t.home_name(b)]
			scene.refresh())


## 줄을 누름 = 사는 사람 바꾸기 (C-287)
func _swap_home(who: Dictionary, p: Dictionary, b: Dictionary) -> void:
	var t: TerritoryLogic = scene.terr
	if not t.book.swap_home(who, p, b):
		return
	var name_is: String = BattleTypes.josa(String(who.name), "은", "는")
	var went: String = "%s 잘 곳이 없어요." % name_is if int(who.home) == 0 else "%s %s." % [name_is, BattleTypes.josa(t.home_name(t.by_uid(int(who.home))), "으로", "로")]
	scene.prompt.text = "%s: %s 대신 %s에 들어갔어요. %s" % [p.name, who.name, t.home_name(b), went]
	hide_list()


func _fill_supervise(b: Dictionary) -> void:
	var t: TerritoryLogic = scene.terr
	_title.text = "누가 감독할까요?"
	var names: Dictionary = {}
	for unit_id: String in t.companions:
		names[unit_id] = Foremen.companion_name(t, unit_id)
	var ids: Array[String] = Foremen.supervise_list(t, b, t.pick_sort, names)
	if ids.is_empty():
		_empty("감독할 동료가 없어요")
		return
	for unit_id in ids:
		var info: Dictionary = t.companions[unit_id]
		if Foremen.sup_star(t, unit_id) >= 5 and not Foremen.sup_fits(t, unit_id, String(b.id)):
			continue  # ★5는 그 건물 전용: 다른 건물 목록엔 안 뜸 (C-099)
		var at: Dictionary = Foremen.supervising(t, unit_id)
		var reason: String = Foremen.assign_block_reason(t, unit_id, int(b.uid))
		var fatigue: int = int(info.get("fatigue", 0))
		var fits: bool = Foremen.sup_fits(t, unit_id, String(b.id))
		var star: int = clampi(Foremen.sup_star(t, unit_id), 1, 5)
		var bonus: float = t.rules.sup_fit_bonus[star - 1] if fits else t.rules.sup_other_bonus[star - 1]
		var traits: String = Foremen.sup_trait_names(t, unit_id)
		var tip: String = "★%d · 피로 %d (%s) · %s효율 +%d%%%s" % [star, fatigue, FATIGUE_TEXT[t.rules.fatigue_stage(fatigue)], "맞는 건물: " if fits else "",
			roundi(bonus * 100), ("\n특성: " + traits) if traits != "" else ""]
		var best: Array[String] = CompanionCards.fit_buildings(t, unit_id)
		var good_at: String = String(b.id) if fits else (best[0] if not best.is_empty() else "")
		var mark: String = "%s%s%s" % ["◎ " if fits else "", TerritoryLogic.building_data(good_at).display_name + " " if good_at != "" else "", "★".repeat(star)]
		var row: Button = _row("Sup_" + unit_id, String(names[unit_id]), "%s 감독 중 → 옮김" % TerritoryLogic.building_data(at.id).display_name if not at.is_empty() else "",
			mark, fatigue, tip + ("\n" + reason if reason != "" else ""), reason != "", false, "", "", "", CozyTheme.WARN if fits else DIM)
		row.pressed.connect(func() -> void:
			if Foremen.assign_block_reason(t, unit_id, int(b.uid)) == "":
				var from: Dictionary = Foremen.supervising(t, unit_id)  # 한 동료 = 한 건물: 원래 건물에서 빠짐 (C-074 안내)
				var here: String = TerritoryLogic.building_data(b.id).display_name
				Foremen.assign(t, unit_id, int(b.uid))
				scene.prompt.text = "%s: %s → %s 감독으로 옮겼어요" % [names[unit_id], TerritoryLogic.building_data(from.id).display_name, here] \
					if not from.is_empty() else "%s: %s 감독을 시작해요" % [names[unit_id], here]
				hide_list()  # 감독은 1명: 고르면 닫힘
			scene.refresh())


## 줄 하나: 이름 (+ 작은 회색 일터 · 초록 「쉬는 중」) · 솜씨 ★ (감독은 맞는 건물 + ★, mark_color: 여기가 맞으면 금색 · 아니면 회색) · 피로 색 점. gender = 이름 바로 뒤 ♂/♀ (집 목록). 좁으면 이름만 말줄임. blocked면 흐리고 못 누름. resting이면 옅은 초록 바탕
func _row(row_name: String, who: String, where: String, mark: String, fatigue: int, tip: String, blocked: bool, resting: bool = false, rest_text: String = "쉬는 중", rank: String = "", heart: String = "", mark_color: Color = CozyTheme.WARN, gender: String = "") -> Button:
	var t: TerritoryLogic = scene.terr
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
	var name_label: Label = _text(who, 13, CozyTheme.INK)
	name_label.name = "PickName"
	name_box.add_child(name_label)
	if gender != "":  # 이름과 따로 된 라벨: 이름이 말줄임돼도 안 잘림
		var sex: Label = _text(gender, 13, CozyTheme.INK)
		sex.name = "PickGender"
		name_box.add_child(sex)
	var love: Label = null
	if heart != "":  # 이름 옆 분홍 ♥ (집 목록, C-301): ♥는 안 자름
		love = _text(heart, 13, CozyTheme.ROSE)
		love.name = "PickHeart"
		name_box.add_child(love)
	if rank != "":  # 이름 옆 「★1」 ~ 「★5」 (C-258): 안 자름
		var rank_mark: Label = _text(rank, 13, CozyTheme.WARN)
		rank_mark.name = "PickRank"
		name_box.add_child(rank_mark)
	if where != "":  # 있는 곳은 모자라면 말줄임
		var at: Label = _text(where, 13, DIM)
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
	var mark_label: Label = _text(mark, 13, mark_color)
	mark_label.name = "PickMark"
	line.add_child(mark_label)
	line.add_child(_text("●", 12, FATIGUE_COLORS[t.rules.fatigue_stage(fatigue)]))
	_rows.add_child(button)
	_fit_names(line, name_label, love if heart.length() > 1 else null)
	return button


## 이름 (♥ 상대 이름도)을 남은 자리에 맞춤: 다 들어가면 그대로, 모자라면 둘 다 말줄임. 나머지 글자는 안 잘림
func _fit_names(line: HBoxContainer, name_label: Label, love: Label) -> void:
	var want: float = _elide(name_label)
	var want_love: float = _elide(love) if love != null else 0.0
	var room: float = _width() - 12.0 - 8.0 - _scroll.get_v_scroll_bar().get_combined_minimum_size().x - line.get_combined_minimum_size().x
	name_label.custom_minimum_size.x = clampf(want, 0.0, maxf(room - want_love, room / 2.0))
	if love != null:
		love.custom_minimum_size.x = clampf(want_love, 0.0, maxf(room - name_label.custom_minimum_size.x, 0.0))


func _text(text: String, size_px: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_px)
	label.add_theme_color_override("font_color", color)
	return label


func _empty(text: String) -> void:
	_rows.add_child(_text(text, 13, DIM))


## 건물 창 오른쪽에 붙임 (자리가 모자라면 왼쪽). 높이는 건물 창과 같게, 줄이 많으면 스크롤
func _place() -> void:
	if not visible:
		return
	var width: float = _width()
	var panel: Control = scene.select_panel
	var rect: Rect2 = panel.get_global_rect()
	var screen: Vector2 = get_viewport_rect().size
	var x: float = rect.end.x + GAP
	if x + width > screen.x:
		x = rect.position.x - GAP - width
	var height: float = rect.size.y
	var dock: Control = scene.tabs.dock_panel if scene.tabs != null else null
	if dock != null and dock.is_visible_in_tree():  # 아래 건설 바 위까지만 (바와 옆으로 겹칠 때)
		var dock_r: Rect2 = dock.get_global_rect()
		if x < dock_r.end.x + GAP and x + width > dock_r.position.x - GAP:
			height = minf(height, screen.y - scene.tabs.bottom_space() - rect.position.y)
	var head_h: float = get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	_scroll.custom_minimum_size = Vector2(width - 12, maxf(height - head_h, ROW_HEIGHT * 2))
	global_position = Vector2(x, rect.position.y)
	size = Vector2(width, height)


## 목록 밖을 누르면 닫힘 (건물 창 다른 칸 「+」를 누르면 그 칸으로 다시 열림)
func _input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and not get_global_rect().has_point((event as InputEventMouseButton).position):
		hide_list()
