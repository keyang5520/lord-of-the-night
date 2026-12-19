class_name StorageWindow
extends Control
## 창고 창 (C-140): 영지 위 가운데 창. 탭 [보관] [버리기] [건물] — 창고를 누르거나 영주 집 「보관함」 · 자원 바 「창고 열기」 · I 키로 엶.
## 보관 = 자원마다 칸 (개수 · 상한 막대), 버리기 = 칸을 골라 몇 개 버림 (확인 창 C-071), 건물 = 누른 창고의 Lv · 상한 · 업그레이드 · 이동 · 철거.
## 자원은 영지 전체 하나의 수 (C-059) → 어느 창고를 눌러도 같은 칸. 열려 있는 동안 영지 시계는 멈춤 (territory_scene이 봄).
## 웹으로 치면 영지 페이지 위에 뜨는 모달 컴포넌트 (탭 · 격자 · 아래 액션 줄).

signal closed
## 버렸을 때 (영지 화면이 숫자를 다시 그림)
signal changed
## [건물] 탭 버튼: "upgrade" · "move" · "demolish" · "detail" (영지 화면이 처리, 창을 닫을지는 거기서)
signal building_action(action: String, uid: int)
## 상점 링크
signal shop_requested
## [버리기] 탭을 그렸을 때 (서장 14단계 「쌓아 둘 곳」, C-139)
signal drop_tab_shown

const GOLD: Color = Color(1.0, 0.82, 0.3)
const CELL: Vector2 = Vector2(56, 56)
const COLUMNS: int = 8
## 묶음 차례 (C-067 · C-112 마법). 피 · 금화는 창고 밖이라 안 보임
const GROUP_ORDER: Array[String] = ["wood", "stone", "metal", "food", "magic", "other"]
const GROUP_LABELS: Dictionary = {"wood": "나무류", "stone": "돌류", "metal": "금속류", "food": "음식류", "magic": "재료", "other": "그 밖"}
const GROUP_COLORS: Dictionary = {"wood": Color(0.62, 0.45, 0.28), "stone": Color(0.6, 0.6, 0.62), "metal": Color(0.5, 0.62, 0.75),
	"food": Color(0.85, 0.7, 0.35), "magic": Color(0.65, 0.45, 0.9), "other": Color(0.5, 0.5, 0.5)}
## 마지막에 본 탭 (런 저장 아님, 게임이 켜 있는 동안만)
static var last_tab: String = "keep"

var tab: String = "keep"
## 고른 자원 (버리기 탭)
var picked: String = ""
## 버릴 양
var amount: int = 1
var _t: TerritoryLogic
## [건물] 탭의 창고 (0 = 영주 집 보관함에서 엶 → [건물] 탭 없음)
var _uid: int = 0
var _panel: PanelContainer
var _body: VBoxContainer
var _tabs: HBoxContainer
var _drop_row: HBoxContainer
var _note: Label


## uid: 누른 창고 (0 = 영주 집 보관함 · 자원 바 · 단축키), start_tab: "keep" · "drop" · "building" ("" = 마지막에 본 탭)
func setup(territory: TerritoryLogic, uid: int = 0, start_tab: String = "") -> void:
	_t = territory
	_uid = uid
	tab = start_tab if start_tab != "" else last_tab
	if tab == "building" and _uid == 0:
		tab = "keep"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if size == Vector2.ZERO:
		size = get_viewport_rect().size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.name = "StorageDim"
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(event: InputEvent) -> void:  # 창 밖 클릭 = 닫기
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			close())
	add_child(dim)
	var view: Vector2 = size
	var box_size := Vector2(minf(640.0, view.x * 0.9), minf(460.0, view.y * 0.9))
	_panel = PanelContainer.new()
	_panel.name = "StoragePanel"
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
	if event.is_pressed() and not event.is_echo() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("open_storage")):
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


## 창을 다시 그림 (탭 · 고른 칸 · 숫자)
func rebuild() -> void:
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	var lg: Logistics = _t.logistics
	if picked != "" and lg.stock(picked) <= 0:
		picked = ""
	amount = clampi(amount, 1, maxi(lg.stock(picked), 1)) if picked != "" else 1
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	_panel.add_child(root)
	# 머리: 제목 · 상한 · ✕
	var head := HBoxContainer.new()
	root.add_child(head)
	var title := Label.new()
	title.name = "StorageTitle"
	title.text = "창고" if _store_count() > 0 else "영주 집 보관함"
	title.add_theme_font_size_override("font_size", 20)
	head.add_child(title)
	var cap := Label.new()
	cap.name = "StorageCap"
	cap.text = _cap_text()
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cap.add_theme_font_size_override("font_size", 12)
	cap.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	head.add_child(cap)
	var x := _button("StorageClose", "✕", close)
	head.add_child(x)
	# 탭
	_tabs = HBoxContainer.new()
	_tabs.name = "StorageTabs"
	_tabs.add_theme_constant_override("separation", 4)
	root.add_child(_tabs)
	for t: Array in [["keep", "보관"], ["drop", "버리기"], ["building", "건물"]]:
		if t[0] == "building" and _uid == 0:
			continue
		var id: String = t[0]
		var b := _button("StorageTab_" + id, String(t[1]), func() -> void: show_tab(id))
		b.flat = tab != id
		if tab == id:
			b.add_theme_color_override("font_color", GOLD)
		_tabs.add_child(b)
	# 몸통
	var scroll := ScrollContainer.new()
	scroll.name = "StorageScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	scroll.add_child(_body)
	if tab == "building":
		_building_tab()
	else:
		_grid_tab()
	if tab == "drop":
		_drop_line(root)
		drop_tab_shown.emit()
	_note = Label.new()
	_note.name = "StorageNote"
	_note.text = "상한을 넘게 들어오면 넘친 물건 창이 뜹니다. 창고를 더 짓거나 올리면 상한이 늘어납니다."
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_font_size_override("font_size", 11)
	_note.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	root.add_child(_note)


## 보관 · 버리기 탭: 묶음마다 칸 격자
func _grid_tab() -> void:
	var lg: Logistics = _t.logistics
	var any: bool = false
	for g: String in GROUP_ORDER:
		var list: Array[String] = []
		for res: String in lg.group_items(g):
			if Logistics.STORED.has(res) and (lg.seen.has(res) or lg.stock(res) > 0):  # 한 번도 얻은 적 없는 자원은 안 보임
				list.append(res)
		if list.is_empty():
			continue
		any = true
		var label := Label.new()
		label.text = String(GROUP_LABELS[g])
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", GOLD)
		_body.add_child(label)
		var grid := GridContainer.new()
		grid.name = "Group_" + g
		grid.columns = COLUMNS
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		_body.add_child(grid)
		for res: String in list:
			grid.add_child(_cell(res, g))
	if not any:
		var empty := Label.new()
		empty.text = "아직 쌓아 둔 것이 없습니다."
		_body.add_child(empty)


## 자원 칸: 이름 · 개수 + 아래 막대 (지금 / 상한, 90% 이상 주황 · 가득 빨강). 0이면 흐림
func _cell(res: String, group: String) -> Control:
	var lg: Logistics = _t.logistics
	var now: int = lg.stock(res)
	var cap: int = lg.capacity(res)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	var b := Button.new()
	b.name = "Cell_" + res
	b.custom_minimum_size = CELL
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.text = "%s\n%d" % [TerritoryLogic.resource_name(res), now]
	b.add_theme_font_size_override("font_size", 11)
	b.tooltip_text = "%s  %d / %d" % [TerritoryLogic.resource_name(res), now, cap]
	var style := StyleBoxFlat.new()
	style.bg_color = (GROUP_COLORS[group] as Color).darkened(0.65)
	style.set_border_width_all(2 if res == picked else 1)
	style.border_color = GOLD if res == picked else (GROUP_COLORS[group] as Color).darkened(0.2)
	b.add_theme_stylebox_override("normal", style)
	if now <= 0:
		b.modulate = Color(1, 1, 1, 0.4)
		b.disabled = tab == "drop"
	b.pressed.connect(func() -> void:
		picked = res
		amount = 1
		if tab != "drop":
			tab = "drop"
			last_tab = "drop"
		rebuild())
	col.add_child(b)
	var bar := ProgressBar.new()
	bar.name = "Bar_" + res
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(CELL.x, 4)
	bar.max_value = maxi(cap, 1)
	bar.value = mini(now, maxi(cap, 1))
	var fill := StyleBoxFlat.new()
	var ratio: float = float(now) / float(maxi(cap, 1))
	fill.bg_color = Color(0.9, 0.3, 0.25) if ratio >= 1.0 else (Color(1.0, 0.6, 0.2) if ratio >= 0.9 else Color(0.45, 0.8, 0.45))
	bar.add_theme_stylebox_override("fill", fill)
	col.add_child(bar)
	return col


## 버릴 줄 (버리기 탭): 이름 · 지금 n · [−] k [+] · [10] · [절반] · [전부] · [버리기] (+ 상점에 팔기)
func _drop_line(root: VBoxContainer) -> void:
	var lg: Logistics = _t.logistics
	_drop_row = HBoxContainer.new()
	_drop_row.name = "DropRow"
	_drop_row.add_theme_constant_override("separation", 4)
	root.add_child(_drop_row)
	if picked == "":
		var hint := Label.new()
		hint.text = "버릴 칸을 고르십시오."
		hint.add_theme_font_size_override("font_size", 12)
		_drop_row.add_child(hint)
		return
	var now: int = lg.stock(picked)
	var name_label := Label.new()
	name_label.name = "DropName"
	name_label.text = "%s · 지금 %d" % [TerritoryLogic.resource_name(picked), now]
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drop_row.add_child(name_label)
	_drop_row.add_child(_button("DropMinus", "−", func() -> void: _set_amount(amount - 1)))
	var n := Label.new()
	n.name = "DropAmount"
	n.text = str(amount)
	n.custom_minimum_size = Vector2(36, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drop_row.add_child(n)
	_drop_row.add_child(_button("DropPlus", "+", func() -> void: _set_amount(amount + 1)))
	_drop_row.add_child(_button("Drop10", "10", func() -> void: _set_amount(10)))
	_drop_row.add_child(_button("DropHalf", "절반", func() -> void: _set_amount(maxi(now / 2, 1))))
	_drop_row.add_child(_button("DropAll", "전부", func() -> void: _set_amount(now)))
	var drop := _button("DropButton", "버리기", ask_drop)
	drop.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	_drop_row.add_child(drop)
	if _t.shop.built():  # 상점이 있으면 (C-086): 버리기 전에 팔기
		var sell := _button("DropShop", "버리기 전에: 상점에 팔기", func() -> void: shop_requested.emit())
		sell.flat = true
		sell.add_theme_font_size_override("font_size", 11)
		sell.disabled = not _t.shop.is_open()
		sell.tooltip_text = "상점은 06~22시" if sell.disabled else ""
		root.add_child(sell)


func _set_amount(n: int) -> void:
	amount = clampi(n, 1, maxi(_t.logistics.stock(picked), 1))
	rebuild()


## [버리기] → 확인 창 (C-071) → [예]면 버림
func ask_drop() -> void:
	if picked == "":
		return
	var res: String = picked
	var n: int = amount
	var res_name: String = TerritoryLogic.resource_name(res)
	ConfirmBox.ask("%s %d%s 버리시겠습니까?" % [res_name, n, ConfirmBox.obj(str(n))], ["버린 것은 돌아오지 않습니다"], func() -> void:
		drop(res, n))


## 버림 (넘친 물건 창과 같은 함수, C-059). 0 아래로는 안 감
func drop(res: String, n: int) -> void:
	var lg: Logistics = _t.logistics
	var before: int = lg.stock(res)
	lg.discard(res, n)
	var gone: int = before - lg.stock(res)
	rebuild()
	if gone > 0:
		_note.text = "%s %d%s 버렸습니다" % [TerritoryLogic.resource_name(res), gone, ConfirmBox.obj(str(gone))]
		var cell: Control = find_child("Cell_" + res, true, false)
		if cell != null:  # 칸이 한 번 흔들림
			var tw := create_tween()
			var x0: float = cell.position.x
			for dx: float in [4.0, -4.0, 2.0, 0.0]:
				tw.tween_property(cell, "position:x", x0 + dx, 0.04)
	changed.emit()


## [건물] 탭: 누른 창고의 이름 · Lv · 더하는 상한 · 업그레이드 · 이동 · 철거 (자세한 건 건물 창)
func _building_tab() -> void:
	var b: Dictionary = _t.by_uid(_uid)
	if b.is_empty():
		return
	var data: BuildingData = TerritoryLogic.building_data(String(b.id))
	var level: int = int(b.get("level", 1))
	var head := Label.new()
	head.name = "BuildingName"
	head.text = "%s  Lv %d" % [data.display_name, level]
	head.add_theme_font_size_override("font_size", 16)
	_body.add_child(head)
	var parts: PackedStringArray = []
	for res: String in data.storage:
		parts.append("%s +%d" % [TerritoryLogic.resource_name(res), data.storage_cap(res, level)])
	var adds := Label.new()
	adds.name = "BuildingAdds"
	adds.text = "이 창고가 더하는 상한: " + (" · ".join(parts) if not parts.is_empty() else "없음")
	adds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	adds.add_theme_font_size_override("font_size", 12)
	_body.add_child(adds)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_body.add_child(row)
	var reason: String = _t.upgrade_block_reason(_uid)
	var up := _button("BuildingUpgrade", "업그레이드", func() -> void: building_action.emit("upgrade", _uid))
	up.disabled = reason != ""
	up.tooltip_text = reason
	row.add_child(up)
	row.add_child(_button("BuildingMove", "이동", func() -> void: building_action.emit("move", _uid)))
	row.add_child(_button("BuildingDemolish", "철거", func() -> void: building_action.emit("demolish", _uid)))
	row.add_child(_button("BuildingDetail", "건물 창 (감독 칸 · 자세히)", func() -> void: building_action.emit("detail", _uid)))


func _store_count() -> int:
	return _t.buildings.filter(func(b: Dictionary) -> bool: return String(b.id) == "storehouse" and int(b.days_left) == 0).size()


## 「보관 상한: 자원마다 n (창고 n채 · Lv n)」 — 나무 상한을 대표로
func _cap_text() -> String:
	var stores: Array = _t.buildings.filter(func(b: Dictionary) -> bool: return String(b.id) == "storehouse" and int(b.days_left) == 0)
	var top: int = 0
	for b: Dictionary in stores:
		top = maxi(top, int(b.get("level", 1)))
	var base: String = "보관 상한: 자원마다 %d" % _t.logistics.capacity("wood")
	return base + (" (창고 %d채 · Lv %d)" % [stores.size(), top] if not stores.is_empty() else " (영주 집)")


func _button(node_name: String, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(on_press)
	return b
