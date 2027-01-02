class_name SmithyScreen
extends Control
## 대장간 창 (C-278, screens.md ⑪): 영지 위에 뜨는 창 (상점 · 창고 창과 같은 크기). 창 전체 = 대장간 그림 (화덕 · 모루 · 주인 · 관리인),
## 왼쪽 = 탭 셋 (무기 · 도구 / 동료 전용 / 강화)과 목록, 가운데 위 = 오늘 주문, 오른쪽 = 고른 것의 정보와 큰 단추.
## 규칙 계산은 없음: TerritoryLogic (주문) · RunState (전용 · 강화 · 속성) 함수만 부름. 열려 있는 동안 영지 시계는 멈춤 (territory_scene이 봄)
## 웹으로 치면 상점과 같은 전체 화면 모달 컴포넌트 (왼쪽 목록 → 오른쪽 상세).

signal closed
## 주문 · 강화 · 속성 뒤 (영지 화면이 숫자를 다시 그림)
signal changed
## 전용 아이템을 만듦 (C-264): 영지 화면이 이 창을 닫고 그 동료의 상태창을 엶
signal made_exclusive(data: ExclusiveData)
## 다 벼린 뒤 [착용 모습 보기] (C-306)
signal show_exclusive(data: ExclusiveData)
## [일할 사람 앉히기] (안 앉혀도 만들지만 앉히면 덤): 영지 화면이 이 창을 닫고 대장간 건물 창을 엶
signal seat_wanted

const TOOL_ROWS: int = 4  ## 도구 쓰는 사람을 보이는 줄 수 (C-341)
const WINDOW: Vector2 = Vector2(1080, 600)
const FRAME: float = 6.0
const LIST_W: float = 266.0
const ORDERS_W: float = 360.0
const SIDE_W: float = 330.0
const GAP: float = 12.0
## 배경 그림 칸 수 · 그 안의 자리 (칸): 가운데 축 · 모루 위 물건 왼쪽 위 · 주인 왼쪽 x · 관리인 왼쪽 x · 두 사람 발 y · 이름표 y
const STAGE_ROWS: float = 117.0
const WALL_COLS: float = 280.0
const ITEM_AT: Vector2 = Vector2(124, 76)
const OWNER_X: float = 98.0
const OVERSEER_X: float = 150.0
const FEET_Y: float = 102.0
const NAME_Y: float = 103.0
const TABS: Array = [["gear", "무기 · 도구"], ["exclusive", "동료 전용"], ["enhance", "강화"]]
const GRADES: Array[String] = ["", "일반", "고급", "희귀", "유니크"]
const GROUPS: Dictionary = {"melee": "근접 무기", "ranged": "원거리 무기", "magic": "마법 무기"}

## 벼리는 장면 (C-306): 길이 (초) · 망치질 한 번 (초)
const FORGE_SECONDS: float = 3.2
const HIT_SECONDS: float = 0.64

var tab: String = "gear"
## 고른 줄 (목록 순서)
var index: int = 0
var _t: TerritoryLogic
var _run: RunState
var _order_end: int = TerritoryLogic.NIGHT_END
var _day_done: bool = false
## 방금 한 강화 · 속성 결과 한 줄 (다른 것을 고르면 지움)
var _result: String = ""
var _stage: Control
## 벼리는 중인 전용 아이템 (null = 아님) · 흐른 초 · 큰 글 · 다 된 뒤 카드
var _forge: ExclusiveData = null
var _forge_t: float = 0.0
var _forge_label: Label
var _forge_card: PanelContainer
var _tabs: Dictionary = {}
var _rows: VBoxContainer
var _scroll: ScrollContainer
var _orders: PanelContainer
var _info: VBoxContainer
var _warn: Label
var _done: Label
var _seat: Button
var _action: Button


func setup(territory: TerritoryLogic, run: RunState, start_tab: String = "gear", order_end: int = TerritoryLogic.NIGHT_END, day_done: bool = false) -> void:
	_t = territory
	_run = run
	_order_end = order_end
	_day_done = day_done
	tab = start_tab if tabs_shown().has(start_tab) else "gear"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = CozyTheme.theme()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:  # 창 밖 클릭 = 닫기
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			UiSounds.cue("cancel")
			close())
	add_child(dim)
	var box_size := Vector2(minf(WINDOW.x, size.x - 40.0), minf(WINDOW.y, size.y - 28.0))
	var frame := Panel.new()
	frame.name = "SmithyWindow"
	frame.position = ((size - box_size) / 2.0).round()
	frame.size = box_size
	frame.add_theme_stylebox_override("panel", CozyTheme.window(FRAME))
	add_child(frame)
	_stage = Control.new()
	_stage.name = "SmithyStage"
	_stage.position = Vector2(FRAME, FRAME)
	_stage.size = box_size - Vector2(FRAME, FRAME) * 2.0
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.clip_contents = true
	_stage.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_stage.draw.connect(_draw_stage)
	_stage.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and forging() and _forge_card == null:
			_skip_forge())
	frame.add_child(_stage)
	_build_list()
	_orders = PanelContainer.new()
	_orders.name = "SmithyOrders"
	_orders.add_theme_stylebox_override("panel", CozyTheme.window(10.0))
	_orders.custom_minimum_size = Vector2(ORDERS_W, 0)
	_orders.position = Vector2(roundf((LIST_W + GAP + _stage.size.x - SIDE_W - GAP - ORDERS_W) / 2.0), GAP)
	_stage.add_child(_orders)
	_build_side()
	refresh()


func _build_list() -> void:
	var panel := _panel("SmithyList", Vector2(GAP, GAP), Vector2(LIST_W, _stage.size.y - GAP * 2.0), 10.0)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	col.add_child(row)
	for entry: Array in TABS:
		var id: String = entry[0]
		var b := _button("SmithyTab_" + id, entry[1], func() -> void: set_tab(id))
		b.toggle_mode = true
		b.add_theme_font_size_override("font_size", 13)
		b.custom_minimum_size = Vector2(0, 32)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		_tabs[id] = b
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(_scroll)
	_rows = VBoxContainer.new()
	_rows.name = "SmithyRows"
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override("separation", 2)
	_scroll.add_child(_rows)


func _build_side() -> void:
	var panel := _panel("SmithySide", Vector2(_stage.size.x - SIDE_W - GAP, GAP), Vector2(SIDE_W, _stage.size.y - GAP * 2.0), 16.0)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	panel.add_child(outer)
	var scroll := ScrollContainer.new()  # 글이 길어도 아래 단추는 늘 보임
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	_info = VBoxContainer.new()
	_info.name = "SmithyInfo"
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override("separation", 6)
	scroll.add_child(_info)
	_warn = _label(outer, "", 14, CozyTheme.ROSE)
	_warn.name = "SmithyWarn"
	_done = _label(outer, "", 14, CozyTheme.LEAF)
	_done.name = "SmithyResult"
	_seat = _button("SmithySeat", "일할 사람 앉히기", func() -> void: seat_wanted.emit())
	_seat.custom_minimum_size = Vector2(0, 36)
	_seat.tooltip_text = "비워 두면 세바스가 두드립니다.\n솜씨 좋은 사람을 앉히면 재료 −10% · 한 번에 2개 · 대성공"
	outer.add_child(_seat)
	_action = _button("SmithyAction", "", act)
	_action.custom_minimum_size = Vector2(0, 46)
	CozyTheme.style_button(_action, CozyTheme.MINT)
	outer.add_child(_action)
	var leave := _button("SmithyExit", "나가기 (Esc)", close)
	leave.custom_minimum_size = Vector2(0, 36)
	outer.add_child(leave)


func _panel(node_name: String, at: Vector2, box: Vector2, margin: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = node_name
	panel.position = at
	panel.size = box
	panel.add_theme_stylebox_override("panel", CozyTheme.window(margin))
	_stage.add_child(panel)
	return panel


func _button(node_name: String, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b


func _label(parent: Node, text: String, font: int, color: Color = CozyTheme.INK, wrap: bool = true) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l


# ── 목록 ──────────────────────────────────────────────

## 보이는 탭 (전용 아이템이 하나도 없으면 「동료 전용」은 없음)
func tabs_shown() -> Array[String]:
	var list: Array[String] = ["gear"]
	if not _run.gear_rack.exclusive_list().is_empty():
		list.append("exclusive")
	list.append("enhance")
	return list


## 지금 탭의 줄: [{id (줄 이름 · 노드 이름), name, sub, reason (못 만드는 까닭, "" = 가능), + 만들 것: gear 장비 데이터 (locked = 재질이 아직 잠김, 흐리게) · ex 전용 아이템 · g 가진 장비}]
func entries() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	match tab:
		"gear":
			for data: EquipmentData in SmithyWork.craft_list(_t):
				list.append({"id": data.id, "name": data.display_name, "sub": "공격 +%d" % data.attack, "reason": SmithyWork.craft_block_reason(_t, data), "gear": data, "locked": SmithyWork.craft_lock_reason(_t, data) != ""})
			list.append({"id": "tool", "name": "도구", "sub": "채집 +%d%%" % roundi(_t.rules.tool_gather_bonus * 100), "reason": SmithyWork.tool_block_reason(_t)})
		"exclusive":
			for data: ExclusiveData in _run.gear_rack.exclusive_list():
				list.append({"id": data.id, "name": data.display_name, "sub": data.owner_name, "reason": _run.gear_rack.exclusive_block_reason(data), "ex": data})
		"enhance":
			for g: Dictionary in _run.gear_rack.gear:
				if GearRack.gear_data(g).slot != EquipmentData.Slot.ACCESSORY:
					list.append({"id": str(int(g.uid)), "name": _run.gear_rack.gear_name(g), "sub": _stat(g, int(g.plus)), "reason": _run.gear_rack.enhance_block_reason(g), "g": g})
	return list


func current() -> Dictionary:
	var list: Array[Dictionary] = entries()
	if list.is_empty():
		return {}
	index = clampi(index, 0, list.size() - 1)
	return list[index]


func set_tab(which: String) -> void:
	tab = which
	select(0)


func select(at: int) -> void:
	index = at
	_result = ""
	refresh()


## 위아래로 고르기 (끝에서 넘기면 처음으로)
func step(delta: int) -> void:
	var n: int = entries().size()
	if n > 0:
		select(posmod(index + delta, n))


func _stat(g: Dictionary, plus: int) -> String:
	var data: EquipmentData = GearRack.gear_data(g)
	if data.slot == EquipmentData.Slot.WEAPON:
		return "공격 +%d" % (data.attack + plus)
	return "HP +%d · 방어 +%d" % [data.hp, data.defense]


func _icon(e: Dictionary) -> Texture2D:
	var own: ExclusiveData = e.ex if e.has("ex") else ExclusiveData.of(String(e.id))
	if own != null:
		return own.icon()
	if String(e.id) == "tool":
		return PixelArt.icon("craft")
	return ShopScreen.goods_icon({"kind": "gear", "id": String(e.g.id) if e.has("g") else String(e.id)})


# ── 만들기 ────────────────────────────────────────────

## 큰 단추: 확인 창 없이 바로. 전용 아이템은 벼리는 장면 (C-306)
func act() -> void:
	if forging():
		return
	var e: Dictionary = current()
	if e.is_empty() or _day_done or String(e.reason) != "":
		UiSounds.cue("denied")
		return
	if e.has("ex"):
		if _run.gear_rack.craft_exclusive(e.ex):
			made_exclusive.emit(e.ex)
			_start_forge(e.ex)
		return
	if e.has("g"):
		_result = _run.gear_rack.enhance(int(e.g.uid))
	elif e.has("gear"):
		SmithyWork.order_craft(_t, e.gear)
	else:
		SmithyWork.order_tool(_t)
	changed.emit()
	refresh()


## 벼리는 장면이 떠 있나 (다 된 뒤 카드까지)
func forging() -> bool:
	return _forge != null


## 전용 아이템을 주문하면 (C-306): 옆 창을 걷고 대장장이 (없으면 세바스)가 모루에서 두드림 → 카드 (완성은 6시간 뒤). 누르면 바로 끝까지
func _start_forge(data: ExclusiveData) -> void:
	_forge = data
	_forge_t = 0.0
	for panel: Control in _side_panels():
		panel.visible = false
	_forge_label = Label.new()
	_forge_label.name = "ForgeLabel"
	_forge_label.add_theme_font_size_override("font_size", 26)
	_forge_label.add_theme_color_override("font_color", Color("ffe0a0"))
	_forge_label.add_theme_color_override("font_outline_color", Color("2a1410"))
	_forge_label.add_theme_constant_override("outline_size", 8)
	_forge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_forge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_forge_label)
	_forge_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_forge_label.offset_top = 36.0
	_tick_forge(0.0)


func _side_panels() -> Array[Control]:
	var list: Array[Control] = []
	for child in _stage.get_children():
		if child is Control and child != _forge_label and child != _forge_card:
			list.append(child)
	return list


func _process(delta: float) -> void:
	if _forge != null and _forge_card == null:
		_tick_forge(delta)


func _tick_forge(delta: float) -> void:
	_forge_t += delta
	var hits: int = int(_forge_t / HIT_SECONDS)
	_forge_label.text = "%s 벼리는 중%s" % [BattleTypes.josa("「%s」" % _forge.display_name, "을", "를"), ".".repeat(1 + hits % 3)]
	_stage.queue_redraw()
	if _forge_t >= FORGE_SECONDS:
		_end_forge()


## 다 됨: 아이템 · 한 줄 · [확인] · [착용 모습 보기]
func _end_forge() -> void:
	_forge_t = FORGE_SECONDS
	_forge_label.text = "모양이 잡혔습니다"
	_forge_card = PanelContainer.new()
	_forge_card.name = "ForgeDone"
	_forge_card.add_theme_stylebox_override("panel", CozyTheme.window(16.0))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_forge_card.add_child(col)
	var pic: TextureRect = _picture(_forge.icon(), 80)
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(pic)
	for entry: Array in [[_forge.display_name, 20], ["%s 완성 · %s에게 끼워짐" % [done_text(_t, _t.orders[-1], _order_end), _forge.owner_name], 14], [_forge.effect, 13]]:
		var line: Label = _label(col, String(entry[0]), int(entry[1]))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.custom_minimum_size.x = 320
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var data: ExclusiveData = _forge
	row.add_child(_button("ForgeOk", "확인", _close_forge))
	row.add_child(_button("ForgeShow", "%s 보기" % data.owner_name, func() -> void: show_exclusive.emit(data)))
	_stage.add_child(_forge_card)
	_forge_card.reset_size()
	_forge_card.position = (Vector2(_stage.size.x - _forge_card.size.x, _stage.size.y - _forge_card.size.y) / 2.0).round()
	_stage.queue_redraw()


## 장면을 끝까지 넘김 (이미 다 됐으면 카드를 닫음)
func _skip_forge() -> void:
	if _forge_card == null:
		_end_forge()
	else:
		_close_forge()


func _close_forge() -> void:
	_forge_label.queue_free()
	_forge_card.queue_free()
	_forge_label = null
	_forge_card = null
	_forge = null
	for panel: Control in _side_panels():
		panel.visible = true
	refresh()


## 망치 · 불꽃 · 달아오른 아이템 (모루 위). 망치는 HIT_SECONDS마다 내려침
func _draw_forge(origin: Vector2, dot: float) -> void:
	var phase: float = fmod(_forge_t, HIT_SECONDS) / HIT_SECONDS
	var up: float = 1.0 - clampf((phase - 0.45) / 0.2, 0.0, 1.0) if phase >= 0.45 else clampf(phase / 0.35, 0.0, 1.0)  # 들어 올림 → 내려침
	var item: Vector2 = origin + (ITEM_AT + Vector2(8, 8)) * dot
	var heat: float = 1.0 - _forge_t / FORGE_SECONDS
	_stage.draw_circle(item, 13.0 * dot, Color(1.0, 0.45, 0.1, 0.10 + 0.16 * heat))
	_stage.draw_circle(item, 8.0 * dot, Color(1.0, 0.65, 0.2, 0.12 + 0.22 * heat))
	_stage.draw_texture_rect(_forge.icon(), Rect2(origin + ITEM_AT * dot, Vector2(16, 16) * dot), false, Color(1.0, 1.0, 1.0).lerp(Color(2.2, 1.0, 0.45), heat))
	var hand: Vector2 = origin + Vector2(OWNER_X + 15.0, FEET_Y - 11.0) * dot  # 대장장이 손
	_stage.draw_set_transform(hand, lerpf(0.15, -1.3, up), Vector2.ONE * dot)
	_stage.draw_rect(Rect2(0, -1, 15, 2), Color("6b4226"))
	_stage.draw_rect(Rect2(12, -5, 6, 10), Color("5a5f6e"))
	_stage.draw_rect(Rect2(12, -5, 6, 2), Color("9aa2b5"))
	_stage.draw_set_transform(Vector2.ZERO)
	if phase >= 0.65 and _forge_card == null:  # 친 순간 튀는 불꽃
		var k: float = (phase - 0.65) / 0.35
		var hit: int = int(_forge_t / HIT_SECONDS)
		for i in 12:
			var a: float = -PI * (0.08 + 0.84 * fposmod(float(i) * 0.618 + float(hit) * 0.37, 1.0))
			var far: float = (8.0 + float((i * 7 + hit * 3) % 11)) * k
			var at: Vector2 = item + (Vector2(cos(a), sin(a)) * far + Vector2(0, 9.0 * k * k)) * dot
			_stage.draw_rect(Rect2(at, Vector2.ONE * dot * (1.6 - k)), Color(1.0, 0.9 - 0.4 * k, 0.4, 1.0 - k))


func add_element(element: String) -> void:
	var e: Dictionary = current()
	if _day_done or not e.has("g") or not _run.gear_rack.add_element(int(e.g.uid), element):
		return
	_result = "%s에 %s 속성" % [GearRack.gear_data(e.g).display_name, _element_name(element)]
	changed.emit()
	refresh()


func _element_name(element: String) -> String:
	return BattleTypes.element_name(BattleTypes.ELEMENT_IDS[element])


func close() -> void:
	closed.emit()
	queue_free()


# ── 다시 그리기 ───────────────────────────────────────

func refresh() -> void:
	if _action == null:
		return
	var shown: Array[String] = tabs_shown()
	for id: String in _tabs:
		(_tabs[id] as Button).visible = shown.has(id)
		(_tabs[id] as Button).set_pressed_no_signal(id == tab)
	var e: Dictionary = current()
	_clear(_rows)
	var list: Array[Dictionary] = entries()
	for i in list.size():
		_add_row(list[i], i)
	if list.is_empty():
		_label(_rows, "강화할 장비가 없습니다", 14, CozyTheme.INK2)
	_fill_orders()
	_fill_info(e)
	_stage.queue_redraw()


func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)  # 새 줄이 같은 이름을 쓰게 바로 뺌
		child.queue_free()


func _add_row(e: Dictionary, at: int) -> void:
	var row := _button("SmithyRow_" + String(e.id), "", func() -> void: select(at))
	row.custom_minimum_size = Vector2(0, 44)
	row.toggle_mode = true
	row.set_pressed_no_signal(at == index)
	if at != index:
		row.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	row.gui_input.connect(func(event: InputEvent) -> void:  # 더블클릭 = 만들기
		var click := event as InputEventMouseButton
		if click != null and click.double_click and click.button_index == MOUSE_BUTTON_LEFT:
			row.accept_event()
			if index != at:
				select(at)
			if not e.has("ex"):  # 전용 아이템은 단추로만 (C-306)
				act())
	_rows.add_child(row)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = 8
	line.offset_right = -8
	line.add_theme_constant_override("separation", 10)
	row.add_child(line)
	var pic := _picture(_icon(e), 32)
	line.add_child(pic)
	var text := VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", -1)
	line.add_child(text)
	var title := _label(text, String(e.name), 14, CozyTheme.INK, false)
	if e.get("locked", false):  # 까닭 글은 또렷하게 두고 그림 · 이름만 흐리게 (C-280)
		pic.modulate.a = 0.4
		title.modulate.a = 0.55
	var under := HBoxContainer.new()
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(under)
	_label(under, String(e.sub), 13, CozyTheme.INK2, false).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var state: Array = _row_state(e)
	_label(under, state[0], 12, state[1], false)


## 줄 오른쪽 한마디와 색
func _row_state(e: Dictionary) -> Array:
	if e.has("ex"):
		if _run.gear_rack.exclusive_made((e.ex as ExclusiveData).owner):
			return ["끼고 있음", CozyTheme.LEAF]
		if String(e.reason) == "":
			return ["만들 수 있음", CozyTheme.LEAF]
		if _run.gear_rack.exclusive_ordered((e.ex as ExclusiveData).owner):
			return ["만드는 중", CozyTheme.LEAF]
		if String(e.reason).begins_with("오늘 주문"):
			return [String(e.reason), CozyTheme.ROSE]
	if e.has("g") and int(e.g.plus) >= _t.rules.enhance_max:
		return ["최대", CozyTheme.LEAF]
	if String(e.reason) == SmithyWork.smithy_block(_t):  # 주인 없음은 줄마다 되풀이하지 않음 (큰 단추 위 한 줄, C-281)
		return ["", CozyTheme.ROSE]
	if e.has("ex"):
		return ["재료 없음", CozyTheme.ROSE]
	return [String(e.reason), CozyTheme.ROSE]


func _picture(tex: Texture2D, side: int) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = tex
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.custom_minimum_size = Vector2(side, side)
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return pic


## 가운데 위: 오늘 주문 (막대 = 지도 위 게이지와 같은 진행, C-273)
func _fill_orders() -> void:
	_clear(_orders)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	_orders.add_child(line)
	if _t.orders.is_empty():
		_label(line, "만드는 중 0 / %d" % SmithyWork.max_orders(_t), 14, CozyTheme.INK, false).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(line, "만드는 것 없음", 13, CozyTheme.INK2, false)
		_orders.reset_size()
		return
	line.add_child(_picture(_icon({"id": String(_t.orders[0].id)}), 32))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	_label(head, "%s 만드는 중" % order_names(_t), 14, CozyTheme.INK, false).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label(head, done_text(_t, _t.orders[0], _order_end) + " 완성", 13, CozyTheme.INK2, false)
	var bar := ProgressBar.new()
	bar.name = "SmithyBar"
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.value = SmithyWork.order_progress(_t, _order_end)
	col.add_child(bar)
	_orders.reset_size()


## 오늘 주문한 것 이름 (건물 창 한 줄도 씀): 「철 칼 · 도구」
static func order_names(t: TerritoryLogic) -> String:
	return " · ".join(PackedStringArray(t.orders.map(func(o: Dictionary) -> String:
		var own: ExclusiveData = ExclusiveData.of(String(o.id))
		return own.display_name if own != null else "도구" if String(o.id) == "tool" else (load("res://data/equipment/%s.tres" % o.id) as EquipmentData).display_name)))


## 완성되는 때 (건물 창도 씀): 「16:20」, 하루가 닫힐 때까지 걸리면 「새벽 06:00」 (조용한 날 「오늘 밤」)
static func done_text(t: TerritoryLogic, order: Dictionary, end: int) -> String:
	var due: int = SmithyWork.order_due(order, end)
	if due >= end:
		return "새벽 06:00" if end >= TerritoryLogic.NIGHT_END else "오늘 밤"
	var clock: int = (due + 360) % 1440
	return "%02d:%02d" % [clock / 60, clock % 60]


## 지금 주문하면 되는 때
func _ready_at(id: String) -> String:
	var order: Dictionary = {"id": id, "at": _t.minute}
	var hours: String = "" if id == "tool" else "%d시간 · " % (SmithyWork.FORGE_MINUTES / 60) if SmithyWork.order_due(order, _order_end) < _order_end else ""
	return hours + done_text(_t, order, _order_end)


func _fill_info(e: Dictionary) -> void:
	_clear(_info)
	var no_smith: String = SmithyWork.smithy_block(_t)  # 주인 없음은 무엇을 골라도 먼저 (C-281)
	_warn.text = "하루가 끝났습니다" if _day_done else no_smith
	var forge: Dictionary = SmithyWork.smithy(_t)
	_seat.visible = not forge.is_empty() and not _t.has_owner(forge) and not _day_done
	_action.text = "강화 (Enter)" if tab == "enhance" else "만들기 (Enter)"
	if e.is_empty():
		_action.disabled = true
	else:
		if e.has("ex"):
			_info_exclusive(e.ex)
		elif e.has("g"):
			_info_enhance(e.g)
		else:
			_info_craft(e)
		if _warn.text == "" and not (e.has("ex") and _run.gear_rack.exclusive_made((e.ex as ExclusiveData).owner)):  # 이미 만든 것은 정보 칸에 「끼고 있음」
			_warn.text = String(e.reason)
		_action.disabled = _day_done or String(e.reason) != ""
	_warn.visible = _warn.text != ""
	_done.text = _result
	_done.visible = _result != ""


func _info_craft(e: Dictionary) -> void:
	var cost: Dictionary
	if e.has("gear"):
		var data: EquipmentData = e.gear
		var grade: int = SmithyWork.craft_grade(_t)
		_title(data.display_name, GRADES[grade])
		if grade <= BattleTypes.Grade.COMMON:
			_label(_info, "만드는 동안 볼크가 관리인이면 고급", 13, CozyTheme.INK2)
		_label(_info, "%s · 공격 +%d" % [GROUPS.get(data.group, "무기"), data.attack], 14)
		cost = SmithyWork.craft_cost(_t, data)
	else:
		_title("도구", "")
		_label(_info, "채집 +%d%%" % roundi(_t.rules.tool_gather_bonus * 100), 14)
		_tool_users()
		cost = SmithyWork.tool_cost(_t)
	_cost_box(cost)
	_ready_line(_ready_at((e.gear as EquipmentData).id if e.has("gear") else "tool"))


## 도구를 쓰는 사람 (C-341): 「쓰는 중 3 / 3」 + 얼굴 · 이름 · 건물, 넷까지 보이고 나머지는 「외 n명」
func _tool_users() -> void:
	var have: int = int(_t.items.get("tool", 0))
	if have <= 0:
		_label(_info, "재료 건물의 낮 일꾼이 저절로 씀", 13, CozyTheme.INK2)
		return
	var users: Array[Dictionary] = SmithyWork.tool_users(_t)
	_label(_info, "쓰는 중 %d / %d" % [users.size(), have], 15, CozyTheme.LEAF if users.size() == have else CozyTheme.WARN).name = "ToolUse"
	if users.is_empty():
		_label(_info, "재료 건물에 일꾼을 앉히면 저절로 씀", 13, CozyTheme.INK2)
	for p: Dictionary in users.slice(0, TOOL_ROWS):
		var line := HBoxContainer.new()
		line.name = "ToolUser_%d" % int(p.id)
		line.add_theme_constant_override("separation", 6)
		_info.add_child(line)
		line.add_child(_picture(PixelArt.servant(p.id, String(p.get("gender", ""))), 26))
		_label(line, "%s · %s" % [p.name, TerritoryLogic.building_data(String(_t.by_uid(int(p.work)).id)).display_name], 13, CozyTheme.INK, false)
	if users.size() > TOOL_ROWS:
		_label(_info, "외 %d명" % (users.size() - TOOL_ROWS), 13, CozyTheme.INK2)


func _info_exclusive(data: ExclusiveData) -> void:
	_title(data.display_name, "%s 전용" % data.owner_name)
	_label(_info, data.effect, 14)
	_label(_info, data.skill_line(), 14).name = "ExclusiveSkill"
	if _run.gear_rack.exclusive_made(data.owner):
		_ready_line("%s 끼고 있음" % BattleTypes.josa(data.owner_name, "이", "가"))
		return
	if not _run.gear_rack.exclusive_ordered(data.owner):
		_cost_box(data.cost, data)
	_ready_line("%s · %s에게 끼워짐" % [_ready_at(data.id) if not _run.gear_rack.exclusive_ordered(data.owner) else "만드는 중", data.owner_name])


func _info_enhance(g: Dictionary) -> void:
	_title(_run.gear_rack.gear_name(g), GRADES[clampi(int(g.grade), 0, 4)])
	var top: bool = int(g.plus) >= _t.rules.enhance_max
	var weapon: bool = GearRack.gear_data(g).slot == EquipmentData.Slot.WEAPON
	if top or not weapon:
		_label(_info, _stat(g, int(g.plus)), 14)
	else:
		var line := HBoxContainer.new()
		_info.add_child(line)
		_label(line, "%s →" % _stat(g, int(g.plus)), 14, CozyTheme.INK, false)
		_label(line, "+%d" % (GearRack.gear_data(g).attack + int(g.plus) + 1), 14, CozyTheme.LEAF, false)
	if not top:
		_action.text = "+%d로 강화 (Enter)" % (int(g.plus) + 1)
		_cost_box({"temper_stone": 1, "gold": _run.gear_rack.enhance_gold(g)})
		_ready_line("바로")
	if not weapon:
		return
	if _t.research.later_act("weapon_element"):  # 속성 새김은 2막
		return
	_info.add_child(HSeparator.new())
	_label(_info, "속성 (+%d부터)" % _t.rules.element_min_plus, 13, CozyTheme.INK2)
	if SmithyWork.smithy_block(_t) == "" and int(g.plus) >= _t.rules.element_min_plus and not _t.research.upgrade_open("weapon_element"):  # 단추 셋이 회색인 까닭 (C-280)
		_label(_info, _t.research.need_text("weapon_element"), 13, CozyTheme.ROSE).name = "ElementWarn"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_info.add_child(row)
	for element: String in _t.rules.element_costs:
		var cost: String = _t.rules.element_costs[element]
		var why: String = _run.gear_rack.element_block_reason(g, element)
		var b := _button("Element_" + element, "%s\n%s %s" % [_element_name(element), Goods.title(cost.get_slice(":", 0)), cost.get_slice(":", 1)], func() -> void: add_element(element))
		b.add_theme_font_size_override("font_size", 13)
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.disabled = _day_done or why != ""
		b.tooltip_text = why
		row.add_child(b)


func _title(text: String, chip: String) -> void:
	var line := HFlowContainer.new()
	line.add_theme_constant_override("h_separation", 10)
	_info.add_child(line)
	_label(line, text, 20, CozyTheme.INK, false)
	if chip == "":
		return
	var tag := PanelContainer.new()
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var flat := StyleBoxFlat.new()
	flat.bg_color = CozyTheme.LILAC
	flat.content_margin_left = 8.0
	flat.content_margin_right = 8.0
	tag.add_theme_stylebox_override("panel", flat)
	line.add_child(tag)
	_label(tag, chip, 13, CozyTheme.GRAPE, false)


## 드는 것: 재료마다 한 줄 (그림 · 이름 · 수 │ 가진 수). 모자란 줄만 빨강
func _cost_box(cost: Dictionary, ex: ExclusiveData = null) -> void:
	_info.add_child(HSeparator.new())
	_label(_info, "드는 것", 13, CozyTheme.INK2)
	if ex != null:
		_cost_line(ex.core_icon(), ex.core, ex.core, 1, 1 if _run.gear_rack.exclusives.has(ex.owner) else 0, ex.core_from)
	for key: String in cost:
		if int(cost[key]) > 0:
			_cost_line(BuildingPanel.res_icon(key), key, Goods.title(key), int(cost[key]), _t.available(key))


## key = 재료 id. 모자라면 누르는 글자 → 공급처 창 (MaterialLink). more = 표에 없는 공급처 (핵심 재료)
func _cost_line(icon: Texture2D, key: String, text: String, need: int, have: int, more: String = "") -> void:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	_info.add_child(line)
	line.add_child(_picture(icon, 16))
	var short: bool = have < need
	line.add_child(MaterialLink.cell(_t, key, "%s %d" % [text, need], have, need, 14, CozyTheme.INK, CozyTheme.ROSE, more))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(gap)
	_label(line, "가진 수 %d" % have, 13, CozyTheme.ROSE if short else CozyTheme.INK2, false)


func _ready_line(text: String) -> void:
	_info.add_child(HSeparator.new())
	_label(_info, "완성", 13, CozyTheme.INK2)
	_label(_info, text, 14)


# ── 키 · 그림 ─────────────────────────────────────────

func _input(event: InputEvent) -> void:
	if ConfirmBox.is_open() or event.is_echo():
		return
	if forging():  # 벼리는 중: Esc · Enter = 끝까지 → 카드 닫기
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
			_skip_forge()
		elif not event is InputEventKey:
			return
	elif event.is_action_pressed("ui_cancel"):
		UiSounds.cue("cancel")
		close()
	elif event.is_action_pressed("shop_tab"):
		var shown: Array[String] = tabs_shown()
		set_tab(shown[(shown.find(tab) + 1) % shown.size()])
	elif event.is_action_pressed("ui_up"):
		step(-1)
		_show_row()
	elif event.is_action_pressed("ui_down"):
		step(1)
		_show_row()
	elif event.is_action_pressed("ui_accept"):
		if not current().has("ex"):  # 하나뿐인 전용 아이템은 단추로만 (Space · Enter에 저절로 만들어지지 않게, C-306)
			act()
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()


## 고른 줄이 목록 밖이면 굴려서 보여 줌
func _show_row() -> void:
	await get_tree().process_frame
	if index < _rows.get_child_count():
		_scroll.ensure_control_visible(_rows.get_child(index) as Control)


## 도트 한 칸 크기 (ShopScreen과 같은 계산: 기본 창 5, 실제 화면 픽셀로 떨어지게)
func _dot() -> float:
	var s: Vector2 = _stage.size
	var k: float = maxf(get_viewport().get_stretch_transform().get_scale().x, 0.01)
	return maxf(roundf(s.y / STAGE_ROWS * k), ceilf(s.x / WALL_COLS * k)) / k


func _draw_stage() -> void:
	var s: Vector2 = _stage.size
	var dot: float = _dot()
	var origin := Vector2(roundf((s.x - WALL_COLS * dot) / 2.0), s.y - STAGE_ROWS * dot)  # 배경 (0, 0) 칸 자리: 가로 가운데 · 아래 맞춤
	_stage.draw_rect(Rect2(Vector2.ZERO, s), Color("a8683c"))
	var b: Dictionary = SmithyWork.smithy(_t)
	var owners: Array[Dictionary] = _t.book.seated(int(b.uid)) if not b.is_empty() else ([] as Array[Dictionary])
	var origin_owner: Vector2 = origin
	var back: Texture2D = PixelArt.texture("smithy", "forge" if not owners.is_empty() or not _t.orders.is_empty() else "forge_cold")  # 만드는 중이면 주인이 없어도 불 (C-281)
	if back != null:
		_stage.draw_texture_rect(back, Rect2(origin, back.get_size() * dot), false)
	if not owners.is_empty():
		var p: Dictionary = owners[0]
		if _forge != null and _forge_card == null and fmod(_forge_t, HIT_SECONDS) / HIT_SECONDS > 0.6:  # 내려칠 때 몸도 한 칸 숙임
			origin_owner.y += dot
		_draw_person(PixelArt.servant(int(p.id), String(p.get("gender", ""))), String(p.name), OWNER_X, origin_owner, dot)
	elif not _t.orders.is_empty():  # 빈자리면 세바스가 두드림
		_draw_person(PixelArt.character("sebas"), "세바스", OWNER_X, origin_owner, dot)
	var overseer: String = String(b.get("assigned", ""))
	if overseer != "":
		_draw_person(PixelArt.overseer(overseer, _t.companions.get(overseer, {})), "%s · 감독" % _overseer_name(overseer), OVERSEER_X, origin, dot)
	if _forge != null:
		_draw_forge(origin, dot)
		return
	var e: Dictionary = current()
	if not e.is_empty() and _icon(e) != null:
		_stage.draw_texture_rect(_icon(e), Rect2(origin + ITEM_AT * dot, Vector2(16, 16) * dot), false)


## 이름 있는 관리인은 이름 (볼크), 없으면 영지에서 부르는 이름
func _overseer_name(id: String) -> String:
	var data: RescueData = RescueData.of(id)
	return data.display_name if data != null else Foremen.companion_name(_t, id)


## 서 있는 사람: 그림에서 몸만 잘라 (빈 둘레를 뺌) 왼쪽 x · 발 높이에 맞춤 + 발밑 이름표
func _draw_person(tex: Texture2D, text: String, x: float, origin: Vector2, dot: float) -> void:
	var width: float = 18.0
	if tex != null:
		var body := Rect2(tex.get_image().get_used_rect())
		width = body.size.x
		_stage.draw_texture_rect_region(tex, Rect2(origin + Vector2(x, FEET_Y - body.size.y) * dot, body.size * dot), body)
	var font: Font = ThemeDB.fallback_font
	var tag := Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12.0, 18.0)
	var at: Vector2 = (origin + Vector2(x + width / 2.0, NAME_Y) * dot - Vector2(tag.x / 2.0, 0)).round()
	_stage.draw_rect(Rect2(at, tag).grow(2.0), CozyTheme.WOOD)
	_stage.draw_rect(Rect2(at, tag), CozyTheme.PAPER)
	_stage.draw_string(font, at + Vector2(6.0, 13.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, CozyTheme.INK)
