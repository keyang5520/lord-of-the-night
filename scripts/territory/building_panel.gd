class_name BuildingPanel
extends RefCounted
## 건물 정보 창 (C-181, 시안 art/source/ui_mockups/04_building_info.png): 오른쪽 선택 창에 건물을 그림.
## 위 = 그림 · 상태 · 설명 + 생산 막대 / 일하는 사람 = 감독 · 일꾼 얼굴 카드 한 줄 + 피로 막대 /
## 건물 단계 줄 + 다음 단계 재료 (모자란 것만 빨강) / 이동 · 업그레이드 · 철거는 창 맨 아래 고정 (scene._select_foot).
## 웹으로 치면 건물 하나를 받아 DOM 조각을 만드는 render 함수 모음. 상태는 scene · TerritoryLogic에 그대로 둠.

## 얼굴 카드 크기 (한 줄에 4장)
const CARD_W: float = 74.0
const FACE: float = 40.0

var scene: TerritoryScene
var _t: TerritoryLogic


func _init(p_scene: TerritoryScene) -> void:
	scene = p_scene
	_t = scene.terr


## 건물 창 전체. 건물별 내용 (공사 줄 · 가공 주문 · 식당 · 창고 상한 · 집 …)은 scene의 옛 함수를 그대로 씀
func fill(b: Dictionary) -> void:
	var side: VBoxContainer = scene.side_box
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	side.add_child(_head(b, data))
	if b.id == "storehouse" and b.days_left == 0:  # [건물] [창고] 탭 (C-188)
		side.add_child(_store_tabs())
	side.add_child(_top(b, data))
	if b.id == "tax_office" and b.days_left == 0:  # 세율 (C-186)
		side.add_child(scene.ledger_ui.tax_section())
	if scene.terr.is_pending_site(b):  # 예비 현장 (C-081): 모인 / 필요 · 순서 · 맨 위로
		WorkSide.blueprint_section(scene, b)
	var made: Control = _production(b)
	if made != null:
		side.add_child(made)
	if Foremen.can_supervise(data) or data.slot_kind() != "":  # 감독 칸은 동료가 없어도 늘 보임 (2026-12-13)
		side.add_child(_people(b, data))
	if scene.the_run != null and scene.the_run.beds.beds_in(b) > 0:  # 치료소 · 병원의 동료 침대
		side.add_child(_beds(b))
	if _t.is_home(b):  # 집도 일터처럼 사람이 단계 위 (C-204)
		side.add_child(_home_people(b, data))
	if data.max_level > 1:
		side.add_child(_stages(b, data))
	if b.days_left == 0 and b.id == "carpenter":  # 공사 줄 (C-153)
		WorkSide.queue_section(scene)
	if b.days_left == 0 and Kitchen.is_kitchen(b):  # 식당 · 빵집 목표량 · 메뉴 (C-130)
		WorkSide.dish_section(scene, b)
	if b.days_left == 0 and _t.logistics.is_craft(b):  # 가공 주문 (C-077)
		WorkSide.craft_section(scene, b)
	if b.days_left == 0 and b.id != "canteen":  # 창고 보관 상한 · 멈춘 이유 (식당 음식 보관은 먹거리 탭)
		WorkSide.storage_section(scene, b)
	WorkSide.building_extras(scene, b)
	_foot(b, data)


## 창고 건물 창의 탭 (C-188): [건물] = 이 창, [창고] = 가운데 창고 창 [보관 · 버리기]
func _store_tabs() -> Control:
	var row := HBoxContainer.new()
	row.name = "StoreTabs"
	row.add_theme_constant_override("separation", 6)
	for entry: Array in [["StoreTab_building", "건물"], ["StoreTab_storage", "창고"]]:
		var tab := Button.new()
		tab.name = entry[0]
		tab.text = entry[1]
		tab.focus_mode = Control.FOCUS_NONE
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		CozyTheme.style_button(tab, CozyTheme.PAPER2, 5.0)
		if entry[0] == "StoreTab_building":
			tab.add_theme_stylebox_override("normal", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 5.0))
			tab.add_theme_color_override("font_color", CozyTheme.INK)
		else:
			tab.tooltip_text = "쌓인 자원 보기 · 버리기 (I)"
			tab.pressed.connect(func() -> void: TownWindows.open_storage(scene, "keep"))
		row.add_child(tab)
	return row


# ── 영주 집 (C-183): 다른 건물 창과 같은 모양 ─────────────────

## 머리 · 그림 · 상태 · 용도 → 지하실 → 영지 단계 (승급 조건) → 맨 아래 「승급 의식」
func fill_castle() -> void:
	var side: VBoxContainer = scene.side_box
	var board: bool = _t.quest_board.is_up()
	var art: String = HouseBuildFx.art(_t.stage, board)
	var fake: Dictionary = {"id": "lord_hall", "level": _t.stage}
	var head: Control = _head(fake, TerritoryLogic.building_data("lord_hall"))
	(head.get_child(0) as Label).text = "영주 집"
	var chip: PanelContainer = head.get_child(1)
	(chip.get_child(0) as Label).text = "영주 집 · %d단계" % _t.stage
	side.add_child(head)
	if board:  # [영주 집] [의뢰 n] (C-336): 게시판이 붙기 전에는 탭 줄 자체가 없음
		side.add_child(_castle_tabs())
		if scene.castle_tab == "quests":
			QuestTab.new(scene).fill(side)
			return
	var reason: String = BuildingLevels.stage_up_block_reason(_t)
	var last: bool = BuildingLevels.stage_up_cost(_t).is_empty()
	var row := HBoxContainer.new()
	row.name = "BuildingTop"
	row.add_theme_constant_override("separation", 10)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.HONEY, 2))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(50, 50)
	pic.texture = PixelArt.td_building(art)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(pic)
	row.add_child(frame)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	var status: Array = ["마지막 단계", CozyTheme.LEAF] if last else (["승급할 수 있음", CozyTheme.GRAPE] if reason == "" else ["%d단계 영지" % _t.stage, CozyTheme.LEAF])
	var pill_row := HBoxContainer.new()
	var pill := PanelContainer.new()
	pill.name = "BuildingStatus"
	pill.add_theme_stylebox_override("panel", CozyTheme.tile(Color(status[1], 0.16), Color(status[1], 0.7), 3))
	pill.add_child(_text("● " + String(status[0]), 12, status[1]))
	pill_row.add_child(pill)
	col.add_child(pill_row)
	var lines: PackedStringArray = ["아가씨의 집. 피 · 금고 · 승급", "피 상한 %d · 해 질 녘 식사 피 %d" % [_t.blood_cap(), _t.castle.meal_cost()]]
	if _t.castle.intel > 0:
		lines.append("심문으로 얻은 정보 %d개: 다음 밤 지도에서 숨은 곳이 보여요." % _t.castle.intel)
	var about := _text("\n".join(lines), 13, CozyTheme.INK2)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.custom_minimum_size = Vector2(220, 0)
	col.add_child(about)
	row.add_child(col)
	side.add_child(row)
	if _t.research.open:  # 지하실 (C-154): 감옥 · 연구대
		side.add_child(_cellar_box())
	side.add_child(_castle_stages(reason))
	var foot: HBoxContainer = scene.select_foot
	foot.visible = true
	var up := Button.new()
	up.name = "StageUpButton"
	up.text = "▲ 승급 의식"
	up.tooltip_text = (reason + "\n" if reason != "" else "") + BuildingLevels.stage_up_text(_t)
	up.disabled = reason != ""
	up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CozyTheme.style_button(up, CozyTheme.LILAC)
	up.pressed.connect(scene.do_stage_up)
	foot.add_child(up)


## 영주 집 창의 탭 (C-336, 창고 탭과 같은 모양): [영주 집] [의뢰 n] — n = 걸린 쪽지 + 영입 쪽지, 받을 보상이 있으면 앞에 붉은 점
func _castle_tabs() -> Control:
	var row := HBoxContainer.new()
	row.name = "CastleTabs"
	row.add_theme_constant_override("separation", 6)
	var quests: QuestBoard = _t.quest_board
	var notes: int = quests.note_count()
	for entry: Array in [["CastleTab_house", "영주 집", "house"], ["CastleTab_quests", ("● " if quests.any_ready() else "") + ("의뢰 %d" % notes if notes > 0 else "의뢰"), "quests"]]:
		var tab := Button.new()
		tab.name = entry[0]
		tab.text = entry[1]
		tab.focus_mode = Control.FOCUS_NONE
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		CozyTheme.style_button(tab, CozyTheme.PAPER2, 5.0)
		var on: bool = scene.castle_tab == entry[2] or (entry[2] == "house" and scene.castle_tab != "quests")
		if on:
			tab.add_theme_stylebox_override("normal", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 5.0))
			tab.add_theme_color_override("font_color", CozyTheme.INK)
		elif entry[2] == "quests" and quests.any_ready():
			tab.add_theme_color_override("font_color", CozyTheme.ROSE)
		if entry[2] == "quests":
			tab.icon = PixelArt.td_building(QuestBoard.BUILDING)
			tab.expand_icon = true
			tab.add_theme_constant_override("icon_max_width", 18)
			tab.tooltip_text = "걸린 쪽지 · 받은 의뢰 (그림 속 게시판을 눌러도 열려요)"
		var key: String = entry[2]
		tab.pressed.connect(func() -> void: scene.set_castle_tab(key))
		row.add_child(tab)
	return row


## 지하실 상자: 감옥 n/m · 지금 연구 + [내려가기]
func _cellar_box() -> Control:
	var castle: CastleLogic = _t.castle
	var box := PanelContainer.new()
	box.name = "CellarBox"
	box.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.LINE, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	col.add_child(_text("지하실", 15, CozyTheme.INK))
	var now: String = "%s · 남은 %d시간" % [ResearchLogic.data(_t.research.current).display_name, _t.research.hours_left()] if _t.research.current != "" else "쉬는 중"
	col.add_child(_text("감옥 %d/%d · 연구: %s" % [castle.prisoners.size(), castle.prison_cells(), now], 13, CozyTheme.INK2))
	row.add_child(col)
	var go := _small_button("내려가기", "영주 집 아래 — 지하 감옥 · 연구대")
	go.name = "CellarButton"
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.pressed.connect(func() -> void: scene.enter_cellar())
	row.add_child(go)
	return box


## 영지 단계 줄 (1 ~ 마지막) + 다음 단계 조건 (있는 것 청록 · 모자란 것 빨강)
func _castle_stages(reason: String) -> Control:
	var col := VBoxContainer.new()
	col.name = "StageBox"
	col.add_theme_constant_override("separation", 6)
	col.add_child(_text("영지 단계", 15, CozyTheme.INK))
	var cost: Dictionary = BuildingLevels.stage_up_cost(_t)
	var top: int = maxi(_t.rules.act1_last_stage, _t.stage)
	var line := HBoxContainer.new()
	line.name = "StageLine"
	for lv in range(1, top + 1):
		if lv > 1:
			var bar := ColorRect.new()
			bar.custom_minimum_size = Vector2(8, 2)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			bar.color = CozyTheme.LEAF if lv <= _t.stage else ((CozyTheme.ROSE if reason != "" else CozyTheme.GRAPE) if lv == _t.stage + 1 else CozyTheme.LINE)
			line.add_child(bar)
		var color: Color = CozyTheme.LEAF if lv <= _t.stage else ((CozyTheme.ROSE if reason != "" else CozyTheme.GRAPE) if lv == _t.stage + 1 else CozyTheme.LINE)
		var mark := PanelContainer.new()
		mark.name = "Stage_%d" % lv
		mark.custom_minimum_size = Vector2(28, 28)
		mark.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.MINT if lv <= _t.stage else CozyTheme.PAPER2, color, 2))
		var num := _text("✓" if lv <= _t.stage else str(lv), 13, CozyTheme.INK if lv <= _t.stage else (color if lv == _t.stage + 1 else CozyTheme.INK3), HORIZONTAL_ALIGNMENT_CENTER)
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		mark.add_child(num)
		line.add_child(mark)
	col.add_child(line)
	if cost.is_empty():
		col.add_child(_text("더 오를 단계가 없어요.", 13, CozyTheme.INK2))
		return col
	var box := PanelContainer.new()
	box.name = "UpgradeCost"
	box.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.LINE, 6))
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	box.add_child(inner)
	var opens: Array[Array] = BuildingLevels.stage_opens(_t)
	inner.add_child(_text(("%d단계에 드는 것" if not opens.is_empty() else "%d단계에 드는 것 · 피 상한 +100") % (_t.stage + 1), 13, CozyTheme.INK))
	var items := HFlowContainer.new()
	items.add_theme_constant_override("h_separation", 10)
	for n: Dictionary in BuildingLevels.stage_up_needs(_t):
		var need: Control = MaterialLink.cell(_t, String(n.key), "%s %d ✓" % [n.name, n.want] if n.ok else "%s %d / %d" % [n.name, n.have, n.want], int(n.have), int(n.want), 13, CozyTheme.LEAF, CozyTheme.ROSE)
		items.add_child(need)
	inner.add_child(items)
	col.add_child(box)
	if not opens.is_empty():
		col.add_child(_stage_opens_box(opens))
	return col


## 「2단계에 열리는 것」 (C-200): 왼쪽 이름 · 오른쪽 내용
func _stage_opens_box(opens: Array[Array]) -> Control:
	var box := PanelContainer.new()
	box.name = "StageOpens"
	box.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.LINE, 6))
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 3)
	box.add_child(inner)
	inner.add_child(_text("%d단계에 열리는 것" % (_t.stage + 1), 13, CozyTheme.INK))
	for line: Array in opens:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var key := _text(String(line[0]), 13, CozyTheme.INK2)
		key.custom_minimum_size = Vector2(58, 0)
		key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(key)
		var what := _text(String(line[1]), 13, CozyTheme.INK)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(what)
		inner.add_child(row)
	return box


# ── 머리 · 위 ───────────────────────────────────────

## 「벌목장 [재료 · 1레벨]」
func _head(b: Dictionary, _data: BuildingData) -> Control:
	var row := HBoxContainer.new()
	row.name = "BuildingHead"
	row.add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.text = _t.home_name(b)
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", CozyTheme.INK)
	row.add_child(title)
	var chip := PanelContainer.new()
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.HONEY, 3))
	var level: int = int(b.get("level", 1))
	chip.add_child(_text("%s · %d레벨" % [_chip_name(String(b.id)), level], 13, CozyTheme.INK))
	row.add_child(chip)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var close := Button.new()  # ✕ (선택 창 위 ✕ 줄 대신, C-181)
	close.name = "BuildingClose"
	close.text = "✕"
	close.tooltip_text = "닫기 (Esc · 빈 땅 클릭)"
	close.focus_mode = Control.FOCUS_NONE
	CozyTheme.style_button(close, CozyTheme.PAPER2, 3.0)
	close.pressed.connect(scene.close_selection)
	row.add_child(close)
	scene.select_close.visible = false
	return row


## 그림 | 상태 알약 · 용도 · 기능 줄 · 전체 효율 · 유지비 (C-243: 올리는 창에만 있던 것을 여기로)
func _top(b: Dictionary, data: BuildingData) -> Control:
	var row := HBoxContainer.new()
	row.name = "BuildingTop"
	row.add_theme_constant_override("separation", 10)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.HONEY, 2))
	frame.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(50, 50)
	pic.texture = PixelArt.td_level(String(b.id), int(b.get("level", 1)))  # 지금 단계 모습 (C-251)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(pic)
	row.add_child(frame)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	var status: Array = _status(b, data)
	var pill_row := HBoxContainer.new()
	var pill := PanelContainer.new()
	pill.name = "BuildingStatus"
	pill.add_theme_stylebox_override("panel", CozyTheme.tile(Color(status[1], 0.16), Color(status[1], 0.7), 3))
	pill.add_child(_text("● " + String(status[0]), 12, status[1]))
	pill_row.add_child(pill)
	col.add_child(pill_row)
	if data.purpose != "":  # 용도 한 줄 (C-061)
		col.add_child(_wrap_text(data.purpose))
	if data.beds == 0:  # 기능 줄 (buildings.csv tooltip). 집은 1레벨 값이라 빼고 아래 「사는 사람」 · 「건물 단계」가 대신
		var feats := VBoxContainer.new()
		feats.name = "BuildingFeatures"
		feats.add_theme_constant_override("separation", 1)
		for tip in WorkReport.tip_rows(_t, data, int(b.get("level", 1))):  # 지금 레벨 값 (C-254)
			if tip.size() == 1 and tip[0] == data.purpose:
				continue
			var line := HBoxContainer.new()  # 「•」 칸 + 글 칸: 이어지는 줄 · 넘어간 줄이 윗줄 첫 글자와 나란히
			line.add_theme_constant_override("separation", 4)
			var dot := _text("•", 13, CozyTheme.INK2)
			dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			line.add_child(dot)
			var body := _wrap_text("\n".join(tip))
			body.custom_minimum_size = Vector2(200, 0)
			body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(body)
			feats.add_child(line)
		col.add_child(feats)
	if status.size() > 2 and String(status[2]) != "":
		col.add_child(_wrap_text(String(status[2])))
	var numbers: Control = _numbers(b, data)
	if numbers != null:
		col.add_child(numbers)
	row.add_child(col)
	return row


## 건물 창 설명 글 한 덩어리 (줄바꿈 · 낱말 단위 넘김)
func _wrap_text(text: String) -> Label:
	var label := _text(text, 13, CozyTheme.INK2)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(220, 0)
	return label


## 「전체 효율 150%  ·  유지비 금화 4/일」 (C-243). 둘 다 없으면 null. 집 유지비는 「사는 사람」 쪽에
func _numbers(b: Dictionary, data: BuildingData) -> Control:
	var parts: Array[Label] = []
	if Foremen.can_supervise(data) and int(b.days_left) == 0:
		var pct: int = roundi(_t.efficiency(b) * 100.0)
		var eff := _text("전체 효율 %d%%" % pct, 13, CozyTheme.LEAF if pct > 100 else (CozyTheme.INK2 if pct == 100 else CozyTheme.BAD))
		eff.name = "BuildingEfficiency"
		eff.tooltip_text = "감독 · 구역 · 칙령 등을 더한 값. 레벨 보너스와 일꾼 솜씨는 따로 곱해요."
		eff.mouse_filter = Control.MOUSE_FILTER_STOP
		parts.append(eff)
	if data.beds == 0:
		var upkeep: String = ""
		var short: bool = false
		if int(b.days_left) > 0:
			if data.upkeep_gold > 0:  # 공사 중 · 예비 현장
				upkeep = "다 지으면 유지비 금화 %d/일" % data.upkeep_gold
		elif _t.wages.upkeep_of(b) > 0:
			upkeep = "유지비 금화 %d/일" % _t.wages.upkeep_of(b)
			short = _t.wages.upkeep_short(b)
		if upkeep != "":
			var cost := _text(upkeep, 13, CozyTheme.BAD if short else CozyTheme.INK2)
			cost.name = "BuildingUpkeep"
			parts.append(cost)
	if parts.is_empty():
		return null
	var line := HBoxContainer.new()
	line.name = "BuildingNumbers"
	line.add_theme_constant_override("separation", 6)
	for i in parts.size():
		if i > 0:
			line.add_child(_text("·", 13, CozyTheme.INK3))
		line.add_child(parts[i])
	return line


## [글, 색, 덧붙일 한 줄]: 짓는 중 · 일꾼 기다림 · 멈춤 · 쉬는 중 · 일하는 중
func _status(b: Dictionary, data: BuildingData) -> Array:
	var building: String = "올리는 중" if b.get("upgrading", false) else "짓는 중"
	if _t.is_pending_site(b):
		return ["예비 현장", CozyTheme.WARN]
	if _t.waiting_carpenter(b):
		return ["일꾼 기다림", CozyTheme.ROSE, "%s: 건축공을 기다림 (주문 순서대로, 건축소 칸을 채우면 더 빨리)" % building]
	if b.days_left > 0 or b.get("upgrading", false):
		return [building, CozyTheme.GRAPE, "%s: %d분 남음 (건축 ★1 건축공 기준)" % [building, _t.build_minutes_left(b)]]
	if data.beds > 0:  # 집 (C-188)
		return ["유지비가 밀림", CozyTheme.ROSE, ("오늘은 집 기분 보너스가 없습니다. " if int(_t.home_tier(b).get("mood", 0)) > 0 else "오늘은 유지비를 못 냄. ") + "내일 06:00에 다시 냅니다."] if _t.wages.upkeep_short(b) else ["사는 사람 %d / %d" % [_t.book.living_in(int(b.uid)), _t.home_beds(b)], CozyTheme.LEAF]
	if _t.wages.upkeep_short(b):  # C-186
		return ["멈춤 · 유지비가 밀림", CozyTheme.INK3, "금고가 모자라 오늘은 쉽니다. 내일 06:00에 다시 유지비를 냅니다."]
	var kind: String = data.slot_kind()
	if kind in ResidentBook.OWNER_JOBS and not _t.has_owner(b):
		return ["멈춤 · 주인 없음", CozyTheme.ROSE]
	if kind != "" and _t.book.sent_to(b.uid).is_empty():
		return ["일꾼 없음", CozyTheme.ROSE]
	if b.id == "hunting_lodge" and _t.lodge_crew(int(b.uid)).is_empty():  # C-195
		return ["동료 없음", CozyTheme.ROSE, "동료 창에서 동료의 낮 일을 「사냥막 일」로 정하면 고기를 잡습니다."]
	var sent: int = _t.book.sent_to(int(b.uid)).size()
	if sent > 0 and _t.secret.shut_count(int(b.uid)) >= sent:  # 의심 10↑: 까닭 없이 「쉬는 중」으로 보이지 않게
		return ["문을 걸어 잠금", CozyTheme.ROSE, "의심 %d: 겁이 나 오늘은 집에서 안 나옵니다. 내일은 다시 나옵니다. 급하면 다른 사람을 앉히세요." % _t.suspicion]
	if _t.logistics.stop_reason(b) != "":
		return ["쉬는 중", CozyTheme.WARN]
	return ["일하는 중", CozyTheme.LEAF]


## 생산 막대: 「다음 나무」 · 감독 · ▬▬▬ · 오늘 +18 (만드는 건물 · 다 지은 뒤만)
func _production(b: Dictionary) -> Control:
	var lg: Logistics = _t.logistics
	var res: String = lg.produce_res(b)
	if res == "" or b.days_left > 0:
		return null
	var box := PanelContainer.new()
	box.name = "ProductionBox"
	box.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.LINE, 6))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(22, 22)
	icon.texture = res_icon(res)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.add_child(_text("다음 " + Goods.title(res), 13, CozyTheme.INK))
	var sub: String = ""
	var tool_more: int = roundi(float(_t.daily_yield(b, true, true).get(res, 0.0))) - roundi(float(_t.daily_yield(b, false, true).get(res, 0.0)))  # 도구 몫 (C-341)
	if String(b.assigned) != "":
		sub = "%s 감독" % Foremen.companion_name(_t, String(b.assigned))
	else:
		var per_day: float = float(_t.daily_yield(b, true, true).get(res, 0.0))  # 실제 생산처럼 도구 · 솜씨 ★까지
		sub = "하루 약 %d개" % roundi(per_day) if per_day > 0.0 else ("동료가 일하면 시작" if b.id == "hunting_lodge" else "일꾼을 앉히면 시작")
	col.add_child(_text(sub, 13, CozyTheme.INK2))
	if tool_more > 0:
		var tool_line := _text(("도구 덕에 +%d" if String(b.assigned) == "" else "도구 덕에 하루 +%d") % tool_more, 13, CozyTheme.LEAF)
		tool_line.name = "ToolMore"
		col.add_child(tool_line)
	if _t.study_bonus(String(b.id)) > 0.0:
		var study_line := _text("연구 덕에 +%d%%" % roundi(_t.study_bonus(String(b.id)) * 100.0), 13, CozyTheme.LEAF)
		study_line.name = "StudyMore"
		col.add_child(study_line)
	row.add_child(col)
	var bar := ProgressBar.new()
	bar.name = "ProductionBar"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(70, 8)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.max_value = 1.0
	bar.value = work_progress(b)
	_bar_style(bar, CozyTheme.LEAF)
	row.add_child(bar)
	var today := _text("오늘 +%d" % _t.got_today(b, res), 13, CozyTheme.LEAF)
	today.name = "ProductionToday"
	row.add_child(today)
	return box


## 다음 1개까지 얼마나 됐나 (0 ~ 1): 이 건물에서 일하는 사람 중 가장 앞선 사람
func work_progress(b: Dictionary) -> float:
	var lg: Logistics = _t.logistics
	var total: float = lg.produce_minutes(b)
	if total <= 0.0:
		return 0.0
	if b.id == "hunting_lodge":
		return clampf(1.0 - float(b.hunt_left) / total, 0.0, 1.0) if float(b.get("hunt_left", 0.0)) > 0.0 else 0.0
	var best: float = 0.0
	for a: Dictionary in lg.agents.values():
		if int(a.get("home", 0)) != int(b.uid) or String(a.get("kind", "")) != "seat":
			continue
		var task: Dictionary = a.get("task", {})
		if String(task.get("stage", "")) != "work":
			continue
		best = maxf(best, clampf(1.0 - float(a.get("work", total)) / total, 0.0, 1.0))
	return best


# ── 일하는 사람 ───────────────────────────────────────

## 「일하는 사람 · 감독 1 · 일꾼 2/2 [−][+]」 + 카드 한 줄 (감독 · 일꾼 · 빈 칸 · 다음 레벨 🔒)
func _people(b: Dictionary, data: BuildingData) -> Control:
	var book: ResidentBook = _t.book
	var kind: String = data.slot_kind()
	var hands: Array[Dictionary] = book.sent_to(b.uid) if kind != "" else ([] as Array[Dictionary])
	var limit: int = book.seats_of(b, kind) if kind != "" else 0
	if b.uid == scene.flash_uid and hands.size() >= limit:
		scene.flash_uid = 0
	var col := VBoxContainer.new()
	col.name = "WorkBox"
	col.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.add_child(_text("일하는 사람", 15, CozyTheme.INK))
	var counts: PackedStringArray = []
	if kind != "":
		counts.append("%s %d / %d" % [data.worker if data.worker != "" else ResidentBook.JOB_TEXT[kind], hands.size(), limit])
	var count := _text(" · ".join(counts), 13, CozyTheme.INK2)
	count.name = "WorkCount"
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if kind in ResidentBook.OWNER_JOBS and b.days_left == 0 and not _t.has_owner(b):  # 비면 빨강 (멈춤)
		count.add_theme_color_override("font_color", CozyTheme.ROSE)
	head.add_child(count)
	if kind != "":
		var minus := _small_button(" − ", "마지막에 보낸 사람을 칸에서 빼 노는 영지민으로")
		minus.disabled = scene.day_done or hands.is_empty()
		minus.pressed.connect(func() -> void:
			var out: Dictionary = book.unseat_last(b.uid)
			if not out.is_empty():
				scene.prompt.text = "%s: %s에서 뺐어요 (%s)." % [out.name, data.display_name, book.job_text(out)]
			scene.refresh())
		head.add_child(minus)
		var plus := _small_button(" + ", "옆에 영지민 목록을 열어 %s 일로 앉힐 사람을 고름" % ResidentBook.JOB_TEXT[kind])
		plus.name = "HandsPlus"
		plus.disabled = scene.day_done or hands.size() >= limit
		plus.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "hands"))
		head.add_child(plus)
	col.add_child(head)
	var cards := HFlowContainer.new()
	cards.name = "WorkCards"
	cards.add_theme_constant_override("h_separation", 6)
	cards.add_theme_constant_override("v_separation", 6)
	if _t.lodge_seats(b) > 0:  # 사냥막은 동료만 (C-195): 누가 일하나는 동료 창의 낮 일에서
		var crew: Array[Dictionary] = _t.lodge_crew(int(b.uid))
		var names: PackedStringArray = []
		for h in crew:
			names.append("%s %s" % [h.name, "★".repeat(int(h.star))])
		var line := _text("동료 %d / %d%s" % [crew.size(), _t.lodge_seats(b), " · " + ", ".join(names) if not names.is_empty() else " · 동료 창에서 낮 일을 「사냥막 일」로"], 13, CozyTheme.INK2)
		line.name = "LodgeCrew"
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(line)
	var flashing: Array[Button] = []
	var ranked: bool = hands.any(func(q: Dictionary) -> bool: return _t.book.rank_label(q) != "")  # 카드 줄에 한 명이라도 있으면 글자 줄 (C-258)
	for i in limit:
		if i < hands.size():
			cards.add_child(_hand_card(b, hands[i], ranked))
		else:
			var empty: Control = _empty_card(b, data)
			cards.add_child(empty)
			if b.uid == scene.flash_uid and not scene.day_done:
				flashing.append(empty.get_meta("button"))
	if kind != "" and int(b.get("level", 1)) < BuildingLevels.top_level(_t, b):  # 다음 레벨에 늘어나는 칸 (건축소 2 → 3 → 4)
		var more: int = data.slots(kind, int(b.get("level", 1)) + 1) - limit
		for i in more:
			cards.add_child(_locked_card(int(b.get("level", 1)) + 1))
	if cards.get_child_count() > 0:
		col.add_child(cards)
	else:
		cards.free()
	if b.days_left > 0 and not hands.is_empty():  # C-153: 미리 앉힌 사람은 완공되면 바로 일하러 감
		col.add_child(_text("공사 중 — 완공되면 바로 일하러 갑니다", 13, CozyTheme.INK2))
	for slot in flashing:  # 노랗게 맥박 (창을 다시 그리면 버튼과 같이 사라짐)
		var tw: Tween = slot.create_tween().set_loops()
		tw.tween_property(slot, "modulate", Color(1.0, 0.8, 0.35), 0.35)
		tw.tween_property(slot, "modulate", Color.WHITE, 0.35)
	if Foremen.can_supervise(data):  # 관리인은 일꾼과 따로, 아래 칸에 (C-306)
		col.add_child(_supervise_part(b))
	return col


## 관리인 부분 (C-306): 가로줄 아래 따로. 일꾼 칸이 아니라 동료가 앉는 덤 자리라는 한 줄
func _supervise_part(b: Dictionary) -> Control:
	var part := VBoxContainer.new()
	part.name = "SupervisePart"
	part.add_theme_constant_override("separation", 6)
	part.add_child(HSeparator.new())
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	head.add_child(_text("관리인", 15, CozyTheme.INK))
	var count := _text("%d / 1" % (0 if String(b.assigned) == "" else 1), 13, CozyTheme.INK2)
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(count)
	part.add_child(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(_supervise_card(b))
	var note := _text("동료가 앉는 자리예요. 비어 있어도 일은 돌아가고, 앉히면 더 빨라져요.", 13, CozyTheme.INK2)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(note)
	part.add_child(row)
	return part


## 감독 카드 (은색 테두리 · 「★ 감독」): 얼굴 칸을 누르면 옆에 동료 목록. 아래 이름 · 보너스 · 피로 막대 · 해제
func _supervise_card(b: Dictionary) -> Control:
	var card := _card("SuperviseSlot", CozyTheme.HONEY, 2)
	var col: VBoxContainer = card.get_child(0)
	col.add_child(_text("★ 감독", 13, CozyTheme.WARN, HORIZONTAL_ALIGNMENT_CENTER))
	var slot := _face_button("SupervisePlus", CozyTheme.HONEY)
	slot.disabled = scene.day_done
	col.add_child(_center(slot))
	slot.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "supervise"))
	if String(b.assigned) == "":
		slot.text = "+"
		slot.add_theme_color_override("font_color", CozyTheme.WARN)
		slot.tooltip_text = "빈 감독 칸 (관리인 1명) — 누르면 옆에 관리인 목록 (관리인 ★이 높을수록, 맞는 건물일수록 효율이 오름)"
		col.add_child(_text("감독 앉히기", 13, CozyTheme.INK2, HORIZONTAL_ALIGNMENT_CENTER))
		return card
	var unit_id: String = String(b.assigned)
	var info: Dictionary = _t.companions.get(unit_id, {})
	var fit: bool = Foremen.sup_fits(_t, unit_id, String(b.id))
	slot.icon = PixelArt.overseer_face(unit_id, info)
	slot.expand_icon = true
	slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.tooltip_text = "피로 %d · %s%s\n누르면 다른 동료로 바꾸기" % [int(info.get("fatigue", 0)), ("맞는 건물 " if fit else "") + _sup_pct(info, fit),
		" · " + String(scene.SUPERVISE_SPECIAL.get(unit_id, "")) if fit and scene.SUPERVISE_SPECIAL.has(unit_id) else ""]
	var who := VBoxContainer.new()
	who.name = "SuperviseWho"
	who.add_theme_constant_override("separation", 0)
	who.add_child(_text(Foremen.companion_name(_t, unit_id), 13, CozyTheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	who.add_child(_text(("◎ " if fit else "") + _sup_pct(info, fit), 13, CozyTheme.WARN, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(who)
	col.add_child(_fatigue_bar(int(info.get("fatigue", 0))))
	var out := _small_button("해제", "감독 해제 (쉬러 감)")
	out.name = "SuperviseOut"
	out.flat = true
	out.add_theme_font_size_override("font_size", 13)
	out.disabled = scene.day_done
	out.pressed.connect(func() -> void:
		Foremen.unassign(_t, unit_id)
		scene.refresh())
	col.add_child(_center(out))
	return card


## 일꾼 카드 (청록 얼굴 테두리): 얼굴 = 왼쪽 클릭 다른 사람으로 바꾸기 (옆 목록, C-282) · 오른쪽 클릭 빼기 (C-116). 이름 · 하는 일 · 피로 막대
func _hand_card(b: Dictionary, p: Dictionary, ranked: bool = false) -> Control:
	var book: ResidentBook = _t.book
	var card := _card("HandCard_%d" % int(p.id), CozyTheme.LINE, 1)
	var col: VBoxContainer = card.get_child(0)
	var slot := _face_button("Hand_%d" % int(p.id), CozyTheme.LEAF)
	slot.icon = PixelArt.servant(p.id, String(p.get("gender", "")))
	slot.expand_icon = true
	slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.tooltip_text = "%s · %s · %s · 효율 %d%%\n왼쪽 클릭: 다른 사람으로 바꾸기 · 오른쪽 클릭: 이 건물에서 빼기" % [p.name, book.years_text(p), book.job_text(p), roundi(book.efficiency(p) * 100)]
	if book.is_hurt(p):
		slot.tooltip_text += "\n" + book.activity(p)
	elif Injuries.at_risk(_t, p, b):
		slot.tooltip_text += "\n녹초: 이대로 일하면 다칠 수 있음"
	if b.days_left > 0:  # 공사 중 칸에 미리 앉음 (C-153): 얼굴 흐리게
		slot.modulate = Color(1, 1, 1, 0.5)
	slot.disabled = scene.day_done
	slot.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "hands", int(p.id)))
	slot.gui_input.connect(func(event: InputEvent) -> void:  # 오른쪽 클릭 = 바로 뺌, 확인 없음 (C-116)
		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and not scene.day_done:
			scene.unseat_hand(p, b))
	if SmithyWork.has_tool(_t, p):  # 도구를 쓰는 중 (C-341)
		slot.tooltip_text += "\n도구 사용 중 · 속도 +%d%%" % roundi(_t.rules.tool_gather_bonus * 100)
		slot.add_child(_tool_badge())
	col.add_child(_center(slot))
	col.add_child(_text(String(p.name), 13, CozyTheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	if ranked:
		col.add_child(_rank_line(p))
	var doing: Array = _doing(b, p)
	col.add_child(_text(String(doing[0]), 10, doing[1], HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_fatigue_bar(int(p.fatigue)))
	return card


## 얼굴 오른쪽 아래 동그란 망치 (C-341)
func _tool_badge() -> Control:
	var badge := Panel.new()
	badge.name = "ToolBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE  # 얼굴 누르기를 안 막음
	var disc := StyleBoxFlat.new()
	disc.bg_color = CozyTheme.HONEY
	disc.border_color = CozyTheme.INK
	disc.set_border_width_all(1)
	disc.set_corner_radius_all(11)
	badge.add_theme_stylebox_override("panel", disc)
	badge.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	badge.offset_left = -18
	badge.offset_top = -18
	badge.offset_right = 4
	badge.offset_bottom = 4
	var pic := TextureRect.new()
	pic.texture = PixelArt.icon("craft")
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	badge.add_child(pic)
	return badge


## 하는 일 한 마디: 「벌목 중」 · 「오는 중」 · 「쉬는 중」
func _doing(b: Dictionary, p: Dictionary) -> Array:
	var lg: Logistics = _t.logistics
	if b.days_left > 0:
		return ["완공 기다림", CozyTheme.INK3]
	if _t.secret.is_shut(p):
		return ["오늘은 문을 잠금", CozyTheme.ROSE]
	var a: Dictionary = lg.agents.get("p:%d" % int(p.id), {})
	if a.is_empty() or int(a.get("home", 0)) != int(b.uid):
		return ["쉬는 중", CozyTheme.GRAPE]
	if String((a.task as Dictionary).get("type", "")) == "eat":
		return ["밥 먹는 중", CozyTheme.INK2]
	if ComfortVisits.is_look(a):
		return ["바람 쐬는 중", CozyTheme.INK2]
	if not lg.action(a).is_empty():
		var job: String = TerritoryLogic.building_data(b.id).worker
		return ["%s 일하는 중" % job if job != "" else "일하는 중", CozyTheme.LEAF]
	if lg.is_walking(a):
		return ["오는 중", CozyTheme.INK2]
	return ["쉬는 중", CozyTheme.GRAPE]


## 빈 일꾼 칸: 점선 같은 흐린 테두리 + 「+」 (누르면 옆에 영지민 목록)
func _empty_card(b: Dictionary, data: BuildingData) -> Control:
	var card := _card("EmptyCard", Color(CozyTheme.INK3, 0.5), 1)
	var col: VBoxContainer = card.get_child(0)
	var slot := _face_button("OwnerSlot" if data.slots_owner > 0 else "SeatSlot", Color(CozyTheme.INK3, 0.6))
	slot.text = "+"
	slot.disabled = scene.day_done
	slot.tooltip_text = "빈 일하는 칸 (영지민) — 누르면 옆에 영지민 목록 (능률순 · 고르면 앉음)"
	slot.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "hands"))
	col.add_child(_center(slot))
	col.add_child(_text("앉히기", 13, CozyTheme.INK2, HORIZONTAL_ALIGNMENT_CENTER))
	card.set_meta("button", slot)
	return card


## 다음 레벨에 생기는 칸: 🔒 n레벨 (흐리게)
func _locked_card(level: int) -> Control:
	var card := _card("LockedCard", Color(CozyTheme.LINE, 0.6), 1)
	card.modulate = Color(1, 1, 1, 0.55)
	var col: VBoxContainer = card.get_child(0)
	var lock := _text("🔒", 18, CozyTheme.INK3, HORIZONTAL_ALIGNMENT_CENTER)
	lock.custom_minimum_size = Vector2(0, FACE)
	lock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	col.add_child(lock)
	col.add_child(_text("%d레벨" % level, 13, CozyTheme.INK3, HORIZONTAL_ALIGNMENT_CENTER))
	card.tooltip_text = "%d레벨이 되면 칸이 늘어요" % level
	return card


# ── 사는 사람 (집, C-204) ─────────────────────────────

## 집 창 (residents.md 8장): 일터 창과 같은 모양 — 「사는 사람 n / m [−][+]」 + 얼굴 카드 (영지민 · 모험가 · 빈자리 · 다음 단계 🔒) + 자리 · 짝 · 유지비 한 줄씩
func _home_people(b: Dictionary, data: BuildingData) -> Control:
	var book: ResidentBook = _t.book
	var living: Array[Dictionary] = book.residents_of(b.uid)
	var guests: Array[Dictionary] = _t.hunters_in(int(b.uid))  # 동료도 집에서 잠 (C-195)
	var beds: int = _t.home_beds(b)
	var col := VBoxContainer.new()
	col.name = "HomeBox"
	col.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.add_child(_text("사는 사람", 15, CozyTheme.INK))
	var count := _text("%d / %d명 · 잠 회복 −%d/시간" % [living.size() + guests.size(), beds, _t.home_sleep(b)], 13, CozyTheme.INK2)
	count.name = "HomeCount"
	count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(count)
	var minus := _small_button(" − ", "마지막 영지민을 내보냄 (한 사람을 고르려면 얼굴 오른쪽 클릭). " + _out_tip())
	minus.name = "HomeMinus"
	minus.disabled = scene.day_done or living.is_empty()
	minus.pressed.connect(func() -> void: scene.move_out(living[-1], b))
	head.add_child(minus)
	var plus := _small_button(" + ", "옆에 영지민 목록을 열어 이 집에 들일 사람을 고름")
	plus.name = "HomePlus"
	plus.disabled = scene.day_done or living.size() + guests.size() >= beds
	plus.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "home"))
	head.add_child(plus)
	col.add_child(head)
	var cards := HFlowContainer.new()
	cards.name = "HomeCards"
	cards.add_theme_constant_override("h_separation", 6)
	cards.add_theme_constant_override("v_separation", 6)
	var ranked: bool = living.any(func(q: Dictionary) -> bool: return book.rank_label(q) != "")
	for p in living:
		cards.add_child(_resident_card(b, p, ranked))
	for h in guests:
		cards.add_child(_lodger_card(b, h))
	for i in maxi(beds - living.size() - guests.size(), 0):
		cards.add_child(_empty_bed_card(b))
	var level: int = int(b.get("level", 1))
	if level < BuildingLevels.top_level(_t, b):
		for i in maxi(int(_t.home_tier(b, level + 1).beds) - beds, 0):
			cards.add_child(_locked_card(level + 1))
	col.add_child(cards)
	var notes: PackedStringArray = []
	if book.poor_home(b):  # 움막 · 판자집 (C-257): 석조 주택이 되면 없음
		notes.append("★3~5는 싫어함 (기분 %d). 혼자가 편한 사람은 괜찮음" % _t.rules.home_paid_poor_mood)
	notes.append("자리: " + book.place_text(b.uid))
	if living.is_empty() and guests.is_empty():
		notes.append("빈 집입니다. 노숙하는 사람이 생기면 알아서 들어옵니다.")
	elif _t.life != null:  # ♥인 둘이 같이 살면 쌍마다 한 줄, 아니면 줄 없음 (C-256)
		for pair: Array in _t.life.bond_pairs():
			var x: Dictionary = book.by_id(int(pair[0]))
			var y: Dictionary = book.by_id(int(pair[1]))
			if int(x.home) == int(b.uid) and int(y.home) == int(b.uid):
				var glad: bool = book.couple_home(b) and _t.life.bond_of(int(x.id)).kind != "crush"
				notes.append("♥ %s %s%s" % [BattleTypes.josa(String(x.name), "과", "와"), y.name, " · 기분 %+d" % _t.rules.home_couple_mood if glad else ""])
	if _t.wages.upkeep_of(b) > 0:
		notes.append("유지비 금화 %d/일%s" % [_t.wages.upkeep_of(b), (" — 오늘은 못 내서 집 기분 보너스 없음" if int(_t.home_tier(b).get("mood", 0)) > 0 else " — 오늘은 유지비를 못 냄") if _t.wages.upkeep_short(b) else ""])
	var about := _text("\n".join(notes), 13, CozyTheme.INK2)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(about)
	return col


func _out_tip() -> String:
	return "집 없이 노숙 (잠 회복 −%d/시간 · 기분 %d 「바닥에서 잠」), 내일부터는 빈 집에 알아서 들어감" % [_t.rules.sleep_rough, _t.rules.mood_values.slept_rough]


## 이름 아래 「★3」 한 줄 (C-258). 안 붙는 사람은 빈 줄 (카드 높이를 맞춤)
func _rank_line(p: Dictionary) -> Label:
	var rank: String = _t.book.rank_label(p)
	var line := _text(rank if rank != "" else " ", 13, CozyTheme.WARN, HORIZONTAL_ALIGNMENT_CENTER)
	line.name = "CardRank_%d" % int(p.id)
	if rank != "":
		line.tooltip_text = _t.book.rank_tip(p)
		line.mouse_filter = Control.MOUSE_FILTER_STOP
	return line


## 사는 영지민 카드: 얼굴 = 왼쪽 클릭 다른 사람으로 바꾸기 (옆 목록, C-287) · 오른쪽 클릭 내보내기. 이름 · 성별 · 기분 · 피로 막대
func _resident_card(b: Dictionary, p: Dictionary, ranked: bool = false) -> Control:
	var gender: String = ResidentBook.GENDER_TEXT.get(p.get("gender", ""), "?")
	var card := _card("HomeCard_%d" % int(p.id), CozyTheme.LINE, 1)
	var col: VBoxContainer = card.get_child(0)
	var slot := _face_button("Home_%d" % int(p.id), CozyTheme.LEAF)
	slot.icon = PixelArt.servant(p.id, String(p.get("gender", "")))
	slot.expand_icon = true
	slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.tooltip_text = "%s · %s (%s) · 기분 %d · 피로 %d\n왼쪽 클릭: 다른 사람으로 바꾸기 · 오른쪽 클릭: 이 집에서 내보내기" % [p.name, _t.book.years_text(p), gender, _t.book.mood(p), int(p.fatigue)]
	slot.disabled = scene.day_done
	slot.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "home", int(p.id)))
	slot.gui_input.connect(func(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and not scene.day_done:
			scene.move_out(p, b))
	col.add_child(_center(slot))
	col.add_child(_text(String(p.name), 13, CozyTheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	if ranked:
		col.add_child(_rank_line(p))
	col.add_child(_text("%s · 기분 %d" % [gender, _t.book.mood(p)], 13, CozyTheme.INK2, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_fatigue_bar(int(p.fatigue)))
	return card


## 이 집에서 자는 모험가 카드 (왼쪽 클릭 = 영지민으로 바꾸기, C-287. 내보내기 없음, 새벽에 빈 집으로 알아서 들어감)
func _lodger_card(b: Dictionary, h: Dictionary) -> Control:
	var id: String = String(h.id)
	var card := _card("LodgerCard_" + id, CozyTheme.HONEY, 1)
	var col: VBoxContainer = card.get_child(0)
	var slot := _face_button("Lodger_" + id, CozyTheme.HONEY)
	slot.icon = PixelArt.unit(id) if PixelArt.unit(id) != null else PixelArt.servant(absi(hash(id)))
	slot.expand_icon = true
	slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.tooltip_text = "%s · 동료 %s\n왼쪽 클릭: 다른 사람으로 바꾸기" % [h.name, "★".repeat(int(h.star))]
	slot.disabled = scene.day_done
	slot.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "home", 0, id))
	col.add_child(_center(slot))
	col.add_child(_text(String(h.name), 13, CozyTheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_text("동료", 13, CozyTheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	return card


## 「동료 침대 n / m」 + 카드 한 줄 (누운 동료 · 빈 침대 「+」 · 다음 레벨 🔒). 「+」를 누르면 아래에 다친 동료 목록
func _beds(b: Dictionary) -> Control:
	var run: RunState = scene.the_run
	var beds: CompanionBeds = run.beds
	var uid: int = int(b.uid)
	var level: int = int(b.get("level", 1))
	var who: Array[String] = beds.sleepers(uid)
	var count: int = beds.beds_in(b)
	var col := VBoxContainer.new()
	col.name = "BedBox"
	col.add_theme_constant_override("separation", 6)
	col.add_child(HSeparator.new())
	var head := HBoxContainer.new()
	head.add_child(_text("동료 침대", 15, CozyTheme.INK))
	var number := _text("%d / %d · 1시간에 HP +%d%%" % [who.size(), count, roundi(beds.heal_of(level))], 13, CozyTheme.INK2)
	number.name = "BedCount"
	number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(number)
	col.add_child(head)
	var cards := HFlowContainer.new()
	cards.name = "BedCards"
	cards.add_theme_constant_override("h_separation", 6)
	cards.add_theme_constant_override("v_separation", 6)
	for id: String in who:
		cards.add_child(_patient_card(id))
	for i in count - who.size():
		cards.add_child(_clinic_bed_card(uid))
	if level < BuildingLevels.top_level(_t, b):
		for i in _t.rules.clinic_beds[level] - count:
			cards.add_child(_locked_card(level + 1))
	col.add_child(cards)
	if scene.bed_pick_uid == uid and who.size() < count:
		col.add_child(_hurt_list(uid))
	return col


## 침대에 누운 동료: 얼굴 (누르면 일어남) · 이름 · 초록 HP 막대 · 「62% · 8시간 뒤 가득」
func _patient_card(id: String) -> Control:
	var beds: CompanionBeds = scene.the_run.beds
	var card := _card("BedCard_" + id, CozyTheme.LEAF, 1)
	var col: VBoxContainer = card.get_child(0)
	var slot := _face_button("Bed_" + id, CozyTheme.LEAF)
	slot.icon = _companion_face(id)
	slot.expand_icon = true
	slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.tooltip_text = "%s · %s\n누르면 침대에서 일어남" % [scene.the_run.hunter(id).name, beds.full_text(id)]
	slot.disabled = scene.day_done
	slot.pressed.connect(func() -> void:
		beds.rise(id)
		scene.refresh())
	col.add_child(_center(slot))
	col.add_child(_text(String(scene.the_run.hunter(id).name), 13, CozyTheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	var bar := ProgressBar.new()
	bar.name = "BedHp"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	bar.max_value = 100
	bar.value = beds.ratio(id)
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.tooltip_text = "1시간에 HP +%s%%" % String.num(beds.rate(id), 1).trim_suffix(".0")
	_bar_style(bar, Color("7cbf6b"))
	col.add_child(bar)
	col.add_child(_text("%d%%" % beds.pct(id), 13, CozyTheme.INK, HORIZONTAL_ALIGNMENT_CENTER))
	col.add_child(_text("%d시간 뒤 가득" % beds.hours_left(id), 12, CozyTheme.INK2, HORIZONTAL_ALIGNMENT_CENTER))
	return card


## 빈 침대 「+」
func _clinic_bed_card(uid: int) -> Control:
	var card := _card("ClinicBed", Color(CozyTheme.INK3, 0.5), 1)
	var col: VBoxContainer = card.get_child(0)
	var slot := _face_button("ClinicBedSlot", Color(CozyTheme.INK3, 0.6))
	slot.text = "+"
	slot.disabled = scene.day_done
	slot.tooltip_text = "빈 침대 — 누르면 아래에 다친 동료 목록"
	slot.pressed.connect(func() -> void:
		scene.bed_pick_uid = 0 if scene.bed_pick_uid == uid else uid
		scene.refresh())
	col.add_child(_center(slot))
	col.add_child(_text("눕히기", 13, CozyTheme.INK2, HORIZONTAL_ALIGNMENT_CENTER))
	return card


## 다친 동료 목록: 누르면 그 침대에 눕힘
func _hurt_list(uid: int) -> Control:
	var run: RunState = scene.the_run
	var col := VBoxContainer.new()
	col.name = "HurtList"
	col.add_theme_constant_override("separation", 4)
	for h: Dictionary in run.hunter_list:
		var id: String = String(h.id)
		if not run.beds.is_hurt(id) or not run.beds.bed_of(id).is_empty():
			continue
		var pick := _small_button("%s · %s" % [h.name, run.beds.state_text(id)], run.beds.full_text(id))
		pick.name = "LieDown_" + id
		pick.icon = _companion_face(id)
		pick.expand_icon = true
		pick.custom_minimum_size.y = 34
		pick.add_theme_font_size_override("font_size", 13)
		pick.disabled = scene.day_done or run.beds.lie_block(id, uid) != ""
		pick.pressed.connect(func() -> void:
			scene.bed_pick_uid = 0
			run.beds.lie(id, uid)
			scene.refresh())
		col.add_child(pick)
	if col.get_child_count() == 0:
		col.add_child(_text("다친 동료가 없어요", 13, CozyTheme.INK2))
	return col


func _companion_face(id: String) -> Texture2D:
	var h: Dictionary = scene.the_run.hunter(id)
	var art: Texture2D = PixelArt.hunter(h)
	return art if art != null else PortraitArt.hunter(id, String(h.get("named", "")), String(h.get("job", "")))


## 빈자리 카드: 「+」 (누르면 옆에 영지민 목록)
func _empty_bed_card(b: Dictionary) -> Control:
	var card := _card("EmptyBed", Color(CozyTheme.INK3, 0.5), 1)
	var col: VBoxContainer = card.get_child(0)
	var slot := _face_button("BedSlot", Color(CozyTheme.INK3, 0.6))
	slot.text = "+"
	slot.disabled = scene.day_done
	slot.tooltip_text = "빈자리 — 누르면 옆에 영지민 목록 (고르면 이 집으로)"
	slot.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "home"))
	col.add_child(_center(slot))
	col.add_child(_text("들이기", 13, CozyTheme.INK2, HORIZONTAL_ALIGNMENT_CENTER))
	return card


# ── 건물 단계 ───────────────────────────────────────

## 「건물 단계 · 레벨 보너스 +0%」 + 레벨 줄 (✓ · 다음 · 그다음) + 「n레벨에 드는 것」 재료 (모자란 것만 빨강)
func _stages(b: Dictionary, data: BuildingData) -> Control:
	var level: int = int(b.get("level", 1))
	var col := VBoxContainer.new()
	col.name = "StageBox"
	col.add_theme_constant_override("separation", 6)
	col.add_child(_text("건물 단계", 15, CozyTheme.INK))  # 지금 값은 아래 상자의 「지금」 칸에 (C-255)
	var cost: Dictionary = BuildingLevels.upgrade_cost(_t, b)
	var short: int = 0
	for key: String in cost:
		if _t.available(key) < int(cost[key]):
			short += 1
	_stage_line(b, data, level, col, short)
	if cost.is_empty():
		col.add_child(_text("최고 레벨이에요.", 13, CozyTheme.INK2))
		var now_grid := GridContainer.new()  # 지금 값 두 칸 (이름 │ 값)
		now_grid.name = "LevelNow"
		now_grid.columns = 2
		now_grid.add_theme_constant_override("h_separation", 8)
		for row: Dictionary in BuildingLevels.level_rows(_t, b, level):
			var nm := _text(String(row.name), 13, CozyTheme.INK2)
			nm.custom_minimum_size = Vector2(GAIN_NAME_W, 0)
			now_grid.add_child(nm)
			now_grid.add_child(_text(String(row.value), 13, CozyTheme.INK))
		if now_grid.get_child_count() > 0:
			col.add_child(now_grid)
		return col
	var box := PanelContainer.new()
	box.name = "UpgradeCost"
	box.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.LINE, 6))
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 4)
	box.add_child(inner)
	inner.add_child(_upgrade_gains(b, data, level))
	var rule := ColorRect.new()  # 가는 줄: 위 「n레벨이 되면」 / 아래 「드는 것」
	rule.color = CozyTheme.LINE
	rule.custom_minimum_size = Vector2(0, 1)
	inner.add_child(rule)
	var needs := VBoxContainer.new()
	needs.name = "UpgradeNeeds"
	needs.add_theme_constant_override("separation", 4)
	inner.add_child(needs)
	needs.add_child(_text("드는 것", 13, CozyTheme.INK))
	var items := HFlowContainer.new()
	items.add_theme_constant_override("h_separation", 10)
	for key: String in cost:
		var have: int = _t.available(key)
		var need: int = int(cost[key])
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 3)
		var icon := TextureRect.new()
		icon.custom_minimum_size = Vector2(14, 14)
		icon.texture = res_icon(key)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.add_child(icon)
		var name: String = Goods.title(key) if Goods.NAMES.has(key) else scene.item_name(key)
		var ok: bool = have >= need
		cell.add_child(MaterialLink.cell(_t, key, "%s %d ✓" % [name, need] if ok else "%s %d / %d" % [name, have, need], have, need, 13, CozyTheme.LEAF, CozyTheme.ROSE))
		items.add_child(cell)
	needs.add_child(items)
	var mins: int = roundi(_t.upgrade_minutes(b))  # 공사 시간 (게임 분, 건설 카드와 같은 말)
	var span: String = ("%d시간 %d분" % [mins / 60, mins % 60] if mins % 60 != 0 else "%d시간" % (mins / 60)) if mins >= 60 else "%d분" % mins
	var time := _text("공사 %s (건축 ★1 한 명)" % span, 13, CozyTheme.INK2)
	time.name = "UpgradeTime"
	needs.add_child(time)
	var reqs: Array[Dictionary] = BuildingLevels.upgrade_conditions(_t, b)  # 조건 줄 (C-184): 맞으면 청록 ✓, 안 맞으면 빨강 ✗
	var reqs_ok: bool = true
	for req: Dictionary in reqs:
		reqs_ok = reqs_ok and bool(req.ok)
		var req_line := _text(("✓ " if req.ok else "✗ ") + String(req.text), 13, CozyTheme.LEAF if req.ok else CozyTheme.ROSE)
		req_line.name = "UpgradeReq"
		req_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		req_line.custom_minimum_size = Vector2(280, 0)
		needs.add_child(req_line)
	var reason: String = BuildingLevels.upgrade_block_reason(_t, b.uid)
	if reason != "" and short == 0 and reqs_ok:  # 재료 · 조건 말고 막힌 이유 (짓는 중 · 올리는 중)
		var why := _text(reason, 13, CozyTheme.WARN)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size = Vector2(280, 0)
		needs.add_child(why)
	col.add_child(box)
	return col


## 단계 줄: ● ─ ● ─ ○
func _stage_line(b: Dictionary, data: BuildingData, level: int, col: VBoxContainer, short: int) -> void:
	var line := HBoxContainer.new()
	line.name = "StageLine"
	line.add_theme_constant_override("separation", 0)
	for lv in range(1, BuildingLevels.top_level(_t, b) + 1):
		if lv > 1:
			var bar := ColorRect.new()  # 이음 줄: 끝난 단계까지 청록, 다음까지 빨강(모자람) · 보라, 그 뒤 회색
			bar.custom_minimum_size = Vector2(8, 2)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			bar.color = CozyTheme.LEAF if lv <= level else ((CozyTheme.ROSE if short > 0 else CozyTheme.GRAPE) if lv == level + 1 else CozyTheme.LINE)
			var holder := VBoxContainer.new()
			holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			holder.add_theme_constant_override("separation", 0)
			var pad := Control.new()
			pad.custom_minimum_size = Vector2(0, 13)
			holder.add_child(pad)
			holder.add_child(bar)
			line.add_child(holder)
		line.add_child(_stage_step(b, data, lv, level, short))
	col.add_child(line)


const GAIN_NAME_W: float = 96.0


## 「n레벨이 되면 · 이름」 + 바뀌는 줄 (이름 │ 지금 │ → │ 다음, 유지비는 맨 아래 주황) + 밤 보너스 (C-255)
func _upgrade_gains(b: Dictionary, data: BuildingData, level: int) -> Control:
	var box := VBoxContainer.new()
	box.name = "UpgradeGainsBox"
	box.add_theme_constant_override("separation", 3)
	box.add_child(_text("%d레벨이 되면 · %s" % [level + 1, _t.home_name(b, level + 1)], 13, CozyTheme.INK))
	var grid := GridContainer.new()
	grid.name = "UpgradeGains"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 2)
	for row: Dictionary in BuildingLevels.level_changes(_t, b, level, level + 1):
		var nm := _text(String(row.name), 13, CozyTheme.INK2)
		nm.custom_minimum_size = Vector2(GAIN_NAME_W, 0)
		grid.add_child(nm)
		grid.add_child(_text(String(row.now), 13, CozyTheme.INK2, HORIZONTAL_ALIGNMENT_RIGHT))
		grid.add_child(_text("→", 13, CozyTheme.INK3))
		var nx := _text(String(row.next), 13, CozyTheme.WARN if bool(row.upkeep) else CozyTheme.LEAF)
		nx.add_theme_constant_override("outline_size", 1)  # 굵게: 같은 색 테두리 1px
		nx.add_theme_color_override("font_outline_color", CozyTheme.WARN if bool(row.upkeep) else CozyTheme.LEAF)
		grid.add_child(nx)
	if grid.get_child_count() > 0:
		box.add_child(grid)
	if data.night_bonuses.size() >= level and TerritoryLogic.BONUS_TEXT.has(data.night_bonuses[level - 1]):
		var bonus := HBoxContainer.new()  # 밤 보너스: 이름 │ 글 (화살표 없이, 길면 글 칸 안에서 줄바꿈)
		bonus.add_theme_constant_override("separation", 6)
		var nm := _text("밤 보너스", 13, CozyTheme.INK2)
		nm.custom_minimum_size = Vector2(GAIN_NAME_W, 0)
		nm.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		bonus.add_child(nm)
		var text := _text(String(TerritoryLogic.BONUS_TEXT.get(data.night_bonuses[level - 1], "")), 13, CozyTheme.LEAF)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.custom_minimum_size = Vector2(160, 0)
		bonus.add_child(text)
		box.add_child(bonus)
	return box


## 단계 칸 하나: 네모 (✓ · 숫자) + 「n레벨」 + 한 마디 (일꾼 수 · 모자람)
func _stage_step(b: Dictionary, data: BuildingData, lv: int, level: int, short: int) -> Control:
	var col := VBoxContainer.new()
	col.name = "Stage_%d" % lv
	col.custom_minimum_size = Vector2(70, 0)
	col.add_theme_constant_override("separation", 2)
	var color: Color = CozyTheme.LINE
	if lv <= level:
		color = CozyTheme.LEAF
	elif lv == level + 1:
		color = CozyTheme.ROSE if short > 0 else CozyTheme.GRAPE
	var mark := PanelContainer.new()
	mark.custom_minimum_size = Vector2(28, 28)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mark.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.MINT if lv <= level else CozyTheme.PAPER2, color, 2))
	var num := _text("✓" if lv <= level else str(lv), 13, CozyTheme.INK if lv <= level else (color if lv == level + 1 else CozyTheme.INK3), HORIZONTAL_ALIGNMENT_CENTER)
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_child(num)
	col.add_child(mark)
	var tone: Color = CozyTheme.INK if lv <= level else (color if lv == level + 1 else CozyTheme.INK3)
	col.add_child(_text("%d레벨" % lv, 12, tone, HORIZONTAL_ALIGNMENT_CENTER))
	var note: String = ""
	if lv == level + 1 and short > 0:
		note = "%d개 모자람" % short
	elif data.beds > 0 or _t.rules.level_names.has(b.id):  # 단계 이름 (C-188 · C-191)
		note = _t.home_name(b, lv)
	elif data.slot_kind() != "":
		note = "%s %d" % [data.worker if data.worker != "" else ResidentBook.JOB_TEXT[data.slot_kind()], data.slots(data.slot_kind(), lv)]
	elif lv >= 2 and data.night_bonuses.size() >= lv - 1:
		note = "밤 보너스"
	if note != "":
		col.add_child(_text(note, 11, tone, HORIZONTAL_ALIGNMENT_CENTER))
	return col


# ── 맨 아래 고정: 이동 · 업그레이드 · 철거 (짓는 중이면 취소) ───────────────────

func _foot(b: Dictionary, data: BuildingData) -> void:
	var foot: HBoxContainer = scene.select_foot
	foot.visible = true
	var move := Button.new()
	move.name = "MoveButton"
	move.text = "✥ 이동"
	move.tooltip_text = "무료로 바로 옮깁니다. 빈 땅에만 놓을 수 있어요"
	move.disabled = scene.day_done
	move.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CozyTheme.style_button(move, CozyTheme.SKY)
	move.pressed.connect(func() -> void: scene.start_move(int(b.uid)))
	foot.add_child(move)
	if b.get("upgrading", false):  # 올리는 중: 업그레이드 자리에 취소
		var stop := Button.new()
		stop.name = "CancelUpgradeButton"
		stop.text = "업그레이드 취소"
		stop.tooltip_text = "올리던 공사만 그만둡니다. 건물은 그대로 남고 낸 비용은 전부 돌려받음"
		stop.disabled = scene.day_done
		stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stop.size_flags_stretch_ratio = 1.4
		CozyTheme.style_button(stop, CozyTheme.LILAC)
		stop.pressed.connect(func() -> void: scene.ask_cancel_upgrade(b))
		foot.add_child(stop)
	elif data.max_level > 1:
		var level: int = int(b.get("level", 1))
		var cost: Dictionary = BuildingLevels.upgrade_cost(_t, b)
		var reason: String = BuildingLevels.upgrade_block_reason(_t, b.uid)
		var up := Button.new()
		up.name = "UpgradeButton"
		up.text = "▲ 업그레이드"  # 비용 · 막힌 이유는 위 단계 상자 · 툴팁
		var parts: PackedStringArray = []
		for key: String in cost:
			var name: String = Goods.title(key) if Goods.NAMES.has(key) else scene.item_name(key)
			parts.append("%s %d" % [name, cost[key]])
		up.tooltip_text = ("%d레벨: %s" % [level + 1, ", ".join(parts)] if not cost.is_empty() else "최고 레벨") + ("\n(%s)" % reason if reason != "" and not cost.is_empty() else "")
		up.disabled = reason != "" or scene.day_done
		up.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		up.size_flags_stretch_ratio = 1.4
		CozyTheme.style_button(up, CozyTheme.LILAC)
		up.pressed.connect(func() -> void: scene.ask_upgrade(b))  # 확인 창 → [예]일 때 재료가 빠짐 (C-071)
		foot.add_child(up)
		if cost.size() > 0:
			var gs: GameStore = GameStore.now  # 오토로드 (전역 스토어)는 노드로 찾음: class_name 스크립트는 먼저 컴파일돼서
			if gs != null:
				gs.first.call_deferred("first_upgrade", "UpgradeButton")  # 처음 키울 수 있는 건물 창 (C-061)
	var remove := Button.new()
	remove.name = "DemolishButton"
	var building: bool = _t.is_new_site(b)  # 아직 안 지은 것은 「취소」, 서 있는 건물은 「철거」
	remove.text = "취소" if building else "철거"
	remove.tooltip_text = "공사를 그만둡니다. 낸 비용은 전부 바로 돌려받음 (재료를 기다리는 현장은 아직 낸 것이 없음)" if building else "건물을 헐고 지은 비용의 50%를 바로 돌려받음"
	remove.disabled = scene.day_done
	remove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CozyTheme.style_button(remove, CozyTheme.PINK)
	remove.add_theme_color_override("font_color", CozyTheme.ROSE)
	remove.pressed.connect(func() -> void: scene.ask_demolish(b))  # 확인 창 (C-071)
	foot.add_child(remove)


# ── 작은 부품 ───────────────────────────────────────

## 자원 · 재료 아이콘 (도트, 없으면 null)
static func res_icon(key: String) -> Texture2D:
	var tex: Texture2D = PixelArt.icon(res_icon_file(key))
	return tex if tex != null else PixelArt.icon("craft")  # 그림 없는 밤 재료


static func res_icon_file(key: String) -> String:
	return String(WorkMotion.RES_ICON.get(key, key))


## 건물이 들어 있는 건설 칩 이름 (재료 · 마을 …)
static func _chip_name(building_id: String) -> String:
	for entry: Array in TerritoryTabs.CHIPS:
		if (entry[2] as Array).has(building_id):
			return String(entry[1])
	return "건물"


func _card(card_name: String, border: Color, _width: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = card_name
	card.custom_minimum_size = Vector2(CARD_W, 0)
	card.add_theme_stylebox_override("panel", CozyTheme.tile(CozyTheme.PAPER2, border, 4))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	card.add_child(col)
	return card


func _face_button(button_name: String, border: Color) -> Button:
	var slot := Button.new()
	slot.name = button_name
	slot.custom_minimum_size = Vector2(FACE, FACE)
	slot.focus_mode = Control.FOCUS_NONE
	slot.add_theme_font_size_override("font_size", 18)
	slot.add_theme_stylebox_override("normal", CozyTheme.tile(CozyTheme.PAPER.lightened(0.5), border, 2))
	slot.add_theme_stylebox_override("hover", CozyTheme.tile(CozyTheme.LEMON.lightened(0.4), border.darkened(0.15), 2))
	slot.add_theme_stylebox_override("pressed", CozyTheme.tile(CozyTheme.LEMON.lightened(0.4), CozyTheme.WOOD, 2))
	slot.add_theme_stylebox_override("disabled", CozyTheme.tile(CozyTheme.PAPER2, Color(border, 0.5), 2))
	slot.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return slot


func _center(node: Control) -> CenterContainer:
	var c := CenterContainer.new()
	c.add_child(node)
	return c


func _fatigue_bar(fatigue: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.name = "FatigueBar"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 4)
	bar.max_value = 100
	bar.value = clampi(fatigue, 0, 100)
	bar.tooltip_text = "피로 %d" % fatigue
	var stage: int = _t.rules.fatigue_stage(fatigue)
	_bar_style(bar, [Color("7cbf6b"), Color("f0b83e"), Color("f08a3e"), CozyTheme.BAD][clampi(stage, 0, 3)])
	return bar


static func _bar_style(bar: ProgressBar, fill: Color) -> void:
	CozyTheme.style_bar(bar, fill)


func _small_button(text: String, tip: String) -> Button:
	var button := Button.new()
	button.text = text
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	CozyTheme.style_button(button, CozyTheme.PEACH, 2.0)
	return button


func _text(text: String, size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


## 관리인 ★이 더해 주는 효율 「+40%」
func _sup_pct(info: Dictionary, fit: bool) -> String:
	var table: PackedFloat32Array = _t.rules.sup_fit_bonus if fit else _t.rules.sup_other_bonus
	return "+%d%%" % roundi(table[clampi(int(info.get("star", 1)), 1, table.size()) - 1] * 100.0)
