class_name ResidentManager
extends PanelContainer
## 사람 큰 창 (영지민 · 동료 · 관리인 탭, screens.md ⑮): 왼쪽 = 게시판에 붙은 사람 쪽지 (한 줄에 얼굴 · 이름 · 하는 일 · 솜씨 · 기분 · 걱정거리), 오른쪽 = 고른 사람.
## 맨 위 카드 다섯 = 먼저 봐야 할 사람 수 (누르면 그 사람만, 「빈자리 채우기」 · 「빈 침대로」로 한 번에 고침).
## 웹으로 치면 관리자 페이지의 「할 일 카드 + 목록 + 상세 패널」. 열림 상태는 scene.side_view == "residents" 하나로 정하고,
## 보이는 탭은 tab ("residents" · "hunter" · "sup"). 여는 길은 scene.open_people 하나 (6 · 2 키 · 자원 바 사람 칸 · 도구 줄 · 경고).
## 동료 · 관리인 탭 내용은 CompanionTable (탭마다 이름 찾기 · 고른 사람 · 정렬 · 거르기를 따로 기억).

const SIZE: Vector2 = LordLook.WINDOW  # 영주 메뉴 다섯 창과 같은 크기 · 같은 자리
const GOLD: Color = CozyTheme.WARN
const IDLE_BG: Color = Color("fff3bf")  # 연한 레몬 (노는 사람이 많아도 창이 노랗게 되지 않게)
const PICK_BORDER: Color = CozyTheme.LEAF
const HEART: Color = CozyTheme.ROSE
const DETAIL_W: float = 322.0
## 처음 순서 (「상태」 머리글): 일이 없는 사람 → 걱정거리가 있는 사람 → 나머지
const CARE: String = "care"
## 표 칸: [key, 머리글, 폭, 정렬 가능]
const COLUMNS: Array = [
	["check", "", 24.0, false],
	["name", "이름", 172.0, true],
	["work", "하는 일", 176.0, true],
	["skill", "솜씨", 90.0, true],
	["mood", "기분", 84.0, true],
	[CARE, "상태", 120.0, true],
]
const GAP: int = 4
## 줄 · 머리줄 높이: 칸 상자(make_cell)는 글 길이와 상관없이 이 크기로 고정
const ROW_H: float = 38.0
const HEAD_H: float = 24.0
## 처음 누를 때 방향: true = 큰 값(또는 나쁜 쪽)이 위. 다시 누르면 반대
const FIRST_DESC: Dictionary = {CARE: false, "name": false, "work": false, "skill": true, "mood": false}
## 먼저 볼 사람 카드: [거르기 key, 이름, 그림, 있을 때 바탕, 툴팁]
const CARE_CARDS: Array = [
	["free", "일 없음", "craft", CozyTheme.LEMON, "일이 없는 사람"],
	["homeless", "노숙", "house", CozyTheme.PINK, "집이 없어 바닥에서 자는 사람"],
	["shut", "겁에 질림", "scared_mark", CozyTheme.LILAC, "겁에 질려 오늘 일을 못 하는 사람 (내일은 다시 나옴)"],
	["worn", "지침·배고픔", "fatigue", CozyTheme.PEACH, "너무 지쳤거나 배고픈 사람"],
	["unrest", "원망", "heart", CozyTheme.PINK, "영주를 원망하거나 떠날 마음을 먹은 사람"],
]
## 하는 일로 거르기: [key, 글, 그림]. 「빈혈」은 경고에서 왔을 때만 한 칸 더
const FILTERS: Array = [["", "전부", ""], ["build", "건축", "craft"], ["gather", "채집", "wood"], ["food", "식량", "food"], ["cook", "요리", "satiety"]]

## 탭: [id, 글]
const TABS: Array = [["residents", "영지민"], ["hunter", "동료"], ["sup", "관리인"]]
const TAB_ICONS: Dictionary = {"residents": "servants", "hunter": "companion", "sup": "orders"}

var scene: TerritoryScene
## 보이는 탭 · 동료 · 관리인 탭 내용 {"hunter": CompanionTable, "sup": CompanionTable}
var tab: String = "residents"
var tables: Dictionary = {}
## 정렬 칸 · 반대로 · 이름 찾기 · 상세에 보이는 사람 · 체크한 사람 {id: true}
var sort_key: String = CARE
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
var bottom: PanelContainer
var _multi: HBoxContainer
var quiet: HBoxContainer
var detail: VBoxContainer
var _detail_scroll: ScrollContainer
var foot: HBoxContainer


func _init(p_scene: TerritoryScene) -> void:
	scene = p_scene
	name = "ResidentManager"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = CozyTheme.theme()  # 밝은 종이 (C-217)
	add_theme_stylebox_override("panel", CozyTheme.window(6.0))
	custom_minimum_size = SIZE
	var outer: VBoxContainer = DayKit.column(6)
	add_child(outer)
	tables = {"hunter": CompanionTable.new(self, "hunter"), "sup": CompanionTable.new(self, "sup")}
	_build_title_row(outer)
	var body: HBoxContainer = DayKit.row(8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(body)
	_build_board(body)
	_build_detail_panel(body)


## 머리: 탭 셋 「영지민 n」 · 「동료 n」 · 「관리인 n」 (C-238) + 오른쪽 ✕. 영주 메뉴 창의 머리와 같은 띠 · 같은 그림 크기
func _build_title_row(outer: VBoxContainer) -> void:
	var band := PanelContainer.new()
	band.custom_minimum_size.y = LordLook.HEAD
	band.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PEACH, CozyTheme.edge(CozyTheme.PEACH), 4.0))
	outer.add_child(band)
	var title_row: HBoxContainer = DayKit.row(DayKit.TIGHT)
	band.add_child(title_row)
	_tabs = DayKit.row(DayKit.TIGHT)
	_tabs.name = "PeopleTabs"
	_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_tabs)
	for entry: Array in TABS:
		var tab_button: Button = DayKit.pick_card(false, set_tab.bind(String(entry[0])), "PeopleTab_" + String(entry[0]), CozyTheme.PAPER2)
		CozyTheme.style_button(tab_button, CozyTheme.PAPER2, 4.0)  # 영주 메뉴의 탭과 같은 높이 (38)
		tab_button.custom_minimum_size = Vector2(0, 38)
		tab_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab_button.tooltip_text = "Tab · ← → 로 옆 탭"
		var pic: TextureRect = DayKit.picture(LordLook.icon(String(TAB_ICONS[entry[0]])), 32.0)
		pic.name = "Art"
		tab_button.add_child(pic)
		var dot: Label = DayKit.text("●", DayKit.NOTE, CozyTheme.ROSE)  # 새 동료 ● (영주 메뉴 「동료」와 같음)
		dot.name = "NewDot"
		dot.visible = false
		dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		dot.offset_left = -18
		dot.offset_top = 2
		tab_button.add_child(dot)
		_tabs.add_child(tab_button)
	var shut: Button = DayKit.button("✕", "plain", func() -> void: scene.close_selection(), "ManagerClose")
	shut.custom_minimum_size = Vector2(40, 38)
	shut.tooltip_text = "닫기 (Esc)"
	title_row.add_child(shut)


## 왼쪽: 나무 게시판 — 위 종이 (먼저 볼 사람 카드 · 거르기 · 이름 찾기) → 머리줄 → 사람 쪽지 → 맨 아래 띠
func _build_board(body: HBoxContainer) -> void:
	var board := PanelContainer.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inset := StyleBoxEmpty.new()
	inset.set_content_margin_all(8.0)
	board.add_theme_stylebox_override("panel", inset)
	board.draw.connect(func() -> void:
		LordLook.box(board, Rect2(Vector2.ZERO, board.size), Color("7a4a2c"), LordLook.DARK, 4.0)
		for y in range(46, int(board.size.y) - 10, 46):  # 널빤지 결
			board.draw_rect(Rect2(6, y, board.size.x - 12, 2), Color("5d3520")))
	body.add_child(board)
	var left: VBoxContainer = DayKit.column(5)
	board.add_child(left)
	var sheet: PanelContainer = paper(6.0)
	left.add_child(sheet)
	var tools: VBoxContainer = DayKit.column(6)
	sheet.add_child(tools)
	chips = DayKit.row(6)
	tools.add_child(chips)
	var second: HBoxContainer = DayKit.row(6)
	tools.add_child(second)
	filter_row = DayKit.row(4)
	filter_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	second.add_child(filter_row)
	_search_box = LineEdit.new()
	_search_box.name = "ResidentSearch"
	_search_box.placeholder_text = "이름 찾기"
	_search_box.clear_button_enabled = true
	_search_box.custom_minimum_size.x = 160
	_search_box.add_theme_font_size_override("font_size", DayKit.BODY)
	_search_box.text_changed.connect(func(text: String) -> void:
		if tab == "residents":
			search = text.strip_edges()
		else:
			(tables[tab] as CompanionTable).search = text.strip_edges()
		refresh())
	second.add_child(_search_box)
	var head_strip: PanelContainer = paper(0.0)  # 머리줄을 줄 안 칸과 같은 자리로 (줄 HBox는 왼쪽 4 · 오른쪽 6 안쪽)
	var strip_look: StyleBox = head_strip.get_theme_stylebox("panel")
	strip_look.content_margin_left = 4.0
	strip_look.content_margin_right = 6.0
	head_row = DayKit.row(GAP)
	head_row.name = "ResidentHead"
	head_strip.add_child(head_row)
	left.add_child(head_strip)
	rows = DayKit.column(3)
	rows.name = "ResidentRows"
	_scroll = DayKit.scroll(rows)
	_scroll.name = "ResidentScroll"
	left.add_child(_scroll)
	bottom = paper(4.0)
	left.add_child(bottom)
	var both: VBoxContainer = DayKit.column(0)
	bottom.add_child(both)
	_multi = DayKit.row(6)
	_multi.name = "MultiBar"
	both.add_child(_multi)
	quiet = DayKit.row(6)
	both.add_child(quiet)


## 오른쪽: 고른 사람 (종이 한 장) + 늘 보이는 맨 아래 단추
func _build_detail_panel(body: HBoxContainer) -> void:
	var right: PanelContainer = paper(10.0)
	right.custom_minimum_size.x = DETAIL_W
	body.add_child(right)
	var col: VBoxContainer = DayKit.column(8)
	right.add_child(col)
	detail = DayKit.column(6)
	detail.name = "ResidentDetail"
	_detail_scroll = DayKit.scroll(detail)
	col.add_child(_detail_scroll)
	foot = DayKit.row(6)
	col.add_child(foot)


static func paper(margin: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER, CozyTheme.HONEY, margin))
	return panel


## 영주 메뉴 창과 같은 키: ↑ ↓ 옆 사람 · Tab ← → 옆 탭 · Enter 오른쪽의 큰 단추 (이름을 치는 중엔 글 칸이 먼저 받음)
func _input(event: InputEvent) -> void:  # Tab은 글 칸 옮기기 · 저장소 키보다 먼저 받아야 함
	var view: Viewport = get_viewport()  # 닫으면서 트리에서 빠지면 나중에는 null
	var click := event as InputEventMouseButton
	if click != null and visible and click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and not ConfirmBox.is_open() and not GameStore.now.guide_busy() and not get_global_rect().has_point(click.position):
		scene.close_selection()  # 바깥을 누르면 닫힘. 누름은 그대로 아래로 (영주 메뉴 창과 같음)
		return
	if not visible or not event is InputEventKey or not event.is_pressed() or _search_box.has_focus() or ConfirmBox.is_open() or GameStore.now.guide_busy():
		return
	var turn: int = int(event.is_action_pressed("ui_focus_next", false, true) or event.is_action_pressed("ui_right", false, true)) - int(event.is_action_pressed("ui_focus_prev", false, true) or event.is_action_pressed("ui_left", false, true))
	var step: int = int(event.is_action_pressed("ui_down", true, true)) - int(event.is_action_pressed("ui_up", true, true))
	if turn != 0:
		var ids: Array = TABS.map(func(entry: Array) -> String: return entry[0])
		set_tab(ids[posmod(ids.find(tab) + turn, ids.size())])
	elif step != 0 and tab != "residents":
		(tables[tab] as CompanionTable).step(step)
	elif event.is_action_pressed("ui_text_submit", false, true):
		if tab != "residents":
			(tables[tab] as CompanionTable).main_act()
		elif pick > 0:
			scene.select_person("p:%d" % pick)
	elif step != 0 and rows.get_child_count() > 0:
		var at: Node = rows.get_node_or_null("ResidentRow_%d" % pick)
		var next: int = clampi((at.get_index() if at != null else -1) + step, 0, rows.get_child_count() - 1)
		pick = int(String(rows.get_child(next).name).get_slice("_", 1))
		refresh()
		_scroll.ensure_control_visible.call_deferred(rows.get_child(next))
	else:
		return
	view.set_input_as_handled()


## 이 이름의 줄이 보이게 굴림
func show_row(row_name: String) -> void:
	var row: Control = rows.get_node_or_null(row_name)
	if row != null:
		_scroll.ensure_control_visible.call_deferred(row)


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
	sort_key = sort if FIRST_DESC.has(sort) else CARE
	sort_rev = false
	checked.clear()


## 탭마다 보던 자리 (스크롤)
var _seen: Dictionary = {}


## 탭을 바꿈 (id가 있으면 그 사람을 고른 채, 거르기 · 이름 찾기는 풂). scene._open_people이 부름
func open_tab(id: String, person: String = "") -> void:
	_seen[tab] = _scroll.scroll_vertical
	tab = id if tables.has(id) or id == "residents" else "residents"
	if person != "" and tables.has(tab):
		var table: CompanionTable = tables[tab]
		table.pick = person
		table.filter = ""
		table.search = ""
	_search_box.text = search if tab == "residents" else (tables[tab] as CompanionTable).search
	_scroll.set_deferred("scroll_vertical", int(_seen.get(tab, 0)))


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
		button.size_flags_stretch_ratio = 1.25 if tab == id else 1.0
		if tab == id:  # 영주 메뉴의 지금 탭과 같은 제목 글씨
			GameTheme.title(button, 20)
		else:
			button.remove_theme_font_override("font")
			button.add_theme_font_size_override("font_size", DayKit.HEAD)
		# 그림은 가운데 글 바로 왼쪽에
		var wide: float = button.get_theme_font("font").get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
		(button.get_node("Art") as Control).set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		(button.get_node("Art") as Control).position -= Vector2(wide / 2.0 + 24.0, 0)
		(button.get_node("NewDot") as Control).visible = id == "hunter" and news


func refresh() -> void:
	if tab == "hunter" and scene.the_run.menu_news().has("companions"):  # 동료 탭을 보면 새 동료 ● 가 사라짐
		scene.the_run.see_menu("companions")
		scene.lord_menu.refresh()
	_fill_tabs()
	if tab != "residents":
		for box: Node in [chips, filter_row, head_row, rows, _multi, quiet, detail, foot]:
			_clear(box)
		_multi.visible = false
		quiet.visible = true
		(tables[tab] as CompanionTable).fill()
		bottom.visible = quiet.get_child_count() > 0
		foot.visible = foot.get_child_count() > 0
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
		var none: PanelContainer = paper(20.0)
		none.add_child(DayKit.empty("맞는 사람이 없어요", LordLook.icon("servants")))
		rows.add_child(none)
	bottom.visible = true
	foot.visible = true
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
		"shut":  # 겁에 질려 오늘 일을 못 함
			return t.secret.is_shut(p)
		"free", "anemia":
			return WorkReport.resident_matches(t, p, filter)
		"worn":  # 지침 · 배고픔
			return WorkReport.resident_matches(t, p, "tired") or t.hunger_stage(p) > 0
		"unrest":  # 태도 원망 · 떠날 마음 (C-158)
			return t.book.attitude(p) in ["grudge", "leaving"]
		"bond":  # ♥ 관계가 있는 사람 (C-256, 위 칩)
			return not t.life.bond_of(int(p.id)).is_empty()
	return p.job == filter


## 일이 없는 사람은 맨 위 (그 안에서도 같은 정렬). 처음 순서 (CARE)는 그다음이 걱정거리 있는 사람, 나머지는 고른 칸 순 → 이름순. 솜씨순만 노는 사람도 제 솜씨 묶음 안에 (C-340)
func _sort(list: Array[Dictionary], moods: Dictionary) -> void:
	var t: TerritoryLogic = scene.terr
	var idle: Dictionary = {}
	for p in t.idle_people():
		idle[p.id] = true
	var desc: bool = bool(FIRST_DESC.get(sort_key, false)) != sort_rev
	var skill_order: Array = t.book.table.skills.keys()
	var care: Dictionary = {}
	if sort_key == CARE:
		for p in list:
			care[p.id] = care_rank(p)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if sort_key == "skill":
			return _skill_less(a, b, desc, skill_order)
		var ia: bool = idle.has(a.id)
		var ib: bool = idle.has(b.id)
		if ia != ib:
			return ia
		if sort_key == CARE and care[a.id] != care[b.id]:
			return (care[a.id] < care[b.id]) != sort_rev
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
	return String(p.name) if sort_key == "name" else ""


## 처음 순서의 앞자리: 오늘 일을 못 하는 걱정 (0) → 다른 걱정 (1) → 걱정 없음 (2)
func care_rank(p: Dictionary) -> int:
	var list: Array[Dictionary] = PersonLook.troubles(scene.terr, p)
	if list.is_empty():
		return 2
	return 0 if String(list[0].id) in ["leaving", "shut", "strike", "homeless", "hurt"] else 1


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

## 먼저 볼 사람 카드 다섯: [그림] 이름 / 큰 수 (누르면 그 사람만). 「일 없음」 · 「노숙」은 한 번에 고치는 단추까지
func _fill_chips() -> void:
	_clear(chips)
	var t: TerritoryLogic = scene.terr
	var homeless: Array[Dictionary] = t.book.homeless()
	for entry: Array in CARE_CARDS:
		var key: String = entry[0]
		var count: int = t.book.people.filter(func(p: Dictionary) -> bool: return matches(p, key, homeless)).size()
		var fix: Button = null
		if count > 0 and key == "free":
			fix = small_button("채우기", _ask_auto.bind(false), "AutoFill", "노는 사람을 빈 칸에. 솜씨가 맞는 사람부터, 식당과 건축소를 먼저")
		elif count > 0 and key == "homeless":
			if t.free_adult_beds() > 0:
				fix = small_button("빈 침대로", _house_all, "HouseAll", "집 없는 사람을 빈 침대에 (기분이 좋아지는 집부터)")
			else:
				fix = small_button("집 짓기", PersonLook.open_homes.bind(scene), "HouseAll", "빈 침대가 없어요. 짓기 목록의 「집」을 엽니다")
		var tex: Texture2D = PixelArt.texture("ui", "scared_mark") if key == "shut" else LordLook.icon(String(entry[2]))
		var on: bool = scene.resident_filter == key
		care_card(key, String(entry[1]), str(count), count > 0, tex, entry[3], on, "%s %d명" % [entry[4], count],
			func() -> void: set_filter("" if scene.resident_filter == key else key), fix)


## 먼저 볼 카드 한 장 (세 탭이 같이 씀, 이름 HeaderChip_<key>): [그림] 이름 / 큰 수 [고치는 단추]. 0이면 흐림
func care_card(key: String, title: String, value: String, live: bool, tex: Texture2D, tint: Color, on: bool, tip: String, press: Callable, fix: Button = null) -> Button:
	var card: Button = DayKit.pick_card(on, press, "HeaderChip_" + key, tint if live else CozyTheme.PAPER2)
	card.custom_minimum_size = Vector2(0, 50)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.tooltip_text = "%s\n%s" % [tip, "다시 누르면 모두 보기" if on else "누르면 이 사람들만"]
	var line: HBoxContainer = DayKit.row(6)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
	card.add_child(line)
	line.add_child(DayKit.picture(tex, 32.0))
	var words: VBoxContainer = DayKit.column(-2)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	words.add_child(DayKit.text(title, DayKit.NOTE, CozyTheme.INK if live else CozyTheme.INK2))
	words.add_child(DayKit.text(value, DayKit.HEAD, CozyTheme.INK if live else CozyTheme.INK3))
	if not live:
		line.modulate.a = 0.6
	if fix != null:
		line.add_child(fix)
	DayKit.let_through(card)
	chips.add_child(card)
	card.custom_minimum_size.x = line.get_combined_minimum_size().x + 14.0  # 글이 안 잘리게
	return card


func small_button(words: String, act: Callable, node_name: String, tip: String) -> Button:
	var b: Button = DayKit.button(words, "plain", act, node_name)
	b.add_theme_font_size_override("font_size", DayKit.NOTE)
	b.custom_minimum_size.y = 30
	b.tooltip_text = tip
	b.disabled = scene.day_done
	CozyTheme.style_button(b, CozyTheme.MINT, 6.0)
	return b


## 노숙하는 사람을 모두 빈 침대로 (침대가 모자라면 거기서 멈춤)
func _house_all() -> void:
	var t: TerritoryLogic = scene.terr
	var moved: int = 0
	for p: Dictionary in t.book.homeless():
		if PersonLook.give_bed(t, p):
			moved += 1
	var left: int = t.book.homeless().size()
	scene.prompt.text = "%d명이 집에 들어갔어요.%s" % [moved, " 침대가 %d개 모자라요." % left if left > 0 else ""]
	scene.refresh()


func _fill_filters() -> void:
	_clear(filter_row)
	var filters: Array = FILTERS.duplicate()
	if scene.resident_filter == "anemia":
		filters.append(["anemia", "빈혈", "blood"])
	for entry: Array in filters:
		var key: String = entry[0]
		var count: int = scene.terr.book.people.filter(func(p: Dictionary) -> bool: return matches(p, key, [])).size()
		_filter_button("Filter_" + (key if key != "" else "all"), key, "%s %d" % [entry[1], count], String(entry[2]))
	var bonds: int = scene.terr.life.bond_pairs().size()
	if bonds > 0:  # 부부 · 연인 · 서로 좋아함 합친 쌍 수 (C-256)
		_filter_button("HeaderChip_bond", "bond", "%d쌍" % bonds, "heart").tooltip_text = "부부 · 연인 · 서로 좋아하는 쌍 (누르면 그 사람만)"


func _filter_button(node_name: String, key: String, words: String, icon: String) -> Button:
	return filter_tab(node_name, words, icon, scene.resident_filter == key, func() -> void: set_filter("" if scene.resident_filter == key else key))


func filter_tab(node_name: String, words: String, icon: String, on: bool, press: Callable) -> Button:
	var button: Button = DayKit.button(words, "tab", press, node_name)
	button.toggle_mode = true
	button.add_theme_font_size_override("font_size", DayKit.NOTE)
	button.custom_minimum_size.y = 30
	if icon != "":
		button.icon = LordLook.icon(icon)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.set_pressed_no_signal(on)
	filter_row.add_child(button)
	return button


## 아무도 안 골랐을 때의 아래 띠: 행복 · 공포 … [🔒 n] [모두 다시 배치] (C-308)
func _fill_quiet() -> void:
	_clear(quiet)
	var t: TerritoryLogic = scene.terr
	quiet.add_child(DayKit.picture(LordLook.icon("heart"), 16.0))
	quiet.add_child(DayKit.text("행복 %d" % t.happiness, DayKit.NOTE))
	var fear: Label = DayKit.text(FearText.gauge(t.rule_scale), DayKit.NOTE, CozyTheme.INK2)
	fear.mouse_filter = Control.MOUSE_FILTER_PASS
	fear.tooltip_text = "%s (%s): %s" % [FearText.gauge(t.rule_scale), t.secret.scale_name(), t.secret.scale_text()]
	quiet.add_child(fear)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quiet.add_child(gap)
	var locked: int = t.book.locked_people().size()
	if locked > 0:
		var unlock: Button = small_button("🔒 %d명 풀기" % locked, func() -> void:
			for p: Dictionary in t.book.locked_people():
				p.seat_lock = false
			refresh(), "AutoUnlock", "직접 앉힌 %d명은 자동으로 옮기지 않습니다. 누르면 자물쇠를 모두 풉니다" % locked)
		CozyTheme.style_button(unlock, CozyTheme.PAPER2, 6.0)
		quiet.add_child(unlock)
	quiet.add_child(small_button("모두 다시 배치", _ask_auto.bind(true), "AutoAll", "일하던 사람까지 다시 나눕니다. 직접 앉힌 사람은 그대로 둡니다"))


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
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 13)
		button.add_theme_color_override("font_color", GOLD if sort_key == key else CozyTheme.INK2)
		button.tooltip_text = "일이 없는 사람 · 걱정거리가 있는 사람부터" if key == CARE else "눌러서 %s 순으로 (다시 누르면 반대)" % String(col[1])
		button.pressed.connect(sort_by.bind(key))
		no_pad(button)  # 글 시작 x를 줄 안 값(Label · 일터 상자)과 같게
		head_row.add_child(make_cell(button, width, HEAD_H))


# ── 표 한 줄 ──────────────────────────────────────────

func _row(p: Dictionary, mood: int) -> Button:
	var t: TerritoryLogic = scene.terr
	var book: ResidentBook = t.book
	var id: int = int(p.id)
	var button := Button.new()
	button.name = "ResidentRow_%d" % id
	button.custom_minimum_size.y = ROW_H
	button.focus_mode = Control.FOCUS_NONE
	row_style(button, WorkReport.resident_matches(t, p, "free"), id == pick)
	var bond_text: String = t.life.bond_text(p)
	var skills: PackedStringArray = []
	for key: String in p.get("skills", {}):
		skills.append("%s %s" % [book.table.skills.get(key, key), "★".repeat(int(p.skills[key]))])
	button.tooltip_text = "%s · %s%s\n%s\n기분 %d · 피로 %d · 포만감 %d · 혈액량 %d\n솜씨: %s%s\n두 번 누르면 지도에서 보기" % [p.name, book.years_text(p), "\n" + bond_text if bond_text != "" else "", book.activity(p),
		mood, int(p.fatigue), int(p.satiety), int(p.blood_vol), ", ".join(skills) if not skills.is_empty() else "없음", "\n%s: %s" % [book.rank_label(p), book.rank_tip(p)] if book.rank_label(p) != "" else ""]
	button.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).double_click:
			look_at_person(id))
	button.pressed.connect(func() -> void:
		pick = id
		refresh())
	var row: HBoxContainer = DayKit.row(GAP)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.offset_left = 4
	row.offset_right = -6
	button.add_child(row)
	var interactive: Array[Control] = []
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
	_name_cell(p, id, bond_text, book.rank_label(p), row)
	_job_cell(p, book, id, row, interactive)
	_skill_cell(p, id, row)
	# 기분: 막대 + 수
	var mood_cell: HBoxContainer = DayKit.row(5)
	mood_cell.name = "RowBar_mood_%d" % id
	mood_cell.add_child(PersonLook.mood_bar(book, mood, 10.0))
	var number: Label = DayKit.text(str(mood), DayKit.NOTE, CozyTheme.BAD if mood < 30 else CozyTheme.INK2)
	number.custom_minimum_size.x = 22
	number.size_flags_vertical = Control.SIZE_FILL
	mood_cell.add_child(number)
	row.add_child(make_cell(mood_cell, _width("mood"), ROW_H))
	# 걱정거리: 가장 급한 것 하나 + 나머지 수
	var state: HBoxContainer = DayKit.row(4)
	state.name = "RowState_%d" % id
	var worries: Array[Dictionary] = PersonLook.troubles(t, p)
	if not worries.is_empty():
		state.add_child(PersonLook.badge(String(worries[0].text), worries[0].tint, DayKit.NOTE, "", worries[0].icon))
		if worries.size() > 1:
			state.add_child(DayKit.text("+%d" % (worries.size() - 1), DayKit.NOTE, CozyTheme.INK2))
		button.tooltip_text = button.tooltip_text.replace("\n두 번", "\n%s\n두 번" % "\n".join(worries.map(func(w: Dictionary) -> String: return "! " + String(w.why))))
	row.add_child(make_cell(state, _width(CARE), ROW_H))
	ignore_mouse(row, interactive)
	return button


## 얼굴 + 이름 ♂/♀ · 「★3」 · ♥
func _name_cell(p: Dictionary, id: int, bond_text: String, rank: String, row: HBoxContainer) -> void:
	var name_cell: HBoxContainer = DayKit.row(4)
	name_cell.add_child(DayKit.picture(PersonLook.head(p), 36.0))  # 머리 18×17의 두 배
	var name_label: Label = DayKit.text("%s %s" % [p.name, PersonLook.sex(p)], DayKit.BODY)
	name_label.name = "RowName_%d" % id
	name_cell.add_child(name_label)
	if bond_text != "":  # ♥ 관계 (C-256)
		var heart: Label = DayKit.text("♥", DayKit.NOTE, HEART)
		heart.name = "RowHeart_%d" % id
		name_cell.add_child(heart)
	if rank != "":  # 「★3」 (C-258)
		var rank_mark: Label = DayKit.text(rank, DayKit.NOTE, CozyTheme.WARN)
		rank_mark.name = "RowRank_%d" % id
		name_cell.add_child(rank_mark)
	row.add_child(make_cell(name_cell, _width("name"), ROW_H))


## 솜씨: 가장 높은 1개 「벌목 ★★」 (C-106)
func _skill_cell(p: Dictionary, id: int, row: HBoxContainer) -> void:
	var top: String = GateLogic.top_skill(p)
	var stars: int = int(p.skills[top]) if top != "" else 0
	var label: Label = DayKit.text("%s %s" % [scene.terr.book.table.skills.get(top, top), "★".repeat(stars)] if stars > 0 else "—", DayKit.NOTE, GOLD if stars > 0 else CozyTheme.INK3)
	label.name = "RowSkill_%d" % id
	row.add_child(make_cell(label, _width("skill"), ROW_H))


## 하는 일: 나오는 것의 그림 + 고르기 상자 (일이 없으면 초록 「일 정하기」. 펼치면 솜씨 맞는 건물 옆 「★ 추천」)
func _job_cell(p: Dictionary, book: ResidentBook, id: int, row: HBoxContainer, interactive: Array[Control]) -> void:
	var cell: HBoxContainer = DayKit.row(6)
	var place: Dictionary = PersonLook.work_of(scene.terr, p)
	cell.add_child(DayKit.picture(PersonLook.building_icon(scene.terr, place) if not place.is_empty() else null, 24.0))
	var job_pick := OptionButton.new()
	job_pick.name = "RowJob_%d" % id
	job_pick.focus_mode = Control.FOCUS_NONE
	job_pick.clip_text = true
	job_pick.fit_to_longest_item = false  # 기본값 true면 가장 긴 항목(「… ★ 추천」) 폭으로 늘어나 줄마다 칸이 밀림
	job_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	job_pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	job_pick.custom_minimum_size.y = 30
	job_pick.add_theme_font_size_override("font_size", DayKit.NOTE)
	job_pick.disabled = scene.day_done
	var places: Array = ResidentSide.workplace_items(scene, p, true)
	var job_keys: Array = []
	for i in places.size():
		job_keys.append(places[i][0])
		job_pick.add_item(String(places[i][1]))
		job_pick.set_item_disabled(i, bool(places[i][3]))
	var at: int = maxi(job_keys.find(int(p.work_pref)), 0)
	job_pick.select(at)
	job_pick.text = String(places[at][1]).trim_suffix(" ★ 추천") if not place.is_empty() else "일 정하기"  # 닫혀 있을 땐 추천 표시 없이
	job_pick.tooltip_text = book.job_text(p)
	CozyTheme.style_button(job_pick, CozyTheme.PAPER2 if not place.is_empty() else CozyTheme.MINT, 6.0)
	job_pick.item_selected.connect(func(index: int) -> void:
		book.seat_by_hand(p, int(job_keys[index]))
		scene.refresh())
	cell.add_child(job_pick)
	var box: Control = make_cell(cell, _width("work"), ROW_H)
	box.name = "Cell_RowJob_%d" % id
	row.add_child(box)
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
	if child is Label:
		(child as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER  # 이름 · 막대와 같은 높이에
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
		style.bg_color = IDLE_BG if idle else CozyTheme.PAPER
		if state == "hover" or state == "pressed":
			style.bg_color = style.bg_color.lerp(CozyTheme.PEACH, 0.5)
		if picked:
			style.border_color = PICK_BORDER
			style.set_border_width_all(2)
		elif state == "focus":
			style.draw_center = false
		style.set_corner_radius_all(3)
		button.add_theme_stylebox_override(state, style)


# ── 아래 띠: 여러 명 고르기 ────────────────────────

func _fill_multi() -> void:
	_clear(_multi)
	_clear(quiet)
	_multi.visible = not checked.is_empty()
	quiet.visible = checked.is_empty()
	if checked.is_empty():
		_fill_quiet()
		return
	var count: Label = DayKit.text("%d명 고름" % checked.size(), DayKit.BODY)
	count.name = "MultiCount"
	_multi.add_child(count)
	var work := OptionButton.new()
	work.name = "MultiWork"
	work.focus_mode = Control.FOCUS_NONE
	work.fit_to_longest_item = false
	work.custom_minimum_size = Vector2(150, 30)
	work.add_theme_font_size_override("font_size", DayKit.NOTE)
	work.disabled = scene.day_done
	CozyTheme.style_button(work, CozyTheme.MINT, 6.0)
	var places: Array = ResidentSide.workplace_items(scene, {"work_pref": -1})
	work.add_item("일터 한꺼번에")
	work.set_item_disabled(0, true)
	for entry: Array in places:
		work.add_item(String(entry[1]))
	work.select(0)
	work.item_selected.connect(func(index: int) -> void:
		if index > 0:
			seat_checked(int(places[index - 1][0])))
	_multi.add_child(work)
	var rest: Button = small_button("쉬게 하기", rest_checked, "MultiRest", "고른 사람 모두 근무 「쉬기」 (일 안 하고 잠)")
	CozyTheme.style_button(rest, CozyTheme.PEACH, 6.0)
	_multi.add_child(rest)
	var block: String = scene.terr.book.dismiss_block(_chosen())
	var away: Button = small_button("떠나보내기", send_away_checked, "MultiSendAway", block if block != "" else "고른 사람을 영지에서 내보냄")
	away.disabled = scene.day_done or block != ""
	CozyTheme.style_button(away, CozyTheme.PINK, 6.0)
	_multi.add_child(away)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_multi.add_child(gap)
	var clear: Button = small_button("고르기 풀기", func() -> void:
		checked.clear()
		refresh(), "MultiClear", "")
	CozyTheme.style_button(clear, CozyTheme.PAPER2, 6.0)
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
	_clear(foot)
	var book: ResidentBook = scene.terr.book
	var p: Dictionary = book.by_id(pick)
	if p.is_empty():
		detail.add_child(DayKit.empty("왼쪽에서 사람을 고르세요", LordLook.icon("servants")))
		return
	detail.add_child(_detail_head(p))
	var strip: Control = PersonLook.trouble_strip(scene, p, DayKit.NOTE)
	if strip != null:
		detail.add_child(strip)
	# 어울리는 일터: 한 번 눌러 앉힘
	detail.add_child(title_text("어울리는 일터" if PersonLook.work_of(scene.terr, p).is_empty() else "옮길 만한 일터"))
	detail.add_child(PersonLook.place_cards(scene, p, DayKit.NOTE, scene.refresh))
	# 기분과 까닭
	var mood_line: HBoxContainer = DayKit.row(8)
	mood_line.add_child(title_text("기분"))
	mood_line.add_child(PersonLook.mood_bar(book, mood, 12.0))
	mood_line.add_child(DayKit.text(("%d %s" % [mood, book.bar_stage_text("mood", mood)]).strip_edges(), DayKit.BODY, CozyTheme.BAD if mood < 30 else CozyTheme.INK))
	detail.add_child(mood_line)
	detail.add_child(PersonLook.reason_rows(book.mood_reasons(p), DayKit.NOTE, 5))
	var att: String = book.attitude(p, mood)  # 태도와 그 이유 한 줄 (C-158)
	detail_label(("%s " % book.attitude_icon(att) if book.attitude_icon(att) != "·" else "") + book.attitude_reason(p), DayKit.NOTE, attitude_color(att)).name = "DetailAttitude"
	detail.add_child(title_text("재주 · 특성"))
	var traits: HFlowContainer = PersonLook.traits_row(book, p, DayKit.NOTE)
	traits.name = "DetailSkills"
	detail.add_child(traits)
	detail.add_child(title_text("몸"))
	detail.add_child(PersonLook.body_lines(book, p))
	var memories: Array = p.get("memories", [])
	if not memories.is_empty():  # 최근 생각 한 줄 = 기억에서 가장 최근
		detail_label("「%s」" % String((memories[-1] as Dictionary).get("text", "")), DayKit.NOTE, CozyTheme.INK2).name = "DetailThought"
	_detail_buttons(p)


static func title_text(words: String) -> Label:
	return DayKit.text(words, DayKit.BODY)


## 큰 그림 · 이름 ★ · 나이 종족 · 지금 하는 일 · ♥
func _detail_head(p: Dictionary) -> HBoxContainer:
	var book: ResidentBook = scene.terr.book
	var head: HBoxContainer = DayKit.row(10)
	var photo: PanelContainer = DayKit.slot(PixelArt.servant(int(p.id), String(p.get("gender", ""))), 95.0, CozyTheme.SKY)  # 사람 18×29의 세 배
	(photo.get_child(0) as Control).custom_minimum_size.x = 66
	head.add_child(photo)
	var info: VBoxContainer = DayKit.column(2)
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)
	var name_line: HBoxContainer = DayKit.row(6)
	info.add_child(name_line)
	var name_label: Label = DayKit.text("%s %s" % [p.name, PersonLook.sex(p)], DayKit.TITLE)
	name_label.name = "DetailName"
	name_line.add_child(name_label)
	var rank: String = book.rank_label(p)
	if rank != "":  # 「★3」 (C-258)
		var rank_mark: Label = DayKit.text(rank, DayKit.BODY, CozyTheme.WARN)
		rank_mark.name = "DetailRank"
		rank_mark.tooltip_text = book.rank_tip(p)
		rank_mark.mouse_filter = Control.MOUSE_FILTER_STOP
		name_line.add_child(rank_mark)
	var sub: Label = DayKit.text("%s · %s" % [book.years_text(p), book.table.races.get(p.race, p.race)], DayKit.NOTE, CozyTheme.INK2)
	sub.name = "DetailSub"
	info.add_child(sub)
	info.add_child(DayKit.text(PersonLook.job_line(scene.terr, p), DayKit.BODY, CozyTheme.INK, 120.0))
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
	return head


## 맨 아래 단추: 지도에서 보기 · 자세히 (집 · 근무 · 사혈 · 떠나보내기)
func _detail_buttons(p: Dictionary) -> void:
	var id: int = int(p.id)
	var go: Button = DayKit.button("지도에서 보기", "plain", look_at_person.bind(id), "DetailGo")
	foot.add_child(go)
	var status: Button = DayKit.button("집 · 근무 ▸", "plain", func() -> void: scene.select_person("p:%d" % id), "DetailStatus")
	status.tooltip_text = "이 사람의 창: 집 · 근무 · 사혈 · 사이 · 일지 · 떠나보내기"
	foot.add_child(status)
	for b: Button in [go, status]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL


func detail_label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 200
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	detail.add_child(label)
	return label
