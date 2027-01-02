class_name BuildingPanel
extends RefCounted
## 건물 정보 창 (오른쪽 아래): 머리 (그림 · 이름 · 상태) · 문제 띠 · 만드는 것 · 사람 얼굴 · 다음 레벨 · 접힌 「자세히」 · 맨 아래 고정 단추.
## 늘 떠 있는 오른쪽 판이라 글은 작고 고르게 (이름 15 · 본문 13 · 덧붙임 12), 상자 대신 여백과 가는 줄로 가름.
## 웹으로 치면 건물 하나를 받아 DOM 조각을 만드는 render 함수 모음. 상태는 scene · TerritoryLogic에 그대로 둠.

## 글 크기 (오른쪽 판만): 이름 하나 · 본문 · 덧붙임
const HEAD: int = 15
const BODY: int = 13
const NOTE: int = 13
## 창 안쪽 너비 · 얼굴 칸 (한 줄에 4개)
const WIDE: float = 292.0
const CARD_W: float = 66.0
const FACE: float = 40.0
const GAIN_NAME_W: float = 92.0

var scene: TerritoryScene
var _t: TerritoryLogic


func _init(p_scene: TerritoryScene) -> void:
	scene = p_scene
	_t = scene.terr


## 건물 창 전체. 첫눈에 「무슨 건물 · 잘 돌아가나 · 내가 할 일 하나」, 자세한 것은 접힌 「자세히」에.
## 차례: 머리 → 탭 → 문제 띠 → 만드는 것 → 사람 → 건물마다 다른 것 → 다음 레벨 → 자세히 → 맨 아래 고정 단추
func fill(b: Dictionary) -> void:
	var side: VBoxContainer = scene.side_box
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	var status: Array = _status(b, data)
	side.add_child(_head(_t.home_name(b), PixelArt.td_of(b), _level_text(b, data), status))
	if b.id == "storehouse" and b.days_left == 0:  # [건물] [창고] 탭 (C-188)
		side.add_child(_store_tabs("storage", "창고", "쌓인 자원 보기 · 버리기 (I)", func() -> void: TownWindows.open_storage(scene)))
	if b.id == "shop" and b.days_left == 0:  # [건물] [상점] 탭: 문 닫은 시간엔 흐림 (시간이 바뀔 때마다 창을 다시 그려서 22:00에 저절로)
		side.add_child(_store_tabs("shop", "상점", "사고팔기 · 상인의 의뢰", func() -> void: TownWindows.open_shop(scene), "" if _t.shop.is_open() else "상점 문이 닫혔습니다 (06:00~22:00)"))
	if b.id == "portal" and b.days_left == 0 and _t.gate_lit:  # [건물] [포탈] 탭: 낮 = 기다릴지 묻기 · 저녁 = 포탈 지도 · 못 나가면 까닭
		side.add_child(_store_tabs("portal", "포탈", "이은 마을을 골라 거기서 밤을 시작", func() -> void: PortalSide.show_portal_pick(scene)))
	var trouble: Control = _trouble(b, status)
	if trouble != null:
		side.add_child(trouble)
	if _t.is_pending_site(b):  # 예비 현장 (C-081): 모인 / 필요 · 순서 · 맨 위로
		WorkSide.blueprint_section(scene, b)
	var made: Control = _production(b)
	if made != null:
		side.add_child(made)
	elif data.purpose != "" and data.beds == 0:  # 만드는 것이 없는 건물은 하는 일 한 줄
		side.add_child(_wrap_text(data.purpose, BODY))
	if Foremen.can_supervise(data) or data.slot_kind() != "":  # 감독 칸은 동료가 없어도 늘 보임 (2026-12-13)
		side.add_child(_people(b, data))
	if scene.the_run != null and scene.the_run.beds.beds_in(b) > 0:  # 치료소 · 병원의 동료 침대
		side.add_child(_beds(b))
	if _t.is_home(b):  # 집도 일터처럼 사람이 단계 위 (C-204)
		side.add_child(_home_people(b))
	if b.id == "tax_office" and b.days_left == 0:  # 세율 (C-186)
		var tax: Control = scene.ledger_ui.tax_section()
		side.add_child(tax)
	if b.days_left == 0 and b.id == "carpenter":  # 공사 줄 (C-153)
		WorkSide.queue_section(scene)
	if b.days_left == 0 and Kitchen.is_kitchen(b):  # 식당 · 빵집 목표량 · 메뉴 (C-130)
		WorkSide.dish_section(scene, b)
	if b.days_left == 0 and _t.logistics.is_craft(b):  # 가공 주문 (C-077)
		WorkSide.craft_section(scene, b)
	WorkSide.building_extras(scene, b)
	if data.max_level > 1 and not _t.is_new_site(b):  # 아직 안 지은 것은 다음 레벨을 안 보임
		side.add_child(_stages(b, data))
	side.add_child(_details(b, data))
	_foot(b, data)
	_fix_width()


## 건물 창 글이 창을 넓히지 않게: 긴 글 줄은 창 너비 안에서 줄바꿈
func _fix_width() -> void:
	scene.side_box.custom_minimum_size.x = WIDE


## 「재료 · Lv 1 / 3」
func _level_text(b: Dictionary, data: BuildingData) -> String:
	var top: int = BuildingLevels.top_level(_t, b)
	var level: String = "Lv %d / %d" % [int(b.get("level", 1)), top] if data.max_level > 1 else ""
	return " · ".join(PackedStringArray([_chip_name(String(b.id)), level]).slice(0, 2 if level != "" else 1))


## 잘 안 돌아갈 때만 머리 바로 아래 분홍 띠: 까닭 한 줄 + 바로 고치는 단추 하나. 잘 돌아가면 null
func _trouble(b: Dictionary, status: Array) -> Control:
	var why: String = String(status[2]) if status.size() > 2 else ""
	var fix: Control = _fix_button(b)
	if why == "" and fix == null:
		return null
	var calm: bool = status[1] == CozyTheme.GRAPE or status[1] == CozyTheme.LEAF
	var box := PanelContainer.new()
	box.name = "BuildingTrouble"
	var tint: Color = CozyTheme.LILAC if calm else (CozyTheme.LEMON if status[1] == CozyTheme.WARN else CozyTheme.PINK)
	box.add_theme_stylebox_override("panel", CozyTheme.tile(tint, CozyTheme.edge(tint), 6.0))
	var row: HBoxContainer = DayKit.row(6)
	box.add_child(row)
	var words := _wrap_text(why if why != "" else String(FIX_WHY.get(_fix_kind(b), "")), BODY)
	words.add_theme_color_override("font_color", CozyTheme.INK)
	words.custom_minimum_size.x = 150
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	if fix != null:
		row.add_child(fix)
	return box


const FIX_WHY: Dictionary = {"hands": "일할 사람이 없어 멈췄어요", "crew": "사냥할 동료가 없어요"}


## 무엇을 하면 다시 돌아가나: 사람 앉히기 · 동료 정하기 · 재료 구하기 · 창고 · 건축소 · 금고 ("" = 여기서 고칠 것 없음)
func _fix_kind(b: Dictionary) -> String:
	if _t.waiting_carpenter(b) and not _t.is_pending_site(b):
		return "builder"
	if int(b.days_left) > 0 or b.get("upgrading", false):
		return ""
	var data: BuildingData = TerritoryLogic.building_data(b.id)
	if _t.wages.upkeep_short(b):
		return "gold"
	if data.beds > 0:
		return ""
	if data.slot_kind() != "" and _t.book.sent_to(int(b.uid)).is_empty():
		return "" if _filled(b) else "hands"
	if b.id == "hunting_lodge" and _t.lodge_crew(int(b.uid)).is_empty():
		return "crew"
	var stop: String = _t.logistics.stop_reason(b)
	return stop if stop in ["full", "input"] else ""


## 채울 수를 다 채워 쉬는 가공 건물인가 (쓰면 저절로 다시 시작)
func _filled(b: Dictionary) -> bool:
	return _t.logistics.is_keep(b) and _t.logistics.stop_reason(b) == "order"


func _fix_button(b: Dictionary) -> Control:
	var uid: int = int(b.uid)
	var words: String = ""
	var act: Callable
	match _fix_kind(b):
		"hands":
			words = "사람 앉히기"
			act = func() -> void: scene.picker.open(uid, "hands")
		"crew":
			words = "동료 보기"
			act = func() -> void: scene.open_people("hunter")
		"gold":
			words = "금고 보기"
			act = func() -> void: TownWindows.open_vault(scene)
		"full":
			if _t.buildings.any(func(x: Dictionary) -> bool: return x.id == "storehouse" and int(x.days_left) == 0):
				words = "창고 보기"
				act = func() -> void: TownWindows.open_storage(scene, "keep")
			else:
				words = "창고 짓기"
				act = func() -> void: scene.start_build("storehouse")
		"builder":
			var yards: Array = _t.buildings.filter(func(x: Dictionary) -> bool: return x.id == "carpenter" and int(x.days_left) == 0)
			if yards.is_empty():
				words = "건축소 짓기"
				act = func() -> void: scene.start_build("carpenter")
			else:
				words = "건축소 보기"
				var yard: int = int(yards[0].uid)
				act = func() -> void: scene.focus_building(yard)
		"input":
			return _raw_cells(b)
	if words == "":
		return null
	var go: Button = _small_button(words, "")
	go.name = "TroubleFix"
	go.disabled = scene.day_done
	go.add_theme_font_size_override("font_size", BODY)
	CozyTheme.style_button(go, CozyTheme.PAPER, 5.0)
	go.pressed.connect(act)
	return go


## 모자란 원료마다 「나무 0 / 2」 (누르면 얻는 곳)
func _raw_cells(b: Dictionary) -> Control:
	var col: VBoxContainer = DayKit.column(0)
	col.name = "ShortRow"
	var need: Dictionary = _t.rules.produce_input.get(b.id, {})
	for key: String in need:
		var have: int = maxi(_t.available(key), 0)
		if have < int(need[key]):
			col.add_child(MaterialLink.cell(_t, key, "%s %d / %d" % [Goods.title(key), have, int(need[key])], have, int(need[key]), BODY, CozyTheme.LEAF, CozyTheme.ROSE))
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return col


## 접는 묶음: 제목 줄을 누르면 펼침 · 접음 (기억). 안의 것은 접혀 있어도 만들어 둠
func _fold(title: String, key: String, open_first: bool, body: Control) -> VBoxContainer:
	var col: VBoxContainer = DayKit.column(4)
	var open: bool = scene.pref(key, open_first)
	var head := Button.new()
	head.name = "Fold_" + key
	head.text = ("▾ " if open else "▸ ") + title
	head.flat = true
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.focus_mode = Control.FOCUS_NONE
	head.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	head.tooltip_text = "누르면 펼치기 · 접기"
	head.add_theme_font_size_override("font_size", BODY)
	CozyTheme.ink_button(head)
	for state: String in ["normal", "hover", "pressed"]:
		var bare := StyleBoxEmpty.new()
		bare.content_margin_top = 2
		bare.content_margin_bottom = 2
		head.add_theme_stylebox_override(state, bare)
	body.visible = open
	head.pressed.connect(func() -> void:
		scene.set_pref(key, not scene.pref(key, open_first))
		scene.refresh())
	col.add_child(_rule())
	col.add_child(head)
	col.add_child(body)
	return col


## 묶음 사이 가는 줄 (네모 상자 대신)
func _rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = CozyTheme.LINE
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## 「자세히」: 용도 · 기능 줄 · 전체 효율 · 유지비 · 보관 상한
func _details(b: Dictionary, data: BuildingData) -> Control:
	var body: VBoxContainer = DayKit.column(3)
	body.name = "BuildingDetails"
	if data.purpose != "":
		body.add_child(_wrap_text(data.purpose))
	if data.beds == 0:  # 기능 줄 (buildings.csv tooltip). 집은 「사는 사람」이 대신
		var feats: VBoxContainer = DayKit.column(1)
		feats.name = "BuildingFeatures"
		for tip in WorkReport.tip_rows(_t, data, int(b.get("level", 1))):  # 지금 레벨 값 (C-254)
			if tip.size() == 1 and tip[0] == data.purpose:
				continue
			var line: HBoxContainer = DayKit.row(4)  # 「•」 칸 + 글 칸: 넘어간 줄이 윗줄 첫 글자와 나란히
			var dot := _text("•", NOTE, CozyTheme.INK2)
			dot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			line.add_child(dot)
			var words := _wrap_text("\n".join(tip))
			words.custom_minimum_size.x = 200
			words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(words)
			feats.add_child(line)
		body.add_child(feats)
	if int(b.days_left) == 0 and b.id != "canteen":
		var caps: String = WorkSide.storage_text(scene, b)
		if caps != "":
			body.add_child(_wrap_text(caps))
	if _t.is_home(b):
		for note: String in _home_notes(b):
			body.add_child(_wrap_text(note))
	var numbers: Control = _numbers(b, data)
	if numbers != null:
		body.add_child(numbers)
	return _fold("자세히", "building_more", false, body)


# ── 영주 집 (C-183): 다른 건물 창과 같은 모양 ─────────────────

## 머리 → 탭 → 지하실 → 승급까지 남은 것 (그림 확인표) → 열리는 것 (접힘) → 맨 아래 「승급 의식」
func fill_castle() -> void:
	var side: VBoxContainer = scene.side_box
	var board: bool = _t.quest_board.is_up()
	var reason: String = BuildingLevels.stage_up_block_reason(_t)
	var needs: Array[Dictionary] = BuildingLevels.stage_up_needs(_t)
	var left: int = needs.filter(func(n: Dictionary) -> bool: return not bool(n.ok)).size()
	var status: Array = ["마지막 단계", CozyTheme.LEAF]
	if not needs.is_empty():
		status = ["승급할 수 있어요", CozyTheme.GRAPE] if reason == "" else ["승급까지 %d가지 남음" % left, CozyTheme.INK2]
	side.add_child(_head("영주 집", PixelArt.td_building(HouseBuildFx.art(_t.stage, board)), "%d단계 영지" % _t.stage, status, true))
	_fix_width()
	if board:  # [영주 집] [의뢰 n] (C-336): 게시판이 붙기 전에는 탭 줄 자체가 없음
		side.add_child(_castle_tabs())
	var facts: HBoxContainer = DayKit.row(6)
	facts.add_child(DayKit.picture(PixelArt.icon("blood"), 16.0))
	facts.add_child(_text("피 상한 %d · 해 질 녘 식사 피 %d" % [_t.blood_cap(), _t.castle.meal_cost()], BODY, CozyTheme.INK2))
	side.add_child(facts)
	if _t.castle.intel > 0:
		side.add_child(_wrap_text("심문으로 얻은 정보 %d개: 다음 밤 지도에서 숨은 곳이 보여요." % _t.castle.intel))
	if _t.research.open:  # 지하실 (C-154): 감옥 · 연구대
		side.add_child(_cellar_box())
	side.add_child(_castle_stages(needs))
	if needs.is_empty():
		return
	var foot: HBoxContainer = scene.select_foot
	foot.visible = true
	var up := Button.new()
	up.name = "StageUpButton"
	up.text = "▲ 승급 의식"
	up.tooltip_text = (reason + "\n" if reason != "" else "") + BuildingLevels.stage_up_text(_t)
	up.disabled = reason != ""
	_main_look(up)
	up.pressed.connect(scene.do_stage_up)
	foot.add_child(up)


## 지하실 한 줄: 감옥 n/m · 지금 연구 + [내려가기]
func _cellar_box() -> Control:
	var castle: CastleLogic = _t.castle
	var row: HBoxContainer = DayKit.row(8)
	row.name = "CellarBox"
	row.add_child(DayKit.picture(PixelArt.texture("cellar", "stairs"), 32.0))
	var col: VBoxContainer = DayKit.column(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_text("지하실", BODY, CozyTheme.INK))
	var now: String = "%s · %d시간 남음" % [ResearchLogic.data(_t.research.current).display_name, _t.research.hours_left()] if _t.research.current != "" else "연구 쉬는 중"
	var about := _text("감옥 %d/%d · %s" % [castle.prisoners.size(), castle.prison_cells(), now], NOTE, CozyTheme.INK2)
	about.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	about.tooltip_text = about.text
	about.mouse_filter = Control.MOUSE_FILTER_STOP
	col.add_child(about)
	row.add_child(col)
	var go := _small_button("내려가기", "영주 집 아래 — 지하 감옥 · 연구대")
	go.name = "CellarButton"
	go.add_theme_font_size_override("font_size", BODY)
	CozyTheme.style_button(go, CozyTheme.PEACH, 5.0)
	go.pressed.connect(func() -> void: scene.enter_cellar())
	row.add_child(go)
	return row


const NEED_ICONS: Dictionary = {"residents": "servants", "strong": "special", "gate": "orders"}


## 승급까지 남은 것: 조건 하나 = 한 줄 (그림 · 이름 · 막대 · 가진 수 / 드는 수 또는 ✓)
func _castle_stages(needs: Array[Dictionary]) -> Control:
	var col: VBoxContainer = DayKit.column(5)
	col.name = "StageBox"
	col.add_child(_rule())
	if needs.is_empty():
		col.add_child(_text("더 오를 단계가 없어요.", BODY, CozyTheme.INK2))
		return col
	col.add_child(_text("%d단계로 오르려면" % (_t.stage + 1), BODY, CozyTheme.INK))
	var list: VBoxContainer = DayKit.column(3)
	list.name = "UpgradeCost"
	for n: Dictionary in needs:
		list.add_child(_need_row(n))
	col.add_child(list)
	var opens: Array[Array] = BuildingLevels.stage_opens(_t)
	if opens.is_empty():
		col.add_child(_text("오르면 피 상한 +100", NOTE, CozyTheme.INK2))
	else:
		col.add_child(_fold("%d단계에 열리는 것" % (_t.stage + 1), "stage_opens", false, _stage_opens_box(opens)))
	return col


func _need_row(n: Dictionary) -> Control:
	var key: String = String(n.key)
	var ok: bool = bool(n.ok)
	var row: HBoxContainer = DayKit.row(6)
	row.name = "StageNeed_" + key
	row.add_child(DayKit.picture(PixelArt.icon(String(NEED_ICONS[key])) if NEED_ICONS.has(key) else DayKit.goods(key), 20.0))
	var name_label := _text(String(n.name), BODY, CozyTheme.INK)
	name_label.custom_minimum_size.x = 66
	row.add_child(name_label)
	row.add_child(DayKit.bar(mini(int(n.have), int(n.want)), float(n.want), CozyTheme.LEAF if ok else CozyTheme.HONEY, 8.0))
	var count: Control = MaterialLink.cell(_t, key, "✓ %d" % n.want if ok else "%d / %d" % [n.have, n.want], int(n.have), int(n.want), BODY, CozyTheme.LEAF, CozyTheme.ROSE)
	count.custom_minimum_size.x = 62
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if count is Label:
		(count as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	else:
		var hold := HBoxContainer.new()  # 밑줄 글은 오른쪽 맞춤이 없어 칸으로 밀어 줌
		hold.alignment = BoxContainer.ALIGNMENT_END
		hold.custom_minimum_size.x = 62
		count.custom_minimum_size.x = 0
		hold.add_child(count)
		count = hold
	row.add_child(count)
	return row


## 「2단계에 열리는 것」 (C-200): 왼쪽 이름 · 오른쪽 내용
func _stage_opens_box(opens: Array[Array]) -> Control:
	var inner: VBoxContainer = DayKit.column(3)
	inner.name = "StageOpens"
	for line: Array in opens:
		var row: HBoxContainer = DayKit.row(8)
		var key := _text(String(line[0]), NOTE, CozyTheme.INK3)
		key.custom_minimum_size = Vector2(54, 0)
		key.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(key)
		var what := _wrap_text(String(line[1]))
		what.custom_minimum_size.x = 180
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(what)
		inner.add_child(row)
	return inner


# ── 머리 ───────────────────────────────────────────

## [건물 그림] 이름 / ● 상태 / 분류 · 레벨 … ✕. 이 창에서 큰 것은 그림과 이름뿐
func _head(title: String, art: Texture2D, about: String, status: Array, tall: bool = false) -> Control:
	var view := BuildingBanner.new()
	view.name = "BuildingHead"
	view.setup(art, tall)
	var plank := PanelContainer.new()
	plank.name = "BuildingTop"
	plank.position = Vector2(8, 8)
	var wood: StyleBoxTexture = CozyTheme.tile(BuildingBanner.PLANK, BuildingBanner.PLANK_EDGE, 4.0)
	wood.content_margin_left = 10.0
	wood.content_margin_right = 10.0
	plank.add_theme_stylebox_override("panel", wood)
	var col: VBoxContainer = DayKit.column(-2)
	var name_label := _text(title, DayKit.HEAD, BuildingBanner.SIGN_INK)
	name_label.name = "BuildingName"
	col.add_child(name_label)
	col.add_child(_text(about, NOTE, BuildingBanner.SIGN_INK2))
	plank.add_child(col)
	view.add_child(plank)
	var pill := PanelContainer.new()
	pill.name = "BuildingState"
	var back: StyleBoxTexture = CozyTheme.tile(CozyTheme.PAPER, status[1], 3.0)
	back.content_margin_left = 7.0
	back.content_margin_right = 7.0
	pill.add_theme_stylebox_override("panel", back)
	var state := _text("● " + String(status[0]), NOTE, status[1])
	state.name = "BuildingStatus"
	pill.add_child(state)
	pill.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 8)
	pill.grow_vertical = Control.GROW_DIRECTION_BEGIN
	view.add_child(pill)
	var close := Button.new()  # ✕ (선택 창 위 ✕ 줄 대신, C-181)
	close.name = "BuildingClose"
	close.text = "✕"
	close.tooltip_text = "닫기 (Esc · 빈 땅 클릭)"
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size = Vector2(28, 28)
	close.add_theme_font_size_override("font_size", BODY)
	CozyTheme.style_button(close, CozyTheme.PAPER2, 3.0)
	close.pressed.connect(scene.close_selection)
	close.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 8)
	close.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	view.add_child(close)
	scene.select_close.visible = false
	return view


## 건물 창 설명 글 한 덩어리 (줄바꿈 · 낱말 단위 넘김)
func _wrap_text(text: String, size: int = NOTE) -> Label:
	var label := _text(text, size, CozyTheme.INK2)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(220, 0)
	return label


## 만드는 것: [나무] 2 → [판자] 1 … 오늘 +18 / 막대 / 하루 약 n개 (만드는 건물 · 다 지은 뒤만)
func _production(b: Dictionary) -> Control:
	var lg: Logistics = _t.logistics
	var res: String = lg.produce_res(b)
	if res == "" or b.days_left > 0:
		return null
	var col: VBoxContainer = DayKit.column(3)
	col.name = "ProductionBox"
	var row: HBoxContainer = DayKit.row(4)
	col.add_child(row)
	var need: Dictionary = _t.rules.produce_input.get(b.id, {})
	for key: String in need:
		var raw: HBoxContainer = _amount(key, int(need[key]), lg.stock(key) < int(need[key]), need.size() > 1)
		row.add_child(raw)
	if not need.is_empty():
		row.add_child(_text("→", HEAD, CozyTheme.INK3))
	row.add_child(_amount(res, 1, false))
	var push := Control.new()
	push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(push)
	var today := _text("오늘 +%d" % _t.got_today(b, res), BODY, CozyTheme.LEAF)
	today.name = "ProductionToday"
	row.add_child(today)
	var bar: ProgressBar = DayKit.bar(work_progress(b), 1.0, CozyTheme.LEAF, 8.0)
	bar.name = "ProductionBar"
	col.add_child(bar)
	var per_day: float = float(_t.daily_yield(b, true, true).get(res, 0.0))  # 실제 생산처럼 도구 · 솜씨 ★까지
	var foot: HBoxContainer = DayKit.row(8)
	col.add_child(foot)
	foot.add_child(_text("하루 약 %d개" % roundi(per_day) if per_day > 0.0 else ("동료가 일하면 시작" if b.id == "hunting_lodge" else "일꾼을 앉히면 시작"), NOTE, CozyTheme.INK2))
	var tool_more: int = roundi(per_day) - roundi(float(_t.daily_yield(b, false, true).get(res, 0.0)))  # 도구 몫 (C-341)
	if tool_more > 0:
		var tool_line := _text("도구 덕에 +%d" % tool_more, NOTE, CozyTheme.LEAF)
		tool_line.name = "ToolMore"
		foot.add_child(tool_line)
	if _t.study_bonus(String(b.id)) > 0.0:
		var study_line := _text("연구 덕에 +%d%%" % roundi(_t.study_bonus(String(b.id)) * 100.0), NOTE, CozyTheme.LEAF)
		study_line.name = "StudyMore"
		foot.add_child(study_line)
	return col


## [그림] 판자 1 (모자라면 붉게). 누르는 것은 아님
## tight = 원료가 둘 이상이면 이름은 툴팁으로
func _amount(key: String, count: int, short: bool, tight: bool = false) -> HBoxContainer:
	var cell: HBoxContainer = DayKit.row(4)
	cell.tooltip_text = "%s %d" % [Goods.title(key), count]
	cell.add_child(DayKit.picture(DayKit.goods(key), 24.0))
	cell.add_child(_text(str(count) if tight else "%s %d" % [Goods.title(key), count], BODY, CozyTheme.ROSE if short else CozyTheme.INK))
	return cell


# ── 일하는 사람 ───────────────────────────────────────

## 「일하는 사람  나무꾼 2 / 2 [−][+]」 + 얼굴 한 줄 (일꾼 · 빈 칸 · 다음 레벨) + 관리인 한 줄
func _people(b: Dictionary, data: BuildingData) -> Control:
	var book: ResidentBook = _t.book
	var kind: String = data.slot_kind()
	var hands: Array[Dictionary] = book.sent_to(b.uid) if kind != "" else ([] as Array[Dictionary])
	var limit: int = book.seats_of(b, kind) if kind != "" else 0
	if b.uid == scene.flash_uid and hands.size() >= limit:
		scene.flash_uid = 0
	var col: VBoxContainer = DayKit.column(5)
	col.name = "WorkBox"
	if kind != "":
		var bare: bool = kind in ResidentBook.OWNER_JOBS and b.days_left == 0 and not _t.has_owner(b)  # 비면 빨강 (멈춤)
		var head: HBoxContainer = _people_head("일하는 사람", "%s %d / %d" % [data.worker if data.worker != "" else ResidentBook.JOB_TEXT[kind], hands.size(), limit], "WorkCount", CozyTheme.ROSE if bare else CozyTheme.INK2)
		var minus := _step_button("−", "마지막에 보낸 사람을 칸에서 빼 노는 영지민으로")
		minus.name = "HandsMinus"
		minus.disabled = scene.day_done or hands.is_empty()
		minus.pressed.connect(func() -> void:
			var out: Dictionary = book.unseat_last(b.uid)
			if not out.is_empty():
				scene.prompt.text = "%s: %s에서 뺐어요 (%s)." % [out.name, data.display_name, book.job_text(out)]
			scene.refresh())
		head.add_child(minus)
		var plus := _step_button("+", "옆에 영지민 목록을 열어 %s 일로 앉힐 사람을 고름" % ResidentBook.JOB_TEXT[kind])
		plus.name = "HandsPlus"
		plus.disabled = scene.day_done or hands.size() >= limit
		plus.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "hands"))
		head.add_child(plus)
		col.add_child(head)
	if _t.lodge_seats(b) > 0:  # 사냥막은 동료만 (C-195): 누가 일하나는 동료 창의 낮 일에서
		var crew: Array[Dictionary] = _t.lodge_crew(int(b.uid))
		col.add_child(_people_head("일하는 동료", "%d / %d" % [crew.size(), _t.lodge_seats(b)], "LodgeCrew", CozyTheme.ROSE if crew.is_empty() else CozyTheme.INK2))
		var mates: HFlowContainer = _card_row("LodgeCards")
		for i in _t.lodge_seats(b):
			mates.add_child(_crew_card(crew[i] if i < crew.size() else {}))
		col.add_child(mates)
	var cards: HFlowContainer = _card_row("WorkCards")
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
		col.add_child(_text("공사 중 — 완공되면 바로 일하러 갑니다", NOTE, CozyTheme.INK2))
	for slot in flashing:  # 노랗게 맥박 (창을 다시 그리면 버튼과 같이 사라짐)
		var tw: Tween = slot.create_tween().set_loops()
		tw.tween_property(slot, "modulate", Color(1.0, 0.8, 0.35), 0.35)
		tw.tween_property(slot, "modulate", Color.WHITE, 0.35)
	if Foremen.can_supervise(data):  # 관리인은 일꾼과 따로, 아래 줄에 (C-306)
		col.add_child(_supervise_part(b))
	return col


## 사냥막의 동료 한 칸 (누르면 동료 창: 낮 할 일은 거기서 정함). 빈 칸은 「+」
func _crew_card(h: Dictionary) -> Control:
	var col: VBoxContainer = _card("CrewCard")
	var id: String = String(h.get("id", ""))
	var slot := _face_button("Crew_" + (id if id != "" else "Empty"), CozyTheme.LEAF if id != "" else CozyTheme.HONEY)
	if id == "":
		slot.text = "+"
	else:
		slot.icon = _companion_face(id)
		slot.expand_icon = true
		slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.tooltip_text = "누르면 동료 창 · 낮 할 일을 「사냥막 일」로 정하면 여기서 일함"
	slot.pressed.connect(func() -> void: scene.open_people("hunter", id))
	col.add_child(_center(slot))
	col.add_child(_card_text(String(h.get("name", "비었음")), CozyTheme.INK if id != "" else CozyTheme.INK2))
	if id != "":
		col.add_child(_card_text("★".repeat(int(h.star)), CozyTheme.WARN))
	return col


## 묶음 제목 줄: 이름 … 오른쪽 수 (뒤에 − + 를 붙임)
func _people_head(title: String, count: String, count_name: String, color: Color = CozyTheme.INK2) -> HBoxContainer:
	var head: HBoxContainer = DayKit.row(4)
	head.add_child(_text(title, BODY, CozyTheme.INK))
	var number := _text(count, BODY, color, HORIZONTAL_ALIGNMENT_RIGHT)
	number.name = count_name
	number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(number)
	return head


func _card_row(node_name: String) -> HFlowContainer:
	var cards := HFlowContainer.new()
	cards.name = node_name
	cards.add_theme_constant_override("h_separation", 8)
	cards.add_theme_constant_override("v_separation", 6)
	return cards


## 관리인 한 줄 (C-306): 얼굴 칸 · 이름과 보너스 (빈 칸이면 무엇을 하는 자리인지 한 줄)
func _supervise_part(b: Dictionary) -> Control:
	var part: VBoxContainer = DayKit.column(4)
	part.name = "SupervisePart"
	part.add_child(_rule())
	part.add_child(_supervise_card(b))
	return part


## 얼굴 칸을 누르면 옆에 동료 목록. 오른쪽에 이름 · 보너스 · 해제 (관리인은 피로가 없음)
func _supervise_card(b: Dictionary) -> Control:
	var row: HBoxContainer = DayKit.row(8)
	row.name = "SuperviseSlot"
	var slot := _face_button("SupervisePlus", CozyTheme.HONEY)
	slot.disabled = scene.day_done
	slot.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "supervise"))
	row.add_child(slot)
	if String(b.assigned) == "":
		slot.text = "+"
		slot.add_theme_color_override("font_color", CozyTheme.WARN)
		slot.tooltip_text = "빈 감독 칸 (관리인 1명) — 누르면 옆에 관리인 목록 (관리인 ★이 높을수록, 맞는 건물일수록 효율이 오름)"
		var about: VBoxContainer = DayKit.column(0)
		about.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		about.add_child(_text("관리인 자리", BODY, CozyTheme.INK))
		about.add_child(_text("비어도 됨 · 동료를 앉히면 더 빨라져요", NOTE, CozyTheme.INK2))
		row.add_child(about)
		return row
	var unit_id: String = String(b.assigned)
	var info: Dictionary = _t.companions.get(unit_id, {})
	var fit: bool = Foremen.sup_fits(_t, unit_id, String(b.id))
	slot.icon = PixelArt.overseer_face(unit_id, info)
	slot.expand_icon = true
	slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.tooltip_text = "%s%s\n누르면 다른 관리인으로 바꾸기" % [("맞는 건물 " if fit else "") + _sup_pct(info, fit),
		" · " + String(scene.SUPERVISE_SPECIAL.get(unit_id, "")) if fit and scene.SUPERVISE_SPECIAL.has(unit_id) else ""]
	var who: VBoxContainer = DayKit.column(0)
	who.name = "SuperviseWho"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(_text("관리인 " + Foremen.companion_name(_t, unit_id), BODY, CozyTheme.INK))
	who.add_child(_text(("◎ 맞는 건물 " if fit else "효율 ") + _sup_pct(info, fit), NOTE, CozyTheme.WARN))
	row.add_child(who)
	var out := _small_button("해제", "감독 해제")
	out.name = "SuperviseOut"
	out.add_theme_font_size_override("font_size", NOTE)
	out.disabled = scene.day_done
	out.pressed.connect(func() -> void:
		Foremen.unassign(_t, unit_id)
		scene.refresh())
	row.add_child(out)
	return row


## 일꾼 얼굴: 왼쪽 클릭 다른 사람으로 바꾸기 (옆 목록, C-282) · 오른쪽 클릭 빼기 (C-116). 이름 · 하는 일 · 피로 막대
func _hand_card(b: Dictionary, p: Dictionary, ranked: bool = false) -> Control:
	var book: ResidentBook = _t.book
	var col: VBoxContainer = _card("HandCard_%d" % int(p.id))
	var slot := _face_button("Hand_%d" % int(p.id), CozyTheme.LEAF)
	slot.icon = PixelArt.servant(p.id, String(p.get("gender", "")))
	slot.expand_icon = true
	slot.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	slot.tooltip_text = "%s · %s · %s · 효율 %d%%\n왼쪽 클릭: 다른 사람으로 바꾸기 · 오른쪽 클릭: 이 건물에서 빼기" % [p.name, book.years_text(p), book.job_text(p), roundi(book.efficiency(p) * 100)]
	if _t.secret.is_shut(p):  # 겁에 질림: 얼굴 위 작은 그림 + 까닭
		slot.tooltip_text += "\n" + SecretLogic.SCARED_WHY
		slot.add_child(scared_icon())
	elif book.is_hurt(p):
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
	col.add_child(_fatigue_bar(int(p.fatigue)))
	col.add_child(_card_text(String(p.name), CozyTheme.INK))
	if ranked:
		col.add_child(_rank_line(p))
	var doing: Array = _doing(b, p)
	col.add_child(_card_text(String(doing[0]), doing[1]))
	return col


## 카드 아래 한 줄 (길면 … · 전체는 툴팁)
func _card_text(text: String, color: Color) -> Label:
	var line := _text(text, NOTE, color, HORIZONTAL_ALIGNMENT_CENTER)
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.custom_minimum_size.x = CARD_W
	line.tooltip_text = text
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	return line


## 하는 일 한 마디: 「일하는 중」 · 「오는 중」 · 일을 못 하면 그 까닭 (WorkReport.hand_state)
func _doing(b: Dictionary, p: Dictionary) -> Array:
	var state: String = WorkReport.hand_state(_t, b, p)
	var text: String = String(WorkReport.HAND_TEXT[state])
	if state == "work":
		return [text, CozyTheme.LEAF]
	if state in ["scared", "strike", "hurt", "sick", "down", "worn", "late", "anemia"]:
		return [text, CozyTheme.ROSE]
	if state in ["full", "input", "held", "upkeep"]:
		return [text, CozyTheme.WARN]
	return [text, CozyTheme.GRAPE if state == "rest" else CozyTheme.INK2]


## 빈 일꾼 칸 「+」 (누르면 옆에 영지민 목록)
func _empty_card(b: Dictionary, data: BuildingData) -> Control:
	var col: VBoxContainer = _card("EmptyCard")
	var slot := _face_button("OwnerSlot" if data.slots_owner > 0 else "SeatSlot", CozyTheme.HONEY)
	slot.text = "+"
	slot.disabled = scene.day_done
	slot.tooltip_text = "빈 일하는 칸 (영지민) — 누르면 옆에 영지민 목록 (능률순 · 고르면 앉음)"
	slot.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "hands"))
	col.add_child(_center(slot))
	col.add_child(_card_text("앉히기", CozyTheme.INK2))
	col.set_meta("button", slot)
	return col


## 다음 레벨에 생기는 칸: 자물쇠 · n레벨 (흐리게)
func _locked_card(level: int) -> Control:
	var col: VBoxContainer = _card("LockedCard")
	col.modulate = Color(1, 1, 1, 0.5)
	var hold: PanelContainer = DayKit.slot(TerritoryHud.icon("lock"), FACE, CozyTheme.PAPER2)
	hold.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	(hold.get_child(0) as TextureRect).modulate = CozyTheme.INK2
	(hold.get_child(0) as TextureRect).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	col.add_child(hold)
	col.add_child(_card_text("%d레벨" % level, CozyTheme.INK2))
	col.tooltip_text = "%d레벨이 되면 칸이 늘어요" % level
	return col


# ── 사는 사람 (집, C-204) ─────────────────────────────

## 집 창 (residents.md 8장): 일터 창과 같은 모양 — 「사는 사람 n / m [−][+]」 + 얼굴 한 줄 (영지민 · 빈자리 · 다음 단계)
func _home_people(b: Dictionary) -> Control:
	var book: ResidentBook = _t.book
	var living: Array[Dictionary] = book.residents_of(b.uid)
	var beds: int = _t.home_beds(b)
	var col: VBoxContainer = DayKit.column(5)
	col.name = "HomeBox"
	var head: HBoxContainer = _people_head("사는 사람", "%d / %d" % [living.size(), beds], "HomeCount")
	var minus := _step_button("−", "마지막 영지민을 내보냄 (한 사람을 고르려면 얼굴 오른쪽 클릭). " + _out_tip())
	minus.name = "HomeMinus"
	minus.disabled = scene.day_done or living.is_empty()
	minus.pressed.connect(func() -> void: scene.move_out(living[-1], b))
	head.add_child(minus)
	var plus := _step_button("+", "옆에 영지민 목록을 열어 이 집에 들일 사람을 고름")
	plus.name = "HomePlus"
	plus.disabled = scene.day_done or living.size() >= beds
	plus.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "home"))
	head.add_child(plus)
	col.add_child(head)
	var cards: HFlowContainer = _card_row("HomeCards")
	var ranked: bool = living.any(func(q: Dictionary) -> bool: return book.rank_label(q) != "")
	for p in living:
		cards.add_child(_resident_card(b, p, ranked))
	for i in maxi(beds - living.size(), 0):
		cards.add_child(_empty_bed_card(b))
	var level: int = int(b.get("level", 1))
	if level < BuildingLevels.top_level(_t, b):
		for i in maxi(int(_t.home_tier(b, level + 1).beds) - beds, 0):
			cards.add_child(_locked_card(level + 1))
	col.add_child(cards)
	if living.is_empty():
		col.add_child(_wrap_text("빈 집입니다. 노숙하는 사람이 생기면 알아서 들어옵니다."))
	elif _t.life != null:  # ♥인 둘이 같이 살면 쌍마다 한 줄, 아니면 줄 없음 (C-256)
		for pair: Array in _t.life.bond_pairs():
			var x: Dictionary = book.by_id(int(pair[0]))
			var y: Dictionary = book.by_id(int(pair[1]))
			if int(x.home) == int(b.uid) and int(y.home) == int(b.uid):
				var glad: bool = book.couple_home(b) and _t.life.bond_of(int(x.id)).kind != "crush"
				col.add_child(_wrap_text("♥ %s %s%s" % [BattleTypes.josa(String(x.name), "과", "와"), y.name, " · 기분 %+d" % _t.rules.home_couple_mood if glad else ""]))
	return col


## 집의 「자세히」 줄: 잠 회복 · 자리 · 싫어하는 사람 · 유지비
func _home_notes(b: Dictionary) -> PackedStringArray:
	var notes: PackedStringArray = ["잠 회복 −%d/시간 · 자리: %s" % [_t.home_sleep(b), _t.book.place_text(b.uid)]]
	if _t.book.poor_home(b):  # 움막 · 판자집 (C-257): 석조 주택이 되면 없음
		notes.append("★3~5는 싫어함 (기분 %d). 혼자가 편한 사람은 괜찮음" % _t.rules.home_paid_poor_mood)
	if _t.wages.upkeep_of(b) > 0:
		notes.append("유지비 금화 %d/일%s" % [_t.wages.upkeep_of(b), (" — 오늘은 못 내서 집 기분 보너스 없음" if int(_t.home_tier(b).get("mood", 0)) > 0 else " — 오늘은 유지비를 못 냄") if _t.wages.upkeep_short(b) else ""])
	return notes


## 이름 아래 「★3」 한 줄 (C-258). 안 붙는 사람은 빈 줄 (카드 높이를 맞춤)
func _rank_line(p: Dictionary) -> Label:
	var rank: String = _t.book.rank_label(p)
	var line := _text(rank if rank != "" else " ", NOTE, CozyTheme.WARN, HORIZONTAL_ALIGNMENT_CENTER)
	line.name = "CardRank_%d" % int(p.id)
	if rank != "":
		line.tooltip_text = _t.book.rank_tip(p)
		line.mouse_filter = Control.MOUSE_FILTER_STOP
	return line


## 사는 영지민 얼굴: 왼쪽 클릭 다른 사람으로 바꾸기 (옆 목록, C-287) · 오른쪽 클릭 내보내기. 이름 · 기분 · 피로 막대
func _resident_card(b: Dictionary, p: Dictionary, ranked: bool = false) -> Control:
	var gender: String = ResidentBook.GENDER_TEXT.get(p.get("gender", ""), "?")
	var col: VBoxContainer = _card("HomeCard_%d" % int(p.id))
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
	col.add_child(_fatigue_bar(int(p.fatigue)))
	col.add_child(_card_text(String(p.name), CozyTheme.INK))
	if ranked:
		col.add_child(_rank_line(p))
	col.add_child(_card_text("기분 %d" % _t.book.mood(p), CozyTheme.INK2))
	return col


## 「동료 침대 n / m」 + 얼굴 한 줄 (누운 동료 · 빈 침대 「+」 · 다음 레벨). 「+」를 누르면 아래에 다친 동료 목록
func _beds(b: Dictionary) -> Control:
	var run: RunState = scene.the_run
	var beds: CompanionBeds = run.beds
	var uid: int = int(b.uid)
	var level: int = int(b.get("level", 1))
	var who: Array[String] = beds.sleepers(uid)
	var count: int = beds.beds_in(b)
	var col: VBoxContainer = DayKit.column(5)
	col.name = "BedBox"
	col.add_child(_rule())
	col.add_child(_people_head("동료 침대", "%d / %d · 1시간에 HP +%d%%" % [who.size(), count, roundi(beds.heal_of(level))], "BedCount"))
	var cards: HFlowContainer = _card_row("BedCards")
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


## 침대에 누운 동료: 얼굴 (누르면 일어남) · 초록 HP 막대 · 이름 · 「62% · 8시간」
func _patient_card(id: String) -> Control:
	var beds: CompanionBeds = scene.the_run.beds
	var col: VBoxContainer = _card("BedCard_" + id)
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
	var bar: ProgressBar = DayKit.bar(beds.ratio(id), 100.0, Color("7cbf6b"), 8.0)
	bar.name = "BedHp"
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.tooltip_text = "1시간에 HP +%s%%" % String.num(beds.rate(id), 1).trim_suffix(".0")
	col.add_child(bar)
	col.add_child(_card_text(String(scene.the_run.hunter(id).name), CozyTheme.INK))
	col.add_child(_card_text("%d%%" % beds.pct(id), CozyTheme.INK))
	col.add_child(_card_text("%d시간 뒤" % beds.hours_left(id), CozyTheme.INK2))
	return col


## 빈 침대 「+」
func _clinic_bed_card(uid: int) -> Control:
	var col: VBoxContainer = _card("ClinicBed")
	var slot := _face_button("ClinicBedSlot", CozyTheme.HONEY)
	slot.text = "+"
	slot.disabled = scene.day_done
	slot.tooltip_text = "빈 침대 — 누르면 아래에 다친 동료 목록"
	slot.pressed.connect(func() -> void:
		scene.bed_pick_uid = 0 if scene.bed_pick_uid == uid else uid
		scene.refresh())
	col.add_child(_center(slot))
	col.add_child(_card_text("눕히기", CozyTheme.INK2))
	return col


## 빈자리 「+」 (누르면 옆에 영지민 목록)
func _empty_bed_card(b: Dictionary) -> Control:
	var col: VBoxContainer = _card("EmptyBed")
	var slot := _face_button("BedSlot", CozyTheme.HONEY)
	slot.text = "+"
	slot.disabled = scene.day_done
	slot.tooltip_text = "빈자리 — 누르면 옆에 영지민 목록 (고르면 이 집으로)"
	slot.pressed.connect(func() -> void: scene.picker.open(int(b.uid), "home"))
	col.add_child(_center(slot))
	col.add_child(_card_text("들이기", CozyTheme.INK2))
	return col


# ── 다음 레벨 ─────────────────────────────────────────

## 「▾ 2레벨이 되면 · 중형 창고」 (접기 · 기억) → 바뀌는 줄 → 드는 재료 · 공사 시간 · 조건. 최고 레벨이면 지금 값
func _stages(b: Dictionary, data: BuildingData) -> Control:
	var level: int = int(b.get("level", 1))
	var cost: Dictionary = BuildingLevels.upgrade_cost(_t, b)
	var body: VBoxContainer = DayKit.column(6)
	if cost.is_empty():
		body.add_child(_text("최고 레벨이에요.", NOTE, CozyTheme.INK2))
		var now_grid := GridContainer.new()  # 지금 값 두 칸 (이름 │ 값)
		now_grid.name = "LevelNow"
		now_grid.columns = 2
		now_grid.add_theme_constant_override("h_separation", 8)
		for row: Dictionary in BuildingLevels.level_rows(_t, b, level):
			var nm := _text(String(row.name), BODY, CozyTheme.INK2)
			nm.custom_minimum_size = Vector2(GAIN_NAME_W, 0)
			now_grid.add_child(nm)
			now_grid.add_child(_text(String(row.value), BODY, CozyTheme.INK))
		if now_grid.get_child_count() > 0:
			body.add_child(now_grid)
		var top_box: VBoxContainer = _fold("지금 %d레벨" % level, "building_now", true, body)
		top_box.name = "StageBox"
		return top_box
	body.name = "UpgradeCost"
	body.add_child(_upgrade_gains(b, data, level))
	var needs: VBoxContainer = DayKit.column(3)
	needs.name = "UpgradeNeeds"
	body.add_child(needs)
	var mins: int = roundi(_t.upgrade_minutes(b))  # 공사 시간 (게임 분, 건설 카드와 같은 말)
	var span: String = ("%d시간 %d분" % [mins / 60, mins % 60] if mins % 60 != 0 else "%d시간" % (mins / 60)) if mins >= 60 else "%d분" % mins
	var title: HBoxContainer = _people_head("드는 것", "공사 " + span, "UpgradeTime")
	var time: Label = title.get_child(1)
	time.add_theme_font_size_override("font_size", NOTE)
	time.tooltip_text = "건축 ★1 한 명이 지을 때"
	time.mouse_filter = Control.MOUSE_FILTER_STOP
	needs.add_child(title)
	var items := HFlowContainer.new()
	items.add_theme_constant_override("h_separation", 12)
	items.add_theme_constant_override("v_separation", 2)
	var short: int = 0
	for key: String in cost:
		var have: int = _t.available(key)
		var need: int = int(cost[key])
		short += 1 if have < need else 0
		items.add_child(cost_cell(scene, key, have, need))
	needs.add_child(items)
	var reqs: Array[Dictionary] = BuildingLevels.upgrade_conditions(_t, b)  # 조건 줄 (C-184): 맞으면 청록 ✓, 안 맞으면 빨강 ✗
	var reqs_ok: bool = true
	for req: Dictionary in reqs:
		reqs_ok = reqs_ok and bool(req.ok)
		var req_line := _wrap_text(("✓ " if req.ok else "✗ ") + String(req.text))
		req_line.add_theme_color_override("font_color", CozyTheme.LEAF if req.ok else CozyTheme.ROSE)
		req_line.name = "UpgradeReq"
		needs.add_child(req_line)
	var reason: String = BuildingLevels.upgrade_block_reason(_t, b.uid)
	if reason != "" and short == 0 and reqs_ok:  # 재료 · 조건 말고 막힌 이유 (짓는 중 · 올리는 중)
		var why := _wrap_text(reason)
		why.add_theme_color_override("font_color", CozyTheme.WARN)
		needs.add_child(why)
	var box: VBoxContainer = _fold("%d레벨로 올리면 · %s" % [level + 1, _t.home_name(b, level + 1)], "building_next", true, body)
	box.name = "StageBox"
	return box


## 드는 재료 한 칸: [그림] 나무 12 (있음) · 나무 4 / 12 (모자람, 누르면 얻는 곳)
static func cost_cell(at: TerritoryScene, key: String, have: int, need: int) -> Control:
	var cell: HBoxContainer = DayKit.row(4)
	cell.add_child(DayKit.picture(DayKit.goods(key), 20.0))
	var title: String = Goods.title(key) if Goods.NAMES.has(key) else at.item_name(key)
	var words: Control = MaterialLink.cell(at.terr, key, "%s %d" % [title, need] if have >= need else "%s %d / %d" % [title, have, need], have, need, BODY, CozyTheme.INK, CozyTheme.ROSE)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cell.add_child(words)
	return cell


## 바뀌는 줄 (이름 │ 지금 │ → │ 다음, 유지비는 맨 아래 주황) + 밤 보너스 (C-255)
func _upgrade_gains(b: Dictionary, data: BuildingData, level: int) -> Control:
	var box: VBoxContainer = DayKit.column(3)
	box.name = "UpgradeGainsBox"
	var grid := GridContainer.new()
	grid.name = "UpgradeGains"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 1)
	for row: Dictionary in BuildingLevels.level_changes(_t, b, level, level + 1):
		var nm := _text(String(row.name), BODY, CozyTheme.INK2)
		nm.custom_minimum_size = Vector2(GAIN_NAME_W, 0)
		grid.add_child(nm)
		grid.add_child(_fit_text(String(row.now), 76.0, CozyTheme.INK2, HORIZONTAL_ALIGNMENT_RIGHT))
		grid.add_child(_text("→", BODY, CozyTheme.INK3))
		grid.add_child(_fit_text(String(row.next), 96.0, CozyTheme.WARN if bool(row.upkeep) else CozyTheme.LEAF))
	if grid.get_child_count() > 0:
		box.add_child(grid)
	if data.night_bonuses.size() >= level and TerritoryLogic.BONUS_TEXT.has(data.night_bonuses[level - 1]):
		var bonus: HBoxContainer = DayKit.row(6)  # 밤 보너스: 이름 │ 글 (화살표 없이, 길면 글 칸 안에서 줄바꿈)
		var nm := _text("밤 보너스", BODY, CozyTheme.INK2)
		nm.custom_minimum_size = Vector2(GAIN_NAME_W, 0)
		nm.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		bonus.add_child(nm)
		var text := _wrap_text(String(TerritoryLogic.BONUS_TEXT.get(data.night_bonuses[level - 1], "")), BODY)
		text.add_theme_color_override("font_color", CozyTheme.LEAF)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.custom_minimum_size = Vector2(160, 0)
		bonus.add_child(text)
		box.add_child(bonus)
	return box


## 칸보다 긴 글만 줄을 바꿈 (짧은 글은 그대로 한 줄)
func _fit_text(text: String, most: float, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := _text(text, BODY, color, align)
	if ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, BODY).x > most:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = most
	return label


# ── 맨 아래 고정: 작은 이동 · 철거, 큰 업그레이드 (짓는 중이면 취소) ───────────────────

func _foot(b: Dictionary, data: BuildingData) -> void:
	var foot: HBoxContainer = scene.select_foot
	foot.visible = true
	var move := _foot_button("MoveButton", "이동 (G)", CozyTheme.PAPER2)
	move.tooltip_text = "무료로 바로 옮깁니다. 빈 땅에만 놓을 수 있어요\n단축키 G: 건물을 눌러 창이 열려 있을 때"
	move.pressed.connect(func() -> void: scene.start_move(int(b.uid)))
	foot.add_child(move)
	var building: bool = _t.is_new_site(b)  # 아직 안 지은 것은 「취소」, 서 있는 건물은 「철거」
	var remove := _foot_button("DemolishButton", "취소" if building else "철거", CozyTheme.PINK)
	remove.tooltip_text = "공사를 그만둡니다. 낸 비용은 전부 바로 돌려받음 (재료를 기다리는 현장은 아직 낸 것이 없음)" if building else "건물을 헐고 지은 비용의 50%를 바로 돌려받음"
	remove.add_theme_color_override("font_color", CozyTheme.ROSE)
	remove.pressed.connect(func() -> void: scene.ask_demolish(b))  # 확인 창 (C-071)
	remove.visible = b.id != "portal"  # 성의 포탈은 못 헐음 (C-335)
	foot.add_child(remove)
	if b.get("upgrading", false):  # 올리는 중: 업그레이드 자리에 취소
		var stop := _foot_button("CancelUpgradeButton", "업그레이드 취소", CozyTheme.LILAC)
		stop.tooltip_text = "올리던 공사만 그만둡니다. 건물은 그대로 남고 낸 비용은 전부 돌려받음"
		stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stop.pressed.connect(func() -> void: scene.ask_cancel_upgrade(b))
		foot.add_child(stop)
		return
	var level: int = int(b.get("level", 1))
	var cost: Dictionary = BuildingLevels.upgrade_cost(_t, b)
	if data.max_level <= 1 or building or cost.is_empty():  # 올릴 것이 없으면 두 단추가 반씩
		move.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		remove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		return
	var reason: String = BuildingLevels.upgrade_block_reason(_t, b.uid)
	var up := Button.new()
	up.name = "UpgradeButton"
	up.text = "▲ 업그레이드"  # 비용 · 막힌 이유는 위 묶음 · 툴팁
	var parts: PackedStringArray = []
	for key: String in cost:
		var name: String = Goods.title(key) if Goods.NAMES.has(key) else scene.item_name(key)
		parts.append("%s %d" % [name, cost[key]])
	up.tooltip_text = "%d레벨: %s" % [level + 1, ", ".join(parts)] + ("\n(%s)" % reason if reason != "" else "")
	up.disabled = reason != "" or scene.day_done
	_main_look(up)
	up.pressed.connect(func() -> void: scene.ask_upgrade(b))  # 확인 창 → [예]일 때 재료가 빠짐 (C-071)
	foot.add_child(up)
	var gs: GameStore = GameStore.now  # 오토로드 (전역 스토어)는 노드로 찾음: class_name 스크립트는 먼저 컴파일돼서
	if gs != null:
		gs.first.call_deferred("first_upgrade", "UpgradeButton")  # 처음 키울 수 있는 건물 창 (C-061)


func _foot_button(node_name: String, words: String, tint: Color) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = words
	b.disabled = scene.day_done
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", BODY)
	b.custom_minimum_size.y = 34
	CozyTheme.style_button(b, tint, 7.0)
	return b


## 이 창에서 가장 중요한 단추 하나 (초록 · 남은 너비 모두)
func _main_look(b: Button) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", HEAD)
	b.custom_minimum_size.y = 34
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CozyTheme.style_button(b, CozyTheme.GO, 7.0)


## 얼굴 칸 하나: 상자 없이 얼굴 · 막대 · 글 (네모 안의 네모를 안 만듦)
func _card(card_name: String) -> VBoxContainer:
	var col: VBoxContainer = DayKit.column(1)
	col.name = card_name
	col.custom_minimum_size = Vector2(CARD_W, 0)
	return col


func _step_button(words: String, tip: String) -> Button:
	var b := _small_button(words, tip)
	b.custom_minimum_size = Vector2(26, 24)
	b.add_theme_font_size_override("font_size", BODY)
	return b


# ── 작은 부품 ───────────────────────────────────────

## 건물 창 맨 위의 탭 (C-188): [건물] = 이 창, 둘째 = 따로 뜨는 창 (창고 = 가운데 창고 창 · 상점 = 상점 화면 · 포탈 = 묻는 창이나 포탈 지도). shut = 못 여는 까닭 (있으면 둘째 탭이 흐림)
func _store_tabs(id: String, title: String, tip: String, open: Callable, shut: String = "") -> Control:
	var row := HBoxContainer.new()
	row.name = "StoreTabs"
	row.add_theme_constant_override("separation", 6)
	for entry: Array in [["StoreTab_building", "건물"], ["StoreTab_" + id, title]]:
		var tab := Button.new()
		tab.name = entry[0]
		tab.text = entry[1]
		tab.add_theme_font_size_override("font_size", BODY)
		tab.focus_mode = Control.FOCUS_NONE
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		CozyTheme.style_button(tab, CozyTheme.PAPER2, 5.0)
		if entry[0] == "StoreTab_building":
			tab.add_theme_stylebox_override("normal", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 5.0))
			tab.add_theme_color_override("font_color", CozyTheme.INK)
		else:
			tab.tooltip_text = tip if shut == "" else shut
			tab.disabled = shut != ""
			tab.pressed.connect(open)
		row.add_child(tab)
	return row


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
		var on: bool = entry[2] == "house"
		if on:
			tab.add_theme_stylebox_override("normal", CozyTheme.tile(CozyTheme.LEMON, CozyTheme.WOOD, 5.0))
			tab.add_theme_color_override("font_color", CozyTheme.INK)
		elif entry[2] == "quests" and quests.any_ready():
			tab.add_theme_color_override("font_color", CozyTheme.ROSE)
		if entry[2] == "quests":
			tab.icon = PixelArt.td_building(QuestBoard.BUILDING)
			tab.expand_icon = true
			tab.add_theme_constant_override("icon_max_width", 18)
			tab.tooltip_text = "걸린 쪽지 · 받은 의뢰 (그림 속 게시판을 눌러도 열립니다)"
		var key: String = entry[2]
		tab.pressed.connect(func() -> void: scene.set_castle_tab(key))
		row.add_child(tab)
	return row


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
		if _filled(b):  # 다 채워 쉬는 가공 건물은 사람이 없어도 문제가 아님
			return ["쉬는 중", CozyTheme.GRAPE, WorkSide.stop_text(scene, b)]
		return ["일꾼 없음", CozyTheme.ROSE, ""]
	if b.id == "hunting_lodge" and _t.lodge_crew(int(b.uid)).is_empty():  # C-195
		return ["동료 없음", CozyTheme.ROSE, "동료 창에서 동료의 낮 일을 「사냥막 일」로 정하면 고기를 잡습니다."]
	var sent: int = _t.book.sent_to(int(b.uid)).size()
	if sent > 0 and _t.secret.shut_count(int(b.uid)) >= sent:  # 의심 10↑: 까닭 없이 「쉬는 중」으로 보이지 않게
		return ["모두 겁에 질림", CozyTheme.ROSE, "의심 %d: 영주님이 무서워 오늘은 일을 못 합니다. 내일은 다시 나옵니다. 급하면 다른 사람을 앉히세요." % _t.suspicion]
	var stop: String = _t.logistics.stop_reason(b)
	if stop != "":
		return ["멈춤 · " + String(WorkReport.HAND_TEXT[stop]), CozyTheme.WARN, WorkSide.stop_text(scene, b)]
	return ["일하는 중", CozyTheme.LEAF]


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


## 겁에 질린 얼굴 도트 (13×12): 얼굴 칸 왼쪽 위 · 고르기 목록
static func scared_icon(at: Vector2 = Vector2(-4, -6), times: float = 1.5) -> TextureRect:
	var pic := TextureRect.new()
	pic.name = "ScaredMark"
	pic.texture = PixelArt.texture("ui", "scared_mark")
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.position = at
	pic.custom_minimum_size = Vector2(13, 12) * times
	pic.size = pic.custom_minimum_size
	return pic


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


func _out_tip() -> String:
	return "집 없이 노숙 (잠 회복 −%d/시간 · 기분 %d 「바닥에서 잠」), 내일부터는 빈 집에 알아서 들어감" % [_t.rules.sleep_rough, _t.rules.mood_values.slept_rough]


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
		var why: String = "오늘 낮은 끝났음" if scene.day_done else run.beds.lie_block(id, uid)
		var pick := _small_button("%s · %s%s" % [h.name, run.beds.state_text(id), " — " + why if why != "" else ""], run.beds.full_text(id) + ("\n" + why if why != "" else ""))
		pick.name = "LieDown_" + id
		pick.icon = _companion_face(id)
		pick.expand_icon = true
		pick.custom_minimum_size.y = 34
		pick.add_theme_font_size_override("font_size", 13)
		pick.disabled = why != ""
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
	CozyTheme.style_bar(bar, [Color("7cbf6b"), Color("f0b83e"), Color("f08a3e"), CozyTheme.BAD][clampi(stage, 0, 3)])
	return bar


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
