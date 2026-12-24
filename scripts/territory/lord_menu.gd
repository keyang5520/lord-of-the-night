class_name LordMenu
extends Control
## 왼쪽 위 「영주」 탭 (C-092 · C-218, screens.md ⑧-1): 밝은 종이 판 = 영주 동그라미 + 큰 레벨 패.
## 동그라미를 누르면 아래로 작은 동그라미 (인벤토리 · 칙령 · 상태창 · 동료 · 파티 · 피의 도감),
## 작은 동그라미를 누르면 가운데 창. 웹으로 치면 화면 구석 플로팅 버튼 (FAB) + 펼쳐지는 메뉴 + 가운데 모달.
## 시계는 안 멈춤 (서재 창처럼). 밤에는 없음 (영지 화면에서만).
## 자신은 화면 전체를 덮지만 마우스는 그대로 통과 (IGNORE) — 바깥을 누르면 접히는 것만 여기서 봄.

const BIG: float = 76.0
const SMALL: float = 44.0
const MARGIN: float = 8.0
## 영주 얼굴 (C-237): 오리는 칸 수 (가로 = 세로) · 머리 높이 (리본 ~ 턱). 그림의 머리 꼭대기를 찾아 머리를 가운데 두고 둥글게 오림
const FACE_CELLS: int = 22
const HEAD_ROWS: int = 18
## 작은 동그라미: [id, 아이콘, 이름] — 위(영주 탭 바로 아래)부터 아래로
const ITEMS: Array[Array] = [
	["inventory", "backpack", "인벤토리"],
	["edicts", "scroll", "칙령"],
	["status", "bat", "상태창"],
	["companions", "sword", "동료"],
	["party", "users", "파티"],  # C-168: 밤 파티 고르기 (동료 바로 아래, 깃발 아이콘이 없어 users)
	["book", "droplet", "피의 도감"],
]
const SLOT_NAMES: Dictionary = {"weapon": "무기", "armor": "방어구", "accessory": "장신구"}

var scene: Node
## 영주 동그라미 (이름 LordButton, 안내 고리 대상) · 작은 동그라미 id → Button (이름 LordItem_<id>)
var lord_button: Button
## 영주 레벨 패 (이름 LordLevel, C-144): 누르면 상태창
var level_badge: LordLevel
## 영주 탭 판 (이름 LordCard, C-218)
var card: PanelContainer
var item_buttons: Dictionary = {}
var _items_box: VBoxContainer
var _rows: Dictionary = {}
var _dots: Dictionary = {}
var _bar: VBoxContainer
## 가운데 창 (이름 LordWindow) · 지금 연 창 id ("" = 닫힘)
var window: PanelContainer
var current: String = ""
## 창 머리 줄: 칙령 창에서는 핏빛 띠 (C-295), 나머지 창은 바탕 없음
var _band: PanelContainer
var _title: Label
var _close_button: Button
var _scroll: ScrollContainer
var _content: VBoxContainer
## 칙령 창 상태 (EdictPanel) · 상태창에서 펼친 장비 칸
var _edict_state: Dictionary = {}
## 동료 카드 창에서 보는 탭 (C-275): "hunter" 동료 · "sup" 감독관. 열 때마다 동료부터
var _comp_tab: String = "hunter"
## 상태창 (C-093): 영주 · 동료 같은 모양의 큰 가로 창
var status: StatusScreen


func _init(p_scene: Node) -> void:
	scene = p_scene
	name = "LordMenu"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bar = VBoxContainer.new()
	_bar.name = "LordBar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.add_theme_constant_override("separation", 6)
	add_child(_bar)
	_items_box = VBoxContainer.new()
	_items_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_items_box.add_theme_constant_override("separation", 6)
	_items_box.visible = false
	for entry: Array in ITEMS:
		var id: String = entry[0]
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		var button := _round(entry[1], SMALL)
		button.name = "LordItem_" + id
		button.pressed.connect(func() -> void: open(id))
		row.add_child(button)
		var label := _caption(entry[2])
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(label)
		_items_box.add_child(row)
		item_buttons[id] = button
		_rows[id] = row
		_dots[id] = _dot(button, SMALL)
	card = PanelContainer.new()  # 밝은 종이 판 (시계 · 할 일 상자와 같은 모양, C-218)
	card.name = "LordCard"
	card.add_theme_stylebox_override("panel", CozyTheme.window(8.0))
	card.mouse_filter = Control.MOUSE_FILTER_STOP  # 판을 눌러도 아래 지도가 안 눌리게
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_bar.add_child(card)
	var lord_row := HBoxContainer.new()  # 영주 동그라미 + 오른쪽 레벨 패 (C-144)
	lord_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lord_row.add_theme_constant_override("separation", 8)
	card.add_child(lord_row)
	level_badge = LordLevel.new(true)
	level_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	level_badge.pressed.connect(func() -> void:
		if not (status.visible and status.unit_id == "lord"):
			open("status"))
	lord_button = _round("", BIG)
	lord_button.name = "LordButton"
	lord_button.tooltip_text = "영주 메뉴 (C)"
	var whole: Texture2D = PixelArt.unit("lord")
	if whole != null:
		lord_button.icon = _round_face(whole)
		lord_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # 도트는 또렷하게
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:  # 얼굴이 동그라미를 꽉 채우게 (22칸 × 3배)
			lord_button.get_theme_stylebox(state).set_content_margin_all((BIG - FACE_CELLS * 3.0) / 2.0)
	else:
		lord_button.icon = TerritoryHud.icon("bat")
	lord_button.pressed.connect(toggle)
	lord_row.add_child(lord_button)
	lord_row.add_child(level_badge)
	_dots["lord"] = _dot(lord_button, BIG)
	_bar.add_child(_items_box)
	_build_window()
	status = StatusScreen.new(scene)
	add_child(status)


func _ready() -> void:
	_place_bar()
	get_viewport().size_changed.connect(_place_bar)
	(func() -> void: level_badge.show_run(scene._run)).call_deferred()  # 붙은 뒤 한 번 (오른 경험치는 차오름)


func _place_bar() -> void:
	_bar.reset_size()
	_bar.position = Vector2(MARGIN, MARGIN)


## 가운데 창 자리: 화면 가운데, 영주 탭과 겹치면 그 아래로 (화면 안에서)
func _center_spot(box: Vector2) -> Vector2:
	var at: Vector2 = (size - box) / 2.0
	var tab := Rect2(_bar.position, card.size)
	if Rect2(at, box).intersects(tab):
		at.y = maxf(at.y, minf(tab.end.y + 6.0, size.y - box.y - MARGIN))
	return at.round()


# ── 펼치기 · 접기 ─────────────────────────────────────

func expanded() -> bool:
	return _items_box.visible


func is_open() -> bool:
	return expanded() or window.visible or status.visible


## 영주 동그라미: 펼침 ↔ 접힘 (창도 닫음)
func toggle() -> void:
	if is_open():
		close()
	else:
		expand()


func expand() -> void:
	if scene._tabs != null and scene._tabs.active == "library":  # 왼쪽 서재 창과 자리가 겹침 → 서재를 접음
		scene._tabs.toggle("")
	if scene._hud.log_visible():  # 왼쪽 아래 사건 기록과도 (C-219)
		scene._hud.close_popup()
	refresh()
	_items_box.visible = true
	lord_button.set_pressed_no_signal(true)
	var shown: Array[Control] = []
	for entry: Array in ITEMS:  # 위(인벤토리)부터 차례로 튀어나옴
		var row: Control = _rows[entry[0]]
		if row.visible:
			shown.append(row)
	for i in shown.size():
		var button: Button = shown[i].get_child(0) as Button
		button.pivot_offset = Vector2(SMALL, SMALL) / 2.0
		button.scale = Vector2(0.3, 0.3)
		shown[i].modulate.a = 0.0
		var tween := create_tween().set_parallel(true)
		tween.tween_property(button, "scale", Vector2.ONE, 0.15).set_delay(i * 0.03).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(shown[i], "modulate:a", 1.0, 0.1).set_delay(i * 0.03)
	_place_bar.call_deferred()


func close() -> void:
	_items_box.visible = false
	window.visible = false
	status.visible = false
	current = ""
	_edict_state.clear()
	lord_button.set_pressed_no_signal(false)
	_place_bar.call_deferred()


## 작은 동그라미 → 가운데 창 (같은 창이면 닫음). 연 창의 ●는 지움.
## 「동료」는 카드 창 (C-275, 늘 동료 탭부터). 장비창이 떠 있을 때 다시 누르면 카드 창으로 돌아옴. 사람 큰 창 (6 · 2 키)은 먼저 닫힘
func open(id: String) -> void:
	_close_people()
	var to_cards: bool = id == "companions" and status.visible
	if (window.visible or status.visible) and current == id and not to_cards and (id != "status" or status.unit_id == "lord"):
		window.visible = false
		status.visible = false
		current = ""
		refresh()
		return
	if not expanded():
		expand()
	current = id
	_comp_tab = "hunter"
	_edict_state.clear()
	scene._run.see_menu(id)
	if id == "status":
		window.visible = false
		show_status("lord")
		return
	status.visible = false
	window.visible = true
	refresh()


## 상태창의 「◂ 목록으로」: 카드 창에서 왔으면 보던 탭 그대로 카드 창 (C-275)
func back_to_cards() -> void:
	current = "companions"
	status.visible = false
	window.visible = true
	refresh()


## 상태창 (C-093): 영주 · 동료. from_cards = 카드 창에서 옴 (「◂ 목록으로」가 돌아갈 곳, C-275)
func show_status(unit_id: String, slot: String = "", pick_uid: int = 0, from_cards: bool = false) -> void:
	_close_people()
	current = "status" if unit_id == "lord" else "companions"
	window.visible = false
	status.from_cards = from_cards
	status.show_unit(unit_id, false, slot, pick_uid)  # 바로 아래 refresh()가 상태창도 그림 (C-233)
	_place_status.call_deferred()
	refresh()


## 사람 큰 창 (C-238)이 열려 있으면 닫음: 영주 메뉴 창과 겹치지 않게
func _close_people() -> void:
	if scene._side_view == "residents":
		scene._close_selection()


## 할 일 줄에서 바로 장비 칸으로 (C-235): 상태창 + 그 칸 격자, uid가 있으면 그 장비를 고른 채
func open_gear(unit_id: String, slot: String, uid: int = 0) -> void:
	if not expanded():
		expand()
	_edict_state.clear()
	scene._run.see_menu("status")
	show_status(unit_id, slot, uid)


## 도트 그림에서 머리를 가운데 두고 둥글게 오린 그림 (C-237: 그림 위 빈 줄이 바뀌어도 머리 꼭대기를 찾아 맞춤)
static func _round_face(whole: Texture2D) -> ImageTexture:
	var src: Image = whole.get_image()
	src.convert(Image.FORMAT_RGBA8)
	var used: Rect2i = src.get_used_rect()
	var from := Vector2i(roundi((src.get_width() - FACE_CELLS) / 2.0), used.position.y + floori((HEAD_ROWS - FACE_CELLS) / 2.0))
	var out: Image = Image.create(FACE_CELLS, FACE_CELLS, false, Image.FORMAT_RGBA8)
	out.blit_rect(src, Rect2i(from, Vector2i(FACE_CELLS, FACE_CELLS)), Vector2i.ZERO)
	var mid: float = FACE_CELLS / 2.0
	for y in FACE_CELLS:
		for x in FACE_CELLS:
			if Vector2(x + 0.5 - mid, y + 0.5 - mid).length() > mid:
				out.set_pixel(x, y, Color.TRANSPARENT)
	return ImageTexture.create_from_image(out)


func _place_status() -> void:
	status.reset_size()
	status.position = _center_spot(status.size)


## 바깥을 누르면 접힘 (지도 빈 곳 · 다른 버튼). 누름은 그대로 아래로 (먹지 않음). Esc = 접힘
func _input(event: InputEvent) -> void:
	if not is_open() or ConfirmBox.is_open():
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if not (status.visible and status.back()):  # 격자면 정보로, 아니면 다 접힘
			close()
		get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var inside: bool = _bar.get_global_rect().has_point(click.position) or (window.visible and window.get_global_rect().has_point(click.position)) \
			or (status.visible and status.get_global_rect().has_point(click.position))
		if not inside:
			close()


# ── 다시 그리기 ───────────────────────────────────────

func refresh() -> void:
	var run: RunState = scene._run
	level_badge.show_run(run)
	var news: Array[String] = run.menu_news()
	for id: String in item_buttons:
		(_dots[id] as Control).visible = news.has(id) and current != id
		(item_buttons[id] as Button).set_pressed_no_signal((window.visible or status.visible) and current == id)
	(_dots["lord"] as Control).visible = not news.is_empty() and not window.visible and not status.visible
	if status.visible:
		status.refresh()
	if not window.visible:
		return
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_title.text = {"inventory": "인벤토리", "edicts": "칙령 제단", "companions": "동료", "party": "파티", "book": "피의 도감"}.get(current, "")
	var altar: bool = current == "edicts"  # 칙령 창만 낮에도 어두운 제단 (C-295)
	window.add_theme_stylebox_override("panel", EdictPanel.window_style() if altar else CozyTheme.window(10.0))
	_band.add_theme_stylebox_override("panel", EdictPanel.band_style() if altar else StyleBoxEmpty.new())
	_title.add_theme_color_override("font_color", MoonTheme.INK if altar else CozyTheme.INK)
	for look: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		if altar:
			_close_button.add_theme_color_override(look, MoonTheme.INK)
		else:
			_close_button.remove_theme_color_override(look)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if current in ["companions", "party"] else HORIZONTAL_ALIGNMENT_LEFT  # 동료 · 파티 창은 제목 가운데 (C-112 · C-168)
	match current:
		"inventory":
			_fill_inventory()
		"edicts":
			EdictPanel.build(_content, run, _edict_state, func() -> void:
				run.see_menu("edicts")
				scene._refresh(), false)
		"companions":
			_fill_companions()
		"party":
			_fill_party()
		"book":
			_fill_book()
	_fit_window.call_deferred()


func _fit_window() -> void:
	if not is_instance_valid(window):
		return
	var view: Vector2 = size
	_scroll.custom_minimum_size.y = minf(_content.get_combined_minimum_size().y, view.y * (0.78 if current == "edicts" else 0.7))  # 칙령 창은 한눈에 다 보이게
	var fits: bool = _scroll.custom_minimum_size.y >= _content.get_combined_minimum_size().y
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if fits else ScrollContainer.SCROLL_MODE_AUTO  # 다 들어가면 막대 자리를 안 남김
	window.reset_size()
	window.position = _center_spot(window.size)


# ── 창 내용 ───────────────────────────────────────────

## 인벤토리: 물건 · 안 낀 장비 · 설계도 · 귀중품. 칸 그리드, 마우스 = 이름 · 효과 툴팁
func _fill_inventory() -> void:
	var run: RunState = scene._run
	var t: TerritoryLogic = scene._t
	var goods: Array[Dictionary] = []
	var valuables: Array[Dictionary] = []
	var counts: Dictionary = {}
	for source: Dictionary in [run.inventory, t.items]:
		for item_id: String in source:
			if int(source[item_id]) > 0:
				counts[item_id] = int(counts.get(item_id, 0)) + int(source[item_id])
	for item_id: String in counts:
		var path: String = "res://data/items/%s.tres" % item_id
		var item: ItemData = load(path) if ResourceLoader.exists(path) else null
		var cell: Dictionary = {"key": "item:" + item_id, "icon": item_id, "name": item.display_name if item != null else t.resource_name(item_id), "count": int(counts[item_id]),
			"tip": item.description if item != null else ""}
		if item != null and item.kind == ItemData.Kind.VALUABLE:
			cell.tip = "%s\n[color=#c8b88a]팔면 금화 %d[/color]" % [cell.tip, item.price] if item.price > 0 else cell.tip
			valuables.append(cell)
		else:
			goods.append(cell)
	var worn: Array = []
	for unit_id: String in run.equipped:
		worn.append_array(Dictionary(run.equipped[unit_id]).values())
	var spare: Array[Dictionary] = []
	for g: Dictionary in run.gear:
		if worn.has(g.uid):
			continue
		var data: EquipmentData = RunState.gear_data(g)
		var tip: String = SLOT_NAMES.get(RunState.slot_key(data), "")
		if data.slot == EquipmentData.Slot.ACCESSORY:
			tip += "\n" + String(RunState.TRINKET_TEXT.get(data.option, ""))
		spare.append({"key": "gear:%d" % int(g.uid), "icon": "accessory" if data.slot == EquipmentData.Slot.ACCESSORY else "", "name": run.gear_name(g), "count": 1, "tip": tip})
	var plans: Array[Dictionary] = []
	for building_id: String in t.blueprints:
		var b: BuildingData = TerritoryLogic.building_data(building_id)
		plans.append({"key": "plan:" + building_id, "name": b.display_name if b != null else building_id, "count": 1,
			"tip": "설계도: 이 건물을 지을 수 있음 (영지에 하나)"})
	var any: bool = false
	for section: Array in [["물건", goods], ["장비 (안 낀 것)", spare], ["설계도", plans], ["귀중품", valuables]]:
		var cells: Array[Dictionary] = section[1]
		if cells.is_empty():
			continue
		any = true
		_label(section[0], 13, Color(1.0, 0.85, 0.5))
		var grid := GridContainer.new()
		grid.name = "Inventory_" + {"물건": "goods", "장비 (안 낀 것)": "gear", "설계도": "plans", "귀중품": "valuables"}[section[0]]
		grid.columns = 5
		grid.add_theme_constant_override("h_separation", 4)
		grid.add_theme_constant_override("v_separation", 4)
		for cell: Dictionary in cells:
			grid.add_child(_cell(cell))
		_content.add_child(grid)
	if not any:
		_label("가진 물건이 없어요.", 12, Color(1, 1, 1, 0.6))


func _cell(cell: Dictionary) -> Button:
	var button := Button.new()
	button.name = "Cell_" + String(cell.key).replace(":", "_")
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(76, 44)
	button.clip_text = true
	button.add_theme_font_size_override("font_size", 11)
	button.text = "%s%s" % [cell.name, "\n×%d" % int(cell.count) if int(cell.count) > 1 else ""]
	if LootGrid.put_icon(button, String(cell.get("icon", ""))):  # 아이템 그림 (C-095): 위에 그림, 아래 이름
		button.custom_minimum_size = Vector2(76, 76)
	var tip: String = "[b]%s[/b]%s" % [cell.name, "\n" + String(cell.tip) if String(cell.tip) != "" else ""]
	scene.tip_on(button, String(cell.key), func() -> String: return tip)
	return button


## 피의 도감 (C-126): 5쪽 (짐승 · 도적 · 교회와 망자 · 드워프 · 토벌대). 칸 = 못 봄 「?」 · 봄 (회색) · 마심 (붉게). 보통 · 정예를 다 마시면 쪽 완성 보너스
func _fill_book() -> void:
	var run: RunState = scene._run
	_label("적의 최대 HP 35%를 흡혈하거나 흡혈로 쓰러뜨리면 그 적의 기억을 얻어요. 지하 감옥 포로의 기억을 마실 수도 있어요. 출발 준비 화면에서 기억 1장을 들고 나가 전투마다 한 번 씀 (5번 키).", 12, Color(1, 1, 1, 0.65))
	for page: Array in RunState.BOOK_PAGES:
		var id: String = String(page[0])
		var entries: Array[UnitData] = RunState.book_entries(id)
		var drunk: int = entries.filter(func(d: UnitData) -> bool: return run.book_state(d.id) >= 2).size()
		var done: bool = run.book_page_done(id)
		var head: Label = _label("%s  %d / %d 마심%s" % [String(page[1]), drunk, entries.size(), "  ✦ 완성: " + String(RunState.BOOK_BONUS_TEXT.get(id, "")) if done else ""], 15, Color(1.0, 0.75, 0.75) if done else Color(1, 1, 1, 0.9))
		head.name = "BookPage_" + id
		var flow := HFlowContainer.new()
		flow.name = "BookCells_" + id
		flow.add_theme_constant_override("h_separation", 10)
		for data in entries:
			var state: int = run.book_state(data.id)
			var text: String = "?"
			var color := Color(1, 1, 1, 0.35)
			if state >= 1:
				text = data.display_name + (" ♛" if data.is_boss else "")
				color = Color(0.75, 0.75, 0.75)
			if state >= 2:
				text += " ✓"
				color = Color(1.0, 0.45, 0.45)
			if state >= 1 and data.memory_skill == "none":
				text += " (피 없음)"
			var cell := _label_in(flow, text, 12, color)
			cell.autowrap_mode = TextServer.AUTOWRAP_OFF  # 줄바꿈을 켜 두면 칸이 한 글자 너비가 되어 세로로 서 보임
			var card_path: String = "res://data/skills/%s.tres" % data.memory_skill
			cell.tooltip_text = "기억: 「%s」" % (load(card_path) as SkillData).display_name if state >= 2 and ResourceLoader.exists(card_path) else ("기억 카드는 아직 없음" if state >= 2 else "")
			cell.mouse_filter = Control.MOUSE_FILTER_PASS
		_content.add_child(flow)
		if not done:
			_label("완성하면: " + String(RunState.BOOK_BONUS_TEXT.get(id, "")), 11, Color(1, 1, 1, 0.45))


## 파티 창 (C-168): 밤 파티 고르기 부품 (출발 준비 ①과 같음). 오른쪽 클릭 · 미라벨 칸 = 상태창
func _fill_party() -> void:
	var picker := PartyPicker.new().setup(scene._run, scene.tip_on)
	picker.status_requested.connect(func(unit_id: String) -> void: show_status(unit_id))
	picker.changed.connect(func() -> void:
		scene._refresh()
		_fit_window.call_deferred())
	_content.add_child(picker)
	get_node("/root/GameState").first("first_party")  # 처음 파티 창 (class_name 스크립트라 오토로드 이름 대신 경로)


## 동료 창: 맨 위 탭 「동료 n」 · 「감독관 n」 + 별 등급 카드 격자 (한 줄 5장, C-112). 카드를 누르면 상태창 (C-093)
## 동료 카드 창 (C-275): 탭 「동료 n · 감독관 n」 + 별 등급 카드 (한 줄 5장). 동료 카드 = 장비창 (무기 고르기가 펼쳐진 상태창), 감독관 카드 = 상태창 정보
func _fill_companions() -> void:
	var run: RunState = scene._run
	var t: TerritoryLogic = scene._t
	var sups: Array[String] = CompanionCards.supervisor_ids(run, t)
	var hunters: Array[String] = CompanionCards.hunter_ids(run)
	var is_sup: bool = _comp_tab == "sup"
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 6)
	for entry: Array in [["hunter", "동료 %d" % hunters.size()], ["sup", "감독관 %d" % sups.size()]]:
		var tab := Button.new()
		tab.name = "CompTab_" + String(entry[0])
		tab.text = String(entry[1])
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size = Vector2(110, 30)
		tab.set_pressed_no_signal(_comp_tab == entry[0])
		var key: String = entry[0]
		tab.pressed.connect(func() -> void:
			_comp_tab = key
			refresh())
		tabs.add_child(tab)
	_content.add_child(tabs)
	var ids: Array[String] = sups if is_sup else hunters
	if ids.is_empty():  # 동료가 하나도 없어도 창은 열림 (C-115)
		var empty: Label = _label("아직 감독관이 없습니다" if is_sup else "아직 동료가 없습니다", 14, Color(1, 1, 1, 0.8))
		empty.name = "CompanionsEmpty"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var how: Label = _label("감독관: 밤에 길 잃은 사람 · 구출, 지하 감옥 포로 설득" if is_sup else "동료: 밤 사냥에서 위험에 빠진 사람을 구하면 합류", 12, Color(1, 1, 1, 0.6))
		how.name = "CompanionsHow"
		how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	var grid := GridContainer.new()
	grid.name = "CompanionCards"
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 16)
	var pad := MarginContainer.new()  # ★이 카드 위에 걸쳐서 위 여백
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_child(grid)
	for id: String in ids:
		var info: Dictionary = CompanionCards.info_supervisor(t, id) if is_sup else CompanionCards.info_hunter(run, t.rules, id)
		if not is_sup and (run.party_pick.has(id) or id == run.prologue_bram()):
			info.name = "⚔ " + String(info.name)  # 밤 파티에 든 동료 (C-168, 넣고 빼기는 파티 창)
		var face: Texture2D = PortraitArt.supervisor(id, String(info.master), String(info.fit)) if is_sup else PortraitArt.hunter(id, String(info.named), String(info.job))
		var button: Button = CompanionCards.make_card(info, face)
		var tip: String = CompanionCards.tip(info)
		scene.tip_on(button, "card:" + id, func() -> String: return tip)
		if Units.exists(id):  # 유닛 데이터가 있는 사람만 (무작위 감독관은 전투 유닛이 없음)
			button.pressed.connect(func() -> void: show_status(id, "" if is_sup else "weapon", 0, true))
		if is_sup:
			grid.add_child(button)
		else:  # 낮 일 · 집 (C-195): 바꾸면 지도도 같이 (큰 창과 같은 길)
			var cell := VBoxContainer.new()
			cell.add_child(button)
			cell.add_child(CompanionCards.duty_row(run, id, scene._refresh))
			grid.add_child(cell)
	_content.add_child(pad)
	_content.add_child(CompanionCards.legend())


# ── 만들기 도우미 ─────────────────────────────────────

func _build_window() -> void:
	window = PanelContainer.new()  # 밝은 종이 (C-217)
	window.theme = CozyTheme.theme()
	window.add_theme_stylebox_override("panel", CozyTheme.window(10.0))
	window.mouse_filter = Control.MOUSE_FILTER_STOP
	window.name = "LordWindow"
	window.visible = false
	add_child(window)
	var inner := VBoxContainer.new()
	inner.custom_minimum_size = Vector2(420, 0)
	window.add_child(inner)
	_band = PanelContainer.new()
	inner.add_child(_band)
	var head := HBoxContainer.new()
	_band.add_child(head)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 17)
	_title.add_theme_color_override("font_color", CozyTheme.INK)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var x := Button.new()
	x.name = "LordWindowClose"
	_close_button = x
	x.text = "✕"
	x.flat = true
	x.focus_mode = Control.FOCUS_NONE
	x.pressed.connect(func() -> void: open(current))  # 같은 창 다시 = 닫기 (작은 동그라미는 남음)
	head.add_child(x)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 6)
	_scroll.add_child(_content)


func _round(icon_id: String, s: float) -> Button:
	var button := Button.new()
	if icon_id != "":
		button.icon = TerritoryHud.icon(icon_id)
	button.toggle_mode = true
	button.focus_mode = Control.FOCUS_NONE
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(s, s)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	TerritoryTabs._round_style(button, s, s >= BIG)
	return button


func _caption(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 13)
	label.add_theme_color_override("font_color", TerritoryHud.CLOCK_CREAM)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	label.add_theme_constant_override("outline_size", 3)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## 동그라미 오른쪽 위 빨간 ●
func _dot(button: Button, s: float) -> Label:
	var dot := Label.new()
	dot.name = "Dot"
	dot.text = "●"
	dot.add_theme_font_size_override("font_size", 14)
	dot.add_theme_color_override("font_color", Color(0.95, 0.2, 0.2))
	dot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	dot.add_theme_constant_override("outline_size", 3)
	dot.position = Vector2(s - 12, -6)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = false
	button.add_child(dot)
	return dot


func _label(text: String, font_size: int, color: Color) -> Label:
	return _label_in(_content, text, font_size, color)


func _label_in(box: Container, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", CozyTheme.ink(color))
	box.add_child(label)
	return label
