class_name ResidentManager
extends PanelContainer
## 사람 큰 창 (C-107 영지민 관리창 + C-238 동료 · 관리인 탭, screens.md ⑮): 화면 가운데 큰 창. 위 = 탭 셋 · 요약 칩 · 이름 찾기 · 거르기 버튼 줄,
## 왼쪽 70% = 표 (모든 줄 같은 칸 폭, 머리줄을 눌러 정렬), 오른쪽 30% = 고른 사람 상세.
## 웹으로 치면 관리자 페이지의 「탭 + 데이터 표 + 상세 패널」. 열림 상태는 scene._side_view == "residents" 하나로 정하고,
## 보이는 탭은 tab ("residents" · "hunter" · "sup"). 여는 길은 scene._open_people 하나 (6 · 2 키 · 자원 바 사람 칸 · 도구 줄 · 경고). 영주 메뉴 「동료」는 작은 카드 창 (LordMenu, C-275).
## 동료 · 관리인 탭 내용은 CompanionTable (탭마다 이름 찾기 · 고른 사람 · 정렬 · 거르기를 따로 기억).

const SIZE: Vector2 = Vector2(1100, 590)
const GOLD: Color = CozyTheme.WARN
const IDLE_BG: Color = Color("fff6cf")  # 연한 레몬 (노는 사람이 많아도 창이 노랗게 되지 않게)
const PICK_BORDER: Color = CozyTheme.LEAF
const HEART: Color = CozyTheme.ROSE
const BAR_W: float = 44.0
## 표 칸: [key, 머리글, 폭, 정렬 가능]
const COLUMNS: Array = [
	["check", "", 24.0, false],
	["name", "이름", 164.0, true],  # C-258: 얼굴 + 세 글자 이름 + ♂ + ★3 + ♥ (일터 · 집에서 가져옴)
	["state", "상태", 32.0, false],
	["attitude", "태도", 76.0, false],
	["work", "일터", 88.0, true],
	["skill", "솜씨", 82.0, true],
	["mood", "기분", 54.0, true],
	["fatigue", "피로", 54.0, true],
	["hunger", "배고픔", 54.0, true],
	["home", "집", 76.0, true],
	["go", "", 30.0, false],
]
const GAP: int = 4
## 줄 · 머리줄 높이: 칸 상자(make_cell)는 글 길이와 상관없이 이 크기로 고정
const ROW_H: float = 30.0
const HEAD_H: float = 24.0
## 처음 누를 때 방향: true = 큰 값(또는 나쁜 쪽)이 위. 다시 누르면 반대
const FIRST_DESC: Dictionary = {"name": false, "work": false, "skill": true, "mood": false, "fatigue": true, "hunger": false, "home": false}
## 거르기 버튼 줄: [key, 글]. "anemia"(빈혈)는 경고에서 왔을 때만 한 칸 더
const FILTERS: Array = [["", "전부"], ["build", "건축"], ["gather", "채집"], ["food", "식량"], ["cook", "요리"], ["free", "노는"], ["homeless", "노숙"], ["worn", "지침·배고픔"], ["unrest", "원망·떠날 마음"]]

## 탭: [id, 글]
const TABS: Array = [["residents", "영지민"], ["hunter", "동료"], ["sup", "관리인"]]

var scene: TerritoryScene
## 보이는 탭 · 동료 · 관리인 탭 내용 {"hunter": CompanionTable, "sup": CompanionTable}
var tab: String = "residents"
var tables: Dictionary = {}
## 정렬 칸 · 반대로 · 이름 찾기 · 상세에 보이는 사람 · 체크한 사람 {id: true}
var sort_key: String = "name"
var sort_rev: bool = false
var search: String = ""
var pick: int = 0  # 오른쪽 상세의 사람 (0 = 맨 위 사람으로 저절로 · -1 = 떠나보내서 비움)
var checked: Dictionary = {}

var _tabs: HBoxContainer
var chips: HBoxContainer
var _search_box: LineEdit
var filter_row: HBoxContainer
var head_row: HBoxContainer
var rows: VBoxContainer
var _scroll: ScrollContainer
var _multi: HBoxContainer
var detail: VBoxContainer


func _init(p_scene: TerritoryScene) -> void:
	scene = p_scene
	name = "ResidentManager"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = CozyTheme.theme()  # 밝은 종이 (C-217)
	add_theme_stylebox_override("panel", CozyTheme.window(10.0))
	custom_minimum_size = SIZE
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	add_child(outer)
	tables = {"hunter": CompanionTable.new(self, "hunter"), "sup": CompanionTable.new(self, "sup")}
	_build_title_row(outer)
	# 위 줄: 요약 칩 · 이름 찾기
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	chips = HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(chips)
	_search_box = LineEdit.new()
	_search_box.name = "ResidentSearch"
	_search_box.placeholder_text = "이름 찾기"
	_search_box.clear_button_enabled = true
	_search_box.custom_minimum_size.x = 200
	_search_box.text_changed.connect(func(text: String) -> void:
		if tab == "residents":
			search = text.strip_edges()
		else:
			(tables[tab] as CompanionTable).search = text.strip_edges()
		refresh())
	top.add_child(_search_box)
	outer.add_child(top)
	filter_row = HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 4)
	outer.add_child(filter_row)
	_build_body(outer)


## 제목 줄: 탭 셋 · 닫기
func _build_title_row(outer: VBoxContainer) -> void:
	# 제목 줄: 가운데 탭 셋 「영지민 n」 · 「동료 n」 · 「관리인 n」 (C-238) + 오른쪽 ✕
	var title_row := HBoxContainer.new()
	var left_pad := Control.new()
	left_pad.custom_minimum_size.x = 32
	title_row.add_child(left_pad)
	_tabs = HBoxContainer.new()
	_tabs.name = "PeopleTabs"
	_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_constant_override("separation", 6)
	for entry: Array in TABS:
		var tab_button := Button.new()
		tab_button.name = "PeopleTab_" + String(entry[0])
		tab_button.toggle_mode = true
		tab_button.focus_mode = Control.FOCUS_NONE
		tab_button.custom_minimum_size = Vector2(120, 32)
		tab_button.add_theme_font_size_override("font_size", 17)
		tab_button.pressed.connect(set_tab.bind(String(entry[0])))
		var dot := Label.new()  # 새 동료 ● (영주 메뉴 「동료」와 같음)
		dot.name = "NewDot"
		dot.text = "●"
		dot.visible = false
		dot.add_theme_color_override("font_color", CozyTheme.ROSE)
		dot.add_theme_font_size_override("font_size", 13)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		dot.offset_left = -14
		dot.offset_top = -2
		tab_button.add_child(dot)
		_tabs.add_child(tab_button)
	title_row.add_child(_tabs)
	var close := Button.new()
	close.name = "ManagerClose"
	close.text = "✕"
	close.flat = true
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size.x = 32
	close.tooltip_text = "닫기 (Esc)"
	close.pressed.connect(func() -> void: scene.close_selection())
	title_row.add_child(close)
	outer.add_child(title_row)


## 아래: 왼쪽 표 70% · 오른쪽 상세 30%
func _build_body(outer: VBoxContainer) -> void:
	# 아래: 왼쪽 표 70% · 오른쪽 상세 30%
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	outer.add_child(body)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 7.0
	left.add_theme_constant_override("separation", 4)
	body.add_child(left)
	var head_margin := MarginContainer.new()  # 머리줄을 줄 안 칸과 같은 자리로 (줄 HBox는 왼쪽 4 · 오른쪽 6 안쪽)
	head_margin.add_theme_constant_override("margin_left", 4)
	head_margin.add_theme_constant_override("margin_right", 6)
	head_row = HBoxContainer.new()
	head_row.name = "ResidentHead"
	head_row.add_theme_constant_override("separation", GAP)
	head_margin.add_child(head_row)
	left.add_child(head_margin)
	_scroll = ScrollContainer.new()
	_scroll.name = "ResidentScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	_scroll.add_child(list)
	rows = VBoxContainer.new()
	rows.name = "ResidentRows"
	rows.add_theme_constant_override("separation", 2)
	list.add_child(rows)
	_multi = HBoxContainer.new()
	_multi.name = "MultiBar"
	_multi.add_theme_constant_override("separation", 8)
	left.add_child(_multi)
	var right_panel := PanelContainer.new()
	right_panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.LINE, 8.0))
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 3.0
	body.add_child(right_panel)
	var detail_scroll := ScrollContainer.new()
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_panel.add_child(detail_scroll)
	detail = VBoxContainer.new()
	detail.name = "ResidentDetail"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 4)
	detail_scroll.add_child(detail)


## 씬이 _refresh 때 부름: 열려 있어야 하면 다시 그리고 가운데에 둠
func sync() -> void:
	var want: bool = scene.side_view == "residents"
	if not want:
		if visible:
			visible = false
			if _search_box.has_focus():
				_search_box.release_focus()
		return
	if not visible:  # 새로 열면 맨 위 사람부터 (떠나보내서 비운 상세를 되돌림)
		pick = maxi(pick, 0)
		GameStore.now.first_guide.stop_ring_at("PeopleButton")  # 버튼 · 2 키 어느 길로 열어도 「사람」 고리는 끝
	visible = true
	refresh()
	_place.call_deferred()


func _place() -> void:
	var view: Vector2 = get_viewport_rect().size
	custom_minimum_size = Vector2(minf(SIZE.x, view.x - 20.0), minf(SIZE.y, view.y - 20.0))
	reset_size()
	position = ((view - size) / 2.0).round()


## 경고 · 사람 칸에서 열 때 (scene._open_residents)
func open_with(sort: String) -> void:
	sort_key = sort if FIRST_DESC.has(sort) else "name"
	sort_rev = false
	checked.clear()


## 탭을 바꿈 (id가 있으면 그 사람을 고른 채, 거르기 · 이름 찾기는 풂). scene._open_people이 부름
func open_tab(id: String, person: String = "") -> void:
	tab = id if tables.has(id) or id == "residents" else "residents"
	if person != "" and tables.has(tab):
		var table: CompanionTable = tables[tab]
		table.pick = person
		table.filter = ""
		table.search = ""
	_search_box.text = search if tab == "residents" else (tables[tab] as CompanionTable).search


## 탭 단추를 누름: 창은 그대로, 표와 상세만 바뀜
func set_tab(id: String) -> void:
	open_tab(id)
	refresh()


func _fill_tabs() -> void:
	var run: RunState = scene.the_run
	var counts: Dictionary = {"residents": scene.terr.book.people.size(), "hunter": run.hunter_list.size(),
		"sup": CompanionCards.supervisor_ids(run, scene.terr).size()}
	var news: bool = run.menu_news().has("companions")
	for entry: Array in TABS:
		var id: String = entry[0]
		var button: Button = _tabs.get_node("PeopleTab_" + id)
		button.text = "%s %d" % [entry[1], int(counts[id])]
		button.set_pressed_no_signal(tab == id)
		(button.get_node("NewDot") as Control).visible = id == "hunter" and news


func refresh() -> void:
	if tab == "hunter" and scene.the_run.menu_news().has("companions"):  # 동료 탭을 보면 새 동료 ● 가 사라짐
		scene.the_run.see_menu("companions")
		scene.lord_menu.refresh()
	_fill_tabs()
	if tab != "residents":
		for box: Node in [chips, filter_row, head_row, rows, _multi, detail]:
			_clear(box)
		_multi.visible = false
		(tables[tab] as CompanionTable).fill()
		return
	var t: TerritoryLogic = scene.terr
	var book: ResidentBook = t.book
	var list: Array[Dictionary] = _visible_people()
	var moods: Dictionary = {}
	for p in book.people:
		moods[p.id] = book.mood(p)
	_sort(list, moods)
	if pick > 0 and book.by_id(pick).is_empty():
		pick = 0
	for id: int in checked.keys():
		if book.by_id(id).is_empty():
			checked.erase(id)
	if pick == 0 and not list.is_empty():
		pick = int(list[0].id)
	_fill_chips()
	_fill_filters()
	_fill_head()
	_clear(rows)
	for p in list:
		rows.add_child(_row(p, int(moods[p.id])))
	if list.is_empty():
		var none := Label.new()
		none.text = "  맞는 영지민이 없어요."
		none.add_theme_color_override("font_color", CozyTheme.INK2)
		rows.add_child(none)
	_fill_multi()
	_fill_detail(int(moods.get(pick, 0)))


static func _clear(box: Node) -> void:
	for child in box.get_children():
		box.remove_child(child)  # 새 줄이 같은 이름을 쓰게 바로 뺌
		child.queue_free()


# ── 거르기 · 정렬 ─────────────────────────────────────

func _visible_people() -> Array[Dictionary]:
	var t: TerritoryLogic = scene.terr
	var book: ResidentBook = t.book
	var homeless: Array[Dictionary] = book.homeless()
	var filter: String = scene.resident_filter
	var needle: String = search.to_lower()
	return book.people.filter(func(p: Dictionary) -> bool:
		if needle != "" and not String(p.name).to_lower().contains(needle):
			return false
		return matches(p, filter, homeless))


func matches(p: Dictionary, filter: String, homeless: Array[Dictionary]) -> bool:
	var t: TerritoryLogic = scene.terr
	match filter:
		"":
			return true
		"homeless":
			return homeless.has(p)
		"free", "anemia":
			return WorkReport.resident_matches(t, p, filter)
		"worn":  # 지침 · 배고픔
			return WorkReport.resident_matches(t, p, "tired") or t.hunger_stage(p) > 0
		"unrest":  # 태도 원망 · 떠날 마음 (C-158)
			return t.book.attitude(p) in ["grudge", "leaving"]
		"bond":  # ♥ 관계가 있는 사람 (C-256, 위 칩)
			return not t.life.bond_of(int(p.id)).is_empty()
	return p.job == filter


## 노는 사람은 맨 위 (그 안에서도 같은 정렬), 나머지는 고른 칸 순 → 이름순. 솜씨순만 노는 사람도 제 솜씨 묶음 안에 (C-340)
func _sort(list: Array[Dictionary], moods: Dictionary) -> void:
	var t: TerritoryLogic = scene.terr
	var idle: Dictionary = {}
	for p in t.idle_people():
		idle[p.id] = true
	var desc: bool = bool(FIRST_DESC.get(sort_key, false)) != sort_rev
	var skill_order: Array = t.book.table.skills.keys()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if sort_key == "skill":
			return _skill_less(a, b, desc, skill_order)
		var ia: bool = idle.has(a.id)
		var ib: bool = idle.has(b.id)
		if ia != ib:
			return ia
		var ka: Variant = _key(a, moods)
		var kb: Variant = _key(b, moods)
		if ka != kb:
			return (ka > kb) if desc else (ka < kb)
		return _name_less(a, b))


func _key(p: Dictionary, moods: Dictionary) -> Variant:
	match sort_key:
		"work":
			return scene.terr.book.job_text(p)
		"mood":
			return int(moods[p.id])
		"fatigue":
			return int(p.fatigue)
		"hunger":
			return int(p.satiety)
		"home":
			return scene.home_name(int(p.home))
	return String(p.name)


static func _name_less(a: Dictionary, b: Dictionary) -> bool:
	return String(a.name) < String(b.name) if String(a.name) != String(b.name) else int(a.id) < int(b.id)


## 솜씨순 (C-340): 가장 높은 솜씨의 종류끼리 (솜씨 표 순서) → 그 안에서 별 많은 순 → 이름순. 솜씨 없는 사람은 늘 맨 아래.
## 다시 누르면 (desc = false) 묶음 순서는 그대로, 묶음 안만 별 적은 순. 「—」는 그래도 맨 아래
static func _skill_less(a: Dictionary, b: Dictionary, desc: bool, order: Array) -> bool:
	var sa: String = GateLogic.top_skill(a)
	var sb: String = GateLogic.top_skill(b)
	var na: int = int((a.skills as Dictionary).get(sa, 0)) if sa != "" else 0
	var nb: int = int((b.skills as Dictionary).get(sb, 0)) if sb != "" else 0
	if (na == 0) != (nb == 0):
		return nb == 0
	var oa: int = order.find(sa)
	var ob: int = order.find(sb)
	if na > 0 and oa != ob:
		return oa < ob
	if na != nb:
		return (na > nb) if desc else (na < nb)
	return _name_less(a, b)


## 머리줄 칸 이름을 누름: 같은 칸이면 반대로
func sort_by(key: String) -> void:
	if sort_key == key:
		sort_rev = not sort_rev
	else:
		sort_key = key
		sort_rev = false
	refresh()


# ── 위 줄 ─────────────────────────────────────────────

func _fill_chips() -> void:
	_clear(chips)
	var t: TerritoryLogic = scene.terr
	var homeless: int = t.book.homeless().size()
	var free: int = t.idle_people().size()
	_chip("users", "인구 %d" % t.book.people.size(), "영지민 수", CozyTheme.INK, "")
	_chip("player-pause", "노는 %d" % free, "노는 영지민 %d명 (누르면 그 사람만)" % free, CozyTheme.WARN if free > 0 else CozyTheme.INK2, "free")
	_chip("home", "노숙 %d" % homeless, "집 없음 %d명 (누르면 그 사람만)" % homeless, CozyTheme.BAD if homeless > 0 else CozyTheme.INK2, "homeless")
	_chip("mood-smile", "행복 %d" % t.happiness, "행복 (영지민 기분 평균)", CozyTheme.INK, "")
	_chip("skull" if t.rule_scale < 0 else "mood-smile", FearText.gauge(t.rule_scale), "%s (%s): %s" % [FearText.gauge(t.rule_scale), t.secret.scale_name(), t.secret.scale_text()], CozyTheme.INK, "")
	var bonds: int = t.life.bond_pairs().size()
	if bonds > 0:  # 부부 · 연인 · 서로 좋아함 합친 쌍 수 (C-256)
		_chip("", "♥ %d쌍" % bonds, "부부 · 연인 · 서로 좋아하는 쌍 (누르면 그 사람만)", HEART, "bond")


func _chip(icon: String, text: String, tip: String, color: Color, filter: String) -> void:
	var chip := Button.new()
	chip.flat = true
	chip.focus_mode = Control.FOCUS_NONE
	chip.text = text
	chip.tooltip_text = tip
	if icon != "":
		chip.icon = TerritoryHud.icon(icon)
	chip.add_theme_color_override("font_color", color)
	chip.add_theme_color_override("icon_normal_color", color)
	chip.add_theme_font_size_override("font_size", 15)
	if filter == "":
		chip.mouse_filter = Control.MOUSE_FILTER_PASS
		chip.mouse_default_cursor_shape = Control.CURSOR_ARROW
	else:
		chip.name = "HeaderChip_" + filter
		chip.pressed.connect(func() -> void: set_filter("" if scene.resident_filter == filter else filter))
	chips.add_child(chip)


func _fill_filters() -> void:
	_clear(filter_row)
	var filters: Array = FILTERS.duplicate()
	if scene.resident_filter == "anemia":
		filters.append(["anemia", "빈혈"])
	var homeless: Array[Dictionary] = scene.terr.book.homeless()
	for entry: Array in filters:
		var key: String = entry[0]
		var button := Button.new()
		button.name = "Filter_" + (key if key != "" else "all")
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		var count: int = scene.terr.book.people.filter(func(p: Dictionary) -> bool: return matches(p, key, homeless)).size()
		button.text = "%s %d" % [entry[1], count]
		button.add_theme_font_size_override("font_size", 13)
		button.set_pressed_no_signal(scene.resident_filter == key)
		button.pressed.connect(func() -> void: set_filter(key))
		filter_row.add_child(button)
	_fill_auto()


## 자동 배치 단추 셋 (C-308): 빈자리 채우기 · 모두 다시 배치 · 직접 앉힌 사람 자물쇠 풀기
func _fill_auto() -> void:
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_row.add_child(gap)
	var locked: int = scene.terr.book.locked_people().size()
	for entry: Array in [["AutoFill", "빈자리 채우기", "노는 사람을 빈 칸에. 솜씨가 맞는 사람부터, 식당과 건축소를 먼저", _ask_auto.bind(false)],
			["AutoAll", "모두 다시 배치", "일하던 사람까지 다시 나눕니다. 직접 앉힌 사람은 그대로 둡니다", _ask_auto.bind(true)],
			["AutoUnlock", "🔒 %d" % locked, "직접 앉힌 %d명은 자동으로 옮기지 않습니다. 누르면 자물쇠를 모두 풉니다" % locked, func() -> void:
				for p: Dictionary in scene.terr.book.locked_people():
					p.seat_lock = false
				refresh()]]:
		var b := Button.new()
		b.name = entry[0]
		b.text = entry[1]
		b.tooltip_text = entry[2]
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		CozyTheme.style_button(b, CozyTheme.MINT if String(entry[0]) != "AutoUnlock" else CozyTheme.PAPER2, 5.0)
		b.pressed.connect(entry[3])
		b.visible = String(entry[0]) != "AutoUnlock" or locked > 0
		filter_row.add_child(b)


## 바뀔 것을 먼저 보여 주고 확인을 누르면 바꿈
func _ask_auto(all: bool) -> void:
	var t: TerritoryLogic = scene.terr
	var moves: Array[Dictionary] = t.book.plan_seats(all)
	if moves.is_empty():
		scene.add_event("더 나은 자리가 없습니다. 지금 배치 그대로입니다." if all else "채울 빈자리나 노는 사람이 없습니다.")
		return
	const SHOWN: int = 6
	var lines: Array[String] = []
	for m: Dictionary in moves.slice(0, SHOWN):
		var p: Dictionary = t.book.by_id(int(m.id))
		lines.append("%s: %s에서 %s" % [p.name, t.home_name(t.by_uid(int(m.from))) if int(m.from) != 0 else "쉬는 중", BattleTypes.josa(t.home_name(t.by_uid(int(m.to))), "으로", "로") if int(m.to) != 0 else "쉬는 중으로"])
	if moves.size() > SHOWN:
		lines.append("그 밖에 %d명" % (moves.size() - SHOWN))
	ConfirmBox.ask("%d명의 자리를 바꿀까요?" % moves.size(), lines, func() -> void:
		t.book.apply_seats(moves)
		scene.refresh()
		refresh())


func set_filter(key: String) -> void:
	scene.resident_filter = key
	checked.clear()
	refresh()


func _fill_head() -> void:
	_clear(head_row)
	for col: Array in COLUMNS:
		var key: String = col[0]
		var width: float = col[2]
		if not bool(col[3]):
			var label := Label.new()
			label.text = String(col[1])
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_font_size_override("font_size", 13)
			label.add_theme_color_override("font_color", CozyTheme.INK2)
			head_row.add_child(make_cell(label, width, HEAD_H))
			continue
		var button := Button.new()
		button.name = "SortHead_" + key
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		button.clip_text = true
		var arrow: String = ""
		if sort_key == key:
			arrow = " ▼" if (bool(FIRST_DESC.get(key, false)) != sort_rev) else " ▲"
		button.text = String(col[1]) + arrow
		button.alignment = HORIZONTAL_ALIGNMENT_CENTER if key in ["mood", "fatigue", "hunger"] else HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_color_override("font_color", GOLD if sort_key == key else CozyTheme.INK2)
		button.tooltip_text = "눌러서 %s 순으로 (다시 누르면 반대)" % String(col[1])
		button.pressed.connect(sort_by.bind(key))
		no_pad(button)  # 글 시작 x를 줄 안 값(Label · 일터 상자)과 같게
		head_row.add_child(make_cell(button, width, HEAD_H))


# ── 표 한 줄 ──────────────────────────────────────────

func _row(p: Dictionary, mood: int) -> Button:
	var t: TerritoryLogic = scene.terr
	var book: ResidentBook = t.book
	var id: int = int(p.id)
	var idle: bool = WorkReport.resident_matches(t, p, "free")
	var button := Button.new()
	button.name = "ResidentRow_%d" % id
	button.custom_minimum_size.y = 30
	button.focus_mode = Control.FOCUS_NONE
	row_style(button, idle, id == pick)
	var skills: PackedStringArray = []
	for key: String in p.get("skills", {}):
		skills.append("%s %s" % [book.table.skills.get(key, key), "★".repeat(int(p.skills[key]))])
	var bond_text: String = t.life.bond_text(p)
	var rank: String = book.rank_label(p)
	button.tooltip_text = "%s · %s · %s · %s%s\n기분 %d · 피로 %d · 포만감 %d · 혈액량 %d\n%s\n솜씨: %s%s" % [p.name, ResidentBook.GENDER_TEXT.get(p.get("gender", ""), "?"), book.years_text(p),
		book.table.races.get(p.race, p.race), "\n" + bond_text if bond_text != "" else "", mood, int(p.fatigue), int(p.satiety), int(p.blood_vol), book.activity(p),
		", ".join(skills) if not skills.is_empty() else "없음", "\n%s: %s" % [rank, book.rank_tip(p)] if rank != "" else ""]
	button.pressed.connect(func() -> void:
		pick = id
		refresh())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 4
	row.offset_right = -6
	row.add_theme_constant_override("separation", GAP)
	button.add_child(row)
	var interactive: Array[Control] = []
	# ☐
	var check := CheckBox.new()
	check.name = "RowCheck_%d" % id
	check.focus_mode = Control.FOCUS_NONE
	check.button_pressed = checked.has(id)
	check.toggled.connect(func(on: bool) -> void:
		if on:
			checked[id] = true
		else:
			checked.erase(id)
		_fill_multi())
	row.add_child(make_cell(check, _width("check"), ROW_H))
	interactive.append(check)
	_name_cell(p, id, bond_text, rank, row)
	# 상태: 아이콘 하나
	var state := CenterContainer.new()
	state.name = "RowState_%d" % id
	state.add_child(_state_icon(p))
	row.add_child(make_cell(state, _width("state"), ROW_H))
	# 태도: 아이콘 + 이름 (C-158)
	var att: String = book.attitude(p, mood)
	var att_label := Label.new()
	att_label.name = "RowAttitude_%d" % id
	att_label.clip_text = true
	att_label.text = "%s %s" % [book.attitude_icon(att), book.attitude_name(att)]
	att_label.add_theme_font_size_override("font_size", 13)
	att_label.add_theme_color_override("font_color", attitude_color(att))
	row.add_child(make_cell(att_label, _width("attitude"), ROW_H))
	_job_cell(p, book, id, row, interactive)
	# 솜씨: 가장 높은 1개 (C-106)
	var top: String = GateLogic.top_skill(p)
	var skill_label := Label.new()
	skill_label.name = "RowSkill_%d" % id
	skill_label.clip_text = true
	skill_label.text = "%s %s" % [book.table.skills.get(top, top), "★".repeat(int(p.skills[top]))] if top != "" and int(p.skills[top]) > 0 else "—"
	skill_label.add_theme_font_size_override("font_size", 13)
	skill_label.add_theme_color_override("font_color", GOLD if skill_label.text != "—" else CozyTheme.INK2)
	row.add_child(make_cell(skill_label, _width("skill"), ROW_H))
	# 기분 · 피로 · 배고픔 (배고픔 막대 = 포만감)
	for entry: Array in [["mood", mood, true], ["fatigue", int(p.fatigue), false], ["hunger", int(p.satiety), true]]:
		var cell := CenterContainer.new()
		cell.name = "RowBar_%s_%d" % [entry[0], id]
		cell.add_child(scene.mini_bar(int(entry[1]), bool(entry[2]), BAR_W))
		row.add_child(make_cell(cell, _width(entry[0]), ROW_H))
	# 집
	var home := Label.new()
	home.name = "RowHome_%d" % id
	home.clip_text = true
	home.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var homeless: bool = book.homeless().has(p)
	home.text = "노숙" if homeless else scene.home_name(int(p.home))
	home.add_theme_font_size_override("font_size", 13)
	home.add_theme_color_override("font_color", CozyTheme.BAD if homeless else CozyTheme.INK)
	row.add_child(make_cell(home, _width("home"), ROW_H))
	# ◎ 위치
	var go := Button.new()
	go.name = "RowGo_%d" % id
	go.text = "◎"
	go.flat = true
	go.focus_mode = Control.FOCUS_NONE
	go.tooltip_text = "창을 닫고 이 사람에게로"
	go.pressed.connect(look_at_person.bind(id))
	row.add_child(make_cell(go, _width("go"), ROW_H))
	interactive.append(go)
	ignore_mouse(row, interactive)
	return button


## 이름: 얼굴 + 이름 ♂/♀ · 「★3」 · ♥
func _name_cell(p: Dictionary, id: int, bond_text: String, rank: String, row: HBoxContainer) -> void:
	# 이름: 얼굴 + 이름 ♂/♀
	var name_cell := HBoxContainer.new()
	name_cell.add_theme_constant_override("separation", 4)
	var face := TextureRect.new()
	face.texture = PixelArt.servant(id, String(p.get("gender", "")))
	face.custom_minimum_size = Vector2(22, 22)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	name_cell.add_child(face)
	var name_label := Label.new()
	name_label.name = "RowName_%d" % id
	name_label.text = "%s %s" % [p.name, {"m": "♂", "f": "♀"}.get(p.get("gender", ""), "")]
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_font_size_override("font_size", 14)
	name_cell.add_child(name_label)
	if rank != "":  # 이름 옆 「★3」 (C-258)
		var rank_mark := Label.new()
		rank_mark.name = "RowRank_%d" % id
		rank_mark.text = rank
		rank_mark.add_theme_font_size_override("font_size", 13)
		rank_mark.add_theme_color_override("font_color", CozyTheme.WARN)
		name_cell.add_child(rank_mark)
	if bond_text != "":  # 이름 옆 ♥ (C-256)
		var heart := Label.new()
		heart.name = "RowHeart_%d" % id
		heart.text = "♥"
		heart.add_theme_font_size_override("font_size", 13)
		heart.add_theme_color_override("font_color", HEART)
		name_cell.add_child(heart)
	row.add_child(make_cell(name_cell, _width("name"), ROW_H))


## 일터: 고르기 상자 (솜씨 맞는 건물 옆 「★ 추천」)
func _job_cell(p: Dictionary, book: ResidentBook, id: int, row: HBoxContainer, interactive: Array[Control]) -> void:
	# 일터: 고르기 상자 (펼치면 솜씨 맞는 건물 옆 「★ 추천」)
	var job_pick := OptionButton.new()
	job_pick.name = "RowJob_%d" % id
	job_pick.flat = true
	job_pick.focus_mode = Control.FOCUS_NONE
	job_pick.clip_text = true
	job_pick.fit_to_longest_item = false  # 기본값 true면 가장 긴 항목(「… ★ 추천」) 폭으로 늘어나 줄마다 칸이 밀림
	no_pad(job_pick)  # ▾는 상자 안 오른쪽 끝
	job_pick.add_theme_font_size_override("font_size", 13)
	job_pick.tooltip_text = book.job_text(p)
	job_pick.disabled = scene.day_done
	var places: Array = ResidentSide.workplace_items(scene, p, true)
	var job_keys: Array = []
	for i in places.size():
		job_keys.append(places[i][0])
		job_pick.add_item(String(places[i][1]))
		job_pick.set_item_disabled(i, bool(places[i][3]))
	var at: int = maxi(job_keys.find(int(p.work_pref)), 0)
	job_pick.select(at)
	job_pick.text = String(places[at][1]).trim_suffix(" ★ 추천")  # 닫혀 있을 땐 추천 표시 없이
	if p.job == "idle":
		job_pick.add_theme_color_override("font_color", CozyTheme.INK2)
	job_pick.item_selected.connect(func(index: int) -> void:
		book.seat_by_hand(p, int(job_keys[index]))
		scene.refresh())
	row.add_child(make_cell(job_pick, _width("work"), ROW_H))
	interactive.append(job_pick)


## 태도 글자 색: 원망 · 떠날 마음 빨강 · 겁먹음 · 눈치 노랑 · 경애 · 숭배 초록 · 따름 흐림
static func attitude_color(att: String) -> Color:
	match att:
		"grudge", "leaving":
			return CozyTheme.BAD
		"scared", "wary":
			return CozyTheme.WARN
		"adore", "worship":
			return CozyTheme.GOOD
	return CozyTheme.INK2


func ignore_mouse(node: Node, keep: Array[Control]) -> void:
	for child in node.get_children():
		if child is Control and not keep.has(child):
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			ignore_mouse(child, keep)


## 칸 상자: 폭 · 높이 고정, 넘치는 건 잘라 냄 (웹의 `width: Npx; overflow: hidden`).
## 그냥 Control은 자식 크기를 자기 최소 크기에 더하지 않아서, 안의 글이 길어도 칸 폭이 안 늘어남 → 머리줄과 모든 줄이 같은 x
static func make_cell(child: Control, width: float, height: float) -> Control:
	var box := Control.new()
	box.name = "Cell_" + String(child.name)
	box.custom_minimum_size = Vector2(width, height)
	box.clip_contents = true
	box.add_child(child)
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return box


## 버튼 안쪽 여백 없앰 (왼쪽 0 · 오른쪽 2): 머리글 · 일터 상자 글이 Label 값과 같은 x에서 시작
static func no_pad(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		var pad := StyleBoxEmpty.new()
		pad.content_margin_left = 0
		pad.content_margin_right = 2
		button.add_theme_stylebox_override(state, pad)


static func _width(key: String) -> float:
	for col: Array in COLUMNS:
		if col[0] == key:
			return col[2]
	return 40.0


## 줄 바탕: 노는 사람 레몬색, 고른 사람 초록 테두리
static func row_style(button: Button, idle: bool, picked: bool) -> void:
	for state: String in ["normal", "hover", "pressed", "focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = IDLE_BG if idle else Color(CozyTheme.PAPER2, 0.7)
		if state == "hover" or state == "pressed":
			style.bg_color = style.bg_color.lerp(CozyTheme.PEACH, 0.5)
		if picked:
			style.border_color = PICK_BORDER
			style.set_border_width_all(2)
		elif state == "focus":
			style.draw_center = false
		style.set_corner_radius_all(3)
		button.add_theme_stylebox_override(state, style)


## 상태 칸 아이콘 하나 (앞이 먼저): 배고픔 표정 · 지쳐 쉼(빨강) · 노는 중(⏸ 노랑) · 걷는 중 · 일하는 중 (♥는 이름 옆, C-256)
func _state_icon(p: Dictionary) -> Control:
	var t: TerritoryLogic = scene.terr
	var tips: PackedStringArray = [t.book.activity(p)]
	var hunger: int = t.hunger_stage(p)
	var icon: Control = null
	if hunger > 0:
		icon = scene.row_icon(HungerFace.face(hunger), Color.WHITE, "HungerIcon")
		tips.append(WorkReport.hunger_tip(t, p))
	elif bool(p.get("down", false)) or t.book.is_hurt(p) or WorkReport.resident_matches(t, p, "tired"):
		icon = scene.row_icon(TerritoryHud.icon("moon"), CozyTheme.BAD, "TiredIcon")
	elif WorkReport.resident_matches(t, p, "free"):
		icon = scene.row_icon(TerritoryHud.icon("player-pause"), CozyTheme.WARN, "RestIcon")
	else:
		var a: Dictionary = t.logistics.agents.get("p:%d" % int(p.id), {})
		var walking: bool = not a.is_empty() and not Array(a.get("path", [])).is_empty()
		icon = scene.row_icon(TerritoryHud.icon("route" if walking else "hammer"), CozyTheme.INK2, "WalkIcon" if walking else "WorkIcon")
	icon.tooltip_text = "\n".join(tips)
	return icon


# ── 아래: 구울 · 여러 명 고르기 ────────────────────────

func _fill_multi() -> void:
	_clear(_multi)
	_multi.visible = not checked.is_empty()
	if checked.is_empty():
		return
	var count := Label.new()
	count.name = "MultiCount"
	count.text = "%d명 고름" % checked.size()
	_multi.add_child(count)
	var work := OptionButton.new()
	work.name = "MultiWork"
	work.focus_mode = Control.FOCUS_NONE
	work.disabled = scene.day_done
	var places: Array = ResidentSide.workplace_items(scene, {"work_pref": -1})
	work.add_item("일터 한꺼번에 ▾")
	work.set_item_disabled(0, true)
	for entry: Array in places:
		work.add_item(String(entry[1]))
	work.select(0)
	work.item_selected.connect(func(index: int) -> void:
		if index > 0:
			seat_checked(int(places[index - 1][0])))
	_multi.add_child(work)
	var rest := Button.new()
	rest.name = "MultiRest"
	rest.text = "쉬게 하기"
	rest.focus_mode = Control.FOCUS_NONE
	rest.disabled = scene.day_done
	rest.tooltip_text = "고른 사람 모두 근무 「쉬기」 (일 안 하고 잠)"
	rest.pressed.connect(rest_checked)
	_multi.add_child(rest)
	var chosen: Array[Dictionary] = _chosen()
	var block: String = scene.terr.book.dismiss_block(chosen)
	var away := Button.new()
	away.name = "MultiSendAway"
	away.text = "떠나보내기"
	away.focus_mode = Control.FOCUS_NONE
	away.disabled = scene.day_done or block != ""
	away.tooltip_text = block if block != "" else "고른 사람을 영지에서 내보냄"
	CozyTheme.style_button(away, CozyTheme.PINK)
	away.pressed.connect(send_away_checked)
	_multi.add_child(away)
	var clear := Button.new()
	clear.text = "고르기 풀기"
	clear.flat = true
	clear.focus_mode = Control.FOCUS_NONE
	clear.pressed.connect(func() -> void:
		checked.clear()
		refresh())
	_multi.add_child(clear)


## ☐를 켠 사람들 (거르기로 표에 안 보여도 들어감)
func _chosen() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for id: int in checked:
		var p: Dictionary = scene.terr.book.by_id(id)
		if not p.is_empty():
			list.append(p)
	return list


## 고른 사람을 떠나보냄: 확인 창 → 창은 열린 채 표에서 빠짐. 상세에 있던 사람이 나갔으면 상세를 비움
func send_away_checked() -> void:
	ResidentSide.ask_dismiss(scene, _chosen(), func() -> void:
		checked.clear()
		if scene.terr.book.by_id(pick).is_empty():
			pick = -1
		scene.refresh())


## 고른 사람을 이 일터로 (빈 칸이 다 차면 거기서 멈춤). uid 0 = 노는 중
func seat_checked(uid: int) -> void:
	var t: TerritoryLogic = scene.terr
	var book: ResidentBook = t.book
	var moved: int = 0
	for id: int in checked.keys():
		var p: Dictionary = book.by_id(id)
		if p.is_empty():
			continue
		if uid != 0 and int(p.work_pref) != uid and book.free_seats(t.by_uid(uid)) <= 0:
			break
		if book.seat_by_hand(p, uid):
			moved += 1
	scene.prompt.text = "%d명을 옮겼어요." % moved if moved == checked.size() else "%d명만 옮겼어요 (칸이 모자람)." % moved
	checked.clear()
	scene.refresh()


func rest_checked() -> void:
	var book: ResidentBook = scene.terr.book
	for id: int in checked.keys():
		var p: Dictionary = book.by_id(id)
		if not p.is_empty():
			p.shift = "rest"
	book.assign_jobs()
	scene.prompt.text = "%d명을 쉬게 했어요." % checked.size()
	checked.clear()
	scene.refresh()


## ◎: 창을 닫고 카메라를 그 사람에게
func look_at_person(id: int) -> void:
	var t: TerritoryLogic = scene.terr
	var p: Dictionary = t.book.by_id(id)
	if p.is_empty():
		return
	scene.close_selection()
	scene.grid_view.focus_cell(t.life.person_cell(p) + Vector2(0.5, 0.5))


# ── 오른쪽 상세 ───────────────────────────────────────

func _fill_detail(mood: int) -> void:
	_clear(detail)
	var t: TerritoryLogic = scene.terr
	var book: ResidentBook = t.book
	var p: Dictionary = book.by_id(pick)
	if p.is_empty():
		detail_label("사람을 고르면 여기에 자세히 나와요.", 13, CozyTheme.INK2)
		return
	var table: ResidentTable = book.table
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var face := TextureRect.new()
	face.texture = PixelArt.servant(int(p.id), String(p.get("gender", "")))
	face.custom_minimum_size = Vector2(44, 44)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(face)
	var info := VBoxContainer.new()
	info.add_theme_constant_override("separation", 0)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_label := Label.new()
	name_label.name = "DetailName"
	name_label.text = "%s %s" % [p.name, {"m": "♂", "f": "♀"}.get(p.get("gender", ""), "")]
	name_label.add_theme_font_size_override("font_size", 18)
	var rank: String = book.rank_label(p)
	if rank == "":
		info.add_child(name_label)
	else:  # 이름 옆 「★3」 (C-258)
		var name_line := HBoxContainer.new()
		name_line.add_theme_constant_override("separation", 6)
		name_line.add_child(name_label)
		var rank_mark := Label.new()
		rank_mark.name = "DetailRank"
		rank_mark.text = rank
		rank_mark.tooltip_text = book.rank_tip(p)
		rank_mark.mouse_filter = Control.MOUSE_FILTER_STOP
		rank_mark.add_theme_font_size_override("font_size", 13)
		rank_mark.add_theme_color_override("font_color", CozyTheme.WARN)
		name_line.add_child(rank_mark)
		info.add_child(name_line)
	var sub := Label.new()
	sub.name = "DetailSub"
	sub.text = "%s · %s" % [book.years_text(p), table.races.get(p.race, p.race)]
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", CozyTheme.INK2)
	info.add_child(sub)
	var job := Label.new()
	job.text = book.job_text(p)
	job.add_theme_font_size_override("font_size", 13)
	job.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(job)
	var bond: Button = ResidentSide.bond_button(scene, p, "DetailBond")  # 상태창과 같은 분홍 한 줄 (C-256), 누르면 상대를 고름
	if bond != null:
		var other: int = int(scene.terr.life.bond_of(int(p.id)).id)
		for c in bond.pressed.get_connections():
			bond.pressed.disconnect(c.callable)
		bond.tooltip_text = "누르면 %s" % book.by_id(other).name
		bond.pressed.connect(func() -> void:
			pick = other
			refresh())
		info.add_child(bond)
	head.add_child(info)
	detail.add_child(head)
	_detail_skills(p, table)
	var bars := GridContainer.new()
	bars.columns = 3
	bars.add_theme_constant_override("h_separation", 6)
	bars.add_theme_constant_override("v_separation", 2)
	for stat: Array in [["포만감", int(p.satiety), true, "satiety"], ["피로", int(p.fatigue), false, "fatigue"], ["혈액량", int(p.blood_vol), true, "blood_vol"]]:  # 건강은 화면에서 뺌 (C-158)
		var key := Label.new()
		key.text = String(stat[0])
		key.custom_minimum_size.x = 44
		key.add_theme_font_size_override("font_size", 13)
		key.add_theme_color_override("font_color", CozyTheme.INK2)
		bars.add_child(key)
		bars.add_child(scene.mini_bar(int(stat[1]), bool(stat[2]), 120.0))
		var num := Label.new()
		num.text = ("%d %s" % [int(stat[1]), book.bar_stage_text(String(stat[3]), int(stat[1]))]).strip_edges()
		num.add_theme_font_size_override("font_size", 13)
		bars.add_child(num)
	detail.add_child(bars)
	detail_label(("기분 %d %s" % [mood, book.bar_stage_text("mood", mood)]).strip_edges(), 14, CozyTheme.INK)
	var att: String = book.attitude(p, mood)  # 태도와 그 이유 한 줄 (C-158)
	detail_label("태도 %s %s · %s" % [book.attitude_icon(att), book.attitude_name(att), book.attitude_reason(p)], 12, attitude_color(att)).name = "DetailAttitude"
	var reasons: Array[Dictionary] = book.mood_reasons(p)
	for r in reasons.slice(0, 6):
		detail_label("· %s %+d" % [r.text, r.value], 13, CozyTheme.GOOD if int(r.value) > 0 else (CozyTheme.BAD if int(r.value) < 0 else CozyTheme.INK2))
	var memories: Array = p.get("memories", [])
	if not memories.is_empty():  # 최근 생각 한 줄 = 기억에서 가장 최근
		detail_label("「%s」" % String((memories[-1] as Dictionary).get("text", "")), 13, CozyTheme.INK2).name = "DetailThought"
	_detail_buttons(p)


## 특성 · 솜씨
func _detail_skills(p: Dictionary, table: ResidentTable) -> void:
	var traits: PackedStringArray = []
	for id: String in p.get("traits", []):
		traits.append(table.trait_name(id))
	detail_label("특성: " + (" · ".join(traits) if not traits.is_empty() else "없음"), 13, CozyTheme.INK)
	var skills: PackedStringArray = []
	for key: String in p.get("skills", {}):
		skills.append("%s %s" % [table.skills.get(key, key), "★".repeat(int(p.skills[key]))])
	detail_label("솜씨: " + (", ".join(skills) if not skills.is_empty() else "없음"), 12, GOLD if not skills.is_empty() else CozyTheme.INK2).name = "DetailSkills"


## 맨 아래 단추: 위치 · 상태창
func _detail_buttons(p: Dictionary) -> void:
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	var go := Button.new()
	go.name = "DetailGo"
	go.text = "◎ 위치"
	go.focus_mode = Control.FOCUS_NONE
	go.pressed.connect(look_at_person.bind(int(p.id)))
	buttons.add_child(go)
	var status := Button.new()
	status.name = "DetailStatus"
	status.text = "상태창 ▸"
	status.focus_mode = Control.FOCUS_NONE
	status.tooltip_text = "일 · 집 / 기분 / 사람 탭"
	var pid: int = int(p.id)
	status.pressed.connect(func() -> void: scene.select_person("p:%d" % pid))
	buttons.add_child(status)
	detail.add_child(buttons)


func detail_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 200
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	detail.add_child(label)
	return label
