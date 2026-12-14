class_name LordMenu
extends Control
## 왼쪽 아래 「영주」 동그라미 (C-092, screens.md ⑧-1): 누르면 위로 작은 동그라미 (인벤토리 · 칙령 · 상태창 · 동료),
## 작은 동그라미를 누르면 가운데 창. 웹으로 치면 화면 구석 플로팅 버튼 (FAB) + 펼쳐지는 메뉴 + 가운데 모달.
## 시계는 안 멈춤 (서재 창처럼). 밤에는 없음 (영지 화면에서만).
## 자신은 화면 전체를 덮지만 마우스는 그대로 통과 (IGNORE) — 바깥을 누르면 접히는 것만 여기서 봄.

const BIG: float = 60.0
const SMALL: float = 40.0
const MARGIN: float = 8.0
## 작은 동그라미: [id, 아이콘, 이름] — 아래(영주 바로 위)부터 위로
const ITEMS: Array[Array] = [
	["inventory", "backpack", "인벤토리"],
	["edicts", "scroll", "칙령"],
	["status", "bat", "상태창"],
	["companions", "sword", "동료"],
]
const SLOT_NAMES: Dictionary = {"weapon": "무기", "armor": "방어구", "accessory": "장신구"}

var scene: Node
## 영주 동그라미 (이름 LordButton, 안내 고리 대상) · 작은 동그라미 id → Button (이름 LordItem_<id>)
var lord_button: Button
var item_buttons: Dictionary = {}
var _items_box: VBoxContainer
var _rows: Dictionary = {}
var _dots: Dictionary = {}
var _bar: VBoxContainer
## 가운데 창 (이름 LordWindow) · 지금 연 창 id ("" = 닫힘)
var window: PanelContainer
var current: String = ""
var _title: Label
var _scroll: ScrollContainer
var _content: VBoxContainer
## 칙령 창 상태 (EdictPanel) · 상태창에서 펼친 장비 칸
var _edict_state: Dictionary = {}
var _open_slot: String = ""


func _init(p_scene: Node) -> void:
	scene = p_scene
	name = "LordMenu"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_bar = VBoxContainer.new()
	_bar.name = "LordBar"
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.alignment = BoxContainer.ALIGNMENT_END
	_bar.add_theme_constant_override("separation", 6)
	add_child(_bar)
	_items_box = VBoxContainer.new()
	_items_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_items_box.add_theme_constant_override("separation", 6)
	_items_box.visible = false
	_bar.add_child(_items_box)
	var reversed: Array[Array] = ITEMS.duplicate()
	reversed.reverse()  # 위에서부터 그리므로 거꾸로 (동료가 맨 위)
	for entry: Array in reversed:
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
	var lord_column := VBoxContainer.new()
	lord_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lord_column.add_theme_constant_override("separation", 0)
	lord_column.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_bar.add_child(lord_column)
	lord_button = _round("", BIG)
	lord_button.name = "LordButton"
	var face: Texture2D = PixelArt.unit("lord")
	lord_button.icon = face if face != null else TerritoryHud.icon("bat")
	lord_button.pressed.connect(toggle)
	lord_column.add_child(lord_button)
	_dots["lord"] = _dot(lord_button, BIG)
	var caption := _caption("영주")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.custom_minimum_size.x = BIG
	lord_column.add_child(caption)
	_build_window()


func _ready() -> void:
	_place_bar()
	get_viewport().size_changed.connect(_place_bar)


func _place_bar() -> void:
	_bar.reset_size()
	_bar.position = Vector2(MARGIN, size.y - _bar.get_combined_minimum_size().y - MARGIN)


# ── 펼치기 · 접기 ─────────────────────────────────────

func expanded() -> bool:
	return _items_box.visible


func is_open() -> bool:
	return expanded() or window.visible


## 영주 동그라미: 펼침 ↔ 접힘 (창도 닫음)
func toggle() -> void:
	if is_open():
		close()
	else:
		expand()


func expand() -> void:
	refresh()
	_items_box.visible = true
	lord_button.set_pressed_no_signal(true)
	var shown: Array[Control] = []
	for entry: Array in ITEMS:  # 아래(인벤토리)부터 차례로 튀어나옴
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
	current = ""
	_open_slot = ""
	_edict_state.clear()
	lord_button.set_pressed_no_signal(false)
	_place_bar.call_deferred()


## 작은 동그라미 → 가운데 창 (같은 창이면 닫음). 연 창의 ●는 지움
func open(id: String) -> void:
	if id == "companions" and _locked_companions():
		scene._prompt.text = "동료 — 아직 동료가 없습니다"
		return
	if window.visible and current == id:
		window.visible = false
		current = ""
		refresh()
		return
	if not expanded():
		expand()
	current = id
	_open_slot = ""
	_edict_state.clear()
	scene._run.see_menu(id)
	window.visible = true
	refresh()


func _locked_companions() -> bool:
	return scene._run.recruited.is_empty()


## 바깥을 누르면 접힘 (지도 빈 곳 · 다른 버튼). 누름은 그대로 아래로 (먹지 않음). Esc = 접힘
func _input(event: InputEvent) -> void:
	if not is_open() or ConfirmBox.is_open():
		return
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		close()
		get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var inside: bool = _bar.get_global_rect().has_point(click.position) or (window.visible and window.get_global_rect().has_point(click.position))
		if not inside:
			close()


# ── 다시 그리기 ───────────────────────────────────────

func refresh() -> void:
	var run: RunState = scene._run
	(_rows["companions"] as Control).visible = not _locked_companions()  # 동료가 생기기 전엔 없음 (C-026 · C-064)
	var news: Array[String] = run.menu_news()
	if _locked_companions():
		news.erase("companions")
	for id: String in item_buttons:
		(_dots[id] as Control).visible = news.has(id) and current != id
		(item_buttons[id] as Button).set_pressed_no_signal(window.visible and current == id)
	(_dots["lord"] as Control).visible = not news.is_empty() and not window.visible
	if not window.visible:
		return
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_title.text = {"inventory": "인벤토리", "edicts": "칙령", "status": "상태창", "companions": "동료"}.get(current, "")
	match current:
		"inventory":
			_fill_inventory()
		"edicts":
			EdictPanel.build(_content, run, _edict_state, func() -> void:
				run.see_menu("edicts")
				scene._refresh())
		"status":
			_fill_status()
		"companions":
			_fill_companions()
	_fit_window.call_deferred()


func _fit_window() -> void:
	if not is_instance_valid(window):
		return
	var view: Vector2 = size
	_scroll.custom_minimum_size.y = minf(_content.get_combined_minimum_size().y, view.y * 0.7)
	window.reset_size()
	window.position = ((view - window.size) / 2.0).round()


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
		var cell: Dictionary = {"key": "item:" + item_id, "name": item.display_name if item != null else t.resource_name(item_id), "count": int(counts[item_id]),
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
		spare.append({"key": "gear:%d" % int(g.uid), "name": run.gear_name(g), "count": 1, "tip": tip})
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
	var tip: String = "[b]%s[/b]%s" % [cell.name, "\n" + String(cell.tip) if String(cell.tip) != "" else ""]
	scene.tip_on(button, String(cell.key), func() -> String: return tip)
	return button


## 상태창: 그림 · 레벨 · 경험치 · HP · 공격 · 방어 · 갈증 · 각성 · 장착 스킬 · 장비 칸 (무기 · 방어구 · 장신구) · 의심
func _fill_status() -> void:
	var run: RunState = scene._run
	var lord: UnitData = run.lord_view()
	var level: int = int(run.levels.get("lord", 1))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	var face := TextureRect.new()
	face.texture = PixelArt.unit("lord")
	face.custom_minimum_size = Vector2(56, 56)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(face)
	var name_box := VBoxContainer.new()
	head.add_child(name_box)
	_content.add_child(head)
	_label_in(name_box, "%s  Lv %d" % [lord.display_name, level], 16, Color(1.0, 0.85, 0.5))
	_label_in(name_box, "경험치 %d / %d" % [int(run.exp.get("lord", 0)), run.exp_to_next(level)], 12, Color(1, 1, 1, 0.8))
	var stats: Label = _label("HP %d / %d · 공격 %d · 방어 %d" % [run.carried_hp(lord), lord.max_hp, lord.attack, lord.defense], 13, Color.WHITE)
	stats.name = "LordStats"
	var rules: BattleRules = load("res://data/battle/rules.tres")
	var shift: float = run.awakening_thirst_shift()
	_label("갈증: HP %d%% 이하 공격 +%d%% · %d%% 이하 +%d%%" % [roundi((rules.thirst_ratio_1 + shift) * 100), roundi(rules.thirst_bonus_1 * 100),
		roundi((rules.thirst_ratio_2 + shift) * 100), roundi(rules.thirst_bonus_2 * 100)], 12, Color(1.0, 0.6, 0.6))
	_label("영주 각성 %d / 3" % run.awakening, 12, Color(0.85, 0.7, 1.0))
	var names: PackedStringArray = []
	for skill_id: String in run.lord_equipped():
		for skill: SkillData in run.lord_known():
			if skill.id == skill_id:
				names.append(skill.display_name)
	_label("장착 스킬: %s" % (" · ".join(names) if not names.is_empty() else "없음"), 12, Color(1, 1, 1, 0.85))
	_label("장비", 14, Color(1.0, 0.85, 0.5))
	for key: String in RunState.SLOT_KEYS:
		_slot_row(key)
	_label("의심 %d" % scene._t.suspicion, 12, Color(1.0, 0.75, 0.4))


## 장비 칸 하나: 누르면 아래에 낄 수 있는 것 (벗기 · 끼기). 끌어 오기는 없음 (C-092)
func _slot_row(key: String) -> void:
	var run: RunState = scene._run
	var now: Dictionary = run.equipped_gear("lord", key)
	var slot := Button.new()
	slot.name = "LordSlot_" + key
	slot.focus_mode = Control.FOCUS_NONE
	slot.alignment = HORIZONTAL_ALIGNMENT_LEFT
	slot.toggle_mode = true
	slot.button_pressed = _open_slot == key
	slot.text = "%s: %s %s" % [SLOT_NAMES[key], run.gear_name(now) if not now.is_empty() else "없음", "▴" if _open_slot == key else "▾"]
	slot.pressed.connect(func() -> void:
		_open_slot = "" if _open_slot == key else key
		refresh())
	_content.add_child(slot)
	if _open_slot != key:
		return
	var list := VBoxContainer.new()
	list.name = "LordSlotList"
	_content.add_child(list)
	if not now.is_empty():
		var off := Button.new()
		off.name = "Unequip_" + key
		off.text = "    벗기"
		off.alignment = HORIZONTAL_ALIGNMENT_LEFT
		off.focus_mode = Control.FOCUS_NONE
		off.pressed.connect(func() -> void:
			run.unequip("lord", key)
			scene._refresh())
		list.add_child(off)
	var shown: int = 0
	for g: Dictionary in run.gear:
		if RunState.slot_key(RunState.gear_data(g)) != key or g == now:
			continue
		var reason: String = run.equip_block_reason("lord", g)
		if reason == "무기군이 다름":
			continue
		var button := Button.new()
		button.name = "Equip_%d" % int(g.uid)
		button.text = "    ▸ %s 끼기%s" % [run.gear_name(g), " (%s)" % reason if reason != "" else ""]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.disabled = reason != ""
		var uid: int = int(g.uid)
		button.pressed.connect(func() -> void:
			run.equip("lord", uid)
			scene._refresh())
		list.add_child(button)
		shown += 1
	if shown == 0 and now.is_empty():
		_label_in(list, "    낄 %s가 없어요" % SLOT_NAMES[key], 12, Color(1, 1, 1, 0.55))


## 동료: 예전 왼쪽 위 동료 탭 내용 그대로 (목록 · 피로 · 「동료 · 장비 창」)
func _fill_companions() -> void:
	var run: RunState = scene._run
	for unit_id: String in run.recruited:
		var data: UnitData = load("res://data/units/%s.tres" % unit_id)
		var info: Dictionary = scene._t.companions.get(unit_id, {})
		_label("%s Lv %d · 피로 %d" % [data.display_name if data != null else unit_id, int(run.levels.get(unit_id, 1)), int(info.get("fatigue", 0))], 13, Color.WHITE)
	var button := Button.new()
	button.name = "CompanionsGear"
	button.text = "동료 · 장비 창"
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void:
		close()
		scene._open_view("companions"))
	_content.add_child(button)


# ── 만들기 도우미 ─────────────────────────────────────

func _build_window() -> void:
	window = scene.overlay_panel(0.92)
	window.name = "LordWindow"
	window.visible = false
	add_child(window)
	var inner := VBoxContainer.new()
	inner.custom_minimum_size = Vector2(420, 0)
	window.add_child(inner)
	var head := HBoxContainer.new()
	inner.add_child(head)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 17)
	_title.add_theme_color_override("font_color", Color(1.0, 0.85, 0.5))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	var x := Button.new()
	x.name = "LordWindowClose"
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
	label.add_theme_font_size_override("font_size", 12)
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
	label.add_theme_color_override("font_color", color)
	box.add_child(label)
	return label
