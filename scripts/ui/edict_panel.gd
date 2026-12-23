class_name EdictPanel
extends RefCounted
## 「칙령 제단」 (cards.md 2장, C-113 · C-221): 왼쪽 상자 = 박쥐 심장 문양에서 붉은 선으로 이어진 칸 6개 (위 3 · 아래 3),
## 오른쪽 상자 = 서랍 (같은 크기 카드 3 × 2) → 아래 태그 네 칸 → 맨 아래 설명 칸 (늘 자리가 있음, 카드를 골라도 화면이 밀리지 않게).
## 해 질 녘 화면과 낮 영주 메뉴 「칙령」 창이 같이 씀 (웹으로 치면 두 페이지가 같이 쓰는 컴포넌트).
## 바꾸면 바로 반영: 영지 TerritoryLogic.edict_set은 RunState.edict_set과 같은 객체라 낮 칙령은 그 순간부터 효과.
## state: {"pick": 고른 카드 (칙령 id / "decree:…"), "from": "altar" · "drawer"}. refresh: 바꾼 뒤 다시 그리기
## 칸 순서 = 위 줄 왼쪽 → 오른쪽 → 아래 줄 왼쪽 → 오른쪽 (run.edicts 순서, 거울 칙령의 「왼쪽 칸」도 이 순서)

# ── 위치 · 크기 표 (배경 그림이 바뀌면 여기만 고침) ─────────────
const ALTAR_SIZE: Vector2 = Vector2(404, 284)
const CARD_SIZE: Vector2 = Vector2(108, 116)
const ART_HEIGHT: float = 42.0
## 칸 6개의 왼쪽 위 (제단 안 좌표)
const SLOT_POS: Array[Vector2] = [Vector2(26, 12), Vector2(148, 12), Vector2(270, 12), Vector2(26, 160), Vector2(148, 160), Vector2(270, 160)]
## 박쥐 심장 문양 가운데 (선이 시작하는 점)
const HEART_POS: Vector2 = Vector2(202, 143)
## 촛불 자리
const CANDLES: Array[Vector2] = [Vector2(14, 146), Vector2(390, 146)]
# ── 그림 자리 (없으면 도형 · 아이콘 · 글자, screens.md 「그림 자리」) ──
const BG_PATH: String = "res://assets/ui/altar/background.png"
const SLOT_EMPTY_PATH: String = "res://assets/ui/altar/slot_empty.png"
const SLOT_LOCKED_PATH: String = "res://assets/ui/altar/slot_locked.png"
const TITLE_PATH: String = "res://assets/ui/altar/title.png"
const EDICT_ART_PATH: String = "res://assets/ui/edicts/%s.png"

const GOLD: Color = Color(1.0, 0.85, 0.5)
const GRADE_NAMES: Array[String] = ["", "일반", "고급", "희귀", "유니크"]
## 글 크기 (C-221, 일지 창과 같은 규칙): 고른 카드 이름 · 묶음 제목 · 본문. 13 아래로 줄이지 않음
const BIG: int = 17
const ROW: int = 15
const BODY: int = 14
const TAG: int = 13
## 서랍 한 줄 카드 수 · 설명 칸 높이
const DRAWER_COLUMNS: int = 3
const INFO_HEIGHT: float = 84.0
const WHEN_NAMES: Array[String] = ["☀ 낮", "☾ 밤", "☀☾ 낮 · 밤"]
## 태그 칩 색 (보너스가 켜졌을 때)
const TAG_COLORS: Dictionary = {"blood": Color(0.6, 0.1, 0.14), "prosperity": Color(0.55, 0.42, 0.15), "shadow": Color(0.3, 0.22, 0.45), "dominion": Color(0.5, 0.35, 0.1)}


## with_title: 제목 줄을 여기서 그릴지 (낮 영주 메뉴 창은 분홍 머리 띠에 제목이 있어서 false)
static func build(box: Container, run: RunState, state: Dictionary, refresh: Callable, with_title: bool = true) -> void:
	var pick: String = String(state.get("pick", ""))
	var from: String = String(state.get("from", ""))
	if pick != "" and not (run.edicts.has(pick) or run.edict_set.drawer.has(pick)):
		pick = ""
		state.clear()
	var title_tex: Texture2D = CardTile.art(TITLE_PATH)
	if title_tex != null:
		var title_pic := TextureRect.new()
		title_pic.name = "AltarTitle"
		title_pic.texture = title_tex
		title_pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		box.add_child(title_pic)
	elif with_title:
		var title: Label = _label(box, "칙령 제단", 18, GOLD)
		title.name = "AltarTitle"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var columns := HBoxContainer.new()
	columns.alignment = BoxContainer.ALIGNMENT_CENTER
	columns.add_theme_constant_override("separation", 8)
	box.add_child(columns)
	_altar_card(columns, run, state, refresh, pick, from)
	_drawer_card(columns, run, state, refresh, pick)
	box.add_child(_tag_row(run))
	box.add_child(_info_box(run, pick, from, state, refresh))
	if run.decree_night_minutes > 0:
		_label(box, "야간 행군령: 오늘 밤 +%d분" % run.decree_night_minutes, BODY, Color(0.7, 0.85, 1.0))


## 왼쪽 상자: 「장착한 칙령 n / n」 + 제단
static func _altar_card(columns: Container, run: RunState, state: Dictionary, refresh: Callable, pick: String, from: String) -> void:
	var box: VBoxContainer = _card(columns)
	var open: int = run.edict_slots()
	_head(box, "장착한 칙령", "%d / %d" % [run.edicts.size(), open])
	# 제단 (칸 6개)
	var altar := Altar.new()
	altar.name = "EdictSlots"
	altar.custom_minimum_size = ALTAR_SIZE
	altar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in SLOT_POS.size():
		altar.states.append("card" if i < run.edicts.size() else ("empty" if i < open else "locked"))
	box.add_child(altar)
	for i in SLOT_POS.size():
		var at: Vector2 = SLOT_POS[i]
		if i < run.edicts.size():
			var card_id: String = run.edicts[i]
			var card: CardTile = edict_card(run, card_id, "Edict_", true, pick == card_id)
			card.position = at
			card.pressed.connect(func() -> void:
				if pick != "" and from == "drawer":
					run.equip_edict(pick, card_id)
					state.clear()
				elif pick != "" and from == "altar" and pick != card_id:
					run.place_edict(pick, i)
					state.clear()
				elif pick == card_id:
					state.clear()
				else:
					state["pick"] = card_id
					state["from"] = "altar"
				refresh.call())
			altar.add_child(card)
		elif i < open:
			var slot := Button.new()
			slot.name = "Slot_%d" % i
			slot.focus_mode = Control.FOCUS_NONE
			slot.flat = true
			if CozyTheme.day():  # 빈 칸은 점선만 (기본 버튼 바탕 없이)
				for look: String in ["normal", "hover", "pressed"]:
					slot.add_theme_stylebox_override(look, StyleBoxEmpty.new())
			slot.position = at
			slot.size = CARD_SIZE
			slot.text = "+" if pick != "" else ""
			slot.add_theme_font_size_override("font_size", 22)
			slot.add_theme_color_override("font_color", CozyTheme.day_ink(GOLD))
			var empty_tex: Texture2D = CardTile.art(SLOT_EMPTY_PATH)
			if empty_tex != null:
				slot.icon = empty_tex
				slot.expand_icon = true
			var index: int = i
			slot.pressed.connect(func() -> void:
				if pick != "" and from == "drawer":
					run.equip_edict(pick)
					state.clear()
				elif pick != "" and from == "altar":
					run.place_edict(pick, index)
					state.clear()
				refresh.call())
			altar.add_child(slot)
		else:
			var locked_tex: Texture2D = CardTile.art(SLOT_LOCKED_PATH)
			var lock: Control
			if locked_tex != null:
				var pic := TextureRect.new()
				pic.texture = locked_tex
				pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				lock = pic
			else:
				lock = _lock_mark()
			lock.name = "SlotLocked_%d" % i
			lock.position = at
			lock.size = CARD_SIZE
			lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
			altar.add_child(lock)


## 태그 네 칸: 같은 너비, 보너스가 켜진 태그는 색이 참
static func _tag_row(run: RunState) -> HBoxContainer:
	var counts: Dictionary = run.edict_tag_counts()
	var tags := HBoxContainer.new()
	tags.name = "EdictTags"
	tags.add_theme_constant_override("separation", 6)
	for tag: String in CardData.TAG_NAMES:
		var n: int = int(counts.get(tag, 0))
		var level: int = run.edict_tag_level(tag)
		var chip := PanelContainer.new()
		chip.name = "TagChip_" + tag
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.add_theme_stylebox_override("panel", _box_style(TAG_COLORS[tag] if level > 0 else Color.TRANSPARENT, 5.0))
		var text: Label = _label(chip, tag_chip_text(tag, n, level), BODY, Color.WHITE if level > 0 else Color(1, 1, 1, 0.7))
		text.autowrap_mode = TextServer.AUTOWRAP_OFF
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tags.add_child(chip)
	return tags


## 오른쪽 상자: 「서랍 n / n」 + 넓히기 단추 + 카드 격자 (빈 자리는 연한 칸, 아직 안 넓힌 자리는 자물쇠)
static func _drawer_card(columns: Container, run: RunState, state: Dictionary, refresh: Callable, pick: String) -> void:
	var box: VBoxContainer = _card(columns)
	var count: Label = _head(box, "서랍", "%d / %d" % [run.edict_set.drawer.size(), run.drawer_slots()])
	count.name = "DrawerTitle"
	var cost: int = run.drawer_slot_cost()
	if cost > 0:
		var buy := Button.new()
		buy.name = "DrawerBuy"
		buy.focus_mode = Control.FOCUS_NONE
		var have: int = run.territory.blood if run.territory != null else run.blood
		buy.text = "한 칸 넓히기 · 피 %d" % cost
		buy.tooltip_text = "서랍 %d → %d칸 (가진 피 %d)" % [run.drawer_slots(), run.drawer_slots() + 1, have]
		buy.disabled = have < cost
		buy.add_theme_font_size_override("font_size", TAG)
		buy.pressed.connect(func() -> void:
			run.buy_drawer_slot()
			refresh.call())
		count.get_parent().add_child(buy)
	var drawer := GridContainer.new()
	drawer.name = "EdictDrawer"
	drawer.columns = DRAWER_COLUMNS
	drawer.add_theme_constant_override("h_separation", 14)
	drawer.add_theme_constant_override("v_separation", 32)  # 왼쪽 제단의 두 줄과 높이를 맞춤 (★이 카드 위에 걸침)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 12)
	pad.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pad.add_child(drawer)
	box.add_child(pad)
	for entry: String in run.edict_set.drawer:
		var tile: CardTile
		if EdictSet.is_decree(entry):
			var decree_id: String = entry.trim_prefix(EdictSet.DECREE_PREFIX)
			var decree: Dictionary = run.plan.decrees.get(decree_id, {})
			tile = CardTile.create().setup({"id": decree_id, "name_prefix": "Decree_", "star": 0, "size": CARD_SIZE, "art_height": ART_HEIGHT, "name_size": TAG,
				"art_text": "📢", "name": String(decree.get("name", decree_id)), "bottom_left": "포고", "pressed": pick == entry})
		else:
			tile = edict_card(run, entry, "Drawer_", false, pick == entry)
		var key: String = entry
		tile.pressed.connect(func() -> void:
			if pick == key:
				state.clear()
			else:
				state["pick"] = key
				state["from"] = "drawer"
			refresh.call())
		drawer.add_child(tile)
	var slots: int = run.drawer_slots()
	for i in range(run.edict_set.drawer.size(), run.plan.drawer_slots_base + run.plan.drawer_slot_costs.size()):
		var blank := PanelContainer.new()
		blank.name = "DrawerSlot_%d" % i
		blank.custom_minimum_size = CARD_SIZE
		blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style := StyleBoxFlat.new()
		style.bg_color = Color(CozyTheme.PAPER2, 0.8 if i < slots else 0.4) if CozyTheme.day() else Color(1, 1, 1, 0.05 if i < slots else 0.02)
		style.set_corner_radius_all(8)
		blank.add_theme_stylebox_override("panel", style)
		if i >= slots:
			blank.add_child(_lock_mark())
		drawer.add_child(blank)


## 칙령 카드 한 장 (CardTile): ★ = 등급 · 그림 (assets/ui/edicts/<id>.png, 없으면 태그 아이콘) · 이름 (+) · 태그 · ☀/☾
static func edict_card(run: RunState, card_id: String, prefix: String, equipped: bool, picked: bool) -> CardTile:
	var card: CardData = RunState.load_edict(card_id)
	var tag_icons: String = ""
	if card != null:
		for tag: String in card.tags:
			tag_icons += String(CardData.TAG_ICONS.get(tag, ""))
	return CardTile.create().setup({"id": card_id, "name_prefix": prefix, "star": clampi(int(card.grade), 1, 4) if card != null else 1,
		"size": CARD_SIZE, "art_height": ART_HEIGHT, "name_size": TAG, "art": CardTile.art(EDICT_ART_PATH % card_id),
		"art_text": tag_icons.left(2) if tag_icons != "" else "📜", "name": card.display_name if card != null else card_id,
		"plus": run.edict_set.is_plus(card_id), "bottom_left": tag_icons, "bottom_right": card.when_icon() if card != null else "",
		"glow": equipped, "pressed": picked})


## 태그 칩 글: 「🩸 피 3 · 다음 4 · 2장 ✓」 / 「⚒ 번영 0 / 2」 / 「🩸 피 6 · 6장 ✓」
static func tag_chip_text(tag: String, n: int, level: int) -> String:
	var head: String = "%s %s %d" % [CardData.TAG_ICONS[tag], CardData.TAG_NAMES[tag], n]
	if level == 0:
		return "%s / 2" % head
	if level >= 6:
		return "%s · 6장 ✓" % head
	return "%s · 다음 %d · %d장 ✓" % [head, level + 2, level]


## 설명 칸: 왼쪽 = 이름 · 등급 · 태그 · 낮밤 꼬리표 + 효과, 오른쪽 = 할 일 단추. 고른 카드가 없으면 쓰는 법 한 줄 (이름 EdictHint)
static func _info_box(run: RunState, pick: String, from: String, state: Dictionary, refresh: Callable) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.name = "EdictInfo" if pick != "" else "EdictHint"
	panel.custom_minimum_size = Vector2(0, INFO_HEIGHT)
	panel.add_theme_stylebox_override("panel", _box_style(Color.TRANSPARENT, 10.0, pick != ""))
	if pick == "":
		var empty: bool = run.edicts.is_empty() and run.edict_set.drawer.is_empty()
		var hint: Label = _label(panel, "아직 칙령이 없어요. 밤 사냥에서 돌아오면 전리품으로 고를 수 있어요." if empty else "카드를 누르면 효과가 여기에 보여요.", BODY, Color(1, 1, 1, 0.7))
		hint.autowrap_mode = TextServer.AUTOWRAP_OFF  # 처음 열 때 폭 0으로 재어져 창이 커지지 않게
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		return panel
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var words := VBoxContainer.new()
	words.custom_minimum_size = Vector2(560, 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override("separation", 6)
	row.add_child(words)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	words.add_child(head)
	var act := VBoxContainer.new()
	act.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	act.add_theme_constant_override("separation", 4)
	row.add_child(act)
	if EdictSet.is_decree(pick):
		var decree_id: String = pick.trim_prefix(EdictSet.DECREE_PREFIX)
		var decree: Dictionary = run.plan.decrees.get(decree_id, {})
		_name(head, "📢 %s" % decree.get("name", decree_id))
		_tag(head, "포고 · 한 번 쓰면 사라짐", CardTile.STAR_COLORS[0])
		_label(words, String(decree.get("text", "")), BODY, Color.WHITE).custom_minimum_size.x = 560
		var use: Button = _act_button("DecreeUse", "포고 쓰기")
		use.pressed.connect(func() -> void:
			var said: String = run.use_decree(decree_id)
			if said != "" and run.territory != null:
				run.territory.castle.lines.append(said)
			state.clear()
			refresh.call())
		act.add_child(use)
		return panel
	var card: CardData = RunState.load_edict(pick)
	if card != null:
		var grade: int = clampi(int(card.grade), 0, 4)
		_name(head, edict_name(run, pick))
		_tag(head, GRADE_NAMES[grade], CardTile.STAR_COLORS[grade])
		for tag: String in card.tags:
			_tag(head, "%s %s" % [CardData.TAG_ICONS.get(tag, ""), CardData.TAG_NAMES.get(tag, tag)], TAG_COLORS.get(tag, CardTile.STAR_COLORS[0]))
		_tag(head, WHEN_NAMES[card.when], CardTile.STAR_COLORS[0])
		_label(words, card.effect_text, BODY, Color.WHITE).custom_minimum_size.x = 560
	if from == "drawer":
		_aside(act, "왼쪽 제단에서 넣을 칸을 누르세요")
	else:
		var off: Button = _act_button("EdictUnequip", "장착 해제")
		off.disabled = run.edict_set.drawer.size() >= run.drawer_slots()
		off.tooltip_text = "서랍이 가득 찼어요" if off.disabled else "서랍으로"
		off.pressed.connect(func() -> void:
			run.unequip_edict(pick)
			state.clear()
			refresh.call())
		act.add_child(off)
		_aside(act, "다른 칸을 누르면 자리 바꿈")
	return panel


# ── 모양 도우미 ───────────────────────────────────────

## 상자 바탕: 낮 영지는 밝은 종이, 출발 준비 화면은 어두운 쪽. tint = 칸 색 (투명이면 기본), now = 고른 것 (노란 칸)
static func _box_style(tint: Color, margin: float, now: bool = false) -> StyleBox:
	if CozyTheme.day():
		if now:
			return CozyTheme.tile(CozyTheme.LEMON, CozyTheme.HONEY.darkened(0.1), margin)
		if tint.a > 0.0:
			var bg: Color = tint.lightened(0.35).lerp(CozyTheme.PAPER, 0.55)
			return CozyTheme.tile(bg, CozyTheme.edge(bg), margin)
		return CozyTheme.tile(CozyTheme.PAPER.lightened(0.35), CozyTheme.LINE, margin)
	if now:
		return MoonTheme.box(MoonTheme.BUTTON_ON, MoonTheme.SILVER, 1, margin)
	return MoonTheme.box(tint if tint.a > 0.0 else MoonTheme.BUTTON, MoonTheme.LINE, 1, margin)


static func _card(parent: Container) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box_style(Color.TRANSPARENT, 8.0))
	parent.add_child(panel)
	var inside := VBoxContainer.new()
	inside.custom_minimum_size = Vector2(ALTAR_SIZE.x, 0)
	inside.add_theme_constant_override("separation", 4)
	panel.add_child(inside)
	return inside


## 묶음 제목 줄: 이름 (왼쪽) · 수 (바로 옆). 수 글자를 돌려줌
static func _head(box: Container, title: String, count: String) -> Label:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 28)
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	_plain(row, title, ROW, Color.WHITE)
	var number: Label = _plain(row, count, ROW, GOLD)
	number.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return number


static func _name(row: Container, text: String) -> void:
	_plain(row, text, BIG, Color.WHITE)


static func _tag(row: Container, text: String, color: Color) -> void:
	var chip: PanelContainer = CardTile.chip(text, color, TAG)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)


## 줄바꿈 없는 짧은 글 (가로 줄 안)
static func _plain(row: Container, text: String, font_size: int, color: Color) -> Label:
	var label: Label = _label(row, text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return label


static func _aside(box: Container, text: String) -> void:
	var label: Label = _plain(box, text, TAG, Color(1, 1, 1, 0.6))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


static func _act_button(node_name: String, text: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(150, 34)
	button.add_theme_font_size_override("font_size", ROW)
	return button


static func _lock_mark() -> Label:
	var mark := Label.new()
	mark.text = "🔒"
	mark.add_theme_font_size_override("font_size", 24)
	mark.modulate = Color(1, 1, 1, 0.55)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return mark


static func edict_name(run: RunState, card_id: String) -> String:
	var card: CardData = RunState.load_edict(card_id)
	return (card.display_name if card != null else card_id) + (" +" if run.edict_set.is_plus(card_id) else "")


static func _label(box: Container, text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", CozyTheme.day_ink(color))
	box.add_child(label)
	return label


## 제단 바탕: 배경 그림이 있으면 그것, 없으면 돌판 · 촛불 · 박쥐 심장 문양 (단색 도형). 선은 늘 그림
## (열린 칸 = 붉은 선, 안 열린 칸 = 흐린 점선, 빈 칸 = 점선 테두리)
class Altar:
	extends Control
	var states: Array[String] = []

	func _draw() -> void:
		var bg: Texture2D = CardTile.art(BG_PATH)
		if bg != null:
			draw_texture_rect(bg, Rect2(Vector2.ZERO, ALTAR_SIZE), false)
		else:
			var bright: bool = CozyTheme.day()  # 낮 영지 창: 밝은 돌판 (C-217)
			draw_style_box(CozyTheme.tile(CozyTheme.PAPER2, CozyTheme.HONEY) if bright else MoonTheme.box(Color(0.12, 0.1, 0.12), Color(0.3, 0.24, 0.22), 2, 0.0), Rect2(Vector2.ZERO, ALTAR_SIZE))
			for c: Vector2 in CANDLES:
				draw_rect(Rect2(c + Vector2(-5, -6), Vector2(10, 26)), Color("fffaf0") if bright else Color(0.85, 0.8, 0.68))
				if bright:
					draw_rect(Rect2(c + Vector2(-5, -6), Vector2(10, 26)), CozyTheme.HONEY, false, 2.0)
				draw_circle(c + Vector2(0, -12), 5.0, Color(1.0, 0.7, 0.25, 0.9))
				draw_circle(c + Vector2(0, -12), 10.0, Color(1.0, 0.6, 0.2, 0.15))
		for i in states.size():
			var at: Vector2 = SLOT_POS[i]
			var end: Vector2 = at + Vector2(CARD_SIZE.x / 2.0, CARD_SIZE.y if at.y < HEART_POS.y else 0.0)
			if states[i] == "locked":
				draw_dashed_line(HEART_POS, end, Color(0.6, 0.15, 0.18, 0.35), 2.0, 6.0)
			else:
				draw_line(HEART_POS, end, Color(0.85, 0.1, 0.15, 0.85), 3.0)
			if states[i] == "empty" and CardTile.art(SLOT_EMPTY_PATH) == null:
				_dashed_rect(Rect2(at, CARD_SIZE), CozyTheme.day_ink(Color(0.85, 0.7, 0.45, 0.6)))
			elif states[i] == "locked" and CardTile.art(SLOT_LOCKED_PATH) == null:
				_dashed_rect(Rect2(at, CARD_SIZE), CozyTheme.FADED if CozyTheme.day() else Color(1, 1, 1, 0.12))
		if bg == null:  # 박쥐 심장 문양
			var wing: Color = Color(0.45, 0.06, 0.1)
			draw_colored_polygon(PackedVector2Array([HEART_POS + Vector2(-8, -6), HEART_POS + Vector2(-62, -14), HEART_POS + Vector2(-48, 0),
				HEART_POS + Vector2(-56, 10), HEART_POS + Vector2(-34, 4), HEART_POS + Vector2(-8, 8)]), wing)
			draw_colored_polygon(PackedVector2Array([HEART_POS + Vector2(8, -6), HEART_POS + Vector2(62, -14), HEART_POS + Vector2(48, 0),
				HEART_POS + Vector2(56, 10), HEART_POS + Vector2(34, 4), HEART_POS + Vector2(8, 8)]), wing)
			draw_circle(HEART_POS + Vector2(-6, -3), 9.0, Color(0.8, 0.08, 0.14))
			draw_circle(HEART_POS + Vector2(6, -3), 9.0, Color(0.8, 0.08, 0.14))
			draw_colored_polygon(PackedVector2Array([HEART_POS + Vector2(-14, 0), HEART_POS + Vector2(14, 0), HEART_POS + Vector2(0, 16)]), Color(0.8, 0.08, 0.14))

	func _dashed_rect(r: Rect2, c: Color) -> void:
		draw_dashed_line(r.position, Vector2(r.end.x, r.position.y), c, 2.0, 6.0)
		draw_dashed_line(Vector2(r.end.x, r.position.y), r.end, c, 2.0, 6.0)
		draw_dashed_line(r.end, Vector2(r.position.x, r.end.y), c, 2.0, 6.0)
		draw_dashed_line(Vector2(r.position.x, r.end.y), r.position, c, 2.0, 6.0)
