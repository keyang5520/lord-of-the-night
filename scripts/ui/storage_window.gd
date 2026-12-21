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

const GOLD: Color = Color(0.79, 0.83, 0.9)  # 달빛 은색 (C-180 달밤의 성채)
## 표 한 줄 높이 (C-181)
const ROW_H: float = 40.0
## 거르개 (C-181): [id, 글]
const FILTERS: Array[Array] = [["all", "전체"], ["wood", "나무류"], ["stone", "돌류"], ["metal", "금속류"], ["food", "식량"], ["magic", "연구 재료"], ["full", "가득 찬 것"]]
## 묶음 차례 (C-067 · C-112 마법). 피 · 금화는 창고 밖이라 안 보임
const GROUP_ORDER: Array[String] = ["wood", "stone", "metal", "food", "magic", "other"]
const GROUP_LABELS: Dictionary = {"wood": "나무류", "stone": "돌류", "metal": "금속류", "food": "식량", "magic": "연구 재료 (밤에서)", "other": "그 밖"}
const GROUP_COLORS: Dictionary = {"wood": Color(0.62, 0.45, 0.28), "stone": Color(0.6, 0.6, 0.62), "metal": Color(0.5, 0.62, 0.75),
	"food": Color(0.85, 0.7, 0.35), "magic": Color(0.65, 0.45, 0.9), "other": Color(0.5, 0.5, 0.5)}
## 마지막에 본 탭 (런 저장 아님, 게임이 켜 있는 동안만)
static var last_tab: String = "keep"
## 거르개 · 찾기 글 (게임이 켜 있는 동안만)
static var filter: String = "all"
static var search: String = ""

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
	var box_size := Vector2(minf(1080.0, view.x - 40.0), minf(600.0, view.y - 28.0))  # 시안 크기 (C-181)
	_panel = PanelContainer.new()
	_panel.name = "StoragePanel"
	_panel.position = (view - box_size) / 2.0
	_panel.size = box_size
	_panel.custom_minimum_size = box_size
	_panel.add_theme_stylebox_override("panel", MoonTheme.window(0.98, 10.0))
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


## 창을 다시 그림 (머리 띠 · 요약 넷 · 거르개 · 두 줄 표 · 아래 줄, C-181 시안 03_storage)
func rebuild() -> void:
	for child in _panel.get_children():
		_panel.remove_child(child)
		child.queue_free()
	var lg: Logistics = _t.logistics
	if picked != "" and lg.stock(picked) <= 0:
		picked = ""
	amount = clampi(amount, 1, maxi(lg.stock(picked), 1)) if picked != "" else 1
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	_panel.add_child(root)
	root.add_child(_head())
	if tab != "building":
		root.add_child(_summary())
		root.add_child(_filters())
	# 몸통
	var scroll := ScrollContainer.new()
	scroll.name = "StorageScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 6)
	scroll.add_child(_body)
	if tab == "building":
		_building_tab()
	else:
		_grid_tab()
	if tab == "drop":
		_drop_line(root)
		drop_tab_shown.emit()
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	root.add_child(foot)
	_note = Label.new()
	_note.name = "StorageNote"
	_note.text = "상한은 창고 %d채 + 영주 집 광 기준이에요. 창고를 더 짓거나 올리면 늘어나요. 넘게 들어오면 넘친 물건 창이 떠요." % _store_count()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.add_theme_font_size_override("font_size", 12)
	_note.add_theme_color_override("font_color", MoonTheme.INK2)
	foot.add_child(_note)
	if _t.shop.built():  # 상점 링크 (C-086)
		var shop := _button("StorageShop", "상점 가기 ›", func() -> void: shop_requested.emit())
		MoonTheme.style_button(shop, 6.0)
		shop.disabled = not _t.shop.is_open()
		shop.tooltip_text = "상점은 06~22시" if shop.disabled else "남는 것을 팔아요"
		foot.add_child(shop)


## 머리 띠: 그림 · 「창고」 · 탭 [보관 · 버리기 · 건물] · 「건물 · 창고 n레벨」 · 영지 시계 멈춤 · ✕
func _head() -> Control:
	var band := PanelContainer.new()
	band.name = "StorageHead"
	var style := MoonTheme.box(MoonTheme.HEAD, MoonTheme.HEAD, 0, 6)
	style.border_color = MoonTheme.BLOOD
	style.border_width_bottom = 2
	band.add_theme_stylebox_override("panel", style)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	band.add_child(head)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(30, 30)
	pic.texture = PixelArt.td_building("storehouse")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	head.add_child(pic)
	var title := Label.new()
	title.name = "StorageTitle"
	title.text = "창고" if _store_count() > 0 else "영주 집 보관함"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", MoonTheme.SILVER_HI)
	head.add_child(title)
	_tabs = HBoxContainer.new()
	_tabs.name = "StorageTabs"
	_tabs.add_theme_constant_override("separation", 4)
	head.add_child(_tabs)
	for t: Array in [["keep", "보관"], ["drop", "버리기"], ["building", "건물"]]:
		if t[0] == "building" and _uid == 0:
			continue
		var id: String = t[0]
		var b := _button("StorageTab_" + id, String(t[1]), func() -> void: show_tab(id))
		MoonTheme.style_button(b, 5.0)
		if tab == id:
			b.add_theme_stylebox_override("normal", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.SILVER_HI, 2, 5.0))
			b.add_theme_color_override("font_color", MoonTheme.SILVER_HI)
		_tabs.add_child(b)
	var cap := Label.new()
	cap.name = "StorageCap"
	cap.text = _cap_text()
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cap.add_theme_font_size_override("font_size", 12)
	cap.add_theme_color_override("font_color", MoonTheme.INK2)
	head.add_child(cap)
	var pause := PanelContainer.new()
	pause.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.BUTTON_ON, MoonTheme.DOING, 1, 4))
	var pause_text := Label.new()
	pause_text.text = "영지 시계 멈춤"
	pause_text.add_theme_font_size_override("font_size", 11)
	pause_text.add_theme_color_override("font_color", MoonTheme.INK)
	pause.add_child(pause_text)
	head.add_child(pause)
	var x := _button("StorageClose", "✕", close)
	MoonTheme.style_button(x, 4.0)
	head.add_child(x)
	return band


## 요약 넷: 쌓인 자원 n종 · 오늘 들어옴 · 오늘 나감 · 곧 가득 참
func _summary() -> Control:
	var lg: Logistics = _t.logistics
	var row := HBoxContainer.new()
	row.name = "StorageSummary"
	row.add_theme_constant_override("separation", 0)
	var kinds: int = 0
	var got: int = 0
	var used: int = 0
	for res: String in Logistics.STORED:
		if lg.stock(res) > 0:
			kinds += 1
		got += int(lg.today_in.get(res, 0))
		used += int(lg.today_out.get(res, 0))
	var soon: Array = soon_full()
	row.add_child(_stat("SumKinds", "gather", "쌓인 자원", "%d종" % kinds, MoonTheme.INK))
	row.add_child(_stat("SumIn", "dispatch", "오늘 들어옴", "+%d" % got, MoonTheme.DONE))
	row.add_child(_stat("SumOut", "food", "오늘 나감 · 먹고 쓴 것", "−%d" % used if used > 0 else "0", MoonTheme.BLOOD_HI))
	if soon.is_empty():
		row.add_child(_stat("SumSoon", "clear", "곧 가득 참", "없음", MoonTheme.INK2))
	else:
		row.add_child(_stat("SumSoon", String(BuildingPanel.res_icon_file(String(soon[0]))), "곧 가득 참",
			"%s · %s" % [TerritoryLogic.resource_name(String(soon[0])), String(soon[1])], MoonTheme.BLOOD_HI, true))
	return row


## 가장 먼저 가득 찰 자원 [id, 「2시간 뒤」 · 「가득」 · 「92%」] (없으면 [])
func soon_full() -> Array:
	var lg: Logistics = _t.logistics
	var best: String = ""
	var best_h: float = INF
	var hours: float = maxf(float(_t.minute) / 60.0, 1.0)
	for res: String in Logistics.STORED:
		var cap: int = lg.capacity(res)
		var now: int = lg.stock(res)
		if cap <= 0 or now <= 0:
			continue
		if now >= cap:
			return [res, "가득"]
		var rate: float = float(int(lg.today_in.get(res, 0)) - int(lg.today_out.get(res, 0))) / hours
		if rate <= 0.0:
			if float(now) / cap >= 0.9 and best == "":
				best = res
			continue
		var h: float = float(cap - now) / rate
		if h < best_h and h <= 24.0:
			best_h = h
			best = res
	if best == "":
		return []
	if best_h == INF:
		return [best, "%d%%" % roundi(100.0 * lg.stock(best) / lg.capacity(best))]
	return [best, "%d시간 뒤" % maxi(ceili(best_h), 1)]


func _stat(node_name: String, icon: String, label: String, value: String, color: Color, warn: bool = false) -> Control:
	var card := PanelContainer.new()
	card.name = node_name
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 1, 8))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", MoonTheme.box(Color(MoonTheme.HEAD, 0.6) if warn else MoonTheme.PARCH, MoonTheme.BLOOD if warn else MoonTheme.LINE, 2, 4))
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(26, 26)
	pic.texture = PixelArt.icon(icon)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(pic)
	row.add_child(frame)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.add_child(_label(label, 11, MoonTheme.INK2))
	var big := _label(value, 20, color)
	big.name = node_name + "Value"
	col.add_child(big)
	row.add_child(col)
	return card


## 거르개: 전체 · 나무류 · 돌류 · 금속류 · 식량 · 연구 재료 · ⚠ 가득 찬 것 | 🔍 찾기
func _filters() -> Control:
	var row := HBoxContainer.new()
	row.name = "StorageFilters"
	row.add_theme_constant_override("separation", 6)
	for f: Array in FILTERS:
		var id: String = f[0]
		var b := _button("StorageFilter_" + id, String(f[1]), func() -> void:
			filter = id
			rebuild())
		MoonTheme.style_button(b, 5.0)
		if id == "full":
			b.icon = TerritoryHud.icon("alert-triangle")
			b.add_theme_constant_override("icon_max_width", 14)
			b.add_theme_color_override("font_color", MoonTheme.BLOOD_HI)
			b.add_theme_stylebox_override("normal", MoonTheme.box(Color(MoonTheme.HEAD, 0.6), MoonTheme.BLOOD, 2, 5.0))
		if filter == id:
			b.add_theme_stylebox_override("normal", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.SILVER_HI, 2, 5.0))
			b.add_theme_color_override("font_color", MoonTheme.SILVER_HI)
		row.add_child(b)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var find := LineEdit.new()
	find.name = "StorageSearch"
	find.placeholder_text = "🔍 찾기"
	find.text = search
	find.custom_minimum_size = Vector2(180, 0)
	find.add_theme_stylebox_override("normal", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 1, 6))
	find.text_changed.connect(func(text: String) -> void:
		search = text
		_fill_table()
		find.grab_focus.call_deferred())
	row.add_child(find)
	return row


## 보관 · 버리기 탭: 두 줄 표 (왼쪽 나무 · 돌 · 금속 · 연구 재료 / 오른쪽 식량 · 그 밖, 줄 수가 반반이 되게)
func _grid_tab() -> void:
	_fill_table()


func _fill_table() -> void:
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var lg: Logistics = _t.logistics
	var sections: Array[Array] = []
	var total: int = 0
	for g: String in GROUP_ORDER:
		if filter in GROUP_ORDER and filter != g:
			continue
		var list: Array[String] = []
		for res: String in lg.group_items(g):
			if not Logistics.STORED.has(res) or not (lg.seen.has(res) or lg.stock(res) > 0):  # 한 번도 얻은 적 없는 자원은 안 보임
				continue
			if filter == "full" and float(lg.stock(res)) < 0.9 * maxi(lg.capacity(res), 1):
				continue
			if search != "" and not TerritoryLogic.resource_name(res).contains(search):
				continue
			list.append(res)
		if list.is_empty():
			continue
		sections.append([g, list])
		total += list.size()
	var table := PanelContainer.new()
	table.name = "StorageTable"
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.add_theme_stylebox_override("panel", MoonTheme.box(MoonTheme.PARCH2, MoonTheme.LINE, 1, 8))
	_body.add_child(table)
	if sections.is_empty():
		table.add_child(_label("아직 쌓아 둔 것이 없어요." if filter == "all" and search == "" else "맞는 자원이 없어요.", 13, MoonTheme.INK2))
		return
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	table.add_child(cols)
	var left := VBoxContainer.new()
	var right := VBoxContainer.new()
	for col: VBoxContainer in [left, right]:
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		col.add_child(_table_head())
	cols.add_child(left)
	var line := VSeparator.new()
	var stroke := StyleBoxLine.new()
	stroke.color = MoonTheme.LINE
	stroke.thickness = 2
	stroke.vertical = true
	line.add_theme_stylebox_override("separator", stroke)
	cols.add_child(line)
	cols.add_child(right)
	var placed: int = 0
	for sec: Array in sections:
		var target: VBoxContainer = left if placed < ceili(total / 2.0) or sections.size() == 1 else right
		var label := _label(String(GROUP_LABELS[sec[0]]), 12, MoonTheme.INK2)
		label.name = "Group_" + String(sec[0])
		target.add_child(label)
		for res: String in sec[1]:
			target.add_child(_cell(res, String(sec[0])))
		placed += (sec[1] as Array).size()


## 표 머리: 자원 · 보유 / 상한 · 오늘 · 7일
func _table_head() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	for h: Array in [["자원", 120], ["보유 / 상한", 150], ["오늘", 46], ["7일", 70]]:
		var l := _label(String(h[0]), 12, MoonTheme.INK2)
		l.custom_minimum_size = Vector2(float(h[1]), 0)
		if String(h[0]) == "자원":
			l.custom_minimum_size.x += 24
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if String(h[0]) == "오늘" else HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(l)
	return row


## 자원 한 줄 (누르면 고름 → [버리기] 탭): 그림 · 이름 | 지금 / 상한 + 막대 (90% 이상 빨강) | 오늘 ± | 7일 막대 | 가득 차면 「버리기」
func _cell(res: String, _group: String) -> Control:
	var lg: Logistics = _t.logistics
	var now: int = lg.stock(res)
	var cap: int = lg.capacity(res)
	var ratio: float = float(now) / float(maxi(cap, 1))
	var b := Button.new()
	b.name = "Cell_" + res
	b.custom_minimum_size = Vector2(0, ROW_H)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "%s  %d / %d" % [_t.material_label(res), now, cap]
	var on: bool = res == picked
	b.add_theme_stylebox_override("normal", MoonTheme.box(MoonTheme.BUTTON_ON if on else Color(0, 0, 0, 0), MoonTheme.SILVER if on else Color(0, 0, 0, 0), 1, 4))
	b.add_theme_stylebox_override("hover", MoonTheme.box(Color(MoonTheme.BUTTON_ON, 0.6), Color(MoonTheme.SILVER, 0.5), 1, 4))
	b.add_theme_stylebox_override("pressed", MoonTheme.box(MoonTheme.BUTTON_ON, MoonTheme.SILVER, 1, 4))
	b.add_theme_stylebox_override("disabled", MoonTheme.box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 1, 4))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if now <= 0:
		b.disabled = tab == "drop"
	b.pressed.connect(func() -> void:
		picked = res
		amount = 1
		if tab != "drop":
			tab = "drop"
			last_tab = "drop"
		rebuild())
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -6
	row.add_theme_constant_override("separation", 8)
	b.add_child(row)
	if now <= 0:
		row.modulate = Color(1, 1, 1, 0.5)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(20, 20)
	pic.texture = BuildingPanel.res_icon(res)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(pic)
	var name_l := _label(TerritoryLogic.resource_name(res), 14, MoonTheme.INK)
	name_l.custom_minimum_size = Vector2(108, 0)
	name_l.clip_text = true
	row.add_child(name_l)
	var amount_col := VBoxContainer.new()
	amount_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	amount_col.custom_minimum_size = Vector2(150, 0)
	amount_col.alignment = BoxContainer.ALIGNMENT_CENTER
	amount_col.add_theme_constant_override("separation", 2)
	var full: bool = ratio >= 0.9
	var nums := RichTextLabel.new()
	nums.bbcode_enabled = true
	nums.fit_content = true
	nums.scroll_active = false
	nums.autowrap_mode = TextServer.AUTOWRAP_OFF
	nums.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nums.add_theme_font_size_override("normal_font_size", 13)
	nums.text = "[color=#%s]%d[/color] [color=#%s]/ %d[/color]" % [(MoonTheme.BLOOD_HI if full else MoonTheme.INK).to_html(false), now, MoonTheme.INK2.to_html(false), cap]
	amount_col.add_child(nums)
	var bar := ProgressBar.new()
	bar.name = "Bar_" + res
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.custom_minimum_size = Vector2(140, 4)
	bar.max_value = maxi(cap, 1)
	bar.value = mini(now, maxi(cap, 1))
	var back := StyleBoxFlat.new()
	back.bg_color = Color("0f0b16")
	bar.add_theme_stylebox_override("background", back)
	var fill := StyleBoxFlat.new()
	fill.bg_color = MoonTheme.BLOOD if full else MoonTheme.DONE
	bar.add_theme_stylebox_override("fill", fill)
	amount_col.add_child(bar)
	row.add_child(amount_col)
	var net: int = int(lg.today_in.get(res, 0)) - int(lg.today_out.get(res, 0))
	var today := _label("%+d" % net if net != 0 else "0", 14, MoonTheme.DONE if net > 0 else (MoonTheme.BLOOD_HI if net < 0 else MoonTheme.INK2))
	today.custom_minimum_size = Vector2(46, 0)
	today.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(today)
	var days: Array = (lg.history.get(res, []) as Array).duplicate()
	days.append(net)
	var spark := Spark.new()
	spark.values = days.slice(maxi(days.size() - 7, 0))
	spark.custom_minimum_size = Vector2(70, 20)
	spark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spark)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	if full and now > 0:
		var tag := PanelContainer.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tag.add_theme_stylebox_override("panel", MoonTheme.box(Color(MoonTheme.HEAD, 0.7), MoonTheme.BLOOD, 1, 3))
		tag.add_child(_label("버리기", 11, MoonTheme.BLOOD_HI))
		row.add_child(tag)
	return b


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


## 7일 막대: 하루 순증을 작은 세로 막대로 (+ 위로 은색 · − 흐린 빨강 · 0은 바닥 점)
class Spark:
	extends Control
	var values: Array = []

	func _draw() -> void:
		var n: int = 7
		var w: float = size.x / n
		var top: float = 1.0
		for v in values:
			top = maxf(top, absf(float(v)))
		var start: int = n - values.size()
		for i in n:
			var x: float = i * w + 1.0
			if i < start:
				draw_rect(Rect2(x, size.y - 2.0, w - 3.0, 2.0), Color(MoonTheme.INK3, 0.5))
				continue
			var v: float = float(values[i - start])
			var h: float = maxf(absf(v) / top * (size.y - 2.0), 2.0)
			var color: Color = Color(MoonTheme.INK2, 0.85) if v > 0 else (Color(MoonTheme.BLOOD, 0.75) if v < 0 else Color(MoonTheme.INK3, 0.5))
			if i == n - 1:
				color = color.lightened(0.25)
			draw_rect(Rect2(x, size.y - h, w - 3.0, h), color)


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
